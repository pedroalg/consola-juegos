-- Capítulo 15: El acueducto. Guion, sucesos y dibujo propio sobre acueducto.lua. Pintado en la 2.82 (borrador en la 2.71).
-- La misma noche del Ingenio, amaneciendo: tienen los recibos firmados por don Fadrique y Segovia ha cerrado las puertas. Coherencia:
-- Nuño ha muerto en el Ingenio; el capitán de la guardia cumple órdenes, no conoce los papeles, y no muere.
-- Mecánica nueva: los contrapesos (L.lifts): de un tajo a la soga la plataforma sube de golpe y vuelve despacio.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local B = require 'borrador'
local P = require 'solturaP'
local SA = require 'salas'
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
local POSTS = {{640, F}, {1900, F}, {3060, F}, {3800, F}, {6000, -280}, {7250, TOP}, {8560, TOP}, {11400, TOP}, {13350, TOP}, {15450, TOP}}

C.triggers = {
  {id='salida', x0=60, x1=420, y0=F-10, y1=F+10, fn=function(G, E)
    E.say{{U, 'Han cerrado todas las puertas.'}, {M, 'Esa no.'}, {U, 'Eso no es una puerta. ¡Es un acueducto!'}, {M, 'Y pasa por encima de la muralla.'}}
    E.setGoal('Cruza el arrabal hasta el acueducto', {x=2650, y=F-60}, 'Acueducto')
  end},
  {id='reja', x0=2300, x1=3240, y0=F-10, y1=F+10, fn=function(G, E)
    if G.flags.torno then return end
    E.say{{U, 'La reja del barrio está echada. El torno está arriba, en el campanario.'}, {M, 'Pues por los tejados.'}}
    E.setGoal('Sube al campanario y abre la reja', {x=2770, y=-460}, 'Torno')
  end},
  {id='torre1', x0=2500, x1=2840, y0=-390, y1=-370, fn=function(G, E) if not G.flags.torno then E.setGoal('Dale al torno de la reja', {x=2800, y=-460}, 'Torno') end end},
  {id='pasada', x0=3460, x1=3600, y0=F-10, y1=F+10, fn=function(G, E) E.setGoal('Llega al acueducto', {x=3900, y=F-60}, 'Acueducto') end},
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
  {id='losas', x0=8340, x1=8960, y0=TOP-10, y1=TOP+10, say={{U, 'Si se caen las losas, hay andamios debajo.'}}},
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
  lever = function(G, E, lv)
    if lv.lift then liftOn(G, lv); return end
    S.play('lever', 0.8); S.play('gate', 0.7)
    for _, g in ipairs(G.L.solids) do if g.kind == 'gate' and g.lever == lv.id then G.peek = {x=g.x + 20, y=g.y + 120, gates={g}, t=0} end end
    E.note('La reja del barrio está abierta. La maroma del campanario baja hasta el otro lado.', 6)
    E.setGoal('Cruza la reja del barrio', {x=3330, y=F-60}, 'Reja')
  end,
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
  for _, f in ipairs(G.L.frascos) do f.got = false end
  C.wp, C.bt = 1, {}
end
function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  B.dress(G, {guard={'mosquetero', 'librea', false}, halberd={'valon2', false}})
  L.killY = pcx > 6690 and pcx < 18560 and 250 or 1200           -- arriba no hay que caer hasta el fondo
  if C.arena and pcx < 17900 then H.scene(C.boss == 2 and 'esgrima' or 'asedio', 'wind') elseif pcx > 18500 then H.scene('camino', 'wind')
  elseif pcx < 3400 then H.scene('emboscada', 'wind') elseif feet < -900 then H.scene('tejados', 'wind') else H.scene('ingenio', 'wind') end
  for _, f in ipairs(L.frascos) do
    if not f.got and abs(pcx - f.x) < 34 and abs(feet - f.y) < 70 then
      f.got = true; p.maxhp = p.maxhp + 1; p.hp = p.maxhp; S.play('check', 0.6, 0.8); S.play('coin', 0.4, 0.7); E.note('Un frasco escondido: una cruz más en este capítulo.', 4)
    end
  end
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
local TORRE = {{x=2740, y=-110, from=2590}, {x=2590, y=-245, from=2730}, {x=2700, y=-380, from=2590}, {x=2750, y=-380, hit='torno'}}
C.routes = {
  dentro = SA.join({{x=2600, y=F}, {x=2570, y=370, from=2665}, {x=2740, y=205, from=2610}, {x=2580, y=40, from=2730}}, TORRE, {{x=2590, y=-245, down=2590}, {x=2665, y=F, down=2665}, {x=3600, y=F}}),
  tejados = SA.join({{x=1120, y=F}, {x=1260, y=416, from=1120}, {x=1450, y=270, from=1300}, {x=1760, y=130, from=1600}, {x=2040, y=40, from=1860}, {x=2400, y=40}, {x=2580, y=40}}, TORRE, {{x=3920, y=F, tiro=true}}),
}
function C.bot(G, I)
  local p, L = G.p, G.L
  if p.dead then return false end
  local cx, feet = p.x + p.w/2, p.y + p.h
  if C.fin or C.boss == 1 then I.mx = 0; return true end
  local R = C.routes[os.getenv('RUTA') or 'dentro']       -- el campanario: por dentro o por los tejados
  if C.wp <= #R and cx < 3700 then return SA.bot(C, G, I, R) end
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
-- los arcos pintados (hoja «arcos»): vanos de eje a eje de pilar, en pisos de PISO de alto desde lo alto (y) hasta abajo
local PISO = 880
local BAYS = {'ab1', 'ab2', 'ab3'}
local function arches(x0, x1, y, bottom, m, dim)
  local v, T = K.view, K.tb
  local n = max(1, floor((x1 - x0)/300 + 0.5)); local bw = (x1 - x0)/n
  local ya, piso = y, 0
  while ya < bottom and ya < v.y1 + 40 do
    if ya + PISO > v.y0 - 20 then
      for k = max(0, floor((v.x0 - x0)/bw)), min(n - 1, floor((v.x1 - x0)/bw)) do T.spr(BAYS[(k + piso) % 3 + 1], x0 + (k + 0.5)*bw, ya, bw + 0.7, PISO, 0.5, 0, 0, 1, m) end
      if piso > 0 then lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', x0, ya + 74, x1 - x0, 5) end
    end
    ya = ya + PISO - 6; piso = piso + 1
  end
end
-- pilar suelto, con su remate roto si va al aire
local function pier(x, w, y0, y1, m, roto)
  local v, T = K.view, K.tb
  if x + w < v.x0 - 60 or x - 60 > v.x1 then return end
  local h = w*5.2
  if roto then T.spr('brokenpier', x + w/2, y0 + 8, w*1.06, nil, 0.5, 1, 0, 1, m) end
  for y = y0, y1, h - 4 do if y < v.y1 and y + h > v.y0 then T.spr('apier', x + w/2, y, w, h, 0.5, 0, 0, 1, m) end end
end
local function poste(x, y0, y1, w, m) for y = y0, y1 - 1, 150 do K.tb.spr('mastseg', x, y, w, min(152, y1 - y), 0.5, 0, 0, 1, m or 0.75) end end
function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function D(name, x, y, w, h, m) if x + 400 > v.x0 and x - 400 < v.x1 then T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.8) end end
  local function on(a, b) return v.x1 > a and v.x0 < b end
  -- el arrabal: las casas, con su tejado, y el cielo de Segovia por encima
  if on(-400, 3700) and v.y1 > -200 then
    T.backdrop('fondo_arrabal', -400, 3660, F - 486, 640, 0.9)
    K.strip('tiles', max(-400, v.x0), F - 540, min(3660, v.x1) - max(-400, v.x0), 64, 0.5, max(-400, v.x0)); lg.setColor(0.8, 0.86, 0.95, 0.4); lg.rectangle('fill', -400, F - 541, 4060, 5)
  end
  -- el campanario por dentro
  if on(2440, 2900) then
    lg.setColor(1, 1, 1); T.tall('fondo_almenara', 2490, 2850, -380, 380 + F, 0.95)
    lg.setColor(0.02, 0.02, 0.05, 0.35); lg.rectangle('fill', 2490, -660, 350, 280)
    T.spr('bell', 2590, -600, nil, 96, 0.5, 0, 0.03*sin(t*1.2), 1, 0.8)
    for _, x in ipairs{2480, 2860} do pier(x - 18, 36, -660, -390, 0.8) end
  end
  if on(3640, 7000) and v.y1 > TOP - 100 then arches(3660, 6970, TOP + 20, 1300, 0.46) end
  -- ruinas de un piso más alto: de ahí salen la cornisa y los hierros
  for _, q in ipairs{{10560, 84, TOP - 330}, {11060, 84, TOP - 360}, {10810, 84, TOP - 300}, {12030, 78, TOP - 330}, {12370, 78, TOP - 300}, {12710, 78, TOP - 350}} do pier(q[1], q[2], q[3], 1300, 0.62, true) end
  if on(10500, 11200) then for k = 0, 1 do T.spr('aband', 10540 + 155 + k*310, TOP - 300, 312, 96, 0.5, 0, 0, 1, 0.62) end end
  D('acbrazier', 420, F + 4, nil, 96, 0.9); D('icetrough', 980, F + 6, 150, nil, 0.85); D('snowdrift', 1620, F + 6, 130, nil, 0.8); D('chevaux', 2120, F + 6, 170, nil, 0.85); D('snowdrift', 2380, F + 6, 110, nil, 0.8)
  D('chevaux', 3120, F + 6, 150, nil, 0.85); D('ashlars', 3520, F + 5, 170, nil, 0.8); D('acbrazier', 3700, F + 4, nil, 96, 0.9)
  D('acrane', 3900, F + 6, nil, 330, 0.75); D('ashlars', 4440, F + 5, 200, nil, 0.7); D('mortar', 4700, F + 5, 130, nil, 0.75); D('sled', 5000, F + 6, 210, nil, 0.75); D('canvas', 5350, F + 5, 130, nil, 0.75); D('ashlars', 5700, F + 5, 230, nil, 0.7); D('sawhorse', 6050, F + 5, 130, nil, 0.75)
  D('mortar', 4560, 122, 110, nil, 0.85); D('canvas', 5300, -278, 110, nil, 0.85); D('ashlars', 5620, -278, 150, nil, 0.85)
  D('acrane', 7220, TOP + 4, nil, 250, 0.9); D('ashlars', 7880, TOP + 3, 150, nil, 0.9); D('snowdrift', 8700, TOP + 5, 120, nil, 0.9); D('sled', 9880, TOP + 4, 170, nil, 0.9); D('mortar', 11760, TOP + 3, 120, nil, 0.9); D('canvas', 13300, TOP + 3, 120, nil, 0.9); D('brokenpier', 13880, TOP + 4, 120, nil, 0.9)
  D('ashlars', 14330, -497, 200, nil, 0.9); D('sawhorse', 14900, -497, 130, nil, 0.9); D('mortar', 9150, TOP + 332, 110, nil, 0.85); D('canvas', 9600, TOP + 332, 110, nil, 0.85)
  D('snowdrift', 16250, TOP + 5, 130, nil, 0.9); D('acrane', 16700, TOP + 4, nil, 270, 0.85); D('ashlars', 17420, TOP + 3, 160, nil, 0.9); D('acbrazier', 15720, TOP + 3, nil, 92, 0.95)
  if on(18700, 20800) then D('oak', 19700, F + 6, nil, 420, 0.75); D('snowdrift', 19150, F + 6, 130); D('mules', 20050, F + 6, nil, 150); D('snowdrift', 20350, F + 6, 140); D('milestone', 19400, F + 5, nil, 80) end
  for _, b in ipairs{{420, F}, {3700, F}, {15720, TOP}} do if on(b[1] - 200, b[1] + 200) then glow(A, b[1], b[2] - 66, 170, 0.34 + 0.06*sin(t*8 + b[1])) end end
