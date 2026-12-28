-- Capítulo 9: La sierra (guion y dibujo propio en cap9.lua). El Guadarrama en noviembre, en plena ventisca.
-- Recorrido: el puerto (0..1500) -> las peñas, con hielo, viento y dos sogas (1660..4250) -> el campamento de los falsos
-- frailes (4250..6840) -> el alud, que baja detrás (6840..11160) -> la hondonada: Santa Brígida (11160..14000) -> la chimenea
-- de roca y el tronco sobre el barranco (14000..15500) -> la subida al monasterio, que es nivel4.lua entero corrido a la
-- derecha (D). nivel4.lua no se toca: aquí se carga, se mueve y se le quita la pared del principio.
local D = 15500
local L = {}
L.theme = 'sierra'
L.story = 'cap9'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 10: San Blas de la Nieve'
L.D = D
L.width = D + 5300
L.killY = 1050
L.camMaxY = 160              -- cap9.lua lo baja en la hondonada
L.camMinY = -2000
L.camFeet = 470
L.waveDrop = 420

local function rock(x, y, w, name, o)
  local s = {x=x, y=y, w=w, h=1500, kind='rock', name=name}
  for k, v in pairs(o or {}) do s[k] = v end
  return s
end
L.solids = {
  {x=-300, y=-2600, w=300, h=4000, kind='rock'},
  -- 1. el puerto
  rock(0, 560, 1500, 's0'),
  -- 2. las peñas: ice = hielo, los pies resbalan
  rock(1660, 480, 540, 's1'),
  rock(2350, 400, 330, 's2', {ice=true}),
  rock(2830, 320, 720, 's3'),
  -- 3. el campamento, una sola losa larga con dos pasos cerrados
  rock(4250, 260, 3350, 's4'),
  {x=4560, y=10, w=190, h=50, kind='rock', name='cornisa'},
  {x=5120, y=-400, w=160, h=540, kind='arch'},
  {x=5180, y=140, w=40, h=120, kind='gate', zone='c1', name='g_c1', wave={{x=4700, y=260, kind='guard'}, {x=4950, y=260, kind='guard'}}},
  {x=6560, y=-400, w=160, h=540, kind='arch'},
  {x=6620, y=140, w=40, h=120, kind='gate', zone='c2', name='g_c2',
    wave={{x=5900, y=260, kind='monk'}, {x=6300, y=260, kind='guard'}},
    wave2={{x=5800, y=260, kind='monk'}, {x=6100, y=260, kind='archer'}, {x=6350, y=260, kind='monk'}}},
  -- 4. el alud: ladera abajo, a la carrera
  rock(7750, 330, 620, 'a1'),
  rock(8520, 400, 460, 'a2'),
  {x=8740, y=342, w=70, h=60, kind='rock', name='canto1', suelo=true},
  rock(9130, 470, 720, 'a3', {ice=true}),
  rock(10000, 540, 480, 'a4'),
  {x=10220, y=482, w=70, h=60, kind='rock', name='canto2', suelo=true},
  rock(10620, 610, 540, 'a5'),
  {x=11160, y=610, w=560, h=26, kind='none', name='puente'},         -- nieve sin suelo: se hunde (cap9.lua)
  -- 5. la hondonada
  rock(11160, 1160, 3040, 'h'),
  {x=13640, y=560, w=90, h=600, kind='none', name='nevero'},           -- la nieve cierra el paso mientras dura el recuerdo
  {x=13900, y=640, w=80, h=400, kind='rock', name='aguja'},            -- chimenea: se trepa entre ella y el farallón
  -- 6. arriba otra vez: el tronco sobre el barranco
  rock(14200, 560, 560, 'u1'),
  {x=14760, y=560, w=760, h=16, kind='none', beam=true, name='tronco'},
}

L.wind = {period=6.5, dur=2.4, speed=190, dir=-1, zones={{1500, 4250}, {14760, 15500}}}
L.bars = {{x=3760, y=140}, {x=4020, y=140}}
L.maromas = {{a={3500, -150}, b={4290, -150}, bars={1, 2}}}

