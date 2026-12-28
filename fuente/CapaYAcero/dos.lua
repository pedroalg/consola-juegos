-- Segundo jugador: la Urraca, en la misma consola con un segundo mando (2.27).
-- Entra al pulsar cualquier botón de un mando que no sea el del primer jugador (o, en la pausa, con Y en el mando
-- que la vaya a llevar; así el primero puede seguir con la pantalla o el teclado). Se va con SELECT (back).
-- Es una ayudante: corre, salta dos veces y pincha con la daga; no tiene vidas y los enemigos no van a por ella.
-- Si se queda atrás o se cae, reaparece junto a Montiel. La cámara, las vidas y el guion siguen siendo de Montiel:
-- mientras ella juega, la Urraca del guion no se dibuja y sus globos salen de la que lleva el jugador.
local S = require 'sfx'
local D = {on=false, pad=nil, p1=nil, P={}}
local G, E
local abs, min, max = math.abs, math.min, math.max
local RUN, JUMP, JUMP2, GUP, GDOWN, MAXFALL = 450, 900, 820, 2200, 3000, 1300

function D.bind(g, e) G, E = g, e end

local function puff(x, y)
  G.dust(x, y, 8); G.dust(x, y - 40, 6)
end

-- la pone junto a Montiel (detrás de él), en el suelo que él pisa
function D.place(quiet)
  local p, e = G.p, D.e
  if not e then return end
  e.x = p.x - (p.face or 1)*34; e.y = p.y; e.vx, e.vy = 0, 0; e.face = p.face or 1
  e.jumps = 1; e.away = 0; e.stab = 0
  G.moveX(e, 0)
  if not quiet then puff(e.x + e.w/2, e.y + e.h); S.play('dash', 0.3, 1.5) end
end

function D.join(pad)
  if D.on then return end
  D.on, D.pad = true, pad
  D.e = {kind='urraca', npc=true, p2=true, w=28, h=90, x=0, y=0, vx=0, vy=0, face=1, ground=true, state='idle',
    animT=0, runPh=0, flash=0, alert=0, t=0, jumps=1, away=0, stab=0, cd=0, landT=0}
  D.place()
  E.note('La Urraca entra en juego. Salta, y pincha con la daga', 5)
end

function D.leave()
  if not D.on then return end
  if D.e then puff(D.e.x + D.e.w/2, D.e.y + D.e.h) end
  D.on, D.pad, D.e, D.P = false, nil, nil, {}
  if E then E.note('La Urraca vuelve a ir por su cuenta', 3) end
end

-- al cargar un capítulo o reaparecer: sigue en juego, junto a Montiel
function D.reset() if D.on then D.place(true) end end

-- botón de un mando. Devuelve true si era cosa del segundo jugador (y el primero no debe verlo)
function D.button(j, b, st)
  if not D.p1 and not (D.on and j == D.pad) and not (st == 'pause' and b == 'y') then D.p1 = j end
  if D.on and j == D.pad then
    if st ~= 'play' then return st == 'pause' and b == 'y' and (D.leave() or true) or false end
    if b == 'back' then D.leave()
    elseif b == 'a' then D.P.jump = true
    elseif b == 'x' or b == 'b' or b == 'y' or b == 'rightshoulder' then D.P.atk = true end
    return true
  end
  if D.on then return false end
  if st == 'pause' and b == 'y' then
    if j == D.p1 then D.p1 = nil end
    D.join(j); return true
  end
  if st == 'play' and D.p1 and j ~= D.p1 then D.join(j); return true end
  return false
end
function D.removed(j)
  if j == D.pad then D.leave() end
  if j == D.p1 then D.p1 = nil end
end

-- teclado numérico (para probar en un ordenador): 4 y 6 andar, 8 saltar, 5 o 0 daga, 9 salir
local KP = {kp4=true, kp6=true, kp8=true, kp5=true, kp0=true}
function D.key(k, st)
  if not KP[k] and k ~= 'kp9' then return false end
  if st ~= 'play' then return true end
  if k == 'kp9' then D.leave(); return true end
  if not D.on then D.join('kb') end
  if D.pad == 'kb' then
    if k == 'kp8' then D.P.jump = true elseif k == 'kp5' or k == 'kp0' then D.P.atk = true end
  end
  return true
end

local function input()
  if D.test then return D.test.mx or 0 end
  if D.pad == 'kb' then
    return (love.keyboard.isDown('kp6') and 1 or 0) - (love.keyboard.isDown('kp4') and 1 or 0)
  end
  local j = D.pad
  local ok, mx = pcall(function()
    local v = (j:isGamepadDown('dpright') and 1 or 0) - (j:isGamepadDown('dpleft') and 1 or 0)
    local a = j:getGamepadAxis('leftx'); if abs(a) > 0.35 then v = a end
    return v
  end)
  if not ok then D.leave(); return 0 end
  return mx
end

