-- Golpes: robar a la gente de la calle y atracar locales entrando en ellos
local Q, M, G, P, Mi = require 'ciudad', require 'coches', require 'gente', require 'policia', require 'misiones'
local min, max, sqrt, floor, pi = math.min, math.max, math.sqrt, math.floor, math.pi
local rnd = love.math.random
local Go = {locales = {}, aviso = function() end, suena = function() end, salto = function() end}
-- caja: dónde está quien atiende; punto: dónde te plantas para atracar (metros desde la esquina del local)
local TIPO = {
  super = {nombre = 'Supermercado', botin = {90, 160}, t = 3.5, nivel = 2, caja = {10.5, 1.5}, punto = {10.5, 4.3}, quien = 'camarero'},
  joyeria = {nombre = 'Joyería', botin = {220, 340}, t = 5, nivel = 2, caja = {7, 1.5}, punto = {7, 4.4}, quien = 'traje'},
  banco = {nombre = 'Banco', botin = {450, 700}, t = 7, nivel = 3, caja = {5, 1.6}, punto = {5, 4.5}, quien = 'senor'},
}
-- lo que hay en cada clase de local: botín, segundos aguantando y estrellas (el interior es el de su tipo)
local CLASE = {bar = {{40, 90}, 3, 1}, tienda = {{50, 110}, 3, 1}, farmacia = {{60, 120}, 3, 1}, estanco = {{80, 150}, 3.5, 2}, sucursal = {{300, 450}, 6, 3}}
for n, v in ipairs(Q.d.puertas or {}) do
  local t = TIPO[v[1]]
  local c = CLASE[v[6]]
  if c then t = {nombre = v[7], botin = c[1], t = c[2], nivel = c[3], caja = t.caja, punto = t.punto, quien = t.quien} end
  local l = {n = n, k = v[6] or v[1], nombre = v[7] or t.nombre, t = t, px = v[2], py = v[3], nx = v[4], ny = v[5], cerrado = 0}
  for _, q in ipairs(Q.d.interiores) do if q[1] == (v[6] or v[1]) then l.x0, l.y0 = q[2], q[3] end end
  Go.locales[n] = l
end
function Go.nueva()
  Go.dentro, Go.victima, Go.fuera, Go.atraco, Go.hecho, Go.pista = nil, nil, true, 0, false, nil
  local quien = {}                                         -- un dependiente por interior: lo comparten los locales del mismo tipo
  for _, l in ipairs(Go.locales) do l.cerrado = 0; quien[l.k] = quien[l.k] or G.fija(-30 - l.n, l.t.quien, l.x0 + l.t.caja[1], l.y0 + l.t.caja[2], pi / 2); l.p = quien[l.k] end
end
-- la cartera de quien pasa
function Go.roba()
  local p, yo = Go.victima, G.yo
  if not p or Go.dentro then return end
  G.toma(p)
  local dx, dy = p.x - yo.x, p.y - yo.y
  local d = max(.1, sqrt(dx * dx + dy * dy))
  p.vx, p.vy, p.est, p.t, p.robado, p.dice = dx / d * 3, dy / d * 3, 'salta', 0, true, nil
  G.dice(p, 'atraco')
  local n = p.tipo == 'guardia' and 5 or p.tipo == 'traje' and 30 + rnd(40) or 6 + rnd(28)
  Mi.dinero = Mi.dinero + n; Go.robos = (Go.robos or 0) + 1; Mi.guarda(); Go.suena 'ding'
  Go.aviso('Le quitas ' .. n .. ' €')
  if p.tipo == 'guardia' then P.delito(2) elseif P.nivel < 2 then P.delito(1) end
  Go.victima = nil
end
local function entra(l)
  local yo = G.yo
  Go.dentro, Go.atraco, Go.hecho, Go.victima = l, 0, false, nil
  Go.proxy = {x = l.px, y = l.py, vx = 3, vy = 0, est = 'dentro', a = math.atan2(-l.ny, -l.nx)}      -- para la ciudad sigo en la puerta (y «andando»: dentro no me detienen)
  yo.x, yo.y, yo.a, yo.vx, yo.vy = l.x0 + 7, l.y0 + 9.1, -pi / 2, 0, 0
  l.p.manos = nil
  Go.salto()
end
local function sale()
  local l, yo = Go.dentro, G.yo
  yo.x, yo.y, yo.vx, yo.vy = l.px + l.nx * .5, l.py + l.ny * .5, 0, 0
  yo.a = math.atan2(l.ny, l.nx)
  Go.dentro, Go.fuera, Go.pista = nil, false, nil
  Go.salto()
end
Go.sale = function() if Go.dentro then sale() end end
function Go.paso(dt, apie)
  local yo = G.yo
  Go.victima, Go.pista = nil, nil
  for _, l in ipairs(Go.locales) do l.cerrado = max(0, l.cerrado - dt) end
  local l = Go.dentro
  if l then
    if not apie then Go.dentro = nil return end
    if yo.y > l.y0 + 10.45 then sale() return end
    local t = l.t
    local d = sqrt((yo.x - l.x0 - t.punto[1]) ^ 2 + (yo.y - l.y0 - t.punto[2]) ^ 2)
    if Go.hecho then Go.pista = '¡Sal pitando, que viene la policía!'
    elseif l.cerrado > 0 then Go.pista = 'Aquí ya no queda nada: vuelve más tarde'
    elseif d < 1.9 then
      if Go.atraco == 0 then l.p.manos = true; l.p.dice = nil; G.dice(l.p, 'manos'); Go.suena 'fallo' end
      Go.atraco = Go.atraco + dt
      Go.pista = '¡Esto es un atraco! Aguanta junto al mostrador'
      if Go.atraco >= t.t then
        local n = t.botin[1] + rnd(t.botin[2] - t.botin[1])
        Mi.dinero = Mi.dinero + n; Mi.hechos.atracos = (Mi.hechos.atracos or 0) + 1; Mi.guarda()
        Go.hecho, l.cerrado = true, 240
        if P.nivel < t.nivel then P.delito(t.nivel - P.nivel) end
        Go.suena 'logro'; Go.aviso('Botín: ' .. n .. ' €')
      end
    else
      Go.atraco = max(0, Go.atraco - dt * .5)
      Go.pista = Go.atraco > 0 and '¡Vuelve al mostrador!' or 'Acércate al mostrador para atracar'
    end
    return
  end
  if not apie or yo.est ~= 'pie' then Go.fuera = true return end
  local junto = false
  for _, l in ipairs(Go.locales) do
    local d = (yo.x - l.px) ^ 2 + (yo.y - l.py) ^ 2
    if d < 1.3 ^ 2 then
      junto = true
      if l.cerrado > 0 then Go.pista = l.nombre .. ' cerrado tras el atraco'
      elseif Go.fuera then entra(l) return end
    end
  end
  if not junto then Go.fuera = true end
  local b = 2.1 ^ 2
  for _, p in ipairs(G.lista) do
    if not p.robado and not p.otro and not p.fijo and not p.jugador and (p.est == 'anda' or p.est == 'protesta') then
      local d = (p.x - yo.x) ^ 2 + (p.y - yo.y) ^ 2
      if d < b then b, Go.victima = d, p end
    end
  end
end
return Go
