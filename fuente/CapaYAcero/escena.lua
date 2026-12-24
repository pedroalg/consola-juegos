-- Escenas y diálogos. El guion de cada capítulo es un archivo de datos (cap1.lua...) que el nivel nombra en L.story.
-- Hay dos formas de hablar: la escena, que detiene el juego y se pasa a golpe de botón, y la frase suelta,
-- un subtítulo que sale mientras se juega. Una escena es una lista de pasos:
--   {who='MONTIEL', txt='...'}        réplica (off=true: voz de fuera, en cursiva; sin who: acotación)
--   {img='celda'} / {img=false}       ilustración a toda pantalla (img/esc_celda.jpg) o volver a ver el nivel
--   {title='...', sub='...'}          rótulo
--   {paper={title='...', '...'}}      carta o página de libro
--   {prompt='Tira de la soga', n=3, each=fn}   espera n pulsaciones
--   {ink=true}                        raya de tinta que tacha la pantalla
--   {wait=1}, {snd={'bell', 0.7}}, {fn=function(G, E) ... end}
local E = {seen={}, q={}, npcs={}, found={}, inkT=0}
local S = require 'sfx'
local G, L
local abs, min, max, floor, sin, cos = math.abs, math.min, math.max, math.floor, math.sin, math.cos

function E.bind(g, l) G, L = g, l end

local function readFound()
  E.found = {}
  if not (love and love.filesystem and love.filesystem.read) then return end
  local ok, s = pcall(love.filesystem.read, 'nombres.txt')
  if ok and type(s) == 'string' then for id in s:gmatch('[%w_]+') do E.found[id] = true end end
