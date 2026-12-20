# Juegos de la Consola

Catálogo de juegos para **Consola** (LÖVE 11.5 en iPhone/iPad).
La app lee `catalogo.json` desde:

    https://raw.githubusercontent.com/pedroalg/consola-juegos/main/catalogo.json

y al pulsar **Actualizar** (arriba a la izquierda en la Biblioteca) descarga cada `.love` a su carpeta Documents.
Una pulsación larga en ese botón permite cambiar la dirección del catálogo.

## Formato de `catalogo.json`

```json
{
  "juegos": [
    { "nombre": "Bigotes", "archivo": "juegos/Bigotes.love" }
  ]
}
```

`archivo` puede ser relativo a `catalogo.json` o una URL completa (`https://...`).
Si ya existe un juego con el mismo nombre de archivo en el dispositivo, se sustituye.

## Reglas para que un juego funcione bien en la Consola

**Controles** (obligatorio en todos los juegos):
- Teclado, mando y pantalla táctil a la vez: `love.keypressed`, `love.gamepadpressed`/`isGamepadDown`, `love.touchpressed/moved/released`.
- Botones virtuales táctiles visibles al empezar solo en iOS/Android.
- **Se ocultan** en cuanto se pulsa cualquier tecla (`love.keypressed`) o un botón del mando (`love.gamepadpressed`), y **vuelven** al tocar la pantalla (`love.touchpressed`).
- **Tamaño limitado**: calcula la unidad como `u = math.min(math.min(w, h)/100, 4.2)` (en puntos, con `love.graphics.getDimensions()`), para que en iPad no salgan gigantes. Respeta `love.window.getSafeArea()`.
- Los textos de ayuda cambian según el modo ("Toca la pantalla" / "Pulsa Intro o A").

**Salir del juego** (lo hace la Consola, no el juego):
- La Consola pone un botón con una casa, pequeño y semitransparente, en la **esquina superior izquierda**. Si lo mantienes pulsado, vuelves a los cartuchos.
- Con teclado: **Cmd+.**, **Cmd+W** o **Cmd+Esc**. Con mando: botón **Home** o **Select+Start** a la vez.
- Por eso, el juego **no debe poner controles ni HUD importante en el rincón superior izquierdo** (unos 50×50 puntos dentro del área segura).
- No uses esas combinaciones para otra cosa. `love.event.quit()` también vuelve a los cartuchos.

**Carátula** (`cover.png`):
- PNG de **512×512** en la **raíz** del `.love`, junto a `main.lua`.
- La Consola la muestra como etiqueta del cartucho; si no hay, usa la inicial del juego.
- El 30 % inferior queda tapado por la franja con el nombre: pon lo importante arriba y no hace falta escribir el título.
- Mejor dibujarla con el arte del propio juego (mismos colores y personajes). Las fuentes SVG están en `caratulas/`.

## Publicar un juego nuevo (también desde una sesión de Claude en la nube)

1. El juego es una carpeta con `main.lua`, `conf.lua` y `cover.png` en la raíz, para LÖVE 11.x, siguiendo las reglas de arriba.
   Debe funcionar con pantalla táctil, teclado y mando (`love.touchpressed`, `love.keypressed`, `love.gamepadpressed`).
2. Empaquetar: `cd mi-juego && zip -9 -r -X ../juegos/MiJuego.love . -x '.*'`
   (`main.lua` tiene que quedar en la raíz del zip, no dentro de una subcarpeta).
3. Añadir la entrada a `catalogo.json`.
4. `git add -A && git commit -m "Añade MiJuego" && git push`
5. En el iPad: Biblioteca → **Actualizar**. GitHub puede tardar hasta ~5 minutos en servir la versión nueva.

Para una versión nueva de un juego existente, basta con sustituir su `.love` y hacer push.

## Otras formas de instalar un `.love`

- En Archivos: **En mi iPad → Consola**, arrastrar o copiar el `.love` ahí.
- Abrir un `.love` (descargado, AirDrop, Archivos) y elegir **Abrir en Consola**: se copia a la biblioteca.
- En la lista, deslizar hacia abajo recarga los juegos locales; deslizar a la izquierda borra uno.
