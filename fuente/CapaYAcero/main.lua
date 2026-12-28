-- El Capitán de las Sombras: plataformas de capa y espada en el Madrid de 1628.
local G = require 'game'
local A = require 'art'
local S = require 'sfx'
local N = require 'niveles'
local E = require 'escena'
local D = require 'dos'
local V = require 'vertical'
local lg = love.graphics

local osName = love.system.getOS()
local mobile = osName == 'iOS' or osName == 'Android'
local showPad = false          -- los botones táctiles aparecen con el primer toque
local mode = mobile and 'touch' or 'kb'
local time, acc = 0, 0
local STEP = 1/120

---------------------------------------------------------------- entrada
local bind = {
  left={'left', 'a'}, right={'right', 'd'}, jump={'space', 'z', 'up', 'w'}, atk={'x', 'j'},
  dash={'c', 'lshift', 'rshift', 'k'}, parry={'v', 'l'}, down={'down', 's'}, rew={'r', 'q'}, gun={'e', 'g', 'n'}, pause={'escape', 'p'}, start={'return', 'kpenter'},
}
local padBind = {
  jump={'a'}, atk={'x'}, dash={'b', 'rightshoulder'}, parry={'y'}, gun={'leftshoulder'}, rew={'back'}, down={'dpdown'}, pause={'start'}, start={'start', 'a'},
  left={'dpleft'}, right={'dpright'},
}
local pressed = {}
local touches = {}   -- id -> {a=acción, x=, y=}
local trigPrev, trigLPrev = false, false

local function anyDown(list) for _, k in ipairs(list) do if love.keyboard.isDown(k) then return true end end return false end
local function padDown(list)
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() and j ~= D.pad then for _, b in ipairs(list) do if j:isGamepadDown(b) then return true end end end
  end
  return false
end
local function padAxis(name)
  local v = 0
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() and j ~= D.pad then local a = j:getGamepadAxis(name); if math.abs(a) > math.abs(v) then v = a end end
  end
  return v
end

local function layout()
  local w, h = lg.getDimensions()
  local sx, sy, sw, sh = 0, 0, w, h
  if love.window.getSafeArea then sx, sy, sw, sh = love.window.getSafeArea() end
  local u = math.min(math.min(w, h)/100, 4.2)
  local r, m, gap = 8*u, 5*u, 2.2*u
  local B = {u=u}
  local by = sy+sh-m-r
  B.left  = {x=sx+m+r, y=by-2*u, r=r}
  B.right = {x=sx+m+3*r+gap, y=by-2*u, r=r}
  local rx = sx+sw-m-r
  B.jump  = {x=rx, y=by, r=r}
  B.atk   = {x=rx-2*r-gap, y=by, r=r}
  B.dash  = {x=rx, y=by-2*r-gap, r=r}
  B.parry = {x=rx-2*r-gap, y=by-2*r-gap, r=r}
  B.gun = {x=rx-4*r-2*gap, y=by-r-gap*0.5, r=r*0.8}
  B.pause = {x=sx+sw-m-4.5*u, y=sy+m+4.5*u, r=4.5*u}
  B.rew = {x=sx+m+r*0.75, y=by-2*u-2*r-gap, r=r*0.75}
  B.midX = (B.left.x+B.right.x)/2
  B.zoneX, B.zoneY = sx+sw*0.42, sy+sh*0.35
  return B
end

local function hitButton(x, y)
  local B = layout()
  for _, a in ipairs{'pause', 'jump', 'atk', 'dash', 'parry', 'rew', 'gun'} do
    if a == 'gun' and not G.hasGun then break end
    local b = B[a]
    local dx, dy = x-b.x, y-b.y
    if dx*dx+dy*dy <= (b.r*1.2)^2 then return a end
  end
  if x < B.zoneX and y > B.zoneY then return 'move' end
  return nil
end

