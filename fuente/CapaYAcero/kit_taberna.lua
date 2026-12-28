-- KIT · TABERNA Y MINAS (capítulo 2): la taberna de Vela y las minas del agua que salen a la Plaza Mayor.
-- Todo son piezas pintadas (img/taberna.png, minas.png, fuego.png) y paredes de fondo (fondo_taberna.jpg, fondo_minas.jpg).
-- Un nivel las usa con L.kit = 'tb': art.lua busca aquí cada kind antes que en K.solid.
local K = require 'kit'
local lg = love.graphics
local sin, cos, pi, abs, min, max, floor = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor
local T = {}
K.tb = T

local WOOD, DARKW = {0.36, 0.25, 0.16}, {0.2, 0.14, 0.1}
local ROCK, BRICK = {0.2, 0.2, 0.22}, {0.3, 0.2, 0.17}
local PLAST = {0.3, 0.25, 0.2}
local function under(s) return s.y + s.h > 600 or s.x >= 3420 end      -- bajo tierra: roca y ladrillo; arriba, la taberna
local function rect(x, y, w, h) lg.rectangle('fill', x, y, w, h) end

-- recorta un rectángulo enorme a lo que se ve, para no pedir a la textura más de la cuenta
local function clip(s)
  local v = K.view
  local x0, y0 = max(s.x, v.x0), max(s.y, v.y0 - 60)
  local x1, y1 = min(s.x + s.w, v.x1), min(s.y + s.h, v.y1 + 60)
  return x0, y0, x1 - x0, y1 - y0
end

-- pieza pintada sin la luz del tema: (x, y) = su punto (cx, cy); w o h mandan el tamaño; m = brillo
function T.spr(name, x, y, w, h, cx, cy, rot, a, m)
  local b = K.box and K.box[name]
  if not b then return false end
  local sx = w and w/b[3] or h/b[4]
  local sy = h and h/b[4] or abs(sx)
  m = m or 1
  lg.setColor(m, m, m, a or 1)
  lg.draw(K.img[name], K.oq[name], x, y, rot or 0, sx, sy, b[3]*(cx or 0.5), b[4]*(cy or 1))
  return true
end

-- pared de fondo pintada, repetida en espejo: h = alto del dibujo (lo que sobra por abajo lo tapa el suelo)
-- fade: alto de la franja de arriba que se deshace en el cielo
function T.backdrop(name, x0, x1, y, h, m, fade)
  T.bg = T.bg or {}
  if T.bg[name] == nil then
    local ok, img = pcall(lg.newImage, 'img/'..name..'.jpg', {mipmaps=true})
    T.bg[name] = ok and img or false
    if ok then img:setFilter('linear', 'linear') end
  end
  local img = T.bg[name]
  if not img then lg.setColor(0.12, 0.11, 0.11); rect(x0, y, x1 - x0, h); return end
  local iw, ih = img:getDimensions()
  local s = h/ih
  local tw = iw*s
  local v = K.view
  T.bq = T.bq or lg.newQuad(0, 0, 1, 1, 1, 1)
  lg.setColor(m, m, m)
  for k = floor((max(x0, v.x0) - x0)/tw), floor((min(x1, v.x1) - x0)/tw) do
    local a, b = x0 + k*tw, min(x1, x0 + (k+1)*tw)
    if b > a then
      local flip = k % 2 == 1
      local u = (b - a)/s                                  -- trozo de imagen que cabe
      local q0 = fade and 20 or 0                              -- a tiras: cada una más opaca
      local function strip(v0, v1, al)
        T.bq:setViewport(flip and iw - u or 0, v0/s, u, (v1 - v0)/s, iw, ih); lg.setColor(m, m, m, al)
        if flip then lg.draw(img, T.bq, b, y + v0, 0, -s, s) else lg.draw(img, T.bq, a, y + v0, 0, s, s) end
      end
      for i = 0, q0 - 1 do local z = (i + 0.5)/q0; strip(fade*i/q0, fade*(i+1)/q0, z*z*(3 - 2*z)) end
      strip(fade or 0, h, 1)
    end
  end
end

-- lámina vertical que llena el hueco (x0..x1) y se repite hacia abajo en espejo (la torre del epílogo)
function T.tall(name, x0, x1, y, h, m)
  T.bg = T.bg or {}
  if T.bg[name] == nil then
    local ok, img = pcall(lg.newImage, 'img/'..name..'.jpg', {mipmaps=true})
    T.bg[name] = ok and img or false
    if ok then img:setFilter('linear', 'linear') end
  end
  local img = T.bg[name]
  if not img then lg.setColor(0.12, 0.11, 0.11); rect(x0, y, x1 - x0, h); return end
  local iw, ih = img:getDimensions()
  local s = (x1 - x0)/iw
  local th = ih*s
  lg.setColor(m, m, m)
  for k = 0, floor(h/th) do
    local a, b = y + k*th, min(y + h, y + (k+1)*th)
    T.tq = T.tq or lg.newQuad(0, 0, 1, 1, 1, 1)
    local u = (b - a)/s
    if b > a then
      T.tq:setViewport(0, k % 2 == 1 and ih - u or 0, iw, u, iw, ih)
      if k % 2 == 1 then lg.draw(img, T.tq, x0, b, 0, s, -s) else lg.draw(img, T.tq, x0, a, 0, s, s) end
    end
  end
