-- Capítulo 12: La cuenta de don Fadrique. Guion, sucesos y dibujo propio sobre valdehierro.lua (ver escena.lua). Por salas desde la 2.83.
-- Reglas del capítulo: la noticia de la flota (Matanzas) corre ya por la plaza; Vogel paga lo que debe con una puerta abierta;
-- Bracamonte dice la verdad aunque le perjudique; el marqués pierde, entrega la espada y los recibos, y Montiel se deja prender.
-- El gentío (casa.lua, M.crowds): corros de figuras vivas; dentro no te ven (G.pHidden) si no sacas la espada. En la plaza, en el patio y en el salón.
local S = require 'sfx'
local K = require 'kit'
local H = require 'capitulo'
local SA = require 'salas'
local CS = require 'casa'
local lg = love.graphics
local C = {}
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local M, U, FA, VO, BR, VE, CO = 'MONTIEL', 'LA URRACA', 'DON FADRIQUE', 'VOGEL', 'BRACAMONTE', 'UNA VENDEDORA', 'UN CORREO'
local say = H.say

C.names = {
  {id='c12_robledo', x=2640, y=1560, name='Esteban Nájera', role='Tambor.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c12_luna', x=7000, y=1710, name='Miguel de Luna', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c12_andres', x=9720, y=1640, name='Rodrigo Santa Cruz', role='Abanderado.', txt='El último de tus cuarenta y tres soldados muertos.'},
}

C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO DUODÉCIMO', title='La cuenta de don Fadrique', place='Madrid, 20 de diciembre', goal='entrar en casa del marqués y pedirle cuentas',
      text='Lo que sabes: tienes los recibos con la firma del marqués. Negó la ayuda a tus hombres, cobró sus pagas y vendió la flota. Su casa está al otro lado de la Plaza Mayor. Los corchetes te buscan: ve entre la gente.'}},
  },
  final = {
    say(FA, 'Ahí están las cuentas. Si las publicáis, nadie volverá a prestarle al rey.'),
    say(M, 'Vos negasteis el socorro en Santa Brígida. Murieron cuarenta y tres hombres.'),
    say(BR, 'Marqués, venís conmigo. Y vos también, capitán.'),
    say(M, 'Lo sé. No voy a correr.'),
    say(U, '¡Pero si has ganado!'),
    say(M, 'Falta contarlo. Que traigan a un escribano.'),
    {snd={'bell', 0.8}, title='Epílogo', sub='Cuarenta y tres'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == FA then return C.fad end
  if who == VO then return C.vogel end
  if who == BR then return C.brac end
end

-- corros: x = centro, w = medio ancho, y = suelo; los que tienen dx andan de un lado a otro y te llevan
local GALA = {'pintor', 'ines', 'portero', 'alumno', 'autor', 'esperanza', 'alumno2'}
local CROWDS = {
  {x=860, y=1900, w=150, n=7}, {x=1330, y=1900, w=130, n=6, dx=430, T=19}, {x=2140, y=1900, w=150, n=7}, {x=2560, y=1900, w=130, n=6, dx=420, T=18, ph=0.3}, {x=3330, y=1900, w=150, n=7}, {x=3640, y=1900, w=130, n=6, dx=430, T=19, ph=0.6},
  {x=8060, y=1900, w=120, n=5, dx=260, T=16, ph=0.2},                                           -- el patio
  {x=6180, y=1350, w=130, n=6, skins=GALA}, {x=6560, y=1350, w=120, n=6, dx=330, T=18, ph=0.5, skins=GALA},             -- el salón
}
local STALLS = {520, 1100, 1720, 2360, 2930, 3560, 4080}
local CANDLES = {{x=7020, on=true}, {x=6500, on=true}, {x=5980, on=true}}             -- candeleros del despacho
local KEYS = {{id='c12_llave1', x=5990, y=2420, m='I'}, {id='c12_llave2', x=5810, y=850, m='II'}}
local PORT = {r_marq={'marqport', 0.94}, r_rota={'tornframe', 1}, r_dama={'ladyport', 1}}
local DARK = {{5740, 7400, 1590, 1905}, {5880, 7920, 1905, 2430}, {5740, 7400, 0, 410}}         -- cocinas, bodega y despacho
local LIT = {6280, 7180, 6080, 7420}                                                            -- candelabros de las cocinas y la bodega
local function keys(G) return (G.flags.c12_llave1 and 1 or 0) + (G.flags.c12_llave2 and 1 or 0) end

---------------------------------------------------------------- disparadores por lugar
local function takeKey(G, E, id, txt)
  G.flags[id] = true; S.play('check', 0.6); CS.peek(G, id)
  E.note(txt..(keys(G) == 2 and ' Ya está abierta la galería.' or ' Queda otra.'), 5)
  E.setGoal(keys(G) == 2 and 'Sube a la galería de los retratos, desde el balcón del patio' or 'Busca la otra llave de la galería')
end
C.triggers = {
  {id='salida', x0=150, x1=640, y0=1890, y1=1910, fn=function(G, E)
    E.say{{U, 'Los corchetes tienen tu retrato. Métete entre la gente.'}, {M, 'Nos vemos en su puerta.'}}
    E.setGoal('Cruza la plaza entre la gente, sin que te vean', {x=4400, y=1840}, 'Soportales')
  end},
  {id='rumor', x0=2060, x1=2700, y0=1600, y1=1910, fn=function(G, E)
    E.say{{VE, '¡Se ha perdido la flota! ¡Los holandeses la cogieron en Matanzas!'}, {M, 'Ya ha llegado la noticia.'}}
  end},
  {id='soportales', x0=4330, x1=4600, y0=1890, y1=1910, fn=function(G, E)
    E.setGoal('Llega a la puerta de la cocina', {x=5690, y=1840}, 'Puerta')
  end},
  {id='vogel', x0=5430, x1=5660, y0=1890, y1=1910, fn=function(G, E)
    E.q = {}; E.say{{VO, 'Capitán. Hoy he olvidado cerrar esta puerta.'}, {M, 'Gracias, Vogel.'}, {VO, 'No sé de qué me habla.'}}
    G.flags.c12_puerta = true; S.play('gate', 0.6)
    E.setGoal('Cruza las cocinas sin ruido')
  end},
  {id='cocinas', x0=6000, x1=6600, y0=1890, y1=1910, fn=function(G, E)
    if keys(G) < 2 then E.note('El despacho está en lo alto, pasada la galería. Sus dos llaves las guardan el mayordomo, en la bodega, y el ama, en su alcoba', 7); E.setGoal('Busca las dos llaves de la galería') end
  end},
  {id='llave1', x0=5900, x1=6070, y0=2410, y1=2430, fn=function(G, E) takeKey(G, E, 'c12_llave1', 'La llave del mayordomo.') end},
  {id='llave2', x0=5745, x1=5890, y0=840, y1=860, fn=function(G, E) takeKey(G, E, 'c12_llave2', 'La llave del ama.') end},
  {id='pista', x0=6900, x1=7300, y0=840, y1=860, fn=function(G, E)
    E.note('Un plano de la casa, abierto en la mesa: «Escalera al tejado, tras el retrato de la dama»', 7)
  end},
  {id='patio', x0=7420, x1=8400, y0=1890, y1=1910, fn=function(G, E)
    if keys(G) < 2 then E.note('Por las cornisas se sube al balcón. La galería está tras dos rejas', 5) end
  end},
  {id='bracamonte', x0=9250, x1=10400, y0=1340, y1=1360, fn=function(G, E)
    C.brac.hidden = false; H.put(C.brac, 9100, 1350, 1); C.ally = true
    E.q = {}; E.say{{BR, 'El marqués me ha pagado por mataros. He devuelto el dinero.'}, {M, '¿Y ahora?'}, {BR, 'Ahora os prenderé. Pero después de esto.'}}
    E.setGoal('Vence a la guardia con Bracamonte')
  end},
  {id='tejado', x0=10500, x1=10990, y0=730, y1=750, fn=function(G, E)
    C.ally = nil; C.brac.hidden = true
    E.say{{BR, 'Yo guardo la escalera. Id por el tejado.'}}
    E.setGoal('Llega al despacho: está al otro lado del patio')
  end},
  {id='despacho', x0=8910, x1=9250, y0=730, y1=750, fn=function(G, E)
    E.say{{M, 'Una sola ventana con luz. Ahí está.'}}
  end},
  {id='duelo', x0=6620, x1=7120, y0=390, y1=410, fn=function(G, E)
    C.duel = true
    E.q = {}; E.say{{FA, 'Cada flota paga otro año de guerra, capitán. Y cada año mueren quince mil hombres.'}, {M, 'Y por eso la vendisteis.'}, {FA, 'No hundí una flota. Hundí una guerra.'}}
    E.setGoal('Vence al marqués: solo se le hiere tras pararle la espada')
  end},
}

---------------------------------------------------------------- sucesos
-- la guardia de la galería entra andando por las puertas del fondo
local function guards(G, n)
  for i = 1, n do
    local right = i % 2 == 1
    CS.enter(G, {x=right and 10860 - i*30 or 9050 + i*20, y=1350, kind=(i == 2 and 'halberd' or 'guard'), zone='ga', minX=9020, maxX=10880, skin=i ~= 2 and 'librea' or nil})
  end
end
C.on = {
  alarm = function(G, E, e)
    if e.zone == 'pz' and (C.alarms or 0) < 2 then
      C.alarms = (C.alarms or 0) + 1
      local x = e.x + 560 > 4200 and e.x - 560 or e.x + 560
      CS.enter(G, {x=x, y=1900, kind='guard', zone='pz', minX=0, maxX=4280, skin='corchete'})
      if E.once('visto') then E.note('Te han visto. Acaba con ellos o piérdete entre la gente', 4) end
    elseif e.zone == 'so' and not C.soT then C.soT = 2.6                                          -- los del soportal dan voces: vienen dos más de la plaza
    end
    for _, o in ipairs(G.enemies) do if o ~= e and o.watch and o.state == 'patrol' and abs(o.x - e.x) < 420 and abs(o.y + o.h - e.y - e.h) < 30 then o.sus = max(o.sus or 0, 0.75); o.face = G.p.x > o.x and 1 or -1 end end
  end,
  lever = function(G, E, lv)
    if not PORT[lv.id] then return end
    if not C.gaDone then G.flags[lv.id] = nil; E.note('Primero, la guardia', 3); return end
    if lv.id == 'r_dama' then
      S.play('gate', 0.8); CS.peek(G, 'r_dama'); E.note('Detrás del retrato hay una escalera', 4); E.setGoal('Sube por la escalera del retrato al tejado')
    else
      S.play('bell', 0.9); G.shake = 6; C.gaDone = nil; C.gaN = 1; C.gaT = 0.4; C.bell = 2
      E.note(lv.id == 'r_marq' and 'El retrato del marqués mueve una campanilla. ¡Viene la guardia!' or 'El lienzo roto esconde una campanilla. ¡Viene la guardia!', 4)
    end
  end,
  lesson = function(G, E, e) if E.once('leccion') then E.note('Para su estocada (PARAR) y contesta', 4) end end,
  down = function(G, E, e)
    if e ~= C.fad or C.fin then return end
    C.fin = 0; C.duel = false
    E.q = {}; E.setGoal(nil); E.say{{FA, 'Basta. Tomad mi espada.'}, {FA, 'Las cuentas están sobre la mesa. Todas.'}}
  end,
  ko = function(G, E, e) if E.once('ko') then E.note('Por la espalda, un golpe basta', 4) end end,
  respawn = function(G, E, full)
    if C.wpAt then C.wp = C.wpAt end
    if not C.fin then C.duel = false; E.seen.duelo = nil; C.out = 0; C.outT = nil; for _, c in ipairs(CANDLES) do c.on = true end end
  end,
  door = function() return true end,
}

C.allNames = H.allNames
function C.setup(G, E)
  E.goal = nil
  do local k, n = E.count(); if n > 0 and k == n then C.allNames(G, E) end end
  CS.setup(C, G); CS.pass = 'brick'
  C.urraca = E.npc('urraca', 330, 1900, 'idle', -1)
  C.vogel = E.npc('halberd', 5610, 1900, 'idle', -1); C.vogel.skin = 'vogel'
  C.brac = E.npc('elite', 9100, 1350, 'idle', 1); C.brac.skin = C.brac.skin; C.brac.hidden = true
  C.fad = nil
  for i, e in ipairs(G.enemies) do
    if e.sub == 'marques' then C.fad = e end
    if e.kind == 'guard' and not e.skin and not e.sub and i % 4 > 0 then e.skin = 'librea' end
  end
  for _, c in ipairs(CANDLES) do c.on = true end
  C.duel, C.fin, C.out, C.outT, C.ally, C.alarms, C.bt2 = false, nil, 0, nil, nil, 0, 1
  C.soT, C.gaDone, C.gaN, C.gaT, C.bell, C.hideT = nil, nil, 0, nil, nil, 0
  C.crowds = CS.crowds(CROWDS)
  G.pLit, G.pHidden = true, false
  E.setGoal('Habla con la Urraca')
end

-- Bracamonte pelea a tu lado: busca al más cercano, se acerca andando, tira y se aparta un paso
local function ally(G, E, dt)
  local b = C.brac
  local best
  for _, e in ipairs(G.enemies) do if e.zone == 'ga' and e.state ~= 'dead' and e.ground then local d = e.x + e.w/2 - (b.x + b.w/2); if not best or abs(d) < abs(best.d) then best = {e=e, d=d} end end end
  C.bt2 = C.bt2 - dt
  local want = 0
  if best then
    b.face = best.d > 0 and 1 or -1
    local r = C.bt2 > 0.8 and 128 or 76                                  -- tras el golpe guarda la distancia
    if abs(best.d) > r + 8 then want = b.face*(abs(best.d) > 260 and 250 or 130) elseif abs(best.d) < r - 30 then want = -b.face*70 end
    if abs(best.d) < 92 and C.bt2 <= 0 then
      C.bt2 = 1.5; b.clashT = 0.28; S.play('clang', 0.5)
      local e = best.e
      e.hp = e.hp - 1; e.hitT = 0.2; e.vx = b.face*120
      if e.hp <= 0 then G.slay(e, b.face) end
    end
  else
    local d = G.p.x - b.x                                                -- sin nadie a quien tirar, te sigue a unos pasos
    if abs(d) > 150 and abs(G.p.y - b.y) < 60 then b.face = d > 0 and 1 or -1; want = b.face*190 end
  end
  b.vx = b.vx + max(-900*dt, min(900*dt, want - b.vx))
  b.x = max(9040, min(10840, b.x + b.vx*dt))
  if abs(b.vx) > 40 then b.state = 'walk'; b.runPh = b.runPh + abs(b.vx)*dt/min(27, 8 + abs(b.vx)*0.0442)*(b.vx*b.face < 0 and -1 or 1) else b.state = 'idle' end
end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  local inHouse = pcx > 5740 and pcx < 7400
  SA.track(G); CS.cps(C, G); CS.guards(G)
  local roof = pcx > 7400 and feet < 900
  if pcx < 5700 then H.scene(pcx > 4400 and 'emboscada' or 'navidad', 'navidad') elseif C.duel then H.scene('marques', 'palace')
  elseif roof then H.scene('tejados', 'ventisca') elseif pcx > 8990 and feet < 1400 then H.scene('alcazar', 'palace') elseif inHouse and feet > 950 and feet < 1360 then H.scene('navidad', 'palace') else H.scene('sigilo', 'palace') end
  if pcx > 900 and not C.fin then C.urraca.hidden = true end

  -- la penumbra y la nieve van por planta: el motor solo sabe de x
  local z = L.dark[1]; local d
  for _, q in ipairs(DARK) do if pcx > q[1] and pcx < q[2] and feet > q[3] and feet < q[4] + 4 then d = q end end
  if d then z.x0, z.x1 = d[1] - 200, d[2] + 200; C.darkT = 0.25
  else C.darkT = max(0, (C.darkT or 0) - dt); if C.darkT == 0 then z.x0, z.x1 = -9000, -8000 end end
  local r = SA.room(L, pcx, p.y + 40)
  local out = not r or r[6] == 'fuera' or r[6] == 'patio' or r[6] == 'soportales' and pcx < 4500
  L.indoor[1][1], L.indoor[1][2] = out and -9000 or -1000, out and -8000 or 20000

  -- el gentío: los corros que andan y el que te tapa
  G.pHidden = CS.moveCrowds(G, C.crowds, dt)
  if G.pHidden and E.once('gente') then E.note('Aquí no te ven. Con los que andan, puedes ir tapado', 5) end
  -- ¿te da la luz? A oscuras, solo junto a los candelabros
  G.pLit = true
  if d and feet > 1000 then G.pLit = false; for _, x in ipairs(LIT) do if abs(pcx - x) < 200 and (x == 6280 or x == 7180) == (feet < 1950) then G.pLit = true end end end
  -- escondido entre la gente, los que te seguían te pierden
  if G.pHidden then
    C.hideT = C.hideT + dt
    if C.hideT > 1.6 then for _, e in ipairs(G.enemies) do if (e.zone == 'pz' or e.zone == 'sa' or e.zone == 'pt') and e.state == 'chase' and abs(e.x - p.x) > 130 then e.state = 'patrol'; e.hunt = nil; e.sus = 0; e.t = 0; e.watch = true; e.bounds = e.bounds or {e.x - 150, e.x + 150} end end end
  else C.hideT = 0 end
  -- refuerzos: los soportales, por detrás; la galería, por sus puertas
  if C.soT and C.soT > 0 then
    C.soT = C.soT - dt
    if C.soT <= 0 then CS.enter(G, {x=4330, y=1900, kind='guard', zone='so', minX=4330, maxX=5600, skin='corchete'}); CS.enter(G, {x=4270, y=1900, kind='guard', zone='so', minX=4100, maxX=5600, skin='corchete'}) end
  end
  if C.ally and not C.fin and abs(feet - 1350) < 300 and pcx > 8900 and pcx < 11000 then
    if not C.gaDone and H.alive(G, 'ga') == 0 then
      C.gaT = (C.gaT or 1.2) - dt
      if C.gaT <= 0 then
        C.gaT = nil
        if C.gaN == 0 then C.gaN = 1; guards(G, 3) elseif C.bell then guards(G, C.bell); C.bell = nil
        else
          C.gaDone = true; G.flags.c12_ga = true
          if not G.flags.r_dama then E.note('Una de estas pinturas esconde el paso al tejado. Un tajo al marco la mueve', 6); E.setGoal('Busca el retrato que abre el paso') end
        end
      end
    end
  end
  if C.ally and not C.fin then ally(G, E, dt) end                    -- también si te alejas: se para, no se queda a medio paso

  -- el duelo a oscuras: cada tercio de la pelea apaga un candelero
  local f = C.fad
  if f and not C.fin then
    if not C.duel then if f.state == 'chase' or f.state == 'windup' then f.state = 'patrol' end; f.vx = 0; f.x = 6300; f.face = pcx < f.x and -1 or 1
    else
      if C.out < 2 and f.hp <= ({10, 5})[C.out + 1] and f.state ~= 'lock' and f.state ~= 'stun' then
        C.out = C.out + 1; C.outT = 0
        E.q = {}
        if C.out == 1 then E.say{{CO, '¡Señor! ¡Se ha perdido la flota!'}, {FA, 'Ya lo sé. La vendí yo en mayo.'}} else E.say{{FA, 'Una sola vela. Así escribía yo las cuentas.'}} end
        E.note(C.out == 1 and 'Apaga las velas: fíjate en el brillo de su espada' or 'Queda una vela. Espera su golpe y páralo', 4)
      end
      if C.outT then
        C.outT = C.outT + dt
        if C.outT > 0.3 then C.outT = nil; CANDLES[C.out == 1 and 1 or 3].on = false; S.play('soplo', 0.8) end
      end
    end
  end
  if C.fin and C.fin ~= 'done' then
    C.fin = C.fin + dt
    if C.fin > 1 and not E.line and not E.q[1] then
      C.fin = 'done'; E.q = {}
      for _, c in ipairs(CANDLES) do c.on = true end
      f.x = 6226; f.face = 1; f.vx = 0
      H.put(p, 6380, 400, -1); C.brac.hidden = false; H.put(C.brac, 6520, 400, -1); C.urraca.hidden = false; H.put(C.urraca, 6650, 400, -1)
      G.fade = 1; G.snapCamera(); E.play('final')
    end
  end
end

-- luces de la penumbra: los candeleros encendidos y el brillo de los aceros
function C.lights(G, E, add)
  local feet = G.p.y + G.p.h
  if feet < 420 then
    for _, c in ipairs(CANDLES) do if c.on then add(c.x, 310, 330) end end
    add(5990, 330, 200)                                                                          -- el fuego de la chimenea pintada
  elseif feet < 1950 then add(6280, 1820, 300); add(7180, 1820, 300); add(7400, 1840, 180)
  else add(6080, 2340, 300); add(7420, 2340, 300); for _, k in ipairs(KEYS) do if k.y == 2420 and not G.flags[k.id] then add(k.x, 2330, 120) end end end
  local f = C.fad
  if f and C.duel and (f.state == 'windup' or f.state == 'strike' or f.state == 'stun') then add(f.x + f.w/2 + f.face*20, f.y + 30, 150) end
  if G.p.atk or (G.p.clashT or 0) > 0 then add(G.p.x + G.p.w/2 + G.p.face*20, G.p.y + 34, 130) end
end

---------------------------------------------------------------- autómata de pruebas: puntos de paso (salas.lua). RUTA=bodega|alcoba|vuelta
local ENTRA = {{x=2100, y=1900}, {x=4250, y=1900}, {x=5100, y=1900}, {x=5560, y=1900, wait='c12_puerta'}, {x=5840, y=1900}}
local BODEGA = {{x=6560, y=1900}, {x=6645, y=2060, down=6645}, {x=6720, y=2205}, {x=6640, y=2315}, {x=6720, y=2420}, {x=5990, y=2420, wait='c12_llave1'}, {x=6900, y=2420}}
local BPATIO = {{x=7745, y=2420}, {x=7745, y=2315, hop=7745}, {x=7815, y=2205, from=7782}, {x=7745, y=2060, from=7778}, {x=7745, y=1900, hop=7745}, {x=7960, y=1900}}
local BCOCINA = {{x=6645, y=2420}, {x=6645, y=2315, hop=6645}, {x=6715, y=2205, from=6682}, {x=6645, y=2060, from=6678}, {x=6560, y=1900, up={6685, -1}}}
local SALON = {{x=5945, y=1900}, {x=5945, y=1790, hop=5945}, {x=6015, y=1685, from=5982}, {x=5945, y=1540, from=5978}, {x=6015, y=1445, from=5982}, {x=6110, y=1350, up={6015, 1}}}
local ALCOBA = {{x=6900, y=1350}, {x=7125, y=1350}, {x=7125, y=1225, hop=7125}, {x=7195, y=1095, from=7162}, {x=7125, y=940, from=7158}, {x=7020, y=850, up={7120, -1}}, {x=6750, y=850}, {x=5820, y=850, wait='c12_llave2'}, {x=6950, y=850}, {x=7290, y=850, from=7030}}
local BALCON = {{x=8300, y=1900}, {x=8484, y=1900}, {x=8484, y=1790, hop=8484}, {x=8595, y=1680, from=8542}, {x=8495, y=1570, from=8548}, {x=8595, y=1460, from=8542}, {x=8700, y=1350, from=8610}, {x=8860, y=1350}}
local ALTO = {{x=9090, y=1350}, {x=9500, y=1350}, {x=9800, y=1350, wait='c12_ga'}, {x=10510, y=1350, hit='r_dama'}, {x=10960, y=1350}, {x=11055, y=1350}, {x=11055, y=1235, hop=11055}, {x=11145, y=1115, from=11102}, {x=11055, y=995, from=11098}, {x=11145, y=870, from=11102}, {x=10950, y=740, from=11098},
  {x=10440, y=740}, {x=10200, y=740, from=10410}, {x=9870, y=820}, {x=9700, y=740, from=9800}, {x=9480, y=740}, {x=9250, y=740, from=9440}, {x=8960, y=740},
  {x=8600, y=700, leap='l1', from=8915, cond=function(s) return s.x > 8560 end}, {x=8200, y=620, leap='l2', cond=function(s, cx) return cx - s.x - 75 < 370 end}, {x=7800, y=530, leap='l3', cond=function(s, cx) return cx - s.x - 75 < 370 end},
  {x=7470, y=400, leap='alf', cond=function(s, cx) return cx < 7760 end}, {x=7340, y=400}, {x=6900, y=400}, {x=6700, y=400, duel=true}}
C.routes = {
  bodega = SA.join(ENTRA, BODEGA, BCOCINA, SALON, ALCOBA, {{x=7440, y=850}, {x=7560, y=1350}, {x=7680, y=1900}}, BALCON, ALTO),
  alcoba = SA.join(ENTRA, SALON, ALCOBA, {{x=7195, y=1095, down=7200}, {x=7125, y=1225}, {x=7200, y=1350}, {x=6100, y=1350}, {x=6015, y=1445}, {x=5945, y=1540}, {x=6015, y=1685}, {x=5945, y=1790}, {x=6030, y=1900}}, BODEGA, BPATIO, BALCON, ALTO),
}
-- los retratos que no son: que la campanilla no cierre el paso
C.routes.campana = SA.join(C.routes.bodega)
for i, w in ipairs(C.routes.campana) do if w.hit == 'r_dama' then table.insert(C.routes.campana, i, {x=9370, y=1350, hit='r_marq'}); table.insert(C.routes.campana, i + 1, {x=9800, y=1350, calm=true}); break end end
function C.bot(G, I)
  local p = G.p
  if p.dead then return true end
  local R = C.routes[os.getenv('RUTA') or 'bodega']
  if C.fin then I.mx = 0; return true end
  local w = R[C.wp]
  if not w then I.mx = 0; return true end
  if not w.duel then CS.recover(C, G, R); w = R[C.wp] end
  local pcx, feet = p.x + p.w/2, p.y + p.h
  I.mx = 0; I.jump = true
  if w.duel then
    if C.duel and C.fad and H.hunt(G, I, function(e) return e == C.fad end) then return true end
    if not C.duel then I.mx = -1; return true end
    return SA.bot(C, G, I, {[C.wp]={x=pcx, y=feet, wait='nunca'}})
  end
  if w.calm then if C.gaDone then C.wp = C.wp + 1; return true end; return SA.bot(C, G, I, {[C.wp]={x=w.x, y=w.y, wait='nunca'}}) end
  if (w.wait == 'c12_ga' or w.calm) and H.hunt(G, I, function(e) return e.zone == 'ga' end) then return true end
  if w.leap then return CS.leap(C, G, I, w) end
  return SA.bot(C, G, I, R)
end

---------------------------------------------------------------- dibujo propio
local FONDO = {
  soportales={'fondo_soportales', arriba=0, abajo=0.2, m=1}, cocinas={'fondo_cocinas', arriba=0, abajo=0.22, m=0.95}, bodega={'fondo_bodegamarques', arriba=0, abajo=0.24, m=1.15},
  patio={'fondo_patiomarques', y0=280, arriba=0, abajo=0.1, modo='centro', asp=1, m=0.85}, cochera={'fondo_cochera', arriba=0, abajo=0.29, m=1}, salon={'fondo_salon', arriba=0, abajo=0.255, modo='centro', m=0.95},
  alcoba={'fondo_alcoba', arriba=0, abajo=0.28, modo='centro', m=1.05}, biblioteca={'fondo_biblioteca', arriba=0, abajo=0.2, m=1, dx=300}, retratos={'fondo_retratos', arriba=0, abajo=0.19, m=0.85},
  torre={'fondo_caracol', modo='alta', m=0.75}, despacho={'fondo_despacho', arriba=0, abajo=0.19, m=1.2},
}
local function snow(x0, x1, y) lg.setColor(0.8, 0.85, 0.94); for x = floor(x0/46)*46, x1, 46 do local r = min(30, (x1 - x0)/2); local a = max(x0 + r, min(x1 - r, x + 20)); lg.ellipse('fill', a, y + 1, r, 4 + 2*sin(x)) end end
local MAT = {
  style=function(s) return 'brick', 0.55 end,
  lip=function(a, b, y, sky)
    if sky and y < 1000 then K.strip('tiles', a, y - 4, b - a, 34, 0.95, a); K.strip('eave', a, y + 26, b - a, 22, 0.85, a); snow(a, b, y - 2)
    elseif sky then K.strip('jflag', a, y - 3, b - a, 24, 1, a); snow(a, b, y)
    elseif y == 1350 or y == 850 or y == 400 then K.strip('plank', a, y - 2, b - a, 22, 0.95, a); K.strip('cornice', a, y + 20, b - a, 18, 0.5, a)
    else K.strip('jcourse', a, y + 14, b - a, 30, 0.7, a); K.strip('jflag', a, y - 3, b - a, 24, 1, a); if y == 1900 and a > 7390 and a < 8900 and b <= 8910 then snow(a, b, y) end end
  end,
  roof=function(a, b, y) K.strip(y > 1500 and 'jceil' or 'coffer', a, y - 12, b - a, 34, 0.8, a) end,
}

function C.back(G, E, t, A)
  local T, v = K.tb, K.view
  local function on(a, b, y0, y1) return v.x1 > a and v.x0 < b and (not y0 or (v.y1 > y0 and v.y0 < y1)) end
  local function P(name, x, y, w, h, m, cy) T.spr(name, x, y, w, h, 0.5, cy or 1, 0, 1, m or 0.8) end
  local glow = function(...) CS.glow(A, ...) end
  CS.rooms(G, FONDO)
  CS.masses(G, MAT)
  if on(0, 4320, 1300, 2000) then
    -- los puestos de Navidad
    for i, x in ipairs(STALLS) do
      P('stall'..((i - 1) % 4 + 1), x, 1906, i % 2 == 0 and -250 or 250, 268, 0.92)
      if STALLS[i+1] then T.spr('xgarland', (x + STALLS[i+1])/2, 1648, STALLS[i+1] - x - 200, 170, 0.5, 0, 0, 1, 0.8) end      -- de toldo a toldo
      glow(x, 1780, 170, 0.13 + 0.02*sin(t*5 + i))
    end
    P('sedan', 830, 1906, nil, 150, 0.85); P('snowwood', 1420, 1906, 130); P('chestnuts', 2070, 1906, nil, 130, 0.95); P('wanted', 1930, 1906, nil, 170, 0.95); P('wanted', 3780, 1906, nil, 170, 0.95); P('xcart', 3260, 1906, nil, 160, 0.85); P('chestnuts', 3900, 1906, nil, 126, 0.95)
    glow(2070, 1850, 80, 0.22 + 0.04*sin(t*9)); glow(3900, 1850, 80, 0.22 + 0.04*sin(t*8))
  end
  if on(4320, 5740, 1500, 1950) then
    for i = 0, 3 do T.spr('hlamp', 4660 + i*330, 1560, nil, 80, 0.5, 0, 0, 1, 0.9); glow(4660 + i*330, 1616, 120, 0.2) end
    P('barrels3', 4900, 1904, nil, 100); P('snowwood', 5300, 1904, 130); P('wanted', 5060, 1906, nil, 170)
  end
  if on(5740, 7320, 1560, 1950) then
    P('oven', 5830, 1902, 150); P('ktable', 6420, 1902, 220); P('cupboard', 6995, 1904, nil, 156); P('ktable', 7230, 1902, 150)
  end
  if on(5900, 7900, 2080, 2450) then P('barrels3', 6250, 2422, nil, 110); P('barrels3', 7330, 2422, nil, 104); P('jsacks', 6860, 2422, 120); P('crates3', 7620, 2422, 110) end
  if on(7400, 8900, 1600, 1950) then P('snowwood', 7520, 1904, 130); P('xcart', 8760, 1906, nil, 140, 0.8) end
  if on(9000, 10300, 1560, 1950) then P('jsacks', 9520, 1904, 130); P('snowwood', 10200, 1904, 130) end
  if on(5740, 7320, 940, 1400) then P('mchair', 6050 + 60, 1354, nil, 112, 0.95); P('console', 6760, 1354, nil, 96, 0.9) end
  if on(6800, 7320, 500, 900) then P('mdesk', 6960, 856, 170, nil, 1); P('ledgpile', 6960, 782, nil, 40, 1); glow(6960, 770, 90, 0.16) end
  if on(9000, 10900, 900, 1400) then
    P('mcurtain', 9040, 1354, nil, 330, 0.9); P('mcurtain', 10860, 1354, nil, 330, 0.9)
    P('emperor', 9240, 1354, nil, 150, 0.95); P('console', 9820, 1354, nil, 100, 0.95); P('parmor', 10180, 1354, nil, 165, 0.95); P('mchair', 10420, 1354, nil, 112, 0.95)
  end
  if on(8900, 11000, 500, 800) then for _, x in ipairs{9330, 10300} do K.chimney(x, 746, 90, x == 9330 and 92 or 82, x) end end
  if on(5740, 7320, 0, 430) then
    P('ebony', 7220, 404, nil, 190, 1); P('mclock', 7120, 404, nil, 180, 1); P('parmor', 6800, 404, nil, 160, 0.95); P('mbrazier', 6600, 404, 110, nil, 1)
    P('mchair', 6170, 404, nil, 128, 1); P('mdesk', 6230, 406, 210, nil, 1.05); P('ledgpile', 6060, 406, nil, 74, 1); P('mglobe', 5880, 404, nil, 130, 1); P('mcurtain', 5780, 404, nil, 370, 0.9)
  end
end

local TIPS = {
  {x=700, y=1900, txt='Entre la gente no te ven, si no sacas la espada'},
  {x=5880, y=1900, txt='A oscuras solo ven lo que alumbra su farol. Un golpe por la espalda los derriba'},
  {x=6170, y=1350, txt='Los invitados del marqués también tapan. Cruza entre ellos'},
  {x=8860, y=1350, cond=function(G) return keys(G) < 2 end, txt='Dos cerrojos: uno se abre con la llave de la bodega y otro con la de la alcoba'},
  {x=8960, y=740, txt='Los faroles de la fiesta van y vienen: salta cuando se acerquen'},
}
function C.draw(G, E, t, A, x0, x1)
  local T, v, L = K.tb, K.view, G.L
  local function on(a, b, y0, y1) return x1 > a and x0 < b and (not y0 or (v.y1 > y0 and v.y0 < y1)) end
  local glow = function(...) CS.glow(A, ...) end
  -- pilares de los soportales
  if on(4300, 5760, 1500, 1950) then
    for i = 0, 3 do
      local x = 4345 + i*440
      K.fill('stone', x - 26, 1560, 52, 340, 'stone', 0.8, 0, 0, 256); lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', x + 8, 1560, 18, 340)
      K.fill('stone', x - 38, 1560, 76, 26, 'stone', 0.95, 0, 0, 256); K.fill('stone', x - 36, 1874, 72, 26, 'stone', 0.95, 0, 0, 256)
    end
  end
  -- los faroles del patio: la soga de lado a lado y cada farol con su tablilla
  if on(7400, 8900, 300, 900) then
    K.fill('wood', 8922, 270, 18, 470, 'wood', 0.8, 0, 0, 256); K.ropeLine(8930, 300, 7400, 147, 8, 1)            -- del mástil del tejado al torreón
    do
      for _, s in ipairs(L.solids) do if s.farol then
        local cx = s.x + s.w/2
        local ry = s.y - 170
        K.ropeLine(cx - 62, s.y + 2, cx, ry, 4, 1); K.ropeLine(cx + 62, s.y + 2, cx, ry, 4, 1); K.ropeLine(cx, ry, cx, 300 - (8930 - cx)*0.1, 5, 1)
        K.strip('plank', s.x, s.y, s.w, 13, 1.05, 0); lg.setColor(1, 0.9, 0.7, 0.35); lg.rectangle('fill', s.x, s.y, s.w, 2)
        T.spr('hlamp', cx, s.y + 12, nil, 78, 0.5, 0, 0, 1, 1); glow(cx, s.y + 66, 130, 0.3 + 0.03*sin(t*5 + cx))
      end end
    end
  end
  if on(7300, 7560, 200, 440) then glow(7360, 340, 170, 0.28 + 0.03*sin(t*4)) end                    -- la única ventana con luz
  for _, s in ipairs(L.solids) do if (s.name == 'balE' or s.name == 'balO' or s.name == 'balB' or s.name == 'alf') and on(s.x, s.x + s.w, s.y - 100, s.y + 60) then K.strip('coping', s.x, s.y - 2, s.w, 24, 0.95, 0); snow(s.x, s.x + s.w, s.y) end end
  -- las llaves, cada una en su clavo, y su marca
  for _, k in ipairs(KEYS) do
    if on(k.x - 100, k.x + 100, k.y - 200, k.y + 20) and not G.flags[k.id] then
      local y = k.y - 92 + 2*sin(t*2)
      glow(k.x, y, 70 + 6*sin(t*4), 0.45)
      if not T.spr('jkey', k.x, y, nil, 44, 0.5, 0.5, 0.1*sin(t*2)) then
        lg.setColor(0.25, 0.16, 0.05); lg.setLineWidth(7); lg.circle('line', k.x, y - 12, 9); lg.line(k.x, y - 3, k.x, y + 24); lg.line(k.x, y + 22, k.x + 11, y + 22); lg.line(k.x, y + 14, k.x + 9, y + 14)
        lg.setColor(0.95, 0.78, 0.35); lg.setLineWidth(4); lg.circle('line', k.x, y - 12, 9); lg.line(k.x, y - 3, k.x, y + 24); lg.line(k.x, y + 22, k.x + 11, y + 22); lg.line(k.x, y + 14, k.x + 9, y + 14)
      end
      CS.mark(A, k.m, k.x, k.y - 150, x0, x1)
    end
  end
  for _, s in ipairs(L.solids) do if s.kind == 'gate' then local m = s.lever == 'c12_llave1' and 'I' or s.lever == 'c12_llave2' and 'II'; if m then CS.mark(A, m, s.x + 20, (s.by or s.y) - 24, x0, x1, s.open) end end end
  -- los tres retratos que se mueven
  if on(9200, 10800, 900, 1400) then
    for _, lv in ipairs(L.levers) do
      local q = PORT[lv.id]
      local hit = G.flags[lv.id]
      if C.gaDone and not hit then glow(lv.x, 1120, 170, 0.12 + 0.05*sin(t*3 + lv.x)) end
      T.spr(q[1], lv.x, 1240, nil, 240, 0.5, 1, hit and 0.12 or 0, 1, q[2])
    end
  end
  -- los candeleros del despacho
  if on(5740, 7400, 0, 430) then
    for _, c in ipairs(CANDLES) do
      T.spr(c.on and 'mcandle' or 'mcandle0', c.x, 404, nil, 150, 0.5, 1); if c.on then glow(c.x, 270, 150 + 6*sin(t*8 + c.x), 0.35) else lg.setColor(0.7, 0.7, 0.75, 0.25); for k = 0, 3 do lg.circle('fill', c.x + 5*sin(t*2 + k), 254 - k*16 - (t*20 % 16), 4 + k*2) end end
    end
  end
  CS.tips(G, TIPS)
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

-- por delante de Montiel: la gente que lo tapa
function C.drawFront(G, E, t, A, x0, x1)
  CS.drawFront(A, C.crowds, x0, x1)
  if G.pHidden then CS.hiddenIcon(G, t) end
  lg.setColor(1, 1, 1)
end
function C.overlay(G, E, t, A)
  local r = C.room
  CS.overlay(C, G, A, not C.fin and G.p.x > 5740 and keys(G) < 2 and 'llaves de la galería '..keys(G)..'/2' or nil)
end
return C
