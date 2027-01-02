-- Capítulo 7: Santa Brígida (guion y dibujo propio en capbrigida.lua). Desde la 2.82 es un nivel por salas (salas.lua):
-- el paso es el centro y de él se sale, de noche, a por la pólvora (al este) y, el segundo día, a encender la señal (al oeste).
-- Es un recuerdo de noviembre de 1625, que Montiel le cuenta a la Urraca de camino a Sevilla.
--   hoguera del camino (300..1700), aparte: se entra y se sale del recuerdo con un fundido en blanco
--   oeste: la senda helada (1300) -> el despeñadero (repisas, cornisa, viento) o la ermita (trepar entre muros, pelea) -> la peña
--   centro: el paso (1300), donde se aguantan los tres días
--   este: el barranco (sogas arriba, arroyo helado abajo) -> el campamento y su atalaya, o la cueva del hielo -> la trasera
--         -> el polvorín (su cerrojo se abre desde la atalaya) -> vuelta por la maroma de la atalaya o por donde se vino
-- La versión de pasillo quedó en la 2.81.
local SA = require 'salas'
local B = require 'borrador'
local L = {}
L.theme = 'brigida'
L.story = 'capbrigida'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 8: El Arenal'
L.width = 12100
L.height = 2320
L.top = -700
L.killY = 3000
L.camMinX = 0
L.camMinY = -700
L.camMaxY = 1600
L.camFeet = 500
L.waveDrop = 420
L.indoor = {{-400, 1800}}

-- {nombre, x0, y0, x1, y1, fondo}
L.rooms = {
  {'La hoguera del camino', 300, 700, 1700, 1300, 'hoguera'},
  -- oeste: la peña de la señal
  {'El despeñadero', 1900, -500, 2700, 1300, 'risco'},
  {'La senda helada', 2700, 960, 4100, 1320, 'senda'},
  {'', 2900, 800, 3100, 960},                           -- la cripta hundida: de la senda a la ermita
  {'La ermita de Santa Brígida', 2800, 200, 4000, 800, 'ermita'},
  {'', 3810, 100, 4000, 200},                           -- el campanario roto: se trepa entre el muro y el pilar hasta la peña
  {'La peña de la señal', 2700, -500, 4000, 100, 'cima'},
  {'', 4100, 1180, 4200, 1300},                         -- reja del segundo día
  -- centro
  {'El paso de Santa Brígida', 4200, 300, 7400, 1300, 'paso'},
  {'', 7400, 1180, 7500, 1300},                         -- reja del primer día
  {'', 7400, 640, 7500, 760},                           -- portillo alto: por aquí se vuelve de la maroma
  -- este: a por la pólvora
  {'El barranco', 7500, -100, 8900, 1300, 'barranco'},
  {'El arroyo helado', 7700, 1300, 8900, 2120, 'barranco'},
  {'El campamento', 8900, -100, 10400, 1300, 'campamento'},
  {'La cueva del hielo', 8900, 1840, 11090, 2120, 'cueva'},
  {'', 10900, 1300, 11090, 1840},                       -- se trepa entre los dos muros hasta la trasera
  {'', 10400, 1180, 10500, 1300},
  {'La trasera', 10500, 1000, 11300, 1300, 'trasera'},
  {'', 11300, 1180, 11400, 1300},                       -- cerrojo del polvorín
  {'El polvorín', 11400, 1000, 11800, 1300, 'polvorin'},
}
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x, feet - 120, 40, 120, 'gate'; return t end
local function shelf(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=26, kind='none', oneway=true, shelf=true, name=name} end
local function plank(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=16, kind='plank', oneway=true, name=name} end
local function slab(x0, x1, y, ice) return {x=x0, y=y, w=x1 - x0, h=20, kind='none', slab=true, ice=ice or nil} end
L.extra = {
  gate(4130, 1300, {lever='sb_d2', name='g_d2'}), gate(7430, 1300, {lever='sb_d1', name='g_d1'}),
  gate(11330, 1300, {lever='polv', name='g_polv'}),
  -- la senda helada: el suelo (hielo en medio) y la peña desde la que se alcanza la grieta de la ermita
  slab(2700, 3200, 1300), slab(3200, 3800, 1300, true), slab(3800, 4100, 1300),
  -- repisas bajo la cripta (medias y alternas: se puede volver a bajar) y el pilar del campanario
  shelf(2900, 3000, 1180), shelf(3000, 3100, 1060),
  {x=3750, y=200, w=60, h=480, kind='rock', name='pilar'},
  -- el despeñadero: repisas, la cornisa de la que se cuelga y más repisas hasta la peña
  shelf(2450, 2650, 1150), shelf(2150, 2350, 1010), shelf(1920, 2100, 870, 'r_a'), shelf(2560, 2700, 870, 'r_b'),
  shelf(2600, 2700, 715), shelf(2330, 2500, 565), shelf(2080, 2250, 415), shelf(2330, 2500, 265),
  -- el barranco: el portillo alto, y repisas para volver a subir desde el arroyo
  plank(7500, 7660, 760, 'portillo'),
  shelf(7700, 7840, 1970), shelf(7860, 8000, 1830), shelf(7700, 7840, 1690), shelf(7860, 8000, 1550), shelf(7700, 7840, 1415),
  -- el arroyo y la cueva: hielo, con dos tramos de roca y el pie de la grieta
  slab(7700, 8200, 2100), slab(8200, 9300, 2100, true), slab(9300, 9460, 2100), slab(9460, 10050, 2100, true), slab(10050, 10200, 2100),
  slab(10200, 10700, 2100, true), slab(10700, 11090, 2100),
  -- el campamento: la atalaya (andamio de tablas y plataforma)
  plank(9980, 10120, 1150), plank(9780, 9920, 1010), plank(9980, 10120, 870), plank(9780, 9920, 720), plank(9700, 10200, 560, 'atalaya'),
}
L.wind = {period=6.5, dur=2.2, speed=150, dir=-1, zones={{1900, 2700}}}
L.bars = {{x=7910, y=1085}, {x=8250, y=1075}, {x=8590, y=1085}}
L.maromas = {{a={7680, 830}, b={8930, 830}, bars={1, 2, 3}}}
L.cornisas = {{2120, 2560, 680, piece='snowbridge'}}
L.tiros = {{9688, 482, 7590, 630, b0=560, b1=760}}
L.back = {}
L.props = {
  {kind='pine', x=4350, y=1300, back=true, h=260}, {kind='brazier', x=4650, y=1300}, {kind='pine', x=5600, y=1300, back=true, h=230}, {kind='brazier', x=6080, y=1300}, {kind='pine', x=7100, y=1300, back=true, h=280},
  {kind='cross', x=7600, y=1300}, {kind='pine', x=9150, y=1300, back=true, h=240}, {kind='brazier', x=9560, y=1300}, {kind='pine', x=10330, y=1300, back=true, h=220},
  {kind='pine', x=3950, y=1300, back=true, h=240}, {kind='cross', x=2790, y=100}, {kind='pine', x=3820, y=100, back=true, h=200},
  {kind='pine', x=2250, y=1300, back=true, h=260}, {kind='brazier', x=10700, y=1300},
}
-- puestos de tiro (post): un tajo y los hombres sueltan la salva hacia dirs[día]. La palanca de la atalaya y la hoguera de la peña
L.levers = {
  {id='sb_a', x=5200, y=1260, gy=1300, candle=true, post=1, dirs={1, 1, 1}}, {id='sb_b', x=6200, y=1260, gy=1300, candle=true, post=1, dirs={1, -1, -1}},
  {id='sb_fuego', x=3100, y=60, gy=100, candle=true, fire=true},
  {id='polv', x=10100, y=510},
}
L.traps = {}
L.hazards = {{x=9300, y=2076, w=160, h=24}, {x=10050, y=2076, w=150, h=24}}
L.plates = {}
L.start = {x=540, y=1300}
L.door = {x=12000, y=4000}
L.checkpoints = {{x=540, y=1300, ride='-'}}                 -- solo el primero; capbrigida lo va moviendo (L.cps)
L.cps = {{540, 1300}, {4700, 1300}, {5800, 1300}, {7600, 1300}, {8100, 2100}, {9050, 1300}, {10600, 1300}, {11500, 1300}, {7580, 760},
  {3950, 1300}, {2630, 870}, {3300, 800}, {2900, 100}}
