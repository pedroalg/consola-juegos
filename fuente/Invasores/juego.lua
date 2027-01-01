-- La partida: naves, enemigos, disparos y jefe. No dibuja ni suena; deja avisos en J.avisos para que lo hagan otros.
-- Campo de 1280x720. Paso fijo de 1/60 s con J.paso(control).
local J = { W = 1280, H = 720 }
local sin, cos, abs, min, max, floor, pi, sqrt, atan2 = math.sin, math.cos, math.abs, math.min, math.max, math.floor, math.pi, math.sqrt, math.atan2
local DT = 1/60
local rnd = love.math.random

-- Lo que sabe hacer cada letra. Cada mundo elige cuáles usa y les pone nombre, tamaño y color (niveles.lua).
--   anim: 1 tentáculos, 2 alas. cada: segundos entre ataques propios; especial: qué hace entonces (ver ESPECIAL).
local PAPEL = {
  m = { vida = 1, r = 30, ancho = 84, pts = 10, anim = 1 },
  r = { vida = 1, r = 32, ancho = 118, pts = 20, anim = 2, pica = true },
  c = { vida = 1, escudo = 3, r = 34, ancho = 98, pts = 40 },
  e = { vida = 2, r = 31, ancho = 88, pts = 20, gira = true, cria = true },
  i = { vida = 1, r = 19, ancho = 48, pts = 10 },
  n = { vida = 4, r = 34, ancho = 88, pts = 50, anim = 1, cada = 3.6, especial = 'abanico' },
  p = { n = 'pez', vida = 1, r = 36, ancho = 92, pts = 200, color = { 1, .82, .3 }, anim = 2 },
  x = { vida = 2, r = 32, ancho = 84, pts = 30, gira = true, revienta = true },                  -- mina viva
  f = { vida = 2, r = 31, ancho = 66, pts = 50, anim = 1, pica = true, fantasma = true },          -- a ratos no se le puede dar
  k = { vida = 3, r = 30, ancho = 60, pts = 40, anim = 1, cada = 3, especial = 'hielo' },          -- deja caer carámbanos
  s = { vida = 2, r = 30, ancho = 70, pts = 50, cada = 3.4, especial = 'apunta' },                 -- tiro rápido a la nave
  q = { vida = 7, r = 42, ancho = 112, pts = 120, cada = 4.6, especial = 'crias' },                -- suelta crías
  l = { vida = 5, r = 36, ancho = 92, pts = 80, rayo = true },                                     -- rayo hacia abajo
}
J.TIPOS, J.M, J.TOPE, J.SUELO, J.OJO = {}, nil, 3, 1, -32
function J.mundo(m)
  if J.M == m then return end; J.M = m; J.TIPOS = {}; J.TOPE, J.SUELO = m.tope, max(1, m.tope-3); J.OJO = m.jefe.ojo
  m.criaturas.p = m.criaturas.p or {}
  for k, c in pairs(m.criaturas) do local t = { n = k }; for a, v in pairs(PAPEL[k]) do t[a] = v end; for a, v in pairs(c) do t[a] = v end
    if k ~= 'p' and k ~= 'i' then t.vida = t.vida*m.dureza end; J.TIPOS[k] = t end
end
J.YNAVE = 640
J.MEJORAS = { 'doble', 'laser', 'misil', 'escudo', 'bomba', 'vida' }

