-- Capítulo 8: Tres meses tarde. Guion, disparadores y sucesos sobre galeon.lua (ver escena.lua). BORRADOR.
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
  G.night = true; E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', 100, 566, 'idle', 1)
  C.esp = E.npc('monk', 16700, 560, 'idle', -1); C.esp.skin = 'esperanza'; C.esp.hidden = true
  C.mar = E.npc('guard', 7030, 490, 'idle', -1); C.mar.tag = 'marinero'; C.mar.hidden = true
  C.contra = E.npc('guard', 9360, 20, 'idle', -1); C.contra.tag = 'contramaestre'; C.contra.sc = 1.12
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
    if g.kind == 'gate' and g.zone and not g.gone and g.x - pcx > 0 and g.x - pcx < 260 and abs(g.y + g.h - feet) < 140 then
      local best
      for _, e in ipairs(G.enemies) do
        if e.state ~= 'dead' and abs(e.y + e.h - (g.y + g.h)) < 100 and e.x < g.x and e.x > g.x - 1500 then
          local d = e.x + e.w/2 - pcx
          if not best or abs(d) < abs(best) then best = d end
        end
      end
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

---------------------------------------------------------------- dibujo propio del capítulo (provisional, por código)
local function flame(lg, x, y, s, t, i)
  local f = 0.75 + 0.25*sin(t*9 + i*1.7)
  lg.setColor(0.95, 0.35, 0.08, 0.85); lg.polygon('fill', x-22*s, y, x+22*s, y, x+sin(t*5+i)*8*s, y-70*s*f)
  lg.setColor(1, 0.75, 0.2, 0.9); lg.polygon('fill', x-11*s, y, x+11*s, y, x+sin(t*7+i)*5*s, y-40*s*f)
end

-- detrás de todo: el forro del casco por dentro (batería, bodega y cámara) y los palos
function C.back(G, E, t, A)
  local lg = love.graphics
  lg.setColor(0.36, 0.27, 0.19); lg.rectangle('fill', 1560, 50, 7140, 740)
  lg.setColor(0.4, 0.3, 0.2); lg.rectangle('fill', 12240, -230, 1360, 250)
  lg.setColor(0.27, 0.2, 0.14)
  for x = 1700, 8600, 300 do lg.rectangle('fill', x, 50, 16, 740) end            -- cuadernas
  for x = 12400, 13500, 300 do lg.rectangle('fill', x, -230, 12, 250) end
  -- las portas de la batería, con la noche fuera
  lg.setColor(0.1, 0.14, 0.26)
  for x = 1850, 5100, 460 do lg.rectangle('fill', x, 170, 70, 60) end
  -- ventanas de popa de la cámara
  for x = 13250, 13520, 90 do lg.rectangle('fill', x, -170, 56, 90) end
  -- los palos: trinquete, mayor y mesana
  lg.setColor(0.24, 0.17, 0.1)
  lg.rectangle('fill', 9160, -700, 28, 720); lg.rectangle('fill', 10760, -820, 30, 840); lg.rectangle('fill', 14880, -760, 28, 780)
  lg.setColor(0.2, 0.14, 0.09)
  lg.rectangle('fill', 8980, -420, 400, 12); lg.rectangle('fill', 10540, -500, 480, 12)
  lg.setColor(0.6, 0.56, 0.48, 0.5)
  lg.setLineWidth(2)
  for _, m in ipairs{{9174, -420}, {10775, -500}} do lg.line(m[1], m[2], m[1]-300, 20); lg.line(m[1], m[2], m[1]+300, 20) end
  -- los obenques de mesana
  for k = 0, 6 do lg.line(13900 + k*30, 20, 14880, -700) end
  for k = 1, 9 do local u = k/10; lg.line(13900 + (14880-13900)*u, 20 - 720*u, 14080 + (14880-14080)*u, 20 - 720*u) end
  lg.setLineWidth(1)
end

