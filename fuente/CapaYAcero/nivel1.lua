-- Capítulo 1: Los tejados de Madrid (el guion está en cap1.lua). Coordenadas en píxeles lógicos, y hacia abajo.
-- Un nivel es solo datos: tema de fondo, sólidos, decorado, atrezo, peligros, enemigos y carteles.
local L = {}
L.theme = 'villa'   -- ambiente de fondo (temas.lua)
L.outro = 'Continuará en el capítulo 2: La Sirena Tuerta'
L.story = 'cap1'
L.soltura = true              -- movimientos de soltura.lua: palos, sogas, tirolina, toldos, cornisa, brincos (2.57)               -- escenas, diálogos y nombres escondidos
L.bossName = 'EL ALGUACIL BRACAMONTE'
L.width = 23750
L.killY = 1050
local D = 1500 -- profundidad de los edificios (se pierden bajo la pantalla)

-- kind: roof (casa con tejado; wall = plaster1..3, brick, stone), chimney, tower/arch (torre de piedra),
--       balcony, plank (tabla; oneway), scaffold (andamio colgante; move = vaivén), crumble (tejas sueltas),
--       block (cuerpo de edificio macizo), gate (reja: se abre al caer los enemigos de su misma zone)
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
  -- balcones altos (2.20): no se llega saltando; hay que agarrarse al borde y subir a pulso. Premio: doblones
  {x=2950, y=155, w=130, h=26, kind='balcony'},
  {x=3960, y=-205, w=130, h=26, kind='balcony'},
  {x=14630, y=-65, w=130, h=26, kind='balcony'},
  {x=3460, y=160, w=740,  h=D, kind='roof', wall='brick'},                    -- casa alta
  {x=3800, y=-420, w=160, h=460, kind='arch'},                                -- primera reja: dos corchetes y un refuerzo
  {x=3870, y=40,  w=40,   h=120, kind='gate', zone='b1', name='h1', wave={{x=3640, y=160, kind='guard'}}},
  {x=4800, y=300, w=600,  h=D, kind='roof', wall='plaster3'},                 -- tras la carrera
  {x=5520, y=400, w=130,  h=26, kind='balcony'},
  {x=5770, y=500, w=130,  h=26, kind='balcony'},
  {x=6000, y=600, w=700,  h=D, kind='roof', wall='stone'},
  {x=6500, y=-100, w=160, h=580, kind='arch'},
  {x=6570, y=480, w=40,   h=120, kind='gate', zone='b2', name='h2', wave={{x=6200, y=600, kind='guard'}, {x=6420, y=600, kind='archer'}}},
  -- 2. Ballesteros y andamios
  {x=6900, y=500, w=600,  h=D, kind='roof', wall='plaster1'},
  {x=7600, y=520, w=150,  h=18, kind='scaffold', oneway=true, move={dx=350, dy=0, T=4.6}, name='mp1'},
  {x=8220, y=560, w=150,  h=18, kind='scaffold', oneway=true, move={dx=0, dy=-230, T=4.2}, name='mp2'},
  {x=8700, y=380, w=640,  h=D, kind='roof', wall='brick', name='J'},
  -- 3. Los palos de la fachada (L.bars)
  -- 4. El campanario (se sube por dentro)
  {x=10100, y=420, w=1200, h=D, kind='roof', wall='stone', ivy=false, name='K'},
  {x=10700, y=-760, w=40, h=1050, kind='tower'},
  {x=11260, y=-380, w=40, h=800,  kind='tower'},
  {x=11260, y=-760, w=40, h=250,  kind='tower'},
  {x=10740, y=-800, w=520, h=40,  kind='tower'},   -- bóveda: de la torre solo se sale por la ventana
  {x=10700, y=290, w=40, h=130, kind='gate', zone='b3', name='h3', wave={{x=10300, y=420, kind='guard'}, {x=10520, y=420, kind='guard'}}},   -- la puerta de la torre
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
  -- 6. La corrala: primera reja
  {x=13900, y=300, w=1020, h=D, kind='roof', wall='stone', name='Q'},
  {x=14760, y=-400, w=160, h=580, kind='arch'},
  {x=14830, y=180, w=40, h=120, kind='gate', zone='a1', name='g1', wave={{x=14250, y=300, kind='guard'}, {x=14560, y=300, kind='halberd'}}},
  -- 7. Las sogas de la obra (L.bars) y sus andamios
  {x=15540, y=260, w=200, h=18, kind='scaffold', oneway=true, name='r1'},
  {x=15790, y=300, w=150, h=18, kind='scaffold', oneway=true, move={dx=0, dy=-250, T=4.2}, name='q2'},
  {x=16040, y=40,  w=140, h=18, kind='scaffold', oneway=true, name='r2'},
  {x=16400, y=-60, w=120, h=D+200, kind='tower', name='T2'},
  -- 8. El pozo de las púas
  {x=17060, y=100, w=720, h=D, kind='roof', wall='plaster1', name='R'},
  {x=17400, y=-640, w=160, h=620, kind='arch'},
  {x=17780, y=-560, w=820, h=D+800, kind='roof', wall='brick', name='S'},
  {x=18440, y=-1240, w=160, h=560, kind='arch'},
  {x=18510, y=-680, w=40, h=120, kind='gate', zone='a2', name='g2', wave={{x=17960, y=-560, kind='guard'}, {x=18240, y=-560, kind='guard'}}},
  -- 9. La tirolina y el toldo (L.tiros, L.toldos)
  {x=20000, y=-40, w=700, h=D+300, kind='roof', wall='plaster2', name='U'},
  -- 10. El corredor: pelea bajo techo
  {x=20900, y=120, w=1400, h=D, kind='roof', wall='stone', ivy=false, name='F'},
  {x=21000, y=-700, w=1200, h=690, kind='block', wall='brick'},
  {x=22400, y=120, w=150, h=18, kind='scaffold', oneway=true, move={dx=0, dy=-230, T=4.2}, name='q5'},
  -- 11. La plazuela del Alguacil
  {x=22650, y=-100, w=1100, h=D+400, kind='roof', wall='stone', name='P'},
  {x=23750, y=-1300, w=400, h=D+1300, kind='tower', spire=true},              -- límite derecho
}

