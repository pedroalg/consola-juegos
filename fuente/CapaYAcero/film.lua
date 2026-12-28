-- Animación pintada de Montiel por fotogramas (hojas img/mt_*.png hechas con herramientas/animacion.py).
-- De momento solo en la sala de armas y solo para la pelea: guardia, pasos, tajo, revés, estocada, golpe fuerte y parada.
-- Lo demás (correr por el aire, caer, barrido, herido) sigue con el muñeco de piezas: F.draw devuelve false y lo pinta art.lua.
local lg = love.graphics
local F = {}
local D = require 'film_datos'
local S = 0.56                       -- de la hoja al tamaño del juego
local img, quads = {}, {}
local floor, min, max, abs = math.floor, math.min, math.max, math.abs

local function load(name)
  if img[name] == nil then
    local ok, im = pcall(lg.newImage, 'img/mt_'..name..'.png', {mipmaps=true})
    img[name] = ok and im or false
    if ok then
      im:setFilter('linear', 'linear')
      quads[name] = {}
      local m = D.mov[name]
      for i = 0, m.n-1 do quads[name][i+1] = lg.newQuad((i % m.cols)*D.w, floor(i/m.cols)*D.h, D.w, D.h, im:getDimensions()) end
    end
  end
  return img[name]
end

-- tramos {u0, u1, primer fotograma, último}: u es el avance del gesto de 0 a 1
local function seg(u, t)
  for _, s in ipairs(t) do
    if u < s[2] then return floor(s[3] + (s[4]-s[3])*max(0, (u-s[1])/(s[2]-s[1])) + 0.5) end
  end
  return t[#t][4]
end
local TAJO = {{0, 0.2, 1, 4}, {0.2, 0.5, 4, 8}, {0.5, 1, 8, 10}}
local REVES = {{0, 0.2, 1, 5}, {0.2, 0.55, 5, 9}, {0.55, 1, 9, 11}}
local ESTOCADA = {{0, 0.2, 1, 4}, {0.2, 0.36, 4, 6}, {0.36, 0.62, 6, 7}, {0.62, 1, 7, 10}}
local FUERTE = {{0, 0.3, 3, 6}, {0.3, 0.5, 6, 10}, {0.5, 0.8, 10, 12}, {0.8, 1, 12, 14}}
local PARADA = {{0, 0.22, 1, 5}, {0.22, 0.7, 5, 7}, {0.7, 1, 7, 10}}

function F.pick(p, G)
  if p.dead or p.hurtT > 0 or p.dashT > 0 or (p.slideT or 0) > 0 or not p.ground or p.hang or p.climb or p.rope or p.swing
    or (p.gunT or 0) > 0 or G.noSword or (p.rollT or 0) > 0 then return end
  local a = p.atk
  if a then
    local u = a.t/a.dur
    if a.n == 'h' then return 'fuerte', seg(u, FUERTE) end
    if a.n == 1 then return 'tajo', seg(u, TAJO) end
    if a.n == 2 then return 'reves', seg(u, REVES) end
    if a.n == 3 then return 'estocada', seg(u, ESTOCADA) end
    return
  end
  if p.charging then return 'fuerte', p.charged and 5 or 4 end
  if p.parryT > 0 then return 'parada', seg(1 - p.parryT/0.56, PARADA) end
  if p.guarding then return 'parada', 6 end
  if abs(p.vx) > 40 then
    local name = p.retreat and 'atras' or 'avance'
    local n = D.mov[name].n
    return name, floor(p.runPh*1.9) % n + 1
  end
  return 'guardia', 1
end

function F.draw(p, G)
  local name, i = F.pick(p, G)
  if not name or not load(name) then return false end
  i = max(1, min(D.mov[name].n, i))
  local x, y = p.x + p.w/2, p.y + p.h + 2
  if name == 'guardia' then y = y + math.sin(p.animT*3.2)*0.6 end
  lg.setColor(1, 1, 1, 1)
  lg.draw(img[name], quads[name][i], x, y, 0, p.face*S, S, D.ax, D.ay)
  return true
end

return F
