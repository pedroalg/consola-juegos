-- Capítulo 4: La tarasca. Guion, disparadores y sucesos sobre toledo.lua (ver escena.lua).
-- El dibujo: fachadas, forja y patio pintados con su decorado (C.back) y la tarasca, las sogas, los martinetes y las ruedas (C.draw).
-- Reglas del capítulo (Instrucciones del documento): Montiel no pregunta por la flota; Luján no nombra al marqués
-- y no muere; la plata ya ha salido hacia Sevilla; el alférez que manda los carros no tiene nombre todavía.
local S = require 'sfx'
local K = require 'kit'
local lg = love.graphics
local C = {}
local abs, min, max, sin, cos, floor, sqrt = math.abs, math.min, math.max, math.sin, math.cos, math.floor, math.sqrt

local M, U, LU, ES = 'MONTIEL', 'LA URRACA', 'LUJÁN', 'EL ESPADERO'
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c4_mairena', x=4715, y=140, name='Blas Mairena', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c4_tejedor', x=7170, y=250, name='Lope Tejedor', role='Furriel.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c4_ochando', x=14950, y=440, name='Simón Ochando', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c4_robledo', x=19980, y=460, name='Hernán Robledo', role='Sargento.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO CUARTO', title='La tarasca', place='Toledo, día del Corpus', goal='encontrar la plata',
      text='Lo que sabes: con las pagas de los muertos compran plata, y la guardan aquí. El libro te lo hizo llegar Inés, la hija del marqués que te negó la ayuda. No parece casualidad. Hoy es fiesta y la guardia registra a los forasteros.'}},
  },
  final = {
    say(M, '¿Dónde está la plata?'),
    say(LU, 'Salió anoche, en carros. Va a Sevilla.'),
    say(M, '¿Quién os paga, maestro?'),
    say(LU, 'El mismo que paga esta escuela.'),
    say(LU, 'Los carros los manda un alférez. Pregunta por ti.'),
    say(U, 'Pues a Sevilla.'),
    say(M, 'Por el camino real. Aún los alcanzamos.'),
    {snd={'bell', 0.8}, title='Capítulo 5', sub='El camino real'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == LU then return C.lujan end
  if who == ES then return C.espadero end
end

---------------------------------------------------------------- la tarasca
local TAR0, TAR1, TARV = 6640, 8900, 115      -- de dónde a dónde va el lomo, y a qué paso
local function tarasca(G)
  if C.tar and C.tar.G == G.L then return C.tar end
  local t = {G=G.L}
  for _, s in ipairs(G.L.solids) do if s.name == 'tar' then t.body = s elseif s.name == 'tarn' then t.neck = s end end
  for _, h in ipairs(G.L.hazards) do if h.jaw then t.jaw = h end end
  C.tar = t
  return t
end
local function tarReset(G)
  local t = tarasca(G)
  t.body.bx = TAR0; t.neck.bx = TAR0 + 470
  C.tarGo, C.tarEnd, C.board = false, false, 0
  for _, e in ipairs(G.enemies) do if e.rider and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
end

-- sitios donde la Urraca te espera
local POSTS = {{-3180, 560}, {-1180, 560}, {320, 560}, {2700, 560}, {6520, 560}, {9620, 560}, {12420, 640}, {13560, 720}, {16200, 720}, {18320, 720}, {20660, 720}}

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='guardia', x0=-3250, x1=-2800, y0=550, y1=570, say={{U, 'Registran a todos. Mejor por arriba.'}}},
  {id='argolla', x0=-2480, x1=-2300, y0=550, y1=570, fn=function(G, E)
    C.demo = {t=0}
    E.setGoal('Cruza el ojo roto del puente por la soga', {x=-1300, y=500}, 'Puente')
  end},
  {id='puerta', x0=-1340, x1=-1000, y0=550, y1=570, fn=function(G, E) E.setGoal('Entra en Toledo', {x=1300, y=500}, 'Puerta') end},
  {id='tejados', x0=1180, x1=1500, y0=550, y1=570, fn=function(G, E) E.setGoal('Cruza a los tejados por la soga', {x=2500, y=500}, 'Tejados') end},
  {id='toldos', x0=2460, x1=3000, y0=550, y1=570, fn=function(G, E)
    E.say{{U, '¡Ese toldo no aguanta!'}}
    E.setGoal('Cruza la calle por los toldos', {x=6000, y=500}, 'Plaza')
  end},
  {id='plaza', x0=6420, x1=6600, y0=550, y1=570, fn=function(G, E)
    E.say{{U, 'Sube al dragón. Nadie mira ahí.'}}
    E.setGoal('Cruza la plaza subido a la tarasca', {x=9560, y=500}, 'Bajada')
  end},
  {id='bajada', x0=9520, x1=9900, y0=550, y1=570, fn=function(G, E) E.setGoal('Baja hacia el río', {x=13400, y=660}, 'Forja') end},
  {id='rio', x0=16080, x1=16300, y0=710, y1=730, fn=function(G, E) E.say{{U, 'El río, por las sogas de la barca.'}} end},
  {id='forja', x0=13420, x1=13700, y0=710, y1=730, fn=function(G, E) E.setGoal('Busca la plata en la forja', {x=15500, y=660}, 'Cajas') end},
  {id='cajas', x0=15330, x1=15560, y0=710, y1=730, fn=function(G, E)
    E.q = {}; E.say{{ES, 'Aquí hubo cajas. Se las llevó el maestro Luján.'}}
    E.setGoal('Ve a la escuela de Luján', {x=20500, y=660}, 'Escuela')
  end},
  {id='examen', x0=20630, x1=21100, y0=710, y1=730, fn=function(G, E)
    E.q = {}; E.say{{LU, '¿Vienes a robarme o a examinarte?'}}
    E.setGoal('Primera lección: párale la espada y contesta')
  end},
}

