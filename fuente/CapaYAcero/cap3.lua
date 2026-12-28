-- Capítulo 3: El Alcázar duerme. Guion, disparadores y sucesos sobre alcazar.lua (ver escena.lua).
-- El dibujo: paredes de fondo y piezas pintadas de cada estancia (C.back) y las velas y la clave (C.draw).
-- Reglas del capítulo (Instrucciones del documento): Inés no miente y solo contesta a lo que se le pregunta; Montiel no
-- pregunta por la flota; Vogel no muere; la clave habla de plata en Toledo y de nada más.
local S = require 'sfx'
local K = require 'kit'
local V = require 'voces'
local C = {}
local abs, min, max, sin, floor = math.abs, math.min, math.max, math.sin, math.floor

local M, U, PI, IN, VO = 'MONTIEL', 'LA URRACA', 'EL PINTOR', 'INÉS', 'VOGEL'
local D = 6000
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c3_arroyo', x=-3070, y=150, name='Mateo Arroyo', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c3_cifuentes', x=-335, y=160, name='Diego Cifuentes', role='Tambor. Quince años.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c3_requena', x=3810, y=300, name='Juan de Requena', role='Cabo de escuadra.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c3_belmonte', x=6860, y=40, name='Antón Belmonte', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO TERCERO', title='El Alcázar duerme', place='Madrid, mayo', goal='robar la clave sin que te vean',
      text='Lo que sabes: la clave del libro se guarda en el Alcázar, donde vive el rey. Con ella sabrás adónde va el dinero de tus muertos. Las minas del agua llevan hasta los sótanos. De noche solo vigila la guardia tudesca.'}},
  },
  final = {
    say(U, 'Esa dama es la hija del marqués de Valdehierro.'),
    say(M, 'Con la clave ya se lee. Aquí dice: plata, guardada en Toledo.'),
    say(U, '¿Toledo? Allí es el Corpus.'),
    say(M, 'Mejor. Habrá gente.'),
    {snd={'bell', 0.8}, title='Capítulo 4', sub='La tarasca'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == PI then return C.pintor end
  if who == IN then return C.ines end
  if who == VO then return C.vogel end
end

---------------------------------------------------------------- utilidades
local GUARD = {kind='guard'}
local TUD = {kind='halberd'}
local function zoneDead(G, z) for _, e in ipairs(G.enemies) do if e.zone == z and e.state ~= 'dead' and not e.gone then return false end end return true end
local function quiet(E) return not E.line and not E.q[1] end
-- acude un guardia a la alarma
local function enter(G, d, x, y, zone, x0, x1)
  local e = G.addEnemy{x=x, y=y, kind=d.kind, zone=zone, minX=x0, maxX=x1}
  e.state = 'chase'; e.alert = 0.8; e.cool = 0.6; e.hunt = true
  return e
end
-- estancias donde hay ronda: si te ven, acuden dos guardias por sus puertas
local ROOMS = {{-D, -4040}, {-3960, -1540}}
-- sitios donde la Urraca te espera (se cuela por donde tú no cabes)
local POSTS = {{240-D, 520}, {-3880, 520}, {-1400, 520}, {120, 520}, {6740, 220}, {11680, 520}}

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='vela', x0=-5790, x1=-5560, y0=510, y1=530, say={{U, 'Si apagas la vela, no te ven.'}}},
  {id='espalda', x0=-5400, x1=-4800, y0=510, y1=530, say={{U, 'Por detrás. Sin ruido.'}}},
  {id='galeria', x0=-3950, x1=-3700, y0=300, y1=530, fn=function(G, E) E.setGoal('Cruza la galería sin que te vean', {x=-1500, y=460}, 'Obrador') end},
  {id='obrador', x0=-1440, x1=-1000, y0=510, y1=530, fn=function(G, E)
    C.pin = 'ronda'
    for i = 0, 1 do
      local e = G.addEnemy{x=-210 + i*70, y=520, kind='halberd', watch=true, lamp=true, face=-1, zone='ronda', minX=-1700, maxX=-150}
      e.face = -1
    end
    E.q = {}; E.say{{U, '¡Viene la ronda!'}, {PI, 'No os mováis. No es por los guardias. Es por la luz.'}}
    E.setGoal('Sube a la tarima y quédate quieto', {x=-830, y=470}, 'Tarima')
  end},
  {id='salas', x0=-40, x1=300, y0=510, y1=530, fn=function(G, E) E.setGoal('Cruza las salas del consejero', {x=6700, y=160}, 'Archivo') end},
  {id='clave', x0=6900, x1=7260, y0=210, y1=230, fn=function(G, E)
    C.clave = true; C.arch = 0
    S.play('check', 0.6, 0.8)
    E.q = {}; E.say{{IN, 'Tenéis mi libro. Yo pagué a Ibarra para que os lo diera.'}, {M, '¿Quién sois?'}, {IN, 'Nadie.'}}
    E.note('Tienes la clave del libro', 4)
  end},
  {id='vogel', x0=7380, x1=8200, y0=210, y1=230, fn=function(G, E)
    E.q = {}; E.say{{VO, 'Yo no querer matar. Yo querer cenar.'}}
    E.setGoal('Vence al sargento Vogel')
  end},
  {id='huida', x0=8920, x1=9400, y0=510, y1=530, fn=function(G, E)
    S.play('bell', 0.7, 1.2)
    E.q = {}; E.say{{U, '¡Ya saben que estamos dentro! ¡Corre!'}}
    E.setGoal('Sal del Alcázar', {x=G.L.door.x, y=G.L.door.y-60}, 'Salida')
  end},
}

