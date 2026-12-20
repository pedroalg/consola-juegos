-- Dibujo del campo, porterías, jugadores (muñecos vectoriales con contorno) y balón
local M = require 'match'
local R = {}
local g = love.graphics
local W, H = 1280, 720
local S, KY, PK = 19, .8, .24
local HW, HL, GW, GH = M.HW, M.HL, M.GW, M.GH
local camX, camY = 0, 0
local sin, cos, abs, min, max, floor = math.sin, math.cos, math.abs, math.min, math.max, math.floor
local OL = {.06, .06, .08}
local fontNum
R.S = S

local function P(x, y, z)
  local sy0 = H/2 + (y - camY)*S*KY
  local k = 1 + (sy0 - H/2)/H*PK
  return W/2 + (x - camX)*S*k, sy0 - (z or 0)*S*k*.92, k
end
R.P = P

function R.setCam(x, y)
  local hv = (H/2)/(S*KY)
  camX = math.max(-6, math.min(6, x))
  camY = math.max(-HL - 9 + hv, math.min(HL + 9 - hv, y))
end
function R.init(font) fontNum = font end

---------------------------------------------------------------- campo
local GRASS1, GRASS2 = {.30, .62, .25}, {.27, .56, .22}
local OUT1, OUT2 = {.25, .53, .21}, {.23, .49, .19}
local LINE = {.96, .97, .93}

local function quad(x0, y0, x1, y1)
  local ax, ay = P(x0, y0); local bx, by = P(x1, y0); local cx, cy = P(x1, y1); local dx, dy = P(x0, y1)
  g.polygon('fill', ax, ay, bx, by, cx, cy, dx, dy)
end

