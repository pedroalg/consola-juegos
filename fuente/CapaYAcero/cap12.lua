-- Capítulo 12: La cuenta de don Fadrique. Guion, sucesos y dibujo propio sobre valdehierro.lua (ver escena.lua).
-- Reglas del capítulo: la noticia de la flota (Matanzas) corre ya por la plaza; Vogel paga lo que debe con una puerta abierta;
-- Bracamonte dice la verdad aunque le perjudique; el marqués pierde, entrega la espada y los recibos, y Montiel se deja prender.
-- Mecánica nueva: el gentío (C.crowds): dentro de un corro no te ven (G.pHidden) si no sacas la espada; algunos corros andan y te llevan.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local C = {}
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, FA, VO, BR, VE, CO = 'MONTIEL', 'LA URRACA', 'DON FADRIQUE', 'VOGEL', 'BRACAMONTE', 'UNA VENDEDORA', 'UN CORREO'
local say = H.say

C.names = {
  {id='c12_robledo', x=2640, y=180, name='Esteban Nájera', role='Tambor.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c12_luna', x=6780, y=180, name='Miguel de Luna', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c12_andres', x=8860, y=-120, name='Rodrigo Santa Cruz', role='Abanderado.', txt='El último de tus cuarenta y tres soldados muertos.'},
}

C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO DUODÉCIMO', title='La cuenta de don Fadrique', place='Madrid, 20 de diciembre', goal='entrar en casa del marqués y pedirle cuentas',
      text='Lo que sabes: tienes los recibos con la firma del marqués. Negó la ayuda a tus hombres, cobró sus pagas y vendió la flota. Su casa está al otro lado de la Plaza Mayor. Los corchetes te buscan: ve entre la gente.'}},
  },
  final = {
    say(FA, 'Ahí están las cuentas. Si las publicáis, nadie volverá a prestarle al rey.'),
    say(M, 'Vos negasteis el socorro en Santa Brígida. Murieron cuarenta y tres hombres.'),
    say(BR, 'Marqués, venís conmigo. Y vos también, capitán.'),
    say(M, 'Lo sé. No voy a correr.'),
    say(U, '¡Pero si has ganado!'),
    say(M, 'Falta contarlo. Que traigan a un escribano.'),
    {snd={'bell', 0.8}, title='Epílogo', sub='Cuarenta y tres'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == FA then return C.fad end
  if who == VO then return C.vogel end
  if who == BR then return C.brac end
end

-- corros de gente: x = centro, w = medio ancho; los que tienen dx andan de un lado a otro
local CROWDS = {{x=860, w=150}, {x=1330, w=130, dx=430, T=17}, {x=2140, w=150}, {x=2560, w=130, dx=420, T=16, ph=0.3}, {x=3330, w=150}, {x=3640, w=130, dx=430, T=17, ph=0.6}}
local STALLS = {520, 1100, 1720, 2360, 2930, 3560, 4080}
local CANDLES = {{x=14500, on=true}, {x=15050, on=true}, {x=15600, on=true}}           -- candeleros del despacho
local ARENA0, ARENA1 = 14180, 15800

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='salida', x0=150, x1=640, y0=510, y1=530, fn=function(G, E)
    E.say{{U, 'Los corchetes tienen tu retrato. Métete entre la gente.'}, {M, 'Nos vemos en su puerta.'}}
    E.setGoal('Cruza la plaza entre la gente, sin que te vean', {x=4400, y=460}, 'Soportales')
  end},
  {id='rumor', x0=2060, x1=2700, y0=220, y1=530, fn=function(G, E)
    E.say{{VE, '¡Se ha perdido la flota! ¡Los holandeses la cogieron en Matanzas!'}, {M, 'Ya ha llegado la noticia.'}}
  end},
  {id='soportales', x0=4330, x1=4600, y0=510, y1=530, fn=function(G, E)
    E.setGoal('Llega a la puerta de la cocina', {x=5700, y=460}, 'Puerta')
  end},
  {id='vogel', x0=5420, x1=5650, y0=510, y1=530, fn=function(G, E)
    E.q = {}; E.say{{VO, 'Capitán. Hoy he olvidado cerrar esta puerta.'}, {M, 'Gracias, Vogel.'}, {VO, 'No sé de qué me habla.'}}
    G.flags.c12_puerta = true; S.play('gate', 0.6)
    E.setGoal('Cruza las cocinas sin ruido', {x=7680, y=460}, 'Escalera')
  end},
  {id='galeria', x0=8210, x1=8500, y0=210, y1=230, fn=function(G, E)
    E.setGoal('Cruza la galería de los retratos', {x=10980, y=170}, 'Despacho')
  end},
  {id='bracamonte', x0=10070, x1=10420, y0=210, y1=230, fn=function(G, E)
    C.brac.hidden = false; H.put(C.brac, 10110, 220, 1); C.ally = true
    E.q = {}; E.say{{BR, 'El marqués me ha pagado por mataros. He devuelto el dinero.'}, {M, '¿Y ahora?'}, {BR, 'Ahora os prenderé. Pero después de esto.'}}
    E.setGoal('Vence a la guardia con Bracamonte')
  end},
  {id='tejado', x0=11060, x1=11480, y0=210, y1=230, fn=function(G, E)
    C.ally = nil; C.brac.hidden = true
    E.say{{BR, 'Yo guardo la escalera. Id por el tejado.'}}
    E.setGoal('Llega al despacho por el tejado', {x=13900, y=170}, 'Despacho')
  end},
  {id='despacho', x0=13480, x1=13900, y0=210, y1=230, fn=function(G, E)
    E.say{{M, 'Una sola ventana con luz. Ahí está.'}}
  end},
  {id='duelo', x0=14200, x1=14700, y0=210, y1=230, fn=function(G, E)
    C.duel = true
    E.q = {}; E.say{{FA, 'Cada flota paga otro año de guerra, capitán. Y cada año mueren quince mil hombres.'}, {M, 'Y por eso la vendisteis.'}, {FA, 'No hundí una flota. Hundí una guerra.'}}
    E.setGoal('Vence al marqués: solo se le hiere tras pararle la espada')
  end},
}

