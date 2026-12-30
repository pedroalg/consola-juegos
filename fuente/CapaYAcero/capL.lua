-- Guion de El laberinto (laberinto.lua), nivel de prueba de la 2.76: todo lo que el nivel tiene de propio.
--  · dibujo esquemático en gris (los sólidos kind='none' con gris=true), con el nombre de cada sala (A4, C2...) para poder comentarla
--  · faroles que valen en cualquier orden: el último que tocas es donde vuelves (el juego solo sabe avanzar en fila: aquí
--    L.checkpoints tiene un único punto y este guion lo va moviendo)
--  · frascos: cada uno da una vida más para lo que queda de nivel
--  · la puerta no se abre hasta dar un tajo a la palanca de E4; no hay flecha de objetivo, solo avisos junto a cada cosa nueva
--  · reloj y resumen al salir
--  · autómata por puntos de paso (C.routes), para comprobar que cada camino se puede hacer: RUTA=arriba|abajo|secreto|sotano
local S = require 'sfx'
local K = require 'kit'
local C = {names={}, scenes={}, triggers={}}
local lg = love.graphics
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
function C.who(G, E, who) if who == 'MONTIEL' then return G.p end end

local function clock(t) return string.format('%d:%02d', floor(t/60), floor(t) % 60) end

C.on = {
  lever = function(G, E, lv)
    if lv.id == 'salida' then G.doorOpen = true; G.doorT = 0; S.play('gate', 0.7, 0.7); E.note('Lejos de aquí se ha abierto una reja. Vuelve a la puerta.', 6)
    elseif lv.id == 'c3' then E.note('La reja de este cuarto se abre.', 4)
    elseif lv.id == 'e4' then S.play('gate', 0.7, 0.7); E.note('Arriba del todo se ha abierto una reja.', 5) end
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
  C.t, C.done, C.endT, C.far, C.wp, C.wpAt, C.bt = 0, false, nil, 1, 1, 1, {}
  for _, f in ipairs(L.frascos) do f.got = false end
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
  {x=1030, f=3, txt='La puerta de salida está detrás de esta reja. Lo que la abre está lejos'},
  {x=1275, f=4, txt='Una losa: abre una reja lejana solo unos segundos. Písala y corre'},
  {x=3435, f=4, txt='Otra losa: abre la misma reja, para volver'},
  {x=200, f=3, txt='Bajo un hueco del techo: salta dos veces, agárrate al borde y sube'},
  {x=2420, f=2, txt='Tablas sueltas: se caen si te paras encima'},
  {x=4300, f=4, flag='e4', txt='Esta reja se abre con una palanca que está en otra planta'},
}
local function room(x, y) return string.char(65 + floor(x/1100))..(4 - floor((y - 80)/340)) end

function C.back(G, E, t, A)
  local L, v = G.L, K.view
  local FY = L.FY
  lg.setColor(0.2, 0.2, 0.22); lg.rectangle('fill', 0, 80, L.width, FY[1] - 80)
  lg.setFont(A.fSmall)
  for f = 1, 4 do
    for c = 0, 4 do
      local x, y = c*L.CW, FY[f] - 300
      if x + L.CW > v.x0 and x < v.x1 then
        lg.setColor(0.24, 0.24, 0.265); lg.rectangle('fill', x + 40, y + 10, L.CW - 80, 280)
        lg.setColor(0.62, 0.62, 0.67, 0.8); lg.print(string.char(65 + c)..f, x + 52, y + 16)
      end
    end
  end
  for _, s in ipairs(L.solids) do
    if s.gris and s.x + s.w > v.x0 and s.x < v.x1 and s.y + s.h > v.y0 and s.y < v.y1 then
      lg.setColor(0.42, 0.42, 0.45); lg.rectangle('fill', s.x, s.y, s.w, s.h)
      lg.setColor(0.62, 0.62, 0.66); lg.rectangle('fill', s.x, s.y, s.w, 3)
      lg.setColor(0.3, 0.3, 0.33); lg.rectangle('fill', s.x, s.y + s.h - 3, s.w, 3)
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
  if G.st == 'play' and not C.done then
    for _, h in ipairs(TIPS) do
      local d = abs(h.x - pcx)
      if d < 200 and abs(feet - L.FY[h.f]) < 6 and not (h.f == 3 and h.x == 1030 and G.flags.salida) and not (h.flag and G.flags[h.flag]) then E.tip(h.txt, min(1, (200 - d)/80)) end
    end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

function C.overlay(G, E, t, A)
  if G.st ~= 'play' then return end
  lg.setFont(A.fSmall); lg.setColor(0.04, 0.04, 0.05, 0.7); lg.printf(clock(C.t or 0)..'  ·  sala '..room(G.p.x + 14, G.p.y + 89), 1, 15, G.W, 'center')
  lg.setColor(0.92, 0.92, 0.95, 0.85); lg.printf(clock(C.t or 0)..'  ·  sala '..room(G.p.x + 14, G.p.y + 89), 0, 14, G.W, 'center')
  lg.setColor(1, 1, 1)
