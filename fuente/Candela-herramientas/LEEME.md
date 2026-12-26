# Candela: cómo está hecho

Ciudad abierta vista desde arriba en 3D para LÖVE 11.5. La 0.1 es una prueba de fluidez y manejo: conducir, tráfico y bajarse a pie. Sin policía ni misiones.

- `ciudad.lua`: calles, alturas, choques con edificios, semáforos y barrios. `coches.lua`: modelos (`M.MODELOS`, valores de manejo), tráfico, física y choques. `gente.lua`: peatones, trastos sueltos y el jugador a pie. `dibujo.lua`: sombreadores, cámara y dibujo. `sonido.lua`. `main.lua`: menús, controles y marcador.
- El tráfico y la gente se reciclan alrededor del jugador, siempre fuera de la vista.
- Si un edificio tapa al jugador se abre un agujero en él (`HUECO` en `dibujo.lua`).
- `datos/` es todo generado: `texturas.py` (atlas y suelos), `ciudad.py` (edificios, árboles, luz y plano, unos 10 s) y `modelos.py` (los coches de `carrocerias.py`) y `gente.py` (los doce personajes y las cosas de la calle, sacados de cuatro láminas). Hacen falta numpy, scipy, pillow, ffmpeg y bpy (Blender, solo para calcular la sombra suave de cada vértice).
- Orden para rehacerlo todo: `texturas.py`, `laminas.py <carpeta con las doce láminas>` (imágenes generadas con ElevenLabs, que no están en el repositorio; no se puede pasar dos veces seguidas sin repetir antes `texturas.py`), `luces.py` (lo que brilla de noche y las nubes), `ciudad.py`, `modelos.py`, `gente.py <carpeta con gente1.png, gente2.png, gente3.png y cosas.png>`. En las láminas de gente la camisa es verde y el pantalón azul: `mascara.png` guarda dónde va cada color.
- `carrocerias.py`: cada coche es una piel continua sobre la que se recortan ventanillas, faros y juntas. `color.a` y `mat` significan lo mismo que en `modelos.py`.
- `aire.lua`: la hora y sus colores (tabla `C`), cuánto dura cada tramo del día (`RITMO`) y las horas fijas de Ajustes. La hora sale de `Q.t`, que en red es el reloj de la anfitriona. La luz de las farolas va en el azul de `luz.png`; la de los faros, en el verde del lienzo de sombras; cada ventana lleva su turno de encendido sumado a `u` (`2·turno`).
- `red.lua`: dos consolas con `consola.red`. Cada coche y cada peatón lo calcula una sola consola (`rem` = lo lleva la otra; `o` = veces que ha cambiado de dueña, manda el mayor y en empate la anfitriona). Si la otra calla 1,2 s, se adopta todo.
- `sonidos.py <originales>` prepara `snd/`. Los originales de ElevenLabs no están en el repositorio.

## Pruebas (LÖVE + xvfb)

- `GZ=prueba sh probar.sh`: controles, subir y bajar, atropellos y pausa (dice «bien» o «MAL»).
- `GZ=ritmo`: diez minutos de tráfico, mide atascos y tiempo de cálculo.
- `GZ=fotos|accion|menus|caratula|modelos|gente`: capturas en `SAL` (por defecto /tmp). `RES=2048x1536`, `TACTIL=1`, `CAM=2`, `HORA=2|3|4` (mañana, atardecer, noche).
- `SAL=/tmp/r PERDIDA=.15 RETARDO=.05 sh probar_red.sh`: dos copias con una red de mentira durante un minuto. Alguna vez un paso no se puede probar (no hay coche lento cerca) y lo dice.
- Carátula: `RES=1024x1024 GZ=caratula`, luego `python3 caratula.py <k3.png>`. Lleva la versión de `version.lua`.

Empaquetar: `cd fuente/Candela && zip -9 -r -X ../../juegos/Candela.love . -x '.*'`
- Atlas: 2048×4096, celdas de 256 px (`CEL` en `texturas.py`); las filas 7 en adelante solo salen de las láminas. `luces.jpg` es su mitad. Quedan libres las filas 9 a 15.
- Hojas: los prototipos de árbol, palmera, maceta y buganvilla son una `Planta`; lo macizo va en `ciudad.bin` y las cartulinas recortadas en `hojas.bin` (trozo `h` de cada pieza en `plano.lua`), que se dibuja con la variante `HOJA` del sombreador: solo ella descarta puntos y se mece.
- Detalles del suelo: `calco(nombre, x, y, z, giro, ancho, color, alfa)` con los dibujos de `calcos.png`. El dibujo de la plaza es `medallon.png`.
- `reflejo.jpg`: la calle vista hacia arriba; se refleja en la chapa y los cristales de los coches.
- `Mu.dibuja` está al límite de 60 variables externas de LuaJIT: lo nuevo, en funciones locales aparte.

