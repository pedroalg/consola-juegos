-- rutas del autómata para el Acto IV
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local calm = function() return math.abs(G.windNow or 0) < 0.05 and not G.windWarn end
local R = {
  [N.a]  = {to=N.r1, cond=calm}, [N.r1] = {to=N.r2, cond=calm}, [N.r2] = {to=N.r3, tx=1700, cond=calm},
  [N.cy] = {to=N.p1, launchX=4200, skip=function() return G.p.x < 3960 end},
  [N.p1] = {to=N.p2}, [N.p2] = {to=N.p3}, [N.p3] = {to=N.p4},
  [N.p4] = {to=N.lift, cond=function() return N.lift.y > -848 end},
  [N.lift] = {to=N.p5, cond=function() return N.lift.y < -1070 end},
}
return R, {{1840, 2060, -295, 300}}
