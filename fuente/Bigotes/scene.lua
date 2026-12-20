-- Escenario: cielo, fondos lejanos y todo lo que no se mueve.
local L = require 'level'
local D = require 'draw'
local g = love.graphics
local TS, GY, S = L.TS, L.GY, L.S
local hex, mix, col, vr, hr, r, grad = D.hex, D.mix, D.col, D.vr, D.hr, D.r, D.grad
local GYP = GY*TS
local M = {windows={}, chimneys={}, lines={}, fx={}}
local TH = require 'themes'
local T = TH.barrio
local function R(seed) local q = love.math.newRandomGenerator(seed); return function(a, b) if a then return q:random(a, b) end return q:random() end end
local sh = function(c, a) return mix(c, a < 0 and '#0a0a26' or '#ffe9d0', math.abs(a)) end

---------------------------------------------------------------- fondos
local function canvas(w, h, s)
  local c = g.newCanvas(w*s, h*s, {dpiscale=1}); c:setFilter('linear', 'linear'); return c
end
-- Un solo lienzo temporal con suavizado: cada trozo se guarda ya suavizado y ocupa poca memoria
local tmp
local function into(c, s, fn)
  local w, h = c:getDimensions()
  if not tmp or tmp:getWidth() ~= w or tmp:getHeight() ~= h then
    if tmp then tmp:release() end
    tmp = g.newCanvas(w, h, {dpiscale=1, msaa=M.msaa})
  end
  g.push('all'); g.reset(); g.setCanvas{tmp, stencil=true}; g.clear(0, 0, 0, 0); g.scale(s); g.setLineStyle('smooth'); fn()
  g.reset(); g.setCanvas(c); g.clear(0, 0, 0, 0); g.setBlendMode('replace', 'premultiplied'); g.draw(tmp); g.setCanvas(); g.pop()
end

local function farLayer()
  local W, H, B = 960, 320, 210
  local q = R(5)
  local a, b = T.far[1], T.far[2]
  local x = 0
  while x < W do
    local w = q(26, 70); if x+w > W-20 then w = W-x end
    local h = q(50, 130); local t = B-h
    vr(a, b, x, t, w+.5, h+2)
    local k = q()
    if k < .25 then grad(a, b, 0, t-14, 0, B); g.polygon('fill', x, t, x+w/2, t-16, x+w, t); grad()
    elseif k < .4 then r(a, x+w/2-.6, t-18, 1.2, 18); r(a, x+w/2-4, t-13, 8, 1)
    elseif k < .6 then vr(a, a, x+4, t-7, w*.4, 8) end
    for yy = t+6, B-8, 8 do for xx = x+4, x+w-5, 6 do if q() < .16 then
      r(q() < .6 and hex('#ffd58a', .55) or hex('#9db0f0', .4), xx, yy, 2.2, 3.4, .4) end end end
    x = x+w
  end
  -- Una cúpula y dos torres, para dar carácter al horizonte
  for _, cx in ipairs{210, 690} do
    grad(a, b, 0, 40, 0, B)
    g.rectangle('fill', cx-26, 112, 52, 100); g.ellipse('fill', cx, 112, 24, 27); g.rectangle('fill', cx-4, 74, 8, 14); g.polygon('fill', cx-5, 76, cx, 58, cx+5, 76)
    for _, s in ipairs{-1, 1} do local tx = cx+s*38; g.rectangle('fill', tx-7, 92, 14, 120); g.polygon('fill', tx-8, 93, tx, 62, tx+8, 93) end
    grad()
    for i = -1, 1 do r(hex('#ffd58a', .5), cx+i*14-2, 128, 4, 9, 2) end
  end
  vr(hex(T.far[3], 0), hex(T.far[3], .55), 0, B-80, W, 80)
  r(hex(T.far[3], .55), 0, B, W, H-B)
end
local function midLayer()
  local W, H, B = 800, 320, 210
  local q = R(9)
  local a, b = T.mid[1], T.mid[2]
  local x = 0
  while x < W do
    local w = q(44, 86); if x+w > W-34 then w = W-x end
    local h = q(34, 86); local rh = w*q(26, 40)/100; local t = B-h
    if q() < .7 then local cx = x+w*.72; r('#1a1e55', cx, t-rh*.75-6, 7, rh, 1); r('#272c70', cx-1.2, t-rh*.75-7, 9.4, 2.4, 1) end
    vr(a, b, x, t, w+.5, h+2)
    grad('#191d52', '#262b6c', 0, t-rh, 0, t+3); g.polygon('fill', x-3, t+2, x+w/2, t-rh, x+w+3, t+2); grad()
    col(hex('#8fa2ff', .35)); g.setLineWidth(.8); g.line(x+w/2, t-rh, x+w+3, t+2)
    if q() < .5 then local ax = x+w*.3; col('#191d52'); g.setLineWidth(.8); g.line(ax, t, ax, t-rh-8); g.line(ax-5, t-rh-5, ax+5, t-rh-5); g.line(ax-3.5, t-rh-1, ax+3.5, t-rh-1) end
    for yy = t+8, B-12, 14 do for xx = x+7, x+w-12, 13 do
      local k = q()
      if k < .3 then vr('#ffc766', '#f09a48', xx, yy, 5.5, 8, .8); r(a, xx+2.4, yy, .7, 8)
      elseif k < .6 then r('#3b4298', xx, yy, 5.5, 8, .8) end
    end end
    if q() < .6 then
      local tx = x+w; for i = 1, 5 do grad('#232a68', '#161a48', 0, B-50, 0, B-10); g.circle('fill', tx+q(-12, 12), B-q(22, 42), q(9, 14)); grad() end
      r('#161a48', tx-1.5, B-24, 3, 26)
    end
    x = x+w
  end
  if T.cranes then for _, cx in ipairs{150, 560} do -- grúas de obra
    col(T.mid[1]); g.setLineWidth(2.4); g.line(cx, B, cx, 40); g.setLineWidth(1)
    for y = 44, B-6, 8 do g.line(cx-3, y, cx+3, y+8); g.line(cx+3, y, cx-3, y+8) end
    r(T.mid[1], cx-40, 36, 120, 5); r(T.mid[1], cx-46, 30, 18, 12); g.line(cx, 24, cx-40, 36); g.line(cx, 24, cx+80, 36); r(T.mid[1], cx-2, 20, 4, 16)
    g.line(cx+58, 41, cx+58, 90); r(T.mid[1], cx+53, 90, 10, 7)
  end end
  vr(hex(T.mid[3], 0), hex(T.mid[3], .5), 0, B-60, W, 60)
  r(hex(T.mid[3], .5), 0, B, W, H-B)
end

