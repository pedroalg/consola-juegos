# Herramientas de Capa y Acero

No hace falta LÖVE instalado: usan Python con `lupa` (LuaJIT) y `cairocffi`.

- `python3 run.py . ../CapaYAcero`: arranca el juego con un LÖVE simulado (`mock.lua`), dibuja todos los estados y un autómata recorre el nivel entero (`prueba.lua`). Falla si el nivel no se puede terminar.
- `python3 render.py . ../CapaYAcero salida/`: dibuja capturas de revisión (`fotos.lua`) traduciendo `love.graphics` a cairo.
- `python3 imagenes.py <carpeta con los png>`: crea `../CapaYAcero/img/` y `cover.png` con las imágenes de ElevenLabs. Los originales están en los archivos del proyecto, `capa-y-acero/imagenes-originales/`. Cambiar `version.lua` antes: la carátula lleva la versión.

El nivel está en `../CapaYAcero/level.lua`; el movimiento y la esgrima en `game.lua`; todo el dibujo en `art.lua`.
Para publicar: `cd fuente/CapaYAcero && zip -9 -r -X ../../juegos/CapaYAcero.love . -x '.*'`

## Cómo se arma un acto (piezas reutilizables)

- `niveles.lua` — la lista de actos. Un acto nuevo es un archivo `nivelN.lua` y una línea aquí.
- `nivelN.lua` — **datos del nivel**: `theme`, `solids` (con `kind`), `back` (decorado sin colisión), `props` (atrezo),
  y según el acto `hazards` (púas), `ropes` (sogas), `levers` (palancas), `water`, `wind`; además enemigos, doblones, faroles y carteles.
- `temas.lua` — **ambientes**: cielo, sol o luna, cordilleras, planos de fondo (`mix` de piezas), agua, niebla, partículas,
  relámpagos, color del contraluz, nieve, y la `music` y el `ambient` del acto.
- `img/` — láminas pintadas de cada acto (`painting` del tema: cielo y horizonte), `portada.jpg` (título) y `tex_*.png`, texturas grises que `K.fill` tiñe
  con el color del material. `render.py` no las carga: para verlas hay que abrir el juego con LÖVE. Si falta una, se dibuja lo antiguo por código.
- `figura.lua` — personajes pintados: coloca las piezas de `img/pj_*.png` sobre el esqueleto que mueve `art.lua` (posturas, capa, muelles). Escalas y puntos
  de giro están ahí; los recuadros, en `piezas.lua` (lo escribe `piezas.py`). `K.sprite` dibuja los objetos pintados.
- Decorado pintado (1.6): `huecos.png` (ventanas, portada, chimenea), `remates.png` (chapitel, cúpula, campanario, portón, reja), `franjas.png` (aleros, cornisas,
  tablones, muelle, balaustrada: `K.strip` las repite en espejo y `K.slope` las recorta en tejado), y `puerto.png` y `casco.png`, que solo se cargan en los temas que las
  piden con `sheets`. Son solo dibujo: donde se pisa lo sigue diciendo `L.solids`.
- `kit.lua` — piezas base (muros, huecos, remates, vegetación, atrezo, edificios). Se amplía por ambiente:
  `kit_puerto.lua` (barcos, muelles, grúa, agua), `kit_palacio.lua` (mármol, lámparas, ventanales, columnas, palancas),
  `kit_sierra.lua` (roca, nieve, pinos, braseros). Un ambiente nuevo es otro `kit_*.lua` que añade a `K.solid`, `K.prop` y `K.sizes`.
- `fondo.lua` — compone los planos del tema con el kit y los guarda en lienzos al cargar el acto.
- `sfx.lua` — efectos, ambiente y música desde `snd/*.ogg` (hechos con ElevenLabs). Un efecto con varias tomas (`clang1`, `clang2`...) las alterna; el número va en `TOMAS`. La `music` y el `ambient` de un tema son `snd/mus_*.ogg` y `snd/amb_*.ogg`.
- `game.lua` — reglas: movimiento, esgrima, enemigos (guard, archer, sailor, halberd, monk, elite), andamios, tejas, rejas, sogas, viento.

## Pruebas

- `python3 run.py . ../CapaYAcero [acto] [v]`: el autómata recorre todos los actos (o uno). Sus rutas están en `rutas/N.lua`.
- `ACT=2 python3 render.py . ../CapaYAcero salida/ fotos2.lua`: capturas de un acto.
- `python3 sonidos.py <carpeta con los mp3>`: recorta e iguala los mp3 de ElevenLabs y crea `../CapaYAcero/snd/`. Los originales están en los archivos del proyecto, `capa-y-acero/sonidos-originales/`.
- `python3 piezas.py <carpeta con las hojas>`: crea `img/pj_*.png`, `objetos.png`, `arboles.png` y `piezas.lua`. Las hojas (3x3 por personaje, 4x4 los objetos) están también en `imagenes-originales/`.
