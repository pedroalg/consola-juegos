-- La carrera: física de los coches, choques, nitro, vueltas y rivales. No dibuja ni suena:
-- deja avisos en C.avisos para quien los quiera (sonido, polvo). Así servirá igual para jugar en red.
local P = require 'pista'
local min, max, abs, sqrt, sin, cos, atan2, floor, pi, exp = math.min, math.max, math.abs, math.sqrt, math.sin, math.cos, math.atan2, math.floor, math.pi, math.exp
local rnd = love.math.random
local C = {avisos = {}, coches = {}}

-- Manejo. Los ajustes del menú (1 a 9, 5 = normal) multiplican estos valores.
local BASE = {vmax = 27, acel = 14, freno = 26, giro = 2.75, agarre = 25, grav = 19, nitroV = 1.34, nitroA = 2.1, nitroT = 1.35}
local M = {}
C.manejo = M
function C.ajusta(a)
  local function f(v, k) return 1 + ((v or 5) - 5) * k end
  for k, v in pairs(BASE) do M[k] = v end
  M.vmax = BASE.vmax * f(a.velocidad, .06)
  M.acel = BASE.acel * f(a.velocidad, .06)
  M.giro = BASE.giro * f(a.giro, .09)
  M.agarre = BASE.agarre * f(a.derrape, -.085)      -- más derrape = menos agarre
  M.grav = BASE.grav * f(a.saltos, -.075)
end
C.ajusta {}

C.CUENTA = 6.6                                   -- segundos hasta salir: presentación de los pilotos y luego 3, 2, 1
C.PRESENTA = 3.6                                 -- la presentación dura hasta que quedan estos
C.PILOTOS = {
  {nombre = 'Tú', num = 1, c1 = {.89, .10, .08}, c2 = {1, .95, .85}},
  {nombre = 'Coyote', num = 7, c1 = {.96, .62, .05}, c2 = {.12, .11, .12}, linea = 0, fila = 0},
  {nombre = 'Cobra', num = 13, c1 = {.12, .55, .22}, c2 = {.98, .85, .20}, linea = 1.4, fila = 1},
  {nombre = 'Ventisca', num = 24, c1 = {.10, .32, .80}, c2 = {.95, .97, 1}, linea = -1.4, fila = 2},
  {nombre = 'Tormenta', num = 32, c1 = {.42, .16, .62}, c2 = {.35, .95, .85}, linea = .7, fila = 3},
  {nombre = 'Nevera', num = 58, c1 = {.92, .93, .95}, c2 = {.90, .25, .50}, linea = -.7, fila = 4},
  {nombre = 'Dos', num = 2, c1 = {.0, .70, .68}, c2 = {1, .95, .85}},          -- el jugador de la otra consola
}
-- Carrocerías: solo cambian el aspecto, todas corren igual. El piloto n lleva la n, salvo que la elija un jugador.
-- ruedas delante y detrás: diámetro, ancho (1 = la de la camioneta) y separación al centro
C.MODELOS = {
  {id = 'camioneta', nombre = 'Camioneta', rd = 1, ad = 1, sd = 1, rt = 1, at = 1, st = 1},
  {id = 'buggy', nombre = 'Buggy', rd = .92, ad = .72, sd = 1.02, rt = 1.10, at = 1.25, st = 1.02},
  {id = 'bolido', nombre = 'Bólido', rd = .88, ad = .70, sd = 1.02, rt = 1.14, at = 1.35, st = 1.02},
  {id = 'flecha', nombre = 'Flecha', rd = .92, ad = .85, sd = 1.03, rt = .92, at = .85, st = 1.03},
  {id = 'mariquita', nombre = 'Mariquita', rd = 1, ad = .85, sd = .96, rt = 1.06, at = 1.05, st = .96},
  {id = 'furgoneta', nombre = 'Furgoneta', rd = .94, ad = .80, sd = 1.02, rt = .94, at = .80, st = 1.02},
  {id = 'todoterreno', nombre = 'Todoterreno', rd = 1.08, ad = 1.10, sd = 1.03, rt = 1.08, at = 1.10, st = 1.03},
}
-- reparte las carrocerías: a = la del jugador 1, b = la del jugador de la otra consola (o nil)
function C.viste(a, b)
  local usada = {[a] = true}
  if b then usada[b] = true end
  for _, c in ipairs(C.coches) do
    if c.id > 1 and c.id < 7 and not usada[c.id] then c.mod = c.id; usada[c.id] = true
    elseif c.id > 1 and c.id < 7 then c.mod = nil end
  end
  for id = 2, 6 do
    local c = C.busca(id)
    if c and not c.mod then
      for k = 1, #C.MODELOS do if not usada[k] then c.mod = k; usada[k] = true break end end
    end
  end
  for _, c in ipairs(C.coches) do if c.id == 1 then c.mod = a elseif c.id == 7 then c.mod = b or 7 end end
