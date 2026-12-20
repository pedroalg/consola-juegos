-- Acto I: Los tejados de la Villa. Coordenadas en píxeles lógicos, y hacia abajo.
-- Un nivel es solo datos: tema de fondo, sólidos, decorado, atrezo, peligros, enemigos y carteles.
local L = {}
L.theme = 'villa'   -- ambiente de fondo (temas.lua)
L.width = 15000
L.killY = 1050
local D = 1500 -- profundidad de los edificios (se pierden bajo la pantalla)

-- kind: roof (casa con tejado; wall = plaster1..3, brick, stone), chimney, tower/arch (torre de piedra),
--       balcony, plank (tabla; oneway), scaffold (andamio colgante; move = vaivén), crumble (tejas sueltas)
-- oneway = solo sostiene desde arriba.  move = {dx, dy, T [, ph]}: va y vuelve en T segundos.
L.solids = {
  {x=-300, y=-400, w=300, h=D+400, kind='tower', spire=true},                 -- límite izquierdo
  -- 1. Los tejados
  {x=0,    y=560, w=900,  h=D, kind='roof', wall='plaster1'},
  {x=1080, y=560, w=620,  h=D, kind='roof', wall='brick'},
  {x=1340, y=496, w=64,   h=64, kind='chimney'},
  {x=1940, y=480, w=560,  h=D, kind='roof', wall='plaster2'},                 -- primer corchete
  {x=2920, y=520, w=540,  h=D, kind='roof', wall='stone', ivy=false},
  {x=3080, y=40,  w=160,  h=360, kind='arch'},                                -- torre con pasadizo
  {x=3460, y=160, w=740,  h=D, kind='roof', wall='brick'},                    -- casa alta
  {x=4800, y=300, w=600,  h=D, kind='roof', wall='plaster3'},                 -- tras la carrera
  {x=5520, y=400, w=130,  h=26, kind='balcony'},
  {x=5770, y=500, w=130,  h=26, kind='balcony'},
  {x=6000, y=600, w=700,  h=D, kind='roof', wall='stone'},
  -- 2. Ballesteros y andamios
  {x=6900, y=500, w=600,  h=D, kind='roof', wall='plaster1'},
  {x=7600, y=520, w=150,  h=18, kind='scaffold', oneway=true, move={dx=350, dy=0, T=4.6}, name='mp1'},
  {x=8220, y=560, w=150,  h=18, kind='scaffold', oneway=true, move={dx=0, dy=-230, T=4.2}, name='mp2'},
  {x=8700, y=380, w=640,  h=D, kind='roof', wall='brick', name='J'},
  -- 3. Tejas sueltas
  {x=9440, y=400, w=110,  h=16, kind='crumble', oneway=true, crumble=true, name='c1'},
  {x=9640, y=350, w=110,  h=16, kind='crumble', oneway=true, crumble=true, name='c2'},
  {x=9840, y=400, w=110,  h=16, kind='crumble', oneway=true, crumble=true, name='c3'},
  -- 4. El campanario (se sube por dentro)
  {x=10100, y=420, w=1200, h=D, kind='roof', wall='stone', ivy=false, name='K'},
  {x=10700, y=-760, w=40, h=1050, kind='tower'},
  {x=11260, y=-380, w=40, h=800,  kind='tower'},
  {x=11260, y=-760, w=40, h=250,  kind='tower'},
  {x=11060, y=290,  w=200, h=16, kind='plank', oneway=true, name='p1'},
  {x=10740, y=160,  w=190, h=16, kind='plank', oneway=true, name='p2'},
  {x=11060, y=30,   w=200, h=16, kind='plank', oneway=true, name='p3'},
  {x=10740, y=-100, w=190, h=16, kind='plank', oneway=true, name='p4'},
  {x=10955, y=-110, w=100, h=18, kind='scaffold', oneway=true, move={dx=0, dy=-250, T=4.4}, name='lift'},
  {x=11060, y=-380, w=200, h=16, kind='plank', oneway=true, name='p5'},
  -- 5. Sobre la ciudad
  {x=11300, y=-380, w=800, h=D+800, kind='roof', wall='brick', name='Lr'},
  {x=11600, y=-444, w=64,  h=64, kind='chimney'},
  {x=12300, y=-200, w=600, h=D+600, kind='roof', wall='plaster2', name='M'},
  {x=13100, y=0,    w=500, h=D+400, kind='roof', wall='plaster3', name='N'},
  {x=13690, y=130,  w=110, h=16, kind='crumble', oneway=true, crumble=true, name='c5'},
  -- 6. La plazuela del Alguacil
  {x=13900, y=300, w=1100, h=D, kind='roof', wall='stone', name='P'},
  {x=15000, y=-900, w=400, h=D+900, kind='tower', spire=true},                -- límite derecho
}

