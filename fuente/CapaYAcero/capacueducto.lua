-- Capítulo 15: El acueducto. Guion, sucesos y dibujo propio sobre acueducto.lua. BORRADOR EN GRIS (2.71).
-- La misma noche del Ingenio, amaneciendo: tienen los recibos firmados por don Fadrique y Segovia ha cerrado las puertas. Coherencia:
-- Nuño ha muerto en el Ingenio; el capitán de la guardia cumple órdenes, no conoce los papeles, y no muere.
-- Mecánica nueva: los contrapesos (L.lifts): de un tajo a la soga la plataforma sube de golpe y vuelve despacio.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local B = require 'borrador'
local P = require 'solturaP'
local C = {}
local lg = love.graphics
local abs, min, max, floor, sin, sqrt = math.abs, math.min, math.max, math.floor, math.sin, math.sqrt
local M, U, CG, GU = 'MONTIEL', 'LA URRACA', 'CAPITÁN', 'GUARDIA'
local say = H.say
local TOP, F = -1060, 520

C.names = {}
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO DECIMOQUINTO', title='El acueducto', place='Segovia, noviembre', goal='salir de Segovia con los recibos',
      text='Lo que sabes: tienes los recibos firmados por don Fadrique, marqués de Valdehierro. Con ellos te creerán en Madrid. Pero ha ardido el Ingenio, suenan las campanas y han cerrado las puertas de la ciudad. Solo queda un camino sin puerta: por encima del acueducto.'}},
  },
  final = {
    say(U, 'No vuelvas a pedirme que mire abajo.'),
    say(M, 'Ya está. Estamos fuera.'),
    say(U, '¿Y los recibos?'),
    say(M, 'Secos y enteros. Todos con su firma.'),
    say(U, 'Pues a Madrid, capitán. A cobrarlos.'),
    {snd={'bell', 0.8}, title='Capítulo 16', sub='La cuenta de don Fadrique'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.5) end},
  },
}
function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == CG then return C.capi end
end

local LO = {id='ac_lo', x0=15560, x1=17560, y=TOP, gap=1.6, delay=1, waves={
  {{kind='guard', x=16700}, {kind='guard', x=16950}, {kind='halberd', x=17200}},
  {{kind='halberd', x=16900}, {kind='guard', x=17150}, {kind='guard', x=17350}, {kind='guard', x=15650, up=420}},
  {{kind='halberd', x=15650, up=420}, {kind='halberd', x=17200}, {kind='guard', x=17350}, {kind='guard', x=17000}},
}}
local POSTS = {{640, F}, {3800, F}, {6000, -280}, {7250, TOP}, {8560, TOP}, {11400, TOP}, {13350, TOP}, {15450, TOP}}

