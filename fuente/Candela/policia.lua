-- La policía. Cada jugador tiene su propio nivel de búsqueda (0 a 3) y su consola calcula las patrullas y guardias que le siguen;
-- la otra consola las ve como cualquier otro coche. Las patrullas van por las calles hasta que te ven y entonces van a por ti.
local Q, M, G = require 'ciudad', require 'coches', require 'gente'
local min, max, abs, sqrt, sin, cos, atan2, pi = math.min, math.max, math.abs, math.sqrt, math.sin, math.cos, math.atan2, math.pi
local rnd = love.math.random
local X, Y, HR, DIR = Q.d.X, Q.d.Y, Q.d.media, Q.DIR
local P = {nivel = 0, patrullas = {}, perdido = 0, preso = 0, cerco = 0, multa = 0}
local VMAX = {21, 25, 29}                               -- a más estrellas, más corren
local campo, campoT, entra = nil, 0, 0

function P.nueva() P.contacto = nil; P.nivel, P.patrullas, P.perdido, P.preso, P.cerco, campo, entra = 0, {}, 0, 0, 0, nil, 0; G.presa = nil end
local function suelta(c)                                 -- la patrulla vuelve a la circulación
  c.poli, c.sirena = nil, nil
  if M.por[c.id] == c and not c.rem and c ~= M.yo then c.ia = true; c.quieto = false; c.gas, c.freno, c.mando, c.mano = 0, 0, 0, false; M.encarrila(c) end
end
function P.limpia() for _, c in ipairs(P.patrullas) do suelta(c) end; P.patrullas, P.nivel, P.perdido, P.cerco, P.contacto = {}, 0, 0, 0, nil; G.presa = nil end
function P.delito(n)
  if P.preso > 0 then return end
  local antes = P.nivel
  P.nivel, P.perdido = min(3, P.nivel + n), 0
  if antes == 0 and P.aviso then P.aviso('¡Te busca la policía!') end
  if P.nivel > antes and P.cambia then P.cambia() end
end
M.alChocarPoli = function(c) if (c.picado or 0) <= 0 then c.picado = 4; P.delito(1) end end
G.alAtropellar = function(p) P.delito(p.tipo == 'guardia' and 2 or 1) end

-- distancia por las calles desde cada cruce hasta el cruce más cercano al perseguido
local function nodo(x, y)
  local bi, bj, b = 1, 1, 1e9
  for i = 1, #X do local d = abs(X[i] - x); if d < b then b, bi = d, i end end
  b = 1e9
  for j = 1, #Y do local d = abs(Y[j] - y); if d < b then b, bj = d, j end end
  return bi, bj
