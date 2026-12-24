-- Mundos y niveles. Cada nivel es una lista de tandas; cada tanda, una formación dibujada con letras:
--   m medusa · r raya (se lanza en picado) · c cangrejo (con escudo) · e erizo (se divide) · n nautilus (abanico)
-- mov: marcha (lado a lado y baja), onda, circulo (filas = anillos), pinza (dos mitades que se abren y cierran)
-- entra: arriba, izq, der, ambos. fuego: segundos entre disparos sueltos. picado: segundos entre picados.
return {
  {
    id = 'arrecife', nombre = 'Arrecife de nebulosa', siguiente = 'Cementerio de naves',
    niveles = {
      { nombre = 'Primer banco', aviso = 'Recoge las burbujas: mejoran tu nave', fuego = 1.1, tandas = {
        { mov = 'marcha', entra = 'arriba', filas = { 'mmmmmmmm', ' mmmmmm ' } },
        { mov = 'onda', entra = 'ambos', filas = { 'mm  mm  mm', 'mm  mm  mm', '    mm    ' } },
        { mov = 'marcha', entra = 'der', filas = { 'mmmmmmmm', 'mm mm mm', ' m    m ' } } } },
      { nombre = 'Mantas al acecho', aviso = 'Las mantas se lanzan en picado', fuego = 1.05, picado = 2.6, tinte = { .86, 1, 1 }, espejo = true, tandas = {
        { mov = 'onda', entra = 'izq', filas = { ' r  r  r ', 'mmmmmmmmm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'rr    rr', 'mmm  mmm', ' mm  mm ' } },
        { mov = 'marcha', entra = 'arriba', filas = { ' r rr r ', 'mmmmmmmm', 'mm    mm' } } } },
      { nombre = 'Caparazones', aviso = 'Rompe el escudo de los cangrejos', fuego = 0.95, picado = 4, tinte = { 1, .88, .9 }, tandas = {
        { mov = 'marcha', entra = 'der', filas = { ' mmmmmm ', ' mmmmmm ', ' c c c  ' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'mrm  mrm', 'mmm  mmm', 'c c  c c' } },
        { mov = 'onda', entra = 'izq', filas = { 'm r mm r m', ' mmmmmmmm ', 'c c cc c c' } } } },
      { nombre = 'Remolino', aviso = 'Giran sin parar: espera tu hueco', fuego = 0.85, picado = 3.2, tinte = { .9, .92, 1 }, espejo = true, tandas = {
        { mov = 'circulo', entra = 'arriba', filas = { 'rrr', 'mmmmmmmmmm' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'cccc', 'mrmrmrmrmrmr' } },
        { mov = 'circulo', entra = 'izq', filas = { 'mmm', 'crcrcrcr' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'rr', 'cmcmcmcm', 'mmmmmmmmmmmm' } } } },
      { nombre = 'Erizos', aviso = 'Al romperse sueltan dos crías', fuego = 0.9, picado = 3.6, tinte = { .85, 1, .9 }, tandas = {
        { mov = 'onda', entra = 'arriba', filas = { 'm e m e m', ' m m m m ', 'm e m e m' } },
        { mov = 'marcha', entra = 'izq', filas = { 'rmmmmmmr', 'e  ee  e', ' mmmmmm ' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'rmm  mmr', 'eme  eme', 'm m  m m' } },
        { mov = 'onda', entra = 'ambos', filas = { 'e r ee r e', 'mmm mm mmm', ' e  ee  e ' } } } },
      { nombre = 'Tinta', aviso = 'Los nautilus disparan en abanico', fuego = 0.95, picado = 3.4, tinte = { .95, .85, 1 }, espejo = true, tandas = {
        { mov = 'pinza', entra = 'ambos', filas = { ' n    n ', 'mmm  mmm', 'mmm  mmm' } },
        { mov = 'onda', entra = 'der', filas = { 'n  n  n', 'r e r e', 'mmmmmmm' } },
        { mov = 'marcha', entra = 'arriba', filas = { 'mn mm nm', 'mmmmmmmm', 'r  ee  r' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'nnn', 'mrmemrme' } } } },
      { nombre = 'Marea alta', aviso = 'Vienen todos a la vez', fuego = .7, picado = 2.2, tinte = { 1, .82, .95 }, tandas = {
        { mov = 'marcha', entra = 'ambos', filas = { 'r mmmm r', 'mmmmmmmm', 'c  cc  c' } },
        { mov = 'circulo', entra = 'arriba', filas = { 'nn', 'erererer' } },
        { mov = 'onda', entra = 'ambos', filas = { 'n mm mm n', 'mrmemermr', 'c c   c c' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'nrm  mrn', 'mem  mem', 'cmc  cmc' } } } },
      { nombre = 'La Reina del Arrecife', aviso = 'Dispara al ojo grande', fuego = 2, jefe = 'reina', tinte = { .8, .75, .95 }, tandas = {} },
    },
  },
}
