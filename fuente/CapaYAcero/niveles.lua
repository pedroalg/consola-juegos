-- La lista de niveles del juego: los capítulos de la historia, el epílogo (L.epilogue) y las salas de práctica. Para añadir un capítulo:
-- su archivo de nivel, su guion y una línea aquí. EL NÚMERO SALE DE ESTA LISTA (y con él todos los «Capítulo N» que se ven, aunque el
-- guion del capítulo diga otro): por eso cap9.lua es hoy el capítulo 12. borrador=true añade «(borrador)» al nombre de la portada.
local N = {}
N.list = {
  {file='nivel1', name='Los tejados de Madrid'},
  {file='taberna', name='La Sirena Tuerta'},
  {file='alcazar', name='El Alcázar duerme', ruta=3},
  {file='corral', name='El corral de comedias'},
  {file='toledo', name='La tarasca'},
  {file='camino', name='El camino real'},
  {file='brigida', name='Santa Brígida', borrador=true},
  {file='arenal', name='El Arenal'},
  {file='carcel', name='La casa de los olvidados'},
  {file='galeon', name='Tres meses tarde'},
  {file='marea', name='La marea', borrador=true},
  {file='sierra', name='La sierra'},
  {file='monasterio', name='San Blas de la Nieve'},
  {file='ingenio', name='El Ingenio'},
  {file='acueducto', name='El acueducto', borrador=true},
  {file='valdehierro', name='La cuenta de don Fadrique'},
  {file='campanario', name='Cuarenta y tres'},
  {file='armas', name='Sala de armas', sala=true},
  {file='recorrido', name='El recorrido', sala=true},
  {file='laberinto', name='El laberinto', sala=true},
}
for i, a in ipairs(N.list) do a.num = a.sala and '' or tostring(i); a.title = a.name; if a.borrador then a.name = a.name..' (borrador)' end end
-- el orden que tenía la lista hasta la 2.70, para las partidas guardadas con un número
N.old = {'nivel1', 'taberna', 'alcazar', 'toledo', 'camino', 'arenal', 'carcel', 'galeon', 'sierra', 'monasterio', 'ingenio', 'valdehierro', 'campanario', 'armas', 'recorrido'}
-- lo guardado en acto.txt -> puesto en la lista de hoy: el nombre del archivo o, si es de antes, un número
function N.find(s)
  s = tostring(s or ''):match('^%s*(.-)%s*$')
  s = N.old[tonumber(s) or 0] or s
  for i, a in ipairs(N.list) do if a.file == s then return i end end
  return 1
end
local ORD = {'PRIMERO', 'SEGUNDO', 'TERCERO', 'CUARTO', 'QUINTO', 'SEXTO', 'SÉPTIMO', 'OCTAVO', 'NOVENO', 'DÉCIMO', 'UNDÉCIMO', 'DUODÉCIMO',
  'DECIMOTERCERO', 'DECIMOCUARTO', 'DECIMOQUINTO', 'DECIMOSEXTO', 'DECIMOSÉPTIMO', 'DECIMOCTAVO', 'DECIMONOVENO', 'VIGÉSIMO'}
-- los rótulos con número: el de la página del principio y el que anuncia el capítulo siguiente
function N.chapter(txt) local L = require 'level'; local o = ORD[tonumber(L.num) or 0]; return (o and txt:find('^CAPÍTULO')) and 'CAPÍTULO '..o or txt end
function N.following(title, sub)
  local a = N.list[(require('level').index or 0) + 1]
  if a and title:find('^Capítulo %d') then return 'Capítulo '..a.num, a.title end
  return title, sub
end
function N.load(i)
  local L = require 'level'
  for k in pairs(L) do L[k] = nil end
  local a = N.list[i]
  package.loaded[a.file] = nil
  for k, v in pairs(require(a.file)) do L[k] = v end
  L.index, L.num, L.name = i, a.num, a.name
  local b = N.list[i+1]
  if L.outro and b and L.outro:find('^Continuará en el capítulo') then L.outro = 'Continuará en el capítulo '..b.num..': '..b.title end
  return L
end
return N
