-- Dos consolas en la misma ciudad (consola.red). Cada coche en marcha y cada persona los calcula una sola consola, la que
-- los creó o el último jugador que los tocó, y la otra los dibuja suavizados. Por eso tu coche responde siempre al instante.
-- Lo rápido (posiciones) va 30 veces por segundo; subir, aparcar, claxon y entrar o salir, por el envío seguro.
local Q, M, G = require 'ciudad', require 'coches', require 'gente'
local floor, min, max, abs, sqrt = math.floor, math.min, math.max, math.abs, math.sqrt
local ok, red = pcall(require, 'consola.red')
if not ok then red = nil end                             -- consola antigua u ordenador: solo un jugador
local R = {dentro = false, sesion = nil, partida = 0, silencio = 0}
local H, espera, turno = {}, 0, 0
local LEJOS, TOPE = 150, 960                              -- metros a los que se le cuenta algo al otro; bytes por mensaje

function R.listo() return red ~= nil and red.listo() == true end
function R.manda() return red ~= nil and red.anfitrion() == true end
function R.nombre()
  local n = red and red.nombre()
  n = type(n) == 'string' and n ~= '' and n or 'la otra consola'
  local t, k = {}, 0                                     -- corta por letras enteras, no por bytes
  for c in n:gmatch('[%z\1-\127\194-\244][\128-\191]*') do k = k + 1; if k > 16 then break end; t[k] = c end
  return table.concat(t) .. (k > 16 and '…' or '')
end
function R.motivo() if not red then return nil end local si, m = red.listo(); return not si and m or nil end
function R.al(t, f) H[t] = f end
function R.envia(m) if R.listo() then m.n = R.partida; red.enviar(m) end end

-- Textos cortos de números -------------------------------------------------------------
local function e(v, k) return floor(v * k + .5) end
local function coche(c)
  local f = (c == M.yo and 1 or 0) + (c.ia and 2 or 0) + (c.freno > 0 and 4 or 0) + (c.gas > 0 and 8 or 0) + (c.quieto and 16 or 0) + (c.mano and 32 or 0) + (c.sirena and 64 or 0)
  return table.concat({c.id, c.o, c.mod, c.ropa, e(c.x, 50), e(c.y, 50), e(c.a, 1000), e(c.vx, 20), e(c.vy, 20), e(c.w, 50), e(c.dir, 20), f, e(min(20, c.desl), 4), e(c.danio, 20)}, ',')
end
local CLAVE = {}
for i, k in ipairs(G.CLAVES) do CLAVE[k] = i end
local function figura(p)
  local d, vx, vy = p.dice, p.vx2 or 0, p.vy2 or 0
  if p.est == 'vuela' then vx, vy = p.vx, p.vy elseif p.est == 'suelo' or p.est == 'levanta' then vx, vy = 0, 0 end
  return table.concat({e(p.x, 50), e(p.y, 50), e(p.z, 50), e(p.a, 100), e(vx, 20), e(vy, 20), e(p.cab, 20), e(p.brazos, 10), G.NEST[p.est], d and d.k and CLAVE[d.k] * 10 + d.i or 0}, ',')
end
local function persona(p) return p.id .. ',' .. p.o .. ',' .. p.ropa .. ',' .. figura(p) end
local function numeros(s, n)                             -- lo que llega de fuera se comprueba antes de usarlo
  local v, k = {}, 0
  for q in s:gmatch('[^,]+') do k = k + 1; local x = tonumber(q); if not x or x ~= x or abs(x) > 1e8 then return end v[k] = x end
  return k == n and v or nil
end

