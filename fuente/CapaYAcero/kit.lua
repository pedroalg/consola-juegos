-- KIT DE PIEZAS: arquitectura y atrezo dibujados por código, reutilizables en cualquier nivel.
-- Cada pieza se dibuja igual en el plano de juego o en un plano de fondo: el kit aplica la
-- profundidad (K.depth mezcla con la calima K.haze), la sombra (K.shade) y el nivel de detalle (K.lod).
local K = {depth=0, shade=1, haze={0.3, 0.15, 0.3}, lod=1, t=0, lights=nil, smokes=nil,
           view={x0=-1e9, x1=1e9, y0=-1e9, y1=1e9}}
local lg
local sin, cos, pi, abs, min, max, floor, sqrt = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor, math.sqrt

local function hash(a, b, c) local n = sin(a*127.1 + (b or 0)*311.7 + (c or 0)*74.7)*43758.5453; return n - floor(n) end
K.hash = hash

-- colores base a plena luz de atardecer; col() los oscurece y los funde con la calima
local C = {
  plaster1={0.50, 0.38, 0.38}, plaster2={0.56, 0.42, 0.36}, plaster3={0.44, 0.36, 0.42},
  brick={0.52, 0.25, 0.20}, stone={0.48, 0.43, 0.46}, trim={0.60, 0.53, 0.52},
  wood={0.30, 0.18, 0.13}, iron={0.07, 0.06, 0.09}, tile={0.62, 0.27, 0.18}, slate={0.19, 0.21, 0.31},
  hull={0.34, 0.2, 0.13}, sail={0.86, 0.8, 0.68}, water={0.13, 0.27, 0.33}, rock={0.36, 0.35, 0.4}, marble={0.7, 0.66, 0.62},
  glass={0.07, 0.06, 0.12}, void={0.05, 0.035, 0.07}, clay={0.60, 0.33, 0.22}, leaf={0.16, 0.26, 0.17},
  leafRed={0.56, 0.17, 0.14}, bark={0.2, 0.14, 0.12}, bronze={0.62, 0.46, 0.2},
  cloth1={0.62, 0.14, 0.16}, cloth2={0.78, 0.72, 0.62}, cloth3={0.2, 0.3, 0.5}, cloth4={0.7, 0.55, 0.2},
}
K.C = C
local C0 = {}
for n, c in pairs(C) do C0[n] = {c[1], c[2], c[3]} end
local RIMC = {1, 0.56, 0.3}
K.sizes = {} -- tamaño de las piezas propias de cada ambiente al componer un fondo

-- aplica un tema: colores propios, color del contraluz y nieve
function K.theme(th)
  for n, c in pairs(C0) do C[n] = {c[1], c[2], c[3]} end
  for n, c in pairs(th.colors or {}) do C[n] = {c[1], c[2], c[3]} end
  local r = th.rim or {1, 0.56, 0.3}
  RIMC[1], RIMC[2], RIMC[3] = r[1], r[2], r[3]
  K.snow = th.snow
  for _, n in ipairs(th.sheets or {}) do K.sheet(n) end
end
local function col(name, m, a)
  local c = type(name) == 'table' and name or C[name]
  m = (m or 1)*K.shade
  local d, h = K.depth, K.haze
  lg.setColor(c[1]*m*(1-d)+h[1]*d, c[2]*m*(1-d)+h[2]*d, c[3]*m*(1-d)+h[3]*d, a or 1)
end
local function lightc(m, a)
  local d, h = K.depth*0.45, K.haze
  m = m or 1
  lg.setColor(0.98*m*(1-d)+h[1]*d, 0.62*m*(1-d)+h[2]*d, 0.26*m*(1-d)+h[3]*d, a or 1)
end
local function rim(a) lg.setColor(RIMC[1], RIMC[2], RIMC[3], a*(1-K.depth*0.55)) end
K.col, K.lightc, K.rim = col, lightc, rim
local function rect(x, y, w, h) lg.rectangle('fill', x, y, w, h) end
local function seen(x, y, w, h)
  local v = K.view
  return x < v.x1 and x+w > v.x0 and y < v.y1 and y+h > v.y0
end
K.seen = seen

