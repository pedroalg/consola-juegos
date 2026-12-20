-- Golazo · fútbol cenital para la Consola (LÖVE 11.5)
io.stdout:setvbuf('no')
if os.getenv('DEV') then love.errorhandler = function(m) print('ERR', m, debug.traceback()) os.exit(1) end end
local Teams = require 'teams'
local M = require 'match'
local R = require 'render'
local Snd = require 'sound'
local g = love.graphics
local W, H = 1280, 720
local OS = love.system.getOS()
local mobile = OS == 'iOS' or OS == 'Android' or os.getenv('MOB') ~= nil
local abs, min, max, floor = math.abs, math.min, math.max, math.floor

local app = {screen='title', sel=1, mode=1, dur=2, diff=2, home=16, away=4, step=1, cursor=16, paused=false, psel=1, t=0}
local DURS = {{'4 min', 4}, {'6 min', 6}, {'10 min', 10}}
local DIFFS = {'Fácil', 'Normal', 'Difícil'}
local MODES = {'1 jugador contra la CPU', '2 jugadores', 'CPU contra CPU'}
local match, demo
local showPad = false
local gs, ox, oy = 1, 0, 0
local testMode

---------------------------------------------------------------- fuentes nítidas a cualquier escala
local fontCache, fontScale = {}, 0
local FONTFILE = 'font/baloo2-bold.ttf'
local fonts = setmetatable({}, {__index = function(_, size)
  if not fontCache[size] then fontCache[size] = g.newFont(FONTFILE, max(8, floor(size*max(1, fontScale)))) end
  return fontCache[size]
end})
local function layout()
  local w, h = g.getDimensions()
  gs = min(w/W, h/H)
  ox, oy = (w - W*gs)/2, (h - H*gs)/2
  if abs(gs - fontScale) > .01 then fontScale = gs; fontCache = {}; R.init(fonts[28]) end
end
function love.resize() layout() end

local OL = {.06, .06, .08}
local function txt(s, x, y, size, col, align, a)
  local f = fonts[size]
  local sc = size/f:getHeight()*1.0
  local w = f:getWidth(s)*sc
  local px = x
  if align == 'center' then px = x - w/2 elseif align == 'right' then px = x - w end
  g.setFont(f)
  local o = max(1.5, size*.04)
  g.setColor(OL[1], OL[2], OL[3], a or 1)
  g.print(s, px + o, y + o, 0, sc, sc)
  g.setColor(col[1], col[2], col[3], a or 1)
  g.print(s, px, y, 0, sc, sc)
  return w
end

---------------------------------------------------------------- ajustes guardados
local function saveSettings()
  pcall(love.filesystem.write, 'ajustes.txt', table.concat({app.mode, app.dur, app.diff, app.home, app.away}, ','))
end
local function loadSettings()
  local ok, s = pcall(love.filesystem.read, 'ajustes.txt')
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
local KB = {
  {up={'w'}, down={'s'}, left={'a'}, right={'d'}, pass={'z', 'space', 'c'}, shoot={'x', 'v'}},
  {up={'up'}, down={'down'}, left={'left'}, right={'right'}, pass={'return', 'kpenter', 'k', '.'}, shoot={'rshift', 'l', '-'}},
}
local latched = {{}, {}}
local prev = {{}, {}}
local touches = {}
local stick = {x=0, y=0}

local function humansCount() return app.mode == 1 and 1 or (app.mode == 2 and 2 or 0) end
local function keyDown(list) for _, k in ipairs(list) do if love.keyboard.isDown(k) then return true end end return false end

