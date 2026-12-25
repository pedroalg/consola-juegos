-- Prueba de dos consolas (probar_red.sh). ROL=host|guest. No se empaqueta. Sigue un guion por segundos y dice «bien» o «MAL».
local Q, M, G, Mu, R = require 'ciudad', require 'coches', require 'gente', require 'dibujo', require 'red'
local falsa = require 'consola.red'
local P, Mi = require 'policia', require 'misiones'
local IX, IY = Q.d.inicio[1], Q.d.inicio[2]
local AX, AY = Q.punto(Q.tramoDe(1100, 420, true), 5)        -- una calle con coches cerca de Sol
local host = os.getenv 'ROL' == 'host'
return function(J, aj, aplica)
  love.focus, love.visible = nil, nil
  love.filesystem.write = function() end
  local teclas, fotos, k, t, tj = {}, {}, 1, 0, nil
  love.keyboard.isDown = function(...) for _, q in ipairs{...} do if teclas[q] then return true end end return false end
  local function di(n, ok, x) print(string.format('%5.1f %s %s  %s', t, ok and 'bien ' or 'MAL  ', n, tostring(x or ''))) end
  local function cuenta() local mc, rc, mp, rp, rep, vistos = 0, 0, 0, 0, 0, {}
    for _, c in ipairs(M.lista) do if vistos[c.id] then rep = rep + 1 end vistos[c.id] = true; if c.ia then if c.rem then rc = rc + 1 else mc = mc + 1 end end end
    for _, p in ipairs(G.lista) do if p.rem then rp = rp + 1 else mp = mp + 1 end end
    return string.format('coches míos %d, suyos %d; gente mía %d, suya %d; repetidos %d', mc, rc, mp, rp, rep), mc + rc, mp + rp, rep end
  local function a(x, y) local c = M.yo; if c then c.x, c.y, c.vx, c.vy = x, y, 0, 0 else G.yo.x, G.yo.y = x, y end end
  local function d() local o, y = R.donde(), M.yo or M.con or G.yo; return o and ((o.x - y.x) ^ 2 + (o.y - y.y) ^ 2) ^ .5 or 1e9 end
  local menu = function(n) for i, f in ipairs(J.menu) do if f.n == n then J.sel = i; love.keypressed 'return'; return true end end end
  local G1 = {
    {3, function() di('menú con «Jugar juntos»', #J.menu == 3); fotos.menu = true end}, {4, function() if host then menu 'Jugar juntos' end end},
    {5.5, function() di('dentro los dos', R.dentro and J.pantalla == 'juego'); di('nos vemos', R.donde() ~= nil and d() < 6, d()); fotos.junto = true end},
    {8, function() local s, c, p, r = cuenta(); di('mismo mundo', c > 5 and r == 0, s); di('reloj', true, string.format('%.2f', Q.t)) end},
    {9, function() if host then a(IX + 5, IY + 1) end end}, {9.5, function() if host then J.sube(); di('conduzco', M.yo ~= nil) else di('todavía a pie', not M.yo) end end},
    {10.5, function() if not host then local o = R.otro; di('veo que conduce', o.modo == 1 and o.coche and o.coche.hum); a(IX + 5, IY + 1.2) end end},
    {11.2, function() if not host then local c = J.cercano(); local e = G.yo.est; J.sube(); di('voy de pasajera', M.con ~= nil, string.format('%s %s %.1f,%.1f %s', tostring(c and c.id), e, G.yo.x, G.yo.y, tostring(R.donde().x)..','..tostring(R.donde().y))) end end}, {12, function() fotos.pasajera = true; if host then teclas.up = true; teclas.right = nil end end},
    {14, function() teclas = {}; di('vamos en el mismo coche', d() < 1.5, d()) end}, {14.2, function() if host then teclas.down = true end end}, {15.6, function() teclas = {}; if host then J.baja() end end},
    {18, function() if host then di('me he bajado', not M.yo and not M.con) else di('ahora conduce la pasajera', M.yo ~= nil and not M.con) end; fotos.cambio = true end},
    {18.5, function() if not host then a(IX + 24, IY - 4); if M.yo then M.yo.a = 0 end teclas.up = true end end}, {21, function() if not host then teclas = {}; teclas.space = true end end},
    {24, function() teclas = {}; di('lejos', d() > 60, d()); local s, c, p, r = cuenta(); di('población al separarse', c >= 8 and r == 0, s) end},
    {34, function() local s, c, p, r = cuenta(); di('cada uno con lo suyo', c >= 8 and p >= 8 and r == 0, s) end},
    {35, function() if not host then J.baja() end end}, {37, function() if host then love.keypressed 'p'; fotos.pausa = true; J.otra = Q.t end end},
    {38, function() if host then di('la ciudad sigue con el menú', Q.t > J.otra + .3, J.pantalla .. ' ' .. Q.t - J.otra); di('ir con el otro', menu 'Ir con el otro' and d() < 6, d()) end end},
    {41, function() di('otra vez juntos', d() < 8, d()); local s, c, p, r = cuenta(); di('mezcla', r == 0 and c < 45, s); fotos.otravez = true end},
    {42, function() for _, c in ipairs(M.lista) do if c.rem and c.ia and (not J.robo or math.abs(c.v or 0) < math.abs(J.robo.v or 0)) then J.robo = c end end; if not host and J.robo then local c = J.robo; J.rid = c.id; G.yo.x, G.yo.y, G.yo.est = c.x - math.sin(c.a) * 1.8, c.y + math.cos(c.a) * 1.8, 'pie' end end},
    {42.08, function() if J.robo and math.abs(J.robo.v or 0) > 4.5 then print('el coche iba demasiado deprisa para quitarlo: no se prueba el robo'); J.robo = nil end; if not host and J.robo then J.sube(); di('quito un coche que llevaba la otra', M.yo ~= nil and M.yo.id ~= nil, string.format('est %s v %.1f dist %.2f cercano %s', G.yo.est, J.robo.v or 0, math.sqrt((G.yo.x - J.robo.x) ^ 2 + (G.yo.y - J.robo.y) ^ 2), tostring(J.cercano() and J.cercano().id))) end end},
    {44, function() if not host and not J.robo then print('sin coches de la otra cerca: no se prueba el robo'); return end; if host and not (R.donde() and R.otro.modo == 1) then return end; if not host then local c = J.rid and M.por[J.rid]; di('sigue siendo mío', M.yo ~= nil and not M.yo.rem, string.format('yo %s con %s id %s rob %s o %s rem %s hum %s', tostring(M.yo and M.yo.id), tostring(M.con and M.con.id), tostring(J.rid), tostring(c ~= nil), tostring(c and c.o), tostring(c and c.rem), tostring(c and c.hum))) else local o = R.donde(); di('lo veo conducido por ella', o and o.hum == true, o and string.format('id %s o %s rem %s hum %s modo %s', tostring(o.id), tostring(o.o), tostring(o.rem), tostring(o.hum), tostring(R.otro.modo))) end end},
    {45, function() if host then local p; for _, q in ipairs(G.lista) do if q.rem and not q.otro and q.est == 'anda' then p = q end end; J.pp = p; if p then M.yo = nil; local c = M.crea(4, p.x - 4, p.y, 0, 5000, 11); c.o = 1; c.quieto = false; M.yo = c; M.cerca[#M.cerca + 1] = c; c.vx = 14 end end end},
    {45.6, function() if host and J.pp then di('atropello a alguien que llevaba la otra (vuela o se aparta)', J.pp.est ~= 'anda', J.pp.est) end end},
    {46, function() P.limpia(); if host then local l = Mi.LISTA[2]; a(l.x, l.y) end end},
    {46.8, function() local m = Mi.act; di('el encargo sale en las dos', m ~= nil and m.l.k == 'reparto' and m.mia == host, tostring(m and m.semilla) .. ' ' .. J.pantalla .. ' ' .. tostring(Mi.fuera) .. ' ' .. tostring(Mi.pista) .. ' ' .. tostring(M.yo ~= nil)); if m and not host then a(m.puntos[1][1], m.puntos[1][2]) end end},
    {47.6, function() local m = Mi.act; di('el punto de la invitada vale para las dos', m ~= nil and m.paso == 2, m and m.paso); if m and host then a(m.puntos[2][1], m.puntos[2][2]) end; fotos.encargo = true end},
    {48.4, function() local m = Mi.act; di('y el de la anfitriona', m ~= nil and m.paso == 3, m and m.paso); if m and not host then a(m.puntos[3][1], m.puntos[3][2]) end end},
    {49.2, function() di('cobran las dos', Mi.act == nil and Mi.dinero > 90, Mi.dinero) end},
    {49.4, function() if host then a(AX, AY); P.delito(2) else a(AX + 2, AY + 2) end end},
    {53.5, function() if host then di('me persiguen', #P.patrullas > 0, #P.patrullas .. (M.yo and string.format(' coche %d o %s en %.0f,%.0f AX %.0f,%.0f', M.yo.id, tostring(M.yo.o), M.yo.x, M.yo.y, AX, AY) or ' a pie')) else local n = 0; for _, c in ipairs(M.lista) do if c.rem and c.sirena then n = n + 1 end end; local nr = 0; for _, c in ipairs(M.lista) do if c.rem then nr = nr + 1 end end; di('la invitada ve las patrullas con sirena', n > 0, n .. ' rem ' .. nr .. ' de ' .. #M.lista .. ' d ' .. d() .. ' modo ' .. tostring(R.otro and R.otro.modo) .. ' coche ' .. tostring(R.otro and R.otro.coche) .. (function() local c = M.por[5000]; return c and string.format(' %.0f,%.0f rem %s calla %s o %s', c.x, c.y, tostring(c.rem), tostring(c.calla), tostring(c.o)) or ' no lo tengo' end)()); di('y a ella no la buscan', P.nivel == 0) end; fotos.poli = true end},
    {54.5, function() if host then P.limpia(); if M.yo then M.pinta(M.yo, 73) else print 'la anfitriona va a pie: no se prueba el repintado' end end end},
    {54.9, function() if not host and R.otro and R.otro.modo == 1 then local n = 0; for _, c in ipairs(M.lista) do if c.rem and c.ropa == 73 then n = n + 1 end end; di('la invitada ve el coche repintado', n >= 1, n .. (function() local t = {}; for _, c in ipairs(M.lista) do if c.rem then t[#t + 1] = string.format(' [%d r%d %s %.0f,%.0f]', c.id, c.ropa, tostring(c.sirena), c.x, c.y) end end; return table.concat(t) .. string.format(' yo %.0f,%.0f otro %s', G.yo.x, G.yo.y, tostring(R.otro and R.otro.x)) end)()) end end},
    {55, function() if host then menu = menu; love.keypressed 'p'; for i, f in ipairs(J.menu) do if f.n == 'Salir' then J.sel = i end end love.keypressed 'return'; di('salgo', J.pantalla == 'portada' and not R.dentro) end end},
    {56.5, function() if not host then di('se ha ido y sigo sola', J.pantalla == 'juego' and not R.dentro and not R.otro); local rem = 0; for _, c in ipairs(M.lista) do if c.rem then rem = rem + 1 end end; di('me quedo con todo', rem == 0, (cuenta())) end end},
    {57.5, function() if not host then love.keypressed 'p'; di('invito yo', menu 'Jugar juntos') end end},
    {60, function() di('juntos otra vez', R.dentro and R.donde() ~= nil and J.pantalla == 'juego', d()) end},
    {61, function() love.event.quit() end},
  }
  local real, salto, n, mx = love.update, 0, 0, 0
  local antes = {}
  function love.update(dt)
    t = t + dt; real(dt)
    if R.dentro then for _, c in ipairs(M.cerca) do if c.rem then local q = antes[c]; if q and dt < .05 then local s = math.sqrt((c.x - q[1]) ^ 2 + (c.y - q[2]) ^ 2) - math.sqrt(c.vx ^ 2 + c.vy ^ 2) * dt; salto = salto + math.abs(s); n = n + 1; mx = math.max(mx, math.abs(s)) end antes[c] = {c.x, c.y} else antes[c] = nil end end end
    local g = G1[k]
    if g and t >= g[1] then k = k + 1; g[2]() end
  end
  local dib = love.draw
  function love.draw()
    if not next(fotos) then return end
    dib()
    for f in pairs(fotos) do love.graphics.captureScreenshot(function(im) local h = io.open((os.getenv 'SAL' or '/tmp') .. '/' .. f .. (host and '_1' or '_2') .. '.png', 'wb'); h:write(im:encode('png'):getString()); h:close() end); fotos[f] = nil end
  end
  function love.quit() print(string.format('corrección media por imagen %.3f m, máxima %.2f m; %d mensajes rápidos, el mayor %d bytes; %d seguros', salto / math.max(1, n), mx, falsa.nFast, falsa.maxFast, falsa.nSafe)) end
end
