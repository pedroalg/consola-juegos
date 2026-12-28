-- Capítulo 8: Tres meses tarde. Guion, disparadores y sucesos sobre galeon.lua (ver escena.lua).
-- Reglas del capítulo: Nuño nunca hiere a Montiel por la espalda (el disparo final no es suyo) y aún no cuenta toda la verdad
-- (eso es el capítulo 11); la flota de Nueva España caerá en Matanzas en septiembre, ya no hay aviso posible; a Montiel lo
-- recoge Esperanza. Sin magia ni anacronismos.
-- Mecánicas nuevas: los cañones sueltos que ruedan con el balanceo (CANNONS), la bodega que se inunda (C.flood), la cubierta
-- que arde (C.front) y un duelo que no se gana: con Nuño casi vencido suena un tiro y Montiel cae al mar.
local S = require 'sfx'
local K = require 'kit'
local C = {}
local abs, min, max, floor, sin, cos, pi = math.abs, math.min, math.max, math.floor, math.sin, math.cos, math.pi

local M, U, NU, ES, MA, CO = 'MONTIEL', 'LA URRACA', 'NUÑO', 'ESPERANZA', 'MARINERO', 'CONTRAMAESTRE'
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c8_garces', x=1140, y=300, name='Lope Garcés', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c8_ochoa', x=5700, y=250, name='Martín Ochoa', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c8_beltran', x=10775, y=-160, name='Tomás Beltrán', role='Tambor.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c8_ruiz', x=14565, y=-370, name='Hernando Ruiz', role='Sargento.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO OCTAVO', title='Tres meses tarde', goal='sube al galeón «Buen Aire» y busca sus papeles',
      text='Bahía de Cádiz, finales de agosto, de noche y con levante. El «Buen Aire» zarpa al alba con la plata de la Nómina. La Urraca te lleva en una barca hasta su costado. En la cámara de popa, el sobrecargo guarda los papeles del viaje.'}},
  },
  final = {
    say(ES, 'Respira. Te tengo.'),
    say(U, '¿Y el papel?'),
    say(M, 'Seco no. Pero se lee.'),
    {snd={'bell', 0.8}, title='Capítulo 9', sub='La sierra'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == ES then return C.esp end
  if who == NU then return (C.duel or C.fin) and C.nuno or C.nunoN end
  if who == MA then return C.mar end
  if who == CO then return C.contra end
end

-- cañones sueltos de la batería: todos ruedan a la vez, con el balanceo del barco
local ROLL = 4.6
local CANNONS = {{1950, 220}, {2500, 200}, {3300, 240}, {3850, 250}, {4750, 250}}
local function cannonX(c, t) return c[1] + c[2]*sin(2*pi*t/ROLL) end
local FLOOD0, FLOOD1, FLOODV = 640, 336, 13      -- el agua de la bodega: de dónde parte, hasta dónde sube y a qué paso
local FIRE0, FIRE1, FIREV = 8700, 11150, 58      -- el fuego de la cubierta

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='barca', x0=60, x1=260, y0=540, y1=590, fn=function(G, E)
    E.say{{U, 'Yo espero aquí. Si arde, salta.'}}
    E.setGoal('Sube por el costado del galeón', {x=1480, y=250}, 'Porta')
  end},
  {id='bateria', x0=1560, x1=1800, y0=290, y1=310, fn=function(G, E)
    E.note('El barco se mece y los cañones sueltos ruedan de banda a banda: sáltalos', 7)
    E.setGoal('Cruza la batería', {x=5300, y=260}, 'Escotilla')
  end},
  {id='escotilla', x0=4900, x1=5180, y0=290, y1=310, fn=function(G, E)
    E.setGoal('Baja a la bodega por la escotilla', {x=5320, y=540}, 'Bodega')
  end},
  {id='cajones', x0=5560, x1=5800, y0=570, y1=590, fn=function(G, E)
    E.say{{M, 'Aquí está la plata de Toledo.'}}
    E.setGoal('Registra la bodega', {x=6700, y=540}, 'Bodega')
  end},
  {id='alarma', x0=6300, x1=6560, y0=570, y1=590, fn=function(G, E)
    C.mar.hidden = false
    E.say{{MA, '¡Hombre a bordo! ¡Tocad a rebato!'}}
    S.play('bell', 0.7, 1.3)
    C.boomT = 1.6
  end},
  {id='cubierta', x0=8720, x1=8960, y0=10, y1=30, fn=function(G, E)
    E.say{{CO, '¡A las bombas! ¡Y a ese, matadlo!'}}
    E.walk(C.contra, {{x=9940, y=20}}, 260, function() C.contra.hidden = true end)
    E.note('Mosqueteros en las cofas: apuntan despacio y pegan fuerte. Párales el tiro o no te quedes quieto', 6)
    E.setGoal('Llega a la cámara de popa', {x=12200, y=-40}, 'Cámara')
  end},
  {id='farol', x0=10100, x1=10400, y0=10, y1=30, fn=function(G, E)
    C.front = FIRE0
    S.play('crumble', 0.6, 0.8); G.shake = max(G.shake or 0, 5)
    E.note('Un farol ha caído y prende la lona: el fuego viene por detrás', 5)
  end},
  {id='recibo', x0=12900, x1=13150, y0=10, y1=30, fn=function(G, E)
    C.nunoN.hidden = false
    E.say{{M, 'Derrota de la flota de Nueva España. Pagado en mayo.'}, {M, 'No era la plata. Vendieron la flota.'},
          {NU, 'Deja ese papel, capitán.'}, {M, 'Sale de Veracruz y nadie la puede avisar ya.'}, {NU, 'Por eso se vendió en mayo.'}}
    C.cam = 'talk'
    E.setGoal(nil)
  end},
  {id='popa', x0=13700, x1=13900, y0=10, y1=30, fn=function(G, E)
    C.nunoN.hidden = true
    C.front2 = true
    E.note('La cubierta arde: arriba, por los obenques', 5)
  end},
  {id='duelo', x0=14800, x1=15200, y0=-430, y1=-410, fn=function(G, E)
    E.q = {}; E.say{{NU, 'Me enseñaste tú. No me pidas que pierda.'}, {M, 'Cuarenta y tres, Nuño. Te conté entre ellos.'}}
    E.setGoal('Bátete con Nuño: solo se le hiere tras pararle la espada')
    C.duel = true
  end},
}

