# Herramientas de Bigotes

El juego usa imágenes renderizadas en 3D con Blender desde Python (`pip install bpy opencv-python-headless`), sin arte externo.

## Arte (`arte/`)
- `kit3d.py`: materiales, geometría y cámara. `piezas.py`: muros, suelos, repisas, ventanas, faroles y atrezo. `fondos.py`: fondos con profundidad.
- `bichos.py`: Bigotes y su esqueleto; cada animación es una función de poses. `fauna.py`: perros, ratas, cangrejo, escarabajo, aves, vecina y pescado.
- `empaquetar.py`: recorta todo y crea `../Bigotes/arte/` y `../Bigotes/datos.lua` (necesita `pngquant`). `caratula.py`: `cover.png`.

```
python3 piezas.py /tmp/piezas [nombre...]
python3 bichos.py /tmp/bichos gato [animación...]
python3 fauna.py /tmp/bichos [bicho...]
python3 nube.py /tmp/bichos [animación...]
python3 fondos.py /tmp/fondos [nombre...]
python3 vinetas.py /tmp/vin [nombre...]   # v_*.jpg, se copian a ../../Bigotes/arte/ después de empaquetar
python3 empaquetar.py /tmp/piezas /tmp/bichos /tmp/fondos ../../Bigotes
```
El empaquetado necesita todos los renders; con dos núcleos tardan alrededor de una hora.

## Sonido
- `python3 sonidos.py ../Bigotes/snd ../CapaYAcero/snd`: efectos, ambientes y música (partituras en el propio archivo; necesita `fluidsynth` y `fluid-soundfont-gm`).

## Pruebas
- `luajit check.lua ../Bigotes [nivel]`: comprueba con la física real que cada nivel se puede terminar y que todos los pescados se alcanzan.
- `luajit velocidad.lua ../Bigotes`: mide la velocidad y el salto en llano; falla si el gato pasa de su tope.
- `luajit bichos_prueba.lua ../Bigotes`: un jugador torpe recorre los niveles; cuenta qué hacen los enemigos y cuánto daño reciben.
- `luajit jefe_prueba.lua ../Bigotes`: 30 combates automáticos contra el Mastín. `jefe_salto.lua`: margen para esquivar su embestida.
- `luajit coop_prueba.lua ../Bigotes [pérdida] [retardo] [nivel] [jefe] [semilla]`: dos consolas simuladas en un proceso, con pérdidas, retardo y cortes.
- `T=100 PERDIDA=.1 CORTE=92 sh probar_red.sh`: dos copias reales en LÖVE con la red falsa de Golazo; capturas en `/tmp/red_fotos`.

- **Antes de publicar, prueba con `LOVE_GRAPHICS_USE_OPENGLES=1 love .`**: reproduce la precisión reducida de los efectos en iPhone y iPad. Los efectos se crean siempre con `D.shader`, no con `love.graphics.newShader`.

## Historia y dobles
- `historia.lua`: viñetas (texto e imagen), capítulos y cuándo salen. Los bocadillos y los personajes se colocan en `levels.lua` (`B.say`, `B.npc`, `B.thief`, `B.boss`, `B.gold`, `B.toldo`).
- `coop.lua`: cooperativo con `consola.red`. La anfitriona lleva a Bigotes, los enemigos y las cajas; la invitada calcula solo a Nube y manda su posición. Lo que pasa una sola vez va por `enviar`; lo continuo, por `enviarRapido`. Si se corta, cada una sigue en solitario donde estaba.
- Hecho: capítulo 1 (niveles 1 a 3, jefe el Mastín). Pendiente: capítulos 2 a 5.

Los mapas están en `../Bigotes/levels.lua`, los ambientes en `themes.lua`, las reglas y la inteligencia de los enemigos en `game.lua`, y el decorado, las luces y el tiempo en `scene.lua`.
Para publicar: `cd fuente/Bigotes && zip -9 -r -X ../../juegos/Bigotes.love . -x '.*'`
