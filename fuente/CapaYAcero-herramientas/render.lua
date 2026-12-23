package.path = DIR..'/?.lua;'..package.path
dofile(HERE..'/mock.lua')
local names = {'setColor','rectangle','circle','ellipse','polygon','line','arc','push','pop','translate','scale','rotate','setLineWidth','setLineJoin','setBlendMode','getDimensions','printf','setFont','clear','origin'}
local lg = {}
for _, n in ipairs(names) do local f = PY[n]; lg[n] = function(...) return f(...) end end
lg.newFont = function(path, size) return {size=size, bold=path:find('Bold') ~= nil, italic=path:find('Italic') ~= nil, getWidth=function() return 100 end} end
lg.newImage = function(id) local n = 0; for _ in pairs(id.pix) do n = n + 1 end; return {handle=PY.makeImage(id.w, id.h, id.pix), white=id.white, tinted=id.white and true or nil, setFilter=function() end} end
lg.draw = function(img, x, y, r, sx, sy) if img.canvas then PY.drawCanvas(img.canvas, x, y) else PY.draw(img, x, y, r or 0, sx or 1, sy) end end
lg.newCanvas = function(w, h, o) return {canvas=PY.newCanvas(w, h, o and o.dpiscale or 1), setFilter=function() end} end
lg.setCanvas = function(c) PY.setCanvas(c and c.canvas or -1) end
love.graphics = lg
love.image.newImageData = function(w, h)
  local id = {w=w, h=h, pix={}, white=true}
  for i = 1, w*h*4 do id.pix[i] = 0 end
  function id:setPixel(x, y, r, g, b, a) local i = (y*w+x)*4; self.pix[i+1], self.pix[i+2], self.pix[i+3], self.pix[i+4] = r, g, b, a or 1; if r < 0.99 or g < 0.99 or b < 0.99 then self.white = false end end
  return id
end
love.sound = nil; love.audio = nil
dofile(DIR..'/conf.lua'); love.conf({window={}, modules={}})
dofile(DIR..'/main.lua')
G = require 'game'; A = require 'art'; LV = require 'level'
love.load()
if ACT then G.loadAct(ACT) end
if require('fondo').bakeError then error('fondo: '..tostring(require('fondo').bakeError)) end
function shot(name) PY.begin(); love.draw(); PY.save(OUT..'/'..name..'.png') end
function sim(sec, I) for i = 1, math.floor(sec*120) do G.step(1/120, I or {mx=0}); if i % 2 == 0 then A.animate(G.p, 1/60); A.updateCape(G.p, 1/60, G.t); for _, e in ipairs(G.enemies) do A.animate(e, 1/60); if e.kind == 'elite' then A.updateCape(e, 1/60, G.t) end end end; I = I and {mx=I.mx, jump=I.jump} end end
function place(x, y) local p = G.p; p.x = x-14; p.y = y-p.h; p.vx, p.vy = 0, 0; p.cape = nil; p.capeO = nil; p.P = nil; p.dead = false; p.hp = 5; p.inv = 0; p.hurtT = 0; G.st = 'play'; sim(0.05); G.snapCamera(); G.fade = 0 end
