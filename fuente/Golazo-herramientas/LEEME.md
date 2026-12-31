# Herramientas de Golazo

Necesitan `love` (11.5) y `xvfb-run` (en Ubuntu: `apt-get install love xvfb`).
`probar.sh` copia `../Golazo` a una carpeta temporal, añade `dev.lua` y arranca el juego sin pantalla.
Las imágenes quedan en `~/.local/share/love/golazo/`.

- `GZ=sim N=8 sh probar.sh`: partidos CPU contra CPU acelerados, con goles, tiros y en qué acaba cada tiro.
- `GZ=human N=6 sh probar.sh`: un jugador automático sencillo contra la CPU en las tres dificultades.
- `GZ=shots sh probar.sh` (con `MOB=1` muestra los botones táctiles): capturas de menús, partido, pausa y final.
- `GZ=film SKIP=900 sh probar.sh`: 24 fotogramas seguidos de un partido.
- `GZ=cover sh probar.sh`: genera `cover.png` (cópiala a `../Golazo/cover.png`).

Código: `../Golazo/match.lua` (reglas, física e IA), `draw.lua` (dibujo), `main.lua` (menús, controles, marcador).
Para publicar: `cd fuente/Golazo && zip -9 -r -X ../../juegos/Golazo.love . -x '.*'`

## Gráficos renderizados
- `python3 sprites.py ../Golazo/sprites` (unos 5 minutos): modela a los futbolistas en 3D, los ilumina y guarda por capas
  (piel, pelo, camiseta, segundo color según el patrón, pantalón, medias, botas, contorno, brillo y sombra proyectada)
  en 8 direcciones y 20 poses: quieto, 8 de carrera, armar el chut, chut, plancha, caído, estirada, celebración y saque de banda.
  Cada `jugN.png` lleva dos capas (R,G y B,A) y el juego las tiñe con los colores del equipo mediante un shader.
  También genera el balón que rueda (`balon.png`, `balon_luz.png`) y la textura del césped (`cesped.png`).
  Con `rapido` como segundo argumento solo rehace balón y césped.
- `python3 portada.py fondo.png ../Golazo/cover.png`: pega un jugador en alta resolución sobre el fondo de `GZ=cover`.

## Nombres, aspecto y escudos
- `Golazo/liga.lua` tiene los nombres reales de los jugadores (11 por equipo, orden: portero, LI, DFC, DFC, LD, MI, MC, MC, MD, DC, DC) y su aspecto (piel y pelo, tabla `aspecto`). Es opcional: si se borra, el juego usa nombres y aspectos inventados.
- `Golazo/escudos/<SIGLAS>.png` son los escudos de los clubes (uso personal, bajados de github.com/luukhopman/football-logos). Si se borra la carpeta, el juego dibuja escudos propios con los colores del club.

## Competiciones
- `Golazo/comp.lua`: liga a una vuelta (19 jornadas) y copa de 16 equipos. Se guardan en `competicion_liga.txt` y `competicion_copa.txt` de la carpeta de guardado. Prueba: `GZ=comp sh probar.sh`.

## Música y sonidos
- `python3 sonidos.py` genera por síntesis todos los `.ogg` de `Golazo/snd` (necesita numpy, scipy y ffmpeg).

## Versión
- El número está en `Golazo/version.lua`. Al publicar cambios: súbelo y ejecuta `python3 version.py`, que lo estampa en la carátula a partir de `cover-base.png`. El menú del juego también lo muestra.
- Desde la 2.10 la grada, el gol, las reacciones y los golpeos de balón son grabaciones reales de Mixkit y Pixabay (licencia de uso libre dentro de un juego, sin redistribuir los archivos sueltos). `sonidos_reales.py` las recorta y nivela; los originales no están en el repositorio.