-- Púas de forja: hieren al tocarlas
L.hazards = {
  {x=8960,  y=356, w=110, h=24},
  {x=13290, y=-24, w=110, h=24},
}

-- Decorado sin colisión detrás del plano de juego: cualquier edificio del kit
-- (house, tower, church, domed, palace), 'void' (hueco oscuro) o 'interior' (torre vista por dentro).
L.back = {
  {kind='tower',  x=2100, top=110, w=120, h=1500, wall='stone'},
  {kind='void',   x=3080, top=400, w=160, h=120},
  {kind='house',  x=5470, top=240, w=480, h=1400, wall='plaster3'},
  {kind='tower',  x=7150, top=40,  w=110, h=1500, wall='brick'},
  {kind='house',  x=9000, top=120, w=300, h=1500, wall='plaster2'},
  {kind='interior', x=10740, top=-760, w=520, h=1180},
  {kind='domed',  x=12420, top=-470, w=300, h=1600},
  {kind='church', x=14250, top=-85, w=470, h=1500},
}

-- Atrezo: piezas sueltas del kit colocadas por datos (back=true las pinta tras los edificios)
L.props = {
  {kind='chimney', x=560,  y=560, back=true}, {kind='chimney', x=1560, y=560, back=true, h=60},
  {kind='chimney', x=2180, y=480, back=true}, {kind='chimney', x=3990, y=160, back=true, h=62},
  {kind='chimney', x=5080, y=300, back=true}, {kind='chimney', x=6380, y=600, back=true},
  {kind='chimney', x=7080, y=500, back=true}, {kind='chimney', x=9150, y=380, back=true, h=60},
  {kind='chimney', x=10300, y=420, back=true}, {kind='chimney', x=12050, y=-380, back=true},
  {kind='chimney', x=12480, y=-200, back=true, h=58}, {kind='chimney', x=14120, y=300, back=true},
  {kind='clothesline', x=892, y=640, x2=1088, y2=655, back=true},
  {kind='clothesline', x=2492, y=570, x2=2928, y2=600, back=true},
  {kind='clothesline', x=4192, y=300, x2=4808, y2=400, back=true},
  {kind='clothesline', x=12092, y=-300, x2=12308, y2=-130, back=true},
  {kind='pots', x=640, y=560}, {kind='barrel', x=1620, y=560}, {kind='pots', x=2350, y=480},
  {kind='barrel', x=3530, y=160}, {kind='pots', x=5300, y=300}, {kind='pots', x=6140, y=600}, {kind='barrel', x=6205, y=600},
  {kind='barrel', x=6960, y=500}, {kind='pots', x=8780, y=380}, {kind='pots', x=10190, y=420}, {kind='barrel', x=10250, y=420},
  {kind='barrel', x=11400, y=-380}, {kind='pots', x=12360, y=-200}, {kind='pots', x=13170, y=0}, {kind='barrel', x=14010, y=300},
  {kind='torch', x=3106, y=452}, {kind='torch', x=3476, y=360}, {kind='torch', x=3476, y=560},
  {kind='torch', x=5486, y=330},
  {kind='torch', x=10744, y=240}, {kind='torch', x=11220, y=110}, {kind='torch', x=10744, y=-20}, {kind='torch', x=11220, y=-190},
  {kind='torch', x=10744, y=-420}, {kind='torch', x=14846, y=190},
  {kind='bell', x=11000, y=-640},
  {kind='spire', x=11000, y=-760, w=600, h=520, back=true},
  {kind='banner', x=3760, y=196, cloth='cloth1'}, {kind='banner', x=4020, y=196, cloth='cloth3'},
  {kind='banner', x=8830, y=416, cloth='cloth4'}, {kind='banner', x=11760, y=-344, cloth='cloth1'},
  {kind='banner', x=14380, y=336, cloth='cloth1', h=130, w=54}, {kind='banner', x=14640, y=336, cloth='cloth3', h=130, w=54},
  {kind='ivy', x=3080, y=388, w=160, len=70},
  {kind='stork', x=3215, y=28},
}

