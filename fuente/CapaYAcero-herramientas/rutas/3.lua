-- rutas del autómata para el Acto III
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local R = {
  [N.f1] = {to=N.c4, launchX=3325, cond=function() return N.c4.x < 3470 end,
            skip=function() return G.p.x < 3080 or G.p.x > 4300 end},
  [N.c4] = {to=N.c5, cond=function() return N.c4.x > 3500 and N.c5.x < 3800 end},
  [N.c5] = {to=N.c6, cond=function() return N.c5.x > 3820 and N.c6.x < 4100 end},
  [N.c6] = {to={x=4330, y=520, w=10}, cond=function() return N.c6.x > 4120 end},
}
return R, {}
