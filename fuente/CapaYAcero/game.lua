-- Lógica del juego: movimiento, esgrima, enemigos. Sin dibujo (se puede simular sin pantalla).
local L = require 'level'
local S = require 'sfx'
local V = require 'voces'
local E = require 'escena'
local D = require 'dos'

local G = {st='title', W=1280, H=720, t=0}
G.L = L
E.bind(G, L)
D.bind(G, E)

local abs, min, max, floor, sqrt = math.abs, math.min, math.max, math.floor, math.sqrt
local function sign(v) return v > 0 and 1 or (v < 0 and -1 or 0) end
local function approach(v, target, d) if v < target then return min(v+d, target) else return max(v-d, target) end end
local function overlap(ax, ay, aw, ah, bx, by, bw, bh) return ax < bx+bw and ax+aw > bx and ay < by+bh and ay+ah > by end
local rnd = math.random

-- Sensación de control
local RUN, ACC_G, ACC_A, FRIC = 430, 4200, 2600, 3800
local SO = require 'soltura'                 -- correr por la pared, barras y brincos (solo con L.soltura)
local GRAV_UP, GRAV_DOWN, JUMP, JUMP2, MAXFALL = 2200, 3000, 900, 800, 1300
local DASH, DASH_T = 950, 0.18
-- 2.19: la parada dura más y perdona más (antes 0.42 y 0.24): vale pulsarla desde que brilla la espada del enemigo
local PARRY_T, PARRY_WIN = 0.56, 0.42
G.PARRY_T = PARRY_T

-- píxeles que avanza el cuerpo por cada radián de zancada; la misma cuenta que A.stride en art.lua, para que los pies no patinen
local function stride(v) return min(27, 8 + abs(v)*0.0442) end
G.stride = stride

