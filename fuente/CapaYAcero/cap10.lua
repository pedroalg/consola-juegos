-- Capítulo 10: San Blas de la Nieve. Guion, sucesos y dibujo propio sobre monasterio.lua (ver escena.lua).
-- Reglas del capítulo: es Santa Brígida otra vez, pero ahora el socorro llega; Vela paga su traición sosteniendo la puerta y muere;
-- Lesage ofrece la rendición tres veces y cumple su palabra las tres; los recibos no están aquí, sino en Segovia.
-- Mecánica nueva: las puertas. Por un portillo abierto no paran de entrar hasta que cortas la soga de su rastrillo; y en la
-- iglesia hay que proteger la tranca del portón (C.bar) de los que bajan con hachas, con un mosquete fijo de ayuda.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local C = {}
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, BE, VE, LE, SE = 'MONTIEL', 'LA URRACA', 'FRAY BERNABÉ', 'VELA', 'LESAGE', 'LA SERRANA'
local say = H.say

C.names = {
  {id='c10_robles', x=4900, y=170, name='Diego Robles', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c10_mena', x=9425, y=965, name='Antón de Mena', role='Pífano.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c10_salas', x=13375, y=-310, name='Bartolomé Salas', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO DÉCIMO', title='San Blas de la Nieve', place='La misma noche', goal='defender el monasterio y encontrar los papeles',
      text='Lo que sabes: el marqués te negó la ayuda en Santa Brígida. Ahora paga a cuarenta mercenarios para quemar sus papeles, contigo dentro. Los manda Adrien Lesage, el Valón. Sois cuatro y no podéis bajar hasta que amanezca.'}},
  },
  final = {
    say(VE, '¿Ha aguantado la puerta, mi capitán?'),
    say(M, 'Ha aguantado, sargento.'),
    say(VE, 'Yo os vendí por mi hijo. Hoy ya no debo nada.'),
    say(BE, 'Descansa, Tomás.'),
    say(U, 'El marqués guarda los recibos en Segovia. En la casa de la moneda.'),
    say(M, 'Pues a Segovia. Primero lo enterramos.'),
    {snd={'bell', 0.8}, title='Capítulo 11', sub='El Ingenio'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.5) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == BE then return C.fraile end
  if who == VE then return C.vela end
  if who == SE then return C.serrana end
  if who == LE then return C.lesage end
end

local DOOR = 12100                                      -- el portón de la iglesia, en la pared del fondo
local GUN = 11560                                       -- el mosquete fijo
local DROPS = {11060, 11380, 12780, 13060}              -- ventanas por donde se descuelgan
local WAVES = {{'axe', 'guard', 'axe'}, {'axe', 'guard', 'axe', 'halberd'}, {'axe', 'axe', 'guard', 'axe', 'guard'}}
local POSTS = {{330, 520}, {3800, 520}, {5740, 520}}

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='salida', x0=150, x1=640, y0=510, y1=530, fn=function(G, E)
    E.say{{BE, 'Entran por los tres portillos del claustro. Ciérralos.'}, {U, '¿Con qué?'}, {BE, 'Corta la soga y cae el rastrillo.'}}
    E.setGoal('Corta la soga de los tres portillos', function() return C.nextRope(G) end, 'Soga')
  end},
  {id='refectorio', x0=3720, x1=4000, y0=510, y1=530, fn=function(G, E)
    E.say{{U, 'Están rompiendo las ventanas.'}}
    E.setGoal('Cruza el refectorio hasta la biblioteca', {x=5640, y=460}, 'Biblioteca')
  end},
  {id='biblio', x0=5720, x1=6000, y0=510, y1=530, fn=function(G, E)
    E.setGoal('Busca los papeles del marqués, arriba', {x=7520, y=-210}, 'Papeles')
  end},
  {id='papeles', x0=7420, x1=7720, y0=-170, y1=-150, fn=function(G, E)
    G.flags.c10_libro = true; S.play('check', 0.6, 0.8); S.play('gate', 0.7)
    E.q = {}; E.say{{M, 'Aquí está la cuenta. Pero faltan los recibos firmados.'}, {M, '«Guardados en el Ingenio de Segovia.»'}}
    E.setGoal('Baja a la cripta: por allí se sale', {x=8130, y=600}, 'Cripta')
  end},
  {id='cripta', x0=8050, x1=8400, y0=1150, y1=1170, fn=function(G, E)
    E.setGoal('Cruza la cripta', {x=10200, y=1110}, 'Salida')
  end},
  {id='vela', x0=9860, x1=10200, y0=1150, y1=1170, fn=function(G, E)
    E.q = {}; E.say{{VE, 'Capitán. Soy Vela.'}, {M, 'Me entregaste en Sevilla.'}, {VE, 'Sí. Vengo a pagarlo. Van a tirar la puerta de la iglesia.'}}
    E.setGoal('Sube a la iglesia', {x=10800, y=480}, 'Iglesia')
  end},
  {id='iglesia', x0=10920, x1=11300, y0=510, y1=530, fn=function(G, E)
    C.ig = 'wave'; C.igN = 0; C.igT = 0.6; C.bar = 100
    H.put(C.vela, 12230, 520, -1); C.fraile.hidden = false; H.put(C.fraile, 11950, 520, 1)
    E.q = {}; E.say{{BE, 'Bajan con hachas a quitar la tranca. ¡Que no lleguen!'}}
    E.setGoal('Protege la tranca del portón', {x=DOOR, y=420}, 'Portón')
  end},
  {id='torre', x0=13300, x1=13800, y0=510, y1=530, fn=function(G, E)
    E.setGoal('Sube al campanario y toca la campana', {x=14130, y=-330}, 'Campana')
  end},
  {id='duelo', x0=14760, x1=15300, y0=-270, y1=-250, cond=function(G) return G.flags.campana end, fn=function(G, E)
    C.duel = true
    E.q = {}; E.say{{LE, 'Mis hombres se han ido, señor. Yo he cobrado. Hasta el alba, peleo.'}}
    E.setGoal('Vence a Lesage: párale la espada o cógelo recargando')
  end},
}

