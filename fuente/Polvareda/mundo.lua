-- Dibujo en 3D: terreno, decorado, coches, sombras, roderas, agua y polvo.
local P = require 'pista'
local C = require 'carrera'
local D
local TIERRA, SUELO, BARRO          -- colores del polvo, según el circuito
local haz, copos
local lg = love.graphics
local sin, cos, floor, min, max, sqrt, pi, tan, abs = math.sin, math.cos, math.floor, math.min, math.max, math.sqrt, math.pi, math.tan, math.abs
local rnd = love.math.random
local Mu = {cam = {x = 0, y = 0, z = 0, rumbo = -pi / 2, incl = math.rad(50), dist = 80}, zoom = 5, modo = 1}
local cam = Mu.cam
local FOV = math.rad(34)
local NEAR, FAR = 8, 420
local RS = 1024                 -- lienzo de sombras de los coches
local LADO = 84                 -- metros que cubre
local RW, RH = 3072, 2304       -- lienzo de roderas

local FORMA = {{'VertexPosition', 'float', 3}, {'Normal', 'byte', 4}, {'VertexColor', 'byte', 4}, {'Mat', 'byte', 4}, {'VertexTexCoord', 'float', 2}}
local FORMAT = {{'VertexPosition', 'float', 3}, {'Normal', 'byte', 4}}

