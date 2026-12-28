-- Todo el dibujo del tablero. Las imágenes (img/) las crea ../Acequia-herramientas/imagenes.py.
local J = require 'juego'
local g = love.graphics
local D = { esc = 1, efectos = {}, ang = {} }
local min, max, floor, sin, cos, pi = math.min, math.max, math.floor, math.sin, math.cos, math.pi
local reloj = 0
D.COL = { { .33, .62, .95 }, { .96, .60, .26 } }          -- jugador 1 y 2
local AGUA = { .30, .72, .93 }

local fuentes = {}
-- en píxeles de verdad: LÖVE redondea el hueco entre letras a unidades enteras, y en letra pequeña salen descolocadas
local function letra(t) local k = max(6, floor(t * D.esc * g.getDPIScale() + .5)); if not fuentes[k] then fuentes[k] = g.newFont('font/baloo2-bold.ttf', k, 'normal', 1) end; return fuentes[k], t / k end
function D.ancho(s, t) local f, e = letra(t); return f:getWidth(s) * e end
function D.texto(s, x, y, t, al, c, a)                      -- y es el centro
  s = tostring(s); local f, e = letra(t); g.setFont(f); c = c or { .95, .95, .92 }; g.setColor(c[1], c[2], c[3], a or 1)
  local w = f:getWidth(s) * e; x = al == 'center' and x - w / 2 or al == 'right' and x - w or x; y = y - f:getHeight() * e / 2 + t * .04
  g.setColor(.1, .05, 0, .6 * (a or 1)); g.print(s, x + t * .045, y + t * .07, 0, e, e); g.setColor(c[1], c[2], c[3], a or 1); g.print(s, x, y, 0, e, e)
end

function D.parrafo(s, x, y, w, t, c, a, al)       -- texto en varias líneas; y es el borde de arriba; devuelve el alto
  local f, e = letra(t); g.setFont(f); c = c or { .95, .95, .92 }; local _, l = f:getWrap(s, w / e)
  g.setColor(.1, .05, 0, .6 * (a or 1)); g.printf(s, x + t * .045, y + t * .07, w / e, al or 'center', 0, e); g.setColor(c[1], c[2], c[3], a or 1); g.printf(s, x, y, w / e, al or 'center', 0, e)
  return #l * f:getHeight() * e
end
function D.rotulo(s, x, y, t)                   -- título con reborde
  local f, e = letra(t); g.setFont(f); y = y - f:getHeight() * e / 2; g.setColor(.09, .27, .36); for i = 0, 15 do local a = i * pi / 8; g.print(s, x + cos(a) * t * .07, y + sin(a) * t * .07, 0, e, e) end
  g.print(s, x, y + t * .13, 0, e, e); g.setColor(1, .97, .86); g.print(s, x, y, 0, e, e)
end
-- El tablero va en puntos de pantalla y ocupa el rectángulo que le dé main.lua. Si cabe mejor de pie, se ve girado un cuarto de
-- vuelta a la derecha (D.v = 1): las reglas no se enteran, solo cambian aquí la posición de las casillas y los lados.
D.v = 0
function D.cabe(w, h, tope)              -- lado de casilla que cabe en w x h, y si conviene girarlo
  local a = min(w / (J.W + .3), h / (J.H + .3), tope); local b = min(w / (J.H + .3), h / (J.W + .3), tope); if b > a * 1.02 then return b, 1 end; return a, 0
end
function D.mide(x, y, w, h, tope)
  D.s, D.v = D.cabe(w, h, tope); D.s = floor(D.s * 2) / 2; D.W, D.H = J.W, J.H; if D.v == 1 then D.W, D.H = J.H, J.W end
  D.x0, D.y0 = floor(x + (w - D.W * D.s) / 2), floor(y + (h - D.H * D.s) / 2)
end
local function sitio(c) local x, y = J.xy(c); if D.v == 1 then return J.H + 1 - y, x end; return x, y end      -- columna y fila en pantalla
local function hacia(d) d = (d + D.v) % 4; return J.DX[d], J.DY[d] end
function D.centro(c) local x, y = sitio(c); return D.x0 + (x - .5) * D.s, D.y0 + (y - .5) * D.s end
function D.casilla(px, py) local x, y = floor((px - D.x0) / D.s) + 1, floor((py - D.y0) / D.s) + 1; if x >= 1 and y >= 1 and x <= D.W and y <= D.H then if D.v == 1 then x, y = y, J.H + 1 - x end; return (y - 1) * J.W + x end end
function D.mando(dx, dy) if D.v == 1 then return dy, -dx end; return dx, dy end       -- de flechas de pantalla a tablero
function D.nuevo() D.efectos = {}; D.ang = {} end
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

