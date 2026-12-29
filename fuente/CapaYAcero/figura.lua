-- Personajes pintados: cada uno es una hoja de piezas (img/pj_*.png) que se coloca sobre el mismo esqueleto
-- que ya mueve art.lua. Si falta la hoja, art.lua dibuja el personaje por código.
local S = {}
local lg
local sin, cos, pi, abs, min, max, sqrt, atan2 = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.sqrt, math.atan2
local ok, BOX = pcall(require, 'piezas')
if not ok then BOX = {} end

S.skin = {}
-- centro de la cara dentro de la hoja
local FACE = {hero={117, 95}, guard={127, 101}, archer={123, 84}, sailor={143, 76}, halberd={123, 92}, monk={128, 95}, elite={123, 95}, urraca={115, 92}, ibarra={105, 84},
  vela={97, 86}, thug={92, 100}, blas={96, 100}, gil={96, 100}, vogel={128, 86}, ines={116, 80}, pintor={116, 76}, lujan={108, 72}, alumno={110, 80}, alumno2={98, 72}, alumno3={112, 66}, bandolero={100, 96}, bandolero2={104, 92}, serrana={98, 84}, esperanza={120, 88}, nuno={116, 88}, gris={112, 100}, mosquetero={122, 100}, contra={130, 98}, mondragon={100, 88}, portero={101, 91}, preso={101, 96}, preso2={101, 91}, pregonero={101, 91},
  lesage={112, 92}, fadrique={104, 72}, bernabe={120, 78}, valon={122, 88}, hachero={122, 90}, valon2={118, 92}, corchete={112, 92}, librea={112, 82}, monedero={118, 90}, galan={108, 80}, autor={106, 88}}
local SINPLUMA = {galan=true, autor=true, fadrique=true, bernabe=true, hachero=true, valon2=true, monedero=true}
local HEAD = 0.25                                         -- escala de la cabeza y del talle
local FOOT = 0.80                                         -- altura del tobillo en la bota

