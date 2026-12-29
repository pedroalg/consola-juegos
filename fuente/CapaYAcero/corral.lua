-- Capítulo 4: El corral de comedias (guion y dibujo propio en capcorral.lua). Versión pintada de la 2.74.
-- Todo el recorrido es el corral de la calle del Príncipe: la calle y la puerta (0..1540) -> el zaguán y la alojería (1700..2600) ->
-- las galerías sobre el patio de mosqueteros: cazuela, aposentos y corredor, con palos, cornisa y la maroma del toldo (2600..6800; quien
-- cae al patio vuelve a subir manteado) -> el vestuario (7000..9100) -> entre dos muros hasta las tramoyas, sobre el tablado
-- (9100..11900, suelo -40) -> el telón abajo -> el tablado: tres jornadas y el galán (9200..12300, suelo 560) -> el callejón de los
-- cómicos y los tejados del corral (12400..17600) -> la calle a la salida de la función (17600..19900) -> el cobertizo de las
-- tramoyas: otra trepa, viga y telón viejo (19900..21700) -> el corralón de los carros (21700..23600).
local B = require 'borrador'
local L = {}
L.theme = 'corral'
L.kit = 'to'
L.story = 'capcorral'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 5: La tarasca'
L.bossName = 'EL GALÁN'
L.width = 23600
L.killY = 1150
L.camMaxY = 130
L.camMinY = -900
L.waveDrop = 420
local gate, plank, wave = B.gate, B.plank, B.wave
local function street(x0, x1, name, piso) return B.solid(piso and 'cpiso' or 'roof', x0, 560, x1 - x0, name, {ground='street', piso=piso}) end   -- piso: 'tabla' o 'tierra', dentro del corral
local function roof(x0, x1, y, name, wall) return B.solid('tejado', x0, y, x1 - x0, name, {wall=wall, ivy=false}) end
local function grada(x0, x1, name) return B.solid('grada', x0, 230, x1 - x0, name) end      -- galería de madera sobre las gradas del patio
local function arch(x, y1, kind) return {x=x, y=-640, w=160, h=y1+640, kind=kind or 'carch'} end

