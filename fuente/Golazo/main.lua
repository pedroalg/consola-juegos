-- Golazo · fútbol arcade cenital para la Consola (LÖVE 11.5)
io.stdout:setvbuf('no')
local Teams = require 'teams'
local M = require 'match'
local R = require 'draw'
local Snd = require 'sound'
local g = love.graphics
local W, H = 1280, 720
local OS = love.system.getOS()
local mobile = OS == 'iOS' or OS == 'Android' or os.getenv('MOB') ~= nil
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin

local app = {screen='title', sel=4, mode=1, dur=2, diff=2, home=16, away=4, step=1, cursor=16, paused=false, psel=1, t=0}
local DURS = {{'3 min', 3}, {'5 min', 5}, {'8 min', 8}}
local DIFFS = {'Fácil', 'Normal', 'Difícil'}
local MODES = {'1 jugador', '2 jugadores', 'CPU contra CPU'}
local match, demo
local showPad = mobile
local inputMode = mobile and 'touch' or 'kb'
local gs, ox, oy = 1, 0, 0
local helpT = 0          -- tiempo que queda de la tarjeta de controles en el partido
local banner              -- {text, sub, t}

---------------------------------------------------------------- fuentes nítidas a cualquier escala
local fontCache, fontScale = {}, 0
local FONTFILE = 'font/baloo2-bold.ttf'
local fonts = setmetatable({}, {__index = function(_, size)
  if not fontCache[size] then fontCache[size] = g.newFont(FONTFILE, max(8, floor(size*max(1, fontScale)))) end
  return fontCache[size]
end})
local pxFonts = {}
local function pxFont(size)
  size = max(8, floor(size))
  if not pxFonts[size] then pxFonts[size] = g.newFont(FONTFILE, size) end
  return pxFonts[size]
end
local function layout()
  local w, h = g.getDimensions()
  gs = min(w/W, h/H)
  ox, oy = (w - W*gs)/2, (h - H*gs)/2
  if abs(gs - fontScale) > .01 then fontScale = gs; fontCache = {} end
end
function love.resize() layout() end

local OL = {.04, .05, .08}
local WHITE, GOLD, MUTED = {1, 1, 1}, {1, .82, .2}, {.72, .78, .88}
local function txt(s, x, y, size, col, align, a, shadow)
  local f = fonts[size]
  local sc = size/f:getHeight()
  local w = f:getWidth(s)*sc
  local px = x
  if align == 'center' then px = x - w/2 elseif align == 'right' then px = x - w end
  g.setFont(f)
  if shadow ~= false then
    g.setColor(0, 0, 0, (a or 1)*.45)
    g.print(s, px + size*.04, y + size*.06, 0, sc, sc)
  end
  g.setColor(col[1], col[2], col[3], (a or 1)*(col[4] or 1))
  g.print(s, px, y, 0, sc, sc)
  return w
end
local function tw(s, size) local f = fonts[size] return f:getWidth(s)*size/f:getHeight() end
local function panel(x, y, w, h, r, a, col)
  col = col or {.06, .08, .13}
  g.setColor(col[1], col[2], col[3], a or .82)
  g.rectangle('fill', x, y, w, h, r or 14)
  g.setColor(1, 1, 1, .08)
  g.setLineWidth(1.5)
  g.rectangle('line', x + .75, y + .75, w - 1.5, h - 1.5, r or 14)
end

---------------------------------------------------------------- ajustes guardados
local function saveSettings()
  pcall(love.filesystem.write, 'ajustes2.txt', table.concat({app.mode, app.dur, app.diff, app.home, app.away}, ','))
