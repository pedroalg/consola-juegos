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
    for _, s in ipairs(L.solids) do if cx+120 > s.x and cx < s.x+s.w and s.y >= p.y+p.h-6 and s.y < p.y+p.h+260 then near = true end end
    if not near then I.jumpP = true end
  end
  return true
end

---------------------------------------------------------------- dibujo propio
-- maromas tendidas entre edificios, de las que cuelgan las sogas: {x, y} de cada amarre y las sogas (L.bars) que lleva
local LINES = {
  {a={2960, 130}, b={4215, 110}, bars={1, 2, 3}},
  {a={6470, 150}, b={7190, 120}, bars={4, 5}},
  {a={7890, 60},  b={8345, 0},   bars={6}},
}
local WOOD = {0.36, 0.25, 0.16}

-- detrás de todo: las casas claras por cuya fachada se corre, y la sombra de Montiel sobre ellas
function C.back(G, E, t, A)
  local lg = love.graphics
  local v = K.view
  K.shade, K.depth, K.haze = 0.74, 0.05, {0.2, 0.1, 0.24}
  for i, z in ipairs(L.runwalls or {}) do
    if z.x < v.x1 and z.x+z.w > v.x0 then K.house(z.x, z.y - 46 + 1500, z.w, 1500, 40 + i*7, i == 2 and 'plaster2' or 'plaster1') end
  end
  if G.p.wr then
    lg.push(); lg.translate(13, 17); A.fighter(G.p, 'flat', {0.05, 0.03, 0.1, 0.45}); lg.pop()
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
  for _, b in ipairs(L.bars or {}) do
    if on(b.x - 260, b.x + 260) then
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
