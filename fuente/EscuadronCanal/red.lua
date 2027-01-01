-- Dobles entre dos consolas (consola.red). La anfitriona calcula la partida (juego.lua) y la invitada la dibuja con 70 ms de
-- retraso para que todo vaya suave. Excepciones, para que la invitada responda al instante: mueve ella su avión, pinta ella los
-- disparos (los que cuentan son los de la anfitriona) y es ella quien mira si algo toca su avión.
-- Rápido (30/s): aviones, enemigos, obstáculos, jefe y premios. Seguro: balas que nacen y mueren, avisos, disparo cargado, bomba, pausa.
local J = require 'juego'
local floor, min, max, abs, pi = math.floor, math.min, math.max, math.abs, math.pi
local ok, red = pcall(require, 'consola.red')
if not ok then red = nil end                          -- consola antigua u ordenador: sin red
local R = { sesion = nil, partida = 0, otra = nil }
local H, espera, RETRASO = {}, 0, .07

function R.listo() return red ~= nil and red.listo() == true end
function R.anfitrion() return red ~= nil and red.anfitrion() == true end
function R.nombre()
  local n = red and red.nombre(); n = type(n) == 'string' and n ~= '' and n or 'la otra consola'
  local t, k = {}, 0; for c in n:gmatch('[%z\1-\127\194-\244][\128-\191]*') do k = k+1; if k > 16 then break end; t[k] = c end
  return table.concat(t)..(k > 16 and '…' or '')
end
function R.envia(m) if R.listo() then red.enviar(m) end end
function R.al(t, f) H[t] = f end
local function num(v, a, b) return type(v) == 'number' and v == v and max(a, min(b, v)) or nil end
R.num = num

---------------------------------------------------------------- números en letras: una cifra 0..56, dos 0..3248 (letras visibles y sin barra invertida)
local function c1(v) return string.char(35+max(0, min(56, floor(v+.5)))) end
local function c2(v) v = max(0, min(3248, floor(v+.5))); return string.char(35+floor(v/57), 35+v%57) end
local function d1(s, i) return s:byte(i)-35 end
local function d2(s, i) return (s:byte(i)-35)*57+s:byte(i+1)-35 end
local function ent(v, k) return floor(v*(k or 1)+.5) end

