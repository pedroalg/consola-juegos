-- Capítulo 7: Santa Brígida (guion y dibujo propio en capbrigida.lua). BORRADOR EN GRIS de la 2.71: solo piezas ya pintadas.
-- Es un recuerdo de noviembre de 1625, que Montiel le cuenta a la Urraca de camino a Sevilla.
-- Recorrido: la hoguera del camino (0..1400) -> primer día, el fuerte (1900..5200) -> de noche, a por la pólvora: sogas, tronco,
-- chimenea, campamento y maroma (5200..13000) -> segundo día, el paso (13500..17000) -> la peña de la señal: hielo, cornisa, otra
-- chimenea y ramas (17000..22400) -> tercer día, sin pólvora (23000..26200). Entre partes se salta con un fundido en blanco.
local B = require 'borrador'
local L = {}
L.theme = 'brigida'
L.story = 'capbrigida'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 8: El Arenal'
L.width = 26400
L.killY = 1150
L.camMaxY = 160
L.camMinY = -900
L.waveDrop = 420
L.indoor = {{-400, 1500}}
local gate, wave = B.gate, B.wave
local function rock(x0, x1, y, name, o) return B.solid('rock', x0, y, x1 - x0, name, o) end
local function hang(x, y0, y1, name) return {x=x, y=y0, w=80, h=y1-y0, kind='rock', name=name} end
local function box(x, y) return {x=x, y=y-54, w=70, h=56, kind='rock', suelo=true} end
local function arch(x, y1) return {x=x, y=-640, w=160, h=y1+640, kind='arch'} end

