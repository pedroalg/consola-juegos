# Candela: cómo está hecho

Ciudad abierta vista desde arriba en 3D para LÖVE 11.5. La 0.1 es una prueba de fluidez y manejo: conducir, tráfico y bajarse a pie. Sin policía ni misiones.

- `ciudad.lua`: calles, alturas, choques con edificios, semáforos y barrios. `coches.lua`: modelos (`M.MODELOS`, valores de manejo), tráfico, física y choques. `gente.lua`: peatones, trastos sueltos y el jugador a pie. `dibujo.lua`: sombreadores, cámara y dibujo. `sonido.lua`. `main.lua`: menús, controles y marcador.
- El tráfico y la gente se reciclan alrededor del jugador, siempre fuera de la vista.
- Si un edificio tapa al jugador se abre un agujero en él (`HUECO` en `dibujo.lua`).
- `datos/` es todo generado: `texturas.py` (atlas y suelos), `ciudad.py` (edificios, árboles, luz y plano, unos 10 s) y `modelos.py` (coches y personas). Hacen falta numpy, scipy, pillow y ffmpeg.
- `sonidos.py <originales>` prepara `snd/`. Los originales de ElevenLabs no están en el repositorio.

## Pruebas (LÖVE + xvfb)

- `GZ=prueba sh probar.sh`: controles, subir y bajar, atropellos y pausa (dice «bien» o «MAL»).
- `GZ=ritmo`: diez minutos de tráfico, mide atascos y tiempo de cálculo.
- `GZ=fotos|accion|menus|caratula`: capturas en `SAL` (por defecto /tmp). `RES=2048x1536`, `TACTIL=1`, `CAM=2`.
- Carátula: `RES=1024x1024 GZ=caratula`, luego `python3 caratula.py <k3.png>`. Lleva la versión de `version.lua`.

Empaquetar: `cd fuente/Candela && zip -9 -r -X ../../juegos/Candela.love . -x '.*'`