## 3.0: tácticas, manejo y movimiento
- Formaciones y actitudes en `match.lua` (`FORMS`, `STYLES`, `M.setTactics`); la táctica habitual de cada equipo en `teams.lua` (`TACT`).
- Manejo: quiebro (`feint`), pase al hueco (`throughTo`, botón B toque), cambio de jugador dirigido (`M.switchPlayer` con dirección), portero que sale en el mano a mano.
- Sprites: 35 poses (0 parado, 1-12 carrera, 13-20 trote, 21 armar, 22 golpeo, 23 plancha, 24 caído, 25 estirada, 26 celebración, 27 saque, 28 guardia, 29 salto, 30 pase, 31 lamento, 32 control, 33 levantarse, 34 portero con balón). La hoja va en bloques de 32 poses (`WRAP` en `sprites.py`, mismo cálculo en `draw.lua`) para no pasar de 4096 px de ancho; caben hasta 64 sin tocar nada más.
- 3.2: tiro colocado o fuerte según la carga (`M.PLACED`), vaselina (`chip`, `keeperOut`), control orientado en la función de control del balón.
- `GZ=salida sh probar.sh`: coloca el balón en un central y escribe dónde se pone cada compañero (para revisar la salida de balón).
- 3.4 reglamento: `foul`/`offside` en `match.lua` (fase `foul`, luego `M.restart` con `freekick` o `penalty`; barrera en `rs.wall`), expulsados con `p.off`, tanda en `M.startShootout`/`M.nextPen` (`m.shoot`, resultado en `m.pens`). `GZ=reglas` saca capturas; `TANDA=2 GZ=sim` fuerza tandas.
- 3.5 ambiente: `sprites.py ... rapido` genera también `desgaste.png` (capa de desgaste de todo el campo). Noche y lluvia en `draw.lua` (`R.setCond{night=, rain=}`), lluvia en la física con `m.rain`, sonido `lluvia.ogg` (sintetizado en `sonidos.py`). Repetición del gol en `main.lua` (`recFrame`, `startReplay`, `stepReplay`). Pantalla de opciones (`drawOptions`). `GZ=ambiente` saca capturas.
- 3.6: manejo (`p.shield` protección manteniendo B con rival cerca, entrada de pie `p.pokeA`, ayuda en pases `m.assist`), inercia e inclinación (`p.lean`), falta directa rehecha (`fkShot`, compensa el efecto y no admite corrección con el joystick; `GZ=faltas` saca la tabla de resultados), árbitro (`m.ref`, `updateRef`, `m.everyone`; enseña la tarjeta con la pose 39), presentación con alineaciones (`drawIntro`) y resumen de descanso y final (`drawSummary`, `match.stats`); `GZ=presentacion` saca capturas. 40 poses: 35 proteger, 36 entrada de pie, 37 despeje de puños, 38 forcejeo, 39 tarjeta.
- 3.7 menús: tira de ayudas al pie (`keyHints`, `menuHints`), tarjeta de lo que se va a jugar en la portada (`drawPreview`), pausa con marcador y controles, fundido entre pantallas (`app.fade`). `GZ=menus` saca capturas m-*.png.
- 3.8 aspecto: `python3 sprites.py <dir> extras` (unos 6 min) genera solo las capas de peinado, barba y cinta (`jug7..9.png`) y `dorsal.lua` (posición y perspectiva del dorsal por pose). Rasgos por jugador en `liga.lua` (`rasgos`), aplicados en `match.lua` (`p.look`, `p.hs`, `p.ws`). `GZ=aspecto` pone a los dos equipos en fila (`T1`, `T2` eligen equipos); `RES=2560x1440` prueba a resolución de tableta. Saques: el lanzador corre de cara hasta el balón.
- 3.9: el que saca queda clavado en el sitio (antes conservaba el impulso y se iba patinando, sobre todo en la banda). `GZ=deriva` mide cuánto se separa del balón.
- 3.10: atributos por jugador (`atributos` en liga.lua: tiro, pase, regate, entrada y pie; `M.setAttrs`, `weakSide` en match.lua) y órdenes rápidas sin pausar (`quickOrder` en main.lua: teclas 1-2-3 o Q/E, L1/R1 en mando, botón DEF/EQU/ATA táctil).
- 3.11: cambios y banquillo (`suplentes` en liga.lua, `tm.bench`, `M.substitute` en match.lua; pantalla `drawSubs` en la pausa; la máquina cambia al más cansado desde el 60).
- 3.12: jugadas a balón parado (`setupSet`, `setDeliver`, `m.rs.set` en match.lua; B cambia de jugada y A saca; HUD en main.lua). `GZ=jugadas` prueba cada jugada 30 veces.
- 3.13 movimientos: 55 poses (40 volea, 41 chilena, 42 plancha, 43 estirada alta, 44 salida a los pies, 45 blocaje, 46 rodillas, 47 brazos en cruz, 48 cabizbajo, 49 bicicleta, 50 rodar, 51 protesta, 52 pecho, 53 muslo, 54 pedir el balón). `python3 sprites.py <dir> desde 40` dibuja solo las poses desde esa y las pega en las hojas que ya haya en <dir>. Temporizadores en match.lua (`ANIMT`, `m.celeb`, `p.celebK`, `p.feintK`, `p.trapK`, `p.diveKind`). `JOG=3 GZ=anim` y `GZ=celebra` sacan capturas.
- 3.14 dos consolas en red (`consola.red`): `net.lua` empaqueta el estado en una cadena de 239 caracteres imprimibles (`N.pack`/`N.unpack`, 30 por segundo con `enviarRapido`) y lo demás (goles, tarjetas, saque en curso, sucesos para sonidos y rótulos) va por `enviar` (`N.hud`, `N.events`). En `main.lua`: modo 4 «En red», `net.role` (`host` calcula, `guest` dibuja y envía controles), `netPump`, `netMsg`, `guestUpdate`, `netDrop`. La invitada no llama a `M.update`: su partido solo recibe posiciones y posturas (`p.nd`, `m.net`). Sin repetición del gol ni cambios en red. Prueba: `T=60 sh probar_red.sh` lanza dos copias con `red_falsa.lua` (UDP local; `PERDIDA=0.2`, `CORTE=25`, `PAUSA=1`).
- 3.15 arte generado (ElevenLabs, cuenta de Pedro; originales en la carpeta del proyecto `golazo/arte/`, no en el repo): `python3 arte.py <carpeta>` prepara `sprites/cesped.png` (solo detalle, capa sobre las franjas), `grada.jpg` (público, se repite a lo largo), `vallas.png` (8 carteles de marcas inventadas, 320x72 cada uno), `banquillo.png`, `fondo.jpg` (fondo de menús, `backdrop()` en main.lua) y `cover-base.png`. En draw.lua: gradas, vallas y banquillos en `drawPitch` (si falta una imagen se dibuja lo de antes) y la cámara deja ver 11-13 m fuera del campo. `GZ=arte` (y `NOCHE=1`) saca capturas de esquinas, banda y portería.
- 3.16 comentaristas y zoom. `voz.lua`: 70 frases en `snd/voz/` (narrador «Mario» y comentarista «Aaron Abad», voces de la biblioteca de ElevenLabs, modelo eleven_v4; tomas originales y `cortes.txt` en la carpeta del proyecto `golazo/voz/`, no en el repo; `python3 voces.py <carpeta>` las recorta). Cola de frases: nunca dos a la vez, gol/penalti/tarjeta cortan lo que suene, lo que espera más de 5 s se descarta, frases de relleno (`c_rato*`) cada 22-40 s tranquilos. Se dispara desde `handleEvents` (`Voz.events`) y `Voz.update`; funciona igual en la consola invitada. Opción «Comentaristas». `GZ=voz` juega un partido a 6x y apunta lo que se dice. Zoom: `R.setZoom(k)` cambia los píxeles por metro (`ZOOMS` en main.lua: Lejos .85, Normal 1, Cerca 1.3, Muy cerca 1.6), en Opciones y en la pausa (`pauseOpts()`); `ZOOM=n GZ=arte` para capturas. Ajustes 12 y 13 de `ajustes2.txt`.
- 3.18: al apuntar a un palo el tiro va 0,75-0,95 m por dentro (`M.AIM_IN`) y la rosca del colocado se compensa según el tiempo de vuelo; el efecto tras golpear solo cuenta desde que se mueve el joystick (`b.after.free`); el portero lee la rosca (`crossAt`) y, si ha salido, ataja a su altura; una entrada en plancha roba una sola vez (`p.slideHit`); el jugador del humano guarda la distancia en los saques rivales; el partido llena la pantalla (`V.lienzo(false)`, `R.setView`, márgenes seguros `V.top/right/bottom`); rótulo de repetición. `dev-medidas.lua` (copiar como `dev.lua` junto al juego): `GZ=medir|t2|banda|varios|peli` para medir partidos, tiros, saques de banda, entradas y sacar tiras de capturas.

