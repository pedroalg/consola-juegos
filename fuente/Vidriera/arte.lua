-- Todo lo que se dibuja con imagenes: cristales, roseton, catedral y marcos.
local A = {}
local lg = love.graphics

A.COLORS = {
  { 0.93, 0.27, 0.27 }, -- larga: rubi
  { 0.24, 0.48, 0.95 }, -- cuadrada: cobalto
  { 0.20, 0.74, 0.45 }, -- te: esmeralda
  { 0.98, 0.56, 0.18 }, -- ese: ambar
  { 0.60, 0.36, 0.90 }, -- zeta: amatista
  { 0.98, 0.82, 0.30 }, -- jota: topacio
  { 0.96, 0.47, 0.70 }, -- ele: rosa
}
A.WHITE = 8 -- cristal blanco, para el destello

local glass, shards, petals, frames = {}, {}, {}, {}
local cathedral, rose, sun, dust
local TAU = math.pi * 2

-- El roseton pintado tiene once petalos; los dos dorados de abajo se encienden
-- juntos, asi que hay diez grupos: uno por linea.
local GROUP = { 1, 2, 3, 4, 5, 6, 6, 7, 8, 9, 10 }
local HUB = 0.19 -- radio del sol central

local function image(name)
  local i = lg.newImage("img/" .. name, { mipmaps = true })
  i:setFilter("linear", "linear")
  return i
end

