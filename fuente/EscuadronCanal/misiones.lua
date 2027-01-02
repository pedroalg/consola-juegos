-- Misiones 2 a 6. Se apoyan en mision.lua (rutas, vuelo rasante y presentación del jefe).
-- amb: lo que pinta dibujo.lua. cielo, techo (color de arriba), bruma (color del horizonte), suelo (textura; sin ella hay mar), mar (tinte), tiempo, lejos = { imagen, tamaño, velocidad } de cada tramo.
-- jefe: medidas desde el centro de su dibujo, a su ancho w. pie: del centro al suelo. casco: rectángulos que paran tiros. e: tamaño de la torreta.
local J = require 'juego'
local M = require 'mision'
local espera, limpio, mas, detras, rapida, final = M.espera, M.limpio, M.mas, M.detras, M.rapida, M.final
local BUCLE, BUCLEB, BAJA, SUBE, VUELTA, VUELTAB, DETRAS, DETRASB = M.BUCLE, M.BUCLEB, M.BAJA, M.SUBE, M.VUELTA, M.VUELTAB, M.DETRAS, M.DETRASB
local ola, pon, pi = J.ola, J.pon, math.pi
local C = J.campana
local function columna(l, x, cada) for i = 1, #l do pon(l:sub(i, i), (x or 1480)+(i-1)*(cada or 230), 0, i == #l and { suelta = ({ 'balas', 'cohete', 'vida' })[love.math.random(3)] } or nil) end end
local function peligro(k, o) J.aviso('peligro', 1000, 400); espera(1); pon(k, 1750, (o or {}).y or 0, o) end
local function porDetras(y, o) detras(y); espera(1); o.x, o.y, o.ang, o.cada = -170, y, 0, o.cada or .3; o.ruta = y > 350 and DETRAS or DETRASB; o.dy = y > 350 and -34 or 34; o.v = o.v or 390; ola(o) end

---------------------------------------------------------------- 2. Normandía
local function bocage()
  espera(3); ola{ n = 5, y = 220, cada = .32, onda = 1, tiro = 2.8 }; espera(2); pon('q', 1480, 0); espera(2.6)
  ola{ n = 4, y = 380, cada = .32, ruta = BUCLE, v = 340, tiro = 2.6, suelta = 'balas' }; espera(3)
  pon('t', 1480, 0, { suelta = 'cohete' }); ola{ k = 'w', n = 3, y = 160, cada = .4, tiro = 2.4 }; espera(3.6)
  ola{ n = mas(4, 6), x = 1450, y = -60, ang = pi-.78, ruta = BAJA, tiro = 2.4 }; espera(1.6); pon('k', 1480, 0); espera(3)
  pon('o', 1560, 200); pon('o', 1780, 330, { suelta = 'vida' }); pon('q', 1600, 0); espera(3.4)
  ola{ k = 's', n = 3, y = 110, cada = .8 }; espera(3.6); pon('b', 1620, 230, { suelta = 'bomba' }); espera(2); columna(mas('q', 'qk'), 1480)
  limpio(11); porDetras(470, { n = mas(3, 5), suelta = 'balas' }); espera(3.4)
  ola{ k = 'w', n = 5, y = 140, dy = 60, cada = .16, v = 330, tiro = 2.4 }; limpio(7); espera(1)
end
local function carretera()
  espera(2.5); columna('qt'); espera(2); ola{ n = 4, y = 180, onda = 1.1, tiro = 2.5 }; espera(3.6)
  columna(mas('kt', 'ktq')); ola{ k = 's', n = 3, y = 100, cada = .9, suelta = 'balas' }; espera(5)
  ola{ k = 'w', n = 4, y = 300, cada = .35, ruta = VUELTA, tiro = 2.2 }; columna('tq', 1700); espera(4.6)
  pon('b', 1620, 170, { suelta = 'escolta' }); columna('kk', 1600, 360); espera(6); limpio(9)
  porDetras(190, { n = mas(4, 6), tiro = 2.2, suelta = 'vida' }); espera(3.6)
  columna(mas('ttq', 'ttqk'), 1480, 260); ola{ n = 5, y = 160, cada = .3, onda = 1.2, tiro = 2.6 }; espera(5)
  ola{ k = 'w', n = mas(4, 6), x = 1450, y = -60, ang = pi-.78, ruta = BAJA, tiro = 2.2, suelta = 'bomba' }; columna('k', 1700); limpio(12); espera(1.2)
