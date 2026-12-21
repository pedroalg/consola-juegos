G.enemies = {}
local function z(name, x, y, hx) place(hx or x, y); sim(0.4); G.cam.x = x-640; shot(name) end
z('z1', 6080, 600, 6230)
G.reset(); G.enemies = {}; z('z2', 2990, 520, 2930); 
z('z7', 23660, -100, 23500)
G.doorOpen = true; sim(1); G.cam.x = 23660-640; shot('z8')
z('z6', 3490, 520, 3400)
