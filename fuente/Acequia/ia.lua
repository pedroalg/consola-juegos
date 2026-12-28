-- La máquina: busca el camino más corto de la fuente a un huerto y dice qué casilla tocar. Rival en el duelo y piloto de las pruebas.
local J = require 'juego'
local IA = {}

local function destino(k, a, b)          -- giro más barato que une los lados a y b; nil si no se puede
  local mejor, coste
  for v = 0, J.vueltas(k.tipo) - 1 do local r = (k.rot + v) % 4; local s = J.abre[k.tipo][r]; if s[a] and s[b] and (not coste or v < coste) then mejor, coste = r, v end end
  return mejor, coste
end
local function fija(j, k, c) return k.fijo or not J.puede(j, c) end

-- Camino más barato hasta el huerto h: lista de { casilla, giro deseado } y su coste
function IA.camino(j, h)
  local cola, visto, mejor = {}, {}, nil
  local function mete(c, d, g, de) if c then cola[#cola + 1] = { c = c, d = d, g = g, de = de } end end      -- d: sentido en que entra
  for _, f in ipairs(J.fuentes) do for d = 0, 3 do mete(J.vecina(f, d), d, 0) end end
  while #cola > 0 do
    local b = 1; for i = 2, #cola do if cola[i].g < cola[b].g then b = i end end
    local e = table.remove(cola, b); local k = J.cas[e.c]
    if e.c == h.c then mejor = e; break end
    local id = e.c * 4 + e.d
    if not visto[id] and J.abre[k.tipo] then visto[id] = true; local a = (e.d + 2) % 4
      local ciclo, q = false, e.de; while q do if q.c == e.c and k.tipo ~= 'puente' then ciclo = true end; q = q.de end
      if not ciclo then for o = 0, 3 do if o ~= a then local r, coste
        if k.tipo == 'puente' then if o == e.d then r, coste = k.rot, 0 end
        elseif k.tipo == 'compuerta' then if J.abre.compuerta[k.rot][a] and J.abre.compuerta[k.rot][o] then if k.abierta then r, coste = k.rot, 0 elseif J.puede(j, e.c) then r, coste = k.rot, 1 end end
        elseif fija(j, k, e.c) then local s = J.abre[k.tipo][k.rot % 4]; if s[a] and s[o] then r, coste = k.rot, 0 end
        else r, coste = destino(k, a, o) end
        if r then if k.topo == 2 then coste = coste + (J.puede(j, e.c) and 1 or 30) end; if k.tipo == 'te' then coste = coste + .6 end; if k.cerrojo > 0 and coste > 0 then coste = coste + 3 end
          mete(J.vecina(e.c, o), o, e.g + coste + .25, { c = e.c, r = r, de = e.de }) end
      end end end
    end
  end
  if not mejor then return end
  local l, q = {}, mejor.de; while q do table.insert(l, 1, { q.c, q.r }); q = q.de end
  return l, mejor.g
end

local function falta(c, r) local k = J.cas[c]
  if k.topo > 0 then return true end
  if k.tipo == 'compuerta' then return not k.abierta end
  return not k.fijo and (k.rot - r) % J.vueltas(k.tipo) ~= 0
end

-- Una jugada: devuelve la casilla que tocaría ahora el jugador j, o nil
function IA.jugada(j)
  for c, k in ipairs(J.cas) do if k.topo and k.topo > 0 and J.puede(j, c) then return c end end
  if J.modo == 'duelo' then             -- primero, que no se derrame en su lado
    for _, f in ipairs(J.charcos) do local k = J.cas[f.c]; if J.xy(f.c) ~= J.cx and J.puede(j, f.c) and not k.fijo and falta(f.c, k.sol) then return f.c end end
    for c, k in ipairs(J.cas) do if k.sol and J.xy(c) ~= J.cx and J.puede(j, c) and not k.fijo and falta(c, k.sol) then return c end end
  end
  local peor, prisa
  for _, h in ipairs(J.huertos) do if h.estado == 'vivo' and (J.modo ~= 'duelo' or h.lado == j) and h.q <= 0 and h.agua < .8 then
    local p = h.agua / J.PLANTAS[h.planta].seca - h.sed * 5; if J.modo == 'duelo' then p = p - h.crece * 10 end; if not prisa or p < prisa then peor, prisa = h, p end end end
  if not peor then return end
  -- si ya hay un camino abierto y el agua va de camino, esperar
  local l = IA.camino(j, peor); if not l then return end
  for _, p in ipairs(l) do if falta(p[1], p[2]) then if J.cas[p[1]].cerrojo > 0 then return end; return p[1] end end
end
-- Coloca primero la solución dibujada en el nivel y abre la fuente (piloto de pruebas)
function IA.piloto(j)
  if not J.dia then
    for c, k in ipairs(J.cas) do if k.sol and not k.senuelo and J.puede(j, c) and falta(c, k.sol) then return c end end
    return J.fuentes[1]
  end
  return IA.jugada(j)
end
return IA
