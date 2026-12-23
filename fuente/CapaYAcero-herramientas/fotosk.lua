love.update(1/60); G.st = 'play'
G.enemies = {}
local n = 0
local function snap() G.snapCamera(); n = n + 1; shot(string.format('k%02d', n)) end
place(3600, 160); sim(1.0, {mx=0}); snap()
sim(0.1, {mx=1}); snap(); sim(0.15, {mx=1}); snap(); sim(0.4, {mx=1}); snap()
sim(0.12, {mx=0}); snap(); sim(0.4, {mx=0}); snap()
sim(0.14, {mx=-1}); snap(); sim(0.3, {mx=-1}); snap()
place(3600, 160); sim(0.4, {mx=1}); sim(0.01, {mx=1, jumpP=true, jump=true}); sim(0.2, {mx=1, jump=true}); snap(); sim(0.25, {mx=1, jump=true}); snap(); sim(0.22, {mx=1}); snap()
sim(0.5, {mx=0}); snap()
