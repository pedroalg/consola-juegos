-- Efectos con varias tomas, ambiente y música por nivel. La música baja al pausar y en los momentos de peligro cambia el filtro del mapa sonoro.
local M = {muted=false}
local fx, last, mus, amb, purr = {}, {}, nil, nil, nil
local VOL = {step=.5, rung=.7, tick=.8, bark=.75, jump=.8, caw=.8, thunder=.9}
local GAP = {step=.12, hit=.04, bark=.18, growl=.4, land=.08, squeak=.15, fish=0, clang=.08, caw=.25}
local t = 0
local function src(p, kind) local ok, s = pcall(love.audio.newSource, p, kind); if ok then return s end end
function M.load()
  if not love.audio then return end
  for _, f in ipairs(love.filesystem.getDirectoryItems('snd')) do
    local n, k = f:match('^([a-z]+)(%d*)%.ogg$')
    if n and k ~= '' then local s = src('snd/'..f, 'static'); if s then fx[n] = fx[n] or {}; fx[n][tonumber(k)] = s end end
  end
  if fx.purr then purr = fx.purr[1]:clone(); purr:setLooping(true); purr:setVolume(0) end
end
local alias = {boing='boing', grab='grab', die='die', stomp='stomp'}
function M.play(n, pan)
  if M.muted then return end
  n = alias[n] or n; local l = fx[n]; if not l then return end
  if last[n] and t-last[n] < (GAP[n] or .03) then return end
  last[n] = t
  if pan and math.abs(pan) > 1.4 then return end
  local i = n == 'fish' and math.min(#l, (M.combo or 0)+1) or math.random(#l)
  local s = l[i]:clone(); local v = (VOL[n] or 1)*(pan and math.max(.15, 1-math.abs(pan)*.55) or 1)
  s:setVolume(v); if n ~= 'fish' and n ~= 'cp' and n ~= 'win' and n ~= 'milk' then s:setPitch(.95+math.random()*.1) end
  if pan and s:getChannelCount() == 1 then s:setRelative(true); s:setPosition(math.max(-1, math.min(1, pan))*.8, 0, -.6) end
  s:play()
end
function M.boss(on, th) M.theme({music=on and 'jefe' or th.music, amb_s=th.amb_s}) end
function M.theme(th)
  if not love.audio then return end
  if M.mn ~= th.music then if mus then mus:stop() end; mus = src('snd/mus_'..th.music..'.ogg', 'stream'); M.mn = th.music; if mus then mus:setLooping(true); mus:setVolume(0); mus:play() end end
  if M.an ~= th.amb_s then if amb then amb:stop() end; amb = src('snd/amb_'..th.amb_s..'.ogg', 'stream'); M.an = th.amb_s; if amb then amb:setLooping(true); amb:setVolume(0); amb:play() end end
end
local mv, av, pv = 0, 0, 0
function M.update(dt, G)
  t = t+dt; M.combo = G.combo or 0
  local st = G.st; local k = M.muted and 0 or 1
  local tm = (st == 'play' or st == 'title' or st == 'clear' or st == 'win') and .5 or st == 'pause' and .16 or .22
  local rest = st == 'play' and G.pl and G.pl.an == 'sit'
  if rest then tm = .28 end
  mv = mv+(tm*k-mv)*math.min(1, dt*2.5); av = av+((st == 'pause' and .25 or .8)*k-av)*math.min(1, dt*2); pv = pv+((rest and .8 or 0)*k-pv)*math.min(1, dt*2)
  if mus then mus:setVolume(mv); if not mus:isPlaying() then mus:play() end end
  if amb then amb:setVolume(av); if not amb:isPlaying() then amb:play() end end
  if purr then purr:setVolume(pv); if pv > .02 and not purr:isPlaying() then purr:play() elseif pv <= .02 and purr:isPlaying() then purr:pause() end end
end
function M.mute() M.muted = not M.muted; if M.muted and love.audio then mv, av, pv = 0, 0, 0 end end
return M
