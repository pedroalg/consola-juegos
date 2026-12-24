-- Atlas, piezas sueltas y utilidades de dibujo.
local g = love.graphics
local D = {}
local DT = require 'datos'
D.data = DT
local img, cache, K = {}, {}, 16/96
function D.hex(h, a)
  local c = cache[h]
  if not c then c = {tonumber(h:sub(2,3),16)/255, tonumber(h:sub(4,5),16)/255, tonumber(h:sub(6,7),16)/255, 1}; cache[h] = c end
  if a then return {c[1], c[2], c[3], a} end
  return c
end
function D.col(c, a) if type(c) == 'string' then c = D.hex(c) end g.setColor(c[1], c[2], c[3], a or c[4] or 1) end
function D.img(n) local i = img[n]; if not i then i = g.newImage('arte/'..n..(love.filesystem.getInfo('arte/'..n..'.png') and '.png' or '.jpg')); i:setFilter('linear', 'linear'); img[n] = i end return i end
-- libera los fondos y animales que no salen en el nivel y carga los que sí
function D.drop(keep, kinds)
  local pages = {}
  for c, set in pairs(DT.anim) do for _, a in pairs(set) do for _, f in ipairs(a.f) do pages[f[1]] = pages[f[1]] or {}; pages[f[1]][c] = true end end end
  for n, i in pairs(img) do
    local bg = n:match('^in_') or n:match('_lejos') or n:match('_medio')
    local use = not pages[n]; if pages[n] then for c in pairs(pages[n]) do if kinds[c] then use = true end end end
    if (bg and not keep[n]) or not use then i:release(); img[n] = nil end
  end
  for n, cs in pairs(pages) do for c in pairs(cs) do if kinds[c] then D.img(n) end end end
  collectgarbage()
end
local function quad(p) if not p.q then local i = D.img(p.a); p.i = i; p.q = g.newQuad(p.x, p.y, p.w, p.h, i:getDimensions()) end end
-- pieza n con su origen (pie) en x,y
function D.pz(n, x, y, sx, sy, r)
  local p = DT.p[n]; if not p then return end
  quad(p); sx = sx or 1; g.draw(p.i, p.q, x, y, r or 0, sx*K, (sy or sx)*K, -p.ox/K, -p.oy/K)
end
-- trozo horizontal de una pieza: de a a b (en unidades desde su borde izquierdo), dibujado con el borde en x
function D.cut(n, a, b, x, y, sy, c, d)
  local p = DT.p[n]; if not p then return end
  quad(p); p.cuts = p.cuts or {}; local k = a..':'..b..':'..(c or 0)..':'..(d or 0); local q = p.cuts[k]
  local x0, w = a/K, (b-a)/K; local y0, h = (c or 0)/K, ((d or p.h*K)-(c or 0))/K
  if not q then q = g.newQuad(p.x+x0, p.y+y0, w, h, p.i:getDimensions()); p.cuts[k] = q end
  sy = sy or 1; g.draw(p.i, q, x, y+(p.oy+(c or 0))*sy, 0, K, K*sy)
end
-- repisa de w casillas con extremos
local EL, M = .35*16, 16
function D.cap(n, x, w, y, sy)
  local X = x*16
  if w < 2 then D.cut(n, 0, EL+w*8, X-EL, y, sy); D.cut(n, EL+96-w*8, 96+2*EL, X+w*8, y, sy) return end
  D.cut(n, 0, EL+M, X-EL, y, sy)
  local m = w-2; local at = X+M
  while m > 0 do local k = math.min(4, m); D.cut(n, EL+M, EL+M+k*16, at, y, sy); at = at+k*16; m = m-k end
  D.cut(n, EL+80, 96+2*EL, X+w*16-M, y, sy)
