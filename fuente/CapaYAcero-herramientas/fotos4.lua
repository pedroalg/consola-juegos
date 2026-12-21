love.update(1/60); G.st = 'play'
place(950, 480); sim(4.6, {mx=0}); shot('a_ventisca')
place(2330, -300); sim(1.0, {mx=0}); shot('b_monjes')
G.enemies = {}; place(3400, -300); sim(0.6); shot('c_claustro')
place(4700, -1100); sim(0.6); shot('d_terraza')
