-- rutas del autómata para el capítulo 8 (el galeón)
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local R = {
  [N.barca] = {to=N.bote}, [N.bote] = {to=N.c1}, [N.c1] = {to=N.c2}, [N.c2] = {to=N.c3}, [N.c3] = {to=N.c4},
  [N.bat]  = {to={x=5300, y=580, w=10}, cond=function() return N.g_b2.gone end},
  [N.bat3] = {to=N.h1, tx=8290, launchX=8190, cond=function() return N.g_b3.gone end}, [N.h1] = {to=N.h2}, [N.h2] = {to={x=8780, y=20, w=10}},
  [N.cub]  = {to=N.o1, launchX=13940, skip=function() return G.p.x < 13650 end},
  [N.o1] = {to=N.o2}, [N.o2] = {to=N.o3}, [N.o3] = {to=N.verga, tx=14820},
}
return R, {}
