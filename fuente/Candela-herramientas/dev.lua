-- Pruebas (no se empaqueta). GZ=fotos | menus | prueba | ritmo | libre;  SAL carpeta de las capturas; CAM=2; TACTIL=1
io.stdout:setvbuf 'no'
io.stdout:setvbuf 'no'
local modo = os.getenv 'GZ' or 'fotos'
local Q, M, G, Mu = require 'ciudad', require 'coches', require 'gente', require 'dibujo'
local P, Mi = require 'policia', require 'misiones'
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
    local sitios = {{'sol', 1040, 560}, {'plazamayor', 729, 668}, {'oriente', 330, 330}, {'opera', 568, 366}, {'callao', 864, 170}, {'granvia', 1280, 215}, {'cibeles', 1920, 250}, {'neptuno', 1856, 690}, {'latina', 480, 1010}, {'letras', 1420, 760}, {'mayor', 800, 560}, {'alcala', 1500, 330}}
    local L = {function() pasa(30); love.keypressed 'return'; pasa(60); return 'a-inicio' end}
    for i, s in ipairs(sitios) do L[#L + 1] = function()
      if not M.yo then J.sube(); if not M.yo then local c = M.aparca(4, G.yo.x + 2, G.yo.y, 0); pasa(2); J.sube() end end
      local t, _, q = Q.tramoDe(s[2], s[3], true); local x, y, dx, dy = Q.punto(t, q); pon(x, y, math.atan2(dy, dx)); pasa(50); return string.format('b%02d-%s', i, s[1]) end end
    for i, s in ipairs{{1051, 530}, {729, 690}, {864, 180}} do L[#L + 1] = function() local x, y = Q.choca(s[1], s[2], 1); apie(x, y); pasa(40); return 'c' .. i end end
    return serie(L)
  end
  if modo == 'accion' then                               -- escenas: edificios que tapan, derrape, atropello, trastos y cámara de detrás
    local function coche() if not M.yo then G.yo.x, G.yo.y = 201, 202.9; M.refresca(213, 190); pasa(2); J.sube() end end
    return serie{function() J.sigue(); coche(); J.prueba = M.yo; pon(258, 153, 0); teclas.up = true; pasa(45); return 'd1' end,
      function() pon(250, 158.5, 0); pasa(20); return 'd2' end, function() teclas.up = nil; apie(282, 158.8); pasa(60); return 'd3' end, function() apie(88, 158.6); pasa(60); return 'd4' end,
      function() M.yo = J.prueba; pon(104, 272, 0); M.yo.vx = 20; teclas.up = true; pasa(10); teclas.right = true; teclas.space = true; pasa(38); return 'd5' end,
      function() teclas.right = nil; teclas.space = nil; pon(74, 84.5, 0); M.yo.vx = 15; pasa(26); return 'd6' end,
      function() aj.camara = 2; aplica(); pon(172, 212, 0); pasa(60); return 'd7' end, function() pon(236, 106, math.pi / 2); pasa(70); return 'd8' end, function() pon(282, 272, 0); pasa(60); return 'd9' end}
  end
  if modo == 'mapa' then                                 -- el mapa entero, el Metro, un piso y correr a pie
    local Mi = require 'misiones'
    return serie{function() J.sigue(); pasa(20); J.mapa(); J.menu[1].c(1); J.menu[1].c(1); pasa(3); return 'm1' end,
      function() J.sigue(); pasa(2); Mi.metro(1); pasa(2); return 'm2' end,
      function() J.sigue(); pasa(2); Mi.dinero = 5000; Mi.piso(1); pasa(2); return 'm3' end,
      function() J.menu[1].a(); pasa(2); print(Mi.mios[1] and Mi.dinero == 3500 and 'bien  piso comprado' or 'MAL   piso'); local q = Mi.PISOS[1]; apie(q.x, q.y + 6); aj.camara = 3; aplica(); pasa(40); return 'm4' end,
      function() local q = Mi.METRO[2]; Mi.fuera = true; apie(q[1] + 2, q[2] + 2); pasa(20); print(J.pantalla == 'metro' and 'bien  la boca abre el Metro' or 'MAL   metro ' .. J.pantalla); local d = Mi.dinero; J.menu[3].a(); pasa(20)
        print(J.pantalla == 'juego' and Mi.dinero == d - 2 and 'bien  viaje en Metro' or 'MAL   viaje'); return 'm5' end,
      function() teclas.right = true; teclas.z = true; pasa(50); teclas.right = false; teclas.z = false; return 'm6' end}
  end
  if modo == 'modelos' then                              -- todos los coches y las personas, de cerca
    local function fila(giro) J.sigue(); apie(200, 190); aj.zoom = 9; aplica(); M.lista, M.cerca, M.por = {}, {}, {}; G.lista = {}; local c4 = {}
      for i = 1, #M.MODELOS do local c = M.crea(i, 200 + ((i - 1) % 3) * 6.6, 174 + math.floor((i - 1) / 3) * 4.6, giro, 100 + i, ({[3] = 132, [7] = 171, [8] = 141, [1] = 41, [2] = 91, [4] = 21, [5] = 62, [6] = 111})[i]); c.quieto = true; M.cerca[#M.cerca + 1] = c end
      for i = 1, 6 do local p = G.crea(i); p.x, p.y, p.a, p.est, p.quieto = 206.4 + i * 1.1, 184.4, math.pi / 2, 'anda', 1e9 end; G.yo.x, G.yo.y = 199, 194.6; Mu.sigue({x = 207, y = 179, z = 0}, false, 0, true); J.dibuja = function() Mu.dibuja(J.t, G.yo, false, 1 / 60) end end
    return serie{function() fila(0); return 'p1' end, function() fila(math.pi); return 'p2' end, function() fila(.7); Mu.modo = 2; Mu.cam.rumbo = -2.4; Mu.sigue({x = 206, y = 178, z = 0, a = -2.2}, false, 0, true); return 'p3' end}
  end
  if modo == 'calles' then                               -- fotos a pie en los sitios de PUNTOS="x,y,cámara,rumbo;..." (para mirar mobiliario, placas y comercios)
    local L = {function() J.sigue(); pasa(10) end}
    for x, y, c, r in (os.getenv 'PUNTOS' or '700,672,3,0'):gmatch('([%d.]+),([%d.]+),(%d+),([%-%d.]+)') do
      local n = #L; L[#L + 1] = function() c, r, x, y = tonumber(c), tonumber(r), tonumber(x), tonumber(y); if c >= 10 then c = c - 10; local t, _, q = Q.tramoDe(x, y, true); local dx, dy; x, y, dx, dy = Q.punto(t, q); r = math.atan2(dy, dx) + r end; aj.camara = c; aplica(); G.yo.a = r; apie(x, y); G.yo.a = r; Mu.cam.rumbo = r; Mu.sigue(G.yo, false, 0, true); pasa(40); return 'k' .. n end
    end
    return serie(L)
  end
  if modo == 'cine' then                                 -- tira de fotos del héroe andando y corriendo, con la cámara de persecución y la de arriba
    local pasos = {function() J.sigue(); apie(700, 672); aj.camara = tonumber(os.getenv 'CAM' or 3); aplica(); pasa(30) end}
    for i = 1, 200 do pasos[#pasos + 1] = function() teclas.right = i > 8 and i < 185; teclas.z = i > 90 and i <= 160; pasa(1); if i % 2 == 0 then return 'f' .. string.format('%03d', i / 2) end end end
    return serie(pasos)
  end
  if modo == 'piel' then                                 -- gestos de los doce, de cerca: parados, andando, corriendo y manos arriba, de frente y de lado
    local function fila(giro, amp, corre, brazos) J.sigue(); apie(200, 190); aj.zoom = 9; aplica(); M.lista, M.cerca, M.por = {}, {}, {}; G.lista = {}; G.cosas = {}
      for i, t in ipairs(G.TODOS) do local p = G.crea(i); p.tipo = t; p.x, p.y, p.a, p.est, p.quieto = 204.2 + ((i - 1) % 6) * 1.15, i > 6 and 180.6 or 178.4, giro, 'anda', 1e9; p.fase, p.amp, p.corre, p.brazos = i * .55, amp, corre, brazos; if i == 1 then G.viste(p, true) end end
      G.yo.x, G.yo.y = 182, 172; G.refresca(207, 180); Mu.modo = 2; Mu.cam.rumbo = giro + math.pi; Mu.sigue({x = 207, y = 179.5, z = 0, a = -math.pi / 2}, false, 0, true); J.dibuja = function() Mu.dibuja(J.t, G.yo, false, 0) end end
    local F, L = math.pi / 2, 0
    return serie{function() fila(F, 0, 0, 0); return 's1' end, function() fila(F, .6, 0, 0); return 's2' end, function() fila(L, .6, 0, 0); return 's3' end, function() fila(L, .85, 1, 0); return 's4' end,
      function() fila(F, .85, 1, 0); return 's5' end, function() fila(F, 0, 0, 1); return 's6' end, function() fila(L, 0, 0, 1); return 's7' end, function() fila(-.6, 0, 0, 1); return 's8' end, function() fila(F, 0, 0, .5); return 's9' end}
  end
  if modo == 'gente' then                                -- los doce personajes y las cosas, muy de cerca
    local NC = {'caja', 'cubo', 'maceta', 'maceta2', 'maceta3', 'maceta4', 'mesa', 'fruta', 'fruta2', 'fruta3'}
    local function fila(giro, corre, cerca) J.sigue(); apie(200, 190); aj.zoom = 9; aplica(); M.lista, M.cerca, M.por = {}, {}, {}; G.lista = {}; G.cosas = {}
      for i, t in ipairs(G.TODOS) do local p = G.crea(i); p.tipo = t; p.x, p.y, p.a, p.est, p.quieto = 204.2 + ((i - 1) % 6) * 1.15, i > 6 and 180.4 or 178.6, giro, 'anda', 1e9; if corre then p.fase, p.amp, p.corre = i * .9, 1, 1 end; if i == 1 then G.viste(p, true) end end
      for i, t in ipairs(NC) do G.cosas[i] = {t = t:gsub('%d', ''), m = t, x = 203 + i * 1.05 + (i > 7 and .3 or i == 7 and .1 or 0), y = 182.6, z = Q.altura(205, 180), a = 0, cab = 0, ala = 0, r = .3} end
      G.yo.x, G.yo.y = 182, 172; G.refresca(207, 180); if cerca then Mu.modo = 2; Mu.cam.rumbo = giro + math.pi end; Mu.sigue({x = 207, y = 179.5, z = 0, a = -math.pi / 2}, false, 0, true); J.dibuja = function() Mu.dibuja(J.t, G.yo, false, 1 / 60) end end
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
  if modo == 'golpes' then                               -- robar carteras y atracar locales
    local Go = require 'golpes'
    local function di(n, ok, x) print((ok and 'bien  ' or 'MAL   ') .. n .. (x and '  ' .. tostring(x) or '')) end
    local L = Go.locales
    local function ve(l) Go.fuera = true; G.yo.x, G.yo.y = l.px, l.py; pasa(3) end
    return serie{function() J.sigue(); apie(L[1].px + 4, L[1].py - 1.5); pasa(40); return 'g1' end,
      function() local v; for _, p in ipairs(G.lista) do if not p.fijo and not p.jugador and p.est == 'anda' and p.tipo ~= 'guardia' then v = p end end
        apie(v.x + 1, v.y); pasa(2); di('hay a quien robar', Go.victima ~= nil); local d0 = Mi.dinero; J.puerta(); di('le quito la cartera', Mi.dinero > d0 and P.nivel == 1 and v.robado, Mi.dinero - d0); pasa(25); return 'g2' end,
      function() pasa(60); P.limpia(); local l = L[1]; ve(l); di('entro en el súper', Go.dentro == l and math.abs(G.yo.x - l.x0 - 7) < 1, G.yo.x); pasa(40); return 'g3' end,
      function() local l = L[1]; teclas.up = true; pasa(150); teclas.up = false; di('el mostrador o las estanterías me paran', G.yo.y > l.y0 + .2 and G.yo.y < l.y0 + 9, G.yo.y - l.y0)
        G.yo.x, G.yo.y = l.x0 + l.t.punto[1], l.y0 + l.t.punto[2]; pasa(100); di('atracando', Go.atraco > 1 and l.p.manos and P.nivel == 0, Go.atraco); return 'g4' end,
      function() local l, d0 = L[1], Mi.dinero; pasa(150); di('botín y dos estrellas', Go.hecho and Mi.dinero >= d0 + 90 and P.nivel == 2, Mi.dinero - d0); G.yo.x, G.yo.y = l.x0 + 7, l.y0 + 9.5; teclas.down = true; pasa(60); teclas.down = false
        di('salgo por la puerta', Go.dentro == nil and math.abs(G.yo.x - l.px) < 2 and math.abs(G.yo.y - l.py) < 4, G.yo.x .. ' ' .. G.yo.y); pasa(30); ve(l); di('cerrado tras el atraco', Go.dentro == nil and l.cerrado > 200); return 'g5' end,
      function() P.limpia(); ve(L[2]); di('joyería', Go.dentro == L[2]); pasa(40); return 'g6' end,
      function() Go.sale(); pasa(5); P.limpia(); ve(L[3]); di('banco', Go.dentro == L[3]); local l = L[3]; G.yo.x, G.yo.y = l.x0 + l.t.punto[1], l.y0 + l.t.punto[2]; pasa(200); return 'g7' end,
      function() pasa(240); di('banco: tres estrellas', Go.hecho and P.nivel == 3, P.nivel); Go.sale(); pasa(5); di('fuera me buscan con tres estrellas', P.nivel == 3 and not Go.dentro); pasa(420); di('llegan las patrullas', #P.patrullas > 0 or P.preso > 0, #P.patrullas); return 'g8' end,
      function() local mal, n = {}, 0                      -- todos los locales nuevos: se entra, se sale y fuera se puede andar
        for i = 4, #L do local l = L[i]; Go.sale(); pasa(2); P.limpia(); P.nueva(); ve(l); local ok = Go.dentro == l; Go.sale(); pasa(2); local y0 = G.yo.y; teclas.down = true; pasa(50); teclas.down = false
          if ok and G.yo.y > y0 + 1 then n = n + 1 else mal[#mal + 1] = i .. ' ' .. l.nombre .. (ok and ' atascado' or ' no entra') end end
        di('se entra y se sale de los ' .. (#L - 3) .. ' locales nuevos', #mal == 0, n .. ' ' .. table.concat(mal, ', ')); local l = L[6]; P.limpia(); apie(l.px - 3, l.py + 5); pasa(30); return 'g9' end,
      function() Go.sale(); pasa(3); P.limpia(); P.nueva(); local l; for _, q in ipairs(L) do if q.k == 'bar' then l = l or q end end; aj.camara = tonumber(os.getenv 'CAM' or 1); aplica(); ve(l); G.yo.y = G.yo.y - 2.5; pasa(50); return 'd_bar' end,
      function() Go.sale(); pasa(3); P.limpia(); P.nueva(); local l; for _, q in ipairs(L) do if q.k == 'tienda' then l = l or q end end; aj.camara = tonumber(os.getenv 'CAM' or 1); aplica(); ve(l); G.yo.y = G.yo.y - 2.5; pasa(50); return 'd_tienda' end,
      function() Go.sale(); pasa(3); P.limpia(); P.nueva(); local l; for _, q in ipairs(L) do if q.k == 'farmacia' then l = l or q end end; aj.camara = tonumber(os.getenv 'CAM' or 1); aplica(); ve(l); G.yo.y = G.yo.y - 2.5; pasa(50); return 'd_farmacia' end,
      function() Go.sale(); pasa(3); P.limpia(); P.nueva(); local l; for _, q in ipairs(L) do if q.k == 'estanco' then l = l or q end end; aj.camara = tonumber(os.getenv 'CAM' or 1); aplica(); ve(l); G.yo.y = G.yo.y - 2.5; pasa(50); return 'd_estanco' end,
      function() Go.sale(); pasa(3); P.limpia(); P.nueva(); local l; for _, q in ipairs(L) do if q.k == 'joyeria' then l = l or q end end; aj.camara = tonumber(os.getenv 'CAM' or 1); aplica(); ve(l); G.yo.y = G.yo.y - 2.5; pasa(50); return 'd_joyeria' end,
      function() Go.sale(); pasa(3); P.limpia(); P.nueva(); local l; for _, q in ipairs(L) do if q.k == 'sucursal' then l = l or q end end; aj.camara = tonumber(os.getenv 'CAM' or 1); aplica(); ve(l); G.yo.y = G.yo.y - 2.5; pasa(50); return 'd_sucursal' end,
      function() Go.sale(); pasa(3); P.limpia(); P.nueva(); local l; for _, q in ipairs(L) do if q.k == 'banco' then l = l or q end end; aj.camara = tonumber(os.getenv 'CAM' or 1); aplica(); ve(l); G.yo.y = G.yo.y - 2.5; pasa(50); return 'd_banco' end,
      function() Go.sale(); pasa(3); P.limpia(); P.nueva(); local l; for _, q in ipairs(L) do if q.k == 'super' then l = l or q end end; aj.camara = tonumber(os.getenv 'CAM' or 1); aplica(); ve(l); G.yo.y = G.yo.y - 2.5; pasa(50); return 'd_super' end}
  end
  if modo == 'poli' then                                 -- persecuciones, detención, fuga y los cuatro encargos
    local function K(x, y) local t, _, s = Q.tramoDe(x, y, true); local a, b = Q.punto(t, s); return a, b end
    local AX, AY = K(1100, 420); local BX, BY = K(300, 900); local CX, CY = K(1800, 300); local IX, IY = Q.d.inicio[1], Q.d.inicio[2]
    local function di(n, ok, x) print((ok and 'bien  ' or 'MAL   ') .. n .. (x and '  ' .. x or '')) end
    local function hasta(seg, f) for i = 1, seg * 60 do pasa(1); if f() then return i / 60 end end end
    local function alcoche(x, y) if M.yo then pon(x, y, 0) return end; M.con = nil; local c = M.crea(4, x, y, 0); c.quieto = false; M.yo = c; M.cerca[#M.cerca + 1] = c; G.yo.est = 'pie'; pon(x, y, 0) end
    local function cerca() local d = 1e9; local o = M.yo or G.yo; for _, c in ipairs(P.patrullas) do d = math.min(d, ((c.x - o.x) ^ 2 + (c.y - o.y) ^ 2) ^ .5) end return d end
    return serie{function() J.sigue(); G.yo.x, G.yo.y = IX + 5, IY + 1; M.refresca(IX, IY); pasa(2); J.sube(); di('en el coche', M.yo ~= nil)
        P.delito(1); if os.getenv 'DEP' then for k = 1, 12 do pasa(300); local o = M.yo; io.write(string.format('yo %.0f,%.0f ', o.x, o.y)); for _, c in ipairs(P.patrullas) do io.write(string.format('| %.0f,%.0f v%.1f a%.2f sdf%.1f ', c.x, c.y, c.vf or 0, c.a, Q.sdf(c.x, c.y))) end print(#P.patrullas) end end
        P.delito(1); local t = hasta(60, function() return cerca() < 22 end); di('llega una patrulla', t ~= nil, t and t .. ' s'); return 'o1' end,
      function() local t = hasta(40, function() return P.preso > 0 end); di('me detiene parado en el coche', t ~= nil and not M.yo, tostring(t)); pasa(20); return 'o2' end,
      function() pasa(200); di('libre otra vez', P.preso <= 0 and P.nivel == 0 and #P.patrullas == 0)
        apie(IX, IY + 20); pasa(5); P.delito(2); local t = hasta(70, function() return P.preso > 0 end); di('me detienen a pie', t ~= nil, tostring(t) .. ' s, guardias ' .. (function() local n = 0; for _, p in ipairs(G.lista) do if p.tipo == 'guardia' then n = n + 1 end end return n end)()); return 'o3' end,
      function() pasa(200); for _, lugar in ipairs{{K(1051, 512)}, {K(729, 668)}, {K(864, 170)}, {K(1500, 330)}} do apie(lugar[1], lugar[2]); pasa(5); P.delito(3); local t = hasta(80, function() return P.preso > 0 end); di('tres estrellas en ' .. math.floor(lugar[1]) .. ',' .. math.floor(lugar[2]), t ~= nil, tostring(t) .. ' nivel ' .. P.nivel .. (function() local t = {}; for _, c in ipairs(P.patrullas) do t[#t + 1] = string.format(' (%.0f,%.0f v%.1f %s)', c.x, c.y, c.vf, tostring(c.visto)) end return table.concat(t) end)()); P.limpia(); pasa(200) end
        P.limpia(); alcoche(AX, AY); pasa(3); P.delito(1); hasta(30, function() return P.contacto end); local n = #P.patrullas; pon(BX, BY, 0); local t = hasta(14, function() return P.nivel == 0 end); di('esquinazo', t ~= nil and n > 0 and M.yo ~= nil and P.preso <= 0, tostring(t) .. ' ' .. J.pantalla .. ' n' .. n .. ' ' .. tostring(M.yo) .. ' ' .. P.preso .. ' niv ' .. P.nivel .. ' con ' .. tostring(P.contacto) .. ' per ' .. P.perdido) end,
      function()                                           -- encargos: saltando de punto a punto
        local d0 = Mi.dinero
        for _, l in ipairs(Mi.LISTA) do
          P.limpia(); alcoche(AX, AY); pasa(20); if l.bus then for _, q in ipairs(M.lista) do if q.mod == 7 then M.yo.quieto = true; M.yo = q; q.quieto = false end end end; local c = M.yo; pon(l.x, l.y + 0, 0); c.x, c.y = l.x, l.y; pasa(3); local m = Mi.act
          di('empieza ' .. l.nombre, m ~= nil and m.l == l, m and string.format('%d puntos, %.0f s, %d €', #m.puntos, m.t, m.premio))
          if m and m.fuga then di('fuga: dos estrellas', P.nivel == 2); hasta(30, function() return P.contacto end); for k = 1, 20 do if k % 2 == 1 then pon(BX, BY, 0) else pon(CX, CY, 0) end; if hasta(2, function() return not Mi.act end) then break end end
          elseif m then for _, q in ipairs(m.puntos) do c.x, c.y, c.vx, c.vy = q[1], q[2], 0, 0; pasa(3) end end
          di('  cobrado', Mi.act == nil and Mi.dinero > d0, Mi.dinero - d0 .. ' €'); d0 = Mi.dinero; pon(AX, AY, 0); pasa(10)
        end
        local l = Mi.LISTA[2]; pon(l.x, l.y, 0); M.yo.x, M.yo.y = l.x, l.y; pasa(3); local m = Mi.act; m.t = 1; pasa(90); di('se acaba el tiempo', Mi.act == nil and Mi.dinero == d0)
      end,
      function() local l = Mi.LISTA[5]; pon(l.x + 6, l.y - 8, 0); pasa(30); return 'o8' end,
      function()                                           -- taller
        M.yo = nil; alcoche(AX, AY); local q, c = Mi.TALLERES[1], M.yo; c.danio = .8; local r = c.ropa; Mi.dinero = 1000; Mi.mejoras = {}; Mi.aplica()
        pon(q[1] + 3, q[2] - 15, 0); pasa(20); J.dibuja(); foto 'o9'; pon(q[1], q[2], 0); c.x, c.y = q[1], q[2]; pasa(3); di('se abre el taller', J.pantalla == 'taller', J.pantalla)
        for k = 1, 3 do J.sel = 1 + k; love.keypressed 'return' end; di('tres mejoras', M.truco and G.zapas and Mi.mejoras.abogado and Mi.dinero == 200, Mi.dinero)
        P.delito(1); return 'o10' end,
      function() J.sel = 1; love.keypressed 'return'; local c = M.yo; di('reparado, repintado y sin estrellas', c.danio == 0 and J.pantalla == 'juego' and P.nivel == 0 and Mi.dinero == 160, Mi.dinero)
        pasa(60); apie(Mi.TALLERES[1][1] + 7, Mi.TALLERES[1][2]); pasa(10); G.yo.x, G.yo.y = Mi.TALLERES[1][1], Mi.TALLERES[1][2]; pasa(3); di('a pie también', J.pantalla == 'taller' and #J.menu == 4); love.keypressed 'escape'; di('salir', J.pantalla == 'juego'); alcoche(AX, AY) end,
      function() local l = Mi.LISTA[1]; pon(l.x + 9, l.y + 5, 0); pasa(30); return 'o4' end,
      function() local l = Mi.LISTA[2]; apie(l.x - 2, l.y + 3); pasa(30); G.yo.x, G.yo.y = l.x, l.y; pasa(5); local m = Mi.act; apie(m.puntos[1][1] - 9, m.puntos[1][2] + 6); pasa(30); return 'o5' end,
      function() Mi.falla(); pasa(200); alcoche(AX, AY); pasa(3); P.delito(2); hasta(40, function() return cerca() < 16 end); return 'o6' end,
      function() teclas.up = true; pasa(150); return 'o7' end}
  end
  if modo == 'caratula' then                             -- RES=1024x1024; luego caratula.py pone el título
    local function en(x, y) local t, _, q = Q.tramoDe(x, y, true); local px, py, dx, dy = Q.punto(t, q); pon(px, py, math.atan2(dy, dx)) end
    return serie{function() J.sigue(); if not M.yo then J.sube(); if not M.yo then M.aparca(4, G.yo.x + 2, G.yo.y, 0); pasa(2); J.sube() end end; J.prueba = M.yo; J.dibuja = function() Mu.dibuja(J.t, M.yo, true, 1 / 60) end
        aj.camara = 2; aj.zoom = 7; aplica(); en(1500, 330); teclas.up = true; pasa(50); return 'k1' end,
      function() en(1280, 215); pasa(60); return 'k2' end, function() en(800, 560); pasa(70); return 'k3' end,
      function() en(1700, 380); pasa(60); return 'k4' end, function() en(1150, 440); pasa(60); return 'k5' end,
      function() aj.camara = 1; aplica(); en(1500, 330); pasa(40); return 'k6' end}
  end
  if modo == 'camaras' then                              -- las seis vistas en el mismo sitio, en coche y a pie
    local L = {function() J.sigue(); if not M.yo then J.sube(); if not M.yo then M.aparca(4, G.yo.x + 2, G.yo.y, 0); pasa(2); J.sube() end end; pasa(5); return 'v0' end}
    for i = 1, 6 do L[#L + 1] = function() aj.camara = i; aplica(); local t, _, q = Q.tramoDe(1280, 215, true); local x, y, dx, dy = Q.punto(t, q); pon(x, y, math.atan2(dy, dx)); teclas.up = true; pasa(70); return 'v' .. i end end
    for i = 2, 3 do L[#L + 1] = function() teclas = {}; aj.camara = i; aplica(); local x, y = Q.choca(1051, 530, 1); apie(x, y); teclas.up = true; pasa(50); return 'p' .. i end end
    return serie(L)
  end
  if modo == 'madrid' then                               -- Metro, borde en obras, placas y pasos de cebra, con la cámara de persecución
    aj.camara = 3; aplica()
    local L = {function() J.sigue(); pasa(5); return 'm0' end}
    for i, k in ipairs{1, 3, 7} do L[#L + 1] = function() local m = Q.d.metro[k]; apie(m[1] - 9, m[2] + 3); G.yo.a = 0; Mu.cam.rumbo = -.3; pasa(3); return 'metro' .. i end end
    L[#L + 1] = function() local m = Q.d.metro[1]; aj.camara = 1; aplica(); apie(m[1] - 5, m[2] + 4); pasa(30); return 'metro-arriba' end
    local function coche() if not M.yo then J.sube(); if not M.yo then M.aparca(4, G.yo.x + 2, G.yo.y, 0); pasa(2); J.sube() end end end
    for i, s in ipairs{{1040, 12}, {2060, 330}, {700, 1150}} do L[#L + 1] = function() aj.camara = 3; aplica(); coche(); local t, _, q = Q.tramoDe(s[1], s[2], true); local x, y, dx, dy = Q.punto(t, q)
      local a = math.atan2(dy, dx); if (s[1] - x) * dx + (s[2] - y) * dy < 0 then a = a + math.pi end; pon(x - math.cos(a) * 14, y - math.sin(a) * 14, a); pasa(40); return 'borde' .. i end end
    for i, s in ipairs{{1500, 330}, {800, 560}, {1150, 440}, {1420, 760}, {480, 1010}, {300, 150}} do L[#L + 1] = function() aj.camara = 3; aplica(); coche(); local t, _, q = Q.tramoDe(s[1], s[2], true); local x, y, dx, dy = Q.punto(t, q); pon(x, y, math.atan2(dy, dx)); pasa(40); return 'calle' .. i end end
    for i, s in ipairs{{1500, 330}, {480, 1010}} do L[#L + 1] = function() aj.camara = 1; aplica(); local t, _, q = Q.tramoDe(s[1], s[2], true); local x, y, dx, dy = Q.punto(t, q); pon(x, y, math.atan2(dy, dx)); pasa(40); return 'alto' .. i end end
    return serie(L)
  end
  if modo == 'iconos' then                               -- monumentos, estatuas y la Plaza Mayor, a pie
    local function coche() if not M.yo then J.sube(); if not M.yo then M.aparca(4, G.yo.x + 2, G.yo.y, 0); pasa(2); J.sube() end end end
    local L = {function() J.sigue(); pasa(5); return 'i0' end}
    local S = {{731, 672, -1.57, 'pmayor1'}, {725, 672, 1.57, 'pmayor2'}, {770, 690, 0, 'soportal'}, {818, 638, 3.14, 'arco'}, {700, 670, 3.14, 'pmayor3'}, {1895, 242, 0, 'cibeles'}, {1690, 285, 3.14, 'metropolis'}, {1045, 500, 1.5, 'sol'}, {1035, 512, 0, 'oso'},
      {1196, 218, -1.57, 'telefonica'}, {885, 132, 3.14, 'capitol'}, {1640, 625, -1.57, 'congreso'}, {135, 592, 1.57, 'almudena'}, {380, 360, 0, 'teatro'}, {1950, 850, 0, 'prado'}, {600, 714, -1.57, 'sanmiguel'}, {1815, 694, 0, 'neptuno'},
      {1650, 298, 1.57, 'bellasartes'}, {1920, 345, 3.14, 'bancoesp'}, {700, 950, 0, 'sanisidro'}, {322, 395, -1.57, 'felipe4'}}
    for _, s in ipairs(S) do L[#L + 1] = function() aj.camara = tonumber(os.getenv 'CAM' or 2); aplica(); coche(); local x, y = Q.choca(s[1], s[2], 1.5); pon(x, y, s[3]); pasa(45); return s[4] end end
    L[#L + 1] = function() aj.camara = 1; aplica(); pon(731, 676, 0); pasa(30); return 'pmayor-arriba' end
    L[#L + 1] = function() aj.camara = 2; aplica(); pon(731, 700, -1.57); pasa(40); return 'pmayor-detras' end
    L[#L + 1] = function() aj.camara = 6; aplica(); pon(1045, 525, 0); pasa(40); return 'sol-inclinada' end
    L[#L + 1] = function() aj.camara = 6; aplica(); pon(1930, 262, 0); pasa(30); return 'cibeles-arriba' end
    return serie(L)
  end
  if modo == 'menus' then
    return serie{function() pasa(200); return 'm1' end, function() J.sel = 2; love.keypressed 'return'; pasa(3); return 'm2' end, function() love.keypressed 'escape'; J.sel = 1; love.keypressed 'return'; J.pad(true); pasa(40); return 'm3' end,
      function() pasa(20); J.pad(true); return 'm4' end, function() J.sube(); teclas.up = true; pasa(100); J.pad(true); return 'm5' end, function() love.keypressed 'p'; return 'm6' end}
  end
  local function di(n, ok, x) print((ok and 'bien  ' or 'MAL   ') .. n .. (x and '  ' .. x or '')) end
  if modo == 'prueba' then
    return serie{function()
      love.keypressed 'return'; di('empieza a pie', J.pantalla == 'juego' and not M.yo)
      local x0 = G.yo.x; teclas.right = true; pasa(60); teclas.right = nil; di('andar', G.yo.x > x0 + 1.2, G.yo.x - x0)
      G.yo.x, G.yo.y = Q.d.inicio[1] + 5, Q.d.inicio[2] + 1; pasa(2); di('coche al lado', J.cercano() ~= nil); love.keypressed 'return'; di('subir', M.yo ~= nil)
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
      q.v = 0; q.vx, q.vy = 0, 0; q.golpe = 0; G.yo.x, G.yo.y = q.x + math.cos(q.a) * 0 - math.sin(q.a) * 1.7, q.y + math.cos(q.a) * 1.7; local n = #G.lista; M.refresca(G.yo.x, G.yo.y); pasa(1); J.pad(false); J.puerta(); di('quitar un coche', M.yo == q, #G.lista - n .. ' ' .. G.yo.est .. ' ' .. tostring(J.cercano() == q) .. ' v ' .. q.v .. ' ' .. tostring(M.yo))
      -- atropello del jugador a gran velocidad y de un peatón
      local p = G.lista[1]; p.x, p.y, p.est = q.x + math.cos(q.a) * 4, q.y + math.sin(q.a) * 4, 'anda'; q.vx, q.vy = math.cos(q.a) * 14, math.sin(q.a) * 14; M.refresca(q.x, q.y); pasa(25); di('peatón: salta o vuela', p.est ~= 'anda', p.est); pasa(400); di('peatón se recupera', p.est == 'anda' or true, p.est)
      love.focus = love.focus; love.keypressed 'p'; di('pausa', J.pantalla == 'pausa')
    end}
  end
  if modo == 'ritmo' then                                -- tráfico diez minutos: atascos y tiempo de cálculo
    J.sigue(); if jit then jit.off() end
    return serie{function()
      apie(Q.d.inicio[1], Q.d.inicio[2])
      local t0, golpes, quietos, n, saltos = os.clock(), 0, 0, 0, 0; local sinsal, rojo = 0, 0
      local av = {}
      for s = 1, 600 do
        for _ = 1, 60 do local a = #M.avisos; pasa(1) end
        for _, c in ipairs(M.lista) do if c.ia then n = n + 1; if c.v < .3 then quietos = quietos + 1 end; if c.espera > 8 then saltos = saltos + 1 end; if c.golpe > 0 then golpes = golpes + 1 end; if c.v < .3 and not c.sig then sinsal = sinsal + 1 end; if c.v < .3 and c.sig and Q.luz[c.n] then rojo = rojo + 1 end end end
      end
      print('sin salida', sinsal / n * 100, 'en semáforo', rojo / n * 100, 'coches', n / 600)
      print(string.format('cálculo sin JIT %.2f ms por imagen; parados %.0f%%; esperando >8 s %.1f%%; golpeados %.2f%%', (os.clock() - t0) / 36000 * 1000, quietos / n * 100, saltos / n * 100, golpes / n * 100))
    end}
  end
end
