function love.conf(t)
  t.identity = "vidriera"
  t.version = "11.5"
  t.accelerometerjoystick = false
  t.window.title = "Vidriera"
  t.window.width = 1280
  t.window.height = 720
  t.window.resizable = true
  t.window.highdpi = true
  t.modules.physics = false
  t.modules.video = false
end
