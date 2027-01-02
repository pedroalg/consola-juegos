-- AMBIENTES: cada tema describe el cielo y los planos de fondo. Un nivel elige el suyo con L.theme.
-- Los planos se componen solos con edificios del kit; "mix" reparte qué se construye y con qué peso.
-- painting: lámina pintada (img/*.jpg) que hace de cielo y de horizonte; sustituye al sol, las nubes, las
-- cordilleras y el primer plano de layers, que solo se dibujan si falta la imagen.
-- Opciones de un tema: sky, sun (moon=true para luna), stars, cloud, birds, ridges (cordilleras), layers,
-- water (lámina de agua tras un plano), front (bruma y siluetas), particles (embers, snow, mist, dust),
-- lightning, rim (color del contraluz), shade (luz del plano de juego), colors (cambia colores del kit), snow.
local T = {
  villa = {
    painting = 'fondo_villa',
    sky = {{0, 0.02, 0.02, 0.075}, {0.34, 0.075, 0.045, 0.17}, {0.56, 0.23, 0.08, 0.23},
           {0.72, 0.55, 0.16, 0.18}, {0.85, 0.88, 0.36, 0.15}, {1, 0.97, 0.56, 0.24}},
    sun = {x=0.7, y=588},
    ridges = {{base=575, par=0.04, vpar=0.03, col={0.3, 0.12, 0.24}, veil={0.85, 0.33, 0.2, 0.4}}},
    particles = 'embers', rim = {1, 0.55, 0.3}, shade = 0.6, music = 'tejados',
    layers = {
      {par=0.10, base=612, scale=0.30, shade=0.9, depth=0.78, haze={0.64, 0.27, 0.26}, lod=0, seed=11, chunks=3, ch=400, dpi=1,
       h=430, jitter=110, mix={{'house', 5}, {'tower', 1.3}, {'church', 0.9}, {'domed', 0.7}, {'palace', 0.5}, {'trees', 1.1}},
       veil={0.95, 0.36, 0.18, 0.30}, fog={0.75, 0.36, 0.34, 0.36}, glow=0.5},
      {par=0.26, base=694, scale=0.5, shade=0.74, depth=0.48, haze={0.40, 0.17, 0.30}, lod=1, seed=23, chunks=3, ch=600, dpi=1.25,
       h=440, jitter=90, mix={{'house', 5}, {'tower', 1.1}, {'church', 0.8}, {'domed', 0.5}, {'palace', 0.7}, {'trees', 1.4}},
       veil={0.42, 0.17, 0.33, 0.30}, fog={0.42, 0.26, 0.44, 0.4}, glow=0.8, smoke=true},
      {par=0.52, base=828, scale=0.8, shade=0.46, depth=0.15, haze={0.15, 0.08, 0.2}, lod=1, seed=37, chunks=3, ch=780, dpi=1.5,
       h=400, jitter=70, mix={{'house', 5}, {'tower', 0.7}, {'church', 0.5}, {'palace', 0.5}, {'trees', 1.2}},
       veil={0.09, 0.05, 0.16, 0.42}, fog={0.26, 0.19, 0.36, 0.42}, glow=1, smoke=true},
    },
  },
  -- Puerto al amanecer: luz fría y dorada, la ciudad al otro lado del río y barcos fondeados
  arenal = {
    painting = 'fondo_arenal', sheets = {'puerto', 'casco', 'arenal2'},
    sky = {{0, 0.10, 0.17, 0.30}, {0.35, 0.22, 0.34, 0.47}, {0.6, 0.52, 0.52, 0.56},
           {0.76, 0.88, 0.66, 0.52}, {0.9, 1.0, 0.82, 0.56}, {1, 1.0, 0.9, 0.7}},
    stars = false,
    sun = {x=0.3, y=560, r=70, glow={1, 0.72, 0.35, 0.6}, col={1, 0.86, 0.6}, core={1, 0.96, 0.82}},
    cloud = {dark={0.36, 0.38, 0.5, 0.45}, lit={1, 0.7, 0.55, 0.4}},
    ridges = {{base=590, par=0.03, vpar=0.02, col={0.42, 0.47, 0.6}, amp=0.5, edge={1, 0.85, 0.7, 0.25}, veil={1, 0.8, 0.6, 0.3}}},
    water = {after=1, y=612, vpar=0.05, top={0.62, 0.6, 0.6}, bottom={0.13, 0.25, 0.34}, spark={1, 0.92, 0.75}},
    rim = {1, 0.84, 0.58}, shade = 0.78, particles = 'mist', music = 'arenal', ambient = 'waves',
    front = {fog={0.8, 0.82, 0.9, 0.22}, silhouettes=false},
    layers = {
      {par=0.08, base=606, scale=0.26, shade=0.95, depth=0.8, haze={0.6, 0.6, 0.7}, lod=0, seed=41, chunks=3, ch=330, dpi=1,
       h=420, jitter=60, mix={{'house', 5}, {'tower', 1.5}, {'church', 1}, {'domed', 0.8}, {'palace', 0.6}, {'trees', 0.8}},
       veil={1, 0.82, 0.62, 0.28}, fog={0.9, 0.86, 0.86, 0.4}, glow=0.25, massY=-20},
      {par=0.2, base=640, scale=0.42, shade=0.8, depth=0.5, haze={0.5, 0.56, 0.68}, lod=1, seed=52, chunks=3, ch=420, dpi=1.25,
       h=520, jitter=14, mix={{'ship', 1}}, mass=false,
       veil={0.7, 0.72, 0.8, 0.2}, fog={0.85, 0.85, 0.9, 0.42}, glow=0.4},
      {par=0.45, base=700, scale=0.72, shade=0.5, depth=0.2, haze={0.3, 0.36, 0.48}, lod=1, seed=63, chunks=3, ch=640, dpi=1.5,
       h=560, jitter=16, mix={{'ship', 1}}, mass=false,
       veil={0.5, 0.56, 0.66, 0.16}, fog={0.8, 0.82, 0.9, 0.3}, glow=0.6},
    },
  },
  -- Palacio de noche: muros oscuros, ventanales con luna, columnas y polvo en la luz de las velas
  alcazar = {
    painting = 'fondo_alcazar', sheets = {'obrador', 'cocinas', 'minas'},
    sky = {{0, 0.03, 0.02, 0.05}, {0.6, 0.07, 0.04, 0.07}, {1, 0.12, 0.07, 0.07}},
    stars = false, birds = false, cloud = false,
    rim = {1, 0.78, 0.45}, shade = 0.74, particles = 'dust', music = 'alcazar',
    front = {fog={0.3, 0.2, 0.2, 0.12}, silhouettes=false},
    colors = {stone={0.44, 0.38, 0.38}, trim={0.62, 0.55, 0.5}},
    layers = {
      {par=0.2, vpar=0.06, base=640, scale=0.7, shade=0.5, depth=0.22, haze={0.07, 0.05, 0.11}, lod=1, seed=71, chunks=3, ch=780, dpi=1.25,
       h=560, jitter=0, mix={{'gwindow', 2}, {'drape', 1}}, mass='damask', massY=-3000,
       veil={0.05, 0.03, 0.08, 0.3}, fog={0.25, 0.2, 0.32, 0.14}, glow=0.9},
      {par=0.5, vpar=0.1, base=700, scale=0.85, shade=0.4, depth=0.08, haze={0.06, 0.04, 0.09}, lod=1, seed=82, chunks=3, ch=800, dpi=1.5,
       h=860, jitter=0, mix={{'pcolumn', 1}}, mass=false,
       veil={0.05, 0.03, 0.08, 0.2}, fog={0.3, 0.2, 0.2, 0.12}, glow=1},
    },
  },
  -- Sierra en ventisca: cielo plomizo, cumbres nevadas, pinares, relámpagos y nieve al viento
  sierra = {
    painting = 'fondo_sierra',
    sky = {{0, 0.04, 0.06, 0.11}, {0.4, 0.11, 0.15, 0.23}, {0.75, 0.24, 0.29, 0.38}, {1, 0.36, 0.4, 0.48}},
    stars = false, birds = false,
    cloud = {dark={0.06, 0.08, 0.13, 0.7}, lit={0.5, 0.56, 0.68, 0.3}},
    ridges = {
      {base=560, par=0.02, vpar=0.012, col={0.2, 0.25, 0.36}, amp=2.6, snow=150, seed=3, edge={0.8, 0.88, 1, 0.3}, veil={0.4, 0.46, 0.58, 0.35}},
      {base=660, par=0.05, vpar=0.03, col={0.12, 0.16, 0.25}, amp=1.7, snow=120, seed=8, edge={0.7, 0.8, 1, 0.25}, veil={0.3, 0.36, 0.48, 0.3}},
    },
    lightning = true, snow = true, particles = 'snow',
    rim = {0.75, 0.86, 1}, shade = 0.62, music = 'monasterio', ambient = 'wind',
    colors = {leaf={0.1, 0.19, 0.17}, tile={0.36, 0.33, 0.38}, stone={0.42, 0.43, 0.5}, plaster2={0.46, 0.44, 0.46}},
    front = {fog={0.7, 0.76, 0.88, 0.22}, silhouettes=false},
    layers = {
      {par=0.14, vpar=0.05, base=690, scale=0.42, shade=0.8, depth=0.6, haze={0.3, 0.36, 0.48}, lod=0, seed=91, chunks=3, ch=420, dpi=1,
       h=520, jitter=40, mix={{'pines', 5}, {'crag', 2}, {'church', 0.5}}, mass='rock', massY=-14,
       veil={0.5, 0.56, 0.68, 0.3}, fog={0.7, 0.76, 0.88, 0.3}, glow=0.5},
      {par=0.4, vpar=0.13, base=800, scale=0.85, shade=0.42, depth=0.2, haze={0.16, 0.2, 0.3}, lod=1, seed=102, chunks=3, ch=640, dpi=1.25,
       h=520, jitter=30, mix={{'pines', 1}}, mass='rock', massY=-14,
       veil={0.3, 0.36, 0.48, 0.25}, fog={0.6, 0.66, 0.8, 0.3}, glow=0.8},
    },
  },
  -- La Sirena Tuerta (capítulo 2): interiores. Las paredes de cada estancia las pinta cap2.lua; el cielo solo se ve en la Plaza Mayor
  -- Toledo, mañana del Corpus (capítulo 4): sol alto, cal y ocre. La lámina hace de cielo y de ciudad; las calles las pinta cap4.lua
  camino = {     -- Sierra Morena, tarde de julio (capítulo 5): la lámina hace de cielo y de sierra; encinas, carros y venta los pinta cap5.lua
    painting = 'fondo_camino', sheets = {'camino', 'carros', 'encinar', 'roble'},
    sky = {{0, 0.5, 0.45, 0.5}, {0.5, 0.9, 0.6, 0.35}, {0.8, 0.98, 0.72, 0.36}, {1, 0.98, 0.78, 0.45}},
    stars = false, cloud = false,
    rim = {1, 0.85, 0.6}, shade = 1, music = 'camino', ambient = 'chicharras',
    colors = {stone={0.6, 0.55, 0.45}},
    layers = {},
  },
  toledo = {
    painting = 'fondo_toledo', sheets = {'toldos', 'forja', 'patio', 'tarasca'},
    sky = {{0, 0.16, 0.4, 0.78}, {0.5, 0.45, 0.66, 0.9}, {0.8, 0.95, 0.9, 0.78}, {1, 0.98, 0.9, 0.7}},
    stars = false, cloud = false,
    rim = {1, 0.96, 0.82}, shade = 1, music = 'corpus', ambient = 'fiesta',
    colors = {stone={0.66, 0.6, 0.5}, trim={0.8, 0.74, 0.62}},
    layers = {},
  },
  -- La bahía de Cádiz de noche (capítulo 8): todo el horizonte es la lámina pintada, con su luna
  cadiz = {
    painting = 'fondo_cadiz', paintY = -150, sheets = {'puerto', 'casco', 'arenal2', 'galeon', 'galeon2', 'fuego'},
    sky = {{0, 0.04, 0.06, 0.14}, {0.6, 0.1, 0.14, 0.26}, {1, 0.16, 0.2, 0.32}},
    stars = false, birds = false, cloud = false,
    rim = {0.62, 0.72, 1}, shade = 0.8, music = 'abordaje', ambient = 'barco',
    front = {fog={0.3, 0.36, 0.5, 0.12}, silhouettes=false},
    layers = {},
  },
  taberna = {
    painting = 'fondo_plaza', sheets = {'taberna', 'minas', 'fuego'},
    sky = {{0, 0.22, 0.25, 0.42}, {0.6, 0.62, 0.5, 0.5}, {1, 0.95, 0.75, 0.55}},
    stars = false, birds = false, cloud = false,
    rim = {1, 0.72, 0.42}, shade = 0.8, music = 'taberna',
    layers = {},
  },
}
-- La Cárcel Real de Sevilla (capítulo 7): el palacio de noche con sus propias piezas, música y ambiente
T.carcel = {}
for k, v in pairs(T.alcazar) do T.carcel[k] = v end
T.carcel.sheets = {'obrador', 'cocinas', 'minas', 'carcel', 'arenal2', 'carcel2', 'franjas2'}
T.carcel.music, T.carcel.ambient = 'carcel', 'carcel'
T.carcel.colors = {stone={0.5, 0.43, 0.34}}                     -- sillería parda, no el gris del palacio (2.73)
-- El monasterio de San Blas (capítulo 10): la sierra de noche, con muros de piedra en vez de damasco
T.monasterio = {}
for k, v in pairs(T.sierra) do T.monasterio[k] = v end
T.monasterio.painting = 'fondo_sanblas'
T.monasterio.sheets = {'obrador', 'cocinas', 'minas', 'fuego', 'arenal2', 'sanblas', 'nevadas'}
T.monasterio.colors = {leaf={0.1, 0.19, 0.17}, tile={0.36, 0.33, 0.38}, stone={0.4, 0.4, 0.45}, damask={0.2, 0.2, 0.24}, panel={0.24, 0.17, 0.12}, trim={0.56, 0.56, 0.62}}
T.monasterio.shade = 0.72
T.monasterio.lightning = false
-- El Real Ingenio de Segovia (capítulo 11): ladrillo tiznado, agua y hornos.
T.ingenio = {}
for k, v in pairs(T.toledo) do T.ingenio[k] = v end
T.ingenio.painting = 'fondo_segovia'
T.ingenio.sheets = {'forja', 'minas', 'fuego', 'carcel', 'puerto', 'ingenio', 'cocinas', 'carcel2', 'franjas2'}
T.ingenio.shade, T.ingenio.music, T.ingenio.ambient = 0.86, 'ingenio', 'ingenio'
T.ingenio.front = {fog={0.2, 0.2, 0.26, 0.05}, silhouettes=false}
T.ingenio.colors = {stone={0.5, 0.47, 0.44}, trim={0.6, 0.56, 0.5}, damask={0.26, 0.2, 0.17}, panel={0.2, 0.14, 0.1}}
-- La casa de Valdehierro y la Plaza Mayor (capítulo 12): Madrid en diciembre, al anochecer
T.valdehierro = {}
for k, v in pairs(T.alcazar) do T.valdehierro[k] = v end
T.valdehierro.painting = 'fondo_navidad'
T.valdehierro.sheets = {'obrador', 'cocinas', 'minas', 'toldos', 'taberna', 'navidad', 'despacho', 'nevadas', 'forja', 'carcel2', 'franjas2'}
T.valdehierro.sky = T.taberna.sky
T.valdehierro.layers = {}
T.valdehierro.particles, T.valdehierro.shade = 'snow', 0.78
T.valdehierro.colors = {stone={0.42, 0.38, 0.4}, trim={0.6, 0.54, 0.5}, damask={0.2, 0.09, 0.1}, panel={0.2, 0.13, 0.1}}
-- Los cuatro capítulos en gris (2.71), con piezas y láminas de los demás: el corral de comedias, Santa Brígida, la marea y el acueducto
local function como(base, t) local n = {}; for k, v in pairs(T[base]) do n[k] = v end; for k, v in pairs(t) do n[k] = v end; return n end
T.corral = como('villa', {sheets={'taberna', 'toldos', 'minas', 'obrador', 'cocinas', 'carros', 'arenal2', 'corral', 'franjas2'}, music='taberna', ambient='fiesta', shade=0.75, layers={}})
T.brigida = como('sierra', {sheets={'nevadas', 'fuego', 'camino', 'arenal2', 'galeon', 'galeon2', 'minas', 'carros'}, music='brigida', ambient='ventisca'})
T.marea = como('cadiz', {sheets={'puerto', 'casco', 'arenal2', 'galeon', 'galeon2', 'minas', 'taberna', 'fuego', 'toldos', 'tejados', 'soltura', 'franjas2', 'molino', 'acueducto'}, painting='fondo_salinas', shade=0.95, ambient='waves'})
T.acueducto = como('ingenio', {sheets={'ingenio', 'forja', 'minas', 'nevadas', 'taberna', 'toldos', 'fuego', 'puerto', 'galeon', 'soltura', 'franjas2', 'tejados', 'arcos', 'acueducto', 'molino', 'galeon2', 'carros', 'roble', 'camino'}, ambient='wind'})
-- El laberinto (nivel de prueba de la 2.76): sin lámina ni planos de fondo; lo pinta capL.lua en gris
T.gris = {sky={{0, 0.10, 0.10, 0.11}, {1, 0.16, 0.16, 0.18}}, stars=false, birds=false, cloud=false, rim={0.8, 0.8, 0.85}, shade=0.9, music='carcel', ambient='carcel',
  front={fog={0.2, 0.2, 0.22, 0}, silhouettes=false}, particles='mist', layers={}}
-- El campanario (epílogo): Madrid nevado al amanecer
T.epilogo = {}
for k, v in pairs(T.valdehierro) do T.epilogo[k] = v end
T.epilogo.painting = 'fondo_epilogo'
T.epilogo.sheets = {'epilogo', 'nevadas', 'navidad', 'taberna', 'minas', 'obrador', 'cocinas'}
T.epilogo.shade = 0.9
return T
