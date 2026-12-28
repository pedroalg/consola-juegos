-- Epílogo: Cuarenta y tres. Montiel sube a la torre y da una campanada por cada soldado; con cada una sale su nombre y en Madrid se
-- enciende una luz. Los nombres se leen de los doce capítulos (C.names de cada uno). Las diez primeras las da el jugador; después
-- la Urraca tira también y siguen solas, aunque con ESPADA van más deprisa. Nadie pelea.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local C = {}
local abs, min, max, floor, sin, cos = math.abs, math.min, math.max, math.floor, math.sin, math.cos
local M, U, BR, VO, SE, BE = 'MONTIEL', 'LA URRACA', 'BRACAMONTE', 'VOGEL', 'LA SERRANA', 'FRAY BERNABÉ'
local say = H.say
local BELL, FL = 3010, -780                            -- la campana y el suelo de la torre
local SOLO = 10                                        -- campanadas que da el jugador antes de que ayude la Urraca

C.names = {}
local function roll()                                  -- los cuarenta y tres; Nuño, el diecisiete
  local t, nuno = {}, nil
  for i = 1, 12 do
    local ok, c = pcall(require, 'cap'..i)
    if ok and c.names then for _, n in ipairs(c.names) do if n.name == 'Nuño Salcedo' then nuno = n else t[#t+1] = n end end end
  end
  if nuno then table.insert(t, min(17, #t+1), nuno) end
  return t
end

function C.count() return C.n or 0, C.roll and #C.roll or 43 end

C.scenes = {
  intro = {
    {brief={chapter='EPÍLOGO', title='Cuarenta y tres', place='Madrid, 24 de diciembre', goal='dar una campanada por cada uno de tus hombres',
      text='Lo que sabes: lo contaste todo ante un escribano y el marqués está preso. Pero nadie ha dicho en voz alta los nombres de tus soldados. Bracamonte te deja salir una hora.'}},
  },
  final = {
    say(BR, 'Se ha acabado la hora, capitán.'),
    say(BR, 'Aunque con tanta campana, yo no la he oído dar. Marchaos.'),
    say(U, '¿Y ahora adónde vamos?'),
    say(M, 'A casa de Antón de Cuéllar. Tenía quince años. Su madre aún lo espera.'),
    say(M, 'Después quedan cuarenta y dos casas.'),
    say(U, 'Pues nos hace falta una mula.'),
    {snd={'bell', 0.8}, title='Fin', sub='El Capitán de las Sombras'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == BR then return C.brac end
  if who == VO then return C.vogel end
  if who == SE then return C.serrana end
  if who == BE then return C.fraile end
end

C.triggers = {
  {id='salida', x0=150, x1=640, y0=510, y1=530, fn=function(G, E)
    E.say{{BR, 'Tenéis una hora, capitán. Luego volvéis conmigo.'}, {M, 'Con una hora me sobra.'}}
    E.setGoal('Entra en la torre', {x=1740, y=460}, 'Torre')
  end},
  {id='gente', x0=760, x1=1080, y0=510, y1=530, say={{SE, 'He traído a mi gente. Quieren oír los nombres.'}, {BE, 'Yo guardé los papeles. Los nombres los guardasteis vos.'}}},
  {id='puerta', x0=1420, x1=1690, y0=510, y1=530, fn=function(G, E)
    E.say{{VO, 'Subid, capitán. Yo no he visto a nadie.'}}
    E.setGoal('Sube a lo alto de la torre', {x=2420, y=-840}, 'Campana')
  end},
  {id='arriba', x0=2370, x1=3600, y0=FL-10, y1=FL+10, fn=function(G, E)
    E.say{{U, '¿Te acuerdas de todos?'}, {M, 'De todos.'}}
    E.setGoal('Toca la campana con ESPADA: una vez por cada hombre', {x=BELL, y=FL-150}, 'Campana')
  end},
}

C.on = {respawn=function() end, door=function() return true end}

function C.setup(G, E)
  E.goal = nil
  C.roll = roll()
  C.brac = E.npc('elite', 330, 520, 'idle', -1); C.brac.nofight = true
  C.serrana = E.npc('guard', 890, 520, 'idle', -1); C.serrana.skin = 'serrana'
  C.fraile = E.npc('monk', 1000, 520, 'idle', -1); C.fraile.sc = 1.08; C.fraile.skin = 'bernabe'
  C.vogel = E.npc('halberd', 1600, 520, 'idle', -1); C.vogel.skin = 'vogel'
  C.urraca = E.npc('urraca', BELL + 150, FL, 'idle', -1)
  C.n, C.tollT, C.swing, C.auto, C.last, C.fin, C.lights = 0, 9, 0, false, nil, nil, {}
  E.setGoal('Habla con Bracamonte')
end

local function toll(G, E)
  C.n = C.n + 1; C.tollT = 0; C.swing = 1; C.dir = -(C.dir or 1)
  C.last = C.roll[C.n]; C.lights[C.n] = 0
  S.play('bell', 0.85, 0.72 + 0.03*(C.n % 3)); G.shake = max(G.shake or 0, 2.5)
  if C.n == 1 then E.setGoal(nil)
  elseif C.n == SOLO then C.auto = true; E.say{{U, 'Déjame ayudarte. Tiramos los dos.'}}; H.put(C.urraca, BELL + 62, FL, -1)
  elseif C.roll[C.n].name == 'Nuño Salcedo' then E.say{{M, 'Nuño Salcedo. Volvió para sujetar la puerta.'}}; C.hold = 3.4
  elseif C.n == 28 then E.say{{U, 'Mira abajo. Por cada campanada encienden una luz.'}}
  elseif C.n == #C.roll then C.fin = 0 end
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  local top = feet < -600 and pcx > 2360
  H.scene('epilogo', 'ventisca')
  G.L.camMaxY = 90
  C.tollT = C.tollT + dt; C.hold = max(0, (C.hold or 0) - dt)
  C.swing = max(0, C.swing - dt*0.45)
  for i, a in pairs(C.lights) do C.lights[i] = min(1, a + dt*0.8) end
  if not C.fin and C.n < #C.roll and top then
    local near = abs(pcx - BELL) < 130
    if near and p.atk and p.atk.t < 0.1 and C.tollT > 0.5 and C.hold <= 0 then toll(G, E)
    elseif C.auto and C.tollT > 1.25 and C.hold <= 0 then toll(G, E) end
  end
  if C.fin and C.fin ~= 'done' then
    C.fin = C.fin + dt
    if C.fin > 3.2 and not C.said then C.said = true; E.q = {}; E.say{{M, 'Ya está. Cuarenta y tres.'}} end
    if C.fin > 4 and not E.line and not E.q[1] then
      C.fin = 'done'; E.q = {}
      H.put(p, BELL - 60, FL, 1); H.put(C.urraca, BELL + 40, FL, -1); H.put(C.brac, BELL - 230, FL, 1); H.put(C.serrana, BELL + 250, FL, -1)
      H.put(C.fraile, BELL + 330, FL, -1); H.put(C.vogel, BELL - 330, FL, 1)
      G.fade = 1; G.snapCamera(); E.play('final')
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I)
  local p = G.p
  if p.dead then return false end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.hang then I.mx = p.hang.d; I.jump = true; return true end
  if C.fin then I.mx = 0; return true end
  if feet < -600 and pcx > 2370 then
    I.jump = false
    if abs(pcx - BELL) > 60 then I.mx = pcx < BELL and 1 or -1 else I.mx = 0; if C.tollT > 0.8 and G.t % 0.3 < 0.05 then I.atkP = true end end
    return true
  end
  return false
end

---------------------------------------------------------------- dibujo propio
local lg = love.graphics
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end

function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function P(name, x, y, w, h, m) if on(x - 400, x + 400) then T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.9) end end
  -- las luces de Madrid: una por cada campanada, repartidas por los tejados de la lámina
  if v.y0 < -700 then
    for i, a in pairs(C.lights) do
      local x = G.cam.x*0.9 + 40 + (i*0.618034 % 1)*(G.W - 80) + 100
      local y = G.cam.y + 304 + (i*0.754878 % 1)*66
      glow(A, x, y, (16 + (i*7 % 9))*(0.92 + 0.08*sin(t*5 + i)), 0.85*a, 1, 0.72, 0.36); glow(A, x, y, 5, a, 1, 0.92, 0.7)
    end
  end
  if on(1780, 2360) then T.tall('fondo_torre', 1780, 2360, -1000, 1530, 0.95) end
  if on(1370, 1780) then K.wall(1370, -1000, 410, 1522, 'stone', 3) end        -- la base de la torre, con su puerta
  P('candle1', 520, 526, nil, 124); P('candle2', 830, 526, nil, 124); P('candle3', 1130, 526, nil, 122)
  P('votives', 640, 526, 120); P('votives', 1450, 526, 130); P('churchdoor', 1540, 526, nil, 250, 0.95); P('snowbush', 250, 526, 110)
  for i, x in ipairs{520, 830, 1130, 1450, 640} do if on(x - 200, x + 200) then glow(A, x, 460, 120, 0.2 + 0.03*sin(t*6 + i)) end end
  -- lo alto de la torre: pretil con nieve y el arco
  if on(2360, 3700) and v.y0 < -500 then
    for i = 0, 4 do P('parapet', 2500 + i*270, FL + 6, 280, 74, 0.85) end
    P('belfry2', BELL, FL + 6, 470, 520, 0.95)
  end
end

function C.draw(G, E, t, A, x0, x1)
  local T = K.tb
  if x1 > 0 and x0 < 1700 then lg.setColor(0.8, 0.86, 0.95); for x = max(0, floor(x0/46)*46), min(1660, x1), 46 do lg.ellipse('fill', x + 20, 521, 30, 4 + 2*sin(x)) end end
  if x1 > 2360 then lg.setColor(0.8, 0.86, 0.95); for x = max(2360, floor(x0/46)*46), min(3600, x1), 46 do lg.ellipse('fill', x + 20, FL + 1, 30, 4 + 2*sin(x)) end end
  if x1 > BELL - 300 and x0 < BELL + 300 and G.cam.y < -500 then
    local a = sin(C.tollT*3.1)*0.42*C.swing*(C.dir or 1)
    T.spr('bigbell', BELL, FL - 385, 210, nil, 0.5, 0, a)
    T.spr('bellyoke', BELL, FL - 360, 250, nil, 0.5, 0.5, a*0.5)
    K.ropeLine(BELL - a*120, FL - 190, BELL - a*60, FL - 70, 8, 1)
    if C.tollT < 1.4 then lg.setColor(1, 0.9, 0.65, 0.35*(1 - C.tollT/1.4)); lg.setLineWidth(2); lg.circle('line', BELL, FL - 260, 90 + C.tollT*420) end
    if C.n == 0 then glow(A, BELL, FL - 130, 70 + 6*sin(t*4), 0.35) end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

-- el nombre de cada hombre, a cada campanada
function C.overlay(G, E, t, A)
  local W = G.W
  if C.last and C.n > 0 and C.fin ~= 'done' then
    local a = min(1, C.tollT*6)*min(1, max(0, 3.4 - C.tollT))
    if a > 0 then
      local function put(f, s, y, r, g, b) lg.setFont(f); lg.setColor(0.03, 0.02, 0.06, 0.8*a); lg.printf(s, 2, y + 3, W, 'center'); lg.setColor(r, g, b, a); lg.printf(s, 0, y, W, 'center') end
      for k = 0, 5 do lg.setColor(0.03, 0.02, 0.06, 0.17*a); lg.rectangle('fill', W/2 - 420 + k*38, 484 + k*3, 840 - k*76, 156 - k*6, 20, 20) end
      put(A.fMid, C.last.name, 500, 1, 0.9, 0.62)
      put(A.fText, C.last.role, 556, 1, 0.95, 0.86)
      put(A.fSmall, C.n..' de '..#C.roll, 596, 0.9, 0.85, 0.8)
    end
  end
  lg.setColor(1, 1, 1)
end
return C
