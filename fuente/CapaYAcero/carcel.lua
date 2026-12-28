-- Capítulo 7: La casa de los olvidados (el guion está en cap7.lua): la Cárcel Real de Sevilla. Los muros y suelos son
-- los del kit del palacio; cap7.lua pone detrás las paredes pintadas de cada estancia y las piezas de la cárcel.
-- Recorrido: la celda de olvido (0..560) -> los corredores de rejas, a oscuras (700..3600) -> el patio (3700..6200) ->
-- cocina y enfermería, a oscuras (6300..8600) -> escalera y tejado (8700..11200) -> el archivo (11300..12700) ->
-- escalera de bajada y el patio en pleno motín (13400..15400) -> Mondragón (15500..17300).
local L = {}
L.theme = 'carcel'
L.story = 'cap7'
L.soltura = true              -- movimientos de soltura.lua (2.60): barras de hierro sobre la ronda de la cocina, caer sobre un portero
L.heavy = true
L.stealth = true               -- porteros de ronda (watch) y velas que se apagan
L.outro = 'Continuará en el capítulo 8: Tres meses tarde'
L.bossName = 'GINÉS MONDRAGÓN, SOTALCAIDE'
L.width = 18000
L.killY = 1050
L.camMaxY = 130
L.camMinY = -330
L.camFeet = 530
L.dark = {{x0=0, x1=3600}, {x0=6300, x1=8600}}
L.darkAmb = 0.4
L.waveDrop = 150            -- bajo techo: los refuerzos no caen de tan alto
local function wall(x, up) return {x=x, y=-80, w=80, h=up and 180 or 480, kind='pwall'} end
local function gate(x, up, t) t.x, t.y, t.w, t.h, t.kind = x+20, up and 100 or 400, 40, 120, 'gate'; return t end
local TH = 'thug'
local function th(x, y, zone) return {x=x, y=y, kind='guard', sub=TH, zone=zone, tag='preso'} end

L.solids = {
  {x=-300, y=-900, w=300, h=2400, kind='pwall'},
  {x=0,    y=-700, w=18000, h=620, kind='ceil'},
  {x=0,    y=520, w=8900, h=700, kind='floor', name='f1'},
  -- 1. la celda de olvido: Bracamonte deja la reja mal cerrada
  wall(560), gate(560, false, {lever='c7_celda', name='g_celda'}),
  -- 2. los corredores de rejas: por abajo, de sombra en sombra entre los porteros; o por la galería de pago
  {x=1900, y=380, w=170, h=18, kind='ledge', oneway=true, name='paso'},
  {x=2160, y=240, w=1240, h=24, kind='ledge', name='galeria'},
  {x=2360, y=-80, w=80, h=200, kind='pwall'},
  {x=2380, y=120, w=40, h=120, kind='gate', lever='c7_pay1', name='g_pay1'},
  wall(3600),
  -- 3. el patio de la fuente: los presos comprados, o lo que cobran los Cordero por mirar a otro lado
  {x=4940, y=340, w=170, h=18, kind='ledge', oneway=true},
  wall(6200), gate(6200, false, {lever='c7_pa', name='g_pa'}),
  -- 4. cocina y enfermería: el portero mayor
  wall(8600), gate(8600, false, {zone='co', name='g_co'}),
  -- 5. escalera, tejado y archivo
  {x=8900, y=440, w=200, h=700, kind='floor', name='e1'},
  {x=9100, y=360, w=200, h=780, kind='floor', name='e2'},
  {x=9300, y=290, w=200, h=850, kind='floor', name='e3'},
  {x=9500, y=220, w=3300, h=900, kind='floor', name='f2'},
  {x=10040, y=70, w=170, h=18, kind='ledge', oneway=true, name='enfrente'},
  {x=10460, y=80, w=170, h=18, kind='ledge', oneway=true},
  wall(11200, true), gate(11200, true, {zone='te', name='g_te', wave={{x=10700, y=220, kind='guard'}, {x=11000, y=220, kind='guard'}}, wave2={{x=10600, y=220, kind='halberd'}, {x=10900, y=220, kind='guard'}, {x=11100, y=220, kind='guard'}}}),
  {x=11940, y=90, w=170, h=18, kind='ledge', oneway=true, name='estante'},
  wall(12700, true), gate(12700, true, {zone='ar', name='g_libros', wave={{x=12250, y=220, kind='guard'}, {x=12500, y=220, kind='halberd'}}, wave2={{x=12300, y=220, kind='guard'}, {x=12550, y=220, kind='guard'}}}),
  {x=12800, y=290, w=200, h=850, kind='floor'},
  {x=13000, y=360, w=200, h=780, kind='floor'},
  {x=13200, y=440, w=200, h=700, kind='floor'},
  {x=13400, y=520, w=4600, h=700, kind='floor', name='f3'},
  -- 6. el patio en pleno motín
  wall(15400), gate(15400, false, {zone='mo', name='g_mo',
    wave={{x=14700, y=520, kind='guard'}, {x=15000, y=520, kind='halberd'}}, wave2={{x=14600, y=520, kind='guard'}, {x=14900, y=520, kind='guard'}, {x=15200, y=520, kind='halberd'}}}),
  -- 7. Mondragón y su caja
  wall(17300), gate(17300, false, {lever='c7_mon', name='g_mon'}),
  {x=18000, y=-900, w=300, h=2400, kind='pwall'},
}

