-- Candela: ciudad abierta vista desde arriba. Menús, controles y marcador.
local Q, M, G, Mu, S = require 'ciudad', require 'coches', require 'gente', require 'dibujo', require 'sonido'
local R, A, P, Mi = require 'red', require 'aire', require 'policia', require 'misiones'
local Go = require 'golpes'
local lg = love.graphics
local floor, min, max, abs, sin, cos, pi = math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.pi
local VERSION = require 'version'
local J = {pantalla = 'portada', t = 0}

-- Ajustes ----------------------------------------------------------------------
local FABRICA = {hora = 1, camara = 1, zoom = 5, trafico = 2, gente = 2, calidad = 3, sonido = 1, fluidez = 1}
local LIM = {hora = {1, 4}, camara = {1, 7}, zoom = {1, 9}, trafico = {1, 3}, gente = {1, 3}, calidad = {1, 3}, sonido = {0, 1}, fluidez = {0, 1}}
local aj = {}
local function aplica()
  Mu.modo, Mu.zoom, Mu.calidad = J.pantalla == 'portada' and 1 or aj.camara, aj.zoom, aj.calidad
  M.trafico = ({9, 20, 30})[aj.trafico]; G.cuantos = ({14, 34, 54})[aj.gente]
  S.efectos = aj.sonido == 1; A.modo = aj.hora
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
local vert = false                                       -- aparato de pie: los menús van en una columna de 540 de ancho
local function mide()
  local w, h = lg.getDimensions()
  local sx, sy, sw, sh = love.window.getSafeArea()
  vert = h > w * 1.15
  E = min(sh / 720, sw / 1000)
  if vert then if J.pantalla == 'juego' then E = min(sh / 720, sw / 700) else E = min(sw / 540, sh / 930) end end
  OX, OY, W, H = sx, sy, sw / E, sh / E
end
local BLANCO, AMAR, GRIS, CORAL, MAR = {1, 1, 1}, {1, .80, .28}, {.78, .84, .86}, {.94, .36, .26}, {.05, .13, .17}
local function panel(x, y, w, h, a) lg.setColor(MAR[1], MAR[2], MAR[3], a or .8); lg.rectangle('fill', x, y, w, h, 18); lg.setColor(1, 1, 1, .10); lg.setLineWidth(2); lg.rectangle('line', x, y, w, h, 18) end

-- Partida ----------------------------------------------------------------------------
local carteles = {}
local function anuncia(s, n) carteles[1] = {s = s, t = 0, n = n or 40} end
local zona, zonaT = nil, 0
local cercano                                            -- coche al que se puede subir
local INICIO = Q.d.inicio                               -- en la Puerta del Sol
local function foco() return M.yo or M.con or G.yo end
local function enCalle() return Go.dentro and Go.proxy or foco() end      -- dentro de un local, para la ciudad sigo en su puerta
-- semilla: solo a dobles; con la misma, los coches aparcados salen iguales en las dos consolas
local function empieza(semilla)
  M.turno = semilla and (R.manda() and 1000 or 1001) or nil
  love.math.setRandomSeed(semilla or os.time())
  M.nueva(INICIO[1], INICIO[2])
  for k = #M.lista, 1, -1 do local c = M.lista[k]; if c.quieto and abs(c.x - INICIO[1] + 15) < 26 and abs(c.y - INICIO[2] - 2.7) < 3 then M.quita(k) end end
  M.aparca(4, INICIO[1] + 5, INICIO[2] + 2.72, pi, 151)
  if semilla then M.aparca(6, INICIO[1] - 7, INICIO[2] + 2.72, pi, 161) end
  G.nueva(INICIO[1] - (semilla and not R.manda() and 3 or 0), INICIO[2]); G.yo.a = pi / 2
  M.refresca(INICIO[1], INICIO[2])
  if not semilla or R.manda() then M.repuebla(INICIO[1], INICIO[2], Mu.seve, true); G.repuebla(INICIO[1], INICIO[2], Mu.seve, true) else J.calma = 1.5 end
  P.nueva(); Mi.nueva(); Go.nueva(); Mu.interior = false
  Mu.limpia(); Mu.sigue(G.yo, false, 0, true)
  carteles, zona, J.bajando, J.subido = {}, nil, false, false
end
function J.sube()
  local p, c = G.yo, cercano
  if M.yo or M.con or p.est ~= 'pie' or not c then return end
  if c.hum then                                          -- lo conduce el otro jugador: voy de pasajero
    M.con = c; J.tc = J.t; p.vx, p.vy, p.amp = 0, 0, 0; J.subido, J.bajando = true, false
    S.aviso{t = 'puerta', x = c.x, y = c.y}; anuncia('Vas con ' .. R.nombre()); R.envia{t = 'puerta', con = true}
    return
  end
  M.toma(c)
  if c.ia then G.baja(c); c.ia = nil; S.aviso{t = 'protesta', x = c.x, y = c.y, c = c}; if P.nivel < 1 then P.delito(1) end end
  c.poli = nil
  M.yo = c; c.quieto, c.golpe, c.mano, c.mando = false, 0, false, 0
  p.vx, p.vy, p.amp = 0, 0, 0
  S.aviso{t = 'puerta', x = c.x, y = c.y}
  anuncia(c.m.nombre); J.subido = true; J.bajando = false
end
function J.baja()
  local c, p = M.yo or M.con, G.yo
  if not c then return end
  if c.vx * c.vx + c.vy * c.vy > 5 then if M.yo then J.bajando = true else anuncia('Espera a que frene', 30) end return end      -- primero frena
  J.bajando = false
  local l = c.m.r + .5
  for _, q in ipairs{{0, -l}, {0, l}, {-c.m.l - l - .3, 0}, {c.m.l + l + .3, 0}} do
    local x, y = c.x + cos(c.a) * q[1] - sin(c.a) * q[2], c.y + sin(c.a) * q[1] + cos(c.a) * q[2]
    local nx, ny = Q.choca(x, y, .36)
    local ok = abs(nx - x) + abs(ny - y) < .4
    for _, o in ipairs(M.cerca) do if o ~= c and ok and M.distancia(o, nx, ny) < o.m.r + .3 then ok = false end end
    if ok then
      p.x, p.y, p.z, p.a, p.vx, p.vy, p.est, p.cab, p.brazos, p.amp = nx, ny, Q.altura(nx, ny), math.atan2(ny - c.y, nx - c.x), 0, 0, 'pie', 0, 0, 0
      if M.yo then c.gas, c.freno, c.mando, c.mano = 0, 0, 0, false; R.envia{t = 'puerta', id = c.id} end
      M.yo, M.con = nil, nil
      S.aviso{t = 'puerta', x = c.x, y = c.y}
      return
    end
  end
  anuncia('No hay sitio para bajar', 30)
