local A = require("app")
local Arte = require("arte")
local C = require("chess")
local Bd = require("board")
local L = require("lessons")
local P = require("puzzles")

local M = {}
local focus = 1
local board, pos, t
local buttons

local function progress()
  local done, total = 0, 0
  for _, p in ipairs(P) do
    if not p.x then
      total = total + 1
      if (A.save.stars[p.id] or 0) > 0 then done = done + 1 end
    end
  end
  return done, total
end

function M.enter()
  board = Bd.new(114, 184, 56)
  t = 0
  pos = C.fromFEN("r3k3/ppp2ppp/8/8/8/8/PPP2PPP/4K3 w - - 0 1")
  pos.b[C.sqFrom("c7")] = C.N
  board.arrows = { { C.sqFrom("c7"), C.sqFrom("e8"), "good" }, { C.sqFrom("c7"), C.sqFrom("a8"), "good" } }
  local done, total = progress()
  buttons = {
    { label = "Academia de tácticas", sub = "Lecciones y ejercicios por tema · " .. done .. "/" .. total, fn = function() A.go("academy") end, style = "primary" },
    { label = "Entrenamiento mixto", sub = "Ejercicios al azar, sin saber el tema · mejor racha " .. A.save.best, fn = function() A.go("puzzle", { mode = "train" }) end },
    { label = "Partida con entrenador", sub = "Juega contra la máquina con avisos y pistas", fn = function() A.go("play") end },
  }
  M.coloca()
end

function M.coloca()
  for i, b in ipairs(buttons) do
    if A.vert then b.x, b.y, b.w, b.h = 40, A.H - 402 + (i - 1) * 128, 680, 116
    else b.x, b.y, b.w, b.h = 690, 270 + (i - 1) * 124, 500, 104 end
  end
  if A.vert then
    -- el tablero llena lo que queda entre el título y los botones; el búho se asoma encima
    local alto = A.H - 402 - 40 - 370
    board.sq = math.min(66, math.floor(alto / 8.6))
    board.x, board.y = 380 - board.sq * 4, 400 + (alto - 8.6 * board.sq) / 2
  else board.x, board.y, board.sq = 114, 184, 56 end
end

function M.update(dt) t = t + dt end

function M.draw()
  Arte.fondo("menu", 0.18)
  Arte.buho(t % 9 < 6 and Arte.CALMA or Arte.IDEA, A.vert and 380 or 338, board.y + board.sq / 2, 214)
  board:draw(pos)
  if A.vert then
    A.title("Jaque Táctico", 380, 66, 100, "center")
    A.text("Aprende a ver las jugadas que ganan", 380, 182, 34, { 0.86, 0.87, 0.92 }, "center")
  else
    A.title("Jaque Táctico", 690, 60, 84)
    A.text("Aprende a ver las jugadas que ganan", 694, 164, 28, { 0.86, 0.87, 0.92 })
  end
  for i, b in ipairs(buttons) do
    local foc = A.mode ~= "touch" and i == focus
    local prim = b.style == "primary"
    Arte.sombra(b.x, b.y, b.w, b.h, 18)
    Arte.cuero(b.x, b.y, b.w, b.h, 18, prim and { 1.0, 0.76, 0.30 } or { 0.205, 0.260, 0.385 })
    Arte.borde(b.x + 1, b.y + 1, b.w - 2, b.h - 2, 17, 0.8, 2)
    if foc then
      love.graphics.setLineWidth(4)
      love.graphics.setColor(1, 1, 1)
      love.graphics.rectangle("line", b.x - 3, b.y - 3, b.w + 6, b.h + 6, 20, 20)
    end
    A.text(b.label, b.x + 26, b.y + 12, A.vert and 42 or 36, prim and { 0.13, 0.11, 0.05 } or A.col.text)
    A.text(b.sub, b.x + 26, b.y + (A.vert and 68 or 62), A.vert and 25 or 19, prim and { 0.3, 0.22, 0.06 } or { 0.74, 0.78, 0.86 })
  end
  if A.vert then return end
  local help = "Toca una opción"
  if A.mode == "keys" then help = "Flechas para elegir · Espacio o Intro para entrar"
  elseif A.mode == "pad" then help = "Cruceta para elegir · A para entrar" end
  A.text(help, 940, 660, 20, { 0.80, 0.80, 0.82 }, "center")
  A.text("La horquilla: un caballo, dos objetivos", 338, 662, 20, { 0.86, 0.84, 0.80 }, "center")
end

function M.action(act)
  if act == "up" then focus = (focus - 2) % #buttons + 1; A.play("tick")
  elseif act == "down" then focus = focus % #buttons + 1; A.play("tick")
  elseif act == "a" then buttons[focus].fn() end
end

function M.pointer(kind, x, y)
  if kind ~= "down" then return end
  for i, b in ipairs(buttons) do
    if A.hit(b, x, y) then focus = i; b.fn(); return end
  end
end

return M
