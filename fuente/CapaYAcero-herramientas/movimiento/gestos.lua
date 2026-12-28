-- gestos de la 2.50, con el juego de verdad: guiones cortos en la sala de armas
require 'juego'
local G, E, A, N = require 'game', require 'escena', require 'art', require 'niveles'
local lg = love.graphics
local W, H = 400, 260
local down = {}
love.keyboard.isDown = function(...) for _, k in ipairs{...} do if down[k] then return true end end return false end
local function start(kind, sub, hp, skin)
  for q, l in ipairs(N.list) do if l.sala then G.loadAct(q) end end
  G.st = 'play'; pcall(E.start); G.st = 'play'; E.story.first = true; G.fade = 0
  for i = 1, 40 do love.update(1/60) end
  G.enemies = {}
  local p = G.p; p.face = 1; p.lockCD = 0
  local e = G.addEnemy{kind=kind, sub=sub, x=p.x+90, y=p.y+p.h, minX=p.x-600, maxX=p.x+900}
  if skin then e.skin = skin end
  e.x = p.x + 86; e.y = p.y+p.h-e.h; e.ground = true; e.face = -1; e.alert = 0; e.state = 'chase'; e.t = 0; e.cool = 9; if hp then e.hp = hp end
  e.minX = p.x-600; e.maxX = p.x+900; e.guard = 0
  return p, e
end
local S = {
  {n=16, ev=6, f=function() local p, e = start('elite', 'espada', 5); return function(i) down.v = i > 1 and i < 40; if i == 1 then love.keypressed('v') end; p.parryT = 0; if i == 8 then e.state = 'strike'; e.t = 0.0; e.struck = false end
     if true and p.lock and math.abs(p.lock.t-p.lock.at) < 0.03 then love.keypressed('x') end end end},
  {n=16, ev=6, f=function() local p, e = start('elite', 'lujan', 5); return function(i) down.v = i > 1 and i < 40; if i == 1 then love.keypressed('v') end; p.parryT = 0; if i == 8 then e.state = 'strike'; e.t = 0.0; e.struck = false end
     if false and p.lock and math.abs(p.lock.t-p.lock.at) < 0.03 then love.keypressed('x') end end end},
  {n=16, ev=4, f=function() local p, e = start('guard', nil, 5); return function(i) if i == 2 or i == 10 then love.keypressed('v') end end end},
  {n=16, ev=4, f=function() local p, e = start('guard', nil, 1); e.maxhp = 3; return function(i) if i == 4 then love.keypressed('x') end end end},
  {n=16, ev=4, f=function() local p, e = start('halberd', nil, 1); return function(i) if i == 4 then love.keypressed('x') end end end},
  {n=16, ev=4, f=function() local p, e = start('guard', nil, 1); e.minX = p.x-600; e.maxX = e.x+4; return function(i) if i == 4 then love.keypressed('x') end end end},
  {n=16, ev=3, f=function() local p, e = start('guard', nil, 3); return function(i) if i == 3 or i == 12 or i == 22 then love.keypressed('x') end end end},
  {n=16, ev=5, f=function() local p, e = start('guard', nil, 3); e.x = p.x + 200; e.cool = 9; return function(i) down.right = i > 2 and i < 60 end end},
}
local si = tonumber(os.getenv('SEG'))
function love.run()
  love.load()
  return function()
    love.event.pump()
    local out = lg.newCanvas(8*W, 2*H)
    local full = lg.newCanvas(1280, 720, {msaa=0})
    local s = S[si]; math.randomseed(4); local tick = s.f(); local n = 0
    for i = 0, s.n*s.ev-1 do
      tick(i); love.update(1/60)
      if i % s.ev == 0 then
        lg.origin(); lg.clear(0,0,0); love.draw()
        local c, r = n % 8, math.floor(n/8); local px, py = G.p.x+50-G.cam.x, G.p.y+30-G.cam.y
        lg.captureScreenshot(function(im) 
          local w, h = im:getDimensions(); local x, y = math.floor(math.max(0, math.min(w-W, px*w/1280-W/2))), math.floor(math.max(0, math.min(h-H, py*h/720-H*.55)))
          local t = lg.newImage(im); lg.setCanvas(out); lg.origin(); lg.setColor(1,1,1); lg.setScissor(c*W, r*H, W-2, H-2); lg.draw(t, c*W-x, r*H-y); lg.setScissor(); lg.setCanvas() end)
        lg.present(); n = n + 1
      end
    end
    out:newImageData():encode('png', 'n'..si..'.png'); return 0
  end
end
