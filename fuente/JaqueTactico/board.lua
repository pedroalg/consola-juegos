-- Tablero: dibujo, selección de piezas, animación y flechas.
local A = require("app")
local C = require("chess")
local floor, abs = math.floor, math.abs

local Bd = {}
Bd.__index = Bd

local SOLID = { "♟", "♞", "♝", "♜", "♛", "♚" }
local OUTLINE = { "♙", "♘", "♗", "♖", "♕", "♔" }

function Bd.new(x, y, sq)
  return setmetatable({ x = x, y = y, sq = sq, flip = false, cursor = 28, sel = nil, targets = {}, moves = nil,
    anim = nil, drag = nil, last = nil, marks = nil, arrows = nil, hintSq = nil, checkSq = nil }, Bd)
end

function Bd:xy(sq)
  local f, r = sq % 8, floor(sq / 8)
  if self.flip then f, r = 7 - f, 7 - r end
  return self.x + f * self.sq, self.y + (7 - r) * self.sq
end

function Bd:center(sq)
  local x, y = self:xy(sq)
  return x + self.sq / 2, y + self.sq / 2
end

function Bd:sqAt(px, py)
  local f = floor((px - self.x) / self.sq)
  local r = 7 - floor((py - self.y) / self.sq)
  if f < 0 or f > 7 or r < 0 or r > 7 then return nil end
  if self.flip then f, r = 7 - f, 7 - r end
  return f + r * 8
end

-- Dibuja una pieza centrada en (cx, cy). p con signo: >0 blancas.
function Bd.drawPiece(p, cx, cy, size, alpha)
  local t = abs(p)
  local f = A.pieceFont(floor(size))
  love.graphics.setFont(f)
  local g = SOLID[t]
  local w, h = f:getWidth(g), f:getHeight()
  local x, y = cx - w / 2, cy - h / 2 + size * 0.02
  alpha = alpha or 1
  -- sombra
  love.graphics.setColor(0, 0, 0, 0.22 * alpha)
  love.graphics.print(g, x + size * 0.03, y + size * 0.05)
  if p > 0 then
    love.graphics.setColor(0.99, 0.97, 0.92, alpha)
    love.graphics.print(g, x, y)
    love.graphics.setColor(0.17, 0.16, 0.2, alpha)
    love.graphics.print(OUTLINE[t], x, y)
  else
    love.graphics.setColor(0.13, 0.13, 0.17, alpha)
    love.graphics.print(g, x, y)
    love.graphics.setColor(0.45, 0.47, 0.55, alpha * 0.55)
    love.graphics.print(OUTLINE[t], x, y)
  end
end

local ARROW = { good = { 0.25, 0.75, 0.45 }, bad = { 0.92, 0.33, 0.33 }, gold = { 0.97, 0.72, 0.2 }, blue = { 0.3, 0.58, 0.97 } }

function Bd:arrow(from, to, kind, alpha)
  local x1, y1 = self:center(from)
  local x2, y2 = self:center(to)
  local dx, dy = x2 - x1, y2 - y1
  local len = math.sqrt(dx * dx + dy * dy)
  if len < 1 then return end
  local ux, uy = dx / len, dy / len
  local s = self.sq
  local head = s * 0.42
  local sx, sy = x1 + ux * s * 0.28, y1 + uy * s * 0.28
  local ex, ey = x2 - ux * (head * 0.95), y2 - uy * (head * 0.95)
  local c = ARROW[kind or "good"] or ARROW.good
  love.graphics.setColor(c[1], c[2], c[3], alpha or 0.82)
  love.graphics.setLineWidth(s * 0.17)
  love.graphics.line(sx, sy, ex, ey)
  local px, py = -uy, ux
  local tipx, tipy = x2 - ux * s * 0.08, y2 - uy * s * 0.08
  love.graphics.polygon("fill", tipx, tipy, ex + px * head * 0.55, ey + py * head * 0.55, ex - px * head * 0.55, ey - py * head * 0.55)
end