L.solids = {
  {x=-300, y=-900, w=300, h=2600, kind='tower'},
  -- 1. la calle: la guardia registra a todo el mundo
  street(0, 1560, 'calle'), street(1560, 2600, 'zaguan', 'tabla'),
  arch(1540, 440), gate(1590, 560, {zone='c1', name='g_c1', wave=wave(560, 'guard', 1150, 'guard', 1400), wave2=wave(560, 'halberd', 1200, 'guard', 1420)}),
  -- 2. las galerías sobre el patio: la cazuela (A), un aposento (B) y el corredor (C). Abajo, el patio de mosqueteros
  street(2600, 6400, 'mosq', 'tierra'),
  grada(2600, 3220, 'A'),
  grada(4300, 4720, 'B'),
  grada(5420, 6060, 'C'),
  {x=5960, y=-500, w=80, h=610, kind='cwall'}, gate(5960, 230, {zone='te', name='g_te', wave=wave(230, 'guard', 5550, 'halberd', 5760)}),
  -- 3. el vestuario
  street(6400, 7000, 'patio0', 'tierra'), street(7000, 9110, 'patio', 'tabla'),
  {x=6960, y=-800, w=90, h=1240, kind='cwall'},
  {x=7000, y=-420, w=1830, h=400, kind='ceil'},
  gate(8300, 560, {zone='ve', name='g_ve', wave=wave(560, 'guard', 7300, 'guard', 8080, 'halberd', 8220)}), {x=8300, y=-60, w=80, h=500, kind='cwall'},
  plank(7440, 400, 190, 'v1'), plank(7650, 260, 180, 'v2'),
  -- 4. entre dos muros, y el telar
  {x=8830, y=40, w=80, h=400, kind='cwall', name='izq'},
  {x=9110, y=-40, w=90, h=2100, kind='cwall', name='der'},
  {x=9200, y=-40, w=230, h=22, kind='plank', oneway=true, name='tl1'},
  {x=9430, y=-40, w=520, h=14, kind='none', beam=true, name='viga1'},
  {x=9950, y=-40, w=420, h=22, kind='plank', oneway=true, name='tl2'},
  {x=11180, y=-40, w=560, h=22, kind='plank', oneway=true, name='tl3'},
  -- 5. el escenario
  {x=9200, y=560, w=3200, h=1500, kind='roof', ground='yard', name='tablas'},
  {x=12310, y=-900, w=80, h=1340, kind='cwall'}, gate(12310, 560, {lever='cc_fin', name='g_esc'}),
  -- 6. la huida
  street(12400, 13900, 'calle2'),
  arch(13260, 440, 'arch'), gate(13310, 560, {zone='h1', name='g_h1', wave=wave(560, 'guard', 12800, 'halberd', 13100, 'guard', 13200)}),
  roof(13900, 14400, 230, 'D', 'plaster3'),
  roof(15080, 15520, 230, 'F', 'brick'),
  roof(16640, 17240, 230, 'H', 'plaster1'),
  {x=17140, y=-500, w=80, h=610, kind='tower', wall='plaster2'}, gate(17140, 230, {zone='h2', name='g_h2', wave=wave(230, 'guard', 16750, 'guard', 16950)}),
  -- 7. la plaza de la Cebada y la casa en obras
  street(17600, 20180, 'plaza'),
  arch(19140, 440, 'arch'), gate(19190, 560, {zone='pl', name='g_pl', wave=wave(560, 'guard', 18760, 'halberd', 18950, 'guard', 19100), wave2=wave(560, 'guard', 18750, 'halberd', 18900, 'halberd', 19000, 'archer', 19120)}),
  {x=19900, y=40, w=80, h=400, kind='cwall', name='izq2'},
  {x=20180, y=-40, w=90, h=2100, kind='cwall', name='der2'},
  {x=20270, y=-40, w=330, h=22, kind='plank', oneway=true, name='ob1'},
  {x=20600, y=-40, w=520, h=14, kind='none', beam=true, name='viga2'},
  {x=21120, y=-40, w=420, h=22, kind='plank', oneway=true, name='ob2'},
  -- 8. la puerta de Toledo
  street(20270, 23600, 'puerta', 'tierra'),
  arch(22940, 440), gate(22990, 560, {zone='pt', name='g_pt', wave=wave(560, 'guard', 22560, 'halberd', 22750, 'guard', 22900), wave2=wave(560, 'guard', 22560, 'guard', 22700, 'halberd', 22800, 'archer', 22920)}),
  {x=23600, y=-900, w=300, h=2600, kind='tower'},
}
L.toldos = {{x=2370, y=500, w=170, piece='manta'}, {x=13670, y=500, w=170}, {x=4100, y=500, w=170, piece='manta'}, {x=5220, y=500, w=170, piece='manta'}}
L.bars = {
  {x=3430, y=20, rigid=true}, {x=3760, y=10, rigid=true}, {x=4080, y=20, rigid=true},
  {x=10580, y=-240, ring=true}, {x=10920, y=-240, ring=true},
  {x=15740, y=20}, {x=16080, y=10}, {x=16420, y=20},
}
L.maromas = {{a={15480, -230}, b={16700, -230}, bars={6, 7, 8}}}
L.cornisas = {{4750, 5380, 30, piece='jbeam'}, {14430, 15040, 30, stone=true}}
L.tiros = {{6072, 152, 6800, 420, b0=230, b1=560}, {17252, 152, 17900, 420, b0=230, b1=560}}
L.tapices = {{x=11765, y=-70, w=150, h=560}, {x=21560, y=-70, w=150, h=560}}
L.casas = {{x=17490, y=-70, w=150, h=600}, {x=14370, y=-90, w=740, h=390}, {x=15440, y=-260, w=110, h=500}, {x=16640, y=-260, w=110, h=500}}
L.back = {}
L.hazards, L.traps, L.levers = {}, {}, {}
L.props = {
  {kind='torch', x=1450, y=400}, {kind='barrel', x=700, y=560}, {kind='barrel', x=2200, y=560},
  {kind='torch', x=7220, y=380}, {kind='torch', x=8180, y=380}, {kind='torch', x=8960, y=420},
  {kind='torch', x=12560, y=400}, {kind='torch', x=19050, y=400}, {kind='torch', x=22850, y=400},
}
L.start = {x=180, y=560}
L.checkpoints = {
  {x=180, y=560}, {x=1800, y=560}, {x=2720, y=230, near=60}, {x=4400, y=230, near=60}, {x=5520, y=230, near=60}, {x=6900, y=560, near=60},
  {x=8480, y=560, near=60}, {x=9290, y=-40, near=60}, {x=9500, y=560, near=60}, {x=12520, y=560, near=60}, {x=13460, y=560, near=60},
  {x=15160, y=230, near=60}, {x=17700, y=560, near=60}, {x=19330, y=560, near=60}, {x=20350, y=-40, near=60}, {x=21800, y=560, near=60},
}
L.enemies = {
  {x=820, y=560, kind='guard'}, {x=1150, y=560, kind='guard', zone='c1'}, {x=1420, y=560, kind='guard', zone='c1'}, {x=2150, y=560, kind='halberd'},
  {x=3050, y=230, kind='archer', minX=2640, maxX=3190}, {x=4600, y=230, kind='guard', minX=4330, maxX=4690}, {x=5650, y=230, kind='guard', zone='te', minX=5450, maxX=5930}, {x=5880, y=230, kind='archer', zone='te', minX=5450, maxX=5930},
  {x=7700, y=560, kind='guard', zone='ve'}, {x=8050, y=560, kind='guard', zone='ve'}, {x=10250, y=-40, kind='guard'}, {x=11500, y=-40, kind='guard'}, {x=11620, y=-40, kind='archer'},
  {x=12850, y=560, kind='guard', zone='h1'}, {x=13150, y=560, kind='guard', zone='h1'},
  {x=14250, y=230, kind='guard'}, {x=15400, y=230, kind='archer'}, {x=16900, y=230, kind='guard', zone='h2'}, {x=17060, y=230, kind='archer', zone='h2'},
  {x=18250, y=560, kind='guard'}, {x=18800, y=560, kind='guard', zone='pl'}, {x=19050, y=560, kind='halberd', zone='pl'},
  {x=19700, y=560, kind='guard'}, {x=21250, y=-40, kind='guard'}, {x=21450, y=-40, kind='archer'}, {x=22100, y=560, kind='guard'},
  {x=22600, y=560, kind='guard', zone='pt'}, {x=22850, y=560, kind='halberd', zone='pt'},
}
L.door = {x=23550, y=3000}
L.coins = {}
local row = B.rows(L.coins)
row(400, 520, 4, 70); row(1850, 520, 4, 70); row(2440, 300, 1, 0); row(2800, 190, 4, 70); row(3410, 120, 3, 330); row(4400, 190, 3, 70); row(4900, 130, 5, 90); row(5500, 190, 3, 70)
row(6200, 300, 6, 90, 34); row(7150, 520, 5, 70); row(7480, 360, 3, 50); row(7690, 220, 3, 50); row(8990, 440, 5, 0, -90); row(9260, -80, 2, 60); row(9500, -80, 6, 80); row(10000, -80, 3, 70); row(10560, -130, 2, 340); row(11240, -80, 4, 70); row(11840, 40, 5, 0, 90)
row(12600, 520, 4, 70); row(13500, 520, 3, 70); row(13980, 190, 4, 70); row(14560, 130, 5, 90); row(15160, 190, 3, 70); row(15720, 120, 3, 340); row(16720, 190, 3, 70); row(17380, 300, 6, 80, 34); row(17800, 520, 4, 70); row(20080, 440, 5, 0, -90); row(20680, -80, 6, 80); row(21180, -80, 4, 70); row(21635, 40, 5, 0, 90); row(22200, 520, 5, 70)
L.hints = {
  {x=2300, y=430, txt='Salta sobre la manta: los mosqueteros te lanzan a la galería'},
  {x=3160, y=120, txt='De palo en palo: Montiel se agarra solo. SALTO para lanzarte'},
  {x=4660, y=120, txt='Salta a la cornisa y ve colgado hasta el otro lado'},
  {x=6000, y=120, txt='Corre hasta el borde: la maroma del toldo baja al tablado'},
  {x=8780, y=430, txt='Trepa entre los dos muros: salta de uno a otro'},
  {x=9400, y=-150, txt='La viga se cruza despacio'},
  {x=11640, y=-150, txt='Tírate al telón: la daga frena la caída'},
}
return L
