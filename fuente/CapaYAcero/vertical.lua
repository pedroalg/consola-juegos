-- Menús con el móvil de pie: una columna con letra y botones de tamaño de dedo, dentro del área segura.
-- La partida sigue en su franja apaisada; esto cubre la portada, la página de misión, la pausa y el final.
-- main.lua pregunta V.on(estado) y, si vale, dibuja con V.draw y reparte los toques con V.hit.
local V = {}
local E = require 'escena'
local K = require 'kit'
local D = require 'dos'
local N = require 'niveles'
local L = require 'level'
local lg = love.graphics
local min, max, floor, sin = math.min, math.max, math.floor, math.sin

local TF, RM, IT = 'font/TorreFarfan.ttf', 'font/IMFeENrm28P.ttf', 'font/IMFeENit28P.ttf'
local CREMA, ORO, SEPIA, ROJO = {1, 0.93, 0.82}, {1, 0.86, 0.5}, {0.22, 0.13, 0.08}, {0.56, 0.13, 0.1}
local fonts = {}
local zones = {}                                   -- botones de la pantalla que se ve: {x, y, w, h, acción}
local w, h, u, cx, top, bot                        -- ventana, tamaño de un punto, centro y límites seguros

local function font(kind, size)
  size = max(8, floor(size*u + 0.5))
  local key = kind..size
  if not fonts[key] then
    if kind == 'it' then fonts[key] = lg.newFont(IT, size)
    else fonts[key] = lg.newFont(TF, size); fonts[key]:setFallbacks(lg.newFont(RM, size)) end
  end
  return fonts[key]
end
-- el mayor tamaño (hasta size) con el que el texto cabe en una línea de ancho wmax
local function fit(kind, size, txt, wmax)
  local f = font(kind, size)
  local tw = f:getWidth(txt)
  return tw > wmax and font(kind, size*wmax/tw*0.98) or f
end
local function put(f, s, x, y, tw, align, c, a, shadow)
  lg.setFont(f)
  if shadow then lg.setColor(0.04, 0.01, 0.08, 0.85*(a or 1)); lg.printf(s, x + 1.5*u, y + 2*u, tw, align) end
  lg.setColor(c[1], c[2], c[3], a or 1); lg.printf(s, x, y, tw, align)
end
local function lines(f, s, tw) local _, l = f:getWrap(s, tw); return #l*f:getHeight() end

local function measure()
  w, h = lg.getDimensions()
  local sx, sy, sw, sh = 0, 0, w, h
  if love.window.getSafeArea then sx, sy, sw, sh = love.window.getSafeArea() end
  u = min(sw/402, sh/660)
  cx, top, bot = sx + sw/2, sy, sy + sh
end

function V.on(st)
  local ww, hh = lg.getDimensions()
  if hh <= ww*1.15 then return false end
  if st == 'title' or st == 'pause' or st == 'end' then return true end
  local s = st == 'scene' and E.cur and E.cur.steps[E.cur.i]
  return s and s.brief and true or false
end

function V.hit(x, y)
  for _, z in ipairs(zones) do if x >= z[1] and x <= z[1]+z[3] and y >= z[2] and y <= z[2]+z[4] then return z[5] end end
end