---------------------------------------------------------------- sucesos
local function ending(G, E)
  if C.fin then return end
  local n = C.nuno
  C.fin = 'talk'
  n.state = 'talk'; n.t = 0; n.vx = 0; n.hp = max(n.hp, 1); n.shout = nil
  E.q = {}; E.setGoal(nil)
  E.say{{NU, 'Yo fui a por el socorro. Lo había vendido el mismo hombre.'}}
end
C.on = {
  lesson = function(G, E, e)
    if (C.lesT or 0) <= 0 then C.lesT = 5; E.note('Lo para todo: para tú su estocada (PARAR) y contesta', 4) end
  end,
  down = function(G, E, e) if e == C.nuno then ending(G, E) end end,
  respawn = function(G, E, full)
    G.hasGun = true; G.gunN = 1
    if C.flood then C.flood = FLOOD0 end
    if C.front then C.front = min(C.front, G.p.x - 900) end
    if not C.fin then C.duel = false; E.seen.duelo = nil end
    if C.cam and not G.flags.c8_recibo then
      C.cam = nil; E.seen.recibo = nil; C.nunoN.hidden = true
      for _, e in ipairs(G.enemies) do if e.zone == 'ca' and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
    end
  end,
  door = function(G, E) return true end,
}

---------------------------------------------------------------- vida del capítulo
function C.allNames(G, E, now)
  local p = G.p
  if p.maxhp < 6 then p.maxhp = 6; p.hp = 6 end
  if now then S.play('fanfare', 0.4, 1.2); E.note('Los cuatro nombres. Ganas una cruz más.', 5) end
end

