-- FONDO: cielo y planos con paralaje construidos a partir de un tema (temas.lua) con piezas del kit.
-- Cada plano se dibuja una sola vez en lienzos (canvas) al cargar; en cada fotograma solo se pegan
-- y se añaden las luces que parpadean, el humo y la niebla.
local F = {}
local K = require 'kit'
local lg
local sin, cos, pi, abs, min, max, floor = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor
local hash = K.hash
local function lcg(seed) local s = seed; return function() s = (s*16807) % 2147483647; return s/2147483647 end end
local CW, PAD = 1024, 24
local INF = {x0=-1e9, x1=1e9, y0=-1e9, y1=1e9}

local function build(def)
  local r = lcg(def.seed)
  local items = {}
  local periodU = def.chunks*CW/def.scale
  local total = 0
  for _, m in ipairs(def.mix) do total = total + m[2] end
  local x = 0
  while x < periodU do
    local roll, kind = r()*total, def.mix[1][1]
    for _, m in ipairs(def.mix) do roll = roll - m[2]; if roll <= 0 then kind = m[1]; break end end
    local it = {kind=kind, seed=floor(r()*90000)+1, dy=r()*def.jitter, x=x}
    local step
    if kind == 'house' then it.w = 130+r()*170; it.h = def.h*(0.5+r()*0.65); step = 0.8+r()*0.18
    elseif kind == 'tower' then it.w = 72+r()*28; it.h = def.h*(1.2+r()*0.65); step = 0.9
    elseif kind == 'church' then it.w = 220+r()*80; it.h = def.h*(0.85+r()*0.3); step = 0.9
    elseif kind == 'domed' then it.w = 200+r()*60; it.h = def.h*(0.75+r()*0.25); step = 0.9
    elseif kind == 'palace' then it.w = 460+r()*160; it.h = def.h*(0.8+r()*0.2); step = 0.95
    else it.w = 130+r()*130; it.h = def.h*0.5; step = 0.55 end
    x = x + it.w*step
    items[#items+1] = it
  end
  return items, periodU
end

local function setK(ly) K.depth, K.shade, K.haze, K.lod, K.view = ly.depth, ly.shade, ly.haze, ly.lod, INF end
local function resetK() K.depth, K.shade, K.lod, K.lights, K.smokes = 0, 1, 1, nil, nil end

local function drawItems(ly, u0, u1, wrap)
  K.col('stone', 0.42); lg.rectangle('fill', u0-10, -50, u1-u0+20, 2000) -- masa de la ciudad bajo los tejados
  for _, it in ipairs(ly.items) do
    for sh = (wrap and -1 or 0), (wrap and 1 or 0) do
      local x = it.x + sh*ly.periodU
      if x + it.w + 90 > u0 and x - 90 < u1 then K[it.kind](x, it.dy, it.w, it.h, it.seed) end
    end
  end
end

local function bake(ly)
  local ok, err = pcall(function()
    ly.canvas = {}
    for k = 1, ly.chunks do
      local c
      local ok2 = pcall(function() c = lg.newCanvas(CW, ly.ch, {dpiscale=ly.dpi, msaa=4}) end)
      if not ok2 or not c then c = lg.newCanvas(CW, ly.ch, {dpiscale=ly.dpi}) end
      c:setFilter('linear', 'linear')
      ly.canvas[k] = c
    end
    -- primera pasada: solo para anotar dónde hay luces y chimeneas
    ly.lights, ly.smokes = {}, {}
    setK(ly); K.lights, K.smokes = ly.lights, ly.smokes
    lg.setCanvas(ly.canvas[1]); lg.clear(0, 0, 0, 0); lg.push(); lg.origin(); lg.scale(0.01)
    drawItems(ly, 0, ly.periodU, false)
    lg.pop(); lg.setCanvas()
    K.lights, K.smokes = false, nil
    for k = 1, ly.chunks do
      lg.setCanvas(ly.canvas[k]); lg.clear(0, 0, 0, 0)
      lg.push(); lg.origin()
      lg.translate(-(k-1)*CW, ly.ch-PAD); lg.scale(ly.scale)
      drawItems(ly, (k-1)*CW/ly.scale, k*CW/ly.scale, true)
      lg.pop(); lg.setCanvas()
    end
  end)
  resetK()
  if not ok then pcall(lg.setCanvas); ly.canvas = nil; ly.lights, ly.smokes = {}, {}; F.bakeError = err end
end

function F.init(theme)
  lg = love.graphics
  F.th = theme
  F.sky = K.gradient(theme.sky, 128)
  F.layers = {}
  for i, def in ipairs(theme.layers) do
    local ly = {}
    for k, v in pairs(def) do ly[k] = v end
    ly.items, ly.periodU = build(def)
    ly.periodPx = def.chunks*CW
    bake(ly)
    F.layers[i] = ly
  end
  local r = lcg(5)
  F.stars = {}
  for i = 1, 130 do F.stars[i] = {x=r(), y=r()*0.55, s=0.5+r()*1.2, p=r()*6} end
  F.clouds = {}
  for i = 1, 7 do F.clouds[i] = {x=r()*2200, y=120+r()*300, w=180+r()*260, h=10+r()*14, v=4+r()*8, k=r()} end
  F.ridge = {}
  for i = 0, 60 do
    F.ridge[i] = 60 + sin(i*0.31)*34 + sin(i*0.83+1)*22 + sin(i*1.9+2)*9 + r()*8
  end
  -- siluetas de primerísimo plano
  F.front = {}
  local x = 0
  while x < 2400 do
    local it = {x=x, w=50+r()*110, h=20+r()*50, k=r()}
    F.front[#F.front+1] = it
    x = x + it.w - 2
  end
end

local function drawLayer(ly, G, t)
  local W, cam = G.W, G.cam
  local base = ly.base - cam.y*ly.par*0.5
  local off = -((cam.x*ly.par) % ly.periodPx)
  setK(ly)
  K.col('stone', 0.42); lg.rectangle('fill', 0, base+PAD-1, W, 900)
  if ly.canvas then
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode('alpha', 'premultiplied')
    for rep = 0, 1 do
      for k = 1, ly.chunks do
        local x = off + rep*ly.periodPx + (k-1)*CW
        if x < W and x + CW > 0 then lg.draw(ly.canvas[k], x, base - ly.ch + PAD) end
      end
    end
    lg.setBlendMode('alpha')
  else
    -- sin lienzos: se dibuja directamente lo visible
    K.lights = false
    lg.push(); lg.translate(off, base); lg.scale(ly.scale)
    local u0 = -off/ly.scale
    drawItems(ly, u0, u0 + W/ly.scale, true)
    lg.pop()
  end
  resetK()
  -- luces que tiemblan y humo de las chimeneas
  local s = ly.scale
  lg.setBlendMode('add')
  for _, l in ipairs(ly.lights) do
    local x = l.x*s + off
    if x < -80 then x = x + ly.periodPx end
    if x > -80 and x < W+80 then
      local fl = 0.72 + 0.2*sin(t*(2.5+l.k*6) + l.k*40) + 0.08*sin(t*13 + l.k*90)
      local r = l.r*s*1.25
      lg.setColor(1, 0.56, 0.2, 0.55*fl*ly.glow)
      lg.draw(K.glow, x-r, base + l.y*s - r, 0, r*2/64)
    end
  end
  lg.setBlendMode('alpha')
  if ly.smoke then
    for _, m in ipairs(ly.smokes) do
      local x = m.x*s + off
      if x < -200 then x = x + ly.periodPx end
      if x > -200 and x < W+100 then K.smoke(x, base + m.y*s, t*0.6, m.k, s*1.3, 0.34) end
    end
  end
end

function F.draw(G, t)
  local W, cam, th = G.W, G.cam, F.th
  lg.setColor(1, 1, 1)
  lg.draw(F.sky, 0, 0, 0, W, 720/128)
  for _, s in ipairs(F.stars) do
    lg.setColor(1, 0.95, 0.9, 0.35 + 0.35*sin(t*1.5 + s.p))
    lg.circle('fill', s.x*W, s.y*720 - cam.y*0.02, s.s)
  end
  local sx, sy = W*th.sun.x, th.sun.y - cam.y*0.06
  lg.setBlendMode('add')
  lg.setColor(1, 0.35, 0.15, 0.5); lg.draw(K.glow, sx-520, sy-380, 0, 1040/64, 760/64)
  lg.setBlendMode('alpha')
  lg.setColor(0.98, 0.5, 0.22); lg.circle('fill', sx, sy, 86, 48)
  lg.setColor(1, 0.68, 0.36); lg.circle('fill', sx, sy, 74, 48)
  for _, c in ipairs(F.clouds) do
    local x = (c.x + t*c.v - cam.x*0.04) % (W+700) - 350
    local y = c.y - cam.y*0.04
    lg.setColor(0.10, 0.05, 0.14, 0.6); lg.ellipse('fill', x, y, c.w, c.h)
    lg.setColor(0.75, 0.25 + c.k*0.12, 0.18, 0.22*max(0, min(1, (y-150)/250)))
    lg.ellipse('fill', x+c.w*0.15, y+c.h*0.8, c.w*0.8, c.h*0.5)
  end
  for i = 1, 5 do
    local x = (hash(i, 3)*W*2 + t*(22+i*5) - cam.x*0.08) % (W+200) - 100
    local y = 150 + hash(i, 7)*200 + sin(t*0.6+i)*12 - cam.y*0.05
    local f = sin(t*9 + i*2)*4
    lg.setColor(0.04, 0.02, 0.07, 0.9); lg.setLineWidth(1.6)
    lg.line(x-7, y-f, x, y, x+7, y-f)
  end
  -- sierra al fondo, con la cresta encendida
  if th.sierra then
    local base = th.sierra.base - cam.y*0.03
    local off = -((cam.x*0.04) % 2400)
    local c = th.sierra.col
    for rep = 0, 1 do
      for i = 0, 59 do
        local x0, x1 = off + rep*2400 + i*40, off + rep*2400 + (i+1)*40
        if x1 > 0 and x0 < W then
          local y0, y1 = base - F.ridge[i], base - F.ridge[(i+1) % 60]
          lg.setColor(c[1], c[2], c[3]); lg.polygon('fill', x0, y0, x1, y1, x1, base+200, x0, base+200)
          lg.setColor(1, 0.5, 0.3, 0.35); lg.setLineWidth(1.5); lg.line(x0, y0, x1, y1)
        end
      end
    end
    lg.setColor(0.85, 0.33, 0.2, 0.4); lg.draw(K.gradUp, 0, base-120, 0, W, 240/64)
  end
  for i, ly in ipairs(F.layers) do
    drawLayer(ly, G, t)
    local base = ly.base - cam.y*ly.par*0.5
    lg.setColor(ly.veil); lg.draw(K.gradUp, 0, base-280, 0, W, 340/64)
    local f = ly.fog
    K.fog(W, cam.x, t, base - 40 - i*40, ly.par*1.3, f[1], f[2], f[3], f[4], i*10)
  end
end

-- bruma baja y siluetas que pasan por delante de la acción
function F.drawFront(G, t)
  local W, cam = G.W, G.cam
  K.fog(W, cam.x, t, 725 - cam.y*0.9, 1.15, 0.34, 0.25, 0.42, 0.32, 40)
  local base = 772 - (cam.y-130)*0.6
  local off = -((cam.x*1.5) % 2400)
  lg.setColor(0.015, 0.008, 0.03)
  for k = 0, 1 do
    for _, it in ipairs(F.front) do
      local x = off + k*2400 + it.x
      if x < W+40 and x+it.w > -40 then
        lg.rectangle('fill', x, base-it.h, it.w, it.h+400)
        if it.k < 0.3 then lg.polygon('fill', x-3, base-it.h, x+it.w+3, base-it.h, x+it.w/2, base-it.h-18)
        elseif it.k < 0.6 then lg.rectangle('fill', x+6+it.k*(it.w-22), base-it.h-22, 12, 22)
        elseif it.k > 0.9 then lg.rectangle('fill', x+it.w/2-1.5, base-it.h-40, 3, 40); lg.rectangle('fill', x+it.w/2-9, base-it.h-30, 18, 3) end
      end
    end
  end
end

return F
