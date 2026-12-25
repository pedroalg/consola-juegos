-- Dibujo compartido por el juego y la caratula.
local A = {}
local lg = love.graphics

A.COLORS = {
  { 0.93, 0.27, 0.27 }, -- larga: rubi
  { 0.24, 0.48, 0.95 }, -- cuadrada: cobalto
  { 0.20, 0.74, 0.45 }, -- te: esmeralda
  { 0.98, 0.56, 0.18 }, -- ese: ambar
  { 0.60, 0.36, 0.90 }, -- zeta: amatista
  { 0.98, 0.82, 0.30 }, -- jota: topacio
  { 0.96, 0.47, 0.70 }, -- ele: rosa
}

local function tone(c, k, a)
  if k <= 1 then lg.setColor(c[1] * k, c[2] * k, c[3] * k, a)
  else
    local t = k - 1
    lg.setColor(c[1] + (1 - c[1]) * t, c[2] + (1 - c[2]) * t, c[3] + (1 - c[3]) * t, a)
  end
end

-- Un cristal tallado: cuatro facetas y un rombo de luz, con junta de plomo.
function A.glass(x, y, s, p, alpha, glow)
  local c = A.COLORS[p]
  alpha, glow = alpha or 1, glow or 0
  local g = s * 0.045
  lg.setColor(0.05, 0.05, 0.09, alpha)
  lg.rectangle("fill", x, y, s, s)
  local l, t, r, b = x + g, y + g, x + s - g, y + s - g
  local mx, my = x + s / 2, y + s / 2
  tone(c, 1.30 + glow, alpha) lg.polygon("fill", l, t, r, t, mx, my)
  tone(c, 1.02 + glow, alpha) lg.polygon("fill", l, t, mx, my, l, b)
  tone(c, 0.80 + glow, alpha) lg.polygon("fill", r, t, r, b, mx, my)
  tone(c, 0.62 + glow, alpha) lg.polygon("fill", l, b, mx, my, r, b)
  local d = s * 0.27
  tone(c, 1.12 + glow, alpha) lg.polygon("fill", mx, my - d, mx + d, my, mx, my + d, mx - d, my)
  tone(c, 1.55 + glow * 0.5, alpha * 0.8) lg.polygon("fill", mx, my - d, mx, my, mx - d, my)
end

-- Vidriera redonda: diez petalos que se encienden, uno por linea.
function A.rose(cx, cy, R, lit, t, strength)
  strength = strength or 1
  local n = 10
  lg.push()
  lg.translate(cx, cy)
  for i = 1, n do
    local a = (i - 1) / n * 2 * math.pi - math.pi / 2
    local on = math.max(0, math.min(1, lit - i + 1))
    local pulse = 0.05 * math.sin(t * 1.3 + i * 1.7)
    local al = (0.10 + on * (0.42 + pulse)) * strength
    lg.push()
    lg.rotate(a)
    local c1 = A.COLORS[(i - 1) % 7 + 1]
    local c2 = A.COLORS[(i + 2) % 7 + 1]
    local w = math.pi / n * 0.94
    -- petalo exterior
    tone(c1, 0.8, al)
    lg.polygon("fill", R * 0.60 * math.cos(w), -R * 0.60 * math.sin(w), R * 0.93 * math.cos(w), -R * 0.93 * math.sin(w), R, 0, R * 0.60, 0)
    tone(c1, 0.6, al)
    lg.polygon("fill", R * 0.60 * math.cos(w), R * 0.60 * math.sin(w), R * 0.93 * math.cos(w), R * 0.93 * math.sin(w), R, 0, R * 0.60, 0)
    -- petalo interior
    tone(c2, 0.8, al)
    lg.polygon("fill", R * 0.20, 0, R * 0.40, -R * 0.11, R * 0.57, 0)
    tone(c2, 0.6, al)
    lg.polygon("fill", R * 0.20, 0, R * 0.40, R * 0.11, R * 0.57, 0)
    lg.pop()
  end
  tone(A.COLORS[6], 1, (0.12 + 0.03 * lit) * strength)
  lg.circle("fill", 0, 0, R * 0.16, 40)
  lg.pop()
end

return A
