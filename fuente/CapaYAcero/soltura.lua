-- Soltura: moverse por el escenario sin pararse. Solo actúa en los niveles que ponen L.soltura = true.
--   p.wr     carrera por la pared del fondo (paneles L.runwalls = {{x, y, w, h}})
--   p.vrun   carrera hacia arriba por un muro, unos pasos, hasta agarrar el borde
--   p.bar    colgado de una barra (L.bars = {{x, y}}): se balancea solo y SALTO lo lanza
--   p.vault  brinco por encima de cajas y escalones bajos, sin pulsar nada
--   p.brio   movimientos enlazados (0 a 5): cada uno da un poco más de carrera; se pierde al pararse
local M = {}
local L = require 'level'
local E = require 'escena'
local S = require 'sfx'
local abs, min, max, sin, cos, pi = math.abs, math.min, math.max, math.sin, math.cos, math.pi
local HANG = 64                       -- de las manos a la cadera
M.WR_T, M.WR_V = 0.95, 480            -- cuánto dura y a qué velocidad va la carrera por la pared

function M.clear(p) p.wr, p.vrun, p.bar, p.vault = nil, nil, nil, nil end

-- cuenta un movimiento enlazado
function M.link(p, name)
  if not L.soltura then return end
  p.brio = min(5, (p.brio or 0) + 1); p.brioN = (p.brioN or 0) + 1; p.brioT = 0
  E.event('enlace', name, p.brioN)
end
function M.speed(p) return 1 + (p.brio or 0)*0.045 end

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
  if p.hurtT > 0 then M.clear(p); p.brio, p.brioN = 0, 0; return end
  -- el brío se pierde al quedarse parado en el suelo
  if p.ground and abs(p.vx) < 300 and not p.vault then
    p.brioT = (p.brioT or 0) + dt
    if p.brioT > 0.4 then p.brio, p.brioN = 0, 0 end
  else p.brioT = 0 end
  if p.ground then p.wrLast = nil; p.upUsed = false; p.barLast = nil end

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
    if mx ~= 0 and mx ~= p.face and abs(w.a) < 0.5 and w.om*mx > 0 then p.face = mx end
    local e = max(0, 1 - w.t/0.09)                            -- las manos llegan a la barra en un suspiro, sin saltos de imagen
    p.x = w.b.x - p.w/2 + w.ex*e; p.y = w.b.y + 24 + w.ey*e; p.vx, p.vy = 0, 0; p.ground = false; p.support = nil; p.jumps = 1; p.airDash = true
    face(p, p.face)
    if I.down then p.bar = nil; p.barCD = 0.5; p.barLast = w.b; return end
    -- SALTO vale en cualquier momento: se suelta solo cuando el cuerpo va hacia delante
    local f = w.a*p.face
    if w.want and f > 0.3 and f < 1.5 then
      local good = max(0, 1 - abs(f-0.85)/0.55)              -- en lo alto del balanceo sale con más fuerza
      p.x = w.b.x + HANG*sin(w.a) - p.w/2; p.y = w.b.y + HANG*cos(w.a) - 40
      p.bar = nil; p.barCD = 0.18; p.barLast = w.b; p.buf = 0
      p.vx = p.face*(530 + 70*good); p.vy = -(770 + 90*good); p.lockT = 0.14; p.flipT = 0.38; p.airT = 0.1
      H.dust(w.b.x, w.b.y, 3, -p.face); S.play('jump', 0.45, 1.2); M.link(p, 'barra')
      I.jumpP = false; I.jump = true; p.holdUp = 0.3         -- el salto no se acorta por soltar el botón
      return
    end
    return true
  end
  if not p.ground and p.barCD <= 0 and L.bars and p.dashT <= 0 and not p.hang and not p.climb then
    for _, b in ipairs(L.bars) do
      local lim = b == p.barLast and p.vy < 0
      if not lim and abs(b.x-cx) < 34 and b.y-p.y > -76 and b.y-p.y < 66 and p.vy > -620 then
        local d = abs(p.vx) > 60 and (p.vx > 0 and 1 or -1) or p.face
        M.clear(p); face(p, d)
        p.bar = {b=b, a=-d*0.35, om=d*max(5.2, min(6.3, abs(p.vx)/80)), t=0, ex=cx-b.x, ey=p.y-b.y-24}
        p.flipT = 0; p.kickT = 0; p.holdUp = 0
        S.play('rope', 0.5, 1.4); H.dust(b.x, b.y, 2, d); E.event('barra', b)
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
      p.wr = nil; p.vx = w.d*560; p.vy = -840; p.lockT = 0.14; p.jumps = 1; p.airDash = true; p.buf = 0; p.kickT = 0.15; p.holdUp = 0.3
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
    -- las dos manos en la barra; el cuerpo va detrás y las piernas se recogen al pasar por abajo
    local f = e.bar.a*e.face
    local k = max(-1, min(1, e.bar.om*e.face/6))
    set(P, {rot=-f, pv=114, hy=-50, lean=0.05 - 0.14*k, bend=0.1 - 0.2*k, head=-0.2 + 0.25*f, f1x=9 + 12*k, f1y=-10 - 12*max(0, k), f2x=-4 + 10*k, f2y=-5 - 4*max(0, k), f1a=0.5, f2a=0.7,
      hx=-9, armA=-1.2, swA=-1.2, armL=29, ox=3, oy=-109, rate=60, tw=0, noW=true, exact=true})
    return true
  elseif e.wr then
    -- pisa la pared del fondo: el cuerpo se echa hacia fuera y una mano va rozando la piedra
    gait(P, e.runPh, 430)
    P.rot = -0.5; P.pv = 30; P.lean = 0.24; P.bend = 0.08; P.head = 0.05; P.hy = P.hy - 2; P.tw = -cos(e.runPh)*1.1
    P.armA = 1.9 + cos(e.runPh)*0.3; P.armL = 23; P.swA = 2.7; P.ox = 27; P.oy = -82 + 3*sin(e.runPh); P.rate = 60; P.sq = 0.03
    return true
  elseif e.vrun then
    gait(P, e.runPh, 380)
    P.rot = -0.95; P.pv = 34; P.hx = (P.hx or 0) - 12; P.f1x = P.f1x*0.8 - 12; P.f2x = P.f2x*0.8 - 12; P.lean = 0.3; P.bend = 0.12; P.head = -0.1; P.armA = 0.5 + sin(e.runPh)*0.5; P.armL = 24; P.swA = 0.5; P.ox = 20 - 8*sin(e.runPh); P.oy = -78 - 10*sin(e.runPh)
    P.noW = true; P.rate = 60; P.tw = cos(e.runPh)*0.8
    return true
  elseif e.vault then
    -- una mano en la caja y las piernas pasan de lado
    local k = min(1, e.vault.t/e.vault.T)
    set(P, {hy=-44, lean=0.6 - 0.2*k, bend=0.2, head=-0.35, f1x=16 + 16*k, f1y=-24 - 8*sin(k*pi), f2x=-20 + 26*k, f2y=-26 - 10*sin(k*pi), f1a=-0.2, f2a=0.8, armA=2.1, armL=20, swA=2.7, ox=20 - 26*k, oy=-18, tw=0.9, rate=70})
    return true
  end
end
return M
