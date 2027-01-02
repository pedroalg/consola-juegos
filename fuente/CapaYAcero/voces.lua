-- Gritos con voz (2.16): cada frase tiene su grabación, así el globo y la voz dicen lo mismo.
-- Los guardias tienen tres voces distintas (vg1, vg2, vg3) con las mismas frases; el capitán (vmk) y la Urraca (vuk), las suyas.
local S = require 'sfx'
local V = {last={}, byText={}}

V.T = {
  -- La marea y El acueducto (2.82): Montiel, la Urraca, Esperanza, el matón y el guardia, Bracamonte, el capitán de la guardia
  zm = {d = {'«Quien manda es mi padre, el marqués.»', '«Guarda sus papeles en un monasterio de la sierra. Va a mandar quemarlos.»', 'Una balsa. Que suba el agua.', 'Desde arriba se ve toda la salina.', 'Y todos nos ven a nosotros.', 'Eso decidlo cuando suba el agua.', 'Pues ya me tenéis.', 'Alguien muy alto.', 'Pues que aprendan.', 'Esa no.', 'Y pasa por encima de la muralla.', 'Pues por los tejados.', 'Pues hoy suben gente.', 'Mira al frente.', 'Bajamos y volvemos a subir.', 'Subid vos a por ellos.', 'Yo también las cumplí. Me costó cuarenta y tres hombres.', 'Ya está. Estamos fuera.', 'Secos y enteros. Todos con su firma.'}},
  zu = {d = {'¿Su propio padre?', 'La sierra. Con lo que me gusta el frío.', 'Arriba, capitán. Vienen con antorchas.', 'Por ahí abajo entra el mar. Con la marea baja se pasa andando.', 'Cuando oigas la campana, busca un sitio alto.', '¿Un barco en medio del barro?', 'Desde aquí se ve venir a todos.', '¡Las tres abiertas! ¡A la barca!', 'Esos no saben de mareas.', 'Han cerrado todas las puertas.', 'Eso no es una puerta. ¡Es un acueducto!', 'La reja del barrio está echada. El torno está arriba, en el campanario.', 'Lo están arreglando. Mira esas tablas: suben piedra con contrapesos.', 'No miro abajo. No miro abajo.', 'Si se caen las losas, hay andamios debajo.', 'Aquí falta medio acueducto.', 'No vuelvas a pedirme que mire abajo.', '¿Y los recibos?', 'Pues a Madrid, capitán. A cobrarlos.'}},
  ze = {d = {'Llegó ayer para ti. Es de doña Inés.', 'Mi barca está en la dársena, debajo del molino.', 'Pero tres compuertas cierran el paso. Cada una se abre en un sitio.'}},
  zx = {d = {'¡Ese es! ¡Cien ducados por él!', 'El barco es nuestro, capitán. Y vos también.', '¡Ya es nuestro!', '¡No sé nadar!', '¡Están arriba! ¡Subid!'}},
  zb = {d = {'Alto, capitán. Tenía orden de prenderos.', 'Mis hombres no cobran cien ducados. Estos sí. ¿Quién les paga?', 'Entonces no os he visto. Averiguadlo.'}},
  zc = {d = {'¡Dadme esos papeles y os dejo vivir!', 'Apartaos. Este es mío.', 'Basta. Pasad.', 'Yo solo cumplo órdenes del marqués.'}},
  -- el corral de comedias (2.74): el autor, Montiel, la Urraca, el galán, un guardia y uno del público
  yca = {d = {'Nadie había peleado así en mi escenario.', 'Eso no se lo diremos al público.', '¡No paréis! ¡Creen que es la comedia!', '¡Tercera jornada! ¡Más brío!', '¡La guardia está registrando los baúles!', '¡Seguid! ¡Hay seiscientas personas mirando!', '¡Ahora! ¡Soltad la nube!'}},
  ycm = {d = {'No era teatro.', '¿Y si lo registran?', '¿Y la guardia?', '¿Y qué hay abajo?', 'Me alegro. La mía también.'}},
  ycu = {d = {'Al carro, capitán. Vas debajo de las coronas.', 'Eres un rey de cartón. No te muevas.', 'Sonríe, capitán. Les gustas.', 'Los cómicos actúan ahí dentro. Hay que hablar con el autor.', 'En la puerta, mirando caras. Ábrete paso.', 'El patio está lleno. Por abajo no se pasa.', 'Sube a las galerías. Los mosqueteros te mantean por dos cuartos.', 'El vestuario está detrás del tablado. Baja por la maroma del toldo.', 'Yo los distraigo. Tú sube a las tramoyas.', 'Cruza por las vigas y baja por el telón.', 'La función.', '¡El carro sale por el portón de atrás! ¡Da la vuelta por los tejados!', '¡Por el cobertizo de las tramoyas! ¡Trepa!', 'Vienen más guardias. ¡Saluda y corre!'}},
  ycg = {d = {'Me rindo... Pero que conste que yo lo hacía mejor.', '¡Ese papel era mío! Y mi espada es de verdad.'}},
  ycw = {d = {'¡Ahí está! ¡En el tablado!', '¡Cerrad el portón! ¡Que no salga ningún carro!'}},
  ycp = {d = {'¡Bravo! ¡Otra!', '¡Es el de la comedia! ¡Dejadle paso!', '¡Bravo! ¡Bravo!'}},
  -- capítulos 9 a 12 (2.68)
  wm = {d = {'Vengo a por los papeles del marqués, fray Bernabé.', 'Una hora. No más.', 'Un fraile no lleva botas de soldado.', 'Este paso... Santa Brígida.', 'Viene. Aguantad.', '¿Urraca? ¡Urraca!', 'Aguantad. Nuño traerá más.', 'Con nadie. Ya no queda nadie.', 'Eran cuarenta y tres. Les dije que venía ayuda.', 'Ha aguantado, sargento.', 'Pues a Segovia. Primero lo enterramos.', 'Aquí está la cuenta. Pero faltan los recibos firmados.', '«Guardados en el Ingenio de Segovia.»', 'Me entregaste en Sevilla.', 'En Santa Brígida no vino nadie.', 'Esta vez sí.', 'Vela...', 'Hoy no.', 'Tampoco.', 'Seguid.'}},
  wn = {d = {'No sale. Sujetó la puerta para que saliera yo.', 'Todos. Y llevan la misma firma: don Fadrique, marqués de Valdehierro.', 'Pues volvemos a Madrid.', 'Pues subiré con ellas.', 'Vengo a por los recibos.', '¡Los tengo!', '¡Ven conmigo!', 'Te mandé a por el socorro. ¿Por qué no volviste?', 'Eso quería oír.', 'Vos negasteis el socorro en Santa Brígida. Murieron cuarenta y tres hombres.', 'Lo sé. No voy a correr.', 'Falta contarlo. Que traigan a un escribano.', 'Nos vemos en su puerta.', 'Ya ha llegado la noticia.', 'Gracias, Vogel.', '¿Y ahora?', 'Una sola ventana con luz. Ahí está.', 'Y por eso la vendisteis.'}},
  wu = {d = {'Mirad abajo. Antorchas. Son muchos.', '¿Con esta nieve?', 'Soldados del marqués. Han mandado gente por delante.', 'Te he dejado dos sogas. Espera a que pare el viento.', 'Mira, unos frailes. Nos darán sopa.', '¡La montaña se viene abajo! ¡Corre!', '¡El campanario! Ya casi estamos.', '¡Montiel! ¡Despierta! ¿Con quién peleas?', 'Pues que te vean llegar arriba. Venga.', 'El marqués guarda los recibos en Segovia. En la casa de la moneda.', '¿Con qué?', 'Están rompiendo las ventanas.', '¿Y Nuño?', '¿Están los recibos?', 'Vive en Madrid. Con guardias.', 'La puerta está tomada. Pero las ruedas suben hasta el tejado.', '¡Pero si has ganado!', 'Los corchetes tienen tu retrato. Métete entre la gente.'}},
  ws = {d = {'Hasta aquí llegan mis mulas. Arriba se va a pie.', 'Por eso no sube nadie. Llegaréis antes que ellos.', '¡Arriba, los míos! ¡A por ellos!'}},
  wb = {d = {'Llegas tarde, capitán. Tres años. Pasa, que estás helado.', 'Aquí están. Junto a las cartas de tus hombres.', 'Entonces habrá que cerrar la puerta.', 'Descansa, Tomás.', 'Entran por los tres portillos del claustro. Ciérralos.', 'Corta la soga y cae el rastrillo.', 'Bajan con hachas a quitar la tranca. ¡Que no lleguen!', '¡Traen un ariete! ¡La tranca se parte!'}},
  wv = {d = {'¿Ha aguantado la puerta, mi capitán?', 'Yo os vendí por mi hijo. Hoy ya no debo nada.', 'Capitán. Soy Vela.', 'Sí. Vengo a pagarlo. Van a tirar la puerta de la iglesia.', 'Yo la sostengo. Vos, a la campana: que os oiga la sierra.', '¡Arriba, mi capitán!'}},
  wo = {d = {'Bajo yo a buscarlo, mi capitán.', 'Otra vez tú, mi capitán.', 'Entonces hay que pelear.', '¡Por aquí! ¡Yo sujeto la viga!', 'Si la suelto, se cae todo.', 'Me dijeron que no lo habría. Y que arriba moriríais todos.', 'Tuve miedo, mi capitán. No volví a subir.', '¡No! Coge los recibos. ¡Están en el arcón!'}},
  wl = {d = {'Mis hombres se han ido, señor. Yo he cobrado. Hasta el alba, peleo.', 'Me rindo yo, entonces. Nadie más subirá esta noche.', 'Os ofrezco rendiros. Saldréis vivos.', 'Segunda vez, señor. Es buen trato.', 'Tercera y última. No hay más.'}},
  wf = {d = {'Ahí están las cuentas. Si las publicáis, nadie volverá a prestarle al rey.', 'Cada flota paga otro año de guerra, capitán. Y cada año mueren quince mil hombres.', 'No hundí una flota. Hundí una guerra.', 'Basta. Tomad mi espada.', 'Las cuentas están sobre la mesa. Todas.', 'Ya lo sé. La vendí yo en mayo.', 'Una sola vela. Así escribía yo las cuentas.'}},
  wr = {d = {'Marqués, venís conmigo. Y vos también, capitán.', 'El marqués me ha pagado por mataros. He devuelto el dinero.', 'Ahora os prenderé. Pero después de esto.', 'Yo guardo la escalera. Id por el tejado.'}},
  wg = {d = {'Capitán. Hoy he olvidado cerrar esta puerta.', 'No sé de qué me habla.'}},
  wt = {d = {'Capitán, ¿viene el socorro?', 'No queda pólvora, capitán.', 'Quedamos diecisiete. Nuño no vuelve.'}},
  wi = {d = {'¡Gente en la nave! ¡A él!', '¡Prended los libros! ¡Orden del marqués!'}},
  wc = {d = {'¡Señor! ¡Se ha perdido la flota!'}},
  we = {d = {'¡Se ha perdido la flota! ¡Los holandeses la cogieron en Matanzas!'}},
  -- epílogo (2.69)
  xm = {d = {'Con una hora me sobra.', 'De todos.', 'Nuño Salcedo. Volvió para sujetar la puerta.', 'Ya está. Cuarenta y tres.', 'A casa de Antón de Cuéllar. Tenía quince años. Su madre aún lo espera.', 'Después quedan cuarenta y dos casas.'}},
  xu = {d = {'¿Te acuerdas de todos?', 'Déjame ayudarte. Tiramos los dos.', 'Mira abajo. Por cada campanada encienden una luz.', '¿Y ahora adónde vamos?', 'Pues nos hace falta una mula.'}},
  xr = {d = {'Tenéis una hora, capitán. Luego volvéis conmigo.', 'Se ha acabado la hora, capitán.', 'Aunque con tanta campana, yo no la he oído dar. Marchaos.'}},
  xb = {d = {'Yo guardé los papeles. Los nombres los guardasteis vos.'}},
  xg = {d = {'Subid, capitán. Yo no he visto a nadie.'}},
  xs = {d = {'He traído a mi gente. Quieren oír los nombres.'}},
  vw = {alert={'¡Ahí está! ¡Es él!', '¡En avant!'}, atk={'¡Toma esto!', '¡A muerte!'}, die={'¡Mon Dieu!'}},
  vg = {
    alert = {'¡Alto a la justicia!', '¡Dese preso!', '¡Favor al rey!'},
    atk   = {'¡A él!', '¡Voto a tal!', '¡Muera el bellaco!'},
    wave  = {'¡A mí la guardia!'},
    yield = {'¡Me rindo, cuartel!'},
    die   = {'¡Confesión!', '¡Ay!'},
  },
  vmk = {
    start = {'¡En guardia!'},
    hit   = {'¡Tocado!', '¡A fe mía!'},
    kill  = {'Uno menos.', 'Buenas noches, caballeros.'},
    parry = {'¡Téngase, bellaco!'},
    hurt  = {'¡Vive Dios!', '¡Pardiez!', '¡Agh!', '¡Agh!'},
  },
  vuk = {
    here  = {'¡Por aquí, capitán!', '¡Date prisa!', '¡Corre!'},
    warn  = {'¡Cuidado!', '¡Que vienen!'},
    cheer = {'¡Menuda estocada!', '¡Bien hecho!', '¡Válgame el cielo!'},
  },
  -- el resto de diálogos del capítulo 1, dichos enteros (2.20); el texto debe ser idéntico al de cap1.lua
  vdu = {d = {'Guardias. Tú peleas, yo miro.', 'Hay una salida por la iglesia de San Felipe.', 'Otra reja. Ya sabes qué hacer.',
    'Por el desván no quepo. ¡Te espero fuera!', '¡Capitán! ¡Por la ventana!', 'Te he quitado la bolsa. ¡Cógeme si puedes!', 'Corres bien. Toma, te dejo una moneda.'}},
  vdi = {d = {'Toma el libro. Prueba que alguien cobra la paga de soldados muertos.', '¡Ya suben a por ti!', 'Corta la soga. La campana los aplastará y romperá la reja.'}},
  vdm = {d = {'Estatuas de madera... Alguna respira.', 'Cuidado con el borde.'}},
  vdb = {d = {'Soy el alguacil Bracamonte. Dame el libro y la espada.', 'Primero, mis hombres.', 'Ahora yo. Aviso cada golpe: así de bueno soy.',
    'Así no me tocas.', '¡Se acabaron las reglas!', 'Me rindo. Vete.', '¡Golpe!', '¡Doble!', '¡Y otro!'}},
  -- la charla del final del capítulo 1, dicha entera (2.18); el texto debe ser idéntico al de cap1.lua
  vfu = {fin = {'¡Lo has conseguido! ¿Qué pone en ese libro?', '¿Quién?', 'Pues voy contigo.'}},
  vfm = {fin = {'Casi todo son signos raros. Pero aquí firma un soldado mío. Y lleva tres años muerto.', 'Nuño, mi alférez. Han cerrado las puertas de Madrid. Conozco una taberna donde esconderme.',
    'Y tengo cuatro nombres. Uno de ellos me dirá quién paga.'}},
  -- capítulo 2 (2.24): matones de la taberna y los diálogos, dichos enteros; el texto debe ser idéntico al de cap2.lua
  vt = {
    alert = {'¡A por él!', '¡El libro, capitán!', '¡Ese es! ¡Que no escape!'},
    atk   = {'¡Toma!', '¡Te voy a abrir en canal!'},
    die   = {'¡Ay, madre!', '¡Me ha dado!'},
  },
  vcv = {d = {'Aquí no te busca nadie. ¿Qué traes en ese libro?', '¿Se sabe algo de la flota? Mi chico va en ella.', '¡Mi taberna no se toca!', '¡Fuego! ¡Me queman la casa!', '¡Salid por la cocina! ¡Al altillo!', '¡Por la bodega! Las minas del agua salen a la Plaza Mayor.', 'Yo apago esto. ¡Corre!'}},
  vcu = {d = {'¡Vienen por la calle! ¡Son muchos!', '¡Vienen más!', '¡Por la cocina! ¡Salta las llamas!', 'El humo está arriba. ¡Agáchate!', '¡Entran por la ventana!', '¡Más por arriba!', 'No te separes del farol.', 'Guardias con linterna. También quieren el libro.', 'Una cisterna. La reja se abre desde arriba.', '¡Es una trampa!', 'Cierra esa compuerta o no pasamos.', '¿El Alcázar? Ahí vive el rey.'}},
  vcm = {d = {'No lo sé. Está escrito en clave.', '¿Y tú?', '¿Quién os paga?', 'Pues habrá que entrar de noche.'}},
  vcb = {d = {'Venimos a por un libro…', 'Muérase voacé…', 'Esto no es…', 'A la de una…', '¡Hermano!', 'Allí guardan la clave de ese libro. Eso nos dijo.'}},
  -- capítulo 3 (2.26): la Urraca, Montiel, el pintor, Inés y Vogel; el texto debe ser idéntico al de cap3.lua
  vku = {d = {'Si apagas la vela, no te ven.', 'Por detrás. Sin ruido.', '¡Viene la ronda!', '¡Te han oído! ¡Vienen!', '¡Ya saben que estamos dentro! ¡Corre!', 'Esa dama es la hija del marqués de Valdehierro.', '¿Toledo? Allí es el Corpus.'}},
  vkm = {d = {'¿Quién sois?', 'Con la clave ya se lee. Aquí dice: plata, guardada en Toledo.', 'Mejor. Habrá gente.'}},
  vkp = {d = {'No os mováis. No es por los guardias. Es por la luz.', 'Ya podéis respirar.'}},
  vki = {d = {'Tenéis mi libro. Yo pagué a Ibarra para que os lo diera.', 'Nadie.'}},
  vkv = {d = {'Yo no querer matar. Yo querer cenar.', '¡Guardia! ¡A mí!', 'Escalera, tuya.'}},
  -- capítulo 4 (2.30): los alumnos de la escuela (tres voces) y los diálogos; el texto debe ser idéntico al de cap4.lua
  va = {
    alert = {'¡En guardia!', '¡Por el maestro!'},
    atk   = {'¡Toma estocada!', '¡Ahí va!'},
    die   = {'¡Tocado!'},
  },
  -- capítulo 5 (2.34): los bandoleros (tres voces) y los diálogos; el texto debe ser idéntico al de cap5.lua
  vb = {
    alert = {'¡Alto ahí!', '¡La bolsa o la vida!'},
    atk   = {'¡Toma plomo!', '¡A él!'},
    die   = {'¡Ay, Serrana!'},
  },
  vqu = {d = {'Nos llevan un día. Hay que correr.', '¡Cuidado! Ese lleva pistola.', 'Unos arrieros. Sube: en carro vamos más deprisa.', '¡Saltan desde las peñas!',
    '¡Un tronco en el camino! Es una emboscada.', '¡Sueltan ruedas cuesta abajo! ¡Salta!', 'Han cortado el puente. La escolta no quiere que la sigan.',
    'Soldados de la escolta. Los carros están cerca.', 'Los carros ya no están. Y esta gente no es de la escolta.', 'Capitán, antorchas detrás. Es Bracamonte.'}},
  vqm = {d = {'No llevo plata.', '¿Han pasado unos carros con escolta?'}},
  vqs = {d = {'Yo no robo caminos. Los cobro.', 'Entonces pagas con la espada.', '¡A mí, los míos!', 'Recargo…', 'Basta. Peleas limpio. Pasa.',
    'Ayer. Pagaron el paso con vellón. Moneda mala.', 'A mi padre lo ahorcaron por una deuda en moneda así.', 'Llevaos dos mulas. Por la sierra les ganáis medio día.'}},
  vru = {d = {'Toma. La cogí en la venta. Un tiro, nada más.', 'Ese de la grúa no se alcanza con espada.', '¡Cuchillos! Páralos y se los devuelves.',
    'Las cajas de Toledo. Las están subiendo a ese barco.', 'Capitán, esto huele mal.', '¡Salen de todas partes!', '¡Lo sacaré!'}},
  vre = {d = {'Aquí todo flota menos las promesas. Primero se paga.', 'La plata sale por la Aduana. Mis barcas te dejan detrás.'}},
  vrv = {d = {'¡Capitán! ¿Se sabe algo de la flota?', 'Perdóname. Tienen a mi chico.'}},
  -- capítulo 8 (2.39): Montiel, Nuño, la Urraca, Esperanza, el marinero y el contramaestre
  vsm = {d = {'Aquí está la plata de Toledo.', '¡Entra el mar!', 'Derrota de la flota de Nueva España. Pagado en mayo.', 'No era la plata. Vendieron la flota.',
              'Sale de Veracruz y nadie la puede avisar ya.', 'Cuarenta y tres, Nuño. Te conté entre ellos.', 'Seco no. Pero se lee.'}},
  vsn = {d = {'Deja ese papel, capitán.', 'Por eso se vendió en mayo.', 'Me enseñaste tú. No me pidas que pierda.', 'Yo fui a por el socorro. Lo había vendido el mismo hombre.', '¡No tiréis!'}},
  vsu = {d = {'Yo espero aquí. Si arde, salta.', '¿Y el papel?'}},
  vse = {d = {'Respira. Te tengo.'}},
  vsa = {d = {'¡Hombre a bordo! ¡Tocad a rebato!'}},
  vsc = {d = {'¡A las bombas! ¡Y a ese, matadlo!'}},
  -- capítulo 7 (2.40): Mondragón, Bracamonte, Montiel, el preso, los Cordero, la Urraca y el pregonero
  vjm = {d = {'El aire es gratis. La ventana, no.', '¡Mi caja! ¡Media vida hay ahí dentro!', '¡A las monedas, hijos!', 'Ayer era rico.', 'Los de la plata se van por Cádiz. Un galeón, el Buen Aire.'}},
  vjb = {d = {'Me mandaron prenderle antes de que llegara usted al muelle. Eso no es justicia.', 'No. No cierra.'}},
  vjc = {d = {'Esa puerta no cierra bien.', 'Cambiaron el cobre ayer. Sabían el día.', 'A Cádiz.'}},
  vjp = {d = {'Por cinco doblones te abro la galería. Por arriba no mira nadie.', 'Arriba, y sin ruido.'}},
  vjl = {d = {'Aquí se paga por todo...', 'No hemos visto nada...'}},
  vjg = {d = {'...hasta por callar.', '...ni a nadie.'}},
  vju = {d = {'¡Capitán! ¡Arriba!', 'Te dije que te sacaba.'}},
  vjr = {d = {'¡El vellón vale desde hoy la mitad!'}},
  vrn = {d = {'Diecisiete, mi capitán. Yo era el diecisiete.', 'No suba más. Esta vez no hay socorro.'}},
  vrm = {d = {'Te lloré, Nuño.', '¿Quién te paga?'}},
  vrb = {d = {'Dese preso, capitán. No me gusta cómo se ha hecho.'}},
  vtu = {d = {'Registran a todos. Mejor por arriba.', '¿Ves? Salta a la soga y suéltate al otro lado.', '¡Ese toldo no aguanta!', 'Sube al dragón. Nadie mira ahí.',
    '¡Saltan desde los balcones!', 'El río, por las sogas de la barca.', 'Pues a Sevilla.'}},
  vtm = {d = {'¿Dónde está la plata?', '¿Quién os paga, maestro?', 'Por el camino real. Aún los alcanzamos.'}},
  vtl = {d = {'Salió anoche, en carros. Va a Sevilla.', 'El mismo que paga esta escuela.', 'Los carros los manda un alférez. Pregunta por ti.', '¿Vienes a robarme o a examinarte?',
    '¿Eso ha sido una parada o un ruego?', 'Más fuerte. No soy de cristal.', 'De frente lo veo todo.', 'Bien parado. Ahora, con fuerza.', 'Bien. Lo último: mi ojo malo.', 'Aprobado. Tarde, pero aprobado.'}},
  vte = {d = {'Aquí hubo cajas. Se las llevó el maestro Luján.'}},
  vcg = {d = {'…y a por quien lo lleva.', '…si es servido.', '…nada personal.', '…y a la de dos.', '¡Hermano!', 'Un escribiente del Alcázar. Paga bien y no da su nombre.'}},
}
for bank, kinds in pairs(V.T) do
  for kind, list in pairs(kinds) do
    for i, txt in ipairs(list) do if not V.byText[txt] then V.byText[txt] = {bank, kind, i} end end
  end