end
local caen = rapida({
  { k = 'C', yb = 400, w = 1.05 }, { k = 'I', yb = 330, w = 1.1 }, { yt = 310, w = 1.1 }, { k = 'T', yb = 290, w = 1.05 }, { yt = 350, k = 'C', yb = 570, w = 1.3 },
  { puente = 390, w = 1.5 }, { k = 'I', yb = 310, w = 1.1 }, { yt = 340, k = 'T', yb = 555, w = 1.2 }, { k = 'C', yb = 250, w = .9 }, { k = 'C', yb = 330, w = .9 }, { yt = 400, w = 1.15 }, { k = 'I', yb = 290, w = 1.1 }, { yt = 220, k = 'T', yb = 440, w = 1.25 },
  { puente = 340, w = 1.5 }, { yt = 380, k = 'C', yb = 590, w = 1.25 }, { k = 'T', yb = 260, w = 1 }, { yt = 320, k = 'I', yb = 535, w = 1.2 }, { k = 'C', yb = 240, w = 1.1 }, { yt = 230, k = 'I', yb = 450, w = 1.3 } }, { suelto = 'f' })
C[2] = { nombre = 'Normandía', lugar = 'Caen, julio de 1944', texto = 'Limpia la carretera y detén el tren que trae los refuerzos.', mus = 'mus2', musj = 'jefeA',
  tramos = { { nombre = 'El bocage', sub = 'Setos, humo y blindados: Normandía, julio de 1944', f = bocage }, { nombre = 'La carretera', sub = 'Una columna alemana va hacia el frente', f = carretera }, { nombre = 'Caen', sub = 'Entre las ruinas. ¡No levantes el vuelo!', f = caen }, { nombre = 'El tren blindado', sub = 'Que no llegue a la playa', f = final('w') } },
  entorno = { { hor = 540, vel = 1 }, { hor = 500, vel = 1.15 }, { hor = 530, vel = 3.3, rapido = true }, { hor = 505, vel = 1.7 } },
  amb = { cielo = 'cielo2', techo = { .2, .195, .19 }, bruma = { .5, .46, .39 }, suelo = 'suelo2', polvo = { .42, .36, .28 }, lejos = { { 'lejos2a', 1, .1 }, { 'lejos2b', .95, .1 }, { 'lejos2b', 1.25, .14 }, { 'lejos2c', 1.1, .13 } }, via = 4 },
  jefe = { nombre = 'El tren blindado', img = 'jefe2', w = 1000, pie = 85, casa = 810, cerca = 590, alto = 200, vida = 1050, vtor = 125, tor = { { -390, -10, e = .95 }, { 325, -48, e = .95 }, { 430, -20, e = .8 } }, nucleo = { -82, -16, 36, 32, 0 }, morro = { -470, -20 }, bodega = { -82, -60 }, mot = { { -220, -85 }, { -218, -85 }, { -100, -10 }, { 330, -30 } },
    casco = { { -498, -8, -290, 85 }, { -285, -70, 75, 85 }, { 80, -48, 265, 85 }, { 272, -36, 498, 85 } },
    ciclo = { { 'salva' }, { 'barrido', 'salva', 'cazas', 'rayo' }, { 'arrolla', 'salva', 'barrido', 'rayo', 'cazas' } } } }

