-- Capítulo 3: El Alcázar duerme. Guion, disparadores y sucesos sobre alcazar.lua (ver escena.lua).
-- Desde la 2.79 el Alcázar es un nivel por salas (salas.lua): no hay flecha; el objetivo se dice con palabras y cada palanca
-- enseña con la cámara la reja que abre. El dibujo: fondo y decorado de cada sala y los macizos del palacio (C.back), velas,
-- clave y marcas (C.draw).
-- Reglas del capítulo (Instrucciones del documento): Inés no miente y solo contesta a lo que se le pregunta; Montiel no
-- pregunta por la flota; Vogel no muere; la clave habla de plata en Toledo y de nada más.
local S = require 'sfx'
local K = require 'kit'
local V = require 'voces'
local SA = require 'salas'
local C = {}
local lg = love.graphics
local abs, min, max, sin, floor = math.abs, math.min, math.max, math.sin, math.floor

local M, U, PI, IN, VO = 'MONTIEL', 'LA URRACA', 'EL PINTOR', 'INÉS', 'VOGEL'
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c3_arroyo', x=1650, y=1530, name='Mateo Arroyo', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c3_cifuentes', x=1565, y=940, name='Diego Cifuentes', role='Tambor. Quince años.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c3_requena', x=6400, y=1680, name='Juan de Requena', role='Cabo de escuadra.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c3_belmonte', x=7200, y=1120, name='Antón Belmonte', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO TERCERO', title='El Alcázar duerme', place='Madrid, mayo', goal='robar la clave sin que te vean',
      text='Lo que sabes: la clave del libro se guarda en el Alcázar, donde vive el rey. Con ella sabrás adónde va el dinero de tus muertos. Las minas del agua llevan hasta los sótanos. De noche solo vigila la guardia tudesca.'}},
  },
  final = {
    say(U, 'Esa dama es la hija del marqués de Valdehierro.'),
    say(M, 'Con la clave ya se lee. Aquí dice: plata, guardada en Toledo.'),
    say(U, '¿Toledo? Allí es el Corpus.'),
    say(M, 'Mejor. Habrá gente.'),
    {snd={'bell', 0.8}, title='Capítulo 4', sub='La tarasca'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == PI then return C.pintor end
  if who == IN then return C.ines end
  if who == VO then return C.vogel end
end

---------------------------------------------------------------- utilidades
local GUARD = {kind='guard'}
local TUD = {kind='halberd'}
local function zoneDead(G, z) for _, e in ipairs(G.enemies) do if e.zone == z and e.state ~= 'dead' and not e.gone then return false end end return true end
-- acude un guardia a la alarma
local function enter(G, d, x, y, zone, x0, x1)
  local e = G.addEnemy{x=x, y=y, kind=d.kind, zone=zone, minX=x0, maxX=x1}
  e.state = 'chase'; e.alert = 0.8; e.cool = 0.6; e.hunt = true
  return e
end
-- estancias donde hay ronda {x0, x1, suelo}: si te ven, acuden dos guardias por sus puertas
local ROOMS = {{760, 2900, 2400}, {560, 3000, 1900}, {560, 1700, 1300}, {1700, 3100, 1300}}
-- sitios donde la Urraca te espera (se cuela por donde tú no cabes)
local POSTS = {{660, 2400}, {700, 1900}, {3220, 1900}, {4680, 1300}, {7080, 1300}}
-- los tres cerrojos del archivo y la marca de cada palanca y su reja
local LOCKS = {'a', 'pintor_ok', 'c'}
local MARK = {a='I', pintor_ok='II', c='III', atajo='A'}
function C.locks(G) local n = 0; for _, id in ipairs(LOCKS) do if G.flags[id] then n = n + 1 end end return n end
-- la cámara enseña la reja que se abre (G.peek, en game.lua)
function C.peek(G, id)
  local gs = {}
  for _, s in ipairs(G.L.solids) do if s.kind == 'gate' and s.lever == id then gs[#gs+1] = s end end
  if gs[1] then G.peek = {x=gs[1].x + 20, y=gs[1].y + 120, gates=gs, t=0} end
end
local function lock(G, E, id)
  C.peek(G, id)
  local n = C.locks(G)
  if n == 3 then E.note('Los tres cerrojos están abiertos. El archivo está en la planta noble, al fondo de la armería.', 6); E.setGoal('Entra en el archivo de la cifra')
  else E.note('Se abre un cerrojo del archivo. '..(n == 2 and 'Queda uno.' or 'Quedan dos.'), 5) end
end
local function fuera(E) E.setGoal('Sal del Alcázar por donde entraste: las minas del agua') end

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='vela', x0=820, x1=1000, y0=2390, y1=2410, say={{U, 'Si apagas la vela, no te ven.'}}},
  {id='espalda', x0=1100, x1=1300, y0=2390, y1=2410, say={{U, 'Por detrás. Sin ruido.'}}},
  {id='galeria', x0=1560, x1=1900, y0=1890, y1=1910, fn=function(G, E) if C.locks(G) < 3 then E.setGoal('Abre los tres cerrojos del archivo') end end},
  {id='obrador', x0=600, x1=1660, y0=1290, y1=1310, fn=function(G, E)
    -- la ronda entra por la puerta contraria a la tuya y cruza el obrador entero
    C.pin = 'ronda'; C.rdir = (G.p.x < 1150) and -1 or 1
    for i = 0, 1 do
      local e = G.addEnemy{x=(C.rdir < 0 and 1640 or 620) + C.rdir*i*70, y=1300, kind='halberd', watch=true, lamp=true, face=C.rdir, zone='ronda', minX=600, maxX=1680}
      e.face = C.rdir
    end
    E.q = {}; E.say{{U, '¡Viene la ronda!'}, {PI, 'No os mováis. No es por los guardias. Es por la luz.'}}
    E.setGoal('Sube a la tarima y quédate quieto')
  end},
  {id='clave', x0=7380, x1=7560, y0=1290, y1=1310, fn=function(G, E)
    C.clave = true; C.arch = 0
    S.play('check', 0.6, 0.8)
    E.q = {}; E.say{{IN, 'Tenéis mi libro. Yo pagué a Ibarra para que os lo diera.'}, {M, '¿Quién sois?'}, {IN, 'Nadie.'}}
    E.note('Tienes la clave del libro', 4)
  end},
  {id='vogel', x0=7800, x1=8640, y0=1290, y1=1310, fn=function(G, E)
    E.q = {}; E.say{{VO, 'Yo no querer matar. Yo querer cenar.'}}
    E.setGoal('Vence al sargento Vogel')
  end},
  {id='huida', x0=8770, x1=8990, y0=2390, y1=2410, fn=function(G, E)
    S.play('bell', 0.7, 1.2)
    E.q = {}; E.say{{U, '¡Ya saben que estamos dentro! ¡Corre!'}}
    enter(G, TUD, 8100, 2400, 'hu', 3820, 8740); enter(G, GUARD, 7700, 2400, 'hu', 3820, 8740)
    fuera(E)
  end},
  {id='huida2', x0=5900, x1=6200, y0=2390, y1=2410, fn=function(G, E)
    if not G.flags.vogel_ok then C.again = 'huida2'; return end
    enter(G, GUARD, 4500, 2400, 'hu', 3820, 8740); enter(G, TUD, 4250, 2400, 'hu', 3820, 8740)
  end},
  {id='huida3', x0=2500, x1=2880, y0=2390, y1=2410, fn=function(G, E)
    if not G.flags.vogel_ok then C.again = 'huida3'; return end
    enter(G, GUARD, 1300, 2400, 'hu', 780, 2880); enter(G, GUARD, 1000, 2400, 'hu', 780, 2880)
  end},
}

---------------------------------------------------------------- sucesos
C.on = {
  lever = function(G, E, lv)
    if lv.candle then
      S.play('swish', 0.5, 0.7)
      if E.once('vela_fuera') then E.note('A oscuras solo te ven si te tienen delante y cerca', 5) end
    else
      S.play('lever', 0.8)
      if lv.id == 'atajo' then C.peek(G, 'atajo'); E.note('El paso al cuerpo de guardia queda abierto.', 4) else lock(G, E, lv.id) end
    end
  end,
  ko = function(G, E, e) if E.once('ko') then E.note('Sin sentido. Nadie ha oído nada.', 4) end end,
  -- un centinela te ha visto: da la voz y acuden dos más (una vez por estancia y por vida)
  alarm = function(G, E, e)
    S.play('bell', 0.5, 1.5)
    local cx, fy = e.x + e.w/2, e.y + e.h
    for i, r in ipairs(ROOMS) do
      if cx > r[1] and cx < r[2] and abs(fy - r[3]) < 150 and not C.alarmed[i] then
        C.alarmed[i] = true
        enter(G, GUARD, r[1] + 90, r[3], 'alarma', r[1] + 40, r[2] - 40); enter(G, GUARD, r[2] - 90, r[3], 'alarma', r[1] + 40, r[2] - 40)
        E.note('¡Te han visto! Acude la guardia', 4)
      end
    end
    -- los compañeros de ronda que estén cerca también se vuelven
    for _, o in ipairs(G.enemies) do
      if o ~= e and o.watch and o.state == 'patrol' and abs(o.x - e.x) < 700 and abs(o.y - e.y) < 150 then o.sus = 1 end
    end
  end,
  down = function(G, E, e)
    G.flags.vogel_ok = true; G.doorOpen = true; G.doorT = 0
    E.q = {}; E.say{{VO, 'Escalera, tuya.'}}
    fuera(E)
  end,
  respawn = function(G, E, full)
    C.alarmed = {}
    if C.wpAt then C.wp = C.wpAt end
    for _, e in ipairs(G.enemies) do if e.sub == 'vogel' then C.vogel = e; if G.flags.vogel_ok then e.hp = 0; e.state = 'kneel'; e.t = 9 end end end   -- Vogel, ya vencido, sigue de rodillas
    if C.pin == 'ronda' then                             -- la ronda vuelve a empezar desde su puerta
      local k = 0
      for _, e in ipairs(G.enemies) do
        if e.zone == 'ronda' and e.state ~= 'dead' and not e.gone then e.x = (C.rdir < 0 and 1640 or 620) + C.rdir*k*70 - e.w/2; e.face = C.rdir; e.state = 'patrol'; e.sus = 0; e.hunt = nil; k = k + 1 end
      end
    end
  end,
  door = function(G, E)
    if not G.flags.vogel_ok then return true end
    local u, p, dx = C.urraca, G.p, G.L.door.x
    u.hidden = false; u.state = 'idle'; u.ground = true; u.vx, u.vy = 0, 0
    u.x = dx + 130 - u.w/2; u.y = G.L.door.y - u.h; u.face = -1
    p.x = dx + 6 - p.w/2; p.face = 1; p.vx = 0
    E.setGoal(nil); return E.play('final')
  end,
}

---------------------------------------------------------------- vida del capítulo
function C.allNames(G, E, now)
  local p = G.p
  if p.maxhp < 6 then p.maxhp = 6; p.hp = 6 end
  if now then S.play('fanfare', 0.4, 1.2); E.note('Los cuatro nombres. Ganas una cruz más.', 5) end
end

function C.setup(G, E)
  local L = G.L
  G.night = false; E.goal = nil
  G.doorOpen = false; G.doorT = 0
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  C.urraca = E.npc('urraca', POSTS[1][1], POSTS[1][2], 'idle', -1)
  C.pintor = E.npc('ibarra', 720, 1300, 'idle', 1); C.pintor.skin = 'pintor'
  C.ines = E.npc('monk', 7600, 1300, 'idle', -1); C.ines.skin = 'ines'
  C.vogel = nil
  for _, e in ipairs(G.enemies) do if e.sub == 'vogel' then C.vogel = e end end
  C.pin, C.pose, C.clave, C.arch, C.archIn, C.vcall, C.alarmed = nil, 0, nil, nil, nil, nil, {}
  C.cp, C.wp, C.wpAt, C.bt, C.room = 1, 1, 1, {}, nil
  L.checkpoints[1].x, L.checkpoints[1].y = L.cps[1][1], L.cps[1][2]
  G.pLit, G.pHidden = false, false
  E.setGoal('Entra en el Alcázar sin que te vean')
end

-- velas encendidas (las del nivel que aún no se han apagado)
local function candles(G)
  local i, lv = 0, G.L.levers
  return function()
    repeat i = i + 1 until not lv[i] or (lv[i].candle and not G.flags[lv[i].id])
    return lv[i]
  end
end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  SA.track(G)
  if C.again then E.seen[C.again] = nil; C.again = nil end          -- un disparador que aún no tocaba
  -- música: de puntillas en el ala oeste y en el archivo; en el ala este y en la huida, la del Alcázar
  local sc = ((pcx < 3080 or (pcx > 7000 and pcx < 7700 and feet < 1400 and not C.archIn)) and not next(C.alarmed or {}) and not G.flags.vogel_ok) and 'sigilo/palace' or 'alcazar/palace'
  if S.on and S.scene ~= sc then
    S.setScene(sc:match('^(%a+)'), sc:match('/(%a+)$'))
    S.setMusic(true)
  end
  -- ¿te da la luz? Junto a una vela encendida o en el obrador, que siempre tiene luz
  local lit = pcx > 560 and pcx < 1700 and feet > 900 and feet < 1310
  for lv in candles(G) do if abs(lv.x - pcx) < 250 and abs(lv.y + 50 - feet) < 220 then lit = true end end
  G.pLit = lit
  if p.dead then return end

  -- se vuelve al último sitio seguro que has pisado, en cualquier orden
  for i, c in ipairs(L.cps) do
    if i ~= C.cp and p.ground and abs(pcx - c[1]) < 60 and abs(feet - c[2]) < 6 then
      C.cp = i; C.wpAt = C.wp
      L.checkpoints[1].x, L.checkpoints[1].y = c[1], c[2]
      G.cpFlash = 1.2; S.play('check', 0.4)
    end
  end

  -- la Urraca aparece en el sitio de la sala cuando no la ves llegar
  local u = C.urraca
  if abs(u.x - pcx) > 720 or abs(u.y + u.h - feet) > 300 then
    for _, q in ipairs(POSTS) do
      if abs(q[2] - feet) < 250 and abs(q[1] - pcx) < 900 and abs(q[1] - pcx) > 300 then
        u.x = q[1] - u.w/2; u.y = q[2] - u.h; u.face = pcx < q[1] and -1 or 1
        break
      end
    end
  end

  -- el obrador: mientras pasa la ronda, quieto en la tarima no te ven (posas para el pintor)
  G.pHidden = false
  if C.pin == 'ronda' then
    local posing = p.ground and pcx > 825 and pcx < 975 and abs(feet - 1300) < 6 and abs(p.vx) < 12 and not p.atk
    if posing then
      G.pHidden = true
      C.pose = C.pose + dt
      if E.once('posa') then E.note('Así. Mientras no te muevas, eres un retrato', 4) end
    end
    local left = 0
    for _, e in ipairs(G.enemies) do
      if e.zone == 'ronda' and e.state ~= 'dead' and not e.gone then
        if e.state == 'patrol' and ((C.rdir < 0 and e.x + e.w/2 < 640) or (C.rdir > 0 and e.x + e.w/2 > 1640)) then e.gone = true else left = left + 1 end   -- ya ha salido por la escalera
      end
    end
    if left == 0 then
      C.pin = 'done'; G.flags.pintor_ok = true
      E.say{{PI, 'Ya podéis respirar.'}}
      lock(G, E, 'pintor_ok')
    end
  end

  -- el archivo: con la clave en la mano suena la alarma y acuden dos guardias; al caer, se abre la reja
  if C.arch then
    C.arch = C.arch + dt
    if C.arch > 4.5 and not C.archIn then
      C.archIn = true
      S.play('bell', 0.7, 1.3)
      enter(G, GUARD, 7060, 1300, 'arch', 7040, 7660); enter(G, TUD, 7150, 1300, 'arch', 7040, 7660)
      E.say{{U, '¡Te han oído! ¡Vienen!'}}
      E.setGoal('Vence a la guardia')
    end
    if C.archIn and zoneDead(G, 'arch') then
      C.arch = nil; G.flags.arch_ok = true
      C.peek(G, 'arch_ok')
      E.setGoal('Sigue hasta la escalera de bajada')
    end
  end

  -- Vogel: a media vida llama a dos de los suyos
  local v = C.vogel
  if v and not C.vcall and v.state ~= 'kneel' and v.hp <= v.maxhp/2 then
    C.vcall = true
    v.shout = '¡Guardia! ¡A mí!'; v.shoutT = 1.4; V.text(v.shout, nil, 0.9)
    enter(G, GUARD, 7840, 1300, 'vg', 7830, 8640); enter(G, GUARD, 8620, 1300, 'vg', 7830, 8640)
    E.note('Vogel pide ayuda', 3)
  end
end

---------------------------------------------------------------- autómata de pruebas: por puntos de paso (salas.lua). RUTA=pintor|zaguan
local LAMPS = {{x=6130, y=1760, from=5960}, {x=6400, y=1760, from=6180}, {x=6670, y=1760, from=6450}, {x=6880, y=1900, from=6720}, {x=6850, y=1900, hit='a'},
  {x=6670, y=1760, from=6850}, {x=6400, y=1760, from=6620}, {x=6130, y=1760, from=6350}, {x=5900, y=1900, from=6080}}
local COC = {{x=3300, y=2400}, {x=3550, y=2400, hit='c'}, {x=1645, y=2400}, {x=1645, y=2270, hop=1645}, {x=1715, y=2140, from=1672}, {x=1800, y=1900, up={1715, 1}}}
local PINTOR = {{x=365, y=1900}, {x=365, y=1760, hop=365}, {x=495, y=1620, from=410}, {x=365, y=1480, from=450}, {x=495, y=1340, from=410}, {x=640, y=1300, from=530},
  {x=900, y=1300, wait='pintor_ok'}}
local SUBE = {{x=4360, y=1900}, {x=4360, y=1750, hop=4360}, {x=4360, y=1600, hop=4360}, {x=4360, y=1450, hop=4360}, {x=4360, y=1300, hop=4360}}
local FIN = {{x=4700, y=1300}, {x=6640, y=1300}, {x=7300, y=1300}, {x=7470, y=1300, wait='arch_ok'}, {x=8000, y=1300, wait='vogel_ok'}, {x=8875, y=2400, down=8875},
  {x=3920, y=2400}, {x=3810, y=2400, hit='atajo'}, {x=700, y=2400}, {x=400, y=2400}}
C.routes = {
  -- subir y volver a bajar por los dos huecos con repisas (que no dejen encerrado)
  baja = SA.join(COC, {{x=1900, y=2400, down=1730}, {x=1645, y=2400}, {x=1645, y=2270, hop=1645}, {x=1715, y=2140, from=1672}, {x=1800, y=1900, up={1715, 1}}}, PINTOR, {{x=365, y=1480, down=365}, {x=495, y=1620, down=495}, {x=365, y=1760, down=365}, {x=495, y=1900, down=495}, {x=1900, y=2400, down=1640}, {x=400, y=2400, wait='nunca'}}),
  pintor = SA.join(COC, PINTOR, {{x=3000, y=1300}, {x=3250, y=1300}, {x=4350, y=1300}, {x=4140, y=1900, down=4140}, {x=4700, y=1900}, {x=5900, y=1900}}, LAMPS, SUBE, FIN),
  zaguan = SA.join(COC, {{x=2950, y=1900}, {x=3250, y=1900}, {x=4700, y=1900}, {x=5900, y=1900}}, LAMPS, SUBE, {{x=4010, y=1300, from=4215}, {x=3800, y=1300, from=3955}, {x=3590, y=1300, from=3745}, {x=3330, y=1300, from=3535}, {x=1800, y=1300}, {x=900, y=1300, wait='pintor_ok'}, {x=3250, y=1300}, {x=4350, y=1300}}, FIN),
}
function C.bot(G, I) return SA.bot(C, G, I, C.routes[os.getenv('RUTA') or 'pintor']) end

---------------------------------------------------------------- dibujo propio del capítulo
-- fondo de cada sala (lámina a su escala, con el suelo abajo) y su decorado; luego, los macizos del palacio
local FONDO = {minas='fondo_minas', cocinas='fondo_cocinas', guardia='fondo_guardia', ronda='fondo_ronda', galeria='fondo_galeria', obrador='fondo_obrador',
  pasillo='fondo_tapices', zaguan='fondo_zaguanalc', salas='fondo_consejo', armeria='fondo_armeria', archivo='fondo_archivo', rellano='fondo_alcazar', escalera='fondo_caracol', subida='fondo_caracol2'}
-- láminas hechas para estas salas: qué parte de arriba se recorta y cuánta es suelo pintado (queda bajo el suelo del juego)
local FIT = {fondo_guardia={0.1, 0.22}, fondo_ronda={0, 0.2}, fondo_tapices={0, 0.19, false, 1}, fondo_consejo={0, 0.2}, fondo_armeria={0, 0.2}, fondo_zaguanalc={0, 0.19, true}}
local order
function C.back(G, E, t, A)
  local T, L, v = K.tb, G.L, K.view
  if not order then order = {}; for _, r in ipairs(L.rooms) do order[#order+1] = r end; table.sort(order, function(a, b) return a[5] > b[5] end) end
  lg.setColor(0.09, 0.07, 0.07); lg.rectangle('fill', v.x0, v.y0, v.x1 - v.x0, v.y1 - v.y0)
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.85) end
  for _, r in ipairs(order) do
    local x0, y0, x1, y1 = r[2], r[3], r[4], r[5]
    if x1 > v.x0 and x0 < v.x1 and y1 > v.y0 - 60 and y0 < v.y1 then
      local f = FONDO[r[6] or '']
      if not f then lg.setColor(0.13, 0.1, 0.1); lg.rectangle('fill', x0, y0, x1 - x0, y1 - y0)
      elseif FIT[f] then
        local q = FIT[f]; local h = (y1 - y0)/(1 - q[1] - q[2])
        local ax, ay = lg.transformPoint(x0, y0); local bx, by = lg.transformPoint(x1, y1 + 40)
        local sx, sy, sw, sh = lg.getScissor(); lg.intersectScissor(ax, ay, bx - ax, by - ay)
        if q[3] then local tw = h*4/3; T.backdrop(f, (x0 + x1)/2 - tw/2, (x0 + x1)/2 + tw/2, y0, h, 0.92)
        else T.backdrop(f, x0, x1, y0 - q[1]*h, h, q[4] or 0.92) end
        lg.setScissor(sx, sy, sw, sh)
      elseif x1 - x0 < (y1 - y0)*0.6 then T.tall(f, x0, x1, y0, y1 - y0 + 40, 0.8)
      else local h = max(640, y1 - y0 + 40); T.backdrop(f, x0, x1, y1 + 40 - h, h, 0.92) end
      local k = r[6]
      if k == 'cocinas' then
        P('barrels3', 900, y1 + 2, nil, 170); P('kshelf', 1220, y1 - 190, 170); P('sacks', 1260, y1 + 2, 150)
        P('ktable', 1900, y1 + 2, 250); P('basket', 2080, y1 + 2, 96); P('tub', 1420, y1 + 2, 100)
        P('oven', 2480, y1 + 2, nil, 190); P('firewood', 2650, y1 + 2, 120); P('crates', 2260, y1 + 2, 120); P('cupboard', 2790, y1 + 2, nil, 200)
      elseif k == 'minas' then P('kgrate', 400, y1 + 10, 170)
      elseif k == 'galeria' then
        P('curtain', 640, y1 + 2, nil, 420, 0.8); P('bust', 1560, y1 + 2, nil, 170); P('chair', 2250, y1 + 2, nil, 120); P('bust', 2460, y1 + 2, nil, 170)
        T.spr('curtain', 2930, y1 + 2, -150, 420, 0.5, 1, 0, 1, 0.8)
      elseif k == 'obrador' then
        P('canvases', 650, y1 + 2, nil, 180, 0.9); P('ptable', 1040, y1 + 2, nil, 120, 0.95); P('easel', 780, y1 + 2, nil, 215, 1)
        P('dais', 900, y1 + 6, 200, 34, C.pin == 'ronda' and 1.1 or 0.95)
        P('chair', 1110, y1 + 2, nil, 120, 0.9); T.spr('canvases', 1600, y1 + 2, -170, 170, 0.5, 1, 0, 1, 0.8)
      elseif k == 'archivo' then
        P('chest', 7070, y1 + 2, 84); P('ladderL', 7330, y1 + 2, nil, 215, 0.8); P('files', 7230, y1 + 2, 60)
        P('desk', 7430, y1 + 2, 130); P('globe', 7650, y1 + 2, nil, 78)
      end
    end
  end
  -- los macizos: sillería, con el mármol ajedrezado en cada suelo y el artesonado bajo cada techo
  for i, s in ipairs(L.solids) do
    if s.mass then
      local a, b, c, d = max(s.x, v.x0 - 64), max(s.y, v.y0 - 64), min(s.x + s.w, v.x1 + 64), min(s.y + s.h, v.y1 + 64)
      if c > a and d > b then
        K.wall(floor(a/64)*64, floor(b/64)*64, c - floor(a/64)*64, d - floor(b/64)*64, 'stone', 7)
        lg.setColor(0.05, 0.03, 0.03, 0.45); lg.rectangle('fill', a, b, c - a, d - b)
      end
    end
  end
  local C_ = K.C
  for _, e in ipairs(L.roofs) do
    if e[2] > v.x0 and e[1] < v.x1 and e[3] > v.y0 - 30 and e[3] < v.y1 + 30 then
      local p = C_.panel
      lg.setColor(p[1]*0.55, p[2]*0.55, p[3]*0.55); lg.rectangle('fill', e[1], e[3] - 6, e[2] - e[1], 28)
      for bx = floor(max(e[1], v.x0)/120)*120, min(e[2], v.x1), 120 do
        if bx >= e[1] and bx + 16 <= e[2] then lg.setColor(p[1]*0.9, p[2]*0.9, p[3]*0.9); lg.rectangle('fill', bx, e[3], 16, 26) end
      end
      local z = C_.bronze; lg.setColor(z[1]*0.8, z[2]*0.8, z[3]*0.8); lg.rectangle('fill', e[1], e[3] + 20, e[2] - e[1], 2)
    end
  end
  for _, e in ipairs(L.lips) do
    if e[2] > v.x0 and e[1] < v.x1 and e[3] > v.y0 - 30 and e[3] < v.y1 + 30 then
      local m, tr = C_.marble, C_.trim
      lg.setColor(tr[1]*0.8, tr[2]*0.8, tr[3]*0.8); lg.rectangle('fill', e[1], e[3] + 12, e[2] - e[1], 7)
      for x = floor(max(e[1], v.x0)/40)*40, min(e[2], v.x1), 40 do
        local a, b = max(x, e[1]), min(x + 40, e[2])
        if b > a then local q = (floor(x/40) % 2 == 0) and 0.95 or 0.42; lg.setColor(m[1]*q, m[2]*q, m[3]*q); lg.rectangle('fill', a, e[3], b - a, 13) end
      end
      lg.setColor(1, 1, 1, 0.12); lg.rectangle('fill', e[1], e[3], e[2] - e[1], 3)
    end
  end
  lg.setColor(1, 1, 1)
end

local TIPS = {
  {x=700, y=2400, txt='Los centinelas solo ven por delante: de lejos, si estás junto a una vela encendida;\nde cerca, lo que alumbra su farol'},
  {x=1000, y=2400, txt='Un tajo apaga la vela. Por la espalda, un golpe los deja sin sentido'},
  {x=1645, y=2400, txt='Por las repisas del hueco se sube a la galería'},
  {x=1200, y=1720, txt='Por las repisas no miran. Desde la cornisa de piedra, Montiel cruza colgado por encima de la ronda'},
  {x=440, y=1900, txt='La escalera del pintor: arriba hay luz'},
  {x=1340, y=1120, txt='Déjate caer por el tapiz: Montiel clava el acero y baja rasgándolo'},
  {x=3300, y=1300, txt='De lámpara en lámpara hasta el otro balcón'},
  {x=5920, y=1900, txt='De lámpara en lámpara, sobre las púas'},
  {x=4800, y=1300, txt='Las cuchillas barren el paso: cruza cuando suben'},
  {x=6640, y=1300, lock=true, txt='El archivo tiene tres cerrojos. Cada uno se abre en un sitio distinto del palacio, con su misma marca'},
  {x=8730, y=1300, txt='Déjate caer: el tapiz te frena hasta abajo'},
  {x=3650, y=2400, flag='atajo', txt='Esta reja solo se abre desde el otro lado'},
}
function C.draw(G, E, t, A, x0, x1)
  local L, p = G.L, G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  -- velas: encendidas alumbran (y te delatan); apagadas, solo el candelabro
  for _, lv in ipairs(L.levers) do
    if lv.candle and lv.x > x0 - 200 and lv.x < x1 + 200 then
      if G.flags[lv.id] then
        K.shade = 0.45
        K.sprite('candelabra', lv.x, lv.y + 51, nil, 134, 0.5, 1, 1)
      else
        K.shade = 1
        K.prop.candelabra{x=lv.x, y=lv.y + 50}
      end
    end
  end
  K.shade = 1
  -- la clave, abierta sobre la mesa del archivo hasta que te la llevas
  if not C.clave and x1 > 7000 and x0 < 7800 then
    lg.setBlendMode('add'); lg.setColor(1, 0.8, 0.4, 0.3 + 0.14*sin(t*4)); lg.draw(A.glow, 7430-70, 1236-70, 0, 140/64); lg.setBlendMode('alpha')
    K.tb.spr('cipher', 7430, 1250, 54, nil, 0.5, 1, 0, 1, 1)
  end
  -- cada palanca y su reja llevan la misma marca
  lg.setFont(A.fSmall)
  local function mark(m, x, y)
    if not m or x < x0 or x > x1 then return end
    lg.setColor(0.08, 0.06, 0.05, 0.85); lg.circle('fill', x, y, 17)
    lg.setColor(0.95, 0.82, 0.45); lg.circle('line', x, y, 17); lg.printf(m, x - 30, y - 11, 60, 'center')
  end
  for _, lv in ipairs(L.levers) do mark(MARK[lv.id], lv.x, lv.y - 78) end
  for _, s in ipairs(L.solids) do if s.kind == 'gate' and s.lever then mark(MARK[s.lever], s.x + 20, (s.by or s.y) - 26) end end
  if not G.flags.pintor_ok then mark('II', 900, 1140) end
  if G.st == 'play' then
    for _, h in ipairs(TIPS) do
      local d = abs(h.x - pcx)
      if d < 200 and abs(feet - h.y) < 6 and not (h.flag and G.flags[h.flag]) and not (h.lock and C.locks(G) == 3) then E.tip(h.txt, min(1, (200 - d)/80)) end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

-- arriba, en pequeño: la sala y los cerrojos
function C.overlay(G, E, t, A)
  if G.st ~= 'play' then return end
  local r = SA.room(G.L, G.p.x + 14, G.p.y + 60); if r then C.room = r[1] end
  local txt = (C.room or '')..(C.clave and '' or '  ·  cerrojos del archivo '..C.locks(G)..'/3')
  lg.setFont(A.fSmall); lg.setColor(0.04, 0.03, 0.03, 0.7); lg.printf(txt, 1, 51, G.W, 'center')
  lg.setColor(0.95, 0.9, 0.8, 0.9); lg.printf(txt, 0, 50, G.W, 'center')
  lg.setColor(1, 1, 1)
end

-- luces para la penumbra (art.lua): cada vela encendida
function C.lights(G, E, add)
  for lv in candles(G) do add(lv.x, lv.y - 50, 270) end
end

return C
