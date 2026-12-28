-- Faro: puzle de luz. Pantallas, controles y guardado.
-- Reglas de la luz en motor.lua, la partida en juego.lua, el aspecto en dibujo.lua y las dos consolas en red.lua.
local M = require "motor"
local J = require "juego"
local D = require "dibujo"
local S = require "sonido"
local R = require "red"
local g = love.graphics
local W, H = 1280, 720

local pantalla, modo = "titulo", "solo"
local entrada = "teclas"        -- "tactil", "teclas" o "mando": lo último que se ha usado
local botones, foco = {}, 1
local progreso = { solo = {}, dobles = {} }
local aviso, menu = nil, false
local esc, ox, oy, lado = 1, 0, 0, 84
local reloj = 0
local vert, VH = false, 1280       -- de pie, menús y botones usan un lienzo propio de 720 x VH dentro del área segura
local ve_, vx, vy = 1, 0, 0       -- escala y rincón de ese lienzo
local A = {}

local CAPITULOS = { "Espejos", "Mezclas", "Prismas", "Lentes" }

-- Guardado -----------------------------------------------------------------

local function grupo() return modo == "solo" and "solo" or "dobles" end

local function guarda()
  local t = {}
  for k, l in pairs(progreso) do for i, v in pairs(l) do t[#t + 1] = k .. " " .. i .. " " .. v end end
  love.filesystem.write("progreso.txt", table.concat(t, "\n"))
end

local function lee()
  for k, i, v in (love.filesystem.read("progreso.txt") or ""):gmatch("(%a+) (%d+) (%d+)") do
    if progreso[k] then progreso[k][tonumber(i)] = tonumber(v) end
  end
end

-- Acciones -----------------------------------------------------------------

local function di(texto, seg) aviso = { texto = texto, t = seg or 4 } end

local function ve(p)
  if p == pantalla then return end
  pantalla, foco, menu = p, 1, false
  if p == "mapa" then
    foco = 1
    for i in ipairs(J.lista(modo)) do if not progreso[grupo()][i] then foco = i; break end end
  end
end

local function entra(m)
  modo = m
  ve("mapa")
end

-- Lo que cambia la partida pasa por aquí, venga de esta consola o de la otra.
function A.haz(q, a, quien)
  if q == "nivel" then
    if J.lista(modo)[a] then J.empieza(modo, a); pantalla = "x"; ve("juego") end
  elseif q == "mapa" then ve("mapa")
  elseif pantalla ~= "juego" then return
  elseif q == "gira" then if J.puede(a, R.activa() and quien or nil) then J.gira(a) end
  elseif q == "deshace" then J.deshace()
  elseif q == "pista" then J.daPista()
  elseif q == "reinicia" then J.empieza(modo, J.num) end
  R.estado()
end

local function haz(q, a)
  menu = false
  if modo == "red" and R.pide(q, a) then return end
  A.haz(q, a, R.yo())
end

local function toca(i, quien)
  if J.hecho or not i then return end
  if modo == "red" and R.activa() and not J.puede(i, R.yo()) then
    if J.puede(i) then J.senala(i); R.senala(i) end -- es del otro: se la señalas
    return
  end
  if quien and not J.puede(i, quien) then return end
  haz("gira", i)
end

local function siguiente()
  if J.num < #J.lista(modo) then haz("nivel", J.num + 1) else haz("mapa") end
end

local function aTitulo()
  if modo == "red" then R.pon(false) end
  modo = "solo"
  ve("titulo")
end

function A.pantalla() return pantalla end
function A.ve(p) if modo ~= "red" then modo = "red" end ve(p) end
function A.cursor() if entrada ~= "tactil" then return J.cur[1] end end
function A.llega()
  if modo == "red" then di(R.nombre() .. " ya está aquí")
  elseif pantalla ~= "titulo" then di(R.nombre() .. " quiere jugar a dobles. Está en la portada.", 7) end
end
function A.seva() if modo == "red" then di(R.nombre() .. " lo ha dejado. Puedes girar todas las piezas.", 6) end end
function A.corte() if modo == "red" then di("Se ha cortado la conexión. Mientras vuelve, puedes girar todas las piezas.", 6) end end

-- Botones ------------------------------------------------------------------

local function boton(x, y, w, h, texto, fn, op)
  local b = op or {}
  b.x, b.y, b.w, b.h, b.texto, b.fn = x, y, w, h, texto, fn
  botones[#botones + 1] = b
  return b
end

-- Los del lateral solo salen al jugar con el dedo; con teclas o mando sale la chuleta.
local function lateral()
  if vert then
    for i, v in ipairs { { "Pista", "pista" }, { "Deshacer", "deshace" }, { "Reiniciar", "reinicia" }, { "Menú", "menu" } } do
      boton(48 + (i - 1) * 168, VH - 180, 120, 120, v[1], function() if v[2] == "menu" then menu = true; foco = 1 else haz(v[2]) end end, { icono = v[2] })
    end
    return
  end
  local x, s = 1184 - lado / 2, lado + 14
  local y = 150
  for _, v in ipairs { { "Pista", "pista" }, { "Deshacer", "deshace" }, { "Reiniciar", "reinicia" } } do
    boton(x, y, lado, lado, v[1], function() haz(v[2]) end, { icono = v[2] })
    y = y + s + 26
  end
  boton(x, y, lado, lado, "Menú", function() menu = true; foco = 1 end, { icono = "menu" })
end

local function botonesVertical()
  if pantalla == "titulo" then
    local y = VH - 452
    boton(60, y, 600, 100, "Jugar solo", function() entra("solo") end)
    boton(60, y + 112, 600, 100, "A dobles en este aparato", function() entra("aqui") end)
    boton(60, y + 224, 600, 100, "Con la otra consola", function()
      if R.listo() then entra("red"); R.pon(true) else di(R.motivo()) end
    end, { sub = R.motivo(), brilla = R.otro })
    boton(60, y + 336, 600, 88, "Cómo funciona la luz", function() ve("ayuda") end)
  elseif pantalla == "ayuda" then boton(60, VH - 100, 600, 84, "Volver", function() ve("titulo") end)
  elseif pantalla == "mapa" then
    local l = J.lista(modo)
    local paso = modo == "solo" and math.min(260, (VH - 230) / 4) or 150
    for i in ipairs(l) do
      local x, y = 24 + (i - 1) % 6 * 113, 150 + math.floor((i - 1) / 6) * paso
      if modo == "solo" then y = y + 48 end
      boton(x, y, 107, modo == "solo" and math.min(paso - 60, 130) or 126, tostring(i), function() haz("nivel", i) end, { nivel = i })
    end
    boton(60, VH - 100, 600, 84, "Portada", aTitulo)
  elseif pantalla == "juego" then
    if menu then
      local y = VH / 2 - 150
      boton(90, y, 540, 100, "Seguir", function() menu = false end)
      boton(90, y + 116, 540, 100, "Reiniciar", function() haz("reinicia") end)
      boton(90, y + 232, 540, 100, "Elegir nivel", function() haz("mapa") end)
    elseif J.hecho then
      if J.t - J.tfin > .9 then
        boton(90, VH - 236, 540, 100, J.num < #J.lista(modo) and "Siguiente" or "Niveles", siguiente)
        boton(90, VH - 122, 540, 100, "Repetir", function() haz("reinicia") end)
      end
    elseif entrada == "tactil" then lateral() end
  end
end

local function hazBotones()
  botones = {}
  if vert then botonesVertical()
  elseif pantalla == "titulo" then
    boton(90, 296, 390, 76, "Jugar solo", function() entra("solo") end)
    boton(90, 384, 390, 76, "A dobles en este aparato", function() entra("aqui") end)
    boton(90, 472, 390, 76, "Con la otra consola", function()
      if R.listo() then entra("red"); R.pon(true) else di(R.motivo()) end
    end, { sub = R.motivo(), brilla = R.otro })
    boton(90, 578, 390, 64, "Cómo funciona la luz", function() ve("ayuda") end)
  elseif pantalla == "ayuda" then
    boton(1040, 36, 190, 60, "Volver", function() ve("titulo") end)
  elseif pantalla == "mapa" then
    local l = J.lista(modo)
    for i in ipairs(l) do
      local f, c = math.floor((i - 1) / 6), (i - 1) % 6
      boton(300 + c * 150, 130 + f * 138, 134, 122, tostring(i), function() haz("nivel", i) end, { nivel = i })
    end
    boton(1040, 36, 190, 60, "Portada", aTitulo)
  elseif pantalla == "juego" then
    if menu then
      boton(440, 250, 400, 72, "Seguir", function() menu = false end)
      boton(440, 336, 400, 72, "Reiniciar", function() haz("reinicia") end)
      boton(440, 422, 400, 72, "Elegir nivel", function() haz("mapa") end)
    elseif J.hecho then
      if J.t - J.tfin > .9 then
        boton(1050, 400, 210, 76, J.num < #J.lista(modo) and "Siguiente" or "Niveles", siguiente)
        boton(1050, 490, 210, 76, "Repetir", function() haz("reinicia") end)
      end
    elseif entrada == "tactil" then lateral() end
  end
  if foco > #botones then foco = math.max(1, #botones) end
end

local function mueveFoco(dx, dy)
  local a, mejor, nota = botones[foco], nil, nil
  if not a then return end
  for i, b in ipairs(botones) do
    local x, y = b.x + b.w / 2 - a.x - a.w / 2, b.y + b.h / 2 - a.y - a.h / 2
    local f, l = x * dx + y * dy, math.abs(x * dy) + math.abs(y * dx)
    if i ~= foco and f > 1 and l < f * 6 then
      local v = f + l * 2
      if not nota or v < nota then mejor, nota = i, v end
    end
  end
  if mejor then foco = mejor; S.toca("mueve") end
end

local function enTablero() return pantalla == "juego" and not menu and not J.hecho end

-- Dibujo -------------------------------------------------------------------

local function medidas()
  local w, h = g.getDimensions()
  esc = math.min(w / W, h / H)
  ox, oy = (w - W * esc) / 2, (h - H * esc) / 2
  vert = h > w * 1.15
  if vert then
    local ax, ay, aw, ah = love.window.getSafeArea()
    ve_ = math.min(aw / 720, ah / 1180, .9); VH = ah / ve_; vx, vy = ax + (aw - 720 * ve_) / 2, ay
  end
  local u = math.min(math.min(w, h) / 100, 4.2)
  lado = math.max(72, math.min(96, 16 * u / esc)) -- botones limitados para que en iPad no sean enormes
end

local ICONO = {}
function ICONO.pista(x, y, r) g.circle("line", x, y - r * .15, r * .55); g.line(x - r * .25, y + r * .75, x + r * .25, y + r * .75) end
function ICONO.deshace(x, y, r)
  g.arc("line", "open", x, y, r * .6, -math.pi * .8, math.pi * .6)
  g.polygon("fill", x - r * .95, y - r * .5, x - r * .15, y - r * .55, x - r * .55, y + r * .15)
end
function ICONO.reinicia(x, y, r)
  g.rectangle("fill", x - r * .65, y - r * .6, r * .18, r * 1.2)
  g.polygon("fill", x - r * .4, y, x + r * .6, y - r * .6, x + r * .6, y + r * .6)
end
function ICONO.menu(x, y, r) for i = -1, 1 do g.line(x - r * .6, y + i * r * .42, x + r * .6, y + i * r * .42) end end

local function dibujaBoton(b, i)
  local f = entrada ~= "tactil" and i == foco
  if b.nivel then
    local v = progreso[grupo()][b.nivel]
    D.losa(b.x, b.y, b.w, b.h, f and 1.25 or v and 1.1 or .8)
    D.fuente(44); D.texto(b.texto, b.x, b.y + 10, b.w, "center", v and 1 or .85)
    for k = 1, 3 do D.concha(b.x + b.w / 2 + (k - 2) * b.w * .23, b.y + 88, 12, (v or 0) >= k) end
  elseif b.icono then
    local cx, cy, r = b.x + b.w / 2, b.y + b.h / 2, b.w / 2
    D.ojo(cx, cy, b.w)
    g.setColor(1, .95, .82); g.setLineWidth(5); ICONO[b.icono](cx, cy, r * .5)
    D.fuente(22); D.texto(b.texto, cx - 90, b.y + b.h - 2, 180, "center", .95)
  else
    D.tabla(b.x, b.y, b.w, b.h, f and 1.35 or 1)
    if b.brilla then g.setColor(1, .85, .4, .5 + .5 * math.sin(reloj * 5)); g.setLineWidth(5); g.rectangle("line", b.x, b.y, b.w, b.h, 14) end
    if b.sub then
      D.fuente(vert and 34 or 27); D.texto(b.texto, b.x, b.y + (vert and 6 or 4), b.w, "center")
      D.fuente(vert and 24 or 18); D.texto(b.sub, b.x + 20, b.y + (vert and 54 or 41), b.w - 40, "center", .8)
    else local fu = D.fuente(vert and 36 or 29); D.texto(b.texto, b.x, b.y + (b.h - fu:getHeight()) / 2, b.w, "center") end
  end
  if f then g.setColor(1, .9, .55); g.setLineWidth(4); g.rectangle("line", b.x - 3, b.y - 3, b.w + 6, b.h + 6, 14) end
end

-- Oscurece poco a poco hacia abajo para que se lean título y botones sobre la lámina
local sombra
local function sombraAbajo(y)
  if not sombra then sombra = g.newMesh({ { 0, 0, 0, 0, 0, .03, .09, 0 }, { 1, 0, 0, 0, 0, .03, .09, 0 }, { 1, 1, 0, 0, 0, .03, .09, .8 }, { 0, 1, 0, 0, 0, .03, .09, .8 } }, "fan", "static") end
  local w, h = g.getDimensions()
  local x, abajo = -vx / ve_, (h - vy) / ve_
  g.setColor(1, 1, 1); g.draw(sombra, x, y, 0, w / ve_, 260)
  g.setColor(0, .03, .09, .8); g.rectangle("fill", x, y + 260, w / ve_, math.max(0, abajo - y - 260))
end

local function dibujaTitulo()
  if vert then
    local y = VH - 700
    sombraAbajo(y - 60)
    D.fuente(150); D.texto("Faro", 0, y - 12, 720, "center")
    D.fuente(30); D.texto("Gira los espejos y lleva la luz a los barcos", 10, y + 188, 700, "center")
    D.fuente(20); D.texto(require "version", 560, 20, 140, "right", .7)
    return
  end
  D.fuente(140); D.texto("Faro", 88, 58, 460, "left")
  D.fuente(24); D.texto("Gira los espejos y lleva la luz a los barcos", 94, 232, 500, "left", .85)
  D.fuente(20); D.texto(require "version", 94, 672, 200, "left", .6)
end

-- El mar cambia con el capítulo; a dobles, cada tres niveles
local function mar()
  if pantalla ~= "juego" then return "mar1" end
  return "mar" .. math.min(4, math.floor((J.num - 1) / (modo == "solo" and 6 or 3)) + 1)
end

local function dibujaFondo()
  local w, h = g.getDimensions()
  if pantalla == "titulo" then D.fondo("portada", w, h, vert and .93 or 1, 1)
  else D.fondo(mar(), w, h, .5, pantalla == "juego" and 1 or .7, reloj) end
end

A.filas = {
  { { k = "espejo" }, "Espejo: dobla la luz. Refleja por las dos caras." },
  { { k = "medio" }, "Espejo calado: la dobla y también la deja pasar." },
  { { k = "prisma" }, "Prisma: lo blanco entra por su cara blanca y sale en tres. Al revés, junta." },
  { { k = "lente", o = 0 }, "Lente: junta lo que le llega y lo saca por la flecha." },
  { { k = "vidrio", c = 2 }, "Vidrio: solo deja pasar su color." },
  { { k = "barco", c = 5 }, "Barco: pide justo el color de su vela, ni más ni menos." },
  { { k = "gaviota" }, "Gaviota: está dormida. Que no le dé la luz." },
  { { k = "faro", c = 1, o = 0 }, "Faro: si tiene flechas alrededor, también se gira." },
}

local function dibujaAyuda()
  if vert then
    D.fuente(44); D.texto("Cómo funciona la luz", 100, 12, 600, "center")
    D.fuente(25); D.texto("Al juntar luces, el color se aclara. No es como la pintura.", 40, 92, 640, "center", .85)
    for i, m in ipairs { { 1, 2 }, { 1, 4 }, { 2, 4 }, { 3, 4 } } do
      local x, y = 24 + (i - 1) % 2 * 342, 168 + math.floor((i - 1) / 2) * 146
      g.setColor(0, .02, .07, .6); g.rectangle("fill", x, y, 330, 134, 16)
      for k = 1, 2 do D.color(m[k], .9); g.circle("fill", x + (k == 1 and 52 or 146), y + 48, 27) end
      D.color(m[1] + m[2]); g.circle("fill", x + 264, y + 48, 34)
      D.fuente(34); D.texto("+", x + 72, y + 24, 54, "center"); D.texto("=", x + 178, y + 24, 54, "center")
      D.marcas(m[1] + m[2], m[1] + m[2], x + 264, y + 108, 9)
      D.fuente(25); D.texto(({ "Amarillo", "Rosa", "Turquesa", "Blanco" })[i], x + 26, y + 86, 190, "left", .9)
    end
    local paso = math.min(108, (VH - 110 - 470) / 8)
    for i, f in ipairs(A.filas) do
      local y = 470 + (i - .5) * paso
      f[1].o = f[1].o or 0; f[1].ang = f[1].o; f[1].x = 1
      D.pieza(f[1], 66, y, math.min(76, paso - 4), 0, reloj)
      local fu = D.fuente(24); local _, l = fu:getWrap(f[2], 580)
      D.texto(f[2], 122, y - #l * fu:getHeight() / 2, 580, "left")
    end
    return
  end
  D.fuente(48); D.texto("Cómo funciona la luz", 130, 26, 700, "left")
  D.fuente(26); D.texto("Al juntar luces, el color se aclara. No es como la pintura.", 130, 92, 900, "left", .85)
  for i, m in ipairs { { 1, 2 }, { 1, 4 }, { 2, 4 }, { 3, 4 } } do
    local x, y = 60 + (i - 1) * 300, 146
    g.setColor(0, .02, .07, .6); g.rectangle("fill", x, y, 280, 150, 16)
    for k = 1, 2 do D.color(m[k], .9); g.circle("fill", x + (k == 1 and 48 or 126), y + 60, 28) end
    D.color(m[1] + m[2]); g.circle("fill", x + 222, y + 60, 36)
    D.fuente(34); D.texto("+", x + 60, y + 36, 54, "center"); D.texto("=", x + 146, y + 36, 54, "center")
    D.marcas(m[1] + m[2], m[1] + m[2], x + 222, y + 122, 9)
    D.fuente(24); D.texto(({ "Amarillo", "Rosa", "Turquesa", "Blanco" })[i], x + 24, y + 104, 150, "left", .9)
  end
  local filas = A.filas
  for i, f in ipairs(filas) do
    local x, y = 110 + ((i - 1) % 2) * 610, 362 + math.floor((i - 1) / 2) * 96
    f[1].o = f[1].o or 0; f[1].ang = f[1].o; f[1].x = 1
    D.pieza(f[1], x, y, 76, 0, reloj)
    D.fuente(25); D.texto(f[2], x + 54, y - 34, 500, "left")
  end
end

function A.quien()                -- quién gira qué, a dobles
  local t = "Cada uno gira las piezas de su color: las redondas y rojas son de uno, y las cuadradas y azules, del otro. Las que no llevan color, de los dos."
  if modo == "red" then
    t = t .. "\n\n" .. (R.activa() and "Tú llevas las " .. (R.yo() == 1 and "rojas y redondas" or "azules y cuadradas") .. ". Si tocas una de " .. R.nombre() .. ", se la señalas."
      or "Esperando a que la otra consola elija también «Con la otra consola». Mientras, puedes practicar.")
  elseif entrada == "tactil" then t = t .. "\n\nCon el dedo podéis tocar los dos a la vez."
  else t = t .. "\n\nUno: WASD y espacio. Otro: flechas e Intro, o un mando. Con dos mandos, uno cada uno." end
  return t
end

local function dibujaMapa()
  if vert then
    D.fuente(48); D.texto(modo == "solo" and "Elige nivel" or modo == "aqui" and "A dobles aquí" or "Dos consolas", 100, 12, 560, "center")
    if modo == "solo" then
      local paso = math.min(260, (VH - 230) / 4)
      for i, c in ipairs(CAPITULOS) do D.fuente(32); D.texto(c, 28, 146 + (i - 1) * paso, 500, "left", .9) end
    else D.fuente(28); D.texto(A.quien(), 40, 480, 640, "center", .95) end
    return
  end
  D.fuente(48)
  D.texto(modo == "solo" and "Elige nivel" or modo == "aqui" and "A dobles aquí" or "Dos consolas", 130, 26, 700, "left")
  if modo == "solo" then
    for i, c in ipairs(CAPITULOS) do D.fuente(32); D.texto(c, 40, 130 + (i - 1) * 138 + 36, 230, "right", .75) end
  else
    D.fuente(26)
    D.texto(A.quien(), 90, 430, 1100, "center", .95)
  end
end

local function chuleta()
  local t = entrada == "mando" and { { "A", "girar" }, { "Y", "pista" }, { "B", "deshacer" }, { "Start", "menú" } }
    or modo == "aqui" and { { "Espacio", "girar (1)" }, { "Intro", "girar (2)" }, { "H", "pista" }, { "X", "deshacer" }, { "R", "reiniciar" }, { "Esc", "menú" } }
    or { { "Espacio", "girar" }, { "H", "pista" }, { "X", "deshacer" }, { "R", "reiniciar" }, { "Esc", "menú" } }
  for i, v in ipairs(t) do
    local y = 130 + (i - 1) * 76
    D.fuente(27); D.texto(v[1], 1100, y, 170, "center", .95)
    D.fuente(22); D.texto(v[2], 1100, y + 30, 170, "center", .6)
  end
end

-- Lo que rodea al tablero con el aparato de pie: el tablero queda en una franja en el centro.
local function lienzo(v) g.pop(); g.push(); if v then g.translate(vx, vy); g.scale(ve_) else g.translate(ox, oy); g.scale(esc) end end
function A.rotulosVertical()
  lienzo(true)
  local abajo = (oy + H * esc - vy) / ve_          -- donde acaba el tablero
  if menu then
    D.gris(0, .7); g.rectangle("fill", -2000, -2000, 6000, 6000)
    D.fuente(76); D.texto("Menú", 0, VH / 2 - 290, 720, "center", 1)
    return
  end
  D.fuente(40); D.texto(J.num .. ". " .. J.def.nombre, 100, 14, 590, "center")
  D.fuente(28); D.texto("Giros " .. J.toques .. "  ·  mejor " .. J.def.toques, 100, 78, 590, "center", .9)
  if modo == "red" and R.activa() then
    g.setColor(D.DUENO[R.yo()]); D.fuente(30); g.printf("Llevas las " .. (R.yo() == 1 and "rojas" or "azules"), 0, 134, 720, "center")
  end
  if J.hecho then
    if J.t - J.tfin > .9 then
      for k = 1, 3 do D.concha(360 + (k - 2) * 90, 180, 36, J.conchas >= k) end
      D.fuente(50); D.texto("¡Todos a salvo!", 0, 226, 720, "center", 1)
      D.fuente(28)
      D.texto(J.conchas == 3 and "Con menos giros es imposible" or J.ayudado and "Con pista, dos conchas como mucho" or "Se puede con " .. J.def.toques .. " giros", 20, 300, 680, "center", .85)
    end
  elseif J.def.texto then D.fuente(30); D.texto(J.def.texto, 40, abajo + 16, 640, "center") end
end

local function dibujaJuego()
  local dobles = modo ~= "solo"
  local cur = {}
  if entrada ~= "tactil" then
    if modo == "solo" then cur[1] = { i = J.cur[1] }
    elseif modo == "red" then cur[1] = { i = J.cur[1], q = R.activa() and R.yo() or 1 }
    else cur[1], cur[2] = { i = J.cur[1], q = 1 }, { i = J.cur[2], q = 2 } end
  end
  if R.activa() and R.cursor then cur[#cur + 1] = { i = R.cursor, q = 3 - R.yo(), a = .6 } end
  D.tablero(J, { dobles = dobles, cursores = cur })

  if vert then return A.rotulosVertical() end
  D.fuente(34); D.texto(J.num .. ". " .. J.def.nombre, 160, 20, 460, "left")
  local quienes = modo == "red" and R.activa() and ("Llevas las " .. (R.yo() == 1 and "rojas" or "azules")) or ""
  if quienes ~= "" then g.setColor(D.DUENO[R.yo()]); D.fuente(26); g.printf(quienes, 560, 25, 260, "center") end
  D.fuente(26)
  D.texto("Giros " .. J.toques .. "  ·  mejor " .. J.def.toques, 712, 25, 310, "right", .9)

  if J.hecho then
    if J.t - J.tfin > .9 then
      for k = 1, 3 do D.concha(1155 + (k - 2) * 66, 196, 28, J.conchas >= k) end
      D.fuente(30); D.texto("¡Todos a salvo!", 1035, 240, 240, "center", 1)
      D.fuente(23)
      D.texto(J.conchas == 3 and "Con menos giros es imposible" or J.ayudado and "Con pista, dos conchas como mucho" or "Se puede con " .. J.def.toques .. " giros", 1045, 288, 220, "center", .85)
    end
  elseif J.def.texto then
    D.fuente(26); D.texto(J.def.texto, 90, 674, 1000, "center")
  end
  if not J.hecho and not menu and entrada ~= "tactil" then chuleta() end
  if menu then
    D.gris(0, .7); g.rectangle("fill", -2000, -2000, 6000, 6000)
    D.fuente(60); D.texto("Menú", 0, 150, W, "center", 1)
  end
end

function love.draw()
  medidas()
  dibujaFondo()
  g.push(); lienzo(vert and pantalla ~= "juego")
  if pantalla == "titulo" then dibujaTitulo() elseif pantalla == "ayuda" then dibujaAyuda()
  elseif pantalla == "mapa" then dibujaMapa() elseif pantalla == "juego" then dibujaJuego() end
  if vert then lienzo(true) end
  for i, b in ipairs(botones) do dibujaBoton(b, i) end
  if aviso and vert then
    local fu = D.fuente(30)
    local _, l = fu:getWrap(aviso.texto, 580)
    local a, y = math.min(1, aviso.t * 2), pantalla == "titulo" and 130 or 110
    D.gris(.95, a); g.rectangle("fill", 40, y, 640, #l * fu:getHeight() + 28, 29)
    D.gris(.1, a); g.printf(aviso.texto, 70, y + 14, 580, "center")
  elseif aviso then
    local fu = D.fuente(28)
    local w = fu:getWidth(aviso.texto) + 60
    local a = math.min(1, aviso.t * 2)
    D.gris(.95, a); g.rectangle("fill", W / 2 - w / 2, 92, w, 58, 29)
    D.gris(.1, a); g.printf(aviso.texto, 0, 100, W, "center")
  end
  g.pop()
end

-- LÖVE ---------------------------------------------------------------------

function love.load()
  g.setBackgroundColor(.02, .04, .09)
  local so = love.system.getOS()
  if so == "iOS" or so == "Android" then entrada = "tactil" end
  lee(); S.carga(); D.carga(); R.conecta(J, A)
  medidas(); hazBotones()
end

local dondeStick = {}
local guardadoDe

function love.update(dt)
  dt = math.min(dt, .05)
  reloj = reloj + dt
  R.actualiza(dt)
  if pantalla == "juego" then
    J.actualiza(dt)
    if J.hecho and guardadoDe ~= J.n then
      guardadoDe = J.n
      local p = progreso[grupo()]
      if (p[J.num] or 0) < J.conchas then p[J.num] = J.conchas; guarda() end
      foco = 1
    end
  end
  for i = 1, #J.avisos do S.toca(J.avisos[i][1], J.avisos[i][2]); J.avisos[i] = nil end
  if aviso then aviso.t = aviso.t - dt; if aviso.t <= 0 then aviso = nil end end
  hazBotones()
end

-- Dedo y ratón
local function pulsa(x, y)
  entrada = "tactil"
  local bx, by = (x - ox) / esc, (y - oy) / esc
  if vert then bx, by = (x - vx) / ve_, (y - vy) / ve_ end
  x, y = (x - ox) / esc, (y - oy) / esc
  for _, b in ipairs(botones) do
    if bx >= b.x - 6 and bx <= b.x + b.w + 6 and by >= b.y - 6 and by <= b.y + b.h + 6 then S.toca("mueve"); b.fn(); hazBotones(); return end
  end
  if enTablero() then
    -- La pieza más cercana al dedo, con algo de margen
    local mejor, nota
    for i, p in ipairs(J.n.piezas) do
      if J.puede(i) then
        local px, py, c = D.centro(J.n, p)
        local d = math.max(math.abs(px - x), math.abs(py - y)) / c
        if d < .7 and (not nota or d < nota) then mejor, nota = i, d end
      end
    end
    if mejor then J.cur[1] = mejor; toca(mejor) end
  end
end

function love.touchpressed(_, x, y) pulsa(x, y) end
function love.mousepressed(x, y, b, esTacto) if b == 1 and not esTacto then pulsa(x, y) end end

-- Teclas y mando acaban en lo mismo: mover, girar y órdenes. `q` es el jugador 1 o 2.
local function mover(dx, dy, q)
  if enTablero() then
    if modo == "aqui" then J.mueve(q, dx, dy, q) else J.mueve(1, dx, dy) end
  else mueveFoco(dx, dy) end
end

local function aceptar(q)
  if enTablero() then
    if modo == "aqui" then toca(J.cur[q], q) else toca(J.cur[1]) end
  elseif botones[foco] then S.toca("mueve"); botones[foco].fn() end
end

local function atras()
  if pantalla == "juego" then menu = not menu and not J.hecho; foco = 1; if J.hecho then haz("mapa") end
  elseif pantalla == "mapa" then aTitulo()
  elseif pantalla == "ayuda" then ve("titulo") end
end

local MUEVE = { left = { -1, 0, 2 }, right = { 1, 0, 2 }, up = { 0, -1, 2 }, down = { 0, 1, 2 },
  a = { -1, 0, 1 }, d = { 1, 0, 1 }, w = { 0, -1, 1 }, s = { 0, 1, 1 } }

function love.keypressed(k)
  if love.keyboard.isDown("lgui", "rgui") then return end
  entrada = "teclas"
  hazBotones()
  local m = MUEVE[k]
  if m then mover(m[1], m[2], m[3])
  elseif k == "space" or k == "z" then aceptar(1)
  elseif k == "return" or k == "kpenter" then aceptar(2)
  elseif k == "escape" or k == "p" then atras()
  elseif enTablero() then
    if k == "h" then haz("pista") elseif k == "x" or k == "backspace" then haz("deshace") elseif k == "r" then haz("reinicia") end
  end
  hazBotones()
end

local function jugadorDe(joy)
  local n = 0
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() then n = n + 1; if j == joy and n == 1 and love.joystick.getJoystickCount() > 1 then return 1 end end
  end
  return 2
end

function love.gamepadpressed(joy, b)
  entrada = "mando"
  hazBotones()
  local q = jugadorDe(joy)
  if b == "dpleft" then mover(-1, 0, q) elseif b == "dpright" then mover(1, 0, q)
  elseif b == "dpup" then mover(0, -1, q) elseif b == "dpdown" then mover(0, 1, q)
  elseif b == "a" then aceptar(q)
  elseif b == "start" then atras()
  elseif b == "b" then if enTablero() then haz("deshace") else atras() end
  elseif b == "y" and enTablero() then haz("pista") end
  hazBotones()
end

function love.gamepadaxis(joy, eje, v)
  if eje ~= "leftx" and eje ~= "lefty" then return end
  local id = joy:getID() .. eje
  if math.abs(v) < .35 then dondeStick[id] = nil
  elseif math.abs(v) > .6 and not dondeStick[id] then
    dondeStick[id], entrada = true, "mando"
    hazBotones()
    local s = v > 0 and 1 or -1
    if eje == "leftx" then mover(s, 0, jugadorDe(joy)) else mover(0, s, jugadorDe(joy)) end
  end
end