function C.setup(G, E)
  G.night = false; G.dusk = 1; E.goal = nil                 -- la luna ya está en la lámina: solo el tinte de la noche
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', 100, 566, 'idle', 1)
  C.esp = E.npc('monk', 16700, 560, 'idle', -1); C.esp.skin = 'esperanza'; C.esp.hidden = true
  C.mar = E.npc('sailor', 7030, 490, 'idle', -1); C.mar.hidden = true
  C.contra = E.npc('halberd', 9470, 20, 'idle', -1); C.contra.skin = 'contra'; C.contra.sc = 1.1
  for _, e in ipairs(G.enemies) do
    if e.kind == 'archer' then e.skin = 'mosquetero'; e.musket = true; e.tag = nil end
    if e.tag == 'contramaestre' then e.skin = 'contra'; e.sc = 1.1; e.hp = 6; e.tag = nil end
    if e.sub == 'nuno' then e.tag = nil end
  end
  C.scene = nil
  C.nunoN = E.npc('guard', 12330, 20, 'idle', 1); C.nunoN.skin = 'nuno'; C.nunoN.hidden = true
  C.nuno, C.verga = nil, nil
  for _, e in ipairs(G.enemies) do if e.sub == 'nuno' then C.nuno = e end end
  for _, s in ipairs(G.L.solids) do if s.name == 'verga' then C.verga = s; s.gone = false end end
  C.cam, C.flood, C.front, C.front2, C.boomT, C.duel, C.fin, C.finT, C.lesT, C.wetT, C.burnT, C.hitT = nil, nil, nil, nil, nil, false, nil, 0, 0, 0, 0, 0
  G.hasGun = true; G.gunN = 1
  E.setGoal('Habla con la Urraca')
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  C.lesT = max(0, (C.lesT or 0) - dt); C.wetT = max(0, C.wetT - dt); C.burnT = max(0, C.burnT - dt); C.hitT = max(0, C.hitT - dt)

  -- música y ambiente: el abordaje; con fuego, el incendio; y el duelo
  local sc = (C.duel and 'duelo' or 'abordaje')..'/'..((C.front or C.front2) and 'incendio' or 'barco')
  if S.scene ~= sc then S.setScene(sc:match('^(%a+)'), sc:match('/(%a+)$')) end

  -- los cañones sueltos: atropellan a quien pillan en el suelo de la batería
  if feet > 240 and feet <= 302 and pcx > 1560 and pcx < 5200 and not p.dead and C.hitT <= 0 and p.inv <= 0 then
    for _, c in ipairs(CANNONS) do
      local x = cannonX(c, G.t)
      if abs(x - pcx) < 46 and feet > 274 then
        C.hitT = 0.8; G.hurt(pcx < x and -1 or 1); S.play('thud', 0.6, 0.8)
        if E.once('canon') then E.note('Sáltalo, o espera a que ruede hacia el otro lado', 4) end
        break
      end
    end
  end

  -- la bodega: el cañonazo, y el mar que sube
  if C.boomT then
    C.boomT = C.boomT - dt
    if C.boomT <= 0 then
      C.boomT = nil; C.flood = FLOOD0; C.mar.hidden = true
      S.play('thunder', 0.8, 1.2); S.play('crumble', 0.7, 0.7); G.shake = max(G.shake or 0, 14); G.flash = max(G.flash or 0, 0.35)
      E.say{{M, '¡Entra el mar!'}}
      E.setGoal('Sube por la estiba antes de que el agua te cubra', {x=7800, y=250}, 'Arriba')
      for _, e in ipairs(G.enemies) do if e.y > 400 and e.x > 4900 and e.x < 8000 and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
    end
  end
  if C.flood then
    C.flood = max(FLOOD1, C.flood - FLOODV*dt)
    if pcx > 4900 and pcx < 8000 and feet > C.flood + 56 and not p.dead and C.wetT <= 0 then
      C.wetT = 1.0
      if p.inv <= 0 then G.hurt(0) end
      if E.once('agua') then E.note('El agua te cubre: sube', 3) end
    end
  end

  -- la cubierta: el fuego avanza desde proa; y al final arde también la toldilla, bajo la verga
  if C.front then C.front = min(FIRE1, C.front + FIREV*dt) end
  if not p.dead and p.ground and abs(feet - 20) < 6 and C.burnT <= 0 then
    if (C.front and pcx > FIRE0 and pcx < C.front) or (C.front2 and C.duel and pcx > 14700 and pcx < 16000) then
      C.burnT = 0.9
      if p.inv <= 0 then G.hurt(1) end
      if E.once('quema') then E.note('El fuego quema: no te quedes atrás', 4) end
    end
  end

  -- la cámara: tras la charla, Nuño sale y entran sus hombres; la puerta de popa se abre cuando caen
  if C.cam == 'talk' and not E.line and not E.q[1] then
    C.cam = 'fight'; C.nunoN.hidden = true
    for i, x in ipairs{12300, 12420, 12540} do
      local e = G.addEnemy{x=x, y=20, kind=i == 2 and 'halberd' or 'guard', zone='ca', minX=12260, maxX=13560}
      e.skin = 'gris'; e.state = 'chase'; e.alert = 0.8; e.hunt = true
    end
    E.setGoal('Los hombres de Nuño: quítatelos de encima')
  elseif C.cam == 'fight' then
    local left = 0
    for _, e in ipairs(G.enemies) do if e.zone == 'ca' and e.state ~= 'dead' then left = left + 1 end end
    if left == 0 then
      C.cam = nil
      G.flags.c8_recibo = true; S.play('gate', 0.6)
      E.setGoal('Sal por la popa y sube a la arboladura', {x=14800, y=-460}, 'Verga')
    end
  end

  -- el duelo no se gana: con Nuño casi vencido, baja la espada y habla; entonces suena el tiro
  local n = C.nuno
  if n and C.duel and not C.fin and n.hp <= 3 then ending(G, E) end
  if C.fin == 'talk' then
    n.state = 'talk'; n.vx = 0; n.face = pcx < n.x and -1 or 1
    if not E.line and not E.q[1] then
      C.fin = 'fall'; C.finT = 0
      S.play('thunder', 0.9, 1.7); S.play('hurt', 0.7); G.flash = max(G.flash or 0, 0.5); G.shake = max(G.shake or 0, 14); G.red = 1
      E.say{{NU, '¡No tiréis!'}}
      p.vy = -380; p.ground = false; p.atk = nil
      if C.verga then C.verga.gone = true end
    end
  elseif C.fin == 'fall' then
    n.state = 'talk'; n.vx = 0
    C.finT = C.finT + dt
    p.inv = 1; p.face = 1
    p.vx = 560
    if (feet > 600 and pcx > 16000) or C.finT > 7 then
      C.fin = 'end'
      S.play('splash', 0.8)
      E.q = {}
      C.urraca.hidden = false; C.urraca.x = 16610 - 14; C.urraca.y = 560 - 90; C.urraca.face = 1
      C.esp.hidden = false
      p.x = 16660 - p.w/2; p.y = 560 - p.h; p.vx = 0; p.vy = 0; p.ground = true; p.face = -1
      E.play('final')
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I)
  if G.p.bar or G.p.barLast or G.p.zip or G.p.shim then return require('soltura').bot(G, I) end
  local p = G.p
  if p.dead then return false end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if C.fin == 'fall' then I.mx = 1; return true end
  if C.fin then I.mx = 0; return true end
  if p.ground and feet > 290 and feet < 305 and pcx > 1560 and pcx < 5200 then
    for _, c in ipairs(CANNONS) do
      local d = cannonX(c, G.t) - pcx
      if abs(d) < 125 then I.jumpP = true; I.jump = true end
    end
  end
  -- ante una reja cerrada: a por el que quede, o esperar a la tanda
  for _, g in ipairs(G.L.solids) do
    if g.kind == 'gate' and g.zone and not g.gone and g.x - pcx > 0 and (g.x - pcx < 260 or C.botGate == g) and abs(g.y + g.h - feet) < 140 then
      local best
      for _, e in ipairs(G.enemies) do
        if e.state ~= 'dead' and abs(e.y + e.h - (g.y + g.h)) < 100 and e.x < g.x and e.x > g.x - 1500 then
          local d = e.x + e.w/2 - pcx
          if not best or abs(d) < abs(best) then best = d end
        end
      end
      C.botGate = best and g or nil   -- si queda alguno atrás, vuelve a por él aunque se aleje de la reja
      if not best then I.mx = -1; I.jump = false; return pcx > g.x - 200 end
      if abs(best) > 120 then I.mx = best > 0 and 1 or -1; I.jump = false; return true end
      return false
    end
  end
  if C.cam == 'fight' then
    local best
    for _, e in ipairs(G.enemies) do if e.zone == 'ca' and e.state ~= 'dead' then local d = e.x + e.w/2 - pcx; if not best or abs(d) < abs(best) then best = d end end end
    if best and abs(best) > 120 then I.mx = best > 0 and 1 or -1; I.jump = false; return true end
  end
  local n = C.nuno
  if C.duel and n and abs(feet - (n.y + n.h)) < 60 then
    local d = n.x + n.w/2 - pcx
    if abs(d) > 120 then I.mx = d > 0 and 1 or -1; return true end
  end
  return false
