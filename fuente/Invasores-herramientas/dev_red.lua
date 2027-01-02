-- Dobles con dos copias (probar_red.sh): las dos entran, juegan con piloto y cada una apunta lo que ve para compararlo.
return function(A)
  local J, R = A.J, A.R; local rol = os.getenv('ROL'); local SAL = os.getenv('SAL') or '/tmp/r'; local T = tonumber(os.getenv('T') or 40); local sale = tonumber(os.getenv('SALE') or 1e9)
  local gana, pausa = tonumber(os.getenv('GANA') or 1e9), tonumber(os.getenv('PAUSA') or 1e9); local pausa2 = pausa+2
  local fotos = {}; for f in (os.getenv('FOTOS') or ''):gmatch('[%d.]+') do fotos[#fotos+1] = tonumber(f) end
  local nv = tonumber(os.getenv('NIVEL') or 1); local mu = tonumber(os.getenv('MUNDO') or 1); local M = require 'niveles'
  if rol == 'host' then for w = 1, mu do for i = 1, w < mu and 8 or nv-1 do A.prog[M[w].id..'.'..i] = { 3, 1000 } end end; A.mundo(mu) end
  local t0, up, antes, paso, dt_, red = love.timer.getTime(), love.update, '', 0, 0, require 'consola.red'; local cae, golpes, saltos, ux = 0, 0, 0, {}
  local function piloto() local n = J.nave; local x, best = n.x, 1e9
    for i = 0, 24 do local q = 60+i*48; local p = math.abs(q-n.x)*.004
      for _, b in ipairs(J.balas) do if b.vy > 0 then local s = (J.YNAVE-b.y)/b.vy; if s > -.1 and s < .9 and math.abs(b.x+b.vx*s-q) < 50 then p = p+4 end end end
      for _, e in ipairs(J.enemigos) do if e.y > 380 and math.abs(e.x-q) < 90 then p = p+5 end end
      local d = 1e9; for _, e in ipairs(J.enemigos) do d = math.min(d, math.abs(e.x-q)) end; for _, m in ipairs(J.mejoras) do d = math.min(d, math.abs(m.x-q)*(m.q == 'rescate' and .1 or .5)) end; if J.jefe then d = math.min(d, math.abs(J.jefe.x-q)) end
      if d < 1e9 then p = p+d*.006 end; if p < best then best, x = p, q end end
    return { x = math.max(-1, math.min(1, (x-n.x)/30)), fuego = true }, {} end
  A.control(piloto)
  local nf = 1; local dibuja = love.draw; love.draw = function() love.timer.sleep(.008) end   -- sin dibujar va a 60 fotogramas de verdad
  function love.update(dt)
    local t = love.timer.getTime()-t0; up(dt); local st = A.st()..'/'..A.modo()..' mundo '..A.mundo()
    if st ~= antes then print(('%5.1f %s %s'):format(t, st, st:find('fin') and (function() local r = A.fin(); return tostring(r.gana)..' '..r.est..' estrellas'..(r.duo and ' '..r.duo[1]..' '..r.duo[2] or '') end)() or '')); antes = st; paso = t end
    if A.st() == 'portada' and t > 1 then love.keypressed('return')
    elseif A.st() == 'mapa' and rol == 'host' and A.modo() == 'red' and R.otra and R.otra.en and t-paso > 1 then A.empieza(nv)
    elseif (A.st() == 'fin' or A.st() == 'final') and rol == 'host' and t-paso > 2.5 then love.keypressed('return') end
    if t > gana and rol == 'host' then gana = 1e9; J.fin = 'ganado'; J.tfin = 0; J.avisos[1] = { t = 'ganado', x = 640, y = 300 } end
    if t > pausa and rol == 'guest' then pausa = 1e9; love.focus(false) end
    if t > pausa2 and rol == 'host' then pausa2 = 1e9; love.keypressed('escape') end
    if t > sale and rol == 'guest' then sale = 1e9; love.keypressed('escape'); love.update(.1); love.update(.1); love.keypressed('down'); love.keypressed('return') end
    if J.eco and A.st() == 'juego' then for _, e in ipairs(J.enemigos) do local x = ux[e.id]; if x and math.abs(e.x-x) > 45 then saltos = saltos+1 end end; ux = {}; for _, e in ipairs(J.enemigos) do ux[e.id] = e.x end end
    if t-dt_ > 3 and A.st() == 'juego' then dt_ = t; local n = J.naves; local e = {}; for _, q in ipairs(J.enemigos) do e[#e+1] = q.id end; table.sort(e)
      print(('%5.1f jt %.1f enem %d balas %d burb %d jefa %s | %s | fps %d'):format(t, J.t, #J.enemigos, #J.balas, #J.mejoras, J.jefe and math.floor(J.jefe.vida) or '-', (function() local s = ''; for _, q in ipairs(n) do s = s..('%d:x%d v%d p%d %s%d%s '):format(q.i, q.x, q.vidas, q.puntos, q.arma, q.nivel, q.caida and ' CAIDA' or '') end; return s end)(), love.timer.getFPS())) end
    if fotos[nf] and t > fotos[nf] then nf = nf+1; local nada = love.draw; love.draw = function() dibuja(); love.draw = nada end; love.graphics.captureScreenshot(function(im) local f = io.open(SAL..'/'..rol..(nf-1)..'.png', 'wb'); f:write(im:encode('png'):getString()); f:close() end) end
    if t > T then print(('mensaje rápido mayor %d bytes, %d rápidos, %d seguros, saltos %d'):format(red.maxFast, red.nFast, red.nSafe, saltos)); love.event.quit() end
  end
end
