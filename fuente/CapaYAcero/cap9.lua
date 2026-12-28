-- Capítulo 9: La sierra. Guion, disparadores y sucesos sobre sierra.lua (ver escena.lua).
-- Reglas del capítulo: no hay jefe, lo es la montaña; llegan al monasterio una hora antes que la compañía del Valón (capítulo 10);
-- los frailes con bastón son mercenarios que el marqués ha mandado por delante; Nuño no cuenta nada nuevo (eso es el 11): aquí
-- solo se le ve marcharse a por el socorro, en el recuerdo. Sin magia: Santa Brígida es el delirio de un hombre que se hiela.
-- Mecánica nueva: el frío (C.frost). A la intemperie sube y escarcha los bordes de la pantalla; las hogueras se encienden de un
-- tajo y lo quitan. Peligros del lugar: el hielo (s.ice), el alud (C.front) y el viento de siempre.
local S = require 'sfx'
local K = require 'kit'
local C = {}
local lg = love.graphics
local abs, min, max, floor, sin, cos = math.abs, math.min, math.max, math.floor, math.sin, math.cos

local M, U, SE, BE, NU, SO = 'MONTIEL', 'LA URRACA', 'LA SERRANA', 'FRAY BERNABÉ', 'NUÑO', 'SOLDADO'
local function say(who, txt) return {who=who, txt=txt} end
local D = 15500                                       -- donde empieza la subida al monasterio (sierra.lua)

