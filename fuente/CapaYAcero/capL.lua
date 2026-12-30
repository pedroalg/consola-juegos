-- Guion de El laberinto (laberinto.lua), nivel de prueba (2.76; rehecho en la 2.77): todo lo que el nivel tiene de propio.
--  · dibujo esquemático en gris: los sólidos con gris=true, el filo claro de los suelos (L.lips) y el nombre de cada sala
--  · faroles que valen en cualquier orden: el último que tocas es donde vuelves (el juego solo sabe avanzar en fila: aquí
--    L.checkpoints tiene un único punto y este guion lo va moviendo)
--  · frascos: cada uno da una vida más para lo que queda de nivel
--  · la puerta no se abre hasta dar un tajo a la palanca del capitán; no hay flecha de objetivo, solo avisos junto a cada cosa nueva
--  · reloj y resumen al salir
--  · autómata por puntos de paso (C.routes), para comprobar que cada camino se puede hacer: RUTA=arriba|abajo|todo
local S = require 'sfx'
local K = require 'kit'
local C = {names={}, scenes={}, triggers={}}
local lg = love.graphics
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
function C.who(G, E, who) if who == 'MONTIEL' then return G.p end end

local function clock(t) return string.format('%d:%02d', floor(t/60), floor(t) % 60) end

