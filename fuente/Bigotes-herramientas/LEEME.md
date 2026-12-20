# Herramientas de Bigotes

- `check.lua`: comprueba con la física real del juego que cada nivel se puede terminar y que todos los pescados se alcanzan.
  `luajit check.lua ../Bigotes [nivel]` (el nivel 1 necesita cajas para un muro y el comprobador no las usa).
- `cover_dev.lua`: genera `cover.png`. Cópialo como `dev.lua` dentro de `../Bigotes` y ejecuta `love .`; la imagen queda en la carpeta de guardado de LÖVE (`bigotes/cover.png`).

Los niveles están en `../Bigotes/levels.lua` y los ambientes en `../Bigotes/themes.lua`.
Para publicar: `cd fuente/Bigotes && zip -9 -r -X ../../juegos/Bigotes.love . -x '.*'`
