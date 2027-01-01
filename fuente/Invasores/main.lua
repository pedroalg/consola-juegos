-- Invasores: criaturas marinas del espacio. juego.lua calcula, dibujo.lua pinta; aquí van pantallas, controles y sonido.
io.stdout:setvbuf('no')
VERSION = require 'version'
local J, D, R, MUNDOS = require 'juego', require 'dibujo', require 'red', require 'niveles'
local g = love.graphics
local W, H = 1280, 720
local sin, cos, abs, min, max, floor = math.sin, math.cos, math.abs, math.min, math.max, math.floor
local movil = love.system.getOS() == 'iOS' or love.system.getOS() == 'Android' or os.getenv('TACTIL') ~= nil
local esc, ox, oy = 1, 0, 0
local st, acc, reloj, tst = 'portada', 0, 0, 0
local mostrar, toques, arrastre = movil, {}, nil      -- mostrar: botones táctiles a la vista
local mundo, nivel = 1, 1
local prog, musica, arsenal = {}, true, nil           -- prog['arrecife.3'] = {estrellas, puntos}
local arsenal2, entrada, resultado = nil, {}, nil      -- entrada: con qué mejoras se empezó el nivel
local modo, nota, notaT = 'solo', nil, 0               -- 'solo', 'mandos' (dos en este aparato) o 'red' (dos consolas)
local function enRed() return modo == 'red' and R.listo() end
local function invitada() return enRed() and not R.anfitrion() end
local function dice(s, t) nota, notaT = s, t or 4 end
local botones, foco = {}, 1
local flechas = {}                                     -- las de cambiar de mundo en el mapa: [-1] y [1]
local V = { on = false, H = 1080 }                      -- con el aparato de pie, los menús usan un lienzo de 640 de ancho y alto V.H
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
  for i, a in pairs{ arsenal or false, arsenal2 or false } do if a then l[#l+1] = ('arsenal%s %s %d %d %d'):format(i == 2 and '2' or '', a.arma, a.nivel, a.misiles, a.bombas) end end
  love.filesystem.write('progreso.txt', table.concat(l, '\n'))
end
local function lee()
  for l in (love.filesystem.read('progreso.txt') or ''):gmatch('[^\n]+') do
    local k, e, p = l:match('^nivel (%S+) (%d+) (%d+)'); if k then prog[k] = { tonumber(e), tonumber(p) } end
    if l == 'musica 0' then musica = false end
    local z, a, n, m, b = l:match('^arsenal(2?) (%a+) (%d) (%d) (%d)'); if a == 'doble' or a == 'laser' then local t = { arma = a, nivel = max(1, min(5, tonumber(n))), misiles = min(2, tonumber(m)), bombas = min(3, tonumber(b)) }; if z == '2' then arsenal2 = t else arsenal = t end end
  end
end
local function clave(m, i, doble) return (doble and 'doble.' or '')..MUNDOS[m].id..'.'..i end
local function logro(m, i)                            -- estrellas y récord de ese nivel en el modo elegido; la invitada ve los de la otra
  if invitada() then local o = R.otra; return o and o.e[i] and o.e[i] > 0 and { o.e[i], o.r[i] or 0 } or nil end
  return prog[clave(m, i, modo ~= 'solo')]
end
local function abierto(m, i)
  if invitada() then return R.otra ~= nil and (i == 1 or (R.otra.a[i] or 0) == 1) end
  if i == 1 then m, i = m-1, 9; if m == 0 then return true end end      -- a un mundo se entra venciendo al jefe del anterior
  return prog[clave(m, i-1)] ~= nil or prog[clave(m, i-1, true)] ~= nil
end
local VOL = { disparo = .32, laser = .3, misil = .35, coraza = .35, muere = .6, picado = .35, mejora = .8, explosion = .9, bomba = 1, hielo = .4, rayito = .45, rugido = .9, victoria = .8 }
local ultimo = {}
local function suena(n, tono, vol)
  local l = S[n]; if not l or (ultimo[n] and reloj-ultimo[n] < .045) then return end; ultimo[n] = reloj
  l.i = l.i%#l+1; local s = l[l.i]; s:stop(); s:setPitch((tono or 1)*(.94+love.math.random()*.12)); s:setVolume(VOL[n]*(vol or 1)); s:play()
end
local function ponMusica(n, tono)
  if n and not mus[n] then mus[n] = love.audio.newSource('snd/'..n..'.ogg', 'stream'); mus[n]:setLooping(true); mus[n]:setVolume(.5) end
  if n and tono then mus[n]:setPitch(tono) end
  if sonando ~= n then if sonando then mus[sonando]:stop() end; sonando = n; if n and musica then mus[n]:play() end
  elseif n and musica and not mus[n]:isPlaying() then mus[n]:play() end
  if not musica and n then mus[n]:pause() end
end
local function musicaMundo() ponMusica(mundo == 1 and 'mus_nivel' or 'mus_'..MUNDOS[mundo].id) end
local SON = { hielo = { 'hielo' }, rayito = { 'rayito' }, apunta = { 'rayito', 1.9, .7 }, disparo = { 'disparo' }, laser = { 'laser' }, misil = { 'misil' }, coraza = { 'coraza' }, rompe = { 'coraza', .7, 1.6 }, muere = { 'muere' }, picado = { 'picado' }, mejora = { 'mejora' }, herido = { 'explosion' }, perdido = { 'explosion', .8 }, sinescudo = { 'coraza', .6, 2 }, caida = { 'explosion', .7 }, vuelve = { 'mejora', 1.3, 1.2 },
  estalla = { 'explosion', 1.2, .6 }, bomba = { 'bomba' }, jefe = { 'bomba', .8 }, rugido = { 'rugido' }, golpazo = { 'explosion', .8, .8 }, carga = { 'rugido', 1.5, .6 }, rayo = { 'bomba', 1.4, .7 }, ganado = { 'victoria' }, coral = { 'muere', 1.4, .5 }, pez = { 'mejora', .7, .5 }, tiro = { 'muere', 1.8, .3 } }
local function avisos()
  for _, a in ipairs(J.avisos) do D.aviso(a); local s = SON[a.t]; if s then suena(s[1], s[2], s[3]) end
    if a.t == 'herido' or a.t == 'golpazo' or a.t == 'jefe' then pcall(love.system.vibrate, .05) end end
  J.avisos = {}
end

---------------------------------------------------------------- pantallas
local function cambia(s) st = s; tst = 0; botones, foco = {}, 1; toques, arrastre = {}, nil end
local function boton(t, x, y, w, h, fn, extra) local b = { t = t, x = x, y = y, w = w, h = h, fn = fn }; for k, v in pairs(extra or {}) do b[k] = v end; botones[#botones+1] = b; return b end
local irMapa, empieza
local function pads() local l = {}; for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then l[#l+1] = j end end; return l end
local function dueno(j) local l = pads(); if modo ~= 'mandos' or (#l > 1 and j == l[1]) then return 1 end; return 2 end   -- con un solo mando, el 1 usa la pantalla o el teclado
local function ajusta(a, i, m) a = a or {}; m = m or mundo   -- por lejos que se empiece, con un mínimo para ese mundo
  return { arma = a.arma == 'laser' and 'laser' or 'doble', nivel = max(floor(R.num(a.nivel, 1, 5) or 1), i == 8 and MUNDOS[m].tope-1 or m > 3 and 3 or (m > 1 or i >= 4) and 2 or 1), misiles = R.num(a.misiles, 0, 2) or 0, bombas = max(1, R.num(a.bombas, 0, 3) or 1) } end
local function arranca(i, a1, a2, yo)                 -- las dos consolas pasan por aquí
  local n = MUNDOS[mundo].niveles[i]; nivel = i; entrada = { a1, a2 }; D.limpia(); J.empieza(n, a1, D.coral, a2, yo, a2 and modo == 'red'); J.eco = yo == 2; J.eligio = modo == 'red' and a2 ~= nil
  acc = 0; nota = nil; cambia('juego'); if not n.jefe then musicaMundo() elseif mundo == #MUNDOS then ponMusica('mus_jefefinal') else ponMusica('mus_jefe', ({ 1, .92, 1.05, .97 })[mundo]) end
end
empieza = function(i, a1, a2)
  if modo ~= 'solo' and not a1 then a2 = a2 or (modo == 'red' and R.otra and R.otra.ars or arsenal2) end
  a1 = ajusta(a1 or arsenal, i); a2 = modo ~= 'solo' and ajusta(a2, i) or nil
  if modo == 'red' then
    if invitada() then return end
    if not (R.otra and R.otra.en) then dice(R.nombre()..' todavía no está en el mapa a dobles') return end
    R.empieza(R.partida%9000+1); R.envia{ t = 'empieza', p = R.partida, m = mundo, i = i, a = a1, b = a2 }
  end
  arranca(i, a1, a2, 1)
end
local function dejaDobles() R.envia{ t = 'sal' }; modo = 'solo'; irMapa() end
local function ponPausa()
  cambia('pausa')
  boton('Seguir', 640, 300, 380, 66, function() R.envia{ t = 'pausa', on = false }; cambia('juego') end)
  if invitada() then boton('Dejar el juego a dobles', 640, 380, 380, 66, dejaDobles)
  else
    boton('Empezar el nivel de nuevo', 640, 380, 380, 66, function() empieza(nivel, entrada[1], entrada[2]) end)
    boton('Ir al mapa', 640, 460, 380, 66, function() irMapa() end) end
  boton(musica and 'Música: sí' or 'Música: no', 640, invitada() and 460 or 540, 380, 66, function(b) musica = not musica; b.t = musica and 'Música: sí' or 'Música: no'; ponMusica(sonando); guarda() end)
end
local function pausa()
  if st ~= 'juego' or J.fin then return end; ponPausa(); if modo == 'red' then R.envia{ t = 'pausa', on = true } end
end
local NODOS = { { 170, 505 }, { 330, 395 }, { 480, 515 }, { 640, 420 }, { 610, 262 }, { 785, 225 }, { 865, 385 }, { 1080, 330 } }
local MODOS = { solo = 'Un jugador', mandos = 'A dobles aquí', red = 'A dobles en red' }
local function cambiaModo()
  local l = { 'solo' }; if #pads() > 0 then l[#l+1] = 'mandos' end; if R.listo() then l[#l+1] = 'red' end
  if #l == 1 then dice('Para jugar a dobles, conecta otra Consola desde los cartuchos o un mando a este aparato', 7) return end
  local k = 1; for i, m in ipairs(l) do if m == modo then k = i end end
  modo = l[k%#l+1]; irMapa()
  if modo == 'mandos' then dice(#pads() > 1 and 'Un mando para cada uno' or movil and 'Nave azul: pantalla o teclado · Nave roja: mando' or 'Nave azul: teclado · Nave roja: mando', 6) end
end
local function vaMundo(m, i) mundo = m; D.mundo(MUNDOS[m].id); irMapa(i) end
local function pasaMundo(s)                           -- flechas del mapa
  local m = mundo+s; if invitada() or not MUNDOS[m] then return end
  if not abierto(m, 1) then dice('Para entrar, vence '..MUNDOS[mundo].jefe.a:gsub('^A ', 'a '):gsub('^Al ', 'al '), 4) return end
  suena('picado', 1.2); vaMundo(m, s < 0 and 8 or 1); tst = .2
end
irMapa = function(i)
  cambia('mapa'); musicaMundo(); D.limpia()
  local ult = 1
  for k = 1, #MUNDOS[mundo].niveles do local n = NODOS[k]; local ab = abierto(mundo, k); if ab then ult = k end
    boton(tostring(k), n[1], n[2], k == 8 and 190 or 92, k == 8 and 160 or 92, function() if ab then empieza(k) end end, { nodo = k, ab = ab }) end
  foco = i and abierto(mundo, i) and i or ult
  flechas = {}
  if not invitada() then for s = -1, 1, 2 do if MUNDOS[mundo+s] then local b = boton('', 640+s*385, 70, 72, 72, function() pasaMundo(s) end, { flecha = s, ab = true, cerrado = not abierto(mundo+s, 1) }); b.i = #botones; flechas[s] = b end end end
  boton(MODOS[modo], 1128, 661, 250, 58, cambiaModo, { modo = true })
end
local function textoSala()                            -- lo que se cuentan las dos consolas en el mapa
  local e, r, a = {}, {}, {}; for i = 1, #MUNDOS[mundo].niveles do local p = prog[clave(mundo, i, true)]; e[i], r[i], a[i] = p and p[1] or 0, p and p[2] or 0, abierto(mundo, i) and 1 or 0 end
  return { t = 'sala', en = modo == 'red' and (st == 'mapa' or st == 'portada' or (st == 'fin' or st == 'final') and J.duo), mapa = st == 'mapa', m = mundo, f = st == 'mapa' and botones[foco] and botones[foco].nodo or 1, e = e, r = r, a = a, ars = arsenal or { arma = 'doble', nivel = 1, misiles = 0, bombas = 1 } }
end
local salaT, salaEn = 0, nil
local function mandaSala(dt)
  if not R.sesion or st == 'juego' or st == 'pausa' then salaT = 0 return end
  salaT = salaT-dt; local en = st..modo..foco; if salaT <= 0 or en ~= salaEn then salaT, salaEn = 1, en; R.envia(textoSala()) end
end
local function apuntaLogro(est, pts, doble)
  local k = clave(mundo, nivel, doble); local a = prog[k]; local rec = not a or pts > a[2]
  prog[k] = { max(a and a[1] or 0, est), max(a and a[2] or 0, pts) }; return rec
end
local verFinal
verFinal = function()
  D.final = D.final or g.newImage('img/final.jpg', { mipmaps = true }); cambia('final'); D.limpia(); ponMusica('mus_final')
  if J.duo and J.eco then return end
  boton('Volver al mapa', 640, 652, 380, 62, function() irMapa(8) end)
end
local function termina(m)                             -- m: lo que manda la anfitriona a la invitada
  local gana = J.fin == 'ganado'; local ultimo_ = nivel == #MUNDOS[mundo].niveles; local duo = J.duo
  local pts = J.total(); resultado = { gana = gana, puntos = pts, est = gana and J.estrellas() or 0, duo = duo and { J.naves[1].puntos, J.naves[2].puntos } }
  if m then resultado.est, resultado.duo, resultado.puntos = m.est, { m.p1, m.p2 }, m.p1+m.p2 end
  if gana then
    resultado.record = apuntaLogro(resultado.est, resultado.puntos, duo)
    arsenal = J.arsenal(); if duo and modo == 'mandos' then arsenal2 = J.arsenal(J.naves[2]) end; guarda()
  end
  cambia('fin')
  local fuera = gana and ultimo_; local sig = fuera and MUNDOS[mundo+1]
  if duo and modo == 'red' and not m then R.envia{ t = 'fin', p = R.partida, gana = gana, est = resultado.est, p1 = J.naves[1].puntos, p2 = J.naves[2].puntos } end
  if duo and J.eco then boton('Dejar el juego a dobles', 640, 586, 380, 62, dejaDobles) return end
  local a2 = duo and J.arsenal(J.naves[2]) or nil
  if gana and not ultimo_ then boton('Siguiente nivel', 640, 500, 380, 70, function() empieza(nivel+1, arsenal, a2) end) end
  if not gana then boton('Volver a intentarlo', 640, 500, 380, 70, function() empieza(nivel, entrada[1], entrada[2]) end) end
  if fuera then boton(sig and 'Siguiente mundo' or 'Ver el final', 640, 500, 380, 70, function() if sig then vaMundo(mundo+1, 1) else R.envia{ t = 'final' }; verFinal() end end) end
  if sig or not fuera then boton('Mapa', 640, 586, 380, 62, function() irMapa(gana and min(#MUNDOS[mundo].niveles, nivel+1) or nivel) end) end
end
---------------------------------------------------------------- la otra consola
R.al('junta', function() if st == 'mapa' or st == 'portada' then modo = 'red'; if st == 'mapa' then irMapa(); dice('Conectado con '..R.nombre()..': ya podéis jugar a dobles', 5) end
  elseif modo == 'solo' then dice(R.nombre()..' se ha conectado: en el mapa podéis jugar a dobles', 5) end end)
R.al('corta', function()
  if modo ~= 'red' then return end; local jugaba = J.eligio and (st == 'juego' or st == 'pausa'); local eco = J.eco; modo = 'solo'; J.eligio = false
  if jugaba and not eco then J.sueltaPareja(); if st == 'pausa' then ponPausa() end; dice('Se ha cortado la conexión: sigues tú', 5)
  elseif jugaba or st == 'mapa' or (st == 'fin' or st == 'final') and J.duo then irMapa(); dice('Se ha cortado la conexión con la otra consola', 5) end
end)
R.al('sala', function(m)
  local ars = type(m.ars) == 'table' and m.ars; if not ars or type(m.e) ~= 'table' or type(m.r) ~= 'table' or type(m.a) ~= 'table' then return end
  local o = { en = m.en == true, f = R.num(m.f, 1, 8) or 1, ars = ajusta(ars, 1, 1), e = {}, r = {}, a = {} }
  for i = 1, 8 do o.e[i], o.r[i], o.a[i] = floor(R.num(m.e[i], 0, 3) or 0), floor(R.num(m.r[i], 0, 1e8) or 0), R.num(m.a[i], 0, 1) or 0 end
  local antes = R.otra; R.otra = o; local otro = invitada() and MUNDOS[m.m] and m.m ~= mundo and (st == 'mapa' or m.mapa == true and o.en and J.eco and (st == 'fin' or st == 'final'))
  if otro then mundo = m.m; D.mundo(MUNDOS[mundo].id); antes = nil end
  if invitada() and (st == 'mapa' or (st == 'fin' or st == 'final') and J.eco and o.en and m.mapa == true) then
    local cambio = not antes or st ~= 'mapa' or antes.f ~= o.f; for i = 1, 8 do cambio = cambio or antes.a[i] ~= o.a[i] or antes.e[i] ~= o.e[i] end
    if cambio then local t, n, nt, enModo = tst, nota, notaT, botones[foco] and botones[foco].modo; irMapa(floor(o.f)); if enModo then foco = #botones end; tst, nota, notaT = max(t, .2), n, nt end end
end)
R.al('empieza', function(m)
  if R.anfitrion() or modo ~= 'red' or not MUNDOS[m.m] or not MUNDOS[m.m].niveles[m.i] or not R.num(m.p, 0, 1e5) or type(m.a) ~= 'table' or type(m.b) ~= 'table' then return end
  mundo = m.m; D.mundo(MUNDOS[mundo].id); R.empieza(m.p); arranca(m.i, ajusta(m.a, m.i), ajusta(m.b, m.i), 2)
end)
R.al('pausa', function(m)
  if modo ~= 'red' or not J.eligio then return end
  if m.on == true and st == 'juego' and not J.fin then ponPausa() elseif m.on == false and st == 'pausa' then cambia('juego') end
end)
R.al('fin', function(m)
  if not J.eco or m.p ~= R.partida or (st ~= 'juego' and st ~= 'pausa') then return end
  J.fin = m.gana == true and 'ganado' or 'perdido'; termina{ est = floor(R.num(m.est, 0, 3) or 0), p1 = floor(R.num(m.p1, 0, 1e8) or 0), p2 = floor(R.num(m.p2, 0, 1e8) or 0) }
end)
R.al('final', function() if J.eco and st == 'fin' and modo == 'red' then verFinal() end end)
R.al('bomba', function() if R.anfitrion() and st == 'juego' and J.naves[2] and J.eligio then J.bomba(J.naves[2]) end end)
R.al('sal', function()
  if modo ~= 'red' then return end
  if st == 'juego' or st == 'pausa' then
    if J.eco then irMapa() else J.sueltaPareja(); J.eligio = false; if st == 'pausa' then ponPausa() end; dice(R.nombre()..' lo ha dejado: sigues tú', 5); modo = 'solo' end
  elseif (st == 'fin' or st == 'final') and J.duo then irMapa(); dice(R.nombre()..' ha dejado el juego a dobles', 5) end
end)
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
local ultBomba = 0
local function tiraBomba(n)
  n = J.eco and J.nave or n or J.nave
  if J.eco then if n.bombas > 0 and not n.caida and reloj-ultBomba > .5 then ultBomba = reloj; R.envia{ t = 'bomba' } end else J.bomba(n) end
end
function love.touchpressed(id, x, y)
  mostrar = true
  if st ~= 'juego' then tocaMenu(x, y) return end
  local a = cual(x, y)
  if a == 'pausa' then pausa() elseif a == 'bomba' then tiraBomba(); toques[id] = 'nada'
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
  if st == 'mapa' then
    if botones[foco].modo then if dy < 0 or dx < 0 then foco = 1; for i, b in ipairs(botones) do if b.nodo and b.ab then foco = i end end end return end
    if dy > 0 then foco = #botones return end
    local d = (dx ~= 0 and dx) or -dy; local b = botones[foco]
    if b.flecha then if d == -b.flecha then foco = 1; if d < 0 then for i, q in ipairs(botones) do if q.nodo and q.ab then foco = i end end end end return end
    local q = botones[foco+d]; if not (q and q.nodo and q.ab) then if flechas[d] then foco = flechas[d].i end return end foco = max(1, min(#botones, foco+d)); if not botones[foco].ab then foco = foco-d end; foco = max(1, foco)
  else foco = (foco-1+(dy ~= 0 and dy or dx))%#botones+1 end
  foco = max(1, foco)
end
local function acepta() if st == 'portada' then if tst > .3 then suena('mejora'); irMapa() end else pulsa(botones[foco]) end end
local function atras() if st == 'juego' then pausa() elseif st == 'pausa' then R.envia{ t = 'pausa', on = false }; cambia('juego') elseif st == 'fin' then if not J.eco then irMapa(nivel) end elseif st == 'final' then if not J.eco then irMapa(8) end elseif st == 'mapa' then cambia('portada') end end
function love.keypressed(k)
  mostrar = false; arrastre = nil
  if love.keyboard.isDown('lgui', 'rgui') then return end
  if k == 'escape' or k == 'p' then atras() return end
  if k == 'm' then musica = not musica; ponMusica(sonando); guarda() return end
  if st == 'juego' then if k == 'x' or k == 'b' or k == 'down' or k == 's' then tiraBomba() end return end
  if st == 'mapa' and (k == 'pageup' or k == 'pagedown') then pasaMundo(k == 'pageup' and -1 or 1) return end
  if k == 'return' or k == 'space' or k == 'z' or k == 'kpenter' then acepta()
  elseif k == 'left' or k == 'a' then mueveFoco(-1, 0) elseif k == 'right' or k == 'd' then mueveFoco(1, 0)
  elseif k == 'up' or k == 'w' then mueveFoco(0, -1) elseif k == 'down' or k == 's' then mueveFoco(0, 1) end
end
function love.gamepadpressed(j, b)
  mostrar = false; arrastre = nil
  if b == 'back' or j:isGamepadDown('back') then return end
  if b == 'start' then if st == 'juego' or st == 'pausa' then atras() else acepta() end return end
  if st == 'juego' then if b == 'b' or b == 'y' or b == 'leftshoulder' then tiraBomba(J.naves[dueno(j)]) end return end
  if st == 'mapa' and (b == 'leftshoulder' or b == 'rightshoulder') then pasaMundo(b == 'leftshoulder' and -1 or 1) return end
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
local function control()                              -- devuelve los controles de cada jugador en este aparato
  local x, f = 0, false; local x2, f2 = 0, false; local k = love.keyboard.isDown
  if k('left', 'a') then x = x-1 end; if k('right', 'd') then x = x+1 end; if k('space', 'z', 'up', 'w') then f = true end
  for _, j in ipairs(pads()) do
    local x0, fu = 0, false; local a = j:getGamepadAxis('leftx'); if abs(a) > .18 then x0 = x0+a end
    if j:isGamepadDown('dpleft') then x0 = x0-1 end; if j:isGamepadDown('dpright') then x0 = x0+1 end
    if j:isGamepadDown('a') or j:isGamepadDown('x') or j:isGamepadDown('rightshoulder') or j:getGamepadAxis('triggerright') > .4 then fu = true end
    if dueno(j) == 2 and modo == 'mandos' then x2, f2 = x2+x0, f2 or fu else x, f = x+x0, f or fu end
  end
  for _, a in pairs(toques) do if a == 'izq' then x = x-1 elseif a == 'der' then x = x+1 elseif a == 'fuego' or a == 'nave' then f = true end end
  if x ~= 0 and arrastre then arrastre.n = arrastre.n+(J.nave.x-(arrastre.d or J.nave.x)); arrastre.d = nil end
  return { x = max(-1, min(1, x)), fuego = f, destino = x == 0 and arrastre and arrastre.d or nil }, { x = max(-1, min(1, x2)), fuego = f2 }
end
function love.joystickremoved() if modo == 'mandos' and st == 'juego' then pausa() end end
function love.focus(f) if not f then pausa(); if sonando then mus[sonando]:pause() end else ponMusica(sonando) end end
function love.visible(v) if not v then pausa() end end

---------------------------------------------------------------- dibujo de pantallas
local function lienzo(menu)                            -- el del campo (1280x720) o, de pie, el de los menús
  local w, h = g.getDimensions(); V.on = menu and h > w*1.15
  if V.on then
    local x, y, aw, ah = love.window.getSafeArea()
    esc = min(aw/640, ah/1080); V.H = ah/esc; ox, oy = x+(aw-640*esc)/2, y
  else esc = min(w/W, h/H); ox, oy = (w-W*esc)/2, (h-H*esc)/2 end
  g.origin(); g.translate(ox, oy); g.scale(esc)
end
local NODOSV = { { 110, 880 }, { 290, 800 }, { 490, 860 }, { 535, 700 }, { 345, 640 }, { 135, 690 }, { 110, 510 }, { 390, 400 } }
local function coloca()                                -- los botones, en su sitio de cada lienzo
  if V.on == V.puesto and V.H == V.alto and botones == V.de and #botones == V.n then return end
  V.puesto, V.alto, V.de, V.n = V.on, V.H, botones, #botones
  for i, b in ipairs(botones) do
    b.o = b.o or { b.x, b.y, b.w, b.h }; b.x, b.y, b.w, b.h = unpack(b.o)
    if V.on then
      if b.nodo then local n = NODOSV[b.nodo]; b.x, b.y = n[1], 270+(n[2]-400)*(V.H-600)/480; if b.nodo == 8 then b.w, b.h = 280, 220 else b.w, b.h = 112, 112 end
      elseif b.flecha then b.x, b.y, b.w, b.h = 320+b.flecha*256, 164, 92, 92
      elseif b.modo then b.x, b.y, b.w, b.h = 320, V.H-58, 440, 78
      elseif st == 'pausa' then b.x, b.y, b.w, b.h = 320, V.H*.36+(i-1)*112, 540, 90
      else b.x, b.y, b.w, b.h = 320, V.H-90-(#botones-i)*112, 540, 90 end
    end
  end
end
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
    if b.flecha then local q, s, a = b.h*.2, b.flecha, b.cerrado and .3 or 1; g.setColor(1, 1, 1, a); g.setLineJoin('bevel'); g.setLineWidth(b.h*.1); g.line(b.x-s*q*.55, b.y-q, b.x+s*q*.55, b.y, b.x-s*q*.55, b.y+q)
      if b.cerrado then g.setColor(1, .88, .45); local cx, cy, z = b.x+b.w*.34, b.y+b.h*.3, b.h*.13; g.rectangle('fill', cx-z, cy-z*.3, z*2, z*1.7, z*.3); g.setLineWidth(z*.4); g.arc('line', 'open', cx, cy-z*.3, z*.68, math.pi, 2*math.pi) end
    else letra(b.t, b.x, b.y-b.h*.36, b.h*.43, BL, 'c') end end end
end
local function velo(a) g.origin(); g.setColor(.02, .01, .1, a); g.rectangle('fill', 0, 0, g.getDimensions()); g.translate(ox, oy); g.scale(esc) end
local function corazon(x, y, k, a) g.setColor(1, .28, .45, a); g.circle('fill', x-5*k, y-3*k, 6*k, 20); g.circle('fill', x+5*k, y-3*k, 6*k, 20); g.polygon('fill', x-10.4*k, y-.6*k, x+10.4*k, y-.6*k, x, y+11*k) end
local function mejoras(n, x, y, s)                      -- s: hacia dónde crece la fila (-1 izquierda, 1 derecha)
  local function icono(im, v, a) g.setColor(1, 1, 1, a or 1); D.pon(D.img[im], s < 0 and x or x+24, y, 38); letra(tostring(v), s < 0 and x-27 or x, y-16, 24, BL, 'd'); x = x+s*72 end
  icono(n.arma == 'laser' and 'm_laser' or 'm_doble', n.nivel); if n.misiles > 0 then icono('m_misil', n.misiles) end; icono('m_bomba', n.bombas, n.bombas > 0 and 1 or .35)
end
local function quien(i) if J.eligio then return i == J.nave.i and 'Tú' or R.nombre() end; return i == 1 and 'Azul' or 'Roja' end
local function marcador()
  if not J.duo then
    local n = J.nave; letra(tostring(n.puntos), 106, 12, 34, BL); if n.mult > 1 then letra('x'..n.mult, 106, 50, 24, { .5, 1, .85 }) end
    for i = 1, n.vidas do corazon(1186-(i-1)*34, 34, 1.25, 1) end; mejoras(n, 1190, 82, -1)
  else for i, n in ipairs(J.naves) do
    local s = i == 1 and 1 or -1; local x = i == 1 and 106 or 1190; local al = i == 2 and 'd' or nil; local a = n.caida and .45 or 1
    letra(quien(i), x, 6, 20, D.COLOR[i], al, a); local w = letra(tostring(n.puntos), x, 24, 32, BL, al, a); if n.mult > 1 then letra('x'..n.mult, x+s*(w+10), 31, 24, { .5, 1, .85 }, al) end
    if n.caida then letra('Caída', x, 62, 26, { 1, .45, .5 }, al) else for k = 1, n.vidas do corazon(x+s*(12+(k-1)*28), 78, 1.02, 1) end; mejoras(n, x+(i == 1 and 10 or 0), 118, s) end
  end end
  if J.duo and not J.fin then
    for i, n in ipairs(J.naves) do
      if J.t < 4.5 and not n.caida then letra(quien(i), n.x, 556, 24, D.COLOR[i], 'c', min(1, 4.5-J.t)) end
      if n.caida then letra(n == J.nave and J.eligio and 'Has caído: vuelves si la otra nave coge tu burbuja' or 'Coge la burbuja con la nave dentro para rescatar a la '..(i == 1 and 'azul' or 'roja'), 640, 690, 22, AM, 'c', .75+.25*sin(reloj*6)) end
    end end
  if nota then letra(nota, 640, 150, 28, AM, 'c', min(1, notaT)) end
  local b = J.jefe
  if b and not b.muere then
    letra(J.M.jefe.nombre, 640, 6, 20, BL, 'c'); g.setColor(.05, .02, .15, .8); g.rectangle('fill', 400, 34, 480, 14, 7); g.setColor(1, .3+.3*b.golpe, .55); g.rectangle('fill', 402, 36, 476*max(0, b.vida/b.max), 10, 5)
    g.setColor(1, 1, 1, .6); for _, k in ipairs{ .33, .66 } do g.rectangle('fill', 401+476*k, 34, 2, 14) end
  end
  local a = min(1, J.t*3)*min(1, max(0, 3-J.t))
  if a > 0 then letra('Nivel '..nivel..' · '..J.nivel.nombre, 640, 400, 48, BL, 'c', a); letra(J.nivel.aviso, 640, 462, 27, AM, 'c', a) end
  if J.t < 7 and J.t > 3.2 and nivel == 1 and mundo == 1 then letra(mostrar and 'Arrastra el dedo para mover la nave, o usa los botones' or 'Flechas para moverte · Espacio dispara · X lanza la bomba', 640, 420, 26, CI, 'c', min(1, 7-J.t)) end
end
local function dibujaMandos()
  g.origin()
  for _, b in ipairs(mandos()) do
    local on = false; for _, a in pairs(toques) do on = on or a == b.a end; local q = b.r*.42
    g.setColor(.08, .07, .28, on and .65 or .32); g.circle('fill', b.x, b.y, b.r, 48); g.setColor(.7, .95, 1, on and 1 or .5); g.setLineWidth(max(1.5, b.r*.05)); g.circle('line', b.x, b.y, b.r, 48)
    if b.a == 'izq' then g.polygon('fill', b.x-q, b.y, b.x+q*.7, b.y-q, b.x+q*.7, b.y+q) elseif b.a == 'der' then g.polygon('fill', b.x+q, b.y, b.x-q*.7, b.y-q, b.x-q*.7, b.y+q)
    elseif b.a == 'pausa' then g.rectangle('fill', b.x-q*.8, b.y-q, q*.55, q*2); g.rectangle('fill', b.x+q*.25, b.y-q, q*.55, q*2)
    elseif b.a == 'fuego' then for s = 0, 1 do local y = b.y+s*q*.85-q*.2; g.polygon('fill', b.x, y-q*.75, b.x+q*.85, y+q*.1, b.x+q*.85, y+q*.5, b.x, y-q*.3); g.polygon('fill', b.x, y-q*.75, b.x-q*.85, y+q*.1, b.x-q*.85, y+q*.5, b.x, y-q*.3) end
    else g.setColor(1, 1, 1, J.nave.bombas > 0 and not J.nave.caida and .9 or .3); D.pon(D.img.m_bomba, b.x, b.y, b.r*1.35) end
  end
end
local function reina(x, y, ancho, a)
  local s = D.sh; g.setShader(s); s:send('t', D.t%(2*math.pi)); s:send('modo', 3); s:send('golpe', 0); g.setColor(a and .75 or 1, a and .7 or 1, a and .85 or 1); D.pon(D.tit.jefe, x, y, ancho); g.setShader()
end
local function portadaV()
  local t, A = D.t, V.H
  for i, q in ipairs{ { 1, 'medusa', 120, .57, 190 }, { 2, 'raya', 500, .55, 230 }, { 1, 'nautilus', 520, .73, 190 }, { 0, 'cangrejo', 125, .75, 200 } } do
    local y = A*q[4]+sin(t*1.4+i)*14
    g.setBlendMode('add'); D.luzEn(q[3], y, q[5]*.9, i == 1 and RO or i == 2 and CI or i == 3 and { .7, .45, 1 } or { 1, .55, .25 }, .35); g.setBlendMode('alpha')
    D.criatura(q[1], D.tit[q[2]], q[3], y, q[5], i, 0, sin(t+i)*.05) end
  reina(320, A*.22+sin(t)*7, 600, true); D.nave(320, A*.79+sin(t*2)*6, 170, 0)
  letra('INVASORES', 320, A*.35, 112, BL, 'c')
  if sin(t*4) > -.5 then letra(mostrar and 'Toca la pantalla' or 'Pulsa Intro o A', 320, A-120, 46, AM, 'c') end
  letra('v'..VERSION, 626, A-26, 18, GR, 'd', .7)
end
local function portada()
  if V.on then return portadaV() end
  local t = D.t
  for i, q in ipairs{ { 1, 'medusa', 170, 235, 150 }, { 2, 'raya', 1105, 215, 205 }, { 1, 'nautilus', 1060, 480, 160 }, { 0, 'cangrejo', 215, 495, 170 } } do
    g.setBlendMode('add'); D.luzEn(q[3], q[4]+sin(t*1.4+i)*14, q[5]*.9, i == 1 and RO or i == 2 and CI or i == 3 and { .7, .45, 1 } or { 1, .55, .25 }, .35); g.setBlendMode('alpha')
    D.criatura(q[1], D.tit[q[2]], q[3], q[4]+sin(t*1.4+i)*14, q[5], i, 0, sin(t+i)*.05) end
  local s = D.sh; g.setShader(s); s:send('t', t%(2*math.pi)); s:send('modo', 3); s:send('golpe', 0); g.setColor(.75, .7, .85); D.pon(D.tit.jefe, 640, 205+sin(t)*7, 640); g.setShader()
  D.nave(640, 560+sin(t*2)*6, 128, 0)
  letra('INVASORES', 640, 318, 118, BL, 'c')
  if sin(t*4) > -.5 then letra(mostrar and 'Toca la pantalla' or 'Pulsa Intro o A', 640, 648, 32, AM, 'c') end
  letra('v'..VERSION, 1262, 690, 16, GR, 'd', .7)
end
function V.parrafo(s, cy, tam, c)                       -- hasta tres líneas centradas en cy
  local f, p = fuente(tam); local _, l = f:getWrap(s, 580*p/tam); if #l > 3 then return V.parrafo(s, cy, tam-2, c) end
  for i, q in ipairs(l) do letra((q:gsub('%s+$', '')), 320, cy+(i-1-#l/2)*tam*1.25-tam*.18, tam, c, 'c') end
end
local function mapa()
  local m = MUNDOS[mundo]; local tot = 0
  for i = 1, #m.niveles do local p = logro(mundo, i); tot = tot+(p and p[1] or 0) end
  if V.on then letra('Mundo '..mundo, 346, 10, 30, CI, 'c'); local tam = #m.nombre > 17 and 46 or 56; letra(m.nombre, 346, 76-tam*.5, tam, BL, 'c'); estrella(264, 156, 20, true); letra(tot..' / '..#m.niveles*3, 294, 132, 36, BL)
  else letra('Mundo '..mundo, 640, 22, 26, CI, 'c'); letra(m.nombre, 640, 46, 54, BL, 'c'); estrella(1130, 52, 18, true); letra(tot..' / '..#m.niveles*3, 1158, 32, 30, BL) end
  for i = 1, #m.niveles-1 do local a, b = { botones[i].x, botones[i].y }, { botones[i+1].x, botones[i+1].y }; local ab = abierto(mundo, i+1); local n = 9
    for k = 1, n do local q = k/(n+1); local x, y = a[1]+(b[1]-a[1])*q, a[2]+(b[2]-a[2])*q-sin(q*math.pi)*16
      if ab then g.setBlendMode('add'); D.luzEn(x, y, 14, CI, .9); g.setBlendMode('alpha') else g.setColor(.5, .5, .75, .45); g.circle('fill', x, y, 3, 12) end end end
  for i, b in ipairs(botones) do if b.nodo then
    local f = i == foco; local p = logro(mundo, i); local r = (V.on and 50 or 40)+(f and 5+2*sin(D.t*5) or 0)
    if f then g.setBlendMode('add'); D.luzEn(b.x, b.y, i == 8 and 190 or 110, CI, .75); g.setBlendMode('alpha') end
    if i == 8 then
      local s = D.sh; g.setShader(s); s:send('t', D.t%(2*math.pi)); s:send('modo', 3); s:send('golpe', 0); if b.ab then g.setColor(1, 1, 1) else g.setColor(.12, .09, .25) end; D.pon(D.img.jefe, b.x, b.y, (f and 262 or 240)*(V.on and 1.35 or 1)); g.setShader()
      if not b.ab then letra('?', b.x, b.y-46, 60, GR, 'c') end
    else
      g.setColor(b.ab and .1 or .08, b.ab and .28 or .08, b.ab and .52 or .2, .95); g.circle('fill', b.x, b.y, r, 48); g.setColor(b.ab and .5 or .35, b.ab and .95 or .35, b.ab and 1 or .55, b.ab and 1 or .7); g.setLineWidth(f and 5 or 3); g.circle('line', b.x, b.y, r, 48)
      letra(b.t, b.x, b.y-(V.on and 40 or 32), V.on and 55 or 44, b.ab and BL or { .45, .45, .65 }, 'c')
    end
    if b.ab then for s = -1, 1 do estrella(b.x+s*(V.on and 34 or 27), b.y+(i == 8 and 100 or 62)*(V.on and 1.25 or 1)-abs(s)*4, V.on and 15 or 12, p and p[1] >= s+2) end end
  end end
  dibujaBotones(); local fl = botones[foco].flecha; local foco = botones[foco].nodo or 0; local n = m.niveles[foco]; local p = logro(mundo, foco)
  local espera = invitada() and (R.otra and R.otra.en and R.nombre()..' elige el nivel' or 'Esperando a que '..R.nombre()..' entre a dobles')
  if V.on then
    local y = V.H-232
    g.setColor(.04, .03, .16, .8); g.rectangle('fill', 16, y, 608, 118, 26)
    if modo ~= 'solo' then D.nave(50, V.H-62, 58, 0, false, 1); D.nave(590, V.H-62, 58, 0, false, 2) end
    if nota then V.parrafo(nota, y+59, 28, AM)
    elseif fl then V.parrafo(MUNDOS[mundo+fl].nombre, y+59, 40, BL)
    elseif not n then V.parrafo(modo == 'solo' and 'Toca para jugar a dobles' or 'Cambia entre un jugador y dobles', y+59, 32, AM)
    else letra(foco..'. '..n.nombre, 320, y+6, 44, BL, 'c'); letra(espera or p and ('Récord: '..p[2]) or (mostrar and 'Tócalo para jugar' or 'Intro o A para jugar'), 320, y+64, espera and 26 or 32, AM, 'c') end
    return
  end
  if modo ~= 'solo' then D.nave(1128-34, 588, 46, 0, false, 1); D.nave(1128+34, 588, 46, 0, false, 2) end
  g.setColor(.04, .03, .16, .8); g.rectangle('fill', 290, 622, 700, 78, 26)
  if nota then letra(nota, 640, 646, #nota > 66 and 18 or #nota > 48 and 22 or 26, AM, 'c') return end
  if fl then letra(MUNDOS[mundo+fl].nombre, 640, 638, 34, BL, 'c') return end
  if not n then letra(modo == 'solo' and 'Toca para jugar a dobles' or 'Cambia entre un jugador y dobles', 640, 644, 28, AM, 'c') return end
  letra(foco..'. '..n.nombre, 640, 624, 34, BL, 'c')
  if espera then letra(espera, 640, 664, 22, AM, 'c') return end
  letra(p and ('Récord: '..p[2]) or (mostrar and 'Tócalo para jugar' or 'Intro o A para jugar'), 640, 664, 22, AM, 'c')
end
local function duelo(r, y)                             -- quién ha sumado más
  g.push(); if V.on then g.translate(320, y); g.scale(.77); g.translate(-640, -y) end
  local a, b = r.duo[1], r.duo[2]
  for i = 1, 2 do local x = 640+(i*2-3)*205; local g_ = r.duo[i] >= r.duo[3-i]
    g.setColor(.05, .04, .18, .8); g.rectangle('fill', x-180, y, 360, 84, 24); g.setColor(D.COLOR[i][1], D.COLOR[i][2], D.COLOR[i][3], g_ and 1 or .3); g.setLineWidth(g_ and 4 or 2); g.rectangle('line', x-180, y, 360, 84, 24)
    D.nave(x-132, y+38, 58, 0, false, i); letra(quien(i), x-86, y+8, 24, D.COLOR[i]); letra(tostring(r.duo[i]), x-86, y+32, 38, BL)
    if a ~= b and g_ then letra('¡Más puntos!', x+166, y+48, 20, AM, 'd') end end
  g.pop()
end
local function finV(r)
  local y = V.H*.1
  if r.gana then
    local ult = nivel == #MUNDOS[mundo].niveles
    letra(ult and MUNDOS[mundo].liberado or '¡Nivel superado!', 320, y+20, ult and #MUNDOS[mundo].liberado > 24 and 46 or ult and 54 or 64, BL, 'c')
    for i = 1, 3 do local q = max(0, min(1, tst*3-i*.55)); estrella(320+(i-2)*160, y+230-(i == 2 and 18 or 0), 68*(1+(1-q)*.8), r.est >= i, q) end
    if r.duo then duelo(r, y+340); if not ult then letra(r.record and '¡Nuevo récord a dobles!' or 'Entre las dos: '..r.puntos, 320, y+430, 32, CI, 'c') end
    else letra(r.puntos..' puntos', 320, y+330, 62, AM, 'c'); letra(r.record and '¡Nuevo récord!' or r.est == 3 and 'Sin un solo golpe' or 'Tres estrellas si no te tocan', 320, y+412, 34, CI, 'c') end
    if ult and MUNDOS[mundo].siguiente then V.parrafo('Próximo mundo: '..MUNDOS[mundo].siguiente, y+530, 36, RO) end
  else
    letra(r.duo and 'Os han hundido' or 'Te han hundido', 320, y+60, 76, BL, 'c')
    letra(J.jefe and not J.jefe.muere and (J.M.jefe.a..' le quedaba un '..math.ceil(J.jefe.vida/J.jefe.max*100)..' %') or r.puntos..' puntos', 320, y+190, J.jefe and 36 or 52, AM, 'c')
    V.parrafo(r.duo and 'Conserváis las mejoras con las que empezasteis' or 'Conservas las mejoras con las que empezaste', y+320, 34, CI); if r.duo then duelo(r, y+410) end
  end
  if r.duo and J.eco then letra('Esperando a '..R.nombre()..'…', 320, V.H-220, 34, AM, 'c') end
end
local function fin()
  local r = resultado; velo(.55*min(1, tst*3))
  if V.on then finV(r); dibujaBotones() return end
  if r.gana then
    local ult = nivel == #MUNDOS[mundo].niveles
    letra(ult and MUNDOS[mundo].liberado or '¡Nivel superado!', 640, 96, 70, BL, 'c')
    for i = 1, 3 do local q = max(0, min(1, tst*3-i*.55)); estrella(640+(i-2)*128, 262-(i == 2 and 14 or 0), 52*(1+(1-q)*.8), r.est >= i, q) end
    if r.duo then duelo(r, 326); if not ult then letra(r.record and '¡Nuevo récord a dobles!' or 'Entre las dos: '..r.puntos, 640, 424, 24, CI, 'c') end
    else letra(r.puntos..' puntos', 640, 340, 44, AM, 'c'); letra(r.record and '¡Nuevo récord!' or r.est == 3 and 'Sin un solo golpe' or 'Tres estrellas si no te tocan', 640, 394, 26, CI, 'c') end
    if ult and MUNDOS[mundo].siguiente then letra('Próximo mundo: '..MUNDOS[mundo].siguiente, 640, 427, 26, RO, 'c') end
  else letra(r.duo and 'Os han hundido' or 'Te han hundido', 640, r.duo and 90 or 150, 74, BL, 'c'); if r.duo then duelo(r, 372) end; letra(J.jefe and not J.jefe.muere and (J.M.jefe.a..' le quedaba un '..math.ceil(J.jefe.vida/J.jefe.max*100)..' %') or r.puntos..' puntos', 640, 270, 36, AM, 'c'); letra(r.duo and 'Conserváis las mejoras con las que empezasteis' or 'Conservas las mejoras con las que empezaste', 640, 330, 26, CI, 'c') end
  if r.duo and J.eco then letra('Esperando a '..R.nombre()..'…', 640, 494, 30, AM, 'c') end
  dibujaBotones()
end

local function final()
  local w, h = g.getDimensions(); local t = tst; local im = D.final
  g.origin(); local k = max(w/im:getWidth(), h/im:getHeight())*(1.16-.12*min(1, t/14)); g.setColor(1, 1, 1); g.draw(im, w/2, h*.5, 0, k, k, im:getWidth()/2, im:getHeight()*.5)
  g.setColor(.02, .01, .1, .3); g.rectangle('fill', 0, 0, w, h); g.translate(ox, oy); g.scale(esc)
  local function a(t0) return max(0, min(1, (t-t0)*1.2)) end
  local est, pts = 0, 0
  for _, m in ipairs(MUNDOS) do for i = 1, #m.niveles do local p, q = prog[m.id..'.'..i], prog['doble.'..m.id..'.'..i]; est = est+max(p and p[1] or 0, q and q[1] or 0); pts = pts+max(p and p[2] or 0, q and q[2] or 0) end end
  local cx, sube = V.on and 320 or 640, max(0, 1-t/3.2)^2
  local y = V.on and min(V.H*.4, V.H-790) or 236; local duo = resultado and resultado.duo
  letra('¡Gracias por jugar!', cx, y-(V.on and 64 or 52), V.on and 34 or 28, AM, 'c', a(6))
  if V.on then
    letra('La estrella', cx, y, 84, BL, 'c', a(1)); letra('vuelve a brillar', cx, y+88, 72, BL, 'c', a(1.3))
    if t > 3 then for i, s in ipairs{ 'Las criaturas del espacio', 'regresan en calma a sus mares,', duo and 'y todo gracias a vuestras dos naves.' or 'y todo gracias a tu nave.' } do letra(s, cx, y+190+i*42, 32, CI, 'c', a(2.5+i*.6)) end end
    estrella(cx-110, y+398, 26, true, a(5)); letra(est..' / 120', cx-70, y+368, 46, BL, nil, a(5)); letra('Suma de récords: '..pts, cx, y+436, 30, AM, 'c', a(5.4))
  else
    letra('La estrella vuelve a brillar', cx, y, 72, BL, 'c', a(1))
    letra('Las criaturas del espacio regresan en calma a sus mares,', cx, y+96, 29, CI, 'c', a(3)); letra(duo and 'y todo gracias a vuestras dos naves.' or 'y todo gracias a tu nave.', cx, y+134, 29, CI, 'c', a(3.8))
    estrella(cx-256, y+206, 20, true, a(5)); letra(est..' / 120', cx-226, y+183, 36, BL, nil, a(5)); letra('Suma de récords: '..pts, cx+272, y+188, 28, AM, 'd', a(5.4))
  end
  local yn = (V.on and y+568 or 530)+sube*700+sin(D.t*2)*6
  if duo then D.nave(cx-70, yn, V.on and 120 or 96, 0, false, 1); D.nave(cx+70, yn, V.on and 120 or 96, 0, false, 2) else D.nave(cx, yn, V.on and 140 or 104, 0) end
  if t > 2 then dibujaBotones() end
end

---------------------------------------------------------------- LÖVE
function love.load()
  g.setDefaultFilter('linear', 'linear', 4); D.carga(); lee(); while MUNDOS[mundo+1] and abierto(mundo+1, 1) do mundo = mundo+1 end; D.mundo(MUNDOS[mundo].id)
  for n in pairs(VOL) do local d = love.sound.newSoundData('snd/'..n..'.ogg'); S[n] = { i = 0 }; for i = 1, (n == 'muere' or n == 'coraza' or n == 'disparo') and 5 or 3 do S[n][i] = love.audio.newSource(d) end end
  J.empieza(MUNDOS[1].niveles[1], nil, nil); musicaMundo()
  if love.filesystem.getInfo('dev.lua') then require('dev')({ J = J, empieza = empieza, irMapa = irMapa, pausa = pausa, prog = prog, st = function() return st end, control = function(f) control = f or control end, mandos = mandos, mostrar = function() return mostrar end, R = R, modo = function(m) if m then modo = m end; return modo end, fin = function() return resultado end, mundo = function(m) if m then mundo = m; D.mundo(MUNDOS[m].id) end; return mundo end, final = function() verFinal() end, foco = function() return botones[foco] end }) end
end
local sinSenal = 0
function love.update(dt)
  dt = min(dt, .1); reloj = reloj+dt; tst = tst+dt; notaT = notaT-dt; if notaT <= 0 then nota = nil end
  R.mueve(); mandaSala(dt)
  if st == 'juego' then
    acc = acc+dt
    while acc >= 1/60 and st == 'juego' do
      local c1, c2 = control(); acc = acc-1/60
      if J.eco then sinSenal = R.sigue(1/60, c1) and sinSenal+1/60 or 0
      elseif J.eligio then J.paso(c1, { pon = R.mando.x, fuego = R.mando.fuego }); R.apunta(J.avisos); R.manda(1/60, c1)
      else J.paso(c1, c2) end
      avisos(); if not J.eco and J.fin and J.tfin > (J.fin == 'ganado' and 1.9 or 1.6) then termina() end
    end
  end
  if st ~= 'pausa' then D.pasa(dt) end
end
function love.draw()
  local w, h = g.getDimensions(); local e = min(w/W, h/H)
  if e ~= V.e then V.e = e; fuentes = {} end
  local enjuego = st == 'juego' or st == 'pausa' or st == 'fin'
  lienzo(not enjuego); if not enjuego then coloca() end
  local q = D.sacude*esc; local sx, sy = (love.math.random()-.5)*q, (love.math.random()-.5)*q
  if st == 'pausa' then sx, sy = 0, 0 end
  g.origin(); g.translate(sx, sy)
  D.dibujaFondo(w, h, enjuego and (J.nave.x-640)/640 or sin(D.t*.2), enjuego and J.nivel.tinte, enjuego and J.nivel.espejo, enjuego and .72 or .85)
  g.origin(); g.translate(ox+sx, oy+sy); g.scale(esc)
  if enjuego then
    D.campo()
    for _, a in ipairs(D.textos) do local k = a.t/a.vida; letra(a.s, a.x, a.y-a.tam*.6-40*k, a.tam, a.c, 'c', min(1, (1-k)*2.5)) end
    g.origin(); g.translate(ox, oy); g.scale(esc); if st == 'juego' then marcador(); if J.eco and sinSenal > 1 then letra('Esperando a '..R.nombre()..'…', 640, 330, 40, AM, 'c') end end
    if D.fogonazo > 0 then g.origin(); if D.rojo then g.setColor(1, .1, .25, D.fogonazo*.7) else g.setColor(.8, .95, 1, D.fogonazo) end; g.rectangle('fill', 0, 0, w, h); g.translate(ox, oy); g.scale(esc) end
    if st ~= 'juego' then lienzo(true); coloca() end
    if st == 'pausa' then velo(.6); if V.on then letra('Pausa', 320, V.H*.36-250, 120, BL, 'c') else letra('Pausa', 640, 140, 80, BL, 'c') end; dibujaBotones() elseif st == 'fin' then fin() elseif mostrar then dibujaMandos() end
  elseif st == 'portada' then portada() elseif st == 'final' then final() else mapa() end
  g.origin(); g.setColor(1, 1, 1)
end