---------------------------------------------------------------- efectos
local function fx(t) G.fx[#G.fx+1] = t; return t end
local function dust(x, y, n, dir)
  for i = 1, n do
    fx{kind='dust', x=x+(rnd()-0.5)*16, y=y-rnd()*4, vx=(rnd()-0.5)*120+(dir or 0)*80, vy=-rnd()*60, life=0.35+rnd()*0.2, max=0.55, size=4+rnd()*5}
  end
end
local function sparks(x, y, n, dir, gold)
  for i = 1, n do
    local a = (rnd()-0.5)*2.4 + ((dir or 1) > 0 and 0 or math.pi)
    local sp = 200+rnd()*420
    fx{kind=gold and 'gold' or 'spark', x=x, y=y, vx=math.cos(a)*sp, vy=math.sin(a)*sp-120, life=0.18+rnd()*0.25, max=0.43, grav=900, size=2+rnd()*2}
  end
end
-- efecto pintado de la hoja esgrima.png (casillas 1 a 9): choque, chispas, estelas de tajo, polvo y onda
local function spr(cell, x, y, size, o)
  local f = {kind='spr', cell=cell, x=x, y=y, vx=0, vy=0, life=0.2, max=0.2, size=size, rot=0, sx=1, sy=1, grow=0.25, a=1}
  for k, v in pairs(o or {}) do f[k] = v end
  f.max = f.life
  return fx(f)
end
G.spr = spr
local function ring(x, y, r) spr(9, x, y, (r or 30)*3.2, {life=0.3, grow=1.4, a=0.8}); fx{kind='ring', x=x, y=y, vx=0, vy=0, life=0.28, max=0.28, size=r or 30} end

---------------------------------------------------------------- colisiones
-- s.oneway: solo sostiene desde arriba (tablas, andamios, tejas). s.gone: teja hundida.
local function moveX(e, dx)
  e.x = e.x + dx
  for _, s in ipairs(L.solids) do
    if not s.oneway and not s.gone and not (s.crawl and e.low) and overlap(e.x, e.y, e.w, e.h, s.x, s.y, s.w, s.h) then
      if dx > 0 then e.x = s.x - e.w elseif dx < 0 then e.x = s.x + s.w end
      e.vx = 0
    end
  end
end
local function onGround(e)
  local feet = e.y+e.h
  for _, s in ipairs(L.solids) do
    if not s.gone then
      if s.oneway then
        if abs(feet-s.y) < 0.6 and e.x < s.x+s.w and e.x+e.w > s.x then return true, s end
      elseif overlap(e.x, feet, e.w, 1, s.x, s.y, s.w, s.h) then return true, s end
    end
  end
  return false
end
local function moveY(e, dy)
  local feet0 = e.y+e.h
  e.y = e.y + dy
  for _, s in ipairs(L.solids) do
    if not s.gone and not (s.crawl and e.low) and overlap(e.x, e.y, e.w, e.h, s.x, s.y, s.w, s.h) then
      if s.oneway then
        if dy > 0 and feet0 <= s.y + 3 then e.y = s.y - e.h; e.vy = 0 end
      else
        if dy > 0 then e.y = s.y - e.h elseif dy < 0 then e.y = s.y + s.h end
        e.vy = 0
      end
    end
  end
  local on
  on, e.support = false, nil
  if e.vy >= 0 then on, e.support = onGround(e) end
  e.ground = on
end
local function touching(e, dir)
  local px = dir > 0 and e.x+e.w or e.x-2
  for _, s in ipairs(L.solids) do
    if not s.oneway and not s.gone and overlap(px, e.y+16, 2, e.h-36, s.x, s.y, s.w, s.h) then return true end
  end
  return false
end

-- cornisa a la que agarrarse: un sólido pegado al costado, con el borde de arriba a la altura de las manos y sitio libre encima
local function ledge(p, d)
  for _, s in ipairs(L.solids) do
    if not s.oneway and not s.gone and s.kind ~= 'gate' and not s.move
      and abs((d > 0 and s.x or s.x+s.w) - (d > 0 and p.x+p.w or p.x)) <= 4 and s.y >= p.y-12 and s.y <= p.y+30 then
      local tx = d > 0 and s.x+4 or s.x+s.w-p.w-4
      local free = true
      for _, o in ipairs(L.solids) do
        if o ~= s and not o.gone and not o.oneway
          and (overlap(tx, s.y-p.h, p.w, p.h-1, o.x, o.y, o.w, o.h) or overlap(p.x, s.y-p.h, p.w, p.h, o.x, o.y, o.w, o.h)) then free = false; break end
      end
      if free then return s, tx end
    end
  end
end

local function updatePlatforms(dt)
  local p = G.p
  for _, s in ipairs(L.solids) do
    if s.move then
      local m = s.move
      local u = 0.5 - 0.5*math.cos(2*math.pi*(G.t/m.T + (m.ph or 0)))
      local nx, ny
      if m.R then                                                         -- pala de una rueda (capítulo 11): gira alrededor de (cx, cy); la rueda se para si su compuerta se cierra
        m.a = (m.a or 0) + (m.off and G.flags[m.off] and 0 or (not m.on or G.flags[m.on]) and 1 or 0)*2*math.pi/m.T*dt
        local a = m.a + (m.ph or 0)*2*math.pi
        nx, ny = m.cx + math.cos(a)*m.R - s.w/2, m.cy + math.sin(a)*m.R
      else nx, ny = s.bx + m.dx*u, s.by + m.dy*u end
      local rider = p.support == s and p.ground and not p.dead
      local ox = s.x
      for _, e in ipairs(G.enemies) do
        if e.support == s and e.ground then e.y = ny - e.h; e.x = e.x + nx-ox; e.minX = e.minX + nx-ox; e.maxX = e.maxX + nx-ox end
      end
      s.x, s.y = nx, ny
      if rider then
        p.y = ny - p.h
        moveX(p, nx-ox)
      elseif p.vy >= 0 and not p.dead and overlap(p.x, p.y, p.w, p.h, nx, ny, s.w, s.h) and p.y+p.h-ny < 16 then
        p.y = ny - p.h; p.vy = 0; p.ground = true; p.support = s
      end
    end
    if s.kind == 'gate' and s.timed then
      -- reja de losa: abierta mientras dure el mecanismo; no baja sobre el jugador
      local want = G.flags[s.lever] and true or false
      if want and not s.open then s.open = true; s.gone = true; S.play('gate', 0.8)
      elseif not want and s.open and not overlap(p.x, p.y, p.w, p.h, s.x-4, s.y, s.w+8, s.h) then s.open = false; s.gone = false; S.play('gate', 0.5, 1.3) end
      s.openT = approach(s.openT or 0, s.open and 1 or 0, dt*1.8)
    elseif s.kind == 'gate' and not s.open then
      local alive = false
      if s.lever then alive = not G.flags[s.lever]
      else for _, e in ipairs(G.enemies) do if e.zone == s.zone and e.state ~= 'dead' then alive = true; break end end end
      local wv = (not s.waved and s.wave) or (s.waved and not s.waved2 and s.wave2)
      if not alive and wv then
        -- refuerzos: caen al tejado cuando cae el último de la tanda anterior, y la reja sigue cerrada (wave2: tercera tanda)
        if s.waved then s.waved2 = true end
        s.waved = true; alive = true
        for _, d in ipairs(wv) do
          local e = G.addEnemy({x=d.x, y=d.y, kind=d.kind, zone=s.zone, sub=d.sub, gmax=d.gmax, tag=d.tag, minX=d.minX or s.x-460, maxX=d.maxX or s.x-30})
          e.y = e.y - (L.waveDrop or 520); e.ground = false; e.vy = 200; e.state = 'chase'; e.alert = 0.8
        end
        E.event('wave', s)
      end
      if not alive then s.open = true; s.gone = true; s.openT = 0; G.shake = max(G.shake, 6); S.play('gate', 0.8) end
    elseif s.openT then
      s.openT = min(1, s.openT + dt*1.4)
    end
    if s.crumble then
      if s.gone then
        s.rt = s.rt - dt
        if s.rt <= 0 then s.gone = false; s.ct = nil end
      elseif s.ct then
        s.ct = s.ct - dt
        if s.ct <= 0 then
          s.gone = true; s.rt = 2.6
          for i = 1, 8 do fx{kind='tile', x=s.x+rnd()*s.w, y=s.y+4, vx=(rnd()-0.5)*120, vy=rnd()*60, life=0.7, max=0.7, grav=1600, size=5+rnd()*5} end
          S.play('crumble', 0.6)
        end
      elseif p.support == s and p.ground then
        s.ct = 0.5
        S.play('hit', 0.25, 1.6)
      end
    end
  end
end

---------------------------------------------------------------- creación
local function newPlayer()
  return {kind='hero', x=L.start.x-14, y=L.start.y-90, w=28, h=90, vx=0, vy=0, face=1, ground=true, hp=5, maxhp=5,
    coyote=0, buf=0, jumps=1, airDash=true, dashT=0, dashCD=0, dashDir=1, lockT=0, wall=0, wallT=0, wallDir=0,
    sliding=false, atk=nil, atkQ=false, comboN=0, comboT=0, parryT=0, parryCD=0, parryOk=0, inv=0, hurtT=0,
    dead=false, deadT=0, runPh=0, animT=0, landT=0, ghostT=0}
end

local gBark, voiceN = 0, 0   -- gritos con voz (ver bark, más abajo)
local function newEnemy(d)
  local elite = d.kind == 'elite'
  local e = {kind=d.kind, w=28, h=elite and 97 or 90, vx=0, vy=0, face=-1, hp=elite and 9 or 3, state='patrol', t=0,
    home=d.x, zone=d.zone, animT=rnd()*3, runPh=0, flash=0, cool=0, chain=0, ground=true, alert=0, aimL=0}
  if d.kind == 'archer' or d.kind == 'sailor' then e.hp = 2; e.cool = 0.6 end
  if d.kind == 'halberd' then e.hp = 4 end
  voiceN = voiceN + 1; e.voice = voiceN % 3 + 1
  e.gmax = ({guard=3, monk=4, elite=8})[d.kind] or 0   -- aguante de la guardia
  e.guard, e.gT, e.combo, e.comboT = e.gmax, 0, 0, 0
  e.maxhp = e.hp
  -- variantes (capítulo 2): sub = 'thug' (matón: arena y pincha), 'club' (garrote que no se para), 'twin' (los Cordero)
  if d.sub then
    e.sub, e.skin, e.sc, e.label, e.side = d.sub, d.skin, d.sc, d.label, d.side
    if d.sub == 'bandolero' then e.skin = ({'bandolero', 'bandolero2', 'bandolero'})[e.voice]; e.sc = ({1, 1.06, 0.96})[e.voice] end   -- capítulo 5: dispara una vez y luego saca la espada
    if d.sub == 'lujan' then e.skin = 'lujan' end                       -- capítulo 4: el maestro y sus alumnos tienen figura propia
    if d.sub == 'alumno' then e.skin = ({'alumno', 'alumno2', 'alumno3'})[e.voice]; e.sc = ({1, 1.07, 1.03})[e.voice] end   -- tres alumnos distintos, cada uno con su voz
    e.gmax = d.gmax or 0; e.guard = e.gmax
    if d.hp then e.hp = d.hp; e.maxhp = d.hp end
    e.sandCD = L.sand and (d.sub == 'twin' and 3 or 0) or 1e9   -- la arena a los ojos se quitó (no se entendía): solo si el nivel pone L.sand
    if d.sub == 'twin' then e.state = 'wait' end
  end
  e.lamp = d.lamp                                                      -- corchete con linterna
  -- capítulo 3: watch = centinela de ronda que solo ve lo que alumbra; nokill = vencido, se arrodilla; tag = rótulo provisional
  e.watch, e.tag, e.nokill = d.watch, d.tag, d.nokill
  e.seeY, e.crane = d.seeY, d.crane                                    -- capítulo 6: el tirador de la grúa ve (y tira) desde arriba
  if d.sc then e.sc = d.sc end
  if d.face then e.face = d.face end
  if d.watch then e.sus = 0 end
  if d.minX then e.bounds = {d.minX, d.maxX} end
  e.x = d.x - e.w/2; e.y = d.y - e.h
  e.minX, e.maxX = d.x-200, d.x+200
  if d.still then e.still = true; e.state = 'still' end                -- quieto entre las figuras hasta que te acercas
  if elite and L.story and not d.sub then e.boss = true; e.phase = 1; e.state = 'wait' end -- jefe con fases y diálogo
  for _, s in ipairs(L.solids) do
    if s.y == d.y and not s.oneway and d.x >= s.x and d.x <= s.x+s.w then e.minX = s.x+12; e.maxX = s.x+s.w-12-e.w end
  end
  if e.bounds then e.minX, e.maxX = e.bounds[1], e.bounds[2] end
  if d.kind == 'archer' or d.kind == 'sailor' then
    -- lo que pisa un tirador: si es firme y hay sitio, puede pasearlo
    for _, s in ipairs(L.solids) do
      if s.y == d.y and not s.move and not s.crumble and s.kind ~= 'gate' and d.x >= s.x and d.x <= s.x+s.w and s.w > 130 then
        e.post = true; e.minX = max(e.minX, s.x+14); e.maxX = min(e.maxX, s.x+s.w-14-e.w)
      end
    end
  end
  e.steps = (d.kind == 'guard' or d.kind == 'monk' or elite) and not e.boss and not d.nokill and d.sub ~= 'twin' or nil     -- tiene juego de pies (los jefes no: su pelea queda como estaba)
  return e
end

-- para el guion: meter un enemigo nuevo o tumbar uno sin tocarlo
function G.addEnemy(d)
  local e = newEnemy(d)
  if d.minX then e.minX, e.maxX = d.minX, d.maxX end
  G.enemies[#G.enemies+1] = e
  return e
end
-- cámara lenta y acercamiento sobre el punto (x, y) del mundo
function G.finish(x, y, slow, zoom, hold)
  G.slowT = max(G.slowT or 0, slow); G.zoomT = max(G.zoomT or 0, hold or slow*1.6); G.zoomTo = zoom or 1.18
  G.zoomX, G.zoomY = x, y
end
function G.slay(e, dir)
  if e.state == 'dead' then return end
  e.hp = 0; e.state = 'dead'; e.t = 0; e.vx = dir*260; e.vy = -380; e.ground = false; e.deathKind = 1; e.shout = nil
end

function G.reset()
  for _, s in ipairs(L.solids) do
    s.bx, s.by = s.bx or s.x, s.by or s.y
    if s.move then s.move.a = nil end
    s.x, s.y = s.bx, s.by; s.gone = false; s.ct = nil; s.open = nil; s.openT = nil; s.waved = nil; s.waved2 = nil
  end
  G.p = newPlayer()
  G.enemies = {}
  G.flags, G.flagT = {}, {}
  G.hist, G.histT, G.rew, G.rewN, G.rewMax = {}, 0, nil, 3, 3
  for _, pl in ipairs(L.plates or {}) do pl.down = false end
  for _, z in ipairs(L.flows or {}) do z.k = nil end
  local boss = false
  for _, d in ipairs(L.enemies) do G.enemies[#G.enemies+1] = newEnemy(d); if d.kind == 'elite' then boss = true end end
  G.coins = {}
  for _, c in ipairs(L.coins) do G.coins[#G.coins+1] = {x=c.x, y=c.y, got=false} end
  G.gold, G.goldMax = 0, #G.coins
  G.fx, G.ghosts, G.bolts = {}, {}, {}
  G.cp = 1; G.cpFlash = 0
  G.cam = {x=0, y=120}; G.look = 0
  G.shake, G.hitstop, G.flash, G.fade, G.red = 0, 0, 0, 0, 0
  G.zoom, G.zoomT, G.slowT = 1, 0, 0
  G.t = 0; G.doorOpen = not boss; G.doorT = boss and 0 or 1; G.endT = 0; G.windNow = 0
  G.hintSeen = {}
  G.night = false; G.dusk = nil; G.hasGun = nil; G.gunN = 0; G.noSword = nil; G.memo = 0
  E.load()
end

function G.respawn(full)
  local p, c = G.p, L.checkpoints[G.cp]
  p.x = c.x - p.w/2; p.y = c.y - p.h; p.vx, p.vy = 0, 0
  D.reset()
  p.dead = false; p.inv = 1.5; p.hurtT = 0; p.atk = nil; p.dashT = 0; p.parryT = 0; p.ground = true
  p.jumps = 1; p.airDash = true; p.cape = nil; p.capeO = nil; p.P = nil; p.face = 1; p.rope = nil; p.swing = nil; p.splashed = nil; p.hang = nil; p.climb = nil
  p.hold = 0; p.charged = false; p.blindT = 0; p.slideT = 0; p.lock = nil; p.capaT = 0; p.finT = 0; SO.clear(p)
  if c.ride then for _, s in ipairs(L.solids) do if s.name == c.ride then p.y = c.y + (s.y-s.by) - p.h end end end
  G.fade = 1
  G.bolts = {}
  for _, s in ipairs(L.solids) do if s.crumble then s.gone = false; s.ct = nil end end
  G.hist = {}; G.rew = nil
  if full then
    p.hp = p.maxhp; G.rewN = G.rewMax; if G.hasGun then G.gunN = 1 end
    for _, e in ipairs(G.enemies) do
      if e.state ~= 'dead' then
        e.hp = e.maxhp; e.state = e.still and 'still' or 'patrol'; e.t = 0; e.vx = 0; e.chain = 0
        e.x = e.home - e.w/2
        if e.boss then
          local alone = true
          for _, o in ipairs(G.enemies) do if o.zone == 'jefe' and o.state ~= 'dead' then alone = false end end
          e.phase = alone and 2 or 1; e.state = alone and 'patrol' or 'wait'; e.shot = nil; e.shout = nil
        end
      end
    end
  end
  E.event('respawn', full)
end

---------------------------------------------------------------- daño
local function setState(e, st) e.state = st; e.t = 0; if st == 'windup' or st == 'aim' then e.atkN = (e.atkN or 0) + 1 end end

-- gritos con voz: cada guardia tiene una de tres voces; no hablan todos a la vez
local function bark(e, kind, force)
  local thug = e.sub == 'thug' or e.sub == 'club'
  local bank = thug and 'vt' or (e.sub == 'alumno' and 'va' or (e.sub == 'bandolero' and 'vb' or ((e.skin == 'valon' or e.skin == 'valon2' or e.skin == 'hachero') and not e.sub and 'vw' or 'vg')))      -- matones, alumnos de la escuela (capítulo 4) o guardias
  if e.boss or (e.sub and bank == 'vg') or e.kind == 'elite' or e.kind == 'monk' then return end
  if bank ~= 'vg' and not V.T[bank][kind] then return end
  if S.voiceBusy() or (not force and gBark > 0) then return end
  local ln = E.line or (E.q and E.q[1])
  if not force and ln and ln.who == 'GUARDIA' then return end   -- ya habla un guardia en un globo de la historia
  local txt = V.say(bank, kind, e.voice)
  if e.state ~= 'dead' then e.shout = txt; e.shoutT = 1.3 end
  gBark = 2.4
  local p = G.p
  if kind == 'alert' and p and (p.barkCD or 0) <= 0 and not p.sayIn then p.sayIn = 0.9; p.sayKind = 'start' end
end
-- el capitán suelta alguna de vez en cuando
local function pbark(kind, chance, cd)
  local p = G.p
  if S.voiceBusy() or (p.barkCD or 0) > 0 or p.dead or rnd() > (chance or 1) then return end
  p.shout = V.say('vmk', kind, nil, 0.85); p.shoutT = 1.4; p.barkCD = cd or 3.5
end

-- rivales de duelo: solo se les hiere tras pararles la espada (o cuando el guion los deja vendidos)
local DUELO = {serrana=true, mondragon=true, nuno=true, lesage=true, marques=true, galan=true, capguardia=true}
G.DUELO = DUELO
local function hitEnemy(e, dmg, dir, heavy)
  local p = G.p
  if e.state == 'kneel' then return end
  e.hitN = heavy == 'big' and 'h' or (p.atk and p.atk.n) or 3            -- con qué le dan: de ahí salen su parada, su gesto y su caída
  if e.state == 'wait' then
    -- el alguacil aún no pelea: lo para todo y aparta
    e.flash = 0.05; e.face = -dir
    sparks(e.x+e.w/2-dir*14, e.y+34, 6, -dir)
    G.hitstop = max(G.hitstop, 0.05); G.shake = max(G.shake, 3)
    p.vx = -dir*460
    S.play('block', 0.7, 0.9+rnd()*0.2)
    E.event('turno', e)
    return
  end
  if e.state == 'still' then e.guard = 0; setState(e, 'stun'); e.alert = 0.6 end -- golpe por sorpresa
  if e.watch and e.state == 'patrol' and dir == e.face and not e.nokill then
    -- centinela que no te ha visto, por la espalda: cae sin sentido, sin ruido
    e.hp = 0; setState(e, 'dead'); e.ko = true; e.vx = dir*120; e.shout = nil; e.lamp = false
    e.flash = 0.1; G.hitstop = max(G.hitstop, 0.06); S.play('thud', 0.7, 1.1)
    E.event('ko', e)
    return
  end
  if e.lamp then
    -- el primer tajo le apaga la linterna: a oscuras se queda quieto un momento
    e.lamp = false; e.guard = 0; setState(e, 'stun'); e.t = 0.5
    S.play('clang', 0.5, 1.8); E.event('lampout', e)
  end
  local big = heavy == 'big'
  if DUELO[e.sub] and e.state ~= 'stun' then
    -- la Serrana (capítulo 5): solo se la hiere mientras recarga las pistolas o tras pararle la espada
    e.flash = 0.05
    sparks(e.x+e.w/2-dir*14, e.y+34, 6, -dir)
    G.hitstop = max(G.hitstop, 0.05); G.shake = max(G.shake, 3)
    if p.ground then p.vx = -dir*300 end
    S.play('block', 0.7, 0.9+rnd()*0.2)
    E.event('lesson', e, 0)
    e.took = 0
    return
  end
  if DUELO[e.sub] then
    -- cada acierto, una herida; a la cuarta seguida se zafa de un salto
    e.hp = e.hp - 1; e.flash = 0.14; e.hurtDir = dir; e.took = (e.took or 0) + 1
    sparks(e.x+e.w/2, e.y+e.h*0.4, 10, dir); G.hitstop = max(G.hitstop, 0.09); G.shake = max(G.shake, 7)
    S.play('hit', 0.7, 0.9+rnd()*0.2)
    if e.hp <= 0 then
      e.hp = 0; setState(e, 'kneel'); e.vx = dir*120; e.shout = nil
      G.flash = 0.3; S.play('fanfare', 0.5); E.event('down', e)
    elseif e.took >= 4 then
      e.took = 0; setState(e, 'recover'); e.t = -0.5; e.vx = dir*520; e.guard = e.gmax
    end
    return
  end
  if e.sub == 'lujan' then
    -- el examen de Luján, en tres lecciones: 1) solo se le hiere tras pararle; 2) solo cede al golpe fuerte;
    -- 3) no ve por la izquierda: solo le entra lo que llega por la espalda
    local n = e.hp > 10 and 1 or (e.hp > 5 and 2 or 3)
    local ok = (n == 1 and e.state == 'stun') or (n == 2 and heavy) or (n == 3 and dir == e.face)
    if not ok then
      e.flash = 0.05
      sparks(e.x+e.w/2-dir*14, e.y+34, 6, -dir)
      G.hitstop = max(G.hitstop, 0.05); G.shake = max(G.shake, 3)
      if p.ground then p.vx = -dir*300 end
      S.play('block', 0.7, 0.9+rnd()*0.2)
      E.event('lesson', e, n)
      return
    end
    -- un acierto vale una herida, sin doblar: cada lección son cinco aciertos
    e.hp = e.hp - 1; e.flash = 0.14; e.hurtDir = dir
    sparks(e.x+e.w/2, e.y+e.h*0.4, 10, dir); G.hitstop = max(G.hitstop, 0.09); G.shake = max(G.shake, 7)
    S.play('hit', 0.7, 0.9+rnd()*0.2)
    if e.hp <= 0 then
      e.hp = 0; setState(e, 'kneel'); e.vx = dir*120; e.shout = nil
      G.flash = 0.3; S.play('fanfare', 0.5); E.event('down', e)
    else
      local m = e.hp > 10 and 1 or (e.hp > 5 and 2 or 3)
      if m ~= n then setState(e, 'recover'); e.t = -0.6; e.vx = dir*420; e.guard = e.gmax; E.event('lesson_up', e, m)
      elseif e.state ~= 'stun' then setState(e, 'hurt'); e.vx = dir*240 end
    end
    return
  end
  if e.boss and (e.phase or 1) >= 2 and e.state ~= 'stun' and not (e.phase == 3 and e.state == 'recover') then
    -- al alguacil no se le entra a golpes: lo desvía todo hasta que le paras la espada (o, ya furioso, cuando falla una carga)
    e.flash = 0.05
    sparks(e.x+e.w/2-dir*14, e.y+34, 6, -dir)
    G.hitstop = max(G.hitstop, 0.05); G.shake = max(G.shake, 3)
    if p.ground then p.vx = -dir*300 end
    S.play('block', 0.7, 0.9+rnd()*0.2)
    E.event('bossblock', e)
    return
  end
  -- ¿lo para? De frente y en guardia, el rival bloquea: el monje siempre; los demás, cuando insistes
  local st = e.state
  local monk = e.kind == 'monk'
  local ready = st == 'chase' or st == 'patrol' or st == 'block' or st == 'hurt' or st == 'feint'
  if e.gmax > 0 and e.guard > 0 and st ~= 'stun' and st ~= 'dead' and (monk or (dir ~= e.face and ready)) then
    local chance = e.kind == 'elite' and (e.combo >= 1 and 0.85 or 0.35) or (e.combo >= 1 and 0.65 or 0)
    if e.sub == 'alumno' then chance = e.combo >= 1 and 0.9 or 0.6 end                 -- los alumnos de la escuela paran casi todo
    if big or monk or st == 'block' or rnd() < chance then
      e.guard = big and 0 or e.guard - (heavy and 2 or 1); e.gT = 0
      e.flash = 0.05; e.vx = dir*150; e.face = -dir
      sparks(e.x+e.w/2-dir*14, e.y+34, 6, -dir)
      G.hitstop = max(G.hitstop, 0.05); G.shake = max(G.shake, 3)
      if p.ground then p.vx = -dir*200 end
      if e.guard <= 0 then
        -- guardia rota: queda abierto a la estocada
        e.guard = 0; setState(e, 'stun'); e.chain = 0
        ring(e.x+e.w/2, e.y+30, 44); sparks(e.x+e.w/2, e.y+30, 12, -dir, true)
        G.hitstop = 0.13; G.flash = 0.2; G.shake = max(G.shake, 8)
        S.play('clang', 0.8, 0.7)
        E.event('guardbreak', e)
      else
        setState(e, 'block')
        S.play('block', 0.7, 0.9+rnd()*0.2)
      end
      return
    end
  end
  if e.state == 'stun' then dmg = dmg*2 end
  if e.kind == 'halberd' and dir == e.face then dmg = dmg*2 end -- por la espalda
  e.hp = e.hp - dmg; e.flash = 0.14; e.hurtDir = dir
  e.combo = e.combo + 1; e.comboT = 1.1
  local cx, cy = e.x+e.w/2, e.y+e.h*0.4
  sparks(cx, cy, heavy and 12 or 7, dir)
  if heavy == 'big' then spr(3, cx, cy, 200, {life=0.3, grow=0.5, rot=rnd()*6}) else spr(2, cx+dir*26, cy, 120, {life=0.2, grow=0.3, sx=dir, rot=(rnd()-0.5)*0.5*dir}) end
  G.hitstop = max(G.hitstop, heavy and 0.09 or 0.05)
  G.shake = max(G.shake, heavy and 9 or 5)
  S.play('hit', 0.7, 0.9+rnd()*0.2)
  if (e.boss or e.sub == 'twin' or e.nokill) and e.hp <= 0 then
    -- vencido, no muerto: queda de rodillas y la espada sale volando
    e.hp = 0; setState(e, 'kneel'); e.vx = dir*160; e.shout = nil; e.order = nil
    fx{kind='blade', x=cx, y=e.y+30, vx=dir*320, vy=-560, life=1.0, max=1.0, grav=1500, size=30, rot=rnd()*6, spin=14*dir}
    sparks(cx, cy, 14, dir, true)
    G.shake = max(G.shake, 12); G.hitstop = max(G.hitstop, 0.14)
    G.finish(cx, e.y+30, 0.6, 1.25, 1.5)
    if e.boss then
      G.doorOpen = true; G.flash = 0.5; S.play('fanfare', 0.6)
      E.event('bossdown', e)
    elseif e.nokill then
      G.flash = 0.3; S.play('fanfare', 0.5); E.event('down', e)
    else
      G.flash = 0.3; E.event('twindown', e)
    end
    return
  end
  if e.boss then
    E.event('bosshit', e)
    if e.phase == 2 and e.hp <= 5 then
      -- sale del círculo de un empujón: se acabó la ciencia
      e.phase = 3; setState(e, 'recover'); e.t = -0.7; e.vx = dir*620; e.chain = 0; e.shout = nil
      E.event('fase3', e)
      return
    end
  end
  if e.kind == 'guard' and e.hp == 1 and e.zone ~= 'jefe' and not e.chaser and E.story and rnd() < 0.7 then
    -- el último de un grupo, malherido, tira la espada y se rinde
    local alone = true
    for _, o in ipairs(G.enemies) do if o ~= e and o.state ~= 'dead' and abs(o.x-e.x) < 520 and abs(o.y-e.y) < 260 then alone = false end end
    if alone then
      e.hp = 0; setState(e, 'dead'); e.yield = true; e.vx = dir*90; e.face = -dir; e.shout = nil
      fx{kind='blade', x=cx, y=e.y+30, vx=-dir*160, vy=-380, life=1.0, max=1.0, grav=1500, size=26, rot=rnd()*6, spin=10*dir}
      E.gv = e.voice; E.event('kill', e); E.event('yield', e)
      return
    end
  end
  -- soltura: al que está al borde del tejado, el golpe lo tira abajo (no a los jefes ni a quien aguanta el tajo)
  if L.soltura and e.hp > 0 and e.support and e.ground and not e.boss and not e.nokill and e.sub ~= 'twin' and e.kind ~= 'elite' and (heavy or e.kind ~= 'halberd') then
    local sup = e.support
    local edge = dir > 0 and (sup.x+sup.w - (e.x+e.w)) or (e.x - sup.x)
    if edge < (heavy and 150 or 64) then
      local bx, by, open = dir > 0 and sup.x+sup.w+24 or sup.x-24, e.y+e.h, true
      for _, o in ipairs(L.solids) do if not o.gone and bx > o.x and bx < o.x+o.w and o.y < by+70 and o.y+o.h > by-80 then open = false end end
      if open then e.hp = 0; e.shoved = true end
    end
  end
  if e.hp <= 0 then
    E.event('kill', e)
    setState(e, 'dead'); e.vx = dir*320; e.vy = -340; e.ground = false
    do  -- el último que quedaba en la pelea cae a cámara lenta
      local last = true
      for _, o in ipairs(G.enemies) do if o ~= e and o.state ~= 'dead' and o.state ~= 'kneel' and o.state ~= 'still' and abs(o.x-e.x) < 600 and abs(o.y-e.y) < 260 then last = false end end
      if last then G.finish(cx, e.y+30, 0.38, 1.16, 0.9); G.flash = max(G.flash, 0.18) end
      e.last = last and abs(e.x-p.x) < 170
      for _, o in ipairs(G.enemies) do if o ~= e and o.state ~= 'dead' and abs(o.x-e.x) < 420 and abs(o.y-e.y) < 200 then o.flinchT = 0.3 + rnd()*0.15 end end
    end
    if rnd() < 0.55 then bark(e, 'die', true) end
    pbark('kill', 0.4)
    -- remate según el lugar: junto al borde sale volando del tejado; contra un muro, se estrella
    local sup = e.support
    if sup and not e.boss then
      local edge = dir > 0 and (sup.x+sup.w - (e.x+e.w)) or (e.x - sup.x)
      local wall = false
      for _, s in ipairs(L.solids) do
        if not s.gone and not s.oneway and s ~= sup and s.y < e.y+e.h-10 and s.y+s.h > e.y+10 then
          local gap = dir > 0 and (s.x - (e.x+e.w)) or (e.x - (s.x+s.w))
          if gap > -6 and gap < 90 then wall = true end
        end
      end
      if wall then
        e.how = 'wall'; e.vx = dir*520; e.vy = -150; e.wallT = 0.12
      elseif edge < 130 then
        e.how = 'edge'; e.vx = dir*560; e.vy = -470; e.fall = true
      end
      if e.how then E.event('remate', e) end
    end
    S.play('thud', 0.6, 0.9+rnd()*0.2)
    -- cae según el golpe: por la espalda, de bruces; golpe fuerte, por los aires; estocada, doblado; revés, girando
    e.deathKind = (dir == e.face and 2) or (e.hitN == 'h' and 5) or (e.hitN == 3 and 6) or (e.hitN == 2 and 4) or (rnd() < 0.4 and 3 or 1)
    fx{kind='blade', x=cx, y=e.y+30, vx=dir*(140+rnd()*160), vy=-420-rnd()*160, life=1.0, max=1.0, grav=1500, size=e.kind == 'halberd' and 46 or 26, rot=rnd()*6, spin=(9+rnd()*8)*dir}
    p.killT = 1.5
    if e.shoved and e.how == 'edge' then SO.link(p, 'patada') end
    if (e.last or (e.shoved and e.how == 'edge')) and p.ground and not e.fall0 then
      -- el último cae con un remate propio: junto a un borde o un muro, patada; a los de arma pesada les da la espalda; al resto los desarma
      local style = e.how and 'patada' or ((e.kind == 'halberd' or e.sub == 'thug' or e.sub == 'club' or e.hitN == 2) and 'espalda' or 'desarme')
      p.finK = style; p.finT = 0.95; p.endAtk = true
      if style == 'patada' then e.vx = e.vx*1.15; S.play('thud', 0.7, 1.2); dust(e.x+e.w/2, e.y+50, 6, dir) end
    end
    if e.kind == 'halberd' and e.sub ~= 'club' then   -- el asta se parte en dos
      fx{kind='blade', wood=true, x=cx+dir*10, y=e.y+40, vx=dir*(150+rnd()*90), vy=-250-rnd()*90, life=0.9, max=0.9, grav=1500, size=30, rot=rnd()*6, spin=-9*dir}
    end
    if e.boss or e.kind == 'elite' then p.bowT = 2.3 end           -- reverencia (empieza cuando se queda quieto)
    local n = e.kind == 'elite' and 14 or 5
    sparks(cx, cy, n, dir, true)
    G.shake = max(G.shake, 12); G.hitstop = max(G.hitstop, 0.12)
    if e.kind == 'elite' then G.doorOpen = true; G.flash = 0.5; S.play('fanfare', 0.6) end
    return
  end
  if e.state == 'stun' then e.vx = dir*120; return end
  if (e.kind == 'elite' or e.kind == 'halberd') and not heavy then e.vx = e.vx + dir*90; return end -- aguanta los tajos ligeros
  setState(e, 'hurt'); e.vx = dir*(heavy and 520 or 260); e.chain = 0
  pbark('hit', 0.2)
end

local function hurtPlayer(dir)
  local p = G.p
  p.hurtN = (p.hurtN or 0) + 1; p.hurtBack = dir == p.face; p.lock = nil; p.capaT = 0; p.finT = 0; SO.clear(p)
  p.hp = p.hp - 1; p.atk = nil; p.hold = 0; p.charged = false; p.dashT = 0; p.parryT = 0; p.hang = nil; p.climb = nil
  G.shake = max(G.shake, 12); G.hitstop = max(G.hitstop, 0.08); G.red = 0.5
  sparks(p.x+p.w/2, p.y+30, 8, dir)
  S.play('hurt', 0.7)
  E.event('hurt')
  if p.hp > 0 then p.barkCD = 0; pbark('hurt', 0.75) end
  if p.hp <= 0 then
    p.dead = true; p.deadT = 1.3; p.vx = dir*300; p.vy = -420; p.ground = false
  else
    p.inv = 1.1; p.hurtT = 0.32; p.vx = dir*340; p.vy = -360; p.ground = false
  end
end

G.hit, G.hurt = hitEnemy, hurtPlayer   -- para el guion: lámparas que caen, derrumbes
G.manos = {moveX=moveX, moveY=moveY, touching=touching, dust=dust}
G.moveX, G.moveY, G.dust = moveX, moveY, dust   -- para el segundo jugador (dos.lua)

---------------------------------------------------------------- rebobinar
-- Se guarda dónde estaba el Capitán los últimos segundos. Rebobinar lo devuelve atrás (con la vida
-- que tenía) mientras el mundo espera. Tres cargas, que se reponen en los faroles.
local function startRewind(auto)
  if G.rew or G.rewN <= 0 or #G.hist < 10 then return false end
  G.rewN = G.rewN - 1
  G.rew = {n=0, acc=0, auto=auto}
  local p = G.p
  p.dead = false; p.lock = nil; p.capaT = 0; p.finT = 0; SO.clear(p); p.atk = nil; p.dashT = 0; p.parryT = 0; p.rope = nil; p.swing = nil; p.hurtT = 0; p.sliding = false; p.splashed = nil; p.hang = nil; p.climb = nil
  G.rew.snd = S.play('rewind', 0.6)
  E.event('rewind', auto)
  return true
end

---------------------------------------------------------------- jugador
-- empieza un forcejeo (solo donde el nivel lo permite: L.lock)
local function startLock(p, e)
  -- En la Sala de armas (L.lock), con cualquier rival de espada con nombre; en los capítulos (2.61), solo con los jefes de espada:
  -- Gil Cordero, Luján, la Serrana y don Nuño. Fuera quedan Bracamonte (no lleva sub), Vogel y Blas (alabarda) y Mondragón (la caja).
  if not (L.lock or e.nokill or e.sub == 'twin') then return false end
  if p.lock or (p.lockCD or 0) > 0 or not p.ground or not e.ground or e.kind ~= 'elite' or not e.sub or e.sub == 'mondragon' or G.noSword then return false end
  if abs((p.y+p.h)-(e.y+e.h)) > 6 then return false end
  local hard = e.boss or e.nokill or e.sub == 'twin'
  local first = not G.lockSeen; G.lockSeen = true                 -- la primera vez el aro va despacio, para verlo venir
  p.lock = {e=e, t=0, lead=first and 1.7 or 0.72, at=first and 1.85 or 0.85, win=first and 0.22 or 0.15, left=hard and 2 or 1, push=1}
  p.atk = nil; p.atkQ = false; p.guarding = false; p.parryT = 0; p.dashT = 0; p.hold = 0; p.charged = false; p.vx = 0
  p.face = sign(e.x-p.x) ~= 0 and sign(e.x-p.x) or p.face; e.face = -p.face
  setState(e, 'lock'); e.vx = 0; e.chain = 0; e.struck = true
  local want = p.x+p.w/2 + p.face*78 - e.w/2                     -- a la distancia justa para que las hojas se crucen; el rival cede el sitio
  moveX(e, max(-60, min(60, want - e.x)))
  G.finish(p.x+p.w/2+p.face*39, p.y+10, 0.12, 1.24, (hard and 2.1 or 1.2) + (first and 1 or 0))
  E.event('lock', e)
  if first and not L.lock then E.note('¡Espadas trabadas! Pulsa ESPADA justo cuando el aro se cierre', 4) end
  return true
end

local function startAttack(p, mx, down)
  local n
  if not p.ground then n = down and 'down' or 'air' else n = (p.comboT > 0 and p.comboN < 3) and p.comboN+1 or 1 end
  local resp = false
  if p.parryOk > 0 and p.ground then n = 3; p.parryOk = 0; resp = true end -- respuesta: tras parar, la estocada a fondo sale directa
  if mx ~= 0 then p.face = sign(mx) end
  -- juego de pies: si venía rompiendo distancia, el tajo sale hacia el rival sin girarse (si no, manda la dirección pulsada:
  -- hay palancas y sogas que cortar aunque haya un rival a la espalda)
  local away = p.ground and p.foeDir and mx == -p.foeDir and p.retreat
  if away then p.face = p.foeDir end
  -- variante del golpe (solo dibujo: tiempos y alcance son los mismos). Cada serie nueva cambia de dibujo
  local v = 0
  if n == 1 then p.serie = ((p.serie or -1) + 1) % 3; v = (abs(p.vx) > 300 and not away) and 'run' or p.serie
  elseif n == 2 then v = p.serie or 0
  elseif n == 3 then v = resp and 'resp' or (p.serie or 0)
  elseif n == 'air' then p.airN = (p.airN or 0) + 1; v = p.airN % 2 end
  if G.noSword and n ~= 'air' then v = 0 end
  p.atk = {n=n, v=v, t=0, dur=(n == 3 and 0.40) or (n == 'down' and 0.34) or 0.26, hit={}}
  p.atkQ = false; p.parryT = 0
  if away and n ~= 3 then p.vx = -p.face*150                      -- tajo retrocediendo
  elseif n == 3 then p.vx = p.face*560 elseif n ~= 'air' then p.vx = p.face*230 end
  S.play('swish', 0.45, n == 3 and 0.8 or (0.95+rnd()*0.2))
  if not G.noSword then
    local cx, cy, f = p.x+p.w/2, p.y+34, p.face
    if n == 3 then spr(6, cx+f*96, cy+2, 150, {a=0.8, life=0.22, sx=f, grow=0.15, delay=0.12, ride=p, dx=f*96, dy=36})
    elseif n == 1 then spr(5, cx+f*50, cy-2, 132, {a=0.5, life=0.17, sx=f, sy=(v == 1 or v == 'run') and -1 or nil, grow=0.12, delay=0.07, ride=p, dx=f*52, dy=32})
    elseif n == 2 then spr(5, cx+f*50, cy+2, 132, {a=0.5, life=0.17, sx=f, sy=v ~= 1 and -1 or nil, grow=0.12, delay=0.07, ride=p, dx=f*52, dy=36})
    elseif n == 'air' and v ~= 1 then spr(5, cx+f*40, cy, 150, {a=0.5, life=0.2, sx=f, grow=0.15, delay=0.03, ride=p, dx=f*40, dy=30}) end
  end
end

local function attackBox(p)
  local a, cx = p.atk, p.x+p.w/2
  local reach, back, top, bot = 96, 6, p.y-24, p.y+p.h
  if a.n == 'h' then reach = a.long and 185 or 140; top = p.y-34
  elseif a.n == 3 then reach = 128; top = p.y+8; bot = p.y+p.h-14
  elseif a.n == 'air' then reach = 96; back = 40; top = p.y-34; bot = p.y+p.h+22
  elseif a.n == 'down' then return cx-32, p.y+p.h-18, 64, 84 end
  if G.noSword then reach = reach*(type(G.noSword) == 'number' and G.noSword or 0.5) end                 -- capítulo 7: sin espada, un cuchillo de cocina
  local x0 = p.face > 0 and cx-back or cx-reach
  return x0, top, reach+back, bot-top
end

local function updatePlayer(dt, I)
  local p = G.p
  p.animT = p.animT + dt
  p.dashCD = max(0, p.dashCD-dt); p.lockT = max(0, p.lockT-dt); p.inv = max(0, p.inv-dt)
  p.hurtT = max(0, p.hurtT-dt); p.comboT = max(0, p.comboT-dt); p.landT = max(0, p.landT-dt)
  p.buf = max(0, p.buf-dt); p.parryT = max(0, p.parryT-dt); p.parryCD = max(0, p.parryCD-dt)
  p.wallT = max(0, p.wallT-dt); p.parryOk = max(0, p.parryOk-dt)
  p.blindT = max(0, (p.blindT or 0)-dt)
  -- tiempos de los gestos (solo dibujo)
  p.flipT = max(0, (p.flipT or 0)-dt); p.kickT = max(0, (p.kickT or 0)-dt); p.clashT = max(0, (p.clashT or 0)-dt)
  p.blockT = max(0, (p.blockT or 0)-dt); p.crouchT = max(0, (p.crouchT or 0)-dt)
  if p.ground or p.atk or p.hang or p.climb or p.rope or p.swing or p.dashT > 0 or p.hurtT > 0 or p.sliding then p.flipT = 0 end

  p.capaT = max(0, (p.capaT or 0)-dt); p.capaCD = max(0, (p.capaCD or 0)-dt); p.finT = max(0, (p.finT or 0)-dt); p.lockCD = max(0, (p.lockCD or 0)-dt)
  if p.lock then
    -- espadas trabadas: aguantan pecho contra pecho hasta que el aro se cierra. Quien acierta (ESPADA a tiempo) empuja al otro
    local lk, e = p.lock, p.lock.e
    lk.t = lk.t + dt; lk.push = max(0, (lk.push or 0) - dt*3)
    p.vx = 0; p.inv = max(p.inv, 0.1); p.atk = nil; p.atkQ = false; p.runPh = 0
    if e.state ~= 'lock' or e.gone or p.dead then p.lock = nil; return end
    if rnd() < dt*26 then sparks(p.x+p.w/2+p.face*39, p.y+4, 1, rnd() < 0.5 and 1 or -1) end
    local hit = I.atkP and abs(lk.t - lk.at) < lk.win
    if hit and lk.left > 1 then
      -- a los jefes hay que ganarles dos veces
      lk.left = lk.left - 1; lk.t = 0; lk.lead = 0.55; lk.at = 0.6; lk.push = 1
      sparks(p.x+p.w/2+p.face*39, p.y+4, 10, p.face, true); S.play('clang', 0.6, 1.4); G.shake = max(G.shake, 6)
    elseif hit then
      p.lock = nil; p.lockCD = 5; p.vx = p.face*160; p.parryOk = 0.6
      setState(e, 'stun'); e.t = e.kind == 'elite' and 0.5 or 0.3; e.guard = 0; e.vx = p.face*430; e.chain = 0
      spr(1, p.x+p.w/2+p.face*39, p.y+4, 240, {life=0.32, grow=0.5, rot=rnd()*6}); sparks(p.x+p.w/2+p.face*39, p.y+4, 14, p.face, true)
      G.hitstop = 0.1; G.shake = max(G.shake, 10); S.play('clang', 0.8, 0.8); E.event('lockwin', e); pbark('parry', 0.6)
    elseif (I.atkP and lk.t > 0.12) or lk.t > lk.at + lk.win then
      -- a destiempo: el que sale empujado es él. No quita vida, pero queda vendido un momento
      p.lock = nil; p.lockCD = 5; p.vx = -p.face*520; p.clashT = 0.4; p.lockT = 0
      setState(e, 'chase'); e.cool = 0.25; e.vx = p.face*0
      sparks(p.x+p.w/2+p.face*39, p.y+4, 8, -p.face); G.shake = max(G.shake, 7); S.play('block', 0.8, 0.8); E.event('locklose', e)
    end
    return
  end

  if p.dead then
    p.deadT = p.deadT - dt
    p.vy = min(p.vy + GRAV_DOWN*dt, MAXFALL); p.vx = approach(p.vx, 0, (p.ground and FRIC or 300)*dt)
    moveX(p, p.vx*dt); moveY(p, p.vy*dt)
    if p.deadT <= 0 or p.y > L.killY then G.respawn(true) end
    return
  end

  p.ropeCD = max(0, (p.ropeCD or 0)-dt)
  if p.rope then
    -- colgado de una soga: resbala cuesta abajo cada vez más rápido; saltar o la carrera lo sueltan
    local r = p.rope
    r.sp = min(r.sp + 520*dt, 700)
    r.u = r.u + r.sp*dt/r.len
    local px, py = r.x1+(r.x2-r.x1)*r.u, r.y1+(r.y2-r.y1)*r.u
    p.x = px - p.w/2; p.y = py + 2
    p.face = r.dir; p.ground = false; p.support = nil; p.jumps = 1; p.airDash = true; p.atk = nil; p.sliding = false
    p.vx = r.dir*r.sp*abs(r.x2-r.x1)/r.len; p.vy = r.sp*(r.y2-r.y1)/r.len
    local blocked = false
    for _, s in ipairs(L.solids) do
      if not s.oneway and not s.gone and overlap(p.x, p.y, p.w, p.h, s.x, s.y, s.w, s.h) then blocked = true; break end
    end
    if I.jumpP or I.dashP or r.u >= 1 or blocked then
      p.rope = nil; p.ropeCD = 0.35; p.buf = 0
      if I.jumpP then p.vy = -JUMP*0.8; S.play('jump', 0.4) end
      if blocked then p.x = p.x - r.dir*6; p.vx = 0 end
    else
      if rnd() < dt*20 then fx{kind='spark', x=px, y=py, vx=-r.dir*120, vy=-40, life=0.2, max=0.2, grav=300, size=1.5} end
      return
    end
  end

  -- el garfio de la Urraca (capítulo 4): saltando cerca de una argolla (L.hooks), la soga se engancha y Montiel se balancea
  -- como un péndulo. Se suelta solo al subir por el otro lado, o antes con SALTO.
  p.swingCD = max(0, (p.swingCD or 0)-dt)
  if p.ground then p.lastHook = nil end
  if p.swing then
    local w = p.swing
    w.t = w.t + dt
    w.om = w.om - (2200/w.len)*math.sin(w.a)*dt
    w.a = w.a + w.om*dt
    local hx, hy = w.x + math.sin(w.a)*w.len, w.y + math.cos(w.a)*w.len
    p.x = hx - p.w/2; p.y = hy - 6
    p.face = w.dir; p.ground = false; p.support = nil; p.atk = nil; p.sliding = false; p.dashT = 0
    p.vx = w.len*w.om*math.cos(w.a); p.vy = -w.len*w.om*math.sin(w.a)
    local blocked = false
    for _, s in ipairs(L.solids) do
      if not s.oneway and not s.gone and overlap(p.x, p.y, p.w, p.h, s.x, s.y, s.w, s.h) then blocked = true; break end
    end
    local auto = w.a*w.dir > 0.85 or (w.a*w.dir > 0.1 and w.om*w.dir <= 0)
    if blocked or auto or (w.t > 0.12 and (I.jumpP or I.dashP)) then
      p.swing = nil; p.swingCD = 0.3; p.buf = 0; p.jumps = 1; p.airDash = true
      if blocked then p.x = p.x - w.dir*8; p.vx = 0; p.vy = 0
      else
        -- sale despedido hacia delante y arriba, con brío de sobra para llegar a la argolla siguiente
        local sp = max(860, sqrt(p.vx*p.vx + p.vy*p.vy))
        local ang = max(0.45, min(0.95, w.a*w.dir))
        p.vx = w.dir*math.cos(ang)*sp; p.vy = -math.sin(ang)*sp
        p.lockT = 0.12
        S.play('jump', 0.4, 1.2)
      end
      E.event('unhook', w)
    else
      return
    end
  elseif L.hooks and not p.ground and p.swingCD <= 0 and not p.hang and not p.climb and p.hurtT <= 0 and p.dashT <= 0 then
    -- la soga cuelga de la argolla (h.len): se agarra sola al pasar con las manos cerca de su mitad de abajo
    local hx, hy = p.x+p.w/2, p.y+6
    local best, bd
    for _, h in ipairs(L.hooks) do
      if h ~= p.lastHook and abs(h.x-hx) < 46 and hy > h.y + h.len*0.35 and hy < h.y + h.len + 30 then
        best = h; bd = sqrt((h.x-hx)^2 + (h.y-hy)^2)
      end
    end
    if best then
      local len = max(150, bd)
      p.lastHook = best
      local a0 = math.atan2(hx-best.x, hy-best.y)
      local dir = (abs(p.vx) > 60 and sign(p.vx)) or p.face
      -- brío mínimo para subir por el otro lado, venga como venga
      local need = sqrt(max(0, 2*(2200/len)*(math.cos(a0) - math.cos(1.1)))) + 0.35
      local om = (p.vx*math.cos(a0) - p.vy*math.sin(a0))/len
      p.swing = {x=best.x, y=best.y, len=len, a=a0, om=dir*max(abs(om), need), dir=dir, t=0, hook=best}
      p.atk = nil; p.dashT = 0; p.parryT = 0; p.buf = 0; p.hold = 0; p.charged = false
      S.play('rope', 0.7, 1.2)
      E.event('hook', best)
      return
    end
  end

  if L.soltura then
    p.holdUp = max(0, (p.holdUp or 0) - dt); if p.holdUp > 0 then I.jump = true end
    if p.wr or p.bar or p.vrun or p.vault or p.tap or p.zip or p.shim then p.airT = (p.airT or 0) + dt; p.calmT = 0; p.sheathK = 0; p.landT = 0 end
    if SO.step(p, I, dt, G.manos) then return end
  end

  local mx = I.mx or 0
  if abs(mx) < 0.3 then mx = 0 else mx = sign(mx) end
  if p.hurtT > 0 then mx = 0 end
  -- datos para la animación: giro, frenada, tiempo en el aire, calma
  local face0, vx0 = p.face, p.vx
  p.turnT = max(0, (p.turnT or 0)-dt); p.rollT = max(0, (p.rollT or 0)-dt); p.killT = max(0, (p.killT or 0)-dt)
  gBark = max(0, gBark-dt); p.barkCD = max(0, (p.barkCD or 0)-dt); p.shoutT = max(0, (p.shoutT or 0)-dt)
  if p.sayIn then
    p.sayIn = p.sayIn - dt
    if p.sayIn <= 0 then p.sayIn = nil; pbark(p.sayKind, 0.6, 9) end
  end
  p.airT = p.ground and 0 or (p.airT or 0) + dt
  p.braking = p.ground and mx == 0 and not p.atk and p.parryT <= 0
  p.calmT = (p.calmT or 0) + dt
  if p.atk or p.parryT > 0 or p.hurtT > 0 or I.atkP or I.parryP or I.atk then p.calmT = 0; p.sheathK = 0 end
  local nearE, look = false, 0
  local foeD = 230
  p.foeDir = nil
  for _, e in ipairs(G.enemies) do
    local ddx, ddy = (e.x-p.x), (e.y-p.y)
    -- el rival que tiene encima y le hace frente: Montiel no le pierde la cara (juego de pies)
    if p.ground and abs(ddx) < foeD and abs(ddx) > 8 and abs(ddy) < 50 and not e.ko and e.state ~= 'dead' and e.state ~= 'kneel' and e.state ~= 'still'
      and e.state ~= 'wait' and e.state ~= 'patrol' and e.state ~= 'talk' and not e.gone then
      foeD = abs(ddx); p.foeDir = sign(ddx)
    end
    if e.state ~= 'dead' and e.state ~= 'kneel' and e.state ~= 'still' and abs(ddx) < 560 and abs(ddy) < 240 then
      nearE = true
      if ddx*p.face > 0 then look = max(-0.6, min(0.6, math.atan2(ddy, abs(ddx)))) end
    end
  end
  if nearE then p.calmT = 0 end
  if p.finT > 0 and (I.jumpP or I.dashP or I.parryP or not p.ground or p.hurtT > 0 or (p.finT < 0.7 and mx ~= 0)) then p.finT = 0 end
  -- gestos: saluda con la espada al rival que le sale al paso; cualquier acción los corta
  p.noFoeT = p.foeDir and 0 or (p.noFoeT or 9) + dt
  if p.foeDir and (p.lastFoeGap or 9) > 2.5 and p.ground and not p.atk and not G.noSword then p.saluteT = 0.8 end
  p.lastFoeGap = p.noFoeT
  p.saluteT = max(0, (p.saluteT or 0) - dt); p.bowT = max(0, (p.bowT or 0) - dt)
  if p.atk or p.parryT > 0 or p.hurtT > 0 or p.dashT > 0 or not p.ground or abs(p.vx) > 60 then p.saluteT = 0 end
  if p.hurtT > 0 or (p.bowT < 1.7 and (p.atk or p.parryT > 0 or p.dashT > 0 or not p.ground or abs(p.vx) > 60)) then p.bowT = 0 end
  p.look = (p.look or 0) + (look-(p.look or 0))*min(1, dt*6)
  p.sheathK = approach(p.sheathK or 0, (p.calmT > 3.5) and 1 or 0, dt*(p.calmT > 3.5 and 2.2 or 7))
  if I.jumpP then p.buf = 0.13 end
  local can = p.hurtT <= 0

  -- colgado de una cornisa, o subiendo a pulso
  p.hangCD = max(0, (p.hangCD or 0)-dt)
  if p.climb then
    local c = p.climb
    c.t = c.t + dt
    local k = min(1, c.t/(c.fast and 0.15 or 0.26))
    p.y = c.y0 + (c.y1-c.y0)*min(1, k*1.7); p.x = c.x0 + (c.x1-c.x0)*max(0, k*2.2-1.2)
    p.vx, p.vy = 0, 0; p.ground = false
    if k >= 1 then p.climb = nil; p.ground = true; p.landT = 0.1; p.jumps = 1; p.airDash = true
      if c.fast then p.landT = 0; p.vx = (c.x1 > c.x0 and 1 or -1)*RUN*0.9; SO.link(p, 'cornisa') end
    end
    return
  end
  if p.hang then
    local h = p.hang
    local s, d = h.s, h.d
    if s.gone or not can then p.hang = nil; p.hangCD = 0.4
    else
      h.t = h.t + dt
      p.vx, p.vy = 0, 0; p.y = s.y + 4; p.face = d; p.ground = false; p.sliding = false
      p.jumps = 1; p.airDash = true; p.atk = nil
      if I.down then p.hang = nil; p.hangCD = 0.45
      elseif p.buf > 0 and mx == -d then p.hang = nil; p.hangCD = 0.3; p.wallT = 0.11; p.wallDir = d; p.wjX = nil   -- salta hacia fuera
      elseif p.buf > 0 or (mx == d and h.t > (h.fast and 0.04 or 0.16)) then
        p.climb = {t=0, x0=p.x, y0=p.y, x1=h.tx, y1=s.y-p.h, fast=h.fast}; p.hang = nil; p.buf = 0
        S.play('jump', 0.3, 0.8); E.event('climb')
        return
      else return end
    end
  end

  -- golpe de capa: PARADA dos veces seguidas. Ciega un momento a los que tenga delante y barre los virotes; a los jefes solo los aparta
  if I.parryP and can and p.ground and not G.noSword and p.parryT > 0 and p.parryT < PARRY_T-0.05 and p.capaCD <= 0 and p.dashT <= 0 and p.slideT == 0 and not p.under then
    p.capaT = 0.42; p.capaCD = 3; p.capaHit = false; p.parryT = 0; p.parryCD = 0.3; p.atk = nil; p.atkQ = false; p.inv = max(p.inv, 0.16)
    if mx ~= 0 then p.face = mx end
    S.play('dash', 0.5, 0.8); I.parryP = false
  end
  if p.capaT > 0 and (not p.ground or p.dashT > 0 or p.hurtT > 0) then p.capaT = 0 end
  if p.capaT > 0 and p.capaT < 0.26 and not p.capaHit then
    p.capaHit = true
    local cx = p.x+p.w/2
    dust(cx+p.face*50, p.y+p.h, 4, p.face)
    for _, e in ipairs(G.enemies) do
      local d = (e.x+e.w/2-cx)*p.face
      if d > -10 and d < 125 and abs(e.y-p.y) < 70 and e.state ~= 'dead' and e.state ~= 'kneel' and e.state ~= 'still' and e.state ~= 'wait' then
        if e.boss or e.nokill or e.sub == 'twin' then
          if e.state == 'chase' or e.state == 'recover' then e.vx = p.face*260 end
        else
          setState(e, 'stun'); e.t = 0.7; e.capaT = 1.0; e.vx = p.face*110; e.chain = 0; e.lamp = false
          S.play('thud', 0.35, 1.5); E.event('capa', e)
        end
      end
    end
    for _, b in ipairs(G.bolts) do
      if b.from == 'enemy' and (b.x-cx)*p.face > -10 and (b.x-cx)*p.face < 130 and abs(b.y-p.y-40) < 70 then b.life = 0; sparks(b.x, b.y, 5, p.face) end
    end
  end

  -- parada
  if I.parryP and can and not G.noSword and p.parryT <= 0 and p.parryCD <= 0 and p.dashT <= 0 then
    p.parryT = PARRY_T; p.parryCD = 0.62; p.atk = nil; p.atkQ = false   -- se puede volver a parar casi al acabar el gesto
    if mx ~= 0 then p.face = mx end
    S.play('swish', 0.25, 1.5)
  end
  -- pistola de rueda (capítulo 6): un tiro por farol. Apunta sola al enemigo más cercano que tengas delante
  p.gunT = max(0, (p.gunT or 0)-dt)
  p.down = I.down and p.ground and true or false          -- agachado: para pagar (capítulo 7)
  if I.gunP and G.hasGun and can and p.dashT <= 0 and not p.hang and not p.climb then
    if (G.gunN or 0) > 0 then
      G.gunN = G.gunN - 1; p.atk = nil; p.atkQ = false; p.gunT = 0.4
      if mx ~= 0 then p.face = mx end
      local ox, oy = p.x+p.w/2+p.face*30, p.y+30
      local best, bd
      for _, e in ipairs(G.enemies) do
        if e.state ~= 'dead' and e.state ~= 'kneel' then
          local ex, ey = e.x+e.w/2-ox, e.y+e.h*0.4-oy
          if ex*p.face > 20 and abs(ex) < 1000 and abs(ey) < 460 and abs(ey) < abs(ex)*1.7 + 40 then
            local d = abs(ex) + abs(ey)*1.5
            if not bd or d < bd then best, bd = {ex, ey}, d end
          end
        end
      end
      local vx, vy = p.face*1700, 0
      if best then local d = math.sqrt(best[1]^2 + best[2]^2); vx, vy = best[1]/d*1700, best[2]/d*1700 end
      G.bolts[#G.bolts+1] = {x=ox, y=oy, vx=vx, vy=vy, life=0.9, from='player', shot=true, gun=true}
      for i = 1, 10 do fx{kind='gold', x=ox, y=oy, vx=p.face*(120+rnd()*260), vy=(rnd()-0.5)*200, life=0.25, max=0.25, grav=200, size=2.5} end
      p.vx = p.vx - p.face*160
      S.play('thunder', 0.8, 1.8); G.flash = max(G.flash, 0.3); G.shake = max(G.shake, 10)
      -- el tiro se oye en toda la zona: los que estén cerca vienen a por ti
      for _, e in ipairs(G.enemies) do
        if e.state ~= 'dead' and abs(e.x - p.x) < 1300 and abs(e.y - p.y) < 300 and not e.deaf then e.hunt = true end
      end
      if VERBOSE then print('GUN', floor(ox), floor(oy), floor(vx), floor(vy), best and 'aim' or 'recto') end
      E.event('gun', p)
    else
      S.play('block', 0.4, 2.2); E.event('gunempty', p)
    end
  end
  -- guardia: con el botón de parar mantenido aguanta los golpes de frente (sin aturdir al rival; eso es de la parada a tiempo)
  p.guarding = p.capaT <= 0 and I.parry and can and not G.noSword and p.ground and not p.atk and p.dashT <= 0 and not p.hang and not p.climb or false
  if p.guarding and p.parryT <= 0 and mx ~= 0 then p.face = mx end
  -- barrido: abajo + carrera en el suelo. Pasa por debajo de tajos y virotes y derriba al guardia que pilla
  p.slideT = max(0, (p.slideT or 0)-dt); p.slideCD = max(0, (p.slideCD or 0)-dt)
  local slid = false
  if I.dashP and I.down and can and p.ground and p.dashT <= 0 and p.slideT <= 0 and p.slideCD <= 0 then
    slid = true
    p.slideT = 0.48; p.slideCD = 0.9; p.slideDir = mx ~= 0 and mx or p.face; p.face = p.slideDir
    p.atk = nil; p.atkQ = false; p.parryT = 0; p.slideHit = {}
    dust(p.x+p.w/2, p.y+p.h, 7, -p.slideDir)
    S.play('dash', 0.45, 0.75); E.event('slide')
  end
  if p.slideT > 0 and not p.ground then p.slideT = 0 end
  p.low = p.slideT > 0.06
  -- paso bajo: mientras tenga techo encima sigue tumbado (no se levanta dentro de la piedra)
  p.under = false
  if p.slideT > 0 then
    for _, s in ipairs(L.solids) do
      if s.crawl and not s.gone and overlap(p.x, p.y, p.w, p.h-46, s.x-8, s.y, s.w+16, s.h) then
        p.slideT = max(p.slideT, 0.1); p.low = true; p.under = true; p.buf = 0; break
      end
    end
  end
  if p.slideT > 0 then
    p.guarding = false
    for _, e in ipairs(G.enemies) do
      if e.state ~= 'dead' and e.state ~= 'kneel' and e.state ~= 'still' and e.state ~= 'wait' and not p.slideHit[e] and not e.boss and e.kind ~= 'halberd' and e.sub ~= 'twin'
        and overlap(p.x-6, p.y+40, p.w+12, p.h-40, e.x, e.y, e.w, e.h) then
        -- zancadilla: cae de espaldas, con la guardia rota un momento
        p.slideHit[e] = true
        e.guard = 0; e.state = 'stun'; e.t = 0.7; e.vx = p.slideDir*240; e.chain = 0
        if G.busy == e then G.busy = nil end
        sparks(e.x+e.w/2, e.y+e.h-10, 6, p.slideDir); G.hitstop = max(G.hitstop, 0.06); G.shake = max(G.shake, 5)
        S.play('thud', 0.5, 1.3)
      end
    end
  end
  -- carrera (dash)
  if I.dashP and not slid and p.slideT <= 0 and can and p.dashT <= 0 and p.dashCD <= 0 and (p.ground or p.airDash) then
    p.dashT = DASH_T
    p.dashDir = mx ~= 0 and mx or ((p.sliding and -p.wall) or p.face)
    p.face = p.dashDir
    if not p.ground then p.airDash = false end
    p.atk = nil; p.atkQ = false; p.parryT = 0; p.ghostT = 0; p.lockT = 0
    dust(p.x+p.w/2, p.y+p.h, p.ground and 6 or 2, -p.dashDir)
    S.play('dash', 0.5)
  end
  -- golpe fuerte (desde el capítulo 2): ESPADA mantenida medio segundo y soltar. Rompe la guardia de una vez
  -- y parte tinajas, tablones y cadenas; si falla, deja vendido un momento
  if L.heavy and not G.noSword then
    if I.atk and can and p.dashT <= 0 and p.slideT <= 0 and not (p.atk and p.atk.n == 'h') then
      p.hold = (p.hold or 0) + dt
      if p.hold >= 0.5 and not p.charged and not p.atk then
        p.charged = true; S.play('clang', 0.22, 2.0); ring(p.x+p.w/2-p.face*14, p.y-20, 22); E.event('charged')
      end
    else
      if p.charged and can and not p.atk and p.dashT <= 0 and p.slideT <= 0 then
        if mx ~= 0 then p.face = mx end
        p.atk = {n='h', t=0, dur=0.5, hit={}}; p.atkQ = false; p.parryT = 0
        spr(5, 0, 0, 200, {a=0.65, life=0.24, sx=p.face, grow=0.15, delay=0.14, ride=p, dx=p.face*70, dy=30})
        p.atk.long = E.found and E.found.treta_lujan                    -- la estocada larga que enseña Luján: se tira a fondo y llega más lejos
        if p.ground then p.vx = p.face*(p.atk.long and 640 or 320) end
        S.play('swish', 0.6, 0.6); E.event('heavy')
      end
      p.hold = 0; p.charged = false
    end
  end
  p.charging = (p.hold or 0) > 0.2 and not p.atk
  -- espada
  if I.atkP and can and p.dashT <= 0 and not p.under and p.capaT <= 0.1 then
    p.capaT = 0; p.finT = 0
    p.slideT = 0
    if p.atk then p.atkQ = true else startAttack(p, mx, I.down) end
  end
  if p.atk then
    local a = p.atk
    a.t = a.t + dt
    local f = a.t/a.dur
    if f > ((a.n == 'air' or a.n == 'down') and 0.1 or (a.n == 'h' and 0.3 or 0.2)) and f < (a.n == 'down' and 0.9 or 0.62) then
      local bx, by, bw, bh = attackBox(p)
      if a.n == 'h' then
        for _, s in ipairs(L.solids) do
          if s.brk and not s.gone and overlap(bx, by, bw, bh, s.x, s.y, s.w, s.h) then
            s.gone = true
            for i = 1, 14 do fx{kind='tile', x=s.x+rnd()*s.w, y=s.y+rnd()*s.h, vx=p.face*(60+rnd()*260), vy=-rnd()*320, life=0.8, max=0.8, grav=1500, size=6+rnd()*7} end
            S.play('crumble', 0.7); S.play('thud', 0.6, 0.8); G.shake = max(G.shake, 9); G.hitstop = max(G.hitstop, 0.07)
            E.event('break', s)
          end
        end
      end
      for _, e in ipairs(G.enemies) do
        if e.state ~= 'dead' and e.state ~= 'kneel' and not a.hit[e] and overlap(bx, by, bw, bh, e.x, e.y, e.w, e.h) then
          a.hit[e] = true
          hitEnemy(e, a.n == 'h' and 3 or (a.n == 3 and 2 or 1), p.face, a.n == 'h' and 'big' or a.n == 3)
          if a.n == 'air' and p.vy > 0 then p.vy = -260 end -- pequeño rebote aéreo
          if a.n == 'down' then a.bounce = true end
        end
      end
      if a.n == 'down' and not a.bounced then
        -- la punta hacia abajo rebota en enemigos, púas y cuchillas
        for _, h in ipairs(L.hazards or {}) do
          if not h.side and overlap(bx, by, bw, bh, h.x, h.y, h.w, h.h) then a.bounce = true end
        end
        for _, tr in ipairs(L.traps or {}) do
          if tr.kind == 'pendulum' and tr.tx and overlap(bx, by, bw, bh, tr.tx-22, tr.ty-22, 44, 44) then a.bounce = true end
        end
        if a.bounce then
          a.bounced = true
          p.vy = -790; p.jumps = 1; p.airDash = true
          sparks(p.x+p.w/2, p.y+p.h+20, 9, p.face); ring(p.x+p.w/2, p.y+p.h+24, 22)
          G.hitstop = max(G.hitstop, 0.05)
          S.play('clang', 0.45, 1.6)
        end
      end
    end
    if f > 0.12 and f < 0.6 then
      local bx, by, bw, bh = attackBox(p)
      for _, lv in ipairs(L.levers or {}) do
        if not G.flags[lv.id] and lv.x > bx and lv.x < bx+bw and lv.y > by-10 and lv.y < by+bh+10 and lv.heavy and a.n ~= 'h' then
          -- cadena gruesa: el tajo normal solo saca chispas
          if not a.hit[lv] then a.hit[lv] = true; sparks(lv.x, lv.y, 4, p.face); S.play('block', 0.5, 1.4); E.event('chain', lv) end
        elseif not G.flags[lv.id] and lv.x > bx and lv.x < bx+bw and lv.y > by-10 and lv.y < by+bh+10 then
          G.flags[lv.id] = true; E.event('lever', lv)
          sparks(lv.x, lv.y, 8, p.face); G.hitstop = max(G.hitstop, 0.05)
          S.play('lever', 0.8)
        end
      end
    end
    if p.endAtk then p.endAtk = nil; p.atk = nil; p.atkQ = false; p.comboN = 0; p.comboT = 0 end     -- último golpe: sigue el remate
    if p.atk and ((p.atkQ and f >= 0.62) or f >= 1) then
      local q = p.atkQ
      if type(a.n) == 'number' then p.comboN = a.n; p.comboT = 0.45 else p.comboN = 0 end
      p.atk = nil
      if q then startAttack(p, mx, I.down) end
    end
  end

  -- movimiento horizontal y gravedad
  p.sliding = false
  if p.dashT > 0 then
    p.dashT = p.dashT - dt
    p.vx = p.dashDir*DASH; p.vy = 0
    p.ghostT = p.ghostT - dt
    if p.ghostT <= 0 then
      p.ghostT = 0.028
      local g = {}
      for k, v in pairs(p) do if k ~= 'cape' then g[k] = v end end -- incluye la postura P de este instante
      g.life = 0.26
      G.ghosts[#G.ghosts+1] = g
    end
    if p.dashT <= 0 then p.vx = p.dashDir*RUN; p.dashCD = 0.28 end
  else
    local icy = p.ground and p.support and p.support.ice and 0.17 or 1        -- hielo (capítulo 9): cuesta arrancar y cuesta parar
    local groundAct = p.ground and ((p.atk and p.atk.n ~= 'air') or p.parryT > 0 or p.capaT > 0)
    if p.slideT > 0 then
      p.vx = p.slideDir*(260 + 620*(p.slideT/0.48))
    elseif groundAct then
      p.vx = approach(p.vx, 0, 2600*dt)
    elseif p.lockT > 0 then
      -- impulso del salto de muro: sin control un instante
    elseif mx == 0 then
      p.vx = approach(p.vx, 0, (p.ground and FRIC*icy or 1500)*dt)
    elseif p.ground and p.foeDir and mx == -p.foeDir and (p.backT or 0) < 0.75 and not G.noSword then
      -- rompe distancia: pasos cortos hacia atrás sin dejar de mirar al rival; si se insiste, se da la vuelta y corre
      p.backT = (p.backT or 0) + dt; p.retreat = true
      p.vx = approach(p.vx, mx*RUN*(p.charging and 0.4 or 0.62), ACC_G*dt)
      if not p.atk then p.face = p.foeDir end
    else
      p.vx = approach(p.vx, mx*RUN*(p.charging and 0.5 or 1)*(L.soltura and SO.speed(p) or 1), (p.ground and ACC_G*icy or ACC_A)*dt)
      if not p.atk then p.face = mx end
    end
    if not (p.ground and p.foeDir and mx == -p.foeDir) then p.backT = 0 end
    if p.backT == 0 or (p.backT or 0) >= 0.75 then p.retreat = false end
    if mx == 0 and p.ground and p.foeDir and not p.atk and p.slideT <= 0 and p.lockT <= 0 and abs(p.vx) < 200 then p.face = p.foeDir end
    local g = p.vy < 0 and GRAV_UP or GRAV_DOWN
    if p.vy < 0 and not I.jump then g = g*2.4 end -- salto variable
    p.vy = min(p.vy + g*dt, MAXFALL)
    -- muros
    p.wall = 0
    if not p.ground then
      if touching(p, 1) then p.wall = 1 elseif touching(p, -1) then p.wall = -1 end
      if p.wall ~= 0 then p.wallT = 0.11; p.wallDir = p.wall end
      if p.wall ~= 0 and p.vy > -140 and p.hangCD <= 0 and not p.atk and can and mx ~= -p.wall and not p.rope then
        local s, tx = ledge(p, p.wall)
        if s then
          p.hang = {s=s, d=p.wall, t=0, tx=tx, fast=L.soltura and (p.brio or 0) > 0}; p.vx, p.vy = 0, 0; p.y = s.y + 4; p.face = p.wall
          S.play('land', 0.35, 1.4); dust(p.x+(p.wall > 0 and p.w or 0), s.y+2, 3, -p.wall); E.event('hang')
        end
      end
      if p.wall ~= 0 and p.vy > 0 and mx == p.wall and not p.atk and can then
        p.sliding = true; p.vy = min(p.vy, 150); p.face = p.wall
        if not (p.wjDir == p.wall and abs(p.x-(p.wjX or -1e9)) < 12) then p.airDash = true; p.jumps = 1 end
        if rnd() < dt*14 then dust(p.x+(p.wall > 0 and p.w or 0), p.y+20, 1, -p.wall) end
      end
    end
  end

  -- saltos
  if p.buf > 0 and can and not p.under then
    if p.ground or p.coyote > 0 then
      p.vy = -JUMP; p.ground = false; p.coyote = 0; p.buf = 0
      if p.dashT > 0 then p.dashT = 0; p.dashCD = 0.28 end
      if p.atk and p.atk.n ~= 'air' then p.atk = nil end
      p.parryT = 0
      dust(p.x+p.w/2, p.y+p.h, 5)
      S.play('jump', 0.4)
    elseif p.wallT > 0 and p.dashT <= 0 and not (p.wjDir == p.wallDir and abs(p.x-(p.wjX or -1e9)) < 12) then
      p.vx = -p.wallDir*470; p.vy = -880; p.lockT = 0.15; p.face = -p.wallDir; p.kickT = 0.15
      p.wallT = 0; p.buf = 0; p.jumps = 1; p.airDash = true; p.sliding = false
      p.wjDir, p.wjX = p.wallDir, p.x; p.upUsed = false
      dust(p.x+(p.wallDir > 0 and p.w or 0), p.y+p.h-10, 5, -p.wallDir)
      S.play('jump', 0.45, 1.15)
      E.event('walljump'); SO.link(p, 'muro')
    elseif p.jumps > 0 then
      p.jumps = p.jumps - 1; p.vy = -JUMP2; p.buf = 0; p.dashT = 0; p.flipT = 0.38
      ring(p.x+p.w/2, p.y+p.h, 26)
      S.play('jump', 0.4, 1.3)
      E.event('jump2')
    end
  end

  local wasGround, vy0 = p.ground, p.vy
  local wv = (G.windPush or 0)*(p.ground and 0.25 or 1) -- el viento arrastra, sobre todo en el aire
  if p.dashT > 0 then wv = 0 end
  -- corriente de agua: la floja se vence con la carrera; la fuerte, ni así
  local fl = G.flowPush or 0
  if p.dashT > 0 and not G.flowStrong then fl = 0 end
  moveX(p, (p.vx+wv+fl)*dt)
  moveY(p, p.vy*dt)
  -- agarrarse a una soga al pasar con las manos cerca
  if not p.ground and p.ropeCD <= 0 and p.dashT <= 0 and p.vy > -350 and can then
    local hx, hy = p.x+p.w/2, p.y+6
    for _, r in ipairs(L.ropes or {}) do
      local dx, dy = r.x2-r.x1, r.y2-r.y1
      local len2 = dx*dx+dy*dy
      local u = ((hx-r.x1)*dx + (hy-r.y1)*dy)/len2
      if u > 0.01 and u < 0.96 then
        local qx, qy = r.x1+dx*u, r.y1+dy*u
        if (hx-qx)^2 + (hy-qy)^2 < 20*20 then
          p.rope = {x1=r.x1, y1=r.y1, x2=r.x2, y2=r.y2, u=u, len=sqrt(len2), sp=max(360, abs(p.vx)), dir=sign(dx)}
          p.atk = nil; p.dashT = 0; p.parryT = 0
          S.play('rope', 0.6)
          break
        end
      end
    end
  end
  if p.face ~= face0 and p.ground and abs(vx0) > 220 and not p.atk then p.turnT = 0.15; dust(p.x+p.w/2, p.y+p.h, 3, -p.face) end
  p.accK = (p.accK or 0) + ((p.vx-vx0)/max(dt, 1e-4)/4200*p.face - (p.accK or 0))*min(1, dt*10)
  p.startT = max(0, (p.startT or 0) - dt)
  if p.ground and mx ~= 0 and abs(vx0) < 60 and abs(p.vx) >= 60 and not p.atk then p.startT = 0.2; dust(p.x+p.w/2-mx*10, p.y+p.h, 4, -mx) end   -- arranca: empujón y polvo
  if p.braking and abs(p.vx) > 200 and rnd() < dt*22 then dust(p.x+p.w/2+p.face*10, p.y+p.h, 1, p.face) end
  if p.ground then
    p.coyote = 0.1; p.jumps = 1; p.airDash = true; p.lockT = 0; p.wjDir = nil
    if not wasGround then
      p.landT = 0.13 + 0.09*max(0, min(1, (vy0-500)/800))            -- cuanto más alto cae, más lo encaja
      if vy0 > 600 then G.thump = min(24, (vy0-500)*0.03) end           -- y la cámara lo acusa
      if L.soltura and vy0 > 1000 and mx ~= 0 then
        -- cae rodando y sale más deprisa de lo que venía
        p.rollT = 0.34; p.landT = 0; p.vx = mx*max(abs(p.vx), RUN*1.2); SO.link(p, 'rodar')
      elseif vy0 > 1050 and abs(p.vx) > 150 then p.rollT = 0.34; p.landT = 0 elseif vy0 > 900 then p.crouchT = 0.32 end
      if vy0 > 500 then dust(p.x+p.w/2, p.y+p.h, 7); S.play('land', min(0.6, vy0/2200)) end
    end
    local ph0 = p.runPh
    p.runPh = p.runPh + abs(p.vx)*dt/stride(p.vx)
    if floor(p.runPh/math.pi) ~= floor(ph0/math.pi) and abs(p.vx) > 150 then S.play('step', 0.22, 0.85+rnd()*0.3) end
    if abs(p.vx) > 300 and rnd() < dt*9 then dust(p.x+p.w/2-p.face*8, p.y+p.h, 1, -p.face) end
  else
    p.coyote = max(0, p.coyote-dt)
  end

  if L.water and p.y+p.h > L.water+34 and p.y+p.h < L.water+80 and not p.splashed then
    p.splashed = true
    for i = 1, 14 do fx{kind='drop', x=p.x+p.w/2+(rnd()-0.5)*30, y=L.water, vx=(rnd()-0.5)*260, vy=-200-rnd()*320, life=0.6, max=0.6, grav=1300, size=2+rnd()*2} end
    S.play('splash', 0.7)
  end
  if p.y > L.killY and startRewind(true) then return end -- caer al vacío gasta una carga en vez de una vida
  if p.y > L.killY then
    p.splashed = nil
    p.hp = p.hp - 1
    S.play('hurt', 0.6)
    G.respawn(p.hp <= 0)
  end
end

---------------------------------------------------------------- enemigos
-- los hermanos Cordero: cada uno busca su lado del capitán y pega cuando le toca (el turno lo reparte el guion, en e.order).
-- Cuando cae uno, el otro se enfurece (e.rage): arena y tres golpes seguidos, ya sin avisar de palabra
local function twinChase(e, dt, dx, dy, cx, pcx)
  local p = G.p
  local hal = e.kind == 'halberd'
  local range = hal and 168 or 128
  if dx ~= 0 then e.face = sign(dx) end
  local tx = pcx + (e.side or 1)*(hal and 150 or 100)
  tx = max(e.minX + e.w/2, min(e.maxX + e.w/2, tx))
  local d = tx - cx
  if abs(d) > 16 then e.vx = approach(e.vx, sign(d)*(e.rage and 300 or 240), 1600*dt) else e.vx = approach(e.vx, 0, 2200*dt) end
  local o = e.order
  if o and G.t >= o.at then
    if abs(dx) < range + 20 and abs(dy) < 100 and not p.dead then
      e.state = 'windup'; e.atkN = (e.atkN or 0) + 1; e.t = 0; e.wind = o.wind; e.feint = false; e.chain = 0
      if o.shout then e.shout = o.shout; e.shoutT = 1.1 end
      e.order = nil
    elseif G.t > o.at + 1.4 then e.order = nil end
  elseif e.rage and not o and e.cool <= 0 and abs(dx) < range and abs(dy) < 100 and not p.dead then
    e.chain = 0
    if e.sandCD <= 0 then e.state = 'sand'; e.t = 0; e.sandCD = 6 else e.state = 'windup'; e.atkN = (e.atkN or 0) + 1; e.t = 0; e.wind = 0.4; e.feint = false end
  end
end

-- ronda de quien no ha visto a nadie (2.87): va y viene cerca de su puesto, se para en los extremos (y alguna vez a medio camino),
-- mira y da la vuelta; nunca empuja contra el borde de su terreno
local function strollStep(e, dt, cx, r, v)
  local lo, hi = max(e.minX + e.w/2 + 6, e.home - r), min(e.maxX + e.w/2 - 6, e.home + r)
  if hi - lo < 30 then
    -- sin sitio para rondar (o lejos de su puesto): vuelve o se queda
    local to = e.home < lo and hi or e.home > hi and lo or (lo+hi)/2
    if hi > lo and abs(to-cx) > 24 then e.face = sign(to-cx); e.vx = approach(e.vx, e.face*v, 600*dt) else e.vx = approach(e.vx, 0, 600*dt) end
    return
  end
  if (e.rest or 0) > 0 then
    e.rest = e.rest - dt
    e.vx = approach(e.vx, 0, 600*dt)
    if e.restTo and e.rest <= 0.35 then e.face = e.restTo; e.restTo = nil end
    return
  end
  local out = (cx > hi and 1) or (cx < lo and -1) or 0
  if out ~= 0 and e.face == out then e.rest = 0.9 + rnd()*1.1; e.restTo = -out
  elseif rnd() < dt*0.1 then e.rest = 0.8 + rnd()*1.2; if rnd() < 0.35 then e.restTo = -e.face end
  else e.vx = approach(e.vx, e.face*v, 600*dt) end
end

local function updateEnemy(e, dt)
  local p = G.p
  local elite = e.kind == 'elite'
  e.animT = e.animT + dt; e.t = e.t + dt
  e.flash = max(0, e.flash-dt); e.cool = max(0, e.cool-dt); e.alert = max(0, e.alert-dt)
  -- si lo han empujado, los pies acompañan (2.87); lo que lo mueve el suelo que pisa no cuenta
  local mov = e.lastX and e.ground and (e.x - e.lastX) - ((e.support and e.support == e.lastS) and e.support.x - e.lastSX or 0) or 0
  if abs(mov) > 60 then mov = 0 end
  e.shove = (e.shove or 0) + (abs(mov)/max(dt, 1e-4) - (e.shove or 0))*min(1, dt*14)
  if mov ~= 0 then e.runPh = e.runPh + mov*e.face/stride(abs(mov)/max(dt, 1e-4)) end
  local cx, pcx = e.x+e.w/2, p.x+p.w/2
  local dx, dy = pcx-cx, (p.y+p.h)-(e.y+e.h)
  local sees = not p.dead and abs(dx) < (e.hunt and 2400 or 560) and abs(dy) < (e.seeY or 150)   -- hunt: viene a por ti desde lejos
  local st = e.state
  e.clashT = max(0, (e.clashT or 0)-dt); e.capaT = e.state == 'stun' and max(0, (e.capaT or 0)-dt) or 0; e.flinchT = max(0, (e.flinchT or 0)-dt); e.cheer = p.dead and abs(e.x-p.x) < 700
  e.ring = nil
  e.shoutT = max(0, (e.shoutT or 0)-dt); e.tell = max(0, (e.tell or 0)-dt); e.sandCD = max(0, (e.sandCD or 0)-dt)
  if st ~= 'windup' then e.told = nil end
  e.look = (e.look or 0) + ((sees and max(-0.5, min(0.5, math.atan2(dy, abs(dx)))) or 0) - (e.look or 0))*min(1, dt*6)
  -- la guardia se recupera si le das un respiro
  e.gT = e.gT + dt; e.comboT = e.comboT - dt
  if e.comboT <= 0 then e.combo = 0 end
  if e.gT > 3 and e.guard < e.gmax and st ~= 'stun' then e.guard = min(e.gmax, e.guard + dt*1.5) end

  local sailor = e.kind == 'sailor'
  if (e.kind == 'archer' or sailor) and st ~= 'dead' and st ~= 'hurt' and st ~= 'stun' then
    -- ballestero: apunta (avisa con una línea), dispara y recarga
    e.vx0 = e.vx
    e.vx = approach(e.vx, 0, 2000*dt)
    local seesA = not p.dead and abs(dx) < (sailor and 560 or 780) and abs(dy) < (e.seeY or 300)
    if st == 'aim' then
      if e.t < 0.62 then
        if dx ~= 0 then e.face = sign(dx) end
        e.aimL = max(-1.1, min(1.1, math.atan2((p.y+p.h*0.45)-(e.y+26), abs(dx))))
        if not seesA then setState(e, 'patrol') end
      end
      if sailor and e.t >= 0.6 and e.state == 'aim' then
        -- cuchillo en arco: cae más o menos donde está el jugador
        local tof = 0.8
        G.bolts[#G.bolts+1] = {x=cx+e.face*16, y=e.y+14, vx=e.face*max(200, min(640, abs(dx)/tof)), vy=-360 + dy/tof*0.9, grav=900, life=2.4, from='enemy', knife=true}
        setState(e, 'reload')
        S.play('swish', 0.5, 1.5)
      elseif not sailor and e.t >= 0.95 and e.state == 'aim' then
        local a = e.aimL
        if e.musket then                                    -- mosquetero (capítulo 8): bala rápida, fogonazo y trueno
          G.bolts[#G.bolts+1] = {x=cx+e.face*46, y=e.y+26, vx=e.face*math.cos(a)*1000, vy=math.sin(a)*1000, life=1.6, from='enemy', shot=true}
          for q = 1, 4 do fx{kind='dust', x=cx+e.face*(48+q*6), y=e.y+24, vx=e.face*(30+q*25), vy=-20-rnd()*40, life=0.5+rnd()*0.3, max=0.8, size=8+rnd()*8} end
          setState(e, 'reload')
          S.play('thunder', 0.5, 2.1); G.flash = max(G.flash, 0.12)
        else
        G.bolts[#G.bolts+1] = {x=cx+e.face*30, y=e.y+26, vx=e.face*math.cos(a)*640, vy=math.sin(a)*640, life=2.2, from='enemy'}
        setState(e, 'reload')
        S.play('twang', 0.6, 0.9+rnd()*0.2)
        end
      end
    elseif st == 'reload' then
      if e.t >= (sailor and 1.0 or 1.4) then setState(e, 'patrol') end
    else
      if seesA then
        if dx ~= 0 then e.face = sign(dx) end
        if e.cool <= 0 then setState(e, 'aim'); e.alert = 0.5 end
      elseif e.post and not e.still and not e.crane and not e.work then
        -- sin nadie a tiro pasea su puesto (2.87), sin salirse de lo que pisa
        e.vx = e.vx0 or 0
        strollStep(e, dt, cx, 60, 42)
      end
    end
  elseif st == 'lock' then
    e.vx = 0
    if not p.lock or p.lock.e ~= e then setState(e, 'chase'); e.cool = 0.3 end
  elseif st == 'still' then
    e.vx = 0
    if not p.dead and abs(dx) < 62 and abs(dy) < 60 then setState(e, 'chase'); e.alert = 0.6; bark(e, 'alert') end
  elseif st == 'kneel' then
    e.vx = approach(e.vx, 0, 1200*dt)
  elseif st == 'wait' then
    -- fase 1: mira pelear a los suyos
    e.vx = approach(e.vx, 0, 2000*dt)
    if dx ~= 0 then e.face = sign(dx) end
    local alone = e.sub ~= 'twin'                -- los Cordero esperan a que el guion los suelte
    for _, o in ipairs(G.enemies) do if o.zone == 'jefe' and o.state ~= 'dead' then alone = false end end
    if alone then e.phase = 2; setState(e, 'chase'); e.cool = 1.6; e.alert = 0.6; E.event('fase2', e) end
  elseif st == 'side' then
    -- paso de lado: cruza al otro costado y tira desde allí
    if e.t < 0.2 then e.vx = approach(e.vx, 0, 2200*dt)
    elseif e.t < 0.46 then e.vx = e.sideDir*760
    else
      setState(e, 'windup'); e.wind = 0.36; e.feint = false; e.plan = 1
      if dx ~= 0 then e.face = sign(dx) end
    end
  elseif st == 'charge' then
    -- embestida con el hombro: no se para, se salta
    if e.t < e.wind then
      e.vx = approach(e.vx, 0, 2200*dt)
      if dx ~= 0 then e.face = sign(dx) end
    else
      e.vx = e.face*640
      if not e.struck and abs(dx) < 36 and abs(dy) < 50 and not p.dead and p.dashT <= 0 and p.inv <= 0 then e.struck = true; hurtPlayer(e.face) end
      if e.t > e.wind + 0.6 or e.x <= e.minX or e.x >= e.maxX then setState(e, 'recover'); e.t = -0.45 end
    end
  elseif st == 'pistol' then
    -- un solo tiro de pistola: avisa con la mano a la espalda y el brillo de la rueda
    e.vx = approach(e.vx, 0, 2200*dt)
    if e.t < 0.95 then
      if dx ~= 0 then e.face = sign(dx) end
    elseif not e.shot then
      e.shot = true
      G.bolts[#G.bolts+1] = {x=cx+e.face*34, y=e.y+30, vx=e.face*1500, vy=0, life=1.2, from='enemy', shot=true}
      S.play('thunder', 0.8, 1.8); G.flash = max(G.flash, 0.3); G.shake = max(G.shake, 10)
      E.event('tiro', e)
    end
    if e.t > 1.7 then setState(e, 'chase'); e.cool = 0.3 end
  elseif st == 'dead' then
    e.vx = approach(e.vx, 0, (e.ground and 1200 or 100)*dt)
    if e.ground and not e.thump and e.t > 0.36 and not e.yield then e.thump = true; dust(e.x+e.w/2, e.y+e.h, (e.sc or 1) > 1.03 and 8 or 4); if (e.sc or 1) > 1.03 then G.shake = max(G.shake, 5) end end
    if e.wallT then
      e.wallT = e.wallT - dt
      if e.wallT <= 0 then e.wallT = nil; S.play('thud', 0.9, 0.7); S.play('crumble', 0.5, 1.2); G.shake = max(G.shake, 10); sparks(e.x+e.w/2, e.y+30, 10, -sign(e.vx ~= 0 and e.vx or 1)) end
    end
    if e.yield then if e.t > 2.8 then e.gone = true end
    elseif e.fall then e.vx = sign(e.vx)*max(abs(e.vx), 300); if e.t > 2.2 or e.y > L.killY then e.gone = true end
    elseif e.t > 1.5 then e.gone = true end
  elseif st == 'hurt' then
    e.vx = approach(e.vx, 0, 1500*dt)
    if e.t > 0.28 then setState(e, 'chase') end
  elseif st == 'stun' then
    e.vx = approach(e.vx, 0, 1200*dt)
    if e.t > 1.7 then setState(e, 'chase'); e.guard = e.gmax end
  elseif st == 'patrol' and e.watch then
    -- centinela de ronda: va y viene entre sus topes y solo ve por delante. De lejos, si estás en la luz; de cerca, lo que alumbra su farol
    local b = e.bounds or {e.home-130, e.home+130}
    e.pause = max(0, (e.pause or 0) - dt)
    if e.pause > 0 then e.vx = approach(e.vx, 0, 600*dt)
    else
      if (e.face > 0 and cx > b[2]-20) or (e.face < 0 and cx < b[1]+20) then e.pause = 1.1; e.turn = true end
      e.vx = approach(e.vx, e.face*50, 600*dt)
    end
    if e.turn and e.pause <= 0.45 then e.turn = nil; e.face = -e.face end
    local front = dx*e.face > 0
    local ax = abs(dx)
    local seen = not p.dead and not G.pHidden and abs(dy) < 120 and ((front and (ax < 150 or (ax < 520 and G.pLit ~= false))) or ax < 46)
    e.sus = max(0, min(1, e.sus + (seen and dt*(ax < 150 and 3.2 or 1.9) or -dt*0.7)))
    if seen and e.pause <= 0 then e.vx = approach(e.vx, 0, 900*dt) end
    if e.sus >= 1 then e.sus = 0; setState(e, 'chase'); e.alert = 0.8; e.hunt = true; bark(e, 'alert', true); E.event('alarm', e) end
  elseif st == 'patrol' then
    strollStep(e, dt, cx, 130, 55)
    if sees then setState(e, 'chase'); e.alert = 0.6; bark(e, 'alert') end
  elseif st == 'chase' and e.sub == 'twin' then
    twinChase(e, dt, dx, dy, cx, pcx)
  elseif st == 'sand' then
    -- arena a los ojos: levanta la mano (aviso) y la tira. Te cubres con la guardia, la paras o pasas por debajo
    e.vx = approach(e.vx, 0, 2200*dt)
    if e.t < 0.5 then
      if dx ~= 0 then e.face = sign(dx) end
    elseif not e.threw then
      e.threw = true
      for i = 1, 16 do fx{kind='sand', x=cx+e.face*20, y=e.y+24, vx=e.face*(240+rnd()*300), vy=-150+rnd()*210, life=0.35+rnd()*0.25, max=0.6, grav=500, size=3+rnd()*3} end
      S.play('swish', 0.5, 1.7); S.play('dash', 0.3, 1.6)
      local front = dx*e.face > 0 and abs(dx) < 190 and abs(dy) < 90
      if front and not p.dead and p.inv <= 0 and p.dashT <= 0 and not p.low then
        if (p.guarding and p.face == -e.face) or p.parryT > 0 then
          sparks(pcx+p.face*20, p.y+24, 5, p.face); S.play('block', 0.4, 1.5); E.event('sandblock', e)
        else
          p.blindT = 1.7; E.event('sand', e)
        end
      end
    end
    if e.t >= 0.62 then e.threw = nil; setState(e, 'windup'); e.wind = 0.42; e.feint = false end
  elseif st == 'chase' then
    if abs(dx) > 8 then e.face = sign(dx) end
    local hal, monk = e.kind == 'halberd', e.kind == 'monk'
    local range = elite and 128 or (hal and (e.sub == 'club' and 112 or 168) or 108)
    if e.boss and e.phase == 3 and e.cool <= 0 and not G.busy and abs(dy) < 60 and abs(dx) > 170 and abs(dx) < 520
      and ((not e.shot and e.hp <= 3) or rnd() < dt*1.2) then
      if not e.shot and e.hp <= 3 then setState(e, 'pistol') else setState(e, 'charge'); e.wind = 0.5; e.struck = false end
      G.busy = e
    elseif e.sub == 'bandolero' and not e.shot and e.cool <= 0 and not G.busy and abs(dy) < 60 and abs(dx) > 150 and abs(dx) < 520 then
      setState(e, 'pistol'); G.busy = e                                  -- el bandolero: primero el tiro, con su aviso
    elseif e.steps and not G.noSword and G.busy and G.busy ~= e and abs(dy) < 100 and abs(dx) < range + 190 then
      -- espera turno sin quedarse de poste: guarda la distancia, va y viene, y no se amontona con los suyos
      local want = range + 34 + ((e.voice or 1)-1)*42 + math.sin(e.animT*1.9 + e.home)*20
      for _, o in ipairs(G.enemies) do
        if o ~= e and o.state ~= 'dead' and abs(o.y-e.y) < 60 and (o.x-p.x)*(e.x-p.x) > 0 and abs(o.x-e.x) < 50 and abs(o.x-p.x) <= abs(e.x-p.x) then want = max(want, abs(o.x-p.x) + 58) end
      end
      e.ring = true
      e.vx = approach(e.vx, e.face*max(-95, min(115, (abs(dx)-want)*3)), 700*dt)
    elseif abs(dx) > range then
      e.vx = approach(e.vx, e.face*(elite and 235 or (hal and 120 or (monk and 175 or 150))), 1500*dt)
    else
      e.vx = approach(e.vx, 0, 2200*dt)
      -- de uno en uno: si otro ya está atacando, este espera su turno
      if abs(dy) < 100 and e.cool <= 0 and (not G.busy or G.busy == e) then
        setState(e, 'windup')
        e.wind = (elite and 0.42 or (hal and 0.74 or (monk and 0.46 or 0.56)))*(0.85 + rnd()*0.35)
        e.feint = (e.kind == 'guard' and rnd() < 0.25) or (elite and rnd() < 0.4)   -- amago: arma el golpe, lo retiene y suelta otro rápido
        G.busy = e
        if e.sub == 'thug' then
          e.feint = false
          if e.sandCD <= 0 and rnd() < 0.7 then setState(e, 'sand'); e.sandCD = 4.5 end
        elseif e.sub == 'club' then e.feint = false; e.wind = 0.95 end
        if e.boss then
          local r = rnd()
          if e.phase == 2 and r < 0.2 then
            setState(e, 'side'); e.sideDir = sign(dx) ~= 0 and sign(dx) or e.face
          elseif e.phase == 3 and r < 0.25 then
            setState(e, 'charge'); e.wind = 0.5; e.struck = false
          else
            -- en el círculo dice en voz alta el golpe que va a dar, y nunca miente
            e.plan = e.feint and 1 or ((e.phase == 3 and rnd() < 0.55) and 3 or (rnd() < 0.45 and 2 or 1))
            if e.phase == 2 then
              e.wind = max(e.wind, 0.46)
              if not e.feint then e.shout = e.plan == 2 and '¡Doble!' or '¡Golpe!'; e.shoutT = 1; V.text(e.shout, nil, 0.9) end
            else e.wind = e.wind*0.85 end
          end
        end
      end
    end
    if not sees then setState(e, 'patrol') end
  elseif st == 'block' then
    e.vx = approach(e.vx, 0, 1800*dt)
    if e.t >= 0.24 then
      if rnd() < 0.65 and sees then setState(e, 'windup'); e.wind = 0.3; e.feint = false -- respuesta tras parar
      else setState(e, 'chase') end
    end
  elseif st == 'feint' then
    e.vx = approach(e.vx, 0, 2200*dt)
    if e.t >= 0.26 then setState(e, 'windup'); e.wind = 0.22; e.feint = false; if dx ~= 0 then e.face = sign(dx) end end
  elseif st == 'windup' then
    e.vx = approach(e.vx, 0, 2200*dt)
    -- aviso: la hoja brilla y suena un toque justo cuando ya vale parar (en un amago no brilla hasta el golpe de verdad)
    if not e.feint and not e.told and e.t >= e.wind - 0.36 then
      e.told = true; e.tell = 0.3
      if e.sub == 'club' then S.play('thud', 0.35, 0.6) else S.play('clang', 0.16, 2.3) end
    end
    if e.feint and e.t >= e.wind*0.6 then
      setState(e, 'feint')
    elseif e.t >= e.wind then
      setState(e, 'strike'); e.vx = e.face*(elite and 560 or (e.kind == 'halberd' and 260 or 400)); e.struck = false
      if e.sub ~= 'club' then spr(4, 0, 0, e.kind == 'halberd' and 200 or 150, {life=0.2, sx=e.face, grow=0.1, a=0.75, ride=e, dx=e.face*(e.kind == 'halberd' and 80 or 54), dy=34}) end
      S.play('swish', 0.4, 0.75)
      if rnd() < 0.3 then bark(e, 'atk') end
    end
  elseif st == 'strike' then
    e.vx = approach(e.vx, 0, 1900*dt)
    if e.t < 0.18 and not e.struck then
      local reach = elite and 124 or (e.kind == 'halberd' and (e.sub == 'club' and 132 or 182) or 108)
      local x0 = e.face > 0 and cx or cx-reach
      if overlap(x0, e.y+10, reach, e.h-20, p.x, p.y, p.w, p.h) and not (p.low and not e.boss and e.kind ~= 'halberd') then
        local pa = p.atk
        if e.sub == 'club' then
          -- el garrote no se para ni se aguanta: solo vale quitarse
          if p.dashT <= 0 and p.inv <= 0 then e.struck = true; hurtPlayer(e.face) end
        elseif pa and pa.n ~= 'air' and p.face == -e.face and pa.t/pa.dur > 0.1 and pa.t/pa.dur < 0.7 then
          -- los dos aceros se encuentran: nadie hiere, los dos retroceden
          e.struck = true; p.atk = nil; p.atkQ = false; p.comboT = 0; p.clashT = 0.26; e.clashT = 0.3
          e.vx = -e.face*280; p.vx = -p.face*280
          e.guard = max(0, e.guard-1); e.gT = 0
          sparks((cx+pcx)/2, p.y+30, 16, p.face); ring((cx+pcx)/2, p.y+30, 34)
          G.hitstop = 0.11; G.shake = max(G.shake, 7); G.flash = max(G.flash, 0.12)
          G.finish((cx+pcx)/2, p.y+30, 0.22, 1.12, 0.5)
          for i = 1, 3 do sparks((cx+pcx)/2, p.y+24+i*4, 8, i % 2 == 0 and 1 or -1, true) end
          spr(1, (cx+pcx)/2, p.y+28, 230, {life=0.34, grow=0.5, rot=rnd()*6})
          S.play('clang', 0.7, 1.25)
          if startLock(p, e) then
          elseif e.gmax > 0 and e.guard <= 0 and not e.boss then setState(e, 'stun') else setState(e, 'recover') end
        elseif p.parryT > PARRY_T-PARRY_WIN then
          e.struck = true
          setState(e, 'stun'); e.vx = -e.face*220; e.chain = 0; e.guard = 0
          p.parryT = 0.16; p.parryCD = 0; p.parryOk = 0.5; p.face = -e.face
          E.event('parry', e)
          pbark('parry', 0.5)
          sparks(pcx+p.face*26, p.y+26, 14, p.face)
          ring(pcx+p.face*26, p.y+26, 40)
          spr(1, pcx+p.face*30, p.y+24, 170, {life=0.28, grow=0.4, rot=rnd()*6})
          G.hitstop = 0.14; G.flash = 0.3; G.shake = max(G.shake, 8)
          S.play('clang', 0.8)
        elseif p.guarding and p.face == -e.face and not e.boss and p.inv <= 0 then
          -- en guardia: el golpe se queda en el acero y te empuja
          e.struck = true; p.blockT = 0.16; p.vx = e.face*(e.kind == 'halberd' and 420 or 300)
          sparks(pcx+p.face*24, p.y+28, 7, p.face)
          G.hitstop = max(G.hitstop, 0.05); G.shake = max(G.shake, 4)
          S.play('block', 0.7, 1.0+rnd()*0.2)
          startLock(p, e)
        elseif p.dashT <= 0 and p.inv <= 0 then
          e.struck = true
          hurtPlayer(e.face)
        end
      end
    end
    if e.t >= 0.3 then
      local again
      if e.boss then again = e.chain < (e.plan or 1) - 1
      elseif e.sub == 'twin' then again = e.rage and e.chain < 2
      elseif e.sub then again = false
      else again = ((elite and rnd() < 0.6) or e.kind == 'monk') and e.chain == 0 end
      if again and sees then
        e.chain = e.chain + 1; setState(e, 'windup'); e.wind = 0.3
        if e.boss and e.phase == 2 then e.shout = '¡Y otro!'; e.shoutT = 0.8; V.text(e.shout, nil, 0.9) end
        if dx ~= 0 then e.face = sign(dx) end
      else
        setState(e, 'recover')
      end
    end
  elseif st == 'recover' then
    -- los de espada y los monjes, tras fallar, rompen distancia un par de pasos
    if e.steps and not G.noSword and e.t > 0.34 and e.t < 0.62 and (e.clashT or 0) <= 0 and abs(dx) < 140 and abs(dy) < 60 then e.vx = approach(e.vx, -e.face*115, 1500*dt)
    else e.vx = approach(e.vx, 0, 2200*dt) end
    if e.t >= (e.sub == 'twin' and 0.7 or (elite and 0.5 or (e.kind == 'halberd' and 1.0 or 0.8))) then setState(e, 'chase'); e.chain = 0; e.cool = e.rage and 1.0 or 0.15 end
  end

  e.vy = min(e.vy + GRAV_DOWN*dt, MAXFALL)
  local wantX = e.vx
  moveX(e, e.vx*dt)
  if e.state ~= 'dead' then
    -- en el tope de su terreno se planta (2.87): antes seguía corriendo sin avanzar
    if e.x < e.minX then e.x = e.minX; e.vx = max(0, e.vx) end
    if e.x > e.maxX then e.x = e.maxX; e.vx = min(0, e.vx) end
    if e.state == 'patrol' and not e.watch and wantX*e.face > 0 and e.vx == 0 and (e.rest or 0) <= 0 then e.rest = 0.9 + rnd()*0.9; e.restTo = -e.face end
  end
  moveY(e, e.vy*dt)
  e.lastX, e.lastS, e.lastSX = e.x, e.support, e.support and e.support.x
  if e.ground then e.runPh = e.runPh + e.vx*e.face*dt/stride(e.vx) end            -- hacia atrás, las piernas andan hacia atrás
end

---------------------------------------------------------------- paso de simulación
function G.step(dt, I)
  if G.st ~= 'play' then return end
  -- los efectos de pantalla se apagan siempre
  G.shake = max(0, G.shake - dt*40); G.flash = max(0, G.flash-dt); G.fade = max(0, G.fade-dt*1.6)
  G.red = max(0, G.red-dt); G.cpFlash = max(0, G.cpFlash-dt)
  -- remate: un instante a cámara lenta con la cámara cerca (G.finish lo arranca)
  G.zoomT = max(0, (G.zoomT or 0) - dt)
  G.zoom = approach(G.zoom or 1, G.zoomT > 0 and (G.zoomTo or 1.18) or 1, dt*(G.zoomT > 0 and 1.5 or 0.7))
  if (G.slowT or 0) > 0 then G.slowT = G.slowT - dt; dt = dt*0.3 end
  if G.hitstop > 0 then G.hitstop = G.hitstop - dt; return end
  -- el guion pide enseñar algo (G.peek = {x=, y=pies, gates={sólidos}}): la cámara va hasta allí, las rejas se abren a la vista
  -- y vuelve; mientras tanto el juego espera
  if G.peek then
    local k, c, q = G.peek, G.cam, G.p
    k.t = (k.t or 0) + dt
    -- nadie se queda congelado a medio paso (2.87): respiran de pie, y los que iban andando siguen al acabar
    for _, e in ipairs(G.enemies) do e.animT = e.animT + dt; if e.ground and e.state ~= 'dead' then e.vx = 0 end end
    if not k.was then
      k.was = {}
      for _, n in ipairs(E.npcs) do if n.state == 'walk' or n.state == 'run' or (n.soldier and (n.vx or 0) ~= 0) then k.was[n] = {n.state, n.vx}; if not n.soldier then n.state = 'idle' end; n.vx = 0 end end
    end
    local back = k.t > (k.T or 1.8)
    local tx = (back and q.x+q.w/2 or k.x) - G.W/2
    local ty = (back and q.y+q.h or k.y) - (L.camFeet or 440)
    c.x = max(L.camMinX or 0, min(L.width-G.W, c.x + (tx-c.x)*min(1, dt*(back and 9 or 5))))
    c.y = max(L.camMinY or -1500, min(L.camMaxY or 130, c.y + (ty-c.y)*min(1, dt*(back and 9 or 5))))
    for _, s in ipairs(k.gates or {}) do
      if k.t > 0.7 and not s.open then s.open = true; s.gone = true; s.openT = 0; S.play('gate', 0.8) end
      if s.open then s.openT = min(1, (s.openT or 0) + dt*1.5) end
    end
    if k.t > (k.T or 1.8) + 0.45 then
      for n, w in pairs(k.was) do if n.state == 'idle' or n.soldier then n.state, n.vx = w[1], w[2] end end
      G.peek = nil
    end
    return
  end
  local p = G.p
  if G.rew then
    local r = G.rew
    r.acc = r.acc + dt*66
    while r.acc >= 1 and #G.hist > 0 do
      r.acc = r.acc - 1
      local s = table.remove(G.hist)
      p.x, p.y, p.vx, p.vy, p.face, p.hp, p.ground = s.x, s.y, s.vx, s.vy, s.face, s.hp, s.ground
      r.n = r.n + 1; r.last = s
      if r.n % 2 == 0 then
        local gh = {}
        for k, v in pairs(p) do if k ~= 'cape' then gh[k] = v end end
        gh.life = 0.22; G.ghosts[#G.ghosts+1] = gh
      end
    end
    for i = #G.ghosts, 1, -1 do local gh = G.ghosts[i]; gh.life = gh.life - dt; if gh.life <= 0 then table.remove(G.ghosts, i) end end
    local c = G.cam
    c.x = max(L.camMinX or 0, min(L.width-G.W, c.x + (p.x+p.w/2-G.W/2-c.x)*min(1, dt*8)))
    c.y = max(L.camMinY or -1500, min(L.camMaxY or 130, c.y + ((p.y+p.h)-(L.camFeet or 440)-c.y)*min(1, dt*8)))
    local s = r.last
    if #G.hist == 0 or r.n >= 130 or (r.auto and r.n >= 8 and s and s.ground) or (not r.auto and r.n >= 16 and not I.rew) then
      if r.snd then r.snd:stop() end
      G.rew = nil
      p.vx, p.vy = 0, 0; p.inv = 0.8; p.hp = max(1, p.hp); p.dead = false; p.support = nil
      G.bolts = {}
      S.play('check', 0.4, 1.5)
    end
    return
  end
  if I.rewP and startRewind(false) then return end
  G.histT = G.histT + dt
  if G.histT >= 1/33 and not p.dead then
    G.histT = 0
    local h = G.hist
    h[#h+1] = {x=p.x, y=p.y, vx=p.vx, vy=p.vy, face=p.face, hp=p.hp, ground=p.ground}
    if #h > 150 then table.remove(h, 1) end
  end
  G.t = G.t + dt

  -- rachas de viento
  G.windPush, G.windHere = 0, false
  local w = L.wind
  if w then
    local ph = G.t % w.period
    local on = ph > w.period - w.dur
    G.windWarn = (not on) and ph > w.period - w.dur - 1
    if on and not G.windOn then S.play('wind', 0.8) end
    G.windOn = on
    G.windNow = approach(G.windNow or 0, on and w.dir or 0, dt*2.5)
    local px = p.x+p.w/2
    for _, z in ipairs(w.zones) do if px > z[1] and px < z[2] then G.windPush = G.windNow*w.speed; G.windHere = true end end
  end
  -- corrientes de agua (capítulo 2): empujan dentro de su zona hasta que se cierra su compuerta (G.flags[id])
  G.flowPush, G.flowStrong = 0, false
  do
    local fcx, feet = p.x+p.w/2, p.y+p.h
    for _, z in ipairs(L.flows or {}) do
      z.k = approach(z.k or 1, (z.id and G.flags[z.id]) and 0 or 1, dt*0.9)
      if z.k > 0 and fcx > z.x0 and fcx < z.x1 and feet > z.y0 and p.y < z.y1 then
        G.flowPush = G.flowPush + z.v*z.k; G.flowStrong = G.flowStrong or (z.strong and z.k > 0.3)
      end
    end
  end
  updatePlatforms(dt)
  updatePlayer(dt, I)
  G.busy = nil
  for _, e in ipairs(G.enemies) do
    if (e.state == 'windup' or e.state == 'strike' or e.state == 'feint' or e.state == 'sand' or e.state == 'charge' or e.state == 'pistol' or e.state == 'side') and e.gmax ~= nil and e.kind ~= 'archer' and e.kind ~= 'sailor' and abs(e.x-p.x) < 420 then G.busy = e; break end
  end
  for i = #G.enemies, 1, -1 do
    local e = G.enemies[i]
    if abs(e.x-p.x) < 1700 then updateEnemy(e, dt) end
    if e.gone then table.remove(G.enemies, i) end
  end

  -- soltura: caer sobre un rival desde lo alto (más que un salto) lo derriba
  if L.soltura then
    if p.ground or p.hang or p.climb or p.bar or p.zip or p.shim or p.tap or p.rope or p.swing or p.dead then p.apexY = nil
    else p.apexY = min(p.apexY or p.y, p.y) end
    if p.apexY and p.vy > 500 and p.y - p.apexY > 230 and p.hurtT <= 0 then
      local pc, feet = p.x+p.w/2, p.y+p.h
      for _, e in ipairs(G.enemies) do
        local st = e.state
        if e.ground and not e.boss and e.kind ~= 'elite' and st ~= 'dead' and st ~= 'kneel' and st ~= 'wait' and abs((e.x+e.w/2) - pc) < 46 and feet > e.y - 6 and feet < e.y + 50 then
          local dir = abs(p.vx) > 40 and sign(p.vx) or p.face
          hitEnemy(e, 2, dir, 'big')
          if e.state ~= 'dead' then setState(e, 'stun') end
          p.vy = -640; p.jumps = 1; p.airDash = true; p.inv = max(p.inv, 0.4); p.apexY = nil; p.flipT = 0.38; p.atk = nil
          G.shake = max(G.shake, 9); G.hitstop = max(G.hitstop, 0.09); S.play('thud', 0.9, 0.8); dust(pc, e.y+e.h, 8, 0)
          SO.link(p, 'caida'); E.event('caida', e)
          break
        end
      end
    end
  end
  -- los cuerpos no se atraviesan: si se meten uno en otro se apartan sin brusquedad (con CARRERA, barrido o por el aire se pasa)
  do
    local pc = p.x+p.w/2
    local solid = p.ground and not p.dead and p.dashT <= 0 and p.slideT <= 0 and not p.lock and not p.hang and not p.climb
    for i, e in ipairs(G.enemies) do
      local st = e.state
      if e.ground and not e.ko and (st == 'chase' or st == 'windup' or st == 'strike' or st == 'recover' or st == 'feint' or st == 'block' or st == 'stun' or st == 'hurt' or st == 'reload' or st == 'aim') and abs(e.x-p.x) < 700 then
        local ec = e.x+e.w/2
        if solid and abs((e.y+e.h)-(p.y+p.h)) < 30 then
          local d = ec - pc
          local gap = 54 - abs(d)
          if gap > 0 then
            local s = d ~= 0 and sign(d) or p.face
            local v = min(620, gap*36)*dt
            local x0, vx = e.x, p.vx
            moveX(e, s*v*0.62); e.x = max(e.minX, min(e.maxX, e.x))
            -- si el rival ya no puede ceder (muro o borde) y Montiel empuja, se le cuela por el lado: nadie se queda encerrado
            if not (abs(e.x-x0) < 0.01 and vx*s > 0) then
              moveX(p, -s*v*0.38); if p.vx == 0 and vx*s < 0 then p.vx = vx end
              if vx*s > 150 and gap > 6 then p.vx = s*150 end          -- cuerpo contra cuerpo no se corre: se empuja
            end
          end
        end
        if st == 'chase' or st == 'recover' then
          for j = i+1, #G.enemies do
            local o = G.enemies[j]
            if o.ground and (o.state == 'chase' or o.state == 'recover') and abs((o.y+o.h)-(e.y+e.h)) < 20 then
              local d = o.x - e.x
              local gap = 40 - abs(d)
              if gap > 0 then
                local s = d ~= 0 and sign(d) or 1
                local v = min(160, gap*8)*dt
                e.x = max(e.minX, min(e.maxX, e.x - s*v)); o.x = max(o.minX, min(o.maxX, o.x + s*v))
              end
            end
          end
        end
      end
    end
  end

  -- virotes: hieren, se cortan con la espada o se devuelven con la parada
  for i = #G.bolts, 1, -1 do
    local b = G.bolts[i]
    b.life = b.life - dt
    b.vy = b.vy + (b.grav or 0)*dt
    b.x = b.x + b.vx*dt; b.y = b.y + b.vy*dt
    local dead = b.life <= 0
    for _, s in ipairs(L.solids) do
      if not s.oneway and not s.gone and b.x > s.x and b.x < s.x+s.w and b.y > s.y and b.y < s.y+s.h then dead = true; sparks(b.x, b.y, 4, -sign(b.vx)); break end
    end
    if not dead and b.from == 'enemy' and not p.dead then
      if p.atk and p.atk.t/p.atk.dur > 0.1 and p.atk.t/p.atk.dur < 0.65 then
        local bx, by, bw, bh = attackBox(p)
        if b.x > bx and b.x < bx+bw and b.y > by and b.y < by+bh then
          dead = true; sparks(b.x, b.y, 8, p.face); S.play('clang', 0.4, 1.5); G.hitstop = max(G.hitstop, 0.04)
        end
      end
      if not dead and b.x > p.x-6 and b.x < p.x+p.w+6 and b.y > p.y + (p.low and 44 or 0) and b.y < p.y+p.h then
        if p.parryT > PARRY_T-PARRY_WIN then
          b.vx, b.vy = -b.vx*1.35, b.grav and -abs(b.vy)*0.25 or -b.vy*1.35; b.grav = b.grav and 250 or nil; b.from = 'player'; b.life = 2
          p.parryT = 0.16; p.parryCD = 0; p.parryOk = 0.5; p.face = sign(b.vx)
          sparks(b.x, b.y, 12, p.face); ring(b.x, b.y, 36)
          G.hitstop = 0.1; G.flash = 0.22; G.shake = max(G.shake, 6)
          S.play('clang', 0.8)
        elseif p.dashT <= 0 and p.inv <= 0 then
          hurtPlayer(sign(b.vx)); dead = true
        end
      end
    elseif not dead and b.from == 'player' then
      for _, e in ipairs(G.enemies) do
        if e.state ~= 'dead' and e.state ~= 'kneel' and b.x > e.x-4 and b.x < e.x+e.w+4 and b.y > e.y and b.y < e.y+e.h then
          if b.gun then
            -- la bala: tumba a un enemigo corriente y le rompe la guardia al fuerte
            local d = sign(b.vx)
            if e.kind == 'elite' or e.boss then
              e.guard = 0; if e.state ~= 'wait' then setState(e, 'stun'); e.t = -0.6 end
              ring(e.x+e.w/2, e.y+30, 44); sparks(e.x+e.w/2, e.y+30, 12, -d, true); S.play('clang', 0.8, 0.7)
              E.event('gunhit', e)
            else
              e.guard = 0; e.lamp = false; if e.state ~= 'still' and e.state ~= 'wait' then setState(e, 'stun') end
              hitEnemy(e, e.hp, d, 'big'); E.event('gunhit', e)
            end
          else hitEnemy(e, 3, sign(b.vx), true) end
          dead = true; break
        end
      end
    end
    if dead then table.remove(G.bolts, i) end
  end

  -- trampas: cuchillas de péndulo y saeteras
  local pcx = p.x+p.w/2
  for _, tr in ipairs(L.traps or {}) do
    if tr.kind == 'pendulum' then
      local a = (tr.amp or 1.05)*math.sin(2*math.pi*(G.t/tr.T + (tr.ph or 0)))
      tr.a = a; tr.tx = tr.x + math.sin(a)*tr.len; tr.ty = tr.y + math.cos(a)*tr.len
      if not p.dead and p.inv <= 0 and overlap(p.x+3, p.y+4, p.w-6, p.h-6, tr.tx-19, tr.ty-19, 38, 38) then
        hurtPlayer(pcx < tr.tx and -1 or 1)
      end
    elseif tr.kind == 'hammer' then
      -- martinete de la forja: sube despacio y cae de golpe. hy = lo que ha bajado la maza (0 arriba, drop abajo)
      local u = (G.t/tr.T + (tr.ph or 0)) % 1
      local was = tr.hy or 0
      tr.hy = u < 0.55 and 0 or (u < 0.63 and tr.drop*(u-0.55)/0.08 or (u < 0.75 and tr.drop or tr.drop*(1-(u-0.75)/0.25)))
      tr.fall = u >= 0.55 and u < 0.75
      if was < tr.drop and tr.hy >= tr.drop and abs(tr.x-p.x) < 900 then S.play('thud', 0.5, 0.7); G.shake = max(G.shake, 3) end
      if tr.fall and not p.dead and p.inv <= 0 and overlap(p.x+3, p.y+4, p.w-6, p.h-6, tr.x-tr.w/2, tr.y+tr.hy-60, tr.w, 60) then
        hurtPlayer(pcx < tr.x and -1 or 1)
      end
    elseif tr.kind == 'darts' then
      local k = math.floor(G.t/tr.T + (tr.ph or 0))
      if tr.k and k ~= tr.k and abs(tr.x-p.x) < 1000 and abs(tr.y-p.y) < 400 then
        G.bolts[#G.bolts+1] = {x=tr.x+tr.dir*16, y=tr.y, vx=tr.dir*520, vy=0, life=1.7, from='enemy'}
        S.play('twang', 0.4, 1.2)
      end
      tr.k = k
    end
  end
  for id, tt in pairs(G.flagT) do
    G.flagT[id] = tt - dt
    if G.flagT[id] <= 0 then G.flagT[id] = nil; G.flags[id] = false end
  end
  for _, pl in ipairs(L.plates or {}) do
    local on = p.ground and not p.dead and abs((p.y+p.h)-pl.y) < 2 and pcx > pl.x and pcx < pl.x+pl.w
    if on then
      if not pl.down then S.play('lever', 0.7, 0.8) end
      G.flags[pl.id] = true; G.flagT[pl.id] = pl.time or 3.5
    end
    pl.down = on
  end

  -- púas de forja
  if not p.dead and p.inv <= 0 then
    for _, h in ipairs(L.hazards or {}) do
      if overlap(p.x+4, p.y, p.w-8, p.h, h.x, h.y, h.w, h.h) then
        hurtPlayer(p.x+p.w/2 < h.x+h.w/2 and -1 or 1)
        if not p.dead then p.vy = -520 end
        break
      end
    end
  end

  local pcx, pcy = p.x+p.w/2, p.y+p.h/2
  -- doblones
  for _, c in ipairs(G.coins) do
    if not c.got and not c.hidden and abs(c.x-pcx) < 30 and abs(c.y-pcy) < 48 then
      c.got = true; G.gold = G.gold + 1
      for i = 1, 5 do fx{kind='gold', x=c.x, y=c.y, vx=(rnd()-0.5)*260, vy=-rnd()*260, life=0.3, max=0.3, grav=700, size=2.5} end
      S.play('coin', 0.45, 1+rnd()*0.08)
    end
  end
  -- faroles (puntos de control)
  for i = G.cp+1, #L.checkpoints do
    local c = L.checkpoints[i]
    if pcx > c.x-70 and p.ground and not p.dead and (not c.near or abs((p.y+p.h)-c.y) < c.near) and (not c.ride or (p.support and p.support.name == c.ride)) then
      G.cp = i; p.hp = p.maxhp; G.cpFlash = 1.2; G.rewN = G.rewMax; if G.hasGun then G.gunN = 1 end
      ring(c.x, c.y-70, 50)
      S.play('check', 0.5)
    end
  end
  -- puerta final
  if G.doorOpen then
    G.doorT = min(1, G.doorT + dt*1.5)
    if abs(L.door.x-pcx) < 46 and p.ground and abs(L.door.y-(p.y+p.h)) < 4 and not p.dead then
      if not E.event('door') then
        G.st = 'end'; G.endT = 0
        S.play('fanfare', 0.7); S.play('bell', 0.6)
      end
    end
  end

  -- partículas e imágenes fantasma
  for i = #G.fx, 1, -1 do
    local f = G.fx[i]
    f.life = f.life - dt
    if f.life <= 0 then table.remove(G.fx, i)
    else
      if f.delay then f.delay = f.delay - dt; if f.delay <= 0 then f.delay = nil end; f.life = f.life + dt end
      if f.ride then f.x = f.ride.x + f.ride.w/2 + f.dx; f.y = f.ride.y + f.dy end
      f.vy = f.vy + (f.grav or 0)*dt
      f.x = f.x + f.vx*dt; f.y = f.y + f.vy*dt
      if f.kind == 'dust' then f.vx = f.vx*(1-3*dt) end
    end
  end
  for i = #G.ghosts, 1, -1 do
    local g = G.ghosts[i]
    g.life = g.life - dt
    if g.life <= 0 then table.remove(G.ghosts, i) end
  end

  -- cámara
  -- se adelanta hacia donde va (más cuanto más corre), mira abajo al caer y acusa los aterrizajes
  local lead = abs(p.vx) > 120 and max(-200, min(200, p.vx*0.4)) or p.face*120
  G.look = approach(G.look, lead, 380*dt)
  G.thump = max(0, (G.thump or 0) - dt*110)
  G.lookY = (G.lookY or 0) + (((p.ground or p.hang or p.climb or p.rope) and 0 or max(-30, min(110, p.vy*0.1))) - (G.lookY or 0))*min(1, dt*3.5)
  local tx = pcx + G.look - G.W/2
  local ty = (p.y+p.h) - (L.camFeet or 440) + G.lookY + G.thump
  local c = G.cam
  c.x = c.x + (tx-c.x)*min(1, dt*6)
  c.y = c.y + (ty-c.y)*min(1, dt*4.5)
  c.x = max(L.camMinX or 0, min(L.width-G.W, c.x))
  c.y = max(L.camMinY or -1500, min(L.camMaxY or 130, c.y))
  if G.st == 'play' then D.step(dt); E.step(dt) end
end

function G.snapCamera()
  local p = G.p
  G.cam.x = max(L.camMinX or 0, min(L.width-G.W, p.x+p.w/2-G.W/2))
  G.cam.y = max(L.camMinY or -1500, min(L.camMaxY or 130, (p.y+p.h)-(L.camFeet or 440)))
end

return G
