-- ══════════════════════════════════════════════════════════════════════════
--  Localidades nuevas en "¿Dónde vivís?" y zonas corregidas
-- ──────────────────────────────────────────────────────────────────────────
--  - Nuevas: Beccar (Norte), Monserrat, Balvanera y Villa Crespo (CABA).
--  - Zárate y Campana pasan a Norte, Lezama a Sur, los locales de Liniers a
--    CABA y Extremas Luján a Oeste.
--  Las vacantes y los postulantes ya cargados conservan su zona.
--
--  CÓMO EJECUTAR: Supabase → ats-gastronomico → SQL Editor → pegar todo → Run.
--  Se puede volver a correr sin problema.
-- ══════════════════════════════════════════════════════════════════════════

insert into public.seleccion_zonas (localidad, zona) values
    ('Beccar', 'Norte'), ('Monserrat', 'CABA'), ('Balvanera', 'CABA'), ('Villa Crespo', 'CABA'),
    ('Zárate', 'Norte'), ('Campana', 'Norte'), ('Lezama', 'Sur')
on conflict (localidad) do update set zona = excluded.zona;

update public.seleccion_locales l set zona = v.zona
  from (values ('ZARATE', 'Norte'), ('CAMPANA', 'Norte'), ('LEZAMA', 'Sur'), ('LINIERS', 'CABA'), ('LUJAN', 'Oeste')) v(localidad, zona)
 where public.seleccion_norm_(l.localidad) = v.localidad and l.zona is distinct from v.zona;

update public.seleccion_locales set zona = 'CABA', localidad = 'Villa Crespo'
 where local = 'SABORES VILLA CRESPO' and localidad is null;

-- Extremas Córdoba: "Interior" → Lejanos, como Sabores Córdoba
update public.seleccion_locales set zona = 'Lejanos'
 where local = 'EXTREMAS CORDOBA' and zona = 'Interior';
