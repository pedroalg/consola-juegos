local A = require("app")
local Arte = require("arte")
local C = require("chess")
local Bd = require("board")

local M = {}
local theme, page, pg, pos, board
local t, step, playing
local btn

local PX, PY, PW, PH = 772, 44, 468, 632

local function conv(list)
  if not list then return nil end
  local r = {}
  for i, a in ipairs(list) do r[i] = { C.sqFrom(a[1]), C.sqFrom(a[2]), a[3] } end
  return r
end

local function convMarks(list)
  if not list then return nil end
  local r = {}
  for i, s in ipairs(list) do r[i] = C.sqFrom(s) end
  return r
end

local function load(n)
  page = n
  pg = theme.pages[n]
  pos = C.fromFEN(pg.fen)
  board.flip = false
  board.last, board.anim = nil, nil
  board.checkSq = C.inCheck(pos) and (pos.turn == 1 and pos.wk or pos.bk) or nil
  board.arrows = conv(pg.arrows)
  board.marks = convMarks(pg.marks)
  board.labels = nil
  if pg.labels then
    board.labels = {}
    for i, l in ipairs(pg.labels) do board.labels[i] = { sq = C.sqFrom(l[1]), text = l[2] } end
  end
  t, step = 0, 0
  playing = pg.play ~= nil
  if not playing and pg.after then board.arrows = conv(pg.after) end
  btn.replay.disabled = not pg.play
  btn.next.label = (n == #theme.pages) and "A practicar" or "Siguiente"
  btn.prev.label = (n == 1) and "Salir" or "Atrás"
end

local place

function M.enter(args)
  theme = args.theme
  board = Bd.new(100, 44, 79)
  place()
  load(args.page or 1)
end

function M.coloca()
  local antes = btn
  place()
  for k, b in pairs(btn) do b.label, b.disabled = antes[k].label, antes[k].disabled end
end

function place()
  board.x, board.y, board.sq, PX, PY, PW, PH = A.hueco()
  btn = {
    replay = { x = PX + 20, y = 524, w = 206, h = 62, label = "Repetir", action = "x", size = 24 },
    skip = { x = PX + 242, y = 524, w = 206, h = 62, label = "Ejercicios", action = "y", size = 24 },
    prev = { x = PX + 20, y = 598, w = 150, h = 62, label = "Atrás", action = "b", size = 24, style = "ghost" },
    next = { x = PX + 186, y = 598, w = 262, h = 62, label = "Siguiente", action = "a", style = "primary" },
  }
  A.pie({ btn.prev, btn.replay, btn.skip, btn.next }, PX, PY, PW)
end

function M.update(dt)
  board:update(dt)
  if playing then
    t = t + dt
    if t > 1.0 then
      t = 0
      step = step + 1
      local u = pg.play[step]
      if u then
        local m = C.findUCI(pos, u)
        if m then
          A.play(m.cap ~= 0 and "capture" or "move")
          board.arrows = nil
          C.make(pos, m)
          board:animate(m, 0.3)
        end
      end
      if step >= #pg.play then
        playing = false
        board.arrows = conv(pg.after)
        board.marks = convMarks(pg.afterMarks) or board.marks
        local ksq = pos.turn == 1 and pos.wk or pos.bk
        board.checkSq = C.inCheck(pos) and ksq or nil
      end
    end
  end
end

function M.draw()
  Arte.fondo("mesa")
  board:draw(pos)
  Arte.panel(PX, PY, PW, PH)
  A.text(string.upper(theme.title) .. "  ·  " .. page .. "/" .. #theme.pages, PX + 24, PY + 18, 19, A.col.gold)
  A.text(pg.title, PX + 24, PY + 48, 32, A.col.text, "left", PW - 48)
  local th = A.textHeight(pg.title, 32, PW - 48)
  local size = 26
  while size > 20 and A.textHeight(pg.text, size, PW - 48) > 470 - (60 + th) do size = size - 1 end
  A.text(pg.text, PX + 24, PY + 60 + th, size, { 0.88, 0.89, 0.93 }, "left", PW - 48)
  -- el búho se asoma si queda sitio bajo el texto
  local libre = btn.replay.y - 6 - (PY + 60 + th + A.textHeight(pg.text, size, PW - 48))
  if libre > 96 then
    Arte.buho(playing and Arte.PIENSA or (page == #theme.pages and Arte.FELIZ or Arte.IDEA), PX + PW / 2, btn.replay.y - 6, math.min(190, libre))
  end
  A.drawButton(btn.replay)
  A.drawButton(btn.skip)
  A.drawButton(btn.prev)
  A.drawButton(btn.next, A.mode ~= "touch")
end

local function startExercises()
  A.save.seen[theme.id] = true
  A.writeSave()
  A.go("puzzle", { mode = "lesson", theme = theme })
end

function M.action(act)
  if act == "a" or act == "right" then
    if page < #theme.pages then load(page + 1); A.play("tick") else startExercises() end
  elseif act == "b" or act == "left" then
    if page > 1 then load(page - 1); A.play("tick") elseif act == "b" then A.go("academy") end
  elseif act == "x" then
    if pg.play then load(page) end
  elseif act == "y" then
    startExercises()
  end
end

function M.pointer(kind, x, y)
  if kind ~= "down" then return end
  for _, b in pairs(btn) do
    if A.hit(b, x, y) and not b.disabled then M.action(b.action); return end
  end
end

return M
