-- Capítulo 11: La marea (guion y dibujo propio en capmarea.lua). Desde la 2.82 es un nivel por salas (salas.lua), como el Alcázar:
-- el molino de mareas de las salinas, el galeón varado y la torre almenara, en corte, que se recorren en cualquier dirección.
--   abajo (suelo 2400), lo que inunda la marea: cárcavos del molino · dársena · estero · bodega del galeón · caño de la torre
--   molino:  pajar (1500, inicio) · granero de la sal (1500) · tejado (960) · sala de las muelas (1960) · engranajes (1960) · pozo de la noria
--   fuera:   salinas (1780) · cubierta del galeón (1680), con la batería (2000), la cámara (1680), la toldilla (1340) y la arboladura
--   torre:   azotea (1160) y escalera por dentro
-- La barca está en la dársena, tras tres compuertas: I en los engranajes, II en la cámara del galeón, III en lo alto de la torre.
-- La marea (C.tt en capmarea.lua) sube y baja sola: con marea baja se corre por abajo; con marea alta las balsas suben.
local SA = require 'salas'
local L = {}
L.theme = 'marea'
L.story = 'capmarea'
L.soltura = true
L.heavy = true
L.outro = 'Continuará en el capítulo 12: La sierra'
L.width = 9600
L.height = 2700
L.top = 200
L.killY = 3200
L.camMinX = 0
L.camMinY = 260
L.camMaxY = 1900
L.camFeet = 480
L.waveDrop = 150
L.water = 2440
L.waterRooms = true                                       -- el agua la pinta capmarea.lua, dentro de cada sala
L.tide = {low=2440, high=2250}

