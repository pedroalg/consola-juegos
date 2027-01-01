-- Capturas de las pantallas y de cada nivel con piloto simple. Solo se copia en las pruebas (probar.sh).
return function(A)
  local J = A.J; local SAL = os.getenv('SAL') or '/tmp/f'; os.execute('mkdir -p '..SAL)
  local M = require 'niveles'; local solo = os.getenv('SOLO'); local cola = {}
  local function foto(n, prep, pasos) if not solo or n:find(solo) then cola[#cola+1] = { n, prep, pasos or 0 } end end
  local pil; pil = function() local n = J.nave; local tx, d = n.x, 1e9; for _, e in ipairs(J.enemigos) do if math.abs(e.x-n.x) < d then d = math.abs(e.x-n.x); tx = e.x end end; if J.jefe then tx = J.jefe.x end
    n.inv = 5; return { x = math.abs(tx-n.x) < 12 and 0 or tx > n.x and 1 or -1, fuego = true } end
  if os.getenv('GZ') ~= 'mandos' then A.control(pil) end
  foto('0-portada', function() end, 30)
  foto('1-mapa', function() A.mundo(1); for i = 1, 5 do A.prog['arrecife.'..i] = { (i%3)+1, 1000+i*777 } end; A.irMapa() end, 30)
  for i, t in ipairs{ 260, 700, 330, 900, 640, 420, 1100 } do foto('2-nivel'..i, function() A.mundo(1); A.empieza(i, i > 2 and { arma = i%2 == 0 and 'laser' or 'doble', nivel = 3, misiles = i > 4 and 2 or 0, bombas = 2 } or nil); if i == 5 then J.nave.escudo = true end end, t) end
  for _, q in ipairs{ { 'a', 330 }, { 'b', 420 }, { 'c', 0, 'espiral', 2, 170 }, { 'd', 0, 'rayo', 3, 160 }, { 'e', 0, 'zarpazo', 1, 72 } } do
    foto('3-jefe-'..q[1], function() A.mundo(1); A.empieza(8, { arma = 'doble', nivel = 3, misiles = 1, bombas = 1 }) end, q[2] > 0 and q[2] or 300+q[5])
    if q[3] then local c = cola[#cola]; if c and c[1] == '3-jefe-'..q[1] then c[4] = { 300, function() local b = J.jefe; b.vida = b.max*({ .9, .5, .2 })[q[4]]; b.fase = q[4]; b.at = { q = q[3], t = 0, k = 0 }
      if q[3] == 'zarpazo' then local p = b.pinzas[1]; p.st = 'apunta'; p.t = 0; p.dx = J.nave.x end end } end end end
  local function pil2() local a, b = J.naves[1], J.naves[2]; if a then a.inv = 5 end; if b then b.inv = 5 end; local t = J.t; return { x = math.cos(t*1.3), fuego = true }, { x = -math.cos(t*1.1), fuego = true } end
  local function dobles(n, i, pasos, f) foto(n, function() A.modo('mandos'); A.control(pil2); A.empieza(i, { arma = 'doble', nivel = 3, misiles = 1, bombas = 2 }, { arma = 'laser', nivel = 2, misiles = 1, bombas = 1 }) end, pasos); if #cola > 0 and cola[#cola][1] == n then cola[#cola][4] = f end end
  dobles('6-doble-a', 1, 200); dobles('6-doble-b', 5, 430); dobles('6-doble-c', 3, 420, { 380, function() local n = J.naves[2]; n.caida = true; J.mejoras = { { q = 'rescate', x = 700, y = 300, t = 0 } } end }); dobles('6-doble-jefa', 8, 420)
  dobles('6-doble-fin', 2, 420, { 300, function() J.naves[1].puntos, J.naves[2].puntos = 3120, 4260; J.fin = 'ganado'; J.tfin = 1 end }); dobles('6-doble-pierde', 2, 420, { 300, function() J.fin = 'perdido'; J.tfin = 1 end })
  -- mundos 2 a 5: mapa, niveles con sus criaturas y cada ataque del jefe; al final, la pantalla del final
  for w = 2, 5 do local pre = 'w'..w..'-'
    local function entra(i, arma) return function() A.modo('solo'); A.control(pil); A.mundo(w); A.empieza(i, { arma = arma or 'doble', nivel = w > 3 and 5 or 4, misiles = 0, bombas = 1 }) end end
    foto(pre..'mapa', function() A.modo('solo'); for k = 1, w-1 do for i = 1, 8 do A.prog[M[k].id..'.'..i] = { 1+(i+k)%3, 2000+i*777 } end end; for i = 1, 4 do A.prog[M[w].id..'.'..i] = { 2, 4000 } end; A.mundo(w); A.irMapa() end, 30)
    for i, q in ipairs{ { 2, 330 }, { 4, 300 }, { 6, 700 }, { 7, 260 } } do foto(pre..'nivel'..q[1], entra(q[1], i%2 == 0 and 'laser'), q[2]) end
    local vistos = {}
    for f, l in ipairs(M[w].jefe.ataques) do for _, at in ipairs(l) do if not vistos[at] then vistos[at] = true; local cuando = ({ barrido = 110, embestida = 50, cortina = 200, anillo = 170, granizo = 150, minas = 150, enjambre = 130, rayo = 150, espiral = 170, abanico = 100 })[at]
      if cuando and (at ~= 'abanico') then foto(pre..'jefe-'..at, entra(8), 300+cuando); local c = cola[#cola]; if c and c[1] == pre..'jefe-'..at then c[4] = { 300, function() local b = J.jefe; b.vida = b.max*({ .9, .5, .2 })[f]; b.fase = f; b.at = { q = at, t = 0, k = 0, x = at == 'embestida' and 700 or nil } end } end end end end end
  end
  foto('8-candado', function() A.modo('solo'); for i = 1, 8 do A.prog['cementerio.'..i] = nil end; A.mundo(2); A.irMapa(); for _ = 1, 30 do love.graphics.getWidth() end end, 30)
  foto('8-venceW2', function() A.mundo(2); A.empieza(8) end, 420); if #cola > 0 and cola[#cola][1] == '8-venceW2' then cola[#cola][4] = { 300, function() J.fin = 'ganado'; J.tfin = 1 end } end
  foto('8-pierdeW5', function() A.mundo(5); A.empieza(8) end, 420); if #cola > 0 and cola[#cola][1] == '8-pierdeW5' then cola[#cola][4] = { 300, function() J.fin = 'perdido'; J.tfin = 1 end } end
  foto('9-final', function() A.mundo(5); A.empieza(8); A.final() end, 500)
  foto('6-mapa', function() A.modo('mandos'); A.irMapa() end, 30); foto('7-solo', function() A.modo('solo'); A.control(pil); A.irMapa() end, 30)
  foto('4-pausa', function() A.empieza(2); end, 300); if #cola > 0 and cola[#cola][1] == '4-pausa' then cola[#cola][5] = A.pausa end
  foto('5-ganado', function() A.empieza(1) end, 0); if #cola > 0 and cola[#cola][1] == '5-ganado' then cola[#cola][5] = function() J.enemigos = {}; J.tanda = 3; J.pausaTanda = 0; J.pez = 99; for _ = 1, 260 do love.update(1/60) end end end
  if os.getenv('GZ') == 'mandos' then                 -- comprueba dedo, botones, teclas y mandos sin capturas
    local up = love.update; local function pasa(n) for _ = 1, n do up(1/60) end end
    local ok = function(n, v) print((v and 'bien  ' or 'MAL   ')..n) end
    love.touchpressed(1, 5, 5); love.touchreleased(1); pasa(30); if A.st() == 'portada' then love.touchpressed(1, 5, 5); love.touchreleased(1) end; ok('la portada se abre al tocar', A.st() == 'mapa')
    pasa(20); love.keypressed('return'); ok('Intro entra en el nivel', A.st() == 'juego'); A.control()
    local w, h = love.graphics.getDimensions(); local x0 = J.nave.x; love.draw()      -- al dibujar se fija la escala, que de pie cambia del menú a la partida
    love.touchpressed(1, w/2, h/2); love.touchmoved(1, w/2+w*.12, h/2); pasa(20); ok('arrastrar mueve la nave', J.nave.x > x0+80); ok('y dispara sola', #J.tiros > 0); love.touchreleased(1)
    for _, b in ipairs(A.mandos()) do local x1, b1 = J.nave.x, J.nave.bombas; love.touchpressed(2, b.x, b.y); pasa(12)
      if b.a == 'izq' then ok('botón izquierda', J.nave.x < x1-30) elseif b.a == 'der' then ok('botón derecha', J.nave.x > x1+30) elseif b.a == 'bomba' then ok('botón bomba', J.nave.bombas == b1-1) elseif b.a == 'pausa' then ok('botón pausa', A.st() == 'pausa') end; love.touchreleased(2) end
    ok('botones a la vista', A.mostrar()); love.keypressed('escape'); ok('una tecla los esconde', not A.mostrar()); ok('Esc sigue la partida', A.st() == 'juego')
    J.nave.vidas = 1; J.nave.inv = 0; J.enemigos = {}; J.balas = { { x = J.nave.x, y = J.YNAVE, vx = 0, vy = 1, r = 9, tipo = 'gota', t = 0 } }; pasa(130); ok('perder lleva al final', A.st() == 'fin'); pasa(20); love.keypressed('return'); ok('y se puede repetir', A.st() == 'juego')
    J.fin = 'ganado'; J.tfin = 0; pasa(130); ok('ganar lleva al final', A.st() == 'fin'); ok('se guarda', (love.filesystem.read('progreso.txt') or ''):find('nivel arrecife.1') ~= nil); pasa(20); love.keypressed('return'); ok('pasa al nivel 2', A.st() == 'juego' and J.nivel.nombre == 'Mantas al acecho'); if J.nivel.nombre ~= 'Mantas al acecho' then print(A.st(), J.nivel.nombre) end
    love.focus(false); ok('perder el foco pausa', A.st() == 'pausa')
    -- a dobles con mandos de mentira
    local function mando() local m = { eje = 0, b = {} }; function m:isGamepad() return true end; function m:getGamepadAxis(e) return e == 'leftx' and self.eje or 0 end; function m:isGamepadDown(b) return self.b[b] or false end; return m end
    local m1, m2 = mando(), mando(); local l = { m2 }; love.joystick.getJoysticks = function() return l end
    A.irMapa(); pasa(20); love.keypressed('down'); love.keypressed('return'); ok('el botón del mapa pasa a dobles', A.modo() == 'mandos'); pasa(20); love.keypressed('return'); ok('hay dos naves', A.st() == 'juego' and #J.naves == 2)
    local a, b = J.naves[1], J.naves[2]; local xa, xb = a.x, b.x; m2.eje = 1; m2.b.a = true; pasa(20); ok('un solo mando mueve la segunda', b.x > xb+60 and a.x == xa); ok('y dispara la segunda', #J.tiros > 0 and J.tiros[1].n == b)
    l = { m1, m2 }; m1.eje = -1; pasa(20); ok('dos mandos, uno cada nave', a.x < xa-60); m1.eje, m2.eje = 0, 0; pasa(40); love.gamepadpressed(m2, 'b'); ok('la bomba es de quien la lanza', a.bombas == 1 and b.bombas == 0)
    J.enemigos = {}; J.balas = {}; a.vidas = 1; a.inv = 0; J.herir(a); pasa(2); ok('una cae y se sigue', a.caida and not J.fin); J.mejoras = { { q = 'rescate', x = b.x, y = J.YNAVE, t = 0 } }; pasa(2); ok('el rescate la devuelve', not a.caida and a.vidas == 2)
    for _, n in ipairs{ a, b } do n.vidas = 1; n.inv = 0; n.escudo = false; J.herir(n) end; pasa(130); ok('si caen las dos se acaba', A.st() == 'fin'); pasa(20); love.gamepadpressed(m1, 'a'); ok('repetir sigue a dobles', A.st() == 'juego' and #J.naves == 2)
    J.naves[2].puntos = 900; J.fin = 'ganado'; J.tfin = 0; pasa(130); ok('resultado de cada uno', A.fin().duo[2] == 900); ok('se guardan las mejoras de los dos', love.filesystem.read('progreso.txt'):find('arsenal2 ') ~= nil and love.filesystem.read('progreso.txt'):find('doble.arrecife') ~= nil)
    A.irMapa(); love.joystickremoved(m2)
    -- de un mundo a otro y el final
    A.modo('solo'); l = {}; for i = 1, 7 do A.prog['arrecife.'..i] = { 1, 10 } end; A.mundo(1); A.irMapa(); pasa(20); local function aFoco(f) for _ = 1, 12 do if f(A.foco()) then return true end; love.keypressed('right') end end
    ok('la flecha del mundo cerrado se puede elegir', aFoco(function(b) return b.flecha == 1 end)); love.keypressed('return'); ok('pero no deja pasar', A.mundo() == 1)
    A.empieza(8); ok('sale el primer jefe', J.nivel.jefe and J.M.id == 'arrecife'); J.fin = 'ganado'; J.tfin = 0; pasa(130); pasa(20); love.keypressed('return'); ok('vencer al jefe abre el mundo 2', A.st() == 'mapa' and A.mundo() == 2)
    pasa(20); love.keypressed('return'); ok('se entra en su primer nivel', A.st() == 'juego' and J.nivel.nombre == 'Chatarreros' and J.M.id == 'cementerio'); A.irMapa(1); pasa(20); love.keypressed('left'); ok('a la izquierda está la flecha de vuelta', A.foco().flecha == -1); love.keypressed('return'); ok('vuelve al mundo 1', A.mundo() == 1); pasa(20); love.keypressed('pagedown'); ok('AvPág pasa de mundo', A.mundo() == 2); pasa(20)
    love.keypressed('down'); ok('abajo sigue el botón de dobles', A.foco().modo); for k = 2, 5 do for i = 1, 7 do A.prog[M[k].id..'.'..i] = { 2, 10 } end; if k < 5 then A.prog[M[k].id..'.8'] = { 1, 10 } end end
    A.mundo(5); A.irMapa(8); pasa(20); love.keypressed('return'); ok('sale el último jefe', J.nivel.nombre == 'El Devorador de Estrellas'); J.fin = 'ganado'; J.tfin = 0; pasa(130); pasa(20); love.keypressed('return'); ok('vencer al último lleva al final', A.st() == 'final'); love.draw(); pasa(150); love.draw(); love.keypressed('return'); ok('y del final al mapa', A.st() == 'mapa' and A.mundo() == 5)
    love.event.quit(); return
  end
  local i, up, dr = 1, love.update, love.draw
  function love.update() end
  function love.draw()
    local c = cola[i]; if not c then love.event.quit() return end
    c[2](); for k = 1, c[3] do up(1/60); if c[4] and k == c[4][1] then c[4][2]() end end
    if c[5] then local u = love.update; love.update = up; c[5](); love.update = u; up(1/60) end
    dr(); love.graphics.captureScreenshot(function(im) local f = io.open(SAL..'/'..c[1]..'.png', 'wb'); f:write(im:encode('png'):getString()); f:close() end)
    print(c[1], A.st(), #J.enemigos, #J.balas); i = i+1
  end
end
