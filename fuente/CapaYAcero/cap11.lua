-- Capítulo 14: El Ingenio. Guion, sucesos y dibujo propio sobre ingenio.lua (ver escena.lua). Por salas desde la 2.83.
-- Reglas del capítulo: Nuño nunca hiere por la espalda; por fin cuenta por qué no volvió; muere sujetando la salida para que
-- los recibos no ardan. Es el diecisiete de la lista, y su nombre (el último de los tres) se recoge al dejarlo atrás.
-- El agua es la llave: las ruedas (L.wheels) suben a Montiel, las compuertas las paran y mueven los cerrojos de la cámara.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local SA = require 'salas'
local CS = require 'casa'
local C = {}
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, NU, GU = 'MONTIEL', 'LA URRACA', 'NUÑO', 'GUARDA'
local say = H.say
local lg = love.graphics

C.names = {
  {id='c11_ayala', x=4655, y=1560, name='Sebastián Ayala', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c11_cano', x=4520, y=2140, name='Lucas Cano', role='Barbero de la compañía.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c11_nuno', x=9930, y=2440, name='Nuño Salcedo', role='Alférez. El diecisiete de la lista.', txt='Murió en Segovia, sujetando la salida.'},
}

C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO UNDÉCIMO', title='El Ingenio', place='Segovia, noviembre', goal='encontrar los recibos firmados',
      text='Lo que sabes: el marqués vendió la flota, pero sin los recibos firmados nadie te creerá. Los guarda en el Real Ingenio, la casa de la moneda, donde las ruedas del río mueven las máquinas. Los vigila Nuño, tu antiguo alférez.'}},
  },
  final = {
    say(U, '¿Y Nuño?'),
    say(M, 'No sale. Sujetó la puerta para que saliera yo.'),
    say(U, '¿Están los recibos?'),
    say(M, 'Todos. Y llevan la misma firma: don Fadrique, marqués de Valdehierro.'),
    say(U, 'Vive en Madrid. Con guardias.'),
    say(M, 'Pues volvemos a Madrid.'),
    {snd={'bell', 0.8}, title='Capítulo 12', sub='La cuenta de don Fadrique'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.5) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == NU then return C.nuno end
end

local FLOWT = 8                                        -- segundos que la compuerta s2 corta el agua
local JETS = {{x=5650, y=1900, T=3, ph=0}, {x=6485, y=1900, T=2.8, ph=0.4}, {x=7400, y=1900, T=2.6, ph=0.2}}     -- chorros de metal
local JH = 300                                         -- altura del caldero
local JON = 0.42                                       -- parte del ciclo en que cae
local VENTS = {{x=5930, T=2.8, ph=0}, {x=6770, T=2.8, ph=0.35}, {x=6910, T=2.8, ph=0.7}}                          -- bocas de los hornos en el desván
local VY, VON = 1200, 0.38
local FLAMES = {{9560, 9650, 2500}, {8290, 8380, 2500}, {8640, 8730, 3000}, {9130, 9220, 3000}, {9640, 9730, 3000}}  -- fuego en el suelo de la huida
local PITS = {{5920, 7260, 2010}, {8660, 9380, 2540}}
local BEAM = 9760                                      -- la viga de la salida
local ARCON = 9480
local LOCKS = {'ing1', 'ing2', 'ing3'}
local MARK = {ing1='I', ing2='II', ing3='III', atajo='A'}
function C.locks(G) local n = 0; for _, id in ipairs(LOCKS) do if G.flags[id] then n = n + 1 end end return n end

-- lo andado de la huida, desde el arcón: cámara, torre abajo, galería hacia la izquierda, hueco y desagüe hacia la derecha
local function prog(x, feet)
  if feet < 1950 then return min(x, 9930) - ARCON end
  if x > 9820 and feet < 2440 then return feet - 1450 end
  if feet < 2505 or (feet < 2650 and x > 8100) then return 1050 + 9930 - x end
  if feet < 2960 and x < 8100 then return 2990 + feet - 2500 end
  return 3490 + x - 7990
end
-- el punto del suelo por donde va ese tramo (nil si es una caída)
local function spot(s)
  if s < 340 then return ARCON + s, 1900 elseif s < 940 then return nil elseif s < 2990 then return 10980 - s, 2500 elseif s < 3400 then return nil end
  return 4500 + s, 3000
end

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='salida', x0=150, x1=640, y0=1590, y1=1610, fn=function(G, E)
    E.say{{U, 'La puerta está tomada. Pero las ruedas suben hasta el tejado.'}, {M, 'Pues subiré con ellas.'}}
    E.setGoal('Cruza el canal sobre la rueda', {x=1310, y=1410}, 'Rueda')
  end},
  {id='compuerta', x0=1570, x1=1880, y0=1590, y1=1610, fn=function(G, E)
    if G.flags.s1 then return end
    E.setGoal('Corta la soga de la compuerta para que gire la rueda', {x=1730, y=1500}, 'Compuerta')
  end},
  {id='tejado', x0=2810, x1=3050, y0=1290, y1=1310, fn=function(G, E)
    E.setGoal('Entra en la casa: por la claraboya o por el desván')
  end},
  {id='maquinas', x0=3000, x1=4900, y0=1890, y1=1910, fn=function(G, E)
    E.say{{GU, '¡Gente en la nave! ¡A él!'}}
    for _, e in ipairs(G.enemies) do if e.watch and e.state == 'patrol' and abs(e.y + 90 - 1900) < 6 and e.x > 4400 and e.x < 5000 then e.sus = 0.9; e.face = -1; e.work = nil end end
    if C.locks(G) < 3 then E.setGoal('Abre los tres cerrojos de la cámara de los recibos') end
  end},
  {id='desvan', x0=5370, x1=5700, y0=1190, y1=1210, fn=function(G, E) if C.locks(G) < 3 then E.setGoal('Abre los tres cerrojos de la cámara de los recibos') end end},
  {id='camara', x0=7640, x1=7890, y0=1890, y1=1910, fn=function(G, E)
    if C.locks(G) < 3 then E.note('La cámara de los recibos. El agua mueve sus tres cerrojos, cada uno desde un sitio de la casa', 6) end
  end},
  {id='duelo', x0=8330, x1=8900, y0=1890, y1=1910, fn=function(G, E)
    C.duel = true
    E.q = {}; E.say{{NU, 'Otra vez tú, mi capitán.'}, {M, 'Vengo a por los recibos.'}, {NU, 'Entonces hay que pelear.'}}
    E.setGoal('Bátete con Nuño: solo se le hiere tras pararle la espada')
  end},
  {id='recibos', x0=9400, x1=9600, y0=1890, y1=1910, cond=function() return C.fin == 'free' end, fn=function(G, E)
    G.flags.c11_recibos = true; S.play('check', 0.6, 0.8); S.play('crumble', 0.8, 0.8); G.shake = 12
    C.fin = 'fire'; C.front = -1060
    E.q = {}; E.say{{M, '¡Los tengo!'}, {NU, '¡Por aquí! ¡Yo sujeto la viga!'}}
    E.setGoal('Corre: el fuego viene detrás')
  end},
  {id='viga', x0=9790, x1=10040, y0=1890, y1=2510, air=true, cond=function() return C.fin == 'fire' end, fn=function(G, E)
    E.q = {}; E.say{{M, '¡Ven conmigo!'}, {NU, 'Si la suelto, se cae todo.'}, {NU, 'Diecisiete, mi capitán. Yo era el diecisiete.'}}
  end},
  {id='moneros', x0=9300, x1=9900, y0=2490, y1=2510, fn=function(G, E)               -- dos monederos escapan también, por delante
    for i, n in ipairs(C.flee) do
      n.hidden = false
      E.walk(n, {{8560 - i*90, 2500}, {8070, 2500}, {7990, 3000, h=30}, {9980 + i*80, 3000}}, 400 + i*20, function(q) q.hidden = true end)
    end
  end},
  {id='fuera', x0=10620, x1=11500, y0=2990, y1=3010, fn=function(G, E)
    C.front = nil; C.out = true; E.q = {}; E.line = nil; E.setGoal(nil)
    H.put(G.p, 10900, 3000, 1); H.put(C.urraca, 11000, 3000, -1)
    E.play('final')
  end},
}

