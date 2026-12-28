-- Aspecto en «modo gris»: formas simples y grises, y color solo en la luz (y en lo que la pide).
local bit = require "bit"
local M = require "motor"
local g = love.graphics
local D = {}

local COMP = { { 1, .22, .2 }, { .1, .85, .3 }, { .2, .42, 1 } }
local DUENO = { { 1, .45, .42 }, { .45, .62, 1 } }
D.DUENO = DUENO
local fuentes = {}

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

function P.espejo(p, c)
  g.push(); g.rotate(-math.pi / 4 + p.ang * math.pi / 2)
  gris(.35); g.rectangle("fill", -c * .4, -c * .075, c * .8, c * .15, c * .05)
  gris(.86); g.rectangle("fill", -c * .37, -c * .04, c * .74, c * .08, c * .03)
  g.pop()
end

function P.medio(p, c)
  g.push(); g.rotate(-math.pi / 4 + p.ang * math.pi / 2)
  gris(.35); g.rectangle("fill", -c * .4, -c * .075, c * .8, c * .15, c * .05)
  gris(.8)
  for i = -2, 2 do g.rectangle("fill", i * c * .155 - c * .05, -c * .045, c * .1, c * .09, c * .02) end
  g.pop()
end

function P.prisma(p, c)
  g.push(); g.rotate(p.ang * math.pi / 2)
  gris(.42); g.polygon("fill", c * .27, -c * .27, c * .27, c * .27, -c * .27, c * .27, -c * .27, -c * .27)
  gris(.58); g.polygon("fill", c * .2, -c * .2, c * .2, c * .2, -c * .22, 0)
  for l = 0, 3 do
    g.push(); g.rotate(l * math.pi / 2)
    if l == 0 then gris(1) else D.color(2 ^ (l - 1)) end
    g.rectangle("fill", c * .24, -c * .25, c * .1, c * .5, c * .03)
    g.pop()
  end
  g.pop()
end

function P.lente(p, c)
  g.push(); g.rotate(p.ang * math.pi / 2)
  gris(.42); g.circle("fill", 0, 0, c * .3)
  gris(.72); g.ellipse("fill", -c * .02, 0, c * .13, c * .27)
  gris(.95); flecha(c * .33, 0, c * .11)
  g.pop()
end

function P.vidrio(p, c)
  gris(.4); g.rectangle("line", -c * .3, -c * .3, c * .6, c * .6, c * .06)
  D.color(p.c, .4); g.rectangle("fill", -c * .3, -c * .3, c * .6, c * .6, c * .06)
  D.color(p.c); g.setLineWidth(c * .05); g.rectangle("line", -c * .3, -c * .3, c * .6, c * .6, c * .06)
end

function P.faro(p, c)
  if M.gira(p) then
    gris(.62); g.setLineWidth(c * .035)
    for k = 0, 3 do g.arc("line", "open", 0, 0, c * .43, k * math.pi / 2 + .35, (k + 1) * math.pi / 2 - .35) end
  end
  gris(.5); g.circle("fill", 0, 0, c * .33)
  gris(.3); g.circle("fill", 0, 0, c * .24)
  g.push(); g.rotate(p.ang * math.pi / 2)
  D.color(p.c); g.arc("fill", 0, 0, c * .33, -.6, .6); g.circle("fill", 0, 0, c * .16)
  g.pop()
  gris(1, .75); g.circle("fill", 0, 0, c * .07)
end

function P.barco(p, c, luz, t)
  local ok = luz == p.c
  g.translate(0, math.sin(t * 1.6 + p.x) * c * .015)
  if ok then
    g.setBlendMode("add"); D.color(p.c, .16)
    for k = 1, 3 do g.circle("fill", 0, 0, c * (.36 + k * .09)) end
    g.setBlendMode("alpha")
  end
  gris(ok and .75 or .42)
  g.polygon("fill", -c * .36, c * .12, c * .36, c * .12, c * .22, c * .3, -c * .22, c * .3)
  local vela = { -c * .22, c * .07, c * .26, c * .07, c * .02, -c * .4 }
  if ok then D.color(p.c) else gris(.2) end
  g.polygon("fill", vela)
  D.color(p.c); g.setLineWidth(c * .045); g.setLineJoin("bevel"); g.polygon("line", vela)
  if not ok then D.marcas(p.c, luz, 0, c * .4, c * .06) end
end

