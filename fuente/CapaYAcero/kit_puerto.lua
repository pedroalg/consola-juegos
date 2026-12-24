-- KIT · PUERTO: barcos, muelles, grúas y agua. Amplía el kit base con piezas para ambientes marineros.
local K = require 'kit'
local L = require 'level'
local lg = love.graphics
local sin, cos, pi, abs, min, max, floor = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor
local col, rim, lightc, hash, seen = K.col, K.rim, K.lightc, K.hash, K.seen
local function rect(x, y, w, h) lg.rectangle('fill', x, y, w, h) end

-- palo con vergas, velas aferradas o largadas, obenques y gallardete
local function mast(mx, y, m, t, seed)
  local h = m.h
  col('wood', 0.9); lg.polygon('fill', mx-7, y, mx+7, y, mx+3.5, y-h, mx-3.5, y-h)
  rim(0.4); lg.polygon('fill', mx+7, y, mx+3.5, y-h, mx+1.5, y-h, mx+4, y)
  if K.lod >= 1 then
    col('iron', 1.6); lg.setLineWidth(1)
    for s = -1, 1, 2 do
      lg.line(mx, y-h*0.82, mx+s*74, y-6); lg.line(mx, y-h*0.82, mx+s*52, y-6)
      for r = 1, 6 do local u = r/7; lg.line(mx+s*52*u, y-h*0.82+(h*0.82-6)*u, mx+s*74*u, y-h*0.82+(h*0.82-6)*u) end
    end
  end
  for i, yd in ipairs(m.yards or {}) do
    local yy, hw = y-yd[1], yd[2]/2
    if K.box and K.box.furled then
      -- vela cosida a su verga: largada (con un poco de vaivén) o aferrada
      if yd[3] then K.sprite('sail', mx, yy-4, hw*2.05, yd[3]*1.12*(1+0.02*sin(t*0.8+mx)), 0.5, 0.02, 0.92)
      else K.sprite('furled', mx, yy, hw*2.05, nil, 0.5, 0.14, 0.95) end
      goto next
    end
    if yd[3] then -- vela largada: paño con costuras, algo hinchado
      local bh = yd[3]
      local bulge = 10 + sin(t*0.8+mx)*3
      col('sail', 0.92); lg.polygon('fill', mx-hw, yy, mx+hw, yy, mx+hw*0.94+bulge, yy+bh, mx-hw*0.94+bulge, yy+bh)
      col('sail', 0.74)
      for sx = -2, 2 do lg.polygon('fill', mx+sx*hw*0.4-1, yy, mx+sx*hw*0.4+1, yy, mx+sx*hw*0.38+bulge+1, yy+bh, mx+sx*hw*0.38+bulge-1, yy+bh) end
      rim(0.35); lg.polygon('fill', mx+hw-5, yy, mx+hw, yy, mx+hw*0.94+bulge, yy+bh, mx+hw*0.94+bulge-5, yy+bh)
      col('wood', 0.8); rect(mx-hw*0.94+bulge, yy+bh-2, hw*1.88, 4)
    else      -- vela aferrada a la verga
      col('sail', 0.85)
      for k = -3, 3 do lg.ellipse('fill', mx+k*hw/3.6, yy+7, hw/3.4, 7) end
    end
    col('wood', 0.8); rect(mx-hw, yy-3, hw*2, 6)
    rim(0.4); rect(mx-hw, yy-3, hw*2, 1.4)
    ::next::
  end
  local fl = sin(t*3+mx)*4
  col(m.flag or 'cloth1'); lg.polygon('fill', mx+2, y-h-2, mx+46, y-h+7+fl, mx+2, y-h+16)
  col('cloth4'); lg.polygon('fill', mx+2, y-h+3, mx+24, y-h+7+fl*0.5, mx+2, y-h+11)
end

