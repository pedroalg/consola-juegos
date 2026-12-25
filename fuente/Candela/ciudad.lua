-- La ciudad: el centro de Madrid sobre su plano real. Los datos los genera madrid.py: datos/plano.lua (calles, nudos, trozos)
-- y datos/mapa.png (1 px por metro: rojo = distancia a la pared más cercana, verde = tipo de suelo).
local D = love.filesystem.load('datos/plano.lua')()
local ffi = require 'ffi'
local floor, abs, sqrt, min, max, atan2 = math.floor, math.abs, math.sqrt, math.min, math.max, math.atan2
local Q = {d = D, t = 0}
Q.DIR = {{1, 0}, {0, 1}, {-1, 0}, {0, -1}}            -- este, sur, oeste, norte

-- Mapa -------------------------------------------------------------------------
local img = love.image.newImageData('datos/mapa.png')
local W, H = img:getDimensions()
local px = ffi.cast('uint8_t*', img:getFFIPointer())
Q.mapa = img
-- distancia a lo macizo (edificios, agua, borde): positiva en lo libre
local function sdf(x, y)
  local fx, fy = x - .5, y - .5
  local i, j = floor(fx), floor(fy)
  if i < 0 or j < 0 or i >= W - 1 or j >= H - 1 then return x > W + 40 and 9 or -4 end      -- más allá, al este, están los interiores de los locales
  local u, v, o = fx - i, fy - j, (j * W + i) * 4
  return ((px[o] * (1 - u) + px[o + 4] * u) * (1 - v) + (px[o + W * 4] * (1 - u) + px[o + W * 4 + 4] * u) * v - 128) / 14
end
Q.sdf = sdf
local function tipo(x, y)
  local i, j = floor(x), floor(y)
  if i < 0 or j < 0 or i >= W or j >= H then return 0 end
  return px[(j * W + i) * 4 + 1]
end
function Q.calzada(x, y) return tipo(x, y) == 255 end
function Q.hierba(x, y) return tipo(x, y) == 150 end
function Q.peatonal(x, y) return tipo(x, y) == 100 end
function Q.altura(x, y) return tipo(x, y) == 255 and 0 or D.bordillo end
function Q.arena() return false end
function Q.dentro(x, y) return x > 3 and y > 3 and x < W - 3 and y < H - 3 end