local LUZ = [[
  uniform vec3 cSol; uniform vec3 cSuelo; uniform vec3 cCielo; uniform float noche;
  vec3 cielo(float nz) { return mix(cSuelo, cCielo, nz * 0.5 + 0.5); }
  vec3 revela(vec3 c) { c = c * 1.12; c = c / (1.0 + max(c - 0.65, vec3(0.0)) * 0.55); return sqrt(clamp(c, 0.0, 1.0)); }
]]
local TERRENO = [[
  varying highp vec3 vP;
  varying mediump vec3 vN;
  #ifdef VERTEX
  uniform highp mat4 vp;
  attribute vec4 Normal;
  vec4 position(mat4 tp, vec4 v) { vP = v.xyz; vN = Normal.xyz * 2.0 - 1.0; return vp * vec4(v.xyz, 1.0); }
  #endif
  #ifdef PIXEL
  uniform sampler2D tColor; uniform sampler2D tLuz; uniform sampler2D tGrano; uniform sampler2D tOndas; uniform sampler2D tSombra; uniform sampler2D tRodera;
  uniform sampler2D tMascara; uniform sampler2D tPista; uniform sampler2D tCampo;
  uniform highp vec2 tam; uniform highp vec4 zs; uniform vec3 sol; uniform highp vec3 ojo; uniform highp float t; uniform vec3 cAgua; uniform vec3 cReflejo;
  ]] .. LUZ .. [[
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
    highp vec2 uv = vP.xy / tam;
    vec3 a = texture2D(tColor, uv).rgb;
    vec4 l = texture2D(tLuz, uv);
    float g = texture2D(tGrano, vP.xy * 0.19).r * 0.65 + texture2D(tGrano, vP.yx * 0.071).r * 0.35;
    a *= a;
    a *= 0.71 + 0.58 * g;
    // detalle dibujado del suelo (128 = sin cambio); el campo mezcla dos giros para que no se note la repetición
    float gr = clamp((texture2D(tGrano, vP.xy * 0.011).r - 0.5) * 5.0 + 0.5, 0.0, 1.0);
    vec3 dc = mix(texture2D(tCampo, vP.xy * 0.143).rgb, texture2D(tCampo, vec2(vP.x * 0.092 - vP.y * 0.078, vP.x * 0.078 + vP.y * 0.092)).rgb, gr);
    vec3 dt = mix(texture2D(tPista, vP.xy * 0.143).rgb, dc, texture2D(tMascara, uv).r) * 1.992;
    a *= dt * dt;
    float ro = texture2D(tRodera, uv).r;
    a *= 1.0 - ro * 0.62;
    highp vec2 su = (vP.xy - zs.xy) * zs.z + 0.5;
    float s = 1.0;
    float faro = 0.0;
    if (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) {
      float e = 0.0011;
      s = 1.0 - 0.25 * (texture2D(tSombra, su + vec2(e, e)).r + texture2D(tSombra, su + vec2(-e, e)).r + texture2D(tSombra, su + vec2(e, -e)).r + texture2D(tSombra, su + vec2(-e, -e)).r);
      faro = texture2D(tSombra, su).g;
    }
    vec3 n = normalize(vN);
    float sm = min(l.r, s);
    float nl = max(dot(n, sol), 0.0);
    vec3 luces = (vec3(1.02, 0.70, 0.36) * l.a * (0.35 + 0.65 * s) + vec3(1.10, 1.02, 0.82) * faro) * noche;
    vec3 c = a * (cSol * nl * sm + cielo(n.z) * l.g * 0.92 + luces);
    float ag = l.b;
    if (ag > 0.02) {
      vec2 o1 = texture2D(tOndas, vP.xy * 0.10 + vec2(t * 0.025, t * 0.017)).rg - 0.5;
      vec2 o2 = texture2D(tOndas, vP.yx * 0.17 + vec2(-t * 0.031, t * 0.022)).rg - 0.5;
      vec3 na = normalize(vec3((o1 + o2) * 0.20, 1.0));
      vec3 v = normalize(vec3(ojo - vP));
      float fr = 0.10 + 0.75 * pow(1.0 - max(dot(na, v), 0.0), 2.6);
      vec3 h = normalize(v + sol);
      float br = pow(max(dot(na, h), 0.0), 60.0) * 0.9 * sm;
      vec3 ca = cAgua * (0.45 + 0.6 * sm + dot(luces, vec3(0.5)));
      ca = mix(ca, cReflejo * (1.0 + dot(luces, vec3(0.4))), fr) + mix(vec3(1.0, 0.9, 0.7), vec3(0.55, 0.65, 0.85), noche) * br;
      c = mix(c, ca, ag);
    }
    return vec4(revela(c), 1.0);
  }
  #endif
]]
local OBJETO = [[
  varying highp vec3 vP;
  varying mediump vec3 vN;
  varying mediump vec4 vM;
  varying mediump float vAO;
  #ifdef VERTEX
  uniform highp mat4 vp; uniform highp mat4 modelo; uniform highp float reloj; uniform highp float vivo;
  attribute vec4 Normal; attribute vec4 Mat;
  vec4 position(mat4 tp, vec4 v) {
    highp vec4 p = modelo * vec4(v.xyz, 1.0);
    vN = (modelo * vec4(Normal.xyz * 2.0 - 1.0, 0.0)).xyz;
    vM = Mat; vAO = Normal.w;
    if (vivo > 0.5 && Mat.a > 0.02 && Mat.a < 0.5) {
      if (Mat.a > 0.28) { p.y += sin(reloj * 6.0 + p.x * 3.0) * 0.10; p.z += sin(reloj * 5.0 + p.x * 2.4) * 0.05; }
      else { p.z += max(0.0, sin(reloj * (5.0 + Mat.a * 14.0) + Mat.a * 190.0)) * 0.20; }
      vM.a = 0.0;
    }
    vP = p.xyz;
    return vp * p;
  }
  #endif
  #ifdef PIXEL
  uniform vec3 c1; uniform vec3 c2; uniform vec3 sol; uniform highp vec3 ojo; uniform float sombraP; uniform float destello;
  uniform sampler2D tLuz; uniform sampler2D tSombra; uniform highp vec2 tam; uniform highp vec4 zs;
  ]] .. LUZ .. [[
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
    vec3 a = col.rgb;
    if (tc.x > -0.5) a = texture2D(tx, tc).rgb;
    a *= mix(vec3(1.0), c1, vM.r) * mix(vec3(1.0), c2, vM.g);
    a *= a;
    vec3 n = normalize(vN);
    vec3 v = normalize(vec3(ojo - vP));
    if (dot(n, v) < 0.0) n = -n;
    float nl = max(dot(n, sol), 0.0) * sombraP;
    vec3 c = a * (cSol * nl + cielo(n.z) * vAO * 0.95);
    if (noche > 0.5) {
      highp vec2 su = (vP.xy - zs.xy) * zs.z + 0.5;
      float faro = 0.0;
      if (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) faro = texture2D(tSombra, su).g;
      c += a * (vec3(1.02, 0.70, 0.36) * texture2D(tLuz, vP.xy / tam).a * (0.45 + 0.55 * max(n.z, 0.0)) + vec3(1.10, 1.02, 0.82) * faro * 0.55);
    }
    vec3 h = normalize(v + sol);
    float nh = max(dot(n, h), 0.0);
    float fr = pow(1.0 - max(dot(n, v), 0.0), 3.0);
    c += vM.b * (cSol * 0.85 * pow(nh, 60.0) * sombraP + cCielo * (0.07 + 0.55 * fr) * max(n.z + 0.35, 0.0));
    c += a * vM.a * (1.0 + noche * 1.6 + destello * step(vM.a, 0.72));
    return vec4(revela(c), 1.0);
  }
  #endif
]]
-- sombra del coche aplastada en el suelo siguiendo el sol, vista desde arriba
local SOMBRA = [[
  #ifdef VERTEX
  uniform highp mat4 modelo; uniform highp vec4 zv; uniform highp vec4 suelo; uniform highp vec2 rumbo;
  vec4 position(mat4 tp, vec4 v) {
    highp vec4 p = modelo * vec4(v.xyz, 1.0);
    highp float a = max(0.0, p.z - suelo.z - dot(p.xy - suelo.xy, rumbo));
    highp vec2 q = p.xy + zv.xy * a * 0.0 + vec2(zv.z, zv.w) * a;
    q = (q - zv.xy) * suelo.w * 2.0;
    return vec4(q.x, q.y, 0.0, 1.0);
  }
  #endif
  #ifdef PIXEL
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) { return vec4(0.92, 0.0, 0.0, 1.0); }
  #endif
]]
-- acabado: viñeta y un punto de contraste
local ACABADO = [[
  uniform vec2 inv;
  vec4 effect(vec4 col, Image tx, vec2 tc, vec2 sc) {
    vec3 c = Texel(tx, tc).rgb;
    vec2 q = sc * inv - 0.5;
    c = mix(c, c * c * (3.0 - 2.0 * c), 0.32);
    c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.10);
    c *= 1.0 - dot(q, q) * 0.42;
    return vec4(c, 1.0);
  }
]]
Mu.SHADERS = {TERRENO, OBJETO, SOMBRA, ACABADO}

local sT, sO, sS, sA, tex, losas, deco, indice
local mCoches, mRueda, loteP, qPolvo, qGota
local lienzo, fondo, lSombra, lRodera, placas
local lw, lh = 0, 0

