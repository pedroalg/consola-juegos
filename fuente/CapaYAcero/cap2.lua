-- Capítulo 2: La Sirena Tuerta. Guion, disparadores y sucesos sobre taberna.lua (ver escena.lua).
-- Reglas del capítulo (Instrucciones del documento): Montiel NO lee el libro; Vela pregunta por la flota y Montiel
-- no le da importancia; los Cordero no mueren; no aparece Inés.
local S = require 'sfx'
local C = {}
local abs, min, max, sin, cos, floor = math.abs, math.min, math.max, math.sin, math.cos, math.floor
local rnd = math.random

local M, U, VE, BL, GI = 'MONTIEL', 'LA URRACA', 'VELA', 'BLAS', 'GIL'
local D = 2600        -- la sala está a la izquierda del origen (taberna.lua)
local FLAMES = {{-170, 60}, {560, 1010}, {1430, 1680}}      -- fuego en el suelo de la taberna: se salta
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c2_zarate', x=3390, y=-672, name='Lope de Zárate', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c2_olmedo', x=4445, y=1250, name='Hernando Olmedo', role='Furriel.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c2_roa', x=12450, y=1082, name='Baltasar Roa', role='Trompeta. Dieciséis años.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO SEGUNDO', title='La Sirena Tuerta', place='Madrid, Viernes Santo', goal='salir de aquí y averiguar dónde está la clave',
      text='Lo que sabes: alguien cobra la paga de tus soldados muertos. Lo prueba el libro, pero está escrito en clave. Te escondes en la taberna de Vela, tu viejo sargento. Quien quiere el libro ya sabe dónde estás.'}},
  },
  final = {
    say(U, '¿El Alcázar? Ahí vive el rey.'),
    say(M, 'Pues habrá que entrar de noche.'),
    {snd={'bell', 0.8}, title='Capítulo 3', sub='El Alcázar duerme'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == VE then return C.vela end
  if who == BL then return C.blas end
  if who == GI then return C.gil end
end

---------------------------------------------------------------- utilidades
local function solid(G, name) for _, s in ipairs(G.L.solids) do if s.name == name then return s end end end
local function zoneDead(z) return function(G) for _, e in ipairs(G.enemies) do if e.zone == z and e.state ~= 'dead' then return false end end return true end end
local function flag(id) return function(G) return G.flags[id] end end
local function quiet(E) return not E.line and not E.q[1] end
local THUG = {kind='guard', sub='thug', skin='thug'}
local CLUB = {kind='halberd', sub='club', skin='club', sc=1.06, hp=4}

-- entra un matón por una puerta: sale de la sombra y va a por ti
local function enter(G, d, x, y, zone, x0, x1)
  local e = G.addEnemy{x=x, y=y, kind=d.kind, sub=d.sub, skin=d.skin, sc=d.sc, hp=d.hp, zone=zone, minX=x0, maxX=x1}
  e.state = 'chase'; e.alert = 0.8; e.cool = 0.5; e.hunt = true
  S.play('land', 0.4, 0.8)
  return e
end

-- la Urraca hace de guía: espera en cada punto a que llegues (y a que se cumpla cond) y corre al siguiente
local GUIDE = {
  {x=3200, y=1300},
  {x=5030, y=1300, pts={{3370, 1300}, {3460, 1150, h=80}, {3560, 1300, h=30}, {3670, 1300}, {3765, 1110, h=90}, {3860, 1300, h=30},
    {4020, 1300}, {4110, 1150, h=80}, {4200, 1300, h=30}, {4370, 1300}, {4445, 1190, h=70}, {4520, 1300, h=30}}},
  {x=5540, y=1300, cond=function(G) return C.r and C.r[1].st == 'done' and solid(G, 'r1').gone end, say='No te separes del farol.'},
  {x=5900, y=1300, say='Guardias con linterna. También quieren el libro.'},
  {x=6420, y=1300, cond=zoneDead('lg1')},
  {x=6740, y=1300},
  {x=7430, y=1300, say='Una cisterna. La reja se abre desde arriba.'},
  {x=8300, y=1300, cond=flag('c0'), pts={{7650, 1000, h=150}, {7860, 1300, h=30}}},
  {x=9560, y=1300, cond=function(G) return zoneDead('paso')(G) and C.r[4].st == 'done' and solid(G, 'r3').gone end},
  {x=10500, y=1300, cond=flag('emb_ok')},
  {x=10920, y=1300, cond=function(G) return zoneDead('lg2')(G) and solid(G, 'r2').gone and C.r[2].st == 'done' end, say='Cierra esa compuerta o no pasamos.'},
  {x=12080, y=1300, cond=flag('c1')},
  {x=12530, y=1300},
  {x=13070, y=1300, cond=flag('c2'), last=true},
}

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='vela1', x0=210-D, x1=700-D, y0=490, y1=510, say={
    {VE, 'Aquí no te busca nadie. ¿Qué traes en ese libro?'}, {M, 'No lo sé. Está escrito en clave.'},
    {VE, '¿Se sabe algo de la flota? Mi chico va en ella.'}}},
  {id='asalto', x0=860-D, x1=2000-D, y0=420, y1=510, fn=function(G, E)
    C.wave = 1; C.waveT = 0
    C.spawnQ = {{t=0.9, d=THUG}, {t=2.1, d=THUG}}
    E.q = {}; E.say(U, '¡Vienen por la calle! ¡Son muchos!')
    E.setGoal('Defiende la taberna')
    S.play('gate', 0.5, 1.4)
  end},
  {id='cocina', x0=-440, x1=200, y0=380, y1=510, say={{U, '¡Por la cocina! ¡Salta las llamas!'}}},
  {id='humo', x0=80, x1=300, y0=490, y1=510, say={{U, 'El humo está arriba. ¡Agáchate!'}}},
  {id='ventana', x0=440, x1=1200, y0=490, y1=510, fn=function(G, E)
    enter(G, THUG, 1130, 500, 'fuego', 1050, 1230); C.spawnQ2 = 1.3
    E.say(U, '¡Entran por la ventana!')
  end},
  {id='sube', x0=2140, x1=2400, y0=380, y1=510, fn=function(G, E) E.setGoal('Sube al altillo', {x=2900, y=-300}, 'Altillo') end},
  {id='altillo', x0=2770, x1=3300, y0=-250, y1=-230, fn=function(G, E)
    C.alt = 1
    enter(G, THUG, 3200, -240, 'alt', 2775, 3320); enter(G, THUG, 3300, -240, 'alt', 2775, 3320)
    E.say(U, '¡Más por arriba!')
    local v = C.vela
    v.x = 2250 - v.w/2; v.face = 1
  end},
  {id='emboscada', x0=9950, x1=10500, y0=1100, y1=1310, fn=function(G, E)
    C.emb = 1; C.q3 = {{t=0.5, d=THUG}, {t=1.6, d=THUG}}
    E.q = {}; E.say(U, '¡Es una trampa!')
    S.play('gate', 0.5, 1.4)
  end},
  {id='bodega', x0=3130, x1=5000, y0=1290, y1=1310, fn=function(G, E) E.setGoal('Sal por las minas del agua', {x=5120, y=1200}, 'Minas') end},
  {id='cordero', x0=13180, x1=13900, y0=1290, y1=1310, fn=function(G, E)
    C.fight = 'talk'
    E.q = {}; E.say{{BL, 'Venimos a por un libro…'}, {GI, '…y a por quien lo lleva.'}}
    E.setGoal('Vence a los Cordero')
  end},
  {id='plaza', x0=14430, y0=390, y1=410, fn=function(G, E) E.setGoal('Cruza la Plaza Mayor', {x=G.L.door.x, y=G.L.door.y-60}, 'Salida') end},
}

