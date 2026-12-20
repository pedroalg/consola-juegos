-- Personajes y objetos, dibujados con curvas y animados por código.
local D = require 'draw'
local g = love.graphics
local hex, mix, col, vr, r, grad = D.hex, D.mix, D.col, D.vr, D.r, D.grad
local sin, cos, abs, max, min = math.sin, math.cos, math.abs, math.max, math.min
local A = {}
local INK = '#241430'

-- Dibuja primero la silueta (contorno) y luego el color
local out = false
local function shape(a, b, p, x0, y0, x1, y1)
  local c = D.curve(p, 5)
  if out then col(INK); g.setLineWidth(1.5); g.polygon('line', c); D.fill(c)
  else grad(a, b, x0, y0, x1, y1); D.fill(c); grad() end
end
local function ell(a, b, x, y, rx, ry)
  if out then col(INK); g.ellipse('fill', x, y, rx+.75, ry+.75, 32)
  else grad(a, b, x-rx*.3, y-ry, x+rx*.2, y+ry); g.ellipse('fill', x, y, rx, ry, 32); grad() end
end
local function limb(a, b, x0, y0, x1, y1, w, foot)
  local dx, dy = x1-x0, y1-y0; local l = max(.01, math.sqrt(dx*dx+dy*dy)); local nx, ny = -dy/l*w/2, dx/l*w/2
  local e = out and .75 or 0
  if out then col(INK); g.setLineWidth(w+1.5); g.line(x0, y0, x1, y1); g.circle('fill', x1, y1, w/2+.75, 14)
  else grad(a, b, x0, y0, x1, y1); g.polygon('fill', x0+nx, y0+ny, x1+nx, y1+ny, x1-nx, y1-ny, x0-nx, y0-ny); g.circle('fill', x1, y1, w/2, 14); g.circle('fill', x0, y0, w/2, 14); grad() end
  if foot then ell(foot, foot, x1+.6, y1+.1, w*.62, w*.46) end
end
local function outlined(fn) out = true; fn(); out = false; fn() end