---------------------------------------------------------------- sucesos
local function truth(G, E)
  if C.fin then return end
  local n = C.nuno
  C.fin = 'talk'; C.duel = false
  n.sub = 'salcedo'                                     -- ya no es rival: se quita su barra
  n.state = 'talk'; n.t = 0; n.vx = 0; n.hp = max(n.hp, 1); n.shout = nil
  E.q = {}; E.setGoal(nil)
  E.say{{M, 'Te mandé a por el socorro. ¿Por qué no volviste?'}, {NU, 'Me dijeron que no lo habría. Y que arriba moriríais todos.'}, {NU, 'Tuve miedo, mi capitán. No volví a subir.'}, {M, 'Eso quería oír.'},
        {GU, '¡Prended los libros! ¡Orden del marqués!'}, {NU, '¡No! Coge los recibos. ¡Están en el arcón!'}}
end
C.on = {
  lever = function(G, E, lv)
    if lv.id == 's1' then S.play('splash', 0.7); S.play('gate', 0.6); E.setGoal('Sube de rueda en rueda hasta el tejado', {x=2920, y=1250}, 'Tejado')
    elseif lv.id == 's2' then G.flagT.s2 = FLOWT; S.play('gate', 0.9); if E.once('corta') then E.note('Corre: el agua vuelve enseguida. Sin ella, la rueda del pozo también se para', 5) end
    else
      S.play('lever', 0.8); CS.peek(G, lv.id)
      if lv.id == 'atajo' then E.note('El paso al descansillo queda abierto', 4)
      else
        S.play('splash', 0.5)
        local n = C.locks(G)
        if n == 3 then E.note('Los tres cerrojos están abiertos. La cámara está en la planta alta, pasada la fundición', 6); E.setGoal('Entra en la cámara de los recibos')
        else E.note('El agua corre uno de los cerrojos de la cámara. '..(n == 2 and 'Queda uno.' or 'Quedan dos.'), 5) end
      end
    end
  end,
  lesson = function(G, E, e) if E.once('leccion') then E.note('Para su estocada (PARAR) y contesta', 4) end end,
  down = function(G, E, e) if e == C.nuno then truth(G, E) end end,
  ko = function(G, E, e) if E.once('ko') then E.note('Por la espalda, un golpe basta', 4) end end,
  alarm = function(G, E, e)                             -- el que te ve avisa a los de su sala
    for _, o in ipairs(G.enemies) do if o ~= e and o.watch and o.state == 'patrol' and abs(o.x - e.x) < 620 and abs(o.y + o.h - e.y - e.h) < 30 then o.sus = max(o.sus or 0, 0.75); o.face = G.p.x > o.x and 1 or -1 end end
  end,
  respawn = function(G, E, full)
    if C.wpAt then C.wp = C.wpAt end
    if C.front then C.front = min(C.front, prog(G.p.x + 14, G.p.y + 90) - 1000) end
    if not C.fin then C.duel = false; E.seen.duelo = nil end
  end,
  door = function() return true end,
}

C.allNames = H.allNames
function C.setup(G, E)
  E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  CS.setup(C, G); CS.pass = 'stone'
  C.urraca = E.npc('urraca', 330, 1600, 'idle', -1)
  C.nuno = nil
  for i, e in ipairs(G.enemies) do
    if e.sub == 'nuno' then C.nuno = e; e.tag = nil end
    if e.kind == 'guard' and not e.sub and (e.work or i % 3 > 0) then e.skin = 'monedero' end
  end
  C.flee = {}
  for i = 1, 2 do local n = E.npc('monk', 8560 - i*90, 2500, 'idle', -1); n.skin = 'monedero'; n.hidden = true; C.flee[i] = n end
  C.fin, C.front, C.duel, C.burnT, C.out, C.tgt, C.smoke, C.fell, C.wet = nil, nil, false, 0, nil, nil, nil, nil, nil
  E.setGoal('Habla con la Urraca')
end

