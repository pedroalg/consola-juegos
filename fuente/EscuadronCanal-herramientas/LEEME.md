# Escuadrón Canal: cómo está hecho

Avión de desplazamiento lateral, Segunda Guerra Mundial, uno o dos pilotos. Estética (desde la 0.3, a petición de Pedro): guerra en Europa, gris y sucia, cine bélico. RAF y USAAF contra Luftwaffe y Kriegsmarine, con cruces Balkenkreuz; sin esvásticas ni sangre.

- `juego.lua` simulación a 60 pasos por segundo (no dibuja, deja `avisos`). `mision.lua` guion de la misión 1 y piezas comunes (rutas, vuelo rasante); `misiones.lua`, de la 2 a la 6: un tramo = una corrutina. `dibujo.lua` cielo, mar, aviones y partículas. `main.lua` pantallas, controles y sonido. `red.lua` dos consolas.
- Aviones: `spit` (Halcón, ágil, 4 corazones, ráfaga que atraviesa) y `p38` (Toro, 6 corazones, cañonazo que revienta). Solo: dos aviones de reserva. A dobles: cae un paracaídas para rescatar al compañero.
- `imagenes.py <originales>` recorta las hojas y monta la carátula; `sonidos.py <originales>` corta los bucles. Los originales están en los archivos del proyecto, `escuadron-canal/originales-guerra/` (los de colores de la 0.1, en `originales/`).
- Misiones (1.0): 1 el Canal, 2 Normandía, 3 convoy del Atlántico, 4 fiordos, 5 Ardenas, 6 base secreta del Harz y final. Cada una es una entrada de `J.campana`: tramos, entorno, `amb` (cielo, suelo o mar, tiempo, paisajes) y jefe (medidas, torretas, núcleo, casco, ciclo de ataques de cada fase). Siempre cuatro tramos y tres torretas: la red cuenta con ello.
- El suelo de tierra es una malla en perspectiva con una textura vista desde arriba (`D.tierra`). Lo que pesa se carga al entrar en cada misión (`D.usa`).
- Dificultad por misión: `J.dureza` (velocidad de las balas), `J.prisa` (cadencia), vida de los enemigos y aviones de más por oleada. Las armas pasan a la misión siguiente.
- Progreso: `solo`/`doble` es la misión 1 (como en la 0.3) y `solo2`… las demás.

Pruebas (ninguna sale del ordenador; `MISION=1..6` elige misión en todas):
- `N=12 TORPE=.9 sh probar.sh sim` partidas con piloto automático (`DUO=1`, `AV=p38`, `TRAMO=4`). TORPE: 0 perfecto; 1,1 gana siempre, 1,3 casi siempre, 1,6 nunca.
- `sh probar.sh jefe` comprueba que el jefe cae con disparo normal y sin puntería. En los de tierra y mar es normal que no muera disparando siempre por encima. (En la 0.1 el Coloso era casi inmortal: la torreta de atrás quedaba tapada por el morro y el piloto automático no lo notó porque usa el cargado y las bombas).
- `GZ=mandos sh probar.sh` toque, teclado y mandos. `GZ=fotos SAL=/tmp/f RES=402x874 TACTIL=1 SOLO=portada,a2 sh probar.sh` capturas.
- `SAL=/tmp/r T=40 TRAMO=4 PERDIDA=.1 RETARDO=.03 sh probar_red.sh` dos copias con conexión simulada (`CORTE`, `PAUSA`, `SALE`, `GANA`).
- Carátula: `GZ=fotos RES=1024x1024 SOLO=caratula SAL=<originales>/.. sh probar.sh`, renombrar a `caratula_base.png` y pasar `imagenes.py`.
