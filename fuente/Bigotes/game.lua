-- Reglas y física. Los números son los de la versión HTML: no dependen de los gráficos.
local L = require 'level'
local TS, ROWS, GY, S, P, LH = L.TS, L.ROWS, L.GY, L.S, L.P, L.LH
local COLS, LW = L.COLS, L.LW
local map, lad = L.map, L.lad
local floor, abs, min, max = math.floor, math.abs, math.min, math.max
local rnd = love.math.random
local G = {st='title', ents={}, crates={}, parts={}, pops={}, cam={x=0,y=0}, VW=320, VH=180,
  score=0, lives=3, fish=0, got={}, cpi=1, lit={[1]=true}, tmr=0, frame=0, resume=false, shake=0, sel=1}
local I = {}; G.I = I
G.sfx = function() end
G.save = function() end
local function sfx(n) G.sfx(n) end
local function clamp(v, a, b) return v < a and a or v > b and b or v end
local function sign(v) return v > 0 and 1 or v < 0 and -1 or 0 end
local function ov(a, b) return a.x < b.x+b.w and a.x+a.w > b.x and a.y < b.y+b.h and a.y+a.h > b.y end
local function tile(tx, ty)
  if tx < 0 or tx >= COLS then return S end
  if ty < 0 or ty >= ROWS then return 0 end
  return map[ty][tx]
end
local function isS(tx, ty) return tile(tx, ty) == S end
local function ladAt(px, py)
  local tx, ty = floor(px/TS), floor(py/TS)
  return ty >= 0 and ty < ROWS and lad[ty][tx] == true
end

---------------------------------------------------------------- partida
local function newPlayer(x, y)
  return {x=x, y=y, w=10, h=18, vx=0, vy=0, face=1, ground=false, climb=false, crouch=false,
    carry=nil, inv=60, anim=0, hp=4, drop=0, sq=0, idle=0}
