-- rutas del autómata para el capítulo 11 (las ruedas las lleva cap11.lua)
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local function near(s, f, d) return function() return math.abs((s.x + s.w/2) - f) < d end end
local R = {
  [N.g] = {to=N.m1, launchX=8530, cond=function() return N.m1.x < 8700 end}, [N.m1] = {to=N.pi, cond=function() return N.m1.x > 8800 end},
  [N.pi] = {to=N.m2, launchX=9165, cond=function() return N.m2.x < 9320 end}, [N.m2] = {to=N.m3, cond=function() return N.m2.x > 9430 and N.m3.y > 250 end},
  [N.m3] = {to=N.h, tx=9950}, [N.j] = {to=N.k1, launchX=14470}, [N.k1] = {to=N.k2}, [N.k2] = {to=N.k3}, [N.k3] = {to=N.k},
  [N.a2] = {to=N.a, dir=-1}, [N.b2] = {to=N.b, dir=-1}, [N.bed3] = {to=N.e, launchX=7300},
}
return R, {}