function C.nextRope(G)
  for _, lv in ipairs(G.L.levers) do if lv.port and not G.flags[lv.id] then return lv end end
end

---------------------------------------------------------------- sucesos
C.on = {
  lever = function(G, E, lv)
    if lv.port then
      S.play('rope', 0.7); S.play('gate', 0.9); G.shake = max(G.shake or 0, 8)
      if not C.nextRope(G) then E.setGoal('Acaba con los que han entrado') elseif E.once('uno') then E.note('Portillo cerrado. Por ahí ya no entra nadie', 4) end
    elseif lv.id == 'campana' then
      C.ringT = 0
      E.setGoal(nil)
      E.q = {}; E.say{{M, 'En Santa Brígida no vino nadie.'}, {SE, '¡Arriba, los míos! ¡A por ellos!'}, {M, 'Esta vez sí.'}}
      H.clear(G, 'te')
      E.walk(C.serrana, {{14900, -260}, {14480, -260}}, 330)
      E.setGoal('Sal a la terraza', {x=15000, y=-310}, 'Terraza')
    end
  end,
  lesson = function(G, E, e) if E.once('leccion') then E.note('Para su estocada (PARAR) y contesta. Tras el tiro, recarga: entonces también', 5) end end,
  down = function(G, E, e)
    if e ~= C.lesage or C.fin then return end
    C.fin = 0
    E.q = {}; E.setGoal(nil); E.say{{LE, 'Me rindo yo, entonces. Nadie más subirá esta noche.'}}
  end,
  respawn = function(G, E, full)
    G.gunN = 1
    if C.ig == 'wave' then H.clear(G, 'ig'); C.igN = max(0, C.igN - 1); C.igT = 1.2; C.bar = 100 end
    if not C.fin then C.duel = false; E.seen.duelo = nil; C.offer = 0; if C.lesage then C.lesage.offT = nil end end
  end,
  door = function() return true end,
}

C.allNames = H.allNames
function C.setup(G, E)
  E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', POSTS[1][1], POSTS[1][2], 'idle', -1); C.post = 1
  C.fraile = E.npc('monk', 480, 520, 'idle', -1); C.fraile.sc = 1.08; C.fraile.skin = 'bernabe'
  C.vela = E.npc('ibarra', 10180, 1160, 'idle', -1); C.vela.skin = 'vela'
  C.serrana = E.npc('guard', 14900, -260, 'idle', -1); C.serrana.skin = 'serrana'; C.serrana.hidden = true
  C.lesage = nil
  for _, e in ipairs(G.enemies) do if e.sub == 'lesage' then C.lesage = e end end
  C.port = {{t=0.5}, {t=0.5}, {t=0.5}}
  C.ig, C.igN, C.igT, C.bar, C.gunT, C.holdT, C.ringT, C.duel, C.offer, C.shotT, C.fin = nil, 0, 0, 100, 0, nil, nil, false, 0, 3, nil
  G.hasGun = true; G.gunN = 1
  E.setGoal('Habla con fray Bernabé')
