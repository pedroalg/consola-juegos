-- Golazo · fútbol arcade cenital para la Consola (LÖVE 11.5)
io.stdout:setvbuf('no')
local Teams = require 'teams'
local M = require 'match'
local R = require 'draw'
local Snd = require 'sound'
local Comp = require 'comp'
local N = require 'net'
local Voz = require 'voz'
-- conexión entre dos consolas: solo existe dentro de la Consola (y al pedirla, el juego se abre también en la otra)
local hayRed, red = pcall(require, 'consola.red')
if not hayRed or type(red) ~= 'table' then red = nil end
local okVer, VERSION = pcall(require, 'version')
if not okVer then VERSION = nil end
local g = love.graphics
local W, H = 1280, 720
local OS = love.system.getOS()
local mobile = OS == 'iOS' or OS == 'Android' or os.getenv('MOB') ~= nil
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin

local app = {screen='title', sel=5, kind=1, csel=1, mode=1, dur=2, diff=2, home=16, away=4, step=1, cursor=16, paused=false, psel=1, t=0, form=1, style=2, tsel=3, offside=true, weather=1, replay=true, assist=2, osel=1, zoom=2}
local DURS = {{'3 min', 3}, {'5 min', 5}, {'8 min', 8}}
local DIFFS = {'Fácil', 'Normal', 'Difícil'}
local MODES = {'1 jugador', '2 jugadores', 'CPU contra CPU', 'En red'}
local KINDS = {'Amistoso', 'Liga', 'Copa'}
local KINDID = {nil, 'liga', 'copa'}
local STYLE_LABEL = {'Defensiva', 'Equilibrada', 'Ofensiva'}
local WEATHER = {'Aleatorio', 'De día', 'De noche', 'Lluvia', 'Noche con lluvia'}
local ASSIST = {'Mucha', 'Normal', 'Poca'}
local ZOOMS = {{'Lejos', .85}, {'Normal', 1}, {'Cerca', 1.3}, {'Muy cerca', 1.6}}
local STYLE_HELP = {'Bloque atrás y a la contra', 'Ni muy arriba ni muy atrás', 'Bloque adelantado, presión y más desmarques'}
local match, demo
local showPad = mobile
local inputMode = mobile and 'touch' or 'kb'
local gs, ox, oy = 1, 0, 0
local helpT = 0          -- tiempo que queda de la tarjeta de controles en el partido
local banner              -- {text, sub, t}
local replay              -- repetición del gol en marcha: {i, from, to, goal}
local intro               -- presentación del partido con las alineaciones: {t}
local rec = {ring={}, seq=0, n=210, tick=0}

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
-- Con el aparato de pie, los menús y los rótulos del partido (pausa, descanso, final) usan un lienzo de
-- 720 de ancho y alto variable dentro del área segura; el partido sigue en el suyo de 1280x720.
local V = {on=false}
function V.lienzo(menu)
  local w, h = g.getDimensions()
  V.on = h > w*1.15
  V.menu = menu and V.on
  if V.menu then
    local ax, ay, aw, ah = love.window.getSafeArea()
    gs = min(aw/720, ah/1180, .9)
    W, H = 720, ah/gs
    ox, oy = ax + (aw - W*gs)/2, ay
    V.x, V.y, V.w, V.h = -ox/gs, -oy/gs, w/gs, h/gs     -- la pantalla entera, para fondos y velos
  elseif menu then
    W, H = 1280, 720
    gs = min(w/W, h/H)
    ox, oy = (w - W*gs)/2, (h - H*gs)/2
    V.x, V.y, V.w, V.h = -ox/gs, -oy/gs, w/gs, h/gs
  else
    -- el partido llena la pantalla entera, tenga la forma que tenga: se ve más campo en vez de franjas negras
    if h > w*1.15 then W = 860; H = W*h/w
    elseif w/h >= 16/9 then H = 720; W = H*w/h
    else W = 1280; H = W*h/w end
    gs = w/W
    ox, oy = 0, 0
    V.x, V.y, V.w, V.h = 0, 0, W, H
    local ax, ay, aw, ah = 0, 0, w, h
    if love.window.getSafeArea then ax, ay, aw, ah = love.window.getSafeArea() end
    V.top, V.right, V.bottom = ay/gs, max(0, w - ax - aw)/gs, max(0, h - ay - ah)/gs
    R.setView(W, H)
  end
end
function V.pinta(menu)
  V.lienzo(menu)
  g.pop(); g.push(); g.translate(ox, oy); g.scale(gs, gs)
  g.setScissor(floor(ox + V.x*gs + .5), floor(oy + V.y*gs + .5), math.ceil(V.w*gs), math.ceil(V.h*gs))
end
local function layout()
  V.lienzo(true)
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
  pcall(love.filesystem.write, 'ajustes2.txt', table.concat({app.mode == 4 and 1 or app.mode, app.dur, app.diff, app.home, app.away, app.kind, Snd.musicOn and 1 or 0, app.offside and 1 or 0,
    app.weather, app.replay and 1 or 0, app.assist, Voz.on and 1 or 0, app.zoom}, ','))