local function padsFor(c)
  local pads = {}
  for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then pads[#pads+1] = j end end
  local n = humansCount()
  if n <= 1 then return c == 1 and pads or {} end
  if #pads == 1 then return c == 2 and pads or {} end
  return pads[c] and {pads[c]} or {}
end

local function padLayout()
  local w, h = g.getDimensions()
  local sl, st, sw, sh = 0, 0, w, h
  if love.window.getSafeArea then sl, st, sw, sh = love.window.getSafeArea() end
  local u = math.min(math.min(w, h)/100, 4.2)
  local r = 8.5*u
  local stk = {x=sl + 7*u + 15*u, y=st + sh - 7*u - 15*u, r=15*u}
  local shoot = {a='shoot', x=sl + sw - 6*u - r, y=st + sh - 10*u - r, r=r, txt='TIRO'}
  local pass = {a='pass', x=shoot.x - r*2.45, y=shoot.y + r*.75, r=r, txt='PASE'}
  local pause = {a='pause', x=sl + sw - 5*u - 5.5*u, y=st + 5*u + 5.5*u, r=5.5*u, txt='II'}
  return {stick=stk, btns={shoot, pass, pause}, u=u}
end

local function readCtrl(c)
  local sets = humansCount() == 1 and {KB[1], KB[2]} or {KB[c]}
  local mx, my, pass, shoot = 0, 0, false, false
  for _, s in ipairs(sets) do
    if keyDown(s.left) then mx = mx - 1 end
    if keyDown(s.right) then mx = mx + 1 end
    if keyDown(s.up) then my = my - 1 end
    if keyDown(s.down) then my = my + 1 end
    pass = pass or keyDown(s.pass)
    shoot = shoot or keyDown(s.shoot)
  end
  for _, j in ipairs(padsFor(c)) do
    local ax, ay = j:getGamepadAxis('leftx'), j:getGamepadAxis('lefty')
    if ax*ax + ay*ay > .06 then mx, my = mx + ax, my + ay end
    if j:isGamepadDown('dpleft') then mx = mx - 1 end
    if j:isGamepadDown('dpright') then mx = mx + 1 end
    if j:isGamepadDown('dpup') then my = my - 1 end
    if j:isGamepadDown('dpdown') then my = my + 1 end
    pass = pass or j:isGamepadDown('a') or j:isGamepadDown('y')
    shoot = shoot or j:isGamepadDown('b') or j:isGamepadDown('x')
  end
  if c == 1 then
    for _, t in pairs(touches) do
      if t.kind == 'stick' then mx, my = mx + stick.x, my + stick.y end
      if t.kind == 'pass' then pass = true end
      if t.kind == 'shoot' then shoot = true end
    end
  end
  local l = math.sqrt(mx*mx + my*my)
  if l > 1 then mx, my = mx/l, my/l end
  local pv = prev[c]
  local inp = {mx=mx, my=my, pass=pass, shoot=shoot,
    passP=(pass and not pv.pass) or latched[c].pass, shootP=(shoot and not pv.shoot) or latched[c].shoot}
  pv.pass, pv.shoot = pass, shoot
  latched[c] = {}
  return inp
end

---------------------------------------------------------------- partidos
local function newDemo()
  local a = love.math.random(#Teams)
  local b = love.math.random(#Teams - 1); if b >= a then b = b + 1 end
  demo = M.new{home=Teams[a], away=Teams[b], humans={}, diff=2, halfLen=99999, demo=true}
end

local function startMatch()
  local hum = {}
  if app.mode == 1 then hum = {1, nil} elseif app.mode == 2 then hum = {1, 2} end
  match = M.new{home=Teams[app.home], away=Teams[app.away], humans=hum, diff=app.diff, halfLen=DURS[app.dur][2]*60/2}
  app.screen, app.paused = 'match', false
  saveSettings()
  Snd.crowd(true)
end

---------------------------------------------------------------- navegación de menús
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
        if app.psel == 1 then app.paused = false; Snd.crowd(true)
        else app.screen = 'title'; app.paused = false; match = nil; Snd.crowd(false) end
      elseif a == 'back' or a == 'pause' then app.paused = false; Snd.crowd(true) end
    elseif match and match.phase == 'end' and match.phaseT > 2 then
      if a == 'ok' or a == 'pause' then app.screen = 'title'; match = nil; Snd.crowd(false) end
    elseif a == 'pause' then app.paused, app.psel = true, 1; Snd.crowd(false) end
  end
end

local KEYNAV = {up={'up', 'w'}, down={'down', 's'}, left={'left', 'a'}, right={'right', 'd'},
  ok={'return', 'kpenter', 'space', 'z'}, back={'escape', 'backspace', 'x'}, pause={'escape', 'p'}}
function love.keypressed(k)
  showPad = false
  if k == 'f11' then love.window.setFullscreen(not love.window.getFullscreen()) return end
  if app.screen == 'match' and not app.paused and not (match and match.phase == 'end' and match.phaseT > 2) then
    if k == 'escape' or k == 'p' then menuAction('pause') return end
    for c = 1, 2 do
      local sets = humansCount() == 1 and {KB[1], KB[2]} or {KB[c]}
      for _, s in ipairs(sets) do
        for _, q in ipairs(s.pass) do if q == k then latched[c].pass = true end end
        for _, q in ipairs(s.shoot) do if q == k then latched[c].shoot = true end end
      end
    end
    return
  end
  if app.screen == 'match' and app.paused and (k == 'escape' or k == 'p') then menuAction('back') return end
  for a, list in pairs(KEYNAV) do
    if a ~= 'pause' then
      for _, q in ipairs(list) do if q == k then menuAction(a) return end end
    end
  end
end

function love.gamepadpressed(j, b)
  showPad = false
  local nav = {dpup='up', dpdown='down', dpleft='left', dpright='right', a='ok', b='back', start='pause'}
  if app.screen == 'match' and not app.paused and not (match and match.phase == 'end' and match.phaseT > 2) then
    if b == 'start' then menuAction('pause') return end
    for c = 1, 2 do
      for _, jj in ipairs(padsFor(c)) do
        if jj == j then
          if b == 'a' or b == 'y' then latched[c].pass = true end
          if b == 'b' or b == 'x' then latched[c].shoot = true end
        end
      end
    end
    return
  end
  local a = nav[b]
  if b == 'start' and app.screen ~= 'match' then a = 'ok' end
  if a then menuAction(a) end
end

-- control del stick analógico en menús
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
local function tapLogical(lx, ly)
  for i = #menuHits, 1, -1 do
    local h = menuHits[i]
    if lx >= h.x and lx <= h.x + h.w and ly >= h.y and ly <= h.y + h.h then h.fn(lx, ly) return true end
  end
end

function love.touchpressed(id, x, y)
  showPad = true
  if app.screen == 'match' and not app.paused and match and not (match.phase == 'end' and match.phaseT > 2) then
    local L = padLayout()
    for _, b in ipairs(L.btns) do
      if (x - b.x)^2 + (y - b.y)^2 < (b.r*1.35)^2 then
        touches[id] = {kind=b.a}
        if b.a == 'pass' then latched[1].pass = true elseif b.a == 'shoot' then latched[1].shoot = true
        elseif b.a == 'pause' then menuAction('pause') end
        return
      end
    end
    local w = g.getWidth()
    if x < w*.5 then
      touches[id] = {kind='stick'}
      love.touchmoved(id, x, y)
    else
      touches[id] = {kind='none'}
    end
    return
  end
  local lx, ly = toLogical(x, y)
  tapLogical(lx, ly)
end
function love.touchmoved(id, x, y)
  local t = touches[id]
  if t and t.kind == 'stick' then
    local L = padLayout()
    local dx, dy = (x - L.stick.x)/L.stick.r, (y - L.stick.y)/L.stick.r
    local l = math.sqrt(dx*dx + dy*dy)
    if l > 1 then dx, dy = dx/l, dy/l end
    if l < .18 then dx, dy = 0, 0 end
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
  if app.screen == 'match' and not app.paused and not (match and match.phase == 'end' and match.phaseT > 2) then return end
  local lx, ly = toLogical(x, y)
  tapLogical(lx, ly)
end

function love.focus(f) if not f and app.screen == 'match' and match and match.phase ~= 'end' then app.paused = true; app.psel = 1; Snd.crowd(false) end end
function love.visible(v) if not v and app.screen == 'match' and match and match.phase ~= 'end' then app.paused = true; app.psel = 1; Snd.crowd(false) end end

---------------------------------------------------------------- carga y bucle
function love.load(args)
  love.math.setRandomSeed(os.time())
  g.setDefaultFilter('linear', 'linear')
  g.setLineStyle('smooth')
  layout()
  loadSettings()
  Snd.load()
  newDemo()
  for _, a in ipairs(args or {}) do
    if a == '--test' then testMode = 'test' end
    if a == '--shots' then testMode = 'shots' end
    if a == '--cover' then require('devtest').cover(R, FONTFILE); love.event.quit() return end
  end
  if testMode then require('devtest').run({app=app, M=M, Teams=Teams, startMatch=startMatch, getMatch=function() return match end,
    setMatch=function(m) match = m end, newDemo=newDemo, getDemo=function() return demo end, menuAction=menuAction, readCtrl=readCtrl}) end
end

local STEP = 1/60
local acc = 0
function love.update(dt)
  dt = min(dt, .1)
  app.t = app.t + dt
  if app.screen ~= 'match' then menuAxis(dt) end
  if app.paused then return end
  acc = acc + dt
  local m = app.screen == 'match' and match or demo
  local inputs
  if app.screen == 'match' and match then inputs = {readCtrl(1), readCtrl(2)} end
  local first = true
  while acc >= STEP do
    acc = acc - STEP
    if m then
      M.update(m, STEP, inputs)
      if first and inputs then
        for c = 1, 2 do inputs[c].passP, inputs[c].shootP = false, false end
        first = false
      end
    end
  end
  if m == match and match then Snd.events(match) elseif demo then for i = #demo.events, 1, -1 do demo.events[i] = nil end end
  if demo and demo.phase == 'goal' and app.screen ~= 'match' then end
  if demo and app.screen ~= 'match' and demo.time > 240 then newDemo() end
end

---------------------------------------------------------------- dibujo
local function panel(x, y, w, h, a)
  g.setColor(.05, .07, .12, a or .78); g.rectangle('fill', x, y, w, h, 12, 12)
  g.setColor(1, 1, 1, .14); g.setLineWidth(2); g.rectangle('line', x, y, w, h, 12, 12)
end

local function kitChip(kit, x, y, s)
  g.push(); g.translate(x, y); g.scale(s or 1)
  R.figure(kit, {.95, .78, .62}, {.2, .13, .08}, 0, 1, 0, false, nil, {view='front'})
  g.pop()
end

local function scoreboard(m)
  local t1, t2 = m.teams[1], m.teams[2]
  local cx = W/2
  local w = 430
  panel(cx - w/2, 12, w, 54)
  g.setColor(t1.kit.shirt); g.rectangle('fill', cx - w/2 + 14, 24, 26, 30, 5)
  g.setColor(t1.kit.second); g.rectangle('fill', cx - w/2 + 14, 46, 26, 8, 3)
  g.setColor(t2.kit.shirt); g.rectangle('fill', cx + w/2 - 40, 24, 26, 30, 5)
  g.setColor(t2.kit.second); g.rectangle('fill', cx + w/2 - 40, 46, 26, 8, 3)
  g.setColor(OL); g.setLineWidth(2)
  g.rectangle('line', cx - w/2 + 14, 24, 26, 30, 5); g.rectangle('line', cx + w/2 - 40, 24, 26, 30, 5)
  txt(t1.def.short, cx - w/2 + 50, 16, 34, {1, 1, 1})
  txt(t2.def.short, cx + w/2 - 50, 16, 34, {1, 1, 1}, 'right')
  txt(m.score[1]..' - '..m.score[2], cx, 14, 40, {1, .92, .45}, 'center')
  local mm = M.minute(m)
  panel(cx - 38, 70, 76, 30, .7)
  txt(mm.."'", cx, 70, 24, {.85, 1, .85}, 'center')
  if m.half == 2 then end
end

local function hud(m)
  scoreboard(m)
  R.radar(m, W - 80 - 16, 120, 76)
  if m.banner then
    local a = min(1, m.banner.t*3)
    txt(m.banner.text, W/2, 108, 30, {1, 1, 1}, 'center', a)
  end
  if m.phase == 'goal' then
    local t = m.phaseT
    local s = 1 + math.max(0, .4 - t)*2
    g.push(); g.translate(W/2, H*.38); g.scale(s)
    txt('¡GOOOL!', 0, -70, 120, {1, .88, .25}, 'center')
    g.pop()
    txt(m.scorer.def.name, W/2, H*.38 + 40, 40, {1, 1, 1}, 'center')
  elseif m.phase == 'half' then
    panel(W/2 - 260, H/2 - 90, 520, 170)
    txt('DESCANSO', W/2, H/2 - 80, 64, {1, .9, .4}, 'center')
    txt(m.teams[1].def.name..'  '..m.score[1]..' - '..m.score[2]..'  '..m.teams[2].def.name, W/2, H/2 + 10, 30, {1, 1, 1}, 'center')
  end
  if m.phase == 'restart' and m.rs and m.rs.ready and m.rs.team.human and not m.rs.taker.gk then
    local hint
    if m.rs.kind == 'throw' then hint = 'Apunta y pulsa PASE'
    elseif m.rs.kind == 'corner' then hint = 'PASE: pase corto · TIRO: centro al área'
    elseif m.rs.kind == 'kickoff' then hint = 'Saque de centro: PASE' end
    if hint then txt(hint, W/2, H - 70, 26, {1, 1, 1}, 'center', .9) end
  end
end

local function endScreen(m)
  if m.phase ~= 'end' then return end
  local a = min(1, m.phaseT)
  g.setColor(0, 0, 0, .45*a); g.rectangle('fill', -2000, -2000, 6000, 6000)
  panel(W/2 - 340, 130, 680, 400, .9*a)
  txt('FINAL DEL PARTIDO', W/2, 146, 52, {1, .9, .4}, 'center', a)
  local t1, t2 = m.teams[1], m.teams[2]
  kitChip(t1.kit, W/2 - 230, 340, 2.4)
  kitChip(t2.kit, W/2 + 230, 340, 2.4)
  txt(m.score[1]..' - '..m.score[2], W/2, 240, 96, {1, 1, 1}, 'center', a)
  txt(t1.def.name, W/2 - 230, 360, 28, {1, 1, 1}, 'center', a)
  txt(t2.def.name, W/2 + 230, 360, 28, {1, 1, 1}, 'center', a)
  local l1, l2 = {}, {}
  for _, gl in ipairs(m.goals) do
    local l = gl.team == 1 and l1 or l2
    l[#l+1] = gl.min.."'"
  end
  txt(table.concat(l1, '  '), W/2 - 230, 400, 22, {.8, .95, .8}, 'center', a)
  txt(table.concat(l2, '  '), W/2 + 230, 400, 22, {.8, .95, .8}, 'center', a)
  local res
  if m.score[1] == m.score[2] then res = 'Empate'
  else res = 'Gana '..(m.score[1] > m.score[2] and t1.def.name or t2.def.name) end
  txt(res, W/2, 440, 34, {1, .9, .5}, 'center', a)
  if m.phaseT > 2 then
    local bl = .6 + .4*math.sin(app.t*5)
    txt(showPad and 'Toca para continuar' or 'Pulsa Intro o A para continuar', W/2, 482, 26, {1, 1, 1}, 'center', bl)
    menuHits[#menuHits+1] = {x=-2000, y=-2000, w=6000, h=6000, fn=function() menuAction('ok') end}
  end
end

local function stars(n, x, y, s)
  for i = 1, 5 do
    local cx = x + (i - 3)*s*1.15
    local pts = {}
    for k = 0, 9 do
      local r = (k % 2 == 0) and s*.5 or s*.22
      local a = -math.pi/2 + k*math.pi/5
      pts[#pts+1] = cx + math.cos(a)*r; pts[#pts+1] = y + math.sin(a)*r
    end
    g.setColor(i <= n and {1, .82, .2} or {1, 1, 1, .18}); g.polygon('fill', pts)
  end
end

local function drawTitle()
  g.setColor(0, 0, 0, .42); g.rectangle('fill', -2000, -2000, 6000, 6000)
  local bob = math.sin(app.t*2)*4
  txt('GOLAZO', W/2, 40 + bob, 150, {1, .86, .22}, 'center')
  txt('Fútbol cenital · LaLiga 26/27', W/2, 200, 30, {1, 1, 1}, 'center')
  local items = {
    {'Modo', MODES[app.mode]}, {'Duración', DURS[app.dur][1]}, {'Dificultad', DIFFS[app.diff]}, {nil, 'Elegir equipos  ›'},
  }
  local y0 = 270
  for i, it in ipairs(items) do
    local y = y0 + (i - 1)*74
    local on = app.sel == i
    panel(W/2 - 330, y, 660, 60, on and .9 or .6)
    if on then g.setColor(1, .86, .22); g.setLineWidth(3); g.rectangle('line', W/2 - 330, y, 660, 60, 12, 12) end
    if it[1] then
      txt(it[1], W/2 - 305, y + 8, 30, {.75, .85, 1})
      txt('‹  '..it[2]..'  ›', W/2 + 305, y + 8, 30, on and {1, 1, 1} or {.85, .85, .85}, 'right')
    else
      txt(it[2], W/2, y + 6, 34, on and {1, .86, .22} or {1, 1, 1}, 'center')
    end
    local idx = i
    menuHits[#menuHits+1] = {x=W/2 - 330, y=y, w=660, h=60, fn=function(lx)
      app.sel = idx
      if idx == 4 then menuAction('ok') else menuAction(lx < W/2 and 'left' or 'right') end
    end}
  end
  local help
  if showPad then help = 'Toca una opción para cambiarla'
  elseif app.mode == 2 then help = 'J1: WASD · Z pase · X tiro      J2: flechas · K pase · L tiro      (o un mando cada uno)'
  else help = 'Flechas o WASD para moverte · Z/espacio: pase · X: tiro (mantén para más potencia) · Esc: pausa' end
  txt(help, W/2, H - 52, 21, {1, 1, 1}, 'center', .85)
end

local function drawTeams()
  g.setColor(0, 0, 0, .55); g.rectangle('fill', -2000, -2000, 6000, 6000)
  local who = app.step == 1 and 'Equipo LOCAL' or 'Equipo VISITANTE'
  local sub = ''
  if app.mode == 1 then sub = app.step == 1 and '(lo controlas tú)' or '(la CPU)'
  elseif app.mode == 2 then sub = app.step == 1 and '(jugador 1)' or '(jugador 2)' end
  txt(who..' '..sub, W/2, 14, 44, {1, .86, .22}, 'center')
  local cw, ch, gap = 228, 130, 10
  local x0 = W/2 - (5*cw + 4*gap)/2
  local y0 = 80
  for i, t in ipairs(Teams) do
    local cx = x0 + ((i - 1) % 5)*(cw + gap)
    local cy = y0 + floor((i - 1)/5)*(ch + gap)
    local on = app.cursor == i
    local taken = app.step == 2 and i == app.home
    panel(cx, cy, cw, ch, on and .92 or .62)
    if on then g.setColor(app.step == 1 and R.PCOL[1] or R.PCOL[2]); g.setLineWidth(4); g.rectangle('line', cx, cy, cw, ch, 12, 12) end
    local kit = t.home
    if app.step == 2 and Teams.clash(Teams[app.home].home, t.home) then kit = t.away end
    kitChip(kit, cx + 46, cy + ch - 22, 1.75)
    local nm = t.name
    local f = fonts[24]
    local sz = 24
    if f:getWidth(nm)*(24/f:getHeight()) > cw - 96 then sz = 19 end
    txt(nm, cx + 88, cy + 22, sz, taken and {.6, .6, .6} or {1, 1, 1})
    stars(t.stars, cx + 88 + 52, cy + 84, 17)
    if taken then txt('Local', cx + cw - 12, cy + ch - 34, 20, {.75, 1, .75}, 'right') end
    local idx = i
    menuHits[#menuHits+1] = {x=cx, y=cy, w=cw, h=ch, fn=function() app.cursor = idx; menuAction('ok') end}
  end
  local by = y0 + 4*(ch + gap) + 4
  panel(x0, by, 160, 46, .7)
  txt('‹ Atrás', x0 + 80, by + 6, 26, {1, 1, 1}, 'center')
  menuHits[#menuHits+1] = {x=x0, y=by, w=160, h=46, fn=function() menuAction('back') end}
  txt(showPad and 'Toca un equipo' or 'Flechas para elegir · Intro/A para confirmar · Esc/B para volver', W/2 + 80, by + 10, 21, {1, 1, 1}, 'center', .85)
end

local function drawPause()
  g.setColor(0, 0, 0, .55); g.rectangle('fill', -2000, -2000, 6000, 6000)
  panel(W/2 - 220, 220, 440, 270, .92)
  txt('PAUSA', W/2, 232, 60, {1, .86, .22}, 'center')
  local opts = {'Continuar', 'Salir al menú'}
  for i, s in ipairs(opts) do
    local y = 320 + (i - 1)*76
    local on = app.psel == i
    panel(W/2 - 180, y, 360, 60, on and .95 or .5)
    if on then g.setColor(1, .86, .22); g.setLineWidth(3); g.rectangle('line', W/2 - 180, y, 360, 60, 12, 12) end
    txt(s, W/2, y + 8, 32, on and {1, 1, 1} or {.8, .8, .8}, 'center')
    local idx = i
    menuHits[#menuHits+1] = {x=W/2 - 180, y=y, w=360, h=60, fn=function() app.psel = idx; menuAction('ok') end}
  end
end

local function drawPad()
  if not showPad or app.screen ~= 'match' or app.paused or not match or (match.phase == 'end') then return end
  local L = padLayout()
  local s = L.stick
  g.setColor(.05, .07, .12, .35); g.circle('fill', s.x, s.y, s.r, 48)
  g.setColor(1, 1, 1, .45); g.setLineWidth(max(1.5, s.r*.04)); g.circle('line', s.x, s.y, s.r, 48)
  local on = false
  for _, t in pairs(touches) do if t.kind == 'stick' then on = true end end
  g.setColor(1, 1, 1, on and .75 or .45)
  g.circle('fill', s.x + stick.x*s.r*.6, s.y + stick.y*s.r*.6, s.r*.42, 32)
  for _, b in ipairs(L.btns) do
    local pressed = false
    for _, t in pairs(touches) do if t.kind == b.a then pressed = true end end
    local col = b.a == 'shoot' and {.85, .2, .2} or (b.a == 'pass' and {.15, .45, .9} or {.1, .1, .15})
    g.setColor(col[1], col[2], col[3], pressed and .8 or .45); g.circle('fill', b.x, b.y, b.r, 40)
    g.setColor(1, 1, 1, pressed and 1 or .6); g.setLineWidth(max(1.5, b.r*.05)); g.circle('line', b.x, b.y, b.r, 40)
    local f = fonts[24]
    local k = b.r*(b.a == 'pause' and .7 or .5)/f:getHeight()
    g.setFont(f); g.setColor(1, 1, 1, pressed and 1 or .8)
    g.print(b.txt, b.x, b.y, 0, k, k, f:getWidth(b.txt)/2, f:getHeight()/2)
  end
end

function love.draw()
  layout()
  menuHits = {}
  g.clear(.24, .52, .2)
  g.push(); g.translate(ox, oy); g.scale(gs)
  local m = (app.screen == 'match' and match) or demo
  if m then R.drawWorld(m, fonts) end
  if app.screen == 'match' and match then
    hud(match)
    endScreen(match)
    if app.paused then drawPause() end
  elseif app.screen == 'title' then drawTitle()
  elseif app.screen == 'teams' then drawTeams() end
  g.pop()
  drawPad()
  if testMode == 'shots' then require('devtest').afterDraw() end
end
