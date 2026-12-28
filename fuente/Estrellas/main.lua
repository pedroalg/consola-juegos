-- Estrellas: recoge estrellas, llévalas en cola a tu nido y róbaselas a los demás. Pantallas, controles, sonido y guardado.
-- La partida está en juego.lua (reglas) e ia.lua (rivales); el dibujo, en dibujo.lua; el juego entre dos consolas, en red.lua.
local N = require 'niveles'
local J = require 'juego'
local D = require 'dibujo'
local R = require 'red'
local g = love.graphics
local min, max, floor, sqrt, abs, sin = math.min, math.max, math.floor, math.sqrt, math.abs, math.sin

local W, H = 1280, 720
local esc, ox, oy = 1, 0, 0
local st, sel, reloj = 'portada', 1, 0           -- pantalla, fila elegida y tiempo en ella
local modo = 1                                   -- 1 solo, 2 dos en este aparato, 3 dos consolas
local prog = { solo = {}, duo = {} }
local op = { musica = 1, sonido = 1, per1 = 1, per2 = 2, visto = 0 }
local libre = { arena = 1, rivales = 2, parejas = false, nivel = 2, sombra = true, t = 90 }
local actual                                     -- partida en marcha: { cfg, noche, duo }
local pausa, final, aviso, noche, espera = false, nil, nil, 1, false
local acum, zonas = 0, {}
local AMAR, GRIS = { 1, .85, .35 }, { .72, .76, .95 }

local function va(a) st, sel, reloj = a, 1, 0 end
local function di(s) aviso = { s = s, t = 4 } end
local function duo() return modo > 1 end
local function invitada() return modo == 3 and R.listo() and not R.anfitrion() end

