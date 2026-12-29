-- Capítulo 11: La marea. Guion, sucesos y dibujo propio sobre marea.lua. BORRADOR EN GRIS (2.71).
-- Septiembre de 1628, entre el galeón y la sierra: Esperanza esconde a Montiel, herido, en las salinas. Coherencia: hasta la carta del
-- final nadie dice quién manda (Montiel y la Urraca solo saben que es alguien muy alto); Bracamonte no miente y no se bate aquí;
-- Inés cuenta la verdad en su carta. Mecánica nueva: la marea (C.tt, L.water): baja, sube, alta y baja otra vez, con campana.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local B = require 'borrador'
local P = require 'solturaP'
local C = {}
local lg = love.graphics
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, ES, BR, MA = 'MONTIEL', 'LA URRACA', 'ESPERANZA', 'BRACAMONTE', 'MATÓN'
local say = H.say

C.names = {}
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO UNDÉCIMO', title='La marea', place='Salinas de Cádiz, septiembre', goal='salir de las salinas antes de que os encuentren',
      text='Lo que sabes: los papeles del galeón cuentan que los ladrones vendieron la ruta de la flota del rey. Caíste al mar herido y Esperanza te escondió en las salinas. Llevas un mes curándote. Esta noche os han encontrado.'}},
  },
  final = {
    say(ES, 'Llegó ayer para ti. Es de doña Inés.'),
    say(M, '«Quien manda es mi padre, el marqués.»'),
    say(U, '¿Su propio padre?'),
    say(M, '«Guarda sus papeles en un monasterio de la sierra. Va a mandar quemarlos.»'),
    say(U, 'La sierra. Con lo que me gusta el frío.'),
    {snd={'bell', 0.8}, title='Capítulo 12', sub='La sierra'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.5) end},
  },
}
function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == ES then return C.esp end
  if who == BR then return C.brac end
end

---------------------------------------------------------------- la marea
-- baja LOW s, sube UP s, alta HIGH s y baja DOWN s. La campana suena BELL s antes de subir.
local LOW, UP, HIGH, DOWN, BELL = 7, 3, 5, 3, 1.6
local T = LOW + UP + HIGH + DOWN
local AIR = 2.2                                         -- lo que se aguanta debajo del agua
local function level(t, a, b)
  local k
  if t < LOW then k = 0 elseif t < LOW + UP then k = (t - LOW)/UP elseif t < LOW + UP + HIGH then k = 1 else k = 1 - (t - LOW - UP - HIGH)/DOWN end
  k = k*k*(3 - 2*k)
  return a + (b - a)*k, k
end
C.level = level
local BANKS = {{13500, 15200, 'fango'}, {16300, 18600, 'playa'}}
local PLAYA = {id='cm_playa', x0=16360, x1=18540, y=640, gap=1.6, delay=1.2, waves={
  {{kind='guard', x=17200, up=260}, {kind='guard', x=17380, up=260}, {kind='guard', x=17500, up=260}},
  {{kind='halberd', x=16920, y=480, up=260}, {kind='guard', x=17280, up=260}, {kind='guard', x=17440, up=260}, {kind='guard', x=17710, y=480, up=260}},
  {{kind='halberd', x=16920, y=480, up=260}, {kind='halberd', x=17710, y=480, up=260}, {kind='guard', x=17200, up=260}, {kind='sailor', x=17400, up=260}, {kind='guard', x=18000, up=260}},
}}
local POSTS = {{620, 480}, {4180, 480}, {8050, 480}, {12850, 480}, {15400, 480}, {19350, 480}}

