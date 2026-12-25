-- Coches: física del que conduces, tráfico, aparcados y choques. No dibuja ni suena: deja avisos en M.avisos.
local Q = require 'ciudad'
local min, max, abs, sqrt, sin, cos, atan2, floor, pi, exp = math.min, math.max, math.abs, math.sqrt, math.sin, math.cos, math.atan2, math.floor, math.pi, math.exp
local rnd = love.math.random
-- En red cada coche en marcha lo calcula una sola consola: c.rem = lo lleva la otra; c.o = veces que ha cambiado de dueña (manda el mayor); c.hum = lo conduce el otro jugador
local M = {lista = {}, cerca = {}, avisos = {}, trafico = 20, por = {}}

-- l: separación de los círculos de choque al centro; r: su radio; m: masa
M.MODELOS = {
  {id = 'utilitario', nombre = 'Pulga', vmax = 21, acel = 9.5, giro = 2.9, agarre = 21, l = .85, r = .98, m = .9, xe = 1.18, ye = .75, larg = 1.8},
  {id = 'berlina', nombre = 'Marqués', vmax = 25, acel = 10.5, giro = 2.55, agarre = 21, l = 1.2, r = 1.04, m = 1.1, xe = 1.38, ye = .81, larg = 2.2},
  {id = 'taxi', nombre = 'Taxi', vmax = 25, acel = 11, giro = 2.65, agarre = 21, l = 1.2, r = 1.04, m = 1.1, xe = 1.38, ye = .81, larg = 2.2},
  {id = 'deportivo', nombre = 'Centella', vmax = 34, acel = 16, giro = 2.75, agarre = 26, l = 1.1, r = 1.04, m = 1, xe = 1.32, ye = .855, larg = 2.15},
  {id = 'furgon', nombre = 'Bulto', vmax = 20, acel = 7.5, giro = 2.2, agarre = 17, l = 1.4, r = 1.1, m = 1.6, xe = 1.55, ye = .87, larg = 2.45},
  {id = 'camioneta', nombre = 'Terca', vmax = 23, acel = 10, giro = 2.4, agarre = 18, l = 1.3, r = 1.08, m = 1.4, xe = 1.42, ye = .85, larg = 2.35},
  {id = 'autobus', nombre = 'Autobús', vmax = 18, acel = 5.5, giro = 1.5, agarre = 16, l = 2.75, r = 1.32, m = 4, xe = 2.6, ye = 1.08, larg = 4},
  {id = 'patrulla', nombre = 'Patrulla', vmax = 28, acel = 13, giro = 2.7, agarre = 24, l = 1.2, r = 1.04, m = 1.2, xe = 1.38, ye = .81, larg = 2.2},
}
local PINTURA = {{.86, .16, .12}, {.95, .95, .93}, {.12, .13, .15}, {.62, .65, .69}, {.10, .30, .62}, {.16, .52, .56}, {.93, .70, .16}, {.30, .48, .26}, {.55, .12, .22}, {.90, .48, .18}, {.55, .74, .82}, {.80, .72, .58}}
local REPARTO = {1, 1, 1, 1, 2, 2, 2, 3, 3, 4, 5, 5, 6}
local function avisa(t, c, v, x, y) local a = M.avisos; a[#a + 1] = {t = t, c = c, v = v or 0, x = x or c.x, y = y or c.y} end

local C2 = {{.95, .95, .93}, {.90, .16, .12}, {.90, .45, .10}, {.10, .45, .70}, {.20, .55, .30}, {.85, .18, .14}}
PINTURA[13], PINTURA[14], PINTURA[15], PINTURA[16], PINTURA[17] = {.97, .96, .94}, {.035, .06, .17}, {.90, .22, .14}, {.16, .46, .80}, {.03, .30, .64}   -- taxi de Madrid, Policía Nacional (azul marino), los dos coches de la salida y autobús de la EMT
local id, idt, salto = 0, 1000, 1
local function nuevo(mod, x, y, a, num, ropa)
  if not num then id = id + 1; num = id end
  local m = M.MODELOS[mod]
  local p1, p2 = rnd(12), 1
  if ropa then p1, p2 = floor(ropa / 10), ropa % 10
  elseif mod == 3 then p1, p2 = 13, 2 elseif mod == 5 then p2 = 2 + rnd(3) elseif mod == 7 then p1, p2 = 17, 1 elseif mod == 8 then p1, p2 = 14, 1 end
  local c1, c2 = PINTURA[p1] or PINTURA[1], C2[p2] or C2[1]
  local c = {id = num, o = 0, ropa = p1 * 10 + p2, mod = mod, m = m, x = x, y = y, z = Q.altura(x, y), a = a, vx = 0, vy = 0, w = 0, v = 0, vf = 0, dir = 0, cab = 0, ala = 0, cz = 0, cvz = 0, desl = 0, c1 = c1, c2 = c2,
    mando = 0, gas = 0, freno = 0, mano = false, golpe = 0, quieto = true, danio = 0}
  M.lista[#M.lista + 1] = c; M.por[num] = c
  return c
end
M.crea = nuevo
function M.pinta(c, ropa) c.ropa, c.c1, c.c2 = ropa, PINTURA[floor(ropa / 10)] or PINTURA[1], C2[ropa % 10] or C2[1] end

-- Tráfico: cada coche sigue una lista de puntos que se alarga en cada cruce. Las calles son las de verdad:
-- tramos entre nudos (ciudad.lua), muchos de sentido único
local function siguiente(n, t)                           -- por dónde sale del nudo n quien llega por el tramo t
  local op, k = {}, 0
  for _, s in ipairs(Q.sale[n]) do if s.t ~= t then k = k + 1; op[k] = s end end
  if k == 0 then for _, s in ipairs(Q.sale[n]) do k = k + 1; op[k] = s end end
  if k > 0 then return op[rnd(k)] end
end
-- el coche recorre el tramo t en el sentido sen; prepara su carril y la curva hacia el tramo siguiente
local function encamina(c, t, sen)
  local ca = Q.carril(t, sen)
  local n = Q.fin(t, sen)
  local sig = siguiente(n, t)
  c.t, c.sen, c.n, c.sig = t, sen, n, sig
  local r = c.ruta
  for i = 1, #ca do r[#r + 1] = ca[i] end
  local f, a = ca[#ca], ca[#ca - 1]
  local dx, dy = f[1] - a[1], f[2] - a[2]
  local l = max(1e-6, sqrt(dx * dx + dy * dy))
  c.lx, c.ly, c.ldx, c.ldy, c.gira = f[1], f[2], dx / l, dy / l, false
  if sig then
    local cb = Q.carril(sig.t, sig.s)
    local b, b2 = cb[1], cb[2]
    local ux, uy = b2[1] - b[1], b2[2] - b[2]
    local lu = max(1e-6, sqrt(ux * ux + uy * uy)); ux, uy = ux / lu, uy / lu
    local den = c.ldx * uy - c.ldy * ux
    c.gira = abs(den) > .35
    local cx, cy = (f[1] + b[1]) / 2, (f[2] + b[2]) / 2
    if abs(den) > .2 then                                -- esquina del giro: donde se cortan los dos carriles
      local q = ((b[1] - f[1]) * uy - (b[2] - f[2]) * ux) / den
      if q > 0 and q < 40 then cx, cy = f[1] + c.ldx * q, f[2] + c.ldy * q end
    end
    for k = 1, 4 do local q = k / 5; local u = 1 - q; r[#r + 1] = {u * u * f[1] + 2 * u * q * cx + q * q * b[1], u * u * f[2] + 2 * u * q * cy + q * q * b[2]} end
  end
end
-- vuelve a la circulación desde donde esté (coche que me pasa la otra consola)
local function encarrila(c)
  local t, _, s = Q.tramoDe(c.x, c.y, true)
  if not t then c.ia = false; return end
  local sen = 1
  if not t.unico then
    local _, _, dx, dy = Q.punto(t, s)
    if dx * cos(c.a) + dy * sin(c.a) < 0 then sen = -1 end
  end
  if not (t.ok and t.ok[sen]) then c.ia = false; return end
  c.ruta, c.k = {{c.x, c.y}}, 1
  encamina(c, t, sen)
  local n = #Q.carril(t, sen)
  for _ = 1, n - 1 do                                    -- quita los puntos del carril que ya ha dejado atrás
    local p, q = c.ruta[2], c.ruta[3]
    if q and (p[1] - c.x) * (q[1] - p[1]) + (p[2] - c.y) * (q[2] - p[2]) < 0 then table.remove(c.ruta, 2) else break end
  end
  c.espera, c.rodea, c.lado, c.pita, c.atras, c.crucero = 0, 0, 0, 0, 0, 7.5 + rnd() * 3
  c.v = max(0, c.vx * cos(c.a) + c.vy * sin(c.a))
end
-- a partir de ahora este coche lo calculo yo
function M.toma(c)
  if not c.rem and not c.quieto then return end
  c.o = c.o + 1
  if c.rem then c.rem, c.hum = nil, nil; c.golpe = c.golpe or 0; if c.ia then encarrila(c) end end
end
local function enTrafico(c, t, sen, i, f)
  c.ruta, c.k = {}, 1
  encamina(c, t, sen)
  local r = c.ruta
  local a, b = r[i], r[i + 1]
  c.x, c.y = a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f
  c.a = atan2(b[2] - a[2], b[1] - a[1]); c.z = 0
  for _ = 1, i do table.remove(r, 1) end
  table.insert(r, 1, {c.x, c.y})
  c.v = 6; c.vx, c.vy = cos(c.a) * c.v, sin(c.a) * c.v
  c.ia, c.quieto, c.golpe, c.w, c.dir, c.espera, c.rodea, c.lado, c.pita = true, false, 0, 0, 0, 0, 0, 0, 0
  c.crucero = (t.media >= 5 and 8.5 or 6) + rnd() * 2.5; c.desl, c.cab, c.ala = 0, 0, 0; c.atras = 0
end
local function libre(x, y, r)
  for _, o in ipairs(M.cerca) do if (o.x - x) ^ 2 + (o.y - y) ^ 2 < r * r then return false end end
  return true
end
-- busca un hueco en algún carril a una distancia de (px, py), fuera de la vista
local function sitio(px, py, d0, d1, vista)
  local l = Q.cercanos(px, py)
  if #l == 0 then return end
  for _ = 1, 24 do
    local t = l[rnd(#l)]
    local sen = (t.unico or rnd() < .5) and 1 or -1
    if t.L > 16 and t.ok and t.ok[sen] then
      local ca = Q.carril(t, sen)
      local i, f = rnd(#ca - 1), rnd()
      local a, b = ca[i], ca[i + 1]
      local x, y = a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f
      local q = sqrt((x - px) ^ 2 + (y - py) ^ 2)
      if q > d0 and q < d1 and not vista(x, y, 4) and libre(x, y, 11) then return t, sen, i, f end
    end
  end
end

M.encarrila = encarrila
-- mete un coche nuevo en la circulación a cierta distancia, fuera de la vista (las patrullas)
function M.entra(mod, px, py, d0, d1, vista)
  local i, j, d, s = sitio(px, py, d0, d1, vista)
  if not i then return end
  idt = idt + salto
  local c = nuevo(mod, 0, 0, 0, idt); if M.turno then c.o = 1 end
  enTrafico(c, i, j, d, s); M.cerca[#M.cerca + 1] = c
  return c
end
function M.nueva(px, py)
  id, idt, salto = 0, M.turno or 1000, M.turno and 2 or 1
  M.lista, M.avisos, M.por, M.cerca, M.yo, M.con = {}, {}, {}, {}, nil, nil
  for _, p in ipairs(Q.d.aparcados) do
    nuevo(REPARTO[rnd(#REPARTO)], p[1], p[2], p[3] + (rnd() - .5) * .05)
  end
  if Q.d.bus then nuevo(7, Q.d.bus[1], Q.d.bus[2], Q.d.bus[3] or pi) end      -- el autobús, en su parada
  M.refresca(px, py)
end
function M.aparca(mod, x, y, a, ropa) local c = nuevo(mod, x, y, a, nil, ropa); M.cerca[#M.cerca + 1] = c; return c end
function M.quita(k)
  local c = table.remove(M.lista, k)
  M.por[c.id] = nil
  for i, o in ipairs(M.cerca) do if o == c then table.remove(M.cerca, i) break end end
end
function M.refresca(px, py)
  local n = 0
  local L = M.cerca
  for _, c in ipairs(M.lista) do
    if c.ia or c == M.yo or c == M.con or not c.quieto or (c.x - px) ^ 2 + (c.y - py) ^ 2 < 8100 then n = n + 1; L[n] = c end
  end
  for k = n + 1, #L do L[k] = nil end
end
-- mantiene el número de coches en marcha alrededor del jugador, cambiando de sitio los que quedan lejos
function M.repuebla(px, py, vista, ya)
  local n = 0
  for _, c in ipairs(M.lista) do
    if c.ia then
      n = n + 1
      local lejos = (c.x - px) ^ 2 + (c.y - py) ^ 2 > 175 ^ 2
      if c.rem then
      elseif n > M.trafico and not vista(c.x, c.y, 5) then c.sobra = true
      elseif (lejos or (c.espera or 0) > 16) and not vista(c.x, c.y, 5) then
        local i, j, d, s = sitio(px, py, 40, 160, vista)
        if i and not M.turno then enTrafico(c, i, j, d, s); c.danio = 0
        elseif M.turno then c.sobra = true end               -- en red se quita y entra otro nuevo: el mismo número no puede saltar de sitio
      end
    end
  end
  for k = #M.lista, 1, -1 do if M.lista[k].sobra then M.quita(k) end end
  for _ = 1, ya and M.trafico or 1 do
    if n < M.trafico then
      local i, j, d, s = sitio(px, py, ya and 14 or 40, 160, ya and function() return false end or vista)
      if i then idt = idt + salto; local c = nuevo(REPARTO[rnd(#REPARTO)], 0, 0, 0, idt); if M.turno then c.o = 1 end; enTrafico(c, i, j, d, s); M.cerca[#M.cerca + 1] = c; n = n + 1 end
    end
  end
end

-- punto de la ruta que queda 'ad' metros por delante
local function delante(c, ad)
  local r = c.ruta
  while c.k < #r - 1 do                                -- avanza de punto cuando lo pasa
    local a, b = r[c.k], r[c.k + 1]
    local dx, dy = b[1] - a[1], b[2] - a[2]
    if (c.x - b[1]) * dx + (c.y - b[2]) * dy > 0 then c.k = c.k + 1 else break end
  end
  if c.k > 24 then for _ = 1, c.k - 2 do table.remove(r, 1) end c.k = 2 end
  local a, b = r[c.k], r[c.k + 1]
  local dx, dy = b[1] - a[1], b[2] - a[2]
  local l = sqrt(dx * dx + dy * dy)
  local s = l > 0 and max(0, ((c.x - a[1]) * dx + (c.y - a[2]) * dy) / l) or 0
  local k = c.k
  s = s + ad
  while s > l and k < #r - 1 do
    s = s - l; k = k + 1
    a, b = r[k], r[k + 1]; dx, dy = b[1] - a[1], b[2] - a[2]; l = sqrt(dx * dx + dy * dy)
  end
  if l < .01 then return b[1], b[2], 0, 0 end
  dx, dy = dx / l, dy / l
  return a[1] + dx * s, a[2] + dy * s, dx, dy
end

-- gente: función que dice si hay alguien delante (la pone gente.lua)
M.hayGente = function() return nil end
local function conduce(c, dt)
  local ca, sa = cos(c.a), sin(c.a)
  local tx, ty, ux, uy = delante(c, 3.2 + c.v * .42)
  -- rodea un coche abandonado: se abre a la izquierda un rato
  if c.rodea > 0 then c.rodea = c.rodea - dt end
  c.lado = c.lado + max(-3 * dt, min(3 * dt, (c.rodea > 0 and 3.4 or 0) - c.lado))
  tx, ty = tx + uy * c.lado, ty - ux * c.lado
  local e = (atan2(ty - c.y, tx - c.x) - c.a + pi) % (2 * pi) - pi
  c.mando = max(-1, min(1, e * 2.2))
  -- velocidad que quiere llevar
  local vm = c.crucero
  if abs(e) > .12 then vm = min(vm, 4.6 + max(0, .5 - abs(e)) * 6) end
  local falta = (c.lx - c.x) * c.ldx + (c.ly - c.y) * c.ldy          -- lo que queda hasta el final del carril, donde empieza el cruce
  if c.gira and falta < 14 then vm = min(vm, 4.4 + max(0, falta) * .35) end
  -- semáforo (o calle sin salida)
  local hasta = falta - .4 - c.m.larg
  local parado
  if hasta > -1.2 and hasta < 30 then
    local luz = c.sig and Q.semaforo(c.n, atan2(c.ldy, c.ldx)) or 'r'
    if luz == 'r' or luz == 'a' and hasta > c.v * c.v / 14 then vm = min(vm, hasta < .25 and 0 or sqrt(2 * 5 * hasta)); parado = hasta < 1.5 and c.sig end
  end
  -- lo que tiene delante
  local alc = 5 + c.v * 1.1
  local quien
  for _, o in ipairs(M.cerca) do
    if o ~= c then
      local dx, dy = o.x - c.x, o.y - c.y
      if dx * dx + dy * dy < (alc + 7) ^ 2 then
        for k = -1, 1, 2 do
          local px, py = dx + cos(o.a) * o.m.l * k, dy + sin(o.a) * o.m.l * k
          local lon = px * ca + py * sa
          if lon > 0 and lon < alc + c.m.larg + 1 then
            local lat = -px * sa + py * ca - c.dir * lon * lon * .045
            if abs(lat) < c.m.r + o.m.r - .12 then
              local hueco = lon - c.m.larg - o.m.r - .9
              local vo = max(0, (o.vx or 0) * ca + (o.vy or 0) * sa)
              local v = hueco <= 0 and 0 or min(sqrt(2 * 5 * hueco) + vo * .6, vo + hueco * 1.1)
              if v < vm then vm = v; quien = o end
            end
          end
        end
      end
    end
  end
  local g, dist = M.hayGente(c, ca, sa, alc)
  if g then vm = min(vm, dist < 1.2 and 0 or sqrt(2 * 5 * (dist - 1))); quien = quien or g end
  -- paciencia: pita, rodea al que no se mueve o da marcha atrás
  if c.v < .4 and not parado then
    c.espera = c.espera + dt
    c.pita = c.pita - dt
    if quien and (quien == M.yo or quien.hum or quien.jugador) and c.espera > 1.1 and c.pita <= 0 then c.pita = 2 + rnd() * 3; avisa('claxon', c) end
    if quien and quien.m and c.espera > 3.5 and c.rodea <= 0 and not quien.ia then c.rodea = 5; c.atras = .9
    elseif c.espera > 5 and c.atras <= 0 then
      if quien and quien.ia and quien.id > c.id then c.fuerza = 1.5 end      -- se han bloqueado: pasa el de número menor
      if c.espera > 7 then c.atras = 1; c.rodea = 4; c.espera = 3 end
    end
  elseif c.v > 1.5 then c.espera = 0 end
  if (c.fuerza or 0) > 0 then c.fuerza = c.fuerza - dt; vm = max(vm, 2.5) end
  if c.rodea > 0 and quien and not quien.ia and quien.m and c.lado > 1.2 then vm = max(vm, 2.6) end
  if c.atras > 0 then c.atras = c.atras - dt; vm = -2.2; c.mando = -c.mando end
  c.freno = vm < c.v - .6 and 1 or 0
  c.v = c.v + max(-9 * dt, min(3.4 * dt, vm - c.v))
  if abs(c.v) < .05 and vm == 0 then c.v = 0 end
  c.dir = c.dir + max(-4 * dt, min(4 * dt, c.mando - c.dir))
  c.w = c.dir * max(-1, min(1, c.v / 4)) * 1.75
  c.a = (c.a + c.w * dt + pi) % (2 * pi) - pi
  c.vx, c.vy, c.vf, c.desl = cos(c.a) * c.v, sin(c.a) * c.v, c.v, 0
  c.x, c.y = c.x + c.vx * dt, c.y + c.vy * dt
  -- ¿ha entrado en el cruce? prepara el siguiente tramo
  if falta < 1 and c.sig then encamina(c, c.sig.t, c.sig.s) end
end

-- Física completa: la del jugador y la de cualquier coche que acaba de recibir un golpe --------------
local function fisica(c, dt)
  local m = c.m
  local ca, sa = cos(c.a), sin(c.a)
  local vf, vr = c.vx * ca + c.vy * sa, -c.vx * sa + c.vy * ca
  local r = (abs(c.mando) > abs(c.dir) and c.mando * c.dir >= 0) and 7 or 10
  c.dir = c.dir + max(-r * dt, min(r * dt, c.mando - c.dir))
  local arena = Q.arena(c.x, c.y)
  local vm, ac, ag = m.vmax, m.acel, m.agarre
  if M.truco and c == M.yo then vm, ac = vm * 1.12, ac * 1.18 end      -- motor trucado, comprado en el taller
  if arena then vm, ac, ag = vm * .6, ac * .8, ag * .6 end
  if c.mano then ag = ag * .30 end
  if c.gas > 0 and not c.mano then
    if vf < vm then vf = vf + ac * (vf < 0 and 2 or 1) * max(0, 1 - (max(0, vf) / vm) ^ 2) * dt + .5 * dt end
  elseif c.freno <= 0 then vf = vf - max(-3.4 * dt, min(3.4 * dt, vf)) end
  if vf > vm then vf = vf - (vf - vm) * 2 * dt end
  if c.freno > 0 and c.gas <= 0 then
    if vf > .4 then vf = max(0, vf - 24 * dt) else vf = max(-8, vf - 8 * dt) end
  end
  if c.mano then vf = vf - max(-11 * dt, min(11 * dt, vf)) end
  local quita = min(abs(vr), ag * dt)
  vr = vr - (vr > 0 and 1 or -1) * quita
  if vf > 6 and c.gas > 0 then vf = vf + quita * min(.5, abs(vr) * .06) end
  c.desl = abs(vr) + ((c.mano and vf > 3) and 2.5 or 0) + ((c.freno > 0 and vf > 9) and 2.6 or 0)
  local av = abs(vf)
  local wm = min(m.giro, ag * (c.mano and 4 or 1.35) / max(av, 4)) * min(1, av / 5)
  local wt = c.dir * wm * (vf < -.2 and -1 or 1)
  c.w = c.w + (wt - c.w) * (1 - exp(-(c.mano and 5 or 10) * dt))
  c.vx, c.vy, c.vf, c.v = ca * vf - sa * vr, sa * vf + ca * vr, vf, vf
  c.a = (c.a + c.w * dt + pi) % (2 * pi) - pi
  c.x, c.y = c.x + c.vx * dt, c.y + c.vy * dt
end
local function paredes(c)
  local ca, sa = cos(c.a), sin(c.a)
  local n = c.m.l > 2 and 2 or 1
  for k = -n, n, n == 2 and 1 or 2 do
    local l = c.m.l * k / n
    local px, py = c.x + ca * l, c.y + sa * l
    local qx, qy, nx, ny = Q.choca(px, py, c.m.r - .04)
    if nx then
      c.x, c.y = c.x + qx - px, c.y + qy - py
      local vn = c.vx * nx + c.vy * ny
      if vn < 0 then
        c.vx, c.vy = c.vx - nx * vn * 1.3, c.vy - ny * vn * 1.3
        local roz = 1 - min(.12, -vn * .008)
        c.vx, c.vy = c.vx * roz, c.vy * roz
        c.w = c.w + (k > 0 and 1 or -1) * (ca * ny - sa * nx) * min(1.8, -vn * .14)
        if vn < -3 then c.danio = min(1, c.danio - vn * .012); avisa('golpe', c, -vn, px - nx, py - ny) end
      end
      c.v = c.vx * ca + c.vy * sa
    end
  end
end
-- cabeceo, balanceo y botes de la carrocería (solo se ve)
local function postura(c, dt)
  local ca, sa = cos(c.a), sin(c.a)
  local e = c.m.xe
  local h1, h2 = Q.altura(c.x + ca * e, c.y + sa * e), Q.altura(c.x - ca * e, c.y - sa * e)
  local z = (h1 + h2) / 2
  local cab = (h1 - h2) / (2 * e) + max(-.05, min(.05, ((c.va or c.vf) - c.vf) / dt * -.0022))
  c.va = c.vf
  local ala = max(-.10, min(.10, -c.w * c.vf * .0034))
  local k = 1 - exp(-11 * dt)
  if abs(z - c.z) > .04 then c.cvz = c.cvz + min(1.2, abs(c.vf) * .06) * (z > c.z and 1 or .4) end
  c.z = c.z + (z - c.z) * (1 - exp(-18 * dt))
  c.cab, c.ala = c.cab + (cab - c.cab) * k, c.ala + (ala - c.ala) * k
  c.cvz = c.cvz + (-c.cz * 200 - c.cvz * 14) * dt
  c.cz = max(-.10, min(.16, c.cz + c.cvz * dt))
end

-- coche que calcula la otra consola: sigue con su velocidad y se corrige poco a poco hacia lo último recibido
local function remoto(c, dt)
  local g = c.w * dt
  local cg, sg = cos(g), sin(g)
  c.vx, c.vy = c.vx * cg - c.vy * sg, c.vx * sg + c.vy * cg
  local k = 1 - exp(-9 * dt)
  c.x, c.y = c.x + c.vx * dt - c.ex * k, c.y + c.vy * dt - c.ey * k
  c.a = (c.a + g - c.ea * k + pi) % (2 * pi) - pi
  c.ex, c.ey, c.ea = c.ex * (1 - k), c.ey * (1 - k), c.ea * (1 - k)
  c.vf = c.vx * cos(c.a) + c.vy * sin(c.a); c.v = c.vf
  c.calla = c.calla + dt
  if c.calla > .5 then local f = exp(-6 * dt); c.vx, c.vy, c.w = c.vx * f, c.vy * f, c.w * f end
end
local function chocan(a, b)
  local dx, dy = b.x - a.x, b.y - a.y
  local al, bl = a.m.l + a.m.r, b.m.l + b.m.r
  if dx * dx + dy * dy > (al + bl) ^ 2 then return end
  -- quien conduce decide: si el otro jugador toca un coche mío, se lo queda él y yo no hago nada
  if a.rem and (b.rem or b.quieto) or b.rem and a.quieto or a.hum and b ~= M.yo or b.hum and a ~= M.yo then return end
  local R = a.m.r + b.m.r
  local pa = b.m.m / (a.m.m + b.m.m); local pb = 1 - pa
  local na, nb = a.m.l > 2 and 2 or 1, b.m.l > 2 and 2 or 1
  for i = -na, na, na == 2 and 1 or 2 do
    for j = -nb, nb, nb == 2 and 1 or 2 do
      local ax, ay, bx, by = cos(a.a) * a.m.l * i / na, sin(a.a) * a.m.l * i / na, cos(b.a) * b.m.l * j / nb, sin(b.a) * b.m.l * j / nb
      local ex, ey = b.x + bx - a.x - ax, b.y + by - a.y - ay
      local d2 = ex * ex + ey * ey
      if d2 < R * R and d2 > .0001 then
        local d = sqrt(d2)
        local nx, ny, s = ex / d, ey / d, R - d
        if a == M.yo and not b.hum then M.toma(b) elseif b == M.yo and not a.hum then M.toma(a)
        elseif M.turno then if a.quieto then M.toma(a) end if b.quieto then M.toma(b) end end
        local ra, rb = a.rem and {a.x, a.y, a.vx, a.vy, a.w}, b.rem and {b.x, b.y, b.vx, b.vy, b.w}     -- los de la otra consola no se tocan
        a.x, a.y, b.x, b.y = a.x - nx * s * pa, a.y - ny * s * pa, b.x + nx * s * pb, b.y + ny * s * pb
        local vn = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
        if vn < 0 then
          local q = vn * 1.25
          a.vx, a.vy = a.vx + nx * q * pa, a.vy + ny * q * pa; a.w = a.w + (ax * ny - ay * nx) * q * pa * .10
          b.vx, b.vy = b.vx - nx * q * pb, b.vy - ny * q * pb; b.w = b.w - (bx * ny - by * nx) * q * pb * .10
          if vn < -1.2 then
            if a ~= M.yo then a.golpe = max(a.golpe, .5 + min(1.3, -vn * .10)) end
            if b ~= M.yo then b.golpe = max(b.golpe, .5 + min(1.3, -vn * .10)) end
          end
          a.quieto, b.quieto = false, false
          if vn < -2.2 then
            a.danio, b.danio = min(1, a.danio - vn * .01), min(1, b.danio - vn * .01)
            avisa('golpe', a, -vn, a.x + ax + nx * a.m.r, a.y + ay + ny * a.m.r)
            local o = a == M.yo and b or b == M.yo and a
            if o and o.poli and vn < -4 and M.alChocarPoli then M.alChocarPoli(o) end
            if o and o.ia and vn < -3 then avisa('protesta', o) end
          end
        end
        if ra then a.x, a.y, a.vx, a.vy, a.w = unpack(ra) end
        if rb then b.x, b.y, b.vx, b.vy, b.w = unpack(rb) end
      end
    end
  end
end

function M.paso(dt)
  local L, yo = M.cerca, M.yo
  for k = 1, #L do
    local c = L[k]
    if c.rem then remoto(c, dt); postura(c, dt)
    elseif c == yo then fisica(c, dt); paredes(c); postura(c, dt)
    elseif c.poli then c.golpe = max(0, c.golpe - dt); fisica(c, dt); paredes(c); postura(c, dt)      -- patrulla: los mandos los pone policia.lua
    elseif c.golpe > 0 or not c.ia and not c.quieto then
      c.golpe = max(0, c.golpe - dt)
      c.gas, c.mando = 0, 0; c.mano = true; c.freno = 0
      fisica(c, dt); paredes(c); postura(c, dt); c.mano = false
      if c.golpe <= 0 then
        if c.ia then c.v = max(-3, min(c.crucero, c.vf))
        elseif c.vx * c.vx + c.vy * c.vy < .02 and abs(c.w) < .05 then c.quieto = true; if M.alParar then M.alParar(c) end; c.vx, c.vy, c.w, c.v, c.vf, c.desl = 0, 0, 0, 0, 0, 0 end
      end
    elseif c.ia then conduce(c, dt); if c.lado > .3 or c.atras > 0 then paredes(c) end; postura(c, dt) end
  end
  for a = 1, #L do
    local ca = L[a]
    for b = a + 1, #L do
      local cb = L[b]
      if not (ca.quieto and cb.quieto) then
        local dx = cb.x - ca.x
        if dx < 8 and dx > -8 then chocan(ca, cb) end
      end
    end
  end
end
-- distancia de un punto al eje del coche, y su posición a lo largo y de lado
function M.distancia(c, x, y)
  local ca, sa = cos(c.a), sin(c.a)
  local dx, dy = x - c.x, y - c.y
  local lon, lat = dx * ca + dy * sa, -dx * sa + dy * ca
  local l = max(-c.m.l, min(c.m.l, lon))
  return sqrt((lon - l) ^ 2 + lat * lat), lon, lat, l
end
return M
