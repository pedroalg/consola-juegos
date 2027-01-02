-- Partido entre dos consolas (consola.red): la anfitriona calcula el partido y envía el estado;
-- la invitada envía sus controles y dibuja lo que recibe.
-- El estado rápido va en una cadena de caracteres imprimibles (unos 250 bytes, 30 veces por segundo).
local N = {}
local floor, min, max, cos, sin, atan2 = math.floor, math.min, math.max, math.cos, math.sin, math.atan2

local ALPHA = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz!#$%&()*+,-./:;<=>?@[]^_{|}~'
local B = 90
local CH, VAL = {}, {}
for i = 1, B do local c = ALPHA:sub(i, i); CH[i - 1] = c; VAL[c:byte()] = i - 1 end

local PHASES = {'play', 'restart', 'goal', 'half', 'end', 'foul'}
local PHASEID = {}
for i, n in ipairs(PHASES) do PHASEID[n] = i end
N.LEN = 32 + 23*9

local buf, bn
local function w1(v) v = floor(v + .5); bn = bn + 1; buf[bn] = CH[v < 0 and 0 or (v > B - 1 and B - 1 or v)] end
local function w2(v)
  v = floor(v + .5); if v < 0 then v = 0 elseif v > B*B - 1 then v = B*B - 1 end
  bn = bn + 1; buf[bn] = CH[floor(v/B)]; bn = bn + 1; buf[bn] = CH[v % B]
end
local function pid(m, p)
  if not p or p.ref then return 0 end
  for i, q in ipairs(p.team.players) do if q == p then return (p.team.id - 1)*11 + i end end
  return 0
end
N.pid = pid
function N.player(m, id)
  id = tonumber(id)
  if not id or id < 1 or id > 22 then return nil end
  return m.teams[id > 11 and 2 or 1].players[(id - 1) % 11 + 1]
end

-- anfitriona: estado completo en una cadena. unit = píxeles por metro de altura de su pantalla
function N.pack(m, seq, flags, unit)
  buf, bn = {}, 0
  local b = m.ball
  w2(seq % (B*B)); w1(PHASEID[m.phase] or 1); w2((m.phaseT or 0)*50)
  w2(min(1, (m.clock or 0)/m.halfLen)*8000); w1(m.half or 1); w1(m.score[1]); w1(m.score[2])
  w1(flags + (b.hold and 4 or 0))
  w2((b.x + 67)*60); w2((b.y + 67)*60); w2((b.z or 0)*150)
  w1(b.vx + 45); w1(b.vy + 45); w1(((b.rot or 0) % (2*math.pi))/(2*math.pi)*64)
  w1(pid(m, b.owner))
  for i = 1, 2 do
    local tm = m.teams[i]
    local c = tm.ctrl
    w1(c and pid(m, c) or 0); w1(tm.aimMate and pid(m, tm.aimMate) or 0)
    w1((tm.charge or 0)*50); w1(c and (c.sta or 1)*89 or 0); w1(c and (c.tired or 0)*89 or 0)
  end
  w1(m.scorer and m.scorer.id or 0)
  for k = 1, 23 do
    local p = k == 23 and m.ref or m.teams[k > 11 and 2 or 1].players[(k - 1) % 11 + 1]
    if not p then for _ = 1, 9 do w1(0) end
    else
      local dr = p.dr
      w2((p.x + 67)*60); w2((p.y + 67)*60)
      w2(((dr and dr[1] or 0) % 8)*1024 + (dr and dr[3] and 512 or 0) + min(511, dr and dr[2] or 0))
      local face = floor((atan2(p.fy or 0, p.fx or 1) % (2*math.pi))/(2*math.pi)*64 + .5) % 64
      w2(face*100 + min(99, max(0, floor((dr and dr[4] or 0)/unit*120 + .5))))
      w1((p.off and 1 or 0) + (p.cardA == 'yellow' and 2 or (p.cardA and 4 or 0)) + ((p.slide or 0) > 0 and 8 or 0))
    end
  end
  return table.concat(buf)
end