local function datos(f) return love.filesystem.newFileData('datos/' .. f) end
local function malla(f)
  local d = datos(f)
  local m = lg.newMesh(FORMA, d:getSize() / 32, 'triangles', 'static')
  m:setVertices(d)
  return m, d:getSize() / 32
end

function Mu.carga()
  sT, sO, sS, sA = lg.newShader(TERRENO), lg.newShader(OBJETO), lg.newShader(SOMBRA), lg.newShader(ACABADO)
  tex = {}
  local function t(n, f, rep, mip)
    local i = lg.newImage('datos/' .. f, {mipmaps = mip ~= false})
    if rep then i:setWrap('repeat', 'repeat') end
    i:setFilter('linear', 'linear', 4)
    tex[n] = i
  end
  Mu.textura = t
  t('grano', 'grano.png', true); t('ondas', 'ondas.png', true); t('rotulos', 'rotulos.png'); t('polvo', 'polvo.png')
  -- terreno en losas que comparten índices
  local LOSA = P.lista[1].losa
  local n = LOSA + 1
  indice = {}
  for j = 0, LOSA - 1 do for i = 0, LOSA - 1 do
    local a = j * n + i + 1
    local k = #indice
    indice[k + 1], indice[k + 2], indice[k + 3], indice[k + 4], indice[k + 5], indice[k + 6] = a, a + 1, a + n + 1, a, a + n + 1, a + n
  end end
  Mu.caras = {}
  for id = 1, #C.PILOTOS do Mu.caras[id] = lg.newImage('datos/pilotos/' .. id .. '.png', {mipmaps = true}) end
  mCoches, mRueda = {}, malla 'rueda.bin'
  for i, m in ipairs(C.MODELOS) do mCoches[i] = malla('coche_' .. m.id .. '.bin') end
  lSombra = lg.newCanvas(RS, RS, {dpiscale = 1})
  lRodera = lg.newCanvas(RW, RH, {dpiscale = 1})
  loteP = lg.newSpriteBatch(tex.polvo, 900, 'stream')
  qPolvo, qGota = lg.newQuad(0, 0, 128, 128, 256, 128), lg.newQuad(128, 0, 128, 128, 256, 128)
  -- número del techo de cada coche
  placas = {}
  local f = lg.newFont('font/baloo2-bold.ttf', 104, 'normal', 1)
  for id, p in ipairs(C.PILOTOS) do
    local c = lg.newCanvas(128, 128, {dpiscale = 1, mipmaps = 'auto'})
    lg.setCanvas(c); lg.clear(p.c2)
    lg.setColor(1, 1, 1); lg.circle('fill', 64, 64, 58)
    lg.setColor(.07, .07, .09); lg.setLineWidth(5); lg.circle('line', 64, 64, 56)
    lg.setFont(f)
    local s = tostring(p.num)
    local w, h = f:getWidth(s), f:getHeight()
    local e = min(1, 88 / w)
    lg.push(); lg.translate(64, 66); lg.scale(e, e); lg.print(s, -w / 2, -h / 2); lg.pop()
    lg.setCanvas(); lg.setColor(1, 1, 1)
    placas[id] = c
  end
  -- haz de los faros, visto desde arriba
  local id = love.image.newImageData(128, 128)
  id:mapPixel(function(x, y)
    local u, v = (x + .5) / 128, ((y + .5) / 64 - 1)
    local an = .10 + u * .62
    local a = max(0, 1 - (v / an) ^ 2) * min(1, u * 9) * (1 - u) ^ 1.4
    return 0, a, 0, 1
  end)
  haz = lg.newImage(id)
  copos = {}
  for i = 1, 260 do copos[i] = {rnd(), rnd(), .5 + rnd() * .5, rnd() * 6.28} end
end

-- Cambia de circuito: libera el anterior y sube el nuevo
function Mu.circuito()
  if D == P.d then return end
  D = P.d
  local dir = D.id .. '/'
  if losas then for _, l in ipairs(losas) do l.m:release() end; deco:release(); for _, k in ipairs{'color', 'luz', 'mascara', 'pista', 'campo'} do tex[k]:release() end end
  Mu.textura('color', dir .. 'color.jpg'); Mu.textura('luz', dir .. 'luz.png'); Mu.textura('mascara', dir .. 'mascara.png')
  Mu.textura('pista', dir .. 'pista.jpg', true); Mu.textura('campo', dir .. 'campo.jpg', true)
  local n = D.losa + 1
  local d, b = datos(dir .. 'terreno.bin'), n * n * 16
  losas = {}
  local nx, ny = D.ancho / D.losa, D.alto / D.losa
  for j = 0, ny - 1 do for i = 0, nx - 1 do
    local k = j * nx + i
    local m = lg.newMesh(FORMAT, n * n, 'triangles', 'static')
    m:setVertices(love.data.newDataView(d, k * b, b))
    m:setVertexMap(indice)
    losas[k + 1] = {m = m, x = (i + .5) * D.losa, y = (j + .5) * D.losa, z = P.altura((i + .5) * D.losa, (j + .5) * D.losa)}
  end end
  deco = malla(dir .. 'decorado.bin')
  deco:setTexture(tex.rotulos)
  for _, s in ipairs{sT, sO} do
    s:send('sol', D.sol); s:send('tam', {D.ancho, D.alto}); s:send('tLuz', tex.luz)
    s:send('cSol', D.luz.sol); s:send('cSuelo', D.luz.suelo); s:send('cCielo', D.luz.cielo); s:send('noche', D.noche and 1 or 0)
  end
  for k, v in pairs{tColor = 'color', tGrano = 'grano', tOndas = 'ondas', tMascara = 'mascara', tPista = 'pista', tCampo = 'campo'} do sT:send(k, tex[v]) end
  sT:send('cAgua', D.luz.agua); sT:send('cReflejo', D.luz.reflejo)
  TIERRA, SUELO, BARRO = D.luz.polvo, D.luz.polvo2, D.luz.gota
  Mu.limpia()