end

-- elige una frase del tipo pedido sin repetir la anterior; devuelve el texto y el número de toma
function V.pick(bank, kind)
  local list = V.T[bank] and V.T[bank][kind]
  if not list then return end
  local i = math.random(#list)
  local k = bank..kind
  if i == V.last[k] then i = i % #list + 1 end
  V.last[k] = i
  return list[i], i
end

-- suena la toma i de esa frase; voice (1 a 3) solo cuenta para los guardias
function V.play(bank, kind, i, voice, vol)
  local name = ((bank == 'vg' or bank == 'va' or bank == 'vb' or bank == 'vw') and (bank..(voice or math.random(3))) or bank)..'_'..kind
  S.voiceStop()
  S.voiceSet(S.take(name, i, vol or 0.8, (kind == 'fin' or kind == 'd') and 1 or 0.97 + math.random()*0.06))
end

-- elige, suena y devuelve el texto para el globo
function V.say(bank, kind, voice, vol)
  local txt, i = V.pick(bank, kind)
  if txt then V.play(bank, kind, i, voice, vol) end
  return txt
end

-- si el texto de un globo es una de estas frases, suena su grabación (devuelve true)
function V.text(txt, voice, vol, bank)
  if bank and V.T[bank] then                                -- dos personajes pueden decir lo mismo: manda el banco del que habla
    for i, s in ipairs(V.T[bank].d) do if s == txt then V.play(bank, 'd', i, nil, vol); return true end end
  end
  local f = V.byText[txt]
  if not f then return false end
  V.play(f[1], f[2], f[3], voice, vol)
  return true
end

return V
