-- Escuadrón Canal: aviones sobre Europa, de Normandía al Harz. juego.lua calcula, mision.lua y misiones.lua son el guion, dibujo.lua pinta; aquí van pantallas, controles y sonido.
io.stdout:setvbuf('no')
VERSION = require 'version'
local J, D, R = require 'juego', require 'dibujo', require 'red'
require 'mision'; require 'misiones'
local NM = #J.campana; J.ponMision(1)
local g = love.graphics
local W, H = 1280, 720
local sin, cos, abs, min, max, floor = math.sin, math.cos, math.abs, math.min, math.max, math.floor
local movil = love.system.getOS() == 'iOS' or love.system.getOS() == 'Android' or os.getenv('TACTIL') ~= nil
local esc, ox, oy = 1, 0, 0
local st, acc, reloj, tst = 'portada', 0, 0, 0
local mostrar, toques, arrastre = movil, {}, nil       -- mostrar: botones táctiles a la vista
local modo, nota, notaT = 'solo', nil, 0               -- 'solo', 'mandos' (dos en este aparato) o 'red' (dos consolas)
local musica, av1, inicio, primera = true, 'spit', 1, 0
local prog = { solo = {}, doble = {} }; for _, p in pairs(prog) do for m = 1, NM do p[m] = { 0, 0, 1 } end end   -- de cada misión: estrellas, récord y tramo hasta el que se ha llegado
local mision, herencia = 1, nil                        -- la elegida; herencia: armas que se traen de la anterior
local resultado, sinSenal, guardado = nil, 0, nil
local botones, foco = {}, 1
local V = { on = false, H = 1080 }                      -- con el aparato de pie, los menús usan un lienzo de 640 de ancho y alto V.H
local S, mus, sonando, motor = {}, {}, nil, nil
local function enRed() return modo == 'red' and R.listo() end
local function invitada() return enRed() and not R.anfitrion() end
local function dice(s, t) nota, notaT = s, t or 4 end
local function otro(a) return a == 'spit' and 'p38' or 'spit' end
local function pr() return prog[modo == 'solo' and 'solo' or 'doble'][mision] end
local function abierta(m) return m == 1 or prog.solo[m-1][1] > 0 or prog.doble[m-1][1] > 0 end

---------------------------------------------------------------- letras (se crean al tamaño exacto de la pantalla)
local fuentes = {}
local function fuente(tam)                              -- rótulos grandes, letra de plantilla militar; lo demás, una estrecha que se lee bien
  local p = max(8, floor(tam*esc+.5)); local q = tam >= 60 and 's' or 'b'; if not fuentes[q..p] then fuentes[q..p] = q == 's' and g.newFont('font/saira-stencil.ttf', floor(p*.9+.5)) or g.newFont('font/barlow-condensed.ttf', floor(p*1.08+.5)) end
  return fuentes[q..p], p, q == 's' and .065 or .075 end
local function letra(s, x, y, tam, c, al, a)
  local f, p, baja = fuente(tam); y = y+tam*baja; local k = tam/p; local w = f:getWidth(s)*k; g.setFont(f)
  if al == 'c' then x = x-w/2 elseif al == 'd' then x = x-w end; a = a or 1
  g.setColor(.05, .055, .05, .85*a); local b = max(1.2, tam*.045); g.print(s, x-b, y, 0, k); g.print(s, x+b, y, 0, k); g.print(s, x, y-b, 0, k); g.print(s, x, y+b*1.6, 0, k); g.setColor(c[1], c[2], c[3], a); g.print(s, x, y, 0, k); return w
end
local function parrafo(s, x, y, ancho, tam, c) local f, p = fuente(tam); local k = tam/p; local _, l = f:getWrap(s, ancho/k); for i, t in ipairs(l) do letra(t, x, y+(i-1)*tam*1.18, tam, c, 'c') end; return #l end
local BL, AM, VE, RO, GR = { 1, 1, 1 }, { .93, .84, .56 }, { .74, .86, .6 }, { .9, .36, .28 }, { .8, .82, .78 }

