-- Guion del recorrido (recorrido.lua): cronómetro, cuenta de movimientos enlazados y lo que el nivel pinta de propio.
local S = require 'sfx'
local K = require 'kit'
local SO = require 'soltura'
local L = require 'level'
local C = {names={}, scenes={}, triggers={}}
local floor, max, abs = math.floor, math.max, math.abs
function C.who(G, E, who) if who == 'MONTIEL' then return G.p end end

local function clock(t) return string.format('%d,%d s', floor(t), floor(t*10) % 10) end

C.on = {
  enlace = function(G, E, name, n) C.showT = 1.4; C.n = n; C.best = max(C.best or 0, n) end,
  door = function(G, E)
    if C.done then return true end
    C.done = true
    local t = C.t or 0
    local rec = not C.record or t < C.record
    if rec then C.record = t end
    S.play('fanfare', 0.6)
    E.note('Tiempo: '..clock(t)..(rec and '. Es tu mejor marca.' or '. Tu mejor marca: '..clock(C.record)..'.')..' Movimientos enlazados: '..(C.best or 0), 6)
    C.backT = 5
    return true
  end,
}
function C.setup(G, E)
  K.sheet('toldos')                                           -- la lona pintada del capítulo 4
  G.night = false; G.dusk = nil
  C.t, C.run, C.done, C.backT, C.best, C.n, C.showT, C.dir = 0, false, false, nil, 0, 0, 0, nil
  for _, z in ipairs(L.tapices or {}) do z.tear = nil end
end
function C.update(G, E, dt)
  local p = G.p
  C.showT = max(0, (C.showT or 0) - dt)
  if not G.rew then G.rewN = G.rewMax end; p.hp = p.maxhp      -- aquí caer no cuesta nada: vuelve atrás y se repite

  if not C.run and abs(p.vx) > 50 then C.run = true end
  if C.run and not C.done then C.t = C.t + dt end
  if C.backT then
    C.backT = C.backT - dt
    if C.backT <= 0 then                                      -- otra vez desde el principio
      G.cp = 1; G.respawn(true); G.snapCamera(); C.setup(G, E)
    end
  end
end

-- autómata: corre a la derecha y salta donde toca
function C.bot(G, I)
  local p = G.p
  local cx = p.x + p.w/2
  I.mx = 1; I.jump = true
  if cx > 9215 and cx < 9405 and p.y + p.h > 62 and not p.climb then
    -- entre los dos muros: sube corriendo por uno y salta al otro
    C.dir = C.dir or 1
    if p.hang then C.dir = 1; I.mx = p.hang.d; return true end
    I.mx = C.dir
    if p.ground then C.dir = 1; I.mx = 1; if cx > 9330 then I.jumpP = true end
    elseif p.vrun and p.vrun.t > 0.24 then I.jumpP = true; C.dir = -p.vrun.d end
    return true
  end
  if p.zip or p.shim then return true end
  if cx > 11240 and cx < 12330 and (p.ground or true) then      -- los toldos: se deja caer y apunta al centro del que tiene delante
    if p.ground then return true end
    local tx
    for _, z in ipairs(L.toldos) do if z.x + z.w > cx - 40 and not tx then tx = z.x + z.w/2 end end
    if p.y < 560 and cx > 12000 then tx = nil end               -- del último, al tejado
    if tx and p.vy > -200 then I.mx = cx < tx - 25 and 1 or (cx > tx + 25 and -1 or 0) end
    return true
  end
  if p.tap then
    if p.y > p.tap.z.y + p.tap.z.h - 230 then I.jumpP = true end
    return true
  end
  if p.wr then
    if p.wr.t > 0.8 or cx > p.wr.z.x + p.wr.z.w - 50 then I.jumpP = true end
  elseif p.bar then if p.bar.t > 0.05 then I.jumpP = true end
  elseif p.ground then
    local ok = false
    for _, s in ipairs(L.solids) do if cx+34 > s.x and cx+34 < s.x+s.w and abs(s.y-(p.y+p.h)) < 70 then ok = true end end
    if (p.support and (p.support.name == 'cuatro' or p.support.name == 'ocho')) then I.jumpP = nil                  -- se deja caer, para rodar
    elseif not ok or (p.support and p.support.name == 'tres' and cx > 4600) then I.jumpP = true end
  elseif p.vy > 250 and p.jumps > 0 and not p.vrun and not (cx > 4700 and cx < 5400) then
    local near = false                                         -- segundo salto solo si no hay nada donde agarrarse
    for _, b in ipairs(L.bars) do if b.x > cx-20 and b.x < cx+260 and b.y > p.y-60 then near = true end end
    for _, z in ipairs(L.tapices or {}) do if z.x+z.w > cx and z.x < cx+420 then near = true end end
    for _, z in ipairs(L.cornisas or {}) do if z[2] > cx and z[1] < cx+300 then near = true end end
    for _, s in ipairs(L.solids) do if cx+120 > s.x and cx < s.x+s.w and s.y >= p.y+p.h-6 and s.y < p.y+p.h+260 then near = true end end
    if not near then I.jumpP = true end
  end
  return true