---------------------------------------------------------------- sucesos
C.on = {
  alarm = function(G, E, e)
    if e.zone == 'pz' and (C.alarms or 0) < 2 then
      C.alarms = (C.alarms or 0) + 1
      local x = e.x + 420 > 4200 and e.x - 420 or e.x + 420
      H.enter(G, {x=x, y=520, kind='guard', zone='pz', minX=0, maxX=4280})
      if E.once('visto') then E.note('Te han visto. Acaba con ellos o piérdete entre la gente', 4) end
    end
  end,
  lesson = function(G, E, e) if E.once('leccion') then E.note('Para su estocada (PARAR) y contesta', 4) end end,
  down = function(G, E, e)
    if e ~= C.fad or C.fin then return end
    C.fin = 0; C.duel = false
    E.q = {}; E.setGoal(nil); E.say{{FA, 'Basta. Tomad mi espada.'}, {FA, 'Las cuentas están sobre la mesa. Todas.'}}
  end,
  respawn = function(G, E, full)
    if not C.fin then C.duel = false; E.seen.duelo = nil; C.out = 0; C.outT = nil; for _, c in ipairs(CANDLES) do c.on = true end end
  end,
  door = function() return true end,
}

C.allNames = H.allNames
function C.setup(G, E)
  E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', 330, 520, 'idle', -1)
  C.vogel = E.npc('halberd', 5600, 520, 'idle', -1); C.vogel.skin = 'vogel'
  C.brac = E.npc('elite', 10110, 220, 'idle', 1); C.brac.hidden = true
  C.fad = nil
  for _, e in ipairs(G.enemies) do if e.sub == 'marques' then C.fad = e end end
  for _, c in ipairs(CANDLES) do c.on = true end
  C.duel, C.fin, C.out, C.outT, C.ally, C.alarms, C.bt = false, nil, 0, nil, nil, 0, 1
  C.crowds = {}
  for i, c in ipairs(CROWDS) do C.crowds[i] = {x=c.x, w=c.w} end
  G.pLit, G.pHidden = true, false
  E.setGoal('Habla con la Urraca')
end

-- Bracamonte pelea a tu lado: busca al más cercano y le va quitando vida
local function ally(G, E, dt)
  local b = C.brac
  local best
  for _, e in ipairs(G.enemies) do if e.zone == 'ga' and e.state ~= 'dead' and e.ground then local d = e.x + e.w/2 - (b.x + b.w/2); if not best or abs(d) < abs(best.d) then best = {e=e, d=d} end end end
  C.bt = C.bt - dt
  if best and abs(best.d) > 74 then
    b.face = best.d > 0 and 1 or -1; b.vx = b.face*210; b.x = max(10080, min(10880, b.x + b.vx*dt)); b.state = 'idle'
  else
    b.vx = 0
    if best then
      b.face = best.d > 0 and 1 or -1
      if C.bt <= 0 then
        C.bt = 1.5; b.clashT = 0.28; S.play('clang', 0.5)
        local e = best.e
        e.hp = e.hp - 1; e.hitT = 0.2; e.vx = b.face*120
        if e.hp <= 0 then G.slay(e, b.face) end
      end
    end
  end
