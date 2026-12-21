-- Sonido generado por código: efectos de esgrima y una guitarra (Karplus-Strong) en bucle.
local S = {on=false, src={}, muted=false}
local RATE = 22050
local sin, exp, pi, floor, max, min = math.sin, math.exp, math.pi, math.floor, math.max, math.min
local rnd = math.random

local function make(dur, fn)
  local n = floor(dur*RATE)
  local sd = love.sound.newSoundData(n, RATE, 16, 1)
  for i = 0, n-1 do
    local t = i/RATE
    sd:setSample(i, max(-1, min(1, fn(t, t/dur))))
  end
  return love.audio.newSource(sd, 'static')
end

local function noise(cut) -- ruido con paso bajo simple
  local y = 0
  return function(c) y = y + ((rnd()*2-1) - y)*(c or cut); return y end
end

-- Guitarra: acordes arpegiados en modo frigio, compuesta para el juego
local function guitarLoop()
  local step = 0.3
  local A2, G2, F2, E2 = 110.0, 98.0, 87.31, 82.41
  local E3, F3, G3, Gs3, A3, B3 = 164.81, 174.61, 196.0, 207.65, 220.0, 246.94
  local C4, D4, E4, F4 = 261.63, 293.66, 329.63, 349.23
  local bars = {
    {A2, A3, C4, E4, C4, A3, C4, E4},
    {G2, G3, B3, D4, B3, G3, B3, D4},
    {F2, F3, A3, C4, A3, F3, A3, C4},
    {E2, E3, Gs3, B3, E4, F4, E4, B3},
  }
  local total = floor(step*8*#bars*RATE)
  local buf = {}
  for i = 1, total do buf[i] = 0 end
  local pos = 0
  for _, bar in ipairs(bars) do
    for k, f in ipairs(bar) do
      local N = floor(RATE/f)
      local ks, prev = {}, 0
      for i = 1, N do prev = prev + ((rnd()*2-1) - prev)*0.55; ks[i] = prev end
      local len = floor((k == 1 and 1.8 or 1.1)*RATE)
      local vol = k == 1 and 0.55 or 0.34
      local idx = 1
      local start = floor(pos*step*RATE)
      for i = 0, len-1 do
        local nxt = idx % N + 1
        local v = ks[idx]
        ks[idx] = 0.4985*(v + ks[nxt])
        idx = nxt
        local j = (start+i) % total + 1 -- la cola da la vuelta: bucle sin costura
        buf[j] = buf[j] + v*vol*min(1, (len-i)/2000)
      end
      pos = pos + 1
    end
  end
  local sd = love.sound.newSoundData(total, RATE, 16, 1)
  for i = 1, total do sd:setSample(i-1, max(-1, min(1, buf[i]*0.8))) end
  local src = love.audio.newSource(sd, 'static')
  src:setLooping(true)
  return src
end

function S.init()
  if not (love.audio and love.sound) then return end
  local ok = pcall(function()
    local nz = noise(0.35)
    S.src.swish = make(0.16, function(t, u) return nz(0.2+u*0.5)*sin(pi*u)^2*0.9 end)
    local nd = noise(0.2)
    S.src.dash = make(0.24, function(t, u) return nd(0.08+u*0.4)*sin(pi*u)^1.5 end)
    local nj = noise(0.12)
    S.src.jump = make(0.1, function(t, u) return nj()*sin(pi*u)*0.8 end)
    local nl = noise(0.08)
    S.src.land = make(0.14, function(t, u) return nl()*exp(-t*28)*1.6 + sin(2*pi*70*t)*exp(-t*30)*0.5 end)
    local nh = noise(0.3)
    S.src.hit = make(0.2, function(t, u) return nh()*exp(-t*30)*1.2 + sin(2*pi*120*t)*exp(-t*22)*0.6 end)
    S.src.hurt = make(0.28, function(t, u)
      local f = 190 - 100*u
      return (sin(2*pi*f*t) + 0.4*sin(4*pi*f*t))*exp(-t*9)*0.6
    end)
    local nc = noise(0.8)
    S.src.clang = make(0.6, function(t, u)
      local v = sin(2*pi*1870*t) + 0.7*sin(2*pi*2710*t) + 0.5*sin(2*pi*3540*t) + 0.35*sin(2*pi*5210*t)
      return v*exp(-t*11)*0.3 + (t < 0.012 and nc()*0.8 or 0)
    end)
    S.src.coin = make(0.26, function(t, u)
      local f = t < 0.07 and 1568 or 2093
      return sin(2*pi*f*t)*exp(-(t < 0.07 and t or t-0.07)*14)*0.4
    end)
    S.src.check = make(0.7, function(t, u)
      local v = 0
      for i, f in ipairs{329.63, 440.0, 523.25, 659.25} do
        local t0 = (i-1)*0.09
        if t > t0 then v = v + sin(2*pi*f*(t-t0))*exp(-(t-t0)*6)*0.22 end
      end
      return v
    end)
    S.src.fanfare = make(1.4, function(t, u)
      local v = 0
      for i, f in ipairs{220.0, 329.63, 440.0, 554.37, 659.25} do
        local t0 = (i-1)*0.13
        if t > t0 then v = v + (sin(2*pi*f*(t-t0)) + 0.3*sin(4*pi*f*(t-t0)))*exp(-(t-t0)*3)*0.17 end
      end
      return v
    end)
    local nt = noise(0.02)
    S.src.thunder = make(2.2, function(t, u) return nt(0.015+0.05*exp(-t*3))*exp(-t*1.6)*7 + sin(2*pi*42*t)*exp(-t*2.5)*0.25 end)
    local ns = noise(0.5)
    S.src.splash = make(0.5, function(t, u) return ns(0.15+0.5*(1-u))*sin(pi*u)^0.6*exp(-t*4)*1.2 end)
    local nw = noise(0.05)
    S.src.wind = make(1.8, function(t, u) return nw(0.03+0.06*sin(pi*u))*sin(pi*u)^1.5*2.2 end)
    S.music = guitarLoop()
    S.music:setVolume(0.32)
  end)
  S.on = ok
end

function S.play(name, vol, pitch)
  if not S.on or S.muted then return end
  local s = S.src[name]
  if not s then return end
  local c = s:clone()
  c:setVolume(vol or 1); c:setPitch(pitch or 1)
  c:play()
end

function S.setMusic(playing)
  if not S.on or not S.music then return end
  if playing and not S.muted then
    if not S.music:isPlaying() then S.music:play() end
  else
    S.music:pause()
  end
end

function S.toggleMute()
  S.muted = not S.muted
  if S.muted and S.music then S.music:pause() end
end

return S
