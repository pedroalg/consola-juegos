-- La sala de armas: un patio llano para probar las peleas contra cada enemigo y cada jefe sin recorrer un capítulo.
-- El rival se cambia llegando a los pendones de cada extremo (derecha: siguiente; izquierda: anterior). La lista y las reglas están en capA.lua.
local L = {}
L.theme = 'toledo'
L.kit = 'to'
L.story = 'capA'
L.sala = true                  -- no es un capítulo: la portada lo llama por su nombre y no tiene final
L.heavy = true
L.lock = true                  -- espadas trabadas: de momento solo aquí, hasta que Pedro las dé por buenas
L.width = 2400
L.camMinX = 0
L.killY = 1250
local D = 1500
L.hooks = {}
L.solids = {
  {x=-300, y=-400, w=300, h=D+400, kind='tower'},
  {x=0, y=720, w=2400, h=D, kind='roof', wall='stone', ivy=false, name='suelo', ground='patio'},
  {x=2400, y=-400, w=300, h=D+400, kind='tower'},
}
L.hazards, L.traps, L.props, L.coins, L.hints, L.enemies = {}, {}, {}, {}, {}, {}
L.start = {x=1200, y=720}
L.checkpoints = {{x=1200, y=720}}
L.door = {x=-9000, y=0}
return L
