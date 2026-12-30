-- Capítulo 3: El Alcázar duerme (el guion está en cap3.lua). Desde la 2.79 es un nivel por salas (salas.lua), como El laberinto:
-- un corte del palacio con tres plantas que se recorre en cualquier dirección. La versión de pasillo quedó en la 2.78.
--   sótano (suelo 2400): minas del agua (inicio y salida) · cocinas · cuerpo de guardia · paso de ronda (la huida)
--   planta baja (1900):  galería de los retratos · zaguán · salas del consejero
--   planta noble (1300): obrador del pintor · pasillo de los tapices · (zaguán, balcones) · armería · archivo · rellano de Vogel
-- El archivo tiene tres cerrojos (rejas I, II y III): la palanca de las salas del consejero, posar para el pintor y la palanca
-- del cuerpo de guardia. Con la clave: alarma, Vogel, escalera de bajada y huida por el paso de ronda hasta las minas.
-- El ala oeste (x < 3080) duerme a oscuras, con centinelas de ronda y velas; el ala este está despierta.
local SA = require 'salas'
local L = {}
L.theme = 'alcazar'
L.story = 'cap3'
L.soltura = true
L.heavy = true
L.stealth = true
L.outro = 'Continuará en el capítulo 4: La tarasca'
L.bossName = 'EL SARGENTO VOGEL'
L.width = 9060
L.height = 2600
L.top = 600
L.killY = 3000
L.camMinX = 0
L.camMinY = 600
L.camMaxY = 1880
L.camFeet = 500
L.waveDrop = 150
L.indoor = {{-400, 9600}}
L.dark = {{x0=-300, x1=3080}}
L.darkAmb = 0.4
L.lights = {{x=900, y=1160, r=380}, {x=1380, y=1160, r=380}}        -- el obrador del pintor, siempre con luz

-- {nombre, x0, y0, x1, y1, fondo}
L.rooms = {
  {'Las minas del agua', 300, 2160, 760, 2400, 'minas'},
  {'Las cocinas', 760, 2040, 2900, 2400, 'cocinas'},
  {'', 2900, 2280, 3000, 2400},
  {'El cuerpo de guardia', 3000, 2100, 3700, 2400, 'guardia'},
  {'', 3700, 2280, 3800, 2400},
  {'El paso de ronda', 3800, 2100, 8760, 2400, 'ronda'},
  {'', 1600, 1900, 1760, 2040},                         -- de las cocinas a la galería
  {'La galería de los retratos', 560, 1480, 3000, 1900, 'galeria'},
  {'', 300, 1000, 560, 1900, 'subida'},                           -- la escalera del pintor
  {'El obrador del pintor', 560, 900, 1700, 1300, 'obrador'},
  {'El pasillo de los tapices', 1700, 1040, 3100, 1300, 'pasillo'},
  {'', 3000, 1780, 3100, 1900},
  {'El zaguán', 3100, 800, 4500, 1900, 'zaguan'},
  {'', 4500, 1780, 4600, 1900},
  {'Las salas del consejero', 4600, 1480, 7000, 1900, 'salas'},
  {'', 4500, 1180, 4600, 1300},
  {'La armería', 4600, 900, 6700, 1300, 'armeria'},
  {'', 6700, 1180, 7000, 1300},                         -- los tres cerrojos
  {'El archivo de la cifra', 7000, 960, 7700, 1300, 'archivo'},
  {'', 7700, 1180, 7760, 1300},
  {'El rellano de Vogel', 7760, 900, 8700, 1300, 'rellano'},
  {'', 8700, 1180, 8760, 1300},
  {'La escalera de bajada', 8760, 1000, 9000, 2400, 'escalera'},
}
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x, feet - 120, 40, 120, 'gate'; return t end
local function ledge(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=18, kind='ledge', oneway=true, name=name} end
local function lamp(x, y, name) return {x=x - 70, y=y, w=140, h=14, kind='chandelier', oneway=true, name=name} end
L.extra = {
  gate(6720, 1300, {lever='a', name='g_I'}), gate(6810, 1300, {lever='pintor_ok', name='g_II'}), gate(6900, 1300, {lever='c', name='g_III'}),
  gate(7710, 1300, {lever='arch_ok', name='g_arch'}),
  gate(8710, 1300, {lever='vogel_ok', name='g_vogel'}),
  gate(3730, 2400, {lever='atajo', name='g_atajo'}),                   -- del paso de ronda al cuerpo de guardia: solo se abre desde el paso
  -- de las cocinas a la galería
  -- (las repisas de un hueco nunca lo tapan entero ni quedan a la altura del techo: hay que poder bajar por él)
  ledge(1600, 1690, 2270), ledge(1670, 1760, 2140),
  -- la galería: repisas y, arriba, la cornisa (primer nombre)
  ledge(1000, 1420, 1720), ledge(1540, 1760, 1580, 'cornisa'), ledge(2560, 2900, 1720),
  -- la escalera del pintor
  ledge(300, 430, 1760), ledge(430, 560, 1620), ledge(300, 430, 1480), ledge(430, 560, 1340),
  -- el obrador: el andamio de los lienzos (segundo nombre)
  ledge(1260, 1430, 1120), ledge(1480, 1650, 990, 'andamio'),
  -- el zaguán: balcones de la planta noble, lámparas entre ellos y la escalinata del lado este
  ledge(3100, 3400, 1300, 'balconO'), ledge(4200, 4500, 1300, 'balconE'),
  lamp(3590, 1300, 'c1'), lamp(3800, 1300, 'c2'), lamp(4010, 1300, 'c3'),
  ledge(4240, 4480, 1750), ledge(4240, 4480, 1600), ledge(4240, 4480, 1450),
  -- las salas del consejero: balconada del ballestero y lámparas sobre las púas (tercer nombre)
  ledge(5300, 5700, 1720, 'tribuna'),
  lamp(6130, 1760, 'c4'), lamp(6400, 1760, 'c5'), lamp(6670, 1760, 'c6'),
  -- la armería
  ledge(5700, 6000, 1120, 'tribuna2'),
  -- el archivo: el estante (cuarto nombre)
  ledge(7120, 7280, 1170, 'estante'),
}
L.cornisas = {{1820, 2300, 1540, stone=true}}                         -- sobre la ronda de la galería
L.tapices = {{x=1150, y=970, w=110, h=330}, {x=8810, y=1330, w=130, h=960}}    -- el del obrador y el de la escalera de bajada

