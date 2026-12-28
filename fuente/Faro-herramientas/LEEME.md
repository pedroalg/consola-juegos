# Faro: cómo está hecho

Puzle de luz para LÖVE 11.5: se giran espejos, prismas y lentes para que cada barco reciba justo su color.
Gráficos pintados desde la 0.2; los sonidos siguen hechos por código (`sonido.lua`).

- `motor.lua`: reglas de la luz y programa que resuelve niveles (también da las pistas). Arriba explica cada pieza.
- `niveles.lua`: 24 niveles para uno y 12 a dobles. Lo escribe `genera.sh` a partir de `recetas.lua`; no editar a mano.
- `juego.lua`: la partida (giros, deshacer, pista, conchas). `dibujo.lua`: aspecto. `sonido.lua`: efectos. `main.lua`: pantallas y controles.
- `red.lua`: la anfitriona lleva la partida y manda cómo está tras cada cambio; la invitada pide sus giros.
  A dobles, `d` dice de quién es cada pieza (1 rojas y redondas, 2 azules y cuadradas; sin `d`, de los dos). Tocar una del otro se la señala.
  Si se corta o el otro se va, quien queda puede girarlas todas.

## Niveles

`sh genera.sh 12` rehace todos (minuto y medio). Cada receta dice qué piezas lleva y lo enredado que debe ser (`nodos`);
se montan muchos tableros, y solo valen los de solución única. `toques` es el mínimo de giros. Sale distinto cada vez.

## Imágenes (28-12-2026)

Siete láminas de ElevenLabs (gpt-image-2.5-sunburst, 2K, calidad alta; 2.709 créditos), flujo
https://elevenlabs.io/app/flows/0Mm9M0NYlxkvIDUs51ZE. Originales en los archivos del proyecto, `faro/originales/`.

- `python3 imagenes.py <originales>` recorta `img/` y `cover.png` (Pillow, numpy, scipy).
- Las piezas están pintadas desde arriba y sin sombra porque el juego las gira. La vela va aparte (`vela.png`) para teñirla.
- El color vivo se reserva para la luz y para quien la pide. Los rayos son `rayo.png` (un corte) y `brillo.png`, en suma.
- Un mar por capítulo (`mar1` a `mar4`); a dobles cambia cada tres niveles.

## Pruebas

`GZ=juega|fotos|red sh probar.sh` (opciones dentro). Después de rehacer niveles, pasar `juega` y `red`.

Empaquetar: `cd fuente/Faro && rm -f ../../juegos/Faro.love && zip -9 -r -X ../../juegos/Faro.love . -x '.*'`
