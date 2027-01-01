-- La partida, a 60 pasos por segundo. No dibuja ni suena: deja avisos en J.avisos. El guion está en mision.lua.
local J = { W = 1280, H = 720, avisos = {} }
local sin, cos, atan2, sqrt, abs, min, max, pi, floor = math.sin, math.cos, math.atan2, math.sqrt, math.abs, math.min, math.max, math.pi, math.floor
local function rnd(a, b) return a+(b-a)*love.math.random() end
local PASO = 1/60
J.AVION = {                                           -- los dos aviones: ágil y fino, o duro y pegador
  spit = { nombre = 'Spitfire', vel = 470, vida = 4, r = 12, cada = .1 },
  p38 = { nombre = 'P-38', vel = 375, vida = 6, r = 16, cada = .125 } }
J.TIPOS = {                                           -- rx, ry: elipse que recibe tiros y choca
  f = { n = 'caza', w = 122, rx = 52, ry = 17, vida = 2, pts = 50 },
  s = { n = 'picado', w = 142, rx = 58, ry = 22, vida = 4, pts = 90 },
  b = { n = 'bombardero', w = 320, rx = 142, ry = 34, vida = 46, pts = 500, grande = true },
  l = { n = 'lancha', w = 230, rx = 104, ry = 26, vida = 14, pts = 200, mar = true },
  n = { n = 'canonero', w = 440, rx = 200, ry = 48, vida = 110, pts = 1200, mar = true, grande = true },
  o = { n = 'globo', w = 190, rx = 84, ry = 36, vida = 12, pts = 120 },
  m = { n = 'mina', w = 58, rx = 26, ry = 26, vida = 3, pts = 60 } }
