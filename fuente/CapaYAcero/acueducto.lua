-- Capítulo 15: El acueducto (guion y dibujo propio en capacueducto.lua). BORRADOR EN GRIS de la 2.71: solo piezas ya pintadas.
-- Segovia con las puertas cerradas: se sale por encima. Los contrapesos (L.lifts): un tajo a la soga y la plataforma sube de golpe.
-- Recorrido: el arrabal (0..3900) -> los andamios y contrapesos al pie de los arcos (3900..6900) -> por lo alto, con viento: viga,
-- losas sueltas, reja, cornisa y hierros (6970..14000) -> el tramo hundido, abajo por el tapiz y arriba por el contrapeso (14000..15400)
-- -> la explanada de lo alto, dos tandas y el capitán de la guardia (15400..17900) -> la tirolina al otro lado de la muralla (..20600).
local B = require 'borrador'
local L = {}
L.theme = 'acueducto'
L.kit = 'to'
L.story = 'capacueducto'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 16: La cuenta de don Fadrique'
L.bossName = 'EL CAPITÁN DE LA GUARDIA'
L.width = 20600
L.killY = 1200
L.camMaxY = 90
L.camMinY = -1800
L.waveDrop = 420
local gate, wave = B.gate, B.wave
local A, F = -1060, 520                                 -- lo alto del acueducto y la calle
L.top, L.street = A, F
local function calle(x0, x1, name) return B.solid('roof', x0, F, x1 - x0, name, {ground='street'}) end
local function canal(x0, x1, name, y) return {x=x0, y=y or A, w=x1 - x0, h=120, kind='roof', ground='stone', name=name, canal=true} end
local function anda(x, y, w, name) return {x=x, y=y, w=w, h=16, kind='plank', oneway=true, name=name, anda=true} end
local function losa(x, y, name) return {x=x, y=y, w=130, h=18, kind='crumble', crumble=true, oneway=true, name=name} end
local function arch(x, y1) return {x=x, y=y1 - 900, w=160, h=900, kind='arch'} end
-- contrapeso: plataforma w=170 que sube H al cortar la soga (lever) y vuelve despacio
L.lifts, L.levers = {}, {}
local function lift(id, x, y, H)
  local s = {x=x, y=y, w=170, h=16, kind='plank', oneway=true, name=id, lift=true, move={dx=0, dy=0, T=1}}
  L.lifts[#L.lifts+1] = {id=id, s=s, y0=y, H=H}
  L.levers[#L.levers+1] = {id=id, x=x + 85, y=y - 50, candle=true, lift=true}
  return s
end

L.solids = {
  {x=-300, y=-900, w=300, h=2600, kind='tower'},
  -- 1. el arrabal
  calle(0, 6240, 'calle'),
  arch(1650, 400), gate(1700, F, {zone='a1', name='g_a1', wave=wave(F, 'guard', 1260, 'halberd', 1560), wave2=wave(F, 'guard', 1280, 'guard', 1480, 'halberd', 1640)}),
  arch(3250, 400), gate(3300, F, {zone='a2', name='g_a2', wave=wave(F, 'guard', 2860, 'guard', 3060, 'halberd', 3220), wave2=wave(F, 'halberd', 2880, 'archer', 3200, 'guard', 3040)}),
  -- 2. al pie de los arcos
  lift('ac_1', 4040, F - 14, 400), anda(4260, 120, 440, 'p1'),
  lift('ac_2', 4730, 120, 400), anda(4930, -280, 1300, 'p2'),
  arch(5500, -400), gate(5550, -280, {zone='a3', name='g_a3', wave=wave(-280, 'guard', 5120, 'guard', 5300, 'halberd', 5480)}),
  {x=5950, y=-620, w=80, h=220, kind='none', pilar=true, name='col1'},
  {x=6230, y=-700, w=460, h=2400, kind='tower', name='torre1'},
  lift('ac_3', 6700, -700, 360),
  -- 3. por lo alto
  canal(6970, 8000, 't1'),
  {x=8000, y=A, w=340, h=14, kind='none', beam=true, oneway=true, name='viga1'},
  canal(8340, 9000, 't2'),
  losa(9080, A, 'l1'), losa(9290, A - 40, 'l2'), losa(9500, A, 'l3'),
  canal(9710, 10500, 't3'),
  arch(10180, A - 120), gate(10230, A, {zone='a4', name='g_a4', wave=wave(A, 'guard', 9900, 'halberd', 10060), wave2=wave(A, 'guard', 9880, 'guard', 10020, 'halberd', 10160)}),
  canal(11200, 11900, 't4'),
  canal(13100, 14000, 't5'),
  -- 4. el tramo hundido
  canal(13900, 15120, 't6', -500),
  arch(14680, -620), gate(14730, -500, {zone='a5', name='g_a5', wave=wave(-500, 'guard', 14300, 'guard', 14480, 'halberd', 14640)}),
  lift('ac_4', 15140, -500, 560),
  -- 5. la explanada
  canal(15330, 17900, 't7'),
  arch(17600, A - 120), gate(17650, A, {lever='ac_fin', name='g_fin'}),
  -- 6. fuera de la muralla
  {x=18300, y=-120, w=260, h=1800, kind='tower', name='muralla'},
  B.solid('roof', 18900, F, 1700, 'campo', {ground='road'}),
}
L.wind = {period=6.5, dur=2.2, speed=170, dir=-1, zones={{7940, 9720}, {11880, 13120}}}
L.cornisas = {{10540, 11160, A - 200, stone=true}}
L.bars = {{x=12110, y=A - 215, rigid=true, piece='iron'}, {x=12450, y=A - 215, rigid=true, piece='iron'}, {x=12790, y=A - 215, rigid=true, piece='iron'}}
L.tapices = {{x=14005, y=A - 30, w=150, h=560}}
L.tiros = {{17912, A - 78, 19150, 360, b0=A, b1=F}}
L.back, L.props, L.traps, L.hazards = {}, {}, {}, {}
L.start = {x=180, y=F}
L.checkpoints = {
  {x=180, y=F}, {x=1960, y=F, near=60}, {x=3700, y=F, near=60}, {x=4380, y=120, near=60}, {x=5700, y=-280, near=60}, {x=6400, y=-700, near=60}, {x=7120, y=A, near=60},
  {x=8460, y=A, near=60}, {x=9800, y=A, near=60}, {x=11330, y=A, near=60}, {x=13260, y=A, near=60}, {x=14850, y=-500, near=60}, {x=15460, y=A, near=60}, {x=19300, y=F, near=60},
}
L.enemies = {
  {x=900, y=F, kind='guard'}, {x=1350, y=F, kind='guard', zone='a1'}, {x=1560, y=F, kind='halberd', zone='a1'}, {x=2300, y=F, kind='guard'}, {x=2560, y=F, kind='halberd'},
  {x=2950, y=F, kind='guard', zone='a2'}, {x=3150, y=F, kind='guard', zone='a2'}, {x=4520, y=120, kind='guard'}, {x=5200, y=-280, kind='guard', zone='a3'}, {x=5400, y=-280, kind='halberd', zone='a3'},
  {x=6480, y=-700, kind='halberd'}, {x=7500, y=A, kind='guard'}, {x=7750, y=A, kind='guard'}, {x=8650, y=A, kind='halberd'}, {x=8860, y=A, kind='guard'},
  {x=9950, y=A, kind='guard', zone='a4'}, {x=10120, y=A, kind='archer', zone='a4'}, {x=11500, y=A, kind='guard'}, {x=11720, y=A, kind='halberd'},
  {x=13500, y=A, kind='guard'}, {x=13750, y=A, kind='halberd'}, {x=14400, y=-500, kind='guard', zone='a5'}, {x=14600, y=-500, kind='halberd', zone='a5'},
}
L.coins = {}
local row = B.rows(L.coins)
row(520, F - 40, 4, 70); row(1880, F - 40, 5, 70); row(3480, F - 40, 5, 70); row(4125, 380, 4, 0, -90); row(4300, 80, 4, 70); row(4815, -20, 3, 0, -90); row(5000, -320, 4, 70); row(5760, -320, 3, 60); row(6130, -360, 4, 0, -85)
row(6290, -740, 4, 70); row(6785, -840, 3, 0, -80); row(7060, A - 40, 5, 70); row(8060, A - 50, 4, 70); row(8400, A - 40, 5, 70); row(9145, A - 50, 3, 210); row(9760, A - 40, 4, 60); row(10620, A - 110, 6, 95); row(11260, A - 40, 5, 70)
row(12110, A - 105, 3, 340); row(13180, A - 40, 5, 70); row(14080, A + 80, 5, 0, 90); row(14200, -540, 4, 60); row(15225, -640, 4, 0, -100); row(15400, A - 40, 4, 70); row(18030, A + 70, 9, 115, 131); row(19350, F - 40, 6, 80)
L.hints = {
  {x=4000, y=390, txt='Súbete a la tabla y corta la soga: el contrapeso te levanta'},
  {x=5900, y=-420, txt='Trepa saltando de una pared a otra'},
  {x=7900, y=A - 130, txt='La viga se cruza despacio. Espera a que pare el viento'},
  {x=10440, y=A - 130, txt='Salta a la cornisa y ve colgado'},
  {x=11830, y=A - 130, txt='De hierro en hierro'},
  {x=13900, y=A - 130, txt='Baja por el tapiz: Montiel clava la daga'},
}
L.door = {x=20550, y=3000}
return L