-- {nombre, x0, y0, x1, y1, fondo}; «cielo» = al aire libre
L.rooms = {
  {'El pajar de Esperanza', 360, 1200, 1300, 1500, 'pajar'},
  {'', 1300, 1380, 1400, 1500},
  {'El granero de la sal', 1400, 1060, 3000, 1500, 'granero'},
  {'', 1600, 960, 1760, 1060},                            -- al tejado
  {'El tejado del molino', 360, 200, 3100, 960, 'cielo'},
  {'', 2440, 1500, 2600, 1620},                           -- a las muelas
  {'', 3000, 1380, 3100, 1500},                           -- al balcón de las salinas
  {'La sala de las muelas', 1500, 1620, 3000, 1960, 'muelas'},
  {'', 1400, 1840, 1500, 1960},                           -- reja A
  {'Los engranajes', 760, 1600, 1400, 1960, 'engranajes'},
  {'El pozo de la noria', 420, 1600, 760, 2400, 'pozo'},
  {'', 2700, 1960, 2860, 2040},                           -- a los cárcavos
  {'Los cárcavos', 760, 2040, 3000, 2400, 'carcavos'},
  {'', 3000, 1840, 3620, 1960, 'paso'},                   -- las tres compuertas
  {'La dársena', 3620, 1860, 5240, 2400, 'darsena'},
  {'', 5240, 2280, 5300, 2400},                           -- la reja del estero
  {'Las salinas', 3100, 200, 5300, 1780, 'cielo'},
  {'El estero', 5300, 200, 5960, 2400, 'cielo'},
  {'El galeón varado', 5960, 200, 7600, 1680, 'cielo'},
  {'La toldilla', 7600, 200, 8400, 1340, 'cielo'},
  {'', 7600, 1560, 7660, 1680},                           -- reja B
  {'La cámara del galeón', 7660, 1420, 8340, 1680, 'camara'},
  {'', 7740, 1680, 7900, 1760},                           -- de la batería a la cámara
  {'', 6200, 1680, 6360, 1760},                           -- de la cubierta a la batería
  {'La batería', 6020, 1760, 7960, 2000, 'bateria'},
  {'', 7300, 2000, 7460, 2080},                           -- de la batería a la bodega
  {'', 5960, 2280, 6020, 2400},
  {'La bodega inundada', 6020, 2080, 8340, 2400, 'bodega'},
  {'', 8340, 2280, 8400, 2400},
  {'El caño de la torre', 8400, 200, 8860, 2400, 'cielo'},
  {'', 8860, 2280, 8940, 2400},
  {'La torre almenara', 8940, 1240, 9400, 2400, 'torre'},
  {'', 9240, 1160, 9400, 1240},
  {'La azotea de la torre', 8860, 200, 9600, 1160, 'cielo'},
}
-- tramos que inunda la marea {x0, x1}: por debajo de y=2040
L.tidal = {{420, 3000}, {3620, 8860}, {8860, 9400}}
L.tidalY = 1990
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x, feet - 120, 40, 120, 'gate'; return t end
local function tabla(x0, x1, y, name, o) local s = {x=x0, y=y, w=x1 - x0, h=16, kind='none', tabla=true, oneway=true, name=name}; for k, v in pairs(o or {}) do s[k] = v end return s end
local function balsa(x, name) return {x=x, y=2388, w=150, h=14, kind='none', oneway=true, name=name, float=true, move={dx=0, dy=0, T=1}} end
local function pila(x0, x1, y, k) return {x=x0, y=y, w=x1 - x0, h=18, kind='none', oneway=true, pila=k} end       -- refugio sobre pilotes: se pasa por debajo
L.extra = {
  gate(3130, 1960, {lever='c1', name='g_I'}), gate(3290, 1960, {lever='c2', name='g_II'}), gate(3450, 1960, {lever='c3', name='g_III'}),
  gate(1430, 1960, {lever='atA', name='g_A'}), gate(7610, 1680, {lever='atB', name='g_B'}), gate(5250, 2400, {lever='todas', name='g_est'}),
  -- el granero: montones de sal y el altillo por el que se sale al tejado
  {x=1960, y=1440, w=260, h=60, kind='none', sal=true}, {x=2760, y=1440, w=150, h=60, kind='none', sal=true},
  tabla(1440, 1590, 1350), tabla(1610, 1685, 1215),
  -- del granero a las muelas y vuelta (la tabla deja libre medio hueco)
  tabla(2300, 2430, 1815), tabla(2440, 2520, 1740),
  -- del balcón del granero a las salinas
  tabla(3100, 3330, 1500, 'balcon'), tabla(3330, 3480, 1640),
  -- de las muelas a los cárcavos
  tabla(2780, 2860, 2150), pila(2560, 2760, 2240, 'arco'),
  -- los cárcavos: poyos donde no llega la cabeza del agua
  pila(1900, 2100, 2240, 'arco'), pila(1240, 1440, 2240, 'arco'),
  -- el pozo de la noria: la balsa
  balsa(520, 'balsa1'),
  -- la dársena: el muelle por el que se baja de las compuertas, dos pontones y la barca
  {x=3620, y=2160, w=420, h=240, kind='none', pila='muelle', name='muelle'}, tabla(3620, 3760, 2050),
  pila(4420, 4640, 2240, 'ponton'), pila(4900, 5090, 2240, 'ponton'),
  -- el estero: subir a un lado y a otro
  balsa(5560, 'balsa2'), tabla(5300, 5420, 2060), tabla(5300, 5420, 1920), tabla(5840, 5960, 2060), tabla(5840, 5960, 1920), tabla(5840, 5960, 1800),
  -- la bodega: la carga que asoma
  pila(6420, 6620, 2240, 'carga'), pila(7320, 7460, 2240, 'carga'), pila(7920, 8100, 2240, 'carga'),
  -- la batería: bajo cada escotilla
  tabla(6200, 6280, 1870), tabla(7740, 7820, 1870),
  -- la arboladura
  tabla(6440, 6620, 1530, nil, {verga=true}), tabla(6650, 6830, 1385, nil, {verga=true}), tabla(7420, 7590, 1385, nil, {verga=true}),
  tabla(7250, 7410, 1190, nil, {verga=true}), tabla(7430, 7590, 1040, nil, {verga=true}), tabla(7250, 7410, 890, nil, {verga=true}), tabla(7420, 7620, 740, 'cofa', {cofa=true}),
  -- el caño: la balsa y la escala de popa hasta la toldilla
  balsa(8560, 'balsa3'), tabla(8400, 8500, 2060), tabla(8400, 8500, 1920), tabla(8400, 8500, 1775), tabla(8400, 8500, 1630), tabla(8400, 8500, 1485),
  -- la torre por dentro
  tabla(9220, 9400, 2255), tabla(8940, 9120, 2110), tabla(9220, 9400, 1965), tabla(8940, 9250, 1820, 'cuerpo'), tabla(9220, 9400, 1675), tabla(8940, 9120, 1530), tabla(9320, 9400, 1385),
}
L.hooks = {{x=5560, y=1340, len=270}}
L.bars = {{x=7000, y=1165, rigid=true, piece='spar'}, {x=7270, y=1165, rigid=true, piece='spar'}}
L.tiros = {{7630, 662, 8980, 1085, b0=740, b1=1160}, {3060, 890, 4400, 1690, b0=960, b1=1780}}
L.cornisas, L.tapices = {}, {}
L.levers = {{x=1060, y=1910, id='c1'}, {x=1330, y=1910, id='atA'}, {x=8240, y=1630, id='c2'}, {x=7720, y=1630, id='atB'}, {x=9060, y=1110, id='c3'}}
L.traps, L.plates, L.hazards, L.props, L.hints, L.back = {}, {}, {}, {}, {}, {}
L.frascos = {{x=600, y=960}, {x=6160, y=2400}}
L.start = {x=620, y=1500}
L.door = {x=4000, y=6000}
L.checkpoints = {{x=620, y=1500, ride='-'}}               -- solo el primero; capmarea lo va moviendo (L.cps)
L.cps = {{620, 1500}, {2900, 1500}, {2000, 1960}, {2660, 2240}, {5160, 2400}, {900, 1960}, {3560, 1780}, {5180, 1780}, {6080, 1680}, {6700, 2000}, {8000, 1680}, {7800, 1340}, {9000, 1160}, {9060, 1820}, {3060, 1960}, {3850, 2160}, {1900, 960}}
L.enemies = {
  -- el molino
  {x=1000, y=1500, kind='guard', minX=800, maxX=1280}, {x=1850, y=1500, kind='guard', minX=1450, maxX=1940}, {x=2350, y=1500, kind='halberd', minX=2240, maxX=2430},
  {x=1700, y=1960, kind='halberd', minX=1560, maxX=2250}, {x=2050, y=1960, kind='guard', minX=1560, maxX=2250}, {x=1180, y=1960, kind='guard', minX=800, maxX=1380},
  {x=2350, y=2400, kind='guard', minX=2120, maxX=2540}, {x=1650, y=2400, kind='guard', minX=1460, maxX=1880},
  {x=2500, y=960, kind='sailor', minX=2200, maxX=2950},
  -- las salinas
  {x=3900, y=1780, kind='guard', minX=3560, maxX=4300}, {x=4300, y=1780, kind='halberd', minX=3800, maxX=4700}, {x=4750, y=1780, kind='guard', minX=4400, maxX=5200}, {x=5000, y=1780, kind='sailor', minX=4600, maxX=5240},
  -- el galeón
  {x=6750, y=1680, kind='guard', minX=6400, maxX=7500}, {x=7200, y=1680, kind='sailor', minX=6500, maxX=7560},
  {x=6600, y=2000, kind='halberd', minX=6400, maxX=7260}, {x=7050, y=2000, kind='guard', minX=6400, maxX=7260}, {x=7650, y=2000, kind='guard', minX=7500, maxX=7900},
  {x=6900, y=2400, kind='guard', minX=6640, maxX=7300}, {x=7650, y=2400, kind='guard', minX=7480, maxX=7900},
  {x=8060, y=1680, kind='elite', sub='espada', hp=6, gmax=4, skin='contra', zone='camara', minX=7700, maxX=8320},
  {x=8100, y=1340, kind='sailor', minX=7700, maxX=8360},
  -- la torre
  {x=9060, y=1820, kind='halberd', minX=8960, maxX=9230}, {x=9200, y=2400, kind='guard', minX=8960, maxX=9380}, {x=9150, y=1160, kind='guard', minX=8900, maxX=9230},
}
L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x + i*dx, y=y + i*(dy or 0)} end end
row(760, 1460, 3, 70); row(1480, 1460, 4, 70); row(2000, 1380, 3, 70); row(2660, 1460, 2, 60); row(1500, 1310, 1, 0); row(1640, 1175, 1, 0); row(1900, 920, 4, 80); row(2700, 920, 3, 70); row(700, 920, 2, 60)
row(1600, 1920, 5, 80); row(820, 1920, 3, 70); row(1290, 2200, 2, 60); row(1960, 2200, 2, 60); row(1500, 2360, 5, 70); row(2150, 2360, 5, 70); row(590, 2190, 3, 0, -80)
row(3200, 1460, 2, 60); row(3700, 1740, 5, 90); row(4500, 1740, 5, 90); row(5600, 1640, 3, 90, 20); row(5600, 2360, 3, 70); row(3160, 890, 8, 150, 90)
row(6420, 1640, 5, 80); row(6530, 1490, 1, 0); row(6740, 1345, 1, 0); row(7000, 1275, 2, 270); row(7330, 1150, 1, 0); row(7510, 1000, 1, 0); row(7330, 850, 1, 0); row(7520, 700, 1, 0)
row(7700, 1300, 5, 80); row(7740, 740, 8, 150, 47); row(6450, 1960, 5, 80); row(7800, 1640, 4, 70); row(6490, 2200, 2, 60); row(7960, 2200, 2, 60); row(6680, 2360, 5, 90)
row(9310, 2215, 1, 0); row(9030, 2070, 1, 0); row(9310, 1925, 1, 0); row(9310, 1635, 1, 0); row(9030, 1490, 1, 0); row(8480, 2360, 4, 80); row(3700, 2120, 4, 70); row(4480, 2200, 2, 70); row(4950, 2200, 2, 70)
SA.carve(L)
return L