end
-- muro o suelo repetido
function D.tex(n, x, y, w, h, vy)
  local i, t = D.img(n), DT.w[n]
  if not t.rep then i:setWrap('repeat', n:sub(1, 2) == 'g_' and 'clamp' or 'repeat'); t.rep = true; t.q = {} end
  local k = x..':'..y..':'..w..':'..h; local q = t.q[k]; local iw, ih = i:getDimensions()
  if not q then q = g.newQuad((x%t.u)/t.u*iw, n:sub(1, 2) == 'g_' and 0 or ((vy or y)%t.v)/t.v*ih, w/t.u*iw, h/t.v*ih, iw, ih); t.q[k] = q end
  g.draw(i, q, x, y, 0, t.u/iw, t.v/ih)
end
function D.clearTex() for _, t in pairs(DT.w) do if t.rep then t.q = {} end end end
-- fotograma i de una animación, con el pie en x,y
function D.frame(c, a, i, x, y, sx, sy, r)
  local f = DT.anim[c] and DT.anim[c][a] and DT.anim[c][a].f[i]; if not f then return end
  local im = D.img(f[1]); if not f.q then f.q = g.newQuad(f[2], f[3], f[4], f[5], im:getDimensions()) end
  local u = DT.unit and DT.unit[c] or K; g.draw(im, f.q, x, y, r or 0, sx*u, (sy or 1)*u, -f[6]/u, -f[7]/u); return f
end
function D.at(c, a, ticks) local A = DT.anim[c] and DT.anim[c][a]; if not A then return 1 end; local n = #A.f; local i = math.floor(ticks/60*A.fps); return A.loop and i%n+1 or math.min(i, n-1)+1 end

-- En iPhone y iPad los efectos se calculan por defecto con 16 bits: las cuentas grandes se desbordan (pantalla negra)
-- y las texturas grandes se ven a saltos. D.shader pasa todo el cálculo a alta precisión. Úsalo siempre en vez de newShader.
function D.shader(code)
  code = code:gsub('vec4 effect%(vec4 color, Image tex, vec2 tc, vec2 sc%)', 'vec4 calcula(vec4 color, Image tex, vec2 tc, vec2 sc)')
  return g.newShader('#ifdef GL_ES\nprecision highp float;\n#endif\n'..code..[[

#ifdef GL_ES
precision mediump float;
#endif
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) { return calcula(color, tex, VaryingTexCoord.st, love_PixelCoord); }]])
end
local function make(fn, s, s2) local d = love.image.newImageData(s, s2 or s); d:mapPixel(fn); local i = g.newImage(d); i:setFilter('linear', 'linear'); return i end
function D.init()
  D.base = D.shader('vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) { return Texel(tex, tc)*color; }')
  D.soft = make(function(x, y) local dx, dy = (x+.5)/64-1, (y+.5)/64-1; return 1, 1, 1, math.max(0, 1-math.sqrt(dx*dx+dy*dy))^2 end, 128)
  D.cone = make(function(x, y) local v = (y+.5)/128; local u = math.abs((x+.5)/64-1); local w = .10+.9*v; local e = math.max(0, 1-u/w); return 1, 1, 1, (e*e*(3-2*e))*(1-v)^1.3 end, 128)
  D.vgrad = make(function(_, y) return 1, 1, 1, 1-(y+.5)/64 end, 4, 64)
  D.hgrad = make(function(x) return 1, 1, 1, 1-(x+.5)/64 end, 64, 4)
  D.px = make(function() return 1, 1, 1, 1 end, 2)
end
function D.glow(c, x, y, r, a, ry) D.col(c, a); g.draw(D.soft, x, y, 0, r/64, (ry or r)/64, 64, 64) end
function D.shade(x, y, w, h, a, c) D.col(c or '#04040c', a); if h < 0 then g.draw(D.vgrad, x, y, 0, w/4, h/64) else g.draw(D.vgrad, x, y, 0, w/4, h/64) end end
function D.hshade(x, y, w, h, a, c) D.col(c or '#04040c', a); g.draw(D.hgrad, x, y, 0, w/64, h/4) end
return D