---------------------------------------------------------------- Bigotes
local O1, O2, OD, CR = '#ffb054', '#d9662c', '#b04a24', '#fff0d8'
-- pose: 'stand','walk','jump','fall','crouch','climb','sit'
function A.cat(x, y, face, pose, anim, t, o)
  o = o or {}
  g.push(); g.translate(x, y); g.scale(face*1.15, 1.15)
  local sq = o.sq or 0
  g.scale(1+sq, 1-sq)
  local ph = anim*math.pi/2
  local moving = pose == 'walk'
  local bob = moving and abs(cos(ph))*.8 or pose == 'stand' and sin(t*2.4)*.25 or 0
  local low = pose == 'crouch' and 3 or 0
  local lean = moving and .1 or pose == 'jump' and -.05 or pose == 'fall' and .1 or pose == 'crouch' and .22 or 0
  local JK1, JK2, JK3 = '#4a80e6', '#2a4ea8', '#1c3478'
  local TR1, TR2, TR3 = '#9a6a42', '#6a4428', '#4a2e1c'
  local SH1, SH2, SC1, SC2 = '#fff3dc', '#d8c4a4', '#f0545a', '#b02c3a'
  -- dos huesos: devuelve la articulación (rodilla o codo) entre a y b
  local function ik(ax, ay, bx, by, l1, l2, bend)
    local dx, dy = bx-ax, by-ay
    local d = math.sqrt(dx*dx+dy*dy)
    local m = l1+l2-.05
    if d > m then bx, by = ax+dx/d*m, ay+dy/d*m; dx, dy, d = bx-ax, by-ay, m end
    d = max(d, .3)
    local a = (l1*l1-l2*l2+d*d)/(2*d)
    local h = math.sqrt(max(0, l1*l1-a*a))
    return ax+dx/d*a-dy/d*h*bend, ay+dy/d*a+dx/d*h*bend, bx, by
  end
  -- tramo que se estrecha de w0 a w1
  local function taper(a, b, x0, y0, x1, y1, w0, w1)
    local dx, dy = x1-x0, y1-y0; local l = max(.01, math.sqrt(dx*dx+dy*dy)); local nx, ny = -dy/l, dx/l
    local e = out and .75 or 0
    w0, w1 = w0/2+e, w1/2+e
    if out then col(INK) else grad(a, b, x0+nx*w0, y0+ny*w0, x0-nx*w0, y0-ny*w0) end
    g.polygon('fill', x0+nx*w0, y0+ny*w0, x1+nx*w1, y1+ny*w1, x1-nx*w1, y1-ny*w1, x0-nx*w0, y0-ny*w0)
    g.circle('fill', x0, y0, w0, 16); g.circle('fill', x1, y1, w1, 16)
    if not out then grad() end
  end
  -- bajito y rechoncho: piernas cortas, tronco corto, cabeza grande
  local hipX, hipY = -.2, -6.6-bob+low
  local shX, shY = .5+lean*7, -12.6-bob+low*1.5
  -- la cabeza va un poco retrasada respecto al cuerpo: da sensación de peso
  local hbob = moving and abs(cos(ph-.5))*.8 or bob
  local hx, hy = 1.3+lean*10, -17.5-hbob+low*1.7
  local function foot(p)
    if pose == 'walk' then local s2, c2 = sin(ph+p), cos(ph+p); return s2*3.6, -max(0, c2)*2.2, c2 > 0 and .35*c2 or -.25*max(0, -s2) end
    if pose == 'climb' then local c2 = cos(ph+p); return .6+(p == 0 and 1.4 or -1.4), -1.2-c2*1.8, .3 end
    if pose == 'jump' then if p == 0 then return 3.4, -3.8, -.35 end return -3.4, -1.2, .7 end
    if pose == 'fall' then if p == 0 then return 2.6, -1, .45 end return -2.6, -2, .6 end
    if pose == 'crouch' then if p == 0 then return 3.2, 0, 0 end return -2.8, 0, 0 end
    return p == 0 and 1.9 or -1.6, 0, 0
  end
  local function leg(p, far)
    local fx, fy, fr = foot(p)
    local ax, ay = fx-.6, fy-2
    local kx, ky = ik(hipX+(far and .6 or -.4), hipY, ax, ay, 2.9, 2.9, -1)
    taper(far and TR2 or TR1, far and TR3 or TR2, hipX+(far and .6 or -.4), hipY, kx, ky, 4.6, 3.8)
    taper(far and TR2 or TR1, far and TR3 or TR2, kx, ky, ax, ay, 3.8, 3.1)
    g.push(); g.translate(fx, fy); g.rotate(fr); g.scale(1.12)
    shape(far and SH2 or SH1, SH2, {-2.3,0, -2.5,-1.7, -1.2,-2.9, .8,-2.8, 2.6,-1.9, 4.3,-1.3, 4.7,-.3, 4.2,0}, 0, -3, 0, 0)
    if not out then r('#ffffff', -2.2, -.75, 6.6, .75, .3); col(far and SC2 or SC1); g.polygon('fill', .2,-2.7, 1.3,-2.6, .6,-.8, -.5,-.8) end
    g.pop()
  end
  local function hand(side)
    if o.carry then return hx+side*3-.8, hy-7.6 end
    if pose == 'climb' then return shX+1.2+side*1.2, shY-5-sin(ph+(side > 0 and 0 or math.pi))*2.2 end
    if pose == 'jump' then if side > 0 then return shX+6, shY+.6 end return shX-4.4, shY+2.6 end
    if pose == 'fall' then return shX+side*6+.4, shY-1.4 end
    if pose == 'crouch' then return shX+(side > 0 and 3.4 or .2), shY+4.6 end
    local sw = moving and sin(ph+(side > 0 and math.pi or 0)) or 0
    return shX+sw*3.6+(side > 0 and 1 or -.8), shY+5.6-abs(sw)*1.3
  end
  local function arm(side, far)
    local ax, ay = shX+(far and .9 or -.5), shY+.8
    local tx, ty = hand(side)
    local l = o.carry and 5 or 3.2
    local ex, ey, hx2, hy2 = ik(ax, ay, tx, ty, l, l, ty < shY and -1 or 1)
    taper(far and JK2 or JK1, far and JK3 or JK2, ax, ay, ex, ey, 3.1, 2.7)
    taper(far and JK2 or JK1, far and JK3 or JK2, ex, ey, hx2, hy2, 2.7, 2.4)
    local dx, dy = hx2-ex, hy2-ey; local ll = max(.01, math.sqrt(dx*dx+dy*dy)); dx, dy = dx/ll, dy/ll
    if not out then col(JK3); g.setLineWidth(1.1); g.line(hx2-dx*.4-dy*1.4, hy2-dy*.4+dx*1.4, hx2-dx*.4+dy*1.4, hy2-dy*.4-dx*1.4) end
    ell(far and O2 or O1, far and OD or O2, hx2+dx*1.3, hy2+dy*1.3, 1.7, 1.6)
    if not out then col(hex(OD, .5)); g.setLineWidth(.3); for _, k2 in ipairs{-.5, .5} do g.line(hx2+dx*2.2-dy*k2, hy2+dy*2.2+dx*k2, hx2+dx*3.2-dy*k2, hy2+dy*3.2+dx*k2) end end
  end
  outlined(function()
    -- cola a rayas que se riza hacia arriba
    local n = 12
    local px, py, a = hipX-2.8, hipY+.2, pose == 'fall' and 2.7 or pose == 'jump' and 3.7 or 3.45
    for i = 0, n do
      local k = i/n
      local w = 1.8-.5*k
      if out then col(INK); g.circle('fill', px, py, w+.75, 12)
      else col(i%4 >= 2 and OD or mix(O2, O1, k)); if i > n-3 then col(CR) end g.circle('fill', px, py, w, 14) end
      a = a-(pose == 'jump' and .12 or .26)+sin(t*2.6-k*3.4)*.07*(moving and 1.6 or 1)
      px, py = px+cos(a)*1.1, py-sin(a)*1.1
    end
  end)
  outlined(function() arm(-1, true) end)
  outlined(function() leg(math.pi, true) end)
  outlined(function() leg(0, false) end)
  -- tronco: camiseta, cazadora abierta y cinturilla
  local wx, wy = hipX, hipY
  local TH = shY-hipY -- alto del tronco (negativo)
  local function tp(px, py) local k = py/-9.2; return wx+px*1.1+(shX-.4-wx)*k, wy+py/-9.2*(-TH)*-1*(-1) end
  tp = function(px, py) local k = math.max(-.2, py/-9.2); return wx+px*1.1+(shX-.4-wx)*k, wy+k*TH*1.12 end
  local function torso(a, b, pts) local q = {}; for k2 = 1, #pts, 2 do q[k2], q[k2+1] = tp(pts[k2], pts[k2+1]) end shape(a, b, q, wx-3, wy+TH, wx+4, wy) end
  outlined(function()
    torso(TR1, TR2, {-3.5,-2.2, 3.5,-2.2, 3.8,.2, 2,1.5, -2,1.5, -3.9,.2})
    torso(JK1, JK2, {-2.6,-10, -4,-7.2, -4.1,-3.6, -3.9,-1.3, 3.7,-1.3, 4.3,-4, 4,-7.4, 2.6,-10})
  end)
  torso('#fffaf0', '#e6d8c0', {.9,-9.6, 3.3,-9.2, 3.9,-5, 3.5,-1.5, 1.5,-1.5})
  local x1, y1 = tp(.9, -9.6); local x2, y2 = tp(1.5, -1.5)
  col(JK3); g.setLineWidth(.55); g.line(x1, y1, x2, y2)
  torso(JK3, JK3, {-3.9,-2.3, 1.4,-2.3, 1.5,-1.2, -3.9,-1.2})
  col(hex('#ffffff', .22)); local gx, gy = tp(-3.2, -8); local gx2, gy2 = tp(-3.4, -3.4); g.setLineWidth(.8); g.line(gx, gy, gx2, gy2)
  -- cuello de pelo y pañuelo: unen el tronco con la cabeza
  local cx, cy = tp(.5, -9.4)
  outlined(function() taper(O1, O2, cx, cy+.6, hx-.8, hy+2, 4.2, 3.8) end)
  outlined(function()
    shape(SC1, SC2, {cx-3.3,cy-1.5, cx+3.2,cy-1.9, cx+3.7,cy+.2, cx+1.2,cy+1.4, cx-3,cy+.7}, cx, cy-1.6, cx, cy+1.4)
    shape(SC1, SC2, {cx+1.4,cy+.4, cx+3.4,cy+.8, cx+4+sin(t*3)*.4,cy+3.6, cx+2.2,cy+3.2}, cx, cy, cx, cy+4)
  end)
  local behind = o.carry or pose == 'climb'
  if behind then outlined(function() arm(1, false) end) end

  -- cabeza de tres cuartos, con morro, cejas y boca según lo que le pase
  local mood = o.hurt and 'hurt' or pose == 'fall' and 'scared' or pose == 'jump' and 'wow' or (moving or pose == 'climb' or o.carry) and 'brave' or pose == 'crouch' and 'sly' or 'happy'
  g.push(); g.translate(hx, hy)
  g.rotate(lean*.4+(pose == 'stand' and sin(t*.9)*.05 or 0)+(moving and sin(ph*2)*.03 or 0)+(pose == 'fall' and -.12 or 0)+(pose == 'climb' and -.25 or 0))
  g.scale(.8)
  local earT = mood == 'scared' and .25 or mood == 'hurt' and .35 or sin(t*1.3)*.04
  outlined(function()
    -- oreja lejana
    g.push(); g.translate(2.4, -4.2); g.rotate(earT*.6); shape(O2, OD, {-1.4,.6, .2,-4.4, 2.6,.2}, 0, -4.4, 0, .6); g.pop()
    -- cráneo con mofletes de pelo
    shape(O1, O2, {-5.5,-.4, -4.6,-3.6, -1.6,-5.4, 2.2,-5, 4.8,-3, 5.4,-.8, 6.9,.5, 7.1,1.9, 5.6,3.5, 2.6,4.5, -1.2,4.6, -3.4,4.9, -3.9,3.6, -6.3,3.9, -5.2,2}, -1, -5.4, 1, 4.8)
    -- oreja cercana
    g.push(); g.translate(-3, -3.6); g.rotate(-earT); shape(O1, O2, {-1.9,.9, -1.5,-5.6, 2.4,-.4}, 0, -5.6, 0, .9); g.pop()
  end)
  g.push(); g.translate(-3, -3.6); g.rotate(-earT); col('#ff9fa8', .9); D.blob({-1.1,.1, -1,-3.9, 1.2,-.4}, 4); g.pop()
  col(hex(OD, .85)); g.setLineWidth(.8); for _, sx in ipairs{-2.2, -1, .2} do g.line(sx, -5.2, sx+.1, -4.5) end
  for _, yy in ipairs{.6, 1.9} do g.line(-5.2, yy, -3.7, yy+.2) end
  -- morro claro que sobresale
  grad(CR, '#f0d0a8', 0, 0, 0, 4.4); D.blob{1.6,1.2, 3.6,-.2, 5.6,.1, 7,1, 7,2.2, 5.6,3.5, 2.8,4.4, .4,3.6}; grad()
  -- ojos grandes (el lejano, más estrecho)
  local function eye(ex, ey, rx, ry)
    if mood == 'hurt' then col(INK); g.setLineWidth(.7); g.line(ex-1.1,ey-1, ex+.8,ey, ex-1.1,ey+1) return end
    if (t%3.4) < .11 and mood ~= 'scared' then col(INK); g.setLineWidth(.6); g.line(ex-rx,ey, ex,ey+.5, ex+rx,ey) return end
    local op = mood == 'scared' and 1.15 or mood == 'wow' and 1.1 or mood == 'sly' and .72 or 1
    col(INK); g.ellipse('fill', ex, ey, rx+.4, ry*op+.4, 24)
    col('#ffffff'); g.ellipse('fill', ex, ey, rx, ry*op, 24)
    grad('#d8ff7a', '#3fae50', ex, ey-ry, ex, ey+ry); g.ellipse('fill', ex+rx*.22, ey+.1, rx*.74, ry*op*.82, 24); grad()
    col('#1a1026'); g.ellipse('fill', ex+rx*.36, ey+.15, rx*(mood == 'scared' and .28 or .42), ry*op*(mood == 'scared' and .4 or .6), 18)
    col('#ffffff'); g.circle('fill', ex+rx*.05, ey-ry*.4, rx*.26, 10)
    if mood == 'sly' or mood == 'brave' then col(O1); g.polygon('fill', ex-rx-.6, ey-ry*op-.6, ex+rx+.6, ey-ry*op-.6, ex+rx+.6, ey-ry*op*(mood == 'sly' and .3 or .55), ex-rx-.6, ey-ry*op*(mood == 'sly' and .5 or .9)) end
  end
  eye(4.1, -1.3, 1.15, 2); eye(.7, -1, 1.8, 2.35)
  -- cejas
  col(INK); g.setLineWidth(.55)
  if mood == 'brave' or mood == 'sly' then g.line(-1,-4, 2.4,-3.2); g.line(3.5,-3.2, 5.1,-3.7)
  elseif mood == 'scared' or mood == 'hurt' then g.line(-1.2,-3.6, 1.8,-4.7); g.line(3.4,-4.6, 5.2,-3.9)
  elseif mood == 'wow' then g.line(-1,-4.4, .7,-5, 2.2,-4.5); g.line(3.5,-4.5, 4.3,-4.9, 5.2,-4.4)
  else g.line(-.9,-4, .7,-4.5, 2.2,-4.1); g.line(3.5,-4.1, 4.3,-4.4, 5.1,-4) end
  -- nariz y boca
  col('#f0708a'); D.blob({6.1,.5, 7.3,.7, 6.8,1.7}, 4)
  col(INK); g.setLineWidth(.45); g.line(6.7,1.6, 6.5,2.3)
  if mood == 'wow' or mood == 'scared' then
    col(INK); D.blob({3.6,2.5, 6.4,2.3, 6,4.3+(mood == 'wow' and .5 or 0), 4,4.2}, 4)
    col('#e0606a'); D.blob({4.2,3.4, 5.8,3.3, 5.6,4.1, 4.4,4}, 4)
    if mood == 'wow' then col('#ffffff'); g.polygon('fill', 5.5,2.45, 6.2,2.4, 5.9,3.1) end
  elseif mood == 'hurt' then g.setLineWidth(.5); g.line(3.4,3.2, 4.2,2.7, 5,3.2, 5.8,2.7, 6.5,3.1)
  else
    g.setLineWidth(.5); g.line(6.5,2.3, 5.2,3, 3.6,2.8, 2.7,2.1)
    if mood == 'brave' then col('#ffffff'); g.polygon('fill', 5.3,2.9, 5.9,2.7, 5.7,3.5) end
  end
  col(hex(INK, .5)); for _, d2 in ipairs{{4.1,1.9},{4.9,2.3},{4.3,2.7}} do g.circle('fill', d2[1], d2[2], .16, 6) end
  -- bigotes
  col(hex('#fff8ea', .95)); g.setLineWidth(.32)
  for _, w in ipairs{-.5, .3, 1.1} do g.line(4.2,2.1+w*.4, .2,1.9+w*1.5+sin(t*3)*.15, -1.6,2.2+w*1.8); g.line(6.2,2.2+w*.3, 9.6,1.4+w*1.3-sin(t*3)*.15) end
  g.pop()
  if not behind then outlined(function() arm(1, false) end) end
  g.pop()
