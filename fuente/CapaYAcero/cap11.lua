-- Capítulo 11: El Ingenio. Guion, sucesos y dibujo propio sobre ingenio.lua (ver escena.lua).
-- Reglas del capítulo: Nuño nunca hiere por la espalda; por fin cuenta por qué no volvió; muere sujetando la salida para que
-- los recibos no ardan. Es el diecisiete de la lista, y su nombre (el último de los tres) se recoge al dejarlo atrás.
-- Mecánica nueva: las ruedas de agua (L.wheels) y sus compuertas: con agua giran y te suben; sin agua se paran, pero se puede cruzar el canal.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local C = {}
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, NU, GU = 'MONTIEL', 'LA URRACA', 'NUÑO', 'GUARDA'
local say = H.say

C.names = {
  {id='c11_ayala', x=5275, y=180, name='Sebastián Ayala', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c11_cano', x=10595, y=-10, name='Lucas Cano', role='Barbero de la compañía.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c11_nuno', x=13430, y=280, name='Nuño Salcedo', role='Alférez. El diecisiete de la lista.', txt='Murió en Segovia, sujetando la salida.'},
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
local JETS = {{x=8260, y=330, T=3, ph=0}, {x=9125, y=330, T=2.8, ph=0.4}, {x=10080, y=330, T=2.6, ph=0.2}}     -- chorros de metal
local JH = 300                                         -- altura del caldero
local JON = 0.42                                       -- parte del ciclo en que cae
local FLAMES = {{13560, 13640}, {14080, 14170}, {14300, 14390}, {15420, 15510}, {15660, 15750}}                -- fuego en el suelo de la huida
local PITS = {{8560, 9900, 510}, {13700, 13860, 520}, {14500, 15220, 520}}
local BEAM = 13000

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='salida', x0=150, x1=640, y0=510, y1=530, fn=function(G, E)
    E.say{{U, 'La puerta está tomada. Pero las ruedas suben hasta el tejado.'}, {M, 'Pues subiré con ellas.'}}
    E.setGoal('Cruza el canal sobre la rueda', {x=1310, y=330}, 'Rueda')
  end},
  {id='compuerta', x0=1570, x1=1880, y0=510, y1=530, fn=function(G, E)
    if G.flags.s1 then return end
    E.setGoal('Corta la soga de la compuerta para que gire la rueda', {x=1730, y=420}, 'Compuerta')
  end},
  {id='tejado', x0=2810, x1=3050, y0=210, y1=230, fn=function(G, E)
    E.setGoal('Entra en la sala de las máquinas', {x=3400, y=460}, 'Máquinas')
  end},
  {id='maquinas', x0=3100, x1=3900, y0=510, y1=530, fn=function(G, E)
    E.say{{GU, '¡Gente en la nave! ¡A él!'}}
    E.setGoal('Cruza bajo los mazos', {x=5520, y=460}, 'Túnel')
  end},
  {id='tunel', x0=5600, x1=5900, y0=510, y1=530, fn=function(G, E)
    E.setGoal('Corta el agua y corre: vuelve enseguida', {x=5830, y=420}, 'Compuerta')
  end},
  {id='rueda3', x0=7350, x1=7500, y0=590, y1=610, fn=function(G, E)
    E.setGoal('Cuando vuelva el agua, sube con la rueda', {x=8060, y=280}, 'Fundición')
  end},
  {id='fundicion', x0=8010, x1=8240, y0=320, y1=340, fn=function(G, E)
    E.setGoal('Cruza la fundición', {x=10880, y=280}, 'Cámara')
  end},
  {id='duelo', x0=11300, x1=11700, y0=320, y1=340, fn=function(G, E)
    C.duel = true
    E.q = {}; E.say{{NU, 'Otra vez tú, mi capitán.'}, {M, 'Vengo a por los recibos.'}, {NU, 'Entonces hay que pelear.'}}
    E.setGoal('Bátete con Nuño: solo se le hiere tras pararle la espada')
  end},
  {id='recibos', x0=12420, x1=12700, y0=320, y1=340, cond=function() return C.fin == 'free' end, fn=function(G, E)
    G.flags.c11_recibos = true; S.play('check', 0.6, 0.8); S.play('crumble', 0.8, 0.8); G.shake = 12
    C.fin = 'fire'; C.front = 11500
    E.q = {}; E.say{{M, '¡Los tengo!'}, {NU, '¡Por aquí! ¡Yo sujeto la viga!'}}
    E.setGoal('Corre: el fuego viene detrás', {x=15980, y=280}, 'Salida')
  end},
  {id='viga', x0=13090, x1=13400, y0=320, y1=340, cond=function() return C.fin == 'fire' end, fn=function(G, E)
    E.q = {}; E.say{{M, '¡Ven conmigo!'}, {NU, 'Si la suelto, se cae todo.'}, {NU, 'Diecisiete, mi capitán. Yo era el diecisiete.'}}
  end},
  {id='fuera', x0=16150, x1=16700, y0=510, y1=530, fn=function(G, E)
    C.front = nil; C.out = true; E.q = {}; E.line = nil; E.setGoal(nil)
    H.put(G.p, 16420, 520, 1); H.put(C.urraca, 16520, 520, -1)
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
    if lv.id == 's1' then S.play('splash', 0.7); S.play('gate', 0.6); E.setGoal('Sube de rueda en rueda hasta el tejado', {x=2920, y=170}, 'Tejado')
    elseif lv.id == 's2' then G.flagT.s2 = FLOWT; S.play('gate', 0.9); if E.once('corta') then E.note('Sin agua, la rueda del fondo también se para', 4) end end
  end,
  lesson = function(G, E, e) if E.once('leccion') then E.note('Para su estocada (PARAR) y contesta', 4) end end,
  down = function(G, E, e) if e == C.nuno then truth(G, E) end end,
  respawn = function(G, E, full)
    if C.front then C.front = min(C.front, G.p.x - 1000) end
    if not C.fin then C.duel = false; E.seen.duelo = nil end
  end,
  door = function() return true end,
}

C.allNames = H.allNames
function C.setup(G, E)
  E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', 330, 520, 'idle', -1)
  C.nuno = nil
  for _, e in ipairs(G.enemies) do if e.sub == 'nuno' then C.nuno = e; e.tag = nil end end
  C.fin, C.front, C.duel, C.burnT, C.out, C.tgt = nil, nil, false, 0, nil, nil
  E.setGoal('Habla con la Urraca')
end

local function jetOn(j, t) local u = (t/j.T + j.ph) % 1; return u < JON, u end
local function shiftIn(G) return G.p.x > 13040 end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  C.burnT = max(0, C.burnT - dt)
  if pcx > 1100 and C.urraca and not C.out then C.urraca.hidden = pcx < 15000; if pcx > 15000 and C.urraca.x < 15000 then H.put(C.urraca, 16620, 520, -1) end end

  if C.front then H.scene('emboscada', 'incendio') elseif C.duel then H.scene('duelo', 'forja') elseif pcx > 15900 then H.scene('serrana', 'waves') else H.scene('ingenio', pcx > 8000 and 'forja' or 'ingenio') end
  for i, e in ipairs(G.enemies) do if e.kind == 'guard' and not e.skin and not e.sub and i % 3 > 0 then e.skin = 'monedero' end end

  -- al agua del canal
  for _, z in ipairs(L.flows) do
    if pcx > z.x0 and pcx < z.x1 and feet > z.y1 - 60 and not C.wet then C.wet = true; if (z.k or 1) > 0.3 then S.play('splash', 0.6) end end
  end
  if feet < 600 then C.wet = nil end

  -- metal fundido: los chorros y el foso
  for _, j in ipairs(JETS) do
    local on, u = jetOn(j, G.t)
    if on and u < 0.03 and abs(j.x - pcx) < 700 and not j.s then j.s = true; S.play('metal', 0.5) elseif not on then j.s = nil end
    if on and u > 0.04 and not p.dead and p.inv <= 0 and abs(pcx - j.x) < 34 and feet > j.y - JH + 40 and feet <= j.y + 6 then G.hurt(pcx < j.x and -1 or 1) end
  end
  for _, q in ipairs(PITS) do if pcx > q[1] and pcx < q[2] and feet > q[3] + 40 and p.y < L.killY and not p.dead then p.y = L.killY + 4 end end

  -- el duelo
  local n = C.nuno
  if n and not C.fin then
    if not C.duel then if n.state == 'chase' or n.state == 'windup' then n.state = 'patrol' end; n.vx = 0; n.x = 12000; n.face = pcx < n.x and -1 or 1
    elseif n.hp <= 3 then truth(G, E) end
  elseif n and C.fin == 'talk' then
    n.state = 'talk'; n.vx = 0; n.face = pcx < n.x and -1 or 1
    if #E.q <= 1 and C.front == nil and not C.smoke then C.smoke = true; S.play('crumble', 0.5) end
    if not E.line and not E.q[1] then C.fin = 'free'; E.setGoal('Coge los recibos del arcón', {x=12560, y=280}, 'Recibos') end
  elseif n and C.fin then
    -- Nuño se va a la salida y sujeta la viga hasta el final
    n.state = 'talk'
    local d = BEAM - (n.x + n.w/2)
    if C.fin == 'free' then d = 12830 - (n.x + n.w/2) end
    if abs(d) > 8 then n.face = d > 0 and 1 or -1; n.vx = n.face*380 else n.vx = 0; n.face = 1 end
    if C.fin == 'fire' and C.front and C.front > BEAM - 40 and not C.fell then C.fell = true; n.state = 'dead'; n.gone = true; S.play('crumble', 1, 0.7); G.shake = 16 end
  end

  -- el fuego: corre detrás, nunca a más de media pantalla; hay llamas en el suelo que se saltan
  if C.front then
    C.front = max(C.front + (C.front < BEAM and pcx < 13300 and 150 or 235)*dt, pcx - 1000)
    local burn
    if pcx < C.front then burn = 1 end
    if p.ground then for _, f in ipairs(FLAMES) do if pcx > f[1] and pcx < f[2] then burn = (pcx < (f[1]+f[2])/2) and -1 or 1 end end end
    if burn and C.burnT <= 0 and not p.dead then
      C.burnT = 0.9
      if p.inv <= 0 then G.hurt(burn) end
      if E.once('quema') then E.note('El fuego quema: salta las llamas y no te quedes atrás', 4) end
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
local function named(G, n) for _, s in ipairs(G.L.solids) do if s.name == n then return s end end end
function C.bot(G, I)
  local p = G.p
  if p.dead then return false end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.bar or p.barLast or p.tap or p.shim then return require('soltura').bot(G, I) end
  if p.hang then I.mx = p.hang.d; I.jump = true; return true end
  if C.fin == 'talk' then I.mx = 0; return true end
  if C.duel and C.nuno and H.hunt(G, I, function(e) return e == C.nuno end) then return true end
  -- las ruedas
  local W = G.L.wheels
  if not p.ground and C.tgt then
    local d = C.tgt.x + C.tgt.w/2 - pcx
    I.mx = abs(d) > 14 and (d > 0 and 1 or -1) or 0; I.jump = p.vy < 0
    return true
  end
  if p.ground then C.tgt = nil end
  local s = p.support
  if p.ground and s and s.wheel then
    local w = W[s.wheel]
    local d = s.x + s.w/2 - pcx
    I.mx = abs(d) > 14 and (d > 0 and 1 or -1) or 0; I.jump = false
    local dst
    if type(w.to) == 'string' then local f = named(G, w.to); dst = {x=f.x, w=80, y=f.y}
    else
      local v = W[w.to]
      for _, q in ipairs(v.p) do
        local m = q.move
        local an = (m.a or 0) + (m.ph + 0.6/m.T)*2*math.pi                      -- dónde estará al llegar
        local qx, qy = v.cx + math.cos(an)*m.R, v.cy + math.sin(an)*m.R
        if qx < v.cx - 90 and qy > s.y - 80 and qy < s.y + 60 then dst = q end
      end
    end
    if dst and s.x + s.w/2 > w.cx + w.R*0.5 and s.y < dst.y + 120 then C.tgt = dst; I.mx = 1; I.jumpP = true; I.jump = true end
    return true
  end
  for i, w in ipairs(W) do
    local f = w.from and named(G, w.from)
    if f and p.ground and abs(feet - f.y) < 4 and pcx > f.x + f.w - 50 and pcx < f.x + f.w + 10 and (not w.on or G.flags[w.on]) then
      for _, q in ipairs(w.p) do
        if q.x + q.w/2 < w.cx - w.R*0.6 and q.y > feet - 90 and q.y < feet + 40 and not (w.off and G.flags[w.off]) then C.tgt = q; I.mx = 1; I.jumpP = true; I.jump = true; return true end
      end
      I.mx = 0; I.jump = false; return true
    end
  end
  -- la compuerta: cortar y correr
  local z = G.L.flows[3]
  if p.ground and pcx > 5870 and pcx < 5950 and (z.k or 1) > 0.1 and G.flags.s2 then I.mx = 0; return true end
  if p.ground and pcx > 5840 and pcx < 6000 and not G.flags.s2 then I.mx = -1; I.jump = false; return true end
  for _, tr in ipairs(G.L.traps) do
    if p.ground and tr.x - pcx > 20 and tr.x - pcx < 170 and abs(feet - 520) < 10 then
      local u = (G.t/tr.T + (tr.ph or 0)) % 1
      if not (u > 0.8 or u < 0.15) then I.mx = 0; I.jump = false; return true end
    end
  end
  for _, j in ipairs(JETS) do
    if p.ground and j.x - pcx > 30 and j.x - pcx < 130 and abs(feet - j.y) < 10 then local _, u = jetOn(j, G.t); if not (u > JON and u < 0.8) then I.mx = 0; I.jump = false; return true end end
  end
  if C.front and p.ground then for _, f in ipairs(FLAMES) do if f[1] - pcx > 0 and f[1] - pcx < 60 then I.mx = 1; I.jumpP = true; I.jump = true; return true end end end
  return H.gates(G, I)
end

---------------------------------------------------------------- dibujo propio
local lg = love.graphics
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end
local function flame(T, A, t, fx, y, i, k)
  local fr = floor(t*9 + i*1.7) % 4 + 1
  local w = (95 + 40*abs(sin(i*2.3)))*k
  local flip = (floor(t*4.5 + i) % 2 == 0) and 1 or -1
  T.spr('fl'..fr, fx, y + 8, w*flip, w*0.92*(0.92 + 0.08*sin(t*13 + i)), 0.5, 1)
  glow(A, fx, y - w*0.45, w*1.5, 0.16 + 0.04*sin(t*11 + i), 1, 0.5, 0.15)
end
local BRICK = {0.2, 0.16, 0.14}

function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function on(a, b) return v.x1 > a and v.x0 < b end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.85) end
  if on(0, 3060) then P('winch', 640, 524, 150, nil, 0.85) end
  if on(3060, 5560) then
    T.backdrop('fondo_laminado', 3060, 5560, -120, 700, 0.9)
    for _, tr in ipairs(G.L.traps) do P('anvil', tr.x, 522, 124, 46, 0.8) end
    P('silver3', 3390, 524, nil, 120); P('mill', 3820, 524, 210, nil, 0.8); P('ingots', 4190, 524, nil, 90); P('coinbench', 4570, 524, 190, nil, 0.85); P('mstrongbox', 4900, 524, 120); P('mill', 5240, 524, -210, nil, 0.8); P('mstrongbox', 5420, 524, 110)
  end
  if on(2900, 3200) then K.fill('stone', 3030, -760, 74, 800, 'stone', 0.55, 0, 0, 256); K.fill('stone', 3018, 24, 98, 26, 'stone', 0.8, 0, 0, 256) end      -- fachada sobre la puerta
  if on(5560, 8000) then
    T.backdrop('fondo_canal', 5560, 8000, -120, 860, 1.05)
    P('winch', 5690, 524, 150); P('ingots', 7440, 604, nil, 70)
  end
  if on(8000, 10900) then
    K.fill('stone', max(8000, v.x0), 330, min(10900, v.x1) - max(8000, v.x0), 850, BRICK, 1, 0, 0, 256)
    T.backdrop('fondo_fundicion', 8000, 10900, -320, 760, 0.85)
    P('furnace', 8130, 334, nil, 210, 0.95); P('mbellows', 8430, 334, 150, nil, 0.9); P('furnace', 10220, 334, nil, 210, 0.95); P('mbellows', 10420, 334, -150, nil, 0.9); P('ingots', 10680, 334, nil, 90, 0.9)
    glow(A, 8130, 260, 170, 0.18 + 0.04*sin(t*7)); glow(A, 10220, 260, 170, 0.18 + 0.04*sin(t*7 + 2))
  end
  if on(10900, 13000) then
    T.backdrop('fondo_recibos', 10900, 12980, -320, 700, 1.05)
    P('coinbench', 11620, 334, 190); P('mstrongbox', 11100, 334, 130); P('ledgers', 11800, 332, 110); P('mstrongbox', 12250, 334, -130); P('ledgers', 12390, 332, 100)
    P(C.fin and C.fin ~= 'talk' and 'strongopen' or 'mstrongbox', 12560, 334, 160, nil, 1)
  end
  if on(12980, 15900) then
    K.fill('stone', max(12980, v.x0), 330, min(15900, v.x1) - max(12980, v.x0), 850, BRICK, 1, 0, 0, 256)
    T.backdrop('fondo_fundicion', 12980, 15900, -320, 760, 0.8)
    P('coinbench', 13340, 334, 190); P('ingots', 13980, 334, nil, 90); P('mstrongbox', 14210, 334, 120); P('winch', 15320, 334, 160); P('silver3', 15560, 334, nil, 110)
  end
