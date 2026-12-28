-- Capítulo 3: El Alcázar duerme (el guion está en cap3.lua). BORRADOR: recorrido y mecánicas con las piezas del palacio
-- que ya existían; los personajes nuevos (Vogel, tudescos, Inés, el pintor) son figuras provisionales con rótulo.
-- Recorrido: sótanos y cocinas (-6000..-4040) -> galería de los retratos (-3960..-1540) -> obrador del pintor (-1460..-160) ->
-- las salas del consejero (0..4700, las del antiguo Acto III) -> escalinata y planta noble -> archivo de la cifra (6700..7300) ->
-- rellano de Vogel (7340..8240) -> escalera de bajada -> la huida por la planta baja (8900..12000).
local L = {}
L.theme = 'alcazar'
L.story = 'cap3'
L.soltura = true              -- movimientos de soltura.lua (2.58): cornisa sobre la ronda, tapiz del obrador, caer sobre un centinela
L.heavy = true                 -- golpe fuerte (capítulo 2)
L.stealth = true               -- centinelas de ronda (watch) y velas que se apagan
L.outro = 'Continuará en el capítulo 4: La tarasca'
L.bossName = 'EL SARGENTO VOGEL'
L.width = 12000
L.killY = 1050
L.camMaxY = 130
L.camMinY = -330
L.camFeet = 530
local D = 6000                 -- lo nuevo queda a la izquierda del origen: las salas antiguas no cambian de sitio
L.camMinX = -D
-- penumbra: el palacio duerme. Solo alumbran las velas encendidas y los faroles de la ronda
L.dark = {{x0=-D, x1=-170}}
L.darkAmb = 0.4
L.lights = {{x=-1000, y=380, r=380}, {x=-520, y=380, r=380}}     -- el obrador del pintor, siempre con luz
-- kind: floor (mármol), pwall (muro interior), ceil (artesonado), ledge (balconada; oneway),
--       chandelier (lámpara de araña; oneway, move = vaivén), gate (lever = palanca que la abre, o zone)
L.solids = {
  {x=-D-300, y=-900, w=300, h=2400, kind='pwall'},
  {x=-D,   y=-700, w=D+12000, h=620, kind='ceil'},
  {x=-D,   y=520, w=D+4700, h=700, kind='floor', name='f1'},
  -- 1. sótanos y cocinas: dos centinelas y dos velas para aprender
  {x=-4040, y=-80, w=80, h=480, kind='pwall'},
  -- 2. galería de los retratos: por el suelo, de sombra en sombra; o por las cornisas, donde no miran
  {x=-3720, y=340, w=420, h=18, kind='ledge', oneway=true},
  {x=-3180, y=200, w=220, h=18, kind='ledge', oneway=true, name='cornisa'},   -- la más alta: primer nombre
  -- (aquí hay ahora una cornisa de la que se cuelga: L.cornisas)
  {x=-2160, y=340, w=420, h=18, kind='ledge', oneway=true},
  {x=-1540, y=-80, w=80, h=480, kind='pwall'},
  -- 3. el obrador del pintor: la tarima donde se posa y, arriba, el andamio de los lienzos
  {x=-640, y=340, w=170, h=18, kind='ledge', oneway=true},
  {x=-420, y=210, w=170, h=18, kind='ledge', oneway=true, name='andamio'},    -- segundo nombre
  {x=-120, y=-80, w=80, h=480, kind='pwall'},
  {x=-100, y=400, w=40, h=120, kind='gate', lever='pintor_ok', name='g_pin'},
  -- sala 1: la palanca está alta; se llega por la balconada y la lámpara
  {x=480,  y=400, w=160, h=18, kind='ledge', oneway=true, name='l1'},
  {x=760,  y=330, w=140, h=14, kind='chandelier', oneway=true, move={dx=250, dy=0, T=4.6}, name='c1'},
  {x=1380, y=-80, w=80,  h=480, kind='pwall'},
  {x=1400, y=400, w=40,  h=120, kind='gate', lever='a', name='g1'},
  -- sala 2: galería alta
  {x=1700, y=370, w=140, h=14, kind='chandelier', oneway=true, move={dx=180, dy=0, T=4.2}, name='c2'},
  {x=2200, y=220, w=780, h=24, kind='ledge', oneway=true, name='gal'},
  {x=2980, y=-80, w=80,  h=480, kind='pwall'},
  {x=3000, y=400, w=40,  h=120, kind='gate', zone='p2', name='g2'},
  -- sala 3: suelo de púas, se cruza de lámpara en lámpara
  {x=3420, y=380, w=140, h=14, kind='chandelier', oneway=true, move={dx=120, dy=0, T=3.8}, name='c4'},
  {x=3740, y=380, w=140, h=14, kind='chandelier', oneway=true, move={dx=120, dy=0, T=3.8, ph=0.5}, name='c5'},
  {x=4050, y=380, w=140, h=14, kind='chandelier', oneway=true, move={dx=100, dy=0, T=3.4, ph=0.2}, name='c6'},
  -- escalinata y planta noble
  {x=4700, y=440, w=200, h=700, kind='floor', name='e1'},
  {x=4900, y=360, w=200, h=780, kind='floor', name='e2'},
  {x=5100, y=290, w=200, h=850, kind='floor', name='e3'},
  {x=5300, y=220, w=3000, h=900, kind='floor', name='f2'},
  {x=6580, y=-80, w=80,  h=180, kind='pwall'},
  {x=6600, y=100, w=40,  h=120, kind='gate', lever='losa', timed=true, name='g3'},
  -- 5. el archivo de la cifra: la reja no se abre hasta que cae la guardia que acude a la alarma
  {x=6780, y=90, w=160, h=18, kind='ledge', oneway=true, name='estante'},      -- cuarto nombre
  {x=7280, y=-80, w=80, h=180, kind='pwall'},
  {x=7300, y=100, w=40, h=120, kind='gate', lever='arch_ok', name='g_arch'},
  -- 6. el rellano de Vogel y la escalera de bajada
  {x=8220, y=-80, w=80, h=180, kind='pwall'},
  {x=8240, y=100, w=40, h=120, kind='gate', lever='vogel_ok', name='g_vogel'},
  {x=8300, y=290, w=200, h=850, kind='floor'},
  {x=8500, y=360, w=200, h=780, kind='floor'},
  {x=8700, y=440, w=200, h=700, kind='floor'},
  {x=8900, y=520, w=3100, h=700, kind='floor', name='f3'},
  -- 7. la huida por la planta baja: ya saben que estás dentro. Guardia, cuchillas y la última reja
  {x=9980, y=-80, w=80, h=480, kind='pwall'},
  {x=10000, y=400, w=40, h=120, kind='gate', zone='hu1', name='g_hu1'},
  {x=10840, y=340, w=260, h=18, kind='ledge', oneway=true, name='tribuna'},
  {x=11480, y=-80, w=80, h=480, kind='pwall'},
  {x=11500, y=400, w=40, h=120, kind='gate', zone='hu2', name='g_hu2'},
  {x=12000, y=-900, w=300, h=2400, kind='pwall'},
}