---------------------------------------------------------------- sucesos
C.on = {
  lever = function(G, E, lv)
    if lv.candle then
      S.play('swish', 0.5, 0.7)
      if E.once('vela_fuera') then E.note('A oscuras solo te ven si te tienen delante y cerca', 5) end
    else S.play('lever', 0.8) end
  end,
  ko = function(G, E, e) if E.once('ko') then E.note('Sin sentido. Nadie ha oído nada.', 4) end end,
  -- un centinela te ha visto: da la voz y acuden dos más (una vez por estancia y por vida)
  alarm = function(G, E, e)
    S.play('bell', 0.5, 1.5)
    local cx = e.x + e.w/2
    for i, r in ipairs(ROOMS) do
      if cx > r[1] and cx < r[2] and not C.alarmed[i] then
        C.alarmed[i] = true
        enter(G, GUARD, r[1] + 90, 520, 'alarma', r[1] + 40, r[2] - 40); enter(G, GUARD, r[2] - 90, 520, 'alarma', r[1] + 40, r[2] - 40)
        E.note('¡Te han visto! Acude la guardia', 4)
      end
    end
    -- los compañeros de ronda que estén cerca también se vuelven
    for _, o in ipairs(G.enemies) do
      if o ~= e and o.watch and o.state == 'patrol' and abs(o.x - e.x) < 700 and abs(o.y - e.y) < 150 then o.sus = 1 end
    end
  end,
  down = function(G, E, e)
    G.flags.vogel_ok = true
    E.q = {}; E.say{{VO, 'Escalera, tuya.'}}
    E.setGoal('Sal del Alcázar', {x=G.L.door.x, y=G.L.door.y-60}, 'Salida')
  end,
  respawn = function(G, E, full)
    C.alarmed = {}
    if C.pin == 'ronda' then                             -- la ronda vuelve a empezar desde su puerta
      local k = 0
      for _, e in ipairs(G.enemies) do
        if e.zone == 'ronda' and e.state ~= 'dead' and not e.gone then e.x = -210 + k*70 - e.w/2; e.face = -1; e.state = 'patrol'; e.sus = 0; e.hunt = nil; k = k + 1 end
      end
    end
  end,
  door = function(G, E)
    local u, p, dx = C.urraca, G.p, G.L.door.x
    u.hidden = false; u.state = 'idle'; u.ground = true; u.vx, u.vy = 0, 0
    u.x = dx - 130 - u.w/2; u.y = G.L.door.y - u.h; u.face = 1
    p.x = dx + 6 - p.w/2; p.face = -1; p.vx = 0
    E.setGoal(nil); return E.play('final')
  end,
}

---------------------------------------------------------------- vida del capítulo
function C.allNames(G, E, now)
  local p = G.p
  if p.maxhp < 6 then p.maxhp = 6; p.hp = 6 end
  if now then S.play('fanfare', 0.4, 1.2); E.note('Los cuatro nombres. Ganas una cruz más.', 5) end
end