function S.init()
  lg = love.graphics
  for kind in pairs(FACE) do
    local box = BOX['pj_'..kind]
    if box and (SINPLUMA[kind] or kind == 'ibarra' or kind == 'vela' or kind == 'ines' or kind == 'pintor' or kind == 'lujan' or kind:sub(1, 6) == 'alumno' or kind == 'bandolero2' or kind == 'serrana' or kind == 'esperanza' or kind == 'nuno' or kind == 'gris' or kind == 'mosquetero' or kind == 'contra' or kind == 'mondragon' or kind == 'portero' or kind:sub(1, 5) == 'preso' or kind == 'pregonero') then box.feather = nil end  -- la pluma de ganso no va en el bonete, ni el trapo en la cabeza
    local good, img = false, nil
    if box then good, img = pcall(lg.newImage, 'img/pj_'..kind..'.png', {mipmaps=true}) end
    if good then
      img:setFilter('linear', 'linear')
      local iw, ih = img:getDimensions()
      local sk = {img=img, box=box, q={}, iw=iw, ih=ih, face=FACE[kind]}
      for n, b in pairs(box) do sk.q[n] = lg.newQuad(b[1], b[2], b[3], b[4], iw, ih) end
      -- la bota se parte por el tobillo para que el pie pise plano
      local b = box.boot
      sk.q.shaft = lg.newQuad(b[1], b[2], b[3], b[4]*0.86, iw, ih)
      sk.q.foot = lg.newQuad(b[1], b[2]+b[4]*0.74, b[3], b[4]*0.26, iw, ih)
      if box.feather then
        local f = box.feather
        for i = 0, 9 do sk.q['f'..i] = lg.newQuad(f[1]+f[3]*i/10, f[2], f[3]/10+0.5, f[4], iw, ih) end
      end
      S.skin[kind] = sk
    end
  end
  -- las otras dos caras de cada uno: 1 = dolor, 2 = esfuerzo
  for _, file in ipairs{'caras', 'caras2'} do
  local okc, CARAS = pcall(require, file)
  local gc, cimg = pcall(lg.newImage, 'img/'..file..'.png', {mipmaps=true})
  if okc and gc then
    local iw, ih = cimg:getDimensions()
    for kind, c in pairs(CARAS) do
      if S.skin[kind] then
        S.skin[kind].caras = {img=cimg}
        for i = 1, 2 do local b = c[i]; S.skin[kind].caras[i] = {q=lg.newQuad(b[1], b[2], b[3], b[4], iw, ih), x=b[5], y=b[6]} end
      end
    end
  end
  end
  -- armas prestadas: el garrote sale de la hoja de la taberna y la ropera de Gil es la del espadachín de negro
  local function lend(name, from, img, b)
    local base = S.skin[from]
    if not (base and img and b) then return end
    local sk = {}
    for k, v in pairs(base) do sk[k] = v end
    sk.box, sk.q = {}, {}
    for k, v in pairs(base.box) do sk.box[k] = v end
    for k, v in pairs(base.q) do sk.q[k] = v end
    local iw, ih = img:getDimensions()
    sk.box.weapon = b; sk.q.weapon = lg.newQuad(b[1], b[2], b[3], b[4], iw, ih); sk.wimg = img; sk.mesh = nil
    S.skin[name] = sk
  end
  if S.skin.thug and BOX.taberna then
    local good, img = pcall(lg.newImage, 'img/taberna.png', {mipmaps=true})
    if good then lend('club', 'thug', img, BOX.taberna.club) end
  end
  if S.skin.gil and S.skin.elite then lend('gil', 'gil', S.skin.elite.img, S.skin.elite.box.weapon) end
  -- los de los capítulos 9 a 12 llevan la empuñadura del revés o la hoja ya pintada: usan aceros de otras hojas
  for name, from in pairs{fadrique='hero', lesage='nuno', corchete='guard', librea='serrana', valon='gris', monedero='guard'} do
    if S.skin[name] and S.skin[from] then lend(name, name, S.skin[from].img, S.skin[from].box.weapon) end
  end
  if next(S.skin) then
    -- silueta de un solo color: contraluz, destellos y fantasmas
    S.flat = lg.newShader('vec4 effect(vec4 c, Image tex, vec2 tc, vec2 sc) { return vec4(c.rgb, c.a*Texel(tex, tc).a); }')
  end
end

-- pieza que va de la articulación (x1,y1) a la (x2,y2); u1 y u2 dicen a qué altura del dibujo caen, y s su ancho
local function limb(sk, n, x1, y1, x2, y2, u1, u2, s, cu, quad)
  local b = sk.box[n]
  local dx, dy = x2-x1, y2-y1
  local d = sqrt(dx*dx+dy*dy)
  lg.draw(sk.img, quad or sk.q[n], x1, y1, atan2(dy, dx)-pi/2, s, d/((u2-u1)*b[4]), b[3]*(cu or 0.5), b[4]*u1)
end

