-- Capítulo 4: La tarasca. Guion, disparadores y sucesos sobre toledo.lua (ver escena.lua). BORRADOR EN GRIS:
-- la tarasca, las argollas, los martinetes y las ruedas se dibujan aquí con trazos provisionales hasta que se pinten.
-- Reglas del capítulo (Instrucciones del documento): Montiel no pregunta por la flota; Luján no nombra al marqués
-- y no muere; la plata ya ha salido hacia Sevilla; el alférez que manda los carros no tiene nombre todavía.
local S = require 'sfx'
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
    {brief={chapter='CAPÍTULO CUARTO', title='La tarasca', goal='encuentra la plata',
      text='Toledo, 22 de junio, día del Corpus. El libro dice que aquí se guarda la plata. Toda la ciudad está en la calle, y la guardia registra a los forasteros. La Urraca va delante y te deja sogas colgadas con su garfio.'}},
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
  C.espadero = E.npc('ibarra', 15640, 720, 'idle', -1)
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
  t.jaw.x = t.neck.x + 150; t.jaw.y = bite and (t.neck.y - 66) or -9999
  -- el segundo nombre viaja sobre la cabeza del dragón
  local nm = C.names[2]
  nm.x = t.neck.x + 60; nm.y = t.neck.by - 170 - 50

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

---------------------------------------------------------------- dibujo propio del capítulo (provisional)
function C.back(G, E, t, A) end

