-- Niveles por salas (laberintos): lo que comparten El laberinto de prueba y los capítulos rehechos así (2.79).
--  M.carve(L): L.rooms = {{nombre, x0, y0, x1, y1, ...}} son los huecos (el suelo de una sala es su y1); calcula L.solids (todo lo
--    demás, kind='none' y mass=true: los pinta el guion), añade L.extra (rejas, repisas, pilares) y deja L.lips (filos de suelo)
--    y L.roofs (filos de techo), ambos {x0, x1, y}.
--  M.room(L, x, y): la sala donde cae ese punto.
--  M.bot(C, G, I, ruta): autómata por puntos de paso. C.wp es el punto en curso y C.bt su memoria (el guion los pone a 1 y {}).
--    {x, y}: andar hasta x (y = suelo de llegada) · up={hueco, lado}: subir por un hueco agarrándose al borde de ese lado
--    down=x: dejarse caer por ahí · hop=x: salto recto a la repisa de encima · from=x: saltar desde ahí hasta el punto
--    chim=lado, cx=: trepar entre dos muros · toldo=x: rebotar en el toldo · hit=id: tajo a esa palanca · wait=bandera: quieto
--    hasta que se cumpla · retry=n: si la reja de losa se cierra, vuelve al punto n. TRAZA=1 y DEPURA=1 lo cuentan.
--  M.track(G): llamar cada fotograma (guarda hacia dónde va cada cuchilla, para el autómata).
local M = {}
local abs, min, max = math.abs, math.min, math.max

function M.room(L, x, y)
  for _, r in ipairs(L.rooms) do if r[1] ~= '' and x >= r[2] and x <= r[4] and y >= r[3] and y <= r[5] then return r end end
