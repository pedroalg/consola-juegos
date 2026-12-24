-- Reglas, física e inteligencia de los enemigos. No depende de los gráficos: se puede simular sin pantalla.
local L = require 'level'
local TS, ROWS, GY, S, P, LH = L.TS, L.ROWS, L.GY, L.S, L.P, L.LH
local COLS, LW = L.COLS, L.LW
local map, lad = L.map, L.lad
local floor, abs, min, max, sqrt = math.floor, math.abs, math.min, math.max, math.sqrt
local rnd = love.math.random
local G = {st='title', ents={}, crates={}, parts={}, pops={}, cam={x=0,y=0,look=0}, VW=320, VH=180,
  score=0, lives=3, fish=0, got={}, cpi=1, lit={[1]=true}, tmr=0, frame=0, resume=false, shake=0, sel=1, stop=0}
local I = {}; G.I = I
G.sfx = function() end
G.save = function() end
local function sfx(n, x) G.sfx(n, x) end
local function clamp(v, a, b) return v < a and a or v > b and b or v end
local function sign(v) return v > 0 and 1 or v < 0 and -1 or 0 end
local function ov(a, b) return a.x < b.x+b.w and a.x+a.w > b.x and a.y < b.y+b.h and a.y+a.h > b.y end
local function tile(tx, ty)
  if tx < 0 or tx >= COLS then return S end
  if ty < 0 or ty >= ROWS then return 0 end
  return map[ty][tx]
end
G.tile = tile
local function isS(tx, ty) return tile(tx, ty) == S end
local function ladAt(px, py)
  local tx, ty = floor(px/TS), floor(py/TS)
  return ty >= 0 and ty < ROWS and lad[ty][tx] == true
end

---------------------------------------------------------------- partida
local newPlayer
function newPlayer(x, y)
  return {x=x, y=y, w=10, h=18, vx=0, vy=0, face=1, ground=false, climb=false, crouch=false, carry=nil, inv=60, hp=4, drop=0, idle=0,
    coy=0, buf=0, run=0, an='idle', at=0, act=0, cool=0, dash=true, wall=0, lock=0, step=0}
