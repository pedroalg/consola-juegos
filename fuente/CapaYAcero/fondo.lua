-- FONDO: cielo y planos con paralaje construidos a partir de un tema (temas.lua) con piezas del kit.
-- Cada plano se dibuja una sola vez en lienzos (canvas) al cargar; en cada fotograma solo se pegan
-- y se añaden las luces que parpadean, el humo y la niebla.
local F = {}
local K = require 'kit'
local L = require 'level'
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
    elseif K.sizes[kind] then it.w, it.h, step = K.sizes[kind](r, def.h)
    else it.w = 130+r()*130; it.h = def.h*0.5; step = 0.55 end
    x = x + it.w*step
    items[#items+1] = it
  end
  return items, periodU
end

local function setK(ly) K.depth, K.shade, K.haze, K.lod, K.view = ly.depth, ly.shade, ly.haze, ly.lod, INF end
local function resetK() K.depth, K.shade, K.lod, K.lights, K.smokes = 0, 1, 1, nil, nil end

local function drawItems(ly, u0, u1, wrap)
  if ly.mass ~= false then K.col(ly.mass or 'stone', 0.42); lg.rectangle('fill', u0-10, ly.massY or -50, u1-u0+20, 2000) end -- masa bajo los tejados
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
  -- suelta los lienzos del acto anterior
  for _, ly in ipairs(F.layers or {}) do
    for _, c in ipairs(ly.canvas or {}) do pcall(function() c:release() end) end
  end
  F.th = theme
  K.theme(theme)
  F.sky = K.gradient(theme.sky, 128)
  if F.painting then pcall(function() F.painting:release() end); F.painting = nil end
  if theme.painting then
    local ok, img = pcall(lg.newImage, 'img/'..theme.painting..'.jpg')
    if ok then img:setFilter('linear', 'linear'); F.painting = img end
  end
  F.layers = {}
  for i, def in ipairs(theme.layers) do
    local ly = {hidden = F.painting and i <= (theme.painted or 1)}
    for k, v in pairs(def) do ly[k] = v end
    ly.items, ly.periodU = build(def)
    ly.periodPx = def.chunks*CW
    if not ly.hidden then bake(ly) end
    F.layers[i] = ly
  end
  local r = lcg(5)
  F.stars = {}
  for i = 1, 130 do F.stars[i] = {x=r(), y=r()*0.55, s=0.5+r()*1.2, p=r()*6} end
  F.clouds = {}
  for i = 1, 7 do F.clouds[i] = {x=r()*2200, y=120+r()*300, w=180+r()*260, h=10+r()*14, v=4+r()*8, k=r()} end
  -- cordilleras: perfil por suma de ondas
  F.ridges = {}
  for n, rd in ipairs(theme.ridges or {}) do
    local rr = lcg(rd.seed or 9)
    local pts = {}
    for i = 0, 60 do
      pts[i] = (60 + sin(i*0.31+n)*34 + sin(i*0.83+1+n*2)*22 + sin(i*1.9+2)*9 + rr()*8)*(rd.amp or 1)
    end
    pts[60] = pts[0]
    F.ridges[n] = pts
  end
  F.front = {}
  local x = 0
  while x < 2400 do
    local it = {x=x, w=50+r()*110, h=20+r()*50, k=r()}
    F.front[#F.front+1] = it
    x = x + it.w - 2
  end
end

-- lámina pintada del horizonte: se desliza de punta a punta a lo largo del acto, sin repetirse
local function drawPainting(G)
  local W, cam, img = G.W, G.cam, F.painting
  local s = 900/img:getHeight()
  local u = max(0, min(1, cam.x/max(1, L.width-W)))
  local room = min(img:getWidth()*s - W, (L.width-W)*0.12)   -- en los actos cortos se mueve menos, para que siga lejos
  lg.setColor(1, 1, 1)
  lg.draw(img, -u*room - (img:getWidth()*s - W - room)*0.5, max(-180, min(0, (F.th.paintY or -95) - cam.y*0.06)), 0, s, s)
end

local function drawLayer(ly, G, t)
  local W, cam = G.W, G.cam
  local base = ly.base - cam.y*(ly.vpar or ly.par*0.5)
  local off = -((cam.x*ly.par) % ly.periodPx)
  setK(ly)
  if ly.mass ~= false then K.col(ly.mass or 'stone', 0.42); lg.rectangle('fill', 0, base+PAD-1, W, 900) end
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
  if F.painting then drawPainting(G) else lg.draw(F.sky, 0, 0, 0, W, 720/128) end
  if th.stars ~= false and not F.painting then
    for _, s in ipairs(F.stars) do
      lg.setColor(1, 0.95, 0.9, 0.35 + 0.35*sin(t*1.5 + s.p))
      lg.circle('fill', s.x*W, s.y*720 - cam.y*0.02, s.s)
    end
  end
  -- relámpagos: de vez en cuando el cielo se enciende y cae un rayo
  if th.lightning then
    local cyc = t % 8.5
    local n = floor(t/8.5)
    if cyc < 0.5 then
      local k = (cyc < 0.08 and 1 or (cyc < 0.16 and 0.2 or (cyc < 0.26 and 0.8 or max(0, 1-(cyc-0.26)/0.24))))
      lg.setColor(0.75, 0.8, 1, 0.45*k); lg.rectangle('fill', 0, 0, W, 720)
      if cyc < 0.3 then
        local bx = W*(0.15 + hash(n, 3)*0.7)
        local pts = {bx, -10}
        for i = 1, 7 do pts[#pts+1] = bx + (hash(n, i)-0.5)*110; pts[#pts+1] = i*62 end
        lg.setColor(0.95, 0.97, 1, k); lg.setLineWidth(3); lg.line(pts)
        lg.setColor(0.7, 0.8, 1, 0.4*k); lg.setLineWidth(9); lg.line(pts)
      end
      if F.lastBolt ~= n and cyc > 0.2 then F.lastBolt = n; G.thunder = true end
    end
  end
  if th.sun and not F.painting then
    local sn = th.sun
    local sx, sy = W*sn.x, sn.y - cam.y*0.06
    local g, c1, c2 = sn.glow or {1, 0.35, 0.15, 0.5}, sn.col or {0.98, 0.5, 0.22}, sn.core or {1, 0.68, 0.36}
    lg.setBlendMode('add')
    lg.setColor(g); lg.draw(K.glow, sx-520, sy-380, 0, 1040/64, 760/64)
    lg.setBlendMode('alpha')
    local r = sn.r or 86
    lg.setColor(c1); lg.circle('fill', sx, sy, r, 48)
    lg.setColor(c2); lg.circle('fill', sx, sy, r*0.86, 48)
    if sn.moon then lg.setColor(c1[1]*0.8, c1[2]*0.8, c1[3]*0.85); lg.circle('fill', sx-r*0.3, sy-r*0.2, r*0.16); lg.circle('fill', sx+r*0.25, sy+r*0.3, r*0.11); lg.circle('fill', sx+r*0.1, sy-r*0.45, r*0.08) end
  end
  local cd, cl = (th.cloud or {}).dark or {0.10, 0.05, 0.14, 0.6}, (th.cloud or {}).lit or {0.75, 0.3, 0.18, 0.22}
  for _, c in ipairs((th.cloud == false or F.painting) and {} or F.clouds) do
    local x = (c.x + t*c.v - cam.x*0.04) % (W+700) - 350
    local y = c.y - cam.y*0.04
    lg.setColor(cd); lg.ellipse('fill', x, y, c.w, c.h)
    lg.setColor(cl[1], cl[2], cl[3], cl[4]*max(0, min(1, (y-150)/250)))
    lg.ellipse('fill', x+c.w*0.15, y+c.h*0.8, c.w*0.8, c.h*0.5)
  end
  if th.birds ~= false then
    for i = 1, 5 do
      local x = (hash(i, 3)*W*2 + t*(22+i*5) - cam.x*0.08) % (W+200) - 100
      local y = 150 + hash(i, 7)*200 + sin(t*0.6+i)*12 - cam.y*0.05
      local f = sin(t*9 + i*2)*4
      lg.setColor(0.04, 0.02, 0.07, 0.9); lg.setLineWidth(1.6)
      lg.line(x-7, y-f, x, y, x+7, y-f)
    end
  end
  for n, rd in ipairs(F.painting and {} or th.ridges or {}) do
    local pts = F.ridges[n]
    local base = rd.base - cam.y*(rd.vpar or 0.03)
    local off = -((cam.x*(rd.par or 0.04)) % 2400)
    local c = rd.col
    for rep = 0, 1 do
      for i = 0, 59 do
        local x0, x1 = off + rep*2400 + i*40, off + rep*2400 + (i+1)*40
        if x1 > 0 and x0 < W then
          local y0, y1 = base - pts[i], base - pts[i+1]
          lg.setColor(c[1], c[2], c[3]); lg.polygon('fill', x0, y0, x1, y1, x1, base+400, x0, base+400)
          if rd.snow then
            local s0, s1 = max(0, pts[i]-rd.snow)*0.6, max(0, pts[i+1]-rd.snow)*0.6
            lg.setColor(0.82, 0.86, 0.95, 0.85); lg.polygon('fill', x0, y0, x1, y1, x1, y1+s1, x0, y0+s0)
          end
          local e = rd.edge or {1, 0.5, 0.3, 0.35}
          lg.setColor(e); lg.setLineWidth(1.5); lg.line(x0, y0, x1, y1)
        end
      end
    end
    if rd.veil then lg.setColor(rd.veil); lg.draw(K.gradUp, 0, base-140*(rd.amp or 1), 0, W, 280*(rd.amp or 1)/64) end
  end
  for i, ly in ipairs(F.layers) do
    if not ly.hidden then
      drawLayer(ly, G, t)
      local base = ly.base - cam.y*(ly.vpar or ly.par*0.5)
      lg.setColor(ly.veil); lg.draw(K.gradUp, 0, base-280, 0, W, 340/64)
      local f = ly.fog
      K.fog(W, cam.x, t, base - 40 - i*40, ly.par*1.3, f[1], f[2], f[3], f[4], i*10)
    end
    -- lámina de agua tras este plano: degradado, reflejo del sol y destellos
    local wa = th.water
    if wa and wa.after == i then
      local wy = wa.y - cam.y*(wa.vpar or 0.3)
      lg.setColor(wa.top); lg.rectangle('fill', 0, wy, W, 900)
      lg.setColor(wa.bottom[1], wa.bottom[2], wa.bottom[3], 0.9); lg.draw(K.gradUp, 0, wy, 0, W, 260/64)
      lg.setColor(wa.bottom); lg.rectangle('fill', 0, wy+258, W, 700)
      if th.sun then
        lg.setBlendMode('add'); local g = th.sun.glow or {1, 0.5, 0.2, 0.5}
        lg.setColor(g[1], g[2], g[3], 0.5); lg.draw(K.glow, W*th.sun.x-160, wy-60, 0, 320/64, 520/64)
        lg.setBlendMode('alpha')
      end
      for k = 1, 46 do
        local sy = wy + 6 + hash(k, 1)^1.6*240
        local sp = 6 + (sy-wy)*0.12
        local sx = (hash(k, 2)*W*1.4 + t*sp - cam.x*(0.2+(sy-wy)*0.002)) % (W+200) - 100
        local a = 0.12 + 0.2*(0.5+0.5*sin(t*2 + k))
        lg.setColor(wa.spark or {1, 0.9, 0.75}); local c = wa.spark or {1, 0.9, 0.75}
        lg.setColor(c[1], c[2], c[3], a); lg.rectangle('fill', sx, sy, 20 + (sy-wy)*0.3, 1.6)
      end
    end
  end
end

-- bruma baja y siluetas que pasan por delante de la acción
function F.drawFront(G, t)
  local W, cam, th = G.W, G.cam, F.th
  local fr = th.front or {}
  local fg = fr.fog or {0.34, 0.25, 0.42, 0.32}
  K.fog(W, cam.x, t, 725 - (cam.y-(th.frontY or 0))*0.9, 1.15, fg[1], fg[2], fg[3], fg[4], 40)
  if fr.silhouettes == false then return end
  local base = 772 - (cam.y-130)*0.6
  local off = -((cam.x*1.5) % 2400)
  lg.setColor(fr.col or {0.015, 0.008, 0.03})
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

-- partículas de ambiente en primer plano, según el tema: pavesas, nieve o motas de bruma
function F.particles(G, t)
  for _, r in ipairs(G.L.indoor or {}) do local x = G.p.x; if x > r[1] and x < r[2] then return end end      -- bajo techo no nieva
  local W, cam, kind = G.W, G.cam, F.th.particles or 'embers'
  if kind == 'snow' then
    local wind = G.windNow or 0
    for i = 1, 90 do
      local sp = 60 + hash(i, 2)*90
      local x = (hash(i, 1)*W*2 + t*(-40 + wind*(380+hash(i, 6)*260)) - cam.x*1.2) % (W+80) - 40
      local y = (hash(i, 3)*800 + t*sp - cam.y*1.1) % 800 - 40
      lg.setColor(0.92, 0.95, 1, 0.45 + 0.35*hash(i, 4))
      if abs(wind) > 0.3 then lg.setLineWidth(1.6); lg.line(x, y, x - wind*(10+hash(i, 5)*16), y-3)
      else lg.circle('fill', x + sin(t*1.3+i)*8, y, 1.3+hash(i, 5)*1.5) end
    end
  elseif kind == 'mist' then
    for i = 1, 26 do
      local x = (hash(i, 1)*W*2 + t*(8+hash(i, 2)*14) - cam.x*1.2) % (W+80) - 40
      local y = (hash(i, 3)*760 + sin(t*0.4+i)*30 - cam.y*1.1) % 760
      lg.setColor(1, 0.95, 0.85, 0.10 + 0.12*sin(t*1.7+i)^2)
      lg.circle('fill', x, y, 1.4+hash(i, 5)*1.8)
    end
  elseif kind == 'dust' then
    lg.setBlendMode('add')
    for i = 1, 30 do
      local x = (hash(i, 1)*W*2 + t*(4+hash(i, 2)*8) - cam.x*1.15) % (W+80) - 40
      local y = (hash(i, 3)*760 + t*(6+hash(i, 4)*10) - cam.y*1.1) % 760
      lg.setColor(1, 0.8, 0.5, 0.10 + 0.14*sin(t*1.3+i)^2)
      lg.circle('fill', x, y, 1.2+hash(i, 5)*1.4)
    end
    lg.setBlendMode('alpha')
  else
    lg.setBlendMode('add')
    for i = 1, 34 do
      local x = (hash(i, 1)*W*2 + t*(12+hash(i, 2)*30) - cam.x*1.25) % (W+80) - 40
      local y = 740 - ((hash(i, 3)*800 + t*(20+hash(i, 4)*40) - cam.y*1.1) % 800)
      lg.setColor(1, 0.55, 0.2, 0.25 + 0.25*sin(t*3+i))
      lg.circle('fill', x + sin(t*1.3+i)*10, y, 1.6+hash(i, 5)*1.6)
    end
    lg.setBlendMode('alpha')
  end
end

return F
