-- Sonidos hechos por código (borrador, sin grabaciones).
local S = { fuente = {}, on = true }
local F = 22050
local function hace(dur, f) local n = math.floor(dur * F); local d = love.sound.newSoundData(n, F, 16, 1)
  for i = 0, n - 1 do d:setSample(i, math.max(-1, math.min(1, f(i / F, i / n)))) end; return d end
local sen, pi = math.sin, math.pi
local function nota(f, t, cae) return sen(2 * pi * f * t) * math.exp(-t * cae) end
function S.carga()
  local function pon(n, dur, v, f) local s = love.audio.newSource(hace(dur, f), 'static'); s:setVolume(v); S.fuente[n] = s end
  pon('gira', .07, .35, function(t) return nota(420 - 1800 * t, t, 50) end)
  pon('fijo', .09, .35, function(t) return nota(130, t, 35) end)
  pon('compuerta', .16, .5, function(t) return nota(190, t, 22) + .4 * nota(95, t, 20) end)
  pon('fuente', .4, .4, function(t, p) return (math.random() * 2 - 1) * sen(pi * p) * .5 + nota(260 + 300 * t, t, 6) * .4 end)
  pon('cosecha', .6, .4, function(t) local s = 0; for i, f in ipairs{ 523, 659, 784 } do local a = t - (i - 1) * .09; if a > 0 then s = s + nota(f, a, 7) * .5 end end; return s end)
  pon('sed', .35, .35, function(t) local a = t % .17; return nota(700, a, 14) * .7 end)
  pon('topo', .25, .4, function(t) return nota(150 + 500 * t, t, 8) end)
  pon('fuera', .15, .4, function(t) return nota(600 + 1500 * t, t, 14) end)
  pon('sol', .8, .3, function(t, p) return sen(2 * pi * (330 + 40 * p) * t) * sen(pi * p) * .5 end)
  pon('seco', .7, .4, function(t) return nota(220 - 120 * t, t, 3) * .7 end)
  pon('gana', 1.1, .4, function(t) local s = 0; for i, f in ipairs{ 392, 523, 659, 784 } do local a = t - (i - 1) * .13; if a > 0 then s = s + nota(f, a, 4) * .4 end end; return s end)
  pon('pierde', .9, .4, function(t) return (nota(294, t, 3) + (t > .25 and nota(220, t - .25, 3) or 0)) * .5 end)
  local n1, n2 = 0, 0; local agua = hace(2, function(t, p) n1 = n1 + ((math.random() * 2 - 1) - n1) * .25; n2 = n2 + (n1 - n2) * .5; return n2 * 1.3 * (.7 + .3 * sen(2 * pi * 3 * t)) end)
  local c = 1200; local n = agua:getSampleCount(); for i = 0, c - 1 do local a = i / c; agua:setSample(i, agua:getSample(i) * a + agua:getSample(n - c + i) * (1 - a)) end        -- cierra el bucle sin chasquido
  local b = love.sound.newSoundData(n - c, F, 16, 1); for i = 0, n - c - 1 do b:setSample(i, agua:getSample(i)) end
  S.agua = love.audio.newSource(b, 'static'); S.agua:setLooping(true); S.agua:setVolume(0)
end
local MISMO = { solviene = 'sol', tapa = 'topo', cerrojo = 'fijo', ya = 'fuente' }
function S.suena(n) if not S.on then return end; local s = S.fuente[MISMO[n] or n]; if s then s:stop(); s:play() end end
local v = 0
function S.corre(q, dt)                 -- q: 0 a 1, cuánta agua corre
  v = v + ((S.on and q or 0) * .22 - v) * math.min(1, dt * 4); if v > .004 then S.agua:setVolume(v); if not S.agua:isPlaying() then S.agua:play() end elseif S.agua:isPlaying() then S.agua:stop() end
end
return S
