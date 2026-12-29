-- Lo que comparten los cuatro capítulos nuevos de la 2.71 (corral, brigida, marea, acueducto): piezas para montar el nivel,
-- lances por tandas y el autómata de pruebas.
local S = require 'sfx'
local H = require 'capitulo'
local L = require 'level'
local B = {}
local abs, min, max, floor = math.abs, math.min, math.max, math.floor

---------------------------------------------------------------- piezas del nivel (se usan desde el archivo de datos)
function B.gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x+20, feet-120, 40, 120, 'gate'; return t end
function B.plank(x, y, w, name) return {x=x, y=y, w=w, h=16, kind='plank', oneway=true, name=name} end
function B.solid(kind, x, y, w, name, o)
  local s = {x=x, y=y, w=w, h=1500, kind=kind, name=name}
  for k, v in pairs(o or {}) do s[k] = v end
  return s
end
-- tanda: B.wave(y, 'guard', x, 'halberd', x, ...)
function B.wave(y, ...)
  local t, a = {}, {...}
  for i = 1, #a, 2 do t[#t+1] = {kind=a[i], x=a[i+1], y=y} end
  return t
end
function B.rows(coins) return function(x, y, n, dx, dy) for i = 0, n-1 do coins[#coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end end

---------------------------------------------------------------- lances: tandas que entran por los lados y abren una reja al acabar
-- a = {id=, x0=, x1= (hasta dónde llegan los malos), y=, waves={{{x=, kind=, sub=, up=}, ...}, ...}, gap=segundos entre tandas,
--      onWave=function(G, E, k), onEnd=function(G, E)}
function B.start(C, a) C.lance = a; a.k, a.t = 0, a.delay or 0.6 end
function B.running(C) return C.lance ~= nil end
local function left(G, a) local n = 0; for _, e in ipairs(G.enemies) do if e.lance == a.id and e.state ~= 'dead' and e.state ~= 'kneel' then n = n + 1 end end return n end
B.left = left
function B.step(C, G, E, dt)
  local a = C.lance
  if not a or G.p.dead then return end
  if left(G, a) > 0 then return end
  a.t = a.t - dt
  if a.t > 0 then return end
  if a.k >= #a.waves then C.lance = nil; G.flags[a.id] = true; if a.onEnd then a.onEnd(G, E) end; return end
  a.k = a.k + 1; a.t = a.gap or 1.2
  for _, d in ipairs(a.waves[a.k]) do
    local e = H.enter(G, {x=d.x, y=d.y or a.y, kind=d.kind, sub=d.sub, skin=d.skin, sc=d.sc, hp=d.hp, gmax=d.gmax, minX=a.x0, maxX=a.x1}, d.up)
    e.cool = 0.6 + math.random()*0.7; e.lance = a.id
  end
  if a.onWave then a.onWave(G, E, a.k) end
end
-- al caer: la tanda vuelve a empezar
function B.retry(C, G)
  local a = C.lance
  if not a then return end
  for _, e in ipairs(G.enemies) do if e.lance == a.id and e.state ~= 'dead' then e.gone = true; e.state = 'dead'; e.t = 9 end end
  a.k = max(0, a.k - 1); a.t = 1.4
end
-- figura de los soldados según el capítulo: skins = {guard={...}, halberd={...}}
function B.dress(G, skins)
  for i, e in ipairs(G.enemies) do
    local t = skins[e.kind]
    if t and not e.skin and not e.sub then e.vs = e.vs or (floor(e.home) + (e.voice or 1)) % #t + 1; e.skin = t[e.vs] or nil; if not e.skin then e.skin = nil end end
  end
end

---------------------------------------------------------------- autómata
-- C.free = {{x0, x1 [, y0, y1]}}: tramos donde manda soltura.bot (palos, sogas, toldos, cornisas, tirolinas)
function B.bot(C, G, I)
  local p = G.p
  if p.dead then return false end
  local cx, feet = p.x + p.w/2, p.y + p.h
  local SO = require 'soltura'
  if p.swing then I.mx = 1; I.jump = true; return true end
  if p.bar or p.zip or p.shim or p.barLast then return SO.bot(G, I) end
  if p.tap then I.mx = 1; I.jump = false; return true end
  if p.hang then I.mx = p.hang.d; I.jump = true; return true end
  local a = C.lance
  if a then
    local go, best = H.hunt(G, I, function(e) return e.lance == a.id end, 115)
    if go then return true end
    if not best then I.mx = cx < a.x0 + 260 and 1 or (cx > a.x1 - 260 and -1 or 0); I.jump = false; return true end
    return false
  end
  for _, z in ipairs(C.free or {}) do
    if cx > z[1] and cx < z[2] and (not z[3] or (feet > z[3] and feet < z[4])) then
      local near = false
      for _, e in ipairs(G.enemies) do if e.state ~= 'dead' and abs(e.x - p.x) < 190 and abs(e.y + e.h - feet) < 60 then near = true end end
      if (not near or not p.ground) and SO.bot(G, I) then return true end
    end
  end
  return H.gates(G, I)
end
return B
