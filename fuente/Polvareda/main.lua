-- Polvareda: carreras de todoterrenos. Menús, controles y marcador.
local C, Mu, P, S = require 'carrera', require 'mundo', require 'pista', require 'sonido'
local R = require 'red'
local lg = love.graphics
local floor, min, max, abs, sin, pi = math.floor, math.min, math.max, math.abs, math.sin, math.pi
local VERSION = require 'version'
local J = {pantalla = 'portada', t = 0}

-- Ajustes y récords ----------------------------------------------------------
local FABRICA = {velocidad = 5, giro = 5, derrape = 5, saltos = 5, zoom = 5, camara = 1, auto = 0, musica = 1, nivel = 2, vueltas = 3, circuito = 1, modo = 1, coche = 1}
local aj, mejorVuelta, mejores = {}, nil, {}
local MODOS = {'En equipo', 'Todos contra todos', 'Solo los dos', 'Un jugador'}
local CLAVE = {'equipo', 'todos', 'duelo'}
local elegido                                   -- lo que ha elegido la anfitriona (solo en la invitada)
local manejoRed                                 -- en una carrera de dobles manda el manejo de la anfitriona
local function invitada() return R.listo() and not R.anfitrion() and elegido ~= nil and elegido.modo < 4 end
local function eleccion() return invitada() and elegido or aj end
local function aplica()
  C.ajusta(manejoRed or aj); C.nivel = C.NIVELES[aj.nivel]
  Mu.zoom, Mu.modo, S.musica = aj.zoom, aj.camara, aj.musica == 1