C.triggers = {
  {id='salida', x0=60, x1=420, y0=F-10, y1=F+10, fn=function(G, E)
    E.say{{U, 'Han cerrado todas las puertas.'}, {M, 'Esa no.'}, {U, 'Eso no es una puerta. ¡Es un acueducto!'}, {M, 'Y pasa por encima de la muralla.'}}
    E.setGoal('Cruza el arrabal hasta el acueducto', {x=1620, y=F-60}, 'Acueducto')
  end},
  {id='calle2', x0=1880, x1=2300, y0=F-10, y1=F+10, fn=function(G, E) E.setGoal('Cruza el arrabal hasta el acueducto', {x=3800, y=F-60}, 'Acueducto') end},
  {id='arcos', x0=3420, x1=3980, y0=F-10, y1=F+10, fn=function(G, E)
    E.q = {}; E.say{{U, 'Lo están arreglando. Mira esas tablas: suben piedra con contrapesos.'}, {M, 'Pues hoy suben gente.'}}
    E.setGoal('Súbete a la tabla y corta la soga', {x=4125, y=F-90}, 'Contrapeso')
  end},
  {id='anda1', x0=4260, x1=4700, y0=-60, y1=130, fn=function(G, E) E.setGoal('Sigue subiendo', {x=4815, y=60}, 'Contrapeso') end},
  {id='anda2', x0=4940, x1=5400, y0=-290, y1=-270, fn=function(G, E) E.setGoal('Llega a lo alto', {x=6130, y=-460}, 'Pilares') end},
  {id='torre', x0=6240, x1=6690, y0=-900, y1=-690, fn=function(G, E) E.setGoal('Un contrapeso más', {x=6785, y=-760}, 'Contrapeso') end},
  {id='alto', x0=6980, x1=7400, y0=TOP-10, y1=TOP+10, fn=function(G, E)
    E.q = {}; E.say{{U, 'No miro abajo. No miro abajo.'}, {M, 'Mira al frente.'}, {GU, '¡Están arriba! ¡Subid!'}}
    E.setGoal('Cruza por encima de la ciudad', {x=10100, y=TOP-60}, 'Muralla')
  end},
  {id='reja4', x0=10280, x1=10490, y0=TOP-10, y1=TOP+10, fn=function(G, E) E.setGoal('Cruza por encima de la ciudad', {x=13900, y=TOP-60}, 'Muralla') end},
  {id='hundido', x0=13100, x1=13900, y0=TOP-10, y1=TOP+10, say={{U, 'Aquí falta medio acueducto.'}, {M, 'Bajamos y volvemos a subir.'}}},
  {id='abajo', x0=14160, x1=14600, y0=-510, y1=-490, fn=function(G, E) E.setGoal('Vuelve a subir con el contrapeso', {x=15225, y=-560}, 'Contrapeso') end},
  {id='explanada', x0=15700, x1=16300, y0=TOP-10, y1=TOP+10, fn=function(G, E)
    C.arena = true; E.q = {}
    E.say{{CG, '¡Dadme esos papeles y os dejo vivir!'}, {M, 'Subid vos a por ellos.'}}
    E.setGoal('Defiende los recibos')
    LO.onEnd = function() C.boss = 1; C.bossT = 1.2 end
    B.start(C, LO)
  end},
  {id='fuera', x0=18950, x1=20400, y0=F-10, y1=F+10, fn=function(G, E) C.fin = 0; E.q = {}; E.setGoal(nil) end},
}

---------------------------------------------------------------- contrapesos: sube en 1,1 s, espera y baja en 3 s
local UP, STAY, DOWN = 1.1, 2.6, 3
local function liftOn(G, lv)
  for _, l in ipairs(G.L.lifts) do if l.id == lv.id then l.t = 0; S.play('gate', 0.8, 1.3); S.play('rope', 0.8); G.flagT[lv.id] = UP + STAY + DOWN + 0.2 end end
end
C.on = {
  lever = function(G, E, lv) if lv.lift then liftOn(G, lv) end end,
  lesson = function(G, E, e) if E.once('leccion') then E.note('Al capitán solo se le hiere tras pararle la espada', 5) end end,
  down = function(G, E, e)
    if e == C.capi then
      C.boss = 3; G.flags.ac_fin = true; E.q = {}
      E.say{{CG, 'Basta. Pasad.'}, {CG, 'Yo solo cumplo órdenes del marqués.'}, {M, 'Yo también las cumplí. Me costó cuarenta y tres hombres.'}}
      E.setGoal('Baja por la maroma, fuera de la muralla', {x=17900, y=TOP-70}, 'Maroma')
    end
  end,
  respawn = function(G, E)
    B.retry(C, G)
    if C.capi and C.boss == 2 then C.capi.hp = max(C.capi.hp, 6) end
    for _, l in ipairs(G.L.lifts) do l.t = nil; l.s.by = l.y0; G.flags[l.id] = nil; G.flagT[l.id] = nil end
  end,
  door = function() return true end,
}
C.allNames = H.allNames
function C.setup(G, E)
  E.goal = nil
  C.urraca = E.npc('urraca', 640, F, 'idle', -1)
  C.lance, C.boss, C.bossT, C.capi, C.arena, C.fin, C.post = nil, nil, 0, nil, false, nil, 1
  for _, l in ipairs(G.L.lifts) do l.t = nil; l.s.by = l.y0 end
