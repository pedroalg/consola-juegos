-- Efectos sintetizados, con las mismas notas que la versión HTML.
local defs = {jump={'sq',320,640,.1,.05}, pick={'tri',500,850,.08,.08}, throw={'saw',420,140,.14,.05}, drop={'tri',200,110,.08,.08},
  stomp={'sq',220,520,.1,.06}, hurt={'saw',320,80,.25,.07}, die={'sq',520,60,.6,.06}, fish={'sq',900,1500,.07,.04}, cp={'tri',500,1100,.3,.08},
  kill={'sq',700,180,.16,.06}, win={'tri',400,1300,.9,.09}, bark={'saw',190,120,.09,.05}}
local wave = {sq=function(p) return p < .5 and 1 or -1 end, saw=function(p) return 2*p-1 end, tri=function(p) return 4*math.abs(p-.5)-1 end}
local M, src = {muted=false}, {}
function M.load()
  if not love.audio then return end
  for n, d in pairs(defs) do
    local rate, len = 44100, math.floor(44100*d[4])
    local sd, ph = love.sound.newSoundData(len, rate, 16, 1), 0
    for i = 0, len-1 do
      local k = i/len
      ph = (ph+d[2]*(d[3]/d[2])^k/rate)%1
      sd:setSample(i, wave[d[1]](ph)*d[5]*4*(.001/d[5])^k)
    end
    src[n] = love.audio.newSource(sd)
  end
end
function M.play(n) if M.muted or not src[n] then return end local s = src[n]:clone(); s:play() end
return M