end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if pcx < 5700 then H.scene(pcx > 4400 and 'emboscada' or 'navidad', 'navidad') elseif C.duel then H.scene('marques', 'palace') elseif pcx < 7700 or pcx > 14000 then H.scene('sigilo', 'palace') elseif pcx > 11050 then H.scene('tejados', 'ventisca') else H.scene('alcazar', 'palace') end
  for i, e in ipairs(G.enemies) do if e.kind == 'guard' and not e.skin and not e.sub and i % 4 > 0 then e.skin = 'librea' end end
  if pcx > 900 and not C.fin then C.urraca.hidden = true end

  -- el gentío: los corros que andan y el que te tapa. Dentro se anda despacio
  G.pHidden = false
  for i, c in ipairs(CROWDS) do
    local q = C.crowds[i]
    if c.dx then
      local u = 0.5 - 0.5*math.cos(2*math.pi*(G.t/c.T + (c.ph or 0)))
      local nx = c.x + c.dx*u
      q.dir = nx > q.x and 1 or -1; q.v = (nx - q.x)/max(dt, 1e-4); q.x = nx
    end
    if feet > 480 and abs(pcx - q.x) < c.w and not p.atk and not p.dead then
      G.pHidden = true
      if E.once('gente') then E.note('Aquí no te ven. Con los que andan, puedes ir tapado', 5) end
    end
  end
  -- ¿te da la luz? En la plaza, siempre; en las cocinas, solo junto a los candelabros
  G.pLit = pcx < 5700 or abs(pcx - 6080) < 230 or abs(pcx - 7440) < 230 or pcx > 7700
  -- escondido entre la gente, los que te seguían te pierden
  if G.pHidden then
    C.hideT = (C.hideT or 0) + dt
    if C.hideT > 1.6 then for _, e in ipairs(G.enemies) do if e.zone == 'pz' and e.state == 'chase' and abs(e.x - p.x) > 130 then e.state = 'patrol'; e.hunt = nil; e.sus = 0; e.t = 0; e.watch = true; e.bounds = e.bounds or {e.x - 150, e.x + 150} end end end
  else C.hideT = 0 end

  if C.ally and not C.fin and pcx < 11060 then ally(G, E, dt) end

  -- el duelo a oscuras: cada tercio de la pelea apaga un candelero
  local f = C.fad
  if f and not C.fin then
    if not C.duel then if f.state == 'chase' or f.state == 'windup' then f.state = 'patrol' end; f.vx = 0; f.x = 15100; f.face = pcx < f.x and -1 or 1
    else
      if C.out < 2 and f.hp <= ({10, 5})[C.out + 1] and f.state ~= 'lock' and f.state ~= 'stun' then
        C.out = C.out + 1; C.outT = 0
        E.q = {}
        if C.out == 1 then E.say{{CO, '¡Señor! ¡Se ha perdido la flota!'}, {FA, 'Ya lo sé. La vendí yo en mayo.'}} else E.say{{FA, 'Una sola vela. Así escribía yo las cuentas.'}} end
        E.note(C.out == 1 and 'Apaga las velas: fíjate en el brillo de su espada' or 'Queda una vela. Espera su golpe y páralo', 4)
      end
      if C.outT then
        C.outT = C.outT + dt
        if C.outT > 0.3 then C.outT = nil; CANDLES[C.out == 1 and 1 or 3].on = false; S.play('soplo', 0.8) end
      end
    end
  end
  if C.fin and C.fin ~= 'done' then
    C.fin = C.fin + dt
    if C.fin > 1 and not E.line and not E.q[1] then
      C.fin = 'done'; E.q = {}
      for _, c in ipairs(CANDLES) do c.on = true end
      f.x = 15180; f.face = -1; f.vx = 0
      H.put(p, 15040, 220, 1); C.brac.hidden = false; H.put(C.brac, 14900, 220, 1); C.urraca.hidden = false; H.put(C.urraca, 14770, 220, 1)
      G.fade = 1; G.snapCamera(); E.play('final')
    end
  end
end

