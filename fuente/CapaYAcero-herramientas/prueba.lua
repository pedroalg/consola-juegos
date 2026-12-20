-- luajit prueba.lua ../CapaYAcero : arranca el juego con un LÖVE simulado y lo recorre con un autómata.
local dir = arg and arg[1] or DIR
package.path = dir..'/?.lua;'..package.path
dofile((HERE or '.')..'/mock.lua')
dofile(dir..'/conf.lua'); love.conf({window={}, modules={}})
dofile(dir..'/main.lua')
local G = require 'game'
local L = require 'level'
love.load()
if require('fondo').bakeError then error('fondo: '..tostring(require('fondo').bakeError)) end
print('sonido', require('sfx').on, 'suma de muestras', SAMPLESUM)

-- 1) dibujar todos los estados
for _, st in ipairs{'title', 'pause', 'end', 'play'} do G.st = st; G.endT = 2; love.update(1/60); love.draw() end
MOCKOS = 'iOS'
love.touchpressed(1, 100, 600); love.update(1/60); love.draw(); love.touchreleased(1)
G.st = 'play'

-- 2) autómata que recorre el nivel
local function solidAt(x, y) for _, s in ipairs(L.solids) do if x >= s.x and x < s.x+s.w and y >= s.y and y < s.y+s.h then return s end end end
local frames, I, log, lastCp, maxX = 0, {}, {}, 1, 0
local atkT, deaths, lastHp = 0, 0, 5
local function bot()
  local p = G.p
  local cx, feet = p.x+p.w/2, p.y+p.h
  I = {mx=1, jump=false}
  -- enemigos
  local near
  for _, e in ipairs(G.enemies) do
    local d = (e.x+e.w/2)-cx
    if e.state ~= 'dead' and math.abs(d) < 150 and math.abs((e.y+e.h)-feet) < 100 then near = e; break end
  end
  if near and p.ground then
    local d = (near.x+near.w/2)-cx
    I.mx = math.abs(d) > 90 and (d > 0 and 1 or -1) or 0
    if near.state == 'windup' and near.t > near.wind-0.1 then I.parryP = true
    elseif near.state ~= 'strike' then
      atkT = atkT - 1/120
      if atkT <= 0 then I.atkP = true; atkT = 0.16; if I.mx == 0 then p.face = d > 0 and 1 or -1 end end
    end
    return
  end
  -- pozo de muros
  if cx > 3240 and cx < 3460 and feet > 165 then
    if p.ground then I.jumpP = true; I.jump = true; I.mx = 1; return end
    I.jump = true
    if p.wall ~= 0 then I.mx = p.wall; I.jumpP = true else I.mx = p.face end
    return
  end
  I.jump = true
  if p.ground then
    local ahead = solidAt(cx+26, feet+2)
    local wall = solidAt(cx+40, feet-20)
    if not ahead or wall then I.jumpP = true end
  else
    local below = false
    for d = 0, 400, 40 do if solidAt(cx+ (p.vx > 0 and 30 or 0), feet+d) then below = true end end
    if not below and p.vy > 0 then
      if p.jumps > 0 then I.jumpP = true elseif p.airDash and p.vy > 150 then I.dashP = true end
    end
  end
end

local done = false
for f = 1, 120*240 do
  bot()
  G.step(1/120, I)
  local p = G.p
  if p.hp < lastHp then log[#log+1] = string.format('  t=%.1f daño en x=%d (vida %d)', G.t, p.x, p.hp) end
  lastHp = p.hp
  if G.cp ~= lastCp then lastCp = G.cp; log[#log+1] = string.format('  t=%.1f farol %d', G.t, G.cp) end
  maxX = math.max(maxX, p.x)
  if f % 12 == 0 then love.draw() end
  if f % 2 == 0 then local A = require('art'); A.animate(p, 1/60); A.updateCape(p, 1/60, f/120); for _, e in ipairs(G.enemies) do A.animate(e, 1/60) end end
  if G.st == 'end' then done = true; break end
end
for _, l in ipairs(log) do print(l) end
print(string.format('fin=%s  t=%.1fs  x máx=%d  doblones=%d/%d  enemigos vivos=%d', tostring(done), G.t, maxX, G.gold, G.goldMax, #G.enemies))
love.update(1/60); love.draw()
if not done then error('el autómata no terminó el nivel') end