local img, fila = {}, {}
local sombreador, malla
-- El agua es una textura continua que se mueve por debajo de todos los canales; cada casilla solo pone la forma y la sombra.
local AGUA_GL = [[
  extern Image olas; extern vec2 capa1; extern vec2 capa2;
  vec4 effect(vec4 c, Image forma, vec2 uv, vec2 px) {
    vec4 f = Texel(forma, uv);
    vec3 a = Texel(olas, capa1 + uv * 0.42).rgb; vec3 b = Texel(olas, capa2 + uv * 0.55).rgb;
    vec3 k = mix(a, b, 0.5) * 1.02 + max(a.g + b.g - 1.45, 0.0) * 0.5;
    return vec4(k * f.r, f.a) * c;
  }]]
function D.carga()
  for _, n in ipairs(love.filesystem.getDirectoryItems('img')) do local k = n:match('^(.+)%.%a+$'); if k then img[k] = g.newImage('img/' .. n, { mipmaps = true }); img[k]:setFilter('linear', 'linear') end end
  img.agua:setWrap('mirroredrepeat', 'mirroredrepeat'); img.tierra:setWrap('mirroredrepeat', 'mirroredrepeat')
  local ok, s = pcall(g.newShader, AGUA_GL); if ok then sombreador = s; s:send('olas', img.agua); end
  local w, h = img.tablon:getDimensions(); local q = 30
  for y = 0, 2 do for x = 0, 2 do fila[#fila + 1] = g.newQuad(x == 0 and 0 or x == 1 and q or w - q, y == 0 and 0 or y == 1 and q or h - q, x == 1 and w - 2 * q or q, y == 1 and h - 2 * q or q, w, h) end end
end
function D.pon(n, x, y, tam, giro, a, c)        -- imagen centrada; tam es el lado mayor
  local i = img[n]; local w, h = i:getDimensions(); local e = tam / max(w, h); c = c or 1
  if type(c) == 'table' then g.setColor(c[1], c[2], c[3], a or 1) else g.setColor(c, c, c, a or 1) end; g.draw(i, x, y, giro or 0, e, e, w / 2, h / 2)
end
function D.tabla(x, y, w, h, c, a)               -- tablón de madera con las esquinas sin estirar
  c = c or { 1, 1, 1 }; g.setColor(0, 0, 0, .3 * (a or 1)); g.rectangle('fill', x + 3, y + 5, w, h, 14); g.setColor(c[1], c[2], c[3], a or 1)
  local iw, ih = img.tablon:getDimensions(); local q = min(16, h / 2 - 1); local e = q / 30
  for k, z in ipairs(fila) do local i, j = (k - 1) % 3, floor((k - 1) / 3)
    g.draw(img.tablon, z, i == 0 and x or i == 1 and x + q or x + w - q, j == 0 and y or j == 1 and y + q or y + h - q, 0, i == 1 and (w - 2 * q) / (iw - 60) or e, j == 1 and (h - 2 * q) / (ih - 60) or e) end
end
function D.fondo(n, x, y, w, h, c)              -- llena el rectángulo sin deformar
  local i = img[n]; local iw, ih = i:getDimensions(); local e = max(w / iw, h / ih); c = c or 1; g.setColor(c, c, c); g.draw(i, x + w / 2, y + h / 2, 0, e, e, iw / 2, ih / 2)
end
function D.estrella(x, y, r, on, a) D.pon(on and 'estrella' or 'estrella0', x, y, r * 2.2, 0, a) end
function D.cesta(x, y, r) D.pon('cesta_t', x, y, r * 2.3) end
function D.gota(x, y, r) D.pon('gota', x, y, r * 2.4) end

local function nombre(k) local t = k.tipo == 'compuerta' and 'recta' or k.tipo == 'puente' and 'cruz' or k.tipo; return t .. ((k.rot + D.v) % (t == 'recta' and 2 or t == 'cruz' and 1 or 4)) end
local function resto(c, k) return ((D.ang[c] or k.rot) - k.rot) * pi / 2 end       -- lo que le falta por girar
local function canal(c, k, x, y, s)
  local n, r = nombre(k), resto(c, k); local e = s / 300
  g.setColor(1, 1, 1); g.draw(img[n .. (k.fijo and k.tipo ~= 'compuerta' and 'f' or '')], x, y, r, e, e, 150, 150)
end
local function corriente(c, k, x, y, s)
  local w = max(J.w[2 * c - 1], J.w[2 * c]); if w <= 0 then return end; local cx, cy = sitio(c); local e = s / 300
  if sombreador then -- módulo 2, lo que tarda en repetirse la textura: en el iPhone la precisión es poca
    sombreador:send('capa1', { (cx * .42 + reloj * .021) % 2, (cy * .42 + reloj * .034) % 2 }); sombreador:send('capa2', { (cx * .55 - reloj * .029) % 2, (cy * .55 + reloj * .017) % 2 }); g.setColor(1, 1, 1, w) else g.setColor(.3, .75, .85, w) end
  g.draw(img['a_' .. nombre(k)], x, y, resto(c, k), e, e, 150, 150)
end
local function encima(c, k, x, y, s)
  for z = 0, 1 do local n = 2 * c - 1 + z; if J.fl[n] and J.w[n] >= 1 then                                     -- espuma que enseña hacia dónde va el agua
    local f = (reloj * 1.5) % 1; local r = s * (.028 + .03 * min(1, J.fl[n] / J.nv.q))
    for d = 0, 3 do local en, sa = J.entra[n] and J.entra[n][d], J.sale[n] and J.sale[n][d]
      if en or sa then for q = 0, 1 do local p = (f + q) / 2; local l = (en and 1 - p or p) * s / 2; local hx, hy = hacia(d); local px, py = x + hx * l, y + hy * l; local fx, fy = hx * (en and -1 or 1) * r, hy * (en and -1 or 1) * r
          g.setLineWidth(s * .022); g.setColor(1, 1, 1, .62); g.line(px - fx - fy * 1.3, py - fy + fx * 1.3, px, py, px - fx + fy * 1.3, py - fy - fx * 1.3) end end end end end
  if k.tipo == 'compuerta' then local r = ((D.ang[c] or k.rot) + D.v) * pi / 2; local i = img.compuerta; local w, h = i:getDimensions(); local e = s * .72 / w
    g.setColor(0, 0, 0, .3); if not k.abierta then g.draw(i, x + s * .02, y + s * .035, r, e, e * 1.15, w / 2, h / 2) end; g.setColor(1, 1, 1)
    if k.abierta then D.punta = D.punta or { g.newQuad(0, 0, w * .23, h, w, h), g.newQuad(w * .77, 0, w * .23, h, w, h) }; g.draw(i, D.punta[1], x, y, r, e, e * 1.15, w / 2, h / 2); g.draw(i, D.punta[2], x, y, r, e, e * 1.15, -w * .27, h / 2)
    else g.draw(i, x, y, r, e, e * 1.15, w / 2, h / 2) end end
  if k.topo == 1 then D.pon('topo1', x, y + s * .06, s * (.72 + .05 * sin(reloj * 14))); g.setColor(.85, .2, .15); g.circle('fill', x + s * .3, y - s * .28, s * .17); D.texto('!', x + s * .3, y - s * .27, s * .32, 'center')
  elseif k.topo == 2 then D.pon('topo2', x, y - s * .04 + s * .015 * sin(reloj * 5), s * .98) end
  if k.cerrojo > 0 then g.setColor(.2, .1, 0, .6); g.setLineWidth(s * .09); g.circle('line', x, y, s * .4); g.setColor(1, .85, .35); g.setLineWidth(s * .055); g.arc('line', 'open', x, y, s * .4, -pi / 2, -pi / 2 + 2 * pi * k.cerrojo / J.CERROJO) end
end
local function huerto(h, s)
  local x, y = D.centro(h.c); local seco = h.agua <= 0 and h.estado == 'vivo'
  local v = 1 - .36 * h.agua; if h.estado == 'cosechado' then v = .75 end; g.setColor(v, v * .97, v * .94); g.draw(img.bancal, x, y, 0, s / 300, s / 300, 150, 150)
  if J.modo ~= 'solo' then local c = D.COL[h.lado]; g.setColor(c); g.setLineWidth(s * .045); g.rectangle('line', x - s * .455, y - s * .455, s * .91, s * .91, s * .12) end
  if h.estado == 'cosechado' then D.pon('cesta_' .. h.planta, x, y, s * .74); g.setColor(.1, .3, .08); g.circle('fill', x + s * .27, y - s * .27, s * .17); g.setColor(.45, .85, .35); g.circle('fill', x + s * .27, y - s * .27, s * .145)
    g.setColor(1, 1, 1); g.setLineWidth(s * .045); g.line(x + s * .2, y - s * .27, x + s * .255, y - s * .21, x + s * .345, y - s * .34); return end
  if h.estado == 'seco' then D.pon('seca', x, y, s * .74); return end
  local e = h.crece < .25 and 1 or h.crece < .55 and 2 or h.crece < .85 and 3 or 4; local tam = ({ .46, .6, .68, .76 })[e]
  local sed = max(0, .25 - h.agua) * 2; D.pon(h.planta .. e, x + s * .06, y - s * .05 + s * .006 * sin(reloj * 2 + h.c), s * tam, .03 * sin(reloj * 1.6 + h.c * 2), 1, { 1, 1 - sed * .3, 1 - sed * .9 })
  -- agua a la izquierda, con la raya a partir de la que crece; cosecha abajo
  local bx, by, bw, bh = x - s * .41, y - s * .39, s * .13, s * .78
  g.setColor(.12, .07, .04, .9); g.rectangle('fill', bx - s * .015, by - s * .015, bw + s * .03, bh + s * .03, s * .04)
  local crece = h.agua > J.LINEA; if crece then g.setColor(AGUA) else g.setColor(.98, .62, .2) end; g.rectangle('fill', bx, by + bh * (1 - h.agua), bw, bh * h.agua, s * .025)
  g.setColor(1, 1, 1); g.setLineWidth(s * .03); g.line(bx - s * .025, by + bh * (1 - J.LINEA), bx + bw + s * .035, by + bh * (1 - J.LINEA))
  g.setColor(.12, .07, .04, .9); g.rectangle('fill', x - s * .22, y + s * .305, s * .62, s * .11, s * .04); if h.crece > .02 then g.setColor(.56, .9, .36); g.rectangle('fill', x - s * .205, y + s * .32, s * .59 * h.crece, s * .08, s * .025) end
  if h.agua < .15 then g.setColor(1, .25, .12, .6 + .4 * sin(reloj * (seco and 16 or 8))); g.setLineWidth(s * .07); g.rectangle('line', x - s * .455, y - s * .455, s * .91, s * .91, s * .12)
    if seco then g.setColor(.75, .12, .05, .85); g.circle('fill', x + s * .06, y - s * .08, s * .26); D.texto(math.ceil(J.GRACIA - h.sed), x + s * .06, y - s * .06, s * .42, 'center') end end
end
local function fuente(c, s) local x, y = D.centro(c)
  g.setColor(0, 0, 0, .28); g.circle('fill', x + s * .03, y + s * .05, s * .48); D.pon(J.abierta and 'fuente1' or 'fuente0', x, y, s * .98)
  if J.abierta then g.setLineWidth(s * .025); for i = 0, 1 do local f = (reloj * .7 + i / 2) % 1; g.setColor(1, 1, 1, .7 * (1 - f)); g.circle('line', x, y, s * .32 * f) end
  else g.setColor(1, .92, .5, .45 + .45 * sin(reloj * 5)); g.setLineWidth(s * .05); g.circle('line', x, y, s * .5) end
end
local ADORNO = { 'amapolas', 'lavanda', 'amapolas', 'olivo', 'naranjo' }
local function suelo(x, y, w, h)                 -- tierra seguida bajo todo el tablero
  if not malla or malla.w ~= w or malla.h ~= h then local e = .3 / D.s; malla = { w = w, h = h, m = g.newMesh({ { 0, 0, 0, 0 }, { w, 0, w * e, 0 }, { w, h, w * e, h * e }, { 0, h, 0, h * e } }, 'fan', 'static') }; malla.m:setTexture(img.tierra) end
  g.setColor(1, 1, 1); g.draw(malla.m, x, y)
end

function D.tablero(cur)
  local s = D.s; local W, H = D.W * s, D.H * s; local m = floor(s * .11 + 2)
  g.setColor(0, 0, 0, .35); g.rectangle('fill', D.x0 - m * .6, D.y0 - m * .3, W + m * 1.8, H + m * 1.8, 12); D.tabla(D.x0 - m, D.y0 - m, W + 2 * m, H + 2 * m, { .62, .5, .42 }); suelo(D.x0, D.y0, W, H)
  if J.modo ~= 'solo' then local n = (J.cx - 1) * s       -- mitad de cada uno: a los lados, o arriba y abajo si está girado
    local function franja(a, l) if D.v == 1 then g.rectangle('fill', D.x0, D.y0 + a, W, l) else g.rectangle('fill', D.x0 + a, D.y0, l, H) end end
    g.setColor(.12, .4, 1, .24); franja(0, n); g.setColor(1, .42, .05, .2); franja(n + s, n); g.setColor(1, 1, .85, .16); franja(n, s) end
  g.setColor(.35, .2, .05, .13); g.setLineWidth(1.5); for x = 1, D.W - 1 do g.line(D.x0 + x * s, D.y0, D.x0 + x * s, D.y0 + H) end; for y = 1, D.H - 1 do g.line(D.x0, D.y0 + y * s, D.x0 + W, D.y0 + y * s) end
  for c, k in ipairs(J.cas) do if J.abre[k.tipo] then local x, y = D.centro(c); canal(c, k, x, y, s) end end
  if sombreador then g.setShader(sombreador) end
  for c, k in ipairs(J.cas) do if J.abre[k.tipo] then local x, y = D.centro(c); corriente(c, k, x, y, s) end end
  g.setShader()
  for c, k in ipairs(J.cas) do local x, y = D.centro(c)
    if J.abre[k.tipo] then encima(c, k, x, y, s) elseif k.tipo == 'fuente' then fuente(c, s) elseif k.tipo == 'huerto' then huerto(k.h, s)
    elseif k.tipo == 'roca' then g.setColor(0, 0, 0, .22); g.ellipse('fill', x + s * .05, y + s * .24, s * .4, s * .16); D.pon(c % 3 == 0 and 'roca2' or 'roca1', x, y, s * .84)
    else local v = (c * 7919 + J.W * 31) % 97; if v < 22 then local a = ADORNO[v % 5 + 1]; g.setColor(0, 0, 0, .2); g.ellipse('fill', x + s * .04, y + s * .25, s * .28, s * .1); D.pon(a, x, y - s * .03, s * (v % 5 > 2 and .82 or .56)) end end end
  for _, f in ipairs(J.charcos) do local x, y = D.centro(f.c); local hx, hy = hacia(f.d); x, y = x + hx * s * .5, y + hy * s * .5                    -- lo que se derrama
    g.setColor(AGUA[1], AGUA[2], AGUA[3], .45); g.circle('fill', x, y, s * (.2 + .03 * sin(reloj * 9))); g.setColor(.8, .93, 1, .9)
    for i = 0, 4 do local p = (reloj * 1.7 + i * .2) % 1; local a = i * 2.4 + f.d; g.circle('fill', x + cos(a) * s * .3 * p, y + sin(a) * s * .3 * p, s * .04 * (1 - p) + 1) end end
  if J.sol == 2 then g.setColor(1, .6, .1, .13 + .04 * sin(reloj * 6)); g.rectangle('fill', D.x0, D.y0, W, H) end
  if not J.dia then g.setColor(.08, .12, .42, .2); g.rectangle('fill', D.x0, D.y0, W, H) end
  for _, q in ipairs(cur or {}) do local x, y = D.centro((q.y - 1) * J.W + q.x); g.setColor(q.c); g.setLineWidth(s * .055); local r = s * (.5 + .02 * sin(reloj * 7)); g.rectangle('line', x - r, y - r, 2 * r, 2 * r, s * .12) end
  for _, e in ipairs(D.efectos) do local p = e.t / e.dura
    if e.k == 'aro' then g.setColor(e.c[1], e.c[2], e.c[3], 1 - p); g.setLineWidth(4); g.circle('line', e.x, e.y, s * (.4 + .3 * p))
    elseif e.k == 'no' then g.setColor(1, .4, .3, 1 - p); g.setLineWidth(s * .07); local r = s * .2; g.line(e.x - r, e.y - r, e.x + r, e.y + r); g.line(e.x - r, e.y + r, e.x + r, e.y - r)
    else D.texto(e.s, e.x, e.y - s * (.3 + .5 * p), s * .5, 'center', { 1, .92, .5 }, 1 - p * p) end end
end
return D
