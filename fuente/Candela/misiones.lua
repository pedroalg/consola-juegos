-- Encargos. Cada uno empieza al pararse junto a quien lo da; los puntos salen de una semilla, así las dos consolas ven lo mismo.
-- A dobles el encargo es de los dos: cualquiera puede llegar al punto y los dos cobran. El reloj lo lleva quien lo empezó.
local Q, M, G, R, P = require 'ciudad', require 'coches', require 'gente', require 'red', require 'policia'
local min, max, abs, sqrt, floor = math.min, math.max, math.abs, math.sqrt, math.floor
local X, Y, HR = Q.d.X, Q.d.Y, Q.d.media
local Mi = {dinero = 0, mejoras = {}, hechos = {}, mejor = nil, act = nil, fuera = true, cartel = function() end, suena = function() end, taller = function() end}

local function esquina(i, j, sx, sy) local x, y = Q.choca(X[i] + sx * (HR + 2.3), Y[j] + sy * (HR + 2.3), .6); return {x, y, 3.6, true} end
local function cruce(i, j) return {X[i], Y[j], 8, false} end
local function lejos(g, i, j, n)                         -- un cruce a n calles o más
  for _ = 1, 60 do local a, b = g:random(#X), g:random(#Y); if abs(a - i) + abs(b - j) >= n then return a, b end end
  return i > 3 and 1 or #X, j
end
local function largo(l, x, y) local s = 0; for _, p in ipairs(l) do s = s + abs(p[1] - x) + abs(p[2] - y); x, y = p[1], p[2] end return s end
-- {clave, nombre, quién lo da, cruce y esquina donde espera, hacia dónde mira}
Mi.LISTA = {
  {k = 'taxi', nombre = 'Taxi', tipo = 'traje', en = {4, 4, -1, -1}, pide = 'Llévame en coche',
    haz = function(g, m) local i, j = lejos(g, 4, 4, 3); local p = esquina(i, j, g:random(2) * 2 - 3, g:random(2) * 2 - 3); m.puntos = {p}; m.t = largo(m.puntos, m.x, m.y) / 8 + 16; m.premio = 40; m.que = 'Lleva al cliente' end},
  {k = 'reparto', nombre = 'Reparto', tipo = 'senor', en = {2, 3, 1, 1}, pide = 'Reparte la fruta',
    haz = function(g, m)
      local i, j = 2, 3; m.puntos = {}
      for n = 1, 3 do i, j = lejos(g, i, j, 2); m.puntos[n] = esquina(i, j, g:random(2) * 2 - 3, g:random(2) * 2 - 3) end
      m.t = largo(m.puntos, m.x, m.y) / 8 + 34; m.premio = 90; m.que = 'Entrega'
    end},
  {k = 'carrera', nombre = 'Contrarreloj', tipo = 'corredora', en = {4, 2, 1, 1}, pide = 'Da la vuelta a tiempo',
    haz = function(g, m)                                 -- un paseo por las calles sin volver atrás, y regreso
      local i, j, pd = 4, 2, 0; m.puntos = {}
      for n = 1, 7 do
        local op = {}
        for d = 1, 4 do if Q.calles[i][j][d] and d ~= (pd + 1) % 4 + 1 then op[#op + 1] = d end end
        local d = op[g:random(#op)]; i, j, pd = i + Q.DIR[d][1], j + Q.DIR[d][2], d
        m.puntos[n] = cruce(i, j)
      end
      m.puntos[8] = cruce(4, 2); m.t = largo(m.puntos, m.x, m.y) / 10.5 + 14; m.premio = 70; m.que = 'Control'; m.cuenta = true
    end},
  {k = 'fuga', nombre = 'Fuga', tipo = 'rizos', en = {5, 3, -1, 1}, pide = 'Despista a la policía',
    haz = function(g, m) m.puntos = {}; m.t = 150; m.premio = 120; m.que = 'Despista a la policía'; m.fuga = true end},
  {k = 'bus', nombre = 'Autobús', tipo = 'abuela', pos = {Q.d.bus[1] - 8, Q.d.bus[2] + 10}, bus = true, pide = 'Haz la línea con el autobús',
    haz = function(g, m)
      local i, j, pd = 5, 5, 0; m.puntos = {}
      for n = 1, 5 do
        for _ = 1, 2 do
          local op = {}
          for d = 1, 4 do if Q.calles[i][j][d] and d ~= (pd + 1) % 4 + 1 then op[#op + 1] = d end end
          local d = op[g:random(#op)]; i, j, pd = i + Q.DIR[d][1], j + Q.DIR[d][2], d
        end
        m.puntos[n] = esquina(i, j, g:random(2) * 2 - 3, g:random(2) * 2 - 3)
      end
      m.t = largo(m.puntos, m.x, m.y) / 6.5 + 70; m.premio = 160; m.que = 'Parada'
    end},
}
-- talleres: aquí se gasta el dinero
Mi.TALLERES = {esquina(3, 2, -1, 1), esquina(5, 4, 1, -1), esquina(2, 5, 1, -1), esquina(7, 4, 1, 1)}
Mi.PRECIOS = {{k = 'zapas', n = 'Zapatillas de correr', p = 150, ayuda = 'Corres más que los guardias, de sobra'}, {k = 'abogado', n = 'Un buen abogado', p = 250, ayuda = 'Las multas te salen a mitad de precio'}, {k = 'motor', n = 'Motor trucado', p = 400, ayuda = 'Cualquier coche que conduzcas corre y acelera más'}}
for n, l in ipairs(Mi.LISTA) do
  local p = l.pos and {Q.choca(l.pos[1], l.pos[2], .6)} or esquina(unpack(l.en)); l.x, l.y, l.n = p[1], p[2], n
  l.a = l.pos and -math.pi / 2 or math.atan2(Y[l.en[2]] - l.y, X[l.en[1]] - l.x)
end

-- Guardado ----------------------------------------------------------------------------
function Mi.lee()
  local s = love.filesystem.read('partida.txt') or ''
  Mi.dinero = max(0, min(999999, tonumber(s:match('dinero=(%d+)')) or 0))
  Mi.mejor = tonumber(s:match('mejor=(%d+)'))
  for _, l in ipairs(Mi.LISTA) do Mi.hechos[l.k] = tonumber(s:match(l.k .. '=(%d+)')) or 0 end
  for _, q in ipairs(Mi.PRECIOS) do Mi.mejoras[q.k] = s:match(q.k .. '=1') ~= nil end
  Mi.aplica()
end
function Mi.aplica() M.truco, G.zapas = Mi.mejoras.motor, Mi.mejoras.zapas end
function Mi.guarda()
  local t = {'dinero=' .. floor(Mi.dinero)}
  if Mi.mejor then t[#t + 1] = 'mejor=' .. floor(Mi.mejor) end
  for _, l in ipairs(Mi.LISTA) do t[#t + 1] = l.k .. '=' .. (Mi.hechos[l.k] or 0) end
  for _, q in ipairs(Mi.PRECIOS) do if Mi.mejoras[q.k] then t[#t + 1] = q.k .. '=1' end end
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