-- la cámara enseña la reja que abre una palanca o una losa (G.peek, en game.lua)
function C.peek(G, id)
  local gs = {}
  for _, s in ipairs(G.L.solids) do if s.kind == 'gate' and s.lever == id then gs[#gs+1] = s end end
  if gs[1] then G.peek = {x=gs[1].x + 20, y=gs[1].y + 120, gates=gs, t=0} end
end
function C.locks(G) local n = 0; for _, id in ipairs{'salida', 'salida2', 'salida3', 'salida4'} do if G.flags[id] then n = n + 1 end end return n end
-- cada palanca y su reja llevan la misma marca
local MARK = {salida='I', salida2='II', salida3='III', salida4='IV', e='A', sec='B', atajo='C', atajo2='D', losa1='L'}

C.on = {
  lever = function(G, E, lv)
    C.peek(G, lv.id)
    if lv.id:sub(1, 6) == 'salida' then
      local n = C.locks(G)
      if n == 4 then G.doorOpen = true; G.doorT = 0; E.note('Las cuatro rejas de la salida están abiertas. Vuelve a la puerta.', 6)
      else E.note('Se abre una de las cuatro rejas de la salida. '..(n == 3 and 'Queda una.' or 'Quedan '..(4 - n)..'.'), 5) end
    elseif lv.id == 'sec' then E.note('La reja de este cuarto se abre.', 4)
    elseif lv.id == 'atajo' or lv.id == 'atajo2' then E.note('Un atajo: esta reja ya no se cierra.', 4)
    elseif lv.id == 'e' then E.note('Se abre la sala del capitán.', 5) end
  end,
  door = function(G, E)
    if C.done then return C.endT ~= nil end
    C.done = true; C.endT = 5
    local n = 0; for _, f in ipairs(G.L.frascos) do if f.got then n = n + 1 end end
    S.play('fanfare', 0.6)
    E.note('Has salido en '..clock(C.t)..'. Frascos: '..n..' de '..#G.L.frascos..'. Doblones: '..G.gold..' de '..G.goldMax..'.', 6)
    return true
  end,
  respawn = function(G, E) if C.wpAt then C.wp = C.wpAt end end,
}

function C.setup(G, E)
  local L = G.L
  G.night = false; G.dusk = nil
  G.doorOpen = false; G.doorT = 0
  C.t, C.done, C.endT, C.far, C.wp, C.wpAt, C.bt, C.room = 0, false, nil, 1, 1, 1, {}, nil
  for _, f in ipairs(L.frascos) do f.got = false end
  for _, pl in ipairs(L.plates) do pl.seen = nil end
  L.checkpoints[1].x, L.checkpoints[1].y = L.faroles[1].x, L.faroles[1].y
  for _, e in ipairs(G.enemies) do if e.tag == 'capitán' then e.hp, e.maxhp, e.gmax, e.guard = 7, 7, 5, 5 end end       -- el capitán aguanta más que un guardia
  E.note('Busca la salida. Aquí nadie te dice por dónde.', 6)
end

function C.update(G, E, dt)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if not C.done then C.t = C.t + dt end
  if C.endT then C.endT = C.endT - dt; if C.endT <= 0 then C.endT = nil; G.st = 'end'; G.endT = 0; S.play('bell', 0.6) end end
  if p.dead then return end
  for i, f in ipairs(L.faroles) do
    if i ~= C.far and p.ground and abs(pcx - f.x) < 46 and abs(feet - f.y) < 6 then
      C.far = i; C.wpAt = C.wp
      L.checkpoints[1].x, L.checkpoints[1].y = f.x, f.y
      p.hp = p.maxhp; G.rewN = G.rewMax; G.cpFlash = 1.2; S.play('check', 0.5)
    end
  end
  for _, pl in ipairs(L.plates) do if pl.down and not pl.seen then pl.seen = true; C.peek(G, pl.id) end end
  for _, f in ipairs(L.frascos) do
    if not f.got and abs(pcx - f.x) < 30 and abs(feet - f.y) < 70 then
      f.got = true; p.maxhp = p.maxhp + 1; p.hp = p.maxhp
      S.play('check', 0.6, 0.8); S.play('coin', 0.4, 0.7)
      E.note('Un frasco escondido: una vida más.', 4)
    end
  end
end

---------------------------------------------------------------- dibujo en gris
local TIPS = {
  {x=1040, y=1300, txt='La salida está detrás de cuatro rejas. Cada una tiene su palanca, con su misma marca, en un rincón distinto'},
  {x=940, y=520, txt='Por el hueco del techo se sube a las buhardillas'},
  {x=1250, y=40, txt='Salta a los hierros: Montiel se cuelga solo. SALTO para lanzarte al siguiente'},
  {x=3420, y=40, txt='Salta al toldo: te lanza al otro lado de las púas'},
  {x=5330, y=40, txt='Por este hueco se cae al balcón del capitán'},
  {x=1940, y=2560, txt='Corre hasta el borde y baja por la maroma'},
  {x=380, y=2860, txt='Entre el pilar y el muro se trepa'},
  {x=700, y=2100, flag='atajo2', txt='Esta reja solo se abre desde el otro lado'},
  {x=395, y=1300, txt='El patinillo: salta contra un muro y, al subir por él, SALTO hacia el otro'},
  {x=735, y=520, txt='Una losa: abre una reja lejana solo unos segundos. Písala y corre'},
  {x=3160, y=520, txt='Otra losa: abre la misma reja, para volver'},
  {x=3900, y=520, txt='Corre hasta el borde: Montiel pasa la espada sobre la maroma y baja por ella'},
  {x=5520, y=520, flag='e', txt='Esta reja se abre con una palanca que está muy lejos'},
  {x=6420, y=900, flag='atajo', txt='Esta reja solo se abre desde el otro lado'},
  {x=6650, y=2060, txt='Las tablas se hunden al pisarlas: crúzalas sin pararte'},
  {x=8000, y=1320, txt='Otro palo: salta hacia él y SALTO para soltarte'},
  {x=8900, y=1320, txt='Entre el pilar y el muro se trepa hasta arriba'},
  {x=5000, y=900, txt='El toldo te lanza hacia arriba: déjate caer encima'},
  {x=2100, y=960, txt='Salta al palo: Montiel se cuelga solo. SALTO para lanzarte'},
  {x=3200, y=1700, txt='Salta a los hierros: Montiel se cuelga solo. SALTO para lanzarte al siguiente'},
  {x=4380, y=1700, txt='La viga se cruza despacio'},
  {x=4330, y=1300, txt='Salta a la cornisa y crúzala colgado, mano sobre mano'},
  {x=5950, y=1240, txt='Salta al tapiz: Montiel baja rasgándolo'},
  {x=6400, y=1700, txt='Entre el pilar y el muro se trepa, como en el patinillo'},
  {x=3380, y=960, txt='Bajo un hueco del techo: salta dos veces, agárrate al borde y sube'},
}
local function room(L, x, y)
  for _, r in ipairs(L.rooms) do if r[1] ~= '' and x >= r[2] and x <= r[4] and y >= r[3] and y <= r[5] then return r[1] end end
end

function C.back(G, E, t, A)
  local L, v = G.L, K.view
  lg.setColor(0.2, 0.2, 0.225); lg.rectangle('fill', v.x0, v.y0, v.x1 - v.x0, v.y1 - v.y0)
  lg.setFont(A.fSmall); lg.setColor(0.6, 0.6, 0.65, 0.7)
  for _, r in ipairs(L.rooms) do if r[1] ~= '' and r[4] > v.x0 and r[2] < v.x1 then lg.print(r[1], r[2] + 16, r[3] + 8) end end
  lg.setColor(0.4, 0.4, 0.43)
  for _, s in ipairs(L.solids) do
    if s.gris and not s.oneway and s.x + s.w > v.x0 and s.x < v.x1 and s.y + s.h > v.y0 and s.y < v.y1 then lg.rectangle('fill', s.x, s.y, s.w, s.h) end
  end
  lg.setColor(0.62, 0.62, 0.66)
  for _, e in ipairs(L.lips) do if e[2] > v.x0 and e[1] < v.x1 then lg.rectangle('fill', e[1], e[3], e[2] - e[1], 3) end end
  for _, s in ipairs(L.solids) do
    if s.gris and (s.oneway or s.name == 'pilar') and s.x + s.w > v.x0 and s.x < v.x1 then
      lg.setColor(0.5, 0.5, 0.54); lg.rectangle('fill', s.x, s.y, s.w, s.oneway and s.h or 3)
      lg.setColor(0.7, 0.7, 0.74); lg.rectangle('fill', s.x, s.y, s.w, 3)
    end
  end
end

function C.draw(G, E, t, A, x0, x1)
  local L, p = G.L, G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  for i, f in ipairs(L.faroles) do
    if f.x > x0 and f.x < x1 then
      local on = i == C.far
      lg.setColor(0.33, 0.33, 0.36); lg.rectangle('fill', f.x - 3, f.y - 96, 6, 96)
      lg.setColor(0.33, 0.33, 0.36); lg.rectangle('fill', f.x - 13, f.y - 124, 26, 30, 4, 4)
      if on then lg.setColor(1, 0.85, 0.4, 0.22 + 0.05*sin(t*5)); lg.circle('fill', f.x, f.y - 109, 44) end
      lg.setColor(on and 1 or 0.55, on and 0.86 or 0.55, on and 0.45 or 0.58); lg.rectangle('fill', f.x - 8, f.y - 119, 16, 20, 3, 3)
    end
  end
  for _, f in ipairs(L.frascos) do
    if not f.got and f.x > x0 and f.x < x1 then
      local y = f.y - 34 + sin(t*2.4 + f.x)*4
      lg.setColor(0.9, 0.2, 0.2, 0.25); lg.circle('fill', f.x, y, 26)
      lg.setColor(0.85, 0.85, 0.9); lg.rectangle('fill', f.x - 5, y - 22, 10, 10)
      lg.setColor(0.86, 0.16, 0.18); lg.circle('fill', f.x, y, 13)
      lg.setColor(1, 0.7, 0.7, 0.8); lg.circle('fill', f.x - 4, y - 4, 3)
    end
  end
  lg.setFont(A.fSmall)
  local function mark(m, x, y)
    if not m or x < x0 or x > x1 then return end
    lg.setColor(0.08, 0.08, 0.1, 0.8); lg.circle('fill', x, y, 17)
    lg.setColor(0.95, 0.85, 0.5); lg.circle('line', x, y, 17); lg.printf(m, x - 30, y - 11, 60, 'center')
  end
  for _, lv in ipairs(L.levers) do mark(MARK[lv.id], lv.x, lv.y - 78) end
  for _, pl in ipairs(L.plates) do mark(MARK[pl.id], pl.x + pl.w/2, pl.y - 150) end
  for _, s in ipairs(L.solids) do if s.kind == 'gate' and s.lever then mark(MARK[s.lever], s.x + 20, (s.by or s.y) - 26) end end
  if G.st == 'play' and not C.done then
    for _, h in ipairs(TIPS) do
      local d = abs(h.x - pcx)
      if d < 200 and abs(feet - h.y) < 6 and not (h.flag and G.flags[h.flag]) then E.tip(h.txt, min(1, (200 - d)/80)) end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

function C.overlay(G, E, t, A)
  if G.st ~= 'play' then return end
  local r = room(G.L, G.p.x + 14, G.p.y + 60); if r then C.room = r end
  local txt = clock(C.t or 0)..(C.room and '  ·  '..C.room or '')..'  ·  rejas de la salida '..C.locks(G)..'/4'
  lg.setFont(A.fSmall); lg.setColor(0.04, 0.04, 0.05, 0.7); lg.printf(txt, 1, 15, G.W, 'center')
  lg.setColor(0.92, 0.92, 0.95, 0.85); lg.printf(txt, 0, 14, G.W, 'center')
  lg.setColor(1, 1, 1)
end

---------------------------------------------------------------- autómata por puntos de paso
-- {x, y}: andar hasta x (y = suelo donde se llega) · up={hueco, lado}: subir por un hueco agarrándose al borde de ese lado
-- down=x: dejarse caer por ahí · hop=x: salto recto a la repisa de encima · chim=lado: trepar entre dos muros empezando por ese
-- from=x: saltar desde ahí hasta el punto · toldo=x: rebotar en el toldo · hit=id: dar un tajo a esa palanca · retry=n: si la reja de losa se cierra, vuelve al punto n
local function join(...) local o = {}; for _, t in ipairs{...} do for _, w in ipairs(t) do local c = {}; for k, v in pairs(w) do c[k] = v end; o[#o+1] = c end end return o end
local INI = {{x=345, y=520, chim=-1, cx=345}, {x=735, y=520}}
local HALL = {{x=3200, y=520, retry=2}, {x=3600, y=520}, {x=5000, y=900}}
local TORRE = {{x=6000, y=900}, {x=5830, y=1240, down=5780}, {x=6105, y=1700, down=6105}, {x=5830, y=2060, down=5830}}
local SUBE = {{x=5930, y=1700, up={5830, 1}}, {x=6280, y=1240, chim=1, cx=6450}, {x=5900, y=1240}, {x=5880, y=900, up={5780, 1}}}
local ESTE = {{x=6640, y=2060}, {x=6760, y=1960, from=6650}, {x=7740, y=1960}, {x=7850, y=2060}, {x=8040, y=2060},
  {x=8225, y=1912, from=8110}, {x=8005, y=1764, from=8150}, {x=8225, y=1616, from=8080}, {x=8005, y=1468, from=8150}, {x=7985, y=1320, hop=7985},
  {x=8700, y=1320}, {x=8700, y=900, chim=1, cx=8950}, {x=8500, y=900}, {x=8500, y=900, hit='e'}, {x=6650, y=900}, {x=6650, y=900, hit='atajo'}, {x=5950, y=900}, {x=5450, y=900}}
local CAP = {{x=5460, y=520, toldo=5180}, {x=6350, y=520}, {x=6350, y=520, hit='salida'}, {x=5400, y=520}, {x=5000, y=900}}
local CORN = {{x=5000, y=900}, {x=4620, y=1300, down=4620}, {x=3240, y=1300}, {x=3240, y=1300, hit='salida2'}, {x=2800, y=1300}, {x=2640, y=1700, down=2700}}
local FOSO = {{x=3250, y=1700}, {x=4350, y=1700}, {x=5300, y=1700}, {x=5830, y=2060, down=5830}}
local CATA = {{x=2720, y=2560, down=2720}, {x=1960, y=2560}, {x=1100, y=2860}, {x=350, y=2860, hit='salida3'}, {x=600, y=2100, chim=-1, cx=345},
  {x=530, y=2100, hit='atajo2'}, {x=830, y=2100}, {x=830, y=1960, hop=830}, {x=930, y=1700, up={830, 1}}, {x=980, y=1540, hop=980}, {x=1080, y=1300, up={980, 1}}}
local ATIC = {{x=905, y=520}, {x=905, y=380, hop=905}, {x=905, y=250, hop=905}, {x=975, y=130, from=935}, {x=1090, y=40, from=990}, {x=1250, y=40}, {x=2260, y=40},
  {x=3300, y=40}, {x=4120, y=40, toldo=3660}, {x=4890, y=40, toldo=4430}, {x=5200, y=40, hit='salida4'}, {x=5480, y=520, down=5480}, {x=5000, y=900}}
local VUELTA = {{x=3800, y=900}, {x=3800, y=773, hop=3800}, {x=3800, y=646, hop=3800}, {x=3800, y=520, hop=3800}, {x=3160, y=520}, {x=560, y=520, back=true}, {x=395, y=1300, down=395}}
local PUERTA = {{x=1550, y=1300}}
C.routes = {
  arriba = join(INI, ATIC, CORN, FOSO, ESTE, CAP, TORRE, CATA, PUERTA),
  abajo = join({{x=1200, y=1700, down=980}, {x=2500, y=1700}}, FOSO, ESTE, CAP, CORN, FOSO, CATA, INI, ATIC, VUELTA, PUERTA),
  todo = join(INI, {{x=1580, y=960, down=1580}, {x=1400, y=960}, {x=1790, y=960, hit='sec'}, {x=2100, y=960}, {x=2800, y=960}, {x=3380, y=960}, {x=3380, y=800, hop=3380},
    {x=3480, y=520, up={3380, 1}}, {x=3600, y=520}}, CORN, FOSO, {{x=5990, y=2060}}, SUBE, TORRE, ESTE, CAP, TORRE, CATA, INI, ATIC, VUELTA, PUERTA),
}
for _, R in pairs(C.routes) do for i, w in ipairs(R) do if w.back then w.retry = i - 1 end end end
function C.bot(G, I)
  local p, L = G.p, G.L
  local R = C.routes[os.getenv('RUTA') or 'arriba']
  local w = R[C.wp]
  I.mx = 0; I.jump = true; I.jumpP = nil
  if p.dead or not w then return true end
  local cx, feet = p.x + p.w/2, p.y + p.h
  local ty = w.y
  local b = C.bt
  if b.wp ~= C.wp then b.wp = C.wp; b.ph = nil; b.dn = nil; if os.getenv('TRAZA') then print(string.format('  t=%.1f punto %d (x=%d y=%d) vida=%d', G.t, C.wp, cx, feet, p.hp)) end end
  local function at(x, y) for _, s in ipairs(L.solids) do if not s.gone and x >= s.x and x < s.x + s.w and y >= s.y and y < s.y + s.h then return s end end end
  local function below(x, d) for k = 0, d, 20 do if at(x, feet + 4 + k) then return true end end end
  local here = p.ground and abs(feet - ty) < 4
  if os.getenv('DEPURA') and b.hp ~= p.hp then print(string.format('    VIDA %s -> %s en x=%d pies=%d t=%.1f', tostring(b.hp), tostring(p.hp), cx, feet, G.t)); b.hp = p.hp end
  if os.getenv('DEPURA') then b.dt = (b.dt or 0) + 1; if b.dt % 30 == 0 then print(string.format('    t=%.2f wp=%d x=%d pies=%d vy=%d suelo=%s ph=%s %s%s%s%s', G.t, C.wp, cx, feet, p.vy, tostring(p.ground), tostring(b.ph), p.hang and 'hang ' or '', p.bar and 'bar ' or '', p.vrun and 'vrun ' or '', p.shim and 'shim ' or '')) end end
  -- llegada
  if here and not w.hit and (abs(cx - w.x) < 26 or w.chim or w.up) then C.wp = C.wp + 1; return true end
  if w.hit then
    local lv; for _, l in ipairs(L.levers) do if l.id == w.hit then lv = l end end
    if G.flags[w.hit] then C.wp = C.wp + 1; return true end
    if abs(cx - (lv.x - 50)) > 10 then I.mx = cx < lv.x - 50 and 1 or -1 else p.face = 1; b.atk = (b.atk or 0) - 1/120; if b.atk <= 0 then I.atkP = true; b.atk = 0.25 end end
    return true
  end
  -- colgado de algo: seguir
  if p.hang then I.mx = p.hang.d; return true end
  local dir = w.x > cx and 1 or -1
  if p.zip or p.tap then I.mx = dir; return true end
  if p.shim then I.mx = dir; return true end
  if p.bar then I.mx = dir; if p.bar.t > 0.05 then I.jumpP = true end; return true end
  -- pelea: como el autómata general
  local near
  for _, e in ipairs(G.enemies) do
    local d = e.x + e.w/2 - cx
    if e.state ~= 'dead' and e.state ~= 'kneel' and abs(d) < (e.kind == 'halberd' and 190 or 150) and abs(e.y + e.h - feet) < 100 then near = e; break end
  end
  if near and p.ground then
    local d = near.x + near.w/2 - cx
    I.mx = abs(d) > 90 and (d > 0 and 1 or -1) or 0
    if near.state == 'windup' and near.wind and near.t > near.wind - 0.1 then I.parryP = true; I.mx = 0
    elseif near.state ~= 'strike' then
      b.atk = (b.atk or 0) - 1/120
      if b.atk <= 0 then I.atkP = true; b.atk = 0.16; if I.mx == 0 then p.face = d > 0 and 1 or -1 end end
    end
    return true
  end
  -- trepar entre dos muros
  if w.chim and not here then
    if p.ground then
      b.dir = w.chim
      if abs(cx - w.cx) > 12 then I.mx = cx < w.cx and 1 or -1 else I.mx = w.chim; I.jumpP = true end
    else
      I.mx = b.dir or w.chim
      if p.vrun then I.mx = p.vrun.d; if p.vrun.t > 0.24 then I.jumpP = true; b.dir = -p.vrun.d end end
    end
    return true
  end
  -- subir por un hueco
  if w.up and not here then
    local hx, d = w.up[1], w.up[2]
    if p.ground then
      b.ph = nil
      if abs(cx - hx) > 6 then I.mx = cx < hx and 1 or -1; if abs(cx - hx) < 40 then I.mx = I.mx*0.5 end elseif abs(p.vx) > 60 then I.mx = 0 else I.jumpP = true; b.ph = 1 end
    else
      if b.ph == 1 and p.vy > -80 and p.jumps > 0 then I.jumpP = true; b.ph = 2 end
      if p.y < ty + 36 then I.mx = d elseif abs(cx - hx) > 10 then I.mx = cx < hx and 0.5 or -0.5 end
    end
    return true
  end
  -- salto recto a la repisa de encima
  if w.hop and not here then
    if p.ground then if abs(cx - w.hop) > 8 then I.mx = cx < w.hop and 1 or -1; if abs(cx - w.hop) < 40 then I.mx = I.mx*0.5 end else I.jumpP = true end end
    return true
  end
  -- salto desde un sitio hasta el punto (repisas en zigzag, poyos)
  if w.from and not here then
    if p.ground then
      if abs(cx - w.from) > 8 then I.mx = cx < w.from and 1 or -1; if abs(cx - w.from) < 40 then I.mx = I.mx*0.5 end
      else I.mx = w.x > cx and 1 or -1; I.jumpP = true end
    else
      I.mx = cx < w.x - 12 and 1 or (cx > w.x + 12 and -1 or 0)
      if p.vy > -60 and p.jumps > 0 and feet > ty + 2 then I.jumpP = true end
    end
    return true
  end
  -- rebotar en el toldo y caer en el balcón
  if w.toldo and not here then
    local d = w.toldo > cx and 1 or -1
    if p.ground then
      b.ph = nil
      local sx = w.toldo - d*190
      if abs(cx - sx) > 14 and (sx - cx)*d > 0 then I.mx = d elseif abs(cx - sx) > 14 then I.mx = -d else I.mx = d; I.jumpP = true end
    else
      if p.vy < -1000 then b.ph = 2 end
      if b.ph == 2 then
        I.mx = cx < w.x - 10 and 1 or (cx > w.x + 10 and -1 or 0)
        if p.vy > -60 and p.jumps > 0 and feet > ty then I.jumpP = true end
      else I.mx = cx < w.toldo - 20 and 1 or (cx > w.toldo + 20 and -1 or 0) end
    end
    return true
  end
  local tx = w.x
  if w.down and not p.ground and p.vy > 300 and abs(cx - w.down) < 100 then b.dn = true end
  if w.down and not here and not b.dn then tx = w.down end
  dir = tx > cx and 1 or -1
  I.mx = dir
  if not p.ground then
    if w.down and b.dn then I.mx = 0 end
    if p.vy > 100 and p.jumps > 0 and not w.down and feet > ty - 40 and not below(cx, 300) then I.jumpP = true end   -- se queda corto sobre un hueco
    return true
  end
  -- cuchillas: esperar a que la hoja pase al otro lado y se aleje
  for _, tr in ipairs(L.traps) do
    if tr.kind == 'pendulum' and tr.tx and abs(tr.y + 230 - feet) < 10 then
      local a = (tr.x - cx)*dir
      local away = (tr.tx - tr.x)*dir > 30 and (tr.tx - (tr.ptx or tr.tx))*dir > 0
      if a > 40 and a < 150 and not away then I.mx = 0 end
    end
  end
  if I.mx == 0 then return true end
  -- reja de losa cerrada delante: a pisar la losa otra vez
  if w.retry then
    local g = at(cx + dir*30, feet - 40)
    if g and g.kind == 'gate' then C.wp = w.retry; return true end
  end
  for _, h in ipairs(L.hazards) do if abs(h.y + h.h - feet) < 6 and (dir > 0 and h.x - cx < 64 and h.x + h.w > cx or dir < 0 and cx - h.x - h.w < 64 and h.x < cx) then I.jumpP = true end end
  if ty < feet + 5 and not at(cx + dir*30, feet + 6) and not (w.down and not b.dn and abs(cx - w.down) < 220) then I.jumpP = true end
  return true
end
-- la hoja del fotograma anterior, para saber hacia dónde va
local upd = C.update
function C.update(G, E, dt) upd(G, E, dt); for _, tr in ipairs(G.L.traps) do if tr.kind == 'pendulum' then tr.ptx2 = tr.ptx1; tr.ptx1 = tr.tx; tr.ptx = tr.ptx2 end end end
return C
