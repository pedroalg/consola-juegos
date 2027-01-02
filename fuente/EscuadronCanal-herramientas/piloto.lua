-- Piloto automático para las pruebas. torpe: 0 reacciona bien, 1 apenas esquiva.
local J = require 'juego'
local P = {}
local function riesgo(n, x, y, t)                       -- cuánto peligro hay en ese sitio dentro de t segundos
  local r = 0
  for _, b in ipairs(J.balas) do local bx, by = b.x+b.vx*t, b.y+b.vy*t+(b.tipo == 'bomba' and 210*t*t or 0); local d = (bx-x)^2*.5+(by-y)^2; if d < 3600 then r = r+(3600-d)/300 end end
  for _, e in ipairs(J.enemigos) do local ex, ey = e.x+math.cos(e.ang or 3.14)*(e.v or 0)*t, e.y+math.sin(e.ang or 3.14)*(e.v or 0)*t; if math.abs(ex-x) < e.tp.rx+70 and math.abs(ey-y) < e.tp.ry+34 then r = r+14 end end
  for _, o in ipairs(J.obst) do for _, c in ipairs(J.cajas(o)) do local dx = J.vel*300*t; if x+60 > c[1]-dx and x-60 < c[3]-dx and y > c[2]-34 and y < c[4]+34 then r = r+40 end end end
  local b = J.jefe; if b and not b.muere then if b.avisa and math.abs(y-(b.ya or b.y)) < (math.abs((b.ya or b.y)-b.y) < 2 and (J.JEFE.alto or 224)/2+60 or 75) then r = r+20 end
    if J.JEFE.casco then for _, c in ipairs(J.JEFE.casco) do if x > b.x+c[1]-90 and x < b.x+c[3]+60 and y > b.y+c[2]-35 and y < b.y+c[4]+35 then r = r+30; break end end elseif math.abs(x-b.x) < 480 and math.abs(y-b.y) < 150 then r = r+30 end end
  return r
end
function P.nuevo(torpe) local p = { t = 0, x = 0, y = 0, c = false }; torpe = torpe or .3
  return function(n)
    if not n or n.caida then return {} end
    p.t = p.t-1/60; if p.t <= 0 then p.t = .05+torpe*.3
      local m; local my = 350; local d0 = 1e9
      for _, e in ipairs(J.enemigos) do if e.x > n.x+60 and e.x < 1300 and e.x-n.x < d0 then d0 = e.x-n.x; my = e.y end end
      local b = J.jefe; if b and not b.llega then my = b.y+J.JEFE.nucleo[2]; if b.fase == 1 then for i, q in ipairs(b.tor) do if q.vida > 0 then my = b.y+J.JEFE.tor[i][2]; break end end end end
      for _, q in ipairs(J.mejoras) do if q.x > n.x-40 and q.x < n.x+600 then my = q.y; if q.q ~= 'medalla' then break end end end
      for ix = -1, 1 do for iy = -1, 1 do local v = J.AVION[n.tipo].vel; local s = 0
        for _, t in ipairs{ .12, .25, .45, .7 } do s = s+riesgo(n, math.max(55, math.min(1215, n.x+ix*v*t)), math.max(48, math.min(J.suelo(), n.y+iy*v*t)), t)*(1-torpe*.75) end
        s = s+math.abs(n.y+iy*v*.2-my)*.02+math.abs(n.x+ix*v*.2-230)*.012+love.math.random()*torpe*6
        if not m or s < m then m, p.x, p.y = s, ix, iy end end end
      p.c = #J.balas > 9 and n.cg < 1 or (n.cg > 0 and n.cg < 1) end
    if n.cg >= 1 then p.c = false end
    p.b = n.vida <= 2 and #J.balas > 8 and love.math.random() < .05
    return { x = p.x, y = p.y, fuego = true, carga = p.c, bomba = p.b }
  end
end
return P
