# Herramientas de Vidriera

- `probar.sh [ANCHOxALTO] [CARPETA] [tactil]`: ejecuta el juego en una copia con `dev.lua` y guarda capturas de todas
  las pantallas. Necesita `love` 11.5 y `xvfb-run`.
- `test.py`: juega partidas con un `love` simulado (`sim.py`) y comprueba reglas, teclado, mando y táctil.
  `pip install lupa cairocffi && python3 test.py`
- `audio.py`: crea los sonidos.

## Imágenes (25-12-2026)

Láminas de ElevenLabs (gpt-image-2.5-sunburst, 2K, calidad alta; 1.712 créditos las cinco), flujo
https://elevenlabs.io/app/flows/wa4RIepkhxyiANh0Gifj. Originales en la carpeta del proyecto, `vidriera/imagenes-originales/`.

- `imagenes.py ORIGINALES ../Vidriera` crea `img/` y `cover.png` (Pillow, numpy, scipy).
- `../Vidriera/arte.lua` las dibuja. Los marcos se guardan sin el tramo central y el juego los estira.
- El rosetón salió con once pétalos: los dos dorados de abajo se encienden juntos y así hay uno por línea.
- Las cifras van en Baloo 2 porque las de IM Fell (la letra de los rótulos) se leen mal.

Para publicar: `cd fuente/Vidriera && rm -f ../../juegos/Vidriera.love && zip -9 -r -X ../../juegos/Vidriera.love . -x '.*'`
