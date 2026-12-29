-- Capítulo 4: El corral de comedias. Guion, sucesos y dibujo propio sobre corral.lua. BORRADOR EN GRIS (2.71).
-- Va entre El Alcázar y Toledo: Montiel ya sabe que la plata está en Toledo, pero no puede salir de Madrid. Nadie nombra al marqués.
-- Mecánica nueva: el aplauso (C.ap). En el escenario cada lance lo sube, y más si no se repite el anterior; al llenarse, el tramoyista
-- suelta la nube y aturde a todos los malos. Al galán solo se le hiere tras pararle o con la nube.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local B = require 'borrador'
local P = require 'solturaP'
local C = {}
local lg = love.graphics
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, AU, GA, GU, PU = 'MONTIEL', 'LA URRACA', 'AUTOR', 'GALÁN', 'GUARDIA', 'PÚBLICO'
local say = H.say
K.solid.tejado = K.solid.roof                          -- los tejados son los del kit común; las calles, las de kit_toledo

C.names = {}
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO CUARTO', title='El corral de comedias', place='Madrid, junio', goal='salir de la ciudad escondido entre los cómicos',
      text='Lo que sabes: la plata de tus muertos está en Toledo. Pero robaste en el Alcázar, y ahora la guardia registra todas las puertas de Madrid. Una compañía de cómicos sale hoy hacia Toledo, para el Corpus. La Urraca conoce al autor.'}},
  },
  final = {
    say(AU, 'Nadie había peleado así en mi escenario.'),
    say(M, 'No era teatro.'),
    say(AU, 'Eso no se lo diremos al público.'),
    say(U, 'Al carro, capitán. Vas debajo de las coronas.'),
    say(M, '¿Y si lo registran?'),
    say(U, 'Eres un rey de cartón. No te muevas.'),
    {snd={'bell', 0.8}, title='Capítulo 5', sub='La tarasca'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}
function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == AU then return C.autor end
  if who == GA then return C.galan end
  if who == PU then return C.pub end
end

local ST0, ST1, SY = 9700, 12260, 560                 -- el escenario
local JOR = {
  id='cc_j1', x0=9260, x1=ST1, y=SY, gap=2.4, waves={
    {{kind='guard', x=9760}, {kind='guard', x=12080}, {kind='guard', x=12180}},
    {{kind='guard', x=9760}, {kind='halberd', x=12080}, {kind='guard', x=11000, up=620}, {kind='guard', x=12180}},
    {{kind='guard', x=9760}, {kind='halberd', x=9880}, {kind='guard', x=12080}, {kind='halberd', x=12180}, {kind='guard', x=11000, up=620}},
  },
}
local TXT = {
  {{AU, '¡No paréis! ¡Creen que es la comedia!'}},
  {{PU, '¡Bravo! ¡Otra!'}, {U, 'Sonríe, capitán. Les gustas.'}},
  {{AU, '¡Tercera jornada! ¡Más brío!'}},
}

C.triggers = {
  {id='salida', x0=150, x1=620, y0=550, y1=570, fn=function(G, E)
    E.say{{U, 'Los cómicos salen esta tarde. Hay que llegar al corral.'}, {M, '¿Y la guardia?'}, {U, 'En cada esquina. Por eso vamos por arriba.'}}
    E.setGoal('Llega al corral de comedias', {x=2700, y=170}, 'Tejados')
  end},
  {id='tejados', x0=2620, x1=3200, y0=220, y1=240, fn=function(G, E) E.setGoal('Cruza los tejados', {x=6100, y=170}, 'Corral') end},
  {id='bajada', x0=5430, x1=5900, y0=220, y1=240, say={{U, 'Ahí abajo es. Coge la maroma.'}}},
  {id='autor', x0=7060, x1=7500, y0=550, y1=570, fn=function(G, E)
    E.say{{AU, '¡La guardia está registrando los baúles!'}, {U, 'Yo los distraigo. Tú sube al telar.'}}
    E.setGoal('Sube al telar, encima del escenario', {x=9000, y=-60}, 'Telar')
  end},
  {id='telar', x0=9210, x1=9420, y0=-50, y1=-30, fn=function(G, E)
    E.say{{U, 'Cruza por las vigas y baja por el telón.'}, {M, '¿Y qué hay abajo?'}, {U, 'La función.'}}
    E.setGoal('Cruza el telar hasta el telón', {x=11840, y=-60}, 'Telón')
  end},
  {id='tablas', x0=9260, x1=12250, y0=550, y1=570, fn=function(G, E)
    C.stage = true; E.q = {}
    E.say{{GU, '¡Ahí está! ¡En el escenario!'}, {AU, '¡Seguid! ¡Hay seiscientas personas mirando!'}}
    E.setGoal('Pelea y gánate al público')
    E.note('El aplauso sube con cada lance, y más si varías. Cuando se llena, cae la nube sobre los malos', 8)
    JOR.onWave = function(G, E, k) S.play('bell', 0.4, 1.3); E.say(TXT[k]) end
    JOR.onEnd = function(G, E) C.boss = 1; C.bossT = 1.6 end
    JOR.delay = 2.2
    B.start(C, JOR)
  end},
  {id='huida', x0=12420, x1=12800, y0=550, y1=570, fn=function(G, E)
    C.stage = false; E.q = {}
    E.say{{U, '¡El carro espera en la puerta de Toledo!'}}
    E.setGoal('Alcanza el carro de los cómicos', {x=23350, y=500}, 'Carro')
  end},
  {id='obra', x0=19280, x1=19800, y0=550, y1=570, fn=function(G, E)
    E.say{{U, '¡Por la casa en obras! ¡Trepa!'}}
  end},
  {id='puerta', x0=21650, x1=22400, y0=550, y1=570, say={{GU, '¡Cerrad la puerta! ¡Que no salga nadie!'}}},
  {id='carro', x0=23180, x1=23550, y0=550, y1=570, fn=function(G, E)
    E.q = {}; E.line = nil; E.setGoal(nil)
    H.put(G.p, 23260, 560, 1); H.put(C.urraca, 23360, 560, -1); H.put(C.autor, 23450, 560, -1)
    E.play('final')
  end},
}

---------------------------------------------------------------- el aplauso
local function clap(what, n)
  if not C.stage or C.nube then return end
  if C.lastClap == what then n = n*0.45 end
  C.lastClap = what
  C.ap = min(1, (C.ap or 0) + n); C.apT = 0.5
end
C.clap = clap
C.on = {
  kill = function() clap('kill', 0.16) end,
  parry = function() clap('parry', 0.2) end,
  remate = function() clap('remate', 0.3) end,
  heavy = function() clap('heavy', 0.16) end,
  capa = function() clap('capa', 0.2) end,
  caida = function() clap('caida', 0.3) end,
  enlace = function(G, E, name) clap(name, 0.12) end,
  jump2 = function() clap('jump2', 0.05) end,
  lesson = function(G, E, e) if E.once('leccion') then E.note('Al galán solo se le hiere tras pararle, o cuando cae la nube', 5) end end,
  down = function(G, E, e)
    if e == C.galan then
      C.boss = 3; G.flags.cc_fin = true; E.q = {}
      E.say{{GA, 'Me rindo... Pero que conste que yo lo hacía mejor.'}, {PU, '¡Bravo! ¡Bravo!'}, {U, 'Vienen más guardias. ¡Saluda y corre!'}}
      E.setGoal('Sal del corral', {x=12500, y=500}, 'Salida')
    end
  end,
  respawn = function(G, E)
    B.retry(C, G); C.ap = 0; C.nube = nil
    if C.stage and (C.lance or (C.boss and C.boss < 3)) then
      H.put(G.p, 10900, SY, 1); G.snapCamera()
      if C.galan and C.boss == 2 then C.galan.hp = max(C.galan.hp, 6) end
    end
  end,
  door = function() return true end,
}
C.allNames = H.allNames

local POSTS = {{430, 560}, {1900, 560}, {2980, 230}, {4450, 230}, {5500, 230}, {7260, 560}, {8650, 560}}
function C.setup(G, E)
  E.goal = nil
  C.urraca = E.npc('urraca', 430, 560, 'idle', -1); C.post = 1
  C.autor = E.npc('monk', 7380, 560, 'idle', -1); C.autor.skin = 'pintor'
  C.pub = E.npc('monk', 11000, 905, 'idle', -1); C.pub.skin = 'thug'
  C.lance, C.ap, C.apT, C.nube, C.boss, C.bossT, C.galan, C.stage, C.lastClap = nil, 0, 0, nil, nil, 0, nil, false, nil
  C.ending = nil
  E.setGoal('Habla con la Urraca')
end

local function nubeCae(G, E)
  S.play('crumble', 0.9, 0.8); S.play('thud', 0.9, 0.7); G.shake = 14; G.flash = 0.2
  for _, e in ipairs(G.enemies) do
    if e.state ~= 'dead' and e.state ~= 'kneel' and e.x > ST0 - 500 and e.x < ST1 + 60 and abs(e.y + e.h - SY) < 400 then
      if e == C.galan then e.guard = 0; e.state = 'stun'; e.t = -1.2
      else
        e.hp = e.hp - 2; e.guard = 0; e.flash = 0.14
        if e.hp <= 0 then G.slay(e, e.x > G.p.x and 1 or -1) else e.state = 'stun'; e.t = -0.9 end
      end
    end
  end
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  B.dress(G, {guard={'corchete', 'guard', 'corchete'}})
  if C.stage then H.scene(C.boss == 2 and 'esgrima' or 'corpus', 'fiesta')
  elseif pcx > 12400 then H.scene('emboscada', 'fiesta')
  else H.scene('taberna', 'fiesta') end
  if not C.stage and pcx < 9200 then H.posts(C, G, POSTS) end
  local u = C.urraca
  if C.stage and u.x < 9600 then H.put(u, 11980, SY, -1); H.put(C.autor, 9560, SY, 1) end
  if pcx > 12700 and u.x < 12400 then u.hidden = true end
  if pcx > 19100 and pcx < 21600 and u.x < 19000 then H.put(u, 20520, -40, -1) end
  if pcx > 21600 and u.x < 22000 then H.put(u, 23360, 560, -1); H.put(C.autor, 23450, 560, -1) end

  B.step(C, G, E, dt)
  -- el galán
  if C.boss == 1 then
    C.bossT = C.bossT - dt
    if C.bossT <= 0 and not E.line and not E.q[1] and not p.dead then
      C.boss = 2
      local e = G.addEnemy{x=12150, y=SY, kind='elite', sub='galan', skin='alumno3', hp=11, gmax=6, sc=1.04, nokill=true, minX=9300, maxX=ST1 - 40}
      e.state = 'chase'; e.alert = 0.8; e.cool = 1.6; e.hunt = true; C.galan = e
      E.say{{GA, '¡Ese papel era mío! Y mi espada es de verdad.'}, {M, 'Me alegro. La mía también.'}}
      E.setGoal('Vence al galán: párale la espada o llena el aplauso')
    end
  end
  -- el aplauso
  C.apT = max(0, C.apT - dt)
  if C.stage and (C.lance or C.boss == 2) then
    if C.boss == 2 then C.ap = min(1, C.ap + dt*0.025) end
    if C.ap >= 1 and not C.nube then C.nube = 0; C.ap = 0; S.play('fanfare', 0.35, 1.3); if E.once('nube') then E.say{{AU, '¡Ahora! ¡Soltad la nube!'}} end end
  end
  if C.nube then
    local was = C.nube
    C.nube = C.nube + dt
    if was < 0.7 and C.nube >= 0.7 then nubeCae(G, E) end
    if C.nube > 3 then C.nube = nil end
  end
end

---------------------------------------------------------------- autómata
C.free = {{2300, 2640, 235, 600}, {3150, 4320}, {4640, 5440}, {5980, 6900}, {10340, 11250, -500, 300}, {13600, 13940, 235, 600}, {14330, 15100}, {15440, 16700}, {17160, 18000}}
function C.bot(G, I)
  local p = G.p
  local cx, feet = p.x + p.w/2, p.y + p.h
  if C.boss == 2 and C.galan and C.galan.state ~= 'kneel' and not p.dead then
    if H.hunt(G, I, function(e) return e == C.galan end) then return true end
    return false
  end
  if C.boss == 1 then I.mx = 0; return true end
  if p.ground and p.support and p.support.name == 'tl3' and cx > 11600 or p.ground and p.support and p.support.name == 'ob2' and cx > 21460 then local n = false; for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and abs(e.x - p.x) < 200 and abs(e.y - p.y) < 60 then n = true end end; if not n then I.mx = 1; I.jump = false; return true end end
  if not p.ground and cx > 11700 and cx < 12000 and feet > -40 then I.mx = cx < 11830 and 1 or (cx > 11850 and -1 or 0); I.jump = false; return true end
  if not p.ground and cx > 21520 and cx < 21800 and feet > -40 then I.mx = cx < 21625 and 1 or (cx > 21645 and -1 or 0); I.jump = false; return true end
  return B.bot(C, G, I)
end

---------------------------------------------------------------- dibujo propio
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end
function C.back(G, E, t, A)
  P.back(G)
  local T, v = K.tb, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function D(name, x, y, w, h, m) if on(x - 400, x + 400) then T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.85) end end
  if on(0, 2600) then T.backdrop('fondo_calle', 0, 2600, -60, 660, 0.66, 130) end
  D('barrier', 960, 564, nil, 62); D('crowd', 420, 564, nil, 112, 0.7); D('flowers', 1980, 564, nil, 74)
  -- el vestuario
  if on(6400, 7050) then T.backdrop('fondo_calle', 6400, 7050, -60, 660, 0.66, 130) end
  if on(7000, 9120) then
    T.backdrop('fondo_obrador', 7010, 9120, -60, 700, 0.9)
    if v.y0 < -60 then K.fill('wood', 8900, -700, 220, 650, {0.16, 0.12, 0.1}, 1, 0, 0, 256) end
    D('canvases', 7240, 564, 150); D('chest', 7470, 564, 110); D('curtain', 7650, 564, nil, 220, 0.8); D('armor', 8120, 564, nil, 150, 0.8); D('globe', 8480, 564, nil, 90); D('chest', 8650, 564, 110)
  end
  -- el corral: la galería del fondo, el tablado y el telar encima
  if on(9190, 12400) then
    T.backdrop('fondo_patiocarcel', 9200, 12400, -80, 760, 0.9)
    lg.setColor(0.05, 0.03, 0.04, 0.55); lg.rectangle('fill', max(9200, v.x0), v.y0, min(12400, v.x1) - max(9200, v.x0), max(0, 40 - v.y0))
    for x = 9300, 12200, 580 do if on(x - 200, x + 200) then K.banner(x, -20, 130, 330, 'cloth1', x) end end
    D('canopy', 10900, 564, nil, 190); D('altar', 10400, 564, nil, 104); D('giant', 11500, 564, nil, 210); D('chair', 11180, 564, nil, 110)
  end
  if on(12400, 13900) then T.backdrop('fondo_calle', 12400, 13900, -60, 660, 0.66, 130) end
  if on(17600, 20270) then T.backdrop('fondo_calle', 17600, 20270, -60, 660, 0.66, 130); D('stallA', 18100, 564, 190); D('crowd', 18500, 564, nil, 112, 0.7); D('stallB', 19560, 564, 190) end
  if on(20270, 23600) then T.backdrop('fondo_calle', 20270, 23600, -60, 660, 0.66, 130); D('cart', 23420, 566, 300, nil, 0.95); D('mules', 23130, 566, nil, 150, 0.9) end