end

-- sombra que oscurece hacia abajo o hacia arriba un paño de muro
local function edge(x, y, w, h, up)
  if w <= 0 then return end
  lg.setColor(0, 0, 0, 0.55)
  if up then lg.draw(K.gradUp, x, y + h, 0, w, -h/64) else lg.draw(K.gradUp, x, y, 0, w, h/64) end
end

function T.wall(s, i)
  local x, y, w, h = clip(s)
  if w <= 0 or h <= 0 then return end
  if under(s) then
    K.fill('rock', x, y, w, h, ROCK, 1, 0, 0, 512)
    -- la bóveda: una hilada de ladrillo en el canto de abajo
    local by = s.y + s.h
    if by < K.view.y1 and s.w > 60 then
      K.fill('brick', x, by - 30, w, 30, BRICK, 1.1, 0, by - 30, 256)
      edge(x, by - 30, w, 30); lg.setColor(0, 0, 0, 0.6); rect(x, by - 3, w, 3)
    end
    if s.w <= 60 then K.fill('brick', x, y, w, h, BRICK, 1, s.x, 0, 256); lg.setColor(0, 0, 0, 0.35); rect(x, y, 4, h); rect(x + w - 4, y, 4, h) end
  else
    K.fill('plaster', x, y, w, h, PLAST, 0.8, 0, 0, 512)
    local by = s.y + s.h
    if s.w > 60 then                                       -- techo: viguería
      K.fill('wood', x, by - 26, w, 26, WOOD, 0.9, 0, by - 26, 256)
      local a = floor(x/130)*130
      for bx = a, x + w, 130 do K.fill('wood', bx, by - 44, 26, 44, DARKW, 1.3, bx, by - 44, 256) end
      lg.setColor(0, 0, 0, 0.5); rect(x, by - 3, w, 3)
    else                                                   -- tabique: un pie derecho de madera
      K.fill('wood', x, y, w, h, WOOD, 0.85, s.x, 0, 256)
      lg.setColor(0, 0, 0, 0.35); rect(x, y, 4, h); rect(x + w - 4, y, 4, h)
    end
  end
end

function T.floor(s, i)
  local x, y, w, h = clip(s)
  if w <= 0 or h <= 0 then return end
  if s.y == 500 then                                       -- tarima de la taberna
    K.fill('rock', x, y, w, h, ROCK, 0.9, 0, 0, 512)
    K.fill('wood', x, s.y, w, 20, WOOD, 1.15, 0, s.y, 256)
    lg.setColor(1, 0.8, 0.55, 0.16); rect(x, s.y, w, 2)
    lg.setColor(0, 0, 0, 0.5); rect(x, s.y + 20, w, 5)
    local a = floor(x/96)*96
    lg.setColor(0, 0, 0, 0.35); for bx = a, x + w, 96 do rect(bx, s.y, 2, 20) end
  elseif s.y == 400 then                                   -- losas de la plaza (y el techo del arca)
    K.fill('rock', x, y, w, h, ROCK, 1, 0, 0, 512)
    K.fill('stone', x, s.y, w, min(46, s.h), {0.5, 0.46, 0.44}, 1, 0, s.y, 256)
    lg.setColor(1, 0.85, 0.7, 0.22); rect(x, s.y, w, 2)
    edge(x, s.y + 46, w, 40)
    if s.y + s.h < K.view.y1 then K.fill('brick', x, s.y + s.h - 30, w, 30, BRICK, 1.1, 0, s.y + s.h - 30, 256); lg.setColor(0, 0, 0, 0.6); rect(x, s.y + s.h - 3, w, 3) end
  else                                                     -- suelo de las minas
    K.fill('rock', x, y, w, h, ROCK, 0.95, 0, 0, 512)
    K.fill('stone', x, s.y, w, 22, {0.3, 0.31, 0.34}, 1, 0, s.y, 256)
    lg.setColor(0.7, 0.8, 0.9, 0.1); rect(x, s.y, w, 2)
    edge(x, s.y + 22, w, 50)
  end
end

