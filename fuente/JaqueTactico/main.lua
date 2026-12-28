-- Jaque Táctico: entrenador de tácticas de ajedrez para la Consola (LÖVE 11.5)
local A = require("app")
local Arte = require("arte")

local scenes = {}
local current
local paused = false
local pauseItems, pauseFocus = {}, 1
local stickT, stickDir = 0, nil

function A.go(name, args)
  current = scenes[name]
  A.sceneName = name
  paused = false
  if current.enter then current.enter(args) end
end

local function buildPause()
  pauseItems = { { label = "Continuar", fn = function() paused = false end } }
  if current.pauseItems then
    for _, it in ipairs(current.pauseItems()) do pauseItems[#pauseItems + 1] = it end
  end
  if A.sceneName ~= "menu" then
    pauseItems[#pauseItems + 1] = { label = "Menú principal", fn = function() A.go("menu") end }
  end
  local n = #pauseItems
  local h, gap = 66, 14
  local y0 = A.H / 2 - (n * h + (n - 1) * gap) / 2 + 30
  for i, it in ipairs(pauseItems) do
    it.x, it.y, it.w, it.h = A.W / 2 - 200, y0 + (i - 1) * (h + gap), 400, h
    it.style = (i == 1) and "primary" or nil
  end
  pauseFocus = 1
end

function A.pause()
  if paused then return end
  paused = true
  buildPause()
end

function love.load()
  love.graphics.setBackgroundColor(A.col.bg)
  local os = love.system.getOS()
  A.isMobile = (os == "iOS" or os == "Android")
  A.mode = A.isMobile and "touch" or "keys"
  love.keyboard.setKeyRepeat(true)
  A.resize()
  A.initSound()
  Arte.load(A)
  A.loadSave()
  scenes.menu = require("scenes.menu")
  scenes.academy = require("scenes.academy")
  scenes.lesson = require("scenes.lesson")
  scenes.puzzle = require("scenes.puzzle")
  scenes.play = require("scenes.play")
  A.go("menu")
  if love.filesystem.getInfo("dev.lua") then require("dev") end
end

function love.resize()
  A.resize()
  if current and current.coloca then current.coloca() end
  if paused then buildPause() end
end

function love.update(dt)
  dt = math.min(dt, 0.1)
  -- stick izquierdo como cruceta con repetición
  local js = love.joystick.getJoysticks()[1]
  local dir
  if js and js:isGamepad() then
    local x, y = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
    if math.abs(x) > 0.55 or math.abs(y) > 0.55 then
      if math.abs(x) > math.abs(y) then dir = x > 0 and "right" or "left" else dir = y > 0 and "down" or "up" end
    end
  end
  if dir then
    if dir ~= stickDir then
      stickDir, stickT = dir, 0.32
      A.mode = "pad"
      A.dispatch(dir)
    else
      stickT = stickT - dt
      if stickT <= 0 then stickT = 0.13; A.dispatch(dir) end
    end
  else
    stickDir = nil
  end
  if not paused and current.update then current.update(dt) end
end

function love.draw()
  love.graphics.push()
  love.graphics.translate(A.ox, A.oy)
  love.graphics.scale(A.scale)
  current.draw()
  if paused then
    love.graphics.setColor(0.04, 0.05, 0.09, 0.78)
    love.graphics.rectangle("fill", -2000, -2000, 6000, 6000)
    local n = #pauseItems
    local top = pauseItems[1].y - 110
    Arte.panel(A.W / 2 - 250, top, 500, pauseItems[n].y + pauseItems[n].h + 40 - top, 24)
    A.text("Pausa", A.W / 2, top + 22, 44, A.col.gold, "center")
    for i, it in ipairs(pauseItems) do A.drawButton(it, A.mode ~= "touch" and i == pauseFocus) end
  end
  love.graphics.pop()
end

-- Entrada -----------------------------------------------------------------------
function A.dispatch(act)
  if paused then
    if act == "up" then pauseFocus = (pauseFocus - 2) % #pauseItems + 1; A.play("tick")
    elseif act == "down" then pauseFocus = pauseFocus % #pauseItems + 1; A.play("tick")
    elseif act == "a" then local fn = pauseItems[pauseFocus].fn; paused = false; fn()
    elseif act == "b" or act == "pause" then paused = false end
    return
  end
  if act == "pause" then
    if A.sceneName ~= "menu" then A.pause() end
    return
  end
  if current.action then current.action(act) end
end

local KEYS = {
  up = "up", down = "down", left = "left", right = "right", w = "up", s = "down", a = "left", d = "right",
  space = "a", z = "a", ["return"] = "a", kpenter = "a", x = "b", backspace = "b",
  h = "x", n = "y", tab = "y", u = "l", r = "r", escape = "pause", p = "pause",
}

function love.keypressed(key, sc, isrepeat)
  if love.keyboard.isDown("lgui", "rgui") then return end -- combinaciones reservadas a la Consola
  local act = KEYS[key]
  if isrepeat and not (act == "up" or act == "down" or act == "left" or act == "right") then return end
  A.mode = "keys"
  if act then A.dispatch(act) end
end

local PAD = {
  dpup = "up", dpdown = "down", dpleft = "left", dpright = "right",
  a = "a", b = "b", x = "x", y = "y", leftshoulder = "l", rightshoulder = "r", start = "pause",
}

function love.gamepadpressed(js, button)
  A.mode = "pad"
  local act = PAD[button]
  if act then A.dispatch(act) end
end

function love.touchpressed()
  A.mode = "touch"
end

function love.mousepressed(x, y, button)
  if button ~= 1 then return end
  A.mode = "touch"
  local lx, ly = A.toLogical(x, y)
  if paused then
    for _, it in ipairs(pauseItems) do
      if A.hit(it, lx, ly) then paused = false; it.fn(); return end
    end
    return
  end
  if current.pointer then current.pointer("down", lx, ly) end
end

function love.mousemoved(x, y)
  if paused then return end
  local lx, ly = A.toLogical(x, y)
  if current.pointer then current.pointer("move", lx, ly) end
end

function love.mousereleased(x, y, button)
  if button ~= 1 or paused then return end
  local lx, ly = A.toLogical(x, y)
  if current.pointer then current.pointer("up", lx, ly) end
end

function love.focus(f)
  if not f and A.sceneName ~= "menu" then A.pause() end
end

function love.visible(v)
  if not v and A.sceneName ~= "menu" then A.pause() end
end
