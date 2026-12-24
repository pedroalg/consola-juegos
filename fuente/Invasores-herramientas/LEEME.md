# Invasores 2: cómo está hecho

Matamarcianos por mundos para LÖVE 11.5. Un mundo terminado (Arrecife de nebulosa, 8 niveles y jefa); previstos otros cuatro.

- `niveles.lua`: mundos y niveles. Cada tanda es una formación dibujada con letras (leyenda arriba del archivo).
- `juego.lua`: la partida, a 60 pasos por segundo. No dibuja ni suena: deja avisos en `J.avisos`. Enemigos en `J.TIPOS`; la jefa, en `nuevaReina`, `mueveReina` y `ATAQUES` (uno por fase).
- `dibujo.lua`: campo, chispas y el sombreador que mueve tentáculos, alas y aletas a partir de una sola imagen por criatura.
- `main.lua`: portada, mapa, pausa, resultado, controles, sonido y guardado (`progreso.txt`).
- Los corales se rompen por píxeles (`muerde`). Mis disparos los atraviesan; los del enemigo, no.

## A dobles (2.1)

- `J.naves` tiene una o dos naves, cada una con sus vidas, mejoras, puntos y racha. `J.nave` es la de este aparato. `J.empieza(nivel, a1, coral, a2, ...)`: con `a2` se juega a dobles (`J.duo`).
- Más difícil: una tanda más, una fila más por tanda, más vida, el doble de disparos y la jefa con el doble de vida. Todo en `juego.lua`, buscando `J.duo`.
- Si una nave cae, cada 11 s baja una burbuja `rescate`. Se pierde si caen las dos. Un jefe nuevo debe apuntar a `b.obj` (una nave en pie), no a `J.nave`.
- Modos en `main.lua`: `solo`, `mandos` (dos en este aparato; con un solo mando, la azul usa pantalla o teclado) y `red`.
- `red.lua`: la anfitriona calcula; la invitada dibuja con 70 ms de retraso, mueve ella su nave, pinta sus disparos y avisa cuando algo la toca. Si cambia un tipo de bala, ataque, pinza o burbuja, añadirlo a las listas `TB`, `AT`, `ST` y `QS`.
- Las estrellas y récords a dobles se guardan aparte (`doble.`), pero abren niveles para los dos modos.

## Añadir un mundo

Una entrada en `niveles.lua` con otro `id` y sus imágenes en `img/<id>/`. Falta por hacer: pasar de un mundo a otro en el mapa, que `J.TIPOS` dependa del mundo y otra jefa.

## Imágenes y sonidos

De ElevenLabs; originales en los archivos del proyecto (`invasores/originales`).
`python3 imagenes.py <originales>` recorta las hojas y monta `cover.png`; `python3 sonidos.py <originales>` iguala los sonidos y cierra los bucles.

## Pruebas

- `sh probar.sh sim`: partidas con piloto automático (`N=`, `TORPE=0..1`, `DUO=1` a dobles).
- `GZ=mandos TACTIL=1 RES=844x390 sh probar.sh`: dedo, botones, teclas, final y guardado.
- `sh probar_red.sh`: dos copias con conexión simulada (`NIVEL= T= PERDIDA= RETARDO= CORTE= SALE= PAUSA= GANA= FOTOS=`). Cada una escribe lo que ve cada 3 s para compararlas.
- `GZ=fotos SAL=/tmp/f SOLO=jefe sh probar.sh`: capturas.

Empaquetar: `cd fuente/Invasores && zip -9 -r -X ../../juegos/Invasores.love . -x '.*'`