end

---------------------------------------------------------------- dibujo propio del capítulo: el galeón, pintado
-- El casco es la lámina `hull` (proa a la izquierda, popa a la derecha, el costado repetido en medio); la batería, la bodega
-- y la cámara son paredes pintadas (fondo_bateria, fondo_bodega, fondo_camara) y todo lo demás, piezas de galeon/galeon2.
local function TB() return K.tb end
local function glow(A, x, y, r, a, cr, cg, cb)
  local lg = love.graphics
  lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha')
end
local function flame(T, A, t, fx, y, i, k)
  local fr = floor(t*9 + i*1.7) % 4 + 1
  local w = (95 + 40*abs(sin(i*2.3)))*k
  local flip = (floor(t*4.5 + i) % 2 == 0) and 1 or -1
  T.spr('fl'..fr, fx, y + 8, w*flip, w*0.92*(0.92 + 0.08*sin(t*13 + i)), 0.5, 1)
  glow(A, fx, y - w*0.45, w*1.5, 0.16 + 0.04*sin(t*11 + i), 1, 0.5, 0.15)
end

local HS = 1.5                       -- escala del casco pintado
local HY = 20 - 194*HS               -- la tapa de regala (fila 194 de la lámina) cae en la cubierta
local MID0, MID1 = 600, 1370         -- tramo del costado que se repite
local MASTS = {{1530, -900}, {9174, -820}, {10775, -940}, {14880, -900}}
local LAMPS = {1900, 2600, 3500, 4100, 4800, 5600, 6500, 7300, 7900}             -- faroles de la batería
local hq
local function hull(lg, x0, x1)
  local img = K.img and K.img.hull
  if not img then return end
  local iw, ih = img:getDimensions()
  hq = hq or lg.newQuad(0, 0, 1, 1, iw, ih)
  lg.setColor(0.82, 0.82, 0.88)
  if x0 < 1500 then hq:setViewport(1480, 0, iw - 1480, ih, iw, ih); lg.draw(img, hq, 1500, HY, 0, -HS, HS) end
  local tw = (MID1 - MID0)*HS
  for k = max(0, floor((x0 - 1500)/tw)), floor((min(x1, 16000) - 1500)/tw) do
    local a = 1500 + k*tw
    local u = min(tw, 16000 - a)/HS
    if u > 0 then
      if k % 2 == 1 then hq:setViewport(MID1 - u, 0, u, ih, iw, ih); lg.draw(img, hq, a + u*HS, HY, 0, -HS, HS)
      else hq:setViewport(MID0, 0, u, ih, iw, ih); lg.draw(img, hq, a, HY, 0, HS, HS) end
    end
  end
  if x1 > 16000 then hq:setViewport(0, 0, MID0, ih, iw, ih); lg.draw(img, hq, 16000 + MID0*HS, HY, 0, -HS, HS) end
