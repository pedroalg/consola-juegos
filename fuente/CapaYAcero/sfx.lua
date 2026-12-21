-- Sonido generado por código: efectos, y la música y el ambiente de cada acto (musica.lua).
local M = require 'musica'
local S = {on=false, src={}, muted=false, songs={}, ambs={}}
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
    S.src.step = make(0.05, function(t, u) return nl(0.25)*exp(-t*70)*1.2 end)
    S.src.thud = make(0.3, function(t, u) return nl(0.06)*exp(-t*14)*2.2 + sin(2*pi*(60+40*exp(-t*20))*t)*exp(-t*12)*0.6 end)
    local ng = noise(0.3)
    S.src.gate = make(0.9, function(t, u)
      return (ng(0.2)*0.5 + sin(2*pi*(70+60*u)*t)*0.3 + sin(2*pi*(141+120*u)*t)*0.15)*sin(pi*u)^0.5*0.7 + (u > 0.9 and sin(2*pi*90*t)*0.5 or 0)
    end)
    S.src.lever = make(0.25, function(t, u) return nl(0.3)*exp(-t*30)*1.4 + sin(2*pi*220*t)*exp(-t*30)*0.3 + (t > 0.12 and sin(2*pi*130*t)*exp(-(t-0.12)*40)*0.6 or 0) end)
    S.src.twang = make(0.25, function(t, u) return sin(2*pi*(320-180*u)*t)*exp(-t*16)*0.6 + nh()*exp(-t*60)*0.5 end)
    S.src.block = make(0.2, function(t, u) return (sin(2*pi*640*t) + 0.6*sin(2*pi*985*t))*exp(-t*26)*0.3 + nh()*exp(-t*50)*0.5 end)
    S.src.crumble = make(0.5, function(t, u) return nl(0.12)*sin(pi*u)^0.4*exp(-t*3)*1.6 end)
    S.src.rope = make(0.5, function(t, u) return nj(0.3+0.4*u)*sin(pi*u)*0.9 end)
    S.src.bell = make(2.2, function(t, u)
      return (sin(2*pi*392*t)*exp(-t*1.6) + 0.6*sin(2*pi*392*2.76*t)*exp(-t*2.4) + 0.3*sin(2*pi*392*5.4*t)*exp(-t*4))*0.3
    end)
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

-- música y ambiente del acto: se componen la primera vez y se guardan
function S.setScene(song, amb)
  if not S.on then return end
  pcall(function()
    if S.music then S.music:stop() end
    if S.amb then S.amb:stop() end
    S.music, S.amb = nil, nil
    if song and M.songs[song] then
      if not S.songs[song] then
        local src = love.audio.newSource(M.render(song), 'static')
        src:setLooping(true); src:setVolume(0.5)
        S.songs[song] = src
      end
      S.music = S.songs[song]
    end
    if amb and M.ambients[amb] then
      if not S.ambs[amb] then
        local src = love.audio.newSource(M.renderAmbient(amb), 'static')
        src:setLooping(true); src:setVolume(0.22)
        S.ambs[amb] = src
      end
      S.amb = S.ambs[amb]
    end
  end)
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
