-- Animación con esqueleto: las poses vienen hechas en datos/anim.bin (esqueleto.py), una por imagen y animación; aquí solo se elige cuál toca
-- y, al cambiar de animación o levantar los brazos, se mezclan dos.  Cada pose son 23 huesos x 3 filas de 4 números, listas para el sombreador.
local ffi = require 'ffi'
local A = require 'anim'
local floor, min, max = math.floor, math.min, math.max
local H = {N = A.huesos * 3, talla = A.talla}
local datos = love.filesystem.newFileData('datos/anim.bin')
local f = ffi.cast('float*', datos:getFFIPointer())
H.datos = datos                                          -- que no lo recoja el basurero: f apunta dentro
local hechas = {}
local function imagen(k)                                  -- la pose número k, como lista de filas
  local t = hechas[k]
  if not t then
    t = {}
    local b = k * H.N * 4
    for i = 1, H.N do local o = b + (i - 1) * 4; t[i] = {f[o], f[o + 1], f[o + 2], f[o + 3]} end
    hechas[k] = t
  end
  return t
end
local function de(clip, fase)                             -- fase de 0 a 1
  local c = A[clip]
  local n = c[2]
  local k = floor(fase * n)
  if c[3] then k = k % n else k = min(n - 1, max(0, k)) end
  return imagen(c[1] + k)
end
local function mezcla(o, a, b, w, i0, i1)                 -- o = a + (b - a) * w, en las filas i0..i1
  for i = i0, i1 do
    local x, y, z = a[i], b[i], o[i]
    z[1], z[2], z[3], z[4] = x[1] + (y[1] - x[1]) * w, x[2] + (y[2] - x[2]) * w, x[3] + (y[3] - x[3]) * w, x[4] + (y[4] - x[4]) * w
  end
end
-- Una animación en la fase dada.  Con `fino` mezcla las dos imágenes vecinas (para el protagonista, que se ve de cerca); si no, da la más próxima sin copiar nada
local function muestra(o, clip, fase, fino)
  local c = A[clip]
  local n = c[2]
  local x = fase * n
  local k = floor(x)
  if not fino then return de(clip, fase) end
  local a, b
  if c[3] then a, b = imagen(c[1] + k % n), imagen(c[1] + (k + 1) % n) else a, b = imagen(c[1] + min(n - 1, max(0, k))), imagen(c[1] + min(n - 1, max(0, k + 1))) end
  mezcla(o, a, b, x - k, 1, H.N)
  return o
end
-- Andar, trotar y correr son una sola cosa: según la velocidad se mezclan las dos animaciones vecinas, las dos a la misma altura del paso, y el paso
-- dura lo que toca para que el pie no patine.  (Estirar una sola animación a cualquier velocidad daba un trote a cámara lenta.)
local PASO = {{'anda', 0}, {'trota', .04}, {'corre', .15}}      -- animación y desfase para que el mismo pie caiga a la vez
for _, q in ipairs(PASO) do local c = A[q[1]]; q.d = c[2] / A.fps; q.v = c[4]; q.l = q.v * q.d end   -- duración del ciclo, velocidad y largo de la zancada doble
local V_ANDA = 1.8                                         -- hasta aquí se anda (solo más deprisa)
local function nueva() local t = {}; for i = 1, H.N do t[i] = {0, 0, 0, 0} end return t end
local t1, t2 = nueva(), nueva()
-- Tramos (para talla 1): andar hasta 1,8; mezcla hasta el trote (solo se pasa por ella al arrancar); trote puro, algo más vivo, hasta 1,2 veces
-- su velocidad; mezcla corta hasta la carrera, y carrera.  Las velocidades a las que se va de continuo caen en un tramo puro.
local function marcha(p, dt, v, talla, fino)
  local A1, A2, A3 = PASO[1], PASO[2], PASO[3]
  local va, vt, x1, x2 = V_ANDA * talla, A2.v * talla, A2.v * talla * 1.2, A3.v * talla * .92
  local a, b, w, ciclos
  if v <= va then a = A1; ciclos = max(.55, min(1.75, v / (A1.v * talla))) / A1.d
  elseif v < vt then a, b, w = A1, A2, (v - va) / (vt - va); ciclos = 1.75 / A1.d + (1 / A2.d - 1.75 / A1.d) * w
  elseif v <= x1 then a = A2; ciclos = v / (A2.l * talla)
  elseif v < x2 then a, b, w = A2, A3, (v - x1) / (x2 - x1); ciclos = 1.2 / A2.d + (.92 / A3.d - 1.2 / A2.d) * w
  else a = A3; ciclos = v / (A3.l * talla) end
  p.af = ((p.af or 0) + dt * ciclos) % 1
  if not b or w < .02 then return muestra(t1, a[1], (p.af + a[2]) % 1, fino) end
  p.propia = p.propia or nueva()
  w = w * w * (3 - 2 * w)
  mezcla(p.propia, muestra(t1, a[1], (p.af + a[2]) % 1, fino), muestra(t2, b[1], (p.af + b[2]) % 1, fino), w, 1, H.N)
  return p.propia
end
local BR0, BR1 = 7 * 3 + 1, 15 * 3
-- Avanza la animación de p (una vez por imagen) y deja su pose en p.pose
function H.paso(p, dt, v, talla)
  local fino = p.jugador
  local fijo = p.clipFijo
  if fijo ~= p.fijoAntes then p.fijoAntes, p.qf = fijo, 0 end
  p.mov = min(1, max(0, (p.mov or 0) + (v > .15 and dt or -dt) / .22))
  local pose
  if p.mov > 0 and not fijo then pose = marcha(p, dt, max(v, .5), talla, fino) end
  if p.mov < 1 or fijo then                                -- parado (o hablando): su animación, y se mezcla con la marcha al arrancar y al parar
    local clip = fijo or 'quieto'
    local c = A[clip]
    p.qf = (p.qf or 0) + dt * A.fps / c[2]
    if c[3] then p.qf = p.qf % 1 elseif p.qf > 1 then p.qf = 1 end
    local q = muestra(t2, clip, p.qf, fino and pose == nil)
    if pose then
      local m = p.mov * p.mov * (3 - 2 * p.mov)
      p.propia = p.propia or nueva()
      mezcla(p.propia, q, pose, m, 1, H.N); pose = p.propia
    else pose = q end
  end
  local br = p.brazos or 0
  if br > .02 then
    p.propia = p.propia or nueva()
    if pose ~= p.propia then mezcla(p.propia, pose, pose, 0, 1, H.N) end
    mezcla(p.propia, p.propia, imagen(A.manos[1]), min(1, br), BR0, BR1); pose = p.propia
  end
  if pose == t1 or pose == t2 then p.propia = p.propia or nueva(); mezcla(p.propia, pose, pose, 0, 1, H.N); pose = p.propia end   -- t1 y t2 son de todos
  p.pose = pose
end
H.quieta = imagen(A.quieto[1])
return H
