-- Utilidades compartidas: escala, fuentes, colores, botones, sonido y progreso.
local Arte = require("arte")
local A = {}
A.W, A.H = 1280, 720
A.scale, A.ox, A.oy = 1, 0, 0
A.mode = "touch" -- "touch" | "keys" | "pad"
A.isMobile = false

A.col = {
  bg = { 0.094, 0.118, 0.173 },
  bg2 = { 0.129, 0.161, 0.231 },
  panel = { 0.157, 0.196, 0.278 },
  panel2 = { 0.204, 0.251, 0.349 },
  text = { 0.93, 0.94, 0.96 },
  dim = { 0.62, 0.67, 0.76 },
  gold = { 0.96, 0.73, 0.26 },
  good = { 0.36, 0.78, 0.50 },
  bad = { 0.91, 0.36, 0.37 },
  blue = { 0.36, 0.62, 0.95 },
  light = { 0.93, 0.89, 0.78 },
  dark = { 0.42, 0.60, 0.50 },
}

local fonts = {}
local dpi = 1
function A.font(size)
  local f = fonts[size]
  if not f then
    f = love.graphics.newFont("font/baloo2-bold.ttf", size, "normal", dpi)
    f:setLineHeight(0.84)
    fonts[size] = f
  end
  return f
end

function A.resize()
  local w, h = love.graphics.getDimensions()
  local sx, sy, sw, sh = 0, 0, w, h
  if love.window.getSafeArea then sx, sy, sw, sh = love.window.getSafeArea() end
  if not sw or sw <= 0 then sx, sy, sw, sh = 0, 0, w, h end
  A.vert = h > w * 1.15 -- de pie: lienzo de 760 de ancho y alto variable, con el tablero arriba y el panel debajo
  if A.vert then
    A.W = 760
    A.scale = math.min(sw / A.W, sh / 1290, 0.95)
    A.H = sh / A.scale
  else
    A.W, A.H = 1280, 720
    A.scale = math.min(sw / A.W, sh / A.H)
  end
  A.ox = sx + (sw - A.W * A.scale) / 2
  A.oy = sy + (sh - A.H * A.scale) / 2
  local nd = math.max(1, math.min(4, A.scale * love.window.getDPIScale()))
  nd = math.ceil(nd * 4) / 4
  if nd ~= dpi then
    dpi = nd
    fonts = {}
  end
end

function A.toLogical(x, y)
  return (x - A.ox) / A.scale, (y - A.oy) / A.scale
end

-- Sitio del tablero y del panel lateral (de pie, debajo) en lecciones, ejercicios y partida
function A.hueco()
  if not A.vert then return 100, 44, 79, 772, 44, 468, 632 end
  local ph = 562
  local py = A.H - ph - 8
  local sq = math.floor(math.min(83, (py - 92 - 14) / 9.1))
  local alto = 9.1 * sq
  return (A.W - 8 * sq) / 2, 92 + (py - 14 - 92 - alto) / 2 + 0.55 * sq, sq, 18, py, A.W - 36, ph
end