-- galeón: casco con cintas y portas, tajamar, bauprés y arboladura (s.masts)
function K.solid.hull(s, i)
  local x, y, w, t = s.x, s.y, s.w, K.t
  for n, m in ipairs(s.masts or {}) do mast(x+m.dx, y, m, t, i+n) end
  if K.box and K.box.hull then
    -- casco pintado de una pieza: la cubierta va del píxel 228 al 1835 y se pisa a la altura 225.
    -- La popa queda del lado del castillo.
    if s.flip == nil then
      s.flip = false
      for _, c in ipairs(L.solids) do if c.kind == 'castle' and c.x > x+w/2 and c.x < x+w then s.flip = true end end
    end
    local sx = w/(1835-228)
    lg.push(); lg.translate(s.flip and x+w or x, y); if s.flip then lg.scale(-1, 1) end
    col({1, 1, 1}, 1.05); lg.draw(K.img.hull, K.oq.hull, 0, 0, 0, sx, sx, 228, 225)
    lg.pop()
    rim(0.45); rect(x, y, w, 1.4)
    return
  end
  if not (K.lod >= 1 and K.fill('wood', x, y, w, 320, 'hull', 1, x, y, 190)) then col('hull'); rect(x, y, w, 320) end
  col('hull')
  lg.polygon('fill', x+w, y, x+w+78, y-20, x+w+30, y+130, x+w, y+170)
  lg.polygon('fill', x, y, x-30, y-10, x-20, y+150, x, y+170)
  col('wood', 0.9); lg.setLineWidth(6); lg.line(x+w+50, y-12, x+w+200, y-74)
  col('iron', 1.6); lg.setLineWidth(1); lg.line(x+w+200, y-74, x+w+60, y+40)
  if K.lod >= 1 then
    col('hull', 0.74)
    for r = 1, 9 do rect(x-22, y+r*17, w+60-r*3, 1.3) end
  end
  col('cloth4', 0.75); rect(x-26, y+26, w+86, 7); rect(x-22, y+78, w+66, 6)
  for k = 0, floor((w-120)/130) do
    local px = x+70+k*130
    col('void'); rect(px, y+44, 26, 24)
    col('cloth1', 0.8); rect(px-2, y+38, 30, 6)
    col('iron', 2); lg.circle('fill', px+13, y+56, 5)
  end
  lg.setColor(0.02, 0.03, 0.06, 0.6); lg.draw(K.gradUp, x-30, y+90, 0, w+110, 200/64)
  col('wood', 1.25); rect(x-30, y-4, w+108, 6)
  rim(0.7); rect(x-30, y-4, w+108, 1.6)
end

-- castillo de popa: galería de ventanas, tallas doradas y farol
function K.solid.castle(s, i)
  local x, y, w, h = s.x, s.y, s.w, s.h
  if K.box and K.box.castle then
    -- la barandilla sobresale por encima de donde se pisa; lo que sobra por abajo no se dibuja
    local b = K.box.castle
    K.cq = K.cq or lg.newQuad(b[1], b[2], b[3], 1382-b[2], K.img.castle:getDimensions())
    local sy = h/(1382-1184)
    col({1, 1, 1}, 1.05); lg.draw(K.img.castle, K.cq, x-4, y+h, 0, (w+8)/b[3], sy, 0, 1382-b[2])
    for k = 0, 3 do
      local wx = x+w*(0.225+k*0.16)
      lg.setBlendMode('add'); lightc(0.3); rect(wx-10, y+20, 20, 32); lg.setBlendMode('alpha')
      K.halo(wx, y+36, 50, wx)
    end
    return
  end
  if not (K.lod >= 1 and K.fill('wood', x-22, y, w+22, h+8, 'hull', 1.15, x, y, 190)) then col('hull', 1.15); rect(x-22, y, w+22, h+8) end
  col('cloth4', 0.85); rect(x-24, y+8, w+24, 4); rect(x-24, y+h-10, w+24, 4)
  for k = 0, floor((w-30)/46) do
    local wx = x+14+k*46
    col('wood', 0.6); rect(wx-3, y+20, 28, h-38)
    lightc(0.85); rect(wx, y+23, 22, h-44)
    col('wood', 0.5); rect(wx+10, y+23, 2, h-44); rect(wx, y+23+(h-44)/2, 22, 2)
    K.halo(wx+11, y+h/2, 46, wx)
  end
  col('wood', 1.25); rect(x-26, y-4, w+28, 6)
  rim(0.7); rect(x-26, y-4, w+28, 1.6)
  col('iron', 1.6)
  for k = 0, floor(w/22) do rect(x-20+k*22, y-22, 2, 18) end
  rect(x-22, y-24, w+22, 2.5)
  -- farol de popa
  local fx, fy = x-18, y-58
  col('iron', 1.6); rect(fx-1.5, fy+14, 3, 24)
  lightc(1); lg.polygon('fill', fx-8, fy-8, fx+8, fy-8, fx+6, fy+14, fx-6, fy+14)
  col('iron', 1.6); lg.polygon('fill', fx-10, fy-8, fx+10, fy-8, fx, fy-18); lg.setLineWidth(1.2); lg.line(fx, fy-8, fx, fy+14)
  K.halo(fx, fy+2, 90, fx)