end
local function spawnAll()
  G.ents, G.crates = {}, {}
  for i, s in ipairs(L.spawns) do
    if s.t == 'crate' then G.crates[#G.crates+1] = {x=s.x, y=s.y, w=14, h=14, vx=0, vy=0, st='rest', lift=0, rot=0}
    elseif s.t ~= 'cp' and not ((s.t == 'fish' or s.t == 'milk') and G.got[i]) then
      local e = {vx=0, vy=0, dir=-1, stun=0, anim=0, tm=60, show=0}
      for k, v in pairs(s) do e[k] = v end
      G.ents[#G.ents+1] = e
    end
  end
end
local function upCam(snap)
  local pl, cam, W, H = G.pl, G.cam, G.VW, G.VH
  local tx = clamp(pl.x+pl.w/2-W/2+pl.face*28, 0, LW-W)
  local ty = clamp(pl.y+pl.h/2-H*.58, 0, LH-H)
  if snap then cam.x, cam.y = tx, ty
  else cam.x = cam.x+(tx-cam.x)*.1; cam.y = cam.y+(ty-cam.y)*.12 end
end
G.upCam = upCam
function G.respawn()
  spawnAll(); G.parts = {}
  local cp = L.cps[G.cpi]
  G.pl = newPlayer(cp.x*TS+4, (cp.y or GY)*TS-18); G.fell = false; upCam(true)
end
G.onLevel = function() end
-- Carga el nivel n y deja a Bigotes en su primer punto de control
function G.loadLevel(n)
  L.load(n); COLS, LW = L.COLS, L.LW
  G.fish, G.got, G.cpi, G.lit = 0, {}, 1, {[1]=true}
  G.onLevel(); G.respawn()
end
function G.newGame(n)
  G.score, G.lives, G.resume = 0, 3, false
  G.loadLevel(n or 1); G.st = 'play'; G.save()
end

---------------------------------------------------------------- física
local function setH(p, h) if p.h ~= h then p.y = p.y+p.h-h; p.h = h end end
local function moveBody(b, dx, dy, o)
  local sol = o.solids or {}
  b.x = b.x+dx; b.hitX = false
  if dx ~= 0 then
    local tx = floor((dx > 0 and b.x+b.w-.01 or b.x)/TS)
    for ty = floor(b.y/TS), floor((b.y+b.h-.01)/TS) do
      if isS(tx, ty) then b.x = dx > 0 and tx*TS-b.w or (tx+1)*TS; b.hitX = true; break end
    end
    if not o.topOnly then for _, r in ipairs(sol) do
      if ov(b, r) then b.x = dx > 0 and r.x-b.w or r.x+r.w; b.hitX = true end
    end end
  end
  local pb, pt = b.y+b.h, b.y
  b.y = b.y+dy; b.ground = false
  local x0, x1 = floor((b.x+.01)/TS), floor((b.x+b.w-.01)/TS)
  if dy >= 0 then
    local ty = floor((b.y+b.h-.01)/TS)
    for tx = x0, x1 do
      local t = tile(tx, ty)
      if t == S or (t == P and not o.drop and pb <= ty*TS+.5 and not (o.climb and ladAt(b.x+b.w/2, ty*TS+1))) then
        b.y = ty*TS-b.h; b.vy = 0; b.ground = true; break
      end
    end
    for _, r in ipairs(sol) do if ov(b, r) and pb <= r.y+.5 then b.y = r.y-b.h; b.vy = 0; b.ground = true end end
  else
    local ty = floor(b.y/TS)
    for tx = x0, x1 do if isS(tx, ty) then b.y = (ty+1)*TS; b.vy = 0; break end end
    if not o.topOnly then for _, r in ipairs(sol) do
      if ov(b, r) and pt >= r.y+r.h-.5 then b.y = r.y+r.h; b.vy = 0 end
    end end
  end
end
local function restCrates()
  local t = {}
  for _, k in ipairs(G.crates) do if k.st == 'rest' then t[#t+1] = k end end
  return t
end
local function boxHitsS(x, y, w, h)
  for ty = floor(y/TS), floor((y+h-.01)/TS) do for tx = floor(x/TS), floor((x+w-.01)/TS) do
    if isS(tx, ty) then return true end
  end end
  return false
end

---------------------------------------------------------------- efectos
local function burst(x, y, kind, n)
  for _ = 1, n do G.parts[#G.parts+1] = {x=x, y=y, vx=(rnd()-.5)*3, vy=-rnd()*3, l=30+rnd(0,19), kind=kind, r=rnd()*6, s=.7+rnd()*.8} end
end
local function dust(x, y, n)
  for _ = 1, n do G.parts[#G.parts+1] = {x=x, y=y, vx=(rnd()-.5)*1.4, vy=-rnd()*.4, l=24, kind='dust', r=0, s=1+rnd()} end
end
local function pop(x, y, t) G.pops[#G.pops+1] = {x=x, y=y, t=t, l=55} end

---------------------------------------------------------------- Bigotes
local function findC(p)
  local fb, best = p.y+p.h, nil
  for _, k in ipairs(G.crates) do
    if k.st == 'rest' and abs(k.y+k.h-fb) <= 4 then
      local gap = p.face > 0 and k.x-(p.x+p.w) or p.x-(k.x+k.w)
      if gap > -5 and gap < 8 then best = k end
    end
  end
  return best
end
local function hitsRest(x, y, w, h, skip)
  for _, q in ipairs(G.crates) do
    if q ~= skip and q.st == 'rest' and ov({x=x,y=y,w=w,h=h}, q) then return q end
  end
end
local function throwC(p)
  local k = p.carry
  if I.down then
    local nx, ny = p.face > 0 and p.x+p.w+1 or p.x-k.w-1, p.y+p.h-k.h
    local o = hitsRest(nx, ny, k.w, k.h, k)
    if o then nx = o.x; ny = o.y-k.h end
    if not o and boxHitsS(nx, ny, k.w, k.h) then -- pegada a un muro: Bigotes retrocede
      nx = p.face > 0 and floor((nx+k.w)/TS)*TS-k.w or math.ceil(nx/TS)*TS
      local px = p.face > 0 and nx-p.w-1 or nx+k.w+1
      if boxHitsS(px, p.y, p.w, p.h) or hitsRest(px, p.y, p.w, p.h) then return end
      p.x = px
    end
    if boxHitsS(nx, ny, k.w, k.h) or hitsRest(nx, ny, k.w, k.h, k) then return end
    k.x, k.y, k.st, k.vx, k.vy = nx, ny, 'rest', 0, 0
    p.carry = nil; sfx('drop')
  else
    p.carry = nil; k.st = 'fly'; k.vx = p.face*3.6+p.vx*.4; k.vy = -2.2
    if I.up then k.vx = p.face*.5; k.vy = -6.8 end
    sfx('throw')
  end
end
local function upPlayer()
  local p = G.pl
  if p.inv > 0 then p.inv = p.inv-1 end
  p.sq = p.sq*.82; p.idle = p.idle+1
  local cx = p.x+p.w/2
  if not p.climb and not p.carry then
    if I.up and ladAt(cx, p.y+p.h-2) then p.climb = true
    elseif I.down and p.ground and ladAt(cx, p.y+p.h+2) then p.climb = true; p.y = p.y+2 end
    if p.climb then setH(p, 18); p.crouch = false; p.x = floor(cx/TS)*TS+TS/2-p.w/2; p.vx, p.vy = 0, 0 end
  end
  if p.climb then
    if I.jumpP then
      p.climb = false; p.vy = -3.8; p.vx = I.right and 1.6 or I.left and -1.6 or 0
      if p.vx ~= 0 then p.face = sign(p.vx) end
      sfx('jump')
    else
      p.vy = I.up and -1.3 or I.down and 1.3 or 0
      if p.vy ~= 0 then p.anim = p.anim+.12 end
      local v = p.vy
      moveBody(p, 0, v, {climb=true}); cx = p.x+p.w/2
      if p.vy < 0 and not ladAt(cx, p.y+p.h-1) then
        p.y = (floor((p.y+p.h)/TS)+1)*TS-p.h; p.climb = false; p.vy = 0
      elseif p.vy > 0 and p.ground then p.climb = false
      elseif not ladAt(cx, p.y+p.h-1) and not ladAt(cx, p.y+1) then p.climb = false end
      return
    end
  end
  local dir = (I.right and 1 or 0)-(I.left and 1 or 0)
  if I.down and p.ground and not p.carry then p.crouch = true
  elseif p.crouch then
    local ty = floor((p.y+p.h-19)/TS)
    if not isS(floor((p.x+1)/TS), ty) and not isS(floor((p.x+p.w-1)/TS), ty) then p.crouch = false end
  end
  setH(p, p.crouch and 12 or 18)
  local mx = p.crouch and .8 or p.carry and 1.5 or 1.9
  if dir ~= 0 then p.vx = p.vx+dir*(p.ground and .3 or .22); p.face = dir
  else p.vx = p.vx*(p.ground and .7 or .96) end
  p.vx = clamp(p.vx, -mx, mx)
  if abs(p.vx) < .05 then p.vx = 0 end
  local jp = I.jumpP or (I.upP and not ladAt(cx, p.y+p.h-2))
  if p.ground and I.down and I.jumpP then
    if not p.carry and tile(floor(cx/TS), floor((p.y+p.h+1)/TS)) == P then p.drop = 10; p.crouch = false; setH(p, 18) end
  elseif jp and p.ground and not p.crouch then
    p.vy = p.carry and -4.7 or -5.4; p.sq = -.22; dust(cx, p.y+p.h, 4); sfx('jump')
  end
  if not (I.jump or I.up) and p.vy < -2 then p.vy = -2 end
  p.vy = min(p.vy+.32, 6)
  if p.drop > 0 then p.drop = p.drop-1 end
  local was, vy = p.ground, p.vy
  moveBody(p, p.vx, p.vy, {drop=p.drop > 0, solids=restCrates()})
  if p.ground and not was and vy > 2 then p.sq = min(.3, vy*.05); dust(cx, p.y+p.h, 5) end
  if p.hitX then p.vx = 0 end
  if p.ground and abs(p.vx) > .2 then p.anim = p.anim+abs(p.vx)*.12 end
  if dir ~= 0 or not p.ground then p.idle = 0 end
  if I.actP then
    if p.carry then throwC(p) else
      local k = findC(p)
      if k then p.carry = k; k.st = 'held'; k.fx, k.fy, k.ft = k.x, k.y, 1; sfx('pick') end
    end
  end
  if p.carry then local k = p.carry; k.x = p.x+p.w/2-7; k.y = p.y-k.h+3 end
end
local function letGo(p) if p.carry then p.carry.st = 'rest'; p.carry = nil end end
local function die() G.st = 'dead'; G.tmr = 100; G.pl.vy = -5; sfx('die'); letGo(G.pl) end
local function hurt(fromX)
  local pl = G.pl
  if pl.inv > 0 or G.st ~= 'play' then return end
  pl.hp = pl.hp-1; pl.inv = 100; pl.vx = (pl.x+pl.w/2 < fromX and -1 or 1)*2.4; pl.vy = -3
  pl.climb, pl.crouch = false, false; setH(pl, 18); letGo(pl); G.shake = 10; sfx('hurt')
  if pl.hp <= 0 then die() end
end

---------------------------------------------------------------- cajas y enemigos
local function kill(e, pts)
  e.dead = true; e.vy = -3; e.vx = e.dir*.6; G.score = G.score+pts
  pop(e.x+e.w/2, e.y-6, tostring(pts)); sfx('kill'); burst(e.x+e.w/2, e.y+4, 'star', 8)
end
local function filter(t, keep) local r = {} for _, v in ipairs(t) do if keep(v) then r[#r+1] = v end end return r end
local function upCrates()
  local pl = G.pl
  for i, k in ipairs(G.crates) do k.ord = i end
  table.sort(G.crates, function(a, b) if a.y ~= b.y then return a.y > b.y end return a.ord < b.ord end)
  for _, k in ipairs(G.crates) do
    if k.ft and k.ft > 0 then k.ft = k.ft-.12 end
    k.lift = k.lift+((k.st == 'held' and 10 or 0)-k.lift)*.3
    if k.st ~= 'held' then
      if k.st == 'fly' and k.vy > 0 and not pl.carry and not pl.climb and G.st == 'play' and ov(k, pl) and k.y < pl.y then
        pl.carry = k; k.st = 'held'; k.rot = 0; sfx('pick')
      else
        k.vy = min(k.vy+.3, 6)
        moveBody(k, k.vx, k.vy, {solids=filter(G.crates, function(q) return q ~= k and q.st == 'rest' and q.y > k.y end), topOnly=true})
        if k.hitX then k.vx = k.vx*-.3 end
        if k.ground then
          k.vx = k.vx*.6; k.rot = 0
          if k.st == 'fly' and abs(k.vx) < .3 then k.st = 'rest'; k.vx = 0; dust(k.x+7, k.y+14, 4); sfx('drop') end
        elseif k.st == 'fly' then k.rot = k.rot+k.vx*.05 end
        if k.st == 'fly' and (abs(k.vx) > .8 or k.vy > 1) then
          for _, e in ipairs(G.ents) do if not e.dead then
            if (e.t == 'dog' or e.t == 'rat') and ov(k, e) then
              kill(e, e.t == 'dog' and 200 or 100); k.vx = k.vx*-.3; k.vy = -1.5; break
            elseif e.t == 'nb' and e.show > 0 and ov(k, e) then kill(e, 300); k.vx = k.vx*-.3; break end
          end end
        end
        if k.y > LH+30 then k.dead = true end
      end
    end
  end
  G.crates = filter(G.crates, function(k) return not k.dead end)
end
local function upEnts()
  local pl, rc = G.pl, restCrates()
  for _, e in ipairs(G.ents) do
    if e.t == 'dog' or e.t == 'rat' then
      if e.dead then
        e.vy = e.vy+.3; e.y = e.y+e.vy; e.x = e.x+e.vx
        if e.y > LH+40 then e.gone = true end
      else
        local chase = false
        if e.stun > 0 then e.stun = e.stun-1; e.vx = 0
        else
          if e.t == 'dog' and G.st == 'play' then
            local dx = pl.x+pl.w/2-(e.x+e.w/2)
            if abs(dx) < 100 and abs(pl.y+pl.h-(e.y+e.h)) < 24 then
              chase = true; if dx ~= 0 then e.dir = sign(dx) end
            end
          end
          if chase and not e.chasing then sfx('bark') end
          e.chasing = chase
          if not chase then if e.x < e.x1 then e.dir = 1 end if e.x+e.w > e.x2 then e.dir = -1 end end
          e.vx = e.dir*(chase and 1.6 or e.t == 'dog' and .7 or 1.1)
        end
        e.vy = min(e.vy+.3, 6)
        moveBody(e, e.vx, e.vy, {solids=rc})
        if e.hitX and not chase then e.dir = -e.dir end
        if e.ground and e.vx ~= 0 then
          local fx = e.dir > 0 and e.x+e.w+1 or e.x-1
          if tile(floor(fx/TS), floor((e.y+e.h+2)/TS)) == 0 then
            e.x = e.x-e.vx; if not chase then e.dir = -e.dir end
          end
        end
        e.anim = e.anim+abs(e.vx)*.15
        if G.st == 'play' and ov(e, pl) then
          if pl.vy > .5 and pl.y+pl.h-pl.vy <= e.y+5 then
            if e.t == 'rat' then kill(e, 100) else e.stun = 180; pop(e.x+10, e.y-6, '¡Zas!') end
            pl.vy = -4.2; pl.sq = -.2; sfx('stomp')
          elseif e.stun <= 0 then hurt(e.x+e.w/2) end
        end
      end
    elseif e.t == 'nb' then
      if not e.dead then
        e.tm = e.tm-1
        if e.show > 0 then
          e.show = e.show-1
          if e.show == 18 then G.ents[#G.ents+1] = {t='pot', x=e.x+3, y=e.y+4, w=8, h=8, vy=0, rot=0} end
        elseif e.tm <= 0 then
          if abs(pl.x-e.x) < 120 and pl.y > e.y and G.st == 'play' then e.show = 40; e.tm = 110+(G.fixed and 35 or rnd(0, 69)) else e.tm = 20 end
        end
      end
    elseif e.t == 'pot' then
      e.vy = min(e.vy+.22, 6); e.y = e.y+e.vy; e.rot = e.rot+.06
      if isS(floor((e.x+4)/TS), floor((e.y+8)/TS)) then e.dead = true; burst(e.x+4, e.y+6, 'clay', 9); sfx('drop')
      elseif G.st == 'play' and ov(e, pl) then e.dead = true; burst(e.x+4, e.y+6, 'clay', 9); hurt(e.x+4)
      elseif e.y > LH+40 then e.dead = true end
    elseif e.t == 'fish' or e.t == 'milk' then
      if G.st == 'play' and ov(e, pl) then
        e.dead = true; G.got[e.id] = true
        if e.t == 'fish' then
          G.fish = G.fish+1; G.score = G.score+100; sfx('fish'); burst(e.x+6, e.y+4, 'spark', 8); pop(e.x+6, e.y-4, '100')
        else
          if pl.hp < 4 then pl.hp = pl.hp+1; pop(e.x+3, e.y-4, '+1 vida') else G.score = G.score+250; pop(e.x+3, e.y-4, '250') end
          sfx('pick')
        end
      end
    elseif e.t == 'goal' then
      if G.st == 'play' and ov(e, pl) then
        G.tmr = 60; sfx('win'); burst(e.x+6, e.y, 'star', 24)
        G.bonus = 1000+(G.fish == L.fishTotal and 2000 or 0); G.score = G.score+G.bonus
        if L.final then G.st = 'win'; G.score = G.score+G.lives*500; G.save(true)
        else G.st = 'clear'; G.save(false, L.n+1) end
      end
    end
  end
  G.ents = filter(G.ents, function(e) return not (e.gone or (e.dead and (e.t == 'pot' or e.t == 'fish' or e.t == 'milk'))) end)
end
local function upParts()
  for _, p in ipairs(G.parts) do
    p.vy = p.vy+(p.kind == 'dust' and -.005 or .15); p.x = p.x+p.vx; p.y = p.y+p.vy; p.l = p.l-1; p.r = p.r+.15
  end
  G.parts = filter(G.parts, function(p) return p.l > 0 end)
  for _, p in ipairs(G.pops) do p.y = p.y-.5; p.l = p.l-1 end
  G.pops = filter(G.pops, function(p) return p.l > 0 end)
end
local function checkCps()
  for i, cp in ipairs(L.cps) do
    if i > G.cpi and G.pl.x > cp.x*TS-8 then
      G.cpi = i; G.lit[i] = true; sfx('cp'); pop(cp.x*TS+8, (cp.y or GY)*TS-70, 'Punto de control'); G.save()
    end
  end
end

---------------------------------------------------------------- un paso (60 por segundo)
function G.step()
  G.frame = G.frame+1
  if G.shake > 0 then G.shake = G.shake-1 end
  local pl = G.pl
  if G.st == 'title' then
    if I.leftP then G.sel = (G.sel-2)%L.COUNT+1 end
    if I.rightP then G.sel = G.sel%L.COUNT+1 end
    if I.startP or I.jumpP then
      if G.resume and G.sel == L.n then G.st = 'play'; G.resume = false else G.st = 'load'; G.next = G.sel; G.fresh = true end
    end
    return
  elseif G.st == 'load' then return
  elseif G.st == 'clear' then
    if G.tmr > 0 then G.tmr = G.tmr-1 elseif I.startP or I.jumpP then G.st = 'load'; G.next = L.n+1; G.fresh = false end
    upParts(); return
  elseif G.st == 'pause' then
    if I.pauseP or I.startP then G.st = 'play' end
    return
  elseif G.st == 'over' or G.st == 'win' then
    if G.tmr > 0 then G.tmr = G.tmr-1 elseif I.startP or I.jumpP then G.next = G.st == 'win' and 1 or L.n; G.st = 'load'; G.fresh = true return end
    upParts(); return
  elseif G.st == 'dead' then
    if not G.fell then pl.vy = pl.vy+.25; pl.y = pl.y+pl.vy end
    upEnts(); upCrates(); upParts(); G.tmr = G.tmr-1
    if G.tmr <= 0 then
      G.lives = G.lives-1
      if G.lives <= 0 then G.st = 'over'; G.tmr = 40; G.save(true) else G.respawn(); G.st = 'play' end
    end
    return
  end
  if I.pauseP then G.st = 'pause' return end
  upPlayer(); upCrates(); upEnts(); upParts(); checkCps()
  if G.st == 'play' and pl.y > LH+10 then
    G.st = 'dead'; G.fell = true; G.tmr = 60; sfx('die')
    if pl.carry then pl.carry.dead = true; pl.carry = nil end
  end
  upCam()
end
return G