-- invitada: de la cadena a una tabla (nil si no es válida; lo que llega viene de fuera)
function N.unpack(s)
  if type(s) ~= 'string' or #s ~= N.LEN then return nil end
  local v = {}
  for i = 1, #s do
    local x = VAL[s:byte(i)]
    if not x then return nil end
    v[i] = x
  end
  local k = 0
  local function r1() k = k + 1; return v[k] end
  local function r2() k = k + 2; return v[k - 1]*B + v[k] end
  local t = {}
  t.seq = r2(); t.phase = PHASES[r1()] or 'play'; t.phaseT = r2()/50
  t.clock = r2()/8000; t.half = r1(); t.s1 = r1(); t.s2 = r1()
  t.flags = r1()
  t.bx = r2()/60 - 67; t.by = r2()/60 - 67; t.bz = r2()/150
  t.bvx = r1() - 45; t.bvy = r1() - 45; t.rot = r1()/64*2*math.pi
  t.owner = r1()
  t.tm = {}
  for i = 1, 2 do t.tm[i] = {ctrl=r1(), aim=r1(), charge=r1()/50, sta=r1()/89, tired=r1()/89} end
  t.scorer = r1()
  t.pl = {}
  for i = 1, 23 do
    local e = {}
    e.x = r2()/60 - 67; e.y = r2()/60 - 67
    local ps = r2()
    e.d = floor(ps/1024) % 8; e.flip = floor(ps/512) % 2 == 1; e.frame = ps % 512
    local fl = r2()
    e.face = floor(fl/100) % 64; e.lift = (fl % 100)/120
    e.fl = r1()
    t.pl[i] = e
  end
  return t
end

local function ent(m, k) if k == 23 then return m.ref end return m.teams[k > 11 and 2 or 1].players[(k - 1) % 11 + 1] end

-- invitada: aplica un estado recibido; las posiciones se alcanzan con suavidad en N.step
function N.apply(m, t, unit, gap)
  local st = m.netS or {last=-1}
  m.netS = st
  -- los paquetes pueden llegar desordenados: se descartan los viejos
  local d = (t.seq - st.last) % (B*B)
  if st.last >= 0 and (d == 0 or d > B*B/2) then return false end
  st.last = t.seq
  st.dur = max(.02, min(.12, gap or .033))
  st.t = 0
  m.phase, m.phaseT, m.half = t.phase, t.phaseT, t.half
  m.clock = t.clock*m.halfLen
  m.score[1], m.score[2] = t.s1, t.s2
  local b = m.ball
  st.b = {b.x, b.y, b.z or 0, t.bx, t.by, t.bz}
  if (t.bx - b.x)^2 + (t.by - b.y)^2 > 144 then st.b[1], st.b[2], st.b[3] = t.bx, t.by, t.bz end
  b.vx, b.vy, b.rot = t.bvx, t.bvy, t.rot
  b.owner = N.player(m, t.owner)
  b.hold = floor(t.flags/4) % 2 == 1
  for i = 1, 2 do
    local tm, s = m.teams[i], t.tm[i]
    tm.ctrl = N.player(m, s.ctrl); tm.aimMate = N.player(m, s.aim)
    tm.charge = s.charge
    if tm.ctrl then tm.ctrl.sta, tm.ctrl.tired = s.sta, s.tired end
  end
  m.scorer = m.teams[t.scorer]
  st.p = st.p or {}
  for k = 1, 23 do
    local p, e = ent(m, k), t.pl[k]
    if p then
      local far = (e.x - p.x)^2 + (e.y - p.y)^2 > 36
      st.p[k] = {far and e.x or p.x, far and e.y or p.y, e.x, e.y}
      local a = e.face/64*2*math.pi
      p.fx, p.fy = cos(a), sin(a)
      p.nd = p.nd or {}
      p.nd[1], p.nd[2], p.nd[3], p.nd[4] = e.d, e.frame, e.flip, e.lift*unit
      p.off = e.fl % 2 == 1
      p.cardA = floor(e.fl/2) % 2 == 1 and 'yellow' or (floor(e.fl/4) % 2 == 1 and 'red' or nil)
      p.slide = floor(e.fl/8) % 2 == 1 and 1 or 0
    end
  end
  return true
