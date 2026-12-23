-- Acto III: El Alcázar. Salones de palacio de noche: palancas, lámparas de araña y alabarderos.
local L = {}
L.theme = 'alcazar'
L.outro = 'El rastro sale del palacio y sube, entre la nieve, hacia un monasterio de la sierra…'
L.width = 7000
L.killY = 1050
L.camMaxY = 130
L.camMinY = -330
L.camFeet = 530

-- kind: floor (mármol), pwall (muro interior), ceil (artesonado), ledge (balconada; oneway),
--       chandelier (lámpara de araña; oneway, move = vaivén), gate (lever = palanca que la abre, o zone)
L.solids = {
  {x=-300, y=-900, w=300, h=2400, kind='pwall'},
  {x=0,    y=-700, w=7000, h=620, kind='ceil'},
  {x=0,    y=520, w=4700, h=700, kind='floor', name='f1'},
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
  {x=5300, y=220, w=1700, h=900, kind='floor', name='f2'},
  {x=6580, y=-80, w=80,  h=180, kind='pwall'},
  {x=6600, y=100, w=40,  h=120, kind='gate', lever='losa', timed=true, name='g3'},
  {x=7000, y=-900, w=300, h=2400, kind='pwall'},
}

L.hazards = {
  {x=3350, y=496, w=900, h=24},
}

-- palancas: se accionan de un tajo. Cada una abre la reja que lleva su "lever"
L.levers = {
  {x=1215, y=292, id='a'},
}

-- trampas: pendulum (cuchilla que barre; T = periodo) y darts (saetera; dir = hacia dónde tira)
L.traps = {
  {kind='pendulum', x=4520, y=290, len=200, T=3.0},
  {kind='pendulum', x=5520, y=-10, len=200, T=3.0, ph=0.4},
  {kind='darts', x=3074, y=478, dir=1, T=2.4},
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
  {kind='torch', x=1466, y=300}, {kind='torch', x=3066, y=300}, {kind='torch', x=6666, y=20},
}

L.start = {x=160, y=520}
L.checkpoints = {
  {x=160,  y=520},
  {x=1560, y=520},
  {x=3150, y=520},
  {x=4420, y=520},
  {x=5380, y=220},
}
L.enemies = {
  {x=760,  y=520, kind='guard'},
  {x=2100, y=520, kind='halberd', zone='p2'},
  {x=2620, y=520, kind='guard', zone='p2'},
  {x=2720, y=220, kind='archer'},
  {x=5820, y=220, kind='halberd'},
  {x=6120, y=220, kind='guard'},
  {x=6400, y=220, kind='archer'},
}
L.door = {x=6860, y=220}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(300, 480, 3, 60)
row(520, 360, 2, 60); row(830, 290, 5, 60)
row(1770, 330, 4, 50)
row(2300, 180, 8, 80)
row(3490, 340, 1, 0); row(3600, 300, 2, 60); row(3810, 340, 1, 0); row(3920, 300, 2, 60); row(4120, 340, 1, 0)
row(4770, 400, 2, 60); row(4970, 320, 2, 60); row(5170, 250, 2, 60)
row(5460, 180, 4, 60); row(5870, 100, 2, 60)

L.hints = {
  {x=330,  y=340, txt='El Alcázar duerme. Busca la palanca que abre cada reja'},
  {x=1010, y=180, txt='Las palancas se accionan de un tajo'},
  {x=1880, y=380, txt='El alabardero llega lejos y no se arredra:\npárale el golpe o búscale la espalda'},
  {x=3260, y=330, txt='De lámpara en lámpara, sobre las púas'},
  {x=4380, y=330, txt='Las cuchillas barren el paso: cruza cuando suben'},
  {x=6200, y=60, txt='La losa abre la reja unos instantes: ¡corre!'},
}
return L