function Bd:draw(pos)
  local s = self.sq
  local col = A.col
  -- marco
  A.rrect(self.x - 10, self.y - 10, s * 8 + 20, s * 8 + 20, 14, { 0.07, 0.09, 0.13 })
  for sq = 0, 63 do
    local x, y = self:xy(sq)
    local f, r = sq % 8, floor(sq / 8)
    local darkSq = (f + r) % 2 == 0
    A.setColor(darkSq and col.dark or col.light)
    love.graphics.rectangle("fill", x, y, s, s)
  end
  -- última jugada
  if self.last then
    for _, sq in ipairs(self.last) do
      local x, y = self:xy(sq)
      love.graphics.setColor(0.98, 0.85, 0.25, 0.42)
      love.graphics.rectangle("fill", x, y, s, s)
    end
  end
  if self.sel then
    local x, y = self:xy(self.sel)
    love.graphics.setColor(0.25, 0.6, 1, 0.5)
    love.graphics.rectangle("fill", x, y, s, s)
  end
  if self.hintSq then
    local x, y = self:xy(self.hintSq)
    local pulse = 0.45 + 0.25 * math.sin(love.timer.getTime() * 5)
    love.graphics.setColor(0.97, 0.72, 0.2, pulse)
    love.graphics.rectangle("fill", x, y, s, s)
  end
  if self.checkSq then
    local cx, cy = self:center(self.checkSq)
    love.graphics.setColor(0.95, 0.2, 0.2, 0.55)
    love.graphics.circle("fill", cx, cy, s * 0.48)
  end
  -- coordenadas
  love.graphics.setFont(A.font(15))
  for i = 0, 7 do
    local f = self.flip and (7 - i) or i
    local r = self.flip and i or (7 - i)
    local dk = i % 2 == 0
    A.setColor(dk and col.light or col.dark, 0.95)
    love.graphics.print(string.char(97 + f), self.x + i * s + s - 13, self.y + 8 * s - 21)
    dk = (i % 2 == 1)
    A.setColor(dk and col.light or col.dark, 0.95)
    love.graphics.print(tostring(r + 1), self.x + 4, self.y + i * s + 1)
  end
  -- marcas (círculos)
  if self.marks then
    love.graphics.setLineWidth(5)
    for _, mk in ipairs(self.marks) do
      local cx, cy = self:center(mk)
      local c = ARROW.gold
      love.graphics.setColor(c[1], c[2], c[3], 0.9)
      love.graphics.circle("line", cx, cy, s * 0.44)
    end
  end
  -- piezas
  local an = self.anim
  local dragSq = self.drag and self.drag.moved and self.sel or nil
  for sq = 0, 63 do
    local p = pos.b[sq]
    if p ~= 0 and not (an and an.to == sq) and sq ~= dragSq then
      local cx, cy = self:center(sq)
      Bd.drawPiece(p, cx, cy, s * 0.86)
    end
  end
  -- casillas destino
  if self.sel and self.targets then
    for to in pairs(self.targets) do
      local cx, cy = self:center(to)
      if pos.b[to] ~= 0 then
        love.graphics.setColor(0.1, 0.35, 0.8, 0.6)
        love.graphics.setLineWidth(6)
        love.graphics.circle("line", cx, cy, s * 0.43)
      else
        love.graphics.setColor(0.1, 0.35, 0.8, 0.45)
        love.graphics.circle("fill", cx, cy, s * 0.15)
      end
    end
  end
  -- flechas
  if self.arrows then
    for _, ar in ipairs(self.arrows) do self:arrow(ar[1], ar[2], ar[3]) end
  end
  -- etiquetas
  if self.labels then
    for _, lb in ipairs(self.labels) do
      local cx, cy = self:center(lb.sq)
      love.graphics.setColor(0.07, 0.09, 0.13, 0.85)
      love.graphics.circle("fill", cx, cy, s * 0.3)
      A.text(lb.text, cx, cy - A.font(30):getHeight() / 2, 30, col.gold, "center")
    end
  end
  -- pieza en movimiento
  if an then
    local k = math.min(1, an.t / an.dur)
    k = k * k * (3 - 2 * k)
    local x1, y1 = self:center(an.from)
    local x2, y2 = self:center(an.to)
    Bd.drawPiece(an.piece, x1 + (x2 - x1) * k, y1 + (y2 - y1) * k, s * 0.9)
  end
  if dragSq then
    Bd.drawPiece(pos.b[dragSq], self.drag.x, self.drag.y - s * 0.25, s * 1.15)
  end
  -- cursor de teclado / mando
  if A.mode ~= "touch" and self.cursor and self.showCursor then
    local x, y = self:xy(self.cursor)
    local l = s * 0.28
    love.graphics.setLineWidth(5)
    for pass = 1, 2 do
      if pass == 1 then love.graphics.setColor(0, 0, 0, 0.6); love.graphics.setLineWidth(8)
      else love.graphics.setColor(1, 1, 1, 1); love.graphics.setLineWidth(4) end
      local a, b = x + 3, y + 3
      local c, d = x + s - 3, y + s - 3
      love.graphics.line(a, b + l, a, b, a + l, b)
      love.graphics.line(c - l, b, c, b, c, b + l)
      love.graphics.line(a, d - l, a, d, a + l, d)
      love.graphics.line(c - l, d, c, d, c, d - l)
    end
  end