end

-- Cámara -------------------------------------------------------------------
local vp = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}
local vpT = {}
local ex, ey, ez = 0, 0, 0
local Fx, Fy, Fz, Rx, Ry, Ux, Uy, Uz, kx, ky

function Mu.sigue(c, dt, ya)
  local v = sqrt(c.vx * c.vx + c.vy * c.vy)
  local detras = Mu.modo == 2
  local ade = detras and .25 or .42
  if v > 1 then ade = min(ade, (detras and 5 or 10.5) / v) end
  local ox, oy = c.x + c.vx * ade, c.y + c.vy * ade
  local suave = ya and 1 or 1 - math.exp(-dt * 3.4)
  cam.x, cam.y = cam.x + (ox - cam.x) * suave + (ya and 0 or c.vx * dt * (1 - suave)), cam.y + (oy - cam.y) * suave + (ya and 0 or c.vy * dt * (1 - suave))
  cam.z = cam.z + (c.z - cam.z) * (ya and 1 or 1 - math.exp(-dt * 3))
  local rumbo = -pi / 2
  if detras then rumbo = v > 5 and (c.vf or 0) > 0 and math.atan2(c.vy, c.vx) or c.a end
  local dr = (rumbo - cam.rumbo + pi) % (2 * pi) - pi
  cam.rumbo = cam.rumbo + dr * (ya and 1 or 1 - math.exp(-dt * (detras and 2.6 or 5)))
  local incl = math.rad(detras and 33 or 50)
  cam.incl = cam.incl + (incl - cam.incl) * suave
  local w, h = lg.getDimensions()
  local ancho = (detras and 29 or 50) * (1 - (Mu.zoom - 5) * .075) * (1 + min(1, v / 40) * .14) * min(1.08, max(.80, (w / h) / 1.78))
  local dist = ancho / 2 / tan(FOV / 2)
  cam.dist = cam.dist + (dist - cam.dist) * (ya and 1 or 1 - math.exp(-dt * 2))
  cam.temblor = max(0, (cam.temblor or 0) - dt * 2.4)
end
function Mu.tiembla(v) cam.temblor = min(1, max(cam.temblor or 0, v)) end

local function camara(w, h)
  local hx, hy = cos(cam.rumbo), sin(cam.rumbo)
  local cp, sp = cos(cam.incl), sin(cam.incl)
  Fx, Fy, Fz = hx * cp, hy * cp, -sp
  Rx, Ry = -hy, hx
  Ux, Uy, Uz = hx * sp, hy * sp, cp
  local q = (cam.temblor or 0) ^ 2 * .55
  local t = love.timer.getTime()
  local tx, ty = cam.x + sin(t * 61) * q, cam.y + sin(t * 47 + 1) * q
  ex, ey, ez = tx - Fx * cam.dist, ty - Fy * cam.dist, cam.z + .6 - Fz * cam.dist
  kx = 1 / tan(FOV / 2); ky = kx * w / h
  local a, b = (FAR + NEAR) / (FAR - NEAR), -2 * FAR * NEAR / (FAR - NEAR)
  local dR, dU, dF = Rx * ex + Ry * ey, Ux * ex + Uy * ey + Uz * ez, Fx * ex + Fy * ey + Fz * ez
  vp[1], vp[2], vp[3], vp[4] = Rx * kx, Ry * kx, 0, -dR * kx
  vp[5], vp[6], vp[7], vp[8] = -Ux * ky, -Uy * ky, -Uz * ky, dU * ky     -- invertida: se dibuja en un lienzo
  vp[9], vp[10], vp[11], vp[12] = Fx * a, Fy * a, Fz * a, -dF * a + b
  vp[13], vp[14], vp[15], vp[16] = Fx, Fy, Fz, -dF
end
-- punto del mundo a la pantalla (0..1, 0..1) y profundidad
function Mu.proyecta(x, y, z)
  local dx, dy, dz = x - ex, y - ey, z - ez
  local d = Fx * dx + Fy * dy + Fz * dz
  if d < NEAR then return nil end
  return .5 + .5 * (Rx * dx + Ry * dy) * kx / d, .5 - .5 * (Ux * dx + Uy * dy + Uz * dz) * ky / d, d
end
local function visible(x, y, z, r)
  local dx, dy, dz = x - ex, y - ey, z - ez
  local d = Fx * dx + Fy * dy + Fz * dz
  if d < -r then return false end
  d = max(d, 1)
  return abs(Rx * dx + Ry * dy) * kx < d + r * kx * 1.1 and abs(Ux * dx + Uy * dy + Uz * dz) * ky < d + r * ky * 1.1
end

