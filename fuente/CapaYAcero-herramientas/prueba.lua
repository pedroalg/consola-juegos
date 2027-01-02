-- Arranca el juego con un LÖVE simulado, dibuja todos los estados y un autómata recorre cada acto.
-- Las rutas de cada acto (qué salto lleva a qué apoyo) están en rutas/N.lua.
local dir = arg and arg[1] or DIR
package.path = dir..'/?.lua;'..package.path
dofile((HERE or '.')..'/mock.lua')
dofile(dir..'/conf.lua'); love.conf({window={}, modules={}})
dofile(dir..'/main.lua')
local G = require 'game'
local L = require 'level'
local A = require 'art'
local NV = require 'niveles'
local ES = require 'escena'
love.load()
if require('fondo').bakeError then error('fondo: '..tostring(require('fondo').bakeError)) end
print('sonido', require('sfx').on, 'suma de muestras', SAMPLESUM)

for _, st in ipairs{'title', 'pause', 'end', 'play'} do G.st = st; G.endT = 2; love.update(1/60); love.draw() end
MOCKOS = 'iOS'
love.touchpressed(1, 600, 300); love.update(1/60); love.draw(); love.touchreleased(1)

local function solidAt(x, y) for _, s in ipairs(L.solids) do if not s.oneway and not s.gone and x >= s.x and x < s.x+s.w and y >= s.y and y < s.y+s.h then return s end end end
local function anyAt(x, y) for _, s in ipairs(L.solids) do if not s.gone and x >= s.x and x < s.x+s.w and y >= s.y and y < s.y+s.h then return s end end end

local SFX = require 'sfx'
local playOld, cnt = SFX.play, {}
SFX.play = function(name, ...) cnt[name] = (cnt[name] or 0) + 1; return playOld(name, ...) end

-- pasa todas las escenas del capítulo paso a paso, dibujándolas, por si alguna falla
local function runScenes(n)
  G.loadAct(n)
  if not ES.story then return end
  local k = 0
  for name in pairs(ES.story.scenes) do
    G.st = 'play'
    assert(ES.play(name), 'no arranca la escena '..name)
    for i = 1, 400 do
      if not ES.cur then break end
      love.update(0.2); love.draw(); ES.press('go'); love.update(0.2); ES.press('go'); ES.press('rew')
    end
    assert(not ES.cur, 'la escena '..name..' no termina')
    k = k + 1
  end
  for _, nm in ipairs(ES.names) do ES.found[nm.id] = nil end
  print('escenas pasadas: '..k)
end