-- Marco de nueve partes: cw x ch es la esquina en la imagen, 8 la tira que se estira,
-- (ix, iy) donde empieza la moldura (las puntas sobresalen) y t su grosor.
local function frame(name, cw, ch, ix, iy, t)
  local img = image(name)
  local w, h = img:getDimensions()
  local xs, ws = { 0, cw, cw + 8 }, { cw, 8, cw }
  local ys, hs = { 0, ch, ch + 8 }, { ch, 8, ch }
  local f = { img = img, cw = cw, ch = ch, ix = ix, iy = iy, t = t, q = {} }
  for r = 1, 3 do
    for c = 1, 3 do f.q[#f.q + 1] = lg.newQuad(xs[c], ys[r], ws[c], hs[r], w, h) end
  end
  return f
end

function A.load()
  for i = 1, 8 do glass[i] = image("cristal" .. i .. ".png") end
  for i = 1, 7 do
    shards[i] = lg.newMesh({ { 1, 0, 0.8, 0.35 }, { -0.7, 0.6, 0.2, 0.6 }, { -0.4, -0.8, 0.3, 0.12 } }, "fan", "static")
    shards[i]:setTexture(glass[i])
  end
  cathedral, rose = image("catedral.jpg"), image("roseton.jpg")
  A.logo = image("rotulo.png")
  frames.board = frame("marco.png", 175, 240, 8, 60, 38)
  frames.panel = frame("panel.png", 150, 210, 8, 51, 33)

  local function point(r, a) return { r * math.cos(a), r * math.sin(a), 0.5 + r / 2 * math.cos(a), 0.5 + r / 2 * math.sin(a) } end
  for i = 1, 11 do
    local v = {}
    for k = 0, 8 do
      local a = -math.pi / 2 + (i - 1.5 + k / 8) * TAU / 11
      v[#v + 1], v[#v + 2] = point(HUB, a), point(0.995, a)
    end
    petals[i] = lg.newMesh(v, "strip", "static")
    petals[i]:setTexture(rose)
  end
  local v = { point(0, 0) }
  for k = 0, 48 do v[#v + 1] = point(HUB, k / 48 * TAU) end
  sun = lg.newMesh(v, "fan", "static")
  sun:setTexture(rose)

  dust = {}
  for i = 1, 46 do
    dust[i] = { x = math.random(), y = math.random(), s = 0.6 + math.random() * 1.6, v = 0.4 + math.random(), p = math.random() * TAU }
  end
end

function A.glass(x, y, s, p, alpha, glow)
  local i = glass[p]
  local w, h = i:getDimensions()
  lg.setColor(1, 1, 1, alpha or 1)
  lg.draw(i, x, y, 0, s / w, s / h)
  if glow and glow > 0 then
    lg.setBlendMode("add")
    lg.setColor(1, 1, 1, glow * (alpha or 1))
    lg.draw(i, x, y, 0, s / w, s / h)
    lg.setBlendMode("alpha")
  end
end

function A.shard(x, y, s, r, p, alpha)
  lg.setColor(1, 1, 1, alpha)
  lg.draw(shards[p], x, y, r, s, s)
  lg.setBlendMode("add")
  lg.setColor(1, 1, 1, alpha * 0.6)
  lg.draw(shards[p], x, y, r, s, s)
  lg.setBlendMode("alpha")
end

-- Roseton: un grupo de petalos encendido por linea. flash (0..1) los enciende todos un momento.
function A.rose(cx, cy, R, lit, t, flash)
  for i = 1, 11 do
    local g = GROUP[i]
    local on = math.max(math.max(0, math.min(1, lit - g + 1)), flash)
    local k = on * (0.60 + 0.06 * math.sin(t * 1.3 + g * 1.7)) + flash * 0.25
    lg.setColor(0.15 + k * 0.85, 0.16 + k * 0.84, 0.25 + k * 0.75)
    lg.draw(petals[i], cx, cy, 0, R, R)
  end
  local k = math.min(1, 0.35 + 0.05 * lit + flash)
  lg.setColor(k, k, k)
  lg.draw(sun, cx, cy, 0, R, R)
end

-- La catedral cubre toda la pantalla; light es el brillo.
function A.cathedral(w, h, light, t)
  local iw, ih = cathedral:getDimensions()
  local s = math.max(w / iw, h / ih)
  local x, y = (w - iw * s) / 2, (h - ih * s) / 2
  lg.setColor(light, light, light)
  lg.draw(cathedral, x, y, 0, s, s)
  -- la luz de las vidrieras respira
  lg.setBlendMode("add")
  lg.setColor(1, 1, 1, light * (0.10 + 0.08 * math.sin(t * 0.8)))
  lg.draw(cathedral, x, y, 0, s, s)
  lg.setBlendMode("alpha")
end

function A.dust(w, h, t)
  local u = math.min(w, h) / 500
  lg.setBlendMode("add")
  for _, d in ipairs(dust) do
    local x = (d.x + math.sin(t * 0.11 * d.v + d.p) * 0.04) * w
    local y = ((d.y - t * 0.012 * d.v) % 1) * h
    local a = 0.22 + 0.18 * math.sin(t * d.v + d.p)
    lg.setColor(1, 0.82, 0.5, a * 0.35)
    lg.circle("fill", x, y, d.s * 2.4 * u, 12)
    lg.setColor(1, 0.9, 0.7, a)
    lg.circle("fill", x, y, d.s * u, 10)
  end
  lg.setBlendMode("alpha")
end

-- Marco cuya moldura exterior coincide con el rectangulo; k es la escala de las esquinas.
-- Devuelve el grosor de la moldura.
function A.frame(name, x, y, w, h, k, light)
  local f = frames[name]
  local cw, ch = f.cw * k, f.ch * k
  x, y, w, h = x - f.ix * k, y - f.iy * k, w + 2 * f.ix * k, h + 2 * f.iy * k
  local xs, sx = { x, x + cw, x + w - cw }, { k, (w - 2 * cw) / 8, k }
  local ys, sy = { y, y + ch, y + h - ch }, { k, (h - 2 * ch) / 8, k }
  light = light or 1
  lg.setColor(light, light, light)
  for i, q in ipairs(f.q) do
    local r, c = math.floor((i - 1) / 3) + 1, (i - 1) % 3 + 1
    lg.draw(f.img, q, xs[c], ys[r], 0, sx[c], sy[r])
  end
  return f.t * k
end

return A