C.triggers = {
  {id='choza', x0=60, x1=400, y0=470, y1=490, fn=function(G, E)
    E.say{{U, 'Arriba, capitán. Vienen con antorchas.'}, {ES, 'Salid por las salinas. Tengo una barca detrás de la torre.'}}
    E.setGoal('Sigue el camino de las salinas', {x=1620, y=430}, 'Salinas')
  end},
  {id='paga', x0=900, x1=1100, y0=470, y1=490, say={{MA, '¡Ese es! ¡Cien ducados por él!'}}},
  {id='orilla', x0=2300, x1=2590, y0=470, y1=490, fn=function(G, E)
    E.say{{ES, 'Con la marea baja se pasa andando.'}, {ES, 'Cuando oigas la campana, busca un sitio alto.'}}
    E.setGoal('Cruza con la marea baja', {x=3950, y=430}, 'Otra orilla')
  end},
  {id='balsa', x0=4450, x1=4690, y0=470, y1=490, fn=function(G, E)
    E.setGoal('Súbete a la balsa: el agua te levanta hasta el muro', {x=5485, y=580}, 'Balsa')
  end},
  {id='muro', x0=5620, x1=6200, y0=120, y1=140, fn=function(G, E) E.setGoal('Sigue hacia la torre', {x=6840, y=430}, 'Torre') end},
  {id='cano', x0=6760, x1=6890, y0=470, y1=490, say={{U, 'Ese caño no lo seca ni la marea. Usa la soga.'}}},
  {id='barco', x0=8200, x1=8680, y0=470, y1=490, fn=function(G, E)
    E.say{{U, '¿Un barco en medio del barro?'}, {M, 'Desde arriba se ve toda la salina.'}}
    E.setGoal('Trepa a lo alto del barco varado', {x=9900, y=-240}, 'Barco')
  end},
  {id='cofa', x0=11060, x1=11360, y0=-190, y1=-170, fn=function(G, E) E.setGoal('Baja por la maroma', {x=12650, y=420}, 'Maroma') end},
  {id='islote', x0=13050, x1=13490, y0=470, y1=490, fn=function(G, E)
    E.q = {}; E.say{{U, 'Esos no saben de mareas.'}, {M, 'Pues que aprendan.'}}
    E.setGoal('Llega a la otra orilla', {x=15300, y=430}, 'Otra orilla')
    E.note('El agua se lleva a los que pillas abajo', 6)
  end},
  {id='playa', x0=16180, x1=16700, y0=470, y1=660, fn=function(G, E)
    E.q = {}; E.say{{MA, '¡Ya es nuestro!'}, {M, 'Eso decidlo cuando suba el agua.'}}
    E.setGoal('Aguanta en la playa. Sube a las peñas con la marea alta')
    PLAYA.onEnd = function(G, E) C.shout = 0; S.play('gate', 0.7); H.put(C.brac, 19250, 480, -1); E.setGoal('Llega a la barca', {x=19500, y=430}, 'Barca') end
    PLAYA.k = 0; B.start(C, PLAYA)
  end},
  {id='brac', x0=18850, x1=19060, y0=470, y1=490, fn=function(G, E)
    E.q = {}; E.setGoal(nil); C.fin = 0
    E.say{{BR, 'Alto, capitán. Tenía orden de prenderos.'}, {M, 'Pues ya me tenéis.'}, {BR, 'Mis hombres no cobran cien ducados. Estos sí. ¿Quién les paga?'},
      {M, 'Alguien muy alto.'}, {BR, 'Entonces no os he visto. Averiguadlo.'}}
  end},
}
C.on = {
  respawn = function(G, E) C.tt, C.air = 0, 0; B.retry(C, G) end,
  door = function() return true end,
}
C.allNames = H.allNames

function C.setup(G, E)
  E.goal = nil
  C.urraca = E.npc('urraca', 620, 480, 'idle', -1)
  C.esp = E.npc('monk', 480, 480, 'idle', -1); C.esp.skin = 'esperanza'
  C.brac = E.npc('elite', 19250, 480, 'idle', -1); C.brac.hidden = true
  C.lance, C.tt, C.air, C.post, C.fin, C.shout, C.k = nil, 0, 0, 1, nil, nil, 0
  G.L.water = 700
  for _, s in ipairs(G.L.solids) do if s.float then s.by = 630 end end
end

