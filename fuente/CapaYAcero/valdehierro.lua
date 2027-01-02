-- Capítulo 16: La cuenta de don Fadrique (guion y dibujo propio en cap12.lua). Desde la 2.83 es un nivel por salas (salas.lua, casa.lua):
-- la plaza y, detrás, la casa del marqués cortada de la bodega al tejado. La versión de pasillo quedó en la 2.81.
--   la calle (1900):   la Plaza Mayor (corros de gente) · los soportales · [puerta de Vogel] · las cocinas a oscuras · el patio nevado · la cochera
--   abajo (2420):      la bodega a oscuras (llave del mayordomo)
--   planta noble (1350): el salón de los invitados · balcones del patio · [dos cerrojos] · la galería de los retratos
--   arriba (850):      la alcoba del ama (su llave) · la biblioteca (la pista del retrato)
--   el tejado (740) y el despacho (400), al otro lado del patio por los faroles colgados
-- Las dos llaves, en cualquier orden. En la galería, Bracamonte pelea al lado; después hay que dar con el retrato que abre el paso.
local SA = require 'salas'
local L = {}
L.theme = 'valdehierro'
L.story = 'cap12'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el epílogo: Cuarenta y tres'
L.bossName = 'DON FADRIQUE, MARQUÉS DE VALDEHIERRO'
L.width = 11300
L.height = 2740
L.top = -300
L.killY = 3300
L.camMinX = 0
L.camMinY = -290
L.camMaxY = 1990
L.camFeet = 470
L.waveDrop = 150
L.darkAmb = 0.36
L.dark = {{x0=-9000, x1=-8000}}                                 -- lo mueve cap12.lua según la planta
L.indoor = {{-9000, -8000}}

