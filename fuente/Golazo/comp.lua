-- Competiciones de Golazo: liga (todos contra todos a una vuelta) y copa (16 equipos, eliminatoria a partido único).
-- Solo lógica y guardado; los menús están en main.lua. Los equipos se guardan por su índice en teams.lua.
local C = {}
local rnd = love.math.random
local max, exp = math.max, math.exp

C.CUP_ROUNDS = {'Octavos de final', 'Cuartos de final', 'Semifinales', 'Final'}

local function poisson(l)
  local L, k, p = exp(-l), 0, 1
  repeat k = k + 1; p = p*rnd() until p <= L
  return k - 1
end

-- resultado simulado entre dos equipos según sus estrellas
function C.simScore(sa, sb)
  return poisson(max(.3, 1.3 + (sa - sb)*.3)), poisson(max(.3, 1.1 + (sb - sa)*.3))
end

local function penalties()
  local a, b = 0, 0
  for _ = 1, 5 do
    if rnd() < .75 then a = a + 1 end
    if rnd() < .75 then b = b + 1 end
  end
  while a == b do
    if rnd() < .75 then a = a + 1 end
    if rnd() < .75 then b = b + 1 end
  end
  return a, b
end

local function shuffled(n, skip)
  local t = {}
  for i = 1, n do if i ~= skip then t[#t+1] = i end end
  for i = #t, 2, -1 do local j = rnd(i); t[i], t[j] = t[j], t[i] end
  return t
end

function C.new(kind, me, Teams)
  local n = #Teams
  local c = {kind=kind, me=me, round=1}
  if kind == 'liga' then
    local arr = shuffled(n)
    c.sched, c.res = {}, {}
    for r = 1, n - 1 do
      local day = {}
      for i = 1, n/2 do day[i] = {arr[i], arr[n + 1 - i]} end
      c.sched[r] = day
      table.insert(arr, 2, table.remove(arr))       -- método del círculo: el primero queda fijo
    end
  else
    local rest = shuffled(n, me)
    local arr = {me}
    for i = 1, 15 do arr[#arr+1] = rest[i] end
    for i = #arr, 2, -1 do local j = rnd(i); arr[i], arr[j] = arr[j], arr[i] end
    local day = {}
    for i = 1, 8 do day[i] = {arr[i*2 - 1], arr[i*2]} end
    c.rounds = {day}
  end
  return c
end

function C.total(c) return c.kind == 'liga' and #c.sched or #C.CUP_ROUNDS end
function C.finished(c)
  if c.kind == 'liga' then return c.round > #c.sched end
  return c.champ ~= nil
end

-- rival del próximo partido del jugador (nil si ya no le quedan)
function C.nextRival(c)
  if C.finished(c) or c.out then return nil end
  local day = c.kind == 'liga' and c.sched[c.round] or c.rounds[c.round]
  for _, p in ipairs(day) do
    if p[1] == c.me then return p[2] end
    if p[2] == c.me then return p[1] end
  end
end

local function cupRound(c, Teams, gf, ga, pens)
  local day = c.rounds[c.round]
  local winners, info = {}, nil
  for i, p in ipairs(day) do
    local mine = p[1] == c.me or p[2] == c.me
    if mine and gf then
      if p[1] == c.me then p[3], p[4] = gf, ga else p[3], p[4] = ga, gf end
    else
      p[3], p[4] = C.simScore(Teams[p[1]].stars, Teams[p[2]].stars)
    end
    if p[3] == p[4] then
      if mine and gf and pens then
        -- la tanda la ha jugado el jugador
        if p[1] == c.me then p[5], p[6] = pens[1], pens[2] else p[5], p[6] = pens[2], pens[1] end
      else p[5], p[6] = penalties() end
    end
    local w = (p[3] > p[4] or (p[5] and p[5] > p[6])) and p[1] or p[2]
    winners[i] = w
    if mine and gf then
      info = {won = w == c.me}
      if p[5] then info.pens = p[1] == c.me and {p[5], p[6]} or {p[6], p[5]} end
      if w ~= c.me then c.out = true end
    end
  end
  if #winners == 1 then c.champ = winners[1]
  else
    local nxt = {}
    for i = 1, #winners/2 do nxt[i] = {winners[i*2 - 1], winners[i*2]} end
    c.rounds[c.round + 1] = nxt
  end
  c.round = c.round + 1
  return info
end

-- apunta el resultado del jugador (gf a favor, ga en contra), simula el resto de la jornada y avanza
function C.report(c, gf, ga, Teams, pens)
  if c.kind == 'liga' then
    local out = {}
    for i, p in ipairs(c.sched[c.round]) do
      local a, b
      if p[1] == c.me then a, b = gf, ga
      elseif p[2] == c.me then a, b = ga, gf
      else a, b = C.simScore(Teams[p[1]].stars, Teams[p[2]].stars) end
      out[i] = {p[1], p[2], a, b}
    end
    c.res[c.round] = out
    c.round = c.round + 1
    return {}
  end
  local info = cupRound(c, Teams, gf, ga, pens)
  if c.out then while not c.champ do cupRound(c, Teams) end end     -- eliminado: se juega el resto solo
  return info or {}
end

-- clasificación de la liga, ordenada
function C.standings(c, Teams)
  local rows = {}
  for i = 1, #Teams do rows[i] = {team=i, pj=0, g=0, e=0, p=0, gf=0, gc=0, pts=0} end
  for _, day in ipairs(c.res or {}) do
    for _, r in ipairs(day) do
      local A, B = rows[r[1]], rows[r[2]]
      A.pj, B.pj = A.pj + 1, B.pj + 1
      A.gf, A.gc, B.gf, B.gc = A.gf + r[3], A.gc + r[4], B.gf + r[4], B.gc + r[3]
      if r[3] > r[4] then A.g, B.p, A.pts = A.g + 1, B.p + 1, A.pts + 3
      elseif r[3] < r[4] then B.g, A.p, B.pts = B.g + 1, A.p + 1, B.pts + 3
      else A.e, B.e, A.pts, B.pts = A.e + 1, B.e + 1, A.pts + 1, B.pts + 1 end
    end
  end
  table.sort(rows, function(a, b)
    if a.pts ~= b.pts then return a.pts > b.pts end
    local da, db = a.gf - a.gc, b.gf - b.gc
    if da ~= db then return da > db end
    if a.gf ~= b.gf then return a.gf > b.gf end
    return a.team < b.team
  end)
  return rows
end

---------------------------------------------------------------- guardado
local function ser(v)
  local t = type(v)
  if t == 'table' then
    local parts = {}
    for k, x in pairs(v) do
      parts[#parts+1] = (type(k) == 'number' and '[' .. k .. ']' or '[' .. ('%q'):format(k) .. ']') .. '=' .. ser(x)
    end
    return '{' .. table.concat(parts, ',') .. '}'
  elseif t == 'string' then return ('%q'):format(v) end
  return tostring(v)
end
local function file(kind) return 'competicion_' .. kind .. '.txt' end

function C.save(c) pcall(love.filesystem.write, file(c.kind), 'return ' .. ser(c)) end
function C.exists(kind) return love.filesystem.getInfo(file(kind)) ~= nil end
function C.delete(kind) pcall(love.filesystem.remove, file(kind)) end
function C.load(kind, Teams)
  local ok, s = pcall(love.filesystem.read, file(kind))
  if not ok or not s then return nil end
  local fn = (loadstring or load)(s)
  if not fn then return nil end
  if setfenv then setfenv(fn, {}) end
  local ok2, c = pcall(fn)
  if not ok2 or type(c) ~= 'table' or c.kind ~= kind or type(c.me) ~= 'number' or c.me > #Teams then return nil end
  if kind == 'liga' and (type(c.sched) ~= 'table' or #c.sched ~= #Teams - 1) then return nil end
  if kind == 'copa' and type(c.rounds) ~= 'table' then return nil end
  c.res = c.res or (kind == 'liga' and {} or nil)
  return c
end

return C
