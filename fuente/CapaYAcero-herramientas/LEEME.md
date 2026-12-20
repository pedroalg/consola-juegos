# Herramientas de Capa y Acero

No hace falta LÖVE instalado: usan Python con `lupa` (LuaJIT) y `cairocffi`.

- `python3 run.py . ../CapaYAcero`: arranca el juego con un LÖVE simulado (`mock.lua`), dibuja todos los estados y un autómata recorre el nivel entero (`prueba.lua`). Falla si el nivel no se puede terminar.
- `python3 render.py . ../CapaYAcero salida/`: dibuja capturas de revisión (`fotos.lua`) traduciendo `love.graphics` a cairo.
- `python3 render.py . ../CapaYAcero salida/ caratula.lua`: genera `cover.png`.

El nivel está en `../CapaYAcero/level.lua`; el movimiento y la esgrima en `game.lua`; todo el dibujo en `art.lua`.
Para publicar: `cd fuente/CapaYAcero && zip -9 -r -X ../../juegos/CapaYAcero.love . -x '.*'`
