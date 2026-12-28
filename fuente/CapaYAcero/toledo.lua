-- Capítulo 4: La tarasca (el guion y el dibujo propio están en cap4.lua). Toledo de día: tema 'toledo' y suelos y toldos de kit_toledo.lua.
-- Recorrido: la puerta y la cuesta (0..2450) -> los toldos sobre la calle (2450..6600) -> la plaza y la tarasca (6600..9500) ->
-- la bajada al río, de argolla en argolla (9500..13400) -> la forja (13400..16300) -> el patio de la escuela (16300..18000) ->
-- el examen de Luján (18000..19100).
local L = {}
L.theme = 'toledo'
L.kit = 'to'                   -- suelos y toldos de kit_toledo.lua; el resto, del kit común
L.story = 'cap4'
L.soltura = true              -- movimientos de soltura.lua (2.59): toldos que devuelven a lo alto, tirolina a la forja, caer sobre la guardia
L.heavy = true                 -- golpe fuerte (capítulo 2)
L.outro = 'Continuará en el capítulo 5: El camino real'
L.bossName = 'EL MAESTRO LUJÁN'
L.width = 21900
L.camMinX = -3500
L.killY = 1250
local D = 1500

-- argollas para el garfio de la Urraca: saltando cerca, la soga se engancha sola
L.hooks = {
  {x=-2060, y=120},
  {x=1740, y=120},
  {x=10360, y=120}, {x=10990, y=120}, {x=11620, y=120},
  {x=16540, y=280}, {x=17170, y=280}, {x=17800, y=280},
  {x=4400, y=110},                                             -- sobre los toldos: sube al balcón del primer nombre
}
for _, h in ipairs(L.hooks) do h.len = 270 end

