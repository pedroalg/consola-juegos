-- El guion de la misión 1, el Canal (las demás, en misiones.lua). Cada tramo es una corrutina: espera(s) deja pasar el tiempo, limpio(s) espera a que no queden enemigos.
-- Cada misión es una entrada de J.campana: tramos, entorno (horizonte y velocidad de cada tramo), jefe y nombres.
local J = require 'juego'
local pi = math.pi
local function espera(s) local t = 0; while t < s do coroutine.yield(); t = t+1/60 end end
local function limpio(s) local t = 0; while t < s and J.quedan() > 0 do coroutine.yield(); t = t+1/60 end end
local ola, pon = J.ola, J.pon
-- rutas: {segundos, giro}. Con ang = pi van a la izquierda; giro positivo los levanta
local BUCLE = { { 2.1, 0 }, { 2*pi/3.1, 3.1 } }
local BUCLEB = { { 2.1, 0 }, { 2*pi/3.1, -3.1 } }
local BAJA = { { .9, 0 }, { .9, .87 } }               -- entra cayendo desde arriba y se endereza
local SUBE = { { .9, 0 }, { .9, -.87 } }
local VUELTA = { { 3.1, 0 }, { pi/2.4, 2.4 } }        -- llega, da media vuelta y se va por donde vino
local VUELTAB = { { 3.1, 0 }, { pi/2.4, -2.4 } }
local DETRAS, DETRASB = { { 3.2, 0 }, { pi/2.5, 2.5 } }, { { 3.2, 0 }, { pi/2.5, -2.5 } }
local function detras(y) J.aviso('detras', 60, y) end
local function mas(a, b) return J.duo and b or a end

local function acantilados()
  espera(3)
  ola{ n = 4, y = 250, cada = .4 }; espera(3)
  ola{ n = 5, y = 430, cada = .35, onda = 1.1, suelta = 'balas' }; espera(3.6)
  ola{ n = mas(4, 6), x = 1450, y = -60, ang = pi-.78, ruta = BAJA, tiro = 2.6 }; espera(2.2)
  ola{ n = mas(4, 6), x = 1450, y = 760, ang = pi+.78, ruta = SUBE, tiro = 2.6 }; espera(3.4)
  pon('o', 1560, 330, { suelta = 'cohete' }); pon('o', 1760, 190); if J.duo then pon('o', 1900, 460) end
  ola{ n = 5, y = 500, cada = .32, ruta = BUCLE, v = 340, tiro = 2.8 }; espera(4.2)
  ola{ n = 5, y = 170, cada = .32, ruta = BUCLEB, v = 340, tiro = 2.8, suelta = 'balas' }; espera(4.6)
  pon('b', 1620, 250, { suelta = 'bomba' }); espera(3)
  ola{ n = 4, y = 520, onda = 1.3, tiro = 2.4 }; limpio(13)
  detras(470); espera(1); ola{ n = mas(3, 5), x = -170, y = 500, dy = -34, ang = 0, v = 380, cada = .3, ruta = DETRAS, suelta = 'vida' }; espera(4)
  ola{ n = 6, y = 150, dy = 62, cada = .16, v = 330, tiro = 2.6 }; limpio(7); espera(1)
end
local function convoy()
  espera(2.5)
  pon('l', 1560, 0, { v = 120 }); espera(1.6); ola{ n = 4, y = 200, onda = 1, tiro = 2.6 }; espera(2.6)
  pon('l', 1560, 0, { v = 150, suelta = 'cohete' }); if J.duo then pon('l', 1840, 0, { v = 150 }) end; espera(3)
  ola{ k = 's', n = 3, y = 110, cada = .9, v = 300, suelta = 'balas' }; espera(5)
  for i = 0, mas(3, 5) do pon('m', 1500+i*170, 300+(i%2)*190, { v = 130 }) end; ola{ n = 5, y = 180, ruta = VUELTA, tiro = 2.4, cada = .3 }; espera(5)
  pon('b', 1620, 190, { suelta = 'escolta' }); pon('l', 1600, 0, { v = 130 }); espera(4)
  ola{ k = 's', n = mas(3, 5), y = 90, cada = .7 }; limpio(12)
  detras(200); espera(1); ola{ n = mas(4, 6), x = -170, y = 170, dy = 32, ang = 0, v = 390, cada = .28, ruta = DETRASB, tiro = 2.2, suelta = 'vida' }; espera(4.4)
  J.aviso('peligro', 1000, 500); pon('n', 1750, 0, { suelta = 'bomba' }); espera(5)
  ola{ n = 4, y = 160, onda = 1.2, tiro = 2.8 }; espera(5); ola{ k = 's', n = 2, y = 90, cada = .8, suelta = 'balas' }
  limpio(22); if J.duo then pon('n', 1750, 0, { suelta = 'vida' }); limpio(20) end
  espera(1.5)
