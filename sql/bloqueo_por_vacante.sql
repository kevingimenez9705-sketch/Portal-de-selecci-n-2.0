-- ══════════════════════════════════════════════════════════════════════════
--  Aprobado, rechazado o ingresado → la persona queda BLOQUEADA y sale de BASE DE DATOS
--  (salvo que el equipo elija "Dejar en base")
-- ──────────────────────────────────────────────────────────────────────────
--  Reemplaza a sql/rechazado_zonal.sql (que solo bloqueaba el RECHAZADO ZONAL de Extremas).
--  Ahora, en las dos marcas, cuando una vacante pasa a:
--    APROBADO ZONAL  → motivo "APROBADO ZONAL · <local>"
--    RECHAZADO ZONAL → motivo "RECHAZADO ZONAL · <local>"
--    COMUNICADO      → motivo "INGRESÓ · <local>"
--  la persona:
--   - queda "Bloqueado" en la Base de postulantes del portal;
--   - se suma a BLOQUEADOS (así Elegí tu vacante no la deja volver a anotarse).
--  El Apps Script SincronizarPortal copia ese bloqueo a la pestaña BLOQUEADOS y saca
--  sus filas de BASE DE DATOS (apps-script/SincronizarBase.gs).
--
--  Dejar en base: al cambiar el estado el portal pregunta "¿Dejar en base?". Si se elige,
--  se llama a seleccion_vacante_dejar_en_base(id): la vacante queda marcada
--  (dejar_en_base = true), se quita el bloqueo que se acababa de crear y la persona vuelve
--  a "En espera". La marca vale para ese estado: si la vacante cambia de estado otra vez
--  (p. ej. de APROBADO ZONAL a COMUNICADO), se vuelve a bloquear y a preguntar.
--  Si el bloqueo ya se había copiado a la planilla, ahí hay que poner ACTIVO = NO a mano.
--  Desde el detalle de la vacante se puede bloquear (seleccion_vacante_bloquear) o dejar en base.
--
--  CÓMO EJECUTAR: Supabase → ats-gastronomico → SQL Editor → pegar todo → Run.
--  Se puede volver a correr: a quien ya tuvo un bloqueo de estos (activo o no) no se lo
--  vuelve a bloquear en la carga inicial, y las vacantes con dejar_en_base se respetan.
-- ══════════════════════════════════════════════════════════════════════════

alter table public.seleccion_busquedas
    add column if not exists dejar_en_base boolean not null default false;

-- Motivo del bloqueo según el estado de la vacante (null si ese estado no bloquea)
create or replace function public.seleccion_motivo_bloqueo_(estado text) returns text
language sql immutable as $$
    select case estado when 'APROBADO ZONAL' then 'APROBADO ZONAL'
                       when 'RECHAZADO ZONAL' then 'RECHAZADO ZONAL'
                       when 'COMUNICADO' then 'INGRESÓ' end;
$$;

-- ¿El motivo de BLOQUEADOS es uno de los que pone esta regla?
create or replace function public.seleccion_es_bloqueo_vacante_(motivo text) returns boolean
language sql immutable set search_path = public as $$
    select seleccion_norm_(motivo) like any (array['%RECHAZ%ZONAL%', '%APROB%ZONAL%', 'INGRES%']);
$$;

-- La persona de la vacante en la Base (la vinculada o la que coincide por DNI / mail)
create or replace function public.seleccion_persona_vacante_(b public.seleccion_busquedas) returns public.seleccion_postulantes
language sql stable security definer set search_path = public as $$
    select t.* from seleccion_postulantes t
     where t.id = b.postulante_id
        or (nullif(ltrim(regexp_replace(coalesce(b.dni, ''), '\D', '', 'g'), '0'), '') = ltrim(regexp_replace(coalesce(t.dni, ''), '\D', '', 'g'), '0'))
        or (nullif(lower(trim(coalesce(b.email, ''))), '') = lower(trim(coalesce(t.email, ''))))
     order by (t.id = b.postulante_id) is true desc, t.id
     limit 1;
