-- ══════════════════════════════════════════════════════════════════════════
--  Ajuste de sql/bloqueo_por_vacante.sql (correr después de ese archivo)
-- ──────────────────────────────────────────────────────────────────────────
--  Reglas:
--   - COMUNICADO (ingresó): la persona pasa a BLOQUEADOS sin preguntar, cuando cierra la semana
--     en que pasó a COMUNICADO (tarea diaria de pg_cron, 00:15 de Buenos Aires).
--   - RECHAZADO ZONAL: pasa a BLOQUEADOS y el portal pregunta "Dejar en base" / "Bloquear".
--   - APROBADO ZONAL: ya NO bloquea; la persona sigue en la vacante.
--   - Al sacar a alguien de la vacante (Liberar o Reemplazar), en cualquier estado, el
--     portal pregunta si va a BLOQUEADOS (motivo "NO AVANZA · <local>" si el estado no
--     tiene motivo propio) o vuelve a la base.
--  Desbloqueos en la planilla: cuando el portal quita un bloqueo que ya estaba copiado a la
--  pestaña BLOQUEADOS, deja un pedido en seleccion_desbloqueos y el Apps Script
--  SincronizarPortal pone ACTIVO = NO en esas filas (ya no hace falta hacerlo a mano).
--  Carga única: se desbloquea a quienes quedaron bloqueados por APROBADO ZONAL.
--
--  CÓMO EJECUTAR: Supabase → ats-gastronomico → SQL Editor → pegar todo → Run.
-- ══════════════════════════════════════════════════════════════════════════

-- Motivo del bloqueo automático según el estado (APROBADO ZONAL ya no bloquea)
create or replace function public.seleccion_motivo_bloqueo_(estado text) returns text
language sql immutable as $$
    select case estado when 'RECHAZADO ZONAL' then 'RECHAZADO ZONAL'
                       when 'COMUNICADO' then 'INGRESÓ' end;
$$;

-- Motivos que pone el portal por una vacante (incluye los APROBADO ZONAL que ya existen y NO AVANZA)
create or replace function public.seleccion_es_bloqueo_vacante_(motivo text) returns boolean
language sql immutable set search_path = public as $$
    select seleccion_norm_(motivo) like any (array['%RECHAZ%ZONAL%', '%APROB%ZONAL%', 'INGRES%', 'NO AVANZA%']);
$$;

-- Pedidos de desbloqueo para la pestaña BLOQUEADOS (los cumple el Apps Script)
create table if not exists public.seleccion_desbloqueos (
    id        bigint generated always as identity primary key,
    dni       text,
    cuil      text,
    mail      text,
    motivos   text[] not null,   -- comienzo del motivo, normalizado como en el Apps Script ('aprobado zonal', 'ingreso'…)
    creado    timestamptz not null default now(),
    hecho     timestamptz
);
alter table public.seleccion_desbloqueos enable row level security;

-- Bloquea a la persona de la vacante. p_motivo: motivo a usar (si no, el del estado de la vacante).
drop function if exists public.seleccion_bloquear_por_vacante_(public.seleccion_busquedas, boolean);
create or replace function public.seleccion_bloquear_por_vacante_(b public.seleccion_busquedas, desde_cero boolean default false,
    p_motivo text default null)
returns boolean language plpgsql security definer set search_path = public as $$
declare
    p seleccion_postulantes;
    k record;
    v_motivo text := coalesce(p_motivo, seleccion_motivo_bloqueo_(b.estado));
begin
    if v_motivo is null or (p_motivo is null and b.dejar_en_base) then return false; end if;
    if coalesce(trim(b.nombre), '') in ('', '-') and b.postulante_id is null then return false; end if;

    p := seleccion_persona_vacante_(b);
    select * into k from seleccion_claves_vacante_(b, p);
    if k.v_dni is null and k.v_cuil is null and k.v_mail is null and k.v_tel is null then return false; end if;

    if desde_cero and exists (select 1 from seleccion_bloqueos_de_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel) x
                               where seleccion_es_bloqueo_vacante_(x.motivo)) then
        return false;
    end if;

    if not exists (select 1 from seleccion_bloqueos_de_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel) x where x.activo) then
        insert into seleccion_bloqueados (dni, cuil, nombre, apellido, mail, tel, localidad, motivo, activo, origen)
        values (coalesce(nullif(regexp_replace(coalesce(b.dni, ''), '\D', '', 'g'), ''), p.dni), k.v_cuil,
                coalesce(nullif(trim(b.nombre), ''), p.nombre), coalesce(nullif(trim(b.apellido), ''), p.apellido),
                k.v_mail, coalesce(nullif(trim(b.tel), ''), p.telefono), coalesce(nullif(trim(b.localidad), ''), p.localidad),
                v_motivo || coalesce(' · ' || nullif(trim(b.local), ''), ''), true, 'PORTAL');
    end if;

    if p.id is not null then
        update seleccion_postulantes set estado = 'Bloqueado'
         where id = p.id and estado not in ('Bloqueado', 'Descartado');
    end if;
    return true;
end;
$$;

