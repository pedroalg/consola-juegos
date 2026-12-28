-- Las dos copias juegan solas (IA) y apuntan lo que ven.
return function(A)
  local J, R = A.J, A.R; local IA = require 'ia'; local red = require 'consola.red'; local host = os.getenv('ROL') == 'host'; local E = function(n, d) return tonumber(os.getenv(n) or d) end
  J.DUELO = E('DUELO', J.DUELO); local T, t0, up, pinta = E('T', 40), love.timer.getTime(), love.update, love.draw; local modo, niv = os.getenv('MODO') or 'equipo', E('NIVEL', 1)
  local antes, dic, e, pedido, pausa, sale, foto = '', 0, 1, false, E('PAUSA', 1e9), E('SALE', 1e9), E('FOTO', 1e9); local otra = false
  love.draw = function() love.timer.sleep(.008) end
  local function toca(c) local x, y = A.aPantalla(A.D.centro(c)); love.touchpressed(1, x, y) end
  local function linea() local s = {}; for _, h in ipairs(J.huertos) do s[#s + 1] = ('%s%.2f/%.2f'):format(h.estado:sub(1, 1), h.agua, h.crece) end; return ('t %.1f puntos %d-%d perdida %d fin %s  %s'):format(J.t, J.puntos[1], J.puntos[2], J.litros(), tostring(J.fin), table.concat(s, ' ')) end
  function love.update(dt) local t = love.timer.getTime() - t0; up(dt); if t < 1 then love.draw = pinta elseif t < 1.2 then love.draw = function() love.timer.sleep(.008) end end
    local s = A.st() .. '/' .. A.tipo() .. (A.pausa() and ' PAUSA' or ''); if s ~= antes then antes = s; print(('%5.1f %s | %s'):format(t, s, tostring(A.aviso()))) end
    if t > 2 and not pedido and R.listo() then pedido = true; if not host then A.lanza(modo, niv, 'red') end end          -- la pide la invitada
    if A.st() == 'juego' and not A.pausa() and not J.fin then e = e - dt; if e <= 0 then e = .7; local j = A.invitada() and 2 or 1
      local c = modo == 'equipo' and IA.piloto(j) or modo ~= 'equipo' and IA.jugada(j)
      if c and J.cas[c].tipo == 'fuente' then local o = IA.piloto(3 - j); if not o or J.cas[o].tipo ~= 'fuente' then c = nil end end; if c then toca(c) end end end
    if t > pausa then pausa = 1e9; if not host then love.focus(false) end end; if t > E('PAUSA', 1e9) + 2 and host and A.pausa() then love.keypressed('escape') end
    if t > sale and not host then sale = 1e9; love.keypressed('escape'); love.keypressed('up'); love.draw = pinta; love.draw(); love.keypressed('up'); for _ = 1, 3 do love.keypressed('down') end; love.keypressed('return') end
    if t > foto then foto = 1e9; pinta(); love.graphics.captureScreenshot(function(im) local f = io.open((os.getenv('SAL') or '/tmp/r') .. '/' .. (host and 'host' or 'guest') .. '.png', 'wb'); f:write(im:encode('png'):getString()); f:close() end) end
    if t - dic > 4 and J.cas and (A.st() == 'juego' or A.st() == 'fin') then dic = t; print(('%5.1f %s'):format(t, linea())) end
    if t > T then print(('mensaje rápido mayor %d bytes, %d rápidos, %d seguros'):format(red.maxFast, red.nFast, red.nSafe)); love.event.quit() end
  end
end