-- Coches -------------------------------------------------------------------
local mt = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1}
local function matriz(x, y, z, a, cab, ala)
  -- X adelante, Y a la derecha, Z arriba
  local ca, sa, cc, sc, cl, sl = cos(a), sin(a), cos(cab), sin(cab), cos(ala), sin(ala)
  local fx, fy, fz = ca * cc, sa * cc, sc
  local rx, ry, rz = -sa * cl - ca * sc * sl, ca * cl - sa * sc * sl, cc * sl
  local ux, uy, uz = sa * sl - ca * sc * cl, -ca * sl - sa * sc * cl, cc * cl
  mt[1], mt[2], mt[3], mt[4] = fx, rx, ux, x
  mt[5], mt[6], mt[7], mt[8] = fy, ry, uy, y
  mt[9], mt[10], mt[11], mt[12] = fz, rz, uz, z
  return mt
end
local EJES = {{1.42, -1.0}, {1.42, 1.0}, {-1.42, -1.0}, {-1.42, 1.0}}
local ESC = 1.12                                       -- los coches, un pelín más grandes que en la realidad

local function pintaCoche(c, sh, soloSombra)
  local a, e = c.a, ESC
  local ca, sa = cos(a), sin(a)
  local cab, ala = c.cab, c.ala
  local base = c.z
  local M = C.MODELOS[c.mod]
  local mCoche = mCoches[c.mod]
  matriz(c.x, c.y, base + (c.cz + .02) * e, a, cab, ala)
  for i = 1, 11 do if i % 4 ~= 0 then mt[i] = mt[i] * e end end
  sh:send('modelo', mt)
  if not soloSombra then
    sh:send('c1', c.p.c1); sh:send('c2', c.p.c2)
    sh:send('destello', (c.freno > 0) and 3 or 0)
    mCoche:setTexture(placas[c.id])
  end
  lg.draw(mCoche)
  for i = 1, 4 do
    local r, an, sep = M.rd, M.ad, M.sd
    if i > 2 then r, an, sep = M.rt, M.at, M.st end
    local lx, ly = EJES[i][1] * e, EJES[i][2] * e * sep
    local x, y = c.x + ca * lx - sa * ly, c.y + sa * lx + ca * ly
    local z = base + lx * cab + ly * ala
    local s = c.vitrina and base or P.altura(x, y)
    if c.aire > 0 then z = max(s, z - .16) else z = max(s - .02, min(z + .22, s)) end
    local giro = i < 3 and a + c.dir * .48 or a
    -- la rueda gira sobre su eje: cabeceo = -giroR
    matriz(x, y, z + .56 * e * r, giro, -c.giroR / r, 0)
    for k = 1, 11 do local q = k % 4; if q ~= 0 then mt[k] = mt[k] * e * (q == 2 and an or r) end end
    sh:send('modelo', mt)
    lg.draw(mRueda)
  end
end

-- Roderas ------------------------------------------------------------------
local marcas, nm, tm = {}, 0, 0
function Mu.limpia()
  lg.setCanvas(lRodera); lg.clear(0, 0, 0, 1); lg.setCanvas()
  nm = 0; Mu.polvo = {}
end
local ek = RW / P.lista[1].ancho
function Mu.rodera(c)
  local ca, sa = cos(c.a), sin(c.a)
  for i = 3, 4 do
    local lx, ly = EJES[i][1] * ESC, EJES[i][2] * ESC
    local x, y = c.x + ca * lx - sa * ly, c.y + sa * lx + ca * ly
    local q = c['m' .. i]
    if not q then q = {}; c['m' .. i] = q end
    if c.aire <= 0 and q[1] then
      local dx, dy = x - q[1], y - q[2]
      local d2 = dx * dx + dy * dy
      if d2 > .16 and d2 < 16 then
        nm = nm + 1
        local m = marcas[nm] or {}
        marcas[nm] = m
        m[1], m[2], m[3], m[4], m[5] = q[1] * ek, q[2] * ek, x * ek, y * ek, min(.75, .26 + c.desl * .06)
        q[1], q[2] = x, y
      elseif d2 >= 16 then q[1], q[2] = x, y end
    else q[1], q[2] = x, y end
    if c.aire > 0 then q[1] = nil end
  end
end