-- Quita los bloqueos de la persona cuyo motivo cumple p_patrones (like, sobre seleccion_norm_):
-- lo no copiado a la planilla se borra; lo copiado se desactiva y se pide el desbloqueo al Apps Script.
-- Devuelve si quedó algún bloqueo activo (de otro motivo).
create or replace function public.seleccion_quitar_bloqueos_(v_dni text, v_cuil text, v_mail text, v_tel text, p_patrones text[])
returns boolean language plpgsql security definer set search_path = public as $$
declare v_pedir boolean;
begin
    if v_dni is null and v_cuil is null and v_mail is null and v_tel is null then return false; end if;
    select coalesce(bool_or(x.origen = 'PLANILLA' or x.en_planilla is not null), false) into v_pedir
      from seleccion_bloqueos_de_(v_dni, v_cuil, v_mail, v_tel) x
     where x.activo and seleccion_norm_(x.motivo) like any (p_patrones);
    delete from seleccion_bloqueados x
     where x.id in (select y.id from seleccion_bloqueos_de_(v_dni, v_cuil, v_mail, v_tel) y
                     where y.origen = 'PORTAL' and y.en_planilla is null and seleccion_norm_(y.motivo) like any (p_patrones));
    update seleccion_bloqueados x set activo = false
     where x.id in (select y.id from seleccion_bloqueos_de_(v_dni, v_cuil, v_mail, v_tel) y
                     where y.activo and seleccion_norm_(y.motivo) like any (p_patrones));
    if v_pedir and (v_dni is not null or v_cuil is not null or v_mail is not null) then
        insert into seleccion_desbloqueos (dni, cuil, mail, motivos)
        values (v_dni, v_cuil, v_mail,
                array(select distinct case when pt like '%RECHAZ%' then 'rechazado zonal' when pt like '%APROB%' then 'aprobado zonal'
                                           when pt like 'INGRES%' then 'ingreso' else 'no avanza' end
                        from unnest(p_patrones) pt));
    end if;
    return exists (select 1 from seleccion_bloqueos_de_(v_dni, v_cuil, v_mail, v_tel) x where x.activo);
end;
$$;

-- Trigger: solo RECHAZADO ZONAL y COMUNICADO bloquean
drop trigger if exists seleccion_busquedas_bloqueo on public.seleccion_busquedas;
create trigger seleccion_busquedas_bloqueo
    after insert or update of estado on public.seleccion_busquedas
    for each row when (new.estado in ('RECHAZADO ZONAL', 'COMUNICADO') and not new.dejar_en_base)
    execute function public.seleccion_busquedas_bloqueo_();

-- Portal: "Enviar a BLOQUEADOS" (desde el detalle, o al liberar / reemplazar a la persona), en cualquier estado.
create or replace function public.seleccion_vacante_bloquear(p_id bigint) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare b seleccion_busquedas;
begin
    if not seleccion_codigo_ok() then
        raise exception 'Código del equipo inválido' using errcode = '42501';
    end if;
    update seleccion_busquedas set dejar_en_base = false where id = p_id returning * into b;
    if not found then return jsonb_build_object('ok', false, 'motivo', 'no_existe'); end if;
    if not seleccion_bloquear_por_vacante_(b, false, coalesce(seleccion_motivo_bloqueo_(b.estado), 'NO AVANZA')) then
        return jsonb_build_object('ok', false, 'motivo', 'sin_datos');
    end if;
    return jsonb_build_object('ok', true);
end;
$$;

-- Portal: "Dejar en base" (al rechazar, al liberar / reemplazar, o desde el detalle).
create or replace function public.seleccion_vacante_dejar_en_base(p_id bigint) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare
    b seleccion_busquedas;
    p seleccion_postulantes;
    k record;
    v_sigue boolean := false;
    v_pedido bigint;
begin
    if not seleccion_codigo_ok() then
        raise exception 'Código del equipo inválido' using errcode = '42501';
    end if;
    update seleccion_busquedas set dejar_en_base = true where id = p_id returning * into b;
    if not found then return jsonb_build_object('ok', false, 'motivo', 'no_existe'); end if;

    p := seleccion_persona_vacante_(b);
    select * into k from seleccion_claves_vacante_(b, p);
    select max(id) into v_pedido from seleccion_desbloqueos;
    v_sigue := seleccion_quitar_bloqueos_(k.v_dni, k.v_cuil, k.v_mail, k.v_tel,
                                          array['%RECHAZ%ZONAL%', '%APROB%ZONAL%', 'INGRES%', 'NO AVANZA%']);
    if p.id is not null and not v_sigue then
        update seleccion_postulantes set estado = 'En espera' where id = p.id and estado = 'Bloqueado';
    end if;
    return jsonb_build_object('ok', true, 'sigue_bloqueado', v_sigue,
        'en_planilla', exists (select 1 from seleccion_desbloqueos where id > coalesce(v_pedido, 0)));
end;
$$;

