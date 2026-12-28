-- Dibuja tableros al azar con solución y se queda con el primero que el piloto resuelve. Uso: luajit genera.lua (o con 0..3 para hacer solo una cuarta parte, en paralelo)
package.path = '../Acequia/?.lua;' .. package.path
local J, IA = require 'juego', require 'ia'
local R = math.random
local SIM = {} ; for ch, t in pairs(J.LETRA) do if t.tipo ~= 'compuerta' and t.tipo ~= 'puente' then local m = 0; for d = 0, 3 do if J.abre[t.tipo][t.rot][d] then m = m + 2 ^ d end end; SIM[m] = SIM[m] or {}; SIM[m][t.fijo and 'f' or 'g'] = ch end end
local function bit(m, d) return math.floor(m / 2 ^ d) % 2 == 1 end

local function tablero(p)
  local W, H = p.w, p.h; local m, t = {}, {}
  local function id(x, y) return (y - 1) * W + x end
  local function libre(x, y) return x >= 1 and y >= 1 and x <= W and y <= H end
  for i = 1, W * H do m[i] = 0 end
  local fu = {}
  for _, f in ipairs(p.f) do t[id(f[1], f[2])] = 'F'; fu[#fu + 1] = f end
  local hs = {}
  for k = 1, #p.p do local x, y, bien; for _ = 1, 200 do x, y = R(W), R(H); bien = not t[id(x, y)]
      if p.lados then bien = bien and ((k % 2 == 1 and x < (W + 1) / 2 - 1) or (k % 2 == 0 and x > (W + 1) / 2 + 1)) end
      for _, h in ipairs(hs) do if math.abs(h[1] - x) + math.abs(h[2] - y) < 3 then bien = false end end
      for _, f in ipairs(fu) do if math.abs(f[1] - x) + math.abs(f[2] - y) < 3 then bien = false end end
      if bien then break end end
    if not bien then return end; hs[k] = { x, y }; t[id(x, y)] = p.p:sub(k, k) end
  for _ = 1, p.rocas or 0 do local i = R(W * H); if not t[i] then t[i] = '#' end end
  for k = 1, #hs do                       -- del huerto al árbol ya hecho, por casillas libres
    local dist, de, cola = {}, {}, {}
    local ini = id(hs[k][1], hs[k][2]); dist[ini] = 0; cola[1] = ini; local fin
    while #cola > 0 do local b = 1; for i = 2, #cola do if dist[cola[i]] < dist[cola[b]] then b = i end end
      local c = table.remove(cola, b)
      if c ~= ini and (t[c] == 'F' or m[c] > 0) then fin = c; break end
      local x, y = (c - 1) % W + 1, math.floor((c - 1) / W) + 1
      for d = 0, 3 do local a, e = x + J.DX[d], y + J.DY[d]; if libre(a, e) then local v = id(a, e)
        local grado = 0; for q = 0, 3 do if bit(m[v], q) then grado = grado + 1 end end
        if (not t[v] or (t[v] == 'F' and c ~= ini)) and grado < 3 then local g = dist[c] + 1 + R() * 2.2; if not dist[v] or g < dist[v] then dist[v] = g; de[v] = { c, d }; cola[#cola + 1] = v end end end end end
    if not fin then return end
    local c = fin; while c ~= ini do local q = de[c]; m[c] = m[c] + 2 ^ ((q[2] + 2) % 4); m[q[1]] = m[q[1]] + 2 ^ q[2]; c = q[1] end
  end
  local s = {}
  for i = 1, W * H do s[i] = t[i] or (m[i] > 0 and (SIM[m[i]] and SIM[m[i]].g)) or '.'; if m[i] > 0 and not t[i] and not SIM[m[i]] then return end end
  -- alternar: una te pasa a curva, y solo puede servir a un lado cada vez
  local alt = 0
  local ts = {}; for i = 1, W * H do local l = J.LETRA[s[i]]; if l and l.tipo == 'te' then ts[#ts + 1] = i end end
  while alt < (p.alt or 0) do if #ts == 0 then return end; local i = table.remove(ts, R(#ts)); local r = J.LETRA[s[i]].rot; s[i] = ({ '└', '┘' })[R(2)]; if r == 1 then s[i] = ({ '└', '┌' })[R(2)] elseif r == 2 then s[i] = ({ '┌', '┐' })[R(2)] elseif r == 3 then s[i] = ({ '┐', '┘' })[R(2)] end; alt = alt + 1 end
  local n, nc = 0, 0
  for _ = 1, 400 do if nc >= (p.comp or 0) then break end; local i = R(W * H); if s[i] == '│' then s[i] = 'H'; nc = nc + 1 elseif s[i] == '─' then s[i] = '='; nc = nc + 1 end end
  if nc < (p.comp or 0) then return end
  for i = 1, W * H do local l = J.LETRA[s[i]]; if l and not l.fijo then if m[i] > 0 and SIM[m[i]] and R() < (p.fijos or 0) and l.tipo ~= 'te' and s[i] == SIM[m[i]].g then s[i] = SIM[m[i]].f else n = n + 1 end end end
  for i = 1, W * H do if s[i] == '.' and R() < (p.sen or 0) then s[i] = ({ '│', '└', '└', '├' })[R(4)] end end
  local filas = {}; for y = 1, H do filas[y] = table.concat(s, '', (y - 1) * W + 1, y * W) end
  return filas, n
end

function prueba(nv, ritmo, modo, solo)
  J.nueva(nv, modo or 'solo'); local t, e = 0, { ritmo, ritmo * .6 }
  local toques = 0
  while not J.fin and t < 400 do J.paso(1 / 60); t = t + 1 / 60; J.avisos = {}
    for j = 1, modo == 'equipo' and 2 or 1 do e[j] = e[j] - 1 / 60; if e[j] <= 0 then e[j] = ritmo
      if not (solo and J.dia) then local c = IA.piloto(j); if modo == 'equipo' and not J.dia then c = nil; for a = 1, 2 do local z = IA.piloto(a); if z and J.puede(j, z) and J.cas[z].tipo ~= 'fuente' then c = z end end
          if not c and j == 1 then local z1, z2 = IA.piloto(1), IA.piloto(2); if z1 == J.fuentes[1] and z2 == z1 then c = z1 end end end
        if c then J.toca(j, c); toques = toques + 1 end end end end end
  return J.fin, t, J.litros(), toques
end
if arg and arg[0] and arg[0]:find('genera') then
  local P = dofile('planes.lua')
  for i, p in ipairs(P) do local ok; if not arg[1] or arg[1] == 'n' .. i or tonumber(arg[1]) == i % 4 then
    for s = 1, 6000 do math.randomseed(i * 10007 + s); local f, n = tablero(p)
      if f and n >= p.n[1] and n <= p.n[2] then
        local nv = { m = f, q = p.q, topo = p.topo, sol = p.sol, seca = p.seca, n = p.nombre }; NV = p
        local r, t, l, tq = prueba(nv, p.ritmo or 1, p.modo); local bien = r == 'gana' and l < (p.max or 100)
        if bien and (p.alt or 0) > 0 then bien = prueba(nv, 1, p.modo, true) ~= 'gana' end
        if bien then print(('-- %d %s: %d giran, %.0f s, %d litros, %d toques'):format(i, p.nombre, n, t, l, tq)); print(('{%d} { n = "%s", q = %g,%s%s m = {\n    \'%s\' } },'):format(i, p.nombre, p.q, p.topo and ' topo = ' .. p.topo .. ',' or '', p.sol and ' sol = true,' or '', table.concat(f, "',\n    '"))); ok = true; break end end end
    if not ok then print('-- ' .. i .. ' SIN TABLERO') end end; io.stdout:flush() end
end