end
C.NIVELES = { -- ritmo en curva y motor del mejor rival; paso: lo que pierde cada rival respecto al anterior;
  -- espera: cuánto afloja el que va muy por delante de ti; fallo: segundos entre despistes
  {nombre = 'Fácil', ritmo = .83, motor = .87, paso = .017, espera = .05, fallo = 13},
  {nombre = 'Normal', ritmo = .92, motor = .945, paso = .015, espera = .03, fallo = 20},
  {nombre = 'Difícil', ritmo = 1.03, motor = 1.015, paso = .014, espera = 0, fallo = 35}}

local function avisa(t, c, v) local a = C.avisos; a[#a + 1] = {t = t, c = c, v = v or 0} end

local function coloca(c, s, lat)
  local x, y, tx, ty = P.en(s, lat)
  c.x, c.y, c.a = x, y, atan2(ty, tx)
  c.z = P.altura(x, y); c.vx, c.vy, c.vz, c.w = 0, 0, 0, 0
  c.i = floor((s % P.L) / P.paso) % P.n
  c.lat = lat
end

function C.nueva(o)
  C.nivel = C.NIVELES[o.nivel or 2]
  C.vueltas = o.vueltas or 3
  C.t, C.cuenta, C.estado, C.fin = 0, o.demo and 0 or C.CUENTA, o.demo and 'corre' or 'cuenta', 0
  C.demo = o.demo
  C.coches, C.avisos = {}, {}
  C.modo = o.modo                                    -- nil, 'equipo', 'todos' o 'duelo'
  local yo = o.yo or 1
  local orden = o.orden or {2, 3, 4, 5, 6, 1}         -- el jugador sale el último: hay que adelantar
  for puesto, id in ipairs(orden) do
    local p = C.PILOTOS[id]
    local c = {id = id, p = p, humano = (id == 1 or id == 7) and not o.demo, remoto = o.remotos and o.remotos[id] or false, nitros = 3, nitro = 0, giroR = 0, dir = 0,
      gas = 0, freno = 0, mando = 0, prog = 0, vuelta = 1, tv = 0, mejor = nil, tiempos = {}, aire = 0, suelo = 0,
      cab = 0, ala = 0, cz = 0, cvz = 0, desl = 0, atasco = 0, desvio = p.linea or 0, dudo = rnd() * 6, espera = rnd() * .35, hz = {0, 0, 0, 0}}
    local g = P.d.salida[puesto]
    coloca(c, P.d.meta - g[1], g[2])
    c.prog = -g[1]
    if o.demo then c.prog = 0; coloca(c, P.d.meta + 160 - puesto * 9, g[2]) ; c.prog = 160 - puesto * 9; local v = 18; c.vx, c.vy = cos(c.a) * v, sin(c.a) * v end
    -- cada rival tiene su nivel, con un día mejor o peor en cada carrera
    c.forma = (p.fila or 1) + (rnd() - .5) * 1.1
    c.fallo, c.despiste = 6 + rnd() * C.nivel.fallo * 1.5, 0
    C.coches[puesto] = c
    if id == yo then C.yo = c end
  end
  -- botellas de nitro repartidas por la pista
  C.botes = {}
  for k, b in ipairs{{.12, 3.2}, {.245, -3}, {.40, 0}, {.555, 3.4}, {.70, -3.2}, {.86, 2.6}} do
    local s = P.d.meta + b[1] * P.L
    local x, y = P.en(s, b[2])
    C.botes[k] = {x = x, y = y, z = P.altura(x, y), t = 0}
  end
  C.viste(o.coche or 1, o.coche2)
  C.clasifica()
end

function C.clasifica()
  local t = {}
  for i, c in ipairs(C.coches) do t[i] = c end
  table.sort(t, function(a, b)
    if a.final or b.final then return (a.final or 1e9) < (b.final or 1e9) end
    return a.prog > b.prog
  end)
  C.orden = t
  for i, c in ipairs(t) do c.puesto = i end
end

local function usaNitro(c)
  if c.nitros > 0 and c.nitro <= 0 and not c.final then c.nitros = c.nitros - 1; c.nitro = M.nitroT; avisa('nitro', c) end
end
C.usaNitro = usaNitro

-- Rivales ------------------------------------------------------------------
local function piensa(c, dt)
  local v = sqrt(c.vx * c.vx + c.vy * c.vy)
  local niv = C.nivel
  local s = c.s
  local ritmo = niv.ritmo * (1 - niv.paso * c.forma)
  -- nadie acelera por ir detrás; solo afloja un poco el que se escapa mucho del jugador
  local goma = 0
  if not C.demo and not c.humano then
    local jug = C.yo.prog
    for _, o in ipairs(C.coches) do if o.humano then jug = max(jug, o.prog) end end
    goma = -max(0, min(1, (c.prog - jug - 45) / 80)) * niv.espera
  end
  -- despistes: durante un momento levanta el pie y se abre
  c.fallo = c.fallo - dt
  if c.fallo <= 0 and not C.demo then c.fallo = niv.fallo * (.5 + rnd()); c.despiste = .7 + rnd() * .6 end
  if c.despiste > 0 then c.despiste = c.despiste - dt end
  -- esquiva al de delante
  local meta = c.p.linea or 0
  for _, o in ipairs(C.coches) do
    if o ~= c then
      local d = o.prog - c.prog
      if d > 0 and d < 13 and abs(o.lat - c.lat) < 2.6 then
        local vo = sqrt(o.vx * o.vx + o.vy * o.vy)
        if v > vo - 1.5 then meta = o.lat + (c.lat >= o.lat and 3 or -3) - P.trazada(s) end
      end
    end
  end
  c.desvio = c.desvio + max(-3.2 * dt, min(3.2 * dt, meta - c.desvio))
  local ad = 5 + v * .42
  local lat = max(-P.medio + 1.2, min(P.medio - 1.2, P.trazada(s + ad) + c.desvio))
  local tx, ty = P.en(s + ad, lat)
  local ang = atan2(ty - c.y, tx - c.x)
  local dir = v > 4 and atan2(c.vy, c.vx) * .35 + c.a * .65 or c.a
  if v > 4 then local df = (atan2(c.vy, c.vx) - c.a + pi) % (2 * pi) - pi; dir = c.a + df * .35 end
  local e = (ang - dir + pi) % (2 * pi) - pi
  c.mando = max(-1, min(1, e * 3.4))
  -- velocidad a la que se puede llegar a cada curva que viene
  local lim = 99
  local alat, af = M.agarre * P.d.agarre * .92 * ritmo * ritmo, M.freno * (.25 + .30 * P.d.agarre ^ 2)
  for k = 0, 26 do
    local j = (c.i + k) % P.n
    local r = abs(P.K[j])
    if r > .008 then
      local vc = alat / r + 2 * af * max(0, k * P.paso - 3)
      if vc < lim * lim then lim = sqrt(vc) end
    end
  end
  c.potencia = niv.motor * (1 - niv.paso * c.forma) + goma
  if v > lim + 2.2 then c.gas, c.freno = 0, 1 elseif v > lim then c.gas, c.freno = 0, 0 else c.gas, c.freno = 1, 0 end
  if c.despiste > 0 then c.gas = 0 end
  -- nitro en las rectas
  c.dudo = c.dudo - dt
  if c.dudo <= 0 then
    c.dudo = 2 + rnd() * 5
    if lim > 40 and v > 12 and c.aire <= 0 and c.nitros > 0 and (c.puesto > 1 or rnd() < .4) and C.t > 1 then usaNitro(c) end
  end
end

-- Física -------------------------------------------------------------------
-- cabeceo, balanceo y muelle de la carrocería (solo se ve)
local function postura(c, dt, vf, pf, pr, v)
  local cab, ala
  if c.aire <= 0 then
    cab = pf + max(-.09, min(.09, ((c.vfa or vf) - vf) / dt * .0028)) ; ala = pr + max(-.13, min(.13, -c.w * vf * .0032))
  else cab = max(-.35, min(.35, c.vz / max(8, v) * .8)); ala = c.ala * .98 end
  c.vfa = vf
  local kk = 1 - exp(-(c.aire <= 0 and 13 or 3) * dt)
  c.cab, c.ala = c.cab + (cab - c.cab) * kk, c.ala + (ala - c.ala) * kk
  local cz = c.aire > 0 and .10 or 0
  c.cvz = c.cvz + ((cz - c.cz) * 190 - c.cvz * 15) * dt
  c.cz = max(-.26, min(.22, c.cz + c.cvz * dt))
  c.giroR = (c.giroR + vf * dt / .56) % (2 * pi)
end

local function mueve(c, dt)
  local ca, sa = cos(c.a), sin(c.a)
  local vf, vr = c.vx * ca + c.vy * sa, -c.vx * sa + c.vy * ca
  local v = sqrt(c.vx * c.vx + c.vy * c.vy)
  local pot = c.potencia or 1
  local su = P.suelo(c.x, c.y)
  local enSuelo = c.aire <= 0
  -- el volante no salta de un lado a otro
  local r = (abs(c.mando) > abs(c.dir) and c.mando * c.dir >= 0) and 7.5 or 11
  c.dir = c.dir + max(-r * dt, min(r * dt, c.mando - c.dir))
  if c.nitro > 0 then c.nitro = c.nitro - dt end

  local h1, h2 = P.altura(c.x + ca * 1.4, c.y + sa * 1.4), P.altura(c.x - ca * 1.4, c.y - sa * 1.4)
  local h3, h4 = P.altura(c.x - sa * .9, c.y + ca * .9), P.altura(c.x + sa * .9, c.y - ca * .9)
  local h = (h1 + h2 + h3 + h4) * .25
  local pf, pr = (h1 - h2) / 2.8, (h3 - h4) / 1.8     -- pendiente a lo largo y de lado (derecha)

  if enSuelo then
    local vm, ac = M.vmax * pot, M.acel * pot
    if c.nitro > 0 then vm, ac = vm * M.nitroV, ac * M.nitroA end
    local ag = M.agarre * P.d.agarre
    if su == 1 then vm, ag = vm * .80, ag * .74 elseif su == 2 then vm, ag = vm * .56, ag * .5 elseif su == 3 then ag = ag * .30 end
    if c.gas > 0 or c.nitro > 0 then
      if vf < vm then vf = vf + ac * max(0, 1 - (max(0, vf) / vm) ^ 2.2) * dt + .6 * dt end
    elseif c.freno <= 0 then
      vf = vf - max(-4.5 * dt, min(4.5 * dt, vf))
    end
    if vf > vm then vf = vf - (vf - vm) * (su == 2 and 4.5 or 1.9) * dt end
    if c.freno > 0 and c.gas <= 0 then
      if vf > .4 then vf = max(0, vf - M.freno * dt) else vf = max(-7, vf - 9 * dt) end
    end
    vf = vf - 9.8 * .75 * pf * dt
    -- agarre lateral: lo que sobra es derrape, y parte de lo que se pierde empuja hacia delante
    local quita = min(abs(vr), ag * dt)
    local signo = vr > 0 and 1 or -1
    vr = vr - signo * quita
    if vf > 6 and c.gas > 0 then vf = vf + quita * min(.55, abs(vr) * .06) end
    vr = vr - 9.8 * .8 * pr * dt
    c.desl = abs(vr)
    -- giro: a mucha velocidad se abre
    local av = abs(vf)
    local wm = min(M.giro, ag * 1.32 / max(av, 4)) * min(1, av / 5.5)
    if c.freno > 0 and vf > 8 then wm = wm * 1.18 end
    local wt = c.dir * wm * (vf < -.2 and -1 or 1)
    c.w = c.w + (wt - c.w) * (1 - exp(-11 * dt))
    c.vx, c.vy = ca * vf - sa * vr, sa * vf + ca * vr
  else
    c.w = c.w + (c.dir * .9 - c.w) * (1 - exp(-1.2 * dt))
    c.desl = 0
  end
  c.vf = vf
  c.a = (c.a + c.w * dt + pi) % (2 * pi) - pi
  c.x, c.y = c.x + c.vx * dt, c.y + c.vy * dt

  -- altura: la pista empuja hacia arriba y en los cantos se despega sola
  c.vz = c.vz - M.grav * dt
  c.z = c.z + c.vz * dt
  local hn = (P.altura(c.x + ca * 1.4, c.y + sa * 1.4) + P.altura(c.x - ca * 1.4, c.y - sa * 1.4)
    + P.altura(c.x - sa * .9, c.y + ca * .9) + P.altura(c.x + sa * .9, c.y - ca * .9)) * .25
  local vs = (hn - h) / dt
  if c.z <= hn then
    local golpe = vs - c.vz
    if c.aire > .16 then
      avisa('cae', c, golpe)
      c.cvz = c.cvz - min(5.5, golpe * .55)
      local q = max(0, min(.22, (golpe - 6) * .022))
      c.vx, c.vy = c.vx * (1 - q), c.vy * (1 - q)
    elseif golpe > 1.5 then c.cvz = c.cvz - golpe * .12 end
    c.z, c.vz, c.aire = hn, max(vs, -14), 0
  elseif c.z > hn + .07 then
    if c.aire <= 0 then c.salto = c.vz end
    c.aire = c.aire + dt
  else c.aire = 0 end
  c.hsuelo = hn

  postura(c, dt, vf, pf, pr, v)

  -- agua
  if su == 2 and c.suelo ~= 2 and v > 6 and c.aire <= 0 then avisa('agua', c, v) end
  c.suelo = su
  -- muros
  for k = -1, 1, 2 do
    local px, py = c.x + ca * 1.25 * k, c.y + sa * 1.25 * k
    local m = P.muro(px, py)
    if m < 1.05 then
      local gx, gy = P.muro(px + .6, py) - P.muro(px - .6, py), P.muro(px, py + .6) - P.muro(px, py - .6)
      local l = sqrt(gx * gx + gy * gy)
      if l > .001 then
        gx, gy = gx / l, gy / l
        local e = 1.05 - m
        c.x, c.y = c.x + gx * e, c.y + gy * e
        local vn = c.vx * gx + c.vy * gy
        if vn < 0 then
          c.vx, c.vy = c.vx - gx * vn * 1.35, c.vy - gy * vn * 1.35
          local roz = 1 - min(.12, -vn * .008)
          c.vx, c.vy = c.vx * roz, c.vy * roz
          -- endereza el morro para no quedarse clavado
          local cruz = ca * gy - sa * gx
          c.w = c.w + k * cruz * min(1.6, -vn * .12)
          if vn < -3.5 then avisa('golpe', c, -vn) end
        end
      end
    end
  end
end

-- Coche que calcula la otra consola: sigue su velocidad y corrige poco a poco la diferencia
local function sigue(c, dt)
  local ca, sa = cos(c.a), sin(c.a)
  local k = 1 - exp(-11 * dt)
  local ex, ey, ea = (c.ex or 0) * k, (c.ey or 0) * k, (c.ea or 0) * k
  c.ex, c.ey, c.ea = (c.ex or 0) - ex, (c.ey or 0) - ey, (c.ea or 0) - ea
  c.x, c.y = c.x + c.vx * dt + ex, c.y + c.vy * dt + ey
  c.a = (c.a + c.w * dt + ea + pi) % (2 * pi) - pi
  if c.nitro > 0 then c.nitro = c.nitro - dt end
  local h1, h2 = P.altura(c.x + ca * 1.4, c.y + sa * 1.4), P.altura(c.x - ca * 1.4, c.y - sa * 1.4)
  local h3, h4 = P.altura(c.x - sa * .9, c.y + ca * .9), P.altura(c.x + sa * .9, c.y - ca * .9)
  local h = (h1 + h2 + h3 + h4) * .25
  c.hsuelo = h
  if c.vuela then
    c.vz = c.vz - M.grav * dt
    c.z = c.z + c.vz * dt
    if c.z <= h then
      if c.aire > .16 then avisa('cae', c, max(3, -c.vz)); c.cvz = c.cvz - 3 end
      c.z, c.vz, c.aire, c.vuela = h, 0, 0, false
    else c.aire = c.aire + dt end
  else c.z, c.aire = h, 0 end
  local v = sqrt(c.vx * c.vx + c.vy * c.vy)
  local vf = c.vx * ca + c.vy * sa
  c.vf, c.desl = vf, abs(-c.vx * sa + c.vy * ca)
  postura(c, dt, vf, (h1 - h2) / 2.8, (h3 - h4) / 1.8, v)
  local su = P.suelo(c.x, c.y)
  if su == 2 and c.suelo ~= 2 and v > 6 and c.aire <= 0 then avisa('agua', c, v) end
  c.suelo = su
end
-- llega una foto del coche con 'edad' segundos
function C.recibe(c, m, edad)
  local x, y = m.x + m.vx * edad, m.y + m.vy * edad
  local a = m.a + m.w * edad
  c.ex, c.ey = x - c.x, y - c.y
  c.ea = (a - c.a + pi) % (2 * pi) - pi
  if c.ex * c.ex + c.ey * c.ey > 64 then c.x, c.y, c.a, c.ex, c.ey, c.ea = x, y, a, 0, 0, 0 end
  c.vx, c.vy, c.w, c.dir, c.gas, c.freno = m.vx, m.vy, m.w, m.dir, m.gas, m.freno
  if m.aire > 0 then
    if not c.vuela then c.vuela = true; c.aire = .02 end
    c.vz = m.vz - M.grav * edad
    c.z = c.z + (m.z + m.vz * edad - c.z) * .5
  elseif c.vuela and m.z + .3 > c.z then c.vuela = false end
  if m.nitro > .1 and c.nitro <= 0 then avisa('nitro', c) end
  c.nitro, c.nitros = m.nitro, m.nitros
  c.prog = m.prog + (m.vx * P.TX[c.i] + m.vy * P.TY[c.i]) * edad
  c.i = floor(((P.d.meta + m.prog) % P.L) / P.paso) % P.n
  c.s = nil
end
function C.busca(id) for _, c in ipairs(C.coches) do if c.id == id then return c end end end
-- corrige el reloj (invitada)
function C.presentando() return C.estado == 'cuenta' and C.cuenta > C.PRESENTA end
function C.adelanta(d) if C.estado == 'cuenta' then C.cuenta = C.cuenta - d else C.t = max(0, C.t + d) end end
-- se corta la conexión: lo que llevaba la otra consola pasa a la máquina
function C.suelta()
  for _, c in ipairs(C.coches) do
    if c.remoto then c.remoto = false; c.humano = false; c.vuela = false; c.gas, c.freno = 0, 0 end
  end
end

local function chocan(a, b)
  if a.remoto and b.remoto then return end
  -- a un coche de la otra consola no se le mueve desde aquí: allí también ve el golpe y se aparta él
  local pa, pb = a.remoto and 0 or b.remoto and 1 or .5, b.remoto and 0 or a.remoto and 1 or .5
  if abs(a.z - b.z) > 1.4 then return end
  local dx, dy = b.x - a.x, b.y - a.y
  if dx * dx + dy * dy > 27 then return end
  local ax, ay, bx, by = cos(a.a) * 1.15, sin(a.a) * 1.15, cos(b.a) * 1.15, sin(b.a) * 1.15
  for i = -1, 1, 2 do
    for j = -1, 1, 2 do
      local ex, ey = (b.x + bx * j) - (a.x + ax * i), (b.y + by * j) - (a.y + ay * i)
      local d2 = ex * ex + ey * ey
      if d2 < 5.06 and d2 > .0001 then
        local d = sqrt(d2)
        local nx, ny, s = ex / d, ey / d, (2.25 - d)
        a.x, a.y, b.x, b.y = a.x - nx * s * pa, a.y - ny * s * pa, b.x + nx * s * pb, b.y + ny * s * pb
        local vn = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
        if vn < 0 then
          local q = vn * .62
          if not a.remoto then a.vx, a.vy = a.vx + nx * q, a.vy + ny * q; a.w = a.w + (ax * ny - ay * nx) * i * q * .05 end
          if not b.remoto then b.vx, b.vy = b.vx - nx * q, b.vy - ny * q; b.w = b.w - (bx * ny - by * nx) * j * q * .05 end
          if vn < -2.5 then avisa('golpe', a == C.yo and a or b == C.yo and b or a, -vn) end
        end
      end
    end
  end
end

function C.rescata(c)
  coloca(c, c.i * P.paso, max(-4, min(4, P.trazada(c.i * P.paso))))
  c.z = c.z + .6; c.atasco = 0; avisa('rescate', c)
end

local function progresa(c, dt)
  local i, s, lat = P.cerca(c.x, c.y, c.i, 5)
  local antes = c.s or s
  c.i, c.lat, c.s = i, lat, s
  local d = (s - antes + P.L / 2) % P.L - P.L / 2
  c.prog = c.prog + d
  -- sentido contrario
  local ca = cos(c.a) * P.TX[i] + sin(c.a) * P.TY[i]
  c.contra = (ca < -.35 and (c.vf or 0) > 2) and (c.contra or 0) + dt or 0
  if c.final or C.estado == 'cuenta' then return end
  if c.prog > 0 then c.tv = c.tv + dt end
  if c.prog >= c.vuelta * P.L and not C.demo then
    local sobra = (c.prog - c.vuelta * P.L) / max(5, sqrt(c.vx * c.vx + c.vy * c.vy))
    local tv = c.tv - sobra
    c.tiempos[#c.tiempos + 1] = tv; c.tv = sobra
    if not c.mejor or tv < c.mejor then c.mejor = tv end
    if c.vuelta >= C.vueltas then
      if c.remoto then c.tiempos[#c.tiempos] = nil; c.tv = tv; return end      -- su llegada la dice la otra consola
      c.final = C.t - sobra; avisa('meta', c)
    else c.vuelta = c.vuelta + 1; avisa('vuelta', c, tv) end
  end
  if c.remoto then return end
  -- atascado: lo devuelve a la pista
  if (c.gas > 0 or c.freno > 0) and c.vx * c.vx + c.vy * c.vy < 2.2 then
    c.atasco = c.atasco + dt
    if c.atasco > 2.2 then C.rescata(c) end
  else c.atasco = 0 end
end

-- entrada del jugador: C.yo.mando (-1..1), gas, freno; nitro con C.usaNitro(C.yo)
function C.paso(dt)
  if C.estado == 'cuenta' then
    local antes = math.ceil(C.cuenta - .6)
    C.cuenta = C.cuenta - dt
    local ahora = math.ceil(C.cuenta - .6)
    if ahora ~= antes and ahora >= 0 and antes <= 3 then avisa(ahora == 0 and 'verde' or 'cuenta', nil, ahora) end
    if C.cuenta <= .6 then C.estado = 'corre' end
  else C.t = C.t + dt end
  local quieto = C.estado == 'cuenta'
  local cs = C.coches
  for k = 1, #cs do
    local c = cs[k]
    if not c.s then c.i, c.s, c.lat = P.cerca(c.x, c.y, c.i, 5) end
    if c.remoto then sigue(c, dt)
    elseif quieto then
      c.revs = c.gas
      local h = P.altura(c.x, c.y); c.z = h; c.vz = 0; c.hsuelo = h
      local g = c.gas; c.gas, c.freno = 0, 0; mueve(c, dt); c.gas = g; c.vx, c.vy = 0, 0
    else
      if not c.humano or c.final then
        if C.t < c.espera and not C.demo then c.gas, c.freno = 0, 0 else piensa(c, dt) end
        if c.final then c.gas = c.vf and c.vf > 13 and 0 or c.gas end
        if c.humano then c.potencia = .9 end
      end
      mueve(c, dt)
    end
  end
  if not quieto then
    for a = 1, #cs - 1 do for b = a + 1, #cs do chocan(cs[a], cs[b]) end end
  end
  for k = 1, #cs do
    local c = cs[k]
    progresa(c, dt)
    for k, b in ipairs(C.botes) do
      if b.t <= 0 and c.nitros < 5 and not c.remoto then
        local dx, dy = c.x - b.x, c.y - b.y
        if dx * dx + dy * dy < 5.2 and c.z - b.z < 2 then b.t = 9; c.nitros = c.nitros + 1; avisa('bote', c, k) end
      end
    end
  end
  for _, b in ipairs(C.botes) do if b.t > 0 then b.t = b.t - dt end end
  C.clasifica()
  if C.yo.final then C.fin = C.fin + dt end
end
return C