---------------------------------------------------------------- sucesos
local LESSON = {
  'Primera lección: párale la espada y contesta',
  'Segunda lección: solo cede al golpe fuerte (mantén ESPADA y suelta)',
  'Tercera lección: no ve por la izquierda. Búscale la espalda',
}
C.on = {
  hook = function(G, E, h) if E.once('hook') then E.note('Te sueltas solo al subir por el otro lado. Con SALTO, antes', 4) end end,
  lesson = function(G, E, e, n)
    C.lesT = C.lesT or 0
    if C.lesT <= 0 then
      C.lesT = 5
      E.say{{LU, n == 1 and '¿Eso ha sido una parada o un ruego?' or (n == 2 and 'Más fuerte. No soy de cristal.' or 'De frente lo veo todo.')}}
    end
  end,
  lesson_up = function(G, E, e, n)
    S.play('check', 0.6, 0.9)
    E.q = {}; E.say{{LU, n == 2 and 'Bien parado. Ahora, con fuerza.' or 'Bien. Lo último: mi ojo malo.'}}
    E.setGoal(LESSON[n])
  end,
  down = function(G, E, e)
    G.flags.lujan_ok = true
    E.q = {}; E.say{{LU, 'Aprobado. Tarde, pero aprobado.'}}
    E.setGoal(nil)
    C.endT = 2.6
    if E.learn('treta_lujan') then C.tretaT = 1.4 end        -- el premio: la estocada larga, para siempre
  end,
  respawn = function(G, E, full) if G.p.x < 9400 then tarReset(G) end end,
  door = function(G, E) return true end,
}

---------------------------------------------------------------- vida del capítulo
function C.allNames(G, E, now)
  local p = G.p
  if p.maxhp < 6 then p.maxhp = 6; p.hp = 6 end
  if now then S.play('fanfare', 0.4, 1.2); E.note('Los cuatro nombres. Ganas una cruz más.', 5) end
end