L.enemies = {
  -- el campamento: dos de ronda, uno junto al fuego y el ballestero de la atalaya
  {x=9300, y=1300, kind='guard', minX=9000, maxX=9650}, {x=9600, y=1300, kind='halberd', minX=9100, maxX=9700}, {x=10280, y=1300, kind='guard', minX=10150, maxX=10380},
  {x=9800, y=560, kind='archer'},
  -- la trasera y el polvorín
  {x=10700, y=1300, kind='halberd', minX=10540, maxX=10860}, {x=11600, y=1300, kind='guard', minX=11430, maxX=11760},
  -- la senda, la ermita y el que vigila el despeñadero desde la peña
  {x=3500, y=1300, kind='guard', minX=3250, maxX=3760},
  {x=3300, y=800, kind='guard', minX=3200, maxX=3660}, {x=3500, y=800, kind='halberd', minX=3200, maxX=3660},
  {x=2415, y=265, kind='archer'},
}
L.coins = {}
local row = B.rows(L.coins)
row(4500, 1260, 4, 70); row(6500, 1260, 5, 70); row(7560, 1260, 2, 70); row(7910, 1200, 3, 340); row(7770, 1930, 1, 0); row(7930, 1790, 1, 0); row(7770, 1650, 1, 0); row(7930, 1510, 1, 0)
row(8300, 2060, 6, 90); row(9380, 1990, 1, 0); row(9600, 2060, 4, 90); row(10125, 1990, 1, 0); row(10300, 2060, 4, 90); row(10995, 1780, 4, 0, -110)
row(9050, 1260, 3, 70); row(10050, 1110, 1, 0); row(9850, 970, 1, 0); row(10050, 830, 1, 0); row(9850, 680, 1, 0); row(9780, 520, 4, 90)
row(9200, 560, 6, -260, 24); row(10560, 1260, 3, 70); row(11450, 1260, 4, 70)
row(3860, 1260, 3, 70); row(3300, 1260, 5, 90); row(2950, 1140, 1, 0); row(3050, 1020, 1, 0); row(3200, 760, 4, 90); row(3905, 700, 5, 0, -120)
row(2550, 1110, 1, 0); row(2250, 970, 1, 0); row(2010, 830, 1, 0); row(2200, 780, 5, 80); row(2650, 675, 1, 0); row(2415, 525, 1, 0); row(2165, 375, 1, 0); row(2415, 225, 1, 0)
row(2900, 60, 3, 70); row(3250, 60, 3, 70)
L.hints = {}
SA.carve(L)
return L
