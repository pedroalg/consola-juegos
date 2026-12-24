# Invasores 2: cómo está hecho

Matamarcianos por mundos para LÖVE 11.5. Un mundo terminado (Arrecife de nebulosa, 8 niveles y jefa); previstos otros cuatro.

- `niveles.lua`: mundos y niveles. Cada tanda es una formación dibujada con letras (leyenda arriba del archivo).
- `juego.lua`: la partida, a 60 pasos por segundo. No dibuja ni suena: deja avisos en `J.avisos`. Enemigos en `J.TIPOS`; la jefa, en `nuevaReina`, `mueveReina` y `ATAQUES` (uno por fase).
- `dibujo.lua`: campo, chispas y el sombreador que mueve tentáculos, alas y aletas a partir de una sola imagen por criatura.
- `main.lua`: portada, mapa, pausa, resultado, controles, sonido y guardado (`progreso.txt`).
- Los corales se rompen por píxeles (`muerde`). Mis disparos los atraviesan; los del enemigo, no.

## Añadir un mundo

Una entrada en `niveles.lua` con otro `id` y sus imágenes en `img/<id>/`. Falta por hacer: pasar de un mundo a otro en el mapa, que `J.TIPOS` dependa del mundo y otra jefa.

## Imágenes y sonidos

De ElevenLabs; originales en los archivos del proyecto (`invasores/originales`).
`python3 imagenes.py <originales>` recorta las hojas y monta `cover.png`; `python3 sonidos.py <originales>` iguala los sonidos y cierra los bucles.

## Pruebas

- `sh probar.sh sim`: partidas con piloto automático (`N=`, `TORPE=0..1`).
- `GZ=mandos TACTIL=1 RES=844x390 sh probar.sh`: dedo, botones, teclas, final y guardado.
- `GZ=fotos SAL=/tmp/f SOLO=jefe sh probar.sh`: capturas.

Empaquetar: `cd fuente/Invasores && zip -9 -r -X ../../juegos/Invasores.love . -x '.*'`
