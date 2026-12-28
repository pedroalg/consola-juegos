-- La partida, a 60 pasos por segundo. No dibuja ni suena: deja avisos en J.avisos. Los rivales de la máquina están en ia.lua.
local N = require 'niveles'
local J = {}
local min, max, abs, floor, ceil, sqrt, cos, sin, pi, exp = math.min, math.max, math.abs, math.floor, math.ceil, math.sqrt, math.cos, math.sin, math.pi, math.exp
local azar = math.random

J.W, J.H, J.CX, J.CY, J.AX, J.AY = 1280, 720, 640, 372, 535, 272
J.R, J.RNIDO, J.MAXCOLA, J.VEL = 24, 50, 12, 285
J.LLUVIA = 20                                    -- segundos finales con lluvia de estrellas
J.PODERES = { 'iman', 'botas', 'escudo', 'rayo' }
local NIDOS = { { x = 178, y = 372 }, { x = 1102, y = 372 }, { x = 640, y = 160 }, { x = 640, y = 588 } }
local IMP, RECARGA, VIMP = .2, 1, 800
local PASO, HUECO, CUELLO = 5, 25, 34            -- la cola sigue el rastro: un punto cada PASO píxeles
J.RECARGA = RECARGA

local function dist(a, b) local x, y = a.x - b.x, a.y - b.y; return sqrt(x * x + y * y) end
J.dist = dist
function J.aviso(t, x, y, a, b) J.avisos[#J.avisos + 1] = { t = t, x = x, y = y, a = a or 0, b = b or 0 } end
local aviso = J.aviso

-- La estrella k de la cola vale 1, 1, 2, 2, 3, 3…: compensa arriesgarse a traer muchas de una vez. La fugaz suma 3 más.
function J.valor(cola)
  local s = 0
  for k = 1, #cola do s = s + ceil(k / 2) + (cola:sub(k, k) == 'f' and 3 or 0) end
  return s
end

---------------------------------------------------------------- partida nueva
-- cfg = { arena = 1..5, t = segundos, sombra = bool, jugadores = { { per = 1..4, tipo = 'local'|'bot'|'remoto', lado = n, hab = 0..1 }, … } }
function J.nueva(cfg)
  J.cfg, J.arena = cfg, N.arenas[cfg.arena]
  J.jug, J.est, J.pod, J.avisos = {}, {}, {}, {}
  J.t, J.previo, J.reloj, J.fin, J.oro, J.lluvia = cfg.t, 3, 0, nil, false, false
  J.nid, J.tEst, J.tPod, J.tFug = 0, 0, 9, 16
  for i, c in ipairs(cfg.jugadores) do
    local n = NIDOS[i]
    J.jug[i] = { i = i, per = c.per, tipo = c.tipo, lado = c.lado, hab = c.hab or .5, nido = n, x = n.x, y = n.y, vx = 0, vy = 0,
      dx = n.x < 640 and 1 or n.x > 640 and -1 or 0, dy = n.x == 640 and (n.y < 372 and 1 or -1) or 0, cola = '', puntos = 0,
      imp = 0, rec = 0, atur = 0, inv = 0, iman = 0, botas = 0, escudo = 0, tp = 0, f = 0, ndash = 0, ras = {}, robadas = 0, mejor = 0 }
  end
  J.sombra = cfg.sombra and { x = 640, y = 372, vx = 0, vy = 0, atur = 0, panza = '', sale = 8 } or nil
  J.viento = J.arena.viento and { est = 'calma', t = 7, a = 0 } or nil
  J.geis = {}
  for i, g in ipairs(J.arena.geiseres or {}) do J.geis[i] = { x = g.x, y = g.y, est = 0, t = 0 } end
  J.tGeis = 6
  for _ = 1, 5 + #J.jug do J.nuevaEstrella('n', nil, nil, 1) end
end

---------------------------------------------------------------- terreno
local function borde(x, y, margen)               -- >1 fuera del campo (óvalo con las esquinas algo llenas)
  local a, b = J.AX - (margen or 0), J.AY - (margen or 0)
  return (abs((x - J.CX) / a) ^ 2.5 + abs((y - J.CY) / b) ^ 2.5)
end
function J.libre(x, y, r)
  if borde(x, y, r) > 1 then return false end
  for _, o in ipairs(J.arena.obs) do if (x - o.x) ^ 2 + (y - o.y) ^ 2 < (o.r + r) ^ 2 then return false end end
  for _, o in ipairs(J.arena.portales or {}) do if (x - o.x) ^ 2 + (y - o.y) ^ 2 < (34 + r) ^ 2 then return false end end
  for _, o in ipairs(J.geis) do if (x - o.x) ^ 2 + (y - o.y) ^ 2 < (34 + r) ^ 2 then return false end end
  return true
end
local function choca(p, r)                       -- saca un círculo de los obstáculos y lo deja dentro del campo
  for _, o in ipairs(J.arena.obs) do
    local x, y = p.x - o.x, p.y - o.y; local d = sqrt(x * x + y * y); local m = o.r + r
    if d < m then
      if d < .01 then x, y, d = 1, 0, 1 end
      x, y = x / d, y / d; p.x, p.y = o.x + x * m, o.y + y * m
      local v = p.vx * x + p.vy * y; if v < 0 then p.vx, p.vy = p.vx - v * x, p.vy - v * y end
    end
  end
  local f = borde(p.x, p.y)
  if f > 1 then
    local k = f ^ (-1 / 2.5); p.x, p.y = J.CX + (p.x - J.CX) * k, J.CY + (p.y - J.CY) * k
    local x, y = (p.x - J.CX) / J.AX ^ 2, (p.y - J.CY) / J.AY ^ 2; local d = sqrt(x * x + y * y); x, y = x / d, y / d
    local v = p.vx * x + p.vy * y; if v > 0 then p.vx, p.vy = p.vx - v * x, p.vy - v * y end
  end
end

---------------------------------------------------------------- estrellas y poderes
function J.nuevaEstrella(k, x, y, cae, ox, oy)   -- cae: segundos hasta tocar suelo. ox, oy: de dónde salta (si no, del cielo)
  if #J.est >= 24 then return end
  if not x then
    for _ = 1, 40 do
      x, y = J.CX + (azar() * 2 - 1) * J.AX, J.CY + (azar() * 2 - 1) * J.AY
      local ok = J.libre(x, y, 28)
      for _, p in ipairs(J.jug) do if dist(p.nido, { x = x, y = y }) < 120 or dist(p, { x = x, y = y }) < 90 then ok = false end end
      if ok then break end
    end
  end
  local e = { x = x, y = y, vx = 0, vy = 0 }; choca(e, 16)
  J.nid = J.nid % 3000 + 1
  J.est[#J.est + 1] = { id = J.nid, k = k, x = e.x, y = e.y, vx = 0, vy = 0, cae = cae or .9, tot = cae or .9, ox = ox, oy = oy, t = 0 }
end
local function esparce(cola, x, y, desde)
  local a = azar() * 2 * pi
  for i = desde or 1, #cola do
    local b, d = a + i * 2.4, 55 + azar() * 75
    J.nuevaEstrella(cola:sub(i, i), x + cos(b) * d, y + sin(b) * d, .45, x, y)
  end
end

---------------------------------------------------------------- jugadores
function J.puntoCola(p, k)
  local r = p.ras; local q = r[min(#r, floor((CUELLO + HUECO * (k - 1)) / PASO))]
  if q then return q[1], q[2] end
  return p.x, p.y
end
function J.rastro(p)
  local r = p.ras; local u = r[1]; local d = u and sqrt((p.x - u[1]) ^ 2 + (p.y - u[2]) ^ 2) or 0
  if not u then r[1] = { p.x, p.y }; return end
  if d > 150 then table.insert(r, 1, { p.x, p.y }) else      -- salto de portal: la cola va saliendo poco a poco
    local n = floor(d / PASO); local x, y = u[1], u[2]
    for i = 1, n do table.insert(r, 1, { x + (p.x - x) * i * PASO / d, y + (p.y - y) * i * PASO / d }) end
  end
  while #r > 75 do r[#r] = nil end
end
function J.vmax(p) return J.VEL * (1 - .022 * #p.cola) * (p.botas > 0 and 1.3 or 1) end

function J.mueve(p, c, dt)                       -- también la usa la consola invitada para mover a su jugador en el acto
  for _, k in ipairs{ 'imp', 'rec', 'inv', 'iman', 'botas', 'escudo', 'tp' } do p[k] = max(0, p[k] - dt) end
  if p.atur > 0 then
    p.atur = max(0, p.atur - dt); local k = exp(-(J.arena.hielo and 1.5 or 4) * dt); p.vx, p.vy = p.vx * k, p.vy * k
  else
    local m = sqrt(c.x * c.x + c.y * c.y)
    if m > .15 then p.dx, p.dy = c.x / m, c.y / m end
    if c.imp and p.rec <= 0 and p.imp <= 0 then
      p.imp, p.rec, p.ix, p.iy, p.ndash = IMP, RECARGA, p.dx, p.dy, p.ndash + 1; aviso('impulso', p.x, p.y, p.i)
    end
    if p.imp > 0 then p.vx, p.vy = p.ix * VIMP, p.iy * VIMP
    else
      local v = J.vmax(p); local s = m > 1 and v / m or v
      local k = 1 - exp(-(J.arena.hielo and 2.6 or 14) * dt)
      p.vx, p.vy = p.vx + (c.x * s - p.vx) * k, p.vy + (c.y * s - p.vy) * k
      local w = sqrt(p.vx ^ 2 + p.vy ^ 2); if w > v * 1.15 then local q = exp(-9 * dt); p.vx, p.vy = p.vx * q, p.vy * q end
    end
  end
  local wx, wy = 0, 0
  if J.viento and J.viento.est == 'sopla' and p.imp <= 0 and not J.enNido(p) then wx, wy = cos(J.viento.a) * 125, sin(J.viento.a) * 125 end
  p.x, p.y = p.x + (p.vx + wx) * dt, p.y + (p.vy + wy) * dt
  if p.tp <= 0 then for _, o in ipairs(J.arena.portales or {}) do if dist(p, o) < 26 then
    local d = J.arena.portales[o.a]; aviso('portal', p.x, p.y, o.k); p.x, p.y, p.tp = d.x + p.dx * 30, d.y + p.dy * 30, 1; aviso('portal', d.x, d.y, o.k); break end end end
  choca(p, J.R)
  J.rastro(p)
end
function J.enNido(p) return dist(p, p.nido) < J.RNIDO + 8 end
local function aSalvo(p) return p.inv > 0 or p.atur > 0 or J.enNido(p) end

local function aturde(p, s, vx, vy, suelta)
  p.atur, p.inv, p.imp, p.vx, p.vy, p.f = s, s + .9, 0, vx or 0, vy or 0, (p.f + 1) % 1000
  if suelta and #p.cola > 0 then local c = p.cola; p.cola = ''; esparce(c, p.x, p.y) end
end
J.aturde = aturde

local function embestidas(p)
  if p.imp <= 0 then return end
  for _, q in ipairs(J.jug) do if q.lado ~= p.lado then
    if dist(p, q) < J.R * 2 + 8 and not aSalvo(q) then
      if q.escudo > 0 then
        q.escudo = 0; q.inv = .6; p.imp = 0; p.f = (p.f + 1) % 1000; p.vx, p.vy = -p.ix * 480, -p.iy * 480; aviso('escudo', q.x, q.y, q.i); return
      elseif q.imp > 0 and p.ix * q.ix + p.iy * q.iy < -.3 then            -- de frente y los dos a la carga: rebotan
        for _, z in ipairs{ p, q } do z.imp = 0; z.f = (z.f + 1) % 1000; z.vx, z.vy = -z.ix * 520, -z.iy * 520; z.inv = .4 end
        aviso('choque', (p.x + q.x) / 2, (p.y + q.y) / 2); return
      end
      local n = #q.cola; aturde(q, 1.1, p.ix * 430, p.iy * 430, true); aviso('golpe', q.x, q.y, q.i, n); return
    end
    if q.inv <= 0 and q.escudo <= 0 and not J.enNido(q) then
      for k = 1, #q.cola do
        local x, y = J.puntoCola(q, k)
        if (x - p.x) ^ 2 + (y - p.y) ^ 2 < 34 * 34 then                     -- corta la cola y se queda el trozo
          local trozo = q.cola:sub(k); q.cola = q.cola:sub(1, k - 1)
          local cabe = J.MAXCOLA - #p.cola; p.cola = p.cola .. trozo:sub(1, cabe); esparce(trozo, x, y, cabe + 1)
          p.robadas = p.robadas + #trozo; q.inv = max(q.inv, 1); aviso('roba', x, y, p.i, #trozo); break
        end
      end
    end
  end end
  local s = J.sombra
  if s and s.sale <= 0 and s.atur <= 0 and dist(p, s) < 70 then
    s.atur = 3; s.vx, s.vy = p.ix * 300, p.iy * 300; esparce(s.panza, s.x, s.y); aviso('sombraGolpe', s.x, s.y, #s.panza); s.panza = ''
    p.imp = 0; p.f = (p.f + 1) % 1000; p.vx, p.vy = -p.ix * 380, -p.iy * 380
  end
end

local function recoge(p, dt)
  if p.atur <= 0 then
    for i = #J.est, 1, -1 do local e = J.est[i]
      if e.cae <= 0 then
        local d = dist(p, e)
        if p.iman > 0 and d < 190 and d > 1 and #p.cola < J.MAXCOLA then local v = 420 * dt / d; e.x, e.y = e.x + (p.x - e.x) * v, e.y + (p.y - e.y) * v end
        if d < J.R + 20 and #p.cola < J.MAXCOLA then
          p.cola = p.cola .. e.k; table.remove(J.est, i); aviso('coge', e.x, e.y, p.i, #p.cola)
        end
      end
    end
    for i = #J.pod, 1, -1 do local e = J.pod[i]
      if dist(p, e) < J.R + 26 then
        table.remove(J.pod, i); aviso('poder', e.x, e.y, e.k, p.i); local k = J.PODERES[e.k]
        if k == 'iman' then p.iman = 8 elseif k == 'botas' then p.botas = 8 elseif k == 'escudo' then p.escudo = 15
        else for _, q in ipairs(J.jug) do if q.lado ~= p.lado and q.inv <= 0 and q.atur <= 0 then
          if q.escudo > 0 then q.escudo = 0; aviso('escudo', q.x, q.y, q.i) else local n = q.inv; aturde(q, 1.4); q.inv = n; aviso('rayo', q.x, q.y, q.i) end end end end
      end
    end
  end
  if #p.cola > 0 and p.atur <= 0 then                                       -- a casa (también vale el nido de la pareja)
    for _, q in ipairs(J.jug) do if q.lado == p.lado and dist(p, q.nido) < J.RNIDO then
      local v, n = J.valor(p.cola), #p.cola; p.puntos = p.puntos + v; p.mejor = max(p.mejor, v); p.cola = ''
      aviso('guarda', q.nido.x, q.nido.y, p.i * 100 + n, v); break end end
  end
end

---------------------------------------------------------------- la Sombra: persigue a quien más lleva y se lo come
local function mueveSombra(dt)
  local s = J.sombra; if not s then return end
  if s.sale > 0 then s.sale = s.sale - dt; if s.sale <= 0 then aviso('sombraSale', s.x, s.y) end; return end
  if s.atur > 0 then s.atur = max(0, s.atur - dt); local k = exp(-3 * dt); s.vx, s.vy = s.vx * k, s.vy * k
  else
    local o, best
    for _, p in ipairs(J.jug) do if #p.cola > 0 and not J.enNido(p) then local v = #p.cola * 90 - dist(s, p); if #p.cola >= 2 and (not best or v > best) then best, o = v, p end end end
    if not o then for _, e in ipairs(J.est) do if e.cae <= 0 then local v = -dist(s, e); if not best or v > best then best, o = v, e end end end end
    local v = 118 + 30 * (1 - J.t / J.cfg.t); local x, y = 0, 0
    if o then local d = max(1, dist(s, o)); x, y = (o.x - s.x) / d, (o.y - s.y) / d end
    for _, q in ipairs(J.jug) do local d = dist(s, q.nido); if d < 150 then local f = (150 - d) / 45; x, y = x + (s.x - q.nido.x) / d * f, y + (s.y - q.nido.y) / d * f end end
    local k = 1 - exp(-3 * dt); s.vx, s.vy = s.vx + (x * v - s.vx) * k, s.vy + (y * v - s.vy) * k
    for _, p in ipairs(J.jug) do if #p.cola > 0 and dist(s, p) < 58 and not aSalvo(p) and p.imp <= 0 then
      if p.escudo > 0 then p.escudo = 0; p.inv = 1; aviso('escudo', p.x, p.y, p.i)
      else aviso('traga', p.x, p.y, p.i, #p.cola); s.panza = (s.panza .. p.cola):sub(1, 15); p.cola = ''; aturde(p, .9, s.vx, s.vy) end end end
    for i = #J.est, 1, -1 do local e = J.est[i]; if e.cae <= 0 and dist(s, e) < 40 and #s.panza < 15 then s.panza = s.panza .. e.k; table.remove(J.est, i); aviso('bocado', e.x, e.y) end end
  end
  s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt                                -- flota: solo la frena el borde
  local f = borde(s.x, s.y); if f > 1 then local k = f ^ (-1 / 2.5); s.x, s.y = J.CX + (s.x - J.CX) * k, J.CY + (s.y - J.CY) * k end
end

---------------------------------------------------------------- trampas de cada escenario
local function trampas(dt)
  local v = J.viento
  if v then
    v.t = v.t - dt
    if v.t <= 0 then
      if v.est == 'calma' then v.est, v.t, v.a = 'avisa', 1.5, azar(0, 7) * pi / 4; aviso('viento', 640, 372)
      elseif v.est == 'avisa' then v.est, v.t = 'sopla', 3.8
      else v.est, v.t = 'calma', 5 + azar() * 3 end
    end
    if v.est == 'sopla' then for _, e in ipairs(J.est) do if e.cae <= 0 then e.x, e.y = e.x + cos(v.a) * 45 * dt, e.y + sin(v.a) * 45 * dt; choca(e, 16) end end end
  end
  if #J.geis > 0 then
    J.tGeis = J.tGeis - dt
    if J.tGeis <= 0 then
      J.tGeis = 4.2; local a = azar(#J.geis); local b = (a + azar(#J.geis - 1) - 1) % #J.geis + 1
      J.geis[a].est, J.geis[a].t = 1, 1.3; J.geis[b].est, J.geis[b].t = 1, 1.3
    end
    for _, g in ipairs(J.geis) do if g.est > 0 then
      g.t = g.t - dt
      if g.est == 2 then for _, p in ipairs(J.jug) do if dist(p, g) < 66 and p.inv <= 0 and p.atur <= 0 and p.imp <= 0 then
        local d = max(1, dist(p, g)); local n = #p.cola
        if p.escudo > 0 then p.escudo = 0; p.inv = 1; aviso('escudo', p.x, p.y, p.i) else aturde(p, 1.1, (p.x - g.x) / d * 420, (p.y - g.y) / d * 420, true); aviso('golpe', p.x, p.y, p.i, n) end end end end
      if g.t <= 0 then if g.est == 1 then g.est, g.t = 2, .9; aviso('geiser', g.x, g.y); esparce('nn', g.x, g.y) else g.est = 0 end end
    end end
  end
end

---------------------------------------------------------------- marcador
function J.lados()                               -- { { lado, puntos, jugadores }, … } de más a menos
  local m, l = {}, {}
  for _, p in ipairs(J.jug) do local s = m[p.lado]; if not s then s = { lado = p.lado, puntos = 0, jug = {} }; m[p.lado] = s; l[#l + 1] = s end
    s.puntos = s.puntos + p.puntos; s.jug[#s.jug + 1] = p end
  table.sort(l, function(a, b) if a.puntos ~= b.puntos then return a.puntos > b.puntos end return a.lado < b.lado end)
  return l
end

---------------------------------------------------------------- un paso. mandos[i] = { x, y, imp } de los jugadores de aquí
function J.paso(dt, mandos)
  if J.fin then return end
  J.reloj = J.reloj + dt
  if J.previo > 0 then local a = ceil(J.previo); J.previo = J.previo - dt; if J.previo <= 0 then aviso('ya', 640, 372) elseif ceil(J.previo) ~= a then aviso('cuenta', 640, 372) end
    for _, e in ipairs(J.est) do e.cae = max(0, e.cae - dt) end; return end
  local antes = J.t; J.t = max(0, J.t - dt)
  if antes > J.LLUVIA and J.t <= J.LLUVIA then J.lluvia = true; aviso('lluvia', 640, 372) end
  if J.t > 0 and J.t <= 5 and ceil(J.t) ~= ceil(antes) then aviso('cuenta', 640, 372) end
  J.tEst = J.tEst - dt
  if J.tEst <= 0 then J.tEst = J.lluvia and .33 or .85; if #J.est < (J.lluvia and 20 or 6 + 2 * #J.jug) then J.nuevaEstrella('n') end end
  J.tFug = J.tFug - dt; if J.tFug <= 0 then J.tFug = 15 + azar() * 6; J.nuevaEstrella('f') end
  J.tPod = J.tPod - dt
  if J.tPod <= 0 then
    J.tPod = 10 + azar() * 4
    if #J.pod < 2 then for _ = 1, 30 do local x, y = J.CX + (azar() * 2 - 1) * J.AX * .8, J.CY + (azar() * 2 - 1) * J.AY * .8
      if J.libre(x, y, 34) then J.nid = J.nid % 3000 + 1; J.pod[#J.pod + 1] = { id = J.nid, k = azar(#J.PODERES), x = x, y = y, t = 0 }; aviso('poderSale', x, y); break end end end
  end
  for _, e in ipairs(J.est) do e.cae = max(0, e.cae - dt); e.t = e.t + dt
    if e.k == 'f' and e.cae <= 0 then                                        -- la fugaz huye de quien se acerca
      local o, d = nil, 190; for _, p in ipairs(J.jug) do local q = dist(p, e); if q < d then o, d = p, q end end
      local tx, ty = cos(e.t * 1.3 + e.id) * 50, sin(e.t * 1.7 + e.id) * 50; if o and d > 1 then tx, ty = (e.x - o.x) / d * 185, (e.y - o.y) / d * 185 end
      local k = 1 - exp(-5 * dt); e.vx, e.vy = e.vx + (tx - e.vx) * k, e.vy + (ty - e.vy) * k; e.x, e.y = e.x + e.vx * dt, e.y + e.vy * dt; choca(e, 16)
    end end
  trampas(dt)
  for i, p in ipairs(J.jug) do
    if p.tipo == 'remoto' then J.remoto(p, dt)
    else J.mueve(p, p.tipo == 'bot' and J.ia(p, dt) or mandos[i] or { x = 0, y = 0 }, dt) end
  end
  for _, p in ipairs(J.jug) do embestidas(p) end
  for _, p in ipairs(J.jug) do recoge(p, dt) end
  mueveSombra(dt)
  if J.t <= 0 then                                                            -- con empate arriba se sigue hasta que alguien puntúe
    local l = J.lados()
    if l[2] and l[1].puntos == l[2].puntos and (J.tOro or 0) < 40 then if not J.oro then J.oro = true; J.tOro = 0; aviso('oro', 640, 372) end; J.tOro = J.tOro + dt
    else J.fin = l[1].lado; if l[2] and l[1].puntos == l[2].puntos then J.fin = 0 end; J.tOro = nil; aviso('fin', 640, 372) end
  end
end
-- Jugador que mueve la otra consola: red.lua deja en p.rem lo último que dijo.
function J.remoto(p, dt)
  local r = p.rem
  if p.atur > 0 or not r or r.f ~= p.f then local d = p.ndash; J.mueve(p, { x = 0, y = 0 }, dt); p.ndash = d; return end
  for _, k in ipairs{ 'imp', 'rec', 'inv', 'iman', 'botas', 'escudo', 'tp' } do p[k] = max(0, p[k] - dt) end
  p.vx, p.vy, p.dx, p.dy = r.vx, r.vy, r.dx, r.dy
  if r.d ~= p.ndash then p.ndash = r.d; p.imp, p.ix, p.iy = IMP, r.dx, r.dy; aviso('impulso', p.x, p.y, p.i) end
  local d = sqrt((r.x - p.x) ^ 2 + (r.y - p.y) ^ 2)
  if d > 170 then p.x, p.y = r.x, r.y else local k = 1 - exp(-28 * dt); p.x, p.y = p.x + (r.x - p.x) * k, p.y + (r.y - p.y) * k end
  J.rastro(p)
end
J.ia = require 'ia' (J)
return J
