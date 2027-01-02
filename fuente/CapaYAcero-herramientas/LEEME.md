# Herramientas de Capa y Acero

No hace falta LÖVE instalado: usan Python con `lupa` (LuaJIT) y `cairocffi`.

- `python3 run.py . ../CapaYAcero`: arranca el juego con un LÖVE simulado (`mock.lua`), dibuja todos los estados y un autómata recorre el nivel entero (`prueba.lua`). Falla si el nivel no se puede terminar.
- `python3 render.py . ../CapaYAcero salida/`: dibuja capturas de revisión (`fotos.lua`) traduciendo `love.graphics` a cairo.
- `python3 imagenes.py <carpeta con los png>`: crea `../CapaYAcero/img/` y `cover.png` con las imágenes de ElevenLabs. Los originales están en los archivos del proyecto, `capa-y-acero/imagenes-originales/`. Cambiar `version.lua` antes: la carátula lleva la versión.

El nivel está en `../CapaYAcero/level.lua`; el movimiento y la esgrima en `game.lua`; todo el dibujo en `art.lua`.
Para publicar: `cd fuente/CapaYAcero && zip -9 -r -X ../../juegos/CapaYAcero.love . -x '.*'`

## Cómo se arma un acto (piezas reutilizables)

- `niveles.lua` — la lista de actos. Un acto nuevo es un archivo `nivelN.lua` y una línea aquí.
- `nivelN.lua` — **datos del nivel**: `theme`, `solids` (con `kind`), `back` (decorado sin colisión), `props` (atrezo),
  y según el acto `hazards` (púas), `ropes` (sogas), `levers` (palancas), `water`, `wind`; además enemigos, doblones, faroles y carteles.
- `temas.lua` — **ambientes**: cielo, sol o luna, cordilleras, planos de fondo (`mix` de piezas), agua, niebla, partículas,
  relámpagos, color del contraluz, nieve, y la `music` y el `ambient` del acto.
- `img/` — láminas pintadas de cada acto (`painting` del tema: cielo y horizonte), `portada.jpg` (título) y `tex_*.png`, texturas grises que `K.fill` tiñe
  con el color del material. `render.py` no las carga: para verlas hay que abrir el juego con LÖVE. Si falta una, se dibuja lo antiguo por código.
- `figura.lua` — personajes pintados: coloca las piezas de `img/pj_*.png` sobre el esqueleto que mueve `art.lua` (posturas, capa, muelles). Escalas y puntos
  de giro están ahí; los recuadros, en `piezas.lua` (lo escribe `piezas.py`). `K.sprite` dibuja los objetos pintados.
- Decorado pintado (1.6): `huecos.png` (ventanas, portada, chimenea), `remates.png` (chapitel, cúpula, campanario, portón, reja), `franjas.png` (aleros, cornisas,
  tablones, muelle, balaustrada: `K.strip` las repite en espejo y `K.slope` las recorta en tejado), y `puerto.png` y `casco.png`, que solo se cargan en los temas que las
  piden con `sheets`. Son solo dibujo: donde se pisa lo sigue diciendo `L.solids`.
- `kit.lua` — piezas base (muros, huecos, remates, vegetación, atrezo, edificios). Se amplía por ambiente:
  `kit_puerto.lua` (barcos, muelles, grúa, agua), `kit_palacio.lua` (mármol, lámparas, ventanales, columnas, palancas),
  `kit_sierra.lua` (roca, nieve, pinos, braseros). Un ambiente nuevo es otro `kit_*.lua` que añade a `K.solid`, `K.prop` y `K.sizes`.
- `fondo.lua` — compone los planos del tema con el kit y los guarda en lienzos al cargar el acto.
- `sfx.lua` — efectos, ambiente y música desde `snd/*.ogg` (hechos con ElevenLabs). Un efecto con varias tomas (`clang1`, `clang2`...) las alterna; el número va en `TOMAS`. La `music` y el `ambient` de un tema son `snd/mus_*.ogg` y `snd/amb_*.ogg`.
- `game.lua` — reglas: movimiento, esgrima, enemigos (guard, archer, sailor, halberd, monk, elite), andamios, tejas, rejas, sogas, viento.

## Pruebas

- `python3 run.py . ../CapaYAcero [acto] [v]`: el autómata recorre todos los actos (o uno). Sus rutas están en `rutas/N.lua`.
- `ACT=2 python3 render.py . ../CapaYAcero salida/ fotos2.lua`: capturas de un acto.
- `python3 sonidos.py <carpeta con los mp3>`: recorta e iguala los mp3 de ElevenLabs y crea `../CapaYAcero/snd/`. Los originales están en los archivos del proyecto, `capa-y-acero/sonidos-originales/`.
- `python3 piezas.py <carpeta con las hojas>`: crea `img/pj_*.png`, `objetos.png`, `arboles.png` y `piezas.lua`. Las hojas (3x3 por personaje, 4x4 los objetos) están también en `imagenes-originales/`.

## 2.0: El Capitán de las Sombras (la historia dentro del juego)

El juego pasa a llamarse El Capitán de las Sombras (título, carátula y catálogo). El archivo sigue siendo
`juegos/CapaYAcero.love` y la carpeta de guardado `capayacero`, para que la Consola lo trate como el mismo cartucho.
El guion completo está en el documento «El Capitán de las Sombras: Biblia y capítulo 1».

- `escena.lua`: motor de escenas. Una escena detiene el juego (`G.st = 'scene'`) y es una lista de pasos: réplica,
  acotación, ilustración a toda pantalla (`img/esc_*.jpg`), rótulo, carta, espera de pulsaciones, raya de tinta,
  sonido o función. Se avanza con salto, espada, Intro o un toque; se salta con Esc, Start o tocando arriba a la
  derecha, y al saltarla sus funciones se ejecutan igual. Además: frases sueltas (`E.say`, subtítulos mientras se
  juega), disparadores por lugar, sucesos (`E.event` desde game.lua: rewind, jump2, walljump, parry, hurt,
  guardbreak, turno, fase2, fase3, tiro, bossdown, respawn, door), personajes que no pelean (`E.npc`, `E.walk`)
  y nombres escondidos (se guardan en `nombres.txt`).
- `cap1.lua`: el capítulo 1 como datos: escenas, disparadores, sucesos, nombres y su dibujo propio (vecinos de la
  corrala, figuras del desván, círculo de tiza, nieve de la memoria). Un nivel tiene historia si pone `L.story`.
  Un capítulo nuevo es otro `capN.lua` y su nivel.
- game.lua: enemigos `still=true` (quietos como figuras; un golpe por sorpresa les rompe la guardia), jefe con
  fases cuando el nivel tiene historia (1: espera mientras viven los de `zone='jefe'`; 2: anuncia sus golpes y da
  pasos de lado; 3, con 5 de vida o menos: embestida, cadenas de tres y un tiro de pistola) y queda de rodillas
  en vez de morir. `G.night` oscurece el nivel y saca la luna (tras la campana).
- Personajes nuevos `urraca` e `ibarra` (hojas en piezas.py); ilustraciones `esc_caida, esc_celda, esc_sacristia,
  esc_gabinete` (imagenes.py las pasa a jpg). La carátula ya lleva el título nuevo.
- prueba.lua pasa todas las escenas dibujándolas y luego el autómata recorre el nivel saltándolas.
- Sin hacer del guion del capítulo 1: voces grabadas, sonidos nuevos (matracas, pluma, saeta, viola), remates
  según el lugar, procesión en la calle, patada a la antorcha, corchetes que se rinden en vez de caer.

## 2.1: la historia mientras se juega

A Pedro la 2.0 le pareció «mucho texto e interrupción». Desde la 2.1 solo tres escenas detienen el juego (apertura,
campana y final, las tres acortadas); todo lo demás son frases sueltas de `cap1.lua` (`say` en los disparadores) y los
nombres escondidos salen en una tarjeta que no para la partida (`E.card`). Regla para los capítulos siguientes:
no añadir escenas que paren el juego salvo al abrir y cerrar el capítulo o si se juegan.

## 2.2: historia simple

Pedro: «no se entiende, lenguaje excesivo y rebuscado»; el hilo le vale. Desde la 2.2: castellano llano y actual, unas
doce frases en el capítulo, sin cárcel ni escribano (rebobinar es rebobinar), arranque directo en el tejado con una
frase, y un objetivo siempre a la vista (`E.goal`). Quedan sin usar en cap1: vecinos hablando, voces de la memoria.
El guion largo sigue en el documento como referencia de la historia, no del texto en pantalla.
En esta máquina LÖVE con llvmpipe falla («Illegal instruction»): usar `GALLIUM_DRIVER=softpipe` (lento).

## 2.3: cómic

Pedro: la 2.2 «mucho mejor, aunque un poco simple y seco»; eligió bocadillos, viñetas y objetivo en el mundo.
- `E.bubble`: bocadillo con pico. Las frases sueltas salen sobre quien habla (`C.who` dice quién es); los gritos del jefe, con borde de picos.
- Páginas de cómic en las escenas: `{page={anchos}}`, un paso `{panel={img=, cap=, foot=, says={...}}}` por viñeta y `{page=false}`.
  Las viñetas nuevas son cuadradas (`esc_v_*.png`, 337 créditos cada una: el descuento se acabó).
- `E.setGoal(texto, destino, nombre corto)`: cartel grande 2,5 s y flecha dorada (en el borde con metros, o botando sobre el destino).

## 2.4: historia jugada, sin cuadros

Pedro: no quiere páginas de cómic ni ilustraciones («cuadros») en medio del juego; los globos dentro del juego sí.
- Fuera `page/panel` y todas las `esc_*.jpg` (originales renombrados `sin_usar_*`). El rebobinado ya no es parte del argumento.
- `{brief={...}}`: pantalla de misión al empezar, sobre el nivel. Las réplicas de escena con hablante presente salen como globo.
- La torre se juega (cap1 `C.update`): reja en la ventana y bóveda (solo se sale por la ventana), guardias que suben sin parar
  (`G.addEnemy`), tres tajos a la soga mirando a la izquierda y cae la campana (`G.slay`, `G.flags.campana` abre la reja).
  `C.bot` enseña al autómata de prueba a cortarla.
- Retrato en el globo (`face=`, cabeza de la hoja de piezas) y poses vivas de los personajes que no pelean (art.lua, rama npc).

## 2.5: estética de los textos

Pedro: los carteles amarillos eran «grandes y bestias». Ahora: letra IM Fell English (OFL, font/), el objetivo y las ayudas
los dice «el cronista» en una cinta de pergamino abajo (`ribbon`, `E.tip` desde art.lua), la pantalla de misión es una página
de libro con letra capital (`brief.text`), y los globos son de papel. Los números del marcador son de estilo antiguo.

## 2.6: Torre Farfán

Pedro propuso la fuente Torre Farfán (fontesk.com/torre-farfan-font, OFL, de un libro de Sevilla de 1671). Solo tiene redonda
y le falta algún signo («·»): `tf()` en art.lua la carga con IM Fell de reserva; la cursiva sigue siendo IM Fell.
El botón de descarga de fontesk es /download/42180/ (el otro enlace es publicidad).

## 2.8: la torre y la Urraca guía

- Torre: los guardias trepan por la escalera (`C.climb`, 1,1 s) antes de pelear; la campana se mece a cada tajo (`prop.rot`),
  y al caer deja el yugo arriba (`prop.yoke`), suelta polvo y revienta el suelo.
- Tras la campana, la Urraca (`C.urraca2`) guía la huida: tabla `GUIDE` en cap1.lua (puntos, saltos, condición de reja, frase).
  Espera a que estés a menos de 360 px y corre al siguiente punto; el objetivo «Sigue a la Urraca» apunta a ella.
  En el desván se despide y el objetivo pasa a «Llega a la iglesia».

## 2.9: alguacil y Urraca

- Pedro: «tener que parar más la espada al alguacil». Desde la fase 2 desvía todos los golpes salvo aturdido por una parada
  (o en `recover` tras una carga, en la fase 3). Suceso `bossblock`; a los tres golpes desviados el cronista avisa (`E.note`).
- Pedro: la Urraca se movía «torpe». `npcStep`: los saltos duran lo que una caída real y su altura crece con la distancia,
  la carrera tiene inercia, pose de salto según suba o baje y encaja la caída (`landT`). El pozo lo sube de pared en pared.

## 2.10: detalle y ambiente

- kit.lua: `hemp` (soga trenzada), andamios con largueros, ligaduras, clavos y cubo; tablones de muro con jabalcones.
- Marcador (art.lua `drawHud`): vidas = cruces de Santiago en venera, doblón con cruz, relojes de arena con armazón.
- cap1.lua: `C.back` (lejanía en alarma tras la campana: ventanas, rondas con antorchas, hogueras; `E.drawBack` es el gancho),
  campanas lejanas, y vida en los tejados generada a partir de los `roof` del nivel (palomas, gatos, ropa tendida).

## 2.11: piezas pintadas en lugar de dibujos por código

Pedro encontró «cutres» los dibujos por código de la 2.10 (la ropa tendida, sobre todo). Dos hojas nuevas pintadas con ElevenLabs
(`tejados.png` 4×4 y `marcador.png` 3×3 en la carpeta de originales; 337 créditos cada una, fondo transparente con el parámetro
`background: transparent`). `piezas.py` las pasa a `img/tejados.png` e `img/marcador.png`.

- `tejados`: shirt, sheet, breeches, doublet (ropa tendida, se mece con `lg.shear`), dove, dovePeck, doveUp, doveDown, catSit, catRun,
  bucket, pulley (sin usar), scaffold, rope, coil, loft (palomar).
- `marcador`: cross / crossOff (vidas), doubloon, glass / glassOff (rebobinado), letter (nombres), quill (medallón del cronista),
  arrow (flecha de objetivo), scroll (cinta del cronista, en tres trozos: extremos y centro estirado).
- `K.icon` dibuja un icono sin la luz de la escena; `K.ropeLine` tiende la soga pintada entre dos puntos (andamios, soga de la campana
  y sogas para deslizarse). Si falta la lámina, todo vuelve al dibujo por código de la 2.10.

## 2.12: capítulo más largo

Pedro lo terminó en 3:49. Tres rejas nuevas antes de la torre (`h1` en la casa alta, `h2` antes de los ballesteros, `h3` en la puerta
de la torre) y refuerzos: una reja con `wave={...}` suelta una segunda tanda cuando cae el último de la primera (game.lua, suceso
`wave`). Más guardias y alabarderos tras la torre. De noche, si el jugador se entretiene en un tejado, caen perseguidores a su
espalda (cap1.lua, `C.chaseT`, hasta 5). El alguacil no se toca: a Pedro le pareció bien de dificultad.

## 2.13: voces, premio, cronista y guion pendiente

- Voces (ElevenLabs, eleven_v4, voces de biblioteca; originales en `sonidos-originales/voces/`, cortados a mano con ffmpeg a `snd/v*.ogg`):
  `vm` Montiel, `vu` la Urraca, `vb` Bracamonte, `vi` Ibarra (murmullos) y `vg_alto`, `vg_go`, `vg_wave`, `vg_yield` (guardias).
  `E.voice(who, txt)` suena al salir cada globo; el grito del guardia se elige por el texto (Alto, Refuerzos, rindo).
- Premio: con los 4 nombres, una cruz más de vida (`C.allNames`) y una frase extra en el final.
- `cronista.png`: cara del cronista (`chronicler`, medallón de la cinta) y procesión (`procession`, pasa de noche por el fondo, `C.back`).
- Remates por lugar (game.lua, al morir): junto al borde sale volando del tejado (`e.fall`), contra un muro se estrella (`e.wallT`).
- El último guardia de un grupo, con 1 de vida, puede rendirse (`e.yield`): cuenta como caído para las rejas.