L.start = {x=160, y=560}
L.checkpoints = {
  {x=160,   y=560},
  {x=2990,  y=520},
  {x=3600,  y=160},
  {x=4900,  y=300},
  {x=6080,  y=600},
  {x=6980,  y=500},
  {x=8780,  y=380},
  {x=10180, y=420},
  {x=11390, y=-380},
  {x=13170, y=0},
  {x=13990, y=300},
}
L.enemies = {
  {x=2300, y=480, kind='guard'},
  {x=3900, y=160, kind='guard'},
  {x=4120, y=160, kind='guard'},
  {x=5200, y=300, kind='guard'},
  {x=6400, y=600, kind='guard'},
  {x=7380, y=500, kind='archer'},
  {x=9230, y=380, kind='guard'},
  {x=10560, y=420, kind='guard'},
  {x=11980, y=-380, kind='archer'},
  {x=11820, y=-380, kind='guard'},
  {x=12600, y=-200, kind='guard'},
  {x=12830, y=-200, kind='archer'},
  {x=14350, y=300, kind='guard'},
  {x=14540, y=300, kind='guard'},
  {x=14760, y=300, kind='elite'},
}
L.door = {x=14930, y=300}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
local function arc(x0, x1, y, hgt, n) for i = 0, n-1 do local t = i/(n-1); L.coins[#L.coins+1] = {x=x0+(x1-x0)*t, y=y-hgt*4*t*(1-t)} end end
row(420, 520, 4, 60)
arc(900, 1080, 500, 70, 4)
arc(1310, 1440, 450, 50, 3)
arc(1700, 1940, 470, 80, 4)
arc(2520, 2900, 430, 150, 6)
row(3350, 470, 4, 0, -90)
row(3640, 120, 4, 60)
arc(4230, 4780, 130, 60, 7)
row(5565, 360, 2, 40); row(5815, 460, 2, 40)
row(6200, 560, 4, 60)
arc(6700, 6900, 470, 70, 4)
row(7700, 470, 4, 110)
row(8295, 500, 4, 0, -60)
arc(8940, 9090, 300, 40, 3)
row(9495, 350, 1, 0); row(9695, 300, 1, 0); row(9895, 350, 1, 0)
row(11160, 240, 1, 0); row(10835, 110, 1, 0); row(11160, -20, 1, 0); row(10835, -150, 1, 0)
row(11005, -180, 4, 0, -55)
row(11420, -420, 3, 50)
arc(12100, 12300, -330, 60, 4)
arc(12900, 13100, -120, 60, 4)
arc(13270, 13420, -90, 40, 3)
row(13745, 80, 1, 0)
row(14050, 260, 4, 60)

-- Carteles de ayuda: la clave se traduce según el modo de control (textos en art.lua)
L.hints = {
  {x=330,  y=430, id='move'},
  {x=800,  y=420, id='jump'},
  {x=1990, y=350, id='attack'},
  {x=2480, y=330, id='double'},
  {x=3350, y=250, id='wall'},
  {x=3650, y=20,  id='parry'},
  {x=4120, y=10,  id='dash'},
  {x=6560, y=440, id='archer'},
  {x=7440, y=370, id='scaffold'},
  {x=9300, y=230, id='crumble'},
  {x=10600, y=270, id='belfry'},
  {x=14080, y=140, id='boss'},
}
return L
