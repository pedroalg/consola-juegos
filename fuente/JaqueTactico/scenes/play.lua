-- Partida contra la máquina con entrenador: avisa de tácticas disponibles y de errores graves.
local A = require("app")
local Arte = require("arte")
local C = require("chess")
local Bd = require("board")

local M = {}
local G, board, btn
local PX, PY, PW, PH = 772, 44, 468, 632
local LEVELS = { "Fácil", "Medio", "Difícil" }
local setup = { row = 4, color = 1, level = 2, coach = 1 }
local chips = {}
local SUAVE = { 0.80, 0.83, 0.89 }

local function coachMsg(title, text, col)
  G.msgTitle, G.msg, G.msgCol = title, text, col
end

local function rebuild()
  G.pos = C.fromFEN(C.START)
  G.keys = {}
  for _, h in ipairs(G.hist) do
    C.make(G.pos, h.m)
    local k = C.key(G.pos)
    G.keys[k] = (G.keys[k] or 0) + 1
  end
  local last = G.hist[#G.hist]
  board.last = last and { last.m.from, last.m.to } or nil
  board.anim = nil
end

local function updateCheck()
  board.checkSq = C.inCheck(G.pos) and (G.pos.turn == 1 and G.pos.wk or G.pos.bk) or nil
end

local function gameOver(legal)
  local st = C.status(G.pos, legal)
  if not st and (G.keys[C.key(G.pos)] or 0) >= 3 then st = "repeticion" end
  if not st then return false end
  G.phase = "over"
  G.job = nil
  board:setMoves(nil)
  if st == "mate" then
    if G.pos.turn == G.human then
      coachMsg("Jaque mate", "Esta vez gana la máquina. Revisa en qué momento perdiste material: casi siempre empieza ahí.", A.col.bad)
      A.play("bad")
    else
      coachMsg("¡Jaque mate!", "Has ganado la partida. ¡Enhorabuena!", A.col.good)
      A.play("ok")
    end
  elseif st == "ahogado" then
    coachMsg("Tablas", "Rey ahogado: quien mueve no está en jaque pero no tiene jugadas legales.", A.col.gold)
  elseif st == "50" then
    coachMsg("Tablas", "Cincuenta jugadas sin capturas ni movimientos de peón.", A.col.gold)
  elseif st == "material" then
    coachMsg("Tablas", "No queda material suficiente para dar mate.", A.col.gold)
  else
    coachMsg("Tablas", "La misma posición se ha repetido tres veces.", A.col.gold)
  end
  return true
end

local startAI

local function startHuman()
  local legal = C.legal(G.pos)
  updateCheck()
  if gameOver(legal) then return end
  G.phase = "human"
  G.gen = G.gen + 1
  G.best, G.tactic, G.wantHint = nil, false, false
  board:setMoves(legal)
  board.arrows, board.hintSq = nil, nil
  local gen = G.gen
  local snap = C.clone(G.pos)
  G.job = coroutine.create(function()
    local m, sc = C.search(snap, { depth = 3, co = true })
    if gen ~= G.gen then return end
    local static = C.evaluate(snap)
    local q = C.quiet(snap)
    G.best = { m = m, sc = sc, static = static }
    if m and setup.coach == 1 and #G.hist >= 2 then
      if sc > C.MATE - 100 then
        local n = math.floor((C.MATE - sc + 1) / 2)
        G.tactic = true
        coachMsg("¡Hay mate!", "Tienes mate en " .. n .. (n == 1 and " jugada" or " jugadas") .. ". Búscalo empezando por los jaques.", A.col.gold)
        A.play("alert")
      elseif sc - static >= 180 then
        G.tactic = true
        if q - static >= 180 then
          coachMsg("¡Oportunidad!", "Hay una captura que gana material. Mira qué piezas rivales están sin defensa o mal defendidas.", A.col.gold)
        else
          coachMsg("¡Hay una táctica!", "Tienes una jugada que gana material en dos tiempos. Repasa jaques, capturas y amenazas.", A.col.gold)
        end
        A.play("alert")
      end
    end
    if G.wantHint and m then board.arrows = { { m.from, m.to, "gold" } } end
  end)
end

local function pushMove(m, legal)
  local san = C.san(G.pos, m, legal)
  A.play(m.cap ~= 0 and "capture" or "move")
  C.make(G.pos, m)
  G.hist[#G.hist + 1] = { m = m, san = san }
  local k = C.key(G.pos)
  G.keys[k] = (G.keys[k] or 0) + 1
  board:animate(m, m.dragged and 0.01 or 0.22)
  board.arrows, board.hintSq = nil, nil
  updateCheck()
  return san
end

function startAI()
  local legal = C.legal(G.pos)
  updateCheck()
  if gameOver(legal) then return end
  G.phase = "ai"
  G.gen = G.gen + 1
  G.aiMove, G.aiTimer = nil, 0.55
  board:setMoves(nil)
  local gen = G.gen
  local snap = C.clone(G.pos)
  local level = setup.level
  G.job = coroutine.create(function()
    local m
    if level == 3 then
      m = C.search(snap, { depth = 4, time = 3, co = true })
    else
      local list = C.scoreAll(snap, level, true)
      local margin = (level == 1) and 70 or 25
      local n = 0
      for i, e in ipairs(list) do
        if e.sc >= list[1].sc - margin then n = i end
      end
      if level == 1 and love.math.random() < 0.22 then n = math.max(n, math.ceil(#list / 2)) end
      m = list[love.math.random(n)].m
    end
    if gen ~= G.gen then return end
    G.aiMove = m
  end)
end

local function humanMoved(m)
  local before = C.clone(G.pos)
  local prevBest, wasTactic = G.best, G.tactic
  local legal = board.moves
  board:setMoves(nil)
  local san = pushMove(m, legal)
  G.gen = G.gen + 1
  G.tactic = false
  if setup.coach ~= 1 then
    coachMsg(nil)
    startAI()
    return
  end
  G.phase = "check"
  local gen = G.gen
  local after = C.clone(G.pos)
  G.job = coroutine.create(function()
    local best = prevBest
    if not best then
      local bm, bsc = C.search(before, { depth = 3, co = true })
      best = { m = bm, sc = bsc, static = C.evaluate(before) }
    end
    if gen ~= G.gen then return end
    local same = best.m and best.m.from == m.from and best.m.to == m.to
    if same then
      if wasTactic then coachMsg("¡Bien visto!", san .. " era la jugada. Así se castigan los descuidos.", A.col.good); A.play("ok")
      else coachMsg(nil) end
      startAI()
      return
    end
    local rm, rsc = C.search(after, { depth = 2, co = true })
    if gen ~= G.gen then return end
    local mine = -(rsc or 0)
    local drop = best.sc - mine
    if rm and drop >= 190 and #C.legal(after) > 0 then
      G.phase = "warn"
      local rsan = C.san(after, rm)
      board.arrows = { { rm.from, rm.to, "bad" } }
      local pts = math.max(1, math.floor(drop / 100 + 0.5))
      if rsc > C.MATE - 100 then
        coachMsg("¡Cuidado!", "Con " .. san .. " te dan mate: empieza con " .. rsan .. ". ¿Rectificas?", A.col.bad)
      elseif mine < best.static - 120 then
        coachMsg("¡Cuidado!", "Tras " .. san .. " tu rival tiene " .. rsan .. " y pierdes material (unos " .. pts .. (pts == 1 and " punto" or " puntos") .. "). ¿Rectificas?", A.col.bad)
      else
        coachMsg("Había algo mejor", "Con " .. san .. " dejas escapar una jugada que ganaba unos " .. pts .. (pts == 1 and " punto" or " puntos") .. ". ¿Quieres buscarla?", A.col.gold)
      end
      A.play("alert")
      return
    end
    if wasTactic and drop < 60 then coachMsg("¡Bien visto!", "Has aprovechado la ocasión.", A.col.good)
    else coachMsg(nil) end
    startAI()
  end)
end

local function undo(n)
  if #G.hist < n then return end
  for _ = 1, n do table.remove(G.hist) end
  G.gen = G.gen + 1
  G.job = nil
  rebuild()
  coachMsg(nil)
  if G.pos.turn == G.human then startHuman() else startAI() end
end

local function newGame()
  G = { hist = {}, keys = {}, gen = 0, human = setup.color == 1 and 1 or -1, phase = "human" }
  G.pos = C.fromFEN(C.START)
  board.flip = (G.human == -1)
  board.last, board.anim, board.arrows, board.marks, board.hintSq, board.checkSq = nil, nil, nil, nil, nil, nil
  board.cursor = G.human == 1 and 12 or 52
  coachMsg("Empieza la partida", "Desarrolla tus piezas, enroca pronto y, antes de cada jugada, comprueba que no dejas nada colgado.", A.col.blue)
  if G.human == 1 then startHuman() else startAI() end
end

-- De pie, los ajustes bajan al centro y Empezar y Volver quedan al pie
local setupY = 0
local function layoutSetup()
  chips = {}
  setupY = A.vert and A.H / 2 - 330 or 0
  local function row(r, y, labels, field)
    local w, gap = 190, 14
    local total = #labels * w + (#labels - 1) * gap
    local x0 = A.W / 2 - total / 2
    for i, l in ipairs(labels) do
      chips[#chips + 1] = { x = x0 + (i - 1) * (w + gap), y = y + setupY, w = w, h = 60, label = l, row = r, val = i, field = field }
    end
  end
  row(1, 232, { "Blancas", "Negras" }, "color")
  row(2, 352, LEVELS, "level")
  row(3, 472, { "Sí", "No" }, "coach")
  chips[#chips + 1] = { x = 470, y = 580, w = 340, h = 72, label = "Empezar", row = 4, start = true }
  chips[#chips + 1] = { x = 1052, y = 44, w = 160, h = 58, label = "Volver", back = true, action = "b", size = 24 }
  if A.vert then
    local e, v = chips[#chips - 1], chips[#chips]
    e.x, e.y, e.w, e.h, e.size = 30, A.H - 206, 700, 104, 38
    v.x, v.y, v.w, v.h, v.size = 30, A.H - 86, 700, 74, 32
  end
end

function M.coloca()
  board.x, board.y, board.sq, PX, PY, PW, PH = A.hueco()
  btn = {
    hint = { x = PX + 20, y = 524, w = 206, h = 62, label = "Pista", action = "x", size = 24 },
    undo = { x = PX + 242, y = 524, w = 206, h = 62, label = "Deshacer", action = "l", size = 24 },
    new = { x = PX + 20, y = 598, w = 428, h = 62, label = "Nueva partida", action = "r", size = 24, style = "ghost" },
    fix = { x = PX + 36, y = 440, w = 190, h = 54, label = "Rectificar", action = "a", size = 22, style = "primary" },
    keep = { x = PX + 242, y = 440, w = 190, h = 54, label = "Seguir", action = "b", size = 22 },
    pause = { x = PX + PW - 64, y = PY + 12, w = 50, h = 46 },
  }
  A.pie({ btn.hint, btn.undo, btn.new }, PX, PY, PW)
  layoutSetup()
end

function M.enter()
  board = Bd.new(100, 44, 79)
  M.coloca()
  G = nil
  setup.row = 4
end

function M.update(dt)
  if not G then return end
  board:update(dt)
  if G.job then
    local t0 = love.timer.getTime()
    repeat
      local job = G.job
      local ok, err = coroutine.resume(job)
      if not ok then error(tostring(err) .. "\n" .. debug.traceback(job)) end
      if coroutine.status(job) == "dead" then
        if G.job == job then G.job = nil end
        break
      end
    until love.timer.getTime() - t0 > 0.008 or G.job ~= job
  end
  if G.phase == "ai" then
    G.aiTimer = G.aiTimer - dt
    if G.aiMove and G.aiTimer <= 0 then
      local m = C.findUCI(G.pos, C.uci(G.aiMove))
      G.aiMove = nil
      pushMove(m, C.legal(G.pos))
      startHuman()
    end
  end
  btn.hint.disabled = G.phase ~= "human"
  btn.undo.disabled = not ((G.phase == "human" or G.phase == "over") and #G.hist >= 1)
end

local function drawSetup()
  Arte.fondo("menu", 0.45)
  local cx = A.W / 2
  if A.vert then
    Arte.buho(Arte.CALMA, cx, 168 + setupY + 14, 270)
    A.title("Partida con entrenador", cx, 110, 58, "center")
  else
    Arte.buho(Arte.CALMA, 1124, 560, 250)
    A.title("Partida con entrenador", 112, 34, 52)
  end
  Arte.panel(cx - 350, 168 + setupY, 700, 390, 26)
  A.text("Tu color", cx, 192 + setupY, 26, SUAVE, "center")
  A.text("Nivel de la máquina", cx, 312 + setupY, 26, SUAVE, "center")
  A.text("Avisos del entrenador (tácticas y errores)", cx, 432 + setupY, 26, SUAVE, "center")
  for _, c in ipairs(chips) do
    if c.back then
      A.drawButton(c)
    else
      local on = c.field and setup[c.field] == c.val
      local foc = A.mode ~= "touch" and setup.row == c.row and (c.start or on)
      c.style = (c.start and "primary") or (on and "good") or nil
      A.drawButton(c, foc)
    end
  end
  local help = ""
  if A.mode == "keys" then help = "Flechas para elegir · Espacio para empezar"
  elseif A.mode == "pad" then help = "Cruceta para elegir · A para empezar" end
  if not A.vert then A.text(help, 640, 668, 20, SUAVE, "center") end
end

local function drawPanel()
  Arte.panel(PX, PY, PW, PH)
  local pb = btn.pause
  A.rrect(pb.x, pb.y, pb.w, pb.h, 12, A.col.panel2)
  A.setColor(A.col.text)
  love.graphics.rectangle("fill", pb.x + 16, pb.y + 13, 6, 20, 2, 2)
  love.graphics.rectangle("fill", pb.x + 28, pb.y + 13, 6, 20, 2, 2)
  A.text("PARTIDA  ·  NIVEL " .. string.upper(LEVELS[setup.level]), PX + 24, PY + 22, 19, A.col.gold)
  local status
  if G.phase == "human" then status = "Tu turno"
  elseif G.phase == "ai" then status = "Piensa la máquina" .. string.rep(".", 1 + math.floor(love.timer.getTime() * 3) % 3)
  elseif G.phase == "over" then status = "Fin de la partida"
  elseif G.phase == "warn" then status = "Un momento..."
  else status = "Tu entrenador mira la jugada" end
  A.text(status, PX + 24, PY + 52, 32, A.col.text)
  local mat = C.material(G.pos) * G.human
  local ms = mat == 0 and "Material igualado" or ("Material: " .. (mat > 0 and "+" or "") .. mat)
  A.text(ms, PX + 24, PY + 96, 20, mat > 0 and A.col.good or (mat < 0 and A.col.bad or SUAVE))

  -- lista de jugadas (últimas 5 filas)
  local bx, by, bw = PX + 20, PY + 132, PW - 40
  Arte.hueco(bx, by, bw, 132, 14)
  local rows = math.ceil(#G.hist / 2)
  local first = math.max(1, rows - 4)
  local y = by + 6
  for r = first, rows do
    local w, b = G.hist[r * 2 - 1], G.hist[r * 2]
    A.text(r .. ".", bx + 16, y, 20, A.col.dim)
    A.text(w.san, bx + 70, y, 20, A.col.text)
    if b then A.text(b.san, bx + 230, y, 20, A.col.text) end
    y = y + 24
  end
  if rows == 0 then A.text("Aquí verás las jugadas:\nC caballo · A alfil · T torre\nD dama · R rey", bx + 16, by + 14, 18, { 0.76, 0.79, 0.86 }, "left", bw - 160) end

  -- entrenador
  local cy, ch = PY + 276, 190
  local gesto = G.msgTitle and Arte.gestoDe(G.msgCol) or Arte.CALMA
  if G.phase == "ai" or G.phase == "check" then gesto = Arte.PIENSA
  elseif G.phase == "over" and G.msgCol == A.col.bad then gesto = Arte.CONSUELO end
  Arte.buho(gesto, bx + bw - 62, cy + 3, 146)
  Arte.hueco(bx, cy, bw, ch, 16)
  if G.msgTitle then
    A.text(G.msgTitle, bx + 18, cy + 10, 26, G.msgCol)
    local size = 23
    while size > 16 and A.textHeight(G.msg or "", size, bw - 36) > (G.phase == "warn" and 66 or 132) do size = size - 1 end
    A.text(G.msg or "", bx + 18, cy + 48, size, { 0.85, 0.87, 0.92 }, "left", bw - 36)
  else
    A.text("Entrenador", bx + 18, cy + 10, 26, A.col.dim)
    A.text(setup.coach == 1 and "Te avisaré si aparece una táctica o si una jugada tuya pierde material." or "Avisos desactivados. Pide una pista cuando la necesites.",
      bx + 18, cy + 48, 20, SUAVE, "left", bw - 36)
  end
  if G.phase == "warn" then
    btn.fix.y, btn.keep.y = cy + ch - 64, cy + ch - 64
    A.drawButton(btn.fix, A.mode ~= "touch")
    A.drawButton(btn.keep)
  end
  A.drawButton(btn.hint)
  A.drawButton(btn.undo)
  A.drawButton(btn.new)
end

function M.draw()
  if not G then drawSetup(); return end
  Arte.fondo("mesa")
  board:draw(G.pos)
  drawPanel()
end

local function setupAction(act)
  local fields = { "color", "level", "coach" }
  local counts = { 2, 3, 2 }
  if act == "up" then setup.row = math.max(1, setup.row - 1); A.play("tick")
  elseif act == "down" then setup.row = math.min(4, setup.row + 1); A.play("tick")
  elseif act == "left" or act == "right" then
    local f = fields[setup.row]
    if f then
      local d = act == "left" and -1 or 1
      setup[f] = math.max(1, math.min(counts[setup.row], setup[f] + d))
      A.play("tick")
    end
  elseif act == "a" then newGame()
  elseif act == "b" then A.go("menu") end
end

function M.action(act)
  if not G then setupAction(act); return end
  if G.phase == "warn" then
    if act == "a" or act == "l" then undo(1)
    elseif act == "b" then
      coachMsg(nil)
      board.arrows = nil
      startAI()
    end
    return
  end
  if act == "up" then board:moveCursor(0, 1)
  elseif act == "down" then board:moveCursor(0, -1)
  elseif act == "left" then board:moveCursor(-1, 0)
  elseif act == "right" then board:moveCursor(1, 0)
  elseif act == "a" then
    if G.phase == "human" then
      board.showCursor = true
      local m = board:tap(board.cursor)
      if m then humanMoved(m) end
    end
  elseif act == "b" then board:cancel()
  elseif act == "x" then
    if G.phase == "human" then
      G.wantHint = true
      if G.best and G.best.m then
        board.arrows = { { G.best.m.from, G.best.m.to, "gold" } }
        coachMsg("Pista", "Yo jugaría " .. C.san(G.pos, G.best.m) .. ". Antes de moverla, intenta ver por qué.", A.col.gold)
      else
        coachMsg("Pista", "Déjame pensar un momento...", A.col.gold)
      end
    end
  elseif act == "l" then
    if G.phase == "human" then undo(#G.hist >= 2 and 2 or 0)
    elseif G.phase == "over" then undo((G.pos.turn == G.human) and 2 or 1) end
  elseif act == "r" then
    G = nil
    setup.row = 4
  end
end

function M.pointer(kind, x, y)
  if not G then
    if kind ~= "down" then return end
    for _, c in ipairs(chips) do
      if A.hit(c, x, y) then
        if c.back then A.go("menu")
        elseif c.start then newGame()
        else setup[c.field] = c.val; setup.row = c.row; A.play("tick") end
        return
      end
    end
    return
  end
  if kind == "down" then
    if A.hit(btn.pause, x, y) then A.pause(); return end
    if G.phase == "warn" then
      if A.hit(btn.fix, x, y) then M.action("a") elseif A.hit(btn.keep, x, y) then M.action("b") end
      return
    end
    for _, name in ipairs({ "hint", "undo", "new" }) do
      local b = btn[name]
      if A.hit(b, x, y) and not b.disabled then M.action(b.action); return end
    end
    if G.phase == "human" then
      board.showCursor = false
      local m = board:pointerDown(x, y)
      if m then humanMoved(m) end
    end
  elseif kind == "move" then
    board:pointerMove(x, y)
  elseif kind == "up" then
    if G.phase == "human" then
      local m = board:pointerUp(x, y)
      if m then humanMoved(m) end
    else
      board.drag = nil
    end
  end
end

function M.pauseItems()
  if not G then return {} end
  return { { label = "Nueva partida", fn = function() G = nil; setup.row = 4 end } }
end

function M._state() return G, board end

return M