end
function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  B.dress(G, {guard={'mosquetero', 'librea', false}, halberd={'valon2', false}})
  L.killY = pcx > 6690 and pcx < 18560 and 250 or 1200           -- arriba no hay que caer hasta el fondo
  if C.arena and pcx < 17900 then H.scene(C.boss == 2 and 'esgrima' or 'asedio', 'wind') elseif pcx > 18500 then H.scene('camino', 'wind')
  elseif pcx < 3400 then H.scene('emboscada', 'wind') elseif feet < -900 then H.scene('tejados', 'wind') else H.scene('ingenio', 'wind') end
  for _, l in ipairs(L.lifts) do
    local k = 0
    if l.t then
      l.t = l.t + dt
      if l.t < UP then k = l.t/UP; k = 1 - (1 - k)*(1 - k)
      elseif l.t < UP + STAY then if l.t - dt < UP then S.play('thud', 0.6, 0.9); G.shake = max(G.shake or 0, 5) end; k = 1
      else k = 1 - (l.t - UP - STAY)/DOWN; if k <= 0 then k = 0; l.t = nil end end
    end
    l.k = k; l.s.by = l.y0 - l.H*k
  end
  if not C.fin and pcx < 17800 then H.posts(C, G, POSTS) end
  if p.ground and feet > 500 and pcx > 4700 and pcx < 6240 and E.once('caido') then E.note('Vuelve al primer contrapeso para subir', 5); E.setGoal('Súbete a la tabla y corta la soga', {x=4125, y=F-90}, 'Contrapeso') end
  if C.boss == 1 then
    C.bossT = C.bossT - dt
    if C.bossT <= 0 and not E.line and not E.q[1] and not p.dead then
      C.boss = 2
      local e = G.addEnemy{x=17480, y=TOP, kind='elite', sub='capguardia', skin='mosquetero', hp=11, gmax=6, sc=1.05, nokill=true, minX=15560, maxX=17560}
      e.state = 'chase'; e.alert = 0.8; e.cool = 1.4; e.hunt = true; C.capi = e
      E.say{{CG, 'Apartaos. Este es mío.'}}
      E.setGoal('Bátete con el capitán: solo se le hiere tras pararle')
    end
  end
  if C.fin and p.ground and not E.line and not E.q[1] then
    C.fin = C.fin + dt
    if C.fin > 0.4 and C.urraca.x < 18800 then H.put(C.urraca, pcx + 110, F, -1); p.face = 1 end
    if C.fin > 1.1 then C.fin = nil; E.play('final') end
  end
  B.step(C, G, E, dt)
end

---------------------------------------------------------------- autómata
C.free = {{10380, 11240, -1700, -900}, {11800, 13160, -1700, -900}, {17700, 19000, -1300, 500}}
function C.bot(G, I)
  local p, L = G.p, G.L
  if p.dead then return false end
  local cx, feet = p.x + p.w/2, p.y + p.h
  if C.fin or C.boss == 1 then I.mx = 0; return true end
  if C.boss == 2 and C.capi and C.capi.state ~= 'kneel' then
    if H.hunt(G, I, function(e) return e == C.capi end) then return true end
    return false
  end
  if C.lance then return B.bot(C, G, I) end
  if feet > 140 and cx > 4190 and cx < 6240 and not (p.support and p.support.lift) then I.mx = -1; I.jump = false; if cx < 4290 and p.ground then I.jump = true; I.jumpP = true end; return true end   -- caído de los andamios: vuelta al primer contrapeso
  -- los contrapesos
  for _, l in ipairs(L.lifts) do
    local s = l.s
    if p.support == s and p.ground then
      if l.t then
        if s.y < l.y0 - l.H + 12 then I.mx = 1; I.jump = true; if G.t % 0.3 < 0.02 then I.jumpP = true end else I.mx = cx < s.x + 80 and 1 or (cx > s.x + 110 and -1 or 0) end
      elseif cx < s.x + 45 then I.mx = 1 elseif cx > s.x + 125 then I.mx = -1 else I.mx = 0; p.face = cx < s.x + 85 and 1 or -1; if G.t % 0.4 < 0.02 then I.atkP = true end end
      return true
    elseif p.ground and cx > s.x - 260 and cx < s.x + 10 and abs(feet - l.y0) < 40 then
      local near = false
      for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and abs(e.x - p.x) < 170 and abs(e.y - p.y) < 60 then near = true end end
      if not near then
        if l.t then I.mx = 0 else I.mx = 1; if cx > s.x - 60 then I.jump = true; I.jumpP = true end end
        return true
      end
    elseif not p.ground and cx > s.x - 90 and cx < s.x + 170 and feet < l.y0 + 10 and not l.t and feet > l.y0 - 200 then I.mx = cx < s.x + 60 and 1 or (cx > s.x + 110 and -1 or 0); I.jump = false; return true
    end
  end
  -- el tapiz
  if cx > 13900 and cx < 14160 and feet < -560 and not p.tap then I.mx = cx < 14060 and 1 or 0; I.jump = false; return true end
  -- el viento: esperar en el borde
  local w = L.wind
  if p.ground and p.support and ((cx > 7900 and cx < 9720) or (cx > 11800 and cx < 11910)) and (abs(G.windNow or 0) > 0.05 or G.windWarn or G.t % w.period > w.period - w.dur - 1.6) and not p.support.crumble and not p.support.beam and cx > p.support.x + p.support.w - 80 then I.mx = 0; return true end
  if p.support and p.support.beam then I.mx = 1; return true end
  return B.bot(C, G, I)
