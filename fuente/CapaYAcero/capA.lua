-- La sala de armas (armas.lua): no es un capítulo, sino un sitio para probar las peleas.
-- Cada rival sale con las mismas reglas que en su capítulo (vida, guardia, variante y figura). Lo que en los capítulos hace
-- el guion de cada jefe (la Serrana tira de pistolas, Mondragón suelta la caja tras cargar) se repite aquí.
-- Al vencer al rival vuelve a salir; al caer tú, también, y siempre con la vida entera.
local S = require 'sfx'
local K = require 'kit'
local C = {}
local abs, max = math.abs, math.max
local X0, X1 = 470, 1930           -- por donde se mueven los rivales

-- n = nombre; d = lo que se le pasa al juego (uno o varios); tip = cómo se le vence
C.rivals = {
  {n='Corchete', tip='Párale el golpe y contesta, o entra cuando acaba de pegar.', d={{kind='guard'}}},
  {n='Alabardero', tip='Llega lejos y pega lento: salta o apártate, y entra después.', d={{kind='halberd'}}},
  {n='Ballestero', tip='Para el virote o pásalo en barrido, y ciérrale la distancia.', d={{kind='archer'}}},
  {n='Mosquetero', tip='Como el ballestero, pero la bala llega antes.', d={{kind='archer', musket=true, skin='mosquetero'}}},
  {n='Espadachín', tip='Se cubre: rómpele la guardia con el golpe fuerte o párale.', d={{kind='elite', sub='espada', gmax=3, hp=5}}},
  {n='Matón', tip='Pincha rápido y de cerca.', d={{kind='guard', sub='thug'}}},
  {n='El del garrote', tip='El garrote no se para: apártate y pega después.', d={{kind='halberd', sub='club', skin='club', sc=1.06, hp=4}}},
  {n='Alumno de Luján', tip='Se cubre bien: golpe fuerte o parada.', d={{kind='guard', sub='alumno', gmax=2}}},
  {n='Bandolero', tip='Primero dispara, con aviso; después saca la espada.', d={{kind='guard', sub='bandolero', gmax=2}}},
  {n='Monje', tip='El del monasterio.', d={{kind='monk'}}},
  {n='Tres corchetes', tip='Varios a la vez: que no te rodeen.', d={{kind='guard'}, {kind='guard'}, {kind='halberd'}}},
  {n='El alguacil Bracamonte', boss=true, tip='Solo se le hiere después de pararle un golpe.', d={{kind='elite'}}},
  {n='Los hermanos Cordero', boss=true, tip='Blas pega fuerte y Gil pega rápido: sepáralos.',
    d={{kind='halberd', sub='twin', side=-1, hp=12, gmax=4, skin='blas', sc=1.13, label='BLAS'}, {kind='elite', sub='twin', side=1, hp=12, gmax=4, skin='gil', sc=0.98, label='GIL'}}},
  {n='El capitán Vogel', boss=true, tip='Alabarda larga y mucha guardia.', d={{kind='halberd', sub='vogel', hp=14, gmax=4, sc=1.3, label='VOGEL', skin='vogel', nokill=true}}},
  {n='El maestro Luján', boss=true, tip='Lo para casi todo: párale tú y contesta.', d={{kind='elite', sub='lujan', hp=15, gmax=6, label='LUJÁN', nokill=true}}},
  {n='La Serrana', boss=true, tip='Hiérela cuando recarga, o tras pararle la espada.', d={{kind='elite', sub='serrana', skin='serrana', hp=12, gmax=6, label='LA SERRANA', nokill=true}}},
  {n='Ginés Mondragón', boss=true, tip='Espera a que embista: al acabar suelta la caja un momento.', d={{kind='elite', sub='mondragon', skin='mondragon', hp=16, gmax=6, label='MONDRAGÓN', nokill=true}}},
  {n='Don Nuño', boss=true, tip='Para su estocada y contesta.', d={{kind='elite', sub='nuno', skin='nuno', hp=14, gmax=6, label='DON NUÑO', nokill=true}}},
}

C.names = {}
C.scenes = {}
C.triggers = {}
function C.who(G, E, who) if who == 'MONTIEL' then return G.p end end

local function clear(G)
  for _, e in ipairs(G.enemies) do e.gone = true; e.state = 'dead'; e.t = 9 end
  G.enemies = {}; G.bolts = {}; G.busy = nil
end

