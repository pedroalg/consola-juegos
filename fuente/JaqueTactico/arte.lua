-- Imágenes pintadas: fondos, tablero, piezas, dibujos de las lecciones, paneles de cuero y el búho entrenador.
-- Las crea ../JaqueTactico-herramientas/imagenes.py a partir de las láminas originales.
local Arte = {}
local lg = love.graphics
local A -- app, se recibe en load para no requerirse en círculo

local img, qPieza, qTema, qBuho = {}, {}, {}, {}
local PCEL, BCEL, TW, TH = 288, 400, 480, 322

function Arte.load(app)
  A = app
  local function abre(n, mip)
    local im = lg.newImage("img/" .. n, { mipmaps = mip or false })
    im:setFilter("linear", "linear")
    if mip then im:setMipmapFilter("linear", 0) end
    return im
  end
  img.piezas = abre("piezas.png", true)
  img.buho = abre("buho.png", true)
  img.tablero = abre("tablero.png", true)
  img.temas = abre("temas.jpg", true)
  img.menu = abre("menu.jpg")
  img.mesa = abre("mesa.jpg")
  img.cuero = abre("cuero.png", true)
  img.cuero:setWrap("mirroredrepeat", "mirroredrepeat")
  for t = 1, 6 do
    qPieza[t] = lg.newQuad((t - 1) * PCEL, 0, PCEL, PCEL, img.piezas:getDimensions())
    qPieza[-t] = lg.newQuad((t - 1) * PCEL, PCEL, PCEL, PCEL, img.piezas:getDimensions())
    qBuho[t] = lg.newQuad((t - 1) % 3 * BCEL, math.floor((t - 1) / 3) * BCEL, BCEL, BCEL, img.buho:getDimensions())
  end
  for i = 0, 11 do
    qTema[i + 1] = { (i % 4 * TW + 3) / (4 * TW), (math.floor(i / 4) * TH + 3) / (3 * TH), (TW - 6) / (4 * TW), (TH - 6) / (3 * TH) }
  end
end

-- Fondo a pantalla completa, también fuera de la zona lógica (iPhone alargado, iPad)
function Arte.fondo(nombre, velo)
  local im = img[nombre]
  local w, h = lg.getDimensions()
  local k = math.max(w / im:getWidth(), h / im:getHeight())
  lg.push()
  lg.origin()
  lg.setColor(1, 1, 1)
  lg.draw(im, w / 2, h / 2, 0, k, k, im:getWidth() / 2, im:getHeight() / 2)
  if velo then
    lg.setColor(0.03, 0.04, 0.08, velo)
    lg.rectangle("fill", 0, 0, w, h)
  end
  lg.pop()
end

-- Rectángulo redondeado con textura y degradado vertical ---------------------------
local mallas, nMallas = {}, 0

