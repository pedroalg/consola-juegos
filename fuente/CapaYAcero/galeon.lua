-- Capítulo 8: Tres meses tarde (el guion y el dibujo propio están en cap8.lua): el galeón «Buen Aire» en la bahía
-- de Cádiz. Las cubiertas son sólidos kind='none' con wood=true que pinta cap8.lua con la madera y las piezas del galeón.
-- El barco, por pisos: sollado/bodega (suelo 580), batería (300), cubierta (20) y la arboladura por encima.
-- Recorrido: la barca y el casco (0..1500) -> la batería, con los cañones sueltos (1500..5200) -> la bodega, que se inunda
-- (5200..7900) -> la cubierta, que arde (8700..12200) -> la cámara de popa (12200..13600) -> la toldilla y la arboladura:
-- duelo con Nuño en la verga (13600..16700).
local L = {}
L.theme = 'cadiz'
L.story = 'cap8'
L.soltura = true              -- movimientos de soltura.lua (2.60): sogas que cuelgan de las vergas sobre la cubierta, caer sobre la marinería, tirarla al agua
L.heavy = true
L.outro = 'Continuará en el capítulo 9: La sierra'
L.bossName = 'NUÑO SALCEDO, EL ALFÉREZ'
L.width = 17000
L.water = 640
L.killY = 720
L.camMaxY = 90
L.camMinY = -900
L.waveDrop = 150
local function deck(x, y, w, h, name) return {x=x, y=y, w=w, h=h or 30, kind='none', wood=true, name=name} end
local function step(x, y, w, name) return {x=x, y=y, w=w, h=16, kind='none', wood=true, oneway=true, name=name} end
local function bulk(x, y0, y1) return {x=x, y=y0, w=40, h=y1-y0, kind='none', wood=true} end
local function gate(x, y, t) t.x, t.y, t.w, t.h, t.kind = x, y-120, 40, 120, 'gate'; return t end

L.solids = {
  {x=-300, y=-1200, w=300, h=2400, kind='none'},
  -- 1. la barca y el casco: de la barca a las mesas de guarnición, y por la porta a la batería
  {x=60,   y=566, w=170, h=14, kind='boat', oneway=true, move={dx=0, dy=10, T=2.8}, name='barca'},
  {x=330,  y=540, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=10, T=3.1, ph=0.4}, name='bote'},
  step(560, 480, 170, 'c1'), step(800, 410, 170, 'c2'), step(1040, 350, 200, 'c3'), step(1300, 300, 200, 'c4'),
  -- el casco: costado de proa (por fuera no se entra más que por la porta)
  deck(1500, 330, 60, 500),
  deck(1500, -260, 60, 330),
  -- la batería: suelo 300, techo (la cubierta) a 50
  deck(1500, 300, 3700, 30, 'bat'),
  deck(1500, 20, 6700, 30, 'cub0'),                -- la cubierta sobre la batería y la bodega (no se pisa: mamparo en 8700)
  bulk(2900, 50, 180), gate(2900, 300, {zone='b1', name='g_b1', wave={{x=2300, y=300, kind='sailor'}, {x=2600, y=300, kind='guard'}}, wave2={{x=2200, y=300, kind='guard'}, {x=2500, y=300, kind='halberd'}}}),
  bulk(4300, 50, 180), gate(4300, 300, {zone='b2', name='g_b2', wave={{x=3700, y=300, kind='sailor'}, {x=4000, y=300, kind='halberd'}}, wave2={{x=3600, y=300, kind='guard'}, {x=3900, y=300, kind='sailor'}, {x=4150, y=300, kind='guard'}}}),
  -- la escotilla (5200..5420) baja a la bodega; el mamparo cierra la batería
  bulk(5420, 50, 300),
  deck(5420, 300, 1480, 30, 'bat2'),
  -- 2. la bodega: suelo 580. Los cajones de plata; al sonar la alarma entra el mar y hay que subir por la estiba
  deck(4900, 580, 3100, 200, 'bod'),
  bulk(4900, 330, 580),
  deck(5980, 500, 200, 80, 'k1'),
  bulk(6240, 330, 460), gate(6240, 580, {zone='bo', name='g_bo', wave={{x=5700, y=580, kind='sailor'}, {x=5900, y=580, kind='guard'}}, wave2={{x=5600, y=580, kind='guard'}, {x=5850, y=580, kind='halberd'}}}),
  deck(6900, 490, 260, 90, 'e1'), deck(7160, 400, 260, 180, 'e2'), deck(7420, 300, 280, 280, 'e3'),
  deck(7700, 300, 1000, 30, 'bat3'),
  bulk(8000, 330, 780),
  bulk(8100, 50, 180), gate(8100, 300, {zone='b3', name='g_b3', wave={{x=7800, y=300, kind='guard'}, {x=7950, y=300, kind='sailor'}}, wave2={{x=7750, y=300, kind='sailor'}, {x=7900, y=300, kind='guard'}}}),
  -- la subida a cubierta por la escotilla mayor (8200..8700)
  step(8260, 190, 170, 'h1'), step(8520, 90, 170, 'h2'),
  deck(8660, 50, 40, 250),
  -- 3. la cubierta: suelo 20. El mamparo del castillo cierra hacia proa
  deck(8700, 20, 7300, 760, 'cub'),
  deck(8160, -420, 40, 440),
  {x=9100, y=-110, w=150, h=14, kind='nest', oneway=true, name='n1'},
  {x=10700, y=-110, w=150, h=14, kind='nest', oneway=true, name='n2'},
  bulk(10000, -420, -100), gate(10000, 20, {zone='c1', name='g_c1', wave={{x=9300, y=20, kind='guard'}, {x=9700, y=20, kind='sailor'}}, wave2={{x=9200, y=20, kind='halberd'}, {x=9400, y=20, kind='guard'}, {x=9800, y=20, kind='sailor'}}}),
  bulk(12200, -420, -100), gate(12200, 20, {zone='cu', name='g_cu', wave={{x=11500, y=20, kind='sailor'}, {x=11800, y=20, kind='guard'}}, wave2={{x=11450, y=20, kind='halberd'}, {x=11700, y=20, kind='guard'}, {x=11950, y=20, kind='sailor'}}}),
  -- 4. la cámara de popa: techo a -230
  deck(12200, -260, 1440, 30, 'toldilla'),
  bulk(13600, -260, -100), gate(13600, 20, {lever='c8_recibo', name='g_cam'}),
  -- 5. la toldilla y la arboladura: obenques, cofa y la verga mayor, que vuela sobre el agua
  step(14000, -100, 170, 'o1'), step(14240, -210, 170, 'o2'), step(14480, -320, 170, 'o3'),
  {x=14760, y=-420, w=2000, h=24, kind='yard', name='verga'},
  {x=16560, y=560, w=170, h=14, kind='boat', oneway=true, name='barca2'},
  {x=17000, y=-1200, w=300, h=2400, kind='none'},
}