---------------------------------------------------------------- 3. Atlántico
local function tormenta()
  espera(3); ola{ k = 'w', n = 4, y = 250, cada = .36, tiro = 2.6 }; espera(3)
  ola{ n = 6, y = 430, cada = .28, onda = 1.3, tiro = 2.8, suelta = 'balas' }; espera(3)
  pon('l', 1560, 0, { v = 130 }); ola{ k = 's', n = 3, y = 100, cada = .7 }; espera(4)
  ola{ k = 'w', n = mas(4, 6), x = 1450, y = 760, ang = pi+.78, ruta = SUBE, tiro = 2.3 }; espera(1.6); ola{ n = 4, x = 1450, y = -60, ang = pi-.78, ruta = BAJA, tiro = 2.3, suelta = 'cohete' }; espera(3.4)
  pon('b', 1620, 190, { suelta = 'bomba' }); espera(2.4); pon('b', 1620, 380); if J.duo then ola{ n = 4, y = 280, tiro = 2 } end; limpio(15)
  porDetras(480, { k = 'w', n = mas(3, 5), tiro = 2, suelta = 'vida' }); espera(3.4)
  pon('l', 1560, 0, { v = 150 }); pon('l', 1820, 0, { v = 150 }); ola{ n = 6, y = 140, dy = 58, cada = .15, v = 340, tiro = 2.4 }; limpio(9); espera(1)
end
local function manada()
  espera(2.5); J.aviso('bocina', 900, 400); pon('u', 1700, 0, { suelta = 'balas' }); espera(3.4); ola{ k = 'w', n = 4, y = 170, cada = .35, onda = 1.1, tiro = 2.4 }; limpio(12)
  for i = 0, mas(3, 5) do pon('m', 1500+i*170, 280+(i%2)*200, { v = 130 }) end; pon('u', 1900, 0); espera(3.4); ola{ k = 's', n = mas(3, 4), y = 90, cada = .8, suelta = 'escolta' }; limpio(12)
  porDetras(200, { n = mas(5, 7), tiro = 2.2, suelta = 'vida' }); espera(2.6); pon('l', 1560, 0, { v = 130, suelta = 'cohete' }); pon('b', 1620, 180); espera(4); limpio(10)
  peligro('n', { suelta = 'bomba' }); espera(5); ola{ k = 'w', n = 4, y = 150, cada = .35, ruta = BUCLEB, tiro = 2.4 }; espera(4); pon('u', 1700, 0, { suelta = 'balas' }); limpio(22)
  if J.duo then pon('u', 1700, 0, { suelta = 'vida' }); pon('l', 1560, 0, { v = 140 }); limpio(18) end; espera(1.4)
end
local pecios = rapida({
  { k = 'B', yb = 400, w = 1.05 }, { t = 'W', yt = 320, w = 1.1 }, { k = 'H', yb = 300, w = 1 }, { k = 'B', yb = 320, w = 1.1 }, { t = 'W', yt = 330, k = 'H', yb = 560, w = 1.3 }, { k = 'F', yb = 340, w = 1.15 }, { yt = 380, k = 'B', yb = 595, w = 1.3 },
  { k = 'M', yb = 250, w = .9 }, { t = 'W', yt = 250, k = 'B', yb = 480, w = 1.2 }, { t = 'W', yt = 400, w = 1.1 }, { puente = 360, w = 1.5 }, { k = 'H', yb = 270, w = 1 }, { yt = 340, k = 'M', yb = 560, w = 1.15 }, { k = 'B', yb = 290, w = 1.05 }, { t = 'W', yt = 300, k = 'F', yb = 530, w = 1.3 },
  { k = 'H', yb = 240, w = 1 }, { t = 'W', yt = 390, k = 'B', yb = 610, w = 1.2 }, { yt = 210, k = 'H', yb = 430, w = 1.2 }, { t = 'W', yt = 340, k = 'B', yb = 560, w = 1.3 } }, { premio = 'cohete' })
