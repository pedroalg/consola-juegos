# Herramientas de Jaque Táctico

- `check.lua`: comprueba con el motor del propio juego que todos los ejercicios y lecciones son jugables y juega partidas de prueba.
  `luajit check.lua ../JaqueTactico`
- `probar.sh GUION [ANCHOxALTO] [CARPETA]`: ejecuta el juego en una copia con `dev.lua` y guarda capturas
  (guiones `tour`, `all`, `solve`, `blunder`). Necesita `love` 11.5 y `xvfb-run`.

## Imágenes (25-12-2026)

Láminas de ElevenLabs (gpt-image-2.5-sunburst, 2K, calidad alta; 2.938 créditos las siete), flujo
https://elevenlabs.io/app/flows/eW0PbNmZvhOWuWNmrXbh. Originales en la carpeta del proyecto, `jaque-tactico/imagenes-originales/`.

- `imagenes.py ORIGINALES ../JaqueTactico` crea `img/` y `cover.png` (Pillow, numpy, scipy). Para retocar tamaños,
  colores del tablero o la carátula basta con cambiarlo ahí, sin generar nada nuevo.
- `../JaqueTactico/arte.lua` las dibuja: fondos a pantalla completa, piezas, paneles de cuero (textura gris teñida) y el búho.
- Las piezas negras son una edición de la lámina blanca: así coinciden en forma y casilla.
- El búho cambia de gesto según el color del mensaje (`Arte.gestoDe`): verde contento, rojo alarma, dorado idea.
- El tablero es simétrico al girarlo 180 grados, por eso sirve la misma imagen jugando con negras.

## Ejercicios (`../JaqueTactico/puzzles.lua`)

Son posiciones propias, compuestas por programa y verificadas con Stockfish (`npm install stockfish`, `pip install chess`):

1. `compose.py SEMILLA salida.jsonl SEGUNDOS [rare]`: crea posiciones tranquilas al azar, busca un motivo táctico
   y solo guarda las que Stockfish confirma como única jugada ganadora. Con `rare` se centra en los temas escasos.
   (`gen.py` hace lo mismo a partir de partidas del motor; da posiciones más naturales para «piezas colgadas».)
2. `classify.py *.jsonl > cls.json`: asigna tema (horquilla, clavada, enfilada...) y redacta la explicación.
3. `select.py`: elige los ejercicios por tema, los revalida a más profundidad y escribe `puzzles.lua`.

Las lecciones están en `../JaqueTactico/lessons.lua`.
Para publicar: `cd fuente/JaqueTactico && zip -9 -r -X ../../juegos/JaqueTactico.love . -x '.*'`
