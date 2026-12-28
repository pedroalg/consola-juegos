-- Todo lo que se ve de la partida: campo, personajes, colas, chispas y marcador. Coordenadas de 1280x720.
local J = require 'juego'
local g = love.graphics
local min, max, abs, floor, ceil, sin, cos, pi, sqrt, exp = math.min, math.max, math.abs, math.floor, math.ceil, math.sin, math.cos, math.pi, math.sqrt, math.exp
local azar = love.math.random
local D = { esc = 1 }

D.NOMBRES = { 'Brasa', 'Copo', 'Brote', 'Cardo' }
D.COL = { { 1, .62, .2 }, { .42, .76, 1 }, { .55, .87, .3 }, { .95, .38, .74 } }
local I, cache, letras = {}, {}, {}
local brillo, chispas, textos, rayos, fantasmas, vuelan = nil, {}, {}, {}, {}, {}
local t, temblor = 0, 0
D.cartel = nil

local function img(n)
  if not cache[n] then cache[n] = g.newImage('img/' .. n, { mipmaps = n:find('%.png$') ~= nil }) end
  return cache[n]
end
D.img = img
function D.carga()
  local d = love.image.newImageData(64, 64)
  d:mapPixel(function(x, y) local r = sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2) / 32; local a = max(0, 1 - r); return 1, 1, 1, a * a end)
  brillo = g.newImage(d); D.brillo = brillo
  D.q = {}; for i = 1, 4 do D.q[i] = g.newQuad((i - 1) * 256, 0, 256, 256, 1024, 256) end
  for i = 1, 4 do img('p' .. i .. '.png') end
end
function D.limpia() chispas, textos, rayos, fantasmas, vuelan, temblor, D.cartel = {}, {}, {}, {}, {}, 0, nil end

---------------------------------------------------------------- letra: nítida a cualquier escala
local function letra(tam)
  -- en píxeles de verdad: LÖVE redondea el hueco entre letras a unidades enteras, y en letra pequeña se nota
  local px = max(6, floor(tam * D.esc * g.getDPIScale() + .5)); local f = letras[px]
  if not f then f = g.newFont('font/baloo2-bold.ttf', px, 'normal', 1); letras[px] = f end
  return f, tam / px
end
function D.olvidaLetras() letras = {} end
function D.ancho(s, tam) local f, k = letra(tam); return f:getWidth(s) * k end
-- alin: 'left' | 'center' | 'right' respecto a x. borde: grosor del contorno oscuro.
function D.texto(s, x, y, tam, alin, c, a, borde)
  s = tostring(s); local f, k = letra(tam); g.setFont(f); local w = f:getWidth(s) * k
  x = alin == 'center' and x - w / 2 or alin == 'right' and x - w or x; y = y - f:getHeight() * k / 2
  a = a or 1
  if borde then g.setColor(.05, .04, .16, a * .9); for i = 0, 7 do local b = i * pi / 4; g.print(s, x + cos(b) * borde, y + sin(b) * borde, 0, k) end end
  g.setColor(c and c[1] or 1, c and c[2] or 1, c and c[3] or 1, a); g.print(s, x, y, 0, k)
end
function D.parrafo(s, x, y, w, tam, alin, c, a)
  local f, k = letra(tam); g.setFont(f); g.setColor(c and c[1] or 1, c and c[2] or 1, c and c[3] or 1, a or 1); g.printf(s, x, y, w / k, alin or 'left', 0, k)
end

