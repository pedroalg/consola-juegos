local A = require("app")
local Arte = require("arte")
local C = require("chess")
local Bd = require("board")
local L = require("lessons")
local P = require("puzzles")

local M = {}
local S, board, btn
local PX, PY, PW, PH = 772, 44, 468, 632

local themeTitle = {}
for _, th in ipairs(L) do themeTitle[th.id] = th.title end

local function sqList(list)
  if not list then return nil end
  local r = {}
  for i, s in ipairs(list) do r[i] = C.sqFrom(s) end
  return r
end

local function setMsg(title, text, col)
  S.msgTitle, S.msg, S.msgCol = title, text, col
end

local function refresh()
  if S.phase == "play" then board:setMoves(C.legal(S.pos)) else board:setMoves(nil) end
  board.checkSq = C.inCheck(S.pos) and (S.pos.turn == 1 and S.pos.wk or S.pos.bk) or nil
end

local function loadPuzzle(i)
  S.i = i
  local p = S.list[i]
  S.p = p
  S.pos = C.fromFEN(p.fen)
  S.side = S.pos.turn
  board.flip = (S.side == -1)
  board.last, board.anim, board.arrows, board.marks, board.hintSq = nil, nil, nil, nil, nil
  board.cursor = S.side == 1 and 28 or 35
  S.idx, S.errors, S.hints, S.hintLevel = 1, 0, 0, 0
  S.shown, S.phase, S.timer, S.contStep = false, "play", 0, 0
  S.stars = nil
  setMsg(nil, nil, nil)
  refresh()
end

local function shuffle(t)
  for i = #t, 2, -1 do
    local j = love.math.random(i)
    t[i], t[j] = t[j], t[i]
  end
end

function M.coloca()
  board.x, board.y, board.sq, PX, PY, PW, PH = A.hueco()
  btn = {
    hint = { x = PX + 20, y = 524, w = 206, h = 62, label = "Pista", action = "x", size = 24 },
    sol = { x = PX + 242, y = 524, w = 206, h = 62, label = "Solución", action = "l", size = 24 },
    retry = { x = PX + 20, y = 598, w = 206, h = 62, label = "Repetir", action = "r", size = 24, style = "ghost" },
    next = { x = PX + 242, y = 598, w = 206, h = 62, label = "Siguiente", action = "y", size = 24, style = "primary" },
    pause = { x = PX + PW - 64, y = PY + 12, w = 50, h = 46, icon = true },
  }
  A.pie({ btn.hint, btn.sol, btn.retry, btn.next }, PX, PY, PW)
end

