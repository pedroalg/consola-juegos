love.update(1/60); G.st = 'play'; G.enemies = {}
place(8800, 380)
local p = G.p
p.x = 9000; p.y = 356-90-70; p.vy = 300; p.ground = false
G.step(1/120, {mx=0, down=true, atkP=true})
local vyMin, hp0 = 0, p.hp
for i = 1, 70 do G.step(1/120, {mx=0, down=true}); vyMin = math.min(vyMin, p.vy) end
print(string.format('rebote sobre púas: vy mínima=%d (negativa = rebota)  vida %d -> %d  ataque=%s', vyMin, hp0, p.hp, tostring(p.atk and p.atk.n)))
-- caída al vacío con cargas
place(880, 560); for i = 1, 200 do G.step(1/120, {mx=1}) end
print(string.format('vacío: y=%d rebobinando=%s cargas=%d', p.y, tostring(G.rew ~= nil), G.rewN))
for i = 1, 400 do G.step(1/120, {mx=0}) end
print(string.format('después: x=%d y=%d suelo=%s cargas=%d vida=%d', p.x, p.y, tostring(p.ground), G.rewN, p.hp))
