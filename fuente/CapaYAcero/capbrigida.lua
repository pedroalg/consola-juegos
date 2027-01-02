-- Capítulo 7: Santa Brígida. Guion, sucesos y dibujo propio sobre brigida.lua. Desde la 2.82, por salas (salas.lua): el paso es
-- el centro; de noche se sale al este a por la pólvora y el segundo día al oeste a encender la señal. Mismas frases que la 2.72.
-- Noviembre de 1625. Coherencia: sesenta hombres, orden de aguantar hasta que llegue el socorro; Nuño baja a buscarlo y no vuelve
-- (Montiel lo cuenta entre los muertos: 43); quedan diecisiete. Vela no estaba. La Urraca oye aquí por primera vez el nombre de Nuño.
-- Mecánica nueva: la salva (L.levers con post): un tajo en el puesto y los hombres disparan a todos los que haya delante. Gasta pólvora.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local B = require 'borrador'
local P = require 'solturaP'
local SA = require 'salas'
local C = {}
local lg = love.graphics
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, NU, SO, EN = 'MONTIEL', 'LA URRACA', 'NUÑO', 'SOLDADO', 'ENEMIGO'
local say = H.say
local DENTRO = {cueva=true, ermita=true, trasera=true, polvorin=true, hoguera=true}   -- salas bajo techo

C.names = {}
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO SÉPTIMO', title='Santa Brígida', place='Un recuerdo. Los Alpes, noviembre de 1625', goal='aguantar en el paso hasta que llegue el socorro',
      text='Lo que sabes: la plata va camino de Sevilla y la manda un alférez que pregunta por ti. Esta noche la Urraca quiere saber de dónde sale tu lista de muertos. Se lo cuentas: hace tres años, sesenta hombres, un paso en la nieve y una orden.'}},
  },
  final = {
    say(U, '¿Y el alférez?'),
    say(M, 'Nuño no volvió. Lo conté con los muertos.'),
    say(U, 'Cuarenta y tres.'),
    say(M, 'Cuarenta y tres. Por eso llevo la lista.'),
    say(U, 'El de los carros también es alférez.'),
    say(M, 'Hay muchos alféreces. Duerme. Mañana, Sevilla.'),
    {snd={'bell', 0.8}, title='Capítulo 8', sub='El Arenal'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.5) end},
  },
}
function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == NU then return C.nuno end
  if who == SO then return C.men and C.men[1] end
end

---------------------------------------------------------------- los tres días
local Y = 1300
local FULL = {8, 6, 0}                                 -- salvas que hay cada día (el segundo, las del barril)
local DAYS = {
  {id='sb_1', x0=4260, x1=7340, y=Y, gap=2.2, men={60, 55, 51, 47}, waves={
    {{kind='guard', x=7160}, {kind='guard', x=7250}, {kind='guard', x=7320}, {kind='guard', x=7080}},
    {{kind='guard', x=7160}, {kind='halberd', x=7250}, {kind='guard', x=7320}, {kind='guard', x=7080}, {kind='guard', x=7010}},
    {{kind='guard', x=7160}, {kind='halberd', x=7250}, {kind='guard', x=7320}, {kind='guard', x=7080}, {kind='guard', x=4290}, {kind='guard', x=4370}},
  }},
  {id='sb_2', x0=4260, x1=7340, y=Y, gap=2.2, men={47, 40, 33, 26}, waves={
    {{kind='guard', x=7160}, {kind='guard', x=7240}, {kind='halberd', x=7320}, {kind='guard', x=4300}, {kind='guard', x=4400}},
    {{kind='guard', x=4300}, {kind='guard', x=4400}, {kind='halberd', x=4500}, {kind='guard', x=7320}, {kind='guard', x=7240}},
    {{kind='halberd', x=4300}, {kind='guard', x=4400}, {kind='guard', x=4500}, {kind='halberd', x=7320}, {kind='guard', x=7240}, {kind='guard', x=7160}},
  }},
  {id='sb_3', x0=4260, x1=7340, y=Y, gap=2.6, men={26, 22, 19, 17}, waves={
    {{kind='guard', x=7300}, {kind='halberd', x=7200}, {kind='guard', x=7100}, {kind='guard', x=4300}},
    {{kind='guard', x=4300}, {kind='halberd', x=4400}, {kind='guard', x=7300}, {kind='halberd', x=7200}},
    {{kind='halberd', x=7300, skin='hachero', hp=5}, {kind='guard', x=7200}, {kind='guard', x=7100}, {kind='halberd', x=4300, skin='hachero', hp=5}, {kind='guard', x=4400}},
  }},
}
local CIMA = {id='sb_cima', x0=2760, x1=3420, y=100, gap=1.4, waves={
  {{kind='guard', x=2820, up=420}, {kind='guard', x=3380, up=420}},
  {{kind='guard', x=2820, up=420}, {kind='halberd', x=3380, up=420}, {kind='guard', x=2960, up=420}},
}}
local LINES = {
  {{{EN, '¡Adelante! ¡El paso es nuestro!'}}, {{SO, '¡Vuelven! ¡Son más!'}}, {{SO, '¡Capitán, por detrás también!'}}},
  {{{SO, '¡Vienen por los dos lados!'}}, {}, {{M, '¡Aguantad! ¡Nuño traerá el socorro!'}}},
  {{}, {{SO, 'No viene nadie, capitán.'}}, {{M, 'Entonces lo haremos solos.'}}},
}
local MX0 = {4800, 4880, 4970, 5060, 5140, 5860, 5940, 6020, 6120, 6380}
local MX = {MX0, MX0, MX0}
local FACE = {1, 1, 1}

