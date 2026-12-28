-- pelea de verdad en la sala de armas; guarda fotogramas
local DEMO = {11, 5, 10, 8}
local SECS = tonumber(os.getenv('SECS') or 5)
require 'juego'
local G, E, A = require 'game', require 'escena', require 'art'
local down, FD = {}, 1/50
love.keyboard.isDown = function(...) for _, k in ipairs{...} do if down[k] then return true end end return false end
local function tap(k) love.keypressed(k) end
local N = require 'niveles'
local n, seg, t, cd, hold, k = 0, 0, 0, 0, 0, 0
local first = os.getenv('SEG') and tonumber(os.getenv('SEG'))
local function start(i)
  for q, l in ipairs(N.list) do if l.sala then G.loadAct(q) end end
  G.st = 'play'; pcall(E.start); G.st = 'play'
  E.story.i = i; E.story.first = true; t = 0; G.fade = 0
end
local function bot(dt)
  local p = G.p; down = {}
  cd = cd - dt; hold = hold - dt
  if hold > 0 then down.x = true; return end
  local b, bd
  for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and e.state ~= 'kneel' then local d = math.abs(e.x-p.x); if not bd or d < bd then b, bd = e, d end end end
  if not b then return end
  local dir = b.x > p.x and 'right' or 'left'
  if bd < 60 and lastdir then dir = lastdir end; lastdir = dir
  if (b.state == 'windup' and not b.feint and b.t > b.wind-0.12) and bd < 190 and p.parryT <= 0 and k % 3 ~= 1 then k = k + 1; tap('v'); cd = 0.25; return end
  if t > 2.9 and t < 2.92 then tap('space'); cd = 0.5 end
  if not p.ground then down.space = true; down[dir] = true; if p.vy > -250 and p.jumps > 0 and p.flipT == 0 then tap('space') elseif bd < 90 and cd <= 0 and (p.flipT or 0) <= 0 then tap('x'); cd = 0.4 end; return end
  if bd > 105 then down[dir] = true elseif bd < 40 and not p.atk then down[dir == 'right' and 'left' or 'right'] = true; return end
  if bd < 118 and cd <= 0 and not p.atk and p.parryT <= 0 then
    if b.state == 'windup' and k % 3 ~= 1 then return end
    k = k + 1
    if k % 9 == 8 then hold = 0.56 else tap('x'); cd = 0.02 end
    if k % 9 == 8 then cd = 0.9 end
  elseif p.atk and p.atk.t > 0.1 and not p.atkQ and p.atk.n ~= 3 then tap('x') ; if p.atk.n == 2 then cd = 0.75 end end
end
function love.run()
  love.load(); math.randomseed(7)
  return function()
    love.event.pump(); for nm in love.event.poll() do if nm == 'quit' then return 0 end end
    if seg == 0 or t > SECS then seg = seg + 1; if not DEMO[seg] or (first and seg > 1) then return 0 end; start(DEMO[first or seg]) end
    for i = 1, 2 do bot(FD); love.update(FD); t = t + FD end
    if t > 0.5 then
      love.graphics.origin(); love.graphics.clear(0,0,0); love.draw()
      n = n + 1; local nm = string.format('f%d_%04d_%d_%d.png', first or 0, n, (G.p.x+14-G.cam.x)*0.75, (G.p.y+90-G.cam.y)*0.75)
      love.graphics.captureScreenshot(function(im) im:encode('png', nm) end); love.graphics.present()
    end
  end
end
