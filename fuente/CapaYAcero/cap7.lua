-- Capítulo 7: La casa de los olvidados. Guion, disparadores y sucesos sobre carcel.lua (ver escena.lua).
-- Reglas del capítulo: Bracamonte dice la verdad aunque le perjudique (ayuda sin decirlo); Mondragón no muere y pelea por su
-- caja, no por la ley; los Cordero ayudan o venden según se les pague; la baja de la moneda se pregona el 7 de agosto de 1628;
-- Montiel aún no sabe nada de la flota (capítulo 8).
-- Mecánicas nuevas: sin espada hasta el tejado (G.noSword: golpe corto, sin parada ni golpe fuerte) y atajos que se pagan
-- con doblones (agacharse junto al preso). Desde la 2.70, la fuga: tres llaves, persecución (C.front) y tres celdas que se abren.
local S = require 'sfx'
local K = require 'kit'
local V = require 'voces'
local C = {}
local G0 = require 'game'
local lg = love.graphics
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin

local M, U, BR, BL, GI, MO, PR, PS = 'MONTIEL', 'LA URRACA', 'BRACAMONTE', 'BLAS CORDERO', 'GIL CORDERO', 'MONDRAGÓN', 'PREGONERO', 'PRESO'
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c7_salcedo', x=2240, y=200, name='Diego Salcedo', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c7_montoya', x=5025, y=300, name='Cristóbal Montoya', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c7_arana', x=25245, y=40, name='Íñigo Arana', role='Cabo.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c7_paredes', x=26725, y=50, name='Baltasar Paredes', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO SÉPTIMO', title='La casa de los olvidados', place='Sevilla, agosto', goal='salir de la cárcel y saber adónde va la plata',
      text='Lo que sabes: Nuño, tu alférez, está vivo y trabaja para los ladrones. Vela te entregó para salvar a su hijo. Llevas dos semanas preso y sin espada. Aquí manda Mondragón, y todo se paga. La Urraca prometió sacarte.'}},
  },
  final = {
    say(MO, 'Ayer era rico.'),
    say(MO, 'Los de la plata se van por Cádiz. Un galeón, el Buen Aire.'),
    say(U, 'Te dije que te sacaba.'),
    say(M, 'A Cádiz.'),
    {snd={'bell', 0.8}, title='Capítulo 8', sub='Tres meses tarde'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

local function nkeys(G) local n = 0; for _, k in ipairs(G.L.keys) do if G.flags[k.id] then n = n + 1 end end; return n end
function C.keyGoal(G, E)
  local n = nkeys(G)
  if n < 3 then E.setGoal('Busca las tres llaves: '..n..' de 3', function()
    local best, d
    for _, k in ipairs(G.L.keys) do if not G.flags[k.id] then local q = abs(k.x - G.p.x); if not d or q < d then best, d = k, q end end end
    return best
  end, 'Llave')
  else E.setGoal('Abre la reja y corre', {x=17040, y=-360}, 'Reja') end
end

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == BR then return C.brac end
  if who == BL then return C.blas end
  if who == GI then return C.gil end
  if who == MO then return C.mon end
  if who == PS then return C.preso end
  if who == PR then return C.preg end
end

local AV0, AVV, AVEND = 16560, 338, 23180     -- la persecución (2.70): de dónde salen los porteros, a qué paso y dónde se cierra la reja
local PAY1, PAY2 = 5, 8          -- lo que cobran el preso de la galería y los Cordero

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='celda', x0=200, x1=520, y0=510, y1=530, fn=function(G, E)
    E.say{{BR, 'Me mandaron prenderle antes de que llegara usted al muelle. Eso no es justicia.'}, {M, 'Esa puerta no cierra bien.'}, {BR, 'No. No cierra.'}}
    G.flags.c7_celda = true
    E.setGoal('Sal de la celda', {x=700, y=460}, 'Corredor')
  end},
  {id='corredor', x0=680, x1=900, y0=510, y1=530, fn=function(G, E)
    C.brac.hidden = true
    E.note('Sin espada: el golpe es corto y no puedes parar. A los porteros, por la espalda o de lejos', 7)
    E.setGoal('Cruza los corredores sin que te vean', {x=3600, y=460}, 'Patio')
  end},
  {id='preso', x0=1640, x1=1800, y0=510, y1=530, fn=function(G, E)
    E.say{{PS, 'Por cinco doblones te abro la galería. Por arriba no mira nadie.'}}
    E.note('Para pagar, quédate quieto a su lado. Si no, sigue por abajo', 6)
  end},
  {id='patio', x0=3700, x1=3860, y0=510, y1=530, fn=function(G, E)
    E.say{{BL, 'Aquí se paga por todo...'}, {GI, '...hasta por callar.'}}
    E.note('Ocho doblones y los presos miran a otro lado: quédate quieto junto a los Cordero. O ábrete paso', 7)
    E.setGoal('Cruza el patio', {x=6200, y=460}, 'Cocina')
  end},
  {id='ventana', x0=4300, x1=4500, y0=510, y1=530, say={{MO, 'El aire es gratis. La ventana, no.'}}},
  {id='cocina', x0=6320, x1=6520, y0=510, y1=530, fn=function(G, E)
    G.noSword = 0.6
    E.note('Un cuchillo de cocina: llega algo más. Al portero mayor, de frente, no se le tumba', 6)
    E.setGoal('Pasa la cocina: al portero mayor, por la espalda', {x=8600, y=460}, 'Escalera')
  end},
  {id='patinillo', x0=8720, x1=9100, y0=510, y1=530, fn=function(G, E)
    E.setGoal('La escalera está cerrada: trepa por el patinillo', {x=9350, y=40}, 'Arriba')
  end},
  {id='pasillo', x0=9460, x1=9700, y0=10, y1=30, fn=function(G, E) E.setGoal('Sigue subiendo hasta el patio de los locos', {x=10810, y=-440}, 'Arriba') end},
  {id='locos', x0=10950, x1=11500, y0=-450, y1=-430, fn=function(G, E) E.setGoal('Cruza el patio por arriba', {x=13650, y=-360}, 'Enfrente') end},
  {id='llaves', x0=13640, x1=13900, y0=-310, y1=-290, fn=function(G, E)
    E.note('La reja del fondo tiene tres cerraduras. Las llaves están repartidas por la sala', 7)
    C.keyGoal(G, E)
  end},
  {id='tejado', x0=24460, x1=24660, y0=210, y1=230, fn=function(G, E)
    C.urraca.hidden = false
    E.say{{U, '¡Capitán! ¡Arriba!'}}
    C.throwT = 0.9
  end},
  {id='libros', x0=26500, x1=26800, y0=210, y1=230, fn=function(G, E)
    E.say{{M, 'Cambiaron el cobre ayer. Sabían el día.'}}
    G.flags.c7_libros = true
    E.setGoal('Baja al patio: la cárcel entera está en la calle', {x=33000, y=460}, 'Patio')
  end},
  {id='motin', x0=33020, x1=34900, y0=510, y1=530, fn=function(G, E)
    E.note('El motín: los presos pelean contra los porteros, no contra ti', 5)
    E.setGoal('Ábrete paso hasta la puerta', {x=35000, y=460}, 'Puerta')
  end},
  {id='mondragon', x0=38160, x1=38500, y0=510, y1=530, fn=function(G, E)
    E.q = {}; E.say{{MO, '¡Mi caja! ¡Media vida hay ahí dentro!'}}
    E.setGoal('Vence a Mondragón: solo se le hiere cuando suelta la caja')
    C.duel = true; C.coinT = 6
  end},
}