end

---------------------------------------------------------------- perro
function A.dog(e, x, y, t)
  g.push(); g.translate(x+e.w/2, y+e.h); g.scale(e.dir*1.16, 1.16)
  if e.dead then g.translate(0, -6); g.scale(1, -1); g.translate(0, 6) end
  local ph, st = e.anim*math.pi, e.stun > 0
  local bob = st and 0 or abs(sin(ph))*.6
  local F1, F2, FD, LT = '#b98058', '#744630', '#4c2c26', '#f0d2a6'
  if A.dogSkin == 'guard' then F1, F2, FD, LT = '#6a6478', '#3a3648', '#24202e', '#b8b0c0'
  elseif A.dogSkin == 'jackal' then F1, F2, FD, LT = '#d8a860', '#9a6a34', '#5a3a1c', '#f8e4b8' end
  local function lg(x0, p, far) local fx = x0+(st and 0 or sin(ph+p)*2.6); limb(far and FD or F2, far and FD or F1, x0, -5, fx, -1.2-(st and 0 or max(0, cos(ph+p))*1.4), 2.8, far and '#a98a72' or LT) end
  outlined(function()
    local w = sin(t*(e.chasing and 22 or 7))*.5
    limb(F2, F1, -8.4, -9, -11.6, -12.4+w*2, 1.7)
    lg(-4.6, 3.14, true); lg(5, 0, true)
    shape(F1, F2, {-9,-7.4-bob, -7,-10.6-bob, 0,-10.8-bob, 6,-11.8-bob, 8,-8-bob, 6,-3.8, 0,-3.4, -7,-3.8}, 0, -11.5, 0, -3)
    if not out then col(hex(LT, .8)); D.blob{5.6,-9, 7,-7, 5,-4.2, 0,-3.7, 3,-5.4}; col(hex(FD, .6)); D.blob{-4,-10.6-bob, 1,-10.7-bob, 1.4,-8, -1.6,-7, -4.4,-8.4} end
    lg(-6.6, 0, false); lg(3.4, 3.14, false)
    shape('#f2545b', '#b02a3c', {4.4,-11.4-bob, 8.6,-9-bob, 7.8,-7.2-bob, 3.8,-9.2-bob}, 0, -11, 0, -7)
  end)
  g.push(); g.translate(8, -12.2-bob+(st and 1.4 or 0)); g.rotate(st and .2 or e.chasing and -.08 or 0)
  local jaw = e.chasing and not st and 1.2+abs(sin(t*18))*1.2 or 0
  outlined(function()
    if jaw > 0 then shape('#8a4a44', '#6a2c34', {1,2, 7,1.8, 6.4,3+jaw, 2,3.2+jaw}, 0, 1, 0, 5) end
    shape(F1, F2, {-4.2,0, -3,-4, 1,-4.8, 4,-3, 4.4,1, 1,3.6, -3,3}, 0, -5, 0, 3.6)
    shape(LT, '#c99a70', {2.4,-1.2, 6.4,-1.4, 8.4,0, 8,2, 4,2.9, 1.6,1.8}, 0, -1.6, 0, 3)
  end)
  if jaw > 0 then col('#ffffff'); g.polygon('fill', 5.8,2, 7.2,1.9, 6.5,3.5); g.polygon('fill', 3,2.6, 4.2,2.6, 3.6,3.9) end
  col('#241430'); D.blob({6.8,-1.8, 8.7,-1.4, 8.3,.2, 7,0}, 4)
  if st then col(INK); g.setLineWidth(.6); g.line(1.4,-2.6, 3.2,-.9); g.line(3.2,-2.6, 1.4,-.9)
  else col('#ffffff'); g.ellipse('fill', 2.3, -1.8, 1.25, 1.35, 18); col('#1a1026'); g.circle('fill', 2.8, -1.7, .75, 12); col(INK); g.setLineWidth(.75); g.line(.8, e.chasing and -3.9 or -3.6, 3.6, e.chasing and -2.7 or -3.7) end
  outlined(function() shape(FD, '#2f1a20', {-3.6,-4, -.8,-4.4, -.4,-.6, -2.2,2.4, -4.4,1}, 0, -4, 0, 2) end)
  g.pop()
  if st and not e.dead then for i = 0, 2 do A.star(6+cos(t*5+i*2.1)*7, -20+sin(t*5+i*2.1)*2, 1.8, '#ffe27a') end end
  g.pop()