end

local function rope(lg, xa, ya, xb, yb, w, m)
  if not K.ropeLine(xa, ya, xb, yb, w or 5, m or 0.8) then lg.setColor(0.5, 0.42, 0.3); lg.setLineWidth(2); lg.line(xa, ya, xb, yb) end
end

-- detrás de todo: el casco, las paredes de dentro, los palos y lo que hay sobre las cubiertas
function C.back(G, E, t, A)
  local lg = love.graphics
  local T = TB()
  local v = K.view
  local x0, x1 = v.x0, v.x1
  local function on(a, b) return x1 > a and x0 < b end
  -- los palos, con sus vergas y velas aferradas (o ardiendo, si el fuego ya ha pasado)
  for i, m in ipairs(MASTS) do
    if on(m[1] - 420, m[1] + 420) then
      local y = 20
      while y > m[2] do
        if y - 135 < v.y1 and y > v.y0 - 140 then T.spr('mastseg', m[1], y, 46, 137, 0.5, 1, 0, 1, 0.8) end
        y = y - 135
      end
      for j, yd in ipairs{{-430, 560}, {-700, 420}} do
        if i ~= 4 or j == 2 then
          local burning = C.front and C.front > m[1] - 200 and i > 1 and i < 4
          if burning then
            T.spr('burnsail', m[1], yd[1], yd[2], nil, 0.5, 0.3)
            glow(A, m[1], yd[1] + 10, yd[2]*0.7, 0.2 + 0.05*sin(t*9 + i), 1, 0.5, 0.15)
          else T.spr('furled', m[1], yd[1], yd[2], nil, 0.5, 0.3, 0, 1, 0.8) end
        end
      end
    end
  end
  -- obenques: de la borda a las cofas, y la escala de mesana por la que se sube a la verga
  for _, mx in ipairs{9174, 10775} do
    if on(mx - 320, mx + 320) then
      for k = 0, 2 do rope(lg, mx - 280 + k*50, 20, mx - 30, -104, 4.5, 0.7); rope(lg, mx + 280 - k*50, 20, mx + 30, -104, 4.5, 0.7) end
    end
  end
  if on(13800, 14950) then
    for k = 0, 4 do rope(lg, 13840 + k*50, 20, 14860, -436, 5, 0.75) end
    for k = 1, 9 do
      local u = k/10
      local xa, ya = 13840 + (14860 - 13840)*u, 20 - 456*u
      rope(lg, xa, ya, 14040 + (14860 - 14040)*u, ya, 3, 0.65)
    end
  end
  -- la cámara de popa
  if on(12200, 13640) then
    T.backdrop('fondo_camara', 12240, 13600, -232, 315, 0.95)
    T.spr('chtable', 12720, 22, 230, nil, 0.5, 1)
    T.spr('papers', 13040, 22, 120, nil, 0.5, 1)
    for _, lx in ipairs{12480, 13330} do T.spr('hlantern', lx, -232, nil, 96, 0.3, 0.04); glow(A, lx + 8, -160, 130, 0.4 + 0.05*sin(t*7 + lx)) end
  end
  hull(lg, x0, x1)
  -- la batería
  if on(1500, 8700) then
    T.backdrop('fondo_bateria', 1500, 8660, 50, 312, 0.92)
    for _, d in ipairs{{2050, 'balls', 110}, {3150, 'balls', 110}, {4560, 'balls', 110}, {6050, 'casks', 190}, {6650, 'balls', 110}, {7560, 'coil', 110}, {3700, 'coil', 100}} do
      if on(d[1] - 150, d[1] + 150) then T.spr(d[2], d[1], 302, d[3], nil, 0.5, 1, 0, 1, 0.85) end
    end
    for _, hx in ipairs{2350, 3900, 6300} do if on(hx - 200, hx + 200) then T.spr('hammock', hx, 70, 210, nil, 0.5, 0, 0, 1, 0.75) end end
    for _, lx in ipairs(LAMPS) do
      if on(lx - 200, lx + 200) then T.spr('hlantern', lx, 50, nil, 92, 0.3, 0.04); glow(A, lx + 8, 118, 150, 0.4 + 0.05*sin(t*7 + lx)) end
    end
  end
  -- la bodega
  if on(4900, 8040) then
    T.backdrop('fondo_bodega', 4940, 8000, 330, 312, 0.85)
    T.spr('sladder', 5330, 584, nil, 300, 0.5, 1, 0, 1, 0.85)
    for _, x in ipairs{5620, 5790, 6420, 6590} do T.spr('silver', x, 582, 104, nil, 0.5, 1) end
    T.spr('casks', 5180, 582, 190, nil, 0.5, 1, 0, 1, 0.8)
    T.spr('cargo2', 6740, 582, 170, nil, 0.5, 1, 0, 1, 0.8)
    for _, lx in ipairs{5500, 6100, 6800, 7600} do T.spr('hlantern', lx, 330, nil, 88, 0.3, 0.04); glow(A, lx + 8, 394, 130, 0.32 + 0.05*sin(t*7 + lx)) end
    if C.flood then T.spr('leak', 5070, 560, 250, nil, 0.4, 1) end
  end
  -- la escotilla mayor, abierta, y el castillo de proa
  lg.setColor(0.06, 0.05, 0.06); lg.rectangle('fill', 8200, 18, 500, 34)
  if on(7500, 8300) then T.spr('castle', 8200, 22, nil, 300, 1, 1, 0, 1, 0.8) end
  -- sobre la cubierta: la borda del otro lado y los trastos de a bordo
  if on(8700, 16000) then
    for x = max(8700, floor(x0/112)*112), min(15900, x1), 112 do
      if x < 12140 or x > 13640 then T.spr('rail', x, 22, 113, 58, 0, 1, 0, 1, 0.55) end
    end
    for _, d in ipairs{{8900, 'bitts', 120}, {9370, 'shipbell', 80}, {9620, 'coil', 100}, {9174, 'pinrail', 130}, {10775, 'pinrail', 130}, {11050, 'capstan', 230}, {11560, 'spars', 200},
                       {13830, 'swivel', 110}, {14880, 'pinrail', 130}, {15400, 'coil', 100}, {15700, 'bitts', 120}} do
      if on(d[1] - 200, d[1] + 200) then T.spr(d[2], d[1], 22, d[3], nil, 0.5, 1, 0, 1, 0.85) end
    end
    if on(15700, 16300) then
      T.spr('flagburg', 15960, 22, nil, 250, 0.03, 1, 0.02*sin(t*1.3), 1, 0.85)
      T.spr('sternlamp', 15900, -40, nil, 120, 0.9, 0.9); glow(A, 15860, -90, 150, 0.4 + 0.05*sin(t*6))
    end
  end
  -- el tejadillo de la cámara: su barandilla
  if on(12200, 13640) then
    for x = 12200, 13540, 112 do T.spr('rail', x, -258, 113, 52, 0, 1, 0, 1, 0.7) end
  end
  -- el farol que cae y prende la cubierta
  if C.front and on(10000, 10500) then T.spr('brokenlamp', 10250, 24, 130, nil, 0.5, 1) end
