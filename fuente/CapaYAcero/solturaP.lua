-- Lo que se ve de la soltura (soltura.lua): casas del fondo, maromas y sogas, palos, tirolina, toldos, cornisa, viga y tapiz.
-- Lo usan los capítulos que ponen L.soltura: P.back detrás de todo y P.draw en el plano de juego.
--   L.maromas = {{a={x, y}, b={x, y}, bars={índices de L.bars}}}: la maroma tendida de la que cuelgan esas sogas
--   L.casas   = {{x, y, w, h}}: casas del fondo de cuya fachada salen los palos (solo decorado)
local K = require 'kit'
local SO = require 'soltura'
local L = require 'level'
local P = {}
local WOOD = {0.36, 0.25, 0.16}
function P.setup()
  if L.toldos then K.sheet('toldos') end                      -- la lona pintada del capítulo 4
  for _, z in ipairs(L.tapices or {}) do z.tear = nil end
  for _, b in ipairs(L.bars or {}) do b.th, b.om = nil, nil end
  P.awnQ = nil
end

-- detrás de todo: las casas de cuya fachada salen los palos
function P.back(G)
  local lg = love.graphics
  local v = K.view
  K.shade, K.depth, K.haze = 0.74, 0.05, {0.2, 0.1, 0.24}
  for i, z in ipairs(L.casas or {}) do
    if z.x < v.x1 and z.x+z.w > v.x0 then K.house(z.x, z.y - 46 + 1500, z.w, 1500, 40 + i*7, i == 2 and 'plaster2' or 'plaster1') end
  end
  lg.setColor(1, 1, 1); lg.setLineWidth(1)
end

-- en el plano de juego
function P.draw(G, x0, x1)
  local lg = love.graphics
  local function on(a, b) return b > x0 - 60 and a < x1 + 60 end
  K.shade, K.depth = 0.9, 0
  for _, ln in ipairs(L.maromas or {}) do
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
        if not P.awnQ then local iw, ih = K.img.awning:getDimensions(); P.awnQ = lg.newQuad(b[1], b[2], b[3], b[4]*0.5, iw, ih) end
        local w = z.w + 34
        local sx = w/b[3]
        local x, y = z.x - 17, z.y - b[4]*0.2*sx
        K.ropeLine(x + 6, y + 6, x - 34, y - 78, 5, 0.9); K.ropeLine(x + w - 6, y + 6, x + w + 34, y - 78, 5, 0.9)
        lg.setColor(1, 1, 1); lg.draw(K.img.awning, P.awnQ, x, y + dip*0.4, 0, sx, sx*1.25*(1 + dip/90))
      else
        lg.setColor(0.72, 0.2, 0.16); lg.polygon('fill', z.x - 12, z.y, z.x + z.w + 12, z.y, z.x + z.w, z.y + 26 + dip, z.x, z.y + 26 + dip)
      end
    end
  end
  for _, z in ipairs(L.tiros or {}) do                          -- tirolina: dos postes y la maroma tensa; la espada va cruzada encima
    if on(z[1] - 40, z[3] + 40) then
      for q = 1, z.wall and 0 or 3, 2 do
        local x, y = z[q], z[q+1]
        local base = q == 1 and (z.b0 or y + 78) or (z.b1 or y + 160)
        K.fill('wood', x - 8, y - 14, 16, base - y + 14, WOOD, 0.95, x - 8, 0, 256)
        lg.setColor(0, 0, 0, 0.3); lg.rectangle('fill', x + 3, y - 14, 5, base - y + 14)
        lg.setColor(0.2, 0.15, 0.1); lg.circle('fill', x, y, 7)
      end
      if z.wall then for q = 1, 3, 2 do lg.setColor(0.1, 0.09, 0.1); lg.circle('fill', z[q], z[q+1], 8); lg.setColor(0.45, 0.42, 0.4); lg.setLineWidth(2.5); lg.circle('line', z[q], z[q+1], 6) end end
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
  lg.setColor(1, 1, 1); lg.setLineWidth(1); K.shade, K.depth = 1, 0
end
return P