---------------------------------------------------------------- sucesos
local function arm(G, sword)
  local p = G.p
  if sword then G.noSword = nil; G.hasGun = true; G.gunN = 1 else G.hasGun = nil; G.gunN = 0 end
  p.noSword = G.noSword and true or nil
end
C.on = {
  lever = function(G, E, lv)
    if lv.cell then
      -- una celda abierta: los presos salen y se echan encima de los porteros que haya cerca
      S.play('gate', 0.8); G.shake = max(G.shake or 0, 7)
      for i = -1, 1, 2 do
        local n = E.npc('ibarra', G.L.cells[lv.cell] + i*46, 520, 'idle', i); n.skin = i > 0 and 'preso2' or 'preso'
      end
      local k = 0
      for _, e in ipairs(G.enemies) do
        if e.zone == 'cel' and e.state ~= 'dead' and abs(e.x - lv.x) < 620 and k < 2 then k = k + 1; G.slay(e, e.x > lv.x and 1 or -1) end
      end
      C.cellsLeft(G, E)
      return
    end
    if lv.candle then
      S.play('swish', 0.5, 0.7)
      if E.once('vela_fuera7') then E.note('A oscuras solo te ven si te tienen delante y cerca', 5) end
    end
  end,
  ko = function(G, E, e) if E.once('ko7') then E.note('Sin sentido. Nadie ha oído nada.', 4) end end,
  lesson = function(G, E, e)
    if (C.lesT or 0) <= 0 then C.lesT = 5; E.note('Lo para todo con la caja: espera a que la suelte para pegar, o tírale', 4) end
  end,
  down = function(G, E, e)
    if e ~= C.mon then return end
    G.flags.c7_mon = true
    E.q = {}; E.setGoal(nil)
    C.duel = false; C.endT = 1.6
    for _, x in ipairs(G.enemies) do if x.coin and x.state ~= 'dead' then x.gone = true; x.state = 'dead'; x.t = 9 end end
  end,
  rewind = function(G, E) C.rewound = true end,
  respawn = function(G, E, full)
    if C.front then C.stopRun(G); E.seen.corre = nil end
    if E.seen.tejado then arm(G, true) else G.noSword = E.seen.cocina and 0.6 or 0.42; arm(G, false) end
    C.duel = false; E.seen.mondragon = nil
    for _, x in ipairs(G.enemies) do if x.coin and x.state ~= 'dead' then x.gone = true; x.state = 'dead'; x.t = 9 end end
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
  G.night = false; E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.brac = E.npc('elite', 700, 520, 'idle', -1)
  C.preso = E.npc('ibarra', 1840, 520, 'idle', -1); C.preso.skin = 'preso2'
  C.blas = E.npc('ibarra', 3960, 520, 'idle', -1); C.blas.skin = 'blas'
  C.gil = E.npc('ibarra', 4030, 520, 'idle', -1); C.gil.skin = 'gil'
  C.urraca = E.npc('urraca', 24825, 70, 'idle', -1); C.urraca.hidden = true
  C.preg = E.npc('ibarra', 25000, 220, 'idle', -1); C.preg.skin = 'pregonero'; C.preg.hidden = true
  C.mon = nil
  for i, e in ipairs(G.enemies) do
    if e.sub == 'mondragon' then C.mon = e; e.skin = 'mondragon'
    elseif e.sub == 'thug' then e.skin = i % 2 == 0 and 'preso2' or 'preso'
    elseif e.kind == 'guard' then e.skin = 'portero' end       -- los porteros, y el portero mayor con su porra
    e.tag = nil
  end
  C.nP = 0
  C.riot = {}
  for i, x in ipairs{33300, 33650, 34100, 34550, 34850} do
    local n = E.npc('ibarra', x, 520, 'idle', i % 2 == 0 and 1 or -1); n.skin = i % 2 == 0 and 'preso2' or 'preso'; n.hidden = true; C.riot[i] = n
  end
  C.hunters = {}
  for i = 1, 4 do local n = E.npc('guard', 17000, -300, 'idle', 1); n.skin = 'portero'; n.hidden = true; C.hunters[i] = n end
  C.front, C.rewound, C.celT, C.celN = nil, false, 0, 0
  G.flags.c7_paso = true                                  -- la reja de la persecución está levantada hasta que pasas
  C.endT, C.duel, C.coinT, C.throwT, C.lesT, C.payT, C.wasCharge, C.pa2 = nil, false, 0, nil, 0, 0, false, 0
  G.noSword = 0.42; arm(G, false)
  if E.seen.tejado then arm(G, true) end
  E.setGoal('Habla con quien viene a verte')
end

local function candles(G)
  local i, lv = 0, G.L.levers
  return function()
    repeat i = i + 1 until not lv[i] or (lv[i].candle and not G.flags[lv[i].id])
    return lv[i]
  end
end

-- pagar: agachado junto a quien cobra
local function pay(G, E, id, x, cost, pcx, feet, dt, ok)
  local p = G.p
  if G.flags[id] or abs(pcx - x) > 110 or abs(feet - 520) > 20 then return end
  -- se paga agachándose o quedándose quieto a su lado un momento (en táctil no hay botón de abajo)
  local still = p.ground and abs(p.vx) < 20 and not p.atk and p.parryT <= 0 and not E.line
  if not (p.down or p.low or still) then
    C.payT = 0
    C.payHint = (C.payHint or 0) - dt
    if C.payHint <= 0 and p.ground and not E.line then C.payHint = 5; E.note('Para pagar, quédate quieto a su lado ('..cost..' doblones)', 4) end
    return
  end
  C.payT = C.payT + dt
  if C.payT < ((p.down or p.low) and 0.35 or 1.1) then return end
  C.payT = 0
  if G.gold >= cost then
    G.gold = G.gold - cost; G.flags[id] = true; S.play('coin', 0.7, 0.8); S.play('gate', 0.6)
    ok()
  elseif (C.lesT or 0) <= 0 then
    C.lesT = 3; E.note('No te llega: son '..cost..' doblones', 3)
  end
end

---------------------------------------------------------------- la fuga (2.70)
function C.stopRun(G)
  C.front = nil
  for _, n in ipairs(C.hunters) do n.hidden = true end
end
function C.cellsLeft(G, E)
  local n = 0
  for i = 1, 3 do if G.flags['c7_cel'..i] then n = n + 1 end end
  if n < 3 then E.setGoal('Abre las tres celdas de un tajo: '..n..' de 3', function()
    for _, lv in ipairs(G.L.levers) do if lv.cell and not G.flags[lv.id] then return {x=lv.x, y=lv.y - 60} end end
  end, 'Celda')
  else E.setGoal('Los presos te abren paso: acaba con los que quedan', {x=38020, y=460}, 'Puerta') end
  return n
end
-- el suelo que pisa quien corre por x, cerca de la altura ref
local function groundAt(x, ref)
  local best, d
  for _, s in ipairs(G0.L.solids) do
    if (s.kind == 'floor' or s.kind == 'ledge') and x >= s.x and x <= s.x + s.w then
      local q = abs(s.y - ref)
      if not d or q < d then best, d = s.y, q end
    end
  end
  return best or ref
end

local function fuga(G, E, dt, pcx, feet)
  local p = G.p
  -- las tres llaves
  for _, k in ipairs(G.L.keys) do
    if not G.flags[k.id] and abs(k.x - pcx) < 46 and abs(k.y - (p.y + 45)) < 66 then
      G.flags[k.id] = true; S.play('coin', 0.7, 0.6); S.play('lever', 0.6, 1.3)
      if nkeys(G) == 3 then G.flags.c7_llaves = true; E.note('Las tres llaves. La reja está abierta', 4) end
      C.keyGoal(G, E)
    end
  end
  -- la persecución: empieza al cruzar la reja y acaba cuando la de abajo cae detrás de Montiel
  if not C.front and not G.flags.c7_libre and pcx > 17130 and pcx < 19000 and feet < 0 and not p.dead and E.once('corre') then
    C.front = AV0; S.play('bell', 0.9, 1.3); G.shake = max(G.shake or 0, 6)
    E.q = {}; E.note('¡La alarma! Vienen todos los porteros: corre y no te pares', 5)
    E.setGoal('¡Corre!', {x=23240, y=460}, 'Salida')
  end
  if C.front and not p.dead then
    if C.rewound then C.front = min(C.front, pcx - 600) end
    C.front = min(AVEND, max(C.front + AVV*dt, pcx - 900))
    if pcx < C.front + 24 and p.inv <= 0 then G.hurt(1); C.front = pcx - 430 end
    C.bellT = (C.bellT or 0) - dt
    if C.bellT <= 0 then C.bellT = 1.5; S.play('bell', 0.4, 1.3) end
    for i, n in ipairs(C.hunters) do
      local x = C.front - 6 - (i-1)*58
      local gy = groundAt(x, feet)
      local ty = gy - n.h
      if n.hidden then n.y = ty end
      n.hidden = false; n.x = x - n.w/2; n.y = n.y + (ty - n.y)*min(1, dt*9); n.face = 1; n.state = 'run'; n.vx = AVV; n.ground = true
      n.runPh = n.runPh + AVV*dt/27
    end
    if pcx > 23310 and feet > 440 then
      C.stopRun(G); G.flags.c7_paso = nil; G.flags.c7_libre = true
      G.shake = max(G.shake or 0, 9); E.note('La reja ha caído detrás de ti. No pueden seguirte', 4)
      E.setGoal('Sube a la azotea', {x=24600, y=160}, 'Azotea')
    end
  end
  C.rewound = false
  -- las tres celdas: mientras quede alguna cerrada siguen viniendo porteros
  if pcx > 35120 and pcx < 38000 and feet > 440 and not G.flags.c7_cel and not p.dead then
    if E.once('celdas') then E.note('Las palancas abren las celdas. Cada celda abierta echa a sus presos encima de los porteros', 7); C.cellsLeft(G, E); C.celT = 0.4 end
    local n, alive = 0, 0
    for i = 1, 3 do if G.flags['c7_cel'..i] then n = n + 1 end end
    for _, e in ipairs(G.enemies) do if e.zone == 'cel' and e.state ~= 'dead' and not e.gone then alive = alive + 1 end end
    C.celT = (C.celT or 0) - dt
    if n < 3 and alive < 3 and C.celT <= 0 then
      C.celT = 3.6; C.celN = (C.celN or 0) + 1
      local x = pcx < 36500 and min(37900, pcx + 620) or max(35180, pcx - 620)
      local e = G.addEnemy{x=x, y=520, kind=C.celN % 3 == 0 and 'halberd' or 'guard', zone='cel', minX=35120, maxX=37960}
      e.state = 'chase'; e.alert = 0.8; e.hunt = true
    end
    if n == 3 and alive == 0 then G.flags.c7_cel = true; E.setGoal('Mondragón está al fondo', {x=38200, y=460}, 'Mondragón') end
  end
end

function C.update(G, E, dt)
  local p = G.p
  for _, e in ipairs(G.enemies) do if e.kind == 'guard' and not e.skin and not e.sub then e.skin = 'portero' end end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  C.lesT = max(0, (C.lesT or 0) - dt)
  p.noSword = G.noSword and true or nil
  -- ¿te da la luz? Junto a una vela encendida, o fuera de las estancias a oscuras
  local lit = true
  for _, z in ipairs(G.L.dark) do if pcx > z.x0 and pcx < z.x1 then lit = false end end
  fuga(G, E, dt, pcx, feet)
  for lv in candles(G) do if abs(lv.x - pcx) < 250 and abs(lv.y - feet) < 220 then lit = true end end
  G.pLit = lit

  -- música y ambiente: la cárcel de noche; desde el pregón, el motín
  local sc = E.seen.tejado and 'motin/motin' or 'carcel/carcel'
  if S.scene ~= sc then S.setScene(sc:match('^(%a+)'), sc:match('/(%a+)$')) end

  -- los atajos de pago
  pay(G, E, 'c7_pay1', 1840, PAY1, pcx, feet, dt, function() E.say{{PS, 'Arriba, y sin ruido.'}} end)
  pay(G, E, 'c7_pa', 3995, PAY2, pcx, feet, dt, function()
    E.say{{BL, 'No hemos visto nada...'}, {GI, '...ni a nadie.'}}
    for _, e in ipairs(G.enemies) do if e.zone == 'pa' and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
    C.paid = true
  end)
  -- sin pagar, el patio se abre cuando caen los presos comprados (dos tandas)
  if not G.flags.c7_pa and pcx > 3700 then
    local left = 0
    for _, e in ipairs(G.enemies) do
      if e.zone == 'pa' and e.state ~= 'dead' then
        left = left + 1
        -- que ninguno se quede rezagado en la otra punta del patio con la reja cerrada
        if abs(e.x - p.x) > 520 and (e.state == 'chase' or e.state == 'patrol') and e.ground then e.state = 'chase'; e.x = e.x + (p.x > e.x and 1 or -1)*330*dt; e.face = p.x > e.x and 1 or -1 end
      end
    end
    if left == 0 then
      if (C.pa2 or 0) < 2 then
        C.pa2 = (C.pa2 or 0) + 1
        for _, x in ipairs(C.pa2 == 1 and {5200, 5700} or {4400, 5000, 5900}) do
          local e = G.addEnemy{x=x, y=520, kind='guard', sub='thug', zone='pa', minX=3720, maxX=6160}
          C.nP = C.nP + 1; e.skin = C.nP % 2 == 0 and 'preso2' or 'preso'
          e.state = 'chase'; e.alert = 0.8; e.hunt = true
        end
      else G.flags.c7_pa = true; S.play('gate', 0.6) end
    end
  end

  -- el tejado: la Urraca tira la espada y la pistola; abajo, el pregón, y la cárcel estalla
  if C.throwT then
    C.throwT = C.throwT - dt
    if C.throwT <= 0 then
      C.throwT = nil
      arm(G, true); S.play('clang', 0.6, 1.3); G.flash = max(G.flash or 0, 0.2)
      E.note('La espada y la pistola. Ya puedes parar, golpear fuerte y tirar', 5)
      C.preg.hidden = false
      E.say{{PR, '¡El vellón vale desde hoy la mitad!'}}
      S.play('bell', 0.6); G.shake = max(G.shake or 0, 6)
      E.setGoal('La cárcel se amotina: llega al archivo', {x=26000, y=160}, 'Archivo')
      for _, n in ipairs(C.riot) do n.hidden = false end
    end
  end

  -- Mondragón: tras cada carga suelta la caja un momento; y tira monedas para que los presos estorben
  local m = C.mon
  if m and C.duel and m.state ~= 'kneel' then
    if C.wasCharge and m.state == 'recover' then
      m.state = 'stun'; m.t = -1.3; m.guard = 0; m.took = 0
      if E.once('caja') then E.note('Ha soltado la caja: ahora', 3) end
    end
    C.wasCharge = m.state == 'charge'
    C.coinT = C.coinT - dt
    if C.coinT <= 0 and m.state == 'chase' and not p.dead then
      C.coinT = 9
      m.shout = '¡A las monedas, hijos!'; m.shoutT = 1.4
      V.text('¡A las monedas, hijos!', nil, 0.8, 'vjm')
      S.play('coin', 0.7, 0.7)
      local n = 0
      for _, e in ipairs(G.enemies) do if e.coin and e.state ~= 'dead' then n = n + 1 end end
      for _, x in ipairs{38200, 39800} do
        if n < 2 then
          local e = G.addEnemy{x=x, y=520, kind='guard', sub='thug', hp=1, minX=38160, maxX=39840}
          C.nP = C.nP + 1; e.skin = C.nP % 2 == 0 and 'preso2' or 'preso'
          e.state = 'chase'; e.alert = 0.8; e.cool = 1; e.coin = true; n = n + 1
        end
      end
    end
  end

  -- vencido: se sienta en su caja, y la charla final
  if C.endT then
    C.endT = C.endT - dt
    if C.endT <= 0 and not E.line and not E.q[1] and p.ground then
      C.endT = nil
      local u = C.urraca
      u.hidden = false; u.state = 'idle'
      u.x = (pcx < m.x and pcx - 110 or pcx + 110) - u.w/2; u.y = feet - u.h; u.face = pcx < m.x and 1 or -1
      p.face = pcx < m.x and 1 or -1; p.vx = 0
      E.play('final')
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I)
  if G.p.bar or G.p.barLast or G.p.zip or G.p.shim then return require('soltura').bot(G, I) end
  local p = G.p
  if p.dead then return false end
  do
    local cx, feet = p.x + p.w/2, p.y + p.h
    if G.flags.c7_ll2 and cx > 15400 and cx < 15680 and feet < -290 then I.jump = false; I.mx = p.ground and 1 or 0; return true end      -- ya tiene la llave de los muros: se deja caer
    if C.front then                                                                                                                         -- la persecución: no se para a pelear
      if p.ground and p.support and cx > p.support.x + p.support.w - 24 and p.support.name ~= 'f1' then I.jumpP = true end
      I.jump = true
      return true
    end
  end
  if C.duel and C.mon and G.hasGun and (G.gunN or 0) > 0 and C.mon.state == 'chase' and abs(C.mon.x - p.x) < 500 and abs(C.mon.x - p.x) > 120 then
    p.face = C.mon.x > p.x and 1 or -1; I.gunP = true
  end
  -- el portero mayor: volver a por él si se ha quedado atrás
  for _, e in ipairs(G.enemies) do
    if e.zone == 'co' and e.state ~= 'dead' and p.x > 6300 and p.x < 8700 then
      local d = e.x - p.x
      if abs(d) > 90 then I.mx = d > 0 and 1 or -1; return true end
    end
  end
  if p.x > 32900 and p.x < 38000 and p.ground and require('capitulo').gates(G, I) then return true end
  return false
