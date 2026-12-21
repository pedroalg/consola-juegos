-- MÚSICA: pequeño secuenciador por código. Cada pieza es original y se escribe como texto:
-- una nota por paso ("A3", "F#4", "Bb2"), "-" alarga la anterior, "." es silencio, "x" un golpe
-- de percusión y "D3+A3" un acorde. Las barras "|" solo ordenan la vista.
local M = {}
local RATE = 22050
local sin, exp, pi, floor, max, min = math.sin, math.exp, math.pi, math.floor, math.max, math.min
local rnd = math.random
local SEMI = {C=0, D=2, E=4, F=5, G=7, A=9, B=11}

local function freq(tok)
  local n, acc, oct = tok:match('^([A-G])([#b]?)(%d)$')
  if not n then error('nota desconocida: '..tok) end
  local m = SEMI[n] + (acc == '#' and 1 or (acc == 'b' and -1 or 0)) + (tonumber(oct)+1)*12
  return 440*2^((m-69)/12)
end

local function parse(str)
  local out, i, last = {}, 0, {}
  for tok in str:gmatch('%S+') do
    if tok ~= '|' then
      if tok == '-' then for _, n in ipairs(last) do n.len = n.len+1 end
      elseif tok == '.' then last = {}
      elseif tok == 'x' then last = {{step=i, f=0, len=1}}; out[#out+1] = last[1]
      else
        last = {}
        for part in tok:gmatch('[^+]+') do local n = {step=i, f=freq(part), len=1}; last[#last+1] = n; out[#out+1] = n end
      end
      i = i+1
    end
  end
  return out, i
end

-- instrumentos: todos suman sobre el búfer dando la vuelta al final (bucle sin costura)
local I = {}
-- cuerda pulsada (Karplus-Strong) afinada con interpolación
function I.pluck(buf, total, start, f, dur, vol, o)
  local bright, damp = o.bright or 0.55, o.damp or 0.4985
  local N = max(2, floor(RATE/f - 0.5))
  local r = f/(RATE/(N+0.5))
  local ks, prev = {}, 0
  for i = 1, N do prev = prev + ((rnd()*2-1) - prev)*bright; ks[i] = prev end
  local idx = 1
  local function nxt() local nx = idx % N + 1; local v = ks[idx]; ks[idx] = damp*(v + ks[nx]); idx = nx; return v end
  local a, b, frac = nxt(), nxt(), 0
  local len = floor(max(dur, o.ring or 1.2)*RATE)
  for i = 0, len-1 do
    local v = a + (b-a)*frac
    frac = frac + r
    if frac >= 1 then frac = frac-1; a = b; b = nxt() end
    local j = (start+i) % total + 1
    buf[j] = buf[j] + v*vol*min(1, (len-i)/1500)
  end
end
-- flauta: seno con vibrato, algo de armónicos y soplo
function I.flute(buf, total, start, f, dur, vol, o)
  local len = floor((dur+0.06)*RATE)
  local att, rel, ph, w = 0.05*RATE, 0.12*RATE, 0, 2*pi*f/RATE
  for i = 0, len-1 do
    ph = ph + w*(1 + 0.0045*sin(2*pi*5.2*i/RATE)*min(1, i/RATE*3))
    local e = min(1, i/att, (len-i)/rel)
    local j = (start+i) % total + 1
    buf[j] = buf[j] + (sin(ph) + 0.28*sin(2*ph) + 0.08*sin(3*ph) + (rnd()-0.5)*0.06)*e*vol*0.6
  end
end
-- órgano: armónicos sostenidos con ataque lento
function I.organ(buf, total, start, f, dur, vol, o)
  local len = floor((dur+0.2)*RATE)
  local att, rel, w = 0.14*RATE, 0.3*RATE, 2*pi*f/RATE
  for i = 0, len-1 do
    local ph = w*i
    local e = min(1, i/att, (len-i)/rel)
    local j = (start+i) % total + 1
    buf[j] = buf[j] + (sin(ph) + 0.5*sin(2*ph) + 0.3*sin(3*ph) + 0.15*sin(4*ph))*e*vol*0.45
  end
end
function I.drum(buf, total, start, f, dur, vol, o)
  local len, ph = floor(0.5*RATE), 0
  for i = 0, len-1 do
    local t = i/RATE
    ph = ph + 2*pi*(58 + 90*exp(-t*18))/RATE
    local j = (start+i) % total + 1
    buf[j] = buf[j] + (sin(ph)*exp(-t*7) + (rnd()*2-1)*exp(-t*45)*0.35)*vol
  end
end
function I.clack(buf, total, start, f, dur, vol, o)
  local len, prev = floor(0.07*RATE), 0
  for i = 0, len-1 do
    local n = rnd()*2-1
    local j = (start+i) % total + 1
    buf[j] = buf[j] + (n-prev)*exp(-i/RATE*85)*vol*0.6
    prev = n
  end
end
function I.bell(buf, total, start, f, dur, vol, o)
  local len = floor(4.5*RATE)
  local w = 2*pi*f/RATE
  for i = 0, len-1 do
    local t = i/RATE
    local v = sin(w*i)*exp(-t*1.1) + 0.6*sin(w*2.76*i)*exp(-t*1.8) + 0.35*sin(w*5.4*i)*exp(-t*2.8) + 0.2*sin(w*8.93*i)*exp(-t*4)
    local j = (start+i) % total + 1
    buf[j] = buf[j] + v*vol*0.5*min(1, i/40)
  end
end

M.songs = {
  -- Acto I: guitarra en cadencia andaluza con punteo, tambor y palmas
  tejados = {step=0.3, tracks={
    {inst='pluck', vol=0.36, notes=[[A2 E3 A3 C4 E4 C4 A3 E3 | G2 D3 G3 B3 D4 B3 G3 D3 | F2 C3 F3 A3 C4 A3 F3 C3 | E2 B2 E3 G#3 B3 G#3 E3 B2 |
                                     A2 E3 A3 C4 E4 C4 A3 C4 | G2 D3 G3 B3 D4 B3 G3 B3 | F2 C3 F3 A3 C4 A3 F3 A3 | E2 B2 E3 G#3 B3 E4 F4 E4]]},
    {inst='pluck', vol=0.42, bright=0.9, ring=0.9, notes=[[E5 - - - C5 - A4 - | D5 - - - B4 - G4 - | C5 - - - A4 - F4 - | B4 - - - G#4 - E4 - |
                                     E5 - D5 C5 B4 - C5 A4 | B4 - A4 G4 D5 - B4 - | A4 - G4 F4 C5 - A4 - | G#4 - A4 B4 E5 - - -]]},
    {inst='drum', vol=0.2, notes=[[x . . . . . . . | x . . . . . . . | x . . . . . . . | x . . . x . . . | x . . . . . . . | x . . . . . . . | x . . . . . . . | x . . . x . x .]]},
    {inst='clack', vol=0.22, notes=[[. . x . . . x . | . . x . . . x . | . . x . . . x . | . . x . . . x x | . . x . . . x . | . . x . . . x . | . . x . . . x . | . . x . . x . .]]},
  }},
  -- Acto II: aire marinero en seis por ocho, flauta sobre guitarra
  arenal = {step=0.26, tracks={
    {inst='pluck', vol=0.36, notes=[[D3 A3 F#4 A3 D4 A3 | G2 D3 B3 D3 G3 D3 | D3 A3 F#4 A3 D4 A3 | A2 E3 C#4 E3 A3 E3 |
                                     B2 F#3 D4 F#3 B3 F#3 | G2 D3 B3 D3 G3 D3 | A2 E3 C#4 E3 A3 E3 | D3 A3 F#4 A3 D4 A3]]},
    {inst='flute', vol=0.3, notes=[[F#5 - A5 F#5 - D5 | G5 - B5 G5 - D5 | A5 - F#5 D5 - F#5 | E5 - - C#5 - E5 |
                                    D5 - F#5 B5 - F#5 | G5 - B5 D6 - B5 | A5 - C#6 E5 - A5 | D5 - - - - -]]},
    {inst='drum', vol=0.2, notes=[[x . . . . . | x . . . . . | x . . . . . | x . . . . . | x . . . . . | x . . . . . | x . . . . . | x . . x . .]]},
    {inst='clack', vol=0.2, notes=[[. . . x . x | . . . x . x | . . . x . x | . . . x . x | . . . x . x | . . . x . x | . . . x . x | . . . . x x]]},
  }},
  -- Acto III: danza cortesana lenta, clave, flauta y un fondo de órgano
  alcazar = {step=0.34, tracks={
    {inst='pluck', vol=0.32, bright=1, damp=0.4975, ring=0.9, notes=[[D3 A3 D4 F4 A4 F4 | A2 E3 A3 C#4 E4 C#4 | D3 A3 D4 F4 A4 F4 | C3 G3 C4 E4 G4 E4 |
                                     F2 C3 F3 A3 C4 A3 | G2 D3 G3 Bb3 D4 Bb3 | A2 E3 A3 C#4 E4 C#4 | D3 A3 D4 F4 D4 A3]]},
    {inst='flute', vol=0.3, notes=[[A4 - - D5 - - | C#5 - - E5 - - | F5 - - E5 D5 - | E5 - - - C5 - |
                                    A4 - - C5 - - | Bb4 - - D5 - - | C#5 - E5 - A4 - | D5 - - - - -]]},
    {inst='organ', vol=0.1, notes=[[D3+A3 - - - - - | A2+E3 - - - - - | D3+A3 - - - - - | C3+G3 - - - - - |
                                    F3+C4 - - - - - | G3+D4 - - - - - | A2+E3 - - - - - | D3+A3 - - - - -]]},
  }},
  -- Acto IV: canto llano sobre un bordón de órgano, campana y un tambor lejano
  monasterio = {step=0.52, tracks={
    {inst='organ', vol=0.15, notes=[[D2+A2 - - - | - - - - | - - - - | - - - - | D2+A2 - - - | - - - - | - - - - | - - - -]]},
    {inst='organ', vol=0.26, notes=[[D4 - F4 E4 | D4 - C4 - | D4 E4 F4 G4 | A4 - - - | A4 - G4 F4 | E4 - D4 - | F4 E4 D4 C4 | D4 - - -]]},
    {inst='pluck', vol=0.3, ring=1.8, notes=[[D3 . A3 . | . . D3 . | D3 . A3 . | . . . . | F3 . C4 . | . . A3 . | Bb2 . F3 . | D3 . . .]]},
    {inst='bell', vol=0.22, notes=[[D4 . . . | . . . . | . . . . | . . . . | A3 . . . | . . . . | . . . . | . . . .]]},
    {inst='drum', vol=0.22, notes=[[x . . . | . . . . | x . . . | . . . . | x . . . | . . . . | x . . . | . . x .]]},
  }},
}

-- ambientes en bucle: ruido filtrado con vaivén lento
M.ambients = {
  waves = function(t, u, n) return n(0.05 + 0.05*sin(2*pi*u*2))*(0.45 + 0.55*sin(pi*((u*3) % 1))^2)*1.6 end,
  wind  = function(t, u, n) return n(0.025 + 0.03*(0.5+0.5*sin(2*pi*u*2)))*(0.6 + 0.4*sin(2*pi*u*3 + 1))*2.2 end,
}

function M.render(name)
  local song = M.songs[name]
  local stepN = floor(song.step*RATE)
  local steps
  local parsed = {}
  for i, tr in ipairs(song.tracks) do
    local notes, n = parse(tr.notes)
    if steps and n ~= steps then error(name..': la pista '..i..' tiene '..n..' pasos y no '..steps) end
    steps = n
    parsed[i] = notes
  end
  local total = steps*stepN
  local buf = {}
  for i = 1, total do buf[i] = 0 end
  for i, tr in ipairs(song.tracks) do
    local fn = I[tr.inst]
    for _, n in ipairs(parsed[i]) do fn(buf, total, n.step*stepN, n.f, n.len*song.step, tr.vol, tr) end
  end
  local peak = 0
  for i = 1, total do local a = buf[i]; if a < 0 then a = -a end; if a > peak then peak = a end end
  local g = 0.85/max(peak, 0.001)
  local sd = love.sound.newSoundData(total, RATE, 16, 1)
  for i = 1, total do sd:setSample(i-1, buf[i]*g) end
  return sd
end

function M.renderAmbient(name)
  local fn = M.ambients[name]
  local dur = 6
  local total = floor(dur*RATE)
  local y = 0
  local function nz(c) y = y + ((rnd()*2-1) - y)*c; return y end
  local buf = {}
  for i = 1, total do buf[i] = fn((i-1)/RATE, (i-1)/total, nz) end
  local xf = floor(0.6*RATE) -- funde el final con el principio para que el bucle no se note
  local sd = love.sound.newSoundData(total-xf, RATE, 16, 1)
  for i = 1, total-xf do
    local v = buf[i]
    if i <= xf then local k = i/xf; v = v*k + buf[total-xf+i]*(1-k) end
    sd:setSample(i-1, max(-1, min(1, v)))
  end
  return sd
end

return M