-- Envío -------------------------------------------------------------------------------
local cola, ic = {}, 1
local function llena()
  cola, ic = {}, 1
  local o = R.donde()
  for _, c in ipairs(M.lista) do
    if not c.rem and not c.quieto and c ~= M.yo and (not o or (c.x - o.x) ^ 2 + (c.y - o.y) ^ 2 < LEJOS ^ 2) then cola[#cola + 1] = 'c' .. coche(c) end
  end
  for _, p in ipairs(G.lista) do
    if not p.rem and not p.fijo and (not o or (p.x - o.x) ^ 2 + (p.y - o.y) ^ 2 < 70 ^ 2) then cola[#cola + 1] = 'p' .. persona(p) end
  end
end
function R.envio(dt)
  if not R.dentro then return end
  espera = espera - dt
  if espera > 0 or not R.listo() then return end
  espera = max(espera + 1 / 30, 0)
  if ic > #cola then llena() end
  local t, n = {}, 0
  if M.yo then t[1] = 'c' .. coche(M.yo); n = #t[1] end
  while ic <= #cola and n < TOPE do t[#t + 1] = cola[ic]; n = n + #cola[ic] + 1; ic = ic + 1 end
  red.enviarRapido{t = 'r', n = R.partida, h = R.manda() and e(Q.t, 1000) or nil, y = (M.yo and 1 or M.con and 2 or 0) .. ',' .. (M.yo and M.yo.id or M.con and M.con.id or 0) .. ',' .. figura(G.yo), s = table.concat(t, ';')}
end

-- Recepción ---------------------------------------------------------------------------
local function dentroDe(x, y) return x > -200 and x < Q.d.ancho + 400 and y > -200 and y < Q.d.alto + 200 end
local function llegaCoche(s, viaje)
  local v = numeros(s, 14)
  if not v or not M.MODELOS[v[3]] or not dentroDe(v[5] / 50, v[6] / 50) then return end
  local c = M.por[v[1]]
  if c and not c.rem then                                 -- lo tenía yo: manda quien lo tocó el último y, a la vez, la anfitriona
    if v[2] < c.o or v[2] == c.o and (R.manda() or c.quieto) then return end
  elseif c and v[2] < c.o then return end
  local x, y, a, f = v[5] / 50, v[6] / 50, v[7] / 1000, v[12]
  if not c then
    if #M.lista > 420 + #Q.d.aparcados then return end
    c = M.crea(v[3], x, y, a, v[1], v[4]); M.cerca[#M.cerca + 1] = c
  elseif c.quieto then M.cerca[#M.cerca + 1] = c; for i = 1, #M.cerca - 1 do if M.cerca[i] == c then M.cerca[#M.cerca] = nil break end end end
  if c.ropa ~= v[4] and v[4] >= 10 and v[4] < 180 then M.pinta(c, floor(v[4])) end      -- lo han repintado
  local mio = c == M.yo
  c.o, c.rem, c.quieto, c.golpe, c.calla = v[2], true, false, 0, 0
  c.vx, c.vy, c.w, c.dir = v[8] / 20, v[9] / 20, v[10] / 50, v[11] / 20
  c.hum = f % 2 == 1 or nil; c.ia = floor(f / 2) % 2 == 1 or nil
  c.freno, c.gas, c.mano = floor(f / 4) % 2, floor(f / 8) % 2, floor(f / 32) % 2 == 1; c.sirena = floor(f / 64) % 2 == 1 or nil; c.poli = nil
  c.desl, c.danio = v[13] / 4, min(1, v[14] / 20)
  x, y = x + c.vx * viaje, y + c.vy * viaje
  c.ex, c.ey, c.ea = c.x - x, c.y - y, (c.a - a + math.pi) % (2 * math.pi) - math.pi
  if c.ex ^ 2 + c.ey ^ 2 > 36 then c.ex, c.ey, c.ea = 0, 0, 0 end
  c.x, c.y, c.a = x + c.ex, y + c.ey, a + c.ea
  if mio then M.yo = nil; M.con = c end                   -- los dos a la vez al mismo coche: conduce la otra y yo voy de pasajero
end
local function ponFigura(p, v, k, viaje, nuevo)
  local x, y = v[k] / 50, v[k + 1] / 50
  if not dentroDe(x, y) then return end
  p.vx, p.vy, p.calla = v[k + 4] / 20, v[k + 5] / 20, 0
  x, y = x + p.vx * viaje, y + p.vy * viaje
  p.ex, p.ey = p.x - x, p.y - y
  p.ta, p.tz, p.tcab, p.tbrazos = v[k + 3] / 100, v[k + 2] / 50, v[k + 6] / 20, v[k + 7] / 10
  if nuevo or p.ex ^ 2 + p.ey ^ 2 > 25 then p.ex, p.ey, p.a, p.z, p.cab, p.brazos = 0, 0, p.ta, p.tz, p.tcab, p.tbrazos end
  p.x, p.y = x + p.ex, y + p.ey
  local est = G.EST[v[k + 8]] or 'anda'
  if est == 'vuela' and p.est ~= 'vuela' then M.avisos[#M.avisos + 1] = {t = 'atropello', c = p, v = 5, x = p.x, y = p.y} end
  p.est = est
  local d = v[k + 9]
  if d > 0 then local fr = G.FRASES[G.CLAVES[floor(d / 10)]]; fr = fr and fr[d % 10]; if fr then p.dice = {s = fr, t = .45} end end
end
local function llegaPersona(s, viaje)
  local v = numeros(s, 13)
  if not v or v[1] < 1 then return end
  local p = G.por[v[1]]
  if p and not p.rem and (v[2] < p.o or v[2] == p.o and R.manda()) or p and p.rem and v[2] < p.o then return end
  local nuevo = not p
  if nuevo then if #G.lista > 160 then return end p = G.crea(v[1], v[3]) end
  p.o, p.rem = v[2], true
  ponFigura(p, v, 4, viaje, nuevo)
end
local function llegaTodo(m)
  if not R.dentro or m.n ~= R.partida or type(m.s) ~= 'string' or #m.s > 4000 or type(m.y) ~= 'string' then return end
  R.silencio = 0
  local viaje = max(0, min(.12, (tonumber(red.ping() or 0) or 0) / 2000 + .016))
  if not R.manda() and type(m.h) == 'number' then          -- los semáforos van con el reloj de la anfitriona
    local d = m.h / 1000 + viaje - Q.t
    if d == d and abs(d) < 1e6 then Q.t = Q.t + (abs(d) > .4 and d or d * .05) end
  end
  for q in m.s:gmatch('[^;]+') do if q:sub(1, 1) == 'c' then llegaCoche(q:sub(2), viaje) elseif q:sub(1, 1) == 'p' then llegaPersona(q:sub(2), viaje) end end
  local v = numeros(m.y, 12)
  if not v then return end
  local p, nuevo = R.otro, false
  if not p then p = G.creaOtro(not R.manda()); R.otro = p; nuevo = true end
  nuevo = nuevo or p.modo ~= 0
  ponFigura(p, v, 3, viaje, nuevo)
  p.modo = v[1]; p.coche = v[1] > 0 and M.por[v[2]] or nil
  if p.modo == 0 and G.por[-1] == nil then G.pon(p) elseif p.modo ~= 0 and G.por[-1] then for k, q in ipairs(G.lista) do if q == p then G.quita(k) break end end end
end
-- dónde está el otro jugador: su coche o él mismo
function R.donde() local p = R.otro; if not p or not R.dentro then return nil end return p.modo ~= 0 and p.coche or p end

-- Una vez por cuadro ---------------------------------------------------------------------
local function adopta()                                    -- me quedo con todo lo que llevaba la otra consola
  for _, c in ipairs(M.lista) do if c.rem then c.ia = c.ia or nil; M.toma(c); if not c.ia then c.golpe = .5 end end end
  for _, p in ipairs(G.lista) do G.toma(p) end
end
local function echa()
  for k = #G.lista, 1, -1 do if G.lista[k].otro then G.quita(k) end end
  R.otro = nil
end
function R.sal(avisar)
  if not R.dentro then return end
  if avisar then R.envia{t = 'adios'} end
  R.dentro = false; echa(); adopta(); M.turno = nil
end
function R.empieza(n) R.partida, R.dentro, R.silencio, cola, ic = n, true, 0, {}, 1; R.otro = nil end
local cede = 0
function R.mueve(dt)
  if not red then return end
  if R.listo() then
    local s = red.sesion()
    if s ~= R.sesion then
      if R.sesion and H.corta then H.corta() end           -- hubo un corte tan breve que no se notó aquí
      R.sesion = s; if H.junta then H.junta() end
    end
  elseif R.sesion then R.sesion = nil; if H.corta then H.corta() end end
  if not R.sesion then return end
  for m in red.mensajes() do
    if type(m) == 'table' then
      if m.t == 'r' then llegaTodo(m) elseif type(m.t) == 'string' and H[m.t] and (m.n == R.partida and R.dentro or m.t == 'juntos') then H[m.t](m) end
    end
  end
  if not R.dentro then return end
  R.silencio = R.silencio + dt
  if R.silencio > 1.2 then adopta() return end              -- la otra está parada (una llamada, otra app): sigo yo con todo
  local yo, o = M.yo or M.con or G.yo, R.donde()
  for k = #M.lista, 1, -1 do
    local c = M.lista[k]
    if c.rem and c.calla > 1.6 then
      if c.ia then M.quita(k) elseif not c.hum then c.rem, c.quieto, c.vx, c.vy, c.w, c.vf, c.v, c.desl = nil, true, 0, 0, 0, 0, 0, 0 end
    end
  end
  for k = #G.lista, 1, -1 do local p = G.lista[k]; if p.rem and not p.otro and p.calla > 1.6 then G.quita(k) end end
  cede = cede - dt
  if o and cede <= 0 then                                   -- lo que se me queda lejos y él tiene cerca, se lo paso
    cede = .7
    local cs, ps = {}, {}
    local function mejorSuyo(q, d) return (q.x - yo.x) ^ 2 + (q.y - yo.y) ^ 2 > d * d and (q.x - o.x) ^ 2 + (q.y - o.y) ^ 2 < (d - 12) ^ 2 end
    for _, c in ipairs(M.lista) do if c.ia and not c.rem and #cs < 40 and mejorSuyo(c, 88) then cs[#cs + 1] = c.id end end
    for _, p in ipairs(G.lista) do if not p.rem and #ps < 60 and mejorSuyo(p, 66) then ps[#ps + 1] = p.id end end
    if #cs + #ps > 0 then R.envia{t = 'toma', c = cs, p = ps} end
  end
end
R.al('toma', function(m)
  if type(m.c) ~= 'table' or type(m.p) ~= 'table' then return end
  for _, i in ipairs(m.c) do local c = M.por[i]; if c and c.rem and c.ia then M.toma(c) end end
  for _, i in ipairs(m.p) do local p = G.por[i]; if p and p.rem then G.toma(p) end end
end)
-- un coche se ha quedado quieto: desde ahora no es de nadie y tiene que estar en el mismo sitio en las dos
M.alParar = function(c) if R.dentro then R.envia{t = 'quieto', c = coche(c)} end end
R.al('quieto', function(m)
  local v = type(m.c) == 'string' and numeros(m.c, 14)
  if not v then return end
  local c = M.por[v[1]]
  if c and (c == M.yo or v[2] < c.o or not c.rem and not c.quieto and v[2] <= c.o) then return end
  llegaCoche(m.c, 0); c = M.por[v[1]]
  if not c then return end
  c.x, c.y, c.a = v[5] / 50, v[6] / 50, v[7] / 1000
  c.rem, c.hum, c.ia, c.quieto, c.vx, c.vy, c.w, c.vf, c.v, c.desl, c.o = nil, nil, nil, true, 0, 0, 0, 0, 0, 0, v[2]
end)
-- para no hacer aparecer ni desaparecer nada delante de ninguno de los dos
function R.vista(f)
  local o = R.donde()
  if not o then return f end
  return function(x, y, r) return (x - o.x) ^ 2 + (y - o.y) ^ 2 < 3600 or f(x, y, r) end
end
return R