## 0.5: policía y encargos
- `policia.lua`: nivel de búsqueda (0 a 3) de cada jugador, calculado en su consola. Sube por atropellar (+1; a un guardia +2), quitarle el coche a alguien (1 si no te buscaban) y chocar fuerte con una patrulla (+1). Las patrullas (modelo 8, `c.poli`, mandos puestos aquí y física normal en `coches.lua`) van por las calles con un mapa de distancias al cruce del perseguido y de frente cuando te ven. A pie, se bajan guardias (`est = 'persigue'`, corren a 5,6 m/s; tú a 6,4). Te detienen si estás casi parado con una patrulla o un guardia encima 1,5 s: multa de 30 € por estrella. Te pierden si, después de haberte visto, ninguna te ve (a menos de 40 m sin nada en medio, o a menos de 22 m) durante 8, 10 o 12 s. En red la otra consola ve las patrullas como coches normales con sirena (bit 64).
- `misiones.lua`: cuatro encargos (taxi, reparto, contrarreloj, fuga) que empiezan al parar junto a quien saluda. Los puntos salen de una semilla que se manda a la otra consola (`mis`, `mpaso`, `mfin`): el encargo es de los dos, vale el punto que alcance cualquiera y cobran los dos. El reloj lo lleva quien empezó. Dinero y veces hechas en `partida.txt`. El dinero aún no sirve para nada más que pagar multas.
- Sirena y avisos de los encargos se generan con senos en `sonido.lua` (`S.inventa`).
- `GZ=poli sh probar.sh`: persecuciones, detención en coche y a pie en cinco sitios, esquinazo y los cuatro encargos. `probar_red.sh` comprueba además un encargo compartido y que la otra consola ve las patrullas.

## 0.6: taller y autobús

- **Taller** (`Mi.TALLERES`, tres esquinas; cuadro azul en el mapa y aro azul en la calle, solo sin encargo en marcha). Parar encima abre el menú `taller` (se construye en `taller()` de main.lua). «Reparar y pintar» 40 €: `M.pinta(c, ropa)` y, si ninguna patrulla te está viendo (`not P.contacto or P.perdido > 0`), `P.limpia()`. Mejoras de una vez, en `Mi.PRECIOS` y guardadas en partida.txt: zapatillas 150 € (`G.zapas`, correr 7,4 en vez de 6,4), abogado 250 € (multas a la mitad en `Mi.multa`), motor 400 € (`M.truco`: velocidad ×1,12 y aceleración ×1,18 del coche que lleves).
- El repintado viaja solo por la red: la cadena del coche ya lleva la pintura y `llegaCoche` llama a `M.pinta` si cambia.
- **Encargo «Autobús»** (`bus = true`, posición fija con `pos`): cinco paradas con el autobús del muelle (modelo 7), 160 €.
- Pruebas: `GZ=poli` (27 comprobaciones, con taller y autobús) y `probar_red.sh` (repintado visto por la invitada).

## 0.7: robos y atracos

- `golpes.lua`. **Carteras**: a pie, junto a un peatón (`Go.victima`), el botón de la puerta pasa a ser «Robar» (`J.puerta` → `Go.roba`): unos euros, el peatón salta y huye, una estrella (dos como mucho; robar a un guardia son dos de golpe). Si el peatón lo llevaba la otra consola, se adopta con `G.toma`.
- **Atracos**: tres locales (`Q.d.puertas`: súper, joyería, banco) con toldo y felpudo en la fachada sur. Entrar a pie lleva al interior, que está fuera del plano (x 443 a 457, generado por `interior()` en ciudad.py, manzanas con `dentro=true` que solo se dibujan con `Mu.interior`; `A.dentro` fija la luz). Para la ciudad el jugador sigue en la puerta (`Go.proxy`, `enCalle()` en main.lua), así la policía acude allí y no detiene dentro. Plantarse junto al mostrador `t` segundos da el botín y las estrellas del local (2, banco 3); el local cierra 4 minutos. Se sale por el felpudo.
- Cifras en `TIPO` de golpes.lua. Prueba: `GZ=golpes` (13 comprobaciones, fotos g1 a g8).

## 0.8: el centro de Madrid