local function jetOn(j, t) local u = (t/j.T + j.ph) % 1; return u < JON, u end
local function ventOn(j, t) local u = (t/j.T + j.ph) % 1; return u < VON, u end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  C.burnT = max(0, C.burnT - dt)
  SA.track(G); CS.cps(C, G); CS.guards(G)
  if pcx > 1100 and C.urraca and not C.out then C.urraca.hidden = pcx < 10300; if pcx > 10300 and C.urraca.x < 10000 then H.put(C.urraca, 11100, 3000, -1) end end

  local hot = feet < 1950 and pcx > 5360 or pcx > 7880
  if C.front then H.scene('emboscada', 'incendio') elseif C.duel then H.scene('duelo', 'forja') elseif pcx > 10420 then H.scene('serrana', 'waves') else H.scene('ingenio', hot and 'forja' or 'ingenio') end

  -- al agua del canal
  for _, z in ipairs(L.flows) do
    if pcx > z.x0 and pcx < z.x1 and feet > z.y1 - 60 and feet < z.y1 + 20 and not C.wet then C.wet = z; if (z.k or 1) > 0.3 then S.play('splash', 0.6) end end
  end
  if C.wet and (feet < C.wet.y1 - 100 or pcx < C.wet.x0 - 60 or pcx > C.wet.x1 + 60) then C.wet = nil end

  -- metal fundido, bocas de los hornos y fosos
  for _, j in ipairs(JETS) do
    local on, u = jetOn(j, G.t)
    if on and u < 0.03 and abs(j.x - pcx) < 700 and abs(feet - j.y) < 400 and not j.s then j.s = true; S.play('metal', 0.5) elseif not on then j.s = nil end
    if on and u > 0.04 and not p.dead and p.inv <= 0 and abs(pcx - j.x) < 34 and feet > j.y - JH + 40 and feet <= j.y + 6 then G.hurt(pcx < j.x and -1 or 1) end
  end
  for _, j in ipairs(VENTS) do
    local on, u = ventOn(j, G.t)
    if on and u < 0.03 and abs(j.x - pcx) < 600 and abs(feet - VY) < 300 and not j.s then j.s = true; S.play('soplo', 0.5, 0.6) elseif not on then j.s = nil end
    if on and u > 0.04 and not p.dead and p.inv <= 0 and abs(pcx - j.x) < 36 and feet > VY - 190 and feet <= VY + 6 then G.hurt(pcx < j.x and -1 or 1) end
  end
  for _, q in ipairs(PITS) do if pcx > q[1] and pcx < q[2] and feet > q[3] + 40 and feet < q[3] + 200 and p.y < L.killY and not p.dead then p.y = L.killY + 4 end end

  -- el duelo
  local n = C.nuno
  if n and not C.fin then
    if not C.duel then if n.state == 'chase' or n.state == 'windup' then n.state = 'patrol' end; n.vx = 0; n.x = 9050; n.face = pcx < n.x and -1 or 1
    elseif n.hp <= 3 then truth(G, E) end
  elseif n and C.fin == 'talk' then
    n.state = 'talk'; n.vx = 0; n.face = pcx < n.x and -1 or 1
    if #E.q <= 1 and C.front == nil and not C.smoke then C.smoke = true; S.play('crumble', 0.5) end
    if not E.line and not E.q[1] then C.fin = 'free'; E.setGoal('Coge los recibos del arcón', {x=ARCON, y=1850}, 'Recibos') end
  elseif n and C.fin then
    -- Nuño se va a la salida y sujeta la viga hasta el final
    n.state = 'talk'; n.minX, n.maxX = 8000, 9800
    local d = (C.fin == 'free' and 9640 or BEAM) - (n.x + n.w/2)
    if abs(d) > 8 then n.face = d > 0 and 1 or -1; n.vx = n.face*380 else n.vx = 0; n.face = 1 end
    if C.fin == 'fire' and C.front and C.front > BEAM - ARCON - 40 and not C.fell then C.fell = true; n.state = 'dead'; n.gone = true; S.play('crumble', 1, 0.7); G.shake = 16 end
  end

  -- el fuego: corre detrás por el mismo camino, nunca a más de media pantalla; hay llamas en el suelo que se saltan
  if C.front then
    local s = prog(pcx, feet)
    C.front = max(C.front + (C.front < 280 and s < 560 and 150 or 235)*dt, s - 1000)
    local burn
    if s < C.front then burn = feet > 2000 and feet < 2640 and -1 or 1 end
    if p.ground then for _, f in ipairs(FLAMES) do if pcx > f[1] and pcx < f[2] and abs(feet - f[3]) < 30 then burn = (pcx < (f[1]+f[2])/2) and -1 or 1 end end end
    if burn and C.burnT <= 0 and not p.dead then
      C.burnT = 0.9
      if p.inv <= 0 then G.hurt(burn) end
      if E.once('quema') then E.note('El fuego quema: salta las llamas y no te quedes atrás', 4) end
    end
  end
end

---------------------------------------------------------------- autómata de pruebas: puntos de paso (salas.lua). RUTA=tunel|desvan
--   wheel=n: subir a la rueda n y bajar en (x, y) · leap=nombre: saltar a una pasarela que se mueve
local function named(G, n) for _, s in ipairs(G.L.solids) do if s.name == n then return s end end end
local ENTRA = {{x=1000, y=1600}, {x=1640, y=1600, wheel=1}, {x=1700, y=1600, hit='s1'}, {x=1860, y=1600}, {x=2880, y=1300, wheel=3}, {x=3000, y=1300}}
local LAMINA = {{x=3040, y=1900, down=3180}, {x=3330, y=1900}, {x=4880, y=1900}}
local TALLER = {{x=5005, y=2170, down=5010}, {x=5085, y=2280}, {x=5000, y=2390}, {x=5085, y=2500}, {x=4940, y=2500}, {x=4880, y=3000, down=4870}, {x=4110, y=3000}, {x=4000, y=2500, wheel=4}, {x=3400, y=2500}, {x=2960, y=2500, hit='ing1'}}
local TUNEL = {{x=4080, y=3000, down=4110}, {x=4930, y=3000}, {x=4960, y=3000, hit='s2'}, {x=6530, y=3000}, {x=6560, y=3000, hit='ing2'}, {x=6805, y=3000}, {x=6805, y=2890, hop=6805}, {x=6875, y=2780, from=6842}, {x=6700, y=2500, up={6805, -1}},
  {x=5690, y=2500}, {x=5590, y=2500, hit='atajo'}}
local SUBE = {{x=5445, y=2500}, {x=5445, y=2390, hop=5445}, {x=5515, y=2285, from=5482}, {x=5445, y=2150, from=5478}, {x=5515, y=2025, from=5482}, {x=5515, y=1900, hop=5515}, {x=5600, y=1900}}
local FUND = {{x=5800, y=1900}, {x=6000, y=1900, leap='m1', from=5890, cond=function(s) return s.x < 6030 end}, {x=6485, y=1900, leap='pi', cond=function(s, cx) return cx > 6190 end},
  {x=6700, y=1900, leap='m2', from=6530, cond=function(s) return s.x < 6660 end}, {x=7100, y=1850, leap='m3', cond=function(s, cx) return cx > 6850 and s.y > 1820 end}, {x=7310, y=1900, from=false}, {x=7480, y=1900}}
