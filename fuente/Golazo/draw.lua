-- Golazo · dibujo: campo vertical visto desde arriba (como los clásicos), jugadores renderizados en 3D
local M = require 'match'
local R = {}
local g = love.graphics
local W, H = 1280, 720
local S = 21                      -- píxeles por metro
local KY = .883                   -- sin(62º): inclinación de la cámara, casi cenital
local KZ = .469                   -- cos(62º): cuánto sube en pantalla un metro de altura
local A = 1.45                     -- los jugadores se dibujan algo más grandes que la realidad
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

-- deja ver las vallas y las primeras filas de la grada, nunca el vacío de detrás; si cabe todo, centra
function R.camClamp(tx, ty)
  local hx, hy = H/2/(S*KY), W/2/S
  local lo, hi = -HL - 12 + hx, HL + 13 - hx
  if lo > hi then tx = (lo + hi)/2 else tx = max(lo, min(hi, tx)) end
  lo, hi = -HW - 11 + hy, HW + 11 - hy
  if lo > hi then ty = (lo + hi)/2 else ty = max(lo, min(hi, ty)) end
  return tx, ty
end

function R.cam(m, dt, snap)
  local b = m.ball
  local tx = b.x + b.vx*.35
  local ty = b.y*.7 + b.vy*.2
  tx, ty = R.camClamp(tx, ty)
  if snap then m.camX, m.camY = tx, ty end
  m.camX = m.camX or tx; m.camY = m.camY or ty
  local k = min(1, dt*3.4)
  m.camX = m.camX + (tx - m.camX)*k
  m.camY = m.camY + (ty - m.camY)*k
end

---------------------------------------------------------------- recursos
local pixel, crowd, vignette
local standImg, adsImg, adQ, benchImg
local JUG = {}            -- texturas de los jugadores: dos capas por imagen
local LAYER = {shadow={0, 0}, outline={0, 1}, boots={1, 0}, socks={1, 1}, skin={2, 0}, shorts={2, 1}, shirt={3, 0},
  shirt2_solid={3, 1}, shirt2_stripes={4, 0}, shirt2_band={4, 1}, shirt2_sash={5, 0}, hands={5, 1}, hair={6, 0}, spec={6, 1},
  afro={7, 0}, long={7, 1}, tail={8, 0}, bun={8, 1}, beard={9, 0}, band={9, 1}, quiff={10, 0}, fade={10, 1}}
local okD, DORSAL = pcall(require, 'sprites.dorsal')
local numT = love.math.newTransform()
local shader
local quads = {}          -- quads[dir][frame]
local CELL, NF, ND = 128, 160, 8
local TEXK = 1            -- 2 si las hojas se cargan a media resolución (pantallas pequeñas)
local PXM = 48
local ANCX, ANCY = 64, 64 + .22*PXM
local F_IDLE, F_RUN, F_JOG, F_WINDUP, F_STRIKE, F_SLIDE, F_DOWN, F_DIVE, F_CELEB, F_THROW, F_READY, F_JUMP = 0, 1, 13, 21, 22, 23, 24, 25, 26, 27, 28, 29
R.F = {idle=0, run=1, jog=13, windup=21, strike=22, slide=23, down=24, dive=25, celeb=26, throw=27, ready=28, jump=29, pass=30, rue=31, trap=32, kneel=33, hold=34, shield=35, poke=36, punch=37, tussle=38, card=39,
  volley=40, bicycle=41, divehead=42, divehigh=43, smother=44, catch=45, kneeslide=46, plane=47, sad=48, stepover=49, tumble=50, protest=51, chest=52, thigh=53, ask=54}
local curFonts
local ballImg, ballLight, ballQ, ballLQ = nil, nil, {}, {}
local grassImg, grassQ, wearImg, glowImg
local parts, confetti = {}, {}
local PATS = {solid=true, stripes=true, band=true, sash=true}
local WHITE3, DARK3 = {.96, .96, .96}, {.08, .08, .1}
local function rgb(h) return {tonumber(h:sub(1, 2), 16)/255, tonumber(h:sub(3, 4), 16)/255, tonumber(h:sub(5, 6), 16)/255} end

function R.load()
  local id = love.image.newImageData(1, 1)
  id:setPixel(0, 0, 1, 1, 1, 1)
  pixel = g.newImage(id)
  shader = g.newShader[[
    extern number sel;
    vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
      vec4 c = Texel(tex, uv);
      vec2 la = mix(c.rg, c.ba, sel);
      return vec4(la.x, la.x, la.x, la.y)*color;
    }
  ]]
  -- 3.23: en pantallas pequeñas (móviles) los jugadores se dibujan a menos de la mitad de su tamaño: allí las hojas
  -- se reducen a la mitad al cargarlas y ocupan la cuarta parte de memoria (unos 170 MB en vez de 670)
  local pw, ph = g.getPixelDimensions()
  TEXK = (os.getenv('GZ_MEDIA') or min(pw, ph) < 1300) and 2 or 1
  if os.getenv('GZ_ENTERA') then TEXK = 1 end
  for i = 0, 10 do
    if love.filesystem.getInfo('sprites/jug' .. i .. '.png') then
      local img = g.newImage('sprites/jug' .. i .. '.png')
      if TEXK == 2 then
        img:setFilter('linear', 'linear')
        -- dpiscale = 1: sin esto, en pantallas retina el lienzo sale 2 o 3 veces mayor y las celdas no cuadran (fallo de la 3.23)
        local full = img
        local hw, hh = img:getPixelWidth()/2, img:getPixelHeight()/2
        local cv = g.newCanvas(hw, hh, {dpiscale = 1})
        g.push('all'); g.origin(); g.setCanvas(cv); g.clear(0, 0, 0, 0); g.setShader()
        g.setBlendMode('replace', 'premultiplied'); g.setColor(1, 1, 1, 1)
        g.draw(img, 0, 0, 0, hw/img:getWidth(), hh/img:getHeight())
        g.pop()
        local idt = cv:newImageData(); cv:release()
        img = g.newImage(idt, {dpiscale = 1}); idt:release()
        if img:getPixelWidth() ~= hw or img:getPixelHeight() ~= hh then
          -- si algo no cuadra, se queda con la hoja entera (para todas: se vuelve a empezar)
          img:release(); TEXK = 1; img = full
          for j = 0, i - 1 do if JUG[j] then JUG[j]:release(); JUG[j] = g.newImage('sprites/jug' .. j .. '.png') end end
        else full:release() end
      end
      JUG[i] = img
    end
  end
  local iw, ih = JUG[0]:getPixelDimensions()
  local c = CELL/TEXK
  for d = 0, ND - 1 do
    quads[d] = {}
    for f = 0, NF - 1 do quads[d][f] = g.newQuad((f % 32)*c, (d + ND*floor(f/32))*c, c, c, iw, ih) end
  end
  ballImg = g.newImage('sprites/balon.png')
  ballLight = g.newImage('sprites/balon_luz.png')
  for f = 0, 15 do ballQ[f] = g.newQuad(f*48, 0, 48, 48, ballImg:getDimensions()) end
  ballLQ[1] = g.newQuad(0, 0, 48, 48, ballLight:getDimensions())
  ballLQ[2] = g.newQuad(48, 0, 48, 48, ballLight:getDimensions())
  wearImg = g.newImage('sprites/desgaste.png')
  wearImg:setFilter('linear', 'linear')
  -- halo de los focos para los partidos de noche
  local gd = love.image.newImageData(64, 64)
  gd:mapPixel(function(x, y)
    local dx, dy = (x - 31.5)/32, (y - 31.5)/32
    local a = max(0, 1 - sqrt(dx*dx + dy*dy))
    return 1, 1, 1, a*a
  end)
  glowImg = g.newImage(gd)
  grassImg = g.newImage('sprites/cesped.png')
  grassImg:setWrap('repeat', 'repeat')
  local TILE = 12
  local gw = grassImg:getWidth()
  grassQ = g.newQuad(0, 0, (2*HL + 12)/TILE*gw, (2*HW + 12)/TILE*gw, gw, gw)
  R.grassK = TILE/gw
  -- grada con público, vallas y banquillos (imágenes generadas; si faltan se dibuja lo de antes)
  local function img(n, wrap)
    if not love.filesystem.getInfo(n) then return nil end
    local i = g.newImage(n, {mipmaps=true})
    i:setFilter('linear', 'linear')
    if wrap then i:setWrap('repeat', 'clamp') end
    return i
  end
  standImg = img('sprites/grada.jpg', true)
  adsImg = img('sprites/vallas.png')
  benchImg = img('sprites/banquillo.png')
  if adsImg then
    adQ = {}
    for i = 1, floor(adsImg:getHeight()/72) do adQ[i] = g.newQuad(0, (i - 1)*72 + 1, 320, 70, adsImg:getDimensions()) end
  end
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
  R.setView(W, H, true)
