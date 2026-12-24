-- La lista de niveles del juego. El primero es el capítulo 1 de la historia (L.story en su archivo);
-- los demás son escenarios sueltos, a la espera de sus capítulos. Para añadir uno: un archivo nivelN.lua (solo datos) y una línea aquí.
local N = {}
N.list = {
  {file='nivel1', num='1',   name='Los tejados de Madrid'},
  {file='nivel2', num='2',  name='El Arenal'},
  {file='nivel3', num='3', name='El Alcázar'},
  {file='nivel4', num='4',  name='El monasterio'},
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