C[3] = { nombre = 'El convoy', lugar = 'Atlántico, otoño de 1944', texto = 'Protege a los mercantes en plena tormenta y hunde el acorazado.', mus = 'mus3', musj = 'jefeB',
  tramos = { { nombre = 'La tormenta', sub = 'El convoy navega a ciegas. Atlántico, 1944', f = tormenta }, { nombre = 'La manada', sub = 'Submarinos en la superficie', f = manada }, { nombre = 'El cementerio', sub = 'Entre pecios y trombas de agua', f = pecios }, { nombre = 'El Leviatán', sub = 'Cuarenta mil toneladas de acero', f = final('w') } },
  entorno = { { hor = 545, vel = 1.05 }, { hor = 500, vel = 1.1 }, { hor = 530, vel = 3.4, rapido = true }, { hor = 485, vel = 1.1 } },
  amb = { cielo = 'cielo3', techo = { .16, .195, .225 }, mar = { .88, .85, .86 }, olas = 1.9, tiempo = 'lluvia', lejos = { { 'lejos3a', 1, .05 }, { 'lejos3a', 1.15, .06 }, { 'lejos3b', 1.5, .16 }, { 'lejos3c', .9, .04 } } },
  jefe = { nombre = 'El Leviatán', img = 'jefe3', w = 1000, pie = 189, casa = 800, alto = 380, vida = 1200, vtor = 140, tor = { { -307, 88, e = 1.05 }, { -187, 66, e = 1.35 }, { 356, 98, e = 1.05 } }, nucleo = { -4, 146, 46, 44, 0 }, morro = { -430, 90 }, bodega = { -100, 40 }, mot = { { 100, -40 }, { 110, -40 }, { 0, 100 }, { 250, 90 } },
    casco = { { -495, 112, 495, 200 }, { -108, -56, 205, 112 }, { -40, -189, 50, -56 }, { -350, 92, -108, 112 } }, hunde = true,
    ciclo = { { 'salva' }, { 'salva', 'rayo', 'anillo', 'cortina' }, { 'rayo', 'salva', 'cortina', 'cazas', 'anillo' } } } }

---------------------------------------------------------------- 4. Noruega
local function montanas()
  espera(3); ola{ k = 'w', n = 5, y = 200, dy = 50, cada = .2, tiro = 2.4 }; espera(3.4)
  ola{ n = 5, y = 500, cada = .3, ruta = BUCLE, v = 350, tiro = 2.5 }; ola{ n = 5, y = 170, cada = .3, ruta = BUCLEB, v = 350, tiro = 2.5, suelta = 'balas' }; espera(4.4)
  pon('o', 1560, 420); pon('o', 1720, 240, { suelta = 'cohete' }); pon('o', 1880, 480); ola{ k = 's', n = 3, y = 90, cada = .7 }; espera(4.4)
  ola{ k = 'j', n = 3, y = 240, dy = 90, cada = .5, v = 480, tiro = 1.8 }; espera(3); pon('b', 1620, 180, { suelta = 'bomba' }); pon('b', 1800, 440); limpio(15)
  porDetras(470, { k = 'w', n = mas(4, 6), tiro = 2, suelta = 'vida' }); espera(3.4); ola{ k = 'j', n = mas(3, 5), x = 1450, y = -60, ang = pi-.6, v = 470, cada = .4, ruta = { { .8, 0 }, { .7, .86 } }, tiro = 1.8 }; espera(2.4)
  ola{ k = 'w', n = 6, y = 150, dy = 66, cada = .14, v = 340, tiro = 2.2, suelta = 'balas' }; limpio(8); espera(1)
end
local function escondida()
  espera(2.5); pon('l', 1560, 0, { v = 130 }); pon('l', 1800, 0, { v = 130 }); ola{ n = 5, y = 180, onda = 1.2, tiro = 2.4 }; espera(4.4)
  J.aviso('bocina', 900, 400); pon('u', 1700, 0, { suelta = 'cohete' }); ola{ k = 'j', n = 2, y = 160, dy = 120, v = 470, tiro = 1.8 }; limpio(13)
  for i = 0, mas(4, 6) do pon('m', 1500+i*150, 250+(i%3)*120, { v = 140 }) end; ola{ k = 'w', n = 4, y = 300, cada = .35, ruta = VUELTAB, tiro = 2.2, suelta = 'escolta' }; espera(5)
  peligro('n', { suelta = 'vida' }); espera(4); ola{ k = 's', n = mas(3, 5), y = 90, cada = .7 }; espera(4); pon('l', 1560, 0, { v = 140 }); limpio(20)
  porDetras(200, { k = 'j', n = mas(3, 4), v = 470, tiro = 1.9, suelta = 'bomba' }); espera(3); pon('u', 1700, 0); pon('n', 2200, 0, { suelta = 'balas' }); espera(5); ola{ k = 'w', n = 4, y = 150, onda = 1.1, tiro = 2.2 }; limpio(26); espera(1.4)