$$;

-- Bloqueos de BLOQUEADOS que son de la persona (por DNI, CUIL, mail o teléfono)
create or replace function public.seleccion_bloqueos_de_(v_dni text, v_cuil text, v_mail text, v_tel text)
returns setof public.seleccion_bloqueados
language sql stable security definer set search_path = public as $$
    select x.* from seleccion_bloqueados x
     where (v_dni is not null and ltrim(regexp_replace(coalesce(x.dni, ''), '\D', '', 'g'), '0') = v_dni)
        or (v_cuil is not null and regexp_replace(coalesce(x.cuil, ''), '\D', '', 'g') = v_cuil)
        or (v_mail is not null and lower(trim(coalesce(x.mail, ''))) = v_mail)
        or (v_tel is not null and seleccion_clave_tel_(x.tel) = v_tel);
$$;

-- Claves de la persona de la vacante (DNI sin ceros a la izquierda, CUIL, mail, teléfono)
create or replace function public.seleccion_claves_vacante_(b public.seleccion_busquedas, p public.seleccion_postulantes,
    out v_dni text, out v_cuil text, out v_mail text, out v_tel text)
language plpgsql stable set search_path = public as $$
begin
    v_dni  := nullif(ltrim(regexp_replace(coalesce(nullif(b.dni, ''), p.dni, ''), '\D', '', 'g'), '0'), '');
    v_cuil := nullif(regexp_replace(coalesce(nullif(b.cuil, ''), p.cuil, ''), '\D', '', 'g'), '');
    v_mail := nullif(lower(trim(coalesce(nullif(b.email, ''), p.email, ''))), '');
    v_tel  := nullif(seleccion_clave_tel_(coalesce(nullif(b.tel, ''), p.telefono, '')), '');
    if length(v_tel) < 8 then v_tel := null; end if;
end;
$$;

-- Bloquea a la persona de la vacante según su estado. desde_cero = true (carga inicial):
-- si ya tuvo un bloqueo de estos, aunque lo hayan desactivado, no se toca.
create or replace function public.seleccion_bloquear_por_vacante_(b public.seleccion_busquedas, desde_cero boolean default false)
returns boolean language plpgsql security definer set search_path = public as $$
declare
    p seleccion_postulantes;
    k record;
    v_motivo text := seleccion_motivo_bloqueo_(b.estado);
begin
    if v_motivo is null or b.dejar_en_base then return false; end if;
    if coalesce(trim(b.nombre), '') in ('', '-') and b.postulante_id is null then return false; end if;

    p := seleccion_persona_vacante_(b);
    select * into k from seleccion_claves_vacante_(b, p);
    if k.v_dni is null and k.v_cuil is null and k.v_mail is null and k.v_tel is null then return false; end if;

    if desde_cero and exists (select 1 from seleccion_bloqueos_de_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel) x
                               where seleccion_es_bloqueo_vacante_(x.motivo)) then
        return false;
    end if;

    -- Una fila nueva en BLOQUEADOS, salvo que ya tenga un bloqueo activo (de cualquier motivo)
    if not exists (select 1 from seleccion_bloqueos_de_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel) x where x.activo) then
        insert into seleccion_bloqueados (dni, cuil, nombre, apellido, mail, tel, localidad, motivo, activo, origen)
        values (coalesce(nullif(regexp_replace(coalesce(b.dni, ''), '\D', '', 'g'), ''), p.dni), k.v_cuil,
                coalesce(nullif(trim(b.nombre), ''), p.nombre), coalesce(nullif(trim(b.apellido), ''), p.apellido),
                k.v_mail, coalesce(nullif(trim(b.tel), ''), p.telefono), coalesce(nullif(trim(b.localidad), ''), p.localidad),
                v_motivo || coalesce(' · ' || nullif(trim(b.local), ''), ''), true, 'PORTAL');
    end if;

    -- Bloqueado en la Base (Descartado se respeta: tampoco se puede colocar)
    if p.id is not null then
        update seleccion_postulantes set estado = 'Bloqueado'
         where id = p.id and estado not in ('Bloqueado', 'Descartado');
    end if;
    return true;
