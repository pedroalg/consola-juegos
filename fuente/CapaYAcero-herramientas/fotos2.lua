love.update(1/60); shot('a_titulo')
place(2250, 480); sim(0.6); shot('b_galeon')
place(2480, 110); sim(0.01, {mx=1, jumpP=true, jump=true}); sim(1.5, {mx=1, jump=true}); shot('c_soga')
G.enemies = {}; place(5900, 420); G.p.x = 5860; G.p.y = 440; sim(0.5); shot('d_barcas')
