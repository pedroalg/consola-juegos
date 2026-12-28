-- Capítulo 12: La cuenta de don Fadrique (guion y dibujo propio en cap12.lua). BORRADOR con las piezas que ya había.
-- Recorrido: la Plaza Mayor llena de gente (0..4300) -> los soportales (4300..5700) -> las cocinas de la casa (5780..7640) ->
-- la escalera y la galería de retratos (7720..10960, suelo 220) -> el tejado nevado (11040..13480) -> el despacho a oscuras (14040..15900).
local L = {}
L.theme = 'valdehierro'
L.story = 'cap12'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el epílogo: Cuarenta y tres'
L.bossName = 'DON FADRIQUE, MARQUÉS DE VALDEHIERRO'
L.width = 15980
L.killY = 1100
L.camMaxY = 90
L.camMinY = -700
L.waveDrop = 220
L.dark = {{x0=5780, x1=7640}, {x0=14000, x1=15980}}
L.darkAmb = 0.36
L.indoor = {{5720, 11040}, {14040, 16000}}
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x+20, feet-120, 40, 120, 'gate'; return t end
local function wall(x, y0, y1) return {x=x, y=y0, w=80, h=y1-y0, kind='pwall'} end
local function led(x, y, w, name) return {x=x, y=y, w=w, h=18, kind='ledge', oneway=true, name=name} end
local function plk(x, y, w, name) return {x=x, y=y, w=w, h=16, kind='plank', oneway=true, name=name} end

