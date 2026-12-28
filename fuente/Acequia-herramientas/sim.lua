-- Todos los niveles jugados por el piloto y duelos máquina contra máquina. Uso: luajit sim.lua
package.path = '../Acequia/?.lua;' .. package.path
arg = nil; dofile('genera.lua')
local J, IA, N = require 'juego', require 'ia', require 'niveles'
for _, m in ipairs{ 'solo', 'equipo' } do for i, nv in ipairs(N[m]) do local s = ('%-7s%2d %-26s'):format(m, i, nv.n)
  for _, r in ipairs{ .6, 1, 1.6, 2.4 } do local f, t, l, k = prueba(nv, r, m); s = s .. (' | %.1f s: %-6s %3.0f s %3d L'):format(r, f, t, l) end; print(s) end end
for i, nv in ipairs(N.duelo) do for _, p in ipairs{ { .8, .8 }, { .8, 1.6 }, { 1.6, .8 }, { 1.6, 99 } } do J.nueva(nv, 'duelo'); local e = { p[1], p[2] + .1 }
  while not J.fin do J.paso(1 / 60); J.avisos = {}; for j = 1, 2 do e[j] = e[j] - 1 / 60; if e[j] <= 0 then e[j] = p[j]; local c = IA.jugada(j); if c then J.toca(j, c) end end end end
  print('duelo', nv.n, p[1], p[2], J.puntos[1] .. '-' .. J.puntos[2], J.litros() .. ' L') end end