L.cornisas = {{-2900, -2420, 160, stone=true}}                        -- sobre la ronda de la galería
L.tapices = {{x=-245, y=190, w=110, h=330}}              -- del andamio del pintor al suelo

L.hazards = {
  {x=3350, y=496, w=900, h=24},
}

-- palancas: se accionan de un tajo. Cada una abre la reja que lleva su "lever"
L.levers = {
  {x=1215, y=292, id='a'},
  -- velas (candle): se apagan de un tajo; cap3.lua las dibuja y dice qué alumbran
  {x=-5480, y=470, id='v1', candle=true}, {x=-4620, y=470, id='v2', candle=true},
  {x=-3500, y=470, id='v3', candle=true}, {x=-2640, y=470, id='v4', candle=true}, {x=-1900, y=470, id='v5', candle=true},
}

-- trampas: pendulum (cuchilla que barre; T = periodo) y darts (saetera; dir = hacia dónde tira)
L.traps = {
  {kind='pendulum', x=4520, y=290, len=200, T=3.0},
  {kind='pendulum', x=5520, y=-10, len=200, T=3.0, ph=0.4},
  {kind='darts', x=3074, y=478, dir=1, T=2.4},
  {kind='pendulum', x=10300, y=290, len=200, T=2.8},
  {kind='pendulum', x=10620, y=290, len=200, T=2.8, ph=0.5},
}