---------------------------------------------------------------- nombres escondidos (van 31 en ocho capítulos: aquí tres)
C.names = {
  {id='c9_vidaurre', x=4655, y=-40, name='Lorenzo Vidaurre', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c9_cabezas', x=13350, y=1105, name='Martín Cabezas', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c9_penalver', x=D+3985, y=-1190, name='Gonzalo Peñalver', role='Cirujano.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO NOVENO', title='La sierra', place='Guadarrama, noviembre', goal='llegar al monasterio antes que los soldados',
      text='Lo que sabes: los ladrones vendieron al enemigo la ruta de la flota del rey. Ya no hay forma de avisarla. Inés te ha escrito: quien manda es su padre, el marqués. Ha enviado soldados a quemar los papeles que guarda en un monasterio.'}},
  },
  final = {
    say(BE, 'Llegas tarde, capitán. Tres años. Pasa, que estás helado.'),
    say(M, 'Vengo a por los papeles del marqués, fray Bernabé.'),
    say(BE, 'Aquí están. Junto a las cartas de tus hombres.'),
    say(U, 'Mirad abajo. Antorchas. Son muchos.'),
    say(M, 'Una hora. No más.'),
    say(BE, 'Entonces habrá que cerrar la puerta.'),
    {snd={'bell', 0.8}, title='Capítulo 10', sub='San Blas de la Nieve'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == SE then return C.serrana end
  if who == BE then return C.fraile end
  if who == NU then return C.nuno end
  if who == SO then return C.men and C.men[C.talker or 1] end
end

-- dónde espera la Urraca (en la hondonada no está: el alud los separa)
local POSTS = {{430, 560}, {2060, 480}, {3420, 320}, {4350, 260}, {5320, 260}, {7180, 260}}
local AV0, AVV, AVEND = 6250, 335, 11160               -- el alud: de dónde sale, a qué paso baja y dónde se para
-- los tramos a la intemperie, donde se coge frío
local COLD = {{1500, 6900}, {14250, D + 3880}, {D + 4500, D + 5300}}

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='salida', x0=150, x1=600, y0=550, y1=570, fn=function(G, E)
    E.say{{SE, 'Hasta aquí llegan mis mulas. Arriba se va a pie.'}, {U, '¿Con esta nieve?'}, {SE, 'Por eso no sube nadie. Llegaréis antes que ellos.'}}
    E.setGoal('Sube por las peñas', {x=2000, y=430}, 'Peñas')
  end},
  {id='frio', x0=960, x1=1300, y0=550, y1=570, fn=function(G, E)
    E.note('Si la pantalla se escarcha, Montiel se hiela. Enciende las hogueras de un tajo: el fuego quita el frío', 8)
  end},
  {id='soldados', x0=1660, x1=1900, y0=470, y1=490, say={{U, 'Soldados del marqués. Han mandado gente por delante.'}}},
  {id='sogas', x0=3280, x1=3540, y0=310, y1=330, fn=function(G, E)
    E.say{{U, 'Te he dejado dos sogas. Espera a que pare el viento.'}}
    E.setGoal('Cruza al otro lado del barranco', {x=4350, y=210}, 'Sogas')
  end},
  {id='campo', x0=4260, x1=4480, y0=250, y1=270, fn=function(G, E) E.setGoal('Sigue subiendo', {x=5200, y=210}, 'Paso') end},
  {id='frailes', x0=5300, x1=5560, y0=250, y1=270, fn=function(G, E)
    E.say{{U, 'Mira, unos frailes. Nos darán sopa.'}, {M, 'Un fraile no lleva botas de soldado.'}}
    E.setGoal('Pasa el campamento de los falsos frailes', {x=6640, y=210}, 'Paso')
  end},
  {id='alud', x0=7280, x1=7600, y0=250, y1=270, fn=function(G, E)
    S.play('thunder', 0.9, 1.6); G.shake = max(G.shake or 0, 12)
    C.front = AV0; C.avT = 0
    E.q = {}; E.say{{U, '¡La montaña se viene abajo! ¡Corre!'}}
    E.walk(C.urraca, {{7560, 260}, {7790, 330, h=70}, {8330, 330}, {8560, 400, h=70}, {8940, 400}, {9170, 470, h=70}, {9810, 470}, {10040, 540, h=70}, {10440, 540}, {10660, 610, h=70}, {11110, 610}}, 520, function(n) n.hidden = true end)
    E.setGoal('¡Corre ladera abajo!', {x=11100, y=560}, 'Corre')
  end},
  {id='brigida', x0=12050, x1=12500, y0=1150, y1=1170, cond=function() return C.mem == 'fall' end, fn=function(G, E)
    C.mem = 'men'; C.memT = 0; C.talker = 3
    E.setGoal(nil); E.q = {}
    E.say{{M, 'Este paso... Santa Brígida.'}, {SO, 'Capitán, ¿viene el socorro?'}, {M, 'Viene. Aguantad.'}, {NU, 'Bajo yo a buscarlo, mi capitán.'}}
  end},
  {id='tronco', x0=14240, x1=14600, y0=550, y1=570, fn=function(G, E)
    E.setGoal('Cruza el tronco y sube al monasterio', {x=D + 400, y=510}, 'Monasterio')
  end},
  {id='torre', x0=D+2150, x1=D+2500, y0=-310, y1=-290, fn=function(G, E)
    E.say{{U, '¡El campanario! Ya casi estamos.'}}
    E.setGoal('Sube por el campanario', {x=D + 4600, y=-1150}, 'Campanario')
  end},
}

---------------------------------------------------------------- Santa Brígida: tres asaltos; tras cada uno quedan menos hombres
local MEN = {12080, 12200, 12330, 12470, 12760, 12900, 13040, 13170}
local WAVES = {
  {{x=13450, kind='guard'}, {x=13560, kind='guard'}},
  {{x=13450, kind='guard'}, {x=13560, kind='halberd'}, {x=11500, kind='guard'}},
  {{x=13450, kind='halberd'}, {x=13560, kind='guard'}, {x=11500, kind='guard'}, {x=11420, kind='halberd'}},
}
local LEFT = {5, 2, 0}
local function memReset(G, E)
  for _, e in ipairs(G.enemies) do if e.zone == 'sb' then e.gone = true; e.state = 'dead'; e.t = 9 end end
  for _, n in ipairs(C.men) do n.a, n.on = 0, false end
  C.nuno.a, C.nuno.on, C.nuno.path = 0, false, nil
  C.nuno.x, C.nuno.y = 12560 - 14, 1160 - 90
  C.nuno.hidden = true
end
local function wave(G, E, k)
  C.waveN = k
  for _, d in ipairs(WAVES[k]) do
    local e = G.addEnemy{x=d.x, y=1160, kind=d.kind, zone='sb', minX=11300, maxX=13590}
    e.state = 'chase'; e.alert = 0.8; e.hunt = true; e.mem = true
    e.ghost = {0.16, 0.2, 0.32, 0.92}
  end
  S.play('bell', 0.35, 0.6)
