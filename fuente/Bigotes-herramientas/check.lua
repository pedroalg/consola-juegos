-- Comprueba que cada nivel se puede terminar: simula la física real desde cada posición.
local dir = arg[1]
package.path = dir..'/?.lua;'..package.path
love = {math={random=math.random}}
local L = require 'level'
local G = require 'game'
local I = G.I
local TS = L.TS
local function setI(t)
  for _, a in ipairs{'left','right','up','down','jump','act','start','pause','mute'} do
    local v = t[a] or false; I[a..'P'] = v and not I[a] or false; I[a] = v
  end
  if t.jumpP then I.jumpP = true end
end
local function clearI() for k in pairs(I) do I[k] = false end end
local function node(p) return math.floor((p.x+p.w/2)/TS), math.floor((p.y+p.h+1)/TS) end
local results = {}
local function sim(sx, sy, script, onPos)
  local p = {x=sx*TS+3, y=sy*TS-22, w=10, h=22, vx=0, vy=0, face=1, ground=true, climb=false, crouch=false, inv=0, anim=0, hp=4, drop=0, sq=0, idle=0}
  G.pl = p; G.st = 'play'; G.ents = {}; G.crates = {}; G.parts = {}; G.pops = {}
  clearI()
  local land = {}
  local moved = false
  for f = 1, 170 do
    local inp, stop = script(f, p)
    if stop then break end
    setI(inp)
    G.step()
    if G.st ~= 'play' then return land, true end
    onPos(p)
    local nx, ny = node(p)
    if (nx ~= sx or ny ~= sy) then moved = true end
    if p.ground and not p.climb and moved and f > 2 then land[#land+1] = {nx, ny}; return land end
    if p.climb and moved and (I.up == false and I.down == false) then end
  end
  if moved and (p.ground or p.climb) then local nx, ny = node(p); land[#land+1] = {nx, ny} end
  return land
end
local scripts = {}
for _, d in ipairs{-1, 0, 1} do for _, run in ipairs{0, 5, 10, 16} do for _, hold in ipairs{3, 8, 14, 40} do
  if not (d == 0 and run > 0) then
  scripts[#scripts+1] = function(f) local t = {}
    if d < 0 then t.left = true elseif d > 0 then t.right = true end
    if f > run and f <= run+hold then t.jump = true; if f == run+1 then t.jumpP = true end end
    return t end end
end end end
for _, d in ipairs{-1, 1} do
  scripts[#scripts+1] = function(f) return d < 0 and {left=true} or {right=true} end
  scripts[#scripts+1] = function(f) local t = {}; if f < 6 then if d < 0 then t.left = true else t.right = true end end return t end
  -- trepar y luego saltar a un lado
  scripts[#scripts+1] = function(f, p) if f < 90 and (p.climb or f < 3) then return {up=true} end local t = {}; if d < 0 then t.left = true else t.right = true end; if f < 100 then t.jump = true end return t end
end
scripts[#scripts+1] = function(f, p) if f < 150 then return {up=true} end return {} end
scripts[#scripts+1] = function(f, p) if f < 150 then return {down=true} end return {} end
scripts[#scripts+1] = function(f, p) if f < 3 then return {down=true, jump=true, jumpP=f==2} end return {} end

local function check(n)
  G.loadLevel(n)
  local fishes, goal = {}, nil
  for _, s in ipairs(L.spawns) do if s.t == 'fish' or s.t == 'milk' then fishes[#fishes+1] = s elseif s.t == 'goal' then goal = s end end
  local got = {}
  local reachedGoal = false
  local function onPos(p)
    for i, s in ipairs(fishes) do if not got[i] and p.x < s.x+s.w and p.x+p.w > s.x and p.y < s.y+s.h and p.y+p.h > s.y then got[i] = true end end
    if goal and p.x < goal.x+goal.w and p.x+p.w > goal.x and p.y < goal.y+goal.h and p.y+p.h > goal.y then reachedGoal = true end
  end
  local seen, queue = {}, {}
  local function push(x, y) local k = x..','..y; if not seen[k] then seen[k] = true; queue[#queue+1] = {x, y} end end
  local cp = L.cps[1]
  push(cp.x, cp.y)
  local qi = 1
  while qi <= #queue do
    local nd = queue[qi]; qi = qi+1
    for _, sc in ipairs(scripts) do
      local land = sim(nd[1], nd[2], sc, onPos)
      for _, l in ipairs(land) do push(l[1], l[2]) end
    end
  end
  local cpsOk = {}
  for i, c in ipairs(L.cps) do
    local ok = false
    for k in pairs(seen) do local x, y = k:match('(-?%d+),(-?%d+)'); x, y = tonumber(x), tonumber(y)
      if y == c.y and x >= c.x-1 and x <= c.x+1 then ok = true end end
    cpsOk[#cpsOk+1] = ok and 'ok' or ('CP'..i..'@'..c.x..' NO')
  end
  local miss = {}
  for i, s in ipairs(fishes) do if not got[i] then miss[#miss+1] = s.t..'('..math.floor(s.x/TS)..','..math.floor(s.y/TS)..')' end end
  local maxx = 0; for k in pairs(seen) do local x = tonumber(k:match('^(-?%d+)')); if x > maxx then maxx = x end end
  print(string.format('%2d %-30s nodos=%4d meta=%s maxx=%d/%d  cps: %s  faltan: %s', n, L.name, qi-1, reachedGoal and 'SI' or 'NO', maxx, L.COLS, table.concat(cpsOk, ' '), table.concat(miss, ' ')))
end
local only = tonumber(arg[2])
for n = only or 1, only or L.COUNT do check(n) end
