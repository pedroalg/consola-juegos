-- Capítulo 6: El Arenal (el guion y el dibujo propio están en cap6.lua). Usa las piezas del puerto del antiguo Acto II (nivel2.lua)
-- y la hoja arenal2 (puestos, cajas de Toledo, atalayas), que pinta cap6.lua; las atalayas son sólidos kind='none'.
-- Recorrido: la muralla y el mercado (0..2900) -> el muelle de la grúa (2900..4140) -> los dos galeones (4800..7240) ->
-- la Aduana (7540..9800) -> el río, de barca en barca (9900..12300) -> el galeón de las cajas (12520..13520) ->
-- el muelle final: la guardia del muelle y la emboscada (13640..16400).
local L = {}
L.theme = 'arenal'
L.story = 'cap6'
L.soltura = true              -- movimientos de soltura.lua (2.60): toldos del mercado, caer desde las vergas, tirar al agua a quien está al borde
L.heavy = true
L.outro = 'Continuará en el capítulo 7: La Cárcel Real'
L.width = 17500
L.water = 640          -- altura del agua: caer en ella cuesta una vida
L.killY = 720
L.camMaxY = 90
local D = 1200
local O = 3040         -- lo que se han corrido a la derecha los galeones y la Aduana del nivel antiguo
local bob1 = {dx=0, dy=10, T=3.4}
local bob2 = {dx=0, dy=12, T=3.9, ph=0.3}
local bob3 = {dx=0, dy=11, T=3.6, ph=0.6}