end
local fiordo = rapida({
  { k = 'R', yb = 400, w = 1 }, { t = 'E', yt = 310, w = 1.05 }, { k = 'R', yb = 300, w = 1.1 }, { t = 'E', yt = 350, k = 'R', yb = 570, w = 1.25 }, { k = 'A', yb = 280, w = 1 }, { t = 'E', yt = 400, w = 1.05 }, { k = 'R', yb = 310, w = 1.05 }, { puente = 370, w = 1.5 },
  { t = 'E', yt = 240, k = 'R', yb = 465, w = 1.15 }, { t = 'E', yt = 380, k = 'R', yb = 600, w = 1.15 }, { k = 'A', yb = 260, w = 1 }, { t = 'E', yt = 320, k = 'A', yb = 545, w = 1.2 }, { k = 'R', yb = 240, w = 1 }, { k = 'R', yb = 350, w = .9 }, { t = 'E', yt = 410, w = 1.1 },
  { puente = 330, w = 1.5 }, { t = 'E', yt = 370, k = 'R', yb = 590, w = 1.2 }, { t = 'E', yt = 200, k = 'A', yb = 425, w = 1.2 }, { t = 'E', yt = 350, k = 'R', yb = 565, w = 1.2 }, { k = 'R', yb = 250, w = 1.2 } }, { suelto = 'w', premio = 'cohete' })
C[4] = { nombre = 'Los fiordos', lugar = 'Noruega, noviembre de 1944', texto = 'Cruza el fiordo por debajo del radar y vuela la fortaleza.', mus = 'mus4', musj = 'jefeB',
  tramos = { { nombre = 'Las montañas', sub = 'Noruega, noviembre de 1944. Aparecen los reactores', f = montanas }, { nombre = 'La flota escondida', sub = 'Barcos y submarinos al abrigo del fiordo', f = escondida }, { nombre = 'El fiordo', sub = 'Entre la roca y el hielo, por debajo del radar', f = fiordo }, { nombre = 'La fortaleza', sub = 'Cañones excavados en la montaña', f = final('w') } },
  entorno = { { hor = 640, vel = 1.1 }, { hor = 505, vel = 1.1 }, { hor = 530, vel = 3.5, rapido = true }, { hor = 530, vel = 1 } },
  amb = { cielo = 'cielo4', techo = { .15, .19, .25 }, mar = { .95, .92, .95 }, tiempo = 'nieve', lejos = { { 'lejos4a', 1.25, .07 }, { 'lejos4b', .8, .09 }, { 'lejos4b', 1.35, .2 }, { 'lejos4a', .9, .06 } } },
  jefe = { nombre = 'La fortaleza', img = 'jefe4', w = 660, pie = 348, casa = 960, alto = 300, vida = 1300, vtor = 150, quieto = true, tor = { { -215, -211, e = 1.25 }, { -215, 2, e = 1.25 }, { -215, 215, e = 1.25 } }, nucleo = { 184, 150, 62, 74, 0 }, morro = { -330, 20 }, bodega = { -100, -260 }, mot = { { 60, -250 }, { 120, -200 }, { 184, 150 }, { -60, 0 } },
    casco = { { -310, -208, -105, -160 }, { -105, -262, 330, 350 }, { -330, 10, -105, 60 }, { -330, 224, -60, 285 }, { -210, -160, -105, 10 }, { -262, 60, -105, 224 }, { -290, 285, -60, 350 } },
    ciclo = { { 'cortina', 'salva' }, { 'rayo', 'cortina', 'salva', 'cazas' }, { 'cortina', 'rayo', 'anillo', 'salva', 'reactores' } } } }