L.back = {
  {kind='crag', x=3345, top=-215, w=230, h=800, seed=5},
  {kind='crag', x=4215, top=-215, w=230, h=900, seed=9}, {kind='crag', x=4520, top=-190, w=290, h=480, seed=31},   -- sujetan las maromas y la repisa del nombre
  {kind='void', x=5120, top=140, w=160, h=120},
  {kind='void', x=6560, top=140, w=160, h=120},
  {kind='void', x=13900, top=1040, w=80, h=120},
  {kind='crag', x=12010, top=700, w=300, h=490, seed=21}, {kind='crag', x=12930, top=640, w=330, h=550, seed=24},
}
L.props = {
  {kind='pine', x=70, y=560, back=true, h=300}, {kind='pine', x=640, y=560, back=true, h=260}, {kind='cross', x=860, y=560},
  {kind='pine', x=1420, y=560, back=true, h=230}, {kind='pine', x=1720, y=480, back=true, h=240}, {kind='pine', x=2140, y=480, back=true, h=200},
  {kind='pine', x=3450, y=320, back=true, h=230}, {kind='pine', x=4320, y=260, back=true, h=250}, {kind='pine', x=5000, y=260, back=true, h=210},
  {kind='pine', x=5500, y=260, back=true, h=280}, {kind='pine', x=5760, y=260, back=true, h=230}, {kind='pine', x=6440, y=260, back=true, h=250},
  {kind='cross', x=6900, y=260}, {kind='pine', x=7300, y=260, back=true, h=260}, {kind='pine', x=7520, y=260, back=true, h=300},
  {kind='pine', x=8240, y=330, back=true, h=230}, {kind='pine', x=9200, y=470, back=true, h=240}, {kind='pine', x=9700, y=470, back=true, h=280},
  {kind='pine', x=10400, y=540, back=true, h=220}, {kind='pine', x=10800, y=610, back=true, h=260},
  {kind='pine', x=11500, y=1160, back=true, h=240}, {kind='cross', x=12620, y=1160}, {kind='pine', x=13420, y=1160, back=true, h=260},
  {kind='pine', x=14300, y=560, back=true, h=250},
}

-- hogueras apagadas: se encienden de un tajo (son palancas con candle=true, que dibuja cap9.lua)
L.levers = {}
for i, f in ipairs{{1160, 560}, {3080, 320}, {5420, 260}, {7060, 260}, {14420, 560}} do
  L.levers[i] = {id='c9_f'..i, x=f[1], y=f[2]-40, gy=f[2], candle=true, fire=true}
end

L.start = {x=250, y=560}
L.checkpoints = {
  {x=250,   y=560},
  {x=2960,  y=320},
  {x=4400,  y=260},
  {x=5340,  y=260},
  {x=6980,  y=260},
  {x=11900, y=1160, near=60},
  {x=14300, y=560, near=60},
}
L.enemies = {
  {x=1960, y=480, kind='guard'},
  {x=3260, y=320, kind='guard'}, {x=3480, y=320, kind='archer'},
  {x=4650, y=260, kind='guard', zone='c1'}, {x=4900, y=260, kind='halberd', zone='c1'},
  {x=5900, y=260, kind='monk', zone='c2'}, {x=6200, y=260, kind='monk', zone='c2'}, {x=6440, y=260, kind='archer', zone='c2'},
  {x=14640, y=560, kind='archer'},
}
L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(560, 520, 4, 60); row(1570, 440, 1, 0); row(1780, 440, 4, 70); row(2270, 360, 1, 0); row(2420, 360, 4, 60); row(2750, 280, 1, 0); row(2900, 280, 3, 60)
row(3700, 260, 2, 60); row(3990, 260, 2, 60); row(4590, -30, 3, 60); row(5560, 220, 5, 80)
row(7200, 220, 5, 80); row(7840, 290, 5, 90); row(8580, 360, 2, 60); row(8860, 360, 2, 60); row(9200, 430, 7, 90); row(10060, 500, 2, 60); row(10340, 500, 2, 60); row(10700, 570, 5, 80)
row(11700, 1120, 4, 70); row(14090, 1040, 5, 0, -90); row(14840, 520, 7, 100)

L.hints = {
  {x=2510,  y=300, txt='Hielo: arranca y frena antes de tiempo'},
  {x=3560,  y=160, txt='Dos sogas sobre el barranco. No saltes con el viento en contra'},
  {x=14080, y=1000, txt='De pared en pared, chimenea arriba'},
  {x=14700, y=440, txt='El tronco se cruza despacio. Si arrecia el viento, espera'},
}

-- 7. la subida al monasterio: nivel4.lua, corrido a la derecha
package.loaded.nivel4 = nil
local B = require 'nivel4'
package.loaded.nivel4 = nil
local function put(dst, src, skip)
  for i, v in ipairs(src) do
    if not (skip and skip(v, i)) then v.x = v.x + D; dst[#dst+1] = v end
  end
end
put(L.solids, B.solids, function(s) return s.x < 0 end)
put(L.back, B.back); put(L.props, B.props); put(L.enemies, B.enemies); put(L.coins, B.coins)
put(L.checkpoints, B.checkpoints)
put(L.hints, B.hints, function(h, i) return i == 1 end)
for _, z in ipairs(B.wind.zones) do L.wind.zones[#L.wind.zones+1] = {z[1] + D, z[2] + D} end
L.door = {x=B.door.x + D, y=B.door.y}
return L
