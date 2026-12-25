-- VIDRIERA: piezas de cristal que caen. LÖVE 11.5
local J = require("juego")
local A = require("arte")
local lg = love.graphics

local W, H = 1280, 720
local CELL = 36
local BX, BY = (W - J.COLS * CELL) / 2, 36
local BW, BH = J.COLS * CELL, (J.ROWS - J.HIDDEN) * CELL

local scale, ox, oy = 1, 0, 0
local fonts = {}
local state = "titulo" -- titulo | jugando | pausa | fin
local game, startLevel, menuSel = nil, 1, 1
local best = { score = 0, lines = 0 }
local newRecord = false
local muteMusic, muteFx = false, false
local sfx, music = {}, nil
local parts, pops = {}, {}
local shake, flash, clock, lit, glory = 0, 0, 0, 0, 0 -- glory: el rosetón entero encendido
local overT = 0

-- ---------------------------------------------------------------- guardado
local function save()
  love.filesystem.write("datos.txt", string.format("%d %d %d %d %d",
    best.score, best.lines, muteMusic and 1 or 0, muteFx and 1 or 0, startLevel))
end

local function load()
  local s = love.filesystem.read("datos.txt")
  if not s then return end
  local v = {}
  for n in s:gmatch("%d+") do v[#v + 1] = tonumber(n) end
  best.score, best.lines = v[1] or 0, v[2] or 0
  muteMusic, muteFx = v[3] == 1, v[4] == 1
  startLevel = math.max(1, math.min(10, v[5] or 1))
end

-- ---------------------------------------------------------------- sonido
local function play(name, vol, pitch)
  local s = sfx[name]
  if muteFx or not s then return end
  s:stop()
  s:setVolume(vol or 0.7)
  s:setPitch(pitch or 1)
  s:play()
end

local function refreshMusic()
  if not music then return end
  music:setVolume(state == "jugando" and 0.38 or 0.2)
  if muteMusic then music:pause()
  elseif not music:isPlaying() then music:play() end
end

-- ---------------------------------------------------------------- pantalla
local function layout()
  local w, h = lg.getDimensions()
  scale = math.min(w / W, h / H)
  ox, oy = (w - W * scale) / 2, (h - H * scale) / 2
  local dpi = math.max(1, scale * lg.getDPIScale())
  -- s y l: rotulos goticos; m y n: Baloo, porque las cifras de la gotica se leen mal
  local fell, baloo = "font/IMFeENrm28P.ttf", "font/baloo2-bold.ttf"
  for name, f in pairs({ s = { fell, 21 }, l = { fell, 39 }, m = { baloo, 23 }, n = { baloo, 34 } }) do
    fonts[name] = lg.newFont(f[1], f[2], "normal", dpi)
  end
end

local function setState(s)
  state, menuSel = s, 1
  refreshMusic()
end

local function start()
  game = J.new(startLevel, love.math.random)
  parts, pops, shake, flash, lit, glory, newRecord = {}, {}, 0, 0, 0, 0, false
  save()
  setState("jugando")
  play("nivel", 0.4)
end

local function pause()
  if state == "jugando" then setState("pausa") end
end

-- ---------------------------------------------------------------- menus
local function onOff(v) return v and "no" or "sí" end

local function menuItems()
  if state == "titulo" then
    return {
      { "Jugar", start },
      { "Nivel inicial   <  " .. startLevel .. "  >", function() startLevel = startLevel % 10 + 1 end,
        function(d) startLevel = (startLevel - 1 + d) % 10 + 1 end },
      { "Música: " .. onOff(muteMusic), function() muteMusic = not muteMusic refreshMusic() save() end },
      { "Efectos: " .. onOff(muteFx), function() muteFx = not muteFx save() end },
    }, 336
  elseif state == "pausa" then
    return {
      { "Seguir", function() setState("jugando") end },
      { "Música: " .. onOff(muteMusic), function() muteMusic = not muteMusic refreshMusic() save() end },
      { "Efectos: " .. onOff(muteFx), function() muteFx = not muteFx save() end },
      { "Empezar de nuevo", start },
      { "Salir al título", function() setState("titulo") end },
    }, 270
  elseif state == "fin" then
    return {
      { "Otra partida", start },
      { "Salir al título", function() setState("titulo") end },
    }, 440
  end
end

local ITEM_W, ITEM_H, ITEM_GAP = 336, 58, 10

local function menuAct(action)
  local items = menuItems()
  if not items or (state == "fin" and overT < 0.7) then return end
  if action == "up" then menuSel = (menuSel - 2) % #items + 1 play("menu", 0.4)
  elseif action == "down" then menuSel = menuSel % #items + 1 play("menu", 0.4)
  elseif action == "left" or action == "right" then
    local f = items[menuSel][3]
    if f then f(action == "left" and -1 or 1) play("menu", 0.4) end
  elseif action == "a" then
    play("menu", 0.5, 1.3)
    items[menuSel][2]()
  elseif action == "pause" and state == "pausa" then
    setState("jugando")
  end
end

local function menuTap(x, y)
  local items, top = menuItems()
  if not items or (state == "fin" and overT < 0.7) then return end
  local lx, ly = (x - ox) / scale, (y - oy) / scale
  for i, it in ipairs(items) do
    local iy = top + (i - 1) * (ITEM_H + ITEM_GAP)
    if math.abs(lx - W / 2) <= ITEM_W / 2 and ly >= iy and ly <= iy + ITEM_H then
      menuSel = i
      if it[3] and lx < W / 2 then it[3](-1) play("menu", 0.4) else menuAct("a") end
      return
    end
  end
end

-- ---------------------------------------------------------------- entrada
local held = { left = {}, right = {}, down = {} }
local function isHeld(a) return next(held[a]) ~= nil end

local function press(action, source)
  if held[action] then held[action][source] = true end
  if state ~= "jugando" then return menuAct(action) end
  if action == "left" then game:shift(-1)
  elseif action == "right" then game:shift(1)
  elseif action == "up" then game:drop()
  elseif action == "a" then game:rotate(1)
  elseif action == "b" then game:rotate(-1)
  elseif action == "hold" then game:swap()
  elseif action == "pause" then pause() end
end

local function release(action, source)
  if held[action] then held[action][source] = nil end
end

local function releaseAll()
  for _, t in pairs(held) do for k in pairs(t) do t[k] = nil end end
end

local KEYS = {
  left = "left", a = "left", right = "right", d = "right", down = "down", s = "down",
  up = "up", w = "up", space = "a", z = "a", ["return"] = "a", kpenter = "a",
  x = "b", c = "hold", lshift = "hold", rshift = "hold", escape = "pause", p = "pause",
}
local PAD = {
  dpleft = "left", dpright = "right", dpdown = "down", dpup = "up",
  a = "a", b = "b", x = "b", y = "hold", leftshoulder = "hold", rightshoulder = "hold",
  start = "pause", back = "pause",
}

-- botones tactiles
local touchOS = love.system.getOS() == "iOS" or love.system.getOS() == "Android"
local showPad = false
local touchMode = touchOS -- para elegir el texto de ayuda
local touches = {}

local function padButtons()
  local w, h = lg.getDimensions()
  local sx, sy, sw, sh = love.window.getSafeArea()
  local u = math.min(math.min(w, h) / 100, 4.2)
  local r, m = 8 * u, 4 * u
  local L, R, B, T = sx + m, sx + sw - m, sy + sh - m, sy + m
  local cx, cy = L + 23 * u, B - 23 * u
  return {
    { "left", cx - 15 * u, cy, r }, { "right", cx + 15 * u, cy, r },
    { "up", cx, cy - 15 * u, r }, { "down", cx, cy + 15 * u, r },
    { "a", R - r, B - 21 * u, r * 1.1 }, { "b", R - r - 18 * u, B - 10 * u, r },
    { "hold", R - r - 18 * u, B - 30 * u, r },
    { "pause", R - 6 * u, T + 6 * u, 6 * u },
  }, u
end

local function padHit(x, y, onlySlide)
  local hit, bestD
  for _, b in ipairs(padButtons()) do
    if not onlySlide or held[b[1]] then
      local d = math.sqrt((x - b[2]) ^ 2 + (y - b[3]) ^ 2)
      if d <= b[4] * 1.3 and (not bestD or d < bestD) then hit, bestD = b[1], d end
    end
  end
  return hit
end

function love.keypressed(key, _, rep)
  showPad, touchMode = false, false
  -- las combinaciones con Cmd son de la Consola
  if rep or love.keyboard.isDown("lgui", "rgui") then return end
  if KEYS[key] then press(KEYS[key], "k" .. key) end
end

function love.keyreleased(key)
  if KEYS[key] then release(KEYS[key], "k" .. key) end
end

function love.gamepadpressed(_, b)
  showPad, touchMode = false, false
  if PAD[b] then press(PAD[b], "g" .. b) end
end

function love.gamepadreleased(_, b)
  if PAD[b] then release(PAD[b], "g" .. b) end
end

local axis = {}
local function axisSet(name, on)
  if on and not axis[name] then
    axis[name], showPad, touchMode = true, false, false
    -- con el stick, arriba solo mueve el menu: evita caidas sin querer
    if name ~= "up" or state ~= "jugando" then press(name, "eje") end
  elseif not on and axis[name] then
    axis[name] = nil
    release(name, "eje")
  end
end

function love.gamepadaxis(_, ax, v)
  if ax == "leftx" then
    axisSet("left", v < (axis.left and -0.35 or -0.55))
    axisSet("right", v > (axis.right and 0.35 or 0.55))
  elseif ax == "lefty" then
    axisSet("up", v < (axis.up and -0.35 or -0.55))
    axisSet("down", v > (axis.down and 0.4 or 0.65))
  end
end

function love.joystickremoved()
  axis = {}
  releaseAll()
  pause()
end

function love.touchpressed(id, x, y)
  local was = showPad
  showPad, touchMode = touchOS, touchOS
  if state ~= "jugando" then return menuTap(x, y) end
  if not was then return end -- el primer toque solo muestra los botones
  local b = padHit(x, y)
  if b then
    touches[id] = b
    press(b, id)
  end
end

function love.touchmoved(id, x, y)
  local cur = touches[id]
  if not cur or not held[cur] or state ~= "jugando" then return end
  local b = padHit(x, y, true)
  if b and b ~= cur then
    release(cur, id)
    touches[id] = b
    press(b, id)
  end
end

function love.touchreleased(id)
  if touches[id] then release(touches[id], id) end
  touches[id] = nil
end

function love.mousepressed(x, y, b, istouch)
  if not istouch and b == 1 then menuTap(x, y) end
end

function love.mousemoved(x, y, _, _, istouch)
  if istouch then return end
  local items, top = menuItems()
  if not items then return end
  local lx, ly = (x - ox) / scale, (y - oy) / scale
  for i = 1, #items do
    local iy = top + (i - 1) * (ITEM_H + ITEM_GAP)
    if math.abs(lx - W / 2) <= ITEM_W / 2 and ly >= iy and ly <= iy + ITEM_H then menuSel = i end
  end
end

function love.focus(f)
  if not f then releaseAll() touches = {} pause() end
end

function love.visible(v)
  if not v then releaseAll() touches = {} pause() end
end

function love.resize() layout() end

-- ---------------------------------------------------------------- efectos
local function cellXY(x, y) return BX + (x - 1) * CELL, BY + (y - 1 - J.HIDDEN) * CELL end

local function shatter(rows, n)
  for _, y in ipairs(rows) do
    for x = 1, J.COLS do
      local p = game.grid[y][x]
      local px, py = cellXY(x, y)
      for _ = 1, 4 do
        local a, v = love.math.random() * 6.28, 60 + love.math.random() * (120 + 70 * n)
        parts[#parts + 1] = {
          x = px + love.math.random() * CELL, y = py + love.math.random() * CELL,
          vx = math.cos(a) * v, vy = math.sin(a) * v - 120, p = p, t = 0,
          life = 0.5 + love.math.random() * 0.6, s = 5 + love.math.random() * 9,
          r = a, vr = (love.math.random() - 0.5) * 14,
        }
      end
    end
  end
end

local NAMES = { "", "DOBLE", "TRIPLE", "¡VITRAL!" }

local function handle(ev)
  local n, d = ev.name, ev.data
  if n == "mover" then play("mover", 0.4)
  elseif n == "girar" then play("girar", 0.5)
  elseif n == "fijar" then play("fijar", 0.5)
  elseif n == "caer" then play("caer", 0.5) shake = math.max(shake, 4)
  elseif n == "guardar" then play("guardar", 0.6)
  elseif n == "linea" then
    play(d.n == 4 and "vitral" or "linea", 0.8, 1 + math.min(d.combo, 8) * 0.06)
    shatter(d.rows, d.n)
    shake = 3 + d.n * 2.5
    flash = d.n == 4 and 0.5 or 0.12 * d.n
    glory = math.max(glory, d.n * 0.25)
    local _, y = cellXY(1, d.rows[1])
    local text = NAMES[d.n]
    if d.combo > 0 then text = text .. (text ~= "" and "  " or "") .. "x" .. (d.combo + 1) end
    pops[#pops + 1] = { text = text, pts = "+" .. d.pts, y = math.max(BY + 50, y), t = 0 }
  elseif n == "nivel" then
    play("nivel", 0.7)
    glory = 1
    pops[#pops + 1] = { text = "NIVEL " .. d, pts = "", y = BY + BH * 0.4, t = 0 }
  elseif n == "fin" then
    play("fin", 0.7)
    newRecord = game.score > best.score
    best.score = math.max(best.score, game.score)
    best.lines = math.max(best.lines, game.lines)
    save()
    overT = 0
    setState("fin")
  end
end

-- ---------------------------------------------------------------- bucle
function love.load()
  load()
  A.load()
  layout()
  for _, n in ipairs({ "mover", "girar", "fijar", "caer", "guardar", "linea", "vitral", "nivel", "fin", "menu" }) do
    sfx[n] = love.audio.newSource("sonido/" .. n .. ".wav", "static")
  end
  music = love.audio.newSource("sonido/musica.ogg", "stream")
  music:setLooping(true)
  refreshMusic()
end

local input = {}
function love.update(dt)
  dt = math.min(dt, 0.05)
  clock = clock + dt
  if state == "pausa" then return end
  if state == "fin" then overT = overT + dt end
  if state == "jugando" then
    input.left, input.right, input.down = isHeld("left"), isHeld("right"), isHeld("down")
    game:update(dt, input)
  end
  if game and #game.events > 0 then
    local evs = game.events
    game.events = {}
    for _, ev in ipairs(evs) do handle(ev) end
  end
  if game then
    local target = game.lines % 10
    if target < lit then lit = math.max(target, lit - dt * 14) else lit = math.min(target, lit + dt * 5) end
  end
  shake = math.max(0, shake - dt * 40)
  flash = math.max(0, flash - dt * 1.4)
  glory = math.max(0, glory - dt * 0.8)
  for i = #parts, 1, -1 do
    local q = parts[i]
    q.t = q.t + dt
    if q.t > q.life then table.remove(parts, i)
    else
      q.vy = q.vy + 900 * dt
      q.x, q.y, q.r = q.x + q.vx * dt, q.y + q.vy * dt, q.r + q.vr * dt
    end
  end
  for i = #pops, 1, -1 do
    pops[i].t = pops[i].t + dt
    if pops[i].t > 1.2 then table.remove(pops, i) end
  end
end

-- ---------------------------------------------------------------- dibujo
local function text(s, font, x, y, w, align, r, g, b, a)
  lg.setFont(fonts[font])
  lg.setColor(0, 0, 0, 0.5 * (a or 1))
  lg.printf(s, x + 1.5, y + 2, w, align)
  lg.setColor(r or 1, g or 1, b or 1, a or 1)
  lg.printf(s, x, y, w, align)
end

local function panel(x, y, w, h)
  lg.setColor(0.035, 0.03, 0.08, 0.88)
  lg.rectangle("fill", x + 4, y + 4, w - 8, h - 8)
  A.frame("panel", x, y, w, h, 0.27)
end

local function pieceIn(p, cx, cy, s, alpha)
  local x0, y0, x1, y1 = 9, 9, -1, -1
  for _, c in ipairs(J.SHAPES[p][1]) do
    x0, x1 = math.min(x0, c[1]), math.max(x1, c[1])
    y0, y1 = math.min(y0, c[2]), math.max(y1, c[2])
  end
  for _, c in ipairs(J.SHAPES[p][1]) do
    A.glass(cx + (c[1] - (x0 + x1 + 1) / 2) * s, cy + (c[2] - (y0 + y1 + 1) / 2) * s, s, p, alpha)
  end
end

local function fmt(n)
  local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse()
  return (s:gsub("^ ", ""))
end

local function drawBoard()
  lg.setColor(0.025, 0.025, 0.065, 0.94)
  lg.rectangle("fill", BX - 6, BY - 6, BW + 12, BH + 12)
  local t = 14.5 -- la moldura rodea justo el tablero
  A.frame("board", BX - t, BY - t, BW + 2 * t, BH + 2 * t, 0.38)
  -- las esquinas asoman un poco dentro: se apagan para no confundirlas con piezas
  lg.setColor(0.025, 0.025, 0.065, 0.72)
  lg.rectangle("fill", BX, BY, BW, BH)
  lg.setLineWidth(1)
  lg.setColor(0.5, 0.55, 0.85, 0.13)
  for x = 1, J.COLS - 1 do lg.line(BX + x * CELL, BY, BX + x * CELL, BY + BH) end
  for y = 1, J.ROWS - J.HIDDEN - 1 do lg.line(BX, BY + y * CELL, BX + BW, BY + y * CELL) end

  local clearing = {}
  if game.clearing then for _, y in ipairs(game.clearing.rows) do clearing[y] = true end end
  for y = J.HIDDEN + 1, J.ROWS do
    for x = 1, J.COLS do
      local p = game.grid[y][x]
      if p then
        local px, py = cellXY(x, y)
        if clearing[y] then
          local k = game.clearing.t / J.CLEAR_TIME
          A.glass(px, py, CELL, p, 1 - k, 0.8)
          A.glass(px, py, CELL, A.WHITE, (1 - k) * 0.85, 0.6)
        else
          A.glass(px, py, CELL, p, 1)
          if state == "fin" and y > J.ROWS - overT * 30 then
            lg.setColor(0.05, 0.05, 0.12, 0.6)
            lg.rectangle("fill", px, py, CELL, CELL)
          end
        end
      end
    end
  end

  local a = game.piece
  if a and state ~= "fin" then
    local gy = game:ghostY()
    local c = A.COLORS[a.p]
    for _, q in ipairs(J.SHAPES[a.p][a.r]) do
      if gy + q[2] > J.HIDDEN then
        local px, py = cellXY(a.x + q[1], gy + q[2])
        A.glass(px, py, CELL, a.p, 0.22)
        lg.setColor(c[1], c[2], c[3], 0.75)
        lg.setLineWidth(2)
        lg.rectangle("line", px + 3, py + 3, CELL - 6, CELL - 6, 3)
      end
    end
    for _, q in ipairs(J.SHAPES[a.p][a.r]) do
      if a.y + q[2] > J.HIDDEN then
        local px, py = cellXY(a.x + q[1], a.y + q[2])
        A.glass(px, py, CELL, a.p, 1, 0.22)
      end
    end
  end
end

local function drawSides()
  local lx, rx, w = BX - 214, BX + BW + 24, 190
  panel(lx, BY, w, 126)
  text("GUARDADA", "s", lx, BY + 12, w, "center", 0.85, 0.78, 0.62)
  if game.held then pieceIn(game.held, lx + w / 2, BY + 78, 30, game.swapped and 0.35 or 1) end

  panel(lx, BY + 140, w, 186)
  local rows = { { "PUNTOS", fmt(game.score) }, { "LÍNEAS", game.lines }, { "NIVEL", game.level } }
  for i, r in ipairs(rows) do
    local y = BY + 150 + (i - 1) * 55
    text(r[1], "s", lx, y, w, "center", 0.85, 0.78, 0.62)
    text(r[2], "m", lx, y + 17, w, "center")
  end

  panel(rx, BY, w, 326)
  text("SIGUIENTES", "s", rx, BY + 12, w, "center", 0.85, 0.78, 0.62)
  pieceIn(game.queue[1], rx + w / 2, BY + 88, 34)
  pieceIn(game.queue[2], rx + w / 2, BY + 184, 26, 0.85)
  pieceIn(game.queue[3], rx + w / 2, BY + 268, 26, 0.7)
end

local function drawMenu()
  local items, top = menuItems()
  if not items then return end
  for i, it in ipairs(items) do
    local x, y = W / 2 - ITEM_W / 2, top + (i - 1) * (ITEM_H + ITEM_GAP)
    local sel = i == menuSel
    if sel then lg.setColor(0.90, 0.64, 0.20, 0.97) else lg.setColor(0.05, 0.045, 0.12, 0.90) end
    lg.rectangle("fill", x + 2, y + 2, ITEM_W - 4, ITEM_H - 4)
    if sel then
      lg.setColor(1, 0.86, 0.50, 0.55)
      lg.rectangle("fill", x + 2, y + 2, ITEM_W - 4, ITEM_H * 0.45)
    end
    A.frame("panel", x, y, ITEM_W, ITEM_H, 0.13, sel and 1 or 0.75)
    lg.setFont(fonts.m)
    if sel then lg.setColor(0.08, 0.06, 0.12) else lg.setColor(1, 1, 1) end
    lg.printf(it[1], x, y + ITEM_H / 2 - fonts.m:getHeight() / 2, ITEM_W, "center")
  end
end

local function arrow(x, y, s, ang)
  lg.push()
  lg.translate(x, y)
  lg.rotate(ang)
  lg.polygon("fill", s, 0, -s * 0.6, -s * 0.8, -s * 0.6, s * 0.8)
  lg.pop()
end

local function turnIcon(x, y, r, dir)
  lg.push()
  lg.translate(x, y)
  lg.scale(dir, 1)
  lg.setLineWidth(r * 0.28)
  lg.arc("line", "open", 0, 0, r, -math.pi * 0.95, math.pi * 0.35, 24)
  local a = math.pi * 0.35
  arrow(math.cos(a) * r, math.sin(a) * r, r * 0.55, a + math.pi / 2)
  lg.pop()
end

local function drawPad()
  if not (touchOS and showPad and state == "jugando") then return end
  local down = {}
  for _, b in pairs(touches) do down[b] = true end
  local bs, u = padButtons()
  for _, b in ipairs(bs) do
    local n, x, y, r = b[1], b[2], b[3], b[4]
    lg.setColor(0.10, 0.10, 0.22, 0.45)
    if down[n] then lg.setColor(0.93, 0.70, 0.25, 0.6) end
    lg.circle("fill", x, y, r, 40)
    lg.setColor(1, 1, 1, 0.45)
    lg.setLineWidth(math.max(1, u * 0.4))
    lg.circle("line", x, y, r, 40)
    lg.setColor(1, 1, 1, 0.8)
    if n == "left" then arrow(x, y, r * 0.45, math.pi)
    elseif n == "right" then arrow(x, y, r * 0.45, 0)
    elseif n == "down" then arrow(x, y, r * 0.45, math.pi / 2)
    elseif n == "up" then -- caida directa: flecha contra el suelo
      arrow(x, y - r * 0.12, r * 0.42, math.pi / 2)
      lg.rectangle("fill", x - r * 0.42, y + r * 0.4, r * 0.84, r * 0.14)
    elseif n == "a" then turnIcon(x, y, r * 0.42, 1)
    elseif n == "b" then turnIcon(x, y, r * 0.42, -1)
    elseif n == "hold" then -- caja
      lg.setLineWidth(r * 0.13)
      lg.rectangle("line", x - r * 0.42, y - r * 0.12, r * 0.84, r * 0.5)
      arrow(x, y - r * 0.28, r * 0.26, math.pi / 2)
    elseif n == "pause" then
      lg.rectangle("fill", x - r * 0.35, y - r * 0.4, r * 0.22, r * 0.8)
      lg.rectangle("fill", x + r * 0.13, y - r * 0.4, r * 0.22, r * 0.8)
    end
  end
end

function love.draw()
  local w, h = lg.getDimensions()
  lg.clear(0.055, 0.05, 0.12)
  -- el fondo ocupa toda la pantalla, tambien fuera del area de juego
  local title = state == "titulo"
  A.cathedral(w, h, title and 0.85 or 0.22, clock)
  if title then A.dust(w, h, clock)
  else A.rose(w / 2, h / 2, math.max(w * 0.47, h * 0.62), lit, clock, glory) end

  lg.push()
  lg.translate(ox, oy)
  lg.scale(scale)
  if title then
    local iw, _ = A.logo:getDimensions()
    local lw = 760
    lg.setColor(1, 1, 1)
    lg.draw(A.logo, W / 2 - lw / 2, 34, 0, lw / iw)
    lg.setBlendMode("add")
    lg.setColor(1, 1, 1, 0.12 + 0.10 * math.sin(clock * 1.6))
    lg.draw(A.logo, W / 2 - lw / 2, 34, 0, lw / iw)
    lg.setBlendMode("alpha")
    text("Completa filas de cristal para romperlas", "m", 0, 240, W, "center", 0.92, 0.90, 0.98)
    text("Récord  " .. fmt(best.score), "m", 0, 278, W, "center", 0.98, 0.82, 0.30)
    drawMenu()
    text(touchMode and "Toca Jugar para empezar" or
      "Pulsa Intro o A   ·   Mover: flechas   ·   Girar: espacio   ·   Soltar: arriba   ·   Guardar: C",
      "s", W / 2 - 480, 640, 960, "center", 0.92, 0.90, 0.98)
  else
    lg.push()
    if shake > 0 and state ~= "pausa" then
      lg.translate((love.math.random() - 0.5) * shake, (love.math.random() - 0.5) * shake)
    end
    drawBoard()
    drawSides()
    for _, q in ipairs(parts) do
      A.shard(q.x, q.y, q.s * 1.3, q.r, q.p, 1 - q.t / q.life)
    end
    for _, q in ipairs(pops) do
      local a = math.min(1, (1.2 - q.t) * 2.5)
      local y = q.y - q.t * 45
      text(q.text, q.text:find("%d") and "n" or "l", BX - 60, y - 42, BW + 120, "center", 1, 0.95, 0.75, a)
      text(q.pts, "m", BX - 60, y, BW + 120, "center", 1, 1, 1, a)
    end
    lg.pop()
    if flash > 0 then
      lg.setColor(1, 0.95, 0.8, flash * 0.7)
      lg.rectangle("fill", BX, BY, BW, BH)
    end
    if state == "pausa" or state == "fin" then
      -- en pausa el tablero se tapa del todo
      lg.setColor(0.03, 0.03, 0.08, state == "pausa" and 0.97 or 0.74)
      lg.rectangle("fill", BX, BY, BW, BH)
      if state == "pausa" then
        text("PAUSA", "l", 0, 170, W, "center", 1, 0.93, 0.78)
      else
        text("FIN DE PARTIDA", "l", 0, 170, W, "center", 1, 0.93, 0.78)
        text(fmt(game.score) .. " puntos", "n", 0, 240, W, "center")
        text(game.lines .. " líneas  ·  nivel " .. game.level, "m", 0, 296, W, "center", 0.86, 0.86, 0.95)
        text(newRecord and "¡Nuevo récord!" or ("Récord  " .. fmt(best.score)), "m", 0, 344, W, "center", 0.98, 0.82, 0.30)
      end
      drawMenu()
    end
  end
  lg.pop()
  drawPad()
end