L.solids = {
  {x=-300, y=-600, w=300, h=D+600, kind='tower', spire=true},
  -- 1. la muralla y el mercado; 2. el muelle de la grúa
  {x=0,    y=520, w=4140, h=D, kind='quay', name='qa'},
  {x=940, y=-200, w=160, h=600, kind='arch'},
  {x=1000, y=400, w=40,  h=120, kind='gate', zone='m0', name='g_m0', wave={{x=560, y=520, kind='guard'}, {x=760, y=520, kind='guard'}}},
  {x=1700, y=-200, w=160, h=600, kind='arch'},
  {x=1760, y=400, w=40,  h=120, kind='gate', zone='m1', name='g_m1', wave={{x=1250, y=520, kind='guard'}, {x=1480, y=520, kind='sailor'}}, wave2={{x=1200, y=520, kind='halberd'}, {x=1420, y=520, kind='guard'}}},
  {x=2180, y=372, w=150, h=16, kind='pier', oneway=true, name='toldo'},                       -- primer nombre
  {x=2900, y=-200, w=160, h=600, kind='arch'},
  {x=2960, y=400, w=40,  h=120, kind='gate', zone='m2', name='g_m2', wave={{x=2450, y=520, kind='guard'}, {x=2700, y=520, kind='guard'}}, wave2={{x=2500, y=520, kind='sailor'}, {x=2650, y=520, kind='halberd'}, {x=2800, y=520, kind='guard'}}},
  {x=3560, y=190, w=150, h=16, kind='none', oneway=true, name='grua'},                        -- el tirador de la grúa: no se alcanza
  {x=3900, y=-200, w=160, h=600, kind='arch'},
  {x=3960, y=400, w=40,  h=120, kind='gate', zone='gr', name='g_gr'},
  {x=1200+O, y=540, w=180,  h=16, kind='pier', oneway=true, name='pi1'},
  {x=1480+O, y=520, w=160,  h=16, kind='pier', oneway=true, name='pi2'},
  -- 3. primer galeón
  {x=1760+O, y=480, w=1000, h=400, kind='hull', move=bob1, name='s1',
   masts={{dx=380, h=420, yards={{130, 250, 110}, {290, 190}}, flag='cloth1'}, {dx=720, h=500, yards={{150, 270}, {370, 170}}, flag='cloth4'}}},
  {x=1760+O, y=400, w=240,  h=80, kind='castle', move=bob1, name='k1'},
  {x=2330+O, y=350, w=140,  h=14, kind='yard', oneway=true, move=bob1, name='y1'},
  {x=2080+O, y=230, w=120,  h=14, kind='nest', oneway=true, move=bob1, name='n1'},
  {x=2420+O, y=110, w=120,  h=14, kind='nest', oneway=true, move=bob1, name='n2'},
  -- segundo galeón
  {x=3300+O, y=440, w=900,  h=400, kind='hull', move=bob2, name='s2',
   masts={{dx=420, h=470, yards={{130, 260}, {320, 180}}, flag='cloth3'}, {dx=40, h=330, yards={{250, 150}}, flag='cloth1'}}},
  {x=3960+O, y=360, w=240,  h=80, kind='castle', move=bob2, name='k2'},
  {x=3460+O, y=310, w=140,  h=14, kind='yard', oneway=true, move=bob2, name='y2'},
  {x=3660+O, y=180, w=120,  h=14, kind='nest', oneway=true, move=bob2, name='n3'},
  -- 4. el muelle de la Aduana, con dos rejas
  {x=4500+O, y=420, w=2260, h=D, kind='quay', name='qb'},
  {x=5500+O, y=-200, w=160, h=500, kind='arch'},
  {x=5560+O, y=300, w=40,  h=120, kind='gate', zone='b1', name='g1', wave={{x=4800+O, y=420, kind='guard'}, {x=5000+O, y=420, kind='halberd'}}},
  {x=9560, y=-200, w=160, h=500, kind='arch'},
  {x=9620, y=300, w=40,  h=120, kind='gate', zone='b2', name='g2', wave={{x=9150, y=420, kind='sailor'}, {x=9350, y=420, kind='guard'}}, wave2={{x=9000, y=420, kind='guard'}, {x=9250, y=420, kind='halberd'}, {x=9450, y=420, kind='guard'}}},
  -- 5. el río: las barcas de Esperanza
  {x=9900,  y=566, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.6}, name='b1'},
  {x=10180, y=570, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.9, ph=0.4}, name='b2'},
  {x=10460, y=566, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.7, ph=0.7}, name='b3'},
  {x=10760, y=568, w=150, h=14, kind='boat', oneway=true, move={dx=70, dy=0, T=4.2}, name='b4'},
  {x=11060, y=566, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.8, ph=0.2}, name='b5'},
  {x=11300, y=540, w=320, h=16, kind='pier', oneway=true, name='pon'},                        -- pontón a medio río
  {x=11740, y=566, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.6, ph=0.5}, name='b6'},
  {x=12030, y=568, w=150, h=14, kind='boat', oneway=true, move={dx=70, dy=0, T=3.8, ph=0.3}, name='b7'},
  {x=12330, y=540, w=600, h=16, kind='pier', oneway=true, name='pon2'},                       -- segundo pontón: la guardia del río
  {x=12780, y=-200, w=160, h=620, kind='arch'},
  {x=12840, y=420, w=40,  h=120, kind='gate', zone='r1', name='g_r1', wave={{x=12480, y=540, kind='guard'}, {x=12700, y=540, kind='guard'}}},
  {x=13040, y=566, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.7, ph=0.1}, name='b8'},
  {x=13430, y=530, w=130, h=16, kind='pier', oneway=true, name='pi3'},
  -- 6. el galeón de las cajas
  {x=13620, y=470, w=1000, h=400, kind='hull', move=bob3, name='s3',
   masts={{dx=380, h=420, yards={{130, 250, 110}, {290, 190}}, flag='cloth3'}, {dx=720, h=500, yards={{150, 270}, {370, 170}}, flag='cloth1'}}},
  {x=14380, y=390, w=240,  h=80, kind='castle', move=bob3, name='k3'},
  {x=13930, y=340, w=140,  h=14, kind='yard', oneway=true, move=bob3, name='y3'},
  {x=14190, y=220, w=120,  h=14, kind='nest', oneway=true, move=bob3, name='n4'},
  -- 7. el muelle final
  {x=14740, y=480, w=2760, h=D, kind='quay', name='qc'},
  {x=15340, y=-200, w=160, h=560, kind='arch'},
  {x=15400, y=360, w=40,  h=120, kind='gate', zone='q1', name='g_q1', wave={{x=14960, y=480, kind='guard'}, {x=15160, y=480, kind='halberd'}}, wave2={{x=15000, y=480, kind='guard'}, {x=15200, y=480, kind='guard'}, {x=15320, y=480, kind='sailor'}}},
  {x=16160, y=250, w=200, h=16, kind='none', oneway=true, name='balcon'},                     -- desde aquí habla Nuño
  {x=16800, y=-200, w=160, h=560, kind='arch'},
  {x=16860, y=360, w=40,  h=120, kind='gate', lever='c6_fin', name='g_fin'},
  {x=17500, y=-800, w=400, h=D+800, kind='tower', spire=true},
}

