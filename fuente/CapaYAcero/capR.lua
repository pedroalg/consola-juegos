-- Guion del recorrido (recorrido.lua): cronómetro, cuenta de movimientos enlazados y lo que el nivel pinta de propio.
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
  require('solturaP').setup()
  G.night = false; G.dusk = nil
  C.t, C.run, C.done, C.backT, C.best, C.n, C.showT, C.dir = 0, false, false, nil, 0, 0, 0, nil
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
  if cx > 9215 and cx < 9405 and p.y + p.h > 62 and not p.climb then
    -- entre los dos muros: sube corriendo por uno y salta al otro
    C.dir = C.dir or 1
    if p.hang then C.dir = 1; I.mx = p.hang.d; return true end
    I.mx = C.dir
    if p.ground then C.dir = 1; I.mx = 1; if cx > 9330 then I.jumpP = true end
    elseif p.vrun and p.vrun.t > 0.24 then I.jumpP = true; C.dir = -p.vrun.d end
    return true
  end
  if p.zip or p.shim then return true end
  if cx > 11240 and cx < 12330 and (p.ground or true) then      -- los toldos: se deja caer y apunta al centro del que tiene delante
    if p.ground then return true end
    local tx
    for _, z in ipairs(L.toldos) do if z.x + z.w > cx - 40 and not tx then tx = z.x + z.w/2 end end
    if p.y < 560 and cx > 12000 then tx = nil end               -- del último, al tejado
    if tx and p.vy > -200 then I.mx = cx < tx - 25 and 1 or (cx > tx + 25 and -1 or 0) end
    return true
  end
  if p.tap then
    if p.y > p.tap.z.y + p.tap.z.h - 230 then I.jumpP = true end
    return true
  end
  if p.wr then
    if p.wr.t > 0.8 or cx > p.wr.z.x + p.wr.z.w - 50 then I.jumpP = true end
  elseif p.bar then if p.bar.t > 0.05 then I.jumpP = true end
  elseif p.ground then
    local ok = false
    for _, s in ipairs(L.solids) do if cx+34 > s.x and cx+34 < s.x+s.w and abs(s.y-(p.y+p.h)) < 70 then ok = true end end
    if (p.support and (p.support.name == 'cuatro' or p.support.name == 'ocho')) then I.jumpP = nil                  -- se deja caer, para rodar
    elseif not ok or (p.support and p.support.name == 'tres' and cx > 4600) then I.jumpP = true end
  elseif p.vy > 250 and p.jumps > 0 and not p.vrun and not (cx > 4700 and cx < 5400) then
    local near = false                                         -- segundo salto solo si no hay nada donde agarrarse
    for _, b in ipairs(L.bars) do if b.x > cx-20 and b.x < cx+260 and b.y > p.y-60 then near = true end end
    for _, z in ipairs(L.tapices or {}) do if z.x+z.w > cx and z.x < cx+420 then near = true end end
    for _, z in ipairs(L.cornisas or {}) do if z[2] > cx and z[1] < cx+300 then near = true end end
    for _, s in ipairs(L.solids) do if cx+120 > s.x and cx < s.x+s.w and s.y >= p.y+p.h-6 and s.y < p.y+p.h+260 then near = true end end
    if not near then I.jumpP = true end
  end
  return true
end

local SP = require 'solturaP'
function C.back(G, E, t, A) SP.back(G) end

local function outlined(font, txt, x, y, w, r, g, b, a)
  local lg = love.graphics
  lg.setFont(font); lg.setColor(0.04, 0.01, 0.08, 0.8*a); lg.printf(txt, x+1.5, y+2, w, 'center')
  lg.setColor(r, g, b, a); lg.printf(txt, x, y, w, 'center')
end

function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  SP.draw(G, x0, x1)
  local p = G.p
  local x, y = p.x+p.w/2, p.y-50
  if C.run or C.done then outlined(A.fSmall, clock(C.t), x-100, y-26, 200, 1, 0.93, 0.82, 0.85) end
  if (C.showT or 0) > 0 and (C.n or 0) > 1 then outlined(A.fText, C.n..' seguidos', x-150, y-62, 300, 1, 0.86, 0.5, math.min(1, C.showT*2)) end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