end
local function loadSettings()
  local ok, s = pcall(love.filesystem.read, 'ajustes2.txt')
  if ok and s then
    local v = {}
    for n in s:gmatch('%d+') do v[#v+1] = tonumber(n) end
    if #v == 5 then
      app.mode = min(3, max(1, v[1])); app.dur = min(3, max(1, v[2])); app.diff = min(3, max(1, v[3]))
      app.home = min(#Teams, max(1, v[4])); app.away = min(#Teams, max(1, v[5]))
    end
  end
end

---------------------------------------------------------------- entrada
local SOLO = {up={'up', 'w'}, down={'down', 's'}, left={'left', 'a'}, right={'right', 'd'},
  a={'z', 'space', 'k', 'return', 'kpenter'}, b={'x', 'l', 'lshift', 'rshift'}}
local J1 = {up={'w'}, down={'s'}, left={'a'}, right={'d'}, a={'z', 'space'}, b={'x'}}
local J2 = {up={'up'}, down={'down'}, left={'left'}, right={'right'}, a={'k', 'return', 'kpenter'}, b={'l', 'rshift'}}
local latched = {{}, {}}
local prev = {{}, {}}
local touches = {}
local stick = {x=0, y=0}

local function humansCount() return app.mode == 1 and 1 or (app.mode == 2 and 2 or 0) end
local function keySet(c) if humansCount() == 1 then return SOLO end return c == 1 and J1 or J2 end
local function keyDown(list) for _, k in ipairs(list) do if love.keyboard.isDown(k) then return true end end return false end
local function inList(list, k) for _, q in ipairs(list) do if q == k then return true end end return false end

local function padsFor(c)
  local pads = {}
  for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then pads[#pads+1] = j end end
  if humansCount() <= 1 then return c == 1 and pads or {} end
  if #pads == 1 then return c == 2 and pads or {} end
  return pads[c] and {pads[c]} or {}
end

local function padLayout()
  local w, h = g.getDimensions()
  local sl, st, sw, sh = 0, 0, w, h
  if love.window.getSafeArea then sl, st, sw, sh = love.window.getSafeArea() end
  local u = min(min(w, h)/100, 4.2)
  local ra, rb = 10*u, 7.8*u
  local stk = {x=sl + 8*u + 15*u, y=st + sh - 8*u - 15*u, r=15*u}
  local a = {a='a', x=sl + sw - 7*u - ra, y=st + sh - 9*u - ra, r=ra}
  local b = {a='b', x=a.x - ra - rb - 5*u, y=a.y + ra*.45, r=rb}
  local pause = {a='pause', x=sl + sw - 5*u - 5*u, y=st + 5*u + 5*u, r=5*u}
  return {stick=stk, btns={a, b, pause}, u=u}
end

local function readCtrl(c)
  local s = keySet(c)
  local mx, my, a, b = 0, 0, false, false
  if keyDown(s.left) then mx = mx - 1 end
  if keyDown(s.right) then mx = mx + 1 end
  if keyDown(s.up) then my = my - 1 end
  if keyDown(s.down) then my = my + 1 end
  a, b = keyDown(s.a), keyDown(s.b)
  for _, j in ipairs(padsFor(c)) do
    local ax, ay = j:getGamepadAxis('leftx'), j:getGamepadAxis('lefty')
    if ax*ax + ay*ay > .08 then mx, my = mx + ax, my + ay end
    if j:isGamepadDown('dpleft') then mx = mx - 1 end
    if j:isGamepadDown('dpright') then mx = mx + 1 end
    if j:isGamepadDown('dpup') then my = my - 1 end
    if j:isGamepadDown('dpdown') then my = my + 1 end
    a = a or j:isGamepadDown('a') or j:isGamepadDown('y') or j:isGamepadDown('rightshoulder')
    b = b or j:isGamepadDown('x') or j:isGamepadDown('b')
  end
  if c == 1 then
    for _, t in pairs(touches) do
      if t.kind == 'stick' then mx, my = mx + stick.x, my + stick.y end
      if t.kind == 'a' then a = true end
      if t.kind == 'b' then b = true end
    end
  end
  local l = math.sqrt(mx*mx + my*my)
  if l > 1 then mx, my = mx/l, my/l end
  local pv, lt = prev[c], latched[c]
  -- pantalla -> campo: arriba en pantalla es +x del campo, derecha es +y
  local inp = {mx=-my, my=mx, a=a or lt.a ~= nil, b=b,
    aP=(a and not pv.a) or lt.a ~= nil, bP=(b and not pv.b) or lt.b ~= nil}
  pv.a, pv.b = a, b
  latched[c] = {}
  return inp
end

---------------------------------------------------------------- partidos
local function newDemo()
  local a = love.math.random(#Teams)
  local b = love.math.random(#Teams - 1); if b >= a then b = b + 1 end
  demo = M.new{home=Teams[a], away=Teams[b], humans={}, diff=2, halfLen=99999, demo=true, teamsMod=Teams}
  R.cam(demo, 0, true)
end

local function startMatch()
  local hum = {}
  if app.mode == 1 then hum = {true, nil} elseif app.mode == 2 then hum = {true, true} end
  match = M.new{home=Teams[app.home], away=Teams[app.away], humans=hum, diff=app.diff,
    halfLen=DURS[app.dur][2]*60/2, demo=app.mode == 3, teamsMod=Teams}
  R.cam(match, 0, true)
  R.clearFx()
  app.screen, app.paused = 'match', false
  helpT = app.mode == 3 and 0 or 9
  banner = nil
  saveSettings()
  Snd.crowd(true)
  Snd.play('whistle1', .55)
end

local function leaveMatch()
  app.screen = 'title'; app.paused = false; match = nil; Snd.crowd(false)
end

---------------------------------------------------------------- navegación de menús
local function matchOver() return match and match.phase == 'end' and match.phaseT > 1.5 end

local function menuAction(a)
  if app.screen == 'title' then
    if a == 'up' then app.sel = (app.sel - 2) % 4 + 1
    elseif a == 'down' then app.sel = app.sel % 4 + 1
    elseif a == 'left' or a == 'right' then
      local d = a == 'left' and -1 or 1
      if app.sel == 1 then app.mode = (app.mode - 1 + d) % 3 + 1
      elseif app.sel == 2 then app.dur = (app.dur - 1 + d) % 3 + 1
      elseif app.sel == 3 then app.diff = (app.diff - 1 + d) % 3 + 1 end
    elseif a == 'ok' then
      if app.sel == 4 then app.screen, app.step, app.cursor = 'teams', 1, app.home
      else menuAction('right') end
    end
  elseif app.screen == 'teams' then
    local n = #Teams
    if a == 'left' then app.cursor = (app.cursor - 2) % n + 1
    elseif a == 'right' then app.cursor = app.cursor % n + 1
    elseif a == 'up' then app.cursor = (app.cursor - 6) % n + 1
    elseif a == 'down' then app.cursor = (app.cursor + 4) % n + 1
    elseif a == 'ok' then
      if app.step == 1 then
        app.home = app.cursor; app.step = 2
        app.cursor = app.away ~= app.home and app.away or (app.home % n + 1)
      elseif app.cursor ~= app.home then
        app.away = app.cursor; startMatch()
      end
    elseif a == 'back' then
      if app.step == 2 then app.step, app.cursor = 1, app.home else app.screen = 'title' end
    end
  elseif app.screen == 'match' then
    if app.paused then
      if a == 'up' or a == 'down' then app.psel = 3 - app.psel
      elseif a == 'ok' then
        if app.psel == 1 then app.paused = false; Snd.crowd(true) else leaveMatch() end
      elseif a == 'back' or a == 'pause' then app.paused = false; Snd.crowd(true) end
    elseif matchOver() then
      if a == 'ok' or a == 'pause' or a == 'back' then leaveMatch() end
    elseif a == 'pause' then app.paused, app.psel = true, 1; Snd.crowd(false) end
  end
end

local KEYNAV = {up={'up', 'w'}, down={'down', 's'}, left={'left', 'a'}, right={'right', 'd'},
  ok={'return', 'kpenter', 'space', 'z'}, back={'escape', 'backspace', 'x'}}
local function playing() return app.screen == 'match' and not app.paused and not matchOver() end

function love.keypressed(k)
  showPad = false
  inputMode = 'kb'
  if k == 'f11' then love.window.setFullscreen(not love.window.getFullscreen()) return end
  if playing() then
    if k == 'escape' or k == 'p' then menuAction('pause') return end
    for c = 1, 2 do
      local s = keySet(c)
      if inList(s.a, k) then latched[c].a = true end
      if inList(s.b, k) then latched[c].b = true end
    end
    return
  end
  if app.screen == 'match' and app.paused and (k == 'escape' or k == 'p') then menuAction('back') return end
  for _, a in ipairs{'up', 'down', 'left', 'right', 'ok', 'back'} do
    if inList(KEYNAV[a], k) then menuAction(a) return end
  end
end

function love.gamepadpressed(j, b)
  showPad = false
  inputMode = 'pad'
  if playing() then
    if b == 'start' then menuAction('pause') return end
    for c = 1, 2 do
      for _, jj in ipairs(padsFor(c)) do
        if jj == j then
          if b == 'a' or b == 'y' or b == 'rightshoulder' then latched[c].a = true end
          if b == 'b' or b == 'x' then latched[c].b = true end
        end
      end
    end
    return
  end
  local nav = {dpup='up', dpdown='down', dpleft='left', dpright='right', a='ok', b='back', start='ok'}
  if app.screen == 'match' and app.paused and b == 'start' then menuAction('back') return end
  if nav[b] then menuAction(nav[b]) end
end

local axisHeld = 0
local function menuAxis(dt)
  local ax, ay = 0, 0
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() then ax, ay = ax + j:getGamepadAxis('leftx'), ay + j:getGamepadAxis('lefty') end
  end
  local dir
  if abs(ax) > .6 and abs(ax) > abs(ay) then dir = ax < 0 and 'left' or 'right'
  elseif abs(ay) > .6 then dir = ay < 0 and 'up' or 'down' end
  if dir then
    axisHeld = axisHeld - dt
    if axisHeld <= 0 then menuAction(dir); axisHeld = axisHeld < -1 and .18 or .32 end
  else axisHeld = 0 end
end

---------------------------------------------------------------- toques y ratón
local function toLogical(x, y) return (x - ox)/gs, (y - oy)/gs end
local menuHits = {}
local function hit(x, y, w, h, fn) menuHits[#menuHits+1] = {x=x, y=y, w=w, h=h, fn=fn} end
local function tapLogical(lx, ly)
  for i = #menuHits, 1, -1 do
    local h = menuHits[i]
    if lx >= h.x and lx <= h.x + h.w and ly >= h.y and ly <= h.y + h.h then h.fn(lx, ly) return true end
  end
end

function love.touchpressed(id, x, y)
  showPad = true
  inputMode = 'touch'
  if playing() then
    local L = padLayout()
    for _, b in ipairs(L.btns) do
      if (x - b.x)^2 + (y - b.y)^2 < (b.r*1.3)^2 then
        touches[id] = {kind=b.a}
        if b.a == 'a' then latched[1].a = true elseif b.a == 'b' then latched[1].b = true
        elseif b.a == 'pause' then menuAction('pause') end
        return
      end
    end
    if x < g.getWidth()*.5 then
      touches[id] = {kind='stick'}
      love.touchmoved(id, x, y)
    else
      touches[id] = {kind='none'}
    end
    return
  end
  tapLogical(toLogical(x, y))
end
function love.touchmoved(id, x, y)
  local t = touches[id]
  if t and t.kind == 'stick' then
    local L = padLayout()
    local dx, dy = (x - L.stick.x)/L.stick.r, (y - L.stick.y)/L.stick.r
    local l = math.sqrt(dx*dx + dy*dy)
    if l > 1 then dx, dy = dx/l, dy/l end
    if l < .2 then dx, dy = 0, 0 end
    stick.x, stick.y = dx, dy
  end
end
function love.touchreleased(id)
  local t = touches[id]
  if t and t.kind == 'stick' then stick.x, stick.y = 0, 0 end
  touches[id] = nil
end
function love.mousepressed(x, y, b, istouch)
  if istouch then return end
  if playing() then return end
  tapLogical(toLogical(x, y))
end

local function autoPause()
  if app.screen == 'match' and match and match.phase ~= 'end' then app.paused = true; app.psel = 1; Snd.crowd(false) end
end
function love.focus(f) if not f then autoPause() end end
function love.visible(v) if not v then autoPause() end end

---------------------------------------------------------------- carga y bucle
function love.load()
  love.math.setRandomSeed(os.time())
  g.setDefaultFilter('linear', 'linear')
  g.setLineStyle('smooth')
  layout()
  loadSettings()
  Snd.load()
  R.load()
  newDemo()
  if love.filesystem.getInfo('dev.lua') then require('dev')(app, {M=M, R=R, Teams=Teams, startMatch=startMatch, menuAction=menuAction, latched=latched, getMatch=function() return match end, setInput=function(m) inputMode=m end}) end
end

local BANNERS = {throw='Saque de banda', corner='Córner', goalkick='Saque de puerta'}

local function handleEvents(m)
  for _, e in ipairs(m.events) do
    if e[1] == 'whistle' and BANNERS[e[2]] then banner = {text=BANNERS[e[2]], t=1.6} end
    if e[1] == 'save' then banner = {text='¡Paradón!', t=1.2} end
    if e[1] == 'post' then banner = {text='¡Al palo!', t=1.2} end
  end
  Snd.events(m)
end

function love.update(dt)
  dt = min(dt, 1/30)
  app.t = app.t + dt
  if banner then banner.t = banner.t - dt; if banner.t <= 0 then banner = nil end end
  if app.screen ~= 'match' then
    menuAxis(dt)
    M.update(demo, dt, nil)
    for i = #demo.events, 1, -1 do demo.events[i] = nil end
    R.cam(demo, dt)
    if demo.phase == 'end' then newDemo() end
    return
  end
  if app.paused then menuAxis(dt) return end
  if matchOver() then menuAxis(dt) end
  local inputs = {}
  if app.mode == 1 then inputs[1] = readCtrl(1)
  elseif app.mode == 2 then inputs[1] = readCtrl(1); inputs[2] = readCtrl(2) end
  if helpT > 0 then
    helpT = helpT - dt
    if match.phase == 'play' and match.phaseT > 4 then helpT = min(helpT, 1) end
  end
  if helpT > 1 and inputs[1] and (inputs[1].aP or inputs[1].mx ~= 0 or inputs[1].my ~= 0) and match.phaseT > 1.5 then helpT = 1 end
  M.update(match, dt, inputs)
  R.updateTrail(match.ball)
  R.update(match, dt)
  handleEvents(match)
  R.cam(match, dt)
end

---------------------------------------------------------------- textos de ayuda según el mando
local function controlLines(who)
  local two = app.mode == 2
  if inputMode == 'touch' then
    return {
      {'Mover', 'Joystick (mitad izquierda)'},
      {'PASE / TIRO', 'Toca: pase  ·  Mantén: tiro'},
      {'CENTRO', 'Con balón: pase alto'},
      {'ENTRADA', 'Sin balón: entrada en plancha'},
      {'Efecto', 'Tras chutar, mueve el joystick'},
    }
  elseif inputMode == 'pad' then
    return {
      {'Mover', 'Stick izquierdo o cruceta'},
      {'A', 'Toca: pase  ·  Mantén: tiro'},
      {'X / B', 'Centro (con balón) · Entrada'},
      {'A sin balón', 'Cambiar de jugador'},
      {'Efecto', 'Tras chutar, mueve el stick'},
      {'Start', 'Pausa'},
    }
  end
  if two then
    return {
      {'Jugador 1', 'WASD · Z pase/tiro · X centro/entrada'},
      {'Jugador 2', 'Flechas · K pase/tiro · L centro/entrada'},
      {'Pase / tiro', 'Toca: pase  ·  Mantén: tiro'},
      {'Sin balón', 'Pase/tiro: cambiar de jugador'},
      {'Efecto', 'Tras chutar, mueve la dirección'},
      {'Esc / P', 'Pausa'},
    }
  end
  return {
    {'Flechas / WASD', 'Mover'},
    {'Z / Espacio', 'Toca: pase  ·  Mantén: tiro'},
    {'X', 'Centro (con balón) · Entrada'},
    {'Z sin balón', 'Cambiar de jugador'},
    {'Efecto', 'Tras chutar, mueve la dirección'},
    {'Esc / P', 'Pausa'},
  }
end

local function drawControls(x, y, w, title, a)
  local lines = controlLines()
  local h = 58 + #lines*38
  panel(x, y, w, h, 16, .86*(a or 1))
  txt(title or 'Controles', x + 22, y + 12, 28, GOLD, nil, a)
  for i, l in ipairs(lines) do
    local yy = y + 52 + (i - 1)*38
    local kw = tw(l[1], 22) + 20
    g.setColor(1, 1, 1, .14*(a or 1)); g.rectangle('fill', x + 20, yy, kw, 30, 8)
    txt(l[1], x + 30, yy + 2, 22, WHITE, nil, a, false)
    txt(l[2], x + 34 + kw, yy + 2, 22, MUTED, nil, a, false)
  end
  return h
end

---------------------------------------------------------------- pantallas
local function drawLogo(x, y, k)
  local t = app.t
  txt('GOLAZO', x, y, 120*k, WHITE, 'center')
  local w = tw('GOLAZO', 120*k)
  -- balón que bota sobre la O final
  local bx, by = x + w/2 - 30*k, y - 4*k - abs(sin(t*3))*16*k
  g.setColor(OL); g.circle('fill', bx, by, 13*k + 2)
  g.setColor(1, 1, 1); g.circle('fill', bx, by, 13*k)
  g.setColor(.15, .15, .2); g.circle('fill', bx + 3*k, by - 2*k, 4*k); g.circle('fill', bx - 5*k, by + 4*k, 3*k)
  txt('FÚTBOL ARCADE', x, y + 122*k, 26*k, GOLD, 'center')
end

local function arrowBtn(x, y, dir, fn)
  g.setColor(1, 1, 1, .12); g.circle('fill', x, y, 18)
  g.setColor(1, 1, 1, .9)
  local d = dir == 'left' and -1 or 1
  g.polygon('fill', x + d*7, y, x - d*5, y - 8, x - d*5, y + 8)
  hit(x - 24, y - 24, 48, 48, fn)
end

local function drawTitle()
  R.drawMatch(demo, fonts)
  g.setColor(.03, .05, .1, .62); g.rectangle('fill', 0, 0, W, H)
  drawLogo(380, 70, 1)
  local items = {
    {'Modo', MODES[app.mode]}, {'Duración', DURS[app.dur][1]}, {'Dificultad', DIFFS[app.diff]},
  }
  local x, y, w = 110, 300, 540
  for i, it in ipairs(items) do
    local yy = y + (i - 1)*74
    local sel = app.sel == i
    panel(x, yy, w, 62, 14, sel and .92 or .7, sel and {.12, .2, .34} or nil)
    if sel then g.setColor(R.P1[1], R.P1[2], R.P1[3]); g.setLineWidth(3); g.rectangle('line', x, yy, w, 62, 14) end
    txt(it[1], x + 24, yy + 13, 28, MUTED)
    txt(it[2], x + w - 90, yy + 13, 30, WHITE, 'center')
    arrowBtn(x + w - 190, yy + 31, 'left', function() app.sel = i; menuAction('left') end)
    arrowBtn(x + w - 34 + 4, yy + 31, 'right', function() app.sel = i; menuAction('right') end)
    hit(x, yy, w - 220, 62, function() app.sel = i; menuAction('right') end)
  end
  local yy = y + 3*74 + 10
  local sel = app.sel == 4
  local pulse = sel and (.85 + .15*sin(app.t*5)) or .7
  g.setColor(.1*pulse, .75*pulse, .38*pulse); g.rectangle('fill', x, yy, w, 76, 18)
  if sel then g.setColor(1, 1, 1); g.setLineWidth(3); g.rectangle('line', x, yy, w, 76, 18) end
  txt('JUGAR', x + w/2, yy + 12, 44, WHITE, 'center')
  hit(x, yy, w, 76, function() app.sel = 4; menuAction('ok') end)
  local hint = inputMode == 'touch' and 'Toca una opción' or (inputMode == 'pad' and 'Cruceta para elegir · A para aceptar' or 'Flechas para elegir y cambiar · Intro para aceptar')
  txt(hint, x + w/2, yy + 92, 22, MUTED, 'center')
  drawControls(720, 300, 470, inputMode == 'touch' and 'Controles táctiles' or (inputMode == 'pad' and 'Controles con mando' or 'Controles con teclado'))
end

local function drawTeamCard(i, x, y, w, h, selected, taken)
  local t = Teams[i]
  panel(x, y, w, h, 14, taken and .5 or .85, selected and {.12, .22, .38} or nil)
  -- franja con los colores
  R.badge(x + w - 34, y + 40, 50, t, fonts[30])
  local fr = selected and (1 + floor(app.t*10) % 8) or 0
  R.sprite(x + 44, y + h - 22, 1.9, t.home, 4, fr, {.88, .68, .52}, {.15, .1, .07}, false)
  txt(t.short, x + 82, y + 14, 34, taken and MUTED or WHITE)
  local name = t.name
  if tw(name, 18) > w - 90 then name = name:sub(1, 13) .. '.' end
  txt(name, x + 82, y + 52, 18, MUTED)
  for s = 1, 5 do
    g.setColor(s <= t.stars and 1 or .3, s <= t.stars and .8 or .3, s <= t.stars and .2 or .35)
    local sx, sy = x + 86 + (s - 1)*18, y + h - 22
    local pts = {}
    for k = 0, 9 do local a = -math.pi/2 + k*math.pi/5; local r = k % 2 == 0 and 7 or 3; pts[#pts+1] = sx + math.cos(a)*r; pts[#pts+1] = sy + math.sin(a)*r end
    g.polygon('fill', pts)
  end
  if selected then
    local c = app.step == 1 and R.P1 or R.P2
    g.setColor(c[1], c[2], c[3]); g.setLineWidth(4); g.rectangle('line', x - 2, y - 2, w + 4, h + 4, 16)
  end
end

local function drawTeams()
  R.drawMatch(demo, fonts)
  g.setColor(.03, .05, .1, .8); g.rectangle('fill', 0, 0, W, H)
  local title
  if app.mode == 1 then title = app.step == 1 and 'Elige tu equipo' or 'Elige el rival'
  else title = app.step == 1 and 'Equipo local' or 'Equipo visitante' end
  txt(title, W/2, 22, 50, WHITE, 'center')
  local cols, cw, ch, gx, gy = 5, 228, 122, 14, 12
  local x0 = (W - (cols*cw + (cols - 1)*gx))/2
  local y0 = 104
  for i = 1, #Teams do
    local c, r = (i - 1) % cols, floor((i - 1)/cols)
    local x, y = x0 + c*(cw + gx), y0 + r*(ch + gy)
    local taken = app.step == 2 and i == app.home
    drawTeamCard(i, x, y, cw, ch, i == app.cursor, taken)
    hit(x, y, cw, ch, function()
      if app.cursor == i then menuAction('ok') else app.cursor = i end
    end)
  end
  -- botones de abajo
  local by = H - 66
  panel(W/2 - 340, by, 200, 52, 14, .85)
  txt('Atrás', W/2 - 240, by + 8, 28, WHITE, 'center')
  hit(W/2 - 340, by, 200, 52, function() menuAction('back') end)
  g.setColor(.1, .7, .36); g.rectangle('fill', W/2 + 140, by, 200, 52, 14)
  txt('Aceptar', W/2 + 240, by + 8, 28, WHITE, 'center')
  hit(W/2 + 140, by, 200, 52, function() menuAction('ok') end)
  local hint = inputMode == 'touch' and 'Toca un equipo y luego Aceptar' or (inputMode == 'pad' and 'Cruceta · A aceptar · B atrás' or 'Flechas · Intro aceptar · Esc atrás')
  txt(hint, W/2, by + 10, 22, MUTED, 'center')
end

---------------------------------------------------------------- marcador y radar
local function chip(x, y, kit)
  g.setColor(OL); g.rectangle('fill', x - 1.5, y - 1.5, 27, 27, 7)
  g.setColor(kit.shirt); g.rectangle('fill', x, y, 24, 24, 6)
  g.setColor(kit.second); g.rectangle('fill', x + 12, y, 12, 24, 6)
end

local function drawScoreboard(m)
  local t1, t2 = m.teams[1], m.teams[2]
  local w, h = 400, 54
  local x, y = W/2 - w/2, 12
  panel(x, y, w, h, 16, .82)
  R.badge(x + 28, y + 28, 36, t1.def)
  txt(t1.def.short, x + 50, y + 8, 30, WHITE)
  R.badge(x + w - 28, y + 28, 36, t2.def)
  txt(t2.def.short, x + w - 50, y + 8, 30, WHITE, 'right')
  g.setColor(1, 1, 1, .1); g.rectangle('fill', W/2 - 60, y + 6, 120, h - 12, 10)
  txt(m.score[1] .. '  -  ' .. m.score[2], W/2, y + 4, 36, WHITE, 'center')
  local mn = M.minute(m)
  if m.phase == 'end' then mn = 'Final' elseif m.phase == 'half' then mn = 'Descanso' else mn = min(mn, m.half*45) .. "'" end
  local mw = tw(mn, 20) + 26
  panel(W/2 - mw/2, y + h + 4, mw, 30, 10, .82)
  txt(mn, W/2, y + h + 6, 20, GOLD, 'center', nil, false)
end

local function drawRadar(m)
  local w, h = 92, 140
  local x, y = W - w - 14, H/2 - h/2 - 40
  panel(x, y, w, h, 10, .5, {.05, .2, .1})
  g.setColor(1, 1, 1, .3); g.setLineWidth(1)
  g.rectangle('line', x + 6, y + 6, w - 12, h - 12)
  g.line(x + 6, y + h/2, x + w - 6, y + h/2)
  local function rp(px, py) return x + 6 + (py + M.HW)/(2*M.HW)*(w - 12), y + 6 + (M.HL - px)/(2*M.HL)*(h - 12) end
  for _, p in ipairs(m.all) do
    local kx, ky = rp(p.x, p.y)
    local c = p.team.kit.shirt
    g.setColor(OL); g.circle('fill', kx, ky, 3.6)
    g.setColor(c); g.circle('fill', kx, ky, 2.6)
  end
  local bx, by = rp(m.ball.x, m.ball.y)
  g.setColor(1, 1, 1); g.circle('fill', bx, by, 3)
end

local function drawBanner(text, sub, a, big)
  local size = big and 96 or 44
  local w = tw(text, size) + 80
  local y = big and 250 or 110
  panel(W/2 - w/2, y, w, size*1.35 + (sub and 40 or 0), 22, .78*a)
  txt(text, W/2, y + size*.12, size, big and GOLD or WHITE, 'center', a)
  if sub then txt(sub, W/2, y + size*1.25, 26, MUTED, 'center', a) end
end

local function drawPad()
  if not showPad then return end
  local L = padLayout()
  local u = L.u
  local st = L.stick
  g.setColor(1, 1, 1, .1); g.circle('fill', st.x, st.y, st.r)
  g.setColor(1, 1, 1, .3); g.setLineWidth(2); g.circle('line', st.x, st.y, st.r)
  g.setColor(1, 1, 1, .45); g.circle('fill', st.x + stick.x*st.r*.6, st.y + stick.y*st.r*.6, st.r*.42)
  local hasBall = match and match.teams[1].ctrl and match.ball.owner == match.teams[1].ctrl
  for _, b in ipairs(L.btns) do
    local down = false
    for _, t in pairs(touches) do if t.kind == b.a then down = true end end
    local col = b.a == 'a' and {.15, .75, .4} or (b.a == 'b' and {.95, .55, .15} or {1, 1, 1})
    g.setColor(col[1], col[2], col[3], down and .6 or .35); g.circle('fill', b.x, b.y, b.r)
    g.setColor(1, 1, 1, .6); g.setLineWidth(2); g.circle('line', b.x, b.y, b.r)
    local label, sub
    if b.a == 'a' then label, sub = hasBall and 'TIRO' or 'CAMBIAR', hasBall and 'toca: pase' or nil
    elseif b.a == 'b' then label = hasBall and 'CENTRO' or 'ENTRADA'
    else label = 'II' end
    local f = pxFont((b.a == 'pause' and 3.6 or 3.4)*u)
    g.setFont(f); g.setColor(1, 1, 1, .95)
    g.print(label, b.x - f:getWidth(label)/2, b.y - f:getHeight()/2 - (sub and u*1.2 or 0))
    if sub then
      local f2 = pxFont(2.3*u)
      g.setFont(f2); g.setColor(1, 1, 1, .8)
      g.print(sub, b.x - f2:getWidth(sub)/2, b.y + u*1.4)
    end
  end
end

local function drawMatchScreen()
  local m = match
  local c1 = m.teams[1].human and not m.demo and m.teams[1].ctrl or nil
  local c2 = m.teams[2].human and not m.demo and m.teams[2].ctrl or nil
  R.drawMatch(m, fonts, c1, c2)
  -- potencia del disparo
  for i, tm in ipairs(m.teams) do
    if tm.charge and tm.ctrl then R.power(tm.ctrl, (tm.charge - .1)/.6, i == 1 and R.P1 or R.P2) end
  end
  drawScoreboard(m)
  drawRadar(m)
  -- saque del humano: qué pulsar
  if m.phase == 'restart' and m.rs and m.rs.ready and m.rs.team.human and not m.demo and helpT <= 0 then
    local key = inputMode == 'touch' and 'toca PASE' or (inputMode == 'pad' and 'pulsa A' or (app.mode == 2 and (m.rs.team.id == 1 and 'pulsa Z' or 'pulsa K') or 'pulsa Z'))
    local s = 'Elige dirección y ' .. key
    local w = tw(s, 22) + 30
    panel(W/2 - w/2, 110, w, 36, 12, .8)
    txt(s, W/2, 113, 22, WHITE, 'center', nil, false)
  end
  if banner and m.phase ~= 'goal' then
    local a = min(1, banner.t*3)
    local w = tw(banner.text, 30) + 40
    panel(W/2 - w/2, 110, w, 46, 14, .82*a)
    txt(banner.text, W/2, 114, 30, GOLD, 'center', a)
  end
  if m.phase == 'goal' then
    local a = min(1, m.phaseT*4, (2.8 - m.phaseT)*3)
    local sc = m.scorer
    local k = 1 + .08*sin(m.phaseT*10)
    g.push(); g.translate(W/2, 300); g.scale(k, k); g.translate(-W/2, -300)
    local gl = m.goalsList and m.goalsList[#m.goalsList]
    local who = gl and gl.name and (gl.name .. (gl.own and ' (p.p.)' or '') .. "  " .. gl.min .. "'  ·  " .. sc.def.name) or sc.def.name
    drawBanner('¡GOOOL!', who, max(0, a), true)
    g.pop()
  elseif m.phase == 'half' then
    drawBanner('Descanso', m.teams[1].def.short .. ' ' .. m.score[1] .. ' - ' .. m.score[2] .. ' ' .. m.teams[2].def.short, 1, true)
  elseif m.phase == 'end' then
    local a = min(1, m.phaseT*2)
    g.setColor(.02, .04, .08, .6*a); g.rectangle('fill', 0, 0, W, H)
    local w, h = 660, 340
    local x, y = W/2 - w/2, 165
    panel(x, y, w, h, 24, .92*a)
    txt('Final del partido', W/2, y + 18, 40, GOLD, 'center', a)
    local t1, t2 = m.teams[1], m.teams[2]
    R.badge(x + 60, y + 112, 40, t1.def, fonts[28]); txt(t1.def.name, x + 92, y + 92, 32, WHITE, nil, a)
    R.badge(x + 60, y + 162, 40, t2.def, fonts[28]); txt(t2.def.name, x + 92, y + 142, 32, WHITE, nil, a)
    txt(tostring(m.score[1]), x + w - 60, y + 88, 42, WHITE, 'center', a)
    txt(tostring(m.score[2]), x + w - 60, y + 138, 42, WHITE, 'center', a)
    local res
    if app.mode == 1 then
      res = m.score[1] > m.score[2] and '¡Has ganado!' or (m.score[1] < m.score[2] and 'Has perdido' or 'Empate')
    else
      res = m.score[1] == m.score[2] and 'Empate' or ('Gana ' .. (m.score[1] > m.score[2] and t1 or t2).def.name)
    end
    txt(res, W/2, y + 232, 36, GOLD, 'center', a)
    local names = {{}, {}}
    for _, gl in ipairs(m.goalsList or {}) do local l = names[gl.team]; if #l < 5 then l[#l+1] = (gl.name or '?') .. " " .. gl.min .. "'" end end
    local line = table.concat(names[1], ', ')
    if #names[1] > 0 and #names[2] > 0 then line = line .. '   ·   ' end
    line = line .. table.concat(names[2], ', ')
    if line ~= '' then
      local sz = 20
      while sz > 12 and tw(line, sz) > w - 40 do sz = sz - 1 end
      txt(line, W/2, y + 196, sz, MUTED, 'center', a)
    end
    if matchOver() then
      local s = inputMode == 'touch' and 'Toca para continuar' or (inputMode == 'pad' and 'Pulsa A para continuar' or 'Pulsa Intro para continuar')
      txt(s, W/2, y + 286, 24, MUTED, 'center', a*(.6 + .4*sin(app.t*4)))
      hit(0, 0, W, H, function() menuAction('ok') end)
    end
  end
  -- tarjeta de controles al empezar
  if helpT > 0 and m.phase ~= 'goal' then
    local a = min(1, helpT)
    drawControls(W/2 - 300, H - 340, 600, 'Cómo se juega', a)
  end
  if app.paused then
    g.setColor(.02, .04, .08, .7); g.rectangle('fill', 0, 0, W, H)
    txt('Pausa', W/2, 120, 64, WHITE, 'center')
    local opts = {'Continuar', 'Salir del partido'}
    for i, o in ipairs(opts) do
      local y = 230 + (i - 1)*80
      local sel = app.psel == i
      panel(W/2 - 200, y, 400, 64, 16, sel and .95 or .7, sel and {.12, .22, .38} or nil)
      if sel then g.setColor(R.P1); g.setLineWidth(3); g.rectangle('line', W/2 - 200, y, 400, 64, 16) end
      txt(o, W/2, y + 12, 32, WHITE, 'center')
      hit(W/2 - 200, y, 400, 64, function() app.psel = i; menuAction('ok') end)
    end
    drawControls(W/2 - 300, 400, 600, 'Controles')
  end
end

function love.draw()
  local w, h = g.getDimensions()
  g.clear(.05, .06, .09)
  menuHits = {}
  g.push()
  g.translate(ox, oy)
  g.scale(gs, gs)
  g.setScissor(floor(ox), floor(oy), math.ceil(W*gs), math.ceil(H*gs))
  if app.screen == 'title' then drawTitle()
  elseif app.screen == 'teams' then drawTeams()
  else drawMatchScreen() end
  g.setScissor()
  g.pop()
  if app.screen == 'match' and playing() then drawPad() end
end
