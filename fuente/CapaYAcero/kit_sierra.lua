-- KIT · SIERRA: roca, nieve y pinar para ambientes de montaña.
local K = require 'kit'
local lg = love.graphics
local sin, cos, pi, abs, min, max, floor = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor
local col, rim, lightc, hash, seen = K.col, K.rim, K.lightc, K.hash, K.seen
local function rect(x, y, w, h) lg.rectangle('fill', x, y, w, h) end
local function snowc(m) local d, h = K.depth, K.haze; m = (m or 1)*min(1, K.shade*1.5); lg.setColor(0.86*m*(1-d)+h[1]*d, 0.9*m*(1-d)+h[2]*d, 0.98*m*(1-d)+h[3]*d) end

-- peña: roca facetada con manto de nieve y carámbanos
function K.solid.rock(s, i)
  local hgt = min(s.h, 1300)
  if not seen(s.x-10, s.y-10, s.w+20, hgt+20) then return end
  col('rock'); rect(s.x, s.y+6, s.w, hgt)
  local v = K.view
  local y0, y1 = max(s.y, v.y0), min(s.y+hgt, v.y1)
  local painted = y1 > y0 and K.fill('rock', s.x, max(y0, s.y+6), s.w, y1-max(y0, s.y+6), 'rock', 1, 0, 0, 300)
  for r = floor((y0-s.y)/70), painted and -1 or floor((y1-s.y)/70) do
    for k = 0, floor(s.w/90) do
      local hv = hash(i, r, k)
      local fx, fy = s.x + k*90 + hv*30, s.y + 10 + r*70 + hash(i, k, r)*20
      local fw, fh = 50 + hv*50, 36 + hash(k, r, i)*34
      if fx+fw < s.x+s.w then
        col('rock', 0.72 + hv*0.5)
        lg.polygon('fill', fx, fy+fh*0.3, fx+fw*0.6, fy, fx+fw, fy+fh*0.5, fx+fw*0.5, fy+fh)
        col('rock', 0.55); lg.setLineWidth(1.2); lg.line(fx+fw*0.6, fy, fx+fw*0.5, fy+fh)
      end
    end
  end
  K.shadeDown(s.x, s.y+6, s.w, hgt)
  snowc(1); lg.rectangle('fill', s.x-5, s.y-5, s.w+10, 13, 6, 6)
  for k = 0, floor(s.w/34) do
    local hv = hash(i, k, 9)
    if hv > 0.35 then lg.ellipse('fill', s.x+10+k*34, s.y+7, 10+hv*8, 5+hv*5) end
  end
  snowc(0.8); rect(s.x-5, s.y+4, s.w+10, 2)
  if s.h < 1000 and not s.suelo then -- carámbanos bajo los salientes
    snowc(1.05)
    for k = 0, floor(s.w/22) do
      local hv = hash(i, k, 21)
      if hv > 0.4 then local ix = s.x+6+k*22; lg.polygon('fill', ix-3, s.y+s.h, ix+3, s.y+s.h, ix, s.y+s.h+8+hv*22) end
    end
  end
  rim(0.5); rect(s.x-5, s.y-5, s.w+10, 1.6)
end

-- pinos nevados
function K.pines(x, base, w, h, seed)
  local n = max(2, floor(w/60))
  for k = 1, n do
    local px = x + w*(k-0.5)/n + (hash(seed, k)-0.5)*24
    local ph = h*(0.6 + hash(seed, k, 2)*0.6)
    local pw = ph*0.26
    if not K.sprite(hash(seed, k, 5) < 0.5 and 'fir1' or 'fir2', px, base+4, (hash(seed, k, 6) < 0.5 and -1 or 1)*ph*0.62, ph*1.16, 0.5, 0.99, 0.95) then
    col('bark'); rect(px-4, base-ph*0.16, 8, ph*0.2+10)
    for t = 0, 4 do
      local u = t/5
      local ty = base - ph*0.12 - u*ph*0.88
      local tw = pw*(1-u*0.72)
      col('leaf', 0.7 + hash(seed, k, t)*0.25)
      lg.polygon('fill', px-tw, ty, px+tw, ty, px, ty-ph*0.3)
      snowc(0.95)
      lg.polygon('fill', px-tw*0.55, ty-ph*0.13, px+tw*0.5, ty-ph*0.1, px, ty-ph*0.3)
    end
    end
  end
end
K.sizes.pines = function(r, h) return 160+r()*200, h*(0.55+r()*0.3), 0.75 end