end

-- cofa: plataforma en lo alto del palo
function K.solid.nest(s, i)
  if K.box and K.box.nest then
    local b = K.box.nest
    K.sprite('nest', s.x+s.w/2, s.y, s.w+8, nil, 0.5, (762-b[2])/b[4], 1); return
  end
  col('wood', 0.75); lg.polygon('fill', s.x+8, s.y+s.h, s.x+s.w-8, s.y+s.h, s.x+s.w-30, s.y+s.h+34, s.x+30, s.y+s.h+34)
  col('wood', 1.2); rect(s.x, s.y, s.w, s.h)
  col('iron', 1.6)
  for k = 0, 6 do rect(s.x+3+k*(s.w-8)/6, s.y-20, 2, 20) end
  rect(s.x, s.y-22, s.w, 2.5)
  rim(0.65); rect(s.x, s.y, s.w, 2)
end

-- verga con la vela aferrada: sirve de escalón
function K.solid.yard(s, i)
  if K.sprite('furled', s.x+s.w/2, s.y, s.w+20, nil, 0.5, 0.09, 1) then rim(0.5); rect(s.x-4, s.y, s.w+8, 1.4); return end
  col('sail', 0.85)
  for k = 0, 5 do lg.ellipse('fill', s.x+s.w*(k+0.5)/6, s.y+s.h+5, s.w/11, 7) end
  col('wood', 1.1); rect(s.x-6, s.y, s.w+12, s.h)
  rim(0.65); rect(s.x-6, s.y, s.w+12, 2)
end

-- muelle de sillería con verdín, norays y argollas
function K.solid.quay(s, i)
  local hgt = min(s.h, 900)
  K.wall(s.x, s.y+10, s.w, hgt, 'stone', i*7)
  local wy = K.waterY or (s.y+140)
  col('leaf', 0.8, 0.5); rect(s.x, wy-46, s.w, 60)
  K.shadeDown(s.x, s.y+10, s.w, hgt)
  if not K.strip('coping', s.x-5, s.y, s.w+10, 24, 0.95, 0) then
  col('trim', 1.05); rect(s.x-5, s.y, s.w+10, 12)
  col('trim', 0.8)
  for k = 0, floor(s.w/64) do rect(s.x+k*64, s.y, 1.5, 12) end
  end
  rim(0.7); rect(s.x-5, s.y, s.w+10, 2)
  for k = 0, floor((s.w-80)/260) do
    local bx = s.x+50+k*260
    col('iron', 2.2); lg.rectangle('fill', bx-7, s.y-22, 14, 22, 4, 4); rect(bx-10, s.y-24, 20, 5)
    col('iron', 1.6); lg.setLineWidth(2); lg.circle('line', bx+90, s.y+44, 8)
  end
end

-- pantalán de tablas sobre pilotes
function K.solid.pier(s, i)
  col('wood', 0.6)
  for k = 0, floor(s.w/70) do
    local px = s.x+10+k*70
    rect(px, s.y+s.h, 10, 400)
    if k > 0 then lg.setLineWidth(3); lg.line(px+5, s.y+s.h+10, px-65, s.y+s.h+70) end
  end
  if K.strip('plank', s.x-4, s.y, s.w+8, s.h+2, 1.05, 0) then rim(0.55); rect(s.x-4, s.y, s.w+8, 1.8); return end
  col('wood', 1.2); rect(s.x-4, s.y, s.w+8, s.h)
  col('wood', 0.75)
  for k = 1, floor(s.w/22) do rect(s.x+k*22, s.y, 1.2, s.h) end
  rim(0.65); rect(s.x-4, s.y, s.w+8, 2)