-- sogas que cuelgan de la verga baja de cada palo (y=-430) y del estay que va del uno al otro
L.bars = {{x=9400, y=-220}, {x=9700, y=-220}, {x=10540, y=-220}}
L.maromas = {{a={9454, -430}, b={10000, -418}, bars={2}}}

L.start = {x=140, y=566}
L.checkpoints = {
  {x=140,  y=566},
  {x=1700, y=300},
  {x=3020, y=300},
  {x=4420, y=300},
  {x=5560, y=580},
  {x=7900, y=300},
  {x=8900, y=20},
  {x=10300, y=20},
  {x=12340, y=20},
  {x=13760, y=20},
}
L.enemies = {
  {x=1380, y=300, kind='sailor', face=-1},
  -- la batería
  {x=2200, y=300, kind='sailor', zone='b1'}, {x=2650, y=300, kind='guard', zone='b1'},
  {x=3500, y=300, kind='guard', zone='b2'}, {x=3900, y=300, kind='sailor', zone='b2'}, {x=4150, y=300, kind='halberd', zone='b2'},
  {x=4800, y=300, kind='sailor'},
  -- la bodega
  {x=5800, y=580, kind='guard', zone='bo'}, {x=5450, y=580, kind='sailor', zone='bo'}, {x=6700, y=580, kind='sailor'},
  {x=7850, y=300, kind='sailor', zone='b3'}, {x=8000, y=300, kind='halberd', zone='b3'},
  -- la cubierta: mosqueteros en las cofas bajas
  {x=9200, y=20, kind='sailor', zone='c1'}, {x=9175, y=-110, kind='archer', tag='mosquetero', seeY=400}, {x=9850, y=20, kind='guard', zone='c1'},
  {x=10775, y=-110, kind='archer', tag='mosquetero', seeY=400}, {x=10500, y=20, kind='halberd'},
  {x=11400, y=20, kind='guard', zone='cu'}, {x=11750, y=20, kind='sailor', zone='cu'}, {x=12050, y=20, kind='halberd', zone='cu', tag='contramaestre'},
  -- la cámara
  {x=12600, y=20, kind='guard'}, {x=12800, y=20, kind='halberd'},
  {x=13800, y=20, kind='sailor'}, {x=13950, y=20, kind='guard'},
  -- Nuño, en la verga
  {x=16000, y=-420, kind='elite', sub='nuno', skin='nuno', hp=18, gmax=6, nokill=true, minX=14800, maxX=16700, tag='NUÑO'},
}
L.door = {x=16900, y=2000}        -- no hay puerta: el capítulo acaba en el agua

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(590, 440, 2, 60); row(830, 370, 2, 60); row(1080, 310, 2, 60); row(1700, 260, 4, 70); row(2400, 260, 4, 70); row(3100, 260, 4, 70)
row(3600, 260, 3, 70); row(4450, 260, 4, 70); row(5560, 540, 4, 70); row(6010, 460, 3, 60); row(6300, 540, 4, 70); row(5600, 260, 8, 150)
row(6940, 450, 2, 60); row(7200, 360, 2, 60); row(7460, 260, 2, 60); row(7800, 260, 4, 70); row(8270, 150, 2, 60)
row(8900, -20, 4, 70); row(9130, -150, 2, 60); row(10100, -20, 4, 70); row(10730, -150, 2, 60); row(11300, -20, 4, 70)
row(12400, -20, 4, 70); row(13100, -20, 4, 70); row(13750, -20, 3, 70); row(14030, -140, 2, 60); row(14270, -250, 2, 60); row(14510, -360, 2, 60)

L.hints = {
  {x=9060, y=-60, txt='Salta a las sogas que cuelgan de la verga: balancéate y suéltate con SALTO'},
}
return L
