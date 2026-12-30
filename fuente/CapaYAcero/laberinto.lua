-- El laberinto: nivel de PRUEBA de la 2.76, en gris y fuera de la historia. Pone a prueba otro tipo de nivel: salas en cuatro
-- plantas que se recorren en cualquier dirección, losas que abren rejas unos segundos, suelos falsos, pocas peleas (tres duelos)
-- y cosas escondidas. No hay flecha de objetivo. Todo lo propio (dibujo en gris, faroles, frascos, autómata) está en capL.lua.
--
-- Plano (cinco columnas A..E de 1100 de ancho; plantas 4..1 de arriba abajo; suelo de cada planta en FY):
--   4: A4 = B4 (losa) = C4 (cuchillas, suelo falso) |reja de losa| D4 (losa de vuelta) |reja, palanca en E1| E4 (capitán y palanca de la salida)
--   3: A3 (INICIO) |reja de la salida| B3 (PUERTA) |muro| C3 (cuarto secreto: frasco) |reja, palanca dentro| D3 = E3
--   2: A2 = B2 (guardia) = C2 (puente de tablas sueltas sobre el foso) = D2 (saeteras) = E2 (alabardero)
--   1: el sótano, de punta a punta: púas, saeteras, cuchillas, el otro frasco y, al fondo (E1), la palanca que abre E4
-- Huecos entre plantas: A4-A3, D4-D3, C4->C3 (suelo falso), A3-A2, E3-E2, A2-A1, E2-E1 y el foso de C2 -> C1.
local L = {}
L.theme = 'gris'
L.story = 'capL'
L.sala = true
L.sub = 'prueba de nivel con salas, losas y secretos'
L.heavy = true
L.width = 5500
L.camMinX = 0
L.killY = 1900
L.camMinY = -60
L.camMaxY = 790
L.camFeet = 470
L.indoor = {{-400, 6000}}
local CW = 1100
local FY = {1400, 1060, 720, 380}
L.FY, L.CW = FY, CW
local S = {}
local function add(x, y, w, h, o) local s = {x=x, y=y, w=w, h=h, kind='none', gris=true}; for k, v in pairs(o or {}) do s[k] = v end; S[#S+1] = s; return s end
-- forjado de la planta f, con sus huecos {x0, x1}
local function slab(f, holes)
  local x = 0
  for _, h in ipairs(holes) do add(x, FY[f], h[1] - x, 40); x = h[2] end
  add(x, FY[f], L.width - x, 40)
end
-- entre dos salas: 'vano' (dintel y paso libre), 'muro', o una reja (tabla con lever/timed)
local function between(f, c, what)
  local x, top = (c - 1)*CW - 30, FY[f] - 300
  if what == 'muro' then add(x, top, 60, 300)
  else
    add(x, top, 60, 180)
    if type(what) == 'table' then what.x, what.y, what.w, what.h, what.kind = x + 10, FY[f] - 120, 40, 120, 'gate'; S[#S+1] = what end
  end
end

add(-300, -400, 300, 2600); add(L.width, -400, 300, 2600)           -- muros de fuera
add(0, -400, L.width, 480)                                            -- techo de la planta 4 (hasta y=80)
add(0, FY[1], L.width, 500)                                           -- suelo del sótano
slab(4, {{120, 280}, {2700, 2860}, {3600, 3760}})
slab(3, {{800, 960}, {5200, 5360}})
slab(2, {{100, 260}, {2500, 2980}, {4480, 4640}})
-- planta 4
between(4, 2, 'vano'); between(4, 3, 'vano'); between(4, 4, {lever='losa1', timed=true, name='g_losa'}); between(4, 5, {lever='e4', name='g_e4'})
-- planta 3
between(3, 2, {lever='salida', name='g_salida'}); between(3, 3, 'muro'); between(3, 4, {lever='c3', name='g_c3'}); between(3, 5, 'vano')
-- plantas 2 y 1
for c = 2, 5 do between(2, c, 'vano'); between(1, c, 'vano') end
-- suelo falso de C4 y tablas sueltas sobre el foso de C2
S[#S+1] = {x=2700, y=FY[4], w=160, h=16, kind='crumble', oneway=true, crumble=true, name='falso'}
for i = 0, 2 do S[#S+1] = {x=2500 + i*160, y=FY[2], w=160, h=16, kind='crumble', oneway=true, crumble=true, name='tabla'..i} end
L.solids = S

-- losas: abren la reja de C4|D4 unos segundos. La de D4 es para la vuelta
L.plates = {{x=1240, y=FY[4], w=70, id='losa1', time=7.5}, {x=3400, y=FY[4], w=70, id='losa1', time=7.5}}
-- palancas (de un tajo): la de la salida, al fondo de E4; la del cuarto secreto, dentro; y la que abre E4, al fondo del sótano
L.levers = {{x=5400, y=FY[4]-50, id='salida'}, {x=3190, y=FY[3]-50, id='c3'}, {x=5400, y=FY[1]-50, id='e4'}}
L.hazards = {
  {x=1700, y=FY[4]-24, w=130, h=24},                                  -- B4, en plena carrera
  {x=3900, y=FY[2]-24, w=130, h=24},                                  -- D2
  {x=1400, y=FY[1]-24, w=130, h=24}, {x=1900, y=FY[1]-24, w=130, h=24},   -- sótano: a los lados del frasco
  {x=3400, y=FY[1]-24, w=130, h=24},
}
L.traps = {
  {kind='pendulum', x=2450, y=FY[4]-230, len=200, T=3.0},
  {kind='pendulum', x=3060, y=FY[4]-230, len=200, T=3.0, ph=0.5},
  {kind='pendulum', x=3900, y=FY[3]-230, len=200, T=2.8},
  {kind='pendulum', x=4100, y=FY[1]-230, len=200, T=2.8, ph=0.3},
  {kind='darts', x=4370, y=FY[2]-42, dir=-1, T=2.6},
  {kind='darts', x=40, y=FY[1]-42, dir=1, T=3.0},
}
L.enemies = {
  {x=1700, y=FY[2], kind='guard', minX=1160, maxX=2140, tag='guardia'},
  {x=4900, y=FY[2], kind='halberd', minX=4700, maxX=5180, tag='alabardero'},
  {x=5000, y=FY[4], kind='guard', sc=1.15, minX=4470, maxX=5330, tag='capitán'},
}
-- faroles (los lleva capL.lua: valen en cualquier orden) y frascos de vida
L.faroles = {{x=420, y=FY[3]}, {x=700, y=FY[4]}, {x=3560, y=FY[2]}, {x=4250, y=FY[3]}, {x=4150, y=FY[4]}, {x=900, y=FY[1]}}
L.frascos = {{x=2420, y=FY[3]}, {x=1650, y=FY[1]}}
L.checkpoints = {{x=420, y=FY[3], ride='-'}}                          -- el juego solo usa el primero; capL lo va moviendo
L.start = {x=420, y=FY[3]}
L.door = {x=1650, y=FY[3]}
L.props, L.back, L.hints = {}, {}, {}
L.coins = {}
local function row(x, y, n, dx) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y} end end
row(1900, FY[4]-40, 4, 70); row(3500, FY[4]-40, 2, 190); row(4500, FY[4]-40, 3, 80)
row(2300, FY[3]-40, 6, 70); row(3500, FY[3]-40, 3, 80); row(4600, FY[3]-40, 4, 80)
row(300, FY[2]-40, 4, 80); row(2540, FY[2]-60, 3, 160); row(3300, FY[2]-40, 3, 80)
row(500, FY[1]-40, 4, 80); row(1560, FY[1]-40, 3, 90); row(2300, FY[1]-40, 5, 90); row(4700, FY[1]-40, 5, 90)
return L