-- {nombre, x0, y0, x1, y1, fondo}
L.rooms = {
  {'La Plaza Mayor', 0, -300, 4320, 1900, 'fuera'},
  {'Los soportales', 4320, 1560, 5740, 1900, 'soportales'},
  {'Las cocinas', 5740, 1580, 7320, 1900, 'cocinas'},
  {'', 6600, 1900, 6760, 2100},
  {'La bodega', 5900, 2100, 7900, 2420, 'bodega'},
  {'', 7700, 1900, 7860, 2100},
  {'', 7320, 1780, 7400, 1900},
  {'El patio', 7400, 448, 8900, 1900, 'patio'},
  {'', 7400, -300, 8900, 448, 'fuera'},
  {'', 4320, -300, 5700, 1290, 'fuera'}, {'', 5700, -300, 7400, -70, 'fuera'},        -- el cielo sobre las casas
  {'', 8900, 1780, 9000, 1900},
  {'La cochera', 9000, 1580, 10300, 1900, 'cochera'},
  {'', 5900, 1350, 6060, 1580},
  {'El salón de los invitados', 5740, 960, 7320, 1350, 'salon'},
  {'', 7320, 1230, 7400, 1350},
  {'', 7080, 850, 7240, 960},
  {'La biblioteca', 6800, 520, 7320, 850, 'biblioteca'},
  {'', 7320, 730, 7400, 850},
  {'', 6700, 730, 6800, 850},
  {'La alcoba del ama', 5740, 520, 6700, 850, 'alcoba'},
  {'', 8900, 1230, 9000, 1350},
  {'La galería de los retratos', 9000, 930, 10900, 1350, 'retratos'},
  {'', 10900, 1230, 11000, 1350},
  {'La escalera del retrato', 11000, 560, 11200, 1350, 'torre'},
  {'El tejado', 8900, -300, 11000, 740, 'fuera'},
  {'', 9760, 740, 9980, 820, 'fuera'},
  {'', 11000, -300, 11300, 560, 'fuera'},
  {'El despacho', 5740, 30, 7320, 400, 'despacho'},
  {'', 7320, 280, 7400, 400},
}
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x, feet - 120, 40, 120, 'gate'; return t end
local function led(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=16, kind='ledge', norail=true, oneway=true, name=name} end
local function plk(x, y, w, name) return {x=x, y=y, w=w, h=16, kind='plank', oneway=true, name=name} end
local function farol(x, y, name, dx, T, ph) return {x=x, y=y, w=150, h=14, kind='none', farol=true, oneway=true, move={dx=dx, dy=0, T=T, ph=ph}, name=name} end
L.extra = {
  -- la plaza: por arriba, los tablados de los puestos
  plk(2260, 1750, 200, 'p1'), plk(2540, 1610, 200, 'p2'), plk(2830, 1750, 200, 'p3'),
  gate(5690, 1900, {lever='c12_puerta', name='g_pu'}),
  -- de las cocinas a la bodega, y de la bodega al patio (medias repisas, alternas)
  led(6600, 6690, 2315), led(6670, 6760, 2205), led(6600, 6690, 2060),
  led(7700, 7790, 2315), led(7770, 7860, 2205), led(7700, 7790, 2060), {x=7700, y=1900, w=160, h=14, kind='plank', oneway=true, name='trampa'},
  -- de las cocinas al salón y del salón a lo alto
  led(5900, 5990, 1790), led(5970, 6060, 1685), led(5900, 5990, 1540), led(5970, 6060, 1445),
  led(7080, 7170, 1225), led(7150, 7240, 1095), led(7080, 7170, 940),
  -- el patio: cornisas de la fachada hasta los balcones
  led(8440, 8550, 1790), led(8540, 8650, 1680), led(8440, 8550, 1570), led(8540, 8650, 1460),
  led(8660, 8900, 1350, 'balE'), led(7400, 7620, 1350, 'balO'), led(7400, 7500, 850, 'balB'),
  gate(8905, 1350, {lever='c12_llave1', name='g_I'}), gate(8955, 1350, {lever='c12_llave2', name='g_II'}),
  gate(10930, 1350, {lever='r_dama', name='g_paso'}),
  -- las cocinas y la cochera: lo alto de las alacenas
  led(6900, 7090, 1760, 'alac'), led(9440, 9600, 1780, 'heno'), led(9640, 9800, 1690, 'henil'),
  -- la escalera del retrato
  led(11000, 11110, 1235), led(11090, 11200, 1115), led(11000, 11110, 995), led(11090, 11200, 870),
  -- el tejado: chimeneas (se pasa por delante y se sube a ellas)
  {x=10300, y=660, w=90, h=16, kind='none', oneway=true, chim=true}, {x=9330, y=650, w=90, h=16, kind='none', oneway=true, chim=true},
  -- los faroles de la fiesta, colgados de lado a lado del patio
  farol(8620, 700, 'l1', -130, 5), farol(8180, 620, 'l2', -130, 4.6, 0.3), farol(7740, 530, 'l3', -110, 4.4, 0.6),
  led(7400, 7530, 400, 'alf'),
}
L.back = {}
-- los tres retratos de la galería que se pueden tocar (candle: los pinta cap12.lua)
L.levers = {{id='r_marq', x=9532, y=1290, candle=true}, {id='r_rota', x=9907, y=1290, candle=true}, {id='r_dama', x=10555, y=1290, candle=true}}
L.traps, L.hazards = {}, {}
L.props = {
  {kind='pine', x=140, y=1900, back=true, h=220}, {kind='pine', x=1300, y=1900, back=true, h=260}, {kind='pine', x=3420, y=1900, back=true, h=240},
  {kind='brazier', x=560, y=1900}, {kind='brazier', x=2150, y=1900}, {kind='brazier', x=3960, y=1900},
  {kind='candelabra', x=6280, y=1900}, {kind='candelabra', x=7180, y=1900},
  {kind='candelabra', x=7420, y=2420}, {kind='candelabra', x=6080, y=2420},
  {kind='candelabra', x=6180, y=1350}, {kind='candelabra', x=6960, y=1350},
  {kind='armor', x=9120, y=1350}, {kind='candelabra', x=9700, y=1350}, {kind='candelabra', x=10300, y=1350}, {kind='armor', x=10780, y=1350},
  {kind='torch', x=9180, y=1740}, {kind='torch', x=10120, y=1740},
}
L.start = {x=180, y=1900}
L.checkpoints = {{x=180, y=1900, ride='-'}}
L.cps = {{180, 1900}, {2100, 1900}, {4250, 1900}, {5100, 1900}, {5820, 1900}, {7340, 1900}, {6840, 2420}, {5980, 2420}, {7640, 2420}, {7560, 1900}, {8760, 1900}, {9080, 1900}, {6130, 1350}, {7270, 1350}, {7290, 850}, {5860, 850},
  {8760, 1350}, {9070, 1350}, {10480, 1350}, {10960, 1350}, {10880, 740}, {9020, 740}, {7360, 400}}