L.solids = {
  {x=-3800, y=-400, w=300, h=D+400, kind='tower', spire=true},
  -- 0. el puente: el control de la guardia, y el ojo roto que se cruza con la primera argolla
  {x=-3500, y=560, w=1200, h=D, kind='roof', wall='stone', ivy=false, name='P1'},
  {x=-2600, y=-100, w=160, h=540, kind='arch'},
  {x=-2530, y=440, w=40, h=120, kind='gate', zone='pt1', name='g_pt1', wave={{x=-2800, y=560, kind='guard'}}},
  {x=-1500, y=560, w=1500, h=D, kind='roof', wall='stone', ivy=false, name='P2'},
  {x=-960, y=330, w=130, h=26, kind='balcony'},
  {x=-300, y=-100, w=160, h=540, kind='arch'},
  {x=-230, y=440, w=40, h=120, kind='gate', zone='pt2', name='g_pt2', wave={{x=-620, y=560, kind='guard'}, {x=-420, y=560, kind='halberd'}}},
  -- 1. la puerta y la cuesta: la guardia del concejo registra a los forasteros; la primera argolla
  {x=0,    y=560, w=1500, h=D, kind='roof', wall='stone', ivy=false, name='A'},
  {x=1000, y=-100, w=160, h=540, kind='arch'},
  {x=1070, y=440, w=40, h=120, kind='gate', zone='pu', name='g_pu'},
  {x=2450, y=560, w=550, h=D, kind='roof', wall='brick', name='B'},
  -- 2. los toldos: por arriba, de toldo en toldo (los de tejas ceden); por abajo, la calle y su guardia
  {x=3000, y=760, w=2900, h=D, kind='roof', wall='plaster1', name='calle', ground='street'},
  {x=3060, y=500, w=180, h=16, kind='plank', oneway=true, name='t1', awning=true},
  {x=3310, y=470, w=180, h=16, kind='crumble', oneway=true, crumble=true, name='t2'},
  {x=3560, y=500, w=180, h=16, kind='plank', oneway=true, name='t3', awning=true},
  {x=3810, y=470, w=180, h=16, kind='crumble', oneway=true, crumble=true, name='t4'},
  {x=4060, y=440, w=180, h=16, kind='crumble', oneway=true, crumble=true, name='t5'},
  {x=4310, y=470, w=180, h=16, kind='plank', oneway=true, name='t6', awning=true},
  {x=4560, y=500, w=180, h=16, kind='crumble', oneway=true, crumble=true, name='t7'},
  {x=4810, y=470, w=180, h=16, kind='plank', oneway=true, name='t8', awning=true},
  {x=5060, y=440, w=180, h=16, kind='crumble', oneway=true, crumble=true, name='t9'},
  {x=5310, y=470, w=180, h=16, kind='crumble', oneway=true, crumble=true, name='t10'},
  {x=5560, y=500, w=180, h=16, kind='plank', oneway=true, name='t11', awning=true},
  -- (para volver a subir desde la calle hay dos toldos de lona que hacen rebotar: L.toldos)
  {x=4640, y=180, w=150, h=26, kind='balcony', name='balcon1'},  -- primer nombre: se llega con la argolla
  {x=5900, y=560, w=700, h=D, kind='roof', wall='stone', name='C'},
  {x=6300, y=-100, w=160, h=540, kind='arch'},
  {x=6370, y=440, w=40, h=120, kind='gate', zone='to', name='g_to', wave={{x=6150, y=560, kind='halberd'}}},
  -- 3. la plaza: abajo, la guardia; encima, la tarasca (cap4.lua mueve el lomo y el cuello)
  {x=6600, y=760, w=2900, h=D, kind='roof', wall='plaster2', name='plaza', ground='street'},
  {x=6640, y=520, w=420, h=20, kind='plank', oneway=true, move={dx=0, dy=0, T=1}, name='tar'},
  {x=7110, y=500, w=120, h=18, kind='plank', oneway=true, move={dx=0, dy=-170, T=3.4}, name='tarn'},
  {x=7440, y=250, w=130, h=26, kind='balcony'},
  {x=8500, y=250, w=130, h=26, kind='balcony'},
  -- 4. la bajada al río: reja, y el barranco de argolla en argolla
  {x=9500, y=560, w=620, h=D, kind='roof', wall='brick', name='Dd'},
  {x=9900, y=-100, w=160, h=540, kind='arch'},
  {x=9970, y=440, w=40, h=120, kind='gate', zone='ba', name='g_ba'},
  {x=11260, y=640, w=170, h=16, kind='plank', oneway=true, name='resp'},   -- un respiro a medio barranco
  {x=12100, y=640, w=800, h=D, kind='roof', wall='plaster3', name='Er'},
  {x=12480, y=330, w=130, h=26, kind='balcony'},
  {x=12900, y=720, w=500, h=D, kind='roof', wall='stone', name='F'},
  -- 5. la forja junto al río: martinetes, ruedas de afilar y las cajas vacías
  {x=13400, y=720, w=2900, h=D, kind='roof', wall='stone', ivy=false, name='suelo', ground='forge'},
  {x=14860, y=480, w=180, h=16, kind='plank', oneway=true, name='altillo'},   -- tercer nombre
  {x=15950, y=60, w=160, h=540, kind='arch'},
  {x=16020, y=600, w=40, h=120, kind='gate', zone='fo', name='g_fo'},
  -- 5b. el Tajo: se cruza de soga en soga (las de la barca); al otro lado, la primera reja de la escuela
  {x=18200, y=720, w=3700, h=D, kind='roof', wall='stone', ivy=false, name='suelo2', ground='patio'},
  {x=18700, y=60, w=160, h=540, kind='arch'},
  {x=18770, y=600, w=40, h=120, kind='gate', zone='rio', name='g_rio', wave={{x=18450, y=720, kind='guard', sub='alumno'}, {x=18620, y=720, kind='guard', sub='alumno'}}},
  -- 6. el patio de la escuela: los alumnos salen por tandas
  {x=19600, y=60, w=160, h=540, kind='arch'},
  {x=19670, y=600, w=40, h=120, kind='gate', zone='es1', name='g_es1', wave={{x=19300, y=720, kind='guard', sub='alumno'}, {x=19500, y=720, kind='guard', sub='alumno'}}},
  {x=19900, y=500, w=160, h=16, kind='plank', oneway=true, name='panoplia'},  -- cuarto nombre
  {x=20500, y=60, w=160, h=540, kind='arch'},
  {x=20570, y=600, w=40, h=120, kind='gate', zone='es2', name='g_es2', wave={{x=20100, y=720, kind='guard', sub='alumno'}, {x=20350, y=720, kind='guard', sub='alumno'}}},
  -- 7. el examen
  {x=21700, y=60, w=160, h=540, kind='arch'},
  {x=21770, y=600, w=40, h=120, kind='gate', lever='lujan_ok', name='g_lu'},
  {x=21900, y=-400, w=300, h=D+400, kind='tower'},
}

