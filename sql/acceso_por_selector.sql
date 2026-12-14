-- ══════════════════════════════════════════════════════════════════════════
--  CÓDIGO PERSONAL POR SELECTOR
-- ──────────────────────────────────────────────────────────────────────────
--  Correr DESPUÉS de codigo_equipo.sql.
--
--  · El código del equipo no cambia: entra con acceso completo (admin) y lo
--    siguen usando el Apps Script y las sincronizaciones.
--  · Cada selector puede tener un código personal (se lo da Equipo en el portal,
--    entrando con el código del equipo). Con ese código entra al portal igual que
--    con el del equipo, y el portal le muestra solo sus vacantes y le oculta
--    Estadísticas. El filtro es de pantalla: la base le responde todo.
--  · Mientras nadie tenga código personal, el portal funciona igual que antes.
--  · Los códigos distinguen mayúsculas: "Sur" no es lo mismo que "sur".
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

create or replace function public.seleccion_hash_header_() returns text
language sql stable set search_path = public, extensions as $$
    select seleccion_hash_codigo_(current_setting('request.headers', true)::json ->> 'x-codigo-equipo');
$$;

-- Solo el código del equipo (lo que antes hacía seleccion_codigo_ok)
create or replace function public.seleccion_codigo_equipo_ok() returns boolean
language sql stable security definer set search_path = public, extensions as $$
    select exists (select 1 from seleccion_config c where c.codigo_hash = seleccion_hash_header_());
$$;

-- Selector dueño del código personal que vino en la consulta (null si no es uno personal válido)
create or replace function public.seleccion_mi_selector() returns text
language sql stable security definer set search_path = public, extensions as $$
    select e.nombre
    from seleccion_codigos c join seleccion_equipo e on e.id = c.equipo_id
    where e.activo and c.codigo_hash = seleccion_hash_header_()
    limit 1;
$$;

-- Todas las reglas de acceso y funciones del portal usan seleccion_codigo_ok():
-- desde ahora aceptan el código del equipo o uno personal válido.
create or replace function public.seleccion_codigo_ok() returns boolean
language sql stable security definer set search_path = public, extensions as $$
    select seleccion_codigo_equipo_ok() or seleccion_mi_selector() is not null;
$$;

-- Login del portal: { ok, rol: 'admin' | 'selector', selector }
create or replace function public.seleccion_mi_acceso() returns jsonb
language sql stable security definer set search_path = public as $$
    select case
        when seleccion_codigo_equipo_ok() then jsonb_build_object('ok', true, 'rol', 'admin')
        when seleccion_mi_selector() is not null
            then jsonb_build_object('ok', true, 'rol', 'selector', 'selector', seleccion_mi_selector())
        else jsonb_build_object('ok', false)
    end;
$$;
grant execute on function public.seleccion_mi_acceso() to anon, authenticated;

-- ── Definir, cambiar o quitar el código personal (solo con el código del equipo) ──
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
    if length(trim(nuevo)) < 3 then
        raise exception 'El código tiene que tener al menos 3 caracteres';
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
    if not seleccion_codigo_equipo_ok() then
        raise exception 'Solo con el código del equipo' using errcode = '42501';
    end if;
    return seleccion_guardar_codigo_selector_(p_equipo_id, nuevo);
end;
$$;
grant execute on function public.seleccion_definir_codigo_selector(bigint, text) to anon, authenticated;

-- Equipo (con el código del equipo): quiénes ya tienen código personal
create or replace function public.seleccion_codigos_cargados() returns setof bigint
language sql stable security definer set search_path = public as $$
    select equipo_id from seleccion_codigos where seleccion_codigo_equipo_ok();
$$;
grant execute on function public.seleccion_codigos_cargados() to anon, authenticated;

-- ══════════════════════════════════════════════════════════════════════════
--  DESHACER (los códigos personales dejan de servir; el del equipo sigue igual)
-- ──────────────────────────────────────────────────────────────────────────
-- create or replace function public.seleccion_codigo_ok() returns boolean
-- language sql stable security definer set search_path = public, extensions as $$
--     select public.seleccion_codigo_equipo_ok();
-- $$;
-- delete from public.seleccion_codigos;