-- Los hombres de Montiel defienden el paso (2.72). Son figuras del guion (E.npc) con n.soldier: art.lua las pinta como tropa, con su
-- arma. Cada uno guarda su puesto (n.post): el ballestero apunta, tira y arma; los de espada y alabarda salen al paso del que se
-- acerca, se baten con él y vuelven. Hieren poco: quien gana el día es el jugador. Los que caen se quedan en el suelo.
local REACH = {guard=74, halberd=112}
local function shown() return max(3, floor(C.count/6 + 0.5)) end
local function setMen(day)
  local k = shown()
  for i, n in ipairs(C.men) do
    if n.fallen and i <= k then n.fallen = nil end
    if not n.fallen then
      H.put(n, MX[day][i], Y, i % 4 == 0 and day > 1 and -1 or 1)
      n.post, n.soldier, n.state, n.t, n.cheer, n.vx = MX[day][i], true, 'wait', 0, nil, 0
      n.hidden = i > k
    end
  end
end
-- baja la cuenta: los que sobran caen donde están
local function fall(G)
  local k = shown()
  for i, n in ipairs(C.men) do
    if i > k and not n.hidden and not n.fallen then
      n.fallen = true; n.soldier = false; n.vx = 0; n.state = i % 2 == 0 and 'dead' or 'slump'; n.t = 0
      S.play('hurt', 0.25, 0.8 + (i % 3)*0.1)
    end
  end
end
local function foe(G, n, range)
  local cx, best, bd = n.x + n.w/2
  for _, e in ipairs(G.enemies) do
    if e.state ~= 'dead' and e.state ~= 'kneel' and not e.gone and abs(e.y + e.h - Y) < 40 then
      local d = e.x + e.w/2 - cx
      if abs(d) < range and (not bd or abs(d) < abs(bd)) then best, bd = e, d end
    end
  end
  return best, bd