-- Red de calles: nudos y tramos ---------------------------------------------------
local nudos, tramos, sale, anda = D.nudos, {}, {}, {}      -- sale: por dónde puede salir un coche de cada nudo; anda: por dónde, quien va a pie
for n = 1, #nudos do sale[n], anda[n] = {}, {} end
for k, t in ipairs(D.tramos) do
  local p, f, L = {}, t[7], 0
  for i = 1, #f, 2 do p[#p + 1] = {f[i], f[i + 1]} end
  local ac = {0}
  for i = 2, #p do L = L + sqrt((p[i][1] - p[i - 1][1]) ^ 2 + (p[i][2] - p[i - 1][2]) ^ 2); ac[i] = L end
  local o = {k = k, a = t[1], b = t[2], media = t[3], unico = t[4] == 1, nombre = t[5], clase = t[6], p = p, ac = ac, L = L}
  tramos[k] = o
  anda[o.a][#anda[o.a] + 1] = {t = o, s = 1}; anda[o.b][#anda[o.b] + 1] = {t = o, s = -1}
  if o.clase > 0 then                                    -- clase 0: calle peatonal, sin coches
    sale[o.a][#sale[o.a] + 1] = {t = o, s = 1}
    if not o.unico then sale[o.b][#sale[o.b] + 1] = {t = o, s = -1} end
  end
end
-- el tráfico no entra en calles sin salida: se quitan de `sale` hasta que no quede ninguna (t.ok[sentido] dice si se circula)
local quitado = true
while quitado do
  quitado = false
  for n = 1, #nudos do
    local l = sale[n]
    for k = #l, 1, -1 do
      local s, hay = l[k], false
      for _, q in ipairs(sale[s.s > 0 and s.t.b or s.t.a]) do if q.t ~= s.t then hay = true break end end
      if not hay then table.remove(l, k); quitado = true end
    end
  end
end
for n = 1, #nudos do for _, s in ipairs(sale[n]) do s.t.ok = s.t.ok or {}; s.t.ok[s.s] = true end end
Q.nudos, Q.tramos, Q.sale, Q.anda = nudos, tramos, sale, anda
-- punto del tramo a s metros de su principio, y hacia dónde va
function Q.punto(t, s)
  local p, ac = t.p, t.ac
  s = max(0, min(t.L, s))
  local i = 1
  while i < #p - 1 and ac[i + 1] < s do i = i + 1 end
  local a, b = p[i], p[i + 1]
  local l = ac[i + 1] - ac[i]
  local dx, dy = (b[1] - a[1]) / l, (b[2] - a[2]) / l
  return a[1] + dx * (s - ac[i]), a[2] + dy * (s - ac[i]), dx, dy
end
-- cuánto se aparta del eje quien circula (a su derecha), y cuánto se recorta el tramo junto a los cruces
function Q.aparte(t) return t.unico and (t.media < 5 and -.55 or 0) or min(t.media / 2 - .2, 2.6) end
function Q.recorte(t) return min(t.L * .34, max(t.media, 4.5) + 2.5) end
-- puntos del carril de un tramo en un sentido (1: de a hacia b), ya apartados a la derecha
local carriles = {}
function Q.carril(t, sen)
  local key = t.k * sen
  local c = carriles[key]
  if c then return c end
  local rec, off = Q.recorte(t), Q.aparte(t)
  local ss = {rec}
  for i = 2, #t.p - 1 do if t.ac[i] > rec + 1.5 and t.ac[i] < t.L - rec - 1.5 then ss[#ss + 1] = t.ac[i] end end
  ss[#ss + 1] = t.L - rec
  c = {}
  for i, s in ipairs(ss) do
    local x, y, dx, dy = Q.punto(t, s)
    if i > 1 and i < #ss then                              -- en un quiebro, la dirección media
      local _, _, ex, ey = Q.punto(t, s - .5); dx, dy = dx + ex, dy + ey
      local l = sqrt(dx * dx + dy * dy); dx, dy = dx / l, dy / l
    end
    c[#c + 1] = {x - dy * off * sen, y + dx * off * sen}
  end
  if sen < 0 then local r = {}; for i = #c, 1, -1 do r[#r + 1] = c[i] end c = r end
  carriles[key] = c
  return c
end
function Q.fin(t, sen) return sen > 0 and t.b or t.a end
function Q.principio(t, sen) return sen > 0 and t.a or t.b end

-- tramos por celdas de 120 m, para buscar los que hay cerca de un punto
local LT = 120
local rej = {}
local function cl(i, j) return i * 1024 + j end
for _, t in ipairs(tramos) do
  local visto = {}
  for s = 0, t.L + 9, 10 do
    local x, y = Q.punto(t, s)
    local k = cl(floor(x / LT), floor(y / LT))
    if not visto[k] then visto[k] = true; rej[k] = rej[k] or {}; rej[k][#rej[k] + 1] = t end
  end
end
local alred = {}
function Q.cercanos(x, y)
  local i, j = floor(x / LT), floor(y / LT)
  local k = cl(i, j)
  local l = alred[k]
  if l then return l end
  l = {}
  local ya = {}
  for a = -1, 1 do for b = -1, 1 do
    for _, t in ipairs(rej[cl(i + a, j + b)] or {}) do if not ya[t] then ya[t] = true; l[#l + 1] = t end end
  end end
  alred[k] = l
  return l
end
-- el tramo más cercano: tramo, distancia, metros desde su principio, y a qué lado queda el punto (+ derecha yendo de a hacia b)
function Q.tramoDe(x, y, coches)
  local bt, bd, bs, bl = nil, 1e9, 0, 0
  for _, t in ipairs(Q.cercanos(x, y)) do
    local p, ac = t.p, t.ac
    for i = 1, (coches and t.clase == 0) and 0 or #p - 1 do
      local a, b = p[i], p[i + 1]
      local dx, dy = b[1] - a[1], b[2] - a[2]
      local l2 = dx * dx + dy * dy
      local u = max(0, min(1, ((x - a[1]) * dx + (y - a[2]) * dy) / l2))
      local ex, ey = x - a[1] - dx * u, y - a[2] - dy * u
      local d = ex * ex + ey * ey
      if d < bd then bt, bd, bs, bl = t, d, ac[i] + sqrt(l2) * u, (-dy * ex + dx * ey) end
    end
  end
  return bt, sqrt(bd), bs, bl >= 0 and 1 or -1
end
function Q.nombreCalle(x, y)
  local t, d = Q.tramoDe(x, y)
  if t and d < t.media + 4 and t.nombre > 0 then return D.nombres[t.nombre] end
end
function Q.zona(x, y)
  local b, n = 1e12, 'Madrid'
  for _, z in ipairs(D.zonas) do local d = (z[2] - x) ^ 2 + (z[3] - y) ^ 2; if d < b then b, n = d, z[1] end end
  return n
end

-- el autobús espera aparcado en la calle ancha más cercana a su sitio (Cibeles): {x, y, rumbo, hacia la acera}
do
  local s, b, bt, bs = D.sitios.bus, 1e12, nil, 0
  for _, t in ipairs(tramos) do
    if t.media >= 6.5 and t.L > 30 then
      local x, y = Q.punto(t, t.L / 2)
      local d = (x - s[1]) ^ 2 + (y - s[2]) ^ 2
      if d < b then b, bt = d, t end
    end
  end
  local x, y, dx, dy = Q.punto(bt, bt.L / 2)
  local m = bt.media - 1.7
  D.bus = {x - dy * m, y + dx * m, atan2(dy, dx), -dy, dx}
end

-- Obstáculos: las paredes salen del mapa; árboles y farolas son círculos repartidos en celdas de 8 m -----
local LC = 8
local celda = {}
local function clave(i, j) return i * 4096 + j end
local function mete(o, x0, y0, x1, y1)
  for i = floor(x0 / LC), floor(x1 / LC) do for j = floor(y0 / LC), floor(y1 / LC) do
    local k = clave(i, j)
    local c = celda[k]
    if not c then c = {}; celda[k] = c end
    c[#c + 1] = o
  end end
end
for _, c in ipairs(D.circulos) do mete(c, c[1] - c[3] - 1.6, c[2] - c[3] - 1.6, c[1] + c[3] + 1.6, c[2] + c[3] + 1.6) end
for _, b in ipairs(D.cajas or {}) do mete(b, b[1] - 1.6, b[2] - 1.6, b[3] + 1.6, b[4] + 1.6) end
-- saca un círculo de radio r (hasta 1,6) de los obstáculos. Devuelve la posición corregida y la normal del último golpe
function Q.choca(x, y, r)
  local nx, ny
  local c = celda[clave(floor(x / LC), floor(y / LC))]
  if c then
    for k = 1, #c do
      local o = c[k]
      if o[4] then
        local qx, qy = max(o[1], min(o[3], x)), max(o[2], min(o[4], y))
        local dx, dy = x - qx, y - qy
        local d2 = dx * dx + dy * dy
        if d2 < r * r and d2 > 1e-8 then local d = sqrt(d2); nx, ny = dx / d, dy / d; x, y = qx + nx * r, qy + ny * r end
      else
        local dx, dy, s = x - o[1], y - o[2], r + o[3]
        local d2 = dx * dx + dy * dy
        if d2 < s * s and d2 > 1e-8 then
          local d = sqrt(d2); nx, ny = dx / d, dy / d
          x, y = o[1] + nx * s, o[2] + ny * s
        end
      end
    end
  end
  for _ = 1, 2 do
    local d = sdf(x, y)
    if d >= r then break end
    local gx, gy = sdf(x + .6, y) - sdf(x - .6, y), sdf(x, y + .6) - sdf(x, y - .6)
    local g = sqrt(gx * gx + gy * gy)
    if g < 1e-4 then                                         -- fuera del mapa: hacia el centro
      gx, gy = W / 2 - x, H / 2 - y; g = sqrt(gx * gx + gy * gy)
      if g < 1e-4 then break end
    end
    nx, ny = gx / g, gy / g
    x, y = x + nx * min(r - d, 3), y + ny * min(r - d, 3)
  end
  return x, y, nx, ny
end

-- Semáforos: en los cruces de tres o más calles donde llega alguna importante --------------------
local CICLO = 15
local luz = {}
Q.semaforos = {}                                       -- {x, y, rumbo de quien llega, nudo}
for n = 1, #nudos do
  local ts, cls = {}, 0
  for _, t in ipairs(tramos) do if (t.a == n or t.b == n) and t.clase > 0 then ts[#ts + 1] = t; cls = max(cls, t.clase) end end
  if #ts >= 3 and cls >= 2 then
    luz[n] = true
    for _, t in ipairs(ts) do
      local llega = t.b == n and 1 or (not t.unico) and -1 or nil
      if llega and t.L > 16 then
        local rec = Q.recorte(t)
        local x, y, dx, dy = Q.punto(t, llega > 0 and t.L - rec or rec)
        dx, dy = dx * llega, dy * llega
        local m = t.media + .9
        Q.semaforos[#Q.semaforos + 1] = {x - dy * m, y + dx * m, atan2(dy, dx), n}
      end
    end
  end
end
Q.luz = luz
-- 'v' verde, 'a' ámbar, 'r' rojo, para quien llega al nudo n con el rumbo a
function Q.semaforo(n, a)
  if not luz[n] then return 'v' end
  local t = (Q.t + n % 7 * 2.1) % CICLO
  if abs(math.sin(a)) > abs(math.cos(a)) then t = (t + CICLO / 2) % CICLO end
  return t < 5.2 and 'v' or t < 6.4 and 'a' or 'r'
end
return Q
