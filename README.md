# Juegos de la Consola

Catálogo de juegos para **Consola** (LÖVE 11.5 en iPhone/iPad).
La app lee `catalogo.json` desde:

    https://raw.githubusercontent.com/pedroalg/consola-juegos/main/catalogo.json

y al pulsar **Actualizar** (arriba a la izquierda en Cartuchos) descarga a su carpeta Documents los `.love` nuevos o cambiados.
La dirección del catálogo se cambia en **Ajustes** (el engranaje).

## Formato de `catalogo.json`

```json
{
  "juegos": [
    {
      "nombre": "Golazo",
      "archivo": "juegos/Golazo.love",
      "dobles": ["consolas", "aqui"],
      "descripcion": "Fútbol con comentaristas. Partidos rápidos contra la máquina, contra otra persona o entre dos consolas."
    }
  ]
}
```

| Campo | Qué es |
|---|---|
| `nombre` | El que se ve en el cartucho y en la ficha. |
| `archivo` | El `.love`: relativo a `catalogo.json` o una URL completa (`https://...`). Si ya hay uno con el mismo nombre de archivo en el dispositivo, se sustituye. |
| `dobles` | Lista con las formas de jugar dos: `"consolas"` (cada uno en su consola, con `consola.red`) y `"aqui"` (los dos en el mismo aparato). `[]` si es solo de uno. Sale como chapa en el cartucho. Si falta, la Consola solo puede averiguar si el juego usa `consola.red`. |
| `descripcion` | Una o dos frases: de qué va y cómo son las partidas (cortas, tranquilas…). Sale en la ficha, y con ella «¿A qué jugamos?» elige cartucho. |

**No hay que poner** tamaño, fecha, versión ni hash: la Consola los averigua sola.
- **Qué ha cambiado**: le pregunta al servidor si el `.love` es distinto del que tiene. Basta con subir el nuevo.
- **Versión**: la lee de `version.lua`, en la raíz del `.love`, con una sola línea: `return '1.4'`. Súbela en cada publicación.
- **Fecha y novedades**: las del último commit que tocó ese `.love`. La primera línea del mensaje se ve en la ficha, así que escríbela para quien juega: `Golazo 3.16: dos comentaristas y zoom de cámara`.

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

## Jugar entre dos consolas (`consola.red`)

Dos Consolas en la misma wifi se conectan desde los cartuchos (botón con dos personas, arriba a la derecha): una muestra un código de seis cifras y la otra lo escribe.
La conexión es de la Consola, no del juego: aguanta al cambiar de cartucho y vuelve sola tras un corte. El juego solo envía y recibe.
Al abrir en una consola un juego que usa `consola.red`, se abre también en la otra si está en los cartuchos. Las dos necesitan **el mismo `.love` exacto**.

Ejemplo completo y corto: `fuente/EjemploRed/main.lua`.

### Empezar

```lua
local hayRed, red = pcall(require, "consola.red")
if not hayRed then red = nil end   -- Consola antigua, Android u ordenador: juego de uno
```

Haz el `require` **al arrancar** el juego: es lo que avisa a la otra consola. Un juego que no lo hace no molesta a la otra.

### Funciones

| Función | Qué hace |
|---|---|
| `red.listo()` | `true` si la otra consola está en este mismo juego y se puede jugar. Si no, `false` y el motivo: `"sin conexion"`, `"fuera"` (en los cartuchos o en un juego sin red), `"otro juego"`, `"otra version"`. |
| `red.anfitrion()` | `true` en una de las dos y `false` en la otra. Úsalo para decidir quién manda y quién es el jugador 1. |
| `red.sesion()` | Número que cambia cada vez que `listo()` pasa a `true`. Si cambia, empieza de cero o reenvía todo el estado. |
| `red.enviar(v)` | Envío **seguro**: llega siempre y en orden. Para goles, menús, elegir equipo, revancha. |
| `red.enviarRapido(v)` | Envío **rápido**: puede perderse alguno, y nunca llega uno viejo después de uno nuevo. Para posiciones, unas 30 veces por segundo. |
| `for v in red.mensajes() do` | Recorre lo que ha llegado. Llámalo en cada `love.update`. |
| `red.recibir()` | El siguiente mensaje, o `nil` si no hay más. |
| `red.estado()` | `"apagado"`, `"esperando"`, `"buscando"`, `"conectado"` o `"reconectando"`. |
| `red.conectado()`, `red.nombre()`, `red.ping()` | Si hay enlace, nombre de la otra consola y retardo en milisegundos (`nil` si no hay). |

