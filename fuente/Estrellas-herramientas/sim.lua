-- Partidas sin pantalla con las tres clases de rival. Uso: sh probar.sh sim   (N=partidas por caso)
local J = require 'juego'; local N = require 'niveles'
function love.load()
  math.randomseed(tonumber(os.getenv('SEM') or 7)); local n = tonumber(os.getenv('N') or 12)
  local function juega(cfg) J.nueva(cfg); local av, q = {}, {}
    while not J.fin do J.paso(1 / 60, {}); for _, a in ipairs(J.avisos) do av[a.t] = (av[a.t] or 0) + 1 end; J.avisos = {}
      for _, p in ipairs(J.jug) do assert(p.x == p.x and p.x > 60 and p.x < 1220 and p.y > 60 and p.y < 690, 'fuera'); assert(#p.cola <= 12)
        local u = q[p.i] or { x = p.x, y = p.y, t = 0, m = 0 }; q[p.i] = u; if (p.x - u.x) ^ 2 + (p.y - u.y) ^ 2 > 900 then u.x, u.y, u.t = p.x, p.y, 0 else u.t = u.t + 1 / 60; if J.previo <= 0 then u.m = math.max(u.m, u.t) end end end end
    local quieto = 0; for _, u in pairs(q) do quieto = math.max(quieto, u.m) end; return av, quieto end
  print('NOCHES (piloto de habilidad .3/.6/.9 en tu sitio): victorias y ventaja media')
  for k, nv in ipairs(N.noches) do local s = ('%2d %-7s'):format(k, N.arenas[nv.arena].id)
    for _, h in ipairs{ .3, .6, .9 } do local g, v, tot, qm = 0, 0, {}, 0
      for _ = 1, n do local c = { arena = nv.arena, t = nv.t, sombra = nv.sombra, jugadores = { { per = 1, tipo = 'bot', lado = 1, hab = h } } }
        for r = 1, nv.rivales do c.jugadores[r + 1] = { per = r + 1, tipo = 'bot', lado = r + 1, hab = nv.hab } end
        local a, q = juega(c); qm = math.max(qm, q); for e, z in pairs(a) do tot[e] = (tot[e] or 0) + z end
        local mio, otro = 0, 0; for _, p in ipairs(J.jug) do if p.i == 1 then mio = p.puntos else otro = math.max(otro, p.puntos) end end
        if mio > otro then g = g + 1 end; v = v + mio - otro end
      s = s .. (' | %3d%% %+4d'):format(g / n * 100, v / n); if h == .6 then s = s .. (' (guarda %.0f roba %.1f golpe %.1f traga %.1f quieto %.1f)'):format((tot.guarda or 0) / n, (tot.roba or 0) / n, (tot.golpe or 0) / n, (tot.traga or 0) / n, qm) end end
    print(s) end
  love.event.quit()
end
