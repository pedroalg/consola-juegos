-- Lo que comparten El Ingenio (cap11.lua) y La cuenta de don Fadrique (cap12.lua) desde que son niveles por salas (salas.lua):
-- fondos y macizos, marcas, avisos por planta, vuelta al último sitio seguro, guardias con oficio y corros de gente viva.
local S = require 'sfx'
local K = require 'kit'
local E = require 'escena'
local SA = require 'salas'
local M = {}
local abs, min, max, floor, sin = math.abs, math.min, math.max, math.floor, math.sin
local lg = love.graphics

---------------------------------------------------------------- reglas
-- la cámara enseña las rejas que abre ese mecanismo (G.peek)
function M.peek(G, id)
  local gs = {}
  for _, s in ipairs(G.L.solids) do if s.kind == 'gate' and s.lever == id and not s.open then gs[#gs+1] = s end end
  if gs[1] then for _, n in ipairs(require('escena').npcs or {}) do if n.state == 'walk' then n.state = 'idle'; n.vx = 0 end end      -- mientras mira la cámara no corre C.update: nadie se queda andando en el sitio
    G.peek = {x=gs[1].x + 20, y=gs[1].y + 120, gates=gs, t=0} end
end
-- se vuelve al último sitio seguro que se ha pisado, en cualquier orden (L.cps = {{x, pies}}; L.checkpoints tiene uno solo)
function M.setup(C, G)
  local L = G.L
  C.cp, C.wp, C.wpAt, C.bt, C.room = 1, 1, 1, {}, nil
  L.checkpoints[1].x, L.checkpoints[1].y = L.cps[1][1], L.cps[1][2]
  for i, d in ipairs(L.enemies) do local e = G.enemies[i]; if e then e.roomX, e.work, e.workFace = d.room, d.work, d.work and (d.face or -1) end end
end
function M.cps(C, G)
  local p, L = G.p, G.L
  local pcx, feet = p.x + p.w/2, p.y + p.h
  if p.dead then return end
  for i, c in ipairs(L.cps) do
    if i ~= C.cp and p.ground and abs(pcx - c[1]) < 60 and abs(feet - c[2]) < 6 then
      C.cp = i; C.wpAt = C.wp; L.checkpoints[1].x, L.checkpoints[1].y = c[1], c[2]
      p.hp = p.maxhp; G.rewN = G.rewMax; G.cpFlash = 1.2; S.play('check', 0.4)
    end
  end
end
-- los guardias: hacen su ronda o su faena (work) hasta que te ven; entonces defienden la sala entera (room) y, si te pierden,
-- vuelven a lo suyo
function M.guards(G)
  for _, e in ipairs(G.enemies) do
    if e.watch then
      local r = e.state == 'patrol' and e.bounds or e.roomX
      if r and (e.minX ~= r[1] or e.maxX ~= r[2]) then
        if e.state ~= 'patrol' or (e.x >= r[1] - 4 and e.x <= r[2] + 4) then e.minX, e.maxX = r[1], r[2]
        elseif e.pause == nil or e.pause <= 0 then e.face = e.x < r[1] and 1 or -1 end             -- anda de vuelta a su puesto
      end
      if e.state == 'patrol' and e.roomX and not e.npc then                            -- no ven a través de las paredes
        local x = G.p.x + G.p.w/2
        if x < e.roomX[1] - 50 or x > e.roomX[2] + 50 then e.sus = 0 end
      end
      if e.work and e.state == 'patrol' and abs(e.x + e.w/2 - e.home) < 30 then e.pause = 0.4; e.turn = nil; e.face = e.workFace
        e.hunt = nil end
    end
  end
end
-- entra un guardia andando por una puerta, ya avisado
function M.enter(G, d)
  local e = G.addEnemy(d)
  e.state = 'chase'; e.alert = 0.8; e.cool = 0.6; e.hunt = true; e.skin = d.skin or e.skin
  return e
end

---------------------------------------------------------------- corros de gente: figuras del juego, cada una a su paso
-- defs = {{x=, y=, w=medio ancho, n=, dx=recorrido, T=, ph=}}; los de delante (front) tapan a Montiel
local SK = {'pintor', 'ines', 'pregonero', 'portero', 'alumno', 'esperanza', 'alumno2', 'autor', 'serrana', 'alumno3'}
function M.crowds(defs, skins)
  local out = {}
  for i, c in ipairs(defs) do
    local sk = c.skins or skins or SK
    local q = {x=c.x, y=c.y, w=c.w, d=c, ppl={}}
    local n = c.n or 7
    for k = 1, n do
      local off = ((k - 0.5)/n*2 - 1)*c.w*0.95
      local f = E.npc('monk', c.x + off, c.y, 'idle', k % 2 == 0 and 1 or -1)
      f.skin = sk[(i*4 + k*3) % #sk + 1]; f.off = off; f.front = k % 2 == 0; f.sc = 0.94 + ((i*7 + k*3) % 5)*0.025
      f.hidden = f.front or nil; f.animT = (k*1.37 + i) % 5; f.t = f.animT; f.crowd = q; f.mate = k % 2 == 0 and 1 or -1
      q.ppl[k] = f
    end
    out[i] = q
  end
  return out
end
function M.moveCrowds(G, qs, dt)
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  local hid = false
  for _, q in ipairs(qs) do
    local c = q.d
    local v = 0
    if c.dx then
      -- va, se para a charlar en cada extremo y vuelve
      local u = (G.t/c.T + (c.ph or 0)) % 1
      local k = u < 0.4 and u/0.4 or (u < 0.5 and 1 or (u < 0.9 and 1 - (u - 0.5)/0.4 or 0))
      k = k*k*(3 - 2*k)
      local nx = c.x + c.dx*k
      v = (nx - q.x)/max(dt, 1e-4); q.x = nx
    end
    for i, f in ipairs(q.ppl) do
      local lag = sin(G.t*0.7 + i*2.1)*9
      local nx = q.x + f.off + lag - f.w/2
      if abs(v) > 22 then
        f.state = 'walk'; f.face = v > 0 and 1 or -1; f.vx = v; f.runPh = f.runPh + abs(v)*dt/min(27, 8 + abs(v)*0.0442)
      else
        f.state = 'idle'; f.vx = 0; f.face = f.mate
        if (floor(G.t/2.3) + i) % #q.ppl == 0 then f.talkT = 0.25 end                                   -- hablan por turnos
      end
      f.x = nx; f.y = c.y - f.h
    end
    if abs(feet - c.y) < 40 and abs(pcx - q.x) < c.w and not p.atk and not p.dead then hid = true end
  end
  return hid
end
function M.drawFront(A, qs, x0, x1)
  for _, q in ipairs(qs) do if q.x + q.w + 80 > x0 and q.x - q.w - 80 < x1 then for _, f in ipairs(q.ppl) do if f.front then A.fighter(f) end end end end
end
function M.hiddenIcon(G, t)
  local p = G.p; local x, y = p.x + p.w/2, p.y - 30 + 2*sin(t*3)
  lg.setColor(0.08, 0.05, 0.05, 0.7); lg.ellipse('fill', x, y, 17, 10); lg.setColor(0.95, 0.88, 0.7); lg.setLineWidth(2.4); lg.arc('line', 'open', x, y - 4, 11, 0.5, 2.64)
  for k = -1, 1 do lg.line(x + k*6, y + 6, x + k*8, y + 11) end
  lg.setLineWidth(1)
end

---------------------------------------------------------------- dibujo
function M.clip(x0, y0, x1, y1, f)
  local ax, ay = lg.transformPoint(x0, y0); local bx, by = lg.transformPoint(x1, y1)
  local sx, sy, sw, sh = lg.getScissor()
  lg.intersectScissor(min(ax, bx), min(ay, by), abs(bx - ax), abs(by - ay)); f(); lg.setScissor(sx, sy, sw, sh)
end
-- fondos de las salas. F[clave] = {lámina, arriba=parte que se recorta, abajo=parte de suelo pintado, m=brillo, modo='centro'|'alta', h=alto mínimo}
-- sin clave en F la sala está al aire libre (se ve el cielo) si es 'fuera', o es un paso oscuro
function M.rooms(G, F)
  local L, v, T = G.L, K.view, K.tb
  if not L.order then L.order = {}; for i, r in ipairs(L.rooms) do L.order[i] = r end; table.sort(L.order, function(a, b) return a[5] > b[5] end) end
  for _, r in ipairs(L.order) do
    local x0, y0, x1, y1 = r[2], r[3], r[4], r[5]
    if r[6] ~= 'fuera' and x1 > v.x0 and x0 < v.x1 and y1 > v.y0 - 60 and y0 < v.y1 then
      local q = F[r[6] or '']
      if not q then                                                                 -- un paso: la misma fábrica, en sombra
        M.clip(x0, y0, x1, y1 + 2, function() K.wall(floor(x0/64)*64, floor(y0/64)*64, x1 - floor(x0/64)*64, y1 + 2 - floor(y0/64)*64, M.pass or 'stone', 7) end)
        lg.setColor(0.04, 0.03, 0.03, 0.74); lg.rectangle('fill', x0, y0, x1 - x0, y1 - y0)
      else
        local a, b = q.arriba or 0, q.abajo or 0.2
        local bx0, by0, bx1, by1 = q.x0 or x0, q.y0 or y0, q.x1 or x1, q.y1 or y1                 -- varias salas pueden compartir una lámina
        local h = max(q.h or 0, by1 - by0)/(1 - a - b)
        local top = by1 - h*(1 - b)
        M.clip(x0, y0, x1, y1 + 2, function()
          if q.modo == 'alta' then T.tall(q[1], bx0, bx1, by0, by1 - by0 + 4, q.m or 0.9)
          elseif q.modo == 'centro' then                                               -- una sola vez, tapando la sala entera
            local tw = h*(q.asp or 3)
            local k = max(1, (bx1 - bx0)/tw)
            T.backdrop(q[1], (bx0 + bx1)/2 - tw*k/2, (bx0 + bx1)/2 + tw*k/2, by1 - h*k*(1 - b), h*k, q.m or 0.92)
          else T.backdrop(q[1], bx0 - (q.dx or 0), bx1, top, h, q.m or 0.92) end
        end)
      end
    end
  end
  lg.setColor(1, 1, 1)
end
-- los macizos. o = {style=función(s) -> estilo y oscuridad, lip=función(x0, x1, y, fuera), roof=función(x0, x1, y)}
function M.masses(G, o)
  local L, v = G.L, K.view
  for _, s in ipairs(L.solids) do
    if s.mass then
      local a, b, c, d = max(s.x, v.x0), max(s.y, v.y0), min(s.x + s.w, v.x1), min(s.y + s.h, v.y1)
      if c > a and d > b then
        local st, dark = o.style(s)
        M.clip(a, b, c, d, function() K.wall(floor(a/64)*64, floor(b/64)*64, c - floor(a/64)*64, d - floor(b/64)*64, st, 7) end)
        lg.setColor(0.05, 0.03, 0.03, dark); lg.rectangle('fill', a, b, c - a, d - b)
      end
    end
  end
  if not L.sky then                                         -- qué filos dan al aire libre
    L.sky = {}
    for i, e in ipairs(L.lips) do local r = SA.room(L, (e[1] + e[2])/2, e[3] - 4); for _, q in ipairs(L.rooms) do if q[6] == 'fuera' and (e[1] + e[2])/2 > q[2] and (e[1] + e[2])/2 < q[4] and e[3] - 4 > q[3] and e[3] - 4 < q[5] then L.sky[i] = true end end end
  end
  for _, e in ipairs(L.roofs) do if e[2] > v.x0 and e[1] < v.x1 and e[3] > v.y0 - 40 and e[3] < v.y1 + 30 then o.roof(max(e[1], floor(v.x0/128)*128 - 128), min(e[2], v.x1 + 128), e[3]) end end
  for i, e in ipairs(L.lips) do if e[2] > v.x0 and e[1] < v.x1 and e[3] > v.y0 - 40 and e[3] < v.y1 + 30 then
    local a, b = max(e[1], floor(v.x0/128)*128 - 128), min(e[2], v.x1 + 128)
    if b > a then o.lip(a, b, e[3], L.sky[i]) end
  end end
  lg.setColor(1, 1, 1)
end
-- la misma marca en el mecanismo y en su reja
function M.mark(A, m, x, y, x0, x1, off)
  if not m or x < x0 or x > x1 then return end
  lg.setFont(A.fSmall)
  lg.setColor(0.08, 0.06, 0.05, 0.85); lg.circle('fill', x, y, 17)
  if off then lg.setColor(0.5, 0.48, 0.42) else lg.setColor(0.95, 0.82, 0.45) end
  lg.setLineWidth(1.5); lg.circle('line', x, y, 17); lg.printf(m, x - 30, y - 11, 60, 'center'); lg.setLineWidth(1)
end
function M.tips(G, list)
  if G.st ~= 'play' then return end
  local p = G.p
  local pcx, feet = p.x + p.w/2, p.y + p.h
  for _, h in ipairs(list) do
    local d = abs(h.x - pcx)
    if d < 200 and abs(feet - h.y) < 6 and not (h.flag and G.flags[h.flag]) and not (h.cond and not h.cond(G)) then E.tip(h.txt, min(1, (200 - d)/80)) end
  end
end
-- arriba, en pequeño: la sala y lo que falta
function M.overlay(C, G, A, extra)
  if G.st ~= 'play' or C.duel then return end
  local r = SA.room(G.L, G.p.x + 14, G.p.y + 60); C.room = r and r[1] or C.room
  local txt = (C.room or '')..(extra and ((C.room and '  ·  ' or '')..extra) or '')
  lg.setFont(A.fSmall); lg.setColor(0.04, 0.03, 0.03, 0.7); lg.printf(txt, 1, 51, G.W, 'center')
  lg.setColor(0.95, 0.9, 0.8, 0.9); lg.printf(txt, 0, 50, G.W, 'center')
  lg.setColor(1, 1, 1)
end
function M.glow(A, x, y, r, a, cr, cg, cb) lg.setBlendMode('add'); lg.setColor(cr or 1, cg or 0.7, cb or 0.35, a); lg.draw(A.glow, x - r, y - r, 0, r*2/64); lg.setBlendMode('alpha') end

-- autómata: si lleva un rato sin llegar (se ha caído o se ha ido peleando), retoma la ruta por el punto más cercano de esa planta
function M.recover(C, G, R, t)
  local p, b = G.p, C.bt
  if b.rwp ~= C.wp then b.rwp = C.wp; b.rt = G.t end
  if not p.ground or G.t - b.rt < (t or 13) then return end
  local cx, feet = p.x + p.w/2, p.y + p.h
  local best, bd
  for i = max(1, C.wp - 14), min(#R, C.wp + 3) do
    local w = R[i]
    if i > C.wp and R[i-1].hit and not G.flags[R[i-1].hit] then break end
    if not w.hit and not w.wait and abs(w.y - feet) < 6 and i ~= C.wp then
      local d = abs(w.x - cx) + (i < C.wp and 1 or 0)
      if not bd or d <= bd then best, bd = i, d end
    end
  end
  b.rt = G.t
  if best then if os.getenv('TRAZA') then print('  retoma', C.wp, '->', best, floor(cx), floor(feet)) end; C.wp = best end
end
---------------------------------------------------------------- autómata: saltos a apoyos que se mueven. {x, y, leap=nombre, from=x, cond=función(apoyo)}
function M.leap(C, G, I, w)
  local p = G.p
  local cx, feet = p.x + p.w/2, p.y + p.h
  local to; for _, s in ipairs(G.L.solids) do if s.name == w.leap then to = s end end
  if p.ground and p.support == to then C.wp = C.wp + 1; C.bt.leap = nil; I.mx = 0; return true end
  local tx = to.x + to.w/2
  if p.hang then I.mx = p.hang.d; return true end
  if p.ground then
    local from = w.from or (p.support and p.support.x + p.support.w/2 + (w.off or 0)) or cx
    if abs(cx - from) > 10 then I.mx = from > cx and 1 or -1; if abs(cx - from) < 40 then I.mx = I.mx*0.5 end
    elseif not w.cond or w.cond(to, cx) then I.mx = tx > cx and 1 or -1; I.jumpP = true; I.jump = true else I.mx = 0 end
  else
    I.jump = true; I.mx = abs(tx - cx) > 12 and (tx > cx and 1 or -1) or 0
    if p.vy > -40 and p.jumps > 0 and (feet > to.y - 20 or abs(tx - cx) > 70) then I.jumpP = true end
  end
  return true
end
return M
