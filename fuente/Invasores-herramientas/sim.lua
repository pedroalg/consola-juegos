-- Partidas sin pantalla con un piloto automático, para medir la dificultad. sh probar.sh sim  (N=partidas, TORPE=0..1, MUNDO=n, NIVEL=n, DUO=1)
package.path = package.path
local J = require 'juego'; local M = require 'niveles'
local N, TORPE = tonumber(os.getenv('N') or 12), tonumber(os.getenv('TORPE') or .35)
local rnd = love.math.random
CAUSA = {}
local DUO = os.getenv('DUO') ~= nil
local function piloto(m, n)                              -- mira cada poco; esquiva lo que cae encima y si no, apunta
  m.t = (m.t or 0)-1/60; if m.t > 0 then return m.ct end
  m.t = .08+TORPE*.3*rnd(); local best, bx = 1e9, n.x
  for c = -6, 6 do local x = n.x+c*42; if x > 45 and x < 1235 then
    local p = math.abs(c)*.15
    for _, b in ipairs(J.balas) do local tt = (J.YNAVE-b.y)/math.max(60, b.vy); if tt > -.05 and tt < .9 then local d = math.abs(b.x+b.vx*tt-x); if d < 46 then p = p+(46-d)*.5*(1-tt*.6) end end end
    for _, e in ipairs(J.enemigos) do if (e.st == 'pica' or e.st == 'cae') and e.y > 330 then local d = math.abs(e.x-x); if d < 95 then p = p+(95-d)*.2 end end end
    for _, e in ipairs(J.enemigos) do if J.rayoDe(e) then local d = math.abs(e.x-x); if d < 60 then p = p+(60-d)*.3 end end end
    local ob = 1e9
    for _, e in ipairs(J.enemigos) do if e.y > 0 and e.y < 560 then ob = math.min(ob, math.abs(e.x+(e.x-(e.px or e.x))*20-x)) end end
    local j = J.jefe
    if j then ob = math.min(ob, math.abs(j.x-x)); for _, q in ipairs(j.pinzas) do if q.vida > 0 and q.st ~= 'quieta' then local d = math.abs((q.dx or q.x)-x); if d < 130 then p = p+(130-d)*.3 end end end
      if j.at and j.at.q == 'embestida' then local d = math.abs(j.at.x-x); if d < 230 then p = p+(230-d)*.2 end end
      if j.at and j.at.q == 'barrido' and j.at.x then local d = (x-j.at.x)*j.at.s; if d < 150 then p = p+(150-d)*.05 end end
      if j.at and j.at.q == 'rayo' and j.at.x then local d = math.abs(j.at.x-x); if d < 120 then p = p+(120-d)*.3 end end end
    for _, q in ipairs(J.mejoras) do if q.y > 300 then ob = math.min(ob, math.abs(q.x-x)*(q.q == 'rescate' and .15 or .5)) end end
    for _, o in ipairs(J.naves) do if o ~= n and not o.caida then p = p+math.max(0, 90-math.abs(o.x-x))*.02 end end
    if ob < 1e9 then p = p+ob*.012 end
    p = p+rnd()*TORPE*6
    if p < best then best, bx = p, x end end end
  for _, e in ipairs(J.enemigos) do e.px = e.x end
  m.ct = { x = math.abs(bx-n.x) < 14 and 0 or bx > n.x and 1 or -1, fuego = true }; return m.ct
end
function love.load()
  local coral = love.image.newImageData('img/coral.png')
  for w, mundo in ipairs(M) do if not os.getenv('MUNDO') or tonumber(os.getenv('MUNDO')) == w then
    local ars = (os.getenv('NIVEL') or w > 1) and { arma = w%2 == 0 and 'laser' or 'doble', nivel = math.max(2, mundo.tope-1), misiles = 1, bombas = 1 } or nil
    for i, nv in ipairs(mundo.niveles) do if not os.getenv('NIVEL') or tonumber(os.getenv('NIVEL')) == i then local g, T, V, P, H, A, L = 0, 0, 0, 0, 0, 0, 0
      local guarda
      for k = 1, N do love.math.setRandomSeed(k*7+i)
        if ars then ars.nivel = math.max(ars.nivel, i == 8 and mundo.tope-1 or w > 3 and 3 or (w > 1 or i >= 4) and 2 or 1) end      -- como ajusta() en main.lua
        J.empieza(nv, ars, coral, DUO and (ars or {}) or nil); local m, m2 = {}, {}; local mb = 0
        while not (J.fin and J.tfin > 1) and J.t < 400 do J.paso(piloto(m, J.naves[1]), DUO and piloto(m2, J.naves[2]) or nil); for _, a in ipairs(J.avisos) do if a.t == 'herido' or a.t == 'sinescudo' then local b = J.jefe; local q = b and (b.at and b.at.q or 'pausa') or 'nivel'; CAUSA[q] = (CAUSA[q] or 0)+1/N end; if a.t == 'caida' then C2 = (C2 or 0)+1/N end end; mb = math.max(mb, #J.balas)
          for _, n in ipairs(J.naves) do if n.inv <= 0 and n.vidas == 1 and #J.balas > 5 and n.bombas > 0 and rnd() < .02 then J.bomba(n) end end; J.avisos = {} end
        if J.fin == 'ganado' then g = g+1; guarda = J.arsenal() end; T = T+J.t; local tp, th, tv = J.total(); V = V+tv; P = P+tp; H = H+th; if J.jefe then L = L+J.jefe.vida/J.jefe.max/N end; A = math.max(A, mb)
      end
      ars = guarda or ars
      print(('%d.%d %-24s gana %3d%%  %5.1f s  golpes %.1f  puntos %5d  balas max %d  arma %s%d misil %d  jefe %.2f  caídas %.1f'):format(w, i, nv.nombre, g/N*100, T/N, H/N, P/N, A, ars and ars.arma or '-', ars and ars.nivel or 0, ars and ars.misiles or 0, L, C2 or 0)); C2 = 0
      if nv.jefe then local l = {}; for q, v in pairs(CAUSA) do l[#l+1] = ('%s %.1f'):format(q, v) end; print('      golpes por ataque: '..table.concat(l, '  ')) end; CAUSA = {}
    end end end
  end
  love.event.quit()
end
