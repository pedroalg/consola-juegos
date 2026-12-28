-- El recorrido: pista de prueba para los movimientos de soltura.lua, sobre los tejados de Madrid y con las piezas ya pintadas del capítulo 1.
-- Lo propio (fachadas claras por las que se corre, sogas, viga y tapiz) lo pinta capR.lua.
local L = {}
L.theme = 'villa'
L.story = 'capR'
L.sala = true
L.sub = 'para probar los movimientos nuevos'
L.soltura = true
L.heavy = true
L.width = 11700
L.camMinX = 0
L.killY = 1050
local D = 1500
local function roof(x0, x1, y, name, wall) return {x=x0, y=y, w=x1-x0, h=D, kind='roof', wall=wall, name=name, ivy=false} end
local function chim(x, y, w, h) return {x=x, y=y, w=w, h=h, kind='chimney'} end
L.solids = {
  {x=-300, y=-900, w=300, h=2400, kind='tower', spire=true},
  -- 1. chimeneas bajas
  roof(0, 1500, 600, 'uno', 'plaster1'),
  chim(640, 554, 70, 46), chim(900, 542, 70, 58), chim(1130, 554, 150, 46),
  -- 2. la fachada
  roof(2440, 2980, 600, 'dos', 'brick'),
  -- 3. las sogas
  roof(4180, 4700, 560, 'tres', 'plaster2'),
  -- 4. muro arriba y caída larga
  roof(4700, 5080, 190, 'cuatro', 'stone'),
  roof(5080, 5760, 600, 'cinco', 'plaster3'),
  chim(5420, 548, 70, 52),
  -- 5. todo seguido
  roof(8380, 9400, 560, 'seis', 'plaster1'),
  -- 6. entre dos muros
  {x=9100, y=-150, w=120, h=590, kind='arch'},
  roof(9400, 9660, 60, 'siete', 'stone'),
  -- 7. la viga
  {x=9660, y=60, w=500, h=14, kind='none', beam=true, name='viga'},
  roof(10160, 10460, 60, 'ocho', 'brick'),
  -- 8. el tapiz
  roof(10960, 11700, 700, 'nueve', 'plaster2'),
  {x=11700, y=-900, w=300, h=2400, kind='tower'},
}
-- fachadas del fondo por las que se corre (capR las pinta más claras que el resto)
L.runwalls = {
  {x=1440, y=250, w=1060, h=390},
  {x=5720, y=230, w=760, h=410},
  {x=7180, y=70, w=720, h=490},
}
-- sogas: la punta en reposo. LINES (capR) dice de qué maroma cuelga cada una
L.bars = {
  {x=3190, y=360}, {x=3530, y=340}, {x=3870, y=330},
  {x=6690, y=330}, {x=7030, y=300},
  {x=7990, y=230},
}
L.tapices = {{x=10560, y=110, w=150, h=600}}
L.back = {
  {kind='tower', x=2890, top=40,   w=110, h=1700, wall='stone'},
  {kind='tower', x=4195, top=20,   w=110, h=1700, wall='brick'},
  {kind='tower', x=8330, top=-90,  w=110, h=1700, wall='stone'},
  {kind='house', x=10480, top=40,  w=320, h=1600, wall='plaster3'},
}
L.hazards, L.traps, L.props, L.coins, L.enemies, L.hooks = {}, {}, {}, {}, {}, nil
L.start = {x=160, y=600}
L.checkpoints = {{x=160, y=600}, {x=2600, y=600}, {x=4320, y=560}, {x=5200, y=600}, {x=8560, y=560}, {x=10240, y=60}}
L.hints = {
  {x=420, y=600, txt='Corre contra las chimeneas bajas: Montiel las pasa solo de un brinco'},
  {x=1340, y=600, txt='Salta hacia la casa grande del fondo sin dejar de correr: Montiel corre por su fachada. Antes de que se acabe, SALTO'},
  {x=2860, y=600, txt='Salta a la soga: se agarra solo. SALTO para lanzarte a la siguiente'},
  {x=4520, y=560, txt='Salta contra el muro y sigue empujando: sube corriendo hasta el borde'},
  {x=5640, y=600, txt='Ahora todo seguido, sin pararte'},
  {x=8900, y=560, txt='Entre la torre y la casa: salta contra un muro y, al subir, SALTO hacia el otro'},
  {x=9560, y=60, txt='La viga se cruza despacio'},
  {x=10330, y=60, txt='Salta al tapiz: Montiel clava el acero y baja rasgándolo. SALTO para soltarte'},
}
L.door = {x=11520, y=700}
return L
