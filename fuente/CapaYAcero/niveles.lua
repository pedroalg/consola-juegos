-- ACTOS: la lista de niveles del juego. Para añadir uno: un archivo nivelN.lua (solo datos) y una línea aquí.
local N = {}
N.list = {
  {file='nivel1', num='I',   name='Los tejados de la Villa'},
  {file='nivel2', num='II',  name='El Arenal'},
  {file='nivel3', num='III', name='El Alcázar'},
  {file='nivel4', num='IV',  name='El monasterio'},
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