end

---------------------------------------------------------------- sucesos
C.on = {
  rewind = function(G, E) C.rewound = true end,
  respawn = function(G, E, full)
    C.frost = 0
    if C.front and not C.avEnd then C.front = nil; E.seen.alud = nil; C.urraca.path = nil; C.urraca.hidden = false; C.urraca.x = 7180 - 14; C.urraca.y = 260 - 90 end
    if C.mem == 'men' or C.mem == 'wave' then C.mem = 'fall'; E.seen.brigida = nil; E.q = {}; memReset(G, E) end
  end,
  door = function(G, E)
    if not C.fin then
      C.fin = true
      local p = G.p
      C.fraile.hidden = false; C.urraca.hidden = false; C.urraca.path = nil
      p.x = D + 5050 - 14
      C.urraca.x = D + 4930; C.urraca.y = -1100 - 90; C.urraca.face = 1
      C.fraile.x = D + 5185; C.fraile.face = -1
      p.face = 1; p.vx = 0
      E.setGoal(nil); E.play('final')
    end
    return true
  end,
}

function C.allNames(G, E, now)
  local p = G.p
  if p.maxhp < 6 then p.maxhp = 6; p.hp = 6 end
  if now then S.play('fanfare', 0.4, 1.2); E.note('Los tres nombres. Ganas una cruz más.', 5) end
end

function C.setup(G, E)
  K.sheet('fuego'); K.sheet('carros'); K.sheet('galeon2'); K.sheet('nevadas'); K.sheet('alud')
  E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.serrana = E.npc('guard', 330, 560, 'idle', 1); C.serrana.skin = 'serrana'
  C.urraca = E.npc('urraca', 430, 560, 'idle', -1)
  C.fraile = E.npc('monk', D + 5140, -1100, 'idle', -1); C.fraile.skin = 'bernabe'; C.fraile.sc = 1.08
  C.men = {}
  for i, x in ipairs(MEN) do
    local n = E.npc(i % 3 == 0 and 'halberd' or (i % 3 == 1 and 'guard' or 'archer'), x, 1160, 'idle', 1)
    n.ghost = {0.8, 0.86, 0.98, 0}; n.a = 0; n.on = false; C.men[i] = n
  end
  C.nuno = E.npc('guard', 12560, 1160, 'idle', -1); C.nuno.skin = 'nuno'; C.nuno.ghost = {0.86, 0.91, 1, 0}; C.nuno.a = 0; C.nuno.hidden = true
  C.pal, C.puente, C.nevero = nil, nil, nil
  for _, s in ipairs(G.L.solids) do
    if s.name == 'puente' then C.puente = s elseif s.name == 'nevero' then C.nevero = s end
  end
  C.frost, C.frostT, C.breathT, C.white = 0, 0, 0, 0
  C.front, C.avEnd, C.avT, C.mem, C.memT, C.waveN, C.fin, C.post, C.rewound, C.talker = nil, false, 0, nil, 0, 0, false, 1, false, 1
  G.hasGun = true; G.gunN = 1
  E.setGoal('Habla con la Serrana')
end

local function heat(G, x, y)
  for _, f in ipairs(G.L.levers) do if G.flags[f.id] and abs(f.x - x) < 210 and abs(f.y - y) < 170 then return true end end
  for _, b in ipairs(G.L.props) do if (b.kind == 'brazier' or b.kind == 'torch') and abs(b.x - x) < 180 and abs(b.y - y) < 190 then return true end end
  for i, c in ipairs(G.L.checkpoints) do if i > 1 and i <= G.cp and abs(c.x - x) < 130 and abs(c.y - y) < 130 then return true end end