function P.gaviota(p, c, luz, t)
  local despierta = luz > 0
  gris(despierta and .95 or .5)
  g.ellipse("fill", 0, c * .08, c * .26, c * .15)
  g.circle("fill", c * .2, despierta and -c * .12 or c * .02, c * .11)
  gris(despierta and .7 or .36)
  if despierta then g.polygon("fill", -c * .05, c * .05, -c * .3, -c * .32, -c * .28, c * .08)
  else g.ellipse("fill", -c * .06, c * .07, c * .16, c * .08) end
  D.fuente(math.floor(c * .3))
  if despierta then gris(1); g.print("!", -c * .02, -c * .5)
  else
    for k = 0, 1 do
      local f = (t * .4 + k * .5) % 1
      gris(.75, math.sin(f * math.pi)); g.print("z", c * .02 + f * c * .12, -c * .2 - f * c * .25, 0, .6 + f * .4)
    end
  end
end

function P.roca(p, c)
  gris(.34); g.polygon("fill", -c * .4, c * .3, -c * .3, -c * .1, -c * .05, -c * .33, c * .25, -c * .2, c * .4, c * .3)
  gris(.42); g.polygon("fill", -c * .05, -c * .33, c * .25, -c * .2, c * .1, c * .05)
end

function D.pieza(p, x, y, c, luz, t)
  g.push(); g.translate(x, y)
  P[p.k](p, c, luz or 0, t or 0)
  g.pop()
end

-- Isleta donde va cada pieza que se gira: redonda la del 1, cuadrada la del 2, así no depende del color
local function isleta(p, x, y, c, dobles)
  if not M.gira(p) then return end
  local r = c * (.46 + (p.golpe or 0) * .04)
  local function forma(m)
    if p.d == 2 and dobles then g.rectangle(m, x - r, y - r, r * 2, r * 2, c * .08) else g.circle(m, x, y, r) end
  end
  gris(.235); forma("fill")
  g.setLineWidth(c * .035)
  if dobles and p.d then g.setColor(DUENO[p.d]) else gris(.4) end
  forma("line")
end

function D.luz(J)
  local n = J.n
  local bx, by, c = D.caja(n)
  g.setBlendMode("add")
  for k, v in pairs(J.haz) do
    local key, b = math.floor(k / 2), k % 2
    local cas, d = math.floor(key / 4), key % 4
    local x = bx + ((cas - 1) % n.w + .5) * c
    local y = by + (math.floor((cas - 1) / n.w) + .5) * c
    local dx, dy = M.DX[d] * c / 2, M.DY[d] * c / 2
    local x1, y1, x2, y2
    if b == 0 then x1, y1, x2, y2 = x - dx, y - dy, x, y else x1, y1, x2, y2 = x, y, x + dx, y + dy end
    -- Dos luces de frente por el mismo sitio no se mezclan: se dibujan una al lado de la otra
    if J.haz[(cas * 4 + (d + 2) % 4) * 2 + 1 - b] then
      local ox, oy = -M.DY[d] * c * .05, M.DX[d] * c * .05
      x1, y1, x2, y2 = x1 + ox, y1 + oy, x2 + ox, y2 + oy
    end
    local R, G, B = 0, 0, 0
    for i = 1, 3 do R, G, B = R + COMP[i][1] * v[i], G + COMP[i][2] * v[i], B + COMP[i][3] * v[i] end
    g.setColor(R, G, B, .1); g.setLineWidth(c * .3); g.line(x1, y1, x2, y2)
    g.setColor(R, G, B, .22); g.setLineWidth(c * .15); g.line(x1, y1, x2, y2)
    g.setColor(R, G, B, .9); g.setLineWidth(c * .055); g.line(x1, y1, x2, y2)
    -- Un destello que corre enseña hacia dónde va
    local f = (J.t * 1.6 + (b == 0 and .5 or 0)) % 1
    if f < .5 then
      g.setColor(1, 1, 1, .6 * math.max(v[1], v[2], v[3]))
      g.circle("fill", x1 + (x2 - x1) * f * 2, y1 + (y2 - y1) * f * 2, c * .035)
    end
  end
  g.setBlendMode("alpha")
end

function D.tablero(J, op)
  local n = J.n
  local bx, by, c = D.caja(n)
  gris(.13); g.rectangle("fill", bx - 8, by - 8, n.w * c + 16, n.h * c + 16, 18)
  gris(.2)
  for x = 0, n.w do for y = 0, n.h do g.circle("fill", bx + x * c, by + y * c, 2) end end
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
  local pts = { x, y + r * .8 }
  for i = 0, 8 do
    local a = math.pi + math.pi * i / 8
    pts[#pts + 1], pts[#pts + 2] = x + math.cos(a) * r, y + math.sin(a) * r * .9
  end
  if llena then gris(.93) else gris(.3) end
  g.polygon("fill", pts)
  gris(llena and .5 or .2); g.setLineWidth(r * .1)
  for i = 1, 3 do local a = math.pi + math.pi * i / 4; g.line(x, y + r * .6, x + math.cos(a) * r * .85, y + math.sin(a) * r * .75) end
end

return D
