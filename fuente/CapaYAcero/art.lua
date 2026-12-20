-- Todo el arte se dibuja por código: cielo de atardecer, la Villa en capas, y espadachines articulados.
local A = {}
local L = require 'level'
local lg
local sin, cos, pi, abs, min, max, floor, sqrt = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor, math.sqrt

local function hash(a, b, c) local n = sin(a*127.1 + (b or 0)*311.7 + (c or 0)*74.7)*43758.5453; return n - floor(n) end
local function lcg(seed) local s = seed; return function() s = (s*16807) % 2147483647; return s/2147483647 end end
local function clamp01(v) return max(0, min(1, v)) end
local T = 0 -- tiempo de la escena, para parpadeos

---------------------------------------------------------------- paletas
local RIM = {1, 0.55, 0.3, 0.9}
local PAL = {
  hero  = {body={0.15,0.10,0.15}, breeches={0.12,0.08,0.12}, boots={0.13,0.075,0.06}, leather={0.2,0.12,0.08}, hat={0.09,0.06,0.1},
           skin={0.84,0.62,0.48}, cape={0.66,0.10,0.14}, capeHi={0.95,0.34,0.26}, feather={0.97,0.93,0.85}, sash={0.78,0.16,0.18},
           steel={0.93,0.96,1}, gold={0.9,0.68,0.26}, hair={0.1,0.06,0.06}},
  guard = {body={0.2,0.25,0.34}, breeches={0.26,0.13,0.12}, boots={0.11,0.08,0.08}, leather={0.24,0.16,0.1}, hat={0.1,0.1,0.1},
           skin={0.8,0.6,0.47}, sash={0.82,0.66,0.2}, steel={0.85,0.88,0.95}, gold={0.62,0.52,0.32}, helmet={0.52,0.57,0.68}, hair={0.12,0.08,0.06}},
  elite = {body={0.075,0.075,0.105}, breeches={0.06,0.06,0.085}, boots={0.045,0.04,0.055}, leather={0.14,0.1,0.09}, hat={0.05,0.05,0.07},
           skin={0.78,0.6,0.5}, cape={0.16,0.19,0.33}, capeHi={0.4,0.47,0.68}, feather={0.75,0.12,0.12}, sash={0.85,0.68,0.2},
           steel={0.9,0.92,1}, gold={0.85,0.65,0.25}, hair={0.82,0.8,0.78}},
}


---------------------------------------------------------------- poses
local HIP, THIGH, SHIN, TORSO = 50, 25, 25, 29

local function ik(ax, ay, bx, by, l1, l2, bend)
  local dx, dy = bx-ax, by-ay
  local d = sqrt(dx*dx+dy*dy)
  local m = l1+l2-0.05
  if d > m then bx = ax+dx/d*m; by = ay+dy/d*m; dx, dy = bx-ax, by-ay; d = m end
  if d < 1 then d = 1; dx, dy = 0, 1 end
  local a = (l1*l1 - l2*l2 + d*d)/(2*d)
  local h = sqrt(max(0, l1*l1 - a*a))
  return ax + dx/d*a - dy/d*h*bend, ay + dy/d*a + dx/d*h*bend, bx, by
end

local function runLegs(P, ph, amp, lift)
  -- el pie apoya plano mientras va hacia atrás y se recoge al volver hacia delante
  local s1, s2 = -sin(ph), sin(ph)
  P.f1x = cos(ph)*amp;     P.f1y = -max(0, s1)^0.8*lift - max(0, -cos(ph))*max(0, s1)*6
  P.f2x = -cos(ph)*amp;    P.f2y = -max(0, s2)^0.8*lift - max(0, cos(ph))*max(0, s2)*6
  P.hy = -HIP + 1.5 - cos(ph*2)*2.2
end

-- postura objetivo según el estado; A.animate se acerca a ella con suavidad
function A.target(e)
  local P = {hx=0, hy=-HIP, lean=0.03, head=0, f1x=10, f1y=0, f2x=-9, f2y=0, armA=1.25, armL=24, swA=0.85, ox=-8, oy=-50, rot=0, rate=13}
  local t = e.animT or 0
  if e.kind == 'hero' then
    if e.dead then
      P.rot = -min(1, (1.3-e.deadT)/0.45)*1.45; P.lean = -0.2; P.armA = 2.4; P.swA = 2.7; P.f1x = 16; P.f1y = -8; P.rate = 40
    elseif e.hurtT > 0 then
      P.lean = -0.35; P.head = -0.25; P.armA = -0.7; P.swA = -1.1; P.f1x = 17; P.f1y = -10; P.f2x = -12; P.f2y = -2; P.ox = -20; P.oy = -76; P.rate = 40
    elseif e.dashT > 0 then
      P.hy = -36; P.lean = 1.08; P.head = -0.5; P.f1x = -4; P.f1y = -2; P.f2x = -38; P.f2y = -10
      P.armA = 0.02; P.armL = 28; P.swA = 0; P.ox = -20; P.oy = -38; P.thrust = 1; P.rate = 55
    elseif e.parryT > 0 then
      P.lean = -0.07; P.hy = -47; P.f1x = 18; P.f2x = -15; P.armA = -0.35; P.armL = 24; P.swA = -1.5; P.ox = -14; P.oy = -50
      P.guard = true; P.rate = 50
    elseif e.atk then
      local a = e.atk
      local k = min(1, a.t/(a.dur*0.5)); k = 1-(1-k)^3
      local fade = 1 - max(0, (a.t-a.dur*0.5)/(a.dur*0.5))
      P.hy = -47
      if a.n == 1 then
        P.swA = -2.3 + k*3.3; P.armA = P.swA*0.7; P.armL = 26; P.lean = 0.1+0.2*k; P.f1x = 19; P.f2x = -17
        P.trail = {from=-2.3, to=P.swA, fade=fade}
      elseif a.n == 2 then
        P.swA = 1.3 - k*3.3; P.armA = P.swA*0.7; P.armL = 26; P.lean = 0.2-0.08*k; P.f1x = 23; P.f2x = -17
        P.trail = {from=1.3, to=P.swA, fade=fade}
      elseif a.n == 3 then
        P.swA = 0; P.armA = -0.05; P.armL = 10+19*k; P.lean = 0.25+0.32*k; P.hy = -41; P.f1x = 17+20*k; P.f2x = -27
        P.head = -0.2*k; P.thrust = fade*k
      else
        P.swA = -2.8 + k*5.2; P.armA = P.swA*0.75; P.armL = 26; P.lean = 0.3; P.hy = -HIP
        P.f1x = 12; P.f1y = -28; P.f2x = -14; P.f2y = -12
        P.trail = {from=-2.8, to=P.swA, fade=fade}
      end
      P.ox = -17; P.oy = -64; P.rate = 50; P.exact = true
    elseif e.sliding then
      P.lean = -0.1; P.f1x = 13; P.f1y = -10; P.f2x = 12; P.f2y = -42; P.armA = 2.0; P.swA = 2.3; P.ox = 16; P.oy = -90; P.rate = 22
    elseif not e.ground then
      -- del impulso a la caída, de forma continua según la velocidad vertical
      local k = clamp01((e.vy+350)/900)
      local function mix(a, b) return a + (b-a)*k end
      P.lean = mix(0.18, 0.0); P.head = mix(-0.1, 0.12)
      P.f1x = mix(13, 14); P.f1y = mix(-32, -12); P.f2x = mix(-13, -13); P.f2y = mix(-6, -3)
      P.armA = mix(2.2, 3.6); P.swA = mix(2.3, 4.2); P.ox = mix(14, 17); P.oy = mix(-80, -94); P.rate = 16
    elseif abs(e.vx) > 40 then
      local k = clamp01(abs(e.vx)/430)
      runLegs(P, e.runPh, 14+10*k, 10+9*k)
      P.lean = 0.08 + 0.2*k; P.head = -0.1*k
      P.armA = 2.25 + sin(e.runPh)*0.2; P.swA = 2.78 + sin(e.runPh)*0.06
      P.ox = 5 + cos(e.runPh)*13; P.oy = -57 - abs(cos(e.runPh))*3; P.rate = 34
    else
      P.hy = -HIP + sin(t*2.1)*0.9; P.lean = 0.03 + sin(t*1.05)*0.012; P.swA = 0.85 + sin(t*2.1)*0.02
      P.oy = -50 + sin(t*2.1)*0.7
    end
    if e.landT and e.landT > 0 and e.ground then P.hy = P.hy + 11*(e.landT/0.13); P.lean = P.lean + 0.1 end
  else
    local st = e.state
    if st == 'dead' then
      P.rot = -min(1, e.t/0.4)*1.5; P.lean = -0.2; P.armA = 2.4; P.swA = 2.8; P.f1x = 16; P.f1y = -8; P.rate = 40
    elseif st == 'hurt' then
      P.lean = -0.35; P.head = -0.25; P.armA = -0.7; P.swA = -1.1; P.f1x = 17; P.f1y = -10; P.f2x = -12; P.ox = -20; P.oy = -76; P.rate = 40
    elseif st == 'stun' then
      P.lean = -0.22 + sin(t*9)*0.05; P.head = 0.3; P.armA = 1.5; P.swA = 1.45; P.ox = -17; P.oy = -44; P.stars = true; P.hy = -46; P.rate = 20
    elseif st == 'windup' then
      local k = min(1, e.t/(e.wind or 0.5))
      P.lean = -0.12*k; P.armA = -2.0*k; P.swA = 0.2 - 2.7*k + sin(t*40)*0.03; P.armL = 25; P.f1x = 16; P.f2x = -16; P.hy = -48
      P.glint = k; P.rate = 40
    elseif st == 'strike' or st == 'recover' then
      local k = st == 'strike' and min(1, e.t/0.08) or max(0, 1-e.t/0.3)
      P.swA = 0; P.armA = -0.05; P.armL = 11+18*k; P.lean = 0.1+0.4*k; P.hy = -HIP+8*k; P.f1x = 15+20*k; P.f2x = -15-11*k
      P.thrust = st == 'strike' and max(0, 1-e.t/0.2) or 0; P.rate = 50; P.exact = st == 'strike'
    elseif abs(e.vx) > 20 then
      local chase = st == 'chase'
      runLegs(P, e.runPh, chase and 21 or 12, chase and 15 or 8)
      P.lean = chase and 0.2 or 0.05
      P.armA = 0.45; P.swA = -0.25 + sin(e.runPh)*0.05; P.armL = 23; P.ox = -6 + cos(e.runPh)*8; P.oy = -54; P.rate = 30
    else
      P.hy = -HIP + sin(t*2.2)*0.9; P.armA = 0.45; P.swA = -0.3 + sin(t*2.2)*0.03; P.armL = 23
    end
  end
  return P