end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  local u = C.urraca
  local low = pcx > 11165 and pcx < 14200
  L.camMaxY = low and 730 or 160
  L.killY = low and 2000 or 1050

  for i, e in ipairs(G.enemies) do if not e.skin and not e.ghost then if e.kind == 'guard' then e.skin = i % 3 == 0 and 'gris' or 'valon' elseif e.kind == 'halberd' then e.skin = 'valon2' end end end

  -- música: la de la sierra, la de la emboscada en el alud y la del duelo en el recuerdo
  local sc = (C.front and not C.avEnd and 'emboscada' or ((C.mem == 'men' or C.mem == 'wave' or C.mem == 'fall') and 'brigida' or 'monasterio'))..'/ventisca'
  if S.scene ~= sc then S.setScene(sc:match('^(%a+)'), 'ventisca') end
  if C.front and not C.avEnd and not p.dead then if not (C.roar and C.roar:isPlaying()) then C.roar = S.play('alud', 0.75) end elseif C.roar then C.roar:stop(); C.roar = nil end

  -- el frío
  local out = false
  for _, z in ipairs(COLD) do if pcx > z[1] and pcx < z[2] then out = true end end
  if C.front and not C.avEnd then out = false end
  local hot = heat(G, pcx, feet - 40)
  if hot then
    if C.frost > 0.35 and not C.warm then C.warm = true; S.play('check', 0.3, 0.8) end
    C.frost = max(0, C.frost - dt*0.8)
  elseif out then
    C.frost = min(1, C.frost + dt/((G.windNow or 0) ~= 0 and 17 or 26)); C.warm = false
  elseif C.mem ~= 'men' and C.mem ~= 'wave' then C.frost = max(0, C.frost - dt*0.12) end
  if C.frost > 0.72 and E.once('helado') then E.note('Te estás helando: busca una hoguera', 4) end
  if C.frost >= 1 and not p.dead then
    C.frostT = C.frostT + dt
    if C.frostT > 4.5 then C.frostT = 0; if p.inv <= 0 then G.hurt(p.face) end end
  else C.frostT = 2.5 end
  C.breathT = C.breathT - dt
  if C.breathT <= 0 then
    C.breathT = 2.2 - C.frost
    G.fx[#G.fx+1] = {kind='dust', x=pcx + p.face*20, y=p.y + 14, vx=p.face*46, vy=-14, life=0.8, max=0.8, grav=0, size=4 + C.frost*2, puff=false}
  end

  -- el alud: baja detrás; si alcanza a Montiel lo arrolla
  if C.front and not C.avEnd and not p.dead then
    C.avT = C.avT + dt
    if C.rewound then C.rewound = false; C.front = min(C.front, pcx - 650) end
    C.front = min(AVEND, max(C.front + AVV*dt, pcx - 900))
    G.shake = max(G.shake or 0, 2 + 3*max(0, 1 - (pcx - C.front)/900))
    if pcx < C.front + 20 and p.inv <= 0 then G.hurt(1); C.front = pcx - 420 end
    if pcx > 11330 and p.support == C.puente then
      C.puente.gone = true; C.avEnd = true; C.mem = 'fall'; C.memT = 0
      S.play('crumble', 0.9, 0.6); S.play('thunder', 0.7, 0.8); G.shake = 14
      u.path = nil; u.hidden = true
      E.q = {}; E.setGoal('Busca una salida', {x=13300, y=1100}, 'Salida')
    end
  end
  C.rewound = false
  if C.avEnd and C.front < AVEND + 60 then C.front = min(AVEND + 60, C.front + AVV*dt) end

  -- la hondonada: Santa Brígida
  if C.mem == 'fall' and p.ground and low and E.once('cae') then E.say{{M, '¿Urraca? ¡Urraca!'}} end
  local want = 0
  if C.mem == 'fall' then want = 0.3 elseif C.mem == 'men' or C.mem == 'wave' then want = 0.62 end
  C.white = C.white + (want - C.white)*min(1, dt*0.9)
  if C.mem == 'men' or C.mem == 'wave' then C.frost = min(0.9, C.frost + dt/20) end
  if C.mem == 'men' then
    C.memT = C.memT + dt
    for i, n in ipairs(C.men) do n.on = C.memT > i*0.18 end
    C.nuno.on = not C.nuno.left; C.nuno.hidden = false
    if E.line and E.line.who == NU and not C.nuno.path then E.walk(C.nuno, {{12560, 1160}, {13560, 1160}}, 260) end
    if not E.line and not E.q[1] and C.memT > 2 then
      C.mem = 'wave'; wave(G, E, 1)
      E.setGoal('Defiende el paso')
    end
  elseif C.mem == 'wave' then
    if not C.nuno.path then C.nuno.on = false end
    local alive = 0
    for _, e in ipairs(G.enemies) do if e.zone == 'sb' and e.state ~= 'dead' then alive = alive + 1 end end
    if alive == 0 and not C.gapT then
      C.gapT = 0
      local left = LEFT[C.waveN]
      for i, n in ipairs(C.men) do n.on = i > 8 - left end
      C.talker = 8
      if C.waveN == 1 then E.say{{SO, 'No queda pólvora, capitán.'}, {M, 'Aguantad. Nuño traerá más.'}}
      elseif C.waveN == 2 then E.say{{SO, 'Quedamos diecisiete. Nuño no vuelve.'}} end
    end
    if C.gapT then
      C.gapT = C.gapT + dt
      if C.gapT > 1.2 and not E.line and not E.q[1] then
        C.gapT = nil
        if C.waveN < 3 then wave(G, E, C.waveN + 1)
        else
          -- se acabó: no hay nadie; la Urraca abre el nevero desde el otro lado
          C.mem = 'wake'; G.flags.c9_brigida = true; C.nevero.gone = true
          S.play('crumble', 0.7, 0.8); G.shake = max(G.shake or 0, 8)
          for _, n in ipairs(C.men) do n.on = false end
          u.hidden = false; u.path = nil
          u.x = 13620; u.y = 1160 - 90
          E.walk(u, {{13630, 1160}, {max(11400, min(13400, pcx + 130)), 1160}}, 420)
          E.setGoal(nil)
          E.say{{U, '¡Montiel! ¡Despierta! ¿Con quién peleas?'}, {M, 'Con nadie. Ya no queda nadie.'}, {M, 'Eran cuarenta y tres. Les dije que venía ayuda.'}, {U, 'Pues que te vean llegar arriba. Venga.'}}
        end
      end
    end
  elseif C.mem == 'wake' and not E.line and not E.q[1] and not u.path and E.once('arriba') then
    E.setGoal('Trepa por la chimenea de roca', {x=14090, y=620}, 'Arriba')
    C.post = 0; C.up = true
  end
  -- los que se ven en la nieve aparecen y se borran poco a poco
  for i = 1, #C.men + 1 do
    local n = C.men[i] or C.nuno
    n.a = max(0, min(1, n.a + (n.on and dt*0.8 or -dt*0.7)))
    n.ghost[4] = n.a*0.8; n.hidden = n.a <= 0.01 and not (n == C.nuno and C.mem == 'men')
  end

  -- la Urraca aparece en el siguiente sitio cuando no la ves llegar
  local posts = C.up and {{14330, 560}, {D + 1880, 290}, {D + 2240, -300}, {D + 3060, -300}} or POSTS
  local nx = posts[C.post + 1]
  if nx and not C.fin and not (C.front and not C.up) and not u.path and pcx > nx[1] - 900 and abs(u.x - pcx) > 700 and (abs(nx[1] - pcx) > 300 or abs(nx[2] - feet) > 400) then
    C.post = C.post + 1; u.hidden = false
    u.x = nx[1] - u.w/2; u.y = nx[2] - u.h; u.face = pcx < nx[1] and -1 or 1
  end
end

---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I)
  local p = G.p
  if p.dead then return false end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.bar or p.barLast then return require('soltura').bot(G, I) end
  if p.hang then I.mx = p.hang.d; I.jump = true; return true end
  local calm = abs(G.windNow or 0) < 0.05 and not G.windWarn
  -- ante las sogas y el tronco: esperar a que calme el viento
  if p.ground and not calm and ((pcx > 3490 and pcx < 3550 and feet < 325) or (pcx > 14690 and pcx < 14760 and feet < 565)) then I.mx = 0; return true end
  if p.ground and pcx > 3490 and pcx < 3560 and feet < 325 then I.mx = 1; I.jump = true; if pcx > 3525 then I.jumpP = true end; return true end
  if pcx > 3540 and pcx < 4250 and not p.ground then return require('soltura').bot(G, I) end
  if p.support and p.support.name == 'tronco' then I.mx = 1; return true end
  if C.mem == 'men' then I.mx = 0; return true end
  if C.mem == 'wave' then
    local best
    for _, e in ipairs(G.enemies) do if e.zone == 'sb' and e.state ~= 'dead' then local d = e.x + e.w/2 - pcx; if not best or abs(d) < abs(best) then best = d end end end
    if best and abs(best) > 130 then I.mx = best > 0 and 1 or -1; return true end
    if not best then I.mx = 0; return true end
    return false
  end
  -- ante una reja cerrada: a por el que quede, o esperar a la tanda
  for _, g in ipairs(G.L.solids) do
    if g.kind == 'gate' and g.zone and not g.gone and g.x - pcx > 0 and g.x - pcx < 1200 and abs(g.y + g.h - feet) < 60 then
      local best
      for _, e in ipairs(G.enemies) do if e.zone == g.zone and e.state ~= 'dead' then local d = e.x + e.w/2 - pcx; if not best or abs(d) < abs(best) then best = d end end end
      if best and abs(best) > 130 then I.mx = best > 0 and 1 or -1; return true end
      if not best and g.x - pcx < 260 then I.mx = 0; return true end
    end
  end
  return false
