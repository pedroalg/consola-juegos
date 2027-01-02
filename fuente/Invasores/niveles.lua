-- Mundos y niveles. Cada nivel es una lista de tandas; cada tanda, una formación dibujada con letras.
-- Qué hace cada letra está en PAPEL (juego.lua): m básica · r picado · c escudo · e se divide · n abanico · x mina ·
--   f fantasma · k carámbanos · s tirador · q nodriza · l rayo. En criaturas se ajusta lo que cambia en ese mundo.
-- mov: marcha (lado a lado y baja), onda, circulo (filas = anillos), pinza (dos mitades que se abren y cierran),
--   serpiente (en fila, una detrás de otra), cruce (filas alternas en sentido contrario)
-- entra: arriba, izq, der, ambos. fuego: segundos entre disparos sueltos. picado: segundos entre picados.
-- dureza: por cuánto se multiplica la vida. vel y ritmo: velocidad de las balas sueltas y tiempo entre ellas. roca: color de los trozos de escudo. tope: nivel máximo de las armas.
-- jefe: ataques, uno por fase (ver mueveJefe); crias, la letra que suelta en cada fase; ojo, altura del ojo respecto al centro.
local M = {
  {
    id = 'arrecife', nombre = 'Arrecife de nebulosa', siguiente = 'Cementerio de naves', liberado = '¡Arrecife liberado!', dureza = 1, vel = 1, ritmo = 1, roca = { 1, .45, .65 }, tope = 3,
    criaturas = { m = { n = 'medusa', color = { 1, .42, .8 } }, r = { n = 'raya', color = { .3, .75, 1 } }, c = { n = 'cangrejo', color = { 1, .55, .25 } },
      e = { n = 'erizo', color = { .65, 1, .3 } }, i = { n = 'erizo', color = { .65, 1, .3 } }, n = { n = 'nautilus', color = { .72, .45, 1 } } },
    jefe = { nombre = 'La Reina del Arrecife', a = 'A la Reina', vida = 150, pinza = 34, ojo = -32, luz = { 1, .6, .2 }, bala = 'gota', crias = 'mrr',
      ataques = { { 'abanico', 'zarpazo', 'cria', 'zarpazo' }, { 'espiral', 'zarpazo', 'cria', 'abanico' }, { 'rayo', 'abanico', 'espiral', 'zarpazo' } } },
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
      { nombre = 'La Reina del Arrecife', aviso = 'Dispara al ojo grande', fuego = 2, jefe = true, tinte = { .8, .75, .95 }, tandas = {} },
    },
  },
  {
    id = 'cementerio', nombre = 'Cementerio de naves', siguiente = 'Luna helada', liberado = '¡Cementerio despejado!', dureza = 1.4, vel = 1.12, ritmo = .75, roca = { .75, .6, .45 }, tope = 4,
    criaturas = { m = { color = { 1, .55, .3 }, ancho = 86, anim = 0 }, r = { color = { 1, .8, .25 }, ancho = 108 }, c = { color = { .55, .75, .9 }, ancho = 102 }, x = { color = { 1, .3, .2 } }, f = { color = { .6, 1, .8 } } },
    jefe = { nombre = 'El Tragapecios', a = 'Al Tragapecios', vida = 170, pinza = 40, ojo = -71, luz = { .2, 1, .85 }, bala = 'brasa', crias = 'mmr',
      ataques = { { 'abanico', 'zarpazo', 'minas', 'zarpazo' }, { 'cortina', 'minas', 'zarpazo', 'cria' }, { 'embestida', 'minas', 'cortina', 'zarpazo', 'embestida' } } },
    niveles = {
      { nombre = 'Chatarreros', aviso = 'Nuevas armas: ya llegan al nivel 4', fuego = 1.0, picado = 4, tinte = { 1, 1, 1 }, tandas = {
        { mov = 'marcha', entra = 'arriba', filas = { ' mmmmmm ', 'mmmmmmmm', 'mm    mm' } },
        { mov = 'onda', entra = 'ambos', filas = { ' r    r ', 'mmm  mmm', 'mmmmmmmm' } },
        { mov = 'cruce', entra = 'izq', filas = { 'mmmmmmm', 'mmmmmmm', '  r r  ' } } } },
      { nombre = 'Minas vivas', aviso = 'Revienta una mina y se lleva a las de al lado', fuego = 1.0, picado = 3.6, tinte = { .9, 1, 1 }, espejo = true, tandas = {
        { mov = 'onda', entra = 'arriba', filas = { 'mm x mm', 'mmm mmm', 'mm x mm' } },
        { mov = 'marcha', entra = 'izq', filas = { 'mxmmmmxm', 'mmm  mmm', 'r  xx  r' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'mxm  mxm', 'mmm  mmm', 'r x  x r' } } } },
      { nombre = 'El casco hundido', aviso = 'Los ermitaños llevan media nave encima', fuego = 0.95, picado = 3.4, tinte = { 1, .92, .85 }, tandas = {
        { mov = 'cruce', entra = 'ambos', filas = { 'mmmmmmmm', ' c c c c', 'r mmmm r' } },
        { mov = 'marcha', entra = 'arriba', filas = { 'c mmmm c', 'mmxmmxmm', '  c  c  ' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'xx', 'cmcmcmcm', 'mmmmmmmmmm' } } } },
      { nombre = 'Espectros', aviso = 'Cuando se vuelven transparentes no les das', fuego = 0.95, picado = 2.8, tinte = { .85, 1, .95 }, espejo = true, tandas = {
        { mov = 'onda', entra = 'ambos', filas = { 'f  f  f', 'mmmmmmm', 'mmm mmm' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'fmmfmmf', 'mmfmmf' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'ff    ff', 'rmm  mmr', 'mxm  mxm' } } } },
      { nombre = 'Cadena de motores', aviso = 'Van en fila: sigue al primero', fuego = 0.9, picado = 3, tinte = { 1, .95, .8 }, tandas = {
        { mov = 'serpiente', entra = 'izq', filas = { 'mmmmxmmmm', 'xmmmmx' } },
        { mov = 'serpiente', entra = 'der', filas = { 'cmmcmmc', 'mxmmxm' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'rmm mmr', 'xc   cx', 'mmmmmmm' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'rfrfrfr', 'mmmxmmm' } } } },
      { nombre = 'Niebla de aceite', aviso = 'Espectros y minas, a la vez', fuego = 0.85, picado = 2.8, tinte = { .8, .95, .9 }, espejo = true, tandas = {
        { mov = 'circulo', entra = 'arriba', filas = { 'ff', 'xmxmxm', 'mmmmmmmmmmm' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'f m x m f', 'mmmmmmmmm', 'c   c   c' } },
        { mov = 'pinza', entra = 'izq', filas = { 'xfm  mfx', 'mrm  mrm', 'cmc  cmc' } },
        { mov = 'onda', entra = 'ambos', filas = { 'ff xx ff', 'rmmmmmmr', '  c  c  ' } } } },
      { nombre = 'El último muelle', aviso = 'Todo el cementerio contra ti', fuego = 0.7, picado = 2.1, tinte = { 1, .85, .8 }, tandas = {
        { mov = 'marcha', entra = 'ambos', filas = { 'f cmmc f', 'mxmmmmxm', 'rmm  mmr' } },
        { mov = 'serpiente', entra = 'der', filas = { 'cfcfcfc', 'mxmxmxm' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'cc', 'xfxfxf', 'rmrmrmrmrm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'crf  frc', 'mxm  mxm', 'cmm  mmc' } } } },
      { nombre = 'El Tragapecios', aviso = 'Cuando se pare encima de ti, apártate', fuego = 2, jefe = true, tinte = { .85, .9, .9 }, tandas = {} },
    },
  },
  {
    id = 'luna', nombre = 'Luna helada', siguiente = 'Colmena de cristal', liberado = '¡Luna liberada!', dureza = 1.75, vel = 1.18, ritmo = .75, roca = { .6, .85, 1 }, tope = 4,
    criaturas = { m = { color = { .8, .6, 1 }, ancho = 80 }, r = { color = { 1, .65, .3 }, ancho = 100 }, c = { color = { .4, .7, 1 }, ancho = 84, regenera = true }, e = { color = { 1, .4, .75 }, ancho = 90 }, i = { n = 'e', color = { 1, .4, .75 } }, k = { color = { .3, 1, .85 } } },
    jefe = { nombre = 'El Leviatán Blanco', a = 'Al Leviatán', vida = 235, pinza = 50, ojo = -51, luz = { 1, .35, .95 }, bala = 'tinta', crias = 'mre',
      ataques = { { 'granizo', 'zarpazo', 'abanico', 'zarpazo' }, { 'anillo', 'granizo', 'zarpazo', 'cria' }, { 'barrido', 'granizo', 'anillo', 'zarpazo' } } },
    niveles = {
      { nombre = 'Primera helada', aviso = 'Los calamares dejan caer carámbanos', fuego = 1.0, picado = 3.6, tinte = { 1, 1, 1 }, tandas = {
        { mov = 'marcha', entra = 'arriba', filas = { '  k  k  ', 'mmmmmmmm', 'mm mm mm' } },
        { mov = 'onda', entra = 'ambos', filas = { 'mmk kmm', 'mmmmmmm', 'r  r  r' } },
        { mov = 'cruce', entra = 'der', filas = { 'mmmmmmm', 'k  k  k', 'mmmmmmm' } } } },
      { nombre = 'Caparazón de hielo', aviso = 'Su escudo se recompone: no los dejes a medias', fuego = 1.0, picado = 3.6, tinte = { .9, .95, 1 }, espejo = true, tandas = {
        { mov = 'marcha', entra = 'izq', filas = { 'mmmmmmmm', 'mmmmmmmm', ' c c c c' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'cm    mc', 'mmm  mmm', 'c r  r c' } },
        { mov = 'onda', entra = 'ambos', filas = { 'k c c c k', 'mmmmmmmmm', '  r   r  ' } } } },
      { nombre = 'Narvales', aviso = 'El cuerno por delante', fuego = 0.95, picado = 2.1, tinte = { .95, .9, 1 }, tandas = {
        { mov = 'cruce', entra = 'ambos', filas = { 'r r r r', 'mmmmmmm', 'mmmmmmm' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'rmmrmmr', 'mmrmmrm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'rrk  krr', 'mmm  mmm', 'mrm  mrm' } } } },
      { nombre = 'Aurora', aviso = 'Dan vueltas bajo las luces', fuego = 0.9, picado = 3.2, tinte = { 1, .9, 1 }, espejo = true, tandas = {
        { mov = 'circulo', entra = 'arriba', filas = { 'kk', 'mmmmmmmm', 'emememem' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'ccc', 'krkrkr', 'mmmmmmmmmm' } },
        { mov = 'circulo', entra = 'izq', filas = { 'ee', 'cmcmcmcm', 'mmrmmrmmr' } } } },
      { nombre = 'Grietas', aviso = 'Los erizos de hielo se parten en dos', fuego = 0.9, picado = 3, tinte = { .85, .95, 1 }, tandas = {
        { mov = 'marcha', entra = 'ambos', filas = { 'e mmmm e', 'memmmmem', '  e  e  ' } },
        { mov = 'serpiente', entra = 'der', filas = { 'eemeeme', 'mmemmem' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'ek   ke', 'mmmmmmm', 'cece ec' } },
        { mov = 'onda', entra = 'arriba', filas = { 'ere ere', 'mmmmmmm', 'k e e k' } } } },
      { nombre = 'Ventisca', aviso = 'Mira arriba: caen muchos a la vez', fuego = 0.85, picado = 3, tinte = { .9, .9, 1 }, espejo = true, tandas = {
        { mov = 'onda', entra = 'ambos', filas = { 'k k k k', 'mmmmmmm', 'mmm mmm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'kk    kk', 'cmm  mmc', 'mem  mem' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'kmkmkmk', 'rmrmrmr' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'k ck kc k', 'mmmmmmmmm', 'e r r r e' } } } },
      { nombre = 'Noche polar', aviso = 'Aquí no se descansa', fuego = 0.85, picado = 2.5, tinte = { .8, .85, 1 }, tandas = {
        { mov = 'marcha', entra = 'arriba', filas = { 'kcccccck', 'mmmmmmmm', 'remmmmer' } },
        { mov = 'serpiente', entra = 'der', filas = { 'ckckckc', 'ererere' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'kkk', 'cecece', 'mrmrmrmrmrm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'krc  crk', 'emc  cme', 'mmm  mmm' } } } },
      { nombre = 'El Leviatán Blanco', aviso = 'El rayo te empuja: corre al otro lado', fuego = 2, jefe = true, tinte = { .85, .85, 1 }, tandas = {} },
    },
  },
  {
    id = 'colmena', nombre = 'Colmena de cristal', siguiente = 'Corazón de una estrella', liberado = '¡Colmena abierta!', dureza = 2.4, vel = 1.28, ritmo = .65, roca = { .5, 1, .85 }, tope = 5,
    criaturas = { m = { color = { .25, 1, .9 }, ancho = 74, anim = 0 }, r = { color = { 1, .3, .35 }, ancho = 104, zig = true }, s = { color = { .3, 1, .45 } }, q = { color = { .8, .45, 1 } }, n = { color = { .55, .75, 1 }, ancho = 104, anim = 2 }, i = { n = 'm', color = { .25, 1, .9 }, ancho = 42 } },
    jefe = { nombre = 'La Emperatriz de Cristal', a = 'A la Emperatriz', vida = 325, pinza = 62, ojo = -22, luz = { .35, 1, .5 }, bala = 'aguijon', crias = 'mrn',
      ataques = { { 'enjambre', 'abanico', 'zarpazo', 'anillo' }, { 'cortina', 'enjambre', 'espiral', 'zarpazo' }, { 'anillo', 'barrido', 'enjambre', 'cortina', 'zarpazo' } } },
    niveles = {
      { nombre = 'Zánganos', aviso = 'Nuevas armas: ya llegan al nivel 5', fuego = 0.95, picado = 3.4, tinte = { 1, 1, 1 }, tandas = {
        { mov = 'marcha', entra = 'arriba', filas = { 'mmmmmmmmm', 'mmmmmmmmm', 'mm mmm mm' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'mmmmmmm', 'r  r  r', 'mmmmmmm' } },
        { mov = 'onda', entra = 'ambos', filas = { 'r mmm r', 'mmmmmmm', 'mmm mmm' } } } },
      { nombre = 'Aguijones', aviso = 'Las avispas bajan haciendo eses', fuego = 0.95, picado = 2.1, tinte = { 1, .9, .95 }, espejo = true, tandas = {
        { mov = 'onda', entra = 'izq', filas = { 'r r r r', 'mmmmmmm', 'mmmmmmm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'rr    rr', 'mmm  mmm', 'rmm  mmr' } },
        { mov = 'serpiente', entra = 'der', filas = { 'rmrmrmr', 'mmmmmmm' } } } },
      { nombre = 'Tiradoras', aviso = 'Te apuntan: muévete cuando brillen', fuego = 0.95, picado = 3.2, tinte = { .9, 1, .9 }, tandas = {
        { mov = 'marcha', entra = 'arriba', filas = { ' s    s ', 'mmmmmmmm', 'mmmmmmmm' } },
        { mov = 'cruce', entra = 'ambos', filas = { 's  s  s', 'mmmmmmm', 'mmm mmm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 's m  m s', 'mmm  mmm', 'rsm  msr' } } } },
      { nombre = 'La guardería', aviso = 'Acaba con las nodrizas o no terminarás nunca', fuego = 0.9, picado = 3.2, tinte = { 1, .88, 1 }, espejo = true, tandas = {
        { mov = 'marcha', entra = 'ambos', filas = { '   q   ', 'mmmmmmm', 'mmmmmmm' } },
        { mov = 'onda', entra = 'ambos', filas = { 'q     q', 'mmm mmm', ' r r r ' } },
        { mov = 'circulo', entra = 'arriba', filas = { 'q', 'msmsmsms', 'mmmmmmmmmm' } } } },
      { nombre = 'Polillas', aviso = 'Abren las alas y disparan en abanico', fuego = 0.9, picado = 3, tinte = { .9, .95, 1 }, tandas = {
        { mov = 'pinza', entra = 'izq', filas = { ' n    n ', 'mmm  mmm', 'mmm  mmm' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'n  n  n', 'mmmmmmm', 'r  s  r' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'nmmnmmn', 'mmsmmsm' } },
        { mov = 'onda', entra = 'ambos', filas = { 'n  q  n', 'mmmmmmm', 'r  r  r' } } } },
      { nombre = 'Panal abierto', aviso = 'Giran, apuntan y crían', fuego = 0.85, picado = 2.7, tinte = { 1, .9, .8 }, espejo = true, tandas = {
        { mov = 'circulo', entra = 'ambos', filas = { 'nn', 'ssssss', 'mmmmmmmmmmm' } },
        { mov = 'serpiente', entra = 'der', filas = { 'rsrsrsr', 'mmmmmmm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'qm    mq', 'msm  msm', 'rnm  mnr' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'nsnsnsn', 'mmmmmmm', 'r  q  r' } } } },
      { nombre = 'La guardia real', aviso = 'Lo mejor de la colmena', fuego = 0.7, picado = 2, tinte = { 1, .85, .9 }, tandas = {
        { mov = 'marcha', entra = 'ambos', filas = { 's nqqn s', 'mmmmmmmm', 'rrm  mrr' } },
        { mov = 'circulo', entra = 'arriba', filas = { 'qq', 'nsnsns', 'rmrmrmrmrm' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'nrsnrsn', 'smsmsmsm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'nqs  sqn', 'rsm  msr', 'mmm  mmm' } } } },
      { nombre = 'La Emperatriz de Cristal', aviso = 'Busca el hueco entre los cristales', fuego = 2, jefe = true, tinte = { .95, .85, .95 }, tandas = {} },
    },
  },
  {
    id = 'estrella', nombre = 'Corazón de una estrella', liberado = '¡La estrella está a salvo!', dureza = 2.5, vel = 1.3, ritmo = .85, roca = { 1, .7, .35 }, tope = 5,
    criaturas = { m = { color = { .3, .6, 1 }, ancho = 68 }, r = { color = { .6, .95, 1 }, ancho = 86, zig = true }, l = { color = { 1, .8, .4 }, ancho = 84 }, x = { color = { 1, .35, .85 }, ancho = 92 }, n = { color = { .85, .5, 1 }, ancho = 90 } },
    jefe = { nombre = 'El Devorador de Estrellas', a = 'Al Devorador', vida = 370, pinza = 64, ojo = -40, luz = { .75, .9, 1 }, bala = 'plasma', crias = 'mrn', doble = true, rebrota = true,
      ataques = { { 'abanico', 'zarpazo', 'minas', 'anillo' }, { 'barrido', 'espiral', 'embestida', 'cortina', 'zarpazo' }, { 'rayo', 'enjambre', 'anillo', 'embestida', 'espiral', 'zarpazo', 'cortina' } } },
    niveles = {
      { nombre = 'Chispas', aviso = 'Fuego azul: lo más caliente del universo', fuego = 0.9, picado = 3, tinte = { 1, 1, 1 }, tandas = {
        { mov = 'cruce', entra = 'ambos', filas = { 'mmmmmmmm', 'mmmmmmmm', 'r  rr  r' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'mmmmmmmm', 'rmmrmmr' } },
        { mov = 'onda', entra = 'ambos', filas = { 'rm x mr', 'mmmmmmm', 'mxm mxm' } } } },
      { nombre = 'Cañones de plasma', aviso = 'Si se encienden, sal de debajo', fuego = 0.9, picado = 3.2, tinte = { 1, .92, .88 }, espejo = true, tandas = {
        { mov = 'marcha', entra = 'arriba', filas = { ' l    l ', 'mmmmmmmm', 'mmmmmmmm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'lm    ml', 'mmm  mmm', 'rmm  mmr' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'l  l  l', 'mmmmmmm', 'mm r mm' } } } },
      { nombre = 'Cometas', aviso = 'Vienen muy deprisa', fuego = 0.9, picado = 1.7, tinte = { .95, .95, 1 }, tandas = {
        { mov = 'onda', entra = 'ambos', filas = { 'rr r rr', 'mmmmmmm', 'mmmmmmm' } },
        { mov = 'serpiente', entra = 'der', filas = { 'rrmrrmr', 'mmrmmrm' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'rrl  lrr', 'mrm  mrm', 'mmm  mmm' } } } },
      { nombre = 'Reacción en cadena', aviso = 'Una sola mina puede con media fila', fuego = 0.85, picado = 3, tinte = { 1, .9, .95 }, espejo = true, tandas = {
        { mov = 'marcha', entra = 'izq', filas = { 'mxmmmmxm', 'mmmxxmmm', 'xmm  mmx' } },
        { mov = 'circulo', entra = 'arriba', filas = { 'xx', 'mxmxmxmx', 'rmrmrmrmrm' } },
        { mov = 'cruce', entra = 'ambos', filas = { 'x l x l x', 'mmmmmmmmm', 'mxm m mxm' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'xmxmxmx', 'mrmrmrm' } } } },
      { nombre = 'Corona solar', aviso = 'Los pulpos cierran el paso', fuego = 0.85, picado = 2.8, tinte = { 1, .95, .8 }, tandas = {
        { mov = 'pinza', entra = 'ambos', filas = { 'nl    ln', 'mmm  mmm', 'mxm  mxm' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'nnn', 'lmlmlm', 'mmmmmmmmmmm' } },
        { mov = 'onda', entra = 'arriba', filas = { 'n  l  n', 'mmmmmmm', 'rmx xmr' } },
        { mov = 'serpiente', entra = 'der', filas = { 'nmrnmrn', 'mmxmmxm' } } } },
      { nombre = 'Eclipse', aviso = 'Casi no queda luz', fuego = 0.8, picado = 2.4, tinte = { .7, .65, .75 }, espejo = true, tandas = {
        { mov = 'cruce', entra = 'ambos', filas = { 'l nl ln l', 'mmmmmmmmm', 'r x r x r' } },
        { mov = 'serpiente', entra = 'izq', filas = { 'nlnlnln', 'rmrmrmr' } },
        { mov = 'circulo', entra = 'arriba', filas = { 'll', 'nxnxnx', 'rmmrmmrmmr' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'nrl  lrn', 'mxm  mxm', 'rmm  mmr' } } } },
      { nombre = 'Antes del final', aviso = 'Detrás de estos ya solo queda uno', fuego = 0.8, picado = 2.3, tinte = { 1, .8, .75 }, tandas = {
        { mov = 'marcha', entra = 'ambos', filas = { 'l nnnn l', 'mxmmmmxm', 'rrm  mrr' } },
        { mov = 'serpiente', entra = 'der', filas = { 'lrnlrnl', 'xmxmxmxm' } },
        { mov = 'circulo', entra = 'ambos', filas = { 'lll', 'nrnrnr', 'xmmxmmxmmx' } },
        { mov = 'pinza', entra = 'ambos', filas = { 'lnl  lnl', 'rnr  rnr', 'mxm  mxm' } } } },
      { nombre = 'El Devorador de Estrellas', aviso = 'La última batalla', fuego = 2, jefe = true, tinte = { .85, .8, .85 }, tandas = {} },
    },
  },
}
for k, m in ipairs(M) do m.num = k; for _, n in ipairs(m.niveles) do n.mundo = m end end
return M
