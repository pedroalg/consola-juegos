love.update(1/60); G.st = 'play'
local function snap(name) G.snapCamera(); shot(name) end
place(500, 560); sim(5.6, {mx=0}); snap('1_calma')
place(2190, 480); sim(0.6, {mx=0}); snap('2_guardia')
place(600, 560); sim(0.6, {mx=1}); sim(0.1, {mx=0}); snap('3_frenada')
place(600, 560); sim(0.01, {mx=1, jumpP=true, jump=true}); sim(0.4, {mx=1, jump=true}); snap('4_salto')
place(2190, 480); sim(0.3, {mx=0}); sim(0.01, {mx=0, atkP=true}); sim(0.04); snap('5_prepara')
local e = G.enemies[1]; e.x = G.p.x + 70; e.state = 'stun'; e.t = 0; e.guard = 0; sim(0.35); snap('6_rota')
