-- Un jugador automático pelea contra el Mastín: ¿se le puede ganar?, ¿cuánto dura? luajit jefe_prueba.lua ../Bigotes
package.path = arg[1]..'/?.lua;'..package.path
love = {math={random=math.random}}
local L, G = require 'level', require 'game'; local I = G.I
local win, times, hits, st = 0, 0, 0, {}
for run = 1, 30 do
  math.randomseed(run); G.newGame(3); G.st = 'play'; G.cpi = 6; G.respawn(); local boss; for _, e in ipairs(G.ents) do if e.t == 'boss' then boss = e end end
  G.pl.x = 283*16; local f, dmg, react, hold, near = 0, 0, 0, 0, 100
  while f < 9000 and G.st == 'play' and not boss.gone and boss.s ~= 'flee' do
    f = f+1; local p, t = G.pl, {}; local dx = boss.x+20-p.x-5; st[boss.s] = (st[boss.s] or 0)+1; if boss.s == 'warn' then near = 80+math.random(0, 60) end -- a veces salta tarde o pronto
    if boss.s == 'wait' then t.right = true
    elseif boss.stun > 0 or boss.s == 'recover' then t[dx > 0 and 'right' or 'left'] = math.abs(dx) > 26; t.act = math.abs(dx) < 34 and f%22 < 3; if math.abs(dx) > 40 and math.abs(p.vx) < .2 then t.jump = f%30 < 18 end
    else -- reacciona tarde (12 pasos) y a veces falla
      if boss.s == 'charge' and math.abs(dx) < near and (dx > 0) ~= (boss.dir > 0) or boss.s == 'leap' and boss.vy > 2 and math.abs(dx) < 80 then react = react+1 else react = 0 end
      if react == 1 then hold = 20 end; if hold > 0 then hold = hold-1 end
      if react > 0 or hold > 0 then t.jump = hold > 0; if boss.s == 'charge' then t[dx > 0 and 'right' or 'left'] = true else t[dx > 0 and 'left' or 'right'] = true end
      elseif boss.s ~= 'charge' and math.abs(dx) < 90 then t[dx > 0 and 'left' or 'right'] = true end
      for _, e in ipairs(G.ents) do if e.t == 'dog' and not e.dead and math.abs(e.x-p.x) < 36 and f%25 < 3 then t.act = true end end
    end
    for _, a in ipairs{'left','right','up','down','jump','act','start','pause','mute'} do local v = t[a] or false; I[a..'P'] = v and not I[a]; I[a] = v end
    local h = p.hp; G.step(); if G.pl.hp < h then dmg = dmg+1; local k = 'daño en '..boss.s; for _, e in ipairs(G.ents) do if e.t == 'dog' and not e.dead and math.abs(e.x-p.x) < 30 then k = 'daño de un perro' end end st[k] = (st[k] or 0)+1 end
    assert(p.x == p.x and boss.x == boss.x)
  end
  if boss.s ~= 'flee' then st['muere con jefe a '..boss.hp] = (st['muere con jefe a '..boss.hp] or 0)+1 end
  if boss.s == 'flee' then win = win+1; times = times+f/60; assert(G.arena == nil) end; hits = hits+dmg
end
print('ganados', win, 'de 30, duración media', math.floor(times/math.max(1, win)), 's, golpes recibidos por combate', hits/30)
local o = {} for k, v in pairs(st) do o[#o+1] = k..'='..v end print(table.concat(o, ' '))
