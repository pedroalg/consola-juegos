-- VIDRIERA: piezas de cristal que caen. LÖVE 11.5
local J = require("juego")
local A = require("arte")
local N = require("red")
local lg = love.graphics

local W, H = 1280, 720
local CELL = 36
local BY, BH = 36, (J.ROWS - J.HIDDEN) * CELL
local BX, BW -- dependen de las columnas: entre dos el tablero es mas ancho
local function setBoard(cols) BW = cols * CELL BX = (W - BW) / 2 end
setBoard(J.COLS)

local scale, ox, oy = 1, 0, 0
local fonts = {}
local state = "titulo" -- titulo | dobles | espera | jugando | pausa | fin
local mode = "solo" -- solo | local (dos en este aparato) | red (entre dos consolas)
local PLAYER = { { 1, 0.80, 0.32 }, { 0.45, 0.85, 1 } } -- color de cada jugador
local game, startLevel, menuSel = nil, 1, 1
local best, bestDuo = { score = 0, lines = 0 }, { score = 0, lines = 0 }
local newRecord = false
local muteMusic, muteFx = false, false
local sfx, music = {}, nil
local parts, pops = {}, {}
local shake, flash, clock, lit, glory = 0, 0, 0, 0, 0 -- glory: el rosetón entero encendido
local overT = 0

-- ---------------------------------------------------------------- guardado
local function save()
  love.filesystem.write("datos.txt", string.format("%d %d %d %d %d %d %d",
    best.score, best.lines, muteMusic and 1 or 0, muteFx and 1 or 0, startLevel, bestDuo.score, bestDuo.lines))
end

