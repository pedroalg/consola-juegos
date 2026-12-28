-- Aspecto: mar de noche, latón y piedra (láminas de img/, ver Faro-herramientas/imagenes.py).
-- El color vivo se guarda para la luz y para lo que la pide.
local bit = require "bit"
local M = require "motor"
local g = love.graphics
local D = {}

local COMP = { { 1, .22, .2 }, { .1, .85, .3 }, { .2, .42, 1 } }
local DUENO = { { 1, .45, .42 }, { .45, .62, 1 } }
D.DUENO = DUENO
local fuentes = {}
local img = {}

function D.carga()
  for _, n in ipairs { "espejo", "medio", "prisma", "lente", "faro", "marco", "isla", "balsa", "isla8", "barco", "vela",
    "gaviota1", "gaviota2", "roca1", "roca2", "concha", "ojo", "tabla", "losa", "rayo", "brillo" } do
    img[n] = g.newImage("img/" .. n .. ".png", { mipmaps = n ~= "rayo" })
  end
  for _, n in ipairs { "mar1", "mar2", "mar3", "mar4", "portada" } do img[n] = g.newImage("img/" .. n .. ".jpg") end
  local t = img.tabla
  local w, h = t:getDimensions()
  img.trozos = { g.newQuad(0, 0, h, h, w, h), g.newQuad(h, 0, w - 2 * h, h, w, h), g.newQuad(w - h, 0, h, h, w, h) }
end

-- Imagen centrada en x, y con el lado mayor a `l`
local function pon(n, x, y, l, giro)
  local i = img[n]
  local w, h = i:getDimensions()
  local e = l / math.max(w, h)
  g.draw(i, x, y, giro or 0, e, e, w / 2, h / 2)
end

-- Fondo que llena la ventana entera (w, h en puntos), `ancla` 0..1 elige qué lado se recorta
function D.fondo(n, w, h, ancla, luz, t)
  local i = img[n]
  local iw, ih = i:getDimensions()
  local e = math.max(w / iw, h / ih) * (t and 1.05 or 1)
  local x, y = (w - iw * e) * ancla, (h - ih * e) / 2
  if t then x, y = x + math.sin(t * .13) * w * .012, y + math.sin(t * .17) * h * .012 end
  g.setColor(luz, luz, luz); g.draw(i, x, y, 0, e, e)
end

-- Tabla de latón y madera de cualquier ancho
function D.tabla(x, y, w, h, luz)
  local ih = img.tabla:getHeight()
  local e = h / ih
  g.setColor(luz, luz, luz)
  g.draw(img.tabla, img.trozos[1], x, y, 0, e, e)
  g.draw(img.tabla, img.trozos[2], x + h, y, 0, (w - 2 * h) / (img.tabla:getWidth() - 2 * ih), e)
  g.draw(img.tabla, img.trozos[3], x + w - h, y, 0, e, e)
end

function D.losa(x, y, w, h, luz)
  g.setColor(luz, luz, luz)
  g.draw(img.losa, x, y, 0, w / img.losa:getWidth(), h / img.losa:getHeight())
end

function D.ojo(x, y, l) g.setColor(1, 1, 1); pon("ojo", x, y, l) end

local function brillo(x, y, l, c, a)
  g.setBlendMode("add"); D.color(c, a); pon("brillo", x, y, l); g.setBlendMode("alpha")
end

-- Texto con sombra, para leerse sobre el mar
function D.texto(t, x, y, w, al, v)
  g.setColor(0, 0, .05, .75); g.printf(t, x + 2, y + 2, w, al)
  v = v or 1
  g.setColor(v, v * .96, v * .86); g.printf(t, x, y, w, al)
end

function D.fuente(t)
  if not fuentes[t] then fuentes[t] = g.newFont("font/baloo2-bold.ttf", t) end
  g.setFont(fuentes[t])
  return fuentes[t]
end

-- Color de una mezcla, aclarado para que se vea bien como relleno
function D.color(c, a)
  local r = { 0, 0, 0 }
  for i = 1, 3 do if bit.band(c, 2 ^ (i - 1)) > 0 then for k = 1, 3 do r[k] = r[k] + COMP[i][k] end end end
  g.setColor(math.min(1, r[1]), math.min(1, r[2]), math.min(1, r[3]), a or 1)