end
-- tamaño del lienzo del partido (lo fija main.lua según la forma de la pantalla)
function R.setView(w, h, force)
  if not force and abs(w - W) < .5 and abs(h - H) < .5 then return end
  W, H = w, h
  local verts = {{W/2, H/2, 0, 0, 1, 1, 1, 0}}
  for i = 0, 48 do
    local a = i/48*math.pi*2
    verts[#verts+1] = {W/2 + cos(a)*W*.78, H/2 + sin(a)*H*.95, 0, 0, 0, 0, 0, .4}
  end
  vignette = g.newMesh(verts, 'fan')
end

---------------------------------------------------------------- campo
local GR1, GR2 = {.25, .56, .24}, {.21, .49, .21}
local cond = {}             -- ambiente del partido: noche, lluvia
function R.setCond(c) cond = c or {} end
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
  local bounce = m.phase == 'goal' and abs(sin(m.phaseT*14))*.3 or 0
  if standImg then
    -- gradas: la imagen se repite a lo largo; 14 m de fondo. Arriba y abajo de frente, a los lados girada hacia el campo
    local k = 14/standImg:getHeight()
    local iw, ih = standImg:getDimensions()
    local nl = cond.night and .78 or 1
    g.setColor(nl, nl, nl)
    local qs = g.newQuad(0, 0, (2*HL + 30)/k, ih, iw, ih)
    g.draw(standImg, qs, -HL - 15, -HW - 23 - bounce, 0, k, k)
    g.draw(standImg, qs, HL + 15, HW + 23 + bounce, math.pi, k, k)
    local qe = g.newQuad(120, 0, (2*HW + 46)/k, ih, iw, ih)
    g.draw(standImg, qe, HL + 22 + bounce, -HW - 23, math.pi/2, k, k)
    g.draw(standImg, qe, -HL - 8 + bounce, -HW - 23, math.pi/2, k, k)
    -- pasillo oscuro entre la grada y las vallas
    g.setColor(.07, .08, .11)
    g.rectangle('fill', -HL - 8, -HW - 9, 2*HL + 16, 2*HW + 18)
  else
    g.setColor(.12, .13, .18)
    for r = 0, 13 do
      g.rectangle('fill', -HL - 14, HW + 8.7 + r, 2*HL + 28, .45)
      g.rectangle('fill', -HL - 14, -HW - 9.3 - r, 2*HL + 28, .45)
    end
    g.setColor(1, 1, 1)
    g.draw(crowd, bounce, 0)
  end
  -- césped
  g.setColor(.2, .5, .23)
  g.rectangle('fill', -HL - 6, -HW - 6, 2*HL + 12, 2*HW + 12)
  local band = 2*HL/16
  for i = -1, 16 do
    g.setColor(i % 2 == 0 and GR1 or GR2)
    g.rectangle('fill', -HL + i*band, -HW - 6, band, 2*HW + 12)
  end
  for i = 0, 9 do
    if i % 2 == 0 then g.setColor(0, 0, 0, .05); g.rectangle('fill', -HL, -HW + i*2*HW/10, 2*HL, 2*HW/10) end
  end
  g.setColor(1, 1, 1)
  g.draw(grassImg, grassQ, -HL - 6, -HW - 6, 0, R.grassK, R.grassK)
  -- desgaste: bocas de gol, puntos de penalti, centro y bandas, más manchas de riego
  local ww, wh = wearImg:getDimensions()
  g.setColor(1, 1, 1, cond.rain and .7 or 1)
  g.draw(wearImg, -HL, -HW, 0, 2*HL/ww, 2*HW/wh)
  -- vallas
  g.setColor(.04, .05, .08)
  g.rectangle('fill', -HL - 6, HW + 5.5, 2*HL + 12, 1.3)
  g.rectangle('fill', -HL - 6, -HW - 6.8, 2*HL + 12, 1.3)
  g.rectangle('fill', HL + 5.5, -HW - 6, 1.3, 2*HW + 12)
  g.rectangle('fill', -HL - 6.8, -HW - 6, 1.3, 2*HW + 12)
  if adsImg then
    -- vallas luminosas: carteles de 6,6 m seguidos; un parpadeo suave
    local bw, bh = 6.6, 1.5
    local kx, ky = bw/320, bh/70
    local tt = love.timer.getTime()
    local n = 0
    local function board(x, y, r)
      n = n + 1
      local pl = (cond.night and .96 or .9) + .04*sin(tt*1.7 + n)
      g.setColor(pl, pl, pl)
      g.draw(adsImg, adQ[(n*3 + floor(tt/9)) % #adQ + 1], x, y, r, kx, ky)
    end
    for i = -8, 7 do
      board(-HL - 5 + (i + 8)*bw + .4, -HW - 5.5, math.pi)                -- banda izquierda (se lee desde el campo)
      board(-HL - 5 + (i + 9)*bw + .4 - bw, HW + 5.5, 0)
    end
    for i = -6, 5 do
      board(HL + 7, i*bw, math.pi/2)                                       -- fondos
      board(-HL - 5.5, i*bw, math.pi/2)
    end
  end
  if benchImg then
    local k = 9/benchImg:getWidth()
    g.setColor(1, 1, 1)
    for _, x in ipairs{-16, 7} do g.draw(benchImg, x, -HW - 4.5, 0, k, k) end
  end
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
  if adsImg then return end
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
local function drawGoal(side, bulge)
  local gx, d = side*HL, side*2.2*(1 + (bulge or 0))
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

local function layer(name, q, x, y, sx, sc)
  local l = LAYER[name]
  shader:send('sel', l[2])
  g.draw(JUG[l[1]], q, x, y, 0, sx*TEXK, sc*TEXK, ANCX/TEXK, ANCY/TEXK)
end

function R.spriteShadow(x, y, k, dir, frame, flip, alpha, kw)
  local sc = S*A/PXM*k
  g.setShader(shader)
  g.setColor(0, 0, 0, .34*(alpha or 1))
  layer('shadow', quads[dir][frame], x, y, (flip and -sc or sc)*(kw or 1), sc)
  g.setShader()
end

-- dibuja un futbolista con los pies en (x, y) de pantalla
function R.sprite(x, y, k, kit, dir, frame, skin, hair, gk, flip, alpha, kw, look, num)
  local q = quads[dir][frame]
  local sc = S*A/PXM*k
  local sx = (flip and -sc or sc)*(kw or 1)
  alpha = alpha or 1
  g.setShader(shader)
  g.setColor(0, 0, 0, .6*alpha); layer('outline', q, x, y, sx, sc)
  local pat = PATS[kit.pattern] and kit.pattern or 'solid'
  local function put(name, c) g.setColor(c[1], c[2], c[3], alpha); layer(name, q, x, y, sx, sc) end
  put('boots', BOOTS); put('socks', kit.socks or kit.shirt); put('skin', skin); put('shorts', kit.shorts)
  put('shirt', kit.shirt); put('shirt2_' .. pat, kit.second); put('hands', gk and GLOVES or skin)
  if look and JUG[9] then
    put('hair', look.bald and {skin[1]*.97, skin[2]*.95, skin[3]*.94} or hair)
    if look.beard then local c = look.bald and {.2, .15, .12} or hair; put('beard', {c[1]*.55 + skin[1]*.3, c[2]*.55 + skin[2]*.3, c[3]*.55 + skin[3]*.3}) end
    if look.fade and JUG[10] and not look.bald then put('fade', {skin[1]*.86 + hair[1]*.1, skin[2]*.84 + hair[2]*.1, skin[3]*.83 + hair[3]*.1}) end
    if look.style and JUG[LAYER[look.style][1]] then put(look.style, hair) end
    if look.band then put('band', look.bandCol or WHITE3) end
  else put('hair', hair) end
  -- dorsal en la espalda, con la perspectiva de la pose
  local dz = num and okD and DORSAL[dir + 1] and DORSAL[dir + 1][frame + 1]
  if dz and dz[7] > .22 and curFonts then
    g.setShader()
    local f = curFonts[16]
    local s = .43/f:getHeight()*sc                           -- 0,31 m de alto
    local fx = (flip and -1 or 1)*(kw or 1)
    local sh, lum = kit.shirt, 0
    lum = sh[1]*.3 + sh[2]*.59 + sh[3]*.11
    local c2 = kit.second or WHITE3
    local l2 = c2[1]*.3 + c2[2]*.59 + c2[3]*.11
    if kit.pattern ~= 'solid' or abs(l2 - lum) < .45 then c2 = lum > .55 and DARK3 or WHITE3 end
    local tw2 = f:getWidth(num)
    local st = s*1.5                                          -- algo menos aplastado que la perspectiva real, para que se lea
    numT:setMatrix(dz[3]*s*fx, dz[5]*st*fx, 0, x + dz[1]*sc*fx,  dz[4]*s, dz[6]*st, 0, y + (dz[2] + 1.5)*sc,  0, 0, 1, 0,  0, 0, 0, 1)
    g.push(); g.applyTransform(numT)
    g.setFont(f); g.setColor(c2[1], c2[2], c2[3], alpha*min(1, (dz[7] - .22)*4))
    g.print(num, -tw2/2, -f:getHeight()/2)
    g.print(num, -tw2/2 + .6, -f:getHeight()/2)
    g.pop()
    g.setShader(shader)
  end
  g.setBlendMode('add')
  g.setColor(1, 1, 1, .4*alpha); layer('spec', q, x, y, sx, sc)
  g.setBlendMode('alpha')
  g.setShader()
end

-- dirección de pantalla (0 = arriba, sentido horario) a partir de la dirección en el mundo
local function dirOf(fx, fy)
  local a = atan2(fy, fx)        -- 0 = +x = arriba en pantalla; +y = derecha
  return floor(a/(math.pi/4) + .5) % 8
end
R.dirOf = dirOf

-- decide dirección y pose de un jugador (con histéresis para que no tiemble al girar)
local function poseOf(m, p)
  -- el cuerpo gira con suavidad hacia donde mira, no de golpe
  local ta = atan2(p.fy, p.fx)
  local dt = love.timer.getDelta()
  if not p.da then p.da = ta end
  local da = (ta - p.da + math.pi) % (2*math.pi) - math.pi
  local stepA = 13*dt
  if abs(da) <= stepA or p.slide > 0 or p.dive > 0 then p.da = ta else p.da = p.da + (da > 0 and stepA or -stepA) end
  local a = p.da
  local d = p.dd or floor(a/(math.pi/4) + .5) % 8
  local diff = (a - d*math.pi/4 + math.pi) % (2*math.pi) - math.pi
  if abs(diff) > math.pi/8*1.35 then d = floor(a/(math.pi/4) + .5) % 8 end
  p.dd = d
  local frame, flip, lift = F_IDLE, false, 0
  local b = m.ball
  local sp2 = p.vx*p.vx + p.vy*p.vy
  -- los gestos van en varios tiempos: arranque, golpe y final (3.19)
  if p.slide > 0 then
    p.aSl = p.aSl or p.slide                                   -- lo que dura esta entrada
    frame = (p.aSl - p.slide < .07) and 56 or F_SLIDE          -- se deja caer y luego resbala
    p.aFrom = 'slide'
  elseif p.dive > 0 then
    local t = .55 - p.dive
    local hi = p.diveKind == 'high'
    local lo = p.diveKind == 'low'
    if t < .08 then frame = 57                                 -- impulso
    elseif t < .17 then frame = hi and 86 or 85                -- despega: a media altura o hacia arriba
    elseif p.dive < .1 then frame = (b.owner == p) and 135 or 58      -- cae de costado (abrazado al balón si la ha blocado)
    elseif hi and p.dive < .2 then frame = F_DIVE              -- de la estirada alta baja ya tendido
    elseif hi then frame = t < .3 and 133 or 43                -- arriba del todo, a mano cambiada
    else frame = lo and 132 or F_DIVE end                      -- a ras de suelo o a media altura
    if p.team.dir > 0 then d = 0; flip = p.vy < 0 else d = 4; flip = p.vy > 0 end
    p.aD, p.aFl = d, flip
    lift = sin(min(1, t/.55)*math.pi)*(hi and .75 or (lo and .16 or .5))*S*KZ
    p.aFrom = 'dive'
  elseif (p.bikeA or 0) > 0 then
    frame = 41; lift = sin(min(1, (.6 - p.bikeA)/.6)*math.pi)*.55*S*KZ
  elseif (p.planchaA or 0) > 0 then
    frame = 42; lift = sin(min(1, (.5 - p.planchaA)/.5)*math.pi)*.25*S*KZ
  elseif (p.volleyA or 0) > 0 then
    frame = 40; lift = sin(min(1, (.4 - p.volleyA)/.4)*math.pi)*.25*S*KZ
  elseif (p.smotherA or 0) > 0 then frame = 44
  elseif p.down > 0 then
    p.aSl = nil
    if (p.tumbleA or 0) > 0 then frame = p.tumbleA > .22 and 95 or 50          -- tropieza y rueda
    elseif p.aFrom == 'dive' then
      -- tras la estirada sigue tendido de costado y luego se incorpora
      if b.owner == p then                                     -- la tiene: abrazado en el suelo y se levanta con ella
        if p.down > .3 then frame = 135; d, flip = p.aD or d, p.aFl else frame = 136 end
      elseif p.down > .27 then frame = 58; d, flip = p.aD or d, p.aFl
      elseif p.down > .13 then frame = 33                      -- rodilla en tierra
      else frame = 87; d, flip = p.aD or d, p.aFl end          -- y se incorpora apoyado en un brazo
    elseif p.aFrom == 'slide' then frame = p.down > .2 and F_SLIDE or 33
    else frame = p.down < .16 and 33 or (p.down < .36 and 127 or F_DOWN) end    -- tendido, se sienta y rodilla en tierra
  elseif m.phase == 'goal' and p.celebK then
    frame = p.celebK == 'knees' and 46 or 47
    if p.celebK == 'plane' then lift = abs(sin(m.phaseT*11))*.12*S*KZ end
  elseif (p.catchA or 0) > 0 and b.owner == p then
    if p.catchHi then
      frame = p.catchA > .2 and 89 or 34                       -- atrapa por alto y baja con el balón al pecho
      lift = p.catchA > .2 and sin((.55 - p.catchA)/.35*math.pi)*.4*S*KZ or 0
    elseif p.catchLow then frame = p.catchA > .3 and 137 or 136      -- raso: se dobla a recogerlo y se incorpora
    else frame = 45 end
  elseif (p.protestT or 0) > 0 and m.phase == 'foul' and m.phaseT > .5 then frame = 51
  elseif (p.feintA or 0) > 0 and p.feintK and b.owner == p then
    if p.feintK == 'step' then frame = p.feintA > .1 and 49 or 60
    elseif p.feintK == 'spin' then d = (d + floor((.28 - p.feintA)/.28*8)) % 8; frame = F_JOG + 2
    else frame = 60 end                                        -- recorte seco: se clava y sale hacia el otro lado
  elseif p.cardA then frame = 39
  elseif p.gk and (p.punchA or 0) > 0 then
    frame = 37
    lift = sin(min(1, (.32 - p.punchA)/.32)*math.pi)*.5*S*KZ
  elseif p.gk and (p.footA or 0) > 0 then
    frame = 134                                                -- parada con el pie
    if p.team.dir > 0 then d = 0; flip = (p.footS or 1) < 0 else d = 4; flip = (p.footS or 1) > 0 end
  elseif (p.pokeA or 0) > 0 then frame = p.pokeA > .1 and 36 or 126
  elseif (p.headA or 0) > 0 then
    frame = p.headA > .33 and 94 or (p.headA > .2 and F_JUMP or 61)      -- se agacha, sube y da el latigazo
    lift = sin(min(1, (.4 - p.headA)/.4)*math.pi)*.55*S*KZ
  elseif (p.kickA or 0) > 0 and b.thrown and b.lastP == p then frame = 59      -- saque de banda: suelta el balón
  elseif (p.kickA or 0) > 0 then
    if p.kickA > .3 then p.aCross = b.lastP == p and b.vz > 6 end           -- centro o balón largo
    if p.gk and p.aHeld and m.t - p.aHeld < 1 and (p.passA or 0) > 0 then frame = 124             -- el portero saca con la mano
    elseif p.gk and p.aHeld and m.t - p.aHeld < 1 then frame = p.kickA > .12 and 138 or 55          -- saque de volea
    elseif (p.passA or 0) > 0 then frame = p.kickA > .1 and 30 or 90
    elseif p.kickA > .2 and p.aCross then frame = 91
    elseif p.kickA > .2 then frame = F_STRIKE
    else
      frame = 55                                               -- final del chut: la pierna sigue arriba y da un saltito
      lift = sin((.2 - p.kickA)/.2*math.pi)*.1*S*KZ
    end
  elseif p.gk and b.owner == p and b.hold and not (m.rs and m.rs.kind == 'throw') and sp2 < 9 then
    p.aHold0 = (p.aHeld and m.t - p.aHeld < .2) and p.aHold0 or m.t
    frame = (m.phase == 'play' and m.t - p.aHold0 > .3) and 141 or 34; p.aHeld = m.t      -- con el balón, manda subir al equipo
  elseif (p.shield or 0) > 0 and b.owner == p then frame = 35
  elseif (p.trapA or 0) > 0 and b.owner == p and (sp2 < 30 or p.trapK) then frame = p.trapK == 'chest' and 52 or (p.trapK == 'thigh' and 53 or 32)
  elseif p.team.charge and p.team.charge > .26 and p.team.ctrl == p then frame = F_WINDUP
  elseif m.phase == 'restart' and m.rs and m.rs.ready and m.rs.kind == 'throw' and m.rs.taker == p then frame = F_THROW
  elseif p.gk and m.phase == 'goal' and p.team ~= m.scorer and sp2 < 3 then frame = 140       -- batido, de rodillas
  elseif p.gk and m.phase == 'restart' and m.rs and m.rs.taker and m.rs.taker.team ~= p.team and (m.rs.kind == 'freekick' or m.rs.kind == 'corner') and sp2 < 3
    and floor(love.timer.getTime()*.9) % 3 ~= 0 then frame = 139                 -- ordena la barrera y los marcajes
  elseif ((p.rueT or 0) > 0 or (m.phase == 'goal' and p.team ~= m.scorer and p.idx % 3 == 1 and m.phaseT > .5)) and sp2 < 3 then frame = 31
  elseif m.phase == 'goal' and p.team ~= m.scorer and not p.ref and m.phaseT > .7 and sp2 < 3 then frame = 48       -- cabizbajos
  elseif (p.askA or 0) > 0 and m.phase == 'play' then frame = 54
  elseif m.phase == 'goal' and p.team == m.scorer and not p.gk and sp2 < 4 then
    -- celebran saltando: brazos arriba, un puño y otro, o puño al aire los que están lejos
    local k = floor(m.phaseT*3 + p.idx*.5) % 2
    frame = p.idx % 3 == 0 and (k == 0 and 125 or F_CELEB) or (k == 0 and F_CELEB or 123)
    lift = abs(sin(m.phaseT*9 + p.idx))*.35*S*KZ
  elseif sp2 > .6 then
    -- trote o carrera según lo rápido que vaya para lo que él da
    local r = sqrt(sp2)/(p.base or 9)
    if p.sprint then if r < .5 then p.sprint = false end elseif r > .64 then p.sprint = true end
    local cyc = (p.anim*2.2/12) % 1
    -- defensa perfilado: cerca del que lleva el balón y sin correr, pasos laterales mirándole
    local jk = false
    if not p.sprint and sp2 < (p.jd and 27 or 18) and m.phase == 'play' and not p.ref and ((b.owner and b.owner.team ~= p.team) or (p.gk and b.owner ~= p)) then
      local bx, by = b.x - p.x, b.y - p.y
      local bd2 = bx*bx + by*by
      -- solo si se mueve de lado o hacia atrás; si va de frente a por el balón, corre (3.26: antes patinaba al perseguir)
      local toward = (bx*p.vx + by*p.vy) > .6*sqrt(bd2*sp2)
      if (bd2 < (p.jd and 72 or 46) or (p.gk and bd2 < 40*40)) and bd2 > .5 and not (toward and not p.gk) then
        jk = true
        local ba = atan2(by, bx)
        local jd = p.jd or floor(ba/(math.pi/4) + .5) % 8
        local df = (ba - jd*math.pi/4 + math.pi) % (2*math.pi) - math.pi
        if abs(df) > math.pi/8*1.35 then jd = floor(ba/(math.pi/4) + .5) % 8 end
        p.jd = jd; d = jd
      end
    end
    if not jk then p.jd = nil end
    local tv2 = (p.tvx or 0)^2 + (p.tvy or 0)^2
    local dot = (p.tvx or 0)*p.vx + (p.tvy or 0)*p.vy
    if jk and p.gk then frame = 128 + floor(cyc*6) % 4            -- el portero, paso lateral en cuatro tiempos
    elseif jk then frame = 62 + floor(cyc*4) % 2
    elseif sp2 > 22 and tv2 > 9 and dot < -.35*sqrt(sp2*tv2) and b.owner ~= p then frame = 92        -- frenazo: quiere ir hacia atrás
    elseif sp2 < 11 and tv2 > 42 and dot > 0 and not p.sprint and b.owner ~= p then frame = 93         -- arrancada
    elseif p.sprint then local i = floor(cyc*16) % 16; frame = i < 12 and F_RUN + i or 84 + i          -- 16 fotogramas: 1-12 y 96-99
    elseif r < .3 and b.owner ~= p then frame = 112 + floor(cyc*1.5*8) % 8                             -- andando
    else local i = floor(cyc*12) % 12; frame = i < 8 and F_JOG + i or 92 + i end                       -- 12 fotogramas: 13-20 y 100-103
  else
    -- parado: en guardia si el balón anda cerca (y siempre el portero); si no, de pie
    local near = (b.x - p.x)^2 + (b.y - p.y)^2 < 18*18
    local far = (b.x - p.x)^2 + (b.y - p.y)^2 > 48*48        -- con el balón en el otro campo el portero se relaja
    if m.phase == 'play' and not p.ref and ((p.gk and not far) or (near and m.poss ~= p.team)) then
      frame = floor(love.timer.getTime()*2.6 + p.idx*.7) % 2 == 0 and F_READY or 122      -- en guardia, botando sobre las puntas
      -- el portero se arma cuando el rival tiene el balón a tiro
      if p.gk and b.owner and b.owner.team ~= p.team and (b.x - p.x)^2 + (b.y - p.y)^2 < 26*26 then frame = 88 end
    elseif not p.ref then
      -- parado sin más: cambia el peso de pierna de vez en cuando, y con el juego parado alguno pone los brazos en jarras
      local t = (love.timer.getTime()*.22 + p.idx*.37) % 1
      if t > .82 and m.phase ~= 'play' then frame = 121 elseif t > .55 then frame = 120 end
    end
  end
  if p.slide <= 0 and p.dive <= 0 and p.down <= 0 then p.aFrom, p.aSl = nil, nil end
  if (frame <= 20 or (frame >= 96 and frame <= 103)) and d == p.dd then
    -- parado, carrera y trote tienen también las medias direcciones (poses 64-84): el giro va en 16 pasos
    local q = math.pi/8
    local d16 = p.d16 or floor(a/q + .5) % 16
    local df = (a - d16*q + math.pi) % (2*math.pi) - math.pi
    if abs(df) > q/2*1.3 then d16 = floor(a/q + .5) % 16 end
    p.d16 = d16
    d = floor(d16/2)
    if d16 % 2 == 1 then frame = frame + (frame <= 20 and 64 or 8) end
  else p.d16 = nil end
  return d, frame, flip, lift
end

local function drawPlayer(m, p, ctrlOf)
  local x, y = P(p.x, p.y, 0)
  if x < -90 or x > W + 90 or y < -90 or y > H + 90 then return end
  local kit = p.gk and p.team.gkit or p.team.kit
  if ctrlOf then
    local c = ctrlOf == 1 and R.P1 or R.P2
    local pulse = .75 + .25*sin(love.timer.getTime()*8)
    local rx, ry = .62*S*A, .62*S*A*KY*.55
    g.setColor(c[1], c[2], c[3], .28*pulse)
    g.ellipse('fill', x, y, rx, ry)
    g.setColor(c[1], c[2], c[3], .95)
    g.setLineWidth(2.5)
    g.ellipse('line', x, y, rx, ry)
    local sx, sy = p.fy, -p.fx*KY
    local l = sqrt(sx*sx + sy*sy) + 1e-6
    sx, sy = sx/l, sy/l
    local ax, ay = x + sx*(rx + 6), y + sy*(ry + 6)
    g.polygon('fill', ax + sx*8, ay + sy*8, ax - sy*5, ay + sx*5, ax + sy*5, ay - sx*5)
  end
  if p.team.aimMate == p and p.team.human and not m.demo then
    -- a este compañero iría tu pase
    local c = p.team.id == 1 and R.P1 or R.P2
    local rx, ry = .5*S*A, .5*S*A*KY*.55
    g.setColor(c[1], c[2], c[3], .16); g.ellipse('fill', x, y, rx, ry)
    g.setColor(1, 1, 1, .75); g.setLineWidth(2)
    g.push(); g.translate(x, y); g.scale(1, ry/rx)
    for k = 0, 5 do
      local a0 = k*math.pi/3 + love.timer.getTime()*1.5
      g.arc('line', 'open', 0, 0, rx, a0, a0 + .55)
    end
    g.pop()
  end
  local d, frame, flip, lift = p.dr[1], p.dr[2], p.dr[3], p.dr[4]
  local lean = p.lean or 0
  if abs(lean) > .01 and frame >= F_RUN and frame < F_WINDUP then
    g.push(); g.translate(x, y); g.rotate(lean); g.translate(-x, -y)
    R.sprite(x, y - lift, p.hs or 1, kit, d, frame, p.skin, p.hair, p.gk, flip, nil, p.ws, p.look, p.num and tostring(p.num))
    g.pop()
  else
    R.sprite(x, y - lift, p.hs or 1, kit, d, frame, p.skin, p.hair, p.gk, flip, nil, p.ws, p.look, p.num and tostring(p.num))
  end
  if p.cardA then
    -- la tarjeta, en la mano levantada
    local cy = y - 2.42*S*A*KZ*(p.hs or 1)
    if p.cardA == 'yellow' then g.setColor(1, .86, .1) else g.setColor(.92, .12, .12) end
    g.rectangle('fill', x - 6, cy - 9, 12, 17, 2)
    g.setColor(0, 0, 0, .7); g.setLineWidth(1.5); g.rectangle('line', x - 6, cy - 9, 12, 17, 2)
  end
  if (ctrlOf or m.ball.owner == p) and p.name and curFonts and m.phase ~= 'goal' then
    -- nombre del jugador (el que controlas y el que lleva el balón)
    local f = curFonts[17]
    local sc = 17/f:getHeight()
    local w = f:getWidth(p.name)*sc
    local ny = y + 9
    g.setColor(0, 0, 0, .5); g.rectangle('fill', x - w/2 - 6, ny, w + 12, 19, 6)
    g.setFont(f)
    if ctrlOf then local c = ctrlOf == 1 and R.P1 or R.P2; g.setColor(c[1]*.6 + .4, c[2]*.6 + .4, c[3]*.6 + .4) else g.setColor(1, 1, 1, .9) end
    g.print(p.name, x - w/2, ny + 1, 0, sc, sc)
    if ctrlOf and p.sta then
      -- barrita de fuelle
      local bw = 34
      g.setColor(0, 0, 0, .55); g.rectangle('fill', x - bw/2 - 1, ny + 21, bw + 2, 6, 3)
      local s = p.sta*(1 - .25*(p.tired or 0))
      g.setColor(1 - s*.8, .35 + s*.55, .25); g.rectangle('fill', x - bw/2, ny + 22, bw*s, 4, 2)
    end
  end
  if ctrlOf then
    local c = ctrlOf == 1 and R.P1 or R.P2
    local hy = y - 2*S*A*KZ - 12 - lift
    g.setColor(0, 0, 0, .5)
    g.polygon('fill', x - 8, hy - 6, x + 8, hy - 6, x, hy + 6)
    g.setColor(c[1], c[2], c[3], 1)
    g.polygon('fill', x - 6, hy - 5, x + 6, hy - 5, x, hy + 4)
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

local ballAng = 0
local function drawBall(b)
  local x, y = P(b.x, b.y, b.z + .2)
  local r = .24*S*1.3*(1 + b.z*.05)
  if #trail > 1 then
    for i = 2, #trail do
      local a, c = trail[i - 1], trail[i]
      local ax, ay = P(a[1], a[2], a[3] + .2); local cx, cy = P(c[1], c[2], c[3] + .2)
      g.setColor(1, 1, 1, .28*i/#trail)
      g.setLineWidth(r*1.5*i/#trail)
      g.line(ax, ay, cx, cy)
    end
  end
  local sx, sy = b.vy, -b.vx*KY
  if sx*sx + sy*sy > .2 then ballAng = atan2(sx, -sy) end
  local f = floor((b.rot or 0)/(2*math.pi)*16) % 16
  local k = 2*r/48
  g.setColor(OL); g.circle('fill', x, y, r + 1.2)
  g.setColor(1, 1, 1)
  g.draw(ballImg, ballQ[f], x, y, ballAng, k, k, 24, 24)
  g.draw(ballLight, ballLQ[1], x, y, 0, k, k, 24, 24)
  g.setBlendMode('add'); g.draw(ballLight, ballLQ[2], x, y, 0, k, k, 24, 24); g.setBlendMode('alpha')
end

function R.updateTrail(b)
  local sp = sqrt(b.vx*b.vx + b.vy*b.vy)
  if not b.owner and sp > 19 then
    trail[#trail+1] = {b.x, b.y, b.z}
    if #trail > 7 then table.remove(trail, 1) end
  elseif #trail > 0 then table.remove(trail, 1) end
end

---------------------------------------------------------------- partículas: hierba y confeti
local rndf = love.math.random
local function bits(x, y, n, sp)
  for _ = 1, n do
    local a = rndf()*math.pi*2
    local v = sp*(.3 + rndf()*.7)
    parts[#parts+1] = {x=x, y=y, z=.05, vx=cos(a)*v, vy=sin(a)*v, vz=1.5 + rndf()*2.5, life=.5 + rndf()*.3, g=.45 + rndf()*.3}
  end
end

function R.update(m, dt)
  for _, p in ipairs(m.all) do
    if p.slide > 0 and rndf() < dt*40 then bits(p.x + p.fx*.5, p.y + p.fy*.5, 1, 3) end
  end
  for _, e in ipairs(m.events) do
    if e[1] == 'shot' or e[1] == 'tackle' then bits(m.ball.x, m.ball.y, 7, 4)
    elseif e[1] == 'bounce' then bits(m.ball.x, m.ball.y, 3, 2)
    elseif e[1] == 'goal' then
      local kit = m.teams[e[2]].kit
      for _ = 1, 130 do
        local c = rndf() < .5 and kit.shirt or (rndf() < .5 and kit.second or {1, .85, .2})
        confetti[#confetti+1] = {x=rndf()*W, y=-20 - rndf()*300, vx=(rndf() - .5)*60, vy=140 + rndf()*160, r=rndf()*6, vr=(rndf() - .5)*10,
          c=c, life=3.2, w=6 + rndf()*6}
      end
    end
  end
  for i = #parts, 1, -1 do
    local q = parts[i]
    q.life = q.life - dt
    q.vz = q.vz - 11*dt
    q.x, q.y, q.z = q.x + q.vx*dt, q.y + q.vy*dt, max(0, q.z + q.vz*dt)
    if q.life <= 0 then table.remove(parts, i) end
  end
  for i = #confetti, 1, -1 do
    local q = confetti[i]
    q.life = q.life - dt
    q.x, q.y, q.r = q.x + q.vx*dt + sin(q.r)*30*dt, q.y + q.vy*dt, q.r + q.vr*dt
    if q.life <= 0 or q.y > H + 20 then table.remove(confetti, i) end
  end
end
function R.clearFx() parts, confetti = {}, {} end

---------------------------------------------------------------- escena
local items = {}
function R.liftUnit() return S*KZ end
-- zoom de la cámara: 1 es lo normal
function R.setZoom(z) S = 21*(z or 1); R.S = S end

function R.drawMatch(m, fonts, ctrl1, ctrl2)
  -- se vuelve a acotar al dibujar: la pantalla puede haber girado, o la repetición venir de otra forma de pantalla
  camX, camY = R.camClamp(m.camX or 0, m.camY or 0)
  curFonts = fonts
  local shx, shy = 0, 0
  if m.shake > 0 then shx, shy = (love.math.random() - .5)*m.shake*16, (love.math.random() - .5)*m.shake*16 end
  g.push()
  g.translate(shx, shy)
  drawPitch(m, fonts)
  -- sombras de todos antes que los cuerpos
  for _, p in ipairs(m.everyone or m.all) do
    local d, f, fl, lift
    if m.net and p.nd then d, f, fl, lift = p.nd[1], p.nd[2], p.nd[3], p.nd[4]      -- en red, la postura viene de la otra consola
    else d, f, fl, lift = poseOf(m, p) end
    p.dr = p.dr or {}
    p.dr[1], p.dr[2], p.dr[3], p.dr[4] = d, f, fl, lift
    local x, y = P(p.x, p.y, 0)
    if x > -90 and x < W + 90 and y > -90 and y < H + 90 and not p.off then
      if cond.night then
        -- de noche, los focos dan varias sombras más tenues
        R.spriteShadow(x + lift*.5, y - lift*.2, p.hs or 1, d, f, fl, 1.25, p.ws)
        R.spriteShadow(x - lift*.5, y - lift*.2, p.hs or 1, d, f, not fl, 1.0, p.ws)
      else R.spriteShadow(x + lift*.5, y - lift*.2, p.hs or 1, d, f, fl, cond.rain and .6 or nil, p.ws) end
    end
  end
  drawBallShadow(m.ball)
  if cond.night then
    -- noche (3.20): se oscurece el campo con sus sombras, pero no a los jugadores, que quedan iluminados por los focos
    g.setBlendMode('multiply', 'premultiplied')
    g.setColor(.4, .5, .66)
    g.rectangle('fill', -40, -40, W + 80, H + 80)
    -- focos: grandes charcos de luz cálida sobre el césped
    g.setBlendMode('add')
    for _, s in ipairs{-1, 0, 1} do
      for _, t in ipairs{-1, 1} do
        local x, y = P(s*HL*.62, t*HW*.5, 0)
        g.setColor(1, .95, .78, .13)
        g.draw(glowImg, x, y, 0, S*1.9, S*1.3, 32, 32)
      end
    end
    g.setBlendMode('alpha')
  end
  for i = #items, 1, -1 do items[i] = nil end
  for _, p in ipairs(m.everyone or m.all) do if not p.off then items[#items+1] = {-p.x, 'p', p} end end
  items[#items+1] = {-m.ball.x + .05, 'b'}
  items[#items+1] = {-HL - .01, 'g', 1}
  items[#items+1] = {HL + .01, 'g', -1}
  for _, sx in ipairs{-1, 1} do for _, sy in ipairs{-1, 1} do items[#items+1] = {-sx*HL, 'f', sx, sy} end end
  table.sort(items, function(a, c) return a[1] < c[1] end)
  local bulgeSide, bulge = 0, 0
  if m.phase == 'goal' and m.scorer then
    bulgeSide = m.scorer.dir
    bulge = .35*math.exp(-m.phaseT*2.2)*abs(sin(m.phaseT*16))
  end
  for _, q in ipairs(parts) do
    local x, y = P(q.x, q.y, q.z)
    g.setColor(.16, q.g, .14, min(1, q.life*4))
    g.rectangle('fill', x - 1.5, y - 1.5, 3, 3)
  end
  for _, it in ipairs(items) do
    if it[2] == 'p' then
      local p = it[3]
      drawPlayer(m, p, (p == ctrl1 and 1) or (p == ctrl2 and 2) or nil)
    elseif it[2] == 'b' then drawBall(m.ball)
    elseif it[2] == 'g' then drawGoal(it[3], it[3] == bulgeSide and bulge or 0)
    else drawFlag(it[3]*HL, it[4]*HW) end
  end
  g.pop()
  if cond.night or cond.rain then
    -- luz del ambiente: se oscurece y enfría todo lo del campo
    g.setBlendMode('multiply', 'premultiplied')
    -- de noche el césped ya se oscureció antes de dibujar a los jugadores: aquí solo un velo frío para unirlo todo
    if cond.night then g.setColor(.84, .88, 1) else g.setColor(.78, .83, .88) end
    g.rectangle('fill', 0, 0, W, H)
    g.setBlendMode('alpha')
  end
  if cond.rain then
    -- lluvia: salpicaduras en el suelo y trazos que caen (sin estado, según el reloj)
    local t = love.timer.getTime()
    for i = 1, 46 do
      local ph = t*1.7 + i*.371
      local k, fr = floor(ph), ph % 1
      local hx = (sin(k*12.9898 + i*78.233)*43758.5453) % 1
      local hy = (sin(k*39.346 + i*11.135)*24634.6345) % 1
      g.setColor(.85, .92, 1, .3*(1 - fr))
      g.setLineWidth(1.5)
      g.ellipse('line', hx*W, hy*H, 3 + fr*11, 1.5 + fr*5)
    end
    g.setLineWidth(1.6)
    for i = 1, 150 do
      local hx = (sin(i*12.9898)*43758.5453) % 1
      local sp = .9 + ((sin(i*4.123)*9631.77) % 1)*.6
      local y = ((t*sp*1.5 + (sin(i*7.77)*5113.3) % 1) % 1)*(H + 80) - 40
      local x = (hx*(W + 200) - 100) - y*.22
      g.setColor(.82, .9, 1, .2 + .16*((i*7) % 5)/5)
      g.line(x, y, x - 6, y + 27)
    end
  end
  g.setColor(1, 1, 1)
  g.draw(vignette)
  for _, q in ipairs(R.inReplay and {} or confetti) do
    g.setColor(q.c[1], q.c[2], q.c[3], min(1, q.life*2))
    g.push(); g.translate(q.x, q.y); g.rotate(q.r); g.rectangle('fill', -q.w/2, -q.w/4*abs(cos(q.r*2)) - 1, q.w, q.w/2*abs(cos(q.r*2)) + 2); g.pop()
  end
end

-- escudo: la imagen de escudos/<SIGLAS>.png si existe; si no, uno propio con los colores del club
local SHIELD = {-.5, -.55, .5, -.55, .5, .08, .34, .42, 0, .6, -.34, .42, -.5, .08}
function R.badge(x, y, h, team, font)
  if team.crest then
    local iw, ih = team.crest:getDimensions()
    local k = h*1.12/max(iw, ih)
    g.setColor(1, 1, 1); g.draw(team.crest, x, y, 0, k, k, iw/2, ih/2)
    return
  end
  local kit = team.home
  local w = h*.86
  local pts = {}
  for i = 1, #SHIELD, 2 do pts[i] = x + SHIELD[i]*w; pts[i + 1] = y + SHIELD[i + 1]*h*.87 end
  g.setColor(0, 0, 0, .35); g.push(); g.translate(1.5, 2.5); g.polygon('fill', pts); g.pop()
  local hh = h*.87
  local function bot(u)       -- borde inferior del escudo para una posición lateral u (-.5 .. .5)
    u = abs(u)
    if u >= .34 then return .08 + (.5 - u)/.16*.34 end
    return .42 + (.34 - u)/.34*.18
  end
  local function strip(u0, u1, v0)    -- franja vertical recortada a la forma del escudo
    local p2 = {x + u0*w, y + v0*hh, x + u1*w, y + v0*hh, x + u1*w, y + bot(u1)*hh}
    for _, bp in ipairs{.34, 0, -.34} do
      if bp > u0 and bp < u1 then p2[#p2+1] = x + bp*w; p2[#p2+1] = y + bot(bp)*hh end
    end
    p2[#p2+1] = x + u0*w; p2[#p2+1] = y + bot(u0)*hh
    if love.math.isConvex(p2) then g.polygon('fill', p2)
    else for _, t in ipairs(love.math.triangulate(p2)) do g.polygon('fill', t) end end
  end
  g.setColor(kit.shirt); strip(-.5, .5, -.55)
  g.setColor(kit.second)
  if kit.pattern == 'stripes' then
    strip(-.3, -.1, -.55); strip(.1, .3, -.55)
  elseif kit.pattern == 'band' then g.rectangle('fill', x - w/2, y - hh*.3, w, hh*.26)
  elseif kit.pattern == 'sash' then g.polygon('fill', x - w*.5, y - hh*.55, x - w*.2, y - hh*.55, x + w*.5, y - hh*.02, x + w*.5, y + hh*.08, x + w*.44, y + hh*.2, x - w*.5, y - hh*.3)
  else
    g.rectangle('fill', x - w/2, y - hh*.55, w, hh*.2)
    g.polygon('fill', x - w*.3, y - hh*.1, x, y + hh*.12, x + w*.3, y - hh*.1, x + w*.3, y + hh*.06, x, y + hh*.28, x - w*.3, y + hh*.06)
  end
  g.setColor(1, 1, 1, .15); strip(-.5, -.16, -.55)
  g.setLineJoin('bevel')
  g.setColor(OL); g.setLineWidth(max(1.5, h*.07)); g.polygon('line', pts)
end

function R.power(p, v, col, zone)
  local x, y = P(p.x, p.y, 0)
  y = y - 2.4*S*A*KZ - 22
  local w, h = 54, 9
  g.setColor(0, 0, 0, .55); g.rectangle('fill', x - w/2 - 2, y - 2, w + 4, h + 4, 5)
  local f = max(0, min(1, v))
  -- verde = colocado, rojo = fuerte
  local cut = require('match').PLACED
  if zone then
    -- falta directa: la zona buena de carga va marcada
    w = 90
    g.setColor(0, 0, 0, .55); g.rectangle('fill', x - w/2 - 2, y - 2, w + 4, h + 4, 5)
    g.setColor(.3, .9, .45, .45); g.rectangle('fill', x - w/2 + w*zone[1], y, w*(zone[2] - zone[1]), h)
    if f >= zone[1] and f <= zone[2] then g.setColor(.3, .95, .45) else g.setColor(1, .45, .2) end
    g.rectangle('fill', x - w/2, y, w*f, h, 4)
    return
  end
  if f < cut then g.setColor(.3, .9, .45) else g.setColor(1, .25 + .5*(1 - f), .2) end
  g.rectangle('fill', x - w/2, y, w*f, h, 4)
  g.setColor(1, 1, 1, .8); g.rectangle('fill', x - w/2 + w*cut - 1, y - 1, 2, h + 2)
end

return R
