-- Capturas de prueba (GZ=fotos | menus | bot). No se empaqueta.
local modo = os.getenv 'GZ' or 'fotos'
local C, Mu, P = require 'carrera', require 'mundo', require 'pista'
for i, s in ipairs(Mu.SHADERS) do local ok, e = love.graphics.validateShader(true, s); if not ok then print('SHADER GLES', i, e) end end
local k = 0
local function foto(n) love.graphics.captureScreenshot(function(d) local h = io.open((os.getenv 'SAL' or '/tmp') .. '/' .. n .. '.png', 'wb'); h:write(d:encode('png'):getString()); h:close() end) end
return function(J, aj)
  love.math.setRandomSeed(2)
  love.focus, love.visible = nil, nil
  aj.circuito = tonumber(os.getenv 'CIR' or 1)
  if modo == 'menus' then
    local pasos = {
      function() end, function() J.sel = 2; love.keypressed 'right'; love.keypressed 'right' end, function() J.sel = 1 end, function() J.sel = #J.menu; love.keypressed 'return' end,
      function() love.keypressed 'escape'; J.sel = 1; love.keypressed 'return'; for _ = 1, 100 do love.update(1 / 60) end end,
      function() for _ = 1, 260 do love.update(1 / 60) end; love.touchpressed(1, 120, love.graphics.getHeight() - 90); love.touchmoved(1, 160, love.graphics.getHeight() - 90) end,
      function() love.keypressed 'p' end,
      function() love.keypressed 'escape'; C.yo.humano = false; C.vueltas = 1; for _ = 1, 60 * 75 do love.update(1 / 60) end end,
    }
    function love.draw() k = k + 1; if not pasos[k] then love.event.quit() return end; pasos[k](); J.dibuja(); foto('menu' .. k) end
    local u = love.update; love.update = function(dt) end; local real = u
    for i, f in ipairs(pasos) do pasos[i] = function() love.update = real; f(); love.update = function() end end end
    return
  end
  if modo == 'coches' then                        -- todos los modelos, por delante y por detrás
    love.update = function() end
    local v = {.6, 2.6, 4.2}
    function love.draw()
      k = k + 1
      if k > 3 then love.event.quit() return end
      J.dibuja(); love.graphics.origin(); love.graphics.clear(.55, .50, .45); love.graphics.setColor(1, 1, 1); love.graphics.setBlendMode('alpha', 'premultiplied')
      for i = 1, #C.MODELOS do love.graphics.draw(Mu.vitrina(i, i, 0, v[k]), ((i - 1) % 4) * 480, math.floor((i - 1) / 4) * 350, 0, 480 / 660) end
      love.graphics.setBlendMode 'alpha'; foto('coches' .. k)
    end
    return
  end
  if modo == 'red' then return require 'dev_red' (J, aj, foto) end
  if modo == 'toque' then                         -- controles táctiles, teclado y pausa
    aj.auto = 0
    local w, h = love.graphics.getDimensions()
    local u = math.min(math.min(w, h) / 100, 4.2)
    local ax, ay = w - 17 * u, h - 17 * u
    local real = love.update
    local function pasa(n) for _ = 1, n do real(1 / 60) end end
    local function di(n, ok) print((ok and 'bien  ' or 'MAL   ') .. n) end
    love.graphics.origin(); J.dibuja()
    local P = require 'pista'
    J.sel = 3
    for i = 1, 5 do
      love.keypressed 'right'; pasa(40); love.graphics.origin(); J.dibuja()
      di('circuito ' .. P.d.nombre .. string.format('  texturas %.0f MB', love.graphics.getStats().texturememory / 1e6), P.i == i % 4 + 1)
    end
    J.sel = 1; love.keypressed 'return'; love.graphics.origin(); J.dibuja(); pasa(20); di('presentación', C.presentando() and C.cuenta > 6)
    love.touchpressed(9, w * .8, h * .4, 0, 0, 1); love.touchreleased(9); pasa(1); di('un toque la salta', not C.presentando() and C.estado == 'cuenta'); pasa(260)
    love.touchpressed(1, ax, ay, 0, 0, 1); pasa(30); di('gas con el pulgar', C.yo.gas == 1 and C.yo.vf > 2)
    love.touchmoved(1, ax - 7 * u, ay - 23 * u); pasa(2); di('rodar al nitro sin soltar gas', C.yo.nitro > 0 and C.yo.gas == 1 and C.yo.nitros == 2)
    love.touchpressed(2, 120, h - 100); love.touchmoved(2, 120 + 12 * u, h - 100); pasa(10); di('palanca a la derecha', C.yo.mando > .9)
    love.touchmoved(2, 120, h - 100 + 13 * u); pasa(2); di('palanca abajo frena', C.yo.freno == 1)
    love.touchreleased(2); love.touchreleased(1); pasa(2); di('soltar', C.yo.gas == 0 and C.yo.mando == 0)
    love.touchpressed(3, w - 8 * u, 8 * u); di('pausa táctil', J.pantalla == 'pausa'); love.touchreleased(3)
    love.keypressed 'escape'; di('seguir', J.pantalla == 'carrera')
    C.yo.vf = 0; for _ = 1, 3 do love.keypressed 'c'; pasa(20) end
    love.keypressed 'p'; di('pausa con teclado', J.pantalla == 'pausa')
    love.event.quit()
    return
  end
  if modo == 'portada' then                       -- escenas para la carátula
    love.update = function() end
    local T = {47.8, 48}
    function love.draw()
      k = k + 1
      if not T[k] then love.event.quit() return end
      if k == 1 then J.corre(); C.yo.humano = false end
      while C.t + (3.8 - math.min(3.8, C.cuenta)) < T[k] do J.tic(1 / 60) end
      local y, c = C.yo, Mu.cam
      c.x, c.y, c.z = y.x - math.cos(y.a) * .6, y.y - math.sin(y.a) * .6, y.z - .15
      c.rumbo, c.incl, c.dist, c.temblor = y.a + math.pi + .62, math.rad(24), 17, 0
      Mu.dibuja(1); foto('port' .. k)
    end
    return
  end
  local T = {0.5, 9.0, 12.5, 27.5, 32.8, 35.5, 47}
  love.update = function() end
  function love.draw()
    k = k + 1
    if not T[k] then love.event.quit() return end
    if k == 1 then aj.camara = tonumber(os.getenv 'CAM' or 1); J.corre(); C.yo.humano = false; J.pad(os.getenv 'TACTIL') end
    while C.t + (3.8 - math.min(3.8, C.cuenta)) < T[k] do J.tic(1 / 60) end
    J.dibuja(); foto(string.format('foto%02d', k))
  end
end
