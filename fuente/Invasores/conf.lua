function love.conf(t)
  t.identity = "invasores"
  t.version = "11.5"
  t.window.title = "Invasores"
  t.window.width, t.window.height = 1280, 720
  t.window.resizable = true
  t.window.highdpi = true
  t.window.vsync = 1
  t.modules.physics = false
  t.modules.video = false
end
