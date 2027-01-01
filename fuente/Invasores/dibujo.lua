-- Dibujo del campo: fondo, criaturas animadas por sombreador, balas, chispas. Las medidas son las del campo (1280x720).
local J = require 'juego'
local D = { img = {}, comun = {}, mundos = {}, t = 0, sacude = 0, fogonazo = 0 }
local g = love.graphics
local sin, cos, min, max, pi, floor, abs = math.sin, math.cos, math.min, math.max, math.pi, math.floor, math.abs
local rnd = love.math.random
local chispas, anillos, textos, polvo = {}, {}, {}, {}
D.textos = textos

local SOMBRA = [[
extern number t; extern number modo; extern number golpe; extern number fuerza;
vec4 effect(vec4 c, Image tex, vec2 uv, vec2 sc) {
  vec2 p = uv; number d = abs(uv.x-0.5)*2.0;
  if (modo > 2.5) {                                   // jefe: aletas y tentáculos
    number a = smoothstep(0.45, 1.0, d); p.y += sin(t*3.0-d*2.5)*0.035*a;
    number k = smoothstep(0.70, 1.0, p.y); p.x += sin(p.y*24.0-t*3.0)*0.012*k;
  } else if (modo > 1.5) { p.y += sin(t*6.0-d*1.8)*0.07*d*d*fuerza; }          // alas
  else if (modo > 0.5) { number k = smoothstep(0.52, 1.0, p.y); p.x += sin(p.y*14.0-t*5.0)*0.032*k*fuerza; p.y += sin(t*5.0)*0.02*k; } // tentáculos
  vec4 q = Texel(tex, p); q.rgb = mix(q.rgb, vec3(1.0), golpe); return q*c;
}]]

local function pinta(n, f) local d = love.image.newImageData(n, n); local c = (n-1)/2
  d:mapPixel(function(x, y) local r = math.sqrt((x-c)^2+(y-c)^2)/(n/2); return 1, 1, 1, max(0, min(1, f(r))) end); return g.newImage(d) end
function D.carga()
  D.luz = pinta(96, function(r) return r < 1 and (1-r)^2.2 or 0 end)
  D.disco = pinta(64, function(r) return (1-r)*16 end)
  D.anillo = pinta(256, function(r) return r < .97 and math.exp(-((r-.88)/.045)^2)+.16*r^4 or 0 end)
  D.burbuja = pinta(256, function(r) return r < .985 and .1+.85*r^9 or max(0, (1-r)*60) end)
  D.sh = g.newShader(SOMBRA)
  for _, n in ipairs{ 'nave', 'nave2', 'misil', 'm_doble', 'm_laser', 'm_misil', 'm_escudo', 'm_bomba', 'm_vida' } do D.comun[n] = g.newImage('img/'..n..'.png', { mipmaps = true }) end
  D.comun.pez = g.newImage('img/arrecife/pez.png', { mipmaps = true })
  D.mundo('arrecife'); D.tit = D.img
  for i = 1, 70 do polvo[i] = { x = rnd()*1500, y = rnd()*900, z = .25+rnd()*.75, f = rnd()*6.28 } end
end
local LETRAS = { arrecife = { 'medusa', 'raya', 'cangrejo', 'erizo', 'nautilus' }, cementerio = { 'm', 'r', 'c', 'x', 'f' }, luna = { 'm', 'r', 'c', 'e', 'k' }, colmena = { 'm', 'r', 's', 'q', 'n' }, estrella = { 'm', 'r', 'l', 'x', 'n' } }
function D.mundo(id)                                 -- las imágenes de cada mundo se cargan al entrar en él por primera vez
  local q = D.mundos[id]
  if not q then local function im(n) return g.newImage('img/'..id..'/'..n, { mipmaps = true }) end
    q = { img = setmetatable({}, { __index = D.comun }), fondo = im'fondo.jpg', coral = love.image.newImageData(id == 'arrecife' and 'img/coral.png' or 'img/'..id..'/escudo.png') }; D.mundos[id] = q
    for _, n in ipairs(LETRAS[id]) do q.img[n] = im(n..'.png') end; q.img.jefe, q.img.pinza = im'jefe.png', im'pinza.png' end
  D.id, D.img, D.fondo, D.coral = id, q.img, q.fondo, q.coral
