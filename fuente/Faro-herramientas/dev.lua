-- Pruebas dentro del juego (no va en el .love). GZ = fotos | juega | red | cover. Lo lanza probar.sh.
local M, J, R = require "motor", require "juego", require "red"
local GZ, SAL = os.getenv "GZ", os.getenv "SAL" or "/tmp/faro"
local W, H = 1280, 720
local function toque(x, y) -- en coordenadas del juego
  local w, h = love.graphics.getDimensions()
  local e = math.min(w / W, h / H)
  love.touchpressed(1, (w - W * e) / 2 + x * e, (h - H * e) / 2 + y * e)
end
local function toqueEn(i) local x, y = require "dibujo".centro(J.n, J.n.piezas[i]); toque(x, y) end
local function espera(s) local t = love.timer.getTime(); while love.timer.getTime() - t < s do coroutine.yield() end end
local function foto(nombre)
  local hecho
  love.graphics.captureScreenshot(function(im)
    local f = assert(io.open(SAL .. "/" .. nombre .. ".png", "wb")); f:write(im:encode "png":getString()); f:close(); hecho = true
  end)
  while not hecho do coroutine.yield() end
end
-- Resuelve el nivel tocando la pantalla; con `n`, solo n toques
local function resuelve(n)
  local s = M.cercana(J.n)
  for i, o in pairs(s) do
    while J.n.piezas[i].o ~= o do
      if n and n <= 0 then return end
      toqueEn(i); if n then n = n - 1 end
    end
  end
end
local tecla = function(k) love.keypressed(k) end

local pruebas = {}

-- La carátula: el faro reparte luz blanca con el prisma. Lo de abajo lo tapa el nombre del cartucho.
function pruebas.cover()
  local D, g = require "dibujo", love.graphics
  local demo = { t = .3, cambio = -9, haz = {}, avisos = {}, hecho = true }
  demo.n = M.crea { w = 5, h = 5, { "faro", 3, 4, o = 3, c = 7, fija = true }, { "prisma", 3, 3, o = 1 }, { "espejo", 1, 3, o = 1 },
    { "espejo", 5, 3, o = 0 }, { "barco", 1, 1, c = 1 }, { "barco", 3, 1, c = 2 }, { "barco", 5, 1, c = 4 } }
  demo.n.piezas[4].y = 3
  demo.idx = M.indice(demo.n)
  for _, p in ipairs(demo.n.piezas) do p.ang, p.meta, p.golpe = p.o, p.o, 0 end
  demo.entra, demo.sale, demo.luz, demo.dist = M.luz(demo.n, demo.idx)
  for _ = 1, 40 do J.actualiza(1 / 60, demo) end
  local cv = g.newCanvas(512, 512, { dpiscale = 1, msaa = 4 })
  g.setCanvas { cv, stencil = true }; g.clear(.1, .1, .105); g.origin(); g.translate(256, 0); g.scale(.86); g.translate(-590, -80)
  D.tablero(demo, { cursores = {} })
  g.setCanvas()
  local f = io.open(SAL .. "/cover.png", "wb"); f:write(cv:newImageData():encode "png":getString()); f:close()
end

