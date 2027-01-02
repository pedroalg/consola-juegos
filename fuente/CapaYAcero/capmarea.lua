-- Capítulo 11: La marea. Guion, sucesos y dibujo propio sobre marea.lua (nivel por salas desde la 2.82).
-- Septiembre de 1628, entre el galeón y la sierra: Esperanza esconde a Montiel, herido, en el molino de las salinas. Coherencia: hasta la
-- carta del final nadie dice quién manda (Montiel y la Urraca solo saben que es alguien muy alto); Bracamonte no miente y no se bate aquí;
-- Inés cuenta la verdad en su carta. Mecánica: la marea (C.tt, L.water) inunda lo de abajo: baja, sube, alta y baja otra vez, con campana.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local B = require 'borrador'
local SA = require 'salas'
local C = {}
local lg = love.graphics
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, ES, BR, MA = 'MONTIEL', 'LA URRACA', 'ESPERANZA', 'BRACAMONTE', 'MATÓN'
local say = H.say

C.names = {}
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO UNDÉCIMO', title='La marea', place='Salinas de Cádiz, septiembre', goal='llegar a la barca antes de que os encuentren',
      text='Lo que sabes: los papeles del galeón cuentan que los ladrones vendieron la ruta de la flota del rey. Caíste al mar herido y Esperanza te escondió en el molino de las salinas. Llevas un mes curándote. Esta noche os han encontrado.'}},
  },
  final = {
    say(ES, 'Llegó ayer para ti. Es de doña Inés.'),
    say(M, '«Quien manda es mi padre, el marqués.»'),
    say(U, '¿Su propio padre?'),
    say(M, '«Guarda sus papeles en un monasterio de la sierra. Va a mandar quemarlos.»'),
    say(U, 'La sierra. Con lo que me gusta el frío.'),
    {snd={'bell', 0.8}, title='Capítulo 12', sub='La sierra'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.5) end},
  },
}
function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == ES then return C.esp end
  if who == BR then return C.brac end
end

---------------------------------------------------------------- la marea
-- baja LOW s, sube UP s, alta HIGH s y baja DOWN s. La campana suena BELL s antes de subir.
local LOW, UP, HIGH, DOWN, BELL = 8, 3, 4, 3, 1.8
local T = LOW + UP + HIGH + DOWN
local AIR = 2.2                                         -- lo que se aguanta debajo del agua
local function level(t, a, b)
  local k
  if t < LOW then k = 0 elseif t < LOW + UP then k = (t - LOW)/UP elseif t < LOW + UP + HIGH then k = 1 else k = 1 - (t - LOW - UP - HIGH)/DOWN end
  k = k*k*(3 - 2*k)
  return a + (b - a)*k, k
end
C.level = level
-- el lance de la dársena: cada tanda entra con la marea baja y el agua se lleva a los que siguen abajo
local PLAYA = {id='cm_playa', x0=4060, x1=5230, y=2400, gap=0.6, delay=0.4, waves={
  {{kind='guard', x=4760, up=300}, {kind='guard', x=4860, up=300}, {kind='guard', x=4330, up=300}},
  {{kind='halberd', x=4530, y=2240, up=200}, {kind='guard', x=4780, up=300}, {kind='guard', x=4250, up=300}, {kind='guard', x=5150, up=300}},
  {{kind='halberd', x=4530, y=2240, up=200}, {kind='halberd', x=5000, y=2240, up=200}, {kind='guard', x=4760, up=300}, {kind='sailor', x=5160, up=300}, {kind='guard', x=4300, up=300}},
}}
-- sitios donde espera la Urraca (se cuela por donde tú no cabes)
local POSTS = {{760, 1500}, {2860, 1500}, {2250, 1960}, {900, 1960}, {3240, 1500}, {3900, 1780}, {5120, 1780}, {6120, 1680}, {6500, 2000}, {7900, 1340}, {8960, 1160}, {3080, 1960}}