end
function A.star(x, y, s, c, a)
  local p = {}
  for i = 0, 9 do local rr = i%2 == 0 and s or s*.45; local k = -math.pi/2+i*math.pi/5+(a or 0); p[#p+1] = x+cos(k)*rr; p[#p+1] = y+sin(k)*rr end
  col(c); D.fill(p)
end
---------------------------------------------------------------- rata
function A.rat(e, x, y, t)
  if A.ratSkin == 'crab' then return A.crab(e, x, y, t) elseif A.ratSkin == 'scarab' then return A.scarab(e, x, y, t) end
  g.push(); g.translate(x+e.w/2, y+e.h); g.scale(e.dir*1.2, 1.2)
  if e.dead then g.translate(0, -3); g.scale(1, -1); g.translate(0, 3) end
  local ph = e.anim*math.pi
  local tail = {}
  for i = 0, 8 do tail[#tail+1] = -4.5-i*.95; tail[#tail+1] = -2.2-sin(i*.7-t*9)*(i*.16) end
  col(INK); g.setLineWidth(1.7); g.line(tail); col('#f0a0b0'); g.setLineWidth(.85); g.line(tail)
  outlined(function()
    for i, lx in ipairs{-2.8, 2.2} do limb('#8a88a8', '#6a6888', lx, -2, lx+sin(ph+i*3)*1.5, -.6, 1.2, '#f0a0b0') end
    shape('#b5b4cf', '#69678a', {-5,-2.6, -3,-5.4, 1,-5.6, 4.4,-4.2, 7,-2, 4,-.9, -3,-.8}, 0, -5.6, 0, -.8)
    ell('#f4b6c0', '#c98a9c', 2.2, -5.6, 1.35, 1.45)
  end)
  col('#1a1026'); g.circle('fill', 4.4, -3.4, .62, 10); col('#ffffff'); g.circle('fill', 4.6, -3.6, .22, 8)
  col('#f0708a'); g.circle('fill', 7, -2.1, .65, 10)
  col(hex('#ffffff', .7)); g.setLineWidth(.25); g.line(5.8,-2, 8,-3.2); g.line(5.8,-1.8, 8.2,-1.6)
  g.pop()
end
function A.crab(e, x, y, t)
  g.push(); g.translate(x+e.w/2, y+e.h); g.scale(1.2, 1.2)
  if e.dead then g.translate(0, -3); g.scale(1, -1); g.translate(0, 3) end
  local ph = e.anim*math.pi
  col(INK); g.setLineWidth(1.6)
  for i = -1, 1, 2 do for k = 0, 2 do local lx = i*(2+k*1.6); g.line(lx, -2.4, lx+i*2.4, -.2+math.sin(ph+k)*.6*i) end end
  col('#e05a3a'); g.setLineWidth(.8)
  for i = -1, 1, 2 do for k = 0, 2 do local lx = i*(2+k*1.6); g.line(lx, -2.4, lx+i*2.4, -.2+math.sin(ph+k)*.6*i) end end
  outlined(function()
    ell('#ff7a50', '#b0301c', 0, -3.6, 5.4, 3)
    for i = -1, 1, 2 do local cy = -6.4+math.sin(t*6+i)*.5; ell('#ff8a5a', '#c0402a', i*6.4, cy, 2, 1.6); limb('#e05a3a', '#c0402a', i*4, -4, i*6, cy+.6, 1) end
  end)
  for i = -1, 1, 2 do r(INK, i*1.6-.3, -8.2, .6, 2.4); col('#ffffff'); g.circle('fill', i*1.6, -8.4, .9, 10); col('#1a1026'); g.circle('fill', i*1.6, -8.4, .45, 8) end
  g.pop()
end
function A.scarab(e, x, y, t)
  g.push(); g.translate(x+e.w/2, y+e.h); g.scale(e.dir*1.2, 1.2)
  if e.dead then g.translate(0, -3); g.scale(1, -1); g.translate(0, 3) end
  local ph = e.anim*math.pi
  col(INK); g.setLineWidth(.9)
  for k = 0, 2 do local lx = -3+k*2.6; g.line(lx, -2, lx-1+math.sin(ph+k*2)*1.2, 0) end
  outlined(function()
    ell('#3a8a7a', '#123a40', -.6, -3.6, 4.8, 3.2)
    ell('#2a6a6a', '#0e2a30', 4.4, -3.2, 1.9, 1.7)
  end)
  col(hex('#9af0d0', .6)); g.ellipse('fill', -1.8, -5.2, 2, .7); col(INK); g.setLineWidth(.4); g.line(-.6, -6.6, -.6, -.6)
  col('#ffd860'); g.circle('fill', 5, -3.6, .5, 8)
  g.pop()
end
---------------------------------------------------------------- vecina y maceta
function A.pot(x, y, rot)
  g.push(); g.translate(x, y); g.rotate(rot or 0)
  outlined(function()
    for i = -1, 1 do ell('#7fd080', '#2f7a4a', i*2, -5.2+abs(i), 1.5, 2.6) end
    shape('#e8834e', '#9c4326', {-3.4,-2.6, 3.4,-2.6, 2.6,4, -2.6,4}, 0, -2.6, 0, 4)
    if out then r(INK, -4.9, -4.2, 9.8, 3.6, .8) else vr('#ffa268', '#c25e34', -4.2, -3.5, 8.4, 2.2, .6) end
  end)
  col('#ff7f9e'); g.circle('fill', 0, -7.6, 1.5, 14); col('#ffe27a'); g.circle('fill', 0, -7.6, .6, 10)
  g.pop()
end
function A.neighbour(e, x, y, t)
  if e.dead then -- persiana cerrada
    vr('#4f9a78', '#234f48', x, y, 14, 21, .4); col(hex('#12302e', .6)); g.setLineWidth(.6); for i = 1.5, 20, 2 do g.line(x+.6, y+i, x+13.4, y+i) end
    return
  end
  if e.show <= 0 then return end
  vr('#fff0b4', '#f6a545', x, y, 14, 21); D.glow('#ffb04e', x+7, y+10, 34, .4)
  local a = min(1, (40-e.show)/6, e.show/6)
  g.stencil(function() g.rectangle('fill', x-8, y-14, 30, 35) end, 'replace', 1); g.setStencilTest('greater', 0)
  g.push(); g.translate(x+7, y+21+(1-a)*14)
  outlined(function()
    shape('#a86ad0', '#5a3490', {-6,2, -5.6,-6, -2,-8.6, 2,-8.6, 5.6,-6, 6,2}, 0, -8, 0, 2)
    if e.show > 18 then limb('#a86ad0', '#ffd0a8', -5, -5.6, -4.2, -19, 2, '#ffd0a8'); limb('#a86ad0', '#ffd0a8', 5, -5.6, 4.2, -19, 2, '#ffd0a8')
    else limb('#a86ad0', '#ffd0a8', -5, -5.6, -6, 1, 2); limb('#a86ad0', '#ffd0a8', 5, -5.6, 6, 1, 2) end
    for _, sx in ipairs{-1, 1} do shape('#e8d8c8', '#a89888', {sx*3,-13.4, sx*7.4,-12.6, sx*7,-11, sx*3.2,-11.6}, 0, -13, 0, -11) end
    ell('#f4f4fa', '#b8bad8', 0, -14.6, 5.4, 4.6)
    ell('#efe2d4', '#c8b4a0', 0, -11.6, 3.6, 4.4)
    for i = -1, 1 do ell('#ff9ac0', '#d05a90', i*2.9, -17.4+abs(i)*1.1, 1.6, 1.3) end
  end)
  col(INK); g.setLineWidth(.6); g.line(-2.8,-13.6, -.8,-12.8); g.line(2.8,-13.6, .8,-12.8)
  g.circle('fill', -1.6, -12, .55, 10); g.circle('fill', 1.6, -12, .55, 10); col('#a83048'); g.ellipse('fill', 0, -9.8, 1.3, e.show > 18 and 1 or .5, 14)
  g.pop()
  if e.show > 18 then A.pot(x+7, y+21+(1-a)*14-23, 0) end
  g.setStencilTest()
  vr('#f1e3c3', '#9d8a6c', x-3.4, y+21, 20.8, 2.6, .6)
end
---------------------------------------------------------------- objetos
function A.crate(x, y, rot, carried)
  g.push(); g.translate(x+7, y+7); g.rotate(rot or 0); g.translate(-7, -7)
  r(INK, -.7, -.7, 15.4, 15.4, 1.8)
  vr('#e6a862', '#9c6234', 0, 0, 14, 14, 1.2)
  col(hex('#5a3018', .5)); g.setLineWidth(.5); for i = 1, 3 do g.line(1, i*3.5, 13, i*3.5) end
  grad('#f4c07c', '#a86a38', 0, 2, 0, 12); g.polygon('fill', 2, 9.6, 9.6, 2, 12, 2, 12, 4.4, 4.4, 12, 2, 12); grad()
  for _, b in ipairs{{0,0,14,2.4},{0,11.6,14,2.4},{0,0,2.4,14},{11.6,0,2.4,14}} do vr('#ffcf8e', '#b0713c', b[1], b[2], b[3], b[4], .8) end
  col('#5a3a2c'); for _, p in ipairs{{1.2,1.2},{12.8,1.2},{1.2,12.8},{12.8,12.8}} do g.circle('fill', p[1], p[2], .5, 8) end
  r(hex('#e6ecff', .55), .6, .1, 12.8, .6, .3)
  g.pop()
end
function A.fish(x, y, t)
  local by = sin(t*3+x)*1.4
  D.glow('#7fc8ff', x+6, y+4+by, 15, .45)
  g.push(); g.translate(x+6, y+4+by); g.rotate(sin(t*2+x)*.12)
  outlined(function()
    shape('#9adcff', '#4a8ee0', {3.6,0, 7,-3.4, 6.2,0, 7,3.4}, 0, -3, 0, 3)
    shape('#d8f4ff', '#4f9ae8', {-6.4,.2, -3.6,-2.7, .6,-3, 4.4,0, .6,3, -3.6,2.8}, 0, -3, 0, 3)
  end)
  col(hex('#2f6fc0', .5)); g.setLineWidth(.45); for i = 0, 2 do g.arc('line', 'open', -1.2+i*1.7, 0, 1.6, -1, 1) end
  col('#1a1026'); g.circle('fill', -4, -.5, .75, 12); col('#ffffff'); g.circle('fill', -4.2, -.8, .28, 8); r(hex('#ffffff', .6), -3, -2.1, 4, .7, .3)
  g.pop()
end
function A.milk(x, y, t)
  local by = sin(t*3+x)*1.4
  D.glow('#ffffff', x+3, y+5+by, 16, .4)
  g.push(); g.translate(x+3, y+5+by); g.rotate(sin(t*1.8)*.08); g.scale(1.1)
  outlined(function() shape('#ffffff', '#c6cfee', {-1.6,-5, 1.6,-5, 1.7,-3, 3.4,-.8, 3.4,5, -3.4,5, -3.4,-.8, -1.7,-3}, 0, -5, 0, 5); if out then r(INK, -2.7, -7.2, 5.4, 2.9, .7) else vr('#6fb4ff', '#2f68c8', -2, -6.5, 4, 1.8, .5) end end)
  vr('#6fb4ff', '#3a78d8', -3.3, .4, 6.6, 2.8); r(hex('#ffffff', .9), -2.5, -1.2, .8, 5.6, .4)
  g.pop()
end
function A.lamp(x, b, on, t, kind)
  if kind == 'torch' or kind == 'lantern' or kind == 'bulb' then
    local hy = b-40
    if on then
      D.glow(kind == 'bulb' and '#d0f0ff' or '#ff9a3c', x, hy, 80, .4); D.glow('#ffd070', x, hy, 18, .5); D.glow('#ffa040', x, b+1, 40, .35, 7)
    end
    vr('#5a4a3a', '#2a1e18', x-1.6, hy, 3.2, b-hy); vr('#4a3a2a', '#221810', x-4.5, b-4, 9, 4, 1)
    if kind == 'torch' then
      vr('#8a6a40', '#3a2a18', x-4, hy-3, 8, 5, 1.5)
      if on then local fl = 1+.15*sin(t*21+x); grad('#fff4b0', '#ff6a20', 0, hy-14*fl, 0, hy); g.polygon('fill', x-4, hy-2, x+4, hy-2, x+sin(t*9+x)*1.5, hy-14*fl); grad()
      else col('#3a3040'); g.circle('fill', x, hy-4, 2.4) end
    elseif kind == 'lantern' then
      col('#3a2a30'); g.polygon('fill', x-5, hy-14, x, hy-20, x+5, hy-14)
      vr(on and '#fff0b0' or '#6a6080', on and '#f09040' or '#3a3450', x-4, hy-14, 8, 12, 2)
      col('#3a2a30'); g.setLineWidth(.7); g.line(x, hy-14, x, hy-2); g.rectangle('fill', x-5, hy-2.5, 10, 2)
    else
      col('#3a4a50'); g.circle('fill', x, hy-6, 5.4)
      col(on and '#f0fbff' or '#6a7a88'); g.circle('fill', x, hy-6, 4)
      col('#2a3a40'); g.setLineWidth(.8); g.line(x-5, hy-6, x+5, hy-6); g.line(x, hy-11, x, hy-1)
    end
    return
  end
  if on then
    grad(hex('#ffb44a', .30), hex('#ff9a3a', .03), 0, b-46, 0, b+1); g.setBlendMode('add'); g.polygon('fill', x-4, b-47, x+4, b-47, x+32, b+1, x-32, b+1); g.setBlendMode('alpha'); grad()
    D.glow('#ff9a3c', x, b-52, 88, .42); D.glow('#ffb654', x, b-52, 20, .45); D.glow('#ffa040', x, b+1, 44, .4, 7)
  end
  D.hr('#5a668e', '#1a2040', x-1.4, b-46, 2.8, 46); vr('#4a5680', '#161b38', x-4.5, b-5, 9, 5, 1.2); vr('#4a5680', '#222a50', x-2.4, b-18, 4.8, 2.4, .8)
  col('#222a50'); g.setLineWidth(1.2); g.line(x-5, b-45, x+5, b-45)
  grad(on and '#fffbe0' or '#7f88b8', on and '#ffd070' or '#3c4470', 0, b-58, 0, b-46); g.polygon('fill', x-5, b-58, x+5, b-58, x+3.4, b-46, x-3.4, b-46); grad()
  col('#222a50'); g.setLineWidth(.8); g.line(x, b-58, x, b-46); g.polygon('fill', x-6.4, b-57.6, x, b-64, x+6.4, b-57.6); g.circle('fill', x, b-64.6, 1.1, 12)
end
function A.heart(x, y, s, full)
  g.push(); g.translate(x, y); g.scale(s)
  outlined(function() shape(full and '#ff8a94' or '#4a3f78', full and '#e0304e' or '#2c2456', {0,-2.4, 2.4,-4.2, 4.9,-2.4, 4.2,.8, 0,4.4, -4.2,.8, -4.9,-2.4, -2.4,-4.2}, 0, -4, 0, 4.4) end)
  if full then col(hex('#ffffff', .75)); g.ellipse('fill', -2.4, -2.2, 1.1, .75, 12) end
  g.pop()
end
function A.part(p)
  local a = min(1, p.l/18)
  if p.kind == 'dust' then col(hex('#c9c6ee', .4*p.l/24)); g.circle('fill', p.x, p.y, (2.2-p.l/24)*p.s*1.3, 14)
  elseif p.kind == 'star' then A.star(p.x, p.y, 2.2*p.s, hex('#ffe27a', a), p.r)
  elseif p.kind == 'spark' then D.glow('#bfe8ff', p.x, p.y, 4*p.s, a); col(hex('#ffffff', a)); g.circle('fill', p.x, p.y, .6*p.s, 8)
  else g.push(); g.translate(p.x, p.y); g.rotate(p.r*2); col(hex('#d0693c', a)); g.polygon('fill', -1.6*p.s, -1, 1.5*p.s, -1.3, .6, 1.6*p.s); g.pop() end
end

---------------------------------------------------------------- vecinos animales, de pie y vestidos
-- Cada tipo: pelo (claro, oscuro), ropa de arriba, pantalón, zapatos y cabeza.
local KINDS = {
  dog    = {fur={'#c08a5e', '#7a4a30'}, top={'#e0504a', '#9a2a30'}, legs={'#4a6ab0', '#2a3a70'}, shoe='#3a2a2a', head='dog', big=true},
  guard  = {fur={'#8a8494', '#4a4458'}, top={'#34447a', '#1a2246'}, legs={'#5a5a68', '#33333e'}, shoe='#1a1a22', head='dog', cap=true, badge=true, big=true},
  jackal = {fur={'#e0b06a', '#9a6a34'}, top={'#f0e0c0', '#b8a07a'}, legs={'#f0e0c0', '#b8a07a'}, shoe='#7a4a2a', head='jackal', robe=true, scarf='#3a8ad0', big=true},
  rat    = {fur={'#b8b6d0', '#6a688a'}, top={'#5aa060', '#2a6a3a'}, legs={'#8a6040', '#5a3a24'}, shoe='#3a2a2a', head='rat'},
  crab   = {fur={'#ff7a50', '#b0301c'}, top={'#f4f4ff', '#c0c4e0'}, legs={'#e05050', '#a02a30'}, shoe='#2a2a3a', head='crab', stripes=true},
  scarab = {fur={'#3a9a8a', '#123a40'}, top={'#8a4ac0', '#4a2270'}, legs={'#3a3048', '#1a1424'}, shoe='#d8b048', head='scarab'},
}
local function head(k, sp, hx, hy, t, st, mad, jaw)
  local F1, F2 = sp.fur[1], sp.fur[2]
  g.push(); g.translate(hx, hy)
  if sp.head == 'dog' or sp.head == 'jackal' then
    local j = sp.head == 'jackal'
    outlined(function()
      if j then shape(F1, F2, {-3.4,-2.4, -2.2,-9.6, .2,-3.4}, 0, -9, 0, -2); shape(F1, F2, {-.4,-3, 1.6,-9.2, 2.6,-2.6}, 0, -9, 0, -2)
      elseif not sp.cap then shape(F2, '#3a2418', {-3.6,-2.6, -1,-3.8, -.6,1, -2.6,3.8, -4.6,1.4}, 0, -3, 0, 3) end
      if jaw > 0 then shape('#8a4a44', '#6a2c34', {1.4,2, 6.6,1.8, 6,3+jaw, 2,3.2+jaw}, 0, 1, 0, 5) end
      ell(F1, F2, 0, -.4, 4.2, 4)
      shape(sp.head == 'jackal' and '#f8e4b8' or '#f0d2a6', '#c99a70', {1.6,-1.4, j and 7.6 or 6.2,-.8, j and 8.2 or 7,.8, 6,2.4, 2.4,2.6, 1,1}, 0, -1.4, 0, 2.6)
      if sp.cap then shape('#34447a', '#1a2246', {-4.4,-1.6, -3.6,-5, 0,-5.8, 3.6,-4.6, 4.2,-2, 7.4,-1.6, 7.2,-.8, -4.4,-.8}, 0, -6, 0, -1) end
    end)
    col('#241430'); D.blob({j and 7.4 or 6.2,-1.2, j and 8.8 or 7.6,-.8, j and 8.4 or 7.3,.6, j and 7.2 or 6.2,.4}, 4)
    if sp.cap then col('#ffd860'); g.circle('fill', 0, -4, .8, 10) end
  elseif sp.head == 'rat' then
    outlined(function()
      ell(F1, F2, -1.8, -3.2, 2.4, 2.4)
      shape(F1, F2, {-3,-1.6, -1,-3.4, 2,-3, 5.6,.2, 2.4,2, -2.4,2}, 0, -3, 0, 2)
    end)
    col('#f4b6c0'); g.ellipse('fill', -1.8, -3.2, 1.4, 1.4)
    col('#f0708a'); g.circle('fill', 5.6, .1, .7, 10)
    col(hex('#ffffff', .7)); g.setLineWidth(.25); g.line(4.4,.4, 6.8,-.8); g.line(4.4,.6, 7,.8)
  elseif sp.head == 'crab' then
    outlined(function()
      for _, i in ipairs{-1.4, 1.6} do limb(F1, F2, i, -1, i*1.2, -4.6, .9) end
      ell(F1, F2, 0, 0, 5.2, 3.2)
    end)
    for _, i in ipairs{-1.4, 1.6} do col('#ffffff'); g.circle('fill', i*1.2, -5.2, 1.1, 12); col('#1a1026'); g.circle('fill', i*1.2+.3, -5.2, .55, 8) end
    if st then col('#241430'); g.setLineWidth(.5); g.line(-1.4, .6, 1.6, .6) else col('#241430'); g.setLineWidth(.5); g.arc('line', 'open', .4, .4, 1.6, .3, 2.8) end
    g.pop(); return
  elseif sp.head == 'scarab' then
    outlined(function()
      col(INK); g.setLineWidth(out and 1.4 or .7); if not out then col(F2) end
      g.line(1, -2.4, 2.6, -6, 4.4, -6.6); g.line(-.4, -2.6, -.4, -6.4, 1.4, -7.4)
      ell(F1, F2, .6, -.4, 3.6, 3.2)
    end)
    col(hex('#9af0d0', .6)); g.ellipse('fill', -.4, -2, 1.4, .6)
  end
  -- ojos
  local ex, ey = sp.head == 'rat' and 2.2 or 2, sp.head == 'rat' and -1 or -1.6
  if st then col(INK); g.setLineWidth(.6); g.line(ex-1, ey-1, ex+1, ey+1); g.line(ex+1, ey-1, ex-1, ey+1)
  else
    col(sp.head == 'scarab' and '#ffd860' or '#ffffff'); g.ellipse('fill', ex, ey, 1.2, 1.3, 16)
    col('#1a1026'); g.circle('fill', ex+.45, ey+.1, .7, 12)
    if mad then col(INK); g.setLineWidth(.7); g.line(ex-1.6, ey-2.2, ex+1.4, ey-1.2) end
  end
  g.pop()
end
function A.critter(e, x, y, t, k)
  local sp = KINDS[k] or KINDS.dog
  local big = sp.big
  local s = big and 1.06 or .86
  g.push(); g.translate(x+e.w/2, y+e.h); g.scale(e.dir*s, s)
  if e.dead then g.translate(0, -11); g.scale(1, -1); g.translate(0, 11) end
  local st = e.stun > 0
  local ph = e.anim*math.pi*.8
  local walk = st and 0 or 1
  local bob = abs(sin(ph))*.8*walk
  local mad = e.chasing and not st
  -- piernas
  local function leg(p, far)
    local fx = sin(ph+p)*3.2*walk
    local fy = -max(0, cos(ph+p))*1.6*walk
    limb(far and sp.legs[2] or sp.legs[1], sp.legs[2], 0, -8-bob, fx, fy-1.2, 3.6)
    outlined(function() ell(sp.shoe, sp.shoe, fx+1, fy-.9, 2.2, 1.3) end)
  end
  -- cola (perros y ratas)
  if sp.head ~= 'crab' and sp.head ~= 'scarab' then
    local tl = {}
    if sp.head == 'rat' then for i = 0, 8 do tl[#tl+1] = -3-i*.9; tl[#tl+1] = -8+i*.4-sin(i*.7-t*8)*(i*.18) end
      col(INK); g.setLineWidth(1.7); g.line(tl); col('#f0a0b0'); g.setLineWidth(.85); g.line(tl)
    else limb(sp.fur[2], sp.fur[1], -3, -10-bob, -7, -15-bob+sin(t*(mad and 20 or 6))*1.2, 1.8) end
  end
  outlined(function() leg(math.pi, true) end)
  -- brazo de atrás
  local sw = sin(ph)*2.6*walk
  local ax, ay = mad and 6 or -sw, mad and -14 or -9.6
  outlined(function() limb(sp.top[2], sp.top[2], -1, -16-bob, ax-1, ay-bob, 2.6) end)
  outlined(function() ell(sp.fur[2], sp.fur[2], ax-1, ay-bob, 1.4, 1.4) end)
  outlined(function() leg(0, false) end)
  -- cuerpo con ropa
  outlined(function()
    if sp.robe then shape(sp.top[1], sp.top[2], {-4,-17-bob, 4,-17-bob, 5.4,-3, -5.2,-3}, 0, -17, 0, -3)
    else shape(sp.top[1], sp.top[2], {-4.2,-17.4-bob, 4.2,-17.4-bob, 5,-12-bob, 4.4,-7-bob, -4.4,-7-bob, -5,-12-bob}, 0, -17, 0, -7) end
  end)
  if sp.stripes then for i = 0, 3 do r('#3a6ad0', -4, -15.6-bob+i*2.2, 8.4, .9) end end
  if sp.badge then col('#ffd860'); A.star(1.8, -14-bob, 1.1, '#ffd860') end
  if sp.scarf then shape(sp.scarf, sp.scarf, {-3.6,-17.6-bob, 3.6,-17.6-bob, 3,-15.6-bob, -3,-15.6-bob}, 0, 0, 0, 0); r(sp.scarf, -4.4, -16.4-bob, 1.6, 5) end
  if not sp.robe and not sp.stripes and sp.head ~= 'scarab' then r(hex('#ffffff', .25), -3.6, -16.4-bob, 1, 8) end
  if sp.head == 'scarab' then r('#d8b048', -.5, -17-bob, 1, 9.6) end
  -- cabeza
  local jaw = mad and 1+abs(sin(t*16))*1.1 or 0
  head(k, sp, .8, -21.2-bob+(st and 1 or 0), t, st, mad, jaw)
  -- brazo de delante
  local bx, by = mad and 7.4 or 2.4+sw*1.3, mad and -13 or -9.2
  outlined(function() limb(sp.top[1], sp.top[2], .6, -16-bob, bx, by-bob, 2.6) end)
  if sp.head == 'crab' then outlined(function() shape(sp.fur[1], sp.fur[2], {bx-1.2,by-bob, bx+2,by-2.6-bob, bx+4,by-1-bob, bx+2,by-bob, bx+3.6,by+1.6-bob, bx+.6,by+2-bob}, 0, by-3, 0, by+2) end)
  else outlined(function() ell(sp.fur[1], sp.fur[2], bx, by-bob, 1.3, 1.3) end) end
  g.pop()
  if st and not e.dead then for i = 0, 2 do A.star(x+e.w/2+cos(t*5+i*2.1)*7, y-5+sin(t*5+i*2.1)*2, 1.8, '#ffe27a') end end
end
function A.dog(e, x, y, t) return A.critter(e, x, y, t, A.dogSkin or 'dog') end
function A.rat(e, x, y, t) return A.critter(e, x, y, t, A.ratSkin or 'rat') end
return A
