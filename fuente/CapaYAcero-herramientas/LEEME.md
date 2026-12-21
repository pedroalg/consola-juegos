# Herramientas de Capa y Acero

No hace falta LÖVE instalado: usan Python con `lupa` (LuaJIT) y `cairocffi`.

- `python3 run.py . ../CapaYAcero`: arranca el juego con un LÖVE simulado (`mock.lua`), dibuja todos los estados y un autómata recorre el nivel entero (`prueba.lua`). Falla si el nivel no se puede terminar.
- `python3 render.py . ../CapaYAcero salida/`: dibuja capturas de revisión (`fotos.lua`) traduciendo `love.graphics` a cairo.
- `python3 render.py . ../CapaYAcero salida/ caratula.lua`: genera `cover.png`.

El nivel está en `../CapaYAcero/level.lua`; el movimiento y la esgrima en `game.lua`; todo el dibujo en `art.lua`.
Para publicar: `cd fuente/CapaYAcero && zip -9 -r -X ../../juegos/CapaYAcero.love . -x '.*'`

## Cómo se arma un acto (piezas reutilizables)

- `niveles.lua` — la lista de actos. Un acto nuevo es un archivo `nivelN.lua` y una línea aquí.
- `nivelN.lua` — **datos del nivel**: `theme`, `solids` (con `kind`), `back` (decorado sin colisión), `props` (atrezo),
  y según el acto `hazards` (púas), `ropes` (sogas), `levers` (palancas), `water`, `wind`; además enemigos, doblones, faroles y carteles.
- `temas.lua` — **ambientes**: cielo, sol o luna, cordilleras, planos de fondo (`mix` de piezas), agua, niebla, partículas,
  relámpagos, color del contraluz, nieve, y la `music` y el `ambient` del acto.
- `kit.lua` — piezas base (muros, huecos, remates, vegetación, atrezo, edificios). Se amplía por ambiente:
  `kit_puerto.lua` (barcos, muelles, grúa, agua), `kit_palacio.lua` (mármol, lámparas, ventanales, columnas, palancas),
  `kit_sierra.lua` (roca, nieve, pinos, braseros). Un ambiente nuevo es otro `kit_*.lua` que añade a `K.solid`, `K.prop` y `K.sizes`.
- `fondo.lua` — compone los planos del tema con el kit y los guarda en lienzos al cargar el acto.
- `musica.lua` — secuenciador: cada pieza se escribe como texto (una nota por paso) y se compone al cargar. `sfx.lua` tiene los efectos.
- `game.lua` — reglas: movimiento, esgrima, enemigos (guard, archer, sailor, halberd, monk, elite), andamios, tejas, rejas, sogas, viento.

## Pruebas

- `python3 run.py . ../CapaYAcero [acto] [v]`: el autómata recorre todos los actos (o uno). Sus rutas están en `rutas/N.lua`.
- `ACT=2 python3 render.py . ../CapaYAcero salida/ fotos2.lua`: capturas de un acto.
- `python3 audio.py . ../CapaYAcero salida/`: compone la música a WAV y comprueba pico, volumen y tonalidad.
