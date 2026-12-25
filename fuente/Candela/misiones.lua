-- Encargos. Cada uno empieza al pararse junto a quien lo da; los puntos salen de una semilla, así las dos consolas ven lo mismo.
-- A dobles el encargo es de los dos: cualquiera puede llegar al punto y los dos cobran. El reloj lo lleva quien lo empezó.
local Q, M, G, R, P = require 'ciudad', require 'coches', require 'gente', require 'red', require 'policia'
local min, max, abs, sqrt, floor = math.min, math.max, math.abs, math.sqrt, math.floor
local Mi = {dinero = 0, mejoras = {}, hechos = {}, mejor = nil, act = nil, fuera = true, cartel = function() end, suena = function() end, taller = function() end}
local S = Q.d.sitios

-- el nudo con coches más cercano a un punto
local function nudoDe(x, y)
  local b, bn = 1e12, 1
  for n, q in ipairs(Q.nudos) do if #Q.sale[n] > 0 then local d = (q[1] - x) ^ 2 + (q[2] - y) ^ 2; if d < b then b, bn = d, n end end end
  return bn
end
-- un sitio en la acera junto al nudo n (para parar al lado) y el propio cruce (para pasar por él)
local function esquina(n, g)
  local l = Q.sale[n]
  local s = l[g and g:random(#l) or 1]
  local t = s.t
  local x, y, dx, dy = Q.punto(t, s.s > 0 and Q.recorte(t) or t.L - Q.recorte(t))
  local lado = g and g:random(2) * 2 - 3 or 1
  x, y = Q.choca(x - dy * (t.media + 1.7) * lado, y + dx * (t.media + 1.7) * lado, .6)
  return {x, y, 3.6, true}
end
local function cruce(n) return {Q.nudos[n][1], Q.nudos[n][2], 8, false} end
local function lejos(g, n, d0, d1)                       -- un nudo a entre d0 y d1 metros
  local a = Q.nudos[n]
  for _ = 1, 200 do
    local m = g:random(#Q.nudos)
    local b = Q.nudos[m]
    local d = sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
    if #Q.sale[m] > 1 and d >= d0 and d <= d1 then return m end
  end
  return n
end
-- un paseo por las calles, respetando los sentidos y sin volver atrás: avanza unos `tanto` metros y devuelve el nudo
local function pasea(g, n, tanto, de)
  local hecho = 0
  for _ = 1, 30 do
    local op = {}
    for _, s in ipairs(Q.sale[n]) do if s.t ~= de then op[#op + 1] = s end end
    if #op == 0 then break end
    local s = op[g:random(#op)]
    n, de, hecho = Q.fin(s.t, s.s), s.t, hecho + s.t.L
    if hecho >= tanto then break end
  end
  return n, de
end
local function largo(l, x, y) local s = 0; for _, p in ipairs(l) do s = s + abs(p[1] - x) + abs(p[2] - y); x, y = p[1], p[2] end return s end
local N = {}
for k, q in pairs(S) do N[k] = nudoDe(q[1], q[2]) end
-- {clave, nombre, quién lo da, nudo donde espera}
Mi.LISTA = {
  {k = 'taxi', nombre = 'Taxi', tipo = 'traje', en = N.taxi, pide = 'Llévame en coche',
    haz = function(g, m) local p = esquina(lejos(g, N.taxi, 350, 800), g); m.puntos = {p}; m.t = largo(m.puntos, m.x, m.y) / 7 + 20; m.premio = 40; m.que = 'Lleva al cliente' end},
  {k = 'reparto', nombre = 'Reparto', tipo = 'senor', en = N.reparto, pide = 'Reparte la fruta',
    haz = function(g, m)
      local n = N.reparto; m.puntos = {}
      for k = 1, 3 do n = lejos(g, n, 200, 450); m.puntos[k] = esquina(n, g) end
      m.t = largo(m.puntos, m.x, m.y) / 7 + 40; m.premio = 90; m.que = 'Entrega'
    end},
  {k = 'carrera', nombre = 'Contrarreloj', tipo = 'corredora', en = N.carrera, pide = 'Da la vuelta a tiempo',
    haz = function(g, m)                                 -- un paseo por las calles sin volver atrás, y regreso
      local n, de = N.carrera, nil; m.puntos = {}
      for k = 1, 7 do n, de = pasea(g, n, 110, de); m.puntos[k] = cruce(n) end
      m.puntos[8] = cruce(N.carrera); m.t = largo(m.puntos, m.x, m.y) / 9 + 20; m.premio = 70; m.que = 'Control'; m.cuenta = true
    end},
  {k = 'fuga', nombre = 'Fuga', tipo = 'rizos', en = N.fuga, pide = 'Despista a la policía',
    haz = function(g, m) m.puntos = {}; m.t = 150; m.premio = 120; m.que = 'Despista a la policía'; m.fuga = true end},
  {k = 'bus', nombre = 'Autobús', tipo = 'abuela', pos = {Q.d.bus[1] + Q.d.bus[4] * 3.2, Q.d.bus[2] + Q.d.bus[5] * 3.2}, bus = true, pide = 'Haz la línea con el autobús',
    haz = function(g, m)
      local n, de = N.bus, nil; m.puntos = {}
      for k = 1, 5 do n, de = pasea(g, n, 220, de); m.puntos[k] = esquina(n, g) end
      m.t = largo(m.puntos, m.x, m.y) / 5.5 + 80; m.premio = 160; m.que = 'Parada'
    end},
}
-- talleres: aquí se gasta el dinero
Mi.TALLERES = {esquina(N.taller1), esquina(N.taller2), esquina(N.taller3), esquina(N.taller4)}
Mi.PRECIOS = {{k = 'zapas', n = 'Zapatillas de correr', p = 150, ayuda = 'Corres más que los guardias, de sobra'}, {k = 'abogado', n = 'Un buen abogado', p = 250, ayuda = 'Las multas te salen a mitad de precio'}, {k = 'motor', n = 'Motor trucado', p = 400, ayuda = 'Cualquier coche que conduzcas corre y acelera más'}}
for n, l in ipairs(Mi.LISTA) do
  local p = l.pos and {Q.choca(l.pos[1], l.pos[2], .6)} or esquina(l.en); l.x, l.y, l.n = p[1], p[2], n
  local c = l.pos and Q.d.bus or Q.nudos[l.en]
  l.a = math.atan2(c[2] - l.y, c[1] - l.x)
end

-- Guardado ----------------------------------------------------------------------------
function Mi.lee()
  local s = love.filesystem.read('partida.txt') or ''
  Mi.dinero = max(0, min(999999, tonumber(s:match('dinero=(%d+)')) or 0))
  Mi.mejor = tonumber(s:match('mejor=(%d+)'))
  for _, l in ipairs(Mi.LISTA) do Mi.hechos[l.k] = tonumber(s:match(l.k .. '=(%d+)')) or 0 end
  for _, q in ipairs(Mi.PRECIOS) do Mi.mejoras[q.k] = s:match(q.k .. '=1') ~= nil end
  local p = s:match('postales=([01]+)') or ''; Mi.vistas = {}
  for i = 1, #Mi.POSTALES do Mi.vistas[i] = p:sub(i, i) == '1' or nil end
  local q = s:match('pisos=([01]+)') or ''; Mi.mios = {}
  for i = 1, #Mi.PISOS do Mi.mios[i] = q:sub(i, i) == '1' or nil end
  Mi.aplica()
end
-- Pisos (se compran en su portal: dan alquiler y un sitio al que volver) y Metro (viajar entre bocas cuesta 2 €)
local PRECIO = {1500, 2500, 4000, 6000, 9000, 14000, 20000, 30000}
Mi.PISOS = {}; for i, q in ipairs(Q.d.pisos or {}) do Mi.PISOS[i] = {x = q[1], y = q[2], n = 'Piso en ' .. (Q.zona(q[1], q[2]) or 'Madrid'), p = PRECIO[i] or 30000} end
Mi.mios = {}; Mi.METRO = Q.d.metro or {}; Mi.piso, Mi.metro = function() end, function() end
function Mi.renta() local n = 0; for i, q in ipairs(Mi.PISOS) do if Mi.mios[i] then n = n + q.p * .02 end end return floor(n) end
function Mi.casa() local c; for i, q in ipairs(Mi.PISOS) do if Mi.mios[i] then c = q end end return c end
local tRenta = 0
local function renta(dt)
  tRenta = tRenta + dt; if tRenta < 120 then return end; tRenta = 0
  local n = Mi.renta(); if n > 0 then Mi.dinero = Mi.dinero + n; Mi.guarda(); Mi.cartel('Alquileres de tus pisos: +' .. n .. ' €'); Mi.suena 'ding' end
end
-- Postales de Madrid: acercarse a cada sitio icónico. Cada jugador lleva las suyas (se guardan en su consola).
Mi.POSTALES = Q.d.postales or {}; Mi.vistas = {}
function Mi.postales() local n = 0; for i = 1, #Mi.POSTALES do if Mi.vistas[i] then n = n + 1 end end return n, #Mi.POSTALES end
local tPost = 0
local function postales(dt, o)
  tPost = tPost - dt; if tPost > 0 then return end; tPost = .25
  for i, q in ipairs(Mi.POSTALES) do
    if not Mi.vistas[i] and (q[1] - o.x) ^ 2 + (q[2] - o.y) ^ 2 < 13 ^ 2 then
      Mi.vistas[i] = true; local n, t = Mi.postales(); local premio = n == t and 2100 or 100
      Mi.dinero = Mi.dinero + premio; Mi.guarda(); Mi.suena 'logro'
      Mi.cartel(n == t and '¡Todas las postales de Madrid! +2.100 €' or 'Postal: ' .. q[3] .. '  (' .. n .. ' de ' .. t .. ')  +100 €'); return
    end
  end
end
function Mi.aplica() M.truco, G.zapas = Mi.mejoras.motor, Mi.mejoras.zapas end
function Mi.guarda()
  local t = {'dinero=' .. floor(Mi.dinero)}
  if Mi.mejor then t[#t + 1] = 'mejor=' .. floor(Mi.mejor) end
  for _, l in ipairs(Mi.LISTA) do t[#t + 1] = l.k .. '=' .. (Mi.hechos[l.k] or 0) end
  for _, q in ipairs(Mi.PRECIOS) do if Mi.mejoras[q.k] then t[#t + 1] = q.k .. '=1' end end
  local p = {}; for i = 1, #Mi.POSTALES do p[i] = Mi.vistas[i] and '1' or '0' end; t[#t + 1] = 'postales=' .. table.concat(p)
  p = {}; for i = 1, #Mi.PISOS do p[i] = Mi.mios[i] and '1' or '0' end; t[#t + 1] = 'pisos=' .. table.concat(p)
  love.filesystem.write('partida.txt', table.concat(t, '\n'))
end
function Mi.total() local n = 0; for _, v in pairs(Mi.hechos) do n = n + v end return n end
function Mi.multa(n) n = floor(min(Mi.dinero, Mi.mejoras.abogado and n / 2 or n)); Mi.dinero = Mi.dinero - n; Mi.guarda(); return n end

-- Quién espera en cada sitio ------------------------------------------------------------
function Mi.nueva()
  Mi.act, Mi.fuera = nil, true
  for _, l in ipairs(Mi.LISTA) do local p = G.fija(-10 - l.n, l.tipo, l.x, l.y, l.a); p.saluda = true; l.p = p end
end
local function monta(n, semilla, mia)
  local l = Mi.LISTA[n]
  local m = {n = n, l = l, semilla = semilla, paso = 1, mia = mia, x = l.x, y = l.y, pasado = 0}
  l.haz(love.math.newRandomGenerator(semilla), m)
  m.total = m.t
  Mi.act = m
  if l.k == 'taxi' and l.p then l.p.x = -500 end           -- el cliente va en el coche
  return m
end
local function vuelve(m) if m.l.p then m.l.p.x, m.l.p.y = m.l.x, m.l.y end end
local function acaba(ok, premio, avisar)
  local m = Mi.act
  if not m then return end
  Mi.act, Mi.fuera = nil, false
  vuelve(m)
  if avisar then R.envia{t = 'mfin', ok = ok, premio = premio} end
  if m.fuga and m.mia and not ok then P.limpia() end
  if ok then
    Mi.dinero = Mi.dinero + premio; Mi.hechos[m.l.k] = (Mi.hechos[m.l.k] or 0) + 1
    local extra = ''
    if m.cuenta then local c = floor(m.pasado * 100); if not Mi.mejor or c < Mi.mejor then Mi.mejor = c; extra = ' · ¡Tu mejor tiempo!' end end
    Mi.cartel('¡Hecho! +' .. premio .. ' €' .. extra); Mi.suena 'logro'
    if m.l.k == 'taxi' and m.puntos[1] then               -- el cliente se baja y se va andando
      local p = G.crea(); p.x, p.y = m.puntos[1][1], m.puntos[1][2]; p.z = Q.altura(p.x, p.y); p.sep = 2; G.reengancha(p); G.dice(p, 'gracias', 2.6)
    end
  else Mi.cartel(premio == -1 and 'Encargo perdido: te han detenido' or 'Se acabó el tiempo'); Mi.suena 'fallo' end
  Mi.guarda()
end
function Mi.falla(detenido) if Mi.act then acaba(false, detenido and -1 or 0, true) end end
function Mi.empieza(n)
  local s = love.math.random(1, 2 ^ 30)
  local m = monta(n, s, true)
  R.envia{t = 'mis', k = n, s = s}
  Mi.cartel(m.l.nombre .. ': ' .. m.l.pide); Mi.suena 'ding'
  if m.fuga then P.limpia(); P.delito(2) end
end
local function avanza(avisar)
  local m = Mi.act
  m.paso = m.paso + 1
  if m.paso > #m.puntos then acaba(true, m.premio + floor(max(0, m.t) / 2), avisar) return end
  if avisar then R.envia{t = 'mpaso', p = m.paso, r = floor(m.t * 10)} end
  Mi.suena 'ding'
end
-- lo que llega de la otra consola
R.al('mis', function(m)
  if type(m.k) ~= 'number' or not Mi.LISTA[m.k] or type(m.s) ~= 'number' or m.s < 1 or m.s > 2 ^ 30 then return end
  if Mi.act and (Mi.act.mia and R.manda() or Mi.act.semilla == m.s) then return end      -- los dos a la vez: vale el de la anfitriona
  if Mi.act then vuelve(Mi.act) end
  local a = monta(m.k, floor(m.s), false)
  Mi.cartel(R.nombre() .. ' empieza: ' .. a.l.nombre); Mi.suena 'ding'
end)
R.al('mpaso', function(m)
  local a = Mi.act
  if not a or type(m.p) ~= 'number' or type(m.r) ~= 'number' or m.p <= a.paso or m.p > #a.puntos then return end
  a.paso = floor(m.p); a.t = max(0, min(999, m.r / 10)); Mi.suena 'ding'
end)
R.al('mfin', function(m)
  if not Mi.act then return end
  acaba(m.ok == true, m.ok == true and max(0, min(999, floor(tonumber(m.premio) or 0))) or tonumber(m.premio) == -1 and -1 or 0, false)
end)
function Mi.solo() if Mi.act then Mi.act.mia = true end end   -- la otra consola se ha ido: sigo yo con el reloj

-- una vez por imagen. o: coche o persona del jugador
function Mi.paso(dt, o, encoche)
  postales(dt, o); renta(dt)
  local v = sqrt((o.vx or 0) ^ 2 + (o.vy or 0) ^ 2)
  local m = Mi.act
  if not m then
    local dentro
    for _, l in ipairs(Mi.LISTA) do
      local d = sqrt((o.x - l.x) ^ 2 + (o.y - l.y) ^ 2)
      if d < (encoche and 9.5 or 3.2) then
        dentro = true
        if Mi.fuera and v < 3 and P.preso <= 0 then
          if l.k == 'taxi' and not encoche then Mi.pista = 'Ven con un coche y para aquí'
          elseif l.bus and o.mod ~= 7 then Mi.pista = 'Ven con el autobús: está aquí al lado, en las cocheras'
          elseif P.nivel > 0 and l.k ~= 'fuga' then Mi.pista = 'Primero despista a la policía'
          else Mi.empieza(l.n); Mi.pista = nil; return end
        end
      end
    end
    if not dentro then                                     -- ¿parado en un taller?
      for _, q in ipairs(Mi.TALLERES) do
        if sqrt((o.x - q[1]) ^ 2 + (o.y - q[2]) ^ 2) < (encoche and 9.5 or 3.2) then dentro = true; if Mi.fuera and v < 3 and P.preso <= 0 then Mi.fuera = false; Mi.taller() end end
      end
    end
    if not dentro and not encoche and P.preso <= 0 then    -- a pie: ¿en el portal de un piso o en una boca de Metro?
      for i, q in ipairs(Mi.PISOS) do if (o.x - q.x) ^ 2 + (o.y - q.y) ^ 2 < 1.7 ^ 2 then dentro = true; if Mi.fuera then Mi.fuera = false; Mi.piso(i) end end end
      for i, q in ipairs(Mi.METRO) do
        if (o.x - q[1]) ^ 2 + (o.y - q[2]) ^ 2 < 4.2 ^ 2 then dentro = true
          if Mi.fuera then if P.nivel > 0 then Mi.pista = 'Metro: con la policía detrás no te dejan pasar' else Mi.fuera = false; Mi.metro(i) end end
        end
      end
    end
    if not dentro then Mi.fuera, Mi.pista = true, nil end
    return
  end
  m.t, m.pasado = m.t - dt, m.pasado + dt
  if m.fuga then
    if m.mia and m.pasado > 1 and P.nivel <= 0 and P.preso <= 0 then acaba(true, m.premio, true) return end
  else
    local p = m.puntos[m.paso]
    local d = sqrt((o.x - p[1]) ^ 2 + (o.y - p[2]) ^ 2)
    if d < p[3] + (encoche and p[4] and 6 or 0) and (not p[4] or v < 3.5) and (m.l.k ~= 'taxi' or encoche) and (not m.l.bus or o.mod == 7) then avanza(true) return end
  end
  if m.t <= 0 and (m.mia or m.t < -3) then acaba(false, 0, m.mia) end
end
-- a dónde hay que ir ahora: x, y, radio
function Mi.destino() local m = Mi.act; local p = m and m.puntos[m.paso]; if p then return p[1], p[2], p[3] end end
return Mi