`v` puede ser un número, texto, booleano o tabla (con tablas dentro), hasta 64 KB. Las claves, textos o números; las listas, sin huecos.
`enviar` y `enviarRapido` devuelven `false`, sin dar error, si `listo()` es `false`.

### Esquema recomendado: una manda

El anfitrión calcula la partida y envía cómo está todo; la otra envía sus controles y dibuja lo que recibe. Así nunca se separan, aunque los cálculos difieran.

```lua
function love.update(dt)
  if red and red.listo() then
    if red.sesion() ~= sesion then sesion = red.sesion(); empezarPartida() end
    for m in red.mensajes() do
      if type(m) == "table" then
        if m.t == "estado" then aplicarEstado(m)          -- solo le llega a la invitada
        elseif m.t == "mando" then mandoDelOtro = m end   -- solo le llega al anfitrión
      end
    end
    espera = espera - dt
    if espera <= 0 then
      espera = 1 / 30
      if red.anfitrion() then red.enviarRapido(estadoCompleto())   -- { t = "estado", ... }
      else red.enviarRapido(leerControles()) end                   -- { t = "mando", ... }
    end
  end
end
```

### Consejos

- Cada mensaje rápido debe bastarse solo (el estado completo, no «lo que ha cambiado»), porque alguno se pierde.
- Las pulsaciones sueltas (chutar, pasar) van con `enviar`, o como contador dentro del mensaje rápido, para que no se pierdan.
- Entre un mensaje y el siguiente, suaviza las posiciones. Mueve al jugador propio en el acto, sin esperar a la otra consola.
- Redondea las posiciones: un entero ocupa de 2 a 4 bytes y un decimal hasta 9. Procura que cada mensaje rápido baje de 1200 bytes.
- Comprueba lo que recibes (`type`, `tonumber`) antes de usarlo.
- A dobles no pares la partida solo en una consola: envía la pausa a la otra.
- Si `listo()` pasa a `false` a mitad de partida, avisa y sigue contra la máquina o espera. Un corte tarda de 3 a 5 segundos en notarse.

## Publicar un juego nuevo (también desde una sesión de Claude en la nube)

1. El juego es una carpeta con `main.lua`, `conf.lua` y `cover.png` en la raíz, para LÖVE 11.x, siguiendo las reglas de arriba.
   Debe funcionar con pantalla táctil, teclado y mando (`love.touchpressed`, `love.keypressed`, `love.gamepadpressed`).
2. Empaquetar: `cd mi-juego && zip -9 -r -X ../juegos/MiJuego.love . -x '.*'`
   (`main.lua` tiene que quedar en la raíz del zip, no dentro de una subcarpeta).
3. Añadir la entrada a `catalogo.json`, con `dobles` y `descripcion`.
4. `git add -A && git commit -m "Añade MiJuego" && git push`
5. En el iPad: Cartuchos → **Actualizar**. GitHub puede tardar hasta ~5 minutos en servir la versión nueva.

Para una versión nueva de un juego existente, basta con subir el número de `version.lua`, sustituir su `.love` y hacer push.

## Otras formas de instalar un `.love`

- En la Consola: **Ajustes → Añadir un .love desde Archivos**.
- En Archivos: **En mi iPad → Consola**, arrastrar o copiar el `.love` ahí.
- Abrir un `.love` (descargado, AirDrop, Archivos) y elegir **Abrir en Consola**: se copia a la biblioteca.
- En la lista, deslizar hacia abajo recarga los juegos locales. Para borrar uno, mantenlo pulsado o abre su ficha (ⓘ).