## 2.14: introducción como página de libro del Siglo de Oro

Pedro mandó de ejemplo páginas del Quijote de 1605. `papel.png` (papel antiguo, 3:2, 268 créditos) y `grabados.png` (cabecera `head`,
taco de la capital `initial` sin letra, emblema `emblem`, remate `tail` sin usar y filete `rule`; 337 créditos). `piezas.py` crea
`img/papel.jpg` e `img/grabados.png`. El paso `brief` de escena.lua monta la página; la letra capital la pone la fuente encima del
taco, así sirve para cualquier capítulo.

## 2.15: colgarse de las cornisas

En el aire, pegado a un sólido macizo cuyo borde de arriba queda a la altura de las manos y con sitio libre encima, el jugador se
agarra (`p.hang`, función `ledge` en game.lua). Empujar hacia el borde o saltar sube a pulso (`p.climb`, 0,26 s); saltar empujando
hacia fuera es un salto de muro; abajo suelta. Vale en todos los actos y no cambia el nivel: solo perdona los saltos cortos.
Poses `hang` y `climb` en art.lua. Cartel de ayuda `ledge` al principio del capítulo 1.

## 2.16: más voces y expresiones de época

- `voces.lua`: tabla de frases con grabación propia (`V.T`), para que el globo y la voz digan lo mismo. `V.say(banco, tipo, voz)` elige sin repetir la anterior, suena y devuelve el texto; `V.text(txt)` hace sonar la grabación si el texto de un globo es una de esas frases (lo usa `E.voice`).
- Guardias: tres voces (`snd/vg1_*`, `vg2_*`, `vg3_*`; Ricky, Juanjo Energico y Antonio López) con las mismas frases: `alert` (¡Alto a la justicia!, ¡Dese preso!, ¡Favor al rey!), `atk` (¡A él!, ¡Voto a tal!, ¡Muera el bellaco!), `wave` (¡A mí la guardia!), `yield` (¡Me rindo, cuartel!), `die` (¡Confesión!, ¡Ay!). Cada enemigo recibe `e.voice` (1 a 3, por turno) en `newEnemy`. `bark(e, tipo)` en game.lua: al verte, al atacar (30 %) y al caer (55 %), con una pausa común de 2,4 s para que no hablen todos a la vez. Monjes y el alguacil no usan estos gritos.
- Capitán (`vmk_*`): `pbark(tipo, probabilidad)`: ¡En guardia! al empezar una pelea, ¡Tocado!/¡A fe mía! al herir, Uno menos./Buenas noches, caballeros. al matar, ¡Téngase, bellaco! al parar, ¡Vive Dios!/¡Pardiez!/¡Agh! al recibir. Globo sobre su cabeza (`p.shout`, art.lua).
- Urraca (`vuk_*`), en cap1.lua mientras guía: te llama cada pocos segundos si te quedas atrás, avisa de los perseguidores y celebra alguna estocada; solo si no hay otro globo en marcha.
- Originales en `/mnt/project-files/capa-y-acero/sonidos-originales/voces/v216-*.mp3` (1.050 créditos). `S.take(nombre, i)` en sfx.lua toca una toma concreta.

## 2.17: gatos y aviso de tiro

- Gatos (cap1.lua): al asustarse corren pegados a las tejas hasta el alero de su tejado (`x0`, `x1`) y saltan (`st='jump'`, se desvanecen); antes subían en diagonal por el aire.
- Ballestas y pistola (art.lua, `aimDots`): el aviso de tiro ya no es una línea roja larga sino unas rayitas claras y cortas que se marcan más justo antes del disparo; sigue el destello en la punta.

## 2.18: voces sin pisarse y final hablado

- Las voces van por un solo canal (`S.vsrc` en sfx.lua): los gritos sueltos (`bark`, `pbark`) no salen si ya suena una voz (`S.voiceBusy()`), y las frases de globos y escenas cortan la que suene (`S.voiceStop()`).
- La charla final del capítulo 1 está grabada entera (`snd/vfu_fin1..3`, `vfm_fin1..3`; bancos `vfu` y `vfm` de voces.lua). Se empareja por el texto exacto: si se cambia una frase en cap1.lua hay que cambiarla en voces.lua y volver a grabarla. 247 créditos; originales `v218-*.mp3`.

## 2.19: peleas de espada

- Parada (game.lua): `PARRY_T, PARRY_WIN = 0.56, 0.42` (antes 0.42 y 0.24): vale pulsar hasta 0,42 s antes del golpe. Aviso: cuando ya vale parar (`e.wind - 0.36`), la hoja del enemigo suelta un destello en estrella (`e.tell`, art.lua) y suena un toque; en un amago no sale hasta el golpe de verdad.
- Guardia: botón de parada mantenido (`I.parry`, `p.guarding`): aguanta de frente los golpes de guardias y alabarderos con empujón, sin aturdir. No vale contra el alguacil ni contra virotes (esos piden parada a tiempo).
- Más ágil: estocadas del capitán 0,26 s (antes 0,30) y a fondo 0,40 (antes 0,44).
- Animación: la parada barre la hoja de abajo arriba con estela; pose de guardia; el golpe enemigo es un tajo de arriba abajo con estela en vez de una estocada seca.
- Autómata, acto 1: paradas y choques 33 (antes 16), heridas 3 (antes 7).

## 2.20: diálogos con voz, barrido y balcones altos

- Todos los diálogos del capítulo 1 están grabados (bancos `vdu`, `vdi`, `vdm`, `vdb` de voces.lua; `snd/vd?_dN.ogg`), también los gritos del alguacil (¡Golpe!, ¡Doble!, ¡Y otro!). Ibarra tiene voz propia (Alejandro, `BsKnJiNFINLoFHTDzR0f`); antes compartía la del alguacil. El globo de una frase suelta dura al menos lo que su grabación. 681 créditos; originales `v220-*.mp3`.
- Barrido (game.lua): abajo + carrera en el suelo (`p.slideT` 0,48 s, `p.low`). Pasa bajo tajos de espada y virotes (no bajo alabardas ni el alguacil) y derriba al guardia que toca (aturdido y sin guardia). Pose `slide` en art.lua; cartel `slide` en x=5050.
- Balcones altos en nivel1 (x=2950, 3960, 14630): a 365 px del tejado, solo se sube agarrándose al borde. Doblones encima (158 en total).

## 2.21: final del capítulo 1 corregido y capítulo 2 en gris

- El final del capítulo 1 ya no lee el libro ni nombra Sevilla (chocaba con la Biblia): Montiel reconoce la firma de Nuño y se esconde en la taberna. Dos frases regrabadas (`vfm_fin1`, `vfm_fin2`; original `v221-fm.mp3`).
- Capítulo 2, «La Sirena Tuerta», como BORRADOR EN GRIS: `taberna.lua` (nivel, `L.gray`) y `cap2.lua` (guion y autómata). Sin imágenes, voces ni música nuevas. El orden de trabajo está en la pestaña «Instrucciones» del documento del juego.
- Mecánicas nuevas en `game.lua`: golpe fuerte (`L.heavy`; ESPADA mantenida 0,5 s y soltar; `brk` en un sólido = se rompe; `heavy` en una palanca = cadena), paso bajo (`crawl`, solo con el barrido), corrientes (`L.flows`), enemigos por `sub` (`thug` arena, `club` garrote que no se para, `twin` los Cordero con turnos en `e.order`), corchete con linterna (`lamp`), `hunt`, límites `minX/maxX` y faroles con `near`.
- Dibujo provisional en `art.lua`: `graySolid`, `grayDoor`, `darkness` (`L.dark`, luces) y siluetas de un color (`tint`, `label`).
- `niveles.lua`: el capítulo 2 va segundo; los escenarios sueltos llevan el número de su capítulo (3, 6 y 9) y su ruta de pruebas en `ruta`.
- Pruebas: `run.py` termina los cinco niveles. El capítulo 2 le dura 78 s al autómata (el 1, 144 s): es corto a propósito, hasta que Pedro apruebe el recorrido.

## 2.22: capítulo 2 en gris, con la taberna en llamas y sin arena

- Pedro (25-12): la arena en los ojos «no se entiende bien» → quitada (`e.sandCD` enorme salvo `L.sand`; el código sigue en `game.lua`).
- Tramo nuevo entre la sala y el altillo, «la taberna en llamas» (x −500..2100). Para no mover el resto del nivel, la SALA pasó a x negativas (`D = 2600` en `taberna.lua` y `cap2.lua`; `L.camMinX`).
- El fuego lo lleva `cap2.lua`: `C.front` avanza a 62 px/s desde que se rechaza el asalto (quema si te alcanza; al reaparecer retrocede), `FLAMES` son llamas fijas que se saltan, una viga cae ardiendo (`b1`, golpe fuerte), otra obliga al barrido, entran dos matones por la ventana y hay un garrote al final. El humo es solo dibujo.
- Al autómata el capítulo le dura 87 s (antes 78 s; Pedro tardó 3:30 en la versión anterior).

## 2.23: capítulo 2 en gris, más largo

- Pedro lo terminó en 2:52 (2.22): «sigue siendo corto». Zona nueva en las minas, x 7000..10600: la cisterna (muro que se sube a pulso; arriba, la cadena `c0` que abre la reja), el paso de los corchetes (bajo, con barridos, derrumbe `r3`, linterna y garrote) y la emboscada (tres tandas, `C.emb`/`C.q3`; la reja `emb_ok` se abre al caer todos). Todo lo que estaba a la derecha de x=7000 se desplazó 3600 px.
- Tercera tanda en la sala, dos matones más en la cueva de las tinajas, los Cordero con 12 de vida.
- Al autómata le dura 120 s (78 s en la 2.21).

## 2.24: el capítulo 2, pintado

Pedro dio por bueno el recorrido en gris («pasa a la estética definitiva»). Se acabó `L.gray`: el nivel usa `L.theme = 'taberna'` y `L.kit = 'tb'`.

- **Imágenes** (ElevenLabs, flujo de siempre; originales en `/mnt/project-files/capa-y-acero/imagenes-originales/`): fondos `fondo_taberna`, `fondo_minas`, `fondo_plaza` (3:1), hojas `taberna`, `minas`, `fuego` (recuadros en `piezas.py`) y personajes `vela`, `thug`, `blas`, `gil` (editados con la hoja del héroe de referencia).
- **`kit_taberna.lua`** (`K.tb`): dibuja cada `kind` de `taberna.lua` (wall, floor, beam, crawl, table, jar, planks, rubble, gate). `art.lua` busca en `K[L.kit]` antes que en `K.solid`. `T.spr` pinta una pieza sin la luz del tema; `T.backdrop` repite en espejo una pared de fondo.
- **`cap2.lua`**: `C.back` pinta las paredes de cada estancia y el decorado; `C.draw`, el fuego (cuatro llamas que se alternan), el humo, el agua, las cadenas, los derrumbes, ratas y murciélagos. Las compuertas se pintan en `C.back` para que el techo las tape al subir.
- **Personajes**: `e.skin` (hoja distinta de la de su `kind`) y `e.sc` (escala). Los matones son `guard` con la hoja `thug`; el del garrote, `halberd` con la hoja `club` (la del matón con el garrote de `taberna.png`, ver `lend` en `figura.lua`); Blas es `halberd` y Gil `elite` (con la ropera del espadachín de negro, porque la suya salió cortada). Vela es el NPC `ibarra` con la hoja `vela` y pata de palo (pieza `peg` en la pierna de atrás).
- **Voces**: bancos `vcv`, `vcu`, `vcm`, `vcb`, `vcg` (diálogos, texto idéntico al de `cap2.lua`) y `vt` (gritos de matón). «¡Hermano!» lo dicen los dos Cordero: `V.text` recibe el banco del que habla. Originales en `sonidos-originales/voces/v224-*.mp3`; se cortaron por los silencios, sin poder oírlas.
- **Música y ambiente**: `mus_taberna`, `mus_minas`, `amb_fire`, `amb_drip`; `lazo.py` funde la cola con el principio para que el lazo no se note. `C.update` cambia de escena con `S.setScene` (taberna, taberna con fuego, minas).
- `L.camFeet = 520`: los pies más abajo en pantalla para ver la estancia entera.
- Coste: 5.571 créditos (imágenes 3.886, voces 898, música 750, ambientes 37).

## 2.25: capítulo 3 en borrador, El Alcázar duerme

Resumen aprobado por Pedro en la pestaña «Capítulo 3» del documento. Sin imágenes, voces ni música nuevas.

- **`alcazar.lua`** sustituye a `nivel3.lua`: las salas antiguas siguen en 0..7000 (la ruta del autómata `rutas/3.lua` vale igual); lo nuevo va a la izquierda del origen (`D = 6000`: sótanos, galería de los retratos, obrador) y a la derecha (archivo, rellano de Vogel, escalera y huida hasta 12000).
- **Sigilo** (`game.lua`): enemigos con `watch=true` hacen la ronda entre `minX` y `maxX` y solo ven por delante: a menos de 150 px siempre, hasta 520 px si `G.pLit` (el jugador está junto a una vela encendida), y nunca si `G.pHidden`. La sospecha `e.sus` sube hasta 1 («?» sobre la cabeza) y entonces dan la alarma (`E.event('alarm')`). Un golpe por la espalda a un centinela que no te ha visto lo deja sin sentido (`e.ko`, suceso `ko`).
- **Velas**: son palancas con `candle=true` (se apagan de un tajo); `cap3.lua` las dibuja, calcula `G.pLit` y las añade como luces. La penumbra usa `L.dark` con `L.darkAmb = 0.4`.
- **`cap3.lua`**: la ronda del obrador (quieto en la tarima = `G.pHidden`), la clave e Inés, la alarma del archivo, Vogel (`sub='vogel'`, `nokill=true`: se arrodilla y lanza el suceso `down`; a media vida llama a dos guardias) y la huida.
- Figuras provisionales con rótulo (`tag`): Vogel y los tudescos son alabarderos, el pintor usa la figura de Ibarra e Inés la del monje.
- Autómata: 88 s (el capítulo 2, 120 s). No usa el sigilo: pasa peleando.

## 2.26: capítulo 3 pintado y con voces

Pedro dijo «Ok complétalo» al borrador de la 2.25. No cambia el recorrido ni las reglas del sigilo.

- **Fondos** (`img/fondo_cocinas.jpg`, `fondo_galeria.jpg`, `fondo_obrador.jpg`, `fondo_archivo.jpg`): paredes pintadas de cada estancia nueva, puestas con `K.tb.backdrop` en `C.back` de `cap3.lua`. Las salas antiguas, el rellano de Vogel y la huida siguen con el palacio de siempre.
- **Piezas** (`img/obrador.png` y `img/cocinas.png`, 4x4; el tema `alcazar` las carga con `sheets`): caballete, tarima, mesa de la clave, libro con el disco de cifra, escalera, arca, legajos, globo, sillón, cortina, busto; chimenea, mesa, cobres, toneles, sacos, horno, leña, alacena, etc. `piezas.py` parte a mano el globo y el retrato de la dama, que salen pegados.
- **Personajes** (`pj_vogel`, `pj_ines`, `pj_pintor`): Vogel es `kind='halberd'` con `skin='vogel'`; Inés es el NPC `monk` con `skin='ines'` (el faldón va en la casilla de la capa, como el hábito) y el pintor el NPC `ibarra` con `skin='pintor'`. Los tudescos son el alabardero que ya había (rojo y amarillo): no hizo falta hoja nueva. El retrato del globo sale de `who.skin or who.kind`.
- **Voces**: bancos `vku` (Urraca), `vkm` (Montiel), `vkp` (pintor), `vki` (Inés) y `vkv` (Vogel) en `voces.lua`. Voces de biblioteca nuevas: Inés = Sira `vqz6mqPXzA1V4b3yox59`, el pintor = Aaron Abad `t9LRTh3y1ioN00e9wsNh`, Vogel = Hannes `6qywo1mnr9QS1iNi67no` (voz alemana hablando castellano). Cortadas por silencios sin oírlas.
- **Música y ambiente**: `mus_sigilo.ogg` y `amb_palace.ogg`. `C.update` pone `sigilo/palace` hasta el obrador y en el archivo mientras no haya alarma, y `alcazar/palace` en lo demás.
- Fuera los rótulos (`tag`) y las marcas dibujadas por código; el menú ya no dice «(borrador)».
- Coste: 4.198 créditos (imágenes 3.154, voces 521, música 375, ambiente 148 porque salieron cuatro tomas en vez de una).
- Autómata: acto 3 en 89 s; los demás, igual que antes.

