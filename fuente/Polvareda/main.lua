-- Polvareda: carreras de todoterrenos. Menús, controles y marcador.
local C, Mu, P, S = require 'carrera', require 'mundo', require 'pista', require 'sonido'
local lg = love.graphics
local floor, min, max, abs, sin, pi = math.floor, math.min, math.max, math.abs, math.sin, math.pi
local VERSION = require 'version'
local J = {pantalla = 'portada', t = 0}

-- Ajustes y récords ----------------------------------------------------------
local FABRICA = {velocidad = 5, giro = 5, derrape = 5, saltos = 5, zoom = 5, camara = 1, auto = 0, musica = 1, nivel = 2, vueltas = 3, circuito = 1}
local aj, mejorVuelta, mejores = {}, nil, {}
local function aplica()
  C.ajusta(aj); C.nivel = C.NIVELES[aj.nivel]
  Mu.zoom, Mu.modo, S.musica = aj.zoom, aj.camara, aj.musica == 1
end
local function guarda()
  local t = {}
  for k in pairs(FABRICA) do t[#t + 1] = k .. '=' .. aj[k] end
  mejores[P.d.id] = mejorVuelta
  for id, v in pairs(mejores) do t[#t + 1] = 'mejor_' .. id .. '=' .. v end
  love.filesystem.write('ajustes.txt', table.concat(t, '\n'))
end
local LIM = {velocidad = {1, 9}, giro = {1, 9}, derrape = {1, 9}, saltos = {1, 9}, zoom = {1, 9}, camara = {1, 2}, auto = {0, 1}, musica = {0, 1}, nivel = {1, 3}, vueltas = {1, 9}, circuito = {1, #P.lista}}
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
local function mide()
  local w, h = lg.getDimensions()
  local sx, sy, sw, sh = love.window.getSafeArea()
  E = min(sh / 720, sw / 1000)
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
  if P.i == aj.circuito then return end
  P.carga(aj.circuito); Mu.circuito(); mejorVuelta = mejores[P.d.id]
end
local function empieza(demo)
  ponCircuito()
  C.ajusta(aj); C.nueva{nivel = aj.nivel, vueltas = aj.vueltas, demo = demo}
  Mu.limpia(); Mu.modo = demo and 1 or aj.camara
  carteles = {}; record = false
  if demo then for _ = 1, 40 do C.paso(1 / 60) end C.avisos = {} end
  Mu.sigue(C.yo, 0, true)
end
function J.corre() empieza(false); J.pantalla = 'carrera' end
local function aPortada() empieza(true); J.pantalla = 'portada'; J.sel = 1; J.menu = J.menus.portada; S.calla() end

local resto = 0
function J.tic(dt)
  resto = min(resto + dt, .1)
  while resto >= 1 / 120 do C.paso(1 / 120); resto = resto - 1 / 120 end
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
    {n = 'Volver', a = function() J.pantalla = volverA; J.menu = J.menus[volverA]; J.sel = volverA == 'portada' and 5 or 2 end},
  },
  final = {{n = 'Otra carrera', a = J.corre}, {n = 'Salir', a = aPortada}},
}
J.menu, J.sel = J.menus.portada, 1
local function pausa() if J.pantalla == 'carrera' then J.pantalla = 'pausa'; J.menu = J.menus.pausa; J.sel = 1; S.calla() end end
local function enMenu() return J.pantalla ~= 'carrera' end
local function tocado() guarda(); aplica(); if J.pantalla == 'portada' or C.demo then Mu.modo = 1 end; S.menu(enMenu()) end
local function menuMueve(d) J.sel = (J.sel - 1 + d) % #J.menu + 1; S.toca('menu', .5) end
local function menuCambia(d) local f = J.menu[J.sel]; if f.c then f.c(d); S.toca('menu', .5, 1.2); tocado() end end
local function menuOk() local f = J.menu[J.sel]; if f.a then S.toca('ok', .6); f.a() else f.c(1); S.toca('menu', .5, 1.2) end tocado() end
local function menuAtras()
  if J.pantalla == 'pausa' then J.pantalla = 'carrera' elseif J.pantalla == 'ajustes' then J.menus.ajustes[#J.menus.ajustes].a() elseif J.pantalla == 'final' then aPortada() end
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
    local r = c == C.yo and 8 or 5.5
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
  -- vuelta y tiempo, arriba en el centro
  local cx = W / 2
  texto('Vuelta ' .. min(c.vuelta, C.vueltas) .. '/' .. C.vueltas, cx - 16, 32, 36, BLANCO, 'd', .06)
  texto(tiempo(c.final or C.t), cx + 16, 32, 36, AMAR, nil, .06)
  if mejorVuelta then texto('Mejor vuelta ' .. tiempo(mejorVuelta), cx, 68, 22, BLANCO, 'c', .07) end
  -- puesto, arriba a la derecha (deja sitio al botón de pausa)
  local xd = W - (tactil and 74 * max(1, pad.u / 5.4 / E) or 20)
  local w = texto('/6', xd, 66, 34, BLANCO, 'd', .06)
  texto(c.puesto .. 'º', xd - w - 6, 52, 84, c.puesto == 1 and AMAR or BLANCO, 'd', .04)
  minimapa(22, max(84, 58 / E), 200)
  -- nitro
  for i = 1, 5 do botella(cx - 76 + (i - 1) * 38, H - 34, 17, i <= c.nitros) end
  if c.nitro > 0 then
    lg.setColor(.09, .06, .05, .7); lg.rectangle('fill', cx - 100, H - 76, 200, 12, 6)
    lg.setColor(AZUL); lg.rectangle('fill', cx - 98, H - 74, 196 * max(0, c.nitro / C.manejo.nitroT), 8, 4)
  end
  if (c.contra or 0) > .8 and floor(J.t * 3) % 3 > 0 then texto('¡Sentido contrario!', cx, 190, 60, ROJO, 'c', .05) end
  if C.estado == 'cuenta' then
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

function J.dibuja()
  mide(); colocaPad()
  Mu.dibuja(J.t)
  lg.push(); lg.translate(OX, OY); lg.scale(E)
  local p = J.pantalla
  if p == 'carrera' then marcador()
  else
    lg.push(); lg.origin(); lg.setColor(.06, .03, .02, (p == 'portada' or p == 'final') and .18 or .5); lg.rectangle('fill', 0, 0, lg.getDimensions()); lg.pop()
  end
  if p == 'portada' then
    texto('Polvareda', W / 2, 104, 136, AMAR, 'c', .035)
    local d = P.lista[aj.circuito]
    -- dibujo del circuito elegido, a la izquierda del menú
    local mx, my, mw = W / 2 - 452, 226, 330
    panel(mx, my, mw, 378, .74)
    lg.push(); lg.translate(mx + 24, my + 62); lg.setLineJoin('bevel')
    local t = trazo(aj.circuito, 282 / 330)
    lg.setColor(.09, .06, .05); lg.setLineWidth(16); lg.line(t)
    lg.setColor(d.luz.polvo[1] * (d.noche and .9 or 1), d.luz.polvo[2] * (d.noche and .9 or 1), d.luz.polvo[3]); lg.setLineWidth(9); lg.line(t)
    lg.pop()
    texto(d.nombre, mx + mw / 2, my + 34, 30, AMAR, 'c')
    texto(({barro = 'Lluvia y mucho barro', nieve = 'Nieve y placas de hielo', playa = 'De noche, junto al mar'})[d.id] or 'Tierra seca y grandes saltos', mx + mw / 2, my + 312, 24, BLANCO, 'c')
    local m = mejores[d.id]
    if P.d == d then m = mejorVuelta end
    texto(m and 'Mejor vuelta ' .. tiempo(m) or 'Sin récord todavía', mx + mw / 2, my + 346, 24, GRIS, 'c')
    pintaMenu(W / 2 - 102, 226, 554, 66, 12, 30)
    texto(tactil and 'Palanca: dirección, abajo frena   ·   Gas   ·   Nitro' or 'Flechas: conducir y frenar   ·   Espacio o A: gas   ·   X o B: nitro   ·   P: pausa', W / 2, H - 50, 24, BLANCO, 'c', .07)
    texto('v' .. VERSION, W - 14, H - 18, 18, BLANCO, 'd', .08)
  elseif p == 'pausa' then
    texto('Pausa', W / 2, 110, 90, BLANCO, 'c', .04)
    pintaMenu(W / 2 - 210, 190, 420, 66, 12, 32)
  elseif p == 'ajustes' then
    texto('Ajustes', W / 2, 46, 52, BLANCO, 'c', .05)
    pintaMenu(W / 2 - 320, 86, 640, 50, 7, 26)
    texto(J.menu[J.sel].ayuda or '', W / 2, H - 30, 24, BLANCO, 'c', .07)
  elseif p == 'final' then
    local w = 720
    local x, y = W / 2 - w / 2, 150
    local yo = C.yo
    texto(yo.puesto == 1 and '¡Has ganado!' or 'Has llegado ' .. yo.puesto .. 'º', W / 2, 90, 80, yo.puesto == 1 and AMAR or BLANCO, 'c', .04)
    panel(x, y, w, 356)
    texto('Tiempo', x + w - 210, y + 28, 22, GRIS, 'd'); texto('Mejor vuelta', x + w - 26, y + 28, 22, GRIS, 'd')
    for i, c in ipairs(C.orden) do
      local yy = y + 72 + (i - 1) * 48
      if c == yo then lg.setColor(.93, .24, .16, .85); lg.rectangle('fill', x + 10, yy - 23, w - 20, 46, 12) end
      texto(i .. 'º', x + 62, yy, 30, i == 1 and AMAR or BLANCO, 'd')
      lg.setColor(c.p.c2); lg.rectangle('fill', x + 82, yy - 15, 30, 30, 8); lg.setColor(c.p.c1); lg.rectangle('fill', x + 85, yy - 12, 24, 24, 6)
      texto(c.p.nombre, x + 130, yy, 30, BLANCO)
      texto(c.final and tiempo(c.final) or 'En pista', x + w - 210, yy, 30, BLANCO, 'd'); texto(tiempo(c.mejor), x + w - 26, yy, 30, BLANCO, 'd')
    end
    if record then texto('¡Nuevo récord de vuelta!  ' .. tiempo(mejorVuelta), W / 2, 534, 32, AMAR, 'c', .06) end
    local m = J.menu
    pintaMenu(W / 2 - 180, 562, 360, 60, 10, 30)
  end
  lg.pop()
  if tactil and p == 'carrera' then pintaPad() end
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
  if pendiente then
    pendiente = pendiente - dt
    if pendiente <= 0 then empieza(true) end
  end
  if J.pantalla == 'carrera' then
    if not C.yo.final then leeMandos() end
    J.tic(dt); S.carrera(dt)
    if C.fin > 3.2 then J.pantalla = 'final'; J.menu = J.menus.final; J.sel = 1; S.calla(); S.menu(true) end
  elseif C.demo or J.pantalla == 'final' then J.tic(dt) end
end
function love.draw() J.dibuja() end

function love.keypressed(k)
  tactil = false
  if J.pantalla == 'carrera' then
    if k == 'x' or k == 'lshift' or k == 'rshift' then C.usaNitro(C.yo)
    elseif k == 'escape' or k == 'p' then pausa(); S.menu(true)
    elseif k == 'c' then aj.camara = 3 - aj.camara; tocado() end
    return
  end
  if k == 'up' or k == 'w' then menuMueve(-1) elseif k == 'down' or k == 's' then menuMueve(1)
  elseif k == 'left' or k == 'a' then menuCambia(-1) elseif k == 'right' or k == 'd' then menuCambia(1)
  elseif k == 'return' or k == 'kpenter' or k == 'space' or k == 'z' then menuOk()
  elseif k == 'escape' or k == 'p' or k == 'x' then menuAtras() end
end
function love.gamepadpressed(j, b)
  tactil = false
  if J.pantalla == 'carrera' then
    if b == 'b' or b == 'x' or b == 'rightshoulder' then C.usaNitro(C.yo)
    elseif b == 'start' and not j:isGamepadDown 'back' then pausa(); S.menu(true)
    elseif b == 'y' then aj.camara = 3 - aj.camara; tocado() end
    return
  end
  if b == 'dpup' then menuMueve(-1) elseif b == 'dpdown' then menuMueve(1) elseif b == 'dpleft' then menuCambia(-1) elseif b == 'dpright' then menuCambia(1)
  elseif b == 'a' then menuOk() elseif b == 'b' or b == 'start' then menuAtras() end
end
-- el joystick del mando también mueve los menús
local eje = 0
function love.gamepadaxis(_, a, v)
  if J.pantalla == 'carrera' then if abs(v) > .4 then tactil = false end return end
  if a == 'lefty' then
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
  if J.pantalla ~= 'carrera' then pulsaMenu(x, y) return end
  if (x - pad.px) ^ 2 + (y - pad.py) ^ 2 < (pad.pr * 1.6) ^ 2 then pausa(); S.menu(true) return end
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
function love.mousepressed(x, y, b, esToque) if not esToque and b == 1 and J.pantalla ~= 'carrera' then pulsaMenu(x, y) end end
local function fuera()
  dedos = {}; stick.x, stick.y, pad.ox, pad.oy = 0, 0, nil, nil; dedoA, dedoB = false, false
  if J.pantalla == 'carrera' then pausa() end
end
function love.focus(f) if not f then fuera(); S.menu(false) else S.menu(J.pantalla ~= 'carrera') end end
function love.visible(v) if not v then fuera() end end
J.pad = function(v) tactil = v end
return J
