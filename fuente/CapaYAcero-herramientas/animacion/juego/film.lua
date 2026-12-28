-- Animación pintada de Montiel por fotogramas (hojas img/mt_*.png hechas con herramientas/animacion.py).
-- Cubre todo lo que hace Montiel. Si F.draw devuelve false (sin espada y con el cuchillo en la mano, o falta una hoja),
-- art.lua pinta el muñeco de piezas de siempre.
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
      for i = 0, m.n-1 do quads[name][i+1] = lg.newQuad((i % m.cols)*m.w, floor(i/m.cols)*m.h, m.w, m.h, im:getDimensions()) end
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

local MUERTE = {{0, 0.75, 1, 14}, {0.75, 1, 14, 15}}
local clamp01 = function(v) return max(0, min(1, v)) end

-- devuelve hoja, fotograma y, si hace falta, giro (voltereta)
function F.pick(p, G)
  local spd = abs(p.vx)
  local calm = (p.sheathK or 0) > 0.5 or G.noSword
  if p.dead then return 'muerte', seg(clamp01((1.3 - (p.deadT or 0))/1.1), MUERTE) end
  if p.hurtT > 0 then return 'herido', 4 + floor(clamp01(1 - p.hurtT/0.32)*2.99) end
  if (p.rollT or 0) > 0 then return 'salto', 5, (1 - p.rollT/0.34)*6.283 end
  if (p.slideT or 0) > 0 then return 'barrido', p.slideT > 0.4 and 3 or (p.slideT < 0.07 and 8 or 5) end
  if p.dashT > 0 then return 'estocada', 6 end
  if (p.gunT or 0) > 0 then return 'pistola', p.gunT > 0.33 and 3 or (p.gunT > 0.1 and 6 or 4) end
  if G.noSword and (p.atk or p.parryT > 0 or p.guarding or p.charging) then return end   -- sin espada, el cuchillo: muñeco de piezas
  if p.parryT > 0 then return 'parada', seg(1 - p.parryT/0.56, PARADA) end
  if p.guarding then return 'parada', 6 end
  local a = p.atk
  if a then
    local u = a.t/a.dur
    if a.n == 'h' then return 'fuerte', seg(u, FUERTE) end
    if a.n == 1 then return 'tajo', seg(u, TAJO) end
    if a.n == 2 then return 'reves', seg(u, REVES) end
    if a.n == 3 then return 'estocada', seg(u, ESTOCADA) end
    if a.n == 'down' then return 'picado', 2 end
    return 'aire', u < 0.2 and 1 or 2
  end
  if p.charging then return 'fuerte', p.charged and 5 or 4 end
  if p.rope or p.swing or p.hang then return 'colgado', 3 end
  if p.climb then return 'trepar', 2 + floor(clamp01((p.climb.t or 0)*4)*1.99) end
  if p.sliding then return 'salto', 5 end
  if not p.ground then
    if (p.airT or 1) < 0.09 and p.vy < 0 then return 'salto', 1 end
    if p.vy < -180 then return 'salto', 7 end
    if p.vy < 260 then return 'salto', 6 end
    return 'salto', 5
  end
  if (p.landT or 0) > 0.05 then return 'agachado', 3 end
  if p.retreat and spd > 40 then return 'atras', floor(p.runPh*1.9) % D.mov.atras.n + 1 end
  if spd > 40 then
    if calm then
      return 'trote', floor(p.runPh/6.2832*D.mov.trote.n) % D.mov.trote.n + 1
    end
    if p.foeDir and spd < 260 then return 'avance', floor(p.runPh*1.9) % D.mov.avance.n + 1 end
    return 'correr', floor(p.runPh/6.2832*D.mov.correr.n) % D.mov.correr.n + 1   -- un ciclo de la hoja por cada ciclo de zancada
  end
  if calm then
    local c = (p.animT + 3) % 9
    if c > 5 and c < 6.6 then return 'reposo', 4 + floor((c-5)/1.6*7.99) end
    return 'reposo', 2
  end
  local sk = p.sheathK or 0
  if sk > 0.05 then return 'envaina', 1 + floor(clamp01(sk/0.5)*8.99) end
  if (p.killT or 0) > 0 and p.killT < 0.95 then return 'limpia', 2 + floor((1 - p.killT/0.95)*5.99) end
  return 'guardia', 1
end

function F.draw(p, G)
  local name, i, rot = F.pick(p, G)
  if not name or not load(name) then return false end
  local m = D.mov[name]
  i = max(1, min(m.n, i))
  local x, y = p.x + p.w/2, p.y + p.h + 2
  if name == 'guardia' then y = y + math.sin(p.animT*3.2)*0.6 end
  lg.setColor(1, 1, 1, 1)
  if rot then
    -- voltereta: gira sobre el centro del cuerpo
    lg.push(); lg.translate(x, y - 34); lg.rotate(rot*p.face)
    lg.draw(img[name], quads[name][i], 0, 34, 0, p.face*S, S, m.ax, m.ay)
    lg.pop()
  else
    lg.draw(img[name], quads[name][i], x, y, 0, p.face*S, S, m.ax, m.ay)
  end
  return true
end

return F
