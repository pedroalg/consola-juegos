-- Acequia: gira canales y abre compuertas para que el agua llegue a los huertos.
-- Reglas en juego.lua, niveles en niveles.lua, máquina en ia.lua, dibujo en dibujo.lua, dos consolas en red.lua.
local J, IA, N, D, S, R = require 'juego', require 'ia', require 'niveles', require 'dibujo', require 'sonido', require 'red'
local g = love.graphics
local W, H = 1280, 720
local ox, oy, esc = 0, 0, 1
local vert, VH = false, 1280            -- de pie, los menús usan un lienzo propio de 720 x VH dentro del área segura
local pw, ph = W, H                     -- la pantalla entera, para los fondos
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local BLANCO, GRIS, AMAR = { 1, .98, .92 }, { .93, .88, .76 }, { 1, .85, .38 }
local MADERA, AZUL, VERDE, ROJO, HECHO = { .66, .55, .48 }, { .32, .72, 1.3 }, { .55, .74, .42 }, { .90, .52, .36 }, { .52, .68, .40 }

local st = 'menu'                       -- menu, niveles, duelo, ayuda, juego, fin
local modo, tipo, nivel = 'solo', 'solo', 1   -- tipo: solo, maquina, aqui, red
local prog = { solo = {}, equipo = {} }
local pausa, prisa, acum, reloj, tfin = false, false, 0, 0, 0
local aviso, teclas, sel = nil, false, 1      -- teclas: se juega con teclado o mando (se ve el cursor)
local cur = { { x = 1, y = 1 }, { x = 1, y = 1 } }
local habil, eIA = 2, 0
local HAB = { { 'Tranquila', 2.6 }, { 'Normal', 1.5 }, { 'Rápida', .8 } }
local zonas = {}
local reparto                           -- coloca el tablero; está más abajo
local espera                             -- la otra consola aún no ha contestado

local function di(s, t) aviso = { s = s, t = t or 3.5 } end
local function invitada() return tipo == 'red' and R.activa and not R.anfitrion() end
local function yo() return invitada() and 2 or 1 end
local function lee() local s = love.filesystem.read('progreso.txt'); for m, k, e in (s or ''):gmatch('(%a+) (%d+) (%d)') do if prog[m] and N[m][tonumber(k)] then prog[m][tonumber(k)] = min(3, tonumber(e)) end end end
local function guarda() local t = {}; for _, m in ipairs{ 'solo', 'equipo' } do for k = 1, #N[m] do if prog[m][k] then t[#t + 1] = m .. ' ' .. k .. ' ' .. prog[m][k] end end end; love.filesystem.write('progreso.txt', table.concat(t, '\n')) end
local function va(a) st = a; sel = (a == 'niveles' or a == 'duelo') and 2 or 1; zonas = {}; reloj = 0; espera = nil end

---------------------------------------------------------------- empezar y acabar
local function arranca(m, i, t)
  modo, nivel, tipo = m, i, t; J.nueva(N[m][i], m); D.nuevo(); reparto(); pausa, prisa, acum, tfin, eIA = false, false, 0, 0, 2
  for j = 1, 2 do cur[j].x = m == 'solo' and floor(J.cx) or j == 1 and floor(J.cx) - 1 or math.ceil(J.cx) + 1; cur[j].y = math.ceil(J.H / 2) end
  va('juego')
end
local function lanza(m, i, t)            -- t = 'red' necesita a la otra consola
  if t ~= 'red' then R.activa = false; arranca(m, i, t); return end
  if not R.listo() then di(not R.hay and 'Esta versión de la Consola no puede conectarse con otra.' or R.motivo() == 'otra version' and 'La otra consola tiene otra versión de Acequia. Actualízala.' or 'Conecta la otra consola desde los cartuchos (botón de las dos personas) y abre Acequia en las dos.', 6); return end
  if R.anfitrion() then local p = R.partida % 1000 + 1; R.empieza(p); R.envia{ t = 'nueva', p = p, m = m, i = i }; arranca(m, i, 'red')
  else R.envia{ t = 'pide', m = m, i = i }; di('Pidiendo la partida a ' .. R.nombre() .. '…', 2) end
