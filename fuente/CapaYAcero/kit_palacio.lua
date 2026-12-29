-- KIT · PALACIO: interiores cortesanos. Suelos de mármol, muros con molduras, lámparas de araña,
-- ventanales con luna, columnas, tapices y armaduras.
local K = require 'kit'
local lg = love.graphics
local sin, cos, pi, abs, min, max, floor = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor
local col, rim, lightc, hash, seen = K.col, K.rim, K.lightc, K.hash, K.seen
local function rect(x, y, w, h) lg.rectangle('fill', x, y, w, h) end
K.C.damask = {0.4, 0.12, 0.14}
K.C.panel = {0.3, 0.2, 0.15}
K.C.moon = {0.55, 0.68, 0.95}

-- suelo de mármol ajedrezado sobre zócalo de piedra
function K.solid.floor(s, i)
  local hgt = min(s.h, 700)
  if K.box and K.box.jflag then                                -- la cárcel (2.73): losas gastadas sobre una hilada de canes
    K.wall(s.x, s.y+18, s.w, hgt, 'stone', i*5)
    lg.setColor(0.05, 0.03, 0.02, 0.5); lg.draw(K.gradUp, s.x, s.y+18, 0, s.w, 420/64); rect(s.x, s.y+438, s.w, max(0, hgt-420))
    local v = K.view
    local a, b = max(s.x, floor(v.x0/128)*128 - 128), min(s.x+s.w, v.x1 + 128)
    if b > a then K.strip('jcourse', a, s.y+16, b-a, 34, 0.7, a); K.strip('jflag', a, s.y-3, b-a, 26, 1, a) end
    return
  end
  K.wall(s.x, s.y+16, s.w, hgt, 'stone', i*5)
  K.shadeDown(s.x, s.y+16, s.w, hgt)
  col('trim', 0.8); rect(s.x, s.y+12, s.w, 7)
  local v = K.view
  local k0, k1 = max(0, floor((v.x0-s.x)/40)), min(floor(s.w/40), floor((v.x1-s.x)/40))
  for k = k0, k1 do
    local tw = min(40, s.w-k*40)
    if tw > 0 then col('marble', (k % 2 == 0) and 0.95 or 0.42); rect(s.x+k*40, s.y, tw, 13) end
  end
  lg.setColor(1, 1, 1, 0.12); rect(s.x, s.y, s.w, 3)
  rim(0.55); rect(s.x, s.y, s.w, 1.6)
end

-- muro interior con molduras y un zócalo de madera
function K.solid.pwall(s, i)
  local hgt = min(s.h, 1700)
  if K.box and K.box.jflag then                                -- la cárcel: machón de sillería con las esquinas comidas
    K.wall(s.x, s.y, s.w, hgt, 'stone', i*7)
    lg.setColor(0, 0, 0, 0.34); rect(s.x, s.y, 7, hgt); rect(s.x+s.w-7, s.y, 7, hgt)
    lg.setColor(1, 0.9, 0.75, 0.08); rect(s.x+7, s.y, 3, hgt)
    lg.setColor(0.05, 0.03, 0.02, 0.3); rect(s.x, s.y, s.w, hgt)
    if s.y + s.h < 500 or s.h < 600 then K.strip('jcourse', s.x-8, s.y+s.h-22, s.w+16, 26, 0.85, s.x) end
    return
  end
  col('damask', 0.7); rect(s.x, s.y, s.w, hgt)
  col('panel', 1.1); rect(s.x, s.y, 10, hgt); rect(s.x+s.w-10, s.y, 10, hgt)
  col('bronze', 0.8); rect(s.x+10, s.y, 2, hgt); rect(s.x+s.w-12, s.y, 2, hgt)
  col('trim', 0.8); rect(s.x-4, s.y+s.h-14, s.w+8, 14)
  col('bronze', 0.9); rect(s.x-4, s.y+s.h-16, s.w+8, 3)
  K.shadeDown(s.x, s.y, s.w, hgt)
