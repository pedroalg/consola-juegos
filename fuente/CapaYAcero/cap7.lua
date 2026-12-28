-- Capítulo 7: La casa de los olvidados. Guion, disparadores y sucesos sobre carcel.lua (ver escena.lua).
-- Reglas del capítulo: Bracamonte dice la verdad aunque le perjudique (ayuda sin decirlo); Mondragón no muere y pelea por su
-- caja, no por la ley; los Cordero ayudan o venden según se les pague; la baja de la moneda se pregona el 7 de agosto de 1628;
-- Montiel aún no sabe nada de la flota (capítulo 8).
-- Mecánicas nuevas: sin espada hasta el tejado (G.noSword: golpe corto, sin parada ni golpe fuerte) y atajos que se pagan
-- con doblones (agacharse junto al preso).
local S = require 'sfx'
local K = require 'kit'
local V = require 'voces'
local C = {}
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin

local M, U, BR, BL, GI, MO, PR, PS = 'MONTIEL', 'LA URRACA', 'BRACAMONTE', 'BLAS CORDERO', 'GIL CORDERO', 'MONDRAGÓN', 'PREGONERO', 'PRESO'
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c7_salcedo', x=2240, y=200, name='Diego Salcedo', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c7_montoya', x=5025, y=300, name='Cristóbal Montoya', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c7_arana', x=10545, y=40, name='Íñigo Arana', role='Cabo.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c7_paredes', x=12025, y=50, name='Baltasar Paredes', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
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
  {id='tejado', x0=9760, x1=9960, y0=210, y1=230, fn=function(G, E)
    C.urraca.hidden = false
    E.say{{U, '¡Capitán! ¡Arriba!'}}
    C.throwT = 0.9
  end},
  {id='libros', x0=11800, x1=12100, y0=210, y1=230, fn=function(G, E)
    E.say{{M, 'Cambiaron el cobre ayer. Sabían el día.'}}
    G.flags.c7_libros = true
    E.setGoal('Baja al patio: la cárcel entera está en la calle', {x=13400, y=460}, 'Patio')
  end},
  {id='motin', x0=13420, x1=13700, y0=510, y1=530, fn=function(G, E)
    E.note('El motín: los presos pelean contra los porteros, no contra ti', 5)
    E.setGoal('Ábrete paso hasta la puerta', {x=15400, y=460}, 'Puerta')
  end},
  {id='mondragon', x0=15560, x1=15900, y0=510, y1=530, fn=function(G, E)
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
  respawn = function(G, E, full)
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
  C.urraca = E.npc('urraca', 10125, 70, 'idle', -1); C.urraca.hidden = true
  C.preg = E.npc('ibarra', 10300, 220, 'idle', -1); C.preg.skin = 'pregonero'; C.preg.hidden = true
  C.mon = nil
  for i, e in ipairs(G.enemies) do
    if e.sub == 'mondragon' then C.mon = e; e.skin = 'mondragon'
    elseif e.sub == 'thug' then e.skin = i % 2 == 0 and 'preso2' or 'preso'
    elseif e.kind == 'guard' then e.skin = 'portero' end       -- los porteros, y el portero mayor con su porra
    e.tag = nil
  end
  C.nP = 0
  C.riot = {}
  for i, x in ipairs{13700, 14050, 14500, 14950, 15250} do
    local n = E.npc('ibarra', x, 520, 'idle', i % 2 == 0 and 1 or -1); n.skin = i % 2 == 0 and 'preso2' or 'preso'; n.hidden = true; C.riot[i] = n
  end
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

function C.update(G, E, dt)
  local p = G.p
  for _, e in ipairs(G.enemies) do if e.kind == 'guard' and not e.skin and not e.sub then e.skin = 'portero' end end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  C.lesT = max(0, (C.lesT or 0) - dt)
  p.noSword = G.noSword and true or nil
  -- ¿te da la luz? Junto a una vela encendida, o fuera de las estancias a oscuras
  local lit = not ((pcx > 0 and pcx < 3600) or (pcx > 6300 and pcx < 8600))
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
      E.setGoal('La cárcel se amotina: llega al archivo', {x=11300, y=160}, 'Archivo')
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
      for _, x in ipairs{15600, 17200} do
        if n < 2 then
          local e = G.addEnemy{x=x, y=520, kind='guard', sub='thug', hp=1, minX=15560, maxX=17240}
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
  if on(6240, 8640) then
    T.backdrop('fondo_cocinacarcel', 6240, 8640, -80, 750, 1)
    P('cauldron', 6680, 522, nil, 170, 0.95); P('jtable', 7250, 522, 210); P('brazier2', 6480, 522, nil, 110, 0.95); P('cot', 7900, 522, 190); P('cot', 8250, 522, 190)
  end
  -- 4. las escaleras, la azotea y el archivo
  if on(8640, 9500) then T.backdrop('fondo_celdas', 8640, 9500, -80, 750, 0.9) end
  if on(9500, 11240) then
    T.backdrop('fondo_azotea', 9500, 11240, -80, 375, 1)
    if C.preg and not C.preg.hidden then P('drum', 10370, 222, 70) end
  end
  if on(11240, 12740) then
    T.backdrop('fondo_archivo', 11240, 12740, -80, 330, 0.95)
    P('ledgerdesk', 11860, 222, nil, 130); P('ledgers', 11520, 222, 110); P('ledgers', 12330, 222, 110)
  end
  if on(12740, 13400) then T.backdrop('fondo_celdas', 12740, 13400, -80, 750, 0.9) end
  -- 5. el patio en pleno motín y la puerta
  if on(13400, 17340) then
    T.backdrop('fondo_patiocarcel', 13400, 17340, -80, 750, 0.95)
    P('stocks', 13850, 522, nil, 130); P('pfountain', 14550, 522, nil, 150); P('brazier2', 15150, 522, nil, 110)
    P('vellon', 16350, 522, 130); P('moneybox', 17120, 522, 110); P('vellon', 16960, 522, 110)
  end
  if on(17340, 18000) then T.backdrop('fondo_celdas', 17340, 18000, -80, 750, 0.9) end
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
end

-- luces para la penumbra (art.lua): cada vela encendida
function C.lights(G, E, add)
  for lv in candles(G) do add(lv.x, 420, 270) end
end

return C
