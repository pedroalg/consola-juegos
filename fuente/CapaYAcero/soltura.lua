-- Soltura: moverse por el escenario sin pararse. Solo actúa en los niveles que ponen L.soltura = true.
--   p.wr     carrera por la pared del fondo (paneles L.runwalls = {{x, y, w, h}})
--   p.vrun   carrera hacia arriba por un muro, unos pasos, hasta agarrar el borde
--   p.bar    colgado de una soga (L.bars = {{x, y}}, la punta en reposo): la soga cede y se balancea con él, y SALTO lo lanza
--   p.tap    baja por un tapiz clavando la daga (L.tapices = {{x, y, w, h}}): lo rasga y frena la caída; SALTO lo suelta
--   vigas    sólidos con beam=true: se cruzan despacio, haciendo equilibrio
--   p.vault  brinco por encima de cajas y escalones bajos, sin pulsar nada
--   p.brio   movimientos enlazados (0 a 5): cada uno da un poco más de carrera; se pierde al pararse
local M = {}
local L = require 'level'
local E = require 'escena'
local S = require 'sfx'
local abs, min, max, sin, cos, pi = math.abs, math.min, math.max, math.sin, math.cos, math.pi
local HANG = 64                       -- de las manos a la cadera
M.WR_T, M.WR_V = 0.95, 480            -- cuánto dura y a qué velocidad va la carrera por la pared

M.ROPE = 210                          -- largo de cada soga, del amarre a la punta
-- dónde está ahora la punta de una soga (b.th = cuánto se ha apartado de la plomada)
function M.tip(b)
  local th = b.th or 0
  return b.x + M.ROPE*sin(th), b.y - M.ROPE + M.ROPE*cos(th)
end

function M.clear(p) p.wr, p.vrun, p.bar, p.vault, p.wrLast, p.tap = nil, nil, nil, nil, nil, nil end

-- cuenta un movimiento enlazado
function M.link(p, name)
  if not L.soltura then return end
  p.brio = min(5, (p.brio or 0) + 1); p.brioN = (p.brioN or 0) + 1; p.brioT = 0
  E.event('enlace', name, p.brioN)
end
function M.beam(p) return p.ground and p.support and p.support.beam end
function M.speed(p) return M.beam(p) and 0.56 or 1 + (p.brio or 0)*0.045 end

local function face(p, d) p.face = d; p.atk = nil; p.sliding = false; p.dashT = 0; p.parryT = 0 end

local function free(x, y, w, h, but)
  for _, s in ipairs(L.solids) do
    if s ~= but and not s.gone and not s.oneway and x < s.x+s.w and x+w > s.x and y < s.y+s.h and y+h > s.y then return false end
  end
  return true
end

