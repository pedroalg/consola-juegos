require 'juego'
local G, E, A, N = require 'game', require 'escena', require 'art', require 'niveles'
local C, lg = nil, love.graphics
local FROM, TO = tonumber(os.getenv('T0')), tonumber(os.getenv('T1'))
function love.run()
  love.load()
  return function()
    love.event.pump(); math.randomseed(4)
    for q, l in ipairs(N.list) do if l.file == 'recorrido' then G.loadAct(q) end end
    G.st = 'play'; pcall(E.start); G.st = 'play'; G.fade = 0
    C = E.story
    local n = 0
    for i = 0, 60*40 do
      for k = 1, 2 do local I = {}; C.bot(G, I); if k == 2 and false then I.jumpP = nil end; G.step(1/120, I) end
      A.animate(G.p, 1/60); A.updateCape(G.p, 1/60, i/60); G.p.animT = G.p.animT + 0
      if G.t > TO or (C.backT and C.backT < 3.2) then return 0 end
      if i % 3 == 0 and G.t >= FROM then
        lg.origin(); lg.clear(0,0,0); love.draw()
        local nm = string.format('p_%05d_%d_%d.png', i, G.p.x+14-G.cam.x, G.p.y+45-G.cam.y)
        lg.captureScreenshot(function(im) im:encode('png', nm) end); lg.present()
      end
    end
    return 0
  end
end
