function love.conf(t)
  t.identity = "capayacero"
  t.version = "11.0"
  t.window.title = "El Capitán de las Sombras"
  t.window.width, t.window.height = 1280, 720
  t.window.msaa = 4
  t.window.resizable = true
  t.window.highdpi = true
  t.window.vsync = 1
  t.modules.physics = false
  t.modules.video = false
end