end

---------------------------------------------------------------- autómata por puntos de paso
-- {x, f}: andar hasta x en la planta f · up={hueco, lado}: subir por un hueco agarrándose al borde de ese lado · down=hueco: dejarse caer
-- hit=id: dar un tajo a esa palanca · retry=n: si la reja de losa se cierra antes de llegar, vuelve al punto n
local RET = {{x=3435, f=4}, {x=330, f=4, retry=1, rel=true}, {x=200, f=3, down=200}, {x=1650, f=3}}
local function route(a) for _, w in ipairs(RET) do local c = {}; for k, v in pairs(w) do c[k] = v end; if c.rel then c.retry = #a + 1 end; a[#a+1] = c end return a end
-- desde el sótano: palanca de E1, y arriba por E2, E3 y D3 hasta el capitán
local function tail(a)
  for _, w in ipairs{{x=5340, f=1}, {x=5340, f=1, hit='e4'}, {x=4670, f=2, up={4560, 1}}, {x=5280, f=2}, {x=5170, f=3, up={5280, -1}}, {x=3680, f=3},
    {x=3790, f=4, up={3680, 1}}, {x=5340, f=4}, {x=5340, f=4, hit='salida'}} do a[#a+1] = w end
  return route(a)
end
C.routes = {
  arriba = tail{{x=320, f=4, up={200, 1}}, {x=1275, f=4}, {x=3440, f=4, retry=2}, {x=3680, f=3, down=3680}, {x=5280, f=2, down=5280}, {x=4560, f=1, down=4560}},
  abajo = tail{{x=880, f=2, down=880}, {x=4560, f=1, down=4560}},
  secreto = tail{{x=320, f=4, up={200, 1}}, {x=1275, f=4}, {x=2780, f=3, down=2780}, {x=2420, f=3}, {x=3140, f=3, hit='c3'}, {x=5280, f=2, down=5280}, {x=4560, f=1, down=4560}},
  sotano = tail{{x=880, f=2, down=880}, {x=2740, f=1, down=2740}, {x=1650, f=1}, {x=180, f=1}, {x=290, f=2, up={180, 1}}, {x=880, f=2}, {x=770, f=3, up={880, -1}},
    {x=880, f=2, down=880}, {x=2740, f=1, down=2740}},
}
function C.bot(G, I)
  local p, L = G.p, G.L
  local R = C.routes[os.getenv('RUTA') or 'arriba']
  local w = R[C.wp]
  I.mx = 0; I.jump = true; I.jumpP = nil
  if p.dead or not w then return true end
  local cx, feet = p.x + p.w/2, p.y + p.h
  local ty = L.FY[w.f]
  local b = C.bt
  local function at(x, y) for _, s in ipairs(L.solids) do if not s.gone and x >= s.x and x < s.x + s.w and y >= s.y and y < s.y + s.h then return s end end end
  -- llegada
  if p.ground and abs(feet - ty) < 4 and abs(cx - w.x) < 26 and not w.hit then C.wp = C.wp + 1; b.ph = nil; return true end
  if w.hit then
    local lv; for _, l in ipairs(L.levers) do if l.id == w.hit then lv = l end end
    if G.flags[w.hit] then C.wp = C.wp + 1; return true end
    if abs(cx - (lv.x - 50)) > 10 then I.mx = cx < lv.x - 50 and 1 or -1 else p.face = 1; b.atk = (b.atk or 0) - 1/120; if b.atk <= 0 then I.atkP = true; b.atk = 0.25 end end
    return true
  end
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
  if p.hang then I.mx = p.hang.d; return true end
  -- subir por un hueco
  if w.up and abs(feet - ty) > 4 then
    local hx, d = w.up[1], w.up[2]
    if p.ground then
      b.ph = nil
      if abs(cx - hx) > 6 then I.mx = cx < hx and 1 or -1; if abs(cx - hx) < 40 then I.mx = I.mx*0.5 end else I.jumpP = true; b.ph = 1 end
    else
      if b.ph == 1 and p.vy > -80 and p.jumps > 0 then I.jumpP = true; b.ph = 2 end
      if p.y < ty + 36 then I.mx = d end
    end
    return true
  end
  local tx = w.down and abs(feet - ty) > 4 and w.down or w.x
  local dir = tx > cx and 1 or -1
  I.mx = dir
  if not p.ground then return true end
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
  if not at(cx + dir*30, feet + 6) and not (w.down and abs(cx - w.down) < 220 and abs(feet - ty) > 4) then I.jumpP = true end
  return true
end
-- la hoja del fotograma anterior, para saber hacia dónde va
local upd = C.update
function C.update(G, E, dt) upd(G, E, dt); for _, tr in ipairs(G.L.traps) do if tr.kind == 'pendulum' then tr.ptx2 = tr.ptx1; tr.ptx1 = tr.tx; tr.ptx = tr.ptx2 end end end
return C
