-- Guion del recorrido (recorrido.lua): cronómetro, cuenta de movimientos enlazados y dibujo en gris.
local S = require 'sfx'
local K = require 'kit'
local SO = require 'soltura'
local L = require 'level'
local C = {names={}, scenes={}, triggers={}}
local floor, max, abs = math.floor, math.max, math.abs
function C.who(G, E, who) if who == 'MONTIEL' then return G.p end end

local function clock(t) return string.format('%d,%d s', floor(t), floor(t*10) % 10) end

C.on = {
  enlace = function(G, E, name, n) C.showT = 1.4; C.n = n; C.best = max(C.best or 0, n) end,
  door = function(G, E)
    if C.done then return true end
    C.done = true
    local t = C.t or 0
    local rec = not C.record or t < C.record
    if rec then C.record = t end
    S.play('fanfare', 0.6)
    E.note('Tiempo: '..clock(t)..(rec and '. Es tu mejor marca.' or '. Tu mejor marca: '..clock(C.record)..'.')..' Movimientos enlazados: '..(C.best or 0), 6)
    C.backT = 5
    return true
  end,
}
function C.setup(G, E)
  G.night = false; G.dusk = nil
  C.t, C.run, C.done, C.backT, C.best, C.n, C.showT = 0, false, false, nil, 0, 0, 0
end
function C.update(G, E, dt)
  local p = G.p
  C.showT = max(0, (C.showT or 0) - dt)
  if not G.rew then G.rewN = G.rewMax end; p.hp = p.maxhp      -- aquí caer no cuesta nada: vuelve atrás y se repite

  if not C.run and abs(p.vx) > 50 then C.run = true end
  if C.run and not C.done then C.t = C.t + dt end
  if C.backT then
    C.backT = C.backT - dt
    if C.backT <= 0 then                                      -- otra vez desde el principio
      G.cp = 1; G.respawn(true); G.snapCamera(); C.setup(G, E)
    end
  end
end

-- autómata: corre a la derecha y salta donde toca
function C.bot(G, I)
  local p = G.p
  local cx = p.x + p.w/2
  I.mx = 1; I.jump = true
  if p.wr then
    if p.wr.t > 0.8 or cx > p.wr.z.x + p.wr.z.w - 50 then I.jumpP = true end
  elseif p.bar then if p.bar.t > 0.05 then I.jumpP = true end
  elseif p.ground then
    local ok = false
    for _, s in ipairs(L.solids) do if cx+34 > s.x and cx+34 < s.x+s.w and abs(s.y-(p.y+p.h)) < 70 then ok = true end end
    if (p.support and p.support.name == 'cuatro') then I.jumpP = nil                  -- se deja caer, para rodar
    elseif not ok or (p.support and p.support.name == 'tres' and cx > 4600) then I.jumpP = true end
  elseif p.vy > 250 and p.jumps > 0 and not p.vrun and not (cx > 4700 and cx < 5400) then
    local near = false                                         -- segundo salto solo si no hay nada donde agarrarse
    for _, b in ipairs(L.bars) do if b.x > cx-20 and b.x < cx+260 and b.y > p.y-60 then near = true end end
    for _, s in ipairs(L.solids) do if cx+120 > s.x and cx < s.x+s.w and s.y >= p.y+p.h-6 and s.y < p.y+p.h+260 then near = true end end
    if not near then I.jumpP = true end
  end
  return true
end

---------------------------------------------------------------- dibujo en gris
local function block(c)
  return function(s)
    local lg = love.graphics
    lg.setColor(c, c, c*1.04); lg.rectangle('fill', s.x, s.y, s.w, s.h)
    lg.setColor(0.86, 0.86, 0.88); lg.rectangle('fill', s.x, s.y, s.w, 4)
    lg.setColor(0, 0, 0, 0.35); lg.setLineWidth(2); lg.rectangle('line', s.x, s.y, s.w, s.h)
  end
end
K.gr = {wall=block(0.36), box=block(0.52)}

function C.back(G, E, t, A)
  local lg = love.graphics
  local v = K.view
  lg.setColor(0.66, 0.67, 0.7); lg.rectangle('fill', v.x0, v.y0, v.x1-v.x0, v.y1-v.y0)
  lg.setColor(0, 0, 0, 0.05); lg.setLineWidth(2)
  for x = floor(v.x0/160)*160, v.x1, 160 do lg.line(x, v.y0, x, v.y1) end
  for y = floor(v.y0/160)*160, v.y1, 160 do lg.line(v.x0, y, v.x1, y) end
  for _, z in ipairs(L.runwalls or {}) do                       -- paredes por las que se corre: rayadas
    if z.x < v.x1 and z.x+z.w > v.x0 then
      lg.setColor(0.5, 0.52, 0.57); lg.rectangle('fill', z.x, z.y, z.w, z.h)
      lg.setColor(0.6, 0.62, 0.67); lg.setLineWidth(5)
      for x = z.x+20, z.x+z.w-50, 60 do lg.line(x, z.y+z.h*0.62, x+26, z.y+z.h*0.5, x, z.y+z.h*0.38) end
      lg.setColor(0, 0, 0, 0.3); lg.setLineWidth(2); lg.rectangle('line', z.x, z.y, z.w, z.h)
    end
  end
  for _, b in ipairs(L.bars or {}) do                           -- sogas: cuelgan de una viga y se mecen
    if b.x > v.x0-300 and b.x < v.x1+300 then
      local ay = b.y - SO.ROPE
      local hx, hy = SO.tip(b)
      lg.setColor(0.3, 0.3, 0.34); lg.rectangle('fill', b.x-46, ay-16, 92, 16, 3, 3)
      lg.setColor(0.86, 0.86, 0.88); lg.rectangle('fill', b.x-46, ay-16, 92, 3)
      lg.setColor(0.2, 0.2, 0.24); lg.setLineWidth(3); lg.circle('line', b.x, ay+5, 6)
      if not K.ropeLine(b.x, ay+8, hx, hy, 9, 0.95) then lg.setColor(0.62, 0.5, 0.32); lg.setLineWidth(6); lg.line(b.x, ay+8, hx, hy) end
      local th = b.th or 0                                      -- el cabo suelto, con su nudo
      K.ropeLine(hx, hy, hx + 26*math.sin(th*0.6), hy + 26*math.cos(th*0.6), 9, 0.95)
      lg.setColor(0.5, 0.38, 0.22); lg.circle('fill', hx, hy, 7.5)
      lg.setColor(0.72, 0.58, 0.36); lg.circle('fill', hx-1.5, hy-1.5, 4)
    end
  end
  if G.p.wr then                                               -- corriendo por la pared: su sombra pegada a ella
    lg.push(); lg.translate(13, 17); A.fighter(G.p, 'flat', {0.05, 0.05, 0.1, 0.42}); lg.pop()
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
function C.draw(G, E, t, A)
  local lg = love.graphics
  local p = G.p
  local x, y = p.x+p.w/2, p.y-50
  if C.run or C.done then
    lg.setFont(A.fSmall); lg.setColor(0.1, 0.1, 0.14, 0.75); lg.printf(clock(C.t), x-100, y-26, 200, 'center')
  end
  if (C.showT or 0) > 0 and (C.n or 0) > 1 then
    lg.setFont(A.fText); lg.setColor(0.45, 0.1, 0.08, math.min(1, C.showT*2)); lg.printf(C.n..' seguidos', x-150, y-62, 300, 'center')
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