end

local function wheel(G, w, A, t)
  local a = (w.p[1].move.a or 0) + (w.ph or 0)*2*math.pi
  local d = (w.R + 24)*2
  K.tb.spr('mwheel', w.cx, w.cy, d, d, 0.5, 0.5, a, 1, 0.9)
  K.tb.spr('mstand', w.cx, w.cy - 34, 180, 310, 0.5, 0, 0, 1, 0.75)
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

function C.draw(G, E, t, A, x0, x1)
  local T, p, L = K.tb, G.p, G.L
  local function on(a, b) return x1 > a and x0 < b end
  for _, w in ipairs(L.wheels) do if on(w.cx - 300, w.cx + 300) then wheel(G, w, A, t) end end
  -- el agua de los canales
  if on(1000, 2900) then water(G, L.flows[1], 632, 722, t, 1); water(G, L.flows[2], 632, 722, t, G.flags.s1 and 1 or 0.35) end
  if on(5900, 7600) then
    local k = L.flows[3].k or 1
    if k > 0.03 then water(G, L.flows[3], 684 - 112*k, 682, t, k) end
    water(G, {x0=7546, x1=7996, v=-200}, 640, 722, t, k)
  end
  -- compuertas y sogas
  for _, lv in ipairs(L.levers) do
    if on(lv.x - 300, lv.x + 300) then
      local up = G.flags[lv.id]
      local gx = lv.id == 's1' and 1925 or 5925
      local fy = lv.id == 's1' and 640 or 690
      local lift = lv.id == 's1' and (up and 110 or 0) or (up and 0 or 110)
      T.spr('msluice', gx, fy - lift, 130, 168, 0.5, 1)
      K.fill('wood', lv.x - 10, 330, 20, 190, 'wood', 0.8, 0, 0, 256); K.fill('wood', min(lv.x, gx) - 10, 322, abs(gx - lv.x) + 20, 16, 'wood', 0.9, 0, 0, 256)
      K.ropeLine(gx, 338, gx, fy - lift - 146, 7, 1); if not up then K.ropeLine(lv.x + 18, 338, lv.x + 18, lv.y + 24, 9, 1); glow(A, lv.x + 14, lv.y - 10, 46 + 6*sin(t*4), 0.4) end
      if up and lv.id == 's2' and G.flagT.s2 then
        lg.setColor(0.05, 0.03, 0.05, 0.75); lg.rectangle('fill', p.x + p.w/2 - 45, p.y - 34, 90, 10, 3, 3)
        lg.setColor(0.4, 0.75, 0.95); lg.rectangle('fill', p.x + p.w/2 - 43, p.y - 32, 86*G.flagT.s2/FLOWT, 6, 2, 2)
      end
    end
  end
  -- mazos
  for _, tr in ipairs(L.traps) do
    if on(tr.x - 200, tr.x + 200) then
      local y = tr.y + (tr.hy or 0)
      K.fill('wood', tr.x - 14, -120, 28, y - 150 + 120, 'wood', 0.9, 0, 0, 256)
      T.spr('mhammer', tr.x, y + 2, tr.w + 26, 200, 0.5, 1)
    end
  end
  -- metal fundido: foso, chorros y las plataformas que cuelgan de cadenas
  for i, q in ipairs(PITS) do
    if on(q[1], q[2]) and (i == 1 or C.front) then
      if i == 1 then
        lg.setColor(0.95, 0.42, 0.08); lg.rectangle('fill', q[1], q[3] + 10, q[2] - q[1], 500)
        lg.setColor(1, 0.6, 0.18); for x = q[1], q[2] - 40, 60 do lg.ellipse('fill', x + 30, q[3] + 10 + 3*sin(t*2 + x), 34, 7) end
        for x = max(q[1], x0), min(q[2], x1), 200 do glow(A, floor(x/200)*200 + 100, q[3], 260, 0.2 + 0.04*sin(t*3 + x)) end
      else for x = q[1] + 30, q[2] - 20, 60 do flame(T, A, t, x, q[3] + 60, x*0.1, 1.7) end end
    end
  end
  for _, s in ipairs(L.solids) do if s.ladle and on(s.x, s.x + s.w) then chain(s.x + 14, -310, s.y + 2); chain(s.x + s.w - 14, -310, s.y + 2); T.spr('tray', s.x + s.w/2, s.y - 8, s.w + 26, 44, 0.5, 0) end end
  for _, j in ipairs(JETS) do
    if on(j.x - 200, j.x + 200) then
      -- un caldero colgado que vuelca el metal: chorro irregular, con gotas y salpicaduras
      local yes, u = jetOn(j, t)
      local top = j.y - JH
      chain(j.x - 40, -310, top - 60); 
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
  -- los recibos
  if C.fin == 'free' then glow(A, 12560, 280, 90 + 8*sin(t*4), 0.5) end
  -- la viga de la salida: primero en su sitio, luego sobre los hombros de Nuño y al fin en el suelo
  if on(12800, 13300) then
    local y, r = 206, 0
    if C.fell then y, r = 306, 0.12 elseif C.fin == 'fire' then y = 226 + 2*sin(t*20) end
    lg.push(); lg.translate(13000, y); lg.rotate(r); K.fill('wood', -110, 0, 260, 30, 'wood', 0.9, 0, 0, 256); lg.pop()
    if C.fell then T.spr('rubble', 13010, 332, 220, nil, 0.5, 1) end
    if C.fin == 'fire' then flame(T, A, t, 13100, y, 3, 0.7); flame(T, A, t, 12930, y, 5, 0.6) end
  end
  -- el incendio
  if C.front then
    local fx0 = floor(max(10900, x0 - 100)/54)*54
    for fx = fx0, min(C.front, x1 + 60), 54 do
      local inpit = false
      for _, q in ipairs(PITS) do if fx > q[1] and fx < q[2] then inpit = true end end
      if not inpit then flame(T, A, t, fx, fx > 15900 and 520 or 330, fx*0.13, min(2.1, 0.7 + (C.front - fx)/380)) end
    end
    for _, f in ipairs(FLAMES) do if on(f[1] - 100, f[2] + 100) then for fx = f[1] + 18, f[2] - 10, 36 do flame(T, A, t, fx, 330, fx*0.11, 0.85) end end end
    if x0 < 15900 then for i = 0, 9 do local sx = ((i*173 + t*40) % 1400) + x0 - 60; if sx < 15800 then T.spr(i % 2 == 0 and 'smoke1' or 'smoke2', sx, -230 + 30*sin(t + i), 330, nil, 0.5, 0.5, 0, 0.4, 0.5) end end end
  elseif C.fin == 'talk' and C.smoke or C.fin == 'free' then
    for fx = 11060, 11400, 54 do flame(T, A, t, fx, 330, fx*0.13, 1) end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
