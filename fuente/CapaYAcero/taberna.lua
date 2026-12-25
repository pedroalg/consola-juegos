-- Capítulo 2: La Sirena Tuerta (el guion está en cap2.lua). BORRADOR EN GRIS: piezas lisas, sin imágenes nuevas,
-- para probar el recorrido y las mecánicas antes de pintar nada (ver las Instrucciones del documento del juego).
-- Recorrido: sala (-2600..-500) -> la taberna en llamas (-500..2100) -> altillo (2140..3420) -> trampilla -> cueva de las tinajas (2900..5100) ->
-- galería seca (5140..7200) -> galería inundada (7200..9400) -> arca de los Cordero (9400..10300) -> pozo -> Plaza Mayor.
local L = {}
L.theme = 'alcazar'            -- solo por la música, de momento
L.gray = true                  -- art.lua pinta el nivel con piezas lisas
L.heavy = true                 -- golpe fuerte: ESPADA mantenida y soltar
L.story = 'cap2'
L.outro = 'Continuará en el capítulo 3: El Alcázar duerme'
L.bossName = 'LOS HERMANOS CORDERO'
L.width = 11700
L.killY = 2600
L.camMaxY = 900
local D = 2600                 -- la sala queda a la izquierda del origen (se añadió después el tramo en llamas)
L.camMinX = -D

-- kind (solo para el dibujo en gris): wall, floor, beam (madera), table, jar (tinaja), planks (tablones), gate, crawl, rubble.
-- brk = se rompe con el golpe fuerte.  crawl = techo bajo: solo se pasa con el barrido.
L.solids = {
  {x=-D-300, y=-1100, w=300, h=3400, kind='wall'},                               -- límite izquierdo
  -- 1. La sala
  {x=-D,   y=-1100, w=D+2100, h=1160, kind='wall'},                            -- techo de la sala y de la taberna (hasta y=60)
  {x=-D,   y=500, w=D+3000, h=400, kind='floor', name='suelo'},
  {x=640-D,  y=430, w=150, h=14, kind='table', oneway=true},
  {x=1180-D, y=430, w=150, h=14, kind='table', oneway=true},
  {x=420-D,  y=410, w=70,  h=90, kind='jar', brk=true, name='j0'},               -- tinaja para probar el golpe fuerte
  {x=2100, y=-1100, w=40, h=1480, kind='wall'},
  {x=-500, y=-1100, w=40, h=1480, kind='wall'},
  {x=-500, y=380, w=40,  h=120, kind='gate', lever='sala_ok', name='g_sala'},  -- se abre al rechazar el asalto
  -- 1b. La taberna en llamas (cocina y despensa): fuego en el suelo, vigas caídas y humo. El fuego lo lleva cap2.lua
  {x=-330, y=430, w=150, h=14, kind='table', oneway=true},
  {x=300,  y=60,  w=170, h=394, kind='crawl', crawl=true},                     -- viga caída: por debajo, con el barrido
  {x=1250, y=380, w=90,  h=120, kind='beam', brk=true, name='b1'},             -- viga que cae ardiendo (cap2.lua)
  {x=1350, y=410, w=70,  h=90,  kind='jar'},
  {x=1690, y=430, w=150, h=14, kind='table', oneway=true},
  -- 2. El altillo: se sube agarrándose a las vigas, no saltando
  {x=2140, y=-1100, w=1280, h=200, kind='wall'},
  {x=2400, y=120, w=60,  h=380, kind='beam', name='poste'},
  {x=2700, y=-240, w=720, h=40, kind='beam', name='altillo'},
  {x=2700, y=-240, w=60,  h=140, kind='beam'},                                 -- cabeza de la viga, para agarrarse
  {x=3360, y=-620, w=60,  h=380, kind='beam', name='viga'},                    -- la viga más alta: primer nombre
  {x=3000, y=500, w=110, h=30,  kind='gate', lever='trampilla', name='trap', flat=true},
  {x=3110, y=500, w=310, h=400, kind='floor'},
  {x=3420, y=-1100, w=5980, h=2000, kind='wall'},                              -- macizo sobre la cueva y las galerías (hasta y=900)
  -- 3. La cueva de las tinajas
  {x=-D-300, y=900, w=D+3200, h=1400, kind='wall'},
  {x=2900, y=1300, w=8000, h=1000, kind='floor', name='fondo'},
  {x=3250, y=1210, w=70,  h=90,  kind='jar', brk=true, name='j1'},
  {x=3400, y=1150, w=120, h=150, kind='jar'},
  {x=3700, y=1110, w=130, h=190, kind='jar'},
  {x=4050, y=1150, w=120, h=150, kind='jar'},
  {x=4400, y=1190, w=90,  h=110, kind='jar', brk=true, name='j2', seal=true},  -- tinaja sellada: segundo nombre
  {x=5100, y=900,  w=40,  h=190, kind='wall'},
  {x=5100, y=1090, w=40,  h=210, kind='planks', brk=true, name='tablones'},
  -- 4. La galería seca (a oscuras)
  {x=5140, y=900,  w=3310, h=190, kind='wall'},
  {x=5400, y=1180, w=90,  h=120, kind='rubble', brk=true, name='r1'},          -- derrumbes: caen al acercarte (cap2.lua)
  {x=5600, y=1090, w=170, h=164, kind='crawl', crawl=true},
  {x=6500, y=1090, w=200, h=164, kind='crawl', crawl=true},
  {x=6880, y=1180, w=90,  h=120, kind='rubble', brk=true, name='r2'},
  -- 5. La galería inundada
  {x=8450, y=900,  w=450, h=40,  kind='wall'},
  {x=8560, y=1130, w=340, h=30,  kind='beam', name='tubo'},                    -- caño alto, a contracorriente: tercer nombre
  {x=8900, y=900,  w=500, h=190, kind='wall'},
  -- 6. El arca y el pozo
  {x=9400, y=400,  w=1200, h=400, kind='floor', name='plazaL'},
  {x=10300, y=800, w=300, h=300, kind='wall'},
  {x=10300, y=1100, w=40, h=200, kind='gate', lever='corderos', name='g_pozo'},
  {x=10820, y=400, w=1500, h=1900, kind='floor', name='plazaR'},
  {x=11700, y=-1100, w=300, h=1500, kind='wall'},                              -- límite derecho
}