-- losas de presión: al pisarlas abren un rato la reja que lleva su id
L.plates = {
  {x=6180, y=220, w=70, id='losa', time=4},
}

L.props = {
  {kind='candelabra', x=260, y=520}, {kind='armor', x=1000, y=520}, {kind='candelabra', x=1560, y=520},
  {kind='armor', x=1900, y=520}, {kind='armor', x=2500, y=520}, {kind='candelabra', x=2880, y=520},
  {kind='candelabra', x=3200, y=520}, {kind='candelabra', x=4450, y=520}, {kind='armor', x=4560, y=520},
  {kind='candelabra', x=5400, y=220}, {kind='armor', x=5560, y=220}, {kind='candelabra', x=6480, y=220},
  {kind='candelabra', x=6740, y=220},
  {kind='banner', x=330, y=150, cloth='cloth1', w=70, h=190}, {kind='banner', x=1620, y=120, cloth='cloth3', w=70, h=190},
  {kind='banner', x=3140, y=120, cloth='cloth1', w=70, h=190}, {kind='banner', x=4380, y=120, cloth='cloth4', w=70, h=190},
  {kind='banner', x=6050, y=-50, cloth='cloth1', w=70, h=170}, {kind='banner', x=6300, y=-50, cloth='cloth3', w=70, h=170},
  
  {kind='armor', x=-3000, y=520},
  {kind='armor', x=-1700, y=520}, {kind='candelabra', x=-1300, y=520}, {kind='candelabra', x=-300, y=520},
  {kind='candelabra', x=7200, y=220}, {kind='armor', x=7600, y=220}, {kind='candelabra', x=8100, y=220}, {kind='candelabra', x=9100, y=520}, {kind='banner', x=9300, y=150, cloth='cloth3', w=70, h=190}, {kind='candelabra', x=10100, y=520},
  {kind='armor', x=10800, y=520}, {kind='banner', x=11250, y=150, cloth='cloth1', w=70, h=190}, {kind='candelabra', x=11620, y=520}, {kind='torch', x=10066, y=300}, {kind='torch', x=11566, y=300},
  {kind='torch', x=1466, y=300}, {kind='torch', x=3066, y=300}, {kind='torch', x=6666, y=20},
}