end

function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  local T = TB()
  local p = G.p
  -- la madera que se pisa: cubiertas, mamparos, estiba y escalones
  K.shade, K.depth = 1, 0
  for _, s in ipairs(G.L.solids) do
    if s.wood and s.x < x1 + 100 and s.x + s.w > x0 - 100 then
      local crate = s.name and s.name:match('^[ek]%d')
      if crate then
        local n, rows = max(1, floor(s.w/88 + 0.5)), max(1, floor(s.h/88 + 0.5))
        local cw, ch = s.w/n, s.h/rows
        for r = 0, rows - 1 do for c = 0, n - 1 do T.spr('plankpanel', s.x + c*cw, s.y + r*ch, cw + 1, ch + 1, 0, 0, 0, 1, 0.9 - 0.06*((r + c) % 2)) end end
      elseif s.oneway then
        if s.name == 'c1' or s.name == 'c2' then rope(lg, s.x + 12, s.y + 4, s.x + 40, s.y - 330, 5, 0.8); rope(lg, s.x + s.w - 12, s.y + 4, s.x + s.w + 10, s.y - 330, 5, 0.8) end
        if not K.strip('plank', s.x, s.y, s.w, 16, 1, s.x % 90) then lg.setColor(0.4, 0.29, 0.18); lg.rectangle('fill', s.x, s.y, s.w, 16) end
      elseif s.w <= 60 then
        local y0, y1 = max(s.y, K.view.y0), min(s.y + s.h, K.view.y1)
        if y1 > y0 then
          if not K.fill('wood', s.x, y0, s.w, y1 - y0, 'wood', 0.62, s.x, s.y, 256) then lg.setColor(0.3, 0.21, 0.13); lg.rectangle('fill', s.x, y0, s.w, y1 - y0) end
          lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', s.x, y0, 4, y1 - y0); lg.rectangle('fill', s.x + s.w - 4, y0, 4, y1 - y0)
        end
      else
        local xa, xb = max(s.x, x0 - 100), min(s.x + s.w, x1 + 100)
        local body = min(s.h, 30) - 12
        if s.name ~= 'cub' and s.name ~= 'bod' then
          if not K.fill('wood', xa, s.y + 12, xb - xa, body, 'wood', 0.45, 0, s.y, 256) then lg.setColor(0.22, 0.15, 0.1); lg.rectangle('fill', xa, s.y + 12, xb - xa, body) end
        end
        if not K.strip('plank', xa, s.y, xb - xa, 13, s.name == 'cub' and 0.85 or 1, xa % 90) then lg.setColor(0.4, 0.29, 0.18); lg.rectangle('fill', xa, s.y, xb - xa, 13) end
      end
    end
  end
  -- los cañones sueltos
  for _, c in ipairs(CANNONS) do
    local x = cannonX(c, G.t)
    if x > x0 - 100 and x < x1 + 100 then T.spr('gcannon', x, 304, 128, nil, 0.5, 1) end
  end
  -- el agua de la bodega
  if C.flood and x1 > 4900 and x0 < 8000 then
    local y = C.flood + sin(t*2.2)*3
    lg.setColor(0.08, 0.2, 0.3, 0.7); lg.rectangle('fill', 4940, y, 3060, 800 - y)
    lg.setColor(0.65, 0.8, 0.9, 0.45)
    for x = max(4940, floor(x0/90)*90), min(7910, x1), 90 do lg.rectangle('fill', x + sin(t*1.7 + x)*14, y, 56, 2.5) end
  end
  -- el fuego de la cubierta: lo ya prendido, rescoldos y humo
  if C.front and x1 > FIRE0 and x0 < C.front + 100 then
    for x = max(FIRE0, floor(x0/420)*420), min(C.front - 150, x1), 420 do T.spr('burnheap', x + 90, 26, 150, nil, 0.5, 1) end
    for x = max(FIRE0, floor(x0/64)*64), min(C.front, x1), 64 do flame(T, A, t, x, 22, x*0.11, min(1.5, 0.6 + (C.front - x)/420)) end
    for i = floor(max(x0, FIRE0)/150), floor(min(x1, C.front)/150) do
      local cx = i*150 + sin(t*0.6 + i*1.9)*30
      T.spr(i % 2 == 0 and 'smoke2' or 'smoke1', cx, -150 + sin(t*0.9 + i*2.3)*14, 250, 170, 0.5, 0.5, sin(t*0.3 + i)*0.2, 0.45, 0.7)
    end
  end
  if C.front2 then
    for x = max(14700, floor(x0/64)*64), min(16000, x1), 64 do flame(T, A, t, x, 22, x*0.11, (C.duel and 1.2 or 0.5) + 0.3*sin(x)) end
  end
  -- la pistola en la mano mientras dura el gesto del tiro
  if (p.gunT or 0) > 0 and not p.dead and K.box and K.box.pistol then T.spr('pistol', p.x + p.w/2 + p.face*34, p.y + 30, p.face*40, 18, 0.3, 0.5, 0, 1, 1) end
  lg.setColor(1, 1, 1)
end

return C
