# Herramientas de Vidriera

- `probar.sh [ANCHOxALTO] [CARPETA] [tactil]`: ejecuta el juego en una copia con `dev.lua` y guarda capturas de todas
  las pantallas. Necesita `love` 11.5 y `xvfb-run`.
- `test.py`: juega partidas con un `love` simulado (`sim.py`) y comprueba reglas, teclado, mando y táctil.
  `pip install lupa cairocffi && python3 test.py`
- `test_dobles.py`: dos consolas simuladas con retardo, pérdidas, cortes y mensajes estropeados, y dos jugadores en un aparato.
- `VID_DOBLES=1 sh probar.sh`: capturas de las pantallas a dobles.
- `audio.py`: crea los sonidos.

## A dobles

- Un tablero de 16 columnas para los dos (`J.DUO_COLS`), una pieza y una cola cada uno, y la pieza guardada es común.
- Las dos piezas se cruzan sin chocar; si una fijada deja a la otra dentro de un cristal, esta sube (`J:unstick`).
- `../Vidriera/red.lua`: la anfitriona calcula y manda la partida entera 30 veces por segundo (`J:pack`, menos de 600 bytes).
  La invitada aplica sus acciones en el acto y, al recibir el estado, repite las que aún no estén confirmadas (`J:unpack`).
- Se empieza cuando las dos piden jugar, con el nivel más bajo de los dos. La pausa es común.
- En un aparato: con un mando, es el jugador 2; con dos, uno cada uno; sin mandos, el teclado se parte en WASD y flechas.

## Imágenes (25-12-2026)

Láminas de ElevenLabs (gpt-image-2.5-sunburst, 2K, calidad alta; 1.712 créditos las cinco), flujo
https://elevenlabs.io/app/flows/wa4RIepkhxyiANh0Gifj. Originales en la carpeta del proyecto, `vidriera/imagenes-originales/`.

- `imagenes.py ORIGINALES ../Vidriera` crea `img/` y `cover.png` (Pillow, numpy, scipy).
- `../Vidriera/arte.lua` las dibuja. Los marcos se guardan sin el tramo central y el juego los estira.
- El rosetón salió con once pétalos: los dos dorados de abajo se encienden juntos y así hay uno por línea.
- Las cifras van en Baloo 2 porque las de IM Fell (la letra de los rótulos) se leen mal.

Para publicar: `cd fuente/Vidriera && rm -f ../../juegos/Vidriera.love && zip -9 -r -X ../../juegos/Vidriera.love . -x '.*'`
