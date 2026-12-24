# Polvareda: cómo está hecho

Carreras de todoterrenos en 3D para LÖVE 11.5. Cuatro circuitos, un jugador contra cinco rivales.

- `carrera.lua`: física, choques, nitro, vueltas y rivales. No dibuja ni suena (deja avisos en `C.avisos`), así vale para un futuro modo en red. Valores del manejo en `BASE`; los ajustes del menú (1 a 9) los multiplican en `C.ajusta`.
- `pista.lua`: lee el circuito horneado. `mundo.lua`: dibujo 3D, cámara, sombras, roderas y polvo. `sonido.lua`, `main.lua` (menús, controles, marcador).
- `datos/`: todo generado. Relieve, muros, trazada, decorado y color salen de `circuito.py [id]` (unos 30 s los cuatro). Trazado, saltos, charcos, colores y luz de cada uno están en `circuitos.py`; para añadir otro, una entrada allí y su id en `P.lista` de `pista.lua`. Suelo: 0 pista, 1 fuera, 2 agua, 3 hielo. En `luz.png`: sombra, oclusión, agua y farolas. Los siete coches y la rueda, de `coche.py` (uno por función; ruedas y nombres en `C.MODELOS` de `carrera.lua`; `GZ=coches RES=1920x700` los enseña todos); el polvo, de `humo.py`; los sonidos, de `sonidos.py`. Hacen falta numpy, scipy, pillow y ffmpeg.

## Pruebas (LÖVE + xvfb)

- `sh probar.sh sim`: carreras completas sin pantalla en los tres niveles. `HUMANO=1` pone en tu coche a un conductor de teclado; `TORPE=.9` lo hace más lento y `SEM=n` cambia el azar. «grupo» es la distancia del primer al último rival.
- `GZ=fotos|menus|toque|portada sh probar.sh`: capturas en `SAL` (por defecto /tmp). `RES=2048x1536`, `TACTIL=1`, `CAM=2`, `CIR=1..4` (circuito, también en `sim`).
- `portada.py` monta la carátula con la versión de `version.lua`. Desde la 0.7 la base es una ilustración: `python3 portada.py <originales>/caratula.png`.
- `imagenes.py <originales>` prepara los retratos (`datos/pilotos/n.png`) y el detalle repetible del suelo (`pista.jpg` y `campo.jpg` de cada circuito: 128 = sin cambio, el color lo sigue poniendo `color.jpg`). `mascara.png`, que hornea `circuito.py`, dice dónde va cada uno.
- La salida dura `C.CUENTA` segundos: presentación de pilotos hasta `C.PRESENTA` (se salta con un toque, menos en dobles) y luego 3, 2, 1.

Empaquetar: `cd fuente/Polvareda && zip -9 -r -X ../../juegos/Polvareda.love . -x '.*'`

## Dobles (dos consolas)

`red.lua` usa `consola.red`. Cada consola calcula **su propio coche** (responde al instante) y la anfitriona además los rivales;
cada una envía lo suyo 30 veces por segundo (unos 315 bytes como mucho) y la otra lo suaviza (`sigue` y `C.recibe` en `carrera.lua`).
En un choque cada consola aparta solo sus coches. El reloj de la invitada se ajusta al de la anfitriona.
La anfitriona elige modo, circuito, nivel, vueltas y manejo: `prepara`, la invitada carga y contesta `lista`, y salen con `ya`.
Pausa compartida. Si se corta o uno se va, `C.suelta()` pasa sus coches a la máquina. Coche 1 = anfitriona, 7 = invitada.

Prueba con dos copias en la misma máquina: `SAL=/tmp/r PERDIDA=.1 RETARDO=.03 MODO=1 CIR=4 sh probar_red.sh` (guion en `dev_red.lua`).

## Sonidos

`sonidos.py` hace los sintetizados (cuenta, verde, bote, menu, ok, vuelta, pierde siguen siendo suyos). Desde la 0.5 los motores, rival, tierra, público, nitro, cae,
golpe, agua, gana y la música son de ElevenLabs: `TRAMO=1.57,30.37 python3 sonidos_eleven.py <mp3>` los recorta, iguala y cierra en bucle.
Si se vuelve a ejecutar `sonidos.py` los pisa. motor1 suena a 78 Hz y motor2 a 134 Hz; `sonido.lua` los cruza cuando ambos dan 120 Hz.
