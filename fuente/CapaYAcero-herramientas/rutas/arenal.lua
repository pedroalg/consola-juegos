-- rutas del autómata para el capítulo 6 (El Arenal)
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local O = 3040
local R = {
  [N.qa]  = {to=N.pi1, cond=function() return N.g_gr.gone end}, [N.pi1] = {to=N.pi2}, [N.pi2] = {to=N.k1, tx=1810+O},
  [N.s1]  = {to=N.y1, launchX=2275+O},
  [N.y1]  = {to=N.n1}, [N.n1] = {to=N.n2},
  [N.n2]  = {to={x=2610+O, y=150, w=10}},              -- hacia la soga
  [N.s2]  = {to=N.y2, launchX=3410+O},
  [N.y2]  = {to=N.n3},
  [N.n3]  = {to={x=3850+O, y=215, w=10}},
  [N.qb]  = {to=N.b1, cond=function() return N.g2.gone end},
  [N.b1]  = {to=N.b2}, [N.b2] = {to=N.b3}, [N.b3] = {to=N.b4}, [N.b4] = {to=N.b5}, [N.b5] = {to=N.pon, tx=11340},
  [N.pon] = {to=N.b6}, [N.b6] = {to=N.b7}, [N.b7] = {to=N.pon2, tx=12370}, [N.pon2] = {to=N.b8, cond=function() return N.g_r1.gone end}, [N.b8] = {to=N.pi3}, [N.pi3] = {to=N.s3, tx=13670},
  [N.s3]  = {to=N.y3, launchX=13875},
  [N.y3]  = {to=N.n4},
  [N.n4]  = {to={x=14380, y=250, w=10}},
}
return R, {}