end

---------------------------------------------------------------- dibujo propio del capítulo
local function glow(A, x, y, r, a, cr, cg, cb)
  lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha')
end

function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function P(name, x, y, w, h, m) if on(x - 400, x + 400) then T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.8) end end
  if v.x0 < 400 then T.spr('mules', 190, 566, nil, 150, 0.5, 1, 0, 1, 0.75) end      -- las mulas de la Serrana
  -- la hondonada de Santa Brígida
  if on(11160, 14200) and v.y1 > 700 then T.backdrop('fondo_brigida', 11160, 14200, 600, 620, 0.9, 200) end
  P('snowbush', 880, 566, 150); P('snowbush', 1290, 566, -110); P('snowbush', 2120, 486, 120); P('snowbush', 3130, 326, 140); P('snowbush', 7900, 336, 140); P('snowbush', 9640, 476, -120)
  P('snowtent', 4480, 266, nil, 170); P('burgundy', 4760, 266, nil, 210); P('cannon9', 4980, 266, 190); P('snowtent', 5560, 266, nil, 180); P('snowtent', 6120, 266, -290); P('burgundy', 6420, 266, nil, 200); P('cannon9', 6980, 266, -190); P('snowtent', 7290, 266, nil, 165)
  P('snowtent', 11560, 1166, nil, 170, 0.7); P('burgundy', 12120, 1166, nil, 215, 0.8); P('relics', 12780, 1166, 190, nil, 0.85); P('cannon9', 13220, 1166, 190, nil, 0.8)