---------------------------------------------------------------- piezas del nivel
local function window(q, x, y, lit, shut, box)
  local W, H = 14, 21
  local dk = sh(shut, -.4)
  r(hex('#05051c', .3), x-1.5, y-.5, W+4, H+4, 1)
  for _, sx in ipairs{x-6.2, x+W+.7} do
    hr(sh(shut, .1), dk, sx, y-.6, 5.5, H+1.2, .6)
    col(dk); g.setLineWidth(.5); for i = 2, H-1, 1.9 do g.line(sx+.9, y+i, sx+4.6, y+i) end
    col(sh(shut, .35)); g.setLineWidth(.35); g.line(sx+.4, y, sx+.4, y+H)
  end
  vr('#efe0c0', '#b9a482', x-1.4, y-1.8, W+2.8, H+2.4, .8)
  if lit then
    vr('#ffe9a8', '#f6a545', x, y, W, H, .4)
    local cc = q() < .5 and '#c9503f' or '#f7ead2'
    grad(hex(cc, .95), hex(cc, .7), 0, y, 0, y+H)
    D.blob{x,y, x+6,y, x+4.2,y+8, x+1.6,y+16, x,y+H-1}
    D.blob{x+W,y, x+W-6,y, x+W-4.2,y+8, x+W-1.6,y+16, x+W,y+H-1}
    grad()
    local k = q()
    if k < .3 then col('#8a4a22'); g.rectangle('fill', x+5, y+H-5, 4, 5, .8); col('#3f7a3a'); for i = -1, 1 do g.ellipse('fill', x+7+i*1.8, y+H-7+math.abs(i), 1.5, 2.8) end
    elseif k < .5 then col(hex('#7a3d1a', .8)); g.circle('fill', x+7, y+H-8.5, 2.3); g.ellipse('fill', x+7, y+H-1, 4.2, 5.4) g.setColor(1,1,1) end
    M.windows[#M.windows+1] = {x=x+W/2, y=y+H/2}
  else
    grad('#2a3f86', '#141c4c', x, y, x+W, y+H); g.rectangle('fill', x, y, W, H, .4, .4); grad()
    col(hex('#a9c4ff', .22)); g.polygon('fill', x+1, y+9, x+8, y, x+11, y, x+1, y+13); g.polygon('fill', x+4, y+H, x+W, y+8, x+W, y+10.5, x+7, y+H)
  end
  vr('#f3e6c8', '#c2ae8a', x+W/2-.7, y, 1.4, H); r('#d9c7a3', x, y+8.2, W, 1.2)
  vr('#f1e3c3', '#9d8a6c', x-3.4, y+H, W+6.8, 2.6, .6)
  r(hex('#05051c', .35), x-3, y+H+2.6, W+6, 1.2)
  if box then
    vr('#b4613a', '#7c3a22', x-1.5, y+H-3.4, W+3, 3.8, .8)
    for i = 0, 7 do col(i%2 == 0 and '#3f8a4a' or '#2c6a3c'); g.ellipse('fill', x+i*2, y+H-4.3-(i%3)*.4, 1.7, 1.5) end
    local fc = ({'#ff6f8e', '#ffd057', '#ff8f4a', '#d58cff'})[q(1, 4)]
    for i = 0, 6 do col(fc); g.circle('fill', x+.8+i*2.1, y+H-5.2-(i%2)*1.1, .95); col('#fff2c0'); g.circle('fill', x+.8+i*2.1, y+H-5.2-(i%2)*1.1, .35) end
  end
end
local function brickWall(q, c, x, y, w, h, dens)
  vr(sh(c, .10), sh(c, -.38), x, y, w, h)
  for yy = 0, h-4, 4 do for xx = (yy/4)%2 == 0 and 0 or 4, w-8, 8 do
    if q() < dens then
      local k = q(); col(k < .5 and sh(c, .28) or sh(c, -.45), k < .5 and .22 or .28)
      g.rectangle('fill', x+xx+.3, y+yy+.3, 7.4, 3.4, .5, .5)
    end
  end end
end
local function tiles(x, y, w)
  vr('#3a1a20', '#210f1a', x, y+2, w, 13.5, 1)
  for row = 0, 2 do
    local yy = y+row*4.3
    for xx = row%2 == 0 and 0 or -3, w-1, 6 do
      local a, b = math.max(0, xx), math.min(w, xx+6)
      if b-a > 1 then vr(row == 0 and '#f08a5a' or '#d56d45', '#8c3a2c', x+a+.2, yy, b-a-.4, 5.4, 1.8) end
    end
  end
  r(hex('#b9c8ff', .55), x, y, w, .7, .3)
end
local P = {}
function P.bld(d, q)
  if T.bld == 'arab' then return P.arab(d, q) elseif T.bld == 'ruin' then return P.ruin(d, q) end
  if not d.col then d.col = ({'#a04f3a', '#4f6088', '#b07f42', '#62775a', '#965064', '#7a4a6a'})[q(1, 6)] end
  local X, W, top, bot = d.x*TS, d.w*TS, d.top*TS, GYP
  local cx = X+d.chim*TS
  hr(sh(d.col, .1), sh(d.col, -.4), cx, top-18, 10, 20); vr('#8a8398', '#4c475e', cx-1.8, top-21, 13.6, 3.6, .8)
  r('#b5532f', cx+1.2, top-24, 3, 3.5, .5); r('#b5532f', cx+5.8, top-24, 3, 3.5, .5)
  M.chimneys[#M.chimneys+1] = {x=cx+3, y=top-24}
  if q() < .7 then local ax = X+2*TS; col('#23233c'); g.setLineWidth(1); g.line(ax, top, ax, top-26); g.line(ax-7, top-23, ax+7, top-23); g.line(ax-5, top-17, ax+5, top-17); for i = -6, 6, 3 do g.line(ax+i, top-25, ax+i, top-21) end end
  r(hex('#05051c', .35), X-3, top+10, W+6, bot-top-10, 2)
  brickWall(q, d.col, X, top+12, W, bot-top-12, .3)
  hr(hex('#cfd8ff', .20), hex('#cfd8ff', 0), X, top+12, 14, bot-top-12)
  hr(hex('#05051c', 0), hex('#05051c', .42), X+W-26, top+12, 26, bot-top-12)
  vr(hex('#05051c', .5), hex('#05051c', 0), X, top+14, W, 12)
  vr('#77708a', '#453f58', X-1, bot-9, W+2, 9)
  -- esquinas de piedra
  for yy = top+18, bot-14, 8 do local w = (yy/8)%2 < 1 and 6 or 4; vr('#d8c7a4', '#9c8a6e', X, yy, w, 6.6, .7); vr('#a8977a', '#6f604e', X+W-w, yy, w, 6.6, .7) end
  local shut = ({'#3f8f68', '#a5573a', '#4d74c0', '#b09040'})[q(1, 4)]
  local noWin = {}
  for _, s in ipairs(L.spawns) do if s.t == 'nb' then noWin[math.floor(s.x/TS)..','..math.floor((s.y+30)/TS)] = true end end
  for f = 0, d.fl-1 do
    local fy = GY-f*3
    for i = 1, d.w-2, 3 do
      local tx = d.x+i
      local skip = (f == 0 and d.door >= 0 and i >= d.door-1 and i <= d.door+2) or L.lad[fy-1][tx] or L.lad[fy-2][tx]
      for dx = -1, 1 do if noWin[(tx+dx)..','..fy] then skip = true end end
      if not skip then window(q, tx*TS+1, fy*TS-31, q() < .5, shut, q() < .4) end
    end
  end
  for _, s in ipairs(L.spawns) do
    if s.t == 'nb' and s.x >= X and s.x < X+W then window(function() return .99 end, s.x, s.y, false, shut, false) end
  end
  for f = 1, d.fl-1 do
    local y = (GY-f*3)*TS
    vr(hex('#05051c', .55), hex('#05051c', 0), X, y+5, W, 7)
    for xx = X+4, X+W-6, 16 do vr('#a39377', '#5f5344', xx, y+4, 4, 4.5, .8) end
    vr('#fff3d6', '#b5a27f', X-3, y, W+6, 5, 1.2); r(hex('#ffffff', .55), X-2.5, y+.1, W+5, .7, .3)
  end
  if d.door >= 0 then
    local x, dc = (d.x+d.door)*TS+1, d.goal and '#2f8f6a' or '#7d4630'
    vr('#e9dabb', '#a39072', x-3.5, bot-38, 37, 38, 3)
    vr('#1a1226', '#1a1226', x-.8, bot-34.8, 31.6, 35, 1.5)
    for _, dx in ipairs{0, 15.2} do
      vr(sh(dc, .18), sh(dc, -.35), x+dx, bot-34, 14.8, 34, .8)
      for _, py in ipairs{-30.5, -16} do r(sh(dc, -.5), x+dx+2.4, bot+py, 10, 12.4, .8); vr(sh(dc, .05), sh(dc, -.2), x+dx+3, bot+py+.6, 8.8, 11.2, .6) end
    end
    if not d.goal then D.col('#ffd98a'); g.circle('fill', x+12.8, bot-15, 1); g.circle('fill', x+17.2, bot-15, 1) end
    vr('#b9b3c8', '#6e6882', x-5, bot-2.4, 40, 2.6, .8)
    if d.goal then
      vr('#1a1226', '#1a1226', x+8.5, bot-13, 13, 13, 5); vr('#fff0b8', '#ffae4e', x+9.6, bot-11.9, 10.8, 12, 4.6)
      r('#b23a48', x-2, bot-3.2, 34, 3, 1)
      r('#3a2030', x-5, bot-54, 40, 14, 3); vr('#fff0d0', '#e2c898', x-4, bot-53, 38, 12, 2.4)
    else r('#3a3550', x+13, bot-45, 4, 4, 1); vr('#fff0b8', '#ffb657', x+13.6, bot-42.5, 2.8, 3.4, 1); M.windows[#M.windows+1] = {x=x+15, y=bot-40} end
  end
  r(hex('#05051c', .4), X, top+15, W, 3)
  tiles(X-TS, top, W+2*TS)
  vr('#6b6784', '#3a3654', X-TS, top+14, W+2*TS, 2.4, 1)
end
function P.lad(d)
  local x, y1, y2 = d.x*TS, d.y1*TS-3, (d.y2+1)*TS
  r(hex('#05051c', .3), x+3.5, y1+3, 11.5, y2-y1-3)
  for y = y1+4, y2-2, 5.4 do vr('#f0bd7c', '#8a5a30', x+3, y, 10, 2, .8) end
  for _, dx in ipairs{1.8, 11.6} do hr('#e0a868', '#7a4a28', x+dx, y1, 2.6, y2-y1, 1) end
end
function P.fence(d, q)
  local x0, top, bot = d.x*TS, (GY-d.h)*TS, GYP
  for x = x0, x0+d.w*TS-8, 8 do
    local c = mix('#a86a3a', '#7d4a28', q())
    grad(sh(c, .12), sh(c, -.5), 0, top, 0, bot); g.polygon('fill', x+.5, bot, x+.5, top+1.5, x+4, top-1.6, x+7.5, top+1.5, x+7.5, bot); grad()
    col(hex('#3a1f14', .35)); g.setLineWidth(.4); g.line(x+2.5, top+4, x+2.3, bot-3); g.line(x+5.2, top+9, x+5.4, bot-6)
    if q() < .3 then g.ellipse('line', x+4, top+q(10, 22), .9, 1.5) end
    col(hex('#c7d2ff', .4)); g.setLineWidth(.6); g.line(x+.7, top+1.5, x+4, top-1.4)
  end
  for _, y in ipairs{top+5, bot-10} do r(hex('#05051c', .3), x0, y+3, d.w*TS, 1.4); vr('#b87a45', '#6b3f22', x0, y, d.w*TS, 3.4, .8) end
end
function P.wall(d, q)
  local x, y, w, h = d.x*TS, (GY-d.h)*TS, d.w*TS, d.h*TS
  brickWall(q, '#8a4a3c', x, y, w, h, .75)
  hr(hex('#05051c', 0), hex('#05051c', .4), x+w*.5, y, w*.5, h)
  vr(hex('#05051c', .5), hex('#05051c', 0), x, y+5, w, 5)
  vr('#f2e4c6', '#a08d6e', x-2, y, w+4, 5, 1.2)
  for i = 0, w/3 do if q() < .5 then col(q() < .5 and '#3f7f4a' or '#2c5f3c'); g.ellipse('fill', x+i*3, y+5+q(0, 5), 2, 1.6) end end
end
function P.bin(d)
  local x, y = d.x*TS, GYP-TS
  grad('#8a97ad', '#3f465c', x, 0, x+16, 0); g.polygon('fill', x+1.2, y+2, x+14.8, y+2, x+13.6, y+16, x+2.4, y+16); grad()
  col(hex('#2a2f45', .6)); g.setLineWidth(.7); for i = 0, 4 do g.line(x+3.5+i*2.3, y+4, x+3.9+i*2.1, y+15) end
  vr('#c3cede', '#66718a', x-.2, y, 16.4, 3, 1.2); vr('#c3cede', '#66718a', x+5.5, y-2.2, 5, 2.4, 1)
end
function P.bench(d)
  local x, w, y = d.x*TS, d.w*TS, GYP-TS
  for _, lx in ipairs{x+4, x+w-7} do vr('#4a4a66', '#1c1c30', lx, y-13, 2.6, 29, 1); r('#1c1c30', lx-2, y+14, 6.6, 2, 1) end
  for _, yy in ipairs{y-13, y-7.4} do vr('#c98a52', '#7a4a2a', x, yy, w, 4, 1.2) end
  vr('#e8ae72', '#8a5630', x-1, y, w+2, 3.6, 1.2); r(hex('#ffffff', .4), x, y+.1, w, .6)
end
function P.tree(d, q)
  local cx, b = d.x*TS+8, GYP
  grad('#6a4636', '#2a1a22', cx-5, 0, cx+6, 0); D.blob{cx-3,b-56, cx+3,b-56, cx+3.4,b-20, cx+7,b, cx-7,b, cx-3.6,b-20}; grad()
  local function leaf(x, y, rr, a, c) grad(a, c, x-rr*.4, y-rr, x+rr*.3, y+rr); g.circle('fill', x, y, rr); grad() end
  for _, l in ipairs{{-16,-60,15},{15,-60,15},{0,-54,15},{-9,-76,16},{10,-77,15},{0,-88,14}} do leaf(cx+l[1], b+l[2], l[3], '#2b6a50', '#0f2c33') end
  for i = 1, 90 do local a, rr = q()*6.28, math.sqrt(q())*24; local x, y = cx+math.cos(a)*rr*1.15, b-71+math.sin(a)*rr*1.05
    col(mix('#5fb27a', '#153f3c', math.min(1, math.max(0, (y-b+95)/50+q()*.3-.1))), .8); g.ellipse('fill', x, y, 2.4, 1.5) end
end
function P.rail(d)
  local x0, w, b = d.x*TS, d.w*TS, GYP
  vr('#8d5a4c', '#4a2c34', x0, b-7, w, 7); vr('#e3d4b4', '#97866a', x0, b-8.4, w, 2.4, .8)
  for x = x0+3, x0+w-1, 5 do r('#232a48', x, b-31, 1.5, 23); D.col('#232a48'); g.polygon('fill', x-.8, b-31, x+.75, b-35, x+2.3, b-31) end
  vr('#3c4670', '#1c2240', x0, b-28, w, 1.8); vr('#3c4670', '#1c2240', x0, b-14, w, 1.8)
  for x = x0, x0+w-10, 6*TS do vr('#a06a58', '#4e2e36', x, b-39, 10, 39, .6); vr('#f2e4c6', '#a08d6e', x-1.5, b-42, 13, 4, 1) end
end
function P.scaf(d)
  local x0, w, b, top = d.x*TS, d.w*TS, GYP, (GY-d.n*3)*TS
  vr(hex('#4fc09a', .22), hex('#2f8f7a', .10), x0, top-12, w, b-top+12)
  for l = 0, d.n-1 do col(hex('#aab4cc', .7)); g.setLineWidth(1.1); for x = x0, x0+w-3*TS, 3*TS do g.line(x+1, (GY-l*3)*TS, x+3*TS, (GY-l*3-3)*TS+5) end; vr('#a9b4c8', '#5a637c', x0, (GY-l*3)*TS-24, w, 1.8) end
  for x = x0, x0+w, 3*TS do hr('#cfd8e8', '#5d6680', math.min(x, x0+w-3), top-12, 3, b-top+12, .8) end
  for l = 1, d.n do local y = (GY-l*3)*TS; r(hex('#05051c', .35), x0, y+5, w, 2.5); vr('#ffd48a', '#a86c30', x0-3, y, w+6, 5, 1); col(hex('#6b3f1c', .6)); g.setLineWidth(.5); for x = x0+18, x0+w-4, 26 do g.line(x, y+.4, x, y+4.6) end end
  local sx, sy = x0-46, b-30
  r('#4a4a66', sx+6, sy+12, 2.4, 18); r('#4a4a66', sx+36, sy+12, 2.4, 18)
  r('#2a2030', sx-1, sy-1, 47, 16, 2.6); vr('#ffd84a', '#f0a82a', sx, sy, 45, 14, 2)
end
function P.pit(d, q)
  if (d.k or T.pit) ~= 'barrier' then return P.hole(d, q) end
  local x, w, b = d.x*TS, d.w*TS, GYP
  vr('#141030', '#030310', x, b, w, L.LH-b)
  hr('#4a4060', '#0c0a20', x, b, 5, L.LH-b); hr('#0c0a20', '#3a3250', x+w-5, b, 5, L.LH-b)
  for _, bx in ipairs{x-15, x+w+2} do
    r('#3c3c58', bx+1.5, b-14, 1.8, 14); r('#3c3c58', bx+9.7, b-14, 1.8, 14)
    g.stencil(function() g.rectangle('fill', bx, b-15, 13, 6, 1, 1) end, 'replace', 1); g.setStencilTest('greater', 0)
    r('#fff4ea', bx, b-15, 13, 6); col('#e8483f'); for i = -1, 3 do g.polygon('fill', bx+i*6, b-9, bx+i*6+3, b-9, bx+i*6+6, b-15, bx+i*6+3, b-15) end
    g.setStencilTest()
  end
end
function P.line(d) M.lines[#M.lines+1] = d end

---------------------------------------------------------------- fondos de los demás ambientes
local layers = {}
-- rascacielos en ruinas
function layers.ruins(W, H, B, c, q, near)
  local a, b = c[1], c[2]
  local x = 0
  while x < W do
    local w = q(near and 50 or 30, near and 90 or 60); if x+w > W-20 then w = W-x end
    local h = q(near and 60 or 90, near and 150 or 190); local t = B-h
    local cut = {x, t+q(0, 20), x+w*q(20, 45)/100, t+q(10, 30), x+w*q(50, 70)/100, t, x+w, t+q(15, 40)}
    grad(a, b, 0, t, 0, B); g.polygon('fill', cut[1], B+2, cut[1], cut[2], cut[3], cut[4], cut[5], cut[6], cut[7], cut[8], cut[7], B+2); grad()
    if near then col(hex('#05030c', .25)); for yy = t+30, B-10, 12 do g.rectangle('fill', x+3, yy, w-6, 1.2) end end
    for yy = t+24, B-8, near and 12 or 9 do for xx = x+4, x+w-6, near and 9 or 6 do
      local k = q()
      if k < .04 then r(hex('#ffb060', .7), xx, yy, near and 4 or 2.4, near and 6 or 3.4, .4)
      elseif k < .5 then r(hex('#05030c', .35), xx, yy, near and 4 or 2.4, near and 6 or 3.4) end
    end end
    if q() < .5 then col(b); g.setLineWidth(1); for i = 0, 3 do g.line(x+w*.3+i*4, t+12, x+w*.3+i*4+q(-6, 6), t-q(6, 16)) end end
    x = x+w+q(2, 12)
  end
  vr(hex(c[3], 0), hex(c[3], .5), 0, B-70, W, 70); r(hex(c[3], .5), 0, B, W, H-B)
end
-- dunas y pozos de petróleo
function layers.dunes(W, H, B, c, q, near)
  local a, b = c[1], c[2]
  local base = near and B-20 or B-60
  local pts = {0, H}
  for x = 0, W, 20 do pts[#pts+1] = x; pts[#pts+1] = base+math.sin(x/W*math.pi*2*(near and 3 or 2)+(near and 1 or 0))*(near and 14 or 22)+math.sin(x/W*math.pi*10)*4 end
  pts[#pts+1] = W; pts[#pts+1] = H
  grad(b, a, 0, base-30, 0, B+40); D.fill(pts); grad()
  if not near then
    for _, mx in ipairs{120, 520, 800} do -- mesetas lejanas
      col(hex(a, .9)); g.polygon('fill', mx-70, base+8, mx-40, base-40, mx+30, base-44, mx+60, base+8)
    end
  else
    for _, dx in ipairs{90, 330, 610} do -- torres de petróleo
      local bx, by = dx, base+math.sin(dx/W*math.pi*6+1)*14+2
      col(a); g.setLineWidth(1.6); g.line(bx-14, by, bx, by-70, bx+14, by); g.setLineWidth(.8)
      for k = 0, 5 do local y = by-k*12; local w = 14-k*2.2; g.line(bx-w, y, bx+w-2.2, y-12); g.line(bx+w, y, bx-w+2.2, y-12) end
      r(a, bx-3, by-76, 6, 8); g.setLineWidth(1.2); g.line(bx+20, by, bx+20, by-24); g.line(bx+6, by-22, bx+40, by-30)
      r(a, bx+36, by-34, 8, 12, 2)
    end
  end
  r(hex(c[3], near and .25 or .4), 0, B, W, H-B)
end
-- mar con cabos lejanos
function layers.sea(W, H, B, c, q, near)
  local a, b = c[1], c[2]
  if not near then
    for _, cx in ipairs{140, 600} do
      grad(b, a, 0, B-60, 0, B); D.blob({cx-120, B+2, cx-60, B-34, cx, B-52, cx+50, B-40, cx+120, B+2}, 6); grad()
      for i = 0, 3 do r(hex('#ffd58a', .5), cx-30+i*14, B-24+(i%2)*6, 2, 3) end
    end
    vr('#10204a', '#050a20', 0, B, W, H-B)
    for i = 1, 70 do local y = B+4+q()*80; col(hex('#9ab8ff', .25*(1-(y-B)/100))); g.rectangle('fill', q()*W, y, 8+q()*24, .8) end
  else
    for x = 0, W-1, 200 do -- rocas en primer término
      local rx = x+q(10, 90)
      grad(b, a, 0, B-40, 0, B); D.blob({rx-40, B+4, rx-24, B-20, rx, B-34-q(0, 16), rx+26, B-22, rx+46, B+4}, 5); grad()
      col(hex('#c8e0ff', .35)); g.setLineWidth(1); g.line(rx-36, B+2, rx+42, B+2)
    end
    vr(hex('#0a1838', .0), hex('#0a1838', .7), 0, B, W, H-B)
  end
end
-- medina: cúpulas, alminares, palmeras
local function palm(x, y, s, cA, cB)
  col(cA); g.setLineWidth(2.2*s); g.line(x, y, x+4*s, y-24*s, x+3*s, y-44*s)
  for i = 0, 6 do local a = -math.pi+i*math.pi/6; local ex, ey = x+3*s+math.cos(a)*20*s, y-44*s+math.sin(a)*8*s+6*s
    grad(cA, cB, 0, y-50*s, 0, y-30*s); g.polygon('fill', x+3*s, y-46*s, ex, ey, x+3*s+math.cos(a)*10*s, y-42*s); grad() end
end
layers.palm = palm
function layers.medina(W, H, B, c, q, near)
  local a, b = c[1], c[2]
  local x = 0
  while x < W do
    local w = q(near and 40 or 24, near and 80 or 56); if x+w > W-20 then w = W-x end
    local h = q(near and 30 or 40, near and 70 or 100); local t = B-h
    vr(b, a, x, t, w+.5, h+2)
    for k = x+2, x+w-6, 7 do r(b, k, t-3, 4, 4) end -- almenas
    for yy = t+10, B-10, near and 14 or 10 do for xx = x+5, x+w-8, near and 12 or 8 do
      if q() < .22 then local ww = near and 4 or 2.6; r(hex('#ffc070', .7), xx, yy+ww*.6, ww, ww*1.5); g.circle('fill', xx+ww/2, yy+ww*.6, ww/2) end
    end end
    local k = q()
    if k < .2 then -- cúpula
      local cx, rr = x+w/2, math.min(w*.4, near and 22 or 16)
      grad(b, a, 0, t-rr*1.3, 0, t); g.ellipse('fill', cx, t, rr, rr*1.2); g.polygon('fill', cx-2, t-rr*1.1, cx, t-rr*1.5, cx+2, t-rr*1.1); grad()
    elseif k < .32 then -- alminar
      local tx, tw = x+w*.7, near and 12 or 9
      vr(b, a, tx, t-70, tw, 72); r(b, tx-2, t-74, tw+4, 5); vr(b, a, tx+2, t-90, tw-4, 17); r(b, tx+1, t-93, tw-2, 4)
      col(hex('#ffc070', .7)); g.circle('fill', tx+tw/2, t-80, 1.6)
    elseif k < .45 then palm(x+w+4, B, near and 1.2 or .8, a, b) end
    x = x+w+q(0, 6)
  end
  vr(hex(c[3], 0), hex(c[3], .5), 0, B-60, W, 60); r(hex(c[3], .5), 0, B, W, H-B)
end
-- bajo tierra: muros con arcos (bodega, catacumbas, alcantarilla, fábrica, tumba)
function layers.vault(W, H, B, c, q, near)
  local a, b, l = c[1], c[2], c[3]
  local vk = T.vk
  if not near then
    vr(sh(a, -.1), sh(b, -.2), 0, 0, W, H)
    -- hileras de sillares o ladrillos
    local bh = (vk == 'cellar' or vk == 'sewer') and 6 or 12
    local bw = bh*2
    for yy = 0, H, bh do for xx = (yy/bh)%2 == 0 and 0 or -bw/2, W, bw do
      local k = q(); col(k < .5 and sh(a, .12) or sh(a, -.25), .35)
      g.rectangle('fill', xx+.6, yy+.6, bw-1.2, bh-1.2, 1)
    end end
    -- arcos
    for ax = 0, W-1, 160 do
      local cx = ax+80
      grad(sh(b, -.2), sh(b, -.5), 0, 60, 0, H)
      g.rectangle('fill', cx-52, 120, 104, H-120); g.ellipse('fill', cx, 120, 52, 58); grad()
      col(sh(l, -.1), .45); g.setLineWidth(5); g.arc('line', 'open', cx, 120, 56, math.pi, 2*math.pi); g.line(cx-56, 120, cx-56, H); g.line(cx+56, 120, cx+56, H)
      if vk == 'crypt' then -- nichos con calaveras
        for _, nx in ipairs{-30, 0, 30} do for _, ny in ipairs{140, 180} do
          col(sh(b, -.6)); g.rectangle('fill', cx+nx-11, ny-6, 22, 14, 6)
          col(hex('#d8d2c0', .55)); g.circle('fill', cx+nx-4, ny+3, 3.4); g.circle('fill', cx+nx+5, ny+4, 3.4)
          col(sh(b, -.6)); g.circle('fill', cx+nx-5, ny+2.6, .9); g.circle('fill', cx+nx-2.6, ny+2.6, .9)
        end end
      elseif vk == 'cellar' then -- toneles al fondo
        for i = -1, 1 do local bx = cx+i*30; grad('#7a4426', '#3a1e12', bx-12, 0, bx+12, 0); g.ellipse('fill', bx, 220, 13, 16); grad()
          col(hex('#2a160c', .7)); g.setLineWidth(1.2); g.ellipse('line', bx, 220, 13, 16); g.line(bx-12, 214, bx+12, 214); g.line(bx-12, 226, bx+12, 226) end
      elseif vk == 'sewer' then
        col(hex('#0a1a10', .8)); g.ellipse('fill', cx, 200, 30, 30); col(hex('#7ab080', .3)); g.setLineWidth(3); g.ellipse('line', cx, 200, 30, 30)
        vr(hex('#6a9a60', .25), hex('#6a9a60', 0), cx-8, 228, 16, 60)
      elseif vk == 'tomb' then -- pinturas en las paredes: soles y ojos (diseño propio)
        col(hex('#d8a858', .45)); g.circle('fill', cx, 160, 10)
        for k2 = 0, 7 do local an = k2*math.pi/4; g.line(cx+math.cos(an)*13, 160+math.sin(an)*13, cx+math.cos(an)*19, 160+math.sin(an)*19) end
        col(hex('#4a90a8', .45)); g.ellipse('fill', cx-28, 196, 8, 4); g.ellipse('fill', cx+28, 196, 8, 4)
        col(hex('#2a1a08', .6)); g.circle('fill', cx-28, 196, 2.4); g.circle('fill', cx+28, 196, 2.4)
      elseif vk == 'factory' then
        col(hex('#06100e', .8)); g.rectangle('fill', cx-30, 150, 60, 80, 4)
        for i = 0, 4 do r(hex('#ffb060', .35), cx-26+i*12, 156, 8, 10, 1) end
      end
    end
    if vk == 'tomb' then -- frisos de colores
      for _, y in ipairs{40, 250} do
        for xx = 0, W, 16 do col(hex(({'#c84a3a', '#3a8aa8', '#d8b048'})[(xx/16)%3+1], .35)); g.rectangle('fill', xx, y, 14, 8) end
      end
    end
  else
    -- capa cercana: pilares u tuberías
    if T.midK == 'pipes' then
      for i, y in ipairs{70, 96, 250} do
        local rad = 7+i*2
        hr(sh(l, -.2), sh(b, -.3), 0, y-rad, W, rad*2)
        grad(sh(l, .1), sh(b, -.4), 0, y-rad, 0, y+rad); g.rectangle('fill', 0, y-rad, W, rad*2); grad()
        for xx = 30+i*20, W, 130 do r(sh(b, -.4), xx, y-rad-2, 7, rad*2+4, 1); col(sh(l, .2)); g.circle('fill', xx+3.5, y-rad+1, 1); g.circle('fill', xx+3.5, y+rad-1, 1) end
      end
      for xx = 60, W, 240 do grad(sh(l, -.1), sh(b, -.5), xx, 0, xx+18, 0); g.rectangle('fill', xx, 0, 18, H); grad() end
    else
      for xx = 40, W, 200 do
        grad(sh(l, -.15), sh(b, -.45), xx, 0, xx+26, 0); g.rectangle('fill', xx, 0, 26, H); grad()
        vr(sh(l, 0), sh(b, -.2), xx-5, 0, 36, 10); vr(sh(l, 0), sh(b, -.2), xx-5, 250, 36, 10)
      end
    end
  end
end
-- capa cercana sin nada (se usa solo el color)
function layers.none() end
---------------------------------------------------------------- piezas de los demás ambientes
-- Relleno de un bloque macizo según el material
local function mass(k, x, y, w, h, q, top)
  if k == 'brick' then
    local c = T.blockCol or '#8a4a3c'
    brickWall(q, c, x, y, w, h, .75)
    if top then vr(sh(c, .35), sh(c, -.1), x-1, y, w+2, 4, 1) end
  elseif k == 'stone' or k == 'sand' then
    local c = k == 'stone' and '#5a6078' or '#c09058'
    vr(sh(c, .05), sh(c, -.35), x, y, w, h)
    for yy = 0, h-1, 16 do for xx = (yy/16)%2 == 0 and 0 or -12, w-1, 24 do
      local a, b = math.max(0, xx), math.min(w, xx+24)
      vr(sh(c, .12+q()*.08), sh(c, -.25-q()*.1), x+a+.5, y+yy+.5, b-a-1, 15, 1.5)
      if q() < .15 then col(sh(c, -.45), .6); g.setLineWidth(.5); local cx = x+a+q(3, 14); g.line(cx, y+yy+2, cx+q(-3, 3), y+yy+8, cx+q(-2, 4), y+yy+13) end
      if k == 'sand' and q() < .12 and b-a > 14 then col(sh(c, -.4), .55); g.setLineWidth(.7) -- grabados propios: ojo, pez, gato
        local gx, gy = x+a+12, y+yy+8; local s2 = q(1, 3)
        if s2 == 1 then g.ellipse('line', gx, gy, 5, 2.6); g.circle('fill', gx, gy, 1.2)
        elseif s2 == 2 then g.polygon('line', gx-5, gy, gx-1, gy-2.5, gx+3, gy, gx-1, gy+2.5); g.polygon('line', gx+3, gy, gx+6, gy-2, gx+6, gy+2)
        else g.ellipse('line', gx, gy+1.5, 3, 3.6); g.polygon('line', gx-3, gy-1, gx-2.4, gy-4.5, gx-.6, gy-2); g.polygon('line', gx+3, gy-1, gx+2.4, gy-4.5, gx+.6, gy-2) end
      end
    end end
    if k == 'stone' then for i = 1, math.floor(w/10) do if q() < .5 then col(q() < .5 and '#4a7a5a' or '#3a5a48', .7); g.ellipse('fill', x+q()*w, y+q(1, 5), 2.4, 1.5) end end end
    if top then vr(sh(c, .4), sh(c, 0), x-1, y, w+2, 3, 1) end
  elseif k == 'concrete' then
    local c = '#7a7684'
    vr(sh(c, .05), sh(c, -.4), x, y, w, h)
    for yy = 0, h-1, 24 do col(sh(c, -.5), .5); g.rectangle('fill', x, y+yy, w, .8) end
    for i = 1, math.max(1, math.floor(w*h/500)) do col(sh(c, -.5), .7); g.setLineWidth(.6); local cx, cy = x+q()*w, y+q()*h; g.line(cx, cy, cx+q(-6, 6), cy+q(3, 8), cx+q(-8, 8), cy+q(8, 14)) end
    if top then
      vr(sh(c, .35), sh(c, 0), x-1, y, w+2, 3, .6)
      col('#8a5a40'); g.setLineWidth(.9); for xx = x+4, x+w-3, 9 do if q() < .6 then g.line(xx, y, xx+q(-3, 3), y-q(3, 8)) end end
    end
  elseif k == 'metal' then
    local c = '#4a6a78'
    vr(sh(c, .1), sh(c, -.4), x, y, w, h)
    for yy = 0, h-1, 16 do for xx = 0, w-1, 16 do
      vr(sh(c, .18), sh(c, -.25), x+xx+.6, y+yy+.6, 14.8, 14.8, 1.2)
      col(sh(c, -.5)); for _, p in ipairs{{2.5,2.5},{13.5,2.5},{2.5,13.5},{13.5,13.5}} do g.circle('fill', x+xx+p[1], y+yy+p[2], .7) end
    end end
    if top then
      g.stencil(function() g.rectangle('fill', x, y, w, 4) end, 'replace', 1); g.setStencilTest('greater', 0)
      r('#f0c040', x, y, w, 4); col('#2a2a30'); for xx = x-6, x+w, 8 do g.polygon('fill', xx, y+4, xx+4, y+4, xx+8, y, xx+4, y) end
      g.setStencilTest()
    end
  elseif k == 'rock' then
    local c = '#4a5068'
    vr(sh(c, .0), sh(c, -.45), x, y+3, w, h-3, 4)
    for i = 1, math.max(2, math.floor(w*h/180)) do
      local rx, ry, rr = x+4+q()*(w-8), y+6+q()*(h-8), 4+q()*6
      grad(sh(c, .2), sh(c, -.4), rx-rr, ry-rr, rx+rr*.4, ry+rr); g.ellipse('fill', rx, ry, rr, rr*.8); grad()
    end
    if top then vr('#7a8aa8', sh(c, 0), x, y, w, 5, 3); col('#3a6a5a', .8); for xx = x+3, x+w-3, 6 do if q() < .5 then g.ellipse('fill', xx, y+5, 2.6, 1.4) end end end
  end
end
function P.block(d, q)
  local x, y, w, h = d.x*TS, d.y*TS, d.w*TS, d.h*TS
  r(hex('#05051c', .3), x+3, y+3, w, h, 2)
  mass(d.k or T.block, x, y, w, h, q, true)
  vr(hex('#05051c', 0), hex('#05051c', .35), x, y+h-8, w, 8)
end
function P.ceil(d, q)
  local x, w, h = d.x*TS, d.w*TS, d.h*TS
  mass(d.k or T.block, x, 0, w, h, q, false)
  local k = d.k or T.block
  vr(hex('#05051c', 0), hex('#05051c', .5), x, h-10, w, 10)
  if k == 'stone' or k == 'rock' or k == 'sand' then -- estalactitas
    local c = k == 'sand' and '#a07848' or '#4a5068'
    for xx = x+4, x+w-6, 9 do if q() < .6 then local l = q(4, 12); grad(sh(c, .1), sh(c, -.4), 0, h, 0, h+l); g.polygon('fill', xx, h, xx+5, h, xx+2.5, h+l); grad() end end
  elseif k == 'brick' then
    vr(sh(T.blockCol or '#8a4a3c', .2), sh(T.blockCol or '#8a4a3c', -.3), x, h-4, w, 4)
    for xx = x+8, x+w-4, 23 do if q() < .4 then col(hex('#8ac0a0', .5)); g.circle('fill', xx, h+2, 1) end end
  elseif k == 'metal' then
    hr('#6a8a98', '#2a4048', x, h-7, w, 7); for xx = x+10, x+w-4, 40 do r('#2a3a40', xx, h-9, 6, 11, 1) end
  end
end
function P.plat(d, q)
  local x, y, w = d.x*TS, d.y*TS, d.w*TS
  local k = d.k or T.plat
  if k == 'none' then return end
  r(hex('#05051c', .3), x+2, y+4, w, 4, 1)
  if k == 'plank' then
    for _, lx in ipairs{x+4, x+w-8} do vr('#6a4a3a', '#2a1a1a', lx, y+3, 3, 10, .5); col('#2a1a1a'); g.polygon('fill', lx, y+12, lx+3, y+12, lx-3, y+20) end
    vr('#e0a466', '#8a5430', x-1, y, w+2, 5, 1.2); col(hex('#5a3018', .6)); g.setLineWidth(.5); for xx = x+12, x+w-4, 14 do g.line(xx, y+.5, xx, y+4.5) end
    r(hex('#ffffff', .35), x, y+.1, w, .6)
  elseif k == 'girder' then
    vr('#e0604a', '#8a2a24', x, y, w, 2.4); vr('#c04a3a', '#7a2420', x, y+6, w, 2.4); r('#9a3428', x, y+2, w, 4)
    col('#5a1a18'); for xx = x+4, x+w-3, 8 do g.circle('fill', xx, y+4, 1.5) end
    r(hex('#ffffff', .35), x, y+.1, w, .5)
  elseif k == 'ledge' then
    local c = T.block == 'sand' and '#c8985c' or '#6a7088'
    vr(sh(c, .3), sh(c, -.35), x-1, y, w+2, 7, 1.5)
    for xx = x, x+w-1, 16 do col(sh(c, -.5), .6); g.rectangle('fill', xx, y+1, .7, 6) end
    for xx = x+6, x+w-8, 32 do grad(sh(c, 0), sh(c, -.5), 0, y+7, 0, y+14); g.polygon('fill', xx, y+7, xx+8, y+7, xx+4, y+14); grad() end
  elseif k == 'pipe' then
    grad('#a8c8c8', '#3a5a60', 0, y, 0, y+9); g.rectangle('fill', x-2, y, w+4, 9, 4.5); grad()
    for xx = x, x+w, 48 do vr('#c8d8d8', '#4a6a70', xx-2, y-1, 5, 11, 1); col('#2a3a40'); g.circle('fill', xx+.5, y+1.2, .6); g.circle('fill', xx+.5, y+7.8, .6) end
    r(hex('#ffffff', .4), x, y+1.4, w, .8, .4)
  elseif k == 'awning' then
    local cA, cB = ({'#d84a4a', '#3a8ad0', '#e0a030', '#4aa070'})[q(1, 4)], '#f4ead8'
    g.stencil(function() g.polygon('fill', x-2, y, x+w+2, y, x+w+5, y+9, x-5, y+9) end, 'replace', 1); g.setStencilTest('greater', 0)
    for xx = x-6, x+w+6, 8 do grad(xx % 16 < 8 and cA or cB, sh(xx % 16 < 8 and cA or cB, -.4), 0, y, 0, y+9); g.rectangle('fill', xx, y, 4, 9); grad() end
    g.setStencilTest()
    for xx = x-5, x+w+5, 4 do col(cA); g.circle('fill', xx, y+9.4, 1.8) end
    r(hex('#ffffff', .45), x-2, y, w+4, .7)
    col('#3a2a20'); g.setLineWidth(.8); g.line(x-2, y+1, x-6, y+16); g.line(x+w+2, y+1, x+w+6, y+16)
  end
end
-- hoyos que no son de obras: hueco, agua, petróleo
function P.hole(d, q)
  local x, w, b = d.x*TS, d.w*TS, GYP
  local k = d.k or T.pit
  if k == 'water' then
    vr('#0e2a40', '#020812', x, b+6, w, L.LH-b)
    r(hex('#8ac8ff', .55), x, b+6, w, 1); for i = 1, d.w*2 do col(hex('#b8e0ff', .35)); g.rectangle('fill', x+q()*(w-8), b+9+q()*14, 3+q()*6, .7) end
  elseif k == 'oil' then
    vr('#1a1420', '#050308', x, b+5, w, L.LH-b)
    hr(hex('#ff70c0', .35), hex('#60e0ff', .35), x+4, b+6, w-8, 1.4); r(hex('#ffffff', .4), x+6, b+8, w*.3, .6)
  else
    vr('#0a0818', '#020208', x, b, w, L.LH-b)
  end
  hr(hex('#000000', .5), hex('#000000', 0), x, b, 6, L.LH-b); hr(hex('#000000', 0), hex('#000000', .5), x+w-6, b, 6, L.LH-b)
end
-- puerta de salida de los niveles intermedios
function P.exit(d, q)
  local x, b = d.x*TS, d.y*TS
  local fc = T.under and T.vault[3] or '#b8a088'
  grad(sh(fc, .25), sh(fc, -.4), 0, b-64, 0, b)
  g.rectangle('fill', x-4, b-46, 56, 46); g.ellipse('fill', x+24, b-46, 28, 18); grad()
  col(sh(fc, -.6)); g.rectangle('fill', x+5, b-40, 38, 40); g.ellipse('fill', x+24, b-40, 19, 13)
  grad('#f0b868', '#9a4a22', 0, b-52, 0, b); g.rectangle('fill', x+7, b-40, 34, 40); g.ellipse('fill', x+24, b-40, 17, 11); grad()
  for k = 0, 2 do col(sh(fc, -.5), .5); g.rectangle('fill', x-4, b-40+k*14, 6, 1); g.rectangle('fill', x+46, b-34+k*14, 6, 1) end
  r('#3a2030', x+6, b-82, 36, 13, 3); vr('#7ae07a', '#3aa050', x+7, b-81, 34, 11, 2.4)
  col('#ffffff'); g.polygon('fill', x+31, b-75.5, x+25, b-79, x+25, b-72); r('#ffffff', x+13, b-77, 12, 3)
  M.windows[#M.windows+1] = {x=x+24, y=b-20}
end
-- edificio árabe: muros encalados, ventanas con celosía y azotea plana
function P.arab(d, q)
  local X, W, top, bot = d.x*TS, d.w*TS, d.top*TS, GYP
  local c = d.col or ({'#e8d4b0', '#d8b890', '#e0c0a0', '#c8a888'})[q(1, 4)]
  r(hex('#05051c', .35), X-3, top+8, W+6, bot-top-8, 2)
  vr(sh(c, .05), sh(c, -.42), X, top+6, W, bot-top-6)
  for i = 1, d.w*d.fl do col(sh(c, -.2), .35); g.ellipse('fill', X+q()*W, top+10+q()*(bot-top-14), 3+q()*6, 2+q()*3) end
  hr(hex('#05051c', 0), hex('#05051c', .35), X+W-24, top+6, 24, bot-top-6)
  local wc = ({'#3a7ab0', '#2a8a7a', '#a84a3a'})[q(1, 3)]
  for f = 0, d.fl-1 do
    local fy = GY-f*3
    for i = 1, d.w-2, 3 do
      local tx = d.x+i
      local skip = (f == 0 and d.door >= 0 and i >= d.door-1 and i <= d.door+2) or L.lad[fy-1][tx] or L.lad[fy-2][tx]
      if not skip then
        local x, y = tx*TS+2, fy*TS-30
        r(sh(c, -.5), x-2, y-2, 16, 24, 7)
        if q() < .45 then vr('#ffe0a0', '#f08a40', x, y, 12, 21, 6); M.windows[#M.windows+1] = {x=x+6, y=y+10}
        else vr(sh(wc, .1), sh(wc, -.4), x, y, 12, 21, 6) end
        col(sh(wc, -.5), .8); g.setLineWidth(.6); for k = 3, 18, 3 do g.line(x+1, y+k, x+11, y+k) end; for k = 3, 10, 3 do g.line(x+k, y+2, x+k, y+21) end
        vr(sh(c, .2), sh(c, -.2), x-3, y+21, 18, 2.4, .6)
      end
    end
  end
  for f = 1, d.fl-1 do local y = (GY-f*3)*TS; vr(sh(c, .25), sh(c, -.25), X-2, y, W+4, 4, 1); vr(hex('#05051c', .4), hex('#05051c', 0), X, y+4, W, 6) end
  if d.door >= 0 then
    local x, dc = (d.x+d.door)*TS+1, d.goal and '#2f8f6a' or ({'#2a6aa8', '#a85a2a', '#3a8a6a'})[q(1, 3)]
    r(sh(c, -.5), x-4, bot-40, 38, 40, 16)
    vr(sh(dc, .15), sh(dc, -.4), x-1, bot-37, 32, 37, 14)
    col(sh(dc, -.6)); for i = 0, 2 do for j = 0, 3 do g.circle('fill', x+6+i*9, bot-26+j*7, .9) end end
    if d.goal then vr('#fff0b8', '#ffae4e', x+9, bot-14, 12, 14, 5) end
  end
  -- azotea con almenas
  vr(sh(c, .3), sh(c, -.1), X-TS, top, W+2*TS, 6, 1)
  for xx = X-TS, X+W+TS-6, 10 do vr(sh(c, .3), sh(c, -.1), xx, top-5, 6, 6, 1) end
  r(hex('#ffffff', .35), X-TS, top, W+2*TS, .7)
end
-- edificio en ruinas: hormigón, ventanas rotas
function P.ruin(d, q)
  local X, W, top, bot = d.x*TS, d.w*TS, d.top*TS, GYP
  local c = d.col or ({'#6a6478', '#7a7086', '#5a5a70'})[q(1, 3)]
  r(hex('#05051c', .35), X-3, top+8, W+6, bot-top-8, 2)
  mass('concrete', X, top+4, W, bot-top-4, q, false)
  col(c, .4); g.rectangle('fill', X, top+4, W, bot-top-4)
  for f = 0, d.fl-1 do
    local fy = GY-f*3
    for i = 1, d.w-2, 3 do
      local tx = d.x+i
      local skip = (f == 0 and d.door >= 0 and i >= d.door-1 and i <= d.door+2) or L.lad[fy-1][tx] or L.lad[fy-2][tx]
      if not skip then
        local x, y = tx*TS+1, fy*TS-30
        r('#0c0a14', x-1, y-1, 16, 23, .6)
        if q() < .2 then vr('#ffd890', '#e08040', x, y, 14, 21); M.windows[#M.windows+1] = {x=x+7, y=y+10} else vr('#1a2440', '#0a0c18', x, y, 14, 21) end
        col(hex('#a0c0ff', .4)); g.polygon('fill', x, y, x+q(4, 12), y, x, y+q(6, 16))
        col(hex('#a0c0ff', .25)); g.polygon('fill', x+14, y+21, x+14-q(3, 8), y+21, x+14, y+21-q(5, 12))
      end
    end
  end
  for f = 1, d.fl-1 do local y = (GY-f*3)*TS; vr('#9a96a6', '#5a5668', X-2, y, W+4, 4) end
  if d.door >= 0 then local x = (d.x+d.door)*TS+1; r('#0c0a14', x-2, bot-36, 34, 36, 1); vr('#2a2a3a', '#14141e', x, bot-34, 30, 34) end
  -- borde roto con varillas
  vr('#a8a4b6', '#6a6678', X-TS, top, W+2*TS, 5, .5)
  col('#8a5a40'); g.setLineWidth(1); for xx = X-TS+5, X+W+TS-5, 11 do if q() < .6 then g.line(xx, top, xx+q(-4, 4), top-q(4, 10)) end end
end
---------------------------------------------------------------- decorados sueltos
local PR = {}
local function fx(k, x, y, s) M.fx[#M.fx+1] = {k=k, x=x, y=y, s=s or 1} end
function PR.barrel(x, b, q)
  grad('#a8643a', '#4a2414', x+1, 0, x+15, 0); g.rectangle('fill', x+1, b-18, 14, 18, 4); grad()
  for _, y in ipairs{b-15, b-4} do r('#3a3240', x+.5, y, 15, 2) end
  r(hex('#ffffff', .3), x+3, b-17, 1.2, 15)
end
function PR.rack(x, b, q) -- botellero
  vr('#6a3a24', '#2a140c', x, b-44, 40, 44, 1)
  for i = 0, 3 do for j = 0, 4 do col('#1a0c08'); g.circle('fill', x+5+i*10, b-38+j*8, 3.4); col(q() < .5 and '#3a7a3a' or '#7a2a3a'); g.circle('fill', x+5+i*10, b-38+j*8, 2.4) end end
end
function PR.bones(x, b, q)
  for i = 0, 2 do col('#e8e0c8'); local bx = x+2+i*5; g.ellipse('fill', bx+4, b-2-i%2*2, 6, 1.4, -0.3+i*.3) end
  col('#f0e8d0'); g.circle('fill', x+18, b-5, 4.4); col('#2a2430'); g.circle('fill', x+16.5, b-5.5, 1.1); g.circle('fill', x+19.5, b-5.5, 1.1)
end
function PR.column(x, b, q, d)
  local h = (d.h or 6)*TS
  local c = T.block == 'sand' and '#c8985c' or T.block == 'stone' and '#7a8098' or '#9a8a7a'
  hr(sh(c, .2), sh(c, -.45), x+1, b-h, 14, h)
  for xx = x+4, x+12, 4 do col(sh(c, -.4), .6); g.rectangle('fill', xx, b-h+6, .8, h-12) end
  vr(sh(c, .3), sh(c, -.2), x-3, b-h, 22, 6, 1.5); vr(sh(c, .2), sh(c, -.3), x-3, b-6, 22, 6, 1.5)
  if T.block == 'sand' then for k = 0, 3 do col(hex(({'#c84a3a', '#3a8aa8'})[k%2+1], .55)); g.rectangle('fill', x+1, b-h+10+k*5, 14, 2.4) end end
end
function PR.palm(x, b, q)
  local cx = x+8
  col('#5a3a2a'); g.setLineWidth(5); g.line(cx, b, cx+5, b-40, cx+2, b-74)
  col('#3a2418'); g.setLineWidth(.8); for y = b-6, b-70, -6 do g.line(cx-1+(b-y)*.05, y, cx+4+(b-y)*.05, y-2) end
  for i = 0, 7 do local a = -math.pi*1.05+i*math.pi/6.4; local l = 28+q()*8
    local ex, ey = cx+2+math.cos(a)*l, b-74+math.sin(a)*l*.5+10
    grad('#4ab070', '#1a5a40', 0, b-90, 0, b-50); g.polygon('fill', cx+2, b-76, ex, ey, cx+2+math.cos(a)*l*.5, b-74+math.sin(a)*l*.2+2); grad() end
end
function PR.derrick(x, b, q) -- torre de petróleo en primer plano
  local cx = x+24
  col('#3a2430'); g.setLineWidth(2.4); g.line(cx-22, b, cx, b-150, cx+22, b); g.setLineWidth(1.2)
  for k = 0, 9 do local y = b-k*15; local w = 22-k*2.2; g.line(cx-w, y, cx+w-2.2, y-15); g.line(cx+w, y, cx-w+2.2, y-15); g.line(cx-w, y, cx+w, y) end
  r('#3a2430', cx-6, b-160, 12, 12); r('#5a3a40', cx-30, b-4, 60, 4)
  col('#3a2430'); g.setLineWidth(2); g.line(cx+8, b-150, cx+30, b-150, cx+30, b-120)
  fx('flame', cx+30, b-122, 1.3)
end
function PR.lighthouse(x, b, q)
  local cx, h = x+24, 200
  grad('#f4f0e8', '#8a8a9a', cx-20, 0, cx+20, 0); g.polygon('fill', cx-22, b, cx-14, b-h, cx+14, b-h, cx+22, b); grad()
  for k = 0, 3 do local y1, y2 = b-h+20+k*45, b-h+42+k*45; local w1, w2 = 14+(y1-(b-h))*8/h, 14+(y2-(b-h))*8/h
    col('#c83a3a'); g.polygon('fill', cx-w1, y1, cx+w1, y1, cx+w2, y2, cx-w2, y2) end
  r('#2a2a3a', cx-19, b-h-4, 38, 5, 1); r('#ffe8a0', cx-11, b-h-22, 22, 18, 2); col('#2a2a3a'); g.setLineWidth(1); for k = -1, 1 do g.line(cx+k*7, b-h-22, cx+k*7, b-h-4) end
  col('#c83a3a'); g.polygon('fill', cx-14, b-h-22, cx, b-h-36, cx+14, b-h-22)
  r('#3a2a30', cx-6, b-26, 12, 26, 5)
  fx('beam', cx, b-h-13)
end
function PR.boat(x, b, q)
  grad('#c86a3a', '#6a2a1a', 0, b-14, 0, b+4); g.polygon('fill', x-4, b-14, x+60, b-14, x+52, b+2, x+4, b+2); grad()
  r('#f4ead8', x, b-17, 56, 3, 1); col('#4a3a30'); g.setLineWidth(1.6); g.line(x+28, b-17, x+28, b-70)
  grad('#f8f0e0', '#c0b8a8', 0, b-70, 0, b-20); g.polygon('fill', x+30, b-68, x+56, b-22, x+30, b-22); grad()
end
function PR.cone(x, b, q)
  col('#f07a2a'); g.polygon('fill', x+3, b, x+8, b-14, x+13, b); r('#ffffff', x+5.6, b-8, 4.8, 2); r('#3a3a48', x+1, b-1.5, 14, 1.5)
end
function PR.statue(x, b, q) -- gato sentado de piedra (diseño propio)
  local c = T.block == 'sand' and '#d8a860' or '#8a90a8'
  vr(sh(c, .1), sh(c, -.4), x-4, b-10, 24, 10, 1)
  grad(sh(c, .3), sh(c, -.35), x, b-50, x+16, b); D.blob({x+2, b-10, x+1, b-26, x+4, b-36, x+12, b-36, x+15, b-24, x+14, b-10}, 5)
  g.ellipse('fill', x+8, b-40, 6, 6); g.polygon('fill', x+2.6, b-42, x+3.4, b-51, x+7, b-45); g.polygon('fill', x+13.4, b-42, x+12.6, b-51, x+9, b-45); grad()
  col(sh(c, -.5)); g.circle('fill', x+6, b-41, .9); g.circle('fill', x+10, b-41, .9)
  col('#d8b048'); g.circle('fill', x+8, b-33, 1.4)
end
function PR.amphora(x, b, q)
  grad('#d0804a', '#7a3a20', x+2, 0, x+14, 0); D.blob({x+6, b, x+2, b-8, x+3, b-16, x+6, b-20, x+10, b-20, x+13, b-16, x+14, b-8, x+10, b}, 5); grad()
  r('#7a3a20', x+5, b-23, 6, 3, 1); col(hex('#2a1408', .6)); g.rectangle('fill', x+3, b-12, 10, 1.4)
end
function PR.rubble(x, b, q)
  for i = 1, 6 do local rx = x+q()*28; local s = 3+q()*5; grad('#9a96a6', '#4a4658', 0, b-s*2, 0, b); g.polygon('fill', rx-s, b, rx-s*.4, b-s*1.4, rx+s*.6, b-s, rx+s, b); grad() end
end
function PR.torch(x, b, q) -- antorcha en la pared, a 2 casillas del suelo
  local y = b-34
  r('#3a2a20', x+6, y, 4, 12, 1); vr('#8a6a40', '#3a2a18', x+4, y-3, 8, 4, 1)
  fx('flame', x+8, y-4, .8)
end
function PR.lantern(x, b, q) -- farol colgado de un poste
  col('#2a2030'); g.setLineWidth(1.6); g.line(x+8, b, x+8, b-52, x+18, b-52); g.setLineWidth(.8); g.line(x+18, b-52, x+18, b-46)
  vr('#ffe8a0', '#e08a30', x+14, b-46, 8, 10, 2); col('#5a3a20'); g.polygon('fill', x+13, b-46, x+18, b-50, x+23, b-46); g.rectangle('fill', x+13, b-36.5, 10, 1.5)
  M.windows[#M.windows+1] = {x=x+18, y=b-41}
end
function PR.pipev(x, b, q, d) -- tubería vertical con escape de vapor
  local h = (d.h or 8)*TS
  hr('#8aa8a8', '#2a4a50', x+2, b-h, 12, h)
  for y = b-h+10, b-10, 30 do vr('#b8d0d0', '#3a5a60', x, y, 16, 5, 1) end
  r('#c84a3a', x-4, b-h*.5, 24, 3, 1); col('#c84a3a'); g.circle('fill', x+8, b-h*.5+1.5, 4)
  if T.steam then fx('steam', x+8, b-h*.5, 1) end
end
function PR.stall(x, b, q) -- puesto del zoco
  local w = 56
  for _, lx in ipairs{x+2, x+w-4} do r('#4a3020', lx, b-36, 3, 36) end
  vr('#b07040', '#6a3a20', x, b-14, w, 14, 1)
  for i = 0, 4 do col(({'#e0a030', '#c84a3a', '#5ab060', '#f0e0c0'})[q(1, 4)]); g.circle('fill', x+8+i*10, b-16, 4) end
  local cA = ({'#d84a4a', '#3a8ad0', '#e0a030'})[q(1, 3)]
  for xx = x-4, x+w, 8 do vr(xx % 16 < 8 and cA or '#f4ead8', sh(cA, -.3), xx, b-44, 8, 9) end
  col(cA); for xx = x-2, x+w+2, 5 do g.circle('fill', xx, b-35, 2) end
end
function PR.cactus(x, b, q)
  grad('#5ab070', '#1a5a3a', x+4, 0, x+12, 0)
  g.rectangle('fill', x+5, b-30, 6, 30, 3); g.rectangle('fill', x, b-22, 4, 10, 2); g.rectangle('fill', x, b-14, 6, 3); g.rectangle('fill', x+12, b-26, 4, 12, 2); g.rectangle('fill', x+10, b-16, 6, 3); grad()
end
function PR.buoy(x, b, q)
  col('#c83a3a'); g.polygon('fill', x+2, b, x+8, b-18, x+14, b); r('#ffffff', x+5, b-10, 6, 3); r('#2a2a3a', x+7, b-26, 2, 8)
  fx('blink', x+8, b-26)
end
function PR.crates(x, b, q) -- pila de cajas de fondo (sin colisión)
  for i = 0, 2 do vr('#a07040', '#5a3a20', x+i*14, b-14, 13, 14, 1) end
  vr('#a07040', '#5a3a20', x+7, b-28, 13, 14, 1)
end
function P.prop(d, q) local f = PR[d.k]; if f then f(d.x*TS, d.y*TS, q, d) end end
local order = {bld=0, tree=1, prop=1, fence=2, rail=2, scaf=3, wall=3, bench=3, block=3, ceil=3, exit=3, plat=4, line=4, lad=5, bin=5, pit=7}
local GC = {
  dirt={'#7a5a40', '#3a2418', '#a07a58'}, plank={'#8a5a38', '#3a2016', '#c08a5a'}, stone={'#5a6078', '#20232e', '#8a90a8'},
  sewer={'#4a5a48', '#18201a', '#7a9070'}, metal={'#4a6a78', '#14222a', '#8ab0c0'}, rubble={'#6a6678', '#24222e', '#9a96a8'},
  pier={'#8a6040', '#2a1a12', '#c09060'}, sand={'#d8a868', '#8a5a34', '#f4d098'}, tomb={'#a88050', '#4a3418', '#d8b078'},
  pavers={'#a8846a', '#4a3428', '#d8b898'},
}
local function ground(x0, x1)
  local k = T.ground
  for x = math.max(0, x0), math.min(L.COLS-1, x1) do if L.map[GY][x] == S then
    local px, q = x*TS, R(x+77)
    local H = L.LH-GYP
    if k == 'street' then
      vr('#3a3766', '#1a1838', px, GYP, TS+.3, H)
      for row = 0, 3 do local yy = GYP+11+row*5.4; for i = 0, 1 do local xx = px+i*8+(row%2)*4
        vr(mix('#5a5890', '#45437a', q()), '#2a2852', xx-3.7, yy, 7.3, 4.7, 1.6) end end
      vr('#c3c0dc', '#8d89b0', px, GYP, TS+.3, 7); r(hex('#f2f0ff', .7), px, GYP, TS+.3, .8)
      col(hex('#5b5788', .6)); g.setLineWidth(.5); g.line(px, GYP+1, px-1.5, GYP+7)
      vr('#6f6b98', '#403c68', px, GYP+7, TS+.3, 3)
    else
      local c = GC[k]
      vr(c[1], c[2], px, GYP, TS+.3, H)
      if k == 'dirt' or k == 'rubble' then
        for i = 1, 5 do col(mix(c[3], c[2], q()), .8); g.ellipse('fill', px+q()*16, GYP+6+q()*24, 1.5+q()*2, 1+q()*1.4) end
        vr(c[3], c[1], px, GYP, TS+.3, 4); for i = 0, 3 do col(c[3]); g.circle('fill', px+q()*16, GYP+1, 1+q()*1.5) end
      elseif k == 'plank' or k == 'pier' then
        vr(sh(c[3], .1), sh(c[1], -.2), px, GYP, TS+.3, 6); col(sh(c[2], -.2)); g.rectangle('fill', px+(x%3 == 0 and 0 or 15.5), GYP, .8, 6)
        r(hex('#ffffff', .3), px, GYP, TS+.3, .6)
        if k == 'pier' then hr(sh(c[1], -.2), sh(c[2], -.3), px+5, GYP+6, 5, H) end
      elseif k == 'stone' or k == 'tomb' or k == 'pavers' then
        local w = k == 'pavers' and 8 or 16
        for row = 0, 2 do local yy = GYP+row*10; for i = 0, TS/w-1 do vr(mix(c[3], c[1], q()*.6+.2), c[2], px+i*w+.5+(row%2)*(w/2), yy+.5, w-1, 9.4, 1.4) end end
        r(hex('#ffffff', .3), px, GYP, TS+.3, .7)
      elseif k == 'sewer' then
        vr(c[3], c[1], px, GYP, TS+.3, 6); r(hex('#cfe8c0', .35), px, GYP, TS+.3, .7)
        for row = 0, 3 do local yy = GYP+8+row*5; vr(sh(c[1], .1), sh(c[2], 0), px+(row%2)*8-4, yy, 7.4, 4.4, 1); vr(sh(c[1], .1), sh(c[2], 0), px+(row%2)*8+4, yy, 7.4, 4.4, 1) end
      elseif k == 'metal' then
        vr(c[3], c[1], px, GYP, TS+.3, 6); col(sh(c[2], -.3)); for i = 2, 14, 4 do g.rectangle('fill', px+i, GYP+1.5, 2, 3) end
        r(hex('#ffffff', .35), px, GYP, TS+.3, .7); col(sh(c[2], -.5)); g.circle('fill', px+1.5, GYP+3, .6)
      elseif k == 'sand' then
        vr(c[3], c[1], px, GYP, TS+.3, 10)
        col(sh(c[1], -.2), .6); g.setLineWidth(.7); for i = 0, 2 do local yy = GYP+14+i*7; g.line(px, yy+math.sin(x*1.3+i)*1.5, px+8, yy+math.sin(x*1.3+i+1)*1.5, px+16, yy+math.sin(x*1.3+i+2)*1.5) end
      end
    end
  end end
end

---------------------------------------------------------------- preparar el nivel
local function release(c) if c then c:release() end end
function M.init(scale, msaa) M.msaa, M.s, M.ls = msaa, scale, math.min(scale, 4) end
local font
function M.build()
  T = TH[L.theme] or TH.barrio
  M.theme = T
  local scale, ls = M.s, M.ls
  release(M.far); release(M.mid)
  for _, ch in pairs(M.chunks or {}) do release(ch.c) end
  collectgarbage()
  M.far = canvas(960, 320, ls); M.mid = canvas(800, 320, ls)
  local fk, mk = T.farK, T.midK
  into(M.far, ls, function() if fk == 'city' then farLayer() else layers[fk](960, 320, 210, T.vault or T.far, R(5), false) end end)
  into(M.mid, ls, function()
    if mk == 'roofs' then midLayer()
    elseif mk == 'pillars' or mk == 'pipes' then layers.vault(800, 320, 210, T.vault, R(9), true)
    elseif mk == 'ruins' then layers.ruins(800, 320, 210, T.mid, R(9), true)
    elseif mk == 'rocks' then layers.sea(800, 320, 210, T.mid, R(9), true)
    elseif mk == 'derricks' then layers.dunes(800, 320, 210, T.mid, R(9), true)
    elseif mk == 'medina' then layers.medina(800, 320, 210, T.mid, R(9), true) end
  end)
  local list = {}
  for i, d in ipairs(L.deco) do list[i] = {d, i} end
  table.sort(list, function(a, b) local x, y = order[a[1].t], order[b[1].t]; if x ~= y then return x < y end return a[2] < b[2] end)
  local CW = 320
  M.cw, M.chunks = CW, {}
  font = font or g.newFont('font/baloo2-bold.ttf', 64)
  for i = 0, math.ceil(L.LW/CW)-1 do
    local c = canvas(CW, L.LH, scale)
    M.windows, M.chimneys, M.lines, M.fx = {}, {}, {}, {}
    into(c, scale, function()
      g.translate(-i*CW, 0)
      local function pass(lo, hi)
        for _, e in ipairs(list) do local d = e[1]
          local wide = d.t == 'prop' and 14 or 4
          if order[d.t] >= lo and order[d.t] <= hi and (d.x+(d.w or 1)+wide)*TS > i*CW and (d.x-wide)*TS < (i+1)*CW then P[d.t](d, R(e[2]*31)) end
        end
      end
      pass(0, 6); ground(math.floor(i*CW/TS)-1, math.ceil((i+1)*CW/TS)); pass(7, 9)
      for _, d in ipairs(L.deco) do
        if d.goal then col('#5a3040'); g.setFont(font); g.printf('CASA', (d.x+d.door)*TS-3, GYP-55.3, 38/.15, 'center', 0, .15) end
        if d.t == 'scaf' then col('#2a2030'); g.setFont(font); g.printf('OBRAS', d.x*TS-46, GYP-31.5, 45/.16, 'center', 0, .16) end
      end
    end)
    M.chunks[i] = {c=c, windows=M.windows, chimneys=M.chimneys, fx=M.fx}
  end
  M.lines = {}
  for _, d in ipairs(L.deco) do if d.t == 'line' then M.lines[#M.lines+1] = d end end
  M.stars = {}
  local q = R(3)
  for i = 1, 130 do M.stars[i] = {q()*420, q()*130, q()*.6+.25, q()*6} end
end

---------------------------------------------------------------- dibujo por fotograma
function M.sky(W, H, X, t)
  grad(T.sky[1], T.sky[2], 0, 0, 0, H*.95); g.rectangle('fill', 0, 0, W, H); grad()
  if T.under then return end
  D.glow(T.hglow, W*.35, H*1.02, 190, .16, 70)
  if T.stars then for _, s in ipairs(M.stars) do col(hex('#eef2ff', .35+.45*math.abs(math.sin(t*.8+s[4])))); g.circle('fill', s[1], s[2], s[3], 8) end end
  if T.moon then
    local mx, my = W*.79-X*.012, 34
    D.glow('#8f9cf0', mx, my, 105, .32); D.glow('#ffe9b8', mx, my, 34, .3)
    grad('#fbeecb', '#e2c88e', mx-8, my-14, mx+8, my+14); g.circle('fill', mx, my, 15, 64); grad()
    for _, c in ipairs{{-5,-4,3.4},{4,5,2.6},{6,-5,1.8},{-3,7,1.9},{-9,3,1.5}} do col(hex('#b89a66', .5)); g.circle('fill', mx+c[1], my+c[2], c[3], 24) end
  else -- sol bajo en el horizonte
    local mx, my = W*.72-X*.01, H*.78
    D.glow(T.hglow, mx, my, 120, .35); D.glow('#fff0c0', mx, my, 30, .5)
    grad('#fff4d0', T.hglow, 0, my-16, 0, my+16); g.circle('fill', mx, my, 16, 64); grad()
  end
  for i = 0, 3 do -- nubes
    local cx = (i*150+t*(2+i*.6)-X*.04)%(W+200)-100; local cy = 26+i*17
    for k = -2, 2 do D.glow(T.clouds, cx+k*17, cy+math.abs(k)*2, 30-math.abs(k)*4, .13, 9) end
  end
end
function M.back(W, X, Y, t)
  for _, l in ipairs{{M.far, .16, 960, .30}, {M.mid, .42, 800, .6}} do
    local ox = -(X*l[2])%l[3]-l[3]
    local oy = -62+(172-Y)*l[4]
    g.setColor(1, 1, 1); g.setBlendMode('alpha', 'premultiplied')
    while ox < W do if ox+l[3] > 0 then g.draw(l[1], ox, oy, 0, 1/M.ls) end ox = ox+l[3] end
    g.setBlendMode('alpha')
  end
end
function M.level(W, X, Y)
  g.setColor(1, 1, 1); g.setBlendMode('alpha', 'premultiplied')
  for i = math.max(0, math.floor(X/M.cw)), math.min(#M.chunks, math.floor((X+W)/M.cw)) do g.draw(M.chunks[i].c, i*M.cw, 0, 0, 1/M.s) end
  g.setBlendMode('alpha')
end
function M.lights(W, X, t)
  for i = math.max(0, math.floor(X/M.cw)), math.min(#M.chunks, math.floor((X+W)/M.cw)) do
    for k, w in ipairs(M.chunks[i].windows) do D.glow('#ffac4a', w.x, w.y, 30, .30+.03*math.sin(t*2+k*3)) end
    for _, f in ipairs(M.chunks[i].fx) do
      if f.k == 'flame' then
        local fl = 1+.15*math.sin(t*23+f.x)+.1*math.sin(t*37+f.y)
        D.glow('#ff8a30', f.x, f.y, 46*f.s*fl, .45); D.glow('#ffd070', f.x, f.y-2, 12*f.s, .6)
        local s = f.s*fl
        grad('#fff4b0', '#ff6a20', 0, f.y-12*s, 0, f.y+2); g.polygon('fill', f.x-3.4*s, f.y+1, f.x+3.4*s, f.y+1, f.x+math.sin(t*11+f.x)*1.4*s, f.y-12*s); grad()
      elseif f.k == 'beam' then
        local a = t*.9
        local c, sn = math.cos(a), math.sin(a)
        local len = 420*math.abs(c)+30
        g.setBlendMode('add'); col(hex('#fff2b0', .16*(.4+.6*math.abs(c))))
        g.polygon('fill', f.x, f.y-3, f.x+len*(c > 0 and 1 or -1), f.y-3-34, f.x+len*(c > 0 and 1 or -1), f.y-3+34, f.x, f.y+3)
        g.setBlendMode('alpha'); D.glow('#fff0b0', f.x, f.y, 60, .5+.3*math.abs(c)); D.glow('#ffffff', f.x, f.y, 14, .7)
      elseif f.k == 'steam' then
        for j = 0, 4 do local a = (t*.5+j/5)%1; col(hex('#e0f0f0', .3*(1-a))); g.circle('fill', f.x+14+a*18, f.y-a*30, 3+a*9, 20) end
      elseif f.k == 'blink' then
        if math.sin(t*3+f.x) > .3 then D.glow('#ff4040', f.x, f.y, 26, .7) end
      end
    end
    if T.smoke then for k, c in ipairs(M.chunks[i].chimneys) do for j = 0, 4 do
      local a = (t*.16+j/5+k*.37)%1
      col(hex('#b9bce8', .16*(1-a)*math.min(1, a*5))); g.circle('fill', c.x+a*16+math.sin(t+j)*2, c.y-a*42, 2.5+a*8, 20)
    end end end
  end
end
local clothes = {'#ef5b5b', '#58a8f0', '#ffdc62', '#f5f2ea', '#6fd08c', '#d58cf0'}
function M.ropes(X, W, t, pl)
  for n, d in ipairs(M.lines) do
    local x1, x2, y = d.x*TS-TS, (d.x+d.w)*TS+TS, d.y*TS
    if x2 > X and x1 < X+W then
      local on = pl.ground and pl.x+pl.w > x1 and pl.x < x2 and math.abs(pl.y+pl.h-y) < 1
      local px, sag = pl.x+pl.w/2, on and 2.2 or 0
      local function Y(x) if not on then return y end return y+sag*(x < px and (x-x1)/math.max(1, px-x1) or (x2-x)/math.max(1, x2-px)) end
      local q, x = R(n*7), x1+18
      while x < x2-18 do
        local c, k, yy = clothes[q(1, 6)], q(), Y(x+5)
        local sw = math.sin(t*1.7+x*.06)*1.3
        grad(c, sh(c, -.4), x, yy, x+3, yy+16)
        if k < .45 then g.polygon('fill', x-2.5, yy+1, x+12.5, yy+1, x+14, yy+5.5, x+10.6, yy+6.4, x+10+sw, yy+14, x+sw, yy+14, x-.6, yy+6.4, x-4, yy+5.5)
        elseif k < .72 then D.blob({x,yy, x+4,yy, x+4+sw*.5,yy+8, x+7+sw,yy+11, x+5.6+sw,yy+13.4, x+sw,yy+12}, 4)
        else D.blob({x-1,yy+.4, x+11,yy+.4, x+11+sw*.7,yy+9, x+11+sw,yy+17, x+5+sw,yy+16, x-1+sw,yy+17, x-1+sw*.7,yy+9}, 4) end
        grad()
        r('#f0cf92', x, yy-1.6, 1.2, 3.6, .4); r('#f0cf92', x+8, yy-1.6, 1.2, 3.6, .4)
        x = x+17+q(0, 9)
      end
      col('#f7efdc'); g.setLineWidth(1)
      if on then g.line(x1, y, px, y+sag, x2, y) else g.line(x1, y, x2, y) end
    end
  end
end
return M
