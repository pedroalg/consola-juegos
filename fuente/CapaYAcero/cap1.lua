-- Capítulo 1: Los tejados de Madrid. Guion, disparadores y sucesos sobre el nivel1 (ver escena.lua).
-- Solo datos y pequeñas funciones: lo que se dice, dónde y cuándo.
local S = require 'sfx'
local C = {}
local abs, min, max, sin, cos, floor = math.abs, math.min, math.max, math.sin, math.cos, math.floor

local M, CE, U, I, B = 'MONTIEL', 'CERRILLO', 'LA URRACA', 'IBARRA', 'BRACAMONTE'
local function off(who, txt) return {who=who, txt=txt, off=true} end
local function say(who, txt) return {who=who, txt=txt} end
local function note(txt) return {txt=txt} end

---------------------------------------------------------------- nombres escondidos
C.names = {
  {id='c1_cuellar', x=3130, y=-6, name='Antón de Cuéllar', role='Atambor. Quince años.',
   txt='Tocaba a retirada mejor que nadie, porque era el toque que más le gustaba. Su madre vende castañas en la Puerta de Guadalajara y todavía pregunta por la paga.'},
  {id='c1_machuca', x=11005, y=-575, name='Pero Machuca', role='Cocinero, que no sabía cocinar.',
   txt='Quemaba hasta el agua. Nadie se quejó dos veces: repartía lo suyo cuando faltaba, y faltaba siempre.'},
  {id='c1_arteta', x=17480, y=-690, name='Martín Arteta', role='Piquero. Hermano de otro Arteta.',
   txt='Se alistó para vigilar a Juan, el pequeño. Juan se alistó para que Martín no fuera solo. Están los dos en la lista.'},
  {id='c1_leal', x=21940, y=14, name='Gaspar Leal', role='Mosquetero, que cantaba mal.',
   txt='Cantaba en las guardias para no dormirse, y no dejaba dormir a nadie. La última noche no cantó. Lo echamos de menos todos.'},
}

---------------------------------------------------------------- escenas
local function nightfall(G, E)
  -- tras la campana: de noche, en el tejado vecino, con la ronda detrás
  local p = G.p
  G.night = true
  p.x = 11352 - p.w/2; p.y = -380 - p.h; p.vx, p.vy = 0, 0; p.ground = true; p.face = 1
  p.hp = p.maxhp; G.rewN = G.rewMax; G.hist = {}
  for i, c in ipairs(G.L.checkpoints) do if c.x == 11390 then G.cp = max(G.cp, i) end end
  G.snapCamera()
  if C.ibarra then C.ibarra.state = 'dead' end
  E.flag('La villa está despierta', 3)
end

