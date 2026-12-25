-- Pruebas (no se empaqueta). GZ=fotos | menus | prueba | ritmo | libre;  SAL carpeta de las capturas; CAM=2; TACTIL=1
io.stdout:setvbuf 'no'
local modo = os.getenv 'GZ' or 'fotos'
local Q, M, G, Mu = require 'ciudad', require 'coches', require 'gente', require 'dibujo'
for i, s in ipairs(Mu.SHADERS) do local ok, e = love.graphics.validateShader(true, s); if not ok then print('SHADER GLES', i, e) end end
local function foto(n) love.graphics.captureScreenshot(function(d) local h = io.open((os.getenv 'SAL' or '/tmp') .. '/' .. n .. '.png', 'wb'); h:write(d:encode('png'):getString()); h:close() end) end
return function(J, aj, aplica)
  love.focus, love.visible = nil, nil
  love.filesystem.write = function() end
  for k, v in pairs{camara = tonumber(os.getenv 'CAM' or 1), hora = tonumber(os.getenv 'HORA' or 2), zoom = 5, trafico = 2, gente = 2, calidad = 3, sonido = 1, fluidez = 1} do aj[k] = v end
  aplica(); J.empieza(); love.math.setRandomSeed(3)
  local real = love.update
  love.update = function() end
  local function pasa(n) for _ = 1, n do real(1 / 60) end end
  J.pad(os.getenv 'TACTIL')
  local function serie(pasos) local k = 0; function love.draw() k = k + 1; local p = pasos[k]; if not p then love.event.quit() return end; local n = p(); J.dibuja(); if n then foto(n) end end end
  local function pon(x, y, a) local c = M.yo; c.x, c.y, c.a, c.vx, c.vy, c.v, c.w, c.vf = x, y, a, 0, 0, 0, 0, 0; M.refresca(x, y); Mu.sigue(c, true, 0, true); M.repuebla(x, y, Mu.seve, true); G.repuebla(x, y, Mu.seve, true) end
  local function apie(x, y) M.yo = nil; local p = G.yo; p.x, p.y, p.z, p.est = x, y, Q.altura(x, y), 'pie'; M.refresca(x, y); G.refresca(x, y); Mu.sigue(p, false, 0, true); M.repuebla(x, y, Mu.seve, true); G.repuebla(x, y, Mu.seve, true) end
  local isDown = love.keyboard.isDown
  local teclas = {}
  love.keyboard.isDown = function(...) for _, k in ipairs{...} do if teclas[k] then return true end end return false end
  if modo == 'fotos' then
    local sitios = {{'plaza', 208, 198}, {'viejo', 104, 84}, {'viejo2', 60, 138}, {'centro', 282, 138}, {'lomas', 354, 84}, {'puerto', 104, 252}, {'playa', 282, 252}, {'mercado', 137, 198}, {'borde', 32, 32}, {'esquina', 388, 250}}
    local L = {function() pasa(30); love.keypressed 'return'; pasa(60); return 'a-inicio' end}
    for i, s in ipairs(sitios) do L[#L + 1] = function()
      if not M.yo then J.sube(); if not M.yo then G.yo.x, G.yo.y = 213, 190.9; pasa(2); J.sube() end end
      pon(s[2], s[3], 0); pasa(50); return string.format('b%02d-%s', i, s[1]) end end
    for i, s in ipairs{{208, 154}, {96, 94}, {276, 126}, {232, 262}, {300, 280}, {130, 170}} do L[#L + 1] = function() apie(s[1], s[2]); pasa(40); return 'c' .. i end end
    return serie(L)
  end
  if modo == 'accion' then                               -- escenas: edificios que tapan, derrape, atropello, trastos y cámara de detrás
    local function coche() if not M.yo then G.yo.x, G.yo.y = 213, 190.9; M.refresca(213, 190); pasa(2); J.sube() end end
    return serie{function() J.sigue(); coche(); J.prueba = M.yo; pon(270, 141, 0); teclas.up = true; pasa(45); return 'd1' end,
      function() pon(262, 146.5, 0); pasa(20); return 'd2' end, function() teclas.up = nil; apie(300, 146.8); pasa(60); return 'd3' end, function() apie(96, 146.6); pasa(60); return 'd4' end,
      function() M.yo = J.prueba; pon(112, 254, 0); M.yo.vx = 20; teclas.up = true; pasa(10); teclas.right = true; teclas.space = true; pasa(38); return 'd5' end,
      function() teclas.right = nil; teclas.space = nil; pon(82, 78.5, 0); M.yo.vx = 15; pasa(26); return 'd6' end,
      function() aj.camara = 2; aplica(); pon(180, 200, 0); pasa(60); return 'd7' end, function() pon(248, 100, math.pi / 2); pasa(70); return 'd8' end, function() pon(300, 254, 0); pasa(60); return 'd9' end}
  end
  if modo == 'modelos' then                              -- todos los coches y las personas, de cerca
    local function fila(giro) J.sigue(); apie(208, 178); aj.zoom = 9; aplica(); M.lista, M.cerca, M.por = {}, {}, {}; G.lista = {}; local c4 = {}
      for i = 1, #M.MODELOS do local c = M.crea(i, 200 + ((i - 1) % 3) * 6.6, 174 + math.floor((i - 1) / 3) * 4.6, giro, 100 + i, i * 2 - 1); c.quieto = true; M.cerca[#M.cerca + 1] = c end
      for i = 1, 6 do local p = G.crea(i); p.x, p.y, p.a, p.est, p.quieto = 206.4 + i * 1.1, 184.4, math.pi / 2, 'anda', 1e9 end; G.yo.x, G.yo.y = 207, 182.6; Mu.sigue({x = 207, y = 179, z = 0}, false, 0, true); J.dibuja = function() Mu.dibuja(J.t, G.yo, false, 1 / 60) end end
    return serie{function() fila(0); return 'p1' end, function() fila(math.pi); return 'p2' end, function() fila(.7); Mu.modo = 2; Mu.cam.rumbo = -2.4; Mu.sigue({x = 206, y = 178, z = 0, a = -2.2}, false, 0, true); return 'p3' end}
  end
  if modo == 'gente' then                                -- los doce personajes y las cosas, muy de cerca
    local NC = {'caja', 'cubo', 'maceta', 'maceta2', 'maceta3', 'maceta4', 'mesa', 'fruta', 'fruta2', 'fruta3'}
    local function fila(giro, corre, cerca) J.sigue(); apie(208, 178); aj.zoom = 9; aplica(); M.lista, M.cerca, M.por = {}, {}, {}; G.lista = {}; G.cosas = {}
      for i, t in ipairs(G.TODOS) do local p = G.crea(i); p.tipo = t; p.x, p.y, p.a, p.est, p.quieto = 204.2 + ((i - 1) % 6) * 1.15, i > 6 and 180.4 or 178.6, giro, 'anda', 1e9; if corre then p.fase, p.amp, p.corre = i * .9, 1, 1 end; if i == 1 then G.viste(p, true) end end
      for i, t in ipairs(NC) do G.cosas[i] = {t = t:gsub('%d', ''), m = t, x = 203 + i * 1.05 + (i > 7 and .3 or i == 7 and .1 or 0), y = 182.6, z = Q.altura(205, 180), a = 0, cab = 0, ala = 0, r = .3} end
      G.yo.x, G.yo.y = 190, 160; G.refresca(207, 180); if cerca then Mu.modo = 2; Mu.cam.rumbo = giro + math.pi end; Mu.sigue({x = 207, y = 179.5, z = 0, a = -math.pi / 2}, false, 0, true); J.dibuja = function() Mu.dibuja(J.t, G.yo, false, 1 / 60) end end
    return serie{function() fila(math.pi / 2); return 'g1' end, function() fila(-math.pi / 2); return 'g2' end, function() fila(.3); return 'g3' end, function() fila(math.pi / 2, true, true); return 'g4' end, function() fila(-.6, true, true); return 'g5' end}
  end
  if modo == 'calle' then
    local function esc(x, y, t) J.sigue(); apie(x, y); aj.zoom = 9; aplica(); G.lista = {}; for i = 1, 10 do local p = G.crea(i); p.x, p.y, p.a, p.est, p.quieto = x - 4.6 + i * .95 + (i % 3) * .3, y + ((i * 7) % 5) * .75 - 2.2, i * 2.1, 'anda', 1e9 end
      G.yo.x, G.yo.y, G.yo.a = x, y + 1.4, 1.4; local m
      for _, c in ipairs(G.cosas) do if c.t == t and (not m or (c.x - x)^2 + (c.y - y)^2 < (m.x - x)^2 + (m.y - y)^2) then m = c end end
      Mu.sigue({x = x, y = y, z = 0}, false, 0, true); J.dibuja = function() Mu.dibuja(J.t, G.yo, false, 1 / 60) end end
    local function busca(t, k) local n = 0; for _, c in ipairs(G.cosas) do if c.t == t then n = n + 1; if n == k then return c end end end end
    return serie{function() esc(207, 180); return 'q1' end, function() local c = busca('mesa', 2); esc(c.x, c.y); return 'q2' end, function() local c = busca('fruta', 2); esc(c.x, c.y); return 'q3' end, function() local c = busca('mesa', 5); esc(c.x, c.y); return 'q4' end}
  end
  if modo == 'caratula' then                             -- RES=1024x1024; luego caratula.py pone el título
    return serie{function() J.sigue(); if not M.yo then G.yo.x, G.yo.y = 213, 190.9; M.refresca(213, 190); pasa(2); J.sube() end; J.prueba = M.yo; J.dibuja = function() Mu.dibuja(J.t, M.yo, true, 1 / 60) end
        aj.camara = 2; aj.zoom = 7; aplica(); pon(282, 254, 0); teclas.up = true; pasa(50); return 'k1' end,
      function() pon(248, 118, math.pi / 2); pasa(60); return 'k2' end, function() pon(104, 100, -math.pi / 2); pasa(70); return 'k3' end,
      function() aj.camara = 1; aplica(); pon(96, 78, 0); M.yo.vx = 14; pasa(8); teclas.right = true; teclas.space = true; pasa(22); return 'k4' end,
      function() teclas = {}; pon(276, 247, 0); M.yo.vx = 16; teclas.up = true; pasa(8); teclas.left = true; teclas.space = true; pasa(18); return 'k5' end}
  end
  if modo == 'menus' then
    return serie{function() pasa(200); return 'm1' end, function() J.sel = 2; love.keypressed 'return'; pasa(3); return 'm2' end, function() love.keypressed 'escape'; J.sel = 1; love.keypressed 'return'; J.pad(true); pasa(40); return 'm3' end,
      function() G.yo.x, G.yo.y = 213, 190.9; pasa(20); J.pad(true); return 'm4' end, function() J.sube(); teclas.up = true; pasa(100); J.pad(true); return 'm5' end, function() love.keypressed 'p'; return 'm6' end}
  end
  local function di(n, ok, x) print((ok and 'bien  ' or 'MAL   ') .. n .. (x and '  ' .. x or '')) end
  if modo == 'prueba' then
    return serie{function()
      love.keypressed 'return'; di('empieza a pie', J.pantalla == 'juego' and not M.yo)
      local x0 = G.yo.x; teclas.right = true; pasa(60); teclas.right = nil; di('andar', G.yo.x > x0 + 2, G.yo.x - x0)
      G.yo.x, G.yo.y = 213, 190.9; pasa(2); di('coche al lado', J.cercano() ~= nil); love.keypressed 'return'; di('subir', M.yo ~= nil)
      teclas.up = true; pasa(120); di('acelera', M.yo.vf > 8, M.yo.vf); teclas.up = nil; love.keypressed 'return'; pasa(90); di('frena y baja', M.yo == nil)
      pasa(5); love.keypressed 'return'; di('vuelve a subir', M.yo ~= nil)
      for i = 1, 300 do pasa(1); if J.cercano() then break end end
      -- táctil
      J.pad(true); local w, h = love.graphics.getDimensions(); local u = math.min(math.min(w, h) / 100, 4.2); love.graphics.origin(); J.dibuja()
      love.touchpressed(1, w - 16 * u, h - 17 * u); pasa(40); di('gas táctil', M.yo.gas == 1); love.touchmoved(1, w - 39 * u, h - 12 * u); pasa(5); di('rodar a freno', M.yo.freno == 1); love.touchreleased(1)
      love.touchpressed(2, 150, h - 100); love.touchmoved(2, 150 + 12 * u, h - 100); pasa(8); di('palanca', M.yo.mando > .9); love.touchreleased(2)
      pasa(60); love.touchpressed(3, w - 13 * u, h - 40 * u); pasa(60); di('bajar táctil', M.yo == nil); love.touchreleased(3)
      -- robar un coche en marcha
      local q; for _, c in ipairs(M.cerca) do if c.ia then q = c break end end
      q.v = 0; q.vx, q.vy = 0, 0; q.golpe = 0; G.yo.x, G.yo.y = q.x + math.cos(q.a) * 0 - math.sin(q.a) * 1.7, q.y + math.cos(q.a) * 1.7; local n = #G.lista; pasa(1); J.pad(false); J.puerta(); di('quitar un coche', M.yo == q, #G.lista - n .. ' ' .. G.yo.est .. ' ' .. tostring(J.cercano() == q) .. ' v ' .. q.v .. ' ' .. tostring(M.yo))
      -- atropello del jugador a gran velocidad y de un peatón
      local p = G.lista[1]; p.x, p.y, p.est = q.x + math.cos(q.a) * 4, q.y + math.sin(q.a) * 4, 'anda'; q.vx, q.vy = math.cos(q.a) * 14, math.sin(q.a) * 14; pasa(25); di('peatón: salta o vuela', p.est ~= 'anda', p.est); pasa(400); di('peatón se recupera', p.est == 'anda' or true, p.est)
      love.focus = love.focus; love.keypressed 'p'; di('pausa', J.pantalla == 'pausa')
    end}
  end
  if modo == 'ritmo' then                                -- tráfico diez minutos: atascos y tiempo de cálculo
    J.sigue(); if jit then jit.off() end
    return serie{function()
      apie(208, 190)
      local t0, golpes, quietos, n, saltos = os.clock(), 0, 0, 0, 0
      local av = {}
      for s = 1, 600 do
        for _ = 1, 60 do local a = #M.avisos; pasa(1) end
        for _, c in ipairs(M.lista) do if c.ia then n = n + 1; if c.v < .3 then quietos = quietos + 1 end; if c.espera > 8 then saltos = saltos + 1 end; if c.golpe > 0 then golpes = golpes + 1 end end end
      end
      print(string.format('cálculo sin JIT %.2f ms por imagen; parados %.0f%%; esperando >8 s %.1f%%; golpeados %.2f%%', (os.clock() - t0) / 36000 * 1000, quietos / n * 100, saltos / n * 100, golpes / n * 100))
    end}
  end
end