function C.setup(G, E)
  G.night = false; E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', POSTS[1][1], POSTS[1][2], 'idle', 1); C.post = 1
  C.pintor = E.npc('ibarra', -1040, 520, 'idle', 1); C.pintor.skin = 'pintor'
  C.ines = E.npc('monk', 7180, 220, 'idle', -1); C.ines.skin = 'ines'
  C.vogel = nil
  for _, e in ipairs(G.enemies) do if e.sub == 'vogel' then C.vogel = e end end
  C.pin, C.pose, C.clave, C.arch, C.archIn, C.vcall, C.alarmed = nil, 0, nil, nil, nil, nil, {}
  G.pLit, G.pHidden = false, false
  E.setGoal('Entra en el Alcázar sin que te vean', {x=-4040, y=460}, 'Galería')
end

-- velas encendidas (las del nivel que aún no se han apagado)
local function candles(G)
  local i, lv = 0, G.L.levers
  return function()
    repeat i = i + 1 until not lv[i] or (lv[i].candle and not G.flags[lv[i].id])
    return lv[i]
  end
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  -- música: de puntillas hasta el obrador y en el archivo; en las salas y en la huida, la del Alcázar
  local sc = ((pcx < -100 or (pcx > 6600 and pcx < 7300 and not C.archIn)) and not next(C.alarmed or {})) and 'sigilo/palace' or 'alcazar/palace'
  if S.on and S.scene ~= sc then
    S.setScene(sc:match('^(%a+)'), sc:match('/(%a+)$'))
    S.setMusic(true)
  end
  -- ¿te da la luz? Junto a una vela encendida o en el obrador, que siempre tiene luz
  local lit = pcx > -1460 and pcx < -160
  for lv in candles(G) do if abs(lv.x - pcx) < 250 and abs(lv.y - feet) < 220 then lit = true end end
  G.pLit = lit

  -- la Urraca aparece en el siguiente sitio cuando no la ves llegar
  local u = C.urraca
  local nx = POSTS[C.post + 1]
  if nx and pcx > nx[1] - 900 and abs(u.x - pcx) > 720 and abs(nx[1] - pcx) > 300 then
    C.post = C.post + 1
    u.x = nx[1] - u.w/2; u.y = nx[2] - u.h; u.face = pcx < nx[1] and -1 or 1
  end

  -- el obrador: mientras pasa la ronda, quieto en la tarima no te ven (posas para el pintor)
  G.pHidden = false
  if C.pin == 'ronda' then
    local posing = p.ground and pcx > -905 and pcx < -755 and abs(p.vx) < 12 and not p.atk
    if posing then
      G.pHidden = true
      C.pose = C.pose + dt
      if E.once('posa') then E.note('Así. Mientras no te muevas, eres un retrato', 4) end
    end
    local left = 0
    for _, e in ipairs(G.enemies) do
      if e.zone == 'ronda' and e.state ~= 'dead' and not e.gone then
        if e.state == 'patrol' and e.x + e.w/2 < -1560 then e.gone = true else left = left + 1 end   -- ya ha salido por la otra puerta
      end
    end
    if left == 0 then
      C.pin = 'done'; G.flags.pintor_ok = true
      S.play('gate', 0.7)
      E.say{{PI, 'Ya podéis respirar.'}}
      E.setGoal('Cruza las salas del consejero', {x=-80, y=460}, 'Salas')
    end
  end

  -- el archivo: con la clave en la mano suena la alarma y acuden dos guardias; al caer, se abre la reja
  if C.arch then
    C.arch = C.arch + dt
    if C.arch > 4.5 and not C.archIn then
      C.archIn = true
      S.play('bell', 0.7, 1.3)
      enter(G, GUARD, 6680, 220, 'arch', 6660, 7260); enter(G, TUD, 6740, 220, 'arch', 6660, 7260)
      E.say{{U, '¡Te han oído! ¡Vienen!'}}
      E.setGoal('Vence a la guardia')
    end
    if C.archIn and zoneDead(G, 'arch') then
      C.arch = nil; G.flags.arch_ok = true
      S.play('gate', 0.7)
      E.setGoal('Baja la escalinata', {x=8300, y=160}, 'Escalinata')
    end
  end

  -- Vogel: a media vida llama a dos de los suyos
  local v = C.vogel
  if v and not C.vcall and v.state ~= 'kneel' and v.hp <= v.maxhp/2 then
    C.vcall = true
    v.shout = '¡Guardia! ¡A mí!'; v.shoutT = 1.4; V.text(v.shout, nil, 0.9)
    enter(G, GUARD, 7420, 220, 'vg', 7400, 8190); enter(G, GUARD, 8160, 220, 'vg', 7400, 8190)
    E.note('Vogel pide ayuda', 3)
  end