-- J trae las articulaciones que ha calculado art.lua. tint(m) pone el color de la pieza
function S.body(kind, sk, P, J, t, tint)
  local img, q, box = sk.img, sk.q, sk.box
  local tilt = P.lean

  local function arm(x, y, ex, ey, hx, hy)
    limb(sk, 'upper', x, y, ex, ey, 0.17, 0.9, 0.155)
    limb(sk, 'fore', ex, ey, hx, hy, 0.1, 0.88, 0.15)
  end
  local function leg(l)
    limb(sk, 'thigh', l.lx, l.ly, l.kx, l.ky, 0.1, 0.94, 0.2)
    if l.peg and box.peg then limb(sk, 'peg', l.kx, l.ky, l.ax, l.ay+3, 0.06, 0.98, 0.17); return end   -- pata de palo
    limb(sk, 'boot', l.kx, l.ky, l.ax, l.ay, 0.08, FOOT, 0.19, 0.42, q.shaft)
    local b = box.boot
    local lean = atan2(l.ay-l.ky, l.ax-l.kx) - pi/2
    lg.draw(img, q.foot, l.ax, l.ay, l.lift*0.75 + lean*0.25 + (l.fa or 0), 0.165, 0.2, b[3]*0.42, b[4]*(FOOT-0.74))
  end

  tint(0.62); arm(J.bsx, J.bsy, J.bex, J.bey, J.box, J.boy)
  if J.scabbard then J.scabbard() end
  J.leg2.peg = true; tint(0.66); leg(J.leg2)
  tint(1); leg(J.leg1)
  if (kind == 'monk' or kind == 'bernabe' or kind == 'ines') and box.cape then
    -- faldón del hábito, de la cintura a los tobillos
    local b = box.cape
    local wx, wy = J.at(9, 0)
    local l, r = min(J.leg1.ax, J.leg2.ax), max(J.leg1.ax, J.leg2.ax)
    local h = max(20, -3-wy)
    lg.draw(img, q.cape, wx, wy, 0, max(0.23, (r-l+20)/b[3]), h/b[4], b[3]*0.5, 0, ((l+r)/2+1-wx)/h*(h/b[4])/max(0.23, (r-l+20)/b[3]))
  end

  -- cabeza, con la pluma detrás de la copa; el cuello queda metido en la gola del torso
  lg.push()
  lg.translate(J.hdx, J.hdy); lg.rotate((J.chest or tilt)*0.45 + P.head + (J.lag or 0))
  local h, s = box.head, HEAD
  local c = sk.caras and P.mien and sk.caras[P.mien]
  if c then lg.draw(sk.caras.img, c.q, 0.6, 0, 0, s, s, sk.face[1]-c.x, sk.face[2]-c.y)
  else lg.draw(img, q.head, 0.6, 0, 0, s, s, sk.face[1]-h[1], sk.face[2]-h[2]) end
  if box.feather then
    -- tiras verticales que se doblan más cuanto más lejos del cañón
    local f = box.feather
    local wx, wy = P.wx or 0, P.wy or 0
    local fs = 0.21
    lg.push(); lg.translate(-1, -11.5); lg.rotate(0.28 - max(0, wx)*0.35)
    for i = 0, 9 do
      local k = 1-(i+0.5)/10
      local up = (wy*13 - max(0, wx)*3)*k*k + sin(t*5 + k*4)*1.3*k*k
      lg.draw(img, q['f'..i], (i/10-1)*f[3]*fs*(1+max(0, wx)*0.15), up, 0, fs*(1+max(0, wx)*0.15), fs, 0, f[4]*0.86)
    end
    lg.pop()
  end
  lg.pop()

  -- torso: del cuello a los faldones
  local b = box.torso
  local wx, wy = J.at(0, 0)
  local chest = J.chest or tilt
  if abs(chest - tilt) < 0.004 or not J.waist then
    lg.draw(img, q.torso, wx, wy, tilt, 0.235, 0.255, b[3]*0.47, b[4]*0.80)
  else
    -- la espalda se dobla: la pieza se parte por la cintura; la cadera sigue al cuerpo y el pecho gira sobre ella
    local vw = 0.80 - J.waist/(b[4]*0.255)
    if not sk.tq then
      sk.tq = {lg.newQuad(b[1], b[2]+b[4]*(vw-0.03), b[3], b[4]*(1-vw+0.03), sk.iw, sk.ih), lg.newQuad(b[1], b[2], b[3], b[4]*(vw+0.07), sk.iw, sk.ih)}
    end
    lg.draw(img, sk.tq[1], wx, wy, tilt, 0.235, 0.255, b[3]*0.47, b[4]*(0.80-vw+0.03))
    local cx, cy = J.at(J.waist, 0)
    lg.draw(img, sk.tq[2], cx, cy, chest, 0.235, 0.255, b[3]*0.47, b[4]*vw)
  end
end

function S.swordArm(sk, J)
  limb(sk, 'upper', J.fsx, J.fsy, J.ex, J.ey, 0.17, 0.9, 0.16)
  limb(sk, 'fore', J.ex, J.ey, J.hx, J.hy, 0.1, 0.88, 0.155)
end