function K.gradient(stops, h)
  local id = love.image.newImageData(1, h)
  for y = 0, h-1 do
    local k = y/(h-1)
    local a, b = stops[1], stops[#stops]
    for i = 1, #stops-1 do
      if k >= stops[i][1] and k <= stops[i+1][1] then a, b = stops[i], stops[i+1]; break end
    end
    local u = (b[1] == a[1]) and 0 or (k-a[1])/(b[1]-a[1])
    id:setPixel(0, y, a[2]+(b[2]-a[2])*u, a[3]+(b[3]-a[3])*u, a[4]+(b[4]-a[4])*u, (a[5] or 1)+((b[5] or 1)-(a[5] or 1))*u)
  end
  local img = lg.newImage(id); img:setFilter('linear', 'linear')
  return img
end

function K.init()
  lg = love.graphics
  local gid = love.image.newImageData(64, 64)
  for y = 0, 63 do for x = 0, 63 do
    local dx, dy = (x+0.5)/32-1, (y+0.5)/32-1
    local k = max(0, 1-sqrt(dx*dx+dy*dy))
    gid:setPixel(x, y, 1, 1, 1, k*k)
  end end
  K.glow = lg.newImage(gid); K.glow:setFilter('linear', 'linear')
  K.gradUp = K.gradient({{0, 1, 1, 1, 0}, {1, 1, 1, 1, 1}}, 64)
  -- texturas pintadas de los materiales (512x512, en gris y sin costura): el color lo pone cada pieza
  K.tex = {}
  for _, n in ipairs{'stone', 'brick', 'plaster', 'rock', 'wood'} do
    local ok, img = pcall(lg.newImage, 'img/tex_'..n..'.png', {mipmaps=true})
    if ok then
      img:setFilter('linear', 'linear'); img:setWrap('repeat', 'repeat')
      K.tex[n] = img
    end
  end
  K.box, K.img, K.oq, K.sheets = nil, {}, {}, {}
  for _, sheet in ipairs{'objetos', 'arboles', 'huecos', 'remates', 'franjas', 'tejados', 'marcador', 'cronista', 'grabados'} do K.sheet(sheet) end
  if K.tex.stone then K.quad = lg.newQuad(0, 0, 1, 1, 512, 512) end
end

-- icono pintado sin luz de escena (marcador y carteles): centrado en (x, y) salvo que se dé otro punto
function K.icon(name, x, y, w, h, a, rot, cx, cy)
  local b = K.box and K.box[name]
  if not b then return false end
  local sx = w and w/b[3] or h/b[4]
  lg.setColor(1, 1, 1, a or 1)
  lg.draw(K.img[name], K.oq[name], x, y, rot or 0, sx, h and h/b[4] or sx, b[3]*(cx or 0.5), b[4]*(cy or 0.5))
  return true
end

-- soga pintada de (x1, y1) a (x2, y2), en tramos enteros; devuelve false si no hay lámina
function K.ropeLine(x1, y1, x2, y2, w, m, a)
  local b = K.box and K.box.rope
  if not b then return false end
  if not K.ropeQ then local iw, ih = K.img.rope:getDimensions(); K.ropeQ = lg.newQuad(b[1], b[2]+12, b[3], b[4]-24, iw, ih) end
  local dx, dy = x2-x1, y2-y1
  local len = math.sqrt(dx*dx + dy*dy); if len < 1 then return true end
  local sx, qh = w/b[3], b[4]-24
  local n = max(1, floor(len/(qh*sx) + 0.5))
  local rot, sy = math.atan2(dy, dx) - math.pi/2, len/(n*qh)
  col({1, 1, 1}, m, a)
  for k = 0, n-1 do lg.draw(K.img.rope, K.ropeQ, x1 + dx*k/n, y1 + dy*k/n, rot, sx, sy*1.01, b[3]/2, 0) end
  return true
end

-- carga una lámina de piezas pintadas y apunta sus recuadros
function K.sheet(name)
  if K.sheets[name] then return end
  local ok, all = pcall(require, 'piezas')
  local good, img = pcall(lg.newImage, 'img/'..name..'.png', {mipmaps=true})
  if not (ok and good and all[name]) then return end
  img:setFilter('linear', 'linear'); K.box = K.box or {}
  if name == 'objetos' then K.obj = img end
  if name == 'franjas' or name == 'franjas2' then img:setWrap('mirroredrepeat', 'clamp') end
  local iw, ih = img:getDimensions()
  if name == 'marcador' and K.box.cross then K.box.crucero, K.img.crucero, K.oq.crucero = K.box.cross, K.img.cross, K.oq.cross end   -- el crucero de piedra se llama igual que la cruz del marcador
  for n, b in pairs(all[name]) do K.box[n] = b; K.img[n] = img; K.oq[n] = lg.newQuad(b[1], b[2], b[3], b[4], iw, ih) end
  K.sheets[name] = img
end

-- franja horizontal pintada, repetida en espejo a lo largo de w; h es su alto
function K.strip(name, x, y, w, h, m, shift)
  local b = K.box and K.box[name]
  if not b then return false end
  local s = h/b[4]
  K.sq = K.sq or lg.newQuad(0, 0, 1, 1, 1024, 1024)
  K.sq:setViewport((shift or 0)/s, b[2]+1, w/s, b[4]-2)
  col({1, 1, 1}, m); lg.draw(K.img[name], K.sq, x, y, 0, s, h/(b[4]-2))
  return true
end

-- faldón de tejado: la misma franja recortada en trapecio, de (xa0,xb0) abajo a (xa1,xb1) arriba; rows = franjas de alto
function K.slope(name, xa0, xb0, y0, xa1, xb1, y1, rows, m)
  local b = K.box and K.box[name]
  if not b then return false end
  K.sm = K.sm or lg.newMesh(4, 'fan', 'stream')
  local rh = (y0-y1)/rows
  local s = rh/b[4]
  for r = 0, rows-1 do
    local u0, u1 = r/rows, (r+1)/rows
    local l0, r0, l1, r1 = xa0+(xa1-xa0)*u0, xb0+(xb1-xb0)*u0, xa0+(xa1-xa0)*u1, xb0+(xb1-xb0)*u1
    local yb, yt = y0-rh*r, y0-rh*(r+1)
    local function U(x) return (x-xa0+r*37)/s/1024 end
    local vb, vt = (b[2]+b[4]-1)/1024, (b[2]+1)/1024
    K.sm:setVertices{{l0, yb, U(l0), vb}, {r0, yb, U(r0), vb}, {r1, yt, U(r1), vt}, {l1, yt, U(l1), vt}}
    K.sm:setTexture(K.img[name])
    col({1, 1, 1}, m); lg.draw(K.sm)
  end
  return true
end

-- objeto pintado (img/objetos.png y demás láminas): (x, y) es su punto (cx, cy) en fracciones del dibujo, w su ancho o h su alto.
-- Devuelve false si no hay lámina, y entonces cada pieza se dibuja por código.
function K.sprite(name, x, y, w, h, cx, cy, m, rot, a)
  local b = K.box and K.box[name]
  if not b then return false end
  local sx = w and w/b[3] or h/b[4]
  local sy = h and h/b[4] or abs(sx)
  col({1, 1, 1}, m, a)
  lg.draw(K.img[name], K.oq[name], x, y, rot or 0, sx, sy, b[3]*(cx or 0.5), b[4]*(cy or 1))
  return true
end

-- rellena un rectángulo con una textura teñida; ax, ay = punto fijo al que se agarra el dibujo.
-- El gris medio de las texturas es 0,5: por eso el color va al doble.
function K.fill(tex, x, y, w, h, colour, m, ax, ay, size)
  local img = K.tex and K.tex[tex]
  if not img then return false end
  local s = (size or 256)/512
  K.quad:setViewport((x-(ax or x))/s, (y-(ay or y))/s, w/s, h/s)
  col(colour, (m or 1)*2)
  lg.draw(img, K.quad, x, y, 0, s, s)
  return true
end

-- halo de luz cálida: inmediato en el plano de juego, o anotado para que el fondo lo haga parpadear
local function halo(x, y, r, seed)
  if K.lights == false then return end
  if K.lights then K.lights[#K.lights+1] = {x=x, y=y, r=r, k=hash(seed or x, y)}; return end
  local fl = 0.8 + 0.14*sin(K.t*(3+hash(x, y)*7) + x) + 0.06*sin(K.t*17 + y)
  lg.setBlendMode('add')
  lg.setColor(1, 0.55, 0.2, 0.5*fl); lg.draw(K.glow, x-r, y-r, 0, r*2/64)
  lg.setBlendMode('alpha')
end
K.halo = halo

function K.fog(W, camx, t, y, par, r, g, b, a, seed)
  lg.setColor(r, g, b, a)
  for i = 1, 6 do
    local w = 620 + hash(i, seed)*620
    local x = (hash(i, seed+1)*(W+w)*1.7 + t*(7+hash(i, seed+2)*13) - camx*par) % (W+w) - w
    local yy = y + (hash(i, seed+3)-0.5)*100 + sin(t*0.3+i)*10
    local h = 130 + hash(i, seed+4)*110
    lg.draw(K.glow, x, yy-h/2, 0, w/64, h/64)
  end
end

function K.smoke(x, y, t, k0, big, a)
  for k = 0, 6 do
    local ph = (t*0.16 + k/7 + k0) % 1
    local sz = (34 + ph*150)*big
    lg.setColor(0.62, 0.52, 0.62, sin(pi*ph)*(a or 0.5))
    lg.draw(K.glow, x + ph*90*big + sin(ph*5+k)*10 - sz/2, y - ph*260*big - sz/2, 0, sz/64)
  end
end

---------------------------------------------------------------- muros
-- style: plaster1..3 (revoco con desconchones), brick (ladrillo), stone (sillería)
function K.wall(x, y, w, h, style, seed)
  local v = K.view
  local y0, y1 = max(y, v.y0), min(y+h, v.y1)
  if y1 <= y0 or x > v.x1 or x+w < v.x0 then return end
  col(style); rect(x, y0, w, y1-y0)
  if K.lod < 1 then return end
  local plaster = style ~= 'brick' and style ~= 'stone'
  local painted = K.fill(plaster and 'plaster' or style, x, y0, w, y1-y0, style, 1, x - floor(hash(seed, 91)*4)*64, y, style == 'brick' and 200 or 256)
  if painted and not plaster then return end
  if style == 'brick' then
    local r0, r1 = floor((y0-y)/12), floor((y1-y)/12)
    col(style, 0.74)
    for r = r0, r1 do rect(x, y+r*12, w, 1.2) end
    for r = r0, r1 do
      for k = 1, 2 do
        local hx = hash(seed, r, k)
        if hx > 0.5 then
          col(style, 0.78 + hx*0.5)
          rect(x + 2 + floor(hash(seed+1, r, k)*(w-32)/14)*14, y+r*12+1.5, 26, 10)
        end
      end
    end
  elseif style == 'stone' then
    local r0, r1 = floor((y0-y)/26), floor((y1-y)/26)
    for r = r0, r1 do
      local off = (r % 2)*28
      for k = 0, floor(w/56)+1 do
        local bx = x + k*56 - off
        local hx = hash(seed, r, k)
        if hx > 0.62 and bx > x and bx+54 < x+w then col(style, 0.84 + hx*0.3); rect(bx+1, y+r*26+1, 54, 24) end
      end
      col(style, 0.7); rect(x, y+r*26, w, 1.3)
      for k = 0, floor(w/56)+1 do
        local bx = x + k*56 - off
        if bx > x+2 and bx < x+w-2 then rect(bx, y+r*26, 1.3, 26) end
      end
    end
  else
    -- revoco: manchas de humedad, desconchones que enseñan el ladrillo y grietas
    local n = max(2, floor(w*min(h, 1200)/70000))
    for k = 1, n do
      local px, py = x + hash(seed, k)*w*0.8, y + hash(seed, k, 2)*min(h, 1100)
      local s = 90 + hash(seed, k, 3)*160
      if py+s > y0 and py-s < y1 then col(style, 0.6, 0.5); lg.draw(K.glow, max(x, px-s/2), py-s/2, 0, min(s, x+w-max(x, px-s/2))/64, s/64) end
    end
    for k = 1, n do
      local px, py = x + 10 + hash(seed, k, 5)*(w-90), y + 30 + hash(seed, k, 6)*min(h, 1000)
      if py < y1 and py+60 > y0 then
        for r = 0, 3 do
          local bw = 3 + floor(hash(seed, k, r+9)*3)
          local ox = floor(hash(seed, k, r+20)*2)*13
          for b = 0, bw-1 do
            local bx = px+ox+b*26+(r%2)*13
            if not K.fill('brick', bx, py+r*12, 26, 12, 'brick', 0.95, px, py, 200) then
              col('brick', 0.75 + hash(k, r, b)*0.4); rect(bx, py+r*12, 24.5, 10.5)
            end
          end
        end
      end
    end
    col(style, 0.62); lg.setLineWidth(1.2)
    for k = 1, 2 do
      local px, py = x + hash(seed, k, 30)*w, y + 40 + hash(seed, k, 31)*500
      if py < y1 and py+120 > y0 then lg.line(px, py, px+8, py+34, px-5, py+70, px+6, py+118) end
    end
  end
end

-- esquinas de piedra
function K.quoins(x, y, h, right)
  local v = K.view
  for r = max(0, floor((v.y0-y)/22)), min(floor(h/22), floor((v.y1-y)/22)) do
    local bw = (r % 2 == 0) and 26 or 16
    col('trim', 0.82 + hash(r, x)*0.2)
    rect(right and x-bw or x, y+r*22+1, bw, 20)
  end
end

function K.cornice(x, y, w)
  if K.strip('cornice', x-8, y, w+16, 18, 0.9) then rim(0.4); rect(x-8, y, w+16, 1.4); return end
  col('trim', 0.8); rect(x-4, y+6, w+8, 5)
  col('trim'); rect(x-8, y, w+16, 7)
  if K.lod >= 1 then
    col('trim', 0.7)
    for k = 0, floor((w+4)/12) do rect(x-2+k*12, y+11, 6, 4) end
  end
  rim(0.5); rect(x-8, y, w+16, 1.6)
end

function K.course(x, y, w)
  col('trim', 0.92); rect(x, y, w, 6)
  lg.setColor(0, 0, 0, 0.22); rect(x, y+6, w, 3)
  rim(0.22); rect(x, y, w, 1.2)
end

-- alero de madera con canecillos y cubierta de teja
function K.roof(x, y, w, seed)
  if not seen(x-12, y-4, w+24, 40) then return end
  if K.strip('eave', x-9, y-3, w+18, 33, 0.95, hash(seed, 1)*300) then
    if K.snow then K.snowcap(x-9, y, w+18, seed) end
    return
  end
  col('wood', 0.45); rect(x-6, y+12, w+12, 9)
  if K.lod >= 1 then
    col('wood', 0.8)
    for k = 0, floor(w/34) do
      local bx = x + 6 + k*34
      if bx < x+w-10 then lg.polygon('fill', bx, y+14, bx+9, y+14, bx+9, y+19, bx, y+26) end
    end
  end
  col('tile', 0.62); rect(x-9, y, w+18, 14)
  local n = max(1, floor((w+18)/13))
  local tw = (w+18)/n
  for k = 0, n-1 do
    local v = hash(seed, k)
    if v > 0.07 then
      col('tile', 0.8 + v*0.35)
      lg.rectangle('fill', x-9+k*tw+1, y+2, tw-2, 12, 4, 4)
    end
    if v > 0.9 then col('leaf', 0.9, 0.8); lg.circle('fill', x-9+k*tw+tw/2, y+3, 4) end -- musgo
  end
  rim(0.75); rect(x-9, y, w+18, 2)
  if K.snow then K.snowcap(x-9, y, w+18, seed) end
end

-- manto de nieve sobre un borde horizontal
function K.snowcap(x, y, w, seed)
  lg.setColor(0.86*(1-K.depth)+K.haze[1]*K.depth, 0.9*(1-K.depth)+K.haze[2]*K.depth, 0.98*(1-K.depth)+K.haze[3]*K.depth)
  lg.rectangle('fill', x, y-6, w, 9, 4, 4)
  if K.lod >= 1 then
    for k = 0, floor(w/26) do
      local hv = hash(seed or x, k, 77)
      if hv > 0.4 then lg.ellipse('fill', x+8+k*26, y+2, 7+hv*5, 4+hv*4) end
    end
  end
end

---------------------------------------------------------------- huecos
-- kind: plain, arched, shutter, grille, balcony, attic, oculus
-- Ventanas pintadas: rectángulo del vano dentro de huecos.png y cuánto se sale por arriba del vano pedido
local PANE = {
  win={90, 68, 167, 181}, winL={346, 68, 422, 181}, shutter={601, 68, 678, 181}, shutterL={857, 68, 934, 181},
  arched={84, 297, 171, 442}, archedL={341, 297, 428, 442}, grille={604, 318, 678, 435}, grilleL={860, 318, 934, 435},
  balcony={91, 532, 166, 692}, balconyL={347, 532, 422, 692},
}
local function painted(x, y, w, h, kind, lit, seed)
  if kind == 'oculus' then
    local r = w/2
    if not K.sprite('rose', x+r, y+r, w+16, h+16, 0.5, 0.5, 0.95) then return false end
    if lit then
      lg.setBlendMode('add'); lightc(0.35); lg.circle('fill', x+r, y+r, r*0.72); lg.setBlendMode('alpha')
      halo(x+r, y+r, r*4.5, seed)
    end
    return true
  end
  local n = PANE[kind] and kind or 'win'
  if lit then n = n..'L' end
  local b, p = K.box and K.box[n], PANE[n]
  if not b then return false end
  if kind == 'arched' then y = y-w/2; h = h+w/2 elseif kind == 'balcony' then y = y-10; h = h+12 end
  local sx, sy = w/(p[3]-p[1]), h/(p[4]-p[2])
  col({1, 1, 1}, 0.92); lg.draw(K.img[n], K.oq[n], x, y, 0, sx, sy, p[1]-b[1], p[2]-b[2])
  if lit then
    -- la luz de dentro no depende de la sombra de la calle
    lg.setBlendMode('add'); lightc(0.2)
    if kind == 'arched' then rect(x, y+w/2, w, h-w/2); lg.arc('fill', 'pie', x+w/2, y+w/2, w/2, pi, 2*pi, 12)
    elseif kind == 'balcony' then rect(x, y, w, h*0.62)
    else rect(x, y, w, h) end
    lg.setBlendMode('alpha')
    halo(x+w/2, y+h/2, w*3.2, seed)
  end
  return true
end

function K.window(x, y, w, h, kind, lit, seed)
  if not seen(x-20, y-20, w+40, h+50) then return end
  if painted(x, y, w, h, kind, lit, seed) then return end
  local lod = K.lod
  if kind == 'oculus' then
    local r = w/2
    col('trim'); lg.circle('fill', x+r, y+r, r+4)
    if lit then lightc(0.9) else col('glass') end
    lg.circle('fill', x+r, y+r, r)
    if lod >= 1 then
      col('trim', 0.75); lg.setLineWidth(1.6)
      for k = 0, 3 do local a = k*pi/4; lg.line(x+r-cos(a)*r, y+r-sin(a)*r, x+r+cos(a)*r, y+r+sin(a)*r) end
      lg.circle('fill', x+r, y+r, r*0.22)
    end
    if lit then halo(x+r, y+r, r*4.5, seed) end
    return
  end
  col('trim'); rect(x-4, y-4, w+8, h+8)
  if kind == 'arched' then lg.arc('fill', 'pie', x+w/2, y, w/2+4, pi, 2*pi, 12) end
  if lit then lightc(0.88) else col('glass') end
  rect(x, y, w, h)
  if kind == 'arched' then lg.arc('fill', 'pie', x+w/2, y, w/2, pi, 2*pi, 12) end
  if lit then
    lightc(1.1, 0.6); rect(x+w*0.28, y+h*0.45, w*0.44, h*0.55)
    halo(x+w/2, y+h/2, w*3.2, seed)
  elseif lod >= 1 then
    col('glass', 2.4, 0.5); lg.polygon('fill', x+2, y+h*0.5, x+w*0.45, y+2, x+w*0.6, y+2, x+2, y+h*0.72)
  end
  if lod >= 1 then
    col('wood', 0.5); rect(x+w/2-1, y, 2, h); rect(x, y+h*0.42, w, 2)
    rim(0.3); rect(x-4, y-4, w+8, 1.2)
  end
  col('trim', 1.12); rect(x-7, y+h+4, w+14, 4)
  lg.setColor(0, 0, 0, 0.25); rect(x-5, y+h+8, w+10, 3)
  if lod < 1 then return end
  if kind == 'shutter' then
    local sw = w*0.46
    local closed = hash(seed, 3) > 0.7
    for s = 0, 1 do
      local sx = s == 0 and x-4-sw or x+w+4
      if closed and s == 0 then sx = x end
      col('wood', 0.95 + hash(seed, s)*0.3); rect(sx, y, sw, h)
      col('wood', 0.6)
      for k = 1, floor(h/6) do rect(sx+1.5, y+k*6-1, sw-3, 1.2) end
    end
  elseif kind == 'grille' then
    col('iron')
    for k = 0, floor(w/6) do rect(x+k*6, y-6, 1.6, h+12) end
    rect(x-2, y+h*0.25, w+4, 1.6); rect(x-2, y+h*0.75, w+4, 1.6)
  elseif kind == 'balcony' then
    col('trim', 0.86); rect(x-15, y+h+3, w+30, 6)
    col('trim', 0.66)
    lg.polygon('fill', x-10, y+h+9, x-2, y+h+9, x-10, y+h+19); lg.polygon('fill', x+w+10, y+h+9, x+w+2, y+h+9, x+w+10, y+h+19)
    if hash(seed, 8) > 0.72 then -- colcha tendida en la baranda
      local cn = 'cloth'..(1+floor(hash(seed, 9)*4))
      col(cn, 0.85); rect(x+2, y+h-24, w*0.7, 34)
      col(cn, 0.6); rect(x+2+w*0.3, y+h-24, 1.5, 34); rect(x+2, y+h+6, w*0.7, 2)
    end
    col('iron')
    rect(x-14, y+h-25, w+28, 2); rect(x-14, y+h-4, w+28, 1.5)
    for k = 0, floor((w+28)/5.5) do rect(x-14+k*5.5, y+h-25, 1.3, 28) end
    for k = 0, 1 do
      if hash(seed, 12+k) > 0.45 then
        local px = k == 0 and x-9 or x+w+3
        col('clay', 0.9); lg.polygon('fill', px, y+h-6, px+8, y+h-6, px+6.5, y+h+3, px+1.5, y+h+3)
        col('leaf', 1.1); lg.circle('fill', px+4, y+h-10, 5.5); lg.circle('fill', px+1, y+h-14, 4); lg.circle('fill', px+7, y+h-14, 4)
        col('cloth1', 1.5); lg.circle('fill', px+2, y+h-15, 1.5); lg.circle('fill', px+6.5, y+h-12, 1.5)
      end
    end
  end
end

-- soportales: fila de arcos de medio punto sobre pilares
function K.arcade(x, y, w, h, n, seed)
  if not seen(x, y, w, h) then return end
  local bay = w/n
  local aw = bay*0.68
  for k = 0, n-1 do
    local ax = x + k*bay + (bay-aw)/2
    local lit = hash(seed, k) > 0.6
    if K.sprite('bay', x+(k+0.5)*bay, y+h, bay*1.02, h+4, 0.5, 1, 0.92) then
      if lit then halo(ax+aw/2, y+h*0.5, aw*1.6, seed+k) end
    else
    col('void', lit and 2.2 or 1); rect(ax, y+aw/2, aw, h-aw/2); lg.arc('fill', 'pie', ax+aw/2, y+aw/2, aw/2, pi, 2*pi, 14)
    if lit then lightc(0.5, 0.55); rect(ax+aw*0.2, y+aw/2+h*0.2, aw*0.6, h); halo(ax+aw/2, y+h*0.6, aw*1.6, seed+k) end
    if K.lod >= 1 then
      col('trim', 0.95); lg.setLineWidth(3); lg.arc('line', 'open', ax+aw/2, y+aw/2, aw/2+1.5, pi, 2*pi, 14)
      col('trim', 1.1); lg.polygon('fill', ax+aw/2-4, y-3, ax+aw/2+4, y-3, ax+aw/2+3, y+7, ax+aw/2-3, y+7) -- clave
    end
    col('trim', 0.9); rect(ax-6, y+aw/2-4, 6, 5); rect(ax+aw, y+aw/2-4, 6, 5)                             -- impostas
    end
  end
end

---------------------------------------------------------------- remates
-- chapitel de pizarra: faldón, buhardillas, linterna, aguja, bola y veleta
function K.spire(cx, y, w, h, seed)
  local hw = w/2+6
  if K.sprite('spire', cx, y+1, hw*2+10, h+38, 0.505, 1, 0.95) then return end
  col('trim', 0.8); rect(cx-hw-2, y-8, hw*2+4, 9)
  local y1, y2 = y-8-h*0.42, y-8-h*0.56
  col('slate'); lg.polygon('fill', cx-hw, y-8, cx+hw, y-8, cx+hw*0.34, y1, cx-hw*0.34, y1)
  col('slate', 1.7, 0.6); lg.polygon('fill', cx+hw, y-8, cx+hw*0.34, y1, cx+hw*0.1, y1, cx+hw*0.55, y-8)
  if K.lod >= 1 then
    col('slate', 0.72)
    for k = 1, 4 do local yy = y-8-(h*0.42)*k/5; local ww = hw*(1-0.66*k/5); rect(cx-ww, yy, ww*2, 1.2) end
    col('slate', 0.8); lg.polygon('fill', cx-7, y-10, cx+7, y-10, cx, y-30)     -- buhardilla
    col('glass'); rect(cx-3, y-21, 6, 9)
  end
  col('trim', 0.75); rect(cx-hw*0.3, y2, hw*0.6, y1-y2)                          -- linterna
  col('void'); rect(cx-hw*0.12, y2+3, hw*0.24, y1-y2-5)
  col('slate'); lg.polygon('fill', cx-hw*0.4, y2, cx+hw*0.4, y2, cx, y-8-h)
  col('slate', 1.7, 0.6); lg.polygon('fill', cx+hw*0.4, y2, cx, y-8-h, cx+hw*0.12, y2)
  local ty = y-8-h
  col('bronze'); lg.circle('fill', cx, ty-3, 3.5)
  col('iron'); rect(cx-1, ty-28, 2, 24); rect(cx-7, ty-21, 14, 2)
  if hash(seed or cx, 4) > 0.5 then lg.polygon('fill', cx+1, ty-28, cx+13, ty-25, cx+1, ty-22) end -- veleta
end

function K.dome(cx, y, r, seed)
  if K.sprite('dome', cx, y+1, r*2+14, nil, 0.5, 1, 0.95) then return end
  col('trim', 0.85); rect(cx-r, y-r*0.5, r*2, r*0.5)
  if K.lod >= 1 then
    col('void')
    for k = -1, 1 do rect(cx+k*r*0.55-r*0.09, y-r*0.42, r*0.18, r*0.3) end
  end
  col('trim'); rect(cx-r-4, y-r*0.5-5, r*2+8, 6)
  col('slate'); lg.arc('fill', 'pie', cx, y-r*0.5-5, r, pi, 2*pi, 24)
  col('slate', 1.7, 0.5); lg.arc('fill', 'pie', cx, y-r*0.5-5, r, pi*1.72, 2*pi, 10)
  if K.lod >= 1 then
    col('slate', 0.7); lg.setLineWidth(1.5)
    for k = -2, 2 do lg.line(cx+k*r*0.36, y-r*0.5-5, cx+k*r*0.12, y-r*1.45) end
  end
  local ty = y-r*1.5-5
  col('trim', 0.8); rect(cx-r*0.16, ty-r*0.26, r*0.32, r*0.3)
  col('slate'); lg.polygon('fill', cx-r*0.22, ty-r*0.26, cx+r*0.22, ty-r*0.26, cx, ty-r*0.6)
  col('iron'); rect(cx-1, ty-r*0.6-16, 2, 18); rect(cx-5, ty-r*0.6-11, 10, 2)
end

-- espadaña con campanas
function K.espadana(cx, y, w, seed)
  if K.sprite('gable', cx, y+2, w*1.12, nil, 0.5, 1, 0.92) then return end
  local h = w*0.9
  col('stone', 0.95); rect(cx-w/2, y-h, w, h)
  col('trim'); rect(cx-w/2-4, y-h-5, w+8, 6)
  lg.polygon('fill', cx-w/2-4, y-h-5, cx+w/2+4, y-h-5, cx, y-h-w*0.32)
  for k = -1, 1, 2 do
    local ax = cx + k*w*0.23
    col('void'); rect(ax-w*0.13, y-h*0.62, w*0.26, h*0.5); lg.arc('fill', 'pie', ax, y-h*0.62, w*0.13, pi, 2*pi, 10)
    col('bronze', 0.8); lg.arc('fill', 'pie', ax, y-h*0.42, w*0.09, pi, 2*pi, 8); rect(ax-w*0.1, y-h*0.43, w*0.2, 2.5)
  end
  col('iron'); rect(cx-1, y-h-w*0.32-18, 2, 20); rect(cx-6, y-h-w*0.32-12, 12, 2)
end

function K.chimney(x, y, w, h, seed)
  -- la cornisa de la chimenea (donde se pisa) queda a la altura de siempre y el tubo sobresale
  if K.sprite('chimney', x+w/2, y, w+14, (h+5)*238/192, 0.5, 1, 0.9) then
    if K.smokes and hash(seed or x, 7) > 0.4 then K.smokes[#K.smokes+1] = {x=x+w/2, y=y-h-16, k=hash(x, y)} end
    return
  end
  col('brick', 0.8); rect(x, y-h, w, h)
  if K.lod >= 1 then
    col('brick', 0.58)
    for r = 1, floor(h/11) do rect(x, y-h+r*11, w, 1) end
  end
  col('brick', 0.5); rect(x-4, y-h-5, w+8, 7)
  col('clay', 0.7); rect(x+w/2-4, y-h-13, 8, 9)
  rim(0.45); rect(x+w-2.5, y-h, 2.5, h); rect(x-4, y-h-5, w+8, 1.5)
  if K.smokes and hash(seed or x, 7) > 0.4 then K.smokes[#K.smokes+1] = {x=x+w/2, y=y-h-14, k=hash(x, y)} end
end

-- buhardilla madrileña sobre el tejado
function K.dormer(x, y, seed)
  if K.sprite('dormer', x+15, y, 68, nil, 0.5, 1, 0.92) then
    if hash(seed, 2) > 0.7 then
      lg.setBlendMode('add'); lightc(0.7); rect(x+10, y-24, 11, 15); lg.setBlendMode('alpha'); halo(x+15, y-17, 44, seed)
    end
    return
  end
  col('plaster2', 0.85); rect(x, y-34, 30, 34)
  K.window(x+7, y-26, 16, 20, 'plain', hash(seed, 2) > 0.7, seed)
  col('slate'); lg.polygon('fill', x-5, y-33, x+35, y-33, x+15, y-58)
  col('slate', 1.7, 0.6); lg.polygon('fill', x+35, y-33, x+15, y-58, x+22, y-33)
  col('bronze'); lg.circle('fill', x+15, y-59, 2)
end

---------------------------------------------------------------- vegetación
function K.tree(x, base, kind, s, seed)
  if kind == 'cypress' and K.sprite('cypress', x, base, nil, 215*s, 0.5, 0.99, 0.95) then return end
  if kind == 'pine' and K.sprite('umbrella', x, base, nil, 205*s, 0.5, 0.99, 0.95) then return end
  if kind == 'cypress' then
    local h = 210*s
    col('bark'); rect(x-3*s, base-22*s, 6*s, 22*s)
    for k = 0, 6 do
      local u = k/6
      col('leaf', 0.62 + hash(seed, k)*0.2)
      lg.ellipse('fill', x + sin(k*2.1+seed)*3*s, base-20*s-u*(h-40*s), (22-17*u)*s, 34*s)
    end
    col('leaf', 1.25, 0.5)
    for k = 1, 5 do lg.ellipse('fill', x+(9-k)*s, base-30*s-k*30*s, 5*s, 14*s) end
  elseif kind == 'pine' then
    local h = 190*s
    col('bark'); lg.setLineWidth(8*s)
    lg.line(x, base, x+6*s, base-h*0.5, x-4*s, base-h*0.86)
    lg.setLineWidth(4*s); lg.line(x+4*s, base-h*0.6, x+40*s, base-h*0.86); lg.line(x, base-h*0.7, x-38*s, base-h*0.88)
    for k = 0, 6 do
      col('leaf', 0.7 + hash(seed, k)*0.25)
      lg.ellipse('fill', x + (k-3)*22*s, base-h - abs(k-3)*-6*s + hash(seed, k, 2)*10*s, 34*s, 17*s)
    end
    col('leaf', 1.3, 0.5)
    for k = 1, 5 do lg.ellipse('fill', x+(k-2.5)*22*s, base-h-8*s, 16*s, 6*s) end
  else
    -- árbol de copa ancha; kind 'red' lo viste de otoño
    local leaf = kind == 'red' and 'leafRed' or 'leaf'
    local h = 150*s
    col('bark'); lg.setLineWidth(10*s)
    lg.line(x, base, x-4*s, base-h*0.45, x+6*s, base-h*0.7)
    lg.setLineWidth(5*s); lg.line(x-3*s, base-h*0.4, x-44*s, base-h*0.8); lg.line(x, base-h*0.5, x+46*s, base-h*0.85)
    for k = 0, 13 do
      local a = hash(seed, k)*6.28
      local d = hash(seed, k, 2)
      col(leaf, 0.6 + hash(seed, k, 3)*0.45)
      lg.circle('fill', x + cos(a)*d*62*s, base-h - 10*s + sin(a)*d*34*s, (20+hash(seed, k, 4)*16)*s)
    end
    col(leaf, 1.45, 0.55)
    for k = 0, 6 do
      local a = -0.2 - hash(seed, k, 5)*1.3
      lg.circle('fill', x + cos(a)*52*s, base-h-12*s + sin(a)*30*s, (7+hash(seed, k, 6)*7)*s)
    end
  end
end

-- hiedra colgando de una cornisa: tallos con hojas de varios verdes y algún brote claro
function K.ivy(x, y, w, len, seed)
  if not seen(x-10, y-10, w+20, len+30) then return end
  for k = 0, floor(w/10) do
    local l = len*(0.25 + hash(seed, k)*0.75)*(0.5+0.5*sin(k/(w/10)*pi))
    local sx = x + k*10 + (hash(seed, k, 9)-0.5)*5
    local sway = sin(K.t*1.3 + k)*1.6
    local n = floor(l/6.5)
    if K.lod >= 1 and n > 1 then
      col('leaf', 0.45); lg.setLineWidth(1)
      local pts = {}
      for j = 0, n do local u = j*6.5; pts[#pts+1] = sx + sin(u*0.11+k)*4 + sway*u/len; pts[#pts+1] = y+u end
      lg.line(pts)
    end
    for j = 0, n do
      local u = j*6.5
      local lx, ly = sx + sin(u*0.11+k)*4 + sway*u/len, y+u
      local hv = hash(seed, k, j)
      local a = 0.6 + hv*2.0 + ((j % 2 == 0) and 0 or 1.6)
      local s = 3.6 + hash(k, j, 3)*3.2
      lx = lx + cos(a)*2.5
      if hv > 0.9 then col({0.42, 0.5, 0.22}, 1.1) else col('leaf', 0.62 + hv*0.75) end
      lg.polygon('fill', lx+cos(a)*s, ly+sin(a)*s, lx+cos(a+1.9)*s*0.62, ly+sin(a+1.9)*s*0.62,
                         lx-cos(a)*s*0.45, ly-sin(a)*s*0.45, lx+cos(a-1.9)*s*0.62, ly+sin(a-1.9)*s*0.62)
    end
  end
end

---------------------------------------------------------------- atrezo
-- hachón de pared con llama
function K.torch(x, y, seed)
  if not seen(x-200, y-200, 400, 400) then return end
  local t = K.t
  if not K.sprite('torch', x-3, y-8, nil, 42, 0, 0.05, 1.1) then
  col('iron', 1.3); rect(x-2.5, y-2, 5, 26); rect(x-4, y+2, 8, 2.5); rect(x-4, y+18, 8, 2.5)       -- placa de pared
  lg.setLineWidth(2.6); lg.line(x, y+18, x+6, y+13, x+10, y+6)
  lg.setLineWidth(1.4); lg.arc('line', 'open', x+4.5, y+17.5, 4, 0.4, pi*1.5, 8)
  lg.polygon('fill', x+2, y-2, x+18, y-2, x+15, y+7, x+5, y+7)                                     -- cazoleta
  lg.setLineWidth(1.2)
  for k = 0, 3 do lg.line(x+2.5+k*5, y-2, x+3.5+k*4.3, y-9) end                                    -- cestillo
  rect(x+2, y-10, 16, 1.4)
  col('bronze', 0.7); rect(x+1, y-4, 18, 2.5)
  end
  local fx, fy = x+(K.box and 17.5 or 10), y-4
  if K.lights ~= nil then
    lightc(1.1); lg.polygon('fill', fx-5, fy, fx+5, fy, fx, fy-16)
    halo(fx, fy-8, 60, seed)
    return
  end
  local fl = 0.82 + 0.12*sin(t*13+x) + 0.06*sin(t*31+y)
  lg.setBlendMode('add')
  lg.setColor(1, 0.5, 0.18, 0.55*fl); lg.draw(K.glow, fx-170, fy-180, 0, 340/64)
  lg.setColor(1, 0.6, 0.25, 0.6*fl); lg.draw(K.glow, fx-55, fy-62, 0, 110/64)
  lg.setBlendMode('alpha')
  for i = 0, 2 do
    local w = (7-i*2)*fl
    local h = (22-i*6)*(0.85+0.25*sin(t*(11+i*3)+i+x))
    local sw = sin(t*9+i*2+x)*2.5
    lg.setColor(1, 0.45+i*0.22, 0.12+i*0.2, 0.95)
    lg.polygon('fill', fx-w, fy, fx-w*0.5, fy-h*0.45, fx+sw, fy-h, fx+w*0.6, fy-h*0.4, fx+w, fy)
  end
  for i = 0, 3 do -- pavesas
    local ph = (t*0.9 + i*0.27 + hash(x, i)) % 1
    lg.setColor(1, 0.6, 0.2, 1-ph)
    lg.circle('fill', fx + sin(ph*7+i)*8, fy-14-ph*60, 1.3)
  end
end

-- repostero colgado: tela con ondas, emblema propio y fleco
function K.banner(x, y, w, h, cloth, seed)
  if not seen(x-10, y-10, w+20, h+30) then return end
  local t = K.t
  local name = ({cloth3='bannerB', cloth4='bannerG'})[cloth] or 'banner'
  local b = K.box and K.box[name]
  if b then
    -- la tela se dibuja en tiras que ondean; la barra, quieta
    if not K.bq then K.bq = lg.newQuad(0, 0, 1, 1, K.obj:getDimensions()) end
    local cw = w/0.66                                     -- la barra sobresale de la tela
    local n, H = 16, h*1.3
    for k = 0, n-1 do
      local u = k/n
      local dx = sin(t*1.6 + u*5.4 + (seed or 0))*3.4*max(0, u-0.08)
      K.bq:setViewport(b[1], b[2]+b[4]*u, b[3], b[4]/n+0.6)
      col({1, 1, 1}, 0.9 + 0.12*sin(u*7.8 + t*1.6 + (seed or 0))*min(1, u*4))
      lg.draw(K.obj, K.bq, x+w/2-cw/2+dx, y-5+H*u, 0, cw/b[3], H/b[4])
    end
    return
  end
  col('wood', 0.7); rect(x-5, y-3, w+10, 4)
  col('bronze'); lg.circle('fill', x-5, y-1, 3); lg.circle('fill', x+w+5, y-1, 3)
  local n = 6
  local function ox(k) return sin(t*1.6 + k*0.9 + (seed or 0))*3.2*k/n end
  for k = 0, n-1 do
    local y0, y1 = y + h*k/n, y + h*(k+1)/n
    col(cloth, 0.8 + 0.25*sin(k*1.3 + t*1.6 + (seed or 0)))
    lg.polygon('fill', x+ox(k), y0, x+w+ox(k), y0, x+w+ox(k+1), y1, x+ox(k+1), y1)
  end
  local bx = ox(n)
  col(cloth, 0.9); lg.polygon('fill', x+bx, y+h, x+w+bx, y+h, x+w/2+bx, y+h+w*0.35)
  col('cloth4', 1.1)
  local mx, my = x+w/2+ox(n/2), y+h*0.48
  lg.polygon('fill', mx, my-w*0.3, mx+w*0.22, my, mx, my+w*0.3, mx-w*0.22, my)
  rect(x+ox(1)+2, y+h*0.14, w-4, 2); rect(x+ox(n-1)+2, y+h*0.86, w-4, 2)
  col(cloth, 0.75); lg.circle('fill', mx, my, w*0.09)
end

-- cuerda de tender entre dos puntos, con ropa al aire
function K.clothesline(x1, y1, x2, y2, seed)
  if not seen(min(x1, x2), min(y1, y2)-10, abs(x2-x1), abs(y2-y1)+90) then return end
  local t = K.t
  local sag = abs(x2-x1)*0.09
  local function pt(u) return x1+(x2-x1)*u, y1+(y2-y1)*u + sag*4*u*(1-u) end
  col('iron'); lg.setLineWidth(1.3)
  local pts = {}
  for k = 0, 12 do local px, py = pt(k/12); pts[#pts+1] = px; pts[#pts+1] = py end
  lg.line(pts)
  local n = max(2, floor(abs(x2-x1)/46))
  for k = 1, n do
    local u = (k-0.5)/n
    if hash(seed, k) > 0.25 then
      local px, py = pt(u)
      local sw = sin(t*1.8 + k*1.7 + seed)*3
      local cn = 'cloth'..(1+floor(hash(seed, k, 2)*4))
      local w, h = 16+hash(seed, k, 3)*12, 22+hash(seed, k, 4)*20
      col(cn, 0.8)
      lg.polygon('fill', px-w/2, py, px+w/2, py, px+w/2+sw, py+h, px-w/2+sw, py+h)
      if hash(seed, k, 5) > 0.5 then -- camisa: mangas
        lg.polygon('fill', px-w/2, py, px-w/2-7, py+3, px-w/2-6+sw*0.5, py+16, px-w/2, py+12)
        lg.polygon('fill', px+w/2, py, px+w/2+7, py+3, px+w/2+6+sw*0.5, py+16, px+w/2, py+12)
      end
      col(cn, 0.58); rect(px-1+sw*0.5, py+3, 1.5, h-5)
    end
  end
end

-- cántaros de barro
function K.pots(x, base, seed)
  if not seen(x-10, base-50, 90, 60) then return end
  if K.sprite('pots', x+22, base+1, 52, nil, 0.5, 1, 0.9) then return end
  for k = 0, 2 do
    if k == 0 or hash(seed, k) > 0.35 then
      local s = 0.7 + hash(seed, k, 2)*0.5
      local px = x + k*24
      col('clay', 0.75 + hash(seed, k, 3)*0.3)
      lg.ellipse('fill', px, base-13*s, 10*s, 13*s)
      rect(px-4*s, base-31*s, 8*s, 8*s); lg.ellipse('fill', px, base-31*s, 6*s, 2.5*s)
      col('clay', 0.5); lg.ellipse('fill', px, base-31*s, 4*s, 1.5*s)
      col('cloth3', 0.9); rect(px-9.4*s, base-17*s, 18.8*s, 2.2*s)
      rim(0.4); lg.ellipse('fill', px+5*s, base-16*s, 2*s, 7*s)
    end
  end
end

function K.barrel(x, base, seed)
  if not seen(x-20, base-50, 40, 60) then return end
  if K.sprite('barrel', x, base+1, 34, nil, 0.5, 1, 0.9) then return end
  col('wood', 0.95); lg.rectangle('fill', x-13, base-36, 26, 36, 5, 5)
  col('wood', 0.65); for k = -1, 1 do rect(x+k*8, base-35, 1.2, 34) end
  col('iron', 2.2); rect(x-13.5, base-30, 27, 3); rect(x-13.5, base-10, 27, 3)
  rim(0.4); rect(x+10.5, base-33, 2, 30)
end

-- nido de cigüeña
function K.stork(x, y, seed)
  if K.box then
    col('wood', 0.8); lg.ellipse('fill', x, y-3, 16, 5)
    K.sprite('stork', x, y-3, nil, 34, 0.5, 1); return
  end
  col('wood', 0.8); lg.ellipse('fill', x, y-3, 16, 5)
  lg.setColor(0.9, 0.9, 0.88, 1-K.depth*0.6); lg.ellipse('fill', x, y-13, 5, 8)
  lg.setLineWidth(1.6); lg.line(x+2, y-19, x+4, y-27)
  lg.circle('fill', x+4.5, y-28, 2.4)
  lg.setColor(0.85, 0.3, 0.15, 1-K.depth*0.6); lg.line(x+6, y-28, x+13, y-26)
  col('iron'); lg.ellipse('fill', x-2, y-10, 3.5, 5)
end

---------------------------------------------------------------- edificios completos
-- Todos reciben (x, base, w, h, seed): esquina inferior izquierda y tamaño. Sirven de fondo o de decorado.
local KINDS = {{'balcony', 'shutter', 'plain'}, {'shutter', 'plain', 'grille'}, {'plain', 'arched', 'shutter'}}

function K.facade(x, top, w, hgt, style, seed, opts)
  opts = opts or {}
  K.wall(x, top, w, hgt, style, seed)
  if K.lod >= 1 and style ~= 'stone' and w > 150 then K.quoins(x, top, min(hgt, K.view.y1-top), false); K.quoins(x+w, top, min(hgt, K.view.y1-top), true) end
  local nb = max(1, floor((w-30)/118))
  local gap = w/nb
  local nf = min(opts.floors or 9, floor((hgt-30)/150))
  for f = 0, nf-1 do
    local wy = top + 60 + f*150
    if wy > K.view.y1 then break end
    if f > 0 and K.lod >= 1 then K.course(x, wy-38, w) end
    local set = KINDS[(seed + f) % 3 + 1]
    for b = 0, nb-1 do
      local hv = hash(seed, f, b)
      if hv > 0.13 then
        local kind = set[1 + floor(hash(seed+3, f, b)*#set)]
        if f == 0 and opts.first then kind = opts.first end
        K.window(x + gap*(b+0.5) - 14, wy, 28, kind == 'arched' and 40 or 46, kind, hv > (opts.lit or 0.74), seed*7 + f*31 + b)
      end
    end
  end
end

function K.house(x, base, w, h, seed, style)
  local top = base - h
  style = style or ({'plaster1', 'plaster2', 'plaster3', 'brick'})[1 + floor(hash(seed, 1)*4)]
  local pitch = hash(seed, 2) > 0.45 and (26 + hash(seed, 3)*34) or 0
  K.facade(x, top+12, w, h+700, style, seed)
  if pitch > 0 then
    if K.slope('tiles', x-9, x+w+9, top+2, x+16, x+w-16, top-pitch, pitch > 44 and 2 or 1, 0.8) then
    else
    col('tile', 0.72); lg.polygon('fill', x-9, top, x+w+9, top, x+w-16, top-pitch, x+16, top-pitch)
    if K.lod >= 1 then
      col('tile', 0.55)
      for k = 1, floor(pitch/9) do local u = k*9/pitch; rect(x-9+25*u, top-k*9, w+18-50*u, 1.2) end
    end
    end
    rim(0.6); rect(x+16, top-pitch, w-32, 2)
  end
  K.roof(x, top, w, seed)
  local ry = top - pitch
  if hash(seed, 4) > 0.5 and w > 120 then K.dormer(x + w*0.2 + hash(seed, 5)*w*0.3, ry + pitch*0.5, seed) end
  if hash(seed, 6) > 0.3 then K.chimney(x + w*(0.62 + hash(seed, 7)*0.22), ry + pitch*0.3, 22, 34 + hash(seed, 8)*26, seed) end
end

function K.tower(x, base, w, h, seed, style)
  local top = base - h
  style = style or (hash(seed, 1) > 0.5 and 'stone' or 'brick')
  K.wall(x, top, w, h+700, style, seed)
  if K.lod >= 1 then K.quoins(x, top, h, false); K.quoins(x+w, top, h, true) end
  for k = 1, floor(h/170) do
    col('void'); rect(x+w/2-3, top+110+k*150, 6, 26)
  end
  -- cuerpo de campanas
  local bell = K.sprite('belfry', x+w/2, top+100, w+16, 104, 0.5, 1, 0.92)
  if not bell then K.course(x-3, top+96, w+6) end
  local n = w > 84 and 2 or 1
  for k = 1, bell and 0 or n do
    local ax = x + w*k/(n+1)
    local aw = w*(n == 2 and 0.2 or 0.34)
    col('void'); rect(ax-aw/2, top+42, aw, 46); lg.arc('fill', 'pie', ax, top+42, aw/2, pi, 2*pi, 10)
    col('bronze', 0.8); lg.arc('fill', 'pie', ax, top+68, aw*0.36, pi, 2*pi, 8); rect(ax-aw*0.4, top+67, aw*0.8, 2.5)
    col('trim'); lg.setLineWidth(2.5); lg.arc('line', 'open', ax, top+42, aw/2+1.5, pi, 2*pi, 10)
  end
  rim(0.3); rect(x+w-3, top, 3, h)
  if not bell then K.cornice(x, top-2, w) end
  K.spire(x+w/2, top, w, w*(1.9 + hash(seed, 2)*0.7), seed)
  if hash(seed, 9) > 0.72 then K.stork(x+w/2+w*0.42, top-10, seed) end
end

function K.church(x, base, w, h, seed)
  local top = base - h
  K.wall(x, top, w, h+700, 'stone', seed)
  if K.lod >= 1 then K.quoins(x, top, h, false); K.quoins(x+w, top, h, true) end
  local cx = x + w/2
  K.window(cx-26, top+min(h*0.2, 70), 52, 52, 'oculus', true, seed)
  K.window(x+w*0.18-11, top+min(h*0.32, 100), 22, 58, 'arched', hash(seed, 3) > 0.5, seed+1)
  K.window(x+w*0.82-11, top+min(h*0.32, 100), 22, 58, 'arched', hash(seed, 4) > 0.5, seed+2)
  -- portada
  local py = top + h*0.55
  local ph = min(h*0.45+52, 150)
  if not K.sprite('portal', cx, base, ph*0.92, ph, 0.5, 1, 0.92) then
  col('trim'); rect(cx-44, py-8, 88, h); lg.arc('fill', 'pie', cx, py-8, 44, pi, 2*pi, 16)
  col('wood', 0.7); rect(cx-32, py, 64, h); lg.arc('fill', 'pie', cx, py, 32, pi, 2*pi, 16)
  col('wood', 0.45); rect(cx-1, py-30, 2, h)
  end
  K.cornice(x, top-2, w)
  col('trim', 0.92); lg.polygon('fill', x-8, top-2, x+w+8, top-2, cx, top-2-w*0.2)
  col('void'); lg.circle('fill', cx, top-2-w*0.07, w*0.035)
  K.espadana(cx, top-w*0.12, w*0.3, seed)
  if hash(seed, 6) > 0.4 then K.tower(x + (hash(seed, 7) > 0.5 and -54 or w-6), base, 60, h*1.35, seed+11, 'stone') end
end

function K.domed(x, base, w, h, seed)
  local top = base - h
  K.wall(x, top, w, h+700, hash(seed, 1) > 0.5 and 'stone' or 'brick', seed)
  K.window(x+w*0.3-11, top+50, 22, 50, 'arched', hash(seed, 3) > 0.4, seed)
  K.window(x+w*0.7-11, top+50, 22, 50, 'arched', hash(seed, 4) > 0.4, seed+1)
  K.cornice(x, top-2, w)
  K.dome(x+w/2, top-2, w*0.34, seed)
end

-- caserón con soportales, balcones corridos, cubierta de pizarra y torres en las esquinas
function K.palace(x, base, w, h, seed)
  local top = base - h
  local tw = 74
  K.facade(x+tw-4, top+12, w-tw*2+8, h+700, 'brick', seed, {first='balcony', lit=0.6})
  local ph = 46
  local painted = K.slope('slates', x+tw-10, x+w-tw+10, top+12, x+tw+4, x+w-tw-4, top-ph, 2, 0.9)
  if not painted then col('slate'); lg.polygon('fill', x+tw-10, top+12, x+w-tw+10, top+12, x+w-tw-4, top-ph, x+tw+4, top-ph) end
  col('slate', 0.72)
  if K.lod >= 1 and not painted then for k = 1, 4 do rect(x+tw, top+12-k*11, w-tw*2, 1.2) end end
  rim(0.5); rect(x+tw+4, top-ph, w-tw*2-8, 2)
  local nd = max(1, floor((w-tw*2)/120))
  for k = 1, nd do K.dormer(x+tw + (w-tw*2)*k/(nd+1) - 15, top+6, seed+k) end
  K.cornice(x+tw, top+10, w-tw*2)
  K.arcade(x+tw, base-130, w-tw*2, 130, max(2, floor((w-tw*2)/70)), seed)
  K.tower(x, base, tw, h+70, seed+5, 'brick')
  K.tower(x+w-tw, base, tw, h+70, seed+6, 'brick')
end

function K.trees(x, base, w, h, seed)
  local n = max(2, floor(w/55))
  for k = 1, n do
    local hv = hash(seed, k)
    local kind = hv < 0.45 and 'cypress' or (hv < 0.7 and 'pine' or (hv < 0.86 and 'oak' or 'red'))
    K.tree(x + w*(k-0.5)/n + (hash(seed, k, 2)-0.5)*20, base+10, kind, 0.9 + hash(seed, k, 3)*0.7, seed+k)
  end
end

---------------------------------------------------------------- sólidos del plano de juego
K.solid = {}

local function shade(x, y, w, hgt)
  lg.setColor(0.02, 0.01, 0.05, 0.72); lg.draw(K.gradUp, x, y, 0, w, 520/64)
  rect(x, y+520, w, max(0, hgt-520))
  rim(0.2); rect(x+w-3, y, 3, hgt)
  lg.setColor(0, 0, 0, 0.3); rect(x, y, 5, hgt)
end
K.shadeDown = shade

function K.solid.roof(s, i)
  local hgt = min(s.h, 1300)
  local style = s.wall or ({'plaster1', 'brick', 'plaster2', 'plaster3'})[(i % 4)+1]
  K.facade(s.x, s.y+14, s.w, hgt, style, s.seed or i*13)
  shade(s.x, s.y+14, s.w, hgt)
  K.roof(s.x, s.y, s.w, i)
  if s.ivy ~= false then
    if hash(i, 41) > 0.35 then K.ivy(s.x-8, s.y+10, 56+hash(i, 42)*50, 90+hash(i, 43)*90, i) end
    if hash(i, 44) > 0.45 then K.ivy(s.x+s.w-70, s.y+10, 78, 70+hash(i, 45)*110, i+50) end
  end
end

function K.solid.chimney(s, i)
  K.smoke(s.x+s.w/2, s.y-16, K.t, 0, 1.2)
  K.chimney(s.x, s.y+s.h, s.w, s.h-5, -1)
end

function K.solid.balcony(s, i)
  col('iron'); rect(s.x+2, s.y-34, s.w-4, 2)
  for k = 0, 8 do rect(s.x+2 + k*(s.w-5)/8, s.y-34, 1.6, 34) end
  if not K.strip('plank', s.x, s.y, s.w, min(s.h, 18), 1, 0) then
  col('wood', 1.1); rect(s.x, s.y, s.w, s.h)
  col('wood', 0.7)
  for k = 1, 4 do rect(s.x + k*s.w/5, s.y, 1.2, s.h) end
  end
  col('wood', 0.7)
  lg.polygon('fill', s.x+14, s.y+s.h, s.x+34, s.y+s.h, s.x+14, s.y+s.h+30)
  lg.polygon('fill', s.x+s.w-14, s.y+s.h, s.x+s.w-34, s.y+s.h, s.x+s.w-14, s.y+s.h+30)
  rim(0.65); rect(s.x, s.y, s.w, 2)
end

function K.solid.tower(s, i)
  local hgt = min(s.h, 1700)
  K.wall(s.x, s.y, s.w, hgt, s.wall or 'stone', i*7)
  shade(s.x, s.y, s.w, hgt)
  if s.kind == 'arch' then
    local cx = s.x+s.w/2
    if not K.sprite('belfry', cx, s.y+150, s.w+18, 152, 0.5, 1, 0.95) then
    col('void'); rect(cx-16, s.y+70, 32, 60); lg.arc('fill', 'pie', cx, s.y+70, 16, pi, 2*pi, 12)
    col('trim'); lg.setLineWidth(3); lg.arc('line', 'open', cx, s.y+70, 17.5, pi, 2*pi, 12)
    col('bronze', 0.8); lg.arc('fill', 'pie', cx, s.y+104, 11, pi, 2*pi, 10); rect(cx-12, s.y+103, 24, 3); rect(cx-1.5, s.y+56, 3, 38)
    K.course(s.x-3, s.y+150, s.w+6)
    end
    K.cornice(s.x, s.y+s.h-12, s.w)
  end
  K.cornice(s.x, s.y-10, s.w)
  if s.kind == 'arch' or s.spire then K.spire(s.x+s.w/2, s.y-2, s.w, s.w*1.6, i) end
end
K.solid.arch = K.solid.tower
function K.solid.none() end      -- lo pinta el guion del capítulo

-- tabla de madera sobre ménsulas
function K.solid.plank(s, i)
  -- ménsulas: jabalcón en diagonal bajo cada extremo y la viga que asoma
  for _, d in ipairs{{s.x+6, 1}, {s.x+s.w-6, -1}} do
    local x, sg = d[1], d[2]
    col('wood', 0.45); lg.setLineWidth(7); lg.line(x, s.y+s.h+30, x+sg*30, s.y+s.h+2)
    col('wood', 0.8); lg.setLineWidth(4); lg.line(x, s.y+s.h+30, x+sg*30, s.y+s.h+2)
    col('wood', 0.5); rect(x-4, s.y+s.h, 8, 34)
    col('iron', 1.4); lg.circle('fill', x, s.y+s.h+29, 2.2)
  end
  col('wood', 0.5); rect(s.x-5, s.y+s.h-2, s.w+10, 6)
  if K.strip('plank', s.x, s.y, s.w, s.h, 1.05, s.x % 90) then
    col('iron', 1.6); for q = 0, floor(s.w/46) do lg.circle('fill', s.x+8+q*46, s.y+5, 1.5) end
    rim(0.5); rect(s.x, s.y, s.w, 1.6); return
  end
  col('wood', 1.25); rect(s.x, s.y, s.w, s.h)
  col('wood', 0.75)
  for k = 1, floor(s.w/38) do rect(s.x+k*38, s.y, 1.2, s.h) end
  rect(s.x, s.y+s.h-3, s.w, 3)
  rim(0.6); rect(s.x, s.y, s.w, 2)
end

-- soga de cáñamo trenzada, de (x, y0) hacia arriba hasta y1; solo se dibuja lo que cae en pantalla
local function hemp(x, y0, y1, sway)
  local top = max(y1, (K.view and K.view.y0 or y1) - 20)
  if top >= y0 then return end
  local function sx(y) return x + (sway or 0)*((y0-y)/400) end
  if K.box and K.box.rope then
    -- tramos fijos contados desde abajo, para que el trenzado no resbale al moverse la cámara
    local y = y0
    while y > top do
      local ya = max(y-66, y1)
      if ya < (K.view and K.view.y1 or ya+1) + 20 then K.ropeLine(sx(ya), ya, sx(y), y, 8.5, 1.3) end
      y = y - 66
    end
    return
  end
  col('wood', 0.32); lg.setLineWidth(5.5); lg.line(sx(y0), y0, sx(top), top)
  lg.setColor(0.74, 0.62, 0.4, 1-K.depth*0.5); lg.setLineWidth(3.2); lg.line(sx(y0), y0, sx(top), top)
  lg.setColor(0.42, 0.32, 0.18, 0.9); lg.setLineWidth(1.2)
  for y = y0 - 4, top, -7 do local xx = sx(y); lg.line(xx-1.8, y+2.4, xx+1.8, y-2.4) end   -- el trenzado
  rim(0.35); lg.setLineWidth(1); lg.line(sx(y0)-1.6, y0, sx(top)-1.6, top)
end
K.hemp = hemp

-- andamio de obra colgado de dos sogas: travesaños atados, tablones encima y, a veces, un cubo colgando
function K.solid.scaffold(s, i)
  local sway = s.move and sin(K.t*1.7 + i)*5 or sin(K.t*0.9 + i)*1.5
  local xa, xb = s.x+13, s.x+s.w-13
  if K.box and K.box.scaffold then
    -- andamio pintado: las sogas bajan hasta las ligaduras de los travesaños
    local w = s.w + 30
    local left = s.x - 15
    hemp(left+w*0.155, s.y+8, s.y-900, sway); hemp(left+w*0.85, s.y+8, s.y-900, -sway*0.7)
    K.sprite('scaffold', s.x+s.w/2, s.y, w, w*0.235, 0.5, 0.36, 1.4)
    if i % 2 == 0 then
      local a = sin(K.t*1.9 + i)*(s.move and 0.16 or 0.05)
      K.sprite('bucket', s.x+s.w*0.5, s.y+s.h+4, nil, 66, 0.5, 0.02, 1.35, a)
    else
      K.sprite('coil', s.x+s.w*0.68, s.y+5, 46, nil, 0.5, 1, 1.35)
    end
    return
  end
  hemp(xa, s.y+s.h+6, s.y-900, sway); hemp(xb, s.y+s.h+6, s.y-900, -sway*0.7)
  -- largueros bajo las tablas, con las cabezas asomando
  col('wood', 0.5); rect(s.x-9, s.y+s.h-2, s.w+18, 8)
  col('wood', 0.85); rect(s.x-9, s.y+s.h-2, s.w+18, 2.5)
  col('wood', 0.38); rect(s.x-9, s.y+s.h+4, s.w+18, 2)
  for _, x in ipairs{xa, xb} do
    -- travesaño visto de testa y la ligadura de la soga
    col('wood', 0.42); lg.circle('fill', x, s.y+s.h+9, 7.5)
    col('wood', 0.95); lg.circle('fill', x, s.y+s.h+9, 5.5)
    col('wood', 0.5); lg.circle('fill', x, s.y+s.h+9, 2.2)
    lg.setColor(0.74, 0.62, 0.4, 1-K.depth*0.5); lg.setLineWidth(2.4)
    lg.line(x-8, s.y+s.h+3, x+8, s.y+s.h+15); lg.line(x+8, s.y+s.h+3, x-8, s.y+s.h+15)
    lg.setColor(0.42, 0.32, 0.18); lg.setLineWidth(1); lg.line(x-8, s.y+s.h+16, x+8, s.y+s.h+16)
  end
  if not K.strip('plank', s.x, s.y, s.w, s.h, 1.05, (i*37) % 90) then
    col('wood', 1.3); rect(s.x, s.y, s.w, s.h)
    col('wood', 0.75); for q = 1, 3 do rect(s.x+q*s.w/4, s.y, 1.2, s.h) end
  end
  -- juntas de las tablas y clavos
  col('wood', 0.45); rect(s.x+s.w*0.36, s.y, 1.5, s.h); rect(s.x+s.w*0.7, s.y, 1.5, s.h)
  col('iron', 1.6); for _, x in ipairs{s.x+6, s.x+s.w*0.36-5, s.x+s.w*0.7+5, s.x+s.w-8} do lg.circle('fill', x, s.y+5, 1.6) end
  rim(0.6); rect(s.x, s.y, s.w, 1.8)
  if i % 2 == 0 then
    -- cubo de albañil colgando de un cabo
    local a = sin(K.t*1.9 + i)*(s.move and 0.16 or 0.05)
    local bx, by = s.x+s.w*0.5, s.y+s.h+6
    lg.push(); lg.translate(bx, by); lg.rotate(a)
    lg.setColor(0.6, 0.5, 0.32, 1-K.depth*0.5); lg.setLineWidth(1.6); lg.line(0, 0, 0, 30); lg.line(0, 30, -9, 40); lg.line(0, 30, 9, 40)
    col('wood', 0.55); lg.polygon('fill', -11, 39, 11, 39, 8, 60, -8, 60)
    col('wood', 1.0); lg.polygon('fill', -9, 41, 9, 41, 6.5, 58, -6.5, 58)
    col('iron', 1.3); rect(-10, 44, 20, 2); rect(-8, 54, 16, 2)
    lg.pop()
  end
end

-- tejas sueltas: tiemblan antes de hundirse
function K.solid.crumble(s, i)
  local ox, oy = 0, 0
  if s.ct then ox = sin(K.t*70)*2.2; oy = (0.5-s.ct)*8 end
  col('wood', 0.55); rect(s.x+6+ox, s.y+10+oy, s.w-12, 7)
  if K.strip('tiles', s.x+ox, s.y+oy-1, s.w, 16, 1.05, 0) then rim(0.6); rect(s.x+ox, s.y+oy, s.w, 1.6); return end
  local n = floor(s.w/14)
  for k = 0, n-1 do
    col('tile', 0.8 + hash(i, k)*0.35)
    lg.rectangle('fill', s.x+ox+k*(s.w/n)+1, s.y+oy+(k % 2)*1.5, s.w/n-2, 13, 4, 4)
  end
  rim(0.7); rect(s.x+ox, s.y+oy, s.w, 2)
end

-- cuerpo macizo de un edificio (techo de un corredor, por ejemplo)
function K.solid.block(s, i)
  K.facade(s.x, s.y, s.w, s.h-40, s.wall or 'brick', i*13)
  shade(s.x, s.y, s.w, s.h)
  col('wood', 0.5); rect(s.x-4, s.y+s.h-14, s.w+8, 14)
  col('wood', 0.8)
  for k = 0, floor(s.w/60) do rect(s.x+10+k*60, s.y+s.h-14, 12, 20) end
  K.cornice(s.x, s.y-10, s.w)
end

-- reja de forja: sube cuando cae el último enemigo de su zona
function K.solid.gate(s, i)
  local up = (s.openT or 0)
  up = up*up*(3-2*up)*(s.h-14)
  if K.sprite('gate', s.x+s.w/2, s.y+s.h-up+9, s.w+12, s.h+14, 0.5, 1, 1.1) then return end
  col('iron', 2.2)
  for k = 0, 3 do
    local bx = s.x + 3 + k*(s.w-9)/3
    rect(bx, s.y-up, 3, s.h-up*0)
    lg.polygon('fill', bx-2, s.y+s.h-up-0, bx+5, s.y+s.h-up, bx+1.5, s.y+s.h-up+9)
  end
  for k = 0, 3 do rect(s.x, s.y+14+k*30-up, s.w, 3) end
end

-- cuchilla de péndulo: cadena, media luna de acero y el rastro del barrido
function K.pendulum(tr)
  if not tr.tx or not seen(tr.x-tr.len-30, tr.y-10, tr.len*2+60, tr.len+50) then return end
  local a = tr.a
  col('iron', 1.6); rect(tr.x-12, tr.y-8, 24, 10)
  lg.setColor(0.9, 0.93, 1, 0.07)
  lg.arc('fill', 'pie', tr.x, tr.y, tr.len+20, pi/2-(tr.amp or 1.05), pi/2+(tr.amp or 1.05), 20)
  col('iron', 2.4); lg.setLineWidth(3); lg.line(tr.x, tr.y, tr.tx, tr.ty)
  lg.push(); lg.translate(tr.tx, tr.ty); lg.rotate(-a)
  if K.sprite('blade', 0, 25, 66, nil, 0.5, 1, 1.25) then lg.pop(); return end
  col('iron', 3.6); lg.arc('fill', 'pie', 0, -8, 30, 0.15, pi-0.15, 14)
  col('void'); lg.arc('fill', 'pie', 0, -14, 24, 0.3, pi-0.3, 12)
  lg.setColor(0.95, 0.97, 1, 0.9); lg.setLineWidth(1.6); lg.arc('line', 'open', 0, -8, 30, 0.2, pi-0.2, 14)
  col('iron', 2.4); lg.circle('fill', 0, -8, 5)
  lg.pop()
end

-- saetera: una boca de piedra en el muro que dispara cada poco
function K.darts(tr)
  if not seen(tr.x-30, tr.y-30, 60, 60) then return end
  if not K.sprite('lion', tr.x, tr.y, 42, nil, 0.5, 0.6, 0.95) then
  col('trim', 0.8); lg.rectangle('fill', tr.x-13, tr.y-17, 26, 34, 5, 5)
  col('void'); lg.ellipse('fill', tr.x+tr.dir*2, tr.y, 6, 5)
  col('trim', 0.55); lg.circle('fill', tr.x-5, tr.y-9, 2.5); lg.circle('fill', tr.x+5, tr.y-9, 2.5)
  end
  local ph = (K.t/tr.T + (tr.ph or 0)) % 1
  if ph > 0.8 then lg.setColor(1, 0.4, 0.3, (ph-0.8)*5); lg.circle('fill', tr.x+tr.dir*2, tr.y, 4) end
end

-- losa de presión: se hunde al pisarla
function K.plate(pl, active)
  if not seen(pl.x-10, pl.y-10, pl.w+20, 30) then return end
  local d = pl.down and 4 or 0
  col('bronze', 0.6); rect(pl.x-3, pl.y-1, pl.w+6, 5)
  col('bronze', active and 1.5 or 1.0); lg.rectangle('fill', pl.x, pl.y-6+d, pl.w, 7, 2, 2)
  col('bronze', 0.6); for k = 1, 3 do rect(pl.x+k*pl.w/4, pl.y-6+d, 1.5, 7) end
  if active and K.lights == nil then
    lg.setBlendMode('add'); lg.setColor(1, 0.7, 0.3, 0.3); lg.draw(K.glow, pl.x-20, pl.y-36, 0, (pl.w+40)/64, 60/64); lg.setBlendMode('alpha')
  end
end

function K.spikes(x, y, w, h, side)
  if side then -- púas que salen de un muro
    if not seen(x, y, w, h) then return end
    local n = floor(h/11)
    for k = 0, n-1 do
      local sy = y + k*(h/n)
      local bx, tx = side > 0 and x or x+w, side > 0 and x+w or x
      col('iron', 3.2); lg.polygon('fill', bx, sy+1, bx, sy+h/n-1, tx, sy+h/n/2)
      rim(0.85); lg.polygon('fill', bx, sy+1, bx, sy+3.5, tx, sy+h/n/2)
    end
    return
  end
  if not seen(x, y, w, h) then return end
  if not seen(x, y, w, h) then return end
  col('iron', 1.6); rect(x, y+h-5, w, 5)
  local n = floor(w/11)
  for k = 0, n-1 do
    local sx = x + k*(w/n)
    col('iron', 2.4); lg.polygon('fill', sx+1, y+h-4, sx+w/n-1, y+h-4, sx+w/n/2, y)
    rim(0.7); lg.polygon('fill', sx+w/n/2, y, sx+w/n-1, y+h-4, sx+w/n/2+1.2, y+h-4)
  end
end

-- torre vista por dentro: muro en penumbra, vigas, troneras con cielo y escalera de mano
function K.interior(x, top, w, h)
  if not seen(x, top, w, h) then return end
  K.wall(x, top, w, h, 'stone', 77)
  lg.setColor(0.02, 0.01, 0.05, 0.45); rect(x, top, w, h)
  for k = 0, floor(h/260) do
    local y = top + 120 + k*260
    for s = 0, 1 do
      local wx = x + (s == 0 and w*0.28 or w*0.72) - 11
      col('trim', 0.8); rect(wx-4, y-4, 30, 68); lg.arc('fill', 'pie', wx+11, y-4, 15, pi, 2*pi, 10)
      lg.setColor(0.5, 0.18, 0.22); rect(wx, y, 22, 60); lg.arc('fill', 'pie', wx+11, y, 11, pi, 2*pi, 10)
      lg.setBlendMode('add'); lg.setColor(1, 0.4, 0.25, 0.16); lg.draw(K.glow, wx+11-70, y+30-70, 0, 140/64); lg.setBlendMode('alpha')
    end
    col('wood', 0.5); rect(x, y+120, w, 9)                                   -- viga
    col('wood', 0.38); lg.setLineWidth(5); lg.line(x, y+190, x+70, y+129); lg.line(x+w, y+190, x+w-70, y+129)
  end
end

-- campana grande con su yugo, meciéndose
function K.bell(x, y, extra, yokeY)
  if not seen(x-90, y-40, 180, 200) then return end
  col('wood', 0.8); rect(x-110, (yokeY or y)-22, 220, 14)   -- el yugo se queda arriba si la campana cae
  if K.sprite('bell', x, y-12, 100, 124, 0.5, 0.02, 0.95, sin(K.t*1.1)*0.09 + (extra or 0)) then return end
  lg.push(); lg.translate(x, y-10); lg.rotate(sin(K.t*1.1)*0.09)
  col('wood', 1.1); rect(-34, -4, 68, 16)
  col('bronze', 0.75)
  lg.polygon('fill', -22, 12, 22, 12, 34, 78, 46, 104, -46, 104, -34, 78)
  col('bronze', 1.15, 0.7); lg.polygon('fill', 8, 14, 20, 14, 32, 78, 42, 102, 26, 102, 18, 76)
  col('bronze', 0.5); rect(-46, 100, 92, 6)
  col('iron', 2); lg.circle('fill', sin(K.t*1.1+0.6)*10, 112, 7)
  lg.pop()
end

---------------------------------------------------------------- atrezo por datos (L.props)
K.prop = {
  torch = function(p) K.torch(p.x, p.y, p.x) end,
  banner = function(p) K.banner(p.x, p.y, p.w or 46, p.h or 110, p.cloth or 'cloth1', p.x) end,
  clothesline = function(p) K.clothesline(p.x, p.y, p.x2, p.y2, p.x) end,
  pots = function(p) K.pots(p.x, p.y, p.x) end,
  barrel = function(p) K.barrel(p.x, p.y, p.x) end,
  ivy = function(p) K.ivy(p.x, p.y, p.w or 60, p.len or 100, p.x) end,
  stork = function(p) K.stork(p.x, p.y, p.x) end,
  bell = function(p) K.bell(p.x, p.y, p.rot, p.yoke) end,
  spire = function(p) if seen(p.x-p.w, p.y-p.h-60, p.w*2, p.h+80) then K.spire(p.x, p.y, p.w, p.h, p.x) end end,
  chimney = function(p)
    if not seen(p.x-40, p.y-340, 260, 360) then return end
    K.smoke(p.x+13, p.y-(p.h or 48)-16, K.t, hash(p.x, 3), 1)
    K.chimney(p.x, p.y, 26, p.h or 48, -1)
  end,
}

return K
