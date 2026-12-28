-- Crea niveles de Faro. Se usa con genera.sh, que escribe ../Faro/niveles.lua.
-- Cada receta de abajo es un nivel: se montan muchos tableros con esas piezas, se resuelven todos con el
-- motor del juego y se guarda el mejor que tenga UNA sola solución. Los primeros están hechos a mano.
package.path = "../Faro/?.lua;" .. package.path
local M = require "motor"
local band, bor = bit.band, bit.bor
local rnd = math.random

local function baraja(t) for i = #t, 2, -1 do local j = rnd(i); t[i], t[j] = t[j], t[i] end return t end

-- Tramos finales: casillas por las que sale luz del tablero, desde la última pieza hasta el borde.
local function tramos(n, sale, idx)
  local out = {}
  for key, m in pairs(sale) do
    local cas, d = math.floor(key / 4), key % 4
    if idx[cas] then
      local x, y = (cas - 1) % n.w + 1, math.floor((cas - 1) / n.w) + 1
      local t = { d = d, m = m }
      local cx, cy = x + M.DX[d], y + M.DY[d]
      while cx >= 1 and cy >= 1 and cx <= n.w and cy <= n.h do
        if idx[(cy - 1) * n.w + cx] then t = nil; break end
        t[#t + 1] = (cy - 1) * n.w + cx
        cx, cy = cx + M.DX[d], cy + M.DY[d]
      end
      if t then t.orden = key; out[#out + 1] = t end
    end
  end
  table.sort(out, function(a, b) return a.orden < b.orden end)
  return out
end

local function pos(n, cas) return (cas - 1) % n.w + 1, math.floor((cas - 1) / n.w) + 1 end

local function monta(r)
  local n = { w = r.w or 9, h = r.h or 6, piezas = {} }
  local ps = n.piezas
  for _, f in ipairs(r.faros) do
    local borde = rnd(4)
    local x, y, o
    if borde == 1 then x, y, o = 1, rnd(2, n.h - 1), 0
    elseif borde == 2 then x, y, o = n.w, rnd(2, n.h - 1), 2
    elseif borde == 3 then x, y, o = rnd(2, n.w - 1), 1, 1
    else x, y, o = rnd(2, n.w - 1), n.h, 3 end
    if M.indice(n)[(y - 1) * n.w + x] then return end
    ps[#ps + 1] = { k = "faro", x = x, y = y, o = o, c = f.c, d = f.d, fija = not f.gira or nil }
  end
  local bolsa = {}
  for k, c in pairs(r.usa) do
    if k == "vidrio" then for _, col in ipairs(c) do bolsa[#bolsa + 1] = { "vidrio", col } end
    else for _ = 1, c do bolsa[#bolsa + 1] = { k } end end
  end
  table.sort(bolsa, function(a, b) return a[1] .. (a[2] or "") < b[1] .. (b[2] or "") end)
  baraja(bolsa)
  for _, b in ipairs(bolsa) do
    local idx = M.indice(n)
    local _, sale = M.luz(n, idx)
    local ts = tramos(n, sale, idx)
    if #ts == 0 then return end
    local puesto
    for _ = 1, 12 do
      local t = ts[rnd(#ts)]
      if #t >= 2 then
        local cas = t[rnd(b[1] == "vidrio" and 1 or 2, #t)]
        -- Una lente quiere un cruce, para juntar de verdad
        if b[1] == "lente" then
          local cruces, vistos = {}, {}
          for _, u in ipairs(ts) do for _, c in ipairs(u) do
            if vistos[c] and vistos[c] ~= u.m then cruces[#cruces + 1] = c end
            vistos[c] = vistos[c] or u.m
          end end
          if #cruces == 0 then return end
          cas = cruces[rnd(#cruces)]
        end
        local x, y = pos(n, cas)
        local p = { k = b[1], x = x, y = y, o = rnd(0, (M.GIROS[b[1]] or 1) - 1), c = b[2] }
        if p.k == "prisma" and (t.m == 7 or rnd() < .6) then p.o = (t.d + 2) % 4 end
        ps[#ps + 1] = p
        local sigue = false
        M.paso(p, t.d, t.m, function() sigue = true end)
        if sigue then puesto = true; break end
        ps[#ps] = nil
      end
    end
    if not puesto then return end
  end
  -- Barcos: primero donde se cruzan dos colores, luego al final de lo que quede suelto.
  local barcos, mezclas = 0, 0
  while true do
    local idx = M.indice(n)
    local _, sale = M.luz(n, idx)
    local ts = tramos(n, sale, idx)
    if #ts == 0 or barcos >= r.barcos[2] then
      if #ts > (r.sueltos or 0) then return end
      break
    end
    local por = {}
    for _, t in ipairs(ts) do for _, c in ipairs(t) do por[c] = bor(por[c] or 0, t.m) end end
    local cruces = {}
    local cuenta = {}
    for _, t in ipairs(ts) do for _, c in ipairs(t) do
      cuenta[c] = (cuenta[c] or 0) + 1
      if cuenta[c] == 2 and por[c] ~= t.m then cruces[#cruces + 1] = c end
    end end
    local cas
    if #cruces > 0 and mezclas < (r.mezclas or 0) then
      cas = cruces[rnd(#cruces)]; mezclas = mezclas + 1
    else
      local t = ts[rnd(#ts)]
      if #t == 0 then
        if #ts > (r.sueltos or 0) then return end
        break
      end
      cas = t[rnd(math.max(1, math.min(2, #t)), #t)]
    end
    local x, y = pos(n, cas)
    ps[#ps + 1] = { k = "barco", x = x, y = y, o = 0 }
    barcos = barcos + 1
  end
  if barcos < r.barcos[1] or mezclas < (r.mezclas or 0) then return end
  local _, _, luz = M.luz(n)
  for i, p in ipairs(ps) do
    if p.k == "barco" then p.c = luz[i] end
    if p.k ~= "faro" and not luz[i] then return end
  end
  return n
end

local function ocupada(n, x, y)
  for _, p in ipairs(n.piezas) do if p.x == x and p.y == y then return true end end
end

-- Pone un estorbo (gaviota o roca) donde solo pasa la luz de una solución que sobra.
local function estorba(n, k, buena, sobra)
  local ps, orig = n.piezas, {}
  for i, p in ipairs(ps) do orig[i] = p.o end
  local function pasa(s)
    for i, o in pairs(s) do ps[i].o = o end
    local e = M.luz(n)
    local t = {}
    for key in pairs(e) do t[math.floor(key / 4)] = true end
    for i in ipairs(ps) do ps[i].o = orig[i] end
    return t
  end
  local a, b = pasa(buena), pasa(sobra)
  local ops = {}
  for cas in pairs(b) do
    local x, y = pos(n, cas)
    if not a[cas] and not ocupada(n, x, y) then ops[#ops + 1] = cas end
  end
  if #ops == 0 then return end
  table.sort(ops)
  local x, y = pos(n, ops[rnd(#ops)])
  ps[#ps + 1] = { k = k, x = x, y = y, o = 0 }
  return true
end

local function igual(a, b)
  for i, o in pairs(a) do if b[i] ~= o then return false end end
  for i in pairs(b) do if not a[i] then return false end end
  return true
end

local function intenta(r)
  local n = monta(r)
  if not n then return end
  local ps = n.piezas
  local _, _, luz = M.luz(n)
  local buena = {}
  for i, p in ipairs(ps) do if M.gira(p) then buena[i] = p.o end end
  local estorbos = {}
  for _ = 1, r.gaviotas or 0 do estorbos[#estorbos + 1] = "gaviota" end
  for _ = 1, r.rocas or 0 do estorbos[#estorbos + 1] = "roca" end
  -- Señuelos: piezas que la solución no toca
  local e = M.luz(n)
  for _ = 1, r.senuelos or 0 do
    for _ = 1, 20 do
      local x, y = rnd(2, n.w - 1), rnd(2, n.h - 1)
      local cas, libre = (y - 1) * n.w + x, true
      for d = 0, 3 do if e[cas * 4 + d] then libre = false end end
      if libre and not ocupada(n, x, y) then ps[#ps + 1] = { k = "espejo", x = x, y = y, o = rnd(0, 1) }; break end
    end
  end
  local sols, nodos, casi
  while true do
    sols, nodos, casi = M.resuelve(n, 8, 30000)
    if nodos > 30000 then return end
    if #sols == 1 then break end
    local k = table.remove(estorbos, 1)
    if not k or #sols == 0 then return end
    local sobra
    for _, s in ipairs(sols) do if not igual(s, buena) then sobra = s; break end end
    if not sobra or not estorba(n, k, buena, sobra) then return end
  end
  -- Los que sobran van donde pasaría la luz con las piezas mal puestas: que estorben de verdad
  for _, k in ipairs(estorbos) do
    local puesto
    for _ = 1, 20 do
      local otra = {}
      for i, o in pairs(buena) do otra[i] = rnd() < .5 and o or rnd(0, M.GIROS[ps[i].k] - 1) end
      if estorba(n, k, buena, otra) then puesto = true; break end
    end
    if not puesto then return end
  end
  if #estorbos > 0 then sols, nodos, casi = M.resuelve(n, 8, 30000) end
  -- Giro inicial: casi todo descolocado y sin nada encendido de regalo
  local mejorIni, mejorB
  for _ = 1, 30 do
    local ini, mal = {}, 0
    for i, p in ipairs(ps) do
      if M.gira(p) then
        ini[i] = rnd(0, M.GIROS[p.k] - 1)
        if buena[i] and ini[i] ~= buena[i] then mal = mal + 1 end
        p.o = ini[i]
      end
    end
    local _, _, l = M.luz(n)
    local bien = 0
    for i, p in ipairs(ps) do if p.k == "barco" and l[i] == p.c then bien = bien + 1 end end
    local v = mal - 3 * bien
    if not mejorB or v > mejorB then mejorIni, mejorB = ini, v end
  end
  for i, o in pairs(mejorIni) do ps[i].o = o end
  if mejorB < 1 then return end
  n.sol, n.nodos, n.casi, n.toques = sols[1], nodos, casi, M.coste(n, sols[1])
  -- A dobles: cada pieza es de uno. Con `cruce`, tu espejo puede llevar la luz del otro.
  if r.dobles then
    local rep = { 0, 0 }
    local orden = {}
    for i, p in ipairs(ps) do if M.gira(p) then orden[#orden + 1] = i end end
    local soloUno = 0
    for _, i in ipairs(orden) do
      local m, d = luz[i] or 0, nil
      if r.dobles == "color" then
        if m == 1 then d = 1 elseif m == 4 then d = 2 end
      else
        d = rep[1] <= rep[2] and 1 or 2
        if rep[1] == rep[2] then d = m == 1 and 2 or 1 end
      end
      if d then rep[d] = rep[d] + (n.sol[i] and 1 or 0); ps[i].d = d end
      if r.dobles == "cruce" and ((m == 1 and d == 2) or (m == 4 and d == 1)) then soloUno = soloUno + 1 end
    end
    if math.abs(rep[1] - rep[2]) > 1 or math.min(rep[1], rep[2]) < 2 then return end
    if r.dobles == "cruce" and soloUno < 2 then return end
  end
  -- Nota: cuánto se parece a la dificultad pedida, y piezas repartidas por el tablero
  local minx, maxx, miny, maxy = 99, 0, 99, 0
  local pegadas = 0
  for i, p in ipairs(ps) do
    minx, maxx, miny, maxy = math.min(minx, p.x), math.max(maxx, p.x), math.min(miny, p.y), math.max(maxy, p.y)
    for j = 1, i - 1 do if math.abs(p.x - ps[j].x) + math.abs(p.y - ps[j].y) == 1 then pegadas = pegadas + 1 end end
  end
  local dobleUso = 0
  local ent = M.luz(n)
  n.nota = math.min(nodos, r.nodos) / r.nodos * 10 - math.max(0, nodos / r.nodos - 2) + math.min(casi, 12) * .25
    + (maxx - minx) * .3 + (maxy - miny) * .4 - pegadas * .5 + n.toques * .1
  return n
end

local function escribe(n, r)
  local out = { ("  { nombre = %q, w = %d, h = %d, toques = %d,%s"):format(r.nombre, n.w, n.h, n.toques,
    r.pista and (" texto = %q,"):format(r.pista) or "") }
  for _, p in ipairs(n.piezas) do
    local s = ('    { "%s", %d, %d'):format(p.k, p.x, p.y)
    if p.o ~= 0 then s = s .. ", o = " .. p.o end
    if p.c then s = s .. ", c = " .. p.c end
    if p.d then s = s .. ", d = " .. p.d end
    if p.fija then s = s .. ", fija = true" end
    out[#out + 1] = s .. " },"
  end
  out[#out + 1] = "  },"
  return table.concat(out, "\n")
end

local R, V, A = 1, 2, 4
local recetas = require "recetas"

-- Un nivel por proceso (lo reparte genera.sh):  luajit genera.lua solo 5 SEGUNDOS
local grupo, num, seg = arg[1], tonumber(arg[2]), tonumber(arg[3]) or 5
if not num then
  for _, g in ipairs { "solo", "dobles" } do for i in ipairs(recetas[g]) do print(g .. " " .. i) end end
  return
end
local r = recetas[grupo][num]
math.randomseed((r.semilla or 0) * 1000 + num + (grupo == "dobles" and 500 or 0))
local mejor
if r.mano then
  mejor = M.crea(r.mano)
  local s, nodos, casi = M.resuelve(mejor, 9, 1e5)
  assert(#s >= 1, r.nombre .. " no tiene solución")
  local _, t = M.cercana(mejor)
  mejor.nodos, mejor.casi, mejor.toques, mejor.nota, mejor.hechos = nodos, casi, t, 0, "mano, " .. #s .. " sol."
else
  local hechos, t0 = 0, os.clock()
  while os.clock() - t0 < seg do
    local n = intenta(r)
    if n then
      hechos = hechos + 1
      if not mejor or n.nota > mejor.nota then mejor = n end
    end
  end
  if not mejor then error(grupo .. " " .. r.nombre .. ": ningún tablero sirve") end
  mejor.hechos = hechos
end
io.stderr:write(("%s %2d %-24s nodos %5d casi %4d toques %2d nota %.1f de %s\n"):format(grupo, num, r.nombre,
  mejor.nodos, mejor.casi, mejor.toques, mejor.nota, mejor.hechos))
print(escribe(mejor, r))