function C.setup(G, E)
  G.night = false; E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', POSTS[1][1], POSTS[1][2], 'idle', 1); C.post = 1
  C.espadero = E.npc('guard', 15680, 720, 'idle', -1); C.espadero.skin = 'thug'      -- el espadero: mandil y pañuelo, la figura del matón sin arma
  C.lujan = nil
  for _, e in ipairs(G.enemies) do if e.sub == 'lujan' then C.lujan = e end end
  C.tar = nil; tarReset(G)
  C.endT, C.lesT = nil, 0
  E.setGoal('Cruza el puente', {x=-2400, y=500}, 'Puente')
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  C.lesT = max(0, (C.lesT or 0) - dt)
  -- música: la procesión en las calles, el ruido de la forja en la forja y la del duelo desde la puerta de la escuela
  local sc = pcx > 18790 and 'esgrima/' or ((pcx > 13400 and pcx < 16300) and 'corpus/forja' or 'corpus/fiesta')
  if S.on and S.scene ~= sc then
    S.setScene(sc:match('^(%a+)'), sc:match('/(%a+)$'))
    S.setMusic(true)
  end

  -- la Urraca aparece en el siguiente sitio cuando no la ves llegar
  local u = C.urraca
  local nx = POSTS[C.post + 1]
  if nx and not C.endT and not C.demo and pcx > nx[1] - 900 and abs(u.x - pcx) > 720 and abs(nx[1] - pcx) > 300 then
    C.post = C.post + 1
    u.x = nx[1] - u.w/2; u.y = nx[2] - u.h; u.face = pcx < nx[1] and -1 or 1
  end

  -- la primera soga: la Urraca cruza delante para enseñar cómo se hace (salta, se cuelga, se suelta al otro lado)
  local d = C.demo
  if d then
    d.t = d.t + dt
    local h = G.L.hooks[1]
    local x, y
    if d.t < 0.5 then x, y = -2330, 560
    elseif d.t < 1.0 then local k = (d.t-0.5)/0.5; x = -2330 + k*150; y = 560 - 190*sin(k*1.9)
    elseif d.t < 2.2 then local a = -0.62 + (d.t-1.0)/1.2*1.5; a = -0.62 + 1.5*(0.5 - 0.5*cos((d.t-1.0)/1.2*math.pi)); d.a = a; x = h.x + sin(a)*210; y = h.y + cos(a)*210 + 84
    elseif d.t < 3.1 then local k = (d.t-2.2)/0.9; x = h.x + 160 + k*460; y = 345 - 150*sin(k*1.2) + k*k*355; d.a = nil
    else C.demo = nil; x, y = -1440, 560; C.post = 2
      E.say{{U, '¿Ves? Salta a la soga y suéltate al otro lado.'}} end
    u.x = x - u.w/2; u.y = y - u.h; u.face = 1; u.vx, u.vy = 0, 0
    u.state = (d.t < 0.5 or not C.demo) and 'idle' or 'air'; u.ground = u.state == 'idle'
    d.x, d.y = x, y - u.h + 8
  end

  -- la tarasca echa a andar cuando te subes; el cuello sube y baja solo y la boca muerde a compás
  local t = tarasca(G)
  if not C.tarGo and (p.support == t.body or p.support == t.neck) then
    C.tarGo = true; S.play('gate', 0.5, 0.7)
    if E.once('tarasca') then E.note('La tarasca cruza la plaza. Cuidado con los ballesteros', 4) end
  end
  if C.tarGo and t.body.bx < TAR1 then
    t.body.bx = min(TAR1, t.body.bx + TARV*dt); t.neck.bx = t.body.bx + 470
    if t.body.bx >= TAR1 and not C.tarEnd then C.tarEnd = true; S.play('thud', 0.5, 0.8) end
    -- dos veces en el camino, saltan guardias al lomo desde los balcones
    for k, bx in ipairs{7300, 8150} do
      if t.body.bx >= bx and C.board < k then
        C.board = k
        for i = 0, 1 do
          local x = t.body.x + 60 + i*300
          local e = G.addEnemy{x=x, y=t.body.y, kind='guard', minX=t.body.x+10, maxX=t.body.x+t.body.w-40}
          e.y = e.y - 420; e.ground = false; e.vy = 200; e.state = 'chase'; e.alert = 0.8; e.cool = 0.9; e.rider = true
        end
        E.say{{U, '¡Saltan desde los balcones!'}}
      end
    end
  end
  local bite = (G.t % 2.6) > 2.05
  C.bite = bite
  t.jaw.x = t.neck.x + 96; t.jaw.y = bite and (t.neck.y + 26) or -9999        -- la boca pintada: delante y debajo de la frente
  -- el segundo nombre viaja sobre la cabeza del dragón
  local nm = C.names[2]
  nm.x = t.neck.x + 60; nm.y = t.neck.by - 170 - 50

  if C.tretaT then
    C.tretaT = C.tretaT - dt
    if C.tretaT <= 0 then C.tretaT = nil; S.play('fanfare', 0.4, 1.2); E.note('Luján te enseña la estocada larga: el golpe fuerte llega más lejos', 6) end
  end
  -- aprobado: la charla final, allí mismo
  if C.endT then
    C.endT = C.endT - dt
    if C.endT <= 0 and not E.line and not E.q[1] and p.ground then
      C.endT = nil
      local l = C.lujan
      u.hidden = false; u.state = 'idle'; u.ground = true; u.vx, u.vy = 0, 0
      u.x = (pcx < l.x and pcx - 110 or pcx + 110) - u.w/2; u.y = feet - u.h; u.face = pcx < l.x and 1 or -1
      p.face = pcx < l.x and 1 or -1; p.vx = 0
      E.play('final')
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
local GAPS = {{-2300, -1500}, {1500, 2450}, {10120, 12100}, {16300, 18200}}
local botHold, botT = 0, 0
function C.bot(G, I)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.dead then return false end
  if p.swing then I.mx = 1; I.jump = true; return true end
  if p.zip or p.bar or p.shim then return require('soltura').bot(G, I) end
  local t = tarasca(G)
  -- en la tarasca: quieto en el lomo hasta que llega, parando virotes
  if (p.support == t.body) and not C.tarEnd then
    I.mx = pcx < t.body.x + 200 and 1 or (pcx > t.body.x + 260 and -1 or 0); I.jump = false
    for _, b in ipairs(G.bolts) do
      if b.from == 'enemy' and abs(b.x-pcx) < 95 and abs(b.y-(p.y+40)) < 80 and (b.x-pcx)*b.vx < 0 then I.parryP = true end
    end
    local near
    for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and abs(e.x-p.x) < 150 and abs(e.y+e.h-feet) < 60 then near = e end end
    if near then return false end
    return true
  end
  -- argollas: saltar al borde, enganchar cerca de la cima del salto, y al soltarse estirar el vuelo
  for _, g in ipairs(GAPS) do
    if pcx > g[1] - 60 and pcx < g[2] and feet < 700 then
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
        if p.y + 6 > nextH.y + nextH.len - 10 and p.vy > 0 and p.jumps > 0 then I.jumpP = true end   -- se queda corto: doble salto
      elseif p.lastHook and p.vy > 200 then
        if p.jumps > 0 then I.jumpP = true elseif p.airDash and p.vy > 380 then I.dashP = true end
      end
      return true
    end
  end
  -- martinetes: esperar a que la maza acabe de caer
  for _, tr in ipairs(G.L.traps) do
    if tr.kind == 'hammer' and p.ground and tr.x - pcx > 20 and tr.x - pcx < 170 then
      local u = (G.t/tr.T + (tr.ph or 0)) % 1
      if not (u > 0.8 or u < 0.2) then I.mx = 0; I.jump = false; return true end
    end
  end
  -- Luján
  local l = C.lujan
  if l and l.state ~= 'kneel' and abs(l.x - p.x) < 330 and abs(l.y + l.h - feet) < 60 then
    local n = l.hp > 10 and 1 or (l.hp > 5 and 2 or 3)
    if VERBOSE and floor(G.t*120) % 360 == 0 then print('LU', floor(G.t), l.hp, l.state, p.hp, floor(l.x-p.x), l.guard) end
    local d = l.x + l.w/2 - pcx
    local dir = d > 0 and 1 or -1
    if l.state == 'windup' and l.wind and l.t > l.wind - 0.1 and not l.feint and abs(d) < 150 then I.parryP = true; I.mx = 0; botHold = 0; return true end
    if n == 1 then return false end
    if n == 2 then
      -- tras pararle, cargar el golpe fuerte y soltarlo
      if l.state == 'stun' and abs(d) < 110 then
        p.face = dir; I.mx = 0
        botHold = botHold + 1/120
        if botHold < 0.62 then I.atk = true else botHold = 0 end
        return true
      end
      botHold = 0
      I.mx = abs(d) > 95 and dir or 0
      return true
    end
    -- tercera: aturdido, pasar a su espalda de una carrera y herir
    if l.state == 'stun' then
      if dir == l.face then
        I.mx = dir
        botT = botT - 1/120
        if abs(d) < 90 and botT <= 0 then p.face = dir; I.atkP = true; botT = 0.16 end
      else
        I.mx = dir
        if abs(d) < 140 and p.dashT <= 0 then I.dashP = true end
      end
      return true
    end
    I.mx = abs(d) > 95 and dir or 0
    return true
  end
  return false
