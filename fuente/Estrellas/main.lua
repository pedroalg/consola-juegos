-- Estrellas: juego mínimo para dos consolas, y ejemplo de uso de consola.red.
-- Manda el anfitrión: decide dónde sale la estrella, quién la coge y quién
-- gana. La otra consola solo envía dónde está su jugador y dibuja lo que recibe.

local hayRed, red = pcall(require, "consola.red")
if not hayRed then red = nil end -- consola antigua u ordenador: solo práctica

local W, H = 1280, 720
local META, RADIO, VEL = 10, 34, 430
local COLORES = { { 1, 0.72, 0.2 }, { 0.35, 0.8, 1 } }

local jug = { { x = 340, y = 400 }, { x = 940, y = 400 } }
local estrella = { x = 640, y = 360 }
local puntos = { 0, 0 }
local ganador = 0
local yo = 1            -- 1 = anfitrión o práctica, 2 = la otra consola
local dos = false       -- jugando los dos de verdad
local sesion = -1
local reloj, espera = 0, 0
local chispas = {}
local pausa = false
local fuenteS, fuenteM, fuenteL, pitido

-- Pantalla y controles -----------------------------------------------------

local esc, ox, oy = 1, 0, 0
local mostrarPad = false
local dedos = {}        -- id -> "stick" | "boton"
local stick = { x = 0, y = 0 }
local pad = {}

local function esMovil()
  local so = love.system.getOS()
  return so == "iOS" or so == "Android"
end

local function medidas()
  local w, h = love.graphics.getDimensions()
  esc = math.min(w / W, h / H)
  ox, oy = (w - W * esc) / 2, (h - H * esc) / 2
  local u = math.min(math.min(w, h) / 100, 4.2)
  local sx, sy, sw, sh = love.window.getSafeArea()
  pad.r = 13 * u
  pad.x, pad.y = sx + 20 * u, sy + sh - 20 * u
  pad.br = 8 * u
  pad.bx, pad.by = sx + sw - 16 * u, sy + sh - 16 * u
end

local function direccion()
  local k = love.keyboard.isDown
  local x, y = 0, 0
  if k("left", "a") then x = x - 1 end
  if k("right", "d") then x = x + 1 end
  if k("up", "w") then y = y - 1 end
  if k("down", "s") then y = y + 1 end
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() then
      local ax, ay = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
      if ax * ax + ay * ay > 0.06 then x, y = x + ax, y + ay end
      if j:isGamepadDown("dpleft") then x = x - 1 end
      if j:isGamepadDown("dpright") then x = x + 1 end
      if j:isGamepadDown("dpup") then y = y - 1 end
      if j:isGamepadDown("dpdown") then y = y + 1 end
    end
  end
  x, y = x + stick.x, y + stick.y
  local d = math.sqrt(x * x + y * y)
  if d > 1 then x, y = x / d, y / d end
  return x, y
end

-- Partida (solo la decide el anfitrión) --------------------------------------

local function nuevaEstrella()
  repeat
    estrella.x, estrella.y = love.math.random(90, W - 90), love.math.random(150, H - 90)
    local lejos = true
    for i = 1, dos and 2 or 1 do
      local dx, dy = jug[i].x - estrella.x, jug[i].y - estrella.y
      if dx * dx + dy * dy < 200 * 200 then lejos = false end
    end
  until lejos
end

