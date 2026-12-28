-- rutas del autómata para el capítulo 12
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local R = {
  [N.t1] = {to=N.t2, launchX=11470}, [N.t2] = {to=N.t3, launchX=12060}, [N.t3] = {to=N.t4, launchX=12400},
  [N.g1] = {to=N.l1, launchX=9225, cond=function() return N.l1.x < 9390 end}, [N.l1] = {to=N.l2, cond=function() return N.l2.x - N.l1.x < 330 end}, [N.l2] = {to=N.g2, tx=10110, cond=function() return N.l2.x > 9800 end},
}
return R, {}