local ARRIBA = {{x=7505, y=1900}, {x=7505, y=1770, hop=7505}, {x=7575, y=1650, from=7542}, {x=7505, y=1530, from=7538}, {x=7575, y=1400, from=7542}, {x=7680, y=1200, up={7575, 1}}, {x=7740, y=1200, hit='ing3'}}
local BAJA = {{x=7490, y=1530, down=7490}, {x=7590, y=1650}, {x=7490, y=1770}, {x=7590, y=1900}}
local FIN = {{x=7850, y=1900}, {x=8130, y=1900}, {x=8600, y=1900, duel=true}, {x=ARCON, y=1900, wait='c11_recibos'}, {x=9990, y=2290}, {x=9870, y=2500}, {x=9450, y=2500}, {x=9235, y=2500, from=9400}, {x=9020, y=2460}, {x=8805, y=2500}, {x=8560, y=2500}, {x=8200, y=2500}, {x=7990, y=3000, down=7990}, {x=10300, y=3000}, {x=10900, y=3000}}
C.routes = {
  tunel = SA.join(ENTRA, LAMINA, TALLER, TUNEL, SUBE, FUND, ARRIBA, BAJA, FIN),
  -- comprueba que se puede deshacer lo andado: de la planta baja a las máquinas y por la claraboya otra vez al tejado
  vuelta = SA.join(ENTRA, LAMINA, {{x=5005, y=2170, down=5010}, {x=5085, y=2280}, {x=5000, y=2390}, {x=5085, y=2500}, {x=5005, y=2390, hop=5005}, {x=5075, y=2280, from=5042}, {x=5005, y=2170, from=5038}, {x=4880, y=1900, up={5040, -1}},
    {x=3260, y=1900}, {x=3145, y=1900}, {x=3145, y=1780, hop=3145}, {x=3215, y=1660, from=3182}, {x=3145, y=1540, from=3178}, {x=3300, y=1300, up={3180, 1}}}),
  desvan = SA.join(ENTRA, {{x=5150, y=1300}, {x=5480, y=1200}, {x=5900, y=1200}, {x=6730, y=1200, shim=5960}, {x=7360, y=1200}, {x=7670, y=1200}, {x=7740, y=1200, hit='ing3'}, }, BAJA,
    {{x=7300, y=1900}, {x=7100, y=1850, leap='m3', from=7275, cond=function(s) return s.y > 1850 end}, {x=6700, y=1900, leap='m2', cond=function(s) return s.x > 6800 end}, {x=6485, y=1900, leap='pi', cond=function(s, cx) return cx < 6720 end},
      {x=6100, y=1900, leap='m1', from=6440, cond=function(s) return s.x > 6180 end}, {x=5860, y=1900}, {x=5600, y=1900}, {x=5300, y=1900}, {x=5150, y=1900}}, TALLER, TUNEL, SUBE, FUND, FIN),
}
function C.bot(G, I)
  local p, L = G.p, G.L
  if p.dead then return true end
  local R = C.routes[os.getenv('RUTA') or 'tunel']
  local w = R[C.wp]
  if not w then I.mx = 0; return true end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  I.mx = 0; I.jump = true
  if C.fin == 'talk' then return true end
  if not w.duel then CS.recover(C, G, R); w = R[C.wp] end
  if w.duel then if C.fin == 'free' then C.wp = C.wp + 1; return true end
    if C.duel and C.nuno and H.hunt(G, I, function(e) return e == C.nuno end) then return true end
    if not C.duel then I.mx = 1; return true end
    return SA.bot(C, G, I, {[C.wp]={x=pcx, y=feet, wait='nunca'}}) end
  -- las ruedas
  if w.wheel then
    if p.hang then I.mx = p.hang.d; return true end
    if p.ground and w.wheel == 4 and feet > 3050 then I.mx = pcx < 4560 and -1 or 1; I.jumpP = pcx < 4230 or pcx > 4800; return true end       -- en el agua del pozo
    if p.ground and abs(feet - w.y) < 4 and not (p.support and p.support.wheel) and abs(pcx - w.x) < 120 then C.wp = C.wp + 1; C.tgt = nil; return true end
    if not p.ground and C.tgt then
      local d = C.tgt.x + C.tgt.w/2 - pcx
      I.mx = abs(d) > 14 and (d > 0 and 1 or -1) or 0; I.jump = p.vy < 0 or C.tgt.far
      if C.tgt.far and p.vy > -40 and p.jumps > 0 and feet > w.y - 60 then I.jumpP = true end
      return true
    end
    if p.ground then C.tgt = nil end
    local s = p.support
    if p.ground and s and s.wheel then
      local q = L.wheels[s.wheel]
      local d = s.x + s.w/2 - pcx
      I.mx = abs(d) > 14 and (d > 0 and 1 or -1) or 0; I.jump = false
      if q.big then
        if s.x + s.w/2 < q.cx and s.y < w.y + 10 then C.tgt = {x=w.x - 20, w=40, far=true}; I.mx = -1; I.jumpP = true; I.jump = true end
        return true
      end
      local dst
      if q.to ~= 3 then dst = {x=q.to[1], w=80, y=q.to[2]}
      else
        local v = L.wheels[3]
        for _, r in ipairs(v.p) do
          local m = r.move
          local an = (m.a or 0) + (m.ph + 0.6/m.T)*2*math.pi
          local qx, qy = v.cx + math.cos(an)*m.R, v.cy + math.sin(an)*m.R
          if qx < v.cx - 90 and qy > s.y - 80 and qy < s.y + 60 then dst = r end
        end
      end
      if dst and s.x + s.w/2 > q.cx + q.R*0.5 and s.y < dst.y + 120 then C.tgt = dst; I.mx = 1; I.jumpP = true; I.jump = true end
      return true
    end
    for i, q in ipairs(L.wheels) do
      if q.from and p.ground and abs(feet - q.from[2]) < 4 and abs(pcx - q.from[1]) < 420 and (not q.on or G.flags[q.on]) and not (i == 4 and w.wheel ~= 4) then
        if pcx < q.from[1] - 20 then I.mx = 1; return true end
        for _, r in ipairs(q.p) do
          if r.x + r.w/2 < q.cx - q.R*0.55 and r.y > feet - (q.big and 190 or 90) and r.y < feet + 40 then C.tgt = r; I.mx = 1; I.jumpP = true; I.jump = true; return true end
        end
        return true
      end
    end
    return true
  end
  -- lo que quema o aplasta: esperar a que toque
  local dir = (w.x > pcx and 1 or -1)
  if p.ground and not w.down then
    for _, tr in ipairs(L.traps) do
      local a = (tr.x - pcx)*dir
      if tr.kind == 'hammer' and a > 20 and a < 170 and abs(feet - 1900) < 10 then local u = (G.t/tr.T + (tr.ph or 0)) % 1; if not (u > 0.8 or u < 0.15) then return true end end
    end
    for _, j in ipairs(JETS) do local a = (j.x - pcx)*dir; if a > 30 and a < 130 and abs(feet - j.y) < 10 then local _, u = jetOn(j, G.t); if not (u > JON and u < 0.8) then return true end end end
    for _, j in ipairs(VENTS) do local a = (j.x - pcx)*dir; if a > 30 and a < 130 and abs(feet - VY) < 10 then local _, u = ventOn(j, G.t); if not (u > VON and u < 0.8) then return true end end end
    if C.front then for _, f in ipairs(FLAMES) do local a = dir > 0 and f[1] - pcx or pcx - f[2]; if a > 0 and a < 60 and abs(feet - f[3]) < 10 then I.mx = dir; I.jumpP = true; return true end end end
    -- la compuerta: cortar y correr
    if pcx > 5030 and pcx < 5100 and abs(feet - 3000) < 6 and dir > 0 then
      if not G.flags.s2 then C.wp = C.wp - 1; return true elseif (L.flows[3].k or 1) > 0.1 then return true end
    end
    if pcx < 5400 and pcx > 5090 and feet > 3050 and not G.flags.s2 then I.mx = -1; I.jumpP = pcx < 5150; return true end
    for _, s in ipairs(L.solids) do if not s.oneway and not s.gone and s.kind ~= 'gate' then local x = pcx + dir*36; if x > s.x and x < s.x + s.w and feet - 20 > s.y and feet - 20 < s.y + s.h and feet - s.y < 130 and abs(w.x - pcx) > 40 then I.mx = dir; I.jumpP = true; return true end end end
  end
  if w.leap then return CS.leap(C, G, I, w) end
  if w.shim and not p.shim and not p.hang then                                        -- la viga del desván
    if p.ground and abs(feet - w.y) < 4 and pcx > w.x - 30 then C.wp = C.wp + 1; return true end
    if p.ground then if pcx < w.shim then I.mx = 1 else I.jumpP = true; I.mx = 1 end else I.mx = 1; if p.vy > -40 and p.jumps > 0 then I.jumpP = true end end
    return true
  end
  local n, st = C.nuno, C.nuno and C.nuno.state
  if n and C.fin then n.state = 'kneel' end                                           -- ya no es enemigo
  local r = SA.bot(C, G, I, R)
  if n and C.fin then n.state = st end
  return r