-- Polvo y salpicaduras -----------------------------------------------------
function Mu.particula(tipo, x, y, z, vx, vy, vz, r, vida, col, alfa, crece)
  local L = Mu.polvo
  if #L > 620 then return end
  L[#L + 1] = {k = tipo, x = x, y = y, z = z, vx = vx, vy = vy, vz = vz, r = r, t = 0, vida = vida, c = col, al = alfa or .5, cr = crece or 0, g = rnd() * 6.28, vg = (rnd() - .5) * 1.6}
end
local part = Mu.particula
function Mu.polvareda(c, dt)
  local v = sqrt(c.vx * c.vx + c.vy * c.vy)
  if c.aire > 0 or v < 2.5 or c.suelo == 3 then return end
  local ca, sa = cos(c.a), sin(c.a)
  c.pp = (c.pp or 0) + dt * (v * 1.0 + c.desl * 3 + (c.nitro > 0 and 14 or 0) + ((c.gas > 0 and v < 12) and 12 or 0))
  while c.pp > 1 do
    c.pp = c.pp - 1
    local l = rnd() < .5 and -1 or 1
    local x, y = c.x - ca * 1.8 - sa * l * 1.0, c.y - sa * 1.8 + ca * l * 1.0
    if c.suelo == 2 then
      part(2, x, y, c.z + .2, c.vx * .35 + (rnd() - .5) * 6, c.vy * .35 + (rnd() - .5) * 6, 3 + rnd() * 4, .10 + rnd() * .13, .7, BARRO, .95)
      part(1, x, y, c.z + .3, c.vx * .2, c.vy * .2, 1.6, .7, .5, {.78, .72, .64}, .35, 2.4)
    else
      part(1, x + (rnd() - .5) * .5, y + (rnd() - .5) * .5, c.z + .25, c.vx * .12 + (rnd() - .5) * 1.6, c.vy * .12 + (rnd() - .5) * 1.6, .7 + rnd() * .9,
        .6 + rnd() * .4, 1.0 + rnd() * .9, c.suelo == 1 and SUELO or TIERRA, (D.clima == 'lluvia' and .55 or 1) * min(.75, .34 + v * .010 + c.desl * .04), 2.0 + rnd() * 1.6 + c.desl * .08)
      if rnd() < .22 + c.desl * .03 then
        part(2, x, y, c.z + .15, -ca * 3 + (rnd() - .5) * 5 + c.vx * .4, -sa * 3 + (rnd() - .5) * 5 + c.vy * .4, 2 + rnd() * 3.4, .05 + rnd() * .08, .8, SUELO, 1)
      end
    end
  end
end
function Mu.estalla(c, t, v)
  if t == 'cae' then
    for i = 1, min(26, 6 + v * 1.6) do
      local a = rnd() * 6.28
      part(1, c.x + cos(a) * 1.3, c.y + sin(a) * 1.3, c.z + .2, cos(a) * (2 + rnd() * 4) + c.vx * .35, sin(a) * (2 + rnd() * 4) + c.vy * .35, .8 + rnd(), .7, .9 + rnd() * .5, TIERRA, .5, 2.2)
    end
  elseif t == 'agua' then
    for i = 1, 34 do
      local a = rnd() * 6.28; local q = 2 + rnd() * 5
      part(2, c.x + cos(a), c.y + sin(a), c.z + .2, cos(a) * q + c.vx * .5, sin(a) * q + c.vy * .5, 3 + rnd() * 6, .09 + rnd() * .16, 1, i % 3 == 0 and {.80, .76, .70} or BARRO, .95)
    end
  elseif t == 'golpe' then
    for i = 1, 10 do
      local a = rnd() * 6.28
      part(1, c.x + cos(a), c.y + sin(a), c.z + .6, cos(a) * 3 + c.vx * .4, sin(a) * 3 + c.vy * .4, 1, .5, .6, TIERRA, .45, 2)
      if i < 7 then part(2, c.x, c.y, c.z + 1, cos(a) * 7, sin(a) * 7, 3 + rnd() * 3, .05, .5, {1, .85, .4}, 1) end
    end
  end
end
function Mu.mueve(dt)
  local L, n = Mu.polvo, 0
  for i = 1, #L do
    local p = L[i]
    p.t = p.t + dt
    if p.t < p.vida then
      if p.k == 1 then
        local f = 1 - 1.8 * dt
        p.vx, p.vy, p.vz = p.vx * f + .8 * dt, p.vy * f, p.vz * f
        p.r = p.r + p.cr * dt * (1 - p.t / p.vida * .6)
        p.g = p.g + p.vg * dt
      else p.vz = p.vz - 15 * dt end
      p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
      n = n + 1; L[n] = p
    end
  end
  for i = n + 1, #L do L[i] = nil end
end

-- Dibujo -------------------------------------------------------------------
local ID = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}
local cuadro = 0
function Mu.dibuja(t)
  local w, h = lg.getDimensions()
  local k = lg.getDPIScale()
  local pw, ph = floor(w * k), floor(h * k)
  local e = min(1, 1500 / ph)                          -- techo de resolución
  pw, ph = floor(pw * e), floor(ph * e)
  if pw ~= lw or ph ~= lh then
    lw, lh = pw, ph
    if lienzo then lienzo:release(); fondo:release() end
    local ms = min(4, lg.getSystemLimits().canvasmsaa)
    local fm = lg.getCanvasFormats(false)
    local prof = fm.depth24 and 'depth24' or fm.depth32f and 'depth32f' or fm.depth24stencil8 and 'depth24stencil8' or 'depth16'
    lienzo = lg.newCanvas(pw, ph, {dpiscale = 1, msaa = ms})
    fondo = lg.newCanvas(pw, ph, {dpiscale = 1, msaa = ms, format = prof, readable = false})
  end
  camara(pw, ph)
  cuadro = cuadro + 1
  lg.push('all'); lg.origin(); lg.setColor(1, 1, 1)
  -- roderas nuevas, de tres en tres cuadros
  if nm > 0 and cuadro % 3 == 0 then
    lg.setCanvas(lRodera); lg.setLineStyle('smooth'); lg.setLineWidth(3.4)
    for i = 1, nm do local m = marcas[i]; lg.setColor(1, 1, 1, m[5]); lg.line(m[1], m[2], m[3], m[4]) end
    nm = 0; lg.setColor(1, 1, 1)
  end
  -- sombras de los coches
  local sx, sy = cam.x, cam.y
  local S = D.sol
  lg.setCanvas(lSombra); lg.clear(0, 0, 0, 1); lg.setShader(sS); lg.setBlendMode('replace')
  sS:send('zv', {sx, sy, -S[1] / S[3], -S[2] / S[3]})
  for _, c in ipairs(C.coches) do
    if abs(c.x - sx) < LADO * .55 and abs(c.y - sy) < LADO * .55 then
      local hs = c.hsuelo or c.z
      sS:send('suelo', {c.x, c.y, hs, 1 / LADO})
      sS:send('rumbo', {(P.altura(c.x + 1.2, c.y) - P.altura(c.x - 1.2, c.y)) / 2.4, (P.altura(c.x, c.y + 1.2) - P.altura(c.x, c.y - 1.2)) / 2.4})
      pintaCoche(c, sS, true)
    end
  end
  -- faros: en el canal verde del mismo lienzo
  if D.noche then
    lg.setShader(); lg.setBlendMode('add')
    lg.push(); lg.translate(RS / 2, RS / 2); lg.scale(RS / LADO); lg.translate(-sx, -sy)
    for _, c in ipairs(C.coches) do
      if abs(c.x - sx) < LADO * .7 and abs(c.y - sy) < LADO * .7 then
        lg.setColor(1, c == C.yo and .95 or .6, 1)
        lg.draw(haz, c.x + cos(c.a) * 2.4, c.y + sin(c.a) * 2.4, c.a, 26 / 128, 21 / 128, 0, 64)
      end
    end
    lg.pop(); lg.setColor(1, 1, 1)
  end
  lg.setBlendMode('replace')
  -- mundo
  lg.setCanvas{lienzo, depthstencil = fondo}
  local fo = D.luz.fondo; lg.clear(fo[1], fo[2], fo[3], 1, true, 1)
  lg.setDepthMode('lequal', true)
  lg.setShader(sT)
  sT:send('vp', vp); sT:send('ojo', {ex, ey, ez}); sT:send('t', t % 1000)
  sT:send('zs', {sx, sy, 1 / LADO, 0}); sT:send('tSombra', lSombra); sT:send('tRodera', lRodera)
  local r = D.losa * .75
  sO:send('zs', {sx, sy, 1 / LADO, 0}); sO:send('tSombra', lSombra)
  sO:send('vp', vp); sO:send('ojo', {ex, ey, ez}); sO:send('reloj', t % 1000); sO:send('vivo', 1); sO:send('modelo', ID)
  sO:send('c1', {1, 1, 1}); sO:send('c2', {1, 1, 1}); sO:send('sombraP', 1); sO:send('destello', 0)
  for i, l in ipairs(losas) do
    l.v = visible(l.x, l.y, l.z + 2, r + 6)
    if l.v then lg.draw(l.m) end
  end
  lg.setShader(sO)
  for i, l in ipairs(losas) do
    local q = D.losas[i]
    if l.v and q[2] > q[1] then deco:setDrawRange(q[1] * 3 + 1, (q[2] - q[1]) * 3); lg.draw(deco) end
  end
  sO:send('vivo', 0)
  for _, c in ipairs(C.coches) do
    if visible(c.x, c.y, c.z, 4) then pintaCoche(c, sO) end
  end
  lg.setCanvas(); lg.setDepthMode(); lg.setShader()
  -- a la pantalla
  lg.setShader(sA); sA:send('inv', {1 / (w * k), 1 / (h * k)}); lg.setBlendMode('replace', 'premultiplied')
  lienzo:setFilter('linear', 'linear')
  lg.draw(lienzo, 0, 0, 0, w / pw, h / ph)
  lg.setShader(); lg.setBlendMode('alpha')
  -- botellas, llamas y polvo
  Mu.botellas(w, h, t)
  loteP:clear()
  local yo = not C.demo and C.yo
  local osc = D.noche and .62 or 1
  for _, p in ipairs(Mu.polvo) do
    local X, Y, d = Mu.proyecta(p.x, p.y, p.z)
    if X and X > -.1 and X < 1.1 and Y > -.1 and Y < 1.1 then
      local s = p.r * kx * w * .5 / d
      local f = p.t / p.vida
      local c = p.c
      if p.k == 1 then
        local al = p.al * min(1, p.t * 9) * (1 - f)
        if yo then                                     -- el polvo ajeno no tapa tu coche
          local dx, dy = p.x - yo.x, p.y - yo.y
          al = al * (.22 + .78 * min(1, max(0, (dx * dx + dy * dy - 5) / 14)))
        end
        loteP:setColor(c[1] * osc, c[2] * osc, c[3] * osc, al)
        loteP:add(qPolvo, X * w, Y * h, p.g, s / 58, s / 58, 64, 64)
      else
        loteP:setColor(c[1], c[2], c[3], p.al * min(1, (1 - f) * 3))
        loteP:add(qGota, X * w, Y * h, 0, s / 40, s / 40, 64, 64)
      end
    end
  end
  lg.setColor(1, 1, 1); lg.draw(loteP)
  if D.clima then Mu.clima(w, h, t) end
  lg.pop()