end
local function guarda()
  local t = {}
  for k in pairs(FABRICA) do t[#t + 1] = k .. '=' .. aj[k] end
  mejores[P.d.id] = mejorVuelta
  for id, v in pairs(mejores) do t[#t + 1] = 'mejor_' .. id .. '=' .. v end
  love.filesystem.write('ajustes.txt', table.concat(t, '\n'))
end
local LIM = {velocidad = {1, 9}, giro = {1, 9}, derrape = {1, 9}, saltos = {1, 9}, zoom = {1, 9}, camara = {1, 2}, auto = {0, 1}, musica = {0, 1}, nivel = {1, 3}, vueltas = {1, 9}, circuito = {1, #P.lista}, modo = {1, 4}, coche = {1, #C.MODELOS}}
local function lee()
  for k, v in pairs(FABRICA) do aj[k] = v end
  local s = love.filesystem.read('ajustes.txt') or ''
  for k, v in s:gmatch('([%w_]+)=([%d%.]+)') do
    v = tonumber(v)
    if k == 'mejor' then mejores.canon = mejores.canon or v              -- versiones 0.1 y 0.2
    elseif k:sub(1, 6) == 'mejor_' then mejores[k:sub(7)] = v
    elseif v and LIM[k] then aj[k] = max(LIM[k][1], min(LIM[k][2], floor(v))) end
  end
end

-- Textos ---------------------------------------------------------------------
local fuentes = {}
local E, OX, OY, W, H = 1, 0, 0, 1280, 720      -- unidades de 720 de alto que ocupan todo el ancho
local function F(n)
  local r = max(6, floor(n * E + .5))
  if not fuentes[r] then fuentes[r] = lg.newFont('font/baloo2-bold.ttf', r) end
  return fuentes[r]
end
-- texto nítido: se dibuja en puntos de pantalla
local function texto(s, x, y, n, col, al, borde)
  local f = F(n)
  s = tostring(s)
  local w, h = f:getWidth(s), f:getHeight()
  local px, py = OX + x * E, OY + y * E - h * .5
  if al == 'c' then px = px - w / 2 elseif al == 'd' then px = px - w end
  lg.push(); lg.origin(); lg.setFont(f)
  px, py = floor(px + .5), floor(py + .5)
  if borde then
    local b = max(1, n * E * borde)
    lg.setColor(.09, .06, .05, col[4] or 1)
    for i = 0, 11 do local a = i * pi / 6; lg.print(s, px + math.cos(a) * b, py + math.sin(a) * b) end
    lg.print(s, px, py + b * 1.7)
  end
  lg.setColor(col); lg.print(s, px, py)
  lg.pop()
  return w / E
end
local vert = false                              -- menú con el aparato de pie: columna de 540 de ancho
local function mide()
  local w, h = lg.getDimensions()
  local sx, sy, sw, sh = love.window.getSafeArea()
  vert = h > w * 1.15 and J.pantalla ~= 'carrera'
  E = min(sh / 720, sw / 1000)
  if vert then E = min(sw / 540, sh / 930) end
  OX, OY, W, H = sx, sy, sw / E, sh / E
end
local BLANCO, AMAR, GRIS, ROJO, AZUL = {1, 1, 1}, {1, .82, .22}, {.80, .76, .72}, {.93, .24, .16}, {.35, .80, 1}
local function tiempo(t)
  if not t then return '-' end
  local d = floor(t * 10 + .5)
  return string.format('%d:%02d.%d', floor(d / 600), floor(d / 10) % 60, d % 10)
end
local function panel(x, y, w, h, a) lg.setColor(.10, .065, .05, a or .78); lg.rectangle('fill', x, y, w, h, 18); lg.setColor(1, 1, 1, .10); lg.setLineWidth(2); lg.rectangle('line', x, y, w, h, 18) end

-- Controles ------------------------------------------------------------------
local movil = false
local tactil = false                          -- botones táctiles a la vista
local dedos, stick = {}, {x = 0, y = 0}
local pad = {}
local function colocaPad()
  local w, h = lg.getDimensions()
  local sx, sy, sw, sh = love.window.getSafeArea()
  local u = min(min(w, h) / 100, 4.2)
  pad.u = u
  pad.sr = 13 * u
  pad.sx, pad.sy = sx + 22 * u, sy + sh - 22 * u
  pad.ar, pad.br, pad.pr = 10.5 * u, 8.5 * u, 5 * u
  pad.ax, pad.ay = sx + sw - 17 * u, sy + sh - 17 * u
  pad.bx, pad.by = pad.ax - 7 * u, pad.ay - 23 * u
  pad.px, pad.py = sx + sw - 8 * u, sy + 8 * u
end
local function tocaBoton(x, y)
  local da = ((x - pad.ax) ^ 2 + (y - pad.ay) ^ 2) ^ .5 / pad.ar
  local db = ((x - pad.bx) ^ 2 + (y - pad.by) ^ 2) ^ .5 / pad.br
  return da < 1.45 and da <= db + .25, db < 1.35 and db <= da + .25
end
local dedoA, dedoB = false, false
local function repasaDedos()
  local a, b = false, false
  for _, d in pairs(dedos) do
    if d.tipo == 'boton' then
      local qa, qb = tocaBoton(d.x, d.y)
      -- un solo pulgar puede rodar de A a B sin soltar el gas
      if qa then d.gas = true elseif not qb then d.gas = false end
      a = a or d.gas; b = b or qb
    end
  end
  if b and not dedoB and J.pantalla == 'carrera' then C.usaNitro(C.yo) end
  dedoA, dedoB = a, b
end
local function leeMandos()
  local k = love.keyboard.isDown
  local x, gas, fre = 0, false, false
  if k('left', 'a') then x = x - 1 end
  if k('right', 'd') then x = x + 1 end
  if k('up', 'w', 'z', 'space') then gas = true end
  if k('down', 's') then fre = true end
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() then
      local ax, ay = j:getGamepadAxis 'leftx', j:getGamepadAxis 'lefty'
      if abs(ax) > .15 then x = x + (ax > 0 and 1 or -1) * min(1, (abs(ax) - .15) / .7) end
      if j:isGamepadDown 'dpleft' then x = x - 1 end
      if j:isGamepadDown 'dpright' then x = x + 1 end
      if j:isGamepadDown('a', 'dpup') or j:getGamepadAxis 'triggerright' > .3 then gas = true end
      if j:isGamepadDown 'dpdown' or j:getGamepadAxis 'triggerleft' > .3 or ay > .85 then fre = true end
    end
  end
  if tactil then
    local sx = stick.x
    if abs(sx) > .12 then x = x + (sx > 0 and 1 or -1) * min(1, (abs(sx) - .12) / .62) end
    if stick.y > .72 then fre = true end
    if dedoA then gas = true end
  end
  if aj.auto == 1 then gas, fre = not (fre or gas), fre or gas end    -- automático: A pasa a ser el freno
  if fre then gas = false end
  local c = C.yo
  c.mando, c.gas, c.freno = max(-1, min(1, x)), gas and 1 or 0, fre and 1 or 0
end

-- Avisos en pantalla -----------------------------------------------------------
local carteles = {}
local function anuncia(s, col, n) carteles[#carteles + 1] = {s = s, t = 0, c = col or BLANCO, n = n or 54}; if #carteles > 2 then table.remove(carteles, 1) end end

-- Partida ----------------------------------------------------------------------
local record = false
local pendiente                                  -- cuenta atrás para cargar el circuito que se está eligiendo
local function ponCircuito()
  pendiente = nil
  local i = eleccion().circuito
  if P.i == i then return end
  P.carga(i); Mu.circuito(); mejorVuelta = mejores[P.d.id]
end
local function empieza(demo)
  C.nombre = nil
  ponCircuito()
  R.dentro, manejoRed = false, nil
  C.ajusta(aj); C.nueva{nivel = aj.nivel, vueltas = aj.vueltas, demo = demo, coche = aj.coche}
  Mu.limpia(); Mu.modo = demo and 1 or aj.camara
  carteles = {}; record = false
  if demo then for _ = 1, 40 do C.paso(1 / 60) end C.avisos = {} end
  Mu.sigue(C.yo, 0, true)
end
-- Dobles: la anfitriona propone ('prepara'), la invitada carga el circuito y contesta ('lista'), y salen las dos ('ya')
local esperaT = 0
local function montaRed(m)
  local host = R.anfitrion()
  esperaT = 0
  if P.i ~= m.circuito then pendiente = nil; P.carga(m.circuito); Mu.circuito(); mejorVuelta = mejores[P.d.id] end
  manejoRed = m.manejo; C.ajusta(manejoRed)
  local rem = {}
  for _, id in ipairs(m.orden) do rem[id] = host and id == 7 or not host and id ~= 7 end
  C.nueva{nivel = m.nivel, vueltas = m.vueltas, orden = m.orden, yo = host and 1 or 7, remotos = rem, modo = CLAVE[m.modo], coche = m.coche, coche2 = aj.coche}
  C.nombre = {[1] = host and 'Tú' or R.nombre(), [7] = host and R.nombre() or 'Tú'}
  R.carrera, R.dentro = m.n, true
  Mu.limpia(); Mu.modo = aj.camara; carteles = {}; record = false
  Mu.sigue(C.yo, 0, true); S.calla()
  J.pantalla = 'espera'
end
local function sale() J.pantalla = 'carrera'; S.menu(false) end
local numero_ = 0
local function correRed()
  numero_ = numero_ + 1
  local a, b = 1, 7
  if numero_ % 2 == 0 then a, b = b, a end       -- se turnan para salir el último
  local m = {t = 'prepara', n = numero_ + 1000 * love.math.random(1, 900), circuito = aj.circuito, nivel = aj.nivel, vueltas = aj.vueltas, modo = aj.modo, coche = aj.coche,
    orden = aj.modo == 3 and {a, b} or {2, 3, 4, 5, a, b}, manejo = {velocidad = aj.velocidad, giro = aj.giro, derrape = aj.derrape, saltos = aj.saltos}}
  montaRed(m); R.envia(m)
end
local function enRed() return R.dentro and R.listo() end
function J.corre()
  if invitada() then return end                  -- empieza la anfitriona
  if R.listo() and R.anfitrion() and aj.modo < 4 then correRed() return end
  empieza(false); J.pantalla = 'carrera'
end
local function aPortada() empieza(true); J.pantalla = 'portada'; J.sel = 1; J.menu = J.menus.portada; S.calla() end

local resto = 0
function J.tic(dt)
  resto = min(resto + dt, .1)
  while resto >= 1 / 120 do C.paso(1 / 120); resto = resto - 1 / 120 end
  if R.dentro then
    R.manda(dt)
    for _, a in ipairs(C.avisos) do
      if a.t == 'bote' then R.envia{t = 'bote', k = a.v}
      elseif a.t == 'meta' and not a.c.remoto then R.envia{t = 'llega', n = R.carrera, id = a.c.id, final = a.c.final, mejor = a.c.mejor or 0} end
    end
  end
  for _, a in ipairs(C.avisos) do
    local c, y = a.c, C.yo
    if not C.demo then S.aviso(a) end
    if c then Mu.estalla(c, a.t, a.v) end
    if c == y and not C.demo then
      if a.t == 'cae' then
        Mu.tiembla(min(.8, a.v / 16))
      elseif a.t == 'golpe' then Mu.tiembla(min(.7, a.v / 14))
      elseif a.t == 'bote' then anuncia('+1 nitro', AZUL, 40)
      elseif a.t == 'vuelta' then
        if not mejorVuelta or a.v < mejorVuelta then mejorVuelta = a.v; record = true; anuncia('¡Récord!  ' .. tiempo(a.v), AMAR)
        else anuncia(tiempo(a.v), BLANCO) end
        if y.vuelta == C.vueltas then anuncia('¡Última vuelta!', AMAR) end
        guarda()
      elseif a.t == 'meta' then
        local tv = y.tiempos[#y.tiempos]
        if tv and (not mejorVuelta or tv < mejorVuelta) then mejorVuelta = tv; record = true end
        guarda(); carteles = {}
        anuncia(y.puesto == 1 and '¡Has ganado!' or 'Has llegado ' .. y.puesto .. 'º', y.puesto == 1 and AMAR or BLANCO, 84)
      elseif a.t == 'rescate' then anuncia('De vuelta a la pista', BLANCO, 40) end
    end
  end
  C.avisos = {}
  for _, c in ipairs(C.coches) do Mu.polvareda(c, dt); Mu.rodera(c) end
  Mu.mueve(dt); Mu.sigue(C.yo, dt)
  for i = #carteles, 1, -1 do local q = carteles[i]; q.t = q.t + dt; if q.t > 2.2 then table.remove(carteles, i) end end
end

-- Menús --------------------------------------------------------------------------
local function numero(k) return function() return aj[k] end, function(d) aj[k] = max(1, min(9, aj[k] + d)) end end
local function fila(n, k, ayuda) local v, c = numero(k); return {n = n, v = v, c = c, barra = true, ayuda = ayuda} end
local function lista(n, k, l, base) return {n = n, v = function() return l[aj[k] - (base or 1) + 1] end, c = function(d) aj[k] = (aj[k] - (base or 1) + d) % #l + (base or 1) end} end
local volverA = 'portada'
local function abreAjustes() volverA = J.pantalla; J.pantalla = 'ajustes'; J.menu = J.menus.ajustes; J.sel = 1 end
J.menus = {
  portada = {
    {n = 'Correr', a = J.corre, grande = true},
    {n = 'Dobles', v = function() return MODOS[aj.modo] end, c = function(d) aj.modo = (aj.modo - 1 + d) % 4 + 1 end, ancho = true, solo = 'red'},
    {n = 'Coche', v = function() return C.MODELOS[aj.coche].nombre end, c = function(d) aj.coche = (aj.coche - 1 + d) % #C.MODELOS + 1; if C.demo then C.viste(aj.coche) end end, ancho = true, coche = true},
    {n = 'Circuito', v = function() return P.lista[aj.circuito].nombre end, c = function(d) aj.circuito = (aj.circuito - 1 + d) % #P.lista + 1; pendiente = .45 end, ancho = true},
    lista('Rivales', 'nivel', {'Fácil', 'Normal', 'Difícil'}),
    {n = 'Vueltas', v = function() return aj.vueltas end, c = function(d) aj.vueltas = (aj.vueltas - 1 + d) % 9 + 1 end},
    {n = 'Ajustes', a = abreAjustes},
  },
  pausa = {
    {n = 'Seguir', a = function() J.pantalla = 'carrera' end},
    {n = 'Ajustes', a = abreAjustes},
    {n = 'Volver a la pista', a = function() if C.estado ~= 'cuenta' then C.rescata(C.yo) end J.pantalla = 'carrera' end},
    {n = 'Empezar de nuevo', a = J.corre},
    {n = 'Salir de la carrera', a = aPortada},
  },
  ajustes = {
    fila('Velocidad', 'velocidad', 'Velocidad y aceleración de todos los coches'),
    fila('Giro', 'giro', 'Cuánto gira el coche al mover la dirección'),
    fila('Derrape', 'derrape', 'Más alto: patina más. Más bajo: se agarra más'),
    fila('Saltos', 'saltos', 'Más alto: vuela más lejos'),
    fila('Zoom', 'zoom', 'Más alto: la cámara se acerca'),
    lista('Cámara', 'camara', {'Fija', 'Detrás del coche'}),
    lista('Acelerador', 'auto', {'Manual', 'Automático'}, 0),
    lista('Música', 'musica', {'No', 'Sí'}, 0),
    {n = 'Valores normales', a = function() for _, k in ipairs{'velocidad', 'giro', 'derrape', 'saltos', 'zoom', 'camara', 'auto'} do aj[k] = FABRICA[k] end end},
    {n = 'Volver', a = function() J.pantalla = volverA; J.menu = J.menus[volverA]; J.sel = volverA == 'portada' and #J.menu or 2 end},
  },
  final = {{n = 'Otra carrera', a = J.corre}, {n = 'Salir', a = aPortada}},
}
J.menu, J.sel = J.menus.portada, 1
-- con otra consola conectada, la anfitriona ve la fila «Dobles» y la invitada solo espera
local completo = J.menus.portada
local conRed, sinRed, espero = completo, {}, {completo[3], completo[#completo]}
for _, f in ipairs(completo) do if f.solo ~= 'red' then sinRed[#sinRed + 1] = f end end
local function menuPortada()
  local m = invitada() and espero or R.listo() and R.anfitrion() and conRed or sinRed
  if J.menus.portada ~= m then
    J.menus.portada = m
    if J.pantalla == 'portada' then J.menu, J.sel = m, 1 end
  end
end
menuPortada()
local pausaSolo = J.menus.pausa
local pausaInv = {pausaSolo[1], pausaSolo[2], pausaSolo[3], pausaSolo[5]}
local finalSolo = J.menus.final
local finalInv = {finalSolo[2]}
local quienPausa
local function pausa(otra)
  if J.pantalla ~= 'carrera' then return end
  J.pantalla = 'pausa'; quienPausa = otra == true and R.nombre() or nil
  J.menus.pausa = enRed() and not R.anfitrion() and pausaInv or pausaSolo
  J.menu = J.menus.pausa; J.sel = 1; S.calla()
  if R.dentro and otra ~= true then R.envia{t = 'pausa', si = true} end
end
local function sigueCarrera(otra) J.pantalla = 'carrera'; S.menu(false); if R.dentro and otra ~= true then R.envia{t = 'pausa', si = false} end end
pausaSolo[1].a = sigueCarrera
pausaSolo[3].a = function() if C.estado ~= 'cuenta' then C.rescata(C.yo) end sigueCarrera() end
local function sal() if R.dentro then R.envia{t = 'sale'} end aPortada() end
-- no se puede empezar otra mientras el otro jugador sigue corriendo
local function otroCorre()
  local o = R.dentro and C.busca(C.yo.id == 1 and 7 or 1)
  return o and not o.final and C.fin < 60
end
local function menuFinal()
  local m = (otroCorre() or R.listo() and not R.anfitrion() and C.nombre) and finalInv or finalSolo
  if J.menu ~= m then J.menu, J.sel = m, 1 end
end
pausaSolo[5].a = sal
finalSolo[2].a = sal

-- Mensajes de la otra consola ------------------------------------------------------
local ultima
local function cuentaEleccion()                 -- la anfitriona enseña lo que va eligiendo
  if not (R.listo() and R.anfitrion()) then ultima = nil return end
  local k = aj.circuito .. ',' .. aj.nivel .. ',' .. aj.vueltas .. ',' .. aj.modo
  if k ~= ultima then ultima = k; R.envia{t = 'elige', circuito = aj.circuito, nivel = aj.nivel, vueltas = aj.vueltas, modo = aj.modo} end
end
local function sano(m)
  for _, k in ipairs{'circuito', 'nivel', 'vueltas', 'modo'} do
    local v = m[k]
    if type(v) ~= 'number' or v ~= floor(v) or v < LIM[k][1] or v > LIM[k][2] then return false end
  end
  return true
end
R.al('junta', function() ultima, elegido = nil, nil end)
R.al('elige', function(m)
  if R.anfitrion() or not sano(m) then return end
  elegido = m
  if J.pantalla == 'portada' then pendiente = .3 end
end)
R.al('prepara', function(m)
  if R.anfitrion() or not sano(m) or m.modo > 3 or type(m.n) ~= 'number' or type(m.orden) ~= 'table' or type(m.manejo) ~= 'table' then return end
  local vistos, n = {}, 0
  for _, id in ipairs(m.orden) do
    if not C.PILOTOS[id] or vistos[id] then return end
    vistos[id] = true; n = n + 1
  end
  if n > 6 or not vistos[1] or not vistos[7] then return end
  for _, k in ipairs{'velocidad', 'giro', 'derrape', 'saltos'} do
    local v = tonumber(m.manejo[k])
    if not v or v < 1 or v > 9 then return end
    m.manejo[k] = v
  end
  if type(m.coche) ~= 'number' or not C.MODELOS[m.coche] then m.coche = 1 end
  elegido = {circuito = m.circuito, nivel = m.nivel, vueltas = m.vueltas, modo = m.modo}
  montaRed(m); R.envia{t = 'lista', n = m.n, coche = aj.coche}
end)
R.al('lista', function(m) if R.anfitrion() and J.pantalla == 'espera' and m.n == R.carrera then
  C.viste(aj.coche, type(m.coche) == 'number' and C.MODELOS[m.coche] and m.coche or 7)
  R.envia{t = 'ya', n = m.n}; sale()
end end)
R.al('ya', function(m) if J.pantalla == 'espera' and m.n == R.carrera then sale() end end)
R.al('pausa', function(m)
  if not R.dentro then return end
  if m.si == true then pausa(true); S.menu(true) elseif J.pantalla == 'pausa' or J.pantalla == 'ajustes' and volverA == 'pausa' then sigueCarrera(true) end
end)
R.al('bote', function(m) local b = R.dentro and C.botes[m.k]; if b then b.t = 9 end end)
R.al('llega', function(m)
  local c = R.dentro and m.n == R.carrera and C.busca(m.id)
  if c and c.remoto and type(m.final) == 'number' and type(m.mejor) == 'number' then c.final, c.mejor = m.final, m.mejor > 0 and m.mejor or nil end
end)
-- la otra consola se va o se corta la conexión: la carrera sigue contra la máquina
local function solo(porque)
  if not R.dentro then return end
  R.dentro = false
  if J.pantalla == 'espera' then aPortada(); S.menu(true); J.aviso, J.avisoT = porque, 5 return end
  C.suelta()
  if C.modo == 'equipo' and not C.yo.final then C.modo = nil end
  J.menus.pausa = pausaSolo
  if J.menu == pausaInv then J.menu, J.sel = pausaSolo, 1 end
  if J.pantalla ~= 'final' then anuncia(porque .. ': sigues contra la máquina', BLANCO, 34) end
end
R.al('sale', function() solo(R.nombre() .. ' ha salido') end)
R.al('corta', function() elegido = nil; solo('Conexión cortada') end)
local function enMenu() return J.pantalla ~= 'carrera' end
local function tocado() guarda(); aplica(); if J.pantalla == 'portada' or C.demo then Mu.modo = 1 end; S.menu(enMenu() and J.pantalla ~= 'espera') end
local function menuMueve(d) J.sel = (J.sel - 1 + d) % #J.menu + 1; S.toca('menu', .5) end
local function menuCambia(d) local f = J.menu[J.sel]; if f and f.c then f.c(d); S.toca('menu', .5, 1.2); tocado() end end
local function menuOk() local f = J.menu[J.sel]; if not f then return end if f.a then S.toca('ok', .6); f.a() else f.c(1); S.toca('menu', .5, 1.2) end tocado() end
local function menuAtras()
  if J.pantalla == 'pausa' then sigueCarrera() elseif J.pantalla == 'ajustes' then J.menus.ajustes[#J.menus.ajustes].a() elseif J.pantalla == 'final' then sal() end
  tocado()
end

local function pintaMenu(x, y, w, alto, hueco, n)
  for i, f in ipairs(J.menu) do
    local yy = y + (i - 1) * (alto + hueco)
    f.x, f.y, f.w, f.h = x, yy, w, alto
    local s = i == J.sel
    if s then lg.setColor(.93, .24, .16, .95) else lg.setColor(.10, .065, .05, .74) end
    lg.rectangle('fill', x, yy, w, alto, alto * .3)
    if s then lg.setColor(1, 1, 1, .25); lg.setLineWidth(2); lg.rectangle('line', x, yy, w, alto, alto * .3) end
    local cy = yy + alto * .52
    if f.v then
      texto(f.n, x + 24, cy, n, s and BLANCO or GRIS)
      local cx, r = x + w * (f.ancho and .64 or .73), w * (f.ancho and .32 or .22)
      lg.setColor(1, 1, 1, s and .95 or .55)
      for l = -1, 1, 2 do local a = cx + l * r; lg.polygon('fill', a + l * 9, yy + alto / 2, a - l * 5, yy + alto / 2 - 10, a - l * 5, yy + alto / 2 + 10) end
      if f.barra then
        for k = 1, 9 do
          lg.setColor(1, k <= f.v() and .82 or 1, k <= f.v() and .22 or 1, k <= f.v() and 1 or .22)
          lg.rectangle('fill', cx - r * .74 + (k - 1) * r * .125, yy + alto * .30, r * .09, alto * .40, 3)
        end
        texto(f.v(), cx + r * .62, cy, n, BLANCO, 'c')
      else texto(f.v(), cx, cy, n, s and BLANCO or AMAR, 'c') end
    else texto(f.n, x + w / 2, cy, n, s and BLANCO or GRIS, 'c') end
  end
end

-- Marcador -------------------------------------------------------------------------
-- cara del piloto con un marco de su color
local function cara(id, x, y, l)
  local p, i = C.PILOTOS[id], Mu.caras[id]
  local b = max(2, l * .035)
  lg.setColor(p.c2); lg.rectangle('fill', x - b, y - b, l + 2 * b, l + 2 * b, l * .15 + b)
  lg.setColor(1, 1, 1); lg.draw(i, x, y, 0, l / i:getWidth())
end
local function nombre(c) return C.nombre and C.nombre[c.id] or c.p.nombre end
-- los pilotos entran uno a uno antes de la cuenta atrás, en el orden de la parrilla
local function presentacion()
  local n, hueco = #C.coches, 26
  local l = min(158, (W - 30) / n - hueco)
  local t, queda = C.CUENTA - C.cuenta, C.cuenta - C.PRESENTA
  local x0 = W / 2 - (n * l + (n - 1) * hueco) / 2
  local fuera = 1 - min(1, queda * 5)
  for i, c in ipairs(C.coches) do
    local k = 1 - max(0, min(1, (t - .1 - (i - 1) * .11) * 4))
    local x, y = x0 + (i - 1) * (l + hueco), H - 104 - l + (k * k * k + fuera * fuera) * 330
    panel(x - 10, y - 10, l + 20, l + 62, .82)
    cara(c.id, x, y, l)
    texto(c.p.num, x + l - 8, y + 20, 34, BLANCO, 'd', .09)
    texto(nombre(c), x + l / 2, y + l + 27, 28, c == C.yo and AMAR or BLANCO, 'c')
  end
  texto(P.d.nombre, W / 2, 150, 64, {AMAR[1], AMAR[2], AMAR[3], min(1, t * 4) * (1 - fuera)}, 'c', .05)
end
local function saltaPresentacion() if not R.dentro and C.presentando() then C.cuenta = C.PRESENTA end end
local mini = {}
local function trazo(i, esc)
  local k = i .. '/' .. esc
  if not mini[k] then
    local t = P.eje(P.lista[i])
    for q = 1, #t do t[q] = (t[q] - 45) * esc end
    mini[k] = t
  end
  return mini[k]
end
local function minimapa(x, y, w)
  local esc = w / 330
  local mt = trazo(P.i, esc)
  lg.push(); lg.translate(x, y)
  lg.setLineJoin('bevel')
  lg.setColor(.09, .06, .05, .75); lg.setLineWidth(11); lg.line(mt)
  lg.setColor(1, .95, .86, .9); lg.setLineWidth(5.5); lg.line(mt)
  local mx, my, tx, ty = P.en(P.d.meta, 0)
  mx, my = (mx - 45) * esc, (my - 45) * esc
  lg.setColor(.93, .24, .16); lg.setLineWidth(4); lg.line(mx - ty * -7, my - tx * 7, mx + ty * -7, my + tx * 7)
  for i = #C.orden, 0, -1 do
    local c = i == 0 and C.yo or C.orden[i]
    local otro = R.dentro and (c.id == 1 or c.id == 7) and c ~= C.yo
    local r = c == C.yo and 8 or otro and 7 or 5.5
    lg.setColor(.09, .06, .05); lg.circle('fill', (c.x - 45) * esc, (c.y - 45) * esc, r + 2)
    lg.setColor(c == C.yo and {1, .82, .22} or c.p.c1); lg.circle('fill', (c.x - 45) * esc, (c.y - 45) * esc, r)
  end
  lg.pop()
end
local function botella(x, y, u, llena)
  lg.push(); lg.translate(x, y); lg.rotate(.3); lg.scale(u)
  lg.setColor(.05, .10, .2, llena and 1 or .35); lg.rectangle('fill', -.5, -.9, 1, 1.9, .3)
  if llena then
    lg.setColor(.12, .50, .96); lg.rectangle('fill', -.38, -.78, .76, 1.66, .22); lg.setColor(1, 1, 1); lg.rectangle('fill', -.38, -.1, .76, .4)
    lg.setColor(.75, .8, .86); lg.rectangle('fill', -.16, -1.15, .32, .3)
  end
  lg.pop()
end
local function marcador()
  local c = C.yo
  if R.dentro then
    local o = C.busca(c.id == 1 and 7 or 1)
    local X, Y = Mu.proyecta(o.x, o.y, o.z + 3.2)
    if X and X > 0 and X < 1 and Y > 0 and Y < 1 then
      local w, h = lg.getDimensions()
      texto(C.nombre[o.id], (X * w - OX) / E, (Y * h - OY) / E, 22, {.45, 1, .95}, 'c', .08)
    end
  end
  -- vuelta y tiempo, arriba en el centro
  local cx = W / 2
  texto('Vuelta ' .. min(c.vuelta, C.vueltas) .. '/' .. C.vueltas, cx - 16, 32, 36, BLANCO, 'd', .06)
  texto(tiempo(c.final or C.t), cx + 16, 32, 36, AMAR, nil, .06)
  if mejorVuelta then texto('Mejor vuelta ' .. tiempo(mejorVuelta), cx, 68, 22, BLANCO, 'c', .07) end
  -- puesto, arriba a la derecha (deja sitio al botón de pausa)
  local xd = W - (tactil and 74 * max(1, pad.u / 5.4 / E) or 20)
  local w = texto('/' .. #C.coches, xd, 66, 34, BLANCO, 'd', .06)
  texto(c.puesto .. 'º', xd - w - 6, 52, 84, c.puesto == 1 and AMAR or BLANCO, 'd', .04)
  minimapa(22, max(84, 58 / E), 200)
  -- nitro
  for i = 1, 5 do botella(cx - 76 + (i - 1) * 38, H - 34, 17, i <= c.nitros) end
  if c.nitro > 0 then
    lg.setColor(.09, .06, .05, .7); lg.rectangle('fill', cx - 100, H - 76, 200, 12, 6)
    lg.setColor(AZUL); lg.rectangle('fill', cx - 98, H - 74, 196 * max(0, c.nitro / C.manejo.nitroT), 8, 4)
  end
  if (c.contra or 0) > .8 and floor(J.t * 3) % 3 > 0 then texto('¡Sentido contrario!', cx, 190, 60, ROJO, 'c', .05) end
  if C.presentando() then presentacion()
  elseif C.estado == 'cuenta' then
    local q = C.cuenta - .6
    local n = math.ceil(q)
    if n >= 1 and n <= 3 then local f = q - floor(q); if f == 0 then f = 1 end; texto(n, cx, H * .34, 150 + 60 * f * f, AMAR, 'c', .04)
    end
  elseif C.t < .9 then texto('¡Ya!', cx, H * .34, 190, {1, 1, 1, 1 - max(0, C.t - .5) / .4}, 'c', .04) end
  for i, q in ipairs(carteles) do
    local a = min(1, q.t * 8) * min(1, (2.2 - q.t) * 3)
    texto(q.s, cx, 150 + (i - 1) * 62 - (1 - min(1, q.t * 8)) * 20, q.n, {q.c[1], q.c[2], q.c[3], a}, 'c', .05)
  end
end
local function pintaPad()
  local u = pad.u
  local function boton(x, y, r, c, s, on)
    lg.setColor(.08, .05, .04, .30); lg.circle('fill', x, y, r + u * .6)
    lg.setColor(c[1], c[2], c[3], on and .85 or .42); lg.circle('fill', x, y, r)
    lg.setColor(1, 1, 1, .7); lg.setLineWidth(u * .4); lg.circle('line', x, y, r)
    local f = F(r * .52 / E); lg.setFont(f); lg.setColor(1, 1, 1, .95); lg.print(s, floor(x - f:getWidth(s) / 2), floor(y - f:getHeight() / 2))
  end
  boton(pad.ax, pad.ay, pad.ar, aj.auto == 1 and ROJO or {.20, .68, .30}, aj.auto == 1 and 'Freno' or 'Gas', dedoA)
  boton(pad.bx, pad.by, pad.br, {.12, .50, .96}, 'Nitro', dedoB)
  local x, y = pad.ox or pad.sx, pad.oy or pad.sy
  lg.setColor(.08, .05, .04, .28); lg.circle('fill', x, y, pad.sr)
  lg.setColor(1, 1, 1, .45); lg.setLineWidth(u * .4); lg.circle('line', x, y, pad.sr)
  for l = -1, 1, 2 do local a = x + l * pad.sr * .72; lg.polygon('fill', a + l * u * 1.8, y, a - l * u, y - u * 1.8, a - l * u, y + u * 1.8) end
  lg.setColor(1, 1, 1, .62); lg.circle('fill', x + stick.x * pad.sr * .62, y + stick.y * pad.sr * .62, pad.sr * .40)
  lg.setColor(.08, .05, .04, .45); lg.circle('fill', pad.px, pad.py, pad.pr)
  lg.setColor(1, 1, 1, .85); lg.rectangle('fill', pad.px - u * 1.7, pad.py - u * 1.8, u * 1.2, u * 3.6, 1); lg.rectangle('fill', pad.px + u * .5, pad.py - u * 1.8, u * 1.2, u * 3.6, 1)
end

-- Los menús con el aparato de pie
local function pintaCircuito(el, x, y, esc, grueso)
  local d = P.lista[el.circuito]
  lg.push(); lg.translate(x, y); lg.setLineJoin('bevel')
  local t = trazo(el.circuito, esc / 330)
  lg.setColor(.09, .06, .05); lg.setLineWidth(16 * grueso); lg.line(t)
  lg.setColor(d.luz.polvo[1] * (d.noche and .9 or 1), d.luz.polvo[2] * (d.noche and .9 or 1), d.luz.polvo[3]); lg.setLineWidth(9 * grueso); lg.line(t)
  lg.pop()
end
local SUELO = {barro = 'Lluvia y mucho barro', nieve = 'Nieve y placas de hielo', playa = 'De noche, junto al mar'}
local function clasificacion(x, y, w, ct, n)     -- ct: hueco a la derecha de la columna de tiempo
  local yo = C.yo
  panel(x, y, w, 356)
  texto('Tiempo', x + w - ct, y + 28, 22, GRIS, 'd'); texto(w < 600 and 'Mejor' or 'Mejor vuelta', x + w - 26, y + 28, 22, GRIS, 'd')
  for i, c in ipairs(C.orden) do
    local yy = y + 72 + (i - 1) * 48
    if c == yo then lg.setColor(.93, .24, .16, .85); lg.rectangle('fill', x + 10, yy - 23, w - 20, 46, 12) end
    texto(i .. 'º', x + 62, yy, n, i == 1 and AMAR or BLANCO, 'd')
    cara(c.id, x + 78, yy - 20, 40)
    texto(nombre(c), x + 134, yy, n, BLANCO)
    texto(c.final and tiempo(c.final) or 'En pista', x + w - ct, yy, n, BLANCO, 'd'); texto(tiempo(c.mejor), x + w - 26, yy, n, BLANCO, 'd')
  end
end
local function puntos()                         -- 6-5-4-3-2-1 sumados por parejas
  local e = {{'Vosotros', 0}, {'Coyote y Cobra', 0}, {'Ventisca y Tormenta', 0}}
  for i, c in ipairs(C.orden) do local k = (c.id == 1 or c.id == 7) and 1 or c.id < 4 and 2 or 3; e[k][2] = e[k][2] + 7 - i end
  return e
end
local function dibujaVert(p)
  local c, x, w = W / 2, W / 2 - 250, 500
  local n = #J.menu
  if p == 'portada' then
    texto('Polvareda', c, 100, 104, AMAR, 'c', .035)
    local el = eleccion()
    local d = P.lista[el.circuito]
    local y, tx = 172, x + 360
    panel(x, y, w, 220, .74)
    if J.menu[J.sel].coche then
      lg.setColor(1, 1, 1); lg.setBlendMode('alpha', 'premultiplied'); lg.draw(Mu.vitrina(aj.coche, invitada() and 7 or 1, J.t), x + 2, y + 8, 0, 240 / 660); lg.setBlendMode('alpha')
      texto(C.MODELOS[aj.coche].nombre, tx, y + 88, 34, AMAR, 'c')
      texto('Todos corren igual', tx, y + 132, 23, GRIS, 'c')
    else
      pintaCircuito(el, x + 26, y + 24, 200, .8)
      local m = mejores[d.id]
      if P.d == d then m = mejorVuelta end
      texto(d.nombre, tx, y + 56, 32, AMAR, 'c')
      local s = SUELO[d.id] or 'Tierra seca y grandes saltos'
      local a, b = s:match('^(%S+ %S+,?) (.+)$')
      texto(a or s, tx, y + 100, 23, BLANCO, 'c'); texto(b or '', tx, y + 126, 23, BLANCO, 'c')
      texto(m and 'Mejor vuelta ' .. tiempo(m) or 'Sin récord todavía', tx, y + 168, 23, GRIS, 'c')
    end
    local y0, pie = 408, H - 56
    if invitada() then
      panel(x, y0, w, 262, .74)
      texto('Conectado con ' .. R.nombre(), c, y0 + 42, 30, AMAR, 'c')
      texto('Elige y empieza la carrera la otra consola', c, y0 + 82, 22, BLANCO, 'c')
      for i, q in ipairs{{'Dobles', MODOS[el.modo]}, {'Rivales', el.modo == 3 and 'Ninguno' or C.NIVELES[el.nivel].nombre}, {'Vueltas', el.vueltas}} do
        texto(q[1], x + 40, y0 + 88 + i * 46, 28, GRIS); texto(q[2], x + w - 40, y0 + 88 + i * 46, 28, BLANCO, 'd')
      end
      y0 = y0 + 278
    elseif n > 6 or (J.avisoT or 0) > 0 then
      if (J.avisoT or 0) <= 0 then texto('Conectado con ' .. R.nombre(), c, y0 + 10, 24, BLANCO, 'c', .07) end
      y0 = y0 + 28
    end
    if (J.avisoT or 0) > 0 then texto(J.aviso, c, 418, 26, AMAR, 'c', .07) end
    local paso = min(74, (pie - y0) / n)
    pintaMenu(x, y0, w, paso * .87, paso * .13, 28)
    if tactil then texto('Palanca: dirección, abajo frena  ·  Gas  ·  Nitro', c, H - 32, 20, BLANCO, 'c', .07)
    else texto('Flechas: conducir  ·  Espacio o A: gas  ·  X o B: nitro', c, H - 32, 20, BLANCO, 'c', .07) end
    texto('v' .. VERSION, W - 14, H - 8, 15, BLANCO, 'd', .08)
  elseif p == 'espera' then
    texto('Preparando la carrera', c, H * .42, 38, BLANCO, 'c', .06); texto('con ' .. R.nombre() .. '…', c, H * .42 + 48, 38, BLANCO, 'c', .06)
  elseif p == 'pausa' then
    texto('Pausa', c, H * .17, 100, BLANCO, 'c', .04)
    if quienPausa and R.dentro then texto('La ha puesto ' .. quienPausa, c, H * .17 + 74, 28, BLANCO, 'c', .07) end
    pintaMenu(c - 230, H * .17 + 110, 460, 84, 14, 36)
  elseif p == 'ajustes' then
    texto('Ajustes', c, 60, 58, BLANCO, 'c', .05)
    local paso = min(82, (H - 164) / n)
    pintaMenu(x, 112, w, paso * .87, paso * .13, 28)
    texto(J.menu[J.sel].ayuda or '', c, H - 28, 22, BLANCO, 'c', .07)
  elseif p == 'final' then
    local yo, g = C.yo, C.orden[1]
    texto(yo.puesto == 1 and '¡Has ganado!' or 'Has llegado ' .. yo.puesto .. 'º', c + 10, 92, 62, yo.puesto == 1 and AMAR or BLANCO, 'c', .04)
    panel(x, 146, w, 150); cara(g.id, x + 18, 162, 118)
    texto(g == yo and '¡Ganas tú!' or 'Gana ' .. nombre(g), x + 320, 221, 38, AMAR, 'c')
    clasificacion(x, 308, w, 128, 26)
    if record and C.modo ~= 'equipo' then texto('¡Nuevo récord de vuelta!  ' .. tiempo(mejorVuelta), c, 700, 30, AMAR, 'c', .06) end
    if C.modo == 'equipo' then
      for k, q in ipairs(puntos()) do texto(q[1], c - 150, 652 + k * 32, 26, k == 1 and AMAR or BLANCO, nil, .06); texto(q[2], c + 150, 652 + k * 32, 26, k == 1 and AMAR or BLANCO, 'd', .06) end
    end
    if otroCorre() then texto(R.nombre() .. ' sigue en carrera', c, H - 24, 22, BLANCO, 'c', .07)
    elseif enRed() and not R.anfitrion() then texto('La otra consola puede empezar otra carrera', c, H - 24, 22, BLANCO, 'c', .07) end
    pintaMenu(c - 210, 778 + max(0, H - 930) * .4, 420, 64, 10, 32)
  end
end

function J.dibuja()
  mide(); colocaPad()
  Mu.dibuja(J.t)
  lg.push(); lg.translate(OX, OY); lg.scale(E)
  local p = J.pantalla
  if p == 'carrera' then marcador()
  else
    lg.push(); lg.origin(); lg.setColor(.06, .03, .02, (p == 'portada' or p == 'final') and .18 or .5); lg.rectangle('fill', 0, 0, lg.getDimensions()); lg.pop()
  end
  if vert then dibujaVert(p)
  elseif p == 'portada' then
    texto('Polvareda', W / 2, 104, 136, AMAR, 'c', .035)
    local el = eleccion()
    local d = P.lista[el.circuito]
    -- dibujo del circuito elegido, a la izquierda del menú
    local mx, my, mw = W / 2 - 452, 226, 330
    panel(mx, my, mw, 378, .74)
    if J.menu[J.sel].coche then
      lg.setColor(1, 1, 1); lg.setBlendMode('alpha', 'premultiplied'); lg.draw(Mu.vitrina(aj.coche, invitada() and 7 or 1, J.t), mx + 2, my + 66, 0, 326 / 660); lg.setBlendMode('alpha')
      texto(C.MODELOS[aj.coche].nombre, mx + mw / 2, my + 34, 30, AMAR, 'c')
      texto('Todos corren igual', mx + mw / 2, my + 346, 24, GRIS, 'c')
    else
    pintaCircuito(el, mx + 24, my + 62, 282, 1)
    texto(d.nombre, mx + mw / 2, my + 34, 30, AMAR, 'c')
    texto(SUELO[d.id] or 'Tierra seca y grandes saltos', mx + mw / 2, my + 312, 24, BLANCO, 'c')
    local m = mejores[d.id]
    if P.d == d then m = mejorVuelta end
    texto(m and 'Mejor vuelta ' .. tiempo(m) or 'Sin récord todavía', mx + mw / 2, my + 346, 24, GRIS, 'c')
    end
    if invitada() then
      local x, y, w = W / 2 - 102, 226, 554
      panel(x, y, w, 262, .74)
      texto('Conectado con ' .. R.nombre(), x + w / 2, y + 42, 32, AMAR, 'c')
      texto('Elige y empieza la carrera la otra consola', x + w / 2, y + 82, 24, BLANCO, 'c')
      for i, q in ipairs{{'Dobles', MODOS[el.modo]}, {'Rivales', el.modo == 3 and 'Ninguno' or C.NIVELES[el.nivel].nombre}, {'Vueltas', el.vueltas}} do
        texto(q[1], x + 60, y + 88 + i * 46, 28, GRIS); texto(q[2], x + w - 60, y + 88 + i * 46, 28, BLANCO, 'd')
      end
      pintaMenu(x, y + 272, w, 48, 10, 30)
    else
      local n = #J.menu
      pintaMenu(W / 2 - 102, 226, 554, n > 6 and 47 or 55, n > 6 and 8.1 or 9.6, 30)
      if n > 6 then texto('Conectado con ' .. R.nombre(), W / 2, 196, 24, BLANCO, 'c', .07) end
    end
    if (J.avisoT or 0) > 0 then texto(J.aviso, W / 2, 196, 26, AMAR, 'c', .07) end
    texto(tactil and 'Palanca: dirección, abajo frena   ·   Gas   ·   Nitro' or 'Flechas: conducir y frenar   ·   Espacio o A: gas   ·   X o B: nitro   ·   P: pausa', W / 2, H - 50, 24, BLANCO, 'c', .07)
    texto('v' .. VERSION, W - 14, H - 18, 18, BLANCO, 'd', .08)
  elseif p == 'espera' then
    texto('Preparando la carrera con ' .. R.nombre() .. '…', W / 2, H * .45, 40, BLANCO, 'c', .06)
  elseif p == 'pausa' then
    texto('Pausa', W / 2, 96, 90, BLANCO, 'c', .04)
    if quienPausa and R.dentro then texto('La ha puesto ' .. quienPausa, W / 2, 160, 26, BLANCO, 'c', .07) end
    pintaMenu(W / 2 - 210, 190, 420, 66, 12, 32)
  elseif p == 'ajustes' then
    texto('Ajustes', W / 2, 46, 52, BLANCO, 'c', .05)
    pintaMenu(W / 2 - 320, 86, 640, 50, 7, 26)
    texto(J.menu[J.sel].ayuda or '', W / 2, H - 30, 24, BLANCO, 'c', .07)
  elseif p == 'final' then
    local w = 720
    local x, y = max(W / 2 - w / 2, 258), 150      -- a la izquierda va la cara del ganador
    local yo = C.yo
    texto(yo.puesto == 1 and '¡Has ganado!' or 'Has llegado ' .. yo.puesto .. 'º', W / 2, 90, 80, yo.puesto == 1 and AMAR or BLANCO, 'c', .04)
    local g = C.orden[1]
    panel(x - 238, y, 222, 280); cara(g.id, x - 222, y + 16, 190)
    texto(g == yo and '¡Ganas tú!' or 'Gana ' .. nombre(g), x - 127, y + 244, 27, AMAR, 'c')
    clasificacion(x, y, w, 210, 30)
    if record and C.modo ~= 'equipo' then texto('¡Nuevo récord de vuelta!  ' .. tiempo(mejorVuelta), W / 2, 534, 32, AMAR, 'c', .06) end
    if C.modo == 'equipo' then
      local e = puntos()
      local xs = {W / 2 - 290, W / 2 - 20, W / 2 + 300}
      for k = 1, 3 do texto(e[k][1] .. '  ' .. e[k][2], xs[k], 534, 28, k == 1 and AMAR or BLANCO, 'c', .06) end
    end
    if otroCorre() then texto(R.nombre() .. ' sigue en carrera', W / 2, H - 24, 22, BLANCO, 'c', .07)
    elseif enRed() and not R.anfitrion() then texto('La otra consola puede empezar otra carrera', W / 2, H - 24, 22, BLANCO, 'c', .07) end
    pintaMenu(W / 2 - 180, 562, 360, 60, 10, 30)
  end
  lg.pop()
  if tactil and p == 'carrera' and not C.presentando() then pintaPad() end
end

-- LÖVE --------------------------------------------------------------------------------
function love.load()
  local so = love.system.getOS()
  movil = so == 'iOS' or so == 'Android'
  tactil = movil
  lee(); mide(); colocaPad(); S.carga(); Mu.carga(); aplica()
  aPortada(); tocado()
  if love.filesystem.getInfo('dev.lua') then require('dev')(J, aj) end
end
function love.update(dt)
  dt = min(dt, .05)
  J.t = J.t + dt
  if (J.avisoT or 0) > 0 then J.avisoT = J.avisoT - dt end
  R.mueve(); cuentaEleccion(); menuPortada()
  if pendiente then
    pendiente = pendiente - dt
    if pendiente <= 0 then if J.pantalla == 'portada' then empieza(true) else pendiente = nil end end
  end
  if J.pantalla == 'carrera' then
    if not C.yo.final then leeMandos() end
    J.tic(dt); S.carrera(dt)
    if C.fin > 3.2 then J.pantalla = 'final'; menuFinal(); J.sel = 1; S.calla(); S.menu(true) end
  elseif J.pantalla == 'espera' then
    esperaT = esperaT + dt
    if esperaT > 12 then R.envia{t = 'sale'}; aPortada(); S.menu(true); J.aviso, J.avisoT = 'La otra consola no contesta', 5 end
  elseif C.demo or J.pantalla == 'final' then
    J.tic(dt)
    if J.pantalla == 'final' then menuFinal() end
  end
end
function love.draw() J.dibuja() end

function love.keypressed(k)
  tactil = false
  if J.pantalla == 'carrera' then
    if k == 'space' or k == 'return' or k == 'z' then saltaPresentacion() end
    if k == 'x' or k == 'lshift' or k == 'rshift' then C.usaNitro(C.yo)
    elseif k == 'escape' or k == 'p' then pausa(); S.menu(true)
    elseif k == 'c' then aj.camara = 3 - aj.camara; tocado() end
    return
  end
  if J.pantalla == 'espera' then return end
  if k == 'up' or k == 'w' then menuMueve(-1) elseif k == 'down' or k == 's' then menuMueve(1)
  elseif k == 'left' or k == 'a' then menuCambia(-1) elseif k == 'right' or k == 'd' then menuCambia(1)
  elseif k == 'return' or k == 'kpenter' or k == 'space' or k == 'z' then menuOk()
  elseif k == 'escape' or k == 'p' or k == 'x' then menuAtras() end
end
function love.gamepadpressed(j, b)
  tactil = false
  if J.pantalla == 'carrera' then
    if b == 'a' then saltaPresentacion() end
    if b == 'b' or b == 'x' or b == 'rightshoulder' then C.usaNitro(C.yo)
    elseif b == 'start' and not j:isGamepadDown 'back' then pausa(); S.menu(true)
    elseif b == 'y' then aj.camara = 3 - aj.camara; tocado() end
    return
  end
  if J.pantalla == 'espera' then return end
  if b == 'dpup' then menuMueve(-1) elseif b == 'dpdown' then menuMueve(1) elseif b == 'dpleft' then menuCambia(-1) elseif b == 'dpright' then menuCambia(1)
  elseif b == 'a' then menuOk() elseif b == 'b' or b == 'start' then menuAtras() end
end
-- el joystick del mando también mueve los menús
local eje = 0
function love.gamepadaxis(_, a, v)
  if J.pantalla == 'carrera' then if abs(v) > .4 then tactil = false end return end
  if a == 'lefty' and J.pantalla ~= 'espera' then
    if abs(v) > .6 and eje == 0 then eje = 1; menuMueve(v > 0 and 1 or -1) elseif abs(v) < .3 then eje = 0 end
  end
end

local function mueveStick(d, x, y)
  local dx, dy = (x - pad.ox) / pad.sr, (y - pad.oy) / pad.sr
  local l = max(1, (dx * dx + dy * dy) ^ .5)
  stick.x, stick.y = dx / l, dy / l
end
local function pulsaMenu(x, y)
  local lx, ly = (x - OX) / E, (y - OY) / E
  for i, f in ipairs(J.menu) do
    if f.x and lx >= f.x and lx <= f.x + f.w and ly >= f.y - 4 and ly <= f.y + f.h + 4 then
      J.sel = i
      if f.v then menuCambia(lx < f.x + f.w * (f.ancho and .64 or .73) and lx > f.x + f.w * (f.ancho and .26 or .42) and -1 or 1) else menuOk() end
      return
    end
  end
end
function love.touchpressed(id, x, y)
  tactil = true
  if J.pantalla == 'espera' then return end
  if J.pantalla ~= 'carrera' then pulsaMenu(x, y) return end
  if (x - pad.px) ^ 2 + (y - pad.py) ^ 2 < (pad.pr * 1.6) ^ 2 then pausa(); S.menu(true) return end
  saltaPresentacion()
  if x < lg.getWidth() * .5 then
    for _, d in pairs(dedos) do if d.tipo == 'stick' then return end end
    -- la palanca nace donde cae el pulgar
    pad.ox, pad.oy = x, max(pad.sy - pad.sr, min(pad.sy + pad.sr * .4, y))
    dedos[id] = {tipo = 'stick'}; mueveStick(nil, x, y)
  else dedos[id] = {tipo = 'boton', x = x, y = y}; repasaDedos() end
end
function love.touchmoved(id, x, y)
  local d = dedos[id]
  if not d then return end
  if d.tipo == 'stick' then mueveStick(d, x, y) else d.x, d.y = x, y; repasaDedos() end
end
function love.touchreleased(id)
  local d = dedos[id]
  dedos[id] = nil
  if d and d.tipo == 'stick' then stick.x, stick.y, pad.ox, pad.oy = 0, 0, nil, nil end
  repasaDedos()
end
function love.mousepressed(x, y, b, esToque) if not esToque and b == 1 and J.pantalla ~= 'carrera' and J.pantalla ~= 'espera' then pulsaMenu(x, y) end end
local function fuera()
  dedos = {}; stick.x, stick.y, pad.ox, pad.oy = 0, 0, nil, nil; dedoA, dedoB = false, false
  if J.pantalla == 'carrera' then pausa() end
end
function love.focus(f) if not f then fuera(); S.menu(false) else S.menu(J.pantalla ~= 'carrera') end end
function love.visible(v) if not v then fuera() end end
J.pad = function(v) tactil = v end
return J
