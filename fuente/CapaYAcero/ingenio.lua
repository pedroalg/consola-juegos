-- Capítulo 14: El Ingenio (guion y dibujo propio en cap11.lua). Desde la 2.83 es un nivel por salas (salas.lua, casa.lua): un corte
-- de la casa de la moneda, del río al tejado. La versión de pasillo quedó en la 2.81.
--   fuera:          la orilla del canal y sus ruedas (suelo 1600) · el tejado (1300) · al final, la otra orilla (3000)
--   lo alto (1200): el desván de los fuelles
--   planta alta (1900):  sala de laminado · fundición · cámara de los recibos
--   planta baja (2500):  taller de cuños · pozo de la rueda · almacén de la plata
--   el agua (3000):      fondo del pozo · túnel de la compuerta
-- La cámara tiene tres cerrojos movidos por el agua (rejas I, II y III): la palanca del taller, la del fondo del túnel y la del
-- desván, en cualquier orden. El agua sube a Montiel en la rueda grande; cortada en el túnel, la rueda se para.
-- La huida (solo con los recibos en la mano): la torre, la galería de los sacos hacia la izquierda y el desagüe hacia la derecha.
local SA = require 'salas'
local L = {}
L.theme = 'ingenio'
L.story = 'cap11'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 12: La cuenta de don Fadrique'
L.bossName = 'NUÑO SALCEDO'
L.width = 11800
L.height = 3500
L.top = 300
L.killY = 3900
L.camMinX = 0
L.camMinY = 420
L.camMaxY = 2560
L.camFeet = 480
L.waveDrop = 150
L.indoor = {{-400, 12200}}