end

---------------------------------------------------------------- dibujo propio del capítulo
-- Las maromas de las que cuelgan las sogas: {x del poste, suelo} a cada lado y las argollas que lleva cada una
local LINES = {
  {a={-2335, 560}, b={-1465, 560}, hooks={1}},
  {a={1465, 560}, b={2485, 560}, hooks={2}},
  {a={10085, 560}, b={12135, 640}, hooks={3, 4, 5}},
  {a={16265, 720}, b={18235, 720}, hooks={6, 7, 8}},
  {a={4130}, b={4670}, hooks={9}},                           -- sobre los toldos: va de fachada a fachada
}
local WOOD = {0.36, 0.25, 0.16}

-- Detrás de los personajes: fachadas, forja y patio pintados, la procesión y el decorado de cada sitio
function C.back(G, E, t, A)
  local T = K.tb
  local v = K.view
  local function on(x0, x1) return x1 > v.x0 and x0 < v.x1 end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.85) end
  -- 2 y 3. la calle de los toldos y la plaza: fachadas con colgaduras, altares, vecinos y la procesión
  if on(2450, 10120) then
    T.backdrop('fondo_calle', 2450, 10120, 158, 640, 0.9)
    local y = 762
    P('thyme', 3180, y, 170); P('flowers', 3330, y, nil, 74); P('crowd', 3660, y, nil, 112, 0.8); P('altar', 4130, y, nil, 104)
    P('thyme', 4420, y, 170); P('barrier', 4720, y, nil, 62); P('crowd', 5020, y, nil, 112, 0.8); P('flowers', 5250, y, nil, 74)
    P('thyme', 5560, y, 170); P('flowers', 5830, y, nil, 74)
    P('giant', 6790, y, nil, 210); P('crowd', 7060, y, nil, 112, 0.8); P('barrier', 7290, y, nil, 62); P('thyme', 7480, y, 170)
    P('drummers', 7700, y, nil, 112); P('crucifer', 7930, y, nil, 150); P('acolytes', 8100, y, nil, 118); P('canopy', 8370, y, nil, 190)
    P('thyme', 8600, y, 170); P('crowd', 8800, y, nil, 112, 0.8); P('giant', 9050, y, nil, 210); P('altar', 9300, y, nil, 104)
  end
  -- 5. la forja: la nave tiznada, los yunques bajo los martinetes y las cajas vacías
  if on(13400, 16300) then
    local x0, x1 = max(13400, v.x0), min(16300, v.x1)
    K.fill('wood', x0, v.y0 - 60, x1 - x0, 180 - (v.y0 - 60), {0.13, 0.1, 0.09}, 1, 0, 0, 512)
    T.backdrop('fondo_forja', 13400, 16300, 160, 700, 0.92)
    local y = 722
    P('quench', 13610, y, nil, 84); P('bellows', 13960, y, 120); P('blades', 14400, y, nil, 118); P('coal', 14790, y, nil, 66)
    P('bars', 15110, y, 120); P('tools', 15470, 520, 110, nil, 0.8); P('crates3', 15440, y, nil, 122, 0.95); P('crate1', 15570, y, 124, nil, 0.95)
    P('coal', 15850, y, nil, 66)
    for _, tr in ipairs(G.L.traps) do if tr.kind == 'hammer' then P('anvil', tr.x, y, 124, 46, 0.8) end end
    for _, x in ipairs{13560, 14520, 15360, 15900} do T.spr('hlamp', x, 330, nil, 96, 0.5, 0, 0, 1, 1) end
    -- los hastiales: la forja es un edificio, y se entra y se sale por un portón bajo su muro de piedra
    for _, ex in ipairs{13400, 16300} do
      if on(ex - 90, ex + 90) then
        K.wall(ex - 70, -400, 140, 944, 'stone', 7); K.shadeDown(ex - 70, -400, 140, 944)
        K.fill('wood', ex - 84, 540, 168, 26, WOOD, 0.8, ex - 84, 540, 256)
        lg.setColor(0, 0, 0, 0.4); lg.rectangle('fill', ex - 84, 562, 168, 5)
        K.cornice(ex - 70, 534, 140)
      end
    end
  end
  -- 6 y 7. el patio de la escuela
  if on(18810, 21900) then
    T.backdrop('fondo_patio', 18810, 21900, 163, 640, 0.95)
    local y = 722
    P('orange', 18960, y, nil, 150); P('tbench', 19140, y, 150); P('pwell', 19380, y, nil, 150); P('broom', 19545, y, nil, 110)
    P('panoply', 19980, 452, nil, 120, 0.9); P('dummy', 20190, y, nil, 132); P('swords', 20400, y, nil, 96); P('orange', 20640, y, nil, 150)
    P('jugs', 20800, y, 100); P('target', 20960, y, nil, 126); P('lectern', 21560, y, nil, 120); P('orange', 21660, y, nil, 150)
    for _, x in ipairs{19800, 21120, 21400} do T.spr('pennon', x, 300, nil, 130, 0.5, 0, 0, 1, 0.9) end
  end
  -- las maromas: postes a cada orilla y la soga gruesa de la que cuelga cada argolla
  for _, ln in ipairs(LINES) do
    if on(ln.a[1] - 40, ln.b[1] + 40) then
      local hy = G.L.hooks[ln.hooks[1]].y
      local px, py = ln.a[1], hy - 46
      for _, q in ipairs{ln.a, ln.b} do
        if q[2] then K.fill('wood', q[1] - 9, py - 26, 18, q[2] - py + 26, WOOD, 0.95, q[1] - 9, 0, 256); lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', q[1] + 4, py - 26, 5, q[2] - py + 26) end
      end
      for _, k in ipairs(ln.hooks) do
        local h = G.L.hooks[k]
        K.ropeLine(px, py, h.x, h.y - 20, 9, 0.85); px, py = h.x, h.y - 20
      end
      K.ropeLine(px, py, ln.b[1], hy - 46, 9, 0.85)
    end
  end
