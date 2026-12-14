-- ══════════════════════════════════════════════════════════════════════════
--  ACCESO POR SELECTOR: cada selector entra con su código y ve solo sus vacantes
-- ──────────────────────────────────────────────────────────────────────────
--  Correr DESPUÉS de codigo_equipo.sql y bloqueo_por_vacante.sql.
--
--  · El código del equipo no cambia y pasa a ser el acceso de administración:
--    ve y edita todo. Lo siguen usando el Apps Script y las sincronizaciones.
--  · Cada selector tiene un código personal (se define en el portal, en Equipo,
--    entrando con el código del equipo). Con ese código:
--      - Vacantes y sus comentarios: solo las suyas (columna selector).
--      - Base de postulantes: completa (ver y editar).
--      - Equipo, locales, zonas, bloqueados e ingresos: solo lectura.
--      - De las vacantes de otros solo sabe qué postulante está ocupado y en qué
--        estado (seleccion_vacantes_ajenas), para no colocar dos veces a la misma persona.
--      - Estadísticas (cumplimiento), zonal, onboarding y sincronizaciones: no.
--  · Mientras nadie tenga código personal, el portal funciona igual que antes.
--
--  CÓMO EJECUTAR: Supabase → ats-gastronomico → SQL Editor → pegá todo y Run.
--  Para volver atrás: el bloque DESHACER del final.
-- ══════════════════════════════════════════════════════════════════════════

create extension if not exists pgcrypto with schema extensions;

-- ── Códigos personales (hasheados; RLS sin policies = nadie los lee por la API) ──
create table if not exists public.seleccion_codigos (
    equipo_id   bigint primary key references public.seleccion_equipo(id) on delete cascade,
    codigo_hash text not null unique,
    actualizado timestamptz not null default now()
);
alter table public.seleccion_codigos enable row level security;

create or replace function public.seleccion_hash_codigo_(v text) returns text
language sql immutable set search_path = public, extensions as $$
    select encode(extensions.digest(trim(coalesce(v, '')), 'sha256'), 'hex');
$$;

-- Selector dueño del código que vino en la consulta (null con el código del equipo o uno inválido)
create or replace function public.seleccion_mi_selector() returns text
language sql stable security definer set search_path = public, extensions as $$
    select e.nombre
    from seleccion_codigos c join seleccion_equipo e on e.id = c.equipo_id
    where e.activo
      and c.codigo_hash = seleccion_hash_codigo_(current_setting('request.headers', true)::json ->> 'x-codigo-equipo')
    limit 1;
$$;

-- Login del portal: { ok, rol: 'admin' | 'selector', selector }
create or replace function public.seleccion_mi_acceso() returns jsonb
language sql stable security definer set search_path = public as $$
    select case
        when seleccion_codigo_ok() then jsonb_build_object('ok', true, 'rol', 'admin')
        when seleccion_mi_selector() is not null
            then jsonb_build_object('ok', true, 'rol', 'selector', 'selector', seleccion_mi_selector())
        else jsonb_build_object('ok', false)
    end;
$$;
grant execute on function public.seleccion_mi_acceso() to anon, authenticated;

-- ── Vacantes: con el código del equipo, todas; con uno personal, solo las del selector ──
drop policy if exists "Portal: código del equipo" on public.seleccion_busquedas;
drop policy if exists "Portal: equipo o selector" on public.seleccion_busquedas;
create policy "Portal: equipo o selector" on public.seleccion_busquedas for all to anon, authenticated
    using ((select public.seleccion_codigo_ok())
        or lower(trim(selector)) = (select lower(trim(public.seleccion_mi_selector()))))
    with check ((select public.seleccion_codigo_ok())
        or lower(trim(selector)) = (select lower(trim(public.seleccion_mi_selector()))));

-- Comentarios: los de las vacantes que se ven (el exists respeta la regla de arriba)
drop policy if exists "Portal: código del equipo" on public.seleccion_comentarios;
drop policy if exists "Portal: equipo o selector" on public.seleccion_comentarios;
create policy "Portal: equipo o selector" on public.seleccion_comentarios for all to anon, authenticated
    using ((select public.seleccion_codigo_ok())
        or ((select public.seleccion_mi_selector()) is not null
            and exists (select 1 from public.seleccion_busquedas b where b.id = busqueda_id)))
    with check ((select public.seleccion_codigo_ok())
        or ((select public.seleccion_mi_selector()) is not null
            and exists (select 1 from public.seleccion_busquedas b where b.id = busqueda_id)));

-- Base de postulantes completa para los selectores (se suma a "Portal: código del equipo")
drop policy if exists "Portal: selector" on public.seleccion_postulantes;
create policy "Portal: selector" on public.seleccion_postulantes for all to anon, authenticated
    using ((select public.seleccion_mi_selector()) is not null)
    with check ((select public.seleccion_mi_selector()) is not null);

-- Solo lectura para los selectores (escribir sigue siendo con el código del equipo)
do $$
declare t text;
begin
    foreach t in array array['seleccion_equipo', 'seleccion_locales', 'seleccion_zonas', 'seleccion_bloqueados', 'seleccion_ingresos'] loop
        execute format('drop policy if exists "Portal: selector lee" on public.%I', t);
        execute format('create policy "Portal: selector lee" on public.%I for select to anon, authenticated using ((select public.seleccion_mi_selector()) is not null)', t);
    end loop;
end $$;

