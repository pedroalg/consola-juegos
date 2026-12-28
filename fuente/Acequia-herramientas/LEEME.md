# Acequia: cómo está hecho

Puzle de agua para LÖVE 11.5. La 0.1 fue un borrador en gris; desde la 0.2 los gráficos son pintados. Los sonidos siguen hechos por código.

- `juego.lua`: reglas a 60 pasos por segundo; no dibuja ni suena, deja avisos en `J.avisos`. Lo que se ajusta está arriba. `J.flujo()` reparte el agua: a partes iguales en cada cruce, y las bocas sueltas derraman.
- `niveles.lua`: tableros dibujados ya resueltos; al empezar se giran siempre igual. Los de duelo son media pantalla y se reflejan.
- `ia.lua`: camino más barato de la fuente a un huerto. Es el rival del duelo y el piloto de las pruebas.
- `red.lua`: la anfitriona calcula y manda el estado (20 por segundo, unos 600 bytes); la invitada manda sus toques. Si se corta: en equipo, cada una sigue sola con los dos lados; en duelo, la anfitriona sigue contra la máquina.
- `main.lua`, `dibujo.lua`, `sonido.lua`: menús y controles, tablero, sonidos.

En equipo y en duelo cada uno toca su mitad y la columna central es de los dos; en duelo, un canal del centro queda fijo 2,5 s tras girarlo.
Todos los niveles están abiertos a propósito mientras sea borrador.

## Imágenes (0.2)

Cinco láminas de ElevenLabs (gpt-image-2.5-sunburst, 2K; 1.796 créditos), flujo https://elevenlabs.io/app/flows/qiTDLHfII5tVduSin697.
Originales en los archivos del proyecto, `acequia/originales`. `python3 imagenes.py <originales>` crea `img/` y `cover.png`.

- Los canales no son dibujos sueltos: `imagenes.py` los monta con las texturas de piedra, para que casen siempre, y uno por giro, para que la luz no gire.
- El agua es una textura continua que se mueve con un sombreador (`AGUA_GL`); `a_*.png` son las formas. Si el sombreador falla, sale agua lisa.
- Plantas: cuatro tamaños por cultivo (`t1`..`t4`), elegidos por `h.crece`.

## Tamaño del tablero (0.4)

Ocupa todo el hueco libre, en puntos de pantalla. `reparto()` (`main.lua`) elige en cada cuadro: de pie, o tumbado con el marcador arriba o en una columna a la izquierda, lo que dé casillas mayores.

- Si cabe mejor, el tablero se ve girado un cuarto de vuelta (`D.v = 1`). Solo cambia el dibujo: reglas, red y niveles usan siempre las coordenadas sin girar. Para pasar de una a otra: `D.centro`, `D.casilla` y `D.mando` (flechas).
- La esquina de arriba a la izquierda queda libre para el botón de la casa.
- En un iPhone, casillas de 42 a 100 puntos (en la 0.3 bajaban a 28).

## Pruebas

- `luajit sim.lua`: el piloto juega todos los niveles a cuatro velocidades, y duelos máquina contra máquina.
- `luajit genera.lua`: dibuja tableros nuevos según `planes.lua`.
- `GZ=mandos sh probar.sh`, `GZ=fotos SAL=/tmp/f RES=844x390 sh probar.sh`.
- `GZ=tableros SEGURA=59,34,0 RES=393x852 SAL=/tmp/t sh probar.sh`: todos los niveles y su tamaño de casilla; `SEGURA` imita los márgenes del iPhone (tumbado, `0,21,59` con 852x393).
- `sh probar_red.sh`: dos copias con conexión simulada.

Empaquetar: `cd fuente/Acequia && rm -f ../../juegos/Acequia.love && zip -9 -r -X ../../juegos/Acequia.love . -x '.*'`
