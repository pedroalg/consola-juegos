# Herramientas de Capa y Acero

No hace falta LÖVE instalado: usan Python con `lupa` (LuaJIT) y `cairocffi`.

- `python3 run.py . ../CapaYAcero`: arranca el juego con un LÖVE simulado (`mock.lua`), dibuja todos los estados y un autómata recorre el nivel entero (`prueba.lua`). Falla si el nivel no se puede terminar.
- `python3 render.py . ../CapaYAcero salida/`: dibuja capturas de revisión (`fotos.lua`) traduciendo `love.graphics` a cairo.
- `python3 render.py . ../CapaYAcero salida/ caratula.lua`: genera `cover.png`.

El nivel está en `../CapaYAcero/level.lua`; el movimiento y la esgrima en `game.lua`; todo el dibujo en `art.lua`.
Para publicar: `cd fuente/CapaYAcero && zip -9 -r -X ../../juegos/CapaYAcero.love . -x '.*'`

## Cómo se arma un nivel (piezas reutilizables)

- `kit.lua` — **piezas**: muros (`wall` con estilos `plaster1..3`, `brick`, `stone`), huecos (`window`: plain, arched, shutter, grille, balcony, oculus), `arcade`, `cornice`, `roof`, remates (`spire`, `dome`, `espadana`, `chimney`, `dormer`), vegetación (`tree`, `ivy`), atrezo (`torch`, `banner`, `clothesline`, `pots`, `barrel`, `stork`) y edificios completos (`house`, `tower`, `church`, `domed`, `palace`, `trees`). Cada pieza se dibuja igual en cualquier plano: el kit aplica profundidad, sombra y nivel de detalle.
- `temas.lua` — **ambientes**: cielo, sol, sierra y planos de fondo. Cada plano dice qué edificios mezcla (`mix`), su escala, paralaje y calima. Un tema nuevo (un puerto, un palacio, una noche de luna) es una tabla más.
- `fondo.lua` — compone los planos del tema con el kit y los guarda en lienzos al cargar.
- `level.lua` — **datos del nivel**: `L.theme`, `L.solids` (con `kind` y `wall`), `L.back` (edificios del kit sin colisión detrás del juego), `L.props` (atrezo por coordenadas), enemigos, doblones, faroles y carteles.

Para un nivel nuevo basta otro archivo como `level.lua` que elija tema y coloque sólidos, decorado y atrezo.