local function touchHeld(a) for _, t in pairs(touches) do if t.a == a then return true end end return false end
local function touchMove()
  local B, v = nil, 0
  for _, t in pairs(touches) do
    if t.a == 'move' then B = B or layout(); v = t.x < B.midX and -1 or 1 end
  end
  return v
end

local function loadAct(i)
  G.act = i
  N.load(i)
  G.reset()
  local th = A.loadLevel()
  S.setScene(th.music, th.ambient)
  G.W = (function() local w, h = lg.getDimensions(); return math.max(960, math.min(1560, w/h*720)) end)()
  G.snapCamera()
  D.reset()
  pcall(function() love.filesystem.write('acto.txt', tostring(i)) end)
end
G.loadAct = loadAct
local function changeAct(d)
  local i = math.max(1, math.min(#N.list, G.act + d))
  if i ~= G.act then loadAct(i); S.play('coin', 0.4) end
end

local function togglePause()
  if G.st == 'play' then G.st = 'pause' elseif G.st == 'pause' then G.st = 'play' end
end
local function toTitle() loadAct(G.act); G.st = 'title'; pressed = {} end      -- desde la pausa: volver a la portada, donde se elige capítulo
local function startOrContinue()
  if G.st == 'title' then G.st = 'play'; pressed = {}; E.start()
  elseif G.st == 'pause' then G.st = 'play'; pressed = {}
  elseif G.st == 'end' and G.endT > 1.5 then
    if G.act < #N.list and not N.list[G.act+1].sala then loadAct(G.act+1); G.st = 'play' else loadAct(1); G.st = 'title' end
    pressed = {}
  end
end

function love.keypressed(k)
  if D.key(k, G.st) then return end                       -- teclado numérico: segundo jugador
  showPad = false; mode = 'kb'
  if k == 'm' then S.toggleMute() end
  if k == 'f' or k == 'f11' then love.window.setFullscreen(not love.window.getFullscreen()) end
  for a, list in pairs(bind) do for _, q in ipairs(list) do if q == k then pressed[a] = true end end end
  if G.st == 'scene' then
    if pressed.pause then E.skip() elseif pressed.rew then E.press('rew') elseif pressed.jump or pressed.atk or pressed.start then E.press('go') end
    pressed = {}
  elseif G.st ~= 'play' then
    if pressed.pause and G.st == 'pause' then togglePause(); pressed = {}
    elseif G.st == 'pause' and (pressed.rew or k == 'backspace') then toTitle()
    elseif G.st == 'title' and (k == 'left' or k == 'a') then changeAct(-1)
    elseif G.st == 'title' and (k == 'right' or k == 'd') then changeAct(1)
    elseif pressed.start or pressed.jump then startOrContinue() end
  elseif pressed.pause then togglePause(); pressed = {} end
end

function love.joystickremoved(j) D.removed(j) end
function love.gamepadpressed(j, b)
  if D.button(j, b, G.st) then return end                 -- era el segundo jugador
  showPad = false; mode = 'pad'
  for a, list in pairs(padBind) do for _, q in ipairs(list) do if q == b then pressed[a] = true end end end
  if G.st == 'scene' then
    if b == 'start' then E.skip() elseif pressed.rew then E.press('rew') elseif pressed.jump or pressed.atk then E.press('go') end
    pressed = {}
  elseif G.st ~= 'play' then
    if G.st == 'pause' and (b == 'back' or b == 'b') then toTitle()
    elseif G.st == 'title' and b == 'dpleft' then changeAct(-1)
    elseif G.st == 'title' and b == 'dpright' then changeAct(1)
    elseif pressed.start then startOrContinue() end
    pressed = {}
  elseif pressed.pause then togglePause(); pressed = {} end
end

-- menús con el móvil de pie: cada botón tiene su sitio; devuelve true si se ha encargado del toque
local function pressMenu(x, y)
  if not V.on(G.st) then return false end
  local a = V.hit(x, y)
  if a == 'prev' then changeAct(-1) elseif a == 'next' then changeAct(1)
  elseif a == 'exit' then toTitle()
  elseif G.st == 'scene' then E.press('go')                 -- la página de misión se pasa tocando en cualquier sitio
  elseif a == 'go' then startOrContinue() end
  return true
end

function love.touchpressed(id, x, y)
  showPad = true; mode = 'touch'
  if pressMenu(x, y) then touches[id] = {a='none', x=x, y=y}; return end
  if G.st == 'scene' then
    -- arriba a la derecha, saltar la escena; en cualquier otro sitio, seguir
    local w, h = lg.getDimensions()
    touches[id] = {a='none', x=x, y=y}
    if x > w*0.78 and y < h*0.17 then E.skip() else E.press('go') end
    return
  end
  if G.st ~= 'play' then
    touches[id] = {a='none', x=x, y=y}
    local w, h = lg.getDimensions()
    if G.st == 'pause' and y > h*0.72 then toTitle()
    elseif G.st == 'title' and x < w*0.25 then changeAct(-1)
    elseif G.st == 'title' and x > w*0.75 then changeAct(1)
    else startOrContinue() end
    return
  end
  local a = hitButton(x, y)
  touches[id] = {a=a or 'none', x=x, y=y, y0=y}
  if a == 'pause' then togglePause() elseif a and a ~= 'move' then pressed[a] = true end
end
function love.touchmoved(id, x, y) local t = touches[id]; if t then t.x, t.y = x, y end end
function love.touchreleased(id) touches[id] = nil end
function love.mousepressed(x, y, _, istouch)
  if istouch or pressMenu(x, y) then return end
  if G.st == 'scene' then E.press('go') elseif G.st ~= 'play' then startOrContinue() end
end

function love.focus(f) if not f and G.st == 'play' then G.st = 'pause' end end
function love.visible(v) if not v and G.st == 'play' then G.st = 'pause' end end

---------------------------------------------------------------- bucle
local function viewport()
  local w, h = lg.getDimensions()
  local LW = math.max(960, math.min(1560, w/h*720))
  local sc = math.min(w/LW, h/720)
  return LW, sc, (w-LW*sc)/2, (h-720*sc)/2, w, h
end

function love.load()
  math.randomseed(os.time())
  A.init()
  S.init()
  G.W = viewport()
  local saved = 1
  pcall(function() saved = tonumber((love.filesystem.read('acto.txt'))) or 1 end)
  loadAct(math.max(1, math.min(#N.list, saved)))
end

function love.update(dt)
  dt = math.min(dt, 0.1)
  time = time + dt
  G.W = viewport()
  S.setMusic(G.st == 'play' or G.st == 'title' or G.st == 'scene')
  E.inkT = math.max(0, E.inkT - dt)
  if G.thunder then G.thunder = nil; S.play('thunder', 0.7) end
  if G.st == 'end' then G.endT = G.endT + dt end
  if G.st == 'scene' then
    -- el juego espera; los personajes siguen respirando
    local trigL = padAxis('triggerleft') > 0.5
    if trigL and not trigLPrev then E.press('rew') end
    trigLPrev = trigL
    pressed = {}; acc = 0
    G.shake = math.max(0, G.shake - dt*40); G.flash = math.max(0, G.flash-dt); G.fade = math.max(0, G.fade-dt*1.6); G.red = math.max(0, G.red-dt)
    E.update(dt)
    G.p.animT = G.p.animT + dt
    A.animate(G.p, dt); A.updateCape(G.p, dt, time)
    for _, e in ipairs(G.enemies) do e.animT = e.animT + dt; A.animate(e, dt); if e.kind == 'elite' then A.updateCape(e, dt, time) end end
    for _, n in ipairs(E.npcs) do n.animT = n.animT + dt; A.animate(n, dt) end
    return
  end
  if G.st ~= 'play' then
    pressed = {}; acc = 0
    if G.st ~= 'pause' then G.p.animT = G.p.animT + dt; A.animate(G.p, dt); A.updateCape(G.p, dt, time) end
    return
  end

  local I = {}
  local mx = 0
  if anyDown(bind.left) or padDown(padBind.left) then mx = mx-1 end
  if anyDown(bind.right) or padDown(padBind.right) then mx = mx+1 end
  local ax = padAxis('leftx'); if math.abs(ax) > 0.35 then mx = ax end
  local tm = touchMove(); if tm ~= 0 then mx = tm end
  I.mx = mx
  I.jump = anyDown(bind.jump) or padDown(padBind.jump) or touchHeld('jump')
  I.atk = anyDown(bind.atk) or padDown(padBind.atk) or touchHeld('atk')               -- mantenida: golpe fuerte
  I.parry = anyDown(bind.parry) or padDown(padBind.parry) or touchHeld('parry') or (not G.hasGun and padDown(padBind.gun))   -- mantenida: guardia
  -- abajo: tecla, cruceta, stick o arrastrar hacia abajo el dedo que mueve
  I.down = anyDown(bind.down) or padDown(padBind.down) or padAxis('lefty') > 0.55
  for _, t in pairs(touches) do if t.a == 'move' and t.y - (t.y0 or t.y) > 26 then I.down = true end end
  I.rew = anyDown(bind.rew) or padDown(padBind.rew) or touchHeld('rew') or padAxis('triggerleft') > 0.5
  I.rewP = pressed.rew or (padAxis('triggerleft') > 0.5 and not trigLPrev)
  trigLPrev = padAxis('triggerleft') > 0.5
  local trig = padAxis('triggerright') > 0.5
  if pressed.gun and not G.hasGun and mode == 'pad' then pressed.parry = true end    -- sin pistola, ese botón del mando para
  I.jumpP, I.atkP, I.parryP = pressed.jump, pressed.atk, pressed.parry
  I.gunP = pressed.gun
  I.dashP = pressed.dash or (trig and not trigPrev)
  trigPrev = trig
  pressed = {}

  acc = acc + dt
  local n = 0
  while acc >= STEP and n < 14 do
    G.step(STEP, I)
    I.jumpP, I.atkP, I.dashP, I.parryP, I.rewP, I.gunP = false, false, false, false, false, false
    acc = acc - STEP; n = n + 1
  end
  if n == 14 then acc = 0 end
  A.animate(G.p, dt); A.updateCape(G.p, dt, time)
  for _, e in ipairs(G.enemies) do
    A.animate(e, dt)
    if e.kind == 'elite' then A.updateCape(e, dt, time) end
  end
  for _, n in ipairs(E.npcs) do n.animT = n.animT + dt; A.animate(n, dt) end
  D.animate(A, dt)
end

---------------------------------------------------------------- botones táctiles
local function icon(a, x, y, r)
  lg.setLineWidth(math.max(2, r*0.09))
  if a == 'left' then lg.polygon('fill', x-r*0.38, y, x+r*0.22, y-r*0.36, x+r*0.22, y+r*0.36)
  elseif a == 'right' then lg.polygon('fill', x+r*0.38, y, x-r*0.22, y-r*0.36, x-r*0.22, y+r*0.36)
  elseif a == 'jump' then lg.line(x-r*0.34, y+r*0.02, x, y-r*0.36, x+r*0.34, y+r*0.02)
  elseif a == 'atk' then lg.line(x-r*0.32, y+r*0.12, x+r*0.34, y-r*0.42); lg.line(x-r*0.3, y-r*0.14, x-r*0.06, y+r*0.14)
  elseif a == 'dash' then lg.line(x-r*0.34, y-r*0.42, x-r*0.04, y-r*0.14, x-r*0.34, y+r*0.14); lg.line(x+r*0.0, y-r*0.42, x+r*0.3, y-r*0.14, x+r*0.0, y+r*0.14)
  elseif a == 'parry' then lg.polygon('line', x-r*0.28, y-r*0.42, x+r*0.28, y-r*0.42, x+r*0.28, y-r*0.1, x, y+r*0.16, x-r*0.28, y-r*0.1)
  elseif a == 'rew' then lg.line(x+r*0.05, y-r*0.4, x-r*0.3, y-r*0.1, x+r*0.05, y+r*0.2); lg.line(x+r*0.4, y-r*0.4, x+r*0.05, y-r*0.1, x+r*0.4, y+r*0.2)
  elseif a == 'gun' then lg.line(x-r*0.4, y-r*0.3, x+r*0.4, y-r*0.3); lg.line(x-r*0.4, y-r*0.3, x-r*0.4, y-r*0.12, x-r*0.1, y-r*0.12, x-r*0.28, y+r*0.2); lg.circle('line', x-r*0.02, y-r*0.14, r*0.09)
  elseif a == 'pause' then lg.rectangle('fill', x-r*0.3, y-r*0.35, r*0.2, r*0.7); lg.rectangle('fill', x+r*0.1, y-r*0.35, r*0.2, r*0.7) end
end
local LABEL = {jump='SALTO', atk='ESPADA', dash='CARRERA', parry='PARADA', rew='ATRÁS', gun='PISTOLA'}
local padFont, padFontU

local function drawPad()
  if not showPad or G.st ~= 'play' then return end
  local B = layout()
  if padFontU ~= B.u then padFont = lg.newFont('font/TorreFarfan.ttf', math.max(8, math.floor(B.u*2.5))); padFontU = B.u end
  local tm = touchMove()
  for _, a in ipairs{'left', 'right', 'jump', 'atk', 'dash', 'parry', 'rew', 'pause', G.hasGun and 'gun' or nil} do
    local b = B[a]
    local on = touchHeld(a) or (a == 'left' and tm < 0) or (a == 'right' and tm > 0)
    lg.setColor(0.05, 0.02, 0.1, on and 0.5 or 0.28); lg.circle('fill', b.x, b.y, b.r)
    lg.setColor(1, 0.88, 0.6, on and 0.9 or 0.45); lg.setLineWidth(1.5); lg.circle('line', b.x, b.y, b.r)
    lg.setColor(1, 0.93, 0.8, on and 1 or 0.7)
    icon(a, b.x, b.y, b.r)
    if LABEL[a] then
      lg.setFont(padFont)
      lg.printf(LABEL[a], b.x-b.r, b.y+b.r*0.34, b.r*2, 'center')
    end
  end
end

function love.draw()
  local LW, sc, ox, oy, w, h = viewport()
  G.W = LW
  local ui = {mode=mode, hudX=84, acts=#N.list}
  if love.window.getSafeArea then
    local sx = love.window.getSafeArea()
    ui.hudX = math.max(84, (sx-ox)/sc + 76)
  end
  local tall = V.on(G.st)
  if tall and G.st == 'title' then V.draw(G, ui, time, A); return end
  lg.push()
  lg.translate(ox, oy); lg.scale(sc)
  ui.safeR = math.max(0, ui.hudX - 84)
  if not (G.st == 'scene' and E.covers()) then A.drawWorld(G, ui, time) end
  if tall then                                             -- el menú va encima, a toda pantalla
  elseif G.st == 'play' then A.drawHud(G, ui, time); E.drawOverlay(G, ui, time, A)
  elseif G.st == 'scene' then E.draw(G, ui, time, A)
  elseif G.st == 'title' then A.drawTitle(G, ui, time)
  elseif G.st == 'pause' then A.drawHud(G, ui, time); A.drawPause(G, ui, time)
  elseif G.st == 'end' then A.drawEnd(G, ui, time) end
  lg.pop()
  -- franjas negras si la pantalla es más ancha o más alta que la vista
  lg.setColor(0, 0, 0)
  if ox > 0.5 then lg.rectangle('fill', 0, 0, ox, h); lg.rectangle('fill', w-ox, 0, ox, h) end
  if oy > 0.5 then lg.rectangle('fill', 0, 0, w, oy); lg.rectangle('fill', 0, h-oy, w, oy) end
  if tall then V.draw(G, ui, time, A) end
  drawPad()
  lg.setColor(1, 1, 1)
end
