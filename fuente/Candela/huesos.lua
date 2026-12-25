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
local function nueva() local t = {}; for i = 1, H.N do t[i] = {0, 0, 0, 0} end return t end
local BR0, BR1 = 7 * 3 + 1, 15 * 3                        -- filas de las clavículas, brazos y manos
-- Qué animación le toca a alguien que va a v m/s, y a qué ritmo
local function cual(p, v, talla)
  if p.clipFijo then return p.clipFijo, 1 end
  if v < .12 then return 'quieto', 1 end
  if v < 2.7 then return 'anda', min(2.1, max(.7, v / (A.anda[4] * talla))) end
  if v < 5.9 then return 'trota', min(1.25, max(.62, v / (A.trota[4] * talla))) end
  return 'corre', min(1.2, max(.75, v / (A.corre[4] * talla)))
end
-- Avanza la animación de p (una vez por imagen) y deja su pose en p.pose
function H.paso(p, dt, v, talla)
  local clip, ritmo = cual(p, v, talla)
  if clip ~= p.clip then
    if p.clip then p.clipAntes, p.afAntes, p.mez = p.clip, p.af or 0, 1 end
    local c, d = A[clip], p.clip and A[p.clip]
    if not (c[3] and d and d[3] and c[4] > 0 and d[4] > 0) then p.af = 0 end      -- entre andar, trotar y correr se conserva el paso
    p.clip = clip
  end
  local c = A[clip]
  p.af = (p.af or 0) + dt * A.fps * ritmo / c[2]
  if c[3] then p.af = p.af % 1 elseif p.af > 1 then p.af = 1 end
  local pose = de(clip, p.af)
  local br = p.brazos or 0
  if p.mez and p.mez > 0 then
    p.mez = p.mez - dt / .18
    if p.mez > 0 then
      local d = A[p.clipAntes]
      if d[3] and d[4] > 0 and c[4] > 0 then p.afAntes = p.af end
      p.propia = p.propia or nueva(); mezcla(p.propia, pose, de(p.clipAntes, p.afAntes), p.mez * p.mez * (3 - 2 * p.mez), 1, H.N); pose = p.propia
    end
  end
  if br > .02 then
    p.propia = p.propia or nueva()
    if pose ~= p.propia then mezcla(p.propia, pose, pose, 0, 1, H.N) end
    mezcla(p.propia, p.propia, imagen(A.manos[1]), min(1, br), BR0, BR1); pose = p.propia
  end
  p.pose = pose
end
H.quieta = imagen(A.quieto[1])
return H