---------------------------------------------------------------- sucesos
local PAIRS = {{'Muérase voacé…', '…si es servido.'}, {'Esto no es…', '…nada personal.'}, {'A la de una…', '…y a la de dos.'}}

C.on = {
  -- lo que hay dentro de cada tinaja
  ['break'] = function(G, E, s)
    for _, c in ipairs(G.coins) do if c.jar == s.name then c.hidden = false end end
    if s.name == 'tablones' then E.setGoal(nil) end
  end,
  chain = function(G, E) if E.once('cadena') then E.note('La cadena es gruesa: hace falta el golpe fuerte', 4) end end,
  lever = function(G, E, lv)
    if lv.id == 'c0' then S.play('gate', 0.8, 0.8); E.note('La reja de la cisterna se abre', 3.5); return end
    S.play('gate', 0.8, 0.8); G.shake = max(G.shake, 8)
    E.note('La compuerta cae y la corriente amaina', 3.5)
  end,
  turno = function() end,
  twindown = function(G, E, e)
    local o = (e == C.blas) and C.gil or C.blas
    if o.state ~= 'kneel' then
      o.rage = true; o.order = nil; o.cool = 1.3; o.shout = '¡Hermano!'; o.shoutT = 1.3
      E.note('El que queda se enfurece: tres golpes seguidos', 4.5)
    else
      C.fight = 'done'; C.confess = true
      S.play('fanfare', 0.5)
      E.q = {}; E.setGoal(nil)
      E.say{{M, '¿Quién os paga?'}, {GI, 'Un escribiente del Alcázar. Paga bien y no da su nombre.'}, {BL, 'Allí guardan la clave de ese libro. Eso nos dijo.'}}
    end
  end,
  respawn = function(G, E, full)
    if C.front then C.front = min(C.front, G.p.x - 700) end
    if not full or not C.blas then return end
    for _, e in ipairs{C.blas, C.gil} do
      e.rage = nil; e.order = nil
      if C.fight == 'done' then e.state = 'kneel'; e.hp = 0 end
    end
    if C.fight == 'on' then C.tw = 2 end
  end,
  door = function(G, E)
    local u, p, dx = C.urraca, G.p, G.L.door.x
    u.hidden = false; u.path = nil; u.state = 'idle'; u.ground = true; u.vx, u.vy = 0, 0
    u.x = dx - 130 - u.w/2; u.y = G.L.door.y - u.h; u.face = 1
    p.x = dx + 6 - p.w/2; p.face = -1; p.vx = 0
    C.gi = nil
    E.setGoal(nil); return E.play('final')
  end,
}

---------------------------------------------------------------- vida del capítulo
function C.allNames(G, E, now)
  local p = G.p
  if p.maxhp < 6 then p.maxhp = 6; p.hp = 6 end
  if now then S.play('fanfare', 0.4, 1.2); E.note('Los tres nombres. Ganas una cruz más.', 5) end
end