end

---------------------------------------------------------------- dibujo propio del capítulo
-- detrás de los muros del kit: la pared pintada de cada estancia y las piezas de la cárcel
function C.back(G, E, t, A)
  local T = K.tb
  local v = K.view
  local function on(x0, x1) return x1 > v.x0 and x0 < v.x1 end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.85) end
  -- 1. la celda de olvido y los corredores de rejas
  if on(0, 3640) then
    T.backdrop('fondo_celdas', 0, 3640, -80, 750, 0.95)
    P('pallet', 330, 522, 200); P('shackles', 110, 400, nil, 130, 0.8); P('jbench', 1480, 522, 170, nil, 0.7); P('stocks', 3050, 522, nil, 130, 0.7)
    P('keyring', 2250, 330, nil, 80, 0.8, 0)
  end
  -- 2. el patio de la fuente
  if on(3640, 6240) then
    T.backdrop('fondo_patiocarcel', 3640, 6240, -80, 750, 0.95)
    P('pfountain', 5025, 522, nil, 150); P('jbench', 4380, 522, 170); P('stocks', 5800, 522, nil, 130)
  end
  -- 3. cocina y enfermería
  if on(6240, 8740) then
    T.backdrop('fondo_cocinacarcel', 6240, 8740, -80, 750, 1)
    P('cauldron', 6680, 522, nil, 170, 0.95); P('jtable', 7250, 522, 210); P('brazier2', 6480, 522, nil, 110, 0.95); P('cot', 7900, 522, 190); P('cot', 8250, 522, 190)
  end
  -- 4. las escaleras, la azotea y el archivo
  -- 3b. la fuga: patinillos, patio de los locos, sala de las llaves y persecución. Cada planta, su pared (el pie de la lámina en fy)
  local function B(name, xa, xb, fy, m) if on(xa, xb) and v.y1 > fy - 600 and v.y0 < fy + 150 then T.backdrop(name, xa, xb, fy - 600, 750, m or 0.92) end end
  if on(8740, 11500) then
    B('fondo_patinillo', 8740, 11500, -1040, 0.85); B('fondo_patinillo', 8740, 11500, -440, 0.95); B('fondo_patinillo', 9260, 11500, 20, 0.95); B('fondo_celdas', 8740, 9440, 520)
    P('jbench', 9760, 22, 170, nil, 0.7); P('shackles', 10420, -90, nil, 130, 0.8, 0); P('stocks', 11330, -438, nil, 130, 0.7)
    P('jlantern', 9350, -250, nil, 74, 1.1, 0); P('jlantern', 10810, -940, nil, 74, 1.1, 0); P('jsacks', 11180, -438, 120, nil, 0.8); P('jbarrel', 9560, 22, nil, 92, 0.8)
  end
  if on(11500, 13600) then
    lg.setColor(0.05, 0.07, 0.17); lg.rectangle('fill', 11500, -1720, 2100, 716)        -- el cielo, por encima del alero
    T.backdrop('fondo_locos', 11500, 13600, -1010, 1590, 0.92)
    P('pfountain', 11900, 522, nil, 150); P('jbench', 12700, 522, 170); P('jhamper', 13060, 522, 110, nil, 0.85)
  end
  if on(13600, 17040) and v.y0 < -150 then
    T.backdrop('fondo_llaves', 13600, 17040, -900, 606, 0.95)
    P('pallet', 13900, -298, 200); P('jtable', 15120, -298, 210); P('ledgers', 16330, -298, 100)
    P('jbarrel', 14010, -298, nil, 96, 0.85); P('jhamper', 15950, -298, 105, nil, 0.85)
  end
  B('fondo_patinillo', 17040, 18700, -300, 0.95)
  if on(18700, 23340) then
    T.backdrop('fondo_naves', 18700, 23340, -1010, 1540, 0.9)
    -- la madre de las sogas: un madero colgado de cadenas, y las argollas en él
    local SO = require 'soltura'
    local ay = -430 - SO.ROPE - 16
    if on(20560, 21340) then
      for _, x in ipairs{20640, 21250} do for y = ay - 96, -1010, -96 do P('jchain', x, y + 100, nil, 100, 0.8) end end
      K.strip('jbeam', 20590, ay - 20, 710, 30, 0.9, 40)
    end
    P('jsacks', 19050, 522, 150, nil, 0.8); P('jbarrel', 20980, 522, nil, 100, 0.8); P('jbarrel', 21060, 522, nil, 92, 0.7); P('jhamper', 22300, 522, 120, nil, 0.8)
    P('jlantern', 19620, -160, nil, 70, 1.1, 0); P('jlantern', 21420, -20, nil, 70, 1.1, 0)
  end
  if on(23340, 24200) then T.backdrop('fondo_patinillo', 23340, 24200, -80, 750, 0.9) end
  if on(24200, 25940) then
    T.backdrop('fondo_azotea', 24200, 25940, -80, 375, 1)
    if C.preg and not C.preg.hidden then P('drum', 25070, 222, 70) end
  end
  if on(25940, 27440) then
    T.backdrop('fondo_archivo', 25940, 27440, -80, 330, 0.95)
    P('ledgerdesk', 26560, 222, nil, 130); P('ledgers', 26220, 222, 110); P('ledgers', 27030, 222, 110)
  end
  -- 4b. los tejados: Sevilla al amanecer, con su paralaje
  if on(27440, 33000) or (on(33000, 35040) and v.y0 < -60) then
    T.bg = T.bg or {}
    if T.bg.fondo_arenal == nil then local ok, img = pcall(lg.newImage, 'img/fondo_arenal.jpg', {mipmaps=true}); T.bg.fondo_arenal = ok and img or false end
    local img = T.bg.fondo_arenal
    if img then
      local iw, ih = img:getDimensions()
      local s = 860/ih
      local xa, xb = max(27440, v.x0), min(35040, v.x1)
      C.skyQ = C.skyQ or lg.newQuad(0, 0, 1, 1, iw, ih)
      local u = max(0, min(iw - (xb - xa)/s, (G.cam.x - 27000)*0.12/s + (xa - v.x0)/s))
      C.skyQ:setViewport(u, 0, (xb - xa)/s, ih, iw, ih)
      lg.setColor(1, 0.95, 0.9); lg.draw(img, C.skyQ, xa, G.cam.y - 110 - G.cam.y*0.06, 0, s, s)
    end
  end
  if on(27900, 32600) then                                          -- casas vecinas: de ellas salen la maroma y la cornisa
    K.shade, K.depth, K.haze = 0.8, 0.12, {0.5, 0.36, 0.3}
    for i, z in ipairs(G.L.casas7) do
      if on(z.x, z.x + z.w) then K.house(z.x, z.y + 1500, z.w, 1500, 40 + i*7, i == 2 and 'plaster2' or 'plaster1') end
    end
    K.shade, K.depth = 1, 0
    P('zanchor', 28262, -232, nil, 60, 0.9, 0.2); P('zanchor', 29232, -282, nil, 60, 0.9, 0.2)
  end
  -- 5. el patio en pleno motín y la puerta
  if on(33000, 39940) then
    T.backdrop('fondo_patiocarcel', 33000, 35040, -80, 750, 0.95)
    T.backdrop('fondo_celdas', 35040, 38040, -80, 750, 1.2)
    T.backdrop('fondo_patiocarcel', 38040, 39940, -80, 750, 0.95)
    for i, x in ipairs(G.L.cells) do                                 -- celda abierta: sin barrotes, con la luz de dentro
      if on(x - 200, x + 200) and G.flags['c7_cel'..i] then
        T.spr('cellopen', x, 524, nil, 404, 0.655, 1, 0, 1, 1.05)
        lg.setBlendMode('add'); lg.setColor(1, 0.62, 0.28, 0.32); lg.draw(A.glow, x - 130, 260, 0, 260/64); lg.setBlendMode('alpha')
      end
    end
    if on(33000, 35040) then K.strip('jcourse', 33000, -100, 2040, 30, 0.8, 0) end
    P('stocks', 33450, 522, nil, 130); P('pfountain', 34150, 522, nil, 150); P('brazier2', 34750, 522, nil, 110)
    P('vellon', 38950, 522, 130); P('moneybox', 39720, 522, 110); P('vellon', 39560, 522, 110)
  end
  if on(39940, 40600) then T.backdrop('fondo_celdas', 39940, 40600, -80, 750, 0.9) end
