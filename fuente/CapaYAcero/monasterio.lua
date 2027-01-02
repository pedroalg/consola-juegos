-- Capítulo 13: San Blas de la Nieve (guion y dibujo propio en cap10.lua). Desde la 2.82 es un nivel por salas (salas.lua): un corte del
-- monasterio que se recorre en cualquier dirección, con el claustro nevado en medio. La versión de pasillo quedó en la 2.81.
--   abajo (suelos 2200 y 2300): bodega · nevero · cripta (a oscuras) y, debajo, el osario (suelo 2680)
--   planta baja (1600):  cocina · refectorio · CLAUSTRO (inicio, los tres portillos) · sala capitular · iglesia (el portón)
--   planta alta (1000):  celdas · biblioteca (tres pisos de estantes) · galería del claustro · escritorio
--   arriba (400):        torre de la campana y la azotea de la iglesia (Lesage)
-- Primera parte: las sogas de los tres portillos están repartidas por la casa (I celdas, II bodega, III escritorio) y se cortan en
-- cualquier orden. Con los tres cerrados, fray Bernabé abre la biblioteca; los papeles abren la losa de la cripta; en la cripta la reja
-- del fondo (C) se abre desde el osario. De la iglesia se sube a la torre, y de la torre a la azotea.
local SA = require 'salas'
local L = {}
L.theme = 'monasterio'
L.story = 'cap10'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 11: El Ingenio'
L.bossName = 'ADRIEN LESAGE, EL VALÓN'
L.width = 9960
L.height = 2860
L.top = -900
L.killY = 3300
L.camMinX = 0
L.camMinY = -900
L.camMaxY = 2160
L.camFeet = 500
L.waveDrop = 260
L.indoor = {}                                                         -- cap10.lua lo cambia según la sala (en el claustro y la azotea nieva)

