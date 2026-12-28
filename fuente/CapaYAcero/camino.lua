-- Capítulo 5: El camino real (el guion y el dibujo propio están en cap5.lua). Tema 'camino'; suelos de kit_toledo.lua.
-- Recorrido: el camino y el primer bandolero (-4400..-700) -> los carros de los arrieros, en marcha bajo las ramas (-100..5500) ->
-- la emboscada y el encinar (5500..6700) -> la cuesta de las ruedas (6700..8300) -> el puente cortado (9300..11200) ->
-- la venta de noche (11200..16200) -> la Serrana (16200..17800).
local L = {}
L.theme = 'camino'
L.kit = 'to'                   -- suelos de kit_toledo.lua; carros, peñas y tablas (kind='none') los pinta cap5.lua
L.story = 'cap5'
L.soltura = true              -- movimientos de soltura.lua (2.59): ramas de encina para subir a las peñas, toldo de la venta, caer sobre los bandoleros
L.heavy = true
L.outro = 'Continuará en el capítulo 6: El Arenal'
L.bossName = 'LA SERRANA'
L.width = 18000
L.camMinX = -4400
L.killY = 1250
local D = 1500
local BA = 'bandolero'
local function ba(x, y, zone, t) t = t or {gmax=2}; t.x, t.y, t.kind, t.sub, t.zone = x, y, 'guard', BA, zone; return t end

-- las sogas del barranco: saltando cerca, la soga se engancha sola
L.hooks = { {x=9540, y=280}, {x=10170, y=280}, {x=10800, y=280} }
for _, h in ipairs(L.hooks) do h.len = 270 end

L.solids = {
  {x=-4700, y=-400, w=300, h=D+400, kind='rock'},
  -- 1. el camino: el primer bandolero y la primera partida
  {x=-4400, y=720, w=10000, h=D, kind='roof', wall='stone', ivy=false, ground='road', name='camino'},
  {x=-2670, y=60, w=160, h=540, kind='none', oak=true},
  {x=-2600, y=600, w=40, h=120, kind='gate', trunk=true, zone='c0', name='g_c0', wave={ba(-3100, 720), ba(-2900, 720)}},
  {x=-1760, y=470, w=150, h=26, kind='none', oneway=true, ledge=true, name='pena1'},                     -- primer nombre
  {x=-1070, y=60, w=160, h=540, kind='none', oak=true},
  {x=-1000, y=600, w=40, h=120, kind='gate', trunk=true, zone='c1', name='g_c1', wave={ba(-1500, 720), ba(-1300, 720)}},
  -- 2. los carros de los arrieros: cap5.lua los mueve (bx) cuando te subes
  {x=-100, y=600, w=340, h=20, kind='none', oneway=true, move={dx=0, dy=0, T=1}, name='car1'},
  {x=300,  y=600, w=340, h=20, kind='none', oneway=true, move={dx=0, dy=0, T=1}, name='car2'},
  {x=700,  y=600, w=340, h=20, kind='none', oneway=true, move={dx=0, dy=0, T=1}, name='car3'},
  -- 3. la emboscada: el tronco cruzado en el camino (se abre al acabar con la partida) y dos peñas con tiradores
  {x=4760, y=430, w=130, h=26, kind='none', oneway=true, ledge=true},
  {x=5200, y=430, w=130, h=26, kind='none', oneway=true, ledge=true},
  {x=5430, y=60, w=160, h=540, kind='none', oak=true},
  {x=5500, y=600, w=40, h=120, kind='gate', trunk=true, zone='em', name='g_em', wave={ba(5150, 720), ba(5350, 720)}},
  -- 4. el encinar y la cuesta de las ruedas
  {x=5600, y=720, w=3700, h=D, kind='roof', wall='stone', ivy=false, ground='road', name='encinar'},
  {x=6100, y=430, w=130, h=26, kind='none', oneway=true, ledge=true},
  {x=6530, y=60, w=160, h=540, kind='none', oak=true},
  {x=6600, y=600, w=40, h=120, kind='gate', trunk=true, zone='e1', name='g_e1', wave={ba(6250, 720), ba(6450, 720)}},
  {x=7630, y=60, w=160, h=540, kind='none', oak=true},
  {x=7700, y=600, w=40, h=120, kind='gate', trunk=true, zone='e15', name='g_e15', wave={ba(7350, 720), ba(7550, 720)}},
  {x=8830, y=60, w=160, h=540, kind='none', oak=true},
  {x=8900, y=600, w=40, h=120, kind='gate', trunk=true, zone='e2', name='g_e2', wave={ba(8500, 720), ba(8700, 720)}},
  -- 5. el puente cortado: tres sogas y lo que queda de las tablas
  {x=9830, y=640, w=170, h=16, kind='none', oneway=true, crumble=true, name='tabla1'},
  {x=10400, y=640, w=170, h=16, kind='none', oneway=true, name='tabla2'},        -- tercer nombre, y un respiro
  -- 6. la otra orilla: la retaguardia de la escolta, y la venta
  {x=11200, y=720, w=6800, h=D, kind='roof', wall='stone', ivy=false, ground='yard', name='venta'},
  {x=12130, y=60, w=160, h=540, kind='arch'},
  {x=12200, y=600, w=40, h=120, kind='gate', zone='pu', name='g_pu', wave={{x=11800, y=720, kind='guard'}, {x=12000, y=720, kind='guard'}}},
  {x=12570, y=520, w=230, h=20, kind='none', oneway=true, name='carro_a'},        -- el patio de carros
  {x=13010, y=520, w=230, h=20, kind='none', oneway=true, name='carro_b'},
  {x=13090, y=400, w=130, h=26, kind='balcony', name='galeria'},                   -- cuarto nombre
  {x=13430, y=60, w=160, h=540, kind='arch'},
  {x=13500, y=600, w=40, h=120, kind='gate', zone='v1', name='g_v1', wave={ba(13150, 720), ba(13350, 720)}},
  {x=14330, y=60, w=160, h=540, kind='arch'},
  {x=14400, y=600, w=40, h=120, kind='gate', zone='v2', name='g_v2', wave={ba(14050, 720), ba(14250, 720)}},
  -- 6b. las cuadras: más carros parados y la última partida
  {x=14770, y=520, w=230, h=20, kind='none', oneway=true, name='carro_c'},
  {x=15270, y=520, w=230, h=20, kind='none', oneway=true, name='carro_d'},
  {x=15350, y=400, w=130, h=26, kind='balcony'},
  {x=16130, y=60, w=160, h=540, kind='arch'},
  {x=16200, y=600, w=40, h=120, kind='gate', zone='v3', name='g_v3', wave={ba(15800, 720), ba(16000, 720)}},
  -- 7. la Serrana
  {x=17730, y=60, w=160, h=540, kind='arch'},
  {x=17800, y=600, w=40, h=120, kind='gate', lever='serrana_ok', name='g_se'},
  {x=18000, y=-400, w=300, h=D+400, kind='rock'},
}

