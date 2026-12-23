love.update(1/60); G.st = 'play'
local function dump(tag)
  local c, p = G.p.cape, G.p
  local s = tag..string.format(' vx=%d face=%d suelo=%s |', p.vx, p.face, tostring(p.ground))
  for _, i in ipairs{4, 8, 12} do s = s..string.format(' (%d,%d)', c[i].x-c[1].x, c[i].y-c[1].y) end
  print(s)
end
place(1250, 560); sim(1.0, {mx=0}); dump('quieto      ')
place(3600, 160); G.enemies = {}; sim(0.3, {mx=0}); sim(0.6, {mx=1}); dump('corre dcha  ')
sim(0.6, {mx=0}); dump('parado      ')
sim(0.25, {mx=-1}); dump('izq 0.25s   '); sim(0.3, {mx=-1}); dump('izq 0.55s   ')
sim(0.6, {mx=-1}); dump('izq 1.15s   ')
sim(0.15, {mx=1}); dump('giro dcha.15'); sim(0.5, {mx=1}); dump('dcha .65    ')
sim(0.01, {mx=1, dashP=true}); sim(0.15, {mx=1}); dump('carrera     ')