-- luces de la penumbra: los candeleros encendidos y el brillo de los aceros
function C.lights(G, E, add)
  for _, c in ipairs(CANDLES) do if c.on then add(c.x, 130, 330) end end
  local f = C.fad
  if f and C.duel and (f.state == 'windup' or f.state == 'strike' or f.state == 'stun') then add(f.x + f.w/2 + f.face*20, f.y + 30, 150) end
  if G.p.atk or (G.p.clashT or 0) > 0 then add(G.p.x + G.p.w/2 + G.p.face*20, G.p.y + 34, 130) end
end

---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I)
  local p = G.p
  if p.dead then return false end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.bar or p.barLast or p.tap or p.shim then return require('soltura').bot(G, I) end
  if p.hang then I.mx = p.hang.d; I.jump = true; return true end
  if C.fin then I.mx = 0; return true end
  if C.duel and C.fad and H.hunt(G, I, function(e) return e == C.fad end) then return true end
  return H.gates(G, I)
end

---------------------------------------------------------------- dibujo propio
local lg = love.graphics
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end

function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.8) end
  if on(0, 4320) then
    -- los puestos de Navidad
    for i, x in ipairs(STALLS) do
      P('stall'..((i - 1) % 4 + 1), x, 526, i % 2 == 0 and -250 or 250, 268, 0.92)
      if STALLS[i+1] then T.spr('xgarland', (x + STALLS[i+1])/2, 268, STALLS[i+1] - x - 200, 170, 0.5, 0, 0, 1, 0.8) end      -- de toldo a toldo
      glow(A, x, 400, 170, 0.13 + 0.02*sin(t*5 + i))
    end
    P('sedan', 830, 526, nil, 150, 0.85); P('snowwood', 1420, 526, 130); P('chestnuts', 2070, 526, nil, 130, 0.95); P('wanted', 1930, 526, nil, 170, 0.95); P('wanted', 3780, 526, nil, 170, 0.95); P('xcart', 3260, 526, nil, 160, 0.85); P('chestnuts', 3900, 526, nil, 126, 0.95)
    P('vendor', 2600, 526, nil, 122, 0.95)
    glow(A, 2070, 470, 80, 0.22 + 0.04*sin(t*9)); glow(A, 3900, 470, 80, 0.22 + 0.04*sin(t*8))
  end
  if on(4320, 5740) then
    -- soportales: muro del fondo en sombra
    T.backdrop('fondo_soportales', 4320, 5740, 60, 480, 1)
    for i = 0, 3 do T.spr('hlamp', 4660 + i*330, 180, nil, 80, 0.5, 0, 0, 1, 0.9); glow(A, 4660 + i*330, 236, 120, 0.2) end
    P('barrels3', 4830, 524, nil, 100); P('snowwood', 5190, 524, 130); P('wanted', 4980, 526, nil, 170)
  end
  if on(5740, 7720) then
    T.backdrop('fondo_cocinas', 5740, 7720, -120, 700, 0.95)
    P('ktable', 6250, 522, 240); P('fireplace', 6980, 522, nil, 210); P('cupboard', 7250, 522, nil, 190); P('ktable', 7560, 522, 200); P('oven', 5960, 522, 150)
    glow(A, 6980, 460, 130, 0.2 + 0.04*sin(t*9))
  end
  if on(7720, 11040) then
    T.backdrop('fondo_retratos', 7720, 11040, -400, 660, 1.1)
    lg.setColor(0.03, 0.02, 0.03); lg.rectangle('fill', 9260, 256, 800, 900)
    K.fill('stone', 7720, 256, 490, 900, 'stone', 0.4, 0, 0, 256)
    P('mcurtain', 8240, 224, nil, 330, 0.9); P('console', 8420, 224, nil, 100, 0.95); P('parmor', 8950, 224, nil, 165, 0.95); P('emperor', 9080, 224, nil, 150, 0.95)
    P('emperor', 10190, 224, nil, 150, 0.95); P('console', 10540, 224, nil, 100, 0.95); P('parmor', 10700, 224, nil, 165, 0.95); P('mchair', 10820, 224, nil, 112, 0.95)
  end
  if on(14040, 15980) then
    T.backdrop('fondo_despacho', 14040, 15980, -400, 660, 1.2)
    P('ebony', 14240, 224, nil, 190, 1); P('mclock', 14390, 224, nil, 180, 1); P('parmor', 14700, 224, nil, 160, 0.95); P('ladyport', 14850, 90, nil, 170, 1); P('mbrazier', 14930, 224, 110, nil, 1)
    P('marqport', 15270, 60, nil, 190, 1.05); P('mchair', 15370, 224, nil, 128, 1); P('mdesk', 15260, 226, 210, nil, 1.05); P('ledgpile', 15480, 226, nil, 74, 1); P('mglobe', 15740, 224, nil, 130, 1); P('mcurtain', 15860, 224, nil, 380, 0.9)
  end