end

local NUM = {'hx', 'hy', 'lean', 'head', 'f1x', 'f1y', 'f2x', 'f2y', 'armL', 'ox', 'oy', 'rot'}
function A.animate(e, dt)
  local Tg = A.target(e)
  local P = e.P
  if not P then e.P = Tg; return end
  local k = 1 - math.exp(-Tg.rate*min(dt, 1/20))
  local N = {}
  for _, key in ipairs(NUM) do N[key] = P[key] + (Tg[key]-P[key])*k end
  for _, key in ipairs{'armA', 'swA'} do
    if Tg.exact then N[key] = Tg[key]
    else
      local d = (Tg[key]-P[key]+pi) % (2*pi) - pi -- por el camino corto: la espada arma el golpe por detrás
      N[key] = P[key] + d*k
    end
  end
  N.trail, N.thrust, N.glint, N.guard, N.stars, N.rate = Tg.trail, Tg.thrust, Tg.glint, Tg.guard, Tg.stars, Tg.rate
  e.P = N -- tabla nueva en cada fotograma: las imágenes fantasma conservan la suya
end
function A.pose(e) return e.P or A.target(e) end

---------------------------------------------------------------- capa (cuerda de Verlet)
local CAPE_N, CAPE_SEG = 8, 9.5
local function capeAnchor(e, P)
  local sc = e.kind == 'elite' and 1.08 or 1
  local ux, uy = sin(P.lean), -cos(P.lean)
  local lx = P.hx + ux*(TORSO-2) - cos(P.lean)*6
  local ly = P.hy + uy*(TORSO-2) - sin(P.lean)*6
  return e.x+e.w/2 + e.face*sc*lx, e.y+e.h + sc*ly
end

function A.updateCape(e, dt, t)
  local P = A.pose(e)
  local ax, ay = capeAnchor(e, P)
  local c = e.cape
  if not c then
    c = {}
    for i = 1, CAPE_N do c[i] = {x=ax, y=ay+(i-1)*CAPE_SEG, px=ax, py=ay+(i-1)*CAPE_SEG} end
    e.cape = c
  end
  dt = min(dt, 1/30)
  local floorY = e.ground and (e.y+e.h-2) or 1e9
  for i = 2, CAPE_N do
    local pt = c[i]
    local vx, vy = (pt.x-pt.px)*0.9, (pt.y-pt.py)*0.9
    pt.px, pt.py = pt.x, pt.y
    local wind = -e.face*260 + sin(t*5.5 + i*0.9)*420
    pt.x = pt.x + vx + wind*dt*dt
    pt.y = pt.y + vy + 1500*dt*dt
  end
  c[1].x, c[1].y = ax, ay
  for _ = 1, 3 do
    for i = 2, CAPE_N do
      local a, b = c[i-1], c[i]
      local dx, dy = b.x-a.x, b.y-a.y
      local d = sqrt(dx*dx+dy*dy)
      if d < 0.001 then d = 0.001; dy = 0.001 end
      b.x = a.x + dx/d*CAPE_SEG; b.y = a.y + dy/d*CAPE_SEG
      if b.y > floorY then b.y = floorY end
    end
  end
end

