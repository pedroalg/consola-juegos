-- Carreras sin pantalla: tiempos por vuelta, saltos, choques, rescates. Copiado como main.lua por probar.sh.
-- HUMANO=1: el coche del jugador lo lleva alguien con teclado (giro todo o nada, reacción lenta, sin trazada fina)
if os.getenv 'NOJIT' then jit.off() end
local function humano(C, P, y, dt)
  y.tt = (y.tt or 0) - dt
  if y.tt > 0 then return end
  y.tt = .11
  local v = math.sqrt(y.vx ^ 2 + y.vy ^ 2)
  y.potencia = tonumber(os.getenv 'TORPE' or 1)          -- TORPE=.9: jugador más lento
  local s = y.s or 0
  local x, z = P.en(s + 6 + v * .5, P.trazada(s) * .5)
  local e = (math.atan2(z - y.y, x - y.x) - y.a + math.pi) % (2 * math.pi) - math.pi
  y.mando = e > .13 and 1 or e < -.13 and -1 or 0
  local k = 0
  for i = 2, 9 do k = math.max(k, math.abs(P.K[(y.i + i) % P.n])) end
  local tope = k > .045 and 19 or k > .03 and 23 or 99
  y.gas, y.freno = v < tope and 1 or 0, v > tope + 4 and 1 or 0
  if k < .012 and v > 15 and y.aire <= 0 and love.math.random() < .05 then C.usaNitro(y) end
end
function love.load()
  local C, P = require 'carrera', require 'pista'
  P.carga(tonumber(os.getenv 'CIR' or 1))
  love.math.setRandomSeed(tonumber(os.getenv 'SEM' or 1))
  for nivel = 1, 3 do
    C.nueva{nivel = nivel, vueltas = 3}
    C.yo.humano = os.getenv 'HUMANO' ~= nil                      -- el jugador lo lleva el mismo piloto automático
    local rel, seg, esp, ns, peg = os.clock(), 0, 0, 0, 0
    local n, t0, aire, vmax, sal, rescates = {}, 0, 0, 0, {}, 0
    while C.estado == 'cuenta' or (C.t < 400) do
      if C.yo.humano and not C.yo.final then humano(C, P, C.yo, 1 / 120) end
      C.paso(1 / 120)
      for _, a in ipairs(C.avisos) do n[a.t] = (n[a.t] or 0) + 1 end
      C.avisos = {}
      local y = C.yo
      local v = math.sqrt(y.vx ^ 2 + y.vy ^ 2); vmax = math.max(vmax, v)
      if y.aire > 0 then aire = aire + 1 / 120; y.maxa = math.max(y.maxa or 0, y.aire) else
        if (y.maxa or 0) > .25 then sal[#sal + 1] = string.format('%.0f:%.2f', y.s, y.maxa) end; y.maxa = 0 end
      -- distancia del primer al último rival y rivales pegados (menos de 8 m), una vez por segundo
      if C.estado == 'corre' and C.t > 15 and math.floor(C.t) ~= seg and not C.yo.final then
        seg = math.floor(C.t)
        local r = {}
        for _, c in ipairs(C.coches) do if c ~= C.yo then r[#r + 1] = c.prog end end
        table.sort(r); esp = esp + r[5] - r[1]; ns = ns + 1
        for i = 1, 4 do if r[i + 1] - r[i] < 8 then peg = peg + 1 end end
      end
      local todos = true
      for _, c in ipairs(C.coches) do todos = todos and c.final end
      if todos then break end
    end
    print('ms por cuadro', (os.clock() - rel) * 1000 / ((C.t + 3.8) * 60))
    print(string.format('grupo: %.0f m de media, %.1f parejas pegadas de 4', esp / ns, peg / ns))
    print('NIVEL', C.nivel.nombre, 'vmax yo', vmax)
    for i, c in ipairs(C.orden) do
      io.write(i, ' ', c.p.nombre, ' ', c.final and string.format('%.1f', c.final) or 'NO', '  ')
      for _, t in ipairs(c.tiempos) do io.write(string.format('%.1f ', t)) end print('nitros', c.nitros)
    end
    for k, v in pairs(n) do io.write(k, '=', v, ' ') end print()
    if nivel == 2 then print('saltos', table.concat(sal, ' ')) end
  end
  for _, s in ipairs(P.d.saltos) do io.write(s[2], '=', s[1], ' ') end print()
  love.event.quit()
end
