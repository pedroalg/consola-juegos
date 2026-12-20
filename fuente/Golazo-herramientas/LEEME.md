# Herramientas de Golazo

Necesitan `love` (11.5) y `xvfb-run` (en Ubuntu: `apt-get install love xvfb`).
`probar.sh` copia `../Golazo` a una carpeta temporal, añade `dev.lua` y arranca el juego sin pantalla.
Las imágenes quedan en `~/.local/share/love/golazo/`.

- `GZ=sim N=8 sh probar.sh`: partidos CPU contra CPU acelerados, con goles, tiros y en qué acaba cada tiro.
- `GZ=human N=6 sh probar.sh`: un jugador automático sencillo contra la CPU en las tres dificultades.
- `GZ=shots sh probar.sh` (con `MOB=1` muestra los botones táctiles): capturas de menús, partido, pausa y final.
- `GZ=film SKIP=900 sh probar.sh`: 24 fotogramas seguidos de un partido.
- `GZ=cover sh probar.sh`: genera `cover.png` (cópiala a `../Golazo/cover.png`).

Código: `../Golazo/match.lua` (reglas, física e IA), `draw.lua` (dibujo), `main.lua` (menús, controles, marcador).
Para publicar: `cd fuente/Golazo && zip -9 -r -X ../../juegos/Golazo.love . -x '.*'`
