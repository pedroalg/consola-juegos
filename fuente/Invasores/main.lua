-- Invasores: criaturas marinas del espacio. juego.lua calcula, dibujo.lua pinta; aquí van pantallas, controles y sonido.
io.stdout:setvbuf('no')
VERSION = '2.0'
local J, D, MUNDOS = require 'juego', require 'dibujo', require 'niveles'
local g = love.graphics
local W, H = 1280, 720
local sin, cos, abs, min, max, floor = math.sin, math.cos, math.abs, math.min, math.max, math.floor
local movil = love.system.getOS() == 'iOS' or love.system.getOS() == 'Android' or os.getenv('TACTIL') ~= nil
local esc, ox, oy = 1, 0, 0
local st, acc, reloj, tst = 'portada', 0, 0, 0
local mostrar, toques, arrastre = movil, {}, nil      -- mostrar: botones táctiles a la vista
local mundo, nivel = 1, 1
local prog, musica, arsenal = {}, true, nil           -- prog['arrecife.3'] = {estrellas, puntos}
local arsenalEntrada, resultado
local botones, foco = {}, 1
local S, mus, sonando = {}, {}, nil

---------------------------------------------------------------- letras (se crean al tamaño exacto de la pantalla)
local fuentes = {}
local function fuente(tam) local p = max(8, floor(tam*esc+.5)); if not fuentes[p] then fuentes[p] = g.newFont('font/baloo2-bold.ttf', p) end; return fuentes[p], p end
local function letra(s, x, y, tam, c, al, a)
  local f, p = fuente(tam); local k = tam/p; local w = f:getWidth(s)*k; g.setFont(f)
  if al == 'c' then x = x-w/2 elseif al == 'd' then x = x-w end; a = a or 1
  g.setColor(.03, .01, .12, .75*a); g.print(s, x+tam*.035, y+tam*.06, 0, k); g.setColor(c[1], c[2], c[3], a); g.print(s, x, y, 0, k); return w
end
local BL, AM, CI, RO, GR = { 1, 1, 1 }, { 1, .88, .45 }, { .5, .95, 1 }, { 1, .45, .75 }, { .72, .76, .95 }

