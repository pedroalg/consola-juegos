-- Reglas de Acequia, a 60 pasos por segundo. No dibuja ni suena: deja avisos en J.avisos.
-- Casillas numeradas por filas: c = (y - 1) * J.W + x. Lados: 0 norte, 1 este, 2 sur, 3 oeste.
-- Cada casilla tiene dos «nodos» de agua (2c-1 y 2c); el segundo solo lo usa el paso horizontal de los puentes.
local J = {}

-- Lo que se toca para ajustar
J.LLENA = 6            -- casillas por segundo que avanza el agua
J.VACIA = 1.2          -- lo que tarda en irse el agua de un canal cortado (por segundo)
J.LINEA = .5           -- el huerto crece solo si su agua pasa de esta raya
J.GRACIA = 6           -- segundos que aguanta un huerto sin agua
J.CERROJO = 2.5        -- duelo: segundos que un canal del centro queda fijo tras girarlo
J.DUELO = 100          -- duelo: duración
J.SOL = { cada = 22, avisa = 3, dura = 8, fuerza = 2.2 }
J.PLANTAS = {          -- seca: agua que pierde por segundo; crece: segundos hasta la cosecha
  t = { nombre = 'tomates', seca = .040, crece = 16, cestas = 2 },
  l = { nombre = 'lechugas', seca = .060, crece = 10, cestas = 1 },
  s = { nombre = 'sandías', seca = .030, crece = 26, cestas = 3 },
}

local floor, min, max = math.floor, math.min, math.max
local DX, DY = { [0] = 0, 1, 0, -1 }, { [0] = -1, 0, 1, 0 }
J.DX, J.DY = DX, DY
local BASE = { recta = { 0, 2 }, curva = { 0, 1 }, te = { 0, 1, 3 }, cruz = { 0, 1, 2, 3 }, compuerta = { 0, 2 }, puente = { 0, 1, 2, 3 } }
local LETRA = {}
do
  local function pon(s, tipo, fijo) local r = 0; for ch in s:gmatch('[%z\1-\127\194-\244][\128-\191]*') do LETRA[ch] = { tipo = tipo, rot = r, fijo = fijo }; r = r + 1 end end
  pon('│─', 'recta'); pon('└┌┐┘', 'curva'); pon('┴├┬┤', 'te'); pon('┼', 'cruz', true)
  pon('║═', 'recta', true); pon('╚╔╗╝', 'curva', true); pon('╩╠╦╣', 'te', true)
  pon('H=', 'compuerta', true); pon('+', 'puente', true)
end
J.LETRA = LETRA
local abre = {}         -- abre[tipo][rot][lado]
for tipo, l in pairs(BASE) do abre[tipo] = {}; for r = 0, 3 do abre[tipo][r] = {}; for _, d in ipairs(l) do abre[tipo][r][(d + r) % 4] = true end end end
J.abre = abre
function J.vueltas(tipo) return tipo == 'recta' and 2 or tipo == 'cruz' and 1 or 4 end

local azar = 1           -- azar propio, para que un nivel empiece siempre igual
local function al(n) azar = (azar * 16807) % 2147483647; return azar % n end

function J.xy(c) return (c - 1) % J.W + 1, floor((c - 1) / J.W) + 1 end
function J.vecina(c, d) local x, y = J.xy(c); x, y = x + DX[d], y + DY[d]; if x < 1 or y < 1 or x > J.W or y > J.H then return nil end; return (y - 1) * J.W + x end
local function nodo(c, d) return J.cas[c].tipo == 'puente' and d % 2 == 1 and 2 * c or 2 * c - 1 end
function J.pasa(k) return not (k.tipo == 'compuerta' and not k.abierta) and k.topo ~= 2 end