end
local function ocupada() return st == 'juego' and tipo ~= 'red' end
local function vale(m) return (m.m == 'equipo' or m.m == 'duelo') and R.num(m.i, 1, #N[m.m]) and m.i % 1 == 0 end
R.al('nueva', function(m) if R.anfitrion() or not vale(m) or not R.num(m.p, 0, 1e6) then return end
  if ocupada() then R.envia{ t = 'ocupada', p = m.p }; di(R.nombre() .. ' quiere jugar contigo. Sal de esta partida para entrar.'); return end
  R.empieza(m.p); arranca(m.m, m.i, 'red') end)
R.al('pide', function(m) if not R.anfitrion() or not vale(m) then return end
  if ocupada() then R.envia{ t = 'ocupada' }; di(R.nombre() .. ' quiere jugar contigo. Sal de esta partida para empezar.'); return end
  lanza(m.m, m.i, 'red') end)
R.al('ocupada', function() di(R.nombre() .. ' está en otra partida.'); if tipo == 'red' and R.activa then R.activa = false; va('menu') end end)
R.al('pausa', function(m) if tipo == 'red' and R.activa and m.p == R.partida and st == 'juego' then pausa = m.v == true; sel = 1 end end)
R.al('sale', function(m) if tipo == 'red' and R.activa and m.p == R.partida then R.activa = false; va('menu'); di(R.nombre() .. ' ha dejado la partida.') end end)
R.al('corte', function()                -- sin la otra consola: cada una sigue por su cuenta con lo que había
  local inv = invitada(); R.activa = false; if tipo ~= 'red' then return end
  if st == 'juego' and not J.fin then
    if modo == 'duelo' and not inv then tipo = 'maquina'; di('Se ha cortado la conexión. Sigues contra la máquina.', 5)
    elseif modo == 'equipo' then tipo = 'aqui'; J.libre = true; di('Se ha cortado la conexión. Ahora puedes tocar los dos lados.', 5)
    else tipo = 'aqui'; va('menu'); di('Se ha cortado la conexión.', 5) end
  else tipo = 'aqui'; if st == 'fin' or st == 'juego' then va('menu') end; di('Se ha cortado la conexión.', 5) end
end)
local function ponPausa(v) if st ~= 'juego' or J.fin or pausa == v then return end; pausa = v; sel = 1; if tipo == 'red' then R.envia{ t = 'pausa', p = R.partida, v = v } end end
local function deja() if tipo == 'red' and R.activa then R.envia{ t = 'sale', p = R.partida }; R.activa = false end; pausa = false
  va(modo == 'duelo' and 'duelo' or 'niveles') end
local function termina()
  va('fin'); S.suena(((J.fin == 'gana') or (J.fin == yo()) or (tipo == 'aqui' and modo == 'duelo')) and 'gana' or 'pierde')
  if modo ~= 'duelo' then local e = J.estrellas(); if e > (prog[modo][nivel] or 0) then prog[modo][nivel] = e; guarda() end end
end

---------------------------------------------------------------- piezas de pantalla
local function zona(x, y, w, h, f, i) zonas[#zonas + 1] = { ox + x * esc, oy + y * esc, w * esc, h * esc, f, i } end   -- en puntos de pantalla
local function boton(x, y, w, h, s, f, o)     -- o: { sub, color, t }
  o = o or {}; local n = #zonas + 1; local si = teclas and sel == n; local c = o.color or MADERA
  D.tabla(x, y, w, h, c); if si then g.setColor(AMAR); g.setLineWidth(5); g.rectangle('line', x - 3, y - 3, w + 6, h + 6, 16) end
  D.texto(s, x + w / 2, o.sub and y + h * .36 or y + h / 2, o.t or 30, 'center'); if o.sub then D.texto(o.sub, x + w / 2, y + h * .72, o.ts or 20, 'center', GRIS) end
  zona(x, y, w, h, f)
end
local function velo(a) g.setColor(.09, .05, .03, a); g.rectangle('fill', -ox / esc, -oy / esc, pw / esc, ph / esc) end
local function atrasBoton(f) if vert then boton(60, VH - 100, 600, 84, 'Volver', f, { t = 36 }); return end; boton(1080, 24, 160, 56, 'Volver', f, { t = 26 }) end

local function menuVertical()
  D.rotulo('ACEQUIA', 360 - D.ancho('ACEQUIA', 144) / 2, 160, 144)
  g.setColor(.09, .05, .03, .62); g.rectangle('fill', 40, 252, 640, 58, 18); D.texto('Riega los huertos antes de que se sequen', 360, 281, 31, 'center')
  local y = VH - 502; local o = function(s, c) return { sub = s, color = c, t = 42, ts = 27 } end
  boton(60, y, 600, 118, 'Jugar solo', function() modo, tipo = 'solo', 'solo'; va('niveles') end, o(#N.solo .. ' niveles', AZUL))
  boton(60, y + 132, 600, 118, 'En equipo', function() modo, tipo = 'equipo', R.listo() and 'red' or 'aqui'; va('niveles') end, o('Dos personas y la misma agua', VERDE))
  boton(60, y + 264, 600, 118, 'Duelo', function() modo, tipo = 'duelo', R.listo() and 'red' or 'maquina'; va('duelo') end, o('Quítale el agua al otro', ROJO))
  boton(60, y + 396, 293, 86, 'Cómo se juega', function() va('ayuda') end, { t = 33 }); boton(367, y + 396, 293, 86, S.on and 'Sonido: sí' or 'Sonido: no', function() S.on = not S.on end, { t = 33 })
end
local function menu()
  if vert then return menuVertical() end
  D.rotulo('ACEQUIA', 92, 100, 118); g.setColor(.09, .05, .03, .6); g.rectangle('fill', 90, 170, 440, 40, 12); D.texto('Riega los huertos antes de que se sequen', 310, 190, 20, 'center')
  boton(90, 232, 440, 92, 'Jugar solo', function() modo, tipo = 'solo', 'solo'; va('niveles') end, { sub = #N.solo .. ' niveles', color = AZUL, t = 34 })
  boton(90, 340, 440, 92, 'En equipo', function() modo, tipo = 'equipo', R.listo() and 'red' or 'aqui'; va('niveles') end, { sub = 'Dos personas y la misma agua', color = VERDE, t = 34 })
  boton(90, 448, 440, 92, 'Duelo', function() modo, tipo = 'duelo', R.listo() and 'red' or 'maquina'; va('duelo') end, { sub = 'Quítale el agua al otro', color = ROJO, t = 34 })
  boton(90, 556, 212, 62, 'Cómo se juega', function() va('ayuda') end, { t = 26 }); boton(318, 556, 212, 62, S.on and 'Sonido: sí' or 'Sonido: no', function() S.on = not S.on end, { t = 26 })
end
local QUIEN = { aqui = 'En este aparato', red = 'Dos consolas', maquina = 'Contra la máquina' }
local function eligeQuien(l, y) local n = #l; local v = vert; for k, t in ipairs(l) do boton(v and 60 or 640 - n * 150 + (k - 1) * 300 + 8, v and y + (k - 1) * 84 or y, v and 600 or 284, v and 74 or 58, QUIEN[t], function() tipo = t; if t == 'red' and not R.listo() then lanza(modo == 'duelo' and 'duelo' or 'equipo', 1, 'red') end end, { t = v and 34 or 25, color = tipo == t and AZUL or nil }) end end
local function nivelesVertical()
  D.texto(modo == 'solo' and 'Elige nivel' or 'En equipo', 370, 46, 54, 'center')
  local y0 = 110; if modo == 'equipo' then eligeQuien({ 'aqui', 'red' }, 110); y0 = 294 end
  local l = N[modo]; local col = modo == 'solo' and 3 or 2; local w = 680 / col; local h = min(170, (VH - y0 - 116) / math.ceil(#l / col))
  for k, nv in ipairs(l) do local x, y = 20 + (k - 1) % col * w, y0 + floor((k - 1) / col) * h; local e = prog[modo][k]
    boton(x + 5, y + 5, w - 10, h - 10, '', function() lanza(modo, k, tipo) end, { color = e and HECHO or nil })
    D.texto(k, x + w / 2, y + h * .25, 38, 'center'); D.texto(nv.n, x + w / 2, y + h * .53, min(27, 27 * (w - 34) / D.ancho(nv.n, 27)), 'center', BLANCO)
    for i = 1, 3 do D.estrella(x + w / 2 + (i - 2) * 38, y + h * .78, 15, e and i <= e) end end
  atrasBoton(function() va('menu') end)
end
local function niveles()
  if vert then return nivelesVertical() end
  D.texto(modo == 'solo' and 'Elige nivel' or 'En equipo', 640, 52, 44, 'center'); atrasBoton(function() va('menu') end)
  local y0, col = 110, 5; if modo == 'equipo' then eligeQuien({ 'aqui', 'red' }, 100); y0, col = 196, 4 end
  local l = N[modo]; local filas = math.ceil(#l / col); local w = 1160 / col; local h = min(150, (H - y0 - 24) / filas)
  for k, nv in ipairs(l) do local x, y = 60 + (k - 1) % col * w, y0 + floor((k - 1) / col) * h; local e = prog[modo][k]
    boton(x + 6, y + 6, w - 12, h - 12, '', function() lanza(modo, k, tipo) end, { color = e and HECHO or nil })
    D.texto(k, x + w / 2, y + h * .27, 34, 'center'); D.texto(nv.n, x + w / 2, y + h * .54, min(20, 20 * (w - 28) / D.ancho(nv.n, 20)), 'center', BLANCO)
    for i = 1, 3 do D.estrella(x + w / 2 + (i - 2) * 34, y + h * .78, 14, e and i <= e) end end
end
local function dueloVertical()
  D.texto('Duelo', 370, 46, 54, 'center'); eligeQuien({ 'maquina', 'aqui', 'red' }, 110); local y = 372
  if tipo == 'maquina' then boton(60, y, 600, 74, 'Máquina: ' .. HAB[habil][1]:lower(), function() habil = habil % 3 + 1 end, { t = 32 }) end
  local SUB = { 'Una fuente en el centro', 'Más huertos y más cruces', 'Con topos que tapan canales' }
  for k, nv in ipairs(N.duelo) do boton(60, y + 100 + (k - 1) * 134, 600, 120, nv.n, function() lanza('duelo', k, tipo) end, { sub = SUB[k], color = ROJO, t = 40, ts = 26 }) end
  local a = D.parrafo('Cada uno tiene los huertos de su lado. Gana quien más cestas recoja en ' .. J.DUELO .. ' segundos.', 40, y + 512, 640, 27, BLANCO)
  D.parrafo('Los canales del centro los puede girar cualquiera, pero quedan fijos un momento.', 40, y + 520 + a, 640, 27, GRIS); atrasBoton(function() va('menu') end)
end
local function pantallaDuelo()
  if vert then return dueloVertical() end
  D.texto('Duelo', 640, 52, 44, 'center'); atrasBoton(function() va('menu') end)
  eligeQuien({ 'maquina', 'aqui', 'red' }, 110)
  if tipo == 'maquina' then boton(500, 186, 280, 54, 'Máquina: ' .. HAB[habil][1]:lower(), function() habil = habil % 3 + 1 end, { t = 24 }) end
  local SUB = { 'Una fuente en el centro', 'Más huertos y más cruces', 'Con topos que tapan canales' }
  for k, nv in ipairs(N.duelo) do boton(100 + (k - 1) * 370, 270, 340, 170, nv.n, function() lanza('duelo', k, tipo) end, { sub = SUB[k], color = ROJO, t = 34 }) end
  D.texto('Cada uno tiene los huertos de su lado. Gana quien más cestas recoja en ' .. J.DUELO .. ' segundos.', 640, 520, 26, 'center', BLANCO)
  D.texto('Los canales del centro los puede girar cualquiera, pero quedan fijos un momento.', 640, 562, 26, 'center', GRIS)
end
local function ayuda()
  D.texto('Cómo se juega', vert and 370 or 640, vert and 46 or 52, vert and 54 or 44, 'center'); atrasBoton(function() va('menu') end)
  local l = { 'Toca un canal para girarlo y une la fuente con los huertos.', 'Toca la fuente para abrir el agua. Antes de eso, los huertos casi no se secan.',
    'La barra de cada huerto es su agua. Si pasa de la raya blanca, la planta crece.', 'Cuando termina de crecer se cosecha sola. Si un huerto se seca del todo, pierdes.',
    'En los cruces el agua se reparte. Por las bocas sueltas se derrama.', 'Cuanta menos agua derrames, más estrellas.', 'Las compuertas cortan el agua sin derramarla. Los canales oscuros no giran.' }
  if vert then local paso = min(122, (VH - 330) / 7); for i, s in ipairs(l) do local y = 104 + (i - .5) * paso; g.setColor(.16, .45, .62); g.circle('fill', 60, y, 26); D.texto(i, 60, y, 32, 'center'); D.parrafo(s, 108, y - 21 * math.ceil(D.ancho(s, 26) / 560), 590, 26, nil, nil, 'left') end
    D.parrafo('Teclado: flechas y espacio. Mando: cruceta y A. Con X gira al revés. Dos en este aparato: cada uno toca su mitad.', 30, VH - 204, 660, 22, GRIS); return end
  for i, s in ipairs(l) do g.setColor(.16, .45, .62); g.circle('fill', 130, 90 + i * 62, 20); D.texto(i, 130, 90 + i * 62, 24, 'center'); D.texto(s, 170, 90 + i * 62, 26) end
  D.texto('Teclado: flechas y espacio (X gira al revés, F va más deprisa). Mando: cruceta o palanca y A (X gira al revés).', 640, 610, 22, 'center', GRIS)
  D.texto('Dos en este aparato: cada uno toca su mitad. Con teclado, WASD y espacio, o flechas e Intro.', 640, 650, 22, 'center', GRIS)
end
local function reloj2(t) t = max(0, math.ceil(t)); return ('%d:%02d'):format(floor(t / 60), t % 60) end
local function solano(y)                  -- cartel de 250 de ancho centrado en 640
  if J.sol > 0 then local s = J.sol == 1 and 'Llega el solano' or '¡Solano!'; D.tabla(520, y, 250, 42, { 1, .6, .3 }); D.pon('sol', 526, y + 20, J.sol == 2 and 74 + 5 * math.sin(reloj * 6) or 60, reloj * .4); D.texto(s, 660, y + 22, 25, 'center') end
end
local function marcadorVertical()        -- a dobles vale el de siempre, corrido al centro
  D.texto(nivel .. '. ' .. J.nv.n, 370, 44, 42, 'center'); D.tabla(110, 96, 500, 72, MADERA)
  local a, b = J.limites(); local l = J.litros(); local e = l <= a and 3 or l <= b and 2 or 1
  D.gota(146, 131, 20); D.texto('Derramada: ' .. l .. ' L', 174, 133, 31); for i = 1, 3 do D.estrella(452 + i * 40, 131, 18, i <= e) end
  g.push(); g.translate(-280, 0); solano(180); g.pop()
end
local function marcador()
  if modo == 'duelo' then
    for j = 1, 2 do local x = j == 1 and 400 or 880; local c = D.COL[j]; D.tabla(x - 110, 12, 220, 56, MADERA); g.setColor(c); g.setLineWidth(4); g.rectangle('line', x - 108, 14, 216, 52, 13); D.cesta(x - 70, 38, 21); D.texto(J.puntos[j], x - 26, 41, 38)
      D.texto(tipo == 'red' and (j == yo() and 'Tú' or 'Rival') or tipo == 'maquina' and (j == 1 and 'Tú' or 'Máquina') or 'Jug. ' .. j, x + 98, 41, 20, 'right') end
    D.texto(reloj2(J.DUELO - J.t), 640, 41, 44, 'center', J.DUELO - J.t < 11 and { 1, .5, .4 } or BLANCO)
  else
    local tit = nivel .. '. ' .. J.nv.n; D.tabla(104, 12, D.ancho(tit, 28) + 44, 56, MADERA); D.tabla(596, 12, 424, 56, MADERA); D.texto(tit, 126, 41, 28); local a, b = J.limites(); local l = J.litros(); local e = l <= a and 3 or l <= b and 2 or 1
    D.gota(626, 39, 17); D.texto('Derramada: ' .. l .. ' L', 650, 41, 26); for i = 1, 3 do D.estrella(884 + i * 36, 39, 16, i <= e) end
  end
  solano(74)
end
local function nombreDe(j) return tipo == 'red' and (j == yo() and 'Tú' or 'Rival') or tipo == 'maquina' and (j == 1 and 'Tú' or 'Máquina') or 'Jug. ' .. j end
local function botonera()                 -- pausa y deprisa, arriba a la derecha
  if vert then if pausa then return end; local dos = modo ~= 'duelo' and tipo ~= 'red'
    boton(dos and 367 or 60, VH - 102, dos and 293 or 600, 88, 'Pausa', function() ponPausa(true) end, { t = 36 })
    if dos then boton(60, VH - 102, 293, 88, 'Deprisa', function() prisa = not prisa end, { t = 36, color = prisa and AZUL or nil }) end; return end
  D.tabla(1192, 12, 64, 56, MADERA); g.setColor(BLANCO); g.rectangle('fill', 1211, 26, 9, 30); g.rectangle('fill', 1228, 26, 9, 30)
  if not pausa then zona(1180, 0, 100, 80, function() ponPausa(true) end) end
  if modo ~= 'duelo' and tipo ~= 'red' then D.tabla(1112, 12, 64, 56, prisa and AZUL or MADERA); g.setColor(BLANCO); for i = 0, 1 do g.polygon('fill', 1127 + i * 17, 27, 1127 + i * 17, 55, 1144 + i * 17, 41) end
    if not pausa then zona(1100, 0, 80, 80, function() prisa = not prisa end) end end
end
-- En horizontal, cuando así cabe un tablero mayor: todo en una columna de 66 de ancho a la izquierda, debajo del botón de la casa
local function marcadorLado()
  local function icono(y, f, c, pinta) D.tabla(6, y, 54, 44, c or MADERA); g.setColor(BLANCO); pinta(y); if not pausa then zona(0, y - 4, 66, 52, f) end end
  icono(62, function() ponPausa(true) end, nil, function(y) g.rectangle('fill', 23, y + 11, 7, 22); g.rectangle('fill', 36, y + 11, 7, 22) end)
  if modo == 'duelo' then D.texto(reloj2(J.DUELO - J.t), 33, 130, 26, 'center', J.DUELO - J.t < 11 and { 1, .5, .4 } or BLANCO)
    for j = 1, 2 do local y = 150 + (j - 1) * 76; D.tabla(4, y, 58, 68, MADERA); g.setColor(D.COL[j]); g.setLineWidth(3); g.rectangle('line', 5, y + 1, 56, 66, 12); D.cesta(20, y + 24, 10); D.texto(J.puntos[j], 45, y + 25, 26, 'center'); D.texto(nombreDe(j), 33, y + 53, 13, 'center') end
  else
    if tipo ~= 'red' then icono(114, function() prisa = not prisa end, prisa and AZUL, function(y) for i = 0, 1 do g.polygon('fill', 19 + i * 14, y + 11, 19 + i * 14, y + 33, 33 + i * 14, y + 22) end end) end
    local a, b = J.limites(); local l = J.litros(); local e = l <= a and 3 or l <= b and 2 or 1
    D.tabla(4, 170, 58, 92, MADERA); D.gota(33, 188, 9); D.texto(l .. ' L', 33, 214, 19, 'center'); for i = 1, 3 do D.estrella(16 + (i - 1) * 17, 241, 8, i <= e) end
    D.texto('Nivel', 33, 278, 14, 'center'); D.texto(nivel, 33, 298, 26, 'center')
  end
  if J.sol > 0 then D.pon('sol', 33, 334, J.sol == 2 and 48 + 4 * math.sin(reloj * 6) or 38, reloj * .4); D.texto(J.sol == 1 and 'Llega' or '¡Solano!', 33, 362, 13, 'center', AMAR) end
end

-- Cada cuadro mira qué hueco queda y pone ahí el tablero lo más grande posible. L.donde: vert, arriba o lado.
local L = {}
function reparto()
  local w, h = g.getDimensions(); local ax, ay, aw, ah = 0, 0, w, h; if love.window.getSafeArea then ax, ay, aw, ah = love.window.getSafeArea() end
  local tope = min(aw, ah) * .27; local s = J.nv.txt; vert = h > w * 1.15
  if vert then local e = min(aw / 720, ah / 1180, .9); D.esc = e; local alto = ah / e; local y0 = J.nv.sol and 232 or 184; local n = s and math.ceil(D.ancho(s, 28) / 590) or 0
    local fin = alto - 118; if s then fin = fin - n * 45 - 32 end; L.donde, L.cons = 'vert', { y = fin + 10, n = n }
    D.mide(ax + 3, ay + y0 * e, aw - 6, (fin - y0) * e, tope); return end
  local e = min(aw / W, ah / H); local ya = ay + (J.nv.sol and 122 or 76) * e; local ta = 24 * e; local ha = ay + ah - ya - (s and ta * 1.7 or 4)
  local u = min(1.5, ah / 384); local xl = ax + 68 * u; local wl = ax + aw - xl - 4; local yl = ay + 4; local tl = 15.5 * u; local hl = ay + ah - yl - (s and tl * 1.7 or 2)
  if D.cabe(wl, hl, tope) > D.cabe(aw - 8, ha, tope) * 1.03 then L.donde, L.u, L.cons = 'lado', u, { t = tl, x = xl + wl / 2, w = wl, y = ay + ah - tl * .85 }; D.mide(xl, yl, wl, hl, tope)
  else L.donde, L.cons = 'arriba', { t = ta, x = ax + aw / 2, w = aw, y = ay + ah - ta * .85 }; D.mide(ax + 4, ya, aw - 8, ha, tope) end
end
local function consejo()
  local s, c = J.nv.txt, L.cons; if not s or J.fin then return end
  if vert then g.setColor(.12, .07, .03, .72); g.rectangle('fill', 30, c.y, 660, c.n * 45 + 14, 16); D.parrafo(s, 50, c.y + 5, 620, 28); return end
  local a = D.ancho(s, c.t); local e = min(1, (c.w - 30) / a); a = a * e + c.t * 1.6; g.setColor(.12, .07, .03, .72); g.rectangle('fill', c.x - a / 2, c.y - c.t * .75, a, c.t * 1.5, c.t * .5); D.texto(s, c.x, c.y, c.t * e, 'center')
end
local function finVertical()
  velo(.76); local y = VH / 2 - 330; local function titulo(s, c) D.texto(s, 360, y, min(84, 84 * 660 / D.ancho(s, 84)), 'center', c or AMAR) end
  if modo == 'duelo' then
    titulo(J.fin == 0 and 'Empate' or tipo == 'aqui' and 'Gana el jugador ' .. J.fin or J.fin == yo() and '¡Has ganado!' or tipo == 'maquina' and 'Gana la máquina' or 'Gana ' .. R.nombre())
    for j = 1, 2 do local x = j == 1 and 210 or 480; D.cesta(x - 40, y + 140, 36); D.texto(J.puntos[j], x + 18, y + 143, 80, 'left', D.COL[j]) end
  elseif J.fin == 'gana' then local e = J.estrellas(); local a, b = J.limites(); titulo('¡Todo regado!')
    for i = 1, 3 do local q = min(1, max(0, reloj * 3 - i * .6)); local x = 360 + (i - 2) * 150; D.estrella(x, y + 135, 62); if i <= e and q > 0 then D.estrella(x, y + 135, 62 * (q + .4 * math.sin(q * math.pi)), true) end end
    D.parrafo('Has derramado ' .. J.litros() .. ' litros' .. (e < 3 and '. Con ' .. (e == 2 and a or b) .. ' o menos, otra estrella.' or ''), 40, y + 226, 640, 31)
  else local q; for _, h in ipairs(J.huertos) do if h.estado == 'seco' then q = h end end; titulo('Se ha secado un huerto', { 1, .6, .45 })
    if q then D.parrafo((q.planta == 't' and 'Los ' or 'Las ') .. J.PLANTAS[q.planta].nombre .. ' se han quedado sin agua.', 40, y + 110, 640, 34) end end
  return y + 330
end
local function finPantalla()
  local vy = vert and finVertical()
  if not vert then
  velo(.72)
  if modo == 'duelo' then
    local s = J.fin == 0 and 'Empate' or tipo == 'aqui' and 'Gana el jugador ' .. J.fin or J.fin == yo() and '¡Has ganado!' or tipo == 'maquina' and 'Gana la máquina' or 'Gana ' .. R.nombre()
    D.texto(s, 640, 190, 72, 'center', AMAR); for j = 1, 2 do local x = j == 1 and 500 or 780; D.cesta(x - 40, 310, 30); D.texto(J.puntos[j], x + 10, 312, 64, 'left', D.COL[j]) end
  elseif J.fin == 'gana' then local e = J.estrellas(); local a, b = J.limites()
    D.texto('¡Todo regado!', 640, 170, 72, 'center', AMAR); for i = 1, 3 do local q = min(1, max(0, reloj * 3 - i * .6)); D.estrella(640 + (i - 2) * 120, 272, 50); if i <= e and q > 0 then D.estrella(640 + (i - 2) * 120, 272, 50 * (q + .4 * math.sin(q * math.pi)), true) end end
    D.texto('Has derramado ' .. J.litros() .. ' litros' .. (e < 3 and '. Con ' .. (e == 2 and a or b) .. ' o menos, otra estrella.' or ''), 640, 364, 26, 'center')
  else local q; for _, h in ipairs(J.huertos) do if h.estado == 'seco' then q = h end end
    D.texto('Se ha secado un huerto', 640, 190, 64, 'center', { 1, .6, .45 }); D.texto(q and (q.planta == 't' and 'Los ' or 'Las ') .. J.PLANTAS[q.planta].nombre .. ' se han quedado sin agua.' or '', 640, 270, 28, 'center') end
  end
  local l = {}
  if modo ~= 'duelo' and J.fin == 'gana' and N[modo][nivel + 1] then l[#l + 1] = { 'Siguiente nivel', function() lanza(modo, nivel + 1, tipo) end } end
  l[#l + 1] = { modo == 'duelo' and 'Revancha' or 'Repetir', function() lanza(modo, nivel, tipo) end }; l[#l + 1] = { modo == 'duelo' and 'Cambiar tablero' or 'Niveles', deja }
  if reloj > .4 then for i, b in ipairs(l) do if vert then boton(60, vy + (i - 1) * 114, 600, 100, b[1], b[2], { t = 38 }) else boton(440, 400 + (i - 1) * 84, 400, 70, b[1], b[2]) end end end
end

local function medidas(v)               -- true: el de los menús de pie; 'puntos': la pantalla tal cual; 'lado' y 'arriba': los marcadores en horizontal; nada: 1280x720
  local w, h = g.getDimensions(); pw, ph = w, h; local ax, ay, aw, ah = 0, 0, w, h; if love.window.getSafeArea then ax, ay, aw, ah = love.window.getSafeArea() end
  vert = h > w * 1.15
  if v == 'puntos' then ox, oy, esc, D.esc = 0, 0, 1, 1; return elseif v == 'lado' then ox, oy, esc, D.esc = ax, ay, L.u, L.u; return end
  if v and vert then esc = min(aw / 720, ah / 1180, .9); VH = ah / esc; ox, oy, D.esc = ax + (aw - 720 * esc) / 2, ay, esc; return end
  esc = min(aw / W, ah / H); ox, oy = ax + (aw - W * esc) / 2, ay + (ah - H * esc) / 2; D.esc = esc; if v == 'arriba' then oy = ay end
end
local function cursores() if not teclas or pausa or J.fin then return end
  if tipo == 'aqui' then return { { x = cur[1].x, y = cur[1].y, c = D.COL[1] }, { x = cur[2].x, y = cur[2].y, c = D.COL[2] } } end
  local q = cur[yo()]; return { { x = q.x, y = q.y, c = modo == 'solo' and AMAR or D.COL[yo()] } } end
local function lienzo(v) medidas(v); g.pop(); g.push(); g.translate(ox, oy); g.scale(esc) end
function love.draw()
  zonas = {}; g.clear(.2, .22, .1); local partida = st == 'juego' or st == 'fin'; if partida then reparto() end; g.push(); lienzo(partida and 'puntos' or true); D.fondo(partida and 'campo' or 'portada', -ox / esc, -oy / esc, pw / esc, ph / esc)
  if not partida and st ~= 'menu' then velo(.6) end
  if st == 'menu' then menu() elseif st == 'niveles' then niveles() elseif st == 'duelo' then pantallaDuelo() elseif st == 'ayuda' then ayuda()
  else D.tablero(cursores())
    if L.donde == 'vert' then lienzo(true); if st == 'juego' then if modo == 'duelo' then g.push(); g.translate(-280, 96); marcador(); g.pop() else marcadorVertical() end; botonera() end
    elseif L.donde == 'lado' then lienzo('lado'); marcadorLado() else lienzo('arriba'); marcador(); if st == 'juego' then botonera() end end
    if st == 'juego' then if not vert then lienzo('puntos') end; consejo() end
    if J.previo > 0 and st == 'juego' then lienzo('puntos'); local x, y = D.x0 + D.W * D.s / 2, D.y0 + D.H * D.s / 2; local a = min(D.W * D.s, pw) * .9; local t = min(24, a / 14); g.setColor(.12, .07, .03, .78); g.rectangle('fill', x - a / 2, y - t * 5, a, t * 9.4, 16)
      D.texto(math.ceil(J.previo), x, y - t * 1.9, t * 5, 'center'); D.parrafo('El centro es de los dos: gíralo para llevarte el agua', x - a * .45, y + t * .9, a * .9, t) end
    lienzo()
    if vert and (st == 'fin' or pausa) then lienzo(true) end
    if st == 'fin' then zonas = {}; finPantalla()
    elseif pausa and vert then zonas = {}; velo(.86); local y = VH / 2 - 120; D.texto('Pausa', 360, y - 130, 96, 'center'); D.texto(J.nv.n, 360, y - 52, 38, 'center', GRIS)
      boton(60, y, 600, 104, 'Seguir', function() ponPausa(false) end, { t = 38 }); boton(60, y + 120, 600, 104, 'Empezar de nuevo', function() lanza(modo, nivel, tipo) end, { t = 38 }); boton(60, y + 240, 600, 104, 'Dejar la partida', deja, { t = 38 })
    elseif pausa then zonas = {}; velo(.86); D.texto('Pausa', 640, 150, 72, 'center'); D.texto(J.nv.n, 640, 216, 30, 'center', GRIS)
      boton(440, 270, 400, 74, 'Seguir', function() ponPausa(false) end); boton(440, 360, 400, 74, 'Empezar de nuevo', function() lanza(modo, nivel, tipo) end); boton(440, 450, 400, 74, 'Dejar la partida', deja) end
  end
  if aviso and vert then lienzo(true); local a = min(1, aviso.t * 3); local n = math.ceil(D.ancho(aviso.s, 30) / 560); local y = st == 'menu' and 330 or partida and 200 or VH - 150 - n * 48
    g.setColor(.1, .1, .12, .95 * a); g.rectangle('fill', 40, y, 640, n * 48 + 28, 20); D.parrafo(aviso.s, 60, y + 14, 600, 30, AMAR, a)
  elseif aviso then local t = min(24, 24 * 1140 / D.ancho(aviso.s, 24)); local w = D.ancho(aviso.s, t) + 60; g.setColor(.1, .1, .12, .95 * min(1, aviso.t * 3)); g.rectangle('fill', 640 - w / 2, 640, w, 48, 16); D.texto(aviso.s, 640, 664, t, 'center', AMAR, min(1, aviso.t * 3)) end
  if sel > #zonas then sel = max(1, #zonas) end
  g.pop()
end

---------------------------------------------------------------- bucle
function love.load()
  love.keyboard.setKeyRepeat(true); D.carga(); S.carga(); lee(); medidas()
  local so = love.system.getOS(); teclas = not (so == 'iOS' or so == 'Android')
  if love.filesystem.getInfo('dev.lua') then require 'dev' { J = J, D = D, R = R, N = N, S = S, st = function() return st end, va = va, tipo = function(t) if t then tipo = t end; return tipo end, modo = function(m) if m then modo = m end; return modo end,
    lanza = lanza, pausa = function() return pausa end, prog = prog, aviso = function() return aviso and aviso.s end, cur = cur, invitada = invitada, teclas = function(v) if v ~= nil then teclas = v end; return teclas end,
    aPantalla = function(x, y) return x, y end } end
end
local function avisos() for _, a in ipairs(J.avisos) do D.aviso(a); if a.t ~= 'fin' then S.suena(a.t) end end; J.avisos = {} end
local palancas
function love.update(dt)
  dt = min(dt, .1); reloj = reloj + dt; if aviso then aviso.t = aviso.t - dt; if aviso.t <= 0 then aviso = nil end end
  R.mueve(); palancas(dt)
  local corre = 0
  if st == 'juego' and not pausa then
    if invitada() then avisos()
    else acum = min(acum + dt * (prisa and 3 or 1), .35)
      while acum >= 1 / 60 do acum = acum - 1 / 60
        if tipo == 'maquina' and J.previo <= 0 then eIA = eIA - 1 / 60; if eIA <= 0 then eIA = HAB[habil][2]; local c = IA.jugada(2); if c then J.toca(2, c) end end end
        J.paso(1 / 60) end
      if tipo == 'red' then R.apunta(J.avisos) end; avisos() end
    if J.abierta then for _, k in pairs(J.fl) do corre = corre + k end; corre = min(1, corre / (J.nv.q * 8)) end
    if J.fin then tfin = tfin + dt; if tfin > 1.1 then termina() end end
  end
  if tipo == 'red' and R.activa and R.anfitrion() and (st == 'juego' or st == 'fin') then R.manda(dt) end
  if J.cas and (st == 'juego' or st == 'fin') then D.mueve(dt) end
  S.corre(corre, dt)
end

---------------------------------------------------------------- entradas
local function enJuego() return st == 'juego' and not pausa and not J.fin end
local function gira(j, c, s)
  if not c or not J.cas[c] or J.previo > 0 then return end; local k = J.cas[c]
  if not J.abre[k.tipo] and k.tipo ~= 'fuente' then return end
  if not J.puede(j, c) then D.aviso{ t = 'ajena', c = c }; S.suena('fijo'); return end
  if invitada() then R.envia{ t = 'tap', p = R.partida, c = c, s = s }; if not k.fijo and k.cerrojo == 0 then D.aviso{ t = 'gira', c = c, a = 2 } end else J.toca(j, c, s) end
end
local function mueveCur(j, dx, dy) dx, dy = D.mando(dx, dy); local q = cur[j]; local x, y = q.x + dx, q.y + dy; local a, b = 1, J.W
  if modo ~= 'solo' and not J.libre then if j == 1 then b = floor(J.cx) else a = math.ceil(J.cx) end end
  q.x, q.y = max(a, min(b, x)), max(1, min(J.H, y)) end
local function mueveSel(dx, dy)
  local z = zonas[sel]; if not z then sel = 1; return end; local cx, cy = z[1] + z[3] / 2, z[2] + z[4] / 2; local m, mejor
  for i, q in ipairs(zonas) do if i ~= sel then local x, y = q[1] + q[3] / 2 - cx, q[2] + q[4] / 2 - cy; local a = x * dx + y * dy; local l = abs(x * dy) + abs(y * dx)
    if a > 5 and (dx == 0 or l < z[4] / 2 + q[4] / 2) then local d = a + l * 2; if not m or d < m then m, mejor = d, i end end end end
  if mejor then sel = mejor; S.suena('gira') end
end
local function acepta() local z = zonas[sel]; if z then S.suena('compuerta'); z[5]() end end
local function atras() if st == 'juego' then ponPausa(not pausa) elseif st == 'fin' then deja() elseif st ~= 'menu' then va('menu') end end
local function jugador(cual) if tipo == 'aqui' then return cual end; return yo() end
local DIR = { left = { -1, 0, 2 }, right = { 1, 0, 2 }, up = { 0, -1, 2 }, down = { 0, 1, 2 }, a = { -1, 0, 1 }, d = { 1, 0, 1 }, w = { 0, -1, 1 }, s = { 0, 1, 1 } }
function love.keypressed(k, _, rep)
  local antes = teclas; teclas = true
  if k == 'escape' or k == 'p' then if not rep then atras() end; return end
  local d = DIR[k]
  if enJuego() then
    if d then mueveCur(jugador(d[3]), d[1], d[2])
    elseif rep then return
    elseif k == 'space' or k == 'z' then local j = jugador(1); gira(j, (cur[j].y - 1) * J.W + cur[j].x)
    elseif k == 'return' or k == 'kpenter' then local j = jugador(2); gira(j, (cur[j].y - 1) * J.W + cur[j].x)
    elseif k == 'x' then local j = jugador(1); gira(j, (cur[j].y - 1) * J.W + cur[j].x, -1)
    elseif k == 'f' and modo ~= 'duelo' and tipo ~= 'red' then prisa = not prisa end
  elseif d then if antes then mueveSel(d[1], d[2]) end elseif not rep and (k == 'space' or k == 'z' or k == 'return' or k == 'kpenter') then acepta() end
end
local function mandos() local l = {}; for _, j in ipairs(love.joystick and love.joystick.getJoysticks() or {}) do if j:isGamepad() then l[#l + 1] = j end end; return l end
local function deMando(j) if tipo ~= 'aqui' then return yo() end; local l = mandos(); return (#l == 1 or l[1] ~= j) and 2 or 1 end
function love.gamepadpressed(m, b)
  if b == 'dpup' or b == 'dpdown' or b == 'dpleft' or b == 'dpright' then return end        -- la cruceta se lee en palancas()
  teclas = true
  if b == 'start' then if st == 'juego' then ponPausa(not pausa) else acepta() end
  elseif enJuego() then local j = deMando(m); local c = (cur[j].y - 1) * J.W + cur[j].x
    if b == 'a' then gira(j, c) elseif b == 'x' or b == 'b' then gira(j, c, -1) elseif (b == 'rightshoulder' or b == 'y') and modo ~= 'duelo' and tipo ~= 'red' then prisa = not prisa end
  elseif b == 'a' then acepta() elseif b == 'b' then atras() end
end
local rep = {}
function palancas(dt)
  for _, m in ipairs(mandos()) do local x, y = m:getGamepadAxis('leftx'), m:getGamepadAxis('lefty'); local dx, dy = 0, 0
    if m:isGamepadDown('dpleft') then dx = -1 elseif m:isGamepadDown('dpright') then dx = 1 elseif m:isGamepadDown('dpup') then dy = -1 elseif m:isGamepadDown('dpdown') then dy = 1
    elseif max(abs(x), abs(y)) > .55 then if abs(x) > abs(y) then dx = x > 0 and 1 or -1 else dy = y > 0 and 1 or -1 end end
    local r = rep[m] or { t = 0, k = 0 }; rep[m] = r; local k = dx + dy * 3
    if k == 0 then r.k = 0 else r.t = r.t - dt; if k ~= r.k or r.t <= 0 then r.t = k ~= r.k and .32 or .12; r.k = k; teclas = true; if enJuego() then mueveCur(deMando(m), dx, dy) else mueveSel(dx, dy) end end end end
end
local function toca(px, py)
  for i = #zonas, 1, -1 do local z = zonas[i]; if px >= z[1] and px <= z[1] + z[3] and py >= z[2] and py <= z[2] + z[4] then if not enJuego() then S.suena('compuerta') end; z[5](); return end end
  if enJuego() then local c = D.casilla(px, py); if c then local j = yo(); if tipo == 'aqui' and modo ~= 'solo' then j = J.xy(c) > J.cx and 2 or 1 end; gira(j, c) end end
end
function love.touchpressed(_, x, y) teclas = false; toca(x, y) end
function love.mousepressed(x, y, b, dedo) if not dedo and b == 1 then teclas = false; toca(x, y) end end
function love.focus(f) if not f then ponPausa(true) end end
function love.visible(v) if not v then ponPausa(true) end end