end
local function writeFound()
  local t = {}
  for id in pairs(E.found) do t[#t+1] = id end
  table.sort(t)
  pcall(function() love.filesystem.write('nombres.txt', table.concat(t, '\n')) end)
end

-- al cargar o reiniciar un nivel
function E.load()
  E.seen, E.q, E.line, E.cur, E.banner, E.inkT, E.npcs, E.card, E.goal = {}, {}, nil, nil, nil, 0, {}, nil, nil
  E.goalAt, E.goalT, E.goalShort = nil, 0, nil
  E.story = nil
  if L.story then
    package.loaded[L.story] = nil
    E.story = require(L.story)
  end
  readFound()
  E.names = {}
  if E.story then
    for _, n in ipairs(E.story.names or {}) do E.names[#E.names+1] = n end
    if E.story.setup then E.story.setup(G, E) end
  end
end

function E.count()
  local n = 0
  for _, nm in ipairs(E.names or {}) do if E.found[nm.id] then n = n + 1 end end
  return n, #(E.names or {})
end

---------------------------------------------------------------- personajes que no pelean
function E.npc(kind, x, y, state, face)
  local n = {kind=kind, npc=true, w=28, h=90, x=x-14, y=y-90, vx=0, vy=0, face=face or -1, ground=true, state=state or 'idle',
    animT=math.random()*3, runPh=0, flash=0, alert=0, t=0}
  E.npcs[#E.npcs+1] = n
  return n
end

-- camino: puntos {x, y [, h=altura del salto]} que recorre a la carrera
function E.walk(n, pts, speed, done)
  n.path = {pts=pts, i=1, u=0, speed=speed or 380, done=done}
  n.hidden = false
end

local function npcStep(n, dt)
  n.t = n.t + dt
  local pa = n.path
  if not pa then return end
  local a, b = pa.pts[pa.i], pa.pts[pa.i+1]
  if not b then
    n.path = nil; n.vx = 0; n.vy = 0; n.ground = true; n.state = 'idle'
    if pa.done then pa.done(n) end
    return
  end
  local len = max(1, abs(b[1]-a[1]) + abs(b[2]-a[2])*0.5)
  pa.u = pa.u + dt*pa.speed/len
  local u, h = min(1, pa.u), b.h or 0
  n.x = a[1] + (b[1]-a[1])*u - n.w/2
  n.y = a[2] + (b[2]-a[2])*u - 4*h*u*(1-u) - n.h
  if b[1] ~= a[1] then n.face = b[1] > a[1] and 1 or -1 end
  n.ground = h == 0
  n.vx = n.face*pa.speed; n.vy = h > 0 and (u < 0.5 and -400 or 400) or 0
  if n.ground then n.runPh = n.runPh + pa.speed*dt/27 end
  n.state = h > 0 and 'air' or 'run'
  if u >= 1 then pa.i = pa.i + 1; pa.u = 0 end
end

---------------------------------------------------------------- frases sueltas
-- E.say{{'CERRILLO', '...'}, {'MONTIEL', '...'}} o E.say('VIEJA', '...')
function E.say(a, b, c)
  if type(a) == 'table' then
    for _, l in ipairs(a) do E.q[#E.q+1] = {who=l[1], txt=l[2], off=l.off or a.off} end
  else
    E.q[#E.q+1] = {who=a, txt=b, off=c}
  end
end
-- objetivo: texto, a dónde apunta la flecha ({x=, y=}, un personaje o una función) y nombre corto para la flecha
function E.setGoal(txt, at, short)
  E.goal, E.goalAt, E.goalShort, E.goalT = txt, at, short, 0
  if txt then S.play('check', 0.35, 1.2) end
end
local function goalPos()
  local a = E.goalAt
  if type(a) == 'function' then a = a(G, E) end
  if not a then return end
  if a.w then return a.x+a.w/2, a.y+a.h/2 end
  return a.x, a.y
end
function E.once(id) if E.seen[id] then return false end E.seen[id] = true; return true end
function E.flag(text, secs) E.banner = {txt=text, t=0, dur=secs or 4} end

---------------------------------------------------------------- escenas
local function finish()
  local c = E.cur
  E.cur = nil
  if G.st == 'scene' then G.st = 'play' end
  if c and c.after then c.after(G, E) end
end

local function nextStep()
  local c = E.cur
  while c and E.cur == c do
    c.i = c.i + 1; c.t = 0; c.n = 0
    local s = c.steps[c.i]
    if not s then finish(); return end
    if s.img ~= nil then c.img = s.img or nil; c.imgT = 0 end
    if s.page ~= nil then c.page = s.page and {ws=s.page, n=#s.page, t=0} or nil end
    if s.panel and c.page then c.page[#c.page+1] = {p=s.panel, t=0} end
    if s.snd then S.play(s.snd[1], s.snd[2], s.snd[3]) end
    if s.fn then s.fn(G, E) end
    if s.ink then E.inkT = 0.9; S.play('rewind', 0.5) end
    if s.txt or s.title or s.paper or s.prompt or s.wait or s.ink or s.panel then return end
  end
end

function E.play(name, after)
  local steps = type(name) == 'table' and name or (E.story and E.story.scenes[name])
  if not steps or E.cur then return false end
  E.cur = {steps=steps, i=0, t=0, n=0, name=name, after=after}
  E.q, E.line = {}, nil
  local p = G.p
  if p then p.vx = 0; p.atk = nil; p.atkQ = false; p.dashT = 0; p.parryT = 0 end
  G.st = 'scene'
  nextStep()
  return true
end

local CPS = 46 -- letras por segundo
function E.update(dt)
  local c = E.cur
  if not c then return end
  c.t = c.t + dt; c.imgT = (c.imgT or 0) + dt
  if c.page then for _, pn in ipairs(c.page) do pn.t = pn.t + dt end end
  local s = c.steps[c.i]
  if s and ((s.wait and c.t >= s.wait) or (s.ink and not s.txt and c.t >= 0.9)) then nextStep() end
end

-- kind: 'go' (salto, espada, Intro, toque) o 'rew' (tachar)
function E.press(kind)
  local c = E.cur
  if not c or c.t < 0.12 then return end
  local s = c.steps[c.i]
  if not s then return end
  if s.prompt then
    if s.need == 'rew' and kind ~= 'rew' and kind ~= 'go' then return end
    c.n = c.n + 1; c.pt = c.t
    if s.each then s.each(G, E, c.n) end
    if c.n >= (s.n or 1) then nextStep() end
  elseif s.txt then
    if c.t*CPS < #s.txt then c.t = #s.txt/CPS + 0.01 else nextStep() end
  elseif s.panel then
    local need = 0.5 + 0.45*#(s.panel.says or {})
    if c.t < need then for _, pn in ipairs(c.page or {}) do pn.t = pn.t + 9 end; c.t = need else nextStep() end
  elseif s.title or s.paper then
    if c.t > 0.5 then nextStep() end
  end
end

-- saltar la escena: no se ve nada más, pero lo que la escena cambia en el juego ocurre igual
function E.skip()
  local c = E.cur
  if not c then return end
  for i = c.i+1, #c.steps do
    local s = c.steps[i]
    if s.fn then s.fn(G, E) end
    if E.cur ~= c then return end
  end
  c.i = #c.steps
  finish()
end

function E.start()
  if E.story and E.story.scenes.intro and E.once('intro') then E.play('intro') end
end

---------------------------------------------------------------- sucesos del juego
function E.event(name, a)
  local on = E.story and E.story.on and E.story.on[name]
  if on then return on(G, E, a) end
end

-- una vez por paso de simulación, con el juego en marcha
function E.step(dt)
  if not E.story then return end
  local p = G.p
  local pcx, feet = p.x+p.w/2, p.y+p.h
  for _, n in ipairs(E.npcs) do npcStep(n, dt) end
  -- subtítulos en cola
  if E.line then
    E.line.t = E.line.t + dt
    if E.line.t >= E.line.dur then E.line = nil end
  elseif E.q[1] and not (E.goal and E.goalT < 2.5) then   -- el cartel del objetivo va primero
    E.line = table.remove(E.q, 1)
    E.line.t = 0; E.line.dur = 1.3 + #E.line.txt*0.045
  end
  if E.card then E.card.t = E.card.t + dt; if E.card.t > 6 then E.card = nil end end
  E.goalT = E.goalT + dt
  if E.banner then E.banner.t = E.banner.t + dt; if E.banner.t > E.banner.dur then E.banner = nil end end
  if p.dead or G.rew then return end
  -- nombres escondidos
  for _, nm in ipairs(E.names) do
    if not E.found[nm.id] and abs(nm.x-pcx) < 34 and abs(nm.y-(p.y+p.h/2)) < 52 then
      E.found[nm.id] = true; writeFound()
      S.play('check', 0.6, 0.8); S.play('coin', 0.4, 0.7)
      E.card = {nm=nm, t=0}   -- tarjeta que no detiene el juego
    end
  end
  -- disparadores por lugar
  for _, tr in ipairs(E.story.triggers or {}) do
    if not E.seen[tr.id] and pcx >= tr.x0 and pcx <= (tr.x1 or 1e9) and (tr.air or p.ground)
      and (not tr.y0 or (feet >= tr.y0 and feet <= tr.y1)) and (not tr.sup or (p.support and p.support.name == tr.sup))
      and (not tr.cond or tr.cond(G, E)) then
      E.seen[tr.id] = true
      if tr.fn then tr.fn(G, E) end
      if tr.say then E.say(tr.say) end
      if tr.flag then E.flag(tr.flag) end
      if tr.scene then E.play(tr.scene); return end
    end
  end
  if E.story.update then E.story.update(G, E, dt) end
end

---------------------------------------------------------------- dibujo
local lg, imgs = nil, {}
local function image(name)
  if imgs[name] == nil then
    local ok, im = pcall(love.graphics.newImage, 'img/esc_'..name..'.jpg')
    imgs[name] = ok and im or false
    if ok then im:setFilter('linear', 'linear') end
  end
  return imgs[name]
end

local function text(font, s, x, y, w, align, r, g, b, a)
  lg.setFont(font)
  lg.setColor(0.03, 0.01, 0.06, 0.85*(a or 1)); lg.printf(s, x+2, y+2.5, w, align)
  lg.setColor(r, g, b, a or 1); lg.printf(s, x, y, w, align)
end

-- corta el texto en un byte que no parta una letra con tilde
local function upto(s, n)
  n = min(#s, floor(n))
  while n > 0 and n < #s do
    local b = s:byte(n+1)
    if b >= 128 and b < 192 then n = n - 1 else break end
  end
  return s:sub(1, n)
end

local function inkStroke(W, k)
  -- raya de pluma: gruesa, temblona, con salpicaduras
  local x1 = -40 + (W+80)*min(1, k*1.6)
  lg.setColor(0.02, 0.01, 0.05, min(1, (1-k)*3 + 0.2))
  local pts = {}
  for i = 0, 24 do
    local x = -40 + (W+80)*i/24
    if x > x1 then break end
    pts[#pts+1] = x; pts[#pts+1] = 352 + sin(i*1.7)*7 + sin(i*0.6)*10 - i*0.8
  end
  if #pts >= 4 then
    lg.setLineJoin('bevel')
    lg.setLineWidth(15); lg.line(pts)
    lg.setLineWidth(5); for i = 1, #pts-3, 2 do lg.line(pts[i], pts[i+1]+13+sin(i)*3, pts[i+2], pts[i+3]+12) end
    for i = 1, #pts-1, 6 do lg.circle('fill', pts[i]+17, pts[i+1]+26+sin(i*3)*8, 3+(i % 5)) end
  end
end

---------------------------------------------------------------- bocadillos de cómic
local INK, PAPER = {0.09, 0.06, 0.07}, {0.995, 0.975, 0.91}
-- bocadillo con el pico hacia (tx, ty). cx: centro deseado; edge: borde de la caja más cercano al pico (arriba o abajo).
-- o = {who=, a=, maxw=, lo=, hi=, shout=, down=} (down: la caja va por debajo del pico)
function E.bubble(A, cx, edge, tx, ty, txt, o)
  lg = love.graphics
  o = o or {}
  local a = o.a or 1
  local font = o.shout and A.fHud or A.fBub
  local maxw = o.maxw or 400
  local tw, lines = font:getWrap(txt, maxw)
  local lh = font:getHeight()*1.06
  local nameH = o.who and 23 or 0
  if o.who then tw = max(tw, A.fName:getWidth(o.who)) end
  local w, h = tw + 36, #lines*lh + nameH + 22
  local x = max(o.lo or 10, min((o.hi or 1e9) - w, cx - w/2))
  local y = o.down and edge or edge - h
  local pop = min(1, a*1.25)
  lg.push(); lg.translate(x+w/2, y+h/2); lg.scale(0.86+0.14*pop); lg.translate(-(x+w/2), -(y+h/2))
  local bx = max(x+22, min(x+w-22, tx + (cx > tx and 14 or -14)))
  local by = o.down and y+2 or y+h-2
  local function shape(mode, grow)
    if o.shout then
      -- borde de picos: grito
      local n, pts = 22, {}
      for i = 0, n-1 do
        local an = i/n*math.pi*2
        local r = (i % 2 == 0) and 1.34 or 1.06
        pts[#pts+1] = x+w/2 + cos(an)*(w/2+grow)*r; pts[#pts+1] = y+h/2 + sin(an)*(h/2+grow)*r
      end
      for i = 1, #pts, 2 do
        local j = (i+1) % #pts + 1
        lg.polygon('fill', x+w/2, y+h/2, pts[i], pts[i+1], pts[j], pts[j+1])
      end
    else
      lg.rectangle('fill', x-grow, y-grow, w+grow*2, h+grow*2, 17+grow, 17+grow)
    end
    if not o.notail then lg.polygon('fill', bx-11-grow, by, bx+11+grow, by, tx, ty + (o.down and -grow or grow)*1.6) end
  end
  lg.setColor(0, 0, 0, 0.28*a); lg.rectangle('fill', x+4, y+6, w, h, 17, 17)
  lg.setColor(INK[1], INK[2], INK[3], a); shape('fill', 3)
  lg.setColor(PAPER[1], PAPER[2], PAPER[3], a); shape('fill', 0)
  local ty0 = y + 10
  if o.who then lg.setFont(A.fName); lg.setColor(0.62, 0.16, 0.12, a); lg.printf(o.who, x+18, ty0-2, w-36, 'center'); ty0 = ty0 + nameH end
  lg.setFont(font); lg.setColor(INK[1], INK[2], INK[3], a); lg.printf(txt, x+18, ty0, w-36, 'center')
  lg.pop()
  return x, y, w, h
end

-- cartela de narrador: caja amarilla de esquina
local function caption(A, x, y, w, txt, a, big)
  local font = big and A.fHud or A.fText
  local tw, lines = font:getWrap(txt, w-28)
  local bw, bh = tw + 28, #lines*font:getHeight()*1.05 + 16
  lg.setColor(INK[1], INK[2], INK[3], a); lg.rectangle('fill', x-3, y-3, bw+6, bh+6)
  lg.setColor(0.98, 0.86, 0.5, a); lg.rectangle('fill', x, y, bw, bh)
  lg.setFont(font); lg.setColor(INK[1], INK[2], INK[3], a); lg.printf(txt, x+14, y+8, bw-28, 'left')
  return bh
end

-- página de cómic: las viñetas entran una a una
local quads = {}
local function drawPage(A, W, pg, t)
  lg.setColor(0.9, 0.86, 0.76); lg.rectangle('fill', 0, 0, W, 720)
  lg.setColor(0.84, 0.79, 0.68); for i = 0, 8 do lg.rectangle('fill', 0, i*90+40, W, 2) end
  local n, gut, top, bot = pg.n, 18, 60, 690
  local tot = min(W - 56, n == 1 and 900 or 1500)
  local sum = 0
  for _, w in ipairs(pg.ws) do sum = sum + w end
  local px = (W - tot)/2 - gut
  local pw = 0
  for i, pn in ipairs(pg) do
    local P = pn.p
    local k = min(1, pn.t/0.32); k = 1-(1-k)*(1-k)
    px = px + pw + gut
    pw = (tot - gut*(n-1))*pg.ws[i]/sum
    local py = top + ((i % 2 == 0) and 26 or 0) + (1-k)*38
    local ph = bot - top - 26
    pg.cx = px + pw/2
    local im = P.img and image(P.img)
    lg.setColor(0, 0, 0, 0.3*k); lg.rectangle('fill', px+7, py+9, pw, ph)
    lg.setColor(INK[1], INK[2], INK[3], k); lg.rectangle('fill', px-5, py-5, pw+10, ph+10)
    if im then
      local iw, ih = im:getDimensions()
      local sc = max(pw/iw, ph/ih)
      local qw, qh = pw/sc, ph/sc
      local qx, qy = (iw-qw)*(P.fx or 0.5), (ih-qh)*(P.fy or 0.5)
      local key = P.img..':'..floor(pw)
      quads[key] = quads[key] or love.graphics.newQuad(qx, qy, qw, qh, iw, ih)
      lg.setColor(k, k, k, 1); lg.draw(im, quads[key], px, py, 0, sc, sc)
    else
      lg.setColor(0.12, 0.08, 0.12, k); lg.rectangle('fill', px, py, pw, ph)
    end
    local a = max(0, min(1, (pn.t-0.2)*4))
    if P.cap then caption(A, px-9, py+16, pw-30, P.cap, a, P.big) end
    if P.foot then
      local _, ls = A.fText:getWrap(P.foot, pw-58)
      caption(A, px+18, py+ph-(#ls*A.fText:getHeight()*1.05+16)-14, pw-30, P.foot, a)
    end
    for j, sy in ipairs(P.says or {}) do
      local ba = max(0, min(1, (pn.t-0.3-(j-1)*0.45)*5))
      if ba > 0 then
        local tx, ty = px + pw*sy.x, py + ph*sy.y
        local edge = py + ph*(sy.at or 0.9)
        E.bubble(A, px + pw*(sy.cx or sy.x), edge, tx, ty, sy[2], {who=sy[1], a=ba, maxw=min(380, pw-70), lo=px+10, hi=px+pw-10, down=edge > ty, shout=sy.shout, notail=sy.notail})
      end
    end
  end
end

-- pergamino con un título y unas líneas
local function paper(A, W, P, a)
  local w, h = 640, 400
  local x, y = (W-w)/2, 96
  lg.setColor(0, 0, 0, 0.45*a); lg.rectangle('fill', x+8, y+10, w, h, 6, 6)
  lg.setColor(0.86, 0.78, 0.6, a); lg.rectangle('fill', x, y, w, h, 6, 6)
  lg.setColor(0.74, 0.64, 0.45, a); lg.rectangle('fill', x, y, w, 10); lg.rectangle('fill', x, y+h-10, w, 10)
  lg.setColor(0.6, 0.5, 0.34, 0.5*a); lg.setLineWidth(1.5); lg.rectangle('line', x+14, y+22, w-28, h-44)
  local ty = y+46
  lg.setFont(A.fBig); lg.setColor(0.2, 0.1, 0.07, a)
  if P.title then lg.printf(P.title, x+30, ty, w-60, 'center'); ty = ty + 66 end
  lg.setFont(A.fText)
  if P.sub then lg.setColor(0.45, 0.16, 0.1, a); lg.printf(P.sub, x+30, ty, w-60, 'center'); ty = ty + 48 end
  lg.setColor(0.17, 0.11, 0.1, a)
  for _, l in ipairs(P) do
    local _, lines = A.fText:getWrap(l, w-110)
    lg.printf(l, x+55, ty, w-110, P.align or 'center'); ty = ty + #lines*33 + 12
  end
  if P.foot then lg.setFont(A.fSmall); lg.setColor(0.4, 0.3, 0.2, a); lg.printf(P.foot, x+30, y+h-56, w-60, 'center') end
end

-- dentro de la cámara del nivel: nombres escondidos, personajes y lo que añada el capítulo
function E.drawWorld(g, t, A, x0, x1)
  lg = love.graphics
  if not E.story then return end
  if E.story.draw then E.story.draw(g, E, t, A, x0, x1) end
  for _, nm in ipairs(E.names) do
    if not E.found[nm.id] and nm.x > x0 and nm.x < x1 then
      local y = nm.y + sin(t*2.4 + nm.x)*5
      lg.setBlendMode('add'); lg.setColor(0.7, 0.8, 1, 0.35 + 0.15*sin(t*3)); lg.draw(A.glow, nm.x-40, y-40, 0, 80/64); lg.setBlendMode('alpha')
      -- papel doblado con su lacre
      lg.push(); lg.translate(nm.x, y); lg.rotate(sin(t*1.6)*0.12)
      lg.setColor(0.1, 0.06, 0.05); lg.rectangle('fill', -14, -10, 28, 20, 2, 2)
      lg.setColor(0.9, 0.84, 0.68); lg.rectangle('fill', -12.5, -8.5, 25, 17, 2, 2)
      lg.setColor(0.55, 0.47, 0.34); lg.setLineWidth(1); lg.line(-12, -8, 0, 2, 12, -8)
      lg.setColor(0.72, 0.1, 0.12); lg.circle('fill', 0, 2, 4)
      lg.pop()
    end
  end
  for _, n in ipairs(E.npcs) do
    if not n.hidden and n.x > x0-80 and n.x < x1+80 then A.fighter(n) end
  end
end

-- por encima del juego en marcha: subtítulos, objetivo y raya de tinta
function E.drawOverlay(g, ui, t, A)
  lg = love.graphics
  local W = g.W
  local l = E.line
  if l then
    local a = min(1, l.t*6, (l.dur-l.t)*4)
    local who = E.story and E.story.who and E.story.who(g, E, l.who)
    if who and not who.hidden then
      -- bocadillo que sigue a quien habla; si está fuera de pantalla, asoma por el borde
      local sx, sy = who.x + who.w/2 - g.cam.x, who.y - 16 - g.cam.y
      sx = max(46, min(W-46, sx)); sy = max(170, min(600, sy))
      E.bubble(A, sx + (who.face or 1)*40, sy - 26, sx, sy, l.txt, {who=who ~= g.p and l.who or nil, a=a, maxw=380, lo=12 + (ui.safeL or 0), hi=W-12-(ui.safeR or 0)})
    else
      E.bubble(A, W/2, 610, W/2, 610, l.txt, {who=l.who, a=a, maxw=640, notail=true})
    end
  end
  local cd = E.card
  if cd then
    -- nombre encontrado: tarjeta arriba a la derecha
    local a = min(1, cd.t*4, (6-cd.t)*2)
    local x, y, w = W-430-(ui.safeR or 0), 84, 410
    local _, lines = A.fSmall:getWrap(cd.nm.txt, w-36)
    local h = 82 + #lines*25
    lg.setColor(0, 0, 0, 0.4*a); lg.rectangle('fill', x+5, y+6, w, h, 6, 6)
    lg.setColor(0.86, 0.78, 0.6, 0.96*a); lg.rectangle('fill', x, y, w, h, 6, 6)
    lg.setFont(A.fHud); lg.setColor(0.2, 0.1, 0.07, a); lg.printf(cd.nm.name, x+18, y+10, w-36, 'left')
    lg.setFont(A.fSmall); lg.setColor(0.45, 0.16, 0.1, a); lg.printf(cd.nm.role, x+18, y+42, w-36, 'left')
    lg.setColor(0.17, 0.11, 0.1, a); lg.printf(cd.nm.txt, x+18, y+70, w-36, 'left')
  end
  if E.goal then
    local gt = E.goalT
    if gt < 2.6 then
      -- cartel del objetivo nuevo: grande un par de segundos
      local a = min(1, gt*5, (2.6-gt)*3)
      local tw = A.fBig:getWidth(E.goal) + 90
      local yy = 128 - (1-min(1, gt*5))*20
      lg.setColor(INK[1], INK[2], INK[3], a); lg.rectangle('fill', W/2-tw/2-4, yy-4, tw+8, 84)
      lg.setColor(0.98, 0.86, 0.5, a); lg.rectangle('fill', W/2-tw/2, yy, tw, 76)
      lg.setFont(A.fBig); lg.setColor(INK[1], INK[2], INK[3], a); lg.printf(E.goal, W/2-tw/2, yy+7, tw, 'center')
    end
    local gx, gy = goalPos()
    if gx then
      local sx, sy = gx - g.cam.x, gy - g.cam.y
      local p = g.p
      local dist = floor(abs(gx - (p.x+p.w/2))/50 + 0.5)
      local on = sx > 70 and sx < W-70 and sy > 120 and sy < 600
      local a = min(1, max(0, gt-0.4)*2)
      if on then
        -- a la vista: flecha que bota encima
        local yy = sy - 92 + sin(t*5)*8
        lg.setBlendMode('add'); lg.setColor(1, 0.8, 0.35, 0.4*a); lg.draw(A.glow, sx-60, yy-50, 0, 120/64); lg.setBlendMode('alpha')
        lg.setColor(INK[1], INK[2], INK[3], a); lg.polygon('fill', sx-23, yy-19, sx+23, yy-19, sx, yy+25)
        lg.setColor(1, 0.82, 0.32, a); lg.polygon('fill', sx-16, yy-15, sx+16, yy-15, sx, yy+17)
      elseif dist > 3 then
        -- lejos: flecha en el borde con la distancia
        local ex = max(64 + (ui.safeL or 0), min(W-64-(ui.safeR or 0), sx))
        local ey = max(150, min(430, sy))
        local an = math.atan2((sy-ey), (sx-ex))
        if abs(sx-ex) < 1 and abs(sy-ey) < 1 then an = 0 end
        local bob = sin(t*5)*5
        lg.push(); lg.translate(ex + cos(an)*bob, ey + sin(an)*bob); lg.rotate(an)
        lg.setColor(INK[1], INK[2], INK[3], a); lg.polygon('fill', -24, -25, 30, 0, -24, 25)
        lg.setColor(1, 0.82, 0.32, a); lg.polygon('fill', -18, -16, 21, 0, -18, 16)
        lg.pop()
        local lab = (E.goalShort and (E.goalShort..'  ') or '')..dist..' m'
        local lw = A.fName:getWidth(lab) + 20
        local lx = max(8, min(W-lw-8, ex - lw/2 - cos(an)*34))
        lg.setColor(INK[1], INK[2], INK[3], 0.82*a); lg.rectangle('fill', lx, ey+32, lw, 28, 8, 8)
        lg.setFont(A.fName); lg.setColor(1, 0.9, 0.62, a); lg.printf(lab, lx, ey+34, lw, 'center')
      end
    end
  end
  local b = E.banner
  if b then
    local a = min(1, b.t*3, (b.dur-b.t)*2)
    text(A.fBig, b.txt, 0, 170, W, 'center', 1, 0.9, 0.7, a)
  end
  if E.story and E.story.overlay then E.story.overlay(g, E, t, A) end
  if E.inkT > 0 then inkStroke(W, 1-E.inkT/0.9) end
end

-- la escena en curso. Devuelve true si tapa el nivel entero
function E.covers()
  local c = E.cur
  return c and (c.page or (c.img and image(c.img))) and true or false
end

function E.draw(g, ui, t, A)
  lg = love.graphics
  local c = E.cur
  if not c then return end
  local W = g.W
  local s = c.steps[c.i] or {}
  local im = c.img and image(c.img)
  if c.img and not im then lg.setColor(0.03, 0.02, 0.06); lg.rectangle('fill', 0, 0, W, 720) end
  if c.page then
    drawPage(A, W, c.page, t)
  elseif im then
    local iw, ih = im:getDimensions()
    local z = 1.04 + min(0.1, c.imgT*0.006)
    local sc = max(W/iw, 720/ih)*z
    lg.setColor(1, 1, 1); lg.draw(im, W/2, 360, 0, sc, sc, iw/2, ih/2)
    if c.imgT < 0.6 then lg.setColor(0.03, 0.01, 0.06, 1-c.imgT/0.6); lg.rectangle('fill', 0, 0, W, 720) end
    lg.setColor(0.03, 0.01, 0.06, 0.9); lg.draw(A.gradUp, 0, 430, 0, W, 290/64)
  else
    -- franjas de cine sobre el nivel
    lg.setColor(0.02, 0.01, 0.04, 0.96); lg.rectangle('fill', 0, 0, W, 64)
    lg.setColor(0.03, 0.01, 0.06, 0.88); lg.draw(A.gradUp, 0, 470, 0, W, 250/64)
  end
  if E.inkT > 0 then inkStroke(W, 1-E.inkT/0.9) end

  if s.title then
    local a = min(1, c.t*2)
    lg.setColor(0.02, 0.01, 0.04, 0.5*a); lg.rectangle('fill', 0, 250, W, s.sub and 190 or 140)
    text(A.fBig, s.title, 60, 286, W-120, 'center', 1, 0.86, 0.5, a)
    if s.sub then text(A.fText, s.sub, 60, 360, W-120, 'center', 1, 0.93, 0.82, a) end
  elseif s.paper then
    paper(A, W, s.paper, min(1, c.t*3))
  elseif s.prompt and c.page then
    local k = max(0, 1 - (c.t-(c.pt or -1))*5)
    local how = ui.mode == 'touch' and 'toca la pantalla' or (ui.mode == 'pad' and 'botón A' or (s.need == 'rew' and 'pulsa R' or 'pulsa X'))
    local lab = s.prompt..': '..how..((s.n or 1) > 1 and string.format('   %d / %d', c.n, s.n) or '')
    local tw = A.fHud:getWidth(lab) + 60
    local yy = 640 + k*6
    local W = 2*max(tw/2+10, min(W-tw/2-10, c.page.cx or W/2))
    lg.setColor(INK[1], INK[2], INK[3]); lg.rectangle('fill', W/2-tw/2-4, yy-4, tw+8, 56, 12, 12)
    lg.setColor(1, 0.82+0.1*sin(t*7), 0.32); lg.rectangle('fill', W/2-tw/2, yy, tw, 48, 9, 9)
    lg.setFont(A.fHud); lg.setColor(INK[1], INK[2], INK[3]); lg.printf(lab, W/2-tw/2, yy+9, tw, 'center')
  elseif s.panel then
    if c.t > 0.5 + 0.45*#(s.panel.says or {}) then
      local bx, by = W-44-(ui.safeR or 0), 690 + sin(t*5)*3
      lg.setColor(INK[1], INK[2], INK[3]); lg.polygon('fill', bx-14, by-11, bx+14, by-11, bx, by+12)
      lg.setColor(1, 0.82, 0.32); lg.polygon('fill', bx-9, by-8, bx+9, by-8, bx, by+7)
    end
  elseif s.prompt then
    local k = max(0, 1 - (c.t-(c.pt or -1))*5)
    local how = ui.mode == 'touch' and 'Toca la pantalla' or (ui.mode == 'pad' and (s.need == 'rew' and 'Gatillo izquierdo o A' or 'Botón X o A') or (s.need == 'rew' and 'Pulsa R' or 'Pulsa X'))
    text(A.fBig, s.prompt, 0, 520 + k*6, W, 'center', 1, 0.9, 0.6, 0.7 + 0.3*sin(t*6))
    text(A.fText, how..((s.n or 1) > 1 and string.format('   %d / %d', c.n, s.n) or ''), 0, 590, W, 'center', 1, 0.95, 0.86)
  elseif s.txt then
    local shown = upto(s.txt, c.t*CPS)
    local y = 548
    if s.who then
      text(A.fName, s.who..(s.off and '  (voz)' or ''), W/2-470, y-34, 940, 'left', 0.95, 0.74, 0.36)
      text(s.off and A.fText or A.fSay, shown, W/2-470, y, 940, 'left', 1, 0.95, 0.86)
    else
      text(A.fText, shown, W/2-470, y-14, 940, 'center', 0.86, 0.84, 0.9)
    end
    if c.t*CPS >= #s.txt then
      local bx, by = W/2+486, 668 + sin(t*5)*3
      lg.setColor(1, 0.86, 0.5, 0.9); lg.polygon('fill', bx-8, by-6, bx+8, by-6, bx, by+6)
    end
  end
  -- cómo saltar la escena
  local sk = ui.mode == 'touch' and 'Saltar  »' or (ui.mode == 'pad' and 'Start: saltar' or 'Esc: saltar')
  if ui.mode == 'touch' then lg.setColor(0.03, 0.01, 0.06, 0.5); lg.rectangle('fill', W-176-(ui.safeR or 0), 14, 156, 40, 8, 8) end
  text(A.fSmall, sk, W-176-(ui.safeR or 0), 22, 156, 'center', 1, 0.93, 0.82, 0.7)
end

return E