end

function C.draw(G, E, t, A, x0, x1)
  local T = K.tb
  -- hielo: costra azul con carámbanos sobre la peña
  for _, s in ipairs(G.L.solids) do
    if s.ice and s.x < x1 and s.x + s.w > x0 then
      local n = math.ceil(s.w/210); local w = s.w/n
      for k = 0, n-1 do T.spr('ice', s.x + (k + 0.5)*w, s.y - 6, (w + 14)*(k % 2 == 0 and 1 or -1), 52, 0.5, 0) end
    end
  end
  -- el tronco caído sobre el barranco, con nieve encima
  if x1 > 14700 and x0 < 15560 then for k = 0, 1 do T.spr('snowlog', 14740 + 200 + k*400, 550, (k == 0 and 1 or -1)*430, 92, 0.5, 0) end end
  -- hogueras
  for _, f in ipairs(G.L.levers) do
    if f.x > x0 - 200 and f.x < x1 + 200 then
      T.spr(G.flags[f.id] and 'fireon' or 'fireoff', f.x, f.gy + 6, 112, nil, 0.5, 1)
      if G.flags[f.id] then
        for k = -1, 1 do
          local w = (k == 0 and 74 or 50)*(1 + 0.06*sin(t*12 + k*2))
          T.spr('fl'..(floor(t*9 + k*1.7 + f.x) % 4 + 1), f.x + k*20, f.gy - 8, w*((floor(t*4 + k) % 2 == 0) and 1 or -1), w*1.05, 0.5, 1)
        end
        glow(A, f.x, f.gy - 50, 230, 0.42 + 0.05*sin(t*9), 1, 0.55, 0.2)
      else
        glow(A, f.x, f.gy - 40, 46 + 8*sin(t*4), 0.22, 1, 0.75, 0.4)
      end
    end
  end
  -- el puente de nieve y el nevero que cierra la hondonada
  local b = C.puente
  if b and not b.gone and x1 > b.x and x0 < b.x + b.w then T.spr('snowbridge', b.x + b.w/2, b.y - 14, b.w + 60, 126, 0.5, 0) end
  local n = C.nevero
  if n and not n.gone and x1 > n.x - 200 and x0 < n.x + 300 then T.spr('icewall', n.x + 90, 1170, 400, 640, 0.5, 1) end
  -- el alud: la nube que rueda, en dos capas que se mueven a distinto paso, y bolas de nieve por delante
  if C.front and x0 < C.front + 260 and x1 > 5900 then
    local fx = C.front
    local gy = 330 + (fx - 6250)*0.075                       -- por dónde va la ladera
    local h, top = 1000, gy - 610
    if fx - 860 > x0 then lg.setColor(0.72, 0.79, 0.9); lg.rectangle('fill', max(5900, x0), top + 130, min(x1, fx - 800) - max(5900, x0), 900) end
    T.spr('avalanche', fx + 30 + 12*sin(t*7), top - 30 + 10*cos(t*5), h, h, 1, 0, 0.012*sin(t*4), 1, 0.82)
    T.spr('avalanche', fx + 60 + 16*sin(t*5 + 1), top + 40 + 12*sin(t*6), h, h, 1, 0, -0.015*sin(t*3), 1, 1)
    if fx < AVEND then
      for k = 0, 9 do
        local u = (t*1.3 + k*0.37) % 1
        local r = 16 + (k*17 % 34)
        T.spr('snowball', fx - 30 + 150*u, gy - 20 - (k*61 % 300)*(1 - u) - 90*u*(1 - u), r*2, r*2, 0.5, 0.5, t*6 + k, min(1, (1 - u)*4))
      end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

