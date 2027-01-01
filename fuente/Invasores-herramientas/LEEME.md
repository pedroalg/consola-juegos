# Invasores 3: cómo está hecho

Matamarcianos por mundos para LÖVE 11.5. Cinco mundos de 8 niveles, cada uno con sus criaturas, música y jefe, y una pantalla final.

- `niveles.lua`: los mundos. De cada uno: dureza, criaturas (qué letras usa, con qué tamaño y color), jefe (vida, ataques por fase) y niveles. Cada tanda es una formación dibujada con letras (leyenda arriba del archivo).
- `juego.lua`: la partida, a 60 pasos por segundo. No dibuja ni suena: deja avisos en `J.avisos`. `PAPEL` dice qué hace cada letra y `ESPECIAL` sus ataques propios; `J.mundo(m)` los junta con lo de `niveles.lua` en `J.TIPOS`. Los jefes comparten `mueveJefe`, con todos los ataques.
- Fantasmas (`J.espectro`) y rayos de criaturas (`J.rayoDe`) dependen solo del reloj y del número de la criatura, para que salgan igual en las dos consolas sin mandarlos.
- `dibujo.lua`: campo, chispas y el sombreador que mueve tentáculos, alas y aletas a partir de una sola imagen por criatura.
- `main.lua`: portada, mapa, pausa, resultado, controles, sonido y guardado (`progreso.txt`).
- Los corales se rompen por píxeles (`muerde`). Mis disparos los atraviesan; los del enemigo, no.

## A dobles (2.1)

- `J.naves` tiene una o dos naves, cada una con sus vidas, mejoras, puntos y racha. `J.nave` es la de este aparato. `J.empieza(nivel, a1, coral, a2, ...)`: con `a2` se juega a dobles (`J.duo`).
- Más difícil: una tanda más, una fila más por tanda, más vida, el doble de disparos y el jefe con el doble de vida. Todo en `juego.lua`, buscando `J.duo`.
- Si una nave cae, cada 11 s baja una burbuja `rescate`. Se pierde si caen las dos. Un jefe nuevo debe apuntar a `b.obj` (una nave en pie), no a `J.nave`.
- Modos en `main.lua`: `solo`, `mandos` (dos en este aparato; con un solo mando, la azul usa pantalla o teclado) y `red`.
- `red.lua`: la anfitriona calcula; la invitada dibuja con 70 ms de retraso, mueve ella su nave, pinta sus disparos y avisa cuando algo la toca. Si cambia un tipo de bala, ataque, pinza o burbuja, añadirlo a las listas `TB`, `AT`, `ST` y `QS`.
- Las estrellas y récords a dobles se guardan aparte (`doble.`), pero abren niveles para los dos modos.

## Cambiar de mundo y el final (3.0)

- Un mundo se abre al vencer al jefe del anterior, en cualquier modo. Flechas del mapa, AvPág/RePág o L1/R1.
- En red manda la anfitriona: su mapa viaja en el mensaje `sala` (`m`) y la invitada la sigue. El final se avisa con `final`.
- Armas: nivel máximo 3, 4, 4, 5 y 5 según el mundo (`tope`). `ajusta` en `main.lua` da un mínimo al empezar, mayor contra un jefe.
- Las imágenes de un mundo se cargan la primera vez que se entra (`D.mundo`); la portada usa siempre las del primero.

## Añadir un mundo

Una entrada en `niveles.lua` con otro `id`, sus imágenes en `img/<id>/` y `LETRAS` en `dibujo.lua`, y `snd/mus_<id>.ogg`. El final sale tras el último de la lista. `ojo` es la altura del ojo del jefe respecto al centro, dibujado a 664 de ancho.

## Imágenes y sonidos

De ElevenLabs; originales en los archivos del proyecto (`invasores/originales`).
`python3 imagenes.py <originales>` recorta las hojas y monta `cover.png`; `python3 sonidos.py <originales>` iguala los sonidos y cierra los bucles.

## Pruebas

- `sh probar.sh sim`: partidas con piloto automático (`N=`, `MUNDO=`, `NIVEL=`, `TORPE=0..1`, `DUO=1` a dobles). Con los jefes dice qué ataque da más golpes.
- `GZ=mandos TACTIL=1 RES=844x390 sh probar.sh`: dedo, botones, teclas, final y guardado.
- `sh probar_red.sh`: dos copias con conexión simulada (`MUNDO= NIVEL= T= PERDIDA= RETARDO= CORTE= SALE= PAUSA= GANA= FOTOS=`). Cada una escribe lo que ve cada 3 s para compararlas.
- `GZ=fotos SAL=/tmp/f SOLO=jefe sh probar.sh`: capturas (`SOLO` es un patrón de Lua; `^w3` da el mundo 3, `^9` el final).

Empaquetar: `cd fuente/Invasores && zip -9 -r -X ../../juegos/Invasores.love . -x '.*'`