function T.beam(s, i)
  if s.brk then                                            -- la viga que ha caído ardiendo
    T.spr('burnbeam', s.x + s.w/2 + 30, s.y + s.h, nil, 46, 0.5, 0.5, -1.02)
    T.spr('burnbeam', s.x + s.w/2 - 4, s.y + s.h - 14, 150, nil, 0.5, 0.5, -0.12)
    return
  end
  if s.name == 'tubo' then                                 -- el caño alto: un canal de piedra
    K.fill('stone', s.x, s.y, s.w, s.h, {0.34, 0.35, 0.38}, 1, s.x, s.y, 256)
    lg.setColor(0, 0, 0, 0.45); rect(s.x, s.y + s.h - 4, s.w, 4); lg.setColor(0.7, 0.8, 0.9, 0.14); rect(s.x, s.y, s.w, 2)
    return
  end
  K.fill('wood', s.x, s.y, s.w, s.h, WOOD, 1.1, s.x, s.y, 256)
  lg.setColor(0, 0, 0, 0.4)
  if s.w > s.h then rect(s.x, s.y + s.h - 5, s.w, 5) else rect(s.x, s.y, 4, s.h); rect(s.x + s.w - 5, s.y, 5, s.h) end
  lg.setColor(1, 0.8, 0.55, 0.14)
  if s.w > s.h then rect(s.x, s.y, s.w, 2) else rect(s.x + 4, s.y, 2, s.h) end
end

-- techo bajo: en la taberna, vigas caídas que arden; en las minas, la bóveda hundida
function T.crawl(s, i)
  if under(s) then
    K.fill('rock', s.x, s.y, s.w, s.h, ROCK, 1, 0, 0, 512)
    K.fill('brick', s.x, s.y + s.h - 30, s.w, 30, BRICK, 1, s.x, s.y + s.h - 30, 256)
    T.spr('vault', s.x + s.w/2, s.y + s.h + 6, s.w + 36, nil, 0.5, 1, 0, 1, 0.8)
    lg.setColor(0, 0, 0, 0.3); rect(s.x, s.y, 5, s.h); rect(s.x + s.w - 5, s.y, 5, s.h)
  else
    K.fill('wood', s.x, s.y, s.w, s.h, DARKW, 1.2, s.x, s.y, 256)
    for k = 0, 4 do
      local by = s.y + 50 + k*76
      K.fill('wood', s.x - 8, by, s.w + 16, 30, WOOD, 0.9, s.x, by, 256)
      lg.setColor(0, 0, 0, 0.45); rect(s.x - 8, by + 26, s.w + 16, 4)
    end
    T.spr('burnbeam', s.x + s.w/2, s.y + s.h + 12, s.w + 60, nil, 0.5, 1)
    lg.setBlendMode('add'); lg.setColor(1, 0.5, 0.15, 0.3 + 0.08*sin(K.t*7)); lg.draw(K.glow, s.x - 60, s.y + s.h - 110, 0, (s.w + 120)/64, 200/64); lg.setBlendMode('alpha')
  end
end

function T.table(s, i)
  local tall = under(s)                                    -- en las minas: un andamio de la obra
  if tall then
    T.spr('prop', s.x + s.w/2, s.y + 124, s.w + 14, 130, 0.5, 1)
    K.fill('wood', s.x - 6, s.y, s.w + 12, s.h, WOOD, 1.2, s.x, s.y, 256)
    lg.setColor(0, 0, 0, 0.45); rect(s.x - 6, s.y + s.h - 3, s.w + 12, 3)
  else
    T.spr('table', s.x + s.w/2, s.y + 72, s.w + 26, 80, 0.5, 1)
  end
end

function T.jar(s, i)
  local n = s.seal and 'jarSeal' or 'jar'
  T.spr(n, s.x + s.w/2, s.y + s.h + 3, s.w + 12, s.h + 8, 0.5, 1)
  if s.brk and not s.seal then                             -- rajada: cede al golpe fuerte
    local x, y, w, h = s.x, s.y, s.w, s.h
    lg.setColor(0.13, 0.07, 0.05, 0.85); lg.setLineWidth(1.6)
    lg.line(x + w*0.56, y + h*0.2, x + w*0.46, y + h*0.42, x + w*0.6, y + h*0.6, x + w*0.5, y + h*0.86)
    lg.line(x + w*0.46, y + h*0.42, x + w*0.27, y + h*0.54)
  end
end

function T.planks(s, i) T.spr('planks', s.x + s.w/2, s.y + s.h + 4, 104, s.h + 14, 0.5, 1) end
function T.rubble(s, i) T.spr('rubble', s.x + s.w/2, s.y + s.h + 8, s.w + 70, s.h + 14, 0.5, 1) end

function T.gate(s, i)
  local k = s.openT or 0
  k = k*k*(3 - 2*k)
  if s.flat then                                           -- trampilla: se retira hacia un lado
    if k < 1 then T.spr('hatch', s.x, s.y, s.w*(1 - k), s.h + 6, 0, 0) end
    return
  end
  if under(s) then
    T.spr('grate', s.x + s.w/2, s.y + s.h + 12 - k*(s.h - 8), s.w + 34, s.h + 16, 0.5, 1)
  else                                                     -- en la taberna: una puerta de tablas atrancada
    if k < 1 then T.spr('hatch', s.x + s.w/2, s.y + s.h, 74*(1 - k*0.8), s.h + 4, 0.5, 1) end
  end
end

return T
