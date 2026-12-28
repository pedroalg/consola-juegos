-- Rivales de la máquina. Cada cierto tiempo eligen qué hacer (estrella, casa, robar, poder) y entre medias van hacia ello.
-- hab (0 a 1): lo rápido que deciden, lo que corren y las ganas y puntería para embestir.
return function(J)
  local sqrt, min, max, abs, azar = math.sqrt, math.min, math.max, math.abs, math.random
  local dist = J.dist

  local function decide(p, m)
    local h, n = p.hab, #p.cola
    local casa, dc = p.nido, dist(p, p.nido)
    if n > 0 and J.t < dc / 200 + 1.5 then m.que, m.o = 'casa', casa; return end
    local s = J.sombra
    if s and s.sale <= 0 and s.atur <= 0 and n >= 2 and dist(p, s) < 130 + 80 * h then
      if h > .55 and p.rec <= 0 and azar() < h * .5 then m.que, m.o = 'sombra', s else m.que, m.o = 'casa', casa end; return end
    local que, o, best = 'nada', nil, 0
    local function prueba(q, d, v) if v > best then que, o, best = q, d, v end end
    if n > 0 then prueba('casa', casa, (J.valor(p.cola) * (n >= m.tope and 3 or .55)) / (dc + 160)) end
    if n < J.MAXCOLA then for _, e in ipairs(J.est) do
      local d = dist(p, e); local v = (e.k == 'f' and 3 or 1.3 + n * .16) / (d + 70)
      for _, q in ipairs(J.jug) do if q ~= p and dist(q, e) < d * .7 then v = v * (1 - .5 * h) end end
      if e.cae > .3 then v = v * .7 end; prueba('estrella', e, v * (1 + (azar() - .5) * (1 - h) * 1.2)) end end
    for _, e in ipairs(J.pod) do prueba('poder', e, 2.4 / (dist(p, e) + 80)) end
    if p.rec < .5 then for _, q in ipairs(J.jug) do if q.lado ~= p.lado and #q.cola >= 2 and q.inv <= 0 and q.escudo <= 0 and not J.enNido(q) then
      local d = dist(p, q); if d < 150 + 330 * h then prueba('robar', q, J.valor(q.cola) * (.12 + h * .42) / (d + 110)) end end end end
    m.que, m.o = que, o
  end

  return function(p, dt)
    local m = p.ia; local h = p.hab
    if not m then m = { t = 0, tope = 3 + azar(0, 2) + math.floor(h * 2.5), x = 0, y = 0, ux = p.x, uy = p.y, tq = 0, lado = 1, esq = 0 }; p.ia = m end
    m.t = m.t - dt
    if m.t <= 0 or (m.que == 'estrella' and m.o.k == nil) then m.t = .5 - .33 * h + azar() * .15; decide(p, m) end
    local o = m.o; if not o then return { x = 0, y = 0 } end
    local tx, ty = o.x, o.y
    local c = { x = 0, y = 0 }
    if m.que == 'robar' then                                                 -- apunta a la cola si es larga; si no, al cuerpo adelantándose
      if #o.cola == 0 or J.enNido(o) then m.t = 0
      elseif #o.cola >= 3 then tx, ty = J.puntoCola(o, 1 + math.floor(#o.cola / 3)) else local d = dist(p, o); tx, ty = o.x + o.vx * d / 700, o.y + o.vy * d / 700 end
    end
    local x, y = tx - p.x, ty - p.y; local d = max(1, sqrt(x * x + y * y)); x, y = x / d, y / d
    if p.rec <= 0 then
      if (m.que == 'robar' and d < 165 or m.que == 'sombra' and d < 150) and azar() < dt * (2 + 14 * h) then c.imp = true
      elseif m.que == 'casa' and #p.cola >= 3 and d > 240 and azar() < dt * h * .9 then c.imp = true end
    end
    -- rodea lo que haya en medio
    local rx, ry = 0, 0
    local function evita(q, r, f)
      local ox, oy = q.x - p.x, q.y - p.y; local a = ox * x + oy * y
      if a > -r and a < min(d + 10, 130 + r) then
        local lat = ox * -y + oy * x; local m2 = r + J.R + 12
        if abs(lat) < m2 then local s = lat > 0 and -1 or 1; local g = (1 - abs(lat) / m2) * (f or 1.5) * (1 - max(0, a) / (150 + r)) + .35; rx, ry = rx + -y * s * g, ry + x * s * g end
      end
    end
    for _, q in ipairs(J.arena.obs) do evita(q, q.r) end
    for _, q in ipairs(J.geis) do if q.est > 0 and azar() < .3 + h then evita(q, 60, 2.2); if dist(q, p) < 75 then local e = max(1, dist(q, p)); rx, ry = rx + (p.x - q.x) / e * 2, ry + (p.y - q.y) / e * 2 end end end
    for _, q in ipairs(J.arena.portales or {}) do evita(q, 26) end
    local s = J.sombra; if s and s.sale <= 0 and s.atur <= 0 and #p.cola > 0 and m.que ~= 'sombra' then evita(s, 70, 2) end
    x, y = x + rx, y + ry; d = max(.01, sqrt(x * x + y * y)); x, y = x / d, y / d
    -- atascado: un rato de lado
    m.tq = m.tq + dt
    if m.tq > .5 then if (p.x - m.ux) ^ 2 + (p.y - m.uy) ^ 2 < 200 and p.atur <= 0 then m.esq = .35; m.lado = -m.lado; m.t = 0 end; m.ux, m.uy, m.tq = p.x, p.y, 0 end
    if m.esq > 0 then m.esq = m.esq - dt; x, y = -y * m.lado, x * m.lado end
    local k = 1 - math.exp(-(7 + 8 * h) * dt); m.x, m.y = m.x + (x - m.x) * k, m.y + (y - m.y) * k
    local v = .74 + .26 * h; c.x, c.y = m.x * v, m.y * v
    if J.arena.hielo and h > .3 then c.x, c.y = c.x - p.vx / 900 * h, c.y - p.vy / 900 * h end
    return c
  end
end