local function avisa(t, x, y, a, b) J.avisos[#J.avisos+1] = { t = t, x = x, y = y, a = a, b = b } end
local function blanco(x)                             -- la nave en pie más cercana
  local q, d; for _, n in ipairs(J.naves) do if not n.caida and (not d or abs(n.x-x) < d) then q, d = n, abs(n.x-x) end end
  return q or J.naves[1]
end
local function alguna()                              -- una nave en pie al azar
  local l = {}; for _, n in ipairs(J.naves) do if not n.caida then l[#l+1] = n end end
  return l[#l > 1 and rnd(#l) or 1] or J.naves[1]
end
local function nuevoId() J.nid = J.nid%3200+1; return J.nid end
local function idBala() J.nb = J.nb%30000+1; return J.nb end
local function quita(l, i) l[i] = l[#l]; l[#l] = nil end

---------------------------------------------------------------- formaciones
local EXTRA = { m = .5, r = .5, e = 1, n = 2 }                        -- a dobles aguantan más y vienen más
local function filasDobles(td)
  local l = {}; for i, f in ipairs(td.filas) do l[i] = f end
  if td.mov == 'circulo' or td.mov == 'serpiente' then l[#l] = l[#l]..'mmm' elseif #l < 4 then table.insert(l, 1, (l[#l]:gsub('[^ mr]', 'm'))) end
  return l
end
local function nuevaTanda()
  J.tanda = J.tanda+1
  local td = J.tandas[J.tanda]; if not td then return end
  local f = { mov = td.mov, t = 0, ox = 0, oy = 0, dir = 1, k = 0 }; J.forma = f
  local n = 0
  for fila, s in ipairs(J.duo and filasDobles(td) or td.filas) do
    local L = #s
    local puestos = 0; if td.mov == 'circulo' then for _ in s:gmatch('%S') do puestos = puestos+1 end end
    local iz = 0
    for c = 1, L do
      local k = s:sub(c, c)
      if k ~= ' ' then
        local tp = J.TIPOS[k]
        local es = tp.escudo and tp.escudo+(J.duo and 2 or 0) or 0
        local e = { id = nuevoId(), k = k, tp = tp, vida = tp.vida+(J.duo and (EXTRA[k] or 1)*J.M.dureza or 0), esc = es, escMax = es, x = -200, y = -200, st = 'entra', golpe = 0, fase = rnd()*6.28, ang = 0, tn = 2+rnd()*2.5, tr = 9 }
        if td.mov == 'circulo' then e.rad = fila*95+(fila > 1 and 15 or -10); e.a0 = iz/puestos*2*pi; e.giro = fila%2 == 0 and -1 or 1; iz = iz+1
        elseif td.mov == 'serpiente' then e.ord = n
        else e.fila = fila; e.sx = (c-(L+1)/2)*min(96, 900/L); e.sy = 112+(fila-1)*82 end
        local lado = td.entra == 'izq' and -1 or td.entra == 'der' and 1 or td.entra == 'ambos' and (c <= L/2 and -1 or 1) or 0
        e.lado = lado; e.tt = -.35-n*.075; n = n+1
        if lado == 0 then e.p0 = { 640+(c-(L+1)/2)*30, -90 }; e.p1 = { 640-(c-(L+1)/2)*150, 420 }
        else e.p0 = { 640+lado*760, 420 }; e.p1 = { 640-lado*420, 520 } end
        J.enemigos[#J.enemigos+1] = e
      end
    end
  end
  avisa('tanda', 640, 200, J.tanda, #J.tandas)
end
local function puesto(e)                             -- sitio de cada uno en la formación ahora mismo
  local f = J.forma
  if f.mov == 'circulo' then
    local a = e.a0+f.t*.75*e.giro; local r = e.rad*(1+.16*sin(f.t*1.1))
    return 640+f.ox+cos(a)*r*1.45, 235+f.oy+sin(a)*r*.62
  elseif f.mov == 'onda' then return 640+e.sx+sin(f.t*.8)*130, e.sy+f.oy+sin(f.t*2+e.sx/130)*26
  elseif f.mov == 'pinza' then local s = e.sx < 0 and -1 or 1; return 640+e.sx+s*(60+cos(f.t*.95)*95), e.sy+f.oy+s*sin(f.t*1.3)*24 end
  if f.mov == 'serpiente' then local a = f.t*.62-e.ord*.17; return 640+sin(a)*480, 205+f.oy+sin(a*2.3)*100 end      -- en fila, siguiendo al primero
  if f.mov == 'cruce' then return 640+e.sx*.82+sin(f.t*.75)*(e.fila%2 == 0 and -185 or 185), e.sy+f.oy end        -- filas que se cruzan
  return 640+e.sx+f.ox, e.sy+f.oy
end
local function mueveForma()
  local f, vivos = J.forma, #J.enemigos
  if not f then return end
  f.t = f.t+DT
  local x0, x1, yb = 1e9, -1e9, 0
  for _, e in ipairs(J.enemigos) do if e.sx or e.rad or e.ord then local x, y = puesto(e); x0, x1, yb = min(x0, x), max(x1, x), max(yb, y) end end
  local baja = yb < 440                               -- nunca llegan a la nave: a esa altura se quedan y atacan más
  J.apuro = not baja
  if f.mov == 'marcha' then
    local v = 55+110*(1-min(1, vivos/24))
    if f.t > 2 then f.ox = f.ox+f.dir*v*DT end
    if (f.dir > 0 and x1 > J.W-70) or (f.dir < 0 and x0 < 70) then f.dir = -f.dir; if baja then f.k = f.k+24 end end
    f.oy = min(f.k, f.oy+90*DT)
  elseif baja and f.t > 3 then f.oy = f.oy+(f.mov == 'circulo' and 4 or 6)*DT end
  if f.mov == 'circulo' then f.ox = sin(f.t*.5)*170 end
end

---------------------------------------------------------------- daños y premios
local function bala(x, y, vx, vy, r, tipo) if #J.balas < 260 then J.balas[#J.balas+1] = { id = idBala(), x = x, y = y, vx = vx, vy = vy, r = r or 9, tipo = tipo or 'gota', t = 0 } end end
local CAE = { espina = 420, hielo = 520 }               -- balas que aceleran hacia abajo
function J.mueveBala(b, dt)                           -- true si ya ha salido del campo
  b.t = b.t+dt; local a = CAE[b.tipo]; if a then b.vy = b.vy+a*dt end
  b.x, b.y = b.x+b.vx*dt, b.y+b.vy*dt; return b.y > J.H+30 or b.x < -30 or b.x > J.W+30 or b.y < -60
end
local function sueltaMejora(x, y, fija)
  local n, bolsa = alguna(), {}
  local function mete(q, p) for _ = 1, p do bolsa[#bolsa+1] = q end end
  mete('doble', n.arma == 'doble' and n.nivel >= J.TOPE and 0 or 5); mete('laser', n.arma == 'laser' and n.nivel >= J.TOPE and 0 or 4)
  mete('misil', n.misiles >= 2 and 0 or 4); mete('escudo', n.escudo and 0 or 4); mete('bomba', n.bombas >= 3 and 0 or 3)
  mete('vida', n.vidas < 3 and 3 or 0)
  J.mejoras[#J.mejoras+1] = { id = nuevoId(), q = fija or #bolsa > 0 and bolsa[rnd(#bolsa)] or 'bomba', x = max(60, min(J.W-60, x)), y = y, t = 0 }
end
J.sueltaMejora = sueltaMejora
local function puntos(p, x, y, n) p = p*n.mult; n.puntos = n.puntos+p; avisa('puntos', x, y, p) end
local function matar(i, n)
  local e = J.enemigos[i]; quita(J.enemigos, i)
  puntos(e.tp.pts, e.x, e.y, n); avisa('muere', e.x, e.y, e.tp, e.k)
  n.racha = n.racha+1; n.muertos = n.muertos+1
  local m = min(5, 1+floor(n.racha/12)); if m > n.mult then n.mult = m; avisa('mult', e.x, e.y, m) end
  if e.tp.revienta then J.explotan[#J.explotan+1] = { x = e.x, y = e.y, n = n } end
  if e.tp.cria then for s = -1, 1, 2 do
    J.enemigos[#J.enemigos+1] = { id = nuevoId(), k = 'i', tp = J.TIPOS.i, vida = 1, esc = 0, escMax = 0, x = e.x+s*18, y = e.y, st = 'cae', vx = s*190, vy = -170, golpe = 0, fase = 0, ang = 0 }
  end end
  J.hasta = J.hasta-1
  if e.k == 'p' then sueltaMejora(e.x, e.y) elseif J.hasta <= 0 then J.hasta = 9+rnd(0, 4); sueltaMejora(e.x, e.y) end
end
local function danaEnemigo(i, d, n)                     -- devuelve true si muere
  local e = J.enemigos[i]; e.tr = 0
  if J.eco then e.golpe = 1; avisa(e.esc > 0 and 'coraza' or 'toque', e.x, e.y, e.tp.color); return false end  -- la invitada solo lo pinta
  if e.esc > 0 then e.esc = max(0, e.esc-d); e.golpe = 1; avisa(e.esc == 0 and 'rompe' or 'coraza', e.x, e.y); return false end
  e.vida = e.vida-d; e.golpe = 1
  if e.vida <= 0 then matar(i, n); return true end
  avisa('toque', e.x, e.y, e.tp.color); return false
end
local function quedanNaves() for _, n in ipairs(J.naves) do if not n.caida then return true end end end
local function herir(n)
  if n.inv > 0 or n.caida or J.fin then return end
  n.racha, n.mult = 0, 1
  if n.escudo then n.escudo = false; n.inv = 1.2; avisa('sinescudo', n.x, J.YNAVE, n.i); return end
  n.vidas = n.vidas-1; n.golpes = n.golpes+1; n.inv = 2.4
  n.nivel = max(J.SUELO, n.nivel-1); if n.misiles > 0 and n.nivel == 1 then n.misiles = n.misiles-1 end
  avisa('herido', n.x, J.YNAVE, n.i)
  J.limpia = J.limpia or {}; J.limpia[#J.limpia+1] = n.x  -- las balas cercanas se borran al final del paso
  if n.vidas <= 0 then
    n.caida = true; J.rescate = 5; avisa('caida', n.x, J.YNAVE, n.i)
    if not quedanNaves() then J.fin = 'perdido'; J.tfin = 0; avisa('perdido', n.x, J.YNAVE) end
  end
end
J.herir = herir
-- qué está tocando a una nave ahora mismo. A dobles por red, cada consola lo mira para la suya.
function J.espectro(e) return e.tp.fantasma and (J.t+e.id*.7)%4.2 > 2.5 end      -- sale igual en las dos consolas: solo depende del reloj
function J.rayoDe(e)                                 -- nil, 'carga' o 'fuego'
  if not (e.tp.rayo and e.act) then return end
  local c = (J.t+e.id*1.37)%5.6; return c > 5 and 'fuego' or c > 4.1 and 'carga' or nil
end
function J.toca(n)
  if n.inv > 0 or n.caida or J.fin then return end
  for i, b in ipairs(J.balas) do if (b.x-n.x)^2+(b.y-J.YNAVE)^2 < (b.r+17)^2 then return 'bala', i end end
  for i, e in ipairs(J.enemigos) do
    if (e.x-n.x)^2+(e.y-J.YNAVE)^2 < (e.tp.r+20)^2 and not J.espectro(e) then return 'enemigo', i end
    if abs(e.x-n.x) < 27 and J.rayoDe(e) == 'fuego' then return 'rayo' end end
  local b = J.jefe; if not b or b.muere then return end
  if b.at and (b.at.q == 'rayo' or b.at.q == 'barrido') and b.at.on and abs(n.x-b.at.x) < 46 then return 'rayo' end
  if b.y > 400 and abs(n.x-b.x) < 180 then return 'pinza' end
  for _, p in ipairs(b.pinzas) do if p.vida > 0 and abs(p.x-n.x) < 74 and p.y > 510 then return 'pinza' end end
end
function J.golpeRemoto(n, id, ib)                        -- la otra consola avisa de que le han dado (y con qué criatura o bala)
  if n.inv > .4 or n.caida or J.fin then return end
  n.inv = 0; herir(n); for i, e in ipairs(J.enemigos) do if e.id == id then matar(i, n) break end end
  for i, b in ipairs(J.balas) do if b.id == ib then quita(J.balas, i) break end end
end
local function coge(m, n)
  local q = m.q
  if q == 'doble' or q == 'laser' then
    if n.arma == q then n.nivel = max(n.nivel, min(J.TOPE, n.nivel+1)) else n.arma = q; n.nivel = max(q == 'doble' and 2 or 1, n.nivel) end
  elseif q == 'misil' then n.misiles = min(2, n.misiles+1)
  elseif q == 'escudo' then n.escudo = true
  elseif q == 'bomba' then n.bombas = min(3, n.bombas+1)
  elseif q == 'vida' then n.vidas = min(5, n.vidas+1)
  elseif q == 'rescate' then for _, o in ipairs(J.naves) do if o.caida then
      o.caida = false; o.vidas = 2; o.inv = 3; o.escudo = true; o.arma = 'doble'; o.nivel = max(2, o.nivel); if not o.remota then o.x = max(60, min(J.W-60, n.x+(n.x < 640 and 130 or -130))) end; avisa('vuelve', o.x, J.YNAVE, o.i) end end end
  n.puntos = n.puntos+50; avisa('mejora', m.x, m.y, q)
end

---------------------------------------------------------------- corales (se rompen de verdad, por píxeles)
local function coralEn(x, y)
  for _, c in ipairs(J.corales) do
    if x > c.x and x < c.x+c.w and y > c.y and y < c.y+c.h then
      local px, py = floor((x-c.x)/c.w*c.iw), floor((y-c.y)/c.h*c.ih)
      local _, _, _, a = c.datos:getPixel(min(c.iw-1, px), min(c.ih-1, py))
      if a > .4 then return c, px, py end
    end
  end
end
local function muerde(c, px, py, r)
  local R = r*c.iw/c.w
  for y = max(0, floor(py-R)), min(c.ih-1, floor(py+R)) do for x = max(0, floor(px-R)), min(c.iw-1, floor(px+R)) do
    local d = sqrt((x-px)^2+(y-py)^2)/R*(1+.28*sin(atan2(y-py, x-px)*5+px))
    if d < 1 then c.datos:setPixel(x, y, 0, 0, 0, 0)
    elseif d < 1.25 then local a, b, g, al = c.datos:getPixel(x, y); c.datos:setPixel(x, y, a*.55, b*.5, g*.55, al) end
  end end
  c.sucio = true
end
local function rompe(c, px, py, r) muerde(c, px, py, r); avisa('muerde', c.i, px, py, r) end
function J.muerde(i, px, py, r) local c = J.corales[i]; if c then muerde(c, px, py, r) end end

---------------------------------------------------------------- jefes (cada mundo tiene el suyo; sus ataques, en niveles.lua)
local RO = 56                                         -- radio en el que cuenta el ojo; su altura es J.OJO
function J.vidaJefe() local v = J.M.jefe; return v.vida*(J.duo and 1.95 or 1), v.pinza*(J.duo and 1.7 or 1) end
local function nuevoJefe()
  local v, vp = J.vidaJefe()
  J.jefe = { x = 640, y = -260, t = 0, vida = v, max = v, fase = 1, golpe = 0, at = nil, espera = 2.4, n = 0, pinzas = {} }
  for i, s in ipairs{ -1, 1 } do J.jefe.pinzas[i] = { s = s, vida = vp, max = vp, x = 640+s*330, y = -200, golpe = 0, st = 'quieta', t = 0 } end
  avisa('rugido', 640, 200)
end
local function abanico(x, y, n, abre, v, tipo, dir) dir = dir or pi/2; for i = 1, n do local a = dir+(i-(n+1)/2)*abre; bala(x, y, cos(a)*v, sin(a)*v, 10, tipo) end end
local function mueveJefe()
  local b = J.jefe; if not b.obj or b.obj.caida then b.obj = alguna() end; local n = b.obj
  b.t = b.t+DT; b.golpe = max(0, b.golpe-DT*8)
  if b.muere then
    b.muere = b.muere+DT; b.y = b.y+14*DT; b.boom = (b.boom or 0)-DT
    if b.boom <= 0 then b.boom = .13; avisa('estalla', b.x+rnd(-280, 280), b.y+rnd(-140, 140)) end
    if b.muere > 3 then avisa('bomba', b.x, b.y); J.jefe = nil end
    return
  end
  local fase = b.vida > b.max*.66 and 1 or b.vida > b.max*.33 and 2 or 3
  if fase ~= b.fase then b.fase = fase; b.at = nil; b.espera = 1.6; avisa('rugido', b.x, b.y); sueltaMejora(b.x, b.y+120, not J.duo and not n.escudo and 'escudo' or nil); J.balas = {}
    if J.M.jefe.rebrota then local _, vp = J.vidaJefe(); for _, p in ipairs(b.pinzas) do if p.vida <= 0 then p.vida = vp*.6; p.x, p.y, p.st, p.t = b.x, b.y, 'quieta', 0 end end end
  end
  local baja = b.at and b.at.q == 'embestida' and b.at.t > 1 and b.at.t < 1.9
  if not baja then b.y = b.y+(228+sin(b.t*1.3)*12-b.y)*min(1, DT*(b.y > 260 and 3.2 or 1.6)) end
  local quieta = b.at and (b.at.q == 'rayo' or b.at.q == 'barrido' or b.at.q == 'espiral' or b.at.q == 'anillo')
  if not quieta then b.mov = (b.mov or 0)+DT*(.45+.12*b.fase) end
  if b.at and b.at.q == 'embestida' then b.x = b.x+(b.at.x-b.x)*min(1, DT*5) else b.x = b.x+(640+sin(b.mov or 0)*175-b.x)*min(1, DT*2) end
  local yb = b.y+70
  if not b.at then
    b.espera = b.espera-DT
    if b.espera <= 0 then
      b.obj = alguna(); n = b.obj; b.n = b.n+1; local l = J.M.jefe.ataques[b.fase]; local q = l[(b.n-1)%#l+1]
      if q == 'zarpazo' then
        local p; for _, v in ipairs(b.pinzas) do if v.vida > 0 and v.st == 'quieta' and (not p or abs(v.x-n.x) < abs(p.x-n.x)) then p = v end end
        if p then p.st = 'apunta'; p.t = 0; p.dx = max(90, min(J.W-90, n.x)); avisa('picado', p.x, p.y) else q = 'abanico' end
      end
      b.at = { q = q, t = 0, k = 0 }
      if q == 'embestida' then b.at.x = max(200, min(J.W-200, n.x)); avisa('picado', b.x, b.y) end
    end
  else
    local a = b.at; a.t = a.t+DT; local acaba = false
    if a.q == 'abanico' then
      if a.t > .5+a.k*.8 then a.k = a.k+1; abanico(b.x, yb, a.k%2 == 0 and 6 or 7, .3, 215+20*b.fase); avisa('tiro', b.x, yb); acaba = a.k >= 2+b.fase end
    elseif a.q == 'cria' then
      if a.t > .4+a.k*.3 then a.k = a.k+1; local s = a.k%2 == 0 and 1 or -1
        local k = J.M.jefe.crias:sub(b.fase, b.fase); local tp = J.TIPOS[k]
        J.enemigos[#J.enemigos+1] = { id = nuevoId(), k = k, tp = tp, vida = 1, esc = 0, escMax = 0, x = b.x+s*200, y = b.y+60, st = 'pica', vx = s*320, vy = -60, golpe = 0, fase = rnd()*6, ang = 0, suelto = true }
        avisa('tiro', b.x+s*200, b.y+60); acaba = a.k >= 4 end
    elseif a.q == 'espiral' then
      if a.t > .6+a.k*.12 then a.k = a.k+1; for s = 1, b.fase do local g = a.k*.23*(J.M.jefe.doble and a.k%16 > 7 and -1 or 1)+s*2*pi/b.fase; bala(b.x, b.y+J.OJO, cos(g)*165, sin(g)*165, 9, 'tinta') end
        if a.k%4 == 0 then avisa('tiro', b.x, b.y) end; acaba = a.k >= 26+6*b.fase end
    elseif a.q == 'rayo' then                        -- 1,3 s avisando y 2,4 s de rayo que persigue despacio
      if not a.x then a.x = n.x; avisa('carga', b.x, b.y) end
      if a.t < 1 then a.x = a.x+(n.x-a.x)*min(1, DT*3)
      elseif a.t > 1.3 then
        if not a.on then a.on = true; avisa('rayo', a.x, 400) end
        local d = n.x-a.x; a.x = a.x+max(-150, min(150, d*3))*DT
        acaba = a.t > 3.7
      end
    elseif a.q == 'zarpazo' then acaba = a.t > 1.4
    elseif a.q == 'barrido' then                     -- sale del borde más cercano a la nave y la empuja hasta pasar el centro
      if not a.x then a.s = n.x < 640 and 1 or -1; a.x = a.s > 0 and 10 or 1270; avisa('carga', b.x, b.y) end
      if a.t > 1.3 then if not a.on then a.on = true; avisa('rayo', a.x, 400) end; a.x = a.x+a.s*(270+20*b.fase)*DT; acaba = (a.x-640)*a.s > 150 end
    elseif a.q == 'cortina' then                     -- filas enteras con un hueco que se va moviendo
      if a.t > .6+a.k*1.05 then a.k = a.k+1; a.h = max(200, min(J.W-200, (a.h or n.x)+rnd(-270, 270)))
        for x = 40, J.W-40, 80 do if abs(x-a.h) > 125 then bala(x, -20, 0, 225, 9, J.M.jefe.bala) end end; avisa('tiro', b.x, b.y); acaba = a.k >= 3+b.fase end
    elseif a.q == 'anillo' then
      if a.t > .6+a.k*.95 then a.k = a.k+1; local m = 22+2*b.fase; for i = 1, m do local g = (i+(a.k%2)*.5)*2*pi/m; bala(b.x, b.y+J.OJO, cos(g)*185, sin(g)*185, 9, J.M.jefe.bala) end
        avisa('tiro', b.x, b.y); acaba = a.k >= 2+b.fase end
    elseif a.q == 'granizo' then                     -- caen desde arriba, uno siempre encima de la nave
      if a.t > .5+a.k*.75 then a.k = a.k+1; for i = 1, 4+b.fase do local x = i == 1 and n.x or rnd(40, J.W-40); if i == 1 or abs(x-n.x) > 90 then bala(x, -20-rnd(0, 30), 0, 30, 11, 'hielo') end end
        avisa('hielo', b.x, b.y); acaba = a.k >= 3+b.fase end
    elseif a.q == 'minas' then
      if a.t > .4+a.k*.4 then a.k = a.k+1; local tp = J.TIPOS.x
        J.enemigos[#J.enemigos+1] = { id = nuevoId(), k = 'x', tp = tp, vida = tp.vida*.6, esc = 0, escMax = 0, x = b.x+rnd(-200, 200), y = b.y+70, st = 'cae', vx = rnd(-260, 260), vy = -120, golpe = 0, fase = rnd()*6, ang = 0, tr = 9 }
        avisa('tiro', b.x, yb); acaba = a.k >= 2+b.fase end
    elseif a.q == 'enjambre' then                    -- entran por los lados, en picado
      if a.t > .3+a.k*.28 then a.k = a.k+1; local s = a.k%2 == 0 and 1 or -1; local tp = J.TIPOS.r
        J.enemigos[#J.enemigos+1] = { id = nuevoId(), k = 'r', tp = tp, vida = 1, esc = 0, escMax = 0, x = 640+s*690, y = 150+rnd(0, 120), st = 'pica', vx = -s*290, vy = -40, golpe = 0, fase = rnd()*6, ang = 0, suelto = true, tr = 9 }
        acaba = a.k >= 4+b.fase end
    elseif a.q == 'embestida' then                   -- un segundo de aviso y se deja caer
      if a.t > 1 and a.t < 1.9 then b.y = min(505, b.y+1300*DT); if b.y >= 505 and not a.on then a.on = true; avisa('golpazo', b.x, 650); for s = -1, 1, 2 do for i = 1, 1+b.fase do bala(b.x+s*120, 630, s*(160+110*i), -170-40*i, 9, 'espina') end end end end
      acaba = a.t > 2.6 end
    if acaba then b.at = nil; b.espera = J.M.jefe.pausa or 1.5-.25*b.fase end
  end
  for _, p in ipairs(b.pinzas) do if p.vida > 0 then
    p.t = p.t+DT; p.golpe = max(0, p.golpe-DT*8)
    local hx, hy = b.x+p.s*325, b.y+95+sin(b.t*2+p.s)*16
    if p.st == 'quieta' then p.x, p.y = p.x+(hx-p.x)*min(1, DT*4), p.y+(hy-p.y)*min(1, DT*4)
    elseif p.st == 'apunta' then p.x, p.y = p.x+(p.dx-p.x)*min(1, DT*7), p.y+(210-p.y)*min(1, DT*7); if p.t > 1.1 then p.st = 'baja'; p.t = 0 end
    elseif p.st == 'baja' then p.y = p.y+1150*DT; if p.y > 600 then p.y = 600; p.st = 'sube'; p.t = 0; avisa('golpazo', p.x, 660)
        for s = -1, 1, 2 do bala(p.x, 640, s*300, -190, 9, 'espina') end end
    elseif p.st == 'sube' and p.t > .3 then p.st = 'quieta' end
  end end
end
local function disparoAlJefe(s)                      -- true si el disparo se gasta
  local b = J.jefe; if not b or b.muere or b.y < 60 then return false end
  if (s.x-b.x)^2+(s.y-b.y-J.OJO)^2 < RO*RO and not s.jefe then
    b.vida = b.vida-s.d; b.golpe = 1; s.jefe = true; avisa('toque', s.x, s.y, { 1, .75, .3 })
    if b.vida <= 0 and not J.eco then
      b.muere = 0; J.balas = {}; puntos(5000, b.x, b.y, s.n); avisa('jefe', b.x, b.y)
      for i = #J.enemigos, 1, -1 do local e = J.enemigos[i]; avisa('muere', e.x, e.y, e.tp, e.k); quita(J.enemigos, i) end
    end
    return true
  end
  for _, p in ipairs(b.pinzas) do if p.vida > 0 and abs(s.x-p.x) < 74 and abs(s.y-p.y) < 90 and s.pinza ~= p then
    p.vida = p.vida-s.d; p.golpe = 1; s.pinza = p; avisa('coraza', s.x, s.y)
    if p.vida <= 0 and not J.eco then puntos(500, p.x, p.y, s.n); avisa('estalla', p.x, p.y); avisa('estalla', p.x+20, p.y+50); sueltaMejora(p.x, p.y) end
    return not s.laser
  end end
  if abs(s.x-b.x) > RO and abs(s.x-b.x) < 235 and s.y < b.y+110-abs(s.x-b.x)*.25 then if not s.rebota then s.rebota = true; avisa('coraza', s.x, s.y) end; return true end
  return false
end

---------------------------------------------------------------- empezar
local function nuevaNave(i, x, a, vidas)
  a = a or {}
  return { i = i, x = x, vx = 0, cd = 0, cm = 1, inv = 1.5, arma = a.arma or 'doble', nivel = a.nivel or 1, misiles = a.misiles or 0, bombas = a.bombas or 1, escudo = false,
    vidas = vidas, puntos = 0, golpes = 0, racha = 0, mult = 1, muertos = 0 }
end
-- arsenal2 activa el modo de dos naves. yo: cuál es la de esta consola. remota: la 2 la lleva la otra consola.
function J.empieza(nivel, arsenal, coral, arsenal2, yo, remota)
  J.mundo(nivel.mundo); J.explotan = {}
  J.nivel = nivel; J.t, J.tanda, J.forma = 0, 0, nil
  J.enemigos, J.tiros, J.balas, J.mejoras, J.corales, J.avisos = {}, {}, {}, {}, {}, {}
  J.salio, J.apuro, J.regalo = false, false, nil
  J.fin, J.tfin, J.jefe, J.hasta, J.tf, J.tp, J.pausaTanda, J.pez = nil, 0, nil, 6, 3.5, 5, 1.1, 11
  J.nid, J.nb, J.rescate, J.limpia, J.eco, J.duo = 0, 0, nil, nil, false, arsenal2 ~= nil
  J.tandas = {}; for i, td in ipairs(nivel.tandas) do J.tandas[i] = td end
  if J.duo and #J.tandas > 0 then                     -- a dobles, una tanda más: la primera, abriéndose en pinza
    local a, f = nivel.tandas[1], {}; for i, l in ipairs(nivel.tandas[#nivel.tandas].mov == 'circulo' and a.filas or nivel.tandas[#nivel.tandas].filas) do f[i] = l end
    if a.mov == 'circulo' then f = { 'rmm  mmr', J.TIPOS.c and 'cmm  mmc' or 'rmm  mmr' } end
    J.tandas[#J.tandas+1] = { mov = 'pinza', entra = 'ambos', filas = f }
  end
  local v = nivel.jefe and 5 or 3
  J.naves = { nuevaNave(1, J.duo and 480 or 640, arsenal, v) }
  if J.duo then J.naves[2] = nuevaNave(2, 800, arsenal2, v); J.naves[2].remota = remota end
  J.nave = J.naves[yo or 1]
  if coral then for i = 0, 2 do
    local d = coral:clone(); J.corales[#J.corales+1] = { i = i+1, x = 290+i*350-107, y = 478, w = 214, h = 112, datos = d, iw = d:getWidth(), ih = d:getHeight(), sucio = true }
  end end
end
function J.arsenal(n) n = n or J.nave; return { arma = n.arma, nivel = n.nivel, misiles = n.misiles, bombas = n.bombas } end
function J.total() local p, h, v = 0, 0, 0; for _, n in ipairs(J.naves) do p, h, v = p+n.puntos, h+n.golpes, v+n.vidas end; return p, h, v end
function J.estrellas() local _, h = J.total(); return h == 0 and 3 or h <= #J.naves and 2 or 1 end
function J.sueltaPareja()                            -- la otra consola se ha ido: sigue la primera nave sola
  if not J.naves[2] then return end; J.duo = false; J.naves[2].caida = true; J.naves[2] = nil; J.nave = J.naves[1]
  if J.naves[1].caida then J.fin = 'perdido'; J.tfin = 0 end
end

function J.bomba(n)
  n = n or J.nave; if n.bombas <= 0 or n.caida or J.fin or J.t < .8 then return end
  n.bombas = n.bombas-1; J.balas = {}; n.inv = max(n.inv, 1); avisa('bomba', n.x, J.YNAVE-120)
  for i = #J.enemigos, 1, -1 do local e = J.enemigos[i]; if e.y > -30 then e.esc = 0; danaEnemigo(i, 5, n) end end
  local b = J.jefe; if b and not b.muere then b.vida = max(1, b.vida-14); b.golpe = 1 end
end

---------------------------------------------------------------- un paso
local dispara
local function mueveNave(n, ct)
  if n.caida then return end
  if ct.pon then local x = max(45, min(J.W-45, ct.pon)); n.vx = n.vx+((x-n.x)/DT*.35-n.vx)*.4; n.x = n.x+(x-n.x)*.55-n.vx*DT
  elseif ct.destino then local d = max(45, min(J.W-45, ct.destino))-n.x; n.vx = max(-1500, min(1500, d*16))
  else n.vx = n.vx+((ct.x or 0)*640-n.vx)*min(1, DT*14) end
  n.x = max(45, min(J.W-45, n.x+n.vx*DT)); n.inv = max(0, n.inv-DT)
  dispara(n, ct.fuego)
end
dispara = function(n, fuego)
  n.cd = n.cd-DT; n.cm = n.cm-DT
  if fuego and n.cd <= 0 and not J.fin then
    local y = J.YNAVE-48
    if n.arma == 'laser' then
      n.cd = .27; local d = ({ 1.5, 2, 2.5 })[n.nivel]
      if n.nivel >= 3 then for s = -1, 1, n.nivel == 5 and 1 or 2 do J.tiros[#J.tiros+1] = { n = n, x = n.x+s*(n.nivel == 5 and 24 or 16), y = y, vx = 0, vy = -1300, d = n.nivel == 3 and 1.5 or 2.1, laser = true, g = n.nivel == 3 and 7 or 10, dados = {} } end
      else J.tiros[#J.tiros+1] = { n = n, x = n.x, y = y, vx = 0, vy = -1300, d = d, laser = true, g = 5+3*n.nivel, dados = {} } end
      avisa('laser', n.x, y)
    else
      n.cd = .185
      if n.nivel == 1 then J.tiros[#J.tiros+1] = { n = n, x = n.x, y = y, vx = 0, vy = -1000, d = 1 }
      else for s = -1, 1, 2 do J.tiros[#J.tiros+1] = { n = n, x = n.x+s*15, y = y+8, vx = 0, vy = -1000, d = n.nivel == 5 and 1.25 or .75 } end end
      if n.nivel >= 3 then for s = -1, 1, 2 do J.tiros[#J.tiros+1] = { n = n, x = n.x+s*24, y = y+20, vx = s*170, vy = -980, d = n.nivel == 5 and .9 or .6 } end end
      if n.nivel >= 4 then for s = -1, 1, 2 do J.tiros[#J.tiros+1] = { n = n, x = n.x+s*34, y = y+26, vx = s*60, vy = -990, d = n.nivel == 5 and .9 or .7 } end end
      avisa('disparo', n.x, y)
    end
    if n.misiles > 0 and n.cm <= 0 then
      n.cm = 1.5; for s = -1, 1, 2 do if n.misiles == 2 or s == n.lado then J.tiros[#J.tiros+1] = { n = n, x = n.x+s*34, y = J.YNAVE, vx = s*160, vy = -160, d = 2, misil = true, t = 0 } end end
      n.lado = -(n.lado or 1); avisa('misil', n.x, y)
    end
  end
end
J.mueveNave, J.dispara = mueveNave, dispara
local function mueveTiros()
  for i = #J.tiros, 1, -1 do
    local s = J.tiros[i]; local fuera = false
    if s.misil then
      s.t = s.t+DT
      local bx, by, bd
      for _, e in ipairs(J.enemigos) do if e.y > 0 then local d = (e.x-s.x)^2+(e.y-s.y)^2; if not bd or d < bd then bx, by, bd = e.x, e.y, d end end end
      if J.jefe and not J.jefe.muere and not bd then bx, by = J.jefe.x, J.jefe.y+J.OJO; if s.y > by+90 then by = by+90 end end
      local v = min(620, 200+s.t*700); local a = atan2(s.vy, s.vx)
      if bx then local q = atan2(by-s.y, bx-s.x)-a; q = (q+pi)%(2*pi)-pi; a = a+max(-5*DT, min(5*DT, q)) end
      s.vx, s.vy = cos(a)*v, sin(a)*v; fuera = s.t > 3
    end
    s.x, s.y = s.x+s.vx*DT, s.y+s.vy*DT
    fuera = fuera or s.y < -30 or s.x < -40 or s.x > J.W+40 or s.y > J.H+40
    if not fuera then
      for k = #J.enemigos, 1, -1 do local e = J.enemigos[k]
        if e.y > -20 and abs(s.x-e.x) < e.tp.r+(s.g or 5) and abs(s.y-e.y) < e.tp.r+12 and not (s.dados and s.dados[e]) and not J.espectro(e) then
          if s.dados then s.dados[e] = true; danaEnemigo(k, s.d, s.n) else danaEnemigo(k, s.d, s.n); fuera = true; break end
        end
      end
      if not fuera and disparoAlJefe(s) then fuera = true end
    end
    if fuera then quita(J.tiros, i) end
  end
end
J.mueveTiros = mueveTiros
-- lo que hacen por su cuenta desde la formación, cada e.tp.cada segundos
local function toca_(e) if e.tn > 0 then return end; e.tn = e.tp.cada*(1+rnd()*.45)*(J.duo and .8 or 1); e.golpe = .4; return true end
local ESPECIAL = {
  abanico = function(e) if toca_(e) then abanico(e.x, e.y+24, 5, .27, 215, 'tinta'); avisa('tiro', e.x, e.y) end end,
  hielo = function(e) if toca_(e) then bala(e.x, e.y+40, 0, 40, 11, 'hielo'); avisa('hielo', e.x, e.y+30) end end,
  apunta = function(e)                               -- medio segundo de aviso antes del tiro
    if e.tn < .55 and not e.avisado then e.avisado = true; avisa('apunta', e.x, e.y+34) end
    if toca_(e) then e.avisado = nil; local d = atan2(J.YNAVE-e.y-40, blanco(e.x).x-e.x); bala(e.x, e.y+40, cos(d)*440, sin(d)*440, 8, 'aguijon'); avisa('tiro', e.x, e.y) end
  end,
  crias = function(e) if #J.enemigos < 34 and toca_(e) then for s = -1, 1, 2 do
    J.enemigos[#J.enemigos+1] = { id = nuevoId(), k = 'i', tp = J.TIPOS.i, vida = 1, esc = 0, escMax = 0, x = e.x+s*24, y = e.y+20, st = 'cae', vx = s*rnd(70, 200), vy = -120, golpe = 0, fase = 0, ang = 0, tr = 9 } end; avisa('pez', e.x, e.y) end end,
}
local function explota()                             -- las minas dañan a las criaturas de al lado y sueltan brasas
  local l = J.explotan; J.explotan = {}
  for _, m in ipairs(l) do avisa('estalla', m.x, m.y); for i = 1, 6 do local a = i*pi/3+pi/6; bala(m.x, m.y, cos(a)*150, sin(a)*150, 8, 'brasa') end
    for i = #J.enemigos, 1, -1 do local e = J.enemigos[i]; if e and e.y > -20 and (e.x-m.x)^2+(e.y-m.y)^2 < 135^2 then if e.esc > 0 then e.esc = max(0, e.esc-3) end; danaEnemigo(i, 3, m.n) end end end
end
function J.paso(ct, ct2)
  J.t = J.t+DT
  if J.fin then J.tfin = J.tfin+DT end
  mueveNave(J.naves[1], ct); if J.naves[2] then mueveNave(J.naves[2], ct2 or {}) end
  mueveTiros()
  -- enemigos
  mueveForma()
  local enforma = 0
  for i = #J.enemigos, 1, -1 do
    local e = J.enemigos[i]; e.golpe = max(0, e.golpe-DT*7); local x0 = e.x
    if e.st == 'entra' then
      e.tt = e.tt+DT; local q = max(0, min(1, e.tt/1.7)); local sx, sy = puesto(e); q = q*q*(3-2*q)
      local a, b, c = (1-q)^2, 2*q*(1-q), q*q
      e.x, e.y = a*e.p0[1]+b*e.p1[1]+c*sx, a*e.p0[2]+b*e.p1[2]+c*sy; if e.tt >= 1.7 then e.st = 'forma' end
    elseif e.st == 'forma' then e.x, e.y = puesto(e); enforma = enforma+1
    elseif e.st == 'pica' then
      if not e.obj or e.obj.caida then e.obj = blanco(e.x) end; local n = e.obj
      e.vy = min(e.vy+620*DT, 400)
      if e.y < 540 then e.vx = e.vx+max(-520, min(520, (n.x-e.x)*3))*DT; e.vx = max(-300, min(300, e.vx)) end
      e.x, e.y = e.x+e.vx*DT, e.y+e.vy*DT; if e.tp.zig and e.y < 560 then e.tz = (e.tz or 0)+DT; e.x = max(40, min(J.W-40, e.x+cos(e.tz*7)*330*DT)) end
      if not e.tiro and e.y > 330 then e.tiro = true; if e.k ~= 'm' or not e.suelto then local d = atan2(J.YNAVE-e.y, n.x-e.x); bala(e.x, e.y+20, cos(d)*270, sin(d)*270) end end
      if e.y > J.H+70 then if e.suelto then quita(J.enemigos, i) else e.y = -80; e.st = 'vuelve'; e.tiro = nil end end
    elseif e.st == 'vuelve' then local sx, sy = puesto(e); local dx, dy = sx-e.x, sy-e.y; local d = sqrt(dx*dx+dy*dy)
      if d < 14 then e.st = 'forma' else local v = min(d, 420*DT); e.x, e.y = e.x+dx/d*v, e.y+dy/d*v end
    elseif e.st == 'cae' then
      e.vy = min(e.vy+330*DT, 250); e.x, e.y = e.x+e.vx*DT, e.y+e.vy*DT; if (e.x < 40 and e.vx < 0) or (e.x > J.W-40 and e.vx > 0) then e.vx = -e.vx end
      e.ang = e.ang+e.vx*.02*DT; if e.y > J.H+50 then quita(J.enemigos, i) end
    elseif e.st == 'cruza' then e.x = e.x+e.vx*DT; e.y = 74+sin(J.t*3)*14; if abs(e.x-640) > 760 then quita(J.enemigos, i) end end
    e.incl = (e.incl or 0)+(max(-.35, min(.35, (e.x-x0)/DT*.0011))-(e.incl or 0))*.15
    e.act = e.st == 'forma' and e.y > 30; e.tr = (e.tr or 9)+DT
    if e.tp.regenera and e.tr > 2.2 then e.esc = min(e.escMax, e.esc+.7*DT) end
    if e.tp.rayo then local q = J.rayoDe(e); if q and q ~= e.antes then avisa(q == 'carga' and 'rayito' or 'tiro', e.x, e.y) end; e.antes = q end
    if e.tp.especial and e.st == 'forma' and not J.fin then e.tn = e.tn-DT; ESPECIAL[e.tp.especial](e) end
    if J.enemigos[i] == e and (e.st == 'pica' or e.st == 'cae') then local c, px, py = coralEn(e.x, e.y+e.tp.r*.6); if c then rompe(c, px, py, e.k == 'i' and 24 or 30); avisa('coral', e.x, e.y+20); if e.k == 'i' then quita(J.enemigos, i) end end end
  end
  if #J.explotan > 0 then explota() end
  -- disparos y picados de la formación
  if not J.fin and enforma > 0 then
    J.tf = J.tf-DT; J.tp = J.tp-DT
    local prisa = (J.apuro and .6 or 1)*(J.duo and .5 or 1)
    if J.tf <= 0 then
      J.tf = J.nivel.fuego*J.M.ritmo*(.6+rnd()*.8)*prisa*(enforma > 12 and .8 or 1)
      local l = {}; for _, e in ipairs(J.enemigos) do if e.st == 'forma' and e.y > 20 and not J.espectro(e) then l[#l+1] = e end end
      local e = l[rnd(#l)]; if e then local n = blanco(e.x); local dx = max(-.45, min(.45, (n.x-e.x)/(J.YNAVE-e.y)*.7)); local v = 250*J.M.vel; bala(e.x, e.y+26, dx*v, v, 9, 'gota'); avisa('tiro', e.x, e.y) end
    end
    local pocos = #J.enemigos <= 4                    -- cuando quedan pocos atacan todos, para no perseguir al último
    if J.tp <= 0 and (J.nivel.picado or pocos or J.apuro) then
      J.tp = (pocos and 1.3 or J.nivel.picado or 3)*(.75+rnd()*.5)*prisa
      local l = {}; for _, e in ipairs(J.enemigos) do if e.st == 'forma' and (e.tp.pica or pocos or J.apuro) then l[#l+1] = e end end
      local e = l[rnd(#l > 0 and #l or 1)]; if e then e.st = 'pica'; e.vx = (e.x < 640 and -1 or 1)*160; e.vy = -170; e.tiro = nil; avisa('picado', e.x, e.y) end
    end
  end
  -- el pez dorado cruza por arriba con premio
  J.pez = J.pez-DT
  if J.pez <= 0 and not J.nivel.jefe and not J.fin then
    J.pez = 24+rnd()*8; local s = rnd() < .5 and -1 or 1
    J.enemigos[#J.enemigos+1] = { id = nuevoId(), k = 'p', tp = J.TIPOS.p, vida = 1, esc = 0, escMax = 0, x = 640-s*740, y = 74, vx = s*170, st = 'cruza', golpe = 0, fase = 0, ang = 0 }; avisa('pez', 640, 80)
  end
  if J.jefe then mueveJefe() end
  if J.jefe and not J.jefe.muere then                 -- contra la jefa cae una burbuja cada poco
    J.regalo = (J.regalo or 9)-DT; if J.regalo <= 0 then J.regalo = 12; sueltaMejora(200+rnd()*880, -30) end
  end
  -- balas enemigas
  for i = #J.balas, 1, -1 do
    local b = J.balas[i]
    if J.mueveBala(b, DT) then quita(J.balas, i)
    elseif b.y > 470 and b.y < 600 then local c, px, py = coralEn(b.x, b.y); if c then rompe(c, px, py, 19); avisa('coral', b.x, b.y); quita(J.balas, i) end end
  end
  for _, n in ipairs(J.naves) do if not n.remota then
    local q, i = J.toca(n); if q then herir(n); if q == 'bala' then quita(J.balas, i) elseif q == 'enemigo' then matar(i, n) end end end end
  if J.limpia then for _, x in ipairs(J.limpia) do for i = #J.balas, 1, -1 do local b = J.balas[i]; if (b.x-x)^2+(b.y-J.YNAVE)^2 < 260^2 then quita(J.balas, i) end end end; J.limpia = nil end
  -- si alguien ha caído, cada poco baja la burbuja que lo trae de vuelta
  if J.rescate and not J.fin then
    local falta = false; for _, n in ipairs(J.naves) do falta = falta or n.caida end
    if not falta then J.rescate = nil else J.rescate = J.rescate-DT; if J.rescate <= 0 then J.rescate = 11; sueltaMejora(200+rnd()*880, -30, 'rescate') end end
  end
  -- burbujas
  for i = #J.mejoras, 1, -1 do local m = J.mejoras[i]; m.t = m.t+DT; m.y = m.y+135*DT; m.x = m.x+sin(m.t*2.4)*22*DT
    local de; for _, n in ipairs(J.naves) do if not n.caida and abs(m.x-n.x) < 66 and abs(m.y-J.YNAVE) < 62 and (not de or abs(m.x-n.x) < abs(m.x-de.x)) then de = n end end
    if de and J.fin ~= 'perdido' then coge(m, de); quita(J.mejoras, i) elseif m.y > J.H+50 then quita(J.mejoras, i) end end
  -- tandas y final
  if not J.fin then
    local quedan = 0; for _, e in ipairs(J.enemigos) do if e.k ~= 'p' and e.st ~= 'cae' then quedan = quedan+1 end end
    if J.nivel.jefe then
      if not J.salio then J.pausaTanda = J.pausaTanda-DT; if J.pausaTanda <= 0 then J.salio = true; nuevoJefe() end
      elseif not J.jefe then J.fin = 'ganado' end
    elseif quedan == 0 then
      J.pausaTanda = J.pausaTanda-DT
      if J.pausaTanda <= 0 then J.pausaTanda = .9; J.forma = nil
        if J.tanda < #J.tandas then nuevaTanda() elseif #J.enemigos == 0 then J.fin = 'ganado' end end
    end
    if J.fin == 'ganado' then J.tfin = 0; J.balas = {}; for _, n in ipairs(J.naves) do n.puntos = n.puntos+n.vidas*250 end; avisa('ganado', 640, 300) end
  end
end
return J