---------------------------------------------------------------- fondos: la imagen se repite en espejo para llenar pantallas más anchas o más altas
function D.fondo(n, luz)
  local i = img(n .. '.jpg'); local k = 1280 / i:getWidth(); local w, h = 1280, i:getHeight() * k; luz = luz or 1
  local mx, my = D.mx or 0, D.my or 0
  g.setColor(luz, luz, luz)
  if n == 'portada' then                         -- la portada no se repite: se amplía hasta cubrir
    local pw, ph = g.getDimensions(); local z = max(pw / i:getWidth(), ph / i:getHeight()); local sobra = pw - i:getWidth() * z
    g.draw(i, (sobra * (D.vert and .55 or .5) - mx) / D.esc, ((ph - i:getHeight() * z) / 2 - my) / D.esc, 0, z / D.esc); return end
  if mx > 1 then g.draw(i, 0, 0, 0, -k, k); g.draw(i, 2 * w, 0, 0, -k, k) end
  if my > 1 then g.draw(i, 0, 0, 0, k, -k); g.draw(i, 0, 2 * h, 0, k, -k) end
  g.draw(i, 0, 0, 0, k)
end
function D.solta(n)                              -- deja en memoria solo el fondo grande que hace falta
  for _, a in ipairs{ 'prado', 'lago', 'dunas', 'volcan', 'luna', 'portada' } do if a ~= n and cache[a .. '.jpg'] then cache[a .. '.jpg']:release(); cache[a .. '.jpg'] = nil end end
end

local function centro(n, x, y, alto, rot, sx, a, c)
  local i = img(n); local k = alto / i:getHeight(); c = c or { 1, 1, 1 }
  g.setColor(c[1], c[2], c[3], a or 1); g.draw(i, x, y, rot or 0, k * (sx or 1), k, i:getWidth() / 2, i:getHeight() / 2)
end
D.centro = centro
function D.luz(x, y, r, c, a) g.setBlendMode('add'); g.setColor(c[1], c[2], c[3], a); g.draw(brillo, x, y, 0, r / 32, r / 32, 32, 32); g.setBlendMode('alpha') end
local AMAR = { 1, .85, .35 }

---------------------------------------------------------------- personajes. vista: 1 de frente, 2 de lado (derecha), 3 de espaldas, 4 mareado
function D.bicho(per, vista, x, y, alto, vuelta, rot, ax, ay, a, c)
  local k = alto / 200; c = c or { 1, 1, 1 }; g.setColor(c[1], c[2], c[3], a or 1)
  g.draw(img('p' .. per .. '.png'), D.q[vista], x, y, rot or 0, k * (vuelta and -1 or 1) * (ax or 1), k * (ay or 1), 128, 236)
end
function D.cara(per, x, y, r)                    -- retrato redondo para el marcador
  g.setColor(D.COL[per][1] * .55, D.COL[per][2] * .55, D.COL[per][3] * .55); g.circle('fill', x, y, r)
  g.stencil(function() g.circle('fill', x, y, r) ; g.rectangle('fill', x - r * 1.3, y - r * 1.7, r * 2.6, r * 1.7) end, 'replace', 1); g.setStencilTest('greater', 0)
  D.bicho(per, 1, x, y + r * 1.35, r * 2.75); g.setStencilTest()
  g.setColor(D.COL[per]); g.setLineWidth(3); g.arc('line', 'open', x, y, r, 0, pi)
end