end
function C.draw(G, E, t, A, x0, x1)
  local T, v = K.tb, K.view
  local function on(a, b) return b > x0 - 80 and a < x1 + 80 end
  local L = G.L
  -- un tornapunta o dos sogas para cada tabla; los aleros, teja y nieve
  for _, s in ipairs(L.solids) do
    if on(s.x, s.x + s.w) and s.kind == 'none' then
      local cx = s.x + s.w/2
      if s.canal then arches(s.x, s.x + s.w, s.y - 2, 1300, 1)
      elseif s.pilar then pier(s.x, s.w, s.y, s.y + s.h - 4, 1); T.spr('so_cornice', cx, s.y + s.h - 4, s.w + 26, 24, 0.5, 0.5); T.spr('so_cornice', cx, s.y + 6, s.w + 26, 24, 0.5, 0.5)
      elseif s.muro then
        K.fill('stone', s.x, s.y, s.w, s.h, {0.56, 0.52, 0.47}, 0.52, 0, 0, 256); lg.setColor(0, 0, 0, 0.28); lg.rectangle('fill', s.x + s.w - 10, s.y, 10, s.h)
        if s.tejado then K.strip('tiles', s.x - 16, s.y - 26, s.w + 32, 50, 0.55, s.x); T.spr('snowdrift', cx, s.y - 20, 200, 26, 0.5, 1, 0, 1, 0.9) else K.strip('coping', s.x - 5, s.y - 3, s.w + 10, 20, 0.9, s.x) end
      elseif s.torreon then                             -- cuerpo de guardia: dos pilares, el dintel y el muro
        for _, x in ipairs{s.x - 4, s.x + s.w - 30} do T.spr('apier', x + 17, s.y + s.h - 6, 34, 128, 0.5, 0, 0, 1, 0.7) end
        K.fill('stone', s.x, s.y, s.w, s.h, {0.6, 0.56, 0.5}, 0.6, 0, 0, 256); lg.setColor(0, 0, 0, 0.25); lg.rectangle('fill', s.x + s.w - 14, s.y, 14, s.h); lg.rectangle('fill', s.x, s.y + s.h - 12, s.w, 12)
        T.spr('so_cornice', cx, s.y + s.h - 8, s.w + 30, 30, 0.5, 0.5); K.strip('coping', s.x - 8, s.y - 4, s.w + 16, 24, 1, s.x)
        for y = s.y + s.h - 170, s.y + 60, -260 do lg.setColor(0.03, 0.03, 0.05); lg.rectangle('fill', cx - 7, y, 14, 70, 6, 6) end
      elseif s.carro then T.spr('cart', cx, s.y + s.h + 4, s.w + 110, s.h - 4, 0.5, 1); K.strip('plank', s.x, s.y, s.w, 16, 1, s.x % 90)
      elseif s.alero then
        for _, x in ipairs{s.x + 16, s.x + s.w - 16} do poste(x, s.y + 18, F, 15, 0.7) end
        K.strip('tiles', s.x - 8, s.y - 8, s.w + 16, 44, 0.62, s.x); lg.setColor(0.8, 0.86, 0.95, 0.7); for x = s.x, s.x + s.w - 30, 38 do lg.ellipse('fill', x + 18, s.y - 2, 22, 4 + sin(x)*1.5) end
      elseif s.tabla then
        K.strip('plank', s.x, s.y, s.w, 16, 1, s.x % 90)
        local left = s.x < 2600 or s.x == 9570 and false; local a = left and s.x + 34 or s.x + s.w - 34
        if s.x < 3000 then T.spr('mastseg', a, s.y + 38, 12, 78, 0.5, 0.5, left and 0.95 or -0.95, 1, 0.75) else for _, x in ipairs{s.x + 12, s.x + s.w - 12} do poste(x, s.y + 14, s.y + 166, 13, 0.8) end end
      elseif s.anda then
        -- el andamio: bastidores atados con soga hasta la calle (arriba, colgado de sogas)
        local n = max(1, floor(s.w/220 + 0.5)); local w = s.w/n
        local fondo = s.y < -600 and s.y + 20 or F
        for k = 0, n - 1 do for y = s.y + 12, fondo - 20, 212 do if y < v.y1 and y + 220 > v.y0 then T.spr('scafframe', s.x + (k + 0.5)*w, y, w + 22, 220, 0.5, 0, 0, 1, 0.78) end end end
        if s.y < -600 then for k = 0, n do K.ropeLine(s.x + 8 + k*(s.w - 16)/n, s.y + 4, s.x + 8 + k*(s.w - 16)/n, TOP + 90, 5, 0.9) end end
        K.strip('plank', s.x, s.y, s.w, 18, 1, s.x % 90)
      elseif s.losa then
        if not s.gone then local ox, oy = 0, 0; if s.ct then ox = sin(t*70)*2.2; oy = (0.5 - s.ct)*10 end; T.spr('slab', cx + ox, s.y - 12 + oy, s.w + 16, 52, 0.5, 0) end
      elseif s.lift then
        K.strip('plank', s.x, s.y, s.w, 18, 1, 0); K.strip('jbeam', s.x - 4, s.y + 14, s.w + 8, 18, 0.8, 0)
      elseif s.beam then K.strip('jbeam', s.x - 34, s.y - 2, s.w + 68, 34, 0.95, 0)
      end
    end
  end
  -- la maroma de debajo de las losas: una viga corrida de donde cuelgan los andamios
  if on(8990, 9720) then K.strip('jbeam', 8996, TOP + 76, 720, 30, 0.8, 0) end
  for _, lv in ipairs(L.levers) do if lv.id == 'torno' and on(lv.x, lv.x) then T.spr('windlass', lv.x, lv.y + 52, nil, 96, 0.5, 1) end end
  for _, f in ipairs(L.frascos) do if not f.got and on(f.x, f.x) then glow(A, f.x, f.y - 30, 60, 0.35 + 0.12*sin(t*3), 1, 0.4, 0.3); T.spr('flask', f.x, f.y - 8 + 3*sin(t*2.4), nil, 44, 0.5, 1) end end
  -- contrapesos: dos guías, la soga que se corta y el peso que baja cuando la tabla sube
  for _, l in ipairs(L.lifts) do
    local s = l.s
    if on(s.x - 100, s.x + 260) then
      local top = l.y0 - l.H - 330
      poste(s.x - 10, top, l.y0 + 16, 20, 0.9); poste(s.x + s.w + 10, top, l.y0 + 16, 20, 0.9)
      K.strip('jbeam', s.x - 44, top - 18, s.w + 88, 32, 0.9, 0)
      for _, x in ipairs{s.x + 30, s.x + s.w - 6} do T.spr('pulleyw', x, top + 2, nil, 74, 0.5, 0) end
      K.ropeLine(s.x + 6, s.y + 4, s.x + 24, s.y - 120, 5, 0.9); K.ropeLine(s.x + s.w - 6, s.y + 4, s.x + 24, s.y - 120, 5, 0.9); K.ropeLine(s.x + 24, s.y - 120, s.x + 30, top + 44, 5, 0.9)
      local wy = top + 100 + (l.k or 0)*l.H
      K.ropeLine(s.x + s.w - 6, top + 44, s.x + s.w - 6, wy, 5, 0.9)
      T.spr('stonenet', s.x + s.w - 6, wy - 8, 96, nil, 0.5, 0)
      if not l.t then K.ropeLine(s.x + 85, l.y0 - 4, s.x + 85, l.y0 - 96, 7, 1); T.spr('so_ring', s.x + 85, l.y0 - 98, 24, nil, 0.5, 0.5); glow(A, s.x + 85, l.y0 - 50, 60 + 8*sin(t*4), 0.45) end
    end
  end
  if on(3900, 3940) then poste(3920, 190, F, 24, 0.9) end
  P.draw(G, x0, x1)
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
