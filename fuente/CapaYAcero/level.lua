-- Acto I: Los tejados de la Villa. Coordenadas en píxeles lógicos, y hacia abajo.
local L = {}
L.theme = 'villa'   -- ambiente de fondo (temas.lua)
L.width = 7000
L.killY = 1050
local D = 1500 -- profundidad de los edificios (se pierden bajo la pantalla)

-- kind: roof (casa con tejado), chimney, tower (torre de piedra con chapitel), arch (torre con pasadizo)
L.solids = {
  {x=-300, y=-400, w=300, h=D+400, kind='tower', spire=true},          -- límite izquierdo
  {x=0,    y=560, w=900,  h=D, kind='roof', wall='plaster1'},                           -- A: inicio
  {x=1080, y=560, w=620,  h=D, kind='roof', wall='brick'},                           -- B
  {x=1340, y=496, w=64,   h=64, kind='chimney'},
  {x=1940, y=480, w=560,  h=D, kind='roof', wall='plaster2'},                           -- C: primer corchete
  {x=2920, y=520, w=540,  h=D, kind='roof', wall='stone', ivy=false},                           -- D: tras el doble salto
  {x=3080, y=40,  w=160,  h=360, kind='arch', floor=520},              -- torre con pasadizo
  {x=3460, y=160, w=740,  h=D, kind='roof', wall='brick'},                -- E: casa alta
  {x=4800, y=300, w=600,  h=D, kind='roof', wall='plaster3'},                           -- G: tras la carrera
  {x=5520, y=400, w=130,  h=26, kind='balcony'},
  {x=5770, y=500, w=130,  h=26, kind='balcony'},
  {x=6000, y=600, w=1000, h=D, kind='roof', wall='stone'},                           -- H: plazuela final
  {x=7000, y=-500, w=400, h=D+500, kind='tower', spire=true, door=true}, -- límite derecho
}

-- Decorado sin colisión detrás del plano de juego: cualquier edificio del kit
-- (house, tower, church, domed, palace) o 'void' para un hueco oscuro.
L.back = {
  {kind='tower',  x=2100, top=110, w=120, h=1500, wall='stone'},
  {kind='void',   x=3080, top=400, w=160, h=120},
  {kind='house',  x=5470, top=240, w=480, h=1400, wall='plaster3'},
  {kind='church', x=6330, top=215, w=470, h=1500},
}

-- Atrezo: piezas sueltas del kit colocadas por datos (back=true las pinta tras los edificios)
L.props = {
  {kind='chimney', x=560,  y=560, back=true}, {kind='chimney', x=1560, y=560, back=true, h=60},
  {kind='chimney', x=2180, y=480, back=true}, {kind='chimney', x=3990, y=160, back=true, h=62},
  {kind='chimney', x=5080, y=300, back=true}, {kind='chimney', x=6380, y=600, back=true},
  {kind='clothesline', x=892, y=640, x2=1088, y2=655, back=true},
  {kind='clothesline', x=2492, y=570, x2=2928, y2=600, back=true},
  {kind='clothesline', x=4192, y=300, x2=4808, y2=400, back=true},
  {kind='pots', x=640, y=560}, {kind='barrel', x=1620, y=560}, {kind='pots', x=2350, y=480},
  {kind='barrel', x=3530, y=160}, {kind='pots', x=5300, y=300}, {kind='pots', x=6140, y=600}, {kind='barrel', x=6205, y=600},
  {kind='torch', x=3106, y=452}, {kind='torch', x=3476, y=360}, {kind='torch', x=3476, y=560},
  {kind='torch', x=6846, y=490}, {kind='torch', x=5486, y=330},
  {kind='banner', x=3760, y=196, cloth='cloth1'}, {kind='banner', x=4020, y=196, cloth='cloth3'},
  {kind='banner', x=6560, y=636, cloth='cloth1', h=130, w=54},
  {kind='ivy', x=3080, y=388, w=160, len=70},
  {kind='stork', x=3215, y=28},
}

L.start = {x=160, y=560}
L.checkpoints = {
  {x=160,  y=560},
  {x=2990, y=520},
  {x=3600, y=160},
  {x=4900, y=300},
  {x=6080, y=600},
}
L.enemies = {
  {x=2300, y=480, kind='guard'},
  {x=3900, y=160, kind='guard'},
  {x=4120, y=160, kind='guard'},
  {x=5200, y=300, kind='guard'},
  {x=6500, y=600, kind='guard'},
  {x=6800, y=600, kind='elite'},
}
L.door = {x=6930, y=600}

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
row(6200, 560, 5, 60)

-- Carteles de ayuda: la clave se traduce según el modo de control
L.hints = {
  {x=330,  y=430, id='move'},
  {x=800,  y=420, id='jump'},
  {x=1990, y=350, id='attack'},
  {x=2480, y=330, id='double'},
  {x=3350, y=250, id='wall'},
  {x=3650, y=20,  id='parry'},
  {x=4120, y=10,  id='dash'},
  {x=6250, y=450, id='boss'},
}
return L