J.OBST = { P = { n = 'pila', w = 116, cw = 74 }, G = { n = 'grua', w = 168, cw = 62 }, F = { n = 'fuerte', w = 196, cw = 150 }, M = { n = 'mastil', w = 124, cw = 44 }, V = { n = 'viga', w = 900, cw = 890 }, U = { n = 'pila', w = 116, cw = 84 } }
J.BASE = 690                                          -- hasta dónde llegan los obstáculos clavados en el agua
J.JEFE = { w = 880, tor = { { -250, -112 }, { 192, -76 }, { -265, 116 } }, nucleo = { 12, -2 }, morro = { -412, -4 }, bodega = { -25, 150 }, mot = { { -261, 15 }, { -152, 23 }, { 121, 23 }, { 270, 25 } } }
local function aviso(t, x, y, a, b) J.avisos[#J.avisos+1] = { t = t, x = x or 0, y = y or 0, a = a or 0, b = b or 0 } end
J.aviso = aviso
local ids = 0
local function id() ids = ids%3000+1; return ids end

---------------------------------------------------------------- empezar
local function nuevaNave(i, tipo, arsenal)
  local a = J.AVION[tipo]; local s = arsenal or {}
  return { i = i, tipo = tipo, x = -90, y = i == 1 and 300 or 430, vx = 0, vy = 0, vida = a.vida, puntos = 0, inv = 3, cg = 0, tt = 0, tc = 0, armas = s.armas or 1, cohetes = s.cohetes or 0, bombas = s.bombas or 2, golpes = 0, perdidos = 0, entra = 1 }
end
-- av1, av2: 'spit' o 'p38' (av2 solo a dobles). yo: nave de este aparato. remoto: la otra la maneja otra consola.
function J.empieza(tramo, av1, av2, yo, remoto, puntos, arsenal)
  J.t, J.dist, J.vel, J.fin, J.tfin, J.duo = 0, 0, 1, nil, 0, av2 ~= nil
  J.enemigos, J.balas, J.tiros, J.mejoras, J.obst, J.pend, J.avisos, J.grupos = {}, {}, {}, {}, {}, {}, {}, {}
  if not arsenal then local a = ({ false, { armas = 2 }, { armas = 3, cohetes = 1 }, { armas = 3, cohetes = 2, bombas = 3 } })[tramo or 1] or nil; arsenal = { a, a } end   -- saliendo a mitad de misión
  J.naves = { nuevaNave(1, av1, arsenal and arsenal[1]) }; if av2 then J.naves[2] = nuevaNave(2, av2, arsenal and arsenal[2]) end
  for i, n in ipairs(J.naves) do n.puntos = puntos and puntos[i] or 0 end
  J.nave = J.naves[yo or 1]; J.remoto = remoto and J.naves[2] or nil
  J.jefe, J.reservas, J.rescate, J.eco, J.ntramo = nil, av2 and 0 or 2, 8, false, 0
  J.ponTramo(tramo or 1, true)
end
J.ENTORNO = { { hor = 560, vel = 1 }, { hor = 505, vel = 1.15 }, { hor = 530, vel = 3.3 }, { hor = 905, vel = 1.5 } }   -- horizonte y velocidad de cada tramo
function J.ponTramo(i, ya)
  J.ntramo = i; J.ttramo = 0; J.obst = {}; local e = J.ENTORNO[i]
  if ya then J.hor, J.vel = e.hor, min(1.5, e.vel) end
  if J.mision then J.guion = coroutine.create(J.mision[i].f) end
  aviso('tramo', 0, 0, i)
end
function J.entorno(dt)
  J.t = J.t+dt; J.ttramo = J.ttramo+dt; local e = J.ENTORNO[J.ntramo]
  J.hor = J.hor+(e.hor-J.hor)*(1-math.exp(-dt*.9)); local v = J.ntramo == 3 and (J.freno and 1 or J.ttramo < 2.2 and 1 or e.vel) or e.vel
  J.vel = J.vel+(v-J.vel)*(1-math.exp(-dt*1.6)); J.dist = J.dist+J.vel*300*dt
end
function J.mar() return J.hor+125 end                  -- altura del agua donde flotan los barcos
function J.suelo() return min(660, J.mar()-22) end     -- lo más bajo que puede volar un avión
function J.viva() local l = {}; for _, n in ipairs(J.naves) do if not n.caida then l[#l+1] = n end end; return l end
local function blanco(x, y)                            -- la nave en pie más cercana
  local m, q; for _, n in ipairs(J.naves) do if not n.caida then local d = (n.x-x)^2+(n.y-y)^2; if not m or d < m then m, q = d, n end end end; return q end

---------------------------------------------------------------- lo que usa el guion
function J.pon(k, x, y, o)
  local tp = J.TIPOS[k]; local v = tp.vida*(J.duo and 1.45 or 1)
  local e = { id = id(), k = k, tp = tp, x = x, y = y, ang = pi, v = 300, t = 0, vida = v, max = v, golpe = 0, tiro = rnd(.8, 2), paso = 1, pt = 0, fase = rnd(0, 6.28) }
  for a, b in pairs(o or {}) do e[a] = b end
  J.enemigos[#J.enemigos+1] = e; return e
end
-- una formación: n aviones, uno cada 'cada' segundos, con la misma ruta (lista de {segundos, giro por segundo})
function J.ola(o)
  local g = { n = o.n or 1, vivos = o.n or 1, suelta = o.suelta, todos = true }
  for i = 1, o.n or 1 do J.pend[#J.pend+1] = { t = (i-1)*(o.cada or .35), f = function()
    J.pon(o.k or 'f', o.x or 1500, (o.y or 300)+(i-1)*(o.dy or 0), { ang = o.ang or pi, v = o.v or 300, ruta = o.ruta, onda = o.onda, grupo = g, tiro = o.tiro and rnd(o.tiro*.5, o.tiro) or 1e9, cad = o.tiro, para = o.para, suelta = nil }) end } end
  return g
end
function J.obstaculo(k, x, y) J.obst[#J.obst+1] = { id = id(), k = k, x = x, y = y } end
function J.mejora(q, x, y, v) J.mejoras[#J.mejoras+1] = { id = id(), q = q, x = x, y = y, y0 = y, t = 0, v = v } end
function J.quedan() return #J.enemigos+#J.pend end

---------------------------------------------------------------- balas enemigas
local DIF = 1
local function bala(x, y, ang, v, tipo, r) J.balas[#J.balas+1] = { id = id(), x = x, y = y, vx = cos(ang)*v, vy = sin(ang)*v, r = r or (tipo == 'obus' and 11 or 8), tipo = tipo or 'bala', t = 0 } end
local function apunta(x, y) local n = blanco(x, y); return n and atan2(n.y-y, n.x-x) or pi end
local function abanico(x, y, ang, n, ancho, v, tipo) for i = 1, n do bala(x, y, ang+(n > 1 and ((i-1)/(n-1)-.5)*ancho or 0), v, tipo) end end
function J.mueveBala(b, dt)                            -- true si se ha ido
  b.t = b.t+dt; if b.tipo == 'bomba' then b.vy = b.vy+420*dt end
  b.x, b.y = b.x+b.vx*dt, b.y+b.vy*dt
  if b.y > J.mar()+6 and J.hor < 800 then if b.tipo == 'bomba' or b.tipo == 'obus' then aviso('agua', b.x, J.mar(), 1) end; return true end
  return b.x < -190 or b.x > 1480 or b.y < -170 or b.y > 890
end

---------------------------------------------------------------- premios y daños
local QUE = { 'balas', 'cohete', 'bomba', 'vida', 'escolta' }
local function suelta(q, x, y) J.mejora(q, x, y); if J.duo then J.mejora(q == 'escolta' and 'balas' or q, x+70, y+(y > 360 and -70 or 70)) end end
local function muere(e, n)
  e.muerto = true; local tp = e.tp
  if n then n.puntos = n.puntos+tp.pts; aviso('puntos', e.x, e.y-20, tp.pts) end
  aviso(tp.grande and 'granmuere' or 'muere', e.x, e.y, e.k)
  if e.k == 'm' then abanico(e.x, e.y, rnd(0, 1), 6, 2*pi*5/6, 170) end
  local g = e.grupo; if g then g.vivos = g.vivos-1; g.muertos = (g.muertos or 0)+1
    if g.muertos == g.n then if g.n > 2 and n then n.puntos = n.puntos+500; aviso('formacion', e.x, e.y-50, 500) end
      if g.suelta then suelta(g.suelta, e.x, e.y) end end end
  if e.suelta then suelta(e.suelta, e.x, e.y) end
end
local function danaJefe(d, parte, n, x, y)              -- parte: nil casco, 1..3 torreta, 'nucleo'
  local b = J.jefe; if b.muere or b.llega then return end
  if not parte and b.fase == 1 then                     -- la chapa no es inmune: lo que le das se lo lleva la torreta viva más cercana
    local m; for i, p in ipairs(b.tor) do local q = abs(b.y+J.JEFE.tor[i][2]-y); if p.vida > 0 and (not m or q < m) then m, parte = q, i end end; d = d*.5; if not parte then return end end
  if J.eco then if type(parte) == 'number' then b.tor[parte].golpe = 1 else b.golpe = parte == 'nucleo' and 1 or .25 end return end
  if type(parte) == 'number' then local p = b.tor[parte]; p.vida = p.vida-d; p.golpe = 1
    if p.vida <= 0 then aviso('granmuere', b.x+J.JEFE.tor[parte][1], b.y+J.JEFE.tor[parte][2], 'b'); if n then n.puntos = n.puntos+800; aviso('puntos', x, y, 800) end; suelta(({ 'cohete', 'vida', 'balas' })[parte], b.x-200, b.y) end
  else
    d = d*(parte == 'nucleo' and 1 or .7); b.vida = max(0, b.vida-d); b.golpe = parte == 'nucleo' and 1 or max(b.golpe, .25)
    if b.vida <= 0 and not b.muere then b.muere = 0; b.at = nil; J.balas = {}; for _, e in ipairs(J.enemigos) do muere(e) end; if n then n.puntos = n.puntos+10000 end; aviso('jefemuere', b.x, b.y) end
  end
end
local function dana(e, d, n) if e.muerto then return end; if J.eco then e.golpe = 1 return end; e.vida = e.vida-d; e.golpe = 1; if e.vida <= 0 then muere(e, n) end end
local function limpiaBalas(x, y, r, n)
  if J.eco then return end
  for i = #J.balas, 1, -1 do local b = J.balas[i]; if (b.x-x)^2+(b.y-y)^2 < r*r then aviso('borra', b.x, b.y); if n then n.puntos = n.puntos+10 end; table.remove(J.balas, i) end end end
local function parteJefe(x, y, r)                       -- qué parte del jefe toca un tiro
  local b = J.jefe; if not b or b.muere then return end; local dx, dy = x-b.x, y-b.y
  for i, p in ipairs(b.tor) do local q = J.JEFE.tor[i]; if p.vida > 0 and abs(dx-q[1]) < 52+r and abs(dy-q[2]) < 34+r then return i end end
  if b.fase > 1 and abs(dy-J.JEFE.nucleo[2]) < 62+r*.5 then if dx > -40 and dx < 120 then return 'nucleo' end; return end   -- a la altura del núcleo, el tiro lo alcanza
  if b.tor[2].vida > 0 and b.tor[1].vida <= 0 and dx < 250 and abs(dy-J.JEFE.tor[2][2]) < 42 then return end   -- camino libre hasta la torreta de atrás
  if (dx/400)^2+(dy/108)^2 < 1 and dx > -385+abs(dy)*.9 then return 'casco' end
end
local function revienta(x, y, r, d, n)
  aviso('revienta', x, y, r); limpiaBalas(x, y, r, n)
  for _, e in ipairs(J.enemigos) do if not e.muerto and abs(e.x-x) < r+e.tp.rx*.7 and abs(e.y-y) < r+e.tp.ry*.7 then dana(e, d, n) end end
  local p = parteJefe(x, y, r*.5); if p then danaJefe(d, p ~= 'casco' and p or nil, n, x, y) end
end
function J.herir(n, x, y)
  if n.caida or n.inv > 0 or n.entra or J.fin then return end
  n.vida = n.vida-1; n.golpes = n.golpes+1; n.inv = 1.7; n.cg = 0
  if n.vida > 0 then aviso('herido', n.x, n.y, n.i); return end
  n.caida, n.tc2 = true, 0; n.perdidos = n.perdidos+1; n.armas = max(1, n.armas-1); n.escolta = nil; aviso('derribado', n.x, n.y, n.i); J.rescate = 5
  if J.duo then if #J.viva() == 0 then J.fin = 'perdido'; J.tfin = 0 end
  elseif J.reservas <= 0 then J.fin = 'perdido'; J.tfin = 0 end
end
local function vuelve(n, v) n.caida = nil; n.vida = v or J.AVION[n.tipo].vida; n.x, n.y, n.inv, n.entra, n.cg = -90, 340, 3, 1, 0; aviso('vuelve', 60, 340, n.i) end
function J.sueltaPareja()                               -- la otra persona se ha ido: queda la nave 1
  if J.naves[1].caida then vuelve(J.naves[1]) end; J.naves[2] = nil; J.nave = J.naves[1]; J.remoto = nil; J.duo = false; J.reservas = 1
  for i = #J.mejoras, 1, -1 do if J.mejoras[i].q == 'rescate' then table.remove(J.mejoras, i) end end
end
local function recoge(n, m)
  local q = m.q
  if q == 'balas' then if n.armas < 4 then n.armas = n.armas+1 else n.puntos = n.puntos+500 end
  elseif q == 'cohete' then if n.cohetes < 3 then n.cohetes = n.cohetes+1 else n.puntos = n.puntos+500 end
  elseif q == 'bomba' then n.bombas = min(4, n.bombas+1)
  elseif q == 'vida' then n.vida = min(J.AVION[n.tipo].vida, n.vida+2)
  elseif q == 'escolta' then n.escolta = { x = n.x-120, y = n.y-60, vida = 4, tt = 0 }
  elseif q == 'medalla' then n.puntos = n.puntos+100; n.medallas = (n.medallas or 0)+1; aviso('medalla', m.x, m.y, n.i) return
  elseif q == 'rescate' then for _, o in ipairs(J.naves) do if o.caida then vuelve(o, 4) end end end
  aviso('mejora', m.x, m.y, q, n.i)
end

---------------------------------------------------------------- mis aviones
function J.mueveNave(n, ct)
  local a = J.AVION[n.tipo]; local dt = PASO
  n.inv = max(0, n.inv-dt)
  if n.caida then return end
  if n.entra then n.entra = n.entra-dt; n.x = n.x+(230-n.x)*.06; n.vx, n.vy = 200, 0; if n.entra <= 0 then n.entra = nil end; return end
  local vx, vy = (ct.x or 0)*a.vel, (ct.y or 0)*a.vel; local l = sqrt(vx*vx+vy*vy); if l > a.vel then vx, vy = vx*a.vel/l, vy*a.vel/l end
  if ct.dx then                                         -- arrastrando el dedo: va hacia donde se le lleva, con su velocidad máxima
    local mx, my = ct.dx-n.x, ct.dy-n.y; local d = sqrt(mx*mx+my*my); local v = min(a.vel*1.7, d*16); if d > .5 then vx, vy = mx/d*v, my/d*v else vx, vy = 0, 0 end end
  local q = ct.dx and .6 or .28; n.vx, n.vy = n.vx+(vx-n.vx)*q, n.vy+(vy-n.vy)*q
  n.x, n.y = max(55, min(1215, n.x+n.vx*dt)), max(48, min(J.suelo(), n.y+n.vy*dt))
end
local function tiro(n, x, y, vx, vy, d, tipo) if #J.tiros < 190 then J.tiros[#J.tiros+1] = { x = x, y = y, vx = vx, vy = vy, d = d, n = n, tipo = tipo, t = 0 } end end
local HILOS = {                                         -- {separación, inclinación} de cada ametralladora según el nivel
  spit = { { { -7, 0 }, { 7, 0 } }, { { -12, 0 }, { 0, 0 }, { 12, 0 } }, { { -12, 0 }, { 0, 0 }, { 12, 0 }, { -14, -.13 }, { 14, .13 } }, { { -18, 0 }, { -6, 0 }, { 6, 0 }, { 18, 0 }, { -16, -.13 }, { 16, .13 }, { -16, -.26 }, { 16, .26 } } },
  p38 = { { { -5, 0 }, { 5, 0 } }, { { -9, 0 }, { 0, 0 }, { 9, 0 } }, { { -15, 0 }, { -5, 0 }, { 5, 0 }, { 15, 0 } }, { { -20, -.03 }, { -10, 0 }, { 0, 0 }, { 10, 0 }, { 20, .03 } } } }
function J.dispara(n, fuego, carga)                     -- también la usa la consola invitada, solo para verlo
  if n.caida or n.entra then return end; local a = J.AVION[n.tipo]
  n.tt = max(0, n.tt-PASO); n.tc = max(0, n.tc-PASO)
  if carga then if n.cg < 1 then n.cg = min(1, n.cg+PASO/.95); if n.cg >= 1 then aviso('cargado', n.x, n.y, n.i) end end
  else if n.cg >= 1 and not (J.eco and n ~= J.nave) and n ~= J.remoto then J.canon(n); if J.alSoltar then J.alSoltar() end end; n.cg = 0 end   -- el de la otra consola llega por la red
  if fuego and not carga then
    if n.tt <= 0 then n.tt = a.cada; local d = n.tipo == 'p38' and 1.75 or 1
      for _, h in ipairs(HILOS[n.tipo][n.armas]) do tiro(n, n.x+56, n.y+2+h[1], cos(h[2])*1250, sin(h[2])*1250, d, 'b') end
      aviso('disparo', n.x+66, n.y+2, n.i) end
    if n.cohetes > 0 and n.tc <= 0 then n.tc = 1.15; for i = 1, n.cohetes do tiro(n, n.x-6, n.y+14, 120, (i%2 == 0 and -1 or 1)*(150+i*40), 5, 'c') end; aviso('cohete', n.x, n.y+14, n.i) end
    local e = n.escolta; if e then e.tt = e.tt-PASO; if e.tt <= 0 then e.tt = .2; tiro(n, e.x+30, e.y, 1250, 0, 1, 'b') end end
  end
  local e = n.escolta; if e then local s = n.y > 200 and -74 or 74; e.x, e.y = e.x+(n.x-72-e.x)*.1, e.y+(n.y+s-e.y)*.08 end
end
function J.canon(n)                                     -- la ráfaga cargada: la del Halcón atraviesa todo, la del Toro revienta
  if n.tipo == 'spit' then J.tiros[#J.tiros+1] = { x = n.x+70, y = n.y, vx = 820, vy = 0, d = 24, n = n, tipo = 'o', t = 0, dio = {} }
  else J.tiros[#J.tiros+1] = { x = n.x+70, y = n.y, vx = 760, vy = 0, d = 40, n = n, tipo = 'g', t = 0 } end
  aviso('canon', n.x+70, n.y, n.tipo == 'spit' and 1 or 2, n.i)
end
function J.bomba(n)
  if n.caida or n.entra or n.bombas <= 0 or J.fin or (n.tb and J.t-n.tb < 1) then return false end
  n.bombas = n.bombas-1; n.tb = J.t; n.inv = max(n.inv, 1.4); aviso('bomba', n.x+180, n.y, n.i); J.balas = {}
  for _, e in ipairs(J.enemigos) do if not e.muerto and e.x < 1420 then dana(e, 45, n) end end
  local b = J.jefe; if b and not b.muere then for i, p in ipairs(b.tor) do if p.vida > 0 then danaJefe(22, i, n, b.x, b.y) end end; if b.fase > 1 then danaJefe(45, 'nucleo', n, b.x, b.y) end end
  return true
end
function J.mueveTiros()
  for i = #J.tiros, 1, -1 do local s = J.tiros[i]; s.t = s.t+PASO; local fuera = false
    if s.tipo == 'c' then                               -- cohete: sale hacia un lado y busca al más cercano
      local m, q; for _, e in ipairs(J.enemigos) do if not e.muerto and e.x > s.x-60 and e.x < 1330 then local d = (e.x-s.x)^2+(e.y-s.y)^2; if not m or d < m then m, q = d, e end end end
      local b = J.jefe; if not q and b and not b.muere then q = { x = b.x-100, y = b.y } end
      local v = min(880, 200+s.t*1300); local a = atan2(s.vy, s.vx); local g = q and atan2(q.y-s.y, q.x-s.x) or 0; local df = (g-a+pi)%(2*pi)-pi; a = a+max(-.13, min(.13, df))*min(1, s.t*4); s.vx, s.vy = cos(a)*v, sin(a)*v; fuera = s.t > 2.6
    end
    s.x, s.y = s.x+s.vx*PASO, s.y+s.vy*PASO
    if fuera or s.x > 1450 or s.y < -130 or s.y > 860 or (s.y > J.mar()+10) then table.remove(J.tiros, i) end
  end
end
local function dentro(e, x, y, r) return ((x-e.x)/(e.tp.rx+r))^2+((y-e.y)/(e.tp.ry+r))^2 < 1 end
function J.cajas(o)                                     -- rectángulos que chocan de un obstáculo: {x0, y0, x1, y1}
  local c = J.OBST[o.k].cw/2
  if o.k == 'V' then return { { o.x-c, o.y-56, o.x+c, o.y } } elseif o.k == 'U' then return { { o.x-c, -400, o.x+c, o.y } }
  elseif o.k == 'G' then return { { o.x-c+22, o.y+14, o.x+c+22, 900 }, { o.x-80, o.y+6, o.x+30, o.y+44 } }
  elseif o.k == 'F' then return { { o.x-c, o.y+34, o.x+c, o.y+150 }, { o.x-c*.75, o.y+150, o.x+c*.75, 900 } } end
  return { { o.x-c, o.y+6, o.x+c, 900 } }
end
local function choca(o, x, y, r) for _, c in ipairs(J.cajas(o)) do if x > c[1]-r and x < c[3]+r and y > c[2]-r and y < c[4]+r then return true end end end
function J.golpes()                                 -- mis tiros contra todo lo demás
  for i = #J.tiros, 1, -1 do local s = J.tiros[i]; local fin = false
    local rx, ry = 6, 6; if s.tipo == 'o' then rx, ry = 26, 88 elseif s.tipo == 'g' then rx, ry = 26, 26 elseif s.tipo == 'c' then rx, ry = 10, 10 end
    if not J.eco and (s.tipo == 'o' or s.tipo == 'g') then for k = #J.balas, 1, -1 do local b = J.balas[k]; if abs(b.x-s.x) < rx+20 and abs(b.y-s.y) < ry+14 then aviso('borra', b.x, b.y); s.n.puntos = s.n.puntos+10; table.remove(J.balas, k) end end end
    for _, e in ipairs(J.enemigos) do if not e.muerto and e.x < 1400 then
      if s.tipo == 'o' then if not s.dio[e.id] and abs(e.x-s.x) < rx+e.tp.rx and abs(e.y-s.y) < ry+e.tp.ry then s.dio[e.id] = true; dana(e, s.d, s.n); aviso('toque', e.x, e.y) end
      elseif dentro(e, s.x, s.y, rx) then fin = true; if s.tipo == 'g' then revienta(s.x, s.y, 160, s.d, s.n) else dana(e, s.d, s.n); aviso('toque', s.x, s.y); if s.tipo == 'c' then aviso('chispazo', s.x, s.y) end end; break end end end
    if not fin and J.jefe then local p = parteJefe(s.x, s.y, s.tipo == 'o' and 60 or rx)
      if p then
        if s.tipo == 'o' then local b = J.jefe; for k = 1, 3 do local z = J.JEFE.tor[k]; if b.tor[k].vida > 0 and not s.dio[k-10] and abs(b.x+z[1]-s.x) < 60 and abs(b.y+z[2]-s.y) < 110 then s.dio[k-10] = true; danaJefe(s.d, k, s.n, s.x, s.y) end end
          if p == 'nucleo' and not s.dio.n then s.dio.n = true; danaJefe(s.d, p, s.n, s.x, s.y); aviso('chispazo', s.x, s.y) end
          if p == 'casco' and b.fase > 1 and not s.dio.c then s.dio.c = true; danaJefe(s.d, nil, s.n, s.x, s.y) end
        elseif s.tipo == 'g' then fin = true; revienta(s.x, s.y, 160, s.d, s.n)
        else fin = true; danaJefe(s.d, p ~= 'casco' and p or nil, s.n, s.x, s.y); aviso(p == 'casco' and 'rebote' or 'toque', s.x, s.y) end
      end end
    if not fin then for _, o in ipairs(J.obst) do if choca(o, s.x, s.y, 2) then fin = true; if s.tipo == 'g' then revienta(s.x, s.y, 120, s.d, s.n) else aviso('rebote', s.x, s.y) end; break end end end
    if fin then table.remove(J.tiros, i) end
  end
end
-- qué toca a una nave: 'bala' con su número, 'enemigo', 'jefe' u 'obst'
function J.toca(n)
  if n.caida or n.inv > 0 or n.entra or J.fin then return end; local r = J.AVION[n.tipo].r
  for i, b in ipairs(J.balas) do local dx = max(0, abs(b.x-n.x)-r*1.1); if dx*dx+(b.y-n.y)^2 < (b.r*.8+r*.75)^2 then return 'bala', i end end
  for i, e in ipairs(J.enemigos) do if not e.muerto and ((n.x-e.x)/(e.tp.rx*.85+26))^2+((n.y-e.y)/(e.tp.ry*.85+r*.7))^2 < 1 then return 'enemigo', i end end
  for _, o in ipairs(J.obst) do if choca(o, n.x, n.y, r*.8) or choca(o, n.x+34, n.y, r*.6) or choca(o, n.x-34, n.y, r*.6) then return 'obst' end end
  local b = J.jefe; if b and not b.muere and not b.llega and ((n.x-b.x)/415)^2+((n.y-b.y)/112)^2 < 1 then return 'jefe' end
end

---------------------------------------------------------------- enemigos
local function dispara(e, dt)
  e.tiro = e.tiro-dt; if e.tiro > 0 or e.x > 1290 or e.x < 120 then return end
  local n = blanco(e.x, e.y); if not n then return end; local k = e.k
  if k == 'f' or k == 's' then e.tiro = e.cad or 2.4; if n.x < e.x-130 then bala(e.x-44, e.y, apunta(e.x-44, e.y), 290) end
  elseif k == 'b' then e.tiro = 1.75; e.nt = (e.nt or 0)+1; if e.nt%2 == 1 then abanico(e.x-60, e.y-40, apunta(e.x-60, e.y-40), 3, .42, 270) else abanico(e.x-130, e.y+10, pi, 5, 1.3, 220) end; aviso('canonazo', e.x-60, e.y-40, 2)
  elseif k == 'l' then e.tiro = 1.9; local x, y = e.x-62, e.y-26; bala(x, y, apunta(x, y), 280); aviso('fogon', x, y)
  elseif k == 'n' then e.tiro = 1.05; e.nt = (e.nt or 0)+1; local s = e.nt%3; local x, y = e.x-160, e.y-54; if s == 0 then x = e.x+150 end
    if s == 2 then abanico(x, y, -pi*.72, 5, .9, 250) else bala(x, y, apunta(x, y), 300, 'obus') end; aviso('canonazo', x, y, 1) end
end
local function mueveEnemigos(dt)
  local mar = J.mar()
  for i = #J.enemigos, 1, -1 do local e = J.enemigos[i]; local k = e.k; e.t = e.t+dt; e.golpe = max(0, e.golpe-dt*8)
    if k == 'f' or k == 's' then
      local w = 0
      if e.ruta then local p = e.ruta[e.paso]; if p then e.pt = e.pt+dt; w = p[2]; if e.pt >= p[1] then e.pt = e.pt-p[1]; e.paso = e.paso+1 end end end
      if e.onda then w = w+e.onda*cos(e.t*2.1) end
      if k == 's' and not e.picando and e.x < (e.pica or 760) then e.picando = 0; aviso('sirena', e.x, e.y) end
      if e.picando then e.picando = e.picando+dt; local p = e.picando; w = p < .75 and -1.25 or p > 1.15 and p < 2.1 and 1.45 or 0; e.v = 300+min(1, p)*160
        if p > 1.1 and not e.bomba then e.bomba = true; J.balas[#J.balas+1] = { id = id(), x = e.x, y = e.y+16, vx = cos(e.ang)*e.v*.8, vy = sin(e.ang)*e.v*.8, r = 13, tipo = 'bomba', t = 0 }; aviso('suelta', e.x, e.y) end end
      e.w = w; e.ang = e.ang+w*dt; e.x, e.y = e.x+cos(e.ang)*e.v*dt, e.y+sin(e.ang)*e.v*dt
      if e.y > J.suelo()+10 then e.y = J.suelo()+10; if sin(e.ang) > 0 then e.ang = cos(e.ang) < 0 and pi or 0 end end
    elseif k == 'b' then e.x = e.x-(e.x > 930 and 190 or e.t > 15 and 150 or 26)*dt; e.y = e.y0 and e.y or e.y; e.y0 = e.y0 or e.y; e.y = e.y0+sin(e.t*.8)*34
    elseif k == 'l' then e.x = e.x-(e.v)*dt; e.y = mar-22+sin(e.t*2.4)*3
    elseif k == 'n' then e.x = e.x-(e.x > 950 and 170 or e.t > 24 and 130 or 14)*dt; e.y = mar-44+sin(e.t*1.3)*3
    elseif k == 'o' then e.x = e.x-J.vel*(e.v or 105)*dt; e.y0 = e.y0 or e.y; e.y = e.y0+sin(e.t*.9+e.fase)*12
    elseif k == 'm' then e.x = e.x-J.vel*(e.v)*dt; e.y0 = e.y0 or e.y; e.y = e.y0+sin(e.t*2+e.fase)*16 end
    dispara(e, dt)
    if e.muerto or e.x < -330 or e.y < -240 or e.y > 900 or (e.x > 1560 and e.t > 3) then if not e.muerto and e.grupo then e.grupo.vivos = e.grupo.vivos-1 end; table.remove(J.enemigos, i) end
  end
end

---------------------------------------------------------------- el Coloso
function J.nuevoJefe()
  local k = J.duo and 1.6 or 1
  J.jefe = { x = 1900, y = 330, vida = 800*k, max = 800*k, fase = 1, golpe = 0, t = 0, llega = true, ta = 3, na = 0, tor = {} }
  for i = 1, 3 do J.jefe.tor[i] = { vida = 90*k, max = 90*k, golpe = 0, tt = 1+i*.7, ang = i == 3 and pi*.9 or pi } end
  aviso('jefe', 1000, 330)
end
local ATAQUES = {
  barrido = { dur = 3.2, f = function(b, a, dt) a.c = a.c-dt; if a.c <= 0 then a.c = .085; local q = a.t/3.2; local an = pi+a.s*(.75-1.5*q); bala(b.x-412, b.y-4, an, 360); aviso('fogon', b.x-412, b.y-4) end end },
  bombas = { dur = 2.6, f = function(b, a, dt) a.c = a.c-dt; if a.c <= 0 then a.c = .3; J.balas[#J.balas+1] = { id = id(), x = b.x-25, y = b.y+140, vx = -rnd(180, 760), vy = -rnd(60, 260), r = 14, tipo = 'bomba', t = 0 }; aviso('suelta', b.x, b.y+140) end end },
  anillo = { dur = 2.2, f = function(b, a, dt) a.c = a.c-dt; if a.c <= 0 and a.t < 1.9 then a.c = .62; a.n = (a.n or 0)+1; local m = b.fase == 3 and 22 or 18; for i = 1, m do bala(b.x+12, b.y-2, (i+a.n*.5)/m*2*pi, 215) end; aviso('canonazo', b.x+12, b.y, 1) end end },
  cazas = { dur = 1.6, f = function(b, a) if not a.ya then a.ya = true; local s = love.math.random() < .5; J.ola{ n = J.duo and 6 or 4, x = -170, y = s and 120 or 560, dy = s and 26 or -26, ang = 0, v = 360, cada = .3, ruta = { { 2.6, 0 }, { pi/2.6, s and 2.6 or -2.6 } }, tiro = 2, suelta = b.na%2 == 0 and 'vida' or 'bomba' }; aviso('detras', 60, s and 150 or 530) end end },
  embestida = { dur = 5.2, f = function(b, a, dt)
    local yb = a.s > 0 and 215 or 480; if a.t < 1.5 then b.x = b.x+(1330-b.x)*dt*2.2; b.y = b.y+(yb-b.y)*dt*4; b.avisa = true
    elseif a.t < 2.5 then b.avisa = nil; if not a.ya then a.ya = true; aviso('rugido', b.x, b.y) end; b.x = max(330, b.x-1350*dt) else b.x = b.x+(960-b.x)*dt*1.5 end end } }
local CICLO = { { 'barrido', 'bombas', 'anillo', 'cazas' }, { 'embestida', 'anillo', 'barrido', 'bombas', 'embestida', 'cazas' } }
local function mueveJefe(dt)
  local b = J.jefe; if not b then return end; b.t = b.t+dt; b.golpe = max(0, b.golpe-dt*7)
  for _, p in ipairs(b.tor) do p.golpe = max(0, p.golpe-dt*7) end
  if b.muere then b.muere = b.muere+dt; b.x = b.x-46*dt; b.y = b.y+(18+b.muere^2*22)*dt
    b.tm = (b.tm or 0)-dt; if b.tm <= 0 and b.muere < 3.9 then b.tm = .13; aviso(love.math.random() < .25 and 'granmuere' or 'muere', b.x+rnd(-400, 400), b.y+rnd(-110, 110), 'b') end
    if b.muere > 4.2 and not J.fin then J.fin = 'ganado'; J.tfin = 0; aviso('ganado') end; return end
  if b.llega then b.x = b.x+(960-b.x)*dt*1.1; if b.x < 985 then b.llega = nil end; return end
  if not (b.at and b.at.q == 'embestida') then b.y = b.y+(345+sin(b.t*.55)*105-b.y)*dt*1.6; b.x = b.x+(960+sin(b.t*.8)*24-b.x)*dt*2 end
  local vivas = 0
  for i, p in ipairs(b.tor) do if p.vida > 0 then vivas = vivas+1; local z = J.JEFE.tor[i]; local x, y = b.x+z[1], b.y+z[2]; local q = apunta(x, y); p.ang = p.ang+((q-p.ang+pi)%(2*pi)-pi)*dt*3; p.tt = p.tt-dt
    if p.tt <= 0 and #J.viva() > 0 then p.n = (p.n or 0)+1; local mx, my = x+cos(p.ang)*58, y+sin(p.ang)*58
      if i == 1 then p.tt = p.n%4 == 0 and 1.5 or .2; bala(mx, my, p.ang, 330) elseif i == 2 then p.tt = 1.7; abanico(mx, my, p.ang, 5, .8, 250) else p.tt = 1.25; bala(mx, my, p.ang, 290, 'obus') end; aviso('fogon', mx, my) end end end
  if b.fase == 1 then if vivas == 0 then b.fase = 2; b.ta = 1.6; b.na = 0; aviso('abre', b.x+12, b.y) end return end
  if b.fase == 2 and b.vida < b.max*.4 and not b.at then b.fase = 3; b.na = 0; b.ta = .8; aviso('rugido', b.x, b.y) end
  if b.at then local a = b.at; a.t = a.t+dt; local A = ATAQUES[a.q]; A.f(b, a, dt); if a.t > A.dur then b.at = nil; b.avisa = nil; b.ta = b.fase == 3 and .7 or 1.15 end
  else b.ta = b.ta-dt; if b.ta <= 0 and #J.viva() > 0 then b.na = b.na+1; local c = CICLO[b.fase-1]; b.at = { q = c[(b.na-1)%#c+1], t = 0, c = .25, s = b.na%2 == 0 and 1 or -1 } end end
end

---------------------------------------------------------------- un paso
local function mejoras(dt)
  for i = #J.mejoras, 1, -1 do local m = J.mejoras[i]; m.t = m.t+dt
    if m.v then m.x = m.x-J.vel*m.v*dt else m.x = m.x-(m.t < .5 and 20 or 95)*dt; m.y = m.y0+sin(m.t*2.2)*26 end
    m.y = max(60, min(J.suelo(), m.y)); local r = m.q == 'medalla' and 52 or 62
    local cogida; for _, n in ipairs(J.naves) do if not n.caida and not n.entra and abs(n.x-m.x) < r+14 and abs(n.y-m.y) < r then recoge(n, m); cogida = true; break end end
    if cogida or m.x < -190 then table.remove(J.mejoras, i) end
  end
end
function J.paso(c1, c2)
  local dt = PASO; J.entorno(dt); if J.fin then J.tfin = J.tfin+dt end
  if J.guion and not J.fin then local ok, e = coroutine.resume(J.guion); if not ok then error(e) end; if coroutine.status(J.guion) == 'dead' then J.guion = nil; if J.ntramo < #J.mision then J.ponTramo(J.ntramo+1) end end end
  for i = #J.pend, 1, -1 do local p = J.pend[i]; p.t = p.t-dt; if p.t <= 0 then p.f(); table.remove(J.pend, i) end end
  for i, n in ipairs(J.naves) do local c = i == 1 and c1 or c2 or {}
    if n == J.remoto then                               -- la mueve la otra consola; aquí solo se copia
      if n.entra then J.mueveNave(n, {}) elseif c.pon then n.inv = max(0, n.inv-dt); local ax, ay = n.x, n.y; n.x, n.y = n.x+(c.pon-n.x)*.5, n.y+(c.pony-n.y)*.5; n.vx, n.vy = (n.x-ax)/dt, (n.y-ay)/dt end
    else J.mueveNave(n, J.fin and {} or c) end
    if not J.fin then J.dispara(n, c.fuego, c.carga) end
    if n.caida then n.tc2 = (n.tc2 or 0)+dt; if not J.duo and not J.fin and n.tc2 > 1.6 then J.reservas = J.reservas-1; vuelve(n) end end
  end
  if J.duo and #J.viva() == 1 and not J.fin then J.rescate = J.rescate-dt; if J.rescate <= 0 then J.rescate = 9; J.mejora('rescate', 1400, rnd(160, 460)) end end
  J.mueveTiros(); mueveEnemigos(dt); mueveJefe(dt); mejoras(dt)
  for i = #J.obst, 1, -1 do local o = J.obst[i]; o.x = o.x-J.vel*300*dt; if o.x < -680 then table.remove(J.obst, i) end end
  for i = #J.balas, 1, -1 do local b = J.balas[i]; if J.mueveBala(b, dt) then table.remove(J.balas, i) end end
  J.golpes()
  for _, n in ipairs(J.naves) do
    local e = n.escolta; if e then for i = #J.balas, 1, -1 do local b = J.balas[i]; if (b.x-e.x)^2+((b.y-e.y)*1.7)^2 < 900 then table.remove(J.balas, i); e.vida = e.vida-1; aviso('toque', e.x, e.y) end end; if e.vida <= 0 then n.escolta = nil; aviso('muere', e.x, e.y, 'f') end end
    if n ~= J.remoto then local q, i = J.toca(n); if q then if q == 'bala' then table.remove(J.balas, i) elseif q == 'enemigo' then dana(J.enemigos[i], 8, n) end; J.herir(n) end end end
end
function J.golpeRemoto(n, e, b)                         -- la invitada avisa de que algo ha tocado su nave
  if b then for i, q in ipairs(J.balas) do if q.id == b then table.remove(J.balas, i); break end end end
  if e then for _, q in ipairs(J.enemigos) do if q.id == e then dana(q, 8, n) end end end
  J.herir(n)
end
function J.total() local s = 0; for _, n in ipairs(J.naves) do s = s+n.puntos end; return s end
function J.estrellas() local g, p = 0, 0; for _, n in ipairs(J.naves) do g = g+n.golpes; p = p+n.perdidos end; local k = #J.naves; return (p == 0 and g <= 6*k) and 3 or p <= k and 2 or 1 end
function J.arsenal() local a = {}; for i, n in ipairs(J.naves) do a[i] = { armas = n.armas, cohetes = n.cohetes, bombas = max(2, n.bombas) } end; return a end
J.bala, J.rnd = bala, rnd
return J
