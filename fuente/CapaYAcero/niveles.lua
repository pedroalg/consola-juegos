-- La lista de niveles del juego. Los doce primeros son capítulos de la historia y el trece, el epílogo (L.story en su archivo);
-- los demás son escenarios sueltos, a la espera de sus capítulos. Para añadir uno: un archivo nivelN.lua (solo datos) y una línea aquí.
local N = {}
N.list = {
  {file='nivel1', num='1',   name='Los tejados de Madrid'},
  {file='taberna', num='2', name='La Sirena Tuerta'},
  {file='alcazar', num='3', name='El Alcázar duerme', ruta=3},
  {file='toledo', num='4', name='La tarasca'},
  {file='camino', num='5', name='El camino real'},
  {file='arenal', num='6', name='El Arenal'},
  {file='carcel', num='7', name='La casa de los olvidados'},
  {file='galeon', num='8', name='Tres meses tarde'},
  {file='sierra', num='9',  name='La sierra'},
  {file='monasterio', num='10', name='San Blas de la Nieve'},
  {file='ingenio', num='11', name='El Ingenio'},
  {file='valdehierro', num='12', name='La cuenta de don Fadrique'},
  {file='campanario', num='13', name='Cuarenta y tres'},
  {file='armas', num='', name='Sala de armas', sala=true},
  {file='recorrido', num='', name='El recorrido', sala=true},
}
function N.load(i)
  local L = require 'level'
  for k in pairs(L) do L[k] = nil end
  local a = N.list[i]
  package.loaded[a.file] = nil
  for k, v in pairs(require(a.file)) do L[k] = v end
  L.index, L.num, L.name = i, a.num, a.name
  return L
end
return N