end
local function loadSettings()
  local ok, s = pcall(love.filesystem.read, 'ajustes2.txt')
  if ok and s then
    local v = {}
    for n in s:gmatch('%d+') do v[#v+1] = tonumber(n) end
    if #v >= 5 then
      app.kind = min(3, max(1, v[6] or 1))
      Snd.musicOn = v[7] ~= 0
      app.offside = v[8] ~= 0
      app.weather = min(#WEATHER, max(1, v[9] or 1)); app.replay = v[10] ~= 0; app.assist = min(3, max(1, v[11] or 2))
      Voz.on = v[12] ~= 0; app.zoom = min(#ZOOMS, max(1, v[13] or 2))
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

local function humansCount() return (app.mode == 1 or app.mode == 4) and 1 or (app.mode == 2 and 2 or 0) end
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
  local ord = {a='order', x=pause.x - 5*u - 5.5*u - 3*u, y=pause.y, r=5.5*u}
  return {stick=stk, btns={a, b, pause, ord}, u=u}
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

local net = {t=0}          -- role: 'host' calcula el partido, 'guest' lo recibe
local netIni
local function netReady() return red ~= nil and red.listo() end
local function netCanHost() return netReady() and red.anfitrion() end
local function myId() return net.role == 'guest' and 2 or 1 end
local function mine(tm) return not net.role or tm.id == myId() end
-- en red, la pausa la lleva la anfitriona: la invitada solo la pide
local function setPause(v)
  if net.role == 'guest' then if red then red.enviar({t='pausa', v=v and 1 or 0}) end return end
  app.paused = v
  Voz.pause(v)
  if v then app.psel, app.sub = 1, nil end
  Snd.crowd(not v)
end
local function startMatch(rival)
  local hum = {}
  local h, a = app.home, app.away
  if rival then app.mode = 1; h, a = app.comp.me, rival end
  if app.mode == 1 then hum = {true, nil} elseif app.mode == 2 or app.mode == 4 then hum = {true, true} end
  local tact = app.mode == 1 and {{form=M.FORM_NAMES[app.form], style=M.STYLE_NAMES[app.style]}} or nil
  -- ambiente del partido
  local wz = app.weather
  if wz == 1 then local r = love.math.random(); wz = r < .5 and 2 or (r < .72 and 3 or (r < .88 and 4 or 5)) end
  local cond = {night=wz == 3 or wz == 5, rain=wz == 4 or wz == 5}
  local guest = netIni
  if guest then cond = {night=guest.night == 1, rain=guest.rain == 1}; h, a = guest.h, guest.a end
  R.setCond(cond); Snd.rain(cond.rain)
  replay = nil; rec.seq = 0
  match = M.new{home=Teams[h], away=Teams[a], humans=hum, diff=app.diff, tactics=tact, rain=cond.rain, assist=app.assist,
    halfLen=guest and guest.len or DURS[app.dur][2]*60/2, demo=app.mode == 3, teamsMod=Teams, offside=app.offside,
    shootout=rival ~= nil and app.comp.kind == 'copa'}
  net.role = nil
  if guest then
    match.net = true; net.role = 'guest'; net.lastState, net.gap = app.t, 0
  elseif app.mode == 4 then
    net.role = 'host'; net.seq, net.sig, net.in2 = 0, nil, {mx=0, my=0, a=false, b=false, na=0, nb=0}
    net.sesion = red and red.sesion()
    if red then red.enviar({t='ini', h=h, a=a, len=match.halfLen, night=cond.night and 1 or 0, rain=cond.rain and 1 or 0, v=tostring(VERSION)}) end
  end
  match.isComp = rival ~= nil
  match.cond = cond
  match.stats = {{shots=0, corners=0, poss=0}, {shots=0, corners=0, poss=0}}
  intro = not app.noIntro and {t=0} or nil
  R.cam(match, 0, true)
  R.clearFx()
  app.screen, app.paused = 'match', false
  helpT = app.mode == 3 and 0 or 9
  banner = nil
  if not guest then saveSettings() end
  Snd.crowd(true)
  Voz.reset()
  Snd.play('whistle1', .55)
end

local function indexOf(list, v) for i, x in ipairs(list) do if x == v then return i end end return 1 end
-- pantalla de táctica antes del partido (un jugador); rival = índice del rival, back = pantalla a la que vuelve
local function openTactics(mine, rival, back)
  if app.tactTeam ~= mine then
    app.tactTeam = mine
    app.form, app.style = indexOf(M.FORM_NAMES, Teams[mine].form), indexOf(M.STYLE_NAMES, Teams[mine].style)
  end
  app.tact = {mine=mine, rival=rival, back=back}
  app.screen, app.tsel = 'tactics', 3
end
local function applyTactics()
  if match and app.mode == 1 then M.setTactics(match.teams[1], M.FORM_NAMES[app.form], M.STYLE_NAMES[app.style]) end
end

-- orden rápida sin pausar: -1 replegar, +1 más arriba, o directamente 1..3
local ORDER_LABEL = {'Replegar', 'Equilibrar', 'Atacar'}
local function quickOrder(d, abs_)
  if not match or app.mode ~= 1 then return end
  local n = abs_ and d or max(1, min(3, app.style + d))
  app.style = n
  applyTactics()
  banner = {text='Orden: ' .. ORDER_LABEL[n], t=1.6}
end

local function leaveMatch()
  if net.role and netReady() then red.enviar({t=net.role == 'host' and 'fin' or 'fuera'}) end
  if net.role == 'guest' then app.mode = net.prevMode or 1 end
  net.role = nil
  app.screen = (match and match.isComp and app.comp) and 'comp' or 'title'
  app.paused = false; match = nil; Snd.crowd(false); app.csel, app.confirm = 1, false
  replay = nil; intro = nil; R.setCond(nil); Snd.rain(false); Voz.stop()
end

local function openComp()
  local kind = KINDID[app.kind]
  app.comp = Comp.load(kind, Teams)
  if app.comp then app.screen, app.csel, app.confirm = 'comp', 1, false
  else app.screen, app.step, app.cursor = 'teams', 1, app.home end
end

---------------------------------------------------------------- repetición del gol
-- Se guardan los últimos 7 s del partido (30 veces por segundo) en un anillo de tablas que se reutilizan.
local function snapTo(t, m)
  t.p = t.p or {}
  for i, p in ipairs(m.everyone) do
    local q = t.p[i] or {}
    t.p[i] = q
    for k in pairs(q) do q[k] = nil end
    for k, v in pairs(p) do local ty = type(v) if ty == 'number' or ty == 'boolean' then q[k] = v end end
  end
  local b, tb = m.ball, t.b or {}
  t.b = tb
  for k in pairs(tb) do tb[k] = nil end
  for k, v in pairs(b) do local ty = type(v) if ty == 'number' or ty == 'boolean' then tb[k] = v end end
  t.owner, t.phase, t.phaseT, t.camX, t.camY, t.rs, t.scorer, t.pend = b.owner, m.phase, m.phaseT, m.camX, m.camY, m.rs, m.scorer, m.pend
end
local function applySnap(t, m)
  for i, p in ipairs(m.everyone) do
    local q = t.p[i]
    for k, v in pairs(p) do local ty = type(v) if (ty == 'number' or ty == 'boolean') and q[k] == nil then p[k] = nil end end
    for k, v in pairs(q) do p[k] = v end
  end
  local b = m.ball
  for k, v in pairs(t.b) do b[k] = v end
  b.owner, m.phase, m.phaseT, m.camX, m.camY, m.rs, m.scorer, m.pend = t.owner, t.phase, t.phaseT, t.camX, t.camY, t.rs, t.scorer, t.pend
end
local function recFrame(m, dt)
  rec.tick = rec.tick + dt
  if rec.tick < 1/30 then return end
  rec.tick = rec.tick - 1/30
  if rec.tick > 1/30 then rec.tick = 0 end
  rec.seq = rec.seq + 1
  local t = rec.ring[rec.seq % rec.n + 1] or {}
  rec.ring[rec.seq % rec.n + 1] = t
  snapTo(t, m)
  t.seq = rec.seq
  if m.phase == 'goal' and rec.lastPhase ~= 'goal' then rec.goalSeq = rec.seq end
  rec.lastPhase = m.phase
end
local function frameAt(seq)
  local t = rec.ring[seq % rec.n + 1]
  return t and t.seq == seq and t or nil
end
local function startReplay(m)
  local goal = rec.goalSeq or rec.seq
  local from = max(goal - 135, rec.seq - rec.n + 2, 1)
  while from < goal and not frameAt(from) do from = from + 1 end
  if goal - from < 30 then return end
  rec.now = rec.now or {}
  snapTo(rec.now, m)
  replay = {i=from, from=from, to=min(rec.seq, goal + 40), goal=goal, t=0}
end
local function endReplay(m)
  if not replay then return end
  applySnap(rec.now, m)
  replay = nil
end
local function stepReplay(m, dt)
  local r = replay
  r.t = r.t + dt
  local speed = (r.i > r.goal - 36 and r.i < r.goal + 8) and .4 or 1        -- el remate, a cámara lenta
  r.i = r.i + dt*30*speed
  if r.i >= r.to then endReplay(m) return end
  local i0 = floor(r.i)
  local a, c = frameAt(i0), frameAt(i0 + 1)
  if not a then endReplay(m) return end
  applySnap(a, m)
  if c then
    -- entre dos fotogramas guardados, las posiciones se interpolan
    local f = r.i - i0
    for i, p in ipairs(m.everyone) do
      local qa, qc = a.p[i], c.p[i]
      if abs(qc.x - qa.x) < 3 and abs(qc.y - qa.y) < 3 then p.x, p.y = qa.x + (qc.x - qa.x)*f, qa.y + (qc.y - qa.y)*f end
    end
    local b = m.ball
    if abs(c.b.x - a.b.x) < 6 and abs(c.b.y - a.b.y) < 6 then
      b.x, b.y, b.z = a.b.x + (c.b.x - a.b.x)*f, a.b.y + (c.b.y - a.b.y)*f, a.b.z + (c.b.z - a.b.z)*f
    end
    m.camX, m.camY = a.camX + (c.camX - a.camX)*f, a.camY + (c.camY - a.camY)*f
  end
end

---------------------------------------------------------------- navegación de menús
local function matchOver() return match and match.phase == 'end' and match.phaseT > 1.5 end

local function pauseOpts()
  if app.mode == 1 and not net.role then return {'cont', 'form', 'style', 'subs', 'cam', 'exit'} end
  return {'cont', 'cam', 'exit'}
end

local function menuAction(a)
  if a == 'ok' or a == 'back' then Snd.ui(a) elseif a ~= 'pause' then Snd.ui('move') end
  if app.screen == 'title' then
    if a == 'up' then app.sel = (app.sel - 2) % 6 + 1
    elseif a == 'down' then app.sel = app.sel % 6 + 1
    elseif a == 'left' or a == 'right' then
      local d = a == 'left' and -1 or 1
      if app.sel == 1 then app.kind = (app.kind - 1 + d) % 3 + 1
      elseif app.sel == 2 then if app.kind == 1 then app.mode = (app.mode - 1 + d) % (netCanHost() and 4 or 3) + 1 end
      elseif app.sel == 3 then app.dur = (app.dur - 1 + d) % 3 + 1
      elseif app.sel == 4 then app.diff = (app.diff - 1 + d) % 3 + 1 end
    elseif a == 'ok' then
      if app.sel == 5 then
        saveSettings()
        if app.kind == 1 then app.screen, app.step, app.cursor = 'teams', 1, app.home else openComp() end
      elseif app.sel == 6 then app.screen, app.osel = 'options', 1
      else menuAction('right') end
    end
  elseif app.screen == 'options' then
    if a == 'up' then app.osel = (app.osel - 2) % 8 + 1
    elseif a == 'down' then app.osel = app.osel % 8 + 1
    elseif a == 'back' or (a == 'ok' and app.osel == 8) then saveSettings(); app.screen = 'title'
    elseif a == 'left' or a == 'right' or a == 'ok' then
      local d = a == 'left' and -1 or 1
      if app.osel == 1 then Snd.musicOn = not Snd.musicOn
      elseif app.osel == 2 then app.offside = not app.offside
      elseif app.osel == 3 then app.weather = (app.weather - 1 + d) % #WEATHER + 1
      elseif app.osel == 4 then app.replay = not app.replay
      elseif app.osel == 5 then app.assist = (app.assist - 1 + d) % 3 + 1
      elseif app.osel == 6 then Voz.on = not Voz.on; if not Voz.on then Voz.stop() end
      elseif app.osel == 7 then app.zoom = (app.zoom - 1 + d) % #ZOOMS + 1; R.setZoom(ZOOMS[app.zoom][2]) end
      saveSettings()
    end
  elseif app.screen == 'comp' then
    local c = app.comp
    if a == 'left' or a == 'up' then app.csel = (app.csel - 2) % 3 + 1; app.confirm = false
    elseif a == 'right' or a == 'down' then app.csel = app.csel % 3 + 1; app.confirm = false
    elseif a == 'back' then app.screen = 'title'
    elseif a == 'ok' then
      if app.csel == 1 then
        local rival = Comp.nextRival(c)
        if rival then openTactics(c.me, rival, 'comp') end
      elseif app.csel == 2 then
        if app.confirm then
          Comp.delete(c.kind); app.comp, app.confirm = nil, false
          app.screen, app.step, app.cursor = 'teams', 1, c.me
        else app.confirm = true end
      else app.screen = 'title' end
    end
  elseif app.screen == 'teams' then
    local n = #Teams
    if a == 'left' then app.cursor = (app.cursor - 2) % n + 1
    elseif a == 'right' then app.cursor = app.cursor % n + 1
    elseif a == 'up' then app.cursor = (app.cursor - 1 - V.cols()) % n + 1
    elseif a == 'down' then app.cursor = (app.cursor - 1 + V.cols()) % n + 1
    elseif a == 'ok' then
      if app.kind > 1 then
        app.home = app.cursor
        app.comp = Comp.new(KINDID[app.kind], app.cursor, Teams)
        Comp.save(app.comp); saveSettings()
        app.screen, app.csel, app.confirm = 'comp', 1, false
      elseif app.step == 1 then
        app.home = app.cursor; app.step = 2
        app.cursor = app.away ~= app.home and app.away or (app.home % n + 1)
      elseif app.cursor ~= app.home then
        app.away = app.cursor
        if app.mode == 1 then openTactics(app.home, app.away, 'teams') else startMatch() end
      end
    elseif a == 'back' then
      if app.step == 2 then app.step, app.cursor = 1, app.home else app.screen = 'title' end
    end
  elseif app.screen == 'tactics' then
    if a == 'up' then app.tsel = (app.tsel - 2) % 3 + 1
    elseif a == 'down' then app.tsel = app.tsel % 3 + 1
    elseif a == 'left' or a == 'right' or (a == 'ok' and app.tsel < 3) then
      local d = a == 'left' and -1 or 1
      if app.tsel == 1 then app.form = (app.form - 1 + d) % #M.FORM_NAMES + 1
      elseif app.tsel == 2 then app.style = (app.style - 1 + d) % 3 + 1 end
    elseif a == 'ok' then
      if app.tact.back == 'comp' then startMatch(app.tact.rival) else startMatch() end
    elseif a == 'back' then
      app.screen = app.tact.back
    end
  elseif app.screen == 'match' then
    if app.paused and app.sub then
      -- pantalla de cambios: primero quién sale, luego quién entra
      local sb, tm = app.sub, match.teams[1]
      if sb.step == 1 then
        if a == 'up' then sb.sel = (sb.sel - 3) % 10 + 2 elseif a == 'down' then sb.sel = (sb.sel - 1) % 10 + 2
        elseif a == 'ok' then if not tm.players[sb.sel].off and tm.subsLeft > 0 then sb.step, sb.bsel = 2, 1 end
        elseif a == 'back' or a == 'pause' then app.sub = nil end
      else
        if a == 'up' then sb.bsel = (sb.bsel - 2) % #tm.bench + 1 elseif a == 'down' then sb.bsel = sb.bsel % #tm.bench + 1
        elseif a == 'ok' then
          if M.substitute(match, tm, sb.sel, sb.bsel) then sb.step = 1 end
        elseif a == 'back' or a == 'pause' then sb.step = 1 end
      end
    elseif app.paused then
      local ops = pauseOpts()
      local np, id = #ops, ops[app.psel] or 'cont'
      if a == 'back' or a == 'pause' then setPause(false)
      elseif a == 'up' then app.psel = (app.psel - 2) % np + 1
      elseif a == 'down' then app.psel = app.psel % np + 1
      elseif (id == 'form' or id == 'style' or id == 'cam') and (a == 'left' or a == 'right' or a == 'ok') then
        local d = a == 'left' and -1 or 1
        if id == 'form' then app.form = (app.form - 1 + d) % #M.FORM_NAMES + 1; applyTactics()
        elseif id == 'style' then app.style = (app.style - 1 + d) % 3 + 1; applyTactics()
        else app.zoom = (app.zoom - 1 + d) % #ZOOMS + 1; R.setZoom(ZOOMS[app.zoom][2]); R.cam(match, 0, true); saveSettings() end
      elseif id == 'subs' then
        if a == 'ok' then app.sub = {step=1, sel=2, bsel=1} end
      elseif a == 'ok' then
        if id == 'cont' then setPause(false) elseif id == 'exit' then leaveMatch() end
      elseif a == 'back' or a == 'pause' then setPause(false) end
    elseif matchOver() then
      if a == 'ok' or a == 'pause' or a == 'back' then leaveMatch() end
    elseif a == 'pause' then setPause(true) end
  end
end

local KEYNAV = {up={'up', 'w'}, down={'down', 's'}, left={'left', 'a'}, right={'right', 'd'},
  ok={'return', 'kpenter', 'space', 'z'}, back={'escape', 'backspace', 'x'}}
local function playing() return app.screen == 'match' and not app.paused and not matchOver() end

-- una pulsación cualquiera salta la presentación, la repetición o el descanso
local function skipOverlay()
  if app.screen ~= 'match' or app.paused or not match then return false end
  if net.role == 'guest' then
    -- la presentación y el descanso los pasa la anfitriona: se le pide
    if intro or (match.phase == 'half' and match.phaseT > 1.2) then red.enviar({t='skip'}) return true end
    return false
  end
  if intro then if intro.t > .5 then intro = nil end return true end
  if replay then endReplay(match) return true end
  if match.phase == 'half' and match.phaseT > 1.2 and not match.halfAck then match.halfAck = true return true end
  return false
end

function love.keypressed(k)
  showPad = false
  inputMode = 'kb'
  if k == 'm' and not playing() then Snd.musicOn = not Snd.musicOn; saveSettings() return end
  if k == 'o' and app.screen == 'title' then app.screen, app.osel = 'options', 1 return end
  if k ~= 'escape' and k ~= 'p' and k ~= 'f11' and skipOverlay() then return end
  if k == 'f11' then love.window.setFullscreen(not love.window.getFullscreen()) return end
  if playing() then
    if k == 'escape' or k == 'p' then menuAction('pause') return end
    if k == '1' or k == '2' or k == '3' then quickOrder(tonumber(k), true) return end
    if k == 'q' then quickOrder(-1) return elseif k == 'e' then quickOrder(1) return end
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
  if b ~= 'start' and skipOverlay() then showPad = false; inputMode = 'pad' return end
  showPad = false
  inputMode = 'pad'
  if playing() then
    if b == 'start' then menuAction('pause') return end
    if b == 'leftshoulder' then quickOrder(-1) return elseif b == 'rightshoulder' then quickOrder(1) return end
    for c = 1, 2 do
      for _, jj in ipairs(padsFor(c)) do
        if jj == j then
          if b == 'a' or b == 'y' then latched[c].a = true end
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
local menuHits = {}
local function hit(x, y, w, h, fn) menuHits[#menuHits+1] = {x=ox + x*gs, y=oy + y*gs, w=w*gs, h=h*gs, fn=fn} end   -- en puntos de pantalla
local function tapLogical(lx, ly)
  for i = #menuHits, 1, -1 do
    local h = menuHits[i]
    if lx >= h.x and lx <= h.x + h.w and ly >= h.y and ly <= h.y + h.h then h.fn(lx, ly) return true end
  end
end

function love.touchpressed(id, x, y)
  if skipOverlay() then showPad = true; inputMode = 'touch' return end
  showPad = true
  inputMode = 'touch'
  if playing() then
    local L = padLayout()
    for _, b in ipairs(L.btns) do
      if (x - b.x)^2 + (y - b.y)^2 < (b.r*1.3)^2 then
        touches[id] = {kind=b.a}
        if b.a == 'a' then latched[1].a = true elseif b.a == 'b' then latched[1].b = true
        elseif b.a == 'pause' then menuAction('pause')
        elseif b.a == 'order' then quickOrder(app.style >= 3 and 1 or app.style + 1, true) end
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
  tapLogical(x, y)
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
  tapLogical(x, y)
end

local function autoPause()
  if app.screen == 'match' and match and match.phase ~= 'end' and not app.paused then setPause(true) end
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
  Voz.load()
  R.load()
  R.setZoom(ZOOMS[app.zoom][2])
  newDemo()
  if love.filesystem.getInfo('dev.lua') then require('dev')(app, {M=M, R=R, Teams=Teams, startMatch=startMatch, menuAction=menuAction, latched=latched, getMatch=function() return match end, setInput=function(m) inputMode=m end}) end
end

local BANNERS = {throw='Saque de banda', corner='Córner', goalkick='Saque de puerta', penalty='¡Penalti!'}

local function handleEvents(m)
  for _, e in ipairs(m.events) do
    if m.stats then
      if e[1] == 'shot' and m.stats[e[2]] then m.stats[e[2]].shots = m.stats[e[2]].shots + 1 end
      if e[1] == 'whistle' and e[2] == 'corner' and m.rs then m.stats[m.rs.team.id].corners = m.stats[m.rs.team.id].corners + 1 end
    end
    if e[1] == 'whistle' and BANNERS[e[2]] then banner = {text=BANNERS[e[2]], t=1.6} end
    if e[1] == 'save' then banner = {text='¡Paradón!', t=1.2} end
    if e[1] == 'post' then banner = {text='¡Al palo!', t=1.2} end
    if e[1] == 'chip' then banner = {text='¡Vaselina!', t=1.1} end
    if e[1] == 'foul' then
      local pd = m.pend
      local who = pd and pd.by and pd.by.name or ''
      if e[3] == 'yellow' then banner = {text='Falta · amarilla a ' .. who, t=2.6}
      elseif e[3] == 'red2' then banner = {text='Segunda amarilla: expulsado ' .. who, t=2.8}
      elseif e[3] == 'red' then banner = {text='¡Roja directa a ' .. who .. '!', t=2.8}
      else banner = {text=pd and pd.kind == 'penalty' and '¡Penalti!' or 'Falta', t=1.6} end
    end
    if e[1] == 'offside' then banner = {text='Fuera de juego', t=1.8} end
    if e[1] == 'sub' and m.phase == 'play' and not app.paused then banner = {text='Cambio en ' .. m.teams[e[2]].def.name .. ': entra ' .. e[3], t=2.2} end
    if e[1] == 'shootout' then banner = {text='Tanda de penaltis', t=2.4} end
    if e[1] == 'tactic' and m.phase == 'play' then
      local nm = m.teams[e[2]].def.name
      banner = {text=e[3] == 'ofensivo' and (nm .. ' se vuelca al ataque') or (e[3] == 'defensivo' and (nm .. ' se cierra atrás') or (nm .. ' se recoloca')), t=2}
    end
  end
  Voz.events(m)
  Snd.events(m)
end

---------------------------------------------------------------- dos consolas en red
-- la conexión se corta o la otra consola se va: la anfitriona sigue contra la máquina, la invitada vuelve a la portada
local function netDrop(why)
  if net.role == 'host' then
    net.role = nil
    app.mode = 1
    if match then
      local tm = match.teams[2]
      tm.human, tm.ctrl, tm.charge, tm.aimMate = false, nil, nil, nil
      if match.phase ~= 'end' then banner = {text=why .. ': sigues contra la máquina', t=4} end
    end
  elseif net.role == 'guest' then
    net.role = nil
    app.mode = net.prevMode or 1
    -- con el partido acabado se queda viendo el resumen
    if match and match.phase == 'end' then return end
    leaveMatch()
    if why then app.notice = {text=why, t=6} end
  end
end

local function netMsg(msg)
  local t = msg.t
  if t == 'ini' then
    local h, a, len = tonumber(msg.h), tonumber(msg.a), tonumber(msg.len)
    if net.role == 'host' and red.anfitrion() then return end
    if not (h and a and len) or h ~= floor(h) or a ~= floor(a) or h < 1 or a < 1 or h > #Teams or a > #Teams or h == a or len < 10 or len > 3600 then return end
    if net.role ~= 'guest' then net.prevMode = app.mode == 4 and 1 or app.mode end
    net.role = nil
    app.mode, app.paused, app.sub = 4, false, nil
    netIni = {h=h, a=a, len=len, night=msg.night, rain=msg.rain}
    startMatch()
    netIni = nil
    net.sesion = red.sesion()
  elseif net.role == 'guest' and match then
    if t == 's' then
      local st = N.unpack(msg.d)
      if st and N.apply(match, st, R.liftUnit(), app.t - net.lastState) then
        net.lastState = app.t
        local pau = st.flags % 2 == 1
        if pau ~= app.paused then
          app.paused = pau
          if pau then app.psel, app.sub = 1, nil end
          Snd.crowd(not pau)
        end
        if floor(st.flags/2) % 2 == 0 then intro = nil end
      end
    elseif t == 'hud' then N.applyHud(match, msg)
    elseif t == 'ev' then N.applyEvents(match, msg)
    elseif t == 'fin' then netDrop(match.phase ~= 'end' and 'La otra consola salió del partido' or nil)
    end
  elseif net.role == 'host' and match then
    if t == 'c' then
      local i = net.in2
      local mx, my, na, nb = tonumber(msg.mx), tonumber(msg.my), tonumber(msg.na), tonumber(msg.nb)
      if mx and my and na and nb then
        i.mx, i.my = max(-1, min(1, mx/100)), max(-1, min(1, my/100))
        i.a, i.b = msg.a == 1, msg.b == 1
        if na ~= i.na then i.na, i.aP = na, true end
        if nb ~= i.nb then i.nb, i.bP = nb, true end
      end
    elseif t == 'skip' then skipOverlay()
    elseif t == 'pausa' then if (msg.v == 1) ~= app.paused and match.phase ~= 'end' then setPause(msg.v == 1) end
    elseif t == 'fuera' then netDrop('La otra consola salió del partido')
    end
  end
end

local function netHud()
  local h, sig = N.hud(match)
  if sig ~= net.sig then net.sig = sig; red.enviar(h) end
end

local function netPump(dt)
  if not red then return end
  local ok = red.listo()
  -- al juntarse las dos en la portada, la anfitriona propone el partido en red
  if ok and not net.was and app.screen == 'title' and red.anfitrion() then app.kind, app.mode = 1, 4 end
  net.was = ok
  if net.role and (not ok or red.sesion() ~= net.sesion) then netDrop('Se perdió la conexión') end
  if not net.role and app.mode == 4 and not (ok and red.anfitrion()) then app.mode = 1 end
  for msg in red.mensajes() do
    if type(msg) == 'table' then netMsg(msg) end
  end
  if net.role == 'host' and match then
    net.t = net.t - dt
    if net.t <= 0 then
      net.t = 1/30
      net.seq = net.seq + 1
      red.enviarRapido({t='s', d=N.pack(match, net.seq, (app.paused and 1 or 0) + (intro and 2 or 0), R.liftUnit())})
      if net.seq % 4 == 0 then netHud() end
    end
  end
end

-- anfitriona: los controles que llegan de la otra consola, como si fueran un mando más
local function netInput()
  local i = net.in2
  local inp = {mx=i.mx, my=i.my, a=i.a or i.aP or false, b=i.b or i.bP or false, aP=i.aP or false, bP=i.bP or false}
  i.aP, i.bP = false, false
  return inp
end

-- invitada: envía sus controles y mueve con suavidad lo que recibe
local function guestUpdate(dt)
  local c = readCtrl(1)
  if c.aP then net.na = ((net.na or 0) + 1) % 1000 end
  if c.bP then net.nb = ((net.nb or 0) + 1) % 1000 end
  net.t = net.t - dt
  if net.t <= 0 and net.role == 'guest' then
    net.t = 1/30
    red.enviarRapido({t='c', mx=floor(c.mx*100 + .5), my=floor(c.my*100 + .5), a=c.a and 1 or 0, b=c.b and 1 or 0, na=net.na or 0, nb=net.nb or 0})
  end
  if helpT > 0 then
    helpT = helpT - dt
    if match.phase == 'play' and match.phaseT > 4 then helpT = min(helpT, 1) end
  end
  if intro then
    intro.t = intro.t + dt
    R.cam(match, dt)
    return
  end
  N.step(match, dt)
  if match.phase == 'end' and not match.jingled then
    match.jingled = true
    local d = match.score[2] - match.score[1]
    if d ~= 0 then Snd.play(d > 0 and 'victoria' or 'derrota', .7) end
  end
  Snd.update(dt, match)
  Voz.update(dt, match)
  R.updateTrail(match.ball)
  R.update(match, dt)
  handleEvents(match)
  R.cam(match, dt)
end

function love.update(dt)
  dt = min(dt, 1/30)
  app.t = app.t + dt
  if app.notice then app.notice.t = app.notice.t - dt; if app.notice.t <= 0 then app.notice = nil end end
  netPump(dt)
  if banner then banner.t = banner.t - dt; if banner.t <= 0 then banner = nil end end
  Snd.music(app.screen ~= 'match')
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
  if match.net then guestUpdate(dt) return end
  local inputs = {}
  if net.role == 'host' then inputs[1] = readCtrl(1); inputs[2] = netInput()
  elseif app.mode == 1 or app.mode == 4 then inputs[1] = readCtrl(1)
  elseif app.mode == 2 then inputs[1] = readCtrl(1); inputs[2] = readCtrl(2) end
  if helpT > 0 then
    helpT = helpT - dt
    if match.phase == 'play' and match.phaseT > 4 then helpT = min(helpT, 1) end
  end
  if helpT > 1 and inputs[1] and (inputs[1].aP or inputs[1].mx ~= 0 or inputs[1].my ~= 0) and match.phaseT > 1.5 then helpT = 1 end
  if intro then
    intro.t = intro.t + dt
    if intro.t > 12 then intro = nil end
    R.cam(match, dt)
    return
  end
  if replay then
    stepReplay(match, dt)
    Snd.update(dt, match)
  Voz.update(dt, match)
    return
  end
  if match.phase == 'half' and match.phaseT > 2.4 and not match.halfAck then
    -- descanso: se queda en el resumen hasta que pulses (o unos segundos si nadie juega)
    match.halfHold = (match.halfHold or 0) + dt
    if match.halfHold > (app.mode == 3 and 6 or 20) then match.halfAck = true end
    return
  end
  if match.phase == 'play' and match.poss and match.stats then
    local st = match.stats[match.poss.id]
    st.poss = st.poss + dt
  end
  M.update(match, dt, inputs)
  if net.role == 'host' and #match.events > 0 then netHud(); red.enviar(N.events(match)) end
  recFrame(match, dt)
  if app.replay and not net.role and match.phase == 'goal' and match.phaseT > 2.6 and not match.shoot and match.replayed ~= #match.goalsList then
    match.replayed = #match.goalsList
    startReplay(match)
  end
  if match.phase == 'end' and match.isComp and app.comp and not match.reported then
    match.reported = true
    match.compInfo = Comp.report(app.comp, match.score[1], match.score[2], Teams, match.pens)
    Comp.save(app.comp)
  end
  if match.phase == 'end' and not match.jingled then
    match.jingled = true
    local d = match.score[1] - match.score[2]
    if match.compInfo and match.compInfo.pens then d = match.compInfo.won and 1 or -1 end
    if (app.mode == 1 or net.role) and d ~= 0 then Snd.play(d > 0 and 'victoria' or 'derrota', .7) end
  end
  Snd.update(dt, match)
  Voz.update(dt, match)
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
      {'PASE / TIRO', 'Toca: pase · Mantén poco: colocado · mucho: fuerte'},
      {'CENTRO', 'Toca: al hueco · Mantén: centro o vaselina'},
      {'ENTRADA', 'Cerca del rival: de pie · Lejos: plancha'},
      {'Regate', 'Cambia de golpe de dirección con el balón'},
      {'Proteger', 'Quédate quieto con el balón'},
      {'DEF·EQU·ATA', 'Botón de arriba: cambia la orden del equipo'},
    }
  elseif inputMode == 'pad' then
    return {
      {'Mover', 'Stick izquierdo o cruceta'},
      {'A', 'Toca: pase · Mantén poco: colocado · mucho: fuerte'},
      {'X / B', 'Toca: al hueco · Mantén: centro/vaselina · Entrada'},
      {'A sin balón', 'Cambiar de jugador'},
      {'Regate', 'Cambia de golpe de dirección con el balón'},
      {'Proteger', 'Quédate quieto con el balón'},
      {'L1 / R1', 'Orden: replegar · atacar'},
      {'Start', 'Pausa'},
    }
  end
  if two then
    return {
      {'Jugador 1', 'WASD · Z pase/tiro · X hueco/centro/entrada'},
      {'Jugador 2', 'Flechas · K pase/tiro · L hueco/centro/entrada'},
      {'Pase / tiro', 'Toca: pase · Mantén poco: colocado · mucho: fuerte'},
      {'Sin balón', 'Pase/tiro: cambiar de jugador'},
      {'Efecto', 'Tras chutar, mueve la dirección'},
      {'Esc / P', 'Pausa'},
    }
  end
  return {
    {'Flechas / WASD', 'Mover'},
    {'Z / Espacio', 'Toca: pase · Mantén poco: colocado · mucho: fuerte'},
    {'X', 'Toca: al hueco · Mantén: centro/vaselina · Entrada'},
    {'Z sin balón', 'Cambiar de jugador'},
    {'Regate', 'Cambia de golpe de dirección con el balón'},
    {'Proteger', 'Quédate quieto con el balón'},
    {'1 · 2 · 3', 'Orden: replegar · equilibrar · atacar'},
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
-- tira de ayudas al pie: {tecla, qué hace}, centrada en cx
local function keyHints(list, cx, y, size)
  size = size or 20
  local total = 0
  for _, l in ipairs(list) do total = total + (l[1] and (tw(l[1], size) + 18 + 8) or 0) + tw(l[2], size) + 26 end
  local x = cx - (total - 26)/2
  for _, l in ipairs(list) do
    if l[1] then
      local kw = tw(l[1], size) + 18
      g.setColor(1, 1, 1, .16); g.rectangle('fill', x, y, kw, size + 10, 7)
      g.setColor(1, 1, 1, .22); g.setLineWidth(1); g.rectangle('line', x + .5, y + .5, kw - 1, size + 9, 7)
      txt(l[1], x + 9, y + 3, size, WHITE, nil, nil, false)
      x = x + kw + 8
    end
    txt(l[2], x, y + 3, size, MUTED, nil, nil, false)
    x = x + tw(l[2], size) + 26
  end
end
local function menuHints(cx, y, extra)
  local l
  if inputMode == 'touch' then l = {{nil, 'Toca para elegir'}}
  elseif inputMode == 'pad' then l = {{'Cruceta', 'elegir'}, {'A', 'aceptar'}, {'B', 'atrás'}}
  else l = {{'Flechas', 'elegir'}, {'Intro', 'aceptar'}, {'Esc', 'atrás'}} end
  if extra and inputMode ~= 'touch' then for _, e in ipairs(extra) do l[#l+1] = e end end
  keyHints(l, cx, y)
end

-- resumen de lo que se va a jugar, en la portada
local previewC = {}
local function compPreview(kind)
  local id = KINDID[kind]
  if previewC[id] == nil then previewC[id] = (Comp.exists(id) and Comp.load(id, Teams)) or false end
  return previewC[id] or nil
end
local function drawPreview(x, y, w, h)
  panel(x, y, w, h, 16, .86)
  local cy = y + h/2 + 8
  if app.kind == 1 then
    txt('Amistoso', x + 22, y + 10, 24, GOLD)
    local a, b = Teams[app.home], Teams[app.away]
    R.badge(x + 70, cy, 76, a, fonts[30]); R.badge(x + w - 70, cy, 76, b, fonts[30])
    txt(a.short, x + 122, cy - 34, 34, WHITE); txt(b.short, x + w - 122, cy - 34, 34, WHITE, 'right')
    txt('vs', x + w/2, cy - 30, 28, MUTED, 'center')
    txt('Último partido · eliges equipos al jugar', x + w/2, y + h - 34, 18, MUTED, 'center', nil, false)
    return
  end
  local c = compPreview(app.kind)
  txt(KINDS[app.kind], x + 22, y + 10, 24, GOLD)
  if not c then
    txt(app.kind == 2 and 'Liga nueva' or 'Copa nueva', x + w/2, cy - 40, 34, WHITE, 'center')
    txt(app.kind == 2 and (#Teams .. ' equipos · ' .. (#Teams - 1) .. ' jornadas · todos contra todos') or '16 equipos · eliminatoria a partido único', x + w/2, cy + 8, 20, MUTED, 'center', nil, false)
    return
  end
  local me = Teams[c.me]
  R.badge(x + 70, cy, 76, me, fonts[30])
  local rival = Comp.nextRival(c)
  local l1, l2
  if c.kind == 'liga' then
    local pos, pts = 0, 0
    for i, r in ipairs(Comp.standings(c, Teams)) do if r.team == c.me then pos, pts = i, r.pts end end
    l1 = Comp.finished(c) and 'Liga terminada' or ('Jornada ' .. c.round .. ' de ' .. Comp.total(c))
    l2 = pos .. '.º · ' .. pts .. ' puntos'
  else
    l1 = Comp.finished(c) and 'Copa terminada' or Comp.CUP_ROUNDS[c.round]
    l2 = c.out and 'Eliminado' or (c.champ == c.me and '¡Campeón!' or 'Sigues vivo')
  end
  txt(l1, x + 122, cy - 38, 28, WHITE); txt(l2, x + 122, cy, 22, MUTED, nil, nil, false)
  if rival then
    R.badge(x + w - 60, cy, 60, Teams[rival], fonts[30])
    txt('Rival', x + w - 102, cy - 30, 18, MUTED, 'right', nil, false)
    txt(Teams[rival].short, x + w - 102, cy - 8, 28, WHITE, 'right')
  end
end
local function drawLogo(x, y, k)
  local t = app.t
  txt('GOLAZO', x, y, 120*k, WHITE, 'center')
  local w = tw('GOLAZO', 120*k)
  -- balón que bota sobre la O final
  local bx, by = x + w/2 - 42*k, y + 14*k - abs(sin(t*3))*26*k
  g.setColor(OL); g.circle('fill', bx, by, 13*k + 2)
  g.setColor(1, 1, 1); g.circle('fill', bx, by, 13*k)
  g.setColor(.15, .15, .2); g.circle('fill', bx + 3*k, by - 2*k, 4*k); g.circle('fill', bx - 5*k, by + 4*k, 3*k)
  g.setColor(GOLD[1], GOLD[2], GOLD[3]); g.rectangle('fill', x - w/2, y + 124*k, w, 5*k, 2)
  txt('FÚTBOL ARCADE', x, y + 134*k, 26*k, GOLD, 'center')
end

local function arrowBtn(x, y, dir, fn, k)
  k = k or 1
  g.setColor(1, 1, 1, .12); g.circle('fill', x, y, 18*k)
  g.setColor(1, 1, 1, .9)
  local d = dir == 'left' and -1 or 1
  g.polygon('fill', x + d*7*k, y, x - d*5*k, y - 8*k, x - d*5*k, y + 8*k)
  hit(x - 24*k, y - 24*k, 48*k, 48*k, fn)
end

-- fondo de los menús: el estadio de noche (o, si falta la imagen, el partido de exhibición)
local fondoImg
local function backdrop()
  if fondoImg == nil then
    fondoImg = love.filesystem.getInfo('fondo.jpg') and g.newImage('fondo.jpg') or false
    if fondoImg then fondoImg:setFilter('linear', 'linear') end
  end
  if not fondoImg then R.drawMatch(demo, fonts) return end
  local iw, ih = fondoImg:getDimensions()
  local k = max(V.w/iw, V.h/ih)*1.04
  -- un vaivén muy lento para que no quede como una foto fija
  local ox = sin(app.t*.11)*V.w*.015
  g.setColor(1, 1, 1)
  g.draw(fondoImg, V.x + V.w/2 + ox, V.y + V.h/2, 0, k, k, iw/2, ih/2)
end

-- piezas de los menús de pie
function V.txt(s, x, y, size, ancho, ...) local k = tw(s, size); if k > ancho then size = floor(size*ancho/k) end return txt(s, x, y, size, ...) end
function V.boton(x, y, w, h, s, sel, fn, verde, col)
  if verde then local k = sel and (.85 + .15*sin(app.t*5)) or .7; g.setColor(.1*k, .75*k, .38*k); g.rectangle('fill', x, y, w, h, 20)
  else panel(x, y, w, h, 18, sel and .95 or .8, sel and {.12, .2, .34} or nil) end
  if sel then if verde then g.setColor(1, 1, 1) else g.setColor(R.P1) end; g.setLineWidth(3); g.rectangle('line', x, y, w, h, 18) end
  local t = min(h*.5, 48)
  V.txt(s, x + w/2, y + h/2 - t*.52, floor(t), w - 30, col or WHITE, 'center')
  hit(x, y, w, h, fn)
end
function V.fila(y, h, it, sel, usa, fijo)       -- it: {nombre, valor, ayuda}
  local x, w = 24, 672
  panel(x, y, w, h, 16, sel and .92 or .75, sel and {.12, .2, .34} or nil)
  if sel then g.setColor(R.P1); g.setLineWidth(3); g.rectangle('line', x, y, w, h, 16) end
  local cy = it[3] and y + h*.34 or y + h/2
  hit(x, y, w/2, h, function() usa('right') end); hit(x + w/2, y, w/2, h, function() usa('right') end)
  V.txt(it[1], x + 24, cy - 18, 33, 280, it[3] and WHITE or MUTED)
  V.txt(it[2], x + w - 186, cy - 18, 33, 224, fijo and MUTED or it[3] and GOLD or WHITE, 'center')
  if it[3] then V.txt(it[3], x + 24, y + h - 36, 25, w - 48, MUTED) end
  if not fijo then
    arrowBtn(x + w - 336, cy, 'left', function() usa('left') end, 1.4)
    arrowBtn(x + w - 38, cy, 'right', function() usa('right') end, 1.4)
  end
end

function V.title(items, label, note)
  drawLogo(360, 84, 1.3)
  local libre = max(0, H - 1180)
  local y = 306 + libre*.25
  for i, it in ipairs(items) do
    V.fila(y + (i - 1)*96, 86, it, app.sel == i, function(d) app.sel = i; menuAction(d) end, i == 2 and app.kind > 1)
  end
  y = y + 4*96 + 6
  V.boton(24, y, 672, 112, label, app.sel == 5, function() app.sel = 5; menuAction('ok') end, true)
  drawPreview(24, y + 134, 672, 168)
  V.boton(24, H - 94, 672, 80, 'Opciones', app.sel == 6, function() app.sel = 6; menuAction('ok') end)
  if VERSION then txt('Versión ' .. VERSION, 696, 14, 20, MUTED, 'right') end
  if note then
    local f = fonts[24]; local sc = 24/f:getHeight()
    local _, l = f:getWrap(note, 600/sc)
    panel(36, y + 318, 648, #l*28 + 20, 12, .94, {.1, .3, .2})
    g.setFont(f); g.setColor(1, 1, 1); g.printf(l and table.concat(l, '\n'), 60, y + 328, 600/sc, 'center', 0, sc, sc)
  end
end

local function drawTitle()
  backdrop()
  g.setColor(.03, .05, .1, fondoImg and .45 or .62); g.rectangle('fill', V.x, V.y, V.w, V.h)
  if not V.menu then drawLogo(380, 52, 1) end
  local items = {
    {'Competición', KINDS[app.kind]}, {'Modo', app.kind == 1 and MODES[app.mode] or MODES[1]},
    {'Duración', DURS[app.dur][1]}, {'Dificultad', DIFFS[app.diff]},
  }
  local label = 'JUGAR'
  if app.kind > 1 then label = (Comp.exists(KINDID[app.kind]) and 'CONTINUAR ' or 'NUEVA ') .. KINDS[app.kind]:upper() end
  -- dos consolas juntas: quién arranca el partido en red
  local note = app.notice and app.notice.text
  if not note and netReady() then
    local who = red.nombre and red.nombre() or nil
    who = (type(who) == 'string' and who ~= '') and who or 'la otra consola'
    if red.anfitrion() then note = app.mode == 4 and ('En red con ' .. who .. ': tú eliges los equipos') or ('Conectado con ' .. who .. ': elige Modo «En red»')
    else note = 'Conectado con ' .. who .. ': el partido se elige en la otra consola' end
  end
  if V.menu then return V.title(items, label, note) end
  local x, y, w = 110, 262, 540
  for i, it in ipairs(items) do
    local yy = y + (i - 1)*70
    local sel = app.sel == i
    panel(x, yy, w, 62, 14, sel and .92 or .7, sel and {.12, .2, .34} or nil)
    if sel then g.setColor(R.P1[1], R.P1[2], R.P1[3]); g.setLineWidth(3); g.rectangle('line', x, yy, w, 62, 14) end
    txt(it[1], x + 24, yy + 13, 28, MUTED)
    local fixed = i == 2 and app.kind > 1
    txt(it[2], x + w - 112, yy + 13, 30, fixed and MUTED or WHITE, 'center')
    if not fixed then
    arrowBtn(x + w - 220, yy + 31, 'left', function() app.sel = i; menuAction('left') end)
    arrowBtn(x + w - 34 + 4, yy + 31, 'right', function() app.sel = i; menuAction('right') end)
    end
    hit(x, yy, w - 250, 62, function() app.sel = i; menuAction('right') end)
  end
  local yy = y + 4*70 + 6
  local sel = app.sel == 5
  local pulse = sel and (.85 + .15*sin(app.t*5)) or .7
  g.setColor(.1*pulse, .75*pulse, .38*pulse); g.rectangle('fill', x, yy, w, 76, 18)
  if sel then g.setColor(1, 1, 1); g.setLineWidth(3); g.rectangle('line', x, yy, w, 76, 18) end
  txt(label, x + w/2, yy + 12, 44, WHITE, 'center')
  hit(x, yy, w, 76, function() app.sel = 5; menuAction('ok') end)
  menuHints(x + w/2, yy + 88)
  if VERSION then txt('Versión ' .. VERSION, 40, H - 52, 20, MUTED) end
  local osel = app.sel == 6
  panel(W - 300, H - 66, 270, 48, 12, osel and .95 or .75, osel and {.12, .2, .34} or nil)
  if osel then g.setColor(R.P1[1], R.P1[2], R.P1[3]); g.setLineWidth(3); g.rectangle('line', W - 300, H - 66, 270, 48, 12) end
  txt('Opciones' .. (inputMode == 'kb' and '  (tecla O)' or ''), W - 165, H - 58, 22, WHITE, 'center')
  hit(W - 300, H - 66, 270, 48, function() app.sel = 6; menuAction('ok') end)
  drawPreview(720, 70, 470, 168)
  if note then
    local nw = min(W - 40, tw(note, 20) + 36)
    panel(W/2 - nw/2, 8, nw, 38, 12, .9, {.1, .3, .2})
    txt(note, W/2, 14, 20, WHITE, 'center', nil, false)
  end
  drawControls(720, 256, 470, inputMode == 'touch' and 'Controles táctiles' or (inputMode == 'pad' and 'Controles con mando' or 'Controles con teclado'))
end

local function drawOptions()
  backdrop()
  g.setColor(.03, .05, .1, .7); g.rectangle('fill', V.x, V.y, V.w, V.h)
  txt('Opciones', W/2 + (V.menu and 10 or 0), V.menu and 16 or 26, V.menu and 60 or 48, WHITE, 'center')
  local rows = {
    {'Música', Snd.musicOn and 'Sí' or 'No', 'En los menús'},
    {'Fuera de juego', app.offside and 'Sí' or 'No', 'El árbitro pita si recibes por detrás de la defensa'},
    {'Ambiente', WEATHER[app.weather], 'Con lluvia el balón corre más y las entradas resbalan'},
    {'Repetición del gol', app.replay and 'Sí' or 'No', 'Se salta con cualquier botón'},
    {'Ayuda en los pases', ASSIST[app.assist], 'Cuánto corrige el juego la dirección y la recepción'},
    {'Comentaristas', Voz.on and 'Sí' or 'No', 'Dos voces que narran el partido'},
    {'Cámara', ZOOMS[app.zoom][1], 'Más cerca se ve más grande; más lejos, más campo'},
  }
  if V.menu then
    local paso = min(136, (H - 104 - 110)/7)
    for i, it in ipairs(rows) do V.fila(104 + (i - 1)*paso, paso - 12, it, app.osel == i, function(d) app.osel = i; menuAction(d) end) end
    V.boton(24, H - 94, 672, 80, 'Volver', app.osel == 8, function() app.osel = 8; menuAction('ok') end)
    return
  end
  local x, y, w = W/2 - 380, 104, 760
  for i, it in ipairs(rows) do
    local yy = y + (i - 1)*70
    local sel = app.osel == i
    panel(x, yy, w, 62, 14, sel and .92 or .7, sel and {.12, .2, .34} or nil)
    if sel then g.setColor(R.P1[1], R.P1[2], R.P1[3]); g.setLineWidth(3); g.rectangle('line', x, yy, w, 62, 14) end
    txt(it[1], x + 24, yy + 3, 26, WHITE)
    txt(it[3], x + 24, yy + 35, 17, MUTED)
    txt(it[2], x + w - 160, yy + 13, 26, GOLD, 'center')
    arrowBtn(x + w - 290, yy + 31, 'left', function() app.osel = i; menuAction('left') end)
    arrowBtn(x + w - 30, yy + 31, 'right', function() app.osel = i; menuAction('right') end)
    hit(x, yy, w - 320, 62, function() app.osel = i; menuAction('right') end)
  end
  local yy = y + 7*70 + 2
  local sel = app.osel == 8
  panel(W/2 - 150, yy, 300, 60, 14, sel and .95 or .75, sel and {.12, .2, .34} or nil)
  if sel then g.setColor(R.P1[1], R.P1[2], R.P1[3]); g.setLineWidth(3); g.rectangle('line', W/2 - 150, yy, 300, 60, 14) end
  txt('Volver', W/2, yy + 12, 28, WHITE, 'center')
  hit(W/2 - 150, yy, 300, 60, function() app.osel = 8; menuAction('ok') end)
  menuHints(W/2, yy + 72)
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

function V.cols() return V.on and 3 or 5 end

local function drawTeams()
  backdrop()
  g.setColor(.03, .05, .1, .8); g.rectangle('fill', V.x, V.y, V.w, V.h)
  local title
  if app.kind > 1 then title = 'Elige tu equipo para la ' .. KINDS[app.kind]:lower()
  elseif app.mode == 1 or app.mode == 4 then title = app.step == 1 and 'Elige tu equipo' or 'Elige el equipo rival'
  else title = app.step == 1 and 'Equipo local' or 'Equipo visitante' end
  if V.menu then V.txt(title, app.step == 2 and 430 or 400, 22, 46, app.step == 2 and 380 or 560, WHITE, 'center') else txt(title, W/2, 22, 50, WHITE, 'center') end
  local cols, cw, ch, gx, gy = V.cols(), 228, 122, 14, 12
  if V.menu then gx = 8; ch = 122; gy = min(20, (H - 104 - 160 - 7*122)/6) end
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
  if V.menu then
    V.boton(24, H - 94, 328, 80, 'Atrás', false, function() menuAction('back') end)
    V.boton(368, H - 94, 328, 80, 'Aceptar', false, function() menuAction('ok') end, true)
    local cur = Teams[app.cursor]
    V.txt(cur.name .. ' · ' .. cur.form .. ' · ' .. cur.style, W/2, H - 138, 28, 680, WHITE, 'center')
    if app.step == 2 then local hm = Teams[app.home]; R.badge(150, 46, 48, hm, fonts[30]); txt(hm.short, 182, 28, 32, WHITE) end
    return
  end
  local by = H - 66
  panel(W/2 - 340, by, 200, 52, 14, .85)
  txt('Atrás', W/2 - 240, by + 8, 28, WHITE, 'center')
  hit(W/2 - 340, by, 200, 52, function() menuAction('back') end)
  g.setColor(.1, .7, .36); g.rectangle('fill', W/2 + 140, by, 200, 52, 14)
  txt('Aceptar', W/2 + 240, by + 8, 28, WHITE, 'center')
  hit(W/2 + 140, by, 200, 52, function() menuAction('ok') end)
  if inputMode == 'touch' then txt('Toca un equipo y luego Aceptar', W/2, by + 12, 20, MUTED, 'center')
  else local cur = Teams[app.cursor]; txt(cur.name, W/2, by - 2, 24, WHITE, 'center'); txt(cur.form .. ' · ' .. cur.style, W/2, by + 28, 18, MUTED, 'center', nil, false) end
  if app.step == 2 then
    local hm = Teams[app.home]
    R.badge(64, 52, 44, hm, fonts[30]); txt(hm.short, 94, 34, 26, WHITE); txt((app.mode == 1 or app.mode == 4) and 'Tu equipo' or 'Local', 94, 62, 16, MUTED, nil, nil, false)
  end
end

---------------------------------------------------------------- marcador y radar


---------------------------------------------------------------- pantalla de táctica
local function miniPitch(x, y, w, h, mine, rival)
  g.setColor(.12, .42, .2); g.rectangle('fill', x, y, w, h, 10)
  g.setColor(1, 1, 1, .5); g.setLineWidth(2)
  g.rectangle('line', x + 6, y + 6, w - 12, h - 12)
  g.line(x + 6, y + h/2, x + w - 6, y + h/2); g.circle('line', x + w/2, y + h/2, w*.13)
  g.rectangle('line', x + w*.25, y + 6, w*.5, h*.12); g.rectangle('line', x + w*.25, y + h - 6 - h*.12, w*.5, h*.12)
  local function dots(team, form, up, col2)
    local kit = team.home
    for j, f in ipairs(M.FORMS[form]) do
      local px = x + w/2 + f[2]*(w/2 - 22)*(up and -1 or 1)
      local d = f[1]*.84 + .05
      local py = up and (y + 14 + d*(h/2 - 10)) or (y + h - 14 - d*(h/2 - 10))
      local c = j == 1 and team.gkit.shirt or kit.shirt
      g.setColor(0, 0, 0, .55); g.circle('fill', px, py, 11)
      g.setColor(c[1], c[2], c[3]); g.circle('fill', px, py, 9)
      if j > 1 and kit.second then g.setColor(kit.second[1], kit.second[2], kit.second[3]); g.circle('fill', px, py, 4) end
    end
  end
  dots(rival, rival.form, true)
  dots(mine, M.FORM_NAMES[app.form], false)
end

local function drawTactics()
  backdrop()
  g.setColor(.03, .05, .1, .84); g.rectangle('fill', V.x, V.y, V.w, V.h)
  local mine, rival = Teams[app.tact.mine], Teams[app.tact.rival]
  local rows = {{'Formación', M.FORM_NAMES[app.form]}, {'Táctica', STYLE_LABEL[app.style]}}
  if V.menu then
    txt('Tu táctica', 370, 16, 56, WHITE, 'center')
    for i, it in ipairs(rows) do V.fila(104 + (i - 1)*98, 88, it, app.tsel == i, function(d) app.tsel = i; menuAction(d) end) end
    V.txt(STYLE_HELP[app.style], W/2, 304, 27, 670, MUTED, 'center')
    local ph = min(660, H - 390 - 280); local pw = ph*.7
    local suya = STYLE_LABEL[({defensivo=1, equilibrado=2, ofensivo=3})[rival.style]]:lower()
    V.txt(rival.name .. ' · ' .. rival.form .. ' · ' .. suya, W/2, 350, 26, 670, MUTED, 'center')
    miniPitch(W/2 - pw/2, 388, pw, ph, mine, rival)
    V.txt(mine.name .. ' · ' .. M.FORM_NAMES[app.form], W/2, 394 + ph, 28, 670, WHITE, 'center')
    V.boton(24, H - 222, 672, 112, '¡A JUGAR!', app.tsel == 3, function() app.tsel = 3; menuAction('ok') end, true)
    V.boton(24, H - 94, 672, 80, 'Atrás', false, function() menuAction('back') end)
    return
  end
  txt('Tu táctica', W/2, 14, 46, WHITE, 'center')
  local x, y, w = 90, 130, 560
  R.badge(x + 40, y + 6, 64, mine, fonts[30]); txt(mine.name, x + 86, y - 18, 34, WHITE)
  for i, it in ipairs(rows) do
    local yy = y + 70 + (i - 1)*78
    local sel = app.tsel == i
    panel(x, yy, w, 64, 14, sel and .92 or .7, sel and {.12, .2, .34} or nil)
    if sel then g.setColor(R.P1[1], R.P1[2], R.P1[3]); g.setLineWidth(3); g.rectangle('line', x, yy, w, 64, 14) end
    txt(it[1], x + 24, yy + 14, 28, MUTED)
    txt(it[2], x + w - 132, yy + 13, 30, WHITE, 'center')
    arrowBtn(x + w - 250, yy + 32, 'left', function() app.tsel = i; menuAction('left') end)
    arrowBtn(x + w - 30, yy + 32, 'right', function() app.tsel = i; menuAction('right') end)
  end
  txt(STYLE_HELP[app.style], x + w/2, y + 232, 22, MUTED, 'center')
  local yy = y + 290
  local sel = app.tsel == 3
  local k = sel and (.85 + .15*sin(app.t*5)) or .7
  g.setColor(.1*k, .75*k, .38*k); g.rectangle('fill', x, yy, w, 76, 18)
  if sel then g.setColor(1, 1, 1); g.setLineWidth(3); g.rectangle('line', x, yy, w, 76, 18) end
  txt('¡A JUGAR!', x + w/2, yy + 12, 44, WHITE, 'center')
  hit(x, yy, w, 76, function() app.tsel = 3; menuAction('ok') end)
  panel(x, yy + 100, 200, 52, 14, .85)
  txt('Atrás', x + 100, yy + 108, 28, WHITE, 'center')
  hit(x, yy + 100, 200, 52, function() menuAction('back') end)
  txt('Puedes cambiarla en la pausa', x + 390, yy + 112, 20, MUTED, 'center')
  -- campo con las dos formaciones
  local px, py, pw, ph = 760, 110, 380, 540
  miniPitch(px, py, pw, ph, mine, rival)
  txt(rival.name .. ' · ' .. rival.form .. ' · ' .. STYLE_LABEL[({defensivo=1, equilibrado=2, ofensivo=3})[rival.style]]:lower(), px + pw/2, py - 30, 22, MUTED, 'center')
  txt(mine.name .. ' · ' .. M.FORM_NAMES[app.form], px + pw/2, py + ph + 6, 22, MUTED, 'center')
end

---------------------------------------------------------------- pantalla de liga y copa
local function compButtons()
  local c = app.comp
  local rival = Comp.nextRival(c)
  local labels = {rival and 'Jugar partido' or (Comp.finished(c) and 'Terminada' or 'Eliminado'),
    app.confirm and '¿Seguro? Pulsa otra vez' or ('Nueva ' .. c.kind), 'Atrás'}
  if V.menu then
    for i = 1, 3 do
      V.boton(({24, 258, 526})[i], H - 94, ({224, 258, 170})[i], 80, i == 2 and app.confirm and '¿Seguro?' or labels[i], app.csel == i, function()
        if app.csel ~= i then app.confirm = false end app.csel = i; menuAction('ok') end, i == 1 and rival, i == 1 and not rival and MUTED or nil)
    end
    return
  end
  local ws, gap = {340, 340, 200}, 20
  local x = (W - (ws[1] + ws[2] + ws[3] + gap*2))/2
  local y = H - 62
  for i = 1, 3 do
    local sel = app.csel == i
    if i == 1 and rival then
      local k = sel and (.85 + .15*sin(app.t*5)) or .7
      g.setColor(.1*k, .75*k, .38*k); g.rectangle('fill', x, y, ws[i], 50, 14)
    else panel(x, y, ws[i], 50, 14, sel and .95 or .75, sel and {.12, .22, .38} or nil) end
    if sel then g.setColor(1, 1, 1); g.setLineWidth(3); g.rectangle('line', x, y, ws[i], 50, 14) end
    txt(labels[i], x + ws[i]/2, y + 8, 26, (i == 1 and not rival) and MUTED or WHITE, 'center')
    local idx = i
    hit(x, y, ws[i], 50, function() if app.csel ~= idx then app.confirm = false end app.csel = idx; menuAction('ok') end)
    x = x + ws[i] + gap
  end
end

local function compNext(x, y, w, h)
  local c = app.comp
  panel(x, y, w, h, 18, .88)
  local rival = Comp.nextRival(c)
  local me = Teams[c.me]
  if rival then
    local tr = Teams[rival]
    txt('Próximo partido', x + w/2, y + 14, 28, GOLD, 'center')
    R.badge(x + w*.25, y + 122, 104, me, fonts[30])
    R.badge(x + w*.75, y + 122, 104, tr, fonts[30])
    txt('vs', x + w/2, y + 100, 34, MUTED, 'center')
    txt(me.name, x + w*.25, y + (V.menu and 182 or 186), V.menu and 30 or 22, WHITE, 'center')
    txt(tr.name, x + w*.75, y + (V.menu and 182 or 186), V.menu and 30 or 22, WHITE, 'center')
  else
    local champ
    if c.kind == 'copa' then champ = c.champ else champ = Comp.standings(c, Teams)[1].team end
    txt(champ == c.me and '¡Eres campeón!' or 'Campeón', x + w/2, y + 14, 32, GOLD, 'center')
    R.badge(x + w/2, y + 124, 120, Teams[champ], fonts[30])
    txt(Teams[champ].name, x + w/2, y + 192, 26, WHITE, 'center')
  end
  return y + 230
end

local function drawLiga()
  local c = app.comp
  local n = Comp.total(c)
  txt(Comp.finished(c) and 'Liga · clasificación final' or ('Liga · jornada ' .. c.round .. ' de ' .. n), V.menu and 400 or W/2, V.menu and 22 or 8, V.menu and 36 or 40, WHITE, 'center')
  local x, y, w = 30, 64, 720
  local th, rh, fs, cs = 586, 27.4, 20, 18     -- alto de la tabla, de cada fila, y letra de filas y cabecera
  if V.menu then
    x, y, th = 0, 84, H - 104 - 84 - 238 - 206
    rh, cs = (th - 42)/20, 22
    fs = min(28, rh*.78)
  end
  panel(x, y, w, th, 18, .88)
  local cols = {{'PJ', 400}, {'G', 446}, {'E', 488}, {'P', 530}, {'GF', 580}, {'GC', 630}, {'Pts', 686}}
  for _, cc in ipairs(cols) do txt(cc[1], x + cc[2], y + 8, cs, MUTED, 'center', nil, false) end
  local rows = Comp.standings(c, Teams)
  for i, r in ipairs(rows) do
    local yy = y + 34 + (i - 1)*rh
    local t = Teams[r.team]
    if r.team == c.me then g.setColor(.16, .34, .56, .9); g.rectangle('fill', x + 8, yy - 1, w - 16, rh - 1.4, 8)
    elseif i % 2 == 0 then g.setColor(1, 1, 1, .035); g.rectangle('fill', x + 8, yy - 1, w - 16, rh - 1.4, 8) end
    txt(tostring(i), x + 34, yy, fs, i <= 4 and GOLD or MUTED, 'center', nil, false)
    R.badge(x + 72, yy + rh*.44, fs*1.1, t)
    txt(t.name, x + 96, yy, fs, WHITE, nil, nil, false)
    local vals = {r.pj, r.g, r.e, r.p, r.gf, r.gc, r.pts}
    for k, cc in ipairs(cols) do txt(tostring(vals[k]), x + cc[2], yy, fs, k == 7 and WHITE or MUTED, 'center', nil, false) end
  end
  local rx, rw = 770, 480
  local ny
  if V.menu then
    local ry = compNext(24, y + th + 8, 672, 230) + 8
    local last = c.res[c.round - 1]
    panel(24, ry, 672, 198, 18, .88)
    txt(last and ('Resultados de la jornada ' .. (c.round - 1)) or 'Aún no se ha jugado ninguna jornada', W/2, ry + (last and 6 or 80), 27, GOLD, 'center')
    for i, r in ipairs(last or {}) do      -- dos columnas de cinco, con las siglas
      local cx, yy = i <= 5 and 200 or 520, ry + 40 + ((i - 1) % 5)*30
      local col = (r[1] == c.me or r[2] == c.me) and WHITE or MUTED
      txt(Teams[r[1]].short, cx - 48, yy, 26, col, 'right', nil, false)
      txt(r[3] .. ' - ' .. r[4], cx, yy, 26, WHITE, 'center', nil, false)
      txt(Teams[r[2]].short, cx + 48, yy, 26, col, nil, nil, false)
    end
    return
  end
  ny = compNext(rx, 64, rw, 230)
  panel(rx, ny + 62, rw, 292, 18, .88)
  local last = c.res[c.round - 1]
  txt(last and ('Resultados de la jornada ' .. (c.round - 1)) or 'Aún no se ha jugado ninguna jornada', rx + rw/2, ny + 72, 22, GOLD, 'center')
  if last then
    for i, r in ipairs(last) do
      local yy = ny + 108 + (i - 1)*23.5
      local mine = r[1] == c.me or r[2] == c.me
      txt(Teams[r[1]].name, rx + rw/2 - 44, yy, 18, mine and WHITE or MUTED, 'right', nil, false)
      txt(r[3] .. ' - ' .. r[4], rx + rw/2, yy, 18, WHITE, 'center', nil, false)
      txt(Teams[r[2]].name, rx + rw/2 + 44, yy, 18, mine and WHITE or MUTED, nil, nil, false)
    end
  end
end

local function drawCopa()
  local c = app.comp
  local title = Comp.finished(c) and 'Copa · terminada' or ('Copa · ' .. Comp.CUP_ROUNDS[c.round])
  txt(title, V.menu and 400 or W/2, V.menu and 22 or 8, V.menu and 38 or 40, WHITE, 'center')
  local x0, cw = 30, 180
  local y0, hh, bh, fs, cs = 64, 548, 58, 20, 18     -- alto del cuadro, de cada cruce, y letra
  if V.menu then
    x0, cw, y0 = 4, 170, 92
    hh = H - 104 - 130 - 238 - 150
    bh = min(84, hh/8 - 8); fs, cs = min(28, bh*.42), 22
  end
  for r = 1, 4 do
    local nm = 2^(4 - r)
    local x = x0 + (r - 1)*(cw + 10)
    txt(Comp.CUP_ROUNDS[r], x + cw/2, y0, cs, r == c.round and GOLD or MUTED, 'center', nil, false)
    local span = hh/nm
    for i = 1, nm do
      local p = c.rounds[r] and c.rounds[r][i]
      local yy = y0 + 30 + (i - 1)*span + span/2 - bh/2
      local mine = p and (p[1] == c.me or p[2] == c.me)
      panel(x, yy, cw, bh, 10, .88, mine and {.12, .24, .42} or nil)
      for k = 1, 2 do
        local ty = yy + bh*.07 + (k - 1)*bh*.45
        if p then
          local t = Teams[p[k]]
          local lost = p[3] and ((p[3] > p[4] or (p[5] and p[5] > p[6])) and 2 or 1) == k
          R.badge(x + 20, ty + fs*.6, fs*1.1, t)
          txt(t.short, x + 40, ty, fs, lost and MUTED or WHITE, nil, nil, false)
          if p[3] then
            local sc = tostring(p[2 + k]) .. (p[5] and (' (' .. p[4 + k] .. ')') or '')
            txt(sc, x + cw - 12, ty, fs, lost and MUTED or WHITE, 'right', nil, false)
          end
        else txt('-', x + 40, ty, fs, MUTED, nil, nil, false) end
      end
    end
  end
  local rx, rw = 800, 450
  local ny
  if V.menu then rx, rw = 24, 672; ny = compNext(rx, H - 104 - 380, rw, 230) - 54; panel(rx, ny + 62, rw, 142, 18, .88)
  else ny = compNext(rx, 64, rw, 230); panel(rx, ny + 62, rw, 292, 18, .88) end
  txt('Cómo va la copa', rx + rw/2, ny + (V.menu and 66 or 72), V.menu and 28 or 22, GOLD, 'center')
  local lines = {'16 equipos, eliminatoria a partido único.', 'Si hay empate se decide por penaltis', '(el resultado sale entre paréntesis).'}
  if c.out then lines = {'Has caído eliminado.', 'Puedes empezar una copa nueva.'}
  elseif c.champ == c.me then lines = {'¡Has ganado la Copa!', 'Puedes empezar otra cuando quieras.'} end
  for i, l in ipairs(lines) do txt(l, rx + rw/2, ny + (V.menu and 68 or 100) + i*(V.menu and 32 or 28), V.menu and 27 or 20, MUTED, 'center', nil, false) end
end

local function drawComp()
  backdrop()
  g.setColor(.03, .05, .1, .84); g.rectangle('fill', V.x, V.y, V.w, V.h)
  if app.comp.kind == 'liga' then drawLiga() else drawCopa() end
  compButtons()
end

local function chip(x, y, kit)
  g.setColor(OL); g.rectangle('fill', x - 1.5, y - 1.5, 27, 27, 7)
  g.setColor(kit.shirt); g.rectangle('fill', x, y, 24, 24, 6)
  g.setColor(kit.second); g.rectangle('fill', x + 12, y, 12, 24, 6)
end

local function drawScoreboard(m)
  local t1, t2 = m.teams[1], m.teams[2]
  local w, h = 400, 54
  local x, y = W/2 - w/2, 12 + (V.top or 0)
  panel(x, y, w, h, 16, .82)
  R.badge(x + 28, y + 28, 36, t1.def)
  txt(t1.def.short, x + 50, y + 8, 30, WHITE)
  R.badge(x + w - 28, y + 28, 36, t2.def)
  txt(t2.def.short, x + w - 50, y + 8, 30, WHITE, 'right')
  g.setColor(1, 1, 1, .1); g.rectangle('fill', W/2 - 60, y + 6, 120, h - 12, 10)
  txt(m.score[1] .. '  -  ' .. m.score[2], W/2, y + 4, 36, WHITE, 'center')
  local mn = M.minute(m)
  if m.phase == 'end' then mn = 'Final' elseif m.phase == 'half' then mn = 'Descanso' elseif m.shoot then mn = 'Penaltis' else mn = min(mn, m.half*45) .. "'" end
  -- expulsados: tarjetas rojas junto al nombre
  for i = 1, 2 do
    for k = 1, m.reds and m.reds[i] or 0 do
      g.setColor(.9, .12, .12); g.rectangle('fill', i == 1 and (x + 118 + k*11) or (x + w - 128 - k*11), y + 14, 8, 12, 2)
    end
  end
  -- tanda: una marca por lanzamiento
  if m.shoot then
    local sh = m.shoot
    panel(W/2 - 150, y + h + 38, 300, 64, 12, .85)
    for i = 1, 2 do
      local yy = y + h + 46 + (i - 1)*26
      txt(m.teams[i].def.short, W/2 - 138, yy - 4, 20, WHITE)
      for k = 1, max(5, #sh.log[i]) do
        local kx = W/2 - 70 + ((k - 1) % 10)*19
        local v = sh.log[i][k]
        if v == nil then g.setColor(1, 1, 1, .25) elseif v then g.setColor(.3, .9, .45) else g.setColor(.95, .25, .2) end
        g.circle('fill', kx, yy + 9, 7)
      end
      txt(tostring(sh.goals[i]), W/2 + 130, yy - 4, 20, GOLD, 'right')
    end
  end
  local mw = tw(mn, 20) + 26
  panel(W/2 - mw/2, y + h + 4, mw, 30, 10, .82)
  txt(mn, W/2, y + h + 6, 20, GOLD, 'center', nil, false)
end

local function drawRadar(m)
  local w, h = 92, 140
  local x, y = W - w - 14 - (V.right or 0), H/2 - h/2 - 40
  panel(x, y, w, h, 10, .5, {.05, .2, .1})
  g.setColor(1, 1, 1, .3); g.setLineWidth(1)
  g.rectangle('line', x + 6, y + 6, w - 12, h - 12)
  g.line(x + 6, y + h/2, x + w - 6, y + h/2)
  local function rp(px, py) return x + 6 + (py + M.HW)/(2*M.HW)*(w - 12), y + 6 + (M.HL - px)/(2*M.HL)*(h - 12) end
  for _, p in ipairs(m.all) do if not p.off then
    local kx, ky = rp(p.x, p.y)
    local c = p.team.kit.shirt
    g.setColor(OL); g.circle('fill', kx, ky, 3.6)
    g.setColor(c); g.circle('fill', kx, ky, 2.6)
  end end
  local bx, by = rp(m.ball.x, m.ball.y)
  g.setColor(1, 1, 1); g.circle('fill', bx, by, 3)
end

local function drawBanner(text, sub, a, big, at)
  local size = big and (at and 64 or 96) or 44
  local w = max(tw(text, size) + 80, sub and tw(sub, 26) + 50 or 0)
  local y = at or (big and 250 or 110)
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
  local hasBall = match and match.teams[myId()].ctrl and match.ball.owner == match.teams[myId()].ctrl
  for _, b in ipairs(L.btns) do
   if b.a ~= 'order' or app.mode == 1 then
    local down = false
    for _, t in pairs(touches) do if t.kind == b.a then down = true end end
    local col = b.a == 'a' and {.15, .75, .4} or (b.a == 'b' and {.95, .55, .15} or {1, 1, 1})
    g.setColor(col[1], col[2], col[3], down and .6 or .35); g.circle('fill', b.x, b.y, b.r)
    g.setColor(1, 1, 1, .6); g.setLineWidth(2); g.circle('line', b.x, b.y, b.r)
    local label, sub
    if b.a == 'a' then label, sub = hasBall and 'TIRO' or 'CAMBIAR', hasBall and 'toca: pase' or nil
    elseif b.a == 'b' then label = hasBall and 'CENTRO' or 'ENTRADA'
    elseif b.a == 'order' then label, sub = ({'DEF', 'EQU', 'ATA'})[app.style] or 'EQU', nil
    else label = 'II' end
    local f = pxFont((b.a == 'pause' and 3.6 or (b.a == 'order' and 2.8 or 3.4))*u)
    g.setFont(f); g.setColor(1, 1, 1, .95)
    g.print(label, b.x - f:getWidth(label)/2, b.y - f:getHeight()/2 - (sub and u*1.2 or 0))
    if sub then
      local f2 = pxFont(2.3*u)
      g.setFont(f2); g.setColor(1, 1, 1, .8)
      g.print(sub, b.x - f2:getWidth(sub)/2, b.y + u*1.4)
    end
   end
  end
end

local ROLE_ABBR = {gk='POR', cb='DFC', fb='LAT', cm='MC', wing='EXT', st='DC'}
local function roleOf(p) return p.pivot and 'MCD' or (p.am and 'MP' or (ROLE_ABBR[p.role] or '')) end

-- presentación del partido: competición, ambiente y las dos alineaciones sobre el campo
local drawSubs
-- atributos en pequeño: tiro, pase, regate, entrada (más claro cuanto mejor) y pie bueno
local ATTR_L = {'T', 'P', 'R', 'E'}
local function attrChips(p, x, y, a, dir)
  if not p.at then return end
  local v = {p.at.sh, p.at.pa, p.at.dr, p.at.ta}
  local w = 27
  if dir < 0 then x = x - 5*w end
  for i = 1, 4 do
    local k = v[i]
    local col = k >= 5 and GOLD or (k >= 4 and WHITE or MUTED)
    g.setColor(1, 1, 1, (k >= 4 and .12 or .05)*a); g.rectangle('fill', x + (i - 1)*w, y + 6, w - 3, 21, 5)
    txt(ATTR_L[i] .. k, x + (i - 1)*w + (w - 3)/2, y + 9, 14, col, 'center', (k >= 3 and 1 or .6)*a, false)
  end
  txt(p.foot == 'L' and 'ZU' or 'DI', x + 4*w + (w - 3)/2, y + 9, 14, p.foot == 'L' and GOLD or MUTED, 'center', .8*a, false)
end

-- cambios: a la izquierda los que juegan con su cansancio, a la derecha el banquillo
function drawSubs(m)
  local tm, sb = m.teams[1], app.sub
  if V.menu then return V.cambios(m) end
  local x, y, w = 600, 96, 640
  panel(x, y, w, 560, 16, .93)
  txt(sb.step == 1 and '¿Quién sale?' or '¿Quién entra por ' .. tm.players[sb.sel].name .. '?', x + 22, y + 10, 26, GOLD)
  txt('Quedan ' .. tm.subsLeft .. ' cambios', x + w - 22, y + 16, 18, MUTED, 'right', nil, false)
  for j = 2, 11 do
    local p = tm.players[j]
    local yy = y + 54 + (j - 2)*33
    local sel = sb.sel == j
    if sel then g.setColor(.14, .28, .48, .95); g.rectangle('fill', x + 12, yy - 2, 330, 30, 7) end
    local col = p.off and MUTED or WHITE
    txt(tostring(p.num), x + 44, yy, 20, GOLD, 'right', p.off and .4 or 1, false)
    txt(p.name .. (p.subIn and '  (entró)' or ''), x + 54, yy, 20, col, 'left', p.off and .4 or 1, false)
    txt(p.off and 'expulsado' or roleOf(p), x + 250, yy + 3, 14, MUTED, 'right', nil, false)
    -- fuerzas que le quedan
    local e = p.off and 0 or max(0, 1 - p.tired*1.25)*(.55 + .45*p.sta)
    g.setColor(1, 1, 1, .12); g.rectangle('fill', x + 262, yy + 9, 72, 9, 4)
    g.setColor(e > .55 and .25 or .95, e > .3 and .8 or .3, .3); g.rectangle('fill', x + 262, yy + 9, 72*e, 9, 4)
    local jj = j
    hit(x + 12, yy - 2, 330, 30, function() if sb.step == 1 or true then sb.step, sb.sel = 1, jj; menuAction('ok') end end)
  end
  txt('Banquillo', x + 372, y + 54, 18, MUTED, 'left', nil, false)
  for k, s in ipairs(tm.bench) do
    local yy = y + 84 + (k - 1)*58
    local sel = sb.step == 2 and sb.bsel == k
    panel(x + 362, yy, 262, 50, 10, s.used and .3 or .8, sel and {.14, .28, .48} or nil)
    if sel then g.setColor(R.P1); g.setLineWidth(2.5); g.rectangle('line', x + 362, yy, 262, 50, 10) end
    txt(tostring(s.num), x + 396, yy + 4, 20, GOLD, 'right', s.used and .35 or 1, false)
    txt(s.name, x + 406, yy + 4, 20, WHITE, 'left', s.used and .35 or 1, false)
    txt(s.used and 'ya ha entrado' or (({d='Defensa', m='Medio', a='Atacante'})[s.role] .. ' · T' .. s.attrs:sub(1, 1) .. ' P' .. s.attrs:sub(2, 2) .. ' R' .. s.attrs:sub(3, 3) .. ' E' .. s.attrs:sub(4, 4)), x + 406, yy + 29, 14, MUTED, 'left', s.used and .5 or 1, false)
    local kk = k
    hit(x + 362, yy, 262, 50, function() if sb.step == 2 then sb.bsel = kk; menuAction('ok') end end)
  end
  local hint = sb.step == 1 and 'Elige al que sale. La barra son las fuerzas que le quedan.' or 'Elige al que entra. Ocupa el mismo puesto.'
  txt(hint, x + w/2, y + 420, 18, MUTED, 'center', nil, false)
  if #tm.subLog > 0 then
    local l = tm.subLog[#tm.subLog]
    txt("Último cambio (" .. l.min .. "'): entra " .. l.inn .. ' por ' .. l.out, x + w/2, y + 452, 18, WHITE, 'center', nil, false)
  end
  panel(x + w/2 - 100, y + 494, 200, 46, 12, .85)
  txt('Volver', x + w/2, y + 502, 24, WHITE, 'center')
  hit(x + w/2 - 100, y + 494, 200, 46, function() app.sub = nil end)
end

-- los cambios con el móvil de pie: filas de dos renglones, del tamaño de un dedo
function V.cambios(m)
  local tm, sb = m.teams[1], app.sub
  local x, w, h = 16, 688, 1010
  local y = max(70, (H - h)/2)
  panel(x, y, w, h, 20, 1)
  V.txt(sb.step == 1 and '¿Quién sale?' or '¿Quién entra por ' .. tm.players[sb.sel].name .. '?', x + 24, y + 16, 38, w - 48, GOLD)
  txt('Quedan ' .. tm.subsLeft .. ' cambios', x + 24, y + 62, 26, MUTED, 'left', nil, false)
  for j = 2, 11 do
    local p = tm.players[j]
    local yy, al = y + 104 + (j - 2)*70, p.off and .4 or 1
    if sb.sel == j then g.setColor(.14, .28, .48, .95); g.rectangle('fill', x + 12, yy, 350, 66, 10) end
    txt(tostring(p.num), x + 56, yy + 4, 30, GOLD, 'right', al, false)
    V.txt(p.name, x + 68, yy + 4, 30, 286, WHITE, 'left', al, false)
    txt(p.off and 'expulsado' or roleOf(p) .. (p.subIn and ' · entró' or ''), x + 68, yy + 38, 21, MUTED, 'left', nil, false)
    local e = p.off and 0 or max(0, 1 - p.tired*1.25)*(.55 + .45*p.sta)
    g.setColor(1, 1, 1, .12); g.rectangle('fill', x + 214, yy + 44, 134, 11, 5)
    g.setColor(e > .55 and .25 or .95, e > .3 and .8 or .3, .3); g.rectangle('fill', x + 214, yy + 44, 134*e, 11, 5)
    hit(x + 12, yy, 350, 68, function() sb.step, sb.sel = 1, j; menuAction('ok') end)
  end
  txt('Banquillo', x + 380, y + 104, 26, MUTED, 'left', nil, false)
  for k, s in ipairs(tm.bench) do
    local yy, al = y + 144 + (k - 1)*100, s.used and .35 or 1
    local sel = sb.step == 2 and sb.bsel == k
    panel(x + 374, yy, 302, 88, 12, s.used and .3 or .8, sel and {.14, .28, .48} or nil)
    if sel then g.setColor(R.P1); g.setLineWidth(3); g.rectangle('line', x + 374, yy, 302, 88, 12) end
    txt(tostring(s.num), x + 420, yy + 8, 30, GOLD, 'right', al, false)
    V.txt(s.name, x + 432, yy + 8, 30, 236, WHITE, 'left', al, false)
    V.txt(s.used and 'ya ha entrado' or (({d='Defensa', m='Medio', a='Atacante'})[s.role] .. ' · T' .. s.attrs:sub(1, 1) .. ' P' .. s.attrs:sub(2, 2) .. ' R' .. s.attrs:sub(3, 3) .. ' E' .. s.attrs:sub(4, 4)),
      x + 392, yy + 50, 23, 276, MUTED, 'left', s.used and .5 or 1, false)
    hit(x + 374, yy, 302, 88, function() if sb.step == 2 then sb.bsel = k; menuAction('ok') end end)
  end
  V.txt(sb.step == 1 and 'Elige al que sale. La barra son sus fuerzas.' or 'Elige al que entra. Ocupa el mismo puesto.', W/2, y + 818, 26, w - 40, MUTED, 'center', nil, false)
  local l = tm.subLog[#tm.subLog]
  if l then V.txt("Último cambio (" .. l.min .. "'): entra " .. l.inn .. ' por ' .. l.out, W/2, y + 856, 26, w - 40, WHITE, 'center', nil, false) end
  V.boton(W/2 - 160, y + 910, 320, 80, 'Volver', false, function() app.sub = nil end)
end

-- campo con las dos formaciones (el local abajo, ataca hacia arriba)
function V.campo(m, px, py, pw, ph, a, t)
  g.setColor(.12, .42, .2, a); g.rectangle('fill', px, py, pw, ph, 10)
  g.setColor(1, 1, 1, .45*a); g.setLineWidth(2)
  g.rectangle('line', px + 6, py + 6, pw - 12, ph - 12)
  g.line(px + 6, py + ph/2, px + pw - 6, py + ph/2); g.circle('line', px + pw/2, py + ph/2, pw*.14)
  g.rectangle('line', px + pw*.22, py + 6, pw*.56, ph*.11); g.rectangle('line', px + pw*.22, py + ph - 6 - ph*.11, pw*.56, ph*.11)
  for i, tm in ipairs(m.teams) do
    local up = i == 2
    for j, p in ipairs(tm.players) do
      local f = p.f
      local ra = max(0, min(1, (t - .25 - j*.05)*5))*a
      local dx = px + pw/2 + f[2]*(pw/2 - 24)*(up and -1 or 1)
      local dd = f[1]*.84 + .05
      local dy = up and (py + 16 + dd*(ph/2 - 12)) or (py + ph - 16 - dd*(ph/2 - 12))
      local c = p.gk and tm.gkit.shirt or tm.kit.shirt
      g.setColor(0, 0, 0, .55*ra); g.circle('fill', dx, dy, 13)
      g.setColor(c[1], c[2], c[3], ra); g.circle('fill', dx, dy, 11)
      local lum = c[1]*.3 + c[2]*.6 + c[3]*.1
      txt(tostring(p.num or j), dx, dy - 9, 14, lum > .6 and {.05, .05, .08} or WHITE, 'center', ra, false)
    end
  end
end

function V.pie(cy)
  local sk = inputMode == 'touch' and 'Toca para empezar' or (inputMode == 'pad' and 'Pulsa A para empezar' or 'Pulsa una tecla para empezar')
  txt(sk, W/2, cy, 36, WHITE, 'center', .6 + .4*sin(app.t*4))
end
function V.intro(m, title, a, t)
  txt(title, 370, 20, 46, GOLD, 'center', a)
  local cd = m.cond or {}
  txt((cd.night and 'Partido de noche' or 'Partido de día') .. (cd.rain and ' · Lluvia' or '') .. ' · ' .. DURS[app.dur][1], 370, 78, 26, MUTED, 'center', a)
  for i, tm in ipairs(m.teams) do
    local x0, cw = i == 1 and 16 or 368, 336
    R.badge(x0 + 42, 168, 76, tm.def, fonts[30])
    V.txt(tm.def.name, x0 + 90, 134, 32, cw - 94, WHITE, nil, a)
    V.txt(tm.formName .. ' · ' .. (({defensivo='defensiva', equilibrado='equilibrada', ofensivo='ofensiva'})[tm.styleName] or ''), x0 + 90, 172, 23, cw - 94, MUTED, nil, a)
    for j, p in ipairs(tm.players) do
      local ra = max(0, min(1, (t - .25 - j*.05)*5))*a
      local yy = 222 + (j - 1)*42
      panel(x0, yy, cw, 38, 8, .55*ra)
      txt(tostring(p.num or j), x0 + 44, yy + 5, 26, GOLD, 'right', ra, false)
      V.txt(p.name or '', x0 + 56, yy + 5, 26, cw - 122, WHITE, 'left', ra, false)
      txt(roleOf(p), x0 + cw - 12, yy + 8, 20, MUTED, 'right', ra, false)
    end
  end
  local ph = min(560, H - 700 - 84)
  V.campo(m, W/2 - ph*.27, 700, ph*.54, ph, a, t)
  if t > 1 then V.pie(H - 66) end
end

local function drawIntro(m)
  local t = intro.t
  local a = min(1, t*3)
  g.setColor(.02, .04, .08, .95*a); g.rectangle('fill', V.x, V.y, V.w, V.h)
  local title = 'Amistoso'
  if m.isComp and app.comp then
    if app.comp.kind == 'liga' then title = 'Liga · Jornada ' .. app.comp.round
    else title = 'Copa · ' .. (Comp.CUP_ROUNDS[app.comp.round] or '') end
  end
  if V.menu then return V.intro(m, title, a, t) end
  txt(title, W/2, 18, 34, GOLD, 'center', a)
  local cd = m.cond or {}
  txt((cd.night and 'Partido de noche' or 'Partido de día') .. (cd.rain and ' · Lluvia' or '') .. ' · ' .. DURS[app.dur][1], W/2, 62, 20, MUTED, 'center', a)
  V.campo(m, W/2 - 130, 110, 260, 500, a, t)
  -- las dos listas
  txt('T tiro · P pase · R regate · E entrada · ZU zurdo · DI diestro', W/2, H - 96, 16, MUTED, 'center', a, false)
  for i, tm in ipairs(m.teams) do
    local left = i == 1
    local x0 = left and 50 or W/2 + 160
    local cw = W/2 - 210
    R.badge(left and x0 + 46 or x0 + cw - 46, 150, 84, tm.def, fonts[30])
    txt(tm.def.name, left and x0 + 104 or x0 + cw - 104, 112, 34, WHITE, left and 'left' or 'right', a)
    local st = ({defensivo='defensiva', equilibrado='equilibrada', ofensivo='ofensiva'})[tm.styleName] or ''
    txt(tm.formName .. ' · ' .. st, left and x0 + 104 or x0 + cw - 104, 156, 20, MUTED, left and 'left' or 'right', a)
    for j, p in ipairs(tm.players) do
      local ra = max(0, min(1, (t - .25 - j*.05)*5))*a
      local yy = 208 + (j - 1)*37
      panel(x0, yy, cw, 33, 8, .55*ra)
      if left then
        txt(tostring(p.num or j), x0 + 38, yy + 3, 22, GOLD, 'right', ra, false)
        txt(p.name or '', x0 + 52, yy + 3, 22, WHITE, 'left', ra, false)
        txt(roleOf(p), x0 + cw - 12, yy + 6, 16, MUTED, 'right', ra, false)
        attrChips(p, x0 + cw - 62, yy, ra, -1)
      else
        txt(tostring(p.num or j), x0 + cw - 38, yy + 3, 22, GOLD, 'left', ra, false)
        txt(p.name or '', x0 + cw - 52, yy + 3, 22, WHITE, 'right', ra, false)
        txt(roleOf(p), x0 + 12, yy + 6, 16, MUTED, 'left', ra, false)
        attrChips(p, x0 + 62, yy, ra, 1)
      end
    end
  end
  if t > 1 then
    local sk = inputMode == 'touch' and 'Toca para empezar' or (inputMode == 'pad' and 'Pulsa A para empezar' or 'Pulsa una tecla para empezar')
    txt(sk, W/2, H - 62, 24, WHITE, 'center', .6 + .4*sin(app.t*4))
  end
end

-- resumen del descanso y del final: marcador, goleadores y estadísticas
local function drawSummary(m, title, a, final)
  g.setColor(.02, .04, .08, .66*a); g.rectangle('fill', V.x, V.y, V.w, V.h)
  local w, h = 800, final and 548 or 500
  local z = V.menu and 1.35 or 1         -- con el móvil de pie, letra y filas más grandes
  if V.menu then w, h = 704, final and 770 or 710 end
  local x, y = W/2 - w/2, final and 86 or 110
  if V.menu then y = H/2 - h/2 end
  panel(x, y, w, h, 24, .94*a)
  txt(title, W/2, y + 12, 34, GOLD, 'center', a)
  local t1, t2 = m.teams[1], m.teams[2]
  local corto = V.menu and 'short' or 'name'
  R.badge(x + 62, y + 96, 64, t1.def, fonts[28]); txt(t1.def[corto], x + 108, y + 76, 30, WHITE, nil, a)
  R.badge(x + w - 62, y + 96, 64, t2.def, fonts[28]); txt(t2.def[corto], x + w - 108, y + 76, 30, WHITE, 'right', a)
  txt(m.score[1] .. '  -  ' .. m.score[2], W/2, y + 62, 54, WHITE, 'center', a)
  if m.pens then txt('Penaltis ' .. m.pens[1] .. ' - ' .. m.pens[2], W/2, y + 124, 20, GOLD, 'center', a) end
  -- goleadores y expulsados, cada uno en su lado
  local rows = {{}, {}}
  for _, gl in ipairs(m.goalsList or {}) do
    local l = rows[gl.team]
    if #l < 4 then l[#l+1] = (gl.name or '?') .. (gl.own and ' (p.p.)' or '') .. "  " .. gl.min .. "'" end
  end
  for _, c in ipairs(m.cards or {}) do
    if c.card ~= 'yellow' and #rows[c.team] < 5 then rows[c.team][#rows[c.team]+1] = 'Roja: ' .. (c.name or '?') .. "  " .. c.min .. "'" end
  end
  for i = 1, 2 do
    for k, line in ipairs(rows[i]) do
      txt(line, i == 1 and x + 108 or x + w - 108, y + 112 + (k - 1)*22*z, 17*z, line:sub(1, 4) == 'Roja' and {.95, .45, .4} or MUTED, i == 1 and 'left' or 'right', a, false)
    end
  end
  local yy = y + (V.menu and 282 or 218)
  if final then
    local res
    if app.mode == 1 or net.role then
      local d = (m.score[1] - m.score[2])*(net.role == 'guest' and -1 or 1)
      res = d > 0 and '¡Has ganado!' or (d < 0 and 'Has perdido' or 'Empate')
    else
      res = m.score[1] == m.score[2] and 'Empate' or ('Gana ' .. (m.score[1] > m.score[2] and t1 or t2).def.name)
    end
    local ci = m.compInfo
    if ci and ci.pens then
      res = ci.won and '¡Pasas en los penaltis!' or 'Eliminado en los penaltis'
    elseif ci and app.comp and app.comp.kind == 'copa' then
      res = ci.won and (app.comp.champ and '¡Campeón de Copa!' or '¡Pasas de ronda!') or 'Eliminado'
    end
    txt(res, W/2, yy - 6, V.menu and 42 or 32, GOLD, 'center', a)
    yy = yy + (V.menu and 62 or 48)
  end
  -- estadísticas
  local st = m.stats or {{shots=0, corners=0, poss=0}, {shots=0, corners=0, poss=0}}
  local tp = st[1].poss + st[2].poss
  local p1 = tp > 0 and floor(st[1].poss/tp*100 + .5) or 50
  local yel, red = {0, 0}, {0, 0}
  for _, c in ipairs(m.cards or {}) do
    if c.card == 'yellow' or c.card == 'red2' then yel[c.team] = yel[c.team] + 1 end
    if c.card ~= 'yellow' then red[c.team] = red[c.team] + 1 end
  end
  local list = {
    {'Posesión', p1 .. ' %', (100 - p1) .. ' %', p1, 100 - p1},
    {'Tiros', st[1].shots, st[2].shots},
    {'Córners', st[1].corners, st[2].corners},
    {'Faltas', m.foulN and m.foulN[1] or 0, m.foulN and m.foulN[2] or 0},
    {'Fueras de juego', m.offN and m.offN[1] or 0, m.offN and m.offN[2] or 0},
    {'Amarillas', yel[1], yel[2]},
    {'Rojas', red[1], red[2]},
  }
  for k, r in ipairs(list) do
    local ry = yy + (k - 1)*(V.menu and 48 or 31)
    local v1, v2 = r[4] or r[2], r[5] or r[3]
    local tot = v1 + v2
    local bw = V.menu and 150 or 250
    -- barras hacia el centro: cada una proporcional a su parte
    g.setColor(1, 1, 1, .08*a); g.rectangle('fill', W/2 - 110 - bw, ry + 8, bw, 12, 6); g.rectangle('fill', W/2 + 110, ry + 8, bw, 12, 6)
    if tot > 0 then
      local c1, c2 = t1.kit.shirt, t2.kit.shirt
      if v1 > 0 then g.setColor(c1[1]*.7 + .3, c1[2]*.7 + .3, c1[3]*.7 + .3, a); g.rectangle('fill', W/2 - 110 - max(12, bw*v1/tot), ry + 8, max(12, bw*v1/tot), 12, 6) end
      if v2 > 0 then g.setColor(c2[1]*.7 + .3, c2[2]*.7 + .3, c2[3]*.7 + .3, a); g.rectangle('fill', W/2 + 110, ry + 8, max(12, bw*v2/tot), 12, 6) end
    end
    txt(r[1], W/2, ry + (V.menu and -2 or 2), 18*z, MUTED, 'center', a, false)
    txt(tostring(r[2]), x + 26, ry - (z - 1)*8, 20*z, WHITE, 'left', a, false)
    txt(tostring(r[3]), x + w - 26, ry - (z - 1)*8, 20*z, WHITE, 'right', a, false)
  end
  local ready = final and matchOver() or (not final and m.phaseT > 1.2)
  if ready then
    local s2 = inputMode == 'touch' and 'Toca para continuar' or (inputMode == 'pad' and 'Pulsa A para continuar' or 'Pulsa Intro para continuar')
    txt(s2, W/2, y + h - (V.menu and 56 or 38), V.menu and 34 or 22, WHITE, 'center', a*(.6 + .4*sin(app.t*4)))
    if final then hit(V.x, V.y, V.w, V.h, function() menuAction('ok') end) end
  end
end

function V.rotulos(m)
  return {cont='Continuar', exit='Salir del partido', form='Formación:  ' .. M.FORM_NAMES[app.form], style='Táctica:  ' .. STYLE_LABEL[app.style],
    subs='Cambios  (quedan ' .. m.teams[1].subsLeft .. ')', cam='Cámara:  ' .. ZOOMS[app.zoom][1]}
end
function V.pausa(m)
  txt('Pausa', W/2, 40, 84, WHITE, 'center')
  txt(m.teams[1].def.short .. '  ' .. m.score[1] .. ' - ' .. m.score[2] .. '  ' .. m.teams[2].def.short .. '  ·  ' .. M.minute(m) .. "'", W/2, 138, 34, GOLD, 'center')
  local ids, label = pauseOpts(), V.rotulos(m)
  local y = 200 + max(0, H - 1240)*.3
  for i, id in ipairs(ids) do
    local yy = y + (i - 1)*96
    V.boton(50, yy, 620, 84, label[id], app.psel == i, function() app.psel = i; menuAction('ok') end)
    if id == 'form' or id == 'style' or id == 'cam' then
      arrowBtn(94, yy + 42, 'left', function() app.psel = i; menuAction('left') end, 1.4)
      arrowBtn(626, yy + 42, 'right', function() app.psel = i; menuAction('right') end, 1.4)
    end
  end
  if app.sub then menuHits = {}; g.setColor(.02, .04, .08, .7); g.rectangle('fill', V.x, V.y, V.w, V.h); drawSubs(m)
  else drawControls(16, y + #ids*96 + 24, 688, 'Controles') end
end

local function drawMatchScreen()
  local m = match
  local c1 = m.teams[1].human and not m.demo and m.teams[1].ctrl or nil
  local c2 = m.teams[2].human and not m.demo and m.teams[2].ctrl or nil
  R.inReplay = replay ~= nil
  R.drawMatch(m, fonts, c1, c2)
  -- potencia del disparo
  for i, tm in ipairs(m.teams) do
    local fk = m.phase == 'restart' and m.rs and m.rs.ready and m.rs.team == tm and (m.rs.kind == 'penalty' or (m.rs.kind == 'freekick' and m.rs.wall))
    if fk and not replay and tm.human and mine(tm) and not m.demo and not (m.rs.set and m.rs.set.plays[m.rs.set.sel] ~= 'direct') then
      -- hacia dónde irá el tiro: puntos del balón al palo elegido
      local gx = M.HL*tm.dir
      local sy = tm.stickY or 0
      local ty = math.abs(sy) > .3 and (sy > 0 and 1 or -1)*(M.GOAL - .7) or (m.rs.y > 0 and -1 or 1)*(M.GOAL - .9)
      if m.rs.kind == 'penalty' then ty = math.abs(sy) > .3 and (sy > 0 and 1 or -1)*(M.GOAL - .5) or nil end
      for k = 1, ty and 9 or 0 do
        local f = k/9
        local px, py = R.P(m.rs.x + (gx - m.rs.x)*f, m.rs.y + (ty - m.rs.y)*f, 0)
        g.setColor(1, 1, 1, .25 + .5*((k + floor(app.t*6)) % 3 == 0 and 1 or 0))
        g.circle('fill', px, py, 3.5)
      end
    end
    if tm.charge and tm.charge > .26 and tm.ctrl and not replay then
      R.power(tm.ctrl, (tm.charge - .26)/.46, i == 1 and R.P1 or R.P2, fk and m.rs.kind == 'freekick' and {.3, .75} or nil)
    end
  end
  drawScoreboard(m)
  drawRadar(m)
  local top = V.top or 0
  g.translate(0, top)
  -- saque del humano: qué pulsar
  if m.phase == 'restart' and m.rs and m.rs.ready and m.rs.team.human and mine(m.rs.team) and not m.demo and helpT <= 0 and not replay then
    local key = inputMode == 'touch' and 'toca PASE' or (inputMode == 'pad' and 'pulsa A' or (app.mode == 2 and (m.rs.team.id == 1 and 'pulsa Z' or 'pulsa K') or 'pulsa Z'))
    local s = 'Elige dirección y ' .. key
    if m.rs.kind == 'penalty' then s = 'Elige lado y mantén para tirar: ' .. key
    elseif m.rs.kind == 'freekick' and m.rs.wall then s = 'Elige palo, mantén hasta la zona verde y suelta' end
    local set = m.rs.set
    if set then
      -- jugadas: la elegida resaltada, y cómo cambiarla
      local play = set.plays[set.sel]
      local kb = inputMode == 'touch' and 'CENTRO' or (inputMode == 'pad' and 'B' or (app.mode == 2 and m.rs.team.id == 2 and 'L' or 'X'))
      local ka = inputMode == 'touch' and 'PASE' or (inputMode == 'pad' and 'A' or (app.mode == 2 and m.rs.team.id == 2 and 'K' or 'Z'))
      local tot = 0
      for _, pl in ipairs(set.plays) do tot = tot + tw(M.PLAY_LABEL[pl], 20) + 34 end
      local x = W/2 - tot/2
      for i, pl in ipairs(set.plays) do
        local wv = tw(M.PLAY_LABEL[pl], 20) + 26
        local on = i == set.sel
        panel(x, 108, wv, 36, 10, on and .95 or .6, on and {.14, .3, .5} or nil)
        if on then g.setColor(R.P1); g.setLineWidth(2.5); g.rectangle('line', x, 108, wv, 36, 10) end
        txt(M.PLAY_LABEL[pl], x + wv/2, 114, 20, on and WHITE or MUTED, 'center', nil, false)
        x = x + wv + 8
      end
      s = kb .. ': cambiar de jugada  ·  ' .. ka .. ': sacar'
      if play == 'direct' then s = kb .. ': cambiar de jugada  ·  elige palo y mantén ' .. ka .. ' hasta la zona verde'
      elseif play == 'free' then s = kb .. ': cambiar de jugada  ·  apunta y ' .. ka .. ' para pasar' end
      txt(s, W/2, 150, 18, WHITE, 'center', nil, true)
      -- la zona a la que irá el balón y quién la ataca
      local t = set.tgt[play == 'cross' and 'far' or play]
      local who = play == 'short' and set.short or (play == 'near' and set.near or ((play == 'far' or play == 'cross') and set.far or nil))
      if t then
        local px, py = R.P(t[1], t[2], 0); py = py - top
        local pu = .7 + .3*sin(app.t*6)
        g.setColor(1, .85, .2, .25*pu); g.ellipse('fill', px, py, 34, 20)
        g.setColor(1, .85, .2, .9); g.setLineWidth(2.5); g.ellipse('line', px, py, 34, 20)
      end
      if who then
        local px, py = R.P(who.x, who.y, 0); py = py - top
        g.setColor(1, .85, .2, .9); g.setLineWidth(2.5); g.ellipse('line', px, py, 20, 12)
      end
    else
    local w = tw(s, 22) + 30
    panel(W/2 - w/2, 110, w, 36, 12, .8)
    txt(s, W/2, 113, 22, WHITE, 'center', nil, false)
    end
  end
  if banner and m.phase ~= 'goal' and not replay then
    local a = min(1, banner.t*3)
    local w = tw(banner.text, 30) + 40
    panel(W/2 - w/2, 110, w, 46, 14, .82*a)
    txt(banner.text, W/2, 114, 30, GOLD, 'center', a)
  end
  g.translate(0, -top)
  if replay then
    -- rótulo de repetición, parpadeando, bajo el marcador
    local a = .65 + .35*sin(app.t*5)
    local slow = replay.i > replay.goal - 36 and replay.i < replay.goal + 8
    local s = slow and 'REPETICIÓN · cámara lenta' or 'REPETICIÓN'
    local w = tw(s, 26) + 62
    panel(W/2 - w/2, 112 + top, w, 44, 14, .85)
    g.setColor(.95, .2, .2, a); g.circle('fill', W/2 - w/2 + 24, 134 + top, 8)
    txt(s, W/2 + 14, 116 + top, 26, WHITE, 'center')
    txt('Cualquier botón la salta', W/2, 162 + top, 16, MUTED, 'center', .8)
  end
  if m.phase == 'goal' and replay then
  elseif m.phase == 'goal' then
    local a = min(1, m.phaseT*4, (2.8 - m.phaseT)*3)
    local sc = m.scorer
    local k = 1 + .08*sin(m.phaseT*10)
    local gy = H - 190 - (V.bottom or 0)
    if V.on then gy = H*.4 end            -- de pie, la portería queda abajo o arriba: el cartel va al medio
    g.push(); g.translate(W/2, gy + 50); g.scale(k, k); g.translate(-W/2, -gy - 50)
    local gl = m.goalsList and m.goalsList[#m.goalsList]
    local who = gl and gl.name and (gl.name .. (gl.own and ' (p.p.)' or '') .. "  " .. gl.min .. "'  ·  " .. sc.def.name) or sc.def.name
    drawBanner('¡GOOOL!', who, max(0, a), true, gy)
    g.pop()
  elseif m.phase == 'half' then
    V.pinta(true)
    drawSummary(m, 'Descanso', min(1, m.phaseT*2), false)
  elseif m.phase == 'end' then
    V.pinta(true)
    drawSummary(m, 'Final del partido', min(1, m.phaseT*2), true)
  end
  if intro then V.pinta(true); drawIntro(m) end
  -- tarjeta de controles al empezar
  if helpT > 0 and m.phase ~= 'goal' and m.phase ~= 'end' and m.phase ~= 'half' and not intro then
    local a = min(1, helpT)
    V.pinta(true)
    if V.menu then drawControls(16, 100, 688, 'Cómo se juega', a) else drawControls(W/2 - 300, H - 340, 600, 'Cómo se juega', a) end
    V.pinta(false)
  end
  if app.paused then
    V.pinta(true)
    g.setColor(.02, .04, .08, V.menu and .85 or .7); g.rectangle('fill', V.x, V.y, V.w, V.h)
    local cx = 330
    if V.menu then return V.pausa(m) end
    txt('Pausa', cx, 96, 60, WHITE, 'center')
    txt(m.teams[1].def.short .. '  ' .. m.score[1] .. ' - ' .. m.score[2] .. '  ' .. m.teams[2].def.short .. '  ·  ' .. M.minute(m) .. "'", cx, 168, 24, GOLD, 'center')
    local ids = pauseOpts()
    local label = V.rotulos(m)
    local step, hh = #ids > 5 and 66 or 72, #ids > 5 and 58 or 64
    for i, id in ipairs(ids) do
      local y = 216 + (i - 1)*step
      local sel = app.psel == i
      panel(cx - 210, y, 420, hh, 16, sel and .95 or .7, sel and {.12, .22, .38} or nil)
      if sel then g.setColor(R.P1); g.setLineWidth(3); g.rectangle('line', cx - 210, y, 420, hh, 16) end
      txt(label[id], cx, y + hh/2 - 20, 30, WHITE, 'center')
      hit(cx - 210, y, 420, hh, function() app.psel = i; menuAction('ok') end)
      if id == 'form' or id == 'style' or id == 'cam' then
        arrowBtn(cx - 178, y + hh/2, 'left', function() app.psel = i; menuAction('left') end)
        arrowBtn(cx + 178, y + hh/2, 'right', function() app.psel = i; menuAction('right') end)
      end
    end
    menuHints(cx, 216 + #ids*step + 8)
    if app.sub then drawSubs(m) else drawControls(620, 130, 540, 'Controles') end
  end
end

function love.draw()
  local w, h = g.getDimensions()
  g.clear(.05, .06, .09)
  menuHits = {}
  g.push()
  V.pinta(app.screen ~= 'match')
  if app.screen == 'title' then drawTitle()
  elseif app.screen == 'teams' then drawTeams()
  elseif app.screen == 'comp' then drawComp()
  elseif app.screen == 'tactics' then drawTactics()
  elseif app.screen == 'options' then drawOptions()
  else drawMatchScreen() end
  if app.screen ~= app.lastScreen then app.lastScreen = app.screen; app.fade = 1; previewC = {} end
  if (app.fade or 0) > 0 then
    g.setColor(.03, .05, .1, app.fade*app.fade); g.rectangle('fill', V.x, V.y, V.w, V.h)
    app.fade = max(0, app.fade - love.timer.getDelta()*4.5)
  end
  g.setScissor()
  g.pop()
  if app.screen == 'match' and playing() and not replay and not intro and not (match and match.phase == 'half') then drawPad() end
end