end
-- puerto: k abajo (P pila, G grúa, F fuerte, M mástil) con la punta en yb; yt: un puente con esa altura por debajo; w: segundos hasta el siguiente
local PASOS = {
  { k = 'P', yb = 420, w = 1.05 }, { yt = 300, w = 1.15 }, { k = 'G', yb = 350, w = 1.0 }, { k = 'P', yb = 300, w = 1.15 }, { yt = 380, k = 'P', yb = 585, w = 1.35 },
  { puente = 400, w = 1.55 }, { k = 'F', yb = 330, w = 1.1 }, { yt = 330, k = 'M', yb = 545, w = 1.2 }, { k = 'M', yb = 250, w = .95 }, { yt = 250, k = 'P', yb = 470, w = 1.2 }, { yt = 410, w = 1.1 },
  { k = 'G', yb = 290, w = 1.0 }, { yt = 210, k = 'F', yb = 440, w = 1.3 }, { puente = 330, w = 1.5 }, { yt = 390, k = 'P', yb = 595, w = 1.25 }, { k = 'M', yb = 260, w = .9 }, { yt = 330, k = 'G', yb = 540, w = 1.1 }, { yt = 200, k = 'P', yb = 405, w = 1.3 } }
-- vuelo rasante: t (pieza que cuelga, 'U' si no se dice) con la punta en yt; puente: viga a esa altura sobre la pieza 'base'
local function rapida(L, o) return function()
  o = o or {}; J.freno = nil; espera(3.4); local yant = 350
  local X = 1620
  for i, p in ipairs(L) do
    local arriba, abajo = p.yt or 40, p.yb or 640; local y = (arriba+abajo)/2
    if p.puente then J.obstaculo('V', X+300, p.puente); J.obstaculo(o.base or 'P', X+300, p.puente-4); y = p.puente-150 end
    if p.yt then J.obstaculo(p.t or 'U', X, p.yt) end
    if p.k then J.obstaculo(p.k, X, p.yb) end
    J.aviso('hueco', 1200, y, 0, i)
    for k = 0, p.puente and 5 or 2 do local q = math.min(1, (k+1)/3); J.mejora('medalla', X-170+k*85+(p.puente and 60 or 0), yant+(y-yant)*(.5-.5*math.cos(q*pi)), 300) end
    if i == 7 then J.mejora('vida', X+180, y, 300); if J.duo then J.mejora('vida', X+270, y, 300) end elseif i == 13 then J.mejora(o.premio or 'balas', X+190, y, 300) end
    if i%5 == 4 then pon(o.suelto or 'm', X+190, y > 340 and 180 or 520, { v = o.suelto and 380 or 300 }) end
    yant = y; espera(p.w)
  end
  espera(2); J.freno = true; espera(2)
end end
local puerto = rapida(PASOS)
local function final(escolta) return function()
  espera(2); ola{ k = escolta, n = 5, y = 200, dy = 70, cada = .15, v = 330, suelta = 'bomba' }; espera(2.5); J.mejora('vida', 1450, 330); if J.duo then J.mejora('vida', 1540, 420) end; limpio(6); espera(.5)
  J.aviso('peligro', 1000, 330); espera(2.2); J.nuevoJefe()
  while true do coroutine.yield() end
end end
local coloso = final()
J.campana = { { nombre = 'El Canal', lugar = 'Normandía, junio de 1944', texto = 'Cubre el desembarco y abre el puerto de Cherburgo.', 
  tramos = { { nombre = 'Los acantilados', sub = 'Normandía, 6 de junio de 1944', f = acantilados }, { nombre = 'El convoy', sub = 'Lanchas y escoltas alemanas en el Canal', f = convoy }, { nombre = 'El puerto', sub = 'Cherburgo en llamas. ¡A ras de agua!', f = puerto }, { nombre = 'El Coloso', sub = 'El arma secreta de la Luftwaffe', f = coloso } },
  mus = 'mus1', musj = 'jefeA',
  entorno = { { hor = 560, vel = 1 }, { hor = 505, vel = 1.15 }, { hor = 530, vel = 3.3, rapido = true }, { hor = 905, vel = 1.5 } },
  jefe = { nombre = 'El Coloso', img = 'jefe', w = 880, tor = { { -250, -112 }, { 192, -76 }, { -265, 116, ab = true } }, nucleo = { 12, -2, 42, 42, -20 }, morro = { -412, -4 }, bodega = { -25, 150 }, mot = { { -261, 15 }, { -152, 23 }, { 121, 23 }, { 270, 25 } }, helice = true,
    ciclo = { false, { 'barrido', 'bombas', 'anillo', 'cazas' }, { 'embestida', 'anillo', 'barrido', 'bombas', 'embestida', 'cazas' } } } } }
return { rapida = rapida, final = final, espera = espera, limpio = limpio, mas = mas, detras = detras, BUCLE = BUCLE, BUCLEB = BUCLEB, BAJA = BAJA, SUBE = SUBE, VUELTA = VUELTA, VUELTAB = VUELTAB, DETRAS = DETRAS, DETRASB = DETRASB }
