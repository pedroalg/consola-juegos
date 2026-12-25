-- La ciudad: calles, alturas, obstáculos y semáforos. Los datos los genera ciudad.py en datos/plano.lua.
local D = love.filesystem.load('datos/plano.lua')()
local floor, abs, sqrt, min, max = math.floor, math.abs, math.sqrt, math.min, math.max
local Q = {d = D, t = 0}
local X, Y, HR = D.X, D.Y, D.media
Q.DIR = {{1, 0}, {0, 1}, {-1, 0}, {0, -1}}            -- este, sur, oeste, norte
local DIR = Q.DIR

-- ¿hay calle entre el cruce (i, j) y el siguiente en la dirección d?
function Q.hay(i, j, d)
  if d == 1 then return i >= 1 and i < #X and not D.quitaH[i .. ',' .. j]
  elseif d == 2 then return j >= 1 and j < #Y and not D.quitaV[i .. ',' .. j]
  elseif d == 3 then return Q.hay(i - 1, j, 1) else return Q.hay(i, j - 1, 2) end
end
local calles, grado = {}, {}
for i = 1, #X do
  calles[i], grado[i] = {}, {}
  for j = 1, #Y do
    local c, n = {}, 0
    for d = 1, 4 do c[d] = Q.hay(i, j, d); if c[d] then n = n + 1 end end
    calles[i][j], grado[i][j] = c, n
  end
end
Q.calles, Q.grado = calles, grado

-- Altura del suelo -----------------------------------------------------------
local xa, xb, ya, yb, B = X[1] - HR, X[#X] + HR, Y[1] - HR, Y[#Y] + HR, D.bordillo
local function tramo(l, v)                             -- calle más cercana y tramo en el que cae
  local n = #l
  for i = 1, n do
    if v < l[i] + HR then return i, v > l[i] - HR end
  end
  return n, false
end
function Q.calzada(x, y)
  if x < xa or x > xb or y < ya or y > yb then return false end
  local i, eni = tramo(X, x)
  local j, enj = tramo(Y, y)
  if eni and enj then return true end
  if eni then return calles[i][max(1, j - 1)][2] end     -- entre los cruces j-1 y j
  if enj then return calles[max(1, i - 1)][j][1] end
  return false
end
function Q.altura(x, y)
  if y > D.costa and x > D.playa then return B - (y - D.costa) * .05 end
  return Q.calzada(x, y) and 0 or B
end
function Q.arena(x, y) return y > D.costa and x > D.playa end

local ZONAS = {{'El Muelle', -99, 192, 170, 400}, {'Playa Clara', 170, 192, 999, 400}, {'Plaza de la Sal', 170, 78, 246, 192}, {'El Ensanche', 246, -99, 318, 192}, {'Las Lomas', 318, -99, 999, 138}, {'Barrio Nuevo', 318, 138, 999, 192}, {'El Mercado', 104, 138, 170, 192}, {'Casco Viejo', -99, -99, 246, 192}}
function Q.zona(x, y) for _, z in ipairs(ZONAS) do if x >= z[2] and x < z[4] and y >= z[3] and y < z[5] then return z[1] end end return 'Candela' end

-- Obstáculos: cajas y círculos repartidos en celdas de 8 m ------------------------
local LC = 8
local celda = {}
local function clave(i, j) return i * 4096 + j end
local function mete(o, x0, y0, x1, y1)
  for i = floor(max(-60, x0) / LC), floor(min(480, x1) / LC) do for j = floor(max(-60, y0) / LC), floor(min(330, y1) / LC) do
    local k = clave(i, j)
    local c = celda[k]
    if not c then c = {}; celda[k] = c end
    c[#c + 1] = o
  end end
end
for _, b in ipairs(D.cajas) do mete(b, b[1] - 1.6, b[2] - 1.6, b[3] + 1.6, b[4] + 1.6) end
for _, c in ipairs(D.circulos) do mete(c, c[1] - c[3] - 1.6, c[2] - c[3] - 1.6, c[1] + c[3] + 1.6, c[2] + c[3] + 1.6) end
-- saca un círculo de radio r (hasta 1,6) de los obstáculos. Devuelve la posición corregida y la normal del último golpe
function Q.choca(x, y, r)
  local c = celda[clave(floor(x / LC), floor(y / LC))]
  if not c then return x, y end
  local nx, ny
  for k = 1, #c do
    local o = c[k]
    if o[4] then
      local px, py = max(o[1], min(o[3], x)), max(o[2], min(o[4], y))
      local dx, dy = x - px, y - py
      local d2 = dx * dx + dy * dy
      if d2 < r * r then
        if d2 > 1e-8 then
          local d = sqrt(d2); nx, ny = dx / d, dy / d
          x, y = px + nx * r, py + ny * r
        else                                             -- el centro está dentro: sale por el lado más próximo
          local a, b, e, f = x - o[1], o[3] - x, y - o[2], o[4] - y
          local m = min(a, b, e, f)
          if m == a then nx, ny, x = -1, 0, o[1] - r elseif m == b then nx, ny, x = 1, 0, o[3] + r
          elseif m == e then nx, ny, y = 0, -1, o[2] - r else nx, ny, y = 0, 1, o[4] + r end
        end
      end
    else
      local dx, dy, s = x - o[1], y - o[2], r + o[3]
      local d2 = dx * dx + dy * dy
      if d2 < s * s and d2 > 1e-8 then
        local d = sqrt(d2); nx, ny = dx / d, dy / d
        x, y = o[1] + nx * s, o[2] + ny * s
      end
    end
  end
  return x, y, nx, ny
end

-- Semáforos: 'v' verde, 'a' ámbar, 'r' rojo, para quien llega en la dirección d ---------
local CICLO = 15
function Q.semaforo(i, j, d)
  if grado[i][j] < 3 then return 'v' end
  local t = (Q.t + (i * 3 + j * 5) % 7 * 2.1) % CICLO
  if d % 2 == 0 then t = (t + CICLO / 2) % CICLO end
  return t < 5.2 and 'v' or t < 6.4 and 'a' or 'r'
end
return Q
