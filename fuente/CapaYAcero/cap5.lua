-- Capítulo 5: El camino real. Guion, disparadores y sucesos sobre camino.lua (ver escena.lua).
-- El dibujo: encinar, peñas, puente y venta pintados (C.back) y los carros, las ramas, las ruedas y las sogas (C.draw).
-- Reglas del capítulo: la plata no se alcanza (llega a Sevilla en el capítulo 6); el alférez de los carros sigue sin nombre;
-- la Serrana no muere: vencida, cede el paso y dos mulas. Bracamonte viene detrás y solo se le ve de lejos, al final.
local S = require 'sfx'
local K = require 'kit'
local V = require 'voces'
local lg = love.graphics
local C = {}
local abs, min, max, sin, cos, floor = math.abs, math.min, math.max, math.sin, math.cos, math.floor

local M, U, SE = 'MONTIEL', 'LA URRACA', 'LA SERRANA'
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c5_barrientos', x=-1685, y=430, name='Tomás Barrientos', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c5_arce', x=3200, y=400, name='Julián Arce', role='Tambor.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c5_quiros', x=10485, y=600, name='Andrés Quirós', role='Cabo.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c5_lizana', x=13155, y=360, name='Mateo Lizana', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO QUINTO', title='El camino real', place='Sierra Morena, julio', goal='alcanzar los carros de la plata',
      text='Lo que sabes: la plata va en carros hacia Sevilla y os lleva un día de ventaja. La manda un alférez que pregunta por ti. En la sierra manda una bandolera, la Serrana. Detrás, cada vez más cerca, viene el alguacil Bracamonte.'}},
  },
  final = {
    say(SE, 'Basta. Peleas limpio. Pasa.'),
    say(M, '¿Han pasado unos carros con escolta?'),
    say(SE, 'Ayer. Pagaron el paso con vellón. Moneda mala.'),
    say(SE, 'A mi padre lo ahorcaron por una deuda en moneda así.'),
    say(SE, 'Llevaos dos mulas. Por la sierra les ganáis medio día.'),
    say(U, 'Capitán, antorchas detrás. Es Bracamonte.'),
    {snd={'bell', 0.8}, title='Capítulo 6', sub='El Arenal'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == SE then return C.serrana end
end

---------------------------------------------------------------- los carros
local CAR0, CARD, CARV = {-100, 300, 700}, 4100, 120       -- dónde empieza cada carro, cuánto andan y a qué paso
local BRANCH = {1400, 2100, 2800, 3600, 4300}               -- ramas bajas sobre el camino
local BOARD = {500, 1400, 2400, 3300}                             -- a qué altura del viaje saltan bandoleros a los carros
local function carts(G)
  if C.cars and C.cars.G == G.L then return C.cars end
  local t = {G=G.L}
  for _, s in ipairs(G.L.solids) do local n = s.name and s.name:match('^car(%d)$'); if n then t[tonumber(n)] = s end end
  C.cars = t
  return t
end
local function carReset(G)
  local cs = carts(G)
  for i = 1, 3 do cs[i].bx = CAR0[i] end
  C.off, C.carGo, C.carEnd, C.board = 0, false, false, 0
  C.gone = {}
  for _, e in ipairs(G.enemies) do if e.rider and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
end

-- dónde espera la Urraca
local POSTS = {{-4100, 720}, {-2440, 720}, {-560, 720}, {5700, 720}, {6760, 720}, {9150, 720}, {11350, 720}, {12350, 720}, {13620, 720}, {14520, 720}, {16320, 720}}

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='salida', x0=-4200, x1=-3950, y0=710, y1=730, say={{U, 'Nos llevan un día. Hay que correr.'}}},
  {id='pistola', x0=-3930, x1=-3750, y0=710, y1=730, say={{U, '¡Cuidado! Ese lleva pistola.'}}},
  {id='carros', x0=-940, x1=-600, y0=710, y1=730, fn=function(G, E)
    E.say{{U, 'Unos arrieros. Sube: en carro vamos más deprisa.'}}
    E.setGoal('Sube a los carros de los arrieros', {x=70, y=560}, 'Carros')
  end},
  {id='encinar', x0=5560, x1=5800, y0=710, y1=730, fn=function(G, E) E.setGoal('Cruza el encinar', {x=8900, y=660}, 'Puente') end},
  {id='ruedas', x0=6660, x1=6800, y0=710, y1=730, say={{U, '¡Sueltan ruedas cuesta abajo! ¡Salta!'}}},
  {id='puente', x0=8960, x1=9200, y0=710, y1=730, fn=function(G, E)
    E.say{{U, 'Han cortado el puente. La escolta no quiere que la sigan.'}}
    E.setGoal('Cruza el barranco por las sogas', {x=11300, y=660}, 'Barranco')
  end},
  {id='orilla', x0=11220, x1=11450, y0=710, y1=730, fn=function(G, E)
    E.say{{U, 'Soldados de la escolta. Los carros están cerca.'}}
    E.setGoal('Llega a la venta', {x=12250, y=660}, 'Venta')
  end},
  {id='venta', x0=12260, x1=12500, y0=710, y1=730, fn=function(G, E)
    E.say{{U, 'Los carros ya no están. Y esta gente no es de la escolta.'}}
    E.setGoal('Cruza el patio de la venta', {x=16200, y=660}, 'Patio')
  end},
  {id='serrana', x0=16260, x1=16600, y0=710, y1=730, fn=function(G, E)
    E.q = {}; E.say{{SE, 'Yo no robo caminos. Los cobro.'}, {M, 'No llevo plata.'}, {SE, 'Entonces pagas con la espada.'}}
    E.setGoal('Vence a la Serrana: tras sus dos tiros, recarga')
    C.duel = true; C.sT = 2.5
  end},
}