function C.setup(G, E)
  G.night = false; E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.vela = E.npc('ibarra', 330-D, 500, 'idle', -1); C.vela.skin = 'vela'; C.vela.sc = 1.08
  C.urraca = E.npc('urraca', 250-D, 500, 'idle', 1)
  C.wave, C.waveT, C.spawnQ, C.alt, C.fire, C.fight, C.confess, C.gi, C.tn, C.tw = nil, 0, nil, nil, nil, nil, nil, nil, 0, 0
  C.hereT = 3
  C.front, C.spawnQ2, C.burnT, C.emb, C.q3 = nil, nil, 0, nil, nil
  C.blas, C.gil = nil, nil
  for _, e in ipairs(G.enemies) do if e.label == 'BLAS' then C.blas = e elseif e.label == 'GIL' then C.gil = e end end
  -- la lámpara de la sala: su soga baja hasta una argolla que se corta de un tajo
  C.lamp = {x=1560-D, y=150, cx=1390-D, cy=432, st='up', vy=0}
  -- derrumbes de la galería seca: no han caído todavía
  C.r = {{s=solid(G, 'r1'), st='up', t=0, top=1090}, {s=solid(G, 'r2'), st='up', t=0, top=1090}, {s=solid(G, 'b1'), st='up', t=0, top=60}, {s=solid(G, 'r3'), st='up', t=0, top=1090}}
  for _, r in ipairs(C.r) do r.s.gone = true; r.y = r.top end
  -- doblones dentro de las tinajas
  local function inside(name, n)
    local s = solid(G, name)
    for i = 1, n do
      local c = {x=s.x + s.w*(i/(n+1)), y=s.y + s.h*0.55, got=false, hidden=true, jar=name}
      G.coins[#G.coins+1] = c; G.goldMax = G.goldMax + 1
    end
  end
  inside('j0', 3); inside('j1', 3); inside('j3', 3)
end

function C.update(G, E, dt)
  -- música y ambiente: la taberna, el fuego y, al bajar, las minas
  local sc = (G.p.y > 880 or G.p.x > 13000) and 'minas/drip' or (C.front and 'taberna/fire' or 'taberna/')
  if S.on and S.scene ~= sc then
    S.setScene(sc:match('^(%a+)'), sc:match('/(%a+)$'))
    S.setMusic(true)
  end
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  local u = C.urraca

  -- 1. el asalto a la sala: dos tandas que entran por la puerta de la calle
  if C.spawnQ then
    for i = #C.spawnQ, 1, -1 do
      local q = C.spawnQ[i]
      q.t = q.t - dt
      if q.t <= 0 then table.remove(C.spawnQ, i); enter(G, q.d, 1990-D, 500, 'sala', 20-D, 2060-D) end
    end
    if #C.spawnQ == 0 then C.spawnQ = nil end
  end
  if C.wave and not C.spawnQ then
    if zoneDead('sala')(G) then
      C.waveT = C.waveT + dt
      if C.wave == 1 and C.waveT > 1.3 then
        C.wave = 2; C.waveT = 0
        C.spawnQ = {{t=0.5, d=THUG}, {t=1.6, d=CLUB}, {t=3.0, d=THUG}}
        E.say(VE, '¡Mi taberna no se toca!')
        S.play('gate', 0.5, 1.4)
      elseif C.wave == 2 and C.waveT > 1.1 then
        C.wave = 3; C.waveT = 0
        C.spawnQ = {{t=0.5, d=THUG}, {t=1.5, d=THUG}, {t=2.8, d=THUG}}
        E.say(U, '¡Vienen más!')
        S.play('gate', 0.5, 1.4)
      elseif C.wave == 3 and C.waveT > 0.9 then
        -- rechazado el asalto, prenden la taberna: el fuego nace en la puerta de la calle y avanza detrás de ti
        C.wave = nil
        G.flags.sala_ok = true
        C.front = -1500; C.fire = 0
        S.play('wind', 0.5, 0.7); G.shake = max(G.shake, 6)
        E.say{{VE, '¡Fuego! ¡Me queman la casa!'}, {VE, '¡Salid por la cocina! ¡Al altillo!'}}
        E.setGoal('Cruza la taberna en llamas', {x=2100, y=440}, 'Altillo')
        E.walk(u, {{u.x + u.w/2, 500}, {-560, 500}, {-255, 430, h=70}, {120, 500, h=90}, {2260, 500}}, 460)
      end
    else C.waveT = 0 end
  end
  -- la lámpara: un tajo a la argolla y cae sobre quien pase por debajo
  local lp = C.lamp
  if lp.st == 'up' then
    local a = p.atk
    if a and a.t > 0.06 and not a.hit.lamp and abs(feet-500) < 80 and (lp.cx-pcx)*p.face > -10 and abs(lp.cx-pcx) < 120 then
      a.hit.lamp = true; lp.st = 'fall'; lp.vy = 0
      S.play('rope', 0.8, 1.1); S.play('hit', 0.4, 1.4)
    end
  elseif lp.st == 'fall' then
    lp.vy = lp.vy + 2600*dt; lp.y = lp.y + lp.vy*dt
    if lp.y >= 470 then
      lp.y = 470; lp.st = 'done'
      S.play('thud', 0.9, 0.7); S.play('crumble', 0.7, 1.3); G.shake = max(G.shake, 12)
      for i = 1, 12 do G.fx[#G.fx+1] = {kind='tile', x=lp.x+(i-6)*9, y=480, vx=(i-6.5)*70, vy=-260-(i*37 % 200), life=0.9, max=0.9, grav=1500, size=5+i % 5} end
      for _, e in ipairs(G.enemies) do
        if e.state ~= 'dead' and abs(e.x+e.w/2-lp.x) < 120 and abs(e.y+e.h-500) < 60 then G.hit(e, 3, e.x+e.w/2 < lp.x and -1 or 1, true) end
      end
    end
  end

  -- 2. el altillo: entran por la ventana; cuando caen, prenden la sala y Vela abre la trampilla
  if C.alt == 1 and zoneDead('alt')(G) then
    C.alt = 2
    E.setGoal(nil)
    local v = C.vela
    E.walk(v, {{v.x + v.w/2, 500}, {2945, 500}}, 330, function()
      G.flags.trampilla = true
      E.say{{VE, '¡Por la bodega! Las minas del agua salen a la Plaza Mayor.'}, {M, '¿Y tú?'}, {VE, 'Yo apago esto. ¡Corre!'}}
      E.setGoal('Baja a la bodega', {x=3055, y=530}, 'Trampilla')
      E.walk(u, {{u.x + u.w/2, 500}, {2985, 500}, {3055, 1300, h=24}, {GUIDE[1].x, 1300}}, 440, function() C.gi = 1 end)
    end)
  end
  -- el fuego: avanza por detrás (si te alcanza, quema y te empuja) y hay llamas fijas que se saltan
  if C.spawnQ2 then
    C.spawnQ2 = C.spawnQ2 - dt
    if C.spawnQ2 <= 0 then C.spawnQ2 = nil; enter(G, THUG, 1130, 500, 'fuego', 1050, 1230) end
  end
  if C.front then
    C.front = min(2040, C.front + 62*dt)
    C.burnT = max(0, C.burnT - dt)
    if not p.dead and feet <= 500 and feet > 380 and pcx < 2100 and C.burnT <= 0 then
      local burn
      if pcx < C.front then burn = 1 end
      if p.ground then for _, f in ipairs(FLAMES) do if pcx > f[1] and pcx < f[2] then burn = (pcx < (f[1]+f[2])/2) and -1 or 1 end end end
      if burn then
        C.burnT = 0.9
        if p.inv <= 0 then G.hurt(burn) end
        if E.once('quema') then E.note('El fuego quema: salta las llamas y no te quedes atrás', 4) end
      end
    end
  end

  -- la emboscada de las minas: dos tandas, y la reja no se abre hasta que caen todos
  if C.q3 then
    for i = #C.q3, 1, -1 do
      local q = C.q3[i]
      q.t = q.t - dt
      if q.t <= 0 then table.remove(C.q3, i); enter(G, q.d, 10500, 1300, 'emb', 9640, 10540) end
    end
    if #C.q3 == 0 then C.q3 = nil end
  elseif C.emb and zoneDead('emb')(G) then
    if C.emb == 1 then C.emb = 2; C.q3 = {{t=1.0, d=CLUB}, {t=2.2, d=THUG}}; S.play('gate', 0.5, 1.4)
    elseif C.emb == 2 then C.emb = 3; C.q3 = {{t=1.0, d=THUG}, {t=1.9, d=THUG}, {t=3.2, d=THUG}}; S.play('gate', 0.5, 1.4)
    else C.emb = nil; G.flags.emb_ok = true; E.note('La reja se abre', 3) end
  end
  -- 3 a 5. la guía, con su farol
  u.lamp = (u.x > 5000)
  local gi = C.gi
  if gi and not u.path then
    local nx = GUIDE[gi+1]
    local d = (u.x + u.w/2) - pcx
    if d > 220 and abs(u.y + u.h - feet) < 200 then
      u.talkT = 0.25
      C.hereT = C.hereT - dt
      if C.hereT <= 0 and d < 1100 and quiet(E) then C.hereT = 8 + rnd()*4; E.say(U, (require('voces').pick('vuk', 'here'))) end
    end
    if nx and d < 360 and (not nx.cond or nx.cond(G)) and not p.dead then
      local pts = {{u.x + u.w/2, u.y + u.h}}
      for _, q in ipairs(nx.pts or {}) do pts[#pts+1] = q end
      pts[#pts+1] = {nx.x, nx.y}
      C.gi = gi + 1
      E.walk(u, pts, 540, function()
        if nx.say then E.say(U, nx.say) end
        if nx.last then C.gi = nil end
      end)
    end
  end
  -- derrumbes: polvo, y la bóveda cae delante de ti; queda un montón que solo cede al golpe fuerte
  for i, r in ipairs(C.r) do
    local s = r.s
    if r.st == 'up' then
      if pcx > s.x - 300 and pcx < s.x + 200 and abs(feet - (s.y+s.h)) < 110 and (r.top > 500 or C.front) and not p.dead then r.st = 'warn'; r.t = 0; S.play('crumble', 0.5, 0.7); G.shake = max(G.shake, 5) end
    elseif r.st == 'warn' then
      r.t = r.t + dt
      if rnd() < dt*40 then G.fx[#G.fx+1] = {kind='dust', x=s.x+rnd()*s.w, y=r.top+4, vx=(rnd()-0.5)*60, vy=120+rnd()*120, life=0.5, max=0.5, size=4+rnd()*4} end
      if r.t > 0.3 then r.st = 'fall'; r.vy = 0; r.y = r.top end
    elseif r.st == 'fall' then
      r.vy = r.vy + 3000*dt; r.y = r.y + r.vy*dt
      if r.y >= s.y then
        r.st = 'done'; s.gone = false
        S.play('thud', 0.9, 0.6); S.play('crumble', 0.8); G.shake = max(G.shake, 12)
        for k = 1, 10 do G.fx[#G.fx+1] = {kind='dust', x=s.x+rnd()*s.w, y=s.y+s.h-10, vx=(rnd()-0.5)*260, vy=-40-rnd()*60, life=0.7, max=0.7, size=8+rnd()*6} end
        if p.x < s.x+s.w and p.x+p.w > s.x and feet > s.y then
          -- te ha pillado debajo: te hiere y te saca
          p.x = s.x - p.w - 2
          if not p.dead and p.inv <= 0 then G.hurt(-1) end
        end
        if i == 3 and E.once('viga') then E.note('Una viga ardiendo. Ábrete paso con el golpe fuerte', 4) end
        if i == 1 and E.once('derrumbe') then E.note('Un derrumbe. Ábrete paso con el golpe fuerte', 4) end
      end
    end
  end

  -- 6. los Cordero: uno empieza la frase y pega; el otro la termina y pega por el otro lado
  local A, B = C.blas, C.gil
  if A and B then
    if C.fight == 'talk' then
      if quiet(E) then
        C.fight = 'on'; C.tw = 0.9
        for _, e in ipairs{A, B} do if e.state == 'wait' then e.state = 'chase'; e.t = 0 end end
      end
    elseif C.fight == 'on' then
      if A.state ~= 'kneel' and B.state ~= 'kneel' then
        C.tw = C.tw - dt
        if C.tw <= 0 and A.state == 'chase' and B.state == 'chase' and not A.order and not B.order and not p.dead then
          C.tn = C.tn + 1
          local lead, back = A, B
          if C.tn % 2 == 0 then lead, back = B, A end
          local pair = PAIRS[(C.tn-1) % #PAIRS + 1]
          lead.order = {at=G.t, wind=0.62, shout=pair[1]}
          back.order = {at=G.t + 1.05, wind=0.5, shout=pair[2]}
          C.tw = 3.4
        end
      end
    end
    if C.confess and quiet(E) then
      -- han cantado: se abre la reja del pozo
      C.confess = nil
      G.flags.corderos = true; G.doorOpen = true
      E.setGoal('Sube por el pozo', {x=14310, y=440}, 'Pozo')
      E.walk(u, {{u.x + u.w/2, 1300}, {14160, 1300}}, 420)
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
-- Lleva al capitán por los tramos que el autómata general (correr a la derecha, saltar y pelear) no sabe resolver.
local botHold = 0
local function heavyAt(G, I, x)          -- plántate a la izquierda de x y suelta un golpe fuerte
  local p = G.p
  local pcx = p.x + p.w/2
  I.jump = false
  if pcx < x - 100 then I.mx = 1; botHold = 0; return true end
  if pcx > x - 40 then I.mx = -1; botHold = 0; return true end
  I.mx = 0; p.face = 1
  if p.atk then botHold = 0; return true end
  botHold = botHold + 1/120
  I.atk = botHold < 0.62
  if botHold > 0.75 then botHold = 0 end
  return true
end
local function climbTo(G, I, face, dir)    -- toma carrerilla, salta dos veces antes de tocar el muro y sube a pulso
  local p = G.p
  local pcx = p.x + p.w/2
  dir = dir or 1
  local d = (face - (pcx + dir*14))*dir
  I.mx = dir; I.jump = true
  if p.hang then I.jumpP = true; return true end
  if p.ground then
    if d < 190 then I.mx = -dir elseif d <= 275 then I.jumpP = true end
  elseif p.wall == 0 and p.wallT <= 0 and p.vy > -60 and p.jumps > 0 then I.jumpP = true end
  return true
end
function C.bot(G, I)
  local p = G.p
  if p.bar or p.barLast then return require('soltura').bot(G, I) end
  if G.flags.trampilla and p.hang and p.x > 2960 and p.x < 3140 then I.mx = -p.hang.d; I.down = true; I.jump = false; return true end   -- colgado del borde de la trampilla: se suelta
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.dead then return false end
  local near
  for _, e in ipairs(G.enemies) do
    if e.state ~= 'dead' and e.state ~= 'kneel' and abs(e.x-p.x) < 260 and abs(e.y+e.h-feet) < 120 then near = e end
  end
  if near then
    botHold = 0
    -- el garrote no se para: carrera a su espalda
    if near.sub == 'club' and near.state == 'windup' and near.t > near.wind - 0.2 and abs(near.x-p.x) < 150 then I.mx = near.x > p.x and 1 or -1; I.dashP = true; return true end
    return false
  end
  -- la sala: esperar a que entren y acaben las tandas
  if (C.wave or C.spawnQ) and feet == 500 and pcx > 1500-D then I.mx = -1; return true end
  if C.wave or C.spawnQ then I.mx = 0; I.jump = false; return true end
  -- la taberna en llamas: saltar el fuego del suelo
  if C.front and feet <= 500 and pcx < 2100 then
    for _, f in ipairs(FLAMES) do
      if pcx > f[1] - 60 and pcx < f[2] + 10 then
        I.mx = 1; I.jump = true
        if p.ground or (p.vy > 0 and p.jumps > 0 and pcx < f[2] - 40) then I.jumpP = true end
        return true
      end
    end
  end
  if not G.flags.trampilla then
    if p.hang or p.climb then I.mx = p.hang and p.hang.d or 1; I.jumpP = true; return true end
    if feet == 500 and pcx > 2120 and pcx < 2400 then return climbTo(G, I, 2400) end
    if feet == 500 and pcx >= 2460 and pcx < 3000 then return climbTo(G, I, 2460, -1) end    -- se cayó: vuelve al poste
    if feet == 120 then return climbTo(G, I, 2700) end
    if not p.ground and pcx > 2100 and pcx < 2720 and feet < 500 and feet > -240 then return climbTo(G, I, (feet < 120 and pcx > 2400 and p.vx >= 0) and 2700 or 2400, (pcx > 2460 and p.vx < 0) and -1 or 1) end
    if feet == -240 then
      if C.alt == 2 then I.mx = 0; I.jump = false; return true end      -- espera a que Vela abra
      if pcx < 2900 then I.mx = 1 else I.mx = 0 end
      I.jump = false
      return true
    end
  elseif feet == -240 then I.mx = -1; I.jump = false; return true        -- bajar del altillo por donde se subió
  elseif feet <= 500 and pcx > 2400 and pcx < 3420 then
    -- hasta la trampilla, sin saltarla
    I.jump = false; I.mx = pcx < 3042 and 1 or (pcx > 3068 and -1 or 0); return true
  elseif feet < 1290 and pcx > 2990 and pcx < 3120 then I.mx = 0; I.jump = false; return true
  end
  -- la emboscada: esperar a que entren y caigan
  if C.emb or C.q3 then I.mx = 0; I.jump = false; return true end
  -- la cisterna: subir el muro a pulso
  if not G.flags.c0 then
    if (p.hang or p.climb) and pcx > 7300 and pcx < 7600 then I.mx = 1; I.jumpP = true; return true end
    if pcx > 7160 and pcx < 7500 and feet > 1000 then return climbTo(G, I, 7500) end
  end
  -- tablones y derrumbes: golpe fuerte
  for _, name in ipairs{'tablones', 'r1', 'r2', 'b1', 'r3'} do
    local s = solid(G, name)
    if not s.gone and s.x > pcx and s.x - pcx < 260 and abs(feet - (s.y+s.h)) < 50 then return heavyAt(G, I, s.x) end
  end
  for _, r in ipairs(C.r) do
    if (r.st == 'warn' or r.st == 'fall') and r.s.x > pcx and r.s.x - pcx < 320 and abs(feet - (r.s.y+r.s.h)) < 110 then I.mx = 0; I.jump = false; return true end
  end
  -- pasos bajos: barrido
  for _, s in ipairs(G.L.solids) do
    if s.crawl and p.ground and abs(feet - (s.y+s.h+46)) < 4 then
      if p.under then I.mx = 1; I.jump = false; return true end
      if s.x > pcx and s.x - pcx < 70 then I.mx = 1; I.down = true; I.dashP = true; I.jump = false; return true end
      if s.x > pcx and s.x - pcx < 200 then I.mx = 1; I.jump = false; return true end
    end
  end
  -- cadenas de las compuertas
  for _, lv in ipairs(G.L.levers) do
    if not G.flags[lv.id] and lv.x > pcx - 60 and lv.x - pcx < 400 and abs(feet - (lv.y+85)) < 8 then return heavyAt(G, I, lv.x + 20) end
    if G.flags[lv.id] then
      for _, z in ipairs(G.L.flows) do if z.id == lv.id and (z.k or 0) > 0.05 and pcx < z.x0 + 40 and pcx > z.x0 - 500 and feet > 1250 then I.mx = 0; I.jump = false; return true end end
    end
  end
  -- los Cordero cantan: esperar a que se abra la reja
  if C.fight == 'talk' or (C.fight == 'done' and not G.flags.corderos) then I.mx = 0; I.jump = false; return true end
  return false
end

---------------------------------------------------------------- dibujo propio del capítulo
-- Las piezas del nivel las pinta kit_taberna.lua; aquí van las paredes de fondo de cada estancia, el decorado suelto
-- y lo que se mueve con la historia (fuego, humo, agua, cadenas, derrumbes).
local K = require 'kit'
local function TB() return K.tb end
local function glow(A, x, y, r, a, cr, cg, cb)
  local lg = love.graphics
  lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha')
end

function C.back(G, E, t, A)
  local lg = love.graphics
  local T = TB()
  local v = K.view
  local function on(x0, x1) return x1 > v.x0 and x0 < v.x1 end
  local function dark(x, y, w, h, m) K.fill('rock', x, y, w, h, {0.2, 0.2, 0.22}, m or 0.55, 0, 0, 512) end
  -- la taberna: sala, cocina y despensa
  if on(-D, 2140) then
    T.backdrop('fondo_taberna', -D, 2140, 60, 540, 0.78)
    T.spr('doorC', 1990-D, 502, nil, 170, 0.5, 1, 0, 1, 0.75)                       -- la puerta de la calle
    T.spr('sign', 1840-D, 150, 96, nil, 0.5, 0, 0, 1, 0.9)
    T.spr('counter', 250-D, 500, 190, nil, 0.5, 1, 0, 1, 0.85); T.spr('shelf', 250-D, 300, 150, nil, 0.5, 1, 0, 1, 0.8)
    T.spr('stool', 560-D, 500, 44, nil, 0.5, 1, 0, 1, 0.8); T.spr('stool', 1100-D, 500, 44, nil, 0.5, 1, 0, 1, 0.8)
    T.spr('bench', 890-D, 500, 150, nil, 0.5, 1, 0, 1, 0.8); T.spr('cask', 1640-D, 500, 110, nil, 0.5, 1, 0, 1, 0.8)
    T.spr('twindow', 1065, 370, 120, nil, 0.5, 1, 0, 1, 0.9)                        -- por aquí entran los de la despensa
    T.spr('hams', 620, 250, 90, nil, 0.5, 1, 0, 1, 0.8); T.spr('cask', 880, 500, 120, nil, 0.5, 1, 0, 1, 0.8); T.spr('cask', 1900, 500, 120, nil, 0.5, 1, 0, 1, 0.8)
  end
  -- el altillo: la misma pared abajo y, arriba, el desván bajo las vigas
  if on(2140, 3420) then
    K.fill('plaster', 2140, -900, 1280, 960, {0.3, 0.25, 0.2}, 0.62, 0, 0, 512)
    for bx = 2300, 3400, 280 do K.fill('wood', bx, -900, 26, 960, {0.2, 0.14, 0.1}, 1.2, bx, 0, 256) end
    K.fill('wood', 2140, -560, 1280, 22, {0.2, 0.14, 0.1}, 1.2, 0, -560, 256)
    T.backdrop('fondo_taberna', 2700, 3420, -700, 540, 0.5)
    T.backdrop('fondo_taberna', 2140, 3420, 60, 540, 0.7)
    T.spr('twindow', 3300, -250, 110, nil, 0.5, 1, 0, 1, 0.9)
    T.spr('cask', 2840, -240, 100, nil, 0.5, 1, 0, 1, 0.75)
    T.spr('ladder', 3055, 900, 60, 400, 0.5, 1, 0, 1, 0.7)
  end
  if on(3000, 3110) then dark(3000, 500, 110, 400) end                              -- el hueco de la trampilla
  -- la cueva de las tinajas y las minas del agua
  if on(2900, 5140) then
    T.backdrop('fondo_minas', 2900, 5140, 900, 500, 0.95)
    T.spr('ladder', 3055, 1300, 64, 420, 0.5, 1, 0, 1, 0.8)
    T.spr('cask', 3620, 1300, 130, nil, 0.5, 1, 0, 1, 0.6); T.spr('cask', 4260, 1300, 130, nil, 0.5, 1, 0, 1, 0.6); T.spr('cask', 4900, 1300, 130, nil, 0.5, 1, 0, 1, 0.6)
    T.spr('shelf', 3940, 1120, 150, nil, 0.5, 1, 0, 1, 0.6)
    for _, lx in ipairs{3300, 4200, 4950} do T.spr('wlamp', lx, 1120, 52, nil, 0.5, 1); glow(A, lx - 8, 1078, 120, 0.4) end
  end
  if on(5140, 13000) then
    T.backdrop('fondo_minas', 5140, 13000, 1050, 320, 0.9)
    if on(7080, 8360) then T.backdrop('fondo_minas', 7080, 8360, 900, 500, 0.9) end   -- cisterna
    if on(9600, 10560) then T.backdrop('fondo_minas', 9600, 10560, 900, 500, 0.9) end -- sala de la emboscada
    if on(12050, 12500) then dark(12050, 940, 450, 150, 0.7) end
    for k = 0, 26 do
      local x = 5300 + k*290 + (k*137 % 90)
      if on(x - 120, x + 120) then
        local n = k % 3
        if n == 0 then T.spr('roots', x, 1088, 80, nil, 0.5, 0, 0, 0.8, 0.8)
        elseif n == 1 and x < 10700 then T.spr('puddle', x, 1306, 120, nil, 0.5, 1, 0, 0.8, 0.9)
        else T.spr('prop', x, 1300, 150, 214, 0.5, 1, 0, 1, 0.5) end
      end
    end
    -- las compuertas van detrás del muro: suben y bajan por su ranura
    for _, lv in ipairs(G.L.levers) do
      if lv.id ~= 'c0' and on(lv.x - 100, lv.x + 200) then
        lv.dk = (lv.dk or 0) + ((G.flags[lv.id] and 1 or 0) - (lv.dk or 0))*0.12
        T.spr('sluice', lv.x + 83, 1150 + 152*lv.dk, 74, 214, 0.5, 1)
      end
    end
  end
  -- el arca de los Cordero, el pozo y la plaza
  if on(13000, 14420) then
    T.backdrop('fondo_minas', 13000, 13900, 800, 620, 0.95)
    dark(13900, 1100, 300, 200, 0.6)
    K.fill('brick', 14200, 400, 220, 900, {0.3, 0.2, 0.17}, 0.7, 14200, 0, 256)
    love.graphics.setColor(0, 0, 0, 0.45); love.graphics.rectangle('fill', 14200, 400, 14, 900); love.graphics.rectangle('fill', 14406, 400, 14, 900)
    T.spr('ladder', 14390, 1300, 50, 860, 0.5, 1, 0, 1, 0.7)
    for _, lx in ipairs{13120, 13780} do T.spr('wlamp', lx, 1130, 56, nil, 0.5, 1); glow(A, lx - 8, 1086, 150, 0.45) end
  end
  if on(14000, 14700) then T.spr('well', 14310, 412, 250, nil, 0.5, 1, 0, 1, 0.95) end
end

local function flame(T, A, t, fx, y, i, k)
  local lg = love.graphics
  local fr = floor(t*9 + i*1.7) % 4 + 1
  local w = (95 + 40*abs(sin(i*2.3)))*k
  local flip = (floor(t*4.5 + i) % 2 == 0) and 1 or -1
  T.spr('fl'..fr, fx, y + 8, w*flip, w*0.92*(0.92 + 0.08*sin(t*13 + i)), 0.5, 1)
  glow(A, fx, y - w*0.45, w*1.5, 0.16 + 0.04*sin(t*11 + i), 1, 0.5, 0.15)
end

function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  local T = TB()
  -- la lámpara de la sala y su soga
  local lp = C.lamp
  if lp and x1 > 1300-D and x0 < 1700-D then
    if lp.st == 'up' then
      if not K.ropeLine(lp.x, 60, lp.x, lp.y - 26, 6, 1) then lg.setColor(0.55, 0.45, 0.3); lg.setLineWidth(2.5); lg.line(lp.x, lp.y-10, lp.x, 60) end
      K.ropeLine(lp.x, 64, lp.cx, 64, 6, 1); K.ropeLine(lp.cx, 64, lp.cx, lp.cy, 6, 1)
      T.spr('chain', lp.cx, lp.cy - 4, nil, 26, 0.5, 0)                               -- la argolla donde se ata
    end
    if lp.st ~= 'done' then
      if not T.spr('chandelier', lp.x, lp.y, 116, 54, 0.5, 0.52) then lg.setColor(0.3, 0.27, 0.24); lg.ellipse('fill', lp.x, lp.y, 46, 12) end
      for k = -1, 1 do glow(A, lp.x + k*34, lp.y - 16, 44, 0.35 + 0.08*sin(t*9 + k), 1, 0.7, 0.3) end
    else
      T.spr('chandelier', lp.x, 496, 122, 40, 0.5, 0.7, 0.06, 1, 0.75)
    end
  end
  -- tinajas rotas: quedan los cascos
  for _, s in ipairs(G.L.solids) do
    if s.gone and s.kind == 'jar' and s.x > x0 - 100 and s.x < x1 then T.spr('shards', s.x + s.w/2, s.y + s.h + 8, s.w + 50, nil, 0.5, 1) end
  end
  -- el fuego: lo que ya ha ardido por detrás, las llamas fijas y el humo bajo el techo
  if C.front and x0 < 2200 then
    local a = floor(max(x0, -D)/70)
    for i = a, floor(min(x1, C.front)/70) do
      local fx = i*70
      flame(T, A, t, fx, 500, i, min(1.7, 0.6 + (C.front - fx)/420))
    end
    for _, f in ipairs(FLAMES) do
      if f[2] > x0 and f[1] < x1 then
        T.spr('embers', (f[1] + f[2])/2, 508, f[2] - f[1] + 30, nil, 0.5, 1)
        for fx = f[1] + 30, f[2] - 24, 58 do flame(T, A, t, fx, 500, fx*0.11, 1) end
        T.spr('sparks', (f[1] + f[2])/2 + sin(t*1.3)*30, 400 - (t*60 % 90), 70, nil, 0.5, 1, 0, 1 - (t*60 % 90)/90)
      end
    end
    -- humo: nubes que ruedan bajo las vigas
    local sx1 = min(x1, 2100, C.front + 1500)
    local sx0 = max(x0, -D)
    for i = floor(sx0/110) - 1, floor(sx1/110) + 1 do
      local cx = i*110 + sin(t*0.6 + i*1.9)*34
      if cx < sx1 + 60 then
        T.spr(i % 2 == 0 and 'smoke2' or 'smoke1', cx, 128 + sin(t*0.9 + i*2.3)*12, 260, 160, 0.5, 0.5, sin(t*0.3 + i)*0.2, 0.7, 0.85)
        T.spr(i % 2 == 0 and 'smoke1' or 'smoke2', cx + 55, 84 + sin(t*0.7 + i*1.1)*8, 240, 120, 0.5, 0.5, 0, 0.8, 0.6)
      end
    end
  end
  -- la viga caída sigue ardiendo
  for _, s in ipairs(G.L.solids) do
    if s.name == 'b1' and not s.gone and s.x > x0 - 200 and s.x < x1 + 200 and C.front then flame(T, A, t, s.x + s.w/2, s.y + s.h - 60, 3, 0.7) end
  end
  -- agua de la galería inundada: lámina, corriente y el chorro del caño alto
  local wl = G.L.waterline
  if x1 > wl.x0 and x0 < wl.x1 then
    T.spr('spout', 12128, 1090, nil, 214, 0.42, 0.06)
    lg.setColor(0.13, 0.3, 0.42, 0.5); lg.rectangle('fill', wl.x0, wl.y, wl.x1-wl.x0, 1300-wl.y)
    lg.setColor(0.7, 0.86, 0.95, 0.35); lg.rectangle('fill', wl.x0, wl.y, wl.x1-wl.x0, 2)
    for _, z in ipairs(G.L.flows) do
      local k = z.k or 1
      if k > 0.02 then
        local yb = min(z.y1, 1300)
        if z.strong then lg.setColor(0.25, 0.48, 0.66, 0.16*k); lg.rectangle('fill', z.x0, wl.y, z.x1-z.x0, 1300-wl.y) end
        for i = 0, 22 do                                                              -- espuma que arrastra la corriente
          local len = 40 + (i*37 % 50)
          local sx = z.x1 - ((t*(-z.v)*1.1 + i*97) % (z.x1 - z.x0))
          local sy = yb - 8 - (i*53 % 150)*(z.strong and 1 or 0.3)
          local a0 = max(z.x0, sx-len)
          lg.setColor(0.85, 0.94, 1, (z.strong and 0.34 or 0.26)*k)
          lg.ellipse('fill', (a0 + sx)/2, sy, (sx - a0)/2, z.strong and 2.6 or 1.8)
        end
      end
    end
  end
  -- cadenas: tensas hasta que el golpe fuerte las parte
  for _, lv in ipairs(G.L.levers) do
    if lv.x > x0-200 and lv.x < x1+200 then
      local cut = G.flags[lv.id]
      local top = lv.id == 'c0' and 900 or 1090
      local len = cut and 44 or (lv.y + 34 - top)
      local b = K.box.chain
      if b then
        local sx = 15/b[3]
        local n = max(1, floor(len/(b[4]*sx) + 0.5))
        lg.setColor(1, 1, 1)
        for k = 0, n-1 do lg.draw(K.img.chain, K.oq.chain, lv.x, top + k*len/n, 0, sx, len/n/b[4], b[3]/2, 0) end
      end
      if not cut then glow(A, lv.x, lv.y, 30, 0.3 + 0.2*sin(t*5), 1, 0.85, 0.5) end
    end
  end
  -- derrumbes cayendo
  for _, r in ipairs(C.r or {}) do
    if r.st == 'fall' then
      local s = r.s
      if s.kind == 'beam' then T.spr('burnbeam', s.x + s.w/2, r.y + 60, 150, nil, 0.5, 0.5, -0.5 + r.y*0.004)
      else T.spr('rubble', s.x + s.w/2, r.y + s.h, s.w + 60, nil, 0.5, 1) end
    end
  end
  -- ratas que cruzan y murciélagos del techo
  for k = 0, 5 do
    local bx = 5600 + k*1150
    if bx > x0 - 700 and bx < x1 + 700 and bx < 12900 then
      local ph = (t*0.16 + k*0.37) % 1
      local rx = bx + 380 - ph*760
      if k % 2 == 0 then T.spr('rat', rx, 1301, 46, nil, 0.5, 1, 0, min(1, ph*8, (1 - ph)*8), 0.8)
      else T.spr('bat', rx, 1125 + sin(t*5 + k)*14, 40, 26*(0.6 + 0.4*abs(sin(t*14 + k))), 0.5, 0.5, 0, min(1, ph*8, (1 - ph)*8), 0.7) end
    end
  end
  -- farol de la Urraca
  local u = C.urraca
  if u and u.lamp and not u.hidden then
    local lx, ly = u.x + u.w/2 + u.face*20, u.y + 44
    T.spr('handlamp', lx, ly + 16, nil, 42, 0.5, 1)
    glow(A, lx, ly, 70, 0.5)
  end
end

-- luces para la oscuridad (art.lua): el farol de la Urraca alumbra mucho; el resto lo ponen faroles y linternas
function C.lights(G, E, add)
  local u = C.urraca
  if u and u.lamp and not u.hidden then add(u.x + u.w/2 + u.face*20, u.y + 44, 330) end
end

return C