- El plano es el centro de Madrid enderezado en cuadrícula (8 × 6 calles, 480 × 294 m; antes 6 × 5). `X`, `Y`, `TIPO` y `OCUPA` (manzanas que ocupan varios huecos) al principio de ciudad.py. Tipos nuevos de manzana: `parque` (el Retiro, con estanque y monumento), `jardin` (plaza de España, Botánico), `plazamayor`, `palacio` y `museo`; `plaza` es la Puerta del Sol, `mercado` el Rastro y `puerto` las cocheras de Atocha (ahí está el autobús, `D.bus`).
- Al sur ya no hay mar ni playa: paseo de Madrid Río, ribera de hierba, el Manzanares (el mismo sombreador del mar, con `costa`) y la otra orilla. `D.lim` son los límites del mundo; los interiores de los atracos están en x = lim − 20.
- `Q.zona` da el barrio y `Q.nombreCalle` la calle que se pisa (tablas `CH` y `CV` en ciudad.lua); sale bajo el minimapa.
- ciudad.bin pasa de 24 a 44 MB (527.000 triángulos); se dibuja por manzanas como antes. `ritmo`: 0,73 ms por imagen.
- Los monumentos son de cajas con textura de piedra: pendiente hacerlos de verdad (Cibeles, Puerta de Alcalá, Palacio, oso y madroño).

## 0.9: que parezca Madrid (muestra)

Pedro, tras la 0.8: «Yo no veo que se parezca. Madrid en nada». Cuatro láminas nuevas (720 créditos), originales en `imagenes-originales/madrid/`; las láminas se aplican desde una carpeta con todas (`python3 laminas.py <carpeta>`).

- `fachadas.png` (balcones de hierro, miradores, portales de granito, taberna) y `suelos3.png` (losas de granito, albero, baldosa de taco, adoquín): sustituyen a las de costa si están en la carpeta.
- `rotulos_m.png`: 16 rótulos sobre fondo magenta; `laminas.py` busca las tablas solas (primero la columna izquierda).
- `monumentos.png`: cuatro fachadas enteras (Casa de Correos, Palacio Real, Prado, Puerta de Alcalá). Van al atlas debajo de las celdas (filas 2560 a 4096, 384 de alto cada una) y se usan con la celda `m0`..`m3` y el estilo `monumento` de `anade(..., mon=k, h=alto)`.
- Tejados: celda nueva `pizarra` (centro y monumentos) y la teja se apaga y oscurece en `laminas.py`; las azoteas de baldosa pasan a gris. El sol del día es menos amarillo (`aire.lua`).
- Todos los árboles son plátanos, el autobús es azul (pintura 17) y el estanque es más oscuro.
- Sin hacer (pendiente del visto bueno de Pedro): Cibeles, oso y madroño, Metrópolis, bocas de Metro, taxis blancos con franja, Plaza Mayor con soportales, interiores.

## 0.10: Madrid sobre el plano real
Pedro, tras la 0.9: «Sigue sin parecerse […] podría ser cualquier sitio». La cuadrícula se tira: la ciudad sale ahora de datos reales.
- Datos: Overture Maps (S3 público `overturemaps-us-west-2`, versión 2026-12-16.0), bajados con `baja.py` (pyarrow, sin credenciales) a `/mnt/project-files/candela/madrid-plano/` (edificios, tramos de calle, parques, agua, lugares). openstreetmap.org no está permitido en el entorno.
- `madrid.py` (sustituye a `ciudad.py` como generador; reutiliza de él `Trozo` y los prototipos): zona de juego lon −3.7160..−3.6915, lat 40.4110..40.4215, 2076 × 1165 m a escala 1:1 (del Palacio Real a Cibeles, de Gran Vía a Tirso de Molina). 3.672 edificios con su planta real, 1.470 tramos (962 de sentido único, peatonales incluidas), árboles, farolas y aparcados. Saca `ciudad.bin`, `suelo_*.bin`, `luz.png`, `mapa.png` (R = distancia a sólidos, G = tipo de suelo), `minimapa.png` y `plano.lua` (nudos, tramos, sitios, zonas, puertas de los atracos). Tarda 1 min. `DAT=carpeta python3 madrid.py`.
- `ciudad.lua` es ahora un grafo: `Q.nudos`, `Q.tramos`, `Q.sale` (salidas para coches, sin callejones), `Q.anda` (todas), `Q.tramoDe(x, y, coches)`, `Q.punto`, `Q.carril`, `Q.cercanos`, `Q.semaforos`, y choques por `mapa.png`. Tráfico (`coches.lua`), peatones (`gente.lua`), policía y encargos van sobre ese grafo. Los sitios de encargos, talleres y bus están en `SITIOS` de madrid.py (lon/lat).
- Atracos: El Corte Inglés de Preciados (súper), una joyería junto a Sol y el Banco de España (banco). Los interiores siguen fuera del plano, al este.
- Cada edificio es una pieza con su caja, para que se abra el hueco cuando tapa al jugador; cámara alta más vertical (66° en coche).
- Red: límites de `dentroDe` según el plano, alcance 150 m, y tope de coches recibidos que cuenta los aparcados (había 900 y se rechazaba todo).
- Pruebas (25-12): prueba 15/15, poli 27/27, golpes 13/13, red sin fallos (dos copias), ritmo 0,2 ms y 2 % de coches parados. `probar.sh` corta a los `MAX` segundos (la pantalla de error de LÖVE no termina sola).
- Pendiente: plazas desnudas (sin estatuas ni fuentes pintadas), Retiro/Prado/Puerta de Alcalá/Atocha quedan fuera de esta primera zona, calles sin marcas viales, geometría pesada (1,35 M de triángulos, 113 MB sin comprimir; sin medir en iPhone SE), `ciudad.py` ya no se usa como generador.
- `datos/ciudad.bin` (113 MB) ya no va en `fuente/` porque GitHub no admite archivos de más de 100 MB: se saca con `unzip juegos/Candela.love datos/ciudad.bin -d fuente/Candela` o se regenera con madrid.py.

