-- Acto I: Los tejados de la Villa. Coordenadas en píxeles lógicos, y hacia abajo.
local L = {}
L.width = 7000
L.killY = 1050
local D = 1500 -- profundidad de los edificios (se pierden bajo la pantalla)

-- kind: roof (casa con tejado), chimney, tower (torre de piedra con chapitel), arch (torre con pasadizo)
L.solids = {
  {x=-300, y=-400, w=300, h=D+400, kind='tower', spire=true},          -- límite izquierdo
  {x=0,    y=560, w=900,  h=D, kind='roof'},                           -- A: inicio
  {x=1080, y=560, w=620,  h=D, kind='roof'},                           -- B
  {x=1340, y=496, w=64,   h=64, kind='chimney'},
  {x=1940, y=480, w=560,  h=D, kind='roof'},                           -- C: primer corchete
  {x=2920, y=520, w=540,  h=D, kind='roof'},                           -- D: tras el doble salto
  {x=3080, y=40,  w=160,  h=360, kind='arch', floor=520},              -- torre con pasadizo
  {x=3460, y=160, w=740,  h=D, kind='roof', tall=true},                -- E: casa alta
  {x=4800, y=300, w=600,  h=D, kind='roof'},                           -- G: tras la carrera
  {x=5520, y=400, w=130,  h=26, kind='balcony'},
  {x=5770, y=500, w=130,  h=26, kind='balcony'},
  {x=6000, y=600, w=1000, h=D, kind='roof'},                           -- H: plazuela final
  {x=7000, y=-500, w=400, h=D+500, kind='tower', spire=true, door=true}, -- límite derecho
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
