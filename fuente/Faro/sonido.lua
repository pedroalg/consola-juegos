-- Sonidos hechos por código: es un borrador, sin ficheros de audio.
local S = {}
local HZ = 22050
local bancos = {}

local function crea(dur, f, vol)
  local n = math.floor(dur * HZ)
  local d = love.sound.newSoundData(n, HZ, 16, 1)
  for i = 0, n - 1 do
    local t = i / HZ
    local borde = math.min(1, t / 0.004, (dur - t) / 0.02)
    d:setSample(i, math.max(-1, math.min(1, f(t, dur) * vol * borde)))
  end
  return love.audio.newSource(d)
end

local function campana(hz) return function(t)
  return (math.sin(2 * math.pi * hz * t) + .35 * math.sin(4 * math.pi * hz * t) + .15 * math.sin(6.02 * math.pi * hz * t)) * math.exp(-t * 5)
end end

function S.carga()
  bancos.giro = crea(.07, function(t) return (math.sin(2 * math.pi * 320 * t) + love.math.randomNormal(.25)) * math.exp(-t * 60) end, .3)
  bancos.mueve = crea(.03, function(t) return math.sin(2 * math.pi * 500 * t) * math.exp(-t * 90) end, .12)
  bancos.senal = crea(.3, function(t) return math.sin(2 * math.pi * (t < .12 and 660 or 880) * t) * math.exp(-t * 7) end, .22)
  bancos.pista = crea(.5, campana(880), .16)
  bancos.gaviota = crea(.3, function(t) return math.sin(2 * math.pi * (900 * t - 900 * t * t)) * math.sin(math.pi * t / .3) end, .2)
  -- Cada color del barco tiene su nota
  local notas = { 262, 330, 294, 392, 349, 440, 523 }
  for c = 1, 7 do bancos["barco" .. c] = crea(.9, campana(notas[c]), .24) end
  bancos.fin = crea(1.8, function(t)
    local s = 0
    for i, hz in ipairs { 262, 330, 392, 523, 659 } do
      local u = t - (i - 1) * .11
      if u > 0 then s = s + campana(hz)(u) * math.exp(u * 2.4) * .5 end
    end
    return s
  end, .28)
end

function S.toca(q, a)
  local s = bancos[q .. (q == "barco" and a or "")]
  if s then s:stop(); s:play() end
end

return S
