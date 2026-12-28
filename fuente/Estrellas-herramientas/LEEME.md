# Estrellas: cómo está hecho

Recoger estrellas que te siguen en cola, llevarlas a tu nido y robárselas a los demás a golpe de impulso. Para LÖVE 11.5.
Hasta la 1.0 era el prototipo de prueba de la red; ese código sigue como ejemplo corto en `../EjemploRed/`.

- `niveles.lua`: los cinco escenarios (obstáculos en espejo, trampas) y las 15 noches de la aventura.
- `juego.lua`: reglas, a 60 pasos por segundo. No dibuja ni suena: deja avisos en `J.avisos`. Lo que se toca para ajustar está arriba (`VEL`, `MAXCOLA`, `RECARGA`, `LLUVIA`) y en `J.valor` (1, 1, 2, 2, 3, 3…; la fugaz suma 3).
- `ia.lua`: rivales. `hab` de 0 a 1 es rapidez al decidir, velocidad y ganas de embestir.
- `dibujo.lua`: campo, personajes, chispas y marcador. Los fondos se repiten en espejo en pantallas que no son 16:9.
- `main.lua`: menús, controles, sonido y guardado (`progreso.txt`; la aventura solo y en equipo guardan estrellas aparte, pero abren noches para las dos).
- `red.lua`: la anfitriona calcula y manda el estado (30 por segundo, unos 1.000 bytes); la invitada mueve a su jugador en el acto. Si cambia un campo del jugador, ajustar `foto()` y `C`. Cuando la anfitriona empuja o aturde, sube `p.f`.

## Imágenes y sonidos

De ElevenLabs, flujo https://elevenlabs.io/app/flows/XAmkgisjqPFRWix7fj0U. Originales en los archivos del proyecto (`estrellas/originales`).
`python3 imagenes.py <originales>` recorta láminas, miniaturas y `cover.png`; `python3 sonidos.py <originales>` iguala efectos y cierra los bucles de música.

## Pruebas

- `sh probar.sh sim`: máquina contra máquina en las 15 noches (`N=` partidas por caso).
- `GZ=mandos sh probar.sh`: dedos, teclas, dos en un aparato, pausa, final y guardado.
- `GZ=fotos SAL=/tmp/f RES=844x390 TACTIL=1 sh probar.sh`: capturas.
- `sh probar_red.sh`: dos copias con conexión simulada (`NOCHE= LIBRE=1 T= PERDIDA= RETARDO= CORTE= SALE= PAUSA= FOTOS=`).

Empaquetar: `cd fuente/Estrellas && rm -f ../../juegos/Estrellas.love && zip -9 -r -X ../../juegos/Estrellas.love . -x '.*'`