function pruebas.fotos()
  local T = os.getenv "TACTIL"
  espera(.8); if T then toque(1200, 700) end
  foto "titulo"
  toque(300, 620); espera(.2); foto "ayuda"
  toque(1130, 60); toque(300, 330); espera(.2); foto "mapa"
  toque(360, 180); espera(.6); if not T then tecla "left" end; foto "n01"
  resuelve(); espera(1.3); foto "n01-fin"
  local nn = {}
  for n in (os.getenv "NIVELES" or "5 12 18 24"):gmatch "%d+" do nn[#nn + 1] = tonumber(n) end
  for _, n in ipairs(nn) do
    A_haz("nivel", n); if not T then tecla "right" end
    resuelve(2); if not T then tecla "right" end
    A_haz "pista"; espera(.7); foto(("n%02d"):format(n)); resuelve(); espera(1.3); foto(("n%02d-fin"):format(n))
  end
  toque(1184, 100); tecla "escape"; espera(.1); foto "x"
end

-- Juega los 36 niveles con el dedo, y comprueba deshacer, pista, reiniciar, teclas, mando y guardado
function pruebas.juega()
  if os.getenv "SINJIT" then jit.off(); jit.flush() end
  espera(.1)
  local peor = 0
  for _, modo in ipairs { "solo", "dobles" } do
    toque(300, modo == "solo" and 330 or 420)
    assert(A_pantalla() == "mapa")
    for n, def in ipairs(J.lista(modo == "solo" and "solo" or "aqui")) do
      A_haz("nivel", n)
      local sols = M.resuelve(J.n, 9, 1e5)
      assert(#sols == 1, modo .. n .. " tiene " .. #sols .. " soluciones")
      assert(M.coste(J.n, sols[1]) == def.toques, modo .. n .. " toques")
      local vistas = {}
      for _, p in ipairs(def) do local c = p[2] .. "," .. p[3]; assert(not vistas[c], "dos piezas en " .. c); vistas[c] = true end
      local t = love.timer.getTime(); M.cercana(J.n); peor = math.max(peor, love.timer.getTime() - t)
      resuelve(); coroutine.yield()
      assert(J.hecho and J.conchas == 3 and J.toques == def.toques, modo .. n .. " no se resuelve")
    end
    A_titulo()
  end
  print(("36 niveles resueltos con el dedo; la pista más lenta tarda %.0f ms"):format(peor * 1000))
  toque(300, 330); A_haz("nivel", 11)
  local ini = J.foto()
  local i = J.primera(); toqueEn(i); toqueEn(i); toqueEn(i); assert(J.toques == 3)
  coroutine.yield(); tecla "x"; assert(J.toques == 2)
  tecla "r"; for k, o in ipairs(J.foto().g) do assert(o == ini.g[k]) end; assert(J.toques == 0)
  local vueltas = 0
  while not J.hecho do -- a base de pistas
    tecla "h"; J.cur[1] = J.pista.i
    for _ = 1, J.pista.n do tecla "space" end
    vueltas = vueltas + 1; assert(vueltas < 40)
  end
  assert(J.conchas == 2, "con pista no puede dar 3")
  -- Con el cursor se llega a todas las piezas
  for _, m in ipairs { "solo", "aqui" } do for n in ipairs(J.lista(m)) do
    J.empieza(m, n)
    for q = 1, m == "aqui" and 2 or 1 do
      local quien = m == "aqui" and q or nil
      local visto, cola = { [J.primera(quien)] = true }, { J.primera(quien) }
      while #cola > 0 do
        local c = table.remove(cola)
        for d = 0, 3 do J.cur[1] = c; J.mueve(1, M.DX[d], M.DY[d], quien); local x = J.cur[1]; if not visto[x] then visto[x] = true; cola[#cola + 1] = x end end
      end
      for k in ipairs(J.n.piezas) do assert(not J.puede(k, quien) or visto[k], m .. n .. ": el cursor no llega a la pieza " .. k) end
    end
  end end
  A_titulo(); tecla "down"; tecla "return"; assert(A_pantalla() == "mapa"); A_haz("nivel", 3)
  local ps = J.n.piezas
  for q = 1, 2 do J.cur[q] = J.primera(q); local p = ps[J.cur[q]]; local o = p.o; tecla(q == 1 and "space" or "return"); assert(p.o ~= o) end
  local joy = { getID = function() return 1 end, isGamepad = function() return true end }
  local o = ps[J.cur[2]].o; love.gamepadpressed(joy, "a"); assert(ps[J.cur[2]].o ~= o)
  love.gamepadpressed(joy, "start"); espera(.1); love.gamepadpressed(joy, "dpdown"); love.gamepadpressed(joy, "dpdown"); love.gamepadpressed(joy, "a")
  assert(A_pantalla() == "mapa", "menú con el mando")
  local g = love.filesystem.read "progreso.txt"; local c = 0; for _ in g:gmatch "%a+ %d+ 3" do c = c + 1 end
  assert(c == 36, "guardado: " .. c)
  print "todo bien: deshacer, reiniciar, pistas, cursor, dos en un aparato, mando, menú y guardado"
end

-- Una de las dos consolas. Cada una solo toca sus piezas.
function pruebas.red()
  local host = os.getenv "ROL" == "host"
  local function hasta(f, que) local t = love.timer.getTime(); while not f() do assert(love.timer.getTime() - t < 10, "no llega: " .. que); coroutine.yield() end end
  hasta(R.listo, "conexión")
  if not host then espera(1) end
  toque(300, 510)
  hasta(function() return R.activa() end, "las dos dentro")
  if not host then toque(360, 180) end -- el nivel lo elige la invitada
  for n = 1, 12 do
    hasta(function() return A_pantalla() == "juego" and J.num == n and not J.hecho end, "nivel " .. n)
    espera(.25)
    if n == 2 then -- tocar una del otro solo la señala
      for i in ipairs(J.n.piezas) do if J.puede(i, 3 - R.yo()) and not J.puede(i, R.yo()) then toqueEn(i); hasta(function() return J.senal end, "señal"); break end end
      espera(.3); if not host then foto "red-invitada" else foto "red-anfitriona" end
    end
    local s = M.cercana(J.n)
    for i, o in pairs(s) do
      if (J.n.piezas[i].d or 1) == R.yo() then
        while J.n.piezas[i].o ~= o do local a = J.n.piezas[i].o; toqueEn(i); hasta(function() return J.n.piezas[i].o ~= a end, "giro") end
      end
    end
    hasta(function() return J.hecho end, "resolver " .. n)
    espera(1.2)
    print(("nivel %d resuelto, %d giros, %d conchas"):format(n, J.toques, J.conchas))
    if (n % 2 == 0) == host then espera(.4); toque(1155, 438) end
  end
  hasta(function() return A_pantalla() == "mapa" end, "volver a los niveles")
  if host then espera(1); A_haz("nivel", 3); espera(1); A_titulo(); espera(1)
  else
    hasta(function() return A_pantalla() == "juego" and not R.otro end, "ver que se ha ido")
    resuelve(); assert(J.hecho, "seguir sola tras irse la otra"); espera(.5)
  end
  print "red: todo bien"
end

return function()
  local co = coroutine.create(pruebas[GZ])
  local up = love.update
  function love.update(dt)
    up(dt)
    local ok, e = coroutine.resume(co)
    if not ok then print("FALLO: " .. tostring(e) .. "\n" .. debug.traceback(co)); love.event.quit(1)
    elseif coroutine.status(co) == "dead" then love.event.quit() end
  end
end
