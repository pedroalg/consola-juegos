local A = require("app")
local Bd = require("board")
local L = require("lessons")
local P = require("puzzles")

local M = {}
local focus = 1
local cards = {}
local COLS = 4
M.back = { x = 1052, y = 44, w = 160, h = 58, label = "Volver", action = "b", size = 24 }

function M.byTheme(id)
  local list = {}
  for _, p in ipairs(P) do
    if p.t == id and not p.x then list[#list + 1] = p end
  end
  return list
end

function M.enter()
  cards = {}
  local x0, y0, w, h, gap = 68, 138, 275, 168, 15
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

local function open(c)
  if c.mixed then A.go("puzzle", { mode = "train" }) else A.go("lesson", { theme = c.th }) end
end

function M.draw()
  love.graphics.setColor(A.col.bg)
  love.graphics.rectangle("fill", -2000, -2000, 6000, 6000)
  A.text("Academia de tácticas", 112, 34, 52, A.col.gold)
  A.drawButton(M.back)
  for i, c in ipairs(cards) do
    local foc = A.mode ~= "touch" and i == focus
    local complete = c.n and c.n > 0 and c.done == c.n
    A.rrect(c.x, c.y + 4, c.w, c.h, 18, { 0, 0, 0 }, 0.25)
    A.rrect(c.x, c.y, c.w, c.h, 18, c.mixed and A.col.panel2 or A.col.panel)
    if foc then
      love.graphics.setLineWidth(4)
      love.graphics.setColor(1, 1, 1)
      love.graphics.rectangle("line", c.x - 3, c.y - 3, c.w + 6, c.h + 6, 20, 20)
    end
    if c.mixed then
      Bd.drawPiece(6, c.x + 44, c.y + 48, 62)
      A.text("Mezcla", c.x + 84, c.y + 26, 30, A.col.gold)
      A.text("Ejercicios de todos los temas, al azar y sin decirte cuál es.", c.x + 20, c.y + 86, 17, A.col.dim, "left", c.w - 40)
    else
      Bd.drawPiece(c.th.icon, c.x + 44, c.y + 48, 62)
      local title = i .. ". " .. c.th.title
      local one = A.font(24):getWidth(title) <= c.w - 96
      A.text(title, c.x + 84, c.y + (one and 30 or 18), one and 24 or 21, A.col.text, "left", c.w - 96)
      A.text(c.th.tag, c.x + 20, c.y + 86, 17, A.col.dim, "left", c.w - 90)
      -- barra de progreso
      local bw = c.w - 40
      A.rrect(c.x + 20, c.y + c.h - 30, bw, 10, 5, A.col.bg)
      if c.n > 0 and c.done > 0 then
        A.rrect(c.x + 20, c.y + c.h - 30, bw * c.done / c.n, 10, 5, complete and A.col.good or A.col.gold)
      end
      A.text(c.done .. "/" .. c.n, c.x + c.w - 20, c.y + c.h - 60, 18, complete and A.col.good or A.col.dim, "right")
      if c.stars > 0 then
        A.star(c.x + 30, c.y + c.h - 47, 9, true)
        A.text(tostring(c.stars), c.x + 44, c.y + c.h - 60, 18, A.col.gold)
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
