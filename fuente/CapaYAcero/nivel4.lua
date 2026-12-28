-- Acto IV: El monasterio. Subida por la sierra en plena ventisca: rachas de viento, peñas y un campanario.
local L = {}
L.theme = 'sierra'
L.soltura = true              -- movimientos de soltura.lua (2.60): trepar corriendo por la peña, caer sobre un rival, tirarlo del risco
L.outro = 'En lo alto del monasterio espera la verdad. Fin de la muestra… por ahora.'
L.width = 5300
L.killY = 1050
L.camMaxY = 110
L.camMinY = -2000
L.camFeet = 470

-- viento: cada "period" segundos sopla "dur" segundos y empuja en el aire. zones = tramos a la intemperie
L.wind = {period=6.5, dur=2.4, speed=190, dir=-1, zones={{0, 1840}, {2060, 3900}, {4500, 5300}}}

L.solids = {
  {x=-300, y=-2600, w=300, h=4000, kind='rock'},
  {x=0,    y=560, w=700,  h=1500, kind='rock', name='a'},
  {x=840,  y=480, w=260,  h=1500, kind='rock', name='r1'},
  {x=1260, y=380, w=250,  h=1500, kind='rock', name='r2'},
  {x=1660, y=290, w=400,  h=1500, kind='rock', name='r3'},
  {x=1760, y=-290, w=80,  h=460,  kind='rock'},                       -- aguja: se trepa entre ella y el farallón
  {x=2060, y=-300, w=840, h=1700, kind='rock', name='c'},
  {x=2740, y=-960, w=160, h=540,  kind='arch'},
  {x=2800, y=-420, w=40,  h=120,  kind='gate', zone='m1', name='g1'},
  {x=2900, y=-300, w=1600, h=1700, kind='rock', name='cy'},           -- patio del claustro
  -- campanario
  {x=3900, y=-1560, w=40, h=1130, kind='tower'},
  {x=4460, y=-1100, w=40, h=800,  kind='tower'},
  {x=4460, y=-1560, w=40, h=330,  kind='tower'},
  {x=4260, y=-430,  w=200, h=16, kind='plank', oneway=true, name='p1'},
  {x=3940, y=-560,  w=190, h=16, kind='plank', oneway=true, name='p2'},
  {x=4260, y=-690,  w=200, h=16, kind='plank', oneway=true, name='p3'},
  {x=3940, y=-820,  w=190, h=16, kind='plank', oneway=true, name='p4'},
  {x=4155, y=-830,  w=100, h=18, kind='scaffold', oneway=true, move={dx=0, dy=-250, T=4.4}, name='lift'},
  {x=4260, y=-1100, w=200, h=16, kind='plank', oneway=true, name='p5'},
  -- terraza alta
  {x=4500, y=-1100, w=800, h=2400, kind='roof', wall='stone', ivy=false, name='t'},
  {x=5300, y=-2600, w=400, h=4000, kind='rock'},
}

L.back = {
  {kind='void',   x=1760, top=170, w=80, h=120},
  {kind='void',   x=2740, top=-420, w=160, h=120},
  {kind='church', x=2160, top=-760, w=420, h=460},
  {kind='palace', x=2980, top=-640, w=880, h=340},
  {kind='interior', x=3940, top=-1560, w=520, h=1260},
  {kind='tower',  x=4820, top=-1640, w=130, h=540, wall='stone'},
}

L.props = {
  {kind='cross', x=420, y=560}, {kind='pine', x=90, y=560, back=true}, {kind='pine', x=610, y=560, back=true, h=220},
  {kind='pine', x=1020, y=480, back=true, h=200}, {kind='pine', x=1300, y=380, back=true, h=230},
  {kind='pine', x=2620, y=-300, back=true}, {kind='cross', x=2300, y=-300},
  {kind='brazier', x=2700, y=-300}, {kind='brazier', x=3020, y=-300}, {kind='brazier', x=3840, y=-300},
  {kind='torch', x=1846, y=120}, {kind='torch', x=1846, y=-120},
  {kind='torch', x=3944, y=-490}, {kind='torch', x=4420, y=-620}, {kind='torch', x=3944, y=-750}, {kind='torch', x=4420, y=-900}, {kind='torch', x=3944, y=-1140},
  {kind='bell', x=4200, y=-1420},
  {kind='spire', x=4200, y=-1560, w=600, h=520, back=true},
  {kind='brazier', x=4620, y=-1100}, {kind='cross', x=5020, y=-1100},
  {kind='banner', x=4700, y=-1064, cloth='cloth2'},
}

L.start = {x=160, y=560}
L.checkpoints = {
  {x=160,  y=560},
  {x=1700, y=290},
  {x=2150, y=-300},
  {x=2990, y=-300},
  {x=4590, y=-1100},
}
L.enemies = {
  {x=1930, y=290,  kind='guard'},
  {x=2430, y=-300, kind='monk', zone='m1'},
  {x=2640, y=-300, kind='monk', zone='m1'},
  {x=3350, y=-300, kind='monk'},
  {x=3720, y=-300, kind='archer'},
  {x=4880, y=-1100, kind='monk'},
  {x=5080, y=-1100, kind='archer'},
}
L.door = {x=5210, y=-1100}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(300, 520, 3, 60); row(760, 470, 1, 0); row(920, 440, 3, 60); row(1180, 380, 1, 0); row(1320, 340, 3, 60); row(1580, 290, 1, 0)
row(1950, 200, 6, 0, -90)
row(2200, -340, 4, 60); row(3100, -340, 5, 80)
row(4360, -470, 1, 0); row(4035, -600, 1, 0); row(4360, -730, 1, 0); row(4035, -860, 1, 0); row(4205, -900, 4, 0, -55)
row(4640, -1140, 4, 60)

L.hints = {
  {x=330,  y=380, txt='La sierra, en plena ventisca.\nCuando arrecia el viento, espera o salta a favor'},
  {x=1850, y=330, txt='Entre la aguja y el farallón, de pared en pared'},
  {x=2380, y=-470, txt='El monje lo para todo con el bastón:\nrómpele la guardia a golpes o párale tú el suyo'},
  {x=3600, y=-470, txt='Sube por el campanario'},
}
return L