end

---------------------------------------------------------------- dibujo propio
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end
-- dos pisos de arcos de sillería desde lo alto (y) hasta la calle
local BAY, PW = 300, 84
local function arches(x0, x1, y, bottom, c, m)
  local v = K.view
  local function rect(x, ya, w, h) if h > 0 then K.fill('stone', x, ya, w, h, c, m, 0, 0, 256) end end
  local function row(ya, yb, r)                          -- un piso: enjutas con su arco y pilares hasta yb
    for k = floor((max(x0, v.x0) - x0)/BAY), floor((min(x1, v.x1) - x0)/BAY) do
      local bx = x0 + k*BAY
      local pw = min(PW, x1 - bx)
      if pw > 0 then
        rect(bx, ya, pw, yb - ya)
        lg.setColor(0, 0, 0, 0.22); lg.rectangle('fill', bx + pw - 12, ya, 12, yb - ya)
      end
      local span = BAY - PW
      if bx + BAY <= x1 + 1 then
        for i = 0, 17 do
          local w = span/18
          local u = ((i + 0.5)/18)*2 - 1
          rect(bx + PW + i*w, ya, w + 0.5, r - (span/2)*sqrt(max(0, 1 - u*u)) + 34)
        end
      end
    end
    rect(x0, ya, x1 - x0, 26)
  end
  row(y, y + 620, 108)
  if y + 620 < bottom then
    lg.setColor(1, 1, 1); rect(x0 - 10, y + 600, x1 - x0 + 20, 26)
    lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', x0 - 10, y + 626, x1 - x0 + 20, 8)
    row(y + 626, bottom, 108)
  end
end
function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function D(name, x, y, w, h, m) if x + 400 > v.x0 and x - 400 < v.x1 then T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.8) end end
  local function on(a, b) return v.x1 > a and v.x0 < b end
  if on(-100, 3700) then T.backdrop('fondo_soportales', -300, 3660, -60, 600, 0.8, 220) end
  local dim = {0.42, 0.37, 0.32}
  if on(3640, 7000) and v.y1 > TOP - 100 then arches(3640, 6970, TOP, F, dim, 0.62) end
  -- ruinas de un piso más alto: de ahí salen la cornisa y los hierros
  local function pil(x, w, y0) if on(x - 60, x + w + 60) then K.fill('stone', x, y0, w, 1300 - y0, dim, 0.7, 0, 0, 256); lg.setColor(0, 0, 0, 0.28); lg.rectangle('fill', x + w - 12, y0, 12, 1300 - y0); K.fill('stone', x - 10, y0 - 16, w + 20, 18, dim, 0.95, 0, 0, 256) end end
  pil(10560, 80, TOP - 330); pil(11060, 80, TOP - 360); pil(10810, 80, TOP - 300)
  if on(10500, 11200) then K.fill('stone', 10540, TOP - 300, 620, 96, dim, 0.7, 0, 0, 256) end
  pil(12030, 74, TOP - 330); pil(12370, 74, TOP - 300); pil(12710, 74, TOP - 350)
  D('stall1', 620, F + 6, nil, 190, 0.7); D('xcart', 1180, F + 6, 190); D('stall3', 2150, F + 6, nil, 190, 0.7); D('sacks', 2500, F + 6, 120); D('chestnuts', 2760, F + 6, nil, 120); D('stall2', 3560, F + 6, nil, 190, 0.7)
  D('winch', 3880, F + 6, 150); D('crates3', 4420, F + 6, nil, 150, 0.6); D('rubble', 4980, F + 6, 220, nil, 0.7); D('xcart', 5500, F + 6, 190, nil, 0.7); D('rubble', 6050, F + 6, 220, nil, 0.7)
  D('winch', 7180, TOP + 4, 130); D('crates3', 7900, TOP + 4, nil, 120, 0.75); D('snowbush', 8700, TOP + 6, 120); D('winch', 11820, TOP + 4, 130); D('rubble', 13920, TOP + 6, 170)
  D('rubble', 14330, -494, 200); D('winch', 15040, -496, 130); D('snowbush', 16250, TOP + 6, 130); D('crates3', 17450, TOP + 4, nil, 130, 0.75)
  if on(18700, 20800) then D('oak', 19700, F + 6, nil, 420, 0.75); D('snowbush', 19150, F + 6, 130); D('mules', 20050, F + 6, nil, 150); D('snowbush', 20350, F + 6, -140) end
