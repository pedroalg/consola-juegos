-- Capítulo 4: El corral de comedias. Guion, sucesos y dibujo propio sobre corral.lua. Pintado y con voces en la 2.74.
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
      text='Lo que sabes: la plata de tus muertos está en Toledo. Pero robaste en el Alcázar, y ahora la guardia registra todas las puertas de Madrid. Lo que buscas: una compañía de cómicos que sale hoy hacia Toledo, para el Corpus. Actúa en el corral de la calle del Príncipe, y la Urraca conoce al autor.'}},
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
    E.say{{U, 'Los cómicos actúan ahí dentro. Hay que hablar con el autor.'}, {M, '¿Y la guardia?'}, {U, 'En la puerta, mirando caras. Ábrete paso.'}}
    E.setGoal('Entra en el corral de comedias', {x=1780, y=500}, 'Corral')
  end},
  {id='zaguan', x0=1740, x1=2250, y0=550, y1=570, fn=function(G, E)
    E.say{{U, 'El patio está lleno. Por abajo no se pasa.'}, {U, 'Sube a las galerías. Los mosqueteros te mantean por dos cuartos.'}}
    E.setGoal('Sube a las galerías', {x=2700, y=170}, 'Galería')
  end},
  {id='tejados', x0=2620, x1=3200, y0=220, y1=240, fn=function(G, E) E.setGoal('Cruza las galerías hasta el tablado', {x=6100, y=170}, 'Tablado') end},
  {id='bajada', x0=5430, x1=5900, y0=220, y1=240, say={{U, 'El vestuario está detrás del tablado. Baja por la maroma del toldo.'}}},
  {id='autor', x0=7060, x1=7500, y0=550, y1=570, fn=function(G, E)
    E.say{{AU, '¡La guardia está registrando los baúles!'}, {U, 'Yo los distraigo. Tú sube a las tramoyas.'}}
    E.setGoal('Sube a las tramoyas, encima del tablado', {x=9000, y=-60}, 'Tramoyas')
  end},
  {id='telar', x0=9210, x1=9420, y0=-50, y1=-30, fn=function(G, E)
    E.say{{U, 'Cruza por las vigas y baja por el telón.'}, {M, '¿Y qué hay abajo?'}, {U, 'La función.'}}
    E.setGoal('Cruza las tramoyas hasta el telón', {x=11840, y=-60}, 'Telón')
  end},
  {id='tablas', x0=9260, x1=12250, y0=550, y1=570, fn=function(G, E)
    C.stage = true; E.q = {}
    E.say{{GU, '¡Ahí está! ¡En el tablado!'}, {AU, '¡Seguid! ¡Hay seiscientas personas mirando!'}}
    E.setGoal('Pelea y gánate al público')
    E.note('El aplauso sube con cada lance, y más si varías. Cuando se llena, cae la nube sobre los malos', 8)
    JOR.onWave = function(G, E, k) S.play('bell', 0.4, 1.3); if k > 1 then S.play('aplauso', 0.45) end; E.say(TXT[k]) end
    JOR.onEnd = function(G, E) C.boss = 1; C.bossT = 1.6 end
    JOR.delay = 2.2
    B.start(C, JOR)
  end},
  {id='huida', x0=12420, x1=12800, y0=550, y1=570, fn=function(G, E)
    C.stage = false; E.q = {}
    E.say{{U, '¡El carro sale por el portón de atrás! ¡Da la vuelta por los tejados!'}}
    E.setGoal('Alcanza el carro de los cómicos', {x=23350, y=500}, 'Carro')
  end},
  {id='publico', x0=17750, x1=18300, y0=550, y1=570, say={{PU, '¡Es el de la comedia! ¡Dejadle paso!'}}},
  {id='obra', x0=19280, x1=19800, y0=550, y1=570, fn=function(G, E)
    E.say{{U, '¡Por el cobertizo de las tramoyas! ¡Trepa!'}}
  end},
  {id='puerta', x0=21650, x1=22400, y0=550, y1=570, say={{GU, '¡Cerrad el portón! ¡Que no salga ningún carro!'}}},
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
      S.play('aplauso', 0.9)
      E.say{{GA, 'Me rindo... Pero que conste que yo lo hacía mejor.'}, {PU, '¡Bravo! ¡Bravo!'}, {U, 'Vienen más guardias. ¡Saluda y corre!'}}
      E.setGoal('Sal por detrás del tablado', {x=12500, y=500}, 'Salida')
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
  C.autor = E.npc('monk', 7380, 560, 'idle', -1); C.autor.skin = 'autor'
  C.pub = E.npc('monk', 11000, 905, 'idle', -1); C.pub.skin = 'thug'; C.pub.hidden = true
  C.lance, C.ap, C.apT, C.nube, C.boss, C.bossT, C.galan, C.stage, C.lastClap = nil, 0, 0, nil, nil, 0, nil, false, nil
  C.ending = nil
  -- el público (2.75): figuras del juego, a su escala y vivas, en vez de gente pintada en el fondo
  local SK = {'thug', 'pintor', 'preso', 'pregonero', 'ines', 'portero', 'alumno', 'alumno2', 'librea', 'monedero', 'preso2'}
  C.spect = {}
  local function gente(y, st, ...)
    for _, x in ipairs{...} do
      local n = E.npc('monk', x, y, st, (#C.spect % 2 == 0) and 1 or -1)
      n.skin = SK[(#C.spect*7 + math.floor(x/10)) % #SK + 1]; n.animT = (x*0.37) % 5; n.t = (x*0.13) % 7; n.spect = true
      C.spect[#C.spect + 1] = n
    end
  end
  gente(560, 'idle', 470, 545, 610, 830, 905, 1010)                                                  -- la cola de la calle
  gente(560, 'idle', 3350, 3430, 3560, 3650, 3840, 3930, 4830, 4910, 5060, 6160, 6250, 6500, 6590, 6760, 6850)   -- los mosqueteros del patio
  gente(230, 'sit', 2700, 3140, 4350, 5470, 5900)                                                    -- sentados en las galerías
  gente(560, 'idle', 18040, 18120, 18200, 18760, 18850, 19590, 19680)                                -- la salida de la función
  E.setGoal('Habla con la Urraca')
end

local function nubeCae(G, E)
  S.play('crumble', 0.9, 0.8); S.play('thud', 0.9, 0.7); S.play('aplauso', 0.8); G.shake = 14; G.flash = 0.2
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
  for _, n in ipairs(C.spect or {}) do                           -- el público jalea al que salta o pelea cerca
    local dx, dy = abs(n.x + 14 - pcx), abs(n.y + 90 - feet)
    local on = dx < 460 and dy < 480 and (not p.ground or p.atk ~= nil or (C.apT or 0) > 0)
    n.cheerHold = on and 0.9 or max(0, (n.cheerHold or 0) - dt)
    n.cheer = (n.cheer or 0) + ((n.cheerHold > 0 and 1 or 0) - (n.cheer or 0))*min(1, dt*(5 + (n.x % 3)))
  end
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
      local e = G.addEnemy{x=12150, y=SY, kind='elite', sub='galan', skin='galan', hp=11, gmax=6, sc=1.04, nokill=true, minX=9300, maxX=ST1 - 40}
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
-- galería de madera: el piso de tablas arriba y, debajo, las gradas llenas de gente
function K.solid.grada(s, i)
  K.tb.backdrop('fondo_gradas2', s.x, s.x + s.w, s.y + 6, 340, 0.9)
  lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', s.x, s.y + 6, 8, 340); lg.rectangle('fill', s.x + s.w - 8, s.y + 6, 8, 340)
  if not K.strip('jwalk', s.x - 6, s.y - 2, s.w + 12, 20, 1.05, s.x) then K.strip('plank', s.x - 6, s.y - 2, s.w + 12, 18, 1.05, s.x) end
end
-- tabique de madera (en vez del muro de palacio) y puerta con su dintel
function K.solid.cwall(s, i)
  local h = min(s.h, 1700)
  K.fill('wood', s.x, s.y, s.w, h, {0.36, 0.25, 0.17}, 1, s.x, s.y, 256)
  lg.setColor(0, 0, 0, 0.38); lg.rectangle('fill', s.x, s.y, 8, h); lg.rectangle('fill', s.x + s.w - 8, s.y, 8, h)
  lg.setColor(1, 0.85, 0.6, 0.1); lg.rectangle('fill', s.x + 8, s.y, 3, h)
  if s.y + s.h < 520 then K.strip('jbeam', s.x - 10, s.y + s.h - 24, s.w + 20, 28, 0.95, s.x) end
end
K.solid.carch = K.solid.cwall
-- suelo del corral: tablas en el zaguán y el vestuario, tierra apisonada en el patio
function K.solid.cpiso(s, i)
  local v = K.view
  local x0, x1 = max(s.x, v.x0 - 300), min(s.x + s.w, v.x1 + 300)
  if x1 <= x0 then return end
  if s.piso == 'tierra' then
    K.fill('rock', x0, s.y, x1 - x0, 900, {0.42, 0.33, 0.24}, 1, 0, 0, 256)
    lg.setColor(0.75, 0.6, 0.42, 0.5); lg.rectangle('fill', x0, s.y, x1 - x0, 5)
    lg.setColor(0, 0, 0, 0.25); lg.rectangle('fill', x0, s.y + 5, x1 - x0, 12)
  else
    K.fill('wood', x0, s.y + 20, x1 - x0, 900, {0.2, 0.14, 0.1}, 1, 0, 0, 256)
    K.strip('jwalk', x0, s.y - 3, x1 - x0, 26, 1, 0)
  end
end
function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function D(name, x, y, w, h, m, cy) if on(x - 500, x + 500) then T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.9) end end
  -- 1. la calle del Príncipe y el zaguán (el zaguán va primero: la calle lo tapa hasta la puerta)
  if on(1540, 2620) then
    K.fill('wood', 1540, -1100, 1080, 1000, {0.2, 0.15, 0.12}, 1, 0, 0, 256)
    T.backdrop('fondo_zaguan', 460, 2620, -112, 720, 0.92)
  end
  if on(0, 1560) then T.backdrop('fondo_corralfuera', 0, 1560, -112, 720, 0.95) end
  D('cartel', 1230, 564, nil, 150)
  D('cobrador', 1860, 564, 130); D('alojeria', 2090, 564, 210); D('banco', 2290, 564, 150, nil, 0.8)
  -- 2. el patio: la pared de enfrente, con sus aposentos, y los mosqueteros de pie
  if on(2600, 7010) then
    T.backdrop('fondo_patio2', 2600, 7010, -436, 1010, 0.8)
    if v.y0 < -436 then lg.setColor(0.16, 0.12, 0.1); lg.rectangle('fill', max(2600, v.x0), v.y0, min(7010, v.x1) - max(2600, v.x0), -436 - v.y0 + 2) end
    for _, s in ipairs{{2600, 3220}, {4300, 4720}, {5420, 6060}} do                -- la baranda de cada galería, por detrás de quien pasa
      if on(s[1], s[2]) then K.strip('jrail', s[1], 196, s[2] - s[1], 36, 0.75, s[1]) end
    end
  end
  -- 3. el vestuario
  if on(7000, 9120) then
    T.backdrop('fondo_vestuario', 7010, 9120, -92, 700, 0.92)
    K.fill('wood', 7010, -1100, 2200, 1012, {0.17, 0.13, 0.11}, 1, 0, 0, 256); K.fill('wood', 8820, -100, 390, 80, {0.17, 0.13, 0.11}, 1, 0, 0, 256)
    D('perchero', 7240, 564, nil, 168); D('baul', 7560, 564, 128); D('utileria', 7900, 564, 170); D('bastidor', 8140, 564, nil, 190, 0.85); D('dragon', 8520, 564, nil, 140); D('baul', 8700, 564, 120, nil, 0.8)
  end
  -- 4. el teatro: la fachada del fondo, con sus corredores y, arriba del todo, las tramoyas
  if on(9190, 12400) then
    lg.setColor(0.07, 0.05, 0.05); lg.rectangle('fill', 9200, -1000, 3200, 560)
    T.backdrop('fondo_tablado', 9200, 12400, -486, 1066, 0.92)
    for _, q in ipairs{{9720, -470, 190}, {10160, -480, 170}, {11020, -474, 200}, {11420, -480, 180}} do D('saco', q[1], q[2], nil, q[3], 0.85, 0) end
    D('sol', 10760, -470, nil, 190, 0.95, 0)
    D('bastidor', 9520, 564, nil, 210, 0.9); D('trono', 11560, 564, nil, 160); D('bastidor', 12080, 564, nil, 210, 0.9)
  end
  -- 5. el callejón, la calle a la salida y el corralón de los carros
  if on(12400, 13900) then T.backdrop('fondo_calle', 12400, 13900, -60, 660, 0.66, 130); D('baul', 12720, 564, 120); D('bastidor', 13020, 564, nil, 180, 0.8) end
  P.back(G)
  if on(17600, 20270) then
    T.backdrop('fondo_corralfuera', 17600, 20270, -112, 720, 0.9)
    D('alojeria', 18520, 564, 210); D('cartel', 19480, 564, nil, 150); 
  end
  if on(20270, 23600) then
    T.backdrop('fondo_corralon', 20270, 23600, -112, 720, 0.92, 170)
    D('baul', 22240, 564, 126); D('cart', 23420, 566, 300, nil, 0.95); D('mules', 23130, 566, nil, 150, 0.9)
  end
end

function C.draw(G, E, t, A, x0, x1)
  if x1 > 9200 and x0 < 12400 then                                -- el tablado: tablas a la vista y, debajo, el frente de madera
    K.fill('wood', 9200, 578, 3200, 400, {0.2, 0.14, 0.1}, 1, 0, 0, 256)
    if not K.strip('jwalk', 9200, 556, 3200, 26, 1, 0) then K.strip('plank', 9200, 556, 3200, 24, 1, 0) end
  end
  P.draw(G, x0, x1)
  -- la nube de tramoya: un bastidor pintado que cae de golpe
  if x1 > 9200 and x0 < 12400 and C.stage then
    local k = C.nube and (C.nube < 0.7 and (C.nube/0.7)^2 or max(0, 1 - (C.nube - 0.7 - 0.6)/1.4)) or 0
    local cx = max(9900, min(12000, G.cam.x + G.W/2))
    local y = -270 + 760*min(1, k)
    local w = 780
    local b = K.box and K.box.nube
    if b then
      local h = w*b[4]/b[3]
      for _, f in ipairs{0.255, 0.49, 0.725} do K.ropeLine(cx + (f - 0.5)*w, -760, cx + (f - 0.5)*w, y - h + 14, 7, 0.9) end
      K.tb.spr('nube', cx, y, w, nil, 0.5, 1, 0, 1, 1)
    end
    if C.nube and C.nube < 0.7 then lg.setColor(0, 0, 0, 0.35*k); lg.ellipse('fill', cx, SY + 2, 400, 12) end
  end
end
function C.drawFront(G, E, t, A, x0, x1)
  if x1 > 9200 and x0 < 12400 and G.cam.y > -260 then
    for x = 9420, 12300, 520 do                                   -- las candilejas, al borde del tablado
      if x > x0 - 200 and x < x1 + 200 then
        K.tb.spr('candilejas', x, 590, 170, nil, 0.5, 1, 0, 1, 1); glow(A, x, 560, 120, 0.22 + 0.04*sin(t*7 + x))
      end
    end
    -- el público, a contraluz, al pie del tablado: dos filas de cabezas a la escala del juego, que se mueven cada una a su aire
    local amp = C.apT > 0 and 9 or (C.stage and 3 or 1.5)
    for row = 0, 1 do
      for i = 0, 26 do
        local x = 9260 + i*122 + row*61
        if x > x0 - 200 and x < x1 + 200 then
          K.tb.spr('mosqueteros', x, 716 + row*22 + amp*sin(t*(5 + (i*7 + row*3) % 4) + i*1.9), (i % 2 == 0) and nil or nil, 150 + ((i*5 + row) % 3)*8, 0.5, 1, 0, 1, 0.3 + row*0.12)
        end
      end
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
