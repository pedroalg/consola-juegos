-- Capítulo 10: San Blas de la Nieve (guion y dibujo propio en cap10.lua). BORRADOR con las piezas que ya había.
-- Recorrido: el claustro, con tres portillos por donde entran (0..3600) -> el refectorio (3680..5600) -> la biblioteca, hacia
-- arriba (5680..7900) -> la cripta, a oscuras (8040..10700, suelo 1160) -> la iglesia: defensa del portón (10640..13200) ->
-- el campanario (13280..13860) -> la terraza: la campana y el duelo con Lesage (13860..16300, suelo -260).
local L = {}
L.theme = 'monasterio'
L.story = 'cap10'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 11: El Ingenio'
L.bossName = 'ADRIEN LESAGE, EL VALÓN'
L.width = 16400
L.killY = 1700
L.camMaxY = 90             -- cap10.lua lo baja en la cripta
L.camMinY = -900
L.camFeet = 470
L.waveDrop = 260
L.dark = {{x0=8060, x1=10640}}
L.darkAmb = 0.34
local function wall(x, y0, y1) return {x=x, y=y0, w=80, h=y1-y0, kind='pwall'} end
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x+20, feet-120, 40, 120, 'gate'; return t end
local function led(x, y, w, name) return {x=x, y=y, w=w, h=18, kind='ledge', oneway=true, name=name} end
local function plk(x, y, w, name) return {x=x, y=y, w=w, h=16, kind='plank', oneway=true, name=name} end

