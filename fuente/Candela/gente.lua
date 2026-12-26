-- La gente: quien pasea, a quien asustas o tiras, y tú cuando vas a pie. También las cosas sueltas (cajas, cubos, mesas).
local Q, M = require 'ciudad', require 'coches'
local min, max, abs, sqrt, sin, cos, atan2, floor, pi, exp = math.min, math.max, math.abs, math.sqrt, math.sin, math.cos, math.atan2, math.floor, math.pi, math.exp
local rnd = love.math.random
local G = {por = {}, lista = {}, cuantos = 34, cosas = {}, cerca = {}}
local function avisa(t, c, v, x, y) local a = M.avisos; a[#a + 1] = {t = t, c = c, v = v or 0, x = x or c.x, y = y or c.y} end
local function elige(l) return l[rnd(#l)] end

local TIPOS = {'chico', 'mujer', 'vestido', 'senor', 'traje', 'abuela', 'rizos', 'camarero', 'turista', 'corredora', 'guardia'}
G.TODOS = {'heroe', unpack(TIPOS)}
local ROPA = {{.85, .20, .18}, {.95, .93, .88}, {.18, .42, .70}, {.95, .72, .20}, {.22, .55, .42}, {.60, .25, .50}, {.92, .50, .22}, {.30, .32, .38}, {.55, .75, .85}, {.90, .55, .62}}
local PANT = {{.18, .24, .40}, {.25, .25, .28}, {.55, .45, .32}, {.36, .30, .26}, {.80, .76, .66}}
local PIEL = {{.96, .78, .64}, {.88, .66, .50}, {.70, .48, .34}, {.46, .30, .21}, {.98, .82, .70}}
local PELO = {{.12, .09, .08}, {.32, .20, .12}, {.54, .37, .20}, {.80, .66, .42}, {.50, .18, .10}}
G.FRASES = {
  susto = {'¡Ay, ay, ay!', '¡Cuidado!', '¡Que me matas!', '¡Socorro!', '¡Madre mía!', '¡Loco!'},
  caida = {'¡Mi cadera!', '¡Vaya porrazo!', '¡He tomado tu matrícula!', '¡Conductor de domingo!', '¡Bruto!'},
  roba = {'¡Eh, mi coche!', '¡Que aún lo estoy pagando!', '¡Devuélvemelo!', '¡Al menos llénale el depósito!'},
  roce = {'¡Un poco de espacio!', '¿Tienes prisa?', '¡Perdona, eh!', 'Buenos días...'},
  golpe = {'¡Mi parachoques!', '¡El seguro, el seguro!', '¿Pero tú qué miras?', '¡Recién pintado!'},
  gracias = {'¡Gracias!', '¡Qué rápido!', 'Quédese con el cambio', '¡Justo a tiempo!'},
  alto = {'¡Alto ahí!', '¡Queda detenido!', '¡Policía!', '¡No corras!'},
  atraco = {'¡Mi cartera!', '¡Al ladrón!', '¡Policía, policía!', '¡Sinvergüenza!', '¡Tome, tome!'},
  manos = {'¡No dispare!', '¡Llévese lo que quiera!', '¡Tranquilo, tranquilo!', '¡La caja está abierta!'},
}

local EST = {'anda', 'salta', 'huye', 'protesta', 'vuela', 'suelo', 'levanta', 'pie', 'persigue'}
G.EST, G.NEST, G.CLAVES = EST, {}, {'susto', 'caida', 'roba', 'roce', 'golpe', 'gracias', 'alto', 'atraco', 'manos'}
for i, e in ipairs(EST) do G.NEST[e] = i end
local idp, salto = 0, 1
-- num y ropa llegan de la otra consola; si no, al azar
local function persona(tipo, num, ropa)
  if not num then idp = idp + salto; num = idp end
  if not ropa then ropa = min(11, rnd(44) <= 1 and 11 or rnd(10)) * 10000 + rnd(10) * 1000 - 1000 + rnd(5) * 100 + rnd(5) * 10 + rnd(5) end
  tipo = tipo or TIPOS[floor(ropa / 10000)] or 'chico'
  local function de(l, k) return l[floor(ropa / k) % 10] or l[1] end
  return {id = num, o = 0, ropa = ropa, tipo = tipo, x = 0, y = 0, z = 0, a = 0, vx = 0, vy = 0, vz = 0, fase = rnd() * 6, amp = 0, corre = 0, brazos = 0, cab = 0, giro = 0, e = .94 + rnd() * .12, est = 'anda', t = 0,
    c1 = ROPA[floor(ropa / 1000) % 10 + 1], c2 = de(PANT, 100), c3 = de(PIEL, 10), c4 = tipo == 'rizos' and PELO[ropa % 2 + 1] or de(PELO, 1), paso = 1.15 + rnd() * .5}
end

-- Por dónde se anda: por la acera de un tramo de calle, de punta a punta (por el medio si la calle es peatonal);
-- al llegar al cruce se sigue por otra calle o se cruza a la acera de enfrente
local function orilla(t, s, lado, sep)
  local x, y, dx, dy = Q.punto(t, s)
  local d = t.clase == 0 and sep * 1.3 - 1 or t.media + sep
  x, y = Q.choca(x - dy * d * lado, y + dx * d * lado, .45)
  return {x, y}
end
local function camino(p, t, sen, lado)
  local rec = min(t.L * .3, t.clase == 0 and 1 or t.media + 1.5)
  local ss = {rec}
  for i = 2, #t.p - 1 do if t.ac[i] > rec + 1 and t.ac[i] < t.L - rec - 1 then ss[#ss + 1] = t.ac[i] end end
  ss[#ss + 1] = t.L - rec
  local cam = {}
  for i = 1, #ss do cam[i] = orilla(t, ss[sen > 0 and i or #ss + 1 - i], lado, p.sep) end
  return cam
end
local function toma(p, t, sen, lado, cam)
  p.tr, p.sen, p.lado, p.cam = t, sen, lado, cam
  local q = table.remove(cam, 1)
  p.mx, p.my = q[1], q[2]
end
local function siguiente(p)
  if p.cam and #p.cam > 0 then local q = table.remove(p.cam, 1); p.mx, p.my, p.cruza = q[1], q[2], nil; return end
  local t = p.tr
  local op = {}
  for _, s in ipairs(Q.anda[Q.fin(t, p.sen)]) do if s.t ~= t then op[#op + 1] = s end end
  if #op == 0 or rnd() < .16 then                          -- cruza y vuelve por la acera de enfrente
    toma(p, t, -p.sen, -p.lado, camino(p, t, -p.sen, -p.lado)); p.cruza = t.clase > 0
    return
  end
  local s = op[rnd(#op)]
  local a, b = camino(p, s.t, s.s, 1), camino(p, s.t, s.s, -1)
  local da, db = (a[1][1] - p.x) ^ 2 + (a[1][2] - p.y) ^ 2, (b[1][1] - p.x) ^ 2 + (b[1][2] - p.y) ^ 2
  local lado = (da < db) == (rnd() < .85) and 1 or -1
  toma(p, s.t, s.s, lado, lado > 0 and a or b)
  p.cruza = min(da, db) > 30 or (lado > 0 and da or db) > 30
end
local function coloca(p, t)
  p.sep = .8 + rnd() * 1.3
  local sen, lado = rnd(2) * 2 - 3, rnd(2) * 2 - 3
  local cam = camino(p, t, sen, lado)
  p.x, p.y = cam[1][1], cam[1][2]
  toma(p, t, sen, lado, cam); if #cam > 0 then siguiente(p) end
  p.cruza = nil
  local f = rnd()
  p.x, p.y = p.x + (p.mx - p.x) * f, p.y + (p.my - p.y) * f
  p.est, p.t, p.cab, p.giro, p.vz, p.brazos, p.dice = 'anda', 0, 0, 0, 0, 0, nil
  p.a = atan2(p.my - p.y, p.mx - p.x); p.z = Q.altura(p.x, p.y)
end
-- para quien baja de un coche o ha salido corriendo: vuelve a la esquina más cercana
local function reengancha(p)
  p.sep = p.sep or 1.5
  local t, _, _, lado = Q.tramoDe(p.x, p.y)
  if not t then p.mx, p.my, p.cam, p.est = p.x, p.y, nil, 'anda'; return end
  local sen = rnd(2) * 2 - 3
  local cam = camino(p, t, sen, lado)
  local bk, bd = 1, 1e9
  for k, q in ipairs(cam) do local d = (q[1] - p.x) ^ 2 + (q[2] - p.y) ^ 2; if d < bd then bk, bd = k, d end end
  for _ = 1, min(bk, #cam - 1) - 1 do table.remove(cam, 1) end
  toma(p, t, sen, lado, cam); p.cruza, p.est = nil, 'anda'
end
G.reengancha = reengancha
function G.dice(p, k, t) if not p.dice or p.dice.t < .2 then local i = rnd(#G.FRASES[k]); p.dice = {s = G.FRASES[k][i], t = t or 2.2, k = k, i = i} end end

-- los dos protagonistas: el de la consola que manda y el de la otra
function G.viste(p, uno)
  if uno then p.c1, p.c2, p.c3, p.c4 = {.10, .52, .56}, {.20, .22, .32}, {.88, .66, .50}, {.16, .11, .09}
  else p.c1, p.c2, p.c3, p.c4 = {.96, .66, .14}, {.18, .30, .52}, {.66, .44, .31}, {.10, .08, .08} end
end
function G.pon(p) G.lista[#G.lista + 1] = p; G.por[p.id] = p; return p end
function G.quita(k) G.por[table.remove(G.lista, k).id] = nil end
function G.crea(num, ropa) return G.pon(persona(nil, num, ropa)) end
function G.creaOtro(uno) local p = persona('heroe', -1); p.otro, p.rem, p.e, p.est = true, true, 1.04, 'pie'; G.viste(p, uno); return p end
-- a partir de ahora esta persona la calculo yo
function G.toma(p)
  if not p.rem or p.otro then return end
  p.o, p.rem, p.t = p.o + 1, nil, 0
  if p.est == 'anda' or p.est == 'persigue' then G.reengancha(p) end
end
-- alguien quieto en su sitio (quien da un encargo); solo existe en esta consola
function G.fija(num, tipo, x, y, a) local p = persona(tipo, num); p.fijo, p.x, p.y, p.a, p.est, p.z = true, x, y, a, 'pie', Q.altura(x, y); return G.pon(p) end
function G.guardia(x, y, a) local p = persona(nil, nil, 110000 + rnd(10) * 1000 - 1000 + rnd(5) * 100 + rnd(5) * 10 + rnd(5)); p.x, p.y, p.a, p.z, p.sep = x, y, a, Q.altura(x, y), 2; p.est, p.t = 'persigue', 0; return G.pon(p) end
function G.nueva(px, py)
  G.lista, G.por, G.otro = {}, {}, nil
  idp, salto = M.turno or 0, M.turno and 2 or 1
  G.cosas = {}
  local vari = {maceta = 4, fruta = 3}
  for i, c in ipairs(Q.d.cosas) do local v = vari[c[1]] and i % vari[c[1]] or 0; G.cosas[i] = {t = c[1], m = c[1] .. (v > 0 and v + 1 or ''), x = c[2], y = c[3], a = c[4], z = Q.altura(c[2], c[3]), ox = c[2], oy = c[3], oa = c[4], cab = 0, ala = 0, r = c[1] == 'mesa' and .85 or c[1] == 'fruta' and .5 or c[1] == 'velador' and .4 or c[1] == 'silla' and .27 or .32} end
  local yo = persona('heroe', 0)
  yo.jugador, yo.x, yo.y, yo.e = true, px, py, 1.04
  G.viste(yo, not M.turno or M.turno % 2 == 0)
  yo.z = Q.altura(px, py); G.yo = yo
  G.refresca(px, py)
end
function G.refresca(px, py)
  local n, L = 0, G.cerca
  for _, c in ipairs(G.cosas) do
    local d = (c.x - px) ^ 2 + (c.y - py) ^ 2
    if d < 4200 then n = n + 1; L[n] = c elseif c.rota and d > 9000 then c.x, c.y, c.a, c.cab, c.ala, c.rota, c.mueve = c.ox, c.oy, c.oa, 0, 0, false, false; c.z = Q.altura(c.x, c.y) end
  end
  for k = n + 1, #L do L[k] = nil end
end
function G.repuebla(px, py, vista, ya)
  local radio = 62
  for k = #G.lista, 1, -1 do
    local p = G.lista[k]
    local d = (p.x - px) ^ 2 + (p.y - py) ^ 2
    if p.rem or p.fijo or p.est == 'persigue' then
    elseif d > (radio + 12) ^ 2 and not vista(p.x, p.y, 2) or #G.lista > G.cuantos and not vista(p.x, p.y, 2) then G.quita(k) end
  end
  for _ = 1, ya and 200 or 5 do
    if #G.lista >= G.cuantos then break end
    local l = Q.cercanos(px, py)
    local t = l[rnd(max(1, #l))]
    if t and t.L > 8 then
      local p = persona()
      coloca(p, t)
      if (p.x - px) ^ 2 + (p.y - py) ^ 2 < radio ^ 2 and (ya or not vista(p.x, p.y, 2)) then G.pon(p) end
    end
  end
end

local function tira(p, vx, vy)
  p.est, p.t = 'vuela', 0
  local v = sqrt(vx * vx + vy * vy)
  local k = min(1, 9 / max(1, v))
  p.vx, p.vy, p.vz = vx * k * .85, vy * k * .85, 2.4 + min(3.2, v * .22)
  p.a = atan2(-vy, -vx); p.brazos = 1; p.z = p.z + .1
  avisa('atropello', p, v)
  G.dice(p, 'caida', 3.4); p.dice.t0 = 1.2
end
G.tira = tira
-- en el aire, en el suelo y levantándose; vale para todos
local function caido(p, dt)
  p.t = p.t + dt
  local suelo = Q.altura(p.x, p.y)
  if p.est == 'vuela' then
    p.vz = p.vz - 13 * dt
    p.z = p.z + p.vz * dt
    p.cab = p.cab + (pi / 2 - p.cab) * (1 - exp(-7 * dt))
    if p.z <= suelo then
      p.z = suelo
      if p.vz < -2.5 then p.vz = -p.vz * .3 else p.vz = 0 end
      local f = exp(-5 * dt); p.vx, p.vy = p.vx * f, p.vy * f
      if p.t > .8 and p.vx * p.vx + p.vy * p.vy < .3 then p.est, p.t = 'suelo', 0; p.brazos = .3 end
    end
    local nx, ny = Q.choca(p.x + p.vx * dt, p.y + p.vy * dt, .4)
    p.x, p.y = nx, ny
  elseif p.est == 'suelo' then
    p.amp = 0
    if p.t > (p.jugador and .7 or 1.5) then p.est, p.t = 'levanta', 0 end
  else
    p.cab = max(0, p.cab - dt * 3.4); p.brazos = max(0, p.brazos - dt)
    if p.cab <= 0 then p.brazos = 0; p.est = p.jugador and 'pie' or 'huye'; p.t = 0 end
  end
end
local function mueve(p, vx, vy, dt, tope)
  p.vx2, p.vy2 = vx, vy
  local v = sqrt(vx * vx + vy * vy)
  if v > .05 then
    local d = (atan2(vy, vx) - p.a + pi) % (2 * pi) - pi
    p.a = p.a + d * (1 - exp(-12 * dt))
  end
  p.x, p.y = p.x + vx * dt, p.y + vy * dt
  local meta = min(1, v / 3.2)
  p.amp = p.amp + ((v > .05 and .30 + meta * .55 or 0) - p.amp) * (1 - exp(-10 * dt))
  p.corre = p.corre + (min(1, max(0, (v - 3.2) / 2.6)) - p.corre) * (1 - exp(-8 * dt))
  p.fase = p.fase + dt * (v > .05 and 3.0 + v * 1.55 or 0)
  p.z = p.z + (Q.altura(p.x, p.y) - p.z) * (1 - exp(-16 * dt))
end
G.mueve = mueve

local function paseante(p, dt)
  if p.est == 'anda' then
    local dx, dy = p.mx - p.x, p.my - p.y
    local d = sqrt(dx * dx + dy * dy)
    if d < .3 then if p.tr then siguiente(p) else mueve(p, 0, 0, dt) end return end
    local v = p.paso * (p.cruza and 1.35 or 1)
    mueve(p, dx / d * v, dy / d * v, dt)
  elseif p.est == 'salta' then                          -- se aparta de un salto
    p.t = p.t + dt
    p.brazos = min(1, p.brazos + dt * 8)
    mueve(p, p.vx, p.vy, dt); p.amp = .8
    local x, y = Q.choca(p.x, p.y, .35); p.x, p.y = x, y
    p.z = Q.altura(p.x, p.y) + sin(min(1, p.t / .42) * pi) * .55
    if p.t > .42 then p.est, p.t = 'huye', 0 end
  elseif p.est == 'huye' then
    p.t = p.t + dt
    p.brazos = p.t < 1.6 and .8 or max(0, p.brazos - dt * 3)
    local v = 4.6
    local x, y = p.x, p.y
    mueve(p, cos(p.ha or p.a) * v, sin(p.ha or p.a) * v, dt)
    local qx, qy, nx = Q.choca(p.x, p.y, .35)
    if nx then p.x, p.y = qx, qy; if abs(qx - x) + abs(qy - y) < v * dt * .6 then p.ha = (p.ha or p.a) + 1.4 end end
    if p.t > 2.4 then p.brazos, p.ha = 0, nil; reengancha(p) end
  elseif p.est == 'persigue' then                       -- guardia que corre detrás de quien busca la policía (G.presa)
    local o = G.presa
    p.t = p.t + dt
    if not o or p.t > 30 then p.brazos = 0; reengancha(p) return end
    local dx, dy = o.x - p.x, o.y - p.y
    local d = sqrt(dx * dx + dy * dy)
    local v = d > .7 and 5.6 or 0
    mueve(p, dx / max(d, .01) * v, dy / max(d, .01) * v, dt)
    local qx, qy, nx = Q.choca(p.x, p.y, .35)
    if nx then p.x, p.y = qx, qy end
    p.brazos = .45
    if d < 12 and rnd() < dt * .5 then G.dice(p, 'alto', 1.6) end
  elseif p.est == 'protesta' then
    p.t = p.t + dt
    local o = G.objetivo
    if o then p.a = p.a + ((atan2(o.y - p.y, o.x - p.x) - p.a + pi) % (2 * pi) - pi) * min(1, dt * 8) end
    mueve(p, 0, 0, dt)
    p.brazos = .75 + .25 * sin(p.t * 14)
    if p.t > 3 then p.brazos = 0; reengancha(p) end
  else caido(p, dt) end
end

-- El conductor se baja cuando le quitas el coche
function G.baja(c)
  local p = persona()
  local l = c.m.r + .55
  p.x, p.y = Q.choca(c.x + sin(c.a) * l, c.y - cos(c.a) * l, .35)
  p.z = Q.altura(p.x, p.y); p.a = c.a; p.sep = 2; p.est, p.t = 'protesta', 0
  G.pon(p)
  G.dice(p, 'roba', 3)
end

-- para el tráfico: ¿hay alguien en la calzada delante del coche?
M.hayGente = function(c, ca, sa, alc)
  local quien, d
  local function mira(p)
    local dx, dy = p.x - c.x, p.y - c.y
    if dx * dx + dy * dy > (alc + 5) ^ 2 then return end
    local lon = dx * ca + dy * sa
    local h = lon - c.m.larg
    if lon > 0 and h < alc and abs(-dx * sa + dy * ca - c.dir * lon * lon * .045) < c.m.r + .55 and Q.calzada(p.x, p.y) and (not d or h < d) then quien, d = p, max(0, h) end
  end
  for _, p in ipairs(G.lista) do mira(p) end
  if G.apie then mira(G.yo) end
  return quien, d
end

-- coches contra personas y cosas
local function atropella(p, dt)
  if p.est == 'vuela' or p.est == 'suelo' or p.est == 'levanta' then return end
  for _, c in ipairs(M.cerca) do
    local dx, dy = p.x - c.x, p.y - c.y
    local d2 = dx * dx + dy * dy
    local v = sqrt(c.vx * c.vx + c.vy * c.vy)
    if d2 < (c.m.l + 1.7) ^ 2 then
      local d, lon, lat, l = M.distancia(c, p.x, p.y)
      local r = c.m.r + .28
      if d < r then
        local ca, sa = cos(c.a), sin(c.a)
        local nx, ny = (lon - l) / max(d, .01), lat / max(d, .01)
        local wx, wy = nx * ca - ny * sa, nx * sa + ny * ca
        local vn = c.vx * wx + c.vy * wy
        if p.rem then if c ~= M.yo or p.otro or vn <= 3 then return end G.toma(p)
        elseif c.hum and not p.jugador then return end             -- quien conduce decide a quién tira
        p.x, p.y = p.x + wx * (r - d), p.y + wy * (r - d)
        if vn > 3 then tira(p, c.vx, c.vy); if c == M.yo then c.vx, c.vy = c.vx * .93, c.vy * .93; if G.alAtropellar and not p.jugador then G.alAtropellar(p) end end return end
      end
    end
    -- se aparta si le viene encima
    if not p.jugador and not p.rem and v > 5 and d2 < 150 and p.est ~= 'salta' and (c == M.yo or c.hum or c.golpe > 0) then
      local ux, uy = c.vx / v, c.vy / v
      local lon, lat = dx * ux + dy * uy, -dx * uy + dy * ux
      if lon > 0 and lon < v * .75 + 1.5 and abs(lat) < c.m.r + .8 then
        local s = lat >= 0 and 1 or -1
        p.est, p.t = 'salta', 0
        p.vx, p.vy = -uy * s * 5.2, ux * s * 5.2
        p.ha = atan2(p.vy, p.vx)
        if rnd() < .7 then G.dice(p, 'susto', 1.8); avisa('susto', p) end
      end
    end
  end
end
local function cosa(o, dt)
  if o.mueve then
    o.vz = o.vz - 14 * dt
    o.x, o.y, o.z = o.x + o.vx * dt, o.y + o.vy * dt, o.z + o.vz * dt
    local x, y, nx, ny = Q.choca(o.x, o.y, .3)
    if nx then local vn = o.vx * nx + o.vy * ny; o.x, o.y = x, y; if vn < 0 then o.vx, o.vy = o.vx - nx * vn * 1.5, o.vy - ny * vn * 1.5 end end
    local s = Q.altura(o.x, o.y)
    o.cab, o.ala, o.a = o.cab + o.w1 * dt, o.ala + o.w2 * dt, o.a + o.w3 * dt
    if o.z <= s then
      o.z = s
      o.vz = o.vz < -1.5 and -o.vz * .35 or 0
      local f = exp(-3.6 * dt); o.vx, o.vy, o.w1, o.w2, o.w3 = o.vx * f, o.vy * f, o.w1 * f, o.w2 * f, o.w3 * f
      if o.vx * o.vx + o.vy * o.vy < .06 and o.vz == 0 then
        o.mueve = false
        o.cab = floor(o.cab / (pi / 2) + .5) * pi / 2; o.ala = floor(o.ala / (pi / 2) + .5) * pi / 2
      end
    end
  end
  for _, c in ipairs(M.cerca) do
    local dx, dy = o.x - c.x, o.y - c.y
    if not c.quieto and dx * dx + dy * dy < (c.m.l + 2.2) ^ 2 and o.z < 1.2 then
      local d = M.distancia(c, o.x, o.y)
      if d < c.m.r + o.r then
        local v = sqrt(c.vx * c.vx + c.vy * c.vy)
        if v > 1 and not (o.mueve and (o.vx * c.vx + o.vy * c.vy) > v * v * .8) then
          local l = sqrt(dx * dx + dy * dy) + .01
          o.vx, o.vy, o.vz = c.vx * 1.05 + dx / l * 1.6 + (rnd() - .5) * 2, c.vy * 1.05 + dy / l * 1.6 + (rnd() - .5) * 2, 1.4 + min(4.5, v * .28) * (.6 + rnd() * .6)
          o.w1, o.w2, o.w3 = (rnd() - .5) * 14, (rnd() - .5) * 14, (rnd() - .5) * 9
          if not o.rota or v > 6 then avisa('trasto', o, v) end
          o.mueve, o.rota = true, true
          if not c.rem then c.vx, c.vy = c.vx * .985, c.vy * .985 end
        end
      end
    end
  end
end

-- Tú a pie: (mx, my) = dirección ya girada según la cámara, de 0 a 1
local function jugador(p, dt, mx, my, corre)
  if p.est ~= 'pie' and p.est ~= 'anda' then caido(p, dt) return end
  p.est = 'pie'
  local l = sqrt(mx * mx + my * my)
  -- palanca a medias: paseo; a fondo: trote; con Correr: carrera. Arranca y frena con algo de peso y gira sin patinar.
  local f = min(1, l)
  local v = corre and (G.zapas and 8.0 or 6.9) or (f < .55 and 2.2 or 2.2 + (f - .55) / .45 * 2.6)
  local tx, ty = 0, 0
  if l > .12 then tx, ty = mx / l * v, my / l * v end
  local va = sqrt(p.vx * p.vx + p.vy * p.vy)
  local k = 1 - exp(-((l > .12 and va < v) and 7 or 11) * dt)
  if l > .12 and va > 1 and (p.vx * tx + p.vy * ty) < 0 then k = 1 - exp(-16 * dt) end      -- media vuelta: clava y sale
  p.vx, p.vy = p.vx + (tx - p.vx) * k, p.vy + (ty - p.vy) * k
  mueve(p, p.vx, p.vy, dt)
  p.x, p.y = Q.choca(p.x, p.y, .36)
  for _, o in ipairs(G.cerca) do                         -- aparta las cosas pequeñas y rodea las mesas
    local dx, dy = p.x - o.x, p.y - o.y
    local r = o.r + .3
    local d2 = dx * dx + dy * dy
    if d2 < r * r and d2 > 1e-4 and o.z < 1 then
      local d = sqrt(d2)
      if o.t == 'silla' then                               -- las sillas de terraza no te paran: las apartas al pasar
        if not o.mueve then
          local v = max(1.6, sqrt(p.vx * p.vx + p.vy * p.vy))
          o.vx, o.vy, o.vz = -dx / d * v * .9 + p.vx * .5, -dy / d * v * .9 + p.vy * .5, v > 4 and 1.6 or 0
          o.w1, o.w2, o.w3 = v > 4 and (rnd() - .5) * 7 or 0, v > 4 and (rnd() - .5) * 7 or 0, (rnd() - .5) * 4
          o.mueve, o.rota = true, true
          if v > 4 then avisa('trasto', o, v * .5) end
        end
      else p.x, p.y = p.x + dx / d * (r - d), p.y + dy / d * (r - d) end
    end
  end
  for _, q in ipairs(G.lista) do
    local dx, dy = q.x - p.x, q.y - p.y
    local d2 = dx * dx + dy * dy
    if d2 < .42 and d2 > 1e-4 and not q.rem and (q.est == 'anda' or q.est == 'protesta') then
      local d = sqrt(d2)
      q.x, q.y = q.x + dx / d * (.65 - d), q.y + dy / d * (.65 - d)
      if p.vx * dx + p.vy * dy > 0 and rnd() < .05 then G.dice(q, 'roce', 1.6) end
    end
  end
end

-- persona que calcula la otra consola
local function remoto(p, dt)
  local k = 1 - exp(-9 * dt)
  local x, y, z, v = p.x - p.ex * k, p.y - p.ey * k, p.z, sqrt(p.vx * p.vx + p.vy * p.vy)
  p.x, p.y = x, y
  mueve(p, p.vx, p.vy, dt)
  p.a = p.a + ((p.ta - p.a + pi) % (2 * pi) - pi) * k; p.z = z + (p.tz - z) * (1 - exp(-16 * dt))
  p.ex, p.ey = p.ex * (1 - k), p.ey * (1 - k)
  p.cab, p.brazos = p.cab + (p.tcab - p.cab) * k, p.brazos + (p.tbrazos - p.brazos) * k
  if v < .05 or p.cab > .3 then p.amp = p.amp * (1 - k) end
  p.calla = p.calla + dt
  if p.calla > .5 then p.vx, p.vy = 0, 0 end
end
function G.paso(dt, mx, my, corre)
  G.apie = not M.yo and not M.con
  G.objetivo = M.yo or G.yo
  for _, p in ipairs(G.lista) do
    if p.fijo then mueve(p, 0, 0, dt); p.brazos = p.manos and 1 or p.saluda and .5 + .5 * sin(p.fase2 or 0) or 0; p.fase2 = (p.fase2 or 0) + dt * 9
    elseif p.rem then remoto(p, dt); atropella(p, dt) else paseante(p, dt); atropella(p, dt) end
    if p.dice then p.dice.t = p.dice.t - dt; if p.dice.t <= 0 then p.dice = nil end end
  end
  if G.apie then jugador(G.yo, dt, mx, my, corre); atropella(G.yo, dt) end
  if G.yo.dice then G.yo.dice = nil end
  for _, o in ipairs(G.cerca) do cosa(o, dt) end
end
return G
