# Polvareda: cómo está hecho

Carreras de todoterrenos en 3D para LÖVE 11.5. Cuatro circuitos, un jugador contra cinco rivales.

- `carrera.lua`: física, choques, nitro, vueltas y rivales. No dibuja ni suena (deja avisos en `C.avisos`), así vale para un futuro modo en red. Valores del manejo en `BASE`; los ajustes del menú (1 a 9) los multiplican en `C.ajusta`.
- `pista.lua`: lee el circuito horneado. `mundo.lua`: dibujo 3D, cámara, sombras, roderas y polvo. `sonido.lua`, `main.lua` (menús, controles, marcador).
- `datos/`: todo generado. Relieve, muros, trazada, decorado y color salen de `circuito.py [id]` (unos 30 s los cuatro). Trazado, saltos, charcos, colores y luz de cada uno están en `circuitos.py`; para añadir otro, una entrada allí y su id en `P.lista` de `pista.lua`. Suelo: 0 pista, 1 fuera, 2 agua, 3 hielo. En `luz.png`: sombra, oclusión, agua y farolas. El coche, de `coche.py`; el polvo, de `humo.py`; los sonidos, de `sonidos.py`. Hacen falta numpy, scipy, pillow y ffmpeg.

## Pruebas (LÖVE + xvfb)

- `sh probar.sh sim`: carreras completas sin pantalla en los tres niveles. `HUMANO=1` pone en tu coche a un conductor de teclado; `TORPE=.9` lo hace más lento y `SEM=n` cambia el azar. «grupo» es la distancia del primer al último rival.
- `GZ=fotos|menus|toque|portada sh probar.sh`: capturas en `SAL` (por defecto /tmp). `RES=2048x1536`, `TACTIL=1`, `CAM=2`, `CIR=1..4` (circuito, también en `sim`).
- `portada.py` monta la carátula con la versión de `version.lua`.

Empaquetar: `cd fuente/Polvareda && zip -9 -r -X ../../juegos/Polvareda.love . -x '.*'`
