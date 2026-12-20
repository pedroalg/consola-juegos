-- Simulación del partido: balón, jugadores, porteros, IA, saques y reglas básicas.
-- Unidades en metros y segundos. x: ancho (-HW..HW), y: largo (-HL..HL). z: altura.
local Teams = require 'teams'
local M = {}
local HW, HL = 34, 52.5
local GW, GH = 3.66, 2.44
local BOXW, BOXD = 20.16, 16.5
M.HW, M.HL, M.GW, M.GH, M.BOXW, M.BOXD = HW, HL, GW, GH, BOXW, BOXD

local sqrt, abs, min, max, floor = math.sqrt, math.abs, math.min, math.max, math.floor
local rnd = love.math.random
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function len(x, y) return sqrt(x*x + y*y) end
local function norm(x, y) local l = sqrt(x*x + y*y) if l < 1e-6 then return 0, 0, 0 end return x/l, y/l, l end
local function sgn(v) return v < 0 and -1 or 1 end
M.clamp, M.norm = clamp, norm

-- 4-4-2: {lateral -1..1, profundidad 0 (propia portería) .. 1 (rival)}
local FORM = {
  {0, 0},
  {-.74, .2}, {-.25, .15}, {.25, .15}, {.74, .2},
  {-.76, .44}, {-.24, .39}, {.24, .39}, {.76, .44},
  {-.24, .68}, {.24, .66},
}
local NUMS = {1, 2, 4, 5, 3, 7, 6, 8, 11, 9, 10}