---------------------------------------------------------------- guardado y sonido
local function guarda()
  local l = { 'musica '..(musica and 1 or 0), 'avion '..av1 }; for k, p in pairs(prog) do for m, v in ipairs(p) do l[#l+1] = ('%s%s %d %d %d'):format(k, m > 1 and m or '', v[1], v[2], v[3]) end end   -- «solo» a secas es la misión 1, como en las primeras versiones
  love.filesystem.write('progreso.txt', table.concat(l, '\n'))
end
local function lee()
  for l in (love.filesystem.read('progreso.txt') or ''):gmatch('[^\n]+') do
    if l == 'musica 0' then musica = false elseif l == 'avion p38' then av1 = 'p38' end
    local k, m, a, b, c = l:match('^(%a+)(%d?) (%d+) (%d+) (%d+)$'); m = m and (tonumber(m) or 1); if prog[k] and prog[k][m] then prog[k][m] = { min(3, tonumber(a)), tonumber(b), max(1, min(4, tonumber(c))) } end
  end
end
local VOL = { ametralladora = .26, misil = .3, coraza = .3, muere = .5, sirena = .42, mejora = .75, explosion = .85, bomba = 1, rugido = .85, victoria = .85, canon = .6, agua = .5, pasada = .55, v1 = .45, salva = .6, bocina = .6 }
local ultimo = {}
local function suena(n, tono, vol, pausa)
  local l = S[n]; if not l or (ultimo[n] and reloj-ultimo[n] < (pausa or .05)) then return end; ultimo[n] = reloj
  l.i = l.i%#l+1; local s = l[l.i]; s:stop(); s:setPitch((tono or 1)*(.94+love.math.random()*.12)); s:setVolume(VOL[n]*(vol or 1)); s:play()
end
local function ponMusica(n)
  if n and not mus[n] then mus[n] = love.audio.newSource('snd/'..n..'.ogg', 'stream'); mus[n]:setLooping(true); mus[n]:setVolume(.5) end
  if sonando ~= n then if sonando then mus[sonando]:stop() end; sonando = n; if n and musica then mus[n]:play() end
  elseif n and musica and not mus[n]:isPlaying() then mus[n]:play() end
  if not musica and n then mus[n]:pause() end
end
local SON = { disparo = { 'ametralladora', 1, 1, .16 }, cohete = { 'misil' }, rebote = { 'coraza', 1.3, .4, .09 }, muere = { 'muere' }, granmuere = { 'explosion' }, sirena = { 'sirena', 1, 1, .8 }, mejora = { 'mejora' }, medalla = { 'mejora', 1.9, .3 }, herido = { 'explosion', 1.25, .8 }, derribado = { 'explosion', .8 }, vuelve = { 'pasada' },
  revienta = { 'explosion', 1.1, .8 }, bomba = { 'bomba' }, canon = { 'canon', .85, 1.4 }, canonazo = { 'canon', 1.15, .6, .12 }, fogon = { 'canon', 1.9, .3, .1 }, agua = { 'agua' }, jefe = { 'rugido', .8 }, rugido = { 'rugido' }, abre = { 'explosion', .7 }, jefemuere = { 'bomba', .7 }, ganado = { 'victoria' }, detras = { 'pasada', 1.1 }, despega = { 'v1', .7, 1.2 }, misil = { 'v1', 1, .8, .2 }, bocina = { 'bocina' }, peligro = { 'rugido', 1.5, .6 }, cargado = { 'mejora', 1.5, .5 }, formacion = { 'mejora', 1.25, .6 }, tramo = { 'pasada', .85 } }
local function avisos()
  for _, a in ipairs(J.avisos) do D.aviso(a); local s = SON[a.t]; if s then suena(s[1], s[2], s[3], s[4]) end
    if a.t == 'canonazo' and J.jefe and J.nm > 1 then suena('salva', 1, .7, .25) end
    if (a.t == 'herido' or a.t == 'derribado' or a.t == 'bomba') then pcall(love.system.vibrate, .05) end
    if a.t == 'tramo' and not J.eco then local p = pr(); if a.a > p[3] then p[3] = a.a; guarda() end; guardado = { puntos = {}, arsenal = J.arsenal(), tramo = a.a }; for i, n in ipairs(J.naves) do guardado.puntos[i] = n.puntos end end
    if a.t == 'jefe' then ponMusica(J.camp.musj) elseif a.t == 'jefemuere' then ponMusica(nil) end end
  J.avisos = {}
end

---------------------------------------------------------------- pantallas
local function cambia(s) st = s; tst = 0; botones, foco = {}, 1; toques, arrastre = {}, nil end
local function boton(t, x, y, w, h, fn, extra) local b = { t = t, x = x, y = y, w = w, h = h, fn = fn }; for k, v in pairs(extra or {}) do b[k] = v end; botones[#botones+1] = b; return b end
local irPortada, irMapa, irHangar, empieza, irEpilogo
local function pads() local l = {}; for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then l[#l+1] = j end end; return l end
local function dueno(j) local l = pads(); if modo ~= 'mandos' or (#l > 1 and j == l[1]) then return 1 end; return 2 end   -- con un solo mando, el 1 usa la pantalla o el teclado
local function arranca(tr, a1, a2, yo, puntos, ars)     -- las dos consolas pasan por aquí
  D.limpia(); J.eligio = modo == 'red' and a2 ~= nil; D.usa(mision); J.empieza(tr, a1, a2, yo, J.eligio and yo == 1, puntos, ars, mision); J.eco = yo == 2
  J.hor = J.ENTORNO[tr].hor; acc = 0; nota = nil; sinSenal = 0; cambia('juego'); primera = primera+1; ponMusica(J.camp.mus); if J.eco then J.avisos = {} end
end
empieza = function(tr, puntos, ars)
  tr = tr or min(inicio, pr()[3]); if tr == 1 and not ars and herencia and herencia.m == mision then ars = herencia end; if invitada() then return end
  if modo == 'red' then if not (R.otra and R.otra.en) then dice(R.nombre()..' todavía no está en el hangar') return end
    R.empieza(R.partida%9000+1); R.envia{ t = 'empieza', p = R.partida, i = tr, a = av1, n = mision } end
  if modo == 'mandos' and #pads() == 0 then dice('Conecta un mando para jugar dos en este aparato', 5) return end
  arranca(tr, av1, modo ~= 'solo' and otro(av1) or nil, 1, puntos, ars)
end
local function dejaDobles() R.envia{ t = 'sal' }; modo = 'solo'; irPortada() end
local function botonMusica(x, y, w, h) boton(musica and 'Música: sí' or 'Música: no', x, y, w, h, function(b) musica = not musica; b.t = musica and 'Música: sí' or 'Música: no'; ponMusica(sonando); guarda() end) end
local function decorado(m) D.limpia(); J.ponMision(m); D.usa(m); J.ntramo, J.ttramo, J.hor, J.vel, J.jefe = 1, 9, J.ENTORNO[1].hor, 1, nil; D.d1 = J.dist or 0 end
local function irVolar() if invitada() then irHangar() else irMapa() end end
irPortada = function()
  cambia('portada'); modo = 'solo'; decorado(1); ponMusica('mus_portada')
  boton('Un piloto', 640, 470, 360, 66, function() modo = 'solo'; irMapa() end)
  boton('Dos pilotos', 640, 548, 360, 66, function()
    if R.listo() then modo = 'red'; R.envia{ t = 'ven' }; irVolar() elseif #pads() > 0 then modo = 'mandos'; irMapa(); dice(#pads() > 1 and 'Un mando para cada piloto' or movil and 'Piloto 1: pantalla o teclado · Piloto 2: mando' or 'Piloto 1: teclado · Piloto 2: mando', 6)
    else dice('Para volar dos, conecta otra Consola desde los cartuchos o un mando a este aparato', 7) end end)
  botonMusica(640, 626, 360, 66)
end
irMapa = function()
  cambia('mapa'); ponMusica('mus_portada'); decorado(1)
  for m = 1, NM do boton('', 228+((m-1)%3)*412, 250+floor((m-1)/3)*262, 390, 246, function()
    if abierta(m) then if mision ~= m then inicio = 1 end; mision = m; irHangar() else dice('Termina antes «'..J.campana[m-1].nombre..'»', 4) end end, { mis = m }) end
  boton(modo == 'red' and 'Dejar de volar juntos' or 'Portada', 640, 676, 320, 52, function() if modo == 'red' then dejaDobles() else irPortada() end end, { vuelve = true })
  foco = mision
end
irHangar = function()
  cambia('hangar'); inicio = min(inicio, pr()[3]); decorado(mision); ponMusica('mus_portada')
  local yo = not invitada()
  for i, a in ipairs{ 'spit', 'p38' } do boton('', 400+(i-1)*480, 334, 440, 380, function() if not yo then return end; if av1 == a and modo ~= 'solo' then av1 = otro(a) else av1 = a end; guarda() end, { carta = a }) end
  if yo then local q = pr()[3] > 1
    if q then boton('', 350, 622, 420, 66, function() inicio = inicio%pr()[3]+1 end, { inicio = true }) end
    boton('Misiones', q and 1000 or 840, 622, 200, 66, irMapa, { vuelve = true })
    boton('¡Despegar!', q and 730 or 540, 622, 300, 66, function() empieza() end, { fuerte = true }); foco = #botones
  else boton('Dejar de volar juntos', 640, 622, 400, 66, dejaDobles) end
end
irEpilogo = function()
  cambia('epilogo'); D.img.final = D.img.final or g.newImage('img/final.jpg', { mipmaps = true }); ponMusica('mus_final')
  boton('Volver a casa', 640, 640, 360, 62, function() D.img.final:release(); D.img.final = nil; if J.eco then irHangar() else irMapa() end end)
end
local function ponPausa()
  cambia('pausa')
  boton('Seguir', 640, 290, 400, 66, function() R.envia{ t = 'pausa', on = false }; cambia('juego') end)
  if invitada() then boton('Dejar de volar juntos', 640, 370, 400, 66, dejaDobles) else
    boton('Repetir este tramo', 640, 370, 400, 66, function() local q = guardado; if q then empieza(q.tramo, q.puntos, q.arsenal) else empieza() end end)
    boton('Volver a la portada', 640, 450, 400, 66, function() R.envia{ t = 'sal' }; irPortada() end) end
  botonMusica(640, invitada() and 450 or 530, 400, 66)
end
local function pausa() if st ~= 'juego' or J.fin then return end; ponPausa(); if modo == 'red' then R.envia{ t = 'pausa', on = true } end end
local function termina(m)                             -- m: lo que manda la anfitriona a la invitada
  local gana = J.fin == 'ganado'; local duo = J.duo
  resultado = { gana = gana, puntos = J.total(), est = gana and J.estrellas() or 0, duo = duo and { J.naves[1].puntos, J.naves[2].puntos }, tramo = J.ntramo, m = mision }
  if m then resultado.est, resultado.duo, resultado.puntos = m.est, { m.p1, m.p2 }, m.p1+m.p2 end
  local p = pr(); resultado.record = resultado.puntos > p[2]; p[1], p[2] = max(p[1], resultado.est), max(p[2], resultado.puntos); guarda()
  cambia('fin')
  if duo and modo == 'red' and not m then R.envia{ t = 'fin', p = R.partida, gana = gana, est = resultado.est, p1 = J.naves[1].puntos, p2 = J.naves[2].puntos } end
  if gana and not J.eco then herencia = J.arsenal(); herencia.m = mision+1 end
  if duo and J.eco then if gana and mision == NM then boton('Ver el final', 640, 540, 400, 62, irEpilogo) end; boton('Dejar de volar juntos', 640, 616, 400, 62, dejaDobles) return end
  if gana then if mision < NM then boton('Siguiente misión', 640, 540, 400, 66, function() mision = mision+1; inicio = 1; irHangar() end) else boton('Ver el final', 640, 540, 400, 66, irEpilogo) end
  else boton('Seguir desde aquí', 640, 540, 400, 66, function() local q = guardado; for i = 1, #q.puntos do q.puntos[i] = floor(q.puntos[i]/2) end; empieza(q.tramo, q.puntos, q.arsenal) end) end
  boton('Misiones', 640, 620, 400, 62, irMapa)
end
---------------------------------------------------------------- la otra consola
R.al('junta', function() dice('Conectado con '..R.nombre()..(st == 'portada' and ': pulsa «Dos pilotos»' or ''), 6) end)
R.al('corta', function()
  if modo ~= 'red' then return end; local jugaba = J.eligio and (st == 'juego' or st == 'pausa'); local eco = J.eco; modo = 'solo'; J.eligio = false
  if jugaba and not eco then J.sueltaPareja(); if st == 'pausa' then ponPausa() end; dice('Se ha cortado la conexión: sigues tú', 5)
  else irPortada(); dice('Se ha cortado la conexión con la otra consola', 5) end
end)
R.al('ven', function() if st == 'portada' or ((st == 'hangar' or st == 'mapa') and modo ~= 'red') then modo = 'red'; irVolar() end end)
R.al('sala', function(m)
  R.otra = { en = m.en == true }
  if invitada() and m.en == true then if m.a == 'spit' or m.a == 'p38' then av1 = m.a end; local n = floor(R.num(m.n, 1, NM) or 1); local cambio = n ~= mision; mision = n; inicio = floor(R.num(m.i, 1, 4) or 1); if st == 'fin' and J.eco or st == 'hangar' and cambio then irHangar() end end
end)
R.al('empieza', function(m)
  if R.anfitrion() or modo ~= 'red' or not J.mision[m.i] or not J.campana[m.n] or not R.num(m.p, 0, 1e5) or not J.AVION[m.a] then return end
  R.empieza(m.p); av1 = m.a; mision = m.n; arranca(m.i, m.a, otro(m.a), 2)
end)
R.al('pausa', function(m)
  if modo ~= 'red' or not J.eligio then return end
  if m.on == true and st == 'juego' and not J.fin then ponPausa() elseif m.on == false and st == 'pausa' then cambia('juego') end
end)
R.al('fin', function(m)
  if not J.eco or m.p ~= R.partida or (st ~= 'juego' and st ~= 'pausa') then return end
  J.fin = m.gana == true and 'ganado' or 'perdido'; termina{ est = floor(R.num(m.est, 0, 3) or 0), p1 = floor(R.num(m.p1, 0, 1e8) or 0), p2 = floor(R.num(m.p2, 0, 1e8) or 0) }
end)
R.al('bomba', function() if R.anfitrion() and st == 'juego' and J.naves[2] and J.eligio then J.bomba(J.naves[2]) end end)
R.al('sal', function()
  if modo ~= 'red' then return end
  if (st == 'juego' or st == 'pausa') and not J.eco then J.sueltaPareja(); J.eligio = false; modo = 'solo'; if st == 'pausa' then ponPausa() end; dice(R.nombre()..' lo ha dejado: sigues tú', 5)
  else irPortada(); dice(R.nombre()..' ha dejado de volar contigo', 5) end
end)
local salaT, salaEn = 0, nil
local function mandaSala(dt)                          -- lo que se cuentan las dos consolas fuera de la partida
  if not R.sesion or st == 'juego' or st == 'pausa' then salaT = 0 return end
  salaT = salaT-dt; local en = st..modo..av1..inicio..mision; if salaT <= 0 or en ~= salaEn then salaT, salaEn = 1, en; R.envia{ t = 'sala', en = modo == 'red' and (st == 'hangar' or st == 'mapa') or modo == 'red' and st == 'fin' and J.eco or false, a = av1, i = inicio, n = mision } end
end
function J.alSoltar() if J.eco then R.envia{ t = 'canon', p = R.partida } end end
local function pulsa(b) if b and tst > .15 then suena('coraza', 1.5, .8); b.fn(b) end end

---------------------------------------------------------------- controles
local function mandos()                               -- botones táctiles, en puntos de pantalla
  local x, y, w, h = love.window.getSafeArea(); local pw, ph = g.getDimensions(); local u = min(min(pw, ph)/100, 4.2); local r = 10*u; local b = y+h-4*u
  return { { a = 'carga', x = x+w-4*u-r*1.25, y = b-r*1.25, r = r*1.25 }, { a = 'bomba', x = x+w-4*u-r*1.25, y = b-r*3.75, r = r*.9 }, { a = 'pausa', x = x+w-3*u-r*.55, y = y+2.5*u+r*.55, r = r*.55 } }
end
local function cual(x, y) for _, b in ipairs(mandos()) do if (x-b.x)^2+(y-b.y)^2 < (b.r*1.25)^2 then return b.a end end end
local function campo(x, y) return (x-ox)/esc, (y-oy)/esc end
local function tocaMenu(x, y) x, y = campo(x, y); for i, b in ipairs(botones) do if abs(x-b.x) < b.w/2+8 and abs(y-b.y) < b.h/2+6 then foco = i; pulsa(b); return end end end
local ultBomba = 0
local function tiraBomba(n)
  n = J.eco and J.nave or n or J.nave
  if J.eco then if n.bombas > 0 and not n.caida and not n.entra and reloj-ultBomba > .8 then ultBomba = reloj; R.envia{ t = 'bomba' } end else J.bomba(n) end
end
function love.touchpressed(id, x, y)
  mostrar = true
  if st ~= 'juego' then tocaMenu(x, y) return end
  local a = cual(x, y)
  if a == 'pausa' then pausa() elseif a == 'bomba' then tiraBomba(); toques[id] = 'nada' elseif a then toques[id] = a
  elseif not arrastre then toques[id] = 'nave'; arrastre = { id = id, x = x, y = y, nx = J.nave.x, ny = J.nave.y, dx = J.nave.x, dy = J.nave.y } else toques[id] = 'nada' end
end
function love.touchmoved(id, x, y)
  if arrastre and arrastre.id == id then local a = arrastre; local k = 1.35/esc
    a.dx, a.dy = a.nx+(x-a.x)*k, a.ny+(y-a.y)*k; local lx, ly = max(55, min(1215, a.dx)), max(48, min(J.suelo(), a.dy))   -- al llegar al borde se queda ahí: volver responde al momento
    a.nx, a.ny = a.nx+lx-a.dx, a.ny+ly-a.dy; a.dx, a.dy = lx, ly end
end
function love.touchreleased(id) if arrastre and arrastre.id == id then arrastre = nil end; toques[id] = nil end
function love.mousepressed(x, y, b, istouch) if not istouch and b == 1 and st ~= 'juego' then tocaMenu(x, y) end end
local function mueveFoco(dx, dy)
  local b = botones[foco]; if not b then return end; local m, q
  for i, c in ipairs(botones) do if i ~= foco then local vx, vy = c.x-b.x, c.y-b.y; local a, l = vx*dx+vy*dy, abs(vx*dy)+abs(vy*dx); if a > 12 then local d = a+l*1.6; if not m or d < m then m, q = d, i end end end end
  foco = q or foco
end
local function atras() if st == 'juego' then pausa() elseif st == 'pausa' then R.envia{ t = 'pausa', on = false }; cambia('juego') elseif st == 'hangar' then if invitada() then dejaDobles() else irMapa() end elseif st == 'mapa' then if modo == 'red' then dejaDobles() else irPortada() end elseif st == 'epilogo' then pulsa(botones[1]) elseif st == 'fin' and not J.eco then irMapa() end end
function love.keypressed(k)
  mostrar = false; arrastre = nil
  if love.keyboard.isDown('lgui', 'rgui') then return end
  if k == 'escape' or k == 'p' then atras() return end
  if k == 'm' then musica = not musica; ponMusica(sonando); guarda() return end
  if st == 'juego' then if k == 'c' or k == 'b' then tiraBomba() end return end
  if k == 'return' or k == 'space' or k == 'z' or k == 'kpenter' then pulsa(botones[foco])
  elseif k == 'left' or k == 'a' then mueveFoco(-1, 0) elseif k == 'right' or k == 'd' then mueveFoco(1, 0)
  elseif k == 'up' or k == 'w' then mueveFoco(0, -1) elseif k == 'down' or k == 's' then mueveFoco(0, 1) end
end
function love.gamepadpressed(j, b)
  mostrar = false; arrastre = nil
  if b == 'back' or j:isGamepadDown('back') then return end
  if b == 'start' then if st == 'juego' or st == 'pausa' then atras() else pulsa(botones[foco]) end return end
  if st == 'juego' then if b == 'b' or b == 'y' or b == 'leftshoulder' then tiraBomba(J.naves[dueno(j)]) end return end
  if b == 'a' then pulsa(botones[foco]) elseif b == 'b' then atras()
  elseif b == 'dpleft' then mueveFoco(-1, 0) elseif b == 'dpright' then mueveFoco(1, 0) elseif b == 'dpup' then mueveFoco(0, -1) elseif b == 'dpdown' then mueveFoco(0, 1) end
end
local ejes = {}
function love.gamepadaxis(j, e, v)                    -- la palanca también mueve por los menús
  if abs(v) > .5 then mostrar = false end
  if st == 'juego' or (e ~= 'leftx' and e ~= 'lefty') then return end
  local d = v > .6 and 1 or v < -.6 and -1 or abs(v) < .3 and 0 or nil
  if d and d ~= (ejes[e] or 0) then ejes[e] = d; if d ~= 0 then if e == 'leftx' then mueveFoco(d, 0) else mueveFoco(0, d) end end end
end
local function control()                              -- los controles de cada piloto en este aparato
  local c = { { x = 0, y = 0 }, { x = 0, y = 0 } }; local a = c[1]; local k = love.keyboard.isDown
  if k('left', 'a') then a.x = a.x-1 end; if k('right', 'd') then a.x = a.x+1 end; if k('up', 'w') then a.y = a.y-1 end; if k('down', 's') then a.y = a.y+1 end
  a.fuego = k('space', 'z'); a.carga = k('x')
  for _, j in ipairs(pads()) do local q = c[dueno(j) == 2 and modo == 'mandos' and 2 or 1]
    local x, y = j:getGamepadAxis('leftx'), j:getGamepadAxis('lefty'); if x*x+y*y > .04 then q.x, q.y = q.x+x, q.y+y end
    if j:isGamepadDown('dpleft') then q.x = q.x-1 end; if j:isGamepadDown('dpright') then q.x = q.x+1 end; if j:isGamepadDown('dpup') then q.y = q.y-1 end; if j:isGamepadDown('dpdown') then q.y = q.y+1 end
    if j:isGamepadDown('a') or j:getGamepadAxis('triggerright') > .4 then q.fuego = true end; if j:isGamepadDown('x') or j:isGamepadDown('rightshoulder') then q.carga = true end end
  for _, t in pairs(toques) do if t == 'carga' then a.carga = true end end
  if mostrar then a.fuego = true end                   -- con la pantalla, dispara solo
  if arrastre then if J.nave.entra or J.nave.caida then arrastre.nx, arrastre.ny = arrastre.nx+J.nave.x-arrastre.dx, arrastre.ny+J.nave.y-arrastre.dy; arrastre.dx, arrastre.dy = J.nave.x, J.nave.y end; a.dx, a.dy = arrastre.dx, arrastre.dy end
  for _, q in ipairs(c) do q.x, q.y = max(-1, min(1, q.x)), max(-1, min(1, q.y)) end
  return a, c[2]
end
function love.joystickremoved() if modo == 'mandos' and st == 'juego' then pausa() end end
function love.focus(f) if not f then pausa(); if sonando then mus[sonando]:pause() end else ponMusica(sonando) end end
function love.visible(v) if not v then pausa() end end

---------------------------------------------------------------- dibujo de pantallas
local function lienzo(menu)                            -- el del campo (1280x720) o, de pie, el de los menús
  local w, h = g.getDimensions(); V.on = menu and h > w*1.15
  if V.on then local x, y, aw, ah = love.window.getSafeArea(); esc = min(aw/640, ah/1080); V.H = ah/esc; ox, oy = x+(aw-640*esc)/2, y
  else esc = min(w/W, h/H); ox, oy = (w-W*esc)/2, (h-H*esc)/2 end
  g.origin(); g.translate(ox, oy); g.scale(esc)
end
local function coloca()                                -- los botones, en su sitio de cada lienzo
  if V.on == V.puesto and V.H == V.alto and botones == V.de and #botones == V.n then return end
  V.puesto, V.alto, V.de, V.n = V.on, V.H, botones, #botones
  for i, b in ipairs(botones) do
    b.o = b.o or { b.x, b.y, b.w, b.h }; b.x, b.y, b.w, b.h = unpack(b.o)
    if V.on then
      if b.mis then local h = (V.H-300)/NM; b.x, b.y, b.w, b.h = 320, 176+(b.mis-.5)*h, 580, h-12
      elseif st == 'mapa' or st == 'epilogo' then b.x, b.y, b.w, b.h = 320, V.H-66, 540, 80
      elseif st == 'hangar' and (b.vuelve or b.inicio) then local q = #botones == 5; b.x, b.y, b.w, b.h = b.inicio and 232 or q and 507 or 320, V.H-202, b.inicio and 364 or q and 166 or 540, 90
      elseif b.carta then b.x, b.y, b.w, b.h = 320, 236+(V.H-496)/2+(b.carta == 'p38' and 142 or -142), 560, 265
      elseif st == 'pausa' then b.x, b.y, b.w, b.h = 320, V.H*.36+(i-1)*112, 540, 90
      else b.x, b.y, b.w, b.h = 320, V.H-90-(#botones-i)*112, 540, 90 end
    end
  end
end
local function estrella(x, y, r, llena, a)
  local p = {}; for i = 0, 9 do local q = i%2 == 0 and r or r*.46; local an = -math.pi/2+i*math.pi/5; p[#p+1] = x+cos(an)*q; p[#p+1] = y+sin(an)*q end
  if llena then g.setColor(.9, .76, .4, a or 1) else g.setColor(.16, .17, .15, .8*(a or 1)) end
  for _, t in ipairs(love.math.triangulate(p)) do g.polygon('fill', t) end
  g.setColor(1, 1, 1, (llena and .9 or .4)*(a or 1)); g.setLineWidth(max(1.5, r*.09)); g.polygon('line', p)
end
local function caja(b, f, r) g.setColor(f and .33 or .13, f and .36 or .15, f and .24 or .12, .92); g.rectangle('fill', b.x-b.w/2, b.y-b.h/2, b.w, b.h, r); g.setColor(.9, .84, .6, f and 1 or .4); g.setLineWidth(f and 4 or 2); g.rectangle('line', b.x-b.w/2, b.y-b.h/2, b.w, b.h, r) end
local FICHA = { spit = { 5, 2, 3, 'Ráfaga que lo atraviesa todo' }, p38 = { 3, 4, 5, 'Cañonazo que revienta' } }
local function carta(b, f)
  local a = b.carta; local A, F = J.AVION[a], FICHA[a]; local mio = av1 == a; local x, y = b.x, b.y-b.h/2
  caja(b, f, 22); if mio or modo ~= 'solo' then g.setColor(1, .84, .42, .14); g.rectangle('fill', b.x-b.w/2, y, b.w, b.h, 22) end
  if V.on then D.avion(a, x-130, y+118, 240, sin(D.t*1.6)*60); letra(A.nombre, x-130, y+12, 40, BL, 'c') else D.avion(a, x, y+130, 300, sin(D.t*1.6+(mio and 0 or 2))*60); letra(A.nombre, x-b.w/2+24, y+10, 42, BL) end
  for i, t in ipairs{ 'Velocidad', 'Coraza', 'Fuego' } do local yy = V.on and y+48+(i-1)*44 or y+214+(i-1)*36; local xx = V.on and x+12 or x-190
    letra(t, xx, yy, 25, GR); for k = 1, 5 do g.setColor(k <= F[i] and .86 or .24, k <= F[i] and .76 or .26, k <= F[i] and .46 or .22); g.rectangle('fill', xx+(V.on and 130 or 150)+(k-1)*(V.on and 26 or 42), yy+10, V.on and 20 or 34, 16, 4) end end
  letra(F[4], x, y+b.h-(V.on and 56 or 46), V.on and 27 or 24, VE, 'c')
  local quien; if modo == 'solo' then quien = mio and 'ELEGIDO' or nil else quien = modo == 'red' and ((mio == not invitada()) and 'TÚ' or R.nombre()) or (mio and 'PILOTO 1' or 'PILOTO 2') end
  if quien then letra(quien, x+b.w/2-22, y+(V.on and 6 or 14), 28, D.COLOR[(mio or modo == 'solo') and 1 or 2], 'd') end
end
local ficha_q
local function ficha(b, f)                              -- una misión en el mapa
  local m, c = b.mis, J.campana[b.mis]; local x, y = b.x-b.w/2, b.y-b.h/2; local ab = abierta(m); local im = D.img['mini'..m]; local p = prog[modo == 'solo' and 'solo' or 'doble'][m]
  caja(b, f, 14); local iw, ih = im:getDimensions(); local tx, ty, tam
  if V.on then local h = b.h-16; local k = max(h/ih, 200/iw); ficha_q = ficha_q or g.newQuad(0, 0, 1, 1, iw, ih); ficha_q:setViewport((iw-200/k)/2+50*(iw/360), (ih-h/k)/2, 200/k, h/k); g.setColor(ab and 1 or .3, ab and 1 or .3, ab and 1 or .3); g.draw(im, ficha_q, x+8, y+8, 0, k, k); tx, ty, tam = x+226, y+b.h/2-46, 38
  else local k = (b.w-16)/iw; ficha_q = ficha_q or g.newQuad(0, 0, 1, 1, iw, ih); ficha_q:setViewport(0, 14, iw, 158/k); g.setColor(ab and 1 or .3, ab and 1 or .3, ab and 1 or .3); g.draw(im, ficha_q, x+8, y+8, 0, k, k); tx, ty, tam = x+18, y+166, 34 end
  letra(m..'. '..c.nombre, tx, ty, tam, ab and BL or GR, nil, ab and 1 or .6)
  letra(ab and c.lugar or 'Termina antes la misión '..(m-1), tx, ty+tam*1.12, V.on and 25 or 23, ab and AM or GR, nil, ab and 1 or .6)
  if ab and p[1] > 0 then for i = 1, 3 do if V.on then estrella(x+b.w-118+i*30, y+b.h-24, 12, i <= p[1]) else estrella(x+b.w-126+i*32, y+186, 13, i <= p[1]) end end end
  if not ab then local cx, cy = V.on and x+108 or b.x, V.on and b.y or y+84; g.setColor(.9, .86, .7, .85); g.setLineWidth(6); g.arc('line', 'open', cx, cy-8, 15, -math.pi, 0, 20); g.rectangle('fill', cx-23, cy-8, 46, 34, 5) end
end
local function dibujaBotones()
  for i, b in ipairs(botones) do local f = i == foco
    if b.carta then carta(b, f) elseif b.mis then ficha(b, f) else
      caja(b, f, b.h/2.6); local t = b.t; if b.inicio then t = inicio == 1 and 'Salir desde el principio' or 'Salir desde «'..J.mision[inicio].nombre..'»' end
      local s = b.h*.43; local fw, p = fuente(s); s = min(s, s*(b.w-36)/(fw:getWidth(t)*s/p)); letra(t, b.x, b.y-s*.84, s, b.fuerte and AM or BL, 'c') end end
end
local function velo(a) g.origin(); g.setColor(.05, .055, .05, a); g.rectangle('fill', 0, 0, g.getDimensions()); g.translate(ox, oy); g.scale(esc) end
local function corazon(x, y, k, a) g.setColor(.2, .03, .05, a); g.circle('fill', x-5*k, y-3*k, 7.6*k, 20); g.circle('fill', x+5*k, y-3*k, 7.6*k, 20); g.polygon('fill', x-12.4*k, y-.6*k, x+12.4*k, y-.6*k, x, y+13.4*k)
  g.setColor(1, .28, .3, a); g.circle('fill', x-5*k, y-3*k, 6*k, 20); g.circle('fill', x+5*k, y-3*k, 6*k, 20); g.polygon('fill', x-10.4*k, y-.6*k, x+10.4*k, y-.6*k, x, y+11*k) end
local function quien(i) if J.eligio then return i == J.nave.i and 'Tú' or R.nombre() end; return 'Piloto '..i end
local function marcador()
  for i, n in ipairs(J.naves) do
    local s = i == 1 and 1 or -1; local x = i == 1 and 106 or 1168; local al = i == 2 and 'd' or nil; local a = n.caida and .5 or 1; local y = 8
    if J.duo then letra(quien(i), x, 4, 20, D.COLOR[i], al, a); y = 24 end
    letra(tostring(n.puntos), x, y, 34, BL, al, a)
    if n.caida then if J.duo then letra('Derribado', x, 64, 26, RO, al) end else for k = 1, J.AVION[n.tipo].vida do if k <= n.vida then corazon(x+s*(13+(k-1)*29), y+56, 1.05, 1) else g.setColor(.06, .065, .06, .5); g.circle('fill', x+s*(13+(k-1)*29), y+56, 7, 16) end end end
    local xi = x+s*18; for _, q in ipairs{ { 'balas', n.armas }, { 'cohete', n.cohetes }, { 'bomba', n.bombas } } do if q[2] > 0 or q[1] == 'bomba' then g.setColor(1, 1, 1, q[2] > 0 and a or .4); D.pon(D.img['m_'..q[1]], xi, y+97, 36); letra(tostring(q[2]), xi+(s > 0 and 23 or -23), y+80, 24, BL, al, a); xi = xi+s*68 end end
  end
  if not J.duo then for i = 1, J.reservas do g.setColor(1, 1, 1); D.pon(D.img[J.nave.tipo..'1'], 1150-(i-1)*76, 34, 66) end end
  if J.duo and not J.fin then for i, n in ipairs(J.naves) do
    if J.t < 5 and not n.caida then letra(quien(i), n.x, n.y-64, 24, D.COLOR[i], 'c', min(1, 5-J.t)) end
    if n.caida then letra(n == J.nave and J.eligio and 'Te han derribado: vuelves si tu compañero recoge el paracaídas' or 'Recoge el paracaídas para rescatar a tu compañero', 640, 676, 24, AM, 'c', .75+.25*sin(reloj*6)) end end end
  if nota then letra(nota, 640, 152, 28, AM, 'c', min(1, notaT)) end
  local b = J.jefe
  if b and not b.muere and not b.llega then
    local tm = b.max*(J.JEFE.vtor or 90)/(J.JEFE.vida or 800); local resto = b.vida; for _, p in ipairs(b.tor) do resto = resto+max(0, p.vida) end; resto = max(0, resto/(b.max+3*tm))   -- las torretas también cuentan en la barra
    letra(J.JEFE.nombre, 640, 2, 24, BL, 'c'); g.setColor(.05, .05, .12, .8); g.rectangle('fill', 400, 36, 480, 16, 7); g.setColor(1, .35+.4*b.golpe, .2); g.rectangle('fill', 402, 38, 476*resto, 12, 5)
    if b.fase == 1 then local v = 0; for _, p in ipairs(b.tor) do if p.vida > 0 then v = v+1 end end; letra(v == 3 and 'Derriba las tres torretas' or v == 2 and 'Quedan dos torretas' or 'Queda una torreta', 640, 54, 22, AM, 'c') elseif b.fase == 2 and b.vida > b.max*.7 then letra('¡El núcleo está abierto! Dispara al centro', 640, 54, 22, AM, 'c') end
  end
  local l = D.letrero; if l and J.mision[l.i] then local a = min(1, l.t*2.5)*min(1, max(0, 3.4-l.t)); if a > 0 then letra(J.mision[l.i].nombre, 640, 232, 72, BL, 'c', a); letra(J.mision[l.i].sub, 640, 320, 32, AM, 'c', a) end end
  for _, s in ipairs(D.senales or {}) do if s.k == 'peligro' then letra('¡PELIGRO!', 640, 250, 92, RO, 'c', .5+.5*sin(s.t*16)) elseif s.k == 'detras' then letra('¡Por detrás!', 118, s.y-20, 32, RO, nil, .6+.4*sin(s.t*20)) end end
  if J.nm == 1 and J.ntramo == 1 and primera <= 2 and J.t > 4 and J.t < 15 then local a = min(1, J.t-4)*min(1, 15-J.t)
    if J.t < 9.5 then letra(mostrar and 'Arrastra el dedo para volar: dispara solo' or 'Muévete con las flechas y dispara con espacio (en el mando, A)', 640, 596, 28, BL, 'c', a)
    else letra(mostrar and 'Mantén el botón grande y suéltalo: disparo cargado' or 'Mantén X y suéltala: disparo cargado. Con C (en el mando, B), la bomba', 640, 596, 28, BL, 'c', a) end end
end
local function dibujaMandos()
  g.origin(); local n = J.nave
  for _, b in ipairs(mandos()) do
    local on = false; for _, a in pairs(toques) do on = on or a == b.a end; local q = b.r*.42
    g.setColor(.12, .14, .1, on and .7 or .42); g.circle('fill', b.x, b.y, b.r, 48); g.setColor(.9, .86, .68, on and 1 or .6); g.setLineWidth(max(1.5, b.r*.05)); g.circle('line', b.x, b.y, b.r, 48)
    if b.a == 'pausa' then g.rectangle('fill', b.x-q*.8, b.y-q, q*.55, q*2); g.rectangle('fill', b.x+q*.25, b.y-q, q*.55, q*2)
    elseif b.a == 'carga' then
      if n.cg > 0 then g.setColor(1, 1, n.cg >= 1 and .5 or 1, 1); g.setLineWidth(b.r*.13); g.arc('line', 'open', b.x, b.y, b.r*.9, -math.pi/2, -math.pi/2+n.cg*2*math.pi, 40) end
      g.setColor(1, .55, .15, .95); g.circle('fill', b.x, b.y, q*(.8+.45*n.cg), 32); g.setColor(1, .95, .7); g.circle('fill', b.x, b.y, q*(.42+.3*n.cg), 32); g.setLineWidth(max(1.5, b.r*.05)); for i = 0, 5 do local a = i*math.pi/3; g.line(b.x+cos(a)*q*1.35, b.y+sin(a)*q*1.35, b.x+cos(a)*q*1.75, b.y+sin(a)*q*1.75) end
    else g.setColor(1, 1, 1, n.bombas > 0 and not n.caida and .95 or .3); D.pon(D.img.m_bomba, b.x, b.y, b.r*1.5); local e = esc; esc = 1; letra(tostring(n.bombas), b.x+b.r*.72, b.y+b.r*.2, b.r*.62, BL, 'c'); esc = e end
  end
end
local function portada()
  local t = D.t; local x0, y0, k = 640, 0, 1; if V.on then x0, y0, k = 320, V.H*.17, .62 end
  local function caza(x, y, w, f) g.push(); g.translate(x0+x*k, y0+y*k+sin(t*1.5+f)*8); g.setColor(1, 1, 1); D.pon(D.img.caza, 0, 0, w*k, .05*sin(t+f)); g.pop() end
  caza(430, 175, 120, 1); caza(520, 245, 100, 2); caza(330, 120, 86, 3)
  if V.on then letra('ESCUADRÓN', 320, V.H*.12, 104, BL, 'c'); letra('CANAL', 320, V.H*.12+98, 128, AM, 'c'); D.avion('p38', 360, max(V.H*.48, V.H*.12+425)+sin(t*1.3)*9, 360, sin(t*1.3+1)*50); D.avion('spit', 250, max(V.H*.35, V.H*.12+290)+sin(t*1.7)*9, 350, sin(t*1.7+1)*50)
  else letra('ESCUADRÓN CANAL', 640, 28, 116, BL, 'c'); D.avion('p38', 800, 330+sin(t*1.3)*9, 340, sin(t*1.3+1)*50); D.avion('spit', 430, 262+sin(t*1.7)*9, 350, sin(t*1.7+1)*50) end
  dibujaBotones()
  letra('v'..VERSION, V.on and 626 or 1262, V.on and V.H-26 or 692, 17, GR, 'd', .8)
  if nota then if V.on then parrafo(nota, 320, V.H*.57, 580, 28, AM) else letra(nota, 640, 396, 25, AM, 'c', min(1, notaT)) end end
end
local function mapa()
  velo(.5); if V.on then letra('Misiones', 320, 70, 64, BL, 'c') else letra('Misiones', 640, 12, 64, BL, 'c') end
  dibujaBotones(); if nota then if V.on then letra(nota, 320, 146, 22, AM, 'c', min(1, notaT)) else letra(nota, 640, 84, 26, AM, 'c', min(1, notaT)) end end
end
local function hangar()
  local c = V.on and 320 or 640; velo(.35); local m = J.campana[mision]
  letra('Misión '..mision..': '..m.nombre, c, V.on and 64 or 14, V.on and 54 or 54, BL, 'c')
  if V.on then parrafo(m.texto, c, 132, 560, 27, AM) else letra(m.texto, c, 80, 28, AM, 'c') end
  local p = pr(); local txt = invitada() and 'Esperando a que '..R.nombre()..' despegue…' or p[2] > 0 and 'Récord: '..p[2] or modo == 'solo' and 'Elige tu avión' or 'Toca un avión para cambiároslos'
  if V.on then letra(txt, c, 204, 25, GR, 'c') else letra(txt, c, 110, 22, GR, 'c') end; if p[1] > 0 and not V.on then for i = 1, 3 do estrella(1060+i*46, 58, 19, i <= p[1]) end end
  dibujaBotones(); if nota then letra(nota, c, V.on and V.H-284 or 548, V.on and 22 or 26, AM, 'c', min(1, notaT)) end
end
local function epilogo()
  g.origin(); local w, h = g.getDimensions(); local im = D.img.final; if not im then return end; local k = max(w/im:getWidth(), h/im:getHeight()); g.setColor(1, 1, 1); g.draw(im, w/2, h/2, 0, k, k, im:getWidth()/2, im:getHeight()/2)
  lienzo(true); local c = V.on and 320 or 640; local y = V.on and V.H*.12 or 40; local function a(t) return max(0, min(1, (tst-t)*.8)) end
  letra('Mayo de 1945', c, y, V.on and 76 or 84, BL, 'c', a(.6)); letra('La guerra en Europa ha terminado.', c, y+(V.on and 104 or 104), 34, AM, 'c', a(2)); letra('El Escuadrón Canal vuelve a casa.', c, y+148, 34, AM, 'c', a(3.4))
  local t, e = 0, 0; for _, p in ipairs(prog[modo == 'solo' and 'solo' or 'doble']) do t = t+p[2]; e = e+p[1] end
  letra(('%d de %d estrellas · %d puntos'):format(e, NM*3, t), c, V.on and V.H-190 or 560, 30, BL, 'c', a(5)); dibujaBotones()
end
local function fin()
  local r = resultado; local c = V.on and 320 or 640; local y = V.on and V.H*.2 or 70; velo(.5)
  letra(r.gana and '¡Misión cumplida!' or 'Derribados', c, y, V.on and 66 or 84, r.gana and BL or RO, 'c'); y = y+(V.on and 130 or 150)
  if r.gana then for i = 1, 3 do local a = max(0, min(1, (tst-.3-i*.35)*4)); estrella(c+(i-2)*120, y+50, 50*(1.6-.6*a), i <= r.est, a) end; y = y+125
  else letra('Hasta «'..J.campana[r.m].tramos[r.tramo].nombre..'»', c, y, 34, GR, 'c'); y = y+70 end
  letra(tostring(r.puntos)..' puntos', c, y, 50, AM, 'c'); y = y+62
  if r.record then letra('¡Nuevo récord!', c, y, 32, VE, 'c') else letra('Récord: '..pr()[2], c, y, 28, GR, 'c') end; y = y+48
  if r.duo then letra(quien(1)..': '..r.duo[1], c-20, y, 28, D.COLOR[1], 'd'); letra(quien(2)..': '..r.duo[2], c+20, y, 28, D.COLOR[2]) end
  if J.eco then letra('Esperando a '..R.nombre()..'…', c, V.on and V.H-210 or 548, 28, AM, 'c') end
  dibujaBotones()
end
---------------------------------------------------------------- arranque y bucle
function love.load()
  love.graphics.setDefaultFilter('linear', 'linear'); D.carga(); D.cargaSombra(); lee()
  for n in pairs(VOL) do local d = love.sound.newSoundData('snd/'..n..'.ogg'); S[n] = { i = 0 }; for i = 1, 4 do S[n][i] = love.audio.newSource(d) end end
  for m = 1, NM-1 do if abierta(m+1) then mision = m+1 end end
  motor = love.audio.newSource('snd/motor.ogg', 'static'); motor:setLooping(true)
  J.dist, J.naves, J.obst, J.enemigos, J.tiros, J.balas, J.mejoras = 0, {}, {}, {}, {}, {}, {}; irPortada()
  if love.filesystem.getInfo('dev.lua') then require('dev'){ J = J, R = R, fin = function() return resultado end, control = function(f) control = f end, st = function() return st end, modo = function(m) if m then modo = m end; return modo end, irHangar = function(m) modo = m or modo; irHangar() end, irPortada = irPortada, irMapa = irMapa, irEpilogo = irEpilogo, mision = function(m) if m then mision = m end; return mision end, empieza = empieza, termina = termina, mandos = mandos, mostrar = function() return mostrar end, botones = function() return botones end, prog = prog, pon = function(a) av1 = a; inicio = 1 end, lienzo = function() return esc, ox, oy end, pulsa = function(i) tst = 1; pulsa(botones[i]) end } end
end
local function suenaMotor()
  if st == 'juego' and not J.fin and not J.nave.caida then motor:setVolume(.17+.1*max(0, min(1, J.vel-1))); motor:setPitch(max(.6, min(2, (J.nave.tipo == 'spit' and 1.05 or .88)*(.92+.1*J.vel+J.nave.vx*.0002)))); if not motor:isPlaying() then motor:play() end
  elseif motor:isPlaying() then motor:pause() end
end
function love.update(dt)
  dt = min(dt, .1); reloj = reloj+dt; tst = tst+dt; notaT = notaT-dt; if notaT <= 0 then nota = nil end
  R.mueve(); mandaSala(dt)
  if st == 'juego' then
    acc = acc+dt
    while acc >= 1/60 and st == 'juego' do
      local c1, c2 = control(); acc = acc-1/60
      if J.eco then sinSenal = R.sigue(1/60, c1) and sinSenal+1/60 or 0
      elseif J.eligio then J.paso(c1, { pon = R.mando.llego and R.mando.x, pony = R.mando.y, fuego = R.mando.fuego, carga = R.mando.carga }); R.apunta(J.avisos); R.manda(1/60, c1)
      else J.paso(c1, c2) end
      avisos(); if not J.eco and J.fin and J.tfin > (J.fin == 'ganado' and 2.2 or 2) then termina() end
    end
  elseif st ~= 'pausa' then J.dist = (J.dist or 0)+dt*300 end
  suenaMotor(); if st ~= 'pausa' then D.pasa(dt, st == 'juego') end
end
function love.draw()
  local w, h = g.getDimensions(); local e = min(w/W, h/H)
  if e ~= V.e then V.e = e; fuentes = {} end
  local enjuego = st == 'juego' or st == 'pausa' or st == 'fin'
  lienzo(false); local q = (st == 'pausa' and 0 or D.sacude)*esc; local sx, sy = (love.math.random()-.5)*q, (love.math.random()-.5)*q
  g.origin(); g.translate(ox+sx, oy+sy); g.scale(esc); local x0, y0 = -ox/esc, -oy/esc
  D.fondo(x0-20, x0+w/esc+20, y0-20, y0+h/esc+20)
  if enjuego then D.campo(); D.delante(x0, x0+w/esc) end; D.cae(x0, x0+w/esc, y0, y0+h/esc)
  g.origin(); D.grano(w, h); g.translate(ox+sx, oy+sy); g.scale(esc)   -- el grano va sobre la escena, no sobre las letras
  if enjuego then
    for _, a in ipairs(D.textos) do local k = a.t/a.vida; letra(a.s, a.x, a.y-a.tam*.6-40*k, a.tam, a.c, 'c', min(1, (1-k)*2.5)) end
    g.origin(); g.translate(ox, oy); g.scale(esc); if st == 'juego' then marcador(); if J.eco and sinSenal > 1 then letra('Esperando a '..R.nombre()..'…', 640, 400, 40, AM, 'c') end end
    if D.fogonazo > 0 then g.origin(); if D.rojo then g.setColor(1, .1, .1, D.fogonazo*.6) else g.setColor(1, .97, .85, D.fogonazo) end; g.rectangle('fill', 0, 0, w, h); g.translate(ox, oy); g.scale(esc) end
    if st ~= 'juego' then lienzo(true); coloca() end
    if st == 'pausa' then velo(.55); if V.on then letra('Pausa', 320, V.H*.36-250, 120, BL, 'c') else letra('Pausa', 640, 130, 80, BL, 'c') end; dibujaBotones() elseif st == 'fin' then fin() elseif mostrar then dibujaMandos() end
  else lienzo(true); coloca(); if st == 'portada' then portada() elseif st == 'mapa' then mapa() elseif st == 'epilogo' then epilogo() else hangar() end end
  g.origin(); g.setColor(1, 1, 1)
end
