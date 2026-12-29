-- Capítulo 7: La casa de los olvidados (el guion está en cap7.lua): la Cárcel Real de Sevilla. Los muros y suelos son
-- los del kit del palacio; cap7.lua pone detrás las paredes pintadas de cada estancia y las piezas de la cárcel.
-- Recorrido (2.70, alargado con la fuga): la celda de olvido (0..560) -> los corredores de rejas, a oscuras (700..3600) -> el patio
-- (3700..6200) -> cocina y enfermería, a oscuras (6300..8600) -> los patinillos, trepando entre muros (9180..11500) -> el patio de los
-- locos, por la cornisa y los barrotes (11500..13600) -> la sala de las llaves (13600..17000) -> la persecución (17100..23200) ->
-- escalera y tejado (23600..25900) -> el archivo (26000..27400) -> los tejados de la cárcel (27480..33000) -> el patio en pleno motín
-- (33000..35000) -> las tres celdas (35080..38000) -> Mondragón (38100..39900).
local L = {}
L.theme = 'carcel'
L.story = 'cap7'
L.soltura = true              -- movimientos de soltura.lua (2.60): barras de hierro sobre la ronda de la cocina, caer sobre un portero
L.heavy = true
L.stealth = true               -- porteros de ronda (watch) y velas que se apagan
L.outro = 'Continuará en el capítulo 8: Tres meses tarde'
L.bossName = 'GINÉS MONDRAGÓN, SOTALCAIDE'
L.width = 40600
L.killY = 1050
L.camMaxY = 130
L.camMinY = -1700
L.camFeet = 530
L.dark = {{x0=0, x1=3600}, {x0=6300, x1=9120}, {x0=9440, x1=10700}, {x0=13700, x1=16960}}
L.darkAmb = 0.4
L.waveDrop = 150            -- bajo techo: los refuerzos no caen de tan alto
local function wall(x, up) return {x=x, y=-80, w=80, h=up and 180 or 480, kind='pwall'} end
local function gate(x, up, t) t.x, t.y, t.w, t.h, t.kind = x+20, up and 100 or 400, 40, 120, 'gate'; return t end
local TH = 'thug'
local function th(x, y, zone) return {x=x, y=y, kind='guard', sub=TH, zone=zone, tag='preso'} end