end

function N.step(m, dt)
  local st = m.netS
  if not st or not st.b then return end
  st.t = st.t + dt
  local f = min(1, st.t/st.dur)
  local b = m.ball
  b.x = st.b[1] + (st.b[4] - st.b[1])*f
  b.y = st.b[2] + (st.b[5] - st.b[2])*f
  b.z = st.b[3] + (st.b[6] - st.b[3])*f
  for k = 1, 23 do
    local p, s = ent(m, k), st.p[k]
    if p and s then p.x = s[1] + (s[3] - s[1])*f; p.y = s[2] + (s[4] - s[2])*f end
  end
  m.phaseT = (m.phaseT or 0) + dt
end

-- lo que cambia de tarde en tarde (marcador de goles, tarjetas, saque en curso...) va por el canal seguro
function N.hud(m)
  local h = {t='hud', gl={}, ca={}}
  for i, gl in ipairs(m.goalsList or {}) do h.gl[i] = {gl.team, gl.min, gl.name or '?', gl.own and 1 or 0} end
  for i, c in ipairs(m.cards or {}) do h.ca[i] = {c.team, c.name or '?', c.card, c.min} end
  h.reds = {m.reds and m.reds[1] or 0, m.reds and m.reds[2] or 0}
  h.fn = {m.foulN and m.foulN[1] or 0, m.foulN and m.foulN[2] or 0}
  h.on = {m.offN and m.offN[1] or 0, m.offN and m.offN[2] or 0}
  local s = m.stats
  if s then h.st = {s[1].shots, s[1].corners, floor(s[1].poss), s[2].shots, s[2].corners, floor(s[2].poss)} end
  if m.pens then h.pens = {m.pens[1], m.pens[2]} end
  if m.shoot then
    local sh = m.shoot
    h.sh = {sh.goals[1], sh.goals[2], {}, {}}
    for i = 1, 2 do for k, v in ipairs(sh.log[i]) do h.sh[2 + i][k] = v and 1 or 0 end end
    -- ipairs se para en el primer fallo (false): se recorre por índice
    for i = 1, 2 do for k = 1, #sh.log[i] do h.sh[2 + i][k] = sh.log[i][k] and 1 or 0 end end
  end
  if m.pend then h.pend = {m.pend.kind or '', m.pend.by and m.pend.by.name or ''} end
  local rs = m.rs
  if rs and m.phase == 'restart' then
    h.rs = {rs.kind or '', rs.team and rs.team.id or 1, rs.ready and 1 or 0, floor((rs.x or 0)*10)/10, floor((rs.y or 0)*10)/10,
      rs.wall and 1 or 0, pid(m, rs.taker)}
    local set = rs.set
    if set then
      h.set = {sel=set.sel, plays={}, tn={}, tx={}, ty={}, who={pid(m, set.short), pid(m, set.near), pid(m, set.far)}}
      for i, pl in ipairs(set.plays) do h.set.plays[i] = pl end
      for name, t in pairs(set.tgt or {}) do
        local n = #h.set.tn + 1
        h.set.tn[n], h.set.tx[n], h.set.ty[n] = name, floor(t[1]*10)/10, floor(t[2]*10)/10
      end
    end
  end
  local sig = table.concat({#h.gl, #h.ca, h.fn[1], h.fn[2], h.on[1], h.on[2], h.st and (h.st[1] + h.st[2] + h.st[4] + h.st[5]) or 0,
    h.st and floor(h.st[3]/5) or 0, h.pens and 1 or 0, h.sh and (#h.sh[3] + #h.sh[4]) or -1, h.pend and h.pend[2] or '',
    h.rs and (h.rs[1] .. h.rs[2] .. h.rs[3] .. h.rs[7]) or '', h.set and h.set.sel or 0, m.phase}, '|')
  return h, sig
end

local function num(v, d) return tonumber(v) or d or 0 end
local function pair(v) if type(v) ~= 'table' then return {0, 0} end return {num(v[1]), num(v[2])} end

function N.applyHud(m, h)
  if type(h) ~= 'table' then return end
  m.goalsList, m.cards = {}, {}
  if type(h.gl) == 'table' then
    for i, gl in ipairs(h.gl) do
      if type(gl) == 'table' then m.goalsList[#m.goalsList+1] = {team=gl[1] == 2 and 2 or 1, min=num(gl[2]), name=tostring(gl[3] or '?'), own=gl[4] == 1} end
    end
  end
  if type(h.ca) == 'table' then
    for i, c in ipairs(h.ca) do
      if type(c) == 'table' then m.cards[#m.cards+1] = {team=c[1] == 2 and 2 or 1, name=tostring(c[2] or '?'), card=tostring(c[3] or 'yellow'), min=num(c[4])} end
    end
  end
  m.reds, m.foulN, m.offN = pair(h.reds), pair(h.fn), pair(h.on)
  if type(h.st) == 'table' then
    m.stats = {{shots=num(h.st[1]), corners=num(h.st[2]), poss=num(h.st[3])}, {shots=num(h.st[4]), corners=num(h.st[5]), poss=num(h.st[6])}}
  end
  m.pens = type(h.pens) == 'table' and pair(h.pens) or nil
  m.shoot = nil
  if type(h.sh) == 'table' and type(h.sh[3]) == 'table' and type(h.sh[4]) == 'table' then
    local sh = {goals={num(h.sh[1]), num(h.sh[2])}, log={{}, {}}}
    for i = 1, 2 do for k, v in ipairs(h.sh[2 + i]) do sh.log[i][k] = v == 1 end end
    m.shoot = sh
  end
  m.pend = type(h.pend) == 'table' and {kind=tostring(h.pend[1]), by={name=tostring(h.pend[2] or '')}} or nil
  m.rs = nil
  if type(h.rs) == 'table' then
    local r = h.rs
    local rs = {kind=tostring(r[1]), team=m.teams[r[2] == 2 and 2 or 1], ready=r[3] == 1, x=num(r[4]), y=num(r[5]), wall=r[6] == 1 or nil, taker=N.player(m, r[7])}
    local s = h.set
    if type(s) == 'table' and type(s.plays) == 'table' and type(s.who) == 'table' then
      local set = {sel=1, plays={}, tgt={}}
      for i, pl in ipairs(s.plays) do set.plays[i] = tostring(pl) end
      set.sel = max(1, min(#set.plays, num(s.sel, 1)))
      if type(s.tn) == 'table' and type(s.tx) == 'table' and type(s.ty) == 'table' then
        for i, name in ipairs(s.tn) do set.tgt[tostring(name)] = {num(s.tx[i]), num(s.ty[i])} end
      end
      set.short, set.near, set.far = N.player(m, s.who[1]), N.player(m, s.who[2]), N.player(m, s.who[3])
      if #set.plays > 0 then rs.set = set end
    end
    m.rs = rs
  end
end

-- sucesos del fotograma (sonidos y rótulos): solo valores sencillos
function N.events(m)
  if #m.events == 0 then return nil end
  local l = {}
  for i, e in ipairs(m.events) do
    local a, b = e[2], e[3]
    if type(a) ~= 'number' and type(a) ~= 'string' then a = false end
    if type(b) ~= 'number' and type(b) ~= 'string' then b = false end
    if type(a) == 'number' then a = floor(a*10)/10 end
    if type(b) == 'number' then b = floor(b*10)/10 end
    l[i] = {tostring(e[1]), a, b}
  end
  return {t='ev', l=l}
end

function N.applyEvents(m, msg)
  if type(msg.l) ~= 'table' then return end
  for _, e in ipairs(msg.l) do
    if type(e) == 'table' and type(e[1]) == 'string' and #m.events < 40 then
      m.events[#m.events+1] = {e[1], e[2] or nil, e[3] or nil}
    end
  end
end

return N
