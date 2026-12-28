-- GZ=fotos: capturas de cada pantalla. GZ=mandos: comprueba controles. Lo copia probar.sh; no va en el .love.
return function(A)
  local J = A.J; local SAL = os.getenv('SAL') or '/tmp/f'
  local function foto(n) love.draw(); local ok; love.graphics.captureScreenshot(function(im) local f = io.open(SAL .. '/' .. n .. '.png', 'wb'); f:write(im:encode('png'):getString()); f:close() end); love.graphics.present() end
  local function piloto(h) A.control(function(i) local p = J.jug[i]; p.hab = h or .9; return J.ia(p, 1 / 60) end) end
  local function corre(s) for _ = 1, s * 60 do love.update(1 / 60) end end
  if os.getenv('GZ') == 'mandos' then
    local function ok(n, v) print((v and 'bien  ' or 'FALLA ') .. n) end
    love.system.getOS = function() return 'iOS' end; A.tactil(true); love.draw()
    A.noche(1); corre(3.2); love.draw(); local p = J.jug[1]; local w, h = love.graphics.getDimensions(); local d = A.pads[1]
    love.touchpressed(1, d.sx, d.sy); love.touchmoved(1, d.sx + 60, d.sy); local x = p.x; corre(.5); ok('palanca táctil', p.x > x + 60)
    love.touchpressed(2, w * .8, h * .8); corre(.05); ok('impulso táctil', p.imp > 0); love.touchreleased(1); love.touchreleased(2); corre(.6); ok('al soltar se para', math.abs(p.vx) < 5)
    love.touchpressed(3, w - 5, 5); ok('botón de pausa', A.pausa()); love.keypressed('escape'); ok('Esc sigue', not A.pausa())
    love.focus(false); ok('pausa al salir de la app', A.pausa()); love.keypressed('return'); ok('Intro sigue', not A.pausa())
    p.x, p.y, p.cola = 900, 372, 'nnfn'; J.t = .1; J.jug[2].cola = ''; J.jug[1].puntos = 30; corre(3); ok('acaba y puntúa', A.st() == 'fin' and A.prog.solo[1] == 3); corre(.6); love.draw()
    ok('guardado', love.filesystem.read('progreso.txt'):find('solo 1 3') ~= nil); love.keypressed('return'); ok('siguiente noche', A.st() == 'juego' and J.cfg.t == 80 and #J.jug == 3)
    love.keypressed('escape'); love.keypressed('up'); love.keypressed('return'); ok('dejar la partida', A.st() == 'portada')
    A.modo(2); love.draw(); A.libre.rivales = 0; A.empiezaLibre(); corre(3.2); A.tactil(true); love.draw(); ok('dos zonas', #A.pads == 2)
    local a, b = J.jug[1], J.jug[2]; local bx, ay = b.x, a.y; local q = A.pads[2]; love.touchpressed(7, q.sx, q.sy); love.touchmoved(7, q.sx - 60, q.sy); q = A.pads[1]; love.touchpressed(8, q.sx, q.sy); love.touchmoved(8, q.sx, q.sy - 60); corre(.4)
    ok('cada mitad mueve al suyo', b.x < bx - 50 and a.y < ay - 40); love.touchpressed(9, w * .95, h * .9); corre(.05); ok('impulso del 2', b.imp > 0 and a.imp <= 0); love.touchreleased(7); love.touchreleased(8); corre(1.2)
    love.keypressed('return'); corre(.05); ok('Intro: impulso del 2', b.imp > 0 and a.imp <= 0); love.keypressed('space'); corre(.05); ok('espacio: impulso del 1', a.imp > 0)
    A.modo(3); love.event.quit(); return
  end
  if os.getenv('SOLO') then love.draw(); foto('1-portada'); piloto(); A.noche(1); corre(12); if os.getenv('TACTIL') then A.tactil(true) end; foto('5-juego-1'); love.event.quit(); return end
  math.randomseed(5); if os.getenv('TACTIL') then A.tactil(true) end
  for k = 1, 8 do A.prog.solo[k] = k % 3 + 1 end
  love.draw(); foto('1-portada'); A.va('mapa'); A.noc(9); foto('2-mapa'); A.va('libre'); foto('3-libre'); A.va('ayuda'); foto('4-ayuda')
  piloto(); local s = { 3, 6, 9, 12, 15 }
  for i, k in ipairs(s) do for z = 1, 15 do A.prog.solo[z] = 1 end; A.noche(k); corre(k == 15 and 24 or 17 + i); if J.viento then for _ = 1, 900 do if J.viento.est == 'sopla' then break end; corre(1 / 30) end; corre(.5) end; if #J.geis > 0 then for _ = 1, 900 do local si; for _, q in ipairs(J.geis) do si = si or q.est == 2 end; if si then break end; corre(1 / 60) end; corre(.2) end; foto('5-juego-' .. i) end
  love.keypressed('escape'); if os.getenv('TACTIL') then A.tactil(true) end; foto('6-pausa'); love.keypressed('escape'); while A.st() == 'juego' do corre(.5) end; corre(2); foto('7-fin')
  A.modo(2); A.libre.parejas = true; A.libre.arena = 5; A.empiezaLibre(); corre(20); if os.getenv('TACTIL') then A.tactil(true) end; foto('8-equipo')
  love.event.quit()
end