local function spawn(G, E)
  local p = G.p
  local r = C.rivals[C.i]
  local pcx = p.x + p.w/2
  clear(G)
  C.live = {}
  local far = pcx < 1200 and 1 or -1
  for k, d0 in ipairs(r.d) do
    local d = {}
    for a, b in pairs(d0) do d[a] = b end
    d.x = pcx + far*(520 + (k-1)*130); d.y = 720; d.minX, d.maxX = X0, X1
    if d.side then d.x = 1200 + d.side*560 end                 -- los Cordero, uno por cada lado
    d.x = max(X0 + 40, math.min(X1 - 40, d.x))
    local e = G.addEnemy(d)
    e.face = e.x < p.x and 1 or -1
    if d.musket then e.musket = true end
    if d.skin then e.skin = d.skin end
    if e.state == 'wait' or e.state == 'patrol' then e.state = 'chase' end
    e.t = 0; e.alert = 0.8; e.cool = 1.2
    if e.boss then e.phase = 2 end
    C.live[#C.live+1] = e
  end
  p.hp = p.maxhp; G.rewN = G.rewMax; G.gunN = 1
  C.againT, C.sT, C.wasCharge = nil, 5, false
  E.setGoal((r.boss and 'Jefe: ' or 'Rival: ')..r.n)
  E.note(r.tip, 5)
end

local function change(G, E, dir)
  C.i = (C.i - 1 + dir) % #C.rivals + 1
  S.play('gate', 0.5, 1.2)
  spawn(G, E)
end

C.on = {
  lock = function(G, E) if not C.lockTip then C.lockTip = true; E.note('¡Espadas trabadas! Pulsa ESPADA justo cuando el aro se cierre', 4) end end,
  respawn = function(G, E, full) spawn(G, E) end,
  tiro = function(G, E, e)                      -- la Serrana lleva dos pistolas: segundo tiro enseguida, y después recarga
    if e.sub ~= 'serrana' then return end
    C.shots = (C.shots or 0) + 1
    if C.shots < 2 then e.shot = false; e.t = 0.35
    else e.state = 'stun'; e.t = -0.9; e.guard = 0; e.shout = 'Recargo…'; e.shoutT = 1.2; E.note('Está recargando: ahora', 2) end
  end,
  door = function(G, E) return false end,
}

function C.setup(G, E)
  G.night = false; G.dusk = nil
  G.hasGun = true; G.gunN = 1
  C.i = C.i or 1
  C.armed = true
  C.first = true
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if C.first then C.first = nil; spawn(G, E); E.note('Extremos del patio: otro rival. PARADA dos veces: golpe de capa', 7) end

  -- cambiar de rival: llegar a un extremo; se vuelve a armar al volver al centro
  if not p.dead then
    if C.armed and pcx < 330 then C.armed = false; change(G, E, -1)
    elseif C.armed and pcx > 2070 then C.armed = false; change(G, E, 1)
    elseif pcx > 520 and pcx < 1880 then C.armed = true end
  end

  -- vencido el rival, vuelve a salir
  local left = 0
  for _, e in ipairs(C.live or {}) do if e.state ~= 'dead' and e.state ~= 'kneel' then left = left + 1 end end
  if left == 0 and C.live and not C.againT then C.againT = 2.4; p.hp = p.maxhp; E.note('Vencido. Vuelve a salir.', 2) end
  if C.againT then
    C.againT = C.againT - dt
    if C.againT <= 0 and not p.dead then spawn(G, E) end
    return
  end

  -- lo que en su capítulo hace el guion de cada jefe
  for _, e in ipairs(C.live or {}) do
    if e.sub == 'serrana' and e.state ~= 'kneel' then
      C.sT = C.sT - dt
      if e.state == 'chase' and C.sT <= 0 and abs(e.y + e.h - feet) < 80 and not p.dead then
        local dir = (pcx < e.x + e.w/2) and -1 or 1
        e.face = dir; e.shot = false; C.shots = 0; C.sT = 6; e.took = 0
        e.state = 'pistol'; e.t = 0; e.vx = -dir*460
      end
    elseif e.sub == 'mondragon' and e.state ~= 'kneel' then
      if C.wasCharge and e.state == 'recover' then
        e.state = 'stun'; e.t = -1.3; e.guard = 0; e.took = 0
        E.note('Ha soltado la caja: ahora', 2)
      end
      C.wasCharge = e.state == 'charge'
    end
  end
end

function C.bot(G, I) return false end

function C.back(G, E, t, A)
  local T = K.tb
  local function P(name, x, y, w, h, m) T.spr(name, x, y, w, h, 0.5, 1, 0, 1, m or 0.85) end
  T.backdrop('fondo_patio', -345, 2745, 163, 640, 0.95)
  local y = 722
  P('orange', 120, y, nil, 150); P('swords', 520, y, nil, 96); P('panoply', 760, 452, nil, 120, 0.9); P('dummy', 960, y, nil, 132)
  P('tbench', 1220, y, 150); P('target', 1460, y, nil, 126); P('jugs', 1660, y, 100); P('lectern', 1850, y, nil, 120); P('orange', 2290, y, nil, 150)
  for _, x in ipairs{250, 900, 1500, 2150} do T.spr('pennon', x, 300, nil, 130, 0.5, 0, 0, 1, 0.9) end
end

-- junto a cada pendón, qué rival espera
function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  local n = #C.rivals
  local function sign(x, top, txt)
    lg.setColor(0.08, 0.05, 0.04, 0.72); lg.rectangle('fill', x - 150, 540, 300, 74, 10, 10)
    lg.setColor(0.85, 0.68, 0.36, 0.9); lg.setLineWidth(2); lg.rectangle('line', x - 150, 540, 300, 74, 10, 10)
    lg.setFont(A.fSmall); lg.setColor(0.9, 0.8, 0.6, 0.9); lg.printf(top, x - 150, 546, 300, 'center')
    lg.setFont(A.fText); lg.setColor(1, 0.93, 0.78, 1); lg.printf(txt, x - 150, 572, 300, 'center')
  end
  sign(250, '‹ anterior', C.rivals[(C.i - 2) % n + 1].n)
  sign(2150, 'siguiente ›', C.rivals[C.i % n + 1].n)
  lg.setColor(1, 1, 1, 1); lg.setLineWidth(1)
end

return C
