require 'juego'
local G = require 'game'; local E = require 'escena'
local upd, drw = love.update, love.draw
function love.run()
  return function()
    love.load()
    local act = tonumber(os.getenv('ACT'))
    local pts = {}
    for l in io.lines(os.getenv('PTS')) do if l:match('%S') and not l:match('^#') then local a = {}; for w in l:gmatch('%S+') do a[#a+1] = w end; pts[#pts+1] = a end end
    for _, a in ipairs(pts) do
      G.loadAct(act); G.st = 'play'
      if E.cur then E.cur = nil end
      local x, y = tonumber(a[2]), tonumber(a[3])
      for _, s in ipairs(a) do local f = s:match('^f:(.+)'); if f then G.flags[f] = true end end
      local p = G.p
      local secs = 1.2
      for _, s in ipairs(a) do secs = tonumber(s:match('^t:(.+)')) or secs end
      for i = 1, math.floor(secs*60) do
        p.x = x - p.w/2; p.y = y - p.h; p.vy = 0; p.vx = 0; p.hp = p.maxhp; p.inv = 1; p.dead = false; G.st = 'play'
        if i < 3 then G.snapCamera() end
        love.event.pump(); for _ in love.event.poll() do end
        upd(1/60)
      end
      local st; for _, s in ipairs(a) do st = s:match('^strip:(.+)') or st end
      if st then
        local W = love.graphics.newCanvas(1280, 720)
        for k = 1, 10 do
          for i = 1, 8 do p.x = x - p.w/2; p.y = y - p.h; p.vy = 0; p.vx = 0; p.hp = p.maxhp; p.inv = 1; G.pHidden = true; for _, e in ipairs(G.enemies) do if e.state == 'patrol' then e.sus = 0 end end; upd(1/60) end
          love.graphics.origin(); love.graphics.clear(0,0,0); drw()
          love.graphics.captureScreenshot(function(d) local o = love.image.newImageData(420, 260); o:paste(d, 0, 0, tonumber(st) - 210, 300, 420, 260); local f = io.open(os.getenv('SD')..'/z'..a[1]..k..'.png', 'wb'); f:write(o:encode('png'):getString()); f:close() end)
          love.graphics.present()
        end
      end
      if not os.getenv('HUD') then E.line = nil end
      love.graphics.origin(); love.graphics.clear(0, 0, 0); drw()
      love.graphics.captureScreenshot(function(d) local f = io.open(os.getenv('SD')..'/'..a[1]..'.png', 'wb'); f:write(d:encode('png'):getString()); f:close() end)
      love.graphics.present()
    end
    return 0
  end
end