-- watch: hacen la ronda (minX, maxX) o su faena (work) y solo ven por delante; room: lo que defienden si te ven; lamp: con farol, a oscuras
L.enemies = {
  {x=1180, y=1900, kind='guard', watch=true, face=-1, minX=1000, maxX=1420, skin='corchete', zone='pz', room={600, 1900}},
  {x=1950, y=1900, kind='guard', watch=true, face=-1, minX=1750, maxX=2120, skin='corchete', zone='pz', room={1300, 2600}},
  {x=2950, y=1900, kind='halberd', watch=true, face=-1, minX=2700, maxX=3120, skin='corchete', zone='pz', room={2200, 3600}},
  {x=3850, y=1900, kind='guard', watch=true, face=1, minX=3660, maxX=4080, skin='corchete', zone='pz', room={3200, 4280}},
  {x=4640, y=1900, kind='guard', watch=true, work='charla', face=1, zone='so', room={4340, 5600}}, {x=4740, y=1900, kind='guard', watch=true, work='charla', face=-1, zone='so', room={4340, 5600}},
  {x=5200, y=1900, kind='halberd', watch=true, minX=5020, maxX=5420, face=1, zone='so', room={4340, 5600}},
  {x=6420, y=1900, kind='guard', watch=true, lamp=true, face=-1, minX=6150, maxX=6540, room={5760, 7300}}, {x=6960, y=1900, kind='halberd', watch=true, lamp=true, face=1, minX=6800, maxX=7260, room={5760, 7300}},
  {x=6300, y=2420, kind='guard', watch=true, lamp=true, minX=6140, maxX=6540, face=1, room={5920, 7860}}, {x=7200, y=2420, kind='guard', watch=true, lamp=true, minX=6960, maxX=7560, face=-1, room={5920, 7860}},
  {x=7960, y=1900, kind='guard', watch=true, lamp=true, minX=7560, maxX=8120, face=-1, room={7420, 8880}}, {x=8600, y=1900, kind='halberd', watch=true, minX=8330, maxX=8860, face=1, room={7420, 8880}},
  {x=9420, y=1900, kind='guard', watch=true, work='carga', face=1, room={9020, 10280}}, {x=9950, y=1900, kind='halberd', watch=true, minX=9760, maxX=10240, face=-1, room={9020, 10280}},
  {x=6600, y=1350, kind='guard', watch=true, minX=6300, maxX=6880, face=1, zone='sa', room={6070, 7060}}, {x=7000, y=1350, kind='halberd', watch=true, minX=6900, maxX=7070, face=-1, zone='sa', room={6070, 7300}},
  {x=6250, y=850, kind='guard', watch=true, minX=6020, maxX=6560, face=-1, room={5760, 6680}},
  {x=9900, y=1350, kind='guard', zone='ga'}, {x=10300, y=1350, kind='halberd', zone='ga'},
  {x=10620, y=740, kind='guard', watch=true, minX=10440, maxX=10820, face=1, zone='te', room={10410, 10980}}, {x=10080, y=740, kind='halberd', watch=true, minX=10000, maxX=10270, face=1, zone='te', room={9990, 10280}},
  {x=9560, y=740, kind='guard', watch=true, minX=9450, maxX=9730, face=1, zone='te', room={9430, 9750}}, {x=9375, y=650, kind='archer', zone='te'},
  {x=6300, y=400, kind='elite', sub='marques', skin='fadrique', hp=15, gmax=7, sc=1.05, nokill=true, minX=5860, maxX=7200},
}
L.door = {x=11250, y=9000}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(760, 1860, 5, 60); row(1560, 1860, 5, 60); row(2300, 1710, 3, 60); row(2580, 1570, 3, 60); row(2870, 1710, 3, 60); row(3200, 1860, 5, 60); row(4420, 1860, 3, 70); row(5080, 1860, 4, 70)
row(6080, 1860, 2, 60); row(6840, 1860, 3, 60); row(6940, 1720, 3, 55); row(6650, 2275, 1, 0); row(6715, 2165, 1, 0); row(6000, 2380, 2, 60); row(6900, 2380, 4, 70); row(7480, 2380, 3, 60)
row(7600, 1860, 3, 60); row(8240, 1860, 4, 60); row(8495, 1750, 1, 0); row(8595, 1640, 1, 0); row(8495, 1530, 1, 0); row(8595, 1420, 1, 0); row(8720, 1310, 3, 55); row(7430, 1310, 3, 60)
row(9240, 1860, 3, 60); row(9480, 1740, 2, 60); row(9690, 1650, 2, 50); row(10050, 1860, 3, 70)
row(6300, 1310, 4, 70); row(7125, 1185, 1, 0); row(7195, 1055, 1, 0); row(6860, 810, 3, 60); row(5850, 810, 5, 80)
row(9250, 1310, 3, 70); row(9860, 1310, 3, 70); row(10620, 1310, 2, 60); row(11145, 1075, 1, 0); row(11055, 955, 1, 0); row(11145, 830, 1, 0)
row(10480, 700, 5, 70); row(9800, 780, 3, 60); row(9500, 700, 3, 70); row(8960, 700, 4, 70); row(8650, 650, 2, 50); row(8210, 570, 2, 50); row(7770, 480, 2, 50); row(7030, 360, 3, -70)
L.hints = {}
SA.carve(L)
return L