## 2.27: segundo jugador, la Urraca (misma consola)

Pedro dijo «Sí» a hacerlo antes del capítulo 4. Todo está en **`dos.lua`**.

- **Entrar**: cualquier botón de un mando que no sea el del primer jugador (el primero que pulsó algo), o Y en la pausa en el mando que la vaya a llevar (así el primero puede seguir con la pantalla o el teclado). **Salir**: SELECT (back), o Y otra vez en la pausa. Teclado numérico para probar en ordenador: 4 y 6 andar, 8 saltar, 5 o 0 daga, 9 salir.
- **Qué hace**: corre, salta dos veces, pincha con la daga (vale un tajo: `G.hit(e, 1, face)`, también deja sin sentido a los centinelas por la espalda), apaga velas y mueve palancas que no sean `heavy`, y recoge doblones. No tiene vidas, los enemigos no van a por ella y los centinelas no la ven. Si sale de la pantalla más de un segundo, reaparece junto a Montiel (`D.place`). La cámara, las vidas, el rebobinado y el guion siguen siendo de Montiel.
- **Guion**: con segundo jugador, la Urraca del guion (NPC `urraca`) no se dibuja y `E.speaker` devuelve la del jugador, así que sus globos y voces salen de ella.
- Enganches: `G.step` llama a `D.step`; `art.lua` a `D.draw` tras `E.drawWorld`; `main.lua` reparte los mandos (`D.button`, `padDown` y `padAxis` saltan el mando de la Urraca) y anima (`D.animate`); `G.respawn` y `loadAct` llaman a `D.reset`. `game.lua` exporta `G.moveX`, `G.moveY` y `G.dust`.
- Probado con capturas llevando a la Urraca por código (`D.test`) y con el autómata de un jugador en los cinco actos. **No probado con dos mandos de verdad ni en iPad.**

## 2.28: capítulo 4 «La tarasca», EN GRIS

Pedro aprobó el resumen (pestaña «Capítulo 4» del documento) con «Adelante con el nivel en gris». Sin créditos: usa el tema `villa`
y las piezas de los tejados; lo propio de Toledo (argollas, tarasca, martinetes, ruedas, cajas) se dibuja con trazos provisionales en `cap4.lua`.

- **`toledo.lua`** (nivel) y **`cap4.lua`** (guion). Recorrido: puente (-3500..0) con la primera argolla, puerta, toldos sobre la calle (planchas firmes y tejas que ceden; por abajo se puede ir peleando), plaza con la tarasca, barranco de tres argollas, forja y patio de la escuela con dos rejas de alumnos, y Luján.
- **Garfio** (`game.lua`, tras la soga): `L.hooks = {{x, y}}`. En el aire, SALTO con una argolla a menos de 340 y por encima engancha (tiene prioridad sobre el doble salto). `p.swing` es un péndulo con brío mínimo garantizado; se suelta solo a 0,85 rad por el otro lado, o con SALTO o CARRERA; sale a 760 como mínimo y devuelve doble salto y carrera. Sucesos `hook` y `unhook`.
- **Tarasca**: dos sólidos `tar` (lomo) y `tarn` (cuello, sube y baja) con `move` nulo; `cap4.update` les mueve `bx` a 115 px/s cuando te subes. La boca es un `L.hazards` con `jaw=true` que `cap4` coloca al morder. Dos veces saltan dos guardias al lomo (`e.rider`). El segundo nombre viaja sobre la cabeza. Al reaparecer antes de x=9400 vuelve al principio.
- **Martinete**: trampa `{kind='hammer', x, y, w, drop, T, ph}`; hiere solo mientras cae o está abajo. Ruedas de afilar: `L.hazards` con `wheel=true` (`art.lua` no les pinta púas).
- **Alumnos**: `kind='guard', sub='alumno', gmax=5`; paran el 60 % del primer tajo y el 90 % de los siguientes. Las tandas (`wave`) de las rejas ya pasan `sub`, `gmax` y `tag`.
- **Luján**: `kind='elite', sub='lujan', hp=15, nokill`. En `hitEnemy`: lección 1 (vida > 10) solo se hiere aturdido tras una parada; 2 (> 5) solo con golpe fuerte; 3 solo por la espalda (`dir == e.face`). Cada acierto quita 1. Sucesos `lesson` (golpe que no vale), `lesson_up` y `down`; tras `down`, `cap4` lanza la charla final allí mismo. `E.event` pasa ya dos argumentos.
- La charla final incluye la pista del alférez (opción elegida por Pedro). NO hecho: la treta de premio de Luján.
- El autómata lo termina en 114 s (`C.bot` lleva argollas, tarasca, martinetes y las tres lecciones). `niveles.lua`: toledo es el cuarto de la lista, así que El Arenal y El monasterio pasan a ser el 5 y el 6 para `run.py`.

## 2.29: el garfio se ve venir, y el capítulo 4 más largo (sigue en gris)

Pedro: «El garfio no se entiende bien, sale la cuerda ahí como "de repente"» y «la duración es un poco corta».

- La soga **cuelga a la vista** de cada argolla (`h.len = 270`, con un nudo al final) y Montiel **se agarra solo** al pasar con las manos por su mitad de abajo (a menos de 46 px en horizontal). Ya no hay que pulsar nada. `p.lastHook` impide volver a agarrar la misma hasta tocar suelo. Sale a 860 como mínimo.
- **La Urraca cruza primero** en la primera soga (`C.demo` en `cap4.update`: salto, péndulo y caída, tres tramos por tiempo) y dice «¿Ves? Salta a la soga y suéltate al otro lado».
- **Tramo nuevo, el Tajo** (16300..18200): tres sogas seguidas y, al otro lado, una reja más con cinco alumnos. Todo lo que estaba de 16300 en adelante se movió 2600 a la derecha (ancho 21900).
- El autómata tarda 127 s (114 antes).

## 2.30: capítulo 4 pintado y con voces

- **Tema `toledo`** (`temas.lua`): de día, con la lámina `fondo_toledo` de cielo y ciudad, sin planos compuestos. El nivel usa `L.kit = 'to'` (`kit_toledo.lua`): suelos de piedra (`ground = 'street' | 'forge' | 'patio'` en el sólido), toldos de lona (`awning=true` en los firmes; los `crumble` son el toldo raído) y lo demás del kit común.
- **Dibujo del capítulo** (`cap4.lua`): `C.back` pone las paredes `fondo_calle` (2450 a 10120), `fondo_forja` y `fondo_patio`, la procesión y el decorado, y las maromas con sus postes (`LINES`) de las que cuelgan las sogas. `C.draw` pinta argollas y sogas, la tarasca (cuerpo, y el cuello partido en dos: la cabeza va entera y el cuello se estira), las ruedas de afilar y los martinetes. Ya no queda nada dibujado por código ni rótulos de figura.
- **Láminas**: `toldos`, `forja`, `patio` (4×4) y `tarasca` (tres piezas sueltas en una lámina 3:1, `piezas.py` las separa). Personajes `pj_lujan` y `pj_alumno` (los enemigos con `sub` 'lujan' o 'alumno' los llevan solos). El espadero es la figura del matón sin arma.
- **Voces**: bancos `vtu` (Urraca), `vtm` (Montiel), `vtl` (Luján), `vte` (espadero) y `va` (gritos de los alumnos, tres voces `va1`..`va3`). Voces de biblioteca nuevas: Luján = Juanjo UltraDeep `xDBQcgkcIkVTnR4ef6Cy`, espadero = David `hbNJ1Q84ZGIVAq61RTIq`, alumnos = Aritz `pjCNTMQJrTJWI36v5UQk`, Nico `jNzxYts3lTvsRegEHJUM` y Daniel `KU1CYCFsZtASTp1xujHS`. Cortadas por silencios sin oírlas (originales `voces/v230-*.mp3`).
- **Música y ambiente**: `mus_corpus` (calles), `mus_esgrima` (desde la puerta de la escuela), `amb_fiesta` y `amb_forja`; `C.update` cambia de escena según la zona. Pasados con `lazo.py`.
- Coste: 4.951 créditos (imágenes 3.096, voces 1.001, música 780, ambientes 74).
- Prueba del autómata: Acto 4 en 132 s, sin muertes; los otros cinco actos siguen terminando.

## 2.31: la forja como edificio y alumnos distintos

- La forja empezaba y acababa en un corte seco contra el cielo. `C.back` pone ahora un hastial de piedra con dintel en 13400 y 16300: se entra y se sale por un portón.
- Tres alumnos distintos: `piezas.py` saca de `pj_alumno` dos variantes (`pj_alumno2` rubio de verde, `pj_alumno3` pelirrojo de pardo) cambiando el pelo y el color de faja, calzas y capa. Cada alumno lleva la figura y la talla de su voz (`e.voice`). La cara es la misma: caras distintas pedirían dos hojas nuevas de ElevenLabs.

## 2.32: alumnos con cara propia y la treta de Luján

- `pj_alumno2` (grande, rubio, de verde) y `pj_alumno3` (veterano flaco con coleta, de ocre) son ya hojas pintadas propias (1.160 créditos), no recolores.
- **La estocada larga**: al aprobar el examen, `E.learn('treta_lujan')` la guarda en `nombres.txt` con los nombres. Desde entonces el golpe fuerte se tira a fondo (`p.atk.long`: impulso 640 en vez de 320 y alcance 185 en vez de 140), en todos los niveles con `L.heavy`.

## 2.33: capítulo 5 «El camino real», en borrador

Nivel jugable en gris (`camino.lua` + `cap5.lua`, tema provisional `camino` en `temas.lua`), sin láminas, voces ni música propias. Resumen en la pestaña «Capítulo 5» del documento.

- **Bandolero** (`sub='bandolero'`, figura del matón): en `chase`, si aún no ha disparado y estás a 150..520, entra en el estado `pistol` que ya tenía el alguacil (aviso de 0,95 s y un tiro); luego pelea a espada.
- **Los carros** (`car1..3`): sólidos `plank` con `move` nulo; `cap5.lua` les cambia `bx` cuando te subes (como la tarasca). `BRANCH` son las ramas bajas (te dan si vas de pie en un carro; se parten de un tajo o se pasan con `p.low`), `BOARD` los momentos en que caen bandoleros a los carros.
- **Ruedas** (`C.wheels`): salen de x=8300 cada 2,3 s mientras estás en 6680..8150.
- **La Serrana** (`sub='serrana'`, figura provisional de Inés, `nokill`): en `hitEnemy` solo se la hiere en `stun` (una herida por acierto y a la cuarta seguida se zafa). `cap5.lua` la pone en `pistol` cada 6 s; el suceso `tiro` encadena el segundo disparo y después la deja en `stun` 2,6 s (recarga). Con 6 de vida llama a dos bandoleros.
- `G.dusk` (0..1): anochecer gradual (art.lua lo multiplica como `G.night`); aquí sube al cruzar el barranco.
- El nivel nuevo es el índice 5 de `niveles.lua`: el Arenal pasa a ser el 6 y el monasterio el 7 en `run.py`.
- Autómata: Acto 5 fin=true en 142 s, 0 muertes. Sin hacer: la pistola de Montiel.

## 2.34: capítulo 5 «El camino real», versión final

- **Imágenes** (2.817 créditos): `fondo_camino` (lámina del tema: Sierra Morena al atardecer), `fondo_venta` (fachada del patio, de noche), `fondo_encinar` (3:1 transparente; `piezas.py` saca de ella `encinar.png` y el roble suelto `roble.png` con los bordes difuminados), `carros` (3:1 transparente: `cart`, `mules`, `wagon`), hoja `camino` 4×4 (rueda, rama, muñón, tronco, poste del puente, peña, tablas, mojón, paja, pilón, farol, sacos, carro de heno, silla, hoguera, argolla) y tres personajes por edición: `bandolero`, `bandolero2`, `serrana`.
- `camino.lua` usa `L.kit='to'`: suelos `road` (tierra, con `btex='rock'`) y `yard` en `kit_toledo.lua`; `kind='none'` son sólidos que pinta `cap5.lua` (carros, galeras, peñas, tablas y el encinar viejo que cierra por arriba cada tronco); las rejas del camino llevan `trunk=true` y `O.gate` las pinta como tronco cruzado.
- Los bandoleros toman figura por voz (`bandolero`, `bandolero2`, `bandolero`) y gritan con el banco `vb` (tres voces: Damián, Leónidas, Marcos Vidal). La Serrana habla con la voz «Laura» (`tDswH7a7ZrRe2vorUfDe`), banco `vqs`; Urraca `vqu`, Montiel `vqm`. Voces 880 créditos.
- Música `mus_camino` y `mus_serrana` (780) y ambientes `amb_chicharras` y `amb_venta` (74). `cap5.lua` cambia de escena al llegar a la venta y al empezar el duelo.
- Total 4.551 créditos. Sin hacer: la pistola de Montiel.

## 2.35: capítulo 6 «El Arenal», en borrador

Sin imágenes, voces ni música nuevas (cero créditos): usa las piezas del puerto del antiguo Acto II.

- `arenal.lua` (sustituye a `nivel2.lua` en `niveles.lua`; `nivel2.lua` queda sin usar) y `cap6.lua`. Recorrido de 17.500:
  mercado (rejas m0, m1, m2), muelle de la grúa (gr), dos galeones, Aduana (b1, b2), río de barca en barca con dos pontones
  (r1), galeón de las cajas, muelle final (q1) y emboscada de cuatro tandas por guion (`WAVES`, reja `lever='c6_fin'`).
- Pistola de rueda de Montiel (`G.hasGun`, `G.gunN`): entrada `I.gunP` (botón táctil PISTOLA, teclas E/G/N, LB en el mando;
  sin pistola, LB sigue parando). Un tiro que apunta solo al enemigo más cercano por delante; tumba a un enemigo corriente,
  rompe la guardia al fuerte y pone `e.hunt` a los de alrededor. Se recarga en cada farol y al reaparecer. Sucesos `gun`,
  `gunempty`, `gunhit`. Indicador provisional en el marcador (por código: pintarlo en la versión final).
- El tirador de la grúa (`seeY`, `crane`) no se alcanza con la espada; si gastas el tiro, la Urraca recarga a los 5 s.
- Rejas con tercera tanda: `wave2`.
- Figuras provisionales con rótulo: Esperanza (piel de Inés), Nuño (guardia), Bracamonte (jefe), soldados «de gris».
- Final: ganada la emboscada, charla de tres frases (Bracamonte prende a Montiel, Vela, la Urraca) y título del capítulo 7.
- Autómata: 120 s, sin muertes (`rutas/arenal.lua`).
- Pendiente para la versión final (≈3.400 créditos): Esperanza, Nuño, soldado de gris, pistola en la mano y en el marcador,
  mercado y Aduana pintados, voces de las 15 frases, música.

## 2.36: capítulo 6 «El Arenal», versión final