-- Apps Script: pedidos de desbloqueo pendientes / cumplidos
create or replace function public.seleccion_desbloqueos_pendientes() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
    if not (seleccion_codigo_ok() or current_user = 'service_role') then
        raise exception 'Código del equipo inválido' using errcode = '42501';
    end if;
    return coalesce((select jsonb_agg(jsonb_build_object('id', id, 'dni', dni, 'cuil', cuil, 'mail', mail, 'motivos', motivos) order by id)
                       from seleccion_desbloqueos where hecho is null), '[]'::jsonb);
end;
$$;

create or replace function public.seleccion_desbloqueos_hechos(ids bigint[]) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare n int;
begin
    if not (seleccion_codigo_ok() or current_user = 'service_role') then
        raise exception 'Código del equipo inválido' using errcode = '42501';
    end if;
    update seleccion_desbloqueos set hecho = now() where id = any(ids) and hecho is null;
    get diagnostics n = row_count;
    return jsonb_build_object('hechos', n);
end;
$$;

revoke execute on function public.seleccion_bloquear_por_vacante_(public.seleccion_busquedas, boolean, text) from public, anon, authenticated;
revoke execute on function public.seleccion_quitar_bloqueos_(text, text, text, text, text[]) from public, anon, authenticated;
revoke execute on function public.seleccion_desbloqueos_pendientes() from public;
revoke execute on function public.seleccion_desbloqueos_hechos(bigint[]) from public;
grant execute on function public.seleccion_desbloqueos_pendientes() to anon, authenticated;
grant execute on function public.seleccion_desbloqueos_hechos(bigint[]) to anon, authenticated;

-- Carga única: desbloquear a quienes quedaron bloqueados por APROBADO ZONAL
-- (se deja como está a quien no le interesa la propuesta: ese bloqueo viene de la planilla)
do $$
declare r record; v_sigue boolean;
begin
    for r in select distinct nullif(ltrim(regexp_replace(coalesce(x.dni, ''), '\D', '', 'g'), '0'), '') dni,
                    nullif(regexp_replace(coalesce(x.cuil, ''), '\D', '', 'g'), '') cuil,
                    nullif(lower(trim(coalesce(x.mail, ''))), '') mail
               from seleccion_bloqueados x
              where x.activo and seleccion_norm_(x.motivo) like '%APROB%ZONAL%'
    loop
        v_sigue := seleccion_quitar_bloqueos_(r.dni, r.cuil, r.mail, null, array['%APROB%ZONAL%']);
        if not v_sigue then
            update seleccion_postulantes t set estado = 'En espera'
             where t.estado = 'Bloqueado' and coalesce(t.interesado, '') <> 'No'
               and ((r.dni is not null and ltrim(regexp_replace(coalesce(t.dni, ''), '\D', '', 'g'), '0') = r.dni)
                 or (r.mail is not null and lower(trim(coalesce(t.email, ''))) = r.mail));
        end if;
    end loop;
end $$;

-- ── Ajustes aplicados después ─────────────────────────────────────────────

-- Desbloqueos también por teléfono (filas de la planilla sin DNI ni mail)
alter table public.seleccion_desbloqueos add column if not exists tel text;
-- (seleccion_quitar_bloqueos_ guarda v_tel en tel y seleccion_desbloqueos_pendientes lo devuelve:
--  ver la versión aplicada en Supabase, migración desbloqueos_tel)

-- COMUNICADO bloquea al cerrar su semana
alter table public.seleccion_busquedas add column if not exists bloqueo_aplicado timestamptz;

create or replace function public.seleccion_busquedas_dejar_en_base_reset_() returns trigger
language plpgsql set search_path = public as $$
begin
    if new.estado is distinct from old.estado then
        if new.dejar_en_base is not distinct from old.dejar_en_base then new.dejar_en_base := false; end if;
        new.bloqueo_aplicado := null;
    end if;
    return new;
end;
$$;

drop trigger if exists seleccion_busquedas_bloqueo on public.seleccion_busquedas;
create trigger seleccion_busquedas_bloqueo
    after insert or update of estado on public.seleccion_busquedas
    for each row when (new.estado = 'RECHAZADO ZONAL' and not new.dejar_en_base)
    execute function public.seleccion_busquedas_bloqueo_();

create or replace function public.seleccion_bloquear_comunicados_cerrados() returns int
language plpgsql security definer set search_path = public as $$
declare b seleccion_busquedas; n int := 0;
begin
    for b in select * from seleccion_busquedas
              where estado = 'COMUNICADO' and bloqueo_aplicado is null and not dejar_en_base
                and date_trunc('week', coalesce(fecha_estado, ingreso, (creado at time zone 'America/Argentina/Buenos_Aires')::date))::date + 7
                    <= (now() at time zone 'America/Argentina/Buenos_Aires')::date
              order by id
    loop
        if seleccion_bloquear_por_vacante_(b) then n := n + 1; end if;
        update seleccion_busquedas set bloqueo_aplicado = now() where id = b.id;
    end loop;
    return n;
end;
$$;
revoke execute on function public.seleccion_bloquear_comunicados_cerrados() from public, anon, authenticated;

select cron.unschedule(jobid) from cron.job where jobname = 'bloquear_comunicados_cerrados';
select cron.schedule('bloquear_comunicados_cerrados', '15 3 * * *', 'select public.seleccion_bloquear_comunicados_cerrados()');