end

-- artesonado del techo
function K.solid.ceil(s, i)
  local y = s.y+s.h
  if K.box and K.box.jceil then                                -- la cárcel: viguería oscura
    col('panel', 0.4); rect(s.x, y-200, s.w, 160)
    local v = K.view
    local a, b = max(s.x, floor(v.x0/128)*128 - 128), min(s.x+s.w, v.x1 + 128)
    if b > a then K.strip('jceil', a, y-44, b-a, 44, 0.8, a) end
    return
  end
  if K.box and K.box.coffer then
    col('panel', 0.55); rect(s.x, y-200, s.w, 168)
    local v = K.view
    local a, b = max(s.x, floor(v.x0/100)*100), min(s.x+s.w, v.x1)
    if b > a then K.strip('coffer', a, y-36, b-a, 36, 0.8, a-s.x) end
    return
  end
  col('panel', 0.55); rect(s.x, y-200, s.w, 200)
  local v = K.view
  for k = max(0, floor((v.x0-s.x)/120)), min(floor(s.w/120), floor((v.x1-s.x)/120)) do
    local bx = s.x+k*120
    col('panel', 0.9); rect(bx, y-26, 16, 26)
    col('panel', 0.38); rect(bx+26, y-20, 84, 14)
    col('bronze', 0.7); lg.circle('fill', bx+68, y-13, 4)
  end
  col('panel', 1.0); rect(s.x, y-8, s.w, 8)
  col('bronze', 0.8); rect(s.x, y-2, s.w, 2)
end

-- balconada de mármol con balaustres (oneway)
function K.solid.ledge(s, i)
  if K.box and K.box.jwalk then                                -- la cárcel: pasarela de tablones con su baranda, o repisa sobre palomillas de hierro
    if s.w >= 300 then
      for x = s.x + 40, s.x + s.w - 30, 190 do K.sprite('ibracket', x, s.y + s.h - 2, nil, 44, 0.12, 0.06, 0.8) end
      K.strip('jwalk', s.x-6, s.y-2, s.w+12, s.h+6, 1, s.x)
      if not s.norail then K.strip('jrail', s.x-2, s.y-36, s.w+4, 36, 0.8, s.x) end
    else
      K.sprite('ibracket', s.x + 16, s.y + s.h - 2, nil, 38, 0.12, 0.06, 0.85); K.sprite('ibracket', s.x + s.w - 16, s.y + s.h - 2, -24, 38, 0.12, 0.06, 0.85)
      K.strip('jwalk', s.x-5, s.y-2, s.w+10, s.h+5, 1.05, s.x)
    end
    return
  end
  col('marble', 0.5)
  for k = 0, floor((s.w-20)/90) do
    local bx = s.x+12+k*90
    lg.polygon('fill', bx, s.y+s.h, bx+26, s.y+s.h, bx+8, s.y+s.h+26, bx, s.y+s.h+26)
  end
  col('marble', 0.85); rect(s.x-4, s.y, s.w+8, s.h)
  col('marble', 0.55); rect(s.x-4, s.y+s.h-4, s.w+8, 4)
  if K.strip('balusters', s.x-4, s.y-30, s.w+8, 36, 0.85, 0) then rim(0.6); rect(s.x-4, s.y, s.w+8, 1.6); return end
  col('marble', 0.7)
  for k = 0, floor(s.w/22) do
    local bx = s.x+4+k*22
    if bx < s.x+s.w-4 then lg.ellipse('fill', bx, s.y-12, 3.2, 9); rect(bx-1.5, s.y-26, 3, 26) end
  end
  rect(s.x-4, s.y-30, s.w+8, 5)
  rim(0.6); rect(s.x-4, s.y, s.w+8, 1.6)
end