-- {nombre, x0, y0, x1, y1, fondo}
L.rooms = {
  {'La orilla del canal', 0, 300, 2800, 1600, 'fuera'},
  {'', 1060, 1600, 1106, 1700, 'fuera'}, {'', 1106, 1600, 1560, 1800, 'fuera'},
  {'', 1900, 1600, 1946, 1700, 'fuera'}, {'', 1946, 1600, 2800, 1800, 'fuera'},
  {'El tejado', 2800, 300, 5200, 1300, 'fuera'},
  {'', 3100, 1300, 3260, 1440},                                -- la claraboya
  {'La sala de laminado', 2900, 1440, 5200, 1900, 'laminado'},
  {'', 4960, 1900, 5120, 2060},
  {'El descansillo', 4900, 2060, 5200, 2500, 'pozo'},
  {'El pozo de la rueda', 4060, 2060, 4900, 3000, 'pozo'},
  {'', 4170, 3000, 4850, 3080, 'pozo'},
  {'El taller de cuños', 2900, 2160, 4060, 2500, 'taller'},
  {'El túnel de la compuerta', 4900, 2680, 7000, 3000, 'tunel'},
  {'', 5100, 3000, 6500, 3080, 'tunel'},
  {'', 6760, 2500, 6920, 2680},
  {'El almacén de la plata', 5380, 2180, 7000, 2500, 'almacen'},
  {'', 5200, 2380, 5380, 2500},                                -- el atajo
  {'', 5400, 1900, 5560, 2180},                                -- la trampilla de la fundición
  {'', 5200, 1780, 5360, 1900},
  {'La fundición', 5360, 1300, 7900, 1900, 'fundicion'},
  {'', 5920, 1900, 7260, 2100, 'foso'},
  {'', 7460, 1200, 7620, 1300},
  {'', 5200, 1080, 5360, 1200},
  {'El desván de los fuelles', 5360, 880, 7900, 1200, 'desvan'},
  {'', 7900, 1780, 8060, 1900},                                -- los tres cerrojos
  {'La cámara de los recibos', 8060, 1480, 9700, 1900, 'recibos'},
  -- la huida
  {'', 9700, 1780, 9820, 1900},
  {'La torre', 9820, 1560, 10040, 2500, 'torre'},
  {'La galería de los sacos', 7900, 2160, 9820, 2500, 'sacos'},
  {'', 8660, 2500, 9380, 2620, 'foso2'},
  {'', 7900, 2500, 8080, 2700},
  {'El desagüe', 7900, 2700, 10400, 3000, 'desague'},
  {'La otra orilla', 10400, 300, 11800, 3000, 'fuera'},
}
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x, feet - 120, 40, 120, 'gate'; return t end
local function led(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=16, kind='ledge', norail=true, oneway=true, name=name} end
local function ladle(x, y, w, name, m) return {x=x, y=y, w=w, h=16, kind='none', oneway=true, name=name, ladle=true, move=m} end
local function cr(x, y, name) return {x=x, y=y, w=130, h=18, kind='none', crumble=true, oneway=true, name=name} end
L.extra = {
  gate(7905, 1900, {lever='ing1', name='g_I'}), gate(7960, 1900, {lever='ing2', name='g_II'}), gate(8015, 1900, {lever='ing3', name='g_III'}),
  gate(5270, 2500, {lever='atajo', name='g_atajo'}),
  gate(9740, 1900, {lever='c11_recibos', name='g_li'}),
  -- la claraboya y el hueco del pozo (medias repisas, alternas)
  led(3100, 3190, 1780), led(3170, 3260, 1660), led(3100, 3190, 1540),
  led(4960, 5050, 2390), led(5030, 5120, 2280), led(4960, 5050, 2170),
  -- del túnel al almacén y del almacén a la fundición
  led(6760, 6850, 2890), led(6830, 6920, 2780),
  led(5400, 5490, 2390), led(5470, 5560, 2285), led(5400, 5490, 2150), led(5470, 5560, 2025),
  {x=5400, y=1900, w=160, h=14, kind='plank', oneway=true, name='trampa'},
  -- laminado: el altillo del ballestero
  led(4560, 4760, 1610, 'n1b'), led(4780, 4940, 1750, 'n1a'),
  -- el pozo: el travesaño del nombre escondido
  led(4390, 4570, 2190, 'viga'),
  -- el almacén: las pilas de cajones
  led(5900, 6140, 2370, 'pila1'), led(6260, 6420, 2360, 'pila2'),
  -- la fundición: pasarelas colgadas sobre el metal y repisas hasta el desván
  ladle(5990, 1900, 130, 'm1', {dx=230, dy=0, T=4.6}), {x=6420, y=1900, w=130, h=200, kind='none', pilar=true, name='pi'},
  ladle(6620, 1900, 130, 'm2', {dx=230, dy=0, T=4.2}), ladle(7050, 1820, 110, 'm3', {dx=0, dy=130, T=3.6}),
  led(7460, 7550, 1770), led(7530, 7620, 1650), led(7460, 7550, 1530), led(7530, 7620, 1400),
  -- la galería de los sacos
  cr(9170, 2500, 'k1'), cr(8955, 2460, 'k2'), cr(8740, 2500, 'k3'),
  -- el tejado: chimeneas
  {x=3760, y=1230, w=80, h=70, kind='none', chim=true}, {x=4520, y=1230, w=80, h=70, kind='none', chim=true},
  -- la torre
  led(9820, 9930, 2120), led(9930, 10040, 2290),
}
-- ruedas de palas. Giran en el sentido de las agujas: por la izquierda suben y por la derecha bajan
L.wheels = {
  {cx=1310, cy=1600, R=150, T=8.5, n=5, from={1060, 1600}, to={1560, 1600}},
  {cx=2160, cy=1580, R=170, T=9.5, n=6, on='s1', from={1900, 1600}, to=3},
  {cx=2570, cy=1410, R=170, T=9.5, n=6, on='s1', ph=0.08, to={2800, 1300}},
  {cx=4480, cy=2660, R=300, T=15, n=8, on='s1', off='s2', from={4170, 3000}, big=true},
}
for i, w in ipairs(L.wheels) do
  w.p = {}
  for k = 0, w.n-1 do
    local s = {x=w.cx, y=w.cy, w=w.big and 120 or 104, h=14, kind='none', pala=true, oneway=true, wheel=i, name='w'..i..k, move={R=w.R, cx=w.cx, cy=w.cy, T=w.T, ph=k/w.n + (w.ph or 0), on=w.on, off=w.off}}
    w.p[#w.p+1] = s; L.extra[#L.extra+1] = s
  end
end
L.back = {}
-- s1 abre el agua de las ruedas; s2 la corta unos segundos (cap11.lua). ing1, ing2 e ing3: los cerrojos de la cámara
L.levers = {{id='s1', x=1730, y=1550, candle=true}, {id='s2', x=5010, y=2950, candle=true},
  {id='ing1', x=3010, y=2450}, {id='ing2', x=6610, y=2950}, {id='ing3', x=7790, y=1150}, {id='atajo', x=5640, y=2450}}
L.flows = {
  {x0=1110, x1=1560, y0=1680, y1=1800, v=-330},
  {x0=1950, x1=2800, y0=1680, y1=1800, v=-330},
  {x0=5100, x1=6495, y0=2920, y1=3080, v=-760, strong=true, id='s2'},
  {x0=4174, x1=4850, y0=3010, y1=3080, v=-330},
}
L.traps = {
  {kind='hammer', x=3520, y=1560, w=110, drop=340, T=2.6}, {kind='hammer', x=3800, y=1560, w=110, drop=340, T=2.4, ph=0.5},
  {kind='hammer', x=4080, y=1560, w=110, drop=340, T=2.2, ph=0.2}, {kind='hammer', x=4360, y=1560, w=110, drop=340, T=2, ph=0.65},
}
-- brasas del desván (jaw: las pinta cap11.lua) y la viga de la que se cuelga para pasarlas
L.hazards = {{x=6020, y=1180, w=640, h=20, jaw=true}}
L.cornisas = {{5990, 6690, 1010, piece='jbeam'}}
L.props = {
  {kind='pine', x=300, y=1600, back=true, h=230},
  {kind='torch', x=5200, y=2800}, {kind='torch', x=5900, y=2820}, {kind='torch', x=6560, y=2800},
  {kind='torch', x=8300, y=2820}, {kind='torch', x=9000, y=2820}, {kind='torch', x=9800, y=2820},
  {kind='brazier', x=7820, y=1900}, {kind='candelabra', x=8200, y=1900}, {kind='candelabra', x=8860, y=1900}, {kind='candelabra', x=9330, y=1900},
  {kind='pine', x=10700, y=3000, back=true, h=250}, {kind='pine', x=11550, y=3000, back=true, h=220},
}
L.start = {x=180, y=1600}
L.checkpoints = {{x=180, y=1600, ride='-'}}
L.cps = {{180, 1600}, {1620, 1600}, {2950, 1300}, {3330, 1900}, {4880, 1900}, {5160, 2500}, {3960, 2500}, {4930, 3000}, {6680, 3000}, {6560, 2500}, {5700, 1900}, {7310, 1900}, {5480, 1200}, {7360, 1200},
  {8130, 1900}, {9870, 2500}, {8180, 2500}, {8130, 3000}, {10300, 3000}}
-- watch: hacen la ronda (minX, maxX) o su faena (work) y solo ven por delante; room: lo que defienden si te ven
L.enemies = {
  {x=820, y=1600, kind='guard', watch=true, minX=620, maxX=1010, room={420, 1040}},
  {x=3500, y=1300, kind='guard', watch=true, minX=3330, maxX=3740, face=1, room={3270, 3750}},
  {x=4800, y=1300, kind='halberd', watch=true, minX=4620, maxX=5100, room={4600, 5180}},
  {x=4560, y=1900, kind='guard', watch=true, work='charla', face=1, room={4440, 4940}}, {x=4660, y=1900, kind='guard', watch=true, work='charla', face=-1, room={4440, 4940}},
  {x=4660, y=1610, kind='archer'},
  {x=5100, y=2500, kind='guard', watch=true, face=-1, minX=4930, maxX=5180, room={4920, 5190}},
  {x=3330, y=2500, kind='guard', watch=true, work='torno', face=-1, room={2960, 4030}}, {x=3530, y=2500, kind='guard', watch=true, work='mazo', face=-1, room={2960, 4030}},
  {x=3800, y=2500, kind='halberd', watch=true, minX=3700, maxX=4020, face=1, room={2960, 4030}},
  {x=5900, y=3080, kind='guard', watch=true, minX=5650, maxX=6250, room={5300, 6460}},
  {x=6150, y=2500, kind='guard', watch=true, minX=5960, maxX=6500, room={5620, 6740}}, {x=5760, y=2500, kind='halberd', watch=true, minX=5660, maxX=5940, face=1, room={5620, 6740}}, {x=6020, y=2370, kind='archer'},
  {x=5800, y=1900, kind='halberd', watch=true, work='carga', face=-1, room={5580, 5900}},
  {x=7420, y=1900, kind='guard', watch=true, minX=7440, maxX=7640, room={7280, 7880}}, {x=7700, y=1900, kind='halberd', watch=true, work='carga', face=1, room={7280, 7880}},
  {x=5700, y=1200, kind='guard', watch=true, work='torno', face=1, room={5400, 5980}}, {x=7100, y=1200, kind='guard', watch=true, minX=7020, maxX=7420, room={6720, 7440}},
  {x=9050, y=1900, kind='elite', sub='nuno', skin='nuno', hp=14, gmax=6, sc=1.04, nokill=true, minX=8250, maxX=9560},
}
L.door = {x=11750, y=9000}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(400, 1560, 4, 70); row(1240, 1400, 3, 70); row(2090, 1360, 3, 70); row(2500, 1190, 3, 70)
row(3400, 1260, 4, 80); row(4160, 1260, 4, 80); row(3215, 1620, 1, 0); row(3145, 1740, 1, 0)
row(3630, 1860, 2, 60); row(3910, 1860, 2, 60); row(4190, 1860, 2, 60); row(4600, 1570, 3, 60); row(4820, 1710, 2, 60)
row(5000, 2350, 1, 0); row(5075, 2240, 1, 0); row(3100, 2460, 4, 70); row(3640, 2460, 3, 70); row(4430, 2150, 1, 0)
row(5250, 3040, 4, 70); row(6250, 3040, 3, 70); row(6805, 2850, 1, 0); row(6875, 2740, 1, 0); row(6300, 2320, 2, 70); row(5950, 2330, 3, 70); row(6480, 2460, 3, 70)
row(6060, 1820, 4, 70); row(6680, 1820, 4, 70); row(7300, 1860, 3, 60); row(7505, 1730, 1, 0); row(7575, 1610, 1, 0); row(7505, 1490, 1, 0)
row(5500, 1160, 3, 60); row(6060, 1080, 6, 110); row(7180, 1160, 3, 70)
row(8500, 1860, 5, 70); row(9930, 2050, 3, 0, 150); row(9620, 2460, 2, -70); row(9235, 2420, 1, 0); row(9020, 2380, 1, 0); row(8805, 2420, 1, 0); row(8440, 2460, 3, -60)
row(8300, 2960, 4, 70); row(8800, 2960, 3, 70); row(9300, 2960, 3, 70); row(9900, 2960, 4, 70); row(10600, 2960, 4, 60)
L.hints = {}
SA.carve(L)
return L
