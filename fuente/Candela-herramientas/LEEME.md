# Candela: cómo está hecho

Ciudad abierta vista desde arriba en 3D para LÖVE 11.5. La 0.1 es una prueba de fluidez y manejo: conducir, tráfico y bajarse a pie. Sin policía ni misiones.

- `ciudad.lua`: calles, alturas, choques con edificios, semáforos y barrios. `coches.lua`: modelos (`M.MODELOS`, valores de manejo), tráfico, física y choques. `gente.lua`: peatones, trastos sueltos y el jugador a pie. `dibujo.lua`: sombreadores, cámara y dibujo. `sonido.lua`. `main.lua`: menús, controles y marcador.
- El tráfico y la gente se reciclan alrededor del jugador, siempre fuera de la vista.
- Si un edificio tapa al jugador se abre un agujero en él (`HUECO` en `dibujo.lua`).
- `datos/` es todo generado: `texturas.py` (atlas y suelos), `ciudad.py` (edificios, árboles, luz y plano, unos 10 s) y `modelos.py` (personas, cosas y los coches de `carrocerias.py`). Hacen falta numpy, scipy, pillow, ffmpeg y bpy (Blender, solo para calcular la sombra suave de cada vértice).
- Orden para rehacerlo todo: `texturas.py`, `laminas.py <carpeta con fachadas.png, materiales.png y suelos.png>` (imágenes generadas; no está en el repositorio y no se puede pasar dos veces seguidas), `luces.py` (lo que brilla de noche y las nubes), `ciudad.py`, `modelos.py`.
- `carrocerias.py`: cada coche es una piel continua sobre la que se recortan ventanillas, faros y juntas. `color.a` y `mat` significan lo mismo que en `modelos.py`.
- `aire.lua`: la hora y sus colores (tabla `C`), cuánto dura cada tramo del día (`RITMO`) y las horas fijas de Ajustes. La hora sale de `Q.t`, que en red es el reloj de la anfitriona. La luz de las farolas va en el azul de `luz.png`; la de los faros, en el verde del lienzo de sombras; cada ventana lleva su turno de encendido sumado a `u` (`2·turno`).
- `red.lua`: dos consolas con `consola.red`. Cada coche y cada peatón lo calcula una sola consola (`rem` = lo lleva la otra; `o` = veces que ha cambiado de dueña, manda el mayor y en empate la anfitriona). Si la otra calla 1,2 s, se adopta todo.
- `sonidos.py <originales>` prepara `snd/`. Los originales de ElevenLabs no están en el repositorio.

## Pruebas (LÖVE + xvfb)

- `GZ=prueba sh probar.sh`: controles, subir y bajar, atropellos y pausa (dice «bien» o «MAL»).
- `GZ=ritmo`: diez minutos de tráfico, mide atascos y tiempo de cálculo.
- `GZ=fotos|accion|menus|caratula|modelos`: capturas en `SAL` (por defecto /tmp). `RES=2048x1536`, `TACTIL=1`, `CAM=2`, `HORA=2|3|4` (mañana, atardecer, noche).
- `SAL=/tmp/r PERDIDA=.15 RETARDO=.05 sh probar_red.sh`: dos copias con una red de mentira durante un minuto. Alguna vez un paso no se puede probar (no hay coche lento cerca) y lo dice.
- Carátula: `RES=1024x1024 GZ=caratula`, luego `python3 caratula.py <k3.png>`. Lleva la versión de `version.lua`.

Empaquetar: `cd fuente/Candela && zip -9 -r -X ../../juegos/Candela.love . -x '.*'`
