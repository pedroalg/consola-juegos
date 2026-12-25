-- Candela: ciudad abierta vista desde arriba. Menús, controles y marcador.
local Q, M, G, Mu, S = require 'ciudad', require 'coches', require 'gente', require 'dibujo', require 'sonido'
local lg = love.graphics
local floor, min, max, abs, sin, cos, pi = math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.pi
local VERSION = require 'version'
local J = {pantalla = 'portada', t = 0}

-- Ajustes ----------------------------------------------------------------------
local FABRICA = {camara = 1, zoom = 5, trafico = 2, gente = 2, calidad = 3, sonido = 1, fluidez = 1}
local LIM = {camara = {1, 2}, zoom = {1, 9}, trafico = {1, 3}, gente = {1, 3}, calidad = {1, 3}, sonido = {0, 1}, fluidez = {0, 1}}
local aj = {}
local function aplica()
  Mu.modo, Mu.zoom, Mu.calidad = J.pantalla == 'portada' and 1 or aj.camara, aj.zoom, aj.calidad
  M.trafico = ({9, 20, 30})[aj.trafico]; G.cuantos = ({14, 34, 54})[aj.gente]
  S.efectos = aj.sonido == 1
end
local function guarda() local t = {}; for k in pairs(FABRICA) do t[#t + 1] = k .. '=' .. aj[k] end love.filesystem.write('ajustes.txt', table.concat(t, '\n')) end
local function lee()
  for k, v in pairs(FABRICA) do aj[k] = v end
  for k, v in (love.filesystem.read('ajustes.txt') or ''):gmatch('(%w+)=(%d+)') do if LIM[k] then aj[k] = max(LIM[k][1], min(LIM[k][2], tonumber(v))) end end
end

-- Textos -------------------------------------------------------------------------
local fuentes = {}
local E, OX, OY, W, H = 1, 0, 0, 1280, 720              -- unidades de 720 de alto que ocupan todo el ancho
local function F(n)
  local r = max(6, floor(n * E + .5))
  if not fuentes[r] then fuentes[r] = lg.newFont('font/baloo2-bold.ttf', r) end
  return fuentes[r]
end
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
    lg.setColor(.05, .09, .12, col[4] or 1)
    for i = 0, 7 do local a = i * pi / 4; lg.print(s, px + cos(a) * b, py + sin(a) * b) end
    lg.print(s, px, py + b * 1.6)
  end
  lg.setColor(col); lg.print(s, px, py)
  lg.pop()
  return w / E
end
local function mide()
  local sx, sy, sw, sh = love.window.getSafeArea()
  E = min(sh / 720, sw / 1000)
  OX, OY, W, H = sx, sy, sw / E, sh / E
end
local BLANCO, AMAR, GRIS, CORAL, MAR = {1, 1, 1}, {1, .80, .28}, {.78, .84, .86}, {.94, .36, .26}, {.05, .13, .17}
local function panel(x, y, w, h, a) lg.setColor(MAR[1], MAR[2], MAR[3], a or .8); lg.rectangle('fill', x, y, w, h, 18); lg.setColor(1, 1, 1, .10); lg.setLineWidth(2); lg.rectangle('line', x, y, w, h, 18) end

-- Partida ----------------------------------------------------------------------------
local carteles = {}
local function anuncia(s, n) carteles[1] = {s = s, t = 0, n = n or 40} end
local zona, zonaT = nil, 0
local cercano                                            -- coche al que se puede subir
local INICIO = {209, 190.3}
local function foco() return M.yo or G.yo end
local function empieza()
  love.math.setRandomSeed(os.time())
  M.nueva(INICIO[1], INICIO[2])
  for k = #M.lista, 1, -1 do local c = M.lista[k]; if c.quieto and abs(c.x - 214) < 6 and abs(c.y - 193) < 3 then table.remove(M.lista, k) end end
  M.aparca(4, 214, 193.02, pi, {.90, .22, .14})
  G.nueva(INICIO[1], INICIO[2]); G.yo.a = pi / 2
  M.refresca(INICIO[1], INICIO[2])
  M.repuebla(INICIO[1], INICIO[2], Mu.seve, true); G.repuebla(INICIO[1], INICIO[2], Mu.seve, true)
  Mu.limpia(); Mu.sigue(G.yo, false, 0, true)
  carteles, zona, J.bajando, J.subido = {}, nil, false, false
end
function J.sube()
  local p, c = G.yo, cercano
  if M.yo or p.est ~= 'pie' or not c then return end
  if c.ia then G.baja(c); c.ia = nil; S.aviso{t = 'protesta', x = c.x, y = c.y, c = c} end
  M.yo = c; c.quieto, c.golpe, c.mano, c.mando = false, 0, false, 0
  p.vx, p.vy, p.amp = 0, 0, 0
  S.aviso{t = 'puerta', x = c.x, y = c.y}
  anuncia(c.m.nombre); J.subido = true; J.bajando = false
end
function J.baja()
  local c, p = M.yo, G.yo
  if not c then return end
  if c.vx * c.vx + c.vy * c.vy > 5 then J.bajando = true return end      -- primero frena
  J.bajando = false
  local l = c.m.r + .5
  for _, q in ipairs{{0, -l}, {0, l}, {-c.m.l - l - .3, 0}, {c.m.l + l + .3, 0}} do
    local x, y = c.x + cos(c.a) * q[1] - sin(c.a) * q[2], c.y + sin(c.a) * q[1] + cos(c.a) * q[2]
    local nx, ny = Q.choca(x, y, .36)
    local ok = abs(nx - x) + abs(ny - y) < .4
    for _, o in ipairs(M.cerca) do if o ~= c and ok and M.distancia(o, nx, ny) < o.m.r + .3 then ok = false end end
    if ok then
      p.x, p.y, p.z, p.a, p.vx, p.vy, p.est, p.cab, p.brazos, p.amp = nx, ny, Q.altura(nx, ny), math.atan2(ny - c.y, nx - c.x), 0, 0, 'pie', 0, 0, 0
      M.yo = nil; c.gas, c.freno, c.mando, c.mano = 0, 0, 0, false
      S.aviso{t = 'puerta', x = c.x, y = c.y}
      return
    end
  end
  anuncia('No hay sitio para bajar', 30)
end
function J.puerta() if M.yo then J.baja() else J.sube() end end
function J.claxon()
  local c = M.yo
  if not c then return end
  M.avisos[#M.avisos + 1] = {t = 'claxon', c = c, v = 1, x = c.x, y = c.y}
  for _, p in ipairs(G.lista) do                         -- quien está en medio se aparta
    local d, lon, lat = M.distancia(c, p.x, p.y)
    if p.est == 'anda' and lon > 0 and d < 9 and abs(lat) < 2 then
      p.est, p.t = 'salta', 0; local s = lat >= 0 and 1 or -1
      p.vx, p.vy = -sin(c.a) * s * 4.5, cos(c.a) * s * 4.5; p.ha = math.atan2(p.vy, p.vx); G.dice(p, 'susto', 1.6)
    end
  end
end

-- Controles -----------------------------------------------------------------------------
local movil, tactil = false, false
local dedos, stick = {}, {x = 0, y = 0}
local pad = {}
local botones = {}
local function colocaPad()
  local w, h = lg.getDimensions()
  local sx, sy, sw, sh = love.window.getSafeArea()
  local u = min(min(w, h) / 100, 4.2)
  pad.u, pad.sr = u, 13 * u
  pad.sx, pad.sy = sx + 22 * u, sy + sh - 22 * u
  pad.px, pad.py, pad.pr = sx + sw - 8 * u, sy + 8 * u, 5 * u
  local x, y = sx + sw, sy + sh
  if M.yo then
    botones = {{id = 'gas', s = 'Gas', x = x - 16 * u, y = y - 17 * u, r = 10.5 * u, c = {.16, .62, .38}}, {id = 'freno', s = 'Freno', x = x - 39 * u, y = y - 12.5 * u, r = 8.5 * u, c = CORAL},
      {id = 'mano', s = 'Derrape', x = x - 35 * u, y = y - 32 * u, r = 7.5 * u, c = {.90, .62, .12}}, {id = 'puerta', s = 'Bajar', x = x - 13 * u, y = y - 40 * u, r = 7.5 * u, c = {.14, .46, .70}}}
  else
    botones = {{id = 'gas', s = 'Correr', x = x - 16 * u, y = y - 17 * u, r = 10 * u, c = {.16, .62, .38}}}
    if cercano then botones[2] = {id = 'puerta', s = 'Subir', x = x - 13 * u, y = y - 40 * u, r = 8.5 * u, c = {.14, .46, .70}} end
  end
end
local pulsa = {}
local function repasaDedos()
  local n = {}
  for _, d in pairs(dedos) do
    if d.tipo == 'boton' then
      local mejor, q = 1.5, nil
      for _, b in ipairs(botones) do local k = ((d.x - b.x) ^ 2 + (d.y - b.y) ^ 2) ^ .5 / b.r; if k < mejor then mejor, q = k, b end end
      if q and q.id == 'puerta' and d.ido then q = nil end
      if q then
        if q.id == 'puerta' then d.ido = true; J.puerta(); d.gastado = true elseif not d.gastado then n[q.id] = true end
      end
    end
  end
  pulsa = n
end
local function leeMandos()
  local k = love.keyboard.isDown
  local x, y, gas, fre, mano, corre = 0, 0, false, false, false, false
  if k('left', 'a') then x = x - 1 end
  if k('right', 'd') then x = x + 1 end
  if k('up', 'w') then y = y - 1 end
  if k('down', 's') then y = y + 1 end
  gas = k('up', 'w', 'z'); fre = k('down', 's', 'x'); mano = k('space')
  corre = k('z', 'x', 'space', 'lshift', 'rshift')
  for _, j in ipairs(love.joystick.getJoysticks()) do
    if j:isGamepad() then
      local ax, ay = j:getGamepadAxis 'leftx', j:getGamepadAxis 'lefty'
      if ax * ax + ay * ay > .03 then x, y = x + ax * 1.15, y + ay * 1.15 end
      if j:isGamepadDown 'dpleft' then x = x - 1 end
      if j:isGamepadDown 'dpright' then x = x + 1 end
      if j:isGamepadDown 'dpup' then y = y - 1 end
      if j:isGamepadDown 'dpdown' then y = y + 1 end
      if j:isGamepadDown 'a' or j:getGamepadAxis 'triggerright' > .3 then gas, corre = true, true end
      if j:isGamepadDown 'b' or j:getGamepadAxis 'triggerleft' > .3 then fre = true end
      if j:isGamepadDown('x', 'rightshoulder') then mano = true end
    end
  end
  if tactil then
    x, y = x + stick.x * 1.2, y + stick.y * 1.2
    gas, fre, mano, corre = gas or pulsa.gas, fre or pulsa.freno, mano or pulsa.mano, corre or pulsa.gas
  end
  return max(-1, min(1, x)), max(-1, min(1, y)), gas, fre, mano, corre
end

-- Un paso de juego --------------------------------------------------------------------------
local resto, cadaT, cadaP = 0, 0, 0
local function paso(dt)
  local x, y, gas, fre, mano, corre = leeMandos()
  local c = M.yo
  if c then
    if fre then gas = false end
    if J.bajando then gas, fre = false, true; if c.vf < .5 then fre = false end end
    c.mando, c.gas, c.freno, c.mano = abs(x) > .1 and x or 0, gas and 1 or 0, fre and 1 or 0, mano or J.bajando and c.vf < 2 or false
    if J.bajando then J.baja() end
    x, y = 0, 0
  else                                                   -- la dirección depende de hacia dónde mira la cámara
    local a = Mu.cam.rumbo
    x, y = -y * cos(a) - x * sin(a), -y * sin(a) + x * cos(a)
  end
  Q.t = Q.t + dt
  M.paso(dt); G.paso(dt, x, y, corre)
end
function J.tic(dt)
  resto = min(resto + dt, .07)
  while resto >= 1 / 60 - 1e-4 do paso(1 / 60); resto = max(0, resto - 1 / 60) end
  local o = foco()
  cadaT = cadaT - dt
  if cadaT <= 0 then cadaT = .25; M.refresca(o.x, o.y); G.refresca(o.x, o.y) end
  cadaP = cadaP - dt
  if cadaP <= 0 then cadaP = .12; M.repuebla(o.x, o.y, Mu.seve); G.repuebla(o.x, o.y, Mu.seve) end
  cercano = nil
  if not M.yo and G.yo.est == 'pie' then
    local b = 1.5
    for _, c in ipairs(M.cerca) do
      if (c.x - o.x) ^ 2 + (c.y - o.y) ^ 2 < 40 then
        local d = M.distancia(c, o.x, o.y) - c.m.r
        if d < b and c.vx * c.vx + c.vy * c.vy < 30 then b, cercano = d, c end
      end
    end
  end
  for _, a in ipairs(M.avisos) do
    S.aviso(a); Mu.estalla(a.t, a.x, a.y, a.v)
    if a.t == 'golpe' and a.c == M.yo then Mu.tiembla(min(.8, a.v / 15)) end
    if a.t == 'atropello' and a.c == G.yo then Mu.tiembla(.7) end
  end
  M.avisos = {}
  for _, c in ipairs(M.cerca) do if not c.quieto and (c == M.yo or c.golpe > 0) then Mu.humea(c, dt); Mu.frenazo(c) end end
  Mu.mueve(dt); Mu.sigue(o, M.yo ~= nil, dt)
  local z = Q.zona(o.x, o.y)
  zonaT = zonaT + dt
  if z ~= zona then zona, zonaT = z, 0 end
  if carteles[1] then carteles[1].t = carteles[1].t + dt; if carteles[1].t > 2.4 then carteles[1] = nil end end
end

-- Menús ----------------------------------------------------------------------------------------
local function lista(n, k, l, ayuda) local b = LIM[k][1]; return {n = n, ayuda = ayuda, v = function() return l[aj[k] - b + 1] end, c = function(d) aj[k] = (aj[k] - b + d) % #l + b end} end
local volverA = 'portada'
local function abre(p, s) J.pantalla = p; J.menu = J.menus[p]; J.sel = s or 1 end
local function ajustes() volverA = J.pantalla; abre 'ajustes' end
local function sigue() J.pantalla = 'juego'; aplica() end
local function pausa() if J.pantalla == 'juego' then abre 'pausa'; S.calla(); guarda() end end
J.menus = {
  portada = {{n = 'Jugar', a = function() sigue(); Mu.sigue(foco(), false, 0, true) end}, {n = 'Ajustes', a = ajustes}},
  pausa = {{n = 'Seguir', a = sigue}, {n = 'Ajustes', a = ajustes}, {n = 'Volver a la plaza', a = function() empieza(); sigue(); Mu.sigue(foco(), false, 0, true) end}, {n = 'Salir', a = function() empieza(); abre 'portada' end}},
  ajustes = {
    lista('Cámara', 'camara', {'Desde arriba', 'Detrás'}, 'Desde arriba, siempre mirando al norte; o baja y detrás de ti'),
    {n = 'Zoom', barra = true, ayuda = 'Más alto: la cámara se acerca', v = function() return aj.zoom end, c = function(d) aj.zoom = max(1, min(9, aj.zoom + d)) end},
    lista('Tráfico', 'trafico', {'Poco', 'Normal', 'Mucho'}, 'Coches en marcha a tu alrededor'),
    lista('Gente', 'gente', {'Poca', 'Normal', 'Mucha'}, 'Personas paseando a tu alrededor'),
    lista('Dibujo', 'calidad', {'Ligero', 'Medio', 'Completo'}, 'Bájalo si el juego va a tirones'),
    lista('Sonido', 'sonido', {'No', 'Sí'}),
    lista('Ver fluidez', 'fluidez', {'No', 'Sí'}, 'Imágenes por segundo, arriba a la derecha. 60 es perfecto'),
    {n = 'Volver', a = function() abre(volverA, 2) end},
  },
}
J.menu, J.sel = J.menus.portada, 1
local function tocado() guarda(); aplica() end
local function menuMueve(d) J.sel = (J.sel - 1 + d) % #J.menu + 1; S.toca('menu', .5) end
local function menuCambia(d) local f = J.menu[J.sel]; if f.c then f.c(d); S.toca('menu', .5, 1.2); tocado() end end
local function menuOk() local f = J.menu[J.sel]; if f.a then S.toca('ok', .6); f.a() else f.c(1); S.toca('menu', .5, 1.2) end tocado() end
local function menuAtras() if J.pantalla == 'pausa' then sigue() elseif J.pantalla == 'ajustes' then abre(volverA, 2) end tocado() end
local function pintaMenu(x, y, w, alto, hueco, n)
  for i, f in ipairs(J.menu) do
    local yy = y + (i - 1) * (alto + hueco)
    f.x, f.y, f.w, f.h = x, yy, w, alto
    local s = i == J.sel
    if s then lg.setColor(CORAL[1], CORAL[2], CORAL[3], .96) else lg.setColor(MAR[1], MAR[2], MAR[3], .80) end
    lg.rectangle('fill', x, yy, w, alto, alto * .3)
    local cy = yy + alto * .52
    if f.v then
      texto(f.n, x + 24, cy, n, s and BLANCO or GRIS)
      local cx, r = x + w * .70, w * .25
      lg.setColor(1, 1, 1, s and .95 or .55)
      for l = -1, 1, 2 do local a = cx + l * r; lg.polygon('fill', a + l * 9, yy + alto / 2, a - l * 5, yy + alto / 2 - 10, a - l * 5, yy + alto / 2 + 10) end
      if f.barra then
        for k = 1, 9 do lg.setColor(1, k <= f.v() and .80 or 1, k <= f.v() and .28 or 1, k <= f.v() and 1 or .22); lg.rectangle('fill', cx - r * .56 + (k - 1) * r * .125, yy + alto * .30, r * .09, alto * .40, 3) end
      else texto(f.v(), cx, cy, n, s and BLANCO or AMAR, 'c') end
    else texto(f.n, x + w / 2, cy, n, s and BLANCO or GRIS, 'c') end
  end
end

-- Marcador -----------------------------------------------------------------------------------------
local planoMini
local function minimapa(x, y, l)
  local r, D = l / 2, Q.d
  local esc = l / 170                                    -- 170 m de lado
  if not planoMini then
    planoMini = lg.newCanvas(960, 720, {dpiscale = 1})
    lg.push('all'); lg.reset(); lg.setCanvas(planoMini); lg.clear(.80, .76, .66)
    lg.scale(2); lg.translate(40, 44)
    lg.setColor(.30, .62, .74); lg.rectangle('fill', -40, 276, 600, 100); lg.setColor(.94, .84, .62); lg.rectangle('fill', D.playa, D.costa, 400, 17)
    lg.setColor(.97, .96, .93); lg.rectangle('fill', D.X[1] - 6, D.Y[1] - 6, D.X[#D.X] - D.X[1] + 12, D.Y[#D.Y] - D.Y[1] + 12)
    for k, m in ipairs(D.manzanas) do if m.calle then lg.setColor(k == 8 and {.62, .76, .50} or {.80, .76, .66}); lg.rectangle('fill', m.r[1], m.r[2], m.r[3] - m.r[1], m.r[4] - m.r[2], 3) end end
    lg.setColor(.66, .60, .52)
    for _, c in ipairs(D.cajas) do local w, h = c[3] - c[1], c[4] - c[2]; if w > 5 and h > 5 and w < 60 and h < 60 then lg.rectangle('fill', c[1], c[2], w, h) end end
    lg.pop()
  end
  local o = foco()
  lg.push(); lg.translate(x + r, y + r)
  lg.stencil(function() lg.circle('fill', 0, 0, r) end, 'replace', 1); lg.setStencilTest('greater', 0)
  lg.push()
  if Mu.modo == 2 then lg.rotate(-Mu.cam.rumbo - pi / 2) end
  lg.scale(esc); lg.translate(-o.x, -o.y)
  lg.setColor(1, 1, 1, .92); lg.draw(planoMini, -40, -44, 0, .5)
  for _, c in ipairs(M.cerca) do if c.ia then lg.setColor(.25, .30, .36); lg.circle('fill', c.x, c.y, 2.6) end end
  lg.setColor(MAR); lg.translate(o.x, o.y); lg.rotate(o.a); lg.polygon('fill', 9, 0, -6.5, -6.5, -3, 0, -6.5, 6.5); lg.setColor(CORAL); lg.polygon('fill', 6.6, 0, -4.6, -4.4, -2, 0, -4.6, 4.4)
  lg.pop()
  lg.setStencilTest()
  lg.setColor(MAR[1], MAR[2], MAR[3], .85); lg.setLineWidth(5); lg.circle('line', 0, 0, r, 48)
  lg.pop()
end
local function globos()
  local w, h = lg.getDimensions()
  for _, p in ipairs(G.lista) do
    local q = p.dice
    if q then
      local x, y = Mu.proyecta(p.x, p.y, p.z + 2.15)
      if x and x > 0 and x < 1 and y > .02 and y < 1 then
        local X, Y = (x * w - OX) / E, (y * h - OY) / E
        local a = min(1, q.t * 4)
        local f = F(21); local tw = f:getWidth(q.s) / E + 24
        lg.setColor(1, 1, 1, .95 * a); lg.rectangle('fill', X - tw / 2, Y - 44, tw, 34, 14); lg.polygon('fill', X - 8, Y - 12, X + 8, Y - 12, X, Y)
        texto(q.s, X, Y - 27, 21, {.10, .14, .18, a}, 'c')
      end
    end
  end
  local c = cercano
  if c then                                              -- flecha sobre el coche al que puedes subir
    local x, y = Mu.proyecta(c.x, c.y, c.z + 2.5 + sin(J.t * 5) * .15)
    if x then local X, Y = (x * w - OX) / E, (y * h - OY) / E; lg.setColor(MAR); lg.polygon('fill', X - 19, Y - 26, X + 19, Y - 26, X, Y + 5); lg.setColor(AMAR); lg.polygon('fill', X - 13, Y - 22, X + 13, Y - 22, X, Y - 1) end
  end
end
local fps, fpsT, fpsN, peor = 60, 0, 0, 0
local function marcador()
  globos()
  local yM = max(74, 58 / E)
  minimapa(20, yM, 170)
  texto(zona or '', 105, yM + 190, 24, BLANCO, 'c', .08)
  if zonaT < 2.8 and zona then local a = min(1, zonaT * 4) * min(1, (2.8 - zonaT) * 2); texto(zona, W / 2, 84, 52, {1, 1, 1, a}, 'c', .05) end
  local q = carteles[1]
  if q then local a = min(1, q.t * 8) * min(1, (2.4 - q.t) * 3); texto(q.s, W / 2, 146, q.n, {AMAR[1], AMAR[2], AMAR[3], a}, 'c', .06) end
  local ayuda
  if M.yo then
    if J.t0 and J.t - J.t0 < 9 then ayuda = tactil and 'Para bajar, pulsa Bajar' or 'Espacio: derrape · H: claxon · Intro: bajar' end
    J.t0 = J.t0 or J.t
    local v = floor((M.yo.vx ^ 2 + M.yo.vy ^ 2) ^ .5 * 3.6 + .5)
    texto(v, W / 2 - 4, H - 40, 46, BLANCO, 'd', .06); texto('km/h', W / 2 + 4, H - 35, 24, GRIS, nil, .08)
  elseif cercano then ayuda = tactil and 'Pulsa Subir' or 'Intro (o Y en el mando): subir al coche'
  elseif not J.subido then ayuda = 'Acércate a un coche para conducirlo' end
  if ayuda then texto(ayuda, W / 2, M.yo and H - 86 or H - 40, 26, BLANCO, 'c', .08) end
  if aj.fluidez == 1 then texto(floor(fps + .5) .. ' fps', W - (tactil and 60 * max(1, pad.u / 5.4 / E) or 0) - 22, 28, 22, fps > 52 and {.6, 1, .7} or fps > 28 and AMAR or CORAL, 'd', .09) end
end
local function pintaPad()
  local u = pad.u
  for _, b in ipairs(botones) do
    local on = pulsa[b.id]
    lg.setColor(.03, .08, .10, .30); lg.circle('fill', b.x, b.y, b.r + u * .6)
    lg.setColor(b.c[1], b.c[2], b.c[3], on and .88 or .46); lg.circle('fill', b.x, b.y, b.r)
    lg.setColor(1, 1, 1, .7); lg.setLineWidth(u * .4); lg.circle('line', b.x, b.y, b.r)
    local f = F(min(b.r * .50, b.r * 2.6 / #b.s) / E); lg.setFont(f); lg.setColor(1, 1, 1, .95); lg.print(b.s, floor(b.x - f:getWidth(b.s) / 2), floor(b.y - f:getHeight() / 2))
  end
  local x, y = pad.ox or pad.sx, pad.oy or pad.sy
  lg.setColor(.03, .08, .10, .28); lg.circle('fill', x, y, pad.sr)
  lg.setColor(1, 1, 1, .45); lg.setLineWidth(u * .4); lg.circle('line', x, y, pad.sr)
  lg.setColor(1, 1, 1, .62); lg.circle('fill', x + stick.x * pad.sr * .62, y + stick.y * pad.sr * .62, pad.sr * .40)
  lg.setColor(.03, .08, .10, .45); lg.circle('fill', pad.px, pad.py, pad.pr)
  lg.setColor(1, 1, 1, .85); lg.rectangle('fill', pad.px - u * 1.7, pad.py - u * 1.8, u * 1.2, u * 3.6, 1); lg.rectangle('fill', pad.px + u * .5, pad.py - u * 1.8, u * 1.2, u * 3.6, 1)
end
local ultimoDt = .016
function J.dibuja()
  mide(); colocaPad()
  Mu.dibuja(J.t, foco(), M.yo ~= nil, ultimoDt)
  lg.push(); lg.translate(OX, OY); lg.scale(E)
  local p = J.pantalla
  if p == 'juego' then marcador()
  else lg.push(); lg.origin(); lg.setColor(.02, .06, .09, p == 'portada' and .16 or .5); lg.rectangle('fill', 0, 0, lg.getDimensions()); lg.pop() end
  if p == 'portada' then
    texto('Candela', W / 2, 190, 150, BLANCO, 'c', .035)
    texto('Una ciudad para perderse', W / 2, 286, 34, AMAR, 'c', .07)
    pintaMenu(W / 2 - 170, 400, 340, 66, 12, 34)
    texto(tactil and 'Toca para elegir' or 'Flechas e Intro, o el mando', W / 2, H - 58, 24, BLANCO, 'c', .08)
    texto('Versión ' .. VERSION .. ', prueba', W / 2, H - 28, 20, GRIS, 'c', .08)
  elseif p == 'pausa' then
    texto('Pausa', W / 2, 150, 84, BLANCO, 'c', .04); pintaMenu(W / 2 - 200, 236, 400, 66, 12, 32)
  elseif p == 'ajustes' then
    texto('Ajustes', W / 2, 62, 56, BLANCO, 'c', .05); pintaMenu(W / 2 - 310, 112, 620, 54, 8, 27)
    texto(J.menu[J.sel].ayuda or '', W / 2, H - 50, 25, BLANCO, 'c', .08)
  end
  lg.pop()
  if tactil and p == 'juego' then pintaPad() end
end

-- LÖVE ------------------------------------------------------------------------------------------------
function love.load()
  local so = love.system.getOS()
  movil = so == 'iOS' or so == 'Android'
  tactil = movil
  lee(); mide(); S.carga(); Mu.carga(); aplica(); empieza()
  if love.filesystem.getInfo('dev.lua') then require('dev')(J, aj, aplica) end
end
function love.update(dt)
  fpsT, fpsN = fpsT + dt, fpsN + 1
  if fpsT > .5 then fps = fpsN / fpsT; fpsT, fpsN = 0, 0 end
  dt = min(dt, .07)
  J.t = J.t + dt; ultimoDt = dt
  if J.pantalla == 'juego' then J.tic(dt); S.paso(dt)
  elseif J.pantalla == 'portada' or J.pantalla == 'ajustes' and volverA == 'portada' then
    local o = {x = 208 + sin(J.t * .045) * 90, y = 172 + sin(J.t * .07) * 55, z = 0}          -- la cámara pasea por la ciudad
    J.tic(dt); Mu.cam.incl = math.rad(52); Mu.cam.x, Mu.cam.y = o.x, o.y; Mu.cam.dist = 74
  end
end
function love.draw() J.dibuja() end

function love.keypressed(k)
  tactil = false
  if J.pantalla == 'juego' then
    if k == 'return' or k == 'kpenter' or k == 'e' or k == 'f' then J.puerta()
    elseif k == 'escape' or k == 'p' then pausa()
    elseif k == 'h' then J.claxon()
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
  if J.pantalla == 'juego' then
    if b == 'y' then J.puerta()
    elseif b == 'start' and not j:isGamepadDown 'back' then pausa()
    elseif b == 'leftshoulder' then J.claxon()
    elseif b == 'rightstick' then aj.camara = 3 - aj.camara; tocado() end
    return
  end
  if b == 'dpup' then menuMueve(-1) elseif b == 'dpdown' then menuMueve(1) elseif b == 'dpleft' then menuCambia(-1) elseif b == 'dpright' then menuCambia(1)
  elseif b == 'a' then menuOk() elseif b == 'b' or b == 'start' then menuAtras() end
end
local eje = 0
function love.gamepadaxis(_, a, v)
  if J.pantalla == 'juego' then if abs(v) > .4 then tactil = false end return end
  if a == 'lefty' then if abs(v) > .6 and eje == 0 then eje = 1; menuMueve(v > 0 and 1 or -1) elseif abs(v) < .3 then eje = 0 end end
end

local function mueveStick(x, y)
  local dx, dy = (x - pad.ox) / pad.sr, (y - pad.oy) / pad.sr
  local l = max(1, (dx * dx + dy * dy) ^ .5)
  stick.x, stick.y = dx / l, dy / l
end
local function pulsaMenu(x, y)
  local lx, ly = (x - OX) / E, (y - OY) / E
  for i, f in ipairs(J.menu) do
    if f.x and lx >= f.x and lx <= f.x + f.w and ly >= f.y - 4 and ly <= f.y + f.h + 4 then
      J.sel = i
      if f.v then menuCambia(lx < f.x + f.w * .70 and lx > f.x + f.w * .38 and -1 or 1) else menuOk() end
      return
    end
  end
end
function love.touchpressed(id, x, y)
  tactil = true
  if J.pantalla ~= 'juego' then pulsaMenu(x, y) return end
  if (x - pad.px) ^ 2 + (y - pad.py) ^ 2 < (pad.pr * 1.6) ^ 2 then pausa() return end
  if x < lg.getWidth() * .5 then
    for _, d in pairs(dedos) do if d.tipo == 'stick' then return end end
    pad.ox, pad.oy = x, max(pad.sy - pad.sr, min(pad.sy + pad.sr * .4, y))      -- la palanca nace donde cae el pulgar
    dedos[id] = {tipo = 'stick'}; mueveStick(x, y)
  else dedos[id] = {tipo = 'boton', x = x, y = y}; repasaDedos() end
end
function love.touchmoved(id, x, y)
  local d = dedos[id]
  if not d then return end
  if d.tipo == 'stick' then mueveStick(x, y) else d.x, d.y = x, y; repasaDedos() end
end
function love.touchreleased(id)
  local d = dedos[id]
  dedos[id] = nil
  if d and d.tipo == 'stick' then stick.x, stick.y, pad.ox, pad.oy = 0, 0, nil, nil end
  repasaDedos()
end
function love.mousepressed(x, y, b, esToque) if not esToque and b == 1 and J.pantalla ~= 'juego' then pulsaMenu(x, y) end end
local function fuera()
  dedos, pulsa = {}, {}; stick.x, stick.y, pad.ox, pad.oy = 0, 0, nil, nil
  pausa(); S.calla()
end
function love.focus(f) if not f then fuera() end end
function love.visible(v) if not v then fuera() end end
J.pad = function(v) tactil = v end
J.empieza, J.sigue = empieza, sigue
J.cercano = function() return cercano end
return J