end
local function mide(i0, j0)
  local c = {}
  for i = 1, #X do c[i] = {} end
  c[i0][j0] = 0
  local cola, k = {{i0, j0}}, 1
  while cola[k] do
    local i, j = cola[k][1], cola[k][2]; k = k + 1
    for d = 1, 4 do
      if Q.calles[i][j][d] then
        local ni, nj = i + DIR[d][1], j + DIR[d][2]
        local l = c[i][j] + abs(X[ni] - X[i]) + abs(Y[nj] - Y[j])
        if not c[ni][nj] or l < c[ni][nj] - .1 then c[ni][nj] = l; cola[#cola + 1] = {ni, nj} end
      end
    end
  end
  return c
end
local function despejado(x0, y0, x1, y1)
  local dx, dy = x1 - x0, y1 - y0
  local n = math.ceil(sqrt(dx * dx + dy * dy) / 2.5)
  for k = 1, n - 1 do local _, _, nx = Q.choca(x0 + dx * k / n, y0 + dy * k / n, .5); if nx then return false end end
  return true
end
-- a qué punto se dirige la patrulla
local function meta(c, o, d)
  if d < 40 and despejado(c.x, c.y, o.x, o.y) then
    local t = min(.7, d / 30)
    return o.x + (o.vx or 0) * t, o.y + (o.vy or 0) * t, true
  end
  local i, j = nodo(c.x, c.y)
  local ox, oy = c.x - X[i], c.y - Y[j]
  local ci = campo[i][j] or 1e9
  if abs(ox) <= HR + 1.5 and abs(oy) <= HR + 1.5 then      -- en el cruce: sale por la calle que más acerca
    if ci < 1 then return o.x, o.y end
    local mejor, bd = 1e9, nil
    for k = 1, 4 do
      if Q.calles[i][j][k] then
        local ni, nj = i + DIR[k][1], j + DIR[k][2]
        local l = (campo[ni][nj] or 1e9) + abs(X[ni] - X[i]) + abs(Y[nj] - Y[j])
        if l < mejor then mejor, bd = l, k end
      end
    end
    if not bd then return o.x, o.y end
    local q = DIR[bd]
    return X[i] + q[1] * 18 - q[2] * 2, Y[j] + q[2] * 18 + q[1] * 2
  end
  local k = abs(ox) > abs(oy) and (ox > 0 and 1 or 3) or (oy > 0 and 2 or 4)
  if not Q.calles[i][j][k] or not Q.calzada(c.x, c.y) then return X[i], Y[j] end      -- fuera de la calle: vuelve al cruce
  local ni, nj = i + DIR[k][1], j + DIR[k][2]
  local a = sqrt(ox * ox + oy * oy) + ci
  local b = abs(X[ni] - c.x) + abs(Y[nj] - c.y) + (campo[ni][nj] or 1e9)
  local q = DIR[k]
  if a <= b then return X[i] + q[1] * 2 + q[2] * 2, Y[j] + q[2] * 2 - q[1] * 2 end       -- hacia (i, j), por su derecha
  return X[ni] - q[1] * 2 - q[2] * 2, Y[nj] - q[2] * 2 + q[1] * 2
end
local function conduce(c, o, dt, apie, vo)
  local dx, dy = o.x - c.x, o.y - c.y
  local d = sqrt(dx * dx + dy * dy)
  local tx, ty, directo = meta(c, o, d)
  local e = (atan2(ty - c.y, tx - c.x) - c.a + pi) % (2 * pi) - pi
  local vm = VMAX[max(1, min(3, P.nivel))]
  if not directo then vm = min(vm, 19) end
  if abs(e) > .45 then vm = min(vm, 10) end
  if abs(e) > 1.2 then vm = 5.5 end
  if d < 16 and (apie or vo < 4 and P.nivel < 3) then vm = d < (apie and 11 or 5.2) and 0 or 5 end   -- te cierra el paso en vez de embestir
  c.mando = max(-1, min(1, e * 2.4))
  c.gas, c.freno, c.mano = c.vf < vm and 1 or 0, c.vf > vm + 2.5 and 1 or 0, false
  if vm == 0 then c.gas = 0; c.freno = c.vf > .5 and 1 or 0; c.mano = abs(c.vf) < 1 end
  -- atascada contra algo: marcha atrás un momento
  if abs(c.vf) < 1 and vm > 0 then c.atasco = (c.atasco or 0) + dt else c.atasco = max(0, (c.atasco or 0) - dt * 2) end
  if c.atasco > 1.1 then c.atasco, c.marcha = 0, 1.2 + rnd() * .5 end
  if (c.marcha or 0) > 0 then c.marcha = c.marcha - dt; c.gas, c.freno, c.mando, c.mano = 0, 1, -c.mando, false end
  c.picado = max(0, (c.picado or 0) - dt)
  -- mientras no te ha encontrado sigue viniendo (y no puedes darle esquinazo); después, hay que perderla de vista
  c.edad = (c.edad or 0) + dt
  if directo or d < 22 then c.visto, P.contacto = true, true; c.edad = 0; return d end
  return (c.visto or c.edad > 12) and d + 100 or 0
end

-- una vez por imagen. o: el coche o la persona del jugador; devuelve true si acaban de detenerle
function P.paso(dt, o, encoche, vista)
  for k = #P.patrullas, 1, -1 do                          -- las que ya no llevo yo (chocó la otra consola, o me la he quedado)
    local c = P.patrullas[k]
    if M.por[c.id] ~= c or c.rem or c == M.yo or c.hum then c.poli = nil; if c == M.yo then c.sirena = nil end; table.remove(P.patrullas, k) end
  end
  if P.preso > 0 then P.preso = P.preso - dt; return end
  if P.nivel <= 0 then G.presa = nil return end
  local apie = not encoche
  G.presa = apie and o or nil
  campoT = campoT - dt
  if campoT <= 0 or not campo then campoT = .4; campo = mide(nodo(o.x, o.y)) end
  local vo = sqrt((o.vx or 0) ^ 2 + (o.vy or 0) ^ 2)
  local cerca, junto = 1e9, false
  for k = #P.patrullas, 1, -1 do
    local c = P.patrullas[k]
    local d = sqrt((c.x - o.x) ^ 2 + (c.y - o.y) ^ 2)
    cerca = min(cerca, conduce(c, o, dt, apie, vo))
    if d < (apie and 4 or 7.5) and abs(c.vf) < 5 then junto = true end
    c.ronda = apie and d < 45 and (c.ronda or 0) + dt or 0
    if apie and (not c.agente or G.por[c.agente.id] ~= c.agente) and (d < 15 and abs(c.vf) < 2.5 or c.ronda > 3.5 and abs(c.vf) < 4) then         -- se baja un guardia y sigue a pie
      local l = c.m.r + .6
      local x, y = Q.choca(c.x + sin(c.a) * l, c.y - cos(c.a) * l, .35)
      c.agente = G.guardia(x, y, c.a)
    end
    if (d > 170 or not c.visto and c.edad > 22) and not vista(c.x, c.y, 5) then if c.visto then P.perdido = max(P.perdido, .01) end; suelta(c); table.remove(P.patrullas, k) end   -- muy lejos o perdida: entra otra
  end
  if apie then
    for _, p in ipairs(G.lista) do
      if not p.rem and p.tipo == 'guardia' then
        local d = (p.x - o.x) ^ 2 + (p.y - o.y) ^ 2
        if p.est == 'anda' and d < 900 then p.est, p.t = 'persigue', 0 end
        if p.est == 'persigue' then cerca = min(cerca, sqrt(d) * 1.6); if d < 625 then P.contacto = true end; if d < 1.1 and o.est == 'pie' then junto = true; P.cerco = P.cerco + dt * 3 end end
      end
    end
  end
  entra = entra - dt
  if #P.patrullas < P.nivel and entra <= 0 and not (P.contacto and P.perdido > 0) then
    entra = .25
    local c = M.entra(8, o.x, o.y, 50, 105, vista)
    if c then entra = 1.5; c.ia, c.poli, c.sirena, c.agente, c.atasco, c.marcha, c.visto, c.edad = nil, true, true, nil, 0, 0, nil, 0; P.patrullas[#P.patrullas + 1] = c end
  end
  -- te han perdido de vista
  if cerca > 40 and P.contacto then P.perdido = P.perdido + dt else P.perdido = 0 end
  if P.perdido > 6 + 2 * P.nivel then P.limpia(); if P.aviso then P.aviso('Les has dado esquinazo') end; if P.cambia then P.cambia() end return end
  -- detenido: parado y con una patrulla o un guardia encima
  if junto and vo < 2.5 then P.cerco = P.cerco + dt else P.cerco = max(0, P.cerco - dt * 2) end
  if P.cerco > 1.5 then
    P.multa = 30 * P.nivel
    P.limpia(); P.preso = 2.6
    return true
  end
end
return P
