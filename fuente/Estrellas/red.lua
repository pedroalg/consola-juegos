-- Dobles entre dos consolas (consola.red). La anfitriona calcula la partida (juego.lua) y manda el estado 30 veces por segundo;
-- la invitada lo dibuja con 70 ms de retraso, salvo su jugador, que lo mueve ella en el acto y manda dónde está.
-- Cuando la anfitriona cambia de golpe a un jugador (lo aturden, rebota), sube p.f: la invitada se coloca donde le dicen y lo confirma.
local J = require 'juego'
local floor, min, max, abs, exp = math.floor, math.min, math.max, math.abs, math.exp
local ok, red = pcall(require, 'consola.red')
if not ok then red = nil end                          -- consola antigua u ordenador: sin red
local R = { sesion = nil, partida = 0, otra = nil, hay = red ~= nil }
local H, espera, RETRASO = {}, 0, .07

function R.listo() return red ~= nil and red.listo() == true end
function R.anfitrion() return red ~= nil and red.anfitrion() == true end
function R.motivo() if red then local si, m = red.listo(); return not si and m or nil end end
function R.nombre()
  local n = red and red.nombre(); n = type(n) == 'string' and n ~= '' and n or 'la otra consola'
  local t, k = {}, 0; for c in n:gmatch('[%z\1-\127\194-\244][\128-\191]*') do k = k + 1; if k > 16 then break end; t[k] = c end
  return table.concat(t) .. (k > 16 and '…' or '')
end
function R.envia(m) if R.listo() then red.enviar(m) end end
function R.al(t, f) H[t] = f end
local function num(v, a, b) return type(v) == 'number' and v == v and max(a, min(b, v)) or nil end
R.num = num
local function ent(v, k) return floor(v * (k or 1) + .5) end
local function lista(l, n) if type(l) ~= 'table' or #l > (n or 400) then return false end; for i = 1, #l do if not num(l[i], -1e9, 1e9) then return false end end; return true end
local function cola(s) return type(s) == 'string' and #s <= 15 and not s:find('[^nf]') and s or nil end

---------------------------------------------------------------- anfitriona
local pend = {}
function R.empieza(p) R.partida = p; pend, espera = {}, 0; R.G = { fotos = {} } end
function R.apunta(avisos)                             -- llamar tras cada paso, antes de vaciar los avisos
  for _, a in ipairs(avisos) do if not (a.t == 'impulso' and a.a == 2) and #pend < 80 then pend[#pend + 1] = { a.t, ent(a.x), ent(a.y), a.a, a.b } end end