-- ruedas de afilar (hieren al tocarlas) y, la última, la boca de la tarasca (cap4.lua la mueve)
L.hazards = {
  {x=13790, y=664, w=56, h=56, wheel=true},
  {x=14920, y=664, w=56, h=56, wheel=true},
  {x=0, y=-9999, w=64, h=46, jaw=true},
}

-- martinetes: la maza sube despacio y cae de golpe (y = donde descansa arriba; drop = lo que baja)
L.traps = {
  {kind='hammer', x=14150, y=380, w=110, drop=340, T=2.4},
  {kind='hammer', x=14650, y=380, w=110, drop=340, T=2.4, ph=0.5},
  {kind='hammer', x=15250, y=380, w=110, drop=340, T=2.0, ph=0.25},
}

L.props = {}
-- toldos de lona de la calle: devuelven a los de arriba.  Tirolina: del balcón sobre el río a la puerta de la forja
L.toldos = {{x=3840, y=650, w=210}, {x=5340, y=650, w=210}}
L.tiros = {{12600, 252, 13380, 600, b0=330, b1=720}}

L.start = {x=-3340, y=560}
L.checkpoints = {
  {x=-3340, y=560}, {x=-2400, y=560}, {x=-1280, y=560}, {x=-120, y=560}, {x=1200, y=560}, {x=2520, y=560}, {x=5960, y=560}, {x=6500, y=560}, {x=9560, y=560}, {x=10060, y=560},
  {x=12360, y=640}, {x=13480, y=720}, {x=16120, y=720}, {x=18260, y=720}, {x=18880, y=720}, {x=19740, y=720}, {x=20640, y=720},
}
local AL = 'alumno'
L.enemies = {
  {x=-3000, y=560, kind='guard', zone='pt1'}, {x=-2750, y=560, kind='guard', zone='pt1'},
  {x=-895, y=330, kind='archer'}, {x=-1000, y=560, kind='halberd', zone='pt2'}, {x=-700, y=560, kind='guard', zone='pt2'}, {x=-480, y=560, kind='guard', zone='pt2'},
  {x=520, y=560, kind='guard', zone='pu'}, {x=840, y=560, kind='guard', zone='pu'},
  {x=2800, y=560, kind='guard'},
  {x=3500, y=760, kind='guard'}, {x=4300, y=760, kind='halberd'}, {x=5200, y=760, kind='guard'},
  {x=6080, y=560, kind='guard', zone='to'}, {x=6230, y=560, kind='guard', zone='to'},
  {x=7100, y=760, kind='guard'}, {x=7500, y=760, kind='halberd'}, {x=7900, y=760, kind='guard'},
  {x=8300, y=760, kind='guard'}, {x=8700, y=760, kind='halberd'}, {x=9100, y=760, kind='guard'},
  {x=7505, y=250, kind='archer'}, {x=8565, y=250, kind='archer'},
  {x=9700, y=560, kind='guard', zone='ba'}, {x=9850, y=560, kind='halberd', zone='ba'},
  {x=12700, y=640, kind='guard'},
  {x=14400, y=720, kind='guard'},
  {x=15650, y=720, kind='guard', zone='fo'}, {x=15820, y=720, kind='halberd', zone='fo'},
  {x=18400, y=720, kind='guard', sub=AL, gmax=5, zone='rio'}, {x=18560, y=720, kind='guard', sub=AL, gmax=5, zone='rio'}, {x=18660, y=720, kind='guard', sub=AL, gmax=5, zone='rio'},
  {x=19200, y=720, kind='guard', sub=AL, gmax=5, zone='es1'}, {x=19450, y=720, kind='guard', sub=AL, gmax=5, zone='es1'},
  {x=20000, y=720, kind='guard', sub=AL, gmax=5, zone='es2'}, {x=20200, y=720, kind='guard', sub=AL, gmax=5, zone='es2'},
  {x=20380, y=720, kind='guard', sub=AL, gmax=5, zone='es2'},
  {x=21350, y=720, kind='elite', sub='lujan', hp=15, gmax=6, label='LUJÁN', nokill=true, minX=20680, maxX=21650},
}
for _, s in ipairs(L.solids) do if s.wave then for _, d in ipairs(s.wave) do if d.sub == AL then d.gmax = 5 end end end end
L.door = {x=21850, y=720}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(-3200, 520, 3, 60); row(-2150, 430, 5, 75, 10); row(-1250, 520, 4, 70); row(-940, 290, 2, 60); row(-600, 520, 3, 60); row(300, 520, 3, 60); row(1250, 520, 3, 60); row(1700, 400, 5, 75, 10); row(2550, 520, 4, 70)
for i = 0, 10 do row(3110 + i*250, 420 - (i % 3)*10, 2, 60) end
row(3600, 720, 3, 70); row(4500, 720, 3, 70); row(5500, 720, 3, 70); row(4670, 140, 2, 60)
row(6000, 520, 3, 60); row(6500, 520, 2, 50)
row(7300, 720, 3, 80); row(8100, 720, 3, 80); row(8900, 720, 3, 80)
row(9560, 520, 4, 70); row(10300, 400, 4, 80, 10); row(10900, 420, 4, 80, 10); row(11300, 600, 2, 60); row(11560, 450, 4, 80, 10)
row(12360, 600, 4, 70); row(12500, 290, 2, 60); row(12700, 360, 8, 80, 36); row(12960, 680, 4, 70)
row(13500, 680, 3, 70); row(13980, 680, 2, 60); row(14350, 680, 3, 60); row(14890, 440, 3, 50); row(15400, 680, 4, 70)
row(16200, 680, 3, 70); row(19920, 460, 3, 50); row(20700, 680, 4, 70)

row(16480, 560, 4, 80, 10); row(17110, 560, 4, 80, 10); row(17740, 560, 4, 80, 10); row(18300, 680, 3, 60)

L.hints = {
  {x=-2440, y=380, txt='Salta hacia la soga: Montiel se agarra solo'},
  {x=-1260, y=380, txt='Te sueltas solo al subir. Con SALTO te sueltas antes'},
  {x=3080, y=330, txt='Los toldos de tejas ceden: no te pares'},
  {x=3560, y=640, txt='Si caes a la calle, salta sobre un toldo de lona: te devuelve arriba'},
  {x=12240, y=520, txt='Desde el balcón, una maroma baja hasta la forja: corre hasta el borde'},
  {x=6480, y=380, txt='Sube al lomo de la tarasca'},
  {x=10080, y=380, txt='De soga en soga: al soltarte de una, ve a por la siguiente'},
  {x=16180, y=540, txt='El Tajo se cruza por las sogas'},
  {x=13560, y=540, txt='El martinete cae de golpe: pasa cuando sube'},
  {x=19020, y=540, txt='Los alumnos paran casi todo: párales tú a ellos,\no rómpeles la guardia con el golpe fuerte'},
}
return L