## 0.11: seis cámaras
Pedro: «Dame más opciones en ajustes de cámara, incluyendo la más parecida a GTA posible». `Mu.VISTAS` en dibujo.lua (gira, inclinación coche/pie, ancho coche/pie, altura de mira, adelanto): 1 Desde arriba, 2 Detrás (como antes, para no cambiar lo guardado), 3 Persecución (14°, pegada y a ras de calle), 4 Arriba y gira, 5 Cenital, 6 Inclinada. `Mu.gira` sustituye a `Mu.modo == 2`. Tecla C o pulsar la palanca derecha: pasa a la siguiente. `GZ=camaras` saca las seis.

## 0.12: fachadas, comercios y mobiliario de Madrid
Pedro: «El trazado es claramente el de Madrid. […] le fallan las fachadas y el comercio […] tipos de edificio por barrios, así como el mobiliario urbano», más Metro, placas de calle, relieve en fachadas y bordes «cortados por obras». 10 láminas (1.800 créditos) en `/mnt/project-files/candela/imagenes-originales/madrid2/` (con `prompts.txt`).
- `madrid_tex.py`: ocho alzados de fachada de 4 vanos (austrias, castizo, salmon, burgues, crema, granvia, banco, bloque) cortados en filas (última planta con cornisa, medias, principal, bajo) y vanos, a `datos/fachadas.jpg` (120 celdas de 256 px). El juego junta `atlas.png` y `fachadas.jpg` en un atlas de 4096 × 4096 al cargar (dibujo.lua). Los límites de cada fila están a mano en `EST`. También mete las dos láminas de mobiliario en `hojas.png` (ahora 2048 × 2048; hojas arriba a la izquierda) y escribe `madrid_tex.json`. Orden: `python3 madrid_tex.py && python3 madrid.py`.
- madrid.py: `estilo(e)` elige el tipo por barrio (piedra a 30 m de Gran Vía y Alcalá, bancos en el Prado y edificios oficiales, Austrias al suroeste, etc.); un portal por casa; cornisa que vuela 45 cm y balcones con vuelo (se repite delante el trozo de celda con la barandilla); tejado de pizarra en granvia/banco y plano en bloque.
- `cartulina(nombre, x, y, ángulo)`: mueble pintado como una o dos cartulinas, en la malla de hojas. Farola fernandina en calles de menos de 13 m y en plazas; papeleras, bancos, buzones, parquímetros, fuentes, bolardos, contenedores, BiciMAD, columnas, quioscos, marquesinas, señales. `RADIO` dice cuáles chocan.
- Bocas de Metro en 12 sitios reales (`METRO`, también en `plano.metro`), placas de calle (`letreros.png` + `letreros.bin`, 1.024 placas con 300 nombres, hechas con PIL) en la fachada más cercana a cada extremo de tramo.
- Calzada: rayas blancas, carriles en avenidas, línea de detención y paso de cebra en los cruces con semáforo, bordillo de granito, acera con baldosa más pequeña.
- Borde del plano: una fila de vallas amarillas y, en las calzadas, barreras, conos, señal de obras y maquinaria.
- Pesa más: 1,58 M de triángulos (ciudad.bin 133 MB sin comprimir). Sin medir en aparatos.
- Pruebas (25-12): prueba 15/15, poli 27/27, golpes 13/13, ritmo 0,18 ms; red 46 bien y 1 fallo que va y viene («la invitada ve las patrullas», depende de dónde salgan). `GZ=madrid` y `GZ=camaras` sacan fotos.
- Pedido por Pedro para después: edificios y estatuas icónicas (puede usarse Blender) y Plaza Mayor recorrible por dentro.

