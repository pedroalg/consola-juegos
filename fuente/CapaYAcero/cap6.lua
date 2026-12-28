-- Capítulo 6: El Arenal. Guion, disparadores y sucesos sobre arenal.lua (ver escena.lua).
-- Reglas del capítulo: Montiel no pregunta por la flota (lo hace Vela, y esa pregunta lo delata); Nuño está vivo, viste de gris,
-- dice siempre «mi capitán» y no pelea (el duelo es en el capítulo 8); Bracamonte dice la verdad; la emboscada se gana,
-- pero a Montiel lo prenden después; la Urraca queda libre (capítulo 7: la Cárcel Real).
-- Mecánica nueva: la pistola de rueda (game.lua, G.hasGun): un tiro, se recarga en cada farol.
local S = require 'sfx'
local K = require 'kit'
local lg = love.graphics
local V = require 'voces'
local C = {}
local abs, min, max, floor = math.abs, math.min, math.max, math.floor

local M, U, ES, VE, NU, BR = 'MONTIEL', 'LA URRACA', 'ESPERANZA', 'VELA', 'NUÑO', 'BRACAMONTE'
local function say(who, txt) return {who=who, txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c6_arriaga', x=2255, y=332, name='Lope Arriaga', role='Arcabucero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c6_oliva', x=5520, y=70, name='Fermín Oliva', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c6_rincon', x=11350, y=500, name='Bartolomé Rincón', role='Tambor.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c6_beltran', x=14250, y=180, name='Santos Beltrán', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas (solo paran el juego la página del principio y el final)
C.scenes = {
  intro = {
    {brief={chapter='CAPÍTULO SEXTO', title='El Arenal', goal='encuentra la plata antes de que embarque',
      text='Sevilla, mediados de julio. Los carros de la plata han entrado en la ciudad antes que vosotros. Todo lo que entra o sale de Sevilla pasa por el Arenal, el puerto del río. Allí manda en las barcas una mujer, Esperanza, y allí os espera Vela con noticias.'}},
  },
  final = {
    say(BR, 'Dese preso, capitán. No me gusta cómo se ha hecho.'),
    say(VE, 'Perdóname. Tienen a mi chico.'),
    say(U, '¡Lo sacaré!'),
    {snd={'bell', 0.8}, title='Capítulo 7', sub='La Cárcel Real'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

function C.who(G, E, who)
  if who == M then return G.p end
  if who == U then return C.urraca end
  if who == ES then return C.esp end
  if who == VE then return C.vela end
  if who == NU then return C.nuno end
  if who == BR then return C.brac end
end

-- dónde espera la Urraca
local POSTS = {{250, 520}, {1960, 520}, {3140, 520}, {7700, 420}, {8980, 420}, {14930, 480}, {15620, 480}}
-- la emboscada del muelle final: tres tandas de soldados de gris
local X0, X1 = 15480, 16820
local WAVES = {
  {{15560, 'guard'}, {16660, 'guard'}, {16760, 'halberd'}},
  {{15540, 'guard'}, {15660, 'sailor'}, {16700, 'guard'}},
  {{15540, 'halberd'}, {15660, 'guard'}, {16740, 'guard'}},
  {{15530, 'halberd'}, {15640, 'guard'}, {16660, 'halberd'}, {16760, 'guard'}},
}

---------------------------------------------------------------- disparadores por lugar
C.triggers = {
  {id='pistola', x0=180, x1=330, y0=510, y1=530, fn=function(G, E)
    G.hasGun = true; G.gunN = 1
    E.say{{U, 'Toma. La cogí en la venta. Un tiro, nada más.'}}
    E.note('Pistola de rueda: botón PISTOLA (tecla E, o LB en el mando). Un tiro. Se recarga en cada farol', 7)
  end},
  {id='esperanza', x0=350, x1=520, y0=510, y1=530, fn=function(G, E)
    E.say{{ES, 'Aquí todo flota menos las promesas. Primero se paga.'}, {ES, 'La plata sale por la Aduana. Mis barcas te dejan detrás.'}}
    E.setGoal('Cruza el mercado hasta la Aduana', {x=3960, y=460}, 'Grúa')
  end},
  {id='grua', x0=3060, x1=3300, y0=510, y1=530, fn=function(G, E)
    E.say{{U, 'Ese de la grúa no se alcanza con espada.'}}
    E.setGoal('Tumba al tirador de la grúa con la pistola', {x=3635, y=150}, 'Tirador')
  end},
  {id='barcos', x0=4040, x1=4140, y0=510, y1=530, fn=function(G, E)
    E.say{{U, '¡Cuchillos! Páralos y se los devuelves.'}}
    E.setGoal('Cruza los galeones hasta la Aduana', {x=7600, y=380}, 'Aduana')
  end},
  {id='vela', x0=8660, x1=8840, y0=410, y1=430, fn=function(G, E)
    E.say{{VE, '¡Capitán! ¿Se sabe algo de la flota?'}, {U, 'Las cajas de Toledo. Las están subiendo a ese barco.'}}
    E.setGoal('Sigue las cajas: a las barcas', {x=9850, y=420}, 'Barcas')
  end},
  {id='rio', x0=9680, x1=9800, y0=410, y1=430, fn=function(G, E)
    E.setGoal('Cruza el río de barca en barca', {x=13660, y=440}, 'Galeón')
  end},
  {id='galeon', x0=13640, x1=13860, y0=440, y1=500, fn=function(G, E)
    E.setGoal('Cruza el galeón de las cajas', {x=14800, y=440}, 'Muelle')
  end},
  {id='muelle', x0=15480, x1=15700, y0=470, y1=490, fn=function(G, E)
    E.say{{U, 'Capitán, esto huele mal.'}}
    E.setGoal('Busca la plata en el muelle', {x=16000, y=440}, 'Muelle')
  end},
  {id='nuno', x0=15950, x1=16600, y0=470, y1=490, fn=function(G, E)
    C.nuno.hidden = false
    E.q = {}
    E.say{{NU, 'Diecisiete, mi capitán. Yo era el diecisiete.'}, {M, 'Te lloré, Nuño.'}, {M, '¿Quién te paga?'}, {NU, 'No suba más. Esta vez no hay socorro.'}}
    E.setGoal('Es una emboscada: aguanta')
    C.amb = 0; C.ambT = 2.2
  end},
}

---------------------------------------------------------------- sucesos
C.on = {
  gun = function(G, E)
    if E.once('tiro1') then E.note('Un tiro. La pistola se recarga en el siguiente farol', 4) end
  end,
  gunempty = function(G, E)
    if (C.emptyT or 0) <= 0 then C.emptyT = 3; E.note('La pistola está gastada: se recarga en el siguiente farol', 3) end
  end,
  respawn = function(G, E, full)
    if G.flags.c6_pistola or E.seen.pistola then G.hasGun = true; G.gunN = 1 end
    -- si caes en la emboscada, vuelve a empezar la tanda en la que estabas
    if C.amb and C.amb > 0 and not G.flags.c6_fin then
      for _, e in ipairs(G.enemies) do if e.amb and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
      C.amb = C.amb - 1; C.ambT = 2.5
    end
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
  C.urraca = E.npc('urraca', POSTS[1][1], POSTS[1][2], 'idle', -1); C.post = 1
  C.esp = E.npc('monk', 520, 520, 'idle', -1); C.esp.skin = 'esperanza'
  C.vela = E.npc('ibarra', 8900, 420, 'idle', -1); C.vela.skin = 'vela'; C.vela.sc = 1.08
  C.nuno = E.npc('guard', 16260, 250, 'idle', -1); C.nuno.skin = 'nuno'; C.nuno.hidden = true
  C.brac = E.npc('elite', 15500, 480, 'idle', 1); C.brac.hidden = true
  C.crane = nil
  for _, e in ipairs(G.enemies) do if e.crane then C.crane = e end end
  C.amb, C.ambT, C.endT, C.loadT, C.emptyT = nil, 0, nil, 0, 0
  G.hasGun = E.seen.pistola and true or nil; G.gunN = G.hasGun and 1 or 0
  E.setGoal('Busca a Esperanza en el mercado', {x=520, y=460}, 'Mercado')
end

function C.update(G, E, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  local u = C.urraca
  -- música: la del puerto, y la de la emboscada mientras dura
  local sc = (C.amb and not G.flags.c6_fin) and 'emboscada/waves' or 'arenal/waves'
  if S.on and S.scene ~= sc then
    S.setScene(sc:match('^(%a+)'), sc:match('/(%a+)$'))
    S.setMusic(true)
  end
  C.emptyT = max(0, (C.emptyT or 0) - dt)

  -- la Urraca aparece en el siguiente sitio cuando no la ves llegar
  local nx = POSTS[C.post + 1]
  if nx and not C.endT and pcx > nx[1] - 900 and abs(u.x - pcx) > 720 and abs(nx[1] - pcx) > 300 then
    C.post = C.post + 1
    u.x = nx[1] - u.w/2; u.y = nx[2] - u.h; u.face = pcx < nx[1] and -1 or 1
  end

  -- la grúa: si gastaste el tiro y el tirador sigue arriba, la Urraca te vuelve a cargar la pistola
  local cr = C.crane
  if cr and cr.state ~= 'dead' and G.hasGun and (G.gunN or 0) <= 0 and pcx > 3000 and pcx < 3960 then
    C.loadT = C.loadT + dt
    if C.loadT > 5 then C.loadT = 0; G.gunN = 1; S.play('check', 0.4, 1.3); E.note('La Urraca te carga la pistola otra vez', 3) end
  else C.loadT = 0 end
  if cr and cr.state == 'dead' and E.once('grua_ok') then E.setGoal('Sigue hacia los galeones', {x=4200, y=480}, 'Galeones') end

  -- la emboscada: tres tandas; hasta que no cae la última no se abre el muelle
  if C.amb and not G.flags.c6_fin then
    local left = 0
    for _, e in ipairs(G.enemies) do if e.amb and e.state ~= 'dead' then left = left + 1; e.hunt = true end end
    if left == 0 then
      C.ambT = C.ambT - dt
      if C.ambT <= 0 and not p.dead then
        if C.amb >= #WAVES then
          G.flags.c6_fin = true; E.q = {}; E.setGoal(nil)
          C.endT = 1.4; S.play('fanfare', 0.5)
        else
          C.amb = C.amb + 1; C.ambT = 1.6
          for _, w in ipairs(WAVES[C.amb]) do
            local e = G.addEnemy{x=w[1], y=480, kind=w[2], minX=X0, maxX=X1}
            if w[2] == 'guard' then e.skin = 'gris' end
            e.state = 'chase'; e.alert = 0.8; e.cool = 0.8 + math.random()*0.6; e.amb = true; e.hunt = true
          end
          S.play('gate', 0.5, 0.8)
          if C.amb == 1 then E.say{{U, '¡Salen de todas partes!'}}
          elseif C.amb == #WAVES then E.note('La última tanda', 3) end
        end
      end
    end
  end

  -- ganada la emboscada: llega Bracamonte con los suyos y prende a Montiel
  if C.endT then
    C.endT = C.endT - dt
    if C.endT <= 0 and not E.line and not E.q[1] and p.ground then
      C.endT = nil
      local b, v = C.brac, C.vela
      b.hidden = false; b.x = pcx - 150 - b.w/2; b.y = feet - b.h; b.face = 1
      v.x = pcx - 260 - v.w/2; v.y = feet - v.h; v.face = 1
      u.x = 16740 - u.w/2; u.y = 480 - u.h; u.face = -1
      C.nuno.hidden = true
      p.face = -1; p.vx = 0
      E.play('final')
    end
  end
end

---------------------------------------------------------------- autómata de pruebas
function C.bot(G, I)
  if G.p.bar or G.p.barLast or G.p.zip or G.p.shim then return require('soltura').bot(G, I) end
  local p = G.p
  if VERBOSE and floor(G.t*120) % 600 == 0 then print('C6', floor(G.t), floor(p.x), floor(p.y+p.h), C.amb, C.endT, G.flags.c6_fin, G.st) end
  local pcx = p.x + p.w/2
  if p.dead then return false end
  -- el tirador de la grúa: de cara a él, y el tiro
  local cr = C.crane
  if cr and cr.state ~= 'dead' and G.hasGun and (G.gunN or 0) > 0 and pcx > 3100 and pcx < 3960 and p.ground then
    local near = false
    for _, e in ipairs(G.enemies) do if e ~= cr and e.state ~= 'dead' and abs(e.x - p.x) < 260 and abs(e.y - p.y) < 80 then near = true end end
    if not near then
      if pcx > 3330 then I.mx = -1; return true end
      I.mx = 0; p.face = 1; I.gunP = true; return true
    end
  end
  -- un tirador de cuchillos que se ha quedado atrás, con la reja cerrada: volver a por él
  local back, close = nil, false
  for _, e in ipairs(G.enemies) do
    if e.state ~= 'dead' and e ~= cr and abs(e.y + e.h - p.y - p.h) < 90 then
      local d = e.x + e.w/2 - pcx
      if abs(d) < 130 then close = true end
      if e.zone and e.kind == 'sailor' and d < -130 and d > -1200 then back = true end
    end
  end
  if back and not close then I.mx = -1; return true end
  -- la emboscada: ir a por el que quede lejos
  if C.amb and not G.flags.c6_fin then
    local best
    for _, e in ipairs(G.enemies) do
      if e.amb and e.state ~= 'dead' then local d = e.x + e.w/2 - pcx; if not best or abs(d) < abs(best) then best = d end end
    end
    if best and abs(best) > 110 then I.mx = best > 0 and 1 or -1; return true end
    if not best then I.mx = pcx > 16100 and -1 or 0; return true end
  end
  return false
end

---------------------------------------------------------------- dibujo propio del capítulo
-- Por delante del decorado y detrás de los personajes: los puestos del mercado, las cajas de Toledo, las atalayas y la pistola en la mano
local PROPS = {
  {'stallA', 640, 520, 190}, {'baskets', 800, 520, 84}, {'stallB', 1330, 520, 190}, {'handcart', 1560, 520, 100}, {'stallA', 2040, 520, 190, true},
  {'nets', 2500, 520, 150}, {'amphorae', 2700, 520, 96}, {'sacks3', 3140, 520, 96}, {'anchor', 3800, 520, 104},
  {'sacks3', 7700, 420, 96}, {'ctable', 8760, 420, 120}, {'tcrates', 9000, 420, 100}, {'tcrateOpen', 9110, 420, 84}, {'tcrates', 9330, 420, 100, true},
  {'strongbox', 9480, 420, 90}, {'anchor', 9760, 420, 100},
  {'nets', 14900, 480, 150}, {'tcrates', 15060, 480, 100}, {'tcrates', 15170, 480, 100, true}, {'amphorae', 15700, 480, 96},
  {'tcrateOpen', 16560, 480, 84}, {'strongbox', 16680, 480, 90}, {'handcart', 17100, 480, 100},
}
function C.draw(G, E, t, A, x0, x1)
  local T = K.tb
  local p = G.p
  for _, q in ipairs(PROPS) do
    if q[2] > x0 - 300 and q[2] < x1 + 300 then T.spr(q[1], q[2], q[3] + 3, nil, q[4], 0.5, 1, 0, 1, 1) end
  end
  -- las atalayas: su suelo queda a la altura del sólido
  for _, s in ipairs(G.L.solids) do
    if (s.name == 'grua' or s.name == 'balcon') and s.x > x0 - 400 and s.x < x1 + 400 then
      local base = s.name == 'grua' and 520 or 480
      local h = (base - s.y)/0.66
      T.spr('lookout', s.x + s.w/2, base + 2, nil, h, 0.5, 1, 0, 1, 1)
    end
  end
  -- la pistola en la mano mientras dura el gesto del tiro
  if (p.gunT or 0) > 0 and not p.dead then
    T.spr('pistol', p.x + p.w/2 + p.face*34, p.y + 30, p.face*40, 18, 0.3, 0.5, 0, 1, 1)
  end
end

return C
