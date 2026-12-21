# Herramientas de Jaque Táctico

- `check.lua`: comprueba con el motor del propio juego que todos los ejercicios y lecciones son jugables y juega partidas de prueba.
  `luajit check.lua ../JaqueTactico`
- `dev.lua`: guion de pruebas y capturas. Cópialo dentro de `../JaqueTactico` y ejecuta
  `JT_SCRIPT=tour love .` (también `all`, `solve`, `blunder` y `cover`, que genera `cover.png`).
  Las imágenes quedan en la carpeta de guardado de LÖVE (`jaquetactico/`). **Bórralo antes de empaquetar.**

## Ejercicios (`../JaqueTactico/puzzles.lua`)

Son posiciones propias, compuestas por programa y verificadas con Stockfish (`npm install stockfish`, `pip install chess`):

1. `compose.py SEMILLA salida.jsonl SEGUNDOS [rare]`: crea posiciones tranquilas al azar, busca un motivo táctico
   y solo guarda las que Stockfish confirma como única jugada ganadora. Con `rare` se centra en los temas escasos.
   (`gen.py` hace lo mismo a partir de partidas del motor; da posiciones más naturales para «piezas colgadas».)
2. `classify.py *.jsonl > cls.json`: asigna tema (horquilla, clavada, enfilada...) y redacta la explicación.
3. `select.py`: elige los ejercicios por tema, los revalida a más profundidad y escribe `puzzles.lua`.

Las lecciones están en `../JaqueTactico/lessons.lua`.
Para publicar: `cd fuente/JaqueTactico && zip -9 -r -X ../../juegos/JaqueTactico.love . -x '.*'`