end

---------------------------------------------------------------- dibujo propio
-- maromas tendidas entre edificios, de las que cuelgan las sogas: {x, y} de cada amarre y las sogas (L.bars) que lleva
local LINES = {
  {a={2960, 130}, b={4215, 110}, bars={3, 4, 5}},
  {a={6470, 150}, b={7190, 120}, bars={8, 9}},
  {a={7890, 60},  b={8345, 0},   bars={12}},
}
local WOOD = {0.36, 0.25, 0.16}

-- detrás de todo: las casas de cuya fachada salen los palos
function C.back(G, E, t, A)
  local lg = love.graphics
  local v = K.view
  K.shade, K.depth, K.haze = 0.74, 0.05, {0.2, 0.1, 0.24}
  for i, z in ipairs(L.casas or {}) do
    if z.x < v.x1 and z.x+z.w > v.x0 then K.house(z.x, z.y - 46 + 1500, z.w, 1500, 40 + i*7, i == 2 and 'plaster2' or 'plaster1') end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

local function outlined(font, txt, x, y, w, r, g, b, a)
  local lg = love.graphics
  lg.setFont(font); lg.setColor(0.04, 0.01, 0.08, 0.8*a); lg.printf(txt, x+1.5, y+2, w, 'center')
  lg.setColor(r, g, b, a); lg.printf(txt, x, y, w, 'center')
end