L.solids = {
  {x=-300, y=-900, w=300, h=2600, kind='tower'},
  {x=0, y=520, w=7760, h=700, kind='floor', name='f1'},
  -- 1. la plaza: por arriba, los tablados de los puestos
  plk(2260, 370, 200, 'p1'), plk(2540, 230, 200, 'p2'), plk(2830, 370, 200, 'p3'),
  -- 2. los soportales
  {x=4320, y=-900, w=1380, h=1080, kind='tower', name='casas'},
  {x=5260, y=-900, w=80, h=1300, kind='pwall'}, gate(5260, 520, {zone='so', name='g_so',
    wave={{x=4500, y=520, kind='guard', minX=4350}, {x=4800, y=520, kind='guard', minX=4350}, {x=5120, y=520, kind='halberd', minX=4350}},
    wave2={{x=4550, y=520, kind='halberd', minX=4350}, {x=4900, y=520, kind='guard', minX=4350}, {x=5150, y=520, kind='archer', minX=4350}}}),
  gate(5680, 520, {lever='c12_puerta', name='g_pu'}), {x=5660, y=-900, w=80, h=1300, kind='pwall'},
  -- 3. las cocinas
  {x=5740, y=-700, w=1900, h=620, kind='ceil'},
  led(6420, 370, 190, 'c1'), led(6680, 230, 200, 'c2'),
  wall(7640, -1200, 300),
  -- 4. la escalera y la galería
  {x=7720, y=-1000, w=3320, h=620, kind='ceil'}, {x=14040, y=-1000, w=1940, h=620, kind='ceil'},
  {x=7760, y=440, w=150, h=780, kind='floor', name='e1'}, {x=7910, y=360, w=150, h=860, kind='floor', name='e2'}, {x=8060, y=290, w=140, h=930, kind='floor', name='e3'},
  {x=8200, y=220, w=1060, h=1000, kind='floor', name='g1'},
  {x=9330, y=200, w=140, h=14, kind='chandelier', oneway=true, move={dx=170, dy=0, T=4.4}, name='l1'},
  {x=9720, y=160, w=140, h=14, kind='chandelier', oneway=true, move={dx=150, dy=0, T=4.0, ph=0.4}, name='l2'},
  {x=10060, y=220, w=980, h=1000, kind='floor', name='g2'},
  led(8480, 70, 190, 'r1'), led(8760, -70, 200, 'r2'),
  wall(10960, -1200, 100), gate(10960, 220, {zone='ga', name='g_ga',
    wave={{x=10250, y=220, kind='guard', minX=10100}, {x=10600, y=220, kind='halberd', minX=10100}, {x=10800, y=220, kind='guard', minX=10100}},
    wave2={{x=10200, y=220, kind='guard', minX=10100}, {x=10450, y=220, kind='guard', minX=10100}, {x=10650, y=220, kind='halberd', minX=10100}, {x=10850, y=220, kind='guard', minX=10100}}}),
  -- 5. el tejado nevado de la casa
  {x=11040, y=220, w=460, h=1000, kind='roof', wall='plaster1', name='t1'}, {x=11640, y=150, w=460, h=1070, kind='roof', wall='brick', ice=true, name='t2'},
  {x=12230, y=40, w=210, h=1180, kind='tower', name='t3'}, {x=12590, y=120, w=860, h=1100, kind='roof', wall='plaster1', name='t4'},
  plk(12760, -20, 170, 't5'),
  {x=13400, y=-900, w=80, h=900, kind='tower'}, gate(13400, 120, {zone='te', name='g_te',
    wave={{x=12700, y=120, kind='guard', minX=12620}, {x=13000, y=120, kind='halberd', minX=12620}, {x=13250, y=120, kind='guard', minX=12620}},
    wave2={{x=12700, y=120, kind='halberd', minX=12620}, {x=13050, y=120, kind='guard', minX=12620}, {x=13280, y=120, kind='archer', minX=12620}}}),
  {x=13450, y=220, w=2530, h=1000, kind='floor', name='g3'},
  wall(14000, -1200, 60),
  -- 6. el despacho
  {x=15900, y=-1200, w=300, h=2400, kind='pwall'},
}
L.back = {}
-- candeleros del despacho: el marqués los va apagando (cap12.lua)
L.levers = {}
L.props = {
  {kind='pine', x=140, y=520, back=true, h=220}, {kind='pine', x=1300, y=520, back=true, h=260}, {kind='pine', x=3420, y=520, back=true, h=240},
  {kind='brazier', x=560, y=520}, {kind='brazier', x=2150, y=520}, {kind='brazier', x=3960, y=520},
  {kind='torch', x=4560, y=360}, {kind='torch', x=5060, y=360}, {kind='torch', x=5560, y=360},
  {kind='candelabra', x=6080, y=520}, {kind='candelabra', x=7440, y=520},
  {kind='candelabra', x=8280, y=220}, {kind='armor', x=9180, y=220}, {kind='armor', x=10130, y=220}, {kind='candelabra', x=10380, y=220}, {kind='candelabra', x=10900, y=220},
}
L.lights = {{x=6080, y=440, r=300}, {x=7440, y=440, r=300}}
L.start = {x=180, y=520}
L.checkpoints = {
  {x=180, y=520}, {x=2050, y=520}, {x=4200, y=520}, {x=5820, y=520}, {x=7540, y=520}, {x=8330, y=220, near=60}, {x=10110, y=220, near=60}, {x=11100, y=220, near=60}, {x=12640, y=120, near=60}, {x=13560, y=220, near=60}, {x=14110, y=220, near=60},
}
L.enemies = {
  {x=1180, y=520, kind='guard', watch=true, face=-1, minX=1000, maxX=1420, tag='CORCHETE', zone='pz'},
  {x=1950, y=520, kind='guard', watch=true, face=-1, minX=1750, maxX=2120, tag='CORCHETE', zone='pz'},
  {x=2950, y=520, kind='halberd', watch=true, face=-1, minX=2700, maxX=3120, tag='CORCHETE', zone='pz'},
  {x=3850, y=520, kind='guard', watch=true, face=1, minX=3660, maxX=4080, tag='CORCHETE', zone='pz'},
  {x=4700, y=520, kind='guard', zone='so'}, {x=5050, y=520, kind='halberd', zone='so'}, {x=5150, y=520, kind='guard', zone='so'},
  {x=6420, y=520, kind='guard', watch=true, lamp=true, face=-1, minX=6220, maxX=6640}, {x=7100, y=520, kind='halberd', watch=true, lamp=true, face=1, minX=6900, maxX=7330},
  {x=8700, y=220, kind='guard'}, {x=9000, y=220, kind='archer'},
  {x=10500, y=220, kind='guard', zone='ga'}, {x=10760, y=220, kind='halberd', zone='ga'},
  {x=11950, y=150, kind='guard'}, {x=12330, y=40, kind='archer'}, {x=12900, y=120, kind='guard', zone='te'}, {x=13200, y=120, kind='halberd', zone='te'},
  {x=15100, y=220, kind='elite', sub='marques', skin='gil', hp=15, gmax=7, sc=1.05, nokill=true, minX=14180, maxX=15800, tag='DON FADRIQUE'},
}
L.door = {x=15950, y=3000}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(760, 480, 5, 60); row(1560, 480, 5, 60); row(2300, 330, 3, 60); row(2580, 190, 3, 60); row(2870, 330, 3, 60); row(3200, 480, 5, 60); row(4420, 480, 4, 80); row(5150, 480, 4, 80)
row(5900, 480, 3, 60); row(6460, 330, 2, 60); row(6720, 190, 3, 60); row(7150, 480, 3, 60); row(7820, 400, 1, 0); row(7980, 320, 1, 0); row(8120, 250, 1, 0); row(8520, 30, 2, 60); row(8800, -110, 3, 60)
row(9420, 150, 3, 60); row(9760, 110, 3, 60); row(10250, 180, 5, 70); row(11150, 180, 4, 70); row(11720, 110, 4, 70); row(12290, 0, 2, 60); row(12800, -60, 2, 60); row(12950, 80, 5, 70); row(14250, 180, 4, 70)

L.hints = {
  {x=700, y=420, txt='Entre la gente no te ven, si no sacas la espada'},
  {x=5900, y=420, txt='A oscuras solo ven lo que alumbra su farol. Un golpe por la espalda los derriba'},
}
return L
