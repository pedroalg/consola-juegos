-- Partidas sin pantalla con piloto automático. N partidas, TORPE 0..1, DUO=1, AV=spit|p38, TRAMO=1..4, MISION=1..6
local J = require 'juego'; require 'mision'; require 'misiones'; local MI = tonumber(os.getenv 'MISION' or 1); local P = require 'piloto'
local N, T, duo, av, tr = tonumber(os.getenv 'N' or 6), tonumber(os.getenv 'TORPE' or .3), os.getenv 'DUO', os.getenv 'AV' or 'spit', tonumber(os.getenv 'TRAMO' or 1)
function love.load()
  J.ponMision(MI); local gana, maxb, maxe = 0, 0, 0
  for k = 1, N do
    J.empieza(tr, av, duo and (av == 'spit' and 'p38' or 'spit'), nil, nil, nil, nil, MI); local p1, p2 = P.nuevo(T), P.nuevo(T); local cuando, golpes, ult, mt = {}, {}, tr, {}
    for i = 1, 60*600 do
      local c1, c2 = p1(J.naves[1]), p2(J.naves[2]); if c1.bomba then J.bomba(J.naves[1]) end; if c2.bomba then J.bomba(J.naves[2]) end
      J.paso(c1, c2); maxb, maxe = math.max(maxb, #J.balas), math.max(maxe, #J.enemigos)
      for _, a in ipairs(J.avisos) do if a.t == 'herido' or a.t == 'derribado' then golpes[J.ntramo] = (golpes[J.ntramo] or 0)+1 elseif a.t == 'tramo' then mt[#mt+1] = ('%d@%.0f'):format(a.a, J.t) elseif a.t == 'jefe' then mt[#mt+1] = ('jefe@%.0f'):format(J.t) elseif a.t == 'abre' then mt[#mt+1] = ('abre@%.0f'):format(J.t) end end; J.avisos = {}
      if J.fin and J.tfin > 1 then break end
    end
    if J.fin == 'ganado' then gana = gana+1 end; local g = {}; for i = 1, 4 do g[i] = golpes[i] or 0 end; local n = J.naves[1]
    print(('%s t=%.0f tramo=%d golpes=%s armas=%d coh=%d bombas=%d puntos=%d est=%d  %s'):format(J.fin or '??', J.t, J.ntramo, table.concat(g, '/'), n.armas, n.cohetes, n.bombas, J.total(), J.estrellas(), table.concat(mt, ' ')))
  end
  print(('ganadas %d de %d; balas max %d, enemigos max %d'):format(gana, N, maxb, maxe)); love.event.quit()
end
