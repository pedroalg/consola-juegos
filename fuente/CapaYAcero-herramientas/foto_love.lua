-- Capturas con LÖVE real (la luz, las láminas y los fondos no los enseña render.py). Lo usa foto_love.sh:
--   ./foto_love.sh <acto> <carpeta de salida> "x,y[,segundos[,marea]]" ...
-- Pone a Montiel en cada punto (y = pies), deja correr el juego esos segundos (por defecto 0,4) y guarda N.png.
require 'juego'
local G, E = require 'game', require 'escena'
local A = {}
for a in (os.getenv('FOTOS') or ''):gmatch('%S+') do A[#A+1] = a end
local load0, draw0, upd0 = love.load, love.draw, love.update
local k, cv = 0, nil
love.update = function() end
function love.load()
  load0(); math.randomseed(3)
  G.loadAct(tonumber(os.getenv('ACTO'))); G.st = 'play'; upd0(1/60)
end
function love.draw()
  k = k + 1
  local a = A[k]
  if not a then love.event.quit(); return end
  local v = {}; for n in a:gmatch('[^,]+') do v[#v+1] = tonumber(n) end
  G.st = 'play'
  local p, L = G.p, G.L
  p.hp = p.maxhp; p.dead = false
  p.x, p.y, p.vx, p.vy = v[1] - p.w/2, v[2] - p.h, 0, 0
  local C = E.C or (L.story and require(L.story))
  if v[4] and C then C.tt = v[4] end
  G.snapCamera()
  for i = 1, math.floor((v[3] or 0.4)*60) do
    p.hp = p.maxhp; upd0(1/60); if i < 3 then p.x, p.y, p.vx, p.vy = v[1] - p.w/2, v[2] - p.h, 0, 0; G.snapCamera() end
    if G.st ~= 'play' then G.st = 'play' end
  end
  love.graphics.reset()
  draw0()
  love.graphics.captureScreenshot(function(d) local f = io.open(os.getenv('SALIDA')..'/'..string.format('%02d', k)..'.png', 'wb'); f:write(d:encode('png'):getString()); f:close() end)
end
