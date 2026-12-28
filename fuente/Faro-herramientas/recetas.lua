-- Qué lleva cada nivel. `nodos` es lo enredado que tiene que ser (posturas que mira el programa que lo resuelve).
local R, V, A, AM, MA, CI, B = 1, 2, 4, 3, 5, 6, 7
local function f(c, d, gira) return { c = c, d = d, gira = gira } end
return {
  solo = {
    -- Espejos
    { nombre = "Primera guardia", pista = "Toca el espejo para girarlo y lleva la luz al barco.",
      mano = { w = 9, h = 6, { "faro", 2, 2, o = 0, c = R, fija = true }, { "espejo", 7, 2, o = 0 }, { "barco", 7, 5, c = R } } },
    { nombre = "Doble codo", pista = "Un espejo tiene dos caras y cada toque lo gira.",
      mano = { w = 9, h = 6, { "faro", 1, 5, o = 0, c = V, fija = true }, { "espejo", 4, 5, o = 1 }, { "espejo", 4, 2, o = 1 },
        { "espejo", 8, 2, o = 0 }, { "barco", 8, 5, c = V }, { "roca", 6, 5 } } },
    { nombre = "Entre rocas", faros = { f(R) }, usa = { espejo = 4 }, barcos = { 1, 1 }, senuelos = 2, rocas = 2, nodos = 14 },
    { nombre = "Dos faros", pista = "Cada barco enseña en su vela el color que espera.", faros = { f(R), f(A) }, usa = { espejo = 5 }, barcos = { 2, 2 }, senuelos = 1, rocas = 2, nodos = 25 },
    { nombre = "No despiertes a nadie", pista = "Las gaviotas duermen: que no les dé la luz.", faros = { f(V), f(A) }, usa = { espejo = 5 }, barcos = { 2, 2 }, senuelos = 2, gaviotas = 2, nodos = 35 },
    { nombre = "Marejada", faros = { f(R), f(V) }, usa = { espejo = 7 }, barcos = { 2, 2 }, senuelos = 2, gaviotas = 1, rocas = 1, nodos = 70 },
    -- Mezclas
    { nombre = "Amarillo", pista = "Rojo y verde juntos dan amarillo. La luz no se mezcla como la pintura.",
      mano = { w = 9, h = 6, { "faro", 1, 2, o = 0, c = R, fija = true }, { "faro", 9, 5, o = 2, c = V, fija = true },
        { "espejo", 5, 2, o = 0 }, { "espejo", 3, 5, o = 0 }, { "espejo", 3, 4, o = 1 }, { "barco", 5, 4, c = AM } } },
    { nombre = "Tres mezclas", pista = "Rojo y azul dan rosa. Verde y azul dan turquesa. Los tres, blanco.", faros = { f(R), f(A) }, usa = { espejo = 5 }, barcos = { 1, 1 }, mezclas = 1, senuelos = 2, gaviotas = 1, nodos = 30 },
    { nombre = "Media luz", pista = "El espejo calado refleja la luz y también la deja pasar.", faros = { f(V) }, usa = { espejo = 3, medio = 1 }, barcos = { 2, 2 }, senuelos = 2, gaviotas = 1, nodos = 25 },
    { nombre = "Reparto", faros = { f(R), f(A) }, usa = { espejo = 4, medio = 1 }, barcos = { 2, 2 }, mezclas = 1, senuelos = 1, gaviotas = 1, nodos = 45 },
    { nombre = "Luz blanca", faros = { f(R), f(V), f(A) }, usa = { espejo = 6 }, barcos = { 2, 2 }, mezclas = 1, senuelos = 1, gaviotas = 1, nodos = 80 },
    { nombre = "Cruce de caminos", faros = { f(R), f(V), f(A) }, usa = { espejo = 5, medio = 2 }, barcos = { 3, 3 }, mezclas = 2, senuelos = 1, gaviotas = 2, nodos = 150 },
    -- Prismas
    { nombre = "El prisma", pista = "Por la cara blanca del prisma, la luz blanca sale separada en tres.",
      mano = { w = 9, h = 6, { "faro", 1, 3, o = 0, c = B, fija = true }, { "prisma", 5, 3, o = 0 }, { "barco", 5, 1, c = R }, { "barco", 9, 3, c = V }, { "barco", 5, 6, c = A } } },
    { nombre = "Abanico", faros = { f(B) }, usa = { prisma = 1, espejo = 4 }, barcos = { 3, 3 }, senuelos = 1, gaviotas = 1, nodos = 45 },
    { nombre = "Separar y juntar", faros = { f(B) }, usa = { prisma = 1, espejo = 5 }, barcos = { 2, 2 }, mezclas = 1, senuelos = 1, gaviotas = 1, nodos = 80 },
    { nombre = "Al revés", pista = "Al revés también: cada color entra por su cara y sale por la blanca.", faros = { f(R), f(A) }, usa = { prisma = 1, espejo = 5 }, barcos = { 1, 2 }, senuelos = 2, gaviotas = 1, nodos = 70 },
    { nombre = "Dos prismas", faros = { f(B), f(V) }, usa = { prisma = 2, espejo = 4 }, barcos = { 2, 4 }, mezclas = 1, senuelos = 1, gaviotas = 1, nodos = 150 },
    { nombre = "Arcoíris", faros = { f(B) }, usa = { prisma = 2, espejo = 5, medio = 1 }, barcos = { 3, 5 }, mezclas = 1, gaviotas = 2, nodos = 250 },
    -- Lentes
    { nombre = "La lente", pista = "La lente junta la luz que le llega y la saca por un solo lado.", faros = { f(R), f(V) }, usa = { lente = 1, espejo = 3 }, barcos = { 1, 1 }, senuelos = 1, gaviotas = 1, nodos = 40 },
    { nombre = "Vidrio de color", pista = "El vidrio solo deja pasar su color.", faros = { f(B), f(R) }, usa = { vidrio = { V }, espejo = 5 }, barcos = { 2, 2 }, senuelos = 1, gaviotas = 1, nodos = 45 },
    { nombre = "El faro también gira", pista = "Los faros con flechas se pueden girar.", faros = { f(R, nil, true), f(A) }, usa = { espejo = 4, medio = 1 }, barcos = { 2, 2 }, mezclas = 1, gaviotas = 2, rocas = 2, nodos = 150 },
    { nombre = "Ida y vuelta", faros = { f(B), f(A) }, usa = { prisma = 1, lente = 1, espejo = 5 }, barcos = { 2, 4 }, senuelos = 1, gaviotas = 2, nodos = 250 },
    { nombre = "Noche cerrada", faros = { f(R), f(V, nil, true), f(A) }, usa = { lente = 1, medio = 1, espejo = 5 }, barcos = { 2, 4 }, mezclas = 1, gaviotas = 2, rocas = 1, nodos = 400 },
    { nombre = "Última guardia", faros = { f(B, nil, true), f(A) }, usa = { prisma = 2, lente = 1, medio = 1, espejo = 5 }, barcos = { 3, 5 }, mezclas = 1, gaviotas = 2, rocas = 1, nodos = 600 },
  },
  dobles = {
    { nombre = "Uno y uno", pista = "El rojo es de uno y el azul del otro. Cada cual gira sus piezas.", faros = { f(R, 1), f(A, 2) }, usa = { espejo = 4 }, barcos = { 2, 2 }, dobles = "color", rocas = 2, nodos = 15 },
    { nombre = "Encuentro", pista = "El barco rosa necesita las dos luces a la vez.", faros = { f(R, 1), f(A, 2) }, usa = { espejo = 5 }, barcos = { 1, 1 }, mezclas = 1, dobles = "color", rocas = 1, gaviotas = 1, nodos = 25 },
    { nombre = "Tu espejo, mi luz", pista = "Ahora tus espejos también llevan la luz del otro.", faros = { f(R, 1), f(A, 2) }, usa = { espejo = 6 }, barcos = { 2, 2 }, dobles = "cruce", senuelos = 1, gaviotas = 1, nodos = 45 },
    { nombre = "Los dos en vela", faros = { f(R, 1), f(A, 2) }, usa = { espejo = 5, medio = 1 }, barcos = { 2, 2 }, mezclas = 1, dobles = "cruce", senuelos = 1, gaviotas = 1, nodos = 60 },
    { nombre = "El verde es de nadie", faros = { f(R, 1), f(V), f(A, 2) }, usa = { espejo = 7 }, barcos = { 2, 2 }, mezclas = 1, dobles = "cruce", senuelos = 1, gaviotas = 1, nodos = 120 },
    { nombre = "Prisma a medias", faros = { f(B) }, usa = { prisma = 1, espejo = 5 }, barcos = { 2, 3 }, mezclas = 1, dobles = "reparto", senuelos = 1, gaviotas = 1, nodos = 90 },
    { nombre = "Relevo", faros = { f(R, 1), f(A, 2) }, usa = { prisma = 1, espejo = 6 }, barcos = { 1, 3 }, dobles = "cruce", senuelos = 1, gaviotas = 1, nodos = 120 },
    { nombre = "Una sola lente", faros = { f(R, 1), f(A, 2) }, usa = { lente = 1, espejo = 6 }, barcos = { 1, 3 }, dobles = "cruce", senuelos = 1, gaviotas = 2, nodos = 150 },
    { nombre = "Faros sueltos", faros = { f(R, 1, true), f(A, 2, true) }, usa = { espejo = 5, medio = 1 }, barcos = { 2, 3 }, mezclas = 1, dobles = "cruce", gaviotas = 3, rocas = 4, nodos = 300 },
    { nombre = "Tres colores", faros = { f(R, 1), f(V), f(A, 2) }, usa = { espejo = 6, medio = 2 }, barcos = { 3, 4 }, mezclas = 2, dobles = "cruce", gaviotas = 2, nodos = 300 },
    { nombre = "Temporal", faros = { f(R, 1), f(B), f(A, 2) }, usa = { prisma = 1, lente = 1, espejo = 6 }, barcos = { 2, 5 }, mezclas = 1, dobles = "cruce", gaviotas = 2, nodos = 400 },
    { nombre = "Farera y farero", faros = { f(R, 1, true), f(B), f(A, 2, true) }, usa = { prisma = 1, lente = 1, espejo = 6 }, barcos = { 2, 5 }, mezclas = 1, dobles = "cruce", gaviotas = 3, rocas = 3, nodos = 600 },
  },
}
