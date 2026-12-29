-- Capítulo 7: Santa Brígida. Guion, sucesos y dibujo propio sobre brigida.lua. BORRADOR EN GRIS (2.71).
-- Noviembre de 1625. Coherencia: sesenta hombres, orden de aguantar hasta que llegue el socorro; Nuño baja a buscarlo y no vuelve
-- (Montiel lo cuenta entre los muertos: 43); quedan diecisiete. Vela no estaba. La Urraca oye aquí por primera vez el nombre de Nuño.
-- Mecánica nueva: la salva (L.levers con post): un tajo en el puesto y los hombres disparan a todos los que haya delante. Gasta pólvora.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local B = require 'borrador'
local P = require 'solturaP'
local C = {}
local lg = love.graphics
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, NU, SO, EN = 'MONTIEL', 'LA URRACA', 'NUÑO', 'SOLDADO', 'ENEMIGO'
local say = H.say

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
local Y = 560
local FULL = {8, 6, 0}                                 -- salvas que hay cada día (el segundo, las del barril)
local DAYS = {
  {id='sb_1', x0=1960, x1=5080, y=Y, gap=2.2, men={60, 55, 51, 47}, waves={
    {{kind='guard', x=4900}, {kind='guard', x=5000}, {kind='guard', x=5070}, {kind='guard', x=4820}},
    {{kind='guard', x=4900}, {kind='halberd', x=5000}, {kind='guard', x=5070}, {kind='guard', x=4820}, {kind='guard', x=4760}},
    {{kind='guard', x=4900}, {kind='halberd', x=5000}, {kind='guard', x=5070}, {kind='guard', x=4820}, {kind='guard', x=1990}, {kind='guard', x=2060}},
  }},
  {id='sb_2', x0=13560, x1=16880, y=Y, gap=2.2, men={47, 40, 33, 26}, waves={
    {{kind='guard', x=16700}, {kind='guard', x=16780}, {kind='halberd', x=16860}, {kind='guard', x=13600}, {kind='guard', x=13700}},
    {{kind='guard', x=13600}, {kind='guard', x=13700}, {kind='halberd', x=13800}, {kind='guard', x=16860}, {kind='guard', x=16780}},
    {{kind='halberd', x=13600}, {kind='guard', x=13700}, {kind='guard', x=13800}, {kind='halberd', x=16860}, {kind='guard', x=16780}, {kind='guard', x=16700}},
  }},
  {id='sb_3', x0=23060, x1=26300, y=Y, gap=2.6, men={26, 22, 19, 17}, waves={
    {{kind='guard', x=26200}, {kind='halberd', x=26100}, {kind='guard', x=26000}, {kind='guard', x=23100}},
    {{kind='guard', x=23100}, {kind='halberd', x=23200}, {kind='guard', x=26200}, {kind='halberd', x=26100}},
    {{kind='halberd', x=26200, skin='hachero', hp=5}, {kind='guard', x=26100}, {kind='guard', x=26000}, {kind='halberd', x=23100, skin='hachero', hp=5}, {kind='guard', x=23200}},
  }},
}
local CIMA = {id='sb_cima', x0=21500, x1=22440, y=-220, gap=1.4, waves={
  {{kind='guard', x=21560, up=420}, {kind='guard', x=22350, up=420}},
  {{kind='guard', x=21560, up=420}, {kind='halberd', x=22350, up=420}, {kind='guard', x=21750, up=420}},
}}
local LINES = {
  {{{EN, '¡Adelante! ¡El paso es nuestro!'}}, {{SO, '¡Vuelven! ¡Son más!'}}, {{SO, '¡Capitán, por detrás también!'}}},
  {{{SO, '¡Vienen por los dos lados!'}}, {}, {{M, '¡Aguantad! ¡Nuño traerá el socorro!'}}},
  {{}, {{SO, 'No viene nadie, capitán.'}}, {{M, 'Entonces lo haremos solos.'}}},
}
local MX = {{2500, 2580, 2670, 2760, 2840, 3560, 3640, 3720, 3820, 4080}, {14600, 14690, 14780, 14880, 15040, 15380, 15720, 15800, 15890, 16000}, {24000, 24090, 24180, 24420, 24520, 24720, 24800, 24900, 25000, 25100}}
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
      n.vx = (dx > 0 and 1 or -1)*sp; n.x = n.x + n.vx*dt; n.runPh = (n.runPh or 0) + sp*dt/27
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
      E.setGoal('Cruza el barranco hasta su campamento', {x=6950, y=500}, 'Barranco')
    elseif day == 2 then
      G.flags.sb_d2 = true
      E.say{{SO, 'Con esta niebla nadie verá el paso.'}, {M, 'Encenderé la hoguera de la peña.'}}
      E.setGoal('Sube a la peña y enciende la señal', {x=22050, y=-280}, 'Señal')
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

