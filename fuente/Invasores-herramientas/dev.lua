-- Capturas de las pantallas y de cada nivel con piloto simple. Solo se copia en las pruebas (probar.sh).
return function(A)
  local J = A.J; local SAL = os.getenv('SAL') or '/tmp/f'; os.execute('mkdir -p '..SAL)
  local M = require 'niveles'; local solo = os.getenv('SOLO'); local cola = {}
  local function foto(n, prep, pasos) if not solo or n:find(solo) then cola[#cola+1] = { n, prep, pasos or 0 } end end
  local pil; pil = function() local n = J.nave; local tx, d = n.x, 1e9; for _, e in ipairs(J.enemigos) do if math.abs(e.x-n.x) < d then d = math.abs(e.x-n.x); tx = e.x end end; if J.jefe then tx = J.jefe.x end
    n.inv = 5; return { x = math.abs(tx-n.x) < 12 and 0 or tx > n.x and 1 or -1, fuego = true } end
  if os.getenv('GZ') ~= 'mandos' then A.control(pil) end
  foto('0-portada', function() end, 30)
  foto('1-mapa', function() for i = 1, 5 do A.prog['arrecife.'..i] = { (i%3)+1, 1000+i*777 } end; A.irMapa() end, 30)
  for i, t in ipairs{ 260, 700, 330, 900, 640, 420, 1100 } do foto('2-nivel'..i, function() A.empieza(i, i > 2 and { arma = i%2 == 0 and 'laser' or 'doble', nivel = 3, misiles = i > 4 and 2 or 0, bombas = 2 } or nil); if i == 5 then J.nave.escudo = true end end, t) end
  for _, q in ipairs{ { 'a', 330 }, { 'b', 420 }, { 'c', 0, 'espiral', 2, 170 }, { 'd', 0, 'rayo', 3, 160 }, { 'e', 0, 'zarpazo', 1, 72 } } do
    foto('3-jefe-'..q[1], function() A.empieza(8, { arma = 'doble', nivel = 3, misiles = 1, bombas = 1 }) end, q[2] > 0 and q[2] or 300+q[5])
    if q[3] then local c = cola[#cola]; if c and c[1] == '3-jefe-'..q[1] then c[4] = { 300, function() local b = J.jefe; b.vida = b.max*({ .9, .5, .2 })[q[4]]; b.fase = q[4]; b.at = { q = q[3], t = 0, k = 0 }
      if q[3] == 'zarpazo' then local p = b.pinzas[1]; p.st = 'apunta'; p.t = 0; p.dx = J.nave.x end end } end end end
  foto('4-pausa', function() A.empieza(2); end, 300); if #cola > 0 and cola[#cola][1] == '4-pausa' then cola[#cola][5] = A.pausa end
  foto('5-ganado', function() A.empieza(1) end, 0); if #cola > 0 and cola[#cola][1] == '5-ganado' then cola[#cola][5] = function() J.enemigos = {}; J.tanda = 3; J.pausaTanda = 0; J.pez = 99; for _ = 1, 260 do love.update(1/60) end end end
  if os.getenv('GZ') == 'mandos' then                 -- comprueba dedo, botones, teclas y mandos sin capturas
    local up = love.update; local function pasa(n) for _ = 1, n do up(1/60) end end
    local ok = function(n, v) print((v and 'bien  ' or 'MAL   ')..n) end
    love.touchpressed(1, 5, 5); love.touchreleased(1); pasa(30); if A.st() == 'portada' then love.touchpressed(1, 5, 5); love.touchreleased(1) end; ok('la portada se abre al tocar', A.st() == 'mapa')
    pasa(20); love.keypressed('return'); ok('Intro entra en el nivel', A.st() == 'juego'); A.control()
    local w, h = love.graphics.getDimensions(); local x0 = J.nave.x
    love.touchpressed(1, w/2, h/2); love.touchmoved(1, w/2+w*.12, h/2); pasa(20); ok('arrastrar mueve la nave', J.nave.x > x0+80); ok('y dispara sola', #J.tiros > 0); love.touchreleased(1)
    for _, b in ipairs(A.mandos()) do local x1, b1 = J.nave.x, J.nave.bombas; love.touchpressed(2, b.x, b.y); pasa(12)
      if b.a == 'izq' then ok('botón izquierda', J.nave.x < x1-30) elseif b.a == 'der' then ok('botón derecha', J.nave.x > x1+30) elseif b.a == 'bomba' then ok('botón bomba', J.nave.bombas == b1-1) elseif b.a == 'pausa' then ok('botón pausa', A.st() == 'pausa') end; love.touchreleased(2) end
    ok('botones a la vista', A.mostrar()); love.keypressed('escape'); ok('una tecla los esconde', not A.mostrar()); ok('Esc sigue la partida', A.st() == 'juego')
    J.vidas = 1; J.nave.inv = 0; J.enemigos = {}; J.balas = { { x = J.nave.x, y = J.YNAVE, vx = 0, vy = 1, r = 9, tipo = 'gota', t = 0 } }; pasa(130); ok('perder lleva al final', A.st() == 'fin'); pasa(20); love.keypressed('return'); ok('y se puede repetir', A.st() == 'juego')
    J.fin = 'ganado'; J.tfin = 0; pasa(130); ok('ganar lleva al final', A.st() == 'fin'); ok('se guarda', (love.filesystem.read('progreso.txt') or ''):find('nivel arrecife.1') ~= nil); pasa(20); love.keypressed('return'); ok('pasa al nivel 2', A.st() == 'juego' and J.nivel.nombre == 'Mantas al acecho')
    love.focus(false); ok('perder el foco pausa', A.st() == 'pausa'); love.event.quit(); return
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