-- barras de hierro del techo de la cocina: se pasa colgado por encima de la ronda
L.bars = {{x=6880, y=290, rigid=true, piece='iron'}, {x=7190, y=290, rigid=true, piece='iron'}, {x=7500, y=290, rigid=true, piece='iron'}, {x=7810, y=290, rigid=true, piece='iron'}}

-- velas (candle): se apagan de un tajo; cap7.lua las dibuja y dice qué alumbran
L.levers = {
  {x=1250, y=470, id='k1', candle=true}, {x=2650, y=470, id='k2', candle=true}, {x=3200, y=470, id='k3', candle=true},
  {x=7000, y=470, id='k4', candle=true}, {x=7700, y=470, id='k5', candle=true},
}

L.props = {
  {kind='torch', x=646, y=300}, {kind='torch', x=3686, y=300}, {kind='candelabra', x=3900, y=520}, {kind='candelabra', x=4500, y=520},
  {kind='candelabra', x=5300, y=520}, {kind='candelabra', x=6050, y=520},
  {kind='torch', x=6286, y=300}, {kind='torch', x=8686, y=300}, {kind='candelabra', x=9700, y=220}, {kind='candelabra', x=10900, y=220},
  {kind='torch', x=11286, y=20}, {kind='candelabra', x=11600, y=220}, {kind='candelabra', x=12500, y=220}, {kind='torch', x=12786, y=20},
  {kind='candelabra', x=13600, y=520}, {kind='candelabra', x=14400, y=520},
  {kind='torch', x=15486, y=300}, {kind='candelabra', x=15900, y=520}, {kind='candelabra', x=16900, y=520}, {kind='torch', x=17386, y=300},
}

L.start = {x=160, y=520}
L.checkpoints = {
  {x=160,  y=520},
  {x=760,  y=520},
  {x=3720, y=520},
  {x=6320, y=520},
  {x=9000, y=440},
  {x=9600, y=220},
  {x=11320, y=220},
  {x=12600, y=220},
  {x=13500, y=520},
  {x=15520, y=520},
}
L.enemies = {
  -- porteros de ronda (watch): van y vienen con su farol
  {x=1300, y=520, kind='guard', watch=true, lamp=true, face=-1, minX=1000, maxX=1600, tag='portero'},
  {x=2600, y=520, kind='guard', watch=true, lamp=true, face=1, minX=2300, maxX=2900, tag='portero'},
  {x=3250, y=520, kind='halberd', watch=true, lamp=true, face=-1, minX=3000, maxX=3480, tag='portero'},
  -- el patio: presos comprados
  th(4600, 520, 'pa'), th(5100, 520, 'pa'), th(5600, 520, 'pa'),
  -- la cocina: el portero mayor. De frente no se le tumba
  {x=7500, y=520, kind='guard', sub='club', zone='co', hp=10, gmax=6, sc=1.25, watch=true, lamp=true, face=-1, minX=6900, maxX=8200, tag='portero mayor'},
  -- el tejado, ya con espada
  {x=10250, y=220, kind='guard', zone='te'}, {x=10545, y=80, kind='archer', zone='te'}, {x=10850, y=220, kind='halberd', zone='te'},
  -- el archivo
  {x=11700, y=220, kind='guard', zone='ar'}, {x=12350, y=220, kind='halberd', zone='ar'},
  -- el patio en pleno motín: los porteros
  {x=13900, y=520, kind='guard', zone='mo'}, {x=14300, y=520, kind='halberd', zone='mo'}, {x=14700, y=520, kind='guard', zone='mo'},
  -- Mondragón: carga con la caja; solo se le hiere cuando la suelta
  {x=16800, y=520, kind='elite', sub='mondragon', skin='thug', sc=1.3, hp=16, gmax=6, nokill=true, minX=15560, maxX=17240, tag='MONDRAGÓN'},
}
L.door = {x=17700, y=520}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(260, 480, 3, 60); row(760, 480, 4, 60); row(1400, 480, 3, 70); row(1930, 340, 2, 60); row(2500, 200, 8, 100); row(2450, 480, 3, 70); row(3050, 480, 3, 70)
row(3760, 480, 4, 60); row(4300, 480, 4, 70); row(4970, 300, 2, 60); row(5750, 480, 4, 70)
row(6400, 480, 3, 70); row(7200, 480, 3, 70); row(8000, 480, 3, 70); row(8960, 400, 2, 60); row(9160, 320, 2, 60); row(9360, 250, 2, 60)
row(9650, 180, 4, 70); row(10490, 40, 2, 60); row(11000, 180, 2, 60); row(11400, 180, 4, 70); row(12200, 180, 4, 70)
row(12850, 250, 2, 60); row(13050, 320, 2, 60); row(13250, 400, 2, 60); row(13600, 480, 4, 70); row(15600, 480, 4, 70); row(17400, 480, 3, 60)

L.hints = {
  {x=6560, y=340, txt='Salta a la barra de hierro: Montiel se cuelga solo y pasa por encima de la ronda.\nSALTO para lanzarte a la siguiente; si caes sobre un portero, lo derribas'},
}
return L
