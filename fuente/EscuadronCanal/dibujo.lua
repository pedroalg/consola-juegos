-- Dibujo del campo (1280x720): cielo, mar, barcos, aviones con hélice, explosiones. Lo que se sale por los lados también se ve en pantallas anchas.
local J = require 'juego'
local D = { img = {}, t = 0, sacude = 0, fogonazo = 0 }
local g = love.graphics
local sin, cos, min, max, pi, floor, abs = math.sin, math.cos, math.min, math.max, math.pi, math.floor, math.abs
local rnd = love.math.random
local humos, chispas, anillos, textos, restos, senales, nubes = {}, {}, {}, {}, {}, {}, {}
D.textos = textos
D.COLOR = { { .68, .82, .9 }, { .86, .78, .5 } }

local function pinta(w, h, f) local d = love.image.newImageData(w, h); d:mapPixel(function(x, y) return f(x, y) end); local i = g.newImage(d, { mipmaps = true }); return i end
local function radial(n, f) local c = (n-1)/2; return pinta(n, n, function(x, y) return 1, 1, 1, max(0, min(1, f(math.sqrt((x-c)^2+(y-c)^2)/(n/2), x, y))) end) end
function D.carga()
  D.luz = radial(96, function(r) return r < 1 and (1-r)^2 or 0 end)
  D.disco = radial(64, function(r) return (1-r)*16 end)
  D.anillo = radial(256, function(r) return r < .97 and math.exp(-((r-.88)/.05)^2)+.12*r^4 or 0 end)
  local ruido = love.math.noise
  D.humo = pinta(128, 128, function(x, y) local dx, dy = (x-63.5)/64, (y-63.5)/64; local r = math.sqrt(dx*dx+dy*dy); local q = ruido(x/21, y/21, 3)*.55+ruido(x/9, y/9, 8)*.25
    local a = max(0, min(1, (1-r-q*.42)*4)); local l = .72+.28*max(-1, min(1, (-dx*.5-dy)*.9+(q-.4)*.9)); return l, l, l, a end)
  D.olas = pinta(512, 128, function(x, y) local a = x/512*2*pi; local q = ruido(cos(a)*2.2+9, sin(a)*2.2+9, y/3.2)*.6+ruido(cos(a)*6+30, sin(a)*6+30, y/2)*.4; return 1, 1, 1, max(0, min(1, (q-.56)*5)) end)
  D.olas:setWrap('repeat', 'repeat')
  for _, n in ipairs{ 'spit1', 'spit2', 'spit3', 'p381', 'p382', 'p383', 'escolta', 'caza', 'cazag', 'picado', 'bombardero', 'lancha', 'canonero', 'globo', 'mina', 'torreta', 'viga', 'fw190', 'me262', 'v1', 'tigre', 'flak', 'semioruga', 'submarino', 'bunker', 'v2', 'iglesia', 'chimenea', 'poste', 'proa', 'chimbarco', 'tromba', 'pico', 'colgante', 'antena', 'abeto', 'tronco', 'pilar', 'v2torre', 'nube1', 'nube2', 'nube3', 'nube4', 'pila', 'grua', 'fuerte', 'mastil', 'm_balas', 'm_cohete', 'm_bomba', 'm_vida', 'm_escolta', 'm_paracaidas' } do D.img[n] = g.newImage('img/'..n..'.png', { mipmaps = true }) end
  for m = 1, 6 do D.img['mini'..m] = g.newImage('img/mini'..m..'.jpg', { mipmaps = true }) end
  local r = love.math.newRandomGenerator(7)
  for i = 1, 22 do local z = .12+.55*(i/22)^1.5; nubes[i] = { n = 'nube'..r:random(4), x = r:random()*2600, y = r:random(), z = z, s = r:random() < .5 and 1 or -1 } end
  D.mar = g.newMesh({ { 0, 0, 0, 0, .60, .62, .60 }, { 1, 0, 0, 0, .60, .62, .60 }, { 1, .12, 0, 0, .33, .39, .40 }, { 0, .12, 0, 0, .33, .39, .40 }, { 1, 1, 0, 0, .10, .14, .16 }, { 0, 1, 0, 0, .10, .14, .16 } }, 'triangles')
  D.mar:setVertexMap(1, 2, 3, 1, 3, 4, 4, 3, 5, 4, 5, 6)
end
-- lo que pesa (cielo, paisajes, suelo y jefe) se carga al entrar en cada misión y se suelta lo de la anterior
local AMB1 = { cielo = 'cielo', techo = { .18, .212, .231 } }
local cargado, puesta = {}, nil
function D.usa(m)
  if puesta == m then return end; puesta = m; local c = J.campana[m]; local a = c.amb or AMB1; D.amb = a; D.lej = nil
  local l = { [a.cielo..'.jpg'] = true, [c.jefe.img..'.png'] = true }; if m == 1 then l['acantilado.png'], l['puerto.png'] = true, true end
  if a.suelo then l[a.suelo..'.jpg'] = true end; if a.tunel then l['tunel.jpg'] = true end; for _, q in ipairs(a.lejos or {}) do l[q[1]..'.png'] = true end
  for f, n in pairs(cargado) do if not l[f] then D.img[n]:release(); D.img[n] = nil; cargado[f] = nil end end
  for f in pairs(l) do if not cargado[f] then local n = f:match('^%w+'); cargado[f] = n; D.img[n] = g.newImage('img/'..f, { mipmaps = true }) end end
  D.cielo = D.img[a.cielo]; if a.suelo then D.img[a.suelo]:setWrap('mirroredrepeat', 'mirroredrepeat'); D.img[a.suelo]:setFilter('linear', 'linear', 8) end
  local t = a.techo; D.funde = g.newMesh({ { 0, 0, 0, 0, t[1], t[2], t[3], 1 }, { 1, 0, 0, 0, t[1], t[2], t[3], 1 }, { 1, 1, 0, 0, t[1], t[2], t[3], 0 }, { 0, 1, 0, 0, t[1], t[2], t[3], 0 } }, 'fan', 'static')
end
function D.limpia() humos, chispas, anillos, restos, senales = {}, {}, {}, {}, {}; for i = #textos, 1, -1 do textos[i] = nil end; D.sacude, D.fogonazo = 0, 0; D.letrero = nil end
local function pon(im, x, y, ancho, ang, sx, sy, oy) local k = ancho/im:getWidth(); g.draw(im, x, y, ang or 0, k*(sx or 1), k*(sy or 1), im:getWidth()/2, im:getHeight()*(oy or .5)) end
D.pon = pon
local function luz(x, y, r, c, a) g.setColor(c[1], c[2], c[3], a or 1); g.draw(D.luz, x, y, 0, r/48, r/48, 48, 48) end
D.luzEn = luz

