-- consola.red de mentira para probar dos copias del juego en la misma máquina (no va en el .love).
-- ROL=host|guest; PERDIDA=0.2 tira mensajes rápidos; RETARDO=0.03 segundos de viaje; CORTE=40 corta la conexión a los 40 s.
local socket = require 'socket'
local R = {}
local host = os.getenv('ROL') == 'host'
local base = tonumber(os.getenv('PUERTO') or 47801)
local udp = socket.udp()
udp:setsockname('127.0.0.1', host and base or base + 1)
udp:setpeername('127.0.0.1', host and base + 1 or base)
udp:settimeout(0)
local loss = tonumber(os.getenv('PERDIDA') or 0)
local delay = tonumber(os.getenv('RETARDO') or 0)
local cut = tonumber(os.getenv('CORTE') or 0)
local last, hello, t0, since = -10, 0, socket.gettime(), nil
local queue = {}
R.maxFast, R.nFast, R.nSafe = 0, 0, 0

local function ser(v)
  local t = type(v)
  if t == 'number' then return ('%.17g'):format(v)
  elseif t == 'boolean' then return tostring(v)
  elseif t == 'string' then return ('%q'):format(v)
  elseif t == 'table' then
    local o = {}
    for k, x in pairs(v) do o[#o+1] = '[' .. ser(k) .. ']=' .. ser(x) end
    return '{' .. table.concat(o, ',') .. '}'
  end
  error('valor no enviable: ' .. t)
end
local function now() return socket.gettime() - t0 end
local function cutNow() return cut > 0 and since and now() - since > cut end
local function pump()
  if cutNow() then return end
  if now() - hello > .3 then hello = now(); udp:send('H') end
  while true do
    local d = udp:receive()
    if not d then break end
    last = now()
    since = since or now()
    if d ~= 'H' then
      local f = loadstring('return ' .. d)
      if f then queue[#queue+1] = {now() + delay, f()} end
    end
  end
end
function R.listo() pump(); if cutNow() then return false, 'sin conexion' end return now() - last < 2 end
function R.conectado() return R.listo() end
function R.estado() return R.listo() and 'listo' or 'sin conexion' end
function R.anfitrion() return host end
function R.sesion() return 1 end
function R.nombre() return host and 'iPhone de prueba' or 'iPad de prueba' end
function R.ping() return 5 + delay*2000 end
function R.enviar(v) if cutNow() then return end R.nSafe = R.nSafe + 1; udp:send(ser(v)) end
function R.enviarRapido(v)
  if cutNow() then return end
  local s = ser(v)
  R.nFast = R.nFast + 1
  if #s > R.maxFast then R.maxFast = #s end
  if math.random() >= loss then udp:send(s) end
end
function R.recibir() pump(); if queue[1] and queue[1][1] <= now() then return table.remove(queue, 1)[2] end end
function R.mensajes() return R.recibir end
return R