---------------------------------------------------------------- sucesos
C.on = {
  tiro = function(G, E, e)
    if e ~= C.serrana then return end
    -- la Serrana lleva dos pistolas: segundo tiro enseguida, y después recarga (ahí se la hiere)
    C.shots = (C.shots or 0) + 1
    if C.shots < 2 then e.shot = false; e.t = 0.35
    else
      e.state = 'stun'; e.t = -0.9; e.guard = 0; e.shout = 'Recargo…'; e.shoutT = 1.2; V.text(e.shout, nil, 0.9)
      if E.once('recarga') then E.note('Está recargando: ahora', 3) end
    end
  end,
  lesson = function(G, E, e)
    if (C.lesT or 0) <= 0 then C.lesT = 5; E.note('La Serrana lo para todo: hiérela cuando recarga, o tras pararle la espada', 4) end
  end,
  down = function(G, E, e)
    G.flags.serrana_ok = true
    E.q = {}; E.setGoal(nil)
    C.duel = false; C.endT = 1.6
  end,
  respawn = function(G, E, full)
    if G.p.x < 5600 then carReset(G) end
    C.wheels = {}; C.wheelT = 0
    C.duel, C.called = false, false; E.seen.serrana = nil
    for _, e in ipairs(G.enemies) do if e.rider and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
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
  G.night = false; G.dusk = 0; E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', POSTS[1][1], POSTS[1][2], 'idle', 1); C.post = 1
  C.serrana = nil
  for _, e in ipairs(G.enemies) do if e.sub == 'serrana' then C.serrana = e end end
  C.cars = nil; carReset(G)
  C.wheels, C.wheelT = {}, 0
  C.endT, C.duel, C.sT, C.shots, C.called = nil, false, 0, 0, false
  E.setGoal('Sigue el camino real', {x=-1000, y=660}, 'Camino')
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  local cs = carts(G)
  local u = C.urraca
  C.lesT = max(0, (C.lesT or 0) - dt)
  -- música: la del camino hasta la venta (chicharras de día, grillos de noche) y la del duelo ante la Serrana
  local sc = (C.duel or pcx > 16250) and 'serrana/venta' or (pcx > 11200 and 'camino/venta' or 'camino/chicharras')
  if S.on and S.scene ~= sc then
    S.setScene(sc:match('^(%a+)'), sc:match('/(%a+)$'))
    S.setMusic(true)
  end
  G.dusk = max(0, min(1, (pcx - 9000)/2200))               -- anochece mientras cruzas el barranco

  -- los carros echan a andar cuando te subes
  local onCar = p.support == cs[1] or p.support == cs[2] or p.support == cs[3]
  if not C.carGo and onCar then
    C.carGo = true; S.play('gate', 0.5, 0.7)
    E.note('Los carros echan a andar. Ramas bajas: pártelas de un tajo o agáchate con ABAJO + CARRERA', 6)
    E.setGoal('Aguanta en los carros', {x=5450, y=660}, 'Encinar')
  end
  if C.carGo and not C.carEnd then
    C.off = min(CARD, C.off + CARV*dt)
    for i = 1, 3 do cs[i].bx = CAR0[i] + C.off end
    for k, at in ipairs(BOARD) do
      if C.off >= at and C.board < k then
        C.board = k
        for i = 2, 3 do
          local c = cs[i]
          local e = G.addEnemy{x=c.x + 170, y=c.y, kind='guard', sub='bandolero', minX=c.x+10, maxX=c.x+c.w-40}
          e.y = e.y - 420; e.ground = false; e.vy = 200; e.state = 'chase'; e.alert = 0.8; e.cool = 0.9; e.rider = true
        end
        if k == 1 then E.say{{U, '¡Saltan desde las peñas!'}} end
      end
    end
    if C.off >= CARD then
      C.carEnd = true; S.play('thud', 0.6, 0.7); G.shake = max(G.shake or 0, 8)
      E.say{{U, '¡Un tronco en el camino! Es una emboscada.'}}
      E.setGoal('Acaba con la emboscada', {x=5450, y=660}, 'Tronco')
      C.post = 3
    end
    -- la Urraca viaja en el primer carro
    u.x = cs[3].x + 270 - u.w/2; u.y = cs[3].y - u.h; u.face = -1; u.vx, u.vy = 0, 0; u.state = 'idle'; u.ground = true
  end

  if C.carEnd then for _, e in ipairs(G.enemies) do if e.zone == 'em' then e.hunt = true end end end   -- parado el convoy, la partida entera se echa encima
  -- ramas bajas: dan a quien va de pie en un carro; se parten de un tajo o se pasan en barrido
  for i, bx in ipairs(BRANCH) do
    if not C.gone[i] and abs(bx - pcx) < 200 then
      local a = p.atk
      if a and a.t/a.dur > 0.1 and a.t/a.dur < 0.65 and (bx - pcx)*p.face > -10 and (bx - pcx)*p.face < 150 and p.y < 560 and feet > 480 then
        C.gone[i] = true; S.play('crumble', 0.5, 1.5); G.hitstop = max(G.hitstop or 0, 0.04)
      elseif not p.dead and p.inv <= 0 and not p.low and p.x < bx + 20 and p.x + p.w > bx - 20 and p.y < 550 and feet > 492 then
        C.gone[i] = true; S.play('crumble', 0.5, 1.2); G.hurt(-1)
      end
    end
  end

  -- la cuesta: mientras la subes, sueltan ruedas de carro que hay que saltar
  if pcx > 6680 and pcx < 8150 and not p.dead then
    C.wheelT = C.wheelT - dt
    if C.wheelT <= 0 then C.wheelT = 2.3; C.wheels[#C.wheels+1] = {x=8300, a=0}; S.play('thud', 0.3, 1.3) end
  end
  for i = #C.wheels, 1, -1 do
    local w = C.wheels[i]
    w.x = w.x - 320*dt; w.a = w.a - 320*dt/30
    if not p.dead and p.inv <= 0 and abs(w.x - pcx) < 36 and feet > 672 then G.hurt(-1); if not p.dead then p.vy = -420 end end
    if w.x < 6560 then table.remove(C.wheels, i) end
  end

  -- la Urraca aparece en el siguiente sitio cuando no la ves llegar
  local nx = POSTS[C.post + 1]
  if nx and not C.endT and not (C.carGo and not C.carEnd) and (C.post >= 3 or pcx < -700) and pcx > nx[1] - 900 and abs(u.x - pcx) > 720 and abs(nx[1] - pcx) > 300 then
    C.post = C.post + 1
    u.x = nx[1] - u.w/2; u.y = nx[2] - u.h; u.face = pcx < nx[1] and -1 or 1
  end

  -- la Serrana: de cuando en cuando se aparta y tira de pistolas; dos tiros con aviso y después recarga
  local s = C.serrana
  if s and C.duel and s.state ~= 'kneel' then
    C.sT = C.sT - dt
    if s.state == 'chase' and C.sT <= 0 and abs(s.y + s.h - feet) < 80 and not p.dead then
      local dir = (pcx < s.x + s.w/2) and -1 or 1
      s.face = dir; s.shot = false; C.shots = 0; C.sT = 6; s.took = 0
      s.state = 'pistol'; s.t = 0; s.vx = -dir*460
      if E.once('dostiros') then E.note('Dos tiros seguidos: páralos o pásalos en barrido', 4) end
    end
  end

  -- a media pelea llama a los suyos
  if s and C.duel and not C.called and s.hp <= 6 and s.state ~= 'kneel' then
    C.called = true
    s.shout = '¡A mí, los míos!'; s.shoutT = 1.4; V.text(s.shout, nil, 0.9)
    for _, x in ipairs{16340, 17620} do
      local e = G.addEnemy{x=x, y=720, kind='guard', sub='bandolero', gmax=2, minX=16280, maxX=17680}
      e.state = 'chase'; e.alert = 0.8; e.cool = 1.2; e.rider = true
    end
  end

  -- vencida: la charla final, allí mismo
  if C.endT then
    C.endT = C.endT - dt
    if C.endT <= 0 and not E.line and not E.q[1] and p.ground then
      C.endT = nil
      u.hidden = false; u.state = 'idle'; u.ground = true; u.vx, u.vy = 0, 0
      u.x = (pcx < s.x and pcx - 110 or pcx + 110) - u.w/2; u.y = feet - u.h; u.face = pcx < s.x and 1 or -1
      p.face = pcx < s.x and 1 or -1; p.vx = 0
      E.play('final')
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.dead then return false end
  if p.swing then I.mx = 1; I.jump = true; return true end
  if p.bar or p.barLast or p.zip or p.shim then return require('soltura').bot(G, I) end
  local cs = carts(G)
  local function parry()
    for _, b in ipairs(G.bolts) do
      if b.from == 'enemy' and abs(b.x-pcx) < 95 and abs(b.y-(p.y+40)) < 80 and (b.x-pcx)*b.vx < 0 then I.parryP = true end
    end
  end
  -- subir al último carro
  if not C.carGo and pcx > -200 and pcx < 1200 and feet > 700 then
    local tx = cs[1].x + 170
    I.mx = abs(tx - pcx) > 30 and (tx > pcx and 1 or -1) or 0
    if abs(tx - pcx) < 60 and p.ground then I.jumpP = true end
    I.jump = true
    return true
  end
  -- en marcha: quieto en su carro, partiendo ramas y parando tiros
  local car
  for i = 1, 3 do if p.support == cs[i] then car = cs[i] end end
  if car and not C.carEnd then
    local mid = car.x + car.w/2
    I.mx = pcx < mid - 40 and 1 or (pcx > mid + 40 and -1 or 0); I.jump = false
    parry()
    for i, bx in ipairs(BRANCH) do
      if not C.gone[i] and bx - pcx > 20 and bx - pcx < 120 then p.face = 1; I.mx = 0; I.atkP = true end
    end
    for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and abs(e.x-p.x) < 150 and abs(e.y+e.h-feet) < 60 then return false end end
    return true
  end
  -- ruedas: saltarlas
  for _, w in ipairs(C.wheels) do
    if w.x - pcx > 30 and w.x - pcx < 150 and p.ground then I.jumpP = true; I.jump = true; I.mx = 1; return true end
    if abs(w.x - pcx) < 150 and not p.ground then I.jump = true; I.mx = 1; return true end
  end
  -- el barranco, de soga en soga
  if pcx > 9240 and pcx < 11200 and feet <= 721 then
    I.mx = 1; I.jump = true
    if p.ground then
      if p.support and pcx > p.support.x + p.support.w - 22 then I.jumpP = true end
      return true
    end
    local nextH
    for _, h in ipairs(G.L.hooks) do
      if h ~= p.lastHook and h.x > pcx + 20 and h.x - pcx < 520 then nextH = h end
    end
    if nextH then
      if p.y + 6 > nextH.y + nextH.len - 10 and p.vy > 0 and p.jumps > 0 then I.jumpP = true end
    elseif p.lastHook and p.vy > 200 then
      if p.jumps > 0 then I.jumpP = true elseif p.airDash and p.vy > 380 then I.dashP = true end
    end
    return true
  end
  -- la Serrana: parar los tiros, y a por ella mientras recarga
  local s = C.serrana
  if s and C.duel and s.state ~= 'kneel' then
    local d = s.x + s.w/2 - pcx
    if VERBOSE and floor(G.t*120) % 360 == 0 then print('SE', floor(G.t), s.hp, s.state, p.hp, floor(d)) end
    if s.state == 'pistol' then I.mx = 0; p.face = d > 0 and 1 or -1; parry(); return true end
  end
  return false
end

---------------------------------------------------------------- dibujo propio del capítulo
-- Detrás de los personajes: el encinar, las peñas, el puente cortado y la venta con su patio
function C.back(G, E, t, A)
  local T = K.tb
  local v = K.view
  local function on(a, b) return b > v.x0 - 200 and a < v.x1 + 200 end
  local function P(name, x, y, w, h, m, flip) if on(x - 300, x + 300) then T.spr(name, x, y, w and (flip and -w or w), h, 0.5, 1, 0, 1, m or 1) end end
  -- el encinar acompaña al camino hasta el barranco (la lámina se repite en espejo)
  local TW = 1740
  for k = 0, 8 do
    local x = -4680 + k*TW
    if x < 9200 and on(x, x + TW) then T.spr('encinar', x + TW/2, 726, (k % 2 == 0) and TW or -TW, 580, 0.5, 1, 0, 1, 0.92) end
  end
  if on(8800, 9500) then T.spr('oak', 9060, 726, 560, 560, 0.5, 1, 0, 1, 0.86) end
  P('milestone', -4020, 724, nil, 120); P('milestone', 8990, 724, nil, 120, 1, true); P('hay', -520, 724, nil, 96); P('trough', -760, 724, 150)
  -- donde un tronco corta el camino, un encinar viejo cierra el paso por arriba
  for _, s in ipairs(G.L.solids) do
    if s.oak and on(s.x - 300, s.x + 460) then T.spr('oak', s.x + 80, 726, 700, 690, 0.5, 1, 0, 1, 0.74) end
    if s.ledge and on(s.x - 100, s.x + 250) then T.spr('ledge', s.x + s.w/2 + 6, s.y - 22, s.w + 60, nil, 0.5, 0, 0, 1, 1) end
  end
  -- el puente cortado: los dos postes, cada uno con sus tablas colgando hacia el barranco, y la maroma de la que cuelgan las sogas
  if on(9000, 11500) then
    T.spr('bpost', 9255, 724, 300, 470, 0.3, 1, 0, 1, 1); T.spr('bpost', 11245, 724, -300, 470, 0.3, 1, 0, 1, 1)
    K.ropeLine(9230, 268, 11270, 268, 9, 0.9)
  end
  -- la venta: la fachada del patio, de la tapia de entrada a la puerta del fondo
  if on(12290, 17800) then
    T.backdrop('fondo_venta', 12290, 17800, 130, 610, 0.95)
    local y = 724
    P('hay', 12420, y, nil, 100); P('trough', 12910, y, 150); P('sacks2', 13720, y, nil, 96); P('saddle', 13960, y, nil, 110); P('hayrack', 14600, y, nil, 120)
    P('sacks2', 15700, y, nil, 96, 1, true); P('hay', 16480, y, nil, 100); P('campfire', 17000, y, nil, 120); P('saddle', 17520, y, nil, 110, 1, true)
  end
  P('campfire', 11420, 724, nil, 104)
end

function C.draw(G, E, t, A, x0, x1)
  local T = K.tb
  local p = G.p
  local function on(x, m) return x > x0 - (m or 300) and x < x1 + (m or 300) end
  -- sogas del barranco: cada una cuelga de su argolla en la maroma
  for i, h in ipairs(G.L.hooks) do
    if on(h.x, 500) then
      local ex, ey = h.x + sin(t*1.3 + i)*9, h.y + h.len
      local taut = p.swing and p.swing.hook == h
      if taut then ex, ey = p.x + p.w/2, p.y + 8 end
      K.ropeLine(h.x, h.y + 2, ex, ey, 7, 1)
      if not taut then K.ropeLine(ex, ey - 4, ex, ey + 16, 13, 0.9) end
      lg.setColor(0.2, 0.17, 0.14); lg.setLineWidth(4); lg.circle('line', h.x, h.y - 4, 9); lg.setLineWidth(1)
    end
  end
  -- lo que queda del tablero del puente
  for _, s in ipairs(G.L.solids) do
    if (s.name == 'tabla1' or s.name == 'tabla2') and not s.gone and on(s.x, 400) then
      local ox, oy = 0, 0
      if s.ct then ox = sin(t*70)*2.2; oy = (0.5 - s.ct)*10 end
      T.spr('deck', s.x + s.w/2 + ox, s.y - 26 + oy, s.w + 70, nil, 0.5, 0, 0, 1, 1)
    elseif s.name and s.name:sub(1, 6) == 'carro_' and on(s.x, 500) then
      T.spr('wagon', s.x - 14, s.y - 5, 330, nil, 0, 0, 0, 1, 1)                       -- galeras paradas en el patio: se pisa la lona
    end
  end
  -- los carros de los arrieros, enganchados en reata, y las mulas delante del primero
  local cs = carts(G)
  local a = (C.off or 0)/17
  if on(cs[3].x + 500, 700) then T.spr('mules', cs[3].x + cs[3].w + 62 + sin(a*0.5)*2, 726, 300, nil, 0, 1, 0, 1, 1) end
  for i = 1, 3 do
    local c = cs[i]
    if on(c.x, 700) then
      T.spr('cart', c.x - 12, c.y - 5, 440, nil, 0, 0, 0, 1, 1)
      for _, k in ipairs{0.215, 0.66} do T.spr('wheel', c.x - 12 + 440*k, 708, 40, 40, 0.5, 0.5, a, 1, 0.9) end
    end
  end
  -- ramas bajas sobre el camino (o su muñón, ya partidas)
  for i, bx in ipairs(BRANCH) do
    if on(bx, 500) then
      if C.gone and C.gone[i] then T.spr('stump', bx + 60, 250, 170, nil, 0, 0, 0, 1, 1)
      else T.spr('branch', bx - 62, 556, 330, nil, 0, 1, sin(t*1.7 + i)*0.02, 1, 1) end
    end
  end
  -- ruedas cuesta abajo
  for _, w in ipairs(C.wheels or {}) do T.spr('wheel', w.x, 690, 62, 62, 0.5, 0.5, w.a, 1, 1) end
  lg.setLineWidth(1); lg.setColor(1, 1, 1)
end

return C
