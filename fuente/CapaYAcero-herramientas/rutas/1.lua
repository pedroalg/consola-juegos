-- rutas del autómata para el Acto I: desde qué apoyo se salta a cuál, cuándo y hacia qué x
local L, G = ...
local N = {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end; if s.x == 6900 then N.I = s end end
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
return R, {{3240, 3460, 165, 600}, {17560, 17780, -555, 200}}
