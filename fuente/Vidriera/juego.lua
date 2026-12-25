-- Reglas del juego, sin nada de dibujo ni sonido.
local J = {}
J.__index = J

J.COLS, J.ROWS, J.HIDDEN = 10, 20, 2 -- 18 filas visibles + 2 ocultas arriba

local LOCK_DELAY, MAX_RESETS = 0.5, 15
local DAS, ARR, SOFT = 0.17, 0.045, 0.04
J.CLEAR_TIME = 0.32

local BASE = {
  { ".....", ".....", ".####", ".....", "....." },
  { "##", "##" },
  { ".#.", "###", "..." },
  { ".##", "##.", "..." },
  { "##.", ".##", "..." },
  { "#..", "###", "..." },
  { "..#", "###", "..." },
}

-- J.SHAPES[pieza][giro] = lista de {x, y} dentro de su caja (base 0)
J.SHAPES, J.SIZE = {}, {}
for p, rows in ipairs(BASE) do
  local n = #rows
  local cells = {}
  for y, row in ipairs(rows) do
    for x = 1, n do
      if row:sub(x, x) == "#" then cells[#cells + 1] = { x - 1, y - 1 } end
    end
  end
  J.SIZE[p], J.SHAPES[p] = n, {}
  for r = 1, 4 do
    J.SHAPES[p][r] = cells
    local turned = {}
    for i, c in ipairs(cells) do turned[i] = { n - 1 - c[2], c[1] } end
    cells = turned
  end
end

local KICKS = {
  { 0, 0 }, { -1, 0 }, { 1, 0 }, { 0, 1 }, { -1, 1 }, { 1, 1 },
  { 0, -1 }, { -1, -1 }, { 1, -1 }, { -2, 0 }, { 2, 0 }, { 0, -2 },
}

function J.new(level, random)
  local g = setmetatable({}, J)
  g.random = random or math.random
  g.grid = {}
  for y = 1, J.ROWS do g.grid[y] = {} end
  g.startLevel, g.level = level or 1, level or 1
  g.score, g.lines, g.combo = 0, 0, -1
  g.queue, g.events = {}, {}
  g.dir, g.das = 0, 0
  g.time = 0
  g:spawn()
  return g
end

function J:emit(name, data)
  self.events[#self.events + 1] = { name = name, data = data }
end

function J:fill()
  while #self.queue < 7 do
    local bag = { 1, 2, 3, 4, 5, 6, 7 }
    for i = 7, 2, -1 do
      local k = self.random(i)
      bag[i], bag[k] = bag[k], bag[i]
    end
    for _, p in ipairs(bag) do self.queue[#self.queue + 1] = p end
  end
end

function J:fits(p, r, px, py)
  for _, c in ipairs(J.SHAPES[p][r]) do
    local x, y = px + c[1], py + c[2]
    if x < 1 or x > J.COLS or y > J.ROWS then return false end
    if y >= 1 and self.grid[y][x] then return false end
  end
  return true
end

function J:spawn(piece)
  self:fill()
  local p = piece or table.remove(self.queue, 1)
  self:fill()
  local n = J.SIZE[p]
  self.piece = {
    p = p, r = 1,
    x = math.floor((J.COLS - n) / 2) + 1,
    y = p == 1 and 0 or 1,
  }
  if p == 1 then self.piece.x = 3 end
  self.fall, self.lock, self.resets = 0, 0, 0
  local a = self.piece
  if not self:fits(a.p, a.r, a.x, a.y) then
    self.over = true
    self:emit("fin")
    return
  end
  if self:fits(a.p, a.r, a.x, a.y + 1) then a.y = a.y + 1 end
end

function J:touch()
  if self.resets < MAX_RESETS then
    self.lock = 0
    self.resets = self.resets + 1
  end
end

function J:active() return self.piece and not self.over and not self.clearing end

function J:shift(dx)
  if not self:active() then return false end
  local a = self.piece
  if self:fits(a.p, a.r, a.x + dx, a.y) then
    a.x = a.x + dx
    self:touch()
    self:emit("mover")
    return true
  end
  return false
end

function J:rotate(d)
  if not self:active() then return end
  local a = self.piece
  if a.p == 2 then return end
  local r = (a.r - 1 + d) % 4 + 1
  for _, k in ipairs(KICKS) do
    local kx = k[1] * (d < 0 and -1 or 1)
    -- subir solo se permite un numero limitado de veces por pieza
    if (k[2] >= 0 or self.resets < MAX_RESETS) and self:fits(a.p, r, a.x + kx, a.y + k[2]) then
      a.r, a.x, a.y = r, a.x + kx, a.y + k[2]
      self:touch()
      self:emit("girar")
      return true
    end
  end
end

function J:ghostY()
  local a = self.piece
  local y = a.y
  while self:fits(a.p, a.r, a.x, y + 1) do y = y + 1 end
  return y
end

function J:drop()
  if not self:active() then return end
  local a, y = self.piece, self:ghostY()
  self.score = self.score + 2 * (y - a.y)
  a.y = y
  self:emit("caer")
  self:settle()
end

function J:swap()
  if not self:active() or self.swapped then return end
  local old = self.held
  self.held = self.piece.p
  self:spawn(old)
  self.swapped = true
  self:emit("guardar")
end

function J:settle()
  local a, visible = self.piece, false
  local cells = {}
  for _, c in ipairs(J.SHAPES[a.p][a.r]) do
    local x, y = a.x + c[1], a.y + c[2]
    if y >= 1 then
      self.grid[y][x] = a.p
      cells[#cells + 1] = { x, y }
    end
    if y > J.HIDDEN then visible = true end
  end
  self.piece, self.swapped = nil, false
  self:emit("fijar", cells)

  local full = {}
  for y = 1, J.ROWS do
    local n = 0
    for x = 1, J.COLS do if self.grid[y][x] then n = n + 1 end end
    if n == J.COLS then full[#full + 1] = y end
  end
  if #full > 0 then
    self.combo = self.combo + 1
    local pts = ({ 100, 300, 500, 800 })[#full] * self.level + 50 * self.combo * self.level
    self.score = self.score + pts
    self.clearing = { rows = full, t = 0 }
    self:emit("linea", { rows = full, n = #full, pts = pts, combo = self.combo })
  else
    self.combo = -1
    if not visible then
      self.over = true
      self:emit("fin")
    else
      self:spawn()
    end
  end
end

function J:collapse()
  for _, y in ipairs(self.clearing.rows) do
    table.remove(self.grid, y)
    table.insert(self.grid, 1, {})
  end
  self.lines = self.lines + #self.clearing.rows
  self.clearing = nil
  local lvl = self.startLevel + math.floor(self.lines / 10)
  if lvl > self.level then
    self.level = lvl
    self:emit("nivel", lvl)
  end
  self:spawn()
end

function J.interval(level)
  return math.max(0.8 * 0.79 ^ (level - 1), 0.012)
end

-- input: { left=bool, right=bool, down=bool }
function J:update(dt, input)
  if self.over then return end
  self.time = self.time + dt

  local dir = self.dir
  if input.left and not input.right then dir = -1
  elseif input.right and not input.left then dir = 1
  elseif not input.left and not input.right then dir = 0 end
  if dir ~= self.dir then
    self.dir, self.das = dir, 0
  elseif dir ~= 0 then
    self.das = self.das + dt
    while self.das >= DAS + ARR do
      self.das = self.das - ARR
      if not self:shift(dir) then break end
    end
    self.das = math.min(self.das, DAS + ARR)
  end

  if self.clearing then
    self.clearing.t = self.clearing.t + dt
    if self.clearing.t >= J.CLEAR_TIME then self:collapse() end
    return
  end

  local a = self.piece
  if not a then return end
  local step = J.interval(self.level)
  local soft = input.down and SOFT < step
  if soft then step = SOFT end
  self.fall = self.fall + dt
  while self.fall >= step do
    self.fall = self.fall - step
    if self:fits(a.p, a.r, a.x, a.y + 1) then
      a.y = a.y + 1
      self.lock = 0
      if soft then self.score = self.score + 1 end
    else
      self.fall = 0
      break
    end
  end
  if not self:fits(a.p, a.r, a.x, a.y + 1) then
    self.lock = self.lock + dt
    if self.lock >= LOCK_DELAY then self:settle() end
  end
end

return J
