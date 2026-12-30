return function(app, ctx)
  local M, Teams = ctx.M, ctx.Teams
  local mode, seed = os.getenv('GZ'), tonumber(os.getenv('SEED') or 1)
  love.math.setRandomSeed(seed*7919)
  local N = tonumber(os.getenv('N') or 8)
  local T = {}
  local function add(k, v) T[k] = (T[k] or 0) + (v or 1) end
  -- jugadores automáticos "humanos"
  local bots = {}
  function bots.corre(m, i, s) -- solo correr recto a puerta y chutar, sin pasar jamás
    local tm = m.teams[1]; local p, b = tm.ctrl, m.ball
    if not p then return {} end
    local inp = {mx=0, my=0}
    if b.owner == p then
      local gx = M.HL*tm.dir; local dx, dy = M.norm(gx - p.x, -p.y); local d = M.len(gx - p.x, p.y)
      inp.mx, inp.my = dx, dy
      if b.hold then s.h = 0; if i % 40 == 0 then inp.a, inp.aP = true, true end
      elseif d < s.dist then s.h = (s.h or 0) + 1; inp.a = s.h < s.carga; inp.aP = s.h == 1; if s.h > s.carga + 3 then s.h = 0 end
        inp.mx, inp.my = tm.dir*.7, (p.y > 0 and -1 or 1)*.7
      else s.h = 0 end
    else
      s.h = 0
      local dx, dy, d = M.norm(b.x + b.vx*.3 - p.x, b.y + b.vy*.3 - p.y)
      inp.mx, inp.my = dx, dy
      if s.pie and b.owner and b.owner.team ~= tm and d < 2 and i % 30 == 0 then inp.bP, inp.b = true, true end
    end
    return inp
  end
  function bots.nada() return {mx=0, my=0} end
  function bots.persigue(m, i, s) local r = bots.corre(m, i, s) return r end
  if mode == 'medir' then
    for k = 1, N do
      local a = love.math.random(#Teams); local c = love.math.random(#Teams - 1); if c >= a then c = c + 1 end
      if os.getenv('T1') then a, c = tonumber(os.getenv('T1')), tonumber(os.getenv('T2')) end
      local bot = os.getenv('BOT'); local diff = tonumber(os.getenv('DIFF') or 2)
      local m = M.new{home=Teams[a], away=Teams[c], humans=bot and {true} or {}, diff=diff, halfLen=150, teamsMod=Teams}
      local s = {dist=tonumber(os.getenv('DIST') or 21), carga=tonumber(os.getenv('CARGA') or 22), pie=true}
      local lastTk, run, shot, lastEv = -9, 0, nil, nil
      local possT, possTm, passFrom = 0, nil, nil
      for i = 1, 60*600 do
        local inp = bot and {bots[bot](m, i, s)} or nil
        local pre = m.ball.lastP
        M.update(m, 1/60, inp)
        local b = m.ball
        add('t_' .. m.phase, 1/60); if m.phase == 'play' and not b.owner then add('t_suelto', 1/60) end
        if m.phase == 'play' and b.z > .7 then add('t_aire', 1/60) end
        if b.owner and not b.hold and m.phase == 'play' then
          if possTm ~= b.owner.team then add('posesiones'); possTm = b.owner.team end
          for _, o in ipairs(m.all) do if o ~= b.owner and M.len(o.x - b.x, o.y - b.y) < 4 then add('cerca', 1/60) end end
          add('t_conducido', 1/60)
        end
        for _, e in ipairs(m.events) do
          local n = e[1]
          if n == 'whistle' then n = 'saque_' .. tostring(e[2]) end
          add(n)
          if n == 'tackle' then if m.t - lastTk < 1.0 then add('robo_encadenado') end; if m.t - lastTk < .3 then add('robo_en_0.3s') end; lastTk = m.t end
          if n == 'shot' then
            local tm = m.teams[e[2]]; local p = b.lastP
            local d = M.len(M.HL*tm.dir - p.x, p.y); shot = {d=d, t=m.t, tm=e[2]}
            add('tiros_' .. (d < 8 and 'a0-8' or d < 14 and 'b8-14' or d < 20 and 'c14-20' or 'd20+')); shot.k = (d < 8 and 'a0-8' or d < 14 and 'b8-14' or d < 20 and 'c14-20' or 'd20+')
          end
          if n == 'header' then shot = {d=0, t=m.t, tm=e[2], k='cabeza'} end
          if n == 'goal' then
            if shot and m.t - shot.t < 2.5 then add('gol_' .. shot.k) else add('gol_otro') end
            if m.half == 1 then add('gol_1p') else add('gol_2p') end
          end
          if n == 'pass' then add('pases'); passFrom = e[2] end
          if (n == 'control' or n == 'orient') and passFrom then add(passFrom == e[2] and 'pase_bueno' or 'pase_perdido'); passFrom = nil end
        end
        for q in pairs(m.events) do m.events[q] = nil end
        if m.phase == 'end' then break end
      end
      add('gf', m.score[1]); add('gc', m.score[2])
      add(m.score[1] > m.score[2] and 'V' or m.score[1] < m.score[2] and 'D' or 'E')
      print('RES', a, c, m.score[1], m.score[2])
    end
    local ks = {}; for k in pairs(T) do ks[#ks+1] = k end; table.sort(ks)
    for _, k in ipairs(ks) do print('K', k, T[k]) end
    print('N', N)
    love.event.quit(); return
  end
  if mode == 'tiros' then
    local tras = os.getenv('TRAS')   -- qué hace el joystick después de chutar: suelta | sigue
    for _, d in ipairs{10, 16, 22} do for _, y in ipairs{0, 9} do for _, cg in ipairs{.30, .42, .55, .70} do
      local res, tot = {}, 30
      for k = 1, tot do
        local m = M.new{home=Teams[16], away=Teams[4], humans={true}, diff=tonumber(os.getenv('DIFF') or 2), halfLen=9999, teamsMod=Teams}
        for i = 1, 30 do M.update(m, 1/60, {{}}); m.events = {} end
        m.phase, m.rs = 'play', nil
        local tm = m.teams[1]; local p = tm.players[10]
        for _, o in ipairs(m.teams[2].players) do if not o.gk then o.x, o.y = -20, (o.idx - 6)*4 else o.x, o.y = M.HL*tm.dir - 2, 0 end end
        p.x, p.y, p.vx, p.vy = M.HL*tm.dir - d - 3, y, 0, 0
        local b = m.ball; b.owner, b.hold, m.poss, tm.ctrl = p, false, tm, p; b.x, b.y, b.z = p.x + .5, y, 0
        local fin, chut
        for i = 1, 240 do
          local f = i <= cg*60
          local side = (y ~= 0) and -.7 or (k % 2 == 0 and .7 or -.7)
          local st = {mx=tm.dir*.7, my=side, a=f, aP=i == 1}
          if i > 1 and i < cg*60 - 6 then st.my = 0; st.mx = tm.dir end      -- corre recto y apunta justo al final
          if chut and tras == 'suelta' then st.mx, st.my = 0, 0 end
          M.update(m, 1/60, {st})
          for _, e in ipairs(m.events) do
            if e[1] == 'shot' then chut = true end
            if not fin and chut and (e[1] == 'goal' or e[1] == 'save' or e[1] == 'catch' or e[1] == 'post') then fin = e[1] end
            if not fin and chut and e[1] == 'whistle' then fin = 'fuera' end
          end
          m.events = {}
          if fin then break end
        end
        fin = fin or (chut and 'nada' or 'sinchut'); res[fin] = (res[fin] or 0) + 1
      end
      local l = {}; for k, v in pairs(res) do l[#l+1] = k .. '=' .. math.floor(100*v/tot + .5) end; table.sort(l)
      print(('dist %d y %d carga %.2f | %s'):format(d, y, cg, table.concat(l, ' ')))
    end end end
    love.event.quit(); return
  end
  if mode == 'varios' then
    -- 1) ¿cuántas veces "roba" una sola entrada en plancha?  2) duración y saques de banda encadenados
    local slides, multi, evs, mx = 0, 0, 0, 0
    local bandas, segu = 0, 0
    local corr, golp = 0, 0
    for k = 1, 10 do
      local a = love.math.random(20); local m = M.new{home=Teams[a], away=Teams[a % 20 + 1], humans={}, diff=2, halfLen=150, teamsMod=Teams}
      local cur, n = nil, 0
      for i = 1, 60*600 do
        M.update(m, 1/60, nil)
        local sl; for _, p in ipairs(m.all) do if p.slide > 0 then sl = p end end
        for _, e in ipairs(m.events) do if e[1] == 'tackle' and sl then n = n + 1 end end
        if not sl and n > 0 then slides = slides + 1; evs = evs + n; if n > 1 then multi = multi + 1 end; mx = math.max(mx, n); n = 0 end
        m.events = {}
        if m.phase == 'end' then break end
      end
    end
    print('entradas que tocan balon', slides, 'con robo repetido', multi, 'eventos por entrada', evs/slides, 'max', mx)
    love.event.quit(); return
  end
  if mode == 'banda' then
    for k = 1, 14 do
      local a = love.math.random(#Teams); local c = love.math.random(#Teams - 1); if c >= a then c = c + 1 end
      local m = M.new{home=Teams[a], away=Teams[c], humans={true}, diff=3, halfLen=150, teamsMod=Teams}
      local s, n, log, lt = {dist=21, carga=22, pie=true}, {0, 0}, {}, 0
      for i = 1, 60*600 do
        local inp = bots.corre(m, i, s)
        if os.getenv('LEJOS') and m.phase == 'restart' and m.rs.team.id == 2 then inp = {mx=0, my=m.rs.y > 0 and -1 or 1} end
        if os.getenv('QUIETO') and m.phase == 'restart' and m.rs.team.id == 2 then inp = {mx=0, my=0} end
        M.update(m, 1/60, {inp})
        if n[2] > 40 and n[2] < 43 then for _, e in ipairs(m.events) do local q = m.teams[1].ctrl; print('TRAZA', e[1], tostring(e[2]), ('humano a %.1f m del balon, y=%.1f balon y=%.1f ultimo toque equipo %s'):format(M.len(q.x - m.ball.x, q.y - m.ball.y), q.y, m.ball.y, m.ball.lastTeam and m.ball.lastTeam.id or '-')) end end
        for _, e in ipairs(m.events) do if e[1] == 'whistle' and e[2] == 'throw' then local t = m.rs.team.id; n[t] = n[t] + 1; if #log < 400 then log[#log+1] = ('%d@%.0f,%.0f t%.1f'):format(t, m.rs.x*m.teams[1].dir, m.rs.y, m.t - lt) end; lt = m.t end end
        m.events = {}; if m.phase == 'end' then break end
      end
      print('BANDA', n[1], n[2], (n[1] + n[2] > 25) and table.concat(log, ' | ', 8, math.min(#log, 24)) or '')
    end
    love.event.quit(); return
  end
  if mode == 't2' then
    local pol = os.getenv('POL')
    for _, d in ipairs{10, 16, 22} do for _, y in ipairs{0, 8} do for _, cg in ipairs{.28, .34, .40, .46, .55, .70} do
      local res, tot = {}, 40
      for k = 1, tot do
        local m = M.new{home=Teams[16], away=Teams[4], humans={true}, diff=2, halfLen=9999, teamsMod=Teams}
        for i = 1, 30 do M.update(m, 1/60, {{}}); m.events = {} end
        m.phase, m.rs = 'play', nil
        local tm = m.teams[1]; local p = tm.players[10]
        for _, o in ipairs(m.teams[2].players) do if not o.gk then o.x, o.y = -20*tm.dir, (o.idx - 6)*4 else o.x, o.y = M.HL*tm.dir - 2, 0 end end
        p.x, p.y, p.vx, p.vy, p.fx, p.fy = (M.HL - d - 3)*tm.dir, y, 0, 0, tm.dir, 0
        local b = m.ball; b.owner, b.hold, m.poss, tm.ctrl = p, false, tm, p; b.x, b.y, b.z = p.x + .5*tm.dir, y, 0
        local fin, chut
        local side = (y ~= 0) and -1 or (k % 2 == 0 and 1 or -1)      -- desde el lado, al palo largo
        for i = 1, 240 do
          local st = {mx=tm.dir, my=0, a=i <= cg*60, aP=i == 1}
          local diag = pol == 'diag_suelta' or pol == 'diag_sigue'
          if diag and i >= cg*60 - 8 then st.mx, st.my = tm.dir*.7, side*.7 end
          if chut and (pol == 'diag_suelta' or pol == 'recto_suelta') then st.mx, st.my = 0, 0 end
          M.update(m, 1/60, {st})
          for _, e in ipairs(m.events) do
            if e[1] == 'shot' then chut = true end
            if not fin and chut and (e[1] == 'goal' or e[1] == 'post') then fin = e[1] end
            if not fin and chut and (e[1] == 'save' or e[1] == 'catch') then fin = 'portero' end
            if not fin and chut and e[1] == 'whistle' then fin = 'fuera' end
          end
          m.events = {}
          if fin then break end
        end
        fin = fin or (chut and 'nada' or 'sinchut'); res[fin] = (res[fin] or 0) + 1
      end
      print(('T2 %s d%d y%d c%.2f gol=%d palo=%d fuera=%d portero=%d otro=%d'):format(pol, d, y, cg, res.goal or 0, res.post or 0, res.fuera or 0, res.portero or 0, (res.nada or 0) + (res.sinchut or 0)))
    end end end
    love.event.quit(); return
  end
  if mode == 'peli' then
    local R, g = ctx.R, love.graphics
    love.timer.getDelta = function() return 1/60 end
    local ou, od = love.update, love.draw
    app.noIntro = true; app.home, app.away = tonumber(os.getenv('T1') or 16), tonumber(os.getenv('T2') or 4)
    app.weather = tonumber(os.getenv('W') or 2); app.zoom = tonumber(os.getenv('ZOOM') or 2); app.mode = os.getenv('HUM') and 1 or 3; app.diff = 2
    local rs = os.getenv('RES'); if rs then local a, b = rs:match('(%d+)x(%d+)'); love.window.setMode(tonumber(a), tonumber(b)); love.resize() end
    ctx.startMatch(); if os.getenv('ZOOM') then R.setZoom(({.85, 1, 1.3, 1.6})[app.zoom]) end
    local s = {dist=18, carga=24, pie=true}
    if os.getenv('HUM') then local u = M.update; local i = 0
      M.update = function(m, dt, inp) i = i + 1; if m == ctx.getMatch() then inp = {bots.corre(m, i, s)} end return u(m, dt, inp) end end
    local fr, n = 0, 0
    local skip, each, max = tonumber(os.getenv('SKIP') or 300), tonumber(os.getenv('EACH') or 6), tonumber(os.getenv('MAX') or 24)
    local waitGoal = os.getenv('GOL') ; local seen
    local tag = os.getenv('TAG') or 'p'
    love.update = function() ou(1/60); fr = fr + 1; local m = ctx.getMatch(); if waitGoal and not seen and m and m.phase == 'goal' then seen = fr end end
    -- mientras no toca capturar, avanza sin dibujar
    love.draw = function()
      local function on() if waitGoal then return seen ~= nil end return fr > skip end
      local c = 0; while not on() and c < 4000 do love.update(); c = c + 1 end
      od()
      local PO = os.getenv('POSE')
      if PO then
        -- captura solo cuando alguien hace una de esas poses (y unos fotogramas después) y apunta dónde está
        POf = POf or loadstring('local p, m = ... return ' .. PO)
        local hit
        local function look() local m = ctx.getMatch(); for _, p in ipairs(m.all) do if not p.off and POf(p, m) then return p end end end
        hit = look()
        local c = 0
        while not hit and not (POp and POt > 0) and c < 3000 do love.update(); c = c + 1; hit = look() end
        if hit then POp, POt = hit, 8 end
        if POp and POt > 0 and fr > skip then
          POt = POt - 1; n = n + 1; local nn = n
          local x, y = R.P(POp.x, POp.y, 0)
          local f = io.open('/tmp/an/pose_' .. tag .. '.txt', 'a'); f:write(nn, ' ', math.floor(x), ' ', math.floor(y), ' ', POp.dr[2], ' ', fr, '\n'); f:close()
          g.captureScreenshot(function(d) d:encode('png', tag .. ('%03d.png'):format(nn)) end)
        end
        if n >= max or fr > 30000 then love.event.quit() end
        return
      end
      if fr % each == 0 and on() then n = n + 1; local nn = n; g.captureScreenshot(function(d) d:encode('png', tag .. ('%03d.png'):format(nn)) end) end
      if n >= max then if fr % each == 2 then love.event.quit() end end
    end
    return
  end
end
