-- Capítulo 13: San Blas de la Nieve. Guion, sucesos y dibujo propio sobre monasterio.lua (ver escena.lua).
-- Desde la 2.82 es un nivel por salas (salas.lua): sin flecha; el objetivo se dice con palabras y la cámara enseña lo que se abre.
-- Reglas del capítulo: es Santa Brígida otra vez, pero ahora el socorro llega; Vela paga su traición sosteniendo la puerta y muere;
-- Lesage ofrece la rendición tres veces y cumple su palabra las tres; los recibos no están aquí, sino en Segovia.
-- Mecánica nueva: las puertas. Por un portillo abierto no paran de entrar hasta que cortas la soga de su rastrillo; y en la
-- iglesia hay que proteger la tranca del portón (C.bar) de los que bajan con hachas, con un mosquete fijo de ayuda.
local S = require 'sfx'
local K = require 'kit'
local SA = require 'salas'
local H = require 'capitulo'
local C = {}
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, BE, VE, LE, SE = 'MONTIEL', 'LA URRACA', 'FRAY BERNABÉ', 'VELA', 'LESAGE', 'LA SERRANA'
local say = H.say

C.names = {
  {id='c10_robles', x=1830, y=1350, name='Diego Robles', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c10_mena', x=4425, y=2000, name='Antón de Mena', role='Pífano.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c10_salas', x=9555, y=240, name='Bartolomé Salas', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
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

local DOOR = 8260                                       -- el portón de la iglesia, en la pared del fondo
local GUN = 7720                                        -- el mosquete fijo
local DROPS = {7650, 7960, 8700, 9175}                  -- ventanas por donde se descuelgan (fuera de las tribunas y lejos de la trampilla, donde se vuelve)
local WAVES = {{'axe', 'guard', 'axe'}, {'axe', 'guard', 'axe', 'halberd'}, {'axe', 'axe', 'guard', 'axe', 'guard'}}
-- sitios donde la Urraca te espera (se cuela por donde tú no cabes)
local POSTS = {{4600, 1600}, {1500, 1600}, {1640, 1000}, {1040, 2200}, {3200, 1000}, {5820, 1000}, {6060, 1600}, {2100, 1000}}
-- la marca de cada soga, palanca y reja
local MARK = {p1='I', p2='II', p3='III', c10_osario='C', c10_atajo='A'}

---------------------------------------------------------------- la cámara enseña lo que se abre (G.peek, en game.lua), de uno en uno
local function peek(t) C.pk[#C.pk+1] = t end
local function gates(G, id) local o = {}; for _, s in ipairs(G.L.solids) do if s.kind == 'gate' and s.lever == id then o[#o+1] = s end end return o end
local function peekGate(G, id, i) local gs = gates(G, id); local g = gs[i or 1]; if g then peek{x=g.x + 20, y=g.y + 120, gates=gs, t=0} end end
local function solid(G, name) for _, s in ipairs(G.L.solids) do if s.name == name then return s end end end
function C.closed(G) local n = 0; for _, lv in ipairs(G.L.levers) do if lv.port and G.flags[lv.id] then n = n + 1 end end return n end

-- entra un enemigo; recuerda el suelo donde debe estar (al volver a empezar se le pone ahí). up: baja por una soga desde el techo
local function enter(G, d, up)
  local e = H.enter(G, d, up)
  e.fy = d.y
  if up then e.soga = e.y - 120 end
  return e
end
local function glass(G, x, y)
  S.play('crumble', 0.5, 1.5)
  for i = 1, 14 do G.fx[#G.fx+1] = {kind='tile', x=x + math.random()*60 - 30, y=y + math.random()*40, vx=math.random()*260 - 130, vy=-math.random()*160, life=0.8, max=0.8, grav=1500, size=3 + math.random()*5} end
end

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='salida', x0=4200, x1=5200, y0=1590, y1=1610, fn=function(G, E)
    E.say{{BE, 'Entran por los tres portillos del claustro. Ciérralos.'}, {U, '¿Con qué?'}, {BE, 'Corta la soga y cae el rastrillo.'}}
    E.setGoal('Corta las sogas de los tres portillos: cada una cuelga en un sitio de la casa')
  end},
  {id='refectorio', x0=1400, x1=2940, y0=1590, y1=1610, fn=function(G, E)
    E.say{{U, 'Están rompiendo las ventanas.'}}
    for i, x in ipairs{1640, 2420} do
      enter(G, {x=x, y=1600, kind='guard', zone='re', minX=1400, maxX=2680}, 200 + i*30); glass(G, x, 1330)
    end
  end},
  {id='biblio', x0=1800, x1=2980, y0=990, y1=1010, fn=function(G, E) E.setGoal('Busca los papeles del marqués en lo alto de la biblioteca') end},
  {id='papeles', x0=1870, x1=2000, y0=140, y1=160, fn=function(G, E)
    G.flags.c10_libro = true; S.play('check', 0.6, 0.8)
    E.q = {}; E.say{{M, 'Aquí está la cuenta. Pero faltan los recibos firmados.'}, {M, '«Guardados en el Ingenio de Segovia.»'}}
    C.slabT = 5.2
    E.setGoal('Baja a la cripta: se entra por la sala capitular')
  end},
  {id='cripta', x0=5400, x1=6080, y0=2190, y1=2210, fn=function(G, E)
    E.setGoal('Cruza la cripta: la reja del fondo se abre desde el osario')
  end},
  {id='vela', x0=6560, x1=7000, y0=2190, y1=2210, fn=function(G, E)
    E.q = {}; E.say{{VE, 'Capitán. Soy Vela.'}, {M, 'Me entregaste en Sevilla.'}, {VE, 'Sí. Vengo a pagarlo. Van a tirar la puerta de la iglesia.'}}
    E.setGoal('Sube a la iglesia')
  end},
  {id='iglesia', x0=7190, x1=7620, y0=1590, y1=1610, fn=function(G, E)
    C.ig = 'wave'; C.igN = 0; C.igT = 0.6; C.bar = 100
    solid(G, 'tapa').gone = false
    -- con la trampilla cerrada hay que volver dentro de la iglesia, se haya pisado o no su farol
    for i, c in ipairs(G.L.cps) do if c[1] == 7300 and c[2] == 1600 then C.cp, C.seen[i], C.wpAt = i, true, C.wp; G.L.checkpoints[1].x, G.L.checkpoints[1].y = c[1], c[2] end end
    H.put(C.vela, DOOR + 130, 1600, -1); C.vela.post = DOOR + 130; C.fraile.hidden = false; H.put(C.fraile, DOOR - 170, 1600, 1)
    E.q = {}; E.say{{BE, 'Bajan con hachas a quitar la tranca. ¡Que no lleguen!'}}
    E.setGoal('Protege la tranca del portón', {x=DOOR, y=1500}, 'Portón')
  end},
  {id='torre', x0=9380, x1=9840, y0=1590, y1=1610, fn=function(G, E)
    E.setGoal('Sube a la torre y toca la campana')
  end},
  {id='duelo', x0=7700, x1=8360, y0=390, y1=410, cond=function(G) return G.flags.campana end, fn=function(G, E)
    C.duel = true
    E.q = {}; E.say{{LE, 'Mis hombres se han ido, señor. Yo he cobrado. Hasta el alba, peleo.'}}
    E.setGoal('Vence a Lesage: párale la espada o cógelo recargando')
  end},
}

---------------------------------------------------------------- sucesos
C.on = {
  lever = function(G, E, lv)
    if lv.port then
      S.play('rope', 0.7); G.shake = max(G.shake or 0, 5)
      peek{x=lv.port, y=1600, t=0, port=lv.id}
      local n = C.closed(G)
      if n < 3 then E.note(n == 1 and 'Portillo cerrado. Por ahí ya no entra nadie. Quedan dos.' or 'Portillo cerrado. Queda uno.', 5)
      else
        G.flags.c10_claustro = true; peekGate(G, 'c10_claustro', 1)
        E.note('Los tres portillos están cerrados. Fray Bernabé ha abierto la biblioteca, en la planta alta.', 6)
        E.setGoal('Busca los papeles del marqués en la biblioteca')
      end
    elseif lv.id == 'c10_osario' then
      peekGate(G, 'c10_osario'); E.note('Se abre la reja de la cripta. Trepa entre el machón y el muro.', 5)
    elseif lv.id == 'c10_atajo' then
      peekGate(G, 'c10_atajo'); E.note('El paso al nevero queda abierto.', 4)
    elseif lv.id == 'campana' then
      C.ringT = 0
      E.q = {}; E.say{{M, 'En Santa Brígida no vino nadie.'}, {SE, '¡Arriba, los míos! ¡A por ellos!'}, {M, 'Esta vez sí.'}}
      H.clear(G, 'te')
      E.walk(C.serrana, {{8120, 400}, {8560, 400}}, 330)
      E.setGoal('Sal a la terraza')
    end
  end,
  lesson = function(G, E, e) if E.once('leccion') then E.note('Para su estocada (PARAR) y contesta. Tras el tiro, recarga: entonces también', 5) end end,
  down = function(G, E, e)
    if e ~= C.lesage or C.fin then return end
    C.fin = 0
    E.q = {}; E.setGoal(nil); E.say{{LE, 'Me rindo yo, entonces. Nadie más subirá esta noche.'}}
  end,
  respawn = function(G, E, full)
    G.gunN = 1; C.pk = {}
    if C.wpAt then C.wp = C.wpAt end
    for _, e in ipairs(G.enemies) do
      if e.state ~= 'dead' and e.fy and full then e.y = e.fy - e.h; e.vy = 0; e.ground = true; e.soga = nil; if e.sus then e.sus = 0; e.hunt = nil end end
    end
    if C.ig == 'wave' then H.clear(G, 'ig'); C.igN = max(0, C.igN - 1); C.igT = 1.2; C.bar = 100 end
    if not C.fin then C.duel = false; E.seen.duelo = nil; C.offer = 0; if C.lesage then C.lesage.offT = nil end end
  end,
  door = function() return true end,
}

C.allNames = H.allNames
function C.setup(G, E)
  local L = G.L
  E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', POSTS[1][1], POSTS[1][2], 'idle', -1)
  C.fraile = E.npc('monk', 4880, 1600, 'idle', -1); C.fraile.sc = 1.08; C.fraile.skin = 'bernabe'
  C.vela = E.npc('ibarra', 6860, 2200, 'idle', -1); C.vela.skin = 'vela'
  C.serrana = E.npc('guard', 8120, 400, 'idle', 1); C.serrana.skin = 'serrana'; C.serrana.hidden = true
  C.lesage = nil
  for _, e in ipairs(G.enemies) do e.fy = e.y + e.h; if e.sub == 'lesage' then C.lesage = e end end
  C.port = {{t=4}, {t=6}, {t=5}}
  C.pk, C.slabT, C.amb = {}, nil, 1
  C.cp, C.wp, C.wpAt, C.bt, C.room, C.rid, C.seen = 1, 1, 1, {}, 'El claustro', 'El claustro', {true}
  L.checkpoints[1].x, L.checkpoints[1].y = L.cps[1][1], L.cps[1][2]
  L.camMinX, L.dark, L.indoor = 0, nil, {}
  solid(G, 'tapa').gone = true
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
    if abs(d) > 10 then e.face = d > 0 and 1 or -1; e.vx = e.vx + max(-900*dt, min(900*dt, e.face*min(150, abs(d)*6) - e.vx)); e.hitT = 0.6
    else
      e.vx = 0; e.face = (e.side or 1) > 0 and -1 or 1; e.hitT = (e.hitT or 0.6) - dt
      if e.hitT <= 0 then
        e.hitT = 1.05; e.clashT = 0.28; C.bar = C.bar - 5; C.barHit = 0.3
        S.play('hacha', 0.7); G.shake = max(G.shake or 0, 4)
      end
    end
  elseif e.state ~= 'dead' then e.angry = 2.6 end
end

-- Vela defiende el portón a tu lado: tira un tajo al que se acerca y lo entretiene, pero no mata a nadie (eso es cosa tuya)
local function velaFights(G, n, dt)
  local cx, best = n.x + n.w/2, nil
  for _, e in ipairs(G.enemies) do
    if e.zone == 'ig' and e.state ~= 'dead' and e.ground then local d = e.x + e.w/2 - cx; if abs(d) < 260 and (not best or abs(d) < abs(best.d)) then best = {e=e, d=d} end end
  end
  n.soldier = true; n.aimL = 0
  if n.state == 'windup' then n.vx = 0
    if n.t > 0.42 then n.state = 'strike'; n.t = 0; n.atkN = (n.atkN or 0) + 1; n.hitN = 1; n.hitDone = nil; S.play('swish', 0.3, 1) end
  elseif n.state == 'strike' then
    if best and abs(best.d) < 100 and not n.hitDone then
      n.hitDone = true; S.play('clang', 0.3, 0.9 + math.random()*0.3)
      best.e.clashT = 0.28; best.e.flinchT = 0.3; if best.e.axe then best.e.hitT = max(best.e.hitT or 0, 0.9) end
      for i = 1, 4 do G.fx[#G.fx+1] = {kind='spark', x=cx + n.face*52, y=n.y + 34, vx=n.face*(60 + math.random()*160), vy=-math.random()*260, life=0.25, max=0.25, size=2, grav=900} end
    end
    if n.t > 0.18 then n.state = 'recover'; n.t = 0 end
  elseif n.state == 'recover' then n.vx = 0; if n.t > 1.1 then n.state = 'chase'; n.t = 0 end
  else
    n.state = 'chase'
    local tx = n.post
    if best then n.face = best.d > 0 and 1 or -1; tx = cx + best.d - n.face*72; if abs(best.d) < 92 then n.state = 'windup'; n.t = 0 end end
    tx = max(DOOR - 60, min(DOOR + 250, tx))
    local d = tx - cx
    local want = abs(d) > 8 and (d > 0 and 1 or -1)*min(130, abs(d)*5) or 0
    n.vx = (n.vx or 0) + max(-700*dt, min(700*dt, want - (n.vx or 0)))
    if not best and abs(n.vx) > 30 then n.face = n.vx > 0 and 1 or -1 elseif not best then n.face = -1 end
    n.x = n.x + n.vx*dt; n.runPh = n.runPh + n.vx*n.face*dt/min(27, 8 + abs(n.vx)*0.0442)
  end
end

-- los que bajan por una soga: caen a pulso, sin aspavientos, hasta tocar suelo
local function abseil(e)
  if not e.soga then return end
  if e.ground or e.state == 'dead' or e.state == 'hurt' or e.state == 'stun' then e.sogaT = e.sogaT or 0.5; e.sogaY = e.sogaY or e.y; return end
  e.vx = 0; e.vy = min(e.vy, 360); e.sx = e.x + e.w/2
end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  SA.track(G)
  if C.pk[1] then G.peek = table.remove(C.pk, 1); return end
  -- en qué sala estás: bajo techo no nieva; la cripta y el osario, a oscuras
  local r = SA.room(L, pcx, feet - 40)
  if r then C.room, C.rid = r[1], r[1] end
  local inside = SA.room(L, pcx, feet - 4)
  local out = C.rid == 'El claustro' or C.rid == 'La terraza'
  L.indoor = (out and (inside or C.rid == 'La terraza')) and {} or {{-900, 99999}}
  local deep = feet > 1900 and pcx > 3700
  C.amb = C.amb + ((deep and 0.34 or 1) - C.amb)*min(1, dt*3)
  L.dark = C.amb < 0.985 and {{x0=-9999, x1=99999}} or nil; L.darkAmb = C.amb
  L.camMinX = (C.rid == 'La terraza' or C.rid == 'La torre de la campana' and feet < 420) and 6900 or 0
  for i, e in ipairs(G.enemies) do
    if not e.skin and not e.sub then
      if e.kind == 'guard' then e.skin = i % 4 == 0 and 'gris' or 'valon' elseif e.kind == 'halberd' then e.skin = 'valon2' elseif e.kind == 'archer' then e.skin = 'mosquetero'; e.musket = true end
    end
    -- nadie ve a través de los muros: cada uno solo atiende a lo que pasa en su sala
    e.rid = e.rid or (SA.room(L, e.home, (e.fy or e.y + e.h) - 40) or {})[1]
    if not e.sub then e.seeY = (e.rid and e.rid ~= C.rid) and 0 or nil end
    if e.ghost then e.ghostT = e.ghostT - dt; if e.ghostT <= 0 then e.ghost = nil end end
    if e.sogaT then e.sogaT = e.sogaT - dt; if e.sogaT <= 0 then e.soga, e.sogaT, e.sogaY = nil, nil, nil end end
    abseil(e)
  end
  C.gunT = max(0, C.gunT - dt); C.barHit = max(0, (C.barHit or 0) - dt)

  if C.duel then H.scene('duelo', 'ventisca') elseif deep then H.scene('sigilo', 'palace') elseif C.closed(G) < 3 or C.ig == 'wave' or C.ig == 'hold' then H.scene('asedio', 'ventisca') else H.scene('monasterio', 'ventisca') end
  G.pLit = false
  for _, q in ipairs(L.lights) do if abs(q.x - pcx) < 200 and abs(q.y - feet) < 200 then G.pLit = true end end
  if p.dead then return end

  -- faroles: se vuelve al último que has pisado, en cualquier orden; el primero que enciendes te cura
  for i, c in ipairs(L.cps) do
    if i ~= C.cp and p.ground and abs(pcx - c[1]) < 60 and abs(feet - c[2]) < 6 then
      C.cp = i; C.wpAt = C.wp
      L.checkpoints[1].x, L.checkpoints[1].y = c[1], c[2]
      G.gunN = 1
      if not C.seen[i] then C.seen[i] = true; p.hp = p.maxhp; G.rewN = G.rewMax; G.cpFlash = 1.2; S.play('check', 0.5) end
    end
  end

  -- la Urraca aparece en el sitio de la sala cuando no la ves llegar
  local u = C.urraca
  if not C.ig and not u.path and (abs(u.x - pcx) > 720 or abs(u.y + u.h - feet) > 300) then
    for _, q in ipairs(POSTS) do
      if abs(q[2] - feet) < 250 and abs(q[1] - pcx) < 900 and abs(q[1] - pcx) > 300 then
        u.x = q[1] - u.w/2; u.y = q[2] - u.h; u.face = pcx < q[1] and -1 or 1
        break
      end
    end
  end

  -- los portillos: mientras están abiertos, no paran de entrar (dos a la vez como mucho, y solo si estás abajo en el claustro)
  for i, lv in ipairs(L.levers) do
    local q = C.port[i]
    if lv.port and q then
      if G.flags[lv.id] then q.k = 1
      elseif C.rid == 'El claustro' and feet > 1100 then
        q.t = q.t - dt
        if q.t <= 0 then
          q.t = 7
          if H.alive(G, 'p') < 2 and abs(lv.port - pcx) > 120 then
            q.n = (q.n or 0) + 1
            local e = enter(G, {x=lv.port, y=1600, kind=q.n % 3 == 0 and 'halberd' or 'guard', zone='p', minX=3100, maxX=5630})
            e.ghost, e.ghostT = {0.03, 0.04, 0.08, 1}, 0.45; e.cool = 0.9
            S.play('step', 0.5)
          end
        end
      end
    end
  end
  -- la losa de la cripta se corre cuando Montiel ha leído la cuenta
  if C.slabT then
    C.slabT = C.slabT - dt
    if C.slabT <= 0 then C.slabT = nil; G.flags.losa_ok = true; local s = solid(G, 'losa'); peek{x=5940, y=1600, t=0, gates={s}} end
  end

  -- la iglesia: tres tandas contra la tranca
  if C.ig == 'wave' then
    velaFights(G, C.vela, dt)
    if H.alive(G, 'ig') == 0 then
      C.igT = C.igT - dt
      if C.igT <= 0 then
        if C.igN < #WAVES then
          C.igN = C.igN + 1; C.igT = 1.6
          for i, k in ipairs(WAVES[C.igN]) do
            local x = DROPS[(i + C.igN) % #DROPS + 1] + i*14
            local e = enter(G, {x=x, y=1600, kind=k == 'axe' and 'guard' or k, zone='ig', minX=7180, maxX=9260}, 420 + i*60)
            if k == 'axe' then e.axe = true; e.skin = 'hachero'; e.side = i % 2 == 0 and 1 or -1 end
            glass(G, x, 1000)
          end
          if C.igN > 1 then E.note('Tanda '..C.igN..' de '..#WAVES, 3) end
        else
          C.ig = 'hold'; C.holdT = 0
          S.play('ariete', 0.9); G.shake = 14
          E.q = {}; E.setGoal(nil); E.say{{BE, '¡Traen un ariete! ¡La tranca se parte!'}, {VE, 'Yo la sostengo. Vos, a la campana: que os oiga la sierra.'}, {M, 'Vela...'}, {VE, '¡Arriba, mi capitán!'}}
          local v = C.vela; v.soldier = nil; v.vx = 0
          E.walk(v, {{v.x + v.w/2, 1600}, {DOOR + 20, 1600}}, 200, function(n) n.face = -1 end)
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
      for s = -8, 8, 8 do G.bolts[#G.bolts+1] = {x=GUN + p.face*50, y=1536 + s, vx=p.face*1500, vy=s*3, life=1.2, from='player', gun=true, shot=true} end
      S.play('thunder', 0.9, 1.7); G.flash = max(G.flash or 0, 0.25); G.shake = max(G.shake or 0, 10)
    end
  elseif C.ig == 'hold' then
    C.holdT = C.holdT + dt
    if C.holdT % 2.4 < dt then S.play('ariete', 0.75); G.shake = max(G.shake or 0, feet > 500 and 7 or 2) end
    if not G.flags.c10_torre and not E.line and not E.q[1] then
      G.flags.c10_torre = true; solid(G, 'tapa').gone = true
      peekGate(G, 'c10_torre', 2); E.setGoal('Sube a la torre de la campana')
    end
  end

  -- la campana y el socorro
  if C.ringT then
    local a = C.ringT; C.ringT = a + dt
    if a < 6 and floor(a/1.3) ~= floor((a + dt)/1.3) or a == 0 then S.play('bell', 0.9, 0.8) end
  end

  -- Lesage: a cada tercio de la pelea se para, baja la espada y ofrece la rendición; mientras habla no ataca
  local l = C.lesage
  if l and not C.fin then
    if not C.duel then if l.state == 'chase' or l.state == 'windup' then l.state = 'patrol' end; l.vx = 0; l.x = max(l.minX, min(7400, l.x)); l.face = 1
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
      L.camMinX, L.indoor = 0, {{-900, 99999}}
      H.put(p, DOOR - 130, 1600, 1); p.hp = max(p.hp, 1); C.vela.soldier = nil; H.put(C.vela, DOOR, 1600, -1); C.vela.state = 'slump'
      H.put(C.fraile, DOOR + 120, 1600, -1); H.put(C.urraca, DOOR - 270, 1600, 1); C.ig = 'end'
      G.fade = 1; G.snapCamera(); E.play('final')
    end
  end
end

---------------------------------------------------------------- autómata de pruebas: por puntos de paso (salas.lua). RUTA=oeste|este|vuelta
local J = SA.join
local COC = {{x=4000, y=1600}, {x=2900, y=1600}, {x=1560, y=1600}, {x=1240, y=1600}}
local CELDAS = {{x=1160, y=1600}, {x=1160, y=1460, hop=1160}, {x=1240, y=1330, from=1185}, {x=1160, y=1180, from=1215}, {x=1090, y=1000, up={1160, -1}}, {x=380, y=1000, hit='p1'}, {x=900, y=1600, down=840}}
local BAJA = {{x=700, y=1600}, {x=545, y=1790, down=545}, {x=635, y=1940, down=635}, {x=545, y=2070, down=545}, {x=720, y=2200, down=640}}
local BOD = J(BAJA, {{x=1080, y=2200}, {x=1750, y=2200}, {x=1990, y=2200, hit='p2'}, {x=2240, y=2300}})
local NEV = {{x=2380, y=2230, from=2260}, {x=2560, y=2160, from=2420}, {x=2760, y=2070, from=2615}, {x=2840, y=1940, from=2785}, {x=2760, y=1790, from=2815}, {x=2920, y=1600, up={2760, 1}}}
local GAL = {{x=3195, y=1600}, {x=3195, y=1450, hop=3195}, {x=3405, y=1310, from=3250}, {x=3195, y=1160, from=3350}, {x=3195, y=1000, hop=3195}}
local CRUZA = {{x=3600, y=1000}, {x=4380, y=1000}, {x=5200, y=1000}, {x=5900, y=1000}}
local SOGA3 = {{x=6300, y=1000, hit='p3'}}
local CAPI = {{x=5620, y=1600}, {x=6250, y=1600}, {x=6450, y=1000, chim=1, cx=6605}}
local BAJ3 = {{x=6605, y=1600, down=6605}, {x=6200, y=1600}, {x=5000, y=1600}}
local BIB = {{x=3250, y=1000}, {x=2800, y=1000}, {x=2800, y=860, hop=2800}, {x=2500, y=720, from=2720}, {x=2180, y=640, from=2420}, {x=1900, y=640}, {x=1900, y=490, hop=1900}, {x=2650, y=490},
  {x=2920, y=490}, {x=2920, y=350, from=2920}, {x=2700, y=210, from=2860}, {x=2600, y=210}, {x=2000, y=150}, {x=1960, y=150}, {x=1960, y=150, wait='c10_libro'}}
local ACRIP = {{x=1850, y=490, down=1824}, {x=2050, y=640, down=2030}, {x=2300, y=1000, down=2300}, {x=3250, y=1000}, {x=3900, y=1600, down=3760}, {x=5620, y=1600}, {x=5820, y=1600, wait='losa_ok'},
  {x=5900, y=1810, down=5900}, {x=5780, y=2200, down=5980}}
local OSA = {{x=5200, y=2200}, {x=4700, y=2200}, {x=4250, y=2200}, {x=4120, y=2400, down=4120}, {x=4040, y=2540, down=4040}, {x=4250, y=2680, down=4130}, {x=4900, y=2680}, {x=5500, y=2680}, {x=5900, y=2680, hit='c10_osario'}, {x=6340, y=2200, chim=1, cx=6205}}
local CORTO = {{x=5200, y=2200}, {x=5000, y=2680, down=5000}, {x=5500, y=2680}, {x=5900, y=2680, hit='c10_osario'}, {x=6340, y=2200, chim=1, cx=6205}}
local IGL = {{x=6700, y=2200}, {x=7040, y=2200}, {x=7040, y=2070, from=7040}, {x=7120, y=1965, from=7065}, {x=7040, y=1810, from=7095}, {x=7200, y=1600, up={7040, 1}}, {x=7300, y=1600, wait='c10_torre'}}
local TOR = {{x=9460, y=1600}, {x=9750, y=1600}, {x=9750, y=1460, from=9750}, {x=9460, y=1320, from=9680}, {x=9750, y=1190, from=9520}, {x=9560, y=850, chim=1, cx=9745}, {x=9560, y=850}, {x=9750, y=700, from=9570}, {x=9460, y=560, from=9680},
  {x=9740, y=430, from=9530}, {x=9560, y=290, from=9700}, {x=9200, y=400}, {x=8950, y=400, hit='campana'}, {x=7000, y=400, wait='nunca'}}
C.routes = {
  oeste = J(COC, CELDAS, BOD, NEV, {{x=3300, y=1600}}, GAL, CRUZA, SOGA3, BAJ3, {{x=3600, y=1600}}, GAL, BIB, ACRIP, OSA, IGL, TOR),
  este = J(CAPI, SOGA3, {{x=5750, y=1000}, {x=5000, y=1600, down=5030}}, COC, CELDAS, BOD, NEV, {{x=3300, y=1600}}, GAL, BIB, ACRIP, CORTO, IGL, TOR),
  -- subir y bajar por los huecos con repisas, para que ninguno deje encerrado (acaba quieto al volver a la cocina)
  vuelta = J(COC, {{x=1160, y=1600}, {x=1160, y=1460, hop=1160}, {x=1240, y=1330, from=1185}, {x=1160, y=1180, from=1215}, {x=1400, y=1000, up={1160, 1}},
    {x=1160, y=1180, down=1160}, {x=1240, y=1330, down=1240}, {x=1160, y=1460, down=1160}, {x=1050, y=1600, down=1100}}, BAJA,
    {{x=640, y=2200}, {x=545, y=2200}, {x=545, y=2070, hop=545}, {x=635, y=1940, from=570}, {x=545, y=1790, from=610}, {x=720, y=1600, up={545, 1}}, {x=1560, y=1600}, {x=2660, y=1600},
    {x=2760, y=1790, down=2760}, {x=2840, y=1940, down=2840}, {x=2760, y=2070, down=2760}, {x=2680, y=2300, down=2680}, {x=2560, y=2160, from=2680}, {x=2760, y=2070, from=2615}, {x=2840, y=1940, from=2785}, {x=2760, y=1790, from=2815}, {x=2920, y=1600, up={2760, 1}}, {x=2900, y=1600, wait='nunca'}}),
}
function C.bot(G, I)
  local p = G.p
  if p.dead then return false end
  I.mx = 0; I.jump = true; I.jumpP = nil
  if C.fin or C.ig == 'hold' and not G.flags.c10_torre then return true end
  if C.ig == 'wave' then
    if p.hang then I.mx = p.hang.d; return true end
    if H.hunt(G, I, function(e) return e.axe end) then return true end
    if H.hunt(G, I, function(e) return e.zone == 'ig' end) then return true end
    if H.alive(G, 'ig') == 0 then I.mx = 0; return true end
    return false
  end
  if G.flags.campana and C.lesage then
    if not C.duel then I.mx = p.x > 8300 and -1 or 0; return true end
    if C.lesage.state == 'pistol' then I.mx = 0; p.face = C.lesage.x > p.x and 1 or -1; if C.lesage.t > 0.9 and C.lesage.t < 1 then I.parryP = true end; return true end
    if H.hunt(G, I, function(e) return e == C.lesage end) then return true end
    return false
  end
  return SA.bot(C, G, I, C.routes[os.getenv('RUTA') or 'oeste'])
end

---------------------------------------------------------------- dibujo propio
local lg = love.graphics
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end
local function rope(x, y0, y1) if not K.ropeLine(x, y0, x, y1, 8, 1) then lg.setColor(0.6, 0.5, 0.3); lg.setLineWidth(4); lg.line(x, y0, x, y1) end end

-- fondo de cada sala: lámina, parte de arriba que se recorta, parte de suelo pintado (queda bajo el suelo del juego), centrada (sin
-- repetir), brillo y proporción ancho/alto de la lámina
local FIT = {
  cocina={'fondo_sbcocina', 0, 0.18, false, 1}, refectorio={'fondo_refectorio', 0, 0.19, false, 1}, capitular={'fondo_capitular', 0, 0.18, true, 1, 3},
  iglesia={'fondo_iglesia', 0, 0.13, false, 0.95}, celdas={'fondo_sbceldas', 0, 0.18, false, 1.05}, escritorio={'fondo_escritorio', 0, 0.18, true, 1, 3},
  bodega={'fondo_sbbodega', 0, 0.18, false, 1.05}, nevero={'fondo_nevero', 0, 0.16, true, 1, 2}, cripta={'fondo_cripta', 0, 0.22, false, 1.3}, osario={'fondo_osario', 0, 0.18, false, 1.75},
}
local OUT = {claustro=true, azotea=true}
local DEEP = {bodega=true, nevero=true, cripta=true, osario=true, paso=true}
local order

local function clip(x0, y0, x1, y1, fn)
  local ax, ay = lg.transformPoint(x0, y0); local bx, by = lg.transformPoint(x1, y1)
  local sx, sy, sw, sh = lg.getScissor(); lg.intersectScissor(ax, ay, max(0, bx - ax), max(0, by - ay)); fn(); lg.setScissor(sx, sy, sw, sh)
end
local function dim(x, y, w, h, a) lg.setColor(0.03, 0.03, 0.05, a); lg.rectangle('fill', x, y, w, h) end
local function snow(x0, x1, y, v, h)
  lg.setColor(0.8, 0.86, 0.95)
  for x = max(x0, floor((v.x0 - 60)/46)*46), min(x1 - 20, v.x1), 46 do lg.ellipse('fill', x + 20, y + 1, 30, (h or 4) + 2*sin(x)) end
end

function C.back(G, E, t, A)
  local T, L, v = K.tb, G.L, K.view
  if not order then order = {}; for _, r in ipairs(L.rooms) do order[#order+1] = r end; table.sort(order, function(a, b) return a[5] > b[5] end) end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.85) end
  for _, r in ipairs(order) do
    local x0, y0, x1, y1, k = r[2], r[3], r[4], r[5], r[6]
    if x1 > v.x0 and x0 < v.x1 and y1 > v.y0 - 60 and y0 < v.y1 then
      local q = FIT[k or '']
      if q then
        local h = (y1 - y0)/(1 - q[2] - q[3])
        clip(x0, y0, x1, y1 + 30, function()
          if q[4] then local tw = h*q[6]; if tw < x1 - x0 then h = h*(x1 - x0)/tw; tw = x1 - x0 end
            T.backdrop(q[1], (x0 + x1)/2 - tw/2, (x0 + x1)/2 + tw/2, y1 - h*(1 - q[3]), h, q[5])
          else T.backdrop(q[1], x0, x1, y0 - q[2]*h, h, q[5]) end
        end)
      elseif k == 'claustro' then
        -- la otra banda del claustro, al fondo del patio; encima, el cielo de la noche
        clip(x0, y0, x1, y1, function()
          local h, cx = 1300, (x0 + x1)/2
          clip(x0, y0, x1, 1024, function() T.backdrop('fondo_sbpatio', cx - h*1.5, cx + h*1.5, 1000 - h*0.465, h, 0.72, 90) end)     -- la galería alta, a la altura de la de verdad
          clip(x0, 1100, x1, y1, function() T.backdrop('fondo_sbpatio', cx - h*1.5, cx + h*1.5, 1590 - h*0.85, h, 0.72, 90) end)
          K.wall(x0, 1012, x1 - x0, 112, 'stone', 21); dim(x0, 1012, x1 - x0, 112, 0.5)                                            -- el forjado entre las dos
          lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', x0, 1012, x1 - x0, 14); lg.rectangle('fill', x0, 1118, x1 - x0, 6)
          lg.setColor(0.8, 0.86, 0.95, 0.8); lg.rectangle('fill', x0, 1108, x1 - x0, 5)
          lg.setColor(0.1, 0.12, 0.17); lg.rectangle('fill', x0, 1574, x1 - x0, 40)
        end)
        -- los cuerpos de piedra de los portillos, que sostienen las galerías
        for _, lv in ipairs(L.levers) do if lv.port then
          K.wall(lv.port - 150, 1018, 300, 582, 'stone', lv.port); dim(lv.port - 150, 1018, 300, 582, 0.42)
          lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', lv.port - 150, 1018, 8, 582); lg.rectangle('fill', lv.port + 142, 1018, 8, 582)
        end end
        P('snowbush', 3200, y1 + 6, 130); P('snowbush', 3960, y1 + 6, -120); P('barricade', 4130, y1 + 6, 190); P('snowbush', 4760, y1 + 6, 120); P('barricade', 5480, y1 + 6, -180)
      elseif k == 'biblioteca' then
        -- dos pisos de estanterías con su entrepaño
        clip(x0, y0, x1, y1 + 30, function()
          T.backdrop('fondo_biblioteca', x0 - 420, x1 + 400, y0, 663, 0.9); T.backdrop('fondo_biblioteca', x0 - 60, x1, y0 + 550, 663, 1)
          local c = K.C.panel; lg.setColor(c[1]*0.9, c[2]*0.9, c[3]*0.9); lg.rectangle('fill', x0, y0 + 540, x1 - x0, 22); lg.setColor(0, 0, 0, 0.4); lg.rectangle('fill', x0, y0 + 562, x1 - x0, 10)
        end)
        P('ladderL', 1850, y1 + 2, nil, 215); P('bookstand', 2320, y1 + 2, nil, 130, 0.95); P('globe', 2640, y1 + 2, nil, 110)
      elseif k == 'torre' then clip(x0, y0, x1, y1 + 30, function() T.tall('fondo_torresb', x0 - 30, x1 + 30, y0, y1 - y0 + 30, 0.9) end)
      elseif k == 'azotea' then
        -- pretil almenado de la azotea, con nieve encima
        for x = floor(max(x0, v.x0)/120)*120, min(x1, v.x1), 120 do if x >= x0 and x + 74 <= x1 then
          K.wall(x, y1 - 74, 74, 74, 'stone', x); dim(x, y1 - 74, 74, 74, 0.12); lg.setColor(0.62, 0.7, 0.84); lg.rectangle('fill', x - 3, y1 - 80, 80, 11, 5, 5); lg.setColor(0.84, 0.89, 0.97); lg.rectangle('fill', x - 1, y1 - 82, 76, 8, 4, 4)
        end end
        K.wall(x0, y1 - 34, x1 - x0, 34, 'stone', 5); dim(x0, y1 - 34, x1 - x0, 34, 0.3)
      else
        -- pasos y huecos: piedra clara y templada, para que se lean abiertos entre los macizos oscuros
        local w, h, deep = x1 - x0, y1 - y0, y0 > 1700
        K.wall(x0, y0, w, h, 'stone', 3); lg.setColor(0.12, 0.07, 0.03, deep and 0.42 or 0.22); lg.rectangle('fill', x0, y0, w, h)
        for i = 0, 3 do lg.setColor(0, 0, 0, 0.13); if h > w then lg.rectangle('fill', x0, y0, 6 + i*7, h); lg.rectangle('fill', x1 - 6 - i*7, y0, 6 + i*7, h) end end
        if h <= w*1.6 and h == 120 then                                          -- puerta: jambas y dintel de sillares
          for _, x in ipairs{x0, x1 - 13} do lg.setColor(0.46, 0.44, 0.44); lg.rectangle('fill', x, y0, 13, h); lg.setColor(0, 0, 0, 0.35); for y = y0 + 30, y1 - 10, 30 do lg.rectangle('fill', x, y, 13, 2) end; lg.rectangle('fill', x == x0 and x + 11 or x, y0, 2, h) end
          lg.setColor(0.52, 0.5, 0.5); lg.rectangle('fill', x0, y0, w, 12); lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', x0, y0 + 12, w, 5)
        end
      end
      if k == 'refectorio' then P('reftable', 1720, y1 + 4, 230); P('reftable', 2380, y1 + 4, -230); P('barrels3', 2960, y1 + 2, nil, 110)
      elseif k == 'cocina' then P('ktable', 860, y1 + 2, 220); P('sacks', 1060, y1 + 2, 110)
      elseif k == 'bodega' then P('barrels3', 800, y1 + 2, nil, 130); P('barrels3', 1760, y1 + 2, nil, 120)
      elseif k == 'escritorio' then P('bookstand', 5900, y1 + 2, nil, 120, 1)
      elseif k == 'cripta' then P('tomb', 4680, y1 + 4, 180, nil, 1); P('tomb', 5400, y1 + 4, -180, nil, 1); P('tomb', 6540, y1 + 4, 170, nil, 1); P('tomb', 6840, y1 + 4, -180, nil, 1)
      elseif k == 'iglesia' then P('sbaltar', 9180, y1 + 4, nil, 230, 0.95); P('pew', 7460, y1 + 6, 150, nil, 0.85); P('pew', 8000, y1 + 6, -150, nil, 0.85); P('barricade', 8560, y1 + 6, 200, nil, 0.95); P('pew', 8800, y1 + 6, 150, nil, 0.85)
      end
    end
  end
  -- los macizos: la piedra del monasterio
  for _, s in ipairs(L.solids) do
    if s.mass then
      local a, b, c, d = max(s.x, v.x0 - 64), max(s.y, v.y0 - 64), min(s.x + s.w, v.x1 + 64), min(s.y + s.h, v.y1 + 64)
      if c > a and d > b then
        clip(s.x, s.y, s.x + s.w, s.y + s.h, function() local x, y = floor(a/256)*256, floor(b/256)*256; K.wall(x, y, c - x, d - y, 'stone', 7); dim(a, b, c - a, d - b, 0.58) end)
      end
    end
  end
  for _, e in ipairs(L.roofs) do
    if e[2] > v.x0 and e[1] < v.x1 and e[3] > v.y0 - 30 and e[3] < v.y1 + 30 then
      local r = SA.room(L, (e[1] + e[2])/2, e[3] + 10); local k = r and r[6]
      if not OUT[k or ''] then
        if k and not DEEP[k] and k ~= 'torre' then                       -- viguería
          local p = K.C.panel
          lg.setColor(p[1]*0.6, p[2]*0.6, p[3]*0.6); lg.rectangle('fill', e[1], e[3] - 6, e[2] - e[1], 20)
          for bx = floor(max(e[1], v.x0)/110)*110, min(e[2], v.x1), 110 do if bx >= e[1] and bx + 18 <= e[2] then lg.setColor(p[1]*0.95, p[2]*0.95, p[3]*0.95); lg.rectangle('fill', bx, e[3], 18, 22) end end
        end
        for i = 0, 3 do lg.setColor(0, 0, 0, 0.16); lg.rectangle('fill', e[1], e[3], e[2] - e[1], 8 + i*9) end   -- sombra bajo el techo
      end
    end
  end
  for _, e in ipairs(L.lips) do
    if e[2] > v.x0 and e[1] < v.x1 and e[3] > v.y0 - 30 and e[3] < v.y1 + 30 then
      local a, b = max(e[1], v.x0), min(e[2], v.x1)
      local deep = e[3] > 1700
      lg.setColor(deep and 0.27 or 0.38, deep and 0.25 or 0.36, deep and 0.25 or 0.37); lg.rectangle('fill', a, e[3], b - a, 15)
      lg.setColor(0.12, 0.11, 0.13); for x = floor(a/72)*72, b, 72 do if x > e[1] and x < e[2] then lg.rectangle('fill', x, e[3] + 2, 2, 13) end end
      lg.rectangle('fill', a, e[3] + 15, b - a, 4)
      lg.setColor(1, 1, 1, 0.16); lg.rectangle('fill', a, e[3], b - a, 2.5)
      if e[3] == 1600 and e[1] >= 3080 and e[2] <= 5680 or e[3] == 400 then snow(e[1], e[2], e[3], v) end
    end
  end
  -- repisas, machones, hielo, la losa de la cripta y la trampilla de la iglesia
  for _, s in ipairs(L.solids) do
    if s.x + s.w > v.x0 and s.x < v.x1 and s.y + s.h > v.y0 - 40 and s.y < v.y1 + 40 then
      if s.rep then
        local wood = s.y < 1000 and s.x < 3080                                   -- en la biblioteca, madera; en los huecos, piedra
        local c = wood and {0.34, 0.2, 0.11} or {0.42, 0.41, 0.43}
        for _, bx in ipairs{s.x + 10, s.x + s.w - 28} do lg.setColor(c[1]*0.5, c[2]*0.5, c[3]*0.5); lg.polygon('fill', bx, s.y + 14, bx + 18, s.y + 14, bx + 13, s.y + 34, bx + 5, s.y + 34) end
        lg.setColor(c[1], c[2], c[3]); lg.rectangle('fill', s.x - 3, s.y, s.w + 6, 16); lg.setColor(c[1]*0.55, c[2]*0.55, c[3]*0.55); lg.rectangle('fill', s.x - 3, s.y + 12, s.w + 6, 4)
        lg.setColor(1, 0.95, 0.85, 0.22); lg.rectangle('fill', s.x - 3, s.y, s.w + 6, 2.5)
      elseif s.machon then
        clip(s.x, s.y, s.x + s.w, s.y + s.h, function() K.wall(s.x - 20, s.y, s.w + 40, s.h, 'stone', 11); dim(s.x, s.y, s.w, s.h, 0.3) end)
        lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', s.x + s.w - 9, s.y, 9, s.h); lg.setColor(1, 1, 1, 0.1); lg.rectangle('fill', s.x, s.y, 3, s.h)
        lg.setColor(0.45, 0.44, 0.47); lg.rectangle('fill', s.x - 5, s.y + s.h - 14, s.w + 10, 14); lg.setColor(0, 0, 0, 0.4); lg.rectangle('fill', s.x - 5, s.y + s.h - 4, s.w + 10, 4)
      elseif s.hielo then
        lg.setColor(0.2, 0.42, 0.6); lg.rectangle('fill', s.x + 3, s.y + 8, s.w - 6, s.h - 8)
        for y = s.y, s.y + s.h - 40, 62 do T.spr('ice', s.x + s.w/2, y - 4, s.w + 10, 82, 0.5, 0, 0, 1, 0.9) end
      elseif (s.name == 'losa' or s.name == 'tapa') and (not s.gone or (s.openT or 1) < 1) then
        local o = s.openT and s.openT*s.w or 0                                     -- se corre hacia un lado
        clip(s.x, s.y - 4, s.x + s.w, s.y + s.h + 4, function()
          if s.name == 'losa' then
            lg.setColor(0.5, 0.48, 0.47); lg.rectangle('fill', s.x + 3 + o, s.y, s.w - 6, s.h); lg.setColor(0.22, 0.2, 0.2); lg.setLineWidth(2); lg.rectangle('line', s.x + 10 + o, s.y + 7, s.w - 20, s.h - 14)
            lg.rectangle('fill', s.x + s.w/2 - 3 + o, s.y + 10, 6, 17); lg.rectangle('fill', s.x + s.w/2 - 9 + o, s.y + 14, 18, 5)
          else
            lg.setColor(0.32, 0.2, 0.12); lg.rectangle('fill', s.x, s.y, s.w, 20); lg.setColor(0.14, 0.09, 0.06); for x = s.x + 26, s.x + s.w - 10, 27 do lg.rectangle('fill', x, s.y, 2, 20) end
            lg.setColor(0.2, 0.2, 0.22); lg.rectangle('fill', s.x + 14, s.y + 6, s.w - 28, 5)
          end
        end)
      end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

local TIPS = {
  {x=3195, y=1600, txt='Por las repisas se sube a la galería del claustro'},
  {x=3640, y=1000, txt='Del palo al tejadillo y del tejadillo al otro palo: salta y suéltate con SALTO'},
  {x=5700, y=1600, flag='p3', txt='La soga del tercer portillo sube al escritorio'},
  {x=1160, y=1600, txt='Por el hueco se sube a las celdas de los monjes'},
  {x=640, y=1600, txt='Por aquí se baja a la bodega'},
  {x=720, y=1000, txt='La madera está podrida: no aguanta quieto'},
  {x=1120, y=2200, txt='Por la cornisa se cruza colgado sobre los hierros'},
  {x=6380, y=1600, txt='Entre el machón y el muro se trepa saltando de uno a otro'},
  {x=3250, y=1000, flag='c10_claustro', txt='Fray Bernabé no abrirá la biblioteca mientras quede un portillo abierto'},
  {x=2860, y=1000, txt='De estante en estante, hasta la mesa de arriba'},
  {x=6340, y=2200, flag='c10_osario', txt='La reja tiene la palanca al otro lado, en el osario de abajo. Las fosas de la cripta llevan allí'},
  {x=5180, y=2200, txt='Fosa abierta: salta, o déjate caer al osario'},
  {x=3880, y=2200, flag='c10_atajo', txt='Esta reja solo se abre desde aquí: es un atajo al nevero'},
  {x=7720, y=1600, txt='El mosquete de la horquilla se dispara con ESPADA. Tarda en cargarse'},
  {x=9700, y=1190, txt='Trepa entre el machón y el muro'},
}

function C.draw(G, E, t, A, x0, x1)
  local T, L, p = K.tb, G.L, G.p
  local function on(a, b) return x1 > a and x0 < b end
  local y0, y1 = G.cam.y - 300, G.cam.y + 1020
  lg.setFont(A.fSmall)
  local function mark(m, x, y)
    if not m or x < x0 or x > x1 or y < y0 or y > y1 then return end
    lg.setColor(0.08, 0.06, 0.05, 0.85); lg.circle('fill', x, y, 17)
    lg.setColor(0.95, 0.82, 0.45); lg.circle('line', x, y, 17); lg.printf(m, x - 30, y - 11, 60, 'center')
  end
  -- faroles de cada sala: encendidos los que ya has pisado
  for i, c in ipairs(L.cps) do
    if i > 1 and c[1] > x0 and c[1] < x1 and c[2] > y0 and c[2] < y1 + 200 then
      T.spr('sblantern', c[1], c[2] - 62, nil, 84, 0.5, 1, 0, 1, C.seen[i] and 1.1 or 0.4)
      if C.seen[i] then glow(A, c[1] - 6, c[2] - 92, 74 + 4*sin(t*7 + i), i == C.cp and 0.42 or 0.24) end
    end
  end
  for i, lv in ipairs(L.levers) do
    if lv.port then
      -- el portillo: arco abierto con la noche detrás; el rastrillo cae al cortar la soga, esté donde esté
      local X, Y = lv.port, 1600
      if on(X - 200, X + 200) and Y > y0 and Y < y1 + 300 then
        local q = C.port[i] or {}
        local k = q.k or 0
        if G.peek and G.peek.port == lv.id then k = min(1, max(0, ((G.peek.t or 0) - 0.7)*3)) elseif G.flags[lv.id] and C.pk[1] and not q.k then k = 0 end
        lg.setColor(0.03, 0.04, 0.08); lg.rectangle('fill', X - 72, Y - 190, 144, 190); lg.ellipse('fill', X, Y - 186, 70, 46)
        if k < 1 then glow(A, X, Y - 80, 130, 0.3 + 0.08*sin(t*8 + i), 1, 0.5, 0.2) end
        local up = (1 - k*k)*190
        local b, f = K.box.sbgate, min(1, 1 - up/206)                         -- solo asoma lo que ya ha bajado del rastrillo
        if b and f > 0.02 then
          C.gq = C.gq or lg.newQuad(0, 0, 1, 1, K.img.sbgate:getDimensions())
          C.gq:setViewport(b[1], b[2] + b[4]*(1 - f), b[3], b[4]*f)
          lg.setColor(0.9, 0.9, 0.9); lg.draw(K.img.sbgate, C.gq, X - 73, Y - 202, 0, 146/b[3], 206/b[4])
        end
        T.spr('sbarch', X, Y + 6, 246, 276, 0.5, 1, 0, 1, 0.95)
        if k < 1 then rope(X, Y - 560, Y - 262) end
        mark(MARK[lv.id], X, Y - 300)
      end
      -- la soga que lo sostiene, en su sala
      if lv.x > x0 - 60 and lv.x < x1 + 60 and lv.y > y0 and lv.y < y1 + 200 then
        local top = (SA.room(L, lv.x, lv.y) or {0, 0, lv.y - 200})[3]
        if not G.flags[lv.id] then rope(lv.x, top, lv.y + 30); glow(A, lv.x, lv.y, 44 + 6*sin(t*4), 0.35)
        else rope(lv.x, top, top + 46) end
        mark(MARK[lv.id], lv.x, lv.y - 78)
      end
    elseif not lv.candle then mark(MARK[lv.id], lv.x, lv.y - 78) end
  end
  for _, s in ipairs(L.solids) do if s.kind == 'gate' and s.lever then mark(MARK[s.lever], s.x + 20, (s.by or s.y) - 26) end end
  -- sogas por las que se descuelgan
  for _, e in ipairs(G.enemies) do
    if e.soga then
      local x = e.sx or e.x + e.w/2
      local r = SA.room(L, x, (e.fy or 0) - 40); if r then rope(x, r[3], min(e.y + 26, (e.fy or 0) - 60)) end
    end
  end
  -- la cuenta, sobre la mesa de la biblioteca hasta que te la llevas
  if not G.flags.c10_libro and on(1800, 2200) then glow(A, 1980, 110, 80, 0.3 + 0.12*sin(t*4)); end
  if on(1800, 2200) and G.cam.y < 500 then T.spr('bookstand', 1975, 152, nil, 104, 0.5, 1, 0, 1, 1) end
  -- la iglesia: el portón con su tranca, el mosquete y quien lo sostiene
  if (on(DOOR - 300, DOOR + 300) or on(GUN - 200, GUN + 200)) and G.cam.y > 500 then
    local Y = 1600
    local sh = (C.barHit or 0) > 0 and sin(t*70)*3 or ((C.ig == 'hold' and C.holdT % 2.4 < 0.3) and sin(t*60)*5 or 0)
    T.spr('sbdoor', DOOR + sh, Y + 6, 310, 320, 0.5, 1, 0, 1, 1)
    local k = max(0, C.bar)/100
    if C.ig ~= 'hold' and C.ig ~= 'end' then
      T.spr('sbbar', DOOR + sh, Y - 96, 250, 40 + 6*(1 - k), 0.5, 0.5, 0.03*(1 - k), 1, 0.75 + 0.25*k)
      lg.setColor(0, 0, 0, 0.6); lg.setLineWidth(3)
      for q = 1, floor((1 - k)*6) do local x = DOOR - 100 + q*32; lg.line(x, Y - 108, x + 8, Y - 98, x - 4, Y - 84) end
    else T.spr('sbbar2', DOOR + sh, Y - 96, 250, 50, 0.5, 0.5, 0, 1, 0.9)
    end
    if C.ig == 'wave' then
      lg.setColor(0.05, 0.03, 0.05, 0.8); lg.rectangle('fill', DOOR - 93, Y - 333, 186, 16, 4, 4)
      lg.setColor(0.86, 0.62, 0.25); lg.rectangle('fill', DOOR - 90, Y - 330, 180*k, 10, 3, 3)
      lg.setFont(A.fSmall); lg.setColor(1, 0.92, 0.75); lg.printf('La tranca', DOOR - 100, Y - 364, 200, 'center')
    end
    local gd = (abs(p.x + 14 - GUN) < 70 and p.face or 1)                -- la lámina apunta a la izquierda
    T.spr('sbmusket', GUN + (C.gunT > 4.3 and -gd*10 or 0), Y + 6, -gd*140, 91, 0.5, 1, 0, 1, C.gunT > 0 and 0.65 or 1)
    if C.ig == 'wave' and C.gunT <= 0 then glow(A, GUN, Y - 64, 54 + 6*sin(t*4), 0.3) end
  end
  -- la campana en su espadaña, en la azotea
  if on(8600, 9200) and G.cam.y < 500 then
    local X, Y = 8900, 400
    local a = C.ringT and sin(C.ringT*4.8)*0.5*max(0, 1 - C.ringT/9) or 0
    T.spr('gablebell', X, Y + 10, 330, 400, 0.5, 1, 0, 1, 0.95)
    rope(X - a*30, Y - 150, Y - 25); T.spr('sbbell', X, Y - 252, 92, nil, 0.5, 0, a)
    if not G.flags.campana then glow(A, X, Y - 60, 50 + 6*sin(t*4), 0.35) end
  end
  if G.st == 'play' then
    local pcx, feet = p.x + p.w/2, p.y + p.h
    for _, h in ipairs(TIPS) do
      local d = abs(h.x - pcx)
      if d < 170 and abs(feet - h.y) < 6 and not (h.flag and G.flags[h.flag]) and not (h.x == GUN and C.ig ~= 'wave') then E.tip(h.txt, min(1, (170 - d)/80)) end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

-- arriba, en pequeño: la sala y los portillos que quedan
function C.overlay(G, E, t, A)
  if G.st ~= 'play' or C.duel then return end
  local n = C.closed(G)
  local txt = (C.room or '')..(n < 3 and '  ·  portillos cerrados '..n..'/3' or '')
  lg.setFont(A.fSmall); lg.setColor(0.04, 0.03, 0.03, 0.7); lg.printf(txt, 1, 51, G.W, 'center')
  lg.setColor(0.95, 0.9, 0.8, 0.9); lg.printf(txt, 0, 50, G.W, 'center')
  lg.setColor(1, 1, 1)
end

-- luces para la cripta y el osario (art.lua): los faroles encendidos
function C.lights(G, E, add)
  for i, c in ipairs(G.L.cps) do if C.seen[i] then add(c[1], c[2] - 90, 210) end end
  add(G.p.x + 14, G.p.y + 40, 120, 0.4)
end
return C