end

-- pieza de la lámina partida en dos alturas (el cuello de la tarasca: la cabeza va entera y el cuello se estira)
local QN = {}
local function neckQuads(name)
  if QN[name] then return QN[name] end
  local b = K.box[name]
  local iw, ih = K.img[name]:getDimensions()
  QN[name] = {head=lg.newQuad(b[1], b[2], b[3], b[4]*0.55, iw, ih), col=lg.newQuad(b[1], b[2] + b[4]*0.55, b[3], b[4]*0.45, iw, ih)}
  return QN[name]
end

function C.draw(G, E, t, A, x0, x1)
  local T = K.tb
  local p = G.p
  local function on(x, m) return x > x0 - (m or 300) and x < x1 + (m or 300) end
  -- argollas con su soga colgando: la que lleva a Montiel (o a la Urraca en la demostración) va tensa hasta sus manos
  if K.box and K.box.ring then
    local b = K.box.ring
    if not C.ringQ then local iw, ih = K.img.ring:getDimensions(); C.ringQ = lg.newQuad(b[1] + b[3]*0.34, b[2] + b[4]*0.38, b[3]*0.66, b[4]*0.62, iw, ih) end
    for i, h in ipairs(G.L.hooks) do
      if on(h.x, 500) then
        local ex, ey = h.x + sin(t*1.3 + i)*9, h.y + h.len
        local taut = p.swing and p.swing.hook == h
        if taut then ex, ey = p.x + p.w/2, p.y + 8
        elseif i == 1 and C.demo and C.demo.a then ex, ey = C.demo.x, C.demo.y; taut = true end
        K.ropeLine(h.x, h.y + 12, ex, ey, 7, 1)
        if not taut then K.ropeLine(ex, ey - 4, ex, ey + 16, 13, 0.9) end                       -- el nudo del cabo
        lg.setColor(1, 1, 1); lg.draw(K.img.ring, C.ringQ, h.x, h.y, 0, 0.36, 0.36, b[3]*0.66*0.52, b[4]*0.62*0.5)
      end
    end
  end
  -- la tarasca: el cuello (se estira al subir la cabeza), el cuerpo con su carro y la cabeza, que abre la boca al morder
  local tr = tarasca(G)
  local b, n = tr.body, tr.neck
  if on(b.x, 900) and K.box and K.box.tbody then
    local bb = K.box.tbody
    local SX, SY, NS = 0.58, 0.474, 0.7
    local name = C.bite and 'tneckO' or 'tneckC'
    local bn, q = K.box[name], neckQuads(name)
    local hx, hy = n.x + 60 - 0.77*bn[3]*NS, n.y - 40*NS
    local yc = hy + 0.55*bn[4]*NS
    lg.setColor(1, 1, 1)
    lg.draw(K.img[name], q.col, hx, yc - 1, 0, NS, max(0.1, (b.y + 124 - yc)/(0.45*bn[4])))
    lg.draw(K.img.tbody, K.oq.tbody, b.x + 210 - 832*SX, b.y - 59*SY, 0, SX, SY)
    lg.draw(K.img[name], q.head, hx, hy, 0, NS, NS)
  end
  -- ruedas de afilar: la piedra gira en su banco y suelta chispas
  for _, h in ipairs(G.L.hazards) do
    if h.wheel and on(h.x) then
      local cx, cy = h.x + h.w/2, h.y + h.h/2
      T.spr('trestle', cx, h.y + h.h + 2, 92, 46, 0.5, 1, 0, 1, 0.9)
      T.spr('grind', cx, cy, 66, 66, 0.5, 0.5, t*9, 1, 1)
      T.spr('spark', cx + 22, cy - 10, 54, nil, 0.05, 0.9, sin(t*31)*0.12, 0.55 + 0.45*sin(t*47), 1)
    end
  end
  -- martinetes: la maza de hierro en su mango, que sube despacio y cae de golpe
  for _, tr2 in ipairs(G.L.traps) do
    if tr2.kind == 'hammer' and on(tr2.x) then
      local y = tr2.y + (tr2.hy or 0)
      local top = min(tr2.y - 420, y - 600)
      K.fill('wood', tr2.x - 14, top, 28, y - 150 - top, WOOD, 0.9, tr2.x - 14, y, 256)
      lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', tr2.x + 6, top, 8, y - 150 - top)
      T.spr('mace', tr2.x, y, tr2.w + 14, nil, 0.5, 1, 0, 1, 1)
    end
  end
  lg.setLineWidth(1); lg.setColor(1, 1, 1)
end

return C