function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  local p = G.p
  -- las tablas: cubiertas, mamparos y estiba
  for _, s in ipairs(G.L.solids) do
    if s.wood and s.x < x1 + 100 and s.x + s.w > x0 - 100 then
      local crate = s.name and s.name:match('^[ek]%d')
      if crate then lg.setColor(0.42, 0.3, 0.17) else lg.setColor(0.3, 0.21, 0.13) end
      lg.rectangle('fill', s.x, s.y, s.w, s.h)
      lg.setColor(0.5, 0.37, 0.22); lg.rectangle('fill', s.x, s.y, s.w, min(6, s.h))
      lg.setColor(0.2, 0.14, 0.09)
      if crate then
        for x = s.x, s.x + s.w - 1, 130 do lg.rectangle('line', x + 3, s.y + 8, min(124, s.x + s.w - x - 6), min(s.h - 10, 82)) end
      elseif s.w > 60 then
        for x = max(s.x, floor(x0/120)*120), min(s.x + s.w, x1), 120 do lg.rectangle('fill', x, s.y, 2, min(s.h, 30)) end
      end
    end
  end
  -- los cajones de plata de la bodega
  for _, x in ipairs{5600, 5720, 5840, 6360, 6480, 6600} do
    if x > x0 - 200 and x < x1 + 200 then
      lg.setColor(0.4, 0.29, 0.16); lg.rectangle('fill', x, 520, 100, 60)
      lg.setColor(0.2, 0.14, 0.09); lg.rectangle('line', x + 3, 523, 94, 54)
      lg.setColor(0.75, 0.76, 0.8); lg.rectangle('fill', x + 30, 540, 40, 14)
    end
  end
  -- el cofre del sobrecargo
  lg.setColor(0.45, 0.3, 0.14); lg.rectangle('fill', 12990, -30, 90, 50)
  lg.setColor(0.75, 0.6, 0.25); lg.rectangle('fill', 13028, -14, 14, 14)
  -- los cañones sueltos
  for _, c in ipairs(CANNONS) do
    local x = cannonX(c, G.t)
    if x > x0 - 100 and x < x1 + 100 then
      lg.setColor(0.62, 0.42, 0.2); lg.rectangle('fill', x - 40, 268, 80, 20)
      lg.setColor(0.8, 0.66, 0.3); lg.rectangle('fill', x - 54, 246, 108, 26, 9, 9)
      lg.setColor(0.95, 0.85, 0.5); lg.rectangle('fill', x - 54, 248, 108, 4)
      lg.setColor(0.35, 0.24, 0.12); lg.circle('fill', x - 26, 290, 11); lg.circle('fill', x + 26, 290, 11)
    end
  end
  -- el agua de la bodega
  if C.flood and x1 > 4900 and x0 < 8000 then
    local y = C.flood + sin(t*2.2)*3
    lg.setColor(0.1, 0.22, 0.32, 0.72); lg.rectangle('fill', 4940, y, 3060, 800 - y)
    lg.setColor(0.6, 0.75, 0.85, 0.5); lg.rectangle('fill', 4940, y, 3060, 3)
  end
  -- el fuego de la cubierta
  if C.front then
    for x = max(FIRE0, floor(x0/60)*60), min(C.front, x1), 60 do flame(lg, x, 22, 1 + 0.4*sin(x), t, x) end
  end
  if C.front2 then
    for x = max(14700, floor(x0/60)*60), min(16000, x1), 60 do flame(lg, x, 22, (C.duel and 1.2 or 0.5) + 0.3*sin(x), t, x) end
  end
  -- la pistola en la mano mientras dura el gesto del tiro
  if (p.gunT or 0) > 0 and not p.dead and K.box and K.box.pistol then K.tb.spr('pistol', p.x + p.w/2 + p.face*34, p.y + 30, p.face*40, 18, 0.3, 0.5, 0, 1, 1) end
  lg.setColor(1, 1, 1)
end

return C