---------------------------------------------------------------- las tres compuertas
local LOCKS = {'c1', 'c2', 'c3'}
local MARK = {c1='I', c2='II', c3='III', atA='A', atB='B'}
function C.locks(G) local n = 0; for _, id in ipairs(LOCKS) do if G.flags[id] then n = n + 1 end end return n end
function C.peek(G, id)
  local gs = {}
  for _, s in ipairs(G.L.solids) do if s.kind == 'gate' and s.lever == id then gs[#gs+1] = s end end
  if gs[1] then G.peek = {x=gs[1].x + 20, y=gs[1].y + 120, gates=gs, t=0} end
end

C.triggers = {
  {id='pajar', x0=560, x1=700, y0=1490, y1=1510, fn=function(G, E)
    E.say{{U, 'Arriba, capitán. Vienen con antorchas.'}, {ES, 'Mi barca está en la dársena, debajo del molino.'}, {ES, 'Pero tres compuertas cierran el paso. Cada una se abre en un sitio.'}}
    E.setGoal('Abre las tres compuertas de la dársena')
  end},
  {id='paga', x0=1420, x1=1700, y0=1490, y1=1510, say={{MA, '¡Ese es! ¡Cien ducados por él!'}}},
  {id='carcavos', x0=2260, x1=3000, y0=1950, y1=1970, say={{U, 'Por ahí abajo entra el mar. Con la marea baja se pasa andando.'}, {U, 'Cuando oigas la campana, busca un sitio alto.'}}},
  {id='balsa', x0=780, x1=1180, y0=2390, y1=2410, say={{M, 'Una balsa. Que suba el agua.'}}},
  {id='barco', x0=4700, x1=5290, y0=1770, y1=1790, say={{U, '¿Un barco en medio del barro?'}, {M, 'Desde arriba se ve toda la salina.'}}},
  {id='camara', x0=7670, x1=8330, y0=1670, y1=1690, say={{MA, 'El barco es nuestro, capitán. Y vos también.'}}},
  {id='azotea', x0=8870, x1=9200, y0=1150, y1=1170, say={{U, 'Desde aquí se ve venir a todos.'}, {M, 'Y todos nos ven a nosotros.'}}},
  {id='playa', x0=4060, x1=5200, y0=2190, y1=2410, cond=function(G) return C.locks(G) == 3 end, fn=function(G, E)
    E.q = {}; E.say{{MA, '¡Ya es nuestro!'}, {M, 'Eso decidlo cuando suba el agua.'}}
    E.setGoal('Aguanta en la dársena. Con la marea alta, súbete a los pontones')
    PLAYA.onEnd = function(G, E)
      S.play('gate', 0.7); C.esp.hidden = false
      E.setGoal('Sube al muelle: la barca está allí'); C.ready = true
    end
    PLAYA.k = 0; B.start(C, PLAYA)
  end},
  {id='brac', x0=3760, x1=4040, y0=2150, y1=2240, cond=function() return C.ready end, fn=function(G, E)
    E.q = {}; E.setGoal(nil); C.fin = 0
    H.put(C.brac, 3560, 1960, 1); E.walk(C.brac, {{3560, 1960}, {3680, 2160, h=30}, {3720, 2160}}, 260)
    E.say{{BR, 'Alto, capitán. Tenía orden de prenderos.'}, {M, 'Pues ya me tenéis.'}, {BR, 'Mis hombres no cobran cien ducados. Estos sí. ¿Quién les paga?'},
      {M, 'Alguien muy alto.'}, {BR, 'Entonces no os he visto. Averiguadlo.'}}
  end},
}
C.on = {
  lever = function(G, E, lv)
    S.play('lever', 0.8); C.peek(G, lv.id)
    if lv.id == 'atA' or lv.id == 'atB' then E.note('Un atajo: esta reja ya no se cierra.', 4); return end
    local n = C.locks(G)
    if n == 3 then
      G.flags.todas = true
      E.q = {}; E.say{{U, '¡Las tres abiertas! ¡A la barca!'}}
      E.note('También se ha abierto la reja que da al barro del estero.', 6); E.setGoal('Baja a la dársena del molino')
    else E.note('Se abre una compuerta de la dársena. '..(n == 2 and 'Queda una.' or 'Quedan dos.'), 5) end
  end,
  respawn = function(G, E) C.tt, C.air = 0, 0; B.retry(C, G); if C.wpAt then C.wp = C.wpAt; C.bt = {} end end,
  door = function() return true end,
}
C.allNames = H.allNames

function C.setup(G, E)
  local L = G.L
  E.goal = nil; G.night = false; G.doorOpen = true
  C.urraca = E.npc('urraca', 760, 1500, 'idle', -1)
  C.esp = E.npc('monk', 470, 1500, 'idle', 1); C.esp.skin = 'esperanza'
  C.brac = E.npc('elite', 3560, 1960, 'idle', 1); C.brac.hidden = true
  C.lance, C.tt, C.air, C.fin, C.ready, C.k, C.gone = nil, 0, 0, nil, false, 0, nil
  C.cp, C.wp, C.wpAt, C.bt, C.room = 1, 1, 1, {}, nil
  L.checkpoints[1].x, L.checkpoints[1].y = L.cps[1][1], L.cps[1][2]
  L.water = L.tide.low
  for _, s in ipairs(L.solids) do if s.float then s.by = 2388 end end
  for _, f in ipairs(L.frascos) do f.got = false end
end

local function bank(L, cx, y) if y < L.tidalY then return end for _, z in ipairs(L.tidal) do if cx > z[1] and cx < z[2] then return z end end end
C.bank = bank
function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  B.dress(G, {guard={'bandolero', 'thug', 'bandolero2'}, halberd={'contra', 'hachero'}, sailor={false}})
  H.scene(C.lance and 'abordaje' or (C.fin and 'sigilo') or (C.locks(G) == 3 or pcx < 3000 and feet < 1510) and 'emboscada' or 'marea', 'molino')
  local was = C.tt
  C.tt = (C.tt + dt) % T
  L.water, C.k = level(C.tt, L.tide.low, L.tide.high)
  local near = feet > 1650 or pcx > 5200 and pcx < 6000
  if was < LOW - BELL and C.tt >= LOW - BELL then S.play('bell', near and 0.55 or 0.2, 1.3); if near and E.once('campana') then E.note('¡Sube la marea!', 3) end end
  if near and was < LOW and C.tt >= LOW then S.play('splash', 0.5, 0.6) end
  for _, s in ipairs(L.solids) do if s.float then s.by = min(2388, L.water - 6) end end
  -- cada tanda de la dársena espera a la marea baja
  if C.lance and B.left(G, C.lance) == 0 and C.lance.k < #C.lance.waves and C.tt > 1.5 then C.lance.t = max(C.lance.t, 0.3) end
  -- el agua se lleva a los que pillan abajo
  for _, e in ipairs(G.enemies) do
    local ef = e.y + e.h
    if e.state ~= 'dead' and ef > L.water + 84 and bank(L, e.x + e.w/2, ef) and abs(e.x - p.x) < 1100 and abs(ef - feet) < 700 then
      e.wet = (e.wet or 0) + dt
      if e.wet > 0.5 then
        S.play('splash', 0.7); G.slay(e, -1); e.lance = nil
        if E.once('ahogado') then E.say{{MA, '¡No sé nadar!'}} elseif E.once('mareas') then E.say{{U, 'Esos no saben de mareas.'}, {M, 'Pues que aprendan.'}} end
      end
    end
  end
  -- y a Montiel, si se queda
  if not p.dead and not G.rew and p.y + 12 > L.water and bank(L, pcx, feet) then
    C.air = C.air + dt
    if C.air > AIR then
      C.air = 0; S.play('splash', 0.8); p.hp = p.hp - 1; S.play('hurt', 0.6); E.note('Te arrastra la marea. Por abajo se cruza con el agua baja', 5); G.respawn(p.hp <= 0); return
    end
  else C.air = max(0, C.air - dt*2) end
  if p.dead then return end

  -- se vuelve al último sitio seguro que has pisado, en cualquier orden
  for i, c in ipairs(L.cps) do
    if i ~= C.cp and p.ground and abs(pcx - c[1]) < 70 and abs(feet - c[2]) < 6 then
      C.cp = i; C.wpAt = C.wp; L.checkpoints[1].x, L.checkpoints[1].y = c[1], c[2]
      G.cpFlash = 1.2; S.play('check', 0.4)
    end
  end
  for _, f in ipairs(L.frascos) do
    if not f.got and abs(pcx - f.x) < 34 and abs(feet - f.y) < 70 then
      f.got = true; p.maxhp = p.maxhp + 1; p.hp = p.maxhp; S.play('check', 0.6, 0.8); S.play('coin', 0.4, 0.7); E.note('Un frasco escondido: una cruz más en este capítulo.', 4)
    end
  end
  -- la Urraca aparece en el sitio de la sala cuando no la ves llegar
  local u = C.urraca
  if not C.fin and (abs(u.x - pcx) > 760 or abs(u.y + u.h - feet) > 560) then
    for _, q in ipairs(POSTS) do
      if abs(q[2] - feet) < 200 and abs(q[1] - pcx) < 1000 and abs(q[1] - pcx) > 660 then H.put(u, q[1], q[2], pcx < q[1] and -1 or 1); break end
    end
  end
  if C.locks(G) == 3 and (pcx < 5000 or pcx > 5400) and C.esp.x < 1000 then H.put(C.esp, 4170, 2160, -1); C.esp.boat = true end
  if C.esp.boat then C.esp.y = L.water - 18 - C.esp.h + 2*sin(G.t*2) end      -- en la barca, con el agua
  if C.ready and u.x > 4200 or C.ready and u.x < 4100 then H.put(u, 4240, 2160, -1) end
  if C.ready then u.y = L.water - 18 - u.h + 2*sin(G.t*2 + 0.4) end
  if C.fin and not E.line and not E.q[1] then
    C.fin = C.fin + dt
    if C.fin > 0.5 and not C.gone then C.gone = true; E.walk(C.brac, {{3720, 2160}, {3650, 2160}, {3560, 1960, h=30}, {3300, 1960}}, 260, function(n) n.hidden = true end) end
    if C.fin > 2 and p.ground then C.fin = nil; C.brac.hidden = true; E.play('final') end
  end
  B.step(C, G, E, dt)
end

---------------------------------------------------------------- autómata de pruebas: por puntos de paso (salas.lua). RUTA=molino|torre
--   low=true: esperar ahí la marea baja · raft={x, y}: esperar en la balsa a que suba y saltar a ese suelo
local MOL = {{x=1900, y=1500}, {x=2300, y=1960, down=2565}, {x=2700, y=2240, down=2740, low=true}, {x=800, y=2400}, {x=595, raft={900, 1960}},
  {x=1000, y=1960, hit='c1'}, {x=1280, y=1960, hit='atA'}, {x=2365, y=1960}, {x=2365, y=1815, hop=2365}, {x=2480, y=1740, from=2410}, {x=2360, y=1500, up={2480, -1}}}
local SAL = {{x=2950, y=1500}, {x=3600, y=1780}, {x=5200, y=1780}, {x=6080, y=1680}}
local MAST = {{x=6380, y=1680}, {x=6530, y=1530, from=6395}, {x=6740, y=1385, from=6590}, {x=7500, y=1385}, {x=7330, y=1190, from=7440}, {x=7510, y=1040, from=7385}, {x=7330, y=890, from=7455}, {x=7520, y=740, from=7385}, {x=9000, y=1160}}
local BAJA = {{x=9010, y=1160, hit='c3'}, {x=9280, y=1675, down=9265}, {x=9180, y=1820}, {x=9300, y=1965}, {x=9050, y=2110}, {x=9080, y=2110, low=true}, {x=9190, y=2400}}
local CAM = {{x=7420, y=2400}, {x=7420, y=2240, hop=7420}, {x=7250, y=2000, up={7350, -1}}, {x=7780, y=2000}, {x=7780, y=1870, hop=7780}, {x=7700, y=1680, up={7785, -1}}, {x=7670, y=1680, hit='atB'}, {x=8190, y=1680, hit='c2'}}
local FIN = {{x=7500, y=1680}, {x=6060, y=1680, low=true}, {x=5700, y=2400, down=5800}, {x=5000, y=2400}, {x=4700, y=2400, lance=true}, {x=4120, y=2400}, {x=3900, y=2160, from=4110}, {x=3900, y=2160, wait='nunca'}}
C.routes = {
  molino = SA.join(MOL, SAL, MAST, BAJA, CAM, FIN),
  torre = SA.join(MOL, SAL, {{x=6310, y=2000, down=6320}, {x=7780, y=2000}, {x=7780, y=1870, hop=7780}, {x=7700, y=1680, up={7785, -1}}, {x=7670, y=1680, hit='atB'}, {x=8190, y=1680, hit='c2'}, {x=7500, y=1680}, {x=6380, y=1680}}, MAST, BAJA, {{x=6100, y=2400}, {x=5450, y=2400}}, {{x=5000, y=2400}, {x=4700, y=2400, lance=true}, {x=4120, y=2400}, {x=3900, y=2160, from=4110}, {x=3900, y=2160, wait='nunca'}}),
}
function C.bot(G, I)
  local p, L = G.p, G.L
  if p.dead then return true end
  local R = C.routes[os.getenv('RUTA') or 'molino']
  local w = R[C.wp]
  local cx, feet = p.x + p.w/2, p.y + p.h
  if p.swing then I.mx = p.swing.dir; I.jump = true; return true end
  if not w then return true end
  if C.lance then
    if L.water < 2360 and feet > 2250 or C.tt > LOW - 1.5 and C.tt < LOW + UP + HIGH and feet > 2250 then     -- al pontón
      local x = abs(cx - 4530) < abs(cx - 4995) and 4530 or 4995
      I.mx = x > cx and 1 or -1; I.jump = true; if abs(x - cx) < 90 then I.mx = 0; if G.t % 0.45 < 0.01 then I.jumpP = true end end
      return true
    end
    if C.tt > LOW - 1.5 and feet < 2250 then
      I.mx = 0
      for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and abs(e.x - p.x) < 130 and abs(e.y + e.h - feet) < 60 then return false end end
      return true
    end
    return B.bot(C, G, I)
  end
  if w.lance then if C.ready then C.wp = C.wp + 1 end; I.mx = 0; return true end
  if w.raft then
    I.mx = 0
    if abs(feet - w.raft[2]) < 4 and p.ground then C.wp = C.wp + 1; return true end
    if p.hang then I.mx = p.hang.d; I.jump = true; return true end
    if p.ground and p.support and p.support.float and L.water < 2256 then I.mx = w.raft[1] > cx and 1 or -1; if abs(cx - (p.support.x + 75)) > 45 then I.jumpP = true end
    elseif not p.ground then I.jump = true; I.mx = w.raft[1] > cx and 1 or -1; if p.support == nil and p.vy > -60 and p.jumps > 0 and feet > w.raft[2] then I.jumpP = true end
    elseif abs(cx - w.x) > 20 then I.mx = cx < w.x and 1 or -1; I.jump = true; if not (p.support and p.support.float) and abs(cx - w.x) < 130 and L.water > 2400 then I.jumpP = false end end
    return true
  end
  if w.hop and p.ground and abs(cx - w.hop) <= 8 and abs(p.vx) > 50 then I.mx = 0; return true end      -- frenar antes del salto recto
  if w.low and p.ground and abs(cx - w.x) < 60 and abs(feet - w.y) < 4 then
    if C.tt < 1.2 then C.wp = C.wp + 1 else I.mx = 0; return true end
  end
  return SA.bot(C, G, I, R)
end

---------------------------------------------------------------- dibujo propio
-- fondo de cada sala (lámina a su altura, con el suelo abajo). FIT: parte de arriba que se recorta, parte de suelo pintado que queda bajo
-- el suelo del juego y brillo. Las salas «cielo» dejan ver la lámina del horizonte.
local FONDO = {pajar='fondo_pajar', granero='fondo_granero', muelas='fondo_muelas', engranajes='fondo_engranajes', pozo='fondo_pozo', carcavos='fondo_carcavos', paso='fondo_carcavos',
  darsena='fondo_darsena', bateria='fondo_peciobat', bodega='fondo_peciobod', camara='fondo_peciocam', torre='fondo_almenara'}
local FIT = {fondo_pajar={0, 0.31}, fondo_granero={0, 0.2}, fondo_muelas={0, 0.29}, fondo_engranajes={0, 0.28}, fondo_carcavos={0, 0.28}, fondo_darsena={0, 0.28}, fondo_peciobat={0, 0.31}, fondo_peciobod={0, 0.23}, fondo_peciocam={0, 0.26}}
-- de qué está hecho cada trozo macizo {x0, x1, y0, y1, textura, color, luz}
local MAT = {
  {-400, 3100, -9999, 2400, 'stone', {0.6, 0.52, 0.4}, 0.42}, {3100, 5300, -9999, 2400, 'stone', {0.5, 0.46, 0.38}, 0.4},
  {5300, 8400, -9999, 2400, 'wood', {0.42, 0.3, 0.2}, 0.5}, {8400, 10100, -9999, 2400, 'stone', {0.5, 0.46, 0.42}, 0.42},
  {-400, 10100, 2400, 9999, 'rock', {0.34, 0.33, 0.3}, 0.42},
}
local function glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end
local function clip(x0, y0, x1, y1, f)
  local ax, ay = lg.transformPoint(x0, y0); local bx, by = lg.transformPoint(x1, y1)
  local sx, sy, sw, sh = lg.getScissor()
  lg.intersectScissor(min(ax, bx), min(ay, by), max(0, abs(bx - ax)), max(0, abs(by - ay))); f(); lg.setScissor(sx, sy, sw, sh)
end
local LAMPS = {{1180, 1200}, {1500, 1060}, {2350, 1060}, {1720, 1620}, {2620, 1620}, {1000, 1600}, {3060, 1840}, {3900, 1860}, {4780, 1860}, {6560, 1760}, {7120, 1760}, {7860, 1760}, {7980, 1420}, {9170, 1240}}
local function D(name, x, y, w, h, m, cy, rot) K.tb.spr(name, x, y, w, h, 0.5, cy or 1, rot or 0, 1, m or 0.85) end
local order
function C.back(G, E, t, A)
  local T, L, v = K.tb, G.L, K.view
  if not order then order = {}; for _, r in ipairs(L.rooms) do order[#order+1] = r end; table.sort(order, function(a, b) return a[5] > b[5] end) end
  local function on(a, b, c, d) return v.x1 > a and v.x0 < b and v.y1 > (c or -9999) and v.y0 < (d or 9999) end
  -- al aire libre, detrás: la arboladura del galeón y los montones de sal
  if on(5900, 8900, 100, 1700) then
    for _, m in ipairs{{6740, 560, 1680}, {7510, 420, 1680}} do for y = m[2], m[3] - 1, 150 do T.spr('mastseg', m[1], y, 44, min(152, m[3] - y + 2), 0.5, 0, 0, 1, 0.75) end end
    T.spr('shrouds', 6740, 1684, nil, 560, 0.5, 1, 0, 1, 0.5); T.spr('furled', 6740, 980, 600, nil, 0.5, 0.5, -0.05, 1, 0.75); T.spr('furled', 7510, 560, 480, nil, 0.5, 0.5, 0.04, 1, 0.75)
    T.spr('flagburg', 7510, 470, 130, nil, 0.03, 1, 0.03*sin(t*1.5), 1, 0.8)
  end
  for _, r in ipairs(order) do
    local x0, y0, x1, y1 = r[2], r[3], r[4], r[5]
    if r[6] ~= 'cielo' and on(x0, x1, y0, y1) then
      local f = FONDO[r[6] or '']
      if not f then                                   -- pasos y huecos: el mismo muro, más al fondo y con sombra en los bordes
        local wd = (x0 > 5300 and x0 < 8400) or y1 <= 1620
        K.fill(wd and 'wood' or 'stone', x0, y0, x1 - x0, y1 - y0, wd and {0.5, 0.38, 0.27} or {0.55, 0.5, 0.42}, 0.72, 0, 0, 256)
        for i = 0, 2 do lg.setColor(0.02, 0.02, 0.04, 0.22); lg.rectangle('fill', x0, y0, 10 + i*12, y1 - y0); lg.rectangle('fill', x1 - 10 - i*12, y0, 10 + i*12, y1 - y0) end
      else
        local q = FIT[f] or {0, 0}
        local h = (y1 - y0)/(1 - q[1] - q[2])
        clip(x0, y0, x1, y1 + 30, function()
          if (x1 - x0) < (y1 - y0)*0.6 then T.tall(f, x0, x1, y0, y1 - y0 + 30, 0.9)
          else T.backdrop(f, x0, x1, y0 - q[1]*h, h, q[3] or 0.92) end
        end)
        if r[6] == 'paso' then lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', x0, y0, x1 - x0, y1 - y0) end
      end
    end
  end
  -- los macizos, cada trozo de lo que es
  for _, s in ipairs(L.solids) do
    if s.mass and on(s.x, s.x + s.w, s.y, s.y + s.h) then
      for _, z in ipairs(MAT) do
        local a, b = max(s.x, z[1], v.x0 - 20), max(s.y, z[3], v.y0 - 20)
        local c, d = min(s.x + s.w, z[2], v.x1 + 20), min(s.y + s.h, z[4], v.y1 + 20)
        if c > a and d > b then K.fill(z[5], a, b, c - a, d - b, z[6], z[7], 0, 0, 256); lg.setColor(0.04, 0.03, 0.05, 0.3); lg.rectangle('fill', a, b, c - a, d - b) end
      end
    end
  end
  -- techos: vigas; suelos: tablones en el molino y el barco, losas abajo, costra de sal fuera
  for _, e in ipairs(L.roofs) do
    if on(e[1], e[2], e[3] - 30, e[3] + 40) then
      if not K.strip('jbeam', e[1], e[3] - 8, e[2] - e[1], 26, 0.55, e[1]) then lg.setColor(0.16, 0.11, 0.08); lg.rectangle('fill', e[1], e[3] - 8, e[2] - e[1], 26) end
    end
  end
  for _, e in ipairs(L.lips) do
    if on(e[1], e[2], e[3] - 30, e[3] + 40) then
      local a, w, y = e[1], e[2] - e[1], e[3]
      if y >= 2400 then K.strip('coping', a, y - 2, w, 24, 0.5, a); lg.setColor(0.5, 0.65, 0.7, 0.12); lg.rectangle('fill', a, y - 2, w, 4)
      elseif y == 1780 or y == 960 or y == 1160 then
        K.strip('coping', a, y - 2, w, 26, 0.9, a)
        if y == 1780 then lg.setColor(0.86, 0.9, 0.95, 0.5); for x = floor(max(a, v.x0)/46)*46, min(a + w, v.x1), 46 do local q = (x*7919 % 31)/31; if x > a + 10 and x < a + w - 30 then lg.ellipse('fill', x + q*20, y - 1, 12 + q*16, 3 + q*2) end end end
      else if not K.strip('plank', a, y, w, 14, 0.95, a) then lg.setColor(0.4, 0.29, 0.18); lg.rectangle('fill', a, y, w, 14) end end
    end
  end
  -- las paredes que moja la marea: hasta dónde sube
  for _, r in ipairs(L.rooms) do
    if r[5] == 2400 and r[6] ~= 'cielo' and on(r[2], r[4], 2100, 2420) then
      for i = 0, 3 do local a = max(r[3], 2246 + i*i*9); lg.setColor(0.05, 0.1, 0.07, 0.07); lg.rectangle('fill', r[2], a, r[4] - r[2], 2400 - a) end
    end
  end
  -- el molino
  if on(300, 3100, 900, 2460) then
    D('strawbed', 480, 1502, 190); D('saltbasket', 1000, 1502, nil, 84); D('fishnets', 1210, 1502, nil, 190, 0.8)
    D('saltcone', 2090, 1504, 330, nil, 0.95); D('saltcone', 2835, 1504, 200, nil, 0.95); D('salttools', 2280, 1502, nil, 150); D('saltbasket', 1560, 1502, nil, 90); D('windlass', 2680, 1502, nil, 130, 0.8)
    D('millstones', 1700, 1962, nil, 200, 0.95); D('millstones', 2080, 1962, nil, 200, 0.95); D('sacks3', 2560, 1966, 130); D('millstones', 2910, 1962, nil, 190, 0.8)
    C.gear = (C.gear or 0) + (C.k > 0.05 and C.k < 0.95 and 0.012 or 0)
    T.spr('cogwheel', 930, 1760, 250, 250, 0.5, 0.5, C.gear, 1, 0.9); T.spr('cogwheel', 1180, 1800, 170, 170, 0.5, 0.5, -C.gear*1.45, 1, 0.9)
    D('saltbasket', 700, 962, nil, 80); D('windlass', 1200, 962, nil, 130); D('catSit', 2050, 962, nil, 44); D('sluicegate', 840, 2402, nil, 250, 0.7)
  end
  -- las salinas y el estero
  if on(3100, 6000, 1300, 1800) then
    D('saltcone', 3760, 1786, 430, nil, 0.95); D('saltcone', 4180, 1786, 300, nil, 0.85); D('salttools', 4420, 1784, nil, 150); D('windlass', 4880, 1784, nil, 130); D('saltcone', 5080, 1786, 240, nil, 0.9); D('saltbasket', 4560, 1784, nil, 84)
  end
  if on(3600, 5300, 1860, 2460) then
    D('sloop', 4250, L.water + (L.water > 2400 and -2 or 26), 330, nil, 0.95, 1, 0.02*sin(t*1.3))
  end
  -- el galeón
  if on(5900, 8450, 1300, 2420) then
    for x = max(5970, floor(v.x0/112)*112), min(7500, v.x1), 112 do T.spr('rail', x, 1682, 113, 58, 0, 1, 0, 1, 0.6) end
    for x = max(7610, floor(v.x0/112)*112), min(8290, v.x1), 112 do T.spr('rail', x, 1342, 113, 52, 0, 1, 0, 1, 0.6) end
    D('capstan', 6950, 1684, 210); D('bitts', 7200, 1684, 120); D('coil', 6120, 1684, 90); D('sternlamp', 8330, 1342, nil, 120)
    D('wreckcannon', 6500, 2002, 170, nil, 0.9); D('wreckcannon', 7180, 2002, 170, nil, 0.9); D('balls', 6850, 2002, 100); D('hammock', 7600, 1778, 190, nil, 0.75, 0)
    D('chtable', 7960, 1682, 200); D('chest', 8290, 1682, 90)
    D('casks', 6250, 2402, 170, nil, 0.7); D('cargo2', 7050, 2402, 170, nil, 0.7); D('casks', 7820, 2402, 170, nil, 0.7)
  end
  if on(8800, 9650, 900, 1200) then D('beacon', 9120, 1162, nil, 170, 1); glow(A, 9120, 1040, 240, 0.5 + 0.08*sin(t*9)); glow(A, 9120, 1010, 90, 0.5 + 0.1*sin(t*13)) end
  for _, l in ipairs(LAMPS) do if on(l[1] - 200, l[1] + 200, l[2] - 50, l[2] + 300) then T.spr('hlantern', l[1], l[2], nil, 92, 0.3, 0.04); glow(A, l[1] + 8, l[2] + 68, 190, 0.38 + 0.05*sin(t*7 + l[1])) end end
  lg.setColor(1, 1, 1)
end

local TIPS = {
  {x=1560, y=1500, txt='La trampilla del techo da al tejado'},
  {x=2520, y=1500, txt='Por este hueco se baja a las muelas del molino'},
  {x=2660, y=2240, txt='El mar entra y sale cada pocos segundos. Cruza con la marea baja; los poyos quedan por encima del agua'},
  {x=900, y=2400, txt='Súbete a la balsa: la marea te levanta hasta los engranajes'},
  {x=3050, y=1960, lock=true, txt='Las tres compuertas de la dársena. Cada una se abre en un sitio distinto, con su misma marca'},
  {x=2950, y=960, txt='Corre hasta el borde: Montiel baja por la maroma'},
  {x=5250, y=1780, txt='Salta hacia la soga: Montiel se agarra solo. Por abajo, con la marea baja, se entra en la bodega'},
  {x=6380, y=1680, txt='De verga en verga se sube a la cofa'},
  {x=7560, y=740, txt='Una maroma va hasta la torre'},
  {x=7560, y=1680, flag='atB', txt='Cerrada por dentro. A la cámara se sube desde la batería'},
  {x=1540, y=1960, flag='atA', txt='Esta reja solo se abre desde el otro lado'},
  {x=5330, y=2400, flag='todas', txt='Esta reja se abre cuando lo hagan las tres compuertas'},
}
-- las tablas: a ras de muro, con su tornapunta; sueltas, cuelgan de dos sogas del techo o se apoyan en pies derechos si están al raso
function C.hang(s, L, T)
  if s.sosten == nil then
    local r = SA.room(L, s.x + s.w/2, s.y - 4); s.sosten = false
    if r then
      if s.x - r[2] < 12 then s.sosten = 'izq' elseif r[4] - s.x - s.w < 12 then s.sosten = 'der'
      elseif r[6] == 'cielo' then s.sosten = 'pies'; s.pie = nil
        for _, q in ipairs(L.solids) do if q.mass and q.x < s.x + s.w and q.x + q.w > s.x and q.y > s.y then s.pie = min(s.pie or 9999, q.y) end end
      else s.sosten = 'sogas'; s.techo = r[3] end
    end
  end
  if s.sosten == 'sogas' then for _, x in ipairs{s.x + 14, s.x + s.w - 14} do K.ropeLine(x, s.techo + 10, x, s.y + 8, 5, 0.85) end
  elseif s.sosten == 'pies' and s.pie then
    for _, x in ipairs{s.x + 18, s.x + s.w - 18} do for y = s.y + 14, s.pie - 1, 118 do T.spr('mastseg', x, y, 18, min(120, s.pie + 2 - y), 0.5, 0, 0, 1, 0.7) end end
  elseif s.sosten then
    local a, b = s.x + 4, s.x + min(s.w - 12, 76); if s.sosten == 'der' then a, b = s.x + s.w - 4, s.x + s.w - min(s.w - 12, 76) end
    T.spr('mastseg', (a + b)/2, s.y + 38, 13, 82, 0.5, 0.5, s.sosten == 'der' and -0.95 or 0.95, 1, 0.7)
  end
end
function C.draw(G, E, t, A, x0, x1)
  local T, L, v, p = K.tb, G.L, K.view, G.p
  local function on(a, b) return b > x0 - 80 and a < x1 + 80 end
  K.shade, K.depth = 1, 0
  for _, s in ipairs(L.solids) do
    if on(s.x, s.x + s.w) and s.y > v.y0 - 60 and s.y < v.y1 + 60 then
      local cx = s.x + s.w/2
      if s.cofa then T.spr('nest', cx, s.y + 150, s.w + 40, 210, 0.5, 1); T.spr('plankpanel', cx, s.y, s.w, 16, 0.5, 0)
      elseif s.tabla then
        if s.verga then T.spr('so_spar', cx, s.y - 2, s.w + 20, 30, 0.5, 0) end
        K.strip('plank', s.x, s.y, s.w, 16, 1, s.x % 90)
        if not s.verga then C.hang(s, L, T) end
      elseif s.float then T.spr('saltraft', cx, s.y - 12, s.w + 24, 46, 0.5, 0)
      elseif s.pila then
        local h = s.pila == 'muelle' and 240 or 2400 - s.y
        if s.pila == 'arco' then for _, x in ipairs{s.x + 26, s.x + s.w - 26} do T.spr('bpier', x, 2404, 64, h, 0.5, 1, 0, 1, 0.9) end; K.strip('coping', s.x, s.y, s.w, 24, 0.95, s.x)
        elseif s.pila == 'carga' then T.spr('cargo2', cx, 2404, s.w + 10, h + 4, 0.5, 1, 0, 1, 0.9); K.strip('plank', s.x, s.y, s.w, 16, 1, s.x % 90)
        else
          for k = 0, max(1, floor(s.w/130)) do T.spr('bpostM', s.x + 16 + k*(s.w - 32)/max(1, floor(s.w/130)), 2404, nil, h + 30, 0.5, 1, 0, 1, 0.9) end
          K.strip('plank', s.x, s.y, s.w, 18, 1, s.x % 90)
        end
      elseif s.sal then T.spr('saltheap', cx, s.y + s.h + 4, s.w + 50, s.h + 10, 0.5, 1, 0, 1, 0.95) end
    end
  end
  for _, h in ipairs(L.hooks) do
    if on(h.x - 400, h.x + 100) then
      for k = 0, 3 do T.spr('mastseg', h.x - 279, h.y - 60 + k*126, 30, 128, 0.5, 0, 0, 1, 0.8) end
      T.spr('so_spar', h.x - 130, h.y - 50, 370, 30, 0.5, 0.5, 0, 1, 0.9); K.ropeLine(h.x - 272, h.y + 96, h.x - 110, h.y - 44, 6, 0.9)
      K.ropeLine(h.x, h.y - 40, h.x, h.y, 5, 0.9)
      if not (p.swing and p.swing.hook == h) then K.ropeLine(h.x, h.y, h.x + 5*sin(t*1.6), h.y + h.len, 7, 1) else K.ropeLine(h.x, h.y, p.x + p.w/2, p.y + 6, 7, 1) end
      T.spr('ring', h.x, h.y, 26, nil, 0.5, 0.5)
    end
  end
  for _, f in ipairs(L.frascos) do if not f.got and on(f.x, f.x) then glow(A, f.x, f.y - 30, 60, 0.35 + 0.12*sin(t*3), 1, 0.4, 0.3); T.spr('flask', f.x, f.y - 8 + 3*sin(t*2.4), nil, 44, 0.5, 1) end end
  lg.setFont(A.fSmall)
  local function mark(m, x, y)
    if not m or x < x0 or x > x1 then return end
    lg.setColor(0.08, 0.06, 0.05, 0.85); lg.circle('fill', x, y, 17)
    lg.setColor(0.95, 0.82, 0.45); lg.setLineWidth(2); lg.circle('line', x, y, 17); lg.printf(m, x - 30, y - 11, 60, 'center')
  end
  for _, lv in ipairs(L.levers) do mark(MARK[lv.id], lv.x, lv.y - 78) end
  for _, s in ipairs(L.solids) do if s.kind == 'gate' and s.lever then mark(MARK[s.lever], s.x + 20, (s.by or s.y) - 22) end end
  if G.st == 'play' then
    local pcx, feet = p.x + p.w/2, p.y + p.h
    for _, h in ipairs(TIPS) do
      local d = abs(h.x - pcx)
      if d < 180 and abs(feet - h.y) < 6 and not (h.flag and G.flags[h.flag]) and not (h.lock and C.locks(G) == 3) then E.tip(h.txt, min(1, (180 - d)/80)) end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
-- el agua, por delante de todos, solo dentro de las salas de abajo
function C.drawFront(G, E, t, A, x0, x1)
  local L, v = G.L, K.view
  local y = L.water
  if v.y1 < 2150 then return end
  for _, r in ipairs(L.rooms) do
    if r[5] == 2400 and r[4] > x0 and r[2] < x1 then
      local a, b, top = max(r[2], x0), min(r[4], x1), max(r[3], y)
      if y > 2396 then
        lg.setColor(0.45, 0.65, 0.75, 0.2); lg.rectangle('fill', a, 2394, b - a, 8)         -- el suelo, mojado
        lg.setColor(0.8, 0.9, 1, 0.25); for x = floor(a/130)*130, b, 130 do local q = x + 40*sin(x) ; if q > a and q + 50 < b then lg.rectangle('fill', q, 2397, 40 + 10*sin(t*2 + x), 2) end end
      else
        for band = 0, 2 do
          local px, py
          lg.setColor(0.1 - band*0.02, 0.27 - band*0.05, 0.34 - band*0.05, band == 0 and 0.45 or 0.3)
          for x = a, b + 23, 24 do
            x = min(x, b)
            local wy = max(r[3], top + band*26 + sin(x*0.021 + t*1.5 + band*2)*5 + sin(x*0.047 - t*1.1 + band)*2.5)
            if px and x > px then lg.polygon('fill', px, py, x, wy, x, 2402, px, 2402) end
            px, py = x, wy
          end
        end
        if y > r[3] then
          for x = floor(a/90)*90, b, 90 do
            local q = x + (x*7919 % 47)
            if q > a and q + 46 < b then lg.setColor(0.9, 0.95, 1, 0.3 + 0.2*sin(t*1.7 + x)); lg.rectangle('fill', q, y + sin(q*0.021 + t*1.5)*5 - 1, 26 + (x % 19), 2) end
          end
        end
      end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
function C.overlay(G, E, t, A)
  local W, p = G.W, G.p
  local feet, pcx = p.y + p.h, p.x + p.w/2
  if G.st == 'play' then
    local r = SA.room(G.L, pcx, feet - 30); if r then C.room = r[1] end
    local n = C.locks(G)
    local txt = (C.room or '')..(n < 3 and '  ·  compuertas abiertas '..n..'/3' or '')
    lg.setFont(A.fSmall); lg.setColor(0.04, 0.03, 0.03, 0.7); lg.printf(txt, 1, 51, W, 'center')
    lg.setColor(0.95, 0.9, 0.8, 0.9); lg.printf(txt, 0, 50, W, 'center')
  end
  -- la marca de la marea: un pilote con el agua a su altura
  local x, y, h = W - 58, 112, 130
  lg.setColor(0.05, 0.04, 0.07, 0.55); lg.rectangle('fill', x - 16, y - 7, 52, h + 14, 8, 8)
  lg.push(); lg.translate(0, 0); local sh, dp = K.shade, K.depth; K.shade, K.depth = 1, 0
  K.tb.spr('bpostM', x + 10, y + h, nil, h, 0.5, 1, 0, 1, 1.1); K.shade, K.depth = sh, dp; lg.pop()
  local k = 0.08 + 0.8*(C.k or 0); local wy = y + h*(1 - k)
  lg.setColor(0.3, 0.6, 0.72, 0.62); lg.rectangle('fill', x - 14, wy, 48, y + h - wy + 5, 3, 3)
  lg.setColor(0.85, 0.95, 1, 0.8); for i = 0, 3 do lg.rectangle('fill', x - 14 + i*12, wy + 1.5*sin(t*3 + i*1.3), 12, 2) end
  if (C.tt or 0) > LOW - BELL and C.tt < LOW + UP and t % 0.4 < 0.2 then lg.setColor(1, 0.7, 0.3, 0.9); lg.setLineWidth(3); lg.rectangle('line', x - 16, y - 8, 52, h + 16, 8, 8) end
  if (C.air or 0) > 0.15 then lg.setColor(0.05, 0.2, 0.3, min(0.6, C.air/AIR*0.6)); lg.rectangle('fill', 0, 0, W, 720) end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