end

-- Un coche solo, girando despacio, para el menú (deja la imagen en un lienzo y la devuelve)
local vit, vitF
local expuesto = {id = 1, vitrina = true, x = 0, y = 0, z = 0, cz = 0, cab = 0, ala = 0, aire = 0, dir = .5, giroR = 0, freno = 0}
function Mu.vitrina(mod, id, t, a)
  if not vit then
    local ms = min(4, lg.getSystemLimits().canvasmsaa)
    vit = lg.newCanvas(660, 480, {dpiscale = 1, msaa = ms})
    vitF = lg.newCanvas(660, 480, {dpiscale = 1, msaa = ms, format = fondo:getFormat(), readable = false})
  end
  local c = expuesto
  c.mod, c.id, c.p, c.a = mod, id, C.PILOTOS[id], a or t * .6
  local s = {cam.x, cam.y, cam.z, cam.rumbo, cam.incl, cam.dist, cam.temblor}
  cam.x, cam.y, cam.z, cam.rumbo, cam.incl, cam.dist, cam.temblor = 0, 0, .35, -pi / 2, math.rad(24), 12.2, 0
  camara(660, 480)
  lg.push('all'); lg.reset(); lg.setCanvas{vit, depthstencil = vitF}; lg.clear(0, 0, 0, 0, true, 1)
  lg.setDepthMode('lequal', true); lg.setBlendMode('replace'); lg.setShader(sO)
  sO:send('vp', vp); sO:send('ojo', {ex, ey, ez}); sO:send('vivo', 0); sO:send('sombraP', 1); sO:send('zs', {1e6, 1e6, 1, 0})
  sO:send('sol', {.42, .56, .714}); sO:send('cSol', {1.25, 1.12, .92}); sO:send('cSuelo', {.30, .24, .20}); sO:send('cCielo', {.46, .54, .66}); sO:send('noche', 0)
  pintaCoche(c, sO)
  sO:send('sol', D.sol); sO:send('cSol', D.luz.sol); sO:send('cSuelo', D.luz.suelo); sO:send('cCielo', D.luz.cielo); sO:send('noche', D.noche and 1 or 0)
  lg.pop()
  cam.x, cam.y, cam.z, cam.rumbo, cam.incl, cam.dist, cam.temblor = s[1], s[2], s[3], s[4], s[5], s[6], s[7]
  camara(lw, lh)
  return vit
