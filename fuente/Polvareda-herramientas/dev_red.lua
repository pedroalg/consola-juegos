-- Prueba de los dobles con dos copias (probar_red.sh). ROL=host|guest, CORTE=s, MODO=1..3. No se empaqueta.
local C, Mu, P, R = require 'carrera', require 'mundo', require 'pista', require 'red'
local falsa = require 'consola.red'
return function(J, aj, foto)
  local rol = os.getenv 'ROL'
  local host = rol == 'host'
  aj.coche = host and 2 or 3
  aj.circuito, aj.modo, aj.vueltas = host and tonumber(os.getenv 'CIR' or 4) or 2, tonumber(os.getenv 'MODO' or 1), 1
  local limite = tonumber(os.getenv 'T' or 100)
  local t, hecho, corr, ncorr, maxc, saltos = 0, {}, 0, 0, 0, 0
  local recibe = C.recibe
  function C.recibe(c, m, e)
    recibe(c, m, e)
    local d = math.sqrt(c.ex ^ 2 + c.ey ^ 2)
    if C.estado == 'corre' and C.t > 1 then corr, ncorr, maxc = corr + d, ncorr + 1, math.max(maxc, d) end
  end
  local function una(n, cond, f) if not hecho[n] and cond then hecho[n] = true; f() end end
  local function di(s) print(string.format('%5.1f %s', t, s)) end
  local real = love.update
  local fotos = {}
  function love.update(dt)
    t = t + dt
    real(dt)
    local p = J.pantalla
    una('menu', R.listo() and t > 3, function() di('conectado; pantalla ' .. p .. ', filas ' .. #J.menu); fotos.menu = true end)
    if host then
      una('cambia', t > 4, function() J.sel = 4; love.keypressed 'right'; love.keypressed 'left' end)
      una('corre', t > 5.5, function() J.sel = 1; love.keypressed 'return' end)
      una('pausa', p == 'carrera' and C.t > 6, function() love.keypressed 'p'; hecho.pt = t; di 'pausa puesta' end)
      una('sigue', hecho.pausa and J.pantalla == 'pausa' and t > hecho.pt + 2, function() di('sigo, estaba en ' .. J.pantalla .. string.format(' t=%.2f', C.t)); love.keypressed 'escape' end)
    else
      una('vepausa', p == 'pausa', function() di(string.format('veo la pausa del otro, t=%.2f', C.t)); fotos.pausa = true end)
    end
    if p == 'carrera' and R.dentro then
      una('manos', true, function() di('empieza en ' .. P.d.nombre .. ', soy ' .. C.yo.id); C.yo.humano = false; local l = {}; for i, c in ipairs(C.coches) do l[i] = c.id .. (c.remoto and 'r' or '') end; di(table.concat(l, ' ')) end)
      for _, s in ipairs{3, 10, 20, 30} do una('t' .. s, C.t > s, function()
        fotos['t' .. s] = true
        local l = {}; for _, c in ipairs(C.coches) do l[#l + 1] = string.format('%d:%.0f', c.id, c.prog) end; table.sort(l)
        di(string.format('t=%d  %s', s, table.concat(l, ' '))) end) end
    end
    if p == 'carrera' and R.dentro then una('ropa', C.t > 2, function() local l = {}; for i = 1, 7 do local c = C.busca(i); if c then l[#l + 1] = i .. ':' .. C.MODELOS[c.mod].id end end; di(table.concat(l, ' ')) end) end
    if p == 'final' then
      una('final', true, function() fotos.final1 = true end)
      una('final2', C.fin > 7, function()
        fotos.final2 = true
        local l = {}; for i, c in ipairs(C.orden) do l[i] = string.format('%d=%s', c.id, c.final and string.format('%.2f', c.final) or '-') end
        di('llegada: ' .. table.concat(l, ' ') .. '  menú ' .. #J.menu)
      end)
      una('otra', host and C.fin > 8 and #J.menu == 2, function() J.sel = 1; love.keypressed 'return'; hecho.manos = nil; hecho.pausa = true; hecho.sigue = true; di 'otra' end)
    end
    if not host and hecho.final and J.pantalla == 'carrera' and not hecho.dos then hecho.dos = true; hecho.manos = nil end
    if host and hecho.otra then una('sale', C.t > 5 and J.pantalla == 'carrera' and C.t < 8, function() love.keypressed 'p'; J.sel = #J.menu; love.keypressed 'return'; di('salgo a ' .. J.pantalla) end) end
    if not host and hecho.dos then una('solo', not R.dentro, function() di('me quedo solo en ' .. J.pantalla); hecho.solot = t end) end
    if not R.dentro and hecho.manos and not hecho.final then una('cortado', true, function() di('sin conexión, sigo en ' .. J.pantalla) end); C.yo.humano = false end
    if t > limite or hecho.sale and t > (hecho.salet or 1e9) or hecho.solot and t > hecho.solot + 3 then love.event.quit() end
    if hecho.sale and not hecho.salet then hecho.salet = t + 4 end
  end
  local dib = love.draw
  function love.draw()                              -- solo dibuja lo que se fotografía: así va a velocidad real
    if not next(fotos) then return end
    dib()
    for n in pairs(fotos) do foto(rol .. '_' .. n); fotos[n] = nil end
  end
  function love.quit()
    di(string.format('corrección media %.2f m, máxima %.2f m, %d mensajes rápidos, el mayor %d bytes, fin en %s', corr / math.max(1, ncorr), maxc, falsa.nFast, falsa.maxFast, J.pantalla))
  end
end