L.solids = {
  {x=-300, y=-900, w=300, h=2400, kind='pwall'},
  {x=0,    y=-700, w=9180, h=620, kind='ceil'},
  {x=0,    y=520, w=23600, h=700, kind='floor', name='f1'},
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
  -- 4b. la fuga (2.70). Los patinillos: se trepa saltando de muro a muro
  {x=9180, y=-1100, w=80, h=1480, kind='pwall'},
  {x=9440, y=20, w=1460, h=500, kind='floor', name='u1'},
  {x=9260, y=-1000, w=1380, h=700, kind='ceil'},
  {x=10640, y=-1700, w=80, h=1580, kind='pwall'},
  {x=10900, y=-440, w=600, h=960, kind='floor', name='u2'},
  {x=10720, y=-1700, w=780, h=700, kind='ceil'}, {x=11500, y=-1700, w=2100, h=700, kind='none'},     -- el patio de los locos está a cielo abierto
  -- el patio de los locos: cornisa y barrotes por arriba; quien cae sube por las tablas del fondo
  {x=12180, y=-440, w=240, h=24, kind='ledge', oneway=true, name='q1'},
  {x=13420, y=385, w=150, h=18, kind='ledge', oneway=true, name='l1'}, {x=13170, y=250, w=150, h=18, kind='ledge', oneway=true, name='l2'},
  {x=13420, y=115, w=150, h=18, kind='ledge', oneway=true, name='l3'}, {x=13170, y=-20, w=150, h=18, kind='ledge', oneway=true, name='l4'},
  {x=13420, y=-155, w=150, h=18, kind='ledge', oneway=true, name='l5'},
  -- la sala de las llaves
  {x=13600, y=-300, w=5100, h=820, kind='floor', name='h1'},
  {x=13600, y=-1700, w=5100, h=800, kind='ceil'},
  {x=14200, y=-440, w=170, h=18, kind='ledge', oneway=true, name='a1'},
  {x=14420, y=-560, w=520, h=14, kind='none', beam=true, oneway=true, name='viga'},
  {x=15400, y=-900, w=80, h=460, kind='pwall'}, {x=15660, y=-900, w=80, h=460, kind='pwall'},
  {x=16500, y=-440, w=170, h=18, kind='ledge', oneway=true, name='b1'}, {x=16740, y=-570, w=170, h=18, kind='ledge', oneway=true, name='b2'},
  {x=16500, y=-700, w=170, h=18, kind='ledge', oneway=true, name='b3'},
  {x=17000, y=-900, w=80, h=480, kind='pwall'}, {x=17020, y=-420, w=40, h=120, kind='gate', lever='c7_llaves', name='g_llaves'},
  -- la persecución: cajas que se saltan solas, barrotes, soga y tirolina
  {x=17650, y=-350, w=64, h=50, kind='none', crate=true}, {x=18060, y=-354, w=64, h=54, kind='none', crate=true}, {x=18380, y=-350, w=130, h=50, kind='none', crate=true},
  {x=18700, y=-1700, w=4900, h=700, kind='ceil'},
  {x=19560, y=-200, w=940, h=24, kind='ledge', name='ch2'}, {x=19960, y=-250, w=64, h=50, kind='none', crate=true},
  {x=21350, y=-60, w=660, h=24, kind='ledge', name='ch3'}, {x=21640, y=-112, w=64, h=52, kind='none', crate=true},
  {x=19300, y=468, w=64, h=52, kind='none', crate=true}, {x=20300, y=470, w=130, h=50, kind='none', crate=true}, {x=21500, y=468, w=64, h=52, kind='none', crate=true},
  {x=23200, y=-1000, w=80, h=1400, kind='pwall'}, {x=23220, y=400, w=40, h=120, kind='gate', timed=true, lever='c7_paso', name='g_fuga'},
  {x=23600, y=-1700, w=3880, h=1620, kind='ceil'},
  -- 5. escalera, tejado y archivo
  {x=23600, y=440, w=200, h=700, kind='floor', name='e1'},
  {x=23800, y=360, w=200, h=780, kind='floor', name='e2'},
  {x=24000, y=290, w=200, h=850, kind='floor', name='e3'},
  {x=24200, y=220, w=3280, h=900, kind='floor', name='f2'}, {x=27480, y=220, w=820, h=900, kind='roof', wall='plaster1', name='f2b'},
  {x=24740, y=70, w=170, h=18, kind='ledge', oneway=true, name='enfrente'},
  {x=25160, y=80, w=170, h=18, kind='ledge', oneway=true, name='tirador'},
  wall(25900, true), gate(25900, true, {zone='te', name='g_te', wave={{x=25400, y=220, kind='guard'}, {x=25700, y=220, kind='guard'}}, wave2={{x=25300, y=220, kind='halberd'}, {x=25600, y=220, kind='guard'}, {x=25800, y=220, kind='guard'}}}),
  {x=26640, y=90, w=170, h=18, kind='ledge', oneway=true, name='estante'},
  wall(27400, true), gate(27400, true, {zone='ar', name='g_libros', wave={{x=26950, y=220, kind='guard'}, {x=27200, y=220, kind='halberd'}}, wave2={{x=27000, y=220, kind='guard'}, {x=27250, y=220, kind='guard'}}}),
  {x=33000, y=520, w=7600, h=700, kind='floor', name='f3'},
  -- 5b. los tejados de la cárcel (2.70), ya con espada: sogas, toldos, cornisa y una tirolina hasta el patio
  {x=29180, y=180, w=860, h=900, kind='roof', wall='brick', name='r2'},
  {x=30900, y=160, w=820, h=920, kind='roof', wall='plaster2', name='r3'},
  {x=31560, y=-220, w=80, h=260, kind='tower', wall='brick'}, {x=31560, y=-900, w=80, h=680, kind='none'}, {x=31580, y=40, w=40, h=120, kind='gate', zone='tj', name='g_tj', wave={{x=31100, y=160, kind='guard'}, {x=31350, y=160, kind='halberd'}}},
  {x=32390, y=160, w=610, h=920, kind='roof', wall='plaster1', name='r4'},
  -- 6. el patio en pleno motín
  wall(35000), gate(35000, false, {zone='mo', name='g_mo',
    wave={{x=34300, y=520, kind='guard'}, {x=34600, y=520, kind='halberd'}}, wave2={{x=34200, y=520, kind='guard'}, {x=34500, y=520, kind='guard'}, {x=34800, y=520, kind='halberd'}}}),
  -- 6b. las tres celdas (2.70): cada una que se abre echa a sus presos encima de los porteros
  {x=35080, y=-700, w=3000, h=620, kind='ceil'},
  wall(38000), gate(38000, false, {lever='c7_cel', name='g_cel'}),
  -- 7. Mondragón y su caja
  wall(39900), gate(39900, false, {lever='c7_mon', name='g_mon'}),
  {x=38080, y=-700, w=2520, h=620, kind='ceil'},
  {x=40600, y=-900, w=300, h=2400, kind='pwall'},
}

