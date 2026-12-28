# Acequia: cómo está hecho

Borrador en gris (0.1): formas simples y sonidos hechos por código, sin imágenes ni grabaciones. Para LÖVE 11.5.

- `juego.lua`: reglas a 60 pasos por segundo; no dibuja ni suena, deja avisos en `J.avisos`. Lo que se ajusta está arriba. `J.flujo()` reparte el agua: a partes iguales en cada cruce, y las bocas sueltas derraman.
- `niveles.lua`: tableros dibujados ya resueltos; al empezar se giran siempre igual. Los de duelo son media pantalla y se reflejan.
- `ia.lua`: camino más barato de la fuente a un huerto. Es el rival del duelo y el piloto de las pruebas.
- `red.lua`: la anfitriona calcula y manda el estado (20 por segundo, unos 600 bytes); la invitada manda sus toques. Si se corta: en equipo, cada una sigue sola con los dos lados; en duelo, la anfitriona sigue contra la máquina.
- `main.lua`, `dibujo.lua`, `sonido.lua`: menús y controles, tablero, sonidos.

En equipo y en duelo cada uno toca su mitad y la columna central es de los dos; en duelo, un canal del centro queda fijo 2,5 s tras girarlo.
Todos los niveles están abiertos a propósito mientras sea borrador.

## Pruebas

- `luajit sim.lua`: el piloto juega todos los niveles a cuatro velocidades, y duelos máquina contra máquina.
- `luajit genera.lua`: dibuja tableros nuevos según `planes.lua`.
- `GZ=mandos sh probar.sh`, `GZ=fotos SAL=/tmp/f RES=844x390 sh probar.sh`, `GZ=portada SAL=../Acequia sh probar.sh`.
- `sh probar_red.sh`: dos copias con conexión simulada.

Empaquetar: `cd fuente/Acequia && rm -f ../../juegos/Acequia.love && zip -9 -r -X ../../juegos/Acequia.love . -x '.*'`
