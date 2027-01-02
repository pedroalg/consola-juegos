-- ¿Se puede derribar al jefe (MISION=1..6) sin puntería? Solo disparo normal, sin cargar ni bombas, avión que no muere. Cada fila: dónde se pone el piloto.
-- sh probar.sh jefe
local J = require 'juego'; require 'mision'; require 'misiones'; local MI = tonumber(os.getenv 'MISION' or 1)
local R = os.getenv 'RAPIDO'   -- solo lo esencial
local COMO = { { 'quieto a media altura', function() return 340 end }, { 'quieto arriba', function() return 180 end }, { 'quieto abajo', function() return 520 end },
  { 'delante del morro', function(b) return b.y end }, { 'al centro del jefe', function(b) return b.y+15 end }, { 'a la torreta viva', function(b) for i, q in ipairs(b.tor) do if q.vida > 0 then return b.y+J.JEFE.tor[i][2] end end; return b.y end }, { 'subiendo y bajando', function(_, t) return 340+math.sin(t*.9)*260 end } }
function love.load()
  local mal = 0
  for _, av in ipairs{ 'spit', 'p38' } do for _, armas in ipairs{ 1, 3 } do for _, c in ipairs(COMO) do
    J.empieza(4, av, nil, nil, nil, nil, nil, MI); local n = J.naves[1]; local llega, abre
    for i = 1, 60*240 do n.armas, n.cohetes, n.inv, n.vida = armas, 0, 2, 4; local b = J.jefe; local y = b and c[2](b, J.t) or 340
      J.paso({ x = math.max(-1, math.min(1, (200-n.x)/30)), y = math.max(-1, math.min(1, (y-n.y)/12)), fuego = true }, {})
      for _, a in ipairs(J.avisos) do if a.t == 'jefe' then llega = J.t elseif a.t == 'abre' then abre = J.t end end; J.avisos = {}; if b and b.muere then break end end
    local b = J.jefe; if not b.muere then mal = mal+1 end
    print(('%-5s armas %d %-24s torretas %s, jefe %s'):format(av, armas, c[1], abre and ('%.0f s'):format(abre-llega) or 'NUNCA', b.muere and ('%.0f s'):format(J.t-llega) or 'NO MUERE ('..math.floor(b.vida)..'/'..b.max..')'))
  end end end
  print(mal..' casos en que no muere en cuatro minutos'); love.event.quit()
end