end

function C.draw(G, E, t, A, x0, x1)
  P.draw(G, x0, x1)
  -- la nube de tramoya: una plataforma pintada que cae de golpe
  if x1 > 9200 and x0 < 12400 and C.stage then
    local k = C.nube and (C.nube < 0.7 and (C.nube/0.7)^2 or max(0, 1 - (C.nube - 0.7 - 0.6)/1.4)) or 0
    local cx = max(9900, min(12000, G.cam.x + G.W/2))
    local y = -330 + 760*min(1, k)
    for i = -1, 1 do K.ropeLine(cx + i*330, -700, cx + i*330, y - 40, 7, 0.9) end
    for i = 0, 13 do
      local a = (i*0.618) % 1
      lg.setColor(0.86 - 0.1*a, 0.84 - 0.1*a, 0.8, 1); lg.circle('fill', cx - 470 + i*72, y - 20 + 26*sin(i*1.7), 62 + 18*a)
    end
    lg.setColor(0.95, 0.93, 0.88); for i = 0, 11 do lg.circle('fill', cx - 420 + i*76, y - 46 + 18*sin(i*2.3), 44) end
    if C.nube and C.nube < 0.7 then lg.setColor(0, 0, 0, 0.35*k); lg.ellipse('fill', cx, SY + 2, 480, 12) end
  end
