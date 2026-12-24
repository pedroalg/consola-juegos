-- Los dos comentaristas, al estilo de la radio deportiva: el narrador canta la jugada y el comentarista la remata.
-- Frases sueltas en snd/voz (recortadas con Golazo-herramientas/voces.py); nunca hablan los dos a la vez.
local V = {on = true}
local rnd = love.math.random
local clips, queue, cur, quiet, last = {}, {}, nil, 0, {}
local seenPlay, half

function V.load()
  if not love.filesystem.getInfo('snd/voz') then return end
  for _, f in ipairs(love.filesystem.getDirectoryItems('snd/voz')) do
    local n = f:match('^(.+)%.ogg$')
    if n then
      local ok, s = pcall(love.audio.newSource, 'snd/voz/' .. f, 'static')
      if ok then clips[n] = s end
    end
  end
end

-- elige una variante (gol1, gol2...) sin repetir la última
local function pick(base, n)
  if n <= 1 then return clips[base] and base or (clips[base .. '1'] and base .. '1' or nil) end
  local k = rnd(n)
  if k == last[base] then k = k % n + 1 end
  last[base] = k
  return base .. k
end

function V.stop()
  if cur then cur:stop() end
  cur, queue = nil, {}
end

function V.reset() V.stop(); seenPlay, half, quiet, paused = false, 1, 0, false end

-- después: segundos de espera tras la frase anterior. Con «ya», corta lo que se esté diciendo.
local function say(name, wait, now)
  if not V.on or not name or not clips[name] then return end
  if now then V.stop() end
  if #queue < 4 then queue[#queue+1] = {name=name, wait=wait or 0, age=0} end
end

local paused, left = false, 0
function V.pause(p) paused = p; if cur then if p then cur:pause() else cur:play() end end end

function V.update(dt, m)
  if not V.on or paused then return end
  if m then
    if m.phase == 'play' and not seenPlay then
      seenPlay = true
      say(pick('inicio', 2), .6); say(pick('c_inicio', 2), .4)
    end
    if m.half == 2 and half == 1 and m.phase ~= 'half' then half = 2; say('segunda', .3, true) end
    -- en los ratos tranquilos, el comentarista deja caer algo
    if m.phase == 'play' and not cur and #queue == 0 then
      quiet = quiet + dt
      if quiet > (V.nextRato or 24) then quiet = 0; V.nextRato = rnd(22, 40); say(pick('c_rato', 8), 0) end
    end
  end
  if cur then left = left - dt; if left <= 0 then cur = nil end end
  local q = queue[1]
  if q and not cur then
    q.wait = q.wait - dt
    if q.wait <= 0 then
      table.remove(queue, 1)
      cur = clips[q.name]
      cur:stop(); cur:setVolume(.95); cur:play()
      left = cur:getDuration() + .15
      if V.debug then V.debug(q.name) end
      quiet = 0
    end
  elseif q then
    -- lo que lleva mucho esperando ya no viene a cuento
    q.age = q.age + dt
    if q.age > 5 then table.remove(queue, 1) end
  end
end

function V.events(m)
  if not V.on then return end
  for _, e in ipairs(m.events) do
    local n, a = e[1], e[2]
    if n == 'goal' then
      local tm = m.teams[a] or m.scorer
      say(pick('gol', 3), .15, true)
      if tm and not m.shoot then say('eq_' .. tm.def.short, .1) end
      if not m.shoot then say(pick('c_gol', 4), .5) end
    elseif n == 'post' then say(pick('palo', 2), 0, true); say(pick('c_palo', 2), .4)
    elseif n == 'save' then
      if not cur then say(pick('parada', 2), 0); if rnd() < .6 then say(pick('c_parada', 2), .4) end end
    elseif n == 'catch' then
      if not cur and #queue == 0 and rnd() < .3 then say(pick('parada', 2), 0); say(pick('c_parada', 2), .4) end
    elseif n == 'chip' then say('vaselina', 0, true); say('c_vaselina', .4)
    elseif n == 'foul' then
      local card = e[3]
      if m.pend and m.pend.kind == 'penalty' then say('penalti', .2, true); say('c_penalti', .5)
      elseif card == 'yellow' then say('amarilla', .5, true); say('c_amarilla', .5)
      elseif card == 'red' or card == 'red2' then say('roja', .5, true); say('c_roja', .5)
      else say(pick('falta', 2), .3); if rnd() < .4 then say(pick('c_falta', 2), .4) end end
    elseif n == 'offside' then say('fuera', .4); if rnd() < .5 then say('c_fuera', .4) end
    elseif n == 'whistle' and a == 'corner' then say(pick('corner', 2), .3); if rnd() < .4 then say('c_corner', .4) end
    elseif n == 'shootout' then say('tanda', .5, true)
    elseif n == 'whistle2' then say('descanso', .6, true); say('c_descanso', .5)
    elseif n == 'whistle3' then say('final', .6, true); say('c_final', .6)
    end
  end
end

return V