-- lámpara de araña: cuelga de una cadena, con velas encendidas y lágrimas de cristal (oneway)
function K.solid.chandelier(s, i)
  local cx, y, w, t = s.x+s.w/2, s.y, s.w, K.t
  col('iron', 2); lg.setLineWidth(2.2); lg.line(cx, y-6, cx, y-900)
  lg.setLineWidth(1.5); lg.line(cx, y-70, s.x+10, y); lg.line(cx, y-70, s.x+w-10, y)
  col('bronze', 0.9); lg.circle('fill', cx, y-70, 6)
  -- el aro pintado: la parte alta del aro coincide con el suelo que se pisa
  local painted = K.sprite('chandelier', cx, y, w+6, (w+6)*0.45, 0.5, 0.52, 1)
  if not painted then
  col('bronze', 0.7); lg.rectangle('fill', s.x, y, w, s.h, 5, 5)
  col('bronze', 1.1); rect(s.x+4, y, w-8, 3)
  end
  if painted then
    local cw, ch = w+6, (w+6)*0.45
    for _, f in ipairs{{0.07, 0.21}, {0.258, 0.06}, {0.524, 0.19}, {0.716, 0.07}, {0.926, 0.2}} do
      local bx, by = cx+(f[1]-0.5)*cw, y+(f[2]-0.52)*ch+2
      lg.setColor(1, 0.85, 0.5, 0.95); lg.polygon('fill', bx-2.4, by, bx+2.4, by, bx+sin(t*9+bx)*1.2, by-9-2*sin(t*12+bx))
    end
  else for k = 0, 4 do
    local bx = s.x + 12 + k*(w-24)/4
    col('marble', 0.95); rect(bx-2.5, y-16, 5, 16)
    local fl = 0.8 + 0.2*sin(t*12 + bx)
    lg.setColor(1, 0.85, 0.5, 0.95); lg.polygon('fill', bx-2.4, y-16, bx+2.4, y-16, bx+sin(t*9+bx)*1.2, y-25*fl)
    col('moon', 1.4, 0.8); lg.polygon('fill', bx-2.5, y+s.h, bx+2.5, y+s.h, bx, y+s.h+11+2*sin(t*2+k))
  end end
  if K.lights == nil then
    lg.setBlendMode('add')
    lg.setColor(1, 0.62, 0.25, 0.5); lg.draw(K.glow, cx-230, y-250, 0, 460/64)
    lg.setColor(1, 0.7, 0.3, 0.45); lg.draw(K.glow, cx-90, y-90, 0, 180/64, 130/64)
    lg.setBlendMode('alpha')
  end
  if not painted then rim(0.6); rect(s.x, y, w, 1.6) end
end

-- ventanal apuntado con tracería y luz de luna que entra en haz
function K.gwindow(x, base, w, h, seed)
  local top = base-h
  local aw = w*0.5
  local ax = x + (w-aw)/2
  col('trim', 0.8); rect(ax-8, top+aw/2, aw+16, h*0.62); lg.arc('fill', 'pie', ax+aw/2, top+aw/2, aw/2+8, pi, 2*pi, 16)
  col('moon', 1.25); rect(ax, top+aw/2, aw, h*0.62-8); lg.arc('fill', 'pie', ax+aw/2, top+aw/2, aw/2, pi, 2*pi, 16)
  col('moon', 1.7, 0.6); lg.ellipse('fill', ax+aw*0.62, top+aw*0.55, aw*0.2, aw*0.2)
  col('trim', 0.6); lg.setLineWidth(3)
  lg.line(ax+aw/2, top, ax+aw/2, top+aw/2+h*0.62-8)
  for k = 1, 4 do rect(ax, top+aw/2+k*(h*0.62-8)/5, aw, 3) end
  lg.arc('line', 'open', ax+aw/4, top+aw/2, aw/4, pi, 2*pi, 10); lg.arc('line', 'open', ax+aw*3/4, top+aw/2, aw/4, pi, 2*pi, 10)
  -- haz de luna
  col('moon', 1.6, 0.11)
  lg.polygon('fill', ax, top+aw/2, ax+aw, top+aw/2, ax+aw+h*0.5, base+200, ax+h*0.32, base+200)
  K.halo(ax+aw/2, top+h*0.3, aw*1.4, seed)