local function button(txt, y, bw, act, strong)
  local bh, x = 54*u, cx - bw/2
  lg.setColor(0.02, 0.01, 0.04, 0.5); lg.rectangle('fill', x + 2*u, y + 3*u, bw, bh, 9*u, 9*u)
  if strong then lg.setColor(0.93, 0.85, 0.66) else lg.setColor(0.13, 0.07, 0.14, 0.92) end
  lg.rectangle('fill', x, y, bw, bh, 9*u, 9*u)
  if strong then lg.setColor(0.45, 0.28, 0.12) else lg.setColor(0.9, 0.7, 0.3, 0.8) end
  lg.setLineWidth(1.6*u); lg.rectangle('line', x + 3*u, y + 3*u, bw - 6*u, bh - 6*u, 7*u, 7*u)
  local f = fit('tf', 23, txt, bw - 28*u)
  put(f, txt, x, y + (bh - f:getHeight())/2, bw, 'center', strong and SEPIA or CREMA)
  zones[#zones+1] = {x, y, bw, bh, act}
  return y + bh
end

local function ornament(y, ow)
  local r = 5*u
  lg.setColor(0.9, 0.7, 0.3); lg.setLineWidth(1.3*u)
  lg.line(cx - ow/2, y, cx - 10*u, y); lg.line(cx + 10*u, y, cx + ow/2, y)
  lg.polygon('fill', cx, y - r, cx + r*0.8, y, cx, y + r, cx - r*0.8, y)
end

local function veil(a) lg.setColor(0.04, 0.01, 0.08, a); lg.rectangle('fill', 0, 0, w, h) end

local function arrow(dir, x, y, on, t)
  local r = 27*u
  lg.setColor(0.13, 0.07, 0.14, on and 0.92 or 0.4); lg.circle('fill', x, y, r)
  lg.setColor(0.9, 0.7, 0.3, on and 0.8 or 0.2); lg.setLineWidth(1.6*u); lg.circle('line', x, y, r - 2*u)
  lg.setColor(ORO[1], ORO[2], ORO[3], on and 0.75 + 0.25*sin(t*4) or 0.2)
  lg.polygon('fill', x + dir*10*u, y, x - dir*6*u, y - 10*u, x - dir*6*u, y + 10*u)
  if on then zones[#zones+1] = {x - r*1.15, y - r*1.15, r*2.3, r*2.3, dir < 0 and 'prev' or 'next'} end
end

local artQ
local function title(A, t)
  lg.setColor(0.05, 0.02, 0.06); lg.rectangle('fill', 0, 0, w, h)
  local my = bot - 216*u                                    -- aquí empieza el menú
  local ty = top + 56*u                                     -- deja libre la esquina del botón de la Consola
  if A.keyArt then
    -- media lámina, la del espadachín; arriba se funde con el cielo oscuro y abajo, con el menú
    local iw, ih = A.keyArt:getDimensions()
    artQ = artQ or lg.newQuad(iw*0.485, 0, iw*0.515, ih, iw, ih)
    local s = w/(iw*0.515)
    local y = max(top + 90*u, min(my + 46*u - ih*s, h))
    lg.setColor(1, 1, 1)
    lg.draw(A.keyArt, artQ, 0, y, 0, s, s)
    lg.setColor(0.09, 0.07, 0.19); lg.rectangle('fill', 0, 0, w, y + 1)
    lg.draw(A.gradUp, 0, y + ih*s*0.4, 0, w/A.gradUp:getWidth(), -ih*s*0.4/A.gradUp:getHeight())
    lg.setColor(0.05, 0.02, 0.06); lg.rectangle('fill', 0, y + ih*s - 1, w, h)
    lg.draw(A.gradUp, 0, y + ih*s*0.62, 0, w/A.gradUp:getWidth(), ih*s*0.385/A.gradUp:getHeight())
  end
  local colW = 362*u
  local f1, f2 = font('tf', 25), fit('tf', 62, 'DE LAS SOMBRAS', colW)
  put(f1, 'EL CAPITÁN', cx - colW/2, ty, colW, 'center', CREMA, 1, true)
  put(f2, 'DE LAS SOMBRAS', cx - colW/2 - 20*u, ty + f1:getHeight()*0.95, colW + 40*u, 'center', ORO, 1, true)

  ornament(my, 260*u)
  local a = N.list[L.index]
  local over = L.sala and (L.sub or 'para probar las peleas') or (L.epilogue and 'Epílogo' or (L.story and 'Capítulo ' or 'Escenario ')..L.num)
  local tw = 252*u
  local fo, fn = fit('it', 19, over, tw), fit('tf', 27, a.name, tw)
  put(fo, over, cx - tw/2, my + 16*u, tw, 'center', CREMA, 0.85, true)
  put(fn, a.name, cx - tw/2, my + 16*u + font('it', 19):getHeight() + (font('tf', 27):getHeight() - fn:getHeight())/2, tw, 'center', ORO, 1, true)
  arrow(-1, cx - 158*u, my + 45*u, L.index > 1, t); arrow(1, cx + 158*u, my + 45*u, L.index < #N.list, t)
  -- por dónde va uno en la lista
  local gap = 15*u
  for i = 1, #N.list do
    local x = cx + (i - (#N.list + 1)/2)*gap
    if i == L.index then lg.setColor(ORO); lg.circle('fill', x, my + 90*u, 4*u) else lg.setColor(1, 0.93, 0.82, 0.35); lg.circle('fill', x, my + 90*u, 2.6*u) end
  end
  button('Jugar', my + 112*u, 300*u, 'go', true)
  put(font('it', 14), require('version'), cx - colW/2, bot - 34*u, colW, 'center', CREMA, 0.6)
end

local function pause(ui)
  veil(0.8)
  local tw = 350*u
  local x = cx - tw/2
  local rows
  if ui.mode == 'kb' then
    rows = {{'Moverse', 'flechas o A / D'}, {'Saltar', 'Espacio o Z'}, {'Espada', 'X'}, {'Carrera', 'C'}, {'Parada', 'V'}, {'Golpe de capa', 'V dos veces'}, {'Silenciar', 'M'}}
  elseif ui.mode == 'pad' then
    rows = {{'Moverse', 'stick o cruceta'}, {'Saltar', 'A'}, {'Espada', 'X'}, {'Carrera', 'B'}, {'Parada', 'Y'}, {'Golpe de capa', 'Y dos veces'}}
  else
    rows = {{'Moverse', 'flechas'}, {'Doble salto', 'SALTO dos veces'}, {'Salto de muro', 'SALTO junto al muro'}, {'Golpe fuerte', 'ESPADA mantenida'}, {'Golpe de capa', 'PARADA dos veces'}}
  end
  local fb, fl, fr, fs = font('tf', 46), font('tf', 20), font('it', 20), font('it', 17)
  local note = D.on and 'La Urraca: A salta, X pincha con la daga, SELECT la deja' or 'Segundo jugador: pulsa Y en su mando y lleva a la Urraca'
  local rowH = 33*u
  local total = fb:getHeight() + 30*u + #rows*rowH + 14*u + lines(fs, note, tw) + 26*u + 54*u + 14*u + 54*u
  local y = max(top + 52*u, (top + bot - total)/2)
  put(fb, 'PAUSA', x, y, tw, 'center', ORO, 1, true); y = y + fb:getHeight() + 8*u
  ornament(y, 220*u); y = y + 22*u
  for _, r in ipairs(rows) do
    put(fl, r[1], x, y, tw, 'left', CREMA); put(fr, r[2], x, y + fl:getBaseline() - fr:getBaseline(), tw, 'right', ORO)
    y = y + rowH
  end
  y = y + 14*u
  put(fs, note, x, y, tw, 'center', CREMA, 0.75); y = y + lines(fs, note, tw) + 26*u
  y = button('Seguir', y, 300*u, 'go', true) + 14*u
  button('Salir a la portada', y, 300*u, 'exit')
end

local function finish(G)
  veil(min(0.82, G.endT*1.2))
  local a = max(0, min(1, G.endT - 0.3))
  local tw = 340*u
  local x = cx - tw/2
  local s = floor(G.t)
  local rows = {{'Doblones', G.gold..' de '..G.goldMax}, {'Tiempo', string.format('%d:%02d', floor(s/60), s % 60)}}
  if E.story and #E.names > 0 then local k, n = E.count(); rows[3] = {'Nombres', k..' de '..n} end
  local head = L.epilogue and 'Fin' or L.story and 'Fin del capítulo '..L.num or 'Fin del escenario'
  local fb, fl, fr, ft = fit('tf', 44, head, tw), font('tf', 24), font('it', 24), font('it', 22)
  local outro = L.outro or 'Continuará…'
  local total = fb:getHeight() + 38*u + #rows*40*u + 14*u + lines(ft, outro, tw) + 34*u + 54*u
  local y = (top + bot - total)/2
  put(fb, head, x, y, tw, 'center', ORO, a, true); y = y + fb:getHeight() + 10*u
  ornament(y, 220*u); y = y + 28*u
  for _, r in ipairs(rows) do put(fl, r[1], x, y, tw, 'left', CREMA, a); put(fr, r[2], x, y + fl:getBaseline() - fr:getBaseline(), tw, 'right', ORO, a); y = y + 40*u end
  y = y + 14*u
  put(ft, outro, x, y, tw, 'center', CREMA, a); y = y + lines(ft, outro, tw) + 34*u
  if G.endT > 1.5 then button('Seguir', y, 300*u, 'go', true) end
end

-- la página de libro, ahora de pie: cabecera, capítulo, letra capital, texto, objetivo
local function brief(t)
  local c = E.cur
  local B = c.steps[c.i].brief
  local a = min(1, c.t*3)
  if E.paperImg == nil then local ok, im = pcall(lg.newImage, 'img/papel.jpg'); E.paperImg = ok and im or false end
  veil(0.8*a)
  local pw = 382*u
  local x, tw = cx - pw/2, pw - 60*u
  local tx = x + 30*u
  local where = require('niveles').chapter(B.chapter)..'  ·  '..B.place
  local fc, ft, fo = fit('tf', 16, where, tw), fit('tf', 34, B.title, tw), font('it', 21)
  local headH = K.box and K.box.head and 300*u*K.box.head[4]/K.box.head[3] or 0
  local cap, rest = B.text:sub(1, 1), B.text:sub(2)
  local capW, room = 78*u, bot - top - 52*u - 90*u
  local f, first, others, size, body, ph
  size = 21
  repeat                                                    -- si no cabe, letra algo menor
    f = font('tf', size)
    local lh, line = f:getHeight()*1.06, ''
    local capN = math.ceil(capW/lh)
    first, others = {}, {}
    local function push() local q = #first < capN and first or others; q[#q+1] = line end
    for word in rest:gmatch('%S+') do
      local try = line == '' and word or line..' '..word
      if f:getWidth(try) > (#first < capN and tw - capW - 6*u or tw) and line ~= '' then push(); line = word else line = try end
    end
    if line ~= '' then push() end
    body = max(capW + 4*u, #first*lh) + #others*lh
    ph = 26*u + headH + 14*u + fc:getHeight() + ft:getHeight() + 42*u + body + 18*u + lines(fo, 'Lo que buscas: '..B.goal, tw) + 30*u
    size = size - 1
  until ph <= room or size < 14
  local y = max(top + 52*u, (top + bot - ph - 80*u)/2)
  lg.setColor(0, 0, 0, 0.5*a); lg.rectangle('fill', x + 4*u, y + 5*u, pw, ph, 3*u, 3*u)
  if E.paperImg then
    local iw, ih = E.paperImg:getDimensions()
    lg.setColor(1, 1, 1, a); lg.draw(E.paperImg, x + pw, y, math.pi/2, ph/iw, pw/ih)
  else lg.setColor(0.91, 0.84, 0.66, a); lg.rectangle('fill', x, y, pw, ph) end
  local ink = 0.88*a
  y = y + 26*u
  K.icon('head', cx, y, 300*u, nil, ink, 0, 0.5, 0); y = y + headH + 14*u
  put(fc, where, tx, y, tw, 'center', ROJO, a); y = y + fc:getHeight()
  put(ft, B.title, tx, y, tw, 'center', SEPIA, a); y = y + ft:getHeight() + 20*u
  K.icon('rule', cx, y, 210*u, nil, ink); y = y + 22*u
  local mx, mc = tx + capW/2 - 3*u, y + capW/2
  local fcap = font('tf', 60)
  local lx, ly = mx - fcap:getWidth(cap)/2, mc - fcap:getHeight()/2
  lg.setFont(fcap)
  if K.icon('initial', mx, mc, capW - 6*u, nil, ink) then
    lg.setColor(0.93, 0.87, 0.7, a)
    for i = 0, 7 do lg.print(cap, lx + math.cos(i*math.pi/4)*2.2*u, ly + sin(i*math.pi/4)*2.2*u) end
  end
  lg.setColor(ROJO[1], ROJO[2], ROJO[3], a); lg.print(cap, lx, ly)
  lg.setFont(f); lg.setColor(SEPIA[1], SEPIA[2], SEPIA[3], a)
  local lh = f:getHeight()*1.06
  for i, l in ipairs(first) do lg.print(l, tx + capW + 4*u, y + (i-1)*lh) end
  lg.setColor(ROJO[1], ROJO[2], ROJO[3], a); lg.print('o que sabes:', tx + capW + 4*u, y); lg.setColor(SEPIA[1], SEPIA[2], SEPIA[3], a)
  local y2 = y + max(capW + 4*u, #first*lh)
  for i, l in ipairs(others) do lg.print(l, tx, y2 + (i-1)*lh) end
  y = y + body + 18*u
  put(fo, 'Lo que buscas: '..B.goal, tx, y, tw, 'center', ROJO, a); y = y + lines(fo, 'Lo que buscas: '..B.goal, tw) + 30*u
  if c.t > 0.6 then button('Empezar', y + 18*u, 300*u, 'go', true) end
end

function V.draw(G, ui, t, A)
  measure()
  zones = {}
  if G.st == 'title' then title(A, t)
  elseif G.st == 'pause' then pause(ui)
  elseif G.st == 'end' then finish(G)
  else brief(t) end
  lg.setColor(1, 1, 1)
end

return V