-- ── Postulantes ocupados en vacantes de otros selectores (sin datos de la vacante) ──
create or replace function public.seleccion_vacantes_ajenas()
returns table (id bigint, postulante_id bigint, estado text, status text, archivada timestamptz, ingreso date)
language sql stable security definer set search_path = public as $$
    select b.id, b.postulante_id, b.estado, b.status, b.archivada, b.ingreso
    from seleccion_busquedas b
    cross join lateral (select seleccion_mi_selector() as s) m
    where m.s is not null
      and b.postulante_id is not null
      and lower(trim(coalesce(b.selector, ''))) <> lower(trim(m.s));
$$;
grant execute on function public.seleccion_vacantes_ajenas() to anon, authenticated;

-- ── "Enviar a BLOQUEADOS" y "Dejar en base": también el selector de esa vacante ──
create or replace function public.seleccion_puede_vacante_(p_id bigint) returns boolean
language sql stable security definer set search_path = public as $$
    select seleccion_codigo_ok() or exists (
        select 1 from seleccion_busquedas b
        where b.id = p_id and lower(trim(b.selector)) = lower(trim(seleccion_mi_selector())));
$$;

-- Se cambia solo el control de acceso de las funciones que ya están en la base (el resto queda igual)
do $$
declare f text; def text;
begin
    foreach f in array array['public.seleccion_vacante_bloquear(bigint)', 'public.seleccion_vacante_dejar_en_base(bigint)'] loop
        def := pg_get_functiondef(f::regprocedure);
        continue when position('seleccion_puede_vacante_(p_id)' in def) > 0;   -- ya aplicado
        if position('if not seleccion_codigo_ok() then' in def) = 0 then
            raise exception 'No encontré el control de código en %: revisarlo a mano', f;
        end if;
        execute replace(def, 'if not seleccion_codigo_ok() then', 'if not seleccion_puede_vacante_(p_id) then');
    end loop;
end $$;

-- ── Definir, cambiar o quitar el código personal ──
-- Desde el SQL Editor:  select seleccion_guardar_codigo_selector_(<id de seleccion_equipo>, 'codigo-nuevo');
-- (con '' se quita). Desde el portal lo hace Equipo con seleccion_definir_codigo_selector.
create or replace function public.seleccion_guardar_codigo_selector_(p_equipo_id bigint, nuevo text) returns text
language plpgsql volatile security definer set search_path = public, extensions as $$
declare h text := seleccion_hash_codigo_(nuevo);
begin
    if not exists (select 1 from seleccion_equipo where id = p_equipo_id) then
        raise exception 'No existe esa persona en el equipo';
    end if;
    if trim(coalesce(nuevo, '')) = '' then
        delete from seleccion_codigos where equipo_id = p_equipo_id;
        return 'Código quitado';
    end if;
    if length(trim(nuevo)) < 8 then
        raise exception 'El código tiene que tener al menos 8 caracteres';
    end if;
    if exists (select 1 from seleccion_config where codigo_hash = h) then
        raise exception 'No puede ser igual al código del equipo';
    end if;
    if exists (select 1 from seleccion_codigos where codigo_hash = h and equipo_id <> p_equipo_id) then
        raise exception 'Ese código ya lo tiene otra persona del equipo';
    end if;
    insert into seleccion_codigos (equipo_id, codigo_hash) values (p_equipo_id, h)
    on conflict (equipo_id) do update set codigo_hash = excluded.codigo_hash, actualizado = now();
    return 'Código guardado';
end;
$$;
revoke execute on function public.seleccion_guardar_codigo_selector_(bigint, text) from public, anon, authenticated;

create or replace function public.seleccion_definir_codigo_selector(p_equipo_id bigint, nuevo text) returns text
language plpgsql volatile security definer set search_path = public as $$
begin
    if not seleccion_codigo_ok() then
        raise exception 'Solo con el código del equipo' using errcode = '42501';
    end if;
    return seleccion_guardar_codigo_selector_(p_equipo_id, nuevo);
end;
$$;
grant execute on function public.seleccion_definir_codigo_selector(bigint, text) to anon, authenticated;

-- Equipo (con el código del equipo): quiénes ya tienen código personal
create or replace function public.seleccion_codigos_cargados() returns setof bigint
language sql stable security definer set search_path = public as $$
    select equipo_id from seleccion_codigos where seleccion_codigo_ok();
$$;
grant execute on function public.seleccion_codigos_cargados() to anon, authenticated;

-- ══════════════════════════════════════════════════════════════════════════
--  DESHACER (vuelve al código único; los códigos personales dejan de servir)
-- ──────────────────────────────────────────────────────────────────────────
-- drop policy if exists "Portal: equipo o selector" on public.seleccion_busquedas;
-- drop policy if exists "Portal: equipo o selector" on public.seleccion_comentarios;
-- create policy "Portal: código del equipo" on public.seleccion_busquedas for all to anon, authenticated
--     using ((select public.seleccion_codigo_ok())) with check ((select public.seleccion_codigo_ok()));
-- create policy "Portal: código del equipo" on public.seleccion_comentarios for all to anon, authenticated
--     using ((select public.seleccion_codigo_ok())) with check ((select public.seleccion_codigo_ok()));
-- drop policy if exists "Portal: selector" on public.seleccion_postulantes;
-- drop policy if exists "Portal: selector lee" on public.seleccion_equipo;
-- drop policy if exists "Portal: selector lee" on public.seleccion_locales;
-- drop policy if exists "Portal: selector lee" on public.seleccion_zonas;
-- drop policy if exists "Portal: selector lee" on public.seleccion_bloqueados;
-- drop policy if exists "Portal: selector lee" on public.seleccion_ingresos;
-- delete from public.seleccion_codigos;
