-- Pruebas de desarrollo (no se incluye en el .love)
local D = {}
local ctx
local shots = {}
local frame = 0

local function simMatch(M, Teams, a, b, humans, script, secs)
  local m = M.new{home=Teams[a], away=Teams[b], humans=humans or {}, diff=D.diff or 2, halfLen=secs/2}
  local stats = {kicks=0, goals=0, throw=0, corner=0, goalkick=0, saves=0, catches=0, tackles=0, posts=0, steps=0, stuckPhase=0}
  local lastPhase, phaseTime = m.phase, 0
  for i = 1, 60*secs*1.6 do
    local inp = script and {script(m, i)} or nil
    M.update(m, 1/60, inp)
    stats.steps = i
    for _, e in ipairs(m.events) do
      local n = e[1]
      if n == 'kick' then stats.kicks = stats.kicks + 1 end
      if n == 'save' then stats.saves = stats.saves + 1 end
      if n == 'catch' then stats.catches = stats.catches + 1 end
      if n == 'tackle' then stats.tackles = stats.tackles + 1 end
      if n == 'deflect' then stats.defl = (stats.defl or 0) + 1 end
      if n == 'header' then stats.head = (stats.head or 0) + 1 end
      if n == 'pass' then stats.passes = (stats.passes or 0) + 1 end
      if n == 'own' then stats[e[2]] = (stats[e[2]] or 0) + 1 end
      if n == 'post' then stats.posts = stats.posts + 1 end
      if n == 'shot' then stats.shots = (stats.shots or 0) + 1 end
    end
    for k in pairs(m.events) do m.events[k] = nil end
    if m.phase == 'restart' and lastPhase ~= 'restart' then stats[m.rs.kind] = (stats[m.rs.kind] or 0) + 1 end
    if m.phase ~= lastPhase then lastPhase, phaseTime = m.phase, 0 else phaseTime = phaseTime + 1/60 end
    if m.phase ~= 'play' and m.phase ~= 'end' and phaseTime > 12 then stats.stuckPhase = stats.stuckPhase + 1; print('STUCK', m.phase, m.rs and m.rs.kind) break end
    local bl = m.ball
    if bl.x ~= bl.x or bl.y ~= bl.y then print('NaN ball'); break end
    if m.phase == 'end' and m.phaseT > 1 then break end
  end
  stats.score = m.score[1]..'-'..m.score[2]
  stats.clock = m.half..' '..math.floor(m.clock)
  return stats, m
end

