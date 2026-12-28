-- Gritos con voz (2.16): cada frase tiene su grabación, así el globo y la voz dicen lo mismo.
-- Los guardias tienen tres voces distintas (vg1, vg2, vg3) con las mismas frases; el capitán (vmk) y la Urraca (vuk), las suyas.
local S = require 'sfx'
local V = {last={}, byText={}}

V.T = {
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
  local name = ((bank == 'vg' or bank == 'va' or bank == 'vb') and (bank..(voice or math.random(3))) or bank)..'_'..kind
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
