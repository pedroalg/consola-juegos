-- Sonido: efectos, ambiente y música de cada acto. Los .ogg de snd/ los prepara CapaYAcero-herramientas/sonidos.py.
local S = {on=false, src={}, muted=false, songs={}, ambs={}}

-- cuántas tomas hay de cada efecto (snd/clang1.ogg, clang2.ogg...): se alternan para que no suene siempre igual
local TOMAS = {
  clang=4, swish=4, dash=4, jump=4, hit=4, hurt=4, land=2, step=2, thud=2, block=2, lever=2, crumble=2, twang=2,
  thunder=2, splash=2, wind=2, coin=1, check=1, fanfare=1, gate=1, rope=1, bell=1, rewind=1,
  -- voces (2.13): murmullos de Montiel, la Urraca, Bracamonte e Ibarra, y gritos de los guardias
  vm=4, vu=4, vb=3, vi=2, vg_go=2, vg_alto=1, vg_wave=1, vg_yield=1,
}

function S.init()
  if not love.audio then return end
  S.on = pcall(function()
    for name, n in pairs(TOMAS) do
      local t = {last=0}
      for i = 1, n do t[i] = love.audio.newSource('snd/'..name..i..'.ogg', 'static') end
      S.src[name] = t
    end
  end)
end

-- devuelve la fuente, por si hay que cortarla antes de que acabe
function S.play(name, vol, pitch)
  if not S.on or S.muted then return end
  local t = S.src[name]
  if not t then return end
  local i = math.random(#t)
  if i == t.last then i = i % #t + 1 end
  t.last = i
  local c = t[i]:clone()
  c:setVolume(vol or 1); c:setPitch(pitch or 1)
  c:play()
  return c
end

-- música y ambiente del acto: se abren la primera vez y se guardan
local function loop(cache, file, vol)
  if not cache[file] then
    local src = love.audio.newSource('snd/'..file..'.ogg', 'stream')
    src:setLooping(true); src:setVolume(vol)
    cache[file] = src
  end
  return cache[file]
end
function S.setScene(song, amb)
  if not S.on then return end
  if S.music then S.music:stop() end
  if S.amb then S.amb:stop() end
  S.music = song and loop(S.songs, 'mus_'..song, 0.5)
  S.amb = amb and loop(S.ambs, 'amb_'..amb, 0.25)
end

function S.setMusic(playing)
  if not S.on then return end
  for _, src in ipairs{S.music or false, S.amb or false} do
    if src then
      if playing and not S.muted then
        if not src:isPlaying() then src:play() end
      else
        src:pause()
      end
    end
  end
end

function S.toggleMute()
  S.muted = not S.muted
  if S.muted then S.setMusic(false) end
end

return S