end
K.sizes.gwindow = function(r, h) return 300+r()*120, h*(0.85+r()*0.2), 1.5+r()*0.5 end

-- columna con basa y capitel, y arranque de arcos a los lados
function K.pcolumn(x, base, w, h, seed)
  local cx = x+w/2
  local cw = 54
  col('marble', 0.5); rect(cx-cw/2, base-h, cw, h+700)
  col('marble', 0.72); rect(cx+cw/2-10, base-h, 10, h+700)
  col('marble', 0.36); rect(cx-cw/2, base-h, 8, h+700)
  col('marble', 0.62); rect(cx-cw/2-14, base-h-26, cw+28, 28); rect(cx-cw/2-8, base-h+2, cw+16, 10)
  col('bronze', 0.7); rect(cx-cw/2-14, base-h-28, cw+28, 4)
  col('marble', 0.5); lg.setLineWidth(22)
  lg.arc('line', 'open', cx+w*0.75, base-h-26, w*0.75-20, pi, pi*1.5, 14)
  lg.arc('line', 'open', cx-w*0.75, base-h-26, w*0.75-20, pi*1.5, 2*pi, 14)
  if hash(seed, 2) > 0.4 then K.torch(cx+cw/2+2, base-h*0.45, seed) end
end
K.sizes.pcolumn = function(r, h) return 300, h*(1.0+r()*0.06), 1.5 end

-- tapiz o cuadro colgado, muy alto
function K.drape(x, base, w, h, seed)
  local hv = hash(seed, 1)
  local top = base - h
  if hv > 0.5 then
    local cn = 'cloth'..(1+floor(hash(seed, 2)*4))
    col('bronze', 0.8); rect(x-6, top, w*0.5+12, 6)
    col(cn, 0.8); rect(x, top+6, w*0.5, h*0.55)
    col(cn, 0.55); for k = 1, 3 do rect(x+k*w*0.5/4, top+6, 2, h*0.55) end
    col('cloth4', 0.9); rect(x+6, top+30, w*0.5-12, 4); rect(x+6, top+h*0.55-22, w*0.5-12, 4)
    lg.polygon('fill', x+w*0.25, top+h*0.2, x+w*0.36, top+h*0.28, x+w*0.25, top+h*0.36, x+w*0.14, top+h*0.28)
    for k = 0, 7 do col(cn, 0.7); lg.polygon('fill', x+k*w*0.5/8, top+6+h*0.55, x+(k+1)*w*0.5/8, top+6+h*0.55, x+(k+0.5)*w*0.5/8, top+20+h*0.55) end
  else
    local fw, fh = w*0.5, w*0.38
    local fy = top + h*0.18
    col('bronze', 0.85); rect(x-8, fy-8, fw+16, fh+16)
    col('void', 2.2); rect(x, fy, fw, fh)
    col('leaf', 0.8); lg.ellipse('fill', x+fw*0.3, fy+fh*0.78, fw*0.34, fh*0.2)
    col('moon', 0.8); lg.ellipse('fill', x+fw*0.7, fy+fh*0.3, fw*0.12, fw*0.12)
    col('clay', 0.7); lg.polygon('fill', x+fw*0.5, fy+fh, x+fw*0.75, fy+fh*0.5, x+fw, fy+fh)
  end
end
K.sizes.drape = function(r, h) return 360+r()*200, h*(1.3+r()*0.2), 1.4+r()*0.6 end