3.014 créditos de ElevenLabs: tres personajes por edición (580 × 3), una hoja de piezas (337), voces (547) y música (390).

- Personajes: `esperanza`, `nuno`, `gris` (hojas 3×3 en `piezas.py`; FACE/GRIP en `figura.lua`). Los guardias de la emboscada
  llevan `e.skin = 'gris'`; Bracamonte es la figura `elite` de siempre.
- Hoja `arenal2` (4×4): pistol, stallA, stallB, baskets, tcrates, tcrateOpen, cargonet, lookout, anchor, sacks3, amphorae,
  handcart, nets, ctable, strongbox, plantern. Las coloca `cap6.lua` (`PROPS`, `C.draw`). Las atalayas (`lookout`) van sobre
  los sólidos `grua` y `balcon`, que ahora son `kind='none'` (`K.solid.none`). `cargonet` y `plantern` quedan sin usar.
- Pistola pintada en el marcador (`K.icon('pistol')`, apagada cuando está gastada) y en la mano durante el tiro.
- Voces (`voces.lua`): bancos `vru` 7 (Urraca), `vre` 2 (Esperanza = Clara Authentic bIxAp26IRo2XeKYVbKwX), `vrv` 2 (Vela),
  `vrn` 2 (Nuño = Leónidas YKrm0N1EAM9Bw27j8kuD), `vrm` 2 (Montiel), `vrb` 1 (Bracamonte). Originales `v235-*.mp3`.
- Música `mus_emboscada` mientras dura la emboscada; el resto, la del Arenal de siempre.

## 2.37: capítulo 7 «La casa de los olvidados», en borrador

Sin créditos: la Cárcel Real con las piezas del palacio (tema `alcazar`) y figuras provisionales con rótulo.

- `carcel.lua` + `cap7.lua` (índice 7 en `niveles.lua`; el monasterio pasa al 8). 18.000 de largo: celda, corredores a
  oscuras con porteros de ronda (`watch`), patio, cocina con el portero mayor, tejado, archivo, patio en motín y Mondragón.
- Sin espada: `G.noSword` (número = fracción del alcance; 0,42 puños, 0,6 cuchillo desde la cocina). Sin parada, guardia ni
  golpe fuerte; `p.noSword` quita el arma del dibujo. En el tejado la Urraca tira espada y pistola (`arm(G, true)`).
- Pagar: agachado (`p.down`, nuevo en game.lua) junto al preso de la galería (5 doblones, `c7_pay1`) o los Cordero
  (8, `c7_pa`; los presos comprados desaparecen). Sin pagar, el patio son tres tandas. `G.gold` baja al pagar.
- Mondragón: `sub='mondragon'` (misma regla que la Serrana: solo se le hiere en `stun`, 4 heridas por vez); el guion lo deja
  en `stun` tras cada carga y con el tiro; cada 9 s llama a dos presos de 1 de vida. `nokill`, suceso `down`.
- `L.waveDrop`: altura desde la que caen los refuerzos de una reja (bajo techo, 150).
- Autómata: 103 s, sin muertes (no usa el sigilo ni paga).
- Pendiente para la versión final (≈5.000 créditos): escenario de cárcel, Mondragón con su caja, portero, presos,
  pregonero, voces (en el resumen ponía «altavoz»: Mondragón grita desde una ventana), música.

## 2.38: capítulo 8 «Tres meses tarde», en borrador

Sin créditos: el galeón «Buen Aire» con el tema `arenal` de noche (`G.night`) y tablas pintadas por código (provisional).

- `galeon.lua` + `cap8.lua` (índice 8 en `niveles.lua`; el monasterio pasa al 9) y `rutas/galeon.lua`. 17.000 de largo, por
  pisos: bodega (suelo 580), batería (300), cubierta (20) y arboladura (verga a -420). Las cubiertas son sólidos
  `kind='none'` con `wood=true` que pinta `C.draw`; el forro interior y los palos, `C.back`.
- Cañones sueltos (`CANNONS` en cap8.lua): ruedan todos a la vez con periodo `ROLL`; hieren a quien pillan en el suelo.
- La bodega se inunda (`C.flood`, de 640 a 336 a 13 px/s) tras el disparador `alarma`; hiere con el agua 56 px por encima de los pies.
- La cubierta arde (`C.front`, como la taberna) desde el disparador `farol`; `C.front2` = la toldilla bajo la verga durante el duelo.
- Cámara: tras la charla del recibo entran tres hombres de Nuño (zona `ca`, skin `gris`); al caer se abre la reja `c8_recibo`.
- Nuño: `sub='nuno'` (regla de la Serrana: solo se le hiere en `stun`). Con 3 de vida o menos el guion lo pone en estado
  `talk`, habla, suena el tiro, la verga deja de ser sólida y Montiel sale despedido por la popa; al tocar el agua, escena final.
- Autómata: 112-127 s (sus reglas propias: saltar cañones, volver a por los que quedan ante una reja, buscar a Nuño).
- Pendiente para la versión final (≈4.300 créditos): fondo de Cádiz, piezas del barco, mosquetero y contramaestre, voces, música.

## 2.39: capítulo 8 «Tres meses tarde», versión final

Coste real en ElevenLabs: 3.454 créditos (4 fondos a 60, 2 hojas a 337, 2 personajes a 580, voces 526, 2 músicas a 390, 2 ambientes a 37).

- **Tema `cadiz`** (`temas.lua`): la lámina `fondo_cadiz` (bahía de noche, con la luna pintada) hace de horizonte entero; por eso el capítulo usa `G.dusk = 1` (solo el tinte) y no `G.night`, que pintaría otra luna.
- **El galeón** lo pinta `cap8.lua`: el casco es la lámina `hull` de siempre, con la proa espejada a la izquierda, el costado repetido en espejo y la popa a la derecha (`hull()`; la tapa de regala cae en y=20). Encima van las paredes pintadas de dentro con `K.tb.backdrop`: `fondo_bateria` (50..300), `fondo_bodega` (330..580) y `fondo_camara` (-232..20).
- **Piezas** (`piezas.py`): hojas `galeon` (gcannon, silver, kegs, papers, hlantern, chtable, hammock, casks, coil, sladder, capstan, shipbell, leak, balls, sternlamp, cargo2) y `galeon2` (mastseg, shrouds, burnsail, rail, pinrail, plankpanel, cabindoor, brokenlamp, burnheap, swivel, decksteps, flagburg, bitts, pillar, spars, grating). `kegs` lleva calaveras pintadas y no se usa. El fuego de cubierta sale de la hoja `fuego` del capítulo 2.
- **Personajes**: `pj_mosquetero` (los arqueros de las cofas: `e.musket` en `game.lua` les da bala rápida, humo y trueno) y `pj_contra` (el contramaestre: habla en proa, corre a popa y es el alabardero de la última reja, con 6 de vida). Los rótulos provisionales (`tag`) se quitan en `C.setup`.
- **Voces**: bancos `vsm` (7), `vsn` (5), `vsu` (2), `vse`, `vsa` y `vsc`, cortados por silencios sin oírlos. Nuño = Leónidas, Esperanza = la del capítulo 6, marinero = Marcos Vidal, contramaestre = Damián.
- **Música y ambiente**: `mus_abordaje`, `mus_duelo`, `amb_barco`, `amb_incendio`; `C.update` cambia de escena al prender el fuego y al empezar el duelo.
- El autómata termina el acto 8 en 112,9 s sin muertes; los otros ocho actos siguen pasando.

## 2.40: capítulo 7 «La casa de los olvidados», versión final, y salir desde la pausa

Coste real en ElevenLabs: 4.866 créditos (4 fondos a 60, 1 hoja a 337, 5 personajes a 580, voces 535, 2 músicas a 390, 2 ambientes a 37).

- **Tema `carcel`** (`temas.lua`): copia de `alcazar` con las hojas `carcel` y `arenal2` (la pistola), música `carcel` y ambiente `carcel`. Los muros y suelos siguen siendo los del kit del palacio.
- **Paredes pintadas** en `C.back` de `cap7.lua` con `K.tb.backdrop`: `fondo_celdas` (celda, corredores, escaleras y salida), `fondo_patiocarcel` (los dos patios), `fondo_cocinacarcel`, `fondo_azotea` (la galería alta con Sevilla al fondo) y `fondo_archivo`, que ya existía. Las láminas dejan oscuro el quinto de abajo: alto 750 para estancias de 600 y 375 para las de 300.
- **Piezas** (hoja `carcel`): moneybox, vellon, pallet, stocks, pfountain, cauldron, jtable, cot, shackles, keyring, jbench, brazier2, bundle, drum, ledgerdesk, ledgers.
- **Personajes**: `pj_mondragon` (su arma es la caja), `pj_portero` (todos los `guard` del nivel, también el portero mayor), `pj_preso` y `pj_preso2` (alternos) y `pj_pregonero`. `C.setup` reparte las figuras y quita los rótulos.
- **Voces**: bancos `vjm` (Mondragón = Damián), `vjb` (Bracamonte = Javier de la Vega, Bc5XlbDodgyq0gU3krLW), `vjc` (Montiel), `vjp` (preso = Marcos Vidal), `vjl` y `vjg` (los Cordero), `vju` (la Urraca) y `vjr` (pregonero = Aaron Abad). Cortadas por silencios sin oírlas.
- **Música y ambiente**: `mus_carcel`/`amb_carcel` hasta el pregón y `mus_motin`/`amb_motin` después.
- **Pausa** (`main.lua`, `art.lua`): desde la pausa se vuelve a la portada para elegir capítulo: R o Retroceso en teclado, B o SELECT en el mando, y en táctil el botón «Salir a la portada» (tercio inferior de la pantalla).
- El autómata termina el acto 7 en 107,1 s; los nueve actos pasan.

## 2.41
- **Sala de armas** (`armas.lua` + `capA.lua`, última entrada de `niveles.lua`, marcada `sala=true`): un patio llano (el de la escuela de Luján, sin imágenes nuevas) para probar las peleas. 18 rivales en `C.rivals` (10 enemigos, un grupo y 7 jefes) con los mismos datos que en su capítulo. Se cambia de rival llegando a un extremo del patio; el rival vuelve a salir al caer y la vida se repone siempre. Lo que en los capítulos hace el guion del jefe (pistolas de la Serrana, caja de Mondragón) está repetido en `capA.lua`: si se cambia allí, cambiarlo aquí. No están las ayudas de Vogel y la Serrana ni el final de Nuño.
- El autómata no juega la sala (`prueba.lua` la salta) y al acabar el último escenario no se entra en ella.
- **Peso**: el `.love` se hace ahora con `python3 empaquetar.py` (necesita `pip install imagequant`): pasa los PNG de color a paleta de 256 con tramado y los JPG a calidad 84, solo en el paquete; `fuente/` sigue sin pérdida. De 88 MB a 54 MB. Ya no se usa el `zip` a mano.

## 2.42
- **Juego de pies** (`game.lua`): `p.foeDir` = lado del rival que hace frente a menos de 230 px y a la misma altura. Con él: quieto, Montiel le mira; moverse en contra es romper distancia (`p.retreat`, 62 % de velocidad, sin girarse; a los 0,75 s de insistir se da la vuelta y corre); atacar hacia atrás es un tajo retrocediendo que sigue mirando al rival. Postura de pasos cortos en `art.lua` (rama `e.retreat`). No vale sin espada (capítulo 7).
- **Golpes encadenados**: el siguiente golpe entra al 62 % del anterior (antes 70 %) y la serie aguanta 0,45 s entre golpes (antes 0,32).
- Capítulo 7: se paga quedándose quieto 1,1 s junto al que cobra (o agachado 0,35 s); el aviso se repite mientras se esté a su lado.
- Película de prueba: guion de `/tmp` no guardado; se hace llamando a `G.step(1/60, I)` desde `love.update` y capturando un fotograma de cada tres.

## 2.43
- **Remate** (`G.finish(x, y, lento, zoom, dura)` en `game.lua`): cámara lenta (`G.slowT`, el paso corre al 30 %) y acercamiento (`G.zoom`, se aplica en `art.lua` alrededor del punto del golpe, también en la máscara de oscuridad). Salta al caer el último rival de una pelea, al vencer a un jefe y, más corto, en el choque de aceros.
- **Efectos pintados**: `img/esgrima.png` (hoja 3×3 de ElevenLabs, 337 créditos; original en imagenes-originales): 1 choque, 2 y 3 chispas, 4 a 6 estelas de tajo y estocada, 7 y 8 polvo, 9 onda. Se lanzan con `spr(casilla, x, y, tamaño, {life, sx, sy, rot, grow, a, delay, ride, dx, dy})` (partícula `kind='spr'`); las claras van en mezcla aditiva.
- El tajo retrocediendo solo sale si ya se venía rompiendo distancia; si no, manda la dirección pulsada (hay palancas que cortar con un rival a la espalda).
- Capítulo 7: los presos del patio que se quedan lejos vienen hacia ti (el autómata se atascaba a veces ante la reja). `prueba.lua` dice dónde se atasca y qué enemigos quedan.

## 2.44
- Prueba de animación pintada por fotogramas, SOLO en la sala de armas y solo para Montiel en la pelea (guardia, pasos, tajo, revés, estocada, golpe fuerte, parada). `film.lua` elige hoja y fotograma (`F.pick`) y `art.lua` lo llama si `L.sala`; si devuelve false (salto, herido, barrido, cornisa…) pinta el muñeco de piezas de siempre.
- Las hojas `img/mt_*.png` y `film_datos.lua` las hace `animacion.py <carpeta de clips>` a partir de clips de 5 s sobre verde (ElevenLabs, kling-2.5-turbo, 1.060 créditos cada uno, partiendo de `animacion/montiel_guardia_verde.png`). Clips originales en /mnt/project-files/capa-y-acero/animacion/.
- Para cambiar el ritmo de un golpe, tocar los tramos (TAJO, REVES…) de `film.lua`: {u0, u1, primer fotograma, último}. El revés salió como molinete con giro de cuerpo.

## 2.45
- Montiel entero con animación pintada, en todos los capítulos: `art.lua` llama siempre a `film.draw`; solo vuelve al muñeco de piezas con el cuchillo del capítulo 7 (golpes sin espada) y en las imágenes fantasma de la embestida.
- 10 clips más (correr, salto, herido, muerte, barrido, aire, pistola, colgado, envainar, paseo). `animacion.py` saca 23 hojas `img/mt_*.png`; cada movimiento lleva su ancho, alto y ancla en `film_datos.lua`. Modos: 'c' recentra por el cuerpo (ciclos en el sitio), 's' apoya el punto más bajo en el suelo (saltos: la altura la pone el juego), 't' cuelga de lo más alto (manos en la cornisa). Quita motas sueltas (el clip de herido trae sangre pintada; se usan solo los fotogramas limpios).
- Correr y trote: un ciclo exacto de la hoja por cada 2π de `runPh` (ciclo medido en el vídeo: 23 y 16 fotogramas).
- Flojos, por si se rehacen: el barrido salió de cabeza (el juego lo pide con los pies por delante), el tajo en el aire solo tiene dos fotogramas buenos, colgado usa una mano arriba con los pies «en el suelo», la voltereta es el fotograma encogido girado por código, cuerda y pared reutilizan colgado y caída.
- Coste: 4 clips a 1.060 y 6 a 2.121 créditos (se acabó el descuento) = 16.966.

## 2.46
- Pedro (28-12): la animación pintada por fotogramas se ve «más torpona» que el muñeco articulado. Se vuelve al articulado en todo el juego. Causas: pocos fotogramas por gesto, sin transición entre hojas, no reacciona al juego (inclinación, capa, zancada), ritmo de vídeo lento comprimido, la figura tiembla entre fotogramas.
- `film.lua` y `film_datos.lua` quedan guardados en herramientas/animacion/juego/ y las hojas se regeneran con `animacion.py` desde los clips de /mnt/project-files/capa-y-acero/animacion/. No volver a proponer este sistema para el movimiento.