local function runAct(n)
  cnt = {}
  runScenes(n)
  G.loadAct(n)
  if require('fondo').bakeError then error('fondo: '..tostring(require('fondo').bakeError)) end
  G.st = 'play'
  local R, shafts = {}, {}
  local chunk = loadfile((HERE or '.')..'/rutas/'..(NV.list[n].ruta or NV.list[n].file)..'.lua')
  if chunk then R, shafts = chunk(L, G) end
  local I, log, lastCp, maxX = {}, {}, 1, 0
  local atkT, lastHp, target, deaths = 0, 5, nil, 0
  local function bot()
    local p = G.p
    local cx, feet = p.x+p.w/2, p.y+p.h
    I = {mx=1, jump=false}
    if p.dead then target = nil; return end
    if p.rope then I.mx = 0; target = nil; return end -- en la soga: dejarse llevar
    if ES.story and ES.story.bot and ES.story.bot(G, I) then target = nil; return end
    for _, b in ipairs(G.bolts) do
      if b.from == 'enemy' and math.abs(b.x-cx) < 95 and math.abs(b.y-(p.y+40)) < 80 and (b.x-cx)*b.vx < 0 then I.parryP = true end
    end
    for _, lv in ipairs(L.levers or {}) do
      -- palanca alta: saltar debajo y dar el tajo en el aire
      if not G.flags[lv.id] and cx > lv.x+36 and cx < lv.x+700 and lv.y < p.y+60 and lv.y > p.y-330 and p.ground then I.mx = -1; return end
      if not G.flags[lv.id] and math.abs(lv.x-cx) < (p.ground and 50 or 150) and lv.y < p.y+40 and lv.y > p.y-330 then
        if p.ground then I.mx = 0; I.jumpP = true; I.jump = true; return end
        I.jump = true; I.mx = math.abs(lv.x-cx) > 14 and (lv.x > cx and 1 or -1) or 0
        if math.abs(lv.y-(p.y+30)) < 60 and math.abs(lv.x-cx) < 70 then p.face = lv.x >= cx and 1 or -1; I.atkP = true end
        if p.vy > 0 and p.jumps > 0 and lv.y < p.y-20 then I.jumpP = true end
        return
      end
      if not G.flags[lv.id] and math.abs(lv.x-cx) < 60 and math.abs(lv.y-(p.y+40)) < 70 and p.ground then
        p.face = lv.x > cx and 1 or -1; I.mx = 0
        atkT = atkT - 1/120
        if atkT <= 0 then I.atkP = true; atkT = 0.2 end
        return
      end
    end
    -- cuchillas: esperar a que la hoja pase al otro lado y se aleje
    for _, tr in ipairs(L.traps or {}) do
      if tr.kind == 'pendulum' and tr.tx and p.ground and tr.x - cx > 40 and tr.x - cx < 150 and math.abs((tr.y+tr.len)-(p.y+p.h)) < 80 then
        local away = tr.tx - tr.x > 30 and tr.tx > (tr.ptx or tr.tx)
        tr.ptx = tr.tx
        if not away then I.mx = 0; return end
      elseif tr.kind == 'pendulum' then tr.ptx = tr.tx end
    end
    local near
    for _, e in ipairs(G.enemies) do
      local d = (e.x+e.w/2)-cx
      if e.state ~= 'dead' and e.state ~= 'kneel' and math.abs(d) < (e.kind == 'halberd' and 190 or 150) and math.abs((e.y+e.h)-feet) < 100 then near = e; break end
    end
    if near and p.ground then
      local d = (near.x+near.w/2)-cx
      I.mx = math.abs(d) > 90 and (d > 0 and 1 or -1) or 0
      if near.state == 'windup' and near.wind and near.t > near.wind-0.1 then I.parryP = true; I.mx = 0
      elseif near.state ~= 'strike' then
        atkT = atkT - 1/120
        if atkT <= 0 then I.atkP = true; atkT = 0.16; if I.mx == 0 then p.face = d > 0 and 1 or -1 end end
      end
      return
    end
    for _, sh in ipairs(shafts or {}) do
      if cx > sh[1] and cx < sh[2] and feet > sh[3] and feet < sh[4] then
        if p.ground then I.jumpP = true; I.jump = true; I.mx = 1; return end
        I.jump = true
        if p.wall ~= 0 then I.mx = p.wall; I.jumpP = true else I.mx = p.face end
        return
      end
    end
    I.jump = true
    local function hazardAhead(d)
      for _, h in ipairs(L.hazards or {}) do if not h.side and h.x+h.w > cx and h.x < cx+d and math.abs(h.y+h.h-feet) < 30 then return h end end
    end
    if p.ground then
      target = nil
      local r = R[p.support]
      if r and r.skip and r.skip() then r = nil end
      if r then
        local tx = r.tx or (r.to.x + r.to.w/2)
        local dir = (r.dir or (tx > cx and 1 or -1))
        local s = p.support
        local atEdge
        if r.launchX then atEdge = (dir > 0 and cx >= r.launchX) or (dir < 0 and cx <= r.launchX)
        elseif dir > 0 then atEdge = cx > s.x+s.w-20 else atEdge = cx < s.x+20 end
        if atEdge then
          if not r.cond or r.cond() then I.mx = dir; I.jumpP = true; target = r else I.mx = 0 end
        else
          I.mx = dir
          if solidAt(cx+dir*40, feet-20) or hazardAhead(64) then I.jumpP = true end
        end
        return
      end
      local ahead = anyAt(cx+26, feet+2)
      local wall = solidAt(cx+40, feet-20)
      if not ahead or wall or hazardAhead(64) then I.jumpP = true end
    elseif target then
      local to = target.to
      local tx = target.tx or (to.x + to.w/2)
      local ty = to.y
      local diff = tx - cx
      I.mx = math.abs(diff) > 12 and (diff > 0 and 1 or -1) or 0
      if target.short and p.vy < -200 then I.jump = false end
      if p.vy > 0 and feet > ty - 60 and math.abs(diff) > 30 then
        if p.jumps > 0 then I.jumpP = true elseif p.airDash and math.abs(diff) > 150 then I.dashP = true end
      end
      if math.abs(diff) > 330 and p.airDash and p.vy > 0 and p.jumps == 0 then I.dashP = true end
    else
      local below = false
      for d = 0, 400, 40 do if anyAt(cx + (p.vx > 0 and 30 or 0), feet+d) then below = true end end
      local hz = hazardAhead(40)
      if (not below or (hz and feet > hz.y-60)) and p.vy > 0 then
        if p.jumps > 0 then I.jumpP = true elseif p.airDash and p.vy > 150 then I.dashP = true end
      end
    end
  end

  local AU = os.getenv('AUDITA') and dofile((HERE or '.')..'/audita.lua')(G, ES, L)
  local done = false
  for f = 1, 120*420 do
    bot()
    if (G.p.parryT or 0) > 0 then I.parryP = nil end     -- dos pulsaciones seguidas son el golpe de capa
    if os.getenv('LOCKTEST') then for _, e in ipairs(G.enemies) do if (e.nokill or e.sub == 'twin') and e.kind == 'elite' and e.hp > 0 and e.state ~= 'dead' and e.state ~= 'stun' and math.abs(e.x - G.p.x) < 200 and math.abs(e.y + e.h - G.p.y - G.p.h) < 8 and not G.p.lock and (G.p.lockCD or 0) <= 0 then I.parry = true; I.parryP = false; I.atkP = false; I.atk = false; I.mx = 0; I.jumpP = false; I.jump = false; I.dashP = false; G.p.face = e.x > G.p.x and 1 or -1 end end end   -- prueba de las espadas trabadas: aguanta en guardia ante un jefe
    if G.p.lock then local p = G.p; local lk = p.lock; I.atkP = math.abs(lk.t - lk.at) < lk.win*0.5 and not (os.getenv('LOCKFAIL') and true); if os.getenv('LOCKFAIL') and lk.t > 0.3 and lk.t < 0.32 then I.atkP = true end; if not LK then LK = 0 end; if lk ~= LKL then LKL = lk; LK = LK + 1; print(string.format('  LOCK t=%.1f con %s x=%d y=%d', G.t, tostring(lk.e.sub), p.x, p.y)) end end
    G.step(1/120, I)
    if AU and f % 4 == 0 and G.st == 'play' then AU.paso(1/30) end
    if G.st == 'scene' then nScenes = (nScenes or 0) + 1; ES.skip() end
    local p = G.p
    if p.hp < lastHp then log[#log+1] = string.format('  t=%.1f daño en x=%d y=%d (vida %d)', G.t, p.x, p.y, p.hp) end
    if p.hp > lastHp and lastHp <= 1 then deaths = deaths + 1 end
    lastHp = p.hp
    if G.cp ~= lastCp then lastCp = G.cp; log[#log+1] = string.format('  t=%.1f farol %d', G.t, G.cp) end
    maxX = math.max(maxX, p.x)
    if f % 12 == 0 then love.draw() end
    if f % 12 == 0 and G.st == 'play' then ES.drawOverlay(G, {mode='kb'}, f/120, A) end
    if f % 2 == 0 then A.animate(p, 1/60); A.updateCape(p, 1/60, f/120); for _, e in ipairs(G.enemies) do A.animate(e, 1/60) end end
    if VERBOSE and f % (TRACE or 600) == 0 and G.t > (T0 or 0) and G.t < (T1 or 40) then print(string.format('   t=%.2f vx=%d vy=%d mx=%s tgt=%s x=%d y=%d apoyo=%s soga=%s vida=%d', G.t, p.vx, p.vy, tostring(I.mx), tostring(target and (target.to.name or 'pt')), p.x, p.y, tostring(p.support and (p.support.name or p.support.kind)), tostring(p.rope ~= nil), p.hp)) end
    if G.st == 'end' then done = true; break end
  end
  if VERBOSE or not done then for _, l in ipairs(log) do print(l) end end
  if not done then for _, e in ipairs(G.enemies) do if math.abs(e.x-G.p.x) < 1200 then print('  ENEM', e.kind, e.sub, e.zone, e.state, math.floor(e.x), math.floor(e.y), e.hp, e.hunt, math.floor(e.minX), math.floor(e.maxX), math.floor(G.p.x), math.floor(G.p.y)) end end end
  if AU then AU.fin() end
  if G.st ~= 'end' then local p = G.p; print(string.format('  atascado: x=%d y=%d vida=%d estado=%s', p.x, p.y, p.hp, tostring(G.st))); for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and math.abs(e.x-p.x) < 2600 then print(string.format('   %s %s zona=%s x=%d y=%d estado=%s vida=%d', e.kind, tostring(e.sub), tostring(e.zone), e.x, e.y, e.state, e.hp)) end end end
  print(string.format('Acto %s: fin=%s  t=%.1fs  x máx=%d (y=%d)  doblones=%d/%d  faroles=%d/%d  muertes=%d  enemigos vivos=%d',
    L.num, tostring(done), G.t, maxX, G.p.y, G.gold, G.goldMax, G.cp, #L.checkpoints, deaths, #G.enemies))
  if ES.story then local t = {}; for k in pairs(ES.seen) do t[#t+1] = k end; table.sort(t); print('         escenas saltadas: '..(nScenes or 0)..'  de noche: '..tostring(G.night)..'  vistos: '..table.concat(t, ' ')) end
  print(string.format('         combate: golpes=%d  bloqueos=%d  choques y paradas=%d  caídos=%d  heridas=%d', cnt.hit or 0, cnt.block or 0, cnt.clang or 0, cnt.thud or 0, cnt.hurt or 0))
  G.endT = 2; love.update(1/60); love.draw()
  return done
end

local okAll = true
for n = (ONLY or 1), (ONLY or #NV.list) do if (ONLY or not NV.list[n].sala) and not runAct(n) then okAll = false end end
if not okAll then error('el autómata no terminó algún acto') end