end;
$$;

-- Antes de guardar: si cambia el estado, la decisión "dejar en base" del estado anterior ya no vale
create or replace function public.seleccion_busquedas_dejar_en_base_reset_() returns trigger
language plpgsql set search_path = public as $$
begin
    if new.estado is distinct from old.estado and new.dejar_en_base is not distinct from old.dejar_en_base then
        new.dejar_en_base := false;
    end if;
    return new;
end;
$$;
drop trigger if exists seleccion_busquedas_dejar_en_base_reset on public.seleccion_busquedas;
create trigger seleccion_busquedas_dejar_en_base_reset
    before update of estado on public.seleccion_busquedas
    for each row execute function public.seleccion_busquedas_dejar_en_base_reset_();

-- Después de guardar: cada vez que una vacante pasa a APROBADO ZONAL, RECHAZADO ZONAL o COMUNICADO
create or replace function public.seleccion_busquedas_bloqueo_() returns trigger
language plpgsql security definer set search_path = public as $$
begin
    if tg_op = 'INSERT' or old.estado is distinct from new.estado then
        perform seleccion_bloquear_por_vacante_(new);
    end if;
    return new;
end;
$$;

-- Reemplaza el trigger de sql/rechazado_zonal.sql (solo Extremas en RECHAZADO ZONAL)
drop trigger if exists seleccion_busquedas_rechazo_zonal on public.seleccion_busquedas;
drop trigger if exists seleccion_busquedas_bloqueo on public.seleccion_busquedas;
create trigger seleccion_busquedas_bloqueo
    after insert or update of estado on public.seleccion_busquedas
    for each row when (new.estado in ('APROBADO ZONAL', 'RECHAZADO ZONAL', 'COMUNICADO') and not new.dejar_en_base)
    execute function public.seleccion_busquedas_bloqueo_();

-- Portal: "Enviar a BLOQUEADOS" desde el detalle de la vacante (también si antes se dejó en base).
-- Devuelve { ok, motivo? }: ok = false si el estado no bloquea o no hay datos de la persona.
create or replace function public.seleccion_vacante_bloquear(p_id bigint) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare b seleccion_busquedas;
begin
    if not seleccion_codigo_ok() then
        raise exception 'Código del equipo inválido' using errcode = '42501';
    end if;
    update seleccion_busquedas set dejar_en_base = false where id = p_id returning * into b;
    if not found then return jsonb_build_object('ok', false, 'motivo', 'no_existe'); end if;
    if seleccion_motivo_bloqueo_(b.estado) is null then return jsonb_build_object('ok', false, 'motivo', 'estado'); end if;
    if not seleccion_bloquear_por_vacante_(b) then return jsonb_build_object('ok', false, 'motivo', 'sin_datos'); end if;
    return jsonb_build_object('ok', true);
end;
$$;

-- Compatibilidad: el botón viejo de Sabores (RECHAZADO ZONAL → Enviar a BLOQUEADOS)
create or replace function public.seleccion_rechazo_zonal_bloquear(p_id bigint) returns jsonb
language sql volatile security definer set search_path = public as $$
    select seleccion_vacante_bloquear(p_id);
$$;

-- Portal: "Dejar en base". Quita los bloqueos de esta regla que puso el portal para la persona,
-- y si no le queda ningún bloqueo activo vuelve a "En espera".
-- Devuelve { ok, en_planilla (el bloqueo ya estaba en la pestaña BLOQUEADOS: poner ACTIVO = NO ahí),
--            sigue_bloqueado (tiene otro bloqueo activo, p. ej. de la planilla) }.
create or replace function public.seleccion_vacante_dejar_en_base(p_id bigint) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare
    b seleccion_busquedas;
    p seleccion_postulantes;
    k record;
    v_en_planilla boolean := false;
    v_sigue boolean := false;