-- arma en la mano: px, py = punto de agarre dentro de la pieza
local GRIP = {hero={0.36, 0.5, 0.15}, guard={0.33, 0.5, 0.15}, elite={0.36, 0.5, 0.155}, archer={0.4, 0.5, 0.26}, sailor={0.2, 0.5, 0.17}, halberd={0, 0.36, 0.3},
  vogel={0, 0.42, 0.34}, urraca={0.2, 0.5, 0.15}, thug={0.17, 0.5, 0.2}, club={0.1, 0.5, 0.22}, blas={0.22, 0.5, 0.5}, gil={0.36, 0.5, 0.155}, lujan={0.3, 0.5, 0.155}, alumno={0.33, 0.5, 0.15}, alumno2={0.33, 0.5, 0.15}, alumno3={0.33, 0.5, 0.15}, bandolero={0.17, 0.5, 0.2}, bandolero2={0.17, 0.5, 0.2}, serrana={0.3, 0.5, 0.155}, nuno={0.36, 0.5, 0.15}, gris={0.36, 0.5, 0.15}, mosquetero={0.3, 0.55, 0.3}, contra={0.02, 0.5, 0.3}, mondragon={0.04, 0.5, 0.4}, portero={0.12, 0.5, 0.3}, preso={0.1, 0.5, 0.3}, preso2={0.04, 0.4, 0.3}, pregonero={0.05, 0.3, 0.3},
  fadrique={0.36, 0.5, 0.15}, lesage={0.36, 0.5, 0.15}, corchete={0.33, 0.5, 0.15}, librea={0.3, 0.5, 0.155}, valon={0.36, 0.5, 0.15}, monedero={0.33, 0.5, 0.15}, hachero={0.1, 0.4, 0.3}, valon2={0, 0.48, 0.3}, galan={0.13, 0.5, 0.15}, autor={0.3, 0.5, 0.25}}
function S.weapon(kind, sk, x, y, a)
  local b, g = sk.box.weapon, GRIP[kind]
  if b and g then lg.draw(sk.wimg or sk.img, sk.q.weapon, x, y, a, g[3], g[3], b[3]*g[1], b[4]*g[2]) end
end

-- capa: la hoja pintada se pega a la tela simulada (dos bordes y el centro, n puntos a lo largo)
local FMT = {{'VertexPosition', 'float', 2}, {'VertexTexCoord', 'float', 2}, {'VertexColor', 'byte', 4}}
function S.cape(sk, X, Y, Lx, Ly, Rx, Ry, shade, n, alpha)
  local b = sk.box.cape
  if not sk.mesh then
    sk.mesh = lg.newMesh(FMT, n*3, 'triangles', 'stream')
    local map = {}
    for i = 0, n-2 do for c = 0, 1 do
      local a = i*3+c+1
      for _, v in ipairs{a, a+1, a+3, a+1, a+4, a+3} do map[#map+1] = v end
    end end
    sk.mesh:setVertexMap(map); sk.mesh:setTexture(sk.img)
    sk.verts = {}
    for i = 1, n*3 do sk.verts[i] = {0, 0, 0, 0, 1, 1, 1, 1} end
  end
  for i = 1, n do
    local v = (i-1)/(n-1)
    local half = 0.13 + 0.35*v                            -- la capa pintada se abre hacia el vuelo
    local ty = (b[2] + b[4]*(0.02+0.95*v))/sk.ih
    for c = 0, 2 do
      local w = sk.verts[(i-1)*3+c+1]
      if c == 0 then w[1], w[2] = Lx[i], Ly[i] elseif c == 1 then w[1], w[2] = X[i], Y[i] else w[1], w[2] = Rx[i], Ry[i] end
      w[3], w[4] = (b[1] + b[3]*(0.5 + (c-1)*half))/sk.iw, ty
      local m = shade[i]
      w[5], w[6], w[7], w[8] = m, m, m, 1
    end
  end
  sk.mesh:setVertices(sk.verts)
  lg.setColor(1, 1, 1, alpha); lg.draw(sk.mesh)
end

return S
