-- Jugadores de LaLiga 2026/27 (plantillas de agosto de 2026). Uso personal.
-- Este fichero es opcional: si lo borras, el juego inventa los nombres. Puedes cambiarlo por otro con tus propios nombres.
-- Orden de cada equipo: portero, lateral izquierdo, central, central, lateral derecho,
--                       extremo izquierdo, medio, medio, extremo derecho, delantero, delantero.
-- Escudos: están en la carpeta escudos/ (un PNG por equipo, con sus siglas). Si borras esa carpeta, el juego dibuja uno propio
-- con los colores del club.
-- aspecto: un código por jugador, en el mismo orden. Número = piel (1 clara, 2 morena, 3 oscura, 4 muy oscura).
-- ritmo: velocidad de cada jugador, del 1 (lento) al 5 (muy rápido), en el mismo orden.
-- Letra = pelo (n negro, c castaño, r rubio, p pelirrojo, g canoso, b decolorado, z azul, k rapado).
return {
  jugadores = {
    ALA = {'Sivera', 'Yusi', 'Garcés', 'Tenaglia', 'Jonny Otto', 'Rebbach', 'A. Blanco', 'Guevara', 'Denis Suárez', 'Toni Martínez', 'Boyé'},
    ATH = {'Unai Simón', 'Yuri', 'Laporte', 'Vivian', 'Areso', 'Nico Williams', 'Jauregizar', 'Galarreta', 'I. Williams', 'Sancet', 'Guruzeta'},
    ATM = {'Oblak', 'Grimaldo', 'Hancko', 'Le Normand', 'M. Llorente', 'Baena', 'Barrios', 'Koke', 'G. Simeone', 'J. Álvarez', 'Sorloth'},
    BAR = {'Joan García', 'Balde', 'Cubarsí', 'Eric García', 'Koundé', 'Raphinha', 'Pedri', 'De Jong', 'Lamine Yamal', 'Dani Olmo', 'Gabriel Jesus'},
    CEL = {'Radu', 'Marcos Alonso', 'Starfelt', 'J. Rodríguez', 'Carreira', 'Swedberg', 'Ilaix Moriba', 'M. Román', 'Hugo Álvarez', 'Iago Aspas', 'B. Iglesias'},
    DEP = {'Parreño', 'Quagliata', 'Barcia', 'Loureiro', 'Altimira', 'Yeremay', 'Villares', 'Soriano', 'Mella', 'Aubameyang', 'Eddahchouri'},
    ELC = {'Dituro', 'Bigas', 'Affengruber', 'Chust', 'Sangaré', 'Valera', 'Aguado', 'Neto', 'Josan', 'Ponce', 'Niño'},
    ESP = {'Dmitrovic', 'Quilindschy', 'Cabrera', 'Riedel', 'El Hilali', 'Dolan', 'Expósito', 'Lozano', 'Jofre', 'Puado', 'Roberto'},
    GET = {'Soria', 'Davinchi', 'Djené', 'Abqar', 'Femenía', 'Juanmi', 'Martín', 'Mangala', 'Riquelme', 'Mayoral', 'Uche'},
    LEV = {'Ryan', 'Sánchez', 'Dela', 'Mandi', 'Toljan', 'Brugué', 'Olasagasti', 'Rey', 'Álvarez', 'Romero', 'Eyong'},
    MAL = {'Herrero', 'Aznou', 'Murillo', 'Pastor', 'Puga', 'Lobete', 'Dotor', 'Cajuste', 'Larrubia', 'Chupe', 'Niño'},
    OSA = {'Herrera', 'Bretones', 'Catena', 'Boyomo', 'Rosier', 'Barja', 'Moncayola', 'Torró', 'Muñoz', 'Budimir', 'García de Haro'},
    RAC = {'Agirrezabala', 'Salinas', 'Hernando', 'Mantilla', 'Michelin', 'Vicente', 'Maguette', 'Sainz', 'Martín', 'Villalibre', 'Arana'},
    RAY = {'Batalla', 'Pedrosa', 'Lejeune', 'Luiz Felipe', 'Ratiu', 'García', 'Ciss', 'Valentín', 'De Frutos', 'Isi', 'De Tomás'},
    BET = {'Valles', 'Firpo', 'Natan', 'Bartra', 'Bellerín', 'Abde', 'Fornals', 'Lo Celso', 'Antony', 'Isco', 'Hernández'},
    RMA = {'Courtois', 'Carreras', 'Huijsen', 'Militao', 'Alexander-Arnold', 'Vinícius', 'Tchouaméni', 'Valverde', 'Bellingham', 'Mbappé', 'Rodrygo'},
    RSO = {'Remiro', 'Sergio Gómez', 'Zubeldia', 'Jon Martín', 'Aramburu', 'Barrenetxea', 'Gorrotxategi', 'Carlos Soler', 'Take Kubo', 'Oyarzabal', 'Oskarsson'},
    SEV = {'Odysseas', 'Suazo', 'Kike Salas', 'Marcao', 'Carmona', 'Ejuke', 'Agoumé', 'Kochorashvili', 'Rubén Vargas', 'Isaac Romero', 'Stassin'},
    VAL = {'Dimitrievski', 'Gayá', 'Tárrega', 'Diakhaby', 'Foulquier', 'Luis Rioja', 'Javi Guerra', 'Pepelu', 'Diego López', 'Hugo Duro', 'Danjuma'},
    VIL = {'Luiz Júnior', 'S. Cardona', 'Renato Veiga', 'Foyth', 'Mouriño', 'Moleiro', 'Pape Gueye', 'Comesaña', 'Buchanan', 'Gerard Moreno', 'Mikautadze'},
  },
  ritmo = {
    ALA = '23333433333', ATH = '24234533533', ATM = '24325332444', BAR = '25334433534', CEL = '22334433423',
    DEP = '24333533543', ELC = '22334433434', ESP = '24234433443', GET = '24334333434', LEV = '23323433435',
    MAL = '24334433534', OSA = '24344432423', RAC = '24334433433', RAY = '23235433433', BET = '24324533424',
    RMA = '24343535455', RSO = '24334433434', SEV = '24324533443', VAL = '24333442434', VIL = '24333433523',
  },
  -- rasgos: un código de 4 signos por jugador, en el mismo orden (puesto de memoria, aproximado).
  --   1.º peinado: c corto, k rapado, q calvo, a rizado con volumen, m melena, t coleta, o moño, i corto con cinta, x melena con cinta
  --   2.º barba: b con barba, - sin barba
  --   3.º talla: 1 bajo (1,70 o menos), 2, 3 medio (1,80), 4, 5 muy alto (1,92 o más)
  --   4.º complexión: 1 fino, 2 normal, 3 fuerte
  rasgos = {
    ALA = 'cb32 a-21 cb43 cb32 cb22 c-21 c-32 cb22 cb21 cb43 mb43',
    ATH = 'cb43 cb33 cb43 cb33 c-32 a-22 c-22 cb21 kb43 c-41 cb43',
    ATM = 'cb42 cb11 c-42 cb43 c-33 cb21 c-32 cb22 cb22 c-12 cb53',
    BAR = 'cb42 a-21 c-42 cb32 t-32 cb21 cb21 c-32 a-31 cb22 kb22',
    CEL = 'cb42 cb43 c-42 c-32 c-21 c-32 a-33 c-21 c-21 cb22 cb43',
    DEP = 'c-42 cb32 c-42 cb32 m-21 c-11 cb22 cb22 c-21 kb42 cb42',
    ELC = 'cb42 cb32 c-42 c-32 k-32 c-21 c-21 cb32 cb11 cb32 c-21',
    ESP = 'kb43 a-32 cb43 c-42 cb22 c-21 cb22 c-22 c-11 c-22 c-43',
    GET = 'cb43 a-21 kb23 cb43 c-21 cb11 c-32 a-33 c-21 cb32 k-43',
    LEV = 'cb42 c-21 c-42 cb32 c-32 cb21 c-22 c-32 c-11 cb22 k-43',
    MAL = 'c-42 a-21 kb43 c-42 c-21 c-21 c-32 a-43 c-11 cb33 c-22',
    OSA = 'cb42 c-21 cb43 k-43 a-22 c-21 c-32 cb43 c-22 cb53 c-52',
    RAC = 'c-42 c-21 c-42 cb32 a-32 cb21 k-43 c-22 c-11 cb23 c-32',
    RAY = 'cb42 c-21 cb43 cb43 c-32 cb21 t-42 cb32 c-21 qb12 cb32',
    BET = 'c-42 kb32 k-43 cb32 ob22 a-21 c-32 cb22 k-21 cb22 cb23',
    RMA = 'cb52 c-42 c-51 kb43 kb32 a-31 kb43 c-33 k-43 k-32 c-21',
    RSO = 'cb42 c-11 cb32 c-43 cb22 c-21 c-42 c-32 c-11 c-32 c-43',
    SEV = 'cb42 c-21 c-42 kb43 c-32 a-21 kb43 mb32 c-21 cb32 c-42',
    VAL = 'cb42 cb11 c-43 k-52 ab32 cb21 c-42 cb32 c-11 cb22 kb32',
    VIL = 'kb42 c-32 ab42 cb32 c-42 c-11 kb43 cb42 a-32 cb32 cb22',
  },
  -- atributos: cinco signos por jugador, en el mismo orden (aproximados, puestos de memoria).
  --   tiro, pase, regate y entrada, del 1 (flojo) al 5 (de los mejores); y el pie bueno: d diestro, z zurdo
  atributos = {
    ALA = '1312d 2234z 2424d 3324d 2344d 3352d 3333d 3533d 3443d 4322d 3342d',
    ATH = '1311d 2334z 2424z 2325d 2333d 4352d 3434d 3533d 4342d 4442d 4322d',
    ATM = '1311d 3533z 2324z 2325d 3434d 4442d 3435d 3533d 3343d 5442d 5322z',
    BAR = '1311d 2343z 1424d 2423d 2335d 5442z 3553d 3543d 4552z 4442d 4342d',
    CEL = '1312d 3424z 2324d 3324d 2334d 3352d 3433d 3533d 3352d 5542z 4322d',
    DEP = '1312d 2334z 2324d 2324d 2344d 3352d 3533d 3433d 3343d 4332d 5322d',
    ELC = '1312d 2324z 3324d 2424d 2334d 3343d 3433d 4433d 3342d 4322d 4322d',
    ESP = '1312d 2334z 2324d 2324d 2234d 3342d 3433d 3433d 3342d 4332d 4322d',
    GET = '1312d 2335z 1325d 2324d 2234d 3342d 3433d 3433d 3342d 4322d 4322d',
    LEV = '1312d 2334z 2324d 2224d 2344d 3342z 3433d 3433d 3242d 4322d 4322d',
    MAL = '1312d 2344z 2324d 2324d 2334d 3343d 3433d 3433d 3242d 4322d 4322d',
    OSA = '1312d 2334z 2325d 2224d 2334d 3342d 4433d 3533d 3342d 5312z 4322d',
    RAC = '1312d 2335z 2324d 2224d 2334d 3342d 3433d 3333d 3342d 4422d 5322d',
    RAY = '1312d 2334z 3424d 2224d 2234d 3342z 3433d 3333d 4342d 4442z 4322d',
    BET = '1312d 2334z 2325d 2424d 2333d 3352d 3433d 4542z 4342z 4552d 5322d',
    RMA = '1411z 2334z 2424d 2325d 3533d 4352d 3435d 5434d 4543d 5352d 4352d',
    RSO = '1411d 3443z 2424d 2325d 2334d 3342d 3533d 4433d 4452z 4432z 5322d',
    SEV = '1312d 2334z 2324d 3324d 2334d 3352d 3433d 3533d 3342d 4332d 4222d',
    VAL = '1312d 2434z 2324d 2224d 2334d 3342z 4433d 3534d 3342z 4322d 4342d',
    VIL = '1312d 2334z 2324z 2325d 2335d 3452d 3335z 3533d 3342d 5432z 4332d',
  },
  aspecto = {
    ALA = '1c 2n 2n 1c 1c 2n 1c 1n 1c 1c 1c',
    ATH = '1c 1c 1c 1c 1c 4n 1c 1c 4n 1c 1c',
    ATM = '1c 1n 1r 1c 1r 1c 1c 1c 1c 1c 1r',
    BAR = '1c 4n 1c 1c 4n 2n 1n 1r 3n 1c 3n',
    CEL = '1n 1c 1r 1c 1c 1r 4n 1c 1c 1c 1c',
    DEP = '1c 1c 1c 1c 1c 2n 1c 1c 1c 3n 2n',
    ELC = '1c 1c 1r 1c 4n 1c 1c 1c 1c 1c 1c',
    ESP = '1c 4n 1n 1r 2n 2n 1c 1c 1c 1c 1c',
    GET = '1c 4n 4k 2n 1c 1c 1c 4n 1c 1c 4n',
    LEV = '1c 1c 1c 2n 2n 1c 1c 1c 1c 1c 4n',
    MAL = '1c 2n 3n 1c 1c 1c 1c 3n 1c 1c 1c',
    OSA = '1c 1c 1c 4n 4n 1c 1r 1c 1c 1c 1c',
    RAC = '1c 1c 1c 1c 4n 1c 4n 1c 1c 1c 1c',
    RAY = '1c 1c 1c 2n 1z 1c 4n 1c 1c 1c 1c',
    BET = '1c 3n 3n 1c 1c 2n 1c 1c 3n 1c 2n',
    RMA = '1c 1c 1r 3n 3n 4n 4n 1c 3n 3n 3n',
    RSO = '1c 1c 1c 1c 2n 1c 1c 1c 1n 1c 1r',
    SEV = '1n 2n 1c 3n 1c 4n 4n 1c 2n 1c 1r',
    VAL = '1c 1c 1c 4n 3n 1c 1c 1c 1c 1c 4n',
    VIL = '3n 1c 3n 1c 1c 1c 4n 1c 4n 1c 1c',
  },
}
