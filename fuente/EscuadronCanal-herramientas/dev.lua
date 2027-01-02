-- Capturas y prueba de mandos (probar.sh). GZ=fotos [SOLO=texto] o GZ=mandos.
return function(A)
  local J, D = require 'juego', require 'dibujo'; local P = require 'piloto'; local SAL = os.getenv 'SAL' or '/tmp'
  local up, dr = love.update, love.draw; local function pasa(n) for _ = 1, n do up(1/60) end end
  love.math.setRandomSeed(5)
  if os.getenv 'GZ' == 'mandos' then
    local mal = 0; local function ok(n, v) print((v and 'bien  ' or 'MAL   ')..n); if not v then mal = mal+1 end end
    love.draw = function() end
    pasa(30); ok('empieza en la portada', A.st() == 'portada'); dr()
    local function toca(i) local b = A.botones()[i]; local e, ox, oy = A.lienzo(); love.touchpressed(1, ox+b.x*e, oy+b.y*e); love.touchreleased(1) end
    dr(); toca(1); ok('tocar «Un piloto» abre el mapa', A.st() == 'mapa'); pasa(20); dr(); toca(2); ok('la misión 2 está cerrada', A.st() == 'mapa'); pasa(20); dr(); toca(1); ok('la 1 abre el hangar', A.st() == 'hangar'); pasa(20); dr(); toca(2); ok('se elige el Toro', love.filesystem.read('progreso.txt'):find('avion p38') ~= nil); pasa(20); toca(#A.botones()); ok('despega', A.st() == 'juego' and J.nave.tipo == 'p38')
    pasa(90); local w, h = love.graphics.getDimensions(); local x0, y0 = J.nave.x, J.nave.y
    love.touchpressed(1, w*.4, h*.5); love.touchmoved(1, w*.5, h*.4); pasa(25); ok('arrastrar mueve el avión', J.nave.x > x0+60 and J.nave.y < y0-40); ok('y dispara solo', #J.tiros > 0)
    for _, b in ipairs(A.mandos()) do if b.a == 'carga' then love.touchpressed(2, b.x, b.y); pasa(66); ok('mantener carga el disparo', J.nave.cg >= 1); love.touchreleased(2); pasa(2); local hay; for _, s in ipairs(J.tiros) do hay = hay or s.tipo == 'g' end; ok('al soltar sale', hay)
      elseif b.a == 'bomba' then local n = J.nave.bombas; love.touchpressed(2, b.x, b.y); love.touchreleased(2); pasa(2); ok('bomba', J.nave.bombas == n-1)
      else love.touchpressed(2, b.x, b.y); ok('pausa', A.st() == 'pausa') end end
    ok('botones a la vista', A.mostrar()); love.keypressed('escape'); ok('una tecla los esconde', not A.mostrar()); ok('Esc sigue', A.st() == 'juego')
    for i = 1, 3 do J.nave.vida, J.nave.inv, J.nave.entra, J.nave.caida = 1, 0, nil, nil; J.herir(J.nave); pasa(i < 3 and 110 or 130); if i < 3 then ok('derribado '..i..': sale otro avión', not J.nave.caida and J.reservas == 2-i) end end
    ok('sin aviones se acaba', A.st() == 'fin'); dr(); pasa(20); love.keypressed('return'); ok('seguir desde aquí', A.st() == 'juego')
    J.fin = 'ganado'; J.tfin = 0; pasa(150); ok('ganar lleva al final', A.st() == 'fin'); dr(); ok('se guarda', love.filesystem.read('progreso.txt'):find('solo [123] %d+ ') ~= nil)
    pasa(20); love.keypressed('return'); ok('siguiente misión', A.st() == 'hangar' and A.mision() == 2); pasa(20); dr(); love.keypressed('return'); pasa(30); ok('despega en la 2', A.st() == 'juego' and J.nm == 2); dr(); J.fin = 'ganado'; J.tfin = 0; pasa(150); pasa(20); ok('se guarda la 2', love.filesystem.read('progreso.txt'):find('solo2 [123] %d+ ') ~= nil)
    A.mision(6); A.irHangar('solo'); pasa(20); love.keypressed('return'); pasa(30); ok('despega en la 6', J.nm == 6); J.fin = 'ganado'; J.tfin = 0; pasa(170); love.keypressed('return'); ok('tras la 6, el final', A.st() == 'epilogo'); dr(); pasa(30); love.keypressed('return'); ok('y al mapa', A.st() == 'mapa'); dr(); love.keypressed('escape'); ok('Esc vuelve a la portada', A.st() == 'portada')
    local function mando() local m = { ex = 0, ey = 0, b = {} }; function m:isGamepad() return true end; function m:getGamepadAxis(e) return e == 'leftx' and self.ex or e == 'lefty' and self.ey or 0 end; function m:isGamepadDown(b) return self.b[b] or false end; return m end
    local m1, m2 = mando(), mando(); local l = {}; love.joystick.getJoysticks = function() return l end
    pasa(20); love.keypressed('down'); love.keypressed('return'); ok('sin mando ni otra consola, avisa', A.st() == 'portada'); l = { m2 }; pasa(20); love.keypressed('return'); ok('con un mando, mapa a dobles', A.st() == 'mapa'); dr(); pasa(20); A.mision(1); A.irHangar('mandos'); ok('hangar a dobles', A.st() == 'hangar' and A.modo() == 'mandos'); dr(); pasa(20); love.keypressed('return'); ok('dos aviones distintos', A.st() == 'juego' and #J.naves == 2 and J.naves[1].tipo ~= J.naves[2].tipo)
    pasa(170); local a, b = J.naves[1], J.naves[2]; local xa, xb = a.x, b.x; m2.ex = 1; m2.b.a = true; pasa(25); ok('un solo mando mueve el segundo ('..math.floor(b.x-xb)..', '..math.floor(a.x-xa)..')', b.x > xb+60 and math.abs(a.x-xa) < 2); l = { m1, m2 }; m1.ey = -1; local ya = a.y; pasa(20); ok('dos mandos, uno cada avión', a.y < ya-40)
    m1.ey, m2.ex = 0, 0; love.gamepadpressed(m2, 'b'); ok('la bomba es de quien la lanza', a.bombas == 2 and b.bombas == 1)
    a.vida, a.inv = 1, 0; J.herir(a); pasa(2); ok('cae uno y se sigue', a.caida and not J.fin); J.mejoras = {}; J.mejora('rescate', b.x, b.y); pasa(2); ok('el paracaídas lo rescata', not a.caida)
    for _, n in ipairs{ a, b } do n.vida, n.inv, n.entra = 1, 0, nil; J.herir(n) end; pasa(140); ok('si caen los dos se acaba', A.st() == 'fin'); dr(); pasa(20); love.keypressed('return'); ok('y se sigue a dobles', A.st() == 'juego' and #J.naves == 2); love.focus(false); ok('perder el foco pausa', A.st() == 'pausa'); dr()
    print(mal == 0 and 'TODO BIEN' or mal..' FALLOS'); love.event.quit(); return
  end
  local av, T = os.getenv 'AV' or 'spit', tonumber(os.getenv 'TORPE' or .2); local p1, p2
  local function juega(tr, duo, seg, antes, mi) return function()
    A.prog.solo[mi or 1][3] = 4; A.mision(mi or 1); local l = { { isGamepad = function() return true end, getGamepadAxis = function() return 0 end, isGamepadDown = function() return false end } }; love.joystick.getJoysticks = function() return duo and l or {} end
    A.irHangar(duo and 'mandos' or 'solo'); J.eligio = false; A.pon(av); A.empieza(tr); p1, p2 = P.nuevo(T), P.nuevo(T); local paso = J.paso; J.paso = function() local c1, c2 = p1(J.naves[1]), p2(J.naves[2]); for i, n in ipairs(J.naves) do n.inv = math.max(n.inv, 0); if (tr > 1 or mi) and n.armas < 3 then n.armas, n.cohetes = 3, 2 end end; paso(c1, c2) end
    if antes then antes() end; pasa(math.floor(seg*60)); J.paso = paso end end
  local cola = {
    { 'portada', function() pasa(70) end }, { 'hangar', function() A.mision(1); A.irHangar('solo'); pasa(40) end }, { 'mapa', function() A.modo('solo'); for m = 1, 3 do A.prog.solo[m][1] = m end; A.irMapa(); pasa(40); for m = 1, 3 do A.prog.solo[m][1] = m end end }, { 'hangar4', function() A.mision(4); A.prog.solo[4] = { 2, 31250, 3 }; A.irHangar('solo'); pasa(40) end }, { 'epilogo', function() A.irEpilogo(); pasa(500) end },
    { 'a1', juega(1, false, 2.2) }, { 'a2', juega(1, false, 13) }, { 'a3', juega(1, true, 24) }, { 'a4', juega(1, false, 31) },
    { 'c1', juega(2, false, 9) }, { 'c2', juega(2, true, 17) }, { 'c3', juega(2, false, 21) }, { 'c4', juega(2, false, 36) },
    { 'p1', juega(3, false, 5) }, { 'p2', juega(3, false, 10) }, { 'p3', juega(3, true, 13) }, { 'p4', juega(3, false, 20) },
    { 'j1', juega(4, false, 14) }, { 'j2', juega(4, true, 20) }, { 'j3', juega(4, false, 34) },
    { 'j4', juega(4, false, 11, function() J.ttramo = 0 end), function() local b = J.jefe; if b then for _, q in ipairs(b.tor) do q.vida = 0 end; b.fase = 3; b.llega = nil; b.vida = b.max*.3; b.at = { q = 'embestida', t = 0, c = 0, s = 1 }; pasa(70) end end },
    { 'j5', juega(4, false, 11), function() local b = J.jefe; if b then b.fase = 3; b.llega = nil; b.muere = 1; b.x = 900; pasa(60) end end },
    { 'pausa', function() love.keypressed('escape'); pasa(10) end }, { 'fin', function() love.keypressed('escape'); J.jefe = nil; J.fin = 'ganado'; J.tfin = 0; pasa(330) end } }
  cola[#cola+1] = { 'caratula', function() A.irHangar('solo') end, function()   -- el fotograma de la carátula, sin letras (RES=1024x1024)
      local D = require 'dibujo'; local dr0 = dr; dr = function() dr = dr0; local g = love.graphics; local w, h = g.getDimensions(); local e = h/720; J.ntramo, J.dist = 1, 300; g.origin(); g.scale(e); D.fondo(-10, w/e+10, -10, 730)
        local function av(f, x, y, s, a) g.push(); g.translate(x, y); g.rotate(a); g.scale(s); f(); g.pop() end
        av(function() D.avion('spit', 0, 0, 300, 0) end, 400, 330, 1.75, -.16); av(function() D.avion('p38', 0, 0, 300, 0) end, 250, 480, .95, -.1); g.setColor(1, 1, 1)
        for i, q in ipairs{ { 636, 222, .5 }, { 560, 500, .42 } } do g.draw(D.img.caza, q[1], q[2], -.1, q[3], q[3]) end end; dr(); dr = function() end end }
  -- misiones 2 a 6: m<misión><tramo> a mitad de tramo y m<misión>j, m<misión>k: el jefe con torretas y abierto
  for m = 2, 6 do for tr, s in ipairs{ { 9, 19 }, { 7, 20 }, { 6, 14 } } do for i = 1, 2 do cola[#cola+1] = { 'm'..m..tr..(i == 1 and 'a' or 'b'), juega(tr, i == 2 and tr < 3, s[i], nil, m) } end end
    cola[#cola+1] = { 'm'..m..'j', juega(4, false, 16, nil, m) }
    cola[#cola+1] = { 'm'..m..'k', juega(4, false, 11, nil, m), function() local b = J.jefe; if b then for _, q in ipairs(b.tor) do q.vida = 0 end; b.fase = 3; b.llega = nil; b.x = J.JEFE.casa or 960; b.vida = b.max*.3; b.at = { q = 'rayo', t = 0, c = 0, s = 1 }; pasa(50) end end }
    cola[#cola+1] = { 'm'..m..'m', juega(4, false, 11, nil, m), function() local b = J.jefe; if b then b.fase = 3; b.llega = nil; b.muere = 1; b.x = J.JEFE.casa or 960; pasa(100) end end } end
  local solo = os.getenv 'SOLO'; if solo then local q = {}; for _, c in ipairs(cola) do for s in solo:gmatch('[^,]+') do if c[1] == s then q[#q+1] = c end end end; cola = q end
  local i = 1; love.update = function() end
  function love.draw() local c = cola[i]; if not c then love.event.quit() return end
    c[2](); if c[3] then c[3]() end; dr(); dr(); love.graphics.captureScreenshot(function(im) local f = io.open(SAL..'/'..c[1]..'.png', 'wb'); f:write(im:encode('png'):getString()); f:close() end); print(c[1], A.st(), #J.enemigos, #J.balas); i = i+1 end
end