## 3.19: gestos en varios tiempos

Poses nuevas (55 a 63; la hoja queda llena, 64): 55 final del chut, 56 arranque de la entrada, 57 impulso de la estirada, 58 caída de costado, 59 saque de banda soltando, 60 recorte, 61 cabezazo, 62 y 63 defensa perfilado. La 23 (entrada) se rehízo sentada sobre la cadera. `poseOf` (draw.lua) las encadena: chut = golpe y final con saltito (`kickA` dura .34, solo dibujo); entrada = arranque, resbalón, sigue sentado y rodilla en tierra; estirada = impulso, vuelo, caída de costado, tendido y se incorpora; cabezazo = salto y latigazo; quien defiende cerca del que lleva el balón va perfilado mirándole.

`SOLO=23,57 DIRS=0,1 python3 sprites.py <dir> desde 0` dibuja solo esas poses y direcciones; con cuatro procesos (dos direcciones cada uno) y pegando las filas, nueve poses salen en menos de un minuto. `dev-medidas.lua`: `GZ=peli POSE="p.slide>0"` captura solo los fotogramas en que algún jugador cumple la condición y apunta su posición en pantalla para recortar tiras.

## 3.21: peinados, 16 direcciones, portero y césped

- Cabeza un 6 % mayor y pelo con volumen (casquete y flequillo como piezas de material `hair`, con vetas de mechones). Melena, coleta, moño y rizado rehechos a esa medida.
- Tercer bloque de poses (64-95): la hoja pasa a 4096x3072, unos 503 MB de texturas entre las diez hojas (antes 335). Si algún aparato va justo de memoria, es lo primero que mirar.
- 64-84 son parado, carrera y trote girados 22,5 grados (`'idle+'`, `'run+'`, `'jog+'`): `poseOf` elige entre 16 direcciones para esas poses (`p.d16`). El resto de gestos sigue en 8.
- Portero: 85 estirada a media altura, 86 despegue de la alta, 87 se incorpora de lado, 88 armado ante el tiro, 89 atrapa por alto (`p.catchHi`). Se mueve con pasos laterales (62-63) mirando al balón, y al encajar un gol termina la estirada y se queda en el suelo. Quedan libres 90-95.
- En red la pose viaja con 7 bits (antes 6): las dos consolas tienen que tener la 3.21.
- `cesped.py` hace la baldosa de césped por código, sin juntas (ruido periódico). `sprites_par.sh todo` (en /mnt/project-files/golazo/analisis/) dibuja todo con un proceso por dirección en unos 5 minutos.