end
local HP = {dog=2, rat=1, fly=1}
local function spawnAll()
  G.ents, G.crates = {}, {}
  for i, s in ipairs(L.spawns) do
    if s.t == 'crate' then G.crates[#G.crates+1] = {x=s.x, y=s.y, w=14, h=14, vx=0, vy=0, st='rest', lift=0, rot=0}
    elseif s.t ~= 'cp' and not ((s.t == 'fish' or s.t == 'milk') and G.got[i]) then
      local e = {vx=0, vy=0, dir=rnd() < .5 and -1 or 1, stun=0, tm=60, show=0, an='idle', at=0, s='patrol', st=rnd(20, 90), see=0, hit=0}
      for k, v in pairs(s) do e[k] = v end
      e.t, e.hp, e.hx, e.hy = s.t, HP[s.t], s.x, s.y
      if s.t == 'dog' then
        e.kind = L.theme.dog or 'perro'
        if e.kind == 'guardia' then e.hp = 3 end
      elseif s.t == 'rat' then e.kind = L.theme.rat or 'rata'
      elseif s.t == 'fly' then e.kind = L.theme.fly or 'cuervo'; e.s = e.air and 'hover' or 'perch' end
      G.ents[#G.ents+1] = e
    end
  end
end
local function upCam(snap)
  local pl, cam, W, H = G.pl, G.cam, G.VW, G.VH
  local lk = snap and pl.face*30 or clamp(pl.face*26+pl.vx*13, -58, 58)
  cam.look = snap and lk or cam.look+(lk-cam.look)*.045
  local tx = clamp(pl.x+pl.w/2-W/2+cam.look, 0, LW-W)
  local dy = pl.crouch and I.down and pl.idle > 25 and 34 or (pl.climb and I.up) and -16 or 0
  local ty = clamp(pl.y+pl.h-H*.66+dy, 0, LH-H)
  if snap then cam.x, cam.y = tx, ty
  else
    cam.x = cam.x+(tx-cam.x)*.13
    -- en el aire la cámara sigue despacio; al pisar suelo se coloca
    local far = abs(ty-cam.y) > 46
    cam.y = cam.y+(ty-cam.y)*((pl.ground or pl.climb or far or pl.vy > 4) and .1 or .035)
  end
end
G.upCam = upCam
function G.respawn()
  local hp = 4
  spawnAll(); G.parts = {}
  local cp = L.cps[G.cpi]
  G.pl = newPlayer(cp.x*TS+4, (cp.y or GY)*TS-18); G.pl.hp = hp; G.fell = false; G.stop = 0; upCam(true)
end
G.onLevel = function() end; G.newPlayer = newPlayer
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
  b.y = b.y+dy; b.ground = false; b.hitY = false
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
    for tx = x0, x1 do if isS(tx, ty) then b.y = (ty+1)*TS; b.vy = 0; b.hitY = true; break end end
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
local function part(o) if #G.parts < 260 then G.parts[#G.parts+1] = o end end
local function burst(x, y, kind, n, k)
  k = k or 1
  for _ = 1, n do part{x=x, y=y, vx=(rnd()-.5)*3.4*k, vy=(-rnd()*3+.4)*k, l=30+rnd(0,19), m=49, kind=kind, r=rnd()*6, s=.7+rnd()*.8} end
end
local function dust(x, y, n, vx)
  for _ = 1, n do part{x=x+(rnd()-.5)*6, y=y, vx=(rnd()-.5)*1.3+(vx or 0), vy=-rnd()*.45, l=26+rnd(0,10), m=36, kind='dust', r=rnd()*6, s=.8+rnd()*1.1} end
end
G.burst, G.dust = burst, dust
local function pop(x, y, t) G.pops[#G.pops+1] = {x=x, y=y, t=t, l=55} end
local function quake(n) G.shake = max(G.shake, n) end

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
    if not o and boxHitsS(nx, ny, k.w, k.h) then
      nx = p.face > 0 and floor((nx+k.w)/TS)*TS-k.w or math.ceil(nx/TS)*TS
      local px = p.face > 0 and nx-p.w-1 or nx+k.w+1
      if boxHitsS(px, p.y, p.w, p.h) or hitsRest(px, p.y, p.w, p.h) then return end
      p.x = px
    end
    if boxHitsS(nx, ny, k.w, k.h) or hitsRest(nx, ny, k.w, k.h, k) then return end
    k.x, k.y, k.st, k.vx, k.vy = nx, ny, 'rest', 0, 0
    p.carry = nil; sfx('drop')
  else
    p.carry = nil; k.st = 'fly'; k.vx = p.face*3.8+p.vx*.4; k.vy = -2.2
    if I.up then k.vx = p.face*.5; k.vy = -6.8 end
    p.act, p.acts = 12, 'throw'; sfx('throw')
  end
end
-- ¿hay un borde al que agarrarse delante? Devuelve la casilla del borde
local function ledge(p, dir)
  local fx = dir > 0 and p.x+p.w+3 or p.x-3
  local tx = floor(fx/TS)
  for ty = floor((p.y-3)/TS), floor((p.y+7)/TS) do
    local t = tile(tx, ty)
    if ty > 1 and t ~= 0 and tile(tx, ty-1) == 0 and tile(tx, ty-2) ~= S and tile(tx-dir, ty) == 0 and tx > 0 and tx < COLS-1 then
      local top = ty*TS
      if p.y >= top-4 and p.y <= top+7 and not hitsRest(tx*TS, top-18, 16, 18) then return tx, ty end
    end
  end
end
-- las patas avanzan según la distancia recorrida (unidades por ciclo de 16 dibujos), para que no patinen
local CYC = {run=44, walk=24, crun=30, crawl=16}
local function anim(p, n)
  if p.an ~= n then if not (CYC[n] and CYC[p.an]) then p.at = 0 end p.an = n
  else p.at = p.at+1 end
  if CYC[n] then p.cyc = ((p.cyc or 0)+abs(p.vx)/CYC[n])%1 end
end
local function hurtbox(p) -- zona del golpe en curso
  if p.acts == 'swipe' and p.act <= 15 and p.act >= 7 then return {x=p.face > 0 and p.x+3 or p.x+p.w-3-23, y=p.y-6, w=23, h=p.h+4}, 1
  elseif p.acts == 'pounce' and p.act > 0 then return {x=p.x-4, y=p.y-2, w=p.w+8, h=p.h+2}, 1
  elseif p.acts == 'slide' and p.act > 0 then return {x=p.x-4, y=p.y, w=p.w+8, h=p.h}, 1 end
end
local function upPlayer()
  local p = G.pl
  if p.inv > 0 then p.inv = p.inv-1 end
  if p.cool > 0 then p.cool = p.cool-1 end
  if p.lock > 0 then p.lock = p.lock-1 end
  if p.act > 0 then p.act = p.act-1; if p.act == 0 then p.acts = nil end end
  p.idle = p.idle+1; p.buf = max(0, p.buf-1); p.coy = max(0, p.coy-1)
  local cx = p.x+p.w/2
  -- colgado de un borde / subiendo
  if p.hang then
    local h = p.hang
    if h.t then
      h.t = h.t+1; local k = h.t/14
      p.y = h.y0+(h.ty*TS-18-h.y0)*min(1, k*1.5); p.x = h.x0+(h.x1-h.x0)*clamp((k-.45)*1.9, 0, 1); anim(p, 'mantle')
      if h.t >= 14 then p.hang = nil; p.y = h.ty*TS-18; p.ground = true; p.vx = I[h.d > 0 and 'right' or 'left'] and h.d*1.1 or 0; p.vy = 0 end
      return
    end
    h.n = h.n+1; anim(p, 'hang')
    if I.jumpP or I.upP or (h.n > 5 and (I.up or I[h.d > 0 and 'right' or 'left'])) then
      h.t = 0; h.y0 = p.y; h.x0 = p.x; h.x1 = h.d > 0 and h.tx*TS+2 or (h.tx+1)*TS-12; sfx('climb')
    elseif I.downP or I[(h.d > 0 and 'left' or 'right')..'P'] then p.hang = nil; p.lock = 14; p.vy = .5 end
    return
  end
  if not p.climb and not p.carry and p.acts ~= 'pound' then
    if I.up and ladAt(cx, p.y+p.h-2) and p.lock == 0 then p.climb = true
    elseif I.down and p.ground and ladAt(cx, p.y+p.h+2) then p.climb = true; p.y = p.y+2 end
    if p.climb then setH(p, 18); p.crouch = false; p.x = floor(cx/TS)*TS+TS/2-p.w/2; p.vx, p.vy = 0, 0; p.act, p.acts = 0, nil; p.dash = true end
  end
  if p.climb then
    anim(p, 'climb'); p.idle = 0
    if I.jumpP then
      p.climb = false; p.vy = -3.8; p.vx = I.right and 1.8 or I.left and -1.8 or 0; p.lock = 8
      if p.vx ~= 0 then p.face = sign(p.vx) end
      sfx('jump')
    else
      p.vy = I.up and -1.5 or I.down and 1.7 or 0
      if p.vy == 0 then p.at = p.at-1 elseif G.frame%11 == 0 then sfx('rung') end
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
  if p.acts == 'hurt' or (p.lock > 0 and p.wj) then dir = 0 end
  if p.lock == 0 then p.wj = nil end
  local speed = abs(p.vx)
  if I.down and p.ground and not p.carry then
    if not p.crouch and I.downP and speed > 1.7 and p.cool == 0 then p.act, p.acts, p.cool = 22, 'slide', 34; p.vx = p.face*3.1; sfx('slide') end
    p.crouch = true
  elseif p.crouch then
    local ty = floor((p.y+p.h-19)/TS)
    if not isS(floor((p.x+1)/TS), ty) and not isS(floor((p.x+p.w-1)/TS), ty) then p.crouch = false end
  end
  setH(p, p.crouch and 12 or 18)
  -- con carrerilla se corre más
  if p.ground and dir ~= 0 and speed > 1.8 and dir == sign(p.vx) then p.run = min(p.run+1, 60) elseif dir == 0 or dir ~= sign(p.vx) then p.run = 0 end
  local mx = p.crouch and .8 or p.carry and 1.5 or 1.9+min(1, max(0, p.run-14)/30)*.3
  if p.acts == 'slide' then p.vx = p.vx*.965; if G.frame%3 == 0 then dust(cx-p.face*6, p.y+p.h, 1) end
  elseif p.acts == 'pounce' then p.vx = p.face*4.1; p.vy = min(p.vy, .4)
  else
    if dir ~= 0 then
      if p.ground and dir ~= p.face and speed > 1.3 then p.turn = 7; dust(cx, p.y+p.h, 3, p.vx*.4) end
      p.vx = p.vx+dir*(p.ground and (dir ~= sign(p.vx) and .42 or .3) or .22); p.face = dir
    else p.vx = p.vx*(p.ground and .7 or .96) end
    if abs(p.vx) > mx then p.vx = sign(p.vx)*max(mx, min(abs(p.vx), speed)-.10) end
    if p.acts == 'swipe' and p.ground then p.vx = p.vx*.93 end
  end
  if abs(p.vx) < .05 then p.vx = 0 end
  -- salto: con margen al borde y al caer
  if p.ground then p.coy = 6; p.dash = true end
  local jp = I.jumpP or (I.upP and not ladAt(cx, p.y+p.h-2))
  if jp then p.buf = 7 end
  local wdir = 0
  if p.ground and I.down and I.jumpP then
    if not p.carry and tile(floor(cx/TS), floor((p.y+p.h+1)/TS)) == P then p.drop = 10; p.crouch = false; setH(p, 18); p.buf = 0; p.coy = 0 end
  elseif p.buf > 0 and p.coy > 0 and (not p.crouch or p.acts == 'slide') then
    if p.acts == 'slide' then p.crouch = false; setH(p, 18) end
    p.vy = p.carry and -4.7 or -5.4; dust(cx, p.y+p.h, 5); sfx('jump'); p.buf, p.coy = 0, 0; p.jumping = true; p.act, p.acts = 0, nil
  end
  -- paredes: resbalar y saltar de una a otra
  p.wall = 0
  if not p.ground and not p.carry and p.acts ~= 'pound' then
    for _, d in ipairs{-1, 1} do
      local tx = floor((d > 0 and p.x+p.w+1.5 or p.x-1.5)/TS)
      if isS(tx, floor((p.y+3)/TS)) and isS(tx, floor((p.y+p.h-3)/TS)) then wdir = d end
    end
    if wdir ~= 0 then
      if p.buf > 0 and p.coy == 0 then
        p.vx, p.vy, p.face = -wdir*2.5, -5.1, -wdir; p.buf = 0; p.lock, p.wj = 9, true; p.jumping = true; p.dash = true; p.act, p.acts = 0, nil
        dust(cx+wdir*5, p.y+10, 6); sfx('jump')
      elseif p.vy > 0 and dir == wdir then p.wall = wdir; p.vy = min(p.vy, 1); p.face = wdir; if G.frame%5 == 0 then part{x=cx+wdir*6, y=p.y+4, vx=-wdir*.4, vy=-.2, l=20, m=20, kind='dust', r=0, s=.6} end end
    end
  end
  if not (I.jump or I.up) and p.vy < -2 and p.jumping then p.vy = -2 end
  if p.vy >= 0 then p.jumping = false end
  if p.acts == 'pound' then
    if p.act > 34 then p.vx, p.vy = 0, 0 else p.vy = 7 end
  elseif p.wall == 0 then p.vy = min(p.vy+((abs(p.vy) < .7 and (I.jump or I.up)) and .22 or .32), 6) end
  if p.drop > 0 then p.drop = p.drop-1 end
  local was, vy, ox = p.ground, p.vy, p.x
  moveBody(p, p.vx, p.vy, {drop=p.drop > 0, solids=restCrates()})
  if p.ground and not was then
    p.fallen = 0
    if p.acts == 'pound' then
      p.act, p.acts = 0, nil; p.land = 12; quake(9); sfx('slam'); dust(cx-6, p.y+p.h, 7, -1.2); dust(cx+6, p.y+p.h, 7, 1.2); G.slam = {x=cx, y=p.y+p.h, t=0}
      for _, e in ipairs(G.ents) do if (e.t == 'dog' or e.t == 'rat') and not e.dead and abs(e.x+e.w/2-cx) < 48 and abs(e.y+e.h-p.y-p.h) < 14 then G.hitEnemy(e, 1, sign(e.x+e.w/2-cx), 'pound') end end
    elseif vy > 2 then p.land = vy > 4.6 and 12 or 6; dust(cx, p.y+p.h, vy > 4 and 7 or 4); sfx('land') end
  end
  if p.hitX then p.vx = 0; p.run = 0 end
  if p.ground and abs(p.vx) > .2 then
    p.step = p.step+abs(p.vx)
    if p.step > 21 then p.step = 0; if not p.crouch then sfx('step'); if p.run > 20 then dust(cx-p.face*4, p.y+p.h, 1) end end end
  end
  if dir ~= 0 or not p.ground or p.acts then p.idle = 0 end
  -- agarrarse a un borde
  if not p.ground and not p.carry and p.vy > -1.2 and p.lock == 0 and p.drop == 0 and not p.crouch and p.acts ~= 'pound' and dir ~= 0 then
    local tx, ty = ledge(p, dir)
    if tx then
      p.hang = {tx=tx, ty=ty, d=dir, n=0}; p.face = dir; p.y = ty*TS+1; p.x = dir > 0 and tx*TS-p.w-.5 or (tx+1)*TS+.5
      p.vx, p.vy, p.act, p.acts, p.dash, p.wall = 0, 0, 0, nil, true, 0; sfx('grab'); return
    end
  end
  if I.actP then
    if p.carry then throwC(p)
    elseif p.ground then
      local near = false
      for _, e in ipairs(G.ents) do if (e.t == 'dog' or e.t == 'rat' or e.t == 'fly') and not e.dead and e.s ~= 'flee' and abs(e.x+e.w/2-cx) < 34 and abs(e.y+e.h/2-p.y-9) < 24 then near = true end end
      local k = not near and findC(p)
      if k and not p.crouch then p.carry = k; k.st = 'held'; k.fx, k.fy, k.ft = k.x, k.y, 1; p.act, p.acts = 12, 'pick'; sfx('pick')
      elseif not p.crouch and p.cool == 0 then p.act, p.acts, p.cool, p.hits = 17, 'swipe', 19, {}; p.vx = p.vx+p.face*.8; sfx('swipe') end
    elseif I.down and p.acts ~= 'pound' then p.act, p.acts, p.hits = 40, 'pound', {}; p.vy = 0; sfx('swipe')
    elseif p.dash and p.acts ~= 'pound' then
      p.dash = false; p.act, p.acts, p.hits = 13, 'pounce', {}; p.vy = -.6; if dir ~= 0 then p.face = dir end; sfx('dash'); dust(cx, p.y+12, 4, -p.face)
    end
  end
  if p.acts == 'slide' and not p.hits then p.hits = {} end
  if p.acts ~= 'slide' and p.acts ~= 'pounce' and p.acts ~= 'swipe' and p.acts ~= 'pound' then p.hits = nil end
  if p.carry then local k = p.carry; k.x = p.x+p.w/2-7; k.y = p.y-k.h+1 end
  -- golpes
  local hb, dmg = hurtbox(p)
  if hb and p.hits then
    for _, e in ipairs(G.ents) do
      if not p.hits[e] and not e.dead and (e.t == 'dog' or e.t == 'rat' or e.t == 'fly') and e.s ~= 'flee' and ov(hb, e) then
        p.hits[e] = true; G.hitEnemy(e, dmg, p.face, p.acts)
        if p.acts == 'pounce' then p.vy = -3.4; p.vx = -p.face*1; p.act, p.acts = 0, nil; p.dash = true; break end
      elseif e.t == 'pot' and not e.dead and ov(hb, e) then e.dead = true; burst(e.x+4, e.y+4, 'clay', 9); G.score = G.score+50; pop(e.x, e.y-6, '50'); sfx('pot') end
    end
  end
  -- animación
  p.land = max(0, (p.land or 0)-1); p.turn = max(0, (p.turn or 0)-1); speed = abs(p.vx)
  local a
  if p.acts == 'hurt' then a = 'hurt'
  elseif p.acts and p.acts ~= 'slide' and not (p.acts == 'pick' and speed > .6) then a = p.acts
  elseif p.acts == 'slide' then a = 'slide'
  elseif p.wall ~= 0 then a = 'wall'
  elseif not p.ground then a = p.carry and 'cair' or p.vy < .6 and 'jump' or 'fall'
  elseif p.crouch then a = speed > .2 and 'crawl' or 'crouch'
  elseif p.carry then a = speed > .2 and 'crun' or 'cidle'
  elseif p.turn > 0 then a = 'turn'
  elseif speed > 1.15 then a = 'run' elseif speed > .2 then a = 'walk'
  elseif p.land > 0 then a = 'land'
  elseif p.idle > 760 then a = 'sit' elseif p.idle > 260 and p.idle < 420 then a = 'look' else a = 'idle' end
  anim(p, a)
end
local function letGo(p) if p.carry then p.carry.st = 'fly'; p.carry.vx = 0; p.carry.vy = -1; p.carry = nil end end
local function die() G.st = 'dead'; G.tmr = 100; G.pl.vy = -5; sfx('die'); letGo(G.pl) end
local function hurt(fromX)
  local pl = G.pl
  if pl.inv > 0 or G.st ~= 'play' then return end
  pl.hp = pl.hp-1; pl.inv = 100; pl.vx = (pl.x+pl.w/2 < fromX and -1 or 1)*2.4; pl.vy = -3
  pl.climb, pl.crouch, pl.hang = false, false, nil; pl.act, pl.acts = 16, 'hurt'; setH(pl, 18); letGo(pl); quake(10); G.stop = 6; sfx('hurt')
  burst(pl.x+5, pl.y+8, 'tuft', 7)
  if pl.hp <= 0 then die() end
end
G.hurt = hurt

---------------------------------------------------------------- golpear a los enemigos
local function gone(e, pts, d)
  G.score = G.score+pts; pop(e.x+e.w/2, e.y-6, tostring(pts)); burst(e.x+e.w/2, e.y+4, 'star', 9)
  if e.t == 'dog' then e.s, e.st, e.dir, e.stun = 'flee', 150, d ~= 0 and d or -e.dir, 0; e.vy = -2; sfx('whine')
  else e.dead = true; e.vy = -3.2; e.vx = (d ~= 0 and d or e.dir)*1.4; sfx('squeak') end
end
function G.hitEnemy(e, dmg, d, how)
  local cx = e.x+e.w/2
  -- el perro guardián para los golpes de frente si no está atacando ni aturdido
  if e.kind == 'guardia' and how ~= 'crate' and how ~= 'pound' and e.stun <= 0 and e.s ~= 'lunge' and e.s ~= 'recover' and e.dir == -d and e.s ~= 'patrol' then
    burst(cx-d*8, e.y+4, 'spark', 7); sfx('clang'); G.pl.vx = -d*2.2; e.vx = d*.6; return false
  end
  if e.kind == 'escarabajo' and e.s == 'roll' and how ~= 'crate' then burst(cx, e.y+4, 'spark', 7); sfx('clang'); G.pl.vx = -d*2.4; return false end
  e.hp = e.hp-dmg; e.hit = 8; G.stop = how == 'swipe' and 4 or 5; quake(4)
  burst(cx, e.y+e.h/2, e.kind == 'cangrejo' and 'spark' or (e.t == 'fly' and 'feather' or 'tuft'), 8); burst(cx, e.y+e.h/2, 'flash', 1); sfx('hit')
  if e.hp <= 0 then gone(e, e.t == 'dog' and 200 or e.t == 'fly' and 150 or 100, d)
  else e.vx = d*2.6; e.vy = -2; e.s = 'patrol'; e.stun = how == 'pound' and 90 or 38; e.knock = 14; sfx('whine') end
  return true
end

---------------------------------------------------------------- cajas
local function filter(t, keep) local r = {} for _, v in ipairs(t) do if keep(v) then r[#r+1] = v end end return r end
local function upCrates()
  local pl = G.pl
  for i, k in ipairs(G.crates) do k.ord = i end
  table.sort(G.crates, function(a, b) if a.y ~= b.y then return a.y > b.y end return a.ord < b.ord end)
  for _, k in ipairs(G.crates) do
    if k.ft and k.ft > 0 then k.ft = k.ft-.12 end
    k.lift = k.lift+((k.st == 'held' and 12 or 0)-k.lift)*.3
    if k.st ~= 'held' then
      if k.st == 'fly' and k.vy > 0 and not pl.carry and not pl.climb and not pl.hang and pl.acts ~= 'hurt' and pl.inv < 60 and G.st == 'play' and ov(k, pl) and k.y < pl.y then
        pl.carry = k; k.st = 'held'; k.rot = 0; sfx('pick')
      else
        k.vy = min(k.vy+.3, 6)
        moveBody(k, k.vx, k.vy, {solids=filter(G.crates, function(q) return q ~= k and q.st == 'rest' and q.y > k.y end), topOnly=true})
        if k.hitX then k.vx = k.vx*-.3 end
        if k.ground then
          k.vx = k.vx*.6; k.rot = 0
          if k.st == 'fly' and abs(k.vx) < .3 then k.st = 'rest'; k.vx = 0; dust(k.x+7, k.y+14, 4); sfx('drop', k.x) end
        elseif k.st == 'fly' then k.rot = k.rot+k.vx*.05 end
        if k.st == 'fly' and (abs(k.vx) > .8 or k.vy > 1) then
          for _, e in ipairs(G.ents) do if not e.dead and e.s ~= 'flee' then
            if (e.t == 'dog' or e.t == 'rat' or e.t == 'fly') and ov(k, e) then
              G.hitEnemy(e, 3, sign(k.vx), 'crate'); k.vx = k.vx*-.3; k.vy = -1.5; break
            elseif e.t == 'nb' and e.show > 0 and ov(k, e) then e.dead = true; G.score = G.score+300; pop(e.x+7, e.y-6, '300'); sfx('hit'); k.vx = k.vx*-.3; break end
          end end
        end
        if k.y > LH+30 then k.dead = true end
      end
    end
  end
  G.crates = filter(G.crates, function(k) return not k.dead end)
end

---------------------------------------------------------------- inteligencia
-- ¿se ve al gato? línea recta sin muros; agachado y por la espalda cuesta más
local function los(x0, y0, x1, y1)
  local n = max(1, floor(max(abs(x1-x0), abs(y1-y0))/8))
  for i = 1, n-1 do if isS(floor((x0+(x1-x0)*i/n)/TS), floor((y0+(y1-y0)*i/n)/TS)) then return false end end
  return true
end
local function senses(e, range)
  local pl = G.pl
  if G.st ~= 'play' then return false end
  local ex, ey, px, py = e.x+e.w/2, e.y+3, pl.x+pl.w/2, pl.y+5
  local dx, dy = px-ex, py-ey
  local r = pl.crouch and range*.5 or range
  if abs(dx) < r and abs(dy) < 44 and sign(dx) == e.dir and los(ex, ey, px, py) then return true end
  -- oído: carreras y caídas cerca
  if abs(dx) < 46 and abs(dy) < 26 and not pl.crouch and (abs(pl.vx) > 1.5 or (pl.land or 0) > 5) and los(ex, ey, px, py) then return true end
  return false
end
local function say(e, m) e.mark = m; e.markT = 40 end
-- ¿qué hay delante? 'gap' con ancho, o suelo
local function ahead(e)
  local fx = e.dir > 0 and e.x+e.w+3 or e.x-3
  local tx, ty = floor(fx/TS), floor((e.y+e.h+2)/TS)
  if tile(tx, ty) ~= 0 then return 'floor' end
  for d = 1, 4 do if tile(tx, ty+d) ~= 0 then return 'drop', d end end
  for w = 1, 4 do for dy = 1, -1, -1 do if tile(tx+e.dir*w, ty+dy) ~= 0 and tile(tx+e.dir*w, ty+dy-1) ~= S then return 'gap', w end end end
  return 'void'
end
local function walkTo(e, sp, rc, brave) -- mueve con aceleración; devuelve false si no puede seguir
  local a = e.dir*sp
  if e.ground then e.vx = e.vx+clamp(a-e.vx, -.16, .16) end
  if e.ground then
    local k, w = ahead(e)
    if k == 'drop' and not brave then e.vx = 0 return false
    elseif k == 'gap' then if brave then e.vy = -3.6-w*.32; e.vx = e.dir*(2+w*.22); e.an2 = 'lunge'; sfx('effort', e.x) else e.vx = 0 return false end
    elseif k == 'void' then e.vx = 0 return false end
  end
  if e.hitX and e.ground then
    local fx = floor((e.dir > 0 and e.x+e.w+3 or e.x-3)/TS); local fy = floor((e.y+e.h-2)/TS)
    if brave and not isS(fx, fy-2) and not isS(floor((e.x+e.w/2)/TS), fy-2) then e.vy = isS(fx, fy-1) and -5 or -4; e.vx = e.dir*1.6 else return false end
  end
  return true
end
local AI = {}
function AI.dog(e, rc)
  local pl = G.pl
  local dx, dy = pl.x+pl.w/2-(e.x+e.w/2), pl.y+pl.h-(e.y+e.h)
  local jackal, guard = e.kind == 'chacal', e.kind == 'guardia'
  local top = jackal and 2.35 or guard and 1.75 or 2.05
  local sees = senses(e, jackal and 170 or 140)
  if sees then e.seen, e.lx = 0, pl.x+pl.w/2 else e.seen = (e.seen or 999)+1 end
  e.st = e.st-1
  local s = e.s
  if s == 'patrol' then
    if e.st <= 0 then e.mode = ({'walk', 'walk', 'sniff', 'idle'})[rnd(1, 4)]; e.st = rnd(70, 190); if rnd() < .3 then e.dir = -e.dir end end
    e.mode = e.mode or 'walk'
    if e.x < e.x1 then e.dir = 1 elseif e.x+e.w > e.x2 then e.dir = -1 end
    if e.mode == 'idle' then e.vx = e.vx*.8; e.an = 'idle' else if not walkTo(e, e.mode == 'sniff' and .38 or .7, rc) then e.dir = -e.dir end e.an = e.mode end
    if sees then e.s, e.st = 'alert', guard and 16 or 24; say(e, '!'); sfx('bark', e.x)
      for _, o in ipairs(G.ents) do if o ~= e and o.t == 'dog' and o.s == 'patrol' and not o.dead and abs(o.x-e.x) < 170 and abs(o.y-e.y) < 40 then o.s, o.st, o.lx = 'search', 170, pl.x; say(o, '?') end end
    end
  elseif s == 'alert' then
    e.vx = e.vx*.7; e.dir = dx ~= 0 and sign(dx) or e.dir; e.an = e.st > 10 and 'alert' or 'bark'
    if e.st <= 0 then e.s = 'chase' end
  elseif s == 'chase' then
    if e.seen > 70 then e.s, e.st = 'search', 190; say(e, '?') return end
    local tx = (e.lx or pl.x)-(e.x+e.w/2)
    if e.ground and abs(tx) > 6 then e.dir = sign(tx) end
    if abs(tx) <= 6 and e.seen > 5 then e.s, e.st = 'search', 150; say(e, '?') return end
    local ok = walkTo(e, top, rc, true); e.an = e.ground and 'run' or 'lunge'
    if not ok then e.an = 'bark'; if G.frame%34 == 0 then sfx('bark', e.x) end end
    if e.x < e.x1-190 or e.x+e.w > e.x2+190 then e.s, e.st = 'home', 400 end
    if e.ground and abs(dx) < (jackal and 62 or 50) and abs(dy) < 20 and sees and (e.cd or 0) <= 0 then e.s, e.st = 'warn', jackal and 15 or guard and 24 or 20; e.vx = 0; e.dir = sign(dx) ~= 0 and sign(dx) or e.dir; sfx('growl', e.x) end
    -- el gato está encima: salta a por él
    if e.ground and abs(dx) < 26 and dy < -20 and dy > -52 and (e.cd or 0) <= 0 then e.vy = -4.6; e.cd = 70; sfx('bark', e.x) end
  elseif s == 'warn' then
    e.vx = e.vx*.6; e.an = 'warn'
    if e.st <= 0 then
      if jackal and not e.feint and rnd() < .45 then e.feint = true; e.s, e.st = 'back', 16; e.vx = -e.dir*2.2; e.vy = -1.6
      else e.feint = nil; e.s, e.st = 'lunge', 60; e.vx = e.dir*(jackal and 3.7 or guard and 3 or 3.3); e.vy = -2.5; e.air = 0; sfx('lunge', e.x) end
    end
  elseif s == 'back' then e.an = 'lunge'; if e.st <= 0 then e.s, e.st = 'warn', 10 end
  elseif s == 'lunge' then
    e.an = 'lunge'; if e.ground and e.st < 56 then e.s, e.st = 'recover', guard and 34 or 26; dust(e.x+e.w/2, e.y+e.h, 5) end
    if e.st <= 0 then e.s, e.st = 'recover', 20 end
  elseif s == 'recover' then e.vx = e.vx*.86; e.an = 'idle'; if e.st <= 0 then e.s = 'chase'; e.cd = 40 end
  elseif s == 'search' then -- va a donde lo vio por última vez y olfatea
    if sees then e.s, e.st = 'alert', 12; say(e, '!') return end
    local tx = (e.lx or e.x)-(e.x+e.w/2)
    if abs(tx) > 14 and e.st > 100 then e.dir = sign(tx); e.an = 'walk'; if not walkTo(e, 1.2, rc) then e.st = 100 end
    else e.an = 'sniff'; if e.st%46 == 0 then e.dir = -e.dir end; if not walkTo(e, .3, rc) then e.dir = -e.dir end end
    if e.st <= 0 then e.s, e.st = 'home', 500 end
  elseif s == 'home' then
    if sees and e.x > e.x1-120 and e.x < e.x2+120 then e.s, e.st = 'alert', 12; say(e, '!') return end
    local c = (e.x1+e.x2)/2-e.x-e.w/2; e.dir = c > 0 and 1 or -1; e.an = 'walk'
    if (e.x > e.x1 and e.x+e.w < e.x2) or e.st <= 0 then e.s, e.st = 'patrol', 60; if e.x < e.x1 or e.x+e.w > e.x2 then e.x1, e.x2 = e.x-50, e.x+60 end
    elseif not walkTo(e, 1, rc, true) then e.st = min(e.st, 30) end
  elseif s == 'flee' then
    e.an = 'run'; e.vx = e.dir*2.9; if e.ground and ahead(e) ~= 'floor' then e.vy = -3.4 end
    if e.hitX then e.dir = -e.dir end
    e.fade = clamp(e.st/40, 0, 1); if e.st <= 0 then e.gone = true end
  end
  e.cd = max(0, (e.cd or 0)-1)
end
function AI.rat(e, rc)
  local pl = G.pl
  local dx, dy = pl.x+pl.w/2-(e.x+e.w/2), pl.y+pl.h-(e.y+e.h)
  local near = G.st == 'play' and abs(dx) < 78 and abs(dy) < 26 and los(e.x+e.w/2, e.y+2, pl.x+5, pl.y+8)
  e.st = e.st-1; e.cd = max(0, (e.cd or 0)-1)
  local s, kd = e.s, e.kind
  local function edge() if e.x < e.x1 then e.dir = 1 elseif e.x+e.w > e.x2 then e.dir = -1 end end
  if s == 'patrol' then
    if e.st <= 0 then e.mode = rnd() < .35 and 'idle' or 'run'; e.st = e.mode == 'idle' and rnd(30, 80) or rnd(50, 150); if rnd() < .35 then e.dir = -e.dir end end
    edge()
    if e.mode == 'idle' then e.vx = e.vx*.7; e.an = 'idle' else if not walkTo(e, kd == 'escarabajo' and .8 or 1.1, rc) then e.dir = -e.dir end e.an = 'run' end
    if near and e.cd == 0 then
      if kd == 'cangrejo' then e.s, e.st = 'guard', 70
      elseif kd == 'escarabajo' then e.s, e.st = 'warn', 28; e.dir = sign(dx) ~= 0 and sign(dx) or 1
      else -- la rata duda: si el gato la mira de cerca huye; si va de espaldas, muerde
        if pl.face == -sign(dx) and abs(dx) < 60 then e.s, e.st = 'scare', 70; e.dir = -sign(dx); say(e, '!'); sfx('squeak', e.x) else e.s, e.st = 'warn', 16; e.dir = sign(dx) ~= 0 and sign(dx) or 1 end
      end
    end
  elseif s == 'warn' then e.vx = e.vx*.6; e.an = 'warn'
    if e.st <= 0 then
      if kd == 'escarabajo' then e.s, e.st = 'roll', 130; sfx('roll', e.x) else e.s, e.st = 'hop', 50; e.vx = e.dir*2.5; e.vy = -3.1; sfx('squeak', e.x) end
    end
  elseif s == 'hop' then e.an = 'hop'; if e.ground and e.st < 46 then e.s, e.st = 'scare', 60; e.dir = -sign(dx) ~= 0 and -sign(dx) or e.dir end
  elseif s == 'scare' then
    e.an = 'run'; local ok = walkTo(e, 1.9, rc)
    if not ok or e.x < e.x1-20 or e.x+e.w > e.x2+20 then if near and abs(dx) < 34 then e.s, e.st = 'warn', 14; e.dir = sign(dx) ~= 0 and sign(dx) or 1 else e.dir = -e.dir; e.s, e.st, e.cd = 'patrol', 40, 50 end
    elseif e.st <= 0 then e.s, e.st, e.cd = 'patrol', 60, 60 end
  elseif s == 'guard' then -- cangrejo: pinzas en alto (no se le puede pisar) y embestida de lado
    e.an = 'warn'; e.vx = e.vx*.7
    if e.st == 24 then sfx('snip', e.x) end
    if e.st <= 0 then e.s, e.st = 'dash', 34; e.dir = sign(dx) ~= 0 and sign(dx) or 1; e.vx = e.dir*2.6 end
  elseif s == 'dash' then e.an = 'run'; if not walkTo(e, 2.7, rc) then e.st = 0 end if e.st <= 0 then e.s, e.st, e.cd = 'patrol', 50, 70 end
  elseif s == 'roll' then e.an = 'roll'
    if e.ground and ahead(e) ~= 'floor' and ahead(e) ~= 'drop' then e.dir = -e.dir end
    e.vx = e.dir*3
    if e.hitX then e.dir = -e.dir; e.stun = 70; e.vx = e.dir*1.2; e.vy = -2; e.s, e.st, e.cd = 'patrol', 40, 60; sfx('clang', e.x); quake(3) end
    if e.st <= 0 then e.s, e.st, e.cd = 'patrol', 60, 90 end
  end
end
local function upFly(e)
  local pl = G.pl
  if e.dead then e.vy = e.vy+.25; e.x, e.y = e.x+e.vx, e.y+e.vy; if e.y > LH+40 then e.gone = true end return end
  local cx, cy, px, py = e.x+6, e.y+5, pl.x+5, pl.y+6
  local dx, dy = px-cx, py-cy; e.st = e.st-1; e.ph = (e.ph or rnd()*6)+.05
  if e.stun > 0 then e.stun = e.stun-1; e.vy = min(e.vy+.2, 3); e.y = e.y+e.vy; return end
  local s = e.s
  if s == 'perch' or s == 'hover' then
    e.an = s == 'perch' and (e.roost and 'fly' or 'perch') or 'glide'; if dx ~= 0 and abs(dx) < 160 then e.dir = sign(dx) end
    if s == 'hover' or e.roost then e.x = e.hx+math.sin(e.ph*.5)*14; e.y = e.hy+math.sin(e.ph)*4 end
    if G.st == 'play' and abs(dx) < 118 and abs(dy) < 130 and not (pl.crouch and abs(dx) > 50) and (e.cd or 0) <= 0 then e.s, e.st = 'stalk', rnd(60, 110); say(e, '!'); sfx(e.kind == 'murcielago' and 'bat' or 'caw', e.x) end
  elseif s == 'stalk' then -- vuela en círculos por encima, esperando
    e.an = 'fly'; local tx, ty = px+math.sin(e.ph*.9)*54, py-58+math.sin(e.ph*1.7)*8
    if e.kind == 'murcielago' then ty = py-40+math.sin(e.ph*4)*12 end
    e.vx = e.vx+clamp((tx-cx)*.012, -.14, .14); e.vy = e.vy+clamp((ty-cy)*.014, -.14, .14); e.vx, e.vy = e.vx*.95, e.vy*.95
    if abs(e.vx) > .3 then e.dir = sign(e.vx) end
    if e.st <= 0 and abs(dx) < 90 and dy > 20 then e.s, e.st = 'warn', 20; e.dir = sign(dx) ~= 0 and sign(dx) or 1 end
    if abs(dx) > 260 or G.st ~= 'play' then e.s = 'back' end
  elseif s == 'warn' then e.an = 'warn'; e.vx, e.vy = e.vx*.8, -.35; e.dir = sign(dx) ~= 0 and sign(dx) or e.dir
    if e.st <= 0 then local d = max(1, sqrt(dx*dx+dy*dy)); local tt = d/3.6; local ax, ay = dx+pl.vx*tt*.7, dy+4; d = max(1, sqrt(ax*ax+ay*ay)); e.vx, e.vy = ax/d*3.6, ay/d*3.6; e.s, e.st = 'dive', floor(tt)+14; sfx(e.kind == 'murcielago' and 'bat' or 'caw', e.x) end
  elseif s == 'dive' then e.an = 'dive'; if e.vx ~= 0 then e.dir = sign(e.vx) end
    if e.st < 14 or isS(floor(cx/TS), floor((cy+8)/TS)) then e.vy = min(e.vy, 0)-.35; e.an = 'fly' end
    if e.st <= 0 then e.s, e.st = 'stalk', rnd(80, 150) end
  elseif s == 'back' then e.an = 'fly'; local bx, by = e.hx-e.x, e.hy-e.y; e.vx, e.vy = clamp(bx*.05, -1.6, 1.6), clamp(by*.05, -1.6, 1.6); if e.vx ~= 0 then e.dir = sign(e.vx) end
    if abs(bx) < 3 and abs(by) < 3 then e.s = e.air and 'hover' or 'perch'; e.x, e.y, e.vx, e.vy, e.cd = e.hx, e.hy, 0, 0, 60 end
  end
  e.cd = max(0, (e.cd or 0)-1)
  if s ~= 'perch' and s ~= 'hover' then e.x, e.y = e.x+e.vx, e.y+e.vy; if e.y < 4 then e.y = 4; e.vy = 0 end end
  if G.st == 'play' and ov(e, pl) and s ~= 'perch' then
    if pl.vy > .5 and pl.y+pl.h-pl.vy <= e.y+6 then G.hitEnemy(e, 1, 0, 'stomp'); pl.vy = (I.jump or I.up) and -5 or -4; pl.dash = true
    elseif s == 'dive' or s == 'stalk' then hurt(cx); if s == 'dive' then e.st = 13 end end
  end
end
local function upEnts()
  local pl, rc = G.pl, restCrates()
  for _, e in ipairs(G.ents) do
    e.at = (e.an == e.an0) and e.at+1 or 0; e.an0 = e.an; e.dist = (e.dist or 0)+abs(e.vx or 0)
    if e.hit > 0 then e.hit = e.hit-1 end
    if e.markT then e.markT = e.markT-1; if e.markT <= 0 then e.mark, e.markT = nil end end
    local close = abs(e.x-pl.x) < 460
    if (e.t == 'dog' or e.t == 'rat') and (close or e.dead) then
      if e.dead then
        e.vy = e.vy+.3; e.y = e.y+e.vy; e.x = e.x+e.vx; e.rot = (e.rot or 0)+e.vx*.12
        if e.y > LH+40 then e.gone = true end
      else
        if e.stun > 0 then e.stun = e.stun-1; e.an = 'stun'; if e.ground then e.vx = e.vx*.85 end
        else AI[e.t](e, rc) end
        e.vy = min(e.vy+.3, 6)
        moveBody(e, e.vx, e.vy, {solids=rc})
        if e.y > LH+20 then e.gone = true end
        if G.st == 'play' and e.s ~= 'flee' and not e.dead and ov(e, pl) then
          if pl.vy > .5 and pl.y+pl.h-pl.vy <= e.y+6 and pl.acts ~= 'pound' then
            if e.s == 'guard' then hurt(e.x+e.w/2)
            else
              if e.s == 'roll' then sfx('clang') elseif e.t == 'rat' then G.hitEnemy(e, 1, 0, 'stomp') else G.hitEnemy(e, 1, 0, 'stomp'); if e.hp > 0 then e.stun = 110; pop(e.x+10, e.y-6, '¡Zas!') end end
              pl.vy = (I.jump or I.up) and -5.2 or -4.2; pl.dash = true; pl.jumping = false; sfx('stomp')
            end
          elseif e.stun <= 0 then
            -- solo hace daño de verdad cuando ataca o al chocar de frente
            hurt(e.x+e.w/2); if e.t == 'dog' and e.s ~= 'patrol' then e.s, e.st = 'recover', 40 end
          end
        end
      end
    elseif e.t == 'fly' and (close or e.dead) then upFly(e)
    elseif e.t == 'nb' then
      if not e.dead then
        e.tm = e.tm-1
        if e.show > 0 then
          e.show = e.show-1; e.an = e.show > 62 and 'look' or e.show > 22 and 'aim' or e.show > 8 and 'throw' or 'angry'
          if e.show == 18 then -- apunta a donde va a estar el gato
            local fall = sqrt(2*max(20, pl.y-e.y)/.2); local vx = clamp((pl.x+5+pl.vx*fall*.75-(e.x+7))/fall, -1.5, 1.5)
            G.ents[#G.ents+1] = {t='pot', x=e.x+3, y=e.y+8, w=8, h=8, vx=vx, vy=-.6, rot=0, at=0, hit=0}; sfx('grunt', e.x)
          end
        elseif e.tm <= 0 then
          if abs(pl.x-e.x) < 120 and pl.y > e.y and G.st == 'play' then e.show = 84; e.tm = 150+rnd(0, 69); sfx('hey', e.x) else e.tm = 20 end
        end
      end
    elseif e.t == 'pot' then
      e.vy = min(e.vy+.2, 6); e.y = e.y+e.vy; e.x = e.x+(e.vx or 0); e.rot = e.rot+.09
      if isS(floor((e.x+4)/TS), floor((e.y+8)/TS)) then e.dead = true; burst(e.x+4, e.y+6, 'clay', 9); burst(e.x+4, e.y+4, 'leaf', 6); sfx('pot', e.x)
      elseif G.st == 'play' and ov(e, pl) then e.dead = true; burst(e.x+4, e.y+6, 'clay', 9); sfx('pot'); hurt(e.x+4)
      elseif e.y > LH+40 then e.dead = true end
    elseif e.t == 'fish' or e.t == 'milk' then
      if G.st == 'play' and ov(e, pl) then
        e.dead = true; G.got[e.id] = true
        if e.t == 'fish' then
          G.fish = G.fish+1; G.score = G.score+100; G.combo = (G.frame-(G.last or -99) < 70) and min((G.combo or 0)+1, 7) or 0; G.last = G.frame
          sfx('fish'); burst(e.x+6, e.y+4, 'spark', 8); pop(e.x+6, e.y-4, '100')
        else
          if pl.hp < 4 then pl.hp = pl.hp+1; pop(e.x+3, e.y-4, '+1 vida') else G.score = G.score+250; pop(e.x+3, e.y-4, '250') end
          sfx('milk')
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
local grav = {dust=-.006, spark=.1, flash=0, feather=.03, tuft=.06, leaf=.05}
local function upParts()
  for _, p in ipairs(G.parts) do
    p.vy = p.vy+(grav[p.kind] or .15); p.x = p.x+p.vx; p.y = p.y+p.vy; p.l = p.l-1; p.r = p.r+.15
    if p.kind == 'dust' or p.kind == 'feather' or p.kind == 'tuft' or p.kind == 'leaf' then p.vx, p.vy = p.vx*.94, p.vy*.94 end
    if p.kind == 'flash' then p.vx, p.vy = 0, 0; if p.l > 9 then p.l = 9 end end
  end
  G.parts = filter(G.parts, function(p) return p.l > 0 end)
  for _, p in ipairs(G.pops) do p.y = p.y-.5; p.l = p.l-1 end
  G.pops = filter(G.pops, function(p) return p.l > 0 end)
  if G.slam then G.slam.t = G.slam.t+1; if G.slam.t > 18 then G.slam = nil end end
end
local function checkCps()
  for i, cp in ipairs(L.cps) do
    if i > G.cpi and G.pl.x > cp.x*TS-8 and abs(G.pl.y+18-(cp.y or GY)*TS) < 90 or (i > G.cpi and G.pl.x > cp.x*TS+120) then
      G.cpi = i; G.lit[i] = true; sfx('cp'); pop(cp.x*TS+8, (cp.y or GY)*TS-70, 'Punto de control'); G.pl.hp = min(4, G.pl.hp+1); G.save()
    end
  end
end

---------------------------------------------------------------- un paso (60 por segundo)
function G.step()
  G.frame = G.frame+1
  if G.shake > 0 then G.shake = G.shake-1 end
  local pl = G.pl
  if G.st == 'title' then
    if I.leftP then G.sel = (G.sel-2)%L.COUNT+1; sfx('tick') end
    if I.rightP then G.sel = G.sel%L.COUNT+1; sfx('tick') end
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
  if G.stop > 0 then -- pausa de impacto: guarda las pulsaciones
    G.stop = G.stop-1; if I.jumpP then pl.buf = 9 end; if I.actP then G.actB = true end; return
  end
  if G.actB then I.actP = true; G.actB = nil end
  upPlayer(); upCrates(); upEnts(); upParts(); checkCps()
  if G.st == 'play' and pl.y > LH+10 then
    G.st = 'dead'; G.fell = true; G.tmr = 60; sfx(L.theme.pit == 'water' and 'splash' or 'die')
    if pl.carry then pl.carry.dead = true; pl.carry = nil end
  end
  upCam()
end
return G
