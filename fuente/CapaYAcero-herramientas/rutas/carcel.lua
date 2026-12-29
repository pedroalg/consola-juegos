-- rutas del autómata para el capítulo 7 (2.70): sala de las llaves, tablas del patio de los locos y patinillos
local L, G = ...
local N, K = {}, {}
for _, s in ipairs(L.solids) do if s.name then N[s.name] = s end end
for _, k in ipairs(L.keys) do K[#K+1] = k.id end
local f = function(i) return G.flags[K[i]] end
local R = setmetatable({}, {__index=function(_, s)
  local x = G.p.x
  if s == N.f1 and x > 11500 and x < 13600 then return {to=N.l1, launchX=x < 13500 and 13400 or 13540} end
  if s == N.l1 then return {to=N.l2} elseif s == N.l2 then return {to=N.l3} elseif s == N.l3 then return {to=N.l4} elseif s == N.l4 then return {to=N.l5}
  elseif s == N.l5 then return {to=N.h1, tx=13680} end
  if s == N.h1 and x < 17000 then
    if not f(1) then return {to=N.a1, launchX=x < 14200 and 14180 or 14390} end
    if f(2) and not f(3) then return {to=N.b1, launchX=x < 16500 and 16480 or 16690} end
  end
  if s == N.f2 and x > 24900 and x < 25900 then              -- queda el ballestero de la azotea: a por él
    local ar, ot
    for _, e in ipairs(G.enemies) do if e.zone == 'te' and e.state ~= 'dead' then if e.kind == 'archer' then ar = true else ot = true end end end
    if ar and not ot then return {to=N.tirador, launchX=x < 25160 and 25130 or 25360} end
  end
  if s == N.a1 and not f(1) then return {to=N.viga, tx=14500} end
  if s == N.b1 and not f(3) then return {to=N.b2} elseif s == N.b2 and not f(3) then return {to=N.b3} end
end})
return R, {{9260, 9440, -60, 560}, {10720, 10900, -520, 60}, {15480, 15660, -860, -250}}