local function bank(L, cx) for _, z in ipairs(L.flows) do if cx > z.x0 and cx < z.x1 then return z end end end
C.bank = bank
function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  B.dress(G, {guard={'bandolero', 'thug', 'bandolero2'}, halberd={'contra', 'hachero'}, sailor={false}})
  if C.lance then H.scene('abordaje', 'waves') elseif pcx < 2000 or pcx > 13400 and pcx < 16000 then H.scene('emboscada', 'waves') elseif pcx > 18700 then H.scene('camino', 'waves') else H.scene('sigilo', 'waves') end
  -- la marea solo corre cuando se está jugando; la primera campana espera a la orilla
  local was = C.tt
  C.tt = (C.tt + dt) % T
  L.water, C.k = level(C.tt, L.tide.low, L.tide.high)
  local near = pcx > 2100 and pcx < 18700
  if near and was < LOW - BELL and C.tt >= LOW - BELL then S.play('bell', 0.55, 1.3); if E.once('campana') then E.note('¡Sube la marea!', 3) end end
  if near and was < LOW and C.tt >= LOW then S.play('splash', 0.5, 0.6) end
  for _, z in ipairs(L.flows) do z.y0, z.y1 = L.water + 70, 1300; if C.k < 0.15 then z.y0 = 5000 end end
  for _, s in ipairs(L.solids) do if s.float then s.by = min(630, L.water - 6) end end
  -- el agua se lleva a los que pillan abajo
  for _, e in ipairs(G.enemies) do
    if e.state ~= 'dead' and e.y + e.h > L.water + 84 and bank(L, e.x + e.w/2) and abs(e.x - p.x) < 1500 then
      e.wet = (e.wet or 0) + dt
      if e.wet > 0.5 then
        S.play('splash', 0.7); G.slay(e, -1); e.lance = nil
        if E.once('ahogado') then E.say{{MA, '¡No sé nadar!'}} end
      end
    end
  end
  -- y a Montiel, si se queda
  if not p.dead and not G.rew and p.y + 12 > L.water and bank(L, pcx) and feet > L.water + 60 then
    C.air = C.air + dt
    if C.air > AIR then
      C.air = 0; S.play('splash', 0.8); p.hp = p.hp - 1; S.play('hurt', 0.6); E.note('Te arrastra la marea. Cruza cuando el agua esté baja', 5); G.respawn(p.hp <= 0); return
    end
  else C.air = max(0, C.air - dt*2) end

  H.posts(C, G, POSTS)
  if pcx > 2700 then
    local far = C.fin or pcx > 15000
    if far and C.esp.x < 10000 then H.put(C.esp, 19480, 480, -1) elseif not far and C.esp.x < 10000 and pcx > 3300 then C.esp.hidden = true end
  end
  if C.fin and not E.line and not E.q[1] then
    C.fin = C.fin + dt
    if C.fin > 0.7 and not C.gone then
      C.gone = true; E.walk(C.brac, {{C.brac.x + 14, 480}, {19560, 480}}, 300, function(n) n.hidden = true end)
    end
    if C.fin > 2 and p.ground then C.fin = nil; C.gone = nil; C.brac.hidden = true; H.put(C.urraca, 19270, 480, -1); H.put(C.esp, 19170, 480, -1); E.play('final') end
  end
  B.step(C, G, E, dt)
end

---------------------------------------------------------------- autómata
C.free = {{9900, 11120, -500, -100}, {11200, 12600, -300, 400}}
local function high(L, cx)                              -- el sitio alto más cercano desde el fango
  local best, bd
  for _, s in ipairs(L.solids) do
    if s.y == 480 and s.kind == 'roof' then
      local x = max(s.x + 60, min(s.x + s.w - 60, cx))
      if not bd or abs(x - cx) < bd then best, bd = x, abs(x - cx) end
    end
  end
  return best
