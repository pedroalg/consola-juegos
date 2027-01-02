-- Dobles entre dos consolas (consola.red). La anfitriona calcula la partida (juego.lua) y la invitada la dibuja con 70 ms de
-- retraso para que todo vaya suave. Excepciones, para que la invitada responda al instante: mueve ella su nave, pinta ella los
-- disparos (los que cuentan son los de la anfitriona) y es ella quien mira si algo toca su nave.
-- Rápido (30/s): naves, enemigos, jefa y burbujas. Seguro: balas que nacen y mueren, avisos, pausa, niveles.
local J = require 'juego'
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local ok, red = pcall(require, 'consola.red')
if not ok then red = nil end                          -- consola antigua u ordenador: sin red
local R = { sesion = nil, partida = 0, otra = nil }
local H, espera, RETRASO = {}, 0, .07

function R.listo() return red ~= nil and red.listo() == true end
function R.anfitrion() return red ~= nil and red.anfitrion() == true end
function R.motivo() if red then local si, m = red.listo(); return not si and m or nil end end
function R.nombre()
  local n = red and red.nombre(); n = type(n) == 'string' and n ~= '' and n or 'la otra consola'
  local t, k = {}, 0; for c in n:gmatch('[%z\1-\127\194-\244][\128-\191]*') do k = k+1; if k > 16 then break end; t[k] = c end
  return table.concat(t)..(k > 16 and '…' or '')
end
function R.envia(m) if R.listo() then red.enviar(m) end end
function R.al(t, f) H[t] = f end
local function num(v, a, b) return type(v) == 'number' and v == v and max(a, min(b, v)) or nil end
R.num = num

---------------------------------------------------------------- números en letras: una cifra 0..56, dos 0..3248 (todas las letras son visibles y sin barra invertida)
local function c1(v) return string.char(35+max(0, min(56, floor(v+.5)))) end
local function c2(v) v = max(0, min(3248, floor(v+.5))); return string.char(35+floor(v/57), 35+v%57) end
local function d1(s, i) return s:byte(i)-35 end
local function d2(s, i) return (s:byte(i)-35)*57+s:byte(i+1)-35 end
local function ent(v, k) return floor(v*(k or 1)+.5) end