end

---------------------------------------------------------------- dibujo propio
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end
local function flame(T, A, t, fx, y, i, k)
  local fr = floor(t*9 + i*1.7) % 4 + 1
  local w = (95 + 40*abs(sin(i*2.3)))*k
  local flip = (floor(t*4.5 + i) % 2 == 0) and 1 or -1
  T.spr('fl'..fr, fx, y + 8, w*flip, w*0.92*(0.92 + 0.08*sin(t*13 + i)), 0.5, 1)
  glow(A, fx, y - w*0.45, w*1.5, 0.16 + 0.04*sin(t*11 + i), 1, 0.5, 0.15)
end

local FONDO = {
  laminado={'fondo_laminado', arriba=0, abajo=0.2, m=0.95}, fundicion={'fondo_fundicion', arriba=0, abajo=0.185, m=0.9}, recibos={'fondo_recibos', arriba=0, abajo=0.19, m=1.05},
  tunel={'fondo_canal', arriba=0, abajo=0.22, y1=3080, m=1.05},
  taller={'fondo_cunos', arriba=0, abajo=0.25, m=1.05}, pozo={'fondo_pozorueda', x0=4060, x1=5200, y0=2060, y1=3080, arriba=0, abajo=0.03, modo='centro', asp=1, m=1}, almacen={'fondo_plata', arriba=0, abajo=0.21, m=1.05}, desvan={'fondo_fuelles', arriba=0, abajo=0.24, m=1},
  sacos={'fondo_sacos', arriba=0, abajo=0.21, m=1.05}, desague={'fondo_desague', arriba=0, abajo=0.15, m=1.15}, torre={'fondo_caracol', modo='alta', m=0.75},
}
C.FONDO = FONDO
local STONE = {0.5, 0.47, 0.44}
local MAT = {
  style=function(s) return 'stone', 0.5 end,
  lip=function(a, b, y, sky)
    if sky and y == 1300 then                                          -- el tejado de la casa: teja y alero
      K.strip('tiles', a, y - 4, b - a, 34, 1, a); K.strip('eave', a, y + 26, b - a, 22, 0.9, a)
    elseif sky then K.strip('coping', a, y - 3, b - a, 30, 0.85, a)
    else K.strip('jcourse', a, y + 14, b - a, 30, 0.7, a); K.strip('jflag', a, y - 3, b - a, 24, 1, a) end
  end,
  roof=function(a, b, y) K.strip('jceil', a, y - 12, b - a, 34, 0.8, a) end,
}