end

local function people(t, i, c, q, front)
  local T = K.tb
  local n = front and 2 or 3
  for k = 0, n-1 do
    local x = q.x + (k - (n-1)/2)*c.w*(front and 1.05 or 0.62) + (front and 8 or 0)
    local bob = c.dx and abs(sin(t*5 + k*1.7 + i))*3 or sin(t*1.1 + k + i)*1.2
    local dir = (c.dx and (q.dir or 1) or (k % 2 == 0 and 1 or -1))
    local b = K.box['folk'..((k + i*(front and 3 or 1)) % 4 + 1)]
    local h = front and 126 or 118
    T.spr('folk'..((k + i*(front and 3 or 1)) % 4 + 1), x, 524 - bob + (front and 6 or 0), b[3]/b[4]*h*dir, h, 0.5, 1, 0, 1, front and 1 or 0.78)
  end
end

function C.draw(G, E, t, A, x0, x1)
  local T = K.tb
  local function on(a, b) return x1 > a and x0 < b end
  -- nieve en el suelo de la plaza
  if on(0, 4320) then lg.setColor(0.8, 0.85, 0.94); for x = max(0, floor(x0/46)*46), min(4300, x1), 46 do lg.ellipse('fill', x + 20, 521, 30, 4 + 2*sin(x)) end end
  for i, c in ipairs(CROWDS) do local q = C.crowds[i]; if on(q.x - 260, q.x + 260) then people(t, i, c, q, false) end end
  -- nieve en los tejados
  for _, s in ipairs(G.L.solids) do if s.kind == 'roof' and on(s.x, s.x + s.w) then lg.setColor(0.8, 0.85, 0.94); for x = s.x, s.x + s.w - 30, 46 do lg.ellipse('fill', x + 22, s.y + 1, 30, 5 + 2*sin(x)) end end end
  -- pilares de los soportales
  if on(4300, 5760) then
    for i = 0, 3 do
      local x = 4345 + i*440
      K.fill('stone', x - 26, 180, 52, 340, 'stone', 0.8, 0, 0, 256); lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', x + 8, 180, 18, 340)
      K.fill('stone', x - 38, 180, 76, 26, 'stone', 0.95, 0, 0, 256); K.fill('stone', x - 36, 494, 72, 26, 'stone', 0.95, 0, 0, 256)
    end
  end
  for _, s in ipairs(G.L.solids) do if s.kind == 'chandelier' and on(s.x - 50, s.x + 200) then glow(A, s.x + 70, s.y - 14, 150, 0.2) end end
  -- los candeleros del despacho
  for _, c in ipairs(CANDLES) do
    if on(c.x - 100, c.x + 100) then
      T.spr(c.on and 'mcandle' or 'mcandle0', c.x, 224, nil, 150, 0.5, 1); if c.on then glow(A, c.x, 90, 150 + 6*sin(t*8 + c.x), 0.35) else lg.setColor(0.7, 0.7, 0.75, 0.25); for k = 0, 3 do lg.circle('fill', c.x + 5*sin(t*2 + k), 74 - k*16 - (t*20 % 16), 4 + k*2) end end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

-- por delante de Montiel: la gente que lo tapa
function C.drawFront(G, E, t, A, x0, x1)
  for i, c in ipairs(CROWDS) do local q = C.crowds[i]; if q.x + 260 > x0 and q.x - 260 < x1 then people(t, i, c, q, true) end end
  if G.pHidden then
    local p = G.p; local x, y = p.x + p.w/2, p.y - 26 + 2*sin(t*3)
    lg.setColor(0.08, 0.05, 0.05, 0.7); lg.ellipse('fill', x, y, 17, 10); lg.setColor(0.95, 0.88, 0.7); lg.setLineWidth(2.4); lg.arc('line', 'open', x, y - 4, 11, 0.5, 2.64); for k = -1, 1 do lg.line(x + k*6, y + 6, x + k*8, y + 11) end
    lg.setLineWidth(1)
  end
  lg.setColor(1, 1, 1)
end
return C
