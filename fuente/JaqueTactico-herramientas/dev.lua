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