C.scenes = {
  intro = {
    {img='caida'}, {wait=1.4},
    off(CE, 'Aquí consta que os matasteis.'),
    off(M, 'Eso es más adelante. Y no fue así.'),
    off(CE, 'Está escrito.'),
    off(M, 'Pues tachad.'),
    {ink=true},
    {img='celda'}, {title='Madrid, 21 de diciembre de 1628', sub='Cárcel de Corte'},
    say(CE, 'Nombre.'),
    say(M, 'Lázaro Montiel.'),
    say(CE, 'Lázaro Montiel, capitán. Muerto en noviembre de 1625.'),
    say(M, 'Ya. No me sentó bien.'),
    note('El escribano se detiene. Lee la línea otra vez. Algo le cambia en la cara.'),
    say(CE, 'Un muerto no puede declarar.'),
    say(M, '¿Y puede estar preso?'),
    say(CE, 'Eso no está previsto.'),
    say(M, 'Pues escribid despacio, a ver si se dan cuenta.'),
    say(CE, 'Empezad por el principio.'),
    say(M, 'Jueves Santo. Al caer el sol. Yo estaba en un tejado, cometiendo un pecado mortal.'),
    say(CE, '¿Cuál?'),
    {img=false}, {title='Ocho meses antes', sub='Jueves Santo, 20 de abril de 1628. Tejados de San Nicolás'},
    note('No suena una sola campana: solo el traqueteo de las matracas. Abajo, en la calle Mayor, avanza una procesión, y todo Madrid mira hacia allí.'),
    off(M, 'Carne. En Jueves Santo.'),
    off(CE, '¿De cerdo?'),
    off(M, 'Para que no hubiera dudas.'),
    {paper={'Un hombre os esperará en el campanario de San Salvador cuando se ponga el sol.', 'Lleva un libro. Traédmelo.', 'Encenderá un farol tres veces.', 'Cincuenta ducados.', foot='Nadie.'}},
    note('A lo lejos, en la torre, un farol se enciende y se apaga. Una. Dos. La tercera no llega: una sombra tapa la luz.'),
    say(M, 'Vaya.'),
    off(CE, '¿Qué hicisteis?'),
    off(M, 'Llegar tarde. Es mi especialidad.'),
    {fn=function(G, E) E.flag('Llega al campanario', 4) end},
  },

  corchete1 = {
    note('Un corchete, sentado en el caballete, come un huevo duro a escondidas. Es Jueves Santo para todos.'),
    say('CORCHETE', '¡Alto a la ronda!'),
    say(M, 'Se os ha caído cáscara.'),
    say('CORCHETE', '¿Qué hace vuestra merced en un tejado?'),
    say(M, 'Penitencia. ¿Y vos?'),
    say('CORCHETE', 'Me mandan parar a un hombre con antifaz.'),
    say(M, 'Pues qué mala suerte habéis tenido.'),
  },

  urraca1 = {
    note('En el tejado ya hay alguien. Una muchacha sentada en el borde cuenta monedas.'),
    say(U, 'Este está ocupado.'),
    say(M, 'Solo voy hasta arriba.'),
    say(U, 'Eso dicen todos. ¿Vos sois el de los cincuenta ducados?'),
    say(M, '¿Quién os ha dicho eso?'),
    say(U, 'Vuestra carta. Buena letra. Mala firma.'),
    note('Montiel se palpa el guante. Vacío.'),
    say(M, 'Devolvedme eso.'),
    say(U, 'La carta, sí. La bolsa, os la guardo. Hay mucho ladrón.'),
    {fn=function(G, E) C.urraca.hidden = true; S.play('rope', 0.6) end},
    note('Se deja caer hacia atrás, agarrada a una soga, y desaparece.'),
    say(M, '...Bien hecho.'),
  },

  contador = {
    note('Arriba, un hombre sentado contra el muro se aprieta el vientre con las dos manos. A su lado, un farol volcado.'),
    say(I, '¿Os manda Nadie?'),
    say(M, 'Eso pone en la carta.'),
    say(I, 'Lleváis retraso.'),
    say(M, 'Me entretuvieron. Dejadme ver eso.'),
    say(I, 'No lo miréis mucho. Yo ya lo he mirado.'),
    note('Le da un libro pequeño, negro, atado con bramante.'),
    say(I, 'Son mil ciento cuarenta y tres.'),
    say(M, '¿Mil ciento cuarenta y tres qué?'),
    say(I, 'Muertos. Cobran el día uno. Son muy puntuales.'),
    note('Montiel se queda quieto. Por primera vez no tiene una frase.'),
    say(I, 'Encontré a mi vecino. Andrés Polo, zapatero. Lo enterré yo, llevé la caja por delante. Y aquí está, alabardero en Milán, tres escudos al mes.'),
    say(I, '¿Sabéis lo que hice?'),
    say(M, 'Callar.'),
    say(I, 'Cuatro años. Se calla muy bien con un sueldo. Decidle a mi mujer...'),
    say(M, '¿Qué le digo?'),
    say(I, 'Que no era por otra.'),
    {fn=function(G, E) if C.ibarra then C.ibarra.state = 'dead' end end},
    note('Muere. Abajo, voces, botas en la escalera.'),
    say('VOZ DE BRACAMONTE', '¡Cercad la iglesia! ¡Nadie sube, nadie baja! ¡Bracamonte lo manda!'),
    say(M, 'Nadie ya ha subido.'),
    note('Dos docenas de corchetes rodean la torre. No hay salida. Queda la campana, atada desde la mañana: en Jueves Santo no se toca. Tocarla es sacrilegio, y toda la villa mirará.'),
    {prompt='Tira de la soga', n=3, each=function(G, E, n)
      if n < 3 then S.play('rope', 0.7, 0.8); G.shake = 6
      else S.play('bell', 1); G.shake = 16; G.flash = 0.7 end
    end},
    note('Una sola campanada cruza Madrid. La procesión se para. Las matracas callan. Cien mil caras miran hacia arriba, y también los corchetes.'),
    note('Un virote corta la soga. Montiel pierde pie y cae por la ventana, de espaldas.'),
    {img='caida'}, {wait=1.2},
    off(CE, 'Aquí consta que os matasteis.'),
    {prompt='Tacha', need='rew'},
    {ink=true},
    {img=false, fn=nightfall},
    off(M, 'Me solté antes. Quería ver si estabais atento.'),
  },

  vecinos2 = {
    note('En los corredores aplauden. Montiel se quita el sombrero.'),
    say('VIEJA DEL CANDIL', '¿Sois el que ha tocado la campana?'),
    say(M, 'No, señora.'),
    say('VIEJA DEL CANDIL', 'Lástima. Llevaba yo todo el día echándola de menos.'),
  },

  tregua = {
    note('En el andamio está la Urraca, tumbada boca arriba.'),
    say(U, 'Lo de la campana ha sido feo.'),
    say(M, 'Funcionó.'),
    say(U, 'Mi madre decía que si suena en Jueves Santo es que alguien muerto pide paso.'),
    say(M, 'Vuestra madre sabía cosas.'),
    say(U, '¿El gordo de la torre?'),
    note('Montiel no contesta. Ella deja de sonreír.'),
    say(U, 'Lo vi pasar esta tarde. Resbalaba en todas las tejas. Me reí. Le robaron las monedas antes que yo.'),
    say(M, 'Se le caían.'),
    say(U, 'Entonces no se las robaba nadie. Las estaba dejando. Para que lo encontrarais.'),
    note('Silencio. Los dos miran el rastro de doblones, hacia atrás.'),
    say(U, 'En San Felipe hay una puerta que no cierra. No se lo digáis a nadie.'),
    say(M, 'Precisamente trabajo para él.'),
  },

  mujer = {
    note('Abajo, la procesión ha vuelto a andar. Entre la gente, una mujer con manto es la única que no mira al Cristo. Mira al tejado.'),
    note('Levanta una mano enguantada, con tres dedos. Los baja uno a uno y se pierde entre los hachones.'),
    say(M, 'Así que Nadie lleva guantes.'),
  },

  desvan = {
    note('Un almacén de cofradía: sayones de madera a tamaño natural, con espadas de palo, en fila.'),
    say(M, 'Buenas noches, caballeros.'),
    note('Nadie contesta. Una figura traga saliva.'),
    say(M, 'Tú no. Tú estás muy bien tallado.'),
    say('FIGURA', '¿Se me nota?'),
    say(M, 'Los de cedro no sudan.'),
  },

  bracamonte = {
    note('El alguacil espera de perfil, con la mano en la cadera, para que le dé bien la luz. Ha trazado con tiza un círculo en el suelo.'),
    say(B, 'Cuatrocientos pasos desde San Salvador. Bracamonte los ha contado. Os esperaba hace media hora.'),
    say(M, 'Había procesión.'),
    say(B, 'Hernán Bracamonte, alguacil de Casa y Corte. Entregad el libro y la espada. Por ese orden.'),
    say(M, '¿Qué libro?'),
    say(B, 'El que os hace andar torcido del lado izquierdo.'),
    say(M, 'Han matado al hombre que lo traía.'),
    say(B, 'Un ladrón.'),
    say(M, 'Un contador.'),
    say(B, 'A Bracamonte le han dicho un ladrón.'),
    say(M, '¿Y quién ha mandado tirar?'),
    note('Bracamonte mira a sus corchetes. Ninguno le sostiene la mirada. Él tampoco lo sabe. Decide no saberlo.'),
    say(B, 'Entrad en el círculo, señor mío. La destreza es una ciencia. Si os movéis bien, duraréis.'),
    say(M, '¿Y si me muevo mal?'),
    say(B, 'Entonces seréis un ejemplo.'),
  },

  desenlace = {
    note('La espada cara sale volando y se clava, temblando, en la puerta. Bracamonte queda de rodillas. Se le ha caído el bigote de un lado: parte era postizo.'),
    say(B, 'Hacedlo. Bracamonte no pide.'),
    say(M, 'Contestadme y nos vamos los dos a cenar. ¿Quién os mandó aquí?'),
    say(B, 'Una orden sellada. Sin nombre. Las sin nombre son las que más corren.'),
    say(M, '¿Y vos corréis con ellas?'),
    say(B, 'Debo el cargo. Debo la espada. Debo hasta la pluma.'),
    note('Montiel baja el acero. Recoge del suelo la pluma roja, la sopla y se la devuelve.'),
    say(M, 'Pues que no se os moje.'),
    say(B, '¿Quién sois?'),
    say(M, 'El capitán Lázaro Montiel.'),
    say(B, 'Lázaro Montiel está muerto.'),
    say(M, 'Me lo dicen todos los jueves.'),
    note('Bracamonte, solo en su círculo borrado, mira la tiza. Luego mira hacia San Salvador.'),
    say(B, 'Un contador...'),
  },

  final = {
    {img='sacristia'}, {title='Sacristía de San Felipe'},
    note('Montiel echa el cerrojo, que efectivamente no cierra. Pone una silla. La Urraca está sentada en la cajonera, comiendo obleas sin consagrar.'),
    say(U, 'No habéis mirado arriba.'),
    say(M, 'Estoy mayor para mirar arriba.'),
    say(U, '¿Qué es?'),
    say(M, 'Un libro de cuentas.'),
    say(U, '¿Y por eso matan?'),
    say(M, 'Por eso, más que por nada.'),
    note('Corta el bramante. Pasa hojas: columnas de nombres, cifras y firmas. Su dedo baja, rápido, sin interés. Se detiene.'),
    {paper={title='Santa Brígida', sub='Compañía del capitán Montiel', 'Cuéllar, Antón. Cobrado.', 'Machuca, Pero. Cobrado.', 'Arteta, Martín. Cobrado.', 'Arteta, Juan. Cobrado.', 'Leal, Gaspar. Cobrado.', foot='Y así, uno tras otro, cuarenta y tres nombres.'}},
    say(U, '¿Los conocéis?'),
    say(M, 'Los enterré. A casi todos.'),
    say(U, 'Aquí dice que cobraron en marzo.'),
    say(M, 'Aquí dice muchas cosas.'),
    note('Los demás tienen una cruz por firma, todas de la misma mano. El diecisiete no.'),
    {paper={title='Número 17', 'Nuño Salcedo, alférez.', 'Recibí en Sevilla, a 2 de abril de 1628.', foot='Firmado, con una rúbrica en forma de espada.'}},
    say(U, '¿Qué tiene ese?'),
    say(M, 'Le enseñé yo a hacer esa rúbrica.'),
    say(U, '¿Y?'),
    say(M, 'Que los muertos no firman.'),
    {paper={'En la última línea, con otra tinta:', 'Lázaro Montiel, capitán.', 'Difunto. Cobrado.'}},
    say(U, 'Estáis muerto y cobráis. Ese oficio lo quiero yo.'),
    note('Él se ríe, a su pesar. Una risa corta que se le rompe al final. Un golpe en la puerta. La silla cruje.'),
    say('VOZ', '¡Cerrad las puertas de la villa! ¡Que no salga nadie!'),
    say(U, 'Os quieren mucho. ¿Tenéis dónde ir?'),
    say(M, 'Tengo un amigo con una taberna.'),
    say(U, '¿De fiar?'),
    say(M, 'Como mi propia mano.'),
    note('La mano izquierda. La de los dos dedos que no doblan.'),
    {img='celda'},
    note('El escribano ha dejado de escribir. Tiene delante el número diecisiete, recién copiado.'),
    say(M, '¿Voy muy deprisa?'),
    say(CE, 'No. ¿Quién os dio por muerto, capitán?'),
    say(M, 'Un tribunal, en Milán. Hicieron un papel muy bonito. Con buena letra.'),
    note('Cerrillo se mira la mano. La esconde bajo la mesa.'),
    say(CE, 'Seguid.'),
    {img='gabinete'},
    note('En un gabinete, una mano enguantada acerca una carta a la llama. La firma arde la última: Nadie.'),
    say('EL MARQUÉS', '¿Ha sonado una campana?'),
    say('INÉS', 'Sí, padre.'),
    say('EL MARQUÉS', 'En Jueves Santo. ¿Quién habrá sido?'),
    say('INÉS', 'Nadie.'),
    {img='negro', snd={'bell', 0.8}}, {title='Capítulo segundo', sub='La Sirena Tuerta'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

---------------------------------------------------------------- disparadores por lugar
local function zoneDead(G, z)
  for _, e in ipairs(G.enemies) do if e.zone == z and e.state ~= 'dead' then return false end end
  return true
end

C.triggers = {
  {id='corchete1', x0=1990, x1=2250, y0=470, y1=490, scene='corchete1'},
  {id='casaalta', x0=3500, x1=3800, y0=150, y1=170, say={
    {'CORCHETE PRIMERO', '¡Este es el del antifaz!'}, {'CORCHETE SEGUNDO', '¿Y si es otro?'},
    {'CORCHETE PRIMERO', '¿Cuántos crees que hay?'}, {'CORCHETE SEGUNDO', 'En Madrid, yo no apostaría.'}}},
  {id='callemayor', x0=4080, x1=4200, y0=150, y1=170, say={
    {nil, 'Abajo pasa la procesión. Un nazareno levanta la cabeza. Montiel se lleva un dedo a los labios; el nazareno se santigua y sigue.'}}},
  {id='urraca1', x0=8704, x1=8900, y0=370, y1=390, scene='urraca1'},
  {id='urraca2', x0=9120, air=true, fn=function(G, E)
    local u = C.urraca
    E.walk(u, {{9335, 380}, {9495, 400, h=70}, {9695, 350, h=90}, {9895, 400, h=70}, {10135, 420, h=90}, {10270, 420}, {10330, 130, h=30}}, 410,
      function(n) n.hidden = true end)
    E.say{{U, '¡Pesan mucho los difuntos!'}, {M, '¿Qué sabéis vos de difuntos?'}, {U, '¡Que corren poco!'}}
  end},
  {id='bolsa', x0=10110, x1=10500, y0=410, y1=430, fn=function(G, E)
    if C.coin then C.coin.hidden = false end
    E.q = {}
    E.say{{nil, 'Ella engancha un garfio en el alero y sube a donde él no llega. Deja caer la bolsa. Está vacía, salvo una moneda.'}, {U, 'Para una vela. Por vuestra alma.'}}
  end},
  {id='contador', x0=11060, x1=11260, sup='p5', scene='contador'},
  {id='vecina', x0=11480, x1=12000, y0=-390, y1=-370, cond=function(G) return G.night end, say={
    {'VECINA', '¿Se acaba el mundo?'}, {M, '¡Hoy no, señora!'}, {'VECINA', '¡Pues qué maneras!'},
    {'CORCHETE', '¡Ha tocado la campana! ¡En Jueves Santo!'}, {M, '¿Y qué pena tiene eso?'}, {'CORCHETE', '...¡Ninguna escrita!'}, {M, 'Entonces no corráis tanto.'}}},
  {id='cuantos', x0=12340, x1=12900, y0=-210, y1=-190, say={off=true,
    {CE, '¿Cuántos os seguían?'}, {M, 'Sesenta.'}, {CE, 'El parte del alguacil dice once.'}, {M, 'Contaría los que volvieron.'}}},
  {id='vecinos1', x0=13960, x1=14800, y0=290, y1=310, fn=function(G, E) C.showT = G.t end, say={
    {'VECINO GORDO', '¡Mirad, gratis!'}, {'VIEJA DEL CANDIL', '¿Cuál es el bueno?'}, {'VECINO GORDO', 'El de la pluma. Los malos siempre van en grupo.'}}},
  {id='tregua', x0=15560, x1=15700, sup='r1', scene='tregua'},
  {id='presentes', x0=17800, x1=18100, y0=-570, y1=-550, fn=function(G, E) E.q = {} end, say={
    {M, 'Presentes.', off=true}, {CE, 'Eso no lo habéis declarado.', off=true}, {M, 'No.', off=true},
    {'CORCHETE TERCERO', 'Date preso.'}, {M, '¿Acusado de qué?'}, {'CORCHETE TERCERO', 'De... ¿De qué está acusado?'}, {'CORCHETE CUARTO', 'De huir.'}}},
  {id='mujer', x0=20090, x1=20600, y0=-50, y1=-30, scene='mujer'},
  {id='desvan', x0=21040, x1=21200, y0=110, y1=130, scene='desvan'},
  {id='bracamonte', x0=22750, x1=23000, y0=-110, y1=-90, scene='bracamonte'},
}

---------------------------------------------------------------- sucesos
local TACHAR = {
  {{CE, 'Aquí consta que caísteis.'}, {M, 'Pues conste mal.'}},
  {{CE, 'Os habéis vuelto a matar.'}, {M, 'Es la costumbre.'}},
  {{CE, 'El papel es caro.'}, {M, 'La vida también, y mirad lo que dura.'}},
  {{CE, '¿Os dio la flecha?'}, {M, 'Me rozó.'}, {CE, '¿Dónde?'}, {M, 'En el orgullo.'}},
  {{CE, 'Tachado va. Otra vez.'}},
  {{CE, 'Decidme al menos cómo fue.'}, {M, 'Mejor.'}},
  {{CE, 'Llevo tres plumas gastadas.'}, {M, 'Yo, tres capas.'}},
  {{CE, 'Quisiera yo poder tachar así.'}},
}
local VOCES = {'Leal, Gaspar.', 'Arteta, Martín.', 'Arteta, Juan.', 'Machuca.', 'Cuéllar, señor.'}

local function inShow(G) local x = G.p.x; return C.showT and x > 13900 and x < 14920 and not zoneDead(G, 'a1') end
local function inWell(G) local p = G.p; return p.x > 17540 and p.x < 17790 and p.y < 40 and p.y > -660 end
local function inDuel(G) return G.p.x > 22640 end

C.on = {
  rewind = function(G, E)
    E.inkT = 0.9
    C.nTacha = (C.nTacha or 0) + 1
    if C.nTacha <= #TACHAR then E.q = {}; local l = TACHAR[C.nTacha]; l.off = true; E.say(l) end
  end,
  jump2 = function(G, E)
    if E.once('jump2') then E.say{off=true, {CE, '¿Dos veces? ¿En el aire?'}, {M, 'Escribid que salté bien.'}} end
  end,
  walljump = function(G, E)
    if inWell(G) then
      C.nVoz = (C.nVoz or 0) + 1
      if VOCES[C.nVoz] then E.q = {}; E.line = {who='UNA VOZ', txt=VOCES[C.nVoz], t=0, dur=1.3} end
    end
  end,
  parry = function(G, E)
    if inShow(G) and E.once('v_parry') then E.say('VIEJA DEL CANDIL', '¡Eso, con gracia!') end
  end,
  hurt = function(G, E)
    if inShow(G) and E.once('v_hurt') then E.say('NIÑO', 'Madre, el de la pluma pelea peor que tío Blas.') end
  end,
  guardbreak = function(G, E)
    if inShow(G) and E.once('v_break') then E.say('VECINO GORDO', '¡Vítor!') end
  end,
  turno = function(G, E) if E.once('turno') then E.say(B, 'A su turno.') end end,
  fase2 = function(G, E) E.q = {}; E.say(B, 'Dos ayudantes. Dieciséis reales al mes. Tirados.') end,
  bosshit = function(G, E, e)
    if e.phase == 2 and e.hp <= 7 and E.once('cap4') then E.say{{B, '¡Ángulo recto! ¡Capítulo cuarto!'}, {M, '¿Cómo acaba?'}, {B, '¡No lo desvelo!'}} end
  end,
  fase3 = function(G, E) E.q = {}; E.say{{nil, 'Montiel lo saca del círculo de un empujón. Bracamonte mira la raya de tiza bajo sus pies.'}, {B, 'Eso no viene.'}} end,
  tiro = function(G, E) E.q = {}; E.say(B, '¡En Jueves Santo! ¡Mirad lo que me hacéis hacer!') end,
  bossdown = function(G, E) C.downT = 1.1 end,
  respawn = function(G, E, full)
    if full and G.L.checkpoints[G.cp].x >= 22700 and E.seen.bracamonte then E.say{off=true, {CE, '¿Os venció un alguacil?'}, {M, 'Tachadlo dos veces.'}} end
  end,
  door = function(G, E)
    if C.downT then C.downT = nil; return E.play('desenlace', function() E.play('final') end) end -- si corre a la puerta, el alguacil habla antes
    return E.play('final')
  end,
}

---------------------------------------------------------------- vida del capítulo
function C.setup(G, E)
  C.nTacha, C.nVoz, C.showT, C.downT = 0, 0, nil, nil
  G.night = false; G.memo = 0
  C.urraca = E.npc('urraca', 8790, 380, 'sit', -1)
  C.urraca2 = E.npc('urraca', 15668, 260, 'sit', -1)
  C.ibarra = E.npc('ibarra', 11228, -380, 'slump', -1)
  -- la moneda que la Urraca deja en la bolsa
  C.coin = {x=10240, y=372, got=false, hidden=true}
  G.coins[#G.coins+1] = C.coin; G.goldMax = G.goldMax + 1
  -- figuras del desván: sayones de madera, quietos de verdad
  C.statues = {}
  for i, d in ipairs{{21215, 'guard', 'windup'}, {21480, 'halberd', 'patrol'}, {21560, 'guard', 'block'}, {21790, 'monk', 'patrol'}, {21940, 'halberd', 'patrol'}, {22190, 'guard', 'windup'}} do
    C.statues[i] = {kind=d[2], state=d[3], x=d[1]-14, y=120-90, w=28, h=90, vx=0, vy=0, face=(i % 2 == 0) and 1 or -1, ground=true,
      t=0.3, wind=0.5, animT=i*1.7, runPh=0, flash=0, alert=0, home=d[1], statue=true}
  end
end

function C.update(G, E, dt)
  local p = G.p
  -- vecinos de la corrala
  if C.showT and not E.seen.v_fin then
    if zoneDead(G, 'a1') and p.ground and p.x > 13900 and p.x < 14920 then E.seen.v_fin = true; E.play('vecinos2'); return end
    if G.t - C.showT > 60 and inShow(G) and E.once('v_tarde') then E.say('VIEJA DEL CANDIL', 'Hijo, que mañana hay oficios.') end
  end
  -- la memoria de la nieve, mientras sube el pozo
  G.memo = max(0, min(1, (G.memo or 0) + (inWell(G) and dt*1.5 or -dt*0.8)))
  -- Bracamonte da instrucciones mientras pelean los suyos
  if E.seen.bracamonte and inDuel(G) and not zoneDead(G, 'jefe') and not E.line and E.once('medida') then E.say(B, '¡Medida, Gómez, medida! ¡No, la otra!') end
  if C.downT then
    C.downT = C.downT - dt
    if C.downT <= 0 and p.ground then C.downT = nil; E.play('desenlace') end
  end
end

---------------------------------------------------------------- dibujo propio del capítulo
local WOOD = {0.36, 0.26, 0.17, 1}
function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  -- corredores de la corrala, con vecinos y velas
  if x1 > 13950 and x0 < 14760 then
    for row = 0, 1 do
      local y = 150 - row*150
      lg.setColor(0.1, 0.06, 0.07); lg.rectangle('fill', 13980, y, 760, 12)
      lg.setColor(0.16, 0.1, 0.09); lg.rectangle('fill', 13980, y-46, 760, 7)
      for x = 13990, 14730, 74 do lg.setColor(0.13, 0.08, 0.08); lg.rectangle('fill', x, y-150+12, 9, 150-12) end
      lg.setColor(0.16, 0.1, 0.09); lg.setLineWidth(3)
      for x = 14000, 14730, 18.5 do lg.line(x, y-44, x, y) end
      for i = 0, 8 do
        local x = 14030 + i*78 + row*37 + sin(i*5.3 + row)*14
        local hh = 58 + sin(i*3.1 + row*2)*10
        local bob = sin(t*1.7 + i*1.3 + row)*1.5
        lg.setColor(0.07, 0.045, 0.08); lg.ellipse('fill', x, y-hh*0.45+bob, 15, hh*0.5); lg.circle('fill', x, y-hh-4+bob, 9.5)
        if (i + row) % 2 == 0 then
          local cx, cy = x+17, y-hh*0.55+bob
          lg.setBlendMode('add'); lg.setColor(1, 0.7, 0.3, 0.5 + 0.12*sin(t*9 + i)); lg.draw(A.glow, cx-34, cy-40, 0, 68/64); lg.setBlendMode('alpha')
          lg.setColor(0.95, 0.9, 0.75); lg.rectangle('fill', cx-1.5, cy-4, 3, 12)
          lg.setColor(1, 0.85, 0.45); lg.ellipse('fill', cx, cy-8, 2.2, 4)
        end
      end
    end
  end
  -- figuras del desván
  for _, s in ipairs(C.statues or {}) do
    if s.x > x0-60 and s.x < x1+60 then
      lg.setColor(0.2, 0.14, 0.1); lg.rectangle('fill', s.x-12, s.y+s.h-7, s.w+24, 7, 2, 2)
      lg.push(); lg.translate(0, -7)
      A.fighter(s, 'flat', WOOD)
      lg.pop()
    end
  end
  -- círculo de tiza del alguacil
  if x1 > 22900 then
    local a = 0.55
    for _, e in ipairs(G.enemies) do if e.boss and (e.phase or 1) >= 3 then a = 0.18 end end
    lg.setColor(0.95, 0.94, 0.9, a); lg.setLineWidth(3)
    lg.ellipse('line', 23330, -99, 250, 9)
    lg.setColor(0.95, 0.94, 0.9, a*0.5); lg.setLineWidth(1.5)
    lg.ellipse('line', 23330, -99, 150, 5); lg.line(23080, -99, 23580, -99)
  end
end

-- nieve y frío de la memoria, por encima de todo
function C.overlay(G, E, t, A)
  local k = G.memo or 0
  if k <= 0.01 then return end
  local lg = love.graphics
  local W = G.W
  lg.setColor(0.55, 0.66, 0.85, 0.32*k); lg.rectangle('fill', 0, 0, W, 720)
  lg.setColor(1, 1, 1, 0.8*k)
  for i = 1, 70 do
    local sp = 60 + (i*37 % 90)
    local x = (i*197.3 + sin(t*0.7 + i)*30 - t*25) % W
    local y = (i*83.1 + t*sp) % 720
    lg.circle('fill', x, y, 1.4 + (i % 3)*0.8)
  end
end

return C