-- Soltura (2.57). Palos que salen de la fachada (rigid) y sogas que cuelgan de una maroma; la y es la de las manos
L.bars = {
  {x=9580, y=130, rigid=true}, {x=9870, y=130, rigid=true},
  {x=15150, y=70}, {x=15400, y=70},
}
L.maromas = {{a={14912, -150}, b={16404, -70}, bars={3, 4}}}
L.casas = {
  {x=9370, y=-40, w=700, h=500},        -- la de los palos
  {x=16500, y=-360, w=590, h=500},      -- la de la cornisa
  {x=19350, y=-420, w=600, h=500},      -- la del final de la tirolina y el toldo
}
L.cornisas = {{16560, 17050, -250}}
L.tiros = {{18606, -694, 19380, -276, wall=true}}    -- wall: va de muro a muro, sin postes
L.toldos = {{x=19500, y=30, w=260}}

-- Púas de forja: hieren al tocarlas
L.hazards = {
  {x=8960,  y=356, w=110, h=24},
  {x=13290, y=-24, w=110, h=24},
  {x=17756, y=-200, w=24, h=90, side=-1},   -- en los muros del pozo
  {x=17560, y=-390, w=24, h=90, side=1},
}

-- Decorado sin colisión detrás del plano de juego: cualquier edificio del kit
-- (house, tower, church, domed, palace), 'void' (hueco oscuro) o 'interior' (torre vista por dentro).
L.back = {
  {kind='tower',  x=2100, top=110, w=120, h=1500, wall='stone'},
  {kind='void',   x=3080, top=400, w=160, h=120},
  {kind='void',   x=3800, top=40, w=160, h=120}, {kind='void',   x=6500, top=480, w=160, h=120},
  {kind='house',  x=5470, top=240, w=480, h=1400, wall='plaster3'},
  {kind='tower',  x=7150, top=40,  w=110, h=1500, wall='brick'},
  {kind='house',  x=9000, top=120, w=300, h=1500, wall='plaster2'},
  {kind='interior', x=10740, top=-760, w=520, h=1180},
  {kind='domed',  x=12420, top=-470, w=300, h=1600},
  {kind='void',   x=14760, top=180, w=160, h=120},
  {kind='house',  x=14080, top=-40, w=380, h=1500, wall='plaster1'},
  {kind='void',   x=17400, top=-20, w=160, h=120},
  {kind='tower',  x=18100, top=-900, w=120, h=1700, wall='stone'},
  {kind='void',   x=18440, top=-680, w=160, h=120},
  {kind='house',  x=20180, top=-330, w=340, h=1500, wall='brick'},
  {kind='interior', x=21000, top=-10, w=1200, h=130},
  {kind='church', x=23000, top=-485, w=470, h=1500},
}

