-- SEGURA=59,34,0 imita los márgenes de un iPhone: arriba, abajo y a cada lado
if os.getenv('SEGURA') then local a, b, l = os.getenv('SEGURA'):match('(%d+),(%d+),(%d+)'); love.window.getSafeArea = function() local w, h = love.graphics.getDimensions(); return l + 0, a + 0, w - 2 * l, h - a - b end end
-- Pruebas dentro de LÖVE; lo copia probar.sh, no va en el .love.
return function(A)
  local J, D, N = A.J, A.D, A.N; local IA = require 'ia'; local SAL, GZ = os.getenv('SAL'), os.getenv('GZ'); local g = love.graphics
  local function guarda(im, n) local f = io.open(SAL .. '/' .. n .. '.png', 'wb'); f:write(im:encode('png'):getString()); f:close() end
  local function foto(n) love.draw(); g.captureScreenshot(function(im) guarda(im, n) end); g.present() end
  local e = 0
  local function corre(s, bots) for _ = 1, s * 60 do e = e - 1 / 60; if bots and e <= 0 and J.previo <= 0 and not J.fin then e = .7; for j = 1, bots do local c = J.modo == 'duelo' and IA.jugada(j) or IA.piloto(j); if c then J.toca(j, c) end end end; love.update(1 / 60) end end
  if GZ == 'mandos' then
    local function ok(n, v) print((v and 'bien  ' or 'FALLA ') .. n) end
    local function toca(c) local x, y = A.aPantalla(D.centro(c)); love.touchpressed(1, x, y) end
    love.draw(); A.lanza('solo', 1, 'solo'); love.draw(); local c = 2; local r = J.cas[c].rot; toca(c); ok('un toque gira', J.cas[c].rot == (r + 1) % 4 and not A.teclas())
    love.keypressed('left'); ok('las teclas sacan el cursor', A.teclas()); A.cur[1].x, A.cur[1].y = 2, 1; r = J.cas[2].rot; love.keypressed('space'); ok('espacio gira', J.cas[2].rot == (r + 1) % 4); love.keypressed('x'); ok('X gira al revés', J.cas[2].rot == r)
    love.keypressed('escape'); ok('Esc pausa', A.pausa()); love.draw(); love.keypressed('return'); ok('Intro sigue', not A.pausa()); love.focus(false); ok('pausa al salir', A.pausa()); love.keypressed('p'); ok('P sigue', not A.pausa())
    corre(60, 1); ok('nivel ganado y guardado', A.st() == 'fin' and (love.filesystem.read('progreso.txt') or ''):find('solo 1 %d') ~= nil); love.draw(); love.keypressed('return'); ok('siguiente nivel', A.st() == 'juego' and J.nv == N.solo[2])
    corre(130); ok('sin regar se pierde', A.st() == 'fin' and J.fin == 'pierde')
    A.lanza('equipo', 1, 'aqui'); love.draw(); local iz, de; for q, k in ipairs(J.cas) do if J.abre[k.tipo] and not k.fijo then if J.xy(q) < J.cx then iz = q elseif J.xy(q) > J.cx then de = q end end end
    local a, b = J.cas[iz].rot, J.cas[de].rot; toca(iz); toca(de); ok('los dos lados responden al dedo', J.cas[iz].rot ~= a and J.cas[de].rot ~= b); ok('cada uno solo lo suyo', not J.puede(1, de) and not J.puede(2, iz))
    local function px(j) return (D.centro((A.cur[j].y - 1) * J.W + A.cur[j].x)) end; local x1, x2 = px(1), px(2); love.keypressed('right'); love.keypressed('a'); ok('dos cursores', px(2) > x2 and px(1) <= x1 and A.cur[1].x < J.cx)      -- en pantalla: el tablero puede estar girado
    A.lanza('duelo', 1, 'maquina'); corre(4); local ce; for q, k in ipairs(J.cas) do if J.abre[k.tipo] and J.xy(q) == J.cx then ce = q end end; J.cas[ce].cerrojo = 0; ok('centro gira y se queda fijo', J.toca(1, ce) and not J.toca(1, ce)); corre(101); ok('el duelo acaba', A.st() == 'fin' and type(J.fin) == 'number'); print('  máquina sola: ' .. J.puntos[1] .. '-' .. J.puntos[2])
    A.lanza('duelo', 1, 'red'); ok('sin otra consola avisa', A.aviso() ~= nil); love.event.quit(); return end
  if GZ == 'tableros' then       -- todos los niveles, uno por captura, y el tamaño de casilla en puntos
    A.teclas(false); for _, m in ipairs{ 'solo', 'equipo', 'duelo' } do for i = 1, #N[m] do A.lanza(m, i, m == 'solo' and 'solo' or 'aqui'); if m == 'duelo' then corre(3.1) end; corre(1); foto(m .. i); print(('%s %d: %dx%d casilla de %.1f%s'):format(m, i, J.W, J.H, D.s, D.v == 1 and ', girado' or '')) end end
    love.event.quit(); return end
  if os.getenv('TACTIL') then A.teclas(false) end
  for k = 1, 6 do A.prog.solo[k] = k % 3 + 1 end
  love.update(.01); foto('01-menu'); A.modo('solo'); A.tipo('solo'); A.va('niveles'); foto('02-niveles'); A.modo('equipo'); A.tipo('aqui'); A.va('niveles'); foto('03-equipo'); A.modo('duelo'); A.tipo('maquina'); A.va('duelo'); foto('04-duelo'); A.va('ayuda'); foto('05-ayuda')
  for i, q in ipairs{ { 1, 0 }, { 5, 6 }, { 7, 22 }, { 14, 24 }, { 20, 62 } } do A.lanza('solo', q[1], 'solo'); corre(q[2], 1); if os.getenv('TACTIL') then A.teclas(false) end; foto('1' .. i .. '-solo') end
  A.lanza('equipo', 8, 'aqui'); corre(34, 2); foto('20-equipo'); love.focus(false); foto('21-pausa'); love.keypressed('escape')
  A.lanza('duelo', 2, 'maquina'); corre(40, 1); foto('22-duelo'); A.lanza('duelo', 3, 'aqui'); corre(30, 2); foto('23-duelo'); corre(80, 2); foto('24-fin')
  A.lanza('solo', 3, 'solo'); corre(60, 1); foto('25-fin'); A.lanza('solo', 3, 'solo'); corre(130); foto('26-pierde'); love.event.quit()
end
