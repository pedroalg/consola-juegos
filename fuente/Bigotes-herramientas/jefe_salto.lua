-- ¿Con cuánto margen se esquiva la embestida del Mastín saltando? luajit jefe_salto.lua ../Bigotes
package.path = arg[1]..'/?.lua;'..package.path
love = {math={random=math.random}}
local L, G = require 'level', require 'game'; local I = G.I
for _, mode in ipairs{'hacia', 'quieto'} do
  local o = {}
  for near = 30, 170, 5 do
    G.newGame(3); G.st = 'play'; G.cpi = 6; G.respawn(); local b; for _, e in ipairs(G.ents) do if e.t == 'boss' then b = e end end
    G.arena = {b.a, b.b}; b.x = b.b-60; b.dir = -1; b.s, b.st = 'charge', 200; b.stun = 0; local p = G.pl; p.x = b.a+150; p.y = b.y+b.h-p.h; p.inv = 0; G.crates = {}; local jumped, res, touch = 0, 'x', false
    for f = 1, 140 do
      local dx = b.x+b.w/2-p.x-5; if jumped == 0 and dx < near then jumped = f end
      local j = jumped > 0 and f-jumped < 20; local r = j and mode == 'hacia' or jumped > 0 and mode == 'hacia' and not p.ground
      for _, a in ipairs{'left','right','up','down','jump','act','start','pause','mute'} do local v = a == 'jump' and j or a == 'right' and r or false; I[a..'P'] = v and not I[a]; I[a] = v end
      local h = p.hp; G.step(); if p.hp < h then touch = true break end if b.stun > 0 or dx < -40 then break end
    end
    o[#o+1] = near..(touch and ':-' or ':OK')
  end
  print(mode, table.concat(o, ' '))
end
local b; for _, e in ipairs(G.ents) do if e.t == 'boss' then b = e end end; print('jefe', b.w, b.h, 'gato', G.pl.w, G.pl.h)