## 2.47
Muñeco articulado con más articulaciones (vale para Montiel y para todos los enemigos):
- `bend`: la espalda se dobla por la cintura (WAIST=10 px sobre la cadera). `at()` en `body` usa el ángulo del pecho por encima de la cintura; `figura.lua` parte la pieza del torso en dos (`sk.tq`) solo cuando hay doblez. La capa se engancha al hombro ya doblado (`capeLocal`). En la tropa, si la postura no dice nada, `bend = (lean-0.04)*0.5`; todos respiran.
- `f1a`, `f2a`: ángulo libre de cada pie (talón, puntera).
- `sq`: aplastar y estirar (escala en `A.fighter`): se estira al despegar y se aplasta al caer.
- `lag`: muelle de inercia; cabeza y pecho llegan tarde a cada cambio de postura y se pasan un poco.
- Las posturas de Montiel usan todo eso (carrera, golpes, fondo, golpe fuerte, parada, salto, caída, herido, frenada).
Gestos nuevos (solo dibujo, cualquier acción los corta): saludo con la espada al salirle un rival (`p.saluteT`, tras 2,5 s sin rival), floreo de muñeca antes de envainar (`calmT` 2,75–3,5), reverencia tras vencer a un jefe (`p.bowT`), guardia viva con amagos cuando hay rival (`e.foeDir`).
Ojo: no hay `luac` en el entorno y el autómata no carga `art.lua`; un error de sintaxis ahí solo se ve arrancando el juego de verdad (grabación o fotos).

## 2.48
Enemigos con carácter (solo dibujo: tiempos y alcance de los golpes no cambian). En `enemyPose` (art.lua):
- `styleOf(e)`: 'bruto' (skins de BRUTO o sub thug/club), 'asta' (alabarda), 'esgrima' (guard y elite). `e.atkN` cuenta ataques (se suma al entrar en 'windup', game.lua) y `var = atkN % 3` elige el golpe: esgrima alterna tajo, revés y estocada; bruto mazazo o barrido de lado; asta estocada a dos manos o hachazo.
- `P.two`: arma a dos manos, la mano libre va al asta.
- `WALK[estilo]`: cómo anda cada uno (pecho, hombros, balanceo, talón y puntera). Parado frente a Montiel: el bruto se golpea la palma con el arma, el de espada le hace señas.
- Herido se arquea y bracea; aturdido se tambalea.
- Para grabar en la sala con otro rival: `E.story.i = N; E.story.first = true` (el módulo capA se recarga, no vale `require 'capA'`).

## 2.49
Movimiento más fluido y variado, para Montiel y enemigos. Salvo el juego de pies (abajo), solo dibujo: tiempos, daño y alcance no cambian.
- `A.animate` ya no acerca cada articulación en línea recta: usa un muelle con amortiguación crítica (`spring`) que conserva la velocidad, así que un gesto enlaza con el siguiente. En las posturas `exact` (golpes, volteretas) el salto inicial se borra en unas centésimas (`N.off`); `gesture(e)` dice cuándo empieza otro gesto.
- `fk`: al cambiar de lado el cuerpo gira (se estrecha y se abre); la vuelta que empieza se acaba y entre dos hay una pausa. `yaw` (1..-1): giros completos sobre sí dentro de una postura. La capa sigue al hombro también en volteretas (`capeLocal`).
- Montiel: `p.atk.v` es el dibujo del golpe. Tres series (`p.serie`: clásica; de abajo arriba + giro + fondo bajo; molinete + revés con pasada + estocada tras giro), 'run' (a la carrera), 'resp' (tras parar) y voltereta en el tajo aéreo alterno. Tiempos de gesto: `flipT` (doble salto), `kickT` (salto de muro), `crouchT` (caída alta), `clashT` (choque de aceros), `blockT` (golpe en la guardia). Tres guardias que se turnan con rival delante.
- Enemigos: `e.hitN` = con qué le dieron; de ahí salen herido, parada y caída (`deathKind` 4 girando, 5 por los aires, 6 doblado). El caído se ve 0,95 s antes de quedar en sombra. En 'recover' ya no rearman el brazo; brutos y alabarderos resuellan. Golpes propios del monje; ballestero y marinero con retroceso, recarga y dos formas de lanzar; los maestros (elite) añaden molinete; gestos de cada jefe al final de `enemyPose`.
- Juego de pies (`e.steps`, en game.lua): guardias, monjes y espadachines que esperan turno guardan distancia, van y vienen y no se amontonan; tras fallar dan un par de pasos atrás. No actúa con `G.noSword` (capítulo 7: el cuchillo no llega) ni en jefes.
- `movimiento/hojas.lua` y `movimiento/graba.lua`: con el juego real, hojas de posturas fotograma a fotograma y peleas grabadas en la sala. Se usan como `main.lua` de una copia de la carpeta con el `main.lua` original llamado `juego.lua` (`GALLIUM_DRIVER=softpipe xvfb-run love copia`). LÖVE se instala con `apt-get install love luajit` (da error al final, pero funciona); `luajit -b art.lua /dev/null` comprueba la sintaxis.
- Autómata: `love.load` siembra el azar con la hora. En el capítulo 7 se atasca a veces en el portero mayor (x≈7300): 4 de 32 veces con la 2.48 y 2 de 32 con la 2.49. Es el autómata, no el nivel: repetir.

## 2.50
Pedro: «la carrera es algo floja»; aprobó todo lo demás («Haz todo»). 866 créditos (dos hojas de caras).
- Carrera (`gait` en art.lua): el pie apoyado va hacia atrás a la velocidad del suelo y corriendo hay vuelo. `A.stride(v)` (art.lua) y `stride(v)` (game.lua) son la MISMA cuenta de píxeles por radián de `runPh`: si se cambia una, cambiar la otra o los pies patinan. CARRERA: encogerse, flecha y caída sobre el pie de delante.
- Cuerpos (final de los enemigos en `G.step`): se apartan a unos 54 px si los dos están en el suelo; con CARRERA, barrido o salto se pasa. Corriendo contra uno solo se le empuja (150 px/s); si el rival no puede ceder más (muro o borde) se le pasa, porque si no Montiel se queda encerrado en la torre del capítulo 1. No afecta a patrullas, figuras quietas ni embestidas.
- Golpe: silueta fina alrededor en vez de tapar al personaje de blanco.
- Espadas trabadas (`startLock`, `p.lock`, estado 'lock'): solo si el nivel pone `L.lock` (hoy, solo armas.lua; Pedro decide si pasa a los capítulos). Salta en un choque de aceros o al aguantar en guardia a un `elite` con `sub`; ni Bracamonte (sin `sub`, no tocar) ni Mondragón. ESPADA cuando el aro se cierra; jefes, dos veces; la primera vez va más despacio. Perder no quita vida.
- Golpe de capa (`p.capaT`): PARADA dos veces seguidas. Ciega 0,7-1 s a los normales, aparta a los jefes, corta virotes. El autómata suelta PARADA mientras para, para no hacerlo sin querer.
- Remates (`p.finT`, `p.finK`): con el último de la zona; 'patada' (borde o muro), 'espalda' (alabarda, brutos, segundo golpe), 'desarme'. Solo dibujo y se cortan con cualquier botón.
- Caras: `P.mien` 1 dolor, 2 esfuerzo; `img/caras.png` + `caras.lua` los escribe `caras/cortar.py` a partir de las dos hojas (originales en /mnt/project-files/capa-y-acero/imagenes-originales/caras_*.png). 25 personajes; club y Gil las heredan. Sin cara propia: monje, Ibarra, Urraca, Vela, Inés, pintor, Esperanza, pregonero.
- Otros gestos: el malherido cojea y se encoge, los demás se sobresaltan al ver caer a uno, celebran si cae Montiel, el suelo levanta polvo con cada caída, el asta se parte.
- `movimiento/gestos.lua`: guiones cortos de cada gesto (SEG=1..8) en el juego real.

## 2.51
Pedro: «Cómo podemos mejorar más aún rollo prince of Persia»; dijo «Sí» a un recorrido de prueba en gris con carrera por la pared, barras y enlazar movimientos.
- `soltura.lua`: todo lo nuevo, y solo actúa si el nivel pone `L.soltura = true` (hoy, solo `recorrido.lua`; los capítulos no cambian). `SO.step` se llama en `updatePlayer` antes de leer los controles y devuelve true si se ocupa él de Montiel; `SO.pose` da las posturas a art.lua; `SO.clear` se llama al caer, herir o rebobinar.
  - `L.runwalls` (paneles de la pared del fondo): carrera de 0,95 s a 480 px/s; una vez por panel hasta tocar suelo u otro panel. SALTO sale con brío.
  - `L.bars` (puntos): se agarra solo si pasa cerca. SALTO vale en cualquier momento: queda pedido y se suelta cuando el cuerpo va hacia delante. Entre barras a la misma altura caben unos 340 px.
  - Muro: saltar contra él y empujar sube unos pasos (una vez por salto) y enlaza con el agarre de cornisa. Cajas de hasta 66 px: brinco automático. Caída de más de unos 170 px con dirección pulsada: rueda y acelera.
  - `p.brio` (0-5): cada movimiento enlazado da un 4,5 % más de carrera; se pierde al pararse 0,4 s.
- `recorrido.lua` + `capR.lua`: pista en gris (K.gr) con cronómetro; caer no cuesta. `C.bot` la recorre entera en 18,6 s. No tiene final: al llegar a la puerta vuelve a empezar. `prueba.lua` se salta los niveles con `sala`; para probarla hay que quitar esa condición.

## 2.52
Menús con el móvil de pie (Pedro: «Los menús en ciertos juegos no se ven bien en el móvil vertical»). `vertical.lua`: si alto > ancho x 1,15, portada, página de misión, pausa y final se dibujan en una columna con botones propios (`V.on`, `V.draw`, `V.hit`); en apaisado no cambia nada. La esquina de arriba a la izquierda queda libre para el botón de la Consola. La partida y los rótulos de capítulo siguen en su franja.

## 2.53
Pedro, tras probar El recorrido: «Queda un poco raro el movimiento sobre la pared» y «las sogas son rígidas» (las barras, con su soporte vertical, se leían como sogas tiesas).
- Las barras pasan a ser sogas de verdad (`SO.ROPE` de largo, `SO.tip(b)` da la punta): ceden la mitad de lo que se inclina el cuerpo y, al soltarlas, se quedan meciéndose. `L.bars` sigue siendo la punta en reposo.
- En la pared corre como por el suelo, echado hacia delante (antes iba recostado hacia atrás y parecía flotar), con su sombra sobre la pared y algo más pequeño (`p.sc`).
- Arreglo: al rebobinar tras fallar una pared no se podía volver a correr por ella (`p.wrLast` se limpia en `SO.clear`).

## 2.54
Pedro: «Haz todo» a cinco mejoras de movimiento. Antes de tocar nada: el despegue, el encaje de la caída, el giro en seco y la frenada YA existían (art.lua, rama del héroe en `target`).
- En todo el juego (solo aspecto): impulso recogido en los primeros 0,04 s del salto; la caída se encaja más cuanto más alta (`p.landT` hasta 0,22) y la cámara da un golpe (`G.thump`); arranque con el cuerpo vencido y polvo (`p.startT`); la cámara se adelanta según la velocidad (hasta 200 px) y mira abajo al caer (`G.lookY`). No se aleja: el decorado solo se pinta al ancho de la pantalla.
- Solo con `L.soltura`: voltereta al saltar desde la pared; giro en la soga soltando una mano (`bar.turnT`); cornisa de un tirón si viene enlazando (`hang.fast`, `climb.fast`); cada salto de muro deja volver a subir corriendo (`p.upUsed`), y así se trepa entre dos muros; vigas (`beam=true` en el sólido: 56 % de velocidad y postura de equilibrio); tapices (`L.tapices`, `p.tap`: baja a 330 px/s rasgando, SALTO suelta).
- El recorrido ya no es gris: tema `villa` y piezas del capítulo 1. capR.lua pinta las casas del fondo por las que se corre (más claras que el resto del fondo), maromas y sogas (`LINES`), la viga y el tapiz (K.banner con su rasgón). Tres tramos nuevos al final: entre dos muros, viga y tapiz. El autómata lo acaba en 26,4 s.
- Ojo: el LÖVE simulado de las pruebas no tiene `love.math.triangulate`.

## 2.55
Pedro: «Lo de correr por la pared no queda bien»; propuso «palos que salgan» para ir «escalando o balanceando», y a las alternativas dijo «Haz todo». La carrera por la pared del fondo se quita del recorrido (el código de `p.wr` y `L.runwalls` sigue en soltura.lua, sin usar): visto de lado parece correr en el aire. No volver a proponerla.
- Palos: entradas de `L.bars` con `rigid=true` (la punta no cede). `L.casas` son las casas del fondo de las que salen (solo decorado).
- Tirolina: `L.tiros = {{x0, y0, x1, y1}}`, `p.zip`. Se agarra sola al pasar bajo la maroma; acelera hasta 760 px/s; SALTO suelta.
- Cornisa: `L.cornisas = {{x0, x1, y}}`, `p.shim`. 190 px/s mano sobre mano; al llegar al extremo se suelta; SALTO sube.
- Toldos: `L.toldos = {{x, y, w}}` (zonas, no sólidos): rebote de 1150. Usan la lona de img/toldos.png (se carga en C.setup).
- El recorrido tiene 10 tramos y el autómata lo acaba en 31,5 s.

## 2.56
Pedro: «se parece mucho gesto soga y saliente». En `M.pose` (soltura.lua) el colgado se separa: palo (`b.rigid`) = gimnasta, dos manos, cuerpo estirado y piernas juntas que azotan; soga = una mano, piernas recogidas contra el cabo, espada abierta, el cuerpo gira con la cuerda. Solo cambia la postura.

## 2.57
Pedro dijo «Sí» a llevar los movimientos al capítulo 1 con dos de pelea. `nivel1.lua` lleva ahora `L.soltura = true`.
- Lo que pinta la soltura sale de capR.lua a **solturaP.lua** (`setup`, `back`, `draw`); lo llaman capR y cap1. Las maromas pasan a datos: `L.maromas = {{a, b, bars}}`. Tirolina: `wall=true` (de muro a muro, sin postes) o `b0`/`b1` (pie de cada poste).
- Capítulo 1: las tejas sueltas del tramo 3 son ahora dos palos; el andamio q1 de la obra, dos sogas (r1 se ensancha a 200); el andamio q4, una cornisa que acaba sobre los guardias del pozo; las tejas del descenso (tramo 9), tirolina + toldo. Las tejas sueltas quedan solo en c5 y su cartel va allí. La Urraca sigue las rutas nuevas (GUIDE en cap1.lua). Sin usar en el capítulo: viga, tapiz, trepar entre muros.
- Pelea, solo con `L.soltura` (game.lua): caer sobre un rival desde más de 230 px (`p.apexY`) lo derriba (2 de daño, aturdido, rebote; enlace 'caida'); un golpe a quien está a menos de 64 px del borde real de su apoyo (150 con golpe fuerte) lo tira (`e.shoved`, remate 'edge', patada). No vale con jefes, élite ni alabarderos con tajo ligero.
- Autómata: `SO.bot` (palos, sogas, cornisa, tirolina, toldos) lo llama cap1.bot; rutas/nivel1.lua sin las plataformas quitadas. Con L.soltura Montiel trepa muros al empujar contra ellos: en lo alto del campanario el autómata vuelve a la tabla. Acaba el capítulo con 4 semillas sin morir (110–125 s).

