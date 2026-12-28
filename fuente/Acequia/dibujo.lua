-- Todo el dibujo del tablero. Borrador en gris: solo formas simples, sin imágenes.
local J = require 'juego'
local g = love.graphics
local D = { esc = 1, efectos = {}, ang = {} }
local min, max, floor, sin, cos, pi = math.min, math.max, math.floor, math.sin, math.cos, math.pi
local reloj = 0
D.COL = { { .33, .62, .95 }, { .96, .60, .26 } }          -- jugador 1 y 2
local AGUA, PLANTA = { .30, .66, .93 }, { t = { .87, .27, .22 }, l = { .52, .80, .32 }, s = { .20, .55, .27 } }
local ESTADO = { sed = { .95, .35, .25 } }

local fuentes = {}
local function letra(t) local k = max(6, floor(t * D.esc + .5)); if not fuentes[k] then fuentes[k] = g.newFont(k) end; return fuentes[k], t / k end
function D.ancho(s, t) local f, e = letra(t); return f:getWidth(s) * e end
function D.texto(s, x, y, t, al, c, a)                      -- y es el centro
  s = tostring(s); local f, e = letra(t); g.setFont(f); c = c or { .95, .95, .92 }; g.setColor(c[1], c[2], c[3], a or 1)
  local w = f:getWidth(s) * e; x = al == 'center' and x - w / 2 or al == 'right' and x - w or x; g.print(s, x, y - f:getHeight() * e / 2, 0, e, e)