-- en el plano de juego: maromas y sogas, la viga, el tapiz y el cronómetro
function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  local function on(a, b) return b > x0 - 60 and a < x1 + 60 end
  K.shade, K.depth = 0.9, 0
  for _, ln in ipairs(LINES) do
    if on(ln.a[1], ln.b[1]) then
      local px, py = ln.a[1], ln.a[2]
      for _, k in ipairs(ln.bars) do
        local b = L.bars[k]
        local ay = b.y - SO.ROPE
        K.ropeLine(px, py, b.x, ay, 11, 0.8); px, py = b.x, ay
      end
      K.ropeLine(px, py, ln.b[1], ln.b[2], 11, 0.8)
    end
  end
  for _, z in ipairs(L.cornisas or {}) do                       -- la cornisa de la que se cuelga
    if on(z[1], z[2]) then
      lg.setColor(0.03, 0.02, 0.06, 0.4); lg.rectangle('fill', z[1] - 10, z[3] + 12, z[2] - z[1] + 20, 10)
      K.shade = 1.05; K.cornice(z[1] - 14, z[3] - 5, z[2] - z[1] + 28); K.shade = 0.9
    end
  end
  for _, z in ipairs(L.toldos or {}) do                         -- toldos de lona: se hunden y devuelven el salto
    if on(z.x - 60, z.x + z.w + 60) then
      local b = K.box and K.box.awning
      local k = (z.t or 0)/0.4
      local dip = k > 0 and math.sin(k*math.pi)*14*(k > 0.5 and 1 or -0.5) or 0
      if b then
        if not C.awnQ then local iw, ih = K.img.awning:getDimensions(); C.awnQ = lg.newQuad(b[1], b[2], b[3], b[4]*0.5, iw, ih) end
        local w = z.w + 34
        local sx = w/b[3]
        local x, y = z.x - 17, z.y - b[4]*0.2*sx
        K.ropeLine(x + 6, y + 6, x - 34, y - 78, 5, 0.9); K.ropeLine(x + w - 6, y + 6, x + w + 34, y - 78, 5, 0.9)
        lg.setColor(1, 1, 1); lg.draw(K.img.awning, C.awnQ, x, y + dip*0.4, 0, sx, sx*1.25*(1 + dip/90))
      else
        lg.setColor(0.72, 0.2, 0.16); lg.polygon('fill', z.x - 12, z.y, z.x + z.w + 12, z.y, z.x + z.w, z.y + 26 + dip, z.x, z.y + 26 + dip)
      end
    end
  end
  for _, z in ipairs(L.tiros or {}) do                          -- tirolina: dos postes y la maroma tensa; la espada va cruzada encima
    if on(z[1] - 40, z[3] + 40) then
      for q = 1, 3, 2 do
        local x, y = z[q], z[q+1]
        local base = q == 1 and 190 or 600
        K.fill('wood', x - 8, y - 14, 16, base - y + 14, WOOD, 0.95, x - 8, 0, 256)
        lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', x + 3, y - 14, 5, base - y + 14)
        lg.setColor(0.2, 0.15, 0.1); lg.circle('fill', x, y, 7)
      end
      K.ropeLine(z[1], z[2], z[3], z[4], 10, 1.05)
      local w = G.p.zip
      if w and w.z == z then
        local hx, hy = G.p.x + G.p.w/2, G.p.y - 24 - w.ey*math.max(0, 1 - w.t/0.1)
        local sl = math.atan2(z[4]-z[2], z[3]-z[1])
        lg.push(); lg.translate(hx, hy - 3); lg.rotate(sl - 1.35)
        lg.setColor(0.25, 0.25, 0.3); lg.setLineWidth(4); lg.line(-30, 0, 34, 0)
        lg.setColor(0.9, 0.93, 1); lg.setLineWidth(2.2); lg.line(-30, 0, 34, 0)
        lg.setColor(0.88, 0.66, 0.26); lg.circle('fill', -30, 0, 4.5)
        lg.pop()
      end
    end
  end
  for _, b in ipairs(L.bars or {}) do
    if b.rigid and on(b.x - 80, b.x + 80) then
      -- palo que sale de la fachada: el madero viene de la pared hacia fuera, con su jabalcón de hierro y su sombra
      local x, y = b.x, b.y
      lg.setColor(0.03, 0.02, 0.06, 0.4); lg.polygon('fill', x-34, y-2, x-6, y+16, x+20, y+16, x-8, y-2)
      lg.setColor(0.12, 0.1, 0.1); lg.setLineWidth(4); lg.line(x-30, y+26, x-8, y+6)
      lg.setColor(0.23, 0.15, 0.09); lg.polygon('fill', x-36, y-24, x-22, y-30, x+2, y-11, x-4, y+10, x-12, y+10)
      lg.setColor(0.4, 0.27, 0.15); lg.polygon('fill', x-36, y-24, x-22, y-30, x+2, y-11, x-10, y-8)
      lg.setColor(0.3, 0.2, 0.11); lg.circle('fill', x, y, 11.5)
      lg.setColor(0.62, 0.45, 0.26); lg.circle('fill', x, y, 9.5)
      lg.setColor(0.42, 0.29, 0.16); lg.setLineWidth(1.4); lg.circle('line', x, y, 6); lg.circle('line', x, y, 2.6)
      lg.setColor(1, 0.8, 0.55, 0.55); lg.arc('line', 'open', x, y, 10, -2.6, -0.9)
    elseif not b.rigid and on(b.x - 260, b.x + 260) then
      local ay = b.y - SO.ROPE
      local hx, hy = SO.tip(b)
      local th = b.th or 0
      lg.setColor(0.2, 0.15, 0.1); lg.circle('fill', b.x, ay, 7)                      -- el nudo en la maroma
      if not K.ropeLine(b.x, ay, hx, hy, 9, 1.1) then lg.setColor(0.62, 0.5, 0.32); lg.setLineWidth(6); lg.line(b.x, ay, hx, hy) end
      K.ropeLine(hx, hy, hx + 26*math.sin(th*0.6), hy + 26*math.cos(th*0.6), 9, 1.1)  -- el cabo suelto, con su nudo
      lg.setColor(0.42, 0.31, 0.18); lg.circle('fill', hx, hy, 7.5)
      lg.setColor(0.72, 0.58, 0.36); lg.circle('fill', hx-1.5, hy-1.5, 4)
    end
  end
  for _, s in ipairs(L.solids) do                               -- la viga: un madero de casa a casa
    if s.beam and on(s.x, s.x+s.w) then
      lg.setColor(0, 0, 0, 0.35); lg.rectangle('fill', s.x, s.y+s.h, s.w, 5)
      if not K.strip('plank', s.x-10, s.y, s.w+20, s.h, 0.95, 30) then K.fill('wood', s.x-10, s.y, s.w+20, s.h, WOOD, 1, s.x, s.y, 256) end
      lg.setColor(1, 0.8, 0.55, 0.5); lg.rectangle('fill', s.x-10, s.y, s.w+20, 1.6)
    end
  end
  for i, z in ipairs(L.tapices or {}) do                        -- el tapiz, y el rasgón que le deja la daga
    if on(z.x - 60, z.x + z.w + 60) then
      local zc = z.x + z.w/2
      K.banner(zc - 50, z.y - 24, 100, (z.h + 50)/1.3, 'cloth1', i*3)
      if z.tear then
        local a, b = z.tear[1], z.tear[2]
        local px, pw, py                                           -- a trozos: cada tramo es un cuadrilátero
        lg.setColor(0.07, 0.03, 0.05, 0.92)
        for y = a, b + 13, 14 do
          y = math.min(y, b)
          local wdt = math.max(0.6, math.min(5, (y-a)*0.06 + 1.5, (b-y)*0.3 + 0.6))
          local x = zc + math.sin(y*0.21)*2.2
          if px then lg.polygon('fill', px - pw, py, px + pw, py, x + wdt, y, x - wdt, y) end
          px, pw, py = x, wdt, y
        end
      end
    end
  end
  local p = G.p
  local x, y = p.x+p.w/2, p.y-50
  if C.run or C.done then outlined(A.fSmall, clock(C.t), x-100, y-26, 200, 1, 0.93, 0.82, 0.85) end
  if (C.showT or 0) > 0 and (C.n or 0) > 1 then outlined(A.fText, C.n..' seguidos', x-150, y-62, 300, 1, 0.86, 0.5, math.min(1, C.showT*2)) end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end
return C
