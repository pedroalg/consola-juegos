-- Pruebas de Golazo (no va dentro del .love). Lo carga main.lua si existe dev.lua junto a él.
-- GZ=sim  : partidos CPU contra CPU acelerados con estadísticas
-- GZ=shots: capturas de pantalla de menús y partido
-- GZ=human: un jugador "humano" automático que regatea y chuta
return function(app, ctx)
  local M, Teams = ctx.M, ctx.Teams
  local mode = os.getenv('GZ') or 'shots'
  local res = os.getenv('RES')
  if res then local rw, rh = res:match('(%d+)x(%d+)'); love.window.setMode(tonumber(rw), tonumber(rh)); if love.resize then love.resize(tonumber(rw), tonumber(rh)) end end
  app.noIntro = mode ~= 'presentacion'
  local function sim(m, secs, script)
    local st = {}
    local still, lastPhase, phaseT = 0, m.phase, 0
    for i = 1, secs*60 do
      local inp = script and script(m, i) or nil
      M.update(m, 1/60, inp)
      for _, e in ipairs(m.events) do
        local k = e[1] == 'whistle' and e[2] or e[1]
        st[k] = (st[k] or 0) + 1
        if st._shot and k ~= 'kick' and k ~= 'shot' and k ~= 'bounce' and k ~= 'dive' then
          local kk = 'tiro' .. st._shot .. '>' .. k .. ((k == 'control' or k == 'header') and (e[2] == st._shot and 'Propio' or 'Rival') or '')
          st[kk] = (st[kk] or 0) + 1; st._shot = nil
        end
        if k == 'shot' then st._shot = e[2] end
      end
      for k in pairs(m.events) do m.events[k] = nil end
      if m.phase == lastPhase then phaseT = phaseT + 1/60 else lastPhase, phaseT = m.phase, 0 end
      if m.phase == 'restart' and phaseT > 8 then st.stuckRestart = (st.stuckRestart or 0) + 1; phaseT = 0 end
      local b = m.ball
      if m.phase == 'play' and not b.owner and b.vx*b.vx + b.vy*b.vy < .01 then still = still + 1/60 else still = 0 end
      if still > 5 then st.stuckBall = (st.stuckBall or 0) + 1; still = 0 end
      if m.phase == 'end' then break end
    end
    for _, c in ipairs(m.cards or {}) do st['tarjeta_' .. c.card] = (st['tarjeta_' .. c.card] or 0) + 1 end
    if m.pens then st.tanda = 1; st.tandaTiros = m.shoot.n[1] + m.shoot.n[2]; st.tandaGoles = m.pens[1] + m.pens[2] end
    if m.phase ~= 'end' then st.sinAcabar = 1 end
    return st
  end
  local hold = 0
  local function bot(m, i)
        local tm = m.teams[1]
        local p = tm.ctrl
        local b = m.ball
        local inp = {mx=0, my=0}
        if not p then return {inp} end
        if b.owner == p then
          local gx = M.HL*tm.dir
          local dx, dy = M.norm(gx - p.x, -p.y)
          inp.mx, inp.my = dx, dy
          local d = M.len(gx - p.x, p.y)
          if b.hold then if i % 40 == 0 then inp.a, inp.aP = true, true end
          elseif d < 21 then
            hold = hold + 1; inp.a = hold < 22; inp.aP = hold == 1
            inp.my = (p.y > 0 and -1 or 1)*.7; inp.mx = tm.dir*.7
          elseif i % 200 == 0 then inp.aP, inp.a = true, true end
        else
          hold = 0
          local o = b.owner
          local tx, ty = b.x + b.vx*.3, b.y + b.vy*.3
          local dx, dy, d = M.norm(tx - p.x, ty - p.y)
          inp.mx, inp.my = dx, dy
          if o and o.team ~= tm and d < 2 and i % 30 == 0 then inp.bP = true end
          if i % 120 == 0 and d > 15 then inp.aP, inp.a = true, true end
        end
        return {inp}
  end
  if mode == 'cover' then
    local R, g = ctx.R, love.graphics
    local c = g.newCanvas(512, 512, {msaa=8})
    g.setCanvas(c)
    g.clear(.13, .42, .2)
    -- césped con franjas diagonales
    for i = -8, 16 do
      g.setColor(i % 2 == 0 and {.24, .6, .28} or {.2, .54, .25})
      g.polygon('fill', i*48, 512, i*48 + 48, 512, i*48 + 48 + 300, 0, i*48 + 300, 0)
    end
    -- luz de estadio
    for r = 300, 20, -20 do g.setColor(1, 1, .9, .02); g.circle('fill', 256, -40, r) end
    -- red de la portería al fondo a la derecha
    g.setColor(1, 1, 1, .18); g.rectangle('fill', 330, 150, 182, 150)
    g.setColor(1, 1, 1, .5); g.setLineWidth(1.5)
    for x = 330, 512, 16 do g.line(x, 150, x, 300) end
    for y = 150, 300, 16 do g.line(330, y, 512, y) end
    g.setColor(.05, .05, .08); g.setLineWidth(12); g.line(330, 310, 330, 142, 520, 142)
    g.setColor(1, 1, 1); g.setLineWidth(8); g.line(330, 310, 330, 142, 520, 142)
    -- estela y balón
    for i = 1, 10 do
      g.setColor(1, 1, 1, .05 + i*.03)
      g.setLineWidth(4 + i*2)
      g.line(240 + (i - 1)*17, 330 - (i - 1)*11, 240 + i*17, 330 - i*11)
    end
    local bx, by, br = 420, 212, 26
    g.setColor(.05, .05, .08); g.circle('fill', bx, by, br + 4)
    g.setColor(1, 1, 1); g.circle('fill', bx, by, br)
    g.setColor(.12, .12, .16); g.circle('fill', bx + 6, by - 4, 8); g.circle('fill', bx - 10, by + 9, 6); g.circle('fill', bx - 8, by - 12, 5)
    g.setColor(1, 1, 1, .6); g.circle('fill', bx - 9, by - 9, 6)
    -- jugador grande
    local T = ctx.Teams[16]
    if false then R.sprite(175, 365, 6.2, ctx.Teams[4].home, 2, 9, {.85, .64, .48}, {.12, .08, .06}, false) end
    -- título
    local f = g.newFont('font/baloo2-bold.ttf', 120)
    g.setFont(f)
    local s = 'GOLAZO'
    local w = f:getWidth(s)
    local x, y = 256 - w/2, -8
    g.setColor(.05, .06, .1)
    for dx = -6, 6, 3 do for dy = -6, 6, 3 do g.print(s, x + dx, y + dy + 4) end end
    g.setColor(1, .84, .2); g.print(s, x, y)
    g.setCanvas()
    c:newImageData():encode('png', 'cover.png')
    love.event.quit()
    return
  end
  if mode == 'salida' then
    -- salida de balón: un central humano parado con el balón; ¿dónde se coloca el resto?
    for _, tc in ipairs{{'4-4-2', 'equilibrado'}, {'4-3-3', 'ofensivo'}, {'5-3-2', 'defensivo'}} do
      local m = M.new{home=Teams[16], away=Teams[4], humans={true}, diff=2, halfLen=999, teamsMod=Teams, tactics={{form=tc[1], style=tc[2]}}}
      M.kickoff(m, 1, true)
      for i = 1, 60*14 do
        local tm, b = m.teams[1], m.ball
        local cb = tm.players[4]
        if i > 200 and m.phase == 'play' then
          if b.owner and b.owner.team ~= tm then b.owner = nil end
          if b.owner ~= cb then cb.x, cb.y = -30, 7; b.x, b.y, b.z, b.vx, b.vy, b.vz = -29.5, 7, 0, 0, 0, 0; b.owner = cb; m.poss = tm; tm.ctrl = cb end
          for _, o in ipairs(m.teams[2].players) do if not o.gk and math.abs(o.x - cb.x) < 6 and math.abs(o.y - cb.y) < 6 then o.x = o.x + 8 end end
        end
        M.update(m, 1/60, i < 200 and {{aP = i == 60, a = false}} or {{}})
      end
      local t = {}
      for j, p in ipairs(m.teams[1].players) do t[#t+1] = string.format('%d%s(%.0f,%.0f)', j, p.role, p.x, p.y) end
      print(tc[1], tc[2], table.concat(t, ' '))
    end
    love.event.quit()
    return
  end
  if mode == 'faltas' then
    -- saque de falta del jugador: distintas distancias y cargas; qué pasa con el balón
    local function try(dist, y, hold, aim, pre)
      local m = M.new{home=Teams[16], away=Teams[4], humans={true}, diff=2, halfLen=999, teamsMod=Teams}
      M.kickoff(m, 1, true)
      for i = 1, 30 do M.update(m, 1/60, {{}}); m.events = {} end
      local tm = m.teams[1]
      if pre then tm.charge = .1 end
      M.restart(m, 'freekick', tm, (M.HL - dist)*tm.dir, y)
      local ready, kicked, out, t0
      for i = 1, 60*12 do
        local rs = m.rs
        local inp = {mx=tm.dir, my=aim*.6}
        if m.phase == 'restart' and rs and rs.ready then
          ready = ready or i
          local k = i - ready
          if k == 30 then inp.aP = true end
          if k >= 30 and k < 30 + hold*60 then inp.a = true end
        end
        M.update(m, 1/60, {inp})
        if m.phase ~= 'restart' and not kicked then kicked = i; t0 = ready and (i - ready)/60 end
        for _, e in ipairs(m.events) do
          local k = e[1]
          if kicked and not out and (k == 'goal' or k == 'save' or k == 'catch' or k == 'block' or k == 'post' or k == 'beaten'
            or (k == 'whistle' and e[2] ~= 'freekick') or k == 'header' or k == 'control' or k == 'offside') then
            out = k == 'whistle' and e[2] or k
            if k == 'control' or k == 'header' then out = out .. (e[2] == 1 and 'Propio' or 'Rival') end
            if k == 'beaten' then out = nil end
          end
        end
        m.events = {}
        if out then break end
      end
      return out or 'nada', ready and ready/60 or -1, t0 or -1
    end
    for _, dist in ipairs{17, 22, 28} do
      for _, hold in ipairs{.35, .45, .55, .65, .8} do
        local res = {}
        local rt, kt
        for k = 1, 40 do
          local o, r, t = try(dist, (k % 5 - 2)*4, hold, k % 2 == 0 and 1 or -1)
          res[o] = (res[o] or 0) + 1; rt, kt = r, t
        end
        local line = {}
        for k, v in pairs(res) do line[#line+1] = k .. '=' .. v end
        table.sort(line)
        print(('dist %d carga %.2f  listo %.1fs tiro a %.2fs | %s'):format(dist, hold, rt, kt, table.concat(line, ' ')))
      end
    end
    local o, r, t = try(22, 0, .5, 1, true)
    print('con carga pendiente: ', o, r, t)
    love.event.quit()
    return
  end
  if mode == 'anim' then
    -- hoja de la carrera: 12 fotogramas en 4 direcciones, ampliada
    local R, g = ctx.R, love.graphics
    local n = 0
    love.draw = function()
      g.clear(.2, .5, .25)
      local kit = Teams[16].home
      for row, d in ipairs{0, 1, 2, 4} do
        if os.getenv('JOG') then
          for i, f in ipairs(os.getenv("JOG") == "9" and {0, 4, 22, 55, 28, 25, 23, 26} or os.getenv("JOG") == "7" and {90, 91, 92, 93, 94, 95, 120, 121, 122, 123, 124, 125} or os.getenv("JOG") == "8" and {112, 113, 114, 115, 116, 117, 118, 119, 126, 127, 96, 100} or os.getenv("JOG") == "6" and {0, 64, 1, 65, 2, 66, 85, 86, 88, 89, 90, 58} or os.getenv("JOG") == "5" and {22, 55, 56, 23, 57, 25, 58, 59, 60, 61, 62, 63} or os.getenv("JOG") == "3" and {40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51} or os.getenv("JOG") == "4" and {52, 53, 54, 25, 27, 26} or os.getenv("JOG") == "2" and {33, 35, 36, 37, 38, 32} or {13, 14, 15, 16, 17, 18, 19, 20, 0, 28, 29, 26}) do R.sprite(i*100 - 30, row*170, 2.6, kit, d, f, {.9, .7, .55}, {.15, .1, .07}, false) end
        else
          for f = 1, 12 do R.sprite(f*100 - 30, row*170, 2.6, kit, d, f, {.9, .7, .55}, {.15, .1, .07}, false) end
        end
      end
      n = n + 1
      if n == 5 then g.captureScreenshot(function(d) d:encode('png', 'anim.png') end) end
      if n > 8 then love.event.quit() end
    end
    return
  end
  if mode == 'film' then
    local orig = M.update
    local i = 0
    M.update = function(m, dt, inp) if m == ctx.getMatch() then i = i + 1; inp = bot(m, i) end return orig(m, dt, inp) end
    app.mode = 1; ctx.startMatch()
    local od, fr, n = love.draw, 0, 0
    local skip = tonumber(os.getenv('SKIP') or 600)
    love.draw = function() od(); fr = fr + 1
      if fr > skip and fr % 15 == 0 then n = n + 1; love.graphics.captureScreenshot(function(d) d:encode('png', ('film%03d.png'):format(n)) end) end
      if n >= 24 then love.event.quit() end end
    return
  end
  if mode == 'deriva' then
    -- el que saca (humano, sin pulsar botón y con el joystick empujado) no debe separarse del balón
    for _, kind in ipairs{'throw', 'freekick', 'corner', 'goalkick'} do
      local worst = 0
      for k = 1, 8 do
        local m = M.new{home=Teams[16], away=Teams[4], humans={true}, diff=2, halfLen=999, teamsMod=Teams}
        for i = 1, 200 do M.update(m, 1/60, {{mx=0, my=0}}); for q in pairs(m.events) do m.events[q] = nil end end
        local x, y = (k - 4)*9, (k % 2 == 0 and 1 or -1)*M.HW
        if kind == 'freekick' then y = (k - 4)*6 elseif kind == 'corner' then x = M.HL*m.teams[1].dir elseif kind == 'goalkick' then x, y = -(M.HL - 5.5)*m.teams[1].dir, 4 end
        M.restart(m, kind, m.teams[1], x, y)
        for i = 1, 60*5 do
          M.update(m, 1/60, {{mx=(k % 3 - 1), my=(k % 2 == 0 and 1 or -1)}})
          for q in pairs(m.events) do m.events[q] = nil end
          local rs = m.rs
          if m.phase == 'restart' and rs and rs.ready then worst = math.max(worst, M.len(rs.taker.x - m.ball.x, rs.taker.y - m.ball.y)) end
        end
      end
      print(('deriva %s: el que saca se separa del balón como mucho %.2f m'):format(kind, worst))
    end
    love.event.quit()
    return
  end
  if mode == 'throw' then
    -- fuerza saques de banda (CPU y humano) y cuenta cuántos se encadenan
    for _, hum in ipairs{false, true} do
      local m = M.new{home=Teams[16], away=Teams[4], humans=hum and {true} or {}, diff=2, halfLen=999, teamsMod=Teams}
      local n, log = 0, {}
      for k = 1, 6 do
        local b = m.ball
        m.phase, m.rs = 'play', nil
        b.owner, b.hold = nil, false
        b.x, b.y, b.z, b.vx, b.vy, b.vz = (k - 3)*10, (k % 2 == 0 and 1 or -1)*(M.HW - 1), 0, 0, (k % 2 == 0 and 1 or -1)*12, 0
        b.lastTeam = m.teams[k % 2 + 1]
        local throws, last = 0, nil
        for i = 1, 60*10 do
          local inp = {mx=0, my=0}
          if hum and i % 50 == 0 then inp.a, inp.aP = true, true end
          M.update(m, 1/60, {inp})
          for _, e in ipairs(m.events) do if e[1] == 'whistle' then throws = throws + 1; last = e[2] end end
          for q in pairs(m.events) do m.events[q] = nil end
        end
        log[#log+1] = throws .. (last or '')
      end
      print((hum and 'humano: ' or 'cpu: ') .. table.concat(log, ' '))
    end
    love.event.quit()
    return
  end
  if mode == 'sim' then
    local tot, n = {}, tonumber(os.getenv('N') or 6)
    for k = 1, n do
      local a = love.math.random(#Teams); local b = a % #Teams + 1
      local m = M.new{home=Teams[a], away=Teams[b], humans={}, diff=(k % 3) + 1, halfLen=os.getenv('TANDA') == '2' and 4 or 150, teamsMod=Teams, shootout=os.getenv('TANDA') ~= nil}
      local st = sim(m, 520)
      local line = {}
      st._shot = nil
      for key, v in pairs(st) do tot[key] = (tot[key] or 0) + v; line[#line+1] = key .. '=' .. v end
      table.sort(line)
      print(('partido %d dif %d  %s %d-%d %s  | %s'):format(k, m.diff, m.teams[1].def.short, m.score[1], m.score[2], m.teams[2].def.short, table.concat(line, ' ')))
    end
    local line = {}
    for key, v in pairs(tot) do line[#line+1] = key .. '=' .. string.format('%.1f', v/n) end
    table.sort(line)
    print('MEDIA por partido: ' .. table.concat(line, ' '))
    love.event.quit()
    return
  end
  if mode == 'human' then
    -- humano: regatea hacia la portería rival y chuta manteniendo; sin balón pulsa A para cambiar
    local n, tot = tonumber(os.getenv('N') or 4), {}
    for k = 1, n do
      local m = M.new{home=Teams[16], away=Teams[(k*3) % 20 + 1], humans={true}, diff=k % 3 + 1, halfLen=150, teamsMod=Teams}
      local st = sim(m, 400, bot)
      local line = {}
      st._shot = nil
      for key, v in pairs(st) do tot[key] = (tot[key] or 0) + v; line[#line+1] = key .. '=' .. v end
      table.sort(line)
      print(('humano %d dif %d  %d-%d | %s'):format(k, m.diff, m.score[1], m.score[2], table.concat(line, ' ')))
    end
    love.event.quit()
    return
  end
  -- capturas
  local frame, step = 0, 0
  local plan = {
    {60, 'titulo', function() end},
    {5, 'titulo-tactil', function() ctx.setInput('touch') end},
    {5, 'equipos', function() ctx.setInput('kb'); app.screen = 'teams'; app.step = 1; app.cursor = 16 end},
    {5, 'saque', function() app.mode = 1; app.home, app.away = 16, 4; ctx.startMatch() end},
    {200, 'juego1', function() end},
    {240, 'juego2', function() end},
    {300, 'juego3', function() end},
    {300, 'juego4', function() end},
    {5, 'pausa', function() app.paused = true end},
    {5, 'final', function() app.paused = false; local m = ctx.getMatch(); m.score = {2, 1}; M.endHalf(m); m.half = 2; M.endHalf(m) end},
    {120, 'final2', function() end},
  }
  if mode == 'reglas' then
    local function mm() return ctx.getMatch() end
    plan = {
      {5, 'r0', function() app.mode = 3; app.home, app.away = 16, 4; ctx.startMatch() end},
      {165, 'r-falta', function() local m = mm(); M.restart(m, 'freekick', m.teams[1], M.HL - 24, -5) end},
      {150, 'r-penalti', function() local m = mm(); M.restart(m, 'penalty', m.teams[1], M.HL - 11, 0) end},
      {70, 'r-tarjeta', function() local m = mm(); local p = m.teams[2].players[4]
        m.phase, m.phaseT = 'foul', 0; m.pend = {kind='freekick', team=m.teams[1], x=0, y=0, card='yellow', by=p, on=m.teams[1].players[9]}
        m.events[#m.events+1] = {'foul', 2, 'yellow'} end},
      {120, 'r-roja', function() local m = mm(); m.teams[2].players[5].off = true; m.reds = {0, 1} end},
      {200, 'r-tanda', function() local m = mm(); m.rules.shootout = true; M.startShootout(m) end},
      {600, 'r-tanda2', function() end},
    }
  end
  if mode == 'ambiente' then
    local function mm() return ctx.getMatch() end
    local function goal() local m = mm(); local b = m.ball; b.owner = nil; b.x, b.y, b.z, b.vx, b.vy, b.vz = (M.HL - 1.5)*m.teams[1].dir, 2.5, .3, 30*m.teams[1].dir, 0, 1; for _, p in ipairs(m.all) do if p.gk then p.stun = 2 end end end
    plan = {
      {5, 'a-opciones', function() app.screen = 'options'; app.osel = 3 end},
      {240, 'a-dia', function() app.mode = 3; app.weather = 2; app.home, app.away = 16, 4; ctx.startMatch() end},
      {240, 'a-noche', function() app.weather = 3; ctx.startMatch() end},
      {240, 'a-lluvia', function() app.weather = 4; ctx.startMatch() end},
      {400, 'a-nochelluvia', function() app.weather = 5; ctx.startMatch() end},
      {40, 'a-gol', goal},
      {300, 'a-repe', function() end},
      {200, 'a-repe2', function() end},
      {420, 'a-tras', function() end},
    }
  end
  if mode == 'presentacion' then
    local function mm() return ctx.getMatch() end
    plan = {
      {5, 'p0', function() app.mode = 1; app.weather = 5; app.home, app.away = 16, 4; ctx.startMatch() end},
      {150, 'p-alineaciones', function() end},
      {5, 'p1', function() love.keypressed('space') end},
      {420, 'p-juego', function() end},
      {62, 'p-arbitro', function() local m = mm(); local b = m.ball; local best, bd
        for _, q in ipairs(m.teams[2].players) do local dd = M.len(q.x - b.x, q.y - b.y); if not q.gk and (not bd or dd < bd) then best, bd = q, dd end end
        m.cards[1] = {team=2, num=best.num, name=best.name, card='yellow', min=12}
        m.phase, m.phaseT = 'foul', 0; m.ref.cardT = 0
        m.pend = {kind='freekick', team=m.teams[1], x=b.x, y=b.y, card='yellow', by=best, on=m.teams[1].players[9]}
        m.events[#m.events+1] = {'foul', 2, 'yellow'} end},
      {200, 'p-descanso', function() local m = mm(); m.pend = nil; m.phase = 'play'; m.goalsList = {{team=1, min=23, name='Mbappé'}, {team=2, min=40, name='Lewandowski'}}; m.score = {1, 1}
        m.stats[1].shots, m.stats[2].shots, m.stats[1].poss, m.stats[2].poss = 6, 4, 60, 45; M.endHalf(m) end},
      {5, 'p2', function() love.keypressed('space') end},
      {300, 'p-final', function() local m = mm(); m.half = 2; m.score = {2, 1}; M.endHalf(m) end},
    }
  end
  if mode == 'comp' then
    local Comp = require 'comp'
    -- lógica: 30 ligas y 200 copas enteras con resultados al azar
    for k = 1, 30 do
      local c = Comp.new('liga', k % 20 + 1, Teams)
      local seen = {}
      for r = 1, 19 do for _, pr in ipairs(c.sched[r]) do
        local key = math.min(pr[1], pr[2])*100 + math.max(pr[1], pr[2]); assert(not seen[key], 'partido repetido'); seen[key] = true end end
      while Comp.nextRival(c) do Comp.report(c, love.math.random(0, 4), love.math.random(0, 4), Teams) end
      assert(Comp.finished(c) and c.round == 20)
      local rows = Comp.standings(c, Teams); local pj = 0
      for _, r in ipairs(rows) do assert(r.pj == 19); pj = pj + r.g + r.e + r.p end
      assert(pj == 380)
    end
    local champs = 0
    for k = 1, 200 do
      local c = Comp.new('copa', k % 20 + 1, Teams)
      local n = 0
      while Comp.nextRival(c) do n = n + 1; Comp.report(c, love.math.random(0, 3), love.math.random(0, 3), Teams) end
      assert(Comp.finished(c) and c.champ and n <= 4 and #c.rounds == 4, 'copa mal')
      if c.champ == c.me then champs = champs + 1; assert(n == 4 and not c.out) else assert(c.out) end
      Comp.save(c); local d = Comp.load('copa', Teams); assert(d and d.champ == c.champ and #d.rounds == 4)
    end
    print('comp: lógica bien; copas ganadas al azar ' .. champs .. '/200')
    Comp.delete('copa'); Comp.delete('liga')
    plan = {
      {30, 'comp-titulo', function() app.kind = 2; app.sel = 5 end},
      {5, 'comp-liga0', function() app.sel = 5; ctx.menuAction('ok'); app.cursor = 16; ctx.menuAction('ok') end},
      {5, 'comp-liga', function() for i = 1, 7 do Comp.report(app.comp, i % 3 + 1, i % 2, Teams) end end},
      {5, 'comp-tactica', function() ctx.menuAction('ok') end},
      {5, 'comp-liga-partido', function() ctx.menuAction('ok') end},
      {130, 'comp-liga-final', function() local m = ctx.getMatch(); m.score = {3, 1}; M.endHalf(m); m.half = 2; M.endHalf(m) end},
      {5, 'comp-liga2', function() ctx.menuAction('ok') end},
      {5, 'comp-copa0', function() ctx.menuAction('back'); app.kind = 3; ctx.menuAction('ok'); app.cursor = 4; ctx.menuAction('ok') end},
      {5, 'comp-copa', function() Comp.report(app.comp, 2, 0, Teams); Comp.report(app.comp, 1, 1, Teams) end},
      {5, 'comp-copa-fin', function() while Comp.nextRival(app.comp) do Comp.report(app.comp, 2, 1, Teams) end end},
      {5, 'x', function() end},
    }
  end
  if mode == 'menus' then
    plan = {
      {40, 'm-titulo', function() app.screen = 'title'; app.kind = 1; app.sel = 1 end},
      {40, 'm-titulo-liga', function() app.kind = 2; app.sel = 5 end},
      {40, 'm-titulo-copa', function() app.kind = 3 end},
      {40, 'm-equipos', function() app.kind = 1; app.mode = 1; app.screen = 'teams'; app.step = 2; app.home = 16; app.cursor = 4 end},
      {40, 'm-opciones', function() app.screen = 'options'; app.osel = 2 end},
      {200, 'm-juego', function() app.home, app.away = 16, 4; ctx.startMatch(); love.keypressed('space') end},
      {260, 'm-corner', function() local m = ctx.getMatch(); M.restart(m, 'corner', m.teams[1], (M.HL - .3)*m.teams[1].dir, M.HW - .3) end},
      {30, 'm-corner2', function() love.keypressed('x', 'x', false) end},
      {300, 'm-falta', function() local m = ctx.getMatch(); M.restart(m, 'freekick', m.teams[1], (M.HL - 24)*m.teams[1].dir, -8) end},
      {40, 'm-pausa', function() love.keypressed('escape', 'escape', false) end},
      {20, 'm-cambios', function() app.psel = 4; love.keypressed('return', 'return', false) end},
      {20, 'm-cambios2', function() love.keypressed('down', 'down', false); love.keypressed('return', 'return', false) end},
      {20, 'm-cambios3', function() love.keypressed('return', 'return', false); love.keypressed('escape', 'escape', false) end},
      {40, 'm-pausa-tactil', function() love.touchpressed(1, 900, 100); love.touchreleased(1) end},
    }
  end
  if mode == 'aspecto' then
    local function mm() return ctx.getMatch() end
    local function fila(dx1, dy1)
      local m = mm(); local b = m.ball
      b.owner = nil; b.x, b.y, b.z, b.vx, b.vy, b.vz = 0, 0, 0, 0, 0, 0
      for ti, tm in ipairs(m.teams) do
        for j, p in ipairs(tm.players) do
          p.x, p.y = (ti == 1 and -3.2 or 3.2), (j - 6)*2.1; p.vx, p.vy, p.tvx, p.tvy = 0, 0, 0, 0
          p.fx, p.fy = dx1*(ti == 1 and 1 or -1), dy1; p.da = nil; p.dd = nil
        end
      end
    end
    plan = {
      {30, 'x0', function() app.mode = 3; app.weather = 2; app.home, app.away = tonumber(os.getenv('T1') or 16), tonumber(os.getenv('T2') or 4); ctx.startMatch(); love.keypressed('space') end},
      {2, 'as-1', function() fila(1, 0) end},
      {2, 'as-2', function() fila(-1, 0) end},
      {2, 'as-3', function() fila(.7, .7) end},
      {2, 'as-4', function() fila(0, 1) end},
    }
  end
  if mode == 'jugadas' then
    -- córners y faltas del humano con cada jugada: qué pasa con el balón
    local function try(kind, play, k)
      local m = M.new{home=Teams[16], away=Teams[4], humans={true}, diff=2, halfLen=999, teamsMod=Teams}
      M.kickoff(m, 1, true)
      for i = 1, 240 do M.update(m, 1/60, {{}}); m.events = {} end
      local tm = m.teams[1]
      local side = k % 2 == 0 and 1 or -1
      if kind == 'corner' then M.restart(m, 'corner', tm, (M.HL - .3)*tm.dir, side*(M.HW - .3))
      else M.restart(m, 'freekick', tm, (M.HL - 30)*tm.dir, side*(10 + k % 3*6)) end
      local out, pressed, kicked, hold = nil, 0, false, 0
      for i = 1, 60*14 do
        local rs = m.rs
        local inp = {mx=0, my=0}
        if m.phase == 'restart' and rs and rs.ready and rs.set then
          hold = hold + 1
          local cur = rs.set.plays[rs.set.sel]
          if hold > 150 and hold % 12 == 0 then
            if cur ~= play then inp.b, inp.bP = true, true else inp.a, inp.aP = true, true end
          end
        elseif m.phase == 'restart' and rs and rs.ready and not rs.set then return 'sinJugadas' end
        M.update(m, 1/60, {inp})
        if m.phase ~= 'restart' then kicked = true end
        for _, e in ipairs(m.events) do
          local kx = e[1]
          if kicked and not out and (kx == 'goal' or kx == 'save' or kx == 'catch' or kx == 'post' or kx == 'whistle' or kx == 'header' or kx == 'control' or kx == 'shot' or kx == 'block') then
            out = kx == 'whistle' and e[2] or kx
            if kx == 'control' or kx == 'header' or kx == 'shot' then out = out .. (e[2] == 1 and 'Propio' or 'Rival') end
          end
        end
        m.events = {}
        if out then
          -- deja correr un poco más por si acaba en gol
          local fin; for j = 1, 150 do M.update(m, 1/60, {{mx=tm.dir, my=0}}); for _, e in ipairs(m.events) do if e[1] == 'goal' then fin = e[2] == 1 and 'GOL' or 'golRival' elseif not fin and (e[1] == 'save' or e[1] == 'catch' or e[1] == 'post' or e[1] == 'block' or (e[1] == 'whistle' and e[2] ~= 'kickoff')) then fin = out .. '>' .. (e[1] == 'whistle' and e[2] or e[1]) end end; m.events = {} end; out = fin or out
          break
        end
      end
      return out or 'nada'
    end
    for _, c in ipairs{{'corner', 'near'}, {'corner', 'far'}, {'corner', 'short'}, {'freekick', 'cross'}, {'freekick', 'short'}} do
      local res = {}
      for k = 1, 30 do local o = try(c[1], c[2], k); res[o] = (res[o] or 0) + 1 end
      local line = {}
      for k, v in pairs(res) do line[#line+1] = k .. '=' .. v end
      table.sort(line)
      print(('jugada %s %s | %s'):format(c[1], c[2], table.concat(line, ' ')))
    end
    love.event.quit()
    return
  end
  if mode == 'celebra' then
    local function mm() return ctx.getMatch() end
    local function goal(kind) return function() local m = mm(); local b = m.ball; local sc = m.teams[1].players[10]
      m.phase = 'play'; sc.x, sc.y = (M.HL - 9)*m.teams[1].dir, 3; b.owner = nil; b.lastP, b.lastTeam = sc, m.teams[1]
      b.x, b.y, b.z, b.vx, b.vy, b.vz = (M.HL - 1.5)*m.teams[1].dir, 2.5, .3, 30*m.teams[1].dir, 0, 1; for _, p in ipairs(m.all) do if p.gk then p.stun = 2 end end
      m.forceCeleb = kind end end
    plan = {
      {200, 'c0', function() app.mode = 3; app.weather = 2; app.replay = false; app.home, app.away = 16, 4; ctx.startMatch(); love.keypressed('space') end},
      {70, 'c-avion', goal(1)},
      {75, 'c-rodillas', function() end},
      {300, 'c1', function() end},
      {130, 'c-rodillas2', goal(2)},
    }
  end
  if mode == 'red' then
    -- dos copias conectadas (probar_red.sh): cada una con un jugador automático que pulsa teclas
    local red = require 'consola.red'
    local rol = os.getenv('ROL')
    local me = rol == 'host' and 1 or 2
    local T = tonumber(os.getenv('T') or 60)
    local keys, t, started, nextLog, shot, hold, fr = {}, 0, false, 3, 0, 0, 0
    local tl
    app.noIntro = false
    love.keyboard.isDown = function(k) return keys[k] == true end
    local ou, od2 = love.update, love.draw
    love.update = function(dt)
      t = t + dt; fr = fr + 1
      if red.listo() then tl = (tl or 0) + dt end
      if rol == 'host' and not started and (tl or 0) > 1.5 then
        started = true
        app.home, app.away, app.dur = 16, 4, 1
        print('modo propuesto al conectar: ' .. app.mode)
        ctx.startMatch()
      end
      local m = ctx.getMatch()
      keys = {}
      if m and app.screen == 'match' then
        local tm = m.teams[me]
        local p, b = tm.ctrl, m.ball
        local fx, fy, a, bb = 0, 0, false, false
        if p then
          if b.owner == p then
            local gx = M.HL*tm.dir
            fx, fy = M.norm(gx - p.x, -p.y)
            local d = M.len(gx - p.x, p.y)
            if m.phase == 'restart' then a = fr % 40 < 4
            elseif d < 21 then hold = hold + 1; a = hold < 22
            else hold = 0; a = fr % 200 < 4 end
          else
            hold = 0
            local d
            fx, fy, d = M.norm(b.x - p.x, b.y - p.y)
            if b.owner and b.owner.team ~= tm and d < 2 then bb = fr % 30 < 3 end
            if d > 15 then a = fr % 120 < 3 end
          end
        else a = fr % 50 < 3 end
        if m.phase == 'half' or m.phase == 'end' then a = false end
        keys.right, keys.left, keys.up, keys.down, keys.z, keys.x = fy > .3, fy < -.3, fx > .3, fx < -.3, a, bb
        if os.getenv('PAUSA') and rol == 'guest' and (fr == 900 or fr == 1000) then love.keypressed('escape', 'escape', false) end
        if t > (nextKey or 7) then nextKey = t + 6 end
        if nextKey == t + 6 and (m.phase == 'half' or (m.phase == 'end' and rol == 'host') or t < 9) then love.keypressed('space', 'space', false) end
      end
      ou(dt)
      if t > nextLog then
        nextLog = nextLog + 3
        if m then
          local q = m.teams[2].players[9]
          print(('t=%2d %s fase=%s %d-%d min=%d balon=%.0f,%.0f j=%.0f,%.0f pausa=%s rol=%s modo=%d rapidos=%d seguros=%d max=%d'):format(t, app.screen, m.phase, m.score[1], m.score[2],
            M.minute(m), m.ball.x, m.ball.y, q.x, q.y, tostring(app.paused), tostring(m.net and 'inv' or 'anf'), app.mode, red.nFast, red.nSafe, red.maxFast))
        else print(('t=%2d %s sin partido, modo=%d, aviso=%s'):format(t, app.screen, app.mode, tostring(app.notice and app.notice.text))) end
      end
      if t > T then love.event.quit() end
    end
    love.draw = function()
      od2()
      if fr % 420 == 0 then
        shot = shot + 1
        local n = 'r-' .. rol .. '-' .. shot .. '.png'
        love.graphics.captureScreenshot(function(d) d:encode('png', n) end)
      end
    end
    return
  end
  if mode == 'voz' then
    -- un partido de la máquina a 6x: apunta qué dicen los comentaristas y cuándo
    local Voz = require 'voz'
    app.mode = 3; app.dur = 1
    ctx.startMatch(); love.keypressed('space')
    local n, t = 0, 0
    Voz.debug = function(name) n = n + 1; local m = ctx.getMatch(); print(string.format("voz %3d' %-6s %s", m and M.minute(m) or 0, m and m.phase or '', name)) end
    local ou = love.update
    love.update = function(dt)
      for i = 1, 6 do ou(1/60) end
      t = t + 6/60
      local m = ctx.getMatch()
      if not m or m.phase == 'end' and t > 20 or t > 400 then print('frases: ' .. n); love.event.quit() end
    end
    return
  end
  if mode == 'arte' then
    -- capturas del campo en las esquinas, la banda y la portería para revisar gradas, vallas y césped
    app.mode = 3; app.weather = os.getenv('NOCHE') and 3 or 2
    if os.getenv('ZOOM') then app.zoom = tonumber(os.getenv('ZOOM')); ctx.R.setZoom(({.85, 1, 1.3, 1.6})[app.zoom]) end
    ctx.startMatch()
    local spots = {{M.HL - 2, M.HW - 2, 'esquina'}, {0, -M.HW + 1, 'banda'}, {M.HL - 3, 0, 'porteria'}, {-M.HL + 2, -M.HW + 2, 'esquina2'}, {0, 0, 'centro'}}
    local k, fr = 1, 0
    local ou, od2 = love.update, love.draw
    love.update = function(dt)
      ou(dt)
      local m, sp = ctx.getMatch(), spots[k]
      if m and sp then m.ball.x, m.ball.y, m.ball.vx, m.ball.vy, m.ball.owner = sp[1], sp[2], 0, 0, nil; ctx.R.cam(m, 0, true) end
    end
    love.draw = function()
      od2(); fr = fr + 1
      if fr % 20 == 0 then
        local sp = spots[k]
        if not sp then love.event.quit() return end
        local n = 'arte-' .. sp[3] .. '.png'
        love.graphics.captureScreenshot(function(d) d:encode('png', n) end)
        k = k + 1
      end
    end
    return
  end
  if mode == 'keys' then
    -- pulsa todas las teclas en cada pantalla, con y sin toques, para cazar errores
    local KEYS = {'up', 'down', 'left', 'right', 'w', 'a', 's', 'd', 'z', 'x', 'k', 'l', 'space', 'return', 'kpenter', 'escape', 'p', 'm',
      'backspace', 'lshift', 'rshift', 'tab', 'q', 'lgui', 'unknown', '1', 'f1'}
    local function mash(tag)
      for _, k in ipairs(KEYS) do love.keypressed(k, k, false); if love.keyreleased then love.keyreleased(k, k) end end
      print('teclas bien en ' .. tag .. ' -> pantalla ' .. app.screen)
    end
    plan = {
      {20, 'k1', function() mash('titulo') end},
      {20, 'k2', function() app.screen = 'title'; app.kind = 1; app.sel = 5; love.touchpressed(1, 300, 300); love.touchreleased(1); mash('titulo tras toque') end},
      {20, 'k3', function() app.screen = 'teams'; app.step = 1; mash('equipos') end},
      {60, 'k4', function() app.mode = 1; ctx.startMatch(); love.touchpressed(1, 100, 600); mash('partido con toque') end},
      {60, 'k5', function() love.touchmoved(1, 120, 580); mash('partido 2'); love.touchreleased(1) end},
      {60, 'k6', function() app.paused = false; app.screen = 'match'; if not ctx.getMatch() then ctx.startMatch() end; love.keypressed('z', 'z', false) end},
      {20, 'k7', function() love.keypressed('escape', 'escape', false); mash('pausa') end},
      {5, 'x', function() end},
    }
  end
  local od = love.draw
  local outDir = os.getenv('OUT') or ''
  love.draw = function()
    od()
    frame = frame + 1
    local p = plan[step + 1]
    if not p then love.event.quit() return end
    if frame >= p[1] then
      love.graphics.captureScreenshot(function(d) d:encode('png', p[2] .. '.png') end)
      frame = 0; step = step + 1
      local nx = plan[step + 1]
      if nx then nx[3]() end
    end
  end
  plan[1][3]()
end