C.triggers = {
  {id='hoguera', x0=230, x1=900, y0=550, y1=570, fn=function(G, E)
    E.say{{U, '¿De dónde sale esa lista de nombres?'}, {M, 'De un paso en la nieve. Santa Brígida.'}, {U, 'Cuéntamelo.'}}
    C.ask = true; E.setGoal('Cuéntaselo: ve hacia la oscuridad', {x=1200, y=500}, 'Recuerdo')
  end},
  {id='dia1', x0=2000, x1=5000, y0=550, y1=570, fn=function(G, E)
    E.q = {}
    E.say{{M, 'Tenemos orden de aguantar hasta que llegue el socorro.'}, {NU, 'Sesenta hombres, mi capitán. Y un barril de pólvora.'}}
    E.setGoal('Defiende el paso')
    E.note('Da un tajo en un puesto de tiro y tus hombres disparan a todos los de delante. Gasta pólvora', 8)
    startDay(G, E, 1)
  end},
  {id='noche', x0=5260, x1=5700, y0=550, y1=570, say={{NU, 'Os cubro desde aquí. Volved con ese barril.'}}},
  {id='campamento', x0=8900, x1=9200, y0=-50, y1=-30, fn=function(G, E)
    E.say{{EN, '¿Quién va?'}}
    E.setGoal('Llega hasta el barril de pólvora', {x=10150, y=-100}, 'Pólvora')
  end},
  {id='barril', x0=10080, x1=10500, y0=-50, y1=-30, fn=function(G, E)
    C.barrel = true; S.play('check', 0.6, 0.8)
    E.say{{M, 'Pesa. Mejor.'}}
    E.setGoal('Vuelve al paso con el barril', {x=12900, y=500}, 'Paso')
  end},
  {id='vuelta', x0=12860, x1=13090, y0=550, y1=570, fn=function(G, E)
    E.q = {}; E.setGoal(nil)
    jump(13900, Y, 'Segundo día', function(G, E)
      C.barrel = false; H.put(C.nuno, 14060, Y, -1); C.count = 47; setMen(2)
      E.say{{NU, 'Bajo yo a buscar el socorro, mi capitán.'}, {M, 'Corre, Nuño. Te esperamos.'}}
      C.nunoGo = true
    end)
  end},
  {id='pena', x0=17100, x1=17500, y0=550, y1=570, say={{M, 'Si Nuño ve el fuego, sabrá que seguimos aquí.'}}},
  {id='dia3', x0=23300, x1=26000, y0=550, y1=570, cond=function() return not C.fade end, fn=function(G, E)
    E.q = {}
    E.say{{SO, 'Se acabó la pólvora. Quedamos veintiséis.'}, {M, 'Tenemos espadas.'}}
    E.setGoal('Aguanta')
    startDay(G, E, 3)
  end},
}

---------------------------------------------------------------- la salva
local function ahead(G, lv)
  local n = 0
  for _, e in ipairs(G.enemies) do if e.lance and e.state ~= 'dead' and abs(e.y + e.h - Y) < 200 then local d = (e.x + e.w/2 - lv.x)*lv.dir; if d > 30 and d < 1500 then n = n + 1 end end end
  return n