-- barras de hierro del techo de la cocina: se pasa colgado por encima de la ronda
L.bars = {{x=6880, y=290, rigid=true, piece='iron'}, {x=7190, y=290, rigid=true, piece='iron'}, {x=7500, y=290, rigid=true, piece='iron'}, {x=7810, y=290, rigid=true, piece='iron'},
  {x=12690, y=-690, rigid=true, piece='iron'}, {x=13010, y=-690, rigid=true, piece='iron'}, {x=13330, y=-670, rigid=true, piece='iron'},      -- el patio de los locos
  {x=18970, y=-550, rigid=true, piece='iron'}, {x=19290, y=-540, rigid=true, piece='iron'},                                                 -- la persecución
  {x=20780, y=-430, ring=true}, {x=21110, y=-410, ring=true},
  {x=28600, y=-20}, {x=28930, y=-40}}                                                                                                    -- los tejados
L.cornisas = {{11525, 12235, -630, stone=true}, {31745, 32440, -30, stone=true}}
L.tiros = {{22020, -250, 22920, 300, b0=-60, b1=520}, {33012, -30, 33660, 330, b0=160, b1=520}}
L.toldos = {{x=30120, y=400, w=220}, {x=30540, y=400, w=220}}
L.maromas = {{a={28260, -210}, b={29230, -260}, bars={12, 13}}}
L.keys = {{id='c7_ll1', x=14890, y=-600}, {id='c7_ll2', x=15570, y=-770}, {id='c7_ll3', x=16585, y=-742}}
L.cells = {35518, 36378, 37778}
-- casas del fondo (2.73): de ellas salen la maroma de los tejados y la cornisa
L.casas7 = {{x=28030, y=-330, w=250}, {x=29215, y=-380, w=300}, {x=31690, y=-230, w=800}, {x=30030, y=250, w=880}}

-- velas (candle): se apagan de un tajo; cap7.lua las dibuja y dice qué alumbran
L.levers = {
  {x=1250, y=470, id='k1', candle=true}, {x=2650, y=470, id='k2', candle=true}, {x=3200, y=470, id='k3', candle=true},
  {x=7000, y=470, id='k4', candle=true}, {x=7700, y=470, id='k5', candle=true},
  {x=10250, y=-30, id='k6', candle=true}, {x=14050, y=-350, id='k7', candle=true}, {x=15200, y=-350, id='k8', candle=true}, {x=16250, y=-350, id='k9', candle=true},
  {x=35690, y=450, id='c7_cel1', cell=1}, {x=36550, y=450, id='c7_cel2', cell=2}, {x=37606, y=450, id='c7_cel3', cell=3},
}

L.props = {
  {kind='torch', x=646, y=300}, {kind='torch', x=3686, y=300}, {kind='candelabra', x=3900, y=520}, {kind='candelabra', x=4500, y=520},
  {kind='candelabra', x=5300, y=520}, {kind='candelabra', x=6050, y=520},
  {kind='torch', x=6286, y=300}, {kind='torch', x=23386, y=300}, {kind='candelabra', x=24400, y=220}, {kind='candelabra', x=25600, y=220},
  {kind='torch', x=25986, y=20}, {kind='candelabra', x=26300, y=220}, {kind='candelabra', x=27200, y=220}, {kind='torch', x=27486, y=20},
  {kind='candelabra', x=33200, y=520}, {kind='candelabra', x=34000, y=520},
  {kind='torch', x=38086, y=300}, {kind='candelabra', x=38500, y=520}, {kind='candelabra', x=39500, y=520}, {kind='torch', x=39986, y=300},
}