end

-- barca de remos amarrada
function K.solid.boat(s, i)
  local x, y, w = s.x, s.y, s.w
  if K.box and K.box.boat then
    -- la barca toca el agua; se pisa sobre las tablas que cubren su carga
    for k = 0, 3 do K.sprite('crate', x+w*(k+0.5)/4, y+52, w/4, 42, 0.5, 1, 0.8) end
    K.strip('plank', x-2, y, w+4, 14, 1.05, 0); rim(0.55); rect(x-2, y, w+4, 1.6)
    K.sprite('boat', x+w/2, y+92, w+64, 60, 0.5, 1, 1.05); return
  end
  col('hull', 1.2); lg.polygon('fill', x-22, y, x+w+22, y, x+w+4, y+40, x-4, y+40)
  col('hull', 0.8); rect(x-16, y+14, w+32, 1.5); rect(x-10, y+27, w+20, 1.5)
  col('cloth3', 0.9); rect(x-20, y+3, w+40, 4)
  col('wood', 1.3); rect(x-22, y, w+44, 4)
  col('wood', 0.9); rect(x+w*0.3, y-3, 8, 5); rect(x+w*0.65, y-3, 8, 5)
  lg.setLineWidth(3); lg.line(x+w*0.5, y-2, x+w+50, y+22)
  rim(0.6); rect(x-22, y, w+44, 1.6)
end

-- grúa de muelle con su carga colgando
K.prop.crane = function(p)
  local x, y = p.x, p.y
  if not seen(x-60, y-320, 300, 330) then return end
  if K.box and K.box.crane then
    local s = 170/(458-189)                              -- la polea cae donde siempre
    local b = K.box.crane
    local tx, ty = x+170, y-(1012-602)*s
    local sw = sin(K.t*1.1+x)*10
    col('iron', 1.6); lg.setLineWidth(1.8); lg.line(tx, ty+8, tx+sw, y-150); lg.line(tx+sw, y-150, tx-17+sw, y-138); lg.line(tx+sw, y-150, tx+17+sw, y-138)
    K.sprite('crate', tx+sw, y-94, 48, 46, 0.5, 1, 0.95)
    col({1, 1, 1}, 1); lg.draw(K.img.crane, K.oq.crane, x, y+1, 0, s, s, 189-b[1], b[4])
    K.sprite('wheel', x, y-62, 78, 78, 0.5, 0.5, 1.05, K.t*0.2)
    return
  end
  col('wood', 0.9); rect(x-8, y-250, 16, 250)
  lg.setLineWidth(10); lg.line(x, y-230, x+170, y-300)
  lg.setLineWidth(6); lg.line(x, y-120, x+90, y-266); lg.line(x-50, y, x, y-90); lg.line(x+50, y, x, y-90)
  col('wood', 0.7); lg.circle('fill', x-2, y-60, 34); col('wood', 1.1); lg.circle('fill', x-2, y-60, 27)
  col('wood', 0.7); lg.setLineWidth(2)
  for k = 0, 5 do local a = k*pi/3 + K.t*0.2; lg.line(x-2, y-60, x-2+cos(a)*27, y-60+sin(a)*27) end
  local sw = sin(K.t*1.1+x)*10
  col('iron', 1.6); lg.setLineWidth(1.6); lg.line(x+170, y-300, x+170+sw, y-150)
  col('wood', 1.15); rect(x+148+sw, y-150, 44, 38)
  col('wood', 0.7); lg.setLineWidth(1.5); lg.rectangle('line', x+148+sw, y-150, 44, 38); lg.line(x+148+sw, y-150, x+192+sw, y-112)
  rim(0.4); rect(x+189+sw, y-150, 3, 38)
end