end
local VI = { 'calma', 'avisa', 'sopla' }
local function foto()
  local n, c, e, m = {}, {}, {}, {}
  for i, p in ipairs(J.jug) do c[i] = p.cola
    for _, v in ipairs{ ent(p.x), ent(p.y), ent(p.vx), ent(p.vy), ent(p.dx, 100), ent(p.dy, 100), ent(p.imp, 100), ent(p.atur, 100), ent(p.inv, 100), ent(p.iman, 10), ent(p.botas, 10), ent(p.escudo, 10), p.puntos, p.f } do n[#n + 1] = v end end
  for _, q in ipairs(J.est) do for _, v in ipairs{ q.id, ent(q.x), ent(q.y), ent(q.cae, 100) * (q.k == 'f' and -1 or 1) - (q.k == 'f' and 1 or 0) } do e[#e + 1] = v end end
  for _, q in ipairs(J.pod) do for _, v in ipairs{ q.id, ent(q.x), ent(q.y), q.k } do m[#m + 1] = v end end
  local s, v = J.sombra, J.viento; local g = {}
  for i, q in ipairs(J.geis) do g[i] = q.est * 1000 + ent(max(0, q.t), 100) end
  local vi = v and { v.est == 'calma' and 1 or v.est == 'avisa' and 2 or 3, ent(v.a, 100) }
  return { t = 's', p = R.partida, h = ent(J.reloj, 1000), k = ent(J.t, 100), pr = ent(max(0, J.previo), 100), o = J.oro or nil, n = n, c = c, e = e, m = m,
    s = s and { ent(s.x), ent(s.y), ent(s.atur, 100), ent(max(0, s.sale), 100), #s.panza } or nil, v = vi or nil, g = #g > 0 and g or nil, f = J.fin }
end
function R.manda(dt)
  espera = espera - dt; if espera > 0 and not J.fin or not R.listo() then return end
  espera = max(0, espera + 1 / 30)
  if #pend > 0 then red.enviar{ t = 'av', p = R.partida, a = pend }; pend = {} end
  red.enviarRapido(foto())
end
H.c = function(m)                                     -- dónde está el jugador de la invitada
  local p = J.jug and J.jug[2]; if not R.anfitrion() or m.p ~= R.partida or not p or p.tipo ~= 'remoto' or not lista(m.n, 8) or #m.n ~= 8 then return end
  local n = m.n; p.rem = { x = num(n[1], 60, 1220), y = num(n[2], 60, 690), vx = num(n[3], -900, 900), vy = num(n[4], -900, 900), dx = num(n[5], -100, 100) / 100, dy = num(n[6], -100, 100) / 100, d = n[7], f = n[8] }
end

---------------------------------------------------------------- invitada
local C = 14
H.s = function(m)
  local G = R.G; if not G or R.anfitrion() or m.p ~= R.partida or not num(m.h, 0, 1e8) or not num(m.k, 0, 1e6) or not num(m.pr, 0, 1e4) then return end
  if not lista(m.n, 56) or #m.n ~= #J.jug * C or not lista(m.e, 120) or not lista(m.m, 40) or type(m.c) ~= 'table' then return end
  if m.s and not (lista(m.s, 5) and #m.s == 5) or m.v and not (lista(m.v, 2) and #m.v == 2) or m.g and not lista(m.g, 9) then return end
  for i = 1, #J.jug do if not cola(m.c[i]) then return end end
  local f = { h = m.h / 1000, m = m, e = {} }; for i = 1, #m.e - 3, 4 do f.e[m.e[i]] = { m.e[i + 1], m.e[i + 2], m.e[i + 3] } end
  local u = G.fotos[#G.fotos]; if u and f.h < u.h then return end
  G.fotos[#G.fotos + 1] = f; G.edad = 0; if #G.fotos > 12 then table.remove(G.fotos, 1) end
end
H.av = function(m)
  if not R.G or R.anfitrion() or m.p ~= R.partida or type(m.a) ~= 'table' or not J.avisos then return end
  for _, v in ipairs(m.a) do if type(v) == 'table' and type(v[1]) == 'string' and num(v[2], 0, 1) and num(v[3], 0, 1) and num(v[4], 0, 1) and num(v[5], 0, 1) then
    J.avisos[#J.avisos + 1] = { t = v[1], x = v[2], y = v[3], a = v[4], b = v[5] } end end
end
local function mez(a, b, q, salto) return abs(b - a) > (salto or 150) and b or a + (b - a) * q end
function R.sigue(dt, ct)                              -- invitada: un paso. Devuelve 'espera' si la otra no manda nada
  local G = R.G; local F = G.fotos; local u = F[#F]; if not u then G.edad = (G.edad or 0) + dt; return G.edad > 1.5 and 'espera' or nil end
  G.edad = G.edad + dt
  local meta = min(u.h + .05, u.h + G.edad - RETRASO); local antes = G.rt or meta
  if abs(meta - antes) > .4 then G.rt = meta else G.rt = max(antes, antes + dt + (meta - antes - dt) * .1) end
  local rt = G.rt; while F[2] and F[2].h <= rt do table.remove(F, 1) end
  local a, b = F[1], F[2] or F[1]; local q = b.h > a.h and max(0, min(1, (rt - a.h) / (b.h - a.h))) or 0
  local M = a.m; local n, z = M.n, b.m.n
  J.reloj, J.t, J.previo, J.oro, J.lluvia = max(0, rt), mez(M.k, b.m.k, q) / 100, mez(M.pr, b.m.pr, q) / 100, M.o == true, M.k <= J.LLUVIA * 100
  local vi = M.v; if J.viento and vi then J.viento.est, J.viento.a = VI[vi[1]] or 'calma', vi[2] / 100 end
  for i, p in ipairs(J.jug) do local o = (i - 1) * C
    p.cola, p.iman, p.botas, p.escudo, p.puntos = u.m.c[i], n[o + 10] / 10, n[o + 11] / 10, n[o + 12] / 10, n[o + 13]
    if i ~= 2 then
      p.x, p.y, p.vx, p.vy, p.dx, p.dy = mez(n[o + 1], z[o + 1], q), mez(n[o + 2], z[o + 2], q), n[o + 3], n[o + 4], n[o + 5] / 100, n[o + 6] / 100
      p.imp, p.atur, p.inv = n[o + 7] / 100, n[o + 8] / 100, n[o + 9] / 100; J.rastro(p)
    elseif J.previo <= 0 and not J.fin then
      local w = u.m.n                                                         -- lo último que se sabe de mi jugador
      if w[o + 14] ~= p.f then p.f, p.x, p.y, p.vx, p.vy, p.atur, p.imp = w[o + 14], w[o + 1], w[o + 2], w[o + 3], w[o + 4], w[o + 8] / 100, 0 end
      p.inv = w[o + 9] / 100; J.mueve(p, ct, dt)
    end end
  local E = {}; for id, e in pairs(a.e) do local s = b.e[id] or e; local c = e[3]; local f = c < 0; if f then c = -c - 1 end
    local v = G.est and G.est[id] or { id = id, k = f and 'f' or 'n', t = rt, tot = max(.45, c / 100) }; v.x, v.y, v.cae = mez(e[1], s[1], q), mez(e[2], s[2], q), c / 100; E[id] = v end
  G.est = E; J.est = {}; for _, v in pairs(E) do J.est[#J.est + 1] = v end; table.sort(J.est, function(x, y) return x.id < y.id end)
  J.pod = {}; for i = 1, #M.m - 3, 4 do if J.PODERES[M.m[i + 3]] then J.pod[#J.pod + 1] = { id = M.m[i], x = M.m[i + 1], y = M.m[i + 2], k = M.m[i + 3], t = 0 } end end
  local s, t = M.s, b.m.s; if J.sombra and s and t then local o = J.sombra; o.vx = (t[1] - s[1]) * 30; o.x, o.y, o.atur, o.sale, o.panza = mez(s[1], t[1], q), mez(s[2], t[2], q), s[3] / 100, s[4] / 100, ('n'):rep(num(s[5], 0, 15)) end
  if M.g then for i, g in ipairs(J.geis) do local v = M.g[i] or 0; g.est, g.t = min(2, floor(v / 1000)), v % 1000 / 100 end end
  if u.m.f ~= nil and not J.fin and num(u.m.f, 0, 9) then J.fin = u.m.f end
  G.esp = (G.esp or 0) - dt
  if G.esp <= 0 and R.listo() then G.esp = max(0, G.esp + 1 / 30); local p = J.jug[2]
    red.enviarRapido{ t = 'c', p = R.partida, n = { ent(p.x), ent(p.y), ent(p.vx), ent(p.vy), ent(p.dx, 100), ent(p.dy, 100), p.ndash, p.f } } end
  return G.edad > 1.5 and 'espera' or nil
end

---------------------------------------------------------------- una vez por cuadro. Avisa de 'junta' (nueva sesión) y 'corta'.
function R.mueve()
  if not red then return end
  if R.listo() then local s = red.sesion(); if s ~= R.sesion then if R.sesion and H.corta then H.corta() end; R.sesion = s; R.otra = nil; if H.junta then H.junta() end end
  elseif R.sesion then R.sesion = nil; R.otra = nil; if H.corta then H.corta() end end
  if R.sesion then for m in red.mensajes() do if type(m) == 'table' and type(m.t) == 'string' and H[m.t] and m.t ~= 'junta' and m.t ~= 'corta' then H[m.t](m) end end end
end
return R
