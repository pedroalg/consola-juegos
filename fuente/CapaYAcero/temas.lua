-- AMBIENTES: cada tema describe el cielo y los planos de fondo. Un nivel elige el suyo con L.theme.
-- Los planos se componen solos con edificios del kit; "mix" reparte qué se construye y con qué peso.
-- Opciones de un tema: sky, sun (moon=true para luna), stars, cloud, birds, ridges (cordilleras), layers,
-- water (lámina de agua tras un plano), front (bruma y siluetas), particles (embers, snow, mist, dust),
-- lightning, rim (color del contraluz), shade (luz del plano de juego), colors (cambia colores del kit), snow.
return {
  villa = {
    sky = {{0, 0.02, 0.02, 0.075}, {0.34, 0.075, 0.045, 0.17}, {0.56, 0.23, 0.08, 0.23},
           {0.72, 0.55, 0.16, 0.18}, {0.85, 0.88, 0.36, 0.15}, {1, 0.97, 0.56, 0.24}},
    sun = {x=0.7, y=588},
    ridges = {{base=575, par=0.04, vpar=0.03, col={0.3, 0.12, 0.24}, veil={0.85, 0.33, 0.2, 0.4}}},
    particles = 'embers', rim = {1, 0.55, 0.3}, shade = 0.6,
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
    sky = {{0, 0.10, 0.17, 0.30}, {0.35, 0.22, 0.34, 0.47}, {0.6, 0.52, 0.52, 0.56},
           {0.76, 0.88, 0.66, 0.52}, {0.9, 1.0, 0.82, 0.56}, {1, 1.0, 0.9, 0.7}},
    stars = false,
    sun = {x=0.3, y=560, r=70, glow={1, 0.72, 0.35, 0.6}, col={1, 0.86, 0.6}, core={1, 0.96, 0.82}},
    cloud = {dark={0.36, 0.38, 0.5, 0.45}, lit={1, 0.7, 0.55, 0.4}},
    ridges = {{base=590, par=0.03, vpar=0.02, col={0.42, 0.47, 0.6}, amp=0.5, edge={1, 0.85, 0.7, 0.25}, veil={1, 0.8, 0.6, 0.3}}},
    water = {after=1, y=612, vpar=0.05, top={0.62, 0.6, 0.6}, bottom={0.13, 0.25, 0.34}, spark={1, 0.92, 0.75}},
    rim = {1, 0.84, 0.58}, shade = 0.78, particles = 'mist',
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
}
