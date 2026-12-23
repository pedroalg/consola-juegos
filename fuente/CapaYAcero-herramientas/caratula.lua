A.fCover = {size=63, bold=true, italic=false}
-- Genera cover.png (512x512) con el arte del propio juego
PY.resize(512, 512, 1)
local lg = love.graphics
lg.rectangle = function(m, x, y, w, h, rx) PY.rectangle(m, x, y, w, h, rx) end
local p = G.p
G.st = 'title'; G.W = 720; G.cam.x = 150; G.cam.y = 66
p.x = -14; p.y = -p.h; p.P = nil; p.face = 1; p.ground = true
p.atk = {n=1, t=0.105, dur=0.27, hit={}}
for i = 1, 90 do p.vx = 0; A.updateCape(p, 1/60, i/60 + 0.4) end
local hero = p
G.p = {x=-9000, y=0, w=28, h=90, deadT=0, inv=0, hurtT=0, dead=false, kind='hero', face=1, animT=0, dashT=0, parryT=0, ground=true, vx=0, vy=0}
G.coins = {}
PY.begin()
lg.push(); lg.scale(512/720)
A.drawWorld(G, {mode='kb', hudX=84}, 2.0)
lg.translate(290, 500); lg.scale(2.7)
A.fighter(hero)
lg.pop()
lg.setFont(A.fCover)
for _, o in ipairs{{4, 5, 0.05, 0.02, 0.1, 0.85}, {0, 0, 1, 0.86, 0.5, 1}} do
  lg.setColor(o[3], o[4], o[5], o[6])
  lg.printf('CAPA Y ACERO', o[1]*0.7, 16+o[2]*0.7, 512, 'center')
end
-- versión, en una placa bajo el título
local ver = require 'version'
lg.setColor(0.05, 0.02, 0.1, 0.8); lg.rectangle('fill', 196, 92, 120, 40, 10, 10)
lg.setColor(1, 0.86, 0.5); lg.setLineWidth(2); lg.rectangle('line', 196, 92, 120, 40, 10, 10)
lg.setFont({size=30, bold=true, italic=false}); lg.printf(ver, 196, 96, 120, 'center')
PY.save(OUT..'/cover.png')