end
function C.drawFront(G, E, t, A, x0, x1)
  -- el público, a contraluz, en el patio
  if x1 > 9300 and x0 < 12300 and G.cam.y > -260 then
    local amp = C.apT > 0 and 10 or (C.stage and 3 or 0)
    for i = 0, 13 do
      local x = 9400 + i*215
      if x > x0 - 200 and x < x1 + 200 then K.tb.spr('crowd', x, 880 + amp*sin(t*9 + i*1.9), nil, 210, 0.5, 1, 0, 1, 0.3) end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
function C.overlay(G, E, t, A)
  if not (C.stage and (C.lance or C.boss == 2)) then return end
  local W = G.W
  local w, x, y = 300, W/2 - 150, C.boss == 2 and 158 or 84
  lg.setFont(A.fSmall)
  lg.setColor(0.05, 0.02, 0.08, 0.8); lg.printf('APLAUSO', x + 1, y - 23, w, 'center'); lg.setColor(1, 0.9, 0.7); lg.printf('APLAUSO', x, y - 25, w, 'center')
  lg.setColor(0.05, 0.02, 0.1, 0.8); lg.rectangle('fill', x - 3, y - 3, w + 6, 18, 5, 5)
  lg.setColor(0.95, 0.72 + 0.2*(C.apT*2), 0.28); lg.rectangle('fill', x, y, w*C.ap, 12, 3, 3)
  lg.setColor(1, 1, 1)
end
return C