L.start = {x=160, y=520}
L.checkpoints = {
  {x=160,  y=520},
  {x=760,  y=520},
  {x=3720, y=520},
  {x=6320, y=520},
  {x=8760, y=520},
  {x=9560, y=20},
  {x=11060, y=-440},
  {x=13680, y=-300},
  {x=17140, y=-300},
  {x=23400, y=520},
  {x=23700, y=440},
  {x=24300, y=220},
  {x=26020, y=220},
  {x=27300, y=220},
  {x=27620, y=220},
  {x=29260, y=180},
  {x=30980, y=160},
  {x=32480, y=160},
  {x=33760, y=520},
  {x=35200, y=520},
  {x=38120, y=520},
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
  -- la fuga (2.70): rondas en los patinillos y en la sala de las llaves, y los locos del patio
  {x=10050, y=20, kind='guard', watch=true, lamp=true, face=-1, minX=9800, maxX=10560, tag='portero'},
  th(12500, 520), th(12900, 520), th(12100, 520),
  {x=14350, y=-300, kind='guard', watch=true, lamp=true, face=-1, minX=13980, maxX=14760, tag='portero'},
  {x=15400, y=-300, kind='halberd', watch=true, lamp=true, face=1, minX=15020, maxX=15880, tag='portero'},
  {x=16500, y=-300, kind='guard', watch=true, lamp=true, face=-1, minX=16150, maxX=16880, tag='portero'},
  {x=20300, y=-200, kind='guard', tag='portero', minX=20100, maxX=20460},
  -- los tejados de la cárcel
  {x=28050, y=220, kind='guard', minX=27700, maxX=28260},
  {x=29480, y=180, kind='guard', minX=29220, maxX=30000}, {x=29850, y=180, kind='halberd', minX=29220, maxX=30000},
  {x=31050, y=160, kind='guard', zone='tj', minX=30940, maxX=31540}, {x=31400, y=160, kind='archer', zone='tj', minX=30940, maxX=31540},
  {x=32700, y=160, kind='guard', minX=32430, maxX=32960},
  -- el tejado, ya con espada
  {x=24950, y=220, kind='guard', zone='te'}, {x=25245, y=80, kind='archer', zone='te'}, {x=25550, y=220, kind='halberd', zone='te'},
  -- el archivo
  {x=26400, y=220, kind='guard', zone='ar'}, {x=27050, y=220, kind='halberd', zone='ar'},
  -- el patio en pleno motín: los porteros
  {x=34150, y=520, kind='guard', zone='mo'}, {x=34450, y=520, kind='halberd', zone='mo'}, {x=34750, y=520, kind='guard', zone='mo'},
  -- Mondragón: carga con la caja; solo se le hiere cuando la suelta
  {x=39400, y=520, kind='elite', sub='mondragon', skin='thug', sc=1.3, hp=16, gmax=6, nokill=true, minX=38160, maxX=39840, tag='MONDRAGÓN'},
}
L.door = {x=40300, y=520}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(260, 480, 3, 60); row(760, 480, 4, 60); row(1400, 480, 3, 70); row(1930, 340, 2, 60); row(2500, 200, 8, 100); row(2450, 480, 3, 70); row(3050, 480, 3, 70)
row(3760, 480, 4, 60); row(4300, 480, 4, 70); row(4970, 300, 2, 60); row(5750, 480, 4, 70)
row(6400, 480, 3, 70); row(7200, 480, 3, 70); row(8000, 480, 3, 70); row(23660, 400, 2, 60); row(23860, 320, 2, 60); row(24060, 250, 2, 60)
row(24350, 180, 4, 70); row(25190, 40, 2, 60); row(25700, 180, 2, 60); row(26100, 180, 4, 70); row(26900, 180, 4, 70)
row(33200, 480, 4, 70); row(38200, 480, 4, 70); row(40000, 480, 3, 60)

row(9640, -20, 5, 70); row(11000, -480, 4, 70); row(11640, -560, 5, 110); row(12240, -480, 2, 60); row(12690, -600, 3, 320); row(13480, 345, 1, 60)
row(14520, -610, 4, 80); row(15570, -500, 3, 0, -80); row(16800, -610, 1, 60); row(17250, -340, 4, 90); row(18970, -470, 2, 320); row(19620, -240, 3, 80); row(20780, -350, 2, 330)
row(21400, -100, 3, 80); row(22200, -100, 6, 110, 66); row(27700, 180, 4, 80); row(28600, 60, 2, 330); row(29300, 140, 4, 80); row(30230, 280, 2, 420, 0); row(31000, 120, 4, 80)
row(31850, 50, 5, 110); row(32500, 120, 4, 80); row(33200, 100, 7, 120, 40); row(35300, 480, 4, 70); row(36900, 480, 4, 70)
L.hints = {
  {x=9000, y=520, txt='El patinillo: salta contra un muro y, al tocarlo, SALTO otra vez hacia el otro'},
  {x=11200, y=-440, txt='Salta a la cornisa y crúzala colgado, mano sobre mano. Al final, los barrotes'},
  {x=30000, y=180, txt='Déjate caer sobre los toldos: te devuelven hacia arriba'},
  {x=6560, y=340, txt='Salta a la barra de hierro: Montiel se cuelga solo y pasa por encima de la ronda.\nSALTO para lanzarte a la siguiente; si caes sobre un portero, lo derribas'},
}
return L