## 2.58
Pedro: «Ve metiendo los nuevos movimientos en los siguientes capítulos» (y que se pueden crear imágenes si hace falta, «pero que quede bien»). Se va capítulo a capítulo.
- escena.lua llama a solturaP (`setup`, `back`, `draw`) en cualquier nivel con `L.soltura`; los capítulos ya no lo llaman. Se pinta después de lo propio del capítulo (por delante del humo).
- Capítulo 2 (`taberna.lua`): `L.soltura`, dos sogas del techo (y=60, punta a 270) sobre un fuego nuevo en la cocina (FLAMES {560, 1010} en cap2.lua; el matón de la ventana entra más allá). El autómata se suelta si queda colgado del borde de la trampilla.
- Capítulo 3 (`alcazar.lua`): `L.soltura`, cornisa a y=160 en la galería de los retratos en lugar de la tercera balconada (un salto simple desde el suelo no llega, así no se agarra sin querer) y tapiz del andamio del pintor al suelo.
- En los dos vale caer sobre un rival y tirarlo de un borde.

## 2.59
- Hoja pintada nueva `img/soltura.png` (original en imagenes-originales/soltura.png, 3x2, 268 créditos; la recorta `hoja2` de piezas.py): `so_beam`, `so_branch`, `so_spar`, `so_iron`, `so_cornice`, `so_ring`. Llevan prefijo porque K.box es común a todas las hojas ('branch' y 'ring' ya existían). solturaP pinta con ellas: los palos (`piece='branch'|'spar'|'iron'`; por defecto la viga), la cornisa con `stone=true` y la argolla de las sogas con `ring=true` (las que cuelgan del techo, sin maroma). La tabla PIECE de solturaP dice ancho y punto de agarre de cada una.
- Capítulo 4 (`toledo.lua`): `L.soltura`; dos toldos de lona en la calle en lugar de los balcones de volver a subir; tirolina del balcón de 12480 a la puerta de la forja. No se ponen toldos en la plaza: la tarasca la cruza entera.
- Capítulo 5 (`camino.lua`): `L.soltura`; tres ramas de encina para subir a las peñas de los tiradores y un toldo en la venta.
- En cap4.bot y cap5.bot, si Montiel está en un asidero se ocupa `SO.bot`.

## 2.60
- Los movimientos de soltura llegan a los capítulos 6 a 9 (`L.soltura = true` en arenal, carcel, galeon y nivel4).
- Capítulo 6 (arenal.lua): dos toldos de lona en el mercado (`L.toldos`) y un aviso al empezar.
- Capítulo 7 (carcel.lua): cuatro barrotes de hierro rígidos en la cocina (`L.bars` con `piece='iron'`) y su aviso.
- Capítulo 8 (galeon.lua): tres sogas en la cubierta alta, una colgada de una maroma (`L.maromas`) tendida de la verga al mamparo, y su aviso.
- Capítulo 9 (nivel4.lua): solo los movimientos (no tiene historia, así que solturaP no dibuja piezas allí).
- cap6, cap7 y cap8: el autómata cede a `soltura.bot` mientras cuelga. cap8.bot: si queda un enemigo de la tanda atrás, vuelve a por él aunque se aleje de la reja (`C.botGate`); antes se quedaba dando vueltas bajo el fuego del marinero.
- Autómata: capítulos 6, 7 y 9 sin muertes; capítulo 8 entre 0 y 1 muerte en cuatro semillas (igual que antes de los cambios).

## 2.61
- Espadas trabadas en los capítulos, solo con los jefes de espada: Gil Cordero (cap. 2), Luján (cap. 4), la Serrana (cap. 5) y don Nuño (cap. 8). `startLock` en game.lua: vale si `L.lock` (Sala de armas, como antes) o si el rival lleva `nokill` o `sub='twin'`. Siguen fuera Bracamonte (sin `sub`), Vogel y Blas (alabarda) y Mondragón.
- Empiezan cuando un golpe del jefe da en la guardia (PARADA mantenida) o cuando chocan los dos aceros; la parada a tiempo sigue siendo parada. La primera vez sale el aviso del cronista.
- prueba.lua: el autómata acierta el aro si hay forcejeo. `LOCKTEST=1` le hace aguantar en guardia ante el jefe para provocarlo y `LOCKFAIL=1` le hace fallar; imprime `LOCK t=...`. Probado así en los capítulos 2, 4, 5 y 8: todos terminan.

## 2.62
Pedro: «abre una sesión para capítulos nuevos» y después «haz varios capítulos». Capítulo 9 «La sierra» en borrador jugable: sin imágenes, voces ni música nuevas.
- `sierra.lua` + `cap9.lua` (índice 9 de niveles.lua). `nivel4.lua` no se toca: sierra.lua lo carga y lo corre D=15500 a la derecha (es la subida al monasterio).
- Frío (`C.frost` 0..1): sube en las zonas COLD, más deprisa con viento; a tope quita una vida cada 4,5 s. Lo bajan hogueras (`L.levers` con `candle, fire`, se encienden de un tajo), braseros y faroles encendidos. La escarcha del marco se dibuja por código (`C.overlay`).
- Hielo: `ice=true` en un sólido (game.lua multiplica por 0,17 el agarre). Alud: `C.front` (AV0, AVV, AVEND). Santa Brígida: `C.mem` fall → men → wave (3 tandas) → wake. Siluetas: `e.ghost = {r,g,b,a}` (art.lua).
- Provisional: Fray Bernabé usa la figura del fraile con rótulo; hielo, alud, puente de nieve y nevero por código.
- kit_sierra: los riscos (`K.crag`) son mallas con la textura de la peña. El crucero salía con la cruz del marcador (mismo nombre en K.box): ahora es `crucero`.
- «¡Arrecia el viento!» solo sale dentro de las zonas de viento (`G.windHere`).
- Autómata: los nueve capítulos terminan; el 9 en unos 125 s.

## 2.63
Capítulo 10 «San Blas de la Nieve» en borrador jugable (`monasterio.lua` + `cap10.lua`), sin imágenes, voces ni música nuevas.
- `capitulo.lua`: lo común a los guiones 10 a 12 (tandas, Urraca que espera, autómata: `H.hunt`, `H.gates`).
- Portillos: `L.levers` con `candle, port`; mientras no se corta la soga entran enemigos (`C.port`). Tranca: `C.bar` 0..100; los `e.axe` van al portón (`axeman`). Mosquete fijo en x=GUN. Tres tandas (`WAVES`) y Vela sostiene la puerta.
- Lesage (`sub='lesage'`): ofrece rendición a 12, 8 y 4 de vida; dispara y queda vendido al recargar. `G.DUELO` lista a quienes solo se hiere tras parar.
- `L.indoor = {{x0, x1}}`: tramos bajo techo, sin nieve. Tema `monasterio`.
- Provisional: Lesage usa bandolero2 y Bernabé el fraile, con rótulo.
- Los diez capítulos terminan con el autómata; el 10 en unos 135-150 s.

## 2.64
Capítulo 11 «El Ingenio» en borrador jugable (`ingenio.lua` + `cap11.lua`), sin imágenes, voces ni música nuevas.
- Ruedas: `L.wheels` genera las palas (sólidos con `move={R, cx, cy, T, ph, on, off}`; game.lua las hace girar; `on`/`off` = bandera que la mueve o la para). Compuertas: `L.levers` s1 (da agua a las ruedas 2 y 3) y s2 (corta el túnel `FLOWT` segundos; la rueda 4 se para mientras).
- Chorros de metal: `JETS`; fosos: `PITS` (mandan al jugador a `killY`). Fuego de la huida: `C.front`, `FLAMES`.
- Nuño: a 3 de vida baja la espada (`truth`), deja de ser rival (`sub='salcedo'`) y sujeta la viga. Su nombre es el tercero del capítulo.
- Tema `ingenio`: horizonte de Toledo, provisional. Autómata: unos 115 s, sin muertes.

## 2.65
Capítulo 12 «La cuenta de don Fadrique» en borrador jugable (`valdehierro.lua` + `cap12.lua`), sin imágenes, voces ni música nuevas.
- Gentío: `CROWDS` (los que tienen `dx` andan). Dentro y sin atacar, `G.pHidden`; tras 1,6 s escondido los corchetes de la plaza (`zone='pz'`) te pierden. La gente de delante la pinta `C.drawFront` (gancho nuevo en art.lua, tras los personajes).
- Bracamonte pelea a tu lado en la galería (`ally`). Vogel abre la puerta. Tejado nevado con hielo entre la galería y el despacho.
- Marqués (`sub='marques'`): a 10 y a 5 de vida apaga un candelero (`CANDLES`, `C.lights`); a oscuras lo delata el brillo de la espada.
- Provisional: el marqués usa la figura de Gil con rótulo. Falta el epílogo «Cuarenta y tres» (sin nivel ni jefe).
- Nombres: 43 en total entre los doce capítulos. Autómata: los doce terminan; el 12 en unos 80 s (corre sin esconderse).

## 2.66
Capítulo 12: corregido el motivo del marqués según la Biblia (vende la flota para acabar con la guerra, no por la deuda) y que fue él quien negó el socorro.

## 2.67
Hilo de la historia: la página inicial de los doce capítulos empieza siempre con «Lo que sabes» y acaba con «Lo que buscas» (campos `place`, `goal` y `text` del `brief`; el texto debe empezar por «Lo que sabes: »).
- El marqués de Valdehierro se nombra desde el capítulo 1 como quien negó la ayuda en Santa Brígida, y reaparece en el 4, 9, 10, 11 y 12. No se han tocado frases con voz.
- Horizontal: página de 900x654 en y=40; el texto cabe en seis líneas. Más largo pisa el «Pulsa para empezar».

## 2.70
Pedro: el juego entero le dura unos 40 minutos, «Parece poco»; «Venga alarga el 7». El capítulo 7 pasa de 18000 a 40600 de ancho y de 77 a unos 190 s con el autómata (Pedro tarda cerca del doble). Sin créditos: todo con piezas y fondos ya pintados.
- Lo de antes conserva sus coordenadas hasta x=8640; escalera, azotea y archivo van +14700; el patio del motín, +19600; Mondragón, +22600.
- Nuevo: patinillos (trepar entre muros, 180 de hueco), patio de los locos (cornisa y barrotes; si caes, tablas l1..l5), sala de las llaves (`L.keys`, viga, muros y tablas), persecución (`C.front`, AVV=338; `C.hunters` corren; la reja `g_fuga` es `timed` y cae al pasar), tejados con espada (sogas, toldos, cornisa, tirolina) y tres celdas (`L.levers` con `cell`; `L.cells`, los arcos de fondo_celdas).
- `L.dark` manda ahora también en si te da la luz (`G.pLit`). Techos por tramos, cada planta con su `B(lámina, x0, x1, y del suelo)`.
- rutas/carcel.lua usa una tabla con `__index` para elegir según qué llaves faltan.

## 2.69
- Epílogo «Cuarenta y tres» (campanario.lua + cap13.lua, tema `epilogo`). Sin enemigos: calle, subida por dentro de la torre y campana. Coste real: 2.082 créditos.
- `roll()` lee C.names de cap1..cap12: si se añade o quita un nombre en un capítulo, cambia aquí también el total (tienen que ser 43). Nuño va el 17.
- 10 campanadas con ESPADA; luego la Urraca ayuda (`C.auto`) y siguen solas, más deprisa si se sigue pulsando. Una luz en Madrid por campanada.
- `story.count()` sustituye a la cuenta de nombres del marcador y del final. `L.epilogue` cambia los rótulos a «Epílogo» y «Fin».
- niveles.lua: el epílogo es el 13; las salas pasan al 14 y 15.
- Voz de Montiel: su dueño retiró «Luca - Expressive» (J3CBTyagZLR7M4EvWrVr) de la biblioteca el 28-12. El epílogo usa «Luca – Expressive Stories» (IsQj2Jrbl2mVwgldjWJo), del mismo autor. Lo ya grabado no se toca.
- `T.tall` (kit_taberna.lua): lámina vertical. Voces: `python3 sonidos268_voces.py epilogo` (usa voces.py).

## 2.68
- Capítulos 9 a 12 en versión final (dejan de ser «borrador» en niveles.lua). Coste real: 19.580 créditos de ElevenLabs.
- Personajes nuevos (img/pj_*.png): lesage, fadrique, bernabe, valon, hachero, valon2, corchete, librea y monedero. Todos menos hachero y valon2 toman la espada de otra hoja (`lend` en figura.lua). El hachero lleva el hacha entera en la mano (art.lua, rama del garrote). Caras de dolor y esfuerzo en caras2.png/caras2.lua (`caras/cortar.py dolor esfuerzo 2`).
- Hojas de piezas: alud, nevadas (cap. 9), sanblas (10), ingenio (11), navidad y despacho (12). `xlamp` no se usa (farola del XIX).
- Fondos: brigida, sanblas, claustro, refectorio, biblioteca, cripta, iglesia, segovia, laminado, canal, fundicion, recibos, navidad, soportales, retratos, despacho. `K.tb.backdrop` tiene un último dato, `fade`: la franja de arriba que se deshace en el cielo.
- Sonido: `sonidos268_mus.py <carpeta>` (5 músicas, 3 ambientes, 5 efectos) y `sonidos268_voces.py` (corta las voces). Bancos en voces.lua: wm y wn Montiel, wu Urraca, ws Serrana, wb Bernabé, wv Vela, wo Nuño, wl Lesage, wf don Fadrique, wr Bracamonte, wg Vogel, wt soldados, wi guarda, wc correo, we vendedora; vw = gritos de los valones, tres voces.
- Voces nuevas: Bernabé = Aldaci X5WUDb2zz1qYdHtteyEr, Lesage = Gregoire 6tFn0TWkv3WjwG4KPmEk, don Fadrique = Gabriel Jiménez García 0ax9MLYGdJqDICkrcrJ0, vendedora = Engracia CAUZuxZlJAKTgeXNvW7T, valones = Gaspard, Antoine y Leon.
- Probado con el autómata (los doce capítulos) y con capturas; no en aparato, y las voces y músicas no se han escuchado.

## 2.71
Cuatro capítulos nuevos en borrador («en gris»): solo piezas, fondos, figuras y músicas que ya estaban, sin créditos; hablan con murmullos.
- **La numeración sale de `niveles.lua`** (N.list). Los archivos conservan su nombre (cap9.lua es hoy el capítulo 12) y los rótulos «Capítulo N» de páginas y finales se corrigen al vuelo (N.chapter, N.following, L.outro). `acto.txt` guarda ya el nombre del archivo; los números de antes se traducen con N.old. `borrador=true` añade «(borrador)» a la portada: quitarlo al pintar el capítulo.
- **borrador.lua**: piezas del nivel (gate, plank, wave, rows), lances por tandas (B.start/step/retry), figuras por capítulo (B.dress) y autómata (B.bot).
- **4 El corral de comedias** (corral.lua, capcorral.lua): barra de aplauso; al llenarse cae la nube y aturde. Jefe: el galán.
- **7 Santa Brígida** (brigida.lua, capbrigida.lua): puestos de tiro; un tajo ordena la salva y gasta pólvora. Tres días, de sesenta hombres a diecisiete.
- **11 La marea** (marea.lua, capmarea.lua): C.tt mueve L.water (tiempos LOW, UP, HIGH, DOWN en capmarea.lua). Bajo el agua empuja L.flows, se aguanta AIR segundos y los enemigos de abajo se ahogan; las balsas (float) flotan.
- **15 El acueducto** (acueducto.lua, capacueducto.lua): contrapesos (L.lifts + palanca del mismo id): suben en UP, esperan STAY y bajan en DOWN. Jefe: el capitán de la guardia (sub capguardia).
- Ninguno tiene nombres escondidos: siguen siendo 43. El marcador de nombres se oculta si no hay.
- Autómata: 137, 223, 148 y 118 s. Los 17 capítulos pasan. Sin probar en aparato.
- Falta para la versión final: fondos y piezas propios (corral, salinas, lo alto del acueducto), voces y músicas.