L.start = {x=160-D, y=520}
L.checkpoints = {
  {x=160-D, y=520},
  {x=-3900, y=520},
  {x=-1420, y=520},
  {x=160,  y=520},
  {x=1560, y=520},
  {x=3150, y=520},
  {x=4420, y=520},
  {x=5380, y=220},
  {x=6700, y=220},
  {x=7420, y=220},
  {x=9000, y=520},
  {x=10120, y=520},
  {x=11560, y=520},
}
L.enemies = {
  -- centinelas de ronda (watch): van y vienen entre minX y maxX con su farol
  {x=-5000, y=520, kind='guard', watch=true, lamp=true, face=-1, minX=-5300, maxX=-4800},
  {x=-4400, y=520, kind='guard', watch=true, lamp=true, face=-1, minX=-4560, maxX=-4150},
  {x=-3500, y=520, kind='halberd', watch=true, lamp=true, face=-1, minX=-3800, maxX=-3100},
  {x=-2600, y=520, kind='guard', watch=true, lamp=true, face=1, minX=-2950, maxX=-2250},
  {x=-1900, y=520, kind='halberd', watch=true, lamp=true, face=-1, minX=-2150, maxX=-1650},
  {x=9500, y=520, kind='halberd', zone='hu1'}, {x=9750, y=520, kind='guard', zone='hu1'}, {x=9880, y=520, kind='halberd', zone='hu1'},
  {x=10970, y=340, kind='archer'},
  {x=11150, y=520, kind='guard', zone='hu2'}, {x=11330, y=520, kind='halberd', zone='hu2'}, {x=11420, y=520, kind='guard', zone='hu2'},
  {x=7950, y=220, kind='halberd', sub='vogel', hp=14, gmax=4, sc=1.3, label='VOGEL', skin='vogel', nokill=true, minX=7400, maxX=8190},
  {x=760,  y=520, kind='guard'},
  {x=2100, y=520, kind='halberd', zone='p2'},
  {x=2620, y=520, kind='guard', zone='p2'},
  {x=2720, y=220, kind='archer'},
  {x=5820, y=220, kind='halberd'},
  {x=6120, y=220, kind='guard'},
  {x=6400, y=220, kind='archer'},
}
L.door = {x=11800, y=520}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(300-D, 480, 3, 60); row(-5200, 480, 4, 70); row(-4500, 480, 3, 70)
row(-3680, 300, 5, 80); row(-3150, 160, 3, 70); row(-2840, 215, 6, 76); row(-2120, 300, 5, 80); row(-3300, 480, 3, 70); row(-2400, 480, 3, 70)
row(-1300, 480, 4, 70); row(-610, 300, 2, 60); row(-390, 170, 2, 60)
row(6800, 50, 2, 60); row(7500, 180, 4, 70); row(8350, 250, 2, 60); row(8550, 320, 2, 60); row(8750, 400, 2, 60); row(9000, 480, 5, 70); row(10160, 480, 2, 60); row(10440, 480, 2, 60); row(10880, 300, 4, 60); row(11600, 480, 3, 60)
row(300, 480, 3, 60)
row(520, 360, 2, 60); row(830, 290, 5, 60)
row(1770, 330, 4, 50)
row(2300, 180, 8, 80)
row(3490, 340, 1, 0); row(3600, 300, 2, 60); row(3810, 340, 1, 0); row(3920, 300, 2, 60); row(4120, 340, 1, 0)
row(4770, 400, 2, 60); row(4970, 320, 2, 60); row(5170, 250, 2, 60)
row(5460, 180, 4, 60); row(5870, 100, 2, 60)

L.hints = {
  {x=-5700, y=340, txt='Los centinelas solo ven por delante: de lejos, si estás junto a una vela encendida;\nde cerca, lo que alumbra su farol'},
  {x=-5300, y=340, txt='Un tajo apaga la vela. Por la espalda, un golpe los deja sin sentido'},
  {x=-3850, y=340, txt='Por las cornisas no miran'},
  {x=-3200, y=60, txt='Salta a la cornisa de piedra: Montiel la cruza colgado, por encima de la ronda.\nSi te sueltas sobre un centinela, lo derribas'},
  {x=-460, y=80, txt='Déjate caer por el tapiz: Montiel clava el acero y baja rasgándolo'},
  {x=330,  y=340, txt='Busca la palanca que abre cada reja'},
  {x=1010, y=180, txt='Las palancas se accionan de un tajo'},
  {x=1880, y=380, txt='El alabardero llega lejos y no se arredra:\npárale el golpe o búscale la espalda'},
  {x=3260, y=330, txt='De lámpara en lámpara, sobre las púas'},
  {x=4380, y=330, txt='Las cuchillas barren el paso: cruza cuando suben'},
  {x=6200, y=60, txt='La losa abre la reja unos instantes: ¡corre!'},
}
return L