-- risco: aguja de roca con nieve en lo alto
-- (malla con la textura de la peña: el lado de la luz más claro, el pie se funde en la sombra y nieve en los rellanos)
local cragM = {}
function K.crag(x, base, w, h, seed)
  local tex = K.tex and K.tex.rock
  local key = seed..'_'..floor(w)..'_'..floor(h)
  local c = cragM[key]
  if not c then
    local n, L, R = 9, {}, {}
    local cx = w*(0.38 + hash(seed, 1)*0.24)
    for i = 0, n do
      local f = i/n                                             -- 0 arriba, 1 abajo
      local sp = 0.16 + 0.84*f^0.62
      local j = i == 0 and 0 or 0.11
      L[i] = {cx - cx*sp + w*j*(hash(seed, i, 3) - 0.3), -h*(1-f) + (i > 0 and i < n and (hash(seed, i, 5) - 0.5)*h*0.05 or 0)}
      R[i] = {cx + (w-cx)*sp - w*j*(hash(seed, i, 4) - 0.3), -h*(1-f) + (i > 0 and i < n and (hash(seed, i, 6) - 0.5)*h*0.05 or 0)}
    end
    local vs, snow = {}, {}
    local function V(px, py, m) vs[#vs+1] = {px, py, (px + seed*37)/300, py/300, m, m, m, 1} end
    for i = 0, n-1 do
      local a, b, d, e = L[i], R[i], L[i+1], R[i+1]
      local r0, r1 = a[1] + (b[1]-a[1])*(0.5 + 0.2*hash(seed, i, 7)), d[1] + (e[1]-d[1])*(0.5 + 0.2*hash(seed, i+1, 7))
      local ym0, ym1 = (a[2]+b[2])/2, (d[2]+e[2])/2
      local s0, s1 = 1 - 0.45*(i/n), 1 - 0.45*((i+1)/n)
      local li, da = 1.0 + 0.12*hash(seed, i, 8), 0.58 + 0.12*hash(seed, i, 9)
      V(a[1], a[2], li*s0); V(r0, ym0, li*s0); V(d[1], d[2], li*s1); V(r0, ym0, li*s0); V(r1, ym1, li*s1); V(d[1], d[2], li*s1)
      V(r0, ym0, da*s0); V(b[1], b[2], da*s0); V(r1, ym1, da*s1); V(b[1], b[2], da*s0); V(e[1], e[2], da*s1); V(r1, ym1, da*s1)
      if i > 0 and i < 6 then
        if hash(seed, i, 11) > 0.35 then snow[#snow+1] = {a[1] + 8 + w*0.05*hash(seed, i, 12), a[2], 10 + w*0.06*hash(seed, i, 12)} end
        if hash(seed, i, 13) > 0.35 then snow[#snow+1] = {b[1] - 8 - w*0.05*hash(seed, i, 14), b[2], 10 + w*0.06*hash(seed, i, 14)} end
      end
    end
    local m = lg.newMesh(vs, 'triangles', 'static')
    if tex then m:setTexture(tex) end
    c = {m=m, snow=snow, x0=L[0][1], x1=R[0][1], y=-h}
    cragM[key] = c
  end
  col('rock', tex and 1.9 or 1); lg.draw(c.m, x, base)
  snowc(0.82); for _, q in ipairs(c.snow) do lg.ellipse('fill', x+q[1], base+q[2]+3, q[3], 5) end
  snowc(1); for _, q in ipairs(c.snow) do lg.ellipse('fill', x+q[1], base+q[2], q[3]*0.92, 4) end
  local mx, hw = x + (c.x0+c.x1)/2, (c.x1-c.x0)/2 + 7
  lg.ellipse('fill', mx, base+c.y+2, hw, 9); lg.ellipse('fill', mx - hw*0.3, base+c.y-3, hw*0.6, 8)
end
K.sizes.crag = function(r, h) return 220+r()*200, h*(0.8+r()*0.7), 0.8 end

-- crucero de piedra
K.prop.cross = function(p)
  local x, y = p.x, p.y
  if not seen(x-40, y-150, 80, 150) then return end
  if K.sprite('crucero', x, y+2, nil, 128, 0.5, 1, 0.9) then return end
  col('trim', 0.75); rect(x-22, y-10, 44, 10); rect(x-15, y-20, 30, 10)
  col('trim', 0.9); rect(x-5, y-120, 10, 100); rect(x-24, y-100, 48, 9)
  rim(0.4); rect(x+2, y-120, 3, 100)
  snowc(1); lg.ellipse('fill', x, y-121, 8, 4); lg.ellipse('fill', x-14, y-101, 10, 3.5); lg.ellipse('fill', x+14, y-101, 10, 3.5); lg.ellipse('fill', x, y-20, 18, 4)
end

-- pino suelto en el plano de juego
K.prop.pine = function(p)
  if seen(p.x-80, p.y-320, 160, 330) then K.pines(p.x-30, p.y, 60, p.h or 260, p.x) end
end

-- brasero de hierro
K.prop.brazier = function(p)
  local x, y, t = p.x, p.y, K.t
  if not seen(x-160, y-220, 320, 230) then return end
  if not K.sprite('brazier', x, y+1, nil, 52, 0.5, 1, 1.1) then
  col('iron', 1.8); lg.setLineWidth(3); lg.line(x-12, y, x-6, y-30); lg.line(x+12, y, x+6, y-30); lg.line(x, y, x, y-30)
  lg.polygon('fill', x-16, y-44, x+16, y-44, x+10, y-28, x-10, y-28)
  end
  lg.setBlendMode('add'); lg.setColor(1, 0.5, 0.18, 0.55); lg.draw(K.glow, x-160, y-210, 0, 320/64); lg.setBlendMode('alpha')
  for i = 0, 2 do
    local w = 9-i*2.6
    local h = (24-i*6)*(0.85+0.25*sin(t*(11+i*3)+i+x))
    lg.setColor(1, 0.45+i*0.22, 0.12+i*0.2, 0.95)
    lg.polygon('fill', x-w, y-44, x-w*0.5, y-44-h*0.45, x+sin(t*9+i*2)*2.5, y-44-h, x+w*0.6, y-44-h*0.4, x+w, y-44)
  end
end
