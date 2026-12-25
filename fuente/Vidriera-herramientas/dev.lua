-- Guion de pruebas (lo carga probar.sh al final de main.lua): recorre pantallas y guarda capturas.
local J = require("juego")
local up, dr, t, i, cola, tactil = love.update, love.draw, 0, 1, {}, os.getenv("VID_TACTIL")
local pasos = {}
local function p(f, espera) pasos[#pasos + 1] = { f, espera or 0.1 } end
local function shot(n) p(function() love.graphics.captureScreenshot(n .. ".png") end, 0.15) end
local function key(k) return function() love.keypressed(k, k, false) love.keyreleased(k) end end
local function monta(g, filas, hueco)
  for y = J.ROWS - filas + 1, J.ROWS do for x = 1, 10 do g.grid[y][x] = x ~= hueco and ((x * 3 + math.floor((x + y) / 2) * 5) % 7 + 1) or nil end end
end
p(function() love.math.setRandomSeed(4) end, 0.4) shot("1-titulo")
p(key("return"), 0.5)
if tactil then p(function() love.touchpressed("z", 1, 1) love.touchreleased("z") end) end
p(function() local g = VID.juego() monta(g, 7, 5) g.held = 3 g.lines = 6 g.score = 12840 for _ = 1, 4 do g.grid[12][_] = 1 end end, 1.2)
shot("2-juego")
p(function() local g = VID.juego() g.piece = { p = 1, r = 2, x = 5 - J.SHAPES[1][2][1][1], y = 4 } monta(g, 4, 5) end, 0.02)
p(function() VID.juego():drop() end, 0.10) shot("3-vitral") p(function() end, 0.35) shot("3b-despues")
p(key("p"), 0.2) shot("4-pausa") p(key("p"), 0.2)
p(function() for _ = 1, 25 do VID.juego():drop() VID.juego().clearing = nil if not VID.juego().piece and not VID.juego().over then VID.juego():spawn() end end end, 1.5) shot("5-fin")
p(function() love.event.quit() end)
function love.update(dt)
  up(dt) t = t - dt
  if t <= 0 and pasos[i] then pasos[i][1]() t = pasos[i][2] i = i + 1 end
end
