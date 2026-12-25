-- Motor, frenazos, ambiente y efectos.
local M, G, A, Q = require 'coches', require 'gente', require 'aire', require 'ciudad'
local S = {efectos = true}
local fx, bucle = {}, {}
local min, max, abs, sqrt = math.min, math.max, math.abs, math.sqrt
local rnd = love.math.random
function S.carga()
  for n, k in pairs{golpe = 4, trasto = 4, claxon = 3, puerta = 2, eh1 = 2, eh2 = 2, paso = 3, menu = 2, ok = 1, gaviota = 2} do
    local ok, s = pcall(love.audio.newSource, 'snd/' .. n .. '.ogg', 'static')
    if ok then fx[n] = {s}; for i = 2, k do fx[n][i] = s:clone() end end
  end
  for _, n in ipairs{'motor1', 'motor2', 'rival', 'derrape', 'ambiente', 'noche'} do
    local ok, s = pcall(love.audio.newSource, 'snd/' .. n .. '.ogg', (n == 'ambiente' or n == 'noche') and 'stream' or 'static')
    if ok then s:setLooping(true); s:setVolume(0); bucle[n] = s end
  end
end
-- sirena de dos tonos y avisos de los encargos, hechos con senos (no hay grabación)
local function sinte(dur, f)
  local n = math.floor(dur * 22050)
  local d = love.sound.newSoundData(n, 22050, 16, 1)
  for i = 0, n - 1 do d:setSample(i, max(-1, min(1, f(i / 22050)))) end
  return love.audio.newSource(d, 'static')
end
local function nota(t, t0, f, dur, cae) local x = t - t0; if x < 0 or x > dur then return 0 end return (math.sin(6.2832 * f * x) + .3 * math.sin(12.5664 * f * x)) * math.exp(-x * cae) * min(1, x * 400) * min(1, (dur - x) * 200) end
function S.inventa()
  bucle.sirena = sinte(1, function(t) local f, x = t < .5 and 450 or 600, t % .5; local e = min(1, x * 300) * min(1, (.5 - x) * 300)
    return (math.sin(6.2832 * f * t) * .5 + math.sin(12.5664 * f * t) * .22 + math.sin(18.8496 * f * t) * .12) * e end)
  bucle.sirena:setLooping(true); bucle.sirena:setVolume(0)
  local ding = sinte(.4, function(t) return nota(t, 0, 1175, .4, 9) * .6 end)
  local logro = sinte(.75, function(t) return (nota(t, 0, 784, .3, 8) + nota(t, .11, 988, .3, 8) + nota(t, .22, 1175, .3, 8) + nota(t, .33, 1568, .42, 6)) * .5 end)
  local fallo = sinte(.7, function(t) return (nota(t, 0, 392, .25, 6) + nota(t, .18, 330, .25, 6) + nota(t, .36, 262, .34, 5)) * .55 end)
  fx.ding, fx.logro, fx.fallo = {ding, ding:clone()}, {logro}, {fallo}
end
function S.toca(n, v, p)
  local l = fx[n]
  if not l or not S.efectos then return end
  local s = l[1]
  for _, q in ipairs(l) do if not q:isPlaying() then s = q break end end
  s:stop(); s:setVolume(min(1, v or 1)); s:setPitch(p or 1); s:play()
end
local function vol(n, v, p)
  local s = bucle[n]
  if not s then return end
  if v <= .004 or not S.efectos then if s:isPlaying() then s:pause() end return end
  s:setVolume(min(1, v)); if p then s:setPitch(max(.2, min(3, p))) end
  if not s:isPlaying() then s:play() end
