-- Capítulo 1: Los tejados de Madrid. Guion, disparadores y sucesos sobre el nivel1 (ver escena.lua).
-- Solo datos y pequeñas funciones: lo que se dice, dónde y cuándo.
local S = require 'sfx'
local C = {}
local abs, min, max, sin, cos, floor = math.abs, math.min, math.max, math.sin, math.cos, math.floor

local M, CE, U, I, B = 'MONTIEL', 'CERRILLO', 'LA URRACA', 'IBARRA', 'BRACAMONTE'
local function off(who, txt) return {who=who, txt=txt, off=true} end
local function say(who, txt) return {who=who, txt=txt} end
local function note(txt) return {txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c1_cuellar', x=3130, y=-6, name='Antón de Cuéllar', role='Atambor. Quince años.',
   txt='Tocaba a retirada mejor que nadie, porque era el toque que más le gustaba. Su madre vende castañas en la Puerta de Guadalajara y todavía pregunta por la paga.'},
  {id='c1_machuca', x=11005, y=-575, name='Pero Machuca', role='Cocinero, que no sabía cocinar.',
   txt='Quemaba hasta el agua. Nadie se quejó dos veces: repartía lo suyo cuando faltaba, y faltaba siempre.'},
  {id='c1_arteta', x=17480, y=-690, name='Martín Arteta', role='Piquero. Hermano de otro Arteta.',
   txt='Se alistó para vigilar a Juan, el pequeño. Juan se alistó para que Martín no fuera solo. Están los dos en la lista.'},
  {id='c1_leal', x=21940, y=14, name='Gaspar Leal', role='Mosquetero, que cantaba mal.',
   txt='Cantaba en las guardias para no dormirse, y no dejaba dormir a nadie. La última noche no cantó. Lo echamos de menos todos.'},
}

---------------------------------------------------------------- escenas
local function nightfall(G, E)
  -- tras la campana: de noche, en el tejado vecino, con la ronda detrás
  local p = G.p
  G.night = true
  p.x = 11352 - p.w/2; p.y = -380 - p.h; p.vx, p.vy = 0, 0; p.ground = true; p.face = 1
  p.hp = p.maxhp; G.rewN = G.rewMax; G.hist = {}
  for i, c in ipairs(G.L.checkpoints) do if c.x == 11390 then G.cp = max(G.cp, i) end end
  G.snapCamera()
  if C.ibarra then C.ibarra.state = 'dead' end
  E.flag('La villa está despierta', 3)
end

