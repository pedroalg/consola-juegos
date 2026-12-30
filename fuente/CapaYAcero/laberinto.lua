-- El laberinto: nivel de PRUEBA, en gris y fuera de la historia (2.76; rehecho en la 2.77 con salas de formas distintas).
-- Pone a prueba otro tipo de nivel: salas de tamaños muy diferentes que se recorren en cualquier dirección, losas que abren rejas
-- unos segundos, suelos falsos, pocas peleas y cosas escondidas, y un sitio para cada movimiento. No hay flecha de objetivo.
-- Todo lo propio (dibujo en gris, faroles, frascos, autómata) está en capL.lua.
--
-- El nivel se «excava»: L.rooms son los huecos (salas, pozos, pasos) y los sólidos son todo lo demás, calculados al final.
-- Para cambiar el plano basta con tocar los rectángulos {nombre, x0, y0, x1, y1} (el suelo de una sala es su y1).
local L = {}
L.theme = 'gris'
L.story = 'capL'
L.sala = true
L.sub = 'prueba de nivel con salas, losas y secretos'
L.heavy = true
L.soltura = true
L.width = 9060
L.height = 3040
L.camMinX = 0
L.killY = 3500
L.camMinY = -600
L.top = -700
L.camMaxY = 2320
L.camFeet = 470
L.waveDrop = 150
L.indoor = {{-400, 9600}}

