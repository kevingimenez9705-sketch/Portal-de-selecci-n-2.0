-- ══════════════════════════════════════════════════════════════════════════
--  Organigrama oficial → Mapa de equipos (regional y zonal de cada local)
-- ──────────────────────────────────────────────────────────────────────────
--  Fuente: organigramas Sabores Express y Hamburguesas Extremas de Enero 2027
--  (los mismos de data.js en el repo ascensos-). Los de Temporada 2027 van sin
--  regional: el organigrama no lo indica. Desde esta versión la hoja de
--  asignaciones ya no pisa regional/zonal (ver sql/asignaciones.sql): cuando
--  cambie el organigrama se actualiza esta lista y se vuelve a correr.
--  Locales que no están en el portal se crean (con dirección A CONFIRMAR) y cada local
--  toma el selector de la mayoría de su zonal.
--
--  CÓMO EJECUTAR: Supabase → ats-gastronomico → SQL Editor → pegar todo → Run.
--  Se puede volver a correr sin problema.
-- ══════════════════════════════════════════════════════════════════════════

begin;

create temp table org_ (marca text, local text, regional text, zonal text) on commit drop;
insert into org_ values
  ('Sabores Express', 'SABORES LINIERS 1', 'SEBASTIAN CALDERON', 'LESLEY DUARTE'),
  ('Sabores Express', 'SABORES LINIERS 2', 'SEBASTIAN CALDERON', 'LESLEY DUARTE'),
  ('Sabores Express', 'SABORES CIUDADELA', 'SEBASTIAN CALDERON', 'LESLEY DUARTE'),
  ('Sabores Express', 'SABORES POMPEYA', 'SEBASTIAN CALDERON', 'LESLEY DUARTE'),
  ('Sabores Express', 'SABORES VILLA REAL', 'SEBASTIAN CALDERON', 'LESLEY DUARTE'),
  ('Sabores Express', 'SABORES VILLA DEL PARQUE', 'SEBASTIAN CALDERON', 'LESLEY DUARTE'),
  ('Sabores Express', 'SABORES PELLEGRINI', 'SEBASTIAN CALDERON', 'GREISNELL MEJIAS'),
  ('Sabores Express', 'SABORES LAVALLE 1', 'SEBASTIAN CALDERON', 'GREISNELL MEJIAS'),
  ('Sabores Express', 'SABORES TUCUMAN', 'SEBASTIAN CALDERON', 'GREISNELL MEJIAS'),
  ('Sabores Express', 'SABORES FLORIDA', 'SEBASTIAN CALDERON', 'GREISNELL MEJIAS'),
  ('Sabores Express', 'SABORES RETIRO', 'SEBASTIAN CALDERON', 'GREISNELL MEJIAS'),
  ('Sabores Express', 'SABORES URQUIZA', 'SEBASTIAN CALDERON', 'GREISNELL MEJIAS'),
  ('Sabores Express', 'SABORES BELGRANO', 'SEBASTIAN CALDERON', 'DOUGLAS SEPRUM'),
  ('Sabores Express', 'SABORES BOEDO', 'SEBASTIAN CALDERON', 'DOUGLAS SEPRUM'),
  ('Sabores Express', 'SABORES ENTRE RIOS', 'SEBASTIAN CALDERON', 'DOUGLAS SEPRUM'),
  ('Sabores Express', 'SABORES SANTA FE 1', 'SEBASTIAN CALDERON', 'DOUGLAS SEPRUM'),
  ('Sabores Express', 'SABORES LACROZE', 'SEBASTIAN CALDERON', 'DOUGLAS SEPRUM'),   -- próximamente
  ('Sabores Express', 'SABORES PALERMO', 'SEBASTIAN CALDERON', 'DOUGLAS SEPRUM'),   -- próximamente
  ('Sabores Express', 'SABORES CABALLITO 2', 'SEBASTIAN CALDERON', 'EZEQUIEL ACOSTA'),
  ('Sabores Express', 'SABORES CABALLITO 1', 'SEBASTIAN CALDERON', 'EZEQUIEL ACOSTA'),
  ('Sabores Express', 'SABORES PUEYRREDON', 'SEBASTIAN CALDERON', 'EZEQUIEL ACOSTA'),
  ('Sabores Express', 'SABORES PUEYRREDON 2', 'SEBASTIAN CALDERON', 'EZEQUIEL ACOSTA'),
  ('Sabores Express', 'SABORES CONSTITUCION', 'SEBASTIAN CALDERON', 'EZEQUIEL ACOSTA'),
  ('Sabores Express', 'SABORES FLORES 1', 'SEBASTIAN CALDERON', 'EZEQUIEL ACOSTA'),
  ('Sabores Express', 'SABORES BARRACAS', 'SEBASTIAN CALDERON', 'EZEQUIEL ACOSTA'),
  ('Sabores Express', 'SABORES LOMAS DE ZAMORA 3', 'SEBASTIAN CALDERON', 'VANINA DIAZ'),
  ('Sabores Express', 'SABORES LOMAS DE ZAMORA 4', 'SEBASTIAN CALDERON', 'VANINA DIAZ'),
  ('Sabores Express', 'SABORES LOMAS DE ZAMORA 5', 'SEBASTIAN CALDERON', 'VANINA DIAZ'),
  ('Sabores Express', 'SABORES CHILAVERT', 'SEBASTIAN CALDERON', 'VANINA DIAZ'),
  ('Sabores Express', 'SABORES LUGANO', 'SEBASTIAN CALDERON', 'VANINA DIAZ'),
  ('Sabores Express', 'SABORES CORRIENTES 1', 'SEBASTIAN CALDERON', 'ARIANA GOMEZ'),
  ('Sabores Express', 'SABORES CORRIENTES 2', 'SEBASTIAN CALDERON', 'ARIANA GOMEZ'),
  ('Sabores Express', 'SABORES CORRIENTES 3', 'SEBASTIAN CALDERON', 'ARIANA GOMEZ'),
  ('Sabores Express', 'SABORES CORRIENTES 4', 'SEBASTIAN CALDERON', 'ARIANA GOMEZ'),
  ('Sabores Express', 'SABORES FLORES 2', 'SEBASTIAN CALDERON', 'ARIANA GOMEZ'),
  ('Sabores Express', 'SABORES ALBERTI', 'GUSTAVO CABRERA', 'MARIANELLA YNIGUEZ'),
  ('Sabores Express', 'SABORES DEL VISO', 'GUSTAVO CABRERA', 'MARIANELLA YNIGUEZ'),
  ('Sabores Express', 'SABORES GRAND BOURG', 'GUSTAVO CABRERA', 'MARIANELLA YNIGUEZ'),
  ('Sabores Express', 'SABORES PILAR 1', 'GUSTAVO CABRERA', 'MARIANELLA YNIGUEZ'),
  ('Sabores Express', 'SABORES PILAR 2', 'GUSTAVO CABRERA', 'MARIANELLA YNIGUEZ'),
  ('Sabores Express', 'SABORES BELLA VISTA', 'GUSTAVO CABRERA', 'CAMILA FREDES'),
  ('Sabores Express', 'SABORES SANTOS LUGARES', 'GUSTAVO CABRERA', 'CAMILA FREDES'),
  ('Sabores Express', 'SABORES SAN MIGUEL 1', 'GUSTAVO CABRERA', 'CAMILA FREDES'),
  ('Sabores Express', 'SABORES SAN MIGUEL 2', 'GUSTAVO CABRERA', 'CAMILA FREDES'),
  ('Sabores Express', 'SABORES SAN MIGUEL 3', 'GUSTAVO CABRERA', 'CAMILA FREDES'),
  ('Sabores Express', 'SABORES HURLINGHAM 1', 'GUSTAVO CABRERA', 'PAMELA MAIDANA'),
  ('Sabores Express', 'SABORES HURLINGHAM 2', 'GUSTAVO CABRERA', 'PAMELA MAIDANA'),
  ('Sabores Express', 'SABORES CASEROS 1', 'GUSTAVO CABRERA', 'PAMELA MAIDANA'),
  ('Sabores Express', 'SABORES CASEROS 2', 'GUSTAVO CABRERA', 'PAMELA MAIDANA'),
  ('Sabores Express', 'SABORES EL PALOMAR', 'GUSTAVO CABRERA', 'PAMELA MAIDANA'),
  ('Sabores Express', 'SABORES LOMA HERMOSA', 'GUSTAVO CABRERA', 'MELANIE PUEBLAS'),
  ('Sabores Express', 'SABORES ADOLFO SOURDEAUX', 'GUSTAVO CABRERA', 'MELANIE PUEBLAS'),
  ('Sabores Express', 'SABORES TORTUGUITAS', 'GUSTAVO CABRERA', 'MELANIE PUEBLAS'),
  ('Sabores Express', 'SABORES POLVORINES', 'GUSTAVO CABRERA', 'MELANIE PUEBLAS'),
  ('Sabores Express', 'SABORES WILLIAM MORRIS', 'GUSTAVO CABRERA', 'MELANIE PUEBLAS'),
  ('Sabores Express', 'SABORES CROVARA', 'GUSTAVO CABRERA', 'PAMELA JIMENEZ'),
  ('Sabores Express', 'SABORES TAPIALES', 'GUSTAVO CABRERA', 'PAMELA JIMENEZ'),
  ('Sabores Express', 'SABORES LAFERRERE 1', 'GUSTAVO CABRERA', 'PAMELA JIMENEZ'),
  ('Sabores Express', 'SABORES LAFERRERE 2', 'GUSTAVO CABRERA', 'PAMELA JIMENEZ'),
  ('Sabores Express', 'SABORES GONZALEZ CATAN', 'GUSTAVO CABRERA', 'PAMELA JIMENEZ'),
  ('Sabores Express', 'SABORES BENAVIDEZ', 'GUSTAVO CABRERA', 'MAGALI SILVA'),
  ('Sabores Express', 'SABORES TALAR', 'GUSTAVO CABRERA', 'MAGALI SILVA'),
  ('Sabores Express', 'SABORES PACHECO', 'GUSTAVO CABRERA', 'MAGALI SILVA'),
  ('Sabores Express', 'SABORES DON TORCUATO', 'GUSTAVO CABRERA', 'MAGALI SILVA'),
  ('Sabores Express', 'SABORES LA PLATA 1', 'AGUSTIN SBAMPATO', 'FRANCO PEDRAZZA'),
  ('Sabores Express', 'SABORES LA PLATA 2', 'AGUSTIN SBAMPATO', 'FRANCO PEDRAZZA'),
  ('Sabores Express', 'SABORES LA PLATA 3', 'AGUSTIN SBAMPATO', 'FRANCO PEDRAZZA'),
  ('Sabores Express', 'SABORES LA PLATA 4', 'AGUSTIN SBAMPATO', 'FRANCO PEDRAZZA'),
  ('Sabores Express', 'SABORES LEZAMA', 'AGUSTIN SBAMPATO', 'FRANCO PEDRAZZA'),
  ('Sabores Express', 'SABORES ENSENADA', 'AGUSTIN SBAMPATO', 'FRANCO PEDRAZZA'),   -- próximamente
  ('Sabores Express', 'SABORES LA PLATA 5', 'AGUSTIN SBAMPATO', 'FRANCO PEDRAZZA'),   -- próximamente
  ('Sabores Express', 'SABORES BERAZATEGUI 1', 'AGUSTIN SBAMPATO', 'YANINA ERAZO'),
  ('Sabores Express', 'SABORES BERAZATEGUI 2', 'AGUSTIN SBAMPATO', 'YANINA ERAZO'),
  ('Sabores Express', 'SABORES SOLANO', 'AGUSTIN SBAMPATO', 'YANINA ERAZO'),
  ('Sabores Express', 'SABORES VARELA', 'AGUSTIN SBAMPATO', 'YANINA ERAZO'),
  ('Sabores Express', 'SABORES CRUCE VARELA', 'AGUSTIN SBAMPATO', 'YANINA ERAZO'),
  ('Sabores Express', 'SABORES VARELA 2', 'AGUSTIN SBAMPATO', 'YANINA ERAZO'),
  ('Sabores Express', 'SABORES MDQ 1', 'AGUSTIN SBAMPATO', 'LUJAN BRANDAN'),
  ('Sabores Express', 'SABORES MDQ 2', 'AGUSTIN SBAMPATO', 'LUJAN BRANDAN'),
  ('Sabores Express', 'SABORES MDQ 3', 'AGUSTIN SBAMPATO', 'LUJAN BRANDAN'),
  ('Sabores Express', 'SABORES MDQ 4', 'AGUSTIN SBAMPATO', 'LUJAN BRANDAN'),
  ('Sabores Express', 'SABORES MDQ 5', 'AGUSTIN SBAMPATO', 'LUJAN BRANDAN'),
  ('Sabores Express', 'SABORES MDQ 6', 'AGUSTIN SBAMPATO', 'LUJAN BRANDAN'),   -- próximamente
  ('Sabores Express', 'SABORES TANDIL', 'AGUSTIN SBAMPATO', 'LUJAN BRANDAN'),   -- próximamente
  ('Sabores Express', 'SABORES EL JAGUEL', 'AGUSTIN SBAMPATO', 'TOMAS MORENO'),
  ('Sabores Express', 'SABORES MONTE GRANDE 1', 'AGUSTIN SBAMPATO', 'TOMAS MORENO'),
  ('Sabores Express', 'SABORES MONTE GRANDE 2', 'AGUSTIN SBAMPATO', 'TOMAS MORENO'),
  ('Sabores Express', 'SABORES TRISTAN SUAREZ', 'AGUSTIN SBAMPATO', 'TOMAS MORENO'),
  ('Sabores Express', 'SABORES GLEW', 'AGUSTIN SBAMPATO', 'TOMAS MORENO'),
  ('Sabores Express', 'SABORES EZEIZA', 'AGUSTIN SBAMPATO', 'TOMAS MORENO'),
  ('Sabores Express', 'SABORES BURZACO', 'AGUSTIN SBAMPATO', 'TOMAS MORENO'),   -- próximamente
  ('Sabores Express', 'SABORES CLAYPOLE', 'AGUSTIN SBAMPATO', 'CAMILA CARRANZA'),
  ('Sabores Express', 'SABORES QUILMES 1', 'AGUSTIN SBAMPATO', 'CAMILA CARRANZA'),
  ('Sabores Express', 'SABORES QUILMES 2', 'AGUSTIN SBAMPATO', 'CAMILA CARRANZA'),
  ('Sabores Express', 'SABORES QUILMES 3', 'AGUSTIN SBAMPATO', 'CAMILA CARRANZA'),
  ('Sabores Express', 'SABORES WILDE', 'AGUSTIN SBAMPATO', 'CAMILA CARRANZA'),
  ('Sabores Express', 'SABORES TEMPERLEY 1', 'AGUSTIN SBAMPATO', 'CAMILA CARRANZA'),
  ('Sabores Express', 'SABORES LANUS 2', 'AGUSTIN SBAMPATO', 'GUILLERMO LOBOS'),
  ('Sabores Express', 'SABORES LANUS 1/3', 'AGUSTIN SBAMPATO', 'GUILLERMO LOBOS'),
  ('Sabores Express', 'SABORES LANUS 4', 'AGUSTIN SBAMPATO', 'GUILLERMO LOBOS'),
  ('Sabores Express', 'SABORES ADROGUE', 'AGUSTIN SBAMPATO', 'GUILLERMO LOBOS'),
  ('Sabores Express', 'SABORES TEMPERLEY 2', 'AGUSTIN SBAMPATO', 'GUILLERMO LOBOS'),
  ('Sabores Express', 'SABORES AVELLANEDA', 'AGUSTIN SBAMPATO', 'GUILLERMO LOBOS'),   -- próximamente
  ('Sabores Express', 'SABORES GERLI', 'AGUSTIN SBAMPATO', 'TAMARA MIGOYA'),
  ('Sabores Express', 'EMPANADA MANIA ISIDRO CASANOVA', 'AGUSTIN SBAMPATO', 'TAMARA MIGOYA'),
  ('Sabores Express', 'SABORES BANFIELD', 'AGUSTIN SBAMPATO', 'TAMARA MIGOYA'),
  ('Sabores Express', 'EMPANADA MANIA CIUDADELA', 'AGUSTIN SBAMPATO', 'TAMARA MIGOYA'),
  ('Sabores Express', 'SABORES VALENTIN ALSINA', 'AGUSTIN SBAMPATO', 'TAMARA MIGOYA'),
  ('Sabores Express', 'EMPANADA MANIA TEMPERLEY', 'AGUSTIN SBAMPATO', 'TAMARA MIGOYA'),
  ('Sabores Express', 'SABORES ESCOBAR 2', 'MARCELO BIURRA', 'RONALDO ARGUELLO'),
  ('Sabores Express', 'SABORES ESCOBAR', 'MARCELO BIURRA', 'RONALDO ARGUELLO'),
  ('Sabores Express', 'SABORES ZARATE', 'MARCELO BIURRA', 'RONALDO ARGUELLO'),
  ('Sabores Express', 'SABORES SAN NICOLAS', 'MARCELO BIURRA', 'RONALDO ARGUELLO'),
  ('Sabores Express', 'SABORES CAMPANA', 'MARCELO BIURRA', 'RONALDO ARGUELLO'),
  ('Sabores Express', 'SABORES PERGAMINO', 'MARCELO BIURRA', 'RONALDO ARGUELLO'),   -- próximamente
  ('Sabores Express', 'SABORES BOULOGNE', 'MARCELO BIURRA', 'CAMILA ALMEIDA'),
  ('Sabores Express', 'SABORES PACHECO 2', 'MARCELO BIURRA', 'CAMILA ALMEIDA'),
  ('Sabores Express', 'SABORES OLIVOS', 'MARCELO BIURRA', 'CAMILA ALMEIDA'),
  ('Sabores Express', 'SABORES MARTINEZ', 'MARCELO BIURRA', 'CAMILA ALMEIDA'),
  ('Sabores Express', 'SABORES GARIN', 'MARCELO BIURRA', 'CAMILA ALMEIDA'),
  ('Sabores Express', 'SABORES MASCHWITZ', 'MARCELO BIURRA', 'CAMILA ALMEIDA'),
  ('Sabores Express', 'SABORES PTE SAAVEDRA', 'MARCELO BIURRA', 'VERONICA GONZALEZ'),
  ('Sabores Express', 'SABORES VICENTE LOPEZ', 'MARCELO BIURRA', 'VERONICA GONZALEZ'),
  ('Sabores Express', 'SABORES MUNRO', 'MARCELO BIURRA', 'VERONICA GONZALEZ'),
  ('Sabores Express', 'SABORES VILLA ADELINA', 'MARCELO BIURRA', 'VERONICA GONZALEZ'),
  ('Sabores Express', 'SABORES JOSE LEON SUAREZ', 'MARCELO BIURRA', 'VERONICA GONZALEZ'),
  ('Sabores Express', 'SABORES CRUCE CASTELAR', 'MARCELO BIURRA', 'AYLEN PONCE'),
  ('Sabores Express', 'SABORES JOSE C PAZ 1', 'MARCELO BIURRA', 'AYLEN PONCE'),
  ('Sabores Express', 'SABORES JOSE C PAZ 2', 'MARCELO BIURRA', 'AYLEN PONCE'),
  ('Sabores Express', 'SABORES SAVIO', 'MARCELO BIURRA', 'AYLEN PONCE'),
  ('Sabores Express', 'SABORES SAN FERNANDO', 'MARCELO BIURRA', 'YAMILA BRITOS'),
  ('Sabores Express', 'SABORES SAN ISIDRO 1', 'MARCELO BIURRA', 'YAMILA BRITOS'),
  ('Sabores Express', 'SABORES SAN ISIDRO 2', 'MARCELO BIURRA', 'YAMILA BRITOS'),
  ('Sabores Express', 'SABORES TIGRE', 'MARCELO BIURRA', 'YAMILA BRITOS'),
  ('Sabores Express', 'SABORES VIRREYES', 'MARCELO BIURRA', 'YAMILA BRITOS'),
  ('Sabores Express', 'SABORES ROSARIO 1', 'MARCELO BIURRA', 'GIOVANNA SOLEREZ'),
  ('Sabores Express', 'SABORES ROSARIO 2', 'MARCELO BIURRA', 'GIOVANNA SOLEREZ'),
  ('Sabores Express', 'SABORES ROSARIO 3', 'MARCELO BIURRA', 'GIOVANNA SOLEREZ'),
  ('Sabores Express', 'SABORES SANTA FE (PROVINCIA)', 'MARCELO BIURRA', 'GIOVANNA SOLEREZ'),
  ('Sabores Express', 'SABORES PARANA', 'MARCELO BIURRA', 'GIOVANNA SOLEREZ'),
  ('Sabores Express', 'SABORES ROSARIO 4', 'MARCELO BIURRA', 'GIOVANNA SOLEREZ'),   -- próximamente
  ('Sabores Express', 'SABORES CORDOBA', 'MARCELO BIURRA', 'DANIELA FRASSO'),
  ('Sabores Express', 'SABORES CORDOBA 2', 'MARCELO BIURRA', 'DANIELA FRASSO'),   -- próximamente
  ('Sabores Express', 'SABORES CORDOBA 3', 'MARCELO BIURRA', 'DANIELA FRASSO'),   -- próximamente
  ('Sabores Express', 'SABORES VILLA MARIA', 'MARCELO BIURRA', 'DANIELA FRASSO'),   -- próximamente
  ('Sabores Express', 'SABORES SAN MARTIN 1', 'MARCELO BIURRA', 'MAYRA BASONE'),
  ('Sabores Express', 'SABORES SAN MARTIN 2', 'MARCELO BIURRA', 'MAYRA BASONE'),
  ('Sabores Express', 'SABORES VILLA BALLESTER 1', 'MARCELO BIURRA', 'MAYRA BASONE'),
  ('Sabores Express', 'SABORES VILLA BALLESTER 2', 'MARCELO BIURRA', 'MAYRA BASONE'),
  ('Sabores Express', 'SABORES RAMOS 1', 'LUCIA VELEZ', 'RENATA FEDULLO'),
  ('Sabores Express', 'SABORES RAMOS 2', 'LUCIA VELEZ', 'RENATA FEDULLO'),
  ('Sabores Express', 'SABORES RAMOS 3', 'LUCIA VELEZ', 'RENATA FEDULLO'),
  ('Sabores Express', 'SABORES HAEDO', 'LUCIA VELEZ', 'RENATA FEDULLO'),
  ('Sabores Express', 'SABORES ITUZAINGO', 'LUCIA VELEZ', 'RENATA FEDULLO'),
  ('Sabores Express', 'SABORES MORON 1', 'LUCIA VELEZ', 'PABLO MUGA'),
  ('Sabores Express', 'SABORES MORON 2', 'LUCIA VELEZ', 'PABLO MUGA'),
  ('Sabores Express', 'SABORES MORON 3', 'LUCIA VELEZ', 'PABLO MUGA'),
  ('Sabores Express', 'SABORES MORON 4', 'LUCIA VELEZ', 'PABLO MUGA'),
  ('Sabores Express', 'SABORES MORON 5', 'LUCIA VELEZ', 'PABLO MUGA'),
  ('Sabores Express', 'SABORES LUJAN', 'LUCIA VELEZ', 'NAHUEL SANCHEZ'),
  ('Sabores Express', 'SABORES GRAL RODRIGUEZ', 'LUCIA VELEZ', 'NAHUEL SANCHEZ'),
  ('Sabores Express', 'SABORES MORENO 1', 'LUCIA VELEZ', 'NAHUEL SANCHEZ'),
  ('Sabores Express', 'SABORES MORENO 2', 'LUCIA VELEZ', 'NAHUEL SANCHEZ'),
  ('Sabores Express', 'SABORES PASO DEL REY', 'LUCIA VELEZ', 'NAHUEL SANCHEZ'),
  ('Sabores Express', 'SABORES MERLO 1', 'LUCIA VELEZ', 'MALENA AGUERA'),
  ('Sabores Express', 'SABORES MERLO 2', 'LUCIA VELEZ', 'MALENA AGUERA'),
  ('Sabores Express', 'SABORES MERLO 3', 'LUCIA VELEZ', 'MALENA AGUERA'),
  ('Sabores Express', 'SABORES RAFAEL CASTILLO', 'LUCIA VELEZ', 'MALENA AGUERA'),
  ('Sabores Express', 'SABORES PADUA', 'LUCIA VELEZ', 'MALENA AGUERA'),
  ('Sabores Express', 'SABORES LOMAS DEL MIRADOR', 'LUCIA VELEZ', 'AGUSTINA SUSSI'),
  ('Sabores Express', 'SABORES SAN JUSTO 1', 'LUCIA VELEZ', 'AGUSTINA SUSSI'),
  ('Sabores Express', 'SABORES SAN JUSTO 2', 'LUCIA VELEZ', 'AGUSTINA SUSSI'),
  ('Sabores Express', 'SABORES SAN JUSTO 3', 'LUCIA VELEZ', 'AGUSTINA SUSSI'),
  ('Sabores Express', 'SABORES SANTA TERESITA 1', null, 'MICHELLE ALVAREZ'),
  ('Sabores Express', 'SABORES SANTA TERESITA 2', null, 'MICHELLE ALVAREZ'),
  ('Sabores Express', 'SABORES SAN CLEMENTE', null, 'MICHELLE ALVAREZ'),
  ('Sabores Express', 'SABORES SAN BERNARDO 1', null, 'MAGALI SANDOVAL'),
  ('Sabores Express', 'SABORES SAN BERNARDO 2', null, 'MAGALI SANDOVAL'),
  ('Sabores Express', 'SABORES MAR DE AJO', null, 'MAGALI SANDOVAL'),
  ('Hamburguesas Extremas', 'EXTREMAS QUILMES', 'FACUNDO ARAMBURO', 'ADRIANA IBARRA'),
  ('Hamburguesas Extremas', 'EXTREMAS WILDE', 'FACUNDO ARAMBURO', 'ADRIANA IBARRA'),
  ('Hamburguesas Extremas', 'EXTREMAS MAR DEL PLATA', 'FACUNDO ARAMBURO', 'ADRIANA IBARRA'),
  ('Hamburguesas Extremas', 'EXTREMAS BERAZATEGUI', 'FACUNDO ARAMBURO', 'ADRIANA IBARRA'),
  ('Hamburguesas Extremas', 'EXTREMAS LA PLATA', 'FACUNDO ARAMBURO', 'ADRIANA IBARRA'),
  ('Hamburguesas Extremas', 'EXTREMAS MAR DEL PLATA 2', 'FACUNDO ARAMBURO', 'ADRIANA IBARRA'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS BERNAL', 'FACUNDO ARAMBURO', 'ADRIANA IBARRA'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS ADROGUE', 'FACUNDO ARAMBURO', 'MARIANO ARTIGUE'),
  ('Hamburguesas Extremas', 'EXTREMAS BANFIELD', 'FACUNDO ARAMBURO', 'MARIANO ARTIGUE'),
  ('Hamburguesas Extremas', 'EXTREMAS LOMAS DE ZAMORA', 'FACUNDO ARAMBURO', 'MARIANO ARTIGUE'),
  ('Hamburguesas Extremas', 'EXTREMAS MONTE GRANDE', 'FACUNDO ARAMBURO', 'MARIANO ARTIGUE'),
  ('Hamburguesas Extremas', 'EXTREMAS TANDIL', 'FACUNDO ARAMBURO', 'MARIANO ARTIGUE'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS RAFAEL CASTILLO', 'FACUNDO ARAMBURO', 'MARIANO ARTIGUE'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS SOLANO', 'FACUNDO ARAMBURO', 'MARIANELA MAZZEO'),
  ('Hamburguesas Extremas', 'EXTREMAS TEMPERLEY', 'FACUNDO ARAMBURO', 'MARIANELA MAZZEO'),
  ('Hamburguesas Extremas', 'EXTREMAS LANUS', 'FACUNDO ARAMBURO', 'MARIANELA MAZZEO'),
  ('Hamburguesas Extremas', 'EXTREMAS GLEW', 'FACUNDO ARAMBURO', 'MARIANELA MAZZEO'),
  ('Hamburguesas Extremas', 'EXTREMAS VARELA', 'FACUNDO ARAMBURO', 'MARIANELA MAZZEO'),
  ('Hamburguesas Extremas', 'EXTREMAS LEZAMA', 'FACUNDO ARAMBURO', 'MARIANELA MAZZEO'),
  ('Hamburguesas Extremas', 'EXTREMAS AVELLANEDA', 'FACUNDO ARAMBURO', 'ALEJANDRA GERVAN'),
  ('Hamburguesas Extremas', 'EXTREMAS POMPEYA', 'FACUNDO ARAMBURO', 'ALEJANDRA GERVAN'),
  ('Hamburguesas Extremas', 'EXTREMAS PELLEGRINI', 'FACUNDO ARAMBURO', 'ALEJANDRA GERVAN'),
  ('Hamburguesas Extremas', 'EXTREMAS FLORIDA', 'FACUNDO ARAMBURO', 'ALEJANDRA GERVAN'),
  ('Hamburguesas Extremas', 'EXTREMAS TUCUMAN', 'FACUNDO ARAMBURO', 'ALEJANDRA GERVAN'),
  ('Hamburguesas Extremas', 'EXTREMAS CONSTITUCION', 'FACUNDO ARAMBURO', 'ALEJANDRA GERVAN'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS LUJAN', 'FEDERICO GOMEZ', 'YOHANNA MASUCCI'),
  ('Hamburguesas Extremas', 'EXTREMAS RODRIGUEZ', 'FEDERICO GOMEZ', 'YOHANNA MASUCCI'),
  ('Hamburguesas Extremas', 'EXTREMAS ZARATE', 'FEDERICO GOMEZ', 'YOHANNA MASUCCI'),
  ('Hamburguesas Extremas', 'EXTREMAS SAN NICOLAS', 'FEDERICO GOMEZ', 'YOHANNA MASUCCI'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS DEL VISO', 'FEDERICO GOMEZ', 'YOHANNA MASUCCI'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS ROSARIO', 'FEDERICO GOMEZ', 'FACUNDO GIMENEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS CROVARA', 'FEDERICO GOMEZ', 'FACUNDO GIMENEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS GONZALEZ CATAN', 'FEDERICO GOMEZ', 'FACUNDO GIMENEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS JOSE C PAZ', 'FEDERICO GOMEZ', 'FACUNDO GIMENEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS LAFERRERE', 'FEDERICO GOMEZ', 'FACUNDO GIMENEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS SAN JUSTO', 'FEDERICO GOMEZ', 'FACUNDO GIMENEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS SANTA FE', 'FEDERICO GOMEZ', 'FACUNDO GIMENEZ'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS MORON', 'FEDERICO GOMEZ', 'FERNANDO BUOSI'),
  ('Hamburguesas Extremas', 'EXTREMAS CASTELAR', 'FEDERICO GOMEZ', 'FERNANDO BUOSI'),
  ('Hamburguesas Extremas', 'EXTREMAS EL PALOMAR', 'FEDERICO GOMEZ', 'FERNANDO BUOSI'),
  ('Hamburguesas Extremas', 'EXTREMAS MERLO', 'FEDERICO GOMEZ', 'FERNANDO BUOSI'),
  ('Hamburguesas Extremas', 'EXTREMAS MORENO', 'FEDERICO GOMEZ', 'FERNANDO BUOSI'),
  ('Hamburguesas Extremas', 'EXTREMAS RAMOS MEJIA', 'FEDERICO GOMEZ', 'FERNANDO BUOSI'),
  ('Hamburguesas Extremas', 'EXTREMAS LOS POLVORINES', 'FEDERICO GOMEZ', 'JUAN PEREYRA'),
  ('Hamburguesas Extremas', 'EXTREMAS TORTUGUITAS', 'FEDERICO GOMEZ', 'JUAN PEREYRA'),
  ('Hamburguesas Extremas', 'EXTREMAS PILAR', 'FEDERICO GOMEZ', 'JUAN PEREYRA'),
  ('Hamburguesas Extremas', 'EXTREMAS MANUEL ALBERTI', 'FEDERICO GOMEZ', 'JUAN PEREYRA'),
  ('Hamburguesas Extremas', 'EXTREMAS SAVIO', 'FEDERICO GOMEZ', 'JUAN PEREYRA'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS SAN MIGUEL', 'FEDERICO GOMEZ', 'JAQUELINA POLO'),
  ('Hamburguesas Extremas', 'EXTREMAS GRAND BOURG', 'FEDERICO GOMEZ', 'JAQUELINA POLO'),
  ('Hamburguesas Extremas', 'EXTREMAS TALAR', 'FEDERICO GOMEZ', 'JAQUELINA POLO'),
  ('Hamburguesas Extremas', 'EXTREMAS GARIN', 'FEDERICO GOMEZ', 'JAQUELINA POLO'),
  ('Hamburguesas Extremas', 'EXTREMAS ESCOBAR', 'FEDERICO GOMEZ', 'JAQUELINA POLO'),
  ('Hamburguesas Extremas', 'EXTREMAS CABALLITO', 'GUSTAVO GOMEZ', 'MONICA BATISTA'),
  ('Hamburguesas Extremas', 'EXTREMAS LINIERS', 'GUSTAVO GOMEZ', 'MONICA BATISTA'),
  ('Hamburguesas Extremas', 'EXTREMAS MATADEROS', 'GUSTAVO GOMEZ', 'MONICA BATISTA'),
  ('Hamburguesas Extremas', 'EXTREMAS SAN MARTIN', 'GUSTAVO GOMEZ', 'MONICA BATISTA'),
  ('Hamburguesas Extremas', 'EXTREMAS CHILAVERT', 'GUSTAVO GOMEZ', 'MONICA BATISTA'),
  ('Hamburguesas Extremas', 'EXTREMAS LOMA HERMOSA', 'GUSTAVO GOMEZ', 'SALOME RODRIGUEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS HURLINGHAM', 'GUSTAVO GOMEZ', 'SALOME RODRIGUEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS CASEROS', 'GUSTAVO GOMEZ', 'SALOME RODRIGUEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS MUNRO', 'GUSTAVO GOMEZ', 'SALOME RODRIGUEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS JOSE LEON SUAREZ', 'GUSTAVO GOMEZ', 'SALOME RODRIGUEZ'),
  ('Hamburguesas Extremas', 'EXTREMAS OLIVOS', 'GUSTAVO GOMEZ', 'ROXANA GOROSITO'),
  ('Hamburguesas Extremas', 'EXTREMAS SAN ISIDRO', 'GUSTAVO GOMEZ', 'ROXANA GOROSITO'),
  ('Hamburguesas Extremas', 'EXTREMAS BOULOGNE', 'GUSTAVO GOMEZ', 'ROXANA GOROSITO'),
  ('Hamburguesas Extremas', 'EXTREMAS VILLA ADELINA', 'GUSTAVO GOMEZ', 'ROXANA GOROSITO'),
  ('Hamburguesas Extremas', 'EXTREMAS VILLA BALLESTER', 'GUSTAVO GOMEZ', 'ROXANA GOROSITO'),
  ('Hamburguesas Extremas', 'EXTREMAS SAN FERNANDO', 'GUSTAVO GOMEZ', 'LAUTARO TESI'),
  ('Hamburguesas Extremas', 'EXTREMAS VIRREYES', 'GUSTAVO GOMEZ', 'LAUTARO TESI'),
  ('Hamburguesas Extremas', 'EXTREMAS PACHECO', 'GUSTAVO GOMEZ', 'LAUTARO TESI'),
  ('Hamburguesas Extremas', 'EXTREMAS VICENTE LOPEZ', 'GUSTAVO GOMEZ', 'LAUTARO TESI'),
  ('Hamburguesas Extremas', 'EXTREMAS CORDOBA', 'GUSTAVO GOMEZ', 'LAUTARO TESI'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS BELLA VISTA', 'GUSTAVO GOMEZ', 'LAUTARO TESI'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS ONCE', 'GUSTAVO GOMEZ', 'MAYRA AGMATT'),
  ('Hamburguesas Extremas', 'EXTREMAS CALLAO', 'GUSTAVO GOMEZ', 'MAYRA AGMATT'),
  ('Hamburguesas Extremas', 'EXTREMAS PUEYRREDON', 'GUSTAVO GOMEZ', 'MAYRA AGMATT'),
  ('Hamburguesas Extremas', 'EXTREMAS FLORES 1', 'GUSTAVO GOMEZ', 'MAYRA AGMATT'),
  ('Hamburguesas Extremas', 'EXTREMAS FLORES 2', 'GUSTAVO GOMEZ', 'MAYRA AGMATT'),
  ('Hamburguesas Extremas', 'EXTREMAS PALERMO', 'GUSTAVO GOMEZ', 'MAYRA AGMATT'),   -- próximamente
  ('Hamburguesas Extremas', 'EXTREMAS LACROZE', 'GUSTAVO GOMEZ', 'MAYRA AGMATT');   -- próximamente

-- Localidad y zona de los locales que se crean o que las tienen vacías (las direcciones se cargan
-- aparte en Supabase: el repo es público)
create temp table org_loc_ (local text, localidad text, zona text) on commit drop;
insert into org_loc_ values
  ('EXTREMAS MAR DEL PLATA', 'Mar del Plata', 'Lejanos'), ('EXTREMAS MAR DEL PLATA 2', 'Mar del Plata', 'Lejanos'),
  ('EXTREMAS BERNAL', 'Bernal', 'Sur'), ('EXTREMAS TANDIL', 'Tandil', 'Lejanos'),
  ('EXTREMAS RAFAEL CASTILLO', 'Rafael Castillo', 'Oeste'), ('EXTREMAS CONSTITUCION', 'Constitución', 'CABA'),
  ('EXTREMAS SAN NICOLAS', 'San Nicolás', 'Lejanos'), ('EXTREMAS DEL VISO', 'Del Viso', 'Norte'),
  ('EXTREMAS SANTA FE', 'Santa Fe', 'Lejanos'), ('EXTREMAS SAVIO', 'Maquinista Savio', 'Norte'),
  ('EXTREMAS BELLA VISTA', 'Bella Vista', 'Norte'), ('EXTREMAS PALERMO', 'Palermo', 'CABA'),
  ('EXTREMAS LACROZE', 'Lacroze', 'CABA'),
  ('SABORES ROSARIO 4', 'Rosario', 'Lejanos'), ('SABORES CORDOBA 2', 'Córdoba', 'Lejanos'),
  ('SABORES CORDOBA 3', 'Córdoba', 'Lejanos'), ('SABORES AVELLANEDA', 'Avellaneda', 'Sur'),
  ('SABORES ENSENADA', 'Ensenada', 'Sur'), ('SABORES LA PLATA 5', 'La Plata', 'Sur'),
  ('EMPANADA MANIA TEMPERLEY', 'Temperley', 'Sur'),
  ('SABORES SANTA TERESITA 1', 'Santa Teresita', 'Lejanos'), ('SABORES SANTA TERESITA 2', 'Santa Teresita', 'Lejanos'),
  ('SABORES SAN CLEMENTE', 'San Clemente del Tuyú', 'Lejanos'), ('SABORES SAN BERNARDO 1', 'San Bernardo', 'Lejanos'),
  ('SABORES SAN BERNARDO 2', 'San Bernardo', 'Lejanos'), ('SABORES MAR DE AJO', 'Mar de Ajó', 'Lejanos');

-- "Temperley (MANIA)" del organigrama estaba cargado como Sabores
update seleccion_locales set local = 'EMPANADA MANIA TEMPERLEY'
 where marca = 'Sabores Express' and local = 'SABORES TEMPERLEY'
   and not exists (select 1 from seleccion_locales where marca = 'Sabores Express' and local = 'EMPANADA MANIA TEMPERLEY');

update seleccion_locales s
   set regional = coalesce(o.regional, s.regional), zonal = o.zonal, activo = true
  from org_ o
 where s.marca = o.marca and s.local = o.local
   and (s.regional is distinct from coalesce(o.regional, s.regional) or s.zonal is distinct from o.zonal or not s.activo);

insert into seleccion_locales (marca, local, zona, localidad, direccion, regional, zonal, activo)
select o.marca, o.local,
       coalesce(n.zona, (select z.zona from seleccion_zonas z
         where seleccion_norm_(z.localidad) = regexp_replace(regexp_replace(o.local, '^(SABORES|EXTREMAS)\s+', ''), '\s+\d+$', '')
         limit 1)),
       n.localidad, 'A CONFIRMAR', o.regional, o.zonal, true
  from org_ o left join org_loc_ n on n.local = o.local
 where not exists (select 1 from seleccion_locales s where s.marca = o.marca and s.local = o.local)
on conflict (marca, local) do nothing;

update seleccion_locales s set localidad = n.localidad, zona = coalesce(s.zona, n.zona)
  from org_loc_ n
 where s.local = n.local and nullif(trim(s.localidad), '') is null;

-- Locales del portal que no están en el organigrama (salen de la hoja de asignaciones): conservan su zonal,
-- escrito como en el organigrama, y toman el regional de ese zonal
update seleccion_locales set zonal = 'LESLEY DUARTE' where marca = 'Sabores Express' and zonal = 'LESLEY DUGARTE';
update seleccion_locales s set regional = o.regional
  from (select distinct marca, zonal, regional from org_ where regional is not null) o
 where s.activo and s.marca = o.marca and s.zonal = o.zonal and s.regional is distinct from o.regional
   and not exists (select 1 from org_ x where x.marca = s.marca and x.local = s.local);

-- Selector: cada local toma el selector que tiene la mayoría de los locales de su zonal
-- (locales nuevos sin selector o que cambiaron de zonal).
with sel_zonal as (
    select marca, zonal, mode() within group (order by selector) sel
      from seleccion_locales
     where activo and selector is not null and zonal is not null
       and marca in ('Sabores Express', 'Hamburguesas Extremas')
     group by marca, zonal
)
update seleccion_locales s set selector = z.sel
  from sel_zonal z
 where s.activo and s.marca = z.marca and s.zonal = z.zonal
   and s.selector is distinct from z.sel;

commit;
