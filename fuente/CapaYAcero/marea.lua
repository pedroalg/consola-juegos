-- Capítulo 11: La marea (guion y dibujo propio en capmarea.lua). BORRADOR EN GRIS de la 2.71: solo piezas ya pintadas.
-- Las salinas de Cádiz. La marea (L.tide) sube y baja: con marea baja se cruza por el fango; con marea alta flotan las balsas.
-- Recorrido: la choza (0..2600) -> la compuerta (2600..3900) -> la balsa y el muro (4700..6300) -> la garrucha sobre el caño
-- (6900..7850) -> el galeón varado: entre los dos castillos, vergas y maroma (8500..12700) -> los islotes (13500..15200) ->
-- la playa de la torre: tres mareas (16000..18600) -> la torre almenara (18600..20000).
local B = require 'borrador'
local L = {}
L.theme = 'marea'
L.kit = 'to'
L.story = 'capmarea'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 12: La sierra'
L.width = 20000
L.killY = 1200
L.camMaxY = 90
L.camMinY = -900
L.waveDrop = 420
L.water = 700
L.tide = {T=18, low=700, high=500}
local gate, wave, plank = B.gate, B.wave, B.plank
local function dique(x0, x1, name) return B.solid('roof', x0, 480, x1 - x0, name, {ground='road'}) end
local function fango(x0, x1, name, y) return B.solid('roof', x0, y or 640, x1 - x0, name, {ground='mud'}) end
local function balsa(x, name) return {x=x, y=630, w=170, h=14, kind='boat', oneway=true, name=name, float=true, move={dx=0, dy=0, T=1}} end
local function arch(x, y1) return {x=x, y=-640, w=160, h=y1+640, kind='arch'} end