function C.back(G, E, t, A)
  local T, v, L = K.tb, K.view, G.L
  local function on(a, b, y0, y1) return v.x1 > a and v.x0 < b and (not y0 or (v.y1 > y0 and v.y0 < y1)) end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.85) end
  CS.rooms(G, FONDO)
  CS.masses(G, MAT)
  if on(0, 2800, 400, 1900) then P('winch', 640, 1604, 150, nil, 0.85) end
  if on(2800, 5200, 800, 1340) then                                            -- el tejado: chimeneas y humo
    for _, x in ipairs{3800, 4560} do K.chimney(x - 40, 1304, 80, 74, x) end
  end
  if on(2900, 5200, 1440, 1900) then
    for _, tr in ipairs(L.traps) do P('anvil', tr.x, 1902, 124, 46, 0.8) end
    P('silver3', 3300, 1902, nil, 110); P('mill', 4680, 1902, 190, nil, 0.85); P('coinbench', 4480, 1902, 150, nil, 0.85)
  end
  if on(2900, 4060, 2160, 2500) then
    P('winch', 3250, 2502, -150); P('coinbench', 3640, 2502, 180); P('anvil', 3470, 2502, 90); P('crates3', 3930, 2502, 130); P('silver3', 3120, 2502, nil, 100)
  end
  if on(5380, 7000, 2180, 2500) then
    P('ingots', 5730, 2502, nil, 96); P('jcrate', 5950, 2502, 110); P('jcrate', 6075, 2502, 110); P('crate1', 6010, 2422, 90); P('mstrongbox', 6340, 2502, 130); P('mstrongbox', 6340, 2402, 90); P('silver3', 6560, 2502, nil, 120); P('ingots', 6955, 2502, nil, 90)
  end
  if on(5360, 7900, 1300, 1900) then
    P('furnace', 5740, 1904, nil, 200, 0.95); P('furnace', 7780, 1904, nil, 210, 0.95); P('mbellows', 7660, 1904, 130, nil, 0.9)
    CS.glow(A, 5740, 1830, 170, 0.18 + 0.04*sin(t*7)); CS.glow(A, 7780, 1830, 170, 0.18 + 0.04*sin(t*7 + 2))
  end
  if on(5360, 7900, 880, 1200) then
    -- los fuelles grandes respiran: suben y bajan con el agua
    for i, x in ipairs{5830, 7220, 7640} do
      local k = sin(t*1.7 + i*1.9)
      T.spr('mbellows', x, 1202, i == 1 and -170 or 170, 138*(1 + 0.16*k), 0.5, 1, 0, 1, 0.9)
    end
    P('coal', 5440, 1202, 90); P('coal', 7030, 1202, 90)
  end
  if on(8060, 9700, 1480, 1900) then
    P('coinbench', 8560, 1904, 190); P('mstrongbox', 8290, 1904, 130); P('ledgers', 8730, 1902, 110); P('mstrongbox', 9160, 1904, -130); P('ledgers', 9270, 1902, 100)
    P(C.fin and C.fin ~= 'talk' and 'strongopen' or 'mstrongbox', ARCON, 1904, 160, nil, 1)
  end
  if on(7900, 9820, 2160, 2500) then P('jsacks', 9720, 2502, 130); P('jsacks', 8480, 2502, 130); P('ingots', 8180, 2502, nil, 90); P('crates3', 9500, 2502, 120) end
  if on(7900, 10400, 2700, 3000) then P('grate', 10330, 3002, 130, nil, 0.7); P('rubble', 8980, 3002, 150, nil, 0.7) end
end

local function wheel(G, w, A, t)
  local a = (w.p[1].move.a or 0) + (w.ph or 0)*2*math.pi
  local d = (w.R + 24)*2
  if w.big and K.tb.spr('granrueda', w.cx, w.cy, d, d, 0.5, 0.5, a, 1, 0.95) then return end
  K.tb.spr('mwheel', w.cx, w.cy, d, d, 0.5, 0.5, a, 1, 0.9)
  K.tb.spr('mstand', w.cx, w.cy - 34, w.big and 260 or 180, w.big and 450 or 310, 0.5, 0, 0, 1, 0.75)
end
local function water(G, z, y, y1, t, k)
  lg.setColor(0.13, 0.3, 0.42, 0.62); lg.rectangle('fill', z.x0 - 4, y, z.x1 - z.x0 + 8, y1 - y)
  lg.setColor(0.7, 0.86, 0.95, 0.4); lg.rectangle('fill', z.x0 - 4, y, z.x1 - z.x0 + 8, 2)
  for i = 0, 22 do
    local len = 40 + (i*37 % 50)
    local sx = z.x1 - ((t*(-z.v)*1.1 + i*97) % (z.x1 - z.x0))
    local a0 = max(z.x0, sx - len)
    lg.setColor(0.85, 0.94, 1, 0.3*k); lg.ellipse('fill', (a0 + sx)/2, y + 6 + (i*53 % max(10, y1 - y - 12)), (sx - a0)/2, 2.2)
  end
end
local function chain(x, y0, y1)
  local b = K.box and K.box.chain
  if not b then return end
  local sx = 14/b[3]; local n = max(1, floor((y1 - y0)/(b[4]*sx) + 0.5))
  lg.setColor(0.8, 0.8, 0.8)
  for k = 0, n-1 do lg.draw(K.img.chain, K.oq.chain, x, y0 + k*(y1 - y0)/n, 0, sx, (y1 - y0)/n/b[4], b[3]/2, 0) end
end


-- lengua de fuego que sale del suelo: el aviso (ascuas) y el chorro
local function vent(T, A, t, j)
  local yes, u = ventOn(j, t)
  T.spr('kgrate', j.x, VY + 8, 84, 22, 0.5, 1, 0, 1, 0.9)
  if not T.spr('kgrate', j.x, VY + 8, 84, 22, 0.5, 1, 0, 1, 0.9) then lg.setColor(0.08, 0.06, 0.06); lg.rectangle('fill', j.x - 40, VY - 3, 80, 10, 3, 3) end
  CS.glow(A, j.x, VY - 4, 60, (u > 0.8 and 0.5 or 0.16) + 0.05*sin(t*9))
  if yes then
    local k = min(1, u/0.07)*(u > VON - 0.05 and (VON - u)/0.05 or 1)
    for i = 0, 3 do local fr = (floor(t*14) + i) % 4 + 1; T.spr('fl'..fr, j.x + sin(t*21 + i*2)*5, VY + 6 - i*44*k, (78 - i*9)*(i % 2 == 0 and 1 or -1), 96*k, 0.5, 1) end
    CS.glow(A, j.x, VY - 90, 170, 0.34*k, 1, 0.55, 0.2)
  end
end

local TIPS = {
  {x=980, y=1600, txt='Sube a una pala por la izquierda: la rueda te lleva al otro lado'},
  {x=3180, y=1300, txt='Por la claraboya se baja a las máquinas; al fondo del tejado se entra al desván'},
  {x=3400, y=1900, txt='Los mazos caen a compás: pasa en cuanto suban'},
  {x=5090, y=1900, txt='Déjate caer por el hueco: abajo está la rueda grande'},
  {x=4110, y=3000, txt='La rueda te sube: salta a la izquierda, al taller, o déjate llevar al otro lado'},
  {x=4990, y=3000, txt='Con la compuerta abierta, la corriente no deja pasar. Corta la soga y corre'},
  {x=5600, y=1900, txt='El metal cae en chorros. Espera a que se corten'},
  {x=5900, y=1200, txt='Salta a la viga y cruza colgado sobre las brasas'},
  {x=7860, y=1900, cond=function(G) return C.locks(G) < 3 end, txt='Tres cerrojos. Cada uno se abre en un sitio distinto de la casa, con su misma marca'},
  {x=5230, y=2500, flag='atajo', txt='Esta reja solo se abre desde el otro lado'},
}

