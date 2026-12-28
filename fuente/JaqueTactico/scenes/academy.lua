local A = require("app")
local Arte = require("arte")
local L = require("lessons")
local P = require("puzzles")

local M = {}
local focus = 1
local cards = {}
local COLS = 4
M.back = { x = 1052, y = 32, w = 160, h = 58, label = "Volver", action = "b", size = 24 }

local SUAVE = { 0.84, 0.86, 0.91 }

-- Degradado oscuro con las esquinas inferiores redondeadas
local mallaVelo, veloW, veloH
local function velo(w, h, r)
  if mallaVelo and veloW == w and veloH == h then return mallaVelo end
  veloW, veloH = w, h
  local v = {}
  local function fila(y, a)
    local dx = 0
    if y > h - r then dx = r - math.sqrt(math.max(0, r * r - (y - h + r) ^ 2)) end
    v[#v + 1] = { dx, y, 0, 0, 0.02, 0.03, 0.07, a }
    v[#v + 1] = { w - dx, y, 0, 0, 0.02, 0.03, 0.07, a }
  end
  fila(h * 0.40, 0); fila(h * 0.60, 0.74); fila(h - r, 0.90)
  for i = 1, 8 do fila(h - r + r * i / 8, 0.90) end
  mallaVelo = love.graphics.newMesh(v, "strip", "static")
  return mallaVelo
end

function M.byTheme(id)
  local list = {}
  for _, p in ipairs(P) do
    if p.t == id and not p.x then list[#list + 1] = p end
  end
  return list
end

function M.enter()
  cards = {}
  local x0, y0, w, h, gap = 68, 112, 277, 184, 12
  COLS = 4
  M.back.x, M.back.y, M.back.w, M.back.h, M.back.size = 1052, 32, 160, 58, 24
  if A.vert then
    COLS, x0, y0, w = 2, 30, 116, 344
    h = math.floor(math.min(210, (A.H - y0 - 96) / math.ceil((#L + 1) / COLS) - gap))
    M.back.x, M.back.y, M.back.w, M.back.h, M.back.size = 30, A.H - 86, 700, 74, 32
  end
  for i, th in ipairs(L) do
    local list = M.byTheme(th.id)
    local done, stars = 0, 0
    for _, p in ipairs(list) do
      local s = A.save.stars[p.id] or 0
      if s > 0 then done = done + 1 end
      stars = stars + s
    end
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    cards[i] = { x = x0 + col * (w + gap), y = y0 + row * (h + gap), w = w, h = h, th = th, n = #list, done = done, stars = stars }
  end
  local i = #L + 1
  local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
  cards[i] = { x = x0 + col * (w + gap), y = y0 + row * (h + gap), w = w, h = h, mixed = true }
  if focus > #cards then focus = 1 end
end

M.coloca = M.enter

local function open(c)
  if c.mixed then A.go("puzzle", { mode = "train" }) else A.go("lesson", { theme = c.th }) end
end

function M.draw()
  Arte.fondo("menu", 0.62)
  if A.vert then A.title("Academia de tácticas", 410, 26, 52, "center") else A.title("Academia de tácticas", 112, 26, 52) end
  A.drawButton(M.back)
  for i, c in ipairs(cards) do
    local foc = A.mode ~= "touch" and i == focus
    local complete = c.n and c.n > 0 and c.done == c.n
    Arte.sombra(c.x, c.y, c.w, c.h, 18)
    Arte.tema(i, c.x, c.y, c.w, c.h, 18)
    -- velo inferior para que se lea el texto
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(velo(c.w, c.h, 18), c.x, c.y)
    Arte.borde(c.x + 1, c.y + 1, c.w - 2, c.h - 2, 17, c.mixed and 1 or 0.65, 2)
    if foc then
      love.graphics.setLineWidth(4)
      love.graphics.setColor(1, 1, 1)
      love.graphics.rectangle("line", c.x - 3, c.y - 3, c.w + 6, c.h + 6, 20, 20)
    end
    local tx, abajo = c.x + 18, c.y + c.h
    if c.mixed then
      A.text("Mezcla", tx, abajo - 74, 27, A.col.gold)
      A.text("Todos los temas, al azar", tx, abajo - 38, A.vert and 21 or 16, SUAVE)
    else
      local title, size = i .. ". " .. c.th.title, A.vert and 28 or 23
      while size > 17 and A.font(size):getWidth(title) > c.w - 32 do size = size - 1 end
      A.text(title, tx, abajo - (A.vert and 88 or 80) + ((A.vert and 28 or 23) - size) * 0.8, size, A.col.text)
      local tag = A.vert and 20 or 16
      while tag > 13 and A.font(tag):getWidth(c.th.tag) > c.w - 32 do tag = tag - 1 end
      A.text(c.th.tag, tx, abajo - (A.vert and 52 or 49), tag, SUAVE)
      -- barra de progreso
      local bw = c.w - 84
      A.rrect(tx, abajo - 20, bw, 8, 4, { 1, 1, 1 }, 0.18)
      if c.n > 0 and c.done > 0 then
        A.rrect(tx, abajo - 20, math.max(8, bw * c.done / c.n), 8, 4, complete and A.col.good or A.col.gold)
      end
      A.text(c.done .. "/" .. c.n, c.x + c.w - 16, abajo - 28, 17, complete and A.col.good or A.col.text, "right")
      if c.stars > 0 then
        A.rrect(c.x + 10, c.y + 10, 62, 28, 14, { 0.03, 0.04, 0.08 }, 0.7)
        A.star(c.x + 26, c.y + 24, 9, true)
        A.text(tostring(c.stars), c.x + 40, c.y + 12, 18, A.col.gold)
      end
    end
  end
end

function M.action(act)
  local n = #cards
  if act == "left" then focus = math.max(1, focus - 1); A.play("tick")
  elseif act == "right" then focus = math.min(n, focus + 1); A.play("tick")
  elseif act == "up" then if focus - COLS >= 1 then focus = focus - COLS; A.play("tick") end
  elseif act == "down" then if focus + COLS <= n then focus = focus + COLS; A.play("tick") end
  elseif act == "a" then open(cards[focus])
  elseif act == "b" then A.go("menu") end
end

function M.pointer(kind, x, y)
  if kind ~= "down" then return end
  if A.hit(M.back, x, y) then A.go("menu"); return end
  for i, c in ipairs(cards) do
    if A.hit(c, x, y) then focus = i; open(c); return end
  end
end

return M
