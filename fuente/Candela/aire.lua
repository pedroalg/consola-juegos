-- La hora de Candela y sus colores: sol, cielo, bruma, farolas y ventanas.
local A = {modo = 1, h = 10, noche = 0, dia = 1}
local floor, sin, min, max = math.floor, math.sin, math.min, math.max
-- sol, luz del suelo, cielo, bruma (y cuánta), tono de la imagen, noche (farolas 0..1), ventanas (turnos encendidos de 8), resplandor
local C = {
  {h = 0, sol = {.17, .26, .48}, suelo = {.055, .06, .12}, cielo = {.12, .17, .36}, bruma = {.035, .06, .14}, b = .55, tono = {.96, .99, 1.06}, n = 1, v = 2.5, r = .85},
  {h = 5.4, sol = {.17, .26, .48}, suelo = {.055, .06, .12}, cielo = {.13, .19, .38}, bruma = {.05, .08, .17}, b = .6, tono = {.96, .99, 1.06}, n = 1, v = 1.5, r = .85},
  {h = 6.6, sol = {.92, .52, .42}, suelo = {.22, .17, .20}, cielo = {.36, .38, .60}, bruma = {.46, .34, .40}, b = .8, tono = {1.05, .98, 1.0}, n = .55, v = 3, r = .7},
  {h = 8, sol = {1.32, 1.10, .86}, suelo = {.32, .26, .23}, cielo = {.46, .54, .72}, bruma = {.60, .52, .46}, b = .6, tono = {1.02, 1, .99}, n = 0, v = 1, r = .2},
  {h = 10, sol = {1.34, 1.24, 1.04}, suelo = {.34, .28, .24}, cielo = {.50, .60, .76}, bruma = {.36, .50, .58}, b = .5, tono = {1, 1, 1}, n = 0, v = 1, r = .14},
  {h = 16, sol = {1.36, 1.24, 1.02}, suelo = {.34, .28, .23}, cielo = {.50, .59, .74}, bruma = {.44, .50, .52}, b = .5, tono = {1.01, 1, .99}, n = 0, v = 1, r = .14},
  {h = 18.6, sol = {1.52, .86, .40}, suelo = {.33, .22, .18}, cielo = {.46, .44, .60}, bruma = {.80, .44, .24}, b = .75, tono = {1.05, .99, .94}, n = .12, v = 2, r = .32},
  {h = 20, sol = {.86, .36, .26}, suelo = {.17, .11, .16}, cielo = {.33, .28, .50}, bruma = {.36, .17, .24}, b = .8, tono = {1.05, .97, 1.01}, n = .8, v = 5, r = .75},
  {h = 21.2, sol = {.20, .25, .48}, suelo = {.06, .06, .13}, cielo = {.15, .18, .40}, bruma = {.05, .07, .17}, b = .6, tono = {.97, .99, 1.05}, n = 1, v = 6, r = .85},
  {h = 23, sol = {.17, .26, .48}, suelo = {.055, .06, .12}, cielo = {.12, .17, .36}, bruma = {.035, .06, .14}, b = .55, tono = {.96, .99, 1.06}, n = 1, v = 5, r = .85},
}
-- un día entero dura 14 minutos: la tarde y el amanecer van despacio y la noche se hace más corta
local RITMO = {{0, 10}, {270, 17.5}, {400, 20}, {460, 21.2}, {640, 29.2}, {730, 32}, {840, 34}}
local FIJA = {nil, 10, 18.7, 22}
function A.hora(t)
  t = t % 840
  for i = 1, #RITMO - 1 do
    local a, b = RITMO[i], RITMO[i + 1]
    if t <= b[1] then return (a[2] + (b[2] - a[2]) * (t - a[1]) / (b[1] - a[1])) % 24 end
  end
  return 10
end
local function mezcla(d, a, b, f) for i = 1, 3 do d[i] = a[i] + (b[i] - a[i]) * f end return d end
A.sol, A.suelo, A.cielo, A.tono, A.farola, A.bruma, A.nube = {}, {}, {}, {}, {}, {0, 0, 0, 0}, {0, 0, 1 / 190, 0}
local puesta
function A.pon(t, dt)
  local h = A.dentro and 13 or FIJA[A.modo] or A.hora(t)        -- dentro de un local siempre hay luz
  -- al cambiar el ajuste la luz no salta: va hacia la hora nueva
  if puesta and dt and dt < .5 then local d = (h - A.h + 12) % 24 - 12; if math.abs(d) > .02 then h = (A.h + d * min(1, dt * 3)) % 24 end end
  puesta = true; A.h = h
  local i = #C
  while C[i].h > h do i = i - 1 end
  local a, b = C[i], C[i % #C + 1]
  local f = (h - a.h) / ((b.h > a.h and b.h or 24) - a.h)
  mezcla(A.sol, a.sol, b.sol, f); mezcla(A.suelo, a.suelo, b.suelo, f); mezcla(A.cielo, a.cielo, b.cielo, f); mezcla(A.tono, a.tono, b.tono, f)
  mezcla(A.bruma, a.bruma, b.bruma, f); A.bruma[4] = a.b + (b.b - a.b) * f
  local n = a.n + (b.n - a.n) * f
  A.noche = max(0, min(1, (n - .1) / .8)); A.prende = a.v + (b.v - a.v) * f; A.brillo = a.r + (b.r - a.r) * f
  A.farola[1], A.farola[2], A.farola[3] = 1.18 * A.noche, .56 * A.noche, .15 * A.noche
  A.nube[1], A.nube[2], A.nube[4] = t * .010 % 1, t * .0045 % 1, .40 * (1 - A.noche * .5)
end
function A.reloj() local m = floor(A.h * 60 / 10) * 10; return string.format('%d:%02d', floor(m / 60) % 24, m % 60) end
return A