---------------------------------------------------------------- guardado
local function guarda()
  local l = {}
  for _, k in ipairs{ 'solo', 'duo' } do for i, v in pairs(prog[k]) do l[#l + 1] = k .. ' ' .. i .. ' ' .. v end end
  for k, v in pairs(op) do l[#l + 1] = 'op ' .. k .. ' ' .. v end
  love.filesystem.write('progreso.txt', table.concat(l, '\n'))
end
local function lee()
  for a, b, c in (love.filesystem.read('progreso.txt') or ''):gmatch('(%S+) (%S+) (%d+)') do c = tonumber(c)
    if prog[a] and N.noches[tonumber(b)] then prog[a][tonumber(b)] = min(3, c) elseif a == 'op' and op[b] then op[b] = c end end
  op.per1, op.per2 = max(1, min(4, op.per1)), max(1, min(4, op.per2)); if op.per1 == op.per2 then op.per2 = op.per1 % 4 + 1 end
end
local function abierta(k) return k == 1 or prog.solo[k - 1] ~= nil or prog.duo[k - 1] ~= nil end
local function mias() return duo() and prog.duo or prog.solo end

---------------------------------------------------------------- sonido
local son, mus, cola = {}, {}, {}
local function suena(n, tono, vol, tarde)
  if tarde then cola[#cola + 1] = { n, tono, vol, tarde }; return end
  if op.sonido == 0 or not son[n] then return end
  local s = son[n]; s.i = s.i % #s + 1; local f = s[s.i]; f:stop(); f:setPitch(tono or 1); f:setVolume(vol or 1); f:play()
end
local function musica()
  local n = (st == 'juego') and 'mus_juego' or 'mus_menu'
  for k, m in pairs(mus) do
    if k == n and op.musica > 0 then m:setVolume((pausa and .15 or k == 'mus_juego' and .5 or .55)); m:setPitch(k == 'mus_juego' and J.lluvia and st == 'juego' and not J.fin and 1.08 or 1); if not m:isPlaying() then m:play() end
    elseif m:isPlaying() then m:stop() end end
end
local NOTAS = { 1, 1.122, 1.26, 1.498, 1.682, 2, 2.245, 2.52, 2.997, 3.364, 4, 4 }   -- la cola suena cada vez más aguda
local function sonidos(a, mio)
  local t = a.t; local yo = mio(a.a); local lejos = yo and 1 or .4
  if t == 'coge' then suena('coge', NOTAS[max(1, min(12, a.b))] * .8, yo and .8 or .2)
  elseif t == 'guarda' then local i, n = floor(a.a / 100), a.a % 100; local v = mio(i) and .8 or .25; for k = 1, min(n, 12) do suena('coge', NOTAS[k], v, k * .055) end; if mio(i) and n >= 4 then suena('poder', 1.1, .7, n * .055) end
  elseif t == 'impulso' then suena('impulso', .95 + love.math.random() * .1, yo and .7 or .25)
  elseif t == 'golpe' then suena('golpe', 1, yo and 1 or .6) elseif t == 'choque' or t == 'escudo' then suena('golpe', 1.4, .6)
  elseif t == 'roba' then suena('roba', 1, yo and 1 or .5) elseif t == 'poder' then suena('poder', 1, mio(a.b) and .9 or .4)
  elseif t == 'rayo' then suena('geiser', 1.6, .7) elseif t == 'portal' then suena('portal', 1, .5) elseif t == 'geiser' then suena('geiser', 1, .8)
  elseif t == 'viento' then suena('viento', 1, .9) elseif t == 'sombraSale' or t == 'traga' then suena('traga', t == 'traga' and 1 or .75, .9)
  elseif t == 'bocado' then suena('traga', 1.7, .25) elseif t == 'sombraGolpe' then suena('golpe', .75, 1); suena('roba', .8, .7)
  elseif t == 'cuenta' then suena('coge', .75, .6) elseif t == 'ya' then suena('coge', 1.5, .9) elseif t == 'lluvia' or t == 'oro' then suena('poder', .85, 1)
  elseif t == 'fin' then suena('coge', .6, 1); suena('coge', .6, 1, .15) end
end

---------------------------------------------------------------- empezar y acabar partidas
local function mio(i) local p = J.jug and J.jug[i]; if not p then return false end; if invitada() then return i == 2 end; return p.tipo == 'local' end
local function otros(a, b) local l = {}; for i = 1, 4 do if i ~= a and i ~= b then l[#l + 1] = i end end; return l end

local function arranca(cfg, nn)
  local per2 = modo == 3 and (R.otra and R.otra.per or op.per2) or op.per2
  if per2 == cfg.jugadores[1].per then per2 = per2 % 4 + 1 end
  actual = { cfg = cfg, noche = nn, duo = duo() }
  J.nueva(cfg); D.limpia(); D.solta(J.arena.id); acum, pausa, final, espera = 0, false, nil, false; va('juego')
end
-- lados: con 'parejas', 1 y 2 contra 3 y 4; si no, cada uno por su cuenta.
local function monta(arena, rivales, hab, t, sombra, parejas, nn)
  local a, b = op.per1, duo() and (modo == 3 and R.otra and R.otra.per or op.per2) or nil
  if b == a then b = a % 4 + 1 end
  local l = otros(a, b); local js = { { per = a, tipo = 'local', lado = 1 } }
  if duo() then js[2] = { per = b, tipo = modo == 3 and 'remoto' or 'local', lado = parejas and 1 or 2 } end
  for _ = 1, rivales do local i = #js + 1; if i > 4 then break end; js[i] = { per = table.remove(l, 1), tipo = 'bot', lado = parejas and (i <= 2 and 1 or 2) or i, hab = parejas and i == 2 and max(.5, hab) or hab } end
  local cfg = { arena = arena, t = t, sombra = sombra or false, jugadores = js }
  if modo == 3 then
    if not R.listo() then di('La otra consola no está conectada.'); return end
    if not (R.otra and R.otra.en) then di('Esperando a que ' .. R.nombre() .. ' vuelva a la portada.'); return end
    local p = love.math.random(1, 1e6); R.empieza(p); R.envia{ t = 'empieza', p = p, n = nn or 0, cfg = cfg }
  end
  arranca(cfg, nn)
end
local function empiezaNoche(k)
  local n = N.noches[k]; if not n or not abierta(k) then suena('golpe', 1.5, .3); return end
  noche = k; monta(n.arena, duo() and 2 or n.rivales, duo() and min(.85, n.hab + .08) or n.hab, n.t, n.sombra, duo(), k)
end
local HABS = { .1, .35, .6, .85 }
local function empiezaLibre() local l = libre; monta(l.arena, l.parejas and (duo() and 2 or 3) or min(l.rivales, duo() and 2 or 3), HABS[l.nivel], l.t, l.sombra, l.parejas) end

local function termina()
  local l = J.lados(); local yo = mio(1) and 1 or 2; local p = J.jug[yo]
  local gana = J.fin == p.lado; local v, o = 0, 0
  for _, q in ipairs(l) do if q.lado == p.lado then v = q.puntos else o = max(o, q.puntos) end end
  final = { lados = l, gana = gana, dif = v - o, est = 0, nueva = false, duelo = duo() and J.jug[2].lado ~= J.jug[1].lado }
  if actual.noche then
    if gana then final.est = 1 + (v - o >= N.VENTAJA[1] and 1 or 0) + (v - o >= N.VENTAJA[2] and 1 or 0) end
    local t = actual.duo and prog.duo or prog.solo
    if final.est > (t[actual.noche] or 0) then final.nueva = true; t[actual.noche] = final.est; guarda() end
  end
  if gana or final.duelo then suena('victoria', 1, .9) else suena('roba', .6, .7) end
  va('fin')
end
local function alMenu() if modo == 3 and st ~= 'portada' then R.envia{ t = 'sale' } end; final, pausa, actual = nil, false, nil; D.solta('portada'); va('portada') end
local function ponPausa(v, callada)
  if st ~= 'juego' or pausa == v then return end; pausa, sel, reloj = v, 1, 0; if modo == 3 and not callada then R.envia{ t = 'pausa', v = v } end
end

---------------------------------------------------------------- red
local function presenta() R.envia{ t = 'quien', per = modo == 3 and not R.anfitrion() and op.per2r or op.per1, en = modo == 3 and st ~= 'juego' } end
R.al('junta', function() if st == 'portada' then modo = 3; di('Conectado con ' .. R.nombre()) end; op.per2r = op.per1; presenta() end)
R.al('corta', function()
  if modo ~= 3 then return end
  if st == 'juego' and J.jug[2].tipo == 'remoto' then J.jug[2].tipo = 'bot'; J.jug[2].hab = .5; modo = 1; pausa = false; di('Se ha cortado la conexión. La máquina juega por tu pareja.')
  else modo = 1; final, pausa, actual = nil, false, nil; D.solta('portada'); va('portada'); di('Se ha cortado la conexión.') end
end)
R.al('quien', function(m) local antes = R.otra; R.otra = { per = R.num(m.per, 1, 4) and floor(R.num(m.per, 1, 4)) or 2, en = m.en == true }; if not antes then presenta() end end)
R.al('empieza', function(m)
  local c = m.cfg; if R.anfitrion() or type(c) ~= 'table' or not N.arenas[c.arena] or not R.num(c.t, 10, 300) or type(c.jugadores) ~= 'table' or #c.jugadores < 2 or #c.jugadores > 4 then return end
  for _, j in ipairs(c.jugadores) do if type(j) ~= 'table' or not D.COL[j.per] or not R.num(j.lado, 1, 4) then return end; j.tipo = 'bot' end
  if modo ~= 3 then if st == 'juego' then return end; modo = 3 end
  c.sombra = c.sombra == true; R.empieza(m.p); arranca(c, N.noches[m.n] and m.n or nil)
end)
R.al('pausa', function(m) ponPausa(m.v == true, true) end)
R.al('sale', function() if modo == 3 and st ~= 'portada' then final, pausa, actual = nil, false, nil; D.solta('portada'); va('portada'); di(R.nombre() .. ' ha dejado la partida.') end end)

---------------------------------------------------------------- pantalla y dedos
local tactil = false
local dedos, pads = {}, {}
local pulso = { 0, 0 }
local function movil() local s = love.system.getOS(); return s == 'iOS' or s == 'Android' end
local function mandos() local l = {}; for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() then l[#l + 1] = j end end; return l end
local U, sx, sy, sw, sh = 4, 0, 0, W, H
local vert, VH, antesW, antesH = false, 1280, 0, 0  -- de pie, los menús usan un lienzo propio de 720 x VH dentro del área segura
local function lienzo(v)                         -- v: el de los menús de pie; si no, el del juego, 1280x720
  local w, h = g.getDimensions()
  if v then local ax, ay, aw, ah = love.window.getSafeArea(); esc = min(aw / 720, ah / 1180, .9); VH = ah / esc; ox, oy = ax + (aw - 720 * esc) / 2, ay
  else esc = min(w / W, h / H); ox, oy = (w - W * esc) / 2, (h - H * esc) / 2 end
  D.esc, D.mx, D.my = esc, ox, oy
end
local function pinta(v) lienzo(v); g.pop(); g.push(); g.translate(ox, oy); g.scale(esc) end
local function medidas()
  local w, h = g.getDimensions(); if w ~= antesW or h ~= antesH then antesW, antesH = w, h; D.olvidaLetras() end
  vert = h > w * 1.15; D.vert = vert; lienzo(false)
  U = min(min(w, h) / 100, 4.2); sx, sy, sw, sh = love.window.getSafeArea()
  local partido = modo == 2 and #mandos() == 0
  for i = 1, partido and 2 or 1 do
    local p = pads[i] or { x = 0, y = 0 }; pads[i] = p
    p.x0, p.x1 = partido and (i == 1 and 0 or w / 2) or 0, partido and (i == 1 and w / 2 or w) or w
    local a, b = max(p.x0, sx), min(p.x1, sx + sw); p.medio = a + (b - a) * (partido and .55 or .5)
    p.sx, p.sy, p.sr = a + 19 * U, sy + sh - 19 * U, 13 * U; p.bx, p.by, p.br = b - 15 * U, sy + sh - 16 * U, 9.5 * U
  end
  if not partido then pads[2] = nil end
end
local function sueltaDedos() dedos = {}; for _, p in ipairs(pads) do p.id, p.x, p.y = nil, 0, 0 end end

local function control(i)                        -- mando del jugador i de este aparato (1, o 1 y 2)
  local x, y = 0, 0; local k = love.keyboard.isDown; local l = mandos()
  local function teclas(a, b, c, d) if k(a) then x = x - 1 end; if k(b) then x = x + 1 end; if k(c) then y = y - 1 end; if k(d) then y = y + 1 end end
  local function palanca(j) local a, b = j:getGamepadAxis('leftx'), j:getGamepadAxis('lefty'); if a * a + b * b > .05 then x, y = x + a, y + b end
    if j:isGamepadDown('dpleft') then x = x - 1 end; if j:isGamepadDown('dpright') then x = x + 1 end; if j:isGamepadDown('dpup') then y = y - 1 end; if j:isGamepadDown('dpdown') then y = y + 1 end end
  if modo ~= 2 then teclas('left', 'right', 'up', 'down'); teclas('a', 'd', 'w', 's'); for _, j in ipairs(l) do palanca(j) end
  else
    if i == 1 then teclas('a', 'd', 'w', 's') end
    if i == (#l == 0 and 2 or 1) then teclas('left', 'right', 'up', 'down') end
    if #l == 1 then if i == 2 then palanca(l[1]) end elseif l[i] then palanca(l[i]) end
  end
  local p = pads[i]; if p then x, y = x + p.x, y + p.y end
  local d = sqrt(x * x + y * y); if d > 1 then x, y = x / d, y / d end
  return { x = x, y = y, imp = pulso[i] > 0 }
end
local function impulso(i) pulso[i] = .15 end

---------------------------------------------------------------- menús: listas de filas { txt, val, izq, der, ok }
local function gira(t, k, n, d, desde) t[k] = (t[k] - (desde or 1) + d) % n + (desde or 1) end
local MODOS = { '1 jugador', '2 en este aparato', '2 consolas' }
local function filas()
  if pausa and st == 'juego' then
    return { { 'Seguir', ok = function() ponPausa(false) end }, { 'Música', op.musica > 0 and 'Sí' or 'No', gira = function() op.musica = 1 - min(1, op.musica); guarda() end },
      { 'Sonidos', op.sonido > 0 and 'Sí' or 'No', gira = function() op.sonido = 1 - min(1, op.sonido); guarda() end }, { 'Dejar la partida', ok = alMenu } }
  elseif st == 'portada' then
    local f = {}
    if invitada() then f[1] = { 'Elige partida ' .. R.nombre(), ok = function() di('La otra consola elige la partida. Tú puedes cambiar de personaje.') end }
    else f[1] = { duo() and 'Aventura en equipo' or 'Aventura', ok = function() va('mapa') end }; f[2] = { duo() and 'Duelo y partida rápida' or 'Partida rápida', ok = function() va('libre'); if duo() then libre.rivales = min(2, libre.rivales) end end } end
    f[#f + 1] = { 'Jugadores', MODOS[modo], gira = function(d) modo = (modo - 1 + d) % 3 + 1; if modo == 3 and not R.listo() then
        di(R.hay and 'Conecta la otra consola desde los cartuchos (botón de las dos personas) y abre Estrellas en las dos.' or 'Esta versión de la Consola no puede conectarse con otra.') end; presenta() end }
    f[#f + 1] = { duo() and modo == 2 and 'Jugador 1' or 'Personaje', D.NOMBRES[op.per1], cara = op.per1, gira = function(d) gira(op, 'per1', 4, d); if op.per1 == op.per2 then gira(op, 'per2', 4, d) end; op.per2r = op.per1; guarda(); presenta() end }
    if modo == 2 then f[#f + 1] = { 'Jugador 2', D.NOMBRES[op.per2], cara = op.per2, gira = function(d) gira(op, 'per2', 4, d); if op.per1 == op.per2 then gira(op, 'per2', 4, d) end; guarda() end } end
    f[#f + 1] = { 'Cómo se juega', ok = function() va('ayuda') end }
    f[#f + 1] = { 'Sonido', op.musica > 0 and op.sonido > 0 and 'Todo' or op.sonido > 0 and 'Sin música' or 'Nada', gira = function(d)
      local k = op.musica > 0 and op.sonido > 0 and 0 or op.sonido > 0 and 1 or 2; k = (k + d) % 3; op.musica, op.sonido = k == 0 and 1 or 0, k < 2 and 1 or 0; guarda() end }
    return f
  elseif st == 'libre' then
    local l = libre; local tope = duo() and 2 or 3
    return { { 'Escenario', N.arenas[l.arena].nombre, gira = function(d) gira(l, 'arena', 5, d) end },
      { 'Reparto', l.parejas and (duo() and 'Juntos contra dos' or 'Por parejas') or 'Todos contra todos', gira = function() l.parejas = not l.parejas end },
      { 'Rivales', l.parejas and (duo() and '2' or '2, y tu pareja') or tostring(min(l.rivales, tope)) .. (duo() and l.rivales == 0 and ' (duelo)' or ''), gira = function(d) if not l.parejas then gira(l, 'rivales', duo() and 3 or 3, d, duo() and 0 or 1) end end },
      { 'Nivel', ({ 'Fácil', 'Normal', 'Difícil', 'Maestro' })[l.nivel], gira = function(d) gira(l, 'nivel', 4, d) end },
      { 'La Sombra', l.sombra and 'Sí' or 'No', gira = function() l.sombra = not l.sombra end },
      { 'Duración', l.t .. ' segundos', gira = function(d) l.t = (l.t - 60 + 30 * d) % 90 + 60 end },
      { '¡A jugar!', ok = empiezaLibre }, { 'Volver', ok = function() va('portada') end } }
  elseif st == 'fin' then
    if invitada() then return { { 'Salir', ok = alMenu } } end
    local f = {}
    if actual.noche and final.gana and N.noches[actual.noche + 1] then f[1] = { 'Siguiente noche', ok = function() empiezaNoche(actual.noche + 1) end } end
    f[#f + 1] = { actual.noche and not final.gana and 'Otra vez' or 'Repetir', ok = function() if actual.noche then empiezaNoche(actual.noche) else empiezaLibre() end end }
    f[#f + 1] = { actual.noche and 'Mapa' or 'Portada', ok = function() if actual.noche then R.envia{ t = 'sale' }; final, actual = nil, nil; D.solta('portada'); va('mapa') else alMenu() end end }
    return f
  end
  return {}
end
local function usa(f, d)                         -- d: -1 izquierda, 1 derecha, 0 aceptar
  if not f then return end
  if d == 0 then if f.ok then suena('coge', 1.2, .5); f.ok() elseif f.gira then suena('coge', 1, .4); f.gira(1) end
  elseif f.gira then suena('coge', 1, .4); f.gira(d) end
end
local function atras()
  if st == 'juego' then ponPausa(not pausa) elseif st == 'mapa' or st == 'libre' or st == 'ayuda' then suena('coge', .8, .4); va('portada') elseif st == 'fin' and reloj > .5 then alMenu() end
end
local function mueveSel(dx, dy)
  if st == 'mapa' then
    if vert then dx, dy = dy, dx end
    local c, f = floor((noche - 1) / 3), (noche - 1) % 3; c, f = (c + dx) % 5, (f + dy) % 3; noche = c * 3 + f + 1; suena('coge', .9, .25); return end
  local l = filas(); if #l == 0 then return end
  if dy ~= 0 then sel = (sel - 1 + dy) % #l + 1; suena('coge', .9, .25) elseif dx ~= 0 then usa(l[sel], dx) end
end
local function acepta()
  if st == 'mapa' then empiezaNoche(noche) elseif st == 'ayuda' then atras() elseif st == 'juego' and not pausa then return elseif st == 'fin' and reloj < .5 then return else usa(filas()[sel], 0) end
end

local function zona(x, y, w, h, f) zonas[#zonas + 1] = { ox + x * esc, oy + y * esc, w * esc, h * esc, f } end   -- en puntos de pantalla
local function velo(a) local w, h = g.getDimensions(); g.setColor(.03, .02, .12, a); g.rectangle('fill', -ox / esc, -oy / esc, w / esc, h / esc) end
local function caja(x, y, w, h, r, a) g.setColor(.07, .06, .23, a or .8); g.rectangle('fill', x, y, w, h, r or 18) end
local function lista(x, y, w, alto, l)
  sel = min(sel, max(1, #l))
  for i, f in ipairs(l) do
    local yy = y + (i - 1) * (alto + 8); local s = i == sel
    g.setColor(s and .98 or .08, s and .78 or .07, s and .28 or .27, s and .97 or .8); g.rectangle('fill', x, yy, w, alto, alto * .36)
    if not s then g.setLineWidth(2); g.setColor(.5, .55, .95, .35); g.rectangle('line', x, yy, w, alto, alto * .36) end
    local c = s and { .16, .1, .3 } or { 1, 1, 1 }; local tam = alto * .5
    if f.gira then
      D.texto(f[1], x + 22, yy + alto / 2 + 1, tam * .86, 'left', c, s and .75 or .7)
      D.texto('‹', x + w * .42, yy + alto / 2 - 2, tam * 1.3, 'center', c); D.texto('›', x + w - 20, yy + alto / 2 - 2, tam * 1.3, 'center', c)
      local cx = x + w * .42 + (w * .58 - 20) / 2; local k = min(1, (w * .58 - 70) / D.ancho(f[2], tam)); D.texto(f[2], cx, yy + alto / 2 + 1, tam * k, 'center', c)
      if f.cara then D.cara(f.cara, x + w * .42 + 46, yy + alto / 2 + 2, 21) end
      zona(x, yy, w * .5, alto, function() sel = i; usa(f, -1) end); zona(x + w * .5, yy, w * .5, alto, function() sel = i; usa(f, 1) end)
    else local k = min(1, (w - 40) / D.ancho(f[1], tam)); D.texto(f[1], x + w / 2, yy + alto / 2 + 1, tam * k, 'center', c); zona(x, yy, w, alto, function() sel = i; usa(f, 0) end) end
  end
end
local function volver() if vert then caja(60, VH - 96, 600, 80, 28); D.texto('‹ Volver', 360, VH - 55, 38, 'center'); zona(60, VH - 106, 600, 100, atras); return end; caja(40, 648, 150, 52, 20); D.texto('‹ Volver', 115, 675, 28, 'center'); zona(30, 636, 180, 76, atras) end

---------------------------------------------------------------- pantallas
local function rotulo(x, y, tam)
  D.texto('Estrellas', x + 3, y + 7, tam, 'center', { .05, .04, .16 }, .6); D.texto('Estrellas', x, y, tam, 'center', AMAR, 1, 6)
end
local function portada()
  D.fondo('portada')
  if vert then                                   -- título arriba, la cara del zorro en medio y el menú abajo, al alcance del pulgar
    rotulo(360, 150, 150); local l = filas(); local alto = #l > 6 and 76 or 84; local y = VH - 14 - #l * (alto + 8)
    if modo == 3 and R.listo() then local s = 'Conectado con ' .. R.nombre(); D.texto(s, 360, y - 28, min(28, 28 * 600 / D.ancho(s, 28)), 'center', { .6, 1, .7 }, 1, 2) end
    lista(50, y, 620, alto, l); return end
  D.luz(620, 420, 200, AMAR, .05)
  rotulo(300, 96, 122)
  local l = filas(); local alto = #l > 6 and 58 or 64; lista(64, 190, 470, alto, l)
  if modo == 3 and R.listo() then D.texto('Conectado con ' .. R.nombre() .. (R.otra and R.otra.en and '' or '  (esperando a que elija 2 consolas)'), 64, 690, 24, 'left', { .6, 1, .7 }, 1, 2) end
end
local function boton(k, x, y, w, h)              -- una noche de la aventura
  local s, ok, e = k == noche, abierta(k), mias()[k] or 0; local c = s and { .16, .1, .3 } or { 1, 1, 1 }
  g.setColor(s and .98 or .14, s and .78 or .13, s and .28 or .42, ok and 1 or .45); g.rectangle('fill', x, y, w, h, 20)
  D.texto(k, x + w / 2, y + h * .36, 44, 'center', c, ok and 1 or .4)
  if ok then for q = 1, 3 do D.centro('estrella.png', x + w / 2 + (q - 2) * 32, y + h * .76, 30, 0, 1, q <= e and 1 or .28, q <= e and { 1, 1, 1 } or { .3, .3, .5 }) end else D.texto('cerrada', x + w / 2, y + h * .76, 23, 'center', c, .5) end
  zona(x, y, w, h, function() if noche == k or ok then empiezaNoche(k) end; noche = k end)
end
local function mapaVertical()
  D.fondo('portada', .35); D.texto(duo() and 'Aventura en equipo' or 'Aventura', 370, 46, 54, 'center', AMAR, 1, 4)
  local tot = 0; for _, v in pairs(mias()) do tot = tot + v end; D.centro('estrella.png', 320, 112, 38); D.texto(tot .. ' / 45', 346, 115, 32, 'left')
  local paso = min(190, (VH - 420) / 5); local h = paso - 12
  for a = 1, 5 do local y = 150 + (a - 1) * paso; local ab = abierta(a * 3 - 2); caja(24, y, 672, h, 22)
    local i = D.img(N.arenas[a].id .. '_mini.jpg'); local k = min(210 / i:getWidth(), (h - 58) / i:getHeight()); g.setColor(1, 1, 1, ab and 1 or .3); g.draw(i, 142 - i:getWidth() * k / 2, y + 10, 0, k)
    local nom = N.arenas[a].nombre; D.texto(nom, 142, y + h - 25, min(25, 25 * 214 / D.ancho(nom, 25)), 'center', ab and { 1, 1, 1 } or GRIS)
    for f = 1, 3 do boton((a - 1) * 3 + f, 260 + (f - 1) * 144, y + 12, 134, h - 24) end end
  local n = N.noches[noche]; local r = duo() and 'contra una pareja' or n.rivales == 1 and 'contra 1 rival' or 'contra ' .. n.rivales .. ' rivales'; local y = 150 + 5 * paso + 4
  D.parrafo(('Noche %d: %s, %d segundos%s. %s'):format(noche, r, n.t, n.sombra and ', con la Sombra' or '', N.arenas[n.arena].truco), 30, y, 660, 26, 'center')
  D.parrafo(('Una estrella por ganar, dos por ganar de %d y tres de %d.'):format(N.VENTAJA[1], N.VENTAJA[2]), 30, VH - 144, 660, 23, 'center', GRIS); volver()
end
local function mapa()
  if vert then return mapaVertical() end
  D.fondo('portada', .35); D.texto(duo() and 'Aventura en equipo' or 'Aventura', 640, 52, 54, 'center', AMAR, 1, 4)
  local tot = 0; for _, v in pairs(mias()) do tot = tot + v end; D.centro('estrella.png', 1130, 50, 38); D.texto(tot .. ' / 45', 1156, 53, 30, 'left')
  for a = 1, 5 do local x = 52 + (a - 1) * 238; local ab = abierta(a * 3 - 2)
    caja(x, 100, 224, 452, 22); local i = D.img(N.arenas[a].id .. '_mini.jpg'); g.setColor(1, 1, 1, ab and 1 or .3); g.draw(i, x + 8, 108, 0, 208 / 400); D.parrafo(N.arenas[a].nombre, x + 6, 232, 212, 21, 'center', ab and { 1, 1, 1 } or GRIS)
    for f = 1, 3 do local k = (a - 1) * 3 + f; local y = 322 + (f - 1) * 82; local s = k == noche; local ok = abierta(k); local e = mias()[k] or 0
      g.setColor(s and .98 or .14, s and .78 or .13, s and .28 or .42, ok and 1 or .45); g.rectangle('fill', x + 14, y - 34, 196, 70, 20)
      local c = s and { .16, .1, .3 } or { 1, 1, 1 }; D.texto(k, x + 46, y + 2, 38, 'center', c, ok and 1 or .4)
      if ok then for q = 1, 3 do D.centro('estrella.png', x + 82 + q * 30, y, 28, 0, 1, q <= e and 1 or .28, q <= e and { 1, 1, 1 } or { .3, .3, .5 }) end else D.texto('cerrada', x + 142, y + 2, 22, 'center', c, .5) end
      zona(x + 10, y - 40, 204, 80, function() if noche == k or ok then empiezaNoche(k) end; noche = k end) end end
  local n = N.noches[noche]; local r = duo() and 'contra una pareja' or n.rivales == 1 and 'contra 1 rival' or 'contra ' .. n.rivales .. ' rivales'
  D.texto(('Noche %d: %s, %d segundos%s. %s'):format(noche, r, n.t, n.sombra and ', con la Sombra' or '', N.arenas[n.arena].truco), 640, 585, 25, 'center', { 1, 1, 1 }, 1, 2)
  D.texto(('Una estrella por ganar, dos por ganar de %d y tres de %d.'):format(N.VENTAJA[1], N.VENTAJA[2]), 640, 620, 22, 'center', GRIS); volver()
end
local function pantallaLibre()
  if vert then D.fondo('portada', .35); D.texto(duo() and 'Duelo y rápida' or 'Partida rápida', 370, 46, 54, 'center', AMAR, 1, 4)
    local a = N.arenas[libre.arena]; local i = D.img(a.id .. '_mini.jpg'); local l = filas(); local alto = 80; local y = VH - 14 - #l * (alto + 8)
    local k = min(620 / i:getWidth(), (y - 100 - 100) / i:getHeight()); g.setColor(1, 1, 1); g.draw(i, 360 - i:getWidth() * k / 2, 100, 0, k)
    D.parrafo(a.truco, 40, 100 + i:getHeight() * k + 8, 640, 26, 'center'); lista(50, y, 620, alto, l); return end
  D.fondo('portada', .35); D.texto(duo() and 'Duelo y partida rápida' or 'Partida rápida', 640, 52, 54, 'center', AMAR, 1, 4)
  lista(90, 104, 700, 62, filas()); local a = N.arenas[libre.arena]; caja(830, 104, 390, 330, 22); g.setColor(1, 1, 1); g.draw(D.img(a.id .. '_mini.jpg'), 845, 119, 0, 360 / 400)
  D.parrafo(a.truco, 850, 338, 350, 25, 'center')
end
local function ayuda()
  D.fondo('portada', .3); D.texto('Cómo se juega', vert and 370 or 640, vert and 46 or 52, 54, 'center', AMAR, 1, 4)
  local T = { { 'Recoge', 'Las estrellas que tocas te siguen en fila. Caben 12, y cuantas más llevas, más despacio vas.' },
    { 'Llévalas a tu nido', 'Las dos primeras valen 1, las dos siguientes 2, luego 3… Traer muchas de una vez da muchos más puntos.' },
    { 'Embiste', 'El impulso corta la cola de un rival y te quedas el trozo. Si le das en el cuerpo, lo sueltan todo.' },
    { 'Cuidado', 'La Sombra se traga la cola más larga. Embístela y lo escupe. En tu nido nadie te toca.' } }
  for i, q in ipairs(T) do local x = 40 + (i - 1) * 303; local y = 0; local aw, tam = 291, 22
    if vert then aw, tam = 330, 23; x, y = 24 + (i - 1) % 2 * 342, i > 2 and 412 or 0 end; caja(x, 104 + y, aw, 400, 22)
    local cx, cy = x + aw / 2, 200 + y
    if i == 1 then for k = 1, 4 do D.centro('estrella.png', cx - 20 - k * 25, cy + 8 + sin(reloj * 5 - k) * 5, 34) end; D.bicho(1, 2, cx + 40, cy + 50, 110)
    elseif i == 2 then D.centro('nido.png', cx, cy + 14, 124, 0, 1, 1, { 1, .8, .6 }); for k = 1, 5 do D.centro('estrella.png', cx + math.cos(k * 1.26) * 20 * (k > 1 and 1 or 0), cy + 10 + sin(k * 1.26) * 17, 36) end
    elseif i == 3 then D.bicho(1, 2, cx - 62, cy + 50, 100, false, .2, 1.1, .92); for k = 1, 3 do D.centro('estrella.png', cx + 2 + k * 6, cy - 30 + k * 26, 30) end; D.bicho(2, 2, cx + 78, cy + 50, 96)
    else D.luz(cx, cy, 110, { .7, .5, 1 }, .4); D.centro('sombra1.png', cx, cy + sin(reloj * 2.5) * 6, 140) end
    D.texto(q[1], cx, 296 + y, 31, 'center', AMAR); D.parrafo(q[2], x + 14, 322 + y, aw - 28, tam, 'center') end
  local mandos = tactil and 'Mueve con el pulgar izquierdo y toca a la derecha para el impulso. A dobles sin mandos, cada uno usa media pantalla.' or 'Flechas o WASD y espacio, o mando y botón A. A dobles sin mandos: WASD y espacio, flechas e Intro.'
  caja(vert and 24 or 40, vert and 928 or 516, vert and 672 or 1200, vert and VH - 928 - 108 or 112, 22)
  local px = { { 'iman', 'Atrae estrellas' }, { 'botas', 'Corres más' }, { 'escudo', 'Para un golpe' }, { 'rayo', 'Aturde a los rivales' } }
  for i, q in ipairs(px) do local x, y = 72 + (i - 1) * 292, 548; if vert then x, y = 54 + (i - 1) % 2 * 320, i > 2 and 1002 or 958 end; D.centro(q[1] .. '.png', x + 18, y, 42); D.texto(q[2], x + 50, y + 1, 24, 'left') end
  if vert then if VH > 1160 then D.parrafo(mandos, 44, 1022, 632, VH > 1240 and 25 or 19, 'center', GRIS) end; volver(); return end
  D.texto(mandos, 640, 600, 21, 'center', GRIS)
  volver()
end
local function pantallaFin()
  if vert then pinta(false) end; D.partida(mio); if vert then pinta(true) end; velo(vert and .8 or .66); local f = final; if not f then return end
  local l = f.lados; local primero = l[1]; local empate = J.fin == 0
  local s = empate and '¡Empate!' or f.duelo and ('Gana ' .. D.NOMBRES[primero.jug[1].per]) or f.gana and '¡Victoria!' or 'Esta vez no'
  local V = vert; local tx, ty = V and 60 or 640, V and 640 or 150; local by, bx = V and 505 or 505, V and 360 or 330; local ey, ex = V and ty + #l * 74 + 52 or 590, V and 160 or 130
  D.texto(s, V and 360 or 640, V and 128 or 74, V and min(84, 84 * 660 / D.ancho(s, 84)) or 84, 'center', (f.gana or f.duelo or empate) and AMAR or GRIS, 1, 5)
  local nx = #primero.jug; for i, p in ipairs(primero.jug) do D.luz(bx + (i - (nx + 1) / 2) * 190, 400, 190, D.COL[p.per], .35); D.bicho(p.per, 1, bx + (i - (nx + 1) / 2) * 190, by - abs(sin(reloj * 5 + i)) * 34, nx > 1 and 230 or 290) end
  for i, q in ipairs(l) do local y = ty + (i - 1) * 74; local x = tx - 640; caja(tx, y, V and 600 or 560, 64, 20, .85); D.texto(i, x + 672, y + 33, 30, 'center', GRIS)
    for k = #q.jug, 1, -1 do D.cara(q.jug[k].per, x + 722 + (k - 1) * 40, y + 33, 24) end
    local noms = {}; for k, p in ipairs(q.jug) do noms[k] = D.NOMBRES[p.per] end; D.texto(table.concat(noms, ' y '), x + 764 + (#q.jug - 1) * 40, y + 33, 28, 'left'); D.texto(floor(q.puntos * min(1, reloj / .8) + .5), x + (V and 1212 or 1170), y + 33, 40, 'right', AMAR) end
  if actual and actual.noche then for k = 1, 3 do local on = k <= f.est; local q = max(0, min(1, (reloj - .5 - k * .22) * 5)); D.centro('estrella.png', ex + k * 100, ey, 78, 0, 1, 1, { .25, .25, .45 }); if on and q > 0 then D.luz(ex + k * 100, ey, 90, AMAR, .4 * q); D.centro('estrella.png', ex + k * 100, ey, 78 + (1 - q) * 60, 0, 1, q) end end
    if f.gana and f.est < 3 then D.texto(('Has ganado de %d. Con %d, otra estrella.'):format(f.dif, N.VENTAJA[f.est]), V and 360 or 330, V and ey + 62 or 662, V and 26 or 23, 'center', GRIS) end end
  if reloj > .5 then local q = filas(); if V then lista(60, VH - 14 - #q * 88, 600, 80, q) else lista(690, 150 + #l * 74 + 22, 460, 60, q) end end
  if invitada() then D.texto(R.nombre() .. ' elige la siguiente partida.', V and 360 or 920, V and VH - 128 or 690, 24, 'center', GRIS) end
end

local function consejo()                         -- pistas la primera noche
  if not actual or actual.noche ~= 1 or J.previo > 0 or J.fin or mias()[1] then return end
  local p = J.jug[mio(1) and 1 or 2]; local s
  if p.puntos == 0 then s = #p.cola < 3 and 'Toca las estrellas: te siguen en fila' or 'Ahora llévalas a tu nido, que brilla'
  elseif J.t > 25 then s = #p.cola == 0 and p.puntos < 14 and 'Trae más de una vez: las últimas de la cola valen más' or tactil and 'Impulso (botón derecho) contra un rival: le quitas la cola' or 'Impulso (espacio o A) contra un rival: le quitas la cola' end
  if s then local w = D.ancho(s, 28) + 50; caja(640 - w / 2, 654, w, 50, 20); D.texto(s, 640, 680, 28, 'center') end
end
local function dibujaPads()                      -- en puntos de pantalla
  for i, p in ipairs(pads) do local q = J.jug[i]; if invitada() then q = J.jug[2] end; local c = q and D.COL[q.per] or { 1, 1, 1 }
    local x, y = p.id and p.ox or p.sx, p.id and p.oy or p.sy
    g.setColor(1, 1, 1, .12); g.circle('fill', x, y, p.sr); g.setLineWidth(2); g.setColor(1, 1, 1, .3); g.circle('line', x, y, p.sr); g.setColor(c[1], c[2], c[3], .55); g.circle('fill', x + p.x * p.sr * .65, y + p.y * p.sr * .65, p.sr * .42)
    local r = q and 1 - min(1, q.rec / J.RECARGA) or 1
    g.setColor(c[1], c[2], c[3], r >= 1 and .5 or .16); g.circle('fill', p.bx, p.by, p.br); g.setLineWidth(3); g.setColor(1, 1, 1, .6); g.arc('line', 'open', p.bx, p.by, p.br, -math.pi / 2, -math.pi / 2 + 2 * math.pi * r)
    g.setColor(1, 1, 1, r >= 1 and .95 or .4); g.setLineWidth(max(2, U * .9)); for k = -1, 1 do local a = p.bx + k * p.br * .32 - p.br * .1; g.line(a, p.by - p.br * .32, a + p.br * .28, p.by, a, p.by + p.br * .32) end end
end

function love.draw()
  medidas(); zonas = {}
  g.clear(.04, .04, .13); g.push(); pinta(vert and st ~= 'juego')
  if st == 'portada' then portada() elseif st == 'mapa' then mapa() elseif st == 'libre' then pantallaLibre() elseif st == 'ayuda' then ayuda() elseif st == 'fin' then pantallaFin()
  elseif st == 'juego' then
    D.partida(mio); D.marcador(); consejo()
    if vert then if not pausa then pinta(true); caja(616, 12, 88, 88, 24, .7); g.setColor(1, 1, 1, .9); g.rectangle('fill', 641, 34, 13, 44, 4); g.rectangle('fill', 666, 34, 13, 44, 4); zona(600, 0, 120, 116, function() ponPausa(true) end); pinta(false) end
    else caja(1222, 10, 44, 44, 14, .6); g.setColor(1, 1, 1, .85); g.rectangle('fill', 1235, 21, 6, 22, 2); g.rectangle('fill', 1247, 21, 6, 22, 2); if not pausa then zona(1190, 0, 200, 86, function() ponPausa(true) end) end end
    if espera then caja(400, 330, 480, 60); D.texto('Esperando a ' .. R.nombre() .. '…', 640, 361, 30, 'center') end
    if pausa and vert then pinta(true); velo(.75); D.texto('Pausa', 360, VH / 2 - 260, 96, 'center', AMAR, 1, 5); lista(60, VH / 2 - 170, 600, 88, filas())
    elseif pausa then velo(.6); D.texto('Pausa', 640, 160, 76, 'center', AMAR, 1, 5); lista(400, 230, 480, 66, filas()) end
  end
  if aviso and vert then pinta(true); local a = min(1, aviso.t * 3); local n = math.ceil(D.ancho(aviso.s, 28) / 560); local h = n * 46 + 28; local y = st == 'portada' and 250 or 100
    g.setColor(.12, .1, .36, .95 * a); g.rectangle('fill', 40, y, 640, h, 24); D.parrafo(aviso.s, 60, y + 14, 600, 28, 'center', nil, a)
  elseif aviso then local w = min(1180, D.ancho(aviso.s, 26) + 60); local y = st == 'juego' and 628 or 8; local a = min(1, aviso.t * 3); g.setColor(.12, .1, .36, .95 * a); g.rectangle('fill', 640 - w / 2, y, w, 50, 20); D.texto(aviso.s, 640, y + 26, 26 * min(1, (w - 40) / D.ancho(aviso.s, 26)), 'center', nil, a) end
  g.pop()
  if st == 'juego' and tactil and not pausa and not J.fin then dibujaPads() end
end

---------------------------------------------------------------- bucle
function love.load()
  love.math.setRandomSeed(os.time()); math.randomseed(os.time()); for _ = 1, 5 do math.random() end
  D.carga(); lee(); op.per2r = op.per1; tactil = movil()
  for _, n in ipairs{ 'coge', 'impulso', 'golpe', 'roba', 'poder', 'traga', 'geiser', 'victoria', 'portal', 'viento' } do local f = love.audio.newSource('snd/' .. n .. '.ogg', 'static'); son[n] = { f, i = 0 }; for i = 2, n == 'coge' and 8 or 3 do son[n][i] = f:clone() end end
  for _, n in ipairs{ 'mus_juego', 'mus_menu' } do mus[n] = love.audio.newSource('snd/' .. n .. '.ogg', 'stream'); mus[n]:setLooping(true) end
  for k = 1, 15 do if abierta(k) then noche = k end end
  medidas(); if love.filesystem.getInfo('dev.lua') then require 'dev' { J = J, D = D, R = R, st = function() return st end, va = va, modo = function(m) if m then modo = m end return modo end, prog = prog, op = op, libre = libre, pausa = function() return pausa end,
    noche = empiezaNoche, empiezaLibre = empiezaLibre, final = function() return final end, control = function(f) control = f end, tactil = function(v) tactil = v end, pads = pads, noc = function(k) noche = k end } end
end
function love.update(dt)
  dt = min(dt, .1); reloj = reloj + dt; if aviso then aviso.t = aviso.t - dt; if aviso.t <= 0 then aviso = nil end end
  R.mueve()
  if modo == 3 and R.listo() then R.tq = (R.tq or 0) - dt; if R.tq <= 0 then R.tq = 1; presenta() end end
  for i = #cola, 1, -1 do local c = cola[i]; c[4] = c[4] - dt; if c[4] <= 0 then table.remove(cola, i); suena(c[1], c[2], c[3]) end end
  musica()
  if st == 'juego' and not pausa then
    acum = min(acum + dt, .1); pulso[1], pulso[2] = pulso[1] - dt, pulso[2] - dt
    local inv = invitada()
    while acum >= 1 / 60 do acum = acum - 1 / 60
      if inv then espera = R.sigue(1 / 60, control(1)) == 'espera'; if J.jug[2].imp > 0 then pulso[1] = 0 end
      else J.paso(1 / 60, modo == 2 and { control(1), control(2) } or { control(1) }); for i = 1, 2 do if J.jug[i] and J.jug[i].imp > 0 and J.jug[i].tipo == 'local' then pulso[i] = 0 end end
        if modo == 3 then R.apunta(J.avisos); R.manda(1 / 60) end end
      for _, a in ipairs(J.avisos) do D.aviso(a, mio); sonidos(a, mio) end; J.avisos = {}
    end
    D.mueve(dt)
    if J.fin then J.tfin = (J.tfin or 0) + dt; if J.tfin > 1.7 then J.tfin = nil; termina() end else J.tfin = nil end
  elseif st == 'fin' then D.mueve(dt); if modo == 3 and not invitada() then R.manda(dt) end end
end

---------------------------------------------------------------- entradas
local FL = { left = { -1, 0 }, right = { 1, 0 }, up = { 0, -1 }, down = { 0, 1 }, a = { -1, 0 }, d = { 1, 0 }, w = { 0, -1 }, s = { 0, 1 }, dpleft = { -1, 0 }, dpright = { 1, 0 }, dpup = { 0, -1 }, dpdown = { 0, 1 } }
local function enJuego() return st == 'juego' and not pausa end
function love.keypressed(k)
  tactil = false
  if k == 'escape' or k == 'p' then atras(); return end
  if enJuego() then
    if modo == 2 and #mandos() == 0 and (k == 'return' or k == 'rshift' or k == 'kpenter' or k == 'kp0') then impulso(2)
    elseif k == 'space' or k == 'z' or k == 'x' or k == 'return' or k == 'lshift' or k == 'rshift' then impulso(1) end
  elseif FL[k] then mueveSel(FL[k][1], FL[k][2]) elseif k == 'space' or k == 'z' or k == 'return' or k == 'kpenter' then acepta() end
end
function love.gamepadpressed(j, b)
  tactil = false
  if b == 'start' then if st == 'juego' then ponPausa(not pausa) else acepta() end; return end
  if enJuego() then if b == 'a' or b == 'b' or b == 'x' or b == 'y' or b == 'rightshoulder' then local l = mandos(); impulso(modo == 2 and (#l == 1 or l[1] ~= j) and 2 or 1) end
  elseif FL[b] then mueveSel(FL[b][1], FL[b][2]) elseif b == 'a' then acepta() elseif b == 'b' then atras() end
end
local eje = {}
function love.gamepadaxis(j, a, v)               -- la palanca también mueve los menús
  if a ~= 'leftx' and a ~= 'lefty' then return end; local k = j:getID() .. a
  if abs(v) < .35 then eje[k] = nil elseif abs(v) > .65 and not eje[k] then eje[k] = true; if not enJuego() then tactil = false; local s = v > 0 and 1 or -1; mueveSel(a == 'leftx' and s or 0, a == 'lefty' and s or 0) end end
end
local function toca(x, y) for i = #zonas, 1, -1 do local z = zonas[i]; if x >= z[1] and x <= z[1] + z[3] and y >= z[2] and y <= z[2] + z[4] then z[5](); return true end end end
local function palanca(p, x, y) local dx, dy = (x - p.ox) / (p.sr * .8), (y - p.oy) / (p.sr * .8); local d = max(1, sqrt(dx * dx + dy * dy)); p.x, p.y = dx / d, dy / d end
function love.touchpressed(id, x, y)
  tactil = true
  if toca(x, y) or not enJuego() then return end
  for i, p in ipairs(pads) do if x >= p.x0 and x < p.x1 then
    if x < p.medio then if not p.id then p.id = id; p.ox, p.oy = x, y; if (x - p.sx) ^ 2 + (y - p.sy) ^ 2 < (p.sr * 1.1) ^ 2 then p.ox, p.oy = p.sx, p.sy end; palanca(p, x, y) end
    else impulso(i) end
  end end
end
function love.touchmoved(id, x, y) for _, p in ipairs(pads) do if p.id == id then palanca(p, x, y) end end end
function love.touchreleased(id) for _, p in ipairs(pads) do if p.id == id then p.id, p.x, p.y = nil, 0, 0 end end end
function love.mousepressed(x, y, b, dedo) if not dedo and b == 1 then toca(x, y) end end
function love.focus(f) if not f then sueltaDedos(); ponPausa(true) end end
function love.visible(v) if not v then sueltaDedos(); ponPausa(true) end end