---------------------------------------------------------------- 5. Las Ardenas
local function ventisca()
  espera(3); ola{ k = 'w', n = 5, y = 230, cada = .3, onda = 1.2, tiro = 2.3 }; pon('t', 1560, 0); espera(3.4)
  columna('kq', 1480); ola{ n = 6, y = 170, cada = .28, ruta = BUCLEB, v = 350, tiro = 2.4, suelta = 'balas' }; espera(4)
  ola{ k = 'j', n = 3, y = 200, dy = 110, cada = .45, v = 490, tiro = 1.8 }; pon('t', 1560, 0, { suelta = 'cohete' }); espera(3.4)
  pon('b', 1620, 170, { suelta = 'bomba' }); columna(mas('kt', 'ktk'), 1600, 320); espera(4); ola{ k = 's', n = 4, y = 90, cada = .6 }; limpio(14)
  porDetras(480, { k = 'w', n = mas(4, 6), tiro = 2, suelta = 'vida' }); espera(3); ola{ k = 'w', n = 4, x = 1450, y = -60, ang = pi-.78, ruta = BAJA, tiro = 2 }; ola{ k = 'w', n = 4, x = 1450, y = 760, ang = pi+.78, ruta = SUBE, tiro = 2 }; espera(3.4)
  columna('tq', 1480); limpio(8); espera(1)
end
local function panzer()
  espera(2.5); columna(mas('tqt', 'tqtk')); ola{ n = 5, y = 170, onda = 1.1, tiro = 2.3 }; espera(5)
  pon('g', 1560, 0, { suelta = 'balas' }); ola{ k = 'j', n = 2, y = 150, dy = 130, v = 480, tiro = 1.7 }; espera(4.4); columna('kt', 1480, 300); ola{ k = 's', n = 3, y = 90, cada = .8, suelta = 'escolta' }; espera(5)
  columna(mas('ttt', 'tttt'), 1480, 250); ola{ k = 'w', n = 4, y = 300, cada = .35, ruta = VUELTA, tiro = 2, suelta = 'cohete' }; espera(6); pon('g', 1560, 0); pon('b', 1620, 190, { suelta = 'vida' }); espera(3); columna('k', 1700); limpio(13)
  porDetras(200, { k = 'j', n = mas(3, 5), v = 470, tiro = 1.9, suelta = 'bomba' }); espera(3); columna(mas('qtkt', 'qtktq'), 1480, 240); ola{ k = 'w', n = 6, y = 130, dy = 50, cada = .2, tiro = 2.2 }; espera(6); ola{ k = 'r', n = mas(4, 6), y = 120, dy = 80, cada = .5, v = 460 }; limpio(10); espera(1.2)
end
local bosque = rapida({
  { k = 'N', yb = 380, w = .95 }, { k = 'Y', yb = 320, w = .95 }, { yt = 320, w = 1.1 }, { k = 'N', yb = 280, w = 1 }, { yt = 340, k = 'Y', yb = 560, w = 1.2 }, { k = 'I', yb = 320, w = 1.1 }, { yt = 390, k = 'N', yb = 605, w = 1.2 }, { k = 'T', yb = 250, w = 1 }, { k = 'N', yb = 340, w = .85 }, { k = 'Y', yb = 250, w = .95 },
  { puente = 380, w = 1.5 }, { yt = 240, k = 'N', yb = 460, w = 1.2 }, { k = 'N', yb = 260, w = .9 }, { yt = 380, k = 'T', yb = 600, w = 1.2 }, { k = 'I', yb = 280, w = 1.1 }, { yt = 300, k = 'N', yb = 520, w = 1.15 }, { k = 'Y', yb = 240, w = .9 }, { puente = 330, w = 1.5 }, { yt = 370, k = 'N', yb = 585, w = 1.2 }, { yt = 210, k = 'I', yb = 430, w = 1.3 } }, { suelto = 'w' })