---------------------------------------------------------------- anfitriona
local ARMAS = { 'doble', 'laser' }
local ST = { 'quieta', 'apunta', 'baja', 'sube' }
local AT = { 'abanico', 'zarpazo', 'cria', 'espiral', 'rayo', 'cortina', 'anillo', 'embestida', 'minas', 'barrido', 'granizo', 'enjambre' }
local QS = { 'doble', 'laser', 'misil', 'escudo', 'bomba', 'vida', 'rescate' }
local TB = { 'gota', 'tinta', 'espina', 'hielo', 'aguijon', 'brasa', 'plasma' }
local function indice(l, v) for i, q in ipairs(l) do if q == v then return i end end; return 0 end
local vistas, cola, fuego1 = {}, {}, false
function R.empieza(p) R.partida = p; vistas, cola, espera = {}, {}, 0; R.mando = { x = 800, fuego = false }; R.G = { rt = nil, fotos = {}, ev = {}, en = {}, inv = 0 } end
local NOVAN = { disparo = true, laser = true, misil = true, toque = true }   -- estos los hace la invitada por su cuenta
function R.apunta(avisos)                             -- llamar tras cada paso, antes de vaciar los avisos
  for _, a in ipairs(avisos) do if not NOVAN[a.t] and #cola < 200 then
    local v = { a.t, ent(a.x), ent(a.y) }; v[4] = a.t == 'muere' and a.b or type(a.a) ~= 'table' and a.a or 0; v[5] = type(a.b) == 'number' and a.b or 0
    if type(v[4]) == 'number' then v[4] = ent(v[4], a.t == 'muerde' and 10 or 1) end; cola[#cola+1] = v end end
end
local function foto()
  local n = {}
  for _, q in ipairs(J.naves) do for _, v in ipairs{ ent(q.x), ent(q.vx), (q.escudo and 1 or 0)+(q.caida and 2 or 0)+(q.i == 1 and fuego1 and 4 or 0), ent(q.inv, 100), indice(ARMAS, q.arma), q.nivel, q.misiles, q.bombas, q.vidas, q.puntos, q.mult, q.golpes } do n[#n+1] = v end end
  local e = {}
  for i, q in ipairs(J.enemigos) do if i > 90 then break end
    e[i] = c2(q.id)..q.k..c2((q.x+200)*1.9)..c2((q.y+200)*3)..c1(((q.k == 'i' and (q.ang+math.pi)%(2*math.pi)-math.pi or q.incl or 0)+3.2)*8.5)..c1(min(27, q.esc*4)+((q.tp.rayo and q.act or not q.tp.rayo and q.st == 'pica') and 28 or 0)) end
  local m = {}; for _, q in ipairs(J.mejoras) do for _, v in ipairs{ q.id, indice(QS, q.q), ent(q.x), ent(q.y) } do m[#m+1] = v end end
  local j; local b = J.jefe
  if b then
    local a = b.at; j = { ent(b.x), ent(b.y), ent(b.vida, 10), b.fase, b.muere and ent(b.muere, 100) or -1, a and indice(AT, a.q) or 0, a and ent(a.t, 100) or 0, a and ent(a.x or -1) or -1, a and a.on and 1 or 0 }
    for _, p in ipairs(b.pinzas) do for _, v in ipairs{ ent(p.x), ent(p.y), indice(ST, p.st), ent(max(0, p.vida), 10), ent(p.dx or 0) } do j[#j+1] = v end end
  end
  return { t = 's', p = R.partida, h = ent(J.t, 1000), f = J.fin == 'ganado' and 1 or J.fin and 2 or 0, n = n, e = table.concat(e), m = m, j = j }
end
local function hechos()                               -- balas nuevas, balas quitadas y avisos desde la última vez
  local hay, b, q = {}, {}, {}
  for _, v in ipairs(J.balas) do hay[v.id] = true; if not vistas[v.id] then
    vistas[v.id] = v; for _, w in ipairs{ v.id, ent(v.x), ent(v.y), ent(v.vx), ent(v.vy), v.r, indice(TB, v.tipo), ent(v.t, 100) } do b[#b+1] = w end end end
  for id, v in pairs(vistas) do if not hay[id] then vistas[id] = nil; if v.y < J.H+25 and v.y > -55 and v.x > -25 and v.x < J.W+25 then q[#q+1] = id end end end
  if #b == 0 and #q == 0 and #cola == 0 then return end
  local m = { t = 'ev', p = R.partida, h = ent(J.t, 1000), b = b, q = q, a = cola }; cola = {}; return m
end
function R.manda(dt, ct)                              -- anfitriona, en partida
  fuego1 = ct and ct.fuego or false; espera = espera-dt; if espera > 0 or not R.listo() then return end
  espera = max(0, espera+1/30); local m = hechos(); if m then red.enviar(m) end; red.enviarRapido(foto())
end
H.c = function(m)                                     -- controles de la invitada
  if m.p == R.partida and R.mando then R.mando.x = num(m.x, 45, 1235) or R.mando.x; R.mando.fuego = m.f == true end
end

---------------------------------------------------------------- invitada
local CAMPOS, PASO = 12, 9
local function lista(l, n) if type(l) ~= 'table' or #l > (n or 400) then return false end; for i = 1, #l do if not num(l[i], -1e9, 1e9) then return false end end; return true end
H.s = function(m)
  local G = R.G; if not G or R.anfitrion() or m.p ~= R.partida or not num(m.h, 0, 1e8) or not lista(m.n, 24) or #m.n ~= 24 or not lista(m.m) or type(m.e) ~= 'string' or #m.e > 2000 or #m.e%PASO ~= 0 then return end
  if m.j and not (lista(m.j) and #m.j == 19) then return end
  local f = { h = m.h/1000, f = m.f, n = m.n, m = {}, j = m.j, e = {} }
  for i = 1, #m.m-3, 4 do f.m[m.m[i]] = { m.m[i+1], m.m[i+2], m.m[i+3] } end
  for i = 1, #m.e, PASO do local s = m.e:sub(i, i+PASO-1); local k = s:sub(3, 3)
    if J.TIPOS[k] then local w = d1(s, 9); f.e[d2(s, 1)] = { k, d2(s, 4)/1.9-200, d2(s, 6)/3-200, d1(s, 8)/8.5-3.2, (w%28)/4, w >= 28 } end end
  local u = G.fotos[#G.fotos]; if u and f.h < u.h then return end
  G.fotos[#G.fotos+1] = f; G.edad = 0; if #G.fotos > 12 then table.remove(G.fotos, 1) end
end
H.ev = function(m)
  local G = R.G; if not G or R.anfitrion() or m.p ~= R.partida or not num(m.h, 0, 1e8) or not lista(m.b, 2400) or not lista(m.q) or type(m.a) ~= 'table' then return end
  G.ev[#G.ev+1] = m
end
local function aviso(v)
  if type(v) ~= 'table' or type(v[1]) ~= 'string' or not num(v[2], -9e3, 9e3) or not num(v[3], -9e3, 9e3) then return end
  local a = { t = v[1], x = v[2], y = v[3], a = v[4], b = v[5] }
  if a.t == 'muerde' then local r = num(a.b, 1, 80); if r and num(a.a, 0, 1e5) then J.muerde(a.x, a.y, a.a/10, r) end; return end
  if a.t == 'muere' then a.a = J.TIPOS[a.a]; if not a.a then return end
  elseif a.t == 'mejora' then if indice(QS, a.a) == 0 then return end
  elseif type(a.a) ~= 'number' then return end
  J.avisos[#J.avisos+1] = a
end
local function mez(a, b, q, salto) return abs(b-a) > (salto or 220) and b or a+(b-a)*q end
function R.sigue(dt, ct)                              -- invitada: un paso de 1/60. Devuelve 'espera' si la otra no manda nada
  local G = R.G; local F = G.fotos; local u = F[#F]; if not u then return 'espera' end
  G.edad = G.edad+dt
  local meta = min(u.h+.05, u.h+G.edad-RETRASO); local antes = G.rt or meta
  if abs(meta-antes) > .4 then G.rt = meta else G.rt = max(antes, antes+dt+(meta-antes-dt)*.1) end
  if G.rt > u.h+.05 then G.rt = max(antes, u.h+.05) end
  local rt = G.rt; local d = max(0, rt-antes); J.t = max(0, rt)
  -- balas y avisos, cada uno a su hora
  for i = #J.balas, 1, -1 do if J.mueveBala(J.balas[i], d) then table.remove(J.balas, i) end end
  while G.ev[1] and G.ev[1].h/1000 <= rt do local m = table.remove(G.ev, 1)
    for i = 1, #m.b-7, 8 do local b = { id = m.b[i], x = m.b[i+1], y = m.b[i+2], vx = m.b[i+3], vy = m.b[i+4], r = num(m.b[i+5], 4, 30), tipo = TB[m.b[i+6]] or 'gota', t = m.b[i+7]/100 }; J.mueveBala(b, min(.5, rt-m.h/1000)); J.balas[#J.balas+1] = b end
    if #m.q > 0 then local s = {}; for _, id in ipairs(m.q) do s[id] = true end; for i = #J.balas, 1, -1 do if s[J.balas[i].id] then table.remove(J.balas, i) end end end
    for _, v in ipairs(m.a) do aviso(v) end end
  while F[2] and F[2].h <= rt do table.remove(F, 1) end
  local a, b = F[1], F[2] or F[1]; local q = b.h > a.h and max(0, min(1, (rt-a.h)/(b.h-a.h))) or 0
  -- criaturas
  local l = {}
  for id, e in pairs(a.e) do local s = b.e[id] or e; local o = G.en[id]
    if not o or o.k ~= e[1] then o = { id = id, k = e[1], tp = J.TIPOS[e[1]], golpe = 0, fase = id*1.7%6.28, x = e[2], escMax = max(3, e[5]) } end
    o.x, o.y, o.incl, o.ang = mez(e[2], s[2], q), mez(e[3], s[3], q), mez(e[4], s[4], q, 2), mez(e[4], s[4], q, 2); o.esc = e[5]; o.escMax = max(o.escMax, o.esc); o.act = e[6]; o.st = e[6] and not o.tp.rayo and 'pica' or 'forma'; o.golpe = max(0, o.golpe-d*7)
    l[#l+1] = o end
  J.enemigos = {}; G.en = {}; for i = 1, #l do J.enemigos[i] = l[i]; G.en[l[i].id] = l[i] end
  -- burbujas y jefa
  J.mejoras = {}; for id, m in pairs(a.m) do local s = b.m[id] or m; if QS[m[1]] then J.mejoras[#J.mejoras+1] = { id = id, q = QS[m[1]], x = mez(m[2], s[2], q), y = mez(m[3], s[3], q), t = rt } end end
  local j = a.j; if not j then J.jefe = nil else
    local s = b.j or j; local o = J.jefe or { golpe = 0, max = J.vidaJefe(), pinzas = { { s = -1, golpe = 0 }, { s = 1, golpe = 0 } } }; J.jefe = o
    o.x, o.y, o.vida, o.fase, o.golpe = mez(j[1], s[1], q), mez(j[2], s[2], q), j[3]/10, j[4], max(0, o.golpe-d*8); o.muere = j[5] >= 0 and j[5]/100 or nil
    o.at = AT[j[6]] and { q = AT[j[6]], t = j[7]/100, x = j[8] >= 0 and mez(j[8], s[8], q) or nil, on = j[9] == 1 } or nil; if o.at and o.at.on and not o.at.x then o.at.on = false end
    for i, p in ipairs(o.pinzas) do local z = 5+i*5; p.x, p.y, p.st, p.vida, p.dx, p.golpe = mez(j[z], s[z], q, 400), mez(j[z+1], s[z+1], q, 400), ST[j[z+2]] or 'quieta', j[z+3]/10, j[z+4], max(0, p.golpe-d*8) end end
  -- naves: la otra se copia; la mía la muevo yo y solo copio lo que lleva
  for i, n in ipairs(J.naves) do local z = (i-1)*CAMPOS; local v = a.n
    local cayo = n.caida; local fl = v[z+3]; n.escudo = fl%2 == 1; n.caida = floor(fl/2)%2 == 1; n.arma = ARMAS[v[z+5]] or 'doble'; n.nivel = num(v[z+6], 1, 5); n.misiles, n.bombas = num(v[z+7], 0, 2), num(v[z+8], 0, 3); n.vidas, n.puntos, n.mult, n.golpes = num(v[z+9], 0, 5), v[z+10], v[z+11], v[z+12]
    if n ~= J.nave then n.x, n.vx, n.inv = mez(v[z+1], b.n[z+1], q, 400), v[z+2], v[z+4]/100; if not n.caida then J.dispara(n, fl >= 4) end
    else if cayo and not n.caida then G.inv = 0 end; n.inv = max(G.inv, v[z+4]/100); G.inv = max(0, G.inv-dt); J.mueveNave(n, ct) end end
  if a.f ~= 0 and not J.fin then J.fin = a.f == 1 and 'ganado' or 'perdido'; J.tfin = 0; J.balas = {} end; if J.fin then J.tfin = J.tfin+dt end
  J.mueveTiros()
  local que, i = J.toca(J.nave)
  if que then G.inv = .8; J.nave.inv = .8; R.envia{ t = 'golpe', p = R.partida, b = que == 'bala' and J.balas[i].id or nil, e = que == 'enemigo' and J.enemigos[i].id or nil }; if que == 'bala' then table.remove(J.balas, i) end end
  G.esp = (G.esp or 0)-dt; if G.esp <= 0 and R.listo() then G.esp = 1/30; red.enviarRapido{ t = 'c', p = R.partida, x = ent(J.nave.x), f = ct.fuego and true or false } end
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