end
function D.estrella(x, y, r, c) local p = {}; for i = 0, 9 do local a = -pi / 2 + i * pi / 5; local q = i % 2 == 0 and r or r * .45; p[#p + 1] = x + cos(a) * q; p[#p + 1] = y + sin(a) * q end
  g.setColor(c); for _, t in ipairs(love.math.triangulate(p)) do g.polygon('fill', t) end end
function D.cesta(x, y, r) g.setColor(.80, .60, .34); g.arc('fill', x, y, r, 0, pi); g.setLineWidth(r * .2); g.arc('line', 'open', x, y, r * .8, pi, 2 * pi); g.setColor(.62, .44, .22); g.rectangle('fill', x - r, y - r * .12, r * 2, r * .24) end
function D.gota(x, y, r, a) g.setColor(AGUA[1], AGUA[2], AGUA[3], a or 1); g.circle('fill', x, y + r * .25, r * .75); g.polygon('fill', x - r * .66, y - r * .05, x, y - r * 1.15, x + r * .66, y - r * .05) end

function D.mide()                       -- casilla y rincón del tablero, en la pantalla lógica de 1280x720
  D.s = floor(min(1200 / J.W, 590 / J.H, 104)); D.x0 = 640 - J.W * D.s / 2; D.y0 = 84 + (596 - J.H * D.s) / 2
end
function D.centro(c) local x, y = J.xy(c); return D.x0 + (x - .5) * D.s, D.y0 + (y - .5) * D.s end
function D.casilla(px, py) local x, y = floor((px - D.x0) / D.s) + 1, floor((py - D.y0) / D.s) + 1; if x >= 1 and y >= 1 and x <= J.W and y <= J.H then return (y - 1) * J.W + x end end
function D.nuevo() D.efectos = {}; D.ang = {}; D.mide() end
function D.aviso(a)
  if a.c and a.c > 0 then local x, y = D.centro(a.c)
    if a.t == 'cosecha' then D.efectos[#D.efectos + 1] = { k = 'texto', s = '+' .. J.PLANTAS[J.cas[a.c].planta].cestas, x = x, y = y, t = 0, dura = 1.4 }
    elseif a.t == 'gira' or a.t == 'compuerta' or a.t == 'fuente' or a.t == 'fuera' then D.efectos[#D.efectos + 1] = { k = 'aro', x = x, y = y, t = 0, dura = .3, c = a.a and J.modo ~= 'solo' and D.COL[a.a] or { 1, 1, 1 } }
    elseif a.t == 'fijo' or a.t == 'cerrojo' or a.t == 'ajena' then D.efectos[#D.efectos + 1] = { k = 'no', x = x, y = y, t = 0, dura = .35 } end end
end
function D.mueve(dt) reloj = reloj + dt
  for i = #D.efectos, 1, -1 do local e = D.efectos[i]; e.t = e.t + dt; if e.t > e.dura then table.remove(D.efectos, i) end end
  for c, k in ipairs(J.cas) do if k.rot then local a = D.ang[c] or k.rot; local d = (k.rot - a + 2) % 4 - 2; D.ang[c] = a + d * (1 - math.exp(-18 * dt)) end end
end

local function boca(d, s, ancho, largo, desde) -- rectángulo del centro hacia un lado (sin girar: norte = arriba)
  local w = s * ancho; desde = desde or 0; local l = s / 2 * largo
  if d == 0 then g.rectangle('fill', -w / 2, -l, w, l - desde) elseif d == 1 then g.rectangle('fill', desde, -w / 2, l - desde, w) elseif d == 2 then g.rectangle('fill', -w / 2, desde, w, l - desde) else g.rectangle('fill', -l, -w / 2, l - desde, w) end
end
local function canal(c, k, x, y, s)
  local fijo = k.fijo and k.tipo ~= 'compuerta'; local b = J.abre[k.tipo][0]
  g.setColor(fijo and .22 or .34, fijo and .22 or .33, fijo and .25 or .32); g.rectangle('fill', x - s * .47, y - s * .47, s * .94, s * .94, s * .1)
  if fijo then g.setColor(.45, .45, .5); for i = -1, 1, 2 do for q = -1, 1, 2 do g.circle('fill', x + i * s * .39, y + q * s * .39, s * .035) end end end
  g.push(); g.translate(x, y); g.rotate((D.ang[c] or k.rot) * pi / 2)
  local w1, w2 = J.w[2 * c - 1], J.w[2 * c]
  g.setColor(.62, .60, .56); for d = 0, 3 do if b[d] then boca(d, s, .46, .98) end end; g.rectangle('fill', -s * .23, -s * .23, s * .46, s * .46, s * .08)
  g.setColor(.14, .14, .15); for d = 0, 3 do if b[d] then boca(d, s, .3, .98) end end; g.rectangle('fill', -s * .15, -s * .15, s * .3, s * .3)
  g.setColor(AGUA[1], AGUA[2], AGUA[3])
  if k.tipo == 'puente' then if w2 > 0 then boca(1, s, .26, .98 * w2); boca(3, s, .26, .98 * w2) end
    g.setColor(.62, .60, .56); g.rectangle('fill', -s * .23, -s * .3, s * .46, s * .6); g.setColor(.14, .14, .15); g.rectangle('fill', -s * .15, -s * .3, s * .3, s * .6); g.setColor(AGUA[1], AGUA[2], AGUA[3])
    if w1 > 0 then boca(0, s, .26, .98 * w1); boca(2, s, .26, .98 * w1) end
  elseif w1 > 0 then for d = 0, 3 do if b[d] then boca(d, s, .26, .98 * w1) end end; g.rectangle('fill', -s * .13, -s * .13, s * .26, s * .26) end
  if k.tipo == 'compuerta' then
    g.setColor(.55, .38, .22); if k.abierta then g.rectangle('fill', -s * .36, -s * .07, s * .16, s * .14); g.rectangle('fill', s * .2, -s * .07, s * .16, s * .14) else g.setColor(.80, .42, .20); g.rectangle('fill', -s * .34, -s * .09, s * .68, s * .18, s * .04) end
  end
  g.pop()
  for z = 0, 1 do local n = 2 * c - 1 + z; if J.fl[n] and J.w[n] >= 1 then                                     -- motas que enseñan hacia dónde va el agua
    g.setColor(.85, .95, 1, .85); local f = (reloj * 1.6) % 1; local r = s * (.025 + .03 * min(1, J.fl[n] / J.nv.q))
    for d = 0, 3 do local en, sa = J.entra[n] and J.entra[n][d], J.sale[n] and J.sale[n][d]
      if en or sa then for q = 0, 1 do local p = (f + q) / 2; local l = (en and 1 - p or p) * s / 2; g.circle('fill', x + J.DX[d] * l, y + J.DY[d] * l, r) end end end end end
  if k.topo > 0 then local sube = k.topo == 1 and .5 + .12 * sin(reloj * 14) or 1
    g.setColor(.42, .29, .18); g.ellipse('fill', x, y + s * .12, s * .32 * (k.topo == 1 and .8 or 1), s * .2 * sube); g.setColor(.25, .2, .2); g.circle('fill', x, y - s * .02 * sube, s * .15 * sube + s * .03); g.setColor(.95, .7, .7); g.circle('fill', x, y + s * .02, s * .04)
    if k.topo == 1 then D.texto('!', x + s * .3, y - s * .28, s * .4, 'center', { 1, .85, .3 }) end end
  if k.cerrojo > 0 then g.setColor(1, .9, .5, .9); g.setLineWidth(s * .05); g.arc('line', 'open', x, y, s * .4, -pi / 2, -pi / 2 + 2 * pi * k.cerrojo / J.CERROJO) end
end
local function planta(t, x, y, r, p)           -- p: 0 a 1, lo crecida que está
  g.setColor(.30, .58, .28); for i = -1, 1 do g.push(); g.translate(x, y + r * .5); g.rotate(i * .6); g.ellipse('fill', 0, -r * (.35 + .35 * p), r * .16, r * (.3 + .35 * p)); g.pop() end
  local c = PLANTA[t]; g.setColor(c); local q = .4 + .6 * p
  if t == 't' then for i = -1, 1 do g.circle('fill', x + i * r * .42, y + r * (.15 + .18 * math.abs(i)), r * .27 * q) end
  elseif t == 'l' then for i = 0, 4 do local a = i * 2 * pi / 5; g.circle('fill', x + cos(a) * r * .25 * q, y + r * .2 + sin(a) * r * .2 * q, r * .3 * q) end; g.setColor(.72, .92, .52); g.circle('fill', x, y + r * .2, r * .22 * q)
  else g.ellipse('fill', x, y + r * .25, r * .62 * q, r * .42 * q); g.setColor(.62, .85, .45); g.setLineWidth(r * .07); for i = -1, 1 do g.ellipse('line', x, y + r * .25, r * .22 * q * (i + 1.3), r * .4 * q) end end
end
local function huerto(h, s)
  local x, y = D.centro(h.c); local seco = h.agua <= 0 and h.estado == 'vivo'
  local hu = h.agua; g.setColor(.52 - .22 * hu, .40 - .18 * hu, .28 - .14 * hu); g.rectangle('fill', x - s * .47, y - s * .47, s * .94, s * .94, s * .12)
  if J.modo ~= 'solo' then local c = D.COL[h.lado]; g.setColor(c[1], c[2], c[3], .9); g.setLineWidth(s * .035); g.rectangle('line', x - s * .45, y - s * .45, s * .9, s * .9, s * .1) end
  if h.estado == 'cosechado' then D.cesta(x, y + s * .05, s * .24); g.setColor(.5, .9, .45); g.setLineWidth(s * .07); g.line(x - s * .16, y - s * .22, x - s * .04, y - s * .1, x + s * .2, y - s * .36); return end
  if h.estado == 'seco' then g.setColor(.35, .27, .2); g.setLineWidth(s * .05); for i = -1, 1 do g.line(x, y + s * .25, x + i * s * .2, y - s * .15, x + i * s * .28, y - s * .05) end; return end
  planta(h.planta, x + s * .08, y - s * .02, s * .34, h.crece)
  -- agua a la izquierda, con la raya a partir de la que crece; cosecha abajo
  local bx, by, bw, bh = x - s * .41, y - s * .4, s * .13, s * .8
  g.setColor(.1, .1, .12, .85); g.rectangle('fill', bx, by, bw, bh, s * .03)
  local crece = h.agua > J.LINEA; if crece then g.setColor(AGUA) else g.setColor(.95, .62, .25) end; g.rectangle('fill', bx, by + bh * (1 - h.agua), bw, bh * h.agua, s * .03)
  g.setColor(1, 1, 1, .9); g.setLineWidth(s * .025); g.line(bx - s * .02, by + bh * (1 - J.LINEA), bx + bw + s * .03, by + bh * (1 - J.LINEA))
  g.setColor(.1, .1, .12, .85); g.rectangle('fill', x - s * .2, y + s * .32, s * .58, s * .09, s * .03); g.setColor(.55, .88, .42); g.rectangle('fill', x - s * .2, y + s * .32, s * .58 * h.crece, s * .09, s * .03)
  if h.agua < .15 then g.setColor(1, .3, .2, .55 + .45 * sin(reloj * (seco and 16 or 8))); g.setLineWidth(s * .07); g.rectangle('line', x - s * .47, y - s * .47, s * .94, s * .94, s * .12)
    if seco then D.texto(math.ceil(J.GRACIA - h.sed), x + s * .1, y - s * .08, s * .5, 'center', { 1, .95, .9 }) end end
end
local function fuente(c, s) local x, y = D.centro(c)
  g.setColor(.5, .5, .53); g.circle('fill', x, y, s * .46); g.setColor(.14, .14, .15); g.circle('fill', x, y, s * .34); g.setColor(AGUA); g.circle('fill', x, y, s * (J.abierta and .34 or .22))
  if J.abierta then g.setColor(.85, .95, 1, .8); g.setLineWidth(s * .03); for i = 0, 1 do local f = (reloj * .8 + i / 2) % 1; g.circle('line', x, y, s * .32 * f) end
  else g.setColor(1, 1, 1, .5 + .5 * sin(reloj * 5)); g.setLineWidth(s * .05); g.circle('line', x, y, s * .42); g.setColor(.80, .42, .20); g.rectangle('fill', x - s * .3, y - s * .07, s * .6, s * .14, s * .04) end
end

function D.tablero(cur)
  local s = D.s; local W, H = J.W * s, J.H * s
  g.setColor(.27, .26, .25); g.rectangle('fill', D.x0 - 8, D.y0 - 8, W + 16, H + 16, 14)
  if J.modo ~= 'solo' then local m = D.x0 + (J.cx - 1) * s; local a, b = D.COL[1], D.COL[2]
    g.setColor(a[1], a[2], a[3], .16); g.rectangle('fill', D.x0 - 8, D.y0 - 8, m - D.x0 + 8, H + 16, 14); g.setColor(b[1], b[2], b[3], .16); g.rectangle('fill', m + s, D.y0 - 8, m - D.x0 + 8, H + 16, 14); g.setColor(1, 1, 1, .07); g.rectangle('fill', m, D.y0 - 8, s, H + 16) end
  for c, k in ipairs(J.cas) do local x, y = D.centro(c)
    if J.abre[k.tipo] then canal(c, k, x, y, s) elseif k.tipo == 'fuente' then fuente(c, s) elseif k.tipo == 'huerto' then huerto(k.h, s)
    elseif k.tipo == 'roca' then g.setColor(.42, .42, .43); g.circle('fill', x, y + s * .05, s * .3); g.setColor(.5, .5, .51); g.circle('fill', x - s * .06, y - s * .03, s * .2)
    else g.setColor(1, 1, 1, .035); g.rectangle('fill', x - s * .47, y - s * .47, s * .94, s * .94, s * .1) end end
  for _, f in ipairs(J.charcos) do local x, y = D.centro(f.c); x, y = x + J.DX[f.d] * s * .5, y + J.DY[f.d] * s * .5                    -- lo que se derrama
    g.setColor(AGUA[1], AGUA[2], AGUA[3], .45); g.circle('fill', x, y, s * (.2 + .03 * sin(reloj * 9))); g.setColor(.8, .93, 1, .9)
    for i = 0, 4 do local p = (reloj * 1.7 + i * .2) % 1; local a = i * 2.4 + f.d; g.circle('fill', x + cos(a) * s * .3 * p, y + sin(a) * s * .3 * p, s * .04 * (1 - p) + 1) end end
  if J.sol == 2 then g.setColor(1, .6, .1, .13 + .04 * sin(reloj * 6)); g.rectangle('fill', D.x0 - 8, D.y0 - 8, W + 16, H + 16, 14) end
  if not J.dia then g.setColor(.1, .12, .35, .16); g.rectangle('fill', D.x0 - 8, D.y0 - 8, W + 16, H + 16, 14) end
  for _, q in ipairs(cur or {}) do local x, y = D.centro((q.y - 1) * J.W + q.x); g.setColor(q.c); g.setLineWidth(5); local r = s * (.5 + .02 * sin(reloj * 7)); g.rectangle('line', x - r, y - r, 2 * r, 2 * r, s * .12) end
  for _, e in ipairs(D.efectos) do local p = e.t / e.dura
    if e.k == 'aro' then g.setColor(e.c[1], e.c[2], e.c[3], 1 - p); g.setLineWidth(4); g.circle('line', e.x, e.y, s * (.4 + .3 * p))
    elseif e.k == 'no' then g.setColor(1, .4, .3, 1 - p); g.setLineWidth(s * .07); local r = s * .2; g.line(e.x - r, e.y - r, e.x + r, e.y + r); g.line(e.x - r, e.y + r, e.x + r, e.y - r)
    else D.texto(e.s, e.x, e.y - s * (.3 + .5 * p), s * .5, 'center', { 1, .92, .5 }, 1 - p * p) end end
end
return D