end

function C.draw(G, E, t, A, x0, x1)
  local p = G.p
  if (p.gunT or 0) > 0 and not p.dead and K.box and K.box.pistol then K.tb.spr('pistol', p.x + p.w/2 + p.face*34, p.y + 30, p.face*40, 18, 0.3, 0.5, 0, 1, 1) end
  -- velas: encendidas alumbran (y te delatan); apagadas, solo el candelabro
  for _, lv in ipairs(G.L.levers) do
    if lv.candle and lv.x > x0 - 200 and lv.x < x1 + 200 then
      if G.flags[lv.id] then
        K.shade = 0.45
        K.sprite('candelabra', lv.x, 521, nil, 134, 0.5, 1, 1)
      else
        K.shade = 1
        K.prop.candelabra{x=lv.x, y=520}
      end
    end
  end
  K.shade = 1
  -- la fuga: cajas, llaves y celdas
  local LOOK = {'jcrate', 'jbarrel', 'jsacks', 'jcrate', 'jhamper', 'jbarrel', 'jcrate', 'jsacks', 'jhamper'}
  local nc = 0
  for _, s in ipairs(G.L.solids) do
    if s.crate then
      nc = nc + 1
      if s.x + s.w > x0 - 60 and s.x < x1 + 60 then
        lg.setColor(0.03, 0.02, 0.06, 0.35); lg.ellipse('fill', s.x + s.w/2, s.y + s.h + 1, s.w*0.56, 5)
        if s.w > 100 then
          K.tb.spr('jcrate', s.x + s.w*0.27, s.y + s.h + 2, s.w*0.56, s.h + 6, 0.5, 1, 0, 1, 0.92); K.tb.spr(nc % 2 == 0 and 'jbarrel' or 'jhamper', s.x + s.w*0.75, s.y + s.h + 2, s.w*0.5, s.h + 5, 0.5, 1, 0, 1, 1)
        else K.tb.spr(LOOK[(nc - 1) % #LOOK + 1], s.x + s.w/2, s.y + s.h + 2, s.w + 10, s.h + 6, 0.5, 1, 0, 1, 1) end
      end
    elseif s.beam and s.x + s.w > x0 - 60 and s.x < x1 + 60 then     -- la viga cuelga de dos cadenas
      for _, x in ipairs{s.x + 26, s.x + s.w - 26} do for y = s.y - 90, -910, -90 do K.tb.spr('jchain', x, y + 94, nil, 94, 0.5, 1, 0, 1, 0.8) end end
      K.strip('jbeam', s.x - 12, s.y - 3, s.w + 24, s.h + 12, 1, 60)
    end
  end
  for _, k in ipairs(G.L.keys) do
    if k.x > x0 - 80 and k.x < x1 + 80 then
      K.tb.spr('keyhook', k.x, k.y - 44, nil, 62, 0.5, 0.3, 0, 1, 0.7)
      if not G.flags[k.id] then
        lg.setBlendMode('add'); lg.setColor(1, 0.8, 0.4, 0.6 + 0.15*sin(t*4)); lg.draw(A.glow, k.x - 85, k.y - 85, 0, 170/64); lg.setBlendMode('alpha')
        K.tb.spr('keyring', k.x, k.y - 26, nil, 58, 0.5, 0.06, 0.07*sin(t*2), 1, 1.8)
      end
    end
  end
  for _, lv in ipairs(G.L.levers) do                                 -- las palancas de las celdas, bien a la vista
    if lv.cell and lv.x > x0 - 120 and lv.x < x1 + 120 then
      if G.flags[lv.id] then K.tb.spr('clever2', lv.x, lv.y - 6, 96, nil, 0.21, 0.3, 0, 1, 0.9)
      else
        lg.setBlendMode('add'); lg.setColor(1, 0.62, 0.3, 0.42 + 0.12*sin(t*4)); lg.draw(A.glow, lv.x - 80, lv.y - 86, 0, 160/64); lg.setBlendMode('alpha')
        K.tb.spr('clever', lv.x, lv.y - 6, nil, 118, 0.5, 0.66, 0, 1, 1.25)
      end
    end
  end
end

-- luces para la penumbra (art.lua): cada vela encendida
function C.lights(G, E, add)
  for _, k in ipairs(G.L.keys) do if not G.flags[k.id] then add(k.x, k.y, 300) end end
  for lv in candles(G) do add(lv.x, 420, 270) end
end

return C