-- un paso. H = {moveX, moveY, touching, dust}. Devuelve true si se ocupa él de Montiel en este paso
function M.step(p, I, dt, H)
  if not L.soltura then return end
  local mx = I.mx or 0
  if abs(mx) < 0.3 then mx = 0 else mx = mx > 0 and 1 or -1 end
  local cx = p.x + p.w/2
  p.barCD = max(0, (p.barCD or 0) - dt)
  -- las sogas sueltas se mecen solas hasta pararse; la que lleva a Montiel va con él
  for _, b in ipairs(L.bars or {}) do
    if not (p.bar and p.bar.b == b) and (b.th or b.om) then
      b.om = ((b.om or 0) - 16*sin(b.th or 0)*dt)*(1 - 0.9*dt)
      b.th = (b.th or 0) + b.om*dt
      if abs(b.th) < 0.004 and abs(b.om) < 0.02 then b.th, b.om = nil, nil end
    end
  end
  local sc = (p.sc or 1) + ((p.wr and 0.92 or 1) - (p.sc or 1))*min(1, dt*12)   -- en la pared está más al fondo: se ve algo menor
  p.sc = abs(sc - 1) > 0.004 and sc or nil
  if p.hurtT > 0 then M.clear(p); p.brio, p.brioN = 0, 0; return end
  -- el brío se pierde al quedarse parado en el suelo
  if p.ground and abs(p.vx) < 300 and not p.vault then
    p.brioT = (p.brioT or 0) + dt
    if p.brioT > 0.4 then p.brio, p.brioN = 0, 0 end
  else p.brioT = 0 end
  if p.ground then p.wrLast = nil; p.upUsed = false; p.barLast = nil; p.tapLast = nil end
  if M.beam(p) then p.brioT = 0 end                          -- en la viga va despacio, pero no pierde el hilo

  ---------------------------------------------------------------- brinco
  if p.vault then
    local v = p.vault
    v.t = v.t + dt
    local k = min(1, v.t/v.T)
    p.x = v.x0 + v.d*v.dist*k; p.y = v.y0 + (v.y1-v.y0)*sin(min(1, k*1.25)*pi/2)
    p.vx, p.vy = v.d*v.sp, 0; p.ground = false
    if k >= 1 then
      p.vault = nil; p.vy = -60; p.coyote = 0.1; p.jumps = 1; p.airDash = true
      if I.jumpP then p.buf = 0.13 end
      return
    end
    return true
  end
  if p.ground and mx ~= 0 and p.vx*mx > 240 and not p.atk and p.slideT <= 0 and p.dashT <= 0 and not I.jumpP then
    local feet = p.y + p.h
    for _, s in ipairs(L.solids) do
      local edge = mx > 0 and s.x - (p.x+p.w) or p.x - (s.x+s.w)
      if not s.gone and not s.oneway and edge > -2 and edge < 16 and s.y < feet-6 and s.y > feet-66 and s.y+s.h > feet-6 then
        if free(p.x + mx*(edge+20), s.y-p.h-2, p.w, p.h, s) then
          p.vault = {t=0, T=0.15, x0=p.x, y0=p.y, y1=s.y-p.h-1, d=mx, dist=edge+42, sp=max(430, abs(p.vx))}
          face(p, mx); S.play('jump', 0.3, 1.1); H.dust(cx, feet, 3, -mx); M.link(p, 'brinco')
          return true
        end
      end
    end
  end

  ---------------------------------------------------------------- barra
  if p.bar then
    local w = p.bar
    w.t = w.t + dt
    if I.jumpP then w.want = true end
    -- péndulo; empujando hacia un lado coge impulso
    w.om = w.om - 30*sin(w.a)*dt
    if mx ~= 0 and w.om*mx > 0 then w.om = w.om + mx*5*dt end
    w.om = max(-6.4, min(6.4, w.om*(1 - 0.35*dt)))
    w.a = w.a + w.om*dt
    w.turnT = max(0, (w.turnT or 0) - dt)
    if mx ~= 0 and mx ~= p.face and abs(w.a) < 0.5 and w.om*mx > 0 then p.face = mx; w.turnT = 0.28 end
    local e = max(0, 1 - w.t/0.09)                            -- las manos llegan a la barra en un suspiro, sin saltos de imagen
    local kk = min(1, w.t/0.16)
    w.b.th = w.th0*(1-kk) + 0.5*w.a*kk; w.b.om = 0.5*w.om    -- la soga cede: va la mitad de inclinada que el cuerpo
    local hx, hy = M.tip(w.b)
    p.x = hx - p.w/2 + w.ex*e; p.y = hy + 24 + w.ey*e; p.vx, p.vy = 0, 0; p.ground = false; p.support = nil; p.jumps = 1; p.airDash = true
    face(p, p.face)
    if I.down then p.bar = nil; p.barCD = 0.5; p.barLast = w.b; return end
    -- SALTO vale en cualquier momento: se suelta solo cuando el cuerpo va hacia delante
    local f = w.a*p.face
    if w.want and f > 0.3 and f < 1.5 then
      local good = max(0, 1 - abs(f-0.85)/0.55)              -- en lo alto del balanceo sale con más fuerza
      p.x = hx + HANG*sin(w.a) - p.w/2; p.y = hy + HANG*cos(w.a) - 40
      p.bar = nil; p.barCD = 0.18; p.barLast = w.b; p.buf = 0
      p.vx = p.face*(530 + 70*good); p.vy = -(770 + 90*good); p.lockT = 0.14; p.flipT = 0.38; p.airT = 0.1
      H.dust(hx, hy, 3, -p.face); S.play('jump', 0.45, 1.2); M.link(p, 'barra')
      I.jumpP = false; I.jump = true; p.holdUp = 0.3         -- el salto no se acorta por soltar el botón
      return
    end
    return true
  end
  if not p.ground and p.barCD <= 0 and L.bars and p.dashT <= 0 and not p.hang and not p.climb then
    for _, b in ipairs(L.bars) do
      local lim = b == p.barLast and p.vy < 0
      local bx, by = M.tip(b)
      if not lim and abs(bx-cx) < 34 and by-p.y > -76 and by-p.y < 66 and p.vy > -620 then
        local d = abs(p.vx) > 60 and (p.vx > 0 and 1 or -1) or p.face
        M.clear(p); face(p, d)
        p.bar = {b=b, a=-d*0.35, om=d*max(5.2, min(6.3, abs(p.vx)/80)), t=0, ex=cx-bx, ey=p.y-by-24, th0=b.th or 0}
        p.flipT = 0; p.kickT = 0; p.holdUp = 0
        S.play('rope', 0.5, 1.4); H.dust(bx, by, 2, d); E.event('barra', b)
        return true
      end
    end
  end

  ---------------------------------------------------------------- carrera por la pared del fondo
  local function panel(z) return cx > z.x and cx < z.x+z.w and p.y+45 > z.y and p.y+45 < z.y+z.h end
  if p.wr then
    local w = p.wr
    w.t = w.t + dt
    local k = w.t/M.WR_T
    if I.jumpP then
      p.wr = nil; p.vx = w.d*560; p.vy = -840; p.lockT = 0.14; p.jumps = 1; p.airDash = true; p.buf = 0; p.flipT = 0.38; p.holdUp = 0.3
      H.dust(cx, p.y+p.h-8, 5, -w.d); S.play('jump', 0.45, 1.15); I.jumpP = false; M.link(p, 'pared')
      return
    end
    p.vx = w.d*M.WR_V; p.vy = -190 + 430*k
    face(p, w.d); p.jumps = 1; p.airDash = true
    H.moveX(p, p.vx*dt); H.moveY(p, p.vy*dt)
    local ph0 = p.runPh
    p.runPh = p.runPh + M.WR_V*dt/24
    if math.floor(p.runPh/pi) ~= math.floor(ph0/pi) then S.play('step', 0.3, 1.1); H.dust(p.x+p.w/2-w.d*6, p.y+p.h-10, 2, -w.d) end
    cx = p.x + p.w/2
    if k >= 1 or mx ~= w.d or not panel(w.z) or p.ground or H.touching(p, w.d) then
      p.wr = nil; if p.vy < 0 then p.vy = 0 end
      return
    end
    return true
  end
  if not p.ground and L.runwalls and mx ~= 0 and p.vx*mx > 220 and p.vy > -560 and p.vy < 1000 and (p.airT or 0) > 0.05 and p.dashT <= 0
    and not p.hang and not p.climb and not p.vrun and not p.atk then
    for _, z in ipairs(L.runwalls) do
      if z ~= p.wrLast and panel(z) then
        p.wr = {z=z, t=0, d=mx}; p.wrLast = z; p.upUsed = false; p.flipT = 0; p.barLast = nil
        face(p, mx); S.play('land', 0.3, 1.5); H.dust(cx, p.y+p.h-8, 4, -mx); E.event('pared', z)
        return true
      end
    end
  end

  ---------------------------------------------------------------- tapiz
  if p.tap then
    local w = p.tap
    local z = w.z
    w.t = w.t + dt
    if I.jumpP then
      local d = mx ~= 0 and mx or p.face
      p.tap = nil; p.tapLast = z; p.vx = d*470; p.vy = -760; p.lockT = 0.12; p.jumps = 1; p.airDash = true; p.buf = 0; p.holdUp = 0.25; p.flipT = 0.38
      face(p, d); S.play('jump', 0.45, 1.15); M.link(p, 'tapiz'); I.jumpP = false
      return
    end
    p.vx = 0; p.vy = min(330, 120 + w.t*700); face(p, p.face); p.jumps = 1; p.airDash = true
    p.x = p.x + (z.x + z.w/2 - p.w/2 - p.x)*min(1, dt*10)
    H.moveY(p, p.vy*dt)
    z.tear = z.tear or {p.y - 8, p.y - 8}; z.tear[2] = max(z.tear[2], p.y - 8)
    if math.random() < dt*26 then H.dust(p.x + p.w/2, p.y - 6, 1, 0) end
    if p.ground or p.y - 8 > z.y + z.h then p.tap = nil; p.tapLast = z; M.link(p, 'tapiz'); return end
    return true
  end
  if not p.ground and L.tapices and p.vy > 120 and p.dashT <= 0 and not p.hang and not p.climb then
    for _, z in ipairs(L.tapices) do
      if z ~= p.tapLast and cx > z.x and cx < z.x+z.w and p.y > z.y + 10 and p.y < z.y + z.h - 90 then
        M.clear(p); p.tap = {z=z, t=0}; z.tear = nil; p.flipT = 0; p.atk = nil
        S.play('rope', 0.6, 0.7); E.event('tapiz', z)
        return true
      end
    end
  end

  ---------------------------------------------------------------- carrera hacia arriba
  if p.vrun then
    local w = p.vrun
    w.t = w.t + dt
    if I.jumpP then p.vrun = nil; p.wallT = 0.11; p.wallDir = w.d; p.wjX = nil; M.link(p, 'muro'); return end
    p.vy = -620*(1 - 0.55*min(1, w.t/0.3)); p.vx = 0; face(p, w.d)
    H.moveY(p, p.vy*dt)
    local ph0 = p.runPh
    p.runPh = p.runPh + 480*dt/20
    if math.floor(p.runPh/pi) ~= math.floor(ph0/pi) then S.play('step', 0.3, 1.2); H.dust(p.x+(w.d > 0 and p.w or 0), p.y+p.h-6, 2, -w.d) end
    if w.t >= 0.3 or mx ~= w.d or not H.touching(p, w.d) then p.vrun = nil; if w.t >= 0.3 then M.link(p, 'muro') end; p.vy = max(p.vy, -200); return end
    return true
  end
  if not p.ground and mx ~= 0 and not p.upUsed and p.vy > -520 and p.vy < 260 and (p.airT or 0) > 0.05 and not p.hang and not p.climb and p.dashT <= 0 and H.touching(p, mx) then
    p.vrun = {t=0, d=mx}; p.upUsed = true; p.flipT = 0; face(p, mx); S.play('land', 0.25, 1.6)
    return true
  end
