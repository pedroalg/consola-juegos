-- rutas del autómata para el capítulo 9: las de la subida al monasterio (4.lua), corridas a la derecha, y la chimenea de roca
local L, G = ...
local D = L.D
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
local calm = function() return math.abs(G.windNow or 0) < 0.05 and not G.windWarn end
local R = {
  [N.s0] = {to=N.s1, cond=calm}, [N.s1] = {to=N.s2, cond=calm}, [N.s2] = {to=N.s3, cond=calm},
  [N.a]  = {to=N.r1, cond=calm}, [N.r1] = {to=N.r2, cond=calm}, [N.r2] = {to=N.r3, tx=D+1700, cond=calm},
  [N.cy] = {to=N.p1, launchX=D+4200, skip=function() return G.p.x < D+3960 end},
  [N.p1] = {to=N.p2}, [N.p2] = {to=N.p3}, [N.p3] = {to=N.p4},
  [N.p4] = {to=N.lift, cond=function() return N.lift.y > -848 end},
  [N.lift] = {to=N.p5, cond=function() return N.lift.y < -1070 end},
}
return R, {{13980, 14200, 565, 1165}, {D+1840, D+2060, -295, 300}}
