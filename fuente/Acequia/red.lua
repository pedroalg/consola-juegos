-- Dos consolas (consola.red). La anfitriona calcula y manda el estado 20 veces por segundo; la invitada manda sus toques y dibuja lo que recibe.
-- El recorrido del agua no viaja: la invitada lo calcula con J.flujo() a partir de los giros y del agua de cada casilla.
local J = require 'juego'
local bien, red = pcall(require, 'consola.red'); if not bien then red = nil end
local R = { hay = red ~= nil, partida = 0, activa = false }
local H, espera = {}, 0
local floor, min, max = math.floor, math.min, math.max
function R.listo() return red ~= nil and red.listo() == true end
function R.anfitrion() return red ~= nil and red.anfitrion() == true end
function R.motivo() if red then local si, m = red.listo(); return not si and m or nil end end
function R.nombre() local n = red and red.nombre(); n = type(n) == 'string' and n ~= '' and n or 'la otra consola'
  local t = {}; for ch in n:gmatch('[%z\1-\127\194-\244][\128-\191]*') do if #t == 16 then t[17] = '…'; break end; t[#t + 1] = ch end; return table.concat(t) end
function R.envia(m) if R.listo() then red.enviar(m) end end
function R.al(t, f) H[t] = f end
local function num(v, a, b) return type(v) == 'number' and v == v and v >= a and v <= b and v or nil end
R.num = num

local pend = {}
function R.empieza(p) R.partida = p; R.activa = true; pend = {}; espera = 0 end
function R.apunta(l) for _, a in ipairs(l) do if #pend < 60 then pend[#pend + 1] = { a.t, a.c or 0, a.a or 0 } end end end
local function cuerpo()
  local r, w, h = {}, {}, {}
  for c, k in ipairs(J.cas) do r[c] = not k.rot and '.' or string.char(65 + k.rot % 4 + (k.abierta and 4 or 0) + k.topo * 8); w[2 * c - 1] = floor(J.w[2 * c - 1] * 9); w[2 * c] = floor(J.w[2 * c] * 9) end
  local ce = {}; for c, k in ipairs(J.cas) do if k.cerrojo and k.cerrojo > 0 then ce[#ce + 1] = c; ce[#ce + 1] = floor(k.cerrojo * 100) end end
  for _, q in ipairs(J.huertos) do for _, v in ipairs{ floor(q.agua * 1000), floor(q.crece * 1000), q.estado == 'vivo' and 0 or q.estado == 'seco' and 1 or 2, floor(q.sed * 100) } do h[#h + 1] = v end end
  return { t = 'e', p = R.partida, r = table.concat(r), w = table.concat(w), h = h, ce = ce, k = floor(J.t * 100), v = floor(max(0, J.previo) * 100), l = floor(J.perdida * 1000), a = J.abierta, d = J.dia, s = J.sol, u = { J.puntos[1], J.puntos[2] }, f = J.fin }
end
function R.manda(dt)
  if #pend > 0 then R.envia{ t = 'av', p = R.partida, a = pend }; pend = {} end
  espera = espera - dt; if espera <= 0 and R.listo() then espera = .05; red.enviarRapido(cuerpo()) end
end
local EST = { [0] = 'vivo', 'seco', 'cosechado' }
H.e = function(m)
  if not R.activa or R.anfitrion() or m.p ~= R.partida or not J.cas then return end
  local n = #J.cas; if type(m.r) ~= 'string' or #m.r ~= n or type(m.w) ~= 'string' or #m.w ~= 2 * n or m.w:find('%D') or type(m.h) ~= 'table' or #m.h ~= 4 * #J.huertos then return end
  for i = 1, #m.h do if not num(m.h[i], 0, 1e6) then return end end
  for c, k in ipairs(J.cas) do local b = m.r:byte(c) - 65; if k.rot and b >= 0 and b < 24 then k.rot = b % 4; k.abierta = floor(b / 4) % 2 == 1; k.topo = floor(b / 8); k.cerrojo = 0 end
    J.w[2 * c - 1], J.w[2 * c] = (m.w:byte(2 * c - 1) - 48) / 9, (m.w:byte(2 * c) - 48) / 9 end
  if type(m.ce) == 'table' then for i = 1, min(40, #m.ce), 2 do local k = J.cas[m.ce[i]]; if k and k.rot and num(m.ce[i + 1], 0, 1000) then k.cerrojo = m.ce[i + 1] / 100 end end end
  for i, q in ipairs(J.huertos) do local o = 4 * i - 4; q.agua, q.crece, q.estado, q.sed = min(1, m.h[o + 1] / 1000), min(1, m.h[o + 2] / 1000), EST[m.h[o + 3]] or 'vivo', m.h[o + 4] / 100; if q.agua >= .99 then q.lleno = true elseif q.agua < .8 then q.lleno = false end end
  J.t, J.previo, J.perdida = (num(m.k, 0, 1e7) or 0) / 100, (num(m.v, 0, 1e4) or 0) / 100, (num(m.l, 0, 1e9) or 0) / 1000
  J.abierta, J.dia, J.sol = m.a == true, m.d == true, num(m.s, 0, 2) or 0
  if type(m.u) == 'table' then J.puntos[1], J.puntos[2] = num(m.u[1], 0, 1e5) or 0, num(m.u[2], 0, 1e5) or 0 end
  J.fin = (m.f == 'gana' or m.f == 'pierde' or m.f == 0 or m.f == 1 or m.f == 2) and m.f or nil
  J.flujo()
end
H.av = function(m) if not R.activa or R.anfitrion() or m.p ~= R.partida or type(m.a) ~= 'table' then return end
  for i = 1, min(60, #m.a) do local a = m.a[i]; if type(a) == 'table' and type(a[1]) == 'string' and num(a[2], 0, #J.cas) then J.avisos[#J.avisos + 1] = { t = a[1], c = a[2], a = a[3] } end end end
H.tap = function(m) if R.activa and R.anfitrion() and m.p == R.partida and num(m.c, 1, #J.cas) and m.c % 1 == 0 then J.toca(2, m.c, m.s == -1 and -1 or 1) end end

function R.mueve()
  if not red then return end
  if not R.listo() then if R.activa and red.sesion() == R.sesion and H.corte then H.corte() end; R.vista = false; return end
  if red.sesion() ~= R.sesion or not R.vista then if R.activa and R.sesion and H.corte then H.corte() end; R.sesion = red.sesion(); R.vista = true end
  for m in red.mensajes() do if type(m) == 'table' and type(m.t) == 'string' and H[m.t] and m.t ~= 'corte' then H[m.t](m) end end
end
return R
