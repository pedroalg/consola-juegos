-- Guion de pruebas: copia este archivo como dev.lua dentro de ../JaqueTactico y ejecuta `love .`
-- Recorre pantallas, simula entradas y guarda capturas en la carpeta de guardado de LÖVE.
local A = require("app")
local steps = {}
local function shot(name) steps[#steps + 1] = { "shot", name } end
local function act(a) steps[#steps + 1] = { "act", a } end
local function wait(t) steps[#steps + 1] = { "wait", t } end
local function go(name, args) steps[#steps + 1] = { "go", name, args } end
local function click(x, y) steps[#steps + 1] = { "click", x, y } end
local function fn(f) steps[#steps + 1] = { "fn", f } end

local script = os.getenv("JT_SCRIPT") or "tour"
local L = require("lessons")
if script == "tour" then
  wait(0.3); shot("01-menu")
  go("academy"); wait(0.2); shot("02-academia")
  go("lesson", { theme = L[2] }); wait(2.6); shot("03-leccion")
  go("lesson", { theme = L[1] }); wait(0.3); shot("03b-valores")
  go("puzzle", { mode = "lesson", theme = L[2] }); wait(0.3); shot("04-ejercicio")
  act("x"); wait(0.2); act("x"); wait(0.3); shot("05-pista")
  act("l"); wait(4.5); shot("06-solucion")
  go("puzzle", { mode = "train" }); wait(0.3); shot("07-entrenamiento")
  go("play"); wait(0.2); shot("08-partida-config")
  act("a"); wait(0.5); shot("09-partida")
  act("pause"); wait(0.2); shot("10-pausa")
elseif script == "all" then
  -- todas las páginas de todas las lecciones
  for i, th in ipairs(L) do
    for p = 1, #th.pages do
      go("lesson", { theme = th, page = p }); wait(0.2 + (th.pages[p].play and (#th.pages[p].play + 0.6) or 0)); shot(string.format("L%02d-%d", i, p))
    end
  end
elseif script == "cover" then
  fn(function()
    local Bd = require("board")
    local cv = love.graphics.newCanvas(512, 512, { msaa = 8 })
    love.graphics.setCanvas(cv)
    love.graphics.origin()
    -- fondo en damero verde
    for r = 0, 3 do
      for c = 0, 3 do
        local dk = (r + c) % 2 == 0
        local k = 1 - r * 0.07
        if dk then love.graphics.setColor(0.16 * k, 0.50 * k, 0.40 * k) else love.graphics.setColor(0.24 * k, 0.62 * k, 0.48 * k) end
        love.graphics.rectangle("fill", c * 128, r * 128, 128, 128)
      end
    end
    -- franja del título
    love.graphics.setColor(0.07, 0.10, 0.17, 0.92)
    love.graphics.rectangle("fill", 0, 0, 512, 104)
    love.graphics.setColor(0.96, 0.73, 0.26)
    love.graphics.rectangle("fill", 0, 104, 512, 6)
    local f = love.graphics.newFont("font/baloo2-bold.ttf", 66)
    love.graphics.setFont(f)
    local title = "Jaque Táctico"
    love.graphics.setColor(0, 0, 0, 0.5)
    love.graphics.print(title, 256 - f:getWidth(title) / 2 + 3, 4 + 4)
    love.graphics.setColor(0.98, 0.76, 0.27)
    love.graphics.print(title, 256 - f:getWidth(title) / 2, 4)
    -- objetivos: rey y dama negros
    love.graphics.setColor(0.95, 0.25, 0.25, 0.75)
    love.graphics.circle("fill", 96, 186, 62)
    local function arrow(x1, y1, x2, y2)
      local dx, dy = x2 - x1, y2 - y1
      local len = math.sqrt(dx * dx + dy * dy)
      local ux, uy = dx / len, dy / len
      local ex, ey = x2 - ux * 44, y2 - uy * 44
      for pass = 1, 2 do
        if pass == 1 then love.graphics.setColor(0, 0, 0, 0.35); love.graphics.translate(3, 5) else love.graphics.setColor(1.0, 0.80, 0.22); love.graphics.origin() end
        love.graphics.setLineWidth(22)
        love.graphics.line(x1, y1, ex, ey)
        love.graphics.polygon("fill", x2, y2, ex - uy * 30, ey + ux * 30, ex + uy * 30, ey - ux * 30)
      end
      love.graphics.origin()
    end
    arrow(226, 268, 150, 214)
    arrow(296, 268, 372, 214)
    Bd.drawPiece(-6, 96, 186, 118)
    Bd.drawPiece(-5, 418, 186, 118)
    Bd.drawPiece(2, 258, 286, 236)
    love.graphics.setCanvas()
    cv:newImageData():encode("png", "cover.png")
  end)
elseif script == "solve" then
  -- resuelve con toques: primero un error, luego la solución
  local C = require("chess")
  local pz = require("scenes.puzzle")
  local function tapSq(sq)
    fn(function()
      local S, board = pz._state()
      local x, y = board:center(sq)
      love.mousepressed(x, y, 1); love.mousereleased(x, y, 1)
    end)
  end
  go("puzzle", { mode = "lesson", theme = L[2] }); wait(0.3)
  fn(function()
    local S = pz._state()
    for _, m in ipairs(C.legal(S.pos)) do
      if C.uci(m) ~= S.p.line[1] then _G.wrong = m; break end
    end
  end)
  fn(function() local S, b = pz._state(); local x, y = b:center(_G.wrong.from); love.mousepressed(x, y, 1); love.mousereleased(x, y, 1) end)
  wait(0.2); shot("s1-seleccion")
  fn(function() local S, b = pz._state(); local x, y = b:center(_G.wrong.to); love.mousepressed(x, y, 1); love.mousereleased(x, y, 1) end)
  wait(0.4); shot("s2-error"); wait(1.0)
  for k = 1, 4 do
    fn(function()
      local S, b = pz._state()
      if S.phase ~= "play" then return end
      local u = S.p.line[S.idx]
      local x, y = b:center(C.sqFrom(u:sub(1, 2))); love.mousepressed(x, y, 1); love.mousereleased(x, y, 1)
      x, y = b:center(C.sqFrom(u:sub(3, 4))); love.mousepressed(x, y, 1); love.mousereleased(x, y, 1)
    end)
    wait(1.4)
    if k == 1 then shot("s3-acierto") end
  end
  wait(2.5); shot("s4-resuelto")
  -- con teclado: siguiente ejercicio y cursor
  act("y"); wait(0.3); act("up"); act("right"); wait(0.2); shot("s5-cursor")
elseif script == "blunder" then
  local C = require("chess")
  local pl = require("scenes.play")
  go("play"); wait(0.2); act("a"); wait(1.5)
  local function human(pick)
    fn(function()
      local G, b = pl._state()
      if G.phase ~= "human" then return end
      local m = pick(G)
      local x, y = b:center(m.from); love.mousepressed(x, y, 1); love.mousereleased(x, y, 1)
      x, y = b:center(m.to); love.mousepressed(x, y, 1); love.mousereleased(x, y, 1)
    end)
  end
  local function best(G) return C.search(G.pos, { depth = 2 }) end
  local function worst(G) local l = C.scoreAll(G.pos, 2); return l[#l].m end
  for k = 1, 4 do human(best); wait(2.5) end
  shot("b1-partida")
  human(worst); wait(2.0); shot("b2-aviso")
  act("a"); wait(1.5); shot("b3-rectificado")
  act("x"); wait(0.5); shot("b4-pista")
  human(worst); wait(2.0); act("b"); wait(3.0); shot("b5-seguir")
  for k = 1, 3 do human(best); wait(3) end
  shot("b6-tactica")
end
steps[#steps + 1] = { "quit" }

local i, timer, frames = 1, 0, 0
local oldUpdate = love.update
function love.update(dt)
  oldUpdate(1 / 60)
  frames = frames + 1
  if frames < 3 then return end
  timer = timer - 1 / 60
  while timer <= 0 and steps[i] do
    local s = steps[i]; i = i + 1
    if s[1] == "wait" then timer = s[2]
    elseif s[1] == "shot" then love.graphics.captureScreenshot(s[2] .. ".png"); timer = 0.05
    elseif s[1] == "act" then A.mode = "keys"; A.dispatch(s[2])
    elseif s[1] == "go" then A.go(s[2], s[3])
    elseif s[1] == "click" then love.mousepressed(s[2], s[3], 1); love.mousereleased(s[2], s[3], 1)
    elseif s[1] == "fn" then s[2]()
    elseif s[1] == "quit" then love.event.quit() end
  end
end