end
local function salva(G, E, lv)
  G.flagT[lv.id] = 4.5                                 -- lo que tardan en cargar
  if C.day ~= lv.day or C.pol <= 0 then
    if C.day == 3 then E.note('No queda pólvora', 3) end
    G.flagT[lv.id] = 1; return
  end
  C.pol = C.pol - 1; C.shotT, C.shot = 0.9, lv
  S.play('thunder', 0.8, 1.7); S.play('thud', 0.8, 0.7); G.shake = 12; G.flash = 0.18
  for _, e in ipairs(G.enemies) do
    if e.lance and e.state ~= 'dead' and abs(e.y + e.h - Y) < 200 then
      local d = (e.x + e.w/2 - lv.x)*lv.dir
      if d > 30 and d < 1500 then
        e.hp = e.hp - 3; e.guard = 0; e.flash = 0.14
        if e.hp <= 0 then G.slay(e, lv.dir); e.lance = nil else e.state = 'stun'; e.t = -0.6 end
      end
    end
  end
  if C.pol == 0 then E.note('Se acabó la pólvora de hoy', 3) end
end

C.on = {
  lever = function(G, E, lv)
    if lv.post then salva(G, E, lv)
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

function C.setup(G, E)
  E.goal = nil
  C.urraca = E.npc('urraca', 620, Y, 'idle', -1)
  C.nuno = E.npc('guard', 2440, Y, 'idle', 1); C.nuno.skin = 'nuno'
  C.men = {}
  for i = 1, 10 do C.men[i] = E.npc(i % 3 == 0 and 'halberd' or (i % 3 == 1 and 'guard' or 'archer'), MX[1][i], Y, 'idle', 1); C.men[i].skin = ({'gris', 'mosquetero', false})[i % 3 + 1] or nil; C.men[i].fallen = nil end
  C.nuno.post = nil
  C.lance, C.fade, C.day, C.pol, C.count, C.shotT, C.shot, C.barrel, C.nunoGo, C.wait, C.silent, C.ask = nil, nil, 0, 0, 60, 0, nil, false, false, nil, nil, false
  E.setGoal('Siéntate junto al fuego', {x=620, y=500}, 'Hoguera')
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  B.dress(G, {guard={'valon'}, halberd={'valon2'}})
  C.shotT = max(0, C.shotT - dt)
  if pcx < 1500 then H.scene('camino', 'chicharras')
  elseif C.lance then H.scene(C.day == 3 and 'brigida' or 'asedio', 'ventisca')
  elseif pcx > 5200 and pcx < 13100 then H.scene('sigilo', 'ventisca') else H.scene('brigida', 'ventisca') end

  -- de la hoguera al recuerdo
  if C.ask and not C.fade and pcx > 860 and not E.line and not E.q[1] then
    C.ask = false; E.setGoal(nil); jump(2300, Y, 'Santa Brígida. Primer día')
  end
  if C.fade then
    local f = C.fade
    local was = f.t
    f.t = f.t + dt
    if was < 0.8 and f.t >= 0.8 then
      H.put(p, f.x, f.y, 1); G.snapCamera(); p.inv = max(p.inv, 1.5)
      for i, c in ipairs(G.L.checkpoints) do if abs(c.x - f.x) < 80 and abs(c.y - f.y) < 40 then G.cp = i end end
      if f.fn then f.fn(G, E) end
    end
    if f.t > 3.4 then C.fade = nil end
  end
  -- Nuño se va a por el socorro y empieza el segundo día
  if C.nunoGo and not C.fade and not E.line and not E.q[1] then
    C.nunoGo = false
    E.walk(C.nuno, {{14060, Y}, {13540, Y}}, 330, function(n) n.hidden = true end)
    E.setGoal('Defiende el paso por los dos lados'); startDay(G, E, 2)
  end
  if C.wait then
    C.wait = C.wait - dt
    if C.wait <= 0 then C.wait = nil; C.count = 26; setMen(3); jump(23500, Y, 'Tercer día') end
  end
  if C.silent and not E.line and not E.q[1] then
    C.silent = C.silent + dt
    if C.silent > 1.2 and not C.fade then
      C.silent = nil
      jump(760, Y, 'Nadie subió a buscarlos', function(G, E) H.put(C.urraca, 620, Y, 1); p.face = -1; C.fin = 1.6; E.setGoal(nil) end)
    end
  end
  if C.fin and not C.fade then C.fin = nil; E.q = {}; E.play('final') end
  for _, n in ipairs(C.men) do soldier(G, E, n, dt, C.lance ~= nil and C.lance ~= CIMA) end
  if C.nuno and not C.nuno.hidden then C.nuno.post = C.nuno.post or 2440; if C.day == 2 and C.nuno.post < 10000 then C.nuno.post = 14060 end; soldier(G, E, C.nuno, dt, C.lance ~= nil) end
  B.step(C, G, E, dt)
end

---------------------------------------------------------------- autómata
C.free = {{5600, 6920}, {10500, 11900}, {18380, 19120}, {20520, 21480}}
function C.bot(G, I)
  local p = G.p
  if p.dead then return false end
  local cx, feet = p.x + p.w/2, p.y + p.h
  if C.fade or C.nunoGo or C.wait or C.silent or C.fin then I.mx = 0; return true end
  if C.ask and cx > 880 then I.mx = 0; return true end
  if p.support and p.support.name == 'tronco' then I.mx = 1; return true end
  if G.L.wind and p.ground and cx > 17430 and cx < 21470 and (abs(G.windNow or 0) > 0.05 or G.windWarn) and p.support and cx > p.support.x + p.support.w - 90 then I.mx = 0; return true end
  -- los puestos de tiro: si hay varios delante y ninguno encima, va y ordena la salva
  if C.lance and C.lance ~= CIMA and C.pol > 0 then
    local near = false
    for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and abs(e.x - p.x) < 170 then near = true end end
    if not near then
      for _, lv in ipairs(G.L.levers) do
        if lv.post and lv.day == C.day and not G.flags[lv.id] and ahead(G, lv) >= 2 and abs(lv.x - cx) < 1200 then
          if abs(lv.x - cx) > 45 then I.mx = lv.x > cx and 1 or -1; if p.ground and abs(p.vx) < 40 then I.jumpP = true; I.jump = true end; return true end
          p.face = lv.x > cx and 1 or -1; I.mx = 0; if G.t % 0.3 < 0.02 then I.atkP = true end; return true
        end
      end
    end
  end
  return B.bot(C, G, I)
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
function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function D(name, x, y, w, h, m) if on(x - 400, x + 400) then T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.85) end end
  if on(-400, 1700) then
    -- la noche en el camino: la lámina del camino real, casi a oscuras
    lg.setColor(0.03, 0.03, 0.07); lg.rectangle('fill', v.x0, v.y0, 1740 - v.x0, v.y1 - v.y0)
    T.backdrop('fondo_camino', -400, 1740, -40, 700, 0.2, 160)
    D('oak', 1050, 566, nil, 420, 0.3); D('mules', 330, 566, nil, 150, 0.45)
    fire(A, t, 480, 562, 1)
  end
  for _, z in ipairs{{1900, 5140}, {13500, 16940}, {23000, 26400}} do if on(z[1], z[2]) then T.backdrop('fondo_brigida', z[1], z[2], 0, 620, z[1] > 20000 and 0.7 or 0.9, 200) end end
  D('snowtent', 2150, 566, nil, 180); D('burgundy', 2420, 566, nil, 220); D('kegs', 2640, 566, 110); D('cannon9', 3450, 566, 190); D('snowtent', 4600, 566, nil, 170, 0.7); D('balls', 3990, 562, 80)
  D('snowbush', 7060, 566, 130); D('snowbush', 8230, 566, -120)
  D('snowtent', 9120, -34, nil, 170, 0.7); D('snowtent', 9420, -34, nil, 180, 0.7); D('cannon9', 9900, -34, -190, nil, 0.75); D('snowtent', 10330, -34, nil, 170, 0.7)
  if not C.barrel and G.p.x < 13000 then D('kegs', 10150, -36, 120, nil, 1) end
  if on(9900, 10500) and not C.barrel then glow(A, 10150, -80, 70 + 6*sin(t*4), 0.4) end
  D('snowtent', 13760, 566, nil, 160, 0.7); D('burgundy', 15100, 566, nil, 230); D('cannon9', 14400, 566, 190, nil, 0.8); D('relics', 16250, 566, 190); D('kegs', 15420, 566, 110)
  D('relics', 23700, 566, 190); D('burgundy', 24350, 566, nil, 220, 0.75); D('relics', 25200, 566, -190); D('cannon9', 25600, 566, -190, nil, 0.7)
