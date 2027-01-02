-- Dobles con dos copias (probar_red.sh): las dos entran, vuelan con el piloto automático y cada una apunta lo que ve para compararlo.
return function(A)
  local J, R = A.J, A.R; local rol = os.getenv 'ROL'; local SAL = os.getenv 'SAL' or '/tmp/r'; local N = function(k, d) return tonumber(os.getenv(k) or d) end
  local T, tr, sale, gana, pausa = N('T', 40), N('TRAMO', 1), N('SALE', 1e9), N('GANA', 1e9), N('PAUSA', 1e9); local pausa2 = pausa+2
  local fotos = {}; for f in (os.getenv 'FOTOS' or ''):gmatch '[%d.]+' do fotos[#fotos+1] = tonumber(f) end
  if rol == 'host' then for _, m in ipairs{ 'solo', 'duo' } do if A.prog[m] then A.prog[m][N('MISION', 1)][3] = 4 end end end
  local t0, up, antes, paso, ult, red = love.timer.getTime(), love.update, '', 0, 0, require 'consola.red'; local saltos, ux = 0, {}
  local p = require 'piloto'.nuevo(N('TORPE', .6)); A.control(function() return p(J.nave), {} end)
  local nf, dibuja = 1, love.draw; love.draw = function() love.timer.sleep(.008) end
  local function tecla(...) for _, k in ipairs{ ... } do up(.1); up(.1); love.keypressed(k) end end
  function love.update(dt)
    local t = love.timer.getTime()-t0; up(dt); local st = A.st()..'/'..A.modo()
    if st ~= antes then local r = A.fin(); print(('%5.1f %s %s'):format(t, st, A.st() == 'fin' and tostring(r.gana)..' '..r.est..' estrellas'..(r.duo and ' '..r.duo[1]..' '..r.duo[2] or '') or '')); antes = st; paso = t end
    if A.st() == 'mapa' and rol == 'host' and t-paso > .5 then A.mision(N('MISION', 1)); A.irHangar('red') end
    if A.st() == 'portada' and t > 1 and t < 5 and A.R.listo() then if rol == 'host' then tecla('down', 'return') end
    elseif A.st() == 'hangar' and rol == 'host' and A.modo() == 'red' and R.otra and R.otra.en and t-paso > 1 then A.empieza(tr)
    elseif A.st() == 'fin' and rol == 'host' and t-paso > 1.5 then love.keypressed 'return' end
    if t > gana and rol == 'host' then gana = 1e9; J.fin = 'ganado'; J.tfin = 0 end
    if t > pausa and rol == 'guest' then pausa = 1e9; love.focus(false) end
    if t > pausa2 and rol == 'host' then pausa2 = 1e9; love.keypressed 'escape' end
    if t > sale and rol == 'guest' then sale = 1e9; love.keypressed 'escape'; tecla('down', 'return') end
    if J.eco and A.st() == 'juego' then for _, e in ipairs(J.enemigos) do local x = ux[e.id]; if x and math.abs(e.x-x) > 60 then saltos = saltos+1 end end; ux = {}; for _, e in ipairs(J.enemigos) do ux[e.id] = e.x end end
    if t-ult > 3 and A.st() == 'juego' then ult = t; local s = ''; for _, q in ipairs(J.naves) do s = s..('%d:%s x%d y%d v%d b%d p%d%s '):format(q.i, q.tipo, q.x, q.y, q.vida, q.bombas, q.puntos, q.caida and ' CAIDA' or '') end
      print(('%5.1f jt %.1f mision '..J.nm..' tramo %s enem %d balas %d obst %d premios %d jefe %s | %s| fps %d'):format(t, J.t, tostring(J.ntramo), #J.enemigos, #J.balas, #J.obst, #J.mejoras, J.jefe and math.floor(J.jefe.vida) or '-', s, love.timer.getFPS())) end
    if fotos[nf] and t > fotos[nf] then nf = nf+1; local nada = love.draw; love.draw = function() dibuja(); love.draw = nada end; love.graphics.captureScreenshot(function(im) local f = io.open(SAL..'/'..rol..(nf-1)..'.png', 'wb'); f:write(im:encode 'png':getString()); f:close() end) end
    if t > T then print(('mensaje rápido mayor %d bytes, %d rápidos, %d seguros, saltos %d'):format(red.maxFast, red.nFast, red.nSafe, saltos)); love.event.quit() end
  end
end
