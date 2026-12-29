-- KIT · TOLEDO (capítulo 4): el puente, las calles del Corpus, la forja y el patio de la escuela.
-- Suelos de piedra a pleno sol y toldos de lona pintados (img/toldos.png). Lo demás (arcos, rejas, balcones) es del kit común.
-- Un nivel lo usa con L.kit = 'to': art.lua busca aquí cada kind antes que en K.solid.
local K = require 'kit'
require 'kit_taberna'
local lg = love.graphics
local sin, min, max, floor = math.sin, math.min, math.max, math.floor
local O = {}
K.to = O
local T = K.tb

local function rect(x, y, w, h) lg.rectangle('fill', x, y, w, h) end
local function clip(s)
  local v = K.view
  local x0, y0 = max(s.x, v.x0), max(s.y, v.y0 - 60)
  local x1, y1 = min(s.x + s.w, v.x1), min(s.y + s.h, v.y1 + 60)
  return x0, y0, x1 - x0, y1 - y0
end

-- suelos: sillares del puente y de las cuestas, empedrado de la calle, losas tiznadas de la forja y barro cocido del patio
local GROUND = {
  stone = {body={0.66, 0.56, 0.42}, top={0.9, 0.8, 0.62}, tex='stone', band=30},
  street = {body={0.4, 0.35, 0.3}, top={0.66, 0.61, 0.53}, tex='stone', band=22},
  forge = {body={0.2, 0.18, 0.17}, top={0.36, 0.33, 0.31}, tex='stone', band=20},
  patio = {body={0.42, 0.27, 0.2}, top={0.72, 0.47, 0.34}, tex='brick', band=20},
  road = {body={0.62, 0.47, 0.31}, top={0.93, 0.78, 0.54}, tex='plaster', btex='rock', band=16},      -- capítulo 5: la tierra del camino real
  mud = {body={0.3, 0.27, 0.25}, top={0.44, 0.41, 0.36}, tex='plaster', btex='rock', band=16},      -- el fango de las salinas (2.71)
  yard = {body={0.34, 0.3, 0.28}, top={0.56, 0.52, 0.47}, tex='stone', band=20},        -- y el empedrado de la venta
}
function O.roof(s, i)
  local x, y, w, h = clip(s)
  if w <= 0 or h <= 0 then return end
  local g = GROUND[s.ground or 'stone']
  K.fill(g.btex or 'stone', x, y, w, h, g.body, 1, 0, 0, 512)
  lg.setColor(0, 0, 0, 0.5); lg.draw(K.gradUp, x, s.y + g.band, 0, w, 260/64)               -- se oscurece hacia abajo
  if h > g.band + 260 then lg.setColor(0, 0, 0, 0.5); rect(x, s.y + g.band + 260, w, y + h - (s.y + g.band + 260)) end
  K.fill(g.tex, x, s.y, w, min(g.band, s.h), g.top, 1, 0, s.y, 256)
  lg.setColor(1, 0.97, 0.85, 0.35); rect(x, s.y, w, 2)
  lg.setColor(0, 0, 0, 0.35); rect(x, s.y + g.band, w, 4)
  -- cantos: una sombra fina donde el suelo se corta
  lg.setColor(0, 0, 0, 0.3)
  if s.x >= K.view.x0 then rect(s.x, s.y, 4, h) end
  if s.x + s.w <= K.view.x1 then rect(s.x + s.w - 4, s.y, 4, h) end
end

-- toldo de lona: solo la tela de la pieza pintada (sin los postes), con sus dos vientos de soga hacia las fachadas
local function awning(name, s, ox, oy)
  local b = K.box and K.box[name]
  if not b then return false end
  O.q = O.q or {}
  if not O.q[name] then
    local iw, ih = K.img[name]:getDimensions()
    O.q[name] = lg.newQuad(b[1], b[2], b[3], b[4]*0.5, iw, ih)
  end
  local w = s.w + 34
  local sx = w/b[3]
  local x, y = s.x - 17 + ox, s.y - b[4]*0.2*sx + oy
  K.ropeLine(x + 6, y + 6, x - 34, y - 78, 5, 0.9)
  K.ropeLine(x + w - 6, y + 6, x + w + 34, y - 78, 5, 0.9)
  lg.setColor(1, 1, 1)
  lg.draw(K.img[name], O.q[name], x, y, 0, sx, sx*1.25)
  return true
end

function O.plank(s, i)
  if s.name == 'tar' or s.name == 'tarn' then return end      -- el lomo y la cabeza de la tarasca los pinta cap4.lua
  if s.awning and awning('awning', s, 0, 0) then return end
  K.solid.plank(s, i)
end

function O.crumble(s, i)
  local ox, oy = 0, 0
  if s.ct then ox = sin(K.t*70)*2.2; oy = (0.5 - s.ct)*10 end
  if not awning('awningOld', s, ox, oy) then K.solid.crumble(s, i) end
end

-- capítulo 5: sólidos que pinta el guion (carros, peñas, tablas) y el tronco cruzado que hace de reja en el camino
function O.none() end
function O.gate(s, i)
  if not s.trunk then return K.solid.gate(s, i) end
  local k = s.openT or 0
  T.spr('trunk', s.x + s.w/2, s.y + s.h + 4 + k*60, 250, nil, 0.5, 1, 0, 1 - k, 1)
end

return O