## 0.13: Plaza Mayor por dentro, monumentos y estatuas
Pedro: «añade edificios y estatuas icónicas. La Plaza Mayor también debería poderse recorrer por dentro. Usa Blender si es necesario». No hizo falta Blender: 15 láminas con fondo transparente (2.700 créditos) en `/mnt/project-files/candela/imagenes-originales/madrid3/`.
- `iconos_tex.py`: recorta cada alzado por su alfa, los empaqueta en `datos/iconos.png` (4096 × 2048) y escribe `iconos.json` (u0, v0, u1, v1, ancho/alto). La lámina de estatuas es de 4 × 4 (`EST`). A la fachada de la Plaza Mayor le abre lo oscuro de entre los pilares.
- `madrid_iconos.py` (lo ejecuta madrid.py tras las bocas de Metro): `icono(nombre, centro, hacia, ancho, alto)` pone una lámina de pie y `estatua(...)` dos en cruz; van en `iconos.bin`, que dibujo.lua pinta con el sombreador de las hojas (sin viento).
- Plaza Mayor: los pasos que el plano marca como túnel (`pasos`) se abren en las casas (`CORTE`) y se añaden a la red de peatones; las casas del anillo (`anillo`) pasan a tres plantas con tejado de pizarra y su choque se retira 3,4 m (`gs`) para que se ande bajo el soportal; fachada pintada por vanos a lo largo de `PMI`, sin planta baja donde hay arco; galería con techo y tiendas; Casa de la Panadería, chapiteles de la Carnicería, Felipe III y cuatro farolas.
- `MONU`: edificio del plano → (lámina, lados N/S/E/O o «?» para iglesias, altura de la lámina, plantas del cuerpo, estilo del resto de fachadas). La lámina va en el lado del rectángulo envolvente que mira a ese rumbo.
- Estatuas en su sitio por longitud y latitud (`sitio()` busca hueco libre); Cibeles, Neptuno y Apolo, sobre su fuente del plano.
- Cámara 7 «A ras de calle» (`Mu.VISTAS[7]`): es con la que se ven las torres; las demás miran demasiado al suelo.
- Arreglo: en la 0.12 la línea del césped quedó dentro de un comentario y los parques salían azules.
- `GZ=iconos CAM=7 sh probar.sh` saca fotos de cada sitio. Pruebas (25-12): prueba 15/15, poli 27/27, golpes 13/13, red 48 bien y ningún fallo. Con la máquina cargada alguna comprobación de tiempos falla y al repetir pasa.
- Limitaciones: las láminas son planas (desde arriba se ven de canto), no se abren cuando tapan al jugador y de noche no encienden ventanas.

## 0.14: Policía Nacional, taxis de Madrid, EMT, postales

- **Vehículos** (`carrocerias.py`, `coches.lua`): patrulla azul marino con POLICÍA en blanco en los costados (letras cortadas en la malla con `pinta`, una caja por trazo), franja blanca en el capó y puente de dos luces azules; los destellos de `main.lua` son los dos azules. Taxi blanco con franja roja en diagonal en las puertas de delante, piloto blanco y luz verde. Autobús azul con el techo blanco (P2 por encima de z 2,36). `ropa`: taxi 132, autobús 171, patrulla 141.
- **Agente**: `policia_nacional.py` retoca `datos/gente.jpg` en su sitio (uniforme azul marino y POLICÍA en la espalda). Hay que pasarlo una vez después de `gente.py`.
- **Monumentos de noche**: uniforme `brillo` en el sombreador HOJA (0,55 para `iconos`, 0 para lo demás).
- **Monumentos por todas sus caras**: `MONU` lleva los cuatro lados en los edificios exentos.
- **Postales de Madrid** (`misiones.lua`): `plano.lua` trae `postales` (34 sitios, `madrid_iconos.py`); a menos de 13 m se cobra 100 € (2.100 la última). Se guardan en `partida.txt` (`postales=0101…`), cada consola las suyas. Puntos crema en el minimapa y aro con el nombre a menos de 80 m.
- Pruebas: `prueba` 15/15, `golpes` sin fallos. `poli` falla a veces en «esquinazo» (la patrulla detiene antes del salto de la prueba) y en red «la invitada ve las patrullas con sirena» falla si a los 4 s las patrullas siguen a más de la distancia de envío (salen a 55-210 m): son carreras de la prueba, no del juego.

## 0.15: muchos más locales y robar más a mano

- `madrid.py` (`mas_locales`): 31 puertas más repartidas en una rejilla de 8 × 4 (fachadas que miran al sur, con acera libre), que comparten los tres interiores. `puertas` lleva ahora clase y nombre (inventados): bar, tienda, farmacia, estanco, joyería y sucursal. Botín, segundos y estrellas por clase en `CLASE` (`golpes.lua`); un solo dependiente por interior.
- Robar: tecla R o X (X en el mando) y botón táctil propio, porque junto a un coche aparcado «puerta» es subir y el robo quedaba tapado. Aro y «Robar» sobre la persona a tiro; aviso al ir a pie.
- Pruebas: `golpes` entra y sale de los 31 locales nuevos; `prueba` 15/15; red 49 bien.