end
function C.bot(G, I)
  local p, L = G.p, G.L
  if p.dead then return false end
  local cx, feet = p.x + p.w/2, p.y + p.h
  if C.fin then I.mx = 0; return true end
  if p.barLast and not p.bar and not p.ground and cx > 10740 and cx < 11130 then I.mx = 1; I.jump = true; if p.vy > 0 and p.jumps > 0 then I.jumpP = true end; return true end   -- de la última verga a la cofa
  local z = bank(L, cx)
  local left = LOW - C.tt                               -- segundos de marea baja que quedan
  -- la balsa: esperar encima a que suba
  if cx > 5380 and cx < 5600 and feet > 200 then
    if p.support and p.support.float then
      if L.water < 508 then I.mx = 1; I.jump = true; if G.t % 0.2 < 0.02 and p.support.y < 505 then I.jumpP = true end else I.mx = cx < 5480 and 1 or (cx > 5530 and -1 or 0) end
      return true
    elseif not p.ground then I.mx = 1; I.jump = true; if p.vy > -60 and p.jumps > 0 then I.jumpP = true end; return true end
  end
  if z and z.x0 ~= 6900 and p.ground and feet > 600 and C.lance and (left < 1.8) then
    local x = high(L, cx); I.mx = x > cx and 1 or -1
    if abs(x - cx) < 190 then I.jump = true; if G.t % 0.4 < 0.02 then I.jumpP = true end end
    return true
  end
  if C.lance and feet < 500 and (left < 2.5) then
    if H.hunt(G, I, function(e) return e.lance end, 115) then local s = p.support; if s and (cx + I.mx*60 < s.x or cx + I.mx*60 > s.x + s.w) then I.mx = 0 end; return true end
    I.mx = 0; return false
  end
  if C.lance and not p.ground and left < 1.8 then local x = high(L, cx); I.mx = x > cx + 10 and 1 or (x < cx - 10 and -1 or 0); I.jump = true; return true end
  -- a la orilla: esperar la marea baja
  if p.ground and not C.lance and feet < 500 and feet > 470 then
    local n = bank(L, cx + 130)
    if n and n.x0 ~= 6900 and left < min(6.2, (n.x1 - n.x0)/380 + 1.2) then I.mx = 0; return true end
  end
  return B.bot(C, G, I)
end

---------------------------------------------------------------- dibujo propio
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end
function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function D(name, x, y, w, h, m) if x + 500 > v.x0 and x - 500 < v.x1 then T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.8) end end
  -- la choza de los salineros
  D('lookout', 260, 486, nil, 330, 0.55); D('nets', 780, 486, nil, 190); D('sacks3', 560, 486, 120); D('amphorae', 900, 486, nil, 110); D('handcart', 1240, 486, 170); D('sacks3', 1930, 486, 150); D('nets', 2150, 486, nil, 180)
  -- sacos de sal en los diques
  for _, x in ipairs{1450, 2330, 4260, 6480, 8150, 13120, 16080} do D('sacks3', x, 486, 150); D('sacks3', x + 120, 486, -110, nil, 0.7) end
  D('shipbell', 2480, 486, nil, 120); D('shipbell', 4600, 486, nil, 120); D('shipbell', 13400, 486, nil, 120); D('shipbell', 16220, 486, nil, 120)
  D('nets', 4400, 486, nil, 170); D('lookout', 8380, 486, nil, 340, 0.6); D('casks', 8980, 404, 150); D('cargo2', 9330, 404, 150)
  D('sladder', 10120, -176, nil, 200, 0.7)
  D('anchor', 12780, 486, nil, 150); D('nets', 13250, 486, nil, 180); D('sacks3', 15620, 486, 140); D('handcart', 15800, 486, 170)
  D('caravel', 17300, 700, nil, 420, 0.42)
  D('boat', 19520, 520, 260, nil, 0.95); D('sacks3', 19330, 486, 120)
  -- los palos del barco varado, detrás de todo
  if v.x1 > 8600 and v.x0 < 11500 then
    for _, m in ipairs{{9050, -420, 400}, {9990, -640, -180}, {11210, -560, 680}, {10376, -520, 700}, {10716, -540, 700}} do lg.setColor(1, 1, 1); for y = m[2], m[3] - 1, 150 do T.spr('mastseg', m[1], y, 34, min(152, m[3] - y + 2), 0.5, 0, 0, 1, 0.7) end end
    T.spr('furled', 9050, -300, 460, nil, 0.5, 0.5, 0, 1, 0.75); T.spr('furled', 9990, -520, 560, nil, 0.5, 0.5, 0, 1, 0.75); T.spr('furled', 11210, -470, 420, nil, 0.5, 0.5, 0, 1, 0.75)
    T.spr('shrouds', 9050, 404, nil, 640, 0.5, 1, 0, 1, 0.5); T.spr('flagburg', 9980, -560, 130, nil, 0, 1, 0, 1, 0.8)
  end
