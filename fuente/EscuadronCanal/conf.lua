function love.conf(t)
  t.identity = 'escuadroncanal'
  t.version = '11.5'
  t.window.title = 'Escuadrón Canal'
  t.window.width, t.window.height = 1280, 720
  t.window.resizable = true
  t.window.highdpi = true
  t.modules.physics = false
  t.modules.video = false
end
