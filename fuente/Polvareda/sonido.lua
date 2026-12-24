-- Motores, efectos y música.
local C = require 'carrera'
local S = {musica = true}
local fx, bucle = {}, {}
local min, max, sqrt = math.min, math.max, math.sqrt

function S.carga()
  for n, k in pairs{nitro = 2, cae = 3, golpe = 3, agua = 2, cuenta = 1, verde = 1, bote = 1, menu = 2, ok = 1, vuelta = 1, gana = 1, pierde = 1} do
    local ok, s = pcall(love.audio.newSource, 'snd/' .. n .. '.ogg', 'static')
    if ok then fx[n] = {s}; for i = 2, k do fx[n][i] = s:clone() end end
  end
  for _, n in ipairs{'motor1', 'motor2', 'tierra', 'publico', 'rival', 'musica'} do
    local ok, s = pcall(love.audio.newSource, 'snd/' .. (n == 'rival' and 'motor2' or n) .. '.ogg', n == 'musica' and 'stream' or 'static')
    if ok then s:setLooping(true); s:setVolume(n == 'musica' and .5 or 0); bucle[n] = s end
  end
end
function S.toca(n, v, p)
  local l = fx[n]
  if not l then return end
  local s = l[1]
  for _, q in ipairs(l) do if not q:isPlaying() then s = q break end end
  s:stop(); s:setVolume(min(1, v or 1)); s:setPitch(p or 1); s:play()
end
local function vol(n, v, p)
  local s = bucle[n]
  if not s then return end
  if v <= .004 then if s:isPlaying() then s:pause() end return end
  s:setVolume(min(1, v)); if p then s:setPitch(max(.2, min(3, p))) end
  if not s:isPlaying() then s:play() end
end
function S.menu(on)
  local m = bucle.musica
  if not m then return end
  if on and S.musica then if not m:isPlaying() then m:play() end elseif m:isPlaying() then m:pause() end
end
function S.calla() for n in pairs(bucle) do if n ~= 'musica' then vol(n, 0) end end end

local rpm, marcha, vsuelo = .2, 1, 0
local TOPE = {8, 14.5, 21, 28, 60}
function S.carrera(dt)
  local c = C.yo
  local v = math.abs(c.vf or 0)
  local meta
  if C.estado == 'cuenta' then meta = .22 + .62 * (c.gas or 0)
  else
    if v > TOPE[marcha] and marcha < 5 then marcha = marcha + 1 elseif marcha > 1 and v < TOPE[marcha - 1] * .86 then marcha = marcha - 1 end
    local a, b = marcha > 1 and TOPE[marcha - 1] * .62 or 0, marcha == 5 and 37 or TOPE[marcha]
    meta = .24 + .70 * max(0, min(1.15, (v - a) / (b - a)))
    if c.aire > 0 and c.gas > 0 then meta = meta + .22 end
    if c.gas <= 0 then meta = meta * .86 end
  end
  rpm = rpm + (meta - rpm) * (1 - math.exp(-dt * 11))
  local carga = c.gas > 0 and 1 or .62
  local x = max(0, min(1, (rpm - .25) / .45))
  vol('motor1', .50 * carga * (1 - x), .7 + rpm * 1.75)
  vol('motor2', .42 * carga * x, .34 + rpm * .98)
  local t = c.aire <= 0 and C.estado ~= 'cuenta' and min(.55, v * .007 + c.desl * .06) or 0
  vsuelo = vsuelo + (t - vsuelo) * (1 - math.exp(-dt * 14))
  vol('tierra', vsuelo, .85 + v * .012)
  -- el rival más cercano, y el público de la recta de meta
  local d2, r = 1e9, nil
  for _, o in ipairs(C.coches) do
    if o ~= c then local d = (o.x - c.x) ^ 2 + (o.y - c.y) ^ 2; if d < d2 then d2, r = d, o end end
  end
  if r then vol('rival', .24 / (1 + d2 / 90), .5 + math.abs(r.vf or 0) * .022 + .05 * (r.id % 3)) end
  local g = math.abs((c.s or 0) - 150)
  vol('publico', max(.03, .34 * max(0, 1 - g / 90)) + (c.final and .2 or 0))
end
function S.aviso(a)
  local c, t, y = a.c, a.t, C.yo
  local v = 1
  if c and c ~= y then v = max(0, 1 - sqrt((c.x - y.x) ^ 2 + (c.y - y.y) ^ 2) / 45) * .6 end
  if v <= .03 then return end
  if t == 'cae' then S.toca('cae', v * min(1, a.v / 12), .9 + love.math.random() * .2)
  elseif t == 'golpe' then S.toca('golpe', v * min(1, a.v / 10), .85 + love.math.random() * .3)
  elseif t == 'agua' then S.toca('agua', v * .8, .9 + love.math.random() * .2)
  elseif t == 'nitro' then S.toca('nitro', v * .8)
  elseif t == 'cuenta' or t == 'verde' then S.toca(t, .8)
  elseif c == y and (t == 'bote' or t == 'vuelta') then S.toca(t, .7)
  elseif c == y and t == 'meta' then S.toca(y.puesto <= 3 and 'gana' or 'pierde', .9) end
end
return S