## 3.23: cuarto bloque de poses y media resolución en móviles

- La hoja pasa a 4096x4096 (128 poses, todas ocupadas). A resolución entera son unos 670 MB de texturas; por eso `R.load` reduce las hojas a la mitad cuando el lado corto de la pantalla tiene menos de 1300 píxeles (`TEXK = 2`, unos 170 MB). `GZ_MEDIA=1` y `GZ_ENTERA=1` fuerzan una u otra para probar.
- Carrera de 16 fotogramas (1-12 y 96-99; medias direcciones 65-76 y 104-107) y trote de 12 (13-20 y 100-103; 77-84 y 108-111). Andar 112-119 (solo 8 direcciones).
- 90 final del pase, 91 centro o balón largo, 92 frenazo, 93 arrancada, 94 se agacha antes del cabezazo, 95 tropiezo, 120 y 121 parado (peso en una pierna, brazos en jarras), 122 en guardia botando, 123 y 125 celebraciones, 124 el portero saca con la mano, 126 recupera tras meter la pierna, 127 sentado antes de levantarse.
- Ojo al añadir poses al final de `FRAMES`: comprobar el índice real con `enumerate(FRAMES)` (en la 3.21 tres poses del portero salieron cruzadas por contarlas a mano).

## 3.25: jugadores de cuerpo continuo dibujados con Blender

