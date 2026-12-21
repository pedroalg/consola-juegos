-- rutas del autómata para el Acto II
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local R = {
  [N.qa]  = {to=N.pi1}, [N.pi1] = {to=N.pi2}, [N.pi2] = {to=N.k1, tx=1810},
  [N.s1]  = {to=N.y1, launchX=2275},
  [N.y1]  = {to=N.n1}, [N.n1] = {to=N.n2},
  [N.n2]  = {to={x=2610, y=150, w=10}},              -- hacia la soga
  [N.s2]  = {to=N.y2, launchX=3410},
  [N.y2]  = {to=N.n3},
  [N.n3]  = {to={x=3850, y=215, w=10}},
  [N.qb]  = {to=N.b1, cond=function() return N.g1.gone end},
  [N.b1]  = {to=N.b2}, [N.b2] = {to=N.b3}, [N.b3] = {to=N.qc, tx=6730},
}
return R, {}
