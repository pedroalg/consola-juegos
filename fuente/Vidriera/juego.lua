-- Reglas del juego, sin nada de dibujo ni sonido.
local J = {}
J.__index = J

J.COLS, J.DUO_COLS, J.ROWS, J.HIDDEN = 10, 16, 20, 2 -- 18 filas visibles + 2 ocultas arriba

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

-- n jugadores comparten tablero, marcador y pieza guardada; cada uno lleva su
-- pieza y su cola. Entre dos el tablero es mas ancho.
function J.new(level, random, n)
  local g = setmetatable({}, J)
  n = n or 1
  g.random = random or math.random
  g.cols = n == 2 and J.DUO_COLS or J.COLS
  g.grid = {}
  for y = 1, J.ROWS do g.grid[y] = {} end
  g.startLevel, g.level = level or 1, level or 1
  g.score, g.lines = 0, 0
  g.events = {}
  g.time = 0
  g.players = {}
  for i = 1, n do
    g.players[i] = { i = i, serial = 0, queue = {}, dir = 0, das = 0, combo = -1, fall = 0, lock = 0, resets = 0 }
  end
  for _, me in ipairs(g.players) do g:spawn(me) end
  return g
end

function J:emit(name, data, me)
  self.events[#self.events + 1] = { name = name, data = data, i = me and me.i }
end

function J:fill(me)
  while #me.queue < 7 do
    local bag = { 1, 2, 3, 4, 5, 6, 7 }
    for i = 7, 2, -1 do
      local k = self.random(i)
      bag[i], bag[k] = bag[k], bag[i]
    end
    for _, p in ipairs(bag) do me.queue[#me.queue + 1] = p end
  end
end

function J:fits(p, r, px, py)
  for _, c in ipairs(J.SHAPES[p][r]) do
    local x, y = px + c[1], py + c[2]
    if x < 1 or x > self.cols or y > J.ROWS then return false end
    if y >= 1 and self.grid[y][x] then return false end
  end
  return true
end

function J:spawn(me, piece)
  self:fill(me)
  local p = piece or table.remove(me.queue, 1)
  self:fill(me)
  local center = self.cols * (2 * me.i - 1) / (2 * #self.players)
  local a = { p = p, r = 1, x = math.floor(center - J.SIZE[p] / 2) + 1, y = p == 1 and 0 or 1 }
  me.piece, me.serial = a, me.serial + 1
  me.fall, me.lock, me.resets = 0, 0, 0
  if not self:fits(a.p, a.r, a.x, a.y) then
    self.over = true
    self:emit("fin")
    return
  end
  if self:fits(a.p, a.r, a.x, a.y + 1) then a.y = a.y + 1 end
end

function J:touch(me)
  if me.resets < MAX_RESETS then
    me.lock = 0
    me.resets = me.resets + 1
  end
end

function J:active(me) return me.piece and not self.over and not self.clearing end

function J:shift(me, dx)
  if not self:active(me) then return false end
  local a = me.piece
  if self:fits(a.p, a.r, a.x + dx, a.y) then
    a.x = a.x + dx
    self:touch(me)
    self:emit("mover", nil, me)
    return true
  end
  return false
end

function J:rotate(me, d)
  if not self:active(me) then return end
  local a = me.piece
  if a.p == 2 then return end
  local r = (a.r - 1 + d) % 4 + 1
  for _, k in ipairs(KICKS) do
    local kx = k[1] * (d < 0 and -1 or 1)
    -- subir solo se permite un numero limitado de veces por pieza
    if (k[2] >= 0 or me.resets < MAX_RESETS) and self:fits(a.p, r, a.x + kx, a.y + k[2]) then
      a.r, a.x, a.y = r, a.x + kx, a.y + k[2]
      self:touch(me)
      self:emit("girar", nil, me)
      return true
    end
  end
end

function J:ghostY(me)
  local a = me.piece
  local y = a.y
  while self:fits(a.p, a.r, a.x, y + 1) do y = y + 1 end
  return y
end

function J:drop(me)
  if not self:active(me) then return end
  local a, y = me.piece, self:ghostY(me)
  if self.guest then -- la consola invitada solo la baja: fijarla es cosa de la anfitriona
    if y > a.y then self:emit("caer", nil, me) end
    a.y = y
    return
  end
  self.score = self.score + 2 * (y - a.y)
  a.y = y
  self:emit("caer", nil, me)
  self:settle(me)
end

-- La pieza guardada es de los dos: uno la deja y el otro la puede coger.
function J:swap(me)
  if not self:active(me) or me.swapped or self.guest then return end
  local old = self.held
  self.held = me.piece.p
  self:spawn(me, old)
  me.swapped = true
  self:emit("guardar", nil, me)
end

-- Las piezas de los dos se cruzan sin chocar. Si el tablero cambia y una queda
-- metida dentro de un cristal, sube hasta salir.
function J:unstick(me)
  local a = me.piece
  if not a then return end
  while not self:fits(a.p, a.r, a.x, a.y) do a.y = a.y - 1 end
end

function J:settle(me)
  local a, visible = me.piece, false
  local cells = {}
  for _, c in ipairs(J.SHAPES[a.p][a.r]) do
    local x, y = a.x + c[1], a.y + c[2]
    if y >= 1 then
      self.grid[y][x] = a.p
      cells[#cells + 1] = { x, y }
    end
    if y > J.HIDDEN then visible = true end
  end
  me.piece, me.swapped = nil, false
  for _, o in ipairs(self.players) do self:unstick(o) end
  self:emit("fijar", cells, me)

  local full = {}
  for y = 1, J.ROWS do
    local n = 0
    for x = 1, self.cols do if self.grid[y][x] then n = n + 1 end end
    if n == self.cols then full[#full + 1] = y end
  end
  if #full > 0 then
    me.combo = me.combo + 1
    local pts = ({ 100, 300, 500, 800 })[#full] * self.level + 50 * me.combo * self.level
    self.score = self.score + pts
    self.clearing = { rows = full, t = 0 }
    local colors = {}
    for i, y in ipairs(full) do colors[i] = table.concat(self.grid[y]) end
    self:emit("linea", { rows = full, colors = colors, n = #full, pts = pts, combo = me.combo }, me)
  else
    me.combo = -1
    if not visible then
      self.over = true
      self:emit("fin")
    else
      self:spawn(me)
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
  for _, me in ipairs(self.players) do self:unstick(me) end
  for _, me in ipairs(self.players) do
    if not me.piece and not self.over then self:spawn(me) end
  end
end

function J.interval(level)
  return math.max(0.8 * 0.79 ^ (level - 1), 0.012)
end

-- Una accion suelta de un jugador.
function J:act(me, action)
  if action == "left" then self:shift(me, -1)
  elseif action == "right" then self:shift(me, 1)
  elseif action == "up" then self:drop(me)
  elseif action == "a" then self:rotate(me, 1)
  elseif action == "b" then self:rotate(me, -1)
  elseif action == "hold" then self:swap(me) end
end

-- inputs[i]: { left=bool, right=bool, down=bool }
function J:update(dt, inputs)
  if self.over then return end
  self.time = self.time + dt
  for i, me in ipairs(self.players) do
    if inputs[i] then self:repeats(me, dt, inputs[i]) end
  end
  if self.clearing then
    self.clearing.t = self.clearing.t + dt
    if self.clearing.t >= J.CLEAR_TIME and not self.guest then self:collapse() end
    return
  end
  for i, me in ipairs(self.players) do
    if inputs[i] and not self.over and not self.clearing then self:gravity(me, dt, inputs[i].down) end
  end
end

function J:repeats(me, dt, input)
  local dir = me.dir
  if input.left and not input.right then dir = -1
  elseif input.right and not input.left then dir = 1
  elseif not input.left and not input.right then dir = 0 end
  if dir ~= me.dir then
    me.dir, me.das = dir, 0
  elseif dir ~= 0 then
    me.das = me.das + dt
    while me.das >= DAS + ARR do
      me.das = me.das - ARR
      if not self:shift(me, dir) then break end
      if self.onRepeat then self.onRepeat(dir) end
    end
    me.das = math.min(me.das, DAS + ARR)
  end
end

function J:gravity(me, dt, down)
  local a = me.piece
  if not a then
    if not self.guest then self:spawn(me) end
    return
  end
  local step = J.interval(self.level)
  local soft = down and SOFT < step
  if soft then step = SOFT end
  me.fall = me.fall + dt
  while me.fall >= step do
    me.fall = me.fall - step
    if self:fits(a.p, a.r, a.x, a.y + 1) then
      a.y = a.y + 1
      me.lock = 0
      if soft and not self.guest then self.score = self.score + 1 end
    else
      me.fall = 0
      break
    end
  end
  if not self.guest and not self:fits(a.p, a.r, a.x, a.y + 1) then
    me.lock = me.lock + dt
    if me.lock >= LOCK_DELAY then self:settle(me) end
  end
end

-- El otro se ha ido: el jugador i sigue solo en el mismo tablero.
function J:leave(i)
  local me = self.players[i]
  me.i, me.dir, me.das = 1, 0, 0
  self.players = { me }
  self.guest, self.onRepeat = nil, nil
end

-- ---------------------------------------------------------------- red
-- La anfitriona manda la partida entera, unos 450 bytes, y la invitada la copia.
function J:pack()
  local cells = {}
  for y = 1, J.ROWS do
    for x = 1, self.cols do cells[#cells + 1] = self.grid[y][x] or 0 end
  end
  local m = {
    c = table.concat(cells), s = self.score, l = self.lines, v = self.level, h = self.held or 0,
    f = self.clearing and self.clearing.rows, ft = self.clearing and math.floor(self.clearing.t * 1000), p = {},
  }
  for i, me in ipairs(self.players) do
    local a = me.piece
    m.p[i] = {
      n = me.serial, w = me.swapped and 1 or 0, q = table.concat(me.queue, "", 1, 3),
      p = a and a.p or 0, r = a and a.r or 1, x = a and a.x or 0, y = a and a.y or 0,
    }
  end
  return m
end

local function int(v, lo, hi)
  return type(v) == "number" and v % 1 == 0 and v >= lo and v <= hi
end

-- Copia lo recibido. mine es el jugador de esta consola y pending sus acciones que
-- la anfitriona aun no habia visto: se repiten encima, para que no haya retardo.
function J:unpack(m, mine, pending)
  if type(m.c) ~= "string" or #m.c ~= J.ROWS * self.cols or m.c:find("[^0-7]") or type(m.p) ~= "table"
    or not (int(m.s, 0, 1e12) and int(m.l, 0, 1e9) and int(m.v, 1, 1e8) and int(m.h, 0, 7)) then return false end
  for i = 1, #self.players do
    local q = m.p[i]
    if type(q) ~= "table" or not (int(q.n, 0, 1e9) and int(q.p, 0, 7) and int(q.r, 1, 4)
      and int(q.x, -4, self.cols + 4) and int(q.y, -40, J.ROWS)) or type(q.q) ~= "string" or q.q:find("[^1-7]") then return false end
  end
  local rows
  if m.f then
    if type(m.f) ~= "table" or not int(m.ft, 0, 1e5) then return false end
    rows = {}
    for i, y in ipairs(m.f) do
      if not int(y, 1, J.ROWS) then return false end
      rows[i] = y
    end
  end

  for y = 1, J.ROWS do
    for x = 1, self.cols do
      local v = m.c:byte((y - 1) * self.cols + x) - 48
      self.grid[y][x] = v > 0 and v or nil
    end
  end
  self.score, self.lines, self.level = m.s, m.l, m.v
  self.held = m.h > 0 and m.h or nil
  self.clearing = rows and { rows = rows, t = m.ft / 1000 } or nil
  for i, me in ipairs(self.players) do
    local q, old, same = m.p[i], me.piece, m.p[i].n == me.serial
    me.queue = {}
    for d in q.q:gmatch("%d") do me.queue[#me.queue + 1] = tonumber(d) end
    me.swapped = q.w == 1
    if q.p == 0 then me.piece = nil
    else
      local a = { p = q.p, r = q.r, x = q.x, y = q.y }
      -- la mia va una pizca por delante: no la devuelvo arriba por tan poco
      if i == mine and same and old and #pending == 0 and old.y > a.y and old.y - a.y <= 2
        and self:fits(a.p, a.r, a.x, old.y) and self:fits(a.p, a.r, a.x, old.y - 1) then a.y = old.y end
      me.piece = a
    end
    if not same then me.fall, me.lock, me.resets = 0, 0, 0 end
    me.serial = q.n
  end
  local events = self.events -- repetir no vuelve a sonar
  self.events = {}
  for _, action in ipairs(pending) do self:act(self.players[mine], action) end
  self.events = events
  return true
end

return J