## 0.16: mapa, dinero, movimiento a pie, interiores pintados

- **Mapa** (`main.lua`, `pintaMapa`, pantalla `mapa`): tecla M o Tab, Atrás en el mando, tocar el minimapa o «Mapa y encargos» en la pausa. Dibuja `minimapa.png` entero con encargos, locales, pisos, Metro, talleres y postales, y a la derecha lo hecho y lo pendiente. Tocar (o izquierda/derecha) pone `J.marca`: punto morado en el minimapa, en su borde si cae fuera, y aro en el suelo; se quita al llegar.
- **Dinero** (`misiones.lua`): `pisos` de `plano.lua` (8 portales de toldo verde, `pon_pisos` en `madrid.py`), precios en `PRECIO`; cada piso da el 2 % cada 120 s y «Volver a casa» en la pausa. Metro: en una boca, a pie y sin estrellas, menú con las demás bocas a 2 €. Se guardan en `partida.txt` (`pisos=0100…`).
- **A pie** (`gente.lua`, `jugador`): palanca a medias 2,2 m/s, a fondo 4,8, con Correr 6,9 (8 con zapatillas); arranca con peso y clava en la media vuelta. El cuerpo se inclina al correr (sombreador, `pose.z`).
- **Interiores**: `sala()` en `madrid.py` (8 salas, una por clase) y `madrid_dentro.py` (pared del fondo en `dentro.jpg`/`dentro.bin`, muebles como láminas en el hueco de abajo de `iconos.png`). `dentro_tex.py` monta las texturas: pasarlo después de `iconos_tex.py`. Dentro la cámara es `DENTRO_V` (`dibujo.lua`). Originales en `imagenes-originales/dentro` (775 créditos).
- **Patrulla**: rótulo lateral mayor, POLICÍA en el capó (se lee desde arriba) y bandera. Robar es R (X era correr).
- Pruebas: `GZ=mapa` (mapa, Metro, piso), `golpes` saca una foto de cada sala. `poli` sigue fallando a ratos en «esquinazo» (carrera de la prueba).

## 0.17

- El mapa se ajusta al ancho de la pantalla (`MAPA.w = W - 382`): en el iPad (4:3, W = 1000) la lista se montaba sobre el mapa. Probar con `RES=1366x1024 GZ=mapa`.

## 0.18: animación con esqueleto

Pedro: el movimiento era «malísimo, con los brazos que se salen del cuerpo». Hasta la 0.17 las personas eran piezas rígidas (cuerpo, dos antebrazos, dos piernas) giradas en el sombreador. Ahora llevan esqueleto y animaciones grabadas.

- Animaciones: «Universal Animation Library» de Quaternius (CC0), subida por Pedro; copia en `/mnt/project-files/candela/animaciones/` (también su «Universal Base Characters», bajado de iCloud y aún sin usar: son cuerpos base sin ropa de calle).
- `esqueleto.py` lee el glb, reduce el maniquí a 23 huesos (los dedos van con la mano) y guarda cada imagen de cada animación (30 por segundo) como matrices de piel ya listas: `datos/anim.bin` (682 poses × 23 huesos × 3 filas) y `anim.lua` (índice: primera imagen, cuántas, bucle, velocidad a la que avanza). Pose de partida: la T del maniquí con los brazos bajados, que es como están pintados nuestros muñecos. La pose quieta va a medias con la de partida (el maniquí espera con las piernas muy abiertas). «manos» = codos pegados y antebrazos arriba (las mangas del muñeco no dan para levantar el brazo entero).
- `piel.py` da a cada vértice de los doce muñecos hasta cuatro huesos y pesos, por cercanía a los huesos escalados a su talla. Lee los modelos rígidos de `/mnt/project-files/candela/modelos-rigidos/` (lo que saca `gente.py`): **después de gente.py hay que copiar ahí los m_*.bin y pasar piel.py**. Los huesos van en `Mat` y los pesos en `VertexColor`, que la ropa no usaba: mismo formato de vértice.
- Juego: `huesos.lua` elige animación por velocidad (quieto, anda < 2,7 m/s, trota < 5,9, corre), acompasa el ritmo a la velocidad real, mezcla 0,18 s al cambiar y mezcla los brazos de «manos» según `p.brazos`. `dibujo.lua`: variante `PIEL` del sombreador (`hueso[69]`, `talla`), también para la sombra (`sSP`). La animación avanza al dibujar, una vez por imagen, así que vale igual para la otra consola en red.
- Pendiente: caídas y golpes siguen siendo el cuerpo entero inclinado (la librería trae Death, Hit, Punch, Interact, sentado, baile…, ya convertidos en anim.bin y sin usar). Pruebas: `GZ=piel` (los doce en cada animación) y `GZ=cine` (tira del héroe).

