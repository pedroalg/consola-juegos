-- Lo que comparten los guiones de los capítulos 10 a 12: nombres, tandas, la Urraca que espera más adelante y el autómata.
local S = require 'sfx'
local H = {}
local abs, min, max = math.abs, math.min, math.max

function H.say(who, txt) return {who=who, txt=txt} end

function H.allNames(G, E, now)
  local p = G.p
  if p.maxhp < 6 then p.maxhp = 6; p.hp = 6 end
  if now then S.play('fanfare', 0.4, 1.2); E.note('Los tres nombres. Ganas una cruz más.', 5) end
end

-- pone la música y el ambiente que tocan si no están ya
function H.scene(mus, amb) if S.scene ~= mus..'/'..amb then S.setScene(mus, amb) end end

function H.alive(G, zone)
  local n = 0
  for _, e in ipairs(G.enemies) do if e.zone == zone and e.state ~= 'dead' and not e.gone then n = n + 1 end end
  return n
end
function H.clear(G, zone)
  for _, e in ipairs(G.enemies) do if e.zone == zone and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
end
-- entra un enemigo que ya sabe dónde estás; up = desde cuánta altura cae
function H.enter(G, d, up)
  local e = G.addEnemy(d)
  e.state = 'chase'; e.alert = 0.8; e.hunt = true; e.skin = d.skin or e.skin
  if up then e.y = e.y - up; e.ground = false; e.vy = 200 end
  return e
end

-- la Urraca aparece en el siguiente sitio (posts) cuando no la ves llegar
function H.posts(C, G, posts)
  local u, p = C.urraca, G.p
  local cx, feet = p.x + p.w/2, p.y + p.h
  local nx = posts[(C.post or 1) + 1]
  if nx and not u.path and cx > nx[1] - 900 and abs(u.x - cx) > 700 and (abs(nx[1] - cx) > 300 or abs(nx[2] - feet) > 400) then
    C.post = (C.post or 1) + 1; u.hidden = false
    u.x = nx[1] - u.w/2; u.y = nx[2] - u.h; u.face = cx < nx[1] and -1 or 1
  end
end

function H.put(n, x, y, face) n.x = x - n.w/2; n.y = y - n.h; n.vx, n.vy = 0, 0; n.ground = true; if n.npc then n.path = nil; n.hidden = false; n.state = 'idle' end; if face then n.face = face end end

---------------------------------------------------------------- autómata
-- a por el más cercano de los que cumplan f, en la misma planta
function H.hunt(G, I, f, near)
  local p = G.p
  local cx, feet = p.x + p.w/2, p.y + p.h
  local best
  for _, e in ipairs(G.enemies) do
    if e.state ~= 'dead' and e.state ~= 'kneel' and f(e) and abs(e.y + e.h - feet) < 130 then
      local d = e.x + e.w/2 - cx
      if not best or abs(d) < abs(best) then best = d end
    end
  end
  if best and abs(best) > (near or 120) then I.mx = best > 0 and 1 or -1; I.jump = false; return true, best end
  return false, best
end
-- ante una reja que abre una zona: a por los que quedan o esperar a la tanda
function H.gates(G, I)
  local p = G.p
  local cx, feet = p.x + p.w/2, p.y + p.h
  for _, g in ipairs(G.L.solids) do
    if g.kind == 'gate' and g.zone and not g.gone and g.x > cx and g.x - cx < 1000 and abs(g.y + g.h - feet) < 60 then
      local go, best = H.hunt(G, I, function(e) return e.zone == g.zone end)
      if go then return true end
      if not best and g.x - cx < 260 then I.mx = 0; return true end
    end
  end
  return false
end
return H