## 2.72
Pedro, de Santa Brígida: «Mis soldados están ahí como lelos sin moverse, deberían aparentar defender el puesto».
- Los hombres son E.npc con `n.soldier = true`: art.lua (enemyPose) los pinta como tropa, con su arma y sus posturas de combate, en vez de como paisanos.
- `soldier()` en capbrigida.lua: el ballestero apunta, tira y arma (uno de cada tres tiros hiere); los de espada y alabarda salen hasta 170 de su puesto (`n.post`), golpean, paran y vuelven. Nuño también se bate el primer día.
- Al bajar la cuenta, los que sobran caen donde están (`fall`) en vez de desaparecer; al acabar el día, los que quedan celebran (`n.cheer`).
- Autómata: 207 s (antes 224), porque ahora ayudan algo.

## 2.73

La cárcel (acto 9, carcel.lua + cap7.lua), repaso del decorado tras la 2.70. Pedro: «por correr no has cuidado detalles del decorado
y objetos (tirolinas etc)». Nada de recorrido ni de reglas: solo lo que se ve. 1.616 créditos de ElevenLabs.

- Hojas nuevas (originales en imagenes-originales): `carcel2.png` (16 piezas: zpost, zanchor, jcrate, jbarrel, jsacks, jhamper, clever,
  clever2, cellopen, keyhook, jwindow, jcorbel, ibracket, jchain, jchimney, jlantern) y `franjas2.png` (6 franjas que se repiten en
  espejo como las de franjas.png: jflag, jrail, jwalk, jceil, jbeam, jcourse). Se recortaron con `hoja()` de piezas.py y un detector de
  filas; las tablas están añadidas a mano al final de piezas.lua (piezas.py no las regenera todavía).
- Fondos nuevos: fondo_patinillo, fondo_naves (la nave de la persecución, una sola lámina de 1540 de alto), fondo_locos (el patio de
  los locos, tres plantas y cielo en una lámina) y fondo_llaves.
- kit_palacio.lua: si está cargada franjas2 (solo el tema `carcel`), floor, pwall, ceil y ledge se pintan de cárcel: losas sobre canes,
  machones de sillería, viguería, y pasarelas de tablones con baranda de hierro (las cortas, repisas sobre palomillas). El resto de
  capítulos con el kit del palacio no cambia. T.carcel.colors da la piedra parda.
- solturaP.lua: la tirolina con postes usa el poste pintado con garrucha (zpost) si está la hoja carcel2, que ahora se carga en
  cualquier capítulo con L.tiros. La de la persecución deja de ser `wall` y lleva postes.
- carcel.lua: los tejados son `kind='roof'` (fachada y tejas del kit general); el techo del patio de los locos es `none` (cielo);
  `L.casas7` son las casas vecinas que pinta cap7.back detrás (de ellas salen la maroma, la cornisa y los toldos).
- cap7.lua: cajas variadas (cajón, barril, sacos, cesto), llaves colgadas de su escarpia, palancas de hierro pintadas (subida y
  bajada), celda abierta pintada, viga y madero de las sogas colgados de cadenas. Fuera los haces de luz y las celdas por código.
- Autómata: acto 9 fin=true (191 s, 21/21 faroles, 0 muertes); actos 3, 4 y 5 fin=true.

## 2.74
El corral de comedias (acto 4), terminado. Pedro: «No veo como esto encaja con un corral de comedias… ¿es el itinerario el de un corral?». No lo era: de 23.600 px solo el tablado y el vestuario eran corral. La geometría (ya probada) no cambia; cambia lo que es cada sitio.
- **Recorrido**: calle del Príncipe y puerta (0..1540) → zaguán con cobrador y alojería (1560..2600) → galerías sobre el patio: cazuela, aposento y corredor (bloques `grada`, 2600..6060) con el patio de mosqueteros debajo (suelo nuevo `mosq` a 560: ya no hay vacío) y tres mantas (`L.toldos` con `piece='manta'`) que devuelven arriba al que cae → maroma del toldo → vestuario (7000..9100) → trepa a las tramoyas → telón → tablado (tres jornadas y el galán) → callejón y tejados → calle a la salida de la función → cobertizo de las tramoyas → corralón de los carros.
- **Kinds nuevos** (en capcorral.lua, solo dibujo): `K.solid.grada` (tablón + fondo_gradas), `cwall`/`carch` (tabique de madera, en vez de `pwall`/`arch`), `cpiso` (`piso='tabla'` o `'tierra'`). `L.cornisas` admite `piece` (viga pintada) y los toldos `piece` (solturaP.lua).
- **Arte** (ElevenLabs): hoja `corral` (nube, mosqueteros, manta, cartel, alojeria, baul, perchero, utileria, bastidor, dragon, sol, candilejas, banco, cobrador, saco, trono), 7 fondos 3:1 (`fondo_corralfuera`, `zaguan`, `corralpatio`, `gradas`, `vestuario`, `tablado`, `corralon`) y dos personajes (`pj_autor`, `pj_galan`). La nube y el público ya no se dibujan por código.
- **Voces**: bancos `yca` (autor, Rafael orF2qy9215xjwqqxqsWW), `ycm` (Montiel), `ycu` (Urraca), `ycg` (galán, Fernando qCpeKeRp8nkdJgckZbTo), `ycw` (guardia, Damián) e `ycp` (público, David). Cortadas con las marcas de tiempo por palabra que devuelve ElevenLabs, ajustadas al mínimo de energía (/tmp/w/voces3.py). Efecto `aplauso`.
- **Coste real**: unos 2.875 créditos (hoja 667, fondos 7×60, personajes 2×580, voces 620, aplauso 8).
- Sale de «borrador» en niveles.lua. Autómata: acto 4 fin=true (141 s, 16/16 faroles, 0 muertes); 7, 9 y 15 fin=true. Sin probar en aparato; nadie ha oído las voces.

## 2.75
El corral, sin «cuadro». Pedro (30-12): «personajes dibujados detrás estáticos y a una escala totalmente diferente, parece más que paseas por un cuadro que por un escenario del juego».
- Fuera la gente pintada: `fondo_corralpatio` y `fondo_gradas` se sustituyen por `fondo_patio2` y `fondo_gradas2` (solo arquitectura, pisos bajos a la escala de Montiel, tono apagado); fuera los corros `mosqueteros` de la calle y del patio.
- El público son figuras del juego (`E.npc` con `n.spect`, lista `C.spect` en capcorral.lua): cola en la calle, mosqueteros en el patio, sentados en las galerías y gente a la salida. Miran a Montiel y jalean (`n.cheer`, gesto nuevo en art.lua) cuando salta o pelea cerca.
- Los hombres de la manta, a la talla de Montiel, y la manta se mueve. El público del tablado: dos filas de cabezas a escala del juego, cada grupo a su ritmo.
- Regla: nada de personas pintadas en los fondos; la gente, siempre con figuras del juego y en movimiento. 120 créditos (dos fondos).

## 2.76
El laberinto: nivel de PRUEBA, en gris y fuera de la historia (último de la portada, `sala=true`). Pedro (30-12) ve el juego «lineal y monótono» y pidió probar un nivel con la esencia del Prince of Persia original, esquemático y sin arte, para decidir después si se intercalan niveles así con los de acción.
- `laberinto.lua` (datos) + `capL.lua` (todo lo propio). Veinte salas: cinco columnas A..E de 1100 por cuatro plantas (suelos en `L.FY`); el plano está en la cabecera de laberinto.lua. Tema `gris` (temas.lua): sin lámina ni planos de fondo.
- Sin flecha de objetivo y sin rejas de matar. La puerta (B3) se ve desde el inicio tras una reja; la abre la palanca de E4, y E4 se abre con la palanca del fondo del sótano (E1). Dos caminos hacia D4: por arriba (losa que abre una reja 7,5 s, púas, cuchillas y suelo falso) o por abajo (dos duelos, tablas sueltas, saeteras). Tres enemigos en total. Dos frascos escondidos (C3, bajo el suelo falso; B1, entre púas): una vida más cada uno.
- Lo que el motor no sabía y hace capL.lua: faroles en cualquier orden (`L.faroles`; `L.checkpoints` tiene un solo punto con `ride='-'` para que el juego no lo avance, y el guion lo mueve), avisos por sala (el motor solo mira la x: `L.hints` no sirve en un nivel por plantas, se usa `E.tip` desde `C.draw` comparando la planta), frascos, reloj, nombre de la sala en pantalla y resumen al salir. Ojo con todo lo que el motor decide solo por x (`L.dark`, `L.hints`, faroles) si se hacen más niveles así.
- Los sólidos son `kind='none'` con `gris=true` y los pinta `C.back`. Rejas, losas, púas, cuchillas, saeteras, tablas y puerta son las piezas de siempre.
- Sin `L.soltura`: solo salto, doble salto, agarrarse al borde y subir, impulso, barrido y golpe fuerte. Se sube de planta por los huecos del techo (doble salto y borde).
- Autómata: `C.bot` sigue puntos de paso (`C.routes`). `RUTA=arriba|abajo|secreto|sotano python3 run.py . ../CapaYAcero 20` (prueba.lua ya deja pasar una sala si se pide por número). Las cuatro rutas terminan (55 a 73 s, 0 muertes); los 17 capítulos siguen terminando. Arrancado con LÖVE real (xvfb + softpipe) para ver las salas. Sin créditos. Sin probar en aparato.

## 2.77
El laberinto rehecho. Pedro (30-12), tras acabar el de la 2.76 en 2:48: «las habitaciones yo intentaría darle más variedad. Ahora es una cuadrícula perfecta», unir salas a lo alto y a lo ancho, meter cosas para lucir movimientos, y mandó de referencia el mapa de Prince of Persia: The Lost Crown.
- El nivel se «excava»: `L.rooms = {{nombre, x0, y0, x1, y1}}` son los huecos (salas, pozos y pasos; el suelo de una sala es su y1) y el final de laberinto.lua calcula los sólidos (todo lo demás) y `L.lips` (filos de suelo que pinta capL). Lo que se añade a lo excavado va en `L.extra`: rejas, repisas `oneway`, pilares, poyos, viga y tablas. Ya no hay `L.FY` ni columnas.
- 9060 de ancho por 2200 de alto, 20 salas de tamaños distintos: galería larga, pozo de tres alturas, gran sala de 1900 por 800, torre, foso, sótano, y un ala este nueva (cisterna, aljibe y desván).
- Con `L.soltura`: patinillo y dos pilares para trepar entre muros, palos (pozo, foso y aljibe), cornisa sobre púas, tirolina y toldo en la gran sala, tapiz en la torre, viga en el foso, tablas que se hunden en la cisterna.
- Cadena: la puerta (junto al inicio, tras una reja) la abre la palanca de la sala del capitán; esa sala la abre la palanca de lo alto del aljibe, al que se llega por el sótano y la cisterna; del desván se vuelve por un atajo (reja `atajo`, solo se abre desde dentro). Hasta el sótano hay tres bajadas (corredor bajo y foso, torre, huecos del foso). Tres frascos (cuarto secreto bajo el suelo falso, tras la cornisa, fondo del sótano), cinco enemigos.
- Ojo: la tirolina se coge también por la mitad si se salta bajo ella; por eso el hueco de la gran sala está más allá de donde acaba.
- Autómata (`C.bot`): puntos `{x, y}` con y = suelo de llegada, y tipos `up`, `down`, `hop`, `from`, `chim`, `toldo`, `hit`, `retry` (explicados en capL.lua). `RUTA=arriba|abajo|todo`, `TRAZA=1` lista los puntos y `DEPURA=1` la posición cada cuarto de segundo. Terminan las tres: 78, 72 y 126 s, sin muertes. Visto con LÖVE real en doce sitios. Los capítulos no se han vuelto a pasar: solo cambian laberinto.lua y capL.lua. Sin créditos.

## 2.78
El laberinto, tercera vuelta. Pedro (30-12) acabó el de la 2.77 en 2:50: «Es corto, no? Tampoco queda muy claro qué puerta abre cada palanca. Igual hay que llevar la cámara allí?».
- `G.peek` (game.lua, al principio de `G.step`): `G.peek = {x=, y=pies, gates={sólidos}}` para el juego unos 2 s, lleva la cámara allí, abre esas rejas a la vista y vuelve. Sin `G.peek` no hace nada; lo puede usar cualquier guion. capL lo llama con `C.peek(G, id)` en cada palanca y la primera vez que se pisa cada losa.
- Cada palanca, losa y su reja llevan la misma marca (I a IV las de la salida; A, B, C, D, L las demás), y arriba se lee «rejas de la salida n/4».
- La salida tiene ahora cuatro rejas: I capitán (como antes), II al fondo de la cornisa, III en la cripta, IV en las buhardillas.
- Zonas nuevas: las buhardillas (encima de todo, 5300 de largo; se sube por un hueco del techo de la galería y se sale cayendo al balcón del capitán: hierros sobre púas, tres cuchillas, dos toldos, un alférez) y las catacumbas (se baja por el fondo del sótano: osario, grieta con maroma, cripta con el carcelero, trepar por el pilar, y un atajo, reja D, que sale al corredor bajo junto al inicio). El nivel mide 9060 por 3740 (`L.top = -700`: hay salas con y negativa). 28 salas, 11 enemigos.
- Autómata: rutas `arriba`, `abajo` y `todo` terminan en 119, 147 y 165 s sin muertes. Los 17 capítulos vuelven a terminar (se tocó game.lua). Visto con LÖVE real en diez sitios, también la cámara yendo a una reja. Sin créditos.

## 2.79
El Alcázar (capítulo 3) rehecho como nivel por salas. Pedro (30-12) dio por bueno El laberinto y pidió sustituir el Alcázar por uno de ese tipo, con arte para que las salas se distingan. Después irán Santa Brígida (7), El Ingenio (14) y Don Fadrique (16).
- `salas.lua` (nuevo, compartido): `carve(L)` excava `L.rooms` y deja `L.solids` (macizos `mass=true`), `L.lips` y `L.roofs`; `bot(C, G, I, ruta)` es el autómata por puntos de paso (con `wait=bandera` nuevo); `room`, `join`, `track`. El laberinto de prueba sigue con su copia en capL.lua.
- `alcazar.lua`: 9060 por 2000, tres plantas (suelos 2400, 1900 y 1300) y 13 salas; `L.rooms` lleva en el sexto campo la clave del fondo. El ala oeste (x < 3080) está a oscuras con centinelas y velas; `L.dark` solo sabe de x, por eso el sigilo ocupa un ala entera. La versión de pasillo está en el historial (2.78).
- Historia igual, mismas frases (las voces se emparejan por texto): el archivo tiene tres cerrojos (I palanca tras las lámparas de las salas del consejero, II posar para el pintor, III palanca del cuerpo de guardia), clave e Inés, alarma, Vogel, tapiz de la escalera de bajada y huida por el paso de ronda hasta las minas, donde está la puerta (inicio y salida). La ronda del obrador entra por la puerta contraria a la del jugador. Sin flecha: el objetivo va en palabras; `G.peek` enseña cada reja; marcas I, II, III y A.
- `cap3.lua` pinta: fondo por sala (`FONDO`, con `K.tb.backdrop`, de abajo arriba para que cada sala tape lo que le sobra a la de debajo), decorado, macizos de sillería (`K.wall`), mármol en `L.lips` y artesonado en `L.roofs`. Fondos prestados de otros capítulos mientras no se pinten los suyos: llaves (cuerpo de guardia), bodega (paso de ronda), retratos (pasillo), despacho (salas), camara (armería), alcazar (zaguán y rellano), torre (escalera).
- Vuelta al último sitio seguro en cualquier orden (`L.cps`, como los faroles del laberinto). Vogel, vencido, sigue de rodillas tras morir Montiel.
- Autómata: `RUTA=pintor|zaguan python3 run.py . ../CapaYAcero 3`; terminan en unos 130 s, con una o dos muertes en la armería (la versión de pasillo, 77 s). `rutas/alcazar.lua` está vacío a propósito. Visto con LÖVE real en 13 sitios. Sin créditos.

