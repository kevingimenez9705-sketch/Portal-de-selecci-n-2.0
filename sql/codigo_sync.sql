-- ══════════════════════════════════════════════════════════════════════════
--  CÓDIGO SOLO PARA LA SINCRONIZACIÓN CON DRIVE
-- ──────────────────────────────────────────────────────────────────────────
--  Correr DESPUÉS de acceso_por_selector.sql (si se vuelve a correr ese, correr
--  también este: los dos definen seleccion_codigo_ok).
--
--  El Apps Script (SincronizarBase.gs) guarda el código del equipo. Si se cambia
--  el código del equipo y no se toca el script, la sincronización se corta.
--  Con esto el código que tiene guardado el script sigue valiendo, pero SOLO para
--  las funciones de la sincronización: no entra al portal ni lee las tablas.
--
--  CÓMO EJECUTAR: Supabase → ats-gastronomico → SQL Editor → pegá todo y Run.
--  Después, una sola vez, con el código que tiene guardado el Apps Script (no dejarlo escrito acá):
--    update public.seleccion_config set sync_hash = public.seleccion_hash_codigo_('EL-CODIGO-DEL-SCRIPT') where id = 1;
--
--  PARA SACARLO, cuando el Apps Script ya tenga el código nuevo (guardarCodigoPortal):
--    update public.seleccion_config set sync_hash = null where id = 1;
-- ══════════════════════════════════════════════════════════════════════════

alter table public.seleccion_config add column if not exists sync_hash text;

-- request.path es la ruta que pidió la consulta ("/rpc/seleccion_sync_postulantes"): la pone la API, no el que llama
create or replace function public.seleccion_codigo_sync_ok_() returns boolean
language sql stable set search_path = public, extensions as $$
    select substring(coalesce(current_setting('request.path', true), '') from '(?:^|/)rpc/([a-z_]+)$') = any (array[
               'seleccion_web_pendientes', 'seleccion_web_en_planilla', 'seleccion_sync_postulantes', 'seleccion_sync_bloqueados',
               'seleccion_desbloqueos_pendientes', 'seleccion_desbloqueos_hechos', 'seleccion_sync_ingresos',
               'seleccion_zonal_pendientes', 'seleccion_zonal_marcar', 'seleccion_zonal_respuestas',
               'seleccion_onb_pendientes', 'seleccion_onb_resultado', 'seleccion_asignaciones_sync'])
       and exists (select 1 from seleccion_config c where c.sync_hash = seleccion_hash_header_());
$$;
revoke execute on function public.seleccion_codigo_sync_ok_() from public, anon, authenticated;

create or replace function public.seleccion_codigo_ok() returns boolean
language sql stable security definer set search_path = public, extensions as $$
    select seleccion_codigo_equipo_ok() or seleccion_mi_selector() is not null or coalesce(seleccion_codigo_sync_ok_(), false);
$$;