- `cuerpo.py`: el cuerpo como campos de distancia fundidos (tronco, músculos, cabeza con nariz, cejas y orejas, manos con pulgar, botas) y malla por cubos en marcha. La ropa es el propio cuerpo engordado unos milímetros y recortado por zonas. Usa las articulaciones de `sprites.py`, así que las 128 poses son las mismas. `HEAD = 1.3` (cabezón, elegido por Pedro el 31-12) y `BULK` (grosor).
- `blender_hojas.py celdas <dir> k n` dibuja con Cycles (bpy 5.3 por pip, más `scikit-image` y `OpenEXR`) y guarda una .npz por pose; `junta <dir> <sprites>` monta `jug0..9.png` y `dorsal.lua`. Cada dibujo es una tira de 5 celdas: el jugador solo y cuatro copias con cada peinado. Las capas salen de pases propios (AOV) con una marca por material, dibujo de camiseta, barba y cinta. Con 4 procesos de un hilo tarda unos 55 minutos.
- `sprites.py` sigue valiendo para las poses, el balón y el dorsal, pero ya NO para dibujar los jugadores: si se añade una pose, se dibuja con `SOLO=<n> python3 blender_hojas.py celdas ...` y se vuelve a juntar (hay que conservar las .npz o redibujar todo).
- `blender_prueba.py`: vista rápida en color de unas poses.

## 3.26: carrera con rival pegado, peinados y portero

- Fallo: al conducir con un rival pegado los dos se quedaban en la pose fija 38 (carga) y parecían flotar; se ha quitado, siguen corriendo. El defensa perfilado (62-63) ya solo sale si se mueve de lado o hacia atrás, no cuando persigue de frente.
- Quinto bloque de poses (128-159; hoja de 4096x5120): 128-131 paso lateral del portero, 132 estirada a ras de suelo, 133 a mano cambiada, 134 parada con el pie, 135 en el suelo con el balón, 136 se levanta con él, 137 recoge raso, 138 saque de volea, 139 ordena la defensa, 140 batido de rodillas, 141 manda subir. Libres 142-159.
- Peinados: hoja nueva `jug10.png` con `quiff` (tupé) y `fade` (lados y nuca rapados, se pinta con el color de la piel). Códigos nuevos en `rasgos`: f corto degradado, u tupé, v tupé degradado, n moño degradado. El corto (c) se reparte solo entre c, f, u y v (`vary` en match.lua).
- `blender_hojas.py`: `EXTRAS=quiff,fade SINBASE=1` dibuja solo esas copias de peinado y las añade a las .npz existentes (unos 20 minutos las 128 poses).
- La red manda la pose con 9 bits (antes 7): las dos consolas deben tener la misma versión.
- Memoria: 11 hojas de 4096x5120 (unos 900 MB enteras en iPad, 225 MB a media resolución en móvil). Sin probar en iPad.