function C.draw(G, E, t, A, x0, x1)
  local T, p, L = K.tb, G.p, G.L
  local v = K.view
  local function on(a, b, y0, y1) return x1 > a and x0 < b and (not y0 or (v.y1 > y0 and v.y0 < y1)) end
  for _, w in ipairs(L.wheels) do if on(w.cx - w.R - 120, w.cx + w.R + 120, w.cy - w.R - 100, w.cy + w.R + 200) then wheel(G, w, A, t) end end
  for _, s in ipairs(L.solids) do
    if s.pala and on(s.x, s.x + s.w, s.y - 20, s.y + 40) then                          -- el cajón de cada pala, derecho, para que se vea dónde pisar
      K.strip('plank', s.x, s.y, s.w, 13, 1.05, 0); lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', s.x + 4, s.y + 13, s.w - 8, 4); lg.setColor(1, 0.9, 0.7, 0.35); lg.rectangle('fill', s.x, s.y, s.w, 2)
    elseif s.crumble and not s.gone and on(s.x, s.x + s.w, s.y - 20, s.y + 40) then        -- tablas sueltas: tiemblan antes de caer
      local j = s.ct and 2*sin(t*60) or 0
      K.strip('plank', s.x + j, s.y, s.w, 18, 0.95, s.x); lg.setColor(0, 0, 0, 0.45); lg.rectangle('fill', s.x + j, s.y + 15, s.w, 3); K.ropeLine(s.x + 14 + j, s.y + 4, s.x + 14, 2160, 4, 1); K.ropeLine(s.x + s.w - 14 + j, s.y + 4, s.x + s.w - 14, 2160, 4, 1)
    elseif s.pilar and on(s.x, s.x + s.w, s.y - 20, s.y + 220) then
      K.wall(s.x, s.y, s.w, s.h, 'stone', 5); lg.setColor(0.9, 0.35, 0.08, 0.25); lg.rectangle('fill', s.x, s.y + 90, s.w, s.h - 90); K.strip('coping', s.x - 8, s.y - 3, s.w + 16, 26, 0.95, 0)
    end
  end
  -- el agua de los canales
  if on(1000, 2900, 1500, 1900) then
    water(G, L.flows[1], 1712, 1802, t, 1); water(G, L.flows[2], 1712, 1802, t, G.flags.s1 and 1 or 0.35)
  end
  if on(4060, 7100, 2700, 3100) then
    local k = L.flows[3].k or 1
    if k > 0.03 then water(G, L.flows[3], 3084 - 112*k, 3082, t, k) end
    water(G, {x0=4174, x1=4846, v=-200}, 3084 - 62*(0.3 + 0.7*k), 3082, t, k)
    if k > 0.1 and G.flags.s1 then                                                     -- la caída que mueve la rueda grande
      lg.setColor(0.7, 0.86, 0.95, 0.34*k); for i = 0, 7 do local q = (t*1.6 + i/8) % 1; lg.ellipse('fill', 4206 + sin(i*5)*14, 2420 + q*600, 7, 46) end
    end
  end
  -- compuertas y sogas
  for _, lv in ipairs(L.levers) do
    if lv.candle and on(lv.x - 300, lv.x + 300, lv.y - 300, lv.y + 200) then
      local up = G.flags[lv.id]
      local one = lv.id == 's1'
      local gx, fy, fl, top = one and 1925 or 5105, one and 1720 or 3070, one and 1600 or 3000, one and 1402 or 2760
      local lift = one and (up and 110 or 0) or (up and 0 or 110)
      T.spr('msluice', gx, fy - lift, 130, 168, 0.5, 1)
      K.fill('wood', lv.x - 10, top + 8, 20, fl - top - 8, 'wood', 0.8, 0, 0, 256); K.fill('wood', min(lv.x, gx) - 10, top, abs(gx - lv.x) + 20, 16, 'wood', 0.9, 0, 0, 256)
      K.ropeLine(gx, top + 16, gx, fy - lift - 146, 7, 1); if not up then K.ropeLine(lv.x + 18, top + 16, lv.x + 18, lv.y + 24, 9, 1); CS.glow(A, lv.x + 14, lv.y - 10, 46 + 6*sin(t*4), 0.4) end
      if up and not one and G.flagT.s2 then
        lg.setColor(0.05, 0.03, 0.05, 0.75); lg.rectangle('fill', p.x + p.w/2 - 45, p.y - 34, 90, 10, 3, 3)
        lg.setColor(0.4, 0.75, 0.95); lg.rectangle('fill', p.x + p.w/2 - 43, p.y - 32, 86*G.flagT.s2/FLOWT, 6, 2, 2)
      end
    end
  end
  -- mazos
  for _, tr in ipairs(L.traps) do
    if on(tr.x - 200, tr.x + 200, 1400, 1950) then
      local y = tr.y + (tr.hy or 0)
      K.fill('wood', tr.x - 14, 1440, 28, max(1, y - 150 - 1440), 'wood', 0.9, 0, 0, 256)
      CS.clip(tr.x - 120, 1440, tr.x + 120, 1960, function() T.spr('mhammer', tr.x, y + 2, tr.w + 26, 200, 0.5, 1) end)
    end
  end
  -- metal fundido: foso, chorros y las plataformas que cuelgan de cadenas
  do
    local q = PITS[1]
    if on(q[1], q[2], 1800, 2120) then
      CS.clip(q[1], q[3], q[2], 2100, function()
        lg.setColor(0.95, 0.42, 0.08); lg.rectangle('fill', q[1], q[3] + 10, q[2] - q[1], 120)
        lg.setColor(1, 0.6, 0.18); for x = q[1], q[2], 60 do lg.ellipse('fill', x + 30, q[3] + 10 + 3*sin(t*2 + x), 34, 7) end
        for i = 0, 26 do                                                               -- costras que derivan y vetas más claras
          local x = q[1] + (i*157 + t*(7 + i % 4*3)) % (q[2] - q[1]); local y = q[3] + 26 + (i*31 % 60)
          if i % 3 == 0 then lg.setColor(1, 0.72, 0.3, 0.5); lg.ellipse('fill', x, y, 40 + i % 5*8, 3) else lg.setColor(0.36, 0.1, 0.04, 0.75); lg.ellipse('fill', x, y, 22 + i % 5*9, 4 + i % 3*2) end
        end
      end)
      for x = floor(max(q[1], x0)/200)*200, min(q[2], x1), 200 do if x > q[1] and x < q[2] - 60 then CS.glow(A, x + 30, q[3], 240, 0.2 + 0.04*sin(t*3 + x)) end end
    end
    q = PITS[2]
    if on(q[1], q[2], 2400, 2640) and C.front then for x = q[1] + 30, q[2] - 20, 60 do flame(T, A, t, x, 2614, x*0.1, 1.5) end end
  end
  for _, s in ipairs(L.solids) do if s.ladle and on(s.x, s.x + s.w, 1300, 2000) then chain(s.x + 14, 1300, s.y + 2); chain(s.x + s.w - 14, 1300, s.y + 2); T.spr('tray', s.x + s.w/2, s.y - 8, s.w + 26, 44, 0.5, 0) end end
  if on(5360, 7900, 1300, 1950) then
  for _, j in ipairs(JETS) do
    if on(j.x - 200, j.x + 200) then
      -- un caldero colgado que vuelca el metal: chorro irregular, con gotas y salpicaduras
      local yes, u = jetOn(j, t)
      local top = j.y - JH
      chain(j.x - 40, 1300, top - 60)
      T.spr('ladle', j.x - 34, top + 14, 118, nil, 0.5, 1, yes and 0.7*min(1, u/0.06) or (u > 0.85 and 0.7*(u - 0.85)/0.15 or 0), 1, 0.9)
      if yes then
        local g = min(1, u/0.08); local cut = u > JON - 0.06 and (u - JON + 0.06)/0.06 or 0
        local y0, y1 = top + JH*cut, top + JH*g
        for pass = 1, 3 do
          lg.setColor(({{0.75, 0.22, 0.05, 0.9}, {0.98, 0.5, 0.12, 1}, {1, 0.8, 0.42, 0.9}})[pass])
          for y = y0, y1 - 8, 8 do
            local k = (y - top)/JH
            local w = (9 + 3*sin(y*0.05 - t*17) + 2*sin(y*0.13 - t*29))*(1.1 - 0.35*k)*({1.5, 1, 0.42})[pass]
            lg.ellipse('fill', j.x + 3*sin(y*0.03 - t*9) + 4*(1 - k), y + 5, w, 9)
          end
        end
        for i = 0, 7 do
          local q = (t*2.2 + i*0.37) % 1; local dir = i % 2 == 0 and 1 or -1
          lg.setColor(1, 0.65, 0.2, 1 - q); lg.circle('fill', j.x + dir*(10 + 46*q*(0.6 + 0.1*(i % 5))), j.y - 60*q*(1 - q)*2.4, 3.2*(1 - q*0.6))
        end
        glow(A, j.x, j.y - 16, 110, 0.32); glow(A, j.x, j.y - 170, 130, 0.14)
      end
      lg.setColor(1, 0.45, 0.12, 0.5); lg.ellipse('fill', j.x, j.y + 1, 38, 5)
    end
  end
  end
  -- el desván: brasas bajo la viga y bocas de fuego
  if on(5800, 7100, 900, 1240) then
    for _, h in ipairs(L.hazards) do
      for x = h.x + 30, h.x + h.w - 20, 62 do T.spr('embers', x, h.y + 24, 84, 26 + 3*sin(t*3 + x), 0.5, 1) end
      for x = h.x + 80, h.x + h.w, 160 do CS.glow(A, x, h.y + 6, 120, 0.2 + 0.05*sin(t*3 + x)) end
    end
    for _, j in ipairs(VENTS) do vent(T, A, t, j) end
  end
  -- los recibos
  if C.fin == 'free' then CS.glow(A, ARCON, 1850, 90 + 8*sin(t*4), 0.5) end
  -- la viga de la salida: primero en su sitio, luego sobre los hombros de Nuño y al fin en el suelo
  if on(9600, 9900, 1600, 2000) then
    local y, r = 1776, 0
    if C.fell then y, r = 1876, 0.12 elseif C.fin == 'fire' then y = 1796 + 2*sin(t*20) end
    lg.push(); lg.translate(BEAM, y); lg.rotate(r); K.fill('wood', -90, 0, 190, 30, 'wood', 0.9, 0, 0, 256); lg.pop()
    if C.fell then T.spr('rubble', BEAM + 10, 1902, 170, nil, 0.5, 1) end
    if C.fin == 'fire' then flame(T, A, t, BEAM + 50, y, 3, 0.6); flame(T, A, t, BEAM - 60, y, 5, 0.6) end
  end
  -- el incendio
  if C.front then
    for s = floor((C.front - 2400)/54)*54, C.front, 54 do
      local fx, fy = spot(s)
      if fx and fx > x0 - 80 and fx < x1 + 80 and fx > 8080 and not (fy == 2500 and fx > 8660 and fx < 9380) then flame(T, A, t, fx, fy, fx*0.13, min(2.1, 0.7 + (C.front - s)/380)) end
    end
    for _, f in ipairs(FLAMES) do if on(f[1] - 100, f[2] + 100, f[3] - 300, f[3] + 100) then for fx = f[1] + 18, f[2] - 10, 36 do flame(T, A, t, fx, f[3], fx*0.11, 0.85) end end end
    for _, r in ipairs{{8060, 9700, 1480}, {7900, 9820, 2160}, {7900, 10400, 2700}} do                         -- humo pegado al techo
      if v.y1 > r[3] and v.y0 < r[3] + 200 then for i = 0, 9 do local sx = ((i*173 + t*40) % 1500) + x0 - 60; if sx > r[1] + 120 and sx < r[2] - 120 then T.spr(i % 2 == 0 and 'smoke1' or 'smoke2', sx, r[3] + 70 + 14*sin(t + i), 250, 130, 0.5, 0.5, 0, 0.4, 0.5) end end end
    end
  elseif C.fin == 'talk' and C.smoke or C.fin == 'free' then
    for fx = 8100, 8420, 54 do flame(T, A, t, fx, 1900, fx*0.13, 1) end
  end
  -- cada palanca y su reja, la misma marca
  for _, lv in ipairs(L.levers) do CS.mark(A, MARK[lv.id], lv.x, lv.y - 78, x0, x1, G.flags[lv.id]) end
  for _, s in ipairs(L.solids) do if s.kind == 'gate' and s.lever and MARK[s.lever] then CS.mark(A, MARK[s.lever], s.x + 20 + (s.lever == 'ing1' and -8 or s.lever == 'ing3' and 8 or 0), (s.by or s.y) - 26, x0, x1, s.open) end end
  CS.tips(G, TIPS)
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

function C.overlay(G, E, t, A)
  if C.nuno and not C.fin and abs(G.p.x - C.nuno.x) < 800 and abs(G.p.y - C.nuno.y) < 100 then return end             -- ahí va la barra de Nuño
  CS.overlay(C, G, A, not C.fin and G.p.x > 2800 and 'cerrojos de la cámara '..C.locks(G)..'/3' or nil)
end
return C