function D.run(c)
  ctx = c
  local M, Teams = c.M, c.Teams
  if c.app and love.window then end
  if (arg and true) and os.getenv('GT') ~= 'shots' and not D.shotsMode() then
    local t0 = love.timer.getTime()
    local total = {}
    for r = 1, 3 do
      local a = love.math.random(#Teams); local b = (a % #Teams) + 1
      local st = simMatch(M, Teams, a, b, {}, nil, 300)
      local parts = {}
      for k, v in pairs(st) do parts[#parts+1] = k..'='..tostring(v) end
      table.sort(parts)
      print(Teams[a].short..' v '..Teams[b].short, table.concat(parts, ' '))
    end
    -- jugador humano "listo": va al balón, avanza hacia la portería y dispara cerca del área
    for _, diff in ipairs{1, 2, 3} do
      D.diff = diff
      local held = 0
      local st, m = simMatch(M, Teams, 16, 4, {1, nil}, function(m, i)
        local t = m.teams[1]
        local p = t.ctrlP
        local b = m.ball
        local inp = {mx=0, my=0}
        if not p then return inp end
        if m.phase == 'restart' then inp.passP = (i % 30 == 0) return inp end
        if b.owner == p then
          local gy = t.a*M.HL
          local dx, dy, d = M.norm(-p.x, gy - p.y)
          inp.mx, inp.my = dx, dy
          if d < 19 then
            held = held + 1
            inp.shoot = held < 14; inp.shootP = held == 1
          else held = 0 end
          local near = 99
          for _, o in ipairs(t.opp.players) do local dd = math.sqrt((o.x-p.x)^2 + (o.y-p.y)^2) if dd < near then near = dd end end
          if near < 1.6 and d > 19 and i % 20 == 0 then inp.passP = true end
        else
          held = 0
          local dx, dy, d = M.norm(b.x - p.x, b.y - p.y)
          inp.mx, inp.my = dx, dy
          if b.owner and b.owner.team ~= t and d < 2.2 and i % 45 == 0 then inp.shootP = true end
        end
        return inp
      end, 360)
      st.diff = diff
      local parts = {}
      for k, v in pairs(st) do parts[#parts+1] = k..'='..tostring(v) end
      table.sort(parts)
      print('HUMAN', table.concat(parts, ' '))
    end
    -- córner, banda y saque de puerta forzados, con jugador humano
    for _, how in ipairs{'passP', 'shootP'} do
      for _, case in ipairs{'corner', 'throw', 'goalkick'} do
        local m = M.new{home=Teams[1], away=Teams[2], humans={1, nil}, diff=2, halfLen=600}
        for i = 1, 200 do M.update(m, 1/60, {{}}) end
        m.phase = 'play'; m.rs = nil
        local t1 = m.teams[1]
        local b = m.ball
        b.owner = nil
        local gy = t1.a*M.HL
        if case == 'corner' then b.x, b.y, b.vx, b.vy, b.z = 12, gy - t1.a*.5, 0, t1.a*8, 0; m.lastTeam = t1.opp
        elseif case == 'goalkick' then b.x, b.y, b.vx, b.vy, b.z = 12, gy - t1.a*.5, 0, t1.a*8, 0; m.lastTeam = t1
        else b.x, b.y, b.vx, b.vy, b.z = M.HW - .5, 0, 8, 0, 0; m.lastTeam = t1.opp end
        local seen, done = false, false
        for i = 1, 60*12 do
          local inp = {}
          if m.phase == 'restart' and m.rs.kind ~= 'kickoff' then seen = m.rs.kind; if m.rs.ready and i % 20 == 0 then inp[how] = true end end
          if seen and m.phase == 'play' then done = true end
          M.update(m, 1/60, {inp})
          for k in pairs(m.events) do m.events[k] = nil end
          if done and i % 60 == 0 then break end
        end
        print('SETPIECE', case, how, 'seen=', seen, 'resumed=', done, 'phase=', m.phase, 'ball', math.floor(m.ball.x), math.floor(m.ball.y))
      end
    end
    print('tiempo', love.timer.getTime() - t0)
    love.event.quit()
    return
  end
end

function D.ff(sec)
  local m = ctx.getMatch()
  for i = 1, sec*60 do ctx.M.update(m, 1/60, {{}, {}}) end
end

function D.shotsMode() for _, a in ipairs(arg or {}) do if a == '--shots' then return true end end return false end

-- secuencia de capturas
local plan
function D.afterDraw()
  frame = frame + 1
  if frame % 20 == 0 then print('frame', frame, love.timer.getFPS()) end
  local app = ctx.app
  if not plan then
    plan = {
      {f=40, fn=function() end, shot='01_title.png'},
      {f=45, fn=function() app.screen = 'teams'; app.step = 1; app.cursor = 4 end},
      {f=60, shot='02_teams.png'},
      {f=62, fn=function() ctx.menuAction('ok'); app.cursor = 16 end},
      {f=70, shot='03_teams2.png'},
      {f=72, fn=function() app.mode = 3; ctx.menuAction('ok') end},
      {f=118, fn=function() love.touchpressed(1, 300, 600); love.touchmoved(1, 330, 560) end},
      {f=120, shot='04_kickoff.png'},
      {f=121, fn=function() love.touchreleased(1); love.keypressed('left') end},
      {f=122, fn=function() D.ff(14) end},
      {f=130, shot='05_play.png'},
      {f=132, fn=function() D.ff(9) end},
      {f=140, shot='06_play.png'},
      {f=142, fn=function() D.ff(13) end},
      {f=150, shot='07_play.png'},
      {f=152, fn=function() D.ff(11) end},
      {f=160, shot='08_play.png'},
      {f=161, fn=function() local m = ctx.getMatch(); for i = 1, 60*120 do ctx.M.update(m, 1/60, {{}, {}}); if m.phase == 'goal' and m.phaseT > .6 then break end end end},
      {f=163, shot='08b_goal.png'},
      {f=164, fn=function() local m = ctx.getMatch(); for i = 1, 60*120 do ctx.M.update(m, 1/60, {{}, {}}); if m.phase == 'play' and m.ball.z > 1.2 then break end end end},
      {f=166, shot='08c_air.png'},
      {f=162, fn=function() local m = ctx.getMatch(); m.ball.x, m.ball.y, m.ball.vx, m.ball.vy, m.ball.owner = 0, 40, 0, 0, nil; m.cam.y = 45 end},
      {f=180, shot='09_goalmouth.png'},
      {f=182, fn=function() local m = ctx.getMatch(); m.ball.x, m.ball.y, m.ball.vx, m.ball.vy, m.ball.owner = 0, -38, 0, 0, nil; m.cam.y = -45 end},
      {f=200, shot='10_topgoal.png'},
      {f=202, fn=function() app.paused = true end},
      {f=206, shot='11_pause.png'},
      {f=208, fn=function() app.paused = false; local m = ctx.getMatch(); m.half = 2; for i = 1, 60*60 do ctx.M.update(m, 1/60, {{}, {}}); if m.phase == 'play' then m.clock = m.halfLen end if m.phase == 'end' then break end end end},
      {f=330, fn=function() local m = ctx.getMatch(); m.phaseT = 3 end},
      {f=332, shot='12_end.png'},
      {f=335, fn=function() love.event.quit() end},
    }
  end
  for _, p in ipairs(plan) do
    if p.f == frame then
      if p.fn then p.fn() end
      if p.shot then love.graphics.captureScreenshot(p.shot) end
    end
  end
end


-- carátula 512x512
function D.cover(R, fontFile)
  local g = love.graphics
  local c = g.newCanvas(512, 512, {msaa=8})
  g.setCanvas(c)
  g.clear(.24, .55, .21)
  -- franjas de césped en diagonal
  for i = -10, 20 do
    if i % 2 == 0 then g.setColor(.29, .62, .25) else g.setColor(.25, .55, .21) end
    g.polygon('fill', i*48, 0, i*48 + 48, 0, i*48 + 48 - 300, 512, i*48 - 300, 512)
  end
  -- línea del área y punto
  g.setColor(.96, .97, .93); g.setLineWidth(6)
  g.line(-10, 400, 520, 330)
  -- sombra y muñeco grande
  local kit = {shirt={.98, .45, .1}, second={.1, .15, .35}, pattern='stripes', shorts={.1, .15, .35}, socks={.98, .45, .1}}
  g.setColor(0, 0, 0, .28)
  g.push(); g.translate(250, 448); g.rotate(.22); g.ellipse('fill', 0, 0, 110, 26); g.pop()
  g.push(); g.translate(185, 448); g.scale(6.3)
  R.figure(kit, {.93, .72, .56}, {.14, .09, .06}, 1, 0, 1.15, true, 9, {view='side'})
  g.pop()
  -- balón volando con estela
  local bx, by = 395, 250
  for i = 1, 5 do
    g.setColor(1, 1, 1, .12*i)
    g.circle('fill', bx - (6 - i)*26, by + (6 - i)*20, 20 - (6 - i)*1.5)
  end
  g.setColor(0, 0, 0, .25); g.ellipse('fill', bx - 40, 440, 30, 9)
  g.setColor(1, 1, 1); g.circle('fill', bx, by, 30)
  g.setColor(.1, .1, .12)
  g.circle('fill', bx + 9, by - 6, 9, 5); g.circle('fill', bx - 13, by + 9, 6, 5); g.circle('fill', bx - 4, by - 20, 5, 5)
  g.setColor(.06, .06, .08); g.setLineWidth(4); g.circle('line', bx, by, 30)
  -- título
  local f = g.newFont(fontFile, 112)
  local s = 'GOLAZO'
  local w = f:getWidth(s)
  g.setFont(f)
  local x, y = 256 - w/2, 2
  g.setColor(.06, .06, .08)
  for dx = -7, 7, 1 do for dy = -7, 7, 1 do if dx*dx + dy*dy <= 49 then g.print(s, x + dx, y + dy + 4) end end end
  g.setColor(1, .86, .22); g.print(s, x, y)
  g.setCanvas()
  c:newImageData():encode('png', 'cover.png')
  print('cover ok')
end

return D