-- sogas: uno se cuelga al saltar hacia ellas y resbala del extremo alto al bajo
L.ropes = {
  {x1=2540+O, y1=100, x2=3340+O, y2=305},
  {x1=3780+O, y1=172, x2=4620+O, y2=300},
  {x1=14310, y1=210, x2=14920, y2=372},
}

-- toldos de lona de los puestos del mercado: hacen rebotar (el segundo sube al toldo del primer nombre)
L.toldos = {{x=300, y=436, w=190}, {x=1960, y=440, w=180}}

L.back = {
  {kind='house',  x=130,  top=250, w=420, h=1200, wall='plaster2'},
  {kind='tower',  x=720,  top=40,  w=110, h=1500, wall='brick'},
  {kind='void',   x=940, top=400, w=160, h=120},
  {kind='house',  x=1120,  top=220, w=480, h=1200, wall='brick'},
  {kind='void',   x=1700, top=400, w=160, h=120},
  {kind='house',  x=2040, top=260, w=460, h=1200, wall='plaster2'},
  {kind='void',   x=2900, top=400, w=160, h=120},
  {kind='house',  x=3150, top=280, w=360, h=1200, wall='brick'},
  {kind='void',   x=3900, top=400, w=160, h=120},
  {kind='void',   x=5500+O, top=300, w=160, h=120},
  {kind='palace', x=4560+O, top=90,  w=820, h=1300},
  {kind='palace', x=8720, top=90,  w=820, h=1300},
  {kind='void',   x=9560, top=300, w=160, h=120},
  {kind='house',  x=14860, top=230, w=420, h=1200, wall='plaster2'},
  {kind='void',   x=15340, top=360, w=160, h=120},
  {kind='church', x=15940, top=120, w=430, h=1300},
  {kind='void',   x=16800, top=360, w=160, h=120},
  {kind='house',  x=17000, top=250, w=420, h=1200, wall='brick'},
}

L.props = {
  -- el mercado
  {kind='crates', x=380, y=520}, {kind='barrel', x=560, y=520}, {kind='barrel', x=592, y=520}, {kind='pots', x=240, y=520},
  {kind='banner', x=860, y=556, cloth='cloth1'}, {kind='torch', x=956, y=450}, {kind='crates', x=1160, y=520}, {kind='barrel', x=1560, y=520},
  {kind='torch', x=1716, y=450}, {kind='crates', x=2090, y=520}, {kind='pots', x=2380, y=520}, {kind='banner', x=2560, y=556, cloth='cloth4'},
  {kind='barrel', x=2760, y=520}, {kind='torch', x=2916, y=450},
  -- la grúa
  {kind='crates', x=3200, y=520}, {kind='crane', x=3390, y=520}, {kind='torch', x=3916, y=450},
  -- galeones y Aduana
  {kind='barrel', x=2540+O, y=480}, {kind='crates', x=4720+O, y=420}, {kind='barrel', x=4900+O, y=420}, {kind='crane', x=5320+O, y=420},
  {kind='banner', x=4860+O, y=456, cloth='cloth3'}, {kind='torch', x=5516+O, y=350}, {kind='ivy', x=5500+O, y=288, w=160, len=60},
  {kind='barrel', x=9240, y=420},
  {kind='crane', x=9460, y=420}, {kind='torch', x=9576, y=350}, {kind='crates', x=9730, y=420},
  -- el muelle final
  {kind='crates', x=15000, y=480}, {kind='barrel', x=15140, y=480}, {kind='torch', x=15356, y=410}, {kind='crane', x=15720, y=480},
  {kind='banner', x=15560, y=516, cloth='cloth4'}, {kind='crates', x=16620, y=480}, {kind='torch', x=16816, y=410},
}