end
function D.limpia() chispas, anillos = {}, {}; for i = #textos, 1, -1 do textos[i] = nil end; D.sacude, D.fogonazo, D.frena = 0, 0, 0 end

local function pon(im, x, y, ancho, ang, sx, sy) local k = ancho/im:getWidth(); g.draw(im, x, y, ang or 0, k*(sx or 1), k*(sy or 1), im:getWidth()/2, im:getHeight()/2) end
D.pon = pon
local function luz(x, y, r, c, a) g.setColor(c[1], c[2], c[3], a or 1); g.draw(D.luz, x, y, 0, r/48, r/48, 48, 48) end
D.luzEn = luz

---------------------------------------------------------------- chispas
local function chispa(x, y, c, n, v, vida, tam)
  for _ = 1, n do if #chispas > 420 then return end; local a, q = rnd()*2*pi, (rnd()^.6)*v; chispas[#chispas+1] = { x = x, y = y, vx = cos(a)*q, vy = sin(a)*q, t = 0, vida = vida*(.5+rnd()*.7), c = c, tam = tam*(.5+rnd()) } end
end
local function anillo(x, y, r, vida, c) anillos[#anillos+1] = { x = x, y = y, r = r, t = 0, vida = vida, c = c } end
local function texto(s, x, y, tam, c, vida) if #textos > 24 then table.remove(textos, 1) end; textos[#textos+1] = { s = s, x = max(60, min(1220, x)), y = y, tam = tam, c = c, t = 0, vida = vida or .8 } end
D.texto = texto
local BLANCO, FUEGO, AGUA = { 1, 1, 1 }, { 1, .6, .25 }, { .4, .95, 1 }
local NOMBRES = { doble = 'Disparo doble', laser = 'Láser', misil = 'Misiles', escudo = 'Escudo', bomba = '+1 bomba', vida = '+1 vida', rescate = '¡Rescate!' }
D.COLOR = { { .5, .95, 1 }, { 1, .72, .3 } }                 -- color de cada jugador
function D.aviso(a)
  local t, x, y = a.t, a.x, a.y
  if t == 'muere' then local c = a.a.color; chispa(x, y, c, 16, 330, .6, 9); chispa(x, y, BLANCO, 5, 190, .35, 7); anillo(x, y, a.a.ancho*.95, .32, c); D.sacude = max(D.sacude, 2.5)
  elseif t == 'toque' then chispa(x, y, a.a, 4, 200, .3, 6)
  elseif t == 'coraza' then chispa(x, y, { .6, .9, 1 }, 4, 240, .25, 6)
  elseif t == 'rompe' then chispa(x, y, { .6, .9, 1 }, 18, 380, .5, 8); anillo(x, y, 90, .35, { .6, .9, 1 })
  elseif t == 'coral' then chispa(x, y, J.M.roca, 6, 170, .45, 7)
  elseif t == 'puntos' then texto(tostring(a.a), x, y-26, a.a >= 500 and 40 or 20, { 1, .92, .55 }, a.a >= 500 and 1.4 or .7)
  elseif t == 'mult' then texto('Puntos x'..a.a, x, y-54, 32, { .5, 1, .85 }, 1.1)
  elseif t == 'mejora' then anillo(x, y, 120, .4, AGUA); chispa(x, y, AGUA, 14, 260, .5, 8); texto(NOMBRES[a.a], x, y-50, 28, BLANCO, 1.1)
  elseif t == 'herido' or t == 'perdido' then chispa(x, y, FUEGO, 34, 460, .8, 12); chispa(x, y, BLANCO, 10, 260, .5, 9); anillo(x, y, 260, .5, FUEGO); D.sacude = 16; if not (a.a and J.naves[2] and J.eligio) or a.a == J.nave.i then D.fogonazo = .45; D.rojo = true end
  elseif t == 'apunta' then anillo(x, y, 60, .5, { .4, 1, .45 }); anillo(x, y, 30, .55, BLANCO)
  elseif t == 'hielo' then chispa(x, y, { .5, 1, .95 }, 5, 130, .4, 6)
  elseif t == 'sinescudo' then chispa(x, y, { .5, 1, .7 }, 22, 380, .6, 9); anillo(x, y, 170, .4, { .5, 1, .7 }); D.sacude = 8
  elseif t == 'vuelve' then anillo(x, y, 240, .5, D.COLOR[a.a] or AGUA); chispa(x, y, D.COLOR[a.a] or AGUA, 26, 380, .7, 10)
  elseif t == 'estalla' then chispa(x, y, FUEGO, 20, 420, .7, 14); chispa(x, y, { 1, .4, .75 }, 10, 300, .7, 10); anillo(x, y, 170, .4, FUEGO); D.sacude = max(D.sacude, 9)
  elseif t == 'bomba' then anillo(x, y, 1100, .8, AGUA); anillo(x, y, 700, .6, BLANCO); chispa(x, y, AGUA, 50, 900, .8, 13); D.sacude = 18; D.fogonazo = .55; D.rojo = false
  elseif t == 'jefe' then D.sacude = 22; D.fogonazo = .8; D.rojo = false; anillo(x, y, 900, .9, FUEGO)
  elseif t == 'rugido' then D.sacude = 14; anillo(x, y+60, 800, .8, { 1, .35, .7 })
  elseif t == 'golpazo' then chispa(x, y, { .4, 1, .95 }, 22, 420, .6, 11); D.sacude = 14
  elseif t == 'ganado' then for i = 1, 5 do chispa(200+i*150, 160+rnd()*220, ({ AGUA, FUEGO, { 1, .4, .8 }, { .6, 1, .4 }, { 1, .9, .4 } })[i], 26, 460, 1.3, 10) end end
end
function D.pasa(dt)
  D.t = D.t+dt; D.sacude = max(0, D.sacude-dt*36); D.fogonazo = max(0, D.fogonazo-dt*1.6)
  for i = #chispas, 1, -1 do local c = chispas[i]; c.t = c.t+dt; if c.t > c.vida then chispas[i] = chispas[#chispas]; chispas[#chispas] = nil else local f = 1-2.6*dt; c.vx, c.vy = c.vx*f, c.vy*f+50*dt; c.x, c.y = c.x+c.vx*dt, c.y+c.vy*dt end end
  for i = #anillos, 1, -1 do local a = anillos[i]; a.t = a.t+dt; if a.t > a.vida then table.remove(anillos, i) end end
  for i = #textos, 1, -1 do local a = textos[i]; a.t = a.t+dt; if a.t > a.vida then table.remove(textos, i) end end
end

---------------------------------------------------------------- fondo (llena toda la pantalla, también fuera del campo)
function D.dibujaFondo(w, h, desvio, tinte, espejo, oscuro)
  local im = D.fondo; local k = max(w/im:getWidth(), h/im:getHeight())*1.07
  local t, o = tinte or { 1, 1, 1 }, oscuro or .82
  g.setColor(t[1]*o, t[2]*o, t[3]*o)
  g.draw(im, w/2-(desvio or 0)*w*.022, h/2+sin(D.t*.21)*h*.012, 0, espejo and -k or k, k, im:getWidth()/2, im:getHeight()/2)
  g.setBlendMode('add')
  local e = max(w/1500, h/900)
  for _, p in ipairs(polvo) do                        -- plancton que cae despacio: da sensación de avanzar
    local y = (p.y+D.t*34*p.z)%900; local x = (p.x+sin(D.t*.5+p.f)*18-(desvio or 0)*60*p.z)%1500
    luz(x*e, y*e, (5+7*p.z)*e, p.f > 4 and { 1, .5, .9 } or { .45, .85, 1 }, (.25+.45*p.z)*(.6+.4*sin(D.t*1.7+p.f)))
  end
  g.setBlendMode('alpha')
end

---------------------------------------------------------------- criaturas
function D.criatura(modo, im, x, y, ancho, fase, golpe, ang, fuerza, alfa)
  local s = D.sh; g.setShader(s)
  s:send('t', (D.t+(fase or 0))%(2*pi)); s:send('modo', modo or 0); s:send('golpe', min(1, golpe or 0)*.75); s:send('fuerza', fuerza or 1)
  local p = sin(D.t*5+(fase or 0))*.035
  g.setColor(1, 1, 1, alfa or 1); pon(im, x, y, ancho*1.2, ang or 0, 1+p, 1-p); g.setShader()
end
local function dibujaEnemigos()
  g.setBlendMode('add')
  for _, e in ipairs(J.enemigos) do luz(e.x, e.y, e.tp.ancho*.85, e.tp.color, J.espectro(e) and .1 or .3); local q = J.rayoDe(e); if q then luz(e.x, e.y+20, q == 'fuego' and 110 or 80, { 1, .8, .4 }, .8) end end
  g.setBlendMode('alpha')
  for _, e in ipairs(J.enemigos) do
    local ang = e.incl or 0; if e.tp.gira and e.k ~= 'i' then ang = ang+sin(D.t*1.6+e.fase)*.35 elseif e.k == 'i' then ang = e.ang elseif e.k == 'c' then ang = ang+sin(D.t*4+e.fase)*.05 end
    D.criatura(e.tp.anim, D.img[e.tp.n], e.x, e.y, e.tp.ancho, e.fase, e.golpe, ang, e.st == 'pica' and 1.7 or 1, J.espectro(e) and .22+.06*sin(D.t*9) or 1)
    if e.esc > 0 then local q = e.esc/e.escMax
      g.setBlendMode('add'); g.setColor(.45, .85, 1, .35+.4*q+.4*e.golpe); local r = (e.tp.ancho*.66+sin(D.t*3+e.fase)*2)/128; g.draw(D.burbuja, e.x, e.y, 0, r, r, 128, 128); g.setBlendMode('alpha') end
  end
end
local function dibujaJefe()
  local b = J.jefe; if not b then return end
  local a = b.at; local tiembla = b.muere and 5 or a and ((a.q == 'rayo' or a.q == 'barrido') and a.t < 1.3 or a.q == 'embestida' and a.t < 1) and 2 or 0; local lz = J.M.jefe.luz
  local x, y = b.x+(rnd()-.5)*tiembla*2, b.y+(rnd()-.5)*tiembla*2
  g.setBlendMode('add'); luz(x, y, 430, D.id == 'arrecife' and { .75, .2, .7 } or lz, D.id == 'arrecife' and .32 or .2); g.setBlendMode('alpha')
  if a and a.q == 'embestida' and a.t < 1.2 and a.x then g.setBlendMode('add'); g.setColor(1, .25, .3, .14+.1*sin(D.t*22)); g.rectangle('fill', a.x-180, 250, 360, 470); g.setBlendMode('alpha') end
  local s = D.sh; g.setShader(s); s:send('t', D.t%(2*pi)); s:send('modo', 3); s:send('golpe', b.golpe*.1); s:send('fuerza', 1)
  local f = b.fase == 3 and .72+.12*sin(D.t*7) or 1; local p = sin(D.t*2)*.012
  if b.muere then g.setColor(1, 1, 1, max(0, 1-(b.muere-2)/1)) else g.setColor(1, f, f) end
  pon(D.img.jefe, x, y, 664, sin(D.t*.9)*.02, 1+p, 1-p); g.setShader()
  g.setBlendMode('add'); luz(x, y+J.OJO, 95+8*sin(D.t*4), lz, .35+.6*b.golpe)
  if a and (a.q == 'abanico' or a.q == 'cria' or a.q == 'minas') then luz(x, y+60, 150, { 1, .25, .8 }, .5+.3*sin(a.t*14)) end
  if a and (a.q == 'rayo' or a.q == 'barrido' or a.q == 'anillo') then luz(x, y+J.OJO, 130+min(1.3, a.t)*90, D.id == 'arrecife' and { 1, .75, .35 } or lz, .9) end
  g.setBlendMode('alpha')
  for _, p in ipairs(b.pinzas) do if p.vida > 0 and not b.muere then
    if p.st == 'apunta' then g.setBlendMode('add'); g.setColor(1, .25, .35, .16+.12*sin(D.t*22)); g.rectangle('fill', p.dx-70, 300, 140, 420); g.setBlendMode('alpha') end
    g.setShader(s); s:send('modo', 0); s:send('golpe', p.golpe*.5); g.setColor(1, 1, 1)
    local abre = p.st == 'baja' and 0 or sin(D.t*2.4+p.s)*.07; pon(D.img.pinza, p.x, p.y, 205, p.s*abre, -p.s, 1); g.setShader() end end
end
local function haz(x0, y0, x1, y1, medio, c, on, t)    -- de aviso, una línea que parpadea; encendido, un chorro de luz
  local ang, L = math.atan2(y1-y0, x1-x0), math.sqrt((x1-x0)^2+(y1-y0)^2)
  g.push(); g.translate(x0, y0); g.rotate(ang)
  if not on then g.setColor(c[1], c[2], c[3], .35+.3*sin(t*34)); g.rectangle('fill', 0, -2, L, 4)
  else for i = 1, 14 do local q = medio*(1-i*.0656)*(1+.05*sin(D.t*40+i*.4)); local b = i/14; g.setColor(c[1]+(1-c[1])*b, c[2]+(1-c[2])*b, c[3]+(1-c[3])*b, .05+i*.018); g.rectangle('fill', 0, -q, L, q*2) end end
  g.pop()
end
local function rayo()
  g.setBlendMode('add')
  for _, e in ipairs(J.enemigos) do local q = J.rayoDe(e); if q then haz(e.x, e.y+34, e.x, 740, 22, { 1, .6, .2 }, q == 'fuego', D.t); if q == 'fuego' then luz(e.x, J.YNAVE+40, 70, { 1, .7, .3 }, .8) end end end
  local b = J.jefe; local a = b and not b.muere and b.at
  if a and (a.q == 'rayo' or a.q == 'barrido') and a.x then
    local c = D.id == 'arrecife' and { 1, .35, .15 } or J.M.jefe.luz
    haz(b.x, b.y+J.OJO, a.x, 740, 64, c, a.on, a.t); if a.on then luz(a.x, J.YNAVE+30, 150, c, .9) end end
  g.setBlendMode('alpha')
end

---------------------------------------------------------------- mi nave
function D.nave(x, y, ancho, vx, escudo, cual)
  local ang = max(-.22, min(.22, (vx or 0)*.0004)); local k = ancho/100
  local c = cual == 2 and { 1, .6, .25 } or { .35, .8, 1 }
  g.setBlendMode('add'); luz(x, y+8*k, 90*k, c, .3)
  for s = -1, 1, 2 do local l = 1+.25*sin(D.t*47+s)+.15*sin(D.t*31)
    g.push(); g.translate(x, y); g.rotate(ang); g.setColor(c[1], c[2], c[3], .8); g.draw(D.luz, s*13*k, 60*k, 0, .2*k, .62*k*l, 48, 34); g.setColor(1, 1, 1, .9); g.draw(D.luz, s*13*k, 54*k, 0, .1*k, .34*k*l, 48, 34); g.pop() end
  g.setBlendMode('alpha'); g.setColor(1, 1, 1); pon(cual == 2 and D.img.nave2 or D.img.nave, x, y, ancho*1.08, ang, 1-abs(ang)*.7, 1)
  if escudo then g.setBlendMode('add'); g.setColor(.4, 1, .65, .75+.15*sin(D.t*5)); local r = 74*k/128; g.draw(D.burbuja, x, y, 0, r, r, 128, 128); g.setBlendMode('alpha') end
end

---------------------------------------------------------------- todo el campo
local COLBALA = { gota = { 1, .3, .6 }, tinta = { .72, .4, 1 }, espina = { .4, 1, .6 }, hielo = { .35, .9, 1 }, aguijon = { .35, 1, .3 }, brasa = { 1, .5, .15 }, plasma = { .45, .6, 1 } }
function D.campo()
  for _, c in ipairs(J.corales) do
    if not c.img then c.img = g.newImage(c.datos); c.sucio = false elseif c.sucio then c.img:replacePixels(c.datos); c.sucio = false end
    g.setColor(1, 1, 1); g.draw(c.img, c.x, c.y, 0, c.w/c.iw, c.h/c.ih)
  end
  dibujaJefe()
  -- mis disparos
  g.setBlendMode('add')
  for _, s in ipairs(J.tiros) do
    if s.misil then luz(s.x-s.vx*.03, s.y-s.vy*.03, 22, FUEGO, .9)
    elseif s.laser then local o = s.n.i == 2; luz(s.x, s.y, 40, o and { 1, .5, .15 } or { 1, .3, .95 }, .5); g.setColor(1, o and .55 or .35, o and .15 or .95, .75); g.rectangle('fill', s.x-s.g/2, s.y-34, s.g, 78, s.g/2); g.setColor(1, 1, 1, .9); g.rectangle('fill', s.x-s.g/5, s.y-30, s.g/2.5, 70, 1)
    else local o = s.n.i == 2; luz(s.x, s.y, 24, o and { 1, .6, .15 } or { .2, .8, 1 }, .7); g.setColor(o and 1 or .6, o and .85 or 1, o and .45 or 1); g.draw(D.disco, s.x, s.y, math.atan2(s.vy, s.vx), 30/64, 8/64, 32, 32) end
  end
  g.setBlendMode('alpha'); g.setColor(1, 1, 1)
  for _, s in ipairs(J.tiros) do if s.misil then pon(D.img.misil, s.x, s.y, 20, math.atan2(s.vy, s.vx)+pi/2) end end
  dibujaEnemigos(); rayo()
  for _, m in ipairs(J.mejoras) do g.setBlendMode('add'); luz(m.x, m.y, 74, { .6, .9, 1 }, .45); g.setBlendMode('alpha'); g.setColor(1, 1, 1)
    if m.q ~= 'rescate' then pon(D.img['m_'..m.q], m.x, m.y, 66+3*sin(m.t*6))
    else local q = 1; for _, n in ipairs(J.naves) do if n.caida then q = n.i end end
      pon(q == 2 and D.img.nave2 or D.img.nave, m.x, m.y, 48); g.setBlendMode('add'); local c = D.COLOR[q]; g.setColor(c[1], c[2], c[3]); local r = (46+4*sin(m.t*6))/128; g.draw(D.burbuja, m.x, m.y, 0, r, r, 128, 128); g.setBlendMode('alpha') end end
  for i = 1, #J.naves do local n = J.naves[i]; if i == 1 and J.naves[2] and n == J.nave then n = J.naves[2] elseif i == 2 and J.nave == J.naves[1] then n = J.nave end   -- la mía, encima
    if not n.caida and not (n.inv > 0 and n.golpes > 0 and floor(n.inv*12)%2 == 0) then
    D.nave(n.x, J.YNAVE-(J.fin == 'ganado' and max(0, J.tfin-.7)^2*700 or 0), 100, n.vx, n.escudo, n.i) end end
  g.setBlendMode('add')
  for _, b in ipairs(J.balas) do luz(b.x, b.y, 27, COLBALA[b.tipo], .8) end
  g.setBlendMode('alpha')
  for _, b in ipairs(J.balas) do local c = COLBALA[b.tipo]; local r = b.r*(1+.12*sin(b.t*16)); g.setColor(c); g.draw(D.disco, b.x, b.y, 0, r/28, r/28, 32, 32); g.setColor(1, 1, 1); g.draw(D.disco, b.x, b.y, 0, r/50, r/50, 32, 32) end
  g.setBlendMode('add')
  for _, a in ipairs(anillos) do local q = a.t/a.vida; local r = a.r*(1-(1-q)^2.4)/112; g.setColor(a.c[1], a.c[2], a.c[3], (1-q)*.8); g.draw(D.anillo, a.x, a.y, 0, r, r, 128, 128) end
  for _, c in ipairs(chispas) do local q = 1-c.t/c.vida; luz(c.x, c.y, c.tam*(1+q)*1.3, c.c, q) end
  g.setBlendMode('alpha')
end
return D
