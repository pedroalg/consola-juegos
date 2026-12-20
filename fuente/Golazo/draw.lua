-- Golazo · dibujo del estadio, campo, porterías, jugadores y balón (vectorial, estilo actual)
local M = require 'match'
local R = {}
local g = love.graphics
local W, H = 1280, 720
local S, KY = 17, .8           -- píxeles por metro y aplanado de la vista inclinada
local A = 1.3                   -- los jugadores se dibujan algo más grandes que la realidad
local HL, HW, GOAL, GH = M.HL, M.HW, M.GOAL, M.GH
local sin, cos, abs, min, max, floor, sqrt = math.sin, math.cos, math.abs, math.min, math.max, math.floor, math.sqrt
local OL = {.07, .08, .1}
R.S, R.KY = S, KY
R.P1, R.P2 = {.25, .9, 1}, {1, .36, .66}

local camX, camY = 0, 0
local function P(x, y, z) return W/2 + (x - camX)*S, H/2 + (y - camY)*S*KY - (z or 0)*S end
R.P = P

function R.cam(m, dt, snap)
  local b = m.ball
  local tx = b.x + b.vx*.32
  local ty = b.y*.85 + b.vy*.15
  local hx, hy = W/2/S, H/2/(S*KY)
  tx = math.max(-HL - 7 + hx, math.min(HL + 7 - hx, tx))
  ty = math.max(-HW - 6 + hy, math.min(HW + 3 - hy, ty))
  if snap then m.camX, m.camY = tx, ty end
  m.camX = m.camX or tx; m.camY = m.camY or ty
  local k = min(1, dt*3.2)
  m.camX = m.camX + (tx - m.camX)*k
  m.camY = m.camY + (ty - m.camY)*k
end

---------------------------------------------------------------- recursos
local pixel, crowd, vignette, grain
local function rgb(h) return {tonumber(h:sub(1, 2), 16)/255, tonumber(h:sub(3, 4), 16)/255, tonumber(h:sub(5, 6), 16)/255} end