L.start = {x=160, y=520}
L.checkpoints = {
  {x=160,   y=520},
  {x=1130,  y=520},
  {x=1900,  y=520},
  {x=3080,  y=520},
  {x=2120+O, y=480, ride='s1'},
  {x=3560+O, y=440, ride='s2'},
  {x=4640+O, y=420},
  {x=8740,  y=420},
  {x=9740,  y=420},
  {x=11460, y=540},
  {x=12400, y=540},
  {x=14000, y=470, ride='s3'},
  {x=14860, y=480},
  {x=15540, y=480},
}
L.enemies = {
  -- el mercado: matones del puerto
  {x=700, y=520, kind='guard', zone='m0'},
  {x=900, y=520, kind='guard', zone='m0'},
  {x=1300, y=520, kind='guard', zone='m1'},
  {x=1500, y=520, kind='guard', zone='m1'},
  {x=2300, y=520, kind='guard', zone='m2'},
  {x=2600, y=520, kind='halberd', zone='m2'},
  {x=2800, y=520, kind='sailor', zone='m2'},
  -- la grúa: el tirador de arriba no se alcanza con la espada
  {x=3635, y=190, kind='archer', zone='gr', seeY=440, minX=3570, maxX=3690, crane=true},
  -- los galeones
  {x=2300+O, y=480, kind='guard'},
  {x=2620+O, y=480, kind='sailor'},
  {x=3760+O, y=440, kind='guard'},
  {x=4080+O, y=360, kind='sailor'},
  -- la Aduana
  {x=4920+O, y=420, kind='guard', zone='b1'},
  {x=5140+O, y=420, kind='sailor', zone='b1'},
  {x=5360+O, y=420, kind='sailor', zone='b1'},
  {x=9100, y=420, kind='halberd', zone='b2'},
  {x=9400, y=420, kind='guard', zone='b2'},
  -- el río
  {x=11540, y=540, kind='sailor', minX=11320, maxX=11580},
  {x=12560, y=540, kind='guard', zone='r1', minX=12340, maxX=12800},
  {x=12760, y=540, kind='sailor', zone='r1', minX=12340, maxX=12800},
  -- el galeón de las cajas
  {x=13900, y=470, kind='guard'},
  {x=14150, y=470, kind='halberd'},
  {x=14500, y=390, kind='sailor'},
  -- el muelle final: la guardia del muelle
  {x=15100, y=480, kind='guard', zone='q1'},
  {x=15300, y=480, kind='guard', zone='q1'},
}
L.door = {x=17360, y=480}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
local function arc(x0, x1, y, hgt, n) for i = 0, n-1 do local t = i/(n-1); L.coins[#L.coins+1] = {x=x0+(x1-x0)*t, y=y-hgt*4*t*(1-t)} end end
row(300, 480, 4, 60); row(1200, 480, 3, 60); row(2060, 480, 3, 60); row(3200, 480, 4, 60)
arc(1100+O, 1200+O, 480, 40, 3); row(1260+O, 500, 2, 60); row(1530+O, 480, 2, 60)
row(1830+O, 360, 3, 50)
row(2400+O, 310, 1, 0); row(2480+O, 70, 1, 0)
row(2680+O, 180, 5, 130, 33.4)
row(3530+O, 270, 1, 0)
row(3930+O, 250, 5, 130, 19.8)
row(4760+O, 380, 4, 60); row(8860, 380, 4, 60)
for _, x in ipairs{9975, 10255, 10535, 10835, 11135, 11815, 12105} do row(x, 520, 1, 0) end
row(11380, 500, 3, 60); row(14000, 300, 1, 0); row(14360, 250, 4, 130, 32)
row(15000, 440, 4, 60)

L.hints = {
  {x=180, y=380, txt='Salta sobre el toldo de lona: te lanza hacia arriba.\nSi caes sobre un guardia, lo derribas; al que está al borde del muelle, un golpe lo tira al agua'},
  {x=2250+O, y=250, txt='Trepa por las vergas hasta la cofa'},
  {x=2480+O, y=-40, txt='Salta hacia la soga para deslizarte'},
  {x=5000+O, y=250, id='gate'},
}
return L
