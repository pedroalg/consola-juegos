-- Golazo · dibujo: campo vertical visto desde arriba (como los clásicos), jugadores renderizados en 3D
local M = require 'match'
local R = {}
local g = love.graphics
local W, H = 1280, 720
local S = 21                      -- píxeles por metro
local KY = .883                   -- sin(62º): inclinación de la cámara, casi cenital
local KZ = .469                   -- cos(62º): cuánto sube en pantalla un metro de altura
local A = 1.5                     -- los jugadores se dibujan algo más grandes que la realidad
local HL, HW, GOAL, GH = M.HL, M.HW, M.GOAL, M.GH
local sin, cos, abs, min, max, floor, sqrt = math.sin, math.cos, math.abs, math.min, math.max, math.floor, math.sqrt
local atan2 = math.atan2 or math.atan
local OL = {.05, .06, .08}
R.S, R.KY = S, KY
R.P1, R.P2 = {.25, .9, 1}, {1, .36, .66}

-- mundo: x = largo del campo (+x hacia arriba en pantalla), y = ancho (+y a la derecha)
local camX, camY = 0, 0
local function P(x, y, z) return W/2 + (y - camY)*S, H/2 - (x - camX)*S*KY - (z or 0)*S*KZ end
R.P = P

function R.cam(m, dt, snap)
  local b = m.ball
  local tx = b.x + b.vx*.35
  local ty = b.y*.7 + b.vy*.2
  local hx, hy = H/2/(S*KY), W/2/S
  tx = max(-HL - 6 + hx, min(HL + 6 - hx, tx))
  ty = max(-HW - 5 + hy, min(HW + 5 - hy, ty))
  if snap then m.camX, m.camY = tx, ty end
  m.camX = m.camX or tx; m.camY = m.camY or ty
  local k = min(1, dt*3.4)
  m.camX = m.camX + (tx - m.camX)*k
  m.camY = m.camY + (ty - m.camY)*k
end

---------------------------------------------------------------- recursos
local pixel, crowd, vignette
local SPR = {}            -- capas de los sprites
local quads = {}          -- quads[dir][frame]
local CELL, NF, ND = 96, 13, 8
local ANCX, ANCY, PXM = 48, 48 + .22*36, 36
local ballImg
local PATS = {solid=true, stripes=true, band=true, sash=true}
local function rgb(h) return {tonumber(h:sub(1, 2), 16)/255, tonumber(h:sub(3, 4), 16)/255, tonumber(h:sub(5, 6), 16)/255} end