L.rooms = {
  -- las buhardillas: encima de todo; se sube por un hueco del techo de la galería y se sale cayendo al balcón del capitán
  {'Las buhardillas', 300, -460, 5600, 40},
  {'', 860, 40, 1020, 240},
  {'', 5400, 40, 5560, 100},
  {'Inicio', 300, 1000, 1100, 1300},
  {'', 1100, 1180, 1360, 1300},                       -- las tres rejas de la salida
  {'La puerta', 1360, 1060, 1700, 1300},
  {'El patinillo', 300, 520, 490, 1000},              -- se trepa entre los dos muros
  {'La galería', 300, 240, 3000, 520},
  {'', 3000, 400, 3060, 520},                         -- reja de losa
  {'', 1500, 520, 1660, 700},                         -- bajo el suelo falso
  {'El cuarto secreto', 1300, 700, 1900, 960},
  {'', 1900, 840, 1960, 960},                         -- reja del cuarto secreto
  {'El pozo', 1960, 620, 2900, 1700},
  {'', 900, 1300, 1060, 1400},                        -- hueco del suelo del inicio
  {'El corredor bajo', 500, 1400, 1960, 1700},
  {'La antesala', 3060, 240, 3700, 520},
  {'', 3300, 520, 3460, 700},
  {'El cuarto del paso', 3060, 700, 3640, 960},
  {'', 2900, 840, 3060, 960},
  {'La gran sala', 3700, 100, 5600, 900},
  {'', 5600, 400, 5660, 520},                         -- reja del capitán
  {'La sala del capitán', 5660, 240, 6500, 520},
  {'', 5600, 780, 5660, 900},
  {'La sala de guardia', 5660, 640, 6500, 900},
  {'', 5700, 900, 5860, 1000},
  {'La torre', 5660, 1000, 6500, 1700},
  {'', 4540, 900, 4700, 1000},
  {'La cornisa', 3200, 1000, 4700, 1300},
  {'', 2900, 1180, 3200, 1300},
  {'El foso', 2900, 1400, 5660, 1700},
  {'', 3300, 1700, 4240, 1800}, {'', 4500, 1700, 5100, 1800}, {'', 5750, 1700, 5910, 1800},
  {'El sótano', 2600, 1800, 6500, 2060},
  {'', 6500, 1940, 6560, 2060},
  -- las catacumbas: se baja por el fondo del sótano y se sale trepando hasta el corredor bajo
  {'', 2640, 2060, 2800, 2200},
  {'El osario', 1900, 2200, 3000, 2560},
  {'La grieta', 900, 2200, 1900, 2900},
  {'La cripta', 300, 2560, 900, 2860},
  {'', 300, 2100, 490, 2560},
  {'El paso del carcelero', 300, 1840, 1100, 2100},
  {'', 760, 1700, 900, 1840},
  {'La cisterna', 6560, 1700, 7900, 2060},
  {'El aljibe', 7900, 1000, 9000, 2060},
  {'', 8810, 900, 9000, 1000},                        -- por aquí se sale trepando al desván
  {'El desván', 6560, 560, 9000, 900},
  {'', 6500, 780, 6560, 900},
}
local function gate(x, feet, t) t.x, t.y, t.w, t.h, t.kind = x, feet - 120, 40, 120, 'gate'; return t end
local function ledge(x0, x1, y, name) return {x=x0, y=y, w=x1 - x0, h=16, kind='none', gris=true, oneway=true, name=name} end
-- lo que se añade a lo excavado: rejas, repisas (oneway), pilares, viga y tablas sueltas
L.extra = {
  gate(1110, 1300, {lever='salida', name='g_salida'}), gate(1170, 1300, {lever='salida2'}), gate(1230, 1300, {lever='salida3'}), gate(1290, 1300, {lever='salida4'}),
  ledge(860, 1020, 380), ledge(860, 1020, 240), ledge(860, 1020, 100),                -- la subida a las buhardillas
  gate(640, 2100, {lever='atajo2'}),                                                  -- solo se abre viniendo de la cripta
  {x=900, y=2860, w=520, h=40, kind='none', gris=true, name='anden'},                 -- la grieta: donde deja la maroma
  {x=490, y=2560, w=60, h=180, kind='none', gris=true, name='pilar'},                 -- la cripta: entre él y el muro se trepa
  ledge(760, 900, 1960),
  gate(3010, 520, {lever='losa1', timed=true, name='g_losa'}),
  gate(1910, 960, {lever='sec', name='g_sec'}),
  gate(5610, 520, {lever='e', name='g_cap'}),
  gate(6510, 900, {lever='atajo', name='g_atajo'}),                                   -- solo se abre desde el desván: un atajo de vuelta
  {x=1500, y=520, w=160, h=16, kind='crumble', oneway=true, crumble=true, name='falso'},
  ledge(900, 1060, 1540, 'paso'),                                                     -- para volver a subir al inicio
  -- el pozo: dos balcones, un palo entre ellos y repisas para subir desde el fondo
  ledge(1960, 2170, 960, 'balcon1'), ledge(2690, 2900, 960, 'balcon2'), ledge(2730, 2900, 1300, 'balcon3'),
  ledge(2200, 2370, 1552), ledge(1980, 2150, 1404), ledge(2200, 2370, 1256), ledge(2400, 2570, 1108),
  ledge(3300, 3460, 800, 'escalon'),                                                  -- el cuarto del paso: para alcanzar el hueco
  -- la gran sala: balcón de la tirolina, repisas para volver a él y balcón del capitán
  ledge(3700, 3980, 520, 'balconT'), ledge(3720, 3880, 773), ledge(3720, 3880, 646), ledge(5320, 5600, 520, 'balconC'),
  -- la torre: balcón bajo el hueco, pilar (entre él y el muro se trepa) 
  ledge(5660, 6000, 1240, 'balconG'),
  {x=6250, y=1240, w=60, h=340, kind='none', gris=true, name='pilar'},
  -- la cisterna: dos poyos y, entre ellos, tablas que se hunden sobre las púas
  {x=6720, y=1960, w=80, h=100, kind='none', gris=true, name='poyo'}, {x=7700, y=1960, w=80, h=100, kind='none', gris=true, name='poyo'},
  -- el aljibe: repisas en zigzag, dos balcones con un palo en medio y un pilar que cuelga del techo (entre él y el muro se trepa)
  ledge(8140, 8310, 1912), ledge(7920, 8090, 1764), ledge(8140, 8310, 1616), ledge(7920, 8090, 1468),
  ledge(7900, 8070, 1320, 'balconA1'), ledge(8590, 9000, 1320, 'balconA2'),
  {x=8750, y=1000, w=60, h=200, kind='none', gris=true, name='pilar'},
  -- el foso: viga sobre el segundo hueco
  {x=4500, y=1700, w=600, h=14, kind='none', gris=true, beam=true, oneway=true, name='viga'},
}
for i = 0, 8 do L.extra[#L.extra+1] = {x=6800 + i*100, y=1960, w=100, h=16, kind='crumble', oneway=true, crumble=true} end
L.bars = {{x=2460, y=710, rigid=true}, {x=3590, y=1450, rigid=true, piece='iron'}, {x=3920, y=1450, rigid=true, piece='iron'}, {x=8360, y=1070, rigid=true},
  {x=1590, y=-210, rigid=true, piece='iron'}, {x=1920, y=-210, rigid=true, piece='iron'}}
L.cornisas = {{3470, 4230, 1110, stone=true}}
L.tiros = {{3992, 442, 4500, 700, b0=520, b1=900}, {1888, 2482, 1450, 2700, b0=2560, b1=2860}}
L.toldos = {{x=5080, y=860, w=200}, {x=3560, y=0, w=200}, {x=4330, y=0, w=200}}
L.tapices = {{x=6030, y=1160, w=150, h=540}}

L.plates = {{x=700, y=520, w=70, id='losa1', time=9.5}, {x=3125, y=520, w=70, id='losa1', time=9.5}}
L.levers = {{x=6400, y=470, id='salida'}, {x=1840, y=910, id='sec'}, {x=8560, y=850, id='e'}, {x=6700, y=850, id='atajo'},
  {x=3290, y=1250, id='salida2'}, {x=400, y=2810, id='salida3'}, {x=580, y=2050, id='atajo2'}, {x=5250, y=-10, id='salida4'}}
L.hazards = {
  {x=1340, y=16, w=860, h=24}, {x=3500, y=16, w=550, h=24}, {x=4270, y=16, w=550, h=24},   -- las buhardillas
  {x=1100, y=496, w=130, h=24},                                       -- la galería
  {x=3500, y=1276, w=700, h=24},                                      -- bajo la cornisa
  {x=2850, y=2036, w=130, h=24}, {x=4700, y=2036, w=130, h=24},       -- el sótano
  {x=1440, y=2876, w=460, h=24},                                      -- la grieta
  {x=6800, y=2036, w=900, h=24},                                      -- la cisterna
  {x=7420, y=876, w=130, h=24},                                       -- el desván
}
L.traps = {
  {kind='pendulum', x=2500, y=-190, len=200, T=2.4}, {kind='pendulum', x=2800, y=-190, len=200, T=2.4, ph=0.33}, {kind='pendulum', x=3100, y=-190, len=200, T=2.4, ph=0.66},
  {kind='pendulum', x=1950, y=290, len=200, T=3.0},
  {kind='pendulum', x=2500, y=290, len=200, T=3.0, ph=0.5},
  {kind='pendulum', x=3150, y=1830, len=200, T=2.8},
  {kind='pendulum', x=4300, y=1830, len=200, T=2.8, ph=0.4},
  {kind='pendulum', x=7050, y=670, len=200, T=2.6},
  {kind='pendulum', x=7800, y=670, len=200, T=3.2, ph=0.3},
  {kind='darts', x=540, y=1658, dir=1, T=2.8},
  {kind='darts', x=4670, y=1258, dir=-1, T=2.6},
}
L.enemies = {
  {x=1180, y=40, kind='guard', minX=1060, maxX=1300, tag='guardia'},
  {x=5100, y=40, kind='halberd', minX=4950, maxX=5380, tag='alférez'},
  {x=1500, y=1700, kind='guard', minX=1150, maxX=1900, tag='guardia'},
  {x=4800, y=900, kind='halberd', minX=4760, maxX=5040, tag='alabardero'},
  {x=5400, y=2060, kind='guard', minX=5150, maxX=6150, tag='guardia'},
  {x=8150, y=900, kind='guard', minX=7950, maxX=8450, tag='guardia'},
  {x=5350, y=1700, kind='guard', minX=5150, maxX=5600, tag='guardia'},
  {x=6250, y=900, kind='guard', minX=5900, maxX=6450, tag='guardia'},
  {x=2300, y=2560, kind='guard', minX=1960, maxX=2600, tag='guardia'},
  {x=700, y=2860, kind='halberd', minX=600, maxX=1250, tag='carcelero'},
  {x=6000, y=520, kind='guard', sc=1.15, minX=5700, maxX=6330, tag='capitán'},
}
L.faroles = {{x=600, y=1300}, {x=3560, y=520}, {x=2600, y=1700}, {x=5500, y=900}, {x=6150, y=900}, {x=5300, y=1700}, {x=4000, y=2060}, {x=7850, y=2060}, {x=8650, y=900}, {x=2500, y=2560}, {x=1050, y=2860}, {x=980, y=2100}, {x=1100, y=40}, {x=4900, y=40}}
L.frascos = {{x=1400, y=960}, {x=2950, y=2560}, {x=1050, y=2100}}
L.checkpoints = {{x=600, y=1300, ride='-'}}                           -- el juego solo usa el primero; capL lo va moviendo
L.start = {x=600, y=1300}
L.door = {x=1550, y=1300}
L.props, L.back, L.hints = {}, {}, {}
L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(395, 900, 4, 0, -90); row(1300, 480, 2, 80); row(2150, 480, 3, 90); row(1700, 920, 2, 70); row(2460, 640, 1, 0); row(2285, 1500, 1, 0); row(2065, 1350, 1, 0)
row(1200, 1660, 3, 90); row(3200, 920, 2, 80); row(4100, 560, 3, 130, 66); row(5180, 700, 1, 0); row(5800, 480, 3, 90); row(5900, 860, 3, 90)
row(3590, 1530, 2, 330); row(4600, 1650, 5, 100); row(3700, 1040, 3, 150); row(4480, 1260, 1, 0); row(6405, 1500, 3, 0, -110); row(6105, 1300, 3, 0, 130)
row(6850, 1900, 9, 100); row(8225, 1860, 1, 0); row(8005, 1712, 1, 0); row(8225, 1564, 1, 0); row(8005, 1416, 1, 0); row(8360, 1010, 1, 0); row(8905, 1250, 3, 0, -100); row(7200, 860, 3, 90)
row(1590, -130, 2, 330); row(2400, 0, 3, 250); row(3660, -200, 2, 770); row(940, 330, 3, 0, -140); row(600, 0, 3, 80)
row(2100, 2520, 4, 100); row(1780, 2600, 4, -100, 50); row(395, 2500, 4, 0, -100); row(700, 2060, 2, 80)
row(3300, 2020, 4, 100); row(5000, 2020, 4, 90); row(6200, 2020, 2, 80)

---------------------------------------------------------------- de los huecos a los sólidos
do
  local xs, ys, sx, sy = {0, L.width}, {L.top or 0, L.height}, {}, {}
  for _, r in ipairs(L.rooms) do xs[#xs+1] = r[2]; xs[#xs+1] = r[4]; ys[#ys+1] = r[3]; ys[#ys+1] = r[5] end
  local function uniq(t) table.sort(t); local o = {}; for _, v in ipairs(t) do if o[#o] ~= v then o[#o+1] = v end end return o end
  xs, ys = uniq(xs), uniq(ys)
  local function empty(i, j)
    local x, y = (xs[i] + xs[i+1])/2, (ys[j] + ys[j+1])/2
    for _, r in ipairs(L.rooms) do if x > r[2] and x < r[4] and y > r[3] and y < r[5] then return true end end
    return false
  end
  local S, open, lips = {}, {}, {}
  for j = 1, #ys - 1 do
    local i, runs = 1, {}
    while i < #xs do
      if empty(i, j) then i = i + 1
      else
        local i0 = i
        while i < #xs and not empty(i, j) do i = i + 1 end
        runs[#runs+1] = {xs[i0], xs[i]}
      end
    end
    -- cada tramo macizo se une al de la franja de arriba si ocupa lo mismo
    local now = {}
    for _, r in ipairs(runs) do
      local key = r[1]..':'..r[2]
      local s = open[key]
      if s then s.h = ys[j+1] - s.y else s = {x=r[1], y=ys[j], w=r[2] - r[1], h=ys[j+1] - ys[j], kind='none', gris=true}; S[#S+1] = s end
      now[key] = s
    end
    open = now
    -- bordes de suelo (para el filo claro): macizo con hueco encima
    if j > 1 then for i = 1, #xs - 1 do if not empty(i, j) and empty(i, j-1) then lips[#lips+1] = {xs[i], xs[i+1], ys[j]} end end end
  end
  S[#S+1] = {x=-300, y=L.top - 200, w=300, h=L.height - L.top + 400, kind='none'}; S[#S+1] = {x=L.width, y=L.top - 200, w=300, h=L.height - L.top + 400, kind='none'}
  for _, s in ipairs(L.extra) do S[#S+1] = s end
  L.solids, L.lips = S, lips
end
return L
