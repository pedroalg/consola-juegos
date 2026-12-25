-- Animación con esqueleto.  Las poses vienen hechas (cuerpos.py): datos/anim_h.bin para el cuerpo de hombre y anim_m.bin para el de mujer, una por imagen
-- (30 por segundo) y animación, cada una con 23 huesos x 3 filas de 4 números listas para el sombreador.  Aquí se elige cuál toca y se mezclan.
local ffi = require 'ffi'
local A = require 'anim'
local floor, min, max = math.floor, math.min, math.max
local H = {N = A.huesos * 3, tipo = A.tipo}
local function nueva() local t = {}; for i = 1, H.N do t[i] = {0, 0, 0, 0} end return t end
local function mezcla(o, a, b, w, i0, i1)                 -- o = a + (b - a) * w, en las filas i0..i1
  for i = i0, i1 do
    local x, y, z = a[i], b[i], o[i]
    z[1], z[2], z[3], z[4] = x[1] + (y[1] - x[1]) * w, x[2] + (y[2] - x[2]) * w, x[3] + (y[3] - x[3]) * w, x[4] + (y[4] - x[4]) * w
  end
end
local V_ANDA = 1.8                                         -- hasta aquí se anda (solo más deprisa)
local CU = {}
for _, c in ipairs{'h', 'm'} do
  local S = {clip = A[c], hechas = {}}
  S.datos = love.filesystem.newFileData('datos/anim_' .. c .. '.bin')     -- se guarda: f apunta dentro y no puede recogerlo el basurero
  S.f = ffi.cast('float*', S.datos:getFFIPointer())
  -- andar, trotar y correr: animación y desfase para que el mismo pie caiga a la vez; d duración del ciclo, v velocidad, l largo de la zancada doble
  S.paso = {{'anda', 0}, {'trota', .04}, {'corre', .15}}
  for _, q in ipairs(S.paso) do local k = S.clip[q[1]]; q.d = k[2] / A.fps; q.v = k[4]; q.l = q.v * q.d end
  CU[c] = S
end
local function imagen(S, k)                               -- la pose número k, como lista de filas
  local t = S.hechas[k]
  if not t then
    t = {}
    local f, b = S.f, k * H.N * 4
    for i = 1, H.N do local o = b + (i - 1) * 4; t[i] = {f[o], f[o + 1], f[o + 2], f[o + 3]} end
    S.hechas[k] = t
  end
  return t
end
-- Una animación en la fase dada (0 a 1).  Con `fino` mezcla las dos imágenes vecinas (para el protagonista, que se ve de cerca); si no, da la más próxima sin copiar nada
local function muestra(S, o, clip, fase, fino)
  local c = S.clip[clip]
  local n = c[2]
  local x = fase * n
  local k = floor(x)
  local a
  if c[3] then a = imagen(S, c[1] + k % n) else a = imagen(S, c[1] + min(n - 1, max(0, k))) end
  if not fino then return a end
  local b
  if c[3] then b = imagen(S, c[1] + (k + 1) % n) else b = imagen(S, c[1] + min(n - 1, max(0, k + 1))) end
  mezcla(o, a, b, x - k, 1, H.N)
  return o
end
local t1, t2 = nueva(), nueva()
-- Andar, trotar y correr son una sola marcha.  Tramos (e = escala de la persona): andar hasta 1,8 m/s; mezcla hasta el trote (solo se pasa por ella al
-- arrancar); trote puro, algo más vivo, hasta 1,2 veces su velocidad; mezcla corta hasta la carrera, y carrera.  El ciclo dura lo que pide la zancada.
local function marcha(S, p, dt, v, e, fino)
  local A1, A2, A3 = S.paso[1], S.paso[2], S.paso[3]
  local va, vt, x1, x2 = V_ANDA * e, A2.v * e, A2.v * e * 1.2, A3.v * e * .92
  local a, b, w, ciclos
  if v <= va then a = A1; ciclos = max(.55, min(1.75, v / (A1.v * e))) / A1.d
  elseif v < vt then a, b, w = A1, A2, (v - va) / (vt - va); ciclos = 1.75 / A1.d + (1 / A2.d - 1.75 / A1.d) * w
  elseif v <= x1 then a = A2; ciclos = v / (A2.l * e)
  elseif v < x2 then a, b, w = A2, A3, (v - x1) / (x2 - x1); ciclos = 1.2 / A2.d + (.92 / A3.d - 1.2 / A2.d) * w
  else a = A3; ciclos = v / (A3.l * e) end
  p.af = ((p.af or 0) + dt * ciclos) % 1
  if not b or w < .02 then return muestra(S, t1, a[1], (p.af + a[2]) % 1, fino) end
  p.propia = p.propia or nueva()
  w = w * w * (3 - 2 * w)
  mezcla(p.propia, muestra(S, t1, a[1], (p.af + a[2]) % 1, fino), muestra(S, t2, b[1], (p.af + b[2]) % 1, fino), w, 1, H.N)
  return p.propia
end
local BR0, BR1 = 7 * 3 + 1, 15 * 3                        -- filas de las clavículas, brazos y manos
-- Avanza la animación de p (una vez por imagen) y deja su pose en p.pose.  v: velocidad a la que se mueve; e: su escala
function H.paso(p, dt, v, e)
  local S = CU[(A.tipo[p.tipo] or A.tipo.heroe).cuerpo]
  local fino = p.jugador
  local fijo = p.clipFijo
  if fijo ~= p.fijoAntes then p.fijoAntes, p.qf = fijo, 0 end
  p.mov = min(1, max(0, (p.mov or 0) + (v > .15 and dt or -dt) / .22))
  local pose
  if p.mov > 0 and not fijo then pose = marcha(S, p, dt, max(v, .5), e, fino) end
  if p.mov < 1 or fijo then                                -- parado (o hablando): su animación, que se mezcla con la marcha al arrancar y al parar
    local clip = fijo or 'quieto'
    local c = S.clip[clip]
    p.qf = (p.qf or 0) + dt * A.fps / c[2]
    if c[3] then p.qf = p.qf % 1 elseif p.qf > 1 then p.qf = 1 end
    local q = muestra(S, t2, clip, p.qf, fino and pose == nil)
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
    mezcla(p.propia, p.propia, imagen(S, S.clip.manos[1]), min(1, br), BR0, BR1); pose = p.propia
  end
  if pose == t1 or pose == t2 then p.propia = p.propia or nueva(); mezcla(p.propia, pose, pose, 0, 1, H.N); pose = p.propia end   -- t1 y t2 son de todos
  p.pose = pose
end
H.quieta = imagen(CU.h, A.h.quieto[1])
return H