C[5] = { nombre = 'Las Ardenas', lugar = 'Bastogne, diciembre de 1944', texto = 'Rompe el cerco de Bastogne en lo peor del invierno.', mus = 'mus5', musj = 'jefeA',
  tramos = { { nombre = 'La ventisca', sub = 'Bastogne está cercada. Diciembre de 1944', f = ventisca }, { nombre = 'La columna', sub = 'Carros de combate en la nieve', f = panzer }, { nombre = 'El bosque', sub = 'A la altura de las copas', f = bosque }, { nombre = 'El Mamut', sub = 'Mil toneladas que avanzan sobre la ciudad', f = final('j') } },
  entorno = { { hor = 540, vel = 1.05 }, { hor = 500, vel = 1.15 }, { hor = 530, vel = 3.6, rapido = true }, { hor = 500, vel = .8 } },
  amb = { cielo = 'cielo5', techo = { .235, .25, .27 }, bruma = { .55, .55, .55 }, suelo = 'suelo5', polvo = { .78, .8, .82 }, tiempo = 'ventisca', lejos = { { 'lejos5a', 1.1, .07 }, { 'lejos5a', 1.1, .07 }, { 'lejos5c', 1.2, .2 }, { 'lejos5b', 1, .1 } } },
  jefe = { nombre = 'El Mamut', img = 'jefe5', w = 900, pie = 190, casa = 830, cerca = 560, alto = 380, vida = 1450, vtor = 160, tor = { { -250, -40, e = 1.2 }, { 46, -176, e = 1.5 }, { 284, -88, e = 1.2 } }, nucleo = { 44, 28, 62, 46, 0 }, morro = { -400, -30 }, bodega = { 0, -170 }, mot = { { 340, -90 }, { 365, -90 }, { 44, 30 }, { 0, 0 } },
    casco = { { -430, 40, 450, 190 }, { -360, -24, 450, 40 }, { -180, -90, 130, -24 }, { -110, -160, 110, -90 } },
    ciclo = { { 'salva', 'cortina' }, { 'rayo', 'salva', 'arrolla', 'reactores' }, { 'arrolla', 'cortina', 'rayo', 'anillo', 'salva', 'cazas' } } } }

---------------------------------------------------------------- 6. La base secreta
local function harz()
  espera(3); ola{ k = 'j', n = 4, y = 180, dy = 80, cada = .35, v = 480, tiro = 1.8 }; pon('k', 1560, 0); espera(3)
  ola{ k = 'w', n = 6, y = 430, cada = .26, ruta = BUCLE, v = 360, tiro = 2.2, suelta = 'balas' }; columna('qk', 1560); espera(4)
  ola{ k = 'r', n = mas(5, 7), y = 110, dy = 85, cada = .45, v = 470 }; espera(3); pon('g', 1560, 0, { suelta = 'cohete' }); pon('o', 1600, 180); pon('o', 1800, 300); espera(3.4)
  pon('b', 1620, 160, { suelta = 'bomba' }); pon('b', 1800, 380); columna('kk', 1700, 300); espera(2); ola{ k = 'j', n = 3, x = 1450, y = -60, ang = pi-.6, v = 470, cada = .4, ruta = { { .8, 0 }, { .7, .86 } }, tiro = 1.7 }; limpio(14)
  porDetras(480, { k = 'j', n = mas(3, 5), v = 480, tiro = 1.9, suelta = 'vida' }); espera(3); ola{ k = 's', n = 4, y = 90, cada = .55 }; ola{ k = 'w', n = 5, y = 180, dy = 70, cada = .15, v = 340, tiro = 2 }; limpio(9); espera(1)
end
local function rampas()
  espera(2.5); pon('v', 1560, 0); pon('v', 1900, 0, { sale = 820 }); ola{ k = 'w', n = 4, y = 200, cada = .32, onda = 1.2, tiro = 2.2 }; espera(4)
  ola{ k = 'r', n = mas(5, 8), y = 480, dy = -80, cada = .4, v = 480, suelta = 'balas' }; pon('k', 1560, 0); pon('v', 1800, 0); espera(4.4)
  pon('g', 1560, 0); pon('v', 1860, 0, { sale = 900 }); pon('g', 2160, 0, { suelta = 'cohete' }); ola{ k = 'j', n = 3, y = 140, dy = 90, cada = .4, v = 480, tiro = 1.7 }; espera(6)
  columna(mas('tkt', 'tktq'), 1480, 260); ola{ k = 's', n = 4, y = 90, cada = .6, suelta = 'escolta' }; espera(5); limpio(8)
  porDetras(200, { k = 'w', n = mas(5, 7), tiro = 2, suelta = 'vida' }); espera(3); for i = 0, mas(2, 3) do pon('v', 1560+i*260, 0, { sale = 1050-i*120 }) end; ola{ k = 'r', n = 5, y = 110, dy = 90, cada = .5, v = 470, onda = .8 }; espera(5)
  pon('b', 1620, 170, { suelta = 'bomba' }); pon('b', 1850, 330); columna('kgk', 1560, 320); ola{ k = 'j', n = mas(3, 5), y = 250, cada = .5, v = 490, ruta = VUELTA, tiro = 1.7 }; limpio(16); espera(1.2)