end
function S.calla() for n in pairs(bucle) do vol(n, 0) end end
local gav = 6
local rpm, marcha, der, amb, pasos = .2, 1, 0, 0, 0
local TOPE = {7, 13, 19, 26, 60}
local TONO = {utilitario = 1.12, berlina = .95, taxi = .92, deportivo = 1.18, furgon = .78, camioneta = .82, autobus = .60, patrulla = 1.0}
function S.paso(dt)
  local c, y = M.yo or M.con, G.yo
  amb = min(1, amb + dt)
  vol('ambiente', (c and .26 or .42) * amb * (1 - .65 * A.noche)); vol('noche', (c and .20 or .38) * amb * A.noche)
  local o = c or y
  gav = gav - dt                                          -- gaviotas de día, más cerca del mar
  if gav <= 0 then gav = 9 + rnd() * 16; if A.noche < .5 then S.toca('gaviota', (.08 + .20 * max(0, min(1, (o.y - Q.d.costa + 118) / 110))) * (c and .7 or 1), .9 + rnd() * .2) end end
  if c then
    local v = abs(c.vf or 0)
    if v > TOPE[marcha] and marcha < 5 then marcha = marcha + 1 elseif marcha > 1 and v < TOPE[marcha - 1] * .86 then marcha = marcha - 1 end
    local a, b = marcha > 1 and TOPE[marcha - 1] * .62 or 0, marcha == 5 and 36 or TOPE[marcha]
    local meta = .20 + .66 * max(0, min(1.1, (v - a) / (b - a)))
    if c.gas <= 0 then meta = meta * .84 end
    if c.mano and c.gas > 0 then meta = .85 end
    rpm = rpm + (meta - rpm) * (1 - math.exp(-dt * 10))
    local g, x, k = c.gas > 0 and 1 or .6, max(0, min(1, (rpm - .25) / .45)), TONO[c.m.id]
    vol('motor1', .40 * g * (1 - x), (.7 + rpm * 1.6) * k); vol('motor2', .32 * g * x, (.50 + rpm * .78) * k)
  else vol('motor1', 0); vol('motor2', 0); rpm, marcha = .2, 1 end
  local d = c and c.desl > 2.4 and abs(c.vf) > 3 and min(.42, c.desl * .06) or 0
  der = der + (d - der) * (1 - math.exp(-dt * 16))
  vol('derrape', der, .92 + (c and min(.2, abs(c.vf) * .006) or 0))
  -- el coche en marcha más cercano
  local m, q = 1e9, nil
  for _, r in ipairs(M.cerca) do if r.ia or r.hum and r ~= c then local s = (r.x - o.x) ^ 2 + (r.y - o.y) ^ 2; if s < m then m, q = s, r end end end
  local ms = 1e9
  for _, r in ipairs(M.cerca) do if r.sirena then ms = min(ms, (r.x - o.x) ^ 2 + (r.y - o.y) ^ 2) end end
  vol('sirena', ms < 1e8 and .20 / (1 + ms / 1200) or 0)
  if q then vol('rival', .20 / (1 + m / 90), .45 + abs(q.v) * .03 + .05 * (q.id % 3)) else vol('rival', 0) end
  if not c and y.est == 'pie' then
    local v = sqrt(y.vx * y.vx + y.vy * y.vy)
    if v > 1 then pasos = pasos + dt * (3.4 + v * 1.75) / math.pi; if pasos > 1 then pasos = pasos - 1; S.toca('paso', v > 4 and .34 or .2, .9 + rnd() * .25) end end
  end
end
function S.aviso(a)
  local o = M.yo or M.con or G.yo
  local v = max(0, 1 - sqrt((a.x - o.x) ^ 2 + (a.y - o.y) ^ 2) / 42)
  if v <= .03 then return end
  local t = a.t
  if t == 'golpe' then S.toca('golpe', v * min(1, .2 + a.v / 14), .85 + rnd() * .3)
  elseif t == 'trasto' then S.toca('trasto', v * .7, .9 + rnd() * .3)
  elseif t == 'claxon' then S.toca('claxon', v * .55, a.c.m and (TONO[a.c.m.id] * .5 + .5) or 1)
  elseif t == 'puerta' then S.toca('puerta', v * .8)
  elseif t == 'atropello' then S.toca('golpe', v * .45, 1.4); S.toca(rnd(2) == 1 and 'eh1' or 'eh2', v * .7, .9 + rnd() * .35)
  elseif t == 'susto' or t == 'protesta' then S.toca(rnd(2) == 1 and 'eh1' or 'eh2', v * .5, .85 + rnd() * .45) end
end
return S
