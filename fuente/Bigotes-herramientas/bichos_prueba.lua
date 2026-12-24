-- Suelta a Bigotes por los niveles con un jugador torpe y cuenta qué hacen los enemigos. luajit bichos_prueba.lua ../Bigotes
package.path = arg[1]..'/?.lua;'..package.path
math.randomseed(3)
love = {math={random=math.random}}
local L, G = require 'level', require 'game'; local I = G.I
local states, sfx, pan = {}, {}, {}
G.sfx = function(n) sfx[n] = (sfx[n] or 0)+1 end
local function set(t) for _, a in ipairs{'left','right','up','down','jump','act','start','pause','mute'} do local v = t[a] or false; I[a..'P'] = v and not I[a] or false; I[a] = v end end
local hurtN, frames, kills = 0, 0, 0
for n = 1, L.COUNT do
  G.newGame(n); local h0 = sfx.hurt or 0
  for run = 0, 7 do
    G.respawn(); G.st = 'play'; local x = 60+(L.LW-200)*run/8; for ty = 5, 20 do local tx = math.floor(x/16); if L.map[ty][tx] ~= 0 and L.map[ty-1][tx] == 0 then G.pl.x, G.pl.y = x, ty*16-18 break end end
    local hold, jt, dir, dt = 0, 0, 1, 0
    for f = 1, 1500 do
      local pl, t = G.pl, {}
      if G.st ~= 'play' then if G.st == 'over' or G.st == 'clear' or G.st == 'win' then break end set{} G.step() goto c end
      dt = dt-1; if dt <= 0 then dt = math.random(40, 260); dir = math.random() < .7 and 1 or -1 end
      t[dir > 0 and 'right' or 'left'] = math.random() < .97
      if pl.vx == 0 and f%20 == 0 or math.random() < .012 then hold = math.random(5, 22) end
      if hold > 0 then hold = hold-1; t.jump = true end
      for _, e in ipairs(G.ents) do if (e.t == 'dog' or e.t == 'rat' or e.t == 'fly') and not e.dead and math.abs(e.x-pl.x) < 34 and math.abs(e.y-pl.y) < 30 and f%23 < 3 then t.act = true end end
      if math.random() < .004 then t.down = true; t.act = true end
      if math.random() < .01 then t.down = true end
      set(t); G.step(); frames = frames+1
      if pl.x ~= pl.x or pl.y ~= pl.y then error('NaN nivel '..n) end
      pan[pl.an] = (pan[pl.an] or 0)+1
      for _, e in ipairs(G.ents) do if e.s and math.abs(e.x-pl.x) < 460 and (e.t == 'dog' or e.t == 'rat' or e.t == 'fly') then local k = e.kind..'.'..(e.stun > 0 and 'stun' or e.s); states[k] = (states[k] or 0)+1; assert(e.x == e.x and e.y == e.y, 'NaN '..k); assert(e.an, k) end end
      ::c::
    end
  end
  print(n, L.name, 'golpes recibidos en 200 s:', (sfx.hurt or 0)-h0)
end
local function dump(t) local k = {} for a, v in pairs(t) do k[#k+1] = a..'='..v end table.sort(k) print(table.concat(k, ' ')) end
dump(states) dump(pan) dump(sfx)
