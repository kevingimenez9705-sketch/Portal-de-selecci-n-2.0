-- ══════════════════════════════════════════════════════════════════════════
--  Regional y zonal de las vacantes desde el Mapa de equipos (organigrama)
-- ──────────────────────────────────────────────────────────────────────────
--  Desde el 02/12/2026 el regional y el zonal de una vacante salen del Mapa de
--  equipos (seleccion_locales, cargado con sql/organigrama.sql), no de lo que
--  traiga la planilla de Solicitudes o el formulario:
--   · al crearse (planilla de Solicitudes, importación, alta manual, reapertura);
--   · al pasar a ENVIADO A ZONAL → así el Apps Script la copia a la hoja del
--     regional que corresponde hoy. Si esa misma persona ya está copiada en la
--     hoja de un regional, no se toca;
--   · si cambia el local o la marca de una vacante que nunca se envió.
--  Lo ya enviado al zonal queda como está. Si el local no está en el Mapa (o no
--  tiene regional), la vacante conserva lo que traía.
--  Nombres ambiguos ("SABORES SANTA FE" = "SANTA FE 1" o "SANTA FE (PROVINCIA)"):
--  primero el nombre exacto y después el local que coincide con lo que ya tenía.
--
--  CÓMO EJECUTAR: Supabase → ats-gastronomico → SQL Editor → pegar todo → Run.
--  Se puede volver a correr sin problema.
-- ══════════════════════════════════════════════════════════════════════════

-- EXTREMAS LEZAMA: local nuevo de Marianela Mazzeo (regional Facundo Aramburo)
update public.seleccion_locales
   set regional = 'FACUNDO ARAMBURO', zonal = 'MARIANELA MAZZEO', activo = true,
       selector = coalesce(selector, 'Gustavo')   -- el de la mayoría de su zonal
 where marca = 'Hamburguesas Extremas' and local = 'EXTREMAS LEZAMA';

-- Regional y zonal del local según el Mapa de equipos
create or replace function public.seleccion_mapa_local_(p_marca text, p_local text, p_regional text default null, p_zonal text default null)
returns table (regional text, zonal text)
language sql stable security definer set search_path = public as $$   -- definer: usa seleccion_norm_ (cerrada al público)
    select l.regional, l.zonal
      from seleccion_locales l
     where l.marca = p_marca and nullif(trim(l.regional), '') is not null
       and (seleccion_clave_local_(l.local) = seleccion_clave_local_(p_local)
         or seleccion_clave_local_(p_local) in (select seleccion_clave_local_(a) from unnest(coalesce(l.alias, '{}')) a))
     order by (seleccion_norm_(l.local) = seleccion_norm_(p_local)) desc,
              (seleccion_norm_(l.regional) = seleccion_norm_(p_regional)
               and seleccion_norm_(l.zonal) is not distinct from seleccion_norm_(p_zonal)) desc nulls last,
              l.activo desc nulls last, l.id
     limit 1
$$;

create or replace function public.seleccion_busquedas_mapa_() returns trigger
language plpgsql security definer set search_path = public as $$   -- definer: el portal entra como anon y seleccion_norm_ está cerrada al público
declare
    m record;
    v_clave text;
begin
    if tg_op = 'UPDATE' then
        if coalesce(new.status, '') not in ('Proceso', 'Pausada') then return new; end if;
        if new.estado = 'ENVIADO A ZONAL' and old.estado is distinct from new.estado then
            -- La misma persona ya está en la hoja de un regional: queda donde está
            if old.zonal_copiado is not null then
                v_clave := seleccion_zonal_id_(new, (select p.id_postulante from seleccion_postulantes p where p.id = new.postulante_id));
                if old.zonal_clave = v_clave then return new; end if;
            end if;
        elsif not ((new.local is distinct from old.local or new.marca is distinct from old.marca)
                   and old.enviado_zonal is null and old.zonal_copiado is null) then
            return new;
        end if;
    end if;
    select * into m from seleccion_mapa_local_(new.marca, new.local, new.regional, new.zonal);
    if m.regional is not null then
        new.regional := m.regional;
        new.zonal := coalesce(nullif(trim(m.zonal), ''), new.zonal);
    end if;
    return new;
end;
$$;

drop trigger if exists seleccion_busquedas_mapa on public.seleccion_busquedas;
create trigger seleccion_busquedas_mapa
    before insert or update of estado, local, marca on public.seleccion_busquedas
    for each row execute function public.seleccion_busquedas_mapa_();

-- Ayudantes internos: solo el trigger los usa
revoke execute on function public.seleccion_mapa_local_(text, text, text, text) from public, anon, authenticated;
revoke execute on function public.seleccion_busquedas_mapa_() from public, anon, authenticated;
