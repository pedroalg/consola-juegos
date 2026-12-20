-- AMBIENTES: cada tema describe el cielo y los planos de fondo. Un nivel elige el suyo con L.theme.
-- Los planos se componen solos con edificios del kit; "mix" reparte qué se construye y con qué peso.
return {
  villa = {
    sky = {{0, 0.02, 0.02, 0.075}, {0.34, 0.075, 0.045, 0.17}, {0.56, 0.23, 0.08, 0.23},
           {0.72, 0.55, 0.16, 0.18}, {0.85, 0.88, 0.36, 0.15}, {1, 0.97, 0.56, 0.24}},
    sun = {x=0.7, y=588},
    sierra = {base=575, col={0.3, 0.12, 0.24}},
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
}