function R.load()
  local id = love.image.newImageData(1, 1)
  id:setPixel(0, 0, 1, 1, 1, 1)
  pixel = g.newImage(id)
  for _, n in ipairs{'outline', 'skin', 'hair', 'hands', 'shirt', 'shorts', 'socks', 'boots', 'spec',
    'shirt2_solid', 'shirt2_stripes', 'shirt2_band', 'shirt2_sash'} do
    SPR[n] = g.newImage('sprites/' .. n .. '.png', {mipmaps=true})
    SPR[n]:setFilter('linear', 'linear')
    SPR[n]:setMipmapFilter('linear')
  end
  local iw, ih = SPR.skin:getDimensions()
  for d = 0, ND - 1 do
    quads[d] = {}
    for f = 0, NF - 1 do quads[d][f] = g.newQuad(f*CELL, d*CELL, CELL, CELL, iw, ih) end
  end
  ballImg = g.newImage('sprites/ball.png', {mipmaps=true})
  -- público
  crowd = g.newSpriteBatch(pixel, 14000, 'static')
  local rng = love.math.newRandomGenerator(7)
  local pal = {rgb('e63946'), rgb('f1faee'), rgb('a8dadc'), rgb('457b9d'), rgb('ffb703'), rgb('fb8500'), rgb('2a9d8f'),
    rgb('e9c46a'), rgb('264653'), rgb('9b5de5'), rgb('f15bb5'), rgb('00bbf9'), rgb('dddddd'), rgb('333344')}
  local function dot(x, y, sh)
    local c = pal[rng:random(#pal)]
    crowd:setColor(c[1]*sh, c[2]*sh, c[3]*sh, 1)
    crowd:add(x, y, 0, .5 + rng:random()*.2, .55 + rng:random()*.15)
  end
  -- gradas a los lados (a lo largo) y detrás de las porterías
  for r = 0, 13 do
    local sh = .5 + .5*(1 - r/14)
    for _, side in ipairs{-1, 1} do
      local y = side*(HW + 9 + r*1.0)
      local x = -HL - 14 + (r % 2)*.4
      while x < HL + 14 do dot(x, y, sh); x = x + .72 + rng:random()*.25 end
    end
    for _, side in ipairs{-1, 1} do
      local x = side*(HL + 8 + r*1.0)
      local y = -HW - 8
      while y < HW + 8 do dot(x, y, sh); y = y + .72 + rng:random()*.25 end
    end
  end
  crowd:setColor(1, 1, 1, 1)
  local verts = {{W/2, H/2, 0, 0, 1, 1, 1, 0}}
  for i = 0, 48 do
    local a = i/48*math.pi*2
    verts[#verts+1] = {W/2 + cos(a)*W*.78, H/2 + sin(a)*H*.95, 0, 0, 0, 0, 0, .4}
  end
  vignette = g.newMesh(verts, 'fan')
end

---------------------------------------------------------------- campo
local GR1, GR2 = {.25, .6, .28}, {.22, .55, .25}
local LINE = {1, 1, 1, .9}
local ADS = {{'GOLAZO', rgb('ff3d5a')}, {'CONSOLA', rgb('22d3ee')}, {'FÚTBOL ARCADE', rgb('facc15')}, {'LIGA 26/27', rgb('a3e635')}, {'HD', rgb('c084fc')}}

local function worldT()
  -- pantalla = (y*S + tx, -x*S*KY + ty)
  local t = love.math.newTransform()
  t:setMatrix(0, S, 0, W/2 - camY*S, -S*KY, 0, 0, H/2 + camX*S*KY, 0, 0, 1, 0, 0, 0, 0, 1)
  return t
end

local function ring(cx, cy, r, a0, a1, n)
  local pts = {}
  for i = 0, n do local a = a0 + (a1 - a0)*i/n; pts[#pts+1] = cx + cos(a)*r; pts[#pts+1] = cy + sin(a)*r end
  g.line(pts)
end

local function drawPitch(m, fonts)
  g.push()
  g.applyTransform(worldT())
  g.setColor(.08, .09, .13)
  g.rectangle('fill', -HL - 40, -HW - 40, 2*HL + 80, 2*HW + 80)
  g.setColor(.12, .13, .18)
  for r = 0, 13 do
    g.rectangle('fill', -HL - 14, HW + 8.7 + r, 2*HL + 28, .45)
    g.rectangle('fill', -HL - 14, -HW - 9.3 - r, 2*HL + 28, .45)
  end
  local bounce = m.phase == 'goal' and abs(sin(m.phaseT*14))*.3 or 0
  g.setColor(1, 1, 1)
  g.draw(crowd, bounce, 0)
  -- césped
  g.setColor(.2, .5, .23)
  g.rectangle('fill', -HL - 6, -HW - 6, 2*HL + 12, 2*HW + 12)
  local band = 2*HL/16
  for i = -1, 16 do
    g.setColor(i % 2 == 0 and GR1 or GR2)
    g.rectangle('fill', -HL + i*band, -HW - 6, band, 2*HW + 12)
  end
  -- vallas
  g.setColor(.04, .05, .08)
  g.rectangle('fill', -HL - 6, HW + 5.5, 2*HL + 12, 1.3)
  g.rectangle('fill', -HL - 6, -HW - 6.8, 2*HL + 12, 1.3)
  g.rectangle('fill', HL + 5.5, -HW - 6, 1.3, 2*HW + 12)
  g.rectangle('fill', -HL - 6.8, -HW - 6, 1.3, 2*HW + 12)
  -- líneas
  g.setColor(LINE)
  g.setLineWidth(.15)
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
      local a0 = math.atan2(-sy, -s)
      ring(gx, sy*HW, 1, a0 - math.pi/4, a0 + math.pi/4, 8)
    end
  end
  g.pop()
  -- textos de las vallas laterales (en vertical) y de fondo
  local f = fonts[18]
  g.setFont(f)
  local t = love.timer.getTime()
  local sc = 1.0*S/f:getHeight()
  for _, side in ipairs{-1, 1} do
    for i = -6, 6 do
      local ad = ADS[(i + 13 + (side > 0 and 2 or 0)) % #ADS + 1]
      local x, y = P(i*9, side > 0 and (HW + 6.15) or (-HW - 6.15))
      if y > -80 and y < H + 80 and x > -40 and x < W + 40 then
        local pl = .75 + .25*sin(t*2 + i)
        g.setColor(ad[2][1]*pl, ad[2][2]*pl, ad[2][3]*pl)
        g.print(ad[1], x, y, side > 0 and math.pi/2 or -math.pi/2, sc*1.1, sc*.95, f:getWidth(ad[1])/2, f:getHeight()/2)
      end
    end
  end
  for _, side in ipairs{-1, 1} do
    for i = -2, 2 do
      local ad = ADS[(i + 7 + (side > 0 and 1 or 3)) % #ADS + 1]
      local x, y = P(side*(HL + 6.15), i*12.5)
      if y > -40 and y < H + 40 then
        g.setColor(ad[2])
        g.print(ad[1], x, y, 0, sc*.95, sc*1.0, f:getWidth(ad[1])/2, f:getHeight()/2)
      end
    end
  end
end

-- portería (side = +1 arriba, -1 abajo)
local function drawGoal(side)
  local gx, d = side*HL, side*2.2
  local function p(x, y, z) return P(x, y, z) end
  local a1x, a1y = p(gx, -GOAL, 0); local a2x, a2y = p(gx, GOAL, 0)
  local b1x, b1y = p(gx, -GOAL, GH); local b2x, b2y = p(gx, GOAL, GH)
  local c1x, c1y = p(gx + d, -GOAL, GH*.75); local c2x, c2y = p(gx + d, GOAL, GH*.75)
  local d1x, d1y = p(gx + d, -GOAL, 0); local d2x, d2y = p(gx + d, GOAL, 0)
  -- sombra
  g.setColor(0, 0, 0, .2)
  g.polygon('fill', a1x + 8, a1y + 3, a2x + 8, a2y + 3, d2x + 8, d2y + 3, d1x + 8, d1y + 3)
  -- red
  g.setColor(1, 1, 1, .1)
  g.polygon('fill', b1x, b1y, b2x, b2y, c2x, c2y, c1x, c1y)
  g.polygon('fill', c1x, c1y, c2x, c2y, d2x, d2y, d1x, d1y)
  g.polygon('fill', a1x, a1y, b1x, b1y, c1x, c1y, d1x, d1y)
  g.polygon('fill', a2x, a2y, b2x, b2y, c2x, c2y, d2x, d2y)
  g.setColor(1, 1, 1, .32)
  g.setLineWidth(1)
  for i = 0, 12 do
    local y = -GOAL + i*GOAL*2/12
    local x1, y1 = p(gx, y, GH); local x2, y2 = p(gx + d, y, GH*.75); local x3, y3 = p(gx + d, y, 0)
    g.line(x1, y1, x2, y2, x3, y3)
  end
  for i = 1, 4 do
    local z = GH*.75*i/5
    local x1, y1 = p(gx + d, -GOAL, z); local x2, y2 = p(gx + d, GOAL, z)
    g.line(x1, y1, x2, y2)
    local t = i/5
    local x3, y3 = p(gx + d*t, -GOAL, GH*(1 - .25*t)); local x4, y4 = p(gx + d*t, GOAL, GH*(1 - .25*t))
    g.line(x3, y3, x4, y4)
  end
  -- marco
  g.setLineJoin('bevel')
  g.setColor(OL); g.setLineWidth(7)
  g.line(a1x, a1y, b1x, b1y, b2x, b2y, a2x, a2y)
  g.setColor(1, 1, 1); g.setLineWidth(4.5)
  g.line(a1x, a1y, b1x, b1y, b2x, b2y, a2x, a2y)
  g.setColor(1, 1, 1, .6); g.setLineWidth(1.5)
  g.line(b1x, b1y - 1.5, b2x, b2y - 1.5)
end

local function drawFlag(x, y)
  local x0, y0 = P(x, y, 0); local x1, y1 = P(x, y, 1.8)
  g.setColor(0, 0, 0, .2); g.setLineWidth(2.5); g.line(x0, y0, x0 + 10, y0 + 4)
  g.setColor(OL); g.line(x0, y0, x1, y1)
  g.setColor(1, .82, .1)
  g.polygon('fill', x1, y1, x1 + 12, y1 + 4, x1, y1 + 8)
end

---------------------------------------------------------------- jugadores (sprites por capas teñidas)
local BOOTS = {.08, .08, .1}
local GLOVES = {.96, .96, .9}

-- dibuja un sprite con los pies en (x, y) de pantalla
function R.sprite(x, y, k, kit, dir, frame, skin, hair, gk, flip, alpha)
  local q = quads[dir][frame]
  local sc = S*A/PXM*k
  local sx = flip and -sc or sc
  alpha = alpha or 1
  g.setColor(0, 0, 0, .55*alpha); g.draw(SPR.outline, q, x, y, 0, sx, sc, ANCX, ANCY)
  local pat = PATS[kit.pattern] and kit.pattern or 'solid'
  local layers = {
    {'boots', BOOTS}, {'socks', kit.socks or kit.shirt}, {'skin', skin}, {'shorts', kit.shorts},
    {'shirt', kit.shirt}, {'shirt2_' .. pat, kit.second}, {'hands', gk and GLOVES or skin}, {'hair', hair},
  }
  for _, l in ipairs(layers) do
    local c = l[2]
    g.setColor(c[1], c[2], c[3], alpha)
    g.draw(SPR[l[1]], q, x, y, 0, sx, sc, ANCX, ANCY)
  end
  g.setBlendMode('add')
  g.setColor(1, 1, 1, .45*alpha)
  g.draw(SPR.spec, q, x, y, 0, sx, sc, ANCX, ANCY)
  g.setBlendMode('alpha')
end

-- dirección de pantalla (0 = arriba, sentido horario) a partir de la dirección en el mundo
local function dirOf(fx, fy)
  local a = atan2(fy, fx)        -- 0 = +x = arriba en pantalla; +y = derecha
  return floor(a/(math.pi/4) + .5) % 8
end
R.dirOf = dirOf

local function drawPlayer(m, p, ctrlOf)
  local x, y = P(p.x, p.y, 0)
  if x < -60 or x > W + 60 or y < -60 or y > H + 60 then return end
  local kit = p.gk and p.team.gkit or p.team.kit
  -- sombra suave
  g.setColor(0, 0, 0, .22)
  g.ellipse('fill', x + 4, y + 1, .42*S*A, .2*S*A)
  if ctrlOf then
    local c = ctrlOf == 1 and R.P1 or R.P2
    local pulse = .75 + .25*sin(love.timer.getTime()*8)
    local rx, ry = .62*S*A, .62*S*A*KY*.55
    g.setColor(c[1], c[2], c[3], .3*pulse)
    g.ellipse('fill', x, y, rx, ry)
    g.setColor(c[1], c[2], c[3], .95)
    g.setLineWidth(2.5)
    g.ellipse('line', x, y, rx, ry)
    -- flecha de dirección
    local sx, sy = p.fy, -p.fx*KY
    local l = sqrt(sx*sx + sy*sy) + 1e-6
    sx, sy = sx/l, sy/l
    local ax, ay = x + sx*(rx + 6), y + sy*(ry + 6)
    g.polygon('fill', ax + sx*8, ay + sy*8, ax - sy*5, ay + sx*5, ax + sy*5, ay - sx*5)
  end
  local dir = dirOf(p.fx, p.fy)
  local frame, flip = 0, false
  if p.slide > 0 then frame = 10
  elseif p.dive > 0 then
    frame = 12
    local sdx = p.vy  -- hacia la derecha de la pantalla
    if p.team.dir > 0 then dir = 0; flip = sdx < 0 else dir = 4; flip = sdx > 0 end
  elseif p.down > 0 then frame = 11
  elseif p.kcd > .12 and m.ball.lastP == p then frame = 9
  elseif (p.vx*p.vx + p.vy*p.vy) > .5 then frame = 1 + floor(p.anim*1.25) % 8 end
  local lift = 0
  if p.dive > 0 then lift = sin(min(1, (.55 - p.dive)/.55)*math.pi)*.6*S*KZ end
  R.sprite(x, y - lift, 1, kit, dir, frame, p.skin, p.hair, p.gk, flip)
  if ctrlOf then
    -- número del jugador controlado sobre la cabeza
    local c = ctrlOf == 1 and R.P1 or R.P2
    local hy = y - 2*S*A*KZ - 10
    g.setColor(c[1], c[2], c[3], .95)
    g.polygon('fill', x - 6, hy - 4, x + 6, hy - 4, x, hy + 4)
  end
end

---------------------------------------------------------------- balón
local trail = {}
local function drawBallShadow(b)
  local x, y = P(b.x, b.y, 0)
  local k = 1/(1 + b.z*.2)
  g.setColor(0, 0, 0, .32*k)
  g.ellipse('fill', x + 2 + b.z*4, y + 1 + b.z*1.5, .3*S*k*1.2, .17*S*k*1.2)
end

local function drawBall(b)
  local x, y = P(b.x, b.y, b.z + .2)
  local r = .24*S*1.25*(1 + b.z*.05)
  if #trail > 1 then
    for i = 2, #trail do
      local a, c = trail[i - 1], trail[i]
      local ax, ay = P(a[1], a[2], a[3] + .2); local cx, cy = P(c[1], c[2], c[3] + .2)
      g.setColor(1, 1, 1, .3*i/#trail)
      g.setLineWidth(r*1.5*i/#trail)
      g.line(ax, ay, cx, cy)
    end
  end
  g.setColor(OL); g.circle('fill', x, y, r + 1.2)
  g.setColor(1, 1, 1)
  local iw = ballImg:getWidth()
  g.draw(ballImg, x, y, b.rot or 0, 2*r/iw, 2*r/iw, iw/2, iw/2)
end

function R.updateTrail(b)
  local sp = sqrt(b.vx*b.vx + b.vy*b.vy)
  if not b.owner and sp > 19 then
    trail[#trail+1] = {b.x, b.y, b.z}
    if #trail > 7 then table.remove(trail, 1) end
  elseif #trail > 0 then table.remove(trail, 1) end
end

---------------------------------------------------------------- escena
local items = {}
function R.drawMatch(m, fonts, ctrl1, ctrl2)
  camX, camY = m.camX or 0, m.camY or 0
  local shx, shy = 0, 0
  if m.shake > 0 then shx, shy = (love.math.random() - .5)*m.shake*16, (love.math.random() - .5)*m.shake*16 end
  g.push()
  g.translate(shx, shy)
  drawPitch(m, fonts)
  for i = #items, 1, -1 do items[i] = nil end
  for _, p in ipairs(m.all) do items[#items+1] = {-p.x, 'p', p} end
  items[#items+1] = {-m.ball.x + .05, 'b'}
  items[#items+1] = {-HL - .01, 'g', 1}
  items[#items+1] = {HL + .01, 'g', -1}
  for _, sx in ipairs{-1, 1} do for _, sy in ipairs{-1, 1} do items[#items+1] = {-sx*HL, 'f', sx, sy} end end
  table.sort(items, function(a, c) return a[1] < c[1] end)
  drawBallShadow(m.ball)
  for _, it in ipairs(items) do
    if it[2] == 'p' then
      local p = it[3]
      drawPlayer(m, p, (p == ctrl1 and 1) or (p == ctrl2 and 2) or nil)
    elseif it[2] == 'b' then drawBall(m.ball)
    elseif it[2] == 'g' then drawGoal(it[3])
    else drawFlag(it[3]*HL, it[4]*HW) end
  end
  g.pop()
  g.setColor(1, 1, 1)
  g.draw(vignette)
end

function R.power(p, v, col)
  local x, y = P(p.x, p.y, 0)
  y = y - 2.4*S*A*KZ - 22
  local w, h = 54, 9
  g.setColor(0, 0, 0, .55); g.rectangle('fill', x - w/2 - 2, y - 2, w + 4, h + 4, 5)
  local f = max(0, min(1, v))
  g.setColor(1, .25 + .6*(1 - f), .2)
  g.rectangle('fill', x - w/2, y, w*f, h, 4)
end

return R