L.hazards = {{x=6000, y=1876, w=780, h=24}}
L.levers = {
  {x=6900, y=1850, id='a'}, {x=3600, y=2350, id='c'}, {x=3860, y=2350, id='atajo'},
  -- velas (candle): se apagan de un tajo; cap3.lua las dibuja y dice qué alumbran
  {x=1060, y=2350, id='v1', candle=true}, {x=2100, y=2350, id='v2', candle=true},
  {x=900, y=1850, id='v3', candle=true}, {x=1950, y=1850, id='v4', candle=true}, {x=2450, y=1850, id='v5', candle=true},
  {x=2400, y=1250, id='v6', candle=true},
}
L.traps = {
  {kind='pendulum', x=5000, y=1070, len=200, T=3.0},
  {kind='pendulum', x=5400, y=1070, len=200, T=3.0, ph=0.4},
  {kind='darts', x=4640, y=1858, dir=1, T=2.6},
  {kind='pendulum', x=7600, y=2170, len=200, T=2.8},
  {kind='pendulum', x=6900, y=2170, len=200, T=2.8, ph=0.5},
  {kind='pendulum', x=5200, y=2170, len=200, T=2.6, ph=0.2},
}
L.plates = {}
L.props = {
  {kind='candelabra', x=3260, y=1900}, {kind='armor', x=3480, y=1900}, {kind='armor', x=4120, y=1900}, {kind='banner', x=3800, y=1000, cloth='cloth1', w=80, h=230},
  {kind='banner', x=3450, y=1420, cloth='cloth3', w=70, h=190}, {kind='banner', x=4150, y=1420, cloth='cloth4', w=70, h=190},
  {kind='candelabra', x=4760, y=1900}, {kind='armor', x=5080, y=1900}, {kind='candelabra', x=5880, y=1900}, {kind='banner', x=4900, y=1540, cloth='cloth1', w=70, h=190},
  {kind='armor', x=4760, y=1300}, {kind='armor', x=5200, y=1300}, {kind='armor', x=5600, y=1300}, {kind='armor', x=6200, y=1300}, {kind='candelabra', x=6560, y=1300},
  {kind='candelabra', x=7860, y=1300}, {kind='armor', x=8250, y=1300}, {kind='candelabra', x=8600, y=1300}, {kind='banner', x=8100, y=960, cloth='cloth3', w=70, h=190},
  {kind='torch', x=4300, y=2250}, {kind='torch', x=5800, y=2250}, {kind='torch', x=7300, y=2250}, {kind='torch', x=8500, y=2250},
  {kind='torch', x=3130, y=2250}, {kind='armor', x=3420, y=2400},
  {kind='armor', x=2000, y=1300}, {kind='armor', x=2800, y=1300},
}
L.start = {x=560, y=2400}
L.door = {x=400, y=2400}
L.checkpoints = {{x=560, y=2400, ride='-'}}                           -- solo el primero; cap3 lo va moviendo (L.cps)
L.cps = {{560, 2400}, {1850, 1900}, {3300, 2400}, {660, 1300}, {3250, 1900}, {4700, 1900}, {4700, 1300}, {6640, 1300}, {7060, 1300}, {7820, 1300}, {8880, 2400}, {3900, 2400}}
L.enemies = {
  -- centinelas de ronda (watch): van y vienen entre minX y maxX con su farol
  {x=1500, y=2400, kind='guard', watch=true, lamp=true, face=-1, minX=1200, maxX=1560},
  {x=2400, y=2400, kind='guard', watch=true, lamp=true, face=-1, minX=1900, maxX=2750},
  {x=1200, y=1900, kind='halberd', watch=true, lamp=true, face=-1, minX=820, maxX=1500},
  {x=2100, y=1900, kind='guard', watch=true, lamp=true, face=1, minX=1850, maxX=2400},
  {x=2700, y=1900, kind='halberd', watch=true, lamp=true, face=-1, minX=2500, maxX=2940},
  {x=2600, y=1300, kind='guard', watch=true, lamp=true, face=-1, minX=1900, maxX=3000},
  -- el cuerpo de guardia: despiertos
  {x=3350, y=2400, kind='guard', minX=3060, maxX=3660}, {x=3520, y=2400, kind='halberd', minX=3060, maxX=3660},
  -- las salas del consejero
  {x=5000, y=1900, kind='guard', minX=4700, maxX=5900}, {x=5600, y=1900, kind='halberd', minX=4700, maxX=5900}, {x=5500, y=1720, kind='archer'},
  -- la armería
  {x=5900, y=1300, kind='halberd', minX=5560, maxX=6600}, {x=6300, y=1300, kind='guard', minX=5560, maxX=6600}, {x=5850, y=1120, kind='archer'},
  {x=8350, y=1300, kind='halberd', sub='vogel', hp=14, gmax=4, sc=1.3, label='VOGEL', skin='vogel', nokill=true, minX=7830, maxX=8640},
}
L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(900, 2360, 3, 70); row(1760, 2360, 3, 70); row(2500, 2360, 3, 70); row(1645, 2230, 1, 0); row(1715, 2100, 1, 0)
row(1040, 1680, 5, 80); row(1580, 1540, 3, 70); row(1860, 1595, 6, 76); row(2600, 1680, 4, 80); row(365, 1720, 1, 0); row(495, 1580, 1, 0); row(365, 1440, 1, 0); row(495, 1300, 1, 0)
row(760, 1260, 3, 70); row(1290, 1080, 2, 60); row(1510, 950, 2, 60); row(2000, 1260, 4, 80)
row(3590, 1240, 3, 210); row(4360, 1700, 3, 0, -150); row(3500, 1860, 4, 100)
row(5340, 1680, 5, 70); row(6130, 1700, 3, 270); row(4800, 1860, 3, 70)
row(4750, 1260, 3, 70); row(5740, 1080, 4, 70); row(7150, 1130, 2, 60); row(7900, 1260, 4, 70)
row(8875, 1500, 5, 0, 170); row(8000, 2360, 4, -90); row(6300, 2360, 4, -90); row(4600, 2360, 4, -90); row(3200, 2360, 3, 70)
L.hints = {}
SA.carve(L)
return L