end

---------------------------------------------------------------- posturas (las pide art.lua). set(P, {...}) y gait(P, fase, velocidad)
function M.pose(e, P, set, gait, t)
  if e.bar then
    -- las dos manos en la soga; el cuerpo va detrás y las piernas se recogen al pasar por abajo
    local f = e.bar.a*e.face
    local k = max(-1, min(1, e.bar.om*e.face/6))
    local tu = (e.bar.turnT or 0)/0.28                          -- al darse la vuelta suelta una mano y gira colgado de la otra
    set(P, {rot=-f, pv=114, hy=-50, lean=0.05 - 0.14*k, bend=0.1 - 0.2*k, head=-0.2 + 0.25*f, f1x=9 + 12*k, f1y=-10 - 12*max(0, k), f2x=-4 + 10*k, f2y=-5 - 4*max(0, k), f1a=0.5, f2a=0.7,
      hx=-9, armA=-1.2, swA=-1.2, armL=29, ox=3 - 30*tu, oy=-109 + 62*tu, rate=60, tw=1.2*tu, noW=true, exact=true})
    return true
  elseif e.wr then
    -- corre por la pared del fondo como por el suelo, a zancada larga y echado hacia delante; la sombra y el polvo dicen que la pisa
    gait(P, e.runPh, 540)
    P.rot = 0.16; P.pv = 30; P.lean = P.lean + 0.1; P.hy = P.hy - 3; P.rate = 60
    return true
  elseif e.vrun then
    gait(P, e.runPh, 380)
    P.rot = -0.95; P.pv = 34; P.hx = (P.hx or 0) - 12; P.f1x = P.f1x*0.8 - 12; P.f2x = P.f2x*0.8 - 12; P.lean = 0.3; P.bend = 0.12; P.head = -0.1; P.armA = 0.5 + sin(e.runPh)*0.5; P.armL = 24; P.swA = 0.5; P.ox = 20 - 8*sin(e.runPh); P.oy = -78 - 10*sin(e.runPh)
    P.noW = true; P.rate = 60; P.tw = cos(e.runPh)*0.8
    return true
  elseif e.tap then
    -- colgado de la daga clavada en el tapiz: el brazo arriba, el cuerpo a plomo y las piernas buscando la tela
    local sw = sin(t*9)
    set(P, {hy=-50, lean=-0.06 + sw*0.03, bend=0.06, head=-0.3, f1x=10 + sw*3, f1y=-14, f2x=-6 - sw*3, f2y=-4, f1a=0.5, f2a=0.7, armA=-1.45, swA=1.5, armL=28, ox=12, oy=-70 + sw*3, rate=45, tw=0.3})
    return true
  elseif e.ground and e.support and e.support.beam then
    -- en la viga: pasos cortos, brazos abiertos y el cuerpo corrigiendo a cada lado
    local spd = abs(e.vx)
    local wob = sin(t*5.2)*0.07 + sin(t*8.1)*0.03
    if spd > 30 then gait(P, e.runPh, spd) else set(P, {f1x=9, f2x=-9, hy=-46}) end
    P.lean = wob; P.bend = -wob*0.6; P.head = wob*0.8; P.armA = 0.05 - wob*3; P.armL = 27; P.swA = -0.1 - wob*3; P.ox = -27; P.oy = -74 + wob*90; P.tw = 0; P.rate = 30
    return true
  elseif e.vault then
    -- una mano en la caja y las piernas pasan de lado
    local k = min(1, e.vault.t/e.vault.T)
    set(P, {hy=-44, lean=0.6 - 0.2*k, bend=0.2, head=-0.35, f1x=16 + 16*k, f1y=-24 - 8*sin(k*pi), f2x=-20 + 26*k, f2y=-26 - 10*sin(k*pi), f1a=-0.2, f2a=0.8, armA=2.1, armL=20, swA=2.7, ox=20 - 26*k, oy=-18, tw=0.9, rate=70})
    return true
  end
end
return M