-- Solo tres escenas paran el juego: la apertura, la campana y el final. Todo lo demás se dice mientras se juega.
C.scenes = {
  intro = {
    {img='caida'}, {wait=1.2},
    off(CE, 'Aquí consta que os matasteis.'),
    off(M, 'Eso es más adelante. Y no fue así. Tachad.'),
    {ink=true},
    {img='celda'}, {title='Madrid, 21 de diciembre de 1628', sub='Cárcel de Corte'},
    say(CE, 'Lázaro Montiel, capitán. Muerto en noviembre de 1625. Un muerto no puede declarar.'),
    say(M, '¿Y puede estar preso? Escribid despacio, a ver si se dan cuenta.'),
    say(CE, 'Empezad por el principio.'),
    say(M, 'Jueves Santo. Al caer el sol. Un tal Nadie me pagaba cincuenta ducados por recoger un libro en el campanario de San Salvador.'),
    {img=false, fn=function(G, E) E.flag('Llega al campanario', 4) end},
  },

  contador = {
    say(I, '¿Os manda Nadie? Lleváis retraso.'),
    say(I, 'Tomad el libro. Son mil ciento cuarenta y tres muertos. Cobran el día uno. Son muy puntuales.'),
    say(I, 'Yo callé cuatro años. Se calla muy bien con un sueldo. Decidle a mi mujer... que no era por otra.'),
    {fn=function(G, E) if C.ibarra then C.ibarra.state = 'dead' end end},
    say('VOZ DE BRACAMONTE', '¡Cercad la iglesia! ¡Nadie sube, nadie baja!'),
    note('No hay salida. Queda la campana, que en Jueves Santo no se toca: toda la villa mirará.'),
    {prompt='Tira de la soga', n=3, each=function(G, E, n)
      if n < 3 then S.play('rope', 0.7, 0.8); G.shake = 6
      else S.play('bell', 1); G.shake = 16; G.flash = 0.7 end
    end},
    {img='caida'}, {wait=0.8},
    off(CE, 'Aquí consta que os matasteis.'),
    {prompt='Tacha', need='rew'},
    {ink=true},
    {img=false, fn=nightfall},
  },

  final = {
    {img='sacristia'}, {title='Sacristía de San Felipe'},
    say(U, '¿Un libro de cuentas? ¿Y por eso matan?'),
    say(M, 'Por eso, más que por nada.'),
    {paper={title='Santa Brígida', sub='Compañía del capitán Montiel', 'Cuarenta y tres nombres. Junto a cada uno, la palabra «cobrado».', 'Número 17. Nuño Salcedo, alférez. Recibí en Sevilla, a 2 de abril de 1628.', foot='Lázaro Montiel, capitán. Difunto. Cobrado.'}},
    say(M, 'Los enterré. A casi todos. Y los muertos no firman.'),
    say(U, 'Estáis muerto y cobráis. Ese oficio lo quiero yo.'),
    {img='gabinete'},
    say('EL MARQUÉS', '¿Ha sonado una campana? En Jueves Santo. ¿Quién habrá sido?'),
    say('INÉS', 'Nadie, padre.'),
    {img='negro', snd={'bell', 0.8}}, {title='Capítulo segundo', sub='La Sirena Tuerta'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

---------------------------------------------------------------- disparadores por lugar
local function zoneDead(G, z)
  for _, e in ipairs(G.enemies) do if e.zone == z and e.state ~= 'dead' then return false end end
  return true
end

C.triggers = {
  {id='corchete1', x0=1990, x1=2250, y0=470, y1=490, say={
    {'CORCHETE', '¡Alto a la ronda! Me mandan parar a un hombre con antifaz.'}, {M, 'Pues qué mala suerte habéis tenido.'}}},
  {id='casaalta', x0=3500, x1=3800, y0=150, y1=170, say={
    {'CORCHETE', '¡Este es el del antifaz!'}, {'OTRO CORCHETE', '¿Y si es otro? En Madrid, yo no apostaría.'}}},
  {id='urraca1', x0=8704, x1=8900, y0=370, y1=390, fn=function(G, E)
    E.walk(C.urraca, {{8790, 380}, {8935, 380}, {9110, 380, h=90}, {9335, 380}}, 400)
  end, say={
    {U, '¿Vos sois el de los cincuenta ducados? La bolsa os la guardo yo. Hay mucho ladrón.'}, {M, '...Bien hecho.'}}},
  {id='urraca2', x0=9120, air=true, fn=function(G, E)
    E.walk(C.urraca, {{C.urraca.x+14, 380}, {9335, 380}, {9495, 400, h=70}, {9695, 350, h=90}, {9895, 400, h=70}, {10135, 420, h=90}, {10270, 420}, {10330, 130, h=30}}, 410,
      function(n) n.hidden = true end)
    E.q = {}
    E.say{{U, '¡Pesan mucho los difuntos!'}}
  end},
  {id='bolsa', x0=10110, x1=10500, y0=410, y1=430, fn=function(G, E)
    if C.coin then C.coin.hidden = false end
    E.q = {}
    E.say{{U, 'Os dejo una moneda. Para una vela, por vuestra alma.'}}
  end},
  {id='contador', x0=11060, x1=11260, sup='p5', scene='contador'},
  {id='vecina', x0=11400, x1=12000, y0=-390, y1=-370, cond=function(G) return G.night end, say={
    {M, 'Me solté antes. Quería ver si estabais atento.', off=true},
    {'VECINA', '¿Se acaba el mundo?'}, {M, '¡Hoy no, señora!'}}},
  {id='cuantos', x0=12340, x1=12900, y0=-210, y1=-190, say={off=true,
    {CE, '¿Cuántos os seguían?'}, {M, 'Sesenta.'}, {CE, 'El parte dice once.'}, {M, 'Contaría los que volvieron.'}}},
  {id='vecinos1', x0=13960, x1=14800, y0=290, y1=310, fn=function(G, E) C.showT = G.t end, say={
    {'VIEJA DEL CANDIL', '¿Cuál es el bueno?'}, {'VECINO GORDO', 'El de la pluma. Los malos siempre van en grupo.'}}},
  {id='tregua', x0=15560, x1=15700, sup='r1', say={
    {U, 'El gordo de la torre no perdía las monedas. Las iba dejando, para que lo encontrarais.'},
    {U, 'En San Felipe hay una puerta que no cierra. No se lo digáis a nadie.'}, {M, 'Precisamente trabajo para él.'}}},
  {id='presentes', x0=17800, x1=18100, y0=-570, y1=-550, fn=function(G, E) E.q = {} end, say={
    {M, 'Presentes.', off=true}, {CE, 'Eso no lo habéis declarado.', off=true},
    {'CORCHETE', 'Date preso.'}, {M, '¿Acusado de qué?'}, {'CORCHETE', 'De... de huir.'}}},
  {id='mujer', x0=20090, x1=20600, y0=-50, y1=-30, say={
    {nil, 'Abajo, entre la gente, una mujer con manto no mira al Cristo. Mira al tejado.'}, {M, 'Así que Nadie lleva guantes.'}}},
  {id='desvan', x0=21040, x1=21200, y0=110, y1=130, say={
    {M, 'Buenas noches, caballeros. Tú no: tú estás muy bien tallado.'}, {'FIGURA', '¿Se me nota?'}, {M, 'Los de cedro no sudan.'}}},
  {id='bracamonte', x0=22750, x1=23000, y0=-110, y1=-90, say={
    {B, 'Hernán Bracamonte, alguacil de Casa y Corte. Entregad el libro y la espada. Por ese orden.'},
    {B, 'Entrad en el círculo. La destreza es una ciencia.'}}},
}

---------------------------------------------------------------- sucesos
local TACHAR = {
  {{CE, 'Aquí consta que caísteis.'}, {M, 'Pues conste mal.'}},
  {{CE, 'Os habéis vuelto a matar.'}, {M, 'Es la costumbre.'}},
  {{CE, 'El papel es caro.'}, {M, 'La vida también, y mirad lo que dura.'}},
  {{CE, '¿Os dio la flecha?'}, {M, 'Me rozó. En el orgullo.'}},
  {{CE, 'Tachado va. Otra vez.'}},
  {{CE, 'Decidme al menos cómo fue.'}, {M, 'Mejor.'}},
  {{CE, 'Llevo tres plumas gastadas.'}, {M, 'Yo, tres capas.'}},
  {{CE, 'Quisiera yo poder tachar así.'}},
}
local VOCES = {'Leal, Gaspar.', 'Arteta, Martín.', 'Arteta, Juan.', 'Machuca.', 'Cuéllar, señor.'}

local function inShow(G) local x = G.p.x; return C.showT and x > 13900 and x < 14920 and not zoneDead(G, 'a1') end
local function inWell(G) local p = G.p; return p.x > 17540 and p.x < 17790 and p.y < 40 and p.y > -660 end
local function inDuel(G) return G.p.x > 22640 end

C.on = {
  rewind = function(G, E)
    E.inkT = 0.9
    C.nTacha = (C.nTacha or 0) + 1
    if C.nTacha <= #TACHAR then E.q = {}; local l = TACHAR[C.nTacha]; l.off = true; E.say(l) end
  end,
  jump2 = function(G, E)
    if E.once('jump2') then E.say{off=true, {CE, '¿Dos veces? ¿En el aire?'}, {M, 'Escribid que salté bien.'}} end
  end,
  walljump = function(G, E)
    if inWell(G) then
      C.nVoz = (C.nVoz or 0) + 1
      if VOCES[C.nVoz] then E.q = {}; E.line = {who='UNA VOZ', txt=VOCES[C.nVoz], t=0, dur=1.3} end
    end
  end,
  parry = function(G, E)
    if inShow(G) and E.once('v_parry') then E.say('VIEJA DEL CANDIL', '¡Eso, con gracia!') end
  end,
  hurt = function(G, E)
    if inShow(G) and E.once('v_hurt') then E.say('NIÑO', 'Madre, el de la pluma pelea peor que tío Blas.') end
  end,
  guardbreak = function(G, E)
    if inShow(G) and E.once('v_break') then E.say('VECINO GORDO', '¡Vítor!') end
  end,
  turno = function(G, E) if E.once('turno') then E.say(B, 'A su turno.') end end,
  fase2 = function(G, E) E.q = {}; E.say(B, 'Dos ayudantes. Dieciséis reales al mes. Tirados.') end,
  bosshit = function(G, E, e)
    if e.phase == 2 and e.hp <= 7 and E.once('cap4') then E.say{{B, '¡Ángulo recto! ¡Capítulo cuarto!'}, {M, '¿Cómo acaba?'}, {B, '¡No lo desvelo!'}} end
  end,
  fase3 = function(G, E) E.q = {}; E.say{{nil, 'Montiel lo saca del círculo de un empujón. Bracamonte mira la raya de tiza bajo sus pies.'}, {B, 'Eso no viene.'}} end,
  tiro = function(G, E) E.q = {}; E.say(B, '¡En Jueves Santo! ¡Mirad lo que me hacéis hacer!') end,
  bossdown = function(G, E)
    E.q = {}
    E.say{{B, 'Hacedlo. Bracamonte no pide.'}, {M, 'Me basta con la puerta. Que no se os moje la pluma.'}, {B, 'Lázaro Montiel está muerto.'}, {M, 'Me lo dicen todos los jueves.'}}
  end,
  respawn = function(G, E, full)
    if full and G.L.checkpoints[G.cp].x >= 22700 and E.seen.bracamonte then E.say{off=true, {CE, '¿Os venció un alguacil?'}, {M, 'Tachadlo dos veces.'}} end
  end,
  door = function(G, E) return E.play('final') end,
}

---------------------------------------------------------------- vida del capítulo
function C.setup(G, E)
  C.nTacha, C.nVoz, C.showT, C.downT = 0, 0, nil, nil
  G.night = false; G.memo = 0
  C.urraca = E.npc('urraca', 8790, 380, 'sit', -1)
  C.urraca2 = E.npc('urraca', 15668, 260, 'sit', -1)
  C.ibarra = E.npc('ibarra', 11228, -380, 'slump', -1)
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
  -- vecinos de la corrala
  if C.showT and not E.seen.v_fin then
    if zoneDead(G, 'a1') and p.x > 13900 and p.x < 14920 then E.seen.v_fin = true; E.q = {}; E.say{{'VIEJA DEL CANDIL', '¿Sois el que ha tocado la campana? Llevaba yo todo el día echándola de menos.'}} end
    if G.t - C.showT > 60 and inShow(G) and E.once('v_tarde') then E.say('VIEJA DEL CANDIL', 'Hijo, que mañana hay oficios.') end
  end
  -- la memoria de la nieve, mientras sube el pozo
  G.memo = max(0, min(1, (G.memo or 0) + (inWell(G) and dt*1.5 or -dt*0.8)))
  -- Bracamonte da instrucciones mientras pelean los suyos
  if E.seen.bracamonte and inDuel(G) and not zoneDead(G, 'jefe') and not E.line and not E.q[1] and E.once('medida') then E.say(B, '¡Medida, Gómez, medida! ¡No, la otra!') end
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