L.solids = {
  {x=-300, y=-900, w=300, h=2600, kind='tower'},
  -- 1. la choza de Esperanza
  dique(0, 2600, 'd1'),
  arch(1650, 360), gate(1700, 480, {zone='c1', name='g_c1', wave=wave(480, 'guard', 1260, 'sailor', 1560), wave2=wave(480, 'halberd', 1280, 'guard', 1500, 'guard', 1640)}),
  -- 2. la compuerta: se pasa por debajo, con marea baja
  fango(2600, 3900, 'f1'), {x=3220, y=120, w=80, h=415, kind='none', name='comp1', sluice=true},
  dique(3900, 4700, 'd2'),
  -- 3. la balsa: sube con la marea hasta el muro
  fango(4700, 5600, 'f2'), balsa(5400, 'balsa1'),
  {x=5600, y=130, w=700, h=1900, kind='quay', name='muro1'},
  dique(6300, 6900, 'd3'),
  arch(6640, 360), gate(6690, 480, {zone='c2', name='g_c2', wave=wave(480, 'guard', 6360, 'halberd', 6500, 'guard', 6640)}),
  -- 4. la garrucha sobre el caño hondo
  fango(6900, 7850, 'cano', 820),
  dique(7850, 8700, 'd4'),
  -- 5. el galeón varado
  {x=8700, y=400, w=1300, h=400, kind='hull', name='casco'},
  {x=9500, y=-100, w=80, h=380, kind='none', wood=true, name='cas1'},
  {x=9780, y=-180, w=420, h=580, kind='none', wood=true, name='cas2'},
  fango(9990, 12500, 'f3'),
  {x=11060, y=-180, w=300, h=16, kind='none', oneway=true, cofa=true, name='cofa'},
  -- 6. los islotes: el agua se lleva a quien se quede abajo
  dique(12500, 13500, 'd5'),
  fango(13500, 15200, 'f4'), {x=14230, y=480, w=260, h=1500, kind='roof', ground='road', name='isla'},
  dique(15200, 16300, 'd6'),
  arch(15930, 360), gate(15980, 480, {zone='c3', name='g_c3', wave=wave(480, 'guard', 15600, 'guard', 15760, 'halberd', 15920), wave2=wave(480, 'sailor', 15560, 'halberd', 15700, 'guard', 15900)}),
  -- 7. la playa de la torre
  fango(16300, 18600, 'playa'),
  {x=16820, y=480, w=230, h=1500, kind='roof', ground='road', name='pena1'}, {x=17600, y=480, w=230, h=1500, kind='roof', ground='road', name='pena2'},
  dique(18600, 20000, 'd7'),
  {x=18700, y=-640, w=160, h=1000, kind='arch'}, gate(18750, 480, {lever='cm_playa', name='g_to'}),
  {x=19620, y=-500, w=380, h=2000, kind='tower', spire=true},
}
L.hooks = {{x=7140, y=40, len=270}}
L.bars = {{x=10410, y=-395, rigid=true, piece='spar'}, {x=10750, y=-405, rigid=true, piece='spar'}}
L.tiros = {{11372, -258, 12700, 340, b0=-180, b1=480}}
L.flows = {}
for i, z in ipairs{{2600, 3900}, {4700, 5600}, {6900, 7850}, {9990, 12500}, {13500, 14230}, {14490, 15200}, {16300, 16820}, {17050, 17600}, {17830, 18600}} do L.flows[i] = {x0=z[1], x1=z[2], y0=2000, y1=2100, v=-300, strong=true} end
L.back = {}
L.props = {}
L.levers, L.traps, L.hazards = {}, {}, {}
L.start = {x=200, y=480}
L.checkpoints = {
  {x=200, y=480}, {x=2450, y=480, near=60}, {x=4050, y=480, near=60}, {x=5720, y=130, near=60}, {x=6800, y=480, near=60}, {x=7980, y=480, near=60},
  {x=9860, y=-180, near=60}, {x=12900, y=480, near=60}, {x=15300, y=480, near=60}, {x=16180, y=480, near=60}, {x=18900, y=480, near=60},
}
L.enemies = {
  {x=1000, y=480, kind='guard'}, {x=1350, y=480, kind='guard', zone='c1'}, {x=1580, y=480, kind='guard', zone='c1'}, {x=2250, y=480, kind='sailor'},
  {x=4350, y=480, kind='guard'}, {x=4600, y=480, kind='halberd'}, {x=6000, y=130, kind='guard'}, {x=6200, y=130, kind='sailor'},
  {x=6420, y=480, kind='guard', zone='c2'}, {x=6600, y=480, kind='guard', zone='c2'}, {x=8450, y=480, kind='guard'},
  {x=8950, y=400, kind='guard'}, {x=9250, y=400, kind='halberd'}, {x=10080, y=-180, kind='sailor'}, {x=11280, y=-180, kind='sailor'},
  {x=13250, y=480, kind='halberd'}, {x=13900, y=640, kind='guard'}, {x=14060, y=640, kind='guard'}, {x=14380, y=480, kind='sailor'}, {x=14800, y=640, kind='guard'}, {x=15000, y=640, kind='halberd'},
  {x=15650, y=480, kind='guard', zone='c3'}, {x=15850, y=480, kind='halberd', zone='c3'},
}
L.coins = {}
local row = B.rows(L.coins)
row(500, 440, 4, 70); row(1850, 440, 5, 70); row(2750, 600, 4, 70); row(3420, 600, 5, 70); row(4050, 440, 4, 70); row(4850, 600, 5, 70); row(5760, 90, 4, 70); row(6380, 440, 3, 60); row(7070, 250, 4, 70, 14); row(8050, 440, 5, 70)
row(8800, 360, 5, 80); row(9680, 300, 5, 0, -90); row(9850, -220, 3, 70); row(10380, -285, 2, 340); row(11100, -220, 3, 70); row(11550, -90, 8, 130, 58); row(12950, 440, 5, 70); row(13620, 600, 4, 70); row(14270, 440, 3, 70); row(14600, 600, 6, 80); row(15320, 440, 3, 60)
row(16860, 440, 3, 70); row(17640, 440, 3, 70); row(18950, 440, 6, 70)
L.hints = {
  {x=2540, y=350, txt='Con marea baja se cruza por el fango. Si suena la campana, el agua sube'},
  {x=4640, y=350, txt='La balsa sube con la marea: espera encima y salta al muro'},
  {x=6850, y=350, txt='Salta hacia la soga: Montiel se agarra solo'},
  {x=9420, y=260, txt='Trepa entre los dos castillos'},
  {x=10150, y=-300, txt='De verga en verga'},
}
L.door = {x=19950, y=3000}
return L
