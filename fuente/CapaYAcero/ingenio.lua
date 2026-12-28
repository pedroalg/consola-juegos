-- Capítulo 11: El Ingenio (guion y dibujo propio en cap11.lua). BORRADOR con las piezas que ya había.
-- Recorrido: el canal y sus ruedas (0..2800) -> la sala de laminado (3060..5500) -> el túnel de la compuerta (5560..8000) ->
-- la fundición, sobre el metal (8000..10860, suelo 330) -> la cámara de los libros y el duelo con Nuño (10900..12900) ->
-- la huida del fuego (12980..15900) -> la orilla (15900..17300).
local L = {}
L.theme = 'ingenio'
L.story = 'cap11'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 12: La cuenta de don Fadrique'
L.bossName = 'NUÑO SALCEDO'
L.width = 17300
L.killY = 1100
L.camMaxY = 250
L.camMinY = -700
L.waveDrop = 260
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x+20, feet-120, 40, 120, 'gate'; return t end
local function wall(x, y0, y1) return {x=x, y=y0, w=80, h=y1-y0, kind='pwall'} end
local function led(x, y, w, name) return {x=x, y=y, w=w, h=16, kind='plank', oneway=true, name=name} end

L.solids = {
  {x=-300, y=-900, w=300, h=2600, kind='tower'},
  -- 1. el canal: si caes al agua, la corriente te devuelve a la orilla
  {x=0, y=520, w=1060, h=900, kind='floor', name='a'},
  {x=1060, y=620, w=46, h=800, kind='floor', name='a2'}, {x=1106, y=720, w=454, h=700, kind='floor', name='bed1'},
  {x=1560, y=520, w=340, h=900, kind='floor', name='b'},
  {x=1900, y=620, w=46, h=800, kind='floor', name='b2'}, {x=1946, y=720, w=854, h=700, kind='floor', name='bed2'},
  {x=2800, y=220, w=260, h=1200, kind='tower', name='c'},
  -- 2. la sala de laminado
  {x=3060, y=520, w=2840, h=900, kind='floor', name='d'},
  led(3060, 370, 150, 'd0'),
  {x=3060, y=-760, w=4940, h=640, kind='ceil'},
  led(4960, 370, 170, 'n1a'), led(5180, 230, 190, 'n1b'),
  wall(5500, -1000, 400), gate(5500, 520, {zone='la', name='g_la',
    wave={{x=4900, y=520, minX=4700, kind='guard'}, {x=4800, y=520, minX=4700, kind='halberd'}, {x=5430, y=520, minX=4700, kind='guard'}}}),
  -- 3. el túnel de la compuerta
  {x=5900, y=600, w=50, h=820, kind='floor', name='d2'}, {x=5950, y=680, w=1400, h=740, kind='floor', name='bed3'},
  {x=6420, y=620, w=60, h=60, kind='floor', name='blq'},
  {x=7350, y=600, w=150, h=820, kind='floor', name='e'}, {x=7500, y=660, w=44, h=760, kind='floor'}, {x=7544, y=720, w=456, h=700, kind='floor', name='bed4'},
  -- 4. la fundición
  {x=8000, y=330, w=560, h=1100, kind='floor', name='g'},
  {x=8000, y=-950, w=2900, h=640, kind='ceil'},
  {x=8630, y=330, w=130, h=16, kind='plank', oneway=true, name='m1', ladle=true, move={dx=230, dy=0, T=4.6}},
  {x=9060, y=330, w=130, h=1100, kind='tower', name='pi'},
  {x=9260, y=330, w=130, h=16, kind='plank', oneway=true, name='m2', ladle=true, move={dx=230, dy=0, T=4.2}},
  {x=9690, y=250, w=110, h=16, kind='plank', oneway=true, name='m3', ladle=true, move={dx=0, dy=130, T=3.6}},
  {x=9900, y=330, w=3800, h=1100, kind='floor', name='h'},
  led(10260, 180, 180, 'n2a'), led(10500, 40, 190, 'n2b'),
  wall(10860, -1200, 210), gate(10860, 330, {zone='fu', name='g_fu',
    wave={{x=10160, y=330, minX=10010, kind='guard'}, {x=10480, y=330, minX=10010, kind='halberd'}, {x=10740, y=330, minX=10010, kind='guard'}}, wave2={{x=10160, y=330, minX=10010, kind='halberd'}, {x=10480, y=330, minX=10010, kind='guard'}, {x=10760, y=330, minX=10010, kind='archer'}}}),
  -- 5. la cámara de los libros
  {x=10900, y=-950, w=5000, h=640, kind='ceil'},
  wall(12900, -1200, 210), gate(12900, 330, {lever='c11_recibos', name='g_li'}),
  -- 6. la huida
  {x=13860, y=330, w=640, h=1100, kind='floor', name='j'},
  {x=14590, y=330, w=130, h=18, kind='crumble', crumble=true, oneway=true, name='k1'}, {x=14800, y=290, w=130, h=18, kind='crumble', crumble=true, oneway=true, name='k2'}, {x=15010, y=330, w=130, h=18, kind='crumble', crumble=true, oneway=true, name='k3'},
  {x=15220, y=330, w=680, h=1100, kind='floor', name='k'},
  -- 7. la orilla
  {x=15900, y=520, w=1500, h=900, kind='floor', name='l'},
  {x=17300, y=-900, w=300, h=2600, kind='tower'},
}
-- ruedas de palas. Giran en el sentido de las agujas: por la izquierda suben y por la derecha bajan
L.wheels = {
  {cx=1310, cy=520, R=150, T=8.5, n=5, from='a', to='b'},
  {cx=2160, cy=500, R=170, T=9.5, n=6, on='s1', from='b', to=3},
  {cx=2570, cy=330, R=170, T=9.5, n=6, on='s1', ph=0.08, to='c'},
  {cx=7760, cy=470, R=175, T=9, n=6, off='s2', from='e', to='g'},
}
for i, w in ipairs(L.wheels) do
  w.p = {}
  for k = 0, w.n-1 do
    local s = {x=w.cx, y=w.cy, w=104, h=14, kind='plank', oneway=true, wheel=i, name='w'..i..k, move={R=w.R, cx=w.cx, cy=w.cy, T=w.T, ph=k/w.n + (w.ph or 0), on=w.on, off=w.off}}
    w.p[#w.p+1] = s; L.solids[#L.solids+1] = s
  end
end
L.back = {}
-- s1 abre el agua de las dos ruedas grandes; s2 la corta unos segundos (cap11.lua)
L.levers = {{id='s1', x=1730, y=470, candle=true}, {id='s2', x=5830, y=470, candle=true}}
L.flows = {
  {x0=1110, x1=1560, y0=600, y1=720, v=-330},
  {x0=1950, x1=2800, y0=600, y1=720, v=-330},
  {x0=5950, x1=7345, y0=520, y1=680, v=-760, strong=true, id='s2'},
}
L.traps = {
  {kind='hammer', x=3620, y=180, w=110, drop=340, T=2.6}, {kind='hammer', x=4000, y=180, w=110, drop=340, T=2.4, ph=0.5},
  {kind='hammer', x=4380, y=180, w=110, drop=340, T=2.2, ph=0.2}, {kind='hammer', x=4760, y=180, w=110, drop=340, T=2, ph=0.65},
}
L.props = {
  {kind='pine', x=300, y=520, back=true, h=230},
  {kind='torch', x=5640, y=330}, {kind='torch', x=6500, y=420}, {kind='torch', x=7100, y=420}, {kind='torch', x=7420, y=380},
  {kind='brazier', x=10760, y=330}, {kind='candelabra', x=11250, y=330}, {kind='candelabra', x=11950, y=330}, {kind='candelabra', x=12650, y=330},
  {kind='pine', x=16250, y=520, back=true, h=250}, {kind='pine', x=17050, y=520, back=true, h=220},
}
L.start = {x=180, y=520}
L.checkpoints = {
  {x=180, y=520}, {x=1620, y=520}, {x=2930, y=220, near=60}, {x=3300, y=520, near=60}, {x=5700, y=520}, {x=7400, y=600, near=60}, {x=8100, y=330, near=60},
  {x=9970, y=330, near=60}, {x=11020, y=330, near=60}, {x=13180, y=330, near=60}, {x=16000, y=520, near=60},
}
L.enemies = {
  {x=900, y=520, kind='guard'},
  {x=2990, y=520, kind='guard', still=true}, {x=3820, y=520, kind='guard'}, {x=4200, y=520, kind='halberd'}, {x=4580, y=520, kind='guard'}, {x=5150, y=520, kind='guard', zone='la'}, {x=5380, y=520, kind='archer', zone='la'},
  {x=6950, y=680, kind='guard', minX=6700, maxX=7200},
  {x=8420, y=330, kind='halberd'}, {x=10250, y=330, kind='guard', zone='fu'}, {x=10550, y=330, kind='guard', zone='fu'}, {x=10760, y=330, kind='archer', zone='fu'},
  {x=12000, y=330, kind='elite', sub='nuno', skin='nuno', hp=14, gmax=6, sc=1.04, nokill=true, minX=11150, maxX=12780},
}
table.remove(L.enemies, 2)
L.door = {x=17250, y=3000}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(400, 480, 4, 70); row(1240, 320, 3, 70); row(2090, 280, 3, 70); row(2500, 110, 3, 70); row(3400, 480, 2, 60); row(3790, 480, 2, 60); row(4170, 480, 2, 60); row(4550, 480, 2, 60)
row(5010, 330, 2, 60); row(5230, 190, 2, 60); row(6060, 640, 4, 60); row(6700, 640, 5, 70); row(7690, 240, 3, 70); row(8200, 290, 3, 70); row(8700, 250, 4, 70); row(9320, 250, 4, 70)
row(10000, 290, 4, 60); row(10300, 140, 2, 60); row(10550, 0, 2, 60); row(11400, 290, 5, 70); row(13400, 290, 3, 60); row(13960, 290, 5, 70); row(14650, 250, 1, 0); row(14860, 210, 1, 0); row(15070, 250, 1, 0); row(15400, 290, 4, 70); row(16100, 480, 4, 60)

L.hints = {
  {x=960, y=420, txt='Sube a una pala por la izquierda: la rueda te lleva al otro lado'},
  {x=3420, y=420, txt='Los mazos caen a compás: pasa en cuanto suban'},
  {x=8150, y=250, txt='El metal cae en chorros. Espera a que se corten'},
}
return L