---------------------------------------------------------------- humo, fuego y avisos
local BLANCO, FUEGO, ORO = { 1, 1, 1 }, { 1, .55, .15 }, { 1, .85, .35 }
local function humo(x, y, r0, r1, vida, c, vx, vy, a, sube) if #humos > 260 then table.remove(humos, 1) end; humos[#humos+1] = { x = x, y = y, r0 = r0, r1 = r1, t = 0, vida = vida, c = c, vx = vx or 0, vy = vy or 0, a = a or 1, ang = rnd()*6.28, sube = sube or 0 } end
local function chispa(x, y, c, n, v, vida, tam, caen) for _ = 1, n do if #chispas > 320 then return end; local a, q = rnd()*2*pi, (.25+rnd()*.75)*v; chispas[#chispas+1] = { x = x, y = y, vx = cos(a)*q, vy = sin(a)*q, t = 0, vida = vida*(.5+rnd()*.7), c = c, tam = tam*(.5+rnd()), g = caen or 120 } end end
local function anillo(x, y, r, vida, c) anillos[#anillos+1] = { x = x, y = y, r = r, t = 0, vida = vida, c = c } end
local function texto(s, x, y, tam, c, vida) if #textos > 20 then table.remove(textos, 1) end; textos[#textos+1] = { s = s, x = max(70, min(1210, x)), y = max(60, y), tam = tam, c = c, t = 0, vida = vida or .8 } end
D.texto = texto
local function explota(x, y, r)
  for i = 1, 4+floor(r/22) do local a, q = rnd()*6.28, rnd()*r*.5; humo(x+cos(a)*q, y+sin(a)*q, r*.25, r*(.6+rnd()*.45), 1.1+rnd()*.8, { .13, .12, .12 }, cos(a)*r*.7-60, sin(a)*r*.6, .95, 34) end
  for i = 1, 4+floor(r/18) do local a, q = rnd()*6.28, rnd()*r*.35; humo(x+cos(a)*q, y+sin(a)*q, r*.18, r*(.4+rnd()*.25), .34+rnd()*.25, i%3 == 0 and { 1, .88, .6 } or i%3 == 1 and { .95, .5, .16 } or { .62, .2, .08 }, cos(a)*r*.9, sin(a)*r*.9) end
  chispa(x, y, ORO, 5+floor(r/9), r*5, .55, 5, 420)
end
local function salpica(x, y, f)
  if D.amb and D.amb.suelo then local c = D.amb.polvo; for i = 1, 8 do humo(x+(rnd()-.5)*26*f, y-6, 8*f, (22+rnd()*16)*f, .7+rnd()*.5, { c[1]*.7, c[2]*.7, c[3]*.7 }, (rnd()-.5)*110*f, -(60+rnd()*190)*f, .9, -260) end; humo(x, y-8, 8*f, 30*f, .2, FUEGO) return end
  for i = 1, 9 do humo(x+(rnd()-.5)*26*f, y-4, 6*f, (15+rnd()*12)*f, .55+rnd()*.35, { .78, .82, .82 }, (rnd()-.5)*90*f, -(90+rnd()*230)*f, .85, -420) end end
local NOMBRES = { balas = 'Más balas', cohete = 'Cohetes', bomba = '+1 bomba', vida = 'Reparación', escolta = '¡Escolta!', rescate = '¡Rescate!' }
function D.aviso(a)
  local t, x, y = a.t, a.x, a.y
  if t == 'muere' then
    explota(x, y, a.a == 'f' and 46 or a.a == 'm' and 62 or (a.a == 'l' or a.a == 't' or a.a == 'q' or a.a == 'k' or a.a == 'v') and 92 or 64); D.sacude = max(D.sacude, 3)
    if J.TIPOS[a.a] and J.TIPOS[a.a].vuela and a.a ~= 'r' and rnd() < .6 then restos[#restos+1] = { n = J.TIPOS[a.a].n, w = J.TIPOS[a.a].w, x = x, y = y, vx = -120-rnd()*130, vy = -60, ang = 0, va = (rnd()-.5)*5, t = 0 } end
  elseif t == 'granmuere' then for i = 1, 5 do explota(x+(rnd()-.5)*190, y+(rnd()-.5)*60, 70+rnd()*40) end; anillo(x, y, 300, .5, ORO); D.sacude = max(D.sacude, 13)
  elseif t == 'toque' then chispa(x, y, ORO, 3, 190, .2, 4); humo(x, y, 5, 15, .12, { 1, .95, .7 })
  elseif t == 'rebote' then chispa(x, y, { 1, .95, .8 }, 3, 260, .22, 3.5)
  elseif t == 'chispazo' then explota(x, y, 26)
  elseif t == 'revienta' then explota(x, y, a.a*.8); anillo(x, y, a.a*1.15, .4, FUEGO); D.sacude = max(D.sacude, 9)
  elseif t == 'borra' then chispa(x, y, ORO, 2, 90, .3, 5, 0)
  elseif t == 'fogon' then humo(x, y, 5, 17, .14, { 1, .85, .4 }); humo(x, y, 6, 20, .5, { .8, .78, .75 }, -40, -20, .5)
  elseif t == 'canonazo' then humo(x, y, 9, 32, .16, { 1, .85, .4 }); for i = 1, 3 do humo(x, y, 9, 34, .7, { .7, .68, .66 }, -60+rnd()*40, -50+rnd()*40, .6) end
  elseif t == 'canon' then humo(x-10, y, 18, 60, .18, { 1, .95, .7 }); anillo(x, y, 110, .3, a.a == 1 and { .6, .9, 1 } or FUEGO); D.sacude = max(D.sacude, 6)
  elseif t == 'cohete' then humo(x, y, 5, 18, .5, { .9, .9, .9 }, -80, 0, .6)
  elseif t == 'despega' then for i = 1, 16 do humo(x+(rnd()-.5)*40, y, 14, 60+rnd()*40, 1.2+rnd(), { .75, .72, .68 }, (rnd()-.5)*420, -rnd()*40, .8, 10) end; D.sacude = max(D.sacude, 7)
  elseif t == 'misil' then humo(x, y, 12, 46, .5, { .8, .78, .75 }, 60, 0, .7)
  elseif t == 'agua' then salpica(x, y, 1)
  elseif t == 'puntos' then texto(tostring(a.a), x, y-16, a.a >= 500 and 38 or 20, { 1, .95, .6 }, a.a >= 500 and 1.3 or .7)
  elseif t == 'formacion' then texto('¡Formación! +500', x, y, 30, { .7, 1, .75 }, 1.4)
  elseif t == 'medalla' then chispa(x, y, ORO, 5, 150, .35, 5, 0)
  elseif t == 'mejora' then anillo(x, y, 110, .4, ORO); chispa(x, y, ORO, 12, 240, .5, 6, 0); texto(NOMBRES[a.a] or '', x, y-50, 28, BLANCO, 1.1)
  elseif t == 'cargado' then anillo(x+50, y, 46, .25, BLANCO)
  elseif t == 'herido' then explota(x, y, 40); D.sacude = 14; if not J.eligio or a.a == J.nave.i then D.fogonazo, D.rojo = .4, true end
  elseif t == 'derribado' then explota(x, y, 90); anillo(x, y, 260, .5, FUEGO); D.sacude = 20; local n = J.naves[a.a]; if n then restos[#restos+1] = { n = n.tipo..'1', w = 134, x = x, y = y, vx = 90, vy = -40, ang = 0, va = 1.3, t = 0, mio = true } end
    if not J.eligio or a.a == J.nave.i then D.fogonazo, D.rojo = .6, true end
  elseif t == 'vuelve' then anillo(x+100, y, 200, .5, D.COLOR[a.a] or BLANCO)
  elseif t == 'bomba' then D.sacude = 22; D.fogonazo, D.rojo = .9, false; anillo(x+150, y, 1100, .8, ORO); anillo(x+150, y, 700, .6, BLANCO); for i = 1, 14 do explota(x+60+rnd()*900, 90+rnd()*480, 60+rnd()*50) end
  elseif t == 'jefemuere' then D.sacude = 26; D.fogonazo, D.rojo = .8, false
  elseif t == 'abre' then D.sacude = 14; anillo(x, y, 420, .6, FUEGO); for i = 1, 4 do explota(x+(rnd()-.5)*160, y+(rnd()-.5)*140, 60) end
  elseif t == 'rugido' then D.sacude = 16; anillo(x, y, 700, .7, FUEGO)
  elseif t == 'hueco' then senales[#senales+1] = { k = 'hueco', x = x, y = y, t = 0, vida = .95 }
  elseif t == 'detras' then senales[#senales+1] = { k = 'detras', x = x, y = y, t = 0, vida = 1.6 }
  elseif t == 'peligro' then senales[#senales+1] = { k = 'peligro', x = 640, y = 300, t = 0, vida = 2.2 }
  elseif t == 'tramo' then D.letrero = { i = a.a, t = 0 }; if a.a == 1 then D.d1 = J.dist end; if a.a == 3 then D.d3 = J.dist end
  elseif t == 'ganado' then D.fogonazo, D.rojo = .8, false; for i = 1, 5 do explota(250+i*150, 200+rnd()*300, 90) end end
end
local function pasa(l, dt, f) for i = #l, 1, -1 do local p = l[i]; p.t = p.t+dt; if p.t > p.vida then table.remove(l, i) elseif f then f(p) end end end
function D.pasa(dt, jugando)
  D.t = D.t+dt; D.sacude = max(0, D.sacude-dt*34); D.fogonazo = max(0, D.fogonazo-dt*1.7)
  local av = jugando and J.vel*42 or 0
  pasa(humos, dt, function(p) local f = 1-2.2*dt; p.vx, p.vy = p.vx*f, p.vy*f-p.sube*dt; p.x, p.y = p.x+(p.vx-av)*dt, p.y+p.vy*dt end)
  pasa(chispas, dt, function(p) p.vy = p.vy+p.g*dt; p.x, p.y = p.x+(p.vx-av)*dt, p.y+p.vy*dt end)
  pasa(anillos, dt); pasa(textos, dt); pasa(senales, dt); if D.letrero then D.letrero.t = D.letrero.t+dt end
  for i = #restos, 1, -1 do local r = restos[i]; r.t = r.t+dt; r.vy = r.vy+430*dt; r.x, r.y, r.ang = r.x+r.vx*dt, r.y+r.vy*dt, r.ang+r.va*dt
    r.h = (r.h or 0)-dt; if r.h <= 0 then r.h = .045; humo(r.x, r.y, 9, 26, .8, { .22, .2, .2 }, 0, 0, .8, 20); humo(r.x, r.y, 7, 15, .2, FUEGO) end
    if r.y > J.mar()+5 and J.hor < 800 then salpica(r.x, J.mar()+5, 1.5); table.remove(restos, i) elseif r.y > 950 then table.remove(restos, i) end end
  if not jugando then return end
  for _, n in ipairs(J.naves) do if not n.caida then
    local poca = n.vida <= 1 or n.vida == 2 and J.AVION[n.tipo].vida > 4; n.th = (n.th or 0)-dt
    if poca and n.th <= 0 then n.th = .07; humo(n.x-20, n.y, 7, 22, .7, { .25, .23, .23 }, -200, 0, .7, 20) end
    if J.vel > 2 and J.hor < 800 and not D.dentro() and n.y > J.suelo()-120 and rnd() < .5 then humo(n.x-50, J.mar()+4, 5, 20, .5, D.amb.polvo or { .9, .97, 1 }, -420, -60-rnd()*90, .7, -200) end end end
  for _, s in ipairs(J.tiros) do if s.tipo == 'c' and rnd() < .6 then humo(s.x-10, s.y, 4, 13, .4, { .85, .85, .85 }, -40, 0, .6) elseif s.tipo == 'g' and rnd() < .8 then humo(s.x-20, s.y, 9, 24, .35, FUEGO, 0, 0, .7) end end
  for _, e in ipairs(J.enemigos) do if e.tp.mar and e.k ~= 'k' and e.k ~= 'g' and e.k ~= 'v' and rnd() < .25 then humo(e.x+(D.amb.suelo and e.tp.w*.4 or -e.tp.w*.44)+rnd()*20, J.mar()+6, 4, 15, .5, D.amb.polvo or { .92, .98, 1 }, -30, -30, .7, D.amb.suelo and 10 or -60) end
    if (e.k == 'r' or e.k == 'j') and rnd() < .5 then humo(e.x+e.tp.w*(e.k == 'r' and .48 or .1)*(math.cos(e.ang) < 0 and 1 or -1), e.y-(e.k == 'r' and 18 or -8), 4, 14, .5, { .5, .48, .46 }, 120, 0, .45) elseif e.k == 'v' and e.y < J.mar()-90 then humo(e.x, e.y+84, 12, 44, .9, rnd() < .4 and FUEGO or { .7, .68, .66 }, 0, 160, .8) end
    if e.tp.grande and e.vida < e.max*.45 and rnd() < .25 then humo(e.x+(rnd()-.3)*e.tp.rx, e.y-10, 8, 30, .9, { .2, .18, .18 }, 60, -30, .75, 40) end end
  local b = J.jefe; if b and J.camp.jefe.pie and rnd() < .6 then local Z = J.JEFE; humo(b.x+(rnd()-.5)*Z.w*.95, J.mar()+6, 8, 34, .8, D.amb.polvo or { .88, .93, .95 }, -60, -40, .6, D.amb.suelo and 16 or -40) end
  if b and b.x < 1400 and (J.nm == 2 or J.nm == 5) and rnd() < .35 then local z = J.JEFE.mot[1]; humo(b.x+z[1], b.y+z[2], 10, 52, 1.6, { .16, .15, .15 }, 190, -90, .7, 50) end
  if b and not b.llega then
    for i, p in ipairs(b.tor) do if p.vida <= 0 and rnd() < .22 then local z = J.JEFE.tor[i]; humo(b.x+z[1], b.y+z[2], 8, 34, 1, { .2, .18, .18 }, 90, -40, .7, 40) end end
    if (b.fase == 3 or b.muere) and rnd() < .5 then local z = J.JEFE.mot[rnd(#J.JEFE.mot)]; humo(b.x+z[1]+50, b.y+z[2], 10, 36, .9, rnd() < .4 and FUEGO or { .2, .18, .18 }, 150, -20, .8, 30) end end
end

---------------------------------------------------------------- cielo y mar. x0..x1, y0..y1: lo que se ve de la pantalla, en medidas del campo
local function repite(im, d, y, k, ky, x0, x1, hueco)
  local w = im:getWidth()*k+(hueco or 0); local i = floor((x0+d)/w); while i*w-d < x1 do local s = i%2 == 0 and 1 or -1; g.draw(im, i*w-d+w/2, y, 0, k*s, ky or k, im:getWidth()/2, im:getHeight()); i = i+1 end end
function D.fondo(x0, x1, y0, y1)
  local hor, dist = J.hor or 560, J.dist or 0; local alto = max(0, min(1, (hor-600)/260))
  local A = D.amb; local tc = A.techo; if D.dentro() == 1 then return D.tunel(x0, x1, y0, y1) end
  g.setColor(tc); g.rectangle('fill', x0, y0, x1-x0, max(0, hor-y0)); local hs = hor+190
  g.setColor(1, 1-.06*alto, 1-.1*alto); repite(D.cielo, dist*.012, hor+14, 2048/D.cielo:getWidth(), hs/D.cielo:getHeight(), x0, x1)
  local cima = hor+14-hs; if y0 < cima then g.setColor(1, 1, 1); g.draw(D.funde, x0, cima-1, 0, x1-x0, 210) end   -- pantalla de pie: el cielo pintado se funde con el color de arriba
  if A.tiempo == 'lluvia' then local q = D.t%7.3; if q < .12 or (q > .2 and q < .3) then g.setColor(.8, .9, 1, .2); g.rectangle('fill', x0, y0, x1-x0, hor-y0) end end   -- relámpagos
  local function pasanubes(a, b) for i = a, b do local c = nubes[i]; local w = 300+c.z*620; local span = 2600+w; local x = (c.x-dist*c.z*.5)%span-w*.5-360; local y = c.y*(hor-250)*.8+60
    if alto > 0 and i%2 == 0 then y = y+(560+c.y*240-y)*alto end
    g.setColor(1, 1, 1, .62+.35*c.z); pon(D.img[c.n], x, y, w*(1+alto*.35), 0, c.s) end end
  pasanubes(1, 13)
  if hor < y1 then
    if J.nm == 1 and D.d1 and J.ntramo <= 2 and D.d1+30000 > dist then local x = 560-(dist-D.d1)*.085; if x > x0-1100 then g.setColor(1, 1, 1); local im = D.img.acantilado; g.setColor(.8, .83, .84); g.draw(im, x, hor+5, 0, .98, .98, im:getWidth()/2, im:getHeight()) end end
    if J.nm == 1 and J.ntramo >= 3 and D.d3 then g.setColor(1, 1, 1); local im, d = D.img.puerto, (dist-D.d3)*.13; for i = 0, 5 do local x = 2350+i*2120-d; if x > x0-1100 and x < x1+1100 then g.draw(im, x, hor+5, 0, (i%2 == 0 and 1 or -1)*1.1, 1.1, im:getWidth()/2, im:getHeight()) end end end
    if A.lejos then                                     -- paisaje lejano: cada tramo el suyo, fundiendo con el anterior
      if not D.lej or D.lej.n ~= J.ntramo then D.lej = { n = J.ntramo, de = D.lej and D.lej.a, a = A.lejos[J.ntramo], t = D.t } end
      local q = min(1, (D.t-D.lej.t)/2.2); local function pl(l, al) if l and al > 0 then local im = D.img[l[1]]; g.setColor(1, 1, 1, al); repite(im, dist*l[3], hor+7, l[2], l[2], x0, x1, -im:getWidth()*l[2]*.1) end end
      if D.lej.de ~= D.lej.a then pl(D.lej.de, 1-q); pl(D.lej.a, D.lej.de and q or 1) else pl(D.lej.a, 1) end end
    if A.suelo then D.tierra(x0, x1, y1) else
    local m = A.mar or BLANCO; local H = 420; g.setColor(m); g.draw(D.mar, x0, hor, 0, x1-x0, H); if hor+H < y1 then g.setColor(.10*m[1], .14*m[2], .16*m[3]); g.rectangle('fill', x0, hor+H-1, x1-x0, y1-hor-H+1) end
    D.q = D.q or g.newQuad(0, 0, 512, 7, 512, 128)
    for i = 1, 20 do local q = i/20; local y = hor+3+q^1.75*H; local al = (3+q*17)*(A.olas or 1); local k = .5+q*2.1; local d = dist*(.14+q*1.05)+D.t*14*(i%2 == 0 and 1 or -1)+i*137
      D.q:setViewport((d/k)%512, (i*23)%120, (x1-x0)/k, 7, 512, 128); g.setColor(.86, .9, .9, .36-.18*q); g.draw(D.olas, D.q, x0, y+(A.olas and sin(D.t*1.3+i*.9)*q*16 or 0), 0, k, al/7) end
    end
  end
  pasanubes(14, 19)
  local den = D.dentro(); if den then D.tunel(x0, x1, y0, y1, den) end
  for i = 1, 9 do                                       -- antiaérea a lo lejos: nubecillas negras que nacen, crecen y se deshacen
    local c = D.t*.42+i*.37; local n, q = floor(c), c%1; local r1, r2 = (sin(n*12.9+i*78.2)*43758.5)%1, (sin(n*39.3+i*11.1)*24634.6)%1
    local x, y = x0+r1*(x1-x0)-q*70, 70+r2*(min(hor, 720)-190); local r = (9+12*((r1*7)%1))*(.5+q*.8)
    if q < .05 then luz(x, y, r*2.4, { 1, .75, .4 }, .8) end; g.setColor(.13, .13, .13, .5*(1-q)); g.draw(D.humo, x, y, r1*6, r/50, r/50, 64, 64) end
end
function D.dentro()                                      -- cuánto de dentro del túnel estamos (nil fuera)
  local A = D.amb; if not A or not A.tunel then return end; local t = J.ttramo or 0
  if J.ntramo == A.tunel then return max(0, min(1, (t-1.2)/1.4)) elseif J.ntramo == A.tunel+1 and t < 1.2 then return 1-t/1.2 end
end
function D.tunel(x0, x1, y0, y1, a)
  local im = D.img.tunel; local k = 780/im:getHeight(); g.setColor(.05, .045, .04, a); g.rectangle('fill', x0, y0, x1-x0, y1-y0)
  g.setColor(1, 1, 1, a); repite(im, J.dist*.55, 740, k, k, x0, x1); D.sombraT = D.sombraT or g.newMesh({ { 0, 0, 0, 0, .05, .045, .04, 1 }, { 1, 0, 0, 0, .05, .045, .04, 1 }, { 1, 1, 0, 0, .05, .045, .04, 0 }, { 0, 1, 0, 0, .05, .045, .04, 0 } }, 'fan', 'static')
  g.draw(D.sombraT, x0, -42, 0, x1-x0, 130); g.draw(D.sombraT, x0, 742, 0, x1-x0, -120)
end
local FILAS = 48
function D.tierra(x0, x1, y1)                            -- el suelo en perspectiva, desde una textura vista desde arriba; a la altura de los carros corre como ellos
  local A, hor = D.amb, J.hor; local im = D.img[A.suelo]; local b = A.bruma
  g.setColor(b); g.rectangle('fill', x0, hor, x1-x0, y1-hor+2)
  if not D.ms then local v = {}; for i = 1, (FILAS+1)*2 do v[i] = { 0, 0, 0, 0, 1, 1, 1, 1 } end; D.ms = g.newMesh(v, 'strip', 'stream') end
  local T = 1500; local av = (J.dist*.78/T)%2; local H = max(60, y1-hor+2); local v = {}
  for i = 0, FILAS do local q = (i/FILAS)^2; local d = 3+(H-3)*q; local s = 125/d; local w = .9*125/d; local al = min(1, max(0, (d-4)/70))^.7; local l = .78+.3*min(1, d/260)
    v[#v+1] = { x0, hor+d, (x0-640)*s/T+av, w, l, l, l, al }; v[#v+1] = { x1, hor+d, (x1-640)*s/T+av, w, l, l, l, al } end
  D.ms:setVertices(v); D.ms:setTexture(im); g.setColor(1, 1, 1); g.draw(D.ms)
  if A.via == J.ntramo then local y = J.mar()+9; local c = (J.dist*.78)%46; g.setColor(.13, .11, .09); for x = x0-(x0%46)-46-c, x1+46, 46 do g.polygon('fill', x, y-3, x+20, y-3, x+17, y+11, x-5, y+11) end; g.setColor(.3, .29, .28); g.rectangle('fill', x0, y-4, x1-x0, 3); g.setColor(.42, .4, .38); g.rectangle('fill', x0, y+6, x1-x0, 4) end
end
function D.cae(x0, x1, y0, y1)                           -- lluvia, nieve o ceniza por delante de todo
  local q = D.amb.tiempo; if not q or D.dentro() == 1 then return end; local w, h = x1-x0+200, y1-y0+100; local v = (J.dist or 0)
  if q == 'lluvia' then g.setColor(.75, .83, .9, .3); g.setLineWidth(1.4); for i = 1, 90 do local z = .6+(i%7)*.1; local x = x0-100+(i*197.3-v*.9*z-D.t*260*z)%w; local y = y0-50+(i*331.7+D.t*1500*z)%h; g.line(x, y, x-14*z-J.vel*5, y+52*z) end return end
  local n = q == 'ventisca' and 130 or q == 'nieve' and 80 or 46
  for i = 1, n do local z = .35+((i*.618)%1)*.9; local x = x0-100+(i*211.3-v*1.1*z-D.t*(q == 'ventisca' and 380 or 60)*z+sin(D.t*1.3+i)*26)%w; local y = y0-50+(i*149.9+D.t*(q == 'ceniza' and 42 or 130)*z+sin(D.t+i*2)*14)%h
    if q == 'ceniza' then if i%5 == 0 then g.setColor(1, .5, .15, .8) else g.setColor(.42, .39, .37, .7) end else g.setColor(.93, .96, 1, .75) end
    local r = (q == 'ceniza' and 2.4 or 3.2)*z; g.ellipse('fill', x, y, r*(1+J.vel*(q == 'ventisca' and .9 or .45)), r, 8) end
end
function D.grano(w, h)                                  -- por encima de todo: grano de película y esquinas oscuras
  if not D.gra then D.gra = pinta(256, 256, function() local v = rnd(); return v, v, v, .075 end); D.gra:setWrap('repeat', 'repeat'); D.gra:setFilter('nearest', 'nearest')
    D.vin = pinta(128, 72, function(x, y) local a, b = (x-63.5)/64, (y-35.5)/36; return .02, .025, .03, max(0, min(.55, ((a*a+b*b)-.75)*.5)) end) end
  local k = max(1, h/620); g.setColor(1, 1, 1); g.draw(D.gra, g.newQuad(rnd(256), rnd(256), w/k, h/k, 256, 256), 0, 0, 0, k, k); g.draw(D.vin, 0, 0, 0, w/128, h/72)
end
function D.delante(x0, x1)                              -- nubes cercanas y rayas de velocidad, por encima de todo
  local alto = max(0, min(1, ((J.hor or 560)-600)/260))
  if alto > .1 then for i = 20, 22 do local c = nubes[i]; local w = 1100; local x = (c.x*1.6-J.dist*1.15)%4200-900; g.setColor(1, 1, 1, .55*alto); pon(D.img[c.n], x, 745+c.y*50, w, 0, c.s) end end
  local v = max(0, min(1, (J.vel-1.7)/1.3)); if v > 0 then g.setColor(1, 1, 1, .2*v); for i = 1, 16 do local y = (i*97.3)%690+10; local L = 150+(i*53)%220; local x = x1+300-((J.dist*(1.5+(i%5)*.2)+i*411)%(x1-x0+700)); g.rectangle('fill', x, y, L, 1.6, 1) end end
end

---------------------------------------------------------------- aviones
local function helice(x, y, r) local f = .75+.25*sin(D.t*90)
  g.setColor(.93, .95, 1, .3); g.ellipse('fill', x, y, r*.17, r); g.setColor(.12, .12, .15, .55); local q = r*(.4+.6*abs(sin(D.t*71+r))); g.setLineWidth(2.2); g.line(x, y-q, x, y+q); g.setColor(1, 1, 1, .35*f); g.ellipse('line', x, y, r*.17, r) end
function D.avion(tipo, x, y, ancho, vy, golpe)
  local im = vy < -130 and 3 or vy > 130 and 2 or 1; local k = ancho/130
  g.push(); g.translate(x, y); g.rotate(max(-.3, min(.3, vy*.0006))); g.scale(k)
  if tipo == 'p38' and im == 2 then helice(37, -9.5, 15) end
  luz(4, 0, 84, { .9, .93, .9 }, .34); g.setColor(1, golpe and .5 or 1, golpe and .45 or 1); pon(D.img[tipo..im], 0, 0, 130)
  if tipo == 'spit' then helice(54.5, -.5, 21) else helice(im == 3 and 45.5 or 43, im == 1 and 3 or im == 2 and 5.5 or -3, 17) end
  g.pop()
end
local PINTA = {
  f = function(e) local w = e.tp.w; if abs(e.w or 0) > 1.6 then pon(D.img.cazag, 0, 0, w*.9); helice(-w*.385, 1, 13) else pon(D.img.caza, 0, 0, w); helice(-w*.435, w*.015, 15) end end,
  s = function(e) local w = e.tp.w; pon(D.img.picado, 0, 0, w); helice(-w*.435, -w*.045, 18) end,
  w = function(e) local w = e.tp.w; pon(D.img.fw190, 0, 0, w); helice(-w*.47, 0, 17) end,
  j = function(e) local w = e.tp.w; pon(D.img.me262, 0, 0, w); g.setBlendMode('add'); luz(w*.06, w*.1, 26+6*sin(D.t*60+e.fase), { 1, .6, .25 }, .8); g.setBlendMode('alpha') end,
  r = function(e) local w = e.tp.w; pon(D.img.v1, 0, 0, w); g.setBlendMode('add'); luz(w*.52, -w*.08, 30+14*abs(sin(D.t*26+e.fase)), { 1, .6, .2 }, .95); g.setBlendMode('alpha') end,
  b = function(e) local w = e.tp.w; pon(D.img.bombardero, 0, 0, w); helice(-w*.415, w*.082, 24) end }
local function enemigo(e)
  local k, w = e.k, e.tp.w; g.push()
  if e.golpe > 0 then g.setShader(D.sh); D.sh:send('golpe', e.golpe*.38) end
  g.setColor(1, 1, 1)
  if PINTA[k] then g.translate(e.x, e.y); g.rotate(k == 'b' and sin(D.t*.9+e.fase)*.03 or e.ang-pi); if k ~= 'b' and cos(e.ang) > 0 then g.scale(1, -1) end; PINTA[k](e)
  elseif k == 'v' then if e.y < J.mar()-90 then g.setBlendMode('add'); luz(e.x, e.y+100, 64+12*sin(D.t*50), { 1, .7, .3 }, 1); g.setBlendMode('alpha'); g.setColor(1, 1, 1) end; pon(D.img.v2, e.x, e.y, w)
  elseif k == 'u' then local h = e.y+e.tp.alto/2-J.mar()-9; g.setColor(1, 1, 1, max(0, min(1, 1-(h-4)/50))); pon(D.img.submarino, e.x, e.y+e.tp.alto/2, w, sin(D.t*1.2+e.fase)*.008, 1, 1, 1)
  elseif e.tp.alto then g.setColor(.05, .05, .05, .45); g.ellipse('fill', e.x, J.mar()+8, w*.5, 7); g.setColor(1, 1, 1); pon(D.img[e.tp.n], e.x, J.mar()+10+(k ~= 'k' and k ~= 'g' and sin(D.t*23+e.fase)*.7 or 0), w, 0, 1, 1, 1)
  elseif e.tp.mar then pon(D.img[e.tp.n], e.x, J.mar()+9+sin(D.t*2+e.fase)*2, w, sin(D.t*1.4+e.fase)*.012, 1, 1, 1)
  elseif k == 'o' then g.setShader(); g.setColor(.2, .2, .22, .8); g.setLineWidth(2); local p = {}; for i = 0, 8 do local q = i/8; p[#p+1] = e.x-w*.16+q*q*90; p[#p+1] = e.y+36+q*(J.mar()+20-e.y-36) end; g.line(p); if e.golpe > 0 then g.setShader(D.sh) end; g.setColor(1, 1, 1); pon(D.img.globo, e.x, e.y, w, sin(D.t*.8+e.fase)*.04)
  else pon(D.img.mina, e.x, e.y, w, sin(D.t*1.5+e.fase)*.3) end
  g.setShader(); g.pop()
end
local quads = {}
local function obstaculo(o)
  local t = J.OBST[o.k]; local im = D.img[t.n]; local iw, ih = im:getDimensions(); g.setColor(1, 1, 1)
  if o.k == 'V' then g.draw(im, o.x, o.y, 0, t.w/iw, t.w/iw, iw/2, ih) return end
  local k = t.w/iw
  if o.k == 'U' then                                    -- torre que baja desde arriba y el puente que la corta
    local h = 620; quads.U = quads.U or g.newQuad(0, 130, iw, ih-330, iw, ih); local y = o.y-44; local q = (ih-330)*k; while y > -500 do g.draw(im, quads.U, o.x, y, 0, k, -k*1.0, iw/2, 0); y = y-q end
    local v = D.img.viga; quads.v = quads.v or g.newQuad(0, 0, 428, v:getHeight(), v:getDimensions()); g.draw(v, quads.v, o.x, o.y, 0, .5, .5, 214, v:getHeight()); return end
  if t.techo then                                        -- cuelga: se repite hacia arriba para las pantallas de pie
    if o.k == 'W' then pon(im, o.x+sin(D.t*2.2+o.y)*7, o.y-ih*k/2+14, t.w, 0, sin(D.t*9) > 0 and 1 or .96) return end
    local y, s = o.y, o.k == 'O' and -1 or 1; while y > -520 do g.draw(im, o.x, y-ih*k/2, 0, k, k*s, iw/2, ih/2); y = y-ih*k+4; s = -s end; return end
  local alto = (D.dentro() and 765 or J.BASE)-o.y; if alto > ih*k then g.draw(im, o.x, o.y, 0, k, alto/ih, iw/2, 0) else local q = quads[o.k] or g.newQuad(0, 0, 1, 1, iw, ih); quads[o.k] = q; q:setViewport(0, 0, iw, alto/k); g.draw(im, q, o.x, o.y, 0, k, k, iw/2, 0) end
  local pv = D.amb.polvo; if D.dentro() then return end
  for s = -1, 1 do local r = t.w*.34*(1+.1*sin(D.t*9+s)); if pv then g.setColor(pv[1]*.6, pv[2]*.6, pv[3]*.6, .7) else g.setColor(.95, 1, 1, .5) end; g.draw(D.humo, o.x+s*t.w*.26, J.BASE-2, s, r/64, r/64*.28, 64, 64) end
end
local function torreta(x, y, ang, abajo, golpe, e)
  local d = (ang-pi+pi)%(2*pi)-pi; d = max(-.5, min(.5, d)); g.push(); g.translate(x, y); g.scale(e or 1); if abajo then g.scale(1, -1); d = -d end
  if golpe > 0 then g.setShader(D.sh); D.sh:send('golpe', golpe*.45) end
  g.setColor(.8, .82, .78); pon(D.img.torreta, -12, 2, 118, (d-.12)*.55); g.setShader(); g.pop()
end
local function jefe()
  local b = J.jefe; if not b then return end; local Z = J.JEFE; local q = b.muere and 5 or b.avisa and 3 or 0
  local x, y = b.x+(rnd()-.5)*q*2, b.y+(rnd()-.5)*q*2
  if b.avisa then local yy = b.ya or b.y; local h = abs(yy-b.y) < 2 and (Z.alto or 224)/2 or 40; local f = min(1, h/60)   -- la franja por donde va a pasar
    g.setColor(1, .15, .1, .16+.1*sin(D.t*18)); g.rectangle('fill', -400, yy-h, 2100, h*2); g.setColor(1, .9, .5, .5+.4*sin(D.t*18)); for i = 0, 5 do local cx = 900-i*170-(D.t*400)%170; g.polygon('fill', cx, yy, cx+40*f, yy-40*f, cx+70*f, yy-40*f, cx+30*f, yy, cx+70*f, yy+40*f, cx+40*f, yy+40*f) end end
  local im = D.img[Z.img]; local k = Z.w/im:getWidth(); local corta = Z.pie and not Z.quieto and not D.amb.suelo or (b.muere and Z.pie)
  if corta then local sx0, sy = g.transformPoint(0, J.mar()+10); g.setScissor(0, 0, g.getWidth(), max(0, min(g.getHeight(), sy))) end   -- por debajo del agua no se ve
  g.push(); g.translate(x, y); if not Z.pie then g.rotate(b.muere and -min(.3, b.muere*.07) or sin(D.t*.7)*.012) elseif Z.hunde then g.rotate(b.muere and min(.16, b.muere*.035) or sin(D.t*.8)*.006) elseif not Z.quieto then g.translate(0, sin(D.t*19)*.8) end
  if Z.pie and D.amb.suelo and not b.muere then g.setColor(.04, .04, .04, .5); g.ellipse('fill', 0, Z.pie, Z.w*.5, 10) end
  for i = 1, 2 do local p = b.tor[i]; if p.vida > 0 then torreta(Z.tor[i][1], Z.tor[i][2], p.ang, false, p.golpe, Z.tor[i].e) end end
  if Z.pie then local p = b.tor[3]; if p.vida > 0 then torreta(Z.tor[3][1], Z.tor[3][2], p.ang, false, p.golpe, Z.tor[3].e) end end
  if b.golpe > 0 then g.setShader(D.sh); D.sh:send('golpe', b.golpe*.16) end
  g.setColor(1, 1, 1); if Z.quieto then local iw, ih = im:getDimensions(); quads.roca = quads.roca or g.newQuad(iw*.9, 0, iw*.1, ih, iw, ih); for i = 1, 14 do g.draw(im, quads.roca, Z.w*.5+(i-.5)*(Z.w*.1-1)-1, 0, 0, k*(i%2 == 0 and 1 or -1), k, iw*.05, ih/2) end; g.setColor(.05, .07, .08, .55); g.ellipse('fill', 300, Z.pie, 620, 16); g.setColor(1, 1, 1) end; pon(im, 0, 0, Z.w); g.setShader()
  local nx, ny, rx, ry = Z.nucleo[1], Z.nucleo[2]+Z.nucleo[5], Z.nucleo[3], Z.nucleo[4]
  if b.fase == 1 then                                   -- persiana de acero que tapa el núcleo
    g.setColor(.15, .16, .15); g.ellipse('fill', nx, ny, rx, ry, 32); g.setColor(.33, .35, .33); g.setLineWidth(3); for i = -2, 2 do local q = i/3; local a = rx*.97*math.sqrt(1-q*q); g.line(nx-a, ny+q*ry, nx+a, ny+q*ry) end; g.setColor(.22, .23, .22); g.ellipse('line', nx, ny, rx, ry, 32)
  else g.setBlendMode('add'); luz(nx, ny, 105+14*sin(D.t*8), { 1, .55, .15 }, .6+.4*b.golpe); g.setBlendMode('alpha') end
  if Z.helice then for _, m in ipairs(Z.mot) do helice(m[1], m[2], 46) end elseif Z.reactor then g.setBlendMode('add'); luz(Z.w*.47, 70, 130+20*sin(D.t*40), { 1, .5, .15 }, .9); g.setBlendMode('alpha') end
  local p = b.tor[3]; if p.vida > 0 and not Z.pie then torreta(Z.tor[3][1], Z.tor[3][2], p.ang, true, p.golpe, Z.tor[3].e) end
  local function mira(px, py, r) local k = r*(1.12+.1*sin(D.t*6)); g.setLineWidth(4); g.setColor(1, .9, .3, .9); for i = 0, 3 do local a = i*pi/2+pi/4+D.t*.8; g.arc('line', 'open', px, py, k, a-.45, a+.45, 10) end end
  if not b.muere and not b.llega then                   -- dónde hay que disparar
    if b.fase == 1 then for i, p in ipairs(b.tor) do if p.vida > 0 then mira(Z.tor[i][1]-10, Z.tor[i][2], 54) end end elseif b.vida > b.max*.6 then mira(nx, ny, 78) end end
  g.pop(); if corta then g.setScissor() end
end

---------------------------------------------------------------- todo el campo
local function bola(x, y, r, c, c2) g.setColor(.25, .05, .05, .9); g.draw(D.disco, x, y, 0, (r+3)/30, (r+3)/30, 32, 32); g.setColor(c); g.draw(D.disco, x, y, 0, r/30, r/30, 32, 32); g.setColor(c2); g.draw(D.disco, x, y, 0, r*.5/30, r*.5/30, 32, 32) end
function D.medalla(x, y, t) local s = abs(cos(t*3.4)); s = max(.25, s); g.setColor(.2, .16, .08); g.ellipse('fill', x, y, 17*s+1.5, 18.5); g.setColor(.72, .6, .32); g.ellipse('fill', x, y, 16*s, 17); g.setColor(.95, .9, .72); local p = {}; for i = 0, 9 do local q = i%2 == 0 and 11 or 4.8; local a = -pi/2+i*pi/5; p[#p+1] = x+cos(a)*q*s; p[#p+1] = y+sin(a)*q end; for _, v in ipairs(love.math.triangulate(p)) do g.polygon('fill', v) end end
local function mejora(m)
  if m.q == 'medalla' then return D.medalla(m.x, m.y, m.t+m.x*.01) end
  luz(m.x, m.y, 70, { 1, .95, .7 }, .75)
  if m.q == 'rescate' then local q = 1; for _, n in ipairs(J.naves) do if n.caida then q = n.i end end; local c = D.COLOR[q]; g.setColor(1, 1, 1); pon(D.img.m_paracaidas, m.x, m.y, 76+4*sin(D.t*6)); g.setColor(c[1], c[2], c[3]); g.setLineWidth(4); g.circle('line', m.x, m.y, 44+3*sin(D.t*6))
  else g.setColor(1, 1, 1); pon(D.img['m_'..m.q], m.x, m.y, 60+3*sin(D.t*5), sin(D.t*2)*.08) end
end
function D.campo()
  for _, o in ipairs(J.obst) do if o.k ~= 'U' and o.k ~= 'V' then obstaculo(o) end end
  for _, o in ipairs(J.obst) do if o.k == 'U' or o.k == 'V' then obstaculo(o) end end
  for _, e in ipairs(J.enemigos) do if e.tp.mar then enemigo(e) end end
  jefe()
  for _, e in ipairs(J.enemigos) do if not e.tp.mar then enemigo(e) end end
  for _, r in ipairs(restos) do g.setColor(.6, .55, .55); pon(D.img[r.n], r.x, r.y, r.w, r.ang) end
  for _, p in ipairs(humos) do local q = p.t/p.vida; local r = p.r0+(p.r1-p.r0)*(1-(1-q)^2); g.setColor(p.c[1], p.c[2], p.c[3], p.a*(1-q^2)); g.draw(D.humo, p.x, p.y, p.ang, r/50, r/50, 64, 64) end
  for _, m in ipairs(J.mejoras) do mejora(m) end
  for _, s in ipairs(J.tiros) do local o = s.n.tipo == 'p38'
    if s.tipo == 'b' then local a = math.atan2(s.vy, s.vx); g.setColor(o and .75 or .7, o and .1 or .3, .05, .9); g.draw(D.disco, s.x, s.y, a, 21/32, 4.6/32, 32, 32); g.setColor(1, o and .75 or .95, o and .5 or .55); g.draw(D.disco, s.x, s.y, a, 18/32, 2.9/32, 32, 32)
    elseif s.tipo == 'c' then local a = math.atan2(s.vy, s.vx); luz(s.x-cos(a)*13, s.y-sin(a)*13, 15, { 1, .7, .2 }); g.push(); g.translate(s.x, s.y); g.rotate(a); g.setColor(.2, .1, .1); g.ellipse('fill', 0, 0, 13, 5); g.setColor(.34, .36, .28); g.ellipse('fill', 0, 0, 11.5, 3.6); g.setColor(.95, .95, .95); g.ellipse('fill', 8, 0, 4, 2.8); g.pop()
    elseif s.tipo == 'o' then g.push(); g.translate(s.x, s.y); for i = 1, 5 do local q = i/5; g.setColor(1, .55+.42*q, .2+.6*q, .25+.5*q); g.setLineWidth(22-q*18); g.arc('line', 'open', -74, 0, 104, -1.02, 1.02, 22) end; g.pop(); luz(s.x, s.y, 60, { 1, .8, .5 }, .7)
    else luz(s.x, s.y, 62, { 1, .6, .15 }, .9); bola(s.x, s.y, 21+2*sin(D.t*40), { 1, .5, .1 }, { 1, .97, .7 }) end end
  for _, n in ipairs(J.naves) do
    local e = n.escolta; if e then g.setColor(1, 1, 1); pon(D.img.escolta, e.x, e.y, 74, n.vy*.0005); helice(e.x+31, e.y, 12) end
    if not n.caida and not (n.inv > 0 and n.golpes > 0 and floor(n.inv*13)%2 == 0) then
      D.avion(n.tipo, n.x, n.y, 134, n.vy)
      if n.cg > 0 then local q = n.cg; luz(n.x+74, n.y, 20+46*q, q >= 1 and { 1, 1, .8 } or D.COLOR[n.i], .5+.5*q); g.setColor(1, 1, 1, .95); g.draw(D.disco, n.x+74, n.y, 0, (3+10*q+(q >= 1 and 3*sin(D.t*40) or 0))/30, (3+10*q)/30, 32, 32)
        for i = 1, 5 do local a = D.t*9+i*1.257; local r = 48*(1-(D.t*2.2+i*.2)%1); g.setColor(1, .95, .6, .9); g.circle('fill', n.x+74+cos(a)*r, n.y+sin(a)*r, 2.4, 8) end end end end
  for _, b in ipairs(J.balas) do
    if b.tipo == 'bomba' then g.push(); g.translate(b.x, b.y); g.rotate(math.atan2(b.vy, b.vx)); g.setColor(.55, .1, .05); g.ellipse('fill', 0, 0, 20, 10); g.setColor(.16, .17, .15); g.ellipse('fill', 0, 0, 17, 7.5); g.polygon('fill', -12, 0, -23, -9, -19, 0, -23, 9); g.setColor(.95, .75, .2); g.rectangle('fill', 5, -7, 4, 14); g.pop()
    elseif b.tipo == 'obus' then bola(b.x, b.y, b.r*(1+.1*sin(b.t*20)), { .95, .18, .12 }, { 1, .9, .75 })
    else bola(b.x, b.y, b.r*(1+.12*sin(b.t*18)), { 1, .45, .1 }, { 1, 1, .85 }) end end
  for _, a in ipairs(anillos) do local q = a.t/a.vida; local r = a.r*(1-(1-q)^2.4)/112; g.setColor(a.c[1], a.c[2], a.c[3], (1-q)*.9); g.draw(D.anillo, a.x, a.y, 0, r, r, 128, 128) end
  for _, c in ipairs(chispas) do local q = 1-c.t/c.vida; g.setColor(c.c[1], c.c[2], c.c[3], q); g.draw(D.disco, c.x, c.y, math.atan2(c.vy, c.vx), c.tam*1.6/30, c.tam*.6/30, 32, 32) end
  for _, s in ipairs(senales) do local a = .55+.45*sin(s.t*22)
    if s.k == 'hueco' then for i = 0, 2 do g.setColor(.1, .35, .15, a); local x = s.x-30+i*26; g.polygon('fill', x-2, s.y-27, x+24, s.y, x-2, s.y+27, x+10, s.y); g.setColor(.55, 1, .55, a); g.polygon('fill', x, s.y-22, x+20, s.y, x, s.y+22, x+9, s.y) end
    elseif s.k == 'detras' then for i = 0, 2 do g.setColor(1, .25, .15, a); local x = 40+i*26; g.polygon('fill', x, s.y-24, x+22, s.y, x, s.y+24, x+10, s.y) end end end
  D.senales = senales
end
function D.cargaSombra() D.sh = g.newShader[[extern number golpe; vec4 effect(vec4 c, Image tex, vec2 uv, vec2 sc) { vec4 q = Texel(tex, uv); q.rgb = mix(q.rgb, vec3(1.0, 0.95, 0.8), golpe); return q*c; }]] end
return D