local function chispa(x, y, n, c, v, vida, tam)
  for _ = 1, n do if #chispas > 260 then return end; local a, s = azar() * 2 * pi, v * (.3 + azar() * .7)
    chispas[#chispas + 1] = { x = x, y = y, vx = cos(a) * s, vy = sin(a) * s, t = vida * (.6 + azar() * .4), v = vida, c = c, r = (tam or 9) * (.6 + azar() * .8) } end
end
local function flota(s, x, y, c, tam) textos[#textos + 1] = { s = s, x = x, y = y, c = c, t = 1.3, tam = tam or 34 } end
local function cartel(s, c, d, tam) D.cartel = { s = s, c = c, t = d or 1.6, d = d or 1.6, tam = tam or 66 } end

local ROSA, AZUL, FUEGO, LILA = { 1, .5, .7 }, { .5, .85, 1 }, { 1, .5, .15 }, { .7, .5, 1 }
function D.aviso(a, mio)                         -- mio(i): si el jugador i se maneja en este aparato
  local p = J.jug[a.a]; local c = p and D.COL[p.per] or AMAR
  if a.t == 'coge' then chispa(a.x, a.y, 7, AMAR, 170, .4)
  elseif a.t == 'guarda' then
    local i, n = floor(a.a / 100), a.a % 100; p = J.jug[i]; if not p then return end; c = D.COL[p.per]
    chispa(a.x, a.y, 10 + n * 3, AMAR, 260, .8, 11); flota('+' .. a.b, a.x, a.y - 40, c, min(76, 34 + a.b)); p.late = 1
    for k = 1, min(n, 12) do vuelan[#vuelan + 1] = { x = p.x + (azar() - .5) * 60, y = p.y + (azar() - .5) * 60, nx = a.x, ny = a.y, t = -k * .05 } end
    if mio(i) and n >= 7 then cartel(n >= 10 and '¡Colosal!' or '¡Menuda cola!', AMAR, 1.1, 54) end
  elseif a.t == 'impulso' then chispa(a.x, a.y + 10, 6, c, 120, .35, 8)
  elseif a.t == 'golpe' then chispa(a.x, a.y, 16, c, 330, .5); temblor = max(temblor, mio(a.a) and 11 or 5); if a.b > 0 then flota('¡Pum!', a.x, a.y - 50, ROSA) end
  elseif a.t == 'roba' then chispa(a.x, a.y, 12, AMAR, 260, .5); flota('¡Robo! ×' .. a.b, a.x, a.y - 40, c, 32)
  elseif a.t == 'choque' or a.t == 'escudo' then chispa(a.x, a.y, 14, AZUL, 280, .45); temblor = max(temblor, 4)
  elseif a.t == 'poder' then p = J.jug[a.b]; local k = J.PODERES[a.a]; chispa(a.x, a.y, 16, AZUL, 240, .6)
    if p and k then flota(({ iman = 'Imán', botas = 'Botas', escudo = 'Escudo', rayo = '¡Rayo!' })[k], a.x, a.y - 44, D.COL[p.per]) end
  elseif a.t == 'rayo' then rayos[#rayos + 1] = { x = a.x, y = a.y, t = .35 }; chispa(a.x, a.y, 14, AMAR, 300, .4); temblor = max(temblor, 7)
  elseif a.t == 'portal' then chispa(a.x, a.y, 16, a.a == 1 and AZUL or FUEGO, 230, .5)
  elseif a.t == 'geiser' then chispa(a.x, a.y, 34, FUEGO, 330, .8, 14); temblor = max(temblor, 5)
  elseif a.t == 'viento' then cartel('¡Viene viento!', { 1, .85, .65 }, 1.3, 48)
  elseif a.t == 'sombraSale' then cartel('¡Llega la Sombra!', LILA, 1.6, 54); chispa(a.x, a.y, 30, LILA, 300, .9, 14)
  elseif a.t == 'traga' then chispa(a.x, a.y, 24, LILA, 300, .7, 13); flota('¡Ñam!', a.x, a.y - 50, LILA, 44); temblor = max(temblor, 9)
  elseif a.t == 'bocado' then chispa(a.x, a.y, 6, LILA, 140, .4)
  elseif a.t == 'sombraGolpe' then chispa(a.x, a.y, 30, LILA, 380, .7, 13); temblor = max(temblor, 9); flota('¡Sombra fuera!', a.x, a.y - 70, AMAR, 36)
  elseif a.t == 'cuenta' then if J.previo > 0 then cartel(tostring(ceil(J.previo)), AMAR, .9, 130) end
  elseif a.t == 'ya' then cartel('¡A por ellas!', AMAR, .9, 90)
  elseif a.t == 'lluvia' then cartel('¡Lluvia de estrellas!', AMAR, 2, 64)
  elseif a.t == 'oro' then cartel('¡Empate! Gana quien guarde primero', AMAR, 2.6, 46)
  elseif a.t == 'fin' then cartel('¡Tiempo!', AMAR, 2, 90) end
end
function D.mueve(dt)
  t = t + dt; temblor = max(0, temblor - 34 * dt)
  for i = #chispas, 1, -1 do local c = chispas[i]; c.t = c.t - dt; local k = exp(-3 * dt); c.vx, c.vy = c.vx * k, c.vy * k; c.x, c.y = c.x + c.vx * dt, c.y + c.vy * dt; if c.t <= 0 then table.remove(chispas, i) end end
  for i = #textos, 1, -1 do local c = textos[i]; c.t = c.t - dt; c.y = c.y - 42 * dt; if c.t <= 0 then table.remove(textos, i) end end
  for i = #rayos, 1, -1 do rayos[i].t = rayos[i].t - dt; if rayos[i].t <= 0 then table.remove(rayos, i) end end
  for i = #fantasmas, 1, -1 do fantasmas[i].t = fantasmas[i].t - dt; if fantasmas[i].t <= 0 then table.remove(fantasmas, i) end end
  for i = #vuelan, 1, -1 do vuelan[i].t = vuelan[i].t + dt * 2.6; if vuelan[i].t >= 1 then table.remove(vuelan, i) end end
  if D.cartel then D.cartel.t = D.cartel.t - dt; if D.cartel.t <= 0 then D.cartel = nil end end
  for _, p in ipairs(J.jug or {}) do
    p.late = max(0, (p.late or 0) - dt * 2.5); local v = sqrt(p.vx ^ 2 + p.vy ^ 2)
    p.pas = (p.pas or 0) + dt * (v > 30 and 9 + v / 60 or 0); p.anda = (p.anda or 0) + ((v > 30 and p.imp <= 0 and 1 or 0) - (p.anda or 0)) * min(1, dt * 12)
    if p.imp > 0 then p.fan = (p.fan or 0) - dt; if p.fan <= 0 then p.fan = .035; local vi, vu = D.vista(p); fantasmas[#fantasmas + 1] = { per = p.per, x = p.x, y = p.y, vi = vi, vu = vu, t = .25 } end end
  end
end
function D.vista(p)
  if p.atur > 0 then return 4, false end
  if abs(p.dx) > .5 then return 2, p.dx < 0 end
  return p.dy < 0 and 3 or 1, false
end

---------------------------------------------------------------- la partida
local PROPS = { prado = { 118, 112, 98, 92 }, lago = { 142, 112, 92, 100 }, dunas = { 104, 116, 112, 92 }, volcan = { 100, 110 }, luna = { 96, 146 } }
local function sombraSuelo(x, y, r, a) g.setColor(0, 0, .06, a or .35); g.ellipse('fill', x, y, r, r * .38) end

local function estrellaSuelo(e)
  local f = e.k == 'f'; local alto = f and 58 or 42
  if e.cae > 0 then
    local q = 1 - e.cae / max(.01, e.tot); sombraSuelo(e.x, e.y + 14, 16 * q + 4, .25 * q + .1)
    if e.ox then local x, y = e.ox + (e.x - e.ox) * q, e.oy + (e.y - e.oy) * q - sin(q * pi) * 70; centro('estrella.png', x, y, alto, q * 9); return end
    local y = e.y - (1 - q) * 420; local x = e.x + (1 - q) * 190
    D.luz(x, y, 34, AMAR, .5); g.setBlendMode('add'); g.setLineWidth(7); for i = 1, 5 do g.setColor(1, .85, .4, .16 * (6 - i) / 5); g.line(x + i * 14, y - i * 31, x + i * 14 - 14, y - i * 31 + 31) end; g.setBlendMode('alpha')
    centro(f and 'fugaz.png' or 'estrella.png', x, y, alto * .9, q * 6); return
  end
  local s = sin(t * 3 + e.id) * 4; sombraSuelo(e.x, e.y + 17, 15, .3); D.luz(e.x, e.y + s, f and 62 or 40, AMAR, .28 + .08 * sin(t * 5 + e.id))
  centro(f and 'fugaz.png' or 'estrella.png', e.x, e.y + s - 3, alto, f and 0 or sin(t * 2 + e.id) * .18)
end

local function jugador(p, yo)
  local vi, vu = D.vista(p); local c = D.COL[p.per]; local hop = abs(sin(p.pas or 0)) * 9 * (p.anda or 0); local x, y = p.x, p.y + 20
  sombraSuelo(x, y - 1, 27 - hop * .6, .38)
  if yo then g.setLineWidth(3); g.setColor(c[1], c[2], c[3], .75); g.ellipse('line', x, y - 1, 33, 13) end
  local ax, ay = 1, 1
  if p.imp > 0 then ax, ay = 1.16, .88 else local q = sin((p.pas or 0) * 2) * .05 * (p.anda or 0) + sin(t * 3 + p.i) * .015; ax, ay = 1 - q, 1 + q end
  local rot = p.imp > 0 and (p.ix or p.dx) * .22 or p.atur > 0 and sin(t * 9) * .1 or p.vx / 285 * .07
  local a = p.inv > 0 and p.atur <= 0 and floor(t * 14) % 2 == 0 and .55 or 1
  if p.botas > 0 then D.luz(x, y - 4, 36, AZUL, .5) end
  if p.iman > 0 then g.setLineWidth(3); for i = 0, 1 do local q = 1 - (t * 1.3 + i * .5) % 1; g.setColor(1, .35, .35, (1 - q) * .55); g.ellipse('line', x, y - 6, 185 * q, 120 * q) end end
  D.bicho(p.per, vi, x, y - hop, 92, vu, rot, ax, ay, a)
  if p.escudo > 0 then g.setColor(.6, .9, 1, .22); g.circle('fill', x, y - 34, 47); g.setLineWidth(3); g.setColor(.75, .95, 1, .7); g.circle('line', x, y - 34, 47 + sin(t * 6)) end
  local n = #p.cola
  if n > 0 then D.texto('+' .. J.valor(p.cola), x, y - 104 - hop, yo and 30 or 24, 'center', yo and AMAR or { 1, 1, 1 }, yo and 1 or .8, 2.4) end
  if yo and (J.previo > 0 or J.reloj < 7) then local b = sin(t * 6) * 4; g.setColor(c); g.polygon('fill', x - 11, y - 132 + b, x + 11, y - 132 + b, x, y - 118 + b) end
end

function D.partida(mio, luz)
  D.fondo(J.arena.id, luz)
  g.push()
  if temblor > .3 then g.translate((azar() - .5) * temblor, (azar() - .5) * temblor) end
  -- nidos
  for _, p in ipairs(J.jug) do local n, c = p.nido, D.COL[p.per]; local k = 1 + (p.late or 0) * .16 * abs(sin((p.late or 0) * 9))
    local llama = #p.cola >= 3 and mio(p.i)
    D.luz(n.x, n.y, 105, c, .35 + (llama and .25 * sin(t * 7) or 0))
    if llama then g.setLineWidth(4); local q = t * 1.2 % 1; g.setColor(c[1], c[2], c[3], 1 - q); g.circle('line', n.x, n.y, 56 + q * 34) end
    centro('nido.png', n.x, n.y, 112 * k, 0, 1, 1, { .45 + c[1] * .55, .45 + c[2] * .55, .45 + c[3] * .55 })
    local m = min(9, ceil(p.puntos / 6)); for i = 1, m do local a, r = i * 2.4, i == 1 and 0 or 11 + i * 1.7; centro('estrella.png', n.x + cos(a) * r, n.y + sin(a) * r * .8, 27, a) end
  end
  for _, o in ipairs(J.arena.portales or {}) do D.luz(o.x, o.y, 80, o.k == 1 and AZUL or FUEGO, .35 + .1 * sin(t * 4)); centro('portal' .. o.k .. '.png', o.x, o.y, 86, -t * 1.5) end
  for _, o in ipairs(J.geis) do
    if o.est == 1 then local q = 1 - o.t / 1.3; g.setColor(1, .35, .1, .14 + .14 * abs(sin(t * 12))); g.circle('fill', o.x, o.y, 66); g.setLineWidth(3); g.setColor(1, .5, .2, .8); g.circle('line', o.x, o.y, 66 * q) end
    centro(o.est > 0 and 'geiser2.png' or 'geiser1.png', o.x, o.y, 84)
    if o.est == 2 then D.luz(o.x, o.y - 20, 120, FUEGO, .9); for i = 0, 7 do local q = (t * 2.4 + i / 8) % 1; D.luz(o.x + sin(i * 9 + t * 5) * 22 * q, o.y - q * 135, 34 * (1.2 - q), i % 2 == 0 and FUEGO or AMAR, .8 * (1 - q)) end end
  end
  for _, f in ipairs(fantasmas) do D.bicho(f.per, f.vi, f.x, f.y + 20, 92, f.vu, 0, 1, 1, f.t * 1.4, { .7, .8, 1 }) end
  -- lo que está de pie, de atrás adelante
  local l = {}
  local id = J.arena.id
  for _, o in ipairs(J.arena.obs) do local h = PROPS[id][o.k] * o.r / 32
    l[#l + 1] = { o.y, function() sombraSuelo(o.x, o.y + o.r * .5, o.r * 1.45, .35); local i = img(id .. o.k .. '.png'); local k = h / i:getHeight(); g.setColor(1, 1, 1); g.draw(i, o.x, o.y + o.r * .85, 0, k, k, i:getWidth() / 2, i:getHeight()) end } end
  for _, e in ipairs(J.est) do l[#l + 1] = { e.y, function() estrellaSuelo(e) end } end
  for _, e in ipairs(J.pod) do l[#l + 1] = { e.y, function() local s = sin(t * 3 + e.id) * 5; sombraSuelo(e.x, e.y + 24, 20); D.luz(e.x, e.y + s, 62, AZUL, .45); g.setColor(.2, .35, .7, .35); g.circle('fill', e.x, e.y + s, 31); g.setLineWidth(2.5); g.setColor(.8, .95, 1, .8); g.circle('line', e.x, e.y + s, 31)
    centro(J.PODERES[e.k] .. '.png', e.x, e.y + s, J.PODERES[e.k] == 'escudo' and 50 or 42, sin(t * 2) * .12) end } end
  for _, p in ipairs(J.jug) do
    for k = 1, #p.cola do local x, y = J.puntoCola(p, k); l[#l + 1] = { y - 1, function()
      local s = sin(t * 7 - k * .8) * 4; sombraSuelo(x, y + 19, 11, .25); D.luz(x, y + s, 30, D.COL[p.per], .55); centro(p.cola:sub(k, k) == 'f' and 'fugaz.png' or 'estrella.png', x, y + s, p.cola:sub(k, k) == 'f' and 40 or 31, sin(t * 4 - k) * .25) end } end
    l[#l + 1] = { p.y, function() jugador(p, mio(p.i)) end }
  end
  local s = J.sombra
  if s then
    if s.sale > 0 then if s.sale < 2.5 then l[#l + 1] = { s.y, function() D.luz(s.x, s.y, 90 * (2.5 - s.sale) / 2.5, LILA, .5); centro('sombra1.png', s.x, s.y, 130 * (2.5 - s.sale) / 2.5, 0, 1, .4) end } end
    else l[#l + 1] = { s.y + 20, function() local b = sin(t * 2.6) * 6; sombraSuelo(s.x, s.y + 44, 46, .5); D.luz(s.x, s.y, 120, LILA, .28)
      centro(s.atur > 0 and 'sombra2.png' or #s.panza >= 4 and 'sombra3.png' or 'sombra1.png', s.x, s.y - 14 + b, 122 + #s.panza * 2, sin(t * 2) * .05, s.vx < 0 and -1 or 1); if #s.panza > 0 and s.atur <= 0 then D.texto('×' .. #s.panza, s.x, s.y - 92, 24, 'center', LILA, 1, 2.4) end end } end
  end
  for i, q in ipairs(l) do q[3] = i end
  table.sort(l, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[3] < b[3] end)
  for _, q in ipairs(l) do q[2]() end
  for _, v in ipairs(vuelan) do if v.t > 0 then local q = v.t; centro('estrella.png', v.x + (v.nx - v.x) * q, v.y + (v.ny - v.y) * q - sin(q * pi) * 60, 30, q * 7) end end
  g.setBlendMode('add'); for _, c in ipairs(chispas) do local a = c.t / c.v; g.setColor(c.c[1], c.c[2], c.c[3], a); g.draw(brillo, c.x, c.y, 0, c.r / 20, c.r / 20, 32, 32) end
  for _, r in ipairs(rayos) do g.setLineWidth(6); g.setColor(1, .95, .5, r.t / .35); local x, y = r.x + 40, -40; for i = 1, 8 do local nx, ny = r.x + (azar() - .5) * 60 * (1 - i / 8), -40 + (r.y + 40) * i / 8; g.line(x, y, nx, ny); x, y = nx, ny end end
  g.setBlendMode('alpha')
  local v = J.viento
  if v and v.est ~= 'calma' then local f = v.est == 'sopla' and 1 or .35; local cx, cy = cos(v.a), sin(v.a); g.setLineWidth(3)
    for i = 1, 26 do local q = (t * (1.1 + i % 5 * .16) + i * .37) % 1; local lx, ly = (i * 271) % 1280, (i * 157) % 720; local x, y = lx + cx * (q - .5) * 620, ly + cy * (q - .5) * 620; g.setColor(1, .92, .78, .4 * f * sin(q * pi)); g.line(x, y, x + cx * 70, y + cy * 70) end end
  for _, q in ipairs(textos) do D.texto(q.s, q.x, q.y, q.tam, 'center', q.c, min(1, q.t * 2), 3) end
  g.pop()
end

function D.marcador()
  local l = J.lados(); table.sort(l, function(a, b) return a.lado < b.lado end)
  local s = ceil(J.t); local rojo = J.t <= 10 and J.previo <= 0
  local n = #l; local w = {}
  for i, q in ipairs(l) do w[i] = 74 + 26 * (#q.jug - 1) + 64 end
  local izq = ceil(n / 2)
  g.setColor(.06, .05, .2, .78); g.rectangle('fill', 640 - 52, 6, 104, 52, 20)
  D.texto(J.oro and '¡Oro!' or ('%d:%02d'):format(floor(s / 60), s % 60), 640, 33, rojo and 38 + 4 * abs(sin(t * 6)) or 36, 'center', rojo and { 1, .45, .4 } or J.lluvia and AMAR or nil)
  local function ficha(q, x, ww)
    local c = D.COL[q.jug[1].per]; local late = 0; for _, p in ipairs(q.jug) do late = max(late, p.late or 0) end
    g.setColor(.06, .05, .2, .78); g.rectangle('fill', x, 8, ww, 48, 18); g.setLineWidth(2.5); g.setColor(c[1], c[2], c[3], .9); g.rectangle('line', x, 8, ww, 48, 18)
    for i = #q.jug, 1, -1 do D.cara(q.jug[i].per, x + 28 + (i - 1) * 28, 32, 19) end
    D.texto(q.puntos, x + ww - 42, 33, 36 + late * 12, 'center', nil, 1)
  end
  local x = 640 - 62; for i = izq, 1, -1 do x = x - w[i]; ficha(l[i], x, w[i]); x = x - 8 end
  x = 640 + 62; for i = izq + 1, n do ficha(l[i], x, w[i]); x = x + w[i] + 8 end
  local c = D.cartel
  if c then local q = c.d - c.t; local k = q < .15 and .6 + q / .15 * .4 or 1; D.texto(c.s, 640, 262, c.tam * k, 'center', c.c, min(1, c.t * 4), 5) end
end
return D
