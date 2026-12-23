-- Música y sonidos de Golazo. La grada, el gol, las ocasiones y los golpeos son grabaciones reales (Mixkit y Pixabay,
-- preparadas con Golazo-herramientas/sonidos_reales.py); el resto se genera con sonidos.py.
local Snd = {musicOn = true}
local rnd = love.math.random
local S = {}
local loops = {}
local excite, chantT, chantV, chantCur, chantLen = 0, 12, 0, nil, 0
local crowdOn = false

local function src(name, n, kind)
  local t = {}
  for i = 1, n or 1 do
    local ok, s = pcall(love.audio.newSource, 'snd/' .. name .. '.ogg', kind or 'static')
    if ok then t[i] = s end
  end
  return t
end

function Snd.load()
  for _, d in ipairs{{'toque', 4}, {'pase', 4}, {'chut', 3}, {'bote', 3}, {'red', 1}, {'palo', 2}, {'choque', 3}, {'plancha', 2},
    {'parada', 2}, {'pito1', 2}, {'pito2', 1}, {'pito3', 1}, {'gol', 1}, {'uy', 2}, {'aplauso', 2}, {'menu1', 3}, {'menu2', 2},
    {'menu3', 2}, {'fanfarria', 1}, {'victoria', 1}, {'derrota', 1}} do
    S[d[1]] = src(d[1], d[2])
  end
  for _, n in ipairs{'grada', 'cantico'} do
    loops[n] = src(n, 1)[1]
    if loops[n] then loops[n]:setLooping(true); loops[n]:setVolume(0) end
  end
  loops.lluvia = src('lluvia', 1)[1]
  if loops.lluvia then loops.lluvia:setLooping(true); loops.lluvia:setVolume(.5) end
  loops.musica = src('musica', 1, 'stream')[1]
  if loops.musica then loops.musica:setLooping(true); loops.musica:setVolume(.55) end
end

local ALIAS = {whistle1='pito1', whistle2='pito2', whistle3='pito3'}
function Snd.play(name, vol, pitch)
  local list = S[ALIAS[name] or name]
  if not list or not list[1] then return end
  local s = list[1]
  for _, q in ipairs(list) do if not q:isPlaying() then s = q break end end
  s:stop(); s:setVolume(vol or 1); s:setPitch(pitch or 1); s:play()
end

function Snd.ui(kind) Snd.play(kind == 'ok' and 'menu2' or (kind == 'back' and 'menu3' or 'menu1'), .5) end

-- música de los menús
function Snd.music(on)
  local m = loops.musica
  if not m then return end
  on = on and Snd.musicOn
  if on and not m:isPlaying() then m:play() elseif not on and m:isPlaying() then m:pause() end
end

-- lluvia de fondo
local rainOn = false
function Snd.rain(on) rainOn = on; if loops.lluvia and not on then loops.lluvia:pause() end end

-- ambiente de la grada durante el partido
function Snd.crowd(on)
  crowdOn = on
  if loops.lluvia then if on and rainOn then loops.lluvia:play() else loops.lluvia:pause() end end
  for _, n in ipairs{'grada', 'cantico'} do
    local s = loops[n]
    if s then
      if on and n == 'grada' and not s:isPlaying() then s:play()
      elseif not on then s:pause() end
    end
  end
  if on and chantCur and loops[chantCur] then loops[chantCur]:play() end
end

function Snd.update(dt, m)
  if not crowdOn or not m then return end
  -- la grada sube cuando el balón ronda un área y tras las ocasiones
  local b = m.ball
  local near = math.max(0, (math.abs(b.x) - 26)/24)
  local target = .34 + .3*math.min(1, near) + excite*.3
  if m.phase == 'goal' then target = .75 end
  excite = math.max(0, excite - dt*.35)
  local g = loops.grada
  if g then g:setVolume(g:getVolume() + (math.min(1, target) - g:getVolume())*math.min(1, dt*2.5)) end
  -- cánticos y palmas que van y vienen
  chantT = chantT - dt
  if not chantCur and chantT <= 0 and m.phase == 'play' then
    chantCur = 'cantico'            -- la grada se viene arriba un rato
    chantLen = rnd(10, 22)
    local s = loops[chantCur]
    if s then s:setVolume(0); s:seek(0); s:play() else chantCur = nil; chantT = 20 end
  end
  if chantCur then
    chantLen = chantLen - dt
    local goal = chantLen > 0 and .5 or 0
    chantV = chantV + (goal - chantV)*math.min(1, dt*1.2)
    local s = loops[chantCur]
    s:setVolume(chantV)
    if chantLen <= 0 and chantV < .02 then s:pause(); chantCur = nil; chantV = 0; chantT = rnd(9, 24) end
  end
end

function Snd.events(m)
  for _, e in ipairs(m.events) do
    local n, a = e[1], e[2]
    local p = .94 + rnd()*.12
    if n == 'kick' then
      local v = a or 10
      if v < 13 then Snd.play('toque', .55, p) elseif v < 23 then Snd.play('pase', .7, p) else Snd.play('chut', .95, p) end
    elseif n == 'shot' then excite = math.min(1.5, excite + .5)
    elseif n == 'feint' then Snd.play('plancha', .3, 1.5)
    elseif n == 'orient' then Snd.play('toque', .5, 1.1)
    elseif n == 'touch' then Snd.play('toque', .1 + math.min(.12, (a or 0)*.012), 1.15 + rnd()*.2)
    elseif n == 'bounce' then Snd.play('bote', .45, p)
    elseif n == 'header' then Snd.play('toque', .6, p*1.15)
    elseif n == 'goal' then
      Snd.play('red', .9); Snd.play('gol', 1); Snd.play('fanfarria', .45); excite = 1.5
    elseif n == 'post' then Snd.play('palo', .85, p); Snd.play('uy', .8); excite = 1.2
    elseif n == 'save' then Snd.play('parada', .9, p); Snd.play('uy', .7); Snd.play('aplauso', .45); excite = 1
    elseif n == 'catch' then Snd.play('parada', .6, p)
    elseif n == 'block' then Snd.play('choque', .5, p)
    elseif n == 'tackle' then Snd.play('choque', .6, p)
    elseif n == 'slide' then Snd.play('plancha', .55, p)
    elseif n == 'whistle' then Snd.play('pito1', .5)
    elseif n == 'foul' or n == 'offside' then Snd.play('pito1', .7); if e[3] and n == 'foul' then Snd.play('uy', .5) end
    elseif n == 'whistle1' or n == 'whistle2' or n == 'whistle3' then
      Snd.play(n, .6)
      if n ~= 'whistle1' then Snd.play('aplauso', .5) end
    end
  end
  for i = #m.events, 1, -1 do m.events[i] = nil end
end

return Snd
