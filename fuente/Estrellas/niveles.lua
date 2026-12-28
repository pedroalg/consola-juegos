-- Escenarios (obstáculos, trampas) y las 15 noches de la aventura.
local N = {}

-- Cada obstáculo {x, y, radio, dibujo} se da para un cuarto del campo, medido desde el centro, y se repite en espejo.
local function espejo(l)
  local r = {}
  for _, o in ipairs(l) do
    for _, sx in ipairs(o[1] == 0 and { 1 } or { -1, 1 }) do for _, sy in ipairs(o[2] == 0 and { 1 } or { -1, 1 }) do
      r[#r + 1] = { x = 640 + sx * o[1], y = 372 + sy * o[2], r = o[3], k = o[4] or 1 }
    end end
  end
  return r
end

N.arenas = {
  { id = 'prado', nombre = 'Prado nocturno', truco = 'Campo tranquilo para aprender.',
    obs = espejo{ { 190, 105, 34, 1 }, { 355, 150, 30, 3 }, { 0, 0, 38, 2 } } },
  { id = 'lago', nombre = 'Lago helado', truco = 'El hielo resbala: gira antes de llegar.', hielo = true,
    obs = espejo{ { 235, 0, 38, 2 }, { 120, 130, 28, 4 }, { 370, 140, 32, 1 } } },
  { id = 'dunas', nombre = 'Dunas del viento', truco = 'Las rachas empujan a todos. Aprovéchalas.', viento = true,
    obs = espejo{ { 130, 0, 34, 2 }, { 290, 110, 34, 1 }, { 105, 165, 26, 4 } } },
  { id = 'volcan', nombre = 'Volcán dormido', truco = 'Cuando un géiser brille, aparta. Escupe estrellas.',
    obs = espejo{ { 160, 160, 32, 1 }, { 330, 70, 30, 2 } },
    geiseres = { { x = 640, y = 372 }, { x = 460, y = 300 }, { x = 820, y = 444 }, { x = 820, y = 300 }, { x = 460, y = 444 } } },
  { id = 'luna', nombre = 'Observatorio lunar', truco = 'Cada portal lleva al del mismo color.',
    obs = espejo{ { 0, 0, 40, 2 }, { 215, 60, 30, 1 } },
    portales = { { x = 330, y = 235, k = 1, a = 2 }, { x = 950, y = 509, k = 1, a = 1 }, { x = 950, y = 235, k = 2, a = 4 }, { x = 330, y = 509, k = 2, a = 3 } } },
}

-- La aventura: arena, rivales cuando juega uno solo (a dobles son siempre una pareja), habilidad de 0 a 1, segundos y si sale la Sombra.
N.noches = {
  { arena = 1, rivales = 1, hab = .05, t = 70 },
  { arena = 1, rivales = 2, hab = .1, t = 80 },
  { arena = 1, rivales = 3, hab = .15, t = 90, sombra = true },
  { arena = 2, rivales = 1, hab = .2, t = 80 },
  { arena = 2, rivales = 2, hab = .25, t = 80 },
  { arena = 2, rivales = 3, hab = .3, t = 90, sombra = true },
  { arena = 3, rivales = 1, hab = .35, t = 80 },
  { arena = 3, rivales = 2, hab = .4, t = 90 },
  { arena = 3, rivales = 3, hab = .4, t = 90, sombra = true },
  { arena = 4, rivales = 1, hab = .45, t = 80 },
  { arena = 4, rivales = 2, hab = .45, t = 90 },
  { arena = 4, rivales = 3, hab = .5, t = 90, sombra = true },
  { arena = 5, rivales = 1, hab = .55, t = 90 },
  { arena = 5, rivales = 3, hab = .6, t = 90 },
  { arena = 5, rivales = 3, hab = .7, t = 100, sombra = true },
}
N.VENTAJA = { 8, 16 }   -- puntos de ventaja para la segunda y la tercera estrella
return N