## 0.19: el paso va con la velocidad

Pedro sobre la 0.18: «sale como corriendo lento en lugar de andando, y luego no corre bien tampoco». Causa: se elegía UNA animación por tramos de velocidad y se estiraba; las grabadas avanzan a 0,97 (andar), 5,1 (trote) y 8,25 m/s (carrera), así que entre 2,7 y 5 m/s salía un trote a cámara lenta y andar a 2,2 iba al doble de ritmo.
- `huesos.lua`: andar, trotar y correr son una sola marcha. Hasta 1,7 m/s se anda (ritmo entre 0,55 y 1,75); de ahí al trote y del trote a la carrera se mezclan las dos animaciones vecinas a la misma altura del paso (desfases 0,04 y 0,15) y el ciclo dura lo que pide la zancada mezclada, para que el pie no patine. Parado ↔ marcha se mezcla en 0,22 s. El protagonista además mezcla entre imágenes (30 por segundo se notaba a 120 fps).
- A pie, la palanca a medias anda a 1,6 m/s (antes 2,2) y a fondo trota a 5 (antes 4,8); Correr sigue en 6,9.

## 0.20: por defecto se anda

Pedro sobre la 0.19: «no ha cambiado el movimiento». Lo que veía (interpretación de Claude, pendiente de que lo confirme): con la palanca a fondo el protagonista trotaba a 5 m/s, y eso es «correr lento en vez de andar»; y Correr (6,9) caía a medias entre trote y carrera.
- A pie: palanca a medias 1,3 m/s, a fondo 1,85 (andar); Correr 6,4 (trote vivo); con zapatillas 8,2 (carrera). Guardias 5,3 (antes 5,6), gente que huye 5,0.
- `huesos.lua`: las velocidades de continuo caen en una animación pura (andar ≤ 1,8; trote entre su velocidad y 1,2 veces; carrera desde 0,92 de la suya); las mezclas solo se cruzan al arrancar y frenar.
- `GZ=cine` saca 100 fotos seguidas (30 por segundo) para montar un GIF y ver el ritmo.

## 0.21: personas nuevas sobre cuerpos base

Pedro sobre la 0.20: «la postura es rara, como echados hacia delante», la carrera «torpona y a zancadas grandes», y propuso probar los cuerpos que subió por iCloud. Probado: con el cuerpo base la misma animación se ve bien; a nuestros muñecos cabezones y de pierna corta no les iba. Se cambian TODOS.
- `cuerpos.py` (sustituye a piel.py, a la parte de personas de gente.py y a policia_nacional.py; **no volver a pasar gente.py sin guardar antes gente.jpg/mascara.png y los m_<persona>**: los pisa): cuerpos de hombre y mujer de «Universal Base Characters» (Quaternius, CC0) con sus propios huesos y pesos, peinados del pack pegados a la cabeza, y la ropa PINTADA sobre la textura según dónde cae cada punto en la pose en T (camiseta/manga larga/tirantes/vestido, pantalón o corto, zapatillas, traje con corbata, camarero, policía de azul marino con POLICÍA en la espalda). Atlas `gente.jpg` 4096×2048 con un hueco de 640 por tipo; `mascara.png` r camiseta, g pantalón, a pelo (los colores los sigue poniendo cada persona).
- Animaciones por cuerpo (`anim_h.bin`, `anim_m.bin`): las ROTACIONES de la librería sobre los huesos propios de cada cuerpo (solo la pelvis se traslada), con la inversa de su piel ya dentro: el juego no multiplica nada. Parado se endereza un 80 % hacia la postura recta (el maniquí espera agachado y abierto de piernas) y al andar el tronco un 45 %.
- Mallas con índices de 16 bits (`m_<tipo>.idx`): 9.000 a 12.000 vértices y 15.000 a 18.000 triángulos por persona (antes 5.400 triángulos). Si en el iPhone va lento, lo primero es aligerar estas mallas o quitarles la sombra lejos.
- Los muñecos de antes (0.20) están en `/mnt/project-files/candela/modelos-rigidos/` y `gente-0.20/`.

## 0.22: vuelven los muñecos pintados

Pedro sobre la 0.21: «Están fatal, vuelve a poner los que hiciste tú». `fuente/Candela` vuelve a ser la de la 0.20 (los doce muñecos pintados con esqueleto por cercanía, `piel.py`, `anim.bin`). `cuerpos.py` se queda en herramientas, descartado: NO pasarlo (pisa gente.jpg, mascara.png y los m_<persona>.bin). El apartado 0.21 de este archivo describe algo que ya no está en el juego.

## 0.23: fuera el esqueleto de internet