function M.enter(args)
  board = Bd.new(100, 44, 79)
  M.coloca()
  S = { mode = args.mode, theme = args.theme, streak = 0 }
  if args.mode == "lesson" then
    S.list = {}
    for _, p in ipairs(P) do
      if p.t == args.theme.id and not p.x then S.list[#S.list + 1] = p end
    end
  else
    S.list = {}
    for _, p in ipairs(P) do
      if p.t ~= "colgada" or love.math.random() < 0.4 then S.list[#S.list + 1] = p end
    end
    shuffle(S.list)
  end
  -- primer ejercicio sin resolver
  local start = 1
  if args.mode == "lesson" then
    for i, p in ipairs(S.list) do
      if (A.save.stars[p.id] or 0) == 0 then start = i; break end
    end
  end
  loadPuzzle(start)
end

local function apply(m)
  A.play(m.cap ~= 0 and "capture" or "move")
  C.make(S.pos, m)
  board:animate(m, m.dragged and 0.01 or 0.2)
  board.arrows, board.hintSq = nil, nil
end

local function solved()
  local p = S.p
  board:setMoves(nil)
  board.checkSq = C.inCheck(S.pos) and (S.pos.turn == 1 and S.pos.wk or S.pos.bk) or nil
  if S.shown then
    S.stars = 0
    setMsg("Solución", p.expl, A.col.gold)
  else
    S.stars = math.max(1, 3 - S.errors - S.hints)
    if S.stars > (A.save.stars[p.id] or 0) then A.save.stars[p.id] = S.stars end
    if S.mode == "train" then
      if S.errors == 0 and S.hints == 0 then
        S.streak = S.streak + 1
        if S.streak > A.save.best then A.save.best = S.streak end
      end
    end
    A.writeSave()
    A.play("ok")
    setMsg(S.stars == 3 and "¡Perfecto!" or "¡Correcto!", p.expl, A.col.good)
  end
  if #p.line == 1 then board.marks = sqList(p.marks) end
  if p.cont and #p.cont > 0 then
    S.phase, S.timer, S.contStep = "cont", 1.3, 0
  else
    S.phase = "done"
  end
end

local function tryMove(m)
  local p = S.p
  local expected = p.line[S.idx]
  local u = C.uci(m)
  local ok = (u == expected)
  if not ok and u:sub(1, 4) == expected:sub(1, 4) then
    local em = C.findUCI(S.pos, expected)
    if em then m, ok = em, true end
  end
  if not ok and S.idx == #p.line and p.mate then
    C.make(S.pos, m)
    if C.inCheck(S.pos) and #C.legal(S.pos) == 0 then ok = true end
    C.unmake(S.pos, m)
  end
  if ok then
    apply(m)
    if S.idx == 1 and #p.line > 1 then board.marks = sqList(p.marks) else board.marks = nil end
    S.idx = S.idx + 1
    if S.idx > #p.line then
      solved()
    else
      S.phase, S.timer = "reply", 0.6
      setMsg("¡Bien!", "Sigue: todavía queda rematar.", A.col.good)
      refresh()
    end
  else
    S.errors = S.errors + 1
    S.streak = 0
    A.play("bad")
    C.make(S.pos, m)
    board:animate(m, m.dragged and 0.01 or 0.2)
    S.undo = m
    S.phase, S.timer = "wrong", 0.9
    board:setMoves(nil)
    local tip = "Repasa los jaques, las capturas y las amenazas."
    if S.errors >= 2 then tip = "Si te atascas, pide una pista." end
    setMsg("No es la mejor jugada", tip, A.col.bad)
  end
end

local function nextPuzzle()
  if S.i < #S.list then
    loadPuzzle(S.i + 1)
  elseif S.mode == "lesson" then
    S.phase = "summary"
    board:setMoves(nil)
  else
    shuffle(S.list)
    loadPuzzle(1)
  end
end

function M.update(dt)
  board:update(dt)
  local p = S.p
  if S.phase == "reply" then
    S.timer = S.timer - dt
    if S.timer <= 0 then
      local m = C.findUCI(S.pos, p.line[S.idx])
      apply(m)
      S.idx = S.idx + 1
      S.phase = "play"
      refresh()
    end
  elseif S.phase == "wrong" then
    S.timer = S.timer - dt
    if S.timer <= 0 then
      C.unmake(S.pos, S.undo)
      board.last, board.anim = nil, nil
      S.phase = "play"
      refresh()
    end
  elseif S.phase == "auto" then
    S.timer = S.timer - dt
    if S.timer <= 0 then
      local m = C.findUCI(S.pos, p.line[S.idx])
      apply(m)
      S.idx = S.idx + 1
      S.timer = 0.9
      if S.idx > #p.line then solved() end
    end
  elseif S.phase == "cont" then
    S.timer = S.timer - dt
    if S.timer <= 0 then
      S.contStep = S.contStep + 1
      local u = p.cont[S.contStep]
      local m = u and C.findUCI(S.pos, u)
      if m then
        board.marks = nil
        apply(m)
        board.checkSq = C.inCheck(S.pos) and (S.pos.turn == 1 and S.pos.wk or S.pos.bk) or nil
        S.timer = 0.9
      end
      if not m or S.contStep >= #p.cont then S.phase = "done" end
    end
  end
  btn.hint.disabled = S.phase ~= "play"
  btn.sol.disabled = S.phase ~= "play"
  btn.next.disabled = not (S.phase == "done" or S.phase == "cont" or S.phase == "summary")
  btn.next.label = S.phase == "summary" and "Academia" or "Siguiente"
end

local function drawPanel()
  local p = S.p
  Arte.panel(PX, PY, PW, PH)
  -- botón de pausa
  local pb = btn.pause
  A.rrect(pb.x, pb.y, pb.w, pb.h, 12, A.col.panel2)
  A.setColor(A.col.text)
  love.graphics.rectangle("fill", pb.x + 16, pb.y + 13, 6, 20, 2, 2)
  love.graphics.rectangle("fill", pb.x + 28, pb.y + 13, 6, 20, 2, 2)

  if S.phase == "summary" then
    local total = 0
    for _, q in ipairs(S.list) do total = total + (A.save.stars[q.id] or 0) end
    Arte.buho(Arte.FELIZ, PX + PW / 2, PY + 128, 160)
    A.text("¡Tema completado!", PX + PW / 2, PY + 128, 40, A.col.gold, "center")
    A.text(S.theme.title, PX + PW / 2, PY + 180, 28, A.col.text, "center")
    A.star(PX + PW / 2 - 60, PY + 270, 26, true)
    A.text(total .. " / " .. (#S.list * 3), PX + PW / 2 - 20, PY + 244, 40, A.col.text)
    A.text("Repite los ejercicios con menos de tres estrellas para fijar el patrón. Ver una táctica rápido es cuestión de repetición.",
      PX + 30, PY + 330, 21, A.col.dim, "center", PW - 60)
    A.drawButton(btn.retry)
    A.drawButton(btn.next, A.mode ~= "touch")
    return
  end

  local head
  if S.mode == "lesson" then
    head = string.upper(S.theme.title) .. "  ·  " .. S.i .. "/" .. #S.list
  else
    head = "ENTRENAMIENTO  ·  RACHA " .. S.streak .. "  ·  MEJOR " .. A.save.best
  end
  A.text(head, PX + 24, PY + 22, 19, A.col.gold)
  -- puntos de progreso
  if S.mode == "lesson" then
    local n = #S.list
    local gap = math.min(26, (PW - 48) / n)
    for i, q in ipairs(S.list) do
      local st = A.save.stars[q.id] or 0
      local cx, cy = PX + 32 + (i - 1) * gap, PY + 66
      if i == S.i then
        A.setColor(A.col.text); love.graphics.circle("fill", cx, cy, 9)
      end
      A.setColor(st > 0 and A.col.good or A.col.bg)
      love.graphics.circle("fill", cx, cy, 6.5)
    end
  end
  -- turno
  local white = S.side == 1
  Bd.drawPiece(white and 6 or -6, PX + 48, PY + 118, 74)
  A.text(white and "Juegan blancas" or "Juegan negras", PX + 86, PY + 100, 32, A.col.text)
  local goal
  if S.mode == "lesson" then
    goal = S.theme.goal
    if p.sub == "mate3" then goal = "Da mate en tres jugadas." end
  else
    if p.mate then goal = "Hay mate en " .. p.n .. (p.n == 1 and " jugada." or " jugadas.")
    else goal = "Encuentra la mejor jugada." end
  end
  A.text(goal, PX + 24, PY + 158, 25, { 0.76, 0.79, 0.86 }, "left", 330)

  -- caja de mensajes
  local bx, by, bw, bh = PX + 20, PY + 204, PW - 40, 262
  local gesto = S.msgTitle and Arte.gestoDe(S.msgCol) or Arte.CALMA
  if S.phase == "auto" or S.phase == "reply" then gesto = Arte.PIENSA end
  Arte.buho(gesto, bx + bw - 62, by + 3, 138)
  Arte.hueco(bx, by, bw, bh, 16)
  if S.msgTitle then
    A.text(S.msgTitle, bx + 18, by + 12, 28, S.msgCol)
    if S.stars and S.stars > 0 then A.stars(bx + bw - 78, by + 32, S.stars, 12) end
    if S.msg and S.msg ~= "" then
      local size = 25
      while size > 17 and A.textHeight(S.msg, size, bw - 36) > bh - 70 do size = size - 1 end
      A.text(S.msg, bx + 18, by + 56, size, { 0.85, 0.87, 0.92 }, "left", bw - 36)
    end
  else
    local help
    if A.mode == "touch" then help = "Toca una pieza y después la casilla de destino, o arrástrala."
    elseif A.mode == "keys" then help = "Mueve el cursor con las flechas. Espacio selecciona la pieza y la suelta."
    else help = "Mueve el cursor con la cruceta. A selecciona la pieza y la suelta." end
    A.text("Tu turno", bx + 18, by + 12, 28, A.col.blue)
    A.text(help .. "\n\nMira primero los jaques, luego las capturas y después las amenazas.", bx + 18, by + 56, 23, { 0.76, 0.79, 0.86 }, "left", bw - 36)
  end
  A.drawButton(btn.hint)
  A.drawButton(btn.sol)
  A.drawButton(btn.retry)
  A.drawButton(btn.next, A.mode ~= "touch" and not btn.next.disabled)
end

function M.draw()
  Arte.fondo("mesa")
  board:draw(S.pos)
  drawPanel()
end

function M.action(act)
  if S.phase == "summary" then
    if act == "a" or act == "y" or act == "b" then A.go("academy")
    elseif act == "r" then loadPuzzle(1) end
    return
  end
  if act == "up" then board:moveCursor(0, 1)
  elseif act == "down" then board:moveCursor(0, -1)
  elseif act == "left" then board:moveCursor(-1, 0)
  elseif act == "right" then board:moveCursor(1, 0)
  elseif act == "a" then
    if S.phase == "done" then nextPuzzle()
    elseif S.phase == "play" then
      board.showCursor = true
      local m = board:tap(board.cursor)
      if m then tryMove(m) end
    end
  elseif act == "b" then
    board:cancel()
  elseif act == "x" then
    if S.phase == "play" then
      local u = S.p.line[S.idx]
      local from, to = C.sqFrom(u:sub(1, 2)), C.sqFrom(u:sub(3, 4))
      S.hintLevel = S.hintLevel + 1
      if S.hintLevel <= 2 then S.hints = S.hints + 1 end
      S.streak = 0
      board.hintSq = from
      if S.hintLevel == 1 then
        setMsg("Pista", "Mueve la pieza marcada. ¿A qué casilla va para crear la amenaza?", A.col.gold)
      else
        board.arrows = { { from, to, "gold" } }
        setMsg("Pista", "Esta es la jugada. Antes de hacerla, piensa por qué funciona.", A.col.gold)
      end
      A.play("tick")
    end
  elseif act == "l" then
    if S.phase == "play" then
      S.shown = true
      S.streak = 0
      S.phase, S.timer = "auto", 0.4
      board:setMoves(nil)
      board.hintSq = nil
    end
  elseif act == "r" then
    loadPuzzle(S.i)
  elseif act == "y" then
    if S.phase == "done" or S.phase == "cont" then nextPuzzle() end
  end
end

function M.pointer(kind, x, y)
  if kind == "down" then
    if A.hit(btn.pause, x, y) then A.pause(); return end
    for _, b in pairs(btn) do
      if b.action and A.hit(b, x, y) and not b.disabled then M.action(b.action); return end
    end
    if S.phase == "play" then
      board.showCursor = false
      local m = board:pointerDown(x, y)
      if m then tryMove(m) end
    end
  elseif kind == "move" then
    board:pointerMove(x, y)
  elseif kind == "up" then
    if S.phase == "play" then
      local m = board:pointerUp(x, y)
      if m then tryMove(m) end
    else
      board.drag = nil
    end
  end
end

function M.pauseItems()
  if S.mode == "lesson" then
    return {
      { label = "Ver la lección", fn = function() A.go("lesson", { theme = S.theme }) end },
      { label = "Academia", fn = function() A.go("academy") end },
    }
  end
  return {}
end

function M._state() return S, board end

return M