end

-- lluvia o nieve por delante de la cámara; se desplaza con ella para que no parezca pegada
function Mu.clima(w, h, t)
  local ex_, ey_ = cam.x / 60, cam.y / 45
  if D.clima == 'lluvia' then
    lg.setLineWidth(max(1, h / 720)); lg.setColor(.82, .88, .95, .30)
    for i = 1, 170 do
      local q = copos[i]
      local v = 1.5 + q[3]
      local x, y = (q[1] - t * .12 * v - ex_ * q[3]) % 1.1 - .05, (q[2] + t * v - ey_ * q[3]) % 1.1 - .05
      local l = .05 * q[3]
      lg.line(x * w, y * h, (x + l * .08) * w, (y - l) * h)
    end
  else
    for i = 1, 200 do
      local q = copos[i]
      local x, y = (q[1] + sin(t * .7 + q[4]) * .02 - t * .03 - ex_ * q[3]) % 1.1 - .05, (q[2] + t * (.07 + .09 * q[3]) - ey_ * q[3]) % 1.1 - .05
      lg.setColor(1, 1, 1, .45 + .4 * q[3]); lg.circle('fill', x * w, y * h, (1.2 + 2.6 * q[3] ^ 2) * h / 720, 8)
    end
  end
end

-- botellas de nitro y llamas de los escapes, por encima del lienzo 3D
function Mu.botellas(w, h, t)
  for i, b in ipairs(C.botes or {}) do
    if b.t <= 0 then
      local X, Y, d = Mu.proyecta(b.x, b.y, b.z + 1.1 + sin(t * 3 + i) * .18)
      if X and X > -.1 and X < 1.1 and Y > -.1 and Y < 1.1 then
        local u = kx * w * .5 / d
        local x, y = X * w, Y * h
        local _, Y0 = Mu.proyecta(b.x, b.y, b.z)
        lg.setColor(0, 0, 0, .3); lg.ellipse('fill', x, Y0 * h, u * .8, u * .45)
        local pu = .5 + .5 * sin(t * 5 + i)
        lg.setColor(.3, .85, 1, .16 + .1 * pu); lg.circle('fill', x, y, u * (1.5 + .15 * pu))
        lg.setColor(.3, .85, 1, .8); lg.setLineWidth(u * .09); lg.circle('line', x, y, u * (1.4 + .12 * pu))
        lg.push(); lg.translate(x, y); lg.rotate(.38); lg.scale(u)
        lg.setColor(.05, .16, .34); lg.rectangle('fill', -.46, -.80, .92, 1.72, .3)
        lg.setColor(.10, .48, .95); lg.rectangle('fill', -.38, -.72, .76, 1.56, .25)
        lg.setColor(.45, .78, 1); lg.rectangle('fill', -.28, -.60, .16, 1.3, .08)
        lg.setColor(1, 1, 1); lg.rectangle('fill', -.38, -.12, .76, .46)
        lg.setColor(.95, .25, .12); lg.polygon('fill', .10, -.10, -.20, .14, -.02, .14, -.10, .32, .20, .08, .02, .08)
        lg.setColor(.75, .8, .86); lg.rectangle('fill', -.15, -1.02, .30, .26, .06)
        lg.pop()
      end
    end
  end
  lg.setBlendMode('add')
  for _, c in ipairs(C.coches) do
    if c.nitro > 0 then
      local ca, sa = cos(c.a), sin(c.a)
      for l = -1, 1, 2 do
        for k = 0, 5 do
          local q = 2.6 + k * .34 * (1 + rnd() * .35)
          local X, Y, d = Mu.proyecta(c.x - ca * q - sa * l * .52, c.y - sa * q + ca * l * .52, c.z + .55 + c.cab * -2.4)
          if X then
            local u = kx * w * .5 / d
            lg.setColor(k < 2 and .5 or 1, k < 2 and .7 or .5 - k * .05, k < 2 and 1 or .15, .55 - k * .07)
            lg.circle('fill', X * w, Y * h, u * (.42 - k * .05))
          end
        end
      end
    end
  end
  lg.setBlendMode('alpha')
end
return Mu