L.solids = {
  {x=-300, y=-900, w=300, h=2600, kind='none'},
  {x=0, y=560, w=1500, h=1500, kind='none', name='hoguera'},
  {x=1500, y=-900, w=60, h=2600, kind='none'},
  -- 1. primer día: el fuerte
  {x=1520, y=-500, w=380, h=2200, kind='rock'},
  rock(1900, 5700, 560, 'fuerte'), box(3050, 560), box(4000, 560),
  arch(5130, 440), gate(5180, 560, {lever='sb_d1', name='g_d1'}),
  -- 2. de noche: a por la pólvora
  rock(6900, 7500, 560, 's2'),
  {x=7500, y=560, w=600, h=16, kind='none', beam=true, name='tronco'},
  rock(8100, 8880, 560, 's3'), hang(8600, 40, 440, 'aguja1'),
  rock(8880, 10540, -40, 'camp'),
  arch(9720, -160), gate(9770, -40, {zone='cp', name='g_cp', wave=wave(-40, 'guard', 9350, 'halberd', 9500, 'guard', 9680), wave2=wave(-40, 'guard', 9340, 'halberd', 9450, 'guard', 9600, 'archer', 9690)}),
  rock(11700, 13100, 560, 's4'),
  arch(12700, 440), gate(12750, 560, {zone='vu', name='g_vu', wave=wave(560, 'guard', 12320, 'guard', 12500, 'halberd', 12680), wave2=wave(560, 'halberd', 12320, 'guard', 12450, 'guard', 12650)}),
  -- 3. segundo día: el paso
  {x=13440, y=-500, w=60, h=2200, kind='rock'},
  rock(13500, 17500, 560, 'paso'), box(14900, 560), box(15900, 560),
  arch(16930, 440), gate(16980, 560, {lever='sb_d2', name='g_d2'}),
  -- 4. la peña de la señal
  rock(17650, 17990, 470, 'p1', {ice=true}), rock(18140, 18440, 380, 'p2'),
  rock(19100, 19880, 380, 'p3'), hang(19600, -140, 260, 'aguja2'),
  rock(19880, 20600, -220, 'p4'),
  rock(21460, 22500, -220, 'cima'),
  {x=22500, y=-1000, w=60, h=2600, kind='rock'},
  -- 5. tercer día
  {x=22940, y=-500, w=60, h=2200, kind='rock'},
  rock(23000, 26400, 560, 'final'), box(24300, 560),
  {x=26400, y=-500, w=200, h=2200, kind='rock'},
}
L.wind = {period=6.5, dur=2.2, speed=170, dir=-1, zones={{17500, 18440}, {20600, 21460}}}
L.bars = {{x=5910, y=345}, {x=6250, y=335}, {x=6590, y=345}, {x=20810, y=-430}, {x=21150, y=-430}}
L.maromas = {{a={5680, 90}, b={6930, 90}, bars={1, 2, 3}}, {a={20570, -690}, b={21490, -690}, bars={4, 5}}}
L.cornisas = {{18480, 19060, 180, stone=true}}
L.tiros = {{10552, -118, 11800, 430, b0=-40, b1=560}}
L.back = {
  {kind='crag', x=5560, top=70, w=240, h=700, seed=5}, {kind='crag', x=6830, top=70, w=230, h=700, seed=9},
  {kind='crag', x=18420, top=20, w=700, h=1300, seed=14},
  {kind='crag', x=20470, top=-710, w=230, h=800, seed=17}, {kind='crag', x=21400, top=-710, w=230, h=800, seed=19},
}
L.props = {
  {kind='pine', x=2050, y=560, back=true, h=260}, {kind='brazier', x=2350, y=560}, {kind='pine', x=3300, y=560, back=true, h=230}, {kind='brazier', x=3780, y=560}, {kind='pine', x=4800, y=560, back=true, h=280},
  {kind='cross', x=5500, y=560}, {kind='pine', x=7120, y=560, back=true, h=240}, {kind='pine', x=8300, y=560, back=true, h=260}, {kind='pine', x=9000, y=-40, back=true, h=220}, {kind='brazier', x=9560, y=-40},
  {kind='pine', x=10420, y=-40, back=true, h=240}, {kind='pine', x=12050, y=560, back=true, h=280}, {kind='pine', x=13000, y=560, back=true, h=230},
  {kind='pine', x=13700, y=560, back=true, h=260}, {kind='brazier', x=15250, y=560}, {kind='pine', x=16500, y=560, back=true, h=240}, {kind='pine', x=17250, y=560, back=true, h=260},
  {kind='cross', x=18290, y=380}, {kind='pine', x=19200, y=380, back=true, h=220}, {kind='pine', x=20200, y=-220, back=true, h=240},
  {kind='pine', x=23200, y=560, back=true, h=230}, {kind='cross', x=25900, y=560}, {kind='pine', x=26100, y=560, back=true, h=270},
}
-- puestos de tiro: un tajo y los hombres sueltan la salva hacia dir (capbrigida.lua). Y la hoguera de la peña
L.levers = {
  {id='sb_a', x=2900, y=520, gy=560, candle=true, post=1, day=1, dir=1}, {id='sb_b', x=3900, y=520, gy=560, candle=true, post=1, day=1, dir=1},
  {id='sb_c', x=15200, y=520, gy=560, candle=true, post=1, day=2, dir=1}, {id='sb_e', x=15560, y=520, gy=560, candle=true, post=1, day=2, dir=-1},
  {id='sb_g', x=24600, y=520, gy=560, candle=true, post=1, day=3, dir=1},
  {id='sb_fuego', x=22050, y=-260, gy=-220, candle=true, fire=true},
}
L.traps, L.hazards = {}, {}
L.start = {x=240, y=560}
L.checkpoints = {
  {x=240, y=560}, {x=2300, y=560, near=60}, {x=5380, y=560, near=60}, {x=7000, y=560, near=60}, {x=8960, y=-40, near=60}, {x=10000, y=-40, near=60},
  {x=11900, y=560, near=60}, {x=13900, y=560, near=60}, {x=17120, y=560, near=60}, {x=19170, y=380, near=60}, {x=19960, y=-220, near=60}, {x=21560, y=-220, near=60}, {x=23500, y=560, near=60},
}
L.enemies = {
  {x=7300, y=560, kind='guard'}, {x=7420, y=560, kind='archer'}, {x=8420, y=560, kind='guard'},
  {x=9250, y=-40, kind='guard', zone='cp'}, {x=9550, y=-40, kind='guard', zone='cp'}, {x=9680, y=-40, kind='halberd', zone='cp'},
  {x=10380, y=-40, kind='halberd'},
  {x=12350, y=560, kind='guard', zone='vu'}, {x=12600, y=560, kind='guard', zone='vu'},
  {x=17880, y=470, kind='guard'}, {x=19300, y=380, kind='guard'}, {x=19520, y=380, kind='halberd'},
  {x=20250, y=-220, kind='guard'}, {x=20500, y=-220, kind='archer'},
}
L.coins = {}
local row = B.rows(L.coins)
row(2450, 520, 4, 70); row(4400, 520, 5, 70); row(5300, 520, 4, 70); row(5890, 470, 3, 340); row(7000, 520, 3, 70); row(7580, 520, 6, 90); row(8180, 520, 3, 70); row(8780, 440, 5, 0, -90); row(8980, -80, 3, 70); row(9950, -80, 5, 70)
row(10750, 40, 8, 120, 52); row(12000, 520, 4, 70); row(14000, 520, 5, 70); row(16200, 520, 5, 70); row(17180, 520, 4, 70); row(17720, 430, 3, 70); row(18200, 340, 3, 70); row(18560, 290, 5, 100); row(19740, 280, 5, 0, -90); row(19960, -260, 4, 70)
row(20790, -310, 2, 340); row(21560, -260, 5, 70); row(23600, 520, 5, 70); row(25300, 520, 5, 70)
L.hints = {
  {x=5640, y=430, txt='De soga en soga hasta el otro lado del barranco'},
  {x=8480, y=430, txt='Trepa entre las dos paredes de roca'},
  {x=10470, y=-150, txt='Corre hasta el borde y baja por la maroma'},
  {x=18380, y=250, txt='Salta a la cornisa y cruza colgado'},
}
L.door = {x=26350, y=3000}
return L