local function wline(pts)
  local out = {}
  for i = 1, #pts, 2 do
    local x, y = P(pts[i], pts[i+1])
    out[#out+1] = x; out[#out+1] = y
  end
  g.line(out)
end

local function warc(cx, cy, r, a0, a1, n)
  local pts = {}
  n = n or 32
  for i = 0, n do
    local a = a0 + (a1 - a0)*i/n
    pts[#pts+1] = cx + cos(a)*r; pts[#pts+1] = cy + sin(a)*r
  end
  wline(pts)
end

local function drawPitch()
  local hv = (H/2)/(S*KY) + 16
  local top, bot = camY - hv, camY + hv
  local band = 2*HL/18
  local i0, i1 = floor((top + HL)/band) - 1, floor((bot + HL)/band) + 1
  for i = i0, i1 do
    local y0 = -HL + i*band
    local inside = i >= 0 and i < 18
    g.setColor(i % 2 == 0 and (inside and GRASS1 or OUT1) or (inside and GRASS2 or OUT2))
    quad(-120, y0, 120, y0 + band)
  end
  -- franja exterior algo más oscura a los lados
  g.setColor(0, .05, 0, .12)
  quad(-120, top, -HW - 2.5, bot); quad(HW + 2.5, top, 120, bot)
  -- líneas
  g.setColor(LINE)
  g.setLineWidth(2.6); g.setLineJoin('miter')
  wline{-HW, -HL, HW, -HL, HW, HL, -HW, HL, -HW, -HL}
  wline{-HW, 0, HW, 0}
  warc(0, 0, 9.15, 0, math.pi*2, 64)
  for _, s in ipairs{-1, 1} do
    local gy = s*HL
    wline{-M.BOXW, gy, -M.BOXW, gy - s*M.BOXD, M.BOXW, gy - s*M.BOXD, M.BOXW, gy}
    wline{-9.16, gy, -9.16, gy - s*5.5, 9.16, gy - s*5.5, 9.16, gy}
    local py = gy - s*11
    local a = math.acos(5.5/9.15)
    if s > 0 then warc(0, py, 9.15, -math.pi/2 - a, -math.pi/2 + a, 20)
    else warc(0, py, 9.15, math.pi/2 - a, math.pi/2 + a, 20) end
    for _, sx in ipairs{-1, 1} do
      if s > 0 then warc(sx*HW, gy, 1, sx > 0 and math.pi or 1.5*math.pi, sx > 0 and 1.5*math.pi or 2*math.pi, 8)
      else warc(sx*HW, gy, 1, sx > 0 and math.pi/2 or 0, sx > 0 and math.pi or math.pi/2, 8) end
    end
    local x, y, k = P(0, py); g.circle('fill', x, y, 2.6*k)
  end
  local x, y, k = P(0, 0); g.circle('fill', x, y, 3*k)
  -- banderines
  for _, sx in ipairs{-1, 1} do for _, sy in ipairs{-1, 1} do
    local x0, y0 = P(sx*HW, sy*HL, 0); local x1, y1 = P(sx*HW, sy*HL, 1.5)
    g.setColor(OL); g.setLineWidth(2.2); g.line(x0, y0, x1, y1)
    g.setColor(1, .85, .1); local k2 = select(3, P(sx*HW, sy*HL))
    g.polygon('fill', x1, y1, x1 + 9*k2, y1 + 3*k2, x1, y1 + 6*k2)
  end end
end

---------------------------------------------------------------- vallas publicitarias
local ADS = {{'GOLAZO', {.85, .15, .2}}, {'LIGA CENITAL', {.1, .3, .7}}, {'CONSOLA', {.95, .7, .1}}, {'FÚTBOL HD', {.15, .55, .3}}}
local function drawBoards(fonts)
  for _, s in ipairs{-1, 1} do
    local y = s*(HL + 5)
    for i = -5, 4 do
      local x0, x1 = i*9 + .2, i*9 + 8.8
      local ad = ADS[(i + 10 + (s > 0 and 2 or 0)) % #ADS + 1]
      local ax, ay = P(x0, y, 0); local bx, by = P(x1, y, 0); local cx, cy = P(x1, y, 1); local dx, dy = P(x0, y, 1)
      g.setColor(ad[2]); g.polygon('fill', ax, ay, bx, by, cx, cy, dx, dy)
      g.setColor(OL); g.setLineWidth(1.5); g.polygon('line', ax, ay, bx, by, cx, cy, dx, dy)
      local f = fonts[20]
      local tw = f:getWidth(ad[1])
      local sc = min((bx - ax)*.8/tw, (ay - dy)*.75/f:getHeight())
      g.setColor(1, 1, 1); g.setFont(f)
      g.print(ad[1], (ax + bx)/2, (ay + dy)/2, 0, sc, sc, tw/2, f:getHeight()/2)
    end
  end
end

---------------------------------------------------------------- porterías
local function drawGoal(s)
  local gy = s*HL
  local D = 2.0
  local yb, ym = gy + s*D, gy + s*D*.45
  local function pt(x, y, z) return P(x, y, z) end
  -- sombra de la portería
  g.setColor(0, 0, 0, .18)
  local a1, b1 = pt(-GW, gy, 0); local a2, b2 = pt(GW, gy, 0)
  local a3, b3 = pt(GW + GH*.5, gy + GH*.25, 0); local a4, b4 = pt(-GW + GH*.5, gy + GH*.25, 0)
  g.setLineWidth(5); g.line(a1, b1, a4, b4, a3, b3, a2, b2)
  local function net()
    -- techo, fondo y laterales
    local polys = {
      {{-GW, gy, GH}, {GW, gy, GH}, {GW, ym, GH*.92}, {-GW, ym, GH*.92}},
      {{-GW, ym, GH*.92}, {GW, ym, GH*.92}, {GW, yb, 0}, {-GW, yb, 0}},
      {{-GW, gy, 0}, {-GW, gy, GH}, {-GW, ym, GH*.92}, {-GW, yb, 0}},
      {{GW, gy, 0}, {GW, gy, GH}, {GW, ym, GH*.92}, {GW, yb, 0}},
    }
    for _, pl in ipairs(polys) do
      local v = {}
      for _, q in ipairs(pl) do local x, y = pt(q[1], q[2], q[3]); v[#v+1] = x; v[#v+1] = y end
      g.setColor(1, 1, 1, .16); g.polygon('fill', v)
    end
    g.setColor(1, 1, 1, .55); g.setLineWidth(1)
    for i = 0, 24 do
      local x = -GW + i*(2*GW)/24
      local p1x, p1y = pt(x, gy, GH); local p2x, p2y = pt(x, ym, GH*.92); local p3x, p3y = pt(x, yb, 0)
      g.line(p1x, p1y, p2x, p2y, p3x, p3y)
    end
    for i = 0, 6 do
      local f = i/6
      local z = GH*.92*(1 - f)
      local y = ym + (yb - ym)*f
      local p1x, p1y = pt(-GW, y, z); local p2x, p2y = pt(GW, y, z)
      g.line(p1x, p1y, p2x, p2y)
      local q1x, q1y = pt(-GW, gy, GH*f); local q2x, q2y = pt(-GW, ym, GH*.92*f); local q3x, q3y = pt(-GW, gy + (yb - gy)*(1 - f*.55), 0)
      g.line(q1x, q1y, q2x, q2y)
      local r1x, r1y = pt(GW, gy, GH*f); local r2x, r2y = pt(GW, ym, GH*.92*f)
      g.line(r1x, r1y, r2x, r2y)
    end
    for i = 1, 4 do
      local f = i/5
      local y = gy + (ym - gy)*f
      local p1x, p1y = pt(-GW, y, GH - (GH*.08)*f); local p2x, p2y = pt(GW, y, GH - (GH*.08)*f)
      g.line(p1x, p1y, p2x, p2y)
    end
  end
  local function frame()
    local l0x, l0y = pt(-GW, gy, 0); local l1x, l1y = pt(-GW, gy, GH)
    local r0x, r0y = pt(GW, gy, 0); local r1x, r1y, k = pt(GW, gy, GH)
    g.setColor(OL); g.setLineWidth(7*k); g.setLineJoin('miter')
    g.line(l0x, l0y, l1x, l1y, r1x, r1y, r0x, r0y)
    g.setColor(1, 1, 1); g.setLineWidth(4.2*k)
    g.line(l0x, l0y, l1x, l1y, r1x, r1y, r0x, r0y)
  end
  if s < 0 then net(); frame() else frame(); net() end
end

---------------------------------------------------------------- muñecos
local function rr(x, y, w, h, r, c)
  g.setColor(c); g.rectangle('fill', x, y, w, h, r, r)
  g.setColor(OL); g.rectangle('line', x, y, w, h, r, r)
end
local function ci(x, y, r, c)
  g.setColor(c); g.circle('fill', x, y, r, 24)
  g.setColor(OL); g.circle('line', x, y, r, 24)
end
local function lum(c) return c[1]*.3 + c[2]*.59 + c[3]*.11 end
local function shade(c, f) return {c[1]*f, c[2]*f, c[3]*f} end

local function torso(kit, x0, y0, w, h, narrow, back, num)
  g.setColor(kit.shirt); g.rectangle('fill', x0, y0, w, h, 4, 4)
  local c2 = kit.second
  local ix0, iy0, iw, ih = x0 + .8, y0 + .8, w - 1.6, h - 1.6
  g.setColor(c2)
  if kit.pattern == 'stripes' then
    local n = narrow and 3 or 5
    local sw = iw/n
    for i = 1, n - 1, 2 do g.rectangle('fill', ix0 + i*sw, iy0 + .6, sw, ih - 1.2) end
  elseif kit.pattern == 'hoops' then
    local n = 5; local sh = ih/n
    for i = 1, n - 1, 2 do g.rectangle('fill', ix0 + .6, iy0 + i*sh, iw - 1.2, sh) end
  elseif kit.pattern == 'band' then
    g.rectangle('fill', ix0, iy0 + ih*.36, iw, ih*.26)
  elseif kit.pattern == 'sash' and not narrow then
    local t = iw*.3
    if back then
      g.polygon('fill', ix0 + iw, iy0 + 1, ix0 + iw - t, iy0 + 1, ix0, iy0 + ih - t, ix0, iy0 + ih - 1, ix0 + t, iy0 + ih - 1, ix0 + iw, iy0 + t)
    else
      g.polygon('fill', ix0, iy0 + 1, ix0 + t, iy0 + 1, ix0 + iw, iy0 + ih - t, ix0 + iw, iy0 + ih - 1, ix0 + iw - t, iy0 + ih - 1, ix0, iy0 + t)
    end
  elseif kit.pattern == 'sash' then
    g.rectangle('fill', ix0, iy0 + ih*.35, iw, ih*.3)
  elseif kit.pattern == 'halves' then
    g.rectangle('fill', ix0 + iw/2, iy0, iw/2, ih)
  end
  if not back and not narrow then
    g.setColor(c2); g.polygon('fill', -2.6, y0 + .3, 2.6, y0 + .3, 0, y0 + 3.4)
  end
  if back and num and fontNum then
    local tc = lum(kit.shirt) > .55 and {.1, .1, .14} or {1, 1, 1}
    if kit.pattern == 'stripes' then tc = lum(kit.second) > .6 and {.1, .1, .14} or {1, 1, 1}; if lum(kit.shirt) > .6 then tc = {.1, .1, .14} end end
    local s = tostring(num)
    local sc = 8.5/fontNum:getHeight()
    g.setFont(fontNum)
    g.setColor(OL); g.print(s, .35, y0 + h*.5 + .35, 0, sc, sc, fontNum:getWidth(s)/2, fontNum:getHeight()/2)
    g.setColor(tc); g.print(s, 0, y0 + h*.5, 0, sc, sc, fontNum:getWidth(s)/2, fontNum:getHeight()/2)
  end
  g.setColor(OL); g.rectangle('line', x0, y0, w, h, 4, 4)
end

-- dibuja un muñeco con los pies en (0,0) en unidades locales (≈ 46 de alto)
function R.figure(kit, skin, hair, dx, dy, anim, moving, num, opts)
  opts = opts or {}
  local sw = moving and sin(anim) or 0
  local view
  if abs(dx) > abs(dy)*1.15 then view = 'side' elseif dy > 0 then view = 'front' else view = 'back' end
  if opts.view then view = opts.view end
  local boot = {.1, .1, .12}
  local glove = kit.gloves and {.95, .95, .95} or skin
  g.setLineWidth(1.5)
  g.setLineJoin('bevel')
  if view == 'side' then
    g.push()
    if dx < 0 then g.scale(-1, 1) end
    local function leg(a, far)
      g.push(); g.translate(0, -14); g.rotate(a)
      local sock = far and shade(kit.socks, .82) or kit.socks
      rr(-2.4, 0, 4.8, 13, 2, sock)
      rr(-2.4, 0, 4.8, 5.5, 2, far and shade(skin, .85) or skin)
      g.setColor(boot); g.ellipse('fill', 1.4, 13, 3.4, 1.9)
      g.pop()
    end
    local function arm(a, far)
      g.push(); g.translate(0, -31); g.rotate(a)
      rr(-2.1, 0, 4.2, 11, 2, far and shade(skin, .85) or skin)
      rr(-2.3, -.5, 4.6, 4.8, 2, far and shade(kit.shirt, .82) or kit.shirt)
      if kit.gloves then ci(0, 11, 2.4, glove) end
      g.pop()
    end
    local la = sw*.6
    arm(la*.9, true)
    leg(-la, true)
    leg(la, false)
    rr(-5.6, -21.5, 11.2, 8, 2.5, kit.shorts)
    torso(kit, -5.8, -34, 11.6, 15, true, false)
    arm(-la*.9, false)
    -- cabeza de perfil
    ci(.6, -41, 6.6, skin)
    g.setColor(hair); g.arc('fill', .6, -41, 6.6, math.pi*.55, math.pi*1.95, 20)
    g.setColor(OL); g.circle('line', .6, -41, 6.6, 24)
    g.circle('fill', 4.3, -40.5, .95)
    g.pop()
  else
    local front = view == 'front'
    local l1, l2 = math.max(0, sw)*2.6, math.max(0, -sw)*2.6
    local function leg(x, lift)
      rr(x - 2.4, -15, 4.8, 14 - lift, 2, kit.socks)
      rr(x - 2.4, -15, 4.8, 6, 2, skin)
      g.setColor(boot); g.ellipse('fill', x, -1 - lift, 3, 1.9)
    end
    leg(-3.4, l1); leg(3.4, l2)
    rr(-7.6, -21.5, 15.2, 8, 2.5, kit.shorts)
    local function arm(x, off)
      rr(x - 2.2, -32 + off, 4.4, 11, 2, skin)
      rr(x - 2.4, -32.6 + off, 4.8, 4.8, 2, kit.shirt)
      if kit.gloves then ci(x, -21 + off, 2.5, glove) end
    end
    local hold = opts.hold
    if hold then
      torso(kit, -8.6, -34, 17.2, 15, false, not front, num)
      rr(-10.5, -31, 4.4, 9, 2, skin); rr(6.1, -31, 4.4, 9, 2, skin)
      if kit.gloves then ci(-8.3, -22, 2.5, glove); ci(8.3, -22, 2.5, glove) end
    else
      arm(-10.2, sw*1.6); arm(10.2, -sw*1.6)
      torso(kit, -8.6, -34, 17.2, 15, false, not front, num)
    end
    ci(0, -41, 6.8, skin)
    g.setColor(hair)
    if front then
      g.arc('fill', 0, -41, 6.8, math.pi*1.02, math.pi*1.98, 20)
      g.ellipse('fill', 0, -45.2, 5.6, 2.8)
      g.setColor(OL); g.circle('line', 0, -41, 6.8, 24)
      g.circle('fill', -2.3, -40, .95); g.circle('fill', 2.3, -40, .95)
    else
      g.circle('fill', 0, -41.4, 6.5, 24)
      g.setColor(OL); g.circle('line', 0, -41, 6.8, 24)
    end
  end
end

local function drawPlayer(p, ctrlInfo, m)
  local sx, sy, k = P(p.x, p.y, 0)
  if sx < -80 or sx > W + 80 or sy < -260 or sy > H + 260 then return end
  local u = k*S/16
  local tm = p.team
  local kit = p.gk and tm.gkit or tm.kit
  local moving = (p.vx*p.vx + p.vy*p.vy) > .4
  g.push(); g.translate(sx, sy); g.scale(u, u)
  local lying = p.downT > 0 or p.diveT > 0 or p.slideT > 0
  if lying then
    local side = p.diveT > 0 and (p.dvx >= 0 and 1 or -1) or (p.dx >= 0 and 1 or -1)
    local ang = p.slideT > 0 and side*1.15 or side*1.4
    g.translate(0, -5); g.rotate(ang); g.translate(0, 5)
    R.figure(kit, p.skin, p.hair, side, 0, 0, false, p.num, {view='side'})
  else
    local hold = m.ball.owner == p and m.ball.hold
    R.figure(kit, p.skin, p.hair, p.dx, p.dy, p.anim, moving, p.num, {hold=hold and p.gk, view=hold and p.gk and 'front' or nil})
  end
  g.pop()
end

local function drawBall(b)
  local x, y, k = P(b.x, b.y, b.z)
  local r = 5*k
  g.setColor(1, 1, 1); g.circle('fill', x, y, r, 20)
  g.setColor(.12, .12, .14)
  local a = b.rot
  g.circle('fill', x + cos(a)*r*.42, y + sin(a*.7)*r*.3, r*.32, 8)
  g.circle('fill', x - cos(a)*r*.5, y - sin(a*.7)*r*.35, r*.22, 8)
  g.setColor(OL); g.setLineWidth(1.6); g.circle('line', x, y, r, 20)
end

local function drawShadows(m)
  g.setColor(0, 0, 0, .26)
  for _, p in ipairs(m.all) do
    local sx, sy, k = P(p.x, p.y, 0)
    if sx > -80 and sx < W + 80 and sy > -60 and sy < H + 260 then
      local u = k*S/16
      local lying = p.downT > 0 or p.diveT > 0 or p.slideT > 0
      g.push(); g.translate(sx + (lying and 4 or 10)*u, sy + 2.5*u); g.rotate(.26)
      g.ellipse('fill', 0, 0, (lying and 16 or 14)*u, 4.2*u, 20)
      g.pop()
    end
  end
  local b = m.ball
  local x, y, k = P(b.x + b.z*.45, b.y + b.z*.22, 0)
  g.setColor(0, 0, 0, .32/(1 + b.z*.25))
  g.ellipse('fill', x + 1.5*k, y + 1*k, 4.8*k, 2.6*k, 16)
end

local PCOL = {{.2, .85, 1}, {1, .82, .2}}
R.PCOL = PCOL

function R.drawWorld(m, fonts)
  R.setCam(m.cam.x, m.cam.y)
  drawPitch()
  drawBoards(fonts)
  drawGoal(-1)
  drawShadows(m)
  local list = {}
  for _, p in ipairs(m.all) do list[#list+1] = {p.y, p} end
  local b = m.ball
  local by = b.y + .05
  if b.owner then by = b.owner.y + (b.owner.dy > 0 and .2 or -.2) end
  if b.hold and b.owner and b.owner.gk then by = b.owner.y + .3 end
  if b.z > 1.9 and m.rs and m.rs.kind == 'throw' then by = b.y + .3 end
  list[#list+1] = {by, 'ball'}
  table.sort(list, function(a, c) return a[1] < c[1] end)
  for _, e in ipairs(list) do
    if e[2] == 'ball' then drawBall(b) else drawPlayer(e[2], nil, m) end
  end
  drawGoal(1)
  -- marcadores de jugador controlado y barra de potencia
  for _, tm in ipairs(m.teams) do
    local p = tm.human and tm.ctrlP
    if p and not m.demo then
      local x, y, k = P(p.x, p.y, 0)
      local u = k*S/16
      local c = PCOL[tm.human]
      local ty = y - 54*u
      g.setColor(OL); g.polygon('fill', x - 8*u, ty - 9*u, x + 8*u, ty - 9*u, x, ty + 2*u)
      g.setColor(c); g.polygon('fill', x - 5.6*u, ty - 7.6*u, x + 5.6*u, ty - 7.6*u, x, ty - .5*u)
      local f = fonts[20]
      g.setFont(f)
      local s = tostring(tm.human)
      local sc = 22*u/f:getHeight()
      g.setColor(OL); g.print(s, x + 1.5, ty - 20*u + 1.5, 0, sc, sc, f:getWidth(s)/2, f:getHeight()/2)
      g.setColor(c); g.print(s, x, ty - 20*u, 0, sc, sc, f:getWidth(s)/2, f:getHeight()/2)
      if p.charge then
        local f2 = min(1, p.charge/.45)
        g.setColor(OL); g.rectangle('fill', x - 16*u, y + 6*u, 32*u, 6*u, 2*u)
        g.setColor(1, .3 + .6*(1 - f2), .15); g.rectangle('fill', x - 15*u, y + 7*u, 30*u*f2, 4*u, 1.5*u)
      end
    end
  end
end

---------------------------------------------------------------- radar
function R.radar(m, x, y, w)
  local h = w*(2*HL)/(2*HW)
  local sc = w/(2*HW)
  g.setColor(.05, .2, .06, .55); g.rectangle('fill', x - 3, y - 3, w + 6, h + 6, 5)
  g.setColor(1, 1, 1, .5); g.setLineWidth(1)
  g.rectangle('line', x, y, w, h)
  g.line(x, y + h/2, x + w, y + h/2)
  g.rectangle('line', x + w/2 - M.BOXW*sc, y, M.BOXW*2*sc, M.BOXD*sc)
  g.rectangle('line', x + w/2 - M.BOXW*sc, y + h - M.BOXD*sc, M.BOXW*2*sc, M.BOXD*sc)
  for _, tm in ipairs(m.teams) do
    for _, p in ipairs(tm.players) do
      local c = p.gk and tm.gkit.shirt or tm.kit.shirt
      local px, py = x + (p.x + HW)*sc, y + (p.y + HL)*sc
      g.setColor(OL); g.circle('fill', px, py, 3.2)
      g.setColor(c); g.circle('fill', px, py, 2.3)
    end
  end
  local b = m.ball
  g.setColor(1, 1, 1); g.circle('fill', x + (b.x + HW)*sc, y + (b.y + HL)*sc, 2.6)
end

return R