local function malla(w, h, r, uv)
  local clave = w .. "," .. h .. "," .. r .. "," .. (uv or 0)
  local m = mallas[clave]
  if m then return m end
  if nMallas > 200 then mallas, nMallas = {}, 0 end
  local v = {}
  local function p(x, y)
    local ty = y / h
    local u0, v0, uw, vh = 0, 0, w / 420, h / 420
    if uv then u0, v0, uw, vh = unpack(qTema[uv]) end
    local g = 1.10 - 0.24 * ty
    if uv then g = 1 end
    v[#v + 1] = { x, y, u0 + x / w * uw, v0 + ty * vh, math.min(1, g), math.min(1, g), math.min(1, g), 1 }
  end
  p(w / 2, h / 2)
  local n = 8
  local cs = { { w - r, r, -0.5 }, { w - r, h - r, 0 }, { r, h - r, 0.5 }, { r, r, 1 } }
  for _, c in ipairs(cs) do
    for i = 0, n do
      local a = (c[3] + 0.5 * i / n) * math.pi
      p(c[1] + math.cos(a) * r, c[2] + math.sin(a) * r)
    end
  end
  v[#v + 1] = v[2]
  m = lg.newMesh(v, "fan", "static")
  m:setTexture(uv and img.temas or img.cuero)
  mallas[clave] = m
  nMallas = nMallas + 1
  return m
end

function Arte.cuero(x, y, w, h, r, c, a)
  lg.setColor(c[1], c[2], c[3], a or 1)
  lg.draw(malla(w, h, r), x, y)
end

function Arte.tema(i, x, y, w, h, r)
  lg.setColor(1, 1, 1)
  lg.draw(malla(w, h, r, i), x, y)
end

local ORO = { 0.80, 0.62, 0.30 }

function Arte.borde(x, y, w, h, r, a, grueso)
  lg.setLineWidth(grueso or 2)
  lg.setColor(ORO[1], ORO[2], ORO[3], a or 0.8)
  lg.rectangle("line", x, y, w, h, r, r)
end

function Arte.sombra(x, y, w, h, r, a)
  for i = 1, 4 do
    lg.setColor(0, 0, 0, (a or 0.4) / 4)
    lg.rectangle("fill", x - i * 2, y - i * 2 + 6, w + i * 4, h + i * 4, r + i * 2, r + i * 2)
  end
end

-- Panel principal: cuero azul noche con filete dorado
function Arte.panel(x, y, w, h, r)
  r = r or 22
  Arte.sombra(x, y, w, h, r, 0.55)
  Arte.cuero(x, y, w, h, r, { 0.150, 0.190, 0.290 }, 0.97)
  Arte.borde(x, y, w, h, r, 0.95, 2.5)
  Arte.borde(x + 6, y + 6, w - 12, h - 12, r - 5, 0.28, 1)
end

-- Recuadro hundido dentro de un panel
function Arte.hueco(x, y, w, h, r)
  lg.setColor(0.045, 0.055, 0.10, 0.62)
  lg.rectangle("fill", x, y, w, h, r, r)
  lg.setLineWidth(1.5)
  lg.setColor(0, 0, 0, 0.45)
  lg.rectangle("line", x, y, w, h, r, r)
end

-- Tablero y piezas ------------------------------------------------------------------
function Arte.tablero(x, y, sq)
  local k = sq / 160
  lg.setColor(1, 1, 1)
  lg.draw(img.tablero, x - 88 * k, y - 88 * k, 0, k, k)
end

-- (cx, cy) es el centro de la casilla y size el lado de la pieza
function Arte.pieza(p, cx, cy, size, alpha, alzada)
  alpha = alpha or 1
  local k = size / PCEL
  local pie = cy + size * 0.44
  local d = alzada and size * 0.10 or 0
  lg.setColor(0, 0, 0, (alzada and 0.24 or 0.30) * alpha)
  lg.ellipse("fill", cx + size * 0.04 + d, pie + size * 0.005 + d, size * 0.30, size * 0.085)
  lg.setColor(1, 1, 1, alpha)
  lg.draw(img.piezas, qPieza[p], cx, cy, 0, k, k, PCEL / 2, PCEL / 2)
end

-- Búho entrenador -------------------------------------------------------------------
Arte.CALMA, Arte.FELIZ, Arte.ALARMA, Arte.PIENSA, Arte.IDEA, Arte.CONSUELO = 1, 2, 3, 4, 5, 6
local gesto, desde = nil, 0

-- (cx, base): punto de apoyo; el búho se asoma con un saltito al cambiar de gesto
function Arte.buho(g, cx, base, size)
  local t = love.timer.getTime()
  if g ~= gesto then gesto, desde = g, t end
  local e = math.min(1, (t - desde) / 0.35)
  local salto = math.sin(e * math.pi) * 0.09
  local resp = math.sin(t * 2.1) * 0.008
  local k = size / BCEL
  lg.setColor(1, 1, 1)
  lg.draw(img.buho, qBuho[g], cx, base, 0, k * (1 - salto * 0.4), k * (1 + salto + resp), BCEL / 2, BCEL - 4)
end

-- Gesto según el color del mensaje del entrenador
function Arte.gestoDe(col)
  if col == A.col.good then return Arte.FELIZ end
  if col == A.col.bad then return Arte.ALARMA end
  if col == A.col.gold then return Arte.IDEA end
  return Arte.CALMA
end

return Arte