local function drawCape(e, pal, alpha)
  local c = e.cape
  if not c then return end
  local L1x, L1y, R1x, R1y = {}, {}, {}, {}
  for i = 1, CAPE_N do
    local a, b = c[max(1, i-1)], c[min(CAPE_N, i+1)]
    local dx, dy = b.x-a.x, b.y-a.y
    local d = sqrt(dx*dx+dy*dy); if d < 0.001 then d = 1; dx, dy = 0, 1 end
    local nx, ny = -dy/d, dx/d
    local hw = 5 + (i-1)*1.9
    L1x[i], L1y[i] = c[i].x+nx*hw, c[i].y+ny*hw
    R1x[i], R1y[i] = c[i].x-nx*hw, c[i].y-ny*hw
  end
  for i = 1, CAPE_N-1 do
    lg.setColor(pal.cape[1], pal.cape[2], pal.cape[3], alpha)
    lg.polygon('fill', L1x[i], L1y[i], L1x[i+1], L1y[i+1], R1x[i+1], R1y[i+1], R1x[i], R1y[i])
    -- pliegue en sombra por el centro
    lg.setColor(pal.cape[1]*0.55, pal.cape[2]*0.55, pal.cape[3]*0.55, alpha*0.8)
    lg.polygon('fill', c[i].x, c[i].y, c[i+1].x, c[i+1].y, (c[i+1].x+L1x[i+1])/2, (c[i+1].y+L1y[i+1])/2, (c[i].x+L1x[i])/2, (c[i].y+L1y[i])/2)
  end
  lg.setColor(pal.capeHi[1], pal.capeHi[2], pal.capeHi[3], alpha*0.9)
  lg.setLineWidth(1.8)
  local Sx, Sy = R1x, R1y
  if L1x[CAPE_N] > R1x[CAPE_N] then Sx, Sy = L1x, L1y end
  local pts = {}
  for i = 1, CAPE_N do pts[#pts+1] = Sx[i]; pts[#pts+1] = Sy[i] end
  lg.line(pts)
  lg.line(L1x[CAPE_N], L1y[CAPE_N], R1x[CAPE_N], R1y[CAPE_N])
end

---------------------------------------------------------------- espadachines
-- miembro que se afina de un extremo al otro, con las articulaciones redondeadas
local function taper(x1, y1, x2, y2, w1, w2)
  local dx, dy = x2-x1, y2-y1
  local d = sqrt(dx*dx+dy*dy)
  lg.circle('fill', x1, y1, w1/2)
  if d < 0.05 then return end
  local nx, ny = -dy/d*0.5, dx/d*0.5
  lg.polygon('fill', x1+nx*w1, y1+ny*w1, x2+nx*w2, y2+ny*w2, x2-nx*w2, y2-ny*w2, x1-nx*w1, y1-ny*w1)
  lg.circle('fill', x2, y2, w2/2)
end

-- mode: nil normal, 'rim' contraluz, 'flat' color plano (fantasmas y destellos)
local function body(e, P, pal, mode, flat)
  local function col(c, m, a)
    if mode then lg.setColor(flat) else m = m or 1; lg.setColor(c[1]*m, c[2]*m, c[3]*m, a or 1) end
  end
  local t = e.animT or 0
  local ux, uy = sin(P.lean), -cos(P.lean)
  local px, py = cos(P.lean), sin(P.lean)
  local hx, hy = P.hx, P.hy
  local function at(up, fwd) return hx+ux*up+px*fwd, hy+uy*up+py*fwd end
  local shx, shy = at(TORSO, 0)
  local hero, elite, guard = e.kind == 'hero', e.kind == 'elite', e.kind == 'guard'
  local detail = not mode

  -- brazo de atrás
  local bsx, bsy = at(TORSO-2, -5)
  local ex, ey, ox, oy = ik(bsx, bsy, P.ox, P.oy, 15, 14, 1)
  col(pal.body, 0.72); taper(bsx, bsy, ex, ey, 6.8, 5.6); taper(ex, ey, ox, oy, 5.6, 4.4)
  col(pal.leather, 0.8); taper(ex+(ox-ex)*0.62, ey+(oy-ey)*0.62, ox, oy, 5.8, 5); lg.circle('fill', ox, oy, 3)

  -- vaina vacía colgando del tahalí
  if mode ~= 'rim' then
    local vx, vy = at(4, -5)
    col(pal.leather, 0.7); lg.setLineWidth(3)
    lg.line(vx, vy, vx-px*26-ux*24+2, vy-py*26-uy*24+3)
  end

  local function leg(i, m)
    local fx, fy = (i == 1 and P.f1x or P.f2x), (i == 1 and P.f1y or P.f2y) - 4
    local lx, ly = hx + (i == 1 and 2.5 or -2.5), hy
    local kx, ky, ax, ay = ik(lx, ly, fx, fy, THIGH, SHIN, -1)
    col(pal.breeches, m); taper(lx, ly, kx, ky, 11.5, 8.2)             -- gregüescos
    col(pal.boots, m); taper(kx, ky, ax, ay, 7.6, 5.4)                 -- caña de la bota
    local cx, cy = kx+(ax-kx)*0.3, ky+(ay-ky)*0.3
    taper(kx, ky, cx, cy, 10.5, 9.4)                                   -- vuelta de la bota
    -- pie: plano en el suelo, de puntillas al levantarlo
    local lift = clamp01((-fy-5)/12)
    local a = lift*0.75
    local c, s = cos(a), sin(a)
    local function fp(x, y) return ax + x*c - y*s, ay + x*s + y*c end
    local x1, y1 = fp(-3.6, 4); local x2, y2 = fp(10, 4); local x3, y3 = fp(8.5, 1); local x4, y4 = fp(2, -2.4); local x5, y5 = fp(-3.6, -1.5)
    lg.polygon('fill', x1, y1, x2, y2, x3, y3, x4, y4, x5, y5)
    if detail then
      col(pal.boots, m*1.7); lg.setLineWidth(1.2)
      local nx, ny = -(cy-ky), cx-kx; local d = sqrt(nx*nx+ny*ny)+0.001
      lg.line(kx+nx/d*5, ky+ny/d*5, kx-nx/d*5, ky-ny/d*5)
    end
  end
  leg(2, 0.7)

  -- capa sobre los hombros
  if pal.cape and mode ~= 'rim' then
    col(pal.cape, 0.9)
    local x1, y1 = at(TORSO+3, -10); local x2, y2 = at(TORSO+4, 5); local x3, y3 = at(TORSO-7, 4); local x4, y4 = at(TORSO-13, -11)
    lg.polygon('fill', x1, y1, x2, y2, x3, y3, x4, y4)
  end

  -- jubón: faldones, talle y pecho
  local wx, wy = at(9, 0)
  local cx, cy = at(21, 0.6)
  local bx, by = at(-5, 0)
  col(pal.body, 0.9); taper(bx, by, wx, wy, 18.5, 13)
  col(pal.body); taper(wx, wy, cx, cy, 13, 18.6); taper(cx, cy, shx, shy, 18.6, 16)
  if guard then
    -- peto de acero
    local ax, ay = at(11, 1); local bx2, by2 = at(24, 1.2)
    col(pal.helmet, 0.62); taper(ax, ay, bx2, by2, 13.5, 18.4)
    if detail then local gx, gy = at(21, 4); lg.setColor(1, 1, 1, 0.22); lg.ellipse('fill', gx, gy, 2.6, 6) end
  end
  if detail then
    local x1, y1 = at(9, -6.6); local x2, y2 = at(9, 6.8)
    col(pal.sash); lg.setLineWidth(3.6); lg.line(x1, y1, x2, y2)
    local sx1, sy1 = at(TORSO-1, -6); local sx2, sy2 = at(7, 6.5)
    col(pal.leather, 1.5); lg.setLineWidth(2.6); lg.line(sx1, sy1, sx2, sy2)   -- tahalí
    if not guard then
      col(pal.gold)
      for i = 0, 3 do local qx, qy = at(12+i*4.3, 6.2+i*0.6); lg.circle('fill', qx, qy, 0.95) end
    end
  end

  leg(1, 1)

  -- cuello, valona y cabeza
  local n1x, n1y = at(TORSO+1, 0.5); local n2x, n2y = at(TORSO+7, 1.5)
  col(pal.skin, 0.85); taper(n1x, n1y, n2x, n2y, 5.2, 4.6)
  if detail then
    lg.push(); lg.translate(n1x+px*0.5, n1y+py*0.5); lg.rotate(P.lean+0.12)
    lg.setColor(0.93, 0.91, 0.86); lg.ellipse('fill', 0, 0, 7.2, 2.4)
    lg.pop()
  end
  local hdx, hdy = at(TORSO+12.5, 1.8)
  lg.push()
  lg.translate(hdx, hdy); lg.rotate(P.lean*0.45 + P.head)
  col(pal.hair); lg.ellipse('fill', -2.3, 1.6, 5.7, 8.3)
  col(pal.skin); lg.ellipse('fill', 0.8, 0, 5.2, 6.6)
  lg.polygon('fill', 5.2, -1.2, 8.4, 1.5, 5.2, 2.6)
  if detail then
    col(pal.skin, 0.72); lg.ellipse('fill', -0.6, 2.2, 3.2, 4.2)      -- sombra de la mejilla
    col(pal.hair)
    lg.polygon('fill', 0.4, 4.4, 6.3, 4.1, 5.7, 10.6, 2.4, 7.6)        -- perilla
    lg.setLineWidth(1.6); lg.line(4.2, 3.3, 7.6, 3.1, 10.2, 1.5)       -- mostacho
    lg.setLineWidth(1.3); lg.line(3.0, -1.3, 5.3, -1.3)
    lg.setLineWidth(1); lg.line(2.5, -3.0, 5.9, -3.4)
  end
  if guard then
    col(pal.helmet)
    lg.arc('fill', 'pie', 0.5, -2.8, 7.6, pi, 2*pi, 14)
    lg.ellipse('fill', 0.5, -2.8, 12.8, 2.5)
    lg.polygon('fill', 9, -3.6, 16, -8.6, 12.4, -1.6)
    lg.polygon('fill', -8, -3.6, -15, -8.6, -11.4, -1.6)
    lg.setLineWidth(2.3); lg.arc('line', 'open', 0.5, -2.8, 8.8, pi*1.1, pi*1.9, 12)
    if detail then
      lg.setColor(1, 1, 1, 0.4); lg.arc('fill', 'pie', 3, -4.4, 4, pi*1.4, pi*1.95, 6)
      col(pal.helmet, 0.6); lg.setLineWidth(1.2); lg.line(-11, -2.4, 12, -2.4)
    end
  else
    lg.rotate(-0.1)
    col(pal.hat, 0.8); lg.ellipse('fill', -0.5, -4.6, 17.5, 3.9)       -- ala por debajo
    col(pal.hat); lg.ellipse('fill', -0.5, -5.6, 17.5, 3.3)
    lg.polygon('fill', -6.6, -5.5, 6.6, -5.5, 5.6, -13.6, -5.6, -13.6)
    lg.ellipse('fill', 0, -13.6, 5.6, 1.9)
    if detail then
      col(pal.sash); lg.setLineWidth(2.1); lg.line(-6.4, -7.4, 6.4, -7.4)
      col(pal.gold); lg.rectangle('fill', 2.6, -8.6, 2.6, 2.6)
      -- pluma de avestruz: raquis, barbas y punta rizada, con vaivén
      local pts, low = {}, {}
      for i = 0, 9 do
        local k = i/9
        local sway = sin(t*3.1 + k*3)*2*k
        local x = -4 - k*31
        local y = -11.5 - sin(k*pi*0.9)*13 + k*k*15 + sway
        pts[#pts+1] = x; pts[#pts+1] = y
        low[#low+1] = x+1.5; low[#low+1] = y+3.2-k*1.5
      end
      col(pal.feather, 0.78); lg.setLineWidth(5); lg.line(low)
      col(pal.feather); lg.setLineWidth(6); lg.line(pts)
      lg.circle('fill', pts[1], pts[2], 3)
      lg.setLineWidth(3.4); lg.line(pts[17], pts[18], pts[19], pts[20], pts[19]+2.5, pts[20]+4.5)
      col(pal.feather, 0.62); lg.setLineWidth(1)
      for i = 2, 9 do local x, y = pts[i*2-1], pts[i*2]; lg.line(x, y-1, x+2.2, y+5) end
    end
  end
  lg.pop()

  -- brazo de la espada
  local fsx, fsy = at(TORSO-2, 4)
  local reach = min(P.armL, 28.6)
  local hxx, hyy = fsx + cos(P.armA)*reach, fsy + sin(P.armA)*reach
  local e2x, e2y = ik(fsx, fsy, hxx, hyy, 15, 14, 1)
  col(pal.body); lg.circle('fill', fsx, fsy, 5.4)
  taper(fsx, fsy, e2x, e2y, 7.6, 6); taper(e2x, e2y, hxx, hyy, 6, 4.6)
  if detail and not guard then
    col(pal.sash, 0.9); lg.setLineWidth(1.2)
    lg.line(fsx-2, fsy-3.5, fsx+(e2x-fsx)*0.45-2, fsy+(e2y-fsy)*0.45-1.5)   -- acuchillado de la manga
    lg.line(fsx+1.5, fsy-4, fsx+(e2x-fsx)*0.45+1.5, fsy+(e2y-fsy)*0.45-2)
  end
  local gx0, gy0 = e2x+(hxx-e2x)*0.55, e2y+(hyy-e2y)*0.55
  col(pal.leather); taper(gx0, gy0, hxx, hyy, 6.6, 5.2); lg.circle('fill', hxx, hyy, 3.1)   -- guante de manopla
  if detail then lg.setColor(0.93, 0.91, 0.86); lg.circle('fill', gx0, gy0, 1.3) end

  if mode ~= 'rim' then
    local sl = elite and 68 or 64
    local dx, dy = cos(P.swA), sin(P.swA)
    local nx, ny = -dy, dx
    local gx, gy = hxx+dx*3.6, hyy+dy*3.6           -- cruz
    local tx, ty = gx+dx*sl, gy+dy*sl               -- punta
    local qx, qy = hxx-dx*5.6, hyy-dy*5.6           -- pomo
    col(pal.steel)
    lg.polygon('fill', gx+nx*1.5, gy+ny*1.5, tx, ty, gx-nx*1.5, gy-ny*1.5)
    if detail then
      lg.setColor(1, 1, 1, 0.9); lg.setLineWidth(0.9); lg.line(gx+dx*4, gy+dy*4, tx-dx*6, ty-dy*6)
      lg.setColor(0.12, 0.08, 0.08); lg.setLineWidth(2.6); lg.line(gx, gy, qx, qy)        -- puño
    end
    col(pal.gold)
    lg.arc('fill', 'pie', gx, gy, 5.4, P.swA+pi*0.5, P.swA+pi*1.5, 10)                    -- cazoleta
    lg.setLineWidth(1.6); lg.line(gx+nx*9, gy+ny*9, gx-nx*9, gy-ny*9)                    -- gavilanes
    lg.circle('fill', gx+nx*9, gy+ny*9, 1.4); lg.circle('fill', gx-nx*9, gy-ny*9, 1.4)
    lg.setLineWidth(1.3); lg.line(gx+nx*7, gy+ny*7, (gx+qx)/2+nx*7, (gy+qy)/2+ny*7, qx+nx*1.5, qy+ny*1.5)  -- guardamano
    lg.circle('fill', qx, qy, 2.3)
    if detail then lg.setColor(1, 1, 1, 0.5); lg.circle('fill', gx-dx*2+nx*1.5, gy-dy*2+ny*1.5, 1.2) end

    if detail then
      if P.trail and P.trail.fade > 0 then
        local a1, a0 = P.trail.to, P.trail.from
        local dir = a1 >= a0 and 1 or -1
        local span = min(abs(a1-a0), 2.3)
        local N = 14
        local r2 = reach + sl + 8
        for i = 1, N do
          local k0, k1 = (i-1)/N, i/N
          local b0, b1 = a1 - dir*span*(1-k0), a1 - dir*span*(1-k1)
          local in0, in1 = r2 - (r2-38)*k0*0.85, r2 - (r2-38)*k1*0.85
          lg.setColor(1, 0.95, 0.85, (k1^1.8)*0.75*P.trail.fade)
          lg.polygon('fill', fsx+cos(b0)*in0, fsy+sin(b0)*in0, fsx+cos(b0)*r2, fsy+sin(b0)*r2,
                             fsx+cos(b1)*r2, fsy+sin(b1)*r2, fsx+cos(b1)*in1, fsy+sin(b1)*in1)
        end
      end
      if P.thrust and P.thrust > 0 then
        lg.setColor(1, 0.95, 0.85, 0.55*P.thrust)
        lg.polygon('fill', hxx-50, hyy-1, tx+10, ty-2.5, tx+28, ty, tx+10, ty+2.5, hxx-50, hyy+1)
      end
      if P.guard then
        local k = e.parryOk and e.parryOk > 0 and 1 or 0.45
        lg.setColor(1, 0.95, 0.8, k)
        lg.setLineWidth(2); lg.arc('line', 'open', hxx-8, hyy-26, 46, -1.1, 1.1, 14)
      end
      if P.glint then
        local g = P.glint
        local r = 5 + 13*g + sin(t*30)*2
        lg.setColor(1, 0.3 + 0.6*(1-g), 0.25, 0.95)
        lg.polygon('fill', tx-r, ty, tx, ty-r*0.22, tx+r, ty, tx, ty+r*0.22)
        lg.polygon('fill', tx, ty-r, tx+r*0.22, ty, tx, ty+r, tx-r*0.22, ty)
      end
    end
  end
  if P.stars and detail then
    for i = 0, 2 do
      local a = t*5 + i*2.094
      lg.setColor(1, 0.9, 0.4, 0.95)
      lg.circle('fill', hdx + cos(a)*17, hdy - 20 + sin(a)*5, 2.4)
    end
  end
end

function A.fighter(e, mode, flat, alpha)
  local pal = PAL[e.kind]
  local P = A.pose(e)
  local sc = e.kind == 'elite' and 1.08 or 1
  local cx, fy = e.x+e.w/2, e.y+e.h
  if e.ground and not mode then lg.setColor(0, 0, 0, 0.4); lg.ellipse('fill', cx, fy+1.5, 24*sc, 4.5) end
  if pal.cape and not mode then drawCape(e, pal, alpha or 1) end
  lg.setLineJoin('bevel')
  local passes = mode and {mode} or {'rim', false}
  for _, m in ipairs(passes) do
    lg.push()
    if m == 'rim' then lg.translate(cx+1.5, fy-1.2) else lg.translate(cx, fy) end
    lg.scale(e.face*sc, sc)
    lg.rotate(P.rot)
    body(e, P, pal, m or nil, m == 'rim' and RIM or flat)
    lg.pop()
  end
end

---------------------------------------------------------------- recursos
local function gradientImage(stops, h)
  local id = love.image.newImageData(1, h)
  for y = 0, h-1 do
    local k = y/(h-1)
    local a, b = stops[1], stops[#stops]
    for i = 1, #stops-1 do
      if k >= stops[i][1] and k <= stops[i+1][1] then a, b = stops[i], stops[i+1]; break end
    end
    local u = (b[1] == a[1]) and 0 or (k-a[1])/(b[1]-a[1])
    id:setPixel(0, y, a[2]+(b[2]-a[2])*u, a[3]+(b[3]-a[3])*u, a[4]+(b[4]-a[4])*u, (a[5] or 1)+((b[5] or 1)-(a[5] or 1))*u)
  end
  local img = lg.newImage(id)
  img:setFilter('linear', 'linear')
  return img
end

local function genSkyline(seed, period, minH, maxH, towers, winChance)
  local r = lcg(seed)
  local items, wins = {}, {}
  local x = 0
  while x < period do
    local it = {x=x, w=50+r()*110, h=minH+r()*(maxH-minH)}
    local roll = r()
    if roll < towers then it.w = 34+r()*26; it.h = maxH*(1.15+r()*0.6); it.spire = 60+r()*90
    elseif roll < towers+0.07 then it.dome = true; it.w = 70+r()*40; it.h = maxH*(0.9+r()*0.3)
    elseif roll < towers+0.5 then it.gable = 12+r()*20
    else it.chim = r() end
    items[#items+1] = it
    for i = 1, floor(it.w/26) do
      for j = 1, floor(it.h/34) do
        if r() < winChance then wins[#wins+1] = {x=x+8+(i-1)*26, y=-it.h+14+(j-1)*34, k=r()} end
      end
    end
    x = x + it.w - 2
  end
  return {items=items, wins=wins, period=period}
end

function A.init()
  lg = love.graphics
  A.fTitle = lg.newFont('font/LiberationSerif-Bold.ttf', 104)
  A.fBig   = lg.newFont('font/LiberationSerif-Bold.ttf', 54)
  A.fHud   = lg.newFont('font/LiberationSerif-Bold.ttf', 26)
  A.fText  = lg.newFont('font/LiberationSerif-Italic.ttf', 27)
  A.fSmall = lg.newFont('font/LiberationSerif-Italic.ttf', 21)
  A.sky = gradientImage({
    {0,    0.015, 0.015, 0.06}, {0.35, 0.06, 0.035, 0.15}, {0.58, 0.20, 0.065, 0.21},
    {0.74, 0.50, 0.14, 0.17}, {0.86, 0.84, 0.33, 0.14}, {1, 0.95, 0.52, 0.22}}, 128)
  A.gradUp = gradientImage({{0, 1, 1, 1, 0}, {1, 1, 1, 1, 1}}, 64)
  local vw, vh = 96, 54
  local id = love.image.newImageData(vw, vh)
  for y = 0, vh-1 do for x = 0, vw-1 do
    local dx, dy = (x+0.5)/vw*2-1, (y+0.5)/vh*2-1
    local d = sqrt(dx*dx*0.85 + dy*dy)
    local a = clamp01((d-0.38)/0.85)
    id:setPixel(x, y, 0.02, 0.005, 0.05, a*0.8)
  end end
  A.vignette = lg.newImage(id); A.vignette:setFilter('linear', 'linear')
  local gid = love.image.newImageData(64, 64)
  for y = 0, 63 do for x = 0, 63 do
    local dx, dy = (x+0.5)/32-1, (y+0.5)/32-1
    local k = clamp01(1-sqrt(dx*dx+dy*dy))
    gid:setPixel(x, y, 1, 1, 1, k*k)
  end end
  A.glow = lg.newImage(gid); A.glow:setFilter('linear', 'linear')
  A.layers = {
    {sk=genSkyline(11, 2200, 40, 120, 0.13, 0),    par=0.12, base=600, col={0.21, 0.085, 0.2}},
    {sk=genSkyline(23, 2600, 70, 190, 0.10, 0.06), par=0.30, base=690, col={0.10, 0.05, 0.145}, smoke=true},
    {sk=genSkyline(37, 3000, 60, 210, 0.06, 0.04), par=0.55, base=810, col={0.045, 0.028, 0.08}, smoke=true},
  }
  A.front = genSkyline(53, 2400, 20, 70, 0.05, 0)
  A.stars = {}
  local r = lcg(5)
  for i = 1, 130 do A.stars[i] = {x=r(), y=r()*0.55, s=0.5+r()*1.2, p=r()*6} end
  A.clouds = {}
  for i = 1, 7 do A.clouds[i] = {x=r()*2200, y=120+r()*300, w=180+r()*260, h=10+r()*14, v=4+r()*8, k=r()} end
end

---------------------------------------------------------------- niebla y humo
function A.fog(G, t, y, par, r, g, b, a, seed)
  local W, cam = G.W, G.cam
  lg.setColor(r, g, b, a)
  for i = 1, 6 do
    local w = 620 + hash(i, seed)*620
    local x = (hash(i, seed+1)*(W+w)*1.7 + t*(7+hash(i, seed+2)*13) - cam.x*par) % (W+w) - w
    local yy = y + (hash(i, seed+3)-0.5)*100 + sin(t*0.3+i)*10
    local h = 130 + hash(i, seed+4)*110
    lg.draw(A.glow, x, yy-h/2, 0, w/64, h/64)
  end
end

local function smoke(x, y, t, k0, big)
  for k = 0, 6 do
    local ph = (t*0.16 + k/7 + k0) % 1
    local sz = (34 + ph*150)*big
    lg.setColor(0.62, 0.52, 0.62, sin(pi*ph)*0.5)
    lg.draw(A.glow, x + ph*90*big + sin(ph*5+k)*10 - sz/2, y - ph*260*big - sz/2, 0, sz/64)
  end
end

---------------------------------------------------------------- fondo
local function drawSkyline(layer, camx, base, W, t)
  local sk = layer.sk
  local off = -((camx*layer.par) % sk.period)
  for k = 0, 1 do
    local ox = off + k*sk.period
    if ox < W and ox + sk.period > -200 then
      lg.setColor(layer.col)
      for _, it in ipairs(sk.items) do
        local x = ox + it.x
        if x < W+40 and x + it.w > -40 then
          lg.rectangle('fill', x, base-it.h, it.w, it.h+900)
          if it.spire then
            lg.polygon('fill', x-4, base-it.h, x+it.w+4, base-it.h, x+it.w/2, base-it.h-it.spire)
            lg.rectangle('fill', x+it.w/2-1, base-it.h-it.spire-12, 2, 14)
            lg.rectangle('fill', x+it.w/2-4, base-it.h-it.spire-8, 8, 2)
          elseif it.dome then
            lg.arc('fill', 'pie', x+it.w/2, base-it.h, it.w*0.42, pi, 2*pi, 16)
            lg.rectangle('fill', x+it.w/2-5, base-it.h-it.w*0.42-12, 10, 14)
            lg.polygon('fill', x+it.w/2-6, base-it.h-it.w*0.42-12, x+it.w/2+6, base-it.h-it.w*0.42-12, x+it.w/2, base-it.h-it.w*0.42-30)
          elseif it.gable then
            lg.polygon('fill', x-3, base-it.h, x+it.w+3, base-it.h, x+it.w/2, base-it.h-it.gable)
          elseif it.chim then
            lg.rectangle('fill', x+6+it.chim*(it.w-22), base-it.h-16, 9, 16)
          end
        end
      end
      if layer.smoke then
        for _, it in ipairs(sk.items) do
          local x = ox + it.x
          if it.chim and it.chim > 0.35 and x < W+200 and x > -300 then
            local cx, cy = x+10+it.chim*(it.w-22), base-it.h-16
            for k = 0, 4 do
              local ph = (t*0.07 + k/5 + it.chim) % 1
              local sz = 30 + ph*120
              lg.setColor(0.5, 0.4, 0.5, sin(pi*ph)*0.4)
              lg.draw(A.glow, cx + ph*110 + sin(ph*6+k)*8 - sz/2, cy - ph*190 - sz/2, 0, sz/64)
            end
          end
        end
      end
      for _, w in ipairs(sk.wins) do
        local x = ox + w.x
        if x < W and x > -10 then
          local fl = 0.75 + 0.25*sin(t*(1+w.k*3) + w.k*20)
          lg.setColor(0.95, 0.6, 0.25, 0.7*fl)
          lg.rectangle('fill', x, base+w.y, 5, 8)
          lg.setColor(0.95, 0.55, 0.2, 0.16*fl)
          lg.draw(A.glow, x-20, base+w.y-18, 0, 46/64)
        end
      end
    end
  end
end

local function drawBackground(G, t)
  local W, cam = G.W, G.cam
  lg.setColor(1, 1, 1)
  lg.draw(A.sky, 0, 0, 0, W, 720/128)
  for _, s in ipairs(A.stars) do
    lg.setColor(1, 0.95, 0.9, 0.35 + 0.35*sin(t*1.5 + s.p))
    lg.circle('fill', s.x*W, s.y*720 - cam.y*0.02, s.s)
  end
  -- sol
  local sx, sy = W*0.7, 588 - cam.y*0.06
  lg.setBlendMode('add')
  lg.setColor(1, 0.35, 0.15, 0.5); lg.draw(A.glow, sx-520, sy-380, 0, 1040/64, 760/64)
  lg.setBlendMode('alpha')
  lg.setColor(0.98, 0.5, 0.22); lg.circle('fill', sx, sy, 86, 48)
  lg.setColor(1, 0.68, 0.36); lg.circle('fill', sx, sy, 74, 48)
  -- nubes largas
  for _, c in ipairs(A.clouds) do
    local x = (c.x + t*c.v - cam.x*0.04) % (W+700) - 350
    local y = c.y - cam.y*0.04
    lg.setColor(0.10, 0.05, 0.14, 0.6)
    lg.ellipse('fill', x, y, c.w, c.h)
    lg.setColor(0.75, 0.25 + c.k*0.12, 0.18, 0.22*clamp01((y-150)/250))
    lg.ellipse('fill', x+c.w*0.15, y+c.h*0.8, c.w*0.8, c.h*0.5)
  end
  -- pájaros lejanos
  for i = 1, 5 do
    local x = (hash(i, 3)*W*2 + t*(22+i*5) - cam.x*0.08) % (W+200) - 100
    local y = 150 + hash(i, 7)*200 + sin(t*0.6+i)*12 - cam.y*0.05
    local f = sin(t*9 + i*2)*4
    lg.setColor(0.04, 0.02, 0.07, 0.9); lg.setLineWidth(1.6)
    lg.line(x-7, y-f, x, y, x+7, y-f)
  end
  -- la Villa en tres planos, con calima entre ellos
  for i, layer in ipairs(A.layers) do
    local base = layer.base - cam.y*layer.par*0.5
    drawSkyline(layer, cam.x, base, W, t)
    if i == 1 then lg.setColor(0.95, 0.36, 0.18, 0.34) elseif i == 2 then lg.setColor(0.42, 0.17, 0.33, 0.36) else lg.setColor(0.09, 0.05, 0.16, 0.5) end
    lg.draw(A.gradUp, 0, base-280, 0, W, 340/64)
    if i == 1 then A.fog(G, t, base-70, 0.16, 0.75, 0.36, 0.34, 0.4, 10)
    elseif i == 2 then A.fog(G, t, base-110, 0.36, 0.42, 0.26, 0.44, 0.45, 20)
    else A.fog(G, t, base-150, 0.6, 0.26, 0.19, 0.36, 0.45, 30) end
  end
end

---------------------------------------------------------------- edificios
local FACADES = {{0.135, 0.09, 0.14}, {0.155, 0.10, 0.14}, {0.115, 0.08, 0.14}, {0.145, 0.105, 0.155}}

local function drawWindows(s, i, x0, x1, y0, rows)
  local col = 0
  local x = x0
  while x + 30 < x1 do
    for row = 0, rows-1 do
      local y = y0 + row*132
      local h = hash(i, col, row)
      if h > 0.25 then
        if h > 0.74 then
          -- luz de vela: tiembla y deja un halo en la fachada
          local fl = 0.78 + 0.14*sin(T*(3+h*7) + h*50) + 0.08*sin(T*(11+h*9) + h*20)
          lg.setBlendMode('add')
          lg.setColor(1, 0.55, 0.2, 0.5*fl); lg.draw(A.glow, x+14-95, y+23-95, 0, 190/64)
          lg.setColor(1, 0.5, 0.18, 0.22*fl); lg.draw(A.glow, x+14-60, y+30, 0, 120/64, 170/64)
          lg.setBlendMode('alpha')
          lg.setColor(0.86*fl, 0.52*fl, 0.2*fl); lg.rectangle('fill', x, y, 28, 46)
          lg.setColor(1, 0.8, 0.45, 0.55*fl); lg.rectangle('fill', x+8, y+22, 12, 24)
          lg.setColor(0.07, 0.04, 0.07); lg.rectangle('fill', x+13, y, 2, 46); lg.rectangle('fill', x, y+21, 28, 2)
        else
          lg.setColor(0.035, 0.025, 0.06); lg.rectangle('fill', x, y, 28, 46)
          lg.setColor(0.1, 0.07, 0.11); lg.rectangle('fill', x+13, y, 2, 46)
        end
        lg.setColor(0.07, 0.05, 0.08); lg.rectangle('fill', x-4, y+46, 36, 4)
        if h > 0.85 then -- balconcillo de forja
          lg.setColor(0.03, 0.02, 0.05); lg.setLineWidth(1.5)
          lg.rectangle('line', x-7, y+26, 42, 24)
          for b = 0, 5 do lg.line(x-7+b*8.4, y+26, x-7+b*8.4, y+50) end
        end
      end
    end
    x = x + 112; col = col + 1
  end
end

local function drawRoof(s, i)
  local f = FACADES[(i % #FACADES)+1]
  local hgt = min(s.h, 1300)
  lg.setColor(f); lg.rectangle('fill', s.x, s.y+14, s.w, hgt)
  -- sombra hacia abajo y luz del sol en la esquina derecha
  lg.setColor(0.02, 0.01, 0.05, 0.7); lg.draw(A.gradUp, s.x, s.y+14, 0, s.w, 520/64)
  lg.setColor(0.02, 0.01, 0.05, 0.7); lg.rectangle('fill', s.x, s.y+534, s.w, hgt-520)
  lg.setColor(1, 0.5, 0.28, 0.16); lg.rectangle('fill', s.x+s.w-3, s.y+14, 3, hgt)
  lg.setColor(0, 0, 0, 0.25); lg.rectangle('fill', s.x, s.y+14, 5, hgt)
  drawWindows(s, i, s.x+44, s.x+s.w-20, s.y+74, 6)
  -- alero y tejas
  lg.setColor(0.05, 0.03, 0.05); lg.rectangle('fill', s.x-6, s.y+12, s.w+12, 9)
  lg.setColor(0.24, 0.09, 0.08); lg.rectangle('fill', s.x-9, s.y, s.w+18, 14)
  local n = floor((s.w+18)/13)
  local tw = (s.w+18)/n
  for k = 0, n-1 do
    local v = hash(i, k)*0.12
    lg.setColor(0.36+v, 0.15+v*0.5, 0.11)
    lg.rectangle('fill', s.x-9+k*tw+1, s.y+2, tw-2, 12, 4, 4)
  end
  lg.setColor(1, 0.55, 0.3, 0.7); lg.rectangle('fill', s.x-9, s.y, s.w+18, 2)
end

local function drawChimney(s, i, t)
  smoke(s.x+s.w/2, s.y-6, t, 0, 1.2)
  lg.setColor(0.2, 0.095, 0.1); lg.rectangle('fill', s.x, s.y, s.w, s.h)
  lg.setColor(0.12, 0.05, 0.065); lg.setLineWidth(1)
  for r = 1, 4 do lg.line(s.x, s.y+r*13, s.x+s.w, s.y+r*13) end
  for r = 0, 4 do for c = 0, 3 do lg.line(s.x+c*18+(r%2)*9, s.y+r*13, s.x+c*18+(r%2)*9, s.y+r*13+13) end end
  lg.setColor(0.1, 0.045, 0.06); lg.rectangle('fill', s.x-5, s.y, s.w+10, 9)
  lg.setColor(1, 0.5, 0.28, 0.22); lg.rectangle('fill', s.x+s.w-3, s.y+9, 3, s.h-9)
  lg.setColor(1, 0.55, 0.3, 0.7); lg.rectangle('fill', s.x-5, s.y, s.w+10, 2)
end

local function drawTower(s, i)
  local hgt = min(s.h, 1700)
  lg.setColor(0.105, 0.085, 0.14); lg.rectangle('fill', s.x, s.y, s.w, hgt)
  lg.setColor(0.065, 0.05, 0.095); lg.setLineWidth(1)
  local r0 = max(0, floor((-s.y-800)/40))
  for r = r0, r0+60 do
    local y = s.y + r*40
    if y < s.y+hgt then
      lg.line(s.x, y, s.x+s.w, y)
      for c = 0, floor(s.w/60) do local x = s.x + c*60 + (r%2)*30; if x < s.x+s.w then lg.line(x, y, x, min(y+40, s.y+hgt)) end end
    end
  end
  lg.setColor(1, 0.5, 0.28, 0.16); lg.rectangle('fill', s.x+s.w-3, s.y, 3, hgt)
  lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', s.x, s.y, 6, hgt)
  if s.kind == 'arch' then
    -- ventana del campanario y cornisa del pasadizo
    lg.setColor(0.03, 0.02, 0.05)
    lg.rectangle('fill', s.x+s.w/2-16, s.y+70, 32, 60); lg.arc('fill', 'pie', s.x+s.w/2, s.y+70, 16, pi, 2*pi, 12)
    lg.setColor(0.55, 0.4, 0.18); lg.circle('fill', s.x+s.w/2, s.y+92, 9); lg.rectangle('fill', s.x+s.w/2-1.5, s.y+56, 3, 30)
    lg.setColor(0.065, 0.05, 0.095); lg.rectangle('fill', s.x-6, s.y+s.h-12, s.w+12, 12)
    lg.setColor(1, 0.72, 0.45, 0.5); lg.rectangle('fill', s.x-6, s.y+s.h-12, s.w+12, 1.6)
  end
  -- cornisa y chapitel de pizarra
  lg.setColor(0.075, 0.06, 0.105); lg.rectangle('fill', s.x-8, s.y-10, s.w+16, 12)
  if s.kind == 'arch' or s.spire then
    local ax, ay = s.x+s.w/2, s.y-10-s.w*1.5
    lg.setColor(0.05, 0.045, 0.09); lg.polygon('fill', s.x-8, s.y-10, s.x+s.w+8, s.y-10, ax, ay)
    lg.setColor(1, 0.5, 0.28, 0.32); lg.polygon('fill', s.x+s.w+8, s.y-10, ax, ay, s.x+s.w-14, s.y-10)
    lg.setColor(0.05, 0.045, 0.09); lg.rectangle('fill', ax-1.5, ay-30, 3, 32); lg.rectangle('fill', ax-8, ay-22, 16, 3)
    lg.setColor(0.7, 0.5, 0.2); lg.circle('fill', ax, ay-2, 4)
  end
  lg.setColor(1, 0.55, 0.3, 0.55); lg.rectangle('fill', s.x-8, s.y-10, s.w+16, 2)
end

local function drawBalcony(s)
  lg.setColor(0.07, 0.05, 0.09); lg.setLineWidth(2)
  lg.line(s.x+2, s.y-34, s.x+s.w-2, s.y-34)
  for k = 0, 8 do local x = s.x+2 + k*(s.w-4)/8; lg.line(x, s.y-34, x, s.y) end
  lg.setColor(0.14, 0.08, 0.075); lg.rectangle('fill', s.x, s.y, s.w, s.h)
  lg.setColor(0.08, 0.045, 0.05)
  lg.polygon('fill', s.x+14, s.y+s.h, s.x+34, s.y+s.h, s.x+14, s.y+s.h+30)
  lg.polygon('fill', s.x+s.w-14, s.y+s.h, s.x+s.w-34, s.y+s.h, s.x+s.w-14, s.y+s.h+30)
  lg.setColor(1, 0.55, 0.3, 0.65); lg.rectangle('fill', s.x, s.y, s.w, 2)
end

local function drawDecor(G)
  -- casa de fondo tras los balcones y fondo del pasadizo
  lg.setColor(0.075, 0.05, 0.1); lg.rectangle('fill', 5470, 240, 480, 1300)
  lg.setColor(0.05, 0.035, 0.07); lg.rectangle('fill', 5462, 228, 496, 14)
  drawWindows(nil, 91, 5500, 5950, 280, 5)
  lg.setColor(0.04, 0.03, 0.06); lg.rectangle('fill', 3080, 400, 160, 120)
  lg.setColor(0.105, 0.085, 0.14); lg.rectangle('fill', 3080, 400, 16, 120); lg.rectangle('fill', 3224, 400, 16, 120)
  -- chimeneas de adorno al fondo de los tejados, humeando
  for i, c in ipairs{{560, 560}, {1560, 560}, {2180, 480}, {3990, 160}, {5080, 300}, {6380, 600}, {6720, 600}} do
    local x, y = c[1], c[2]
    smoke(x+15, y-52, T, i*0.37, 1)
    lg.setColor(0.085, 0.045, 0.06); lg.rectangle('fill', x, y-46, 30, 60)
    lg.setColor(0.05, 0.03, 0.045); lg.rectangle('fill', x-4, y-50, 38, 8)
    lg.setColor(1, 0.5, 0.28, 0.3); lg.rectangle('fill', x+27, y-42, 3, 44)
  end
end

local function drawDoor(G, t)
  local d = L.door
  local x, y = d.x, d.y
  lg.setColor(0.06, 0.045, 0.085)
  lg.rectangle('fill', x-46, y-110, 92, 110); lg.arc('fill', 'pie', x, y-110, 46, pi, 2*pi, 18)
  if G.doorOpen then
    local k = G.doorT
    lg.setColor(1, 0.8, 0.45, 0.95*k)
    lg.rectangle('fill', x-36, y-108, 72, 108); lg.arc('fill', 'pie', x, y-108, 36, pi, 2*pi, 18)
    lg.setBlendMode('add')
    local gr = 300 + sin(t*2)*10
    lg.setColor(1, 0.65, 0.28, 0.6*k); lg.draw(A.glow, x-gr, y-70-gr, 0, gr*2/64)
    lg.setColor(1, 0.6, 0.25, 0.35*k); lg.draw(A.glow, x-260, y-16, 0, 300/64, 34/64)
    lg.setBlendMode('alpha')
  else
    lg.setColor(0.15, 0.085, 0.06)
    lg.rectangle('fill', x-36, y-108, 72, 108); lg.arc('fill', 'pie', x, y-108, 36, pi, 2*pi, 18)
    lg.setColor(0.14, 0.08, 0.07); lg.setLineWidth(2)
    for k = -2, 2 do lg.line(x+k*14, y-136, x+k*14, y) end
    lg.setColor(0.07, 0.06, 0.09); lg.rectangle('fill', x-38, y-78, 76, 7); lg.rectangle('fill', x-38, y-34, 76, 7)
    lg.setColor(0.85, 0.65, 0.25); lg.circle('fill', x+22, y-56, 4)
  end
end

local function drawLantern(c, lit, t)
  local x, y = c.x, c.y
  lg.setColor(0.03, 0.02, 0.045); lg.setLineWidth(4)
  lg.line(x-22, y, x-22, y-86, x-4, y-92)
  lg.rectangle('fill', x-28, y-6, 12, 6)
  lg.rectangle('fill', x-11, y-94, 16, 4); lg.rectangle('fill', x-9, y-70, 12, 3)
  if lit then
    local fl = 0.8 + 0.12*sin(t*11 + x) + 0.08*sin(t*27 + x*2)
    lg.setColor(1, 0.82, 0.45, fl); lg.rectangle('fill', x-8, y-90, 10, 20)
    lg.setBlendMode('add')
    lg.setColor(1, 0.6, 0.24, 0.7*fl); lg.draw(A.glow, x-3-210, y-80-210, 0, 420/64)
    lg.setColor(1, 0.7, 0.3, 0.8*fl); lg.draw(A.glow, x-3-60, y-80-60, 0, 120/64)
    lg.setColor(1, 0.6, 0.25, 0.6*fl); lg.draw(A.glow, x-3-170, y-12, 0, 340/64, 30/64) -- claro sobre las tejas
    lg.setBlendMode('alpha')
  else
    lg.setColor(0.08, 0.065, 0.1); lg.rectangle('fill', x-8, y-90, 10, 20)
  end
  lg.setColor(0.06, 0.04, 0.08); lg.setLineWidth(1.5); lg.rectangle('line', x-8, y-90, 10, 20)
end

---------------------------------------------------------------- textos de ayuda
local HINT = {
  move   = {kb='Flechas o A / D para moverte', pad='Stick o cruceta para moverte', touch='Usa las flechas de la izquierda'},
  jump   = {kb='Espacio: saltar\n(mantenlo para llegar más alto)', pad='Botón A: saltar\n(mantenlo para llegar más alto)', touch='SALTO: mantenlo para llegar más alto'},
  attack = {kb='X: estocada. Tres seguidas rematan a fondo', pad='Botón X: estocada. Tres seguidas rematan a fondo', touch='ESPADA: tres seguidas rematan a fondo'},
  double = {kb='En el aire, salta otra vez', pad='En el aire, salta otra vez', touch='En el aire, salta otra vez'},
  wall   = {kb='Pégate al muro y salta\nde pared en pared', pad='Pégate al muro y salta\nde pared en pared', touch='Pégate al muro y salta\nde pared en pared'},
  parry  = {kb='V: parada. Justo antes del golpe,\ndeja al rival aturdido', pad='Botón Y: parada. Justo antes del golpe,\ndeja al rival aturdido', touch='PARADA justo antes del golpe:\ndeja al rival aturdido'},
  dash   = {kb='C: carrera. Salta, vuelve a saltar\ny cruza con ella el vacío', pad='Botón B: carrera. Salta, vuelve a saltar\ny cruza con ella el vacío', touch='CARRERA: salta, vuelve a saltar\ny cruza con ella el vacío'},
  boss   = {kb='El Alguacil guarda la puerta', pad='El Alguacil guarda la puerta', touch='El Alguacil guarda la puerta'},
}

local function shadowText(font, text, x, y, w, align, r, g, b, a)
  lg.setFont(font)
  lg.setColor(0.05, 0.02, 0.1, 0.8*(a or 1)); lg.printf(text, x+2, y+2.5, w, align)
  lg.setColor(r, g, b, a or 1); lg.printf(text, x, y, w, align)
end

---------------------------------------------------------------- escena
function A.drawWorld(G, ui, t)
  local W, cam, p = G.W, G.cam, G.p
  T = t
  drawBackground(G, t)
  lg.push()
  local shx, shy = 0, 0
  if G.shake > 0 then shx = (hash(t*91, 1)-0.5)*G.shake*1.6; shy = (hash(t*77, 2)-0.5)*G.shake*1.6 end
  lg.translate(-cam.x+shx, -cam.y+shy)
  local x0, x1 = cam.x-60, cam.x+W+60

  if 5950 > x0 and 3080 < x1 then drawDecor(G) end
  for i, s in ipairs(L.solids) do
    if s.x+s.w > x0-20 and s.x < x1+20 then
      if s.kind == 'roof' then drawRoof(s, i)
      elseif s.kind == 'chimney' then drawChimney(s, i, t)
      elseif s.kind == 'balcony' then drawBalcony(s)
      else drawTower(s, i) end
    end
  end
  drawDoor(G, t)
  for i, c in ipairs(L.checkpoints) do
    if i > 1 and c.x > x0 and c.x < x1 then drawLantern(c, i <= G.cp, t) end
  end

  -- carteles de ayuda
  for _, h in ipairs(L.hints) do
    local d = abs(h.x - (p.x+p.w/2))
    if d < 240 and G.st == 'play' then
      local a = clamp01((240-d)/90)
      shadowText(A.fText, HINT[h.id][ui.mode], h.x-300, h.y, 600, 'center', 1, 0.93, 0.8, a)
    end
  end

  -- doblones
  for _, c in ipairs(G.coins) do
    if not c.got and c.x > x0 and c.x < x1 then
      local y = c.y + sin(t*3 + c.x*0.02)*4
      local rx = abs(cos(t*4 + c.x*0.013))*9 + 1.5
      lg.setBlendMode('add'); lg.setColor(1, 0.65, 0.25, 0.4); lg.draw(A.glow, c.x-34, y-34, 0, 68/64); lg.setBlendMode('alpha')
      lg.setColor(0.6, 0.4, 0.1); lg.ellipse('fill', c.x, y, rx+1.5, 10.5)
      lg.setColor(0.98, 0.78, 0.3); lg.ellipse('fill', c.x, y, rx, 9)
      lg.setColor(1, 0.95, 0.7); lg.ellipse('fill', c.x-rx*0.25, y-2.5, rx*0.4, 3.5)
    end
  end

  -- enemigos
  for _, e in ipairs(G.enemies) do
    if e.x > x0-100 and e.x < x1+100 then
      if e.state == 'dead' then
        A.fighter(e, 'flat', {0.08, 0.05, 0.12, clamp01(1-e.t/0.9)})
      elseif e.flash > 0 then
        A.fighter(e, 'flat', {1, 1, 1, 1})
      else
        A.fighter(e)
      end
      if e.alert > 0 then
        shadowText(A.fBig, '!', e.x+e.w/2-20, e.y-74-(0.6-e.alert)*30, 40, 'center', 1, 0.85, 0.3, clamp01(e.alert*3))
      end
    end
  end

  -- héroe y sus imágenes fantasma
  for _, g in ipairs(G.ghosts) do A.fighter(g, 'flat', {0.95, 0.3, 0.28, g.life/0.26*0.45}) end
  if not (p.inv > 0 and not p.dead and floor(t*18) % 2 == 0 and p.hurtT <= 0 and G.st == 'play') then
    A.fighter(p)
  end

  -- partículas
  for _, f in ipairs(G.fx) do
    local k = f.life/f.max
    if f.kind == 'dust' then
      lg.setColor(0.95, 0.78, 0.72, k*0.4); lg.circle('fill', f.x, f.y, f.size*(1.6-k*0.6))
    elseif f.kind == 'ring' then
      lg.setColor(1, 0.92, 0.8, k*0.8); lg.setLineWidth(2.5)
      lg.ellipse('line', f.x, f.y, f.size*(1+(1-k)*1.6), f.size*(1+(1-k)*1.6)*0.5)
    else
      if f.kind == 'gold' then lg.setColor(1, 0.8, 0.3, k) else lg.setColor(1, 0.9, 0.65, k) end
      lg.setLineWidth(f.size)
      lg.line(f.x, f.y, f.x-f.vx*0.035, f.y-f.vy*0.035)
    end
  end
  lg.pop()

  -- bruma baja que cruza por delante y siluetas en primerísimo plano
  A.fog(G, t, 610 - cam.y*0.9 + 115, 1.15, 0.34, 0.25, 0.42, 0.32, 40)
  do
    local sk = A.front
    local base = 772 - (cam.y-130)*0.6
    local off = -((cam.x*1.5) % sk.period)
    lg.setColor(0.015, 0.008, 0.03)
    for k = 0, 1 do
      for _, it in ipairs(sk.items) do
        local x = off + k*sk.period + it.x
        if x < W+40 and x+it.w > -40 then
          lg.rectangle('fill', x, base-it.h, it.w, it.h+400)
          if it.spire then lg.polygon('fill', x-4, base-it.h, x+it.w+4, base-it.h, x+it.w/2, base-it.h-it.spire*0.5)
          elseif it.gable then lg.polygon('fill', x-3, base-it.h, x+it.w+3, base-it.h, x+it.w/2, base-it.h-it.gable)
          elseif it.chim then lg.rectangle('fill', x+6+it.chim*(it.w-22), base-it.h-22, 12, 22) end
        end
      end
    end
  end
  -- pavesas en primer plano
  lg.setBlendMode('add')
  for i = 1, 34 do
    local x = (hash(i, 1)*W*2 + t*(12+hash(i, 2)*30) - cam.x*1.25) % (W+80) - 40
    local y = 740 - ((hash(i, 3)*800 + t*(20+hash(i, 4)*40) - cam.y*1.1) % 800)
    lg.setColor(1, 0.55, 0.2, 0.25 + 0.25*sin(t*3+i))
    lg.circle('fill', x + sin(t*1.3+i)*10, y, 1.6+hash(i, 5)*1.6)
  end
  lg.setBlendMode('alpha')
  lg.setColor(1, 1, 1); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54)
  if G.red > 0 then lg.setColor(0.8, 0.05, 0.05, G.red*0.5); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54) end
  if G.flash > 0 then lg.setColor(1, 0.95, 0.85, G.flash*0.6); lg.rectangle('fill', 0, 0, W, 720) end
  if G.fade > 0 then lg.setColor(0.03, 0.01, 0.06, G.fade); lg.rectangle('fill', 0, 0, W, 720) end
end

local function diamond(x, y, r) lg.polygon('fill', x, y-r, x+r*0.8, y, x, y+r, x-r*0.8, y) end

function A.drawHud(G, ui, t)
  local W, p = G.W, G.p
  local x, y = ui.hudX, 38
  for i = 1, p.maxhp do
    lg.setColor(0.05, 0.02, 0.1, 0.7); diamond(x+(i-1)*32+1.5, y+2, 14)
    lg.setColor(0.9, 0.7, 0.3); diamond(x+(i-1)*32, y, 14)
    if i <= p.hp then lg.setColor(0.82, 0.13, 0.16) else lg.setColor(0.16, 0.09, 0.16) end
    diamond(x+(i-1)*32, y, 10.5)
    if i <= p.hp then lg.setColor(1, 0.6, 0.55, 0.8); diamond(x+(i-1)*32-2, y-3, 3.5) end
  end
  local gx = x + p.maxhp*32 + 26
  lg.setColor(0.6, 0.4, 0.1); lg.circle('fill', gx, y, 12.5)
  lg.setColor(0.98, 0.78, 0.3); lg.circle('fill', gx, y, 10.5)
  lg.setColor(1, 0.95, 0.7); lg.circle('fill', gx-3, y-3, 3.5)
  shadowText(A.fHud, G.gold..' / '..G.goldMax, gx+20, y-15, 200, 'left', 1, 0.92, 0.75)
  if G.cpFlash > 0 then
    shadowText(A.fText, 'Farol encendido: aquí volverás', 0, 640, W, 'center', 1, 0.9, 0.7, clamp01(G.cpFlash*2))
  end
  -- vida del Alguacil
  for _, e in ipairs(G.enemies) do
    if e.kind == 'elite' and e.state ~= 'dead' and abs(e.x-p.x) < 900 and p.x > 5950 then
      local bw = 380
      shadowText(A.fHud, 'EL ALGUACIL', 0, 62, W, 'center', 1, 0.9, 0.75)
      lg.setColor(0.05, 0.02, 0.1, 0.8); lg.rectangle('fill', W/2-bw/2-3, 97, bw+6, 16, 4, 4)
      lg.setColor(0.82, 0.13, 0.16); lg.rectangle('fill', W/2-bw/2, 100, bw*max(0, e.hp)/e.maxhp, 10, 3, 3)
    end
  end
  if G.doorOpen and G.st == 'play' then
    shadowText(A.fText, 'La puerta está abierta', 0, 62, W, 'center', 1, 0.9, 0.7, 0.6+0.4*sin(t*4))
  end
end

local function ornament(cx, y, w)
  lg.setColor(0.9, 0.7, 0.3); lg.setLineWidth(2)
  lg.line(cx-w/2, y, cx-14, y); lg.line(cx+14, y, cx+w/2, y)
  diamond(cx, y, 8)
  lg.circle('fill', cx-w/2, y, 3); lg.circle('fill', cx+w/2, y, 3)
end

function A.drawTitle(G, ui, t)
  local W = G.W
  lg.setColor(0.04, 0.01, 0.08, 0.35); lg.rectangle('fill', 0, 0, W, 720)
  shadowText(A.fTitle, 'CAPA Y ACERO', 4, 124, W, 'center', 0.05, 0.02, 0.1, 0.6)
  shadowText(A.fTitle, 'CAPA Y ACERO', 0, 118, W, 'center', 1, 0.86, 0.5)
  ornament(W/2, 246, 520)
  shadowText(A.fText, 'Acto I · Los tejados de la Villa', 0, 262, W, 'center', 1, 0.93, 0.82)
  local msg = ui.mode == 'touch' and 'Toca la pantalla' or 'Pulsa Intro o A'
  shadowText(A.fBig, msg, 0, 326, W, 'center', 1, 0.95, 0.85, 0.55+0.45*sin(t*3.5))
end

function A.drawPause(G, ui, t)
  local W = G.W
  lg.setColor(0.04, 0.01, 0.08, 0.72); lg.rectangle('fill', 0, 0, W, 720)
  shadowText(A.fBig, 'PAUSA', 0, 150, W, 'center', 1, 0.86, 0.5)
  ornament(W/2, 226, 320)
  local txt
  if ui.mode == 'kb' then
    txt = 'Flechas o A / D: moverse\nEspacio o Z: saltar (doble salto, salto de muro)\nX: espada      C: carrera      V: parada\nM: silenciar      Esc o P: seguir'
  elseif ui.mode == 'pad' then
    txt = 'Stick o cruceta: moverse\nA: saltar (doble salto, salto de muro)\nX: espada      B: carrera      Y: parada\nStart: seguir'
  else
    txt = 'Flechas: moverse\nSALTO: doble salto y salto de muro\nESPADA, CARRERA y PARADA a la derecha\nToca la pantalla para seguir'
  end
  shadowText(A.fText, txt, 0, 262, W, 'center', 1, 0.93, 0.82)
end

function A.drawEnd(G, ui, t)
  local W = G.W
  lg.setColor(0.04, 0.01, 0.08, min(0.78, G.endT*1.2)); lg.rectangle('fill', 0, 0, W, 720)
  local a = clamp01(G.endT-0.3)
  shadowText(A.fTitle, 'Fin del Acto I', 0, 130, W, 'center', 1, 0.86, 0.5, a)
  local s = floor(G.t)
  local txt = string.format('Doblones: %d de %d      Tiempo: %d:%02d', G.gold, G.goldMax, floor(s/60), s % 60)
  shadowText(A.fText, txt, 0, 290, W, 'center', 1, 0.93, 0.82, a)
  shadowText(A.fText, 'La noche cae sobre la Villa. Continuará…', 0, 340, W, 'center', 1, 0.93, 0.82, a)
  if G.endT > 1.5 then
    local msg = ui.mode == 'touch' and 'Toca para volver a jugar' or 'Pulsa Intro o A para volver a jugar'
    shadowText(A.fBig, msg, 0, 450, W, 'center', 1, 0.95, 0.85, 0.55+0.45*sin(t*3.5))
  end
end

A.PAL = PAL
return A