-- Atrezo: piezas sueltas del kit colocadas por datos (back=true las pinta tras los edificios)
L.props = {
  {kind='chimney', x=560,  y=560, back=true}, {kind='chimney', x=1560, y=560, back=true, h=60},
  {kind='chimney', x=2180, y=480, back=true}, {kind='chimney', x=3990, y=160, back=true, h=62},
  {kind='chimney', x=5080, y=300, back=true}, {kind='chimney', x=6380, y=600, back=true},
  {kind='chimney', x=7080, y=500, back=true}, {kind='chimney', x=9150, y=380, back=true, h=60},
  {kind='chimney', x=10300, y=420, back=true}, {kind='chimney', x=12050, y=-380, back=true},
  {kind='chimney', x=12480, y=-200, back=true, h=58}, {kind='chimney', x=14120, y=300, back=true},
  {kind='chimney', x=17180, y=100, back=true}, {kind='chimney', x=18000, y=-560, back=true, h=60},
  {kind='chimney', x=20560, y=-40, back=true}, {kind='chimney', x=22900, y=-100, back=true},
  {kind='torch', x=14776, y=230}, {kind='torch', x=17416, y=30}, {kind='torch', x=17796, y=-60}, {kind='torch', x=17796, y=-330},
  {kind='torch', x=18456, y=-630},
  {kind='torch', x=21100, y=30}, {kind='torch', x=21400, y=30}, {kind='torch', x=21700, y=30}, {kind='torch', x=22000, y=30},
  {kind='torch', x=23596, y=-210},
  {kind='pots', x=17120, y=100}, {kind='barrel', x=17880, y=-560}, {kind='pots', x=20090, y=-40}, {kind='barrel', x=20150, y=-40},
  {kind='barrel', x=21180, y=120}, {kind='pots', x=21860, y=120}, {kind='barrel', x=22760, y=-100},
  {kind='banner', x=18180, y=-524, cloth='cloth3'}, {kind='banner', x=20300, y=-4, cloth='cloth4'},
  {kind='banner', x=23130, y=-64, cloth='cloth1', h=130, w=54}, {kind='banner', x=23390, y=-64, cloth='cloth3', h=130, w=54},
  {kind='clothesline', x=20692, y=40, x2=20908, y2=200, back=true},
  {kind='ivy', x=14760, y=168, w=160, len=60}, {kind='ivy', x=17400, y=-32, w=160, len=70},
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
  {kind='torch', x=10744, y=-420},
  {kind='bell', x=11000, y=-640},
  {kind='spire', x=11000, y=-760, w=600, h=520, back=true},
  {kind='banner', x=3760, y=196, cloth='cloth1'}, {kind='banner', x=4020, y=196, cloth='cloth3'},
  {kind='banner', x=8830, y=416, cloth='cloth4'}, {kind='banner', x=11760, y=-344, cloth='cloth1'},
  {kind='banner', x=14180, y=336, cloth='cloth4'},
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
  {x=17140, y=100},
  {x=17870, y=-560},
  {x=20080, y=-40},
  {x=20990, y=120},
  {x=22740, y=-100},
}
L.enemies = {
  {x=2300, y=480, kind='guard'},
  {x=3660, y=160, kind='guard', zone='b1'},
  {x=3780, y=160, kind='guard', zone='b1'},
  {x=5200, y=300, kind='guard'},
  {x=6250, y=600, kind='guard', zone='b2'},
  {x=6430, y=600, kind='guard', zone='b2'},
  {x=7380, y=500, kind='archer'},
  {x=9230, y=380, kind='guard'},
  {x=10380, y=420, kind='guard', zone='b3'},
  {x=10540, y=420, kind='guard', zone='b3'},
  {x=10640, y=420, kind='halberd', zone='b3'},
  {x=11980, y=-380, kind='archer'},
  {x=12480, y=-200, kind='guard'},
  {x=13500, y=0, kind='guard'},
  {x=11820, y=-380, kind='guard'},
  {x=12600, y=-200, kind='guard'},
  {x=12830, y=-200, kind='archer'},
  {x=14300, y=300, kind='guard', zone='a1'},
  {x=14480, y=300, kind='guard', zone='a1'},
  {x=14700, y=300, kind='archer', zone='a1'},
  {x=16460, y=-60, kind='archer'},
  {x=17300, y=100, kind='guard'},
  {x=17180, y=100, kind='halberd'},
  {x=20300, y=-40, kind='guard'},
  {x=20520, y=-40, kind='halberd'},
  {x=21880, y=120, kind='halberd'},
  {x=18060, y=-560, kind='guard', zone='a2'},
  {x=18280, y=-560, kind='guard', zone='a2'},
  {x=18400, y=-560, kind='archer', zone='a2'},
  {x=21350, y=120, kind='guard', still=true},
  {x=21650, y=120, kind='guard', still=true},
  {x=22080, y=120, kind='archer'},
  {x=23080, y=-100, kind='guard', zone='jefe'},
  {x=23290, y=-100, kind='guard', zone='jefe'},
  {x=23500, y=-100, kind='elite'},
}
L.door = {x=23680, y=-100}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
local function arc(x0, x1, y, hgt, n) for i = 0, n-1 do local t = i/(n-1); L.coins[#L.coins+1] = {x=x0+(x1-x0)*t, y=y-hgt*4*t*(1-t)} end end
row(420, 520, 4, 60)
row(2975, 115, 3, 40); row(3985, -245, 3, 40); row(14655, -105, 3, 40)   -- sobre los balcones altos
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
arc(9400, 9560, 250, 40, 3); arc(9640, 9820, 290, 30, 3); arc(9920, 10080, 300, 40, 3)
row(11160, 240, 1, 0); row(10835, 110, 1, 0); row(11160, -20, 1, 0); row(10835, -150, 1, 0)
row(11005, -180, 4, 0, -55)
row(11420, -420, 3, 50)
arc(12100, 12300, -330, 60, 4)
arc(12900, 13100, -120, 60, 4)
arc(13270, 13420, -90, 40, 3)
row(13745, 80, 1, 0)
row(14030, 260, 3, 60)
arc(14980, 15120, 200, 30, 3); arc(15220, 15340, 230, 20, 3); row(15640, 210, 1, 0); row(15865, 240, 4, 0, -60); row(16110, -10, 1, 0)
arc(16190, 16400, -80, 50, 4); row(16640, -190, 6, 70)
row(17200, 60, 3, 60); row(17670, 40, 6, 0, -100)
row(17960, -600, 3, 60)
row(18700, -545, 8, 84, 45)
row(20200, -80, 5, 60)
row(21150, 80, 3, 60); row(21500, 80, 3, 60); row(21850, 80, 3, 60)
row(22475, 60, 4, 0, -55)
row(22800, -140, 4, 60)

-- Carteles de ayuda: la clave se traduce según el modo de control (textos en art.lua)
L.hints = {
  {x=330,  y=430, id='move'},
  {x=800,  y=420, id='jump'},
  {x=1130, y=400, id='ledge'},
  {x=1500, y=400, id='rewind'},
  {x=1990, y=350, id='attack'},
  {x=2480, y=330, id='double'},
  {x=3350, y=250, id='wall'},
  {x=3650, y=20,  id='parry'},
  {x=3850, y=-20, id='gate'},
  {x=4120, y=10,  id='dash'},
  {x=5050, y=160, id='slide'},
  {x=6560, y=440, id='archer'},
  {x=7440, y=370, id='scaffold'},
  {x=8760, y=200, id='pogo'},
  {x=9300, y=230, txt='Salta al palo que sale de la fachada: Montiel se cuelga solo.\nSALTO para lanzarte al siguiente'},
  {x=10600, y=270, id='belfry'},
  {x=14180, y=120, id='gate'},
  {x=13560, y=-150, id='crumble'},
  {x=14960, y=150, txt='Las sogas ceden y se balancean.\nSALTO para lanzarte a la siguiente'},
  {x=16300, y=-230, txt='Salta a la cornisa: Montiel la cruza colgado.\nSi te sueltas sobre un guardia, lo derribas'},
  {x=18300, y=-730, txt='Corre hasta el borde: Montiel pasa la espada\nsobre la maroma y baja por ella. Abajo, el toldo te devuelve'},
  {x=17250, y=-40, id='spikes'},
}
return L