local function load()
  local s = love.filesystem.read("datos.txt")
  if not s then return end
  local v = {}
  for n in s:gmatch("%d+") do v[#v + 1] = tonumber(n) end
  best.score, best.lines = v[1] or 0, v[2] or 0
  muteMusic, muteFx = v[3] == 1, v[4] == 1
  startLevel = math.max(1, math.min(10, v[5] or 1))
  bestDuo.score, bestDuo.lines = v[6] or 0, v[7] or 0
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
-- Con el aparato de pie, los menus usan un lienzo estrecho (MW de ancho) y el tablero sube
-- y crece hasta llenar el ancho, para dejar abajo los botones tactiles.
local vert, MW = false, W
local function view(menu)
  local w, h = lg.getDimensions()
  vert = h > w * 1.15
  MW = vert and 480 or W
  if not vert then
    scale = math.min(w / W, h / H)
    ox, oy = (w - W * scale) / 2, (h - H * scale) / 2
    return
  end
  local ax, ay, aw, ah = love.window.getSafeArea()
  if menu then
    scale = math.min(aw / MW, ah / 780, 1.35)
    ox, oy = ax + (aw - MW * scale) / 2, ay + (ah - 760 * scale) * 0.35
  else
    local u = math.min(math.min(w, h) / 100, 4.2)
    scale = math.min(aw / (BW + 436), (ah - 50 - 48 * u) / H)
    ox, oy = ax + (aw - W * scale) / 2, ay + 50
  end
end

local function layout()
  view(true)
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

local releaseAll

local function begin(m, level)
  mode = m
  game = J.new(level, love.math.random, m == "solo" and 1 or 2)
  game.duo = m ~= "solo"
  setBoard(game.cols)
  if m == "red" and N.me == 2 then
    -- la invitada no reparte piezas: espera a que lleguen las de la anfitriona
    game.guest, game.events, game.over = true, {}, false
    for _, me in ipairs(game.players) do me.piece, me.queue, me.serial = nil, {}, 0 end
    game.onRepeat = function(dir) N.action(dir < 0 and "left" or "right") end
  end
  parts, pops, shake, flash, lit, glory, newRecord = {}, {}, 0, 0, 0, 0, false
  releaseAll()
  save()
  setState("jugando")
  play("nivel", 0.4)
end

local function start() begin("solo", startLevel) end
local function startLocal() begin("local", startLevel) end

local function waitPartner()
  setState("espera")
  N.wait(startLevel) -- si la otra consola ya esperaba, empieza ahora mismo
end

local function again()
  if mode == "red" then waitPartner() elseif mode == "local" then startLocal() else start() end
end

local function pause(remote)
  if state ~= "jugando" then return end
  releaseAll()
  setState("pausa")
  if mode == "red" and not remote then N.sendPause(true) end
end

local function resume(remote)
  if state ~= "pausa" then return end
  setState("jugando")
  if mode == "red" and not remote then N.sendPause(false) end
end

local function toTitle()
  N.quit()
  setState("titulo")
end

local function goAlone()
  game:leave(N.me)
  N.quit()
  mode = "solo"
  setState("jugando")
end

-- ---------------------------------------------------------------- menus
local function onOff(v) return v and "no" or "sí" end

local function menuItems()
  if state == "titulo" then
    return {
      { "Jugar", start },
      { "A dobles", function() setState("dobles") end },
      { "Nivel inicial   <  " .. startLevel .. "  >", function() startLevel = startLevel % 10 + 1 end,
        function(d) startLevel = (startLevel - 1 + d) % 10 + 1 end },
      { "Música: " .. onOff(muteMusic), function() muteMusic = not muteMusic refreshMusic() save() end },
      { "Efectos: " .. onOff(muteFx), function() muteFx = not muteFx save() end },
    }, 318
  elseif state == "dobles" then
    return {
      { "Entre dos consolas", function() if N.ready() then waitPartner() end end },
      { "En este aparato", startLocal },
      { "Volver", toTitle },
    }, 318
  elseif state == "espera" then
    return { { "Cancelar", toTitle } }, 386
  elseif state == "pausa" and N.lost then
    return {
      { "Seguir sin pareja", goAlone },
      { "Salir al título", toTitle },
    }, 350
  elseif state == "pausa" then
    local items = {
      { "Seguir", function() resume() end },
      { "Música: " .. onOff(muteMusic), function() muteMusic = not muteMusic refreshMusic() save() end },
      { "Efectos: " .. onOff(muteFx), function() muteFx = not muteFx save() end },
      { "Empezar de nuevo", again },
      { "Salir al título", toTitle },
    }
    if mode == "red" then table.remove(items, 4) end -- a dobles se empieza de acuerdo, desde el final
    return items, 270
  elseif state == "fin" then
    return {
      { "Otra partida", again },
      { "Salir al título", toTitle },
    }, 440
  end
end

local ITEM_W, ITEM_H, ITEM_GAP = 336, 54, 9
local function itemSize()
  if vert then ITEM_W, ITEM_H, ITEM_GAP = 400, 62, 12 else ITEM_W, ITEM_H, ITEM_GAP = 336, 54, 9 end
end

local function menuAct(action)
  local items = menuItems()
  if not items or (state == "fin" and overT < 0.7) then return end
  menuSel = math.min(menuSel, #items)
  if action == "up" then menuSel = (menuSel - 2) % #items + 1 play("menu", 0.4)
  elseif action == "down" then menuSel = menuSel % #items + 1 play("menu", 0.4)
  elseif action == "left" or action == "right" then
    local f = items[menuSel][3]
    if f then f(action == "left" and -1 or 1) play("menu", 0.4) end
  elseif action == "a" then
    play("menu", 0.5, 1.3)
    items[menuSel][2]()
  elseif action == "pause" then
    if state == "pausa" and not N.lost then resume()
    elseif state == "dobles" or state == "espera" then toTitle() end
  end
end

local function menuTap(x, y)
  local items, top = menuItems()
  if not items or (state == "fin" and overT < 0.7) then return end
  menuSel = math.min(menuSel, #items)
  view(true) itemSize()
  local lx, ly = (x - ox) / scale, (y - oy) / scale
  for i, it in ipairs(items) do
    local iy = top + (i - 1) * (ITEM_H + ITEM_GAP)
    if math.abs(lx - MW / 2) <= ITEM_W / 2 and ly >= iy and ly <= iy + ITEM_H then
      menuSel = i
      if it[3] and lx < MW / 2 then it[3](-1) play("menu", 0.4) else menuAct("a") end
      return
    end
  end
end

-- ---------------------------------------------------------------- entrada
-- held[jugador][accion][tecla o dedo]; source identifica la tecla, el boton o el dedo
local held = { { left = {}, right = {}, down = {} }, { left = {}, right = {}, down = {} } }
local function isHeld(pl, a) return next(held[pl][a]) ~= nil end

local function press(action, source, pl)
  if state ~= "jugando" then return menuAct(action) end
  if action == "pause" then return pause() end
  if mode == "red" then pl = N.me elseif mode == "solo" then pl = 1 else pl = pl or 1 end
  if held[pl][action] then held[pl][action][source] = true end
  local me = game.players[pl]
  if not me then return end
  if mode == "red" then N.action(action) end
  game:act(me, action)
end

local function release(action, source)
  for pl = 1, 2 do
    if held[pl][action] then held[pl][action][source] = nil end
  end
end

function releaseAll()
  for pl = 1, 2 do
    for _, t in pairs(held[pl]) do for k in pairs(t) do t[k] = nil end end
  end
end

local KEYS = {
  left = "left", a = "left", right = "right", d = "right", down = "down", s = "down",
  up = "up", w = "up", space = "a", z = "a", ["return"] = "a", kpenter = "a",
  x = "b", c = "hold", lshift = "hold", rshift = "hold", escape = "pause", p = "pause",
}
-- los dos en el mismo teclado: a la izquierda uno (WASD) y a la derecha otro (flechas)
local KEYS2 = {
  left = "left", right = "right", down = "down", up = "up", ["return"] = "a", kpenter = "a", rshift = "hold",
}
local PAD = {
  dpleft = "left", dpright = "right", dpdown = "down", dpup = "up",
  a = "a", b = "b", x = "b", y = "hold", leftshoulder = "hold", rightshoulder = "hold",
  start = "pause", back = "pause",
}

local function gamepads()
  local t = {}
  for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then t[#t + 1] = j end end
  return t
end

local function keyFor(key) -- accion y jugador de una tecla
  if mode == "local" and state == "jugando" and KEYS2[key] and #gamepads() == 0 then return KEYS2[key], 2 end
  return KEYS[key], 1
end

-- con un mando, el mando es el jugador 2; con dos o mas, el primero es el 1
local function padPlayer(joy)
  local pads = gamepads()
  return #pads >= 2 and pads[1] == joy and 1 or 2
end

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
    if not onlySlide or held[1][b[1]] then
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
  local action, pl = keyFor(key)
  if action then press(action, "k" .. key, pl) end
end

function love.keyreleased(key)
  if KEYS[key] then release(KEYS[key], "k" .. key) end
end

local function padId(joy) return joy and tostring(joy:getID()) or "0" end

function love.gamepadpressed(joy, b)
  showPad, touchMode = false, false
  if PAD[b] then press(PAD[b], "g" .. padId(joy) .. b, padPlayer(joy)) end
end

function love.gamepadreleased(joy, b)
  if PAD[b] then release(PAD[b], "g" .. padId(joy) .. b) end
end

local axis = {}
local function axisSet(joy, name, on)
  local id = "eje" .. padId(joy)
  local key = id .. name
  if on and not axis[key] then
    axis[key], showPad, touchMode = true, false, false
    -- con el stick, arriba solo mueve el menu: evita caidas sin querer
    if name ~= "up" or state ~= "jugando" then press(name, id, padPlayer(joy)) end
  elseif not on and axis[key] then
    axis[key] = nil
    release(name, id)
  end
end

function love.gamepadaxis(joy, ax, v)
  local id = "eje" .. padId(joy)
  if ax == "leftx" then
    axisSet(joy, "left", v < (axis[id .. "left"] and -0.35 or -0.55))
    axisSet(joy, "right", v > (axis[id .. "right"] and 0.35 or 0.55))
  elseif ax == "lefty" then
    axisSet(joy, "up", v < (axis[id .. "up"] and -0.35 or -0.55))
    axisSet(joy, "down", v > (axis[id .. "down"] and 0.4 or 0.65))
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
  if not cur or not held[1][cur] or state ~= "jugando" then return end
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
  view(true) itemSize()
  local lx, ly = (x - ox) / scale, (y - oy) / scale
  for i = 1, #items do
    local iy = top + (i - 1) * (ITEM_H + ITEM_GAP)
    if math.abs(lx - MW / 2) <= ITEM_W / 2 and ly >= iy and ly <= iy + ITEM_H then menuSel = i end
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

local function shatter(rows, colors, n)
  for i, y in ipairs(rows) do
    for x = 1, #colors[i] do
      local p = tonumber(colors[i]:sub(x, x))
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
  local theirs = mode == "red" and ev.i and ev.i ~= N.me -- lo del otro suena mas bajo
  if n == "mover" then if not theirs then play("mover", 0.4) end
  elseif n == "girar" then if not theirs then play("girar", 0.5) end
  elseif n == "fijar" then play("fijar", theirs and 0.25 or 0.5)
  elseif n == "caer" then play("caer", theirs and 0.25 or 0.5) shake = math.max(shake, theirs and 2 or 4)
  elseif n == "guardar" then play("guardar", 0.6)
  elseif n == "linea" then
    play(d.n == 4 and "vitral" or "linea", 0.8, 1 + math.min(d.combo, 8) * 0.06)
    shatter(d.rows, d.colors, d.n)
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
    game.over = true
    local b = game.duo and bestDuo or best
    newRecord = game.score > b.score
    b.score = math.max(b.score, game.score)
    b.lines = math.max(b.lines, game.lines)
    save()
    N.finish()
    overT = 0
    setState("fin")
  end
end

-- ---------------------------------------------------------------- bucle
N.setup({
  start = function(level) begin("red", level) end,
  pause = function() pause(true) end,
  resume = function() resume(true) end,
  act = function(action) game:act(game.players[2], action) end,
  event = handle,
  invited = function()
    if state == "jugando" then pops[#pops + 1] = { text = "", pts = "Tu pareja quiere jugar", y = BY + 60, t = -1.5 } end
  end,
})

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

local inputs, REMOTE = { {}, {} }, {}
local function currentGame() return game end
function love.update(dt)
  dt = math.min(dt, 0.05)
  clock = clock + dt
  N.update(dt, currentGame, isHeld(2, "down"))
  if state == "pausa" then return end
  if state == "fin" then overT = overT + dt end
  if state == "jugando" then
    local list = {}
    for pl = 1, #game.players do
      local t = inputs[pl]
      t.left, t.right, t.down = isHeld(pl, "left"), isHeld(pl, "right"), isHeld(pl, "down")
      list[pl] = t
    end
    if mode == "red" then
      -- la invitada solo mueve lo suyo; la anfitriona mueve lo de las dos
      if N.me == 2 then list[1] = nil else REMOTE.down = N.down list[2] = REMOTE end
    end
    game:update(dt, list)
  end
  if game and #game.events > 0 then
    local evs = game.events
    game.events = {}
    for _, ev in ipairs(evs) do
      N.forward(ev, game)
      handle(ev)
    end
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

-- Contorno de una pieza con el color de su jugador.
local function outline(a, c)
  local cells = J.SHAPES[a.p][a.r]
  local function has(x, y)
    for _, q in ipairs(cells) do if q[1] == x and q[2] == y then return true end end
  end
  lg.setColor(c)
  for _, q in ipairs(cells) do
    if a.y + q[2] > J.HIDDEN then
      local x, y = cellXY(a.x + q[1], a.y + q[2])
      local e = 3
      if not has(q[1], q[2] - 1) then lg.rectangle("fill", x - 1, y - 1, CELL + 2, e) end
      if not has(q[1], q[2] + 1) then lg.rectangle("fill", x - 1, y + CELL + 1 - e, CELL + 2, e) end
      if not has(q[1] - 1, q[2]) then lg.rectangle("fill", x - 1, y - 1, e, CELL + 2) end
      if not has(q[1] + 1, q[2]) then lg.rectangle("fill", x + CELL + 1 - e, y - 1, e, CELL + 2) end
    end
  end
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
  for x = 1, game.cols - 1 do lg.line(BX + x * CELL, BY, BX + x * CELL, BY + BH) end
  for y = 1, J.ROWS - J.HIDDEN - 1 do lg.line(BX, BY + y * CELL, BX + BW, BY + y * CELL) end

  local clearing = {}
  if game.clearing then for _, y in ipairs(game.clearing.rows) do clearing[y] = true end end
  for y = J.HIDDEN + 1, J.ROWS do
    for x = 1, game.cols do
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

  if state == "fin" then return end
  for _, me in ipairs(game.players) do
    local a = me.piece
    if a then
      local gy = game:ghostY(me)
      local c = #game.players > 1 and PLAYER[me.i] or A.COLORS[a.p]
      for _, q in ipairs(J.SHAPES[a.p][a.r]) do
        if gy + q[2] > J.HIDDEN then
          local px, py = cellXY(a.x + q[1], gy + q[2])
          A.glass(px, py, CELL, a.p, 0.22)
          lg.setColor(c[1], c[2], c[3], 0.75)
          lg.setLineWidth(2)
          lg.rectangle("line", px + 3, py + 3, CELL - 6, CELL - 6, 3)
        end
      end
    end
  end
  for _, me in ipairs(game.players) do
    local a = me.piece
    if a then
      for _, q in ipairs(J.SHAPES[a.p][a.r]) do
        if a.y + q[2] > J.HIDDEN then
          local px, py = cellXY(a.x + q[1], a.y + q[2])
          A.glass(px, py, CELL, a.p, 1, 0.22)
        end
      end
      if #game.players > 1 then outline(a, PLAYER[me.i]) end
    end
  end
end

local function drawSides()
  local lx, rx, w = BX - 214, BX + BW + 24, 190
  panel(lx, BY, w, 126)
  text("GUARDADA", "s", lx, BY + 12, w, "center", 0.85, 0.78, 0.62)
  if game.held then pieceIn(game.held, lx + w / 2, BY + 78, 30, game.players[1].swapped and 0.35 or 1) end

  panel(lx, BY + 140, w, 186)
  local rows = { { "PUNTOS", fmt(game.score) }, { "LÍNEAS", game.lines }, { "NIVEL", game.level } }
  for i, r in ipairs(rows) do
    local y = BY + 150 + (i - 1) * 55
    text(r[1], "s", lx, y, w, "center", 0.85, 0.78, 0.62)
    text(r[2], "m", lx, y + 17, w, "center")
  end

  panel(rx, BY, w, 326)
  text("SIGUIENTES", "s", rx, BY + 12, w, "center", 0.85, 0.78, 0.62)
  pieceIn(game.players[1].queue[1], rx + w / 2, BY + 88, 34)
  pieceIn(game.players[1].queue[2], rx + w / 2, BY + 184, 26, 0.85)
  pieceIn(game.players[1].queue[3], rx + w / 2, BY + 268, 26, 0.7)
end

-- A dobles: cada uno ve lo suyo en su lado, y la reserva es comun.
local function drawSidesDuo()
  local w = 190
  local xs = { BX - 214, BX + BW + 24 }
  local names = { "JUGADOR 1", "JUGADOR 2" }
  if mode == "red" then names[N.me], names[3 - N.me] = "TÚ", "TU PAREJA" end
  for i, me in ipairs(game.players) do
    local x, c = xs[i], PLAYER[i]
    panel(x, BY, w, 130)
    text(names[i], "s", x, BY + 12, w, "center", c[1], c[2], c[3])
    if me.queue[1] then pieceIn(me.queue[1], x + 62, BY + 80, 25) end
    if me.queue[2] then pieceIn(me.queue[2], x + 140, BY + 80, 17, 0.75) end
  end
  local y = BY + 142
  panel(xs[1], y, w, 142)
  for i, q in ipairs({ { "PUNTOS", fmt(game.score) }, { "LÍNEAS", game.lines }, { "NIVEL", game.level } }) do
    local ry = y + 20 + (i - 1) * 36
    -- con un millon de puntos la cifra ya no deja sitio al rotulo
    if i > 1 or game.score < 1e6 then text(q[1], "s", xs[1] + 16, ry + 3, 110, "left", 0.85, 0.78, 0.62) end
    text(q[2], "m", xs[1] + 60, ry - 2, w - 76, "right")
  end
  panel(xs[2], y, w, 142)
  text("RESERVA", "s", xs[2], y + 12, w, "center", 0.85, 0.78, 0.62)
  if game.held then
    local mine = game.players[mode == "red" and N.me or 1]
    pieceIn(game.held, xs[2] + w / 2, y + 84, 30, mode == "red" and mine and mine.swapped and 0.35 or 1)
  end
end

local function drawMenu()
  local items, top = menuItems()
  if not items then return end
  itemSize()
  menuSel = math.min(menuSel, #items)
  for i, it in ipairs(items) do
    local x, y = MW / 2 - ITEM_W / 2, top + (i - 1) * (ITEM_H + ITEM_GAP)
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
  local title = state == "titulo" or state == "dobles" or state == "espera"
  A.cathedral(w, h, title and 0.85 or 0.22, clock)
  if title then A.dust(w, h, clock)
  else A.rose(w / 2, h / 2, math.max(w * 0.47, h * 0.62), lit, clock, glory) end

  lg.push()
  view(title)
  lg.translate(ox, oy)
  lg.scale(scale)
  local W = title and MW or W
  if title then
    local iw, _ = A.logo:getDimensions()
    local lw = vert and 456 or 760
    local ly = vert and 84 or 34
    lg.setColor(1, 1, 1)
    lg.draw(A.logo, W / 2 - lw / 2, ly, 0, lw / iw)
    lg.setBlendMode("add")
    lg.setColor(1, 1, 1, 0.12 + 0.10 * math.sin(clock * 1.6))
    lg.draw(A.logo, W / 2 - lw / 2, ly, 0, lw / iw)
    lg.setBlendMode("alpha")
    local function line(t, y, r, g, b) text(t, "m", 0, y, W, "center", r or 0.92, g or 0.90, b or 0.98) end
    local below = 0 -- de pie, los textos largos ocupan varias lineas y se van apilando
    local function small(t, y)
      if vert then
        y = math.max(y, below)
        local _, ls = fonts.s:getWrap(t, W - 60)
        local th = #ls * fonts.s:getHeight()
        lg.setColor(0.03, 0.03, 0.08, 0.6)
        lg.rectangle("fill", 14, y, W - 28, th + 12, 8)
        text(t, "s", 30, y + 6, W - 60, "center", 0.92, 0.90, 0.98)
        below = y + th + 20
        return
      end
      local tw = fonts.s:getWidth(t) + 40
      lg.setColor(0.03, 0.03, 0.08, 0.55)
      lg.rectangle("fill", (W - tw) / 2, y - 3, tw, 30, 6)
      text(t, "s", W / 2 - 520, y, 1040, "center", 0.92, 0.90, 0.98)
    end
    if state == "titulo" then
      line("Completa filas de cristal para romperlas", 232)
      line("Récord  " .. fmt(best.score) .. (bestDuo.score > 0 and "   ·   A dobles  " .. fmt(bestDuo.score) or ""), 268, 0.98, 0.82, 0.30)
      if N.other then line("¡Tu pareja te espera! Elige A dobles", vert and 694 or 646, 0.98, 0.82, 0.30)
      else
        small(touchMode and "Toca Jugar para empezar" or
          "Pulsa Intro o A   ·   Mover: flechas   ·   Girar: espacio   ·   Soltar: arriba   ·   Guardar: C", vert and 696 or 648)
      end
    elseif state == "dobles" then
      line("Un solo tablero, una pieza cada uno", 232)
      line("y una reserva común para pasaros piezas", 264)
      if N.ready() then line(N.other and "¡Tu pareja te espera!" or "Las dos consolas están conectadas", vert and 546 or 522, 0.98, 0.82, 0.30)
      elseif not N.available or N.why() == "sin conexion" then
        small("Entre dos consolas: conectadlas en los cartuchos, con el botón de las dos personas", 526)
      elseif N.why() == "otra version" then small("La otra consola tiene otra versión de Vidriera: pulsad Actualizar en las dos", 526)
      else small("Falta que la otra consola abra Vidriera", 526) end
      if vert then below = 582 end
      local pads = #gamepads()
      small(pads >= 2 and "En este aparato: un mando para cada uno"
        or pads == 1 and "En este aparato: uno con el mando y el otro con la pantalla o el teclado"
        or "En este aparato: uno con WASD o la pantalla y el otro con las flechas, o conectad un mando", 560)
      if pads == 0 and not (vert and touchMode) then small("Teclado   ·   Uno: girar espacio, guardar C   ·   Otro: girar Intro, guardar Mayúsculas derecha", 590) end
    else
      line(N.ready() and "Esperando a tu pareja…" or "Se ha perdido la conexión", 250, 0.98, 0.82, 0.30)
      small("En la otra consola: A dobles y después Entre dos consolas", 300)
    end
    drawMenu()
  else
    lg.push()
    if shake > 0 and state ~= "pausa" then
      lg.translate((love.math.random() - 0.5) * shake, (love.math.random() - 0.5) * shake)
    end
    drawBoard()
    if #game.players > 1 then drawSidesDuo() else drawSides() end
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
      local BX, BY, BW, BH, W = BX, BY, BW, BH, W
      if vert then
        lg.pop() lg.push()
        view(true)
        lg.translate(ox, oy) lg.scale(scale)
        BX, BY, BW, BH, W = -ox / scale, -oy / scale, w / scale, h / scale, MW
      end
      -- en pausa el tablero se tapa del todo
      lg.setColor(0.03, 0.03, 0.08, state == "pausa" and 0.97 or 0.74)
      lg.rectangle("fill", BX, BY, BW, BH)
      if state == "pausa" then
        if N.lost then
          text(N.lost == "salio" and "Tu pareja ha salido" or "Conexión perdida", "l", 0, 200, W, "center", 1, 0.93, 0.78)
          if N.lost == "corte" then text("Si vuelve, podréis seguir", "m", 0, 270, W, "center", 0.86, 0.86, 0.95) end
        else text("PAUSA", "l", 0, 170, W, "center", 1, 0.93, 0.78) end
      else
        text("FIN DE PARTIDA", "l", 0, 170, W, "center", 1, 0.93, 0.78)
        text(fmt(game.score) .. " puntos", "n", 0, 240, W, "center")
        text(game.lines .. " líneas  ·  nivel " .. game.level, "m", 0, 296, W, "center", 0.86, 0.86, 0.95)
        text(newRecord and "¡Nuevo récord!" or ("Récord  " .. fmt((game.duo and bestDuo or best).score)), "m", 0, 344, W, "center", 0.98, 0.82, 0.30)
      end
      drawMenu()
    end
  end
  lg.pop()
  drawPad()
end
