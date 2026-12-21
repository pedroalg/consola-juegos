-- Comprueba con el motor del juego que todos los ejercicios y lecciones son jugables.
-- Uso: luajit check.lua ../JaqueTactico
local dir = arg[1] or "../JaqueTactico"
package.path = dir .. "/?.lua;" .. package.path
local C = require("chess")
local P = require("puzzles")
local L = require("lessons")
local bad, ids = 0, {}
for _, p in ipairs(P) do
  assert(not ids[p.id], "id repetido " .. p.id); ids[p.id] = true
  local pos = C.fromFEN(p.fen)
  local ok = true
  for i, u in ipairs(p.line) do
    local m = C.findUCI(pos, u)
    if not m then ok = false; print("jugada ilegal", p.id, u); break end
    C.make(pos, m)
  end
  if ok then
    local mate = C.inCheck(pos) and #C.legal(pos) == 0
    if (p.mate or false) ~= mate then ok = false; print("mate inconsistente", p.id) end
    for _, u in ipairs(p.cont) do
      local m = C.findUCI(pos, u)
      if not m then ok = false; print("continuación ilegal", p.id, u); break end
      C.make(pos, m)
    end
    if #p.line % 2 == 0 then ok = false; print("la línea no acaba en jugada propia", p.id) end
  end
  if not ok then bad = bad + 1 end
end
for _, th in ipairs(L) do
  for _, pg in ipairs(th.pages) do
    local pos = C.fromFEN(pg.fen)
    for _, u in ipairs(pg.play or {}) do
      local m = assert(C.findUCI(pos, u), th.id .. " " .. u)
      C.make(pos, m)
    end
  end
end
print(#P .. " ejercicios, " .. bad .. " con errores")
-- partidas de prueba motor contra motor
math.randomseed(3)
for g = 1, 6 do
  local pos = C.fromFEN(C.START)
  local n = 0
  while true do
    local legal = C.legal(pos)
    if C.status(pos, legal) or n > 160 then break end
    local m
    if n % 2 == 0 then
      local list = C.scoreAll(pos, 2)
      m = list[math.random(math.min(3, #list))].m
    else
      m = C.search(pos, { depth = 3 })
    end
    m = assert(C.findUCI(pos, C.uci(m)))
    C.san(pos, m, legal)
    C.make(pos, m)
    assert(C.toFEN(C.fromFEN(C.toFEN(pos))) == C.toFEN(pos))
    n = n + 1
  end
  print("partida " .. g, n .. " jugadas", C.status(pos) or "sigue", C.toFEN(pos))
end