-- por encima de todo: el blanco del recuerdo y la escarcha en los bordes
function C.overlay(G, E, t, A)
  local W = G.W
  if C.white > 0.01 then
    lg.setColor(0.86, 0.91, 0.98, C.white*0.55); lg.rectangle('fill', 0, 0, W, 720)
    lg.setColor(0.93, 0.96, 1, C.white); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54)
  end
  local f = max(0, C.frost - 0.12)/0.88
  if f > 0 then
    lg.setColor(0.8, 0.92, 1, min(1, f*1.15)); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54)
    -- costra de escarcha: motas que se amontonan contra el marco y agujas cortas y cruzadas, más hondas en las esquinas
    lg.setLineWidth(1)
    for k = 0, 419 do
      local h, h2, h3 = (k*0.618034) % 1, (k*0.754878) % 1, (k*0.569840) % 1
      local u = (k + h2)/420*2*(W + 720)
      local x, y, dx, dy
      if u < W then x, y, dx, dy = u, 0, 0, 1 elseif u < W + 720 then x, y, dx, dy = W, u - W, -1, 0
      elseif u < 2*W + 720 then x, y, dx, dy = u - W - 720, 720, 0, -1 else x, y, dx, dy = 0, u - 2*W - 720, 1, 0 end
      local corner = max(0, 1 - (min(x, W - x) + min(y, 720 - y))/330)
      local deep = f*(16 + 46*h3*h3 + 90*corner*h3)
      local r = 5 + 13*h
      lg.setColor(0.9, 0.96, 1, 0.16*f); lg.circle('fill', x + dx*deep*0.4, y + dy*deep*0.4, r + deep*0.35)
      local ang = math.atan2(dy, dx) + (h - 0.5)*1.9
      local cx, cy, len = x + dx*deep*0.35, y + dy*deep*0.35, deep*0.9
      lg.setColor(1, 1, 1, 0.42*f)
      lg.line(cx, cy, cx + cos(ang)*len, cy + sin(ang)*len)
    end
    lg.setLineWidth(1)
  end
  lg.setColor(1, 1, 1)
end

return C