function D.step(dt)
  local e = D.e
  if not (D.on and e) then return end
  local p, L = G.p, G.L
  local mx = input()
  if not D.on then return end
  local P = D.P
  e.t = e.t + dt; e.cd = max(0, e.cd - dt); e.stab = max(0, e.stab - dt); e.landT = max(0, e.landT - dt)
  if p.dead or G.rew then P.jump, P.atk = nil, nil; return end

  -- encima de una lámpara o un andamio que se mueve, va con él
  local s = e.ground and e.support
  if s and s.move then
    if e.sup0 == s then e.x = e.x + (s.x - e.sx); e.y = s.y - e.h end
    e.sup0, e.sx = s, s.x
  else e.sup0 = nil end

  -- andar y saltar (dos saltos, como Montiel)
  local acc = e.ground and 4200 or 2600
  local tv = mx*RUN*(e.stab > 0 and 0.4 or 1)
  if e.vx < tv then e.vx = min(tv, e.vx + acc*dt) else e.vx = max(tv, e.vx - acc*dt) end
  if abs(mx) > 0.2 and e.stab <= 0 then e.face = mx > 0 and 1 or -1 end
  if P.jump then
    if e.ground then e.vy = -JUMP; e.ground = false; e.jumps = 1; S.play('jump', 0.3, 1.25)
    elseif e.jumps > 0 then e.jumps = e.jumps - 1; e.vy = -JUMP2; S.play('jump', 0.3, 1.4) end
  end
  e.vy = min(e.vy + (e.vy < 0 and GUP or GDOWN)*dt, MAXFALL)
  local was = e.ground
  G.moveX(e, e.vx*dt)
  G.moveY(e, e.vy*dt)
  if e.ground then
    e.jumps = 1
    if not was then e.landT = 0.14 end
    e.runPh = e.runPh + abs(e.vx)*dt/math.min(27, 8 + abs(e.vx)*0.0442)
  end
  e.state = (not e.ground) and 'air' or (abs(e.vx) > 40 and 'run' or 'idle')

  -- la daga: un pinchazo corto. Vale lo que un tajo de Montiel, apaga velas y mueve palancas
  if P.atk and e.cd <= 0 then
    e.stab, e.cd, e.hitN = 0.2, 0.34, {}
    S.play('swish', 0.35, 1.5)
  end
  if e.stab > 0 and e.stab < 0.15 then
    local cx = e.x + e.w/2
    local bx, by, bw, bh = (e.face > 0 and cx - 4 or cx - 78), e.y - 10, 82, e.h + 10
    for _, o in ipairs(G.enemies) do
      if o.state ~= 'dead' and o.state ~= 'kneel' and not o.gone and not e.hitN[o]
        and bx < o.x + o.w and bx + bw > o.x and by < o.y + o.h and by + bh > o.y then
        e.hitN[o] = true
        local vx = p.vx
        G.hit(o, 1, e.face)
        p.vx = vx                                             -- el rebote de un golpe parado no es para Montiel
      end
    end
    for _, lv in ipairs(L.levers or {}) do
      if not G.flags[lv.id] and not lv.heavy and lv.x > bx and lv.x < bx + bw and lv.y > by - 10 and lv.y < by + bh + 10 then
        G.flags[lv.id] = true; E.event('lever', lv); S.play('lever', 0.8)
      end
    end
  end
  P.jump, P.atk = nil, nil

  -- doblones: también los recoge ella
  local cx, cy = e.x + e.w/2, e.y + e.h/2
  for _, c in ipairs(G.coins) do
    if not c.got and not c.hidden and abs(c.x - cx) < 30 and abs(c.y - cy) < 48 then
      c.got = true; G.gold = G.gold + 1
      S.play('coin', 0.45, 1.1 + math.random()*0.08)
    end
  end

  -- si se queda fuera de la pantalla o se cae, vuelve junto a Montiel
  local out = cx < G.cam.x - 60 or cx > G.cam.x + G.W + 60 or e.y > G.cam.y + 720 + 140 or e.y + e.h < G.cam.y - 260
  e.away = out and e.away + dt or 0
  if e.away > 1.1 or e.y > (L.height or 720) + 900 then D.place() end
end

function D.animate(A, dt)
  local e = D.e
  if not (D.on and e) then return end
  e.animT = e.animT + dt; e.talkT = max(0, (e.talkT or 0) - dt)
  A.animate(e, dt)
end

function D.draw(A)
  local e = D.e
  if not (D.on and e) then return end
  A.fighter(e)
  -- un rombo pequeño sobre la cabeza, para no perderla de vista
  local lg = love.graphics
  local x, y = e.x + e.w/2, e.y - 22 + math.sin(e.t*4)*2
  lg.setColor(0.1, 0.07, 0.05, 0.6); lg.polygon('fill', x - 7, y, x, y - 8, x + 7, y, x, y + 8)
  lg.setColor(0.98, 0.82, 0.4, 0.95); lg.polygon('fill', x - 5, y, x, y - 6, x + 5, y, x, y + 6)
end

return D