---------------------------------------------------------------- guardado y sonido
local function guarda()
  local l = { 'musica '..(musica and 1 or 0) }
  for k, v in pairs(prog) do l[#l+1] = ('nivel %s %d %d'):format(k, v[1], v[2]) end
  if arsenal then l[#l+1] = ('arsenal %s %d %d %d'):format(arsenal.arma, arsenal.nivel, arsenal.misiles, arsenal.bombas) end
  love.filesystem.write('progreso.txt', table.concat(l, '\n'))
end
local function lee()
  for l in (love.filesystem.read('progreso.txt') or ''):gmatch('[^\n]+') do
    local k, e, p = l:match('^nivel (%S+) (%d+) (%d+)'); if k then prog[k] = { tonumber(e), tonumber(p) } end
    if l == 'musica 0' then musica = false end
    local a, n, m, b = l:match('^arsenal (%a+) (%d) (%d) (%d)'); if a == 'doble' or a == 'laser' then arsenal = { arma = a, nivel = max(1, min(3, tonumber(n))), misiles = min(2, tonumber(m)), bombas = min(3, tonumber(b)) } end
  end
end
local function clave(m, i) return MUNDOS[m].id..'.'..i end
local function abierto(m, i) return i == 1 or prog[clave(m, i-1)] ~= nil end
local VOL = { disparo = .32, laser = .3, misil = .35, coraza = .35, muere = .6, picado = .35, mejora = .8, explosion = .9, bomba = 1, rugido = .9, victoria = .8 }
local ultimo = {}
local function suena(n, tono, vol)
  local l = S[n]; if not l or (ultimo[n] and reloj-ultimo[n] < .045) then return end; ultimo[n] = reloj
  l.i = l.i%#l+1; local s = l[l.i]; s:stop(); s:setPitch((tono or 1)*(.94+love.math.random()*.12)); s:setVolume(VOL[n]*(vol or 1)); s:play()
end
local function ponMusica(n)
  if sonando ~= n then if sonando then mus[sonando]:stop() end; sonando = n; if n and musica then mus[n]:play() end
  elseif n and musica and not mus[n]:isPlaying() then mus[n]:play() end
  if not musica and n then mus[n]:pause() end
end
local SON = { disparo = { 'disparo' }, laser = { 'laser' }, misil = { 'misil' }, coraza = { 'coraza' }, rompe = { 'coraza', .7, 1.6 }, muere = { 'muere' }, picado = { 'picado' }, mejora = { 'mejora' }, herido = { 'explosion' }, perdido = { 'explosion', .8 }, sinescudo = { 'coraza', .6, 2 },
  estalla = { 'explosion', 1.2, .6 }, bomba = { 'bomba' }, jefe = { 'bomba', .8 }, rugido = { 'rugido' }, golpazo = { 'explosion', .8, .8 }, carga = { 'rugido', 1.5, .6 }, rayo = { 'bomba', 1.4, .7 }, ganado = { 'victoria' }, coral = { 'muere', 1.4, .5 }, pez = { 'mejora', .7, .5 }, tiro = { 'muere', 1.8, .3 } }
local function avisos()
  for _, a in ipairs(J.avisos) do D.aviso(a); local s = SON[a.t]; if s then suena(s[1], s[2], s[3]) end
    if a.t == 'herido' or a.t == 'golpazo' or a.t == 'jefe' then pcall(love.system.vibrate, .05) end end
  J.avisos = {}
end

---------------------------------------------------------------- pantallas
local function cambia(s) st = s; tst = 0; botones, foco = {}, 1; toques, arrastre = {}, nil end
local function boton(t, x, y, w, h, fn, extra) local b = { t = t, x = x, y = y, w = w, h = h, fn = fn }; for k, v in pairs(extra or {}) do b[k] = v end; botones[#botones+1] = b; return b end
local irMapa
local function empieza(i, ars)
  local n = MUNDOS[mundo].niveles[i]; nivel = i
  ars = ars or arsenal or {}; ars = { arma = ars.arma or 'doble', nivel = max(ars.nivel or 1, i >= 4 and 2 or 1), misiles = ars.misiles or 0, bombas = max(1, ars.bombas or 1) }
  arsenalEntrada = ars; D.limpia(); J.empieza(n, ars, D.coral); acc = 0; cambia('juego'); ponMusica(n.jefe and 'mus_jefe' or 'mus_nivel')
end
local function pausa()
  if st ~= 'juego' or J.fin then return end; cambia('pausa')
  boton('Seguir', 640, 300, 380, 66, function() cambia('juego') end)
  boton('Empezar el nivel de nuevo', 640, 380, 380, 66, function() empieza(nivel, arsenalEntrada) end)
  boton('Ir al mapa', 640, 460, 380, 66, function() irMapa() end)
  boton(musica and 'Música: sí' or 'Música: no', 640, 540, 380, 66, function(b) musica = not musica; b.t = musica and 'Música: sí' or 'Música: no'; ponMusica(sonando); guarda() end)
end
local NODOS = { { 170, 505 }, { 330, 395 }, { 480, 515 }, { 640, 420 }, { 610, 262 }, { 785, 225 }, { 865, 385 }, { 1080, 330 } }
irMapa = function(i)
  cambia('mapa'); ponMusica('mus_nivel'); D.limpia()
  local ult = 1
  for k = 1, #MUNDOS[mundo].niveles do local n = NODOS[k]; local ab = abierto(mundo, k); if ab then ult = k end
    boton(tostring(k), n[1], n[2], k == 8 and 190 or 92, k == 8 and 160 or 92, function() if ab then empieza(k) end end, { nodo = k, ab = ab }) end
  foco = i and abierto(mundo, i) and i or ult
end
local function termina()
  local gana = J.fin == 'ganado'; local ultimo_ = nivel == #MUNDOS[mundo].niveles
  resultado = { gana = gana, puntos = J.puntos, est = gana and J.estrellas() or 0, bono = J.bonoVidas }
  if gana then
    local k = clave(mundo, nivel); local a = prog[k]; resultado.record = not a or J.puntos > a[2]
    prog[k] = { max(a and a[1] or 0, resultado.est), max(a and a[2] or 0, J.puntos) }; arsenal = J.arsenal(); guarda()
  end
  cambia('fin')
  if gana and not ultimo_ then boton('Siguiente nivel', 640, 500, 380, 70, function() empieza(nivel+1) end) end
  if not gana then boton('Volver a intentarlo', 640, 500, 380, 70, function() empieza(nivel, arsenalEntrada) end) end
  boton('Mapa', 640, (gana and ultimo_) and 520 or 586, 380, 62, function() irMapa(gana and min(#MUNDOS[mundo].niveles, nivel+1) or nivel) end)
end
local function pulsa(b) if b and tst > .15 then suena('coraza', 1.7, .7); b.fn(b) end end

---------------------------------------------------------------- controles
local function area() local x, y, w, h = love.window.getSafeArea(); return x, y, w, h end
local function mandos()                               -- botones táctiles, en puntos de pantalla
  local x, y, w, h = area(); local pw, ph = g.getDimensions(); local u = min(min(pw, ph)/100, 4.2); local r = 10*u
  local b = y+h-3*u
  local l = { { a = 'izq', x = x+3*u+r, y = b-r, r = r }, { a = 'der', x = x+3*u+r*3.3, y = b-r, r = r }, { a = 'fuego', x = x+w-3*u-r*1.2, y = b-r*1.2, r = r*1.2 }, { a = 'bomba', x = x+w-3*u-r*1.2, y = b-r*3.55, r = r*.85 }, { a = 'pausa', x = x+w-3*u-r*.55, y = y+2.5*u+r*.55, r = r*.55 } }
  return l
end
local function cual(x, y) for _, b in ipairs(mandos()) do if (x-b.x)^2+(y-b.y)^2 < (b.r*1.28)^2 then return b.a end end end
local function campo(x, y) return (x-ox)/esc, (y-oy)/esc end
local function tocaMenu(x, y)
  if st == 'portada' then if tst > .3 then suena('mejora'); irMapa() end; return end
  x, y = campo(x, y); for i, b in ipairs(botones) do if abs(x-b.x) < b.w/2+8 and abs(y-b.y) < b.h/2+6 then foco = i; pulsa(b); return end end
end
function love.touchpressed(id, x, y)
  mostrar = true
  if st ~= 'juego' then tocaMenu(x, y) return end
  local a = cual(x, y)
  if a == 'pausa' then pausa() elseif a == 'bomba' then J.bomba(); toques[id] = 'nada'
  elseif a then toques[id] = a else toques[id] = 'nave'; arrastre = { id = id, x = x, n = J.nave.x } end
end
function love.touchmoved(id, x, y)
  local a = toques[id]; if not a then return end
  if a == 'nave' then if arrastre and arrastre.id == id then
      arrastre.d = max(45, min(W-45, arrastre.n+(x-arrastre.x)/esc*1.25)) end
  elseif a == 'izq' or a == 'der' then local n = cual(x, y); if n == 'izq' or n == 'der' then toques[id] = n end end
end
function love.touchreleased(id) if arrastre and arrastre.id == id then arrastre = nil end; toques[id] = nil end
function love.mousepressed(x, y, b, istouch) if not istouch and b == 1 and st ~= 'juego' then tocaMenu(x, y) end end
local function mueveFoco(dx, dy)
  if #botones == 0 then return end
  if st == 'mapa' then local d = (dx ~= 0 and dx) or -dy; foco = max(1, min(#botones, foco+d)); if not botones[foco].ab then foco = foco-d end
  else foco = (foco-1+(dy ~= 0 and dy or dx))%#botones+1 end
  foco = max(1, foco)
end
local function acepta() if st == 'portada' then if tst > .3 then suena('mejora'); irMapa() end else pulsa(botones[foco]) end end
local function atras() if st == 'juego' then pausa() elseif st == 'pausa' then cambia('juego') elseif st == 'fin' then irMapa(nivel) elseif st == 'mapa' then cambia('portada') end end
function love.keypressed(k)
  mostrar = false; arrastre = nil
  if love.keyboard.isDown('lgui', 'rgui') then return end
  if k == 'escape' or k == 'p' then atras() return end
  if k == 'm' then musica = not musica; ponMusica(sonando); guarda() return end
  if st == 'juego' then if k == 'x' or k == 'b' or k == 'down' or k == 's' then J.bomba() end return end
  if k == 'return' or k == 'space' or k == 'z' or k == 'kpenter' then acepta()
  elseif k == 'left' or k == 'a' then mueveFoco(-1, 0) elseif k == 'right' or k == 'd' then mueveFoco(1, 0)
  elseif k == 'up' or k == 'w' then mueveFoco(0, -1) elseif k == 'down' or k == 's' then mueveFoco(0, 1) end
end
function love.gamepadpressed(j, b)
  mostrar = false; arrastre = nil
  if b == 'back' or j:isGamepadDown('back') then return end
  if b == 'start' then if st == 'juego' or st == 'pausa' then atras() else acepta() end return end
  if st == 'juego' then if b == 'b' or b == 'y' or b == 'leftshoulder' then J.bomba() end return end
  if b == 'a' then acepta() elseif b == 'b' then atras()
  elseif b == 'dpleft' then mueveFoco(-1, 0) elseif b == 'dpright' then mueveFoco(1, 0) elseif b == 'dpup' then mueveFoco(0, -1) elseif b == 'dpdown' then mueveFoco(0, 1) end
end
local ejes = {}
function love.gamepadaxis(j, e, v)                    -- el stick también mueve por los menús
  if abs(v) > .5 then mostrar = false end
  if st == 'juego' or (e ~= 'leftx' and e ~= 'lefty') then return end
  local d = v > .6 and 1 or v < -.6 and -1 or abs(v) < .3 and 0 or nil
  if d and d ~= (ejes[e] or 0) then ejes[e] = d; if d ~= 0 then if e == 'leftx' then mueveFoco(d, 0) else mueveFoco(0, d) end end end
end
local function control()
  local x, f = 0, false; local k = love.keyboard.isDown
  if k('left', 'a') then x = x-1 end; if k('right', 'd') then x = x+1 end; if k('space', 'z', 'up', 'w') then f = true end
  for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then
    local a = j:getGamepadAxis('leftx'); if abs(a) > .18 then x = x+a end
    if j:isGamepadDown('dpleft') then x = x-1 end; if j:isGamepadDown('dpright') then x = x+1 end
    if j:isGamepadDown('a') or j:isGamepadDown('x') or j:isGamepadDown('rightshoulder') or j:getGamepadAxis('triggerright') > .4 then f = true end
  end end
  for _, a in pairs(toques) do if a == 'izq' then x = x-1 elseif a == 'der' then x = x+1 elseif a == 'fuego' or a == 'nave' then f = true end end
  if x ~= 0 and arrastre then arrastre.n = arrastre.n+(J.nave.x-(arrastre.d or J.nave.x)); arrastre.d = nil end
  return { x = max(-1, min(1, x)), fuego = f, destino = x == 0 and arrastre and arrastre.d or nil }
end
function love.focus(f) if not f then pausa(); if sonando then mus[sonando]:pause() end else ponMusica(sonando) end end
function love.visible(v) if not v then pausa() end end

---------------------------------------------------------------- dibujo de pantallas
local function estrella(x, y, r, llena, a)
  local p = {}; for i = 0, 9 do local q = i%2 == 0 and r or r*.46; local an = -math.pi/2+i*math.pi/5; p[#p+1] = x+cos(an)*q; p[#p+1] = y+sin(an)*q end
  if llena then g.setColor(1, .82, .25, a or 1) else g.setColor(.2, .18, .4, .85*(a or 1)) end
  for _, t in ipairs(love.math.triangulate(p)) do g.polygon('fill', t) end
  g.setColor(1, 1, 1, (llena and .9 or .35)*(a or 1)); g.setLineWidth(max(1.5, r*.09)); g.polygon('line', p)
end
local function dibujaBotones()
  for i, b in ipairs(botones) do if not b.nodo then local f = i == foco
    g.setColor(f and .2 or .07, f and .5 or .06, f and .75 or .22, .9); g.rectangle('fill', b.x-b.w/2, b.y-b.h/2, b.w, b.h, b.h/2.2)
    g.setColor(.5, .95, 1, f and 1 or .35); g.setLineWidth(f and 3.5 or 2); g.rectangle('line', b.x-b.w/2, b.y-b.h/2, b.w, b.h, b.h/2.2)
    letra(b.t, b.x, b.y-b.h*.36, b.h*.43, BL, 'c') end end
end
local function velo(a) g.origin(); g.setColor(.02, .01, .1, a); g.rectangle('fill', 0, 0, g.getDimensions()); g.translate(ox, oy); g.scale(esc) end
local function corazon(x, y, k, a) g.setColor(1, .28, .45, a); g.circle('fill', x-5*k, y-3*k, 6*k, 20); g.circle('fill', x+5*k, y-3*k, 6*k, 20); g.polygon('fill', x-10.4*k, y-.6*k, x+10.4*k, y-.6*k, x, y+11*k) end
local function marcador()
  letra(tostring(J.puntos), 106, 12, 34, BL); if J.mult > 1 then letra('x'..J.mult, 106, 50, 24, { .5, 1, .85 }) end
  local x = 1186; for i = 1, J.vidas do corazon(x-(i-1)*34, 34, 1.25, 1) end
  local n = J.nave; g.setColor(1, 1, 1)
  D.pon(D.img[n.arma == 'laser' and 'm_laser' or 'm_doble'], 1190, 82, 38); letra(tostring(n.nivel), 1163, 66, 24, BL, 'd'); g.setColor(1, 1, 1)
  local q = 1118; if n.misiles > 0 then D.pon(D.img.m_misil, q, 82, 38); letra(tostring(n.misiles), q-27, 66, 24, BL, 'd'); q = q-72 end; g.setColor(1, 1, 1, n.bombas > 0 and 1 or .35)
  D.pon(D.img.m_bomba, q, 82, 38); letra(tostring(n.bombas), q-27, 66, 24, BL, 'd')
  local b = J.jefe
  if b and not b.muere then
    letra('La Reina del Arrecife', 640, 6, 20, BL, 'c'); g.setColor(.05, .02, .15, .8); g.rectangle('fill', 400, 34, 480, 14, 7); g.setColor(1, .3+.3*b.golpe, .55); g.rectangle('fill', 402, 36, 476*max(0, b.vida/b.max), 10, 5)
    g.setColor(1, 1, 1, .6); for _, k in ipairs{ .33, .66 } do g.rectangle('fill', 401+476*k, 34, 2, 14) end
  end
  local a = min(1, J.t*3)*min(1, max(0, 3-J.t))
  if a > 0 then letra('Nivel '..nivel..' · '..J.nivel.nombre, 640, 400, 48, BL, 'c', a); letra(J.nivel.aviso, 640, 462, 27, AM, 'c', a) end
  if J.t < 7 and J.t > 3.2 and nivel == 1 then letra(mostrar and 'Arrastra el dedo para mover la nave, o usa los botones' or 'Flechas para moverte · Espacio dispara · X lanza la bomba', 640, 420, 26, CI, 'c', min(1, 7-J.t)) end
end
local function dibujaMandos()
  g.origin()
  for _, b in ipairs(mandos()) do
    local on = false; for _, a in pairs(toques) do on = on or a == b.a end; local q = b.r*.42
    g.setColor(.08, .07, .28, on and .65 or .32); g.circle('fill', b.x, b.y, b.r, 48); g.setColor(.7, .95, 1, on and 1 or .5); g.setLineWidth(max(1.5, b.r*.05)); g.circle('line', b.x, b.y, b.r, 48)
    if b.a == 'izq' then g.polygon('fill', b.x-q, b.y, b.x+q*.7, b.y-q, b.x+q*.7, b.y+q) elseif b.a == 'der' then g.polygon('fill', b.x+q, b.y, b.x-q*.7, b.y-q, b.x-q*.7, b.y+q)
    elseif b.a == 'pausa' then g.rectangle('fill', b.x-q*.8, b.y-q, q*.55, q*2); g.rectangle('fill', b.x+q*.25, b.y-q, q*.55, q*2)
    elseif b.a == 'fuego' then for s = 0, 1 do local y = b.y+s*q*.85-q*.2; g.polygon('fill', b.x, y-q*.75, b.x+q*.85, y+q*.1, b.x+q*.85, y+q*.5, b.x, y-q*.3); g.polygon('fill', b.x, y-q*.75, b.x-q*.85, y+q*.1, b.x-q*.85, y+q*.5, b.x, y-q*.3) end
    else g.setColor(1, 1, 1, J.nave.bombas > 0 and .9 or .3); D.pon(D.img.m_bomba, b.x, b.y, b.r*1.35) end
  end
end
local function portada()
  local t = D.t
  for i, q in ipairs{ { 'm', 'medusa', 170, 235, 150 }, { 'r', 'raya', 1105, 215, 205 }, { 'n', 'nautilus', 1060, 480, 160 }, { 'c', 'cangrejo', 215, 495, 170 } } do
    g.setBlendMode('add'); D.luzEn(q[3], q[4]+sin(t*1.4+i)*14, q[5]*.9, i == 1 and RO or i == 2 and CI or i == 3 and { .7, .45, 1 } or { 1, .55, .25 }, .35); g.setBlendMode('alpha')
    D.criatura(q[1], q[2], q[3], q[4]+sin(t*1.4+i)*14, q[5], i, 0, sin(t+i)*.05) end
  local s = D.sh; g.setShader(s); s:send('t', t%(2*math.pi)); s:send('modo', 3); s:send('golpe', 0); g.setColor(.75, .7, .85); D.pon(D.img.jefe, 640, 205+sin(t)*7, 640); g.setShader()
  D.nave(640, 560+sin(t*2)*6, 128, 0)
  letra('INVASORES', 640, 318, 118, BL, 'c')
  if sin(t*4) > -.5 then letra(mostrar and 'Toca la pantalla' or 'Pulsa Intro o A', 640, 648, 32, AM, 'c') end
  letra('v'..VERSION, 1262, 690, 16, GR, 'd', .7)
end
local function mapa()
  local m = MUNDOS[mundo]; local tot = 0
  for i = 1, #m.niveles do local p = prog[clave(mundo, i)]; tot = tot+(p and p[1] or 0) end
  letra('Mundo '..mundo, 640, 22, 26, CI, 'c'); letra(m.nombre, 640, 46, 54, BL, 'c'); estrella(1130, 52, 18, true); letra(tot..' / '..#m.niveles*3, 1158, 32, 30, BL)
  for i = 1, #m.niveles-1 do local a, b = NODOS[i], NODOS[i+1]; local ab = abierto(mundo, i+1); local n = 9
    for k = 1, n do local q = k/(n+1); local x, y = a[1]+(b[1]-a[1])*q, a[2]+(b[2]-a[2])*q-sin(q*math.pi)*16
      if ab then g.setBlendMode('add'); D.luzEn(x, y, 14, CI, .9); g.setBlendMode('alpha') else g.setColor(.5, .5, .75, .45); g.circle('fill', x, y, 3, 12) end end end
  for i, b in ipairs(botones) do
    local f = i == foco; local p = prog[clave(mundo, i)]; local r = 40+(f and 5+2*sin(D.t*5) or 0)
    if f then g.setBlendMode('add'); D.luzEn(b.x, b.y, i == 8 and 190 or 110, CI, .75); g.setBlendMode('alpha') end
    if i == 8 then
      local s = D.sh; g.setShader(s); s:send('t', D.t%(2*math.pi)); s:send('modo', 3); s:send('golpe', 0); if b.ab then g.setColor(1, 1, 1) else g.setColor(.12, .09, .25) end; D.pon(D.img.jefe, b.x, b.y, f and 262 or 240); g.setShader()
      if not b.ab then letra('?', b.x, b.y-46, 60, GR, 'c') end
    else
      g.setColor(b.ab and .1 or .08, b.ab and .28 or .08, b.ab and .52 or .2, .95); g.circle('fill', b.x, b.y, r, 48); g.setColor(b.ab and .5 or .35, b.ab and .95 or .35, b.ab and 1 or .55, b.ab and 1 or .7); g.setLineWidth(f and 5 or 3); g.circle('line', b.x, b.y, r, 48)
      letra(b.t, b.x, b.y-32, 44, b.ab and BL or { .45, .45, .65 }, 'c')
    end
    if b.ab then for s = -1, 1 do estrella(b.x+s*27, b.y+(i == 8 and 100 or 62)-abs(s)*4, 12, p and p[1] >= s+2) end end
  end
  local n = m.niveles[foco]; local p = prog[clave(mundo, foco)]
  g.setColor(.04, .03, .16, .8); g.rectangle('fill', 290, 622, 700, 78, 26); letra(foco..'. '..n.nombre, 640, 624, 34, BL, 'c')
  letra(p and ('Récord: '..p[2]) or (mostrar and 'Tócalo para jugar' or 'Intro o A para jugar'), 640, 664, 22, AM, 'c')
end
local function fin()
  local r = resultado; velo(.55*min(1, tst*3))
  if r.gana then
    local ult = nivel == #MUNDOS[mundo].niveles
    letra(ult and '¡Arrecife liberado!' or '¡Nivel superado!', 640, 96, 70, BL, 'c')
    for i = 1, 3 do local q = max(0, min(1, tst*3-i*.55)); estrella(640+(i-2)*128, 262-(i == 2 and 14 or 0), 52*(1+(1-q)*.8), r.est >= i, q) end
    letra(r.puntos..' puntos', 640, 340, 44, AM, 'c'); letra(r.record and '¡Nuevo récord!' or r.est == 3 and 'Sin un solo golpe' or 'Tres estrellas si no te tocan', 640, 394, 26, CI, 'c')
    if ult then letra('Próximo mundo: '..MUNDOS[mundo].siguiente, 640, 440, 28, RO, 'c') end
  else letra('Te han hundido', 640, 150, 74, BL, 'c'); letra(J.jefe and not J.jefe.muere and ('A la Reina le quedaba un '..math.ceil(J.jefe.vida/J.jefe.max*100)..' %') or r.puntos..' puntos', 640, 270, 36, AM, 'c'); letra('Conservas las mejoras con las que empezaste', 640, 330, 26, CI, 'c') end
  dibujaBotones()
end

---------------------------------------------------------------- LÖVE
function love.load()
  g.setDefaultFilter('linear', 'linear', 4); D.carga(); D.mundo(MUNDOS[1].id); lee()
  for n in pairs(VOL) do local d = love.sound.newSoundData('snd/'..n..'.ogg'); S[n] = { i = 0 }; for i = 1, (n == 'muere' or n == 'coraza' or n == 'disparo') and 5 or 3 do S[n][i] = love.audio.newSource(d) end end
  for _, n in ipairs{ 'mus_nivel', 'mus_jefe' } do mus[n] = love.audio.newSource('snd/'..n..'.ogg', 'static'); mus[n]:setLooping(true); mus[n]:setVolume(.5) end
  J.empieza(MUNDOS[1].niveles[1], nil, nil); ponMusica('mus_nivel')
  if love.filesystem.getInfo('dev.lua') then require('dev')({ J = J, empieza = empieza, irMapa = irMapa, pausa = pausa, prog = prog, st = function() return st end, control = function(f) control = f or control end, mandos = mandos, mostrar = function() return mostrar end }) end
end
function love.update(dt)
  dt = min(dt, .1); reloj = reloj+dt; tst = tst+dt
  if st == 'juego' then
    acc = acc+dt
    while acc >= 1/60 and st == 'juego' do J.paso(control()); acc = acc-1/60; avisos(); if J.fin and J.tfin > (J.fin == 'ganado' and 1.9 or 1.6) then termina() end end
  end
  if st ~= 'pausa' then D.pasa(dt) end
end
function love.draw()
  local w, h = g.getDimensions(); local e = min(w/W, h/H)
  if e ~= esc then esc = e; fuentes = {} end
  ox, oy = (w-W*esc)/2, (h-H*esc)/2
  local enjuego = st == 'juego' or st == 'pausa' or st == 'fin'
  local q = D.sacude*esc; local sx, sy = (love.math.random()-.5)*q, (love.math.random()-.5)*q
  if st == 'pausa' then sx, sy = 0, 0 end
  g.origin(); g.translate(sx, sy)
  D.dibujaFondo(w, h, enjuego and (J.nave.x-640)/640 or sin(D.t*.2), enjuego and J.nivel.tinte, enjuego and J.nivel.espejo, enjuego and .72 or .85)
  g.origin(); g.translate(ox+sx, oy+sy); g.scale(esc)
  if enjuego then
    D.campo()
    for _, a in ipairs(D.textos) do local k = a.t/a.vida; letra(a.s, a.x, a.y-a.tam*.6-40*k, a.tam, a.c, 'c', min(1, (1-k)*2.5)) end
    g.origin(); g.translate(ox, oy); g.scale(esc); if st == 'juego' then marcador() end
    if D.fogonazo > 0 then g.origin(); if D.rojo then g.setColor(1, .1, .25, D.fogonazo*.7) else g.setColor(.8, .95, 1, D.fogonazo) end; g.rectangle('fill', 0, 0, w, h); g.translate(ox, oy); g.scale(esc) end
    if st == 'pausa' then velo(.6); letra('Pausa', 640, 140, 80, BL, 'c'); dibujaBotones() elseif st == 'fin' then fin() elseif mostrar then dibujaMandos() end
  elseif st == 'portada' then portada() else mapa() end
  g.origin(); g.setColor(1, 1, 1)
end