end

local function gris(v, a) g.setColor(v, v, v * 1.04, a or 1) end
D.gris = gris

-- Marca de cada color para no depender solo de verlo: rojo triángulo, verde cuadrado, azul círculo
function D.marca(i, x, y, r, lleno)
  local modo = lleno and "fill" or "line"
  g.setLineWidth(r * .4)
  if i == 1 then g.polygon(modo, x, y - r, x + r, y + r * .8, x - r, y + r * .8)
  elseif i == 2 then g.rectangle(modo, x - r * .85, y - r * .85, r * 1.7, r * 1.7)
  else g.circle(modo, x, y, r) end
end

function D.marcas(pide, tiene, x, y, r)
  local lista = {}
  for i = 1, 3 do
    local b = 2 ^ (i - 1)
    if bit.band(pide, b) > 0 or bit.band(tiene, b) > 0 then lista[#lista + 1] = i end
  end
  for k, i in ipairs(lista) do
    local b = 2 ^ (i - 1)
    local mx = x + (k - (#lista + 1) / 2) * r * 3
    local sobra = bit.band(pide, b) == 0
    D.color(b)
    D.marca(i, mx, y, r, bit.band(tiene, b) > 0)
    if sobra then
      gris(1); g.setLineWidth(r * .5)
      g.line(mx - r * 1.4, y - r * 1.4, mx + r * 1.4, y + r * 1.4)
      g.line(mx - r * 1.4, y + r * 1.4, mx + r * 1.4, y - r * 1.4)
    end
  end
end

function D.caja(L) -- dónde cae el tablero
  local c = math.floor(math.min(1000 / L.w, 576 / L.h))
  return 590 - c * L.w / 2, 374 - c * L.h / 2, c
end

function D.centro(L, p)
  local x, y, c = D.caja(L)
  return x + (p.x - .5) * c, y + (p.y - .5) * c, c
end

local function flecha(x, y, r)
  g.polygon("fill", x + r, y, x - r * .6, y - r * .9, x - r * .6, y + r * .9)
end

local P = {}

local function laton() g.setColor(.93, .74, .36) end

function P.espejo(p, c) g.setColor(1, 1, 1); pon("espejo", 0, 0, c * .92, -math.pi / 4 + p.ang * math.pi / 2) end
function P.medio(p, c) g.setColor(1, 1, 1); pon("medio", 0, 0, c * .92, -math.pi / 4 + p.ang * math.pi / 2) end

function P.prisma(p, c)
  g.push(); g.rotate(p.ang * math.pi / 2)
  g.setColor(1, 1, 1); pon("prisma", 0, 0, c * .62)
  for l = 0, 3 do -- las caras: blanca, roja, verde y azul
    g.push(); g.rotate(l * math.pi / 2)
    g.setColor(0, 0, 0, .55); g.rectangle("fill", c * .245, -c * .23, c * .13, c * .46, c * .04)
    if l == 0 then g.setColor(1, 1, 1) else D.color(2 ^ (l - 1)) end
    g.rectangle("fill", c * .262, -c * .213, c * .096, c * .426, c * .03)
    g.pop()
  end
  g.pop()
end

function P.lente(p, c)
  g.push(); g.rotate(p.ang * math.pi / 2)
  g.setColor(1, 1, 1); pon("lente", 0, 0, c * .64)
  g.setColor(.1, .07, .02); flecha(c * .33, 0, c * .17)
  laton(); flecha(c * .33, 0, c * .125)
  g.pop()
end

function P.vidrio(p, c)
  D.color(p.c, .45); g.rectangle("fill", -c * .28, -c * .28, c * .56, c * .56)
  g.setColor(1, 1, 1, .25); g.polygon("fill", -c * .26, c * .05, c * .05, -c * .26, c * .16, -c * .26, -c * .26, c * .16)
  g.setColor(1, 1, 1); pon("marco", 0, 0, c * .7)
end

function P.faro(p, c)
  if M.gira(p) then -- cuatro flechas: este se puede girar
    for k = 0, 3 do
      local a = k * math.pi / 2 + math.pi / 4
      g.push(); g.rotate(a); g.translate(c * .47, 0); g.rotate(math.pi / 2)
      g.setColor(0, 0, 0, .6); flecha(0, 0, c * .1)
      laton(); flecha(0, 0, c * .07)
      g.pop()
    end
  end
  g.setColor(1, 1, 1); pon("faro", 0, 0, c * .78)
  g.push(); g.rotate(p.ang * math.pi / 2)
  D.color(p.c); g.arc("fill", 0, 0, c * .3, -.45, .45); g.circle("fill", 0, 0, c * .15)
  g.pop()
  brillo(0, 0, c * 1.1, p.c, .5)
  g.setColor(1, 1, 1, .85); g.circle("fill", 0, 0, c * .07)
end

function P.barco(p, c, luz, t)
  local ok = luz == p.c
  g.translate(0, math.sin(t * 1.6 + p.x) * c * .015)
  if ok then brillo(0, -c * .05, c * (1.9 + math.sin(t * 2.2) * .08), p.c, .75) end
  g.push(); g.translate(0, -c * .07); g.rotate(math.sin(t * 1.1 + p.x * 2) * .03)
  local v = ok and 1 or .72
  g.setColor(v, v, v); pon("barco", 0, 0, c * .84)
  D.color(p.c, ok and 1 or .8); pon("vela", 0, 0, c * .84)
  if not ok then g.setColor(0, 0, .04, .24); pon("vela", 0, 0, c * .84) end
  g.pop()
  if not ok then -- lo que pide, y lo que ya le llega
    local n = 0
    for i = 0, 2 do if bit.band(bit.bor(p.c, luz), 2 ^ i) > 0 then n = n + 1 end end
    local w = c * (.1 + n * .19)
    g.setColor(.02, .04, .1, .8); g.rectangle("fill", -w / 2, c * .335, w, c * .16, c * .08)
    D.marcas(p.c, luz, 0, c * .415, c * .055)
  end
end

function P.gaviota(p, c, luz, t)
  g.setColor(1, 1, 1)
  if luz > 0 then pon("gaviota2", math.sin(t * 40) * c * .01, -c * .04, c * .86); return end
  pon("gaviota1", 0, c * .06 + math.sin(t * 1.3 + p.x) * c * .012, c * .82)
  D.fuente(math.floor(c * .3))
  for k = 0, 1 do
    local f = (t * .35 + k * .5) % 1
    g.setColor(.85, .92, 1, math.sin(f * math.pi)); g.print("z", -c * .14 + f * c * .14, -c * .28 - f * c * .24, 0, .6 + f * .4)
  end
end

function P.roca(p, c) g.setColor(1, 1, 1); pon((p.x + (p.y or 0)) % 2 == 0 and "roca1" or "roca2", 0, 0, c * .92) end

function D.pieza(p, x, y, c, luz, t)
  g.push(); g.translate(x, y)
  P[p.k](p, c, luz or 0, t or 0)
  g.pop()
end

-- Isleta donde va cada pieza que se gira: piedra redonda la del 1, balsa cuadrada la del 2, así no depende del color
local function isleta(p, x, y, c, dobles)
  if not M.gira(p) or p.k == "faro" and not p.d then return end
  local e = 1 + (p.golpe or 0) * .07
  local suya = dobles and p.d
  g.setColor(1, 1, 1)
  pon(suya and (p.d == 1 and "isla" or "balsa") or dobles and "isla8" or "isla", x, y, c * e * (p.d == 2 and .96 or 1))
  if suya then
    g.setLineWidth(c * .045); g.setColor(DUENO[p.d])
    local r = c * .43 * e
    if p.d == 2 then g.rectangle("line", x - r, y - r, r * 2, r * 2, c * .06) else g.circle("line", x, y, r) end
  end
end

function D.luz(J)
  local n = J.n
  local bx, by, c = D.caja(n)
  local ih = img.rayo:getHeight()
  g.setBlendMode("add")
  for k, v in pairs(J.haz) do
    local key, b = math.floor(k / 2), k % 2
    local cas, d = math.floor(key / 4), key % 4
    local x = bx + ((cas - 1) % n.w + .5) * c
    local y = by + (math.floor((cas - 1) / n.w) + .5) * c
    local dx, dy = M.DX[d], M.DY[d]
    if b == 0 then x, y = x - dx * c / 2, y - dy * c / 2 end
    -- Dos luces de frente por el mismo sitio no se mezclan: se dibujan una al lado de la otra
    local ancho = c * .52
    if J.haz[(cas * 4 + (d + 2) % 4) * 2 + 1 - b] then x, y, ancho = x - dy * c * .06, y + dx * c * .06, c * .4 end
    local R, G, B = 0, 0, 0
    for i = 1, 3 do R, G, B = R + COMP[i][1] * v[i], G + COMP[i][2] * v[i], B + COMP[i][3] * v[i] end
    local a, f = d * math.pi / 2, math.max(v[1], v[2], v[3])
    g.setColor(R, G, B); g.draw(img.rayo, x, y, a, c / 2 / 4, ancho / ih, 0, ih / 2)
    g.setColor(1, 1, 1, .45 * f); g.draw(img.rayo, x, y, a, c / 2 / 4, ancho * .28 / ih, 0, ih / 2)
    -- Un destello que corre enseña hacia dónde va
    local q = (J.t * 1.3 + (b == 0 and .5 or 0)) % 1
    if q < .5 then
      g.setColor(1, 1, 1, .8 * f); pon("brillo", x + dx * c * q, y + dy * c * q, c * .24)
    end
  end
  g.setBlendMode("alpha")
end

function D.tablero(J, op)
  local n = J.n
  local bx, by, c = D.caja(n)
  g.setColor(.0, .02, .07, .42); g.rectangle("fill", bx - 8, by - 8, n.w * c + 16, n.h * c + 16, 18)
  g.setColor(.93, .74, .36, .5); g.setLineWidth(2.5); g.rectangle("line", bx - 8, by - 8, n.w * c + 16, n.h * c + 16, 18)
  g.setColor(.7, .85, 1, .16)
  for x = 1, n.w - 1 do for y = 1, n.h - 1 do g.circle("fill", bx + x * c, by + y * c, 2) end end
  for _, p in ipairs(n.piezas) do
    local x, y = D.centro(n, p)
    isleta(p, x, y, c, op.dobles)
  end
  D.luz(J)
  for i, p in ipairs(n.piezas) do
    local x, y = D.centro(n, p)
    D.pieza(p, x, y, c, J.luz[i], J.t)
  end
  if J.pista then
    local x, y = D.centro(n, n.piezas[J.pista.i])
    local s = math.sin(J.t * 5) * .5 + .5
    gris(1, .5 + s * .5); g.setLineWidth(5); g.circle("line", x, y, c * (.5 + s * .06))
    local px, py = x + c * .42, y - c * .42
    gris(1); g.circle("fill", px, py, 20)
    gris(.1); D.fuente(24); g.printf("×" .. J.pista.n, px - 30, py - 19, 60, "center")
  end
  if J.senal and J.t - J.senal.t < 1.6 then
    local x, y = D.centro(n, n.piezas[J.senal.i])
    local f = (J.t - J.senal.t) / 1.6
    gris(1, 1 - f); g.setLineWidth(6); g.circle("line", x, y, c * (.35 + (f * 3 % 1) * .5))
  end
  for _, cu in ipairs(op.cursores) do
    local p = n.piezas[cu.i]
    if p and not J.hecho then
      local x, y = D.centro(n, p)
      if cu.q then g.setColor(DUENO[cu.q][1], DUENO[cu.q][2], DUENO[cu.q][3], cu.a or 1) else gris(1) end
      g.setLineWidth(5)
      local r, l = c * (cu.q == 2 and .57 or .53), c * .17
      for sx = -1, 1, 2 do for sy = -1, 1, 2 do
        g.line(x + sx * r, y + sy * (r - l), x + sx * r, y + sy * r, x + sx * (r - l), y + sy * r)
      end end
    end
  end
end

-- Concha: el premio de cada nivel
function D.concha(x, y, r, llena)
  if llena then g.setColor(1, 1, 1) else g.setColor(.32, .4, .55, .55) end
  pon("concha", x, y, r * 2.2)
end

return D