K.prop.crates = function(p)
  local x, y = p.x, p.y
  if not seen(x-10, y-100, 130, 110) then return end
  local function crate(cx, cy, s)
    if K.sprite('crate', cx, cy+1, s+4, s+3, 0, 1, 0.9) then return end
    col('wood', 1.1); rect(cx, cy-s, s, s)
    col('wood', 0.7); lg.setLineWidth(2); lg.rectangle('line', cx+1, cy-s+1, s-2, s-2); lg.line(cx+1, cy-s+1, cx+s-1, cy-1)
    rim(0.4); rect(cx+s-3, cy-s, 3, s); rim(0.5); rect(cx, cy-s, s, 1.6)
  end
  crate(x, y, 44); crate(x+48, y, 38); crate(x+14, y-44, 36)
end

-- barco al fondo: casco, palos y velas aferradas
function K.ship(x, base, w, h, seed)
  local n = w > 330 and 'galleon' or 'caravel'
  local side = hash(seed, 5) > 0.5 and -1 or 1
  if K.sprite(n, x+w/2, base+6, side*w*(n == 'galleon' and 1.25 or 1.05), w*(n == 'galleon' and 1.05 or 0.99), 0.5, 1, 1) then
    if hash(seed, 9) > 0.4 then K.halo(x+w/2-side*w*0.58, base-w*0.42, 30, seed) end
    return
  end
  local y = base - h*0.16
  col('hull', 0.9); lg.polygon('fill', x, y, x+w, y-h*0.04, x+w+w*0.08, y-h*0.07, x+w*0.94, base+30, x+w*0.06, base+30)
  col('hull', 1.2); rect(x-w*0.02, y-h*0.08, w*0.2, h*0.09)
  col('cloth4', 0.8); rect(x+2, y+h*0.03, w*0.98, 3)
  local n = w > 330 and 3 or 2
  for k = 1, n do
    local mx = x + w*k/(n+1)
    local mh = h*(0.82 + hash(seed, k)*0.3)*(k == 2 and 1.12 or 1)
    col('wood', 0.8); lg.polygon('fill', mx-4, y, mx+4, y, mx+2, y-mh, mx-2, y-mh)
    for j = 1, 3 do
      local yy, hw = y-mh*(0.3+j*0.21), w*(0.2-j*0.035)
      col('wood', 0.7); rect(mx-hw, yy-2, hw*2, 4)
      col('sail', 0.9); for q = -2, 2 do lg.ellipse('fill', mx+q*hw/2.6, yy+5, hw/2.6, 5) end
    end
    col('cloth1'); lg.polygon('fill', mx+1, y-mh, mx+26, y-mh+5, mx+1, y-mh+10)
    if K.lod >= 1 then col('iron', 2); lg.setLineWidth(1); lg.line(mx, y-mh*0.8, mx-w*0.1, y); lg.line(mx, y-mh*0.8, mx+w*0.1, y) end
  end
  col('wood', 0.8); lg.setLineWidth(4); lg.line(x+w*1.02, y-h*0.06, x+w*1.22, y-h*0.22)
  if hash(seed, 9) > 0.4 then lightc(0.9); rect(x+w*0.03, y-h*0.05, 6, 6); K.halo(x+w*0.03+3, y-h*0.05+3, 26, seed) end
end
K.sizes.ship = function(r, h) return 300+r()*220, h*(0.7+r()*0.45), 1.3+r()*0.5 end

-- agua en primer plano: tres bandas de olas y espuma
function K.water(x0, x1, y, t)
  local C = K.C.water
  for band = 0, 2 do
    local yy = y + band*17
    local m = 1 - band*0.22
    lg.setColor(C[1]*m, C[2]*m, C[3]*m, 0.82 + band*0.08)
    local px, py
    for x = floor(x0/36)*36, x1+36, 36 do
      local wy = yy + sin(x*0.021 + t*1.5 + band*2)*5 + sin(x*0.047 - t*1.1 + band)*2.5
      if px then lg.polygon('fill', px, py, x, wy, x, yy+420, px, yy+420) end
      px, py = x, wy
    end
  end
  for k = floor(x0/90), floor(x1/90)+1 do
    local x = k*90 + hash(k, 1)*50
    local a = 0.22 + 0.2*sin(t*1.7 + k)
    lg.setColor(0.9, 0.95, 1, a)
    lg.rectangle('fill', x, y + sin(x*0.021 + t*1.5)*5 - 1, 26 + hash(k, 2)*26, 2)
  end
end
