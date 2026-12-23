love.update(1/60); G.st = 'play'
local function snap(name) G.snapCamera(); shot(name) end
place(1200, 560); sim(0.5, {mx=0}); sim(0.7, {mx=1}); snap('1_corre')
place(600, 560); sim(0.01, {mx=1, jumpP=true, jump=true}); sim(0.62, {mx=1, jump=true}); snap('2_cae')
place(1500, 560); sim(0.4, {mx=0}); sim(0.01, {mx=1, dashP=true}); sim(0.14, {mx=1}); snap('3_carrera')