end
function M.join(...) local o = {}; for _, t in ipairs{...} do for _, w in ipairs(t) do local c = {}; for k, v in pairs(w) do c[k] = v end; o[#o+1] = c end end return o end
function M.track(G) for _, tr in ipairs(G.L.traps or {}) do if tr.kind == 'pendulum' then tr.ptx2 = tr.ptx1; tr.ptx1 = tr.tx; tr.ptx = tr.ptx2 end end end

function M.carve(L)
  L.top = L.top or 0
  local xs, ys, sx, sy = {0, L.width}, {L.top or 0, L.height}, {}, {}
  for _, r in ipairs(L.rooms) do xs[#xs+1] = r[2]; xs[#xs+1] = r[4]; ys[#ys+1] = r[3]; ys[#ys+1] = r[5] end
  local function uniq(t) table.sort(t); local o = {}; for _, v in ipairs(t) do if o[#o] ~= v then o[#o+1] = v end end return o end
  xs, ys = uniq(xs), uniq(ys)
  local function empty(i, j)
    local x, y = (xs[i] + xs[i+1])/2, (ys[j] + ys[j+1])/2
    for _, r in ipairs(L.rooms) do if x > r[2] and x < r[4] and y > r[3] and y < r[5] then return true end end
    return false
  end
  local S, open, lips, roofs = {}, {}, {}, {}
  for j = 1, #ys - 1 do
    local i, runs = 1, {}
    while i < #xs do
      if empty(i, j) then i = i + 1
      else
        local i0 = i
        while i < #xs and not empty(i, j) do i = i + 1 end
        runs[#runs+1] = {xs[i0], xs[i]}
      end
    end
    -- cada tramo macizo se une al de la franja de arriba si ocupa lo mismo
    local now = {}
    for _, r in ipairs(runs) do
      local key = r[1]..':'..r[2]
      local s = open[key]
      if s then s.h = ys[j+1] - s.y else s = {x=r[1], y=ys[j], w=r[2] - r[1], h=ys[j+1] - ys[j], kind='none', gris=true, mass=true}; S[#S+1] = s end
      now[key] = s
    end
    open = now
    -- bordes de suelo (para el filo claro): macizo con hueco encima
    if j > 1 then for i = 1, #xs - 1 do
      if not empty(i, j) and empty(i, j-1) then lips[#lips+1] = {xs[i], xs[i+1], ys[j]} end
      if empty(i, j) and not empty(i, j-1) then roofs[#roofs+1] = {xs[i], xs[i+1], ys[j]} end
    end end
  end
  S[#S+1] = {x=-300, y=L.top - 200, w=300, h=L.height - L.top + 400, kind='none'}; S[#S+1] = {x=L.width, y=L.top - 200, w=300, h=L.height - L.top + 400, kind='none'}
  for _, s in ipairs(L.extra or {}) do S[#S+1] = s end
  L.solids, L.lips, L.roofs = S, lips, roofs
end

function M.bot(C, G, I, R)
  local p, L = G.p, G.L
  local w = R[C.wp]
  I.mx = 0; I.jump = true; I.jumpP = nil
  if p.dead or not w then return true end
  local cx, feet = p.x + p.w/2, p.y + p.h
  local ty = w.y
  local b = C.bt
  if b.wp ~= C.wp then b.wp = C.wp; b.ph = nil; b.dn = nil; if os.getenv('TRAZA') then print(string.format('  t=%.1f punto %d (x=%d y=%d) vida=%d', G.t, C.wp, cx, feet, p.hp)) end end
  local function at(x, y) for _, s in ipairs(L.solids) do if not s.gone and x >= s.x and x < s.x + s.w and y >= s.y and y < s.y + s.h then return s end end end
  local function below(x, d) for k = 0, d, 20 do if at(x, feet + 4 + k) then return true end end end
  local here = p.ground and abs(feet - ty) < 4
  if os.getenv('DEPURA') and b.hp ~= p.hp then print(string.format('    VIDA %s -> %s en x=%d pies=%d t=%.1f', tostring(b.hp), tostring(p.hp), cx, feet, G.t)); b.hp = p.hp end
  if os.getenv('DEPURA') then b.dt = (b.dt or 0) + 1; if b.dt % 30 == 0 then print(string.format('    t=%.2f wp=%d x=%d pies=%d vy=%d suelo=%s ph=%s %s%s%s%s', G.t, C.wp, cx, feet, p.vy, tostring(p.ground), tostring(b.ph), p.hang and 'hang ' or '', p.bar and 'bar ' or '', p.vrun and 'vrun ' or '', p.shim and 'shim ' or '')) end end
  -- llegada
  if here and not w.hit and not w.wait and (abs(cx - w.x) < 26 or w.chim or w.up) then C.wp = C.wp + 1; return true end
  if w.hit then
    local lv; for _, l in ipairs(L.levers) do if l.id == w.hit then lv = l end end
    if G.flags[w.hit] then C.wp = C.wp + 1; return true end
    if abs(cx - (lv.x - 50)) > 10 then I.mx = cx < lv.x - 50 and 1 or -1 else p.face = 1; b.atk = (b.atk or 0) - 1/120; if b.atk <= 0 then I.atkP = true; b.atk = 0.25 end end
    return true
  end
  -- colgado de algo: seguir
  if p.hang then I.mx = p.hang.d; return true end
  local dir = w.x > cx and 1 or -1
  if p.zip or p.tap then I.mx = dir; return true end
  if p.shim then I.mx = dir; return true end
  if p.bar then I.mx = dir; if p.bar.t > 0.05 then I.jumpP = true end; return true end
  -- pelea: como el autómata general
  local near
  for _, e in ipairs(G.enemies) do
    local d = e.x + e.w/2 - cx
    if e.state ~= 'dead' and e.state ~= 'kneel' and abs(d) < (e.kind == 'halberd' and 190 or 150) and abs(e.y + e.h - feet) < 100 then near = e; break end
  end
  if near and p.ground then
    local d = near.x + near.w/2 - cx
    I.mx = abs(d) > 90 and (d > 0 and 1 or -1) or 0
    if near.state == 'windup' and near.wind and near.t > near.wind - 0.1 then I.parryP = true; I.mx = 0
    elseif near.state ~= 'strike' then
      b.atk = (b.atk or 0) - 1/120
      if b.atk <= 0 then I.atkP = true; b.atk = 0.16; if I.mx == 0 then p.face = d > 0 and 1 or -1 end end
    end
    return true
  end
  if w.wait then                                        -- quieto en x hasta que se cumpla la bandera (si hay pelea, pelea)
    if G.flags[w.wait] then C.wp = C.wp + 1; return true end
    if abs(cx - w.x) > 8 then I.mx = (cx < w.x and 1 or -1)*(abs(cx - w.x) < 40 and 0.5 or 1) end
    return true
  end
  -- trepar entre dos muros
  if w.chim and not here then
    if p.ground then
      b.dir = w.chim
      if abs(cx - w.cx) > 12 then I.mx = cx < w.cx and 1 or -1 else I.mx = w.chim; I.jumpP = true end
    else
      I.mx = b.dir or w.chim
      if p.vrun then I.mx = p.vrun.d; if p.vrun.t > 0.24 then I.jumpP = true; b.dir = -p.vrun.d end end
    end
    return true
  end
  -- subir por un hueco
  if w.up and not here then
    local hx, d = w.up[1], w.up[2]
    if p.ground then
      b.ph = nil
      if abs(cx - hx) > 6 then I.mx = cx < hx and 1 or -1; if abs(cx - hx) < 40 then I.mx = I.mx*0.5 end elseif abs(p.vx) > 60 then I.mx = 0 else I.jumpP = true; b.ph = 1 end
    else
      if b.ph == 1 and p.vy > -80 and p.jumps > 0 then I.jumpP = true; b.ph = 2 end
      if p.y < ty + 36 then I.mx = d elseif abs(cx - hx) > 10 then I.mx = cx < hx and 0.5 or -0.5 end
    end
    return true
  end
  -- salto recto a la repisa de encima
  if w.hop and not here then
    if p.ground then if abs(cx - w.hop) > 8 then I.mx = cx < w.hop and 1 or -1; if abs(cx - w.hop) < 40 then I.mx = I.mx*0.5 end else I.jumpP = true end end
    return true
  end
  -- salto desde un sitio hasta el punto (repisas en zigzag, poyos)
  if w.from and not here then
    if p.ground then
      if abs(cx - w.from) > 8 then I.mx = cx < w.from and 1 or -1; if abs(cx - w.from) < 40 then I.mx = I.mx*0.5 end
      else I.mx = w.x > cx and 1 or -1; I.jumpP = true end
    else
      I.mx = cx < w.x - 12 and 1 or (cx > w.x + 12 and -1 or 0)
      if p.vy > -60 and p.jumps > 0 and feet > ty + 2 then I.jumpP = true end
    end
    return true
  end
  -- rebotar en el toldo y caer en el balcón
  if w.toldo and not here then
    local d = w.toldo > cx and 1 or -1
    if p.ground then
      b.ph = nil
      local sx = w.toldo - d*190
      if abs(cx - sx) > 14 and (sx - cx)*d > 0 then I.mx = d elseif abs(cx - sx) > 14 then I.mx = -d else I.mx = d; I.jumpP = true end
    else
      if p.vy < -1000 then b.ph = 2 end
      if b.ph == 2 then
        I.mx = cx < w.x - 10 and 1 or (cx > w.x + 10 and -1 or 0)
        if p.vy > -60 and p.jumps > 0 and feet > ty then I.jumpP = true end
      else I.mx = cx < w.toldo - 20 and 1 or (cx > w.toldo + 20 and -1 or 0) end
    end
    return true
  end
  local tx = w.x
  if w.down and not p.ground and p.vy > 300 and abs(cx - w.down) < 100 then b.dn = true end
  if w.down and not here and not b.dn then tx = w.down end
  dir = tx > cx and 1 or -1
  I.mx = dir
  if not p.ground then
    if w.down and b.dn then I.mx = 0 end
    if p.vy > 100 and p.jumps > 0 and not w.down and feet > ty - 40 and not below(cx, 300) then I.jumpP = true end   -- se queda corto sobre un hueco
    return true
  end
  -- cuchillas: esperar a que la hoja pase al otro lado y se aleje
  for _, tr in ipairs(L.traps) do
    if tr.kind == 'pendulum' and tr.tx and abs(tr.y + 230 - feet) < 10 then
      local a = (tr.x - cx)*dir
      local away = (tr.tx - tr.x)*dir > 30 and (tr.tx - (tr.ptx or tr.tx))*dir > 0
      if a > 40 and a < 150 and not away then I.mx = 0 end
    end
  end
  if I.mx == 0 then return true end
  -- reja de losa cerrada delante: a pisar la losa otra vez
  if w.retry then
    local g = at(cx + dir*30, feet - 40)
    if g and g.kind == 'gate' then C.wp = w.retry; return true end
  end
  for _, h in ipairs(L.hazards) do if abs(h.y + h.h - feet) < 6 and (dir > 0 and h.x - cx < 64 and h.x + h.w > cx or dir < 0 and cx - h.x - h.w < 64 and h.x < cx) then I.jumpP = true end end
  if ty < feet + 5 and not at(cx + dir*30, feet + 6) and not (w.down and not b.dn and abs(cx - w.down) < 220) then I.jumpP = true end
  return true
end

return M