-- ramas de encina de las que colgarse (piece = con qué pieza pintada se ven) y el toldo de la venta
L.bars = {
  {x=4610, y=470, rigid=true, piece='branch'}, {x=5040, y=380, rigid=true, piece='branch'},
  {x=5950, y=470, rigid=true, piece='branch'},
}
L.toldos = {{x=12830, y=610, w=170}}
L.hazards = {}
L.traps = {}
L.props = {}

L.start = {x=-4240, y=720}
L.checkpoints = {
  {x=-4240, y=720}, {x=-2500, y=720}, {x=-900, y=720}, {x=5660, y=720}, {x=6700, y=720}, {x=7800, y=720}, {x=9000, y=720},
  {x=11300, y=720}, {x=12300, y=720}, {x=13600, y=720}, {x=14500, y=720}, {x=16300, y=720},
}
L.enemies = {
  ba(-3500, 720),
  ba(-3050, 720, 'c0'), ba(-2800, 720, 'c0'),
  ba(-2000, 720),
  ba(-1500, 720, 'c1'), ba(-1250, 720, 'c1'),
  ba(1700, 720), ba(2600, 720), ba(3500, 720),                                    -- a pie, para quien se caiga de los carros
  ba(4700, 720, 'em'), ba(5000, 720, 'em'), ba(5300, 720, 'em'),
  {x=4825, y=430, kind='archer'}, {x=5265, y=430, kind='archer'},
  ba(5950, 720, 'e1'), ba(6300, 720, 'e1'), {x=6165, y=430, kind='archer'},
  ba(7200, 720, 'e15'), ba(7500, 720, 'e15'),
  ba(8450, 720, 'e2'), ba(8620, 720, 'e2'), {x=8760, y=720, kind='halberd', sub='club', skin='club', sc=1.06, hp=4, zone='e2'},
  {x=11600, y=720, kind='guard', zone='pu'}, {x=11800, y=720, kind='guard', zone='pu'}, {x=12000, y=720, kind='halberd', zone='pu'},
  ba(12700, 720, 'v1'), ba(13100, 720, 'v1'), ba(13350, 720, 'v1'), {x=13155, y=400, kind='archer'},
  ba(13800, 720, 'v2'), ba(14000, 720, 'v2'), {x=14200, y=720, kind='halberd', sub='club', skin='club', sc=1.06, hp=4, zone='v2'},
  ba(14700, 720, 'v3'), ba(15100, 720, 'v3'), ba(15500, 720, 'v3'), {x=15415, y=400, kind='archer'},
  {x=15900, y=720, kind='halberd', sub='club', skin='club', sc=1.06, hp=4, zone='v3'},
  {x=17300, y=720, kind='elite', sub='serrana', skin='serrana', hp=12, gmax=6, nokill=true, minX=16280, maxX=17680},
}
L.door = {x=17900, y=720}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(-4100, 680, 4, 70); row(-2450, 680, 4, 70); row(-1740, 430, 2, 60); row(-1800, 680, 3, 70); row(-800, 680, 4, 70)
for i = 0, 9 do row(1200 + i*400, 540, 3, 60) end
row(4790, 390, 2, 50); row(5230, 390, 2, 50); row(5700, 680, 4, 70); row(6130, 390, 2, 50)
for i = 0, 4 do row(6900 + i*280, 560, 3, 50) end
row(8300, 680, 3, 70); row(9000, 680, 4, 70); row(9480, 560, 4, 80, 10); row(10110, 560, 4, 80, 10); row(10740, 560, 4, 80, 10)
row(11300, 680, 4, 70); row(12300, 680, 3, 70); row(12600, 480, 4, 50); row(13040, 480, 4, 50); row(13700, 680, 4, 70); row(14550, 680, 4, 70); row(14800, 480, 4, 50); row(15300, 480, 4, 50); row(16350, 680, 4, 70)

L.hints = {
  {x=4380, y=540, txt='Salta a la rama: Montiel se cuelga solo. SALTO para lanzarte a la peña.\nSi caes sobre un bandolero, lo derribas'},
  {x=-3820, y=540, txt='El bandolero dispara una vez, y avisa: párale el tiro\no pásalo por debajo con ABAJO + CARRERA'},
  {x=-420, y=540, txt='Sube a los carros'},
  {x=9080, y=540, txt='De soga en soga, como en Toledo'},
  {x=6760, y=540, txt='¡Ruedas! Sáltalas'},
}
return L