function R.load()
  local id = love.image.newImageData(1, 1)
  id:setPixel(0, 0, 1, 1, 1, 1)
  pixel = g.newImage(id)
  -- público: miles de puntos de colores en un solo lote
  crowd = g.newSpriteBatch(pixel, 12000, 'static')
  local rng = love.math.newRandomGenerator(7)
  local pal = {rgb('e63946'), rgb('f1faee'), rgb('a8dadc'), rgb('457b9d'), rgb('ffb703'), rgb('fb8500'), rgb('2a9d8f'),
    rgb('e9c46a'), rgb('264653'), rgb('9b5de5'), rgb('f15bb5'), rgb('00bbf9'), rgb('dddddd'), rgb('333344')}
  local function block(x0, x1, y0, rows, dirY)
    for r = 0, rows - 1 do
      local y = y0 + dirY*r*1.05
      local x = x0 + (r % 2)*.4
      while x < x1 do
        local c = pal[rng:random(#pal)]
        local sh = .55 + .45*(1 - r/rows)
        crowd:setColor(c[1]*sh, c[2]*sh, c[3]*sh, 1)
        crowd:add(x, y, 0, .5 + rng:random()*.2, .62)
        x = x + .72 + rng:random()*.25
      end
    end
  end
  block(-HL - 22, HL + 22, -HW - 9.2, 16, -1)
  block(-HL - 22, HL + 22, HW + 8.5, 6, 1)
  crowd:setColor(1, 1, 1, 1)
  -- viñeta de luz de estadio
  local verts = {{W/2, H/2, 0, 0, 1, 1, 1, 0}}
  for i = 0, 48 do
    local a = i/48*math.pi*2
    verts[#verts+1] = {W/2 + cos(a)*W*.78, H/2 + sin(a)*H*.95, 0, 0, 0, 0, 0, .42}
  end
  vignette = g.newMesh(verts, 'fan')
end

---------------------------------------------------------------- estadio y campo
local GR1, GR2 = {.24, .58, .27}, {.21, .53, .24}
local LINE = {1, 1, 1, .88}
local ADS = {{'GOLAZO', rgb('ff3d5a')}, {'CONSOLA', rgb('22d3ee')}, {'FÚTBOL ARCADE', rgb('facc15')}, {'LIGA 26/27', rgb('a3e635')}, {'HD', rgb('c084fc')}}

local function ring(cx, cy, r, a0, a1, n)
  local pts = {}
  for i = 0, n do local a = a0 + (a1 - a0)*i/n; pts[#pts+1] = cx + cos(a)*r; pts[#pts+1] = cy + sin(a)*r end
  g.line(pts)
end

local function drawPitch(m, fonts)
  g.push()
  g.translate(W/2 - camX*S, H/2 - camY*S*KY)
  g.scale(S, S*KY)
  -- gradas
  g.setColor(.09, .1, .14)
  g.rectangle('fill', -HL - 40, -HW - 45, 2*HL + 80, 2*HW + 90)
  g.setColor(.13, .14, .19)
  for r = 0, 15 do g.rectangle('fill', -HL - 30, -HW - 9.4 - r*1.05, 2*HL + 60, .5) end
  local bounce = 0
  if m.phase == 'goal' then bounce = abs(sin(m.phaseT*14))*.35 end
  g.setColor(1, 1, 1)
  g.draw(crowd, 0, -bounce)
  -- césped con franjas de corte
  g.setColor(.19, .48, .22)
  g.rectangle('fill', -HL - 8, -HW - 6, 2*HL + 16, 2*HW + 12)
  local band = 2*HL/14
  for i = -1, 14 do
    g.setColor(i % 2 == 0 and GR1 or GR2)
    g.rectangle('fill', -HL + i*band, -HW - 6, band, 2*HW + 12)
  end
  -- vallas LED
  local t = love.timer.getTime()
  for _, side in ipairs{-1, 1} do
    local y = side < 0 and (-HW - 7.6) or (HW + 6.2)
    g.setColor(.05, .06, .09)
    g.rectangle('fill', -HL - 10, y, 2*HL + 20, 1.4)
  end
  g.pop()
  -- textos de las vallas (en pantalla, para que salgan nítidos)
  local f = fonts[18]
  g.setFont(f)
  for _, side in ipairs{-1, 1} do
    local y = side < 0 and (-HW - 7.6) or (HW + 6.2)
    for i = -6, 6 do
      local ad = ADS[(i + 13 + (side > 0 and 2 or 0)) % #ADS + 1]
      local x0 = i*9.2
      local ax, ay = P(x0, y + .7)
      if ax > -120 and ax < W + 120 and ay > -30 and ay < H + 30 then
        local pulse = .75 + .25*sin(t*2 + i)
        g.setColor(ad[2][1]*pulse, ad[2][2]*pulse, ad[2][3]*pulse)
        local sc = (1.05*S*KY)/f:getHeight()
        g.print(ad[1], ax, ay, 0, sc, sc, f:getWidth(ad[1])/2, f:getHeight()/2)
      end
    end
  end
  g.push()
  g.translate(W/2 - camX*S, H/2 - camY*S*KY)
  g.scale(S, S*KY)
  -- líneas
  g.setColor(LINE)
  g.setLineWidth(.16)
  g.setLineJoin('miter')
  g.rectangle('line', -HL, -HW, 2*HL, 2*HW)
  g.line(0, -HW, 0, HW)
  ring(0, 0, 9.15, 0, math.pi*2, 64)
  g.circle('fill', 0, 0, .3)
  for _, s in ipairs{-1, 1} do
    local gx = s*HL
    g.rectangle('line', s > 0 and gx - M.BOXL or gx, -M.BOXW, M.BOXL, 2*M.BOXW)
    g.rectangle('line', s > 0 and gx - M.SMALLL or gx, -M.SMALLW, M.SMALLL, 2*M.SMALLW)
    local px = gx - s*11
    g.circle('fill', px, 0, .28)
    local a = math.acos(5.5/9.15)
    if s > 0 then ring(px, 0, 9.15, math.pi - a, math.pi + a, 20) else ring(px, 0, 9.15, -a, a, 20) end
    for _, sy in ipairs{-1, 1} do
      local a0 = (s > 0 and (sy > 0 and math.pi or math.pi/2)) or (sy > 0 and 1.5*math.pi or 0)
      ring(gx, sy*HW, 1, a0 + (s > 0 and sy > 0 and 0 or 0), a0 + math.pi/2, 8)
    end
  end
  g.pop()
end

-- portería: red + marco. side = +1 derecha / -1 izquierda
local function drawGoal(side)
  local gx, d = side*HL, side*2.1
  local function p(x, y, z) return P(x, y, z) end
  local ax, ay = p(gx, -GOAL, GH); local bx, by = p(gx, GOAL, GH)
  local cx, cy = p(gx + d, GOAL, GH*.8); local dx, dy = p(gx + d, -GOAL, GH*.8)
  local ex, ey = p(gx + d, -GOAL, 0); local fx, fy = p(gx + d, GOAL, 0)
  local g1x, g1y = p(gx, -GOAL, 0); local g2x, g2y = p(gx, GOAL, 0)
  -- sombra de la portería
  g.setColor(0, 0, 0, .18)
  g.polygon('fill', g1x, g1y, g2x, g2y, fx + side*10, fy + 6, ex + side*10, ey + 6)
  -- red (fondo, techo y laterales)
  g.setColor(1, 1, 1, .12)
  g.polygon('fill', dx, dy, cx, cy, fx, fy, ex, ey)
  g.polygon('fill', ax, ay, bx, by, cx, cy, dx, dy)
  g.setColor(1, 1, 1, .35)
  g.setLineWidth(1)
  for i = 0, 10 do
    local y = -GOAL + i*GOAL*2/10
    local x1, y1 = p(gx, y, GH); local x2, y2 = p(gx + d, y, GH*.8); local x3, y3 = p(gx + d, y, 0)
    g.line(x1, y1, x2, y2, x3, y3)
  end
  for i = 1, 4 do
    local z = GH*.8*i/5
    local x1, y1 = p(gx + d, -GOAL, z); local x2, y2 = p(gx + d, GOAL, z)
    g.line(x1, y1, x2, y2)
  end
  for _, sy in ipairs{-1, 1} do
    for i = 1, 3 do
      local x = gx + d*i/4
      local x1, y1 = p(x, sy*GOAL, 0); local x2, y2 = p(x, sy*GOAL, GH*(1 - .2*i/4))
      g.line(x1, y1, x2, y2)
    end
  end
  -- marco
  g.setLineJoin('bevel')
  g.setColor(OL)
  g.setLineWidth(6)
  g.line(g1x, g1y, ax, ay, bx, by, g2x, g2y)
  g.setColor(1, 1, 1)
  g.setLineWidth(3.6)
  g.line(g1x, g1y, ax, ay, bx, by, g2x, g2y)
end

local function drawFlag(x, y)
  local x0, y0 = P(x, y, 0); local x1, y1 = P(x, y, 1.6)
  g.setColor(OL); g.setLineWidth(2.5); g.line(x0, y0, x1, y1)
  g.setColor(1, .82, .1)
  g.polygon('fill', x1, y1, x1 + 12, y1 + 4, x1, y1 + 8)
end

---------------------------------------------------------------- jugadores
local function shade(c, k) return {c[1]*k, c[2]*k, c[3]*k} end

local function limb(x1, y1, x2, y2, w, col)
  g.setColor(OL); g.setLineWidth(w + 3); g.line(x1, y1, x2, y2)
  g.circle('fill', x1, y1, (w + 3)/2); g.circle('fill', x2, y2, (w + 3)/2)
  g.setColor(col); g.setLineWidth(w); g.line(x1, y1, x2, y2)
  g.circle('fill', x1, y1, w/2); g.circle('fill', x2, y2, w/2)
end

local function shirt(cx, cy, w, h, kit)
  local r = w*.32
  g.setColor(OL); g.rectangle('fill', cx - w/2 - 1.5, cy - h/2 - 1.5, w + 3, h + 3, r + 1.5)
  g.setColor(kit.shirt); g.rectangle('fill', cx - w/2, cy - h/2, w, h, r)
  local c2 = kit.second
  if kit.pattern == 'stripes' then
    g.setColor(c2)
    local sw = w/6
    g.rectangle('fill', cx - sw*1.5, cy - h/2 + 1, sw, h - 2)
    g.rectangle('fill', cx + sw*.5, cy - h/2 + 1, sw, h - 2)
  elseif kit.pattern == 'band' then
    g.setColor(c2); g.rectangle('fill', cx - w/2 + 1, cy - h*.12, w - 2, h*.24)
  elseif kit.pattern == 'sash' then
    g.setColor(c2)
    g.polygon('fill', cx - w/2 + 2, cy - h/2 + h*.25, cx - w/2 + w*.3, cy - h/2 + 1, cx + w/2 - 2, cy + h/2 - h*.25, cx + w/2 - w*.3, cy + h/2 - 1)
  else
    g.setColor(c2); g.rectangle('fill', cx - w*.22, cy - h/2, w*.44, h*.12, 2)
  end
  -- brillo suave
  g.setColor(1, 1, 1, .14); g.rectangle('fill', cx - w/2 + 2, cy - h/2 + 2, w*.35, h - 4, r)
end

-- dibuja un futbolista con los pies en (x, y) de pantalla. k = escala (1 = tamaño en juego)
function R.figure(x, y, k, kit, p, opts)
  opts = opts or {}
  local u = S*A*k                     -- un "metro" de figura
  local fx, fy = p.fx or 1, p.fy or 0
  local anim = p.anim or 0
  local moving = opts.moving
  local st = moving and sin(anim*2.2) or 0
  local back = fy < -.35
  local skin, hair = p.skin or {.9, .7, .55}, p.hair or {.2, .12, .08}
  local sock = kit.socks or kit.shirt
  local lean = fx*.06*u*(moving and 1 or 0)
  -- piernas
  local hipY = y - .72*u
  local sx = fx*st*.28*u
  local sy = fy*st*.12*u
  local lw = max(2, .17*u)
  local f1x, f1y = x - .13*u + sx, y + sy
  local f2x, f2y = x + .13*u - sx, y - sy
  if abs(fy) > .6 then f1y, f2y = y - abs(st)*.12*u, y - abs(-st)*.04*u end
  limb(x - .12*u + lean, hipY, f1x, f1y - .05*u, lw, sock)
  limb(x + .12*u + lean, hipY, f2x, f2y - .05*u, lw, sock)
  g.setColor(.08, .08, .1)
  g.ellipse('fill', f1x + fx*.04*u, f1y - .04*u, .11*u, .07*u)
  g.ellipse('fill', f2x + fx*.04*u, f2y - .04*u, .11*u, .07*u)
  -- pantalón
  g.setColor(OL); g.rectangle('fill', x - .27*u + lean - 1.5, hipY - .22*u - 1.5, .54*u + 3, .3*u + 3, .08*u)
  g.setColor(kit.shorts); g.rectangle('fill', x - .27*u + lean, hipY - .22*u, .54*u, .3*u, .08*u)
  -- brazos (detrás del cuerpo)
  local ay = hipY - .55*u
  local aw = max(2, .13*u)
  local sw = moving and -st*.22*u or 0
  limb(x - .33*u + lean, ay, x - .38*u + lean - fx*sw*.5, ay + .38*u + sw*.3, aw, opts.gloves and kit.shirt or skin)
  limb(x + .33*u + lean, ay, x + .38*u + lean + fx*sw*.5, ay + .38*u - sw*.3, aw, opts.gloves and kit.shirt or skin)
  if opts.gloves then
    g.setColor(1, 1, 1)
    g.circle('fill', x - .38*u + lean - fx*sw*.5, ay + .4*u + sw*.3, aw*.8)
    g.circle('fill', x + .38*u + lean + fx*sw*.5, ay + .4*u - sw*.3, aw*.8)
  end
  -- camiseta
  shirt(x + lean, hipY - .45*u, .66*u, .58*u, kit)
  if back and opts.num and u > 14 then
    g.setColor(kit.second[1]*.2 + .8*(1 - kit.shirt[1]*.6), 1 - kit.shirt[2]*.7, 1 - kit.shirt[3]*.7, .9)
  end
  -- cabeza
  local hx, hy = x + lean*1.3 + fx*.03*u, hipY - .98*u
  local hr = .21*u
  g.setColor(OL); g.circle('fill', hx, hy, hr + 1.5)
  g.setColor(skin); g.circle('fill', hx, hy, hr)
  g.setColor(hair)
  if back then g.circle('fill', hx, hy - hr*.05, hr*.96)
  else
    g.arc('fill', hx, hy - hr*.1, hr*.98, math.pi*1.02, math.pi*1.98, 12)
    if abs(fx) > .4 then g.arc('fill', hx - fx*hr*.15, hy, hr*.9, fx > 0 and math.pi*.55 or -math.pi*.45, fx > 0 and math.pi*1.45 or math.pi*.45, 10) end
  end
  if not back then
    g.setColor(.1, .08, .08)
    local ex = fx*.35*hr
    g.circle('fill', hx + ex - hr*.32, hy + hr*.1 + fy*.1*hr, max(1, hr*.12))
    g.circle('fill', hx + ex + hr*.32, hy + hr*.1 + fy*.1*hr, max(1, hr*.12))
  end
end

-- jugador tumbado (plancha, caída, estirada)
local function lying(x, y, u, kit, p, lift, gloves)
  local fx, fy = p.fx, p.fy
  local ang = math.atan2(fy*KY, fx)
  g.push()
  g.translate(x, y - lift)
  g.rotate(ang)
  local lw = max(2, .17*u)
  limb(-.1*u, -.1*u, .75*u, -.05*u, lw, kit.socks or kit.shirt)
  limb(-.1*u, .1*u, .7*u, .15*u, lw, kit.socks or kit.shirt)
  g.setColor(OL); g.rectangle('fill', -.6*u - 1.5, -.3*u - 1.5, .66*u + 3, .6*u + 3, .2*u)
  g.setColor(kit.shirt); g.rectangle('fill', -.6*u, -.3*u, .66*u, .6*u, .2*u)
  if gloves then limb(-.6*u, -.2*u, -1.05*u, -.3*u, .13*u, kit.shirt); limb(-.6*u, .2*u, -1.05*u, .3*u, .13*u, kit.shirt)
    g.setColor(1, 1, 1); g.circle('fill', -1.08*u, -.3*u, .1*u); g.circle('fill', -1.08*u, .3*u, .1*u) end
  g.setColor(OL); g.circle('fill', -.78*u, 0, .21*u + 1.5)
  g.setColor(p.skin); g.circle('fill', -.78*u, 0, .21*u)
  g.setColor(p.hair); g.arc('fill', -.78*u, 0, .2*u, math.pi*.5, math.pi*1.5, 10)
  g.pop()
end

local function drawPlayer(m, p, ctrlOf)
  local x, y = P(p.x, p.y, 0)
  if x < -60 or x > W + 60 or y < -80 or y > H + 40 then return end
  local kit = p.gk and p.team.gkit or p.team.kit
  local u = S*A
  -- sombra
  g.setColor(0, 0, 0, .25)
  g.ellipse('fill', x + 5, y + 1, .5*u, .2*u)
  -- marcador del jugador controlado
  if ctrlOf then
    local c = ctrlOf == 1 and R.P1 or R.P2
    local pulse = .75 + .25*sin(love.timer.getTime()*8)
    g.setColor(c[1], c[2], c[3], .35*pulse)
    g.ellipse('fill', x, y, .72*u, .72*u*KY*.6)
    g.setColor(c[1], c[2], c[3], .95)
    g.setLineWidth(2.5)
    g.ellipse('line', x, y, .72*u, .72*u*KY*.6)
    -- dirección
    local ax, ay = x + p.fx*.95*u, y + p.fy*.95*u*KY*.6
    local px, py = -p.fy, p.fx
    g.polygon('fill', ax + p.fx*7, ay + p.fy*7*KY*.6, ax + px*5, ay + py*5*KY*.6, ax - px*5, ay - py*5*KY*.6)
  end
  if p.slide > 0 or p.down > 0 then
    lying(x, y, u, kit, p, 0, p.gk)
  elseif p.dive > 0 then
    local lift = sin(min(1, (.55 - p.dive)/.55)*math.pi)*.7*S
    local q = {fx=0, fy=-p.diveDir, skin=p.skin, hair=p.hair}
    local dx = p.vx >= 0 and 1 or -1
    q.fx, q.fy = (p.diveDir ~= 0 and 0 or dx), p.diveDir
    lying(x, y, u, kit, {fx=-q.fx, fy=-q.fy, skin=p.skin, hair=p.hair}, lift, true)
  else
    local moving = (p.vx*p.vx + p.vy*p.vy) > .4
    R.figure(x, y, 1, kit, p, {moving=moving, gloves=p.gk})
  end
end

---------------------------------------------------------------- balón
local trail = {}
local function drawBallShadow(b)
  local x, y = P(b.x, b.y, 0)
  local k = 1/(1 + b.z*.25)
  g.setColor(0, 0, 0, .3*k)
  g.ellipse('fill', x + 2 + b.z*3, y + 1, .32*S*k*1.3, .16*S*k*1.3)
end

local function drawBall(b)
  local x, y = P(b.x, b.y, b.z + .22)
  local r = .26*S*1.15*(1 + b.z*.03)
  -- estela de disparo fuerte
  if #trail > 1 then
    for i = 2, #trail do
      local a, c = trail[i - 1], trail[i]
      local ax, ay = P(a[1], a[2], a[3] + .22); local cx, cy = P(c[1], c[2], c[3] + .22)
      g.setColor(1, 1, 1, .32*i/#trail)
      g.setLineWidth(r*1.6*i/#trail)
      g.line(ax, ay, cx, cy)
    end
  end
  g.setColor(OL); g.circle('fill', x, y, r + 1.5)
  g.setColor(.98, .98, .97); g.circle('fill', x, y, r)
  g.setColor(.15, .15, .18)
  local rot = b.rot or 0
  for i = 0, 2 do
    local a = rot + i*2.1
    local ox, oy = cos(a)*r*.55, sin(a*1.3)*r*.45
    g.circle('fill', x + ox, y + oy, r*.28)
  end
  g.setColor(1, 1, 1, .55); g.circle('fill', x - r*.35, y - r*.35, r*.3)
end

function R.updateTrail(b)
  local sp = sqrt(b.vx*b.vx + b.vy*b.vy)
  if not b.owner and sp > 19 then
    trail[#trail+1] = {b.x, b.y, b.z}
    if #trail > 7 then table.remove(trail, 1) end
  elseif #trail > 0 then table.remove(trail, 1) end
end

---------------------------------------------------------------- escena completa
local items = {}
function R.drawMatch(m, fonts, ctrl1, ctrl2)
  camX, camY = m.camX or 0, m.camY or 0
  local shx, shy = 0, 0
  if m.shake > 0 then shx, shy = (love.math.random() - .5)*m.shake*16, (love.math.random() - .5)*m.shake*16 end
  g.push()
  g.translate(shx, shy)
  drawPitch(m, fonts)
  for _, sx in ipairs{-1, 1} do for _, sy in ipairs{-1, 1} do if sy < 0 then drawFlag(sx*HL, sy*HW) end end end
  -- orden por profundidad
  for i = #items, 1, -1 do items[i] = nil end
  for _, p in ipairs(m.all) do items[#items+1] = {p.y, 'p', p} end
  items[#items+1] = {m.ball.y + .05, 'b'}
  items[#items+1] = {GOAL + .01, 'g', -1}
  items[#items+1] = {GOAL + .01, 'g', 1}
  table.sort(items, function(a, c) return a[1] < c[1] end)
  drawBallShadow(m.ball)
  for _, it in ipairs(items) do
    if it[2] == 'p' then
      local p = it[3]
      drawPlayer(m, p, (p == ctrl1 and 1) or (p == ctrl2 and 2) or nil)
    elseif it[2] == 'b' then drawBall(m.ball)
    else drawGoal(it[3]) end
  end
  for _, sx in ipairs{-1, 1} do drawFlag(sx*HL, HW) end
  g.pop()
  g.setColor(1, 1, 1)
  g.draw(vignette)
end

-- barra de potencia sobre el jugador que está cargando el disparo
function R.power(p, v, col)
  local x, y = P(p.x, p.y, 0)
  y = y - 2.9*S*A*.9
  local w, h = 54, 9
  g.setColor(0, 0, 0, .55); g.rectangle('fill', x - w/2 - 2, y - 2, w + 4, h + 4, 5)
  local c1 = {col[1], col[2], col[3]}
  local f = min(1, v)
  g.setColor(1, .25 + .6*(1 - f), .2)
  g.rectangle('fill', x - w/2, y, w*f, h, 4)
end

R.drawGoal = drawGoal
return R