end
function C.draw(G, E, t, A, x0, x1)
  local T = K.tb
  local function on(a, b) return b > x0 - 80 and a < x1 + 80 end
  for _, s in ipairs(G.L.solids) do
    if on(s.x, s.x + s.w) then
      if s.wood then
        K.fill('wood', s.x, s.y, s.w, s.h, {0.5, 0.36, 0.24}, 1, 0, 0, 220)
        lg.setColor(0, 0, 0, 0.3); lg.draw(K.gradUp, s.x, s.y + 30, 0, s.w, (s.h - 30)/64)
        T.spr('rail', s.x + s.w/2, s.y + 14, s.w + 10, 30, 0.5, 0.5)
        if s.w > 200 then for k = 0, 1 do T.spr('hlantern', s.x + 90 + k*220, s.y + 200, nil, 90, 0.5, 0.5); glow(A, s.x + 90 + k*220, s.y + 205, 90, 0.35) end end
      elseif s.sluice then
        T.spr('msluice', s.x + s.w/2, s.y + s.h, s.w + 120, nil, 0.5, 1)
        for y = s.y, s.y + s.h - 10, 140 do T.spr('plankpanel', s.x + s.w/2, y, s.w, min(142, s.y + s.h - y), 0.5, 0, 0, 1, 0.85) end
        lg.setColor(0.2, 0.13, 0.08); lg.rectangle('fill', s.x - 30, s.y - 14, 18, 700); lg.rectangle('fill', s.x + s.w + 12, s.y - 14, 18, 700); lg.rectangle('fill', s.x - 44, s.y - 26, s.w + 88, 22)
      elseif s.cofa then T.spr('nest', s.x + s.w/2, s.y + 150, s.w + 40, 210, 0.5, 1); T.spr('plankpanel', s.x + s.w/2, s.y, s.w, 16, 0.5, 0) end
    end
  end
  -- la garrucha del caño
  for _, h in ipairs(G.L.hooks) do
    if on(h.x - 400, h.x + 100) then
      lg.setColor(0.24, 0.16, 0.1); lg.rectangle('fill', h.x - 330, h.y - 60, 22, 540); lg.rectangle('fill', h.x - 340, h.y - 60, 380, 20)
      lg.setLineWidth(12); lg.line(h.x - 318, h.y + 90, h.x - 190, h.y - 46)
      K.ropeLine(h.x, h.y - 40, h.x, h.y, 5, 0.9)
      if not (G.p.swing and G.p.swing.hook == h) then K.ropeLine(h.x, h.y, h.x + 5*sin(t*1.6), h.y + h.len, 7, 1) else K.ropeLine(h.x, h.y, G.p.x + G.p.w/2, G.p.y + 6, 7, 1) end
      T.spr('ring', h.x, h.y, 26, nil, 0.5, 0.5)
    end
  end
  P.draw(G, x0, x1)
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
function C.overlay(G, E, t, A)
  local W, p = G.W, G.p
  lg.setColor(0.9, 0.95, 1, 0.12); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54)
  local pcx = p.x + p.w/2
  if pcx > 2100 and pcx < 18650 then
    -- la marca de la marea: una regla con el agua dentro
    local x, y, h = W - 74, 250, 170
    lg.setColor(0.05, 0.04, 0.07, 0.6); lg.rectangle('fill', x - 7, y - 7, 34, h + 14, 5, 5)
    lg.setColor(0.45, 0.33, 0.2); lg.rectangle('fill', x - 3, y - 3, 26, h + 6, 3, 3)
    lg.setColor(0.16, 0.13, 0.13); lg.rectangle('fill', x, y, 20, h)
    local k = 0.1 + 0.8*C.k
    lg.setColor(0.35, 0.62, 0.72); lg.rectangle('fill', x, y + h*(1 - k), 20, h*k)
    for i = 1, 5 do lg.setColor(0.9, 0.8, 0.6, 0.6); lg.rectangle('fill', x, y + h*i/6, i % 2 == 0 and 12 or 7, 2) end
    if C.tt > LOW - BELL and C.tt < LOW + UP and t % 0.4 < 0.2 then lg.setColor(1, 0.7, 0.3, 0.9); lg.setLineWidth(3); lg.rectangle('line', x - 8, y - 8, 36, h + 16, 6, 6) end
  end
  if C.air > 0.15 then lg.setColor(0.05, 0.2, 0.3, min(0.6, C.air/AIR*0.6)); lg.rectangle('fill', 0, 0, W, 720) end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
