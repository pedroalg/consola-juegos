-- Jugar entre dos consolas con consola.red. La anfitriona calcula la partida y manda como
-- esta; la invitada manda sus acciones y las aplica a la vez en su copia, para no notar retardo.
local ok, red = pcall(require, "consola.red")
if not ok then red = nil end

local N = {
  available = red ~= nil,
  id = nil,       -- partida en marcha entre las dos consolas
  me = 1,         -- 1 = anfitriona, 2 = invitada
  lost = nil,     -- "corte" o "salio": se ha perdido al otro jugador
  waiting = nil,  -- nivel con el que espero a la otra consola
  other = nil,    -- nivel con el que ella me espera a mi
  down = false,   -- en la anfitriona: la invitada mantiene pulsado abajo
}

local H -- funciones de main.lua: start(level), pause(), resume(), event(ev), invited()
local session, timer = nil, 0
local seq, acked, pending = 0, 0, {}
local downSent = false

local FORWARD = { caer = true, fijar = true, guardar = true, linea = true, nivel = true, fin = true }
local ACTIONS = { left = true, right = true, up = true, a = true, b = true, hold = true }

function N.setup(hooks) H = hooks end
function N.ready() return red ~= nil and red.listo() == true end
function N.why()
  if not red then return "sin conexion" end
  local yes, why = red.listo()
  return not yes and why or nil
end

local function send(m) if N.ready() then red.enviar(m) end end

local function begin(id, level, me)
  N.id, N.me, N.lost, N.waiting, N.other, N.down = id, me, nil, nil, nil, false
  seq, acked, pending, timer, downSent = 0, 0, {}, 0, false
  H.start(level)
end

local function tryBegin()
  if N.waiting and N.other and N.ready() and red.anfitrion() then
    local id, level = love.math.random(1, 1e9), math.min(N.waiting, N.other)
    red.enviar({ t = "empieza", g = id, v = level })
    begin(id, level, 1)
  end
end

function N.wait(level)
  N.waiting = level
  send({ t = "quiero", v = level })
  tryBegin()
end

-- Dejar la espera o la partida.
function N.quit()
  if N.waiting or N.id then send({ t = "salgo" }) end
  N.id, N.lost, N.waiting = nil, nil, nil
end

function N.sendPause(on) if N.id then send({ t = on and "pausa" or "sigue" }) end end

-- La invitada anota cada accion suya hasta que la anfitriona la confirma.
function N.action(a)
  if N.id and N.me == 2 then
    seq = seq + 1
    pending[#pending + 1] = { n = seq, a = a }
    send({ t = "hace", n = seq, a = a })
  end
end

local function level(v) return type(v) == "number" and v % 1 == 0 and v >= 1 and v <= 10 end

local function lineOk(d)
  if type(d) ~= "table" or type(d.rows) ~= "table" or type(d.colors) ~= "table" or type(d.combo) ~= "number"
    or type(d.pts) ~= "number" or #d.rows < 1 or #d.rows > 4 or d.n ~= #d.rows then return false end
  for i, y in ipairs(d.rows) do
    if type(y) ~= "number" or type(d.colors[i]) ~= "string" or #d.colors[i] > 16 or d.colors[i]:find("[^1-7]") then return false end
  end
  return true
end

local function state(m, game)
  if m.g ~= N.id or N.me ~= 2 or type(m.k) ~= "number" then return end
  while pending[1] and pending[1].n <= m.k do table.remove(pending, 1) end
  local actions = {}
  for i, q in ipairs(pending) do actions[i] = q.a end
  game:unpack(m, 2, actions)
end

local function receive(m, game)
  if type(m) ~= "table" then return end
  if m.t == "estado" then
    if game then state(m, game) end
  elseif m.t == "quiero" and level(m.v) then
    N.other = m.v
    if not N.waiting then H.invited() end
    tryBegin()
  elseif m.t == "empieza" and type(m.g) == "number" and level(m.v) then
    if N.waiting then begin(m.g, m.v, 2) else send({ t = "salgo" }) end
  elseif m.t == "salgo" then
    N.other = nil
    if N.id then N.lost = "salio" H.pause() end
  elseif m.t == "hola" then
    if N.id and N.id == m.g then N.lost = nil else send({ t = "salgo" }) end
  elseif N.id and not N.lost then
    if m.t == "pausa" then H.pause()
    elseif m.t == "sigue" then H.resume()
    elseif m.t == "hace" and N.me == 1 and ACTIONS[m.a] and type(m.n) == "number" then
      acked = m.n
      H.act(m.a)
    elseif m.t == "abajo" and N.me == 1 then N.down = m.v == true
    elseif m.t == "pasa" and N.me == 2 and FORWARD[m.n] then
      if m.n ~= "linea" or lineOk(m.d) then
        if m.n ~= "nivel" or type(m.d) == "number" then H.event({ name = m.n, data = m.d, i = m.i }) end
      end
    end
  end
end

-- En la anfitriona: manda a la otra lo que acaba de pasar.
function N.forward(ev, game)
  if not N.id or N.me ~= 1 or not FORWARD[ev.name] then return end
  if ev.name == "caer" and ev.i == 2 then return end -- la invitada ya lo ha oido
  if ev.name == "fin" then N.sendState(game, true) end
  local keep = ev.name == "linea" or ev.name == "nivel"
  send({ t = "pasa", n = ev.name, i = ev.i, d = keep and ev.data or nil })
end

function N.sendState(game, sure)
  local m = game:pack()
  m.t, m.g, m.k = "estado", N.id, acked
  if sure then red.enviar(m) else red.enviarRapido(m) end
end

-- La partida ha acabado, o sigo por mi cuenta.
function N.finish() N.id, N.lost = nil, nil end

function N.update(dt, getGame, down)
  if not red then return end
  if not N.ready() then
    N.other = nil
    if session then
      session = nil
      if N.id and not N.lost then N.lost = "corte" H.pause() end
    end
    return
  end
  if red.sesion() ~= session then
    session = red.sesion()
    N.other, pending, N.down, downSent = nil, {}, false, false
    if N.id then
      if N.lost ~= "salio" then N.lost = "corte" H.pause() end
      red.enviar({ t = "hola", g = N.id })
    elseif N.waiting then red.enviar({ t = "quiero", v = N.waiting }) end
  end
  for m in red.mensajes() do receive(m, getGame()) end
  if not N.id or N.lost then return end
  if N.me == 2 then
    if down ~= downSent then
      downSent = down
      red.enviar({ t = "abajo", v = down })
    end
  else
    timer = timer - dt
    if timer <= 0 then
      timer = 1 / 30
      N.sendState(getGame())
    end
  end
end

return N