L.solids = {
  {x=-300, y=-900, w=300, h=2600, kind='tower'},
  {x=0, y=520, w=8040, h=700, kind='floor', name='f1'},
  -- 1. el claustro: balcones para llegar a las sogas de los portillos
  led(1980, 370, 190, 'k2'), led(2700, 370, 180, 'k3a'), led(2960, 230, 210, 'k3b'),
  {x=3600, y=-420, w=80, h=820, kind='tower'}, gate(3600, 520, {lever='c10_claustro', name='g_cl'}),
  -- 2. el refectorio
  {x=3680, y=-700, w=1920, h=620, kind='ceil'},
  led(4540, 360, 200, 'm1'), led(4800, 220, 200, 'm2'),
  wall(5600, -1200, 400), gate(5600, 520, {zone='re', name='g_re',
    wave={{x=5000, y=520, kind='guard'}, {x=5300, y=520, kind='halberd'}}, wave2={{x=4900, y=520, kind='guard'}, {x=5150, y=520, kind='archer'}, {x=5400, y=520, kind='guard'}}}),
  -- 3. la biblioteca: de estante en estante hasta la mesa de arriba
  {x=5680, y=-1140, w=2220, h=620, kind='ceil'},
  led(5940, 370, 230, 'b1'), led(6260, 230, 230, 'b2'), led(6600, 100, 250, 'b3'), led(6960, -30, 250, 'b4'), led(7320, -160, 400, 'b5'),
  wall(7900, -1200, 400), gate(7900, 520, {lever='c10_libro', name='g_bib'}),
  wall(8240, -1200, 880),
  -- 4. la cripta: dos fosas en el suelo
  {x=8040, y=1160, w=960, h=500, kind='floor', name='q1'},
  {x=9170, y=1160, w=500, h=500, kind='floor', name='q2'},
  {x=9840, y=1160, w=1060, h=500, kind='floor', name='q3'},
  {x=9000, y=1460, w=170, h=200, kind='floor'}, {x=9670, y=1460, w=170, h=200, kind='floor'},
  {x=8320, y=520, w=2240, h=360, kind='ceil'},
  led(9330, 1015, 190, 'nicho'),
  wall(10560, -1200, 880),
  led(10640, 1030, 130, 'z1'), led(10770, 900, 130, 'z2'), led(10640, 770, 130, 'z3'), led(10770, 640, 130, 'z4'),
  -- 5. la iglesia
  {x=10900, y=520, w=2960, h=1180, kind='floor', name='igl'},
  {x=10640, y=-1140, w=2560, h=620, kind='ceil'},
  {x=13200, y=-1100, w=80, h=1500, kind='tower'}, gate(13200, 520, {lever='c10_torre', name='g_to'}),
  -- 6. el campanario
  plk(13640, 390, 200, 't1'), plk(13300, 260, 190, 't2'), plk(13640, 130, 200, 't3'), plk(13300, 0, 190, 't4'), plk(13640, -130, 200, 't5'), plk(13290, -260, 170, 't6'),
  -- 7. la terraza
  {x=13860, y=-260, w=2540, h=780, kind='roof', wall='stone', ivy=false, name='ter'},
  {x=16300, y=-1400, w=300, h=2400, kind='tower'},
}
L.indoor = {{3640, 13860}}
L.back = {
  {kind='tower', x=3200, top=-560, w=150, h=1080, wall='stone'},
  {kind='interior', x=7900, top=-1200, w=420, h=2360},
  {kind='interior', x=5600, top=-1200, w=80, h=1720}, {kind='interior', x=13200, top=-1200, w=80, h=1720}, {kind='interior', x=8980, top=1240, w=900, h=420}, {kind='interior', x=10560, top=-1200, w=90, h=2300},
  {kind='interior', x=10640, top=-1140, w=2560, h=1660}, {kind='interior', x=10640, top=520, w=260, h=640},
  {kind='interior', x=13280, top=-1100, w=580, h=1620},
  {kind='church', x=14700, top=-820, w=520, h=560},
}
-- sogas que sostienen el rastrillo de cada portillo (candle: las dibuja cap10.lua) y la soga de la campana
L.levers = {
  {id='p1', x=1090, y=470, candle=true, port=900}, {id='p2', x=2090, y=310, candle=true, port=1900}, {id='p3', x=3090, y=170, candle=true, port=2900},
  {id='campana', x=14130, y=-320, candle=true},
}
L.props = {
  {kind='cross', x=420, y=520}, {kind='brazier', x=640, y=520}, {kind='brazier', x=1500, y=520}, {kind='brazier', x=2480, y=520}, {kind='brazier', x=3450, y=520},
  {kind='pine', x=1650, y=520, back=true, h=240}, {kind='pine', x=60, y=520, back=true, h=260},
  {kind='candelabra', x=4350, y=520}, {kind='candelabra', x=5480, y=520}, {kind='torch', x=5686, y=300},
  {kind='candelabra', x=5800, y=520}, {kind='candelabra', x=6900, y=520}, {kind='candelabra', x=7680, y=-160},
  {kind='torch', x=8330, y=1030}, {kind='torch', x=9240, y=1030}, {kind='torch', x=10100, y=1030}, {kind='torch', x=10700, y=560},
  {kind='candelabra', x=11080, y=520}, {kind='candelabra', x=11700, y=520}, {kind='candelabra', x=12420, y=520}, {kind='candelabra', x=13020, y=520},
  {kind='banner', x=11450, y=60, cloth='cloth2', w=80, h=230}, {kind='banner', x=12720, y=60, cloth='cloth2', w=80, h=230},
  {kind='torch', x=13300, y=320}, {kind='torch', x=13820, y=60}, {kind='torch', x=13300, y=-120},
  {kind='brazier', x=14420, y=-260}, {kind='brazier', x=16120, y=-260}, {kind='cross', x=15480, y=-260},
}
L.lights = {{x=8330, y=1040, r=260}, {x=9240, y=1040, r=260}, {x=10100, y=1040, r=300}, {x=10700, y=600, r=320}}
L.start = {x=180, y=520}
L.checkpoints = {
  {x=180, y=520}, {x=1320, y=520}, {x=2330, y=520}, {x=3760, y=520}, {x=5760, y=520}, {x=8120, y=1160, near=60}, {x=10020, y=1160, near=60},
  {x=11000, y=520, near=60}, {x=13420, y=520, near=60}, {x=13980, y=-260, near=60}, {x=14560, y=-260, near=60},
}
L.enemies = {
  {x=1240, y=520, kind='guard', zone='p1'}, {x=1800, y=520, kind='halberd', zone='p2'}, {x=2280, y=520, kind='guard', zone='p2'}, {x=2560, y=520, kind='archer', zone='p2'}, {x=2850, y=520, kind='guard', zone='p3'}, {x=3260, y=520, kind='halberd', zone='p3'}, {x=3420, y=520, kind='guard', zone='p3'},
  {x=4500, y=520, kind='guard', zone='re'}, {x=5100, y=520, kind='halberd', zone='re'}, {x=5420, y=520, kind='guard', zone='re'},
  {x=6500, y=520, kind='guard'}, {x=7300, y=520, kind='halberd'}, {x=6760, y=100, kind='guard'}, {x=7120, y=-30, kind='archer'},
  {x=8700, y=1160, kind='guard', watch=true, lamp=true, face=-1, minX=8480, maxX=8940},
  {x=9420, y=1160, kind='halberd', watch=true, lamp=true, face=1, minX=9240, maxX=9620},
  {x=14300, y=-260, kind='guard'},
  {x=15900, y=-260, kind='elite', sub='lesage', skin='bandolero2', hp=15, gmax=6, sc=1.06, nokill=true, minX=14780, maxX=16230, tag='LESAGE'},
}
L.door = {x=16350, y=3000}          -- no hay puerta: el final lo pone el guion

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(500, 480, 3, 60); row(1250, 480, 4, 70); row(2020, 330, 2, 60); row(2240, 480, 3, 70); row(2740, 330, 2, 60); row(3000, 190, 2, 60); row(3300, 480, 3, 60)
row(3900, 480, 4, 70); row(4580, 320, 2, 60); row(4840, 180, 2, 60); row(5980, 330, 3, 60); row(6300, 190, 3, 60); row(6640, 60, 3, 60); row(7000, -70, 3, 60); row(7360, -200, 4, 70)
row(8140, 640, 5, 0, 90); row(8500, 1120, 4, 70); row(9250, 1120, 4, 70); row(9380, 975, 2, 60); row(9900, 1120, 4, 70); row(10700, 990, 1, 0); row(10830, 860, 1, 0); row(10700, 730, 1, 0)
row(11200, 480, 4, 70); row(12800, 480, 4, 70); row(13700, 350, 2, 60); row(13350, 220, 2, 60); row(13700, 90, 2, 60); row(13350, -40, 2, 60); row(13700, -170, 2, 60); row(14250, -300, 4, 60)

L.hints = {
  {x=1960, y=300, txt='Sube al balcón: la soga del portillo cuelga más arriba'},
  {x=5860, y=300, txt='De estante en estante, hasta la mesa de arriba'},
  {x=8900, y=1060, txt='Fosas abiertas: salta'},
  {x=11560, y=400, txt='El mosquete de la horquilla se dispara con ESPADA. Tarda en cargarse'},
}
return L