## 2.80
Arreglo del Alcázar por salas. Pedro (30-12, en el iPad): «Si subo al nivel 2, no puedo volver a bajar, me lo impiden las plataformas» y un candelabro en el aire.
- Las repisas del hueco de las cocinas a la galería tapaban el hueco entero y la de arriba quedaba con la cabeza dentro del hueco: no se podía ni caer ni salir andando. REGLA para todo nivel por salas: las repisas de un hueco nunca lo tapan entero (media anchura, alternadas) y ninguna queda a menos de 100 por debajo del techo de la sala. Arreglado igual en la escalera del pintor y en la subida a las buhardillas de El laberinto.
- La vela v4 y el punto de vuelta de la galería estaban sobre el hueco: nada se apoya en `L.levers`, `L.props` o `L.cps` sin suelo debajo.
- Ruta nueva del autómata, `RUTA=baja`, que sube y baja por los dos huecos (no llega a la puerta: se para al final).

## 2.81: el Alcázar con sus salas pintadas

- Siete fondos nuevos (ElevenLabs, gpt-image-2.5-sunburst, 1.065 créditos: cinco a 112, el zaguán 4:3 a 237 y la escalera 2:3 a 268): `fondo_guardia`, `fondo_ronda`, `fondo_tapices`, `fondo_consejo`, `fondo_armeria`, `fondo_zaguanalc` y `fondo_caracol` (de este salen dos recortes: `fondo_caracol` para la escalera de bajada y `fondo_caracol2` para la del pintor). Originales en `imagenes-originales`. Ya no hay salas con fondos prestados salvo el rellano de Vogel, que conserva el del Alcázar de siempre.
- Sin personas pintadas; en el zaguán se oscurecieron los cuadros del fondo.
- `cap3.lua`: tabla `FIT` por lámina (parte de arriba que se recorta, parte de suelo pintado que queda bajo el suelo del juego, centrada o no, brillo). La lámina se ajusta a la altura de la sala y se recorta con `intersectScissor` al hueco de la sala, para que no pise las vecinas. El zaguán va centrado y sin repetir.
- No hizo falta la hoja de piezas presupuestada: muebles, armaduras, balaustres y lámparas ya eran piezas pintadas.
- `mock.lua` admite `transformPoint` y las funciones de recorte.
- Comprobado: rutas `pintor` y `zaguan` fin=true; diez capturas en LÖVE real.

## 2.82: San Blas de la Nieve por salas (capítulo 13)
Encargo de Pedro (2-1-2027): estilo laberinto en todos los niveles donde tenga sentido, arte final y enemigos cuidados.
- `monasterio.lua`: 9960 por 2860 (`L.top = -900`), 16 salas alrededor del claustro: cocina, refectorio, sala capitular e iglesia (suelo 1600); celdas, biblioteca y escritorio (1000); bodega, nevero, cripta (2200 y 2300) y osario (2680); torre y terraza (400). La versión de pasillo está en el historial (2.81).
- Misma historia y mismas frases. Las sogas de los tres portillos están repartidas (I celdas, II bodega, III escritorio), en cualquier orden; cortadas, se abre la biblioteca; la cuenta abre la losa de la cripta; la reja C se abre desde el osario; A es un atajo desde la cripta al nevero. Iglesia, torre, campana y Lesage, como antes.
- `cap10.lua`: la cámara enseña cada cosa que se abre con una cola (`C.pk`), porque durante `G.peek` no corre `C.update`. Se vuelve al último farol pisado (`L.cps`); al empezar el asalto de la iglesia se fija el farol de dentro, porque la trampilla se cierra (si no, morir allí dejaba fuera).
- Enemigos: cada uno solo ve en su sala (`e.rid`, `e.seeY`), con su trozo de suelo (`minX`, `maxX`); los de los portillos salen de la sombra (`e.ghost`) y son dos como mucho; los de la iglesia bajan a pulso por una soga que se ve (`abseil`); los hacheros aceleran y frenan; Vela pelea al lado de la tranca sin matar.
- Nueve fondos (ElevenLabs, gpt-image-2.5-sunburst, 1.135 créditos): `fondo_sbcocina`, `fondo_sbceldas`, `fondo_sbbodega`, `fondo_nevero`, `fondo_escritorio`, `fondo_capitular`, `fondo_osario`, `fondo_torresb` (1:3) y `fondo_sbpatio`. OJO: `fondo_celdas` es de la cárcel y `fondo_patio` de Toledo; mirar `img/` antes de poner nombre a una lámina.
- Pasos y huecos en piedra clara, con jambas y dintel, para que no se confundan con los macizos.
- Autómata: `RUTA=oeste|este|vuelta`. `oeste` y `este` terminan en unos 210 y 190 s (antes 150). `vuelta` sube y baja por los huecos de las celdas, la bodega y el nevero y se para al final (fin=false a propósito). `rutas/monasterio.lua` está vacío a propósito. Visto en LÖVE real: 19 sitios, los portillos, el asalto, el duelo y el final.

## 2.83: La marea y El acueducto, terminados

(Los guiones y originales llevan «282» en el nombre porque se empezó con ese número.)

- **Capítulo 11, La marea** (`marea.lua`, `capmarea.lua`): rehecho como laberinto por salas con `salas.lua`. Molino de mareas, galeón varado y torre de almenara, unidos por el canal y las salinas. El agua sube y baja por salas enteras y abre o cierra el paso; hay tres compuertas en el orden que se quiera. El pilote de arriba a la derecha marca la marea. Autómata: `RUTA=molino|torre`, 170 a 190 s (la versión de pasillo está en el historial, 2.81).
- **Capítulo 15, El acueducto** (`acueducto.lua`, `capacueducto.lua`): sigue siendo de acción, a propósito, porque es un paso por lo alto entre dos laberintos (14 y 16). El arrabal tiene dos caminos, por los tejados o por dentro del campanario, y el torno de arriba abre la reja del barrio (`G.peek`); bajo las losas sueltas hay andamios; fuera cuatro rejas de matar. Autómata: `RUTA=dentro|tejados`, 95 a 110 s.
- Los dos pierden el «(borrador)». Siguen sin nombres escondidos (43 en total).
- Los macizos son `kind='none'` y los pinta el guion del capítulo; ningún rectángulo de código a la vista. Fondos sin personas.
- Arte (`nuevas282.py`): fondos pajar, granero, muelas, engranajes, carcavos, darsena, peciobat, peciobod, peciocam, salinas, almenara, pozo y arrabal; hojas `molino`, `arcos` y `acueducto`. Ojo: `bpostM` y `strawbed` se llaman así porque `bpost` y `cot` ya existían.
- Voces (`voces282.py` y después `voces282b.py`): bancos zm Montiel (IsQj2Jrbl2mVwgldjWJo), zu Urraca (aKuy0f95jWuGqO5w92vP), ze Esperanza (bIxAp26IRo2XeKYVbKwX), zx matones y guardias (D7I2HwFziMijSEmGmxxN), zb Bracamonte (Bc5XlbDodgyq0gU3krLW), zc capitán de la guardia (xDBQcgkcIkVTnR4ef6Cy). Música `marea` y ambiente `molino`. Nadie las ha oído.
- Unos 5.900 créditos: 2.575 en imágenes, 2.500 en voces y 830 en música y ambiente.
- `art.lua`: el agua general no se dibuja si el nivel lleva `L.waterRooms` (la pinta el guion por salas).
- `foto_love.sh <capítulo> <carpeta> "x,y[,marea,espera]" …`: capturas en LÖVE real en los sitios pedidos.
- `empaquetar.py` adelgaza ahora también la música y los ambientes: el `.love` se acercaba a los 100 MB que admite GitHub por archivo.
- `AUDITA=1 python3 run.py . ../CapaYAcero <n>` (`audita.lua`): mide, de lo que se ve, quién está quieto más de 5 s, corre sin avanzar, resbala, gira como una veleta o pisa el aire.

## 2.85: El Ingenio (14) y La cuenta de don Fadrique (16) por salas

- Misma historia y mismas frases (comprobado comparando los textos con la 2.81: las voces se emparejan por texto). El plano de cada nivel está en la cabecera de `ingenio.lua` y `valdehierro.lua`.
- `casa.lua` (nuevo, compartido por los dos): `peek`, sitios seguros en cualquier orden, `guards`, `enter` (refuerzos que entran andando por una puerta, no del cielo), `crowds` (gente viva), fondos por sala recortados a su hueco (`rooms`), macizos (`masses`), marcas, avisos por planta, nombre de la sala y, para el autómata, `leap` (pasarelas que se mueven) y `recover` (si lleva 13 s sin llegar, retoma la ruta por el punto más cercano de esa planta).
- Guardias: en `L.enemies`, `room={x0, x1}` es lo que defienden cuando te ven y lo que limita su vista (no ven a través de las paredes); `minX/maxX`, su ronda; `work='torno'|'mazo'|'carga'|'charla'`, su faena. Si te pierden, vuelven andando a lo suyo. En `art.lua` solo se han añadido esas poses, el paso de paseo de los `E.npc` (`state='walk'`) y el martillo del taller.
- Los paseantes llevan la zancada del motor (`runPh` con `min(27, 8+v*0.0442)` y `gait` con su velocidad real): con otra cuenta, resbalan. Comprobado con `AUDITA=1`.
- El Ingenio: tres cerrojos en cualquier orden (taller, fondo del túnel, desván). La rueda grande (`L.wheels`, `big`) sube del pozo al taller; la compuerta del túnel corta el agua 8 s y para también la rueda. Después del duelo, huida con fuego que sigue el recorrido (`prog`), no la x.
- Don Fadrique: la gente de la plaza son figuras del juego en corros que andan, también en el patio y entre los invitados del salón; dentro no te ven. Dos llaves (bodega y alcoba) en cualquier orden, pelea con Bracamonte, tres retratos (uno abre el paso, los otros dos llaman a la guardia; la pista está en la biblioteca) y el patio cruzado por los faroles colgados. `L.dark` y `L.indoor` los mueve `C.update` según la planta.
- Once fondos nuevos (gpt-image-2.5-sunburst, 1.682 créditos: nueve a 112 y dos 1:1 a 337): `fondo_cunos`, `fondo_pozorueda`, `fondo_plata`, `fondo_fuelles`, `fondo_sacos`, `fondo_desague`, `fondo_bodegamarques`, `fondo_patiomarques`, `fondo_salon`, `fondo_alcoba`, `fondo_cochera`. Sin personas pintadas. Originales en `imagenes-originales`.
- Ojo: si `elevenlabsusercontent.com` está cortado, `creative_get_flow_run_status` da una `fallback_download_url` que sí baja.
- Ojo: las piezas de una lámina que no está en `sheets` del tema se ven bien si antes se cargó otro capítulo y mal si no. Comprobar siempre arrancando de cero (`capturas.sh` lo hace).
- `empaquetar.py`: JPG a calidad 78 (84 hasta la 2.83), además de la música aligerada. Medir el `.love` antes de publicar: GitHub no admite más de 100 MB.
- `capturas.sh` y `capturas_main.lua` (nuevos): capturas y tiras de fotogramas con LÖVE real en los puntos que se pidan.
- Autómata: `RUTA=tunel|desvan` en el 14 (137 y 145 s) y `RUTA=bodega|alcoba|campana` en el 16 (unos 131 s), sin muertes. Los 17 capítulos terminan. Sin probar en aparato.

## 2.86: Santa Brígida por salas

Pedro (2-1): «aplica el estilo laberinto a todos los niveles donde esto tenga sentido… dótalos de la estética final… decide solo». Esta versión junta además la 2.82 (San Blas), la 2.83 (la marea y el acueducto) y la 2.85 (el Ingenio y don Fadrique).

- `brigida.lua` rehecho con `salas.lua`: 12.100 por 3.000. El paso es el centro y los tres días se aguantan en el mismo sitio. De noche se sale al este a por la pólvora: por las sogas del barranco o bajando al arroyo helado y la cueva del hielo (púas entre el hielo, se trepa entre dos muros hasta la trasera). El polvorín tiene un cerrojo que se abre con la palanca de la atalaya del campamento (`G.peek` lo enseña). Se vuelve por la maroma de la atalaya (entra al paso por el portillo alto) o por donde se vino. El segundo día se sale al oeste: la senda helada y luego el despeñadero (repisas, cornisa, viento) o la ermita (se trepa entre el muro y el pilar del campanario).
- Mismas frases que la 2.72 (voces por texto). Avisos nuevos solo con `E.note` (sin voz).
- `capbrigida.lua`: los puestos de tiro son dos y valen los tres días (`dirs` por día). Un solo punto de vuelta que se mueve (`L.cps`), como el Alcázar. Nombre de la sala arriba cuando no hay asedio. `L.indoor` cambia según la sala para que no nieve bajo techo.
- Suelos de losa (`slab`): la sala acaba 20 más abajo y el suelo son losas; así hay tramos de hielo y de roca en el mismo suelo. Repisas (`shelf`) y cornisa pintadas con la pieza `snowbridge`. Los macizos se pintan con la textura de roca y nieve en los filos a cielo abierto.
- Ojo con trepar entre dos muros: uno de los dos tiene que llegar hasta el suelo (la pared de la sala); el otro puede empezar 300 más arriba o ser un pilar colgado. Un hueco en mitad de un techo no sirve.
- Ojo con el autómata general (`prueba.lua`): si hay una palanca sin usar a menos de 700 a su izquierda, va a por ella antes de pelear. En los asedios el guion pelea por su cuenta.
- Tres fondos nuevos (336 créditos): `fondo_cuevahielo`, `fondo_ermita`, `fondo_polvorin`.
- Autómata: `RUTA=sogas|cueva`, 204 y 213 s, sin muertes. Los 17 capítulos y El laberinto terminan. Sin probar en aparato.

## 2.87: repaso de cómo se mueven enemigos y figuras

- `game.lua`: quien llega al tope de su terreno se planta (antes corría sin avanzar); la ronda se para en los extremos y a veces a medio camino (`strollStep`); ballesteros y marineros pasean su puesto si pisan suelo firme de más de 130 (`e.post`); el empujado mueve los pies (`e.shove`); con el rival encima no giran como veletas; durante `G.peek` nadie se queda congelado a medio paso.
- `escena.lua`: en `E.walk`, hasta 270 px/s la figura anda (`walk`) con la zancada de `G.stride`; más deprisa, corre. `art.lua`: las figuras que esperan de pie alternan gestos (`n.seed`).
- Atasco arreglado: la patada o el golpe fuerte junto a un hueco podía matar a un jefe `nokill` (Vogel, en el Alcázar) sin que el guion se enterase, y el capítulo no se podía acabar. Ni los `nokill` ni los Cordero se tiran ya por el borde.
- `./auditatodo.sh <carpeta> [capítulos…]` pasa la medición a todos a la vez. Lo que sigue saliendo: gente quieta porque apunta, habla o recarga; los carros del 6 y la barca del 11, que se mueven ellos; y el rebobinado.
- No se han tocado a propósito el corral, la cárcel ni Bracamonte; les llegan solo los arreglos comunes.
