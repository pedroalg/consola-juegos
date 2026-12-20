-- Utilidades de dibujo vectorial: degradados, formas suaves y brillos.
local g = love.graphics
local D = {}
local cache = {}
function D.hex(h, a)
  local c = cache[h]
  if not c then
    c = {tonumber(h:sub(2,3),16)/255, tonumber(h:sub(4,5),16)/255, tonumber(h:sub(6,7),16)/255, 1}; cache[h] = c
  end
  if a then return {c[1], c[2], c[3], a} end
  return c
end
local hex = D.hex
function D.mix(a, b, t)
  if type(a) == 'string' then a = hex(a) end if type(b) == 'string' then b = hex(b) end
  return {a[1]+(b[1]-a[1])*t, a[2]+(b[2]-a[2])*t, a[3]+(b[3]-a[3])*t, (a[4] or 1)+((b[4] or 1)-(a[4] or 1))*t}
end
function D.col(c, a) if type(c) == 'string' then c = hex(c) end g.setColor(c[1], c[2], c[3], a or c[4] or 1) end

local shader = g.newShader[[
extern vec4 c1; extern vec4 c2; extern vec2 p0; extern vec2 dir;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  float t = clamp(dot(sc - p0, dir), 0.0, 1.0);
  return mix(c1, c2, t) * vec4(1.0, 1.0, 1.0, color.a) * Texel(tex, tc);
}]]
-- Degradado de (x0,y0) a (x1,y1) en coordenadas locales. Sin argumentos, lo quita.
function D.grad(a, b, x0, y0, x1, y1)
  if not a then g.setShader() return end
  if type(a) == 'string' then a = hex(a) end if type(b) == 'string' then b = hex(b) end
  x0, y0 = g.transformPoint(x0, y0); x1, y1 = g.transformPoint(x1, y1)
  local dx, dy = x1-x0, y1-y0
  local l = math.max(dx*dx+dy*dy, 1e-6)
  g.setShader(shader); g.setColor(1, 1, 1, 1)
  shader:send('c1', a); shader:send('c2', b); shader:send('p0', {x0, y0}); shader:send('dir', {dx/l, dy/l})
end
-- Rectángulo con degradado vertical
function D.vr(a, b, x, y, w, h, r) D.grad(a, b, x, y, x, y+h); g.rectangle('fill', x, y, w, h, r or 0, r or 0); g.setShader() end
function D.hr(a, b, x, y, w, h, r) D.grad(a, b, x, y, x+w, y); g.rectangle('fill', x, y, w, h, r or 0, r or 0); g.setShader() end
function D.r(c, x, y, w, h, r) D.col(c); g.rectangle('fill', x, y, w, h, r or 0, r or 0) end

-- Curva cerrada que pasa por los puntos {x1,y1,x2,y2,...}
function D.curve(p, n)
  local c, o = #p/2, {}
  n = n or 5
  local function P(i) i = i%c; return p[i*2+1], p[i*2+2] end
  for i = 0, c-1 do
    local x0,y0 = P(i-1); local x1,y1 = P(i); local x2,y2 = P(i+1); local x3,y3 = P(i+2)
    for k = 0, n-1 do
      local t = k/n; local t2, t3 = t*t, t*t*t
      o[#o+1] = .5*(2*x1+(x2-x0)*t+(2*x0-5*x1+4*x2-x3)*t2+(3*x1-x0-3*x2+x3)*t3)
      o[#o+1] = .5*(2*y1+(y2-y0)*t+(2*y0-5*y1+4*y2-y3)*t2+(3*y1-y0-3*y2+y3)*t3)
    end
  end
  return o
end
function D.fill(pts)
  if love.math.isConvex(pts) then g.polygon('fill', pts) return end
  local ok, tr = pcall(love.math.triangulate, pts)
  if ok then for _, t in ipairs(tr) do g.polygon('fill', t) end else g.polygon('fill', pts) end
end
function D.blob(p, n) D.fill(D.curve(p, n)) end

local function radial(pow)
  local s = 128
  local d = love.image.newImageData(s, s)
  d:mapPixel(function(x, y)
    local dx, dy = (x+.5)/s*2-1, (y+.5)/s*2-1
    local v = math.max(0, 1-math.sqrt(dx*dx+dy*dy))
    return 1, 1, 1, v^pow
  end)
  local i = g.newImage(d); i:setFilter('linear', 'linear'); return i
end
local soft = radial(2)
function D.glow(c, x, y, r, a, ry)
  g.setBlendMode('add'); D.col(c, a)
  g.draw(soft, x, y, 0, r/64, (ry or r)/64, 64, 64)
  g.setBlendMode('alpha')
end
function D.shadow(x, y, r, ry, a) g.setColor(.02, .02, .08, a); g.draw(soft, x, y, 0, r/64, ry/64, 64, 64) end
return D
