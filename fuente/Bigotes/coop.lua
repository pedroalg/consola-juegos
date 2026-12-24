-- Cooperativo entre dos consolas (consola.red). La anfitriona es Bigotes y calcula enemigos, cajas y objetos;
-- la invitada es Nube. Cada consola mueve su propio gato, así que responde al instante.
-- Rápido (30/s, puede perderse): 'e' estado de la anfitriona, 'j' gato de la invitada. Seguro: 'v' lista de sucesos.
local ok, red = pcall(require, 'consola.red')
if not ok then red = nil end
local L, G = require 'level', require 'game'
local C = {red=red}
local floor, abs, max, min = math.floor, math.abs, math.max, math.min
local out, mute, ses, wait, seq, last = {}, false, nil, 0, 0, -1
local function r(v) return floor((v or 0)+.5) end
local function n(v, d) v = tonumber(v); if not v or v ~= v or abs(v) > 1e6 then return d or 0 end return v end
local SKIP = {step=true, rung=true, tick=true}
function G.emit(...)
  if not G.co or mute or #out > 60 then return end
  local e = {...}; if e[1] == 's' and SKIP[e[2]] then return end
  for i = 1, #e do if type(e[i]) == 'number' and e[1] ~= 'c' then e[i] = r(e[i]) end end
  out[#out+1] = e
end
local ACT = {'swipe', 'pounce', 'slide', 'pound', 'throw', 'pick', 'hurt'}; local ACTN = {}; for i, a in ipairs(ACT) do ACTN[a] = i end
local function bit(f, b) return floor(f/b)%2 == 1 end
local function packP(p)
  local f = (p.ground and 1 or 0)+(p.down and 2 or 0)+(p.out and 4 or 0)+(p.won and 8 or 0)+(p.crouch and 16 or 0)+(p.I.jump and 32 or 0)+(p.I.up and 64 or 0)+(p.climb and 128 or 0)
  return {r(p.x*4), r(p.y*4), r(p.vx*20), r(p.vy*20), p.face, p.an, min(9999, r(p.at)), r((p.cyc or 0)*99), p.hp, r(min(p.inv, 120)), f, p.act, ACTN[p.acts] or 0, p.actN or 0, p.carry and p.carry.id or 0, p.h, r(p.sx), r(p.sy), r(p.rev)}
end
local ANIMS = {}
for a in ('idle look run walk crun cidle cair jump fall land turn climb crouch crawl slide hang mantle wall swipe pounce pound hurt throw pick win sit down'):gmatch('%a+') do ANIMS[a] = true end
local function applyP(p, t)
  if type(t) ~= 'table' or not p then return end
  p.tx, p.ty, p.nvx, p.nvy, p.age = n(t[1])/4, n(t[2])/4, n(t[3])/20, n(t[4])/20, 0
  p.face = n(t[5]) < 0 and -1 or 1; local an = ANIMS[t[6]] and t[6] or 'idle'; if an ~= p.an then p.an = an; p.at = n(t[7]) end
  p.cyc = max(0, min(99, n(t[8])))/99.01; p.hp = max(0, min(4, n(t[9]))); p.inv = max(p.inv, n(t[10]))
  local f = n(t[11]); p.ground, p.down, p.won, p.crouch, p.climb = bit(f, 1), bit(f, 2), p.won or bit(f, 8), bit(f, 16), bit(f, 128); p.out = bit(f, 4) and 9 or nil
  p.I.jump, p.I.up = bit(f, 32), bit(f, 64)
  local a, k = ACT[n(t[13])], n(t[14]); if a and (k ~= p.actN) then p.acts, p.act, p.actN, p.hits = a, n(t[12]), k, {} elseif a then p.acts = a; p.act = max(p.act, 1) elseif p.act <= 0 then p.acts = nil end
  p.h = n(t[16], 18) == 12 and 12 or 18; p.sx, p.sy = n(t[17]), n(t[18]); if G.role == 'guest' then G.pl.rev = n(t[20]) p.rev = n(t[19]) end
end
local KIND = {dog=true, rat=true, fly=true, boss=true, pot=true, nb=true, ember=true}
local DYN = {ember=true, milk=true}
local function state()
  seq = seq+1; local me, q = G.pl, G.mate()
  local t = {t='e', s=seq, st=G.st, m=G.tmr, f=G.fish, sc=G.score, l=G.lives, w=G.run.seen and 1 or 0, p=packP(me), n={}, c={}}
  t.p[20] = q and r(q.rev) or 0
  if G.arena then t.a = {r(G.arena[1]), r(G.arena[2])} end
  if G.st == 'play' or G.st == 'dead' then
    local l = {}
    for _, e in ipairs(G.ents) do if KIND[e.t] or (DYN[e.t] and e.id > 1000) then local d = q and min(abs(e.x-(q.tx or q.x)), 9999) or 0; if d < 420 and (e.t ~= 'nb' or e.show > 0 or e.dead) then l[#l+1] = {d, e} end end end
    table.sort(l, function(a, b) return a[1] < b[1] end)
    for i = 1, min(#l, 13) do local e = l[i][2]
      local f = (e.dead and 1 or 0)+(e.s == 'flee' and 2 or 0)+((e.stun or 0) > 0 and 4 or 0)+((e.s == 'warn' or e.s == 'guard' or e.s == 'crouch') and 8 or 0)+(e.s == 'perch' and 16 or 0)+((e.dir or 1) > 0 and 32 or 0)+(e.mark == '!' and 64 or 0)+(e.mark == '?' and 128 or 0)+(e.ground and 256 or 0)
      local o = {e.id, r(e.x*2), r(e.y*2), f, e.an or 'idle', e.hit or 0, e.t == 'nb' and e.show or e.t == 'boss' and e.hp or e.fade and r(e.fade*9) or 0}
      if e.id > 1000 then o[8] = e.t; o[9] = e.kind end
      t.n[i] = o
    end
    for _, k in ipairs(G.crates) do if q and abs(k.x-q.x) < 420 and #t.c < 8 then t.c[#t.c+1] = {k.id, r(k.x*2), r(k.y*2), k.st == 'rest' and 0 or k.st == 'fly' and 1 or 2, r(k.rot*20), k.by and k.by.who or 0} end end
  end
  return t
end
local function byId(l, id) for _, e in ipairs(l) do if e.id == id then return e end end end
local ST = {play=true, pause=true, clear=true, dead=true, over=true, win=true, title=true, load=true, story=true}
local function applyState(t)
  local s = n(t.s); if s <= last and last-s < 5000 then return end; last = s
  if not C.ready then if t.st == 'title' then G.st = 'title' end return end
  if ST[t.st] then if t.st ~= G.st then G.st = t.st; if t.st == 'play' then G.story = nil end end end
  G.tmr = n(t.m); G.fish, G.score, G.lives = n(t.f), n(t.sc), n(t.l); G.arena = type(t.a) == 'table' and {n(t.a[1]), n(t.a[2])} or nil
  applyP(G.mate(), t.p)
  if type(t.n) == 'table' then for _, o in ipairs(t.n) do if type(o) == 'table' then
    local id = n(o[1]); local e = byId(G.ents, id)
    if not e and id > 1000 and (KIND[o[8]] or DYN[o[8]]) then local b = o[8] == 'boss'; e = {id=id, t=o[8], kind=type(o[9]) == 'string' and o[9] or nil, x=n(o[2])/2, y=n(o[3])/2, w=o[8] == 'dog' and 20 or o[8] == 'pot' and 8 or 12, h=o[8] == 'dog' and 15 or o[8] == 'pot' and 8 or 12, vx=0, vy=0, dir=1, stun=0, at=0, hit=0, show=0, an='idle', rot=0, hp=1}; G.ents[#G.ents+1] = e end
    if e and e.t ~= 'fish' then
      local f = n(o[4]); e.tx, e.ty = n(o[2])/2, n(o[3])/2; if abs(e.tx-e.x)+abs(e.ty-e.y) > 90 then e.x, e.y = e.tx, e.ty end
      if bit(f, 1) and not e.dead then e.rot = 0 end
      e.dead = bit(f, 1); e.s = bit(f, 2) and 'flee' or bit(f, 8) and 'warn' or bit(f, 16) and 'perch' or 'patrol'; e.stun = bit(f, 4) and 2 or 0; e.dir = bit(f, 32) and 1 or -1; e.ground = bit(f, 256); e.an = type(o[5]) == 'string' and o[5] or 'idle'
      if bit(f, 64) or bit(f, 128) then local m = bit(f, 64) and '!' or '?'; if e.mark ~= m then e.mark, e.markT = m, 40 end end
      e.hit = max(e.hit or 0, n(o[6])); if e.t == 'nb' then e.show = n(o[7]) elseif e.t == 'boss' then e.hp = n(o[7]); if e.s == 'flee' then e.fade = 1 end elseif e.s == 'flee' then e.fade = n(o[7])/9 end
      e.net = G.frame
    end
  end end end
  for _, e in ipairs(G.ents) do if e.t == 'nb' and e.show and e.show > 0 and (e.net or 0) < G.frame-12 then e.show = 0 end end
  if type(t.c) == 'table' then for _, o in ipairs(t.c) do if type(o) == 'table' then
    local k = byId(G.crates, n(o[1])); if not k then k = {id=n(o[1]), x=n(o[2])/2, y=n(o[3])/2, w=14, h=14, vx=0, vy=0, st='fly', lift=0, rot=0}; G.crates[#G.crates+1] = k end
    if G.pl.carry ~= k and G.frame > (k.hold or 0) then
      k.tx, k.ty, k.rot = n(o[2])/2, n(o[3])/2, n(o[5])/20; local st = n(o[4]); k.st = st == 0 and 'rest' or st == 1 and 'fly' or 'held'; k.by = nil
      if k.st == 'held' then local m = G.mate(); if m and n(o[6]) == m.who then k.by = m; m.carry = k end else local m = G.mate(); if m and m.carry == k then m.carry = nil end end
    end
  end end end
end
local GIVE = {vx=1, vy=1, dash=1, free=1, jumping=1, heal=1, down=1, hp=1, inv=1, x=1, y=1, won=1}
local function level() -- foto completa del nivel para la invitada
  local got, gold = {}, {}; for i in pairs(G.got) do got[#got+1] = i end; for i in pairs(G.gold) do gold[#gold+1] = i end
  local al = {}; for _, e in ipairs(G.ents) do if e.id and e.id <= 1000 then al[#al+1] = e.id end end
  return {'niv', L.n, G.score, G.lives, G.fish, G.cpi, got, gold, #al > 0 and C.inGame and al or 0, r(G.run.t)}
end
local EV = {}
function EV.s(e) if type(e[2]) == 'string' then G.sfx(e[2], n(e[3])) end end
function EV.b(e) G.burst(n(e[2]), n(e[3]), type(e[4]) == 'string' and e[4] or 'star', min(20, n(e[5]))) end
function EV.d(e) G.dust(n(e[2]), n(e[3]), min(12, n(e[4]))) end
function EV.t(e) G.pops[#G.pops+1] = {x=n(e[2]), y=n(e[3]), t=tostring(e[4]):sub(1, 60), l=55} end
function EV.q(e) G.shake = max(G.shake, min(12, n(e[2]))) end
function EV.sl(e) G.slam = {x=n(e[2]), y=n(e[3]), t=0} end
function EV.g(e) if type(e[2]) == 'table' then local t = {}; for k, v in pairs(e[2]) do if GIVE[k] and (type(v) == 'boolean' or type(v) == 'number' and n(v, false)) then t[k] = v end end G.apply(G.pl, t) end end
function EV.hurt(e) G.pl.inv = min(G.pl.inv, 0); G.hurt(n(e[2])) end
function EV.catch(e) local k = byId(G.crates, n(e[2])); if k and not G.pl.carry then k.st = 'held'; k.by = G.pl; G.pl.carry = k end end
-- a la anfitriona
function EV.pick(e) local k, m = byId(G.crates, n(e[2])), G.mate(); if k and m and k.st == 'rest' then k.st = 'held'; k.by = m; m.carry = k else out[#out+1] = {'nop', n(e[2])} end end
function EV.nop() if G.pl.carry then G.pl.carry.st = 'rest'; G.pl.carry.by = nil; G.pl.carry = nil end end
function EV.c(e) local k, m = byId(G.crates, n(e[2])), G.mate(); if k then k.x, k.y, k.vx, k.vy, k.st, k.by, k.rot = n(e[3]), n(e[4]), n(e[5]), n(e[6]), e[7] == 'rest' and 'rest' or 'fly', nil, 0 end; if m then m.carry = nil end end
function EV.slam(e) G.slamAt(n(e[2]), n(e[3])) end
function EV.ok() G.okP = true end
function EV.pau() if G.st == 'pause' then G.okP = true elseif G.st == 'play' then G.pauP = true end end
function EV.hola() C.inGame = G.st ~= 'title' and G.st ~= 'load'; if C.inGame then out[#out+1] = level(); if G.st == 'story' and G.story then out[#out+1] = {'sto', G.story.key, G.story.i} end; out[#out+1] = {'g', {x=r(G.pl.sx), y=r(G.pl.sy), inv=90}} end; C.inGame = false end
-- a la invitada
function EV.x(e) local q = byId(G.ents, n(e[2])); if q then q.gone = true; if q.t == 'fish' or q.t == 'milk' or q.t == 'gold' then G.got[q.id] = true end if q.t == 'gold' and q.n then G.gold[q.n] = true end end end
function EV.xc(e) local id = n(e[2]); for i, k in ipairs(G.crates) do if k.id == id then if G.pl.carry == k then G.pl.carry = nil end table.remove(G.crates, i) break end end end
function EV.cp(e) G.cpi = max(1, min(#L.cps, n(e[2], 1))); G.lit[G.cpi] = true end
function EV.resp(e) if C.ready then G.cpi = max(1, min(#L.cps, n(e[2], 1))); G.respawn(); if G.st ~= 'story' then G.st = 'play' end end end
function EV.sto(e) if C.ready then G.story = {key=e[2], i=n(e[3], 1), t=0}; G.st = 'story' end end
function EV.fin(e) G.st = e[2] == 'win' and 'win' or 'clear'; G.med, G.bonus, G.run.t, G.hasGold, G.tmr = n(e[3]), n(e[4]), n(e[5]), e[6], 60; G.prog(L.n, G.med, G.gold) end
function EV.niv(e)
  G.co, G.role, G.me = true, 'guest', 2; G.next = n(e[2], 1); G.loadLevel(G.next); C.ready = true
  G.score, G.lives, G.fish = n(e[3]), n(e[4]), n(e[5]); G.cpi = max(1, min(#L.cps, n(e[6], 1))); for i = 1, G.cpi do G.lit[i] = true end
  if type(e[7]) == 'table' then for _, i in ipairs(e[7]) do G.got[n(i)] = true end end; if type(e[8]) == 'table' then for _, i in ipairs(e[8]) do G.gold[n(i)] = true end end
  G.respawn(); if type(e[9]) == 'table' then local a = {}; for _, i in ipairs(e[9]) do a[n(i)] = true end; for _, q in ipairs(G.ents) do if q.id <= 1000 and not a[q.id] and q.t ~= 'say' then q.gone = true end end end
  G.st = 'play'; last = -1
end
local HOST = {s=1, b=1, d=1, t=1, q=1, sl=1, pick=1, c=1, slam=1, ok=1, pau=1, hola=1}
local GUEST = {s=1, b=1, d=1, t=1, q=1, sl=1, g=1, hurt=1, catch=1, nop=1, x=1, xc=1, cp=1, resp=1, sto=1, fin=1, niv=1, boss=1}

local function join()
  ses = red.sesion(); out, seq, last, C.ready = {}, 0, -1, false; G.co = true
  if red.anfitrion() then
    G.role, G.me = 'host', 1
    if G.st ~= 'title' and G.st ~= 'load' then
      G.pl.who = 1; local q = G.newPlayer(G.pl.sx, G.pl.sy, 2); q.remote = true; q.I = {}; q.tx, q.ty = q.x, q.y; G.pls = {G.pl, q}
    end
    G.pops[#G.pops+1] = {x=G.pl.x, y=G.pl.y-24, t='Nube se une', l=90}
  else G.role, G.me = 'guest', 2; G.st = 'title'; out[1] = {'hola'} end
end
local function leave()
  G.co, C.ready, out, ses = false, false, {}, nil; local was = G.role; G.role = nil
  local q = G.mate(); if q and q.carry then q.carry.st = 'fly'; q.carry.by = nil end
  G.pls = {G.pl}; G.pl.rev = 0
  if G.pl.down or G.pl.hp <= 0 then G.pl.down = false; G.pl.hp = 2; G.pl.inv = 110 end; G.pl.out = nil; if G.pl.y > L.LH then G.pl.x, G.pl.y = G.pl.sx, G.pl.sy end
  for _, k in ipairs(G.crates) do if k.st == 'held' and G.pl.carry ~= k then k.st = 'fly'; k.by = nil end end
  if was == 'guest' then -- sigue sola: los enemigos vuelven a pensar aquí
    if G.st == 'load' or G.st == 'story' or G.st == 'dead' then G.st = 'play' end
    for _, e in ipairs(G.ents) do if e.t == 'boss' then e.s, e.st = G.arena and 'prowl' or 'wait', 60 elseif e.s and not e.dead and e.s ~= 'flee' then e.s, e.st, e.stun = e.t == 'fly' and 'back' or 'patrol', 60, 0; e.x1, e.x2 = e.x1 or e.x-50, e.x2 or e.x+60; e.hx, e.hy = e.hx or e.x, e.hy or e.y; e.kind = e.kind or 'perro' end end
  end
  if G.st ~= 'title' then G.pops[#G.pops+1] = {x=G.pl.x, y=G.pl.y-24, t='Conexión perdida: sigues en solitario', l=120} end
end
function C.update(dt)
  if not red then return end
  local on, why = red.listo(); C.why = why
  if on and (not G.co or red.sesion() ~= ses) then if G.co then leave() end join() elseif not on and G.co then leave() end
  if not on then for _ in red.mensajes() do end return end
  mute = true
  for m in red.mensajes() do if type(m) == 'table' then
    if m.t == 'v' and type(m.l) == 'table' then for _, e in ipairs(m.l) do if type(e) == 'table' and (G.role == 'host' and HOST or GUEST)[e[1]] and EV[e[1]] then local o, er = pcall(EV[e[1]], e); if not o then print('coop', e[1], er) end end end
    elseif m.t == 'e' and G.role == 'guest' then local o, er = pcall(applyState, m); if not o then print('coop estado', er) end
    elseif m.t == 'j' and G.role == 'host' then local s = n(m.s); if s > last then last = s; local q = G.mate(); if q then applyP(q, m.p) end end end
  end end
  mute = false
  wait = wait-dt
  if G.role == 'guest' and not C.ready then C.ask = (C.ask or 0)+dt; if C.ask > 1.5 then C.ask = 0; out[#out+1] = {'hola'} end end -- por si el primer saludo se perdió
  if wait <= 0 then
    wait = math.max(0, wait+1/30)
    if #out > 0 then red.enviar({t='v', l=out}); out = {} end
    if G.role == 'host' then red.enviarRapido(state())
    elseif C.ready and G.st == 'play' then seq = seq+1; red.enviarRapido({t='j', s=seq, p=packP(G.pl)}) end
  end
end
-- la anfitriona ha cargado un nivel
function C.onLevel() if G.role == 'host' then out = {}; out[1] = level() end end
function C.name() return red and G.co and red.nombre() or nil end
return C