-- {nombre, x0, y0, x1, y1, fondo}
L.rooms = {
  -- planta baja
  {'La cocina', 300, 1280, 1300, 1600, 'cocina'},
  {'', 1300, 1480, 1380, 1600},
  {'El refectorio', 1380, 1240, 3000, 1600, 'refectorio'},
  {'', 3000, 1480, 3080, 1600},
  {'El claustro', 3080, 60, 5680, 1600, 'claustro'},
  {'', 5680, 1480, 5760, 1600},
  {'La sala capitular', 5760, 1280, 6700, 1600, 'capitular'},
  {'', 6700, 1480, 6900, 1600},
  {'La iglesia', 6900, 640, 9300, 1600, 'iglesia'},
  {'', 9300, 1480, 9380, 1600},
  -- planta alta
  {'Las celdas', 300, 740, 1700, 1000, 'celdas'},
  {'', 760, 1000, 920, 1280},                           -- suelo podrido de las celdas: cae a la cocina
  {'', 1120, 1000, 1280, 1280},                         -- de la cocina a las celdas
  {'', 1700, 880, 1780, 1000},
  {'La biblioteca', 1780, -100, 3000, 1000, 'biblioteca'},
  {'', 3000, 880, 3080, 1000},
  {'', 5680, 880, 5760, 1000},
  {'El escritorio', 5760, 700, 6700, 1000, 'escritorio'},
  {'', 6510, 1000, 6700, 1280},                         -- de la sala capitular al escritorio, trepando
  -- abajo
  {'', 500, 1600, 680, 1840},
  {'La bodega', 300, 1840, 2100, 2200, 'bodega'},
  {'', 2100, 2080, 2180, 2200},
  {'El nevero', 2180, 1840, 3000, 2300, 'nevero'},
  {'', 2720, 1600, 2880, 1840},                         -- del refectorio al nevero
  {'', 3000, 2080, 3700, 2200, 'paso'},
  {'', 5860, 1600, 6020, 1860},                         -- la losa de la sala capitular
  {'La cripta', 3700, 1860, 7300, 2200, 'cripta'},
  {'', 4000, 2200, 4160, 2340}, {'', 4920, 2200, 5080, 2340}, {'', 6110, 2200, 6300, 2340},
  {'El osario', 3700, 2340, 6300, 2680, 'osario'},
  {'', 7000, 1600, 7160, 1860},                         -- de la cripta a la iglesia
  -- arriba
  {'La torre de la campana', 9380, 60, 9840, 1600, 'torre'},
  {'', 9300, 270, 9380, 400},
  {'La terraza', 6900, -900, 9300, 400, 'azotea'},
}
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x, feet - 120, 40, 120, 'gate'; return t end
local function ledge(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=18, kind='ledge', oneway=true, name=name} end
local function rep(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=16, kind='none', rep=true, oneway=true, name=name} end   -- repisa: la pinta cap10
local function plk(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=16, kind='plank', oneway=true, name=name} end
local function ice(x0, x1, y, h) return {x=x0, y=y, w=x1 - x0, h=h, kind='none', ice=true, hielo=true} end
L.extra = {
  gate(3020, 1000, {lever='c10_claustro', name='g_bib'}), gate(1720, 1000, {lever='c10_claustro', name='g_bib2'}),
  gate(6400, 2200, {lever='c10_osario', name='g_cri'}),
  gate(3600, 2200, {lever='c10_atajo', name='g_ata'}),                -- solo se abre desde la cripta
  gate(6820, 1600, {lever='c10_torre', name='g_cap'}), gate(9320, 1600, {lever='c10_torre', name='g_to'}),
  {x=5860, y=1600, w=160, h=36, kind='none', name='losa'},             -- la losa de la cripta (la quita el guion)
  {x=7000, y=1600, w=160, h=36, kind='none', name='tapa'},             -- la trampilla de la iglesia, cerrada durante el asalto
  -- el claustro: repisas de la galería del oeste y el tejadillo del pozo, entre palo y palo
  plk(3120, 3270, 1450), plk(3330, 3480, 1310), plk(3120, 3270, 1160),
  ledge(3080, 3700, 1000, 'galO'), ledge(5060, 5680, 1000, 'galE'), {x=4230, y=1000, w=300, h=18, kind='plank', oneway=true, name='puente'},
  -- el refectorio: el púlpito del lector y la viga de las lámparas (primer nombre)
  ledge(2080, 2290, 1440, 'pulpito'), {x=1760, y=1400, w=140, h=14, kind='chandelier', oneway=true},
  -- de la cocina a las celdas (las repisas de un hueco nunca lo tapan entero)
  rep(1120, 1200, 1460), rep(1200, 1280, 1330), rep(1120, 1200, 1180),
  {x=760, y=1000, w=160, h=16, kind='crumble', oneway=true, crumble=true, name='podrido'},
  -- de la cocina a la bodega
  rep(500, 590, 2070), rep(590, 680, 1940), rep(500, 590, 1790),
  -- el nevero: bloques de hielo y repisas hasta el refectorio
  ice(2300, 2460, 2230, 70), ice(2460, 2640, 2160, 140),
  rep(2720, 2800, 2070), rep(2800, 2880, 1940), rep(2720, 2800, 1790),
  -- la biblioteca, de estante en estante
  rep(2700, 2920, 860), rep(2400, 2600, 720), rep(1780, 2240, 640, 'estante1'), rep(1790, 1980, 490),
  rep(2540, 3000, 490, 'estante2'), rep(2840, 3000, 350), rep(2560, 2760, 210), rep(1870, 2080, 150, 'mesa'),
  -- la sala capitular: machón que cuelga del techo (entre él y el muro se trepa) y poyos
  {x=6450, y=1280, w=60, h=200, kind='none', machon=true, name='machon'},
  -- la cripta
  rep(5860, 5940, 2070), rep(5940, 6020, 1965), rep(5860, 5940, 1810),
  rep(4330, 4520, 2050, 'nicho'),                                     -- segundo nombre
  {x=6110, y=2200, w=190, h=16, kind='plank', oneway=true, name='trampilla'},   -- solo se pasa hacia arriba
  rep(7000, 7080, 2070), rep(7080, 7160, 1965), rep(7000, 7080, 1810),
  -- el osario
  {x=6050, y=2340, w=60, h=220, kind='none', machon=true, name='machon2'},
  rep(4000, 4080, 2540), rep(4080, 4160, 2400),
  -- la iglesia: dos tribunas
  ledge(7360, 7620, 1430, 'trib1'), ledge(8900, 9160, 1430, 'trib2'),
  -- la torre
  plk(9660, 9840, 1460), plk(9380, 9540, 1320), plk(9660, 9840, 1190), {x=9590, y=850, w=60, h=250, kind='none', machon=true, name='machon3'},
  plk(9380, 9590, 850, 'descanso'), plk(9660, 9840, 700), plk(9380, 9550, 560), plk(9680, 9840, 430), plk(9470, 9640, 290),
}
L.bars = {{x=3970, y=750, rigid=true}, {x=4795, y=750, rigid=true}, {x=2270, y=240, rigid=true}}
L.cornisas = {{1120, 1700, 2010, stone=true}, {2040, 2560, 20, stone=true}, {4290, 4840, 2490, stone=true}}
L.hazards = {{x=1150, y=2176, w=500, h=24}, {x=4320, y=2656, w=480, h=24}}
L.traps = {
  {kind='pendulum', x=5330, y=2450, len=200, T=2.8}, {kind='pendulum', x=5640, y=2450, len=200, T=2.8, ph=0.4},
}
-- las sogas que sostienen los rastrillos (candle: las dibuja cap10.lua; port: el portillo que cierran) y la de la campana
L.levers = {
  {id='p1', x=400, y=930, candle=true, port=3550}, {id='p2', x=2000, y=2130, candle=true, port=4380}, {id='p3', x=6400, y=930, candle=true, port=5200},
  {id='campana', x=8900, y=340, candle=true},
  {id='c10_osario', x=5960, y=2630}, {id='c10_atajo', x=3800, y=2150},
}
L.props = {
  {kind='brazier', x=4080, y=1600}, {kind='brazier', x=4980, y=1600}, {kind='cross', x=4620, y=1600}, {kind='brazier', x=5560, y=1600}, {kind='brazier', x=5420, y=1000},
  {kind='candelabra', x=1480, y=1600}, {kind='candelabra', x=2560, y=1600},
  {kind='candelabra', x=1860, y=1000}, {kind='candelabra', x=2960, y=490}, {kind='candelabra', x=2040, y=150},
  {kind='candelabra', x=5800, y=1000}, {kind='candelabra', x=6150, y=1600},
  {kind='torch', x=360, y=2040}, {kind='torch', x=980, y=2040}, {kind='torch', x=1880, y=2040}, {kind='torch', x=3200, y=2120}, {kind='torch', x=2240, y=2060},
  {kind='torch', x=4700, y=2060}, {kind='torch', x=5800, y=2060}, {kind='torch', x=6560, y=2060}, {kind='torch', x=7240, y=2060},
  {kind='torch', x=3780, y=2540}, {kind='torch', x=5150, y=2540}, {kind='torch', x=5900, y=2540},
  {kind='candelabra', x=7240, y=1600}, {kind='candelabra', x=7920, y=1600}, {kind='candelabra', x=8620, y=1600}, {kind='candelabra', x=9230, y=1600},
  {kind='banner', x=7500, y=1000, cloth='cloth2', w=80, h=230}, {kind='banner', x=9020, y=1000, cloth='cloth2', w=80, h=230},
  {kind='torch', x=9400, y=1480}, {kind='torch', x=9820, y=1040}, {kind='torch', x=9400, y=740}, {kind='torch', x=9820, y=320},
  {kind='brazier', x=8620, y=400}, {kind='brazier', x=7020, y=400},
}
L.lights = {{x=4700, y=2080, r=280}, {x=5800, y=2080, r=300}, {x=6560, y=2080, r=280}, {x=7240, y=2080, r=300}, {x=3780, y=2560, r=260}, {x=5150, y=2560, r=280}, {x=5900, y=2560, r=300}}
L.start = {x=4720, y=1600}
L.checkpoints = {{x=4720, y=1600, ride='-'}}                          -- solo el primero; cap10 lo va moviendo (L.cps)
L.cps = {{4720, 1600}, {1560, 1600}, {1230, 1600}, {1400, 1000}, {800, 2200}, {2250, 2300}, {3300, 1000}, {5350, 1000}, {6250, 1600}, {2640, 1000}, {2640, 490},
  {5740, 2200}, {3880, 2680}, {5800, 2680}, {6640, 2200}, {7300, 1600}, {9460, 1600}, {9460, 850}, {9200, 400}, {8640, 400}}
