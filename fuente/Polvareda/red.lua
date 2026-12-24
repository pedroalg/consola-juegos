-- Dobles entre dos consolas (consola.red). Cada consola calcula su propio coche, así responde al instante;
-- la anfitriona calcula además a los rivales. Cada una envía lo suyo 30 veces por segundo y la otra lo suaviza.
-- Elegir carrera, salida, pausa, botellas y llegadas van por el envío seguro.
local C, P = require 'carrera', require 'pista'
local floor, min, max = math.floor, math.min, math.max
local ok, red = pcall(require, 'consola.red')
if not ok then red = nil end                 -- consola antigua u ordenador: solo un jugador
local R = {hay = red ~= nil, sesion = nil, dentro = false}
local espera, H = 0, {}

function R.listo() return red ~= nil and red.listo() == true end
function R.anfitrion() return red ~= nil and red.anfitrion() == true end
function R.nombre()
  local n = red and red.nombre()
  n = type(n) == 'string' and n ~= '' and n or 'la otra consola'
  -- corta por letras enteras, no por bytes
  local t, k = {}, 0
  for c in n:gmatch('[%z\1-\127\194-\244][\128-\191]*') do k = k + 1; if k > 16 then break end; t[k] = c end
  return table.concat(t) .. (k > 16 and '…' or '')
end
function R.motivo()
  if not red then return nil end
  local si, m = red.listo()
  return not si and m or nil
end
function R.envia(m) if R.listo() then red.enviar(m) end end
function R.al(t, f) H[t] = f end

local function entero(v, k) return floor(v * k + .5) end
local CAMPOS = 14
local function empaqueta(c)
  return table.concat({c.id, entero(c.x, 50), entero(c.y, 50), entero(c.z, 50), entero(c.a, 1000), entero(c.vx, 20), entero(c.vy, 20), entero(c.vz, 20),
    entero(c.w, 100), entero(c.dir, 50), (c.gas > 0 and 1 or 0) + (c.freno > 0 and 2 or 0) + (c.aire > 0 and 4 or 0), entero(c.prog, 10), c.nitros, entero(max(0, c.nitro), 50)}, ',')
end
function R.manda(dt)
  espera = espera - dt
  if espera > 0 or not R.listo() then return end
  espera = max(espera + 1 / 30, 0)
  local t = {}
  for _, c in ipairs(C.coches) do if not c.remoto then t[#t + 1] = empaqueta(c) end end
  red.enviarRapido{t = 'c', n = R.carrera, h = entero(C.estado == 'cuenta' and -C.cuenta or C.t, 1000), s = table.concat(t, ';')}
end

local function recibeCoches(m)
  -- lo de fuera se comprueba antes de usarlo
  if m.n ~= R.carrera or type(m.s) ~= 'string' or #m.s > 1500 or type(m.h) ~= 'number' or not R.dentro then return end
  local reloj = C.estado == 'cuenta' and -C.cuenta or C.t
  local h = m.h / 1000
  if not R.anfitrion() then                    -- el reloj bueno es el de la anfitriona
    local viaje = min(.1, (tonumber(red.ping() or 0) or 0) / 2000)
    local e = h + viaje - reloj
    if math.abs(e) < 5 then C.adelanta(math.abs(e) > .3 and e or e * .08); reloj = C.estado == 'cuenta' and -C.cuenta or C.t end
  end
  local edad = max(0, min(.2, reloj - h))
  for trozo in m.s:gmatch('[^;]+') do
    local v, n = {}, 0
    for q in trozo:gmatch('[^,]+') do n = n + 1; v[n] = tonumber(q); if not v[n] or v[n] ~= v[n] or math.abs(v[n]) > 1e7 then return end end
    if n ~= CAMPOS then return end
    local c = C.busca(v[1])
    if c and c.remoto then
      C.recibe(c, {x = v[2] / 50, y = v[3] / 50, z = v[4] / 50, a = v[5] / 1000, vx = v[6] / 20, vy = v[7] / 20, vz = v[8] / 20, w = v[9] / 100, dir = v[10] / 50,
        gas = v[11] % 2, freno = floor(v[11] / 2) % 2, aire = floor(v[11] / 4) % 2, prog = v[12] / 10, nitros = max(0, min(5, v[13])), nitro = v[14] / 50}, edad)
    end
  end
end

-- una vez por cuadro. Avisa de 'junta' (nueva sesión) y 'corta'.
function R.mueve()
  if not red then return end
  if R.listo() then
    local s = red.sesion()
    if s ~= R.sesion then
      if R.sesion and H.corta then H.corta() end     -- hubo un corte tan breve que no se notó aquí
      R.sesion = s; if H.junta then H.junta() end
    end
  elseif R.sesion then
    R.sesion = nil
    if H.corta then H.corta() end
  end
  if not R.sesion then return end
  for m in red.mensajes() do
    if type(m) == 'table' then
      if m.t == 'c' then recibeCoches(m)
      elseif type(m.t) == 'string' and H[m.t] then H[m.t](m) end
    end
  end
end
return R
