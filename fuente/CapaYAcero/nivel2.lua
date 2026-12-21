-- Acto II: El Arenal. Puerto de Sevilla al amanecer: muelles, galeones que se mecen y sogas entre palos.
local L = {}
L.theme = 'arenal'
L.outro = 'El galeón zarpa sin ti. La pista lleva ahora al Alcázar…'
L.width = 7500
L.water = 640          -- altura del agua: caer en ella cuesta una vida
L.killY = 720
L.camMaxY = 90
local D = 1200
local bob1 = {dx=0, dy=10, T=3.4}
local bob2 = {dx=0, dy=12, T=3.9, ph=0.3}

-- kind: quay (muelle), pier (pantalán), hull (casco; masts = arboladura), castle (castillo de popa),
--       yard (verga), nest (cofa), boat (barca). Los que llevan el mismo "move" se mecen juntos.
L.solids = {
  {x=-300, y=-600, w=300, h=D+600, kind='tower', spire=true},
  {x=0,    y=520, w=1100, h=D, kind='quay', name='qa'},
  {x=1200, y=540, w=180,  h=16, kind='pier', oneway=true, name='pi1'},
  {x=1480, y=520, w=160,  h=16, kind='pier', oneway=true, name='pi2'},
  -- primer galeón
  {x=1760, y=480, w=1000, h=400, kind='hull', move=bob1, name='s1',
   masts={{dx=380, h=420, yards={{130, 250, 110}, {290, 190}}, flag='cloth1'}, {dx=720, h=500, yards={{150, 270}, {370, 170}}, flag='cloth4'}}},
  {x=1760, y=400, w=240,  h=80, kind='castle', move=bob1, name='k1'},
  {x=2330, y=350, w=140,  h=14, kind='yard', oneway=true, move=bob1, name='y1'},
  {x=2080, y=230, w=120,  h=14, kind='nest', oneway=true, move=bob1, name='n1'},
  {x=2420, y=110, w=120,  h=14, kind='nest', oneway=true, move=bob1, name='n2'},
  -- segundo galeón
  {x=3300, y=440, w=900,  h=400, kind='hull', move=bob2, name='s2',
   masts={{dx=420, h=470, yards={{130, 260}, {320, 180}}, flag='cloth3'}, {dx=40, h=330, yards={{250, 150}}, flag='cloth1'}}},
  {x=3960, y=360, w=240,  h=80, kind='castle', move=bob2, name='k2'},
  {x=3460, y=310, w=140,  h=14, kind='yard', oneway=true, move=bob2, name='y2'},
  {x=3660, y=180, w=120,  h=14, kind='nest', oneway=true, move=bob2, name='n3'},
  -- muelle de la Aduana, con reja
  {x=4500, y=420, w=1200, h=D, kind='quay', name='qb'},
  {x=5500, y=-200, w=160, h=500, kind='arch'},
  {x=5560, y=300, w=40,  h=120, kind='gate', zone='b1', name='g1'},
  -- barcas
  {x=5800, y=566, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.6}, name='b1'},
  {x=6080, y=570, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.9, ph=0.4}, name='b2'},
  {x=6360, y=566, w=150, h=14, kind='boat', oneway=true, move={dx=0, dy=12, T=2.7, ph=0.7}, name='b3'},
  -- muelle final
  {x=6660, y=480, w=840, h=D, kind='quay', name='qc'},
  {x=7500, y=-800, w=400, h=D+800, kind='tower', spire=true},
}

-- sogas: uno se cuelga al saltar hacia ellas y resbala del extremo alto al bajo
L.ropes = {
  {x1=2540, y1=100, x2=3340, y2=305},
  {x1=3780, y1=172, x2=4620, y2=300},
}

L.back = {
  {kind='house',  x=130,  top=250, w=420, h=1200, wall='plaster2'},
  {kind='tower',  x=720,  top=40,  w=110, h=1500, wall='brick'},
  {kind='void',   x=5500, top=300, w=160, h=120},
  {kind='palace', x=4560, top=90,  w=820, h=1300},
  {kind='church', x=6820, top=120, w=430, h=1300},
}

L.props = {
  {kind='crates', x=380, y=520}, {kind='barrel', x=560, y=520}, {kind='barrel', x=592, y=520}, {kind='crane', x=900, y=520},
  {kind='pots', x=240, y=520}, {kind='crates', x=4720, y=420}, {kind='barrel', x=4900, y=420}, {kind='crane', x=5320, y=420},
  {kind='barrel', x=2540, y=480}, {kind='crates', x=6760, y=480}, {kind='barrel', x=6900, y=480}, {kind='pots', x=7000, y=480},
  {kind='banner', x=4860, y=456, cloth='cloth3'}, {kind='banner', x=7060, y=516, cloth='cloth4'},
  {kind='torch', x=5516, y=350}, {kind='torch', x=7316, y=380},
  {kind='ivy', x=5500, y=288, w=160, len=60},
}

L.start = {x=160, y=520}
L.checkpoints = {
  {x=160,  y=520},
  {x=2120, y=480, ride='s1'},
  {x=3560, y=440, ride='s2'},
  {x=4640, y=420},
  {x=6740, y=480},
}
L.enemies = {
  {x=760,  y=520, kind='guard'},
  {x=2300, y=480, kind='guard'},
  {x=2620, y=480, kind='sailor'},
  {x=3760, y=440, kind='guard'},
  {x=4080, y=360, kind='sailor'},
  {x=4920, y=420, kind='guard', zone='b1'},
  {x=5140, y=420, kind='sailor', zone='b1'},
  {x=5360, y=420, kind='sailor', zone='b1'},
  {x=7000, y=480, kind='guard'},
  {x=7180, y=480, kind='sailor'},
}
L.door = {x=7390, y=480}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
local function arc(x0, x1, y, hgt, n) for i = 0, n-1 do local t = i/(n-1); L.coins[#L.coins+1] = {x=x0+(x1-x0)*t, y=y-hgt*4*t*(1-t)} end end
row(300, 480, 4, 60)
arc(1100, 1200, 480, 40, 3); row(1260, 500, 2, 60); row(1530, 480, 2, 60)
row(1830, 360, 3, 50)
row(2400, 310, 1, 0); row(2140, 190, 1, 0); row(2480, 70, 1, 0)
row(2680, 180, 5, 130, 33.4)
row(3530, 270, 1, 0); row(3720, 140, 1, 0)
row(3930, 250, 5, 130, 19.8)
row(4760, 380, 4, 60)
row(5875, 520, 1, 0); row(6155, 524, 1, 0); row(6435, 520, 1, 0)
row(6800, 440, 4, 60)

L.hints = {
  {x=330,  y=380, txt='El Arenal de Sevilla.\nCuidado: el agua no perdona'},
  {x=2250, y=250, txt='Trepa por las vergas hasta la cofa'},
  {x=2480, y=-40, txt='Salta hacia la soga para deslizarte'},
  {x=2900, y=340, txt='Los cuchillos vuelan en arco:\ncórtalos o devuélvelos con la parada'},
  {x=5000, y=250, id='gate'},
}
return L