-- cadenas de las compuertas: solo ceden al golpe fuerte
L.levers = {
  {id='c1', x=7420, y=1215, heavy=true},
  {id='c2', x=8960, y=1215, heavy=true},
}
-- corrientes: v = empuje en px/s (negativo, hacia la izquierda). strong = ni la carrera la vence; id = compuerta que la corta
L.flows = {
  {x0=7500, x1=8100, y0=1100, y1=1300, v=-700, strong=true, id='c1'},
  {x0=8560, x1=8900, y0=1050, y1=1135, v=-520},
  {x0=9000, x1=9350, y0=1100, y1=1300, v=-700, strong=true, id='c2'},
}
L.water = nil
L.waterline = {x0=7200, x1=9400, y=1246}                                       -- solo dibujo
-- oscuridad: fuera de la luz de un farol no se ve
L.dark = {{x0=5180, x1=9380}}
L.lights = {{x=9500, y=1150, r=260}, {x=7260, y=1180, r=150}}

L.hazards = {}
L.back = {}
L.props = {}

L.start = {x=160-D, y=500}
L.checkpoints = {
  {x=160-D, y=500},
  {x=-430,  y=500},
  {x=1130,  y=500},
  {x=2200,  y=500},
  {x=3200,  y=1300, near=300},
  {x=5230,  y=1300},
  {x=7250,  y=1300},
  {x=9440,  y=1300},
  {x=11000, y=400},
}
local SAND, CLUB = {0.5, 0.36, 0.22, 1}, {0.33, 0.38, 0.24, 1}
L.tints = {thug=SAND, club=CLUB}
L.enemies = {
  {x=1960, y=500, kind='halberd', sub='club', tint=CLUB, label='GARROTE', hp=4, minX=1860, maxX=2060},
  {x=3940, y=1300, kind='guard', sub='thug', tint=SAND, label='MATÓN'},
  {x=4780, y=1300, kind='halberd', sub='club', tint=CLUB, label='GARROTE', hp=4},
  {x=6150, y=1300, kind='guard', lamp=true, zone='lg1'},
  {x=7150, y=1300, kind='guard', lamp=true, zone='lg2'},
  {x=9800, y=1300, kind='halberd', sub='twin', side=-1, hp=9, gmax=4, tint={0.27, 0.33, 0.5, 1}, label='BLAS', minX=9430, maxX=10250},
  {x=9980, y=1300, kind='elite', sub='twin', side=1, hp=9, gmax=4, tint={0.52, 0.24, 0.22, 1}, label='GIL', minX=9430, maxX=10250},
}
L.door = {x=11350, y=400}

L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
local function arc(x0, x1, y, hgt, n) for i = 0, n-1 do local t = i/(n-1); L.coins[#L.coins+1] = {x=x0+(x1-x0)*t, y=y-hgt*4*t*(1-t)} end end
row(685-D, 390, 2, 60); row(1225-D, 390, 2, 60)                    -- sobre las mesas
row(1600-D, 460, 4, 60)
row(-285, 390, 2, 60); arc(-170, 90, 400, 50, 4); row(330, 480, 3, 55); row(700, 460, 4, 70)   -- la taberna en llamas
arc(1440, 1680, 380, 50, 4); row(1735, 390, 2, 60)
row(2430, 70, 1, 0); arc(2480, 2680, -60, 60, 4)               -- del poste al altillo
row(2820, -280, 5, 70)
row(3055, 620, 4, 0, 80)                                       -- por la trampilla
arc(3340, 3580, 1120, 40, 4); arc(3640, 3890, 1060, 40, 4); arc(3990, 4230, 1110, 40, 4)
row(4600, 1260, 4, 60)
row(5640, 1280, 3, 50); row(6540, 1280, 3, 55)                 -- bajo los pasos bajos
row(6000, 1260, 3, 60); row(7300, 1230, 2, 50)
row(7620, 1220, 6, 80)                                         -- la galería, cuando amaina
row(8600, 1090, 4, 70)
row(8420, 1240, 3, 50); row(9080, 1220, 4, 70)
row(10710, 1200, 8, 0, -100)                                   -- el pozo
row(10920, 360, 5, 70)

-- Carteles de ayuda (textos en art.lua)
L.hints = {
  {x=330-D, y=430, id='heavy'},
  {x=1420-D, y=430, id='lamp'},
  {x=-380, y=400, id='fire'},
  {x=200,  y=430, id='crawl'},
  {x=2330, y=430, id='beams'},
  {x=4640, y=1230, id='club'},
  {x=5000, y=1230, id='planks'},
  {x=5520, y=1230, id='crawl'},
  {x=7340, y=1230, id='chain'},
  {x=8520, y=1230, id='flow'},
  {x=10640, y=1230, id='wall'},
}
return L
