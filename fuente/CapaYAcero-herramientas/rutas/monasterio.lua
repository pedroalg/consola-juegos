-- rutas del autómata para el capítulo 10
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local R = {
  [N.f1] = {to=N.b1, launchX=5880, skip=function() return G.p.x < 5700 or G.flags.c10_libro end},
  [N.b1] = {to=N.b2}, [N.b2] = {to=N.b3}, [N.b3] = {to=N.b4}, [N.b4] = {to=N.b5},
  [N.q3] = {to=N.z1, launchX=10600}, [N.z1] = {to=N.z2}, [N.z2] = {to=N.z3}, [N.z3] = {to=N.z4}, [N.z4] = {to=N.igl, tx=10940},
  [N.igl] = {to=N.t1, launchX=13560, skip=function() return G.p.x < 13280 end},
  [N.t1] = {to=N.t2}, [N.t2] = {to=N.t3}, [N.t3] = {to=N.t4}, [N.t4] = {to=N.t5}, [N.t5] = {to=N.ter, tx=13920, dir=1, launchX=13760}, [N.t6] = {to=N.ter, tx=13920},
}
return R, {}
