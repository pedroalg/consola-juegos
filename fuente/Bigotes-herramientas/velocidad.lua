-- Mide la velocidad real de Bigotes en llano (sin muros ni enemigos). luajit velocidad.lua ../Bigotes
package.path = arg[1]..'/?.lua;'..package.path
love = {math={random=math.random}}
local L, G = require 'level', require 'game'; local I = G.I
local function run(name, key)
  G.newGame(1)
  for y = 0, L.ROWS-1 do for x = 0, L.COLS-1 do L.map[y][x] = y >= L.GY and 1 or 0; L.lad[y][x] = nil end end
  G.ents, G.crates = {}, {}; local p = G.newPlayer(40, L.GY*16-18); G.pl = p; G.pls = {p}; G.cpi = 99
  local top, jumps, jx, far, high, x0, was = 0, 0, nil, 0, 0, p.x, true
  for f = 1, 420 do
    for _, a in ipairs{'left','right','up','down','jump','act','start','pause','mute'} do local v = key(a, f, p); I[a..'P'] = v and not I[a]; I[a] = v end
    G.step(); top = math.max(top, math.abs(p.vx)); high = math.max(high, L.GY*16-18-p.y)
    if was and not p.ground then jumps = jumps+1; jx = p.x elseif p.ground and not was and jx then far = math.max(far, p.x-jx) end
    was = p.ground
  end
  local d = p.x-x0
  print(string.format('%-18s max %.2f u/paso, %4.0f u en 7 s, salto: %3.0f de largo y %2.0f de alto (gato 31, pantalla 391), saltos para cruzar el nivel 1: %s', name, top, d, far, high, jumps > 0 and math.floor(L.LW/(d/jumps)) or '-'))
  return top
end
run('correr', function(a) return a == 'right' end)
local t = run('correr y saltar', function(a, f) return a == 'right' or (a == 'jump' and f%40 < 30) end)
if t > 2.6 then print('MAL: velocidad sin límite') os.exit(1) end
