-- Datos del circuito: relieve, suelo, muros y trazada. Lo hornea Polvareda-herramientas/circuito.py.
local D = require 'datos.circuito'
local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt
local P = {d = D, L = D.L, W = D.ancho, H = D.alto, medio = D.medio, borde = D.borde}
local W1 = D.ancho + 1

local function leeFloats(f)
  local s, t, n = love.filesystem.read('datos/' .. f), {}, 0
  local u = love.data.unpack
  local fmt, pos = '<' .. ('f'):rep(64), 1
  local total = #s / 4
  while n + 64 <= total do
    local r = {u(fmt, s, pos)}
    for i = 1, 64 do t[n + i] = r[i] end
    n, pos = n + 64, pos + 256
  end
  while n < total do t[n + 1] = u('<f', s, pos); n, pos = n + 1, pos + 4 end
  return t
end
local function leeBytes(f)
  local s, t = love.filesystem.read('datos/' .. f), {}
  local b, n = string.byte, #s
  for i = 1, n, 128 do
    local r = {b(s, i, min(i + 127, n))}
    for k = 1, #r do t[i + k - 1] = r[k] end
  end
  return t
end
local alt, muro, suelo = leeFloats 'alturas.bin', leeBytes 'muro.bin', leeBytes 'suelo.bin'

local function bil(t, x, y)
  x, y = max(0, min(D.ancho - .001, x)), max(0, min(D.alto - .001, y))
  local i, j = floor(x), floor(y)
  local fx, fy = x - i, y - j
  local k = j * W1 + i + 1
  local a, b, c, d = t[k], t[k + 1], t[k + W1], t[k + W1 + 1]
  a = a + (b - a) * fx; c = c + (d - c) * fx
  return a + (c - a) * fy
end
function P.altura(x, y) return bil(alt, x, y) end
-- distancia al muro en metros (negativa = fuera)
function P.muro(x, y) return (bil(muro, x, y) - 127) / 15 end
-- 0 pista, 1 fuera de pista, 2 agua
function P.suelo(x, y)
  x, y = max(0, min(D.ancho, floor(x + .5))), max(0, min(D.alto, floor(y + .5)))
  return suelo[y * W1 + x + 1]
end

-- puntos cada ~2 m: posición, tangente, normal (a la derecha), desvío de la trazada ideal y su curvatura
local q = D.puntos
local n = #q / 4
P.n, P.paso = n, D.L / n
local X, Y, O, K, TX, TY = {}, {}, {}, {}, {}, {}
for i = 0, n - 1 do X[i], Y[i], O[i], K[i] = q[i * 4 + 1], q[i * 4 + 2], q[i * 4 + 3], q[i * 4 + 4] end
for i = 0, n - 1 do
  local a, b = (i + 1) % n, (i - 1) % n
  local dx, dy = X[a] - X[b], Y[a] - Y[b]
  local l = sqrt(dx * dx + dy * dy)
  TX[i], TY[i] = dx / l, dy / l
end
P.X, P.Y, P.O, P.K, P.TX, P.TY = X, Y, O, K, TX, TY

-- punto a s metros y lat metros a la derecha del eje; devuelve x, y, tx, ty
function P.en(s, lat)
  local f = (s % D.L) / P.paso
  local i = floor(f) % n
  local j, t = (i + 1) % n, f - floor(f)
  local tx, ty = TX[i] + (TX[j] - TX[i]) * t, TY[i] + (TY[j] - TY[i]) * t
  local x, y = X[i] + (X[j] - X[i]) * t, Y[i] + (Y[j] - Y[i]) * t
  return x - ty * lat, y + tx * lat, tx, ty
end
function P.trazada(s)
  local f = (s % D.L) / P.paso
  local i = floor(f) % n
  local t = f - floor(f)
  return O[i] + (O[(i + 1) % n] - O[i]) * t
end
-- busca el tramo más cercano alrededor del índice i; devuelve índice, s y desvío lateral
function P.cerca(x, y, i, r)
  local mejor, bi = 1e9, i
  for k = -r, r do
    local j = (i + k) % n
    local dx, dy = x - X[j], y - Y[j]
    local d = dx * dx + dy * dy
    if d < mejor then mejor, bi = d, j end
  end
  local dx, dy = x - X[bi], y - Y[bi]
  return bi, bi * P.paso + dx * TX[bi] + dy * TY[bi], -dx * TY[bi] + dy * TX[bi]
end
return P
