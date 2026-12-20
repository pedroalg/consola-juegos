return function(G, readInput)
  local L, Scene, A, D = require 'level', require 'scene', require 'actors', require 'draw'
  local g = love.graphics
  G.loadLevel(14); G.loadLevel(2)
  local c = g.newCanvas(512, 512, {dpiscale=1, msaa=4})
  local f = g.newFont('font/baloo2-bold.ttf', 96); local f2 = g.newFont('font/baloo2-bold.ttf', 40)
  g.setCanvas{c, stencil=true}; g.clear(0, 0, 0, 1)
  g.push(); g.scale(512/180)
  Scene.sky(180, 180, 300, 1.3); Scene.back(180, 900, 60, 1.3)
  g.pop()
  g.push(); g.scale(512/180); g.translate(-1525, -20)
  Scene.level(180, 1525, 20)
  g.pop()
  g.setColor(.04, .03, .14, .35); g.rectangle('fill', 0, 0, 512, 512)
  D.glow('#ffb04e', 256, 330, 230, .45, 170)
  for i, p in ipairs{{70, 200}, {445, 185}, {75, 300}, {440, 290}} do g.push(); g.translate(p[1], p[2]); g.scale(4); A.fish(-6, -4, i); g.pop() end
  g.push(); g.translate(250, 455); g.scale(8.6); D.shadow(0, 0, 14, 2.4, .7); A.cat(0, 0, 1, 'stand', 0, .4); g.pop()
  local function title(s, font, y, col)
    g.setFont(font)
    g.setColor(.08, .05, .18, 1)
    for a = 0, 15 do local k = a/16*math.pi*2; g.printf(s, math.cos(k)*7, y+math.sin(k)*7+4, 512, 'center') end
    g.setColor(col); g.printf(s, 0, y, 512, 'center')
  end
  title('Bigotes', f, 2, {1, .69, .33})
  title('15 niveles', f2, 118, {1, .94, .85})
  g.setCanvas()
  c:newImageData():encode('png', 'cover.png')
  love.event.quit()
end
