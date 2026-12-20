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

## Publicar un juego nuevo (también desde una sesión de Claude en la nube)

1. El juego es una carpeta con `main.lua` (y opcionalmente `conf.lua`) en la raíz, para LÖVE 11.x.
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