local function celebrar(x, y, quien)
  for _ = 1, 14 do
    local a, v = love.math.random() * 2 * math.pi, love.math.random(80, 320)
    chispas[#chispas + 1] = { x = x, y = y, vx = math.cos(a) * v, vy = math.sin(a) * v, t = 0.6, c = COLORES[quien] }
  end
  pitido:stop()
  pitido:setPitch(quien == 1 and 1 or 1.25)
  pitido:play()
end

local function empezar()
  puntos[1], puntos[2], ganador = 0, 0, 0
  nuevaEstrella()
end

local function otraVez()
  if ganador == 0 then return end
  if dos and yo == 2 then
    red.enviar({ t = "revancha" }) -- que no se pierda: mensaje seguro
  else
    empezar()
  end
end

local function anfitrion()
  if ganador > 0 then return end
  for i = 1, dos and 2 or 1 do
    local dx, dy = jug[i].x - estrella.x, jug[i].y - estrella.y
    if dx * dx + dy * dy < (RADIO + 26) ^ 2 then
      puntos[i] = puntos[i] + 1
      celebrar(estrella.x, estrella.y, i)
      if dos then red.enviar({ t = "coge", quien = i, x = estrella.x, y = estrella.y }) end
      if puntos[i] >= META then ganador = i end
      nuevaEstrella()
      return
    end
  end
end

-- Red --------------------------------------------------------------------

local function recibir()
  for m in red.mensajes() do
    -- Lo que llega viene de fuera: se comprueba antes de usarlo.
    if type(m) == "table" then
      if m.t == "pos" and tonumber(m.x) and tonumber(m.y) then
        local otro = jug[3 - yo]
        otro.dx, otro.dy = m.x, m.y
        if yo == 2 and tonumber(m.ex) and tonumber(m.ey) then
          estrella.x, estrella.y = m.ex, m.ey
          puntos[1], puntos[2] = tonumber(m.p1) or 0, tonumber(m.p2) or 0
          ganador = (m.g == 1 or m.g == 2) and m.g or 0
        end
      elseif m.t == "coge" and yo == 2 and (m.quien == 1 or m.quien == 2) then
        celebrar(tonumber(m.x) or 0, tonumber(m.y) or 0, m.quien)
      elseif m.t == "revancha" and yo == 1 and ganador > 0 then
        empezar()
      end
    end
  end
end

local function actualizarRed(dt)
  local listo = red.listo()
  if listo and red.sesion() ~= sesion then
    -- Acaban de juntarse (o de volver tras un corte): partida nueva.
    sesion = red.sesion()
    yo = red.anfitrion() and 1 or 2
    dos, pausa = true, false
    jug[1].x, jug[1].y, jug[2].x, jug[2].y = 340, 400, 940, 400
    jug[1].dx, jug[2].dx = nil, nil
    empezar()
  elseif not listo and dos then
    dos, yo = false, 1
    empezar()
  end
  if not dos then return end

  recibir()
  espera = espera - dt
  if espera <= 0 then
    espera = 1 / 30
    local m = { t = "pos", x = math.floor(jug[yo].x), y = math.floor(jug[yo].y) }
    if yo == 1 then
      m.ex, m.ey, m.p1, m.p2, m.g = estrella.x, estrella.y, puntos[1], puntos[2], ganador
    end
    red.enviarRapido(m) -- si se pierde uno, el siguiente trae todo
  end
end

-- LÖVE -------------------------------------------------------------------

function love.load()
  love.graphics.setBackgroundColor(0.06, 0.06, 0.14)
  fuenteS, fuenteM, fuenteL = love.graphics.newFont(24), love.graphics.newFont(36), love.graphics.newFont(72)
  mostrarPad = esMovil()
  local n = 5000
  local d = love.sound.newSoundData(n, 44100, 16, 1)
  for i = 0, n - 1 do
    d:setSample(i, math.sin(i * 2 * math.pi * (i < 1800 and 660 or 990) / 44100) * 0.25 * (1 - i / n))
  end
  pitido = love.audio.newSource(d)
  medidas()
  empezar()
end

function love.update(dt)
  dt = math.min(dt, 0.05)
  reloj = reloj + dt
  if red then actualizarRed(dt) end
  if pausa and not dos then return end -- a dobles no se para: la otra sigue

  if ganador == 0 then
    local x, y = direccion()
    local p = jug[yo]
    p.x = math.max(RADIO, math.min(W - RADIO, p.x + x * VEL * dt))
    p.y = math.max(100 + RADIO, math.min(H - RADIO, p.y + y * VEL * dt))
  end
  if dos then
    -- Suaviza al otro jugador entre un mensaje y el siguiente.
    local o = jug[3 - yo]
    if o.dx then
      local f = 1 - math.exp(-22 * dt)
      o.x, o.y = o.x + (o.dx - o.x) * f, o.y + (o.dy - o.y) * f
    end
  end
  if yo == 1 then anfitrion() end

  for i = #chispas, 1, -1 do
    local c = chispas[i]
    c.t, c.x, c.y = c.t - dt, c.x + c.vx * dt, c.y + c.vy * dt
    if c.t <= 0 then table.remove(chispas, i) end
  end
end

local function dibujarEstrella(x, y, r, giro)
  local interior = {}
  for i = 0, 4 do
    local a = giro + i * 2 * math.pi / 5
    local b, c = a + math.pi / 5, a - math.pi / 5
    local x2, y2 = x + math.cos(b) * r * 0.5, y + math.sin(b) * r * 0.5
    love.graphics.polygon("fill", x + math.cos(a) * r, y + math.sin(a) * r,
      x2, y2, x + math.cos(c) * r * 0.5, y + math.sin(c) * r * 0.5)
    interior[#interior + 1], interior[#interior + 2] = x2, y2
  end
  love.graphics.polygon("fill", interior)
end

local function dibujarJugador(i)
  local p, c = jug[i], COLORES[i]
  love.graphics.setColor(0, 0, 0, 0.3)
  love.graphics.ellipse("fill", p.x, p.y + RADIO, RADIO * 0.9, 9)
  love.graphics.setColor(c)
  love.graphics.circle("fill", p.x, p.y, RADIO)
  local dx, dy = estrella.x - p.x, estrella.y - p.y
  local d = math.max(1, math.sqrt(dx * dx + dy * dy))
  for lado = -1, 1, 2 do
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("fill", p.x + lado * 12, p.y - 6, 10)
    love.graphics.setColor(0.08, 0.08, 0.16)
    love.graphics.circle("fill", p.x + lado * 12 + dx / d * 4, p.y - 6 + dy / d * 4, 5)
  end
  if dos and i == yo then
    love.graphics.setFont(fuenteS)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.printf("Tú", p.x - 60, p.y - RADIO - 36, 120, "center")
  end
end

local MOTIVOS = {
  ["sin conexion"] = "Practicando. Para jugar a dobles, conecta otra consola desde los cartuchos.",
  ["fuera"] = "Practicando. Esperando a que la otra consola abra Estrellas.",
  ["otro juego"] = "Practicando. La otra consola está en otro juego.",
  ["otra version"] = "La otra consola tiene otra versión de Estrellas. Actualiza las dos.",
}

local function estadoRed()
  if not red then return "Practicando. Esta versión de la Consola no tiene juego en red." end
  if dos then
    return string.format("Con %s  ·  %d ms", red.nombre() or "la otra consola", red.ping() or 0)
  end
  if red.estado() == "reconectando" then return "Se ha cortado la conexión. Reconectando…" end
  local _, motivo = red.listo()
  return MOTIVOS[motivo] or ""
end

function love.draw()
  medidas()
  love.graphics.push()
  love.graphics.translate(ox, oy)
  love.graphics.scale(esc)

  love.graphics.setColor(0.11, 0.12, 0.25)
  love.graphics.rectangle("fill", 0, 100, W, H - 100, 28)
  love.graphics.setColor(1, 1, 1, 0.05)
  for i = 0, 40 do
    love.graphics.circle("fill", (i * 397) % W, 110 + (i * 211) % (H - 120), 3)
  end

  love.graphics.setColor(1, 0.9, 0.35)
  dibujarEstrella(estrella.x, estrella.y, 34 + math.sin(reloj * 5) * 3, reloj)
  if dos then dibujarJugador(3 - yo) end
  dibujarJugador(yo)
  for _, c in ipairs(chispas) do
    love.graphics.setColor(c.c[1], c.c[2], c.c[3], c.t / 0.6)
    love.graphics.circle("fill", c.x, c.y, 7)
  end

  love.graphics.setFont(fuenteL)
  love.graphics.setColor(COLORES[1])
  love.graphics.printf(puntos[1], W / 2 - 220, 8, 180, "right")
  if dos then
    love.graphics.setColor(COLORES[2])
    love.graphics.printf(puntos[2], W / 2 + 40, 8, 180, "left")
  end
  love.graphics.setFont(fuenteS)
  love.graphics.setColor(1, 1, 1, 0.75)
  love.graphics.printf(estadoRed(), 0, H - 44, W, "center")

  if ganador > 0 or (pausa and not dos) then
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", 0, 100, W, H - 100, 28)
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(fuenteL)
    local titulo = "Pausa"
    if ganador > 0 then titulo = (not dos or ganador == yo) and "¡Has ganado!" or "Ha ganado la otra consola" end
    love.graphics.printf(titulo, 0, 270, W, "center")
    love.graphics.setFont(fuenteM)
    love.graphics.printf(mostrarPad and "Toca el botón para seguir" or "Pulsa espacio o A para seguir", 0, 380, W, "center")
  end
  love.graphics.pop()

  if mostrarPad then
    love.graphics.setColor(1, 1, 1, 0.14)
    love.graphics.circle("fill", pad.x, pad.y, pad.r)
    love.graphics.setColor(1, 1, 1, 0.35)
    love.graphics.circle("fill", pad.x + stick.x * pad.r * 0.6, pad.y + stick.y * pad.r * 0.6, pad.r * 0.45)
    if ganador > 0 or pausa then
      love.graphics.setColor(1, 0.9, 0.35, 0.7)
      love.graphics.circle("fill", pad.bx, pad.by, pad.br)
    end
  end
end

local function accion()
  if pausa then pausa = false else otraVez() end
end

function love.keypressed(k)
  mostrarPad = false
  if k == "space" or k == "z" or k == "return" then accion()
  elseif k == "escape" or k == "p" then pausa = not pausa end
end

function love.gamepadpressed(_, b)
  mostrarPad = false
  if b == "a" then accion() elseif b == "start" then pausa = not pausa end
end

local function moverStick(x, y)
  local dx, dy = (x - pad.x) / pad.r, (y - pad.y) / pad.r
  local d = math.max(1, math.sqrt(dx * dx + dy * dy))
  stick.x, stick.y = dx / d, dy / d
end

function love.touchpressed(id, x, y)
  mostrarPad = true
  local w = love.graphics.getWidth()
  if x < w / 2 then
    dedos[id] = "stick"
    moverStick(x, y)
  else
    dedos[id] = "boton"
    local dx, dy = x - pad.bx, y - pad.by
    if dx * dx + dy * dy < (pad.br * 1.5) ^ 2 then accion() end
  end
end

function love.touchmoved(id, x, y)
  if dedos[id] == "stick" then moverStick(x, y) end
end

function love.touchreleased(id)
  if dedos[id] == "stick" then stick.x, stick.y = 0, 0 end
  dedos[id] = nil
end

function love.focus(f)
  if not f then pausa, stick.x, stick.y = true, 0, 0 end
end

function love.visible(v)
  if not v then pausa = true end
end