end

-- los que llevan hacha no buscan a Montiel: van al portón y golpean la tranca. Si los hieres, se vuelven contra ti un momento
local function axeman(G, E, e, dt)
  local cx = e.x + e.w/2
  if e.state == 'chase' or e.state == 'patrol' then
    e.angry = max(0, (e.angry or 0) - dt)
    if e.angry <= 0 and e.ground then e.state = 'talk'; e.t = 0 end
  elseif e.state == 'talk' then
    local d = DOOR + (e.side or 0)*46 - cx
    if abs(d) > 10 then e.face = d > 0 and 1 or -1; e.vx = e.face*150; e.hitT = 0.6
    else
      e.vx = 0; e.face = (e.side or 1) > 0 and -1 or 1; e.hitT = (e.hitT or 0.6) - dt
      if e.hitT <= 0 then
        e.hitT = 1.05; e.clashT = 0.28; C.bar = C.bar - 5; C.barHit = 0.3
        S.play('hacha', 0.7); G.shake = max(G.shake or 0, 4)
      end
    end
  elseif e.state ~= 'dead' then e.angry = 2.6 end
end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  local low = pcx > 8040 and pcx < 10900 and feet > 560
  L.camMaxY = low and 690 or 90
  for i, e in ipairs(G.enemies) do if not e.skin and not e.sub then
    if e.kind == 'guard' then e.skin = i % 4 == 0 and 'gris' or 'valon' elseif e.kind == 'halberd' then e.skin = 'valon2' elseif e.kind == 'archer' then e.skin = 'mosquetero'; e.musket = true end
  end end
  C.gunT = max(0, C.gunT - dt); C.barHit = max(0, (C.barHit or 0) - dt)

  if C.duel then H.scene('duelo', 'ventisca') elseif low then H.scene('sigilo', 'palace') elseif pcx < 5640 or C.ig == 'wave' or C.ig == 'hold' then H.scene('asedio', 'ventisca') else H.scene('monasterio', 'ventisca') end
  if not C.ig then H.posts(C, G, POSTS) end

  -- los portillos: mientras están abiertos, no paran de entrar
  for i, lv in ipairs(L.levers) do
    local q = C.port[i]
    if lv.port and q then
      q.k = min(1, max(0, (q.k or 0) + (G.flags[lv.id] and dt*3 or 0)))
      if not G.flags[lv.id] and pcx > lv.port - 520 and pcx < lv.port + 900 and feet > 100 then
        q.t = q.t - dt
        if q.t <= 0 then
          q.t = 2.6
          if H.alive(G, 'p'..i) < 2 then
            q.n = (q.n or 0) + 1
            local e = H.enter(G, {x=lv.port, y=520, kind=q.n % 3 == 0 and 'halberd' or 'guard', zone='p'..i, minX=lv.port - 700, maxX=min(3560, lv.port + 700)})
            S.play('step', 0.5)
          end
        end
      end
    end
  end
  if not G.flags.c10_claustro and not C.nextRope(G) and H.alive(G, 'p1') + H.alive(G, 'p2') + H.alive(G, 'p3') == 0 then
    G.flags.c10_claustro = true; E.setGoal('Entra en el refectorio', {x=3640, y=460}, 'Refectorio')
  end

  -- la iglesia: tres tandas contra la tranca
  if C.ig == 'wave' then
    if H.alive(G, 'ig') == 0 then
      C.igT = C.igT - dt
      if C.igT <= 0 then
        if C.igN < #WAVES then
          C.igN = C.igN + 1; C.igT = 1.6
          for i, k in ipairs(WAVES[C.igN]) do
            local x = DROPS[(i + C.igN) % #DROPS + 1] + i*14
            local e = H.enter(G, {x=x, y=520, kind=k == 'axe' and 'guard' or k, zone='ig', minX=10940, maxX=13170}, 420 + i*60)
            if k == 'axe' then e.axe = true; e.skin = 'hachero'; e.side = i % 2 == 0 and 1 or -1 end
          end
          S.play('crumble', 0.5, 1.4)
          if C.igN > 1 then E.note('Tanda '..C.igN..' de '..#WAVES, 3) end
        else
          C.ig = 'hold'; C.holdT = 0
          S.play('ariete', 0.9); G.shake = 14
          E.q = {}; E.setGoal(nil); E.say{{BE, '¡Traen un ariete! ¡La tranca se parte!'}, {VE, 'Yo la sostengo. Vos, a la campana: que os oiga la sierra.'}, {M, 'Vela...'}, {VE, '¡Arriba, mi capitán!'}}
          E.walk(C.vela, {{12230, 520}, {DOOR + 20, 520}}, 200, function(n) n.face = -1 end)
        end
      end
    end
    for _, e in ipairs(G.enemies) do if e.axe then axeman(G, E, e, dt) end end
    if C.bar <= 0 and not p.dead then
      E.note('Han quitado la tranca. Otra vez', 4); S.play('ariete', 0.9); G.respawn(true)
    end
    -- el mosquete fijo: ESPADA junto a la horquilla
    if p.atk and p.ground and abs(pcx - GUN) < 44 and C.gunT <= 0 and p.atk.t < 0.1 then
      C.gunT = 4.5; p.vx = 0
      for s = -8, 8, 8 do G.bolts[#G.bolts+1] = {x=GUN + p.face*50, y=456 + s, vx=p.face*1500, vy=s*3, life=1.2, from='player', gun=true, shot=true} end
      S.play('thunder', 0.9, 1.7); G.flash = max(G.flash or 0, 0.25); G.shake = max(G.shake or 0, 10)
    end
  elseif C.ig == 'hold' then
    C.holdT = C.holdT + dt
    if C.holdT % 2.4 < dt then S.play('ariete', 0.75); G.shake = max(G.shake or 0, 7) end
    if not G.flags.c10_torre and not E.line and not E.q[1] then G.flags.c10_torre = true; E.setGoal('Sube al campanario', {x=13240, y=460}, 'Campanario') end
  end

  -- la campana y el socorro
  if C.ringT then
    local a = C.ringT; C.ringT = a + dt
    if a < 6 and floor(a/1.3) ~= floor((a + dt)/1.3) or a == 0 then S.play('bell', 0.9, 0.8) end
  end

  -- Lesage: a cada tercio de la pelea se para, baja la espada y ofrece la rendición; mientras habla no ataca
  local l = C.lesage
  if l and not C.fin then
    if not C.duel then if l.state == 'chase' or l.state == 'windup' then l.state = 'patrol' end; l.vx = 0; l.x = min(l.maxX, max(15700, l.x))
    else
      local OFF = {'Os ofrezco rendiros. Saldréis vivos.', 'Segunda vez, señor. Es buen trato.', 'Tercera y última. No hay más.'}
      if l.offT then
        l.offT = l.offT - dt; l.state = 'talk'; l.vx = 0; l.face = pcx < l.x and -1 or 1
        if l.offT <= 0 then l.offT = nil; l.state = 'chase'; l.cool = 0.5 end
      elseif C.offer < 3 and l.hp <= ({12, 8, 4})[C.offer + 1] and l.state ~= 'lock' then
        C.offer = C.offer + 1; l.offT = 2.8; l.state = 'talk'; l.guard = l.gmax
        E.q = {}; E.say(LE, OFF[C.offer]); E.say(M, ({'Hoy no.', 'Tampoco.', 'Seguid.'})[C.offer])
      elseif l.state == 'pistol' and l.shot and l.t > 1.15 then l.state = 'stun'; l.t = 0; l.shot = nil; C.shotT = 7
      elseif l.state == 'chase' then
        C.shotT = C.shotT - dt
        if C.shotT <= 0 and abs(pcx - l.x) > 190 then l.state = 'pistol'; l.t = 0; l.shot = nil end
      end
    end
  end
  if C.fin and C.fin ~= 'done' then
    C.fin = C.fin + dt
    if C.fin > 1 and not E.line and not E.q[1] then
      C.fin = 'done'; E.q = {}
      H.put(p, DOOR - 130, 520, 1); p.hp = max(p.hp, 1); H.put(C.vela, DOOR, 520, -1); C.vela.state = 'slump'
      H.put(C.fraile, DOOR + 120, 520, -1); H.put(C.urraca, DOOR - 270, 520, 1); C.ig = 'end'
      G.fade = 1; G.snapCamera(); E.play('final')
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I)
  local p = G.p
  if p.dead then return false end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.bar or p.barLast or p.tap or p.shim then return require('soltura').bot(G, I) end
  if p.hang then I.mx = p.hang.d; I.jump = true; return true end
  if C.fin or C.ig == 'hold' and not G.flags.c10_torre then I.mx = 0; return true end
  if pcx < 3600 and not G.flags.c10_claustro and not C.nextRope(G) then if H.hunt(G, I, function(e) return (e.zone or ''):match('^p%d') end) then return true end end
  if C.ig == 'wave' then
    if H.hunt(G, I, function(e) return e.axe end) then return true end
    if H.hunt(G, I, function(e) return e.zone == 'ig' end) then return true end
    if H.alive(G, 'ig') == 0 then I.mx = 0; return true end
    return false
  end
  if C.duel and C.lesage then
    if C.lesage.state == 'pistol' then I.mx = 0; p.face = C.lesage.x > p.x and 1 or -1; if C.lesage.t > 0.9 and C.lesage.t < 1 then I.parryP = true end; return true end
    if H.hunt(G, I, function(e) return e == C.lesage end) then return true end
  end
  return H.gates(G, I)
end

---------------------------------------------------------------- dibujo propio
local lg = love.graphics
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end

function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.8) end
  if on(0, 3600) then
    T.backdrop('fondo_claustro', 0, 3600, -100, 660, 0.85, 200)
    P('snowbush', 330, 526, 120)
    P('barricade', 1420, 526, 190); P('barricade', 2560, 526, -180); P('snowbush', 1720, 526, -120); P('snowbush', 3260, 526, 130)
  end
  if on(3680, 5600) then
    T.backdrop('fondo_refectorio', 3680, 5600, -110, 660, 1)
    P('reftable', 4120, 524, 240); P('reftable', 4720, 524, -240); P('reftable', 5230, 524, 240); P('barrels3', 5510, 522, nil, 130); P('sblantern', 3860, 522, nil, 90, 1)
  end
  if on(8240, 10900) and v.y1 > 700 then
    T.backdrop('fondo_cripta', 8240, 10640, 640, 620, 1.35)
    P('tomb', 8560, 1164, 190, nil, 1); P('tomb', 8850, 1164, -180, nil, 1); P('tomb', 9560, 1164, 170, nil, 1); P('tomb', 10340, 1164, -190, nil, 1); P('barrels3', 9960, 1162, nil, 110, 0.9); P('barrels3', 10080, 1162, nil, 100, 0.9)
  end
  if on(5680, 7900) then
    T.backdrop('fondo_biblioteca', 5680, 7900, -560, 660, 0.95); T.backdrop('fondo_biblioteca', 5680, 7900, 100 - 180, 640, 1)
    P('ladderL', 5860, 522, nil, 215); P('bookstand', 6460, 524, nil, 140, 0.95); P('globe', 6680, 522, nil, 120); P('bookstand', 7180, 524, nil, 140, 0.95); P('files', 7550, 522, 110); P('bookstand', 7540, -156, nil, 120, 1.1)
  end
  if on(10640, 13200) and v.y0 < 560 then
    T.backdrop('fondo_iglesia', 10640, 13200, -520, 1060, 0.95)
    P('sbaltar', 10990, 524, nil, 250, 0.95); P('pew', 11330, 526, 150, nil, 0.85); P('pew', 11820, 526, -150, nil, 0.85); P('barricade', 12420, 526, 210, nil, 0.95); P('pew', 12690, 526, 150, nil, 0.85); P('pew', 12930, 526, -150, nil, 0.85)
  end
end

local function rope(x, y0, y1) if not K.ropeLine(x, y0, x, y1, 8, 1) then lg.setColor(0.6, 0.5, 0.3); lg.setLineWidth(4); lg.line(x, y0, x, y1) end end

function C.draw(G, E, t, A, x0, x1)
  local T, p = K.tb, G.p
  local function on(a, b) return x1 > a and x0 < b end
  -- los portillos del claustro: arco abierto con la noche detrás; el rastrillo cae al cortar la soga
  for i, lv in ipairs(G.L.levers) do
    if lv.port and on(lv.port - 300, lv.x + 200) then
      local k = C.port[i] and C.port[i].k or 0
      lg.setColor(0.03, 0.04, 0.08); lg.rectangle('fill', lv.port - 72, 330, 144, 190); lg.ellipse('fill', lv.port, 334, 70, 46)
      if k < 1 then glow(A, lv.port, 440, 130, 0.3 + 0.08*sin(t*8 + i), 1, 0.5, 0.2) end
      local up = (1 - k*k)*190
      -- solo asoma lo que ya ha bajado del rastrillo
      local b, f = K.box.sbgate, min(1, 1 - up/206)
      if b and f > 0.02 then
        C.gq = C.gq or lg.newQuad(0, 0, 1, 1, K.img.sbgate:getDimensions())
        C.gq:setViewport(b[1], b[2] + b[4]*(1 - f), b[3], b[4]*f)
        lg.setColor(0.9, 0.9, 0.9); lg.draw(K.img.sbgate, C.gq, lv.port - 73, 318, 0, 146/b[3], 206/b[4])
      end
      T.spr('sbarch', lv.port, 526, 246, 276, 0.5, 1, 0, 1, 0.95)
      if not G.flags[lv.id] then
        rope(lv.port + 60, 250, 250); rope(lv.x, 244, lv.y + 26); K.ropeLine(lv.port, 244, lv.x, 244, 7, 0.9)
        glow(A, lv.x, lv.y, 44 + 6*sin(t*4), 0.35)
      else K.ropeLine(lv.x, 244, lv.x + 4, 290, 8, 0.8) end
    end
  end
  -- nieve sobre las losas del claustro y la terraza
  for _, s in ipairs{{0, 3600, 520}, {13860, 16300, -260}} do
    if on(s[1], s[2]) then lg.setColor(0.8, 0.86, 0.95); for x = max(s[1], floor(x0/46)*46), min(s[2] - 20, x1), 46 do lg.ellipse('fill', x + 20, s[3] + 1, 30, 4 + 2*sin(x)) end end
  end
  -- la iglesia: el portón con su tranca, el mosquete y quien lo sostiene
  if on(DOOR - 300, DOOR + 300) or on(GUN - 200, GUN + 200) then
    local sh = (C.barHit or 0) > 0 and sin(t*70)*3 or ((C.ig == 'hold' and C.holdT % 2.4 < 0.3) and sin(t*60)*5 or 0)
    T.spr('sbdoor', DOOR + sh, 526, 310, 320, 0.5, 1, 0, 1, 1)
    local k = max(0, C.bar)/100
    if C.ig ~= 'hold' then
      T.spr('sbbar', DOOR + sh, 424, 250, 40 + 6*(1 - k), 0.5, 0.5, 0.03*(1 - k), 1, 0.75 + 0.25*k)
      lg.setColor(0, 0, 0, 0.6); lg.setLineWidth(3)
      for q = 1, floor((1 - k)*6) do local x = DOOR - 100 + q*32; lg.line(x, 412, x + 8, 422, x - 4, 436) end
    else T.spr('sbbar2', DOOR + sh, 424, 250, 50, 0.5, 0.5, 0, 1, 0.9)
    end
    if C.ig == 'wave' then
      lg.setColor(0.05, 0.03, 0.05, 0.8); lg.rectangle('fill', DOOR - 93, 187, 186, 16, 4, 4)
      lg.setColor(0.86, 0.62, 0.25); lg.rectangle('fill', DOOR - 90, 190, 180*k, 10, 3, 3)
      lg.setFont(A.fSmall); lg.setColor(1, 0.92, 0.75); lg.printf('La tranca', DOOR - 100, 156, 200, 'center')
    end
    local gd = (abs(p.x + 14 - GUN) < 70 and p.face or 1)                -- la lámina apunta a la izquierda
    T.spr('sbmusket', GUN + (C.gunT > 4.3 and -gd*10 or 0), 526, -gd*140, 91, 0.5, 1, 0, 1, C.gunT > 0 and 0.65 or 1)
    if C.ig == 'wave' and C.gunT <= 0 then glow(A, GUN, 456, 54 + 6*sin(t*4), 0.3) end
  end
  -- la soga de la campana y la campana en su espadaña
  if on(13900, 14400) then
    local a = C.ringT and sin(C.ringT*4.8)*0.5*max(0, 1 - C.ringT/9) or 0
    T.spr('gablebell', 14130, -250, 330, 400, 0.5, 1, 0, 1, 0.95)
    rope(14130 - a*30, -410, -285); T.spr('sbbell', 14130, -512, 92, nil, 0.5, 0, a)
    if not G.flags.campana then glow(A, 14130, -320, 50 + 6*sin(t*4), 0.35) end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