end
function C.draw(G, E, t, A, x0, x1)
  local T, p = K.tb, G.p
  if x0 < 1500 then K.fill('plaster', max(x0, -400), 560, 1530 - max(x0, -400), 700, {0.12, 0.1, 0.1}, 1, 0, 0, 512); lg.setColor(0.3, 0.2, 0.12); lg.rectangle('fill', max(x0, -400), 560, 1530 - max(x0, -400), 2) end
  P.draw(G, x0, x1)
  if x1 > 7480 and x0 < 8120 then for k = 0, 1 do T.spr('snowlog', 7500 + 150 + k*300, 550, (k == 0 and 1 or -1)*330, 80, 0.5, 0) end end
  for _, s in ipairs(G.L.solids) do if s.ice and s.x < x1 and s.x + s.w > x0 then local n = math.ceil(s.w/210); local w = s.w/n; for k = 0, n-1 do T.spr('ice', s.x + (k + 0.5)*w, s.y - 6, (w + 14)*(k % 2 == 0 and 1 or -1), 52, 0.5, 0) end end end
  -- los puestos de tiro: un parapeto con mosquetes y la bandera de la orden
  for _, lv in ipairs(G.L.levers) do
    if lv.x > x0 - 300 and lv.x < x1 + 300 then
      if lv.post then
        T.spr('swivel', lv.x, lv.gy + 4, 96*lv.dir, nil, 0.5, 1)
        local ready = not G.flags[lv.id] and C.pol > 0 and C.day == lv.day
        if ready then glow(A, lv.x, lv.y - 10, 60 + 6*sin(t*4), 0.45) end
        if C.shot == lv and C.shotT > 0 then
          local k = 1 - C.shotT/0.9
          for i = 0, 6 do
            local sx = lv.x - 260 + i*75 + lv.dir*(40 + 170*k)
            if C.shotT > 0.78 then glow(A, sx, lv.gy - 58, 70, 0.9, 1, 0.8, 0.5) end
            lg.setColor(0.9, 0.92, 0.96, 0.6*(1 - k)); lg.circle('fill', sx, lv.gy - 62 - 34*k, 16 + 56*k)
          end
        end
      elseif G.flags[lv.id] then fire(A, t, lv.x, lv.gy, 1.5) else T.spr('fireoff', lv.x, lv.gy + 6, 150, nil, 0.5, 1); glow(A, lv.x, lv.gy - 40, 60 + 8*sin(t*4), 0.3) end
    end
  end
  if C.barrel then T.spr('cask', p.x + p.w/2 - p.face*18, p.y + 66, 40, nil, 0.5, 1) end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