-- modo: 'solo', 'equipo' o 'duelo'
function J.nueva(nv, modo)
  J.nv, J.modo, J.avisos, J.fin = nv, modo, {}, nil
  J.cas, J.huertos, J.fuentes, J.w = {}, {}, {}, {}
  J.t, J.perdida, J.puntos, J.libre, J.previo = 0, 0, { 0, 0 }, false, modo == 'duelo' and 3 or 0
  J.H = #nv.m; J.W = 0; azar = nv.semilla or 77; for _ = 1, 5 do al(9) end
  local giran = 0
  for y, fila in ipairs(nv.m) do local x = 0
    for ch in fila:gmatch('[%z\1-\127\194-\244][\128-\191]*') do x = x + 1
      local k; local l = LETRA[ch]
      if l then k = { tipo = l.tipo, rot = l.rot, sol = l.rot, fijo = l.fijo, abierta = false, topo = 0, ttopo = 0, cerrojo = 0 }
        if not l.fijo then giran = giran + 1 end
      elseif ch == 'F' then k = { tipo = 'fuente' }
      elseif J.PLANTAS[ch] then k = { tipo = 'huerto', planta = ch } elseif ch == '#' then k = { tipo = 'roca' } else k = { tipo = 'tierra' } end
      J.cas[#J.cas + 1] = k
      if k.tipo == 'fuente' then J.fuentes[#J.fuentes + 1] = #J.cas elseif k.tipo == 'huerto' then
        local h = { c = #J.cas, planta = k.planta, agua = .45, crece = 0, estado = 'vivo', sed = 0 }; J.huertos[#J.huertos + 1] = h; k.h = h end
    end
    J.W = max(J.W, x); assert(x == J.W, 'fila de otro ancho en ' .. (nv.n or '?'))
  end
  J.cx = (J.W + 1) / 2
  for i, h in ipairs(J.huertos) do h.i = i; h.lado = J.xy(h.c) < J.cx and 1 or 2 end
  for c, k in ipairs(J.cas) do if abre[k.tipo] and not k.fijo and not (modo == 'duelo' and J.xy(c) == J.cx) then k.rot = (k.rot + 1 + al(J.vueltas(k.tipo) - 1)) % J.vueltas(k.tipo) end end
  if modo == 'duelo' then for y = 1, J.H do for x = 1, floor(J.cx) do local a, b = J.cas[(y - 1) * J.W + x], J.cas[y * J.W + 1 - x]     -- en espejo, para que sea justo
    if abre[a.tipo] and a ~= b then b.rot = J.espejo(a.tipo, a.rot) end end end end
  J.abierta = modo == 'duelo'            -- la fuente
  J.dia = J.abierta                      -- el sol sale al abrir la fuente por primera vez
  J.madrugada = .45 / (25 + 4.5 * giran) -- hasta entonces los huertos se secan muy despacio
  J.sol = 0; J.tsol = J.SOL.cada; J.ttopo = nv.topo or 1e9
  for n = 1, 2 * #J.cas do J.w[n] = 0 end
  J.flujo()
end
function J.espejo(tipo, r) if tipo == 'curva' then return 3 - r elseif tipo == 'te' then return (4 - r) % 4 end; return r end

local function avisa(t, c, a) J.avisos[#J.avisos + 1] = { t = t, c = c, a = a } end
J.avisa = avisa

-- ¿Puede el jugador j tocar la casilla c? A dobles, cada uno manda en su mitad y la columna central es de los dos.
function J.puede(j, c)
  local k = J.cas[c]; if not k then return false end
  if k.tipo == 'fuente' then return J.modo ~= 'duelo' end
  if not abre[k.tipo] then return false end
  if J.modo == 'solo' or J.libre then return true end
  local x = J.xy(c); return x == J.cx or (x < J.cx) == (j == 1)
end

-- Tocar una casilla: gira el canal, abre o cierra, o saca al topo. s = -1 gira al revés.
function J.toca(j, c, s)
  if J.fin or J.previo > 0 or not J.puede(j, c) then return false end
  local k = J.cas[c]
  if k.tipo == 'fuente' then J.abierta = not J.abierta; if J.abierta then J.dia = true end; avisa('fuente', c, j); return true end
  if k.cerrojo > 0 then avisa('cerrojo', c, j); return false end
  if k.topo > 0 then k.topo = 0; k.ttopo = 0; avisa('fuera', c, j); return true end
  if k.tipo == 'compuerta' then k.abierta = not k.abierta; avisa('compuerta', c, j)
  elseif k.fijo then avisa('fijo', c, j); return false
  else k.rot = (k.rot + (s or 1)) % 4; avisa('gira', c, j) end
  if J.modo == 'duelo' and J.xy(c) == J.cx then k.cerrojo = J.CERROJO end
  return true
end

-- Reparto del agua. En cada cruce se divide a partes iguales entre las salidas que llevan a algún sitio;
-- una boca abierta que no da a otro canal cuenta como salida, y lo que sale por ella se pierde.
function J.flujo()
  local cas, w = J.cas, J.w; local dist, orden, sale, fl, entra = {}, {}, {}, {}, {}
  J.dist, J.fl, J.entra, J.sale, J.charcos = dist, fl, entra, {}, {}
  for _, h in ipairs(J.huertos) do h.q = 0 end
  local function mira(o, c, d, dd)       -- la salida d de la casilla c
    local v = J.vecina(c, d); local k = v and cas[v]
    if k and k.tipo == 'huerto' then if k.h.estado == 'vivo' and k.h.agua < (k.h.lleno and .8 or 1) then o[#o + 1] = { h = k.h, d = d } end; return end
    if k and k.tipo == 'fuente' then return end
    if k and abre[k.tipo] and abre[k.tipo][k.rot % 4][(d + 2) % 4] then
      if not J.pasa(k) then return end
      local n = nodo(v, d); if not dist[n] then dist[n] = dd + 1; orden[#orden + 1] = { n, v } end
      if dist[n] == dd + 1 then o[#o + 1] = { n = n, d = d } end
    elseif cas[c].tipo ~= 'fuente' and not (J.modo == 'duelo' and v and J.xy(v) == J.cx) then   -- en el duelo, contra el centro no se derrama
      o[#o + 1] = { charco = v or 0, d = d, c = c } end
  end
  local fu = {}
  if J.abierta then for i, c in ipairs(J.fuentes) do fu[i] = {}; for d = 0, 3 do mira(fu[i], c, d, 0) end end end
  local i = 1
  while orden[i] do local n, c = orden[i][1], orden[i][2]; i = i + 1
    if w[n] >= 1 then local o, k = {}, cas[c]; sale[n] = o
      for d = 0, 3 do if abre[k.tipo][k.rot % 4][d] and (k.tipo ~= 'puente' or nodo(c, d) == n) then mira(o, c, d, dist[n]) end end end
  end
  local util = {}
  local function sirve(s) return not s.n or util[s.n] end
  for a = #orden, 1, -1 do local n = orden[a][1]; if not sale[n] then util[n] = true else for _, s in ipairs(sale[n]) do if sirve(s) then util[n] = true; break end end end end
  local function reparte(o, q, n) local m = 0; local van = {}; if n then J.sale[n] = van end; for _, s in ipairs(o) do if sirve(s) then m = m + 1 end end
    for _, s in ipairs(o) do if sirve(s) then local p = q / m; van[s.d] = true
      if s.h then s.h.q = s.h.q + p elseif s.n then fl[s.n] = (fl[s.n] or 0) + p; entra[s.n] = entra[s.n] or {}; entra[s.n][(s.d + 2) % 4] = true
      else J.charcos[#J.charcos + 1] = { c = s.c, d = s.d, q = p } end end end
  end
  for a = 1, #fu do reparte(fu[a], J.nv.q) end
  for a = 1, #orden do local n = orden[a][1]; if sale[n] and fl[n] then reparte(sale[n], fl[n], n) end end
end

local function acaba(r) J.fin = r; avisa('fin', 0, r) end

function J.paso(dt)
  if J.fin then return end
  if J.previo > 0 then J.previo = J.previo - dt; if J.previo <= 0 then avisa('ya', 0) end; return end
  if J.dia then J.t = J.t + dt end
  J.flujo()
  for n, v in ipairs(J.w) do if J.dist[n] then J.w[n] = min(1, v + J.LLENA * dt) elseif v > 0 then J.w[n] = max(0, v - J.VACIA * dt) end end
  for _, f in ipairs(J.charcos) do J.perdida = J.perdida + f.q * dt end
  -- el solano: ratos de mucho calor
  local fuerza = 1
  if J.nv.sol and J.dia then local antes = J.sol; J.tsol = J.tsol - dt
    if J.tsol > J.SOL.avisa then J.sol = 0 elseif J.tsol > 0 then J.sol = 1 elseif J.tsol > -J.SOL.dura then J.sol = 2; fuerza = J.SOL.fuerza else J.tsol = J.SOL.cada; J.sol = 0 end
    if J.sol ~= antes and J.sol > 0 then avisa(J.sol == 1 and 'solviene' or 'sol', 0) end
  end
  -- topos: asoman (se les puede espantar) y, si no, tapan el canal
  if J.nv.topo and J.dia then J.ttopo = J.ttopo - dt
    if J.ttopo <= 0 then J.ttopo = J.nv.topo; local l = {}; for c, k in ipairs(J.cas) do if abre[k.tipo] and k.tipo ~= 'compuerta' and k.tipo ~= 'puente' and k.topo == 0 and (J.fl[2 * c - 1] or 0) > 0 then l[#l + 1] = c end end
      if #l > 0 then local c = l[1 + al(#l)]; J.cas[c].topo = 1; J.cas[c].ttopo = 2.5; avisa('topo', c) end end
  end
  for c, k in ipairs(J.cas) do
    if k.topo == 1 then k.ttopo = k.ttopo - dt; if k.ttopo <= 0 then k.topo = 2; avisa('tapa', c) end end
    if k.cerrojo and k.cerrojo > 0 then k.cerrojo = max(0, k.cerrojo - dt) end
  end
  local quedan = 0
  for _, h in ipairs(J.huertos) do local P = J.PLANTAS[h.planta]
    if h.estado == 'vivo' then quedan = quedan + 1
      h.agua = min(1, h.agua + h.q * dt); if h.agua >= 1 then h.lleno = true elseif h.agua < .8 then h.lleno = false end
      h.agua = max(0, h.agua - (J.dia and P.seca * fuerza * (J.nv.seca or 1) or J.madrugada) * dt)
      if h.agua > J.LINEA then h.crece = h.crece + dt / P.crece end
      if h.agua <= 0 then if h.sed == 0 then avisa('sed', h.c) end; h.sed = h.sed + dt else h.sed = 0 end
      if h.crece >= 1 then h.crece = 1; h.estado = 'cosechado'; h.espera = 2.5; quedan = quedan - 1; J.puntos[h.lado] = J.puntos[h.lado] + P.cestas; avisa('cosecha', h.c)
      elseif h.sed >= J.GRACIA then h.estado = 'seco'; h.espera = 4; avisa('seco', h.c); if J.modo ~= 'duelo' then acaba('pierde'); return end end
    elseif J.modo == 'duelo' then h.espera = h.espera - dt; if h.espera <= 0 then h.estado, h.agua, h.crece, h.sed, h.lleno = 'vivo', .45, 0, 0, false end end
  end
  if J.modo == 'duelo' then if J.t >= J.DUELO then local a, b = J.puntos[1], J.puntos[2]; acaba(a > b and 1 or b > a and 2 or 0) end
  elseif quedan == 0 then acaba('gana') end
end

-- Litros perdidos (un huerto lleno son 100) y estrellas del nivel
function J.litros() return floor(J.perdida * 100 + .5) end
function J.limites() return J.nv.tres or 25, J.nv.dos or 80 end
function J.estrellas() if J.fin ~= 'gana' then return 0 end; local a, b = J.limites(); local l = J.litros(); return l <= a and 3 or l <= b and 2 or 1 end
return J