end
function J.puerta() if M.yo or M.con then J.baja() elseif cercano then J.sube() else Go.roba() end end
function J.roba() if not (M.yo or M.con) then Go.roba() end end      -- robar tiene además su tecla (R, X en el mando) y su botón: junto a un coche aparcado «puerta» es subir
function J.claxon()
  local c = M.yo
  if not c then return end
  M.avisos[#M.avisos + 1] = {t = 'claxon', c = c, v = 1, x = c.x, y = c.y}
  R.envia{t = 'claxon', id = c.id}
  for _, p in ipairs(G.lista) do                         -- quien está en medio se aparta
    local d, lon, lat = M.distancia(c, p.x, p.y)
    if p.est == 'anda' and not p.rem and lon > 0 and d < 9 and abs(lat) < 2 then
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
  if M.con then botones = {{id = 'puerta', s = 'Bajar', x = x - 13 * u, y = y - 40 * u, r = 7.5 * u, c = {.14, .46, .70}}}
  elseif M.yo then
    botones = {{id = 'gas', s = 'Gas', x = x - 16 * u, y = y - 17 * u, r = 10.5 * u, c = {.16, .62, .38}}, {id = 'freno', s = 'Freno', x = x - 39 * u, y = y - 12.5 * u, r = 8.5 * u, c = CORAL},
      {id = 'mano', s = 'Derrape', x = x - 35 * u, y = y - 32 * u, r = 7.5 * u, c = {.90, .62, .12}}, {id = 'puerta', s = 'Bajar', x = x - 13 * u, y = y - 40 * u, r = 7.5 * u, c = {.14, .46, .70}}}
  else
    botones = {{id = 'gas', s = 'Correr', x = x - 16 * u, y = y - 17 * u, r = 10 * u, c = {.16, .62, .38}}}
    if cercano then botones[2] = {id = 'puerta', s = 'Subir', x = x - 13 * u, y = y - 40 * u, r = 8.5 * u, c = {.14, .46, .70}} end
    if Go.victima then botones[#botones + 1] = {id = 'roba', s = 'Robar', x = x - 37 * u, y = y - 14 * u, r = 8.5 * u, c = CORAL} end
  end
end
local pulsa = {}
local function repasaDedos()
  local n = {}
  for _, d in pairs(dedos) do
    if d.tipo == 'boton' then
      local mejor, q = 1.5, nil
      for _, b in ipairs(botones) do local k = ((d.x - b.x) ^ 2 + (d.y - b.y) ^ 2) ^ .5 / b.r; if k < mejor then mejor, q = k, b end end
      if q and (q.id == 'puerta' or q.id == 'roba') and d.ido then q = nil end
      if q then
        if q.id == 'puerta' then d.ido = true; J.puerta(); d.gastado = true elseif q.id == 'roba' then d.ido = true; J.roba(); d.gastado = true elseif not d.gastado then n[q.id] = true end
      end
    end
  end
  pulsa = n
end
local function leeMandos()
  if P.preso > 0 then return 0, 0, false, M.yo ~= nil, false, false end
  if J.pantalla ~= 'juego' then return 0, 0, false, J.pantalla ~= 'portada' and M.yo and M.yo.vf > .5, false, false end      -- a dobles la ciudad no se para con el menú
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
  elseif M.con then x, y = 0, 0; G.yo.x, G.yo.y = M.con.x, M.con.y
  else                                                   -- la dirección depende de hacia dónde mira la cámara
    local a = Mu.cam.rumbo
    x, y = -y * cos(a) - x * sin(a), -y * sin(a) + x * cos(a)
  end
  Q.t = Q.t + dt
  M.paso(dt); G.paso(dt, x, y, corre)
end
local volverA = 'portada'
-- la policía te ha cogido: fuera del coche, multa y vuelta a empezar
local function detiene()
  local c, p = M.yo or M.con, G.yo
  if c then
    if M.yo then c.vx, c.vy, c.w = 0, 0, 0 end
    J.baja()
    if M.yo or M.con then                                  -- no había hueco: se queda de pie junto al coche
      if M.yo then c.gas, c.freno, c.mando, c.mano = 0, 0, 0, false; R.envia{t = 'puerta', id = c.id} end
      M.yo, M.con, J.bajando = nil, nil, false
      p.x, p.y = Q.choca(c.x - sin(c.a) * (c.m.r + .6), c.y + cos(c.a) * (c.m.r + .6), .36); p.z, p.vx, p.vy, p.est, p.cab, p.brazos = Q.altura(p.x, p.y), 0, 0, 'pie', 0, 0
    end
  end
  p.vx, p.vy = 0, 0
  J.multa = Mi.multa(P.multa); S.toca('fallo', .6)
  if Mi.act and Mi.act.fuga and Mi.act.mia then Mi.falla(true) end
end
function J.tic(dt)
  if M.con and not M.con.hum then                         -- el que conducía se ha bajado: el volante es mío
    local q = M.con; M.con = nil; M.toma(q); q.quieto, q.golpe, q.mano = false, 0, false; M.yo = q; anuncia 'Ahora conduces tú'
  end
  resto = min(resto + dt, .07)
  local h = dt < 1 / 90 and 1 / 120 or 1 / 60              -- en pantallas de 120 Hz, un paso por imagen
  while resto >= h - 1e-4 do paso(h); resto = max(0, resto - h) end
  local o = enCalle()
  if J.pantalla ~= 'portada' and not (J.pantalla == 'ajustes' and volverA == 'portada') then
    local en = M.yo ~= nil or M.con ~= nil
    Go.paso(dt, not en); o = enCalle(); Mu.interior = Go.dentro ~= nil
    if P.paso(dt, o, en or Go.dentro ~= nil, R.vista(Mu.seve)) then Go.sale(); detiene(); o = foco() end
    if not Go.dentro then Mi.paso(dt, o, en) end
  end
  cadaT = cadaT - dt
  if cadaT <= 0 then cadaT = .25; M.refresca(o.x, o.y); G.refresca(o.x, o.y) end
  cadaP = cadaP - dt
  J.calma = max(0, (J.calma or 0) - dt)
  if cadaP <= 0 and J.calma <= 0 then cadaP = .12; local v = R.vista(Mu.seve); M.repuebla(o.x, o.y, v); G.repuebla(o.x, o.y, v) end
  cercano = nil
  if not M.yo and not M.con and G.yo.est == 'pie' and not Go.dentro then
    local b = 1.7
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
  Mu.fuente(dt)
  for _, c in ipairs(M.cerca) do if not c.quieto and (c == M.yo or c.hum or c.golpe > 0) then Mu.humea(c, dt); Mu.frenazo(c) end end
  Mu.mueve(dt); Mu.sigue(foco(), M.yo ~= nil or M.con ~= nil, dt)
  local z = Go.dentro and Go.dentro.nombre or Q.zona(o.x, o.y)
  zonaT = zonaT + dt
  if z ~= zona then zona, zonaT = z, 0 end
  if carteles[1] then carteles[1].t = carteles[1].t + dt; if carteles[1].t > 2.4 then carteles[1] = nil end end
end

-- Menús ----------------------------------------------------------------------------------------
local function lista(n, k, l, ayuda) local b = LIM[k][1]; return {n = n, ayuda = ayuda, v = function() return l[aj[k] - b + 1] end, c = function(d) aj[k] = (aj[k] - b + d) % #l + b end} end
local function filtra(p)                                  -- las filas de dos consolas solo salen cuando sirven
  local t = {}
  for _, f in ipairs(J.menus[p]) do if (not f.red or R.listo() and not R.dentro) and (not f.doble or R.dentro) and (not f.si or f.si()) then t[#t + 1] = f end end
  return t
end
local function abre(p, s) J.pantalla = p; J.menu = filtra(p); J.sel = min(s or 1, #J.menu) end
function J.repasaMenu()                                   -- la otra consola aparece o se va con el menú abierto
  if J.pantalla == 'juego' then return end
  local t = filtra(J.pantalla)
  if #t ~= #J.menu then local f = J.menu[J.sel]; J.menu, J.sel = t, 1; for i, q in ipairs(t) do if q == f then J.sel = i end end end
end
local function ajustes() volverA = J.pantalla; abre 'ajustes' end
local function sigue() J.pantalla = 'juego'; aplica() end
local function pausa() if J.pantalla == 'juego' then abre 'pausa'; S.calla(); guarda() end end
local function juntos(n)
  empieza(n); R.empieza(n); sigue(); Mu.sigue(foco(), false, 0, true)
  anuncia('Juntos: ' .. R.nombre())
end
local function invita()
  local n = love.math.random(1, 2 ^ 30)
  R.partida = n; R.envia{t = 'juntos', de = R.manda()}; juntos(n)
end
local function sueltaCoche()                              -- deja el coche donde está, sin nadie dentro
  local c = M.yo
  if c then c.gas, c.freno, c.mando, c.mano = 0, 0, 0, false; R.envia{t = 'puerta', id = c.id} end
  M.yo, M.con, J.bajando = nil, nil, false
end
local function planta(x, y)
  local p = G.yo
  sueltaCoche(); x, y = Q.choca(x, y, .4)
  p.x, p.y, p.z, p.vx, p.vy, p.est, p.cab, p.brazos = x, y, Q.altura(x, y), 0, 0, 'pie', 0, 0
  M.refresca(x, y); G.refresca(x, y); sigue(); Mu.sigue(p, false, 0, true)
end
local function conElOtro()
  local o = R.donde()
  if not o then sigue() return end
  if o.m then planta(o.x + sin(o.a) * 3, o.y - cos(o.a) * 3) else planta(o.x + 1.2, o.y) end
end
R.al('juntos', function(m)
  if type(m.n) ~= 'number' or R.dentro and m.de ~= true then return end      -- si pulsan los dos, vale la partida de la anfitriona
  if J.pantalla ~= 'juego' then S.toca('ok', .6) end
  juntos(m.n)
end)
R.al('adios', function() local n = R.nombre(); R.sal(); Mi.solo(); anuncia(n .. ' se ha ido', 34) end)
R.al('corta', function() if R.dentro then R.sal(); Mi.solo(); anuncia('Se ha cortado la conexión', 34) end end)
R.al('claxon', function(m) local c = M.por[m.id]; if c then M.avisos[#M.avisos + 1] = {t = 'claxon', c = c, v = 1, x = c.x, y = c.y} end end)
R.al('puerta', function(m)
  if m.con then if M.yo then anuncia(R.nombre() .. ' va contigo', 34); S.aviso{t = 'puerta', x = M.yo.x, y = M.yo.y} end return end
  local c = M.por[m.id]
  if c and c.rem then c.hum = nil; S.aviso{t = 'puerta', x = c.x, y = c.y} end
end)
-- El taller: lo que se compra con el dinero de los encargos
local function taller()
  local t, c = {}, M.yo
  local function compra(p, f) return function() if Mi.dinero < p then anuncia('No te llega el dinero', 32); S.toca('fallo', .5); sigue() return end Mi.dinero = Mi.dinero - p; f(); Mi.guarda(); S.toca('logro', .5); if J.pantalla == 'taller' then taller() end end end
  if c then
    t[#t + 1] = {n = 'Reparar y pintar · 40 €', ayuda = 'Como nuevo y de otro color: si no te están viendo, la policía ya no te reconoce', a = compra(40, function()
      c.danio = 0; local p; repeat p = love.math.random(12) until p ~= floor(c.ropa / 10); M.pinta(c, p * 10 + c.ropa % 10)
      if P.nivel > 0 and (not P.contacto or P.perdido > 0) then P.limpia(); anuncia('Coche repintado: ya no te buscan') elseif P.nivel > 0 then anuncia('Te están viendo: siguen detrás de ti', 34) else anuncia('Coche como nuevo') end
      sigue() end)}
  end
  for _, q in ipairs(Mi.PRECIOS) do
    if Mi.mejoras[q.k] then t[#t + 1] = {n = q.n .. ' · comprado', ayuda = q.ayuda, a = function() end}
    else t[#t + 1] = {n = q.n .. ' · ' .. q.p .. ' €', ayuda = q.ayuda, a = compra(q.p, function() Mi.mejoras[q.k] = true; Mi.aplica() end)} end
  end
  t[#t + 1] = {n = 'Salir', a = sigue}
  local s = J.pantalla == 'taller' and J.sel or 1
  J.menus.taller = t; J.pantalla = 'taller'; J.menu = t; J.sel = min(s, #t); S.calla()
end
Mi.taller = taller
-- Metro: de boca a boca por 2 €.  Piso: se compra en el portal.  Mapa: todo Madrid, con lo que hay que hacer.
local function metro(i)
  local t = {}
  for j, q in ipairs(Mi.METRO) do
    if j ~= i then t[#t + 1] = {n = q[3] .. ' · 2 €', a = function()
      if Mi.dinero < 2 then anuncia('No te llega para el billete', 32); S.toca('fallo', .5); sigue() return end
      Mi.dinero = Mi.dinero - 2; Mi.guarda(); planta(q[1] + 2.6, q[2] + 2.6); Mi.fuera = false; anuncia('Metro: ' .. q[3]); S.toca('ding', .5) end} end
  end
  t[#t + 1] = {n = 'Salir', a = sigue}
  J.menus.metro = t; J.pantalla = 'metro'; J.menu = t; J.sel = 1; J.titulo = 'Metro ' .. Mi.METRO[i][3]; S.calla()
end
local function piso(i)
  local q, t = Mi.PISOS[i], {}
  if Mi.mios[i] then t[1] = {n = 'Es tuyo', ayuda = 'Te da ' .. floor(q.p * .02) .. ' € de alquiler cada dos minutos. Desde la pausa puedes volver a casa', a = sigue}
  else t[1] = {n = 'Comprar · ' .. q.p .. ' €', ayuda = 'Da ' .. floor(q.p * .02) .. ' € de alquiler cada dos minutos, y desde la pausa podrás volver a casa', a = function()
    if Mi.dinero < q.p then anuncia('No te llega el dinero', 32); S.toca('fallo', .5); sigue() return end
    Mi.dinero = Mi.dinero - q.p; Mi.mios[i] = true; Mi.guarda(); S.toca('logro', .5); anuncia('¡' .. q.n .. ' es tuyo!'); sigue() end} end
  t[2] = {n = 'Salir', a = sigue}
  J.menus.piso = t; J.pantalla = 'piso'; J.menu = t; J.sel = 1; J.titulo = q.n; S.calla()
end
Mi.metro, Mi.piso = metro, piso
local function sitiosMapa()                                -- lo que se puede marcar en el mapa
  local t = {}
  for _, l in ipairs(Mi.LISTA) do t[#t + 1] = {x = l.x, y = l.y, n = 'Encargo: ' .. l.nombre} end
  for i, q in ipairs(Mi.TALLERES) do t[#t + 1] = {x = q[1], y = q[2], n = 'Taller'} end
  for i, q in ipairs(Mi.PISOS) do t[#t + 1] = {x = q.x, y = q.y, n = q.n .. (Mi.mios[i] and ' (tuyo)' or ' · ' .. q.p .. ' €')} end
  for _, q in ipairs(Mi.METRO) do t[#t + 1] = {x = q[1], y = q[2], n = 'Metro ' .. q[3]} end
  for _, l in ipairs(Go.locales) do t[#t + 1] = {x = l.px, y = l.py, n = l.nombre} end
  for i, q in ipairs(Mi.POSTALES) do if not Mi.vistas[i] then t[#t + 1] = {x = q[1], y = q[2], n = 'Postal: ' .. q[3]} end end
  return t
end
local function mapa()
  if J.pantalla ~= 'juego' and J.pantalla ~= 'pausa' then return end
  local st, k = sitiosMapa(), 0
  local t = {{n = 'Marcar', v = function() return J.marca and J.marca.n or 'nada' end, c = function(d) k = (k + d) % (#st + 1); J.marca = st[k] end}, {n = 'Volver al juego', a = sigue}}
  J.menus.mapa = t; J.pantalla = 'mapa'; J.menu = t; J.sel = 2; J.sitios = st; S.calla()
end
J.mapa = mapa
J.menus = {
  portada = {{n = 'Jugar juntos', red = true, a = invita}, {n = 'Jugar', a = function() sigue(); Mu.sigue(foco(), false, 0, true) end}, {n = 'Ajustes', a = ajustes}},
  pausa = {{n = 'Seguir', a = sigue}, {n = 'Mapa y encargos', a = function() mapa() end}, {n = 'Volver a casa', si = function() return Mi.casa() ~= nil end, a = function() local c = Mi.casa(); planta(c.x, c.y + 1.2); Mi.fuera = false end}, {n = 'Jugar juntos', red = true, a = invita}, {n = 'Ir con el otro', doble = true, a = conElOtro}, {n = 'Ajustes', a = ajustes},
    {n = 'Volver a la plaza', a = function() if R.dentro then planta(INICIO[1], INICIO[2]) else empieza(); sigue(); Mu.sigue(foco(), false, 0, true) end end}, {n = 'Salir', a = function() R.sal(true); empieza(); abre 'portada' end}},
  ajustes = {
    lista('Hora', 'hora', {'Pasa el día', 'Mañana', 'Atardecer', 'Noche'}, 'Pasa el día: un día entero dura 14 minutos'),
    lista('Cámara', 'camara', {'Desde arriba', 'Detrás', 'Persecución', 'Arriba y gira', 'Cenital', 'Inclinada', 'A ras de calle'}, 'Persecución: baja y pegada a ti, a ras de calle. Desde arriba, Cenital e Inclinada miran siempre al norte'),
    {n = 'Zoom', barra = true, ayuda = 'Más alto: la cámara se acerca', v = function() return aj.zoom end, c = function(d) aj.zoom = max(1, min(9, aj.zoom + d)) end},
    lista('Tráfico', 'trafico', {'Poco', 'Normal', 'Mucho'}, 'Coches en marcha a tu alrededor'),
    lista('Gente', 'gente', {'Poca', 'Normal', 'Mucha'}, 'Personas paseando a tu alrededor'),
    lista('Dibujo', 'calidad', {'Ligero', 'Medio', 'Completo'}, 'Bájalo si el juego va a tirones'),
    lista('Sonido', 'sonido', {'No', 'Sí'}),
    lista('Ver fluidez', 'fluidez', {'No', 'Sí'}, 'Imágenes por segundo, arriba a la derecha. 60 es perfecto'),
    {n = 'Volver', a = function() abre(volverA, 2) end},
  },
}
abre 'portada'
local function tocado() guarda(); aplica() end
local function menuMueve(d) J.sel = (J.sel - 1 + d) % #J.menu + 1; S.toca('menu', .5) end
local function menuCambia(d) local f = J.menu[J.sel]; if f.c then f.c(d); S.toca('menu', .5, 1.2); tocado() end end
local function menuOk() local f = J.menu[J.sel]; if f.a then S.toca('ok', .6); f.a() else f.c(1); S.toca('menu', .5, 1.2) end tocado() end
local function menuAtras() if J.pantalla == 'pausa' or J.pantalla == 'taller' or J.pantalla == 'mapa' or J.pantalla == 'metro' or J.pantalla == 'piso' then sigue() elseif J.pantalla == 'ajustes' then abre(volverA, 2) end tocado() end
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

-- texto largo en varias líneas centradas; y es la última
local function parrafo(s, x, y, n, col, w, borde)
  local _, l = F(n):getWrap(s, w * E)
  for i, q in ipairs(l) do texto((q:gsub('%s+$', '')), x, y - (#l - i) * n * 1.25, n, col, 'c', borde) end
end

-- Marcador -----------------------------------------------------------------------------------------
local planoMini
local VERDES = {[1] = true, [6] = true, [17] = true}       -- plaza de España, el Retiro y el Botánico
local function minimapa(x, y, l)
  local r, D = l / 2, Q.d
  local esc = l / 170                                    -- 170 m de lado
  if not planoMini then
    planoMini = lg.newImage('datos/minimapa.png')
  end
  local o = enCalle()
  lg.push(); lg.translate(x + r, y + r)
  lg.stencil(function() lg.circle('fill', 0, 0, r) end, 'replace', 1); lg.setStencilTest('greater', 0)
  lg.push()
  if Mu.gira then lg.rotate(-Mu.cam.rumbo - pi / 2) end
  lg.scale(esc); lg.translate(-o.x, -o.y)
  lg.setColor(1, 1, 1, .92); lg.draw(planoMini, 0, 0)
  for _, c in ipairs(M.cerca) do
    if c.sirena then lg.setColor(1, 1, 1); lg.circle('fill', c.x, c.y, 5.2); if J.t % .5 < .25 then lg.setColor(.15, .35, 1) else lg.setColor(.55, .75, 1) end; lg.circle('fill', c.x, c.y, 3.8)
    elseif c.ia then lg.setColor(.25, .30, .36); lg.circle('fill', c.x, c.y, 2.6) end
  end
  if not Mi.act then for _, l in ipairs(Mi.LISTA) do lg.setColor(MAR); lg.rectangle('fill', l.x - 5.5, l.y - 5.5, 11, 11, 2); lg.setColor(CORAL); lg.rectangle('fill', l.x - 3.8, l.y - 3.8, 7.6, 7.6, 1.5) end end
  for _, l in ipairs(Go.locales) do lg.setColor(MAR); lg.rectangle('fill', l.px - 5.5, l.py - 5.5, 11, 11, 2); lg.setColor(l.cerrado > 0 and GRIS or AMAR); lg.rectangle('fill', l.px - 3.8, l.py - 3.8, 7.6, 7.6, 1.5) end
  if not Mi.act then for _, q in ipairs(Mi.TALLERES) do lg.setColor(MAR); lg.rectangle('fill', q[1] - 5.5, q[2] - 5.5, 11, 11, 2); lg.setColor(.25, .60, .95); lg.rectangle('fill', q[1] - 3.8, q[2] - 3.8, 7.6, 7.6, 1.5) end end
  for i, q in ipairs(Mi.POSTALES) do if not Mi.vistas[i] then lg.setColor(MAR); lg.circle('fill', q[1], q[2], 4.6); lg.setColor(.98, .93, .78); lg.circle('fill', q[1], q[2], 3.1) end end
  for i, q in ipairs(Mi.PISOS) do lg.setColor(MAR); lg.rectangle('fill', q.x - 5.5, q.y - 5.5, 11, 11, 2); lg.setColor(Mi.mios[i] and {.35, .85, .45} or {.62, .70, .64}); lg.rectangle('fill', q.x - 3.8, q.y - 3.8, 7.6, 7.6, 1.5) end
  for _, q in ipairs(Mi.METRO) do lg.setColor(1, 1, 1); lg.circle('fill', q[1], q[2], 5); lg.setColor(.85, .12, .15); lg.circle('fill', q[1], q[2], 3.9); lg.setColor(.10, .25, .62); lg.rectangle('fill', q[1] - 4.6, q[2] - 1.3, 9.2, 2.6) end
  local ma = J.marca
  if ma then lg.setColor(MAR); lg.circle('fill', ma.x, ma.y, 8); lg.setColor(1, 1, 1); lg.circle('fill', ma.x, ma.y, 6); lg.setColor(.55, .20, .85); lg.circle('fill', ma.x, ma.y, 3.6 + sin(J.t * 5)) end
  local mx, my = Mi.destino()
  if mx then local r = 6 + sin(J.t * 6) * 1.5; lg.setColor(MAR); lg.circle('fill', mx, my, r + 2); lg.setColor(CORAL); lg.circle('fill', mx, my, r); lg.setColor(1, 1, 1); lg.circle('fill', mx, my, r * .4) end
  local otro = R.donde()
  if otro and otro ~= o then lg.setColor(MAR); lg.circle('fill', otro.x, otro.y, 7); lg.setColor(AMAR); lg.circle('fill', otro.x, otro.y, 5) end
  lg.setColor(MAR); lg.translate(o.x, o.y); lg.rotate(o.a); lg.polygon('fill', 9, 0, -6.5, -6.5, -3, 0, -6.5, 6.5); lg.setColor(CORAL); lg.polygon('fill', 6.6, 0, -4.6, -4.4, -2, 0, -4.6, 4.4)
  lg.pop()
  lg.setStencilTest()
  if otro and otro ~= o then                              -- fuera del mapa: un punto en el borde
    local dx, dy = otro.x - o.x, otro.y - o.y
    local d = (dx * dx + dy * dy) ^ .5
    if d * esc > r - 4 then
      local a = math.atan2(dy, dx) - (Mu.gira and Mu.cam.rumbo + pi / 2 or 0)
      lg.setColor(MAR); lg.circle('fill', cos(a) * r, sin(a) * r, 11); lg.setColor(AMAR); lg.circle('fill', cos(a) * r, sin(a) * r, 8)
    end
  end
  if ma then
    local dx, dy = ma.x - o.x, ma.y - o.y
    local d = (dx * dx + dy * dy) ^ .5
    if d < 12 then anuncia('Has llegado: ' .. ma.n, 32); J.marca = nil
    elseif d * esc > r - 4 then local a = math.atan2(dy, dx) - (Mu.gira and Mu.cam.rumbo + pi / 2 or 0); lg.setColor(MAR); lg.circle('fill', cos(a) * r, sin(a) * r, 11); lg.setColor(.62, .30, .92); lg.circle('fill', cos(a) * r, sin(a) * r, 8) end
  end
  if not mx and not ma then                                -- sin encargo ni marca: el más cercano de los que hay
    local b = 1e9
    for _, l in ipairs(Mi.LISTA) do local d = (l.x - o.x) ^ 2 + (l.y - o.y) ^ 2; if d < b then b, mx, my = d, l.x, l.y end end
  end
  if mx then                                               -- el destino, en el borde si cae fuera
    local dx, dy = mx - o.x, my - o.y
    if (dx * dx + dy * dy) ^ .5 * esc > r - 4 then
      local a = math.atan2(dy, dx) - (Mu.gira and Mu.cam.rumbo + pi / 2 or 0)
      lg.setColor(MAR); lg.circle('fill', cos(a) * r, sin(a) * r, 11); lg.setColor(CORAL); lg.circle('fill', cos(a) * r, sin(a) * r, 8)
    end
  end
  lg.setColor(MAR[1], MAR[2], MAR[3], .85); lg.setLineWidth(5); lg.circle('line', 0, 0, r, 48)
  lg.pop()
end
-- En la calle: aros en el suelo, flecha al destino, luces de las patrullas -------------------------------
local MAPA = {x = 24, y = 92, w = 900}
local function pintaMapa()
  if not planoMini then planoMini = lg.newImage('datos/minimapa.png') end
  local mw, mh = planoMini:getDimensions()
  MAPA.x, MAPA.y = vert and W / 2 - 260 or 24, vert and 84 or 92
  MAPA.w = vert and 520 or W - 382                                         -- el ancho que deja la lista de la derecha: en el iPad la pantalla es más cuadrada
  local e = MAPA.w / mw
  MAPA.e, MAPA.h = e, mh * e
  local x0, y0 = MAPA.x, MAPA.y
  lg.setColor(MAR); lg.rectangle('fill', x0 - 5, y0 - 5, MAPA.w + 10, MAPA.h + 10, 8)
  lg.setColor(1, 1, 1); lg.draw(planoMini, x0, y0, 0, e)
  local function cuadro(x, y, c, r) r = r or 6; lg.setColor(MAR); lg.rectangle('fill', x0 + x * e - r - 1.5, y0 + y * e - r - 1.5, r * 2 + 3, r * 2 + 3, 3); lg.setColor(c); lg.rectangle('fill', x0 + x * e - r, y0 + y * e - r, r * 2, r * 2, 2) end
  local function punto(x, y, c, r) r = r or 4; lg.setColor(MAR); lg.circle('fill', x0 + x * e, y0 + y * e, r + 1.5); lg.setColor(c); lg.circle('fill', x0 + x * e, y0 + y * e, r) end
  local CREMA, AZUL, VERDE, GRISV = {.98, .93, .78}, {.25, .60, .95}, {.35, .85, .45}, {.62, .70, .64}
  for i, q in ipairs(Mi.POSTALES) do if not Mi.vistas[i] then punto(q[1], q[2], CREMA, 3.2) end end
  for _, l in ipairs(Go.locales) do cuadro(l.px, l.py, l.cerrado > 0 and GRIS or AMAR, 4) end
  for _, q in ipairs(Mi.METRO) do punto(q[1], q[2], {.85, .12, .15}, 5); lg.setColor(.10, .25, .62); lg.rectangle('fill', x0 + q[1] * e - 6, y0 + q[2] * e - 1.6, 12, 3.2) end
  for i, q in ipairs(Mi.PISOS) do cuadro(q.x, q.y, Mi.mios[i] and VERDE or GRISV, 6) end
  for _, q in ipairs(Mi.TALLERES) do cuadro(q[1], q[2], AZUL, 6) end
  for _, l in ipairs(Mi.LISTA) do cuadro(l.x, l.y, CORAL, 7); if not vert then texto(l.nombre, x0 + l.x * e, y0 + l.y * e - 18, 17, BLANCO, 'c', .1) end end
  local mx, my = Mi.destino()
  if mx then punto(mx, my, CORAL, 8 + sin(J.t * 6) * 2); punto(mx, my, BLANCO, 3) end
  local ma = J.marca
  if ma then punto(ma.x, ma.y, BLANCO, 9); punto(ma.x, ma.y, {.62, .30, .92}, 5 + sin(J.t * 5)); texto(ma.n, max(x0 + 90, min(x0 + MAPA.w - 90, x0 + ma.x * e)), y0 + ma.y * e + 22, 19, BLANCO, 'c', .1) end
  local otro = R.donde()
  if otro then punto(otro.x, otro.y, AMAR, 7) end
  local o = enCalle()
  lg.push(); lg.translate(x0 + o.x * e, y0 + o.y * e); lg.rotate(o.a or 0); lg.setColor(MAR); lg.polygon('fill', 15, 0, -10, -10, -5, 0, -10, 10); lg.setColor(CORAL); lg.polygon('fill', 11, 0, -7, -7, -3, 0, -7, 7); lg.pop()
  -- a la derecha: qué hay que hacer
  local x, y, xd, paso = x0 + MAPA.w + 24, y0 + 8, W - 22, 27
  if vert then x, y, xd = x0 + 6, y0 + MAPA.h + 62, x0 + 514; paso = min(34, (H - 150 - y - 90) / (#Mi.LISTA + 5)) end      -- de pie, debajo del mapa
  local function fila(c, s, d, redondo) if redondo then lg.setColor(c); lg.circle('fill', x + 8, y, 7) else lg.setColor(c); lg.rectangle('fill', x + 1, y - 7, 14, 14, 3) end; texto(s, x + 26, y, 21, BLANCO, nil, .1); if d then texto(d, xd, y, 21, AMAR, 'd', .1) end; y = y + paso end
  texto('Encargos', x, y, 26, AMAR, nil, .09); y = y + 32
  for _, l in ipairs(Mi.LISTA) do fila(CORAL, l.nombre, (Mi.hechos[l.k] or 0) > 0 and 'hecho ' .. Mi.hechos[l.k] or 'por hacer') end
  y = y + 10; texto('Por la ciudad', x, y, 26, AMAR, nil, .09); y = y + 32
  local pn, pt = Mi.postales()
  fila(CREMA, 'Postales', pn .. ' de ' .. pt, true)
  fila(AMAR, 'Locales con caja', #Go.locales .. '')
  local np = 0; for i in ipairs(Mi.PISOS) do if Mi.mios[i] then np = np + 1 end end
  fila(VERDE, 'Pisos en venta', np .. ' de ' .. #Mi.PISOS)
  fila({.85, .12, .15}, 'Metro, 2 €', #Mi.METRO .. ' bocas', true)
  fila(AZUL, 'Talleres', #Mi.TALLERES .. '')
  y = y + 6; texto('Alquileres: ' .. Mi.renta() .. ' € cada 2 min', x, y, 19, GRIS, nil, .1)
  texto(floor(Mi.dinero) .. ' €', xd, vert and 42 or 50, 38, AMAR, 'd', .07)
  texto('Madrid', vert and W / 2 or x0, vert and 40 or 50, 56, BLANCO, vert and 'c' or nil, .05)
  texto(tactil and 'Toca el mapa para marcar a dónde ir' or 'Izquierda y derecha: marcar a dónde ir', x0, y0 + MAPA.h + 30, 22, GRIS, nil, .09)
  if vert then pintaMenu(x0, H - 138, 520, 58, 10, 24) else pintaMenu(x, H - 138, W - 22 - x, 52, 8, 20) end
end
local function tocaMapa(lx, ly)                           -- marca el sitio más cercano al dedo, o el punto tal cual
  if not MAPA.e or lx < MAPA.x or lx > MAPA.x + MAPA.w or ly < MAPA.y or ly > MAPA.y + MAPA.h then return end
  local x, y = (lx - MAPA.x) / MAPA.e, (ly - MAPA.y) / MAPA.e
  if J.marca and (J.marca.x - x) ^ 2 + (J.marca.y - y) ^ 2 < (16 / MAPA.e) ^ 2 then J.marca = nil; S.toca('menu', .5) return true end
  local b, m = (22 / MAPA.e) ^ 2, {x = x, y = y, n = 'tu marca'}
  for _, q in ipairs(J.sitios or {}) do local d = (q.x - x) ^ 2 + (q.y - y) ^ 2; if d < b then b, m = d, q end end
  J.marca = m; S.toca('ok', .5); return true
end
J.tocaMapa = tocaMapa
local function aSuelo(x, y, z) local w, h = lg.getDimensions(); local px, py = Mu.proyecta(x, y, z); if px then return (px * w - OX) / E, (py * h - OY) / E end end
local function aro(x, y, r, col, a)
  local t, z = {}, Q.altura(x, y) + .08
  for k = 0, 23 do local px, py = aSuelo(x + cos(k * pi / 12) * r, y + sin(k * pi / 12) * r, z); if not px then return end t[#t + 1] = px; t[#t + 1] = py end
  lg.setColor(col[1], col[2], col[3], .22 * a); lg.polygon('fill', t)
  lg.setColor(col[1], col[2], col[3], a); lg.setLineWidth(5); lg.polygon('line', t)
end
local function estrella(x, y, r, llena)
  local t = {}
  for k = 0, 9 do local a, q = -pi / 2 + k * pi / 5, k % 2 == 0 and r or r * .45; t[#t + 1] = x + cos(a) * q; t[#t + 1] = y + sin(a) * q end
  local tri = love.math.triangulate(t)
  lg.setColor(MAR[1], MAR[2], MAR[3], .9); lg.setLineWidth(6); lg.polygon('line', t)
  if llena then lg.setColor(AMAR) else lg.setColor(.35, .40, .44, .8) end
  for _, q in ipairs(tri) do lg.polygon('fill', q) end
end
local function enLaCalle()
  lg.setBlendMode('add')                                  -- destellos azules sobre las patrullas
  for _, c in ipairs(M.cerca) do
    if c.sirena then
      local f = (J.t * 2.6 + c.id * .37) % 1
      for s = -1, 1, 2 do
        local x, y = aSuelo(c.x - cos(c.a) * .25 - sin(c.a) * .3 * s, c.y - sin(c.a) * .25 + cos(c.a) * .3 * s, c.z + 1.62)
        local on = (s < 0) == (f < .5)
        if x and on then
          local k = 1 - abs((f % .5) * 4 - 1) * .5
          local q = {.2, .4, 1}                              -- la policía española lleva las dos luces azules
          for i = 1, 3 do lg.setColor(q[1], q[2], q[3], (.10 + .12 * i) * k * (.6 + .4 * A.noche)); lg.circle('fill', x, y, (34 - i * 9) * (.7 + .5 * A.noche)) end
        end
      end
    end
  end
  lg.setBlendMode('alpha')
  local o = foco()
  for _, l in ipairs(Go.locales) do                       -- puertas de los locales que se pueden atracar
    if not Go.dentro and (l.px - o.x) ^ 2 + (l.py - o.y) ^ 2 < 60 ^ 2 then
      local c = l.cerrado > 0 and GRIS or AMAR
      aro(l.px, l.py, 1.2, c, .75 + .2 * sin(J.t * 4))
      local x, y = aSuelo(l.px, l.py, 2.4)
      if x and y > 30 then texto(l.cerrado > 0 and l.nombre .. ' (cerrado)' or l.nombre, x, y - 14, 26, c, 'c', .09) end
    end
  end
  local p = Go.victima                                     -- a quién se le puede quitar la cartera ahora mismo
  if p and not M.yo and not M.con then
    aro(p.x, p.y, .75, CORAL, .8 + .2 * sin(J.t * 8))
    local x, y = aSuelo(p.x, p.y, 2.25)
    if x and y > 30 then texto('Robar', x, y - 12, 22, CORAL, 'c', .09) end
  end
  if Go.dentro and Go.atraco > 0 and not Go.hecho then    -- cuánto falta para llevarse la caja
    local f = min(1, Go.atraco / Go.dentro.t.t)
    lg.setColor(MAR); lg.rectangle('fill', W / 2 - 164, 96, 328, 30, 12); lg.setColor(AMAR); lg.rectangle('fill', W / 2 - 158, 102, 316 * f, 18, 7)
  end
  for i, q in ipairs(Mi.POSTALES) do
    if not Mi.vistas[i] and (q[1] - o.x) ^ 2 + (q[2] - o.y) ^ 2 < 80 ^ 2 then
      aro(q[1], q[2], 2.2, {1, .95, .80}, .65 + .2 * sin(J.t * 4))
      local x, y = aSuelo(q[1], q[2], 2.4)
      if x and y > 30 then texto(q[3], x, y - 14, 22, {1, .95, .80}, 'c', .09) end
    end
  end
  for i, q in ipairs(Mi.PISOS) do
    if (q.x - o.x) ^ 2 + (q.y - o.y) ^ 2 < 60 ^ 2 then
      local c = Mi.mios[i] and {.45, .95, .55} or {.75, .90, .78}
      aro(q.x, q.y, 1.2, c, .75 + .2 * sin(J.t * 4))
      local x, y = aSuelo(q.x, q.y, 2.4)
      if x and y > 30 then texto(Mi.mios[i] and 'Tu piso' or 'Se vende piso · ' .. q.p .. ' €', x, y - 14, 24, c, 'c', .09) end
    end
  end
  if J.marca and (J.marca.x - o.x) ^ 2 + (J.marca.y - o.y) ^ 2 < 120 ^ 2 then aro(J.marca.x, J.marca.y, 3, {.72, .45, 1}, .8) end
  if not Mi.act then
    for _, q in ipairs(Mi.TALLERES) do
      if (q[1] - o.x) ^ 2 + (q[2] - o.y) ^ 2 < 70 ^ 2 then
        aro(q[1], q[2], 2.6, {.35, .70, 1}, .75 + .2 * sin(J.t * 4))
        local x, y = aSuelo(q[1], q[2], 2.2)
        if x and y > 30 then texto('Taller', x, y - 14, 26, {.55, .82, 1}, 'c', .09) end
      end
    end
    for _, l in ipairs(Mi.LISTA) do
      if (l.x - o.x) ^ 2 + (l.y - o.y) ^ 2 < 70 ^ 2 then
        aro(l.x, l.y, 2.6, AMAR, .75 + .2 * sin(J.t * 4))
        local x, y = aSuelo(l.x, l.y, 2.7)
        if x and y > 30 then texto(l.nombre, x, y - 14, 26, AMAR, 'c', .09) end
      end
    end
  else
    local mx, my, mr = Mi.destino()
    if mx then
      aro(mx, my, mr, CORAL, .8 + .2 * sin(J.t * 6))
      local x, y = aSuelo(mx, my, 3.4 + sin(J.t * 5) * .3)
      local d = ((mx - o.x) ^ 2 + (my - o.y) ^ 2) ^ .5
      if x and x > 60 and x < W - 60 and y > 170 and y < H - 70 then
        lg.setColor(MAR); lg.polygon('fill', x - 22, y - 30, x + 22, y - 30, x, y + 6); lg.setColor(CORAL); lg.polygon('fill', x - 15, y - 26, x + 15, y - 26, x, y - 1)
      else                                                 -- fuera de la pantalla: flecha en el borde y metros que faltan
        local a = math.atan2(my - o.y, mx - o.x) - Mu.cam.rumbo - pi / 2
        local k = min((W / 2 - 110) / max(.01, abs(cos(a))), (H / 2 - 120) / max(.01, abs(sin(a))))
        local cx, cy = W / 2 + cos(a) * k, H / 2 + 20 + sin(a) * k
        lg.push(); lg.translate(cx, cy); lg.rotate(a)
        lg.setColor(MAR); lg.polygon('fill', 30, 0, -16, -24, -6, 0, -16, 24); lg.setColor(CORAL); lg.polygon('fill', 23, 0, -11, -17, -3, 0, -11, 17)
        lg.pop()
        texto(floor(d / 10 + .5) * 10 .. ' m', cx - cos(a) * 44, cy - sin(a) * 44, 24, BLANCO, 'c', .09)
      end
    end
  end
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
  local o = R.donde()
  if o and o ~= foco() then                               -- el nombre del otro jugador sobre su cabeza
    local x, y = Mu.proyecta(o.x, o.y, (o.z or 0) + (o.m and 2.6 or 2.3))
    if x and x > 0 and x < 1 and y > .02 and y < 1 and not o.dice then texto(R.nombre(), (x * w - OX) / E, (y * h - OY) / E - 14, 24, AMAR, 'c', .1) end
  end
  local c = cercano
  if c then                                              -- flecha sobre el coche al que puedes subir
    local x, y = Mu.proyecta(c.x, c.y, c.z + 2.5 + sin(J.t * 5) * .15)
    if x then local X, Y = (x * w - OX) / E, (y * h - OY) / E; lg.setColor(MAR); lg.polygon('fill', X - 19, Y - 26, X + 19, Y - 26, X, Y + 5); lg.setColor(AMAR); lg.polygon('fill', X - 13, Y - 22, X + 13, Y - 22, X, Y - 1) end
  end
end
local fps, fpsT, fpsN, peor = 60, 0, 0, 0
local function reloj(t) t = max(0, math.ceil(t)); return floor(t / 60) .. ':' .. string.format('%02d', t % 60) end
local function marcador()
  enLaCalle()
  globos()
  local yM = max(74, 58 / E)
  texto(floor(Mi.dinero) .. ' €', W - 24, yM + 8, 34, AMAR, 'd', .07)
  if P.nivel > 0 then
    local a = P.perdido > 2 and J.t % .5 < .25                -- parpadean cuando te están perdiendo
    for k = 1, 3 do if not (a and k <= P.nivel) then estrella(W - 132 + k * 34, yM + 52, 15, k <= P.nivel) end end
  end
  local m = Mi.act
  if m then
    local s = m.l.nombre .. ' · ' .. m.que .. (#m.puntos > 1 and ' ' .. m.paso .. ' de ' .. #m.puntos or '')
    local w = F(28):getWidth(s .. '   0:00') / E
    texto(s, W / 2 - w / 2, 34, 28, BLANCO, nil, .08)
    texto(reloj(m.t), W / 2 + w / 2, 34, 28, m.t < 10 and J.t % .5 < .25 and CORAL or AMAR, 'd', .08)
  end
  minimapa(20, yM, 170); J.miniY = yM
  texto(zona or '', 105, yM + 190, 24, BLANCO, 'c', .08)
  local nc = not Go.dentro and Q.nombreCalle(enCalle().x, enCalle().y)
  if nc then texto(nc, 105, yM + 216, 18, GRIS, 'c', .09) end
  if zonaT < 2.8 and zona then local a = min(1, zonaT * 4) * min(1, (2.8 - zonaT) * 2); texto(zona, W / 2, 84, 52, {1, 1, 1, a}, 'c', .05) end
  local q = carteles[1]
  if q then local a = min(1, q.t * 8) * min(1, (2.4 - q.t) * 3); texto(q.s, W / 2, 146, q.n, {AMAR[1], AMAR[2], AMAR[3], a}, 'c', .06) end
  local ayuda
  if M.yo then
    if J.t0 and J.t - J.t0 < 9 then ayuda = tactil and 'Para bajar, pulsa Bajar' or 'Espacio: derrape · H: claxon · Intro: bajar' end
    J.t0 = J.t0 or J.t
    local v = floor((M.yo.vx ^ 2 + M.yo.vy ^ 2) ^ .5 * 3.6 + .5)
    texto(v, W / 2 - 4, H - 40, 46, BLANCO, 'd', .06); texto('km/h', W / 2 + 4, H - 35, 24, GRIS, nil, .08)
  elseif M.con then if J.t - (J.tc or 0) < 6 then ayuda = tactil and 'Para bajar, pulsa Bajar' or 'Intro: bajar' end
  elseif cercano then ayuda = (tactil and 'Pulsa Subir' or 'Intro (o Y en el mando): subir') .. (cercano.hum and ' con ' .. R.nombre() or ' al coche')
  elseif not J.subido then ayuda = 'Acércate a un coche para conducirlo'
  elseif zonaT > 3 and zonaT < 12 and not Go.robos then ayuda = 'A pie puedes robar carteras y entrar en los locales con toldo (cuadros amarillos del mapa)' end
  if not ayuda and not Mi.act and not M.con and J.subido and Mi.total() == 0 and zonaT > 3 then ayuda = 'Los cuadros rojos del mapa son encargos: para junto a quien te saluda' end
  if Mi.pista then ayuda = Mi.pista end
  if Go.victima and not M.yo and not M.con then ayuda = tactil and 'Pulsa Robar' or 'R (o X en el mando): robarle la cartera' end
  if Go.pista then ayuda = Go.pista end
  if ayuda then parrafo(ayuda, W / 2, (M.yo and H - 86 or H - 40) - (vert and tactil and 58 * pad.u / E or 0), 26, BLANCO, W - 40, .08) end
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
local function dibujaVert(p)                              -- los menús con el aparato de pie
  local c, x, n = W / 2, W / 2 - 250, #J.menu
  local ayuda = J.menu[J.sel].ayuda
  local dinero = 'Tienes ' .. floor(Mi.dinero) .. ' €'
  if p == 'portada' then
    texto('Candela', c, H * .2, 124, BLANCO, 'c', .035)
    texto('Madrid a tu aire', c, H * .2 + 90, 38, AMAR, 'c', .07)
    pintaMenu(c - 210, H * .46, 420, 86, 16, 42)
    local m = R.motivo()
    if R.listo() then texto('Conectado con ' .. R.nombre(), c, H - 126, 26, AMAR, 'c', .08)
    elseif m == 'otra version' then parrafo('La otra consola tiene otra versión: pulsa Actualizar en las dos', c, H - 126, 26, AMAR, 500, .08)
    elseif m == 'fuera' or m == 'otro juego' then texto('Abre Candela también en la otra consola', c, H - 126, 26, AMAR, 'c', .08) end
    texto(tactil and 'Toca para elegir' or 'Flechas e Intro, o el mando', c, H - 82, 28, BLANCO, 'c', .08)
    texto('Versión ' .. VERSION .. ', prueba', c, H - 42, 22, GRIS, 'c', .08)
    if Mi.dinero > 0 then texto(floor(Mi.dinero) .. ' €', W - 20, 40, 36, AMAR, 'd', .07) end
  elseif p == 'mapa' then pintaMapa()
  elseif p == 'pausa' then
    texto('Pausa', c, H * .14, 100, BLANCO, 'c', .04)
    local paso = min(96, (H * .86 - 110) / n); pintaMenu(c - 220, H * .14 + 86, 440, paso * .86, paso * .14, 34)
  elseif p == 'ajustes' then
    texto('Ajustes', c, 60, 60, BLANCO, 'c', .05)
    local paso = min(84, (H - 220) / n); pintaMenu(x, 112, 500, paso * .87, paso * .13, 26)
  elseif p == 'metro' then
    texto(J.titulo or '', c + 20, 48, #(J.titulo or '') > 18 and 36 or 46, BLANCO, 'c', .05); texto(dinero, c, 98, 30, AMAR, 'c', .07)
    local paso = min(72, (H - 150) / n); pintaMenu(x, 130, 500, paso * .87, paso * .13, 28)
  else                                                    -- taller y piso
    texto(p == 'taller' and 'Taller' or J.titulo or '', c + (p == 'taller' and 0 or 10), H * .14, p == 'taller' and 84 or min(56, 56 * 480 / F(56):getWidth(J.titulo or ' ') * E), BLANCO, 'c', .05); texto(dinero, c, H * .14 + 72, 34, AMAR, 'c', .07)
    pintaMenu(x, H * .14 + 120, 500, 78, 14, 28)
  end
  if ayuda and p ~= 'mapa' then parrafo(ayuda, c, H - 24, 24, BLANCO, 500, .08) end
end
local ultimoDt = .016
function J.dibuja()
  mide(); colocaPad()
  Mu.dibuja(J.t, foco(), M.yo ~= nil or M.con ~= nil, ultimoDt)
  lg.push(); lg.translate(OX, OY); lg.scale(E)
  local p = J.pantalla
  if p == 'juego' then
    marcador()
    if P.preso > 0 then
      local a = min(1, (2.6 - P.preso) * 4) * min(1, P.preso * 3)
      lg.push(); lg.origin(); lg.setColor(.02, .05, .12, .55 * a); lg.rectangle('fill', 0, 0, lg.getDimensions()); lg.pop()
      texto('¡Detenido!', W / 2, 200, 96, {1, 1, 1, a}, 'c', .04)
      texto((J.multa or 0) > 0 and 'Multa: ' .. J.multa .. ' €' or 'Esta vez te dejan ir sin multa', W / 2, 276, 36, {AMAR[1], AMAR[2], AMAR[3], a}, 'c', .07)
    end
  else lg.push(); lg.origin(); lg.setColor(.02, .06, .09, p == 'portada' and .16 or .5); lg.rectangle('fill', 0, 0, lg.getDimensions()); lg.pop() end
  if vert and p ~= 'juego' then dibujaVert(p)
  elseif p == 'portada' then
    texto('Candela', W / 2, 190, 150, BLANCO, 'c', .035)
    texto('Madrid a tu aire', W / 2, 286, 34, AMAR, 'c', .07)
    pintaMenu(W / 2 - 170, #J.menu > 2 and 372 or 400, 340, 66, 12, 34)
    local m = R.motivo()
    if R.listo() then texto('Conectado con ' .. R.nombre(), W / 2, H - 90, 24, AMAR, 'c', .08)
    elseif m == 'otra version' then texto('La otra consola tiene otra versión: pulsa Actualizar en las dos', W / 2, H - 90, 24, AMAR, 'c', .08)
    elseif m == 'fuera' or m == 'otro juego' then texto('Abre Candela también en la otra consola', W / 2, H - 90, 24, AMAR, 'c', .08) end
    texto(tactil and 'Toca para elegir' or 'Flechas e Intro, o el mando', W / 2, H - 58, 24, BLANCO, 'c', .08)
    texto('Versión ' .. VERSION .. ', prueba', W / 2, H - 28, 20, GRIS, 'c', .08)
    if Mi.dinero > 0 then texto(floor(Mi.dinero) .. ' €', W - 24, 40, 34, AMAR, 'd', .07) end
  elseif p == 'pausa' then
    texto('Pausa', W / 2, 150, 84, BLANCO, 'c', .04); pintaMenu(W / 2 - 200, 226, 400, 66, 12, 32)
  elseif p == 'mapa' then pintaMapa()
  elseif p == 'metro' or p == 'piso' then
    texto(J.titulo or '', W / 2, p == 'metro' and 56 or 150, p == 'metro' and 52 or 64, BLANCO, 'c', .05); texto('Tienes ' .. floor(Mi.dinero) .. ' €', W / 2, p == 'metro' and 100 or 206, 28, AMAR, 'c', .07)
    if p == 'metro' then pintaMenu(W / 2 - 230, 128, 460, 40, 6, 24) else pintaMenu(W / 2 - 270, 262, 540, 62, 10, 29); texto(J.menu[J.sel].ayuda or '', W / 2, H - 50, 25, BLANCO, 'c', .08) end
  elseif p == 'taller' then
    texto('Taller', W / 2, 120, 76, BLANCO, 'c', .04); texto('Tienes ' .. floor(Mi.dinero) .. ' €', W / 2, 186, 32, AMAR, 'c', .07)
    pintaMenu(W / 2 - 270, 232, 540, 62, 10, 29)
    texto(J.menu[J.sel].ayuda or '', W / 2, H - 50, 25, BLANCO, 'c', .08)
  elseif p == 'ajustes' then
    texto('Ajustes', W / 2, 62, 56, BLANCO, 'c', .05); pintaMenu(W / 2 - 310, 104, 620, 50, 7, 26)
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
  lee(); Mi.lee(); mide(); S.carga(); S.inventa(); Mu.carga(); aplica()
  P.aviso, Mi.cartel, Mi.suena = anuncia, anuncia, function(n) S.toca(n, .55) end; Go.aviso, Go.suena, Go.salto = anuncia, Mi.suena, function() Mu.limpia(); Mu.sigue(G.yo, false, 0, true) end
  empieza()
  if love.filesystem.getInfo('dev.lua') then require('dev')(J, aj, aplica) end
end
function love.update(dt)
  fpsT, fpsN = fpsT + dt, fpsN + 1
  if fpsT > .5 then fps = fpsN / fpsT; fpsT, fpsN = 0, 0 end
  dt = min(dt, .07)
  J.t = J.t + dt; ultimoDt = dt
  R.mueve(dt); J.repasaMenu()
  if J.pantalla == 'juego' then J.tic(dt); S.paso(dt)
  elseif R.dentro then J.tic(dt)
  elseif J.pantalla == 'portada' or J.pantalla == 'ajustes' and volverA == 'portada' then
    local o = {x = 270 + sin(J.t * .045) * 150, y = 180 + sin(J.t * .07) * 80, z = 0}          -- la cámara pasea por la ciudad
    J.tic(dt); Mu.cam.incl = math.rad(52); Mu.cam.x, Mu.cam.y = o.x, o.y; Mu.cam.dist = 74
  end
  R.envio(dt)
end
function love.draw() J.dibuja() end

function love.keypressed(k)
  tactil = false
  if J.pantalla == 'juego' then
    if k == 'return' or k == 'kpenter' or k == 'e' or k == 'f' then J.puerta()
    elseif k == 'escape' or k == 'p' then pausa()
    elseif k == 'h' then J.claxon()
    elseif k == 'r' then J.roba()
    elseif k == 'm' or k == 'tab' then J.mapa()
    elseif k == 'c' then aj.camara = aj.camara % 7 + 1; tocado() end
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
    elseif b == 'x' then J.roba()
    elseif b == 'back' then J.mapa()
    elseif b == 'start' and not j:isGamepadDown 'back' then pausa()
    elseif b == 'leftshoulder' then J.claxon()
    elseif b == 'rightstick' then aj.camara = aj.camara % 7 + 1; tocado() end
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
  if J.pantalla == 'mapa' and J.tocaMapa(lx, ly) then return end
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
  do local lx, ly = (x - OX) / E, (y - OY) / E; if J.miniY and lx > 10 and lx < 200 and ly > J.miniY - 10 and ly < J.miniY + 180 then J.mapa() return end end      -- tocar el minimapa abre el mapa entero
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