local function ev(m, name, a) m.events[#m.events+1] = {name, a} end
local function ownGoalY(tm) return -tm.a*HL end
local function oppGoalY(tm) return tm.a*HL end
local function depthOf(tm, y) return (tm.a*y/HL + 1)/2 end
local function yOfDepth(tm, d) return tm.a*(2*d - 1)*HL end
M.depthOf = depthOf
local function inOwnBox(tm, x, y) return abs(x) < BOXW and depthOf(tm, y) < BOXD/(2*HL) + .002 end

---------------------------------------------------------------- física del balón
local A_ROLL, B_ROLL = 2.2, .35
local function ballPhys(b, dt)
  if b.curlT > 0 then
    local sp = len(b.vx, b.vy)
    if sp > 1 then b.vx = b.vx - b.vy/sp*b.curl*dt; b.vy = b.vy + b.vx/sp*b.curl*dt end
    b.curlT = b.curlT - dt
  end
  if b.z > .001 or b.vz > 0 then
    b.vz = b.vz - 9.8*dt
    local k = 1 - .1*dt
    b.vx, b.vy = b.vx*k, b.vy*k
    b.x, b.y, b.z = b.x + b.vx*dt, b.y + b.vy*dt, b.z + b.vz*dt
    if b.z <= 0 then
      b.z = 0
      if b.vz < -2 then b.vz = -b.vz*.45; b.vx, b.vy = b.vx*.8, b.vy*.8; b.bounce = true else b.vz = 0 end
    end
  else
    local sp = len(b.vx, b.vy)
    if sp > 0 then
      local ns = sp - (A_ROLL + B_ROLL*sp)*dt
      if ns < 0 then ns = 0 end
      b.vx, b.vy = b.vx*ns/sp, b.vy*ns/sp
    end
    b.x, b.y = b.x + b.vx*dt, b.y + b.vy*dt
  end
end

-- velocidad inicial para que un pase raso recorra d metros y llegue a vend m/s
local function rollSpeed(d, vend)
  local a, bb = A_ROLL, B_ROLL
  local function dist(v0) return (v0 - vend)/bb - a/(bb*bb)*math.log((a + bb*v0)/(a + bb*vend)) end
  local lo, hi = vend, 45
  for _ = 1, 28 do local mid = (lo + hi)/2; if dist(mid) < d then lo = mid else hi = mid end end
  return (lo + hi)/2
end

---------------------------------------------------------------- creación
local SKINS = {{.98, .80, .66}, {.93, .72, .56}, {.80, .58, .42}, {.60, .40, .28}, {.42, .28, .20}}
local HAIRS = {{.14, .09, .06}, {.32, .2, .1}, {.07, .07, .08}, {.72, .55, .28}, {.5, .32, .16}}

function M.new(o)
  local m = {time=0, clock=0, half=1, halfLen=o.halfLen or 150, diff=o.diff or 2, score={0, 0}, events={},
    goals={}, phase='start', phaseT=0, banner=nil, cam={x=0, y=0}, traj={}, trajT=0, kickoffTeam=1, demo=o.demo}
  m.ball = {x=0, y=0, z=0, vx=0, vy=0, vz=0, curl=0, curlT=0, owner=nil, hold=false, rot=0}
  m.teams = {}
  local awayKit = o.away.home
  if Teams.clash(o.home.home, o.away.home) then awayKit = o.away.away end
  local gk2 = o.away.gkit
  if Teams.clash(o.home.gkit, gk2) then gk2 = {shirt={.15, .15, .17}, second={.3, .3, .3}, pattern='solid', shorts={.15, .15, .17}, socks={.15, .15, .17}, gloves=true} end
  for i = 1, 2 do
    local def = i == 1 and o.home or o.away
    local tm = {id=i, def=def, kit=i == 1 and def.home or awayKit, gkit=i == 1 and def.gkit or gk2,
      a=i == 1 and -1 or 1, human=o.humans and o.humans[i], players={}, stars=def.stars, switchCd=0}
    local cpu = not tm.human
    local diffSp = ({.9, .97, 1.02})[m.diff]
    tm.react = cpu and ({.34, .2, .12})[m.diff] or .2
    tm.err = cpu and ({1.6, 1.0, .65})[m.diff] or .6
    tm.tackle = cpu and ({.9, 1.4, 2.0})[m.diff] or 1.4
    for j = 1, 11 do
      local f = FORM[j]
      local h = (i*37 + j*13) % 17
      local p = {team=tm, idx=j, gk=(j == 1), num=NUMS[j], fx=f[1], fd=f[2], x=0, y=0, vx=0, vy=0, tvx=0, tvy=0,
        dx=0, dy=tm.a, anim=rnd()*6, kcd=0, stun=0, downT=0, slideT=0, diveT=0, diveCd=0, saveCd=0, imm=0, it=99,
        skin=SKINS[h % #SKINS + 1], hair=HAIRS[(h*7) % #HAIRS + 1], decide=0, holdT=0}
      p.speedMul = (cpu and diffSp or 1) * (.96 + def.stars*.012)
      tm.players[j] = p
    end
    m.teams[i] = tm
  end
  for _, tm in ipairs(m.teams) do tm.opp = m.teams[3 - tm.id] end
  m.all, m.gkRush = {}, {}
  for _, tm in ipairs(m.teams) do for _, p in ipairs(tm.players) do m.all[#m.all+1] = p end end
  M.kickoff(m, 1, true)
  return m
end

---------------------------------------------------------------- utilidades de juego
local function setMove(p, dx, dy, frac)
  local s = 7.1*p.speedMul*(frac or 1)
  p.tvx, p.tvy = dx*s, dy*s
end
local function moveTo(p, tx, ty, frac, stopR)
  local dx, dy, d = norm(tx - p.x, ty - p.y)
  if d < (stopR or .35) then p.tvx, p.tvy = 0, 0 return d end
  local s = min(7.1*p.speedMul*(frac or 1), d*2.6)
  p.tvx, p.tvy = dx*s, dy*s
  return d
end
local function faceTo(p, x, y)
  local dx, dy, d = norm(x - p.x, y - p.y)
  if d > .1 then p.dx, p.dy = dx, dy end
end
local function busy(p) return p.stun > 0 or p.downT > 0 or p.slideT > 0 or p.diveT > 0 end

local function clearPass(m) for _, tm in ipairs(m.teams) do tm.passTo = nil end end

local function kick(m, p, vx, vy, vz, curl)
  local b = m.ball
  b.owner, b.hold, b.throw = nil, false, false
  b.vx, b.vy, b.vz = vx, vy, vz or 0
  b.curl, b.curlT = curl or 0, curl and 1.1 or 0
  if (vz or 0) > 0 then b.z = max(b.z, .02) end
  p.kcd = .32
  m.lastTeam, m.lastP = p.team, p
  clearPass(m)
  m.trajT = 0
  ev(m, 'kick', len(vx, vy) + abs(vz or 0))
end

local function minOppDist(m, tm, x, y)
  local best = 99
  for _, o in ipairs(tm.opp.players) do local d = len(o.x - x, o.y - y) if d < best then best = d end end
  return best
end

local function laneBlocked(tm, x0, y0, x1, y1, lofted)
  local dx, dy, d = norm(x1 - x0, y1 - y0)
  local pen = 0
  for _, o in ipairs(tm.opp.players) do
    local ox, oy = o.x - x0, o.y - y0
    local t = ox*dx + oy*dy
    if t > .5 and t < d - .5 then
      local perp = abs(ox*dy - oy*dx)
      if lofted then
        if t < 3 or t > d - 3 then if perp < 1.2 then pen = pen + .6 end end
      elseif perp < 1.1 + t*.06 then pen = pen + 1.6 end
    end
  end
  return pen
end

-- pase a un compañero, con anticipación y error
local function passTo(m, p, q, err, forceLob)
  local tm = p.team
  local d0 = len(q.x - p.x, q.y - p.y)
  local lead = clamp(d0/17, .2, 1.6)
  local tx, ty = q.x + q.vx*lead*.75, q.y + q.vy*lead*.75
  tx, ty = clamp(tx, -HW + .8, HW - .8), clamp(ty, -HL + .8, HL - .8)
  local dx, dy, d = norm(tx - p.x, ty - p.y)
  local e = (rnd() - .5)*(err or 0)*.09
  dx, dy = dx*math.cos(e) - dy*math.sin(e), dx*math.sin(e) + dy*math.cos(e)
  local lob = forceLob or d > 30 or laneBlocked(tm, p.x, p.y, tx, ty, false) > 1 and d > 16
  if lob then
    local T = clamp(.65 + d*.022, .85, 1.75)
    local land = d*.9
    local vh = land/T
    kick(m, p, dx*vh, dy*vh, 4.9*T)
  else
    local v = clamp(rollSpeed(d, 5.5), 7, 26)
    kick(m, p, dx*v, dy*v, 0)
  end
  tm.passTo, tm.passT = q, 0
  if tm.human then tm.ctrlP = q end
  ev(m, 'pass', p.team.id)
end

local function bestPassAI(m, p)
  local tm = p.team
  local best, bs
  local myd = depthOf(tm, p.y)
  for _, q in ipairs(tm.players) do
    if q ~= p and not q.gk then
      local dx, dy, d = norm(q.x - p.x, q.y - p.y)
      if d > 5 and d < 42 then
        local gain = (depthOf(tm, q.y) - myd)*4.5
        local open = min(minOppDist(m, tm, q.x, q.y), 8)/8*1.3
        local s = gain + open - d/55
        s = s - laneBlocked(tm, p.x, p.y, q.x, q.y, d > 27)
        if depthOf(tm, q.y) < .12 then s = s - 1.5 end
        if not bs or s > bs then best, bs = q, s end
      end
    end
  end
  return best, bs or -9
end

local function shootAt(m, p, tx, power, zt, err)
  local tm = p.team
  local gy = oppGoalY(tm)
  tx = tx + (rnd() - .5)*(err or 0)
  local dx, dy, d = norm(tx - p.x, gy - p.y)
  local h = power
  local t = d/h
  local vz = (zt + 4.9*t*t)/t
  kick(m, p, dx*h, dy*h, vz)
  m.shotT = 0
  ev(m, 'shot')
end

local function shootAI(m, p)
  local tm = p.team
  local gy = oppGoalY(tm)
  local k = tm.opp.players[1]
  local side = k.x > .3 and -1 or (k.x < -.3 and 1 or (rnd() < .5 and -1 or 1))
  local tx = side*(1.9 + rnd()*1.3)
  local d = len(tx - p.x, gy - p.y)
  shootAt(m, p, tx, 20 + rnd()*7 + tm.stars*.5, .25 + rnd()*1.5, tm.err*1.9*(.5 + d/22))
end

local function crossAI(m, p, power)
  local tm = p.team
  local cands = {}
  for _, q in ipairs(tm.players) do
    if q ~= p and not q.gk and depthOf(tm, q.y) > .8 and abs(q.x) < 13 then cands[#cands+1] = q end
  end
  local tx, ty
  if #cands > 0 then
    local q = cands[rnd(#cands)]
    tx, ty = q.x + q.vx*.6, q.y + q.vy*.6
    tm.passTo, tm.passT = nil, 0
  else
    tx, ty = (rnd() - .5)*8, oppGoalY(tm) - tm.a*(7 + rnd()*5)
  end
  tx = tx + (rnd() - .5)*tm.err*2
  local dx, dy, d = norm(tx - p.x, ty - p.y)
  local T = clamp(.8 + d*.018, .9, 1.5) * (power and .85 or 1)
  local vh = d/T
  local vz = (1.7 + 4.9*T*T)/T
  kick(m, p, dx*vh, dy*vh, vz)
  if #cands > 0 and tm.human then
    local best, bd = nil, 99
    for _, q in ipairs(cands) do local dd = len(q.x - tx, q.y - ty) if dd < bd then best, bd = q, dd end end
    tm.ctrlP = best
  end
  return true
end

local function longKick(m, p)
  local best, bs
  local tm = p.team
  for _, q in ipairs(tm.players) do
    if not q.gk then
      local d = len(q.x - p.x, q.y - p.y)
      local s = min(minOppDist(m, tm, q.x, q.y), 9) + depthOf(tm, q.y)*6 - abs(d - 30)*.08 + rnd()*2
      if d > 12 and (not bs or s > bs) then best, bs = q, s end
    end
  end
  if best then
    local d = len(best.x - p.x, best.y - p.y)
    passTo(m, p, best, tm.err*1.5, d > 22)
  else
    kick(m, p, 0, tm.a*18, 12)
  end
end

---------------------------------------------------------------- saques
local KICKOFF_DEPTH = .47
local function kickoffSpot(m, p, kicking)
  local tm = p.team
  local d = min(p.fd*.9 + .03, KICKOFF_DEPTH)
  if p.gk then d = .015 end
  local x = p.fx*HW*.8*(tm.a < 0 and 1 or -1)
  local y = yOfDepth(tm, d)
  if kicking and p.idx == 11 then x, y = 0, -tm.a*.6 end
  if kicking and p.idx == 10 then x, y = -4, -tm.a*1.2 end
  if not kicking and len(x, y) < 9.5 then local nx, ny = norm(x, y) x, y = nx*9.6, ny*9.6 end
  return x, y
end

function M.kickoff(m, team, teleport)
  local tm = m.teams[team]
  local b = m.ball
  b.x, b.y, b.z, b.vx, b.vy, b.vz, b.owner, b.hold, b.throw, b.curlT = 0, 0, 0, 0, 0, 0, nil, false, false, 0
  for _, t in ipairs(m.teams) do
    t.passTo = nil
    for _, p in ipairs(t.players) do
      local x, y = kickoffSpot(m, p, t == tm)
      if teleport then p.x, p.y, p.vx, p.vy = x, y, 0, 0 end
      p.stun, p.downT, p.slideT, p.diveT, p.charge = 0, 0, 0, 0, nil
      p.dx, p.dy = 0, t.a
    end
  end
  local taker = tm.players[11]
  m.rs = {kind='kickoff', team=tm, x=0, y=0, taker=taker, t=0, wait=0}
  m.phase = 'restart'
  if tm.human then tm.ctrlP = taker end
  m.lastTeam = tm
end

local BANNERS = {throw='Saque de banda', corner='Córner', goalkick='Saque de puerta', kickoff=nil}

local function startRestart(m, kind, tm, x, y)
  local b = m.ball
  b.x, b.y, b.z, b.vx, b.vy, b.vz, b.owner, b.hold, b.throw, b.curlT = x, y, 0, 0, 0, 0, nil, false, false, 0
  clearPass(m)
  local taker
  if kind == 'goalkick' then taker = tm.players[1]
  else
    local bd
    for _, p in ipairs(tm.players) do
      if not p.gk then local d = len(p.x - x, p.y - y) if not bd or d < bd then taker, bd = p, d end end
    end
  end
  -- el lanzador aparece junto al balón (dirección hacia el campo)
  local ix, iy = norm(-x*.3, -y*.3)
  if kind == 'throw' then ix, iy = -sgn(x), 0 end
  if kind == 'goalkick' then ix, iy = 0, tm.a end
  taker.x, taker.y, taker.vx, taker.vy = x - ix*.9, y - iy*.9, 0, 0
  taker.dx, taker.dy = ix, iy
  taker.stun, taker.downT, taker.slideT, taker.diveT = 0, 0, 0, 0
  m.rs = {kind=kind, team=tm, x=x, y=y, taker=taker, t=0, wait=0, ix=ix, iy=iy}
  m.phase = 'restart'
  if tm.human and not taker.gk then tm.ctrlP = taker end
  if BANNERS[kind] then m.banner = {text=BANNERS[kind], t=1.6} end
  ev(m, 'whistle1')
end

local function execRestart(m, how)
  local rs = m.rs
  local p = rs.taker
  local tm = rs.team
  local b = m.ball
  b.hold, b.throw = false, false
  m.phase = 'play'
  m.rs = nil
  if rs.kind == 'goalkick' then
    longKick(m, p)
  elseif rs.kind == 'throw' then
    b.z = 2.0
    b.x = clamp(b.x, -HW + .15, HW - .15)
    local best, bs
    for _, q in ipairs(tm.players) do
      if q ~= p and not q.gk then
        local dx, dy, d = norm(q.x - p.x, q.y - p.y)
        if d > 3 and d < 26 then
          local s
          if how == 'cpu' then s = min(minOppDist(m, tm, q.x, q.y), 7) - d*.1 + rnd()
          else local ang = math.acos(clamp(dx*p.dx + dy*p.dy, -1, 1)); s = -ang*3 - d/20; if ang > 1 then s = nil end end
          if s and (not bs or s > bs) then best, bs = q, s end
        end
      end
    end
    if best then
      local dx, dy, d = norm(best.x + best.vx*.5 - p.x, best.y + best.vy*.5 - p.y)
      local T = clamp(.45 + d*.03, .5, 1.1)
      local vh = d*.95/T
      local vz = (4.9*T*T - 1.6)/T
      kick(m, p, dx*vh, dy*vh, vz)
      tm.passTo, tm.passT = best, 0
      if tm.human then tm.ctrlP = best end
    else
      kick(m, p, p.dx*10, p.dy*10, 2)
    end
    ev(m, 'throw')
  elseif rs.kind == 'corner' then
    if how == 'pass' then M.humanPass(m, p) else crossAI(m, p, how == 'shoot') end
  else -- kickoff
    if how == 'cpu' then
      local best, bd
      for _, q in ipairs(tm.players) do
        if q ~= p and not q.gk then local d = len(q.x - p.x, q.y - p.y) if not bd or d < bd then best, bd = q, d end end
      end
      passTo(m, p, best, 0)
    elseif how == 'shoot' then M.humanShot(m, p, .2)
    else M.humanPass(m, p) end
  end
end

---------------------------------------------------------------- acciones del jugador humano
function M.humanPass(m, p, dirx, diry)
  local tm = p.team
  dirx, diry = dirx or p.dx, diry or p.dy
  local best, bs
  for _, q in ipairs(tm.players) do
    if q ~= p and not q.gk then
      local dx, dy, d = norm(q.x - p.x, q.y - p.y)
      if d > 2.5 and d < 50 then
        local ang = math.acos(clamp(dx*dirx + dy*diry, -1, 1))
        if ang < .8 then
          local s = ang*2.2 + d/28
          if not bs or s < bs then best, bs = q, s end
        end
      end
    end
  end
  if best then passTo(m, p, best, .3)
  else kick(m, p, dirx*13, diry*13, 0) end
end

function M.humanShot(m, p, charge, dirx, diry)
  local tm = p.team
  dirx, diry = dirx or p.dx, diry or p.dy
  local c = clamp(charge/.45, 0, 1)
  local gy = oppGoalY(tm)
  local gdx, gdy, gd = norm(-p.x, gy - p.y)
  local h = 16 + c*13
  if gd < 40 and dirx*gdx + diry*gdy > .5 and abs(diry) > .15 then
    local t = (gy - p.y)/diry
    local ix = clamp(p.x + dirx*t, -GW + .45, GW - .45)
    local zt = .25 + c*1.9 + max(0, gd - 16)*.045*c
    shootAt(m, p, ix, h, zt, .5)
  else
    kick(m, p, dirx*h, diry*h, 1.2 + c*5)
    ev(m, 'shot')
  end
  local b = m.ball
  m.after = {p=p, t=.4, dx=dirx, dy=diry}
  b.curl, b.curlT = 0, .4
end

local function startSlide(m, p)
  if p.slideT > 0 or busy(p) then return end
  p.slideT, p.slx, p.sly, p.slideHit = .6, p.dx, p.dy, false
  ev(m, 'slide')
end

---------------------------------------------------------------- IA
local function computeTraj(m)
  local b = m.ball
  local tr = m.traj
  local s = {x=b.x, y=b.y, z=b.z, vx=b.vx, vy=b.vy, vz=b.vz, curl=b.curl, curlT=b.curlT}
  local dt = .05
  for i = 1, 50 do
    ballPhys(s, dt)
    local pt = tr[i] or {}
    pt.t, pt.x, pt.y, pt.z = i*dt, s.x, s.y, s.z
    tr[i] = pt
  end
  tr.n = 50
end

local function intercept(m, p)
  local b = m.ball
  if b.owner then return b.owner.x + b.owner.vx*.25, b.owner.y + b.owner.vy*.25, len(b.owner.x - p.x, b.owner.y - p.y)/7 end
  local spd = 7.1*p.speedMul
  local reach = p.gk and 1.0 or .6
  local d0 = len(b.x - p.x, b.y - p.y)
  if d0 < reach and b.z < 1.8 then return b.x, b.y, 0 end
  local tr = m.traj
  for i = 1, tr.n or 0 do
    local pt = tr[i]
    if pt.z < (p.gk and 2.4 or 1.9) then
      local d = len(pt.x - p.x, pt.y - p.y) - reach
      if d <= spd*pt.t + .1 then return pt.x, pt.y, pt.t end
    end
  end
  local pt = tr[tr.n or 1]
  if not pt then return b.x, b.y, d0/spd end
  return pt.x, pt.y, pt.t + len(pt.x - p.x, pt.y - p.y)/spd
end

local function formTarget(m, p, attacking)
  local tm = p.team
  local b = m.ball
  local bd = depthOf(tm, b.y)
  local d
  if attacking then d = p.fd*.62 + bd*.48 + .03 else d = p.fd*.58 + bd*.38 - .05 end
  if p.fd < .25 then d = clamp(d, .07, attacking and .56 or .4)
  elseif p.fd > .6 then d = d + (attacking and .07 or .02) end
  d = clamp(d, .05, .9)
  local x = p.fx*HW*(attacking and .9 or .66)*(tm.a < 0 and 1 or -1) + b.x*(attacking and .22 or .38)
  x = x + math.sin(m.time*.37 + p.idx*1.7 + tm.id)*1.6
  return clamp(x, -HW + 1.5, HW - 1.5), yOfDepth(tm, d)
end

local function carrierAI(m, p, dt)
  local tm = p.team
  local gy = oppGoalY(tm)
  local gdx, gdy, gd = norm(-p.x*.7, gy - p.y)
  local dep = depthOf(tm, p.y)
  local dirx, diry = gdx, gdy
  if dep < .8 and abs(p.x) > 12 then dirx, diry = norm(gdx*.25, tm.a) end
  local ax, ay, press = 0, 0, 99
  for _, o in ipairs(tm.opp.players) do
    local ox, oy = o.x - p.x, o.y - p.y
    local d = len(ox, oy)
    if d < press then press = d end
    if d < 7 and d > .01 then
      local ahead = ox*dirx + oy*diry
      if ahead > -1.5 then
        local w = (7 - d)/7
        local px, py = -diry, dirx
        local side = (ox*px + oy*py) >= 0 and -1 or 1
        ax, ay = ax + px*side*w*1.5, ay + py*side*w*1.5
      end
    end
  end
  dirx, diry = norm(dirx + ax, diry + ay)
  if abs(p.x) > HW - 3 then dirx = dirx - sgn(p.x)*.9; dirx, diry = norm(dirx, diry) end
  if depthOf(tm, p.y) > .97 then diry = diry - tm.a*.8; dirx, diry = norm(dirx, diry) end
  setMove(p, dirx, diry, .9)
  p.decide = p.decide - dt
  if p.decide > 0 then return end
  p.decide = tm.react + rnd()*.12
  if gd < 14 or (gd < 27 and abs(p.x) < 18 and rnd() < .3 + (27 - gd)/24) then shootAI(m, p) return end
  if dep > .84 and abs(p.x) > 12 and rnd() < .6 then crossAI(m, p) return end
  local best, bs = bestPassAI(m, p)
  if best then
    if press < 2.4 and bs > -.8 then passTo(m, p, best, tm.err) return end
    if bs > 1.3 and rnd() < .25 then passTo(m, p, best, tm.err) return end
    if press < 4 and bs > .3 and rnd() < .45 then passTo(m, p, best, tm.err) return end
  end
end

local function gkAI(m, p, dt)
  local tm = p.team
  local b = m.ball
  local gy = ownGoalY(tm)
  local inward = tm.a
  if b.owner == p then
    p.tvx, p.tvy = 0, 0
    p.holdT = p.holdT + dt
    if p.holdT > 1.3 and m.phase == 'play' then p.holdT = 0; longKick(m, p) end
    return
  end
  if p.diveT > 0 then return end
  -- disparo que viene a portería
  if not b.owner and abs(b.vy) > 4 and (gy - b.y)*b.vy > 0 then
    local t = (gy - b.y)/b.vy
    if t < 1.6 then
      local px = b.x + b.vx*t
      if abs(px) < GW + 1.5 then
        local tx, ty = clamp(px, -GW + .35, GW - .35), gy + inward*.6
        local dx, dy, d = norm(tx - p.x, ty - p.y)
        if d > 1.2 and t < .55 and p.diveCd <= 0 then
          p.diveT, p.dvx, p.dvy, p.diveCd = .55, dx*9, dy*9, 1.1
          ev(m, 'dive')
          return
        end
        moveTo(p, tx, ty, 1.25, .1)
        faceTo(p, b.x, b.y)
        return
      end
    end
  end
  -- salir a por un balón suelto en el área, o a tapar al delantero
  if m.gkRush[tm.id] then
    local ix, iy = intercept(m, p)
    moveTo(p, ix, iy, 1.1, .05)
    return
  end
  local bx, by = b.x, b.y
  local dx, dy, d = norm(bx, by - gy)
  local off = clamp(d*.075, .6, 3.4)
  local tx, ty = clamp(dx*off*1.3, -GW + .4, GW - .4), gy + inward*max(.5, abs(dy)*off)
  moveTo(p, tx, ty, .85, .2)
  if len(p.vx, p.vy) < 1 then faceTo(p, bx, by) end
end

local function teamAI(m, tm, dt)
  local b = m.ball
  local owner = b.owner
  local weOwn = owner and owner.team == tm
  local theyOwn = owner and owner.team ~= tm
  local passing = not owner and tm.passTo ~= nil
  local attacking = weOwn or passing
  local ctrl = tm.human and tm.ctrlP

  -- tiempos de intercepción
  local best, bt, second, st
  for _, p in ipairs(tm.players) do
    if not p.gk then
      local _, _, t = intercept(m, p)
      p.it = t + (busy(p) and 1 or 0)
      if not bt or p.it < bt then second, st = best, bt; best, bt = p, p.it
      elseif not st or p.it < st then second, st = p, p.it end
    end
  end
  tm.best = best

  -- portero: ¿sale?
  local gk = tm.players[1]
  local rush = false
  if m.phase == 'play' then
    if not owner and inOwnBox(tm, b.x, b.y) then
      local _, _, gt = intercept(m, gk)
      local _, _, ot = 99, 99, 99
      for _, o in ipairs(tm.opp.players) do local _, _, t = intercept(m, o) if t < ot then ot = t end end
      rush = gt < ot + .15 and gt < (bt or 99) + .3
    elseif theyOwn and inOwnBox(tm, owner.x, owner.y) and len(owner.x, owner.y - ownGoalY(tm)) < 10 then
      rush = true
    end
  end
  m.gkRush[tm.id] = rush

  local chaser, jockey
  if m.phase == 'play' and not weOwn and not passing then
    if not (theyOwn and owner.gk) then
      chaser = best
      if ctrl and ctrl == best then chaser = nil end
      if ctrl and chaser and ctrl.it < chaser.it + .9 then chaser = nil end
      if theyOwn then jockey = (best ~= ctrl) and second or second end
      if jockey == ctrl then jockey = nil end
      if jockey == chaser then jockey = nil end
    end
  end

  for _, p in ipairs(tm.players) do
    if p ~= ctrl or m.phase ~= 'play' then
      if p.gk then
        if m.phase == 'restart' and m.rs.taker == p then
          moveTo(p, m.rs.x - m.rs.ix*.9, m.rs.y - m.rs.iy*.9, 1, .2)
        else gkAI(m, p, dt) end
      elseif m.phase == 'restart' then
        local rs = m.rs
        if rs.taker == p then
          moveTo(p, rs.x - (rs.ix or 0)*.9, rs.y - (rs.iy or tm.a)*.9, 1, .15)
        else
          local tx, ty
          if rs.kind == 'kickoff' then tx, ty = kickoffSpot(m, p, rs.team == tm)
          else
            tx, ty = formTarget(m, p, rs.team == tm)
            if rs.kind == 'corner' and rs.team == tm and p.fd > .35 then
              tx, ty = (p.idx - 7.5)*2.4, oppGoalY(tm) - tm.a*(6 + (p.idx % 4)*2.3)
            elseif rs.kind == 'corner' and p.fd < .5 then
              tx, ty = (p.idx - 3.5)*2.6, ownGoalY(tm) + tm.a*(4 + (p.idx % 3)*2.5)
            end
          end
          if rs.team ~= tm then
            local dx, dy, d = norm(tx - rs.x, ty - rs.y)
            if d < 9.3 then tx, ty = rs.x + dx*9.4, rs.y + dy*9.4 end
          end
          moveTo(p, tx, ty, .9)
        end
      elseif m.phase == 'goal' or m.phase == 'half' or m.phase == 'end' then
        local tx, ty = kickoffSpot(m, p, false)
        moveTo(p, tx, ty, .45)
      elseif p.stun > 0 then
        p.tvx, p.tvy = 0, 0
      elseif weOwn and owner == p then
        carrierAI(m, p, dt)
      elseif passing and tm.passTo == p then
        local ix, iy = intercept(m, p)
        moveTo(p, ix, iy, 1, .05)
      elseif p == chaser then
        local ix, iy = intercept(m, p)
        if theyOwn then
          local gx, gy = norm(0 - owner.x, ownGoalY(tm) - owner.y)
          ix, iy = owner.x + gx*.6 + owner.vx*.15, owner.y + gy*.6 + owner.vy*.15
          local d = len(owner.x - p.x, owner.y - p.y)
          if d > 1.5 and d < 2.8 and rnd() < tm.tackle*.35*dt and p.slideT <= 0 then
            local fx, fy = norm(owner.x - p.x, owner.y - p.y)
            p.dx, p.dy = fx, fy
            startSlide(m, p)
          end
        end
        moveTo(p, ix, iy, 1, .05)
      elseif p == jockey then
        local gx, gy = norm(0 - owner.x, ownGoalY(tm) - owner.y)
        moveTo(p, owner.x + gx*4.5, owner.y + gy*4.5, .9)
        faceTo(p, owner.x, owner.y)
      else
        local tx, ty = formTarget(m, p, attacking)
        moveTo(p, tx, ty, attacking and .8 or .75, .6)
        if len(p.vx, p.vy) < .8 then faceTo(p, b.x, b.y) end
      end
    end
  end
end

---------------------------------------------------------------- jugador humano
local function humanUpdate(m, tm, inp, dt)
  local b = m.ball
  local owner = b.owner
  local weOwn = owner and owner.team == tm
  local p = tm.ctrlP
  -- quién controla
  if m.phase == 'restart' then
    if m.rs.team == tm and not m.rs.taker.gk then p = m.rs.taker end
  elseif weOwn and not owner.gk then p = owner
  elseif not weOwn then
    if tm.passTo and not owner then p = tm.passTo
    else
      tm.switchCd = tm.switchCd - dt
      local best = tm.best
      if best and best ~= p and (not p or p.gk or (tm.switchCd <= 0 and best.it < p.it - .35)) then p = best; tm.switchCd = .5 end
    end
  end
  if not p or p.gk then p = tm.best or tm.players[10] end
  tm.ctrlP = p
  if m.phase ~= 'play' and m.phase ~= 'restart' then p.charge = nil return end

  local mx, my = inp.mx or 0, inp.my or 0
  local mag = len(mx, my)
  local ix, iy = 0, 0
  if mag > .22 then ix, iy = mx/mag, my/mag end

  if m.phase == 'restart' then
    local rs = m.rs
    if rs.team == tm and rs.taker == p and rs.ready then
      if mag > .3 then p.dx, p.dy = ix, iy end
      if inp.passP then execRestart(m, 'pass') elseif inp.shootP then execRestart(m, 'shoot') end
    end
    return
  end

  -- aftertouch (efecto) tras un tiro
  local af = m.after
  if af and af.p == p and af.t > 0 and not b.owner then
    local lat = mx*(-af.dy) + my*af.dx
    local sp = len(b.vx, b.vy)
    if sp > 1 then
      b.vx = b.vx + (-af.dy)*lat*7*dt
      b.vy = b.vy + af.dx*lat*7*dt
    end
    local fwd = mx*af.dx + my*af.dy
    b.vz = b.vz - fwd*4*dt
  end

  if busy(p) then return end
  if mag > .22 then
    local s = min(1, mag)
    setMove(p, ix, iy, s*(owner == p and .92 or 1))
    p.dx, p.dy = ix, iy
  elseif tm.passTo == p and not owner then
    local tx, ty = intercept(m, p)
    moveTo(p, tx, ty, 1, .05)
  else
    p.tvx, p.tvy = 0, 0
  end

  if owner == p then
    if p.charge then
      p.charge = p.charge + dt
      if not inp.shoot or p.charge >= .45 then
        local c = p.charge; p.charge = nil
        M.humanShot(m, p, c)
      end
    elseif inp.passP then M.humanPass(m, p)
    elseif inp.shootP then p.charge = 0 end
  else
    p.charge = nil
    local near = not owner and len(b.x - p.x, b.y - p.y) < 1.5 and b.z < 1.7 and p.kcd <= 0
    if near and inp.passP then M.humanPass(m, p)
    elseif near and inp.shootP then M.humanShot(m, p, .25)
    elseif not weOwn and inp.passP then
      -- cambiar al jugador más cercano al balón
      local best, bd
      for _, q in ipairs(tm.players) do
        if q ~= p and not q.gk then local d = len(q.x - b.x, q.y - b.y) if not bd or d < bd then best, bd = q, d end end
      end
      if best then tm.ctrlP = best; tm.switchCd = 1 end
    elseif not weOwn and inp.shootP then
      startSlide(m, p)
    end
  end
end

---------------------------------------------------------------- posesión, entradas, paradas
local function possession(m, dt)
  local b = m.ball
  if b.owner then
    local o = b.owner
    if b.hold then return end
    -- robos por contacto
    if o.imm <= 0 then
      for _, tm in ipairs(m.teams) do
        if tm ~= o.team then
          for _, p in ipairs(tm.players) do
            if not busy(p) and p.kcd <= 0 then
              local d = len(p.x - b.x, p.y - b.y)
              local reach = p.gk and 1.1 or .95
              if d < reach then
                local rate = p.gk and 4 or ((tm.human and tm.ctrlP == p) and 3.4 or tm.tackle)
                if rnd() < rate*dt then
                  b.owner = nil
                  local fx, fy = norm(b.x - p.x, b.y - p.y)
                  b.vx, b.vy = o.vx*.4 + p.dx*3 + fx*1.5, o.vy*.4 + p.dy*3 + fy*1.5
                  o.stun, o.kcd = .45, .45
                  p.kcd = .08
                  m.lastTeam = tm
                  clearPass(m)
                  ev(m, 'tackle')
                  return
                end
              end
            end
          end
        end
      end
    end
    return
  end
  -- balón libre: porteros primero
  local sp = len(b.vx, b.vy)
  for _, tm in ipairs(m.teams) do
    local k = tm.players[1]
    if k.saveCd <= 0 and k.kcd <= 0 and k.stun <= 0 and inOwnBox(tm, b.x, b.y) then
      local reach = k.diveT > 0 and 1.75 or 1.1
      local d = len(b.x - k.x, b.y - k.y)
      if d < reach and b.z < (k.diveT > 0 and 2.0 or 2.55) then
        local chance = clamp(.6 + tm.stars*.04 - max(0, sp - 17)*.03 - (d > 1.2 and .14 or 0) + (m.diff - 2)*(tm.human and 0 or .05), .2, .96)
        if m.lastTeam == tm then chance = 1 end
        if rnd() < chance then
          if sp > 21 or (k.diveT > 0 and d > 1.2) then
            local s = sgn(b.x - k.x)
            b.vx, b.vy, b.vz = s*(3 + rnd()*4) + b.vx*.2, -b.vy*.3, 2 + rnd()*3
            m.lastTeam, m.lastP = tm, k
            k.saveCd = .5
            ev(m, 'save')
          else
            b.owner, b.hold = k, true
            b.vx, b.vy, b.vz, b.z = 0, 0, 0, 1
            k.holdT = 0
            m.lastTeam, m.lastP = tm, k
            clearPass(m)
            if tm.human then tm.ctrlP = nil end
            ev(m, 'catch')
          end
          return
        else
          k.saveCd = .6
        end
      end
    end
  end
  -- cabezazos
  if b.z > 1.0 and b.z < 2.4 and b.vz < 1 then
    for _, tm in ipairs(m.teams) do
      for _, p in ipairs(tm.players) do
        if not p.gk and p.kcd <= 0 and not busy(p) and len(b.x - p.x, b.y - p.y) < .85 then
          local gy = oppGoalY(tm)
          if (tm.passTo == p and b.z < 2.1) or (b.z < 1.6 and sp < 12) then
            -- control con el pecho del pase dirigido
            b.owner, b.hold, b.z, b.vz = p, false, 0, 0
            p.imm = .3
            m.lastTeam, m.lastP = tm, p
            clearPass(m)
            if tm.human then tm.ctrlP = p end
            m.after = nil
            ev(m, 'own', 'same')
            return
          end
          if depthOf(tm, p.y) > .74 then
            local tx = (rnd() - .5)*2*(GW - .6) + (rnd() - .5)*tm.err*2
            local dx, dy = norm(tx - p.x, gy - p.y)
            local v = 13 + rnd()*4
            kick(m, p, dx*v, dy*v, -1 + rnd()*2)
            ev(m, 'header')
          else
            local dx, dy = norm(b.vx*-.3 + (rnd() - .5)*6, tm.a*8)
            kick(m, p, dx*11, dy*11, 2.5)
            ev(m, 'header')
          end
          p.kcd = .4
          return
        end
      end
    end
  end
  if b.z >= 1.0 then return end
  -- controlar el balón
  local best, bd
  for _, tm in ipairs(m.teams) do
    for _, p in ipairs(tm.players) do
      if p.kcd <= 0 and not busy(p) and not (p.gk and inOwnBox(tm, b.x, b.y)) then
        local d = len(b.x - p.x, b.y - p.y)
        if d < .85 and (not bd or d < bd) then best, bd = p, d end
      end
    end
  end
  if best then
    local intended = best.team.passTo == best
    if (sp > 21 and not intended and rnd() < .55) or sp > 27 then
      local a = (rnd() - .5)*2.2
      b.vx, b.vy = (b.vx*math.cos(a) - b.vy*math.sin(a))*-.25, (b.vx*math.sin(a) + b.vy*math.cos(a))*-.25
      b.vz = 1.5
      best.kcd = .25
      m.lastTeam, m.lastP = best.team, best
      ev(m, 'kick', 6); ev(m, 'deflect')
    else
      ev(m, 'own', (m.lastTeam == best.team) and 'same' or 'change')
      b.owner, b.hold = best, false
      best.imm = .3
      best.decide = best.team.react*.5
      m.lastTeam, m.lastP = best.team, best
      clearPass(m)
      if best.team.human then best.team.ctrlP = best end
      m.after = nil
    end
  end
end

local function slides(m)
  local b = m.ball
  for _, tm in ipairs(m.teams) do
    for _, p in ipairs(tm.players) do
      if p.slideT > 0 and not p.slideHit then
        local d = len(b.x - p.x - p.slx*.5, b.y - p.y - p.sly*.5)
        local o = b.owner
        if d < 1.2 and b.z < .8 and not (o and (o.team == tm or b.hold)) then
          p.slideHit = true
          if o then o.downT, o.stun = .9, .9; b.owner = nil end
          b.vx, b.vy, b.vz = p.slx*9 + (rnd() - .5)*3, p.sly*9 + (rnd() - .5)*3, .5
          m.lastTeam, m.lastP = tm, p
          clearPass(m)
          ev(m, 'tackle')
        else
          for _, q in ipairs(tm.opp.players) do
            if q ~= b.owner and q.downT <= 0 and not q.gk and len(q.x - p.x - p.slx*.5, q.y - p.y - p.sly*.5) < .8 then
              q.downT, q.stun = .7, .7
            end
          end
        end
      end
    end
  end
end

---------------------------------------------------------------- límites, goles, fuera
local function goalScored(m, tm)
  m.score[tm.id] = m.score[tm.id] + 1
  m.goals[#m.goals+1] = {team=tm.id, min=M.minute(m)}
  m.phase, m.phaseT, m.scorer = 'goal', 0, tm
  m.banner = nil
  ev(m, 'goal')
end

local function boundaries(m, px, py)
  local b = m.ball
  if m.phase == 'goal' or m.phase == 'end' or m.phase == 'half' then
    if abs(b.y) > HL then
      local s = sgn(b.y)
      if abs(b.y) > HL + 1.9 then b.y = s*(HL + 1.9); b.vy = -b.vy*.15; b.vx = b.vx*.5 end
      if abs(b.y) < HL + .2 then b.y = s*(HL + .2); b.vy = abs(b.vy)*s*.1 end
      if abs(b.x) > GW - .15 then b.x = sgn(b.x)*(GW - .15); b.vx = -b.vx*.2 end
      if b.z > GH - .2 then b.z = GH - .2; b.vz = -abs(b.vz)*.2 end
    end
    return
  end
  if m.phase ~= 'play' then return end
  -- postes
  for _, gy in ipairs{-HL, HL} do
    for _, sx in ipairs{-GW, GW} do
      local dx, dy = b.x - sx, b.y - gy
      local d = len(dx, dy)
      if d < .2 and b.z < GH then
        local nx, ny = dx/d, dy/d
        local vn = b.vx*nx + b.vy*ny
        if vn < 0 then
          b.vx, b.vy = (b.vx - 1.75*vn*nx), (b.vy - 1.75*vn*ny)
          b.x, b.y = sx + nx*.21, gy + ny*.21
          b.owner = nil
          ev(m, 'post')
        end
      end
    end
  end
  -- línea de gol
  for _, gy in ipairs{-HL, HL} do
    local s = sgn(gy)
    if abs(py) <= HL and abs(b.y) > HL and sgn(b.y) == s then
      local f = (gy - py)/(b.y - py)
      local cx = px + (b.x - px)*f
      local attackers = m.teams[1].a == s and m.teams[1] or m.teams[2]
      local defenders = attackers.opp
      if abs(cx) < GW - .11 and b.z < GH - .08 then
        goalScored(m, attackers)
        if b.owner then b.owner = nil end
        return
      elseif abs(cx) < GW + .1 and b.z >= GH - .08 and b.z < GH + .25 then
        b.y = gy - s*.12; b.vy = -b.vy*.5; b.vz = abs(b.vz)*.4 + 1
        ev(m, 'post')
        return
      else
        b.owner = nil
        m.phase, m.phaseT = 'out', 0
        if m.lastTeam == defenders then
          m.pending = {'corner', attackers, sgn(b.x + .001)*(HW - .5), s*(HL - .5)}
        else
          m.pending = {'goalkick', defenders, sgn(b.x + .001)*5.5, gy - s*5.5}
        end
        ev(m, 'whistle1')
        return
      end
    end
  end
  if abs(b.x) > HW + .12 then
    b.owner = nil
    m.phase, m.phaseT = 'out', 0
    local tm = (m.lastTeam or m.teams[1]).opp
    m.pending = {'throw', tm, sgn(b.x)*(HW - .1), clamp(b.y, -HL + 1, HL - 1)}
    ev(m, 'whistle1')
  end
end

function M.minute(m)
  local mm = floor(m.clock/m.halfLen*45) + 1 + (m.half - 1)*45
  return min(mm, m.half*45)
end

---------------------------------------------------------------- integración de jugadores
local function movePlayers(m, dt)
  for _, tm in ipairs(m.teams) do
    for _, p in ipairs(tm.players) do
      p.kcd = max(0, p.kcd - dt); p.stun = max(0, p.stun - dt); p.imm = max(0, p.imm - dt)
      p.saveCd = max(0, p.saveCd - dt); p.diveCd = max(0, p.diveCd - dt)
      if p.downT > 0 then
        p.downT = p.downT - dt
        p.vx, p.vy = p.vx*(1 - min(1, dt*8)), p.vy*(1 - min(1, dt*8))
      elseif p.slideT > 0 then
        p.slideT = p.slideT - dt
        local s = 3 + 8.5*(p.slideT/.6)
        p.vx, p.vy = p.slx*s, p.sly*s
        if p.slideT <= 0 then p.downT = .35 end
      elseif p.diveT > 0 then
        p.diveT = p.diveT - dt
        p.vx, p.vy = p.dvx*(.3 + p.diveT), p.dvy*(.3 + p.diveT)
        if p.diveT <= 0 then p.downT = .45 end
      else
        local frozen = m.phase == 'restart' and m.rs.ready and m.rs.taker == p
        if frozen then p.tvx, p.tvy = 0, 0 end
        local acc = (p.team.human and p.team.ctrlP == p) and 34 or 24
        local dvx, dvy = p.tvx - p.vx, p.tvy - p.vy
        local dl = len(dvx, dvy)
        local mx = acc*dt
        if dl > mx then dvx, dvy = dvx/dl*mx, dvy/dl*mx end
        p.vx, p.vy = p.vx + dvx, p.vy + dvy
        local sp = len(p.vx, p.vy)
        if sp > .7 and not frozen then
          local fx, fy = p.vx/sp, p.vy/sp
          local k = min(1, dt*12)
          p.dx, p.dy = norm(p.dx + (fx - p.dx)*k, p.dy + (fy - p.dy)*k)
        end
      end
      p.x, p.y = p.x + p.vx*dt, p.y + p.vy*dt
      p.x, p.y = clamp(p.x, -HW - 4, HW + 4), clamp(p.y, -HL - 3, HL + 3)
      p.anim = p.anim + len(p.vx, p.vy)*dt*1.55
    end
  end
  -- separación suave
  local all = m.all
  for i = 1, #all do
    local a = all[i]
    for j = i + 1, #all do
      local c = all[j]
      local dx, dy = c.x - a.x, c.y - a.y
      if abs(dx) < .9 and abs(dy) < .9 then
        local d = len(dx, dy)
        if d < .85 and d > .001 then
          local push = (.85 - d)*.5
          a.x, a.y = a.x - dx/d*push, a.y - dy/d*push
          c.x, c.y = c.x + dx/d*push, c.y + dy/d*push
        end
      end
    end
  end
end

local function moveBall(m, dt)
  local b = m.ball
  local o = b.owner
  if m.phase == 'restart' then
    if m.rs.ready then
      local p = m.rs.taker
      if m.rs.kind == 'throw' then b.x, b.y, b.z = p.x + p.dx*.1, p.y + p.dy*.1 + .02, 2.05
      elseif m.rs.kind == 'goalkick' then b.x, b.y, b.z = m.rs.x, m.rs.y, 0
      else b.x, b.y, b.z = m.rs.x, m.rs.y, 0 end
    else
      b.x, b.y, b.z = m.rs.x, m.rs.y, 0
    end
    b.vx, b.vy, b.vz = 0, 0, 0
    return
  end
  if o then
    if b.hold then
      b.x, b.y, b.z = o.x + o.dx*.45, o.y + o.dy*.45 + .02, 1.0
    else
      local tx, ty = o.x + o.dx*.72, o.y + o.dy*.72
      local k = min(1, dt*13)
      b.x, b.y, b.z = b.x + (tx - b.x)*k, b.y + (ty - b.y)*k, 0
    end
    b.vx, b.vy, b.vz = o.vx, o.vy, 0
    b.rot = b.rot + len(o.vx, o.vy)*dt*3
    local px, py = b.x, b.y
    boundaries(m, px - o.vx*dt, py - o.vy*dt)
    return
  end
  local n = 4
  local h = dt/n
  for _ = 1, n do
    local px, py = b.x, b.y
    ballPhys(b, h)
    boundaries(m, px, py)
  end
  b.rot = b.rot + len(b.vx, b.vy)*dt*3
  if b.bounce then b.bounce = false; ev(m, 'bounce') end
end

---------------------------------------------------------------- paso principal
function M.update(m, dt, inputs)
  m.time = m.time + dt
  m.phaseT = m.phaseT + dt
  m.events = m.events
  m.gkRush = m.gkRush or {}
  if not m.all then
    m.all = {}
    for _, tm in ipairs(m.teams) do for _, p in ipairs(tm.players) do m.all[#m.all+1] = p end end
  end
  if m.banner then m.banner.t = m.banner.t - dt; if m.banner.t <= 0 then m.banner = nil end end
  if m.after then m.after.t = m.after.t - dt; if m.after.t <= 0 then m.after = nil end end
  for _, tm in ipairs(m.teams) do if tm.passTo then tm.passT = tm.passT + dt; if tm.passT > 2.5 then tm.passTo = nil end end end

  local b = m.ball
  m.trajT = m.trajT - dt
  if m.trajT <= 0 then computeTraj(m); m.trajT = .1 end

  if m.phase == 'start' then
    m.phase = 'restart'
  end
  if m.phase == 'play' then
    m.clock = m.clock + dt
    if m.clock >= m.halfLen then
      if m.half == 1 then m.phase, m.phaseT = 'half', 0; ev(m, 'whistle2'); b.owner = nil
      else m.phase, m.phaseT = 'end', 0; ev(m, 'whistle3'); b.owner = nil end
    end
  elseif m.phase == 'restart' then
    local rs = m.rs
    rs.t = rs.t + dt
    local p = rs.taker
    if not rs.ready then
      local d = len(p.x - (rs.x - (rs.ix or 0)*.9), p.y - (rs.y - (rs.iy or p.team.a)*.9))
      if rs.t > 1.0 and (d < .8 or rs.t > 3) then
        rs.ready = true
        if rs.kind == 'throw' or rs.kind == 'goalkick' then b.hold = true end
        if rs.kind ~= 'kickoff' then p.x, p.y = rs.x - (rs.ix or 0)*.9, rs.y - (rs.iy or 0)*.9 end
        if rs.kind == 'kickoff' then ev(m, 'whistle1') end
        p.dx, p.dy = rs.ix or 0, rs.iy or p.team.a
        if rs.kind == 'kickoff' then
          local q = p.team.players[10]
          p.dx, p.dy = norm(q.x - p.x, q.y - p.y)
        end
      end
    else
      rs.wait = rs.wait + dt
      local human = rs.team.human and not p.gk
      if (not human and rs.wait > .7) or rs.wait > 7 then execRestart(m, 'cpu') end
    end
  elseif m.phase == 'out' then
    if m.phaseT > .9 then
      local pd = m.pending
      startRestart(m, pd[1], pd[2], pd[3], pd[4])
    end
  elseif m.phase == 'goal' then
    if m.phaseT > 3.2 then M.kickoff(m, m.scorer.opp.id, true) end
  elseif m.phase == 'half' then
    if m.phaseT > 3.5 then
      m.half, m.clock = 2, 0
      for _, tm in ipairs(m.teams) do tm.a = -tm.a end
      M.kickoff(m, 2, true)
    end
  end

  for i, tm in ipairs(m.teams) do
    if tm.human then humanUpdate(m, tm, inputs and inputs[tm.human] or {}, dt) end
  end
  for _, tm in ipairs(m.teams) do teamAI(m, tm, dt) end
  -- quien celebra un gol corre hacia el córner
  if m.phase == 'goal' and m.lastP and m.lastP.team == m.scorer and m.phaseT < 2.6 then
    local p = m.lastP
    moveTo(p, sgn(p.x + .01)*(HW - 2), oppGoalY(p.team) - p.team.a*2, 1)
  end
  movePlayers(m, dt)
  if m.phase == 'play' then
    slides(m)
    possession(m, dt)
  end
  moveBall(m, dt)

  -- cámara
  local cam = m.cam
  local tx, ty = b.x + b.vx*.22, b.y + b.vy*.3
  if b.owner then tx, ty = b.x + b.owner.vx*.35, b.y + b.owner.vy*.45 end
  local k = min(1, dt*3.2)
  cam.x = cam.x + (tx - cam.x)*k
  cam.y = cam.y + (ty - cam.y)*k
end

return M