Pedro (25-12, 23:42): «Quiero realmente los personajes que hiciste tú enteros, con tu esqueleto, no el que bajamos de internet». `fuente/Candela` vuelve a ser la de la 0.17: muñecos pintados de piezas rígidas movidas en el sombreador (`MUEVE` en dibujo.lua) y las velocidades a pie de entonces. Los apartados 0.18 a 0.22 describen cosas que YA NO están en el juego; `esqueleto.py`, `piel.py` y `cuerpos.py` quedan en herramientas sin usar (no pasarlos: pisan los m_<persona>.bin).

## 0.24: los brazos ya no se salen

Sobre el sistema propio (piezas rígidas en `MUEVE`, dibujo.lua). La causa de «los brazos se salen del cuerpo»: la pieza suelta es solo el ANTEBRAZO (el brazo va fundido al cuerpo) y se giraba desde el hombro (z 1,42), así que al levantarlo se separaba; además la inclinación al correr partía la pieza por z 0,9.
- Ahora el antebrazo solo dobla por el CODO (`pose2` = alto y separación del codo de cada muñeco, tabla `CODO`), y va entero con el cuerpo cuando este se inclina. Manos arriba (`pose.w`): codos pegados, antebrazos levantados (2,8 rad) y algo abiertos.
- Al correr, la zancada es más corta (antes se abría de piernas casi 50° por lado).
- Pruebas: `GZ=piel` (los doce en cada gesto, de frente y de lado) y `GZ=cine` (100 fotos seguidas del protagonista para montar un GIF).

## 0.25: terrazas, bancos, placas y comercios como en Madrid

Pedro (26-12): sillas y bancos «en medio de las aceras al tuntún», las sillas «fijadas al suelo», bancos «claramente 2D», placas que «se salen de la fachada y no son las de Madrid», el Capitol «corta la Gran Vía» y «más variedad de bajos comerciales y portales en función de las calles».
- **Terrazas**: ya no son cartulinas. Velador y silla de aluminio con volumen (`terraza.py` -> `m_velador.bin`, `m_silla.bin`), como «cosas sueltas» (`cosas={}` de plano.lua, que Madrid tenía vacío). Solo delante de los vanos que son bar, taberna, bodega, churrería, café, bocadillos o heladería (`TERR`), pegadas a la fachada y si la acera da 4 m (`terr_c` en madrid.py), y delante de los soportales de la Plaza Mayor. Las sillas se apartan al pasar a pie (gente.lua, `o.t == 'silla'`) y un coche lo manda todo por los aires. Cada consola mueve las suyas (no van por red, como las demás cosas).
- **Bancos**: `banco()` en madrid.py: respaldo, asiento, patas y costados (cinco caras con el dibujo del banco, por las dos caras). En las calles van a 1 m del bordillo, de espaldas a la calzada y solo en aceras anchas; en las peatonales, en la fila de las farolas mirando al paseo. El resto del mobiliario va a 0,7 m del bordillo. Sin bancos alrededor del punto de salida (el coche de la prueba chocaba).
- **Placas**: chapa azul con filete, escudo (lámina `escudo.png`, máscara `escudo_madrid.png`) y letras blancas en Barlow Condensed (OFL, de npm @fontsource; licencia al lado). «CALLE DE» pequeño y el nombre grande (`parte()`). De 0,84 × 0,53 m, sobre el machón entre dos vanos (`en_pared`), a 4,62 m entre dos balcones o a 3,58 bajo el balcón corrido. Celdas de 170 × 108 en letreros.png; los rótulos del Metro usan la franja de arriba de su celda.
- **Capitol**: la planta es una cuña con la proa hacia Callao (este). La lámina se dobla en tres (lado norte, proa, lado sur) pegada a las fachadas de verdad; antes iban cuatro láminas en los lados del rectángulo envolvente y una cruzaba la Gran Vía.
- **Bajos y portales**: 32 celdas nuevas (láminas `bajos_castizos.png` y `bajos_comerciales.png`, 4 × 4 escaparates cada una; madrid_tex.py las mete en la fila libre de fachadas.jpg y en atlas.png desde y = 3328, `fquad` con k >= 128). `comercios(e)` reparte según la calle: Gran Vía y Alcalá (moda, cine, hotel, teatro...), alrededores de Sol (zapaterías, recuerdos...), Austrias, La Latina y Letras (tabernas, bodegas, ultramarinos...) y el resto de barrios (fruterías, cierres con pintadas...). Los escaparates con letras se pintan con la u al revés: visto desde la calle el vano va de derecha a izquierda.
- Láminas: 458 créditos (180 + 180 + 98), en imagenes-originales/madrid3. Prueba nueva: `GZ=calles PUNTOS="x,y,cámara,rumbo;..."` (cámara + 10: se coloca en la calle más cercana mirando a lo largo).