end
function C.draw(G, E, t, A, x0, x1)
  local T, v = K.tb, K.view
  local function on(a, b) return b > x0 - 80 and a < x1 + 80 end
  local lit = {0.6, 0.53, 0.44}
  for _, s in ipairs(G.L.solids) do
    if on(s.x, s.x + s.w) then
      if s.canal then
        arches(s.x + 6, s.x + s.w - 6, s.y + s.h, 1300, lit, 0.62)
      elseif s.pilar then
        K.fill('stone', s.x, s.y, s.w, s.h, lit, 0.8, 0, 0, 256)
        lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', s.x + s.w - 14, s.y, 14, s.h)
        T.spr('so_cornice', s.x + s.w/2, s.y + s.h - 6, s.w + 26, 26, 0.5, 0.5); T.spr('so_cornice', s.x + s.w/2, s.y + 6, s.w + 26, 26, 0.5, 0.5)
      elseif s.anda then
        -- el andamio: pies derechos y riostras hasta la calle
        for k = 0, floor(s.w/220) do
          local px = s.x + 14 + k*(s.w - 28)/max(1, floor(s.w/220))
          K.fill('wood', px - 6, s.y + 14, 12, F - s.y - 14, {0.36, 0.25, 0.16}, 0.8, px, 0, 160)
        end
        for y = s.y + 200, F - 60, 200 do K.fill('wood', s.x, y, s.w, 9, {0.36, 0.25, 0.16}, 0.7, 0, y, 160) end
      elseif s.beam then T.spr('charbeam', s.x + s.w/2, s.y - 6, s.w + 60, 40, 0.5, 0)
      end
    end
  end
  -- contrapesos: dos guías, la soga que se corta y el peso que baja cuando la tabla sube
  for _, l in ipairs(G.L.lifts) do
    local s = l.s
    if on(s.x - 100, s.x + 260) then
      local top = l.y0 - l.H - 330
      local wood = {0.36, 0.25, 0.16}
      K.fill('wood', s.x - 16, top, 12, l.y0 - top + 16, wood, 0.85, 0, 0, 160); K.fill('wood', s.x + s.w + 4, top, 12, l.y0 - top + 16, wood, 0.85, 0, 0, 160)
      K.fill('wood', s.x - 40, top - 12, s.w + 80, 18, wood, 1, 0, 0, 160)
      T.spr('wheel', s.x + 30, top + 22, 54, 54, 0.5, 0.5, 1, 1); T.spr('wheel', s.x + s.w - 6, top + 22, 54, 54, 0.5, 0.5, 1, 1)
      K.ropeLine(s.x + 6, s.y + 4, s.x + 24, s.y - 120, 5, 0.9); K.ropeLine(s.x + s.w - 6, s.y + 4, s.x + 24, s.y - 120, 5, 0.9); K.ropeLine(s.x + 24, s.y - 120, s.x + 30, top + 22, 5, 0.9)
      local wy = top + 90 + (l.k or 0)*l.H
      K.ropeLine(s.x + s.w - 6, top + 22, s.x + s.w - 6, wy, 5, 0.9)
      T.spr('cargonet', s.x + s.w - 6, wy - 8, 84, nil, 0.5, 0)
      if not l.t then K.ropeLine(s.x + 85, l.y0 - 4, s.x + 85, l.y0 - 96, 7, 1); T.spr('ring', s.x + 85, l.y0 - 98, 22, nil, 0.5, 0.5); glow(A, s.x + 85, l.y0 - 50, 60 + 8*sin(t*4), 0.45) end
    end
  end
  P.draw(G, x0, x1)
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