-- candelabro de pie
K.prop.candelabra = function(p)
  local x, y, t = p.x, p.y, K.t
  if not seen(x-150, y-250, 300, 260) then return end
  if K.sprite('candelabra', x, y+1, nil, 134, 0.5, 1, 1) then
    for _, f in ipairs{{-30.5, 113}, {0, 127}, {30.5, 113}} do
      local bx, by = x+f[1], y-f[2]
      lg.setColor(1, 0.85, 0.5); lg.polygon('fill', bx-2.6, by, bx+2.6, by, bx+sin(t*9+bx)*1.3, by-11-2*sin(t*13+bx))
    end
    lg.setBlendMode('add'); lg.setColor(1, 0.6, 0.25, 0.5); lg.draw(K.glow, x-150, y-270, 0, 300/64); lg.setBlendMode('alpha')
    return
  end
  col('bronze', 0.8); rect(x-2.5, y-96, 5, 96); lg.polygon('fill', x-16, y, x+16, y, x+4, y-12, x-4, y-12)
  lg.setLineWidth(3); lg.line(x-20, y-104, x-20, y-92, x, y-84, x+20, y-92, x+20, y-104)
  for k = -1, 1 do
    local bx = x+k*20
    col('marble', 0.95); rect(bx-2.5, y-118-(k == 0 and 8 or 0), 5, 16)
    lg.setColor(1, 0.85, 0.5); lg.polygon('fill', bx-2.4, y-118-(k == 0 and 8 or 0), bx+2.4, y-118-(k == 0 and 8 or 0), bx+sin(t*9+bx)*1.3, y-128-(k == 0 and 8 or 0)-2*sin(t*13+k))
  end
  lg.setBlendMode('add'); lg.setColor(1, 0.6, 0.25, 0.5); lg.draw(K.glow, x-150, y-270, 0, 300/64); lg.setBlendMode('alpha')
end

-- armadura de adorno sobre peana
K.prop.armor = function(p)
  local x, y = p.x, p.y
  if not seen(x-40, y-150, 80, 150) then return end
  if K.sprite('armor', x, y+1, nil, 146, 0.5, 1, 0.95) then return end
  col('trim', 0.7); rect(x-22, y-16, 44, 16)
  col('iron', 3.2)
  rect(x-9, y-62, 7, 46); rect(x+2, y-62, 7, 46)
  lg.polygon('fill', x-14, y-62, x+14, y-62, x+17, y-104, x-17, y-104)
  lg.ellipse('fill', x-19, y-100, 7, 6); lg.ellipse('fill', x+19, y-100, 7, 6)
  rect(x-24, y-98, 6, 34); rect(x+18, y-98, 6, 34)
  lg.circle('fill', x, y-116, 10); lg.polygon('fill', x-10, y-116, x+10, y-116, x, y-104)
  col('iron', 1); rect(x-7, y-118, 14, 2.5)
  col('cloth1'); lg.polygon('fill', x-1, y-126, x+1, y-126, x+7, y-142, x-3, y-138)
  col('wood', 0.9); rect(x+26, y-150, 3, 134)
  col('iron', 3.2); lg.polygon('fill', x+27.5, y-166, x+33, y-148, x+22, y-148)
  rim(0.45); rect(x+12, y-104, 3, 42)
end

-- palanca de pared (la dibuja el nivel con L.levers)
function K.lever(x, y, on)
  if not seen(x-30, y-40, 60, 80) then return end
  col('bronze', 0.7); lg.rectangle('fill', x-11, y-20, 22, 40, 4, 4)
  col('iron', 1.2); rect(x-2.5, y-13, 5, 26)
  local a = on and 0.9 or -0.9
  col('iron', 2.6); lg.setLineWidth(4.5); lg.line(x, y, x+cos(a)*24, y+sin(a)*24)
  if on then col('leaf', 2.2) else col('cloth1', 1.4) end
  lg.circle('fill', x+cos(a)*24, y+sin(a)*24, 5.5)
  if not on and K.lights == nil then
    lg.setBlendMode('add'); lg.setColor(1, 0.4, 0.3, 0.25+0.15*sin(K.t*4)); lg.draw(K.glow, x-50, y-50, 0, 100/64); lg.setBlendMode('alpha')
  end
end