function C.overlay(G, E, t, A)
  local W, p = G.W, G.p
  if p.x > 5230 and p.x < 13100 and not (C.fade and C.fade.t > 0.8) then lg.setColor(0.02, 0.04, 0.15, 0.4); lg.rectangle('fill', 0, 0, W, 720) end
  if p.x > 1500 then lg.setColor(0.86, 0.91, 0.98, 0.4); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54) end
  local function put(f, s, x, y, w, al, a) lg.setFont(f); lg.setColor(0.03, 0.02, 0.06, 0.8*a); lg.printf(s, x + 2, y + 2, w, al); lg.setColor(1, 0.92, 0.75, a); lg.printf(s, x, y, w, al) end
  if C.lance and C.day > 0 and C.lance ~= CIMA then
    put(A.fText, C.count..' hombres', W/2 - 300, 62, 290, 'right', 1)
    for i = 1, FULL[C.day] do
      lg.setColor(0.05, 0.03, 0.05, 0.8); lg.circle('fill', W/2 + 26 + i*24, 80, 9.5)
      if i <= C.pol then lg.setColor(1, 0.72, 0.3); lg.circle('fill', W/2 + 26 + i*24, 80, 7) end
    end
    if FULL[C.day] == 0 then put(A.fText, 'Sin pólvora', W/2 + 20, 62, 290, 'left', 0.8) end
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
