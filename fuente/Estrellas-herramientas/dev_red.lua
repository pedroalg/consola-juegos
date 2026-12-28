-- Dobles con dos copias (probar_red.sh): las dos juegan con piloto y cada una apunta lo que ve, para compararlo.
return function(A)
  local J, R = A.J, A.R; local red = require 'consola.red'; local rol = os.getenv('ROL'); local E = function(n, d) return tonumber(os.getenv(n) or d) end
  local T, sale, pausa, SAL = E('T', 40), E('SALE', 1e9), E('PAUSA', 1e9), os.getenv('SAL') or '/tmp/r'; local pausa2 = pausa + 2
  local fotos = {}; for f in (os.getenv('FOTOS') or ''):gmatch('[%d.]+') do fotos[#fotos + 1] = tonumber(f) end
  local nn, yo = E('NOCHE', 1), rol == 'host' and 1 or 2; for i = 1, 15 do A.prog.duo[i] = 1 end
  A.control(function() local p = J.jug[yo]; if not p then return { x = 0, y = 0 } end; p.hab = .7; return J.ia(p, 1 / 60) end)
  local t0, up, antes, paso, dic, nf, saltos, ux = love.timer.getTime(), love.update, '', 0, 0, 1, 0, nil; local dibuja = love.draw; love.draw = function() love.timer.sleep(.008) end
  function love.update(dt)
    local t = love.timer.getTime() - t0; up(dt); local st = A.st() .. '/' .. A.modo() .. (A.pausa() and ' PAUSA' or '')
    if st ~= antes then local f = A.final(); print(('%5.1f %s %s'):format(t, st, A.st() == 'fin' and f and (tostring(f.gana) .. ' est ' .. f.est .. ' ' .. J.jug[1].puntos .. '-' .. J.jug[2].puntos) or '')); antes, paso = st, t end
    if rol == 'host' and A.modo() == 3 and R.otra and R.otra.en and t - paso > 1 then
      if A.st() == 'portada' then if os.getenv('LIBRE') then A.libre.rivales = 0; A.libre.parejas = false; A.libre.arena = 5; A.empiezaLibre() else A.noche(nn) end elseif A.st() == 'fin' then love.keypressed('return') end end
    if t > pausa and rol == 'guest' then pausa = 1e9; love.focus(false) end
    if t > pausa2 and rol == 'host' then pausa2 = 1e9; love.keypressed('escape') end
    if t > sale and rol == 'guest' then sale = 1e9; love.keypressed('escape'); love.keypressed('up'); love.keypressed('return') end
    if E('RAPIDO', 0) > 0 and rol == 'host' and A.st() == 'juego' and J.t > E('RAPIDO', 0) then J.t = E('RAPIDO', 0) end
    if A.st() == 'juego' then local p = J.jug[yo]; if ux and p.tp < .9 and math.abs(p.x - ux) > 60 then saltos = saltos + 1 end; ux = p.x end
    if t - dic > 3 and A.st() == 'juego' then dic = t; local s = ''; for _, p in ipairs(J.jug) do s = s .. ('%d,%d c%d p%d%s | '):format(p.x, p.y, #p.cola, p.puntos, p.atur > 0 and ' ATUR' or '') end
      print(('%5.1f t %.1f est %d pod %d %s %ssombra %s'):format(t, J.t, #J.est, #J.pod, s, J.viento and J.viento.est .. ' ' or '', J.sombra and ('%d,%d ×%d'):format(J.sombra.x, J.sombra.y, #J.sombra.panza) or '-')) end
    if fotos[nf] and t > fotos[nf] then nf = nf + 1; local nada = love.draw; love.draw = function() dibuja(); love.draw = nada end; love.graphics.captureScreenshot(function(im) local f = io.open(SAL .. '/' .. rol .. (nf - 1) .. '.png', 'wb'); f:write(im:encode('png'):getString()); f:close() end) end
    if t > T then print(('mensaje rápido mayor %d bytes, %d rápidos, %d seguros, saltos propios %d'):format(red.maxFast, red.nFast, red.nSafe, saltos)); love.event.quit() end
  end
end