begin
    if not seleccion_codigo_ok() then
        raise exception 'Código del equipo inválido' using errcode = '42501';
    end if;
    update seleccion_busquedas set dejar_en_base = true where id = p_id returning * into b;
    if not found then return jsonb_build_object('ok', false, 'motivo', 'no_existe'); end if;

    p := seleccion_persona_vacante_(b);
    select * into k from seleccion_claves_vacante_(b, p);
    if k.v_dni is not null or k.v_cuil is not null or k.v_mail is not null or k.v_tel is not null then
        -- Lo que todavía no se copió a la planilla se borra; lo ya copiado se desactiva acá
        -- (en la planilla hay que poner ACTIVO = NO)
        select coalesce(bool_or(x.en_planilla is not null or x.origen = 'PLANILLA'), false) into v_en_planilla
          from seleccion_bloqueos_de_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel) x
         where x.activo and seleccion_es_bloqueo_vacante_(x.motivo);
        delete from seleccion_bloqueados x
         where x.id in (select y.id from seleccion_bloqueos_de_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel) y
                         where y.origen = 'PORTAL' and y.en_planilla is null and seleccion_es_bloqueo_vacante_(y.motivo));
        update seleccion_bloqueados x set activo = false
         where x.id in (select y.id from seleccion_bloqueos_de_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel) y
                         where y.activo and seleccion_es_bloqueo_vacante_(y.motivo));
        select exists (select 1 from seleccion_bloqueos_de_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel) x where x.activo) into v_sigue;
    end if;
    if p.id is not null and not v_sigue then
        update seleccion_postulantes set estado = 'En espera' where id = p.id and estado = 'Bloqueado';
    end if;
    return jsonb_build_object('ok', true, 'en_planilla', v_en_planilla, 'sigue_bloqueado', v_sigue);
end;
$$;

revoke execute on function public.seleccion_motivo_bloqueo_(text) from public, anon, authenticated;
revoke execute on function public.seleccion_es_bloqueo_vacante_(text) from public, anon, authenticated;
revoke execute on function public.seleccion_persona_vacante_(public.seleccion_busquedas) from public, anon, authenticated;
revoke execute on function public.seleccion_bloqueos_de_(text, text, text, text) from public, anon, authenticated;
revoke execute on function public.seleccion_claves_vacante_(public.seleccion_busquedas, public.seleccion_postulantes) from public, anon, authenticated;
revoke execute on function public.seleccion_bloquear_por_vacante_(public.seleccion_busquedas, boolean) from public, anon, authenticated;
revoke execute on function public.seleccion_busquedas_dejar_en_base_reset_() from public, anon, authenticated;
revoke execute on function public.seleccion_busquedas_bloqueo_() from public, anon, authenticated;
revoke execute on function public.seleccion_vacante_bloquear(bigint) from public;
revoke execute on function public.seleccion_vacante_dejar_en_base(bigint) from public;
revoke execute on function public.seleccion_rechazo_zonal_bloquear(bigint) from public;
grant execute on function public.seleccion_vacante_bloquear(bigint) to anon, authenticated;
grant execute on function public.seleccion_vacante_dejar_en_base(bigint) to anon, authenticated;
grant execute on function public.seleccion_rechazo_zonal_bloquear(bigint) to anon, authenticated;

-- Carga inicial: las vacantes que hoy están en APROBADO ZONAL, RECHAZADO ZONAL o COMUNICADO
select count(*) filter (where public.seleccion_bloquear_por_vacante_(b, true)) as bloqueados_ahora
  from public.seleccion_busquedas b
 where b.estado in ('APROBADO ZONAL', 'RECHAZADO ZONAL', 'COMUNICADO');