end

function Bd:update(dt)
  if self.anim then
    self.anim.t = self.anim.t + dt
    if self.anim.t >= self.anim.dur then self.anim = nil end
  end
end

function Bd:animate(m, dur)
  self.anim = { from = m.from, to = m.to, piece = m.promo and (m.promo * (m.p > 0 and 1 or -1)) or m.p, t = 0, dur = dur or 0.2 }
  self.last = { m.from, m.to }
end

-- Jugadas disponibles para el usuario (nil = tablero bloqueado)
function Bd:setMoves(moves)
  self.moves = moves
  self.sel, self.targets, self.drag = nil, {}, nil
end

function Bd:select(sq)
  self.sel, self.targets = nil, {}
  if not self.moves then return false end
  local any = false
  for _, m in ipairs(self.moves) do
    if m.from == sq then self.targets[m.to] = self.targets[m.to] or m; any = true end
  end
  if any then self.sel = sq end
  return any
end

-- Toque sobre una casilla. Devuelve la jugada elegida, si la hay.
function Bd:tap(sq)
  if not self.moves then return nil end
  if self.sel and self.targets[sq] then
    local m = self.targets[sq]
    self.sel, self.targets = nil, {}
    return m
  end
  if self.sel == sq then
    self.sel, self.targets = nil, {}
    return nil
  end
  if self:select(sq) then A.play("tick") end
  return nil
end

function Bd:pointerDown(px, py)
  local sq = self:sqAt(px, py)
  if not sq then return nil end
  self.cursor = sq
  local was = self.sel
  local m = self:tap(sq)
  if m then return m end
  if self.sel == sq and was ~= sq then
    self.drag = { x = px, y = py, sx = px, sy = py, moved = false }
  end
  return nil
end

function Bd:pointerMove(px, py)
  local d = self.drag
  if d then
    d.x, d.y = px, py
    if abs(px - d.sx) + abs(py - d.sy) > self.sq * 0.25 then d.moved = true end
  end
end

function Bd:pointerUp(px, py)
  local d = self.drag
  self.drag = nil
  if d and d.moved and self.sel then
    local sq = self:sqAt(px, py)
    if sq and self.targets[sq] then
      local m = self.targets[sq]
      self.sel, self.targets = nil, {}
      m.dragged = true
      return m
    end
  end
  return nil
end

function Bd:moveCursor(dx, dy)
  local f, r = self.cursor % 8, floor(self.cursor / 8)
  if self.flip then dx, dy = -dx, -dy end
  f = math.max(0, math.min(7, f + dx))
  r = math.max(0, math.min(7, r + dy))
  self.cursor = f + r * 8
  self.showCursor = true
end

function Bd:cancel()
  if self.sel then
    self.sel, self.targets = nil, {}
    return true
  end
  return false
end

return Bd