-- Botones del pie del panel: dos filas, o una sola con el aparato de pie
function A.pie(lista, px, py, pw)
  if not A.vert then return end
  local w = (pw - 40 - (#lista - 1) * 12) / #lista
  for i, b in ipairs(lista) do b.x, b.y, b.w, b.h = px + 20 + (i - 1) * (w + 12), py + 480, w, 66 end
end

function A.setColor(c, a)
  love.graphics.setColor(c[1], c[2], c[3], a or c[4] or 1)
end

function A.rrect(x, y, w, h, r, c, a)
  A.setColor(c, a)
  love.graphics.rectangle("fill", x, y, w, h, r, r)
end

function A.text(str, x, y, size, c, align, limit)
  love.graphics.setFont(A.font(size))
  A.setColor(c or A.col.text)
  if limit then
    love.graphics.printf(str, x, y, limit, align or "left")
  else
    if align == "center" then x = x - A.font(size):getWidth(str) / 2
    elseif align == "right" then x = x - A.font(size):getWidth(str) end
    love.graphics.print(str, x, y)
  end
end

-- alto de un texto con ajuste de línea
function A.textHeight(str, size, limit)
  local f = A.font(size)
  local _, lines = f:getWrap(str, limit)
  return #lines * f:getHeight() * f:getLineHeight()
end

-- Título dorado con sombra, legible sobre los fondos pintados
function A.title(str, x, y, size, align)
  local f = A.font(size)
  if align == "center" then x = x - f:getWidth(str) / 2 end
  love.graphics.setFont(f)
  local d = math.max(1.5, size * 0.035)
  love.graphics.setColor(0.05, 0.04, 0.09, 0.75)
  for i = 0, 7 do
    love.graphics.print(str, x + math.cos(i * math.pi / 4) * d, y + math.sin(i * math.pi / 4) * d + d)
  end
  love.graphics.setColor(0.72, 0.45, 0.13)
  love.graphics.print(str, x, y + d * 0.7)
  love.graphics.setColor(1.0, 0.82, 0.38)
  love.graphics.print(str, x, y)
end

function A.star(cx, cy, r, filled)
  local pts = {}
  for i = 0, 9 do
    local ang = -math.pi / 2 + i * math.pi / 5
    local rr = (i % 2 == 0) and r or r * 0.45
    pts[#pts + 1] = cx + math.cos(ang) * rr
    pts[#pts + 1] = cy + math.sin(ang) * rr
  end
  if filled then
    A.setColor(A.col.gold)
    -- polígono cóncavo: se dibuja en triángulos desde el centro
    for i = 0, 9 do
      local j = (i + 1) % 10
      love.graphics.polygon("fill", cx, cy, pts[i * 2 + 1], pts[i * 2 + 2], pts[j * 2 + 1], pts[j * 2 + 2])
    end
  else
    A.setColor(A.col.dim, 0.5)
    love.graphics.setLineWidth(2)
    love.graphics.polygon("line", pts)
  end
end

function A.stars(x, y, n, r)
  r = r or 11
  for i = 1, 3 do A.star(x + (i - 1) * r * 2.4, y, r, i <= n) end
end

-- Botones -------------------------------------------------------------------------
-- b = {x,y,w,h,label,id, key=, pad=, style="primary"|"ghost"|nil, disabled=}
local KEYCAP = { a = "Espacio", b = "X", x = "H", y = "N", l = "U", r = "R", pause = "Esc" }
local PADCAP = { a = "A", b = "B", x = "X", y = "Y", l = "LB", r = "RB", pause = "Start" }

function A.hint(action)
  if A.mode == "keys" then return KEYCAP[action] end
  if A.mode == "pad" then return PADCAP[action] end
  return nil
end

function A.drawButton(b, focused)
  local c = { 0.255, 0.320, 0.460 }
  local tc = A.col.text
  if b.style == "primary" then c = { 1.0, 0.76, 0.30 }; tc = { 0.13, 0.11, 0.05 }
  elseif b.style == "good" then c = { 0.40, 0.80, 0.52 }; tc = { 0.05, 0.13, 0.08 }
  elseif b.style == "ghost" then c = { 0.165, 0.205, 0.305 } end
  local a = b.disabled and 0.35 or 1
  if b.pressed then a = a * 0.8 end
  A.rrect(b.x, b.y + 3, b.w, b.h, 14, { 0, 0, 0 }, 0.45 * a)
  Arte.cuero(b.x, b.y, b.w, b.h, 14, c, a)
  Arte.borde(b.x + 1, b.y + 1, b.w - 2, b.h - 2, 13, 0.55 * a, 1.5)
  if focused then
    love.graphics.setLineWidth(4)
    A.setColor({ 1, 1, 1 }, 0.95)
    love.graphics.rectangle("line", b.x - 3, b.y - 3, b.w + 6, b.h + 6, 16, 16)
  end
  local size = b.size or 26
  local f = A.font(size)
  local cap = b.action and A.hint(b.action)
  local label = b.label
  local tw = f:getWidth(label)
  local cw = 0
  if cap then cw = A.font(16):getWidth(cap) + 18 end
  if cap and tw + cw + 26 > b.w then cap = nil end     -- si la tecla no cabe, solo el rótulo
  local tx = b.x + (b.w - tw - (cap and (cw + 10) or 0)) / 2
  love.graphics.setFont(f)
  A.setColor(tc, a)
  love.graphics.print(label, tx, b.y + (b.h - f:getHeight()) / 2)
  if cap then
    local kx = tx + tw + 10
    local ky = b.y + (b.h - 26) / 2
    A.rrect(kx, ky, cw, 26, 7, { 0, 0, 0 }, 0.28 * a)
    love.graphics.setFont(A.font(16))
    A.setColor({ 1, 1, 1 }, 0.9 * a)
    love.graphics.print(cap, kx + 9, ky + (26 - A.font(16):getHeight()) / 2)
  end
end

function A.hit(b, x, y)
  return x >= b.x and x <= b.x + b.w and y >= b.y and y <= b.y + b.h
end

-- Sonido (sintetizado) -----------------------------------------------------------
local snd = {}
local function tone(freqs, dur, vol, kind)
  local rate = 22050
  local n = math.floor(dur * rate)
  local sd = love.sound.newSoundData(n, rate, 16, 1)
  local seg = n / #freqs
  local seed = 12345
  for i = 0, n - 1 do
    local t = i / rate
    local f = freqs[math.min(#freqs, math.floor(i / seg) + 1)]
    local env = math.min(1, i / 60) * math.exp(-4.5 * (i % seg) / seg)
    local v
    if kind == "noise" then
      seed = (seed * 1103515245 + 12345) % 2147483648
      v = ((seed / 2147483648) * 2 - 1) * 0.6 + math.sin(2 * math.pi * f * t) * 0.6
      env = math.exp(-30 * t)
    else
      v = math.sin(2 * math.pi * f * t) + 0.3 * math.sin(4 * math.pi * f * t)
    end
    sd:setSample(i, math.max(-1, math.min(1, v * env * vol)))
  end
  return love.audio.newSource(sd, "static")
end

function A.initSound()
  local ok = pcall(function()
    snd.move = tone({ 180 }, 0.09, 0.5, "noise")
    snd.capture = tone({ 120 }, 0.14, 0.7, "noise")
    snd.ok = tone({ 660, 880, 1320 }, 0.36, 0.28)
    snd.bad = tone({ 196, 147 }, 0.3, 0.3)
    snd.tick = tone({ 520 }, 0.05, 0.18)
    snd.alert = tone({ 880, 1100 }, 0.22, 0.22)
  end)
  if not ok then snd = {} end
end

function A.play(name)
  local s = snd[name]
  if s then s:stop(); s:play() end
end

-- Progreso -----------------------------------------------------------------------
A.save = { stars = {}, best = 0, seen = {} }

function A.loadSave()
  if not love.filesystem.getInfo("progreso.txt") then return end
  local data = love.filesystem.read("progreso.txt")
  if not data then return end
  for line in data:gmatch("[^\n]+") do
    local k, v = line:match("^(%S+)=(%S+)$")
    if k == "best" then A.save.best = tonumber(v) or 0
    elseif k and k:sub(1, 2) == "s:" then A.save.stars[k:sub(3)] = tonumber(v) or 0
    elseif k and k:sub(1, 2) == "l:" then A.save.seen[k:sub(3)] = true end
  end
end

function A.writeSave()
  local t = { "best=" .. A.save.best }
  for k, v in pairs(A.save.stars) do t[#t + 1] = "s:" .. k .. "=" .. v end
  for k in pairs(A.save.seen) do t[#t + 1] = "l:" .. k .. "=1" end
  pcall(love.filesystem.write, "progreso.txt", table.concat(t, "\n"))
end

return A