end
local tunel = rapida({
  { k = 'Q', yb = 400, w = .95 }, { t = 'O', yt = 310, w = 1 }, { k = 'X', yb = 320, w = 1.05 }, { t = 'O', yt = 350, k = 'Q', yb = 565, w = 1.2 }, { k = 'Q', yb = 290, w = .95 }, { t = 'O', yt = 390, w = 1 }, { t = 'O', yt = 230, k = 'X', yb = 450, w = 1.15 }, { puente = 370, w = 1.45 }, { k = 'X', yb = 280, w = 1 }, { t = 'O', yt = 380, k = 'Q', yb = 595, w = 1.15 },
  { t = 'O', yt = 260, k = 'Q', yb = 475, w = 1.1 }, { k = 'Q', yb = 250, w = .95 }, { t = 'O', yt = 400, w = 1.05 }, { t = 'O', yt = 310, k = 'X', yb = 525, w = 1.15 }, { puente = 340, w = 1.45 }, { t = 'O', yt = 385, k = 'Q', yb = 600, w = 1.15 }, { k = 'X', yb = 250, w = 1 }, { t = 'O', yt = 290, k = 'Q', yb = 500, w = 1.1 }, { t = 'O', yt = 200, k = 'Q', yb = 410, w = 1.1 }, { t = 'O', yt = 360, k = 'X', yb = 575, w = 1.15 }, { k = 'Q', yb = 260, w = 1.2 } }, { base = 'Q', suelto = 'r', premio = 'cohete' })
C[6] = { nombre = 'La base secreta', lugar = 'Montes del Harz, abril de 1945', texto = 'Entra en la montaña y acaba con la última arma del Reich.', mus = 'mus6', musj = 'jefeC',
  tramos = { { nombre = 'El Harz', sub = 'Alemania, abril de 1945. La última misión', f = harz }, { nombre = 'Las rampas', sub = 'Derriba los cohetes antes de que salgan', f = rampas }, { nombre = 'El túnel', sub = 'Dentro de la montaña. ¡Ni un roce!', f = tunel }, { nombre = 'El Cuervo Negro', sub = 'La última arma secreta', f = final('j') } },
  entorno = { { hor = 540, vel = 1.1 }, { hor = 500, vel = 1.15 }, { hor = 530, vel = 3.7, rapido = true }, { hor = 905, vel = 1.6 } },
  amb = { cielo = 'cielo6', techo = { .145, .145, .145 }, bruma = { .34, .24, .19 }, suelo = 'suelo6', polvo = { .3, .25, .22 }, tiempo = 'ceniza', tunel = 3, lejos = { { 'lejos6a', 1.1, .09 }, { 'lejos6b', 1.05, .1 }, { 'lejos6a', 1, .1 }, { 'lejos6a', 1, .1 } } },
  jefe = { nombre = 'El Cuervo Negro', img = 'jefe6', w = 980, alto = 220, casa = 930, vida = 1900, vtor = 180, reactor = true, tor = { { -297, -70, e = 1 }, { 122, -144, e = 1 }, { -378, 92, ab = true, e = 1 } }, nucleo = { -128, -13, 54, 44, 0 }, morro = { -485, 12 }, bodega = { -120, 140 }, mot = { { 10, -2 }, { 82, 18 }, { 164, 46 }, { 240, 68 }, { 312, 87 }, { 388, 108 } },
    casco = { { -480, -25, -330, 60 }, { -330, -66, 110, 112 }, { 110, -130, 330, 140 }, { 210, -205, 470, 0 } },
    ciclo = { { 'bombas', 'cortina' }, { 'espiral', 'reactores', 'rayo', 'bombas', 'cohetes' }, { 'embestida', 'espiral', 'cortina', 'rayo', 'embestida', 'cohetes', 'anillo' } } } }
