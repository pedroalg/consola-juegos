# Escuadrón Canal: cómo está hecho

Avión de desplazamiento lateral, Segunda Guerra Mundial, uno o dos pilotos. Estética (desde la 0.3, a petición de Pedro): guerra en Europa, gris y sucia, cine bélico. RAF y USAAF contra Luftwaffe y Kriegsmarine, con cruces Balkenkreuz; sin esvásticas ni sangre.

- `juego.lua` simulación a 60 pasos por segundo (no dibuja, deja `avisos`). `mision.lua` guion de la misión: un tramo = una corrutina. `dibujo.lua` cielo, mar, aviones y partículas. `main.lua` pantallas, controles y sonido. `red.lua` dos consolas.
- Aviones: `spit` (Halcón, ágil, 4 corazones, ráfaga que atraviesa) y `p38` (Toro, 6 corazones, cañonazo que revienta). Solo: dos aviones de reserva. A dobles: cae un paracaídas para rescatar al compañero.
- `imagenes.py <originales>` recorta las hojas y monta la carátula; `sonidos.py <originales>` corta los bucles. Los originales están en los archivos del proyecto, `escuadron-canal/originales-guerra/` (los de colores de la 0.1, en `originales/`).
- Añadir una misión: otro guion como `mision.lua`, su fila en `J.ENTORNO` y, para el jefe, `J.JEFE` y `ATAQUES`.

Pruebas (ninguna sale del ordenador):
- `N=12 TORPE=.9 sh probar.sh sim` partidas con piloto automático (`DUO=1`, `AV=p38`, `TRAMO=4`). TORPE: 0 perfecto; 1,1 gana siempre, 1,3 casi siempre, 1,6 nunca.
- `sh probar.sh jefe` comprueba que el Coloso cae con disparo normal y sin puntería (en la 0.1 era casi inmortal: la torreta de atrás quedaba tapada por el morro y el piloto automático no lo notó porque usa el cargado y las bombas).
- `GZ=mandos sh probar.sh` toque, teclado y mandos. `GZ=fotos SAL=/tmp/f RES=402x874 TACTIL=1 SOLO=portada,a2 sh probar.sh` capturas.
- `SAL=/tmp/r T=40 TRAMO=4 PERDIDA=.1 RETARDO=.03 sh probar_red.sh` dos copias con conexión simulada (`CORTE`, `PAUSA`, `SALE`, `GANA`).
- Carátula: `GZ=fotos RES=1024x1024 SOLO=caratula SAL=<originales>/.. sh probar.sh`, renombrar a `caratula_base.png` y pasar `imagenes.py`.