end


---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I) return require('soltura').bot(G, I) end

---------------------------------------------------------------- dibujo propio del capítulo
-- Paredes de fondo pintadas de cada estancia y su decorado (detrás de los personajes).
function C.back(G, E, t, A)
  local T = K.tb
  local v = K.view
  local function on(x0, x1) return x1 > v.x0 and x0 < v.x1 end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.85) end
  -- 1. sótanos y cocinas
  if on(-D, -4040) then
    T.backdrop('fondo_cocinas', -D, -4040, -80, 640, 0.95)
    P('kgrate', -5890, 530, 170); P('barrels3', -5650, 522, nil, 170); P('kshelf', -5330, 330, 170); P('sacks', -5290, 522, 150)
    P('ktable', -5010, 522, 250); P('coppers', -5010, 150, 170, nil, 0.85, 0); P('basket', -4830, 522, 96); P('tub', -5150, 522, 100)
    P('game', -4480, 170, 150, nil, 0.85, 0); P('oven', -4420, 522, nil, 190); P('firewood', -4250, 522, 120); P('crates', -4720, 522, 120)
    P('cupboard', -4130, 522, nil, 200)
  end
  -- 2. la galería de los retratos
  if on(-3960, -1540) then
    T.backdrop('fondo_galeria', -3960, -1540, -80, 640, 0.95)
    P('curtain', -3900, 522, nil, 420, 0.8); P('bust', -3480, 522, nil, 170); P('chair', -2620, 522, nil, 120); P('bust', -1990, 522, nil, 170)
    T.spr('curtain', -1600, 522, -150, 420, 0.5, 1, 0, 1, 0.8)
  end
  -- 3. el obrador del pintor: el caballete, la tarima de posar y los lienzos
  if on(-1460, -120) then
    T.backdrop('fondo_obrador', -1460, -120, -80, 640, 1)
    P('canvases', -1370, 522, nil, 180, 0.9); P('ptable', -1225, 522, nil, 120, 0.95); P('easel', -1105, 522, nil, 215, 1)
    P('dais', -830, 526, 200, 34, C.pin == 'ronda' and 1.1 or 0.95)
    P('chair', -560, 522, nil, 120, 0.9); T.spr('canvases', -240, 522, -170, 170, 0.5, 1, 0, 1, 0.8)
  end
  -- 5. el archivo de la cifra: la mesa de la clave
  if on(6660, 7280) then
    T.backdrop('fondo_archivo', 6660, 7280, -80, 330, 0.95)
    P('chest', 6730, 222, 84); P('ladderL', 6985, 222, nil, 215, 0.8); P('files', 6880, 222, 60)
    P('desk', 7085, 222, 130); P('globe', 7245, 222, nil, 78)
  end
end

function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  -- velas: encendidas alumbran (y te delatan); apagadas, solo el candelabro
  for _, lv in ipairs(G.L.levers) do
    if lv.candle and lv.x > x0 - 200 and lv.x < x1 + 200 then
      if G.flags[lv.id] then
        K.shade = 0.45
        K.sprite('candelabra', lv.x, 521, nil, 134, 0.5, 1, 1)
      else
        K.shade = 1
        K.prop.candelabra{x=lv.x, y=520}
      end
    end
  end
  K.shade = 1
  -- la clave, abierta sobre la mesa del archivo hasta que te la llevas
  if not C.clave and x1 > 6600 and x0 < 7400 then
    lg.setBlendMode('add'); lg.setColor(1, 0.8, 0.4, 0.3 + 0.14*sin(t*4)); lg.draw(A.glow, 7090-70, 156-70, 0, 140/64); lg.setBlendMode('alpha')
    K.tb.spr('cipher', 7090, 170, 54, nil, 0.5, 1, 0, 1, 1)
  end
end

-- luces para la penumbra (art.lua): cada vela encendida
function C.lights(G, E, add)
  for lv in candles(G) do add(lv.x, 420, 270) end
end

return C
