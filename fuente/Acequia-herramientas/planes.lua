-- Qué tablero se pide para cada nivel: tamaño, fuentes, huertos, casillas que giran (n), alternancias, compuertas...
local A = {
  { nombre = 'Dos bancales', w = 7, h = 5, f = { { 4, 1 } }, p = 'tt', n = { 7, 11 } },
  { nombre = 'La lechuga tiene prisa', w = 8, h = 5, f = { { 1, 3 } }, p = 'tl', n = { 8, 13 }, rocas = 3 },
  { nombre = 'Tres vecinos', w = 9, h = 5, f = { { 5, 1 } }, p = 'tlt', n = { 11, 17 }, rocas = 3 },
  { nombre = 'O tú o yo', w = 7, h = 4, f = { { 4, 1 } }, p = 'tt', n = { 5, 11 }, alt = 1, comp = 0 },
  { nombre = 'La sandía', w = 9, h = 5, f = { { 1, 1 } }, p = 'stl', n = { 11, 17 }, rocas = 3, comp = 1 },
  { nombre = 'Piedra vieja', w = 9, h = 6, f = { { 9, 3 } }, p = 'ttl', n = { 8, 16 }, fijos = .4, comp = 1, rocas = 4 },
  { nombre = 'Cuatro bocas', w = 10, h = 6, f = { { 5, 3 } }, p = 'tlts', n = { 14, 22 }, comp = 2, rocas = 3 },
  { nombre = 'Reparto justo', w = 9, h = 6, f = { { 1, 6 } }, p = 'ttl', n = { 9, 20 }, alt = 1, comp = 1, max = 170 },
  { nombre = 'El molino caído', w = 10, h = 6, f = { { 10, 6 } }, p = 'tltl', n = { 12, 22 }, q = .24, comp = 2, fijos = .3, rocas = 5 },
  { nombre = 'Hay un topo', w = 8, h = 5, f = { { 4, 1 } }, p = 'tt', n = { 7, 14 }, topo = 7 },
  { nombre = 'Topos y lechugas', w = 10, h = 6, f = { { 1, 3 } }, p = 'llt', n = { 11, 20 }, topo = 6, rocas = 4 },
  { nombre = 'La huerta minada', w = 10, h = 6, f = { { 10, 1 } }, p = 'tsl', n = { 13, 22 }, topo = 5.5, comp = 2, sen = .1 },
  { nombre = 'De uno en uno', w = 10, h = 6, f = { { 5, 6 } }, p = 'tts', n = { 12, 22 }, topo = 8, alt = 1, fijos = .15 },
  { nombre = 'Sopla el solano', w = 9, h = 5, f = { { 5, 3 } }, p = 'tts', n = { 9, 18 }, sol = true },
  { nombre = 'Agua contada', w = 10, h = 6, f = { { 1, 1 } }, p = 'tslt', n = { 14, 24 }, sol = true, comp = 2, rocas = 4 },
  { nombre = 'Dos fuentes', w = 11, h = 6, f = { { 1, 3 }, { 11, 4 } }, p = 'tslt', n = { 14, 26 }, sol = true, alt = 1, sen = .08 },
  { nombre = 'Verano largo', w = 11, h = 6, f = { { 6, 1 } }, p = 'tltsl', n = { 18, 30 }, sol = true, topo = 9, comp = 2 },
  { nombre = 'La gran cosecha', w = 11, h = 6, f = { { 6, 6 } }, p = 'tsltst', n = { 20, 34 }, sol = true, topo = 9, comp = 2 },
}
local Q = { 1, .16, .16, .2, .22, .22, .22, .26, .24, .2, .22, .24, .26, .24, .28, .22, .3, .32 }
table.insert(Q, 10, .24); for i, p in ipairs(A) do p.q = Q[i + 1] end
local E = {
  { nombre = 'Una acequia, dos orillas', w = 11, h = 5, f = { { 6, 1 } }, p = 'tt', n = { 12, 20 }, q = .2 },
  { nombre = 'El vecino de arriba', w = 11, h = 6, f = { { 1, 1 } }, p = 'tltl', n = { 16, 26 }, q = .26 },
  { nombre = 'Pásame agua', w = 11, h = 6, f = { { 6, 6 } }, p = 'tsts', n = { 16, 28 }, q = .26, comp = 2 },
  { nombre = 'Ahora yo, ahora tú', w = 11, h = 6, f = { { 6, 1 } }, p = 'tttl', n = { 14, 28 }, q = .28, alt = 1, comp = 1 },
  { nombre = 'Topos a los dos lados', w = 13, h = 6, f = { { 7, 3 } }, p = 'tslt', n = { 18, 34 }, q = .28, topo = 4.5 },
  { nombre = 'Dos fuentes, un pueblo', w = 13, h = 6, f = { { 1, 6 }, { 13, 1 } }, p = 'tstl', n = { 16, 40 }, q = .2, comp = 1 },
  { nombre = 'Solano en el valle', w = 13, h = 7, f = { { 7, 1 } }, p = 'tsltsl', n = { 24, 42 }, q = .4, sol = true, comp = 2 },
  { nombre = 'El valle entero', w = 13, h = 7, f = { { 7, 4 } }, p = 'tsltslts', n = { 30, 50 }, q = .55, sol = true, topo = 6, comp = 2 },
}
for _, p in ipairs(E) do p.modo = 'equipo'; p.lados = true; A[#A + 1] = p end
return A
