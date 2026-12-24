-- Dos consolas simuladas en el mismo proceso, con retardo, pérdidas y un corte. luajit coop_prueba.lua ../Bigotes [pérdida] [retardo en pasos]
local dir, LOSS, LAG = arg[1], tonumber(arg[2] or .1), tonumber(arg[3] or 3)
math.randomseed(tonumber(arg[6] or 4))
local clock, up, sesion = 0, true, 1
local box = {{}, {}}
local function copy(v) if type(v) ~= 'table' then assert(type(v) == 'number' or type(v) == 'string' or type(v) == 'boolean', 'valor no enviable '..type(v)); assert(v == v, 'NaN') return v end local t = {} for k, x in pairs(v) do t[k] = copy(x) end return t end
local function size(v) if type(v) == 'table' then local s = 2 for k, x in pairs(v) do s = s+(type(k) == 'string' and #k+2 or 1)+size(x) end return s elseif type(v) == 'string' then return #v+2 elseif type(v) == 'boolean' then return 1 end return (v%1 ~= 0) and 9 or math.abs(v) < 128 and 2 or math.abs(v) < 32768 and 3 or 5 end
local stats = {fast=0, safe=0, big=0}
local function console(id)
  local env = setmetatable({}, {__index=_G}); env._G = env; local loaded = {}
  env.love = {math={random=math.random}}
  local red = {}
  function red.listo() return up end function red.sesion() return sesion end function red.anfitrion() return id == 1 end function red.nombre() return 'x' end
  local function put(v, fast) if not up then return false end local b = box[3-id]; b[#b+1] = {at=clock+LAG+(fast and math.random(0, 2) or 0), v=copy(v)} end
  function red.enviar(v) stats.safe = math.max(stats.safe, size(v)); put(v) end
  function red.enviarRapido(v) local s = size(v); stats.fast = math.max(stats.fast, s); if s > 1200 then stats.big = stats.big+1 end if math.random() >= LOSS then put(v, true) end end
  function red.mensajes() return function() local b = box[id]; for i, m in ipairs(b) do if m.at <= clock then return table.remove(b, i).v end end end end
  loaded['consola.red'] = red
  env.require = function(n) if loaded[n] == nil then local f = assert(loadfile(dir..'/'..n..'.lua')); setfenv(f, env); loaded[n] = f() or true end return loaded[n] end
  local L, G, C = env.require 'level', env.require 'game', env.require 'coop'
  local err = env.print; env.print = function(...) if (...) == 'coop' or (...) == 'coop estado' then error(table.concat({...}, ' ')) end print(...) end
  G.prog = function(n) G.done = n end; G.seen = {true, true, true}
  G.onLevel = function() G.gold = {}; C.onLevel() end
  return {L=L, G=G, C=C, id=id, dir=1, dt=0, hold=0}
end
local function input(c, t) local I = c.G.I; for _, a in ipairs{'left','right','up','down','jump','act','start','pause','mute'} do local v = t[a] or false; I[a..'P'] = v and not I[a]; I[a] = v end end
local function bot(c)
  local G, t = c.G, {}; local p = G.pl
  if G.st ~= 'play' then if G.st ~= 'load' and clock%50 < 2 then t.jump = true end return t end
  if p.won or p.down then return t end
  local m = G.mate()
  c.dt = c.dt-1; if c.dt <= 0 then c.dt = math.random(60, 300); c.dir = math.random() < .85 and 1 or -1 end
  if m and m.down and math.abs(m.x-p.x) < 400 then if math.abs(m.x-p.x) > 6 then t[m.x > p.x and 'right' or 'left'] = true end if p.vx == 0 and clock%30 == 0 and math.abs(m.x-p.x) > 10 then c.hold = 14 end
  else t[c.dir > 0 and 'right' or 'left'] = true; if p.vx == 0 and clock%15 == 0 or math.random() < .015 then c.hold = math.random(8, 22) end end
  if c.hold > 0 then c.hold = c.hold-1; t.jump = true end
  if math.random() < .04 then t.act = true end; if math.random() < .004 then t.down = true end
  if p.climb or c.L.lad[math.floor((p.y+16)/16)] and c.L.lad[math.floor((p.y+16)/16)][math.floor((p.x+5)/16)] and math.random() < .3 then t.up = true end
  return t
end
local A, B = console(1), console(2)
local desync, n, worst, rescues, downs, cuts = 0, 0, 0, 0, 0, 0
local function tick(plan)
  clock = clock+1
  for _, c in ipairs{A, B} do
    local G = c.G
    if G.st == 'load' and G.role ~= 'guest' then if G.fresh then G.newGame(G.next) else G.loadLevel(G.next); G.st = 'play' end G.enter(false) end
    input(c, plan and plan(c) or bot(c)); G.step(); c.C.update(1/60)
  end
  if A.G.co and B.G.co and A.G.st == 'play' and B.G.st == 'play' and A.L.n == B.L.n then
    local a, b = B.G.pl, A.G.mate(); if b and not a.out then local d = math.abs(a.x-b.x)+math.abs(a.y-b.y); desync = desync+d; n = n+1; if d > worst then worst = d end end
  end
end
A.G.sel = tonumber(arg[4] or 1); A.G.pl = A.G.newPlayer(100, 300); B.G.pl = B.G.newPlayer(100, 300); A.G.pls = {A.G.pl}; B.G.pls = {B.G.pl}
for i = 1, 40 do tick(function() return {} end) end
assert(A.G.role == 'host' and B.G.role == 'guest', 'papeles')
for i = 1, 200 do tick() end
assert(B.L.n == A.L.n and #B.G.pls == 2, 'la invitada no está en el nivel')
if arg[5] == 'jefe' then -- pelea a dobles: ¿se gana en las dos pantallas?
  local function boss(c) for _, e in ipairs(c.G.ents) do if e.t == 'boss' then return e end end end
  assert(A.L.n == 3); local win, tries, f, seenEmber, maxd = false, 0, 0, false, 0
  A.G.cpi = 6; for _, c in ipairs{A, B} do c.G.pl.x = boss(c).a+10+c.id*8; c.G.pl.y = 280 end
  local function plan(c)
    local G, t, p, b = c.G, {}, c.G.pl, boss(c); if G.st ~= 'play' then if clock%50 < 2 then t.jump = true end return t end
    if p.down or p.out then return t end
    local m = G.mate()
    if not b or b.gone then t.right = true; if math.abs(p.vx) < .2 then t.jump = clock%36 < 18 end
      for _, e in ipairs(G.ents) do if e.t == 'ember' and not e.gone then t = {[e.x > p.x and 'right' or 'left']=math.abs(e.x-p.x) > 4} end end return t end
    local dx = b.x+20-p.x-5
    if m and m.down and b.s ~= 'charge' then t[m.x > p.x and 'right' or 'left'] = math.abs(m.x-p.x) > 6
    elseif b.s == 'wait' then t.right = true
    elseif b.stun > 0 or b.s == 'recover' then t[dx > 0 and 'right' or 'left'] = math.abs(dx) > 26; t.act = math.abs(dx) < 34 and clock%22 < 3; if math.abs(dx) > 40 and math.abs(p.vx) < .2 then t.jump = clock%30 < 18 end
    elseif b.s == 'charge' and math.abs(dx) < 100 and (dx > 0) ~= (b.dir > 0) then t.jump = true; t[dx > 0 and 'right' or 'left'] = true
    elseif b.s ~= 'charge' and math.abs(dx) < 90 then t[dx > 0 and 'left' or 'right'] = true end
    for _, e in ipairs(G.ents) do if e.t == 'dog' and not e.dead and math.abs(e.x-p.x) < 36 and clock%25 < 3 then t.act = true end end
    return t
  end
  while f < 60*300 and not (A.G.st == 'clear' and B.G.st == 'clear') do f = f+1; tick(plan); local a, b = boss(A), boss(B)
    if a and b and A.G.st == 'play' and B.G.st == 'play' and a.s ~= 'flee' then maxd = math.max(maxd, math.abs(a.x-b.x)); if f%300 == 0 and A.G.run.t > 300 then assert(a.s == 'wait' or math.abs(a.hp-b.hp) <= 1, 'vida '..a.hp..' '..b.hp) end end
    for _, e in ipairs(B.G.ents) do if e.t == 'ember' then seenEmber = true end end end
  print('jefe a dobles:', A.G.st, B.G.st, 'segundos', math.floor(f/60), 'la invitada ve la chispa', seenEmber, 'separación máx del jefe', math.floor(maxd), 'posición', math.floor(A.G.pl.x), math.floor(B.G.pl.x), 'arena', A.G.arena, B.G.arena)
  assert(A.G.st == 'clear' and B.G.st == 'clear'); for _ = 1, 900 do tick() end; print('después: nivel', A.L.n, B.L.n, A.G.st, B.G.st); assert(A.L.n == 4 and B.L.n == 4); return
end
local far, lastDown = {0, 0}, {}
for f = 1, 60*60*8 do
  tick()
  for i, c in ipairs{A, B} do far[i] = math.max(far[i], c.G.pl.x); if c.G.pl.down and not lastDown[i] then downs = downs+1 elseif lastDown[i] and not c.G.pl.down then rescues = rescues+1 end lastDown[i] = c.G.pl.down end
  if A.G.co and B.G.co and A.L.n ~= B.L.n and A.G.st == 'play' then apart = (apart or 0)+1; assert(apart < 120, 'niveles distintos') else apart = 0 end
  if f%1200 == 600 and A.L.n == B.L.n then
    local fa, fb = 0, 0; for _, e in ipairs(A.G.ents) do if e.t == 'fish' then fa = fa+1 end end for _, e in ipairs(B.G.ents) do if e.t == 'fish' then fb = fb+1 end end; if A.G.st == 'play' and B.G.st == 'play' then assert(math.abs(fa-fb) <= 2, 'pescados '..fa..' '..fb) end
    if A.G.st == 'play' and A.G.pl.x < far[1]-900 or f%4800 == 600 then for _, c in ipairs{A, B} do c.G.pl.x = math.min(c.L.LW-300, far[1]+200); c.G.pl.y = 40; c.G.pl.climb, c.G.pl.hang = false, nil end end end
  if f%9000 == 5000 then up = false; box = {{}, {}} elseif f%9000 == 5400 then up = true; sesion = sesion+1; cuts = cuts+1 end
  if f%9000 == 5200 then assert(not A.G.co and not B.G.co, 'no se enteran del corte'); assert(B.G.st ~= 'load') end
end
print(string.format('8 min simulados, pérdida %.0f%%, retardo %d pasos: nivel %d, separación media %.1f u (máx %.0f), caídas %d, levantados %d, cortes %d, mensaje rápido máx %d bytes (%d por encima de 1200), seguro máx %d', LOSS*100, LAG, A.L.n, desync/n, worst, downs, rescues, cuts, stats.fast, stats.big, stats.safe))