end
local function soldier(G, E, n, dt, fight)
  if n.fallen or n.hidden or n.path then if n.path then n.soldier = false end return end
  n.soldier = true; n.post = n.post or (n.x + n.w/2)
  local cx = n.x + n.w/2
  local st = n.state
  n.aimL = 0
  if n.kind == 'archer' then
    -- ballestero: no se mueve del parapeto
    local e, d = foe(G, n, 950)
    n.vx = 0
    if st == 'aim' then
      if e then n.face = d > 0 and 1 or -1 end
      if n.t > 0.9 then
        n.state = 'reload'; n.t = 0; S.play('twang', 0.3, 0.9 + math.random()*0.3)
        G.fx[#G.fx+1] = {kind='spark', x=cx + n.face*30, y=n.y + 34, vx=n.face*1700, vy=-20, life=0.3, max=0.3, size=2.2}
        if e and abs(d) > 120 then
          e.flash = 0.12; e.flinchT = 0.3
          n.shots = (n.shots or 0) + 1
          if n.shots % 3 == 0 then e.hp = e.hp - 1; if e.hp <= 0 then G.slay(e, n.face); e.lance = nil end end
        end
      end
    elseif st == 'reload' then if n.t > 1.5 + (n.post % 7)*0.1 then n.state = 'wait'; n.t = 0 end
    elseif e and fight then n.state = 'aim'; n.t = 0; n.face = d > 0 and 1 or -1
    else n.state = 'wait' end
    return
  end
  local reach = REACH[n.kind] or 74
  local e, d = foe(G, n, 330)
  if e and abs(e.x + e.w/2 - n.post) > 420 then e = nil end           -- no deja el puesto por uno que pasa lejos
  if st == 'windup' then
    n.vx = 0
    if n.t > 0.42 then n.state = 'strike'; n.t = 0; n.atkN = (n.atkN or 0) + 1; n.hitN = 1; n.struck = nil; S.play('swish', 0.25, 1.1) end
  elseif st == 'strike' then
    if not n.struck and e and abs(d) < reach + 16 then
      n.struck = true
      if e.state == 'block' or (e.guard or 0) > 0 and n.atkN % 3 ~= 0 then S.play('clang', 0.3, 1 + math.random()*0.3); G.fx[#G.fx+1] = {kind='spark', x=cx + n.face*reach*0.6, y=n.y + 36, vx=n.face*80, vy=-160, life=0.25, max=0.25, size=2, grav=600}
      else
        S.play('hit', 0.3); e.flash = 0.12; e.hp = e.hp - 1
        if e.hp <= 0 then G.slay(e, n.face); e.lance = nil end
      end
    end
    if n.t > 0.16 then n.state = 'recover'; n.t = 0 end
  elseif st == 'block' then if n.t > 0.34 then n.state = 'chase'; n.t = 0 end
  elseif st == 'recover' then if n.t > 0.5 + (n.post % 5)*0.12 then n.state = 'chase'; n.t = 0 end
  else
    local tx, sp = n.post, 130
    if e and fight then
      n.face = d > 0 and 1 or -1
      if abs(d) <= reach then
        n.vx = 0
        if (e.state == 'windup' or e.state == 'strike') and n.t > 0.2 and (n.post + floor(G.t)) % 2 == 0 then n.state = 'block'; n.t = 0; S.play('block', 0.25)
        elseif n.t > 0.25 then n.state = 'windup'; n.t = 0 end
        return
      end
      tx, sp = cx + d - n.face*(reach - 14), 190
      tx = max(n.post - 170, min(n.post + 170, tx))
    end
    local dx = tx - cx
    if abs(dx) > 6 then
      n.vx = (dx > 0 and 1 or -1)*sp; n.x = n.x + n.vx*dt; n.runPh = (n.runPh or 0) + n.vx*n.face*dt/G.stride(sp)
      if not e then n.face = dx > 0 and 1 or -1 end
      n.state = 'chase'
    else
      n.vx = 0
      if not fight then n.state = 'wait' elseif st ~= 'chase' then n.state = 'chase'; n.t = 0 end
      if not e and fight then local f = foe(G, n, 1500); local _, fd = foe(G, n, 1500); if f then n.face = fd > 0 and 1 or -1 end end
    end
  end
end
local function startDay(G, E, day)
  local a = DAYS[day]
  C.day = day; C.pol = FULL[day]; C.count = a.men[1]; setMen(day)
  a.onWave = function(G, E, k)
    S.play('bell', 0.35, 0.6)
    C.count = a.men[k]; fall(G)
    if LINES[day][k][1] then E.say(LINES[day][k]) end
  end
  a.onEnd = function(G, E)
    C.count = a.men[4]; fall(G); S.play('fanfare', 0.3, 0.8); E.q = {}
    for _, n in ipairs(C.men) do if not n.fallen and not n.hidden then n.cheer = true end end
    if day == 1 then
      G.flags.sb_d1 = true
      E.say{{SO, 'No queda pólvora, capitán.'}, {M, 'Ellos sí tienen. Voy a por un barril.'}}
      E.setGoal('Cruza el barranco hasta su campamento', {x=9000, y=1240}, 'Barranco')
    elseif day == 2 then
      G.flags.sb_d2 = true
      E.say{{SO, 'Con esta niebla nadie verá el paso.'}, {M, 'Encenderé la hoguera de la peña.'}}
      E.setGoal('Sube a la peña y enciende la señal', {x=3100, y=40}, 'Señal')
    else
      C.silent = 0
      E.say{{SO, 'Se van, capitán. Se van.'}, {M, '¿Cuántos quedamos?'}, {SO, 'Diecisiete.'}}
    end
  end
  a.delay = 2
  B.start(C, a)
end

-- fundido en blanco hasta otra parte del recuerdo
local function jump(x, y, card, fn) C.fade = {t=0, x=x, y=y, card=card, fn=fn} end

local function camp(G, E)
  if C.campSeen then return end
  C.campSeen = true
  E.say{{EN, '¿Quién va?'}}
  E.setGoal('Llega hasta el barril de pólvora', {x=11650, y=1240}, 'Pólvora')
end
C.triggers = {
  {id='hoguera', x0=530, x1=1200, y0=Y - 10, y1=Y + 10, fn=function(G, E)
    E.say{{U, '¿De dónde sale esa lista de nombres?'}, {M, 'De un paso en la nieve. Santa Brígida.'}, {U, 'Cuéntamelo.'}}
    C.ask = true; E.setGoal('Cuéntaselo: ve hacia la oscuridad', {x=1500, y=1240}, 'Recuerdo')
  end},
  {id='dia1', x0=4300, x1=7300, y0=Y - 10, y1=Y + 10, fn=function(G, E)
    E.q = {}
    E.say{{M, 'Tenemos orden de aguantar hasta que llegue el socorro.'}, {NU, 'Sesenta hombres, mi capitán. Y un barril de pólvora.'}}
    E.setGoal('Defiende el paso')
    E.note('Da un tajo en un puesto de tiro y tus hombres disparan a todos los de delante. Gasta pólvora', 8)
    startDay(G, E, 1)
  end},
  {id='noche', x0=7500, x1=7700, y0=Y - 10, y1=Y + 10, fn=function(G, E)
    E.say{{NU, 'Os cubro desde aquí. Volved con ese barril.'}}
    E.note('Al campamento se llega por las sogas o bajando al arroyo helado', 7)
  end},
  {id='campamento', x0=8900, x1=9250, y0=Y - 10, y1=Y + 10, fn=camp},
  {id='campamento2', x0=10500, x1=11300, y0=Y - 10, y1=Y + 10, fn=camp},
  {id='cerrojo', x0=11100, x1=11300, y0=Y - 10, y1=Y + 10, cond=function(G) return not G.flags.polv end, fn=function(G, E)
    E.note('El polvorín está cerrado. Su cerrojo se abre desde la atalaya del campamento', 7)
  end},
  {id='barril', x0=11540, x1=11780, y0=Y - 10, y1=Y + 10, fn=function(G, E)
    C.barrel = true; S.play('check', 0.6, 0.8)
    E.say{{M, 'Pesa. Mejor.'}}
    E.setGoal('Vuelve al paso con el barril', {x=7250, y=1240}, 'Paso')
    E.note('Desde la atalaya baja una maroma hasta el paso', 7)
  end},
  {id='vuelta', x0=6800, x1=7400, y0=Y - 10, y1=Y + 10, cond=function() return C.barrel end, fn=function(G, E)
    E.q = {}; E.setGoal(nil)
    jump(5800, Y, 'Segundo día', function(G, E)
      C.barrel = false; H.put(C.nuno, 5960, Y, -1); C.count = 47; setMen(2)
      E.say{{NU, 'Bajo yo a buscar el socorro, mi capitán.'}, {M, 'Corre, Nuño. Te esperamos.'}}
      C.nunoGo = true
    end)
  end},
  {id='pena', x0=3700, x1=4100, y0=Y - 10, y1=Y + 10, fn=function(G, E)
    E.say{{M, 'Si Nuño ve el fuego, sabrá que seguimos aquí.'}}
    E.note('A la peña se sube por el despeñadero o por dentro de la ermita', 7)
  end},
  {id='dia3', x0=4300, x1=7300, y0=Y - 10, y1=Y + 10, cond=function() return C.d3 and not C.fade end, fn=function(G, E)
    E.q = {}
    E.say{{SO, 'Se acabó la pólvora. Quedamos veintiséis.'}, {M, 'Tenemos espadas.'}}
    E.setGoal('Aguanta')
    startDay(G, E, 3)
  end},
}

---------------------------------------------------------------- la salva
local function ahead(G, lv)
  local n = 0
  for _, e in ipairs(G.enemies) do if e.lance and e.state ~= 'dead' and abs(e.y + e.h - Y) < 200 then local d = (e.x + e.w/2 - lv.x)*(lv.dirs[C.day] or 1); if d > 30 and d < 1500 then n = n + 1 end end end
  return n
end
local function salva(G, E, lv)
  G.flagT[lv.id] = 4.5                                 -- lo que tardan en cargar
  local dir = lv.dirs[C.day] or 1
  if not C.lance or C.lance == CIMA or C.pol <= 0 then
    if C.day == 3 then E.note('No queda pólvora', 3) end
    G.flagT[lv.id] = 1; return
  end
  C.pol = C.pol - 1; C.shotT, C.shot = 0.9, lv; lv.dir = dir
  S.play('thunder', 0.8, 1.7); S.play('thud', 0.8, 0.7); G.shake = 12; G.flash = 0.18
  for _, e in ipairs(G.enemies) do
    if e.lance and e.state ~= 'dead' and abs(e.y + e.h - Y) < 200 then
      local d = (e.x + e.w/2 - lv.x)*dir
      if d > 30 and d < 1500 then
        e.hp = e.hp - 3; e.guard = 0; e.flash = 0.14
        if e.hp <= 0 then G.slay(e, dir); e.lance = nil else e.state = 'stun'; e.t = -0.6 end
      end
    end
  end
  if C.pol == 0 then E.note('Se acabó la pólvora de hoy', 3) end
end

C.on = {
  lever = function(G, E, lv)
    if lv.post then salva(G, E, lv)
    elseif lv.id == 'polv' then
      local gs = {}; for _, s in ipairs(G.L.solids) do if s.kind == 'gate' and s.lever == 'polv' then gs[#gs+1] = s end end
      if gs[1] then G.peek = {x=gs[1].x + 20, y=gs[1].y + 120, gates=gs, t=0} end
      E.note('El cerrojo del polvorín queda abierto', 4)
    elseif lv.id == 'sb_fuego' then
      E.q = {}; E.say{{M, 'Arde. Que se vea desde el valle.'}, {EN, '¡Apagad ese fuego!'}}
      E.setGoal('Defiende la hoguera')
      CIMA.onEnd = function(G, E)
        E.setGoal(nil); E.say{{M, 'Vamos, Nuño. Mira hacia arriba.'}}
        C.wait = 3.2
      end
      CIMA.delay = 1.6
      B.start(C, CIMA)
    end
  end,
  respawn = function(G, E)
    C.fade = nil
    B.retry(C, G)
    if C.lance and C.lance ~= CIMA then C.pol = FULL[C.day] end
  end,
  door = function() return true end,
}
C.allNames = H.allNames
C.IN, C.OUT = {{-1e6, 1e6}}, {{-400, 1800}}

function C.setup(G, E)
  E.goal = nil
  C.urraca = E.npc('urraca', 920, Y, 'idle', -1)
  C.nuno = E.npc('guard', 4740, Y, 'idle', 1); C.nuno.skin = 'nuno'
  C.men = {}
  for i = 1, 10 do C.men[i] = E.npc(i % 3 == 0 and 'halberd' or (i % 3 == 1 and 'guard' or 'archer'), MX[1][i], Y, 'idle', 1); C.men[i].skin = ({'gris', 'mosquetero', false})[i % 3 + 1] or nil; C.men[i].fallen = nil end
  C.nuno.post = nil
  C.lance, C.fade, C.day, C.pol, C.count, C.shotT, C.shot, C.barrel, C.nunoGo, C.wait, C.silent, C.ask = nil, nil, 0, 0, 60, 0, nil, false, false, nil, nil, false
  C.d3, C.campSeen = nil, nil
  C.cp, C.wp, C.bt, C.room = 1, 1, {}, nil
  local L = G.L; L.checkpoints[1].x, L.checkpoints[1].y = L.cps[1][1], L.cps[1][2]
  E.setGoal('Siéntate junto al fuego', {x=920, y=1240}, 'Hoguera')
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  B.dress(G, {guard={'valon'}, halberd={'valon2'}})
  C.shotT = max(0, C.shotT - dt)
  if pcx < 1800 then H.scene('camino', 'chicharras')
  elseif C.lance then H.scene(C.day == 3 and 'brigida' or 'asedio', 'ventisca')
  elseif pcx > 7400 then H.scene('sigilo', 'ventisca') else H.scene('brigida', 'ventisca') end
  SA.track(G)
  -- bajo techo no nieva (fondo.lua lo decide por L.indoor)
  local rm = SA.room(G.L, pcx, feet - 40)
  G.L.indoor = (rm and DENTRO[rm[6] or '']) and C.IN or C.OUT
  -- se vuelve al último sitio seguro que has pisado, en cualquier orden
  local L = G.L
  if not p.dead and not C.fade then
    for i, c in ipairs(L.cps) do
      if i ~= C.cp and p.ground and abs(pcx - c[1]) < 60 and abs(feet - c[2]) < 6 then
        C.cp = i; L.checkpoints[1].x, L.checkpoints[1].y = c[1], c[2]
        if i > 2 then G.cpFlash = 1.2; S.play('check', 0.4) end
      end
    end
  end

  -- de la hoguera al recuerdo
  if C.ask and not C.fade and pcx > 1400 and not E.line and not E.q[1] then
    C.ask = false; E.setGoal(nil); jump(4700, Y, 'Santa Brígida. Primer día')
  end
  if C.fade then
    local f = C.fade
    local was = f.t
    f.t = f.t + dt
    if was < 0.8 and f.t >= 0.8 then
      H.put(p, f.x, f.y, 1); G.snapCamera(); p.inv = max(p.inv, 1.5)
      C.cp = 0; L.checkpoints[1].x, L.checkpoints[1].y = f.x, f.y
      if f.fn then f.fn(G, E) end
    end
    if f.t > 3.4 then C.fade = nil end
  end
  -- Nuño se va a por el socorro y empieza el segundo día
  if C.nunoGo and not C.fade and not E.line and not E.q[1] then
    C.nunoGo = false
    E.walk(C.nuno, {{5960, Y}, {4240, Y}}, 330, function(n) n.hidden = true end)
    E.setGoal('Defiende el paso por los dos lados'); startDay(G, E, 2)
  end
  if C.wait then
    C.wait = C.wait - dt
    if C.wait <= 0 then C.wait = nil; C.count = 26; setMen(3); C.d3 = true; jump(5800, Y, 'Tercer día') end
  end
  if C.silent and not E.line and not E.q[1] then
    C.silent = C.silent + dt
    if C.silent > 1.2 and not C.fade then
      C.silent = nil
      jump(1060, Y, 'Nadie subió a buscarlos', function(G, E) H.put(C.urraca, 920, Y, 1); p.face = -1; C.fin = 1.6; E.setGoal(nil) end)
    end
  end
  if C.fin and not C.fade then C.fin = nil; E.q = {}; E.play('final') end
  for _, n in ipairs(C.men) do soldier(G, E, n, dt, C.lance ~= nil and C.lance ~= CIMA) end
  if C.nuno and not C.nuno.hidden then C.nuno.post = C.nuno.post or 4740; soldier(G, E, C.nuno, dt, C.lance ~= nil) end
  B.step(C, G, E, dt)
end

---------------------------------------------------------------- autómata
-- RUTA=sogas (por las sogas, vuelta por la maroma, y a la peña por la ermita) o cueva (por el arroyo y la cueva, ida y vuelta, y
-- a la peña por el despeñadero). Los tres días los pelea como siempre (B.bot) y ordena las salvas.
local ATALAYA = {{x=10050, y=1150, hop=10050}, {x=9850, y=1010, from=9990}, {x=10050, y=870, from=9910}, {x=9850, y=720, from=9990}, {x=9850, y=560, hop=9850}}
local BAJA = {{x=10300, y=1300, down=10260}}
local POLV = {{x=10700, y=1300}, {x=11200, y=1300}, {x=11650, y=1300}, {x=11200, y=1300}, {x=10700, y=1300}}
local ERMITA = {{x=4050, y=1300}, {x=3250, y=1300}, {x=2950, y=1180, hop=2950}, {x=3050, y=1060, from=2975}, {x=3200, y=800, up={3050, 1}}, {x=3540, y=800},
  {x=3600, y=100, chim=1, cx=3955}, {x=3300, y=100}, {x=3050, y=100, hit='sb_fuego'}}
local RISCO = {{x=4050, y=1300}, {x=2760, y=1300}, {x=2550, y=1150, hop=2550}, {x=2250, y=1010, from=2470}, {x=2010, y=870, from=2170}, {x=2630, y=870},
  {x=2650, y=715, hop=2650}, {x=2415, y=565, from=2610}, {x=2165, y=415, from=2350}, {x=2415, y=265, from=2230}, {x=2800, y=100, from=2480}, {x=2950, y=100},
  {x=3050, y=100, hit='sb_fuego'}}
local SUBE = {{x=8100, y=2100}, {x=7770, y=1970, hop=7770}, {x=7930, y=1830, from=7830}, {x=7770, y=1690, from=7870}, {x=7930, y=1550, from=7830}, {x=7770, y=1415, from=7870},
  {x=7600, y=1300, from=7710}}
C.routes = {
  sogas = SA.join({{x=1450, y=1300}, {x=5000, y=1300}, {x=7600, y=1300}, {x=9050, y=1300}, {x=9700, y=1300}}, ATALAYA, {{x=10050, y=560, hit='polv'}}, BAJA, POLV,
    {{x=10300, y=1300}}, ATALAYA, {{x=7580, y=760}, {x=7450, y=760}, {x=7100, y=1300, down=7385}, {x=5800, y=1300}}, ERMITA),
  cueva = SA.join({{x=1450, y=1300}, {x=5000, y=1300}, {x=7600, y=1300}, {x=8100, y=2100, down=8060}, {x=9200, y=2100}, {x=10800, y=2100},
    {x=10700, y=1300, chim=1, cx=11045}, {x=10700, y=1300}, {x=10300, y=1300}}, ATALAYA, {{x=10050, y=560, hit='polv'}}, BAJA, POLV,
    {{x=10995, y=2100, down=10995}}, SUBE, {{x=7450, y=1300}, {x=7000, y=1300}, {x=5800, y=1300}}, RISCO),
}
local RUTA = os.getenv('RUTA') or 'sogas'
function C.bot(G, I)
  local p = G.p
  if p.dead then return false end
  local cx, feet = p.x + p.w/2, p.y + p.h
  if C.fade or C.nunoGo or C.wait or C.silent or C.fin then I.mx = 0; return true end
  if C.ask and cx > 1440 then I.mx = 0; return true end
  -- los puestos de tiro: si hay varios delante y ninguno encima, va y ordena la salva
  if C.lance and C.lance ~= CIMA and C.pol > 0 then
    local near = false
    for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and abs(e.x - p.x) < 170 then near = true end end
    if not near then
      for _, lv in ipairs(G.L.levers) do
        if lv.post and not G.flags[lv.id] and ahead(G, lv) >= 2 and abs(lv.x - cx) < 1200 then
          if abs(lv.x - cx) > 45 then I.mx = lv.x > cx and 1 or -1; if p.ground and abs(p.vx) < 40 then I.jumpP = true; I.jump = true end; return true end
          p.face = lv.x > cx and 1 or -1; I.mx = 0; if G.t % 0.3 < 0.02 then I.atkP = true end; return true
        end
      end
    end
  end
  if C.lance then
    if B.bot(C, G, I) then return true end
    -- cuerpo a cuerpo (lo del autómata general, sin irse a por los puestos de tiro)
    I.mx = 0
    for _, b in ipairs(G.bolts) do if b.from == 'enemy' and abs(b.x - cx) < 95 and abs(b.y - (p.y + 40)) < 80 and (b.x - cx)*b.vx < 0 then I.parryP = true end end
    local near
    for _, e in ipairs(G.enemies) do
      local d = e.x + e.w/2 - cx
      if e.state ~= 'dead' and e.state ~= 'kneel' and abs(d) < (e.kind == 'halberd' and 190 or 150) and abs(e.y + e.h - feet) < 100 then near = e; break end
    end
    if near and p.ground then
      local d = near.x + near.w/2 - cx
      I.mx = abs(d) > 90 and (d > 0 and 1 or -1) or 0
      if near.state == 'windup' and near.wind and near.t > near.wind - 0.1 then I.parryP = true; I.mx = 0
      elseif near.state ~= 'strike' then
        C.bt.atk = (C.bt.atk or 0) - 1/120
        if C.bt.atk <= 0 then I.atkP = true; C.bt.atk = 0.16; if I.mx == 0 then p.face = d > 0 and 1 or -1 end end
      end
    end
    return true
  end
  -- las sogas del barranco (hacia el campamento), como en los demás capítulos
  if RUTA == 'sogas' and not C.barrel and not G.flags.polv and feet < 1310 then
    if p.swing then I.mx = 1; I.jump = true; return true end
    local SO = require 'soltura'
    if p.bar or p.barLast then return SO.bot(G, I) end
    if cx > 7600 and cx < 8900 and SO.bot(G, I) then return true end
  end
  return SA.bot(C, G, I, C.routes[RUTA] or C.routes.sogas)
end

---------------------------------------------------------------- dibujo propio
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end
local function fire(A, t, x, y, k)
  local T = K.tb
  T.spr('fireon', x, y + 6, 112*k, nil, 0.5, 1)
  for i = -1, 1 do
    local w = (i == 0 and 74 or 50)*k*(1 + 0.06*sin(t*12 + i*2))
    T.spr('fl'..(floor(t*9 + i*1.7 + x) % 4 + 1), x + i*20*k, y - 8, w*((floor(t*4 + i) % 2 == 0) and 1 or -1), w*1.05, 0.5, 1)
  end
  glow(A, x, y - 50, 260*k, 0.42 + 0.05*sin(t*9), 1, 0.55, 0.2)
end
-- lámina de cada sala cubierta (las de cielo abierto dejan ver la sierra del tema): {lámina, recorte de arriba, suelo pintado, brillo}
local FONDO = {cueva={'fondo_cuevahielo', 0, 0.25, 0.95}, ermita={'fondo_ermita', 0, 0.21, 0.9}, trasera={'fondo_polvorin', 0, 0.19, 0.95}, polvorin={'fondo_polvorin', 0, 0.19, 0.95, 560}}
local order
function C.back(G, E, t, A)
  local T, L, v = K.tb, G.L, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function D(name, x, y, w, h, m) if on(x - 400, x + 400) and v.y1 > y - 500 and v.y0 < y + 100 then T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.85) end end
  if not order then order = {}; for _, r in ipairs(L.rooms) do order[#order+1] = r end; table.sort(order, function(a, b) return a[5] > b[5] end) end
  local function clip(x0, y0, x1, y1, fn)
    local ax, ay = lg.transformPoint(x0, y0); local bx, by = lg.transformPoint(x1, y1)
    local sx, sy, sw, sh = lg.getScissor(); lg.intersectScissor(ax, ay, bx - ax, by - ay); fn(); lg.setScissor(sx, sy, sw, sh)
  end
  for _, r in ipairs(order) do
    local x0, y0, x1, y1, k = r[2], r[3], r[4], r[5], r[6]
    if x1 > v.x0 and x0 < v.x1 and y1 > v.y0 - 60 and y0 < v.y1 then
      local f = FONDO[k or '']
      if k == 'hoguera' then
        -- la noche en el camino: la lámina del camino real, casi a oscuras
        clip(x0, y0, x1, y1 + 40, function()
          lg.setColor(0.03, 0.03, 0.07); lg.rectangle('fill', x0, y0, x1 - x0, y1 - y0 + 40)
          T.backdrop('fondo_camino', x0, x1, y1 + 100 - 700, 700, 0.2, 160)
        end)
        D('oak', 1350, y1 + 6, nil, 420, 0.3); D('mules', 630, y1 + 6, nil, 150, 0.45)
        fire(A, t, 780, y1 + 2, 1)
      elseif k == 'paso' then
        clip(x0, y0, x1, y1 + 40, function() T.backdrop('fondo_brigida', x0, x1, y1 + 60 - 620, 620, C.day == 3 and 0.7 or 0.9, 200) end)
        D('snowtent', 4450, y1 + 6, nil, 180); D('burgundy', 4720, y1 + 6, nil, 220); D('kegs', 4940, y1 + 6, 110); D('cannon9', 5750, y1 + 6, 190)
        D('balls', 6290, y1 + 2, 80); D('snowtent', 6900, y1 + 6, nil, 170, 0.7); D('relics', 6600, y1 + 6, 190, nil, 0.8)
      elseif f then
        local h = (y1 - y0)/(1 - f[2] - f[3])
        clip(x0, y0, x1, y1 + 40, function() T.backdrop(f[1], x0 - (f[5] or 0), x1, y0 - f[2]*h, h, f[4] or 0.9) end)
      elseif not k or DENTRO[k] then
        lg.setColor(0.06, 0.07, 0.1); lg.rectangle('fill', x0, y0, x1 - x0, y1 - y0)
      end
      if k == 'campamento' then
        D('snowtent', 9120, y1 + 6, nil, 170, 0.7); D('snowtent', 9420, y1 + 6, nil, 180, 0.7); D('cannon9', 10290, y1 + 6, -190, nil, 0.75); D('snowbush', 9000, y1 + 6, 130)
      elseif k == 'polvorin' then
        D('kegs', 11480, y1 + 4, 110, nil, 0.8); D('kegs', 11740, y1 + 4, -110, nil, 0.7)
        if not C.barrel and not G.flags.sb_2 and C.day < 2 then D('kegs', 11650, y1 + 4, 120, nil, 1); glow(A, 11650, y1 - 40, 70 + 6*sin(t*4), 0.4) end
      elseif k == 'senda' then D('snowbush', 3900, 1306, 130); D('snowbush', 2780, 1306, -120)
      end
    end
  end
  -- los macizos: roca, con su sombra
  for i, s in ipairs(L.solids) do
    if s.mass then
      local a, b, c, d = max(s.x, v.x0 - 8), max(s.y, v.y0 - 8), min(s.x + s.w, v.x1 + 8), min(s.y + s.h, v.y1 + 8)
      if c > a and d > b then
        if not K.fill('rock', a, b, c - a, d - b, 'rock', 1, 0, 0, 300) then K.col('rock'); lg.rectangle('fill', a, b, c - a, d - b) end
        lg.setColor(0.03, 0.04, 0.08, 0.38); lg.rectangle('fill', a, b, c - a, d - b)
      end
    end
  end
  -- carámbanos bajo cada techo y manto de nieve en cada suelo a cielo abierto
  for _, e in ipairs(L.roofs) do
    if e[2] > v.x0 and e[1] < v.x1 and e[3] > v.y0 - 40 and e[3] < v.y1 + 10 then
      lg.setColor(0.8, 0.86, 0.95, 0.85)
      for x = floor(max(e[1], v.x0)/26)*26, min(e[2], v.x1), 26 do
        local hv = K.hash(x, e[3], 3)
        if hv > 0.45 and x > e[1] + 4 and x < e[2] - 4 then lg.polygon('fill', x - 3, e[3], x + 3, e[3], x, e[3] + 8 + hv*24) end
      end
    end
  end
  for _, e in ipairs(L.lips) do
    if e[2] > v.x0 and e[1] < v.x1 and e[3] > v.y0 - 20 and e[3] < v.y1 + 20 then
      local r = SA.room(L, (e[1] + e[2])/2, e[3] - 10)
      local inside = not r or DENTRO[r[6] or '']
      if inside then lg.setColor(0.2, 0.2, 0.24); lg.rectangle('fill', e[1], e[3], e[2] - e[1], 5)
      else
        lg.setColor(0.86, 0.9, 0.98); lg.rectangle('fill', e[1] - 4, e[3] - 5, e[2] - e[1] + 8, 13, 6, 6)
        lg.setColor(0.69, 0.72, 0.8); lg.rectangle('fill', e[1] - 4, e[3] + 6, e[2] - e[1] + 8, 2)
      end
    end
  end
  -- los suelos de losa: roca con nieve, o hielo
  for _, s in ipairs(L.solids) do
    if s.slab and s.x < v.x1 and s.x + s.w > v.x0 and s.y < v.y1 and s.y > v.y0 - 40 then
      if not K.fill('rock', s.x, s.y, s.w, s.h, 'rock', 1, 0, 0, 300) then K.col('rock'); lg.rectangle('fill', s.x, s.y, s.w, s.h) end
      if not s.ice then
        if s.y < 1500 then lg.setColor(0.86, 0.9, 0.98); lg.rectangle('fill', s.x, s.y - 5, s.w, 12, 5, 5) else lg.setColor(0.24, 0.25, 0.3); lg.rectangle('fill', s.x, s.y, s.w, 5) end
      end
    end
  end
end
function C.draw(G, E, t, A, x0, x1)
  local T, p = K.tb, G.p
  P.draw(G, x0, x1)
  for _, s in ipairs(G.L.solids) do if s.shelf and s.x < x1 and s.x + s.w > x0 then T.spr('snowbridge', s.x + s.w/2, s.y - 9, s.w + 26, 50, 0.5, 0) end end
  for _, z in ipairs(G.L.cornisas or {}) do if z[1] < x1 and z[2] > x0 then local n = math.ceil((z[2] - z[1])/230); local w = (z[2] - z[1])/n; for k = 0, n-1 do T.spr('snowbridge', z[1] + (k + 0.5)*w, z[3] - 12, (w + 16)*(k % 2 == 0 and 1 or -1), 48, 0.5, 0) end end end
  for _, s in ipairs(G.L.solids) do if s.ice and s.x < x1 and s.x + s.w > x0 then local n = math.ceil(s.w/210); local w = s.w/n; for k = 0, n-1 do T.spr('ice', s.x + (k + 0.5)*w, s.y - 6, (w + 14)*(k % 2 == 0 and 1 or -1), 52, 0.5, 0) end end end
  -- los puestos de tiro: un parapeto con mosquetes y la bandera de la orden
  for _, lv in ipairs(G.L.levers) do
    if lv.x > x0 - 300 and lv.x < x1 + 300 then
      if lv.post then
        local dir = lv.dirs[max(1, C.day)] or 1
        T.spr('swivel', lv.x, lv.gy + 4, 96*dir, nil, 0.5, 1)
        local ready = not G.flags[lv.id] and C.pol > 0 and C.lance and C.lance ~= CIMA
        if ready then glow(A, lv.x, lv.y - 10, 60 + 6*sin(t*4), 0.45) end
        if C.shot == lv and C.shotT > 0 then
          local k = 1 - C.shotT/0.9
          for i = 0, 6 do
            local sx = lv.x - 260 + i*75 + dir*(40 + 170*k)
            if C.shotT > 0.78 then glow(A, sx, lv.gy - 58, 70, 0.9, 1, 0.8, 0.5) end
            lg.setColor(0.9, 0.92, 0.96, 0.6*(1 - k)); lg.circle('fill', sx, lv.gy - 62 - 34*k, 16 + 56*k)
          end
        end
      elseif lv.fire then
        if G.flags[lv.id] then fire(A, t, lv.x, lv.gy, 1.5) else T.spr('fireoff', lv.x, lv.gy + 6, 150, nil, 0.5, 1); glow(A, lv.x, lv.gy - 40, 60 + 8*sin(t*4), 0.3) end
      end
    end
  end
  if C.barrel then T.spr('cask', p.x + p.w/2 - p.face*18, p.y + 66, 40, nil, 0.5, 1) end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
function C.overlay(G, E, t, A)
  local W, p = G.W, G.p
  if p.x > 7400 and not (C.fade and C.fade.t > 0.8) then lg.setColor(0.02, 0.04, 0.15, 0.4); lg.rectangle('fill', 0, 0, W, 720) end
  if p.x > 1800 then lg.setColor(0.86, 0.91, 0.98, 0.4); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54) end
  local function put(f, s, x, y, w, al, a) lg.setFont(f); lg.setColor(0.03, 0.02, 0.06, 0.8*a); lg.printf(s, x + 2, y + 2, w, al); lg.setColor(1, 0.92, 0.75, a); lg.printf(s, x, y, w, al) end
  if C.lance and C.day > 0 and C.lance ~= CIMA then
    put(A.fText, C.count..' hombres', W/2 - 300, 62, 290, 'right', 1)
    for i = 1, FULL[C.day] do
      lg.setColor(0.05, 0.03, 0.05, 0.8); lg.circle('fill', W/2 + 26 + i*24, 80, 9.5)
      if i <= C.pol then lg.setColor(1, 0.72, 0.3); lg.circle('fill', W/2 + 26 + i*24, 80, 7) end
    end
    if FULL[C.day] == 0 then put(A.fText, 'Sin pólvora', W/2 + 20, 62, 290, 'left', 0.8) end
  elseif G.st == 'play' and not C.fade then
    local r = SA.room(G.L, p.x + 14, p.y + 60); if r then C.room = r[1] end
    if C.room then lg.setFont(A.fSmall); lg.setColor(0.04, 0.03, 0.03, 0.7); lg.printf(C.room, 1, 51, W, 'center'); lg.setColor(0.95, 0.9, 0.8, 0.9); lg.printf(C.room, 0, 50, W, 'center') end
  end
  if C.fade then
    local f = C.fade
    local a = f.t < 0.8 and f.t/0.8 or max(0, 1 - (f.t - 2.2)/1.2)
    lg.setColor(0.93, 0.95, 0.98, min(1, a)); lg.rectangle('fill', 0, 0, W, 720)
    if f.card then lg.setFont(A.fBig); lg.setColor(0.16, 0.12, 0.16, min(1, a)); lg.printf(f.card, 0, 320, W, 'center') end
  end
  lg.setColor(1, 1, 1)
end
return C
