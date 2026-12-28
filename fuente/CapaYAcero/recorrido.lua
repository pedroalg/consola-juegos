-- El recorrido: pista de prueba para los movimientos de soltura.lua (correr por la pared, barras, brincos). En gris a propósito:
-- las piezas las pinta capR.lua (K.gr) hasta que Pedro diga si le gusta cómo se siente.
local L = {}
L.theme = 'toledo'
L.kit = 'gr'
L.story = 'capR'
L.sala = true
L.sub = 'para probar los movimientos nuevos'
L.soltura = true
L.heavy = true
L.width = 9300
L.camMinX = 0
L.killY = 1050
local D = 900
local function floor(x0, x1, y, name) return {x=x0, y=y, w=x1-x0, h=D, kind='wall', name=name} end
L.solids = {
  {x=-300, y=-900, w=300, h=2400, kind='wall'},
  -- 1. cajas
  floor(0, 1500, 600, 'uno'),
  {x=640, y=554, w=70, h=46, kind='box'}, {x=900, y=542, w=70, h=58, kind='box'}, {x=1130, y=554, w=150, h=46, kind='box'},
  -- 2. la pared
  floor(2440, 2980, 600, 'dos'),
  -- 3. las barras
  floor(4180, 4700, 560, 'tres'),
  -- 4. muro arriba y caída larga
  floor(4700, 5080, 190, 'cuatro'),
  floor(5080, 5760, 600, 'cinco'),
  {x=5420, y=548, w=70, h=52, kind='box'},
  -- 5. todo seguido
  floor(8380, 9300, 560, 'seis'),
  {x=9300, y=-900, w=300, h=2400, kind='wall'},
}
L.runwalls = {
  {x=1440, y=250, w=1060, h=390},
  {x=5720, y=230, w=760, h=410},
  {x=7180, y=130, w=720, h=430},
}
L.bars = {
  {x=3190, y=360}, {x=3530, y=340}, {x=3870, y=330},
  {x=6690, y=330}, {x=7030, y=300},
  {x=7990, y=230},
}
L.hazards, L.traps, L.props, L.coins, L.enemies, L.hooks = {}, {}, {}, {}, {}, nil
L.start = {x=160, y=600}
L.checkpoints = {{x=160, y=600}, {x=2600, y=600}, {x=4320, y=560}, {x=5200, y=600}}
L.hints = {
  {x=420, y=600, txt='Corre contra las cajas: Montiel las pasa solo de un brinco'},
  {x=1340, y=600, txt='Salta hacia la pared rayada sin dejar de correr. Antes de que se acabe, SALTO otra vez'},
  {x=2860, y=600, txt='Salta a la barra: se agarra solo. SALTO para lanzarte a la siguiente'},
  {x=4520, y=560, txt='Salta contra el muro y sigue empujando: sube corriendo hasta el borde'},
  {x=5640, y=600, txt='Ahora todo seguido, sin pararte'},
}
L.door = {x=9120, y=560}
return L