L.enemies = {
  -- saqueadores repartidos por la casa; cada uno guarda su trozo de suelo
  {x=1750, y=1600, kind='guard', minX=1420, maxX=2660}, {x=2350, y=1600, kind='halberd', minX=1420, maxX=2660}, {x=2190, y=1440, kind='archer', minX=2090, maxX=2260},
  {x=900, y=1600, kind='halberd', minX=720, maxX=1230},
  {x=560, y=1000, kind='guard', minX=330, maxX=720}, {x=1000, y=1000, kind='guard', minX=940, maxX=1080}, {x=1560, y=1000, kind='halberd', minX=1300, maxX=1660},
  {x=900, y=2200, kind='guard', minX=720, maxX=1100}, {x=1850, y=2200, kind='halberd', minX=1700, maxX=2060}, {x=1980, y=2200, kind='guard', minX=1700, maxX=2060},
  {x=4380, y=1000, kind='archer', minX=4240, maxX=4490},
  {x=5600, y=1000, kind='guard', minX=5240, maxX=5660},
  {x=6100, y=1600, kind='guard', minX=5800, maxX=6400}, {x=6300, y=1600, kind='halberd', minX=5800, maxX=6400},
  {x=6000, y=1000, kind='guard', minX=5800, maxX=6460}, {x=6250, y=1000, kind='archer', minX=5800, maxX=6460},
  {x=2200, y=1000, kind='guard', minX=1820, maxX=2940}, {x=2450, y=1000, kind='halberd', minX=1820, maxX=2940}, {x=2000, y=640, kind='guard', minX=1800, maxX=2200}, {x=2760, y=490, kind='archer', minX=2560, maxX=2960},
  -- la cripta: centinelas con farol
  {x=5420, y=2200, kind='guard', watch=true, lamp=true, face=-1, minX=5110, maxX=5780},
  {x=4500, y=2200, kind='halberd', watch=true, lamp=true, face=1, minX=4190, maxX=4880},
  {x=5860, y=2680, kind='halberd', watch=true, lamp=true, face=-1, minX=5700, maxX=5990},
  {x=6600, y=2200, kind='guard', watch=true, lamp=true, face=1, minX=6460, maxX=6700},
  {x=9500, y=850, kind='guard', minX=9390, maxX=9560}, {x=9460, y=560, kind='archer', minX=9390, maxX=9520},
  {x=7300, y=400, kind='elite', sub='lesage', skin='lesage', hp=15, gmax=6, sc=1.06, nokill=true, minX=7000, maxX=8480},
}
L.door = {x=100, y=3600}          -- no hay puerta: el final lo pone el guion
L.back, L.hints, L.plates = {}, {}, {}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(3160, 1410, 2, 60); row(3370, 1270, 2, 60); row(3160, 1120, 2, 60); row(3970, 830, 1, 0); row(4290, 960, 3, 80); row(4795, 830, 1, 0); row(5140, 960, 4, 70)
row(1800, 1360, 2, 60); row(1480, 1560, 4, 80); row(2130, 1400, 2, 90); row(360, 1560, 2, 60); row(1160, 1420, 1, 0); row(1240, 1290, 1, 0); row(1160, 1140, 1, 0)
row(480, 960, 4, 70); row(1420, 960, 3, 80); row(840, 1100, 2, 0, 90)
row(545, 2030, 1, 0); row(635, 1900, 1, 0); row(1180, 2080, 6, 90); row(2380, 2180, 1, 0); row(2520, 2110, 2, 60); row(2760, 2030, 1, 0); row(2840, 1900, 1, 0); row(3200, 2160, 4, 90)
row(2760, 820, 2, 80); row(2450, 680, 2, 80); row(1880, 600, 4, 80); row(1840, 450, 2, 70); row(2270, 320, 1, 0); row(2600, 450, 4, 80); row(2890, 310, 2, 60); row(2610, 170, 2, 80); row(2120, 90, 5, 90)
row(5900, 1240 + 320, 1, 0); row(6605, 1200, 3, 0, -90); row(5940, 1740, 3, 0, 130)
row(4220, 2160, 4, 80); row(5160, 2160, 4, 90); row(4380, 2010, 1, 0); row(4360, 2570, 5, 90); row(5330, 2600, 2, 310); row(6205, 2560, 3, 0, -90); row(6700, 2160, 4, 70)
row(7400, 1390, 3, 80); row(8940, 1390, 3, 80); row(7700, 1560, 4, 90)
row(9720, 1420, 2, 60); row(9430, 1280, 2, 60); row(9720, 1150, 2, 60); row(9745, 1050, 3, 0, -80); row(9720, 660, 2, 60); row(9430, 520, 2, 60); row(9730, 390, 2, 60); row(8450, 360, 4, -90)
SA.carve(L)
return L