---------------------------------------------------------------- anfitriona
local AT = { 'barrido', 'bombas', 'anillo', 'cazas', 'embestida' }
local QS = { 'balas', 'cohete', 'bomba', 'vida', 'escolta', 'medalla', 'rescate' }
local TB = { 'bala', 'obus', 'bomba' }
local function indice(l, v) for i, q in ipairs(l) do if q == v then return i end end; return 0 end
local vistas, cola, fuego1 = {}, {}, false
function R.empieza(p) R.partida = p; vistas, cola, espera = {}, {}, 0; R.mando = { x = 230, y = 430 }; R.G = { rt = nil, fotos = {}, ev = {}, en = {}, ob = {}, inv = 3 } end
local NOVAN = { disparo = true, cohete = true, toque = true, rebote = true, chispazo = true, revienta = true, agua = true, cargado = true }   -- estos los hace la invitada por su cuenta
function R.apunta(avisos)                             -- llamar tras cada paso, antes de vaciar los avisos
  for _, a in ipairs(avisos) do if not NOVAN[a.t] and #cola < 200 and not (a.t == 'canon' and a.b == 2) then
    cola[#cola+1] = { a.t, ent(a.x), ent(a.y), type(a.a) == 'number' and ent(a.a) or a.a, type(a.b) == 'number' and ent(a.b) or 0 } end end
end
local function foto()
  local n = {}
  for _, q in ipairs(J.naves) do for _, v in ipairs{ ent(q.x), ent(q.y), ent(q.vy), (q.caida and 1 or 0)+(q.entra and 2 or 0)+(q.i == 1 and fuego1 and 4 or 0), ent(q.inv, 100), q.vida, q.armas, q.cohetes, q.bombas, q.puntos, ent(q.cg, 20), q.escolta and q.escolta.vida or 0, q.golpes, q.perdidos } do n[#n+1] = v end end
  local e, o = {}, {}
  for i, q in ipairs(J.enemigos) do if i > 70 then break end
    e[i] = c2(q.id)..q.k..c2((q.x+400)*1.4)..c2((q.y+300)*2.7)..c1((q.ang%(2*pi))*9)..c1(min(10, max(0, q.vida/q.max*10))+(abs(q.w or 0) > 1.6 and 20 or 0)) end
  for i, q in ipairs(J.obst) do o[i] = c2(q.id)..q.k..c2(q.x+700)..c2(q.y+100) end
  local m = {}; for _, q in ipairs(J.mejoras) do for _, v in ipairs{ q.id, indice(QS, q.q), ent(q.x), ent(q.y) } do m[#m+1] = v end end
  local j; local b = J.jefe
  if b then
    j = { ent(b.x), ent(b.y), ent(b.vida), ent(b.max), b.fase, b.muere and ent(b.muere, 100) or -1, (b.avisa and 1 or 0)+(b.llega and 2 or 0) }
    for _, p in ipairs(b.tor) do j[#j+1] = ent(max(0, p.vida)); j[#j+1] = ent(p.ang, 100) end end
  return { t = 's', p = R.partida, h = ent(J.t, 1000), f = J.fin == 'ganado' and 1 or J.fin and 2 or 0, g = J.freno and 1 or 0, n = n, e = table.concat(e), o = table.concat(o), m = m, j = j }
end
local function hechos()                               -- balas nuevas, balas quitadas y avisos desde la última vez
  local hay, b, q = {}, {}, {}
  for _, v in ipairs(J.balas) do hay[v.id] = true; if vistas[v.id] ~= v then
    vistas[v.id] = v; for _, w in ipairs{ v.id, ent(v.x), ent(v.y), ent(v.vx), ent(v.vy), v.r, indice(TB, v.tipo), ent(v.t, 100) } do b[#b+1] = w end end end
  for id, v in pairs(vistas) do if not hay[id] then vistas[id] = nil; if v.x > -180 and v.x < 1470 and v.y > -160 and v.y < min(880, J.mar()) then q[#q+1] = id end end end
  if #b == 0 and #q == 0 and #cola == 0 then return end
  local m = { t = 'ev', p = R.partida, h = ent(J.t, 1000), b = b, q = q, a = cola }; cola = {}; return m
end
function R.manda(dt, ct)                              -- anfitriona, en partida
  fuego1 = ct and ct.fuego and not ct.carga or false; espera = espera-dt; if espera > 0 or not R.listo() then return end
  espera = max(0, espera+1/30); local m = hechos(); if m then red.enviar(m) end; red.enviarRapido(foto())
end
H.c = function(m)                                     -- controles de la invitada
  if m.p == R.partida and R.mando then R.mando.x = num(m.x, 50, 1220) or R.mando.x; R.mando.y = num(m.y, 40, 670) or R.mando.y; R.mando.fuego = m.f == true; R.mando.carga = m.k == true; R.mando.llego = true end
end
H.canon = function(m) local n = R.anfitrion() and m.p == R.partida and J.naves[2]; if n and not n.caida and not n.entra and not J.fin and J.t-(n.tcan or -9) > .7 then n.tcan = J.t; J.canon(n) end end

---------------------------------------------------------------- invitada
local CAMPOS, PASO, PASOO = 14, 9, 7
local function lista(l, n) if type(l) ~= 'table' or #l > (n or 400) then return false end; for i = 1, #l do if not num(l[i], -1e9, 1e9) then return false end end; return true end
H.s = function(m)
  local G = R.G; if not G or R.anfitrion() or m.p ~= R.partida or not num(m.h, 0, 1e8) or not lista(m.n, 28) or #m.n ~= 28 or not lista(m.m) then return end
  if type(m.e) ~= 'string' or #m.e > 2000 or #m.e%PASO ~= 0 or type(m.o) ~= 'string' or #m.o > 700 or #m.o%PASOO ~= 0 then return end
  if m.j and not (lista(m.j) and #m.j == 13) then return end
  local f = { h = m.h/1000, f = m.f, g = m.g == 1, n = m.n, m = {}, j = m.j, e = {}, o = {} }
  for i = 1, #m.m-3, 4 do f.m[m.m[i]] = { m.m[i+1], m.m[i+2], m.m[i+3] } end
  for i = 1, #m.e, PASO do local s = m.e:sub(i, i+PASO-1); local k = s:sub(3, 3); if J.TIPOS[k] then local w = d1(s, 9); f.e[d2(s, 1)] = { k, d2(s, 4)/1.4-400, d2(s, 6)/2.7-300, d1(s, 8)/9, w%20/10, w >= 20 } end end
  for i = 1, #m.o, PASOO do local s = m.o:sub(i, i+PASOO-1); local k = s:sub(3, 3); if J.OBST[k] then f.o[d2(s, 1)] = { k, d2(s, 4)-700, d2(s, 6)-100 } end end
  local u = G.fotos[#G.fotos]; if u and f.h < u.h then return end
  G.fotos[#G.fotos+1] = f; G.edad = 0; if #G.fotos > 12 then table.remove(G.fotos, 1) end
end
H.ev = function(m)
  local G = R.G; if not G or R.anfitrion() or m.p ~= R.partida or not num(m.h, 0, 1e8) or not lista(m.b, 3200) or not lista(m.q) or type(m.a) ~= 'table' then return end
  G.ev[#G.ev+1] = m
end
local function aviso(v)
  if type(v) ~= 'table' or type(v[1]) ~= 'string' or not num(v[2], -9e3, 9e3) or not num(v[3], -9e3, 9e3) then return end
  local a = { t = v[1], x = v[2], y = v[3], a = v[4], b = v[5] }
  if a.t == 'muere' or a.t == 'granmuere' then if not J.TIPOS[a.a] then return end
  elseif a.t == 'mejora' then if indice(QS, a.a) == 0 then return end
  elseif type(a.a) ~= 'number' then return
  elseif a.t == 'tramo' then if not J.ENTORNO[a.a] then return end; J.ntramo = a.a; J.ttramo = 0
  elseif a.t == 'canon' then J.canon(J.naves[1]) return end
  J.avisos[#J.avisos+1] = a
end
local function mez(a, b, q, salto) return abs(b-a) > (salto or 220) and b or a+(b-a)*q end
function R.sigue(dt, ct)                              -- invitada: un paso de 1/60. Devuelve 'espera' si la otra no manda nada
  local G = R.G; local F = G.fotos; local u = F[#F]; if not u then return 'espera' end
  G.edad = G.edad+dt
  local meta = min(u.h+.05, u.h+G.edad-RETRASO); local antes = G.rt or meta
  if abs(meta-antes) > .4 then G.rt = meta else G.rt = max(antes, antes+dt+(meta-antes-dt)*.1) end
  if G.rt > u.h+.05 then G.rt = max(antes, u.h+.05) end
  local rt = G.rt; local d = max(0, rt-antes); J.freno = F[1].g; J.entorno(d); J.t = max(0, rt)
  for i = #J.balas, 1, -1 do if J.mueveBala(J.balas[i], d) then table.remove(J.balas, i) end end
  while G.ev[1] and G.ev[1].h/1000 <= rt do local m = table.remove(G.ev, 1)
    for i = 1, #m.b-7, 8 do local b = { id = m.b[i], x = m.b[i+1], y = m.b[i+2], vx = m.b[i+3], vy = m.b[i+4], r = num(m.b[i+5], 4, 30), tipo = TB[m.b[i+6]] or 'bala', t = m.b[i+7]/100 }; if not J.mueveBala(b, min(.5, rt-m.h/1000)) then J.balas[#J.balas+1] = b end end
    if #m.q > 0 then local s = {}; for _, id in ipairs(m.q) do s[id] = true end; for i = #J.balas, 1, -1 do if s[J.balas[i].id] then table.remove(J.balas, i) end end end
    for _, v in ipairs(m.a) do aviso(v) end end
  while F[2] and F[2].h <= rt do table.remove(F, 1) end
  local a, b = F[1], F[2] or F[1]; local q = b.h > a.h and max(0, min(1, (rt-a.h)/(b.h-a.h))) or 0
  local l, en = {}, {}                                  -- enemigos
  for id, e in pairs(a.e) do local s = b.e[id] or e; local o = G.en[id]
    if not o or o.k ~= e[1] then o = { id = id, k = e[1], tp = J.TIPOS[e[1]], golpe = 0, fase = id*1.7%6.28, max = 1 } end
    o.x, o.y, o.vida, o.w, o.golpe = mez(e[2], s[2], q), mez(e[3], s[3], q), e[5], e[6] and 2 or 0, max(0, o.golpe-d*8)
    local da = (s[4]-e[4]+pi)%(2*pi)-pi; o.ang = e[4]+da*q; l[#l+1] = o; en[id] = o end
  table.sort(l, function(x, y) return x.id < y.id end); J.enemigos, G.en = l, en
  J.obst = {}; for id, o in pairs(a.o) do local s = b.o[id] or o; J.obst[#J.obst+1] = { id = id, k = o[1], x = mez(o[2], s[2], q), y = o[3] } end; table.sort(J.obst, function(x, y) return x.id < y.id end)
  J.mejoras = {}; for id, m in pairs(a.m) do local s = b.m[id] or m; if QS[m[1]] then J.mejoras[#J.mejoras+1] = { id = id, q = QS[m[1]], x = mez(m[2], s[2], q), y = mez(m[3], s[3], q), t = rt } end end
  local j = a.j; if not j then J.jefe = nil else
    local s = b.j or j; local o = J.jefe or { golpe = 0, tor = { { golpe = 0 }, { golpe = 0 }, { golpe = 0 } } }; J.jefe = o
    o.x, o.y, o.vida, o.max, o.fase, o.golpe = mez(j[1], s[1], q), mez(j[2], s[2], q), j[3], max(1, j[4]), j[5], max(0, o.golpe-d*7); o.muere = j[6] >= 0 and j[6]/100 or nil; o.avisa = j[7]%2 == 1 or nil; o.llega = j[7] >= 2 or nil
    for i, p in ipairs(o.tor) do p.vida, p.ang, p.golpe = j[6+i*2], j[7+i*2]/100, max(0, p.golpe-d*7) end end
  for i, n in ipairs(J.naves) do local z = (i-1)*CAMPOS; local v = a.n   -- la otra se copia; la mía la muevo yo y solo copio lo que lleva
    local cayo = n.caida; local fl = v[z+4]; n.caida = fl%2 == 1 or nil; local entra = floor(fl/2)%2 == 1
    n.vida, n.armas, n.cohetes, n.bombas, n.puntos, n.golpes, n.perdidos = num(v[z+6], 0, 9), num(v[z+7], 1, 4), num(v[z+8], 0, 3), num(v[z+9], 0, 4), v[z+10], v[z+13], v[z+14]
    if v[z+12] > 0 then n.escolta = n.escolta or { x = v[z+1]-120, y = v[z+2]-60, tt = 0 }; n.escolta.vida = v[z+12] else n.escolta = nil end
    if n ~= J.nave then n.entra = entra and 1 or nil; n.x, n.y, n.vy, n.inv = mez(v[z+1], b.n[z+1], q, 400), mez(v[z+2], b.n[z+2], q, 400), v[z+3], v[z+5]/100; J.dispara(n, fl >= 4, false); n.cg = v[z+11]/20
    else if cayo and not n.caida then n.x, n.y, n.entra, G.inv = -90, 340, 1, 3 end
      G.inv = max(0, G.inv-dt); J.mueveNave(n, J.fin and {} or ct); n.inv = max(G.inv, v[z+5]/100); if not J.fin then J.dispara(n, ct.fuego, ct.carga) end end end
  if a.f ~= 0 and not J.fin then J.fin = a.f == 1 and 'ganado' or 'perdido'; J.tfin = 0; J.balas = {} end; if J.fin then J.tfin = J.tfin+dt end
  J.mueveTiros(); J.golpes()
  local que, i = J.toca(J.nave)
  if que then G.inv = .8; J.nave.inv = .8; J.nave.cg = 0; R.envia{ t = 'golpe', p = R.partida, b = que == 'bala' and J.balas[i].id or nil, e = que == 'enemigo' and J.enemigos[i].id or nil }; if que == 'bala' then table.remove(J.balas, i) end end
  G.esp = (G.esp or 0)-dt; if G.esp <= 0 and R.listo() then G.esp = 1/30; red.enviarRapido{ t = 'c', p = R.partida, x = ent(J.nave.x), y = ent(J.nave.y), f = ct.fuego and true or false, k = ct.carga and true or false } end
  return G.edad > 1 and 'espera' or nil
end
H.golpe = function(m)
  local n = R.anfitrion() and m.p == R.partida and J.naves[2]; if not n then return end
  J.golpeRemoto(n, num(m.e, 1, 1e5), num(m.b, 1, 1e5))
end

---------------------------------------------------------------- una vez por cuadro. Avisa de 'junta' (nueva sesión) y 'corta'.
function R.mueve()
  if not red then return end
  if R.listo() then local s = red.sesion(); if s ~= R.sesion then if R.sesion and H.corta then H.corta() end; R.sesion = s; R.otra = nil; if H.junta then H.junta() end end
  elseif R.sesion then R.sesion = nil; R.otra = nil; if H.corta then H.corta() end end
  if R.sesion then for m in red.mensajes() do if type(m) == 'table' and type(m.t) == 'string' and H[m.t] and m.t ~= 'junta' and m.t ~= 'corta' then H[m.t](m) end end end
end
return R
