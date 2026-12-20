-- Sonidos generados por código (sin archivos externos)
local Snd = {}
local RATE = 22050
local rnd = love.math.random
local sin, exp, pi = math.sin, math.exp, math.pi

local function make(dur, fn)
  local n = math.floor(dur*RATE)
  local sd = love.sound.newSoundData(n, RATE, 16, 1)
  local st = {}
  for i = 0, n - 1 do
    local v = fn(i/RATE, st)
    if v > 1 then v = 1 elseif v < -1 then v = -1 end
    sd:setSample(i, v)
  end
  return sd
end

local srcs = {}
function Snd.load()
  local kick = make(.12, function(t, s)
    s.lp = (s.lp or 0)*.6 + (rnd()*2 - 1)*.4
    return (s.lp*.8*exp(-t*55) + sin(2*pi*(95 - t*200)*t)*exp(-t*28)*.9)
  end)
  local bounce = make(.08, function(t, s)
    s.lp = (s.lp or 0)*.7 + (rnd()*2 - 1)*.3
    return (s.lp*.5 + sin(2*pi*140*t)*.6)*exp(-t*50)
  end)
  local whistle = function(d, gaps)
    return make(d, function(t)
      local on = 1
      if gaps then for _, gp in ipairs(gaps) do if t > gp[1] and t < gp[2] then on = 0 end end end
      local f = 2900 + sin(2*pi*38*t)*120
      local env = math.min(1, t*60, (d - t)*30)
      return (sin(2*pi*f*t)*.35 + sin(2*pi*f*2*t)*.08 + (rnd()*2 - 1)*.04)*env*on
    end)
  end
  local crowd = make(4, function(t, s)
    s.a = (s.a or 0)*.97 + (rnd()*2 - 1)*.03
    s.b = (s.b or 0)*.9 + (rnd()*2 - 1)*.1
    local swell = .75 + .25*sin(2*pi*t/4)
    return (s.a*3.2 + s.b*.5)*swell*.5
  end)
  local cheer = make(3.2, function(t, s)
    s.a = (s.a or 0)*.93 + (rnd()*2 - 1)*.07
    s.b = (s.b or 0)*.75 + (rnd()*2 - 1)*.25
    local env = math.min(1, t*3)*math.min(1, (3.2 - t)*1.2)
    return (s.a*2.4 + s.b*.6)*env*.75
  end)
  local post = make(.5, function(t)
    return (sin(2*pi*880*t)*.5 + sin(2*pi*1320*t)*.3 + sin(2*pi*2010*t)*.15)*exp(-t*9)
  end)
  local tackle = make(.15, function(t, s)
    s.lp = (s.lp or 0)*.85 + (rnd()*2 - 1)*.15
    return s.lp*2.5*exp(-t*20)
  end)
  local function src(sd, n) local t = {} for i = 1, n do t[i] = love.audio.newSource(sd, 'static') end return t end
  srcs.kick = src(kick, 4); srcs.bounce = src(bounce, 3)
  srcs.whistle1 = src(whistle(.32), 1)
  srcs.whistle2 = src(whistle(1.0, {{.3, .45}, {.6, .7}}), 1)
  srcs.whistle3 = src(whistle(1.5, {{.3, .45}, {.6, .75}}), 1)
  srcs.cheer = src(cheer, 1); srcs.post = src(post, 2); srcs.tackle = src(tackle, 3)
  srcs.crowd = love.audio.newSource(crowd, 'static')
  srcs.crowd:setLooping(true)
  srcs.crowd:setVolume(.22)
end

function Snd.play(name, vol)
  local list = srcs[name]
  if not list then return end
  for _, s in ipairs(list) do
    if not s:isPlaying() then s:setVolume(vol or 1); s:play() return end
  end
  list[1]:stop(); list[1]:setVolume(vol or 1); list[1]:play()
end

function Snd.crowd(on)
  if not srcs.crowd then return end
  if on and not srcs.crowd:isPlaying() then srcs.crowd:play() elseif not on then srcs.crowd:pause() end
end

function Snd.events(m)
  for _, e in ipairs(m.events) do
    local n, a = e[1], e[2]
    if n == 'kick' then Snd.play('kick', math.min(1, .35 + (a or 10)/30))
    elseif n == 'shot' then
    elseif n == 'bounce' then Snd.play('bounce', .5)
    elseif n == 'header' then Snd.play('kick', .6)
    elseif n == 'throw' then
    elseif n == 'goal' then Snd.play('cheer', 1); Snd.play('whistle1', .6)
    elseif n == 'post' then Snd.play('post', .7)
    elseif n == 'tackle' or n == 'slide' or n == 'save' or n == 'catch' or n == 'dive' then
      if n ~= 'dive' and n ~= 'slide' then Snd.play('tackle', .7) end
      if n == 'save' then Snd.play('kick', .8) end
    elseif n == 'whistle' then Snd.play('whistle1', .5)
    elseif n == 'whistle1' or n == 'whistle2' or n == 'whistle3' then Snd.play(n, .55)
    end
  end
  for i = #m.events, 1, -1 do m.events[i] = nil end
end

return Snd
