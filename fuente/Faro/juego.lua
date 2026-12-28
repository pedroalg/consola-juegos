-- Una partida: el tablero, los toques y cuándo está resuelto. No dibuja; deja avisos en J.avisos para el sonido.
local bit = require "bit"
local M = require "motor"
local niveles = require "niveles"

local J = { avisos = {} }
J.niveles = niveles

local function avisa(t, a) J.avisos[#J.avisos + 1] = { t, a } end

function J.lista(modo) return modo == "solo" and niveles.solo or niveles.dobles end

function J.empieza(modo, num)
  local def = J.lista(modo)[num]
  J.modo, J.num, J.def = modo, num, def
  J.n = M.crea(def)
  J.idx = M.indice(J.n)
  J.toques, J.hist, J.hecho, J.ayudado, J.pista = 0, {}, false, false, nil
  J.senal = nil
  J.t, J.cambio, J.tfin = 0, 0, 0
  J.haz = {} -- brillo de cada tramo, para que la luz avance y se apague poco a poco
  for _, p in ipairs(J.n.piezas) do p.ang, p.meta, p.golpe = p.o, p.o, 0 end
  J.cur = { J.primera(1), J.primera(2) }
  J.ilumina(true)
end

function J.ilumina(callado)
  local antes = J.luz or {}
  J.entra, J.sale, J.luz, J.dist = M.luz(J.n, J.idx)
  J.cambio = J.t
  local ok = M.juzga(J.n, J.luz)
  if not callado then
    for i, p in ipairs(J.n.piezas) do
      local a, l = antes[i] or 0, J.luz[i] or 0
      if p.k == "barco" and l == p.c and a ~= p.c then avisa("barco", p.c)
      elseif p.k == "gaviota" and l > 0 and a == 0 then avisa("gaviota") end
    end
  end
  if ok and not J.hecho then
    J.hecho, J.tfin, J.pista = true, J.t, nil
    J.conchas = J.puntua()
    avisa("fin")
  end
end

function J.puntua()
  if J.toques <= J.def.toques and not J.ayudado then return 3 end
  return J.toques <= J.def.toques * 2 and 2 or 1
end

function J.gira(i, atras)
  local p = J.n.piezas[i]
  if J.hecho or not p or not M.gira(p) then return false end
  local g, s = M.GIROS[p.k], atras and -1 or 1
  p.o = (p.o + s) % g
  p.meta, p.golpe = p.meta + s, 1
  if atras then J.toques = J.toques - 1
  else J.toques = J.toques + 1; J.hist[#J.hist + 1] = i end
  if J.pista and J.pista.i == i then
    J.pista.n = J.pista.n - s
    if J.pista.n <= 0 then J.pista = nil end
  end
  avisa("giro")
  J.ilumina()
  return true
end

function J.deshace()
  if J.hecho or #J.hist == 0 then return end
  J.gira(table.remove(J.hist), true)
end

-- Señala una pieza mal puesta y cuántos toques le faltan.
function J.daPista()
  if J.hecho or J.pista then return end
  local s = M.cercana(J.n)
  if not s then return end
  local ps, mejor = J.n.piezas, nil
  for i, o in pairs(s) do
    if o ~= ps[i].o then
      if not mejor or (J.luz[i] and not J.luz[mejor]) or (not J.luz[i] == not J.luz[mejor] and i < mejor) then mejor = i end
    end
  end
  if mejor then
    J.pista = { i = mejor, n = (s[mejor] - ps[mejor].o) % M.GIROS[ps[mejor].k] }
    J.ayudado = true
    avisa("pista")
  end
end

function J.puede(i, quien)
  local p = J.n.piezas[i]
  return p and M.gira(p) and (not quien or not p.d or p.d == quien)
end

function J.primera(quien)
  for i in ipairs(J.n.piezas) do if J.puede(i, quien) then return i end end
end

-- Mueve el cursor a la pieza que se puede girar más cercana en esa dirección.
function J.mueve(c, dx, dy, quien)
  local ps = J.n.piezas
  local a, mejor, nota = ps[J.cur[c]], nil, nil
  if not a then J.cur[c] = J.primera(quien); return end
  for i, p in ipairs(ps) do
    if i ~= J.cur[c] and J.puede(i, quien) then
      local f = (p.x - a.x) * dx + (p.y - a.y) * dy
      local l = math.abs((p.x - a.x) * dy) + math.abs((p.y - a.y) * dx)
      if f > 0 and l <= f * 3 then
        local v = f + l * 2
        if not nota or v < nota then mejor, nota = i, v end
      end
    end
  end
  if mejor then J.cur[c] = mejor; avisa("mueve") end
end

function J.senala(i) J.senal = { i = i, t = J.t }; avisa("senal") end

-- Para la otra consola
function J.foto()
  local g = {}
  for i, p in ipairs(J.n.piezas) do g[i] = p.o end
  return { num = J.num, g = g, tq = J.toques, ay = J.ayudado, h = J.hecho, pi = J.pista and J.pista.i or 0, pn = J.pista and J.pista.n or 0 }
end

function J.pon(f)
  local def = J.lista("red")[f.num]
  if not def or type(f.g) ~= "table" then return end
  if J.modo ~= "red" or J.num ~= f.num or not J.n or (J.hecho and not f.h) then J.empieza("red", f.num) end
  local cambia
  for i, p in ipairs(J.n.piezas) do
    local g, o = M.GIROS[p.k], tonumber(f.g[i])
    if g and o and o ~= p.o and o >= 0 and o < g then
      local s = (o - p.o) % g
      if g == 4 and s == 3 then s = -1 end
      p.o, p.meta, p.golpe, cambia = o, p.meta + s, 1, true
    end
  end
  J.toques, J.ayudado = tonumber(f.tq) or 0, f.ay == true
  local pi = tonumber(f.pi) or 0
  if J.n.piezas[pi] and not f.h then
    if not J.pista then avisa("pista") end
    J.pista = { i = pi, n = tonumber(f.pn) or 1 }
  else J.pista = nil end
  if cambia then avisa("giro"); J.ilumina() end
end

local function hacia(v, m, f) return v + (m - v) * f end

-- Sin `otro` mueve la partida; la portada le pasa su propio tablero.
function J.actualiza(dt, otro)
  local J = otro or J
  J.t = J.t + dt
  for _, p in ipairs(J.n.piezas) do
    p.ang = hacia(p.ang, p.meta, 1 - math.exp(-18 * dt))
    p.golpe = math.max(0, p.golpe - dt * 4)
  end
  local function anima(tabla, b)
    for key, m in pairs(tabla) do J.haz[key * 2 + b] = J.haz[key * 2 + b] or { 0, 0, 0 } end
  end
  anima(J.entra, 0); anima(J.sale, 1)
  for k, v in pairs(J.haz) do
    local key, b = math.floor(k / 2), k % 2
    local m = (b == 0 and J.entra or J.sale)[key] or 0
    local listo = J.t - J.cambio > (J.dist[key] or 0) * 0.02
    local algo = false
    for c = 1, 3 do
      local on = bit.band(m, 2 ^ (c - 1)) > 0
      if on then if listo then v[c] = math.min(1, v[c] + dt * 9) end
      else v[c] = math.max(0, v[c] - dt * 9) end
      if v[c] > 0 or on then algo = true end
    end
    if not algo then J.haz[k] = nil end
  end
end

return J
