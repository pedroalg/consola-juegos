-- Capítulo 1: Los tejados de Madrid. Guion, disparadores y sucesos sobre el nivel1 (ver escena.lua).
-- Solo datos y pequeñas funciones: lo que se dice, dónde y cuándo.
local S = require 'sfx'
local V = require 'voces'
local K = require 'kit'
local C = {}
local abs, min, max, sin, cos, floor = math.abs, math.min, math.max, math.sin, math.cos, math.floor

local M, CE, U, I, B = 'MONTIEL', 'CERRILLO', 'LA URRACA', 'IBARRA', 'BRACAMONTE'
local function off(who, txt) return {who=who, txt=txt, off=true} end
local function say(who, txt) return {who=who, txt=txt} end
local function note(txt) return {txt=txt} end

---------------------------------------------------------------- nombres escondidos
-- soldados de la compañía de Montiel, muertos y todavía en nómina
C.names = {
  {id='c1_cuellar', x=3130, y=-6, name='Antón de Cuéllar', role='Tambor. Quince años.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c1_machuca', x=11005, y=-575, name='Pero Machuca', role='Cocinero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c1_arteta', x=17480, y=-690, name='Martín Arteta', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c1_leal', x=21940, y=14, name='Gaspar Leal', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas
-- la Urraca guía la huida: espera en cada punto a que llegues y entonces corre al siguiente (ver C.update)
-- pts: por dónde va hasta el punto siguiente {x, y, h=altura del salto}; cond: no sigue hasta que se cumpla
local function gateOpen(name) return function(G) for _, s in ipairs(G.L.solids) do if s.name == name then return s.gone end end return true end end
local GUIDE = {
  {x=11760, y=-380},
  {x=12780, y=-200, pts={{12080, -380}, {12360, -200, h=140}}},
  {x=13220, y=0, pts={{12880, -200}, {13140, 0, h=150}}},
  {x=14250, y=300, pts={{13250, 0}, {13480, 0, h=90}, {13580, 0}, {13745, 130, h=70}, {13960, 300, h=90}}, say='Guardias. Tú peleas, yo miro.'},
  {x=15630, y=260, pts={{14900, 300}}, hop=150, cond=gateOpen('g1'), say='Hay una salida por la iglesia de San Felipe.'},
  {x=16110, y=40, hop=230},
  {x=16460, y=-60, hop=150},
  {x=17480, y=100, pts={{17130, 100, h=200}}},
  {x=18380, y=-560, pts={{17640, 100}, {17750, -70, h=50}, {17590, -240, h=50}, {17750, -410, h=50}, {17860, -560, h=60}}, say='Otra reja. Ya sabes qué hacer.'},
  {x=20500, y=-40, pts={{18600, -560}, {19380, -290, h=40}, {19630, 10, h=60}, {20080, -40, h=260}}, cond=gateOpen('g2')},
  {x=20990, y=120, pts={{20690, -40}, {20950, 120, h=90}}, say='Por el desván no quepo. ¡Te espero fuera!', last=true},
}

local ROPE = {x=11066, y=-386, bx=11000, by=-548}   -- la soga va de la campana a una argolla en el tablón

-- cae la campana: tumba a los guardias de la torre, abre la ventana y se hace de noche
local function bellFalls(G, E)
  C.stage = 'fall'; C.bellV = 0; C.climb = {}
  if C.bell then C.bell.yoke = -640 end
  for i = 1, 10 do G.fx[#G.fx+1] = {kind='tile', x=ROPE.bx+(i-5)*9, y=-640, vx=(i-5.5)*50, vy=-120-i*14, life=0.9, max=0.9, grav=1500, size=5+i % 4} end
  G.flags.campana = true
  for _, e in ipairs(G.enemies) do if e.zone == 'torre' then G.slay(e, e.x < 11160 and -1 or 1) end end
  S.play('bell', 1); S.play('crumble', 0.8); G.shake = 20; G.flash = 0.7
  G.night = true; C.nightT = 0; C.bellT = 3
  for i, c in ipairs(G.L.checkpoints) do if c.x == 11390 then G.cp = max(G.cp, i) end end
  if C.ibarra then C.ibarra.state = 'dead' end
  E.q = {}
  E.say(U, '¡Capitán! ¡Por la ventana!')
  -- la Urraca aparece en el tejado de enfrente y hace de guía
  local u = C.urraca2
  u.hidden = false; u.state = 'idle'; u.path = nil
  u.x = GUIDE[1].x - u.w/2; u.y = GUIDE[1].y - u.h
  C.gi = 1
  E.setGoal('Sigue a la Urraca', function() return C.urraca2 end, 'La Urraca')
end

-- Lenguaje llano y frases cortas (lo pidió Pedro). Solo paran el juego el arranque (una frase), la campana y el final.
-- Solo paran el juego la pantalla de misión del principio y la charla del final, que ocurre en el propio nivel.
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO PRIMERO', title='Los tejados de Madrid', place='Madrid, abril de 1628', goal='llegar a la torre y recoger el libro',
      text='Lo que sabes: hace tres años pediste ayuda en la nieve de Santa Brígida. No llegó, y murieron cuarenta y tres de tus soldados. El hombre que la negó es el marqués de Valdehierro. Hoy te pagan por recoger un libro en lo alto de una torre.'}},
    {fn=function(G, E) E.setGoal('Llega a la torre', {x=11160, y=-430}, 'Torre') end},
  },

  final = {
    say(U, '¡Lo has conseguido! ¿Qué pone en ese libro?'),
    say(M, 'Casi todo son signos raros. Pero aquí firma un soldado mío. Y lleva tres años muerto.'),
    say(U, '¿Quién?'),
    say(M, 'Nuño, mi alférez. Han cerrado las puertas de Madrid. Conozco una taberna donde esconderme.'),
    say(U, 'Pues voy contigo.'),
    {snd={'bell', 0.8}, title='Capítulo 2', sub='La Sirena Tuerta'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

-- quién dice cada frase suelta, para ponerle el bocadillo encima
function C.who(G, E, who)
  local p = G.p
  if who == M then return p end
  if who == I then return C.ibarra end
  if who == U then
    local best, bd
    for _, n in ipairs{C.urraca, C.urraca2, C.urraca3} do
      local d = abs(n.x-p.x)
      if not n.hidden and (not bd or d < bd) then best, bd = n, d end
    end
    return best
  end
  local best, bd
  for _, e in ipairs(G.enemies) do
    if e.state ~= 'dead' and ((who == B) == (e.boss and true or false)) then
      local d = abs(e.x-p.x)
      if d < 1100 and (not bd or d < bd) then best, bd = e, d end
    end
  end
  return best
end

---------------------------------------------------------------- disparadores por lugar
local function zoneDead(G, z)
  for _, e in ipairs(G.enemies) do if e.zone == z and e.state ~= 'dead' then return false end end
  return true
end

C.triggers = {
  {id='corchete1', x0=1990, x1=2250, y0=470, y1=490, say={{'GUARDIA', '¡Alto! ¡El del antifaz!'}}},
  {id='urraca1', x0=8704, x1=8900, y0=370, y1=390, fn=function(G, E)
    E.walk(C.urraca, {{8790, 380}, {8935, 380}, {9110, 380, h=90}, {9335, 380}}, 400)
  end, say={{U, 'Te he quitado la bolsa. ¡Cógeme si puedes!'}}},
  {id='urraca2', x0=9120, air=true, fn=function(G, E)
    E.walk(C.urraca, {{C.urraca.x+14, 380}, {9335, 380}, {9580, 118, h=90}, {9870, 118, h=90}, {10135, 420, h=60}, {10270, 420}, {10330, 130, h=30}}, 410,
      function(n) n.hidden = true end)
  end},
  {id='bolsa', x0=10110, x1=10500, y0=410, y1=430, fn=function(G, E)
    if C.coin then C.coin.hidden = false end
  end, say={{U, 'Corres bien. Toma, te dejo una moneda.'}}},
  {id='contador', x0=11080, x1=11260, sup='p5', fn=function(G, E)
    -- Ibarra entrega el libro y los guardias suben por la escalera; la ventana tiene reja desde el principio
    C.stage = 'book'; C.tt = 0; C.cuts = 0; C.spawnT = 0; C.told = false
    E.setGoal(nil)
  end, say={{I, 'Toma el libro. Prueba que alguien cobra la paga de soldados muertos.'}, {I, '¡Ya suben a por ti!'}, {I, 'Corta la soga. La campana los aplastará y romperá la reja.'}}},
  {id='desvan', x0=21040, x1=21200, y0=110, y1=130, say={{M, 'Estatuas de madera... Alguna respira.'}}},
  {id='bracamonte', x0=22750, x1=23000, y0=-110, y1=-90, fn=function(G, E) E.setGoal('Vence al alguacil', function(G) for _, e in ipairs(G.enemies) do if e.boss then return e end end end) end, say={
    {B, 'Soy el alguacil Bracamonte. Dame el libro y la espada.'}}},
}

---------------------------------------------------------------- sucesos
C.on = {
  turno = function(G, E) if E.once('turno') then E.say(B, 'Primero, mis hombres.') end end,
  fase2 = function(G, E) E.q = {}; C.blocks = 0; E.say(B, 'Ahora yo. Aviso cada golpe: así de bueno soy.') end,
  bossblock = function(G, E)
    C.blocks = (C.blocks or 0) + 1
    if C.blocks == 2 then E.say(B, 'Así no me tocas.') end
    if C.blocks % 4 == 3 then E.note('Párale la espada cuando grite y contraataca', 4.5) end
  end,
  parry = function(G, E, e) if e and e.boss then C.blocks = 0 end end,
  kill = function(G, E, e)
    -- la Urraca, si está cerca, celebra alguna estocada
    local u = C.urraca2
    if u and C.gi and not u.hidden and not E.line and not E.q[1] and math.abs(u.x - G.p.x) < 800 and math.random() < 0.45 then
      E.say(U, (V.pick('vuk', 'cheer')))
    end
  end,
  yield = function(G, E, e) E.say('GUARDIA', '¡Me rindo, cuartel!') end,
  remate = function(G, E, e) if e.how == 'edge' and E.once('remate') then E.say(M, 'Cuidado con el borde.') end end,
  wave = function(G, E, s)
    S.play('bell', 0.25, 1.6)
    E.gv = nil; E.say('GUARDIA', '¡A mí la guardia!')
  end,
  fase3 = function(G, E) E.q = {}; E.say(B, '¡Se acabaron las reglas!') end,
  bossdown = function(G, E)
    C.urraca3.hidden = false
    E.walk(C.urraca3, {{23120, -100}, {G.L.door.x-130, -100}}, 380)
    E.q = {}; E.setGoal('Sal por la puerta', {x=G.L.door.x, y=G.L.door.y-60}, 'Puerta')
    E.say{{B, 'Me rindo. Vete.'}}
  end,
  door = function(G, E)
    -- cada uno en su sitio: Montiel en la puerta, la Urraca a su lado y el alguacil, vencido, más atrás
    local u, p, dx = C.urraca3, G.p, G.L.door.x
    u.hidden = false; u.path = nil; u.state = 'idle'; u.ground = true; u.vx, u.vy = 0, 0
    u.x = dx - 130 - u.w/2; u.y = -100 - u.h; u.face = 1
    p.x = dx + 6 - p.w/2; p.face = -1; p.vx = 0
    for _, e in ipairs(G.enemies) do if e.boss then e.x = min(e.x, dx - 300); e.face = 1 end end
    -- con los cuatro nombres, Montiel ya sabe a quién busca
    local k, n = E.count()
    local f = C.scenes.final
    if k == n and not f.extra then f.extra = true; table.insert(f, 5, say(M, 'Y tengo cuatro nombres. Uno de ellos me dirá quién paga.')) end
    E.setGoal(nil); return E.play('final') end,
}

---------------------------------------------------------------- vida del capítulo
-- premio por los cuatro nombres escondidos: una cruz más de vida
function C.allNames(G, E, now)
  local p = G.p
  if p.maxhp < 6 then p.maxhp = 6; p.hp = 6 end
  if now then S.play('fanfare', 0.4, 1.2); E.note('Los cuatro nombres. Ganas una cruz más.', 5) end
end
function C.setup(G, E)
  G.night = false; G.memo = 0; E.goal = nil
  C.urraca = E.npc('urraca', 8790, 380, 'sit', -1)
  C.urraca2 = E.npc('urraca', 11760, -380, 'idle', -1); C.urraca2.hidden = true   -- la guía de la huida
  C.gi, C.climb = nil, {}
  C.nightT, C.bellT = 0, 0
  C.chaseT, C.chaseN = 0, 0
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  -- vida en los tejados: palomas, gatos y ropa tendida, repartidos por los tejados del nivel
  C.birds, C.cats, C.lines, C.lofts = {}, {}, {}, {}
  local roofs = {}
  for _, s in ipairs(G.L.solids) do if s.kind == 'roof' and s.w >= 400 then roofs[#roofs+1] = s end end
  table.sort(roofs, function(a, b) return a.x < b.x end)
  for i, s in ipairs(roofs) do
    local r = (s.x*7 + i*13) % 10
    if r < 7 then
      local bx = s.x + s.w*(0.25 + (r % 3)*0.2)
      if i % 2 == 1 then C.lofts[#C.lofts+1] = {x=bx - 34, y=s.y} end
      for q = 1, 3 + i % 3 do C.birds[#C.birds+1] = {x=bx + q*19 + (q*q*7) % 9, y=s.y, ph=q*1.7 + i, st='sit'} end
    end
    if i % 3 == 1 then C.cats[#C.cats+1] = {x=s.x + s.w*0.78, y=s.y, face=-1, st='sit', ph=i, x0=s.x+10, x1=s.x+s.w-10} end
    local nx = roofs[i+1]
    if nx and nx.x - (s.x+s.w) > 90 and nx.x - (s.x+s.w) < 560 and i % 2 == 0 then
      C.lines[#C.lines+1] = {x1=s.x+s.w-6, y1=s.y-74, x2=nx.x+6, y2=nx.y-74, seed=i}
    end
  end
  C.ibarra = E.npc('ibarra', 11228, -380, 'slump', -1)
  C.urraca3 = E.npc('urraca', 23120, -100, 'idle', 1); C.urraca3.hidden = true
  -- la torre: campana, soga y la reja de la ventana (cerrada hasta que cae la campana)
  C.stage, C.cuts, C.swing, C.told = nil, 0, 0, false
  for _, pr in ipairs(G.L.props) do if pr.kind == 'bell' and pr.x == 11000 then C.bell = pr; pr.y = -640; pr.rot = nil; pr.yoke = nil end end
  C.gate = nil
  for _, sd in ipairs(G.L.solids) do if sd.name == 'reja_torre' then C.gate = sd end end
  if not C.gate then
    C.gate = {x=11260, y=-510, w=40, h=130, kind='gate', lever='campana', name='reja_torre'}
    G.L.solids[#G.L.solids+1] = C.gate
  end
  C.gate.open = false; C.gate.gone = false; C.gate.openT = nil
  -- la moneda que la Urraca deja en la bolsa
  C.coin = {x=10240, y=372, got=false, hidden=true}
  G.coins[#G.coins+1] = C.coin; G.goldMax = G.goldMax + 1
  -- figuras del desván: sayones de madera, quietos de verdad
  C.statues = {}
  for i, d in ipairs{{21215, 'guard', 'windup'}, {21480, 'halberd', 'patrol'}, {21560, 'guard', 'block'}, {21790, 'monk', 'patrol'}, {21940, 'halberd', 'patrol'}, {22190, 'guard', 'windup'}} do
    C.statues[i] = {kind=d[2], state=d[3], x=d[1]-14, y=120-90, w=28, h=90, vx=0, vy=0, face=(i % 2 == 0) and 1 or -1, ground=true,
      t=0.3, wind=0.5, animT=i*1.7, runPh=0, flash=0, alert=0, home=d[1], statue=true}
  end
end

function C.update(G, E, dt)
  local p = G.p
  local pcx0, feet0 = p.x + p.w/2, p.y + p.h
  -- la ciudad en alarma: otras campanas responden a rebato
  if G.night then
    C.nightT = C.nightT + dt; C.bellT = C.bellT - dt
    if C.bellT <= 0 then C.bellT = 5 + (C.nightT*7 % 4); S.play('bell', 0.12 + (C.nightT % 3)*0.03, 1.25 + (C.nightT*3 % 5)*0.09) end
  end
  -- la persecución: de noche, si te entretienes en un tejado, saltan guardias a tu espalda
  if G.night and p.ground and not p.dead and pcx0 > 11500 and pcx0 < 20800 and not (pcx0 > 13900 and pcx0 < 14920) and not (pcx0 > 17780 and pcx0 < 18600) then
    C.chaseT = (C.chaseT or 0) + dt
    if C.chaseT > 9 and (C.chaseN or 0) < 5 then
      local live = 0
      for _, e in ipairs(G.enemies) do if e.chaser and e.state ~= 'dead' then live = live + 1 end end
      for _, sd in ipairs(G.L.solids) do
        if live < 2 and sd.kind == 'roof' and pcx0 > sd.x and pcx0 < sd.x+sd.w and abs(feet0-sd.y) < 6 then
          local sx = max(sd.x+50, min(sd.x+sd.w-50, pcx0-360))
          if abs(sx-pcx0) > 180 then
            local e = G.addEnemy({x=sx, y=sd.y, kind='guard', minX=sd.x+24, maxX=sd.x+sd.w-24})
            e.y = e.y - 520; e.ground = false; e.vy = 200; e.state = 'chase'; e.alert = 0.8; e.chaser = true
            C.chaseN = (C.chaseN or 0) + 1; C.chaseT = 0
            -- avisa la Urraca si va contigo; si no, se oye al guardia
            if C.gi and not E.line and not E.q[1] and math.random() < 0.6 then E.say(U, (V.pick('vuk', 'warn')))
            elseif E.once('chase') then E.gv = e.voice; E.say('GUARDIA', '¡Favor al rey!') end
          end
          break
        end
      end
      if C.chaseT > 9 then C.chaseT = 6 end
    end
  end
  -- palomas que levantan el vuelo y gatos que se escabullen cuando te acercas
  for _, b in ipairs(C.birds) do
    if b.st == 'sit' then
      if abs(b.x-pcx0) < 150 and abs(b.y-feet0) < 130 then b.st = 'fly'; b.t = 0; b.dir = (b.x >= pcx0) and 1 or -1; b.vx = b.dir*(150 + (b.ph*37 % 90)); b.vy = -260 - (b.ph*53 % 120) end
    elseif b.st == 'fly' then
      b.t = b.t + dt; b.x = b.x + b.vx*dt; b.y = b.y + b.vy*dt; b.vy = b.vy + 60*dt
      if b.t > 3 then b.st = 'gone' end
    end
  end
  for _, k in ipairs(C.cats) do
    if k.st == 'sit' then
      k.face = (pcx0 > k.x) and 1 or -1
      if abs(k.x-pcx0) < 120 and abs(k.y-feet0) < 100 then k.st = 'run'; k.t = 0; k.dir = (k.x >= pcx0) and 1 or -1; k.face = k.dir end
    elseif k.st == 'run' then
      -- corre pegado a las tejas hasta el alero y salta al otro lado
      k.t = k.t + dt; k.x = k.x + k.dir*420*dt
      if k.x <= k.x0 or k.x >= k.x1 then k.st = 'jump'; k.t = 0; k.vy = -330 end
    elseif k.st == 'jump' then
      k.t = k.t + dt; k.x = k.x + k.dir*360*dt; k.vy = k.vy + 1500*dt; k.y = k.y + k.vy*dt
      if k.t > 0.7 then k.st = 'gone' end
    end
  end
  -- el alguacil vencido se aparta de la puerta arrastrándose
  for _, e in ipairs(G.enemies) do
    if e.boss and e.state == 'kneel' and e.x > G.L.door.x - 300 then e.x = e.x - 90*dt end
  end
  C.swing = max(0, (C.swing or 0) - dt)
  if C.bell and C.stage ~= 'fall' and C.stage ~= 'done' then C.bell.rot = sin(C.swing*13)*C.swing*0.32 end
  -- la guía
  local u, gi = C.urraca2, C.gi
  if gi and not u.path then
    local nx = GUIDE[gi+1]
    local d = (u.x + u.w/2) - (p.x + p.w/2)
    if gi > 1 or d < 900 then
      if abs(d) > 220 and d > 0 then
        u.talkT = 0.25                                                         -- te hace señas mientras espera
        C.hereT = (C.hereT or 3) - dt
        if C.hereT <= 0 and d < 1100 and not E.line and not E.q[1] then C.hereT = 7 + math.random()*4; E.say(U, (V.pick('vuk', 'here'))) end
      end
    end
    if nx and d < 360 and (not nx.cond or nx.cond(G)) and not p.dead then
      local pts = {{u.x + u.w/2, u.y + u.h}}
      for _, q in ipairs(nx.pts or {}) do pts[#pts+1] = q end
      pts[#pts+1] = {nx.x, nx.y, h=nx.hop or (nx.pts and 0) or 100}
      C.gi = gi + 1
      E.walk(u, pts, 540, function(n)
        if nx.say then E.say(U, nx.say) end
        if nx.last then
          C.gi = nil
          E.walk(n, {{nx.x, nx.y}, {21040, -330, h=60}, {21120, -700, h=60}}, 520, function(m) m.hidden = true end)
          E.setGoal('Llega a la iglesia', {x=22800, y=-140}, 'Iglesia')
        end
      end)
    end
  end
  if (C.stage == 'book' or C.stage == 'guards') and not C.told then
    C.tt = C.tt + dt
    if C.tt > 10 or (not E.line and not E.q[1] and C.tt > 1) then C.told = true; E.setGoal('Corta la soga', {x=ROPE.x-14, y=ROPE.y-70}) end
  end
  if C.stage == 'book' then
    if C.tt > 3 then C.stage = 'guards'; C.spawnT = 0.2 end
  elseif C.stage == 'guards' then
    -- guardias que no se acaban: suben por la escalera mientras la campana siga colgada
    local alive = #C.climb
    for i = #C.climb, 1, -1 do
      local cl = C.climb[i]
      cl.t = cl.t + dt
      if cl.t >= 1.1 then
        table.remove(C.climb, i)
        local e = G.addEnemy{kind='guard', x=11092, y=-380, zone='torre', minX=11064, maxX=11222}
        e.alert = 0.6
      end
    end
    for _, e in ipairs(G.enemies) do if e.zone == 'torre' and e.state ~= 'dead' then alive = alive + 1 end end
    C.spawnT = C.spawnT - dt
    if alive < 2 and C.spawnT <= 0 then
      C.climb[#C.climb+1] = {t=0}; C.spawnT = 3.6; alive = alive + 1   -- sube por la escalera; al llegar arriba, pelea
      if E.once('suben') then E.gv = nil; E.say('GUARDIA', '¡A él!') end
    end
    -- tajos a la soga
    local a = p.atk
    local pcx = p.x + p.w/2
    if a and a.t > 0.06 and not a.hit.rope and p.face == -1 and pcx > ROPE.x-10 and pcx < ROPE.x+96 and abs(p.y+p.h-ROPE.y) < 70 then
      a.hit.rope = true
      C.cuts = C.cuts + 1; C.swing = 1.1
      S.play('rope', 0.8, 0.8 + C.cuts*0.15); S.play('hit', 0.4, 1.4); G.shake = max(G.shake, 7)
      if C.cuts >= 3 then bellFalls(G, E) end
    end
  elseif C.stage == 'fall' and C.bell then
    C.bellV = C.bellV + 2600*dt
    C.bell.y = C.bell.y + C.bellV*dt
    C.bell.rot = (C.bell.rot or 0) + dt*0.9
    G.fx[#G.fx+1] = {kind='dust', x=11000+(math.random()-0.5)*80, y=C.bell.y+60, vx=(math.random()-0.5)*160, vy=-60, life=0.5, max=0.5, size=7}
    if C.bell.y >= 308 then
      C.bell.y = 308; C.stage = 'done'; C.bell.rot = 0.42
      for i = 1, 16 do
        G.fx[#G.fx+1] = {kind='tile', x=11000+(i-8)*10, y=400, vx=(i-8.5)*70, vy=-300-(i*37 % 260), life=1.1, max=1.1, grav=1500, size=6+i % 5}
        G.fx[#G.fx+1] = {kind='dust', x=11000+(i-8)*14, y=412, vx=(i-8.5)*60, vy=-40-(i*13 % 50), life=0.9, max=0.9, size=10+i % 6}
      end
      S.play('bell', 0.9, 0.7); S.play('thud', 0.9, 0.6); G.shake = max(G.shake, 16)
    end
  end
end

-- para la prueba automática: qué hace el autómata en la torre
function C.bot(G, I)
  local p = G.p
  if (C.stage == 'book' or C.stage == 'guards') and not p.ground and p.x > 11040 and p.x < 11260 and p.y < -380 then
    I.mx = p.x > 11150 and -1 or 0; I.jump = false; return true                     -- arriba en la torre no trepa por el muro: vuelve a la tabla
  end
  if (C.stage ~= 'book' and C.stage ~= 'guards') or not (p.ground and p.support and p.support.name == 'p5') then return require('soltura').bot(G, I) end
  local pcx = p.x + p.w/2
  I.mx = pcx > 11118 and -1 or 0; I.jump = false
  if I.mx == 0 then
    p.face = -1
    C.botT = (C.botT or 0) - 1/120
    if C.botT <= 0 then I.atkP = true; C.botT = 0.2 end
  end
  return true
end

---------------------------------------------------------------- dibujo propio del capítulo
local WOOD = {0.36, 0.26, 0.17, 1}
function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  -- corredores de la corrala, con vecinos y velas
  if x1 > 13950 and x0 < 14760 then
    for row = 0, 1 do
      local y = 150 - row*150
      lg.setColor(0.1, 0.06, 0.07); lg.rectangle('fill', 13980, y, 760, 12)
      lg.setColor(0.16, 0.1, 0.09); lg.rectangle('fill', 13980, y-46, 760, 7)
      for x = 13990, 14730, 74 do lg.setColor(0.13, 0.08, 0.08); lg.rectangle('fill', x, y-150+12, 9, 150-12) end
      lg.setColor(0.16, 0.1, 0.09); lg.setLineWidth(3)
      for x = 14000, 14730, 18.5 do lg.line(x, y-44, x, y) end
      for i = 0, 8 do
        local x = 14030 + i*78 + row*37 + sin(i*5.3 + row)*14
        local hh = 58 + sin(i*3.1 + row*2)*10
        local bob = sin(t*1.7 + i*1.3 + row)*1.5
        lg.setColor(0.07, 0.045, 0.08); lg.ellipse('fill', x, y-hh*0.45+bob, 15, hh*0.5); lg.circle('fill', x, y-hh-4+bob, 9.5)
        if (i + row) % 2 == 0 then
          local cx, cy = x+17, y-hh*0.55+bob
          lg.setBlendMode('add'); lg.setColor(1, 0.7, 0.3, 0.5 + 0.12*sin(t*9 + i)); lg.draw(A.glow, cx-34, cy-40, 0, 68/64); lg.setBlendMode('alpha')
          lg.setColor(0.95, 0.9, 0.75); lg.rectangle('fill', cx-1.5, cy-4, 3, 12)
          lg.setColor(1, 0.85, 0.45); lg.ellipse('fill', cx, cy-8, 2.2, 4)
        end
      end
    end
  end
  -- ropa tendida entre tejados (piezas pintadas de img/tejados.png)
  local nm = G.night and 0.5 or 1
  for _, ln in ipairs(C.lines or {}) do
    if ln.x2 > x0 and ln.x1 < x1 then
      local function at(u) return ln.x1 + (ln.x2-ln.x1)*u, ln.y1 + (ln.y2-ln.y1)*u + 4*u*(1-u)*30 end
      local pts = {}
      for i = 0, 14 do local px, py = at(i/14); pts[#pts+1] = px; pts[#pts+1] = py end
      -- los palos y la cuerda
      lg.setColor(0.2*nm, 0.14*nm, 0.09*nm); lg.setLineWidth(4.5); lg.line(ln.x1, ln.y1-3, ln.x1, ln.y1+74); lg.line(ln.x2, ln.y2-3, ln.x2, ln.y2+74)
      lg.setColor(0.42*nm, 0.3*nm, 0.18*nm); lg.setLineWidth(2); lg.line(ln.x1-1, ln.y1-3, ln.x1-1, ln.y1+74); lg.line(ln.x2-1, ln.y2-3, ln.x2-1, ln.y2+74)
      lg.setColor(0.5*nm, 0.4*nm, 0.26*nm); lg.setLineWidth(1.6); lg.line(pts)
      local cnt = max(1, floor((ln.x2-ln.x1)/54))
      for i = 1, cnt do
        local px, py = at(i/(cnt+1))
        local kind = (i + ln.seed) % 4
        local sw = sin(t*1.9 + i*1.3 + ln.seed)*0.07 + (A.windNow or 0)*0.22
        lg.push(); lg.translate(px, py); lg.shear(sw, 0)
        K.sprite(({'shirt', 'breeches', 'sheet', 'doublet'})[kind+1], 0, 0, ({44, 36, 46, 42})[kind+1], nil, 0.5, 0.075, nm)
        lg.pop()
      end
    end
  end
  -- palomares
  for _, l in ipairs(C.lofts or {}) do
    if l.x > x0-60 and l.x < x1+60 then K.sprite('loft', l.x, l.y+2, 60, nil, 0.5, 1, nm) end
  end
  -- gatos de tejado
  for _, k in ipairs(C.cats or {}) do
    if k.st ~= 'gone' and k.x > x0 and k.x < x1 then
      if k.st == 'sit' then
        K.sprite('catSit', k.x, k.y+1, 30*k.face, 46 + sin(t*1.6 + k.ph)*0.8, 0.5, 1, max(nm, 0.75))
      elseif k.st == 'jump' then
        K.sprite('catRun', k.x, k.y - 2, 66*k.face, nil, 0.5, 1, max(nm, 0.75), k.vy*0.0009*k.face, max(0, 1 - k.t/0.7))
      else
        K.sprite('catRun', k.x, k.y + 1 - abs(sin(k.t*16))*3, 66*k.face, nil, 0.5, 1, max(nm, 0.75), sin(k.t*16)*0.05*k.face)
      end
    end
  end
  -- palomas
  for _, b in ipairs(C.birds or {}) do
    if b.st ~= 'gone' and b.x > x0 and b.x < x1 then
      if b.st == 'sit' then
        local f = (floor(b.ph*3) % 2 == 0) and 1 or -1
        if sin(t*1.3 + b.ph*2.1) > 0.8 then K.sprite('dovePeck', b.x, b.y+1, 27*f, nil, 0.5, 1, nm)
        else K.sprite('dove', b.x, b.y+1, 25*f, nil, 0.5, 1, nm) end
      else
        K.sprite(sin(b.t*24 + b.ph) > 0 and 'doveUp' or 'doveDown', b.x, b.y-8, 32*b.dir, nil, 0.5, 0.6, nm, nil, max(0, 1 - b.t/3))
      end
    end
  end
  -- la torre brilla mientras sea el objetivo
  if E.goal == 'Llega a la torre' and x1 > 10700 and x0 < 11600 then
    lg.setBlendMode('add')
    lg.setColor(1, 0.78, 0.35, 0.35 + 0.12*sin(t*3)); lg.draw(A.glow, 11160-190, -470-190, 0, 380/64)
    lg.setColor(1, 0.9, 0.6, 0.5 + 0.2*sin(t*4.3)); lg.draw(A.glow, 11160-70, -470-70, 0, 140/64)
    lg.setBlendMode('alpha')
  end
  -- soga de la campana, con su argolla; se tensa a cada tajo y desaparece al cortarla
  if x1 > 10900 and x0 < 11300 and C.bell and (C.stage ~= 'fall' and C.stage ~= 'done') then
    local k = sin((C.swing or 0)*30)*(C.swing or 0)*16
    local mx, my = (ROPE.bx+ROPE.x)/2 + k, (ROPE.by+ROPE.y)/2 + 14
    K.ropeLine(ROPE.bx, ROPE.by, mx, my, 10, 1); K.ropeLine(mx, my, ROPE.x, ROPE.y, 10, 1)
    lg.setColor(0.25, 0.22, 0.2); lg.circle('fill', ROPE.x, ROPE.y, 6)
    for i = 1, C.cuts or 0 do   -- hilos rotos
      local u = 0.45 + i*0.09
      local fx, fy = ROPE.bx + (ROPE.x-ROPE.bx)*u + k, ROPE.by + (ROPE.y-ROPE.by)*u + 12
      lg.setColor(0.85, 0.75, 0.5); lg.setLineWidth(2); lg.line(fx, fy, fx+9, fy-7); lg.line(fx, fy, fx+10, fy+3)
    end
  end
  -- escalera de mano por la que suben los guardias, y los que van trepando
  if x1 > 10900 and x0 < 11300 then
    lg.setColor(0.3, 0.2, 0.12); lg.setLineWidth(5)
    lg.line(11066, -396, 11066, -100); lg.line(11090, -396, 11090, -100)
    lg.setLineWidth(3); for yy = -372, -110, 26 do lg.line(11066, yy, 11090, yy) end
    for _, cl in ipairs(C.climb or {}) do
      local k = min(1, cl.t/1.1)
      local f = {kind='guard', state='patrol', x=11078-14, y=-380-90 + (1-k)*150, w=28, h=90, vx=0, vy=-1, face=1, ground=true,
        t=0.3, wind=0.5, animT=cl.t*6, runPh=cl.t*14, flash=0, alert=0, home=11078}
      A.fighter(f)
    end
  end
  -- moneda con la que juega la Urraca sentada
  for _, n in ipairs{C.urraca} do
    if n and not n.hidden and n.state == 'sit' and (n.talkT or 0) <= 0 and n.x > x0-60 and n.x < x1+60 then
      local ph = (t*1.5 + n.x) % 1
      local cx, cy = n.x + n.w/2 + n.face*17, n.y + n.h - 36 - 4*ph*(1-ph)*46
      lg.setColor(0.35, 0.22, 0.05); lg.ellipse('fill', cx, cy, 5.5*abs(cos(t*11)) + 1.5, 5.5)
      lg.setColor(1, 0.84, 0.3); lg.ellipse('fill', cx, cy, 4*abs(cos(t*11)) + 1, 4)
    end
  end
  -- figuras del desván
  for _, s in ipairs(C.statues or {}) do
    if s.x > x0-60 and s.x < x1+60 then
      lg.setColor(0.2, 0.14, 0.1); lg.rectangle('fill', s.x-12, s.y+s.h-7, s.w+24, 7, 2, 2)
      lg.push(); lg.translate(0, -7)
      A.fighter(s, 'flat', WOOD)
      lg.pop()
    end
  end
  -- círculo de tiza del alguacil
  if x1 > 22900 then
    local a = 0.55
    for _, e in ipairs(G.enemies) do if e.boss and (e.phase or 1) >= 3 then a = 0.18 end end
    lg.setColor(0.95, 0.94, 0.9, a); lg.setLineWidth(3)
    lg.ellipse('line', 23330, -99, 250, 9)
    lg.setColor(0.95, 0.94, 0.9, a*0.5); lg.setLineWidth(1.5)
    lg.ellipse('line', 23330, -99, 150, 5); lg.line(23080, -99, 23580, -99)
  end
end

-- la lejanía: tras la campana, la ciudad despierta (ventanas que se encienden, rondas con antorchas, hogueras en las torres)
function C.back(G, E, t, A)
  if not G.night then return end
  local lg = love.graphics
  local W, cam = G.W, G.cam
  local k = min(1, (C.nightT or 0)/14)
  lg.setBlendMode('add')
  -- ventanas: se van encendiendo poco a poco
  for i = 1, 70 do
    if i/70 < k*0.9 + 0.08 then
      local sx = (i*173.3 - cam.x*0.12) % (W+80) - 40
      local sy = 395 + (i*71 % 190) - cam.y*0.04
      local fl = 0.55 + 0.25*sin(t*(2 + i % 3) + i)
      lg.setColor(1, 0.72, 0.32, 0.5*fl); lg.rectangle('fill', cam.x+sx, cam.y+sy, 4, 6)
      lg.setColor(1, 0.6, 0.25, 0.16*fl); lg.draw(A.glow, cam.x+sx-12, cam.y+sy-10, 0, 28/64)
    end
  end
  -- la procesión: pasa despacio por una calle del fondo, con sus cirios
  do
    local pw = 560
    local sx = (t*9 - cam.x*0.16 + 700) % (W + pw + 500) - pw - 100
    local sy = 596 - cam.y*0.06
    lg.setBlendMode('alpha')
    if K.icon('procession', cam.x+sx+pw/2, cam.y+sy + sin(t*2.4)*0.8, pw, nil, 0.92*k, 0, 0.5, 1) then
      lg.setBlendMode('add')
      lg.setColor(1, 0.7, 0.3, (0.3 + 0.08*sin(t*7))*k); lg.draw(A.glow, cam.x+sx+pw/2-90, cam.y+sy-150, 0, 180/64)
      for q = 0, 6 do lg.setColor(1, 0.65, 0.25, (0.16 + 0.06*sin(t*9 + q*2))*k); lg.draw(A.glow, cam.x+sx+30+q*84-30, cam.y+sy-90, 0, 60/64) end
    end
    lg.setBlendMode('add')
  end
  -- rondas: filas de antorchas que recorren las calles
  for r = 1, 3 do
    local dir = r % 2 == 0 and 1 or -1
    local base = (t*26*dir + r*400 - cam.x*0.2) % (W+500) - 250
    local sy = 520 + r*34 - cam.y*0.06
    for q = 0, 5 do
      local sx = base + q*22*dir
      local fl = 0.7 + 0.3*sin(t*11 + q*2 + r)
      lg.setColor(1, 0.62, 0.22, 0.75*fl*k); lg.circle('fill', cam.x+sx, cam.y+sy - abs(sin(t*4 + q))*2, 2.6)
      lg.setColor(1, 0.5, 0.18, 0.3*fl*k); lg.draw(A.glow, cam.x+sx-22, cam.y+sy-22, 0, 44/64)
    end
  end
  -- hogueras de aviso en lo alto
  for q = 1, 4 do
    local sx = (q*397 - cam.x*0.08) % (W+200) - 100
    local sy = 300 + (q*57 % 70) - cam.y*0.03
    local fl = 0.6 + 0.4*sin(t*7 + q*3)*sin(t*3.1 + q)
    lg.setColor(1, 0.55, 0.2, 0.55*fl*k); lg.draw(A.glow, cam.x+sx-46, cam.y+sy-46, 0, 92/64)
    lg.setColor(1, 0.85, 0.5, 0.8*k); lg.circle('fill', cam.x+sx, cam.y+sy, 3 + fl*1.5)
  end
  lg.setBlendMode('alpha')
end

-- nieve y frío de la memoria, por encima de todo
function C.overlay(G, E, t, A)
  local k = G.memo or 0
  if k <= 0.01 then return end
  local lg = love.graphics
  local W = G.W
  lg.setColor(0.55, 0.66, 0.85, 0.32*k); lg.rectangle('fill', 0, 0, W, 720)
  lg.setColor(1, 1, 1, 0.8*k)
  for i = 1, 70 do
    local sp = 60 + (i*37 % 90)
    local x = (i*197.3 + sin(t*0.7 + i)*30 - t*25) % W
    local y = (i*83.1 + t*sp) % 720
    lg.circle('fill', x, y, 1.4 + (i % 3)*0.8)
  end
end

return C
