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
local function solidAt(x, y) for _, s in ipairs(L.solids) do if not s.oneway and x >= s.x and x < s.x+s.w and y >= s.y and y < s.y+s.h then return s end end end
local function anyAt(x, y) for _, s in ipairs(L.solids) do if not s.gone and x >= s.x and x < s.x+s.w and y >= s.y and y < s.y+s.h then return s end end end
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end; if s.x == 6900 then N.I = s end end
-- rutas: desde qué apoyo se salta a cuál, cuándo y hacia qué x
local R = {
  [N.I]   = {to=N.mp1, cond=function() return N.mp1.x < 7650 end},
  [N.mp1] = {to=N.mp2, cond=function() return N.mp1.x > 7925 and N.mp2.y > 450 end},
  [N.mp2] = {to=N.J, tx=8770, cond=function() return N.mp2.y < 395 end},
  [N.J]   = {to=N.c1}, [N.c1] = {to=N.c2}, [N.c2] = {to=N.c3}, [N.c3] = {to=N.K, tx=10170},
  [N.K]   = {to=N.p1, launchX=11000},
  [N.p1]  = {to=N.p2}, [N.p2] = {to=N.p3}, [N.p3] = {to=N.p4},
  [N.p4]  = {to=N.lift, cond=function() return N.lift.y > -128 end},
  [N.lift] = {to=N.p5, cond=function() return N.lift.y < -350 end},
  [N.Lr]  = {to=N.M, tx=12370}, [N.M] = {to=N.N, tx=13170}, [N.N] = {to=N.c5}, [N.c5] = {to=N.Q, tx=13980},
  [N.Q]   = {to=N.q1, cond=function() return N.g1.gone and N.q1.x < 15060 end},
  [N.q1]  = {to=N.r1, cond=function() return N.q1.x > 15295 end},
  [N.r1]  = {to=N.q2, cond=function() return N.q2.y > 215 end},
  [N.q2]  = {to=N.r2, cond=function() return N.q2.y < 85 end},
  [N.r2]  = {to=N.T2},
  [N.T2]  = {to=N.q4, cond=function() return N.q4.x < 16640 end},
  [N.q4]  = {to=N.R, tx=17130, cond=function() return N.q4.x > 16800 end},
  [N.S]   = {to=N.c6, cond=function() return N.g2.gone end},
  [N.c6]  = {to=N.c7}, [N.c7] = {to=N.c8}, [N.c8] = {to=N.c9}, [N.c9] = {to=N.c10}, [N.c10] = {to=N.U, tx=20070},
  [N.U]   = {to=N.F, tx=20950},
  [N.F]   = {to=N.q5, cond=function() return N.q5.y > 95 end},
  [N.q5]  = {to=N.P, tx=22730, cond=function() return N.q5.y < -75 end},
}
local frames, I, log, lastCp, maxX = 0, {}, {}, 1, 0
local atkT, lastHp, target = 0, 5, nil
local function bot()
  local p = G.p
  local cx, feet = p.x+p.w/2, p.y+p.h
  I = {mx=1, jump=false}
  if p.dead then target = nil; return end
  -- virotes: parada
  for _, b in ipairs(G.bolts) do
    if b.from == 'enemy' and math.abs(b.x-cx) < 95 and math.abs(b.y-(p.y+40)) < 70 and (b.x-cx)*b.vx < 0 then I.parryP = true end
  end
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
  if (cx > 3240 and cx < 3460 and feet > 165 and feet < 600) or (cx > 17560 and cx < 17780 and feet > -555 and feet < 200) then
    if p.ground then I.jumpP = true; I.jump = true; I.mx = 1; return end
    I.jump = true
    if p.wall ~= 0 then I.mx = p.wall; I.jumpP = true else I.mx = p.face end
    return
  end
  I.jump = true
  local function hazardAhead(d)
    for _, h in ipairs(L.hazards) do if h.x+h.w > cx and h.x < cx+d and math.abs(h.y+h.h-feet) < 30 then return h end end
  end
  if p.ground then
    target = nil
    local r = R[p.support]
    if r then
      local tx = r.tx or (r.to.x + r.to.w/2)
      local dir = tx > cx and 1 or -1
      local s = p.support
      local atEdge
      if r.launchX then atEdge = cx >= r.launchX
      elseif dir > 0 then atEdge = cx > s.x+s.w-20 else atEdge = cx < s.x+20 end
      if atEdge then
        if not r.cond or r.cond() then I.mx = dir; I.jumpP = true; target = r else I.mx = 0 end
      else
        I.mx = dir
        if solidAt(cx+dir*40, feet-20) or hazardAhead(64) then I.jumpP = true end
      end
      return
    end
    local ahead = anyAt(cx+26, feet+2)
    local wall = solidAt(cx+40, feet-20)
    if not ahead or wall or hazardAhead(64) then I.jumpP = true end
  elseif target then
    local to = target.to
    local tx = target.tx or (to.x + to.w/2)
    local diff = tx - cx
    I.mx = math.abs(diff) > 12 and (diff > 0 and 1 or -1) or 0
    if p.vy > 0 and feet > to.y - 60 and math.abs(diff) > 30 then
      if p.jumps > 0 then I.jumpP = true elseif p.airDash and math.abs(diff) > 150 then I.dashP = true end
    end
    if math.abs(diff) > 330 and p.airDash and p.vy > 0 and p.jumps == 0 then I.dashP = true end
  else
    local below = false
    for d = 0, 400, 40 do if anyAt(cx + (p.vx > 0 and 30 or 0), feet+d) then below = true end end
    local hz = hazardAhead(40)
    if (not below or (hz and feet > hz.y-60)) and p.vy > 0 then
      if p.jumps > 0 then I.jumpP = true elseif p.airDash and p.vy > 150 then I.dashP = true end
    end
  end
end

local done = false
for f = 1, 120*500 do
  bot()
  G.step(1/120, I)
  local p = G.p
  if p.hp < lastHp then log[#log+1] = string.format('  t=%.1f daño en x=%d y=%d (vida %d)', G.t, p.x, p.y, p.hp) end
  if p.hp > lastHp and lastHp <= 0 then log[#log+1] = string.format('  t=%.1f MUERTE, vuelve al farol %d', G.t, G.cp) end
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