function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  local p = G.p
  local function on(x, m) return x > x0 - (m or 300) and x < x1 + (m or 300) end
  -- argollas con su soga colgando: la que lleva a Montiel (o a la Urraca en la demostración) va tensa hasta sus manos
  for i, h in ipairs(G.L.hooks) do
    if on(h.x, 500) then
      local ex, ey = h.x + sin(t*1.3 + i)*9, h.y + h.len
      if p.swing and p.swing.hook == h then ex, ey = p.x + p.w/2, p.y + 8
      elseif i == 1 and C.demo and C.demo.a then ex, ey = C.demo.x, C.demo.y end
      lg.setColor(0.08, 0.06, 0.07); lg.rectangle('fill', h.x-5, h.y-34, 10, 22)
      lg.setLineWidth(5); lg.circle('line', h.x, h.y, 13)
      lg.setLineWidth(2.5); lg.setColor(0.72, 0.68, 0.6); lg.circle('line', h.x, h.y, 13)
      lg.setColor(0.05, 0.03, 0.04); lg.setLineWidth(5); lg.line(h.x, h.y+12, ex, ey)
      lg.setColor(0.7, 0.57, 0.38); lg.setLineWidth(2.6); lg.line(h.x, h.y+12, ex, ey)
      if not (p.swing and p.swing.hook == h) then
        lg.setColor(0.05, 0.03, 0.04); lg.circle('fill', ex, ey, 7); lg.setColor(0.7, 0.57, 0.38); lg.circle('fill', ex, ey, 4.5)
      end
    end
  end
  -- la tarasca: lomo, cuello y cabeza
  local tr = tarasca(G)
  local b, n = tr.body, tr.neck
  if on(b.x, 900) then
    lg.setColor(0.2, 0.3, 0.22)
    lg.polygon('fill', b.x-90, b.y+150, b.x-20, b.y+14, b.x+b.w+20, b.y+14, b.x+b.w+70, b.y+150)
    lg.polygon('fill', b.x-90, b.y+150, b.x-230, b.y+120, b.x-90, b.y+70)                 -- la cola
    lg.setColor(0.13, 0.2, 0.15)
    for i = 0, 5 do lg.polygon('fill', b.x+20+i*68, b.y+14, b.x+54+i*68, b.y-18, b.x+88+i*68, b.y+14) end   -- la cresta
    lg.setColor(0.1, 0.08, 0.08); lg.circle('fill', b.x+40, b.y+190, 46); lg.circle('fill', b.x+b.w-40, b.y+190, 46)
    lg.rectangle('fill', b.x-90, b.y+146, b.w+160, 12)
    lg.setColor(0.2, 0.3, 0.22)
    lg.polygon('fill', b.x+b.w-10, b.y+20, b.x+b.w+30, b.y+90, n.x+n.w-10, n.y+30, n.x+10, n.y+16)   -- el cuello
    lg.polygon('fill', n.x-10, n.y+14, n.x+n.w+10, n.y+14, n.x+n.w+110, n.y-20, n.x+n.w+90, n.y-70, n.x+n.w, n.y-60)  -- la cabeza
    lg.setColor(0.95, 0.8, 0.3); lg.circle('fill', n.x+n.w+40, n.y-44, 7)
    lg.setColor(0.75, 0.16, 0.12)
    if C.bite then lg.polygon('fill', n.x+n.w+20, n.y-20, n.x+n.w+110, n.y-20, n.x+n.w+70, n.y+6)
    else lg.polygon('fill', n.x+n.w+20, n.y-4, n.x+n.w+120, n.y+40, n.x+n.w+30, n.y+30) end
    lg.setFont(A.fSmall); lg.setColor(0.9, 0.9, 0.95, 0.7); lg.printf('LA TARASCA', b.x, b.y+70, b.w, 'center')
  end
  -- ruedas de afilar
  for _, h in ipairs(G.L.hazards) do
    if h.wheel and on(h.x) then
      local cx, cy = h.x + h.w/2, h.y + h.h/2
      lg.setColor(0.09, 0.07, 0.07); lg.rectangle('fill', cx-34, cy+6, 68, 26)
      lg.setColor(0.5, 0.5, 0.52); lg.circle('fill', cx, cy, 30)
      lg.setColor(0.3, 0.3, 0.32); lg.setLineWidth(3)
      for k = 0, 2 do local a = t*9 + k*2.094; lg.line(cx, cy, cx+cos(a)*28, cy+sin(a)*28) end
      lg.setColor(1, 0.8, 0.4, 0.8)
      for k = 0, 3 do local a = -0.6 - ((t*3 + k*0.25) % 1)*0.9; local r = 30 + ((t*3 + k*0.25) % 1)*26; lg.circle('fill', cx+cos(a)*r, cy+sin(a)*r, 2) end
    end
  end
  -- martinetes
  for _, tr2 in ipairs(G.L.traps) do
    if tr2.kind == 'hammer' and on(tr2.x) then
      local y = tr2.y + (tr2.hy or 0)
      lg.setColor(0.16, 0.12, 0.1); lg.rectangle('fill', tr2.x-12, tr2.y-340, 24, y - tr2.y + 280)
      lg.setColor(0.09, 0.07, 0.07); lg.rectangle('fill', tr2.x-tr2.w/2-8, tr2.y-350, tr2.w+16, 22)
      lg.setColor(0.36, 0.36, 0.4); lg.rectangle('fill', tr2.x-tr2.w/2, y-60, tr2.w, 60, 4)
      lg.setColor(0.2, 0.2, 0.24); lg.rectangle('fill', tr2.x-tr2.w/2, y-12, tr2.w, 12)
      lg.setColor(0.12, 0.1, 0.1); lg.rectangle('fill', tr2.x-tr2.w/2-10, tr2.y+tr2.drop-10, tr2.w+20, 10)       -- el yunque
    end
  end
  -- las cajas vacías de la forja
  if on(15480, 500) then
    lg.setColor(0.3, 0.22, 0.15)
    lg.rectangle('fill', 15400, 660, 80, 60); lg.rectangle('fill', 15490, 672, 70, 48); lg.rectangle('fill', 15420, 610, 70, 50)
    lg.setColor(0.12, 0.09, 0.07); lg.setLineWidth(2)
    lg.rectangle('line', 15400, 660, 80, 60); lg.rectangle('line', 15490, 672, 70, 48); lg.rectangle('line', 15420, 610, 70, 50)
    lg.setFont(A.fSmall); lg.setColor(0.9, 0.9, 0.95, 0.7); lg.printf('EL ESPADERO', 15570, 600, 140, 'center')
  end
  lg.setLineWidth(1); lg.setColor(1, 1, 1)
end

return C
