-- Motor de luz de Faro. No dibuja ni suena.
-- Direcciones: 0 este, 1 sur, 2 oeste, 3 norte. Colores en bits: 1 rojo, 2 verde, 4 azul (7 = blanco).
--
-- Una pieza es { k = tipo, x =, y =, o = giro, c = color, d = dueño (1, 2 o nil), fija = true }. Tipos:
--   faro      sale luz de color c hacia o
--   espejo    o = 0 es "/", o = 1 es "\"
--   medio     espejo que refleja y además deja pasar
--   prisma    por la cara blanca (lado o) entra luz y sale separada: rojo por o+1, verde por o+2, azul por o+3.
--             Al revés también: lo que entra por su cara de color sale por la blanca. Otro color no pasa.
--   lente     junta la luz de los otros tres lados y la saca hacia o
--   vidrio    deja pasar solo el color c
--   barco     tiene que recibir justo el color c
--   gaviota   duerme: no puede darle la luz
--   roca      tapa
local bit = require "bit"
local M = {}

local band, bor = bit.band, bit.bor
M.DX = { [0] = 1, 0, -1, 0 }
M.DY = { [0] = 0, 1, 0, -1 }
M.GIROS = { espejo = 2, medio = 2, prisma = 4, lente = 4, faro = 4 }

function M.gira(p) return M.GIROS[p.k] and not p.fija end

-- Direcciones por las que sigue la luz `m` que llega a la pieza `p` viajando hacia `d`.
function M.paso(p, d, m, sale)
  local k, o = p.k, p.o
  if k == "espejo" or k == "medio" then
    local r = o == 0 and 3 - d or (d % 2 == 0 and d + 1 or d - 1)
    sale(r, m)
    if k == "medio" then sale(d, m) end
  elseif k == "prisma" then
    local lado = ((d + 2) % 4 - o) % 4
    if lado == 0 then
      for i = 1, 3 do
        local c = band(m, 2 ^ (i - 1))
        if c > 0 then sale((o + i) % 4, c) end
      end
    else
      local c = band(m, 2 ^ (lado - 1))
      if c > 0 then sale(o, c) end
    end
  elseif k == "lente" then
    if (d + 2) % 4 ~= o then sale(o, m) end
  elseif k == "vidrio" then
    local c = band(m, p.c)
    if c > 0 then sale(d, c) end
  end
end

-- Mapa casilla -> pieza
function M.indice(n)
  local t = {}
  for i, p in ipairs(n.piezas) do t[(p.y - 1) * n.w + p.x] = i end
  return t
end

-- Reparte la luz. Devuelve entra[casilla*4+d], sale[casilla*4+d] (colores), luz[i] = lo que recibe
-- cada pieza y dist (pasos desde el faro). `tapa[i]` hace que la pieza i no deje seguir la luz.
-- La luz solo crece, así que un bucle de lentes no se enciende solo.
function M.luz(n, idx, tapa)
  idx = idx or M.indice(n)
  local w, h, ps = n.w, n.h, n.piezas
  local entra, sale, luz, dist = {}, {}, {}, {}
  local cola, ini, fin = {}, 1, 0
  local cx, cy, cdist
  local function emite(d, m)
    local key = ((cy - 1) * w + cx) * 4 + d
    local antes = sale[key] or 0
    local total = bor(antes, m)
    if total == antes then return end
    sale[key] = total
    local x, y = cx + M.DX[d], cy + M.DY[d]
    if x < 1 or y < 1 or x > w or y > h then return end
    fin = fin + 1
    cola[fin] = { x, y, d, total, cdist + 1 }
  end
  for i, p in ipairs(ps) do
    if p.k == "faro" and not (tapa and tapa[i]) then
      cx, cy, cdist = p.x, p.y, 0
      emite(p.o, p.c)
    end
  end
  while ini <= fin do
    local q = cola[ini]; ini = ini + 1
    local x, y, d, m = q[1], q[2], q[3], q[4]
    local cas = (y - 1) * w + x
    local key = cas * 4 + d
    local antes = entra[key] or 0
    local total = bor(antes, m)
    if total ~= antes then
      entra[key] = total
      dist[key] = dist[key] or q[5]
      cx, cy, cdist = x, y, q[5]
      local i = idx[cas]
      if not i then emite(d, total)
      else
        luz[i] = bor(luz[i] or 0, total)
        if not (tapa and tapa[i]) then M.paso(ps[i], d, total, emite) end
      end
    end
  end
  return entra, sale, luz, dist
end

-- nil si se ha pasado (sobra un color o hay una gaviota despierta); si no, si está resuelto.
function M.juzga(n, luz)
  local ok, mal = true, false
  for i, p in ipairs(n.piezas) do
    local l = luz[i] or 0
    if p.k == "barco" then
      if l ~= p.c then ok = false end
      if band(l, p.c) ~= l then mal = true end
    elseif p.k == "gaviota" and l > 0 then ok, mal = false, true end
  end
  return ok, mal
end

-- Todas las soluciones: cada una es { [i] = giro } solo con las piezas que toca la luz.
-- Se decide el giro de una pieza cuando le llega luz; las que faltan por decidir la tapan,
-- así que lo encendido solo puede crecer y se poda en cuanto algo sobra.
function M.resuelve(n, maxSol, maxNodos)
  local idx, ps = M.indice(n), n.piezas
  local tapa, sols, nodos, casi = {}, {}, 0, 0
  local antes = {}
  for i, p in ipairs(ps) do antes[i] = p.o; if M.gira(p) then tapa[i] = true end end
  local function prueba()
    nodos = nodos + 1
    if #sols >= maxSol or nodos > maxNodos then return end
    local _, _, luz = M.luz(n, idx, tapa)
    local ok, mal = M.juzga(n, luz)
    if mal then return end
    local sig
    for i, p in ipairs(ps) do
      if tapa[i] and (p.k == "faro" or (luz[i] or 0) > 0) then sig = i; break end
    end
    if not sig then
      if ok then
        local s = {}
        for i, p in ipairs(ps) do if M.gira(p) and not tapa[i] then s[i] = p.o end end
        sols[#sols + 1] = s
      else casi = casi + 1 end
      return
    end
    -- Las dos cosas a la vez (resuelto con piezas aún tapadas) no vale: la luz sigue.
    tapa[sig] = nil
    for o = 0, M.GIROS[ps[sig].k] - 1 do ps[sig].o = o; prueba() end
    ps[sig].o = antes[sig]
    tapa[sig] = true
  end
  prueba()
  for i, p in ipairs(ps) do p.o = antes[i] end
  return sols, nodos, casi
end

-- Toques que faltan para llegar a la solución `s` desde como está ahora.
function M.coste(n, s)
  local t = 0
  for i, o in pairs(s) do t = t + (o - n.piezas[i].o) % M.GIROS[n.piezas[i].k] end
  return t
end

-- La solución más cercana y sus toques.
function M.cercana(n)
  local mejor, coste
  for _, s in ipairs((M.resuelve(n, 60, 6000))) do
    local c = M.coste(n, s)
    if not coste or c < coste then mejor, coste = s, c end
  end
  return mejor, coste
end

-- Nivel escrito en niveles.lua -> nivel para jugar
function M.crea(def)
  local n = { w = def.w, h = def.h, piezas = {} }
  for i, t in ipairs(def) do
    n.piezas[i] = { k = t[1], x = t[2], y = t[3], o = t.o or 0, c = t.c, d = t.d, fija = t.fija }
  end
  return n
end

return M
