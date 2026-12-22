love.update(1/60); G.st = 'play'
place(2150, 480); local e = G.enemies[1]
for i = 1, 600 do sim(0.01, {mx=0, atkP=(i % 16 == 0)}); if e.state == 'block' then break end end
sim(0.05); shot('bloqueo')
