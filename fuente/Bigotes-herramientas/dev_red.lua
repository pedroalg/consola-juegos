-- piloto automático para probar_red.sh: juega, corta la conexión a mitad y hace capturas (carpeta de guardado de LÖVE)
return function(G, read)
  local L = require 'level'; local I, od, ou = G.I, love.draw, love.update; local rol = os.getenv('ROL'); local names = {'left','right','up','down','jump','act','start','pause','mute'}
  math.randomseed(rol == 'host' and 1 or 2)
  local t0, f, shot, fin = love.timer.getTime(), 0, {}, tonumber(os.getenv('T') or 60)
  local at = {4, 14, 24, 40, 50, 60, 72, 84, 96, 110, 125, 140}
  local function boss() for _, e in ipairs(G.ents) do if e.t == 'boss' then return e end end end
  local jumped, vine
  local paso, now = G.step, 0
  G.step = function()
      now = love.timer.getTime()-t0; f = f+1
      local t, p, b = {}, G.pl, boss(); local m = G.mate and G.mate()
      if G.st == 'title' or G.st == 'story' or G.st == 'clear' or G.st == 'over' then G.sel = 2; t.jump = now > 6 and f%60 < 2
      elseif G.st == 'play' then
        if now > 34 and rol == 'host' and not jumped then jumped = true; G.next = 3; G.fresh = true; G.st = 'load' end
        if jumped and L.n == 3 and jumped ~= 2 and G.st == 'play' and b then jumped = 2; G.cpi = 6; G.respawn(); b = boss(); if m then G.emit('g', {x=p.x, y=p.y}) end; p.x = b.a+20 end
        if L.n == 3 and rol == 'guest' and b and p.x < b.a-60 and now > 40 and G.st == 'play' and not vine then vine = true; p.x, p.y = b.a+30, 290 end
        local dx = b and b.x+20-p.x-5 or 0
        if L.n ~= 3 or not b or b.gone then t.right = true; t.jump = f%80 < 16; t.act = f%50 < 3
        elseif b.s == 'wait' then t.right = true
        elseif b.stun > 0 or b.s == 'recover' then t[dx > 0 and 'right' or 'left'] = math.abs(dx) > 26; t.act = math.abs(dx) < 34 and f%22 < 3
        elseif b.s == 'charge' and math.abs(dx) < 100 then t.jump = true; t[dx > 0 and 'right' or 'left'] = true end
        if m and m.down then t = {[m.x > p.x and 'right' or 'left']=math.abs(m.x-p.x) > 6} end
      end
      for _, a in ipairs(names) do local v = t[a] or false; I[a..'P'] = v and not I[a]; I[a] = v end
      paso()
  end
  love.draw = function()
    od()
    for i, s in ipairs(at) do if now > s and not shot[i] then shot[i] = true; love.graphics.captureScreenshot(rol..i..'.png'); print(('%4.0fs nivel %d %s compañero=%s jefe=%s fps %d'):format(now, L.n, G.st, tostring(G.mate and G.mate() ~= nil), boss() and boss().hp..boss().s or '-', love.timer.getFPS())) end end
    if now > fin then love.event.quit() end
  end
end
