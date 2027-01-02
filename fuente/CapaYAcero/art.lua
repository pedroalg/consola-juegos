-- Todo el arte se dibuja por código: cielo de atardecer, la Villa en capas, y espadachines articulados.
local A = {}
local L = require 'level'
local K = require 'kit'
local F = require 'fondo'
local S = require 'figura'
local SO = require 'soltura'
local THEMES = require 'temas'
local E = require 'escena'
local D = require 'dos'
require 'kit_puerto'
require 'kit_palacio'
require 'kit_sierra'
require 'kit_taberna'
require 'kit_toledo'
local lg
local sin, cos, pi, abs, min, max, floor, sqrt = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor, math.sqrt
local atan2 = math.atan2

local function hash(a, b, c) local n = sin(a*127.1 + (b or 0)*311.7 + (c or 0)*74.7)*43758.5453; return n - floor(n) end
local function clamp01(v) return max(0, min(1, v)) end
local T = 0 -- tiempo de la escena, para parpadeos

---------------------------------------------------------------- paletas
local RIM = {1, 0.55, 0.3, 0.9}
local PAL = {
  hero  = {body={0.15,0.10,0.15}, breeches={0.12,0.08,0.12}, boots={0.13,0.075,0.06}, leather={0.2,0.12,0.08}, hat={0.09,0.06,0.1},
           skin={0.84,0.62,0.48}, cape={0.66,0.10,0.14}, capeHi={0.95,0.34,0.26}, feather={0.97,0.93,0.85}, sash={0.78,0.16,0.18},
           steel={0.93,0.96,1}, gold={0.9,0.68,0.26}, hair={0.1,0.06,0.06}},
  guard = {body={0.2,0.25,0.34}, breeches={0.26,0.13,0.12}, boots={0.11,0.08,0.08}, leather={0.24,0.16,0.1}, hat={0.1,0.1,0.1},
           skin={0.8,0.6,0.47}, sash={0.82,0.66,0.2}, steel={0.85,0.88,0.95}, gold={0.62,0.52,0.32}, helmet={0.52,0.57,0.68}, hair={0.12,0.08,0.06}},
  archer = {body={0.2,0.25,0.17}, breeches={0.2,0.14,0.1}, boots={0.1,0.07,0.06}, leather={0.26,0.17,0.1}, hat={0.3,0.12,0.1},
           skin={0.8,0.6,0.47}, sash={0.6,0.45,0.2}, steel={0.8,0.82,0.9}, gold={0.55,0.45,0.28}, feather={0.9,0.85,0.7}, hair={0.14,0.09,0.06}},
  sailor = {body={0.78,0.74,0.66}, breeches={0.2,0.24,0.34}, boots={0.62,0.46,0.36}, leather={0.3,0.2,0.12}, hat={0.62,0.14,0.14},
           skin={0.72,0.52,0.4}, sash={0.25,0.3,0.48}, steel={0.85,0.88,0.95}, gold={0.6,0.5,0.3}, feather={0.9,0.85,0.7}, hair={0.12,0.08,0.06}},
  halberd = {body={0.62,0.16,0.14}, breeches={0.7,0.55,0.16}, boots={0.1,0.07,0.06}, leather={0.24,0.16,0.1}, hat={0.1,0.1,0.1},
           skin={0.8,0.6,0.47}, sash={0.8,0.62,0.18}, steel={0.85,0.88,0.95}, gold={0.7,0.56,0.25}, helmet={0.6,0.63,0.7}, hair={0.12,0.08,0.06}},
  monk = {body={0.3,0.2,0.14}, breeches={0.27,0.18,0.13}, boots={0.16,0.1,0.07}, leather={0.2,0.13,0.09}, hat={0.26,0.17,0.12},
           skin={0.76,0.58,0.46}, sash={0.78,0.74,0.62}, steel={0.5,0.36,0.22}, gold={0.5,0.4,0.25}, hair={0.3,0.28,0.26}},
  elite = {body={0.075,0.075,0.105}, breeches={0.06,0.06,0.085}, boots={0.045,0.04,0.055}, leather={0.14,0.1,0.09}, hat={0.05,0.05,0.07},
           skin={0.78,0.6,0.5}, cape={0.16,0.19,0.33}, capeHi={0.4,0.47,0.68}, feather={0.75,0.12,0.12}, sash={0.85,0.68,0.2},
           steel={0.9,0.92,1}, gold={0.85,0.65,0.25}, hair={0.82,0.8,0.78}},
  urraca = {body={0.36,0.24,0.16}, breeches={0.2,0.22,0.3}, boots={0.5,0.4,0.3}, leather={0.3,0.2,0.12}, hat={0.34,0.24,0.16},
           skin={0.82,0.62,0.48}, sash={0.16,0.2,0.36}, feather={0.9,0.9,0.92}, steel={0.8,0.82,0.9}, gold={0.6,0.5,0.3}, hair={0.08,0.06,0.06}},
  ibarra = {body={0.08,0.08,0.1}, breeches={0.08,0.08,0.1}, boots={0.06,0.05,0.06}, leather={0.2,0.13,0.09}, hat={0.06,0.06,0.08},
           skin={0.8,0.66,0.58}, sash={0.9,0.9,0.88}, feather={0.7,0.7,0.72}, steel={0.4,0.3,0.2}, gold={0.5,0.4,0.25}, hair={0.85,0.85,0.85}},
}


---------------------------------------------------------------- poses
local HIP, THIGH, SHIN, TORSO = 50, 25, 25, 29
local WAIST = 10                      -- altura de la cintura sobre la cadera: por ahí se dobla la espalda

local function ik(ax, ay, bx, by, l1, l2, bend)
  local dx, dy = bx-ax, by-ay
  local d = sqrt(dx*dx+dy*dy)
  local m = l1+l2-0.05
  if d > m then bx = ax+dx/d*m; by = ay+dy/d*m; dx, dy = bx-ax, by-ay; d = m end
  if d < 1 then d = 1; dx, dy = 0, 1 end
  local a = (l1*l1 - l2*l2 + d*d)/(2*d)
  local h = sqrt(max(0, l1*l1 - a*a))
  return ax + dx/d*a - dy/d*h*bend, ay + dy/d*a + dx/d*h*bend, bx, by
end

local function runLegs(P, ph, amp, lift)
  -- el pie apoya plano mientras va hacia atrás y se recoge al volver hacia delante
  local s1, s2 = -sin(ph), sin(ph)
  P.f1x = cos(ph)*amp;     P.f1y = -max(0, s1)^0.8*lift - max(0, -cos(ph))*max(0, s1)*6
  P.f2x = -cos(ph)*amp;    P.f2y = -max(0, s2)^0.8*lift - max(0, cos(ph))*max(0, s2)*6
  P.hy = -HIP + 1.5 - cos(ph*2)*2.2
end

-- Carrera de verdad: el pie apoya un rato corto y va hacia atrás justo a la velocidad del suelo (no patina), sale de puntera,
-- el talón sube al muslo y la rodilla pasa por delante. Corriendo hay un instante con los dos pies en el aire; andando, no.
-- A.stride dice cuánto avanza la fase por píxel: la comparten game.lua (runPh) y este dibujo.
function A.stride(v) return min(27, 8 + abs(v)*0.0442) end
local function gait(P, ph, v)
  local k = clamp01(v/430)
  local s = 0.62 - 0.25*k                                  -- parte del ciclo con el pie en el suelo
  local A0 = pi*A.stride(v)*s                              -- medio paso
  local fly = max(0, -cos(2*(ph - pi*s)))*6*max(0, k-0.45)/0.55   -- vuelo: el cuerpo sube con los pies
  local function foot(u)
    if u < s then
      local w = u/s
      return A0*(1-2*w), 0, (w < 0.2 and -0.34*(1-w/0.2) or (w > 0.6 and 0.85*((w-0.6)/0.4) or 0))*(0.4+0.6*k)
    end
    local w = (u-s)/(1-s)
    local e = w*w*(3-2*w)
    return -A0 + 2*A0*e - sin(w*pi)*5*k + (w > 0.6 and sin((w-0.6)/0.4*pi)*5*k or 0),
      -(sin(w^0.72*pi)*(7 + 21*k) + fly*min(1, 5*min(w, 1-w))), (w < 0.55 and 0.95*(1-w/0.55) + 0.25 or 0.25 - 0.6*(w-0.55)/0.45)*(0.35+0.65*k)
  end
  local u = (ph/(2*pi)) % 1
  P.f1x, P.f1y, P.f1a = foot(u)
  P.f2x, P.f2y, P.f2a = foot((u+0.5) % 1)
  P.hy = -HIP + 3 + 3.5*k + cos(2*(ph - pi*s))*(1 + 2.6*k)   -- se hunde al apoyar y se eleva al despegar
end

-- postura objetivo según el estado; A.animate se acerca a ella con suavidad
local function set(P, t) for k, v in pairs(t) do P[k] = v end end

-- aviso de tiro: unas rayitas claras y cortas hacia donde apunta, que se marcan más justo antes de disparar
local function aimDots(ax, ay, dx, dy, k)
  lg.setLineWidth(2)
  for i = 0, 6 do
    local d = 34 + i*30
    lg.setColor(1, 0.95, 0.8, (0.2 + 0.6*k*k)*(1 - i/7))
    lg.line(ax+dx*d, ay+dy*d, ax+dx*(d+13), ay+dy*(d+13))
  end
end
local function heroPose(e, P, t)
  local spd = abs(e.vx)
  if e.dead then
    local k = min(1, (1.3-e.deadT)/0.5)
    set(P, {bend=-0.3+0.1*k, rot=-k*1.45, lean=-0.2-0.2*k, head=-0.4*k, armA=2.4, swA=2.7, f1x=16, f1y=-8*(1-k), ox=-18, oy=-60, rate=40, tw=-0.5})
  elseif e.hurtT > 0 then
    -- recula y se lleva la mano al costado; por la espalda lo empujan hacia delante, y no siempre encaja igual
    if e.hurtBack then
      set(P, {bend=0.4, f1a=0.3, lean=0.42, head=-0.3, armA=0.2, swA=0.9, f1x=22, f1y=-4, f2x=-6, f2y=-12, ox=24, oy=-72, rate=45, tw=0.7})
    elseif (e.hurtN or 0) % 2 == 0 then
      set(P, {bend=0.5, f1a=-0.2, lean=-0.12, hx=-7, hy=-45, head=0.35, armA=1.3, swA=2.0, armL=20, f1x=20, f1y=-3, f2x=-14, f2y=-6, ox=11, oy=-55, rate=45, tw=0.5})
    else set(P, {bend=-0.42, f1a=-0.5, lean=-0.3, head=-0.3, armA=1.9, swA=2.3, f1x=18, f1y=-8, f2x=-12, f2y=-2, ox=6, oy=-58, rate=45, tw=-0.6}) end
  elseif (e.rollT or 0) > 0 then
    -- voltereta al caer de muy alto
    local k = 1 - e.rollT/0.34
    set(P, {rot=k*6.283, pv=34, hy=-30, lean=0.9, head=0.5, f1x=8, f1y=-16, f2x=-6, f2y=-20, armA=1.6, swA=2.6, armL=14, ox=6, oy=-40, rate=60, exact=true})
  elseif (e.slideT or 0) > 0 then
    -- barrido: tumbado de lado, las piernas por delante
    set(P, {hy=-20, lean=-0.95, head=0.55, f1x=40, f1y=-3, f2x=22, f2y=-10, armA=-0.5, armL=20, swA=-0.35, ox=-20, oy=-24, rate=60, tw=0.4})
  elseif e.dashT > 0 then
    -- CARRERA: se encoge un instante, sale como una flecha (pierna atrás estirada, la otra buscando el suelo) y cae sobre el pie de delante
    local u = 1 - e.dashT/0.18
    local out = clamp01(u/0.3)
    local inn = clamp01((u-0.72)/0.28)
    set(P, {hy=-39 - 6*out + 3*inn, hx=6*out, lean=0.55 + 0.4*out - 0.25*inn, bend=0.3 - 0.2*out, head=-0.5, f1x=8 + 24*out + 5*inn, f1y=-20*out*(1-inn) - 2, f1a=-0.35*out,
      f2x=-22 - 25*out + 8*inn, f2y=-4 - 17*out + 6*inn, f2a=1.0, armA=0.5 - 0.5*out, armL=18 + 10*out, swA=0.25 - 0.27*out, ox=-14 - 15*out, oy=-50 - 14*out, sq=-0.09*out*(1-inn), thrust=out, rate=80, tw=1.2})
  elseif e.lock then
    -- espadas trabadas: los aceros cruzados, todo el peso contra el otro; el brazo libre empuja
    local w = sin(t*31)*0.012 + sin(t*7)*0.03
    local q = e.lock.push or 0
    set(P, {hy=-43 + sin(t*7)*0.8, hx=3 + q*6, lean=0.2 + w + q*0.14, bend=0.14 + w, head=-0.06, f1x=22 + q*4, f2x=-27, f2a=0.45, armA=-0.42 + w, armL=20 + q*5, swA=-1.0 + w*2, ox=16 + q*6, oy=-68, tw=0.5, rate=34})
  elseif (e.capaT or 0) > 0 then
    -- golpe de capa: recoge el paño por detrás y lo suelta a la cara del rival
    local u = 1 - e.capaT/0.42
    local k = clamp01((u-0.2)/0.25); k = 1-(1-k)^2
    set(P, {hy=-46 + 4*k, lean=-0.1 + 0.34*k, bend=-0.2 + 0.4*k, head=-0.05, f1x=15 + 12*k, f2x=-18, f2a=0.4*k, ox=-22 + 50*k, oy=-58 - 34*sin(k*pi) - 8*k, armA=1.5 + 0.7*k, armL=22, swA=1.9 + 0.7*k, tw=-1.3*(1-k) + 1.1*k*-1, rate=60})
  elseif (e.finT or 0) > 0 and e.ground then
    -- remates: la estampa con la que se queda tras el último golpe
    local u = 1 - e.finT/0.95
    if e.finK == 'patada' then
      local k = sin(clamp01(u/0.16)*pi/2)*(1 - clamp01((u-0.42)/0.3))
      set(P, {hy=-HIP + 2, hx=-3*k, lean=-0.42*k, bend=0.12*k, head=0.25*k, f1x=10 + 37*k, f1y=-52*k, f1a=-0.5*k, f2x=-6, f2y=0, armA=1.3 + 0.8*k, armL=25, swA=1.0 + 1.2*k, ox=-26, oy=-66 - 10*k, tw=-0.7*k, rate=60})
    elseif e.finK == 'espalda' then
      -- le da la espalda mientras el otro cae, y se cala el sombrero
      local k = clamp01(u/0.14)
      set(P, {yaw=math.cos(k*pi), hy=-HIP + 1, lean=0.02, bend=-0.06, head=0.16*k, f1x=11, f2x=-10, armA=1.9, armL=26, swA=2.2, tw=0.2, ox=k > 0.9 and u > 0.3 and 9 or -8, oy=k > 0.9 and u > 0.3 and -102 or -50, rate=u > 0.3 and 16 or 60})
      if u > 0.86 then P.yaw = 1; P.rate = 40 end
    else
      -- desarme: dos molinetes y la punta al suelo
      local k = clamp01(u/0.5); k = k*k*(3-2*k)
      set(P, {hy=-HIP + 2, lean=-0.02, bend=-0.1 + 0.06*sin(k*pi), head=-0.06, f1x=13, f2x=-10, armA=0.1 + 1.1*k - 0.5*sin(k*pi), armL=24, swA=4*pi*(k-1) + 1.15*k - 0.1*(1-k), ox=-15, oy=-52 - 20*sin(k*pi), tw=-0.4, rate=50, exact=true,
        trail={from=4*pi*(k-1) - 1.8, to=4*pi*(k-1) + 1.15*k - 0.1*(1-k), fade=k < 1 and 0.6*sin(k*pi) or 0}})
    end
  elseif (e.gunT or 0) > 0 then
    -- tiro de pistola: brazo libre tendido, la espada atrás
    set(P, {bend=-0.12, lean=-0.1, armA=2.2, swA=2.6, armL=18, f1x=14, f2x=-14, ox=28, oy=-64, rate=60, tw=-0.5})
  elseif e.parryT > 0 then
    -- parada: la hoja barre de abajo arriba y queda vertical, la capa recogida en la mano libre
    local k = min(1, (0.56 - e.parryT)/0.09)
    set(P, {bend=-0.16*k, f1a=-0.25*(1-k), lean=-0.07, hy=-47, f1x=18, f2x=-15, armA=-0.35, armL=24, swA=-0.2 - 1.3*k, ox=-4, oy=-68, guard=true, rate=70, tw=-0.5, exact=k < 1,
            trail=k < 1 and {from=0.5, to=-0.2 - 1.3*k, fade=0.8} or nil})
  elseif (e.clashT or 0) > 0 and not e.atk then
    -- los aceros chocan: la hoja rebota hacia atrás y el cuerpo la sigue
    local k = e.clashT/0.26
    set(P, {bend=-0.1 - 0.26*k, lean=-0.06 - 0.16*k, head=0.1, hy=-44, f1x=20, f1a=-0.45*k, f2x=-20, f2a=0.3, armA=-0.35 - 0.5*k, armL=20, swA=-0.7 - 0.9*k, ox=-18, oy=-60 - 12*k, rate=42, tw=-0.8*k})
  elseif e.guarding and (e.blockT or 0) > 0 then
    -- el golpe se queda en la guardia: el cuerpo lo absorbe
    set(P, {bend=-0.26, lean=-0.14, hx=-6, hy=-41, f1x=21, f1a=-0.35, f2x=-21, f2a=0.35, armA=-0.4, armL=14, swA=-1.35, ox=4, oy=-66, rate=60, tw=-0.8})
  elseif e.guarding then
    -- en guardia: perfil, rodillas flojas y la hoja cruzada por delante
    set(P, {bend=-0.1, lean=-0.03, hy=-45 + sin(t*5)*0.6, f1x=20, f2x=-17, f2a=0.18, armA=-0.15, armL=20, swA=-1.05 + sin(t*5)*0.03, ox=10, oy=-70, rate=30, tw=-0.6})
  elseif e.atk and e.atk.n == 'h' then
    -- golpe fuerte: tajo a dos manos de arriba abajo, con todo el cuerpo
    local u = e.atk.t/e.atk.dur
    local sw = clamp01((u-0.26)/0.2)
    local k = 1-(1-sw)^3
    local rec = clamp01((u-0.72)/0.28)
    local sa = -2.9 + k*3.5 - rec*0.4
    set(P, {swA=sa, armA=sa*0.75, armL=27, lean=-0.18 + 0.62*k - 0.2*rec, hy=-47 + 7*k - 4*rec, hx=-6 + 14*k,
      f1x=14 + 18*k, f2x=-18, f2y=-2*k, ox=-12 - 10*k, oy=-80 + 26*k, head=-0.1 + 0.3*k, tw=-1 + 2.2*k, rate=60, exact=true,
      bend=-0.34 + 0.84*k - 0.3*rec, f1a=-0.35*(1-sw), f2a=0.5*k, sq=0.05*(1-sw) - 0.07*k*(1-rec),
      trail={from=-2.9, to=sa, fade=(u < 0.26 and 0 or 1)*(1 - max(0, (u-0.6)/0.4))}})
  elseif e.charging then
    -- carga el golpe fuerte: la espada atrás y arriba, el cuerpo recogido; tiembla cuando ya está listo
    local b = sin(t*28)*(e.charged and 0.04 or 0.012)
    set(P, {bend=-0.3 - (e.charged and 0.06 or 0), f1a=-0.2, swA=-2.8 + b, armA=-2.1 + b, armL=24, lean=-0.17, hy=-45, f1x=17, f2x=-17, ox=-6, oy=-86, head=0.05, tw=-0.9, rate=30})
  elseif e.atk then
    local a = e.atk
    local u = a.t/a.dur
    local a0 = a.n == 'air' and 0.06 or 0.18
    local sw = clamp01((u-a0)/0.36)
    local k = 1-(1-sw)^3
    local pull = sin(min(1, u/a0)*pi/2)*(1-sw)*0.4
    local fade = (u < a0 and 0 or 1) * (1 - max(0, (u-0.56)/0.44))
    local rec = clamp01((u-0.74)/0.26)          -- vuelta a la guardia
    k = k*(1-0.28*rec)
    P.hy = -47 + pull*5; P.hx = (k-0.4)*7 - pull*6
    P.tw = -pull*2.4 + k*1.5 - 0.3
    P.ox = -15 - k*9 + pull*10; P.oy = -62 + k*12 - pull*14; P.head = -0.12*k + pull*0.3
    P.bend = -pull*0.55 + k*0.3 - rec*0.12; P.f2a = k*0.35          -- el pecho arma el golpe hacia atrás y lo acompaña; el pie de atrás empuja de puntera
    local v = a.v or 0
    if a.n == 1 and v == 'run' then
      -- tajo a la carrera: zancada larga y la hoja sube desde atrás
      P.swA = 2.7 + pull*0.5 - k*3.7; P.armA = P.swA*0.72; P.armL = 27; P.lean = 0.36 - 0.12*k; P.hy = -44
      P.f1x = 30 + 6*k; P.f1a = -0.3*(1-k); P.f2x = -28; P.f2y = -5 - 5*k; P.f2a = 0.75; P.tw = 1.3 - 2.2*k; P.ox = 14 - 34*k; P.oy = -58 - 8*k
      P.trail = {from=2.7, to=P.swA, fade=fade}
    elseif a.n == 1 and v == 1 then
      -- de abajo arriba: se agacha, la hoja roza el suelo y sube
      P.swA = 2.3 + pull - k*3.4; P.armA = P.swA*0.7; P.armL = 26; P.lean = 0.24 - 0.2*k; P.bend = 0.3 - 0.5*k + pull*0.2; P.hy = -41 - 8*k; P.sq = 0.05*k*(1-rec)
      P.f1x = 19; P.f2x = -17; P.f1a = -0.2*k; P.f2a = 0.5*k; P.ox = -10 - 12*k; P.oy = -58 + 10*k; P.tw = 0.9 - 1.8*k
      P.trail = {from=2.3, to=P.swA, fade=fade}
    elseif a.n == 1 and v == 2 then
      -- molinete de muñeca: la hoja da la vuelta entera antes de caer
      P.swA = -5.3 - pull*0.4 + k*6.3; P.armA = -0.9*(1-k) + 0.35*k; P.armL = 21 + 6*k; P.lean = 0.06 + 0.24*k; P.f1x = 13 + 10*k; P.f1y = -7*sin(sw*pi); P.f2x = -17
      P.trail = {from=-5.3, to=P.swA, fade=fade}
    elseif a.n == 2 and v == 1 then
      -- giro: da la vuelta entera y descarga con el impulso
      P.yaw = math.cos(2*pi*clamp01(u/0.5)); P.swA = -1.9 - pull*0.4 + k*3.1; P.armA = P.swA*0.6; P.armL = 27; P.lean = 0.12 + 0.18*k; P.hy = -46 + 3*k
      P.f1x = 17 + 7*k; P.f2x = -15; P.f2y = -9*sin(sw*pi); P.f2a = 0.4; P.ox = -22; P.oy = -72 + 8*k
      P.trail = {from=-1.9, to=P.swA, fade=fade}
    elseif a.n == 2 and v == 2 then
      -- revés con pasada: el pie de atrás cruza por delante
      local c = clamp01(sw*1.2)
      P.swA = 1.9 + pull*0.6 - k*3.4; P.armA = P.swA*0.65; P.armL = 27; P.lean = 0.24 - 0.04*k; P.hy = -45
      P.f1x = 19 - 27*c; P.f2x = -17 + 42*c; P.f2y = -10*sin(c*pi); P.f2a = -0.3*sin(c*pi); P.f1a = 0.4*c; P.tw = 1.2 - 2.4*k; P.ox = 10 - 32*k; P.oy = -60
      P.trail = {from=1.9, to=P.swA, fade=fade}
    elseif a.n == 3 and v ~= 0 then
      -- otras estocadas: 1 = a fondo y muy baja, con la mano en el suelo; 2 = tras un giro; 'resp' = respuesta a una parada, con la hoja en círculo
      local circ = v == 'resp' and clamp01(u/0.2) or 1
      if v == 2 then P.yaw = math.cos(2*pi*clamp01(u/0.24)) end
      P.swA = v == 'resp' and -1.4 - 4.88*circ or 0
      if v == 'resp' and circ >= 1 then P.swA = -2*pi end
      P.armA = -0.08 + pull*0.6; P.armL = 9 + 20*k - pull*8
      P.lean = 0.3 + (v == 1 and 0.55 or 0.38)*k - pull*0.5; P.hy = (v == 1 and -39 + 8*k - 3*rec or -42) - pull*3
      P.f1x = 17 + (v == 1 and 27 or 24)*k - pull*18; P.f1a = -0.4*sin(min(1, sw*1.4)*pi); P.f2x = -27 - (v == 1 and 7*k or 0); P.f2y = -2; P.f2a = 0.3*k
      if v == 1 then P.ox = -14 - 4*k; P.oy = -62 + 36*k else P.ox = -22 - 7*k; P.oy = -80 + 6*k end
      P.head = -0.28*k; P.bend = -pull*0.3 + 0.1*k; P.thrust = fade*k
    elseif a.n == 'air' and v == 1 then
      -- voltereta con la espada: el cuerpo entero acompaña al tajo
      P.rot = 2*pi*(1-(1-clamp01(u/0.85))^2); P.pv = 48; P.swA = -0.5; P.armA = -0.35; P.armL = 27; P.lean = 0.3; P.bend = 0.45; P.hy = -HIP + 4; P.head = 0.3
      P.f1x = 13; P.f1y = -26; P.f2x = -5; P.f2y = -22; P.f1a = 0.4; P.f2a = 0.5
      P.trail = {from=-2.4, to=-0.5, fade=fade}
    elseif a.n == 1 then
      P.swA = -2.3 - pull + k*3.3; P.armA = P.swA*0.7; P.armL = 26; P.lean = 0.1+0.22*k-pull*0.3; P.f1x = 15+6*k; P.f2x = -17; P.f2y = -3*k
      P.trail = {from=-2.3, to=P.swA, fade=fade}
    elseif a.n == 2 then
      P.swA = 1.3 + pull - k*3.3; P.armA = P.swA*0.7; P.armL = 26; P.lean = 0.2-0.1*k-pull*0.2; P.f1x = 23; P.f2x = -17+5*k
      P.trail = {from=1.3, to=P.swA, fade=fade}
    elseif a.n == 3 then
      P.swA = 0; P.armA = -0.05 + pull*0.5; P.armL = 10+19*k-pull*12; P.lean = 0.25+0.34*k-pull*0.5; P.hy = -41 - pull*3
      P.f1x = 17+22*k-pull*20; P.f2x = -27; P.f2y = -2; P.ox = -20-8*k; P.oy = -70+4*k
      P.head = -0.2*k; P.thrust = fade*k
      P.bend = -pull*0.3 + 0.16*k; P.f1a = -0.4*sin(min(1, sw*1.4)*pi); P.f2a = 0.15*k    -- fondo: la punta del pie de delante se levanta al salir
    elseif a.n == 'down' then
      -- punta hacia abajo, rodillas recogidas
      P.swA = 1.5; P.armA = 1.35; P.armL = 20 + 6*k; P.lean = 0.06; P.hy = -HIP; P.head = 0.4
      P.f1x = 9; P.f1y = -30; P.f2x = -9; P.f2y = -36; P.ox = -14; P.oy = -84; P.tw = 0; P.bend = 0.3; P.f1a = 0.6; P.f2a = 0.6
    else
      P.swA = -2.8 - pull + k*5.2; P.armA = P.swA*0.75; P.armL = 26; P.lean = 0.3; P.hy = -HIP
      P.f1x = 12; P.f1y = -28; P.f2x = -14; P.f2y = -12
      P.trail = {from=-2.8, to=P.swA, fade=fade}
    end
    P.rate = 50; P.exact = true
  elseif e.kind == 'hero' and SO.pose(e, P, set, gait, t) then
  elseif e.rope or e.swing then
    set(P, {hy=-52, lean=0.22, head=-0.15, f1x=2, f1y=-10, f2x=-20, f2y=-16, armA=2.3, swA=2.75, armL=22, ox=5, oy=-HIP-46+sin(t*30)*0.8, rate=30, tw=0.4})
  elseif e.hang then
    -- colgado de la cornisa: las dos manos arriba, el cuerpo suelto y las piernas buscando apoyo
    set(P, {hy=-HIP+2, lean=0.04 + sin(t*2.2)*0.03, head=-0.35, f1x=11, f1y=-8 + sin(t*2.2)*2, f2x=5, f2y=-2, armA=-1.5, swA=-1.5, armL=24, ox=15, oy=-98, rate=30, tw=0, noW=true})
  elseif e.climb then
    -- sube a pulso: codos sobre el borde y una rodilla arriba
    set(P, {hy=-HIP+14, lean=0.55, head=0.25, f1x=14, f1y=-22, f2x=-8, f2y=-2, armA=1.3, swA=1.6, armL=18, ox=18, oy=-44, rate=40, tw=0.3, noW=true})
  elseif e.sliding then
    -- pies contra el muro, mano en la piedra y la vista hacia el salto
    set(P, {lean=-0.12, head=0.3, f1x=13, f1y=-12, f2x=12, f2y=-44, armA=2.1, swA=2.4, ox=16, oy=-92, rate=22, tw=-0.6})
  elseif not e.ground and (e.flipT or 0) > 0 then
    -- doble salto: voltereta recogida que se abre al final
    local u = 1 - e.flipT/0.38
    local tuck = sin(min(1, u*1.15)*pi)
    set(P, {rot=2*pi*(u*u*(3-2*u)), pv=46, hy=-HIP + 6*tuck, lean=0.2 + 0.3*tuck, bend=0.5*tuck, head=0.35*tuck, f1x=13, f1y=-16 - 20*tuck, f2x=-6, f2y=-8 - 24*tuck, f1a=0.5, f2a=0.5,
      armA=1.9 - 0.5*tuck, armL=20, swA=2.5, ox=14, oy=-60 + 14*tuck, rate=45, tw=0.2, exact=true})
  elseif not e.ground and (e.kickT or 0) > 0 then
    -- sale despedido del muro: una pierna aún empuja y la otra ya sube
    set(P, {sq=0.09, lean=0.4, bend=-0.16, head=-0.25, hy=-HIP, f1x=16, f1y=-34, f1a=0.5, f2x=-30, f2y=-14, f2a=0.9, armA=2.3, swA=2.6, ox=20, oy=-92, rate=50, tw=0.6})
  elseif not e.ground then
    local at = e.airT or 1
    if at < 0.04 and e.vy < 0 and not e.wr then
      -- el impulso: un instante recogido antes de estirarse
      set(P, {sq=-0.14, bend=0.3, hy=-HIP+13, lean=0.26, head=-0.1, f1x=12, f1y=0, f2x=-12, f2y=0, f1a=0.2, f2a=0.5, armA=2.4, swA=2.8, ox=-16, oy=-52, rate=80, tw=0.2})
    elseif at < 0.11 and e.vy < 0 then
      -- despegue: piernas estiradas empujando, brazos arriba
      set(P, {sq=0.1, bend=-0.14, f1a=0.7, f2a=0.7, hy=-HIP-2, lean=0.2, head=-0.2, f1x=5, f1y=-1, f2x=-9, f2y=0, armA=-0.8, swA=-0.3, ox=14, oy=-98, rate=45, tw=0.3})
    else
      local k = clamp01((e.vy+350)/900)
      local tuck = max(0, 1-abs(e.vy)/280)
      local function mix(a, b) return a + (b-a)*k end
      P.lean = mix(0.18, 0.0); P.head = mix(-0.1, 0.15)
      P.f1x = mix(13, 14); P.f1y = mix(-30, -10) - 10*tuck; P.f2x = mix(-13, -13); P.f2y = mix(-6, -2) - 16*tuck
      P.armA = mix(2.2, 3.6); P.swA = mix(2.3, 4.2); P.ox = mix(14, 18) + 4*tuck; P.oy = mix(-80, -96); P.rate = 16
      P.tw = 0.2 - 0.4*k
      P.bend = mix(-0.1, 0.16) + 0.14*tuck; P.f1a = mix(0.55, -0.25); P.f2a = mix(0.7, 0.1); P.sq = mix(0.05, 0.02)   -- sube estirado y de puntas; cae buscando el suelo
    end
  elseif (e.crouchT or 0) > 0 and spd < 90 then
    -- cae desde alto sin correr: rodilla abajo, la mano toca el suelo y se incorpora
    local k = clamp01(e.crouchT/0.18)
    set(P, {hy=-HIP + 20*k, lean=0.24*k, bend=0.42*k, head=-0.35*k, f1x=17, f2x=-19, f2a=0.7*k, armA=0.3 + 1.8*k, swA=-0.18 + 2.9*k, armL=25, ox=16*k - 13*(1-k), oy=-73 + 62*k, rate=40, tw=0.3, sq=-0.05*k})
  elseif (e.turnT or 0) > 0 then
    -- giro en seco: se agacha y pivota
    set(P, {bend=0.25, f1a=0.3, hy=-43, lean=-0.18, head=0.1, f1x=14, f2x=-8, armA=1.9, swA=2.5, ox=15, oy=-62, rate=55, tw=0})
  elseif e.braking and spd > 110 then
    -- frenada: cuerpo atrás y los talones clavados
    set(P, {bend=0.2, f1a=-0.45, f2a=-0.3, hy=-45, lean=-0.28, head=0.1, f1x=23, f1y=0, f2x=5, f2y=0, armA=1.2, swA=1.7, ox=-15, oy=-68, rate=30, tw=-0.3})
  elseif e.retreat and spd > 40 then
    -- rompe distancia: pasos cortos hacia atrás, el pie de delante siempre delante y la punta al frente
    local ph = e.runPh*1.5
    set(P, {hy=-45 + abs(sin(ph))*1.6, lean=-0.07, head=0.04, f1x=18 + sin(ph)*8, f1y=-max(0, cos(ph))*6, f2x=-15 + sin(ph-1.3)*8, f2y=-max(0, cos(ph-1.3))*6,
            armA=0.26, armL=26, swA=-0.2 + sin(ph)*0.04, ox=-14, oy=-74, tw=-0.55, rate=38, bend=-0.08 + sin(ph*2)*0.02, f1a=-max(0, cos(ph))*0.3, f2a=max(0, cos(ph-1.3))*0.3})
  elseif spd > 40 then
    local k = clamp01(spd/430)
    gait(P, e.runPh, spd)
    local c1, s1 = cos(e.runPh), sin(e.runPh)
    local acc = e.accK or 0
    P.lean = 0.08 + 0.25*k + acc*0.2; P.head = -0.24*k - acc*0.1 + sin(e.runPh*2)*0.03*k     -- el cuerpo tira hacia delante y la cara mira al frente
    P.tw = -c1*(0.5 + 0.8*k)                                    -- los hombros giran al revés que las piernas
    if (e.startT or 0) > 0 then local q = e.startT/0.2; P.lean = P.lean + 0.3*q; P.hy = P.hy + 7*q; P.head = P.head - 0.12*q end   -- arranca empujando, con el cuerpo vencido
    P.bend = 0.05 + 0.1*k + sin(e.runPh*2 + 0.6)*0.05*k
    P.sq = -cos(2*(e.runPh - pi*0.4))*0.022*k
    if P.hide then  -- con la espada envainada bracea con los dos brazos, el codo doblado
      P.armA = 1.5 + c1*(0.6 + 0.6*k); P.armL = 21 - 4*max(0, -c1); P.swA = 1.2
    else            -- la espada, baja y hacia atrás, acompaña el braceo
      P.armA = 2.0 + c1*(0.25 + 0.42*k); P.armL = 22; P.swA = 2.72 + c1*0.24
    end
    P.ox = 3 + c1*(12 + 11*k); P.oy = -56 - max(0, c1)*(6 + 12*k) + max(0, -c1)*3; P.rate = 46
    if not P.hide and e.foeDir and e.foeDir == e.face then
      -- le entra al rival: las piernas corren y la espada ya va por delante
      P.armA = 0.28 + sin(e.runPh)*0.07; P.armL = 22; P.swA = -0.32 + sin(e.runPh*2)*0.05
      P.ox = -17 + cos(e.runPh)*7; P.oy = -70; P.tw = -0.35 + sin(e.runPh)*0.25; P.lean = P.lean + 0.05
    end
  elseif P.hide then
    -- tranquilo: el peso en una pierna y la mano en la cadera; de vez en cuando se cala el sombrero o mira alrededor
    local c = (t + 3) % 9
    set(P, {hx=-1.5, hy=-HIP + sin(t*2.1)*0.9, lean=0.0 + sin(t*1.05)*0.012, f1x=8, f2x=-7, armA=1.45, armL=26, swA=1.4, ox=-8, oy=-50 + sin(t*2.1)*0.7, tw=-0.2})
    P.bend = -0.05
    if c > 5 and c < 6.4 then P.ox = 8; P.oy = -104; P.head = -0.14; P.lean = -0.03; P.rate = 9; P.bend = -0.1
    elseif c > 7.4 and c < 8.6 then P.head = sin((c-7.4)*5.2)*0.28 end
  elseif (e.killT or 0) > 0 and (e.killT or 0) < 0.95 and (e.bowT or 0) <= 0 then
    -- limpia la hoja pasándole la mano
    local k = 1 - e.killT/0.95
    set(P, {hy=-HIP, lean=0.05, head=0.25, f1x=10, f2x=-9, armA=0.85, armL=18, swA=-0.12, ox=12 + k*40, oy=-56 - k*5, rate=18, tw=0.2})
  else
    -- en guardia: perfilado, punta al frente, mano libre atrás y arriba. No está quieto: bota sobre las puntas,
    -- la punta de la espada dibuja círculos pequeños y, si tiene rival delante, lo tienta con medio paso
    local b = sin(t*3.2)
    local foe = e.foeDir and 1 or 0
    local tease = foe*max(0, sin(t*1.7))^6                 -- amago corto de vez en cuando
    set(P, {hy=-46 + b*0.9 - foe*abs(sin(t*6.4))*1.1, lean=0.03 + tease*0.06, f1x=16 + tease*5, f2x=-14, f2a=0.12 + foe*0.1,
            armA=0.3 + b*0.02 + sin(t*4.3)*0.03*foe, armL=25 + tease*3, swA=-0.18 + sin(t*2.1)*0.035 + cos(t*4.3)*0.05*foe,
            ox=-13, oy=-73 + b*0.8, tw=-0.5, bend=-0.07 + b*0.012 + tease*0.08, f1a=-tease*0.3})
    if foe == 1 then
      -- cambia de guardia cada poco: tendida, alta (la punta cae sobre el rival) y baja (la mano a la cadera, la punta sube)
      local q = floor(t/2.3) % 3
      if q == 1 then set(P, {armA=-0.8 + b*0.03, armL=21, swA=0.24 + sin(t*4.3)*0.05, ox=-15, oy=-62 + b, lean=-0.03, bend=-0.13, f1x=13, f2x=-18, hy=P.hy + 1})
      elseif q == 2 then set(P, {armA=0.95 + b*0.02, armL=20, swA=-0.62 + cos(t*4.3)*0.06, ox=-16, oy=-82 + b, lean=0.08, bend=0.05, f1x=20, f2x=-16, hy=P.hy + 3}) end
      P.rate = 15
      local c = t % 6.9
      if q == 0 and c < 1.0 and tease < 0.2 then P.ox = 25 + cos(c*13)*4; P.oy = -68 + sin(c*13)*4; P.rate = 24 end      -- «ven»: lo llama con la mano
    end
    local c = e.calmT or 0
    if (e.saluteT or 0) > 0 then
      -- saludo: la hoja sube vertical ante la cara y baja de un latigazo
      local u = 1 - e.saluteT/0.8
      if u < 0.55 then
        local k = min(1, u/0.22)
        set(P, {armA=-0.95*k + 0.3*(1-k), armL=15, swA=-1.57*k - 0.18*(1-k), lean=-0.02, bend=-0.12*k, head=-0.08*k, hy=-HIP + 3*(1-k), f1x=10, f2x=-8, ox=-10, oy=-46, tw=-0.2, rate=26})
      else
        local k = min(1, (u-0.55)/0.16)
        set(P, {armA=-0.95 + 1.75*k, armL=15 + 11*k, swA=-1.57 + 2.1*k, lean=0.02, bend=-0.12 + 0.2*k, hy=-HIP + 2, f1x=11, f2x=-8, ox=-10, oy=-46, tw=-0.2, rate=40,
                trail={from=-1.57, to=-1.57 + 2.1*k, fade=1 - max(0, (u-0.75)/0.25)}})
      end
    elseif (e.bowT or 0) > 0 then
      -- reverencia tras vencer a un jefe: pie atrás, el cuerpo se dobla y la espada barre abierta
      local u = clamp01(1 - e.bowT/1.7)
      local k = sin(min(1, u/0.3)*pi/2)*(1 - clamp01((u-0.75)/0.25))
      set(P, {hy=-HIP + 5*k, lean=0.1*k, bend=0.75*k, head=0.25*k, f1x=14, f1a=-0.2*k, f2x=-16 - 4*k, f2a=0.5*k, armA=0.3 + 1.5*k, armL=26, swA=-0.18 + 2.3*k,
              ox=-12 - 14*k, oy=-73 + 22*k, tw=-0.3, rate=14})
    elseif c > 2.75 and c < 3.5 and not P.hide then
      -- floreo antes de envainar: un molinete entero de muñeca y la hoja busca la vaina
      local u = (c-2.75)/0.75
      local k = u*u*(3-2*u)
      set(P, {armA=0.3 + 0.5*sin(u*pi), armL=22, swA=-0.18 + k*6.283, bend=-0.07 + 0.06*sin(u*pi), rate=60, exact=true,
              trail={from=-0.18 + max(0, k-0.2)*6.283, to=-0.18 + k*6.283, fade=sin(u*pi)*0.8}})
    end
  end
  if e.landT and e.landT > 0 and e.ground and (e.rollT or 0) <= 0 then
    local k = e.landT/0.13
    P.hy = P.hy + 11*k; P.lean = P.lean + 0.1; P.bend = P.bend + 0.22*k; P.sq = -0.12*k      -- encaja la caída: se aplasta y dobla el pecho
  end
end

-- cada tipo de enemigo tiene su porte: cómo se planta y cómo anda
local STANCE = {
  guard   = {lean=0.03, feet=1.0, stride=1.0},
  halberd = {lean=0.09, feet=1.25, stride=0.8, hy=2},
  monk    = {lean=-0.03, feet=0.7, stride=0.9},
  elite   = {lean=0.0, feet=1.5, stride=1.0, hy=3},
  archer  = {lean=0.05, feet=1.0, stride=1.0},
  sailor  = {lean=0.1, feet=1.2, stride=1.15, sway=1},
}

-- Carácter de cada enemigo según lo que lleva en la mano: cómo ataca, cómo anda y cómo provoca.
--   esgrima: espada; alterna tajo, revés y estocada.   bruto: garrote, porra o cuchillo grande; golpes pesados con todo el cuerpo.
--   asta: alabarda; estocada larga a dos manos y hachazo.
local BRUTO = {thug=1, club=1, preso=1, preso2=1, portero=1, bandolero=1, bandolero2=1, mondragon=1, contra=1, blas=1}
local function styleOf(e)
  if BRUTO[e.skin or ''] or e.sub == 'thug' or e.sub == 'club' then return 'bruto' end
  if e.kind == 'halberd' then return 'asta' end
  if e.kind == 'elite' or e.kind == 'guard' then return 'esgrima' end
  return e.kind
end
local WALK = {
  esgrima = {bend=-0.05, toe=0.6, tw=0.7},              -- pecho fuera, pisa de talón
  bruto   = {bend=0.14, toe=0.2, tw=1.3, sway=1.6, lean=0.1, bob=1.6},   -- cargado de hombros, se balancea
  asta    = {bend=0.03, toe=0.3, tw=0.5, bob=1.5},      -- pesado
  monk    = {bend=0.06, toe=0.15, tw=0.3, bob=0.4},     -- se desliza
  sailor  = {bend=0.05, toe=0.5, tw=1.0},
  archer  = {bend=0, toe=0.5, tw=0.7},
}

local function enemyPose(e, P, t)
  local st, kind = e.state, e.kind
  local S = STANCE[kind] or STANCE.guard
  local style = styleOf(e)
  local Wk = WALK[style] or WALK.archer
  local var = (e.atkN or 0) % (kind == 'elite' and style == 'esgrima' and 4 or 3)
  local hitN = e.hitN or 1
  local startle = (e.alert or 0) > 0.3 and (st == 'chase' or st == 'aim' or st == 'patrol')
  if e.npc and not e.soldier then
    -- personajes que no pelean: sentados, heridos, a la carrera
    P.noW = true
    local talk = (e.talkT or 0) > 0
    local nk = e.nearK or 0
    if st == 'sit' then
      -- sentada en el alero: balancea las piernas, mira alrededor y juega con una moneda
      local sw = sin(t*2.6)
      set(P, {hy=-19 + sin(t*1.9)*0.8, lean=-0.1 + sin(t*1.3)*0.03, head=sin(t*0.8)*0.14 - 0.1*nk,
        f1x=30 + sw*5, f1y=-3 - max(0, sw)*5, f2x=21 - sw*5, f2y=-3 - max(0, -sw)*5,
        armA=0.5, armL=16, ox=15, oy=-24 - abs(sin(t*3))*5, rate=12})
      if talk then P.ox = 22 + sin(t*9)*5; P.oy = -52 + cos(t*7)*7; P.head = -0.12 + sin(t*6)*0.05; P.rate = 22 end
    elseif st == 'slump' or st == 'dead' then
      if st == 'dead' then
        set(P, {hy=-16, lean=-0.5, head=0.85, f1x=34, f1y=0, f2x=20, f2y=0, armA=0.3, armL=15, ox=2, oy=-8, rate=3})
      else
        -- malherido: respira a golpes, tose, y al acercarte levanta la cabeza y tiende la mano
        local br = sin(t*2.4)
        local c = t % 4.5
        local cough = c < 0.6 and sin(c*42)*(0.6-c) or 0
        set(P, {hy=-18 + br*1.3, lean=-0.42 + br*0.035 + cough*0.12, head=0.3 - 0.4*nk + cough*0.5 + br*0.04, f1x=32, f1y=0, f2x=20 + br*0.8, f2y=0,
          armA=0.3, armL=15 + 7*nk, ox=6 + 30*nk + (talk and sin(t*7)*3 or 0), oy=-24 - 22*nk + br*1.2, rate=9})
      end
    elseif st == 'run' then
      runLegs(P, e.runPh, 22, 16)
      set(P, {lean=0.28, armA=1.0, armL=18, swA=0.6, ox=-10 + cos(e.runPh)*10, oy=-56, rate=30, tw=sin(e.runPh)*0.7})
    elseif st == 'walk' then                                     -- gente que pasea (2.83): paso corto, balanceo y algún vistazo
      gait(P, e.runPh, max(45, abs(e.vx or 0)))
      set(P, {lean=0.05, head=sin(t*0.8)*0.1, armA=1.15 + sin(e.runPh)*0.2, armL=21, ox=-4 + cos(e.runPh)*9, oy=-52, tw=sin(e.runPh)*0.6, rate=22})
      if talk then P.ox = 18 + sin(t*8)*6; P.oy = -62 + cos(t*6.3)*8; P.rate = 24 end
    elseif st == 'air' then
      -- salto: sube recogida y con los brazos arriba; baja estirando las piernas para caer
      local k = clamp01(((e.vy or 0) + 420)/840)
      local function mix(u, v) return u + (v-u)*k end
      set(P, {lean=mix(0.26, 0.04), head=mix(-0.18, 0.16), f1x=mix(15, 13), f1y=mix(-30, -6), f2x=mix(-8, -13), f2y=mix(-16, -1),
        armA=mix(-0.9, 0.6), armL=20, ox=mix(14, -20), oy=mix(-100, -74), rate=26, tw=mix(0.3, -0.2)})
    else
      -- de pie: cambia el peso de pierna, mira, y gesticula al hablar
      P.hy = -HIP + sin(t*2.2)*1.1
      set(P, {hx=sin(t*0.9)*2, lean=sin(t*0.9)*0.03, head=sin(t*0.7)*0.12, f1x=8, f2x=-8, armA=1.2, armL=22, ox=-8 + sin(t*1.8)*2, oy=-50 + sin(t*2.2)*1.5, rate=14})
      if not talk and (e.cheer or 0) <= 0.05 then
        -- nadie espera como una estatua (2.87): por turnos mira atrás, se pone en jarras, se estira o cruza el peso, cada cual a su ritmo
        local q = (t + (e.seed or 0)) % 15
        if q < 1.7 then local k = sin(q/1.7*pi); set(P, {hx=-4*k, lean=-0.05*k, head=-0.3*k, f1x=8 + 6*k, tw=-0.5*k, rate=10})                                -- se vuelve a mirar
        elseif q > 4 and q < 7.2 then set(P, {ox=-13, oy=-45, hx=3 + sin(t*1.1), lean=0.02, f1x=13, f1a=-0.15 - max(0, sin(t*7))*0.3, head=0.05, rate=9})            -- en jarras, da con el pie
        elseif q > 9 and q < 10.6 then local k = sin((q-9)/1.6*pi); set(P, {ox=10 + 4*k, oy=-60 - 24*k, head=-0.12*k, lean=-0.03*k, rate=10})                  -- se lleva la mano a la frente
        elseif q > 12 and q < 14 then local w = (q-12)*pi; set(P, {hx=sin(w)*5, f1x=8 + 5*sin(w), f1y=-max(0, sin(w))*5, f2x=-8 + 4*sin(w), f2y=-max(0, -sin(w))*5, rate=14}) end   -- cambia de pie
      end
      if talk then P.ox = 18 + sin(t*8)*7; P.oy = -62 + cos(t*6.3)*9; P.armL = 20; P.head = -0.1 + sin(t*5)*0.06; P.rate = 24 end
      if (e.cheer or 0) > 0.05 then                             -- público que jalea (el corral, 2.75): brazo en alto y saltitos
        local c = e.cheer
        P.ox = P.ox + (14 - P.ox)*c; P.oy = P.oy - 46*c + sin(t*13)*7*c; P.hy = P.hy - abs(sin(t*6.5))*6*c; P.head = P.head - 0.15*c; P.rate = 24
      end
    end
    if (e.landT or 0) > 0 and e.ground then P.hy = (P.hy or -HIP) + 12*(e.landT/0.14); P.lean = (P.lean or 0) + 0.12 end   -- encaja la caída
    if e.p2 then
      -- la Urraca del segundo jugador lleva la daga en la mano; al pinchar, estira el brazo
      P.noW = false; P.armA = P.armA or 1.0; P.swA = 0.5
      if (e.stab or 0) > 0 then local k = sin(min(1, (0.2 - e.stab)/0.2)*pi); P.armA = 0.05; P.swA = 0; P.armL = 16 + 13*k; P.lean = (P.lean or 0) + 0.2*k; P.rate = 60 end
    end
  elseif st == 'patrol' and e.work and abs(e.vx) < 20 and (e.sus or 0) < 0.25 and (e.alert or 0) <= 0 then
    -- guardias con faena (2.83): manejan una máquina, cargan el fuego o charlan, hasta que algo les llama la atención
    local u = t*3.1 + (e.home or 0)*0.01
    if e.work == 'torno' then           -- gira el manubrio con las dos manos, echando el cuerpo
      set(P, {noW=true, hy=-45 + sin(u)*2.5, hx=cos(u)*3, lean=0.24 + sin(u)*0.1, bend=0.16, head=0.12, f1x=18, f2x=-17, f2a=0.3, armA=0.75 + sin(u)*0.35, armL=24, ox=24 + cos(u)*8, oy=-58 + sin(u)*11, rate=26, tw=0.5 + sin(u)*0.3})
    elseif e.work == 'mazo' then        -- levanta y descarga sobre la mesa
      local q = (t*0.9 + (e.home or 0)*0.013) % 1
      local k = q < 0.55 and q/0.55 or max(0, 1 - (q - 0.55)/0.09)
      set(P, {noW=true, hy=-47 + 4*(1 - k), lean=0.26 - 0.34*k, bend=0.22 - 0.4*k, head=0.14 - 0.1*k, f1x=17, f2x=-16, armA=0.2 - 1.95*k, swA=-0.1 - 1.95*k, armL=24, ox=16, oy=-48, rate=q < 0.55 and 18 or 60, tw=0.4 - 0.9*k})
    elseif e.work == 'carga' then       -- agachado al fuego, echa y se aparta del calor
      local k = 0.5 + 0.5*sin(u*0.55)
      set(P, {noW=true, hy=-34 - 13*k, lean=0.5 - 0.42*k, bend=0.3 - 0.25*k, head=0.3 - 0.4*k, f1x=17, f2x=-18, f2a=0.5*(1 - k), armA=0.7, armL=26 - 5*k, ox=27 - 16*k, oy=-34 - 34*k, rate=16, tw=0.6 - 0.8*k})
    else                                -- charla: gesticula por turnos y cambia el peso de pierna
      local mine = sin(t*0.9 + (e.workFace or 1)*1.57) > 0
      set(P, {hy=-HIP + sin(t*2.1)*1.1, hx=sin(t*0.8 + (e.home or 0))*3, lean=sin(t*0.8)*0.04, head=mine and -0.08 + sin(t*6)*0.06 or 0.1 + sin(t*1.1)*0.05, f1x=10, f2x=-10, armA=0.8, swA=-1.4, armL=17,
        ox=mine and 16 + sin(t*7)*8 or -7, oy=mine and -64 + cos(t*5.6)*10 or -50, rate=mine and 22 or 12})
    end
  elseif st == 'kneel' then
    set(P, {hy=-33, lean=0.16, head=0.5, f1x=14, f1y=0, f2x=-20, f2y=0, armA=1.5, armL=18, ox=10, oy=-22, noW=true, rate=14})
  elseif st == 'charge' then
    if e.t < (e.wind or 0.5) then set(P, {hy=-40, lean=0.55, head=0.5, f1x=14, f2x=-18, armA=1.9, swA=2.4, armL=18, ox=18, oy=-52, rate=30})
    else runLegs(P, e.runPh, 22, 14); set(P, {lean=0.62, head=0.45, armA=1.9, swA=2.4, armL=18, ox=20, oy=-56, rate=40}) end
  elseif st == 'side' then
    runLegs(P, e.runPh, 20, 10); set(P, {lean=0.3, armA=0.3, swA=-0.2, armL=24, ox=-12, oy=-52, rate=40, tw=0.8})
  elseif st == 'pistol' then
    local k = min(1, e.t/0.5)
    set(P, {lean=-0.08, armA=2.2, swA=2.6, armL=18, f1x=14, f2x=-14, ox=-12 + 40*k, oy=-50 - 14*k, rate=30, tw=-0.5})
  elseif st == 'dead' then
    local k, v = min(1, e.t/0.42), e.deathKind or 1
    P.noW = true; P.rate = 40
    if e.yield then     -- se rinde: de rodillas y manos en alto
      set(P, {hy=-33, lean=-0.05, head=-0.25 + sin(t*14)*0.05, f1x=14, f1y=0, f2x=-20, f2y=0, armA=-1.2 + sin(t*16)*0.04, swA=-1.2, armL=28, ox=-27, oy=-94 + sin(t*16)*2, rate=20})
    elseif e.fall then  -- sale volando del tejado, braceando
      set(P, {rot=-k*0.9 - e.t*2.2, lean=-0.3, head=-0.4, armA=2.6 + sin(t*22)*0.5, f1x=16 + sin(t*20)*6, f1y=-8, f2x=-10 - sin(t*20)*6, ox=-18, oy=-70})
    elseif v == 2 then  -- gira sobre sí y cae de bruces
      set(P, {rot=k*1.5, lean=0.3, head=0.4, armA=0.4, f1x=6, f1y=-6*(1-k), f2x=-18, ox=14, oy=-50, tw=k*2})
    elseif v == 4 then  -- el revés lo hace girar como una peonza y cae
      local q = min(1, e.t/0.5)
      set(P, {yaw=math.cos(q*3*pi) < 0 and -max(0.3, -math.cos(q*3*pi)) or max(0.3, math.cos(q*3*pi)), rot=q*q*1.5, lean=0.1, bend=0.25*q, head=0.4, armA=-0.4, armL=26, f1x=9, f1y=-10*(1-q), f2x=-13, ox=-26, oy=-76, tw=1, rate=60})
    elseif v == 5 then  -- el golpe fuerte lo levanta del suelo: piernas por delante, cae de espaldas y rebota
      local q = min(1, e.t/0.34)
      local b = e.t > 0.34 and max(0, sin((e.t-0.34)*17))*math.exp(-(e.t-0.34)*7) or 0
      set(P, {rot=-q*1.52, lean=-0.1, bend=0.5*(1-q) - 0.15, head=0.5*(1-q) - 0.3, armA=-0.3, armL=27, f1x=24 - 8*q, f1y=-22*(1-q) - 14*b, f2x=8 - 10*q, f2y=-14*(1-q) - 9*b, ox=24 - 40*q, oy=-86, rate=55})
    elseif v == 6 then  -- la estocada: se dobla sobre la herida, cae de rodillas y se vence de lado
      local q, r = min(1, e.t/0.22), clamp01((e.t-0.4)/0.32)
      set(P, {hy=-HIP + 18*q, lean=0.1 + 0.15*q, bend=0.6*q - 0.2*r, head=0.45*q, rot=r*r*1.35, f1x=14, f2x=-19, f2a=0.7*q, armA=1.5, armL=17, ox=9, oy=-46 + 12*q, rate=45})
    elseif v == 3 then  -- se dobla por las rodillas
      set(P, {hy=-HIP+22*k, rot=k*k*1.35, lean=0.5*k, head=0.5, armA=1.4, f1x=12, f2x=-14, f2y=0, ox=4, oy=-40})
    else                -- de espaldas
      set(P, {rot=-k*1.5, lean=-0.2-0.2*k, head=-0.4, armA=2.4, f1x=16, f1y=-8*(1-k), ox=-18, oy=-66})
    end
  elseif st == 'hurt' then
    if (e.hurtDir or 0) == e.face then  -- le dan por la espalda: trastabilla hacia delante
      set(P, {bend=0.3, f1a=0.3, lean=0.5, head=0.3, armA=0.6, swA=1.2, f1x=20, f1y=-2, f2x=2, f2y=-8, ox=16, oy=-54, rate=45, tw=0.6})
    elseif hitN == 3 then               -- estocada: se encoge sobre el vientre
      set(P, {bend=0.6, lean=0.08, hx=-8, hy=-44, head=0.4, armA=1.3, swA=2.0, armL=20, f1x=18, f1a=-0.3, f2x=-16, f2a=0.3, ox=10, oy=-50, rate=50, tw=0.4})
    elseif hitN == 2 or hitN == 'air' then   -- revés: la cara y los hombros se van con la hoja
      set(P, {bend=-0.2, lean=0.1, head=0.5, armA=1.7, swA=2.2, armL=25, f1x=8, f1y=-3, f2x=-20, f2a=0.4, ox=26, oy=-84, rate=50, tw=1.5})
    elseif hitN == 'h' then             -- golpe fuerte: sale despedido
      set(P, {rot=-0.28, bend=-0.4, lean=-0.3, head=-0.4, armA=-0.9, swA=-1.6, f1x=24, f1y=-18, f1a=-0.6, f2x=-6, f2y=-6, ox=24, oy=-88, rate=55, tw=-0.4})
    else
      -- el golpe lo arquea: pecho atrás, un pie se le va del suelo y bracea para no caer
      local w = sin(e.t*30)
      set(P, {bend=-0.45, f1a=-0.6, f2a=0.2, lean=-0.35, head=-0.3, armA=-0.7 + w*0.25, swA=-1.1 + w*0.3, f1x=17, f1y=-10, f2x=-12, ox=-20 - w*6, oy=-76 + w*8, rate=45, tw=-0.6})
    end
  elseif st == 'stun' and (e.capaT or 0) <= 0 then
    -- guardia rota: rodilla en tierra, el arma se le va atrás
    local w = sin(t*9)*0.05
    set(P, {bend=0.3 + sin(t*3)*0.08, f2a=0.7, hy=-33, lean=0.12 + w, head=0.45 + sin(t*3)*0.12, f1x=14, f1y=0, f2x=-20, f2y=0, armA=2.5 + w, swA=2.9, armL=22, ox=10, oy=-22, stars=true, rate=22, tw=-0.8})
  elseif st == 'lock' then
    local w = sin(t*29)*0.014 + sin(t*6.4)*0.03
    set(P, {hy=-43, hx=2, lean=0.2 + w, bend=0.14 + w, f1x=22, f2x=-27, f2a=0.45, armA=-0.42 - w, armL=21, swA=-1.0 - w*2, ox=15, oy=-68, tw=0.5, rate=34})
  elseif (e.capaT or 0) > 0 then
    -- el paño en la cara: ciego, manotea y da pasos en falso
    set(P, {hy=-46, hx=sin(t*8)*3, lean=-0.14 + sin(t*7)*0.08, bend=-0.12, head=-0.3 + sin(t*15)*0.2, f1x=12 + sin(t*9)*6, f2x=-14, armA=0.9 + sin(t*13)*0.5, armL=22, swA=1.4 + sin(t*11)*0.6, ox=11 + sin(t*21)*3, oy=-90 + cos(t*17)*4, rate=30, stars=false, tw=sin(t*8)*0.6})
  elseif st == 'block' then
    -- la parada depende de por dónde le entra: arriba, de abajo arriba o apartando la estocada
    set(P, {bend=-0.16, f1a=-0.2, lean=-0.1, armA=-0.35, swA=-1.45, armL=22, f1x=15, f2x=-14, hy=-47, guard=true, rate=55, tw=-0.5})
    if hitN == 1 or hitN == 'h' or hitN == 'air' then set(P, {armA=-1.05, armL=23, swA=-0.25, hy=-43, bend=-0.08, lean=-0.02, f1x=18, f2x=-18})
    elseif hitN == 3 then set(P, {armA=0.35, armL=24, swA=1.05, lean=-0.16, tw=0.5, f1x=10, f2x=-19, hx=-4}) end
    if kind == 'monk' or kind == 'halberd' then P.two = true end
  elseif (e.clashT or 0) > 0 and st == 'recover' then
    -- los aceros rebotan
    local k = e.clashT/0.3
    set(P, {bend=-0.1 - 0.3*k, lean=-0.08 - 0.18*k, head=-0.15*k, hy=-45, f1x=20, f1a=-0.5*k, f2x=-19, f2a=0.3, armA=-0.5 - 0.6*k, armL=22, swA=-0.8 - k, ox=-20, oy=-62 - 14*k, rate=42, tw=-k})
  elseif st == 'feint' then
    set(P, {bend=0.12, f2a=0.3, lean=-0.06, armA=1.7, swA=1.3, armL=21, f1x=14, f2x=-14, hy=-48, rate=40, tw=0.4})
  elseif kind == 'sailor' and (st == 'aim' or st == 'reload') then
    if st == 'aim' then
      local k = min(1, e.t/0.6)
      if var == 1 then    -- por bajo: columpia el brazo hacia atrás
        set(P, {armA=2.5*k, swA=2.7*k, armL=25, lean=0.12*k, bend=0.16*k, hy=-46, f1x=18, f2x=-16, f2a=0.3*k, ox=18*k - 8, oy=-66, glint=k, rate=40, tw=-0.9*k})
      else                -- por alto: apunta con la mano libre y levanta la pierna de delante
        local up = clamp01((e.t-0.3)/0.3)
        set(P, {armA=-2.4*k, swA=-2.2*k, armL=24, lean=-0.16*k, bend=-0.3*k, f1x=15 + 3*up, f1y=-13*up, f1a=-0.3*up, f2x=-14, ox=-8 + 34*k, oy=-50 - 24*k, glint=k, rate=40, tw=-k})
      end
    elseif e.t < 0.24 then -- suelta y el cuerpo sigue al brazo
      set(P, {armA=var == 1 and -0.5 or 0.7, swA=var == 1 and -0.6 or 0.6, armL=27, lean=0.26, bend=0.28, hy=-44, f1x=24, f2x=-20, f2y=-3, f2a=0.7, ox=-22, oy=-56, rate=60, tw=1.1})
    elseif e.t < 0.72 then -- saca otro cuchillo del cinto sin perder de vista al rival
      set(P, {armA=1.9, swA=1.2, armL=13, lean=0.04, bend=0.12, hy=-47, f1x=13, f2x=-14, head=-0.06, ox=22, oy=-66, rate=20, tw=0.2, hx=sin(t*5)*1.5})
    else                   -- lo hace saltar en la mano
      local c = (e.t-0.72)/0.28
      set(P, {armA=0.5 - 0.5*sin(clamp01(c)*pi), swA=-0.4, armL=20, lean=0.03, hy=-48, ox=-10, oy=-56, rate=24, tw=-0.3})
    end
  elseif kind == 'archer' and (st == 'aim' or st == 'reload') then
    if st == 'aim' then
      set(P, {armA=e.aimL, swA=e.aimL, armL=25, lean=-0.04, f1x=15, f2x=-13, ox=14, oy=-74 + e.aimL*14, head=e.aimL*0.3, rate=30, tw=-0.3})
    else
      -- retrocede con el tiro; luego arma la ballesta con el pie en el estribo, a dos tirones, y pone el virote
      local pull = abs(sin(clamp01((e.t-0.2)/0.86)*2*pi))
      if e.t < 0.16 then set(P, {armA=(e.aimL or 0) - 0.3, swA=(e.aimL or 0) - 0.4, armL=17, lean=-0.18, bend=-0.2, f1x=16, f1a=-0.3, f2x=-18, ox=10, oy=-76, rate=65, tw=-0.7})
      elseif e.t > 1.08 then set(P, {armA=0.7, swA=-0.1, armL=20, lean=0.04, bend=0.14, head=0.3, f1x=13, f2x=-12, ox=22, oy=-60, rate=18})
      else set(P, {bend=0.25 - 0.4*pull, armA=1.35, swA=1.55, armL=24, lean=0.5, hy=-42, head=0.4, f1x=14, f1y=-4-6*pull, f2x=-10, ox=10, oy=-34-16*pull, rate=26}) end
    end
  elseif st == 'sand' then
    -- la mano libre atrás y arriba, con el puñado; luego el brazo sale hacia delante
    local k = min(1, e.t/0.5)
    local thr = e.t > 0.5
    set(P, {lean=thr and 0.3 or -0.22*k, armA=0.5, swA=-0.3, armL=22, f1x=16, f2x=-16, hy=-47, ox=thr and 34 or -24*k, oy=thr and -62 or -70 - 26*k, rate=thr and 70 or 40, tw=thr and 0.8 or -0.8*k})
  elseif st == 'windup' then
    local k = min(1, e.t/(e.wind or 0.5))
    local sh = sin(t*40)*0.03
    if style == 'bruto' then
      if var == 1 then   -- barrido de lado: se retuerce entero y lleva el arma atrás
        set(P, {lean=-0.1*k, bend=-0.2*k, armA=2.7*k, swA=2.9*k + sh, armL=24, f1x=18, f2x=-16, hy=-46, tw=-1.4*k, head=0.1, two=true})
      else               -- mazazo: el arma arriba y atrás, el cuerpo arqueado y de puntillas
        set(P, {lean=-0.2*k, bend=-0.5*k, armA=-2.3*k, swA=-2.9*k + sh, armL=26, f1x=17, f2x=-18 - 5*k, f1a=-0.3*k, f2a=0.4*k, hy=-49, sq=0.06*k, tw=-k, hx=-6*k, head=-0.2*k, two=true})
      end
    elseif style == 'monk' then
      if var == 0 then       -- bastonazo de arriba abajo
        set(P, {lean=-0.12*k, bend=-0.35*k, armA=-1.7*k, swA=-2.5*k + sh, armL=24, f1x=15, f2x=-15 - 4*k, f2a=0.4*k, hy=-49, tw=-0.8*k, two=true})
      elseif var == 1 then   -- barrido a las piernas
        set(P, {lean=0.12*k, bend=0.25*k, armA=1.5*k, swA=2.5*k + sh, armL=23, f1x=19, f2x=-18, hy=-42, tw=-1.3*k, head=-0.2*k, two=true})
      else                   -- estocada con la contera, el bastón en ristre
        set(P, {lean=-0.18*k, bend=-0.15*k, armA=0.6 + 0.5*k, swA=0.02 + sh, armL=22 - 11*k, f1x=14, f2x=-19, f2a=0.3*k, hy=-45, tw=-k, hx=-6*k, two=true})
      end
    elseif style == 'esgrima' and var == 3 then
      -- molinete: la hoja da una vuelta entera por encima de la cabeza
      set(P, {lean=-0.08*k, bend=-0.22*k, armA=-1.3*k, swA=0.2 - 2.7*k - 2*pi*k*k, armL=21, f1x=15, f2x=-17, f2a=0.25*k, hy=-47, tw=-1.1*k, hx=-3*k, ox=-20, oy=-74})
    elseif style == 'asta' and var ~= 1 then
      -- estocada de alabarda: recoge el asta a la cadera con las dos manos y carga el peso atrás
      set(P, {lean=-0.22*k, bend=-0.18*k, armA=0.5 + 0.9*k, swA=0.02 + sh, armL=24 - 12*k, f1x=14, f2x=-20 - 4*k, f2a=0.3*k, hy=-45, tw=-k, hx=-7*k, two=true})
    elseif style == 'esgrima' and var == 1 then
      -- revés: la hoja cruza al otro hombro
      set(P, {lean=-0.06*k, bend=-0.3*k, armA=2.2*k, swA=2.5*k + sh, armL=20, f1x=17, f2x=-15, hy=-47, tw=-1.5*k, head=0.1*k})
    elseif style == 'esgrima' and var == 2 then
      -- estocada: recoge el brazo, la punta mira al pecho de Montiel
      set(P, {lean=-0.18*k, bend=-0.2*k, armA=0.1, swA=-0.05 + sh, armL=25 - 14*k, f1x=16 - 3*k, f2x=-16, f1a=-0.3*k, hy=-45, tw=-0.9*k, hx=-6*k})
    else
      set(P, {lean=-0.12*k, bend=-0.3*k, f2a=0.25*k, armA=-2.0*k, swA=0.2 - 2.7*k + sh, armL=25, f1x=16, f2x=-16-4*k, hy=-48, tw=-k, hx=-4*k})
    end
    P.glint = k; P.cold = e.feint; P.rate = 40
  elseif st == 'recover' and e.t > 0.1 and (style == 'bruto' or style == 'asta') and e.t < 0.75 then
    -- los pesados se quedan un momento vencidos por su propio golpe, resollando: ahí es donde se les entra
    local pf = sin(t*11)
    set(P, {hy=-43 + pf*0.8, lean=0.2, bend=0.34 + pf*0.05, head=0.3 - pf*0.06, f1x=20, f2x=-19, f2a=0.3, armA=1.0, armL=24, swA=0.75, ox=9, oy=-40 + pf, rate=17, tw=0.5, hx=3})
  elseif st == 'strike' or (st == 'recover' and e.t <= 0.1) then
    -- acabado el golpe lo aguanta un instante y vuelve a la guardia por derecho, sin rearmar el brazo
    local k = st == 'strike' and min(1, e.t/0.08) or 1
    local hit = st == 'strike'
    local fade = max(0, 1-e.t/0.22)
    if style == 'bruto' then
      if var == 1 then
        set(P, {swA=2.9 - 3.1*k, armA=2.7 - 2.5*k, armL=26, lean=0.12 + 0.3*k, bend=-0.2 + 0.55*k, hy=-HIP+6*k, f1x=15+16*k, f2x=-15-8*k, f2a=0.5*k, tw=-1.4 + 2.8*k, hx=4*k, two=true,
                trail=hit and {from=2.9, to=2.9 - 3.1*k, fade=fade} or nil})
      else   -- cae con todo el peso: se dobla entero y se aplasta contra el suelo
        set(P, {swA=0.5*k - 2.9*(1-k), armA=0.25*k - 2.3*(1-k), armL=26, lean=0.15+0.4*k, bend=-0.5 + 1.15*k, hy=-HIP+13*k, f1x=15+22*k, f2x=-15-11*k, f2y=-2*k, f2a=0.6*k, sq=-0.08*k, tw=k*1.4, hx=6*k, head=0.3*k, two=true,
                trail=hit and {from=-2.9, to=0.5*k, fade=fade} or nil})
      end
    elseif style == 'monk' then
      if var == 0 then
        set(P, {swA=0.35*k - 2.5*(1-k), armA=0.2*k - 1.7*(1-k), armL=26, lean=0.08+0.32*k, bend=-0.35+0.85*k, hy=-HIP+8*k, f1x=15+17*k, f2x=-17-7*k, f2a=0.5*k, tw=k, hx=4*k, two=true})
      elseif var == 1 then
        set(P, {swA=2.5 - 2.1*k, armA=1.5 - 0.7*k, armL=25, lean=0.14+0.2*k, bend=0.25+0.1*k, hy=-HIP+13*k, f1x=19+12*k, f2x=-19-6*k, f2a=0.5*k, tw=-1.3+2.5*k, hx=4*k, two=true})
      else
        set(P, {swA=0.02, armA=0.12, armL=12+17*k, lean=0.1+0.38*k, bend=-0.15+0.32*k, hy=-HIP+8*k, f1x=14+22*k, f1a=-0.35*(1-k), f2x=-18-8*k, f2a=0.5*k, tw=k*1.2, hx=6*k, two=true, thrust=hit and fade*k or nil})
      end
    elseif style == 'esgrima' and var == 3 then
      -- descarga el molinete girando sobre sí
      set(P, {yaw=hit and math.cos(2*pi*clamp01(e.t/0.16)) or 1, swA=0.3*k - 2.5*(1-k), armA=0.1*k - 0.9*(1-k), armL=20+8*k, lean=0.1+0.34*k, bend=-0.22+0.5*k, hy=-HIP+7*k, f1x=15+18*k, f2x=-17-7*k, f2y=-5*(1-k), f2a=0.4*k, tw=k*1.2, hx=5*k,
              ox=-24, oy=-70, trail=hit and {from=-2.6, to=0.3*k, fade=fade} or nil})
    elseif style == 'asta' and var ~= 1 then
      set(P, {swA=0.02, armA=0.1, armL=12+17*k, lean=0.1+0.45*k, bend=-0.18 + 0.4*k, hy=-HIP+9*k, f1x=15+24*k, f1a=-0.35*(1-k), f2x=-18-10*k, f2a=0.5*k, tw=k*1.3, hx=7*k, two=true, thrust=hit and fade*k or nil})
    elseif style == 'esgrima' and var == 1 then
      set(P, {swA=2.5 - 2.75*k, armA=2.2 - 2.3*k, armL=20+7*k, lean=0.1+0.28*k, bend=-0.3 + 0.55*k, hy=-HIP+6*k, f1x=15+17*k, f2x=-15-8*k, f2a=0.4*k, tw=-1.5 + 2.7*k, hx=4*k,
              trail=hit and {from=2.5, to=2.5 - 2.75*k, fade=fade} or nil})
    elseif style == 'esgrima' and var == 2 then
      set(P, {swA=0, armA=-0.05, armL=11+18*k, lean=0.12+0.42*k, bend=-0.2 + 0.36*k, hy=-HIP+9*k, f1x=15+24*k, f1a=-0.4*(1-k), f2x=-17-10*k, f2y=-2*k, f2a=0.35*k, tw=k*1.2, hx=6*k, head=-0.15*k, thrust=hit and fade*k or nil})
    else
      -- tajo de arriba abajo: la hoja baja desde donde la armó y deja su estela
      set(P, {swA=0.28*k, armA=-0.05, armL=11+18*k, lean=0.1+0.4*k, bend=-0.3 + 0.6*k, hy=-HIP+8*k, f1x=15+20*k, f2x=-15-11*k, f2y=-2*k, f2a=0.4*k, tw=k*1.2, hx=5*k,
              trail=hit and {from=-2.5, to=0.28*k, fade=fade} or nil})
    end
    P.rate = 50; P.exact = hit
  elseif abs(e.vx) > 20 and (st == 'chase' or st == 'recover') and (e.vx*e.face < 0 or e.ring) then
    -- juego de pies: pasos cortos sin cruzar las piernas ni perderle la cara, adelante o atrás
    local ph = e.runPh*1.6
    set(P, {hy=-HIP + 5 + abs(sin(ph))*1.8, lean=S.lean - 0.05*(e.vx*e.face < 0 and 1 or 0), bend=Wk.bend + sin(ph*2)*0.025, head=0.03,
      f1x=(16 + sin(ph)*7)*S.feet, f1y=-max(0, cos(ph))*6, f1a=-max(0, cos(ph))*0.3, f2x=(-14 + sin(ph-1.3)*7)*S.feet, f2y=-max(0, cos(ph-1.3))*6, f2a=max(0, cos(ph-1.3))*0.35,
      armA=0.4, armL=22, swA=-0.32 + sin(ph)*0.06, ox=-12 + sin(ph)*3, oy=-64, tw=-0.4, rate=30})
    if style == 'bruto' then set(P, {armA=0.8, swA=-1.0 + sin(ph)*0.1, ox=17, oy=-52, bend=0.2, hx=sin(ph)*2.4})
    elseif kind == 'halberd' then set(P, {armA=0.7, swA=-0.35 + sin(ph)*0.04, armL=17, two=true})
    elseif kind == 'monk' then set(P, {armA=0.55, swA=-0.8 + sin(ph)*0.08, armL=18, two=true}) end
  elseif abs(e.vx) > 20 then
    local chase = st == 'chase'
    gait(P, e.runPh, max(abs(e.vx), 45))
    P.f1x, P.f2x = P.f1x*(0.7 + 0.3*S.stride), P.f2x*(0.7 + 0.3*S.stride)
    P.lean = (chase and 0.2 or 0.05) + S.lean + (Wk.lean or 0); P.tw = sin(e.runPh)*(Wk.tw or 0.7)
    P.hx = ((S.sway or 0) + (Wk.sway or 0))*sin(e.runPh)*2.5
    P.hy = P.hy - cos(e.runPh*2)*2.2*((Wk.bob or 1) - 1)
    P.bend = Wk.bend + sin(e.runPh*2 + 0.6)*0.03 + (chase and 0.06 or 0)
    P.f1a, P.f2a = P.f1a*Wk.toe*1.5, P.f2a*Wk.toe*1.5
    if (e.hp or 9) == 1 and (e.maxhp or 1) > 2 then P.f2x = P.f2x*0.55; P.f2y = P.f2y*0.4; P.bend = P.bend + 0.12; P.hx = (P.hx or 0) + 3*max(0, sin(e.runPh)) end   -- malherido, cojea
    if chase or kind == 'elite' then P.armA = 0.45; P.swA = -0.25 + sin(e.runPh)*0.05; P.armL = 23
    elseif kind == 'guard' then P.armA = 0.6; P.swA = -1.38; P.armL = 18                -- de ronda, la espada en alto
    elseif kind == 'halberd' or kind == 'monk' then P.armA = 0.9; P.swA = -1.5; P.armL = 16 -- el asta vertical
    else P.armA = 1.0; P.swA = 0.6; P.armL = 20 end
    P.ox = -6 + cos(e.runPh)*8; P.oy = -54; P.rate = 30
    if style == 'bruto' then P.ox = -4 + cos(e.runPh)*15; P.oy = -44; P.head = 0.18 end      -- el brazo libre cuelga y bracea; la cabeza gacha
  else
    -- plantado, cada uno a su manera
    local b = sin(t*2.2)
    P.hy = -HIP + (S.hy or 0) + b*0.9; P.lean = S.lean; P.f1x = 10*S.feet; P.f2x = -9*S.feet
    local alert = st == 'chase' or st == 'recover'
    P.bend = Wk.bend + b*0.012
    if kind == 'elite' then
      set(P, {armA=0.22, swA=-0.14 + sin(t*2.5)*0.04, armL=25, ox=-13, oy=-50, tw=-0.6})     -- esgrimista: perfilado, mano a la espalda
      if (e.alert or 0) > 0.15 then set(P, {armA=-0.9, swA=-1.57, armL=18, rate=30}) end       -- saludo con la hoja
    elseif kind == 'guard' then
      if alert then set(P, {armA=0.45, swA=-0.3 + b*0.03, armL=23})
      else
        set(P, {armA=0.6, swA=-1.42, armL=18, ox=-8, oy=-50})
        local c = (t + (e.home or 0)*0.01) % 8
        if c > 6 and c < 7.3 then P.ox = 6; P.oy = -84; P.head = -0.35; P.lean = -0.08; P.rate = 8 end  -- bostezo
      end
    elseif kind == 'halberd' then
      set(P, {armA=0.75, swA=-1.5, armL=15, ox=10, oy=-62})
      if (e.alert or 0) > 0 then P.hy = P.hy - abs(sin(e.alert*16))*5 end                        -- golpea el suelo con el asta
    elseif kind == 'monk' then
      set(P, {armA=0.6, swA=-1.52 + sin(t*0.8)*0.02, armL=14, ox=9, oy=-58, head=0.12})
      if alert then       -- hace girar el bastón y lo cruza en guardia
        local c = (t + (e.home or 0)*0.013) % 3.4
        set(P, {armA=0.45, swA=c < 0.8 and -0.75 + 2*pi*c/0.8 or -0.75 + sin(t*3)*0.05, armL=20, head=0, f1x=14, f2x=-14, hy=-47 + b*0.8, two=c >= 0.8, rate=30})
      end
    elseif kind == 'sailor' then
      P.hx = sin(t*1.3)*1.8
      set(P, {armA=0.7, armL=20, swA=(t*5) % 6.283, ox=-8, oy=-50})                              -- juguetea con el cuchillo
      P.exact = true
    else
      set(P, {armA=0.95, swA=0.45, armL=20, ox=12, oy=-62})
      local c = (t + (e.home or 0)*0.017) % 7
      if c > 4.6 and c < 6.2 then set(P, {ox=15, oy=-91, head=sin((c-4.6)*3.9)*0.2, lean=0.08, rate=9})            -- otea con la mano de visera
      elseif c > 2 and c < 2.9 then set(P, {armA=1.2, swA=-0.9, head=0.35, ox=16, oy=-58, rate=10}) end             -- repasa la cuerda
    end
    if alert then
      -- parado frente a Montiel, cada uno provoca a su manera
      if style == 'bruto' then
        local c = sin(t*5.5)
        set(P, {armA=0.55, swA=-0.9 + max(0, c)*0.5, armL=17, ox=14, oy=-60 + max(0, c)*7, lean=S.lean + 0.1, head=0.15, bend=0.16, hx=sin(t*1.6)*2.2, rate=26})   -- se golpea la palma con el arma
      elseif style == 'esgrima' and kind ~= 'elite' then
        local c = (t + (e.home or 0)*0.013) % 3.2
        set(P, {armA=0.4, swA=-0.25 + sin(t*4.3)*0.06, armL=24, f2a=0.15, bend=-0.08, hy=P.hy - abs(sin(t*6))*0.9})
        if c < 0.9 then P.ox = 24 + sin(c*14)*4; P.oy = -66 + cos(c*14)*3; P.rate = 26 end   -- le hace señas con la mano: «ven»
      end
    end
  end
  if e.cheer and st ~= 'dead' and st ~= 'kneel' and st ~= 'still' and abs(e.vx) <= 60 then
    -- ha caído Montiel: levantan el arma y lo celebran
    local c = abs(sin(t*6 + (e.home or 0)))
    set(P, {hy=-HIP - 5*c, sq=0.03*c, lean=-0.06, bend=-0.16, head=-0.25, armA=-1.25 + c*0.15, armL=26, swA=-1.45 + sin(t*12)*0.12, ox=-20, oy=-92 - 6*c, f1x=11, f2x=-11, rate=24})
  elseif (st == 'chase' or st == 'recover') and abs(e.vx) <= 20 and not e.boss and e.hp == 1 and (e.maxhp or 1) > 1 and (st == 'chase' or e.t > 0.3) then
    -- le queda un golpe: encogido, la punta le tiembla y la mano al costado
    set(P, {hy=-46 + sin(t*9)*0.8, lean=-0.1, bend=0.22, head=0.12, armL=17, swA=P.swA + sin(t*34)*0.05, ox=8, oy=-52, f1x=12, f2x=-17, tw=-0.3})
  end
  if (e.flinchT or 0) > 0 and (st == 'chase' or st == 'patrol') then
    -- ve caer a un compañero
    set(P, {lean=-0.2, bend=-0.16, head=-0.2, hy=P.hy + 2, ox=20, oy=-82, rate=40})
  end
  if (st == 'chase' or st == 'wait') and abs(e.vx) <= 20 and not e.cheer then
    local who = e.boss and 'alguacil' or e.sub == 'lujan' and 'lujan' or e.skin
    local c = (t + 1.5) % 5.2
    if who == 'alguacil' then
      if c < 1.3 then set(P, {ox=11 + sin(c*13)*1.5, oy=-86, head=-0.12, lean=-0.05, rate=16}) end                 -- se atusa el bigote
    elseif who == 'lujan' then
      -- la verdadera destreza: recto como una vela, el brazo tendido y la punta trazando círculos
      set(P, {hy=-HIP + 0.5, lean=0, bend=-0.08, f1x=9, f2x=-9, armA=0.02, armL=28, swA=-0.02 + sin(t*2.4)*0.07, ox=-15 + cos(t*2.4), oy=-46, tw=-0.7, rate=14})
      if c < 0.9 then P.ox = 22; P.oy = -72 + sin(c*18)*4; P.head = -0.12; P.rate = 22 end                         -- corrige con el dedo
    elseif who == 'nuno' then
      set(P, {armA=-0.85, armL=22, swA=0.2 + sin(t*3)*0.04, ox=-14, oy=-60, lean=-0.02, bend=-0.12, f1x=15, f2x=-17, hy=-46 + sin(t*3.2)*0.9, tw=-0.6, rate=15})   -- la guardia alta, la misma de Montiel
      if c < 0.8 then P.armA = 0.5; P.swA = -0.2 + 2*pi*c/0.8; P.rate = 34 end
    elseif who == 'serrana' then
      set(P, {ox=-11, oy=-54, hx=sin(t*2)*1.8, lean=0.02, head=-0.08, rate=16})                                    -- mano en la cadera
      if c < 1.1 then P.swA = -0.2 - 4*pi*c/1.1; P.armA = 0.7; P.armL = 21; P.rate = 36 end                       -- y dos molinetes
    elseif who == 'gil' then
      set(P, {hy=-45 - abs(sin(t*7))*2.4, armA=0.9, swA=-0.5 + sin(t*7)*0.1, armL=21, ox=-16, oy=-78, lean=0.1, f1x=17 + sin(t*3.5)*3, f2x=-14 + sin(t*3.5)*3, rate=22})   -- no para quieto
    elseif who == 'blas' then
      if c < 1 then set(P, {head=sin(c*6.283)*0.42, bend=-0.08, lean=0.02, rate=16}) end                           -- se cruje el cuello
    elseif who == 'mondragon' then
      if c < 1.4 then set(P, {armA=-1.0, swA=-1.35 + sin(c*18)*0.12, armL=25, head=-0.25, bend=-0.2, lean=-0.08, rate=20}) end   -- agita el arma en alto
    elseif who == 'vogel' then
      if c < 1.2 then P.hy = P.hy - max(0, sin(c*10.5))*4; P.armA = 0.75 - max(0, sin(c*10.5))*0.5; P.swA = -1.5; P.rate = 32 end  -- golpea el suelo con la contera
    end
  end
  if (e.shove or 0) > 30 and abs(e.vx) <= 20 and e.ground ~= false and st ~= 'dead' and st ~= 'kneel' and st ~= 'hurt' then
    -- empujado en pleno gesto: los pies dan pasitos en vez de resbalar (2.87)
    local ph, k = e.runPh*1.6, min(1, e.shove/90)
    P.f1x = P.f1x + sin(ph)*7*k; P.f1y = (P.f1y or 0) - max(0, cos(ph))*6*k
    P.f2x = P.f2x + sin(ph-1.9)*7*k; P.f2y = (P.f2y or 0) - max(0, cos(ph-1.9))*6*k
  end
  if startle and st ~= 'stun' then P.lean = P.lean - 0.22; P.head = P.head - 0.25; P.hy = P.hy - 3; P.rate = 50; P.bend = (P.bend or 0) - 0.15; P.sq = 0.05 end
  if P.two then
    -- arma a dos manos: la mano libre va al asta, un palmo por detrás de la otra
    P.two = nil
    P.ox = 4 + cos(P.armA)*P.armL*0.5 - cos(P.swA)*7
    P.oy = (P.hy or -HIP) - TORSO + 2 + sin(P.armA)*P.armL*0.5 - sin(P.swA)*7
  end
end

function A.target(e)
  local P = {yaw=1, hx=0, hy=-HIP, lean=0.03, head=0, f1x=10, f1y=0, f2x=-9, f2y=0, armA=1.25, armL=24, swA=0.85, ox=-8, oy=-50, rot=0, rate=13, tw=0, pv=0, bend=0, f1a=0, f2a=0, sq=0}
  local t = e.animT or 0
  if e.kind == 'hero' then
    if (e.sheathK or 0) > 0.5 then P.hide = 'sheath' end
    heroPose(e, P, t)
    local sk = e.sheathK or 0
    if sk > 0.15 and sk < 0.85 and not e.atk then P.armA = 2.55; P.armL = 15; P.swA = 2.4; P.rate = 40 end -- la mano va a la empuñadura
  else
    enemyPose(e, P, t)
  end
  P.head = P.head + (e.look or 0)*0.45
  if e.kind ~= 'hero' and P.bend == 0 and not e.npc then P.bend = (P.lean - 0.04)*0.4 end   -- la tropa: el pecho exagera lo que se inclina el cuerpo
  if not e.dead and e.state ~= 'dead' then P.bend = P.bend + sin(t*2.1 + (e.x or 0)*0.01)*0.012 end   -- respira
  P.wx = max(-1, min(1, (e.vx or 0)*(e.face or 1)/430 + (A.windNow or 0)*(e.face or 1)*-0.8))
  P.wy = e.ground and 0 or max(-1, min(1, (e.vy or 0)/900))
  return P
end

local NUM = {'hx', 'hy', 'lean', 'head', 'f1x', 'f1y', 'f2x', 'f2y', 'armL', 'ox', 'oy', 'tw', 'bend', 'f1a', 'f2a', 'sq', 'yaw'}
local ANG = {'armA', 'swA', 'rot'}
-- Muelle con amortiguación crítica: llega igual de pronto que antes, pero conserva la velocidad que traía cada
-- articulación, así que un gesto enlaza con el siguiente sin arrancar de golpe. Resuelto exacto: no se dispara con pocos fps
local function spring(x, v, w, dt)
  local c = (v + w*x)*dt
  local k = math.exp(-w*dt)
  return (x + c)*k, (v - w*c)*k
end
local function wrap(d) return (d + pi) % (2*pi) - pi end   -- por el camino corto: la espada arma el golpe por detrás
-- qué gesto es: cuando cambia, las posturas exactas (golpes) reparten el salto en unas centésimas
local function gesture(e)
  if e.kind == 'hero' then return e.atk or ((e.finT or 0) > 0 and 'fin') or ((e.rollT or 0) > 0 and 'roll') or (e.bar and 'bar') or (e.wr and 'wr') or (e.vrun and 'vrun') or (e.tap and 'tap') or (e.zip and 'zip') or (e.shim and 'shim') or ((e.parryT or 0) > 0 and 'parry') or ((e.flipT or 0) > 0 and 'flip') or 'libre' end
  return e.state
end
function A.animate(e, dt)
  local Tg = A.target(e)
  local P = e.P
  if not P then Tg.wxv, Tg.wyv = 0, 0; Tg.v, Tg.off, Tg.offv, Tg.fk, Tg.id = {}, {}, {}, e.face, gesture(e); e.P = Tg; return end
  if dt <= 0 then return end
  dt = min(dt, 1/20)
  local w = Tg.rate*2
  local N = {v={}, off={}, offv={}, id=gesture(e)}
  local pv, poff, poffv = P.v or {}, P.off or {}, P.offv or {}
  for _, key in ipairs(NUM) do
    local x, v = spring((P[key] or 0) - Tg[key], pv[key] or 0, w, dt)
    N[key] = Tg[key] + x; N.v[key] = v
  end
  local fresh = not P.exact or P.id ~= N.id
  for _, key in ipairs(ANG) do
    if Tg.exact then
      -- la postura manda, y lo que faltaba para alcanzarla al empezar se va borrando
      local off, ov
      if fresh then off, ov = wrap(P[key] - Tg[key]), (pv[key] or 0)*0.4 else off, ov = poff[key] or 0, poffv[key] or 0 end
      off, ov = spring(off, ov, 75, dt)
      N[key] = Tg[key] + off; N.off[key] = off; N.offv[key] = ov
      N.v[key] = max(-30, min(30, wrap(N[key] - P[key])/dt))
    else
      local x, v = spring(wrap(P[key] - Tg[key]), pv[key] or 0, w, dt)
      N[key] = Tg[key] + x; N.v[key] = v
    end
  end
  N.exact = Tg.exact
  if Tg.exact and Tg.trail then Tg.trail.to = Tg.trail.to + N.off.swA end   -- la estela sale de donde está la hoja
  -- al darse la vuelta el cuerpo gira sobre sí (se estrecha y se abre) en vez de aparecer mirando al otro lado
  -- la vuelta que empieza se acaba, y entre dos pasa un momento: si el rival le cruza por encima no se queda de canto
  local fk, to, wait = P.fk or e.face, P.fto or e.face, max(0, (P.fwait or 0) - dt)
  if to ~= e.face and fk == to and wait <= 0 then to = e.face; wait = 0.2 end
  if fk < to then fk = min(to, fk + dt*19) else fk = max(to, fk - dt*19) end
  N.fk, N.fto, N.fwait = fk, to, wait
  -- pluma y melena: muelle amortiguado, para que rebasen y vuelvan en vez de seguir sin gracia
  for _, key in ipairs{'wx', 'wy'} do
    local x, v = P[key] or 0, P[key..'v'] or 0
    v = v + ((Tg[key]-x)*70 - v*7.5)*dt
    N[key] = max(-1.6, min(1.6, x + v*dt)); N[key..'v'] = v
  end
  -- inercia: la cabeza y el pecho llegan un poco tarde a cada cambio de postura, se pasan y vuelven (muelle)
  do
    local x, v = P.lag or 0, P.lagv or 0
    v = v - ((N.lean - P.lean) + (N.bend - (P.bend or 0))*0.6)*30 - ((N.hx or 0) - (P.hx or 0))*0.5
    v = v + (-x*150 - v*13)*dt
    N.lag = max(-0.3, min(0.3, x + v*dt)); N.lagv = v
  end
  -- el salto y el aterrizaje sacuden la pluma
  N.wyv = N.wyv + ((N.hy or 0) - (P.hy or 0))*0.9
  N.trail, N.thrust, N.glint, N.guard, N.stars, N.rate, N.cold = Tg.trail, Tg.thrust, Tg.glint, Tg.guard, Tg.stars, Tg.rate, Tg.cold
  -- cara: 1 = dolor, 2 = esfuerzo
  if e.kind == 'hero' then
    N.mien = (e.dead or e.hurtT > 0) and 1 or ((e.atk or e.lock or e.charged or (e.clashT or 0) > 0 or (e.capaT or 0) > 0 or (e.finK == 'patada' and (e.finT or 0) > 0.5)) and 2) or nil
  else
    local s = e.state
    N.mien = (s == 'hurt' or s == 'dead' or s == 'stun') and not e.npc and 1 or ((s == 'strike' or s == 'lock' or s == 'charge' or (s == 'windup' and e.t > 0.12)) and 2) or nil
  end
  N.hide, N.noW, N.pv = Tg.hide, Tg.noW or e.noSword, Tg.pv
  if e.noSword then N.trail = nil end                     -- capítulo 7: sin espada
  e.P = N -- tabla nueva en cada fotograma: las imágenes fantasma conservan la suya
end
function A.pose(e) return e.P or A.target(e) end

---------------------------------------------------------------- capa
-- Tela simulada con paso fijo. Sobre cada punto actúan su peso y el aire: la capa cuelga a plomo
-- cuando el personaje está quieto y solo se levanta y ondea con el aire que encuentra al moverse
-- (o con el viento). No atraviesa el cuerpo ni el suelo, y al girar pasa al otro lado con suavidad.
local CAPE_N, CAPE_SEG, CAPE_H = 12, 6.3, 1/180
local function capeLocal(e, P)
  local ux, uy = sin(P.lean), -cos(P.lean)
  local ca = P.lean + (P.bend or 0) + (P.lag or 0)*0.5
  local up = TORSO-2-WAIST
  local x, y = P.hx + ux*WAIST + sin(ca)*up - cos(ca)*6, P.hy + uy*WAIST - cos(ca)*up - sin(ca)*6
  if (e.capaT or 0) > 0.05 then return P.ox*(P.yaw or 1), P.oy end                 -- golpe de capa: la lleva en la mano
  local rot, pv = P.rot or 0, P.pv or 0
  if rot ~= 0 then                                      -- en las volteretas y caídas el enganche da la vuelta con el cuerpo
    local c, s = cos(rot), sin(rot)
    x, y = x*c - (y+pv)*s, x*s + (y+pv)*c - pv
  end
  return x*(P.yaw or 1), y
end

function A.updateCape(e, dt, t)
  local P = A.pose(e)
  local sc = e.sc or (e.kind == 'elite' and 1.08 or 1)
  local cx, feet = e.x+e.w/2, e.y+e.h
  -- el enganche sigue al hombro, pero sin los temblores de la postura ni el salto brusco al girar
  local lx, ly = capeLocal(e, P)
  local ox, oy = e.face*sc*lx, sc*ly
  local o = e.capeO
  if not o then o = {x=ox, y=oy}; e.capeO = o end
  local ka = 1 - math.exp(-((e.capaT or 0) > 0 and 60 or 22)*min(dt, 1/20))
  o.x = o.x + (ox-o.x)*ka; o.y = o.y + (oy-o.y)*ka
  local ax, ay = cx + o.x, feet + o.y
  local c = e.cape
  if not c or #c ~= CAPE_N then
    c = {}
    for i = 1, CAPE_N do c[i] = {x=ax - e.face*i*0.6, y=ay+(i-1)*CAPE_SEG} end
    for i = 1, CAPE_N do c[i].px, c[i].py = c[i].x, c[i].y end
    e.cape = c; e.capeT = 0; e.capeAx, e.capeAy = ax, ay
  end
  local floorY = e.ground and (feet-1.5) or 1e9
  local blow = (e.capaT or 0) > 0.08
  local windX = blow and e.face*2300 or (A.windNow or 0)*520                  -- viento del nivel, en px/s
  e.capeT = min((e.capeT or 0) + min(dt, 1/20), CAPE_H*10)
  local steps = math.floor(e.capeT/CAPE_H)
  if steps < 1 then return end
  e.capeT = e.capeT - steps*CAPE_H
  local h = CAPE_H
  local ax0, ay0 = e.capeAx or ax, e.capeAy or ay
  for s = 1, steps do
    local f = s/steps
    local rx, ry = ax0 + (ax-ax0)*f, ay0 + (ay-ay0)*f   -- el enganche avanza poco a poco dentro del fotograma
    for i = 2, CAPE_N do
      local pt = c[i]
      local u = (i-1)/(CAPE_N-1)
      local vx, vy = (pt.x-pt.px)/h, (pt.y-pt.py)/h
      pt.px, pt.py = pt.x, pt.y
      -- aire: frena el punto respecto al aire que lo rodea; el vuelo de la capa coge más aire que la raíz
      local kd = 2.2 + 1.8*u
      local relx, rely = windX - vx, -vy
      local rel = sqrt(relx*relx + rely*rely)
      -- flameo: solo cuando hay aire que lo provoque, y viaja de los hombros al borde
      local fl = min(rel, 1100)*u*(0.55*sin(t*13 - u*7.5) + 0.3*sin(t*21 + u*13))
      local axx = kd*relx
      local ayy = 1350 + kd*rely + fl
      pt.x = pt.x + vx*h + axx*h*h
      pt.y = pt.y + vy*h + ayy*h*h
    end
    c[1].x, c[1].y = rx, ry
    for it = 1, 5 do
      -- longitud: los dos puntos ceden por igual (la raíz no cede)
      for i = 2, CAPE_N do
        local a, b = c[i-1], c[i]
        local dx, dy = b.x-a.x, b.y-a.y
        local d = sqrt(dx*dx+dy*dy)
        if d > 0.0001 then
          local k = (d-CAPE_SEG)/d
          if i == 2 then b.x = b.x - dx*k; b.y = b.y - dy*k
          else a.x = a.x + dx*k*0.5; a.y = a.y + dy*k*0.5; b.x = b.x - dx*k*0.5; b.y = b.y - dy*k*0.5 end
        end
      end
      -- cuerpo de la tela: no se dobla en pico
      for i = 3, CAPE_N do
        local a, b = c[i-2], c[i]
        local dx, dy = b.x-a.x, b.y-a.y
        local d = sqrt(dx*dx+dy*dy)
        local want = CAPE_SEG*1.9
        if d < want and d > 0.0001 then
          local k = (want-d)/d*0.18
          if i > 3 then a.x = a.x - dx*k; a.y = a.y - dy*k end
          b.x = b.x + dx*k; b.y = b.y + dy*k
        end
      end
      -- cuerpo y suelo: se apoya en la espalda y pasa al otro lado sin saltos
      for i = 2, CAPE_N do
        local b = c[i]
        if b.y > floorY then b.y = floorY; b.x = b.x + (b.px-b.x)*0.3 end
        if b.y > ry + 4 and not blow then
          local back = (cx - b.x)*e.face          -- cuánto queda por detrás del eje del cuerpo
          local need = 6.5*sc
          if back < need then local d = e.face*(need-back)*0.12; b.x = b.x - d; b.px = b.px - d*0.9 end -- empuja sin dar impulso
        end
      end
    end
  end
  e.capeAx, e.capeAy = ax, ay
end

local function drawCape(e, pal, alpha)
  local c = e.cape
  if not c then return end
  -- curva suave por los puntos (Catmull-Rom)
  local X, Y = {}, {}
  for i = 1, CAPE_N-1 do
    local p0, p1, p2, p3 = c[max(1, i-1)], c[i], c[i+1], c[min(CAPE_N, i+2)]
    for s = 0, 1 do
      local u = s*0.5
      local u2, u3 = u*u, u*u*u
      X[#X+1] = 0.5*((2*p1.x) + (-p0.x+p2.x)*u + (2*p0.x-5*p1.x+4*p2.x-p3.x)*u2 + (-p0.x+3*p1.x-3*p2.x+p3.x)*u3)
      Y[#Y+1] = 0.5*((2*p1.y) + (-p0.y+p2.y)*u + (2*p0.y-5*p1.y+4*p2.y-p3.y)*u2 + (-p0.y+3*p1.y-3*p2.y+p3.y)*u3)
    end
  end
  X[#X+1], Y[#Y+1] = c[CAPE_N].x, c[CAPE_N].y
  local n = #X
  -- normales promediadas y con el mismo sentido a lo largo de toda la capa, para que el paño no se retuerza
  local NX, NY = {}, {}
  for i = 1, n do
    local a, b = max(1, i-3), min(n, i+3)
    local dx, dy = X[b]-X[a], Y[b]-Y[a]
    local d = sqrt(dx*dx+dy*dy); if d < 0.001 then d = 1; dx, dy = 0, 1 end
    local nx, ny = -dy/d, dx/d
    if i > 1 and nx*NX[i-1] + ny*NY[i-1] < 0 then nx, ny = -nx, -ny end
    NX[i], NY[i] = nx, ny
  end
  local Lx, Ly, Rx, Ry = {}, {}, {}, {}
  for i = 1, n do
    local u = (i-1)/(n-1)
    local hw = 4.5 + 13*u^0.8
    Lx[i], Ly[i] = X[i]+NX[i]*hw, Y[i]+NY[i]*hw
    Rx[i], Ry[i] = X[i]-NX[i]*hw, Y[i]-NY[i]*hw
  end
  local sk = S.skin[e.skin or e.kind]
  if sk and sk.box.cape then
    local shade = {}
    for i = 1, n do
      local a, b, d = max(1, i-1), i, min(n, i+1)
      local bend = abs((X[d]-X[b])*(Y[b]-Y[a]) - (Y[d]-Y[b])*(X[b]-X[a]))
      shade[i] = 1 - min(0.35, bend*0.035)
    end
    return S.cape(sk, X, Y, Lx, Ly, Rx, Ry, shade, n, alpha)
  end
  local cr, cg, cb = pal.cape[1], pal.cape[2], pal.cape[3]
  for i = 1, n-1 do
    -- los pliegues se oscurecen donde la tela se curva
    local j = min(n-1, i+1)
    local bend = abs((X[j+1]-X[j])*(Y[i+1]-Y[i]) - (Y[j+1]-Y[j])*(X[i+1]-X[i]))
    local m = 0.98 - min(0.3, bend*0.03)
    lg.setColor(cr*m, cg*m, cb*m, alpha)
    lg.polygon('fill', Lx[i], Ly[i], Lx[i+1], Ly[i+1], Rx[i+1], Ry[i+1], Rx[i], Ry[i])
    lg.setColor(cr*0.52, cg*0.52, cb*0.52, alpha*0.85)
    lg.polygon('fill', X[i], Y[i], X[i+1], Y[i+1], (X[i+1]*0.3+Lx[i+1]*0.7), (Y[i+1]*0.3+Ly[i+1]*0.7), (X[i]*0.3+Lx[i]*0.7), (Y[i]*0.3+Ly[i]*0.7))
  end
  lg.setColor(pal.capeHi[1], pal.capeHi[2], pal.capeHi[3], alpha*0.9)
  lg.setLineWidth(1.8)
  local Sx, Sy = Rx, Ry
  if Lx[n] > Rx[n] then Sx, Sy = Lx, Ly end
  local pts = {}
  for i = 1, n do pts[#pts+1] = Sx[i]; pts[#pts+1] = Sy[i] end
  lg.line(pts)
  lg.line(Lx[n], Ly[n], Rx[n], Ry[n])
end

---------------------------------------------------------------- espadachines
-- miembro que se afina de un extremo al otro, con las articulaciones redondeadas
local function taper(x1, y1, x2, y2, w1, w2)
  local dx, dy = x2-x1, y2-y1
  local d = sqrt(dx*dx+dy*dy)
  lg.circle('fill', x1, y1, w1/2)
  if d < 0.05 then return end
  local nx, ny = -dy/d*0.5, dx/d*0.5
  lg.polygon('fill', x1+nx*w1, y1+ny*w1, x2+nx*w2, y2+ny*w2, x2-nx*w2, y2-ny*w2, x1-nx*w1, y1-ny*w1)
  lg.circle('fill', x2, y2, w2/2)
end

-- Pluma de avestruz: raquis curvo y barbas sueltas a ambos lados; se tiende con la carrera,
-- se levanta en la caída y tiembla con el aire. Se dibuja en el marco del sombrero.
local function plume(col, c, t, wx, wy, s, ox, oy, seed)
  local N = 14
  local sx, sy = {}, {}
  local back = 1 + max(0, wx)*0.35
  local lift = 1 - max(0, wx)*0.5 + wy*0.55
  for i = 0, N do
    local k = i/N
    local flut = sin(t*5 + k*4 + seed)*1.4*k*k
    sx[i] = ox + (-2 - 25*k*back - 3*k*k)*s
    sy[i] = oy + (-12*sin(k*pi*0.8)*lift + 15*k*k + flut)*s
  end
  for pass = 1, 2 do
    local side = pass == 1 and -1 or 1
    for i = 1, N do
      local k = i/N
      local dx, dy = sx[i]-sx[i-1], sy[i]-sy[i-1]
      local d = sqrt(dx*dx+dy*dy)+0.001; dx, dy = dx/d, dy/d
      local nx, ny = -dy*side, dx*side
      local len = (3 + 5.4*sin(pi*min(1, k*1.12))^0.7)*s*(side < 0 and 0.75 or 1)
      local a = 0.75 + sin(t*6 + i*1.7 + seed)*0.13 + k*0.25
      local fx, fy = nx*cos(a) + dx*sin(a), ny*cos(a) + dy*sin(a)
      col(c, side < 0 and 0.66 or (0.86 + 0.14*(i % 2)))
      lg.polygon('fill', sx[i]-dx*2.4*s, sy[i]-dy*2.4*s, sx[i]+fx*len, sy[i]+fy*len, sx[i]+dx*2.8*s, sy[i]+dy*2.8*s)
    end
  end
  -- punta: tres barbas finas que se rizan hacia abajo
  for j = 0, 2 do
    local a = 1.1 + j*0.55 + sin(t*5 + j + seed)*0.15
    col(c, 0.8 + j*0.08)
    lg.polygon('fill', sx[N]+1.2*s, sy[N]-1.2*s, sx[N]-cos(a)*(5.5-j)*s, sy[N]+sin(a)*(5.5-j)*s, sx[N]+1.6*s, sy[N]+1.4*s)
  end
  col(c, 0.55); lg.setLineWidth(0.9)
  local pts = {}
  for i = 0, N do pts[#pts+1] = sx[i]; pts[#pts+1] = sy[i] end
  lg.line(pts)
end

-- mode: nil normal, 'rim' contraluz, 'flat' color plano (fantasmas y destellos)
local function body(e, P, pal, mode, flat)
  local function col(c, m, a)
    if mode then lg.setColor(flat) else m = m or 1; lg.setColor(c[1]*m, c[2]*m, c[3]*m, a or 1) end
  end
  local t = e.animT or 0
  local ux, uy = sin(P.lean), -cos(P.lean)
  local px, py = cos(P.lean), sin(P.lean)
  local hx, hy = P.hx, P.hy
  -- la espalda se dobla por la cintura: de ahí para arriba manda el ángulo del pecho
  local ca = P.lean + (P.bend or 0) + (P.lag or 0)*0.5
  local cux, cuy, cpx, cpy = sin(ca), -cos(ca), cos(ca), sin(ca)
  local function at(up, fwd)
    if up <= WAIST then return hx+ux*up+px*fwd, hy+uy*up+py*fwd end
    return hx+ux*WAIST+cux*(up-WAIST)+cpx*fwd, hy+uy*WAIST+cuy*(up-WAIST)+cpy*fwd
  end
  local shx, shy = at(TORSO, 0)
  local hero, elite, helm, archer = e.kind == 'hero', e.kind == 'elite', e.kind == 'guard' or e.kind == 'halberd', e.kind == 'archer'
  local halb, monk = e.kind == 'halberd', e.kind == 'monk'
  local sailor = e.kind == 'sailor'
  local guard = helm or archer or sailor or monk -- tropa: sin galas de caballero
  local detail = not mode

  local tw = P.tw or 0
  local hdx, hdy = at(TORSO+12.5, 1.8)
  local fsx, fsy = at(TORSO-2, 4 + tw*3)
  local reach = min(P.armL, 28.6)
  local hxx, hyy = fsx + cos(P.armA)*reach, fsy + sin(P.armA)*reach
  local e2x, e2y = ik(fsx, fsy, hxx, hyy, 15, 14, 1)
  local sk = S.skin[e.skin or e.kind]
  if sk then
    local J = {at=at, hdx=hdx, hdy=hdy, fsx=fsx, fsy=fsy, ex=e2x, ey=e2y, hx=hxx, hy=hyy, chest=ca, waist=WAIST, lag=P.lag or 0}
    J.bsx, J.bsy = at(TORSO-2, -4 - tw*3)
    J.bex, J.bey, J.box, J.boy = ik(J.bsx, J.bsy, P.ox, P.oy, 15, 14, 1)
    for i = 1, 2 do
      local fx, fy = (i == 1 and P.f1x or P.f2x), (i == 1 and P.f1y or P.f2y) - 4
      local lx, ly = hx + (i == 1 and 2.5 or -2.5)*(1 - tw*0.5*(i == 1 and 1 or -1)), hy
      local kx, ky, ax, ay = ik(lx, ly, fx, fy, THIGH, SHIN, -1)
      J['leg'..i] = {lx=lx, ly=ly, kx=kx, ky=ky, ax=ax, ay=ay, lift=clamp01((-fy-5)/12), fa=(i == 1 and P.f1a or P.f2a) or 0}
    end
    if (hero or elite or e.kind == 'guard') and e.skin ~= 'hachero' and mode ~= 'rim' then
      J.scabbard = function()
        local vx, vy = at(3, -5)
        local x2, y2 = vx-px*27-ux*27+2, vy-py*27-uy*27+3
        if mode then lg.setColor(flat) else lg.setColor(0.09, 0.06, 0.06) end
        lg.setLineWidth(3.4); lg.line(vx, vy, x2, y2)
        if not mode then
          lg.setColor(0.42, 0.28, 0.18); lg.setLineWidth(0.9); lg.line(vx+0.6, vy-0.9, x2+0.6, y2-0.9)
          lg.setColor(pal.gold); lg.setLineWidth(3.6); lg.line(x2+(vx-x2)*0.12, y2+(vy-y2)*0.12, x2, y2)
        end
        if P.hide == 'sheath' then
          if mode then lg.setColor(flat) else lg.setColor(1, 1, 1) end
          S.weapon(e.skin or e.kind, sk, vx+px*7+ux*7, vy+py*7+uy*7, atan2(y2-vy, x2-vx))
        end
      end
    end
    S.body(e.skin or e.kind, sk, P, J, t, function(m) if mode then lg.setColor(flat) else lg.setColor(m, m, m) end end)
    sk.J = J
  else
  -- brazo de atrás
  local bsx, bsy = at(TORSO-2, -5 - tw*3)
  local ex, ey, ox, oy = ik(bsx, bsy, P.ox, P.oy, 15, 14, 1)
  col(pal.body, 0.72); taper(bsx, bsy, ex, ey, 6.8, 5.6); taper(ex, ey, ox, oy, 5.6, 4.4)
  col(pal.leather, 0.8); taper(ex+(ox-ex)*0.62, ey+(oy-ey)*0.62, ox, oy, 5.8, 5); lg.circle('fill', ox, oy, 3)

  -- vaina vacía colgando del tahalí
  if mode ~= 'rim' then
    local vx, vy = at(4, -5)
    col(pal.leather, 0.7); lg.setLineWidth(3)
    lg.line(vx, vy, vx-px*26-ux*24+2, vy-py*26-uy*24+3)
    if P.hide == 'sheath' then -- la ropera, en su vaina: asoma la guarnición
      local gx, gy = vx+px*5+ux*5, vy+py*5+uy*5
      col(pal.gold); lg.setLineWidth(1.8); lg.line(vx, vy, gx+px*5+ux*5, gy+py*5+uy*5)
      lg.circle('fill', gx, gy, 4.2); lg.circle('fill', gx+px*6+ux*6, gy+py*6+uy*6, 2)
      lg.line(gx-ux*6+px*5, gy-uy*6+py*5, gx+ux*6-px*5, gy+uy*6-py*5)
    end
  end

  local function leg(i, m)
    local fx, fy = (i == 1 and P.f1x or P.f2x), (i == 1 and P.f1y or P.f2y) - 4
    local lx, ly = hx + (i == 1 and 2.5 or -2.5)*(1 - tw*0.5*(i == 1 and 1 or -1)), hy
    local kx, ky, ax, ay = ik(lx, ly, fx, fy, THIGH, SHIN, -1)
    col(pal.breeches, m); taper(lx, ly, kx, ky, 11.5, 8.2)             -- gregüescos
    col(pal.boots, m); taper(kx, ky, ax, ay, 7.6, 5.4)                 -- caña de la bota
    local cx, cy = kx+(ax-kx)*0.3, ky+(ay-ky)*0.3
    taper(kx, ky, cx, cy, 10.5, 9.4)                                   -- vuelta de la bota
    -- pie: plano en el suelo, de puntillas al levantarlo
    local lift = clamp01((-fy-5)/12)
    local a = lift*0.75
    local c, s = cos(a), sin(a)
    local function fp(x, y) return ax + x*c - y*s, ay + x*s + y*c end
    local x1, y1 = fp(-3.6, 4); local x2, y2 = fp(10, 4); local x3, y3 = fp(8.5, 1); local x4, y4 = fp(2, -2.4); local x5, y5 = fp(-3.6, -1.5)
    lg.polygon('fill', x1, y1, x2, y2, x3, y3, x4, y4, x5, y5)
    if detail then
      local nx, ny = -(cy-ky), cx-kx; local d = sqrt(nx*nx+ny*ny)+0.001; nx, ny = nx/d, ny/d
      col(pal.boots, m*1.8); lg.setLineWidth(1.2)
      lg.line(kx+nx*5, ky+ny*5, kx-nx*5, ky-ny*5)
      col(pal.boots, m*0.6); lg.setLineWidth(1)                                     -- arrugas del tobillo
      local w1x, w1y = kx+(ax-kx)*0.78, ky+(ay-ky)*0.78
      lg.line(w1x+nx*2.6, w1y+ny*2.6, w1x-nx*2.4, w1y-ny*2.4+1)
      local w2x, w2y = kx+(ax-kx)*0.9, ky+(ay-ky)*0.9
      lg.line(w2x+nx*2.4, w2y+ny*2.4+1, w2x-nx*2.2, w2y-ny*2.2)
      col(pal.breeches, m*1.5, 0.6); lg.setLineWidth(1.2)                           -- pliegue de los gregüescos
      lg.line(lx+1.5, ly+3, lx+(kx-lx)*0.75+2, ly+(ky-ly)*0.75)
      if not guard then
        col(pal.sash, m); lg.circle('fill', kx-nx*4.6, ky-ny*4.6-1, 2.1)            -- liga con lazo
        lg.polygon('fill', kx-nx*4.6, ky-ny*4.6-1, kx-nx*8.5, ky-ny*8.5-3.5, kx-nx*8.5, ky-ny*8.5+2)
      end
      local sx1, sy1 = fp(-3.6, 1.2); local sx2, sy2 = fp(-7.5, 0.2)
      col(pal.gold, m); lg.setLineWidth(1.1); lg.line(sx1, sy1, sx2, sy2); lg.circle('fill', sx2, sy2, 1.3)  -- espuela
      local t1x, t1y = fp(-3.6, 4); local t2x, t2y = fp(10, 4)
      col(pal.boots, m*0.45); lg.setLineWidth(1.3); lg.line(t1x, t1y, t2x, t2y)     -- suela
    end
  end
  leg(2, 0.7)

  -- capa sobre los hombros
  if pal.cape and mode ~= 'rim' then
    col(pal.cape, 0.9)
    local x1, y1 = at(TORSO+3, -10); local x2, y2 = at(TORSO+4, 5); local x3, y3 = at(TORSO-7, 4); local x4, y4 = at(TORSO-13, -11)
    lg.polygon('fill', x1, y1, x2, y2, x3, y3, x4, y4)
  end

  -- jubón: faldones, talle y pecho
  local wx, wy = at(9, 0)
  local cx, cy = at(21, 0.6)
  local bx, by = at(-5, 0)
  col(pal.body, 0.9); taper(bx, by, wx, wy, 18.5, 13)
  col(pal.body); taper(wx, wy, cx, cy, 13, 18.6); taper(cx, cy, shx, shy, 18.6, 16)
  if helm then
    -- peto de acero
    local ax, ay = at(11, 1); local bx2, by2 = at(24, 1.2)
    col(pal.helmet, 0.62); taper(ax, ay, bx2, by2, 13.5, 18.4)
    if detail then local gx, gy = at(21, 4); lg.setColor(1, 1, 1, 0.22); lg.ellipse('fill', gx, gy, 2.6, 6) end
  end
  if detail then
    local x1, y1 = at(9, -6.6); local x2, y2 = at(9, 6.8)
    col(pal.sash); lg.setLineWidth(3.6); lg.line(x1, y1, x2, y2)
    local sx1, sy1 = at(TORSO-1, -6); local sx2, sy2 = at(7, 6.5)
    col(pal.leather, 1.5); lg.setLineWidth(2.6); lg.line(sx1, sy1, sx2, sy2)   -- tahalí
    if sailor then
      col(pal.sash); lg.setLineWidth(1.6)
      for q = 0, 3 do local q1x, q1y = at(12+q*4.4, -6.4-q*0.5); local q2x, q2y = at(12+q*4.4, 6.6+q*0.5); lg.line(q1x, q1y, q2x, q2y) end
    end
    local hx1, hy1 = at(10.5, 3.6); local hx2, hy2 = at(24, 5)
    col(pal.body, 1.55, 0.6); taper(hx1, hy1, hx2, hy2, 4.5, 6.5)             -- pecho a la luz
    local dx1, dy1 = at(10.5, -4); local dx2, dy2 = at(24, -5.4)
    col(pal.body, 0.5, 0.6); taper(dx1, dy1, dx2, dy2, 4, 6)                   -- espalda en sombra
    if not guard then
      col(pal.gold)
      for i = 0, 3 do local qx, qy = at(12+i*4.3, 6.2+i*0.6); lg.circle('fill', qx, qy, 0.95) end
    end
    local kx1, ky1 = at(9, 6.2); col(pal.gold); lg.rectangle('fill', kx1-2, ky1-2.2, 4, 4.4)   -- hebilla
    -- daga de mano izquierda a la espalda
    local g1x, g1y = at(7, -7.5); local g2x, g2y = at(-3, -17); local g3x, g3y = at(11, -3.5)
    col(pal.leather, 1.2); lg.setLineWidth(3); lg.line(g1x, g1y, g2x, g2y)
    col(pal.gold); lg.setLineWidth(1.8); lg.line(g1x, g1y, g3x, g3y); lg.circle('fill', g3x, g3y, 1.6)
    local c1x, c1y = at(8.5, -9.5); local c2x, c2y = at(5.5, -5.5); lg.line(c1x, c1y, c2x, c2y)
    if pal.cape then
      local o1x, o1y = at(TORSO-2, -5); local o2x, o2y = at(TORSO-6, 6.5)
      col(pal.gold); lg.setLineWidth(1.1); lg.line(o1x, o1y, o2x, o2y); lg.circle('fill', o2x, o2y, 1.4)
    end
  end

  leg(1, 1)
  if monk and mode ~= 'rim' then
    -- hábito hasta los tobillos, con cordón
    local k1x, k1y = at(10, -7); local k2x, k2y = at(10, 7.5)
    col(pal.body, 0.9); lg.polygon('fill', k1x, k1y, k2x, k2y, max(P.f1x, P.f2x)+9, -5, min(P.f1x, P.f2x)-9, -5)
    col(pal.body, 0.65); lg.setLineWidth(1.4); lg.line((k1x+k2x)/2, (k1y+k2y)/2, (P.f1x+P.f2x)/2, -6)
    col(pal.sash); lg.setLineWidth(2.2); lg.line(k1x, k1y, k2x, k2y); lg.line(k2x-2, k2y, k2x-1, k2y+16)
  end

  -- cuello, valona y cabeza
  local n1x, n1y = at(TORSO+1, 0.5); local n2x, n2y = at(TORSO+7, 1.5)
  col(pal.skin, 0.85); taper(n1x, n1y, n2x, n2y, 5.2, 4.6)
  if detail then
    if guard then
      lg.push(); lg.translate(n1x+px*0.5, n1y+py*0.5); lg.rotate(P.lean+0.12)
      lg.setColor(0.93, 0.91, 0.86); lg.ellipse('fill', 0, 0, 7.2, 2.4)
      lg.pop()
    else -- valona caída sobre los hombros, con su sombra
      local a1x, a1y = at(TORSO+2.5, -6.5); local a2x, a2y = at(TORSO+3.5, 7.5); local a3x, a3y = at(TORSO-3.5, 9); local a4x, a4y = at(TORSO-2.5, -8)
      lg.setColor(0.72, 0.7, 0.68); lg.polygon('fill', a1x, a1y+1.5, a2x, a2y+1.5, a3x, a3y+1.5, a4x, a4y+1.5)
      lg.setColor(0.95, 0.93, 0.88); lg.polygon('fill', a1x, a1y, a2x, a2y, a3x, a3y, a4x, a4y)
      lg.setColor(0.72, 0.7, 0.68); lg.setLineWidth(1); lg.line((a1x+a2x)/2, (a1y+a2y)/2, (a3x+a4x)/2+1, (a3y+a4y)/2)
    end
  end
  lg.push()
  lg.translate(hdx, hdy); lg.rotate(P.lean*0.45 + P.head)
  col(pal.hair); lg.ellipse('fill', -2.3, 1.6, 5.7, 8.3)
  if not guard then -- melena hasta el cuello, que se mueve con retraso
    local w = (P.wx or 0)*2.5
    lg.polygon('fill', -7.5, 2, -2, 3, -3.5-w, 13, -8.5-w*1.4, 11.5)
    lg.circle('fill', -6.2-w*1.2, 12, 2.6)
  end
  col(pal.skin); lg.ellipse('fill', 0.8, 0, 5.2, 6.6)
  lg.polygon('fill', 5.2, -1.2, 8.4, 1.5, 5.2, 2.6)
  if detail then
    col(pal.skin, 0.72); lg.ellipse('fill', -0.6, 2.2, 3.2, 4.2)      -- sombra de la mejilla
    col(pal.skin, 0.9); lg.ellipse('fill', -1.9, 0.4, 1.4, 2.3)       -- oreja
    col(pal.skin, 1.18); lg.ellipse('fill', 3.4, 0.6, 1.6, 2.2)       -- pómulo a la luz
    col(pal.hair)
    lg.polygon('fill', 0.4, 4.4, 6.3, 4.1, 5.7, 10.6, 2.4, 7.6)        -- perilla
    lg.setLineWidth(1.6); lg.line(4.2, 3.3, 7.6, 3.1, 10.2, 1.5)       -- mostacho
    lg.setLineWidth(1.3); lg.line(3.0, -1.3, 5.3, -1.3)
    lg.setLineWidth(1); lg.line(2.5, -3.0, 5.9, -3.4)
  end
  if monk then
    -- capucha
    col(pal.hat); lg.arc('fill', 'pie', -0.5, 0, 9.6, pi*0.75, pi*2.1, 14); lg.polygon('fill', -9, 0, -11, 11, -3, 8, 1, -9)
    if detail then col(pal.hat, 0.6); lg.setLineWidth(1.2); lg.arc('line', 'open', 0.6, 0.4, 7.4, pi*1.2, pi*2.05, 10) end
  elseif sailor then
    -- pañuelo anudado a la cabeza
    col(pal.hat); lg.arc('fill', 'pie', 0.3, -1.6, 7.2, pi*0.95, pi*2.05, 12)
    lg.polygon('fill', -6, -2, -12, 1, -11, 5, -6.5, 1.5)
    if detail then col(pal.hat, 0.65); lg.setLineWidth(1); lg.line(-6.6, -1.6, 7.4, -1.6) end
  elseif archer then
    -- gorra de paño con pluma corta
    col(pal.hat); lg.ellipse('fill', -0.5, -5.2, 8.6, 4.6); lg.polygon('fill', 3, -4.4, 11.5, -2.6, 3, -1.6)
    if detail then col(pal.hat, 0.7); lg.setLineWidth(1.2); lg.line(-8, -3, 7.5, -3); col(pal.feather); lg.setLineWidth(2); lg.line(-3, -7, -9, -13, -13, -12) end
  elseif helm then
    col(pal.helmet)
    lg.arc('fill', 'pie', 0.5, -2.8, 7.6, pi, 2*pi, 14)
    lg.ellipse('fill', 0.5, -2.8, 12.8, 2.5)
    lg.polygon('fill', 9, -3.6, 16, -8.6, 12.4, -1.6)
    lg.polygon('fill', -8, -3.6, -15, -8.6, -11.4, -1.6)
    lg.setLineWidth(2.3); lg.arc('line', 'open', 0.5, -2.8, 8.8, pi*1.1, pi*1.9, 12)
    if detail then
      lg.setColor(1, 1, 1, 0.4); lg.arc('fill', 'pie', 3, -4.4, 4, pi*1.4, pi*1.95, 6)
      col(pal.helmet, 0.6); lg.setLineWidth(1.2); lg.line(-11, -2.4, 12, -2.4)
    end
  else
    lg.rotate(-0.1)
    col(pal.hat, 0.8); lg.ellipse('fill', -0.5, -4.6, 17.5, 3.9)       -- ala por debajo
    col(pal.hat); lg.ellipse('fill', -0.5, -5.6, 17.5, 3.3)
    lg.polygon('fill', -6.6, -5.5, 6.6, -5.5, 5.6, -13.6, -5.6, -13.6)
    lg.ellipse('fill', 0, -13.6, 5.6, 1.9)
    if detail then
      col(pal.sash); lg.setLineWidth(2.1); lg.line(-6.4, -7.4, 6.4, -7.4)
      col(pal.gold); lg.rectangle('fill', 2.6, -8.6, 2.6, 2.6)
      lg.setColor(1, 0.56, 0.3, 0.55); lg.setLineWidth(1); lg.arc('line', 'open', -0.5, -5.6, 17.5, -0.5, 0.15, 8)  -- canto del ala a contraluz
      col(pal.hat, 1.6); lg.setLineWidth(1); lg.line(-5, -12.6, 4.6, -12.6)
      col(pal.gold); lg.setLineWidth(1); lg.line(-6.4, -6.2, 6.4, -6.2)
      -- dos plumas: una corta de color bajo la grande
      plume(col, pal.sash, t, P.wx or 0, P.wy or 0, 0.62, -3.5, -8.5, 2)
      plume(col, pal.feather, t, P.wx or 0, P.wy or 0, 1, -3, -10, 0)
      col(pal.gold); lg.circle('fill', -3, -9, 1.7)                                      -- broche
    end
  end
  lg.pop()

  -- brazo de la espada
  col(pal.body); lg.circle('fill', fsx, fsy, 5.4)
  taper(fsx, fsy, e2x, e2y, 7.6, 6); taper(e2x, e2y, hxx, hyy, 6, 4.6)
  if detail and not guard then
    col(pal.sash, 0.9); lg.setLineWidth(1.2)
    lg.line(fsx-2, fsy-3.5, fsx+(e2x-fsx)*0.45-2, fsy+(e2y-fsy)*0.45-1.5)   -- acuchillado de la manga
    lg.line(fsx+1.5, fsy-4, fsx+(e2x-fsx)*0.45+1.5, fsy+(e2y-fsy)*0.45-2)
  end
  local gx0, gy0 = e2x+(hxx-e2x)*0.55, e2y+(hyy-e2y)*0.55
  col(pal.leather); taper(gx0, gy0, hxx, hyy, 6.6, 5.2); lg.circle('fill', hxx, hyy, 3.1)   -- guante de manopla
  if detail then
    lg.setColor(0.95, 0.93, 0.88); lg.setLineWidth(1.8)
    local nx, ny = -(hyy-e2y), hxx-e2x; local d = sqrt(nx*nx+ny*ny)+0.001
    lg.line(gx0+nx/d*3.8, gy0+ny/d*3.8, gx0-nx/d*3.8, gy0-ny/d*3.8)
    col(pal.leather, 1.6); lg.setLineWidth(0.9); lg.line(gx0+(hxx-gx0)*0.5+nx/d*2.6, gy0+(hyy-gy0)*0.5+ny/d*2.6, gx0+(hxx-gx0)*0.5-nx/d*2.6, gy0+(hyy-gy0)*0.5-ny/d*2.6)
    if not guard then -- brahón: ala del hombro
      col(pal.body, 1.4); lg.ellipse('fill', fsx+0.5, fsy-1.2, 6.2, 3.6)
      col(pal.sash, 0.95); lg.setLineWidth(1)
      for k = -1, 1 do lg.line(fsx+k*3, fsy-3.8, fsx+k*3.6, fsy+1.4) end
    end
  end

  end
  local function paint(m) if mode then lg.setColor(flat) else lg.setColor(m or 1, m or 1, m or 1) end end

  if e.work == 'mazo' and P.noW and mode ~= 'rim' then            -- el mazo del taller, en la mano (2.83)
    lg.push(); lg.translate(hxx, hyy); lg.rotate(P.swA)
    lg.setColor(0.36, 0.23, 0.12); lg.rectangle('fill', -6, -2, 34, 4); lg.setColor(0.2, 0.2, 0.23); lg.rectangle('fill', 24, -8, 10, 16, 2, 2); lg.setColor(0.5, 0.5, 0.54); lg.rectangle('fill', 24, -8, 10, 2.5)
    lg.pop(); lg.setColor(1, 1, 1)
  end
  if P.hide or P.noW then
    -- sin arma en la mano: envainada o soltada
  elseif (e.skin == 'club' or e.skin == 'hachero') and sk then
    if mode ~= 'rim' then paint(); S.weapon(e.skin, sk, hxx, hyy, P.swA) end                 -- garrote: va entero en la mano
  elseif (halb or monk) and mode ~= 'rim' then
    -- asta larga: alabarda con hacha y pica, o el bastón del monje
    local dx, dy = cos(P.swA), sin(P.swA)
    local nx, ny = -dy, dx
    local b0, b1 = monk and 52 or 44, monk and 62 or 98
    col(pal.steel == nil and pal.leather or (monk and pal.steel or pal.leather), monk and 1 or 1.2); lg.setLineWidth(monk and 4.2 or 3.4)
    lg.line(hxx-dx*b0, hyy-dy*b0, hxx+dx*b1, hyy+dy*b1)
    if sk and detail then lg.setColor(0.62, 0.42, 0.26); lg.setLineWidth(1); lg.line(hxx-dx*b0+nx, hyy-dy*b0+ny, hxx+dx*b1+nx, hyy+dy*b1+ny) end
    if halb then
      local tx, ty = hxx+dx*98, hyy+dy*98
      if sk then paint(); S.weapon(e.skin or e.kind, sk, tx-dx*30, ty-dy*30, P.swA) else
      col(pal.steel)
      lg.polygon('fill', tx-dx*4+nx*2, ty-dy*4+ny*2, tx+dx*26, ty+dy*26, tx-dx*4-nx*2, ty-dy*4-ny*2)                     -- pica
      lg.polygon('fill', tx-dx*18, ty-dy*18, tx-dx*24-nx*20, ty-dy*24-ny*20, tx-dx*8-nx*24, ty-dy*8-ny*24, tx+dx*2-nx*16, ty+dy*2-ny*16, tx, ty)  -- hacha
      lg.polygon('fill', tx-dx*14, ty-dy*14, tx-dx*10+nx*13, ty-dy*10+ny*13, tx-dx*4, ty-dy*4)                            -- gancho
      if detail then lg.setColor(1, 1, 1, 0.5); lg.setLineWidth(1); lg.line(tx-dx*24-nx*20, ty-dy*24-ny*20, tx-dx*8-nx*24, ty-dy*8-ny*24) end
      end
      if P.glint and detail then
        local r = 5 + 13*P.glint + sin(t*30)*2
        lg.setColor(1, 0.3 + 0.6*(1-P.glint), 0.25, 0.95)
        lg.polygon('fill', tx+dx*26-r, ty+dy*26, tx+dx*26, ty+dy*26-r*0.22, tx+dx*26+r, ty+dy*26, tx+dx*26, ty+dy*26+r*0.22)
        lg.polygon('fill', tx+dx*26, ty+dy*26-r, tx+dx*26+r*0.22, ty+dy*26, tx+dx*26, ty+dy*26+r, tx+dx*26-r*0.22, ty+dy*26)
      end
    elseif P.glint and detail then
      local tx, ty = hxx+dx*62, hyy+dy*62
      local r = 5 + 11*P.glint
      lg.setColor(1, 0.5, 0.3, 0.95)
      lg.polygon('fill', tx-r, ty, tx, ty-r*0.22, tx+r, ty, tx, ty+r*0.22); lg.polygon('fill', tx, ty-r, tx+r*0.22, ty, tx, ty+r, tx-r*0.22, ty)
    end
    if P.thrust and P.thrust > 0 and detail then
      local tx, ty = hxx+dx*(halb and 124 or 62), hyy+dy*(halb and 124 or 62)
      lg.setColor(1, 0.95, 0.85, 0.5*P.thrust); lg.polygon('fill', hxx-40, hyy-1, tx, ty-3, tx+24, ty, tx, ty+3, hxx-40, hyy+1)
    end
  elseif sailor and mode ~= 'rim' then
    -- cuchillo de lanzar (lo lleva en la mano salvo cuando acaba de tirarlo)
    if e.state ~= 'reload' then
      local dx, dy = cos(P.swA), sin(P.swA)
      if sk then paint(); S.weapon(e.skin or e.kind, sk, hxx, hyy, P.swA) else
      col(pal.steel); lg.polygon('fill', hxx-dy*1.8, hyy+dx*1.8, hxx+dx*20, hyy+dy*20, hxx+dy*1.8, hyy-dx*1.8)
      col(pal.leather); lg.setLineWidth(3); lg.line(hxx-dx*5, hyy-dy*5, hxx, hyy)
      end
      if P.glint and detail then
        local r = 3 + 8*P.glint
        lg.setColor(1, 0.9, 0.6, 0.9); lg.polygon('fill', hxx+dx*20-r, hyy+dy*20, hxx+dx*20, hyy+dy*20-r*0.25, hxx+dx*20+r, hyy+dy*20, hxx+dx*20, hyy+dy*20+r*0.25)
      end
    end
  elseif archer and mode ~= 'rim' then
    -- ballesta: tablero, arco de acero, cuerda y virote montado
    local dx, dy = cos(P.swA), sin(P.swA)
    local nx, ny = -dy, dx
    if sk then paint(); S.weapon(e.skin or e.kind, sk, hxx, hyy, P.swA) else
    col(pal.leather, 1.1); lg.setLineWidth(3.4); lg.line(hxx-dx*12, hyy-dy*12, hxx+dx*24, hyy+dy*24)
    local bx, by = hxx+dx*20, hyy+dy*20
    col(pal.steel, 0.8); lg.setLineWidth(2.2)
    lg.line(bx+nx*15-dx*6, by+ny*15-dy*6, bx+nx*8, by+ny*8, bx-nx*8, by-ny*8, bx-nx*15-dx*6, by-ny*15-dy*6)
    local armed = e.state == 'aim'
    local sx, sy = hxx+dx*(armed and 2 or 14), hyy+dy*(armed and 2 or 14)
    col(pal.feather, 0.9); lg.setLineWidth(0.9)
    lg.line(bx+nx*15-dx*6, by+ny*15-dy*6, sx, sy, bx-nx*15-dx*6, by-ny*15-dy*6)
    end
    if e.state == 'aim' and detail then
      local sx, sy = hxx+dx*2, hyy+dy*2-2
      lg.setColor(0.95, 0.9, 0.8); lg.setLineWidth(1.5); lg.line(sx, sy, hxx+dx*32, hyy+dy*32-2)
    end
  elseif mode ~= 'rim' then
    local sl = elite and 68 or 64
    local dx, dy = cos(P.swA), sin(P.swA)
    local nx, ny = -dy, dx
    local gx, gy = hxx+dx*3.6, hyy+dy*3.6           -- cruz
    local tx, ty = gx+dx*sl, gy+dy*sl               -- punta
    local qx, qy = hxx-dx*5.6, hyy-dy*5.6           -- pomo
    col(pal.steel)
    local hw = sk and 1.8 or 1.5
    lg.polygon('fill', gx+nx*hw, gy+ny*hw, tx, ty, gx-nx*hw, gy-ny*hw)
    if sk and detail then
      col(pal.steel, 0.6); lg.polygon('fill', gx, gy, tx, ty, gx+nx*hw, gy+ny*hw)
      lg.setColor(1, 1, 1, 0.9); lg.setLineWidth(0.8); lg.line(gx+dx*8, gy+dy*8, tx-dx*4, ty-dy*4)
    elseif detail then
      lg.setColor(1, 1, 1, 0.9); lg.setLineWidth(0.9); lg.line(gx+dx*4, gy+dy*4, tx-dx*6, ty-dy*6)
      lg.setColor(0.12, 0.08, 0.08); lg.setLineWidth(2.6); lg.line(gx, gy, qx, qy)        -- puño
    end
    if sk then paint(); S.weapon(e.skin or e.kind, sk, hxx, hyy, P.swA) else
    col(pal.gold)
    lg.arc('fill', 'pie', gx, gy, 5.4, P.swA+pi*0.5, P.swA+pi*1.5, 10)                    -- cazoleta
    lg.setLineWidth(1.6); lg.line(gx+nx*9, gy+ny*9, gx-nx*9, gy-ny*9)                    -- gavilanes
    lg.circle('fill', gx+nx*9, gy+ny*9, 1.4); lg.circle('fill', gx-nx*9, gy-ny*9, 1.4)
    lg.setLineWidth(1.3); lg.line(gx+nx*7, gy+ny*7, (gx+qx)/2+nx*7, (gy+qy)/2+ny*7, qx+nx*1.5, qy+ny*1.5)  -- guardamano
    lg.circle('fill', qx, qy, 2.3)
    if detail then lg.setColor(1, 1, 1, 0.5); lg.circle('fill', gx-dx*2+nx*1.5, gy-dy*2+ny*1.5, 1.2) end
    end

    if detail then
      if P.trail and P.trail.fade > 0 then
        local a1, a0 = P.trail.to, P.trail.from
        local dir = a1 >= a0 and 1 or -1
        local span = min(abs(a1-a0), 2.3)
        local N = 14
        local r2 = reach + sl + 8
        for i = 1, N do
          local k0, k1 = (i-1)/N, i/N
          local b0, b1 = a1 - dir*span*(1-k0), a1 - dir*span*(1-k1)
          local in0, in1 = r2 - (r2-38)*k0*0.85, r2 - (r2-38)*k1*0.85
          lg.setColor(1, 0.95, 0.85, (k1^1.8)*0.75*P.trail.fade)
          lg.polygon('fill', fsx+cos(b0)*in0, fsy+sin(b0)*in0, fsx+cos(b0)*r2, fsy+sin(b0)*r2,
                             fsx+cos(b1)*r2, fsy+sin(b1)*r2, fsx+cos(b1)*in1, fsy+sin(b1)*in1)
        end
      end
      if P.thrust and P.thrust > 0 then
        lg.setColor(1, 0.95, 0.85, 0.55*P.thrust)
        lg.polygon('fill', hxx-50, hyy-1, tx+10, ty-2.5, tx+28, ty, tx+10, ty+2.5, hxx-50, hyy+1)
      end
      if P.guard then
        local k = e.parryOk and e.parryOk > 0 and 1 or 0.45
        lg.setColor(1, 0.95, 0.8, k)
        lg.setLineWidth(2); lg.arc('line', 'open', hxx-8, hyy-26, 46, -1.1, 1.1, 14)
      end
      if P.glint then
        local g = P.glint
        local r = 5 + 13*g + sin(t*30)*2
        if P.cold then lg.setColor(0.6, 0.85, 1, 0.95) else lg.setColor(1, 0.3 + 0.6*(1-g), 0.25, 0.95) end  -- azulado: es un amago
        lg.polygon('fill', tx-r, ty, tx, ty-r*0.22, tx+r, ty, tx, ty+r*0.22)
        lg.polygon('fill', tx, ty-r, tx+r*0.22, ty, tx, ty+r, tx-r*0.22, ty)
      end
    end
  end
  if sk then paint(); S.swordArm(sk, sk.J) end
  if P.stars and detail then
    for i = 0, 2 do
      local a = t*5 + i*2.094
      lg.setColor(1, 0.9, 0.4, 0.95)
      lg.circle('fill', hdx + cos(a)*17, hdy - 20 + sin(a)*5, 2.4)
    end
  end
end

function A.fighter(e, mode, flat, alpha)
  if e.ghost and not mode then mode, flat = 'flat', e.ghost end          -- figura de recuerdo (capítulo 9): solo su silueta, del color que diga
  local pal = PAL[e.kind]
  local P = A.pose(e)
  local sc = e.sc or (e.kind == 'elite' and 1.08 or 1)
  local cx, fy = e.x+e.w/2, e.y+e.h
  if e.ground and not mode then lg.setColor(0, 0, 0, 0.4); lg.ellipse('fill', cx, fy+1.5, 24*sc, 4.5) end
  if pal.cape and not mode then drawCape(e, pal, alpha or 1) end
  lg.setLineJoin('bevel')
  local passes = mode and {mode} or {'rim', false}
  for _, m in ipairs(passes) do
    lg.push()
    if m == 'rim' then lg.translate(cx+1.5, fy-1.2) else lg.translate(cx, fy) end
    local sq = P.sq or 0
    local wide = (P.fk or e.face)*(P.yaw or 1)
    if abs(wide) < 0.3 then wide = wide < 0 and -0.3 or 0.3 end        -- de canto, pero nunca una raya
    lg.scale(wide*sc*(1 - sq*0.55), sc*(1 + sq))                    -- se aplasta al caer y se estira al saltar
    local pv = P.pv or 0
    lg.translate(0, -pv); lg.rotate(P.rot); lg.translate(0, pv)
    if m and S.skin[e.skin or e.kind] then lg.setShader(S.flat) end
    body(e, P, pal, m or nil, m == 'rim' and RIM or flat)
    if m and S.skin[e.skin or e.kind] then lg.setShader() end
    lg.pop()
  end
end

---------------------------------------------------------------- recursos
function A.init()
  lg = love.graphics
  K.init()
  S.init()
  A.glow, A.gradUp = K.glow, K.gradUp
  -- Torre Farfán (Estefanía González Sánchez, OFL): letra de un libro impreso en Sevilla en 1671. La eligió Pedro.
  -- Solo tiene redonda: la cursiva y los signos que le faltan salen de IM Fell English (OFL).
  local TF, RM, IT = 'font/TorreFarfan.ttf', 'font/IMFeENrm28P.ttf', 'font/IMFeENit28P.ttf'
  local function tf(size) local f = lg.newFont(TF, size); f:setFallbacks(lg.newFont(RM, size)); return f end
  A.fTitle = tf(108)
  A.fBig   = tf(56)
  A.fMid   = tf(36)
  A.fHud   = tf(29)
  A.fText  = lg.newFont(IT, 29)
  A.fSmall = lg.newFont(IT, 23)
  A.fSay   = tf(31)
  A.fName  = tf(21)
  A.fBub   = tf(28)
  A.fCap   = tf(88)
  local vw, vh = 96, 54
  local id = love.image.newImageData(vw, vh)
  for y = 0, vh-1 do for x = 0, vw-1 do
    local dx, dy = (x+0.5)/vw*2-1, (y+0.5)/vh*2-1
    local d = sqrt(dx*dx*0.85 + dy*dy)
    local a = clamp01((d-0.42)/0.85)
    id:setPixel(x, y, 0.02, 0.005, 0.05, a*0.72)
  end end
  A.vignette = lg.newImage(id); A.vignette:setFilter('linear', 'linear')
  local ok, img = pcall(lg.newImage, 'img/portada.jpg')
  if ok then img:setFilter('linear', 'linear'); A.keyArt = img end
end

-- al cambiar de acto: recompone el fondo con el tema del nivel
function A.loadLevel()
  local th = THEMES[L.theme or 'villa']
  F.init(th)
  local r = th.rim or {1, 0.55, 0.3}
  RIM[1], RIM[2], RIM[3] = r[1], r[2], r[3]
  return th
end

---------------------------------------------------------------- puerta y faroles
-- portón de iglesia: dovelas de piedra, tablones claveteados, herrajes de forja y aldaba
local function drawDoor(G, t)
  local d = L.door
  local x, y = d.x, d.y
  local top = y-108
  if K.sprite('doorC', x, y+1, 152, 166, 0.5, 1, 1) then
    if G.doorOpen then
      local k = G.doorT
      local b = K.box.doorO
      lg.setColor(1, 1, 1, k); lg.draw(K.img.doorO, K.oq.doorO, x, y+1, 0, 156/b[3], 166/b[4], b[3]/2, b[4])
      lg.setBlendMode('add')
      local gr = 300 + sin(t*2)*10
      lg.setColor(1, 0.8, 0.45, 0.45*k); lg.draw(A.glow, x-48, y-130, 0, 96/64, 140/64)
      lg.setColor(1, 0.65, 0.28, 0.6*k); lg.draw(A.glow, x-gr, y-70-gr, 0, gr*2/64)
      lg.setColor(1, 0.6, 0.25, 0.35*k); lg.draw(A.glow, x-260, y-16, 0, 300/64, 34/64)
      lg.setBlendMode('alpha')
    end
    return
  end
  -- jambas y arco de dovelas
  for k = 0, 4 do
    K.col('trim', 0.62 + (k % 2)*0.14)
    lg.rectangle('fill', x-52, top+k*21.6, 15, 21); lg.rectangle('fill', x+37, top+k*21.6, 15, 21)
  end
  for k = 0, 8 do
    local a0, a1 = pi + k*pi/9, pi + (k+1)*pi/9
    K.col('trim', 0.62 + (k % 2)*0.14)
    lg.polygon('fill', x+cos(a0)*37, top+sin(a0)*37, x+cos(a0)*52, top+sin(a0)*52, x+cos(a1)*52, top+sin(a1)*52, x+cos(a1)*37, top+sin(a1)*37)
  end
  K.col('trim', 0.95); lg.polygon('fill', x-6, top-36, x+6, top-36, x+8, top-56, x-8, top-56)   -- clave
  K.rim(0.5); lg.setLineWidth(1.4); lg.arc('line', 'open', x, top, 52, pi*1.5, pi*1.95, 10)
  K.col('trim', 0.8); lg.rectangle('fill', x-58, y-5, 116, 5)                                     -- umbral
  if G.doorOpen then
    local k = G.doorT
    lg.setColor(0.2, 0.1, 0.08); lg.rectangle('fill', x-37, top, 74, 108); lg.arc('fill', 'pie', x, top, 37, pi, 2*pi, 18)
    -- interior a la luz de las velas: fondo cálido, resplandor suave y los peldaños a contraluz
    lg.setColor(0.78, 0.46, 0.18, 0.95*k)
    lg.rectangle('fill', x-37, top, 74, 108); lg.arc('fill', 'pie', x, top, 37, pi, 2*pi, 18)
    lg.setBlendMode('add')
    lg.setColor(1, 0.8, 0.45, 0.9*k); lg.draw(A.glow, x-48, y-150, 0, 96/64, 170/64)
    lg.setBlendMode('alpha')
    lg.setColor(0.3, 0.14, 0.08, 0.9*k)
    for st = 0, 2 do lg.rectangle('fill', x-37+st*9, y-9-st*9, 74-st*18, 9) end
    lg.setColor(1, 0.85, 0.55, 0.5*k)
    for st = 0, 2 do lg.rectangle('fill', x-37+st*9, y-9-st*9, 74-st*18, 1.5) end
    K.col('wood', 0.55)                                                                           -- hojas abiertas, de canto
    lg.polygon('fill', x-37, top-20, x-27, top-8, x-27, y, x-37, y); lg.polygon('fill', x+37, top-20, x+27, top-8, x+27, y, x+37, y)
    lg.setBlendMode('add')
    local gr = 300 + sin(t*2)*10
    lg.setColor(1, 0.65, 0.28, 0.6*k); lg.draw(A.glow, x-gr, y-70-gr, 0, gr*2/64)
    lg.setColor(1, 0.6, 0.25, 0.35*k); lg.draw(A.glow, x-260, y-16, 0, 300/64, 34/64)
    lg.setBlendMode('alpha')
  else
    for k = 0, 5 do
      K.col('wood', 0.7 + hash(k, 5)*0.3)
      local px = x-37 + k*12.34
      lg.rectangle('fill', px, top-34, 12.4, 142)
    end
    -- recortar los tablones al arco: la piedra tapa las esquinas
    K.col('wood', 0.45); lg.setLineWidth(1)
    for k = 1, 5 do lg.line(x-37+k*12.34, top-30, x-37+k*12.34, y-5) end
    lg.rectangle('fill', x-1, top-36, 2, 140)
    for _, hy in ipairs{top+8, y-34} do                                                          -- herrajes
      K.col('iron', 1.8); lg.rectangle('fill', x-37, hy, 30, 5); lg.rectangle('fill', x+7, hy, 30, 5)
      lg.polygon('fill', x-7, hy-3, x-1, hy+2.5, x-7, hy+8); lg.polygon('fill', x+7, hy-3, x+1, hy+2.5, x+7, hy+8)
    end
    K.col('bronze', 0.9)
    for r = 0, 3 do for k = 0, 5 do lg.circle('fill', x-31+k*12.34, top+30+r*20, 1.3) end end     -- clavos
    lg.setLineWidth(1.8); lg.circle('line', x+10, y-58, 5); lg.circle('fill', x+10, y-64, 2)      -- aldaba
    -- esquinas de piedra sobre el arco
    for sgn = -1, 1, 2 do
      for k = 0, 5 do
        local a0, a1 = pi*1.5 + sgn*k*pi/12, pi*1.5 + sgn*(k+1)*pi/12
        K.col('trim', 0.66)
        lg.polygon('fill', x+cos(a0)*37, top+sin(a0)*37, x+cos(a1)*37, top+sin(a1)*37, x+cos(a1)*37, top-40, x+cos(a0)*37, top-40)
      end
    end
  end
end

-- farol de forja sobre poste: brazo en voluta, cuerpo de vidrio emplomado y llama
local function drawLantern(c, lit, t)
  local x, y = c.x, c.y
  local px, lx, ly = x-22, x-2, y-92
  local function iron(m) lg.setColor(0.035*m, 0.025*m, 0.05*m) end
  iron(1)
  lg.rectangle('fill', px-9, y-4, 18, 4); lg.rectangle('fill', px-6, y-9, 12, 5)
  lg.polygon('fill', px-3.2, y-9, px+3.2, y-9, px+1.8, y-100, px-1.8, y-100)
  lg.rectangle('fill', px-3.6, y-40, 7.2, 3); lg.rectangle('fill', px-3, y-88, 6, 2.5)
  lg.setLineWidth(2.6); lg.line(px, y-98, px+3, y-110, px+12, y-115, px+19, y-111, lx, ly-12)
  lg.setLineWidth(1.6)
  lg.arc('line', 'open', px+9, y-101, 5.5, -0.3, pi*1.4, 10)                                     -- voluta
  lg.line(lx, ly-12, lx, ly-8)
  local lb = K.box and K.box.lantern
  local function body()
    local s = 40/lb[4]
    if lit then lg.setColor(1, 1, 1) else lg.setColor(0.42, 0.42, 0.55) end
    lg.draw(K.obj, K.oq.lantern, lx, ly-14, 0, s, s, lb[3]/2, 0)
  end
  if lb then body() end
  if lit then
    local fl = 0.8 + 0.12*sin(t*11 + x) + 0.08*sin(t*27 + x*2)
    lg.setBlendMode('add')
    lg.setColor(1, 0.6, 0.24, 0.7*fl); lg.draw(A.glow, lx-210, ly+11-210, 0, 420/64)
    lg.setColor(1, 0.7, 0.3, 0.8*fl); lg.draw(A.glow, lx-60, ly+11-60, 0, 120/64)
    lg.setColor(1, 0.6, 0.25, 0.6*fl); lg.draw(A.glow, lx-170, y-12, 0, 340/64, 30/64)             -- claro sobre las tejas
    lg.setBlendMode('alpha')
    if lb then
      lg.setBlendMode('add'); lg.setColor(1, 0.75, 0.35, 0.9*fl); lg.draw(A.glow, lx-15, ly-3, 0, 30/64, 32/64); lg.setBlendMode('alpha')
      return
    end
    lg.setColor(0.95, 0.6, 0.22, 0.95); lg.polygon('fill', lx-8, ly, lx+8, ly, lx+5.2, ly+22, lx-5.2, ly+22)
    lg.setColor(1, 0.85, 0.5, 0.9*fl); lg.ellipse('fill', lx, ly+12, 4.6, 8.5)
    local sw = sin(t*9 + x)*0.9
    lg.setColor(1, 0.97, 0.8); lg.polygon('fill', lx-2.2, ly+17, lx+2.2, ly+17, lx+1.4+sw*0.4, ly+11, lx+sw, ly+5.5, lx-1.4+sw*0.4, ly+11)
  elseif lb then return
  else
    lg.setColor(0.1, 0.1, 0.16); lg.polygon('fill', lx-8, ly, lx+8, ly, lx+5.2, ly+22, lx-5.2, ly+22)
    lg.setColor(0.4, 0.42, 0.55, 0.35); lg.polygon('fill', lx-6, ly+2, lx-3.5, ly+2, lx-3, ly+19, lx-4.6, ly+19)
  end
  iron(1.4)
  lg.setLineWidth(1.3)
  lg.line(lx-8, ly, lx-5.2, ly+22); lg.line(lx+8, ly, lx+5.2, ly+22); lg.line(lx, ly, lx, ly+22); lg.line(lx-6.8, ly+10, lx+6.8, ly+10)
  lg.polygon('fill', lx-10.5, ly, lx+10.5, ly, lx+3, ly-8, lx-3, ly-8)                            -- tejadillo
  lg.rectangle('fill', lx-1, ly-11, 2, 4); lg.circle('fill', lx, ly-12, 1.6)
  lg.rectangle('fill', lx-6.4, ly+22, 12.8, 2.6); lg.circle('fill', lx, ly+27, 1.8)
  if lit then lg.setColor(1, 0.6, 0.3, 0.6); lg.setLineWidth(1); lg.line(lx+10.5, ly, lx+3, ly-8); lg.line(px+1.8, y-100, px+3.2, y-9) end
end

---------------------------------------------------------------- textos de ayuda
local HINT = {
  heavy  = {kb='Mantén X medio segundo y suelta: golpe fuerte.\nRompe la guardia de una vez y parte tinajas, tablones y cadenas', pad='Mantén el botón X medio segundo y suelta: golpe fuerte.\nRompe la guardia de una vez y parte tinajas, tablones y cadenas', touch='Mantén ESPADA medio segundo y suelta: golpe fuerte.\nRompe la guardia de una vez y parte tinajas, tablones y cadenas'},
  sand   = {kb='El matón tira arena antes de pinchar:\ncúbrete manteniendo V cuando levante la mano', pad='El matón tira arena antes de pinchar:\ncúbrete manteniendo Y cuando levante la mano', touch='El matón tira arena antes de pinchar:\ncúbrete manteniendo PARADA cuando levante la mano'},
  fire   = {kb='La taberna arde: salta las llamas desde las mesas\ny no te quedes atrás, que el fuego avanza', pad='La taberna arde: salta las llamas desde las mesas\ny no te quedes atrás, que el fuego avanza', touch='La taberna arde: salta las llamas desde las mesas\ny no te quedes atrás, que el fuego avanza'},
  climb  = {kb='Arriba está la cadena de la reja: salta al muro,\nagárrate al borde y sube a pulso', pad='Arriba está la cadena de la reja: salta al muro,\nagárrate al borde y sube a pulso', touch='Arriba está la cadena de la reja: salta al muro,\nagárrate al borde y sube a pulso'},
  lamp   = {kb='Un tajo a la argolla y la lámpara cae\nsobre quien pase por debajo', pad='Un tajo a la argolla y la lámpara cae\nsobre quien pase por debajo', touch='Un tajo a la argolla y la lámpara cae\nsobre quien pase por debajo'},
  beams  = {kb='Las vigas no se alcanzan saltando:\nagárrate al borde y sube a pulso', pad='Las vigas no se alcanzan saltando:\nagárrate al borde y sube a pulso', touch='Las vigas no se alcanzan saltando:\nagárrate al borde y sube a pulso'},
  club   = {kb='El garrote no se para ni se aguanta:\nquítate con C y pégale después', pad='El garrote no se para ni se aguanta:\nquítate con B y pégale después', touch='El garrote no se para ni se aguanta:\nquítate con CARRERA y pégale después'},
  planks = {kb='Tablones: ábrelos con el golpe fuerte', pad='Tablones: ábrelos con el golpe fuerte', touch='Tablones: ábrelos con el golpe fuerte'},
  crawl  = {kb='Techo bajo: pasa con el barrido (abajo + C)', pad='Techo bajo: pasa con el barrido (abajo + B)', touch='Techo bajo: pasa con el barrido\n(baja el dedo y pulsa CARRERA)'},
  chain  = {kb='Corta la cadena con el golpe fuerte:\nla compuerta cae y la corriente amaina', pad='Corta la cadena con el golpe fuerte:\nla compuerta cae y la corriente amaina', touch='Corta la cadena con el golpe fuerte:\nla compuerta cae y la corriente amaina'},
  flow   = {kb='Arriba, contra la corriente,\nsolo se avanza con la carrera (C)', pad='Arriba, contra la corriente,\nsolo se avanza con la carrera (B)', touch='Arriba, contra la corriente,\nsolo se avanza con la CARRERA'},
  move   = {kb='Flechas o A / D para moverte', pad='Stick o cruceta para moverte', touch='Usa las flechas de la izquierda'},
  jump   = {kb='Espacio: saltar\n(mantenlo para llegar más alto)', pad='Botón A: saltar\n(mantenlo para llegar más alto)', touch='SALTO: mantenlo para llegar más alto'},
  attack = {kb='X: estocada. Si insistes, el rival para y responde:\nrómpele la guardia o párale tú el golpe', pad='Botón X: estocada. Si insistes, el rival para y responde:\nrómpele la guardia o párale tú el golpe', touch='ESPADA: si insistes, el rival para y responde:\nrómpele la guardia o párale tú el golpe'},
  double = {kb='En el aire, salta otra vez', pad='En el aire, salta otra vez', touch='En el aire, salta otra vez'},
  wall   = {kb='Pégate al muro y salta\nde pared en pared', pad='Pégate al muro y salta\nde pared en pared', touch='Pégate al muro y salta\nde pared en pared'},
  parry  = {kb='V: parada cuando brille su espada, y responde con X.\nMantenla pulsada para cubrirte', pad='Botón Y: parada cuando brille su espada, y responde con X.\nMantenlo pulsado para cubrirte', touch='PARADA cuando brille su espada, y responde con ESPADA.\nMantenla pulsada para cubrirte'},
  dash   = {kb='C: carrera. Salta, vuelve a saltar\ny cruza con ella el vacío', pad='Botón B: carrera. Salta, vuelve a saltar\ny cruza con ella el vacío', touch='CARRERA: salta, vuelve a saltar\ny cruza con ella el vacío'},
  boss   = {kb='El Alguacil guarda la puerta', pad='El Alguacil guarda la puerta', touch='El Alguacil guarda la puerta'},
  archer = {kb='El ballestero avisa antes de tirar:\nesquiva, corta el virote o devuélvelo con la parada', pad='El ballestero avisa antes de tirar:\nesquiva, corta el virote o devuélvelo con la parada', touch='El ballestero avisa antes de tirar:\nesquiva, corta el virote o devuélvelo con la parada'},
  scaffold = {kb='Los andamios van y vienen: espera tu momento', pad='Los andamios van y vienen: espera tu momento', touch='Los andamios van y vienen: espera tu momento'},
  crumble = {kb='Tejas sueltas: no te pares sobre ellas', pad='Tejas sueltas: no te pares sobre ellas', touch='Tejas sueltas: no te pares sobre ellas'},
  ledge = {kb='Si te quedas corto, te agarras al borde.\nEmpuja hacia él o salta para subir', pad='Si te quedas corto, te agarras al borde.\nEmpuja hacia él o salta para subir', touch='Si te quedas corto, te agarras al borde.\nEmpuja hacia él o SALTA para subir'},
  slide = {kb='Abajo + C: barrido. Pasas bajo los tajos\ny derribas al guardia', pad='Abajo + B: barrido. Pasas bajo los tajos\ny derribas al guardia', touch='Baja el dedo con el que te mueves y pulsa CARRERA:\nbarrido bajo los tajos, y derribas al guardia'},
  gate = {kb='La reja se abre cuando cae el último guardia', pad='La reja se abre cuando cae el último guardia', touch='La reja se abre cuando cae el último guardia'},
  spikes = {kb='Ojo con las púas de los muros', pad='Ojo con las púas de los muros', touch='Ojo con las púas de los muros'},
  rewind = {kb='R: rebobinar unos segundos. Tres cargas,\nque se reponen en los faroles', pad='Gatillo izquierdo: rebobinar unos segundos.\nTres cargas, que se reponen en los faroles', touch='ATRÁS: rebobinar unos segundos.\nTres cargas, que se reponen en los faroles'},
  pogo = {kb='En el aire, abajo + X: la punta rebota\nen púas y enemigos', pad='En el aire, abajo + X: la punta rebota\nen púas y enemigos', touch='En el aire, arrastra hacia abajo y pulsa ESPADA:\nla punta rebota en púas y enemigos'},
  belfry = {kb='Sube por dentro del campanario', pad='Sube por dentro del campanario', touch='Sube por dentro del campanario'},
}

local function shadowText(font, text, x, y, w, align, r, g, b, a)
  lg.setFont(font)
  lg.setColor(0.05, 0.02, 0.1, 0.8*(a or 1)); lg.printf(text, x+2, y+2.5, w, align)
  lg.setColor(r, g, b, a or 1); lg.printf(text, x, y, w, align)
end

---------------------------------------------------------------- escena
local darkness
-- oscuridad (L.dark): solo se ve lo que alumbran los faroles. Se pinta en un lienzo pequeño y se multiplica sobre la escena
darkness = function(G, t, W, shx, shy)
  if not L.dark then return end
  local p, cam = G.p, G.cam
  local pcx = p.x + p.w/2
  local k = 0
  for _, z in ipairs(L.dark) do k = max(k, clamp01(min(pcx - z.x0, z.x1 - pcx)/240)) end
  if k <= 0 then return end
  local cw, ch = 320, 180
  if not A.darkCv then A.darkCv = lg.newCanvas(cw, ch) end
  local amb = 1 - (1 - (L.darkAmb or 0.06))*k
  local sx, sy = cw/W, ch/720
  lg.push(); lg.origin()
  lg.setCanvas(A.darkCv); lg.clear(amb, amb, amb*1.15, 1)
  lg.setBlendMode('add')
  local function add(x, y, r, a)
    local qx, qy = x - cam.x + shx, y - cam.y + shy
    local z = G.zoom or 1
    if z > 1.001 and A.zx then qx = (qx - A.zx)*z + A.zx; qy = (qy - A.zy)*z + A.zy; r = r*z end
    local px, py = qx*sx, qy*sy
    if px > -r*sx*1.5 and px < cw + r*sx*1.5 then
      lg.setColor(1, 0.86, 0.66, (a or 1)*k)
      lg.draw(A.glow, px - r*1.35*sx, py - r*1.35*sy, 0, r*2.7*sx/64, r*2.7*sy/64)
      lg.draw(A.glow, px - r*0.7*sx, py - r*0.7*sy, 0, r*1.4*sx/64, r*1.4*sy/64)
    end
  end
  if not L.darkAmb then add(pcx, p.y + 40, 150, 0.55) end               -- lo poco que ve el capitán por sí solo
  if p.charged then add(pcx - p.face*22, p.y - 26, 110, 0.7) end
  for i, c in ipairs(L.checkpoints) do if i > 1 then add(c.x, c.y - 90, i <= G.cp and 250 or 120, i <= G.cp and 1 or 0.5) end end
  for _, l in ipairs(L.lights or {}) do add(l.x, l.y, l.r, 1) end
  for _, e in ipairs(G.enemies) do if e.lamp and e.state ~= 'dead' then add(e.x + e.w/2 - e.face*15, e.y + 48, 230, 1) end end
  if E.story and E.story.lights then E.story.lights(G, E, add) end
  lg.setBlendMode('alpha'); lg.setCanvas(); lg.pop()
  lg.setBlendMode('multiply', 'premultiplied'); lg.setColor(1, 1, 1); lg.draw(A.darkCv, 0, 0, 0, W/cw, 720/ch); lg.setBlendMode('alpha')
end

function A.drawWorld(G, ui, t)
  local W, cam, p = G.W, G.cam, G.p
  T = t
  K.t = t
  A.windNow = G.windNow or 0
  F.draw(G, t)
  if G.night then
    -- la noche cae de golpe: el mismo cielo, azulado, y la luna llena
    lg.setBlendMode('multiply', 'premultiplied'); lg.setColor(0.3, 0.36, 0.62); lg.rectangle('fill', 0, 0, W, 720); lg.setBlendMode('alpha')
    local mx, my = W*0.74, 128
    lg.setBlendMode('add'); lg.setColor(0.6, 0.7, 1, 0.5); lg.draw(A.glow, mx-190, my-190, 0, 380/64); lg.setBlendMode('alpha')
    lg.setColor(0.93, 0.95, 1); lg.circle('fill', mx, my, 46)
    lg.setColor(0.8, 0.84, 0.95, 0.5); lg.circle('fill', mx-13, my-9, 9); lg.circle('fill', mx+15, my+12, 13); lg.circle('fill', mx+8, my-20, 6)
  end
  local night = G.night and true or false
  if night ~= A.isNight then
    A.isNight = night
    local r = night and {0.62, 0.72, 1} or (F.th.rim or {1, 0.55, 0.3})
    RIM[1], RIM[2], RIM[3] = r[1], r[2], r[3]
  end
  lg.push()
  local shx, shy = 0, 0
  if G.shake > 0 then shx = (hash(t*91, 1)-0.5)*G.shake*1.6; shy = (hash(t*77, 2)-0.5)*G.shake*1.6 end
  local z = G.zoom or 1
  if z > 1.001 then          -- remate: la cámara se acerca al punto del golpe (sin salirse de la pantalla)
    local zx = max(W*0.25, min(W*0.75, (G.zoomX or cam.x+W/2) - cam.x))
    local zy = max(240, min(560, (G.zoomY or cam.y+400) - cam.y))
    A.zx, A.zy = zx, zy
    lg.translate(zx, zy); lg.scale(z); lg.translate(-zx, -zy)
  end
  lg.translate(-cam.x+shx, -cam.y+shy)
  local x0, x1 = cam.x-60, cam.x+W+60
  K.view = {x0=x0-40, x1=x1+40, y0=cam.y-80, y1=cam.y+800}
  K.waterY = L.water

  E.drawBack(G, t, A)   -- lo que el capítulo pinta en la lejanía
  -- decorado tras el plano de juego: arquitectura sin colisión, más oscura y algo velada
  K.shade, K.depth, K.haze = 0.36, 0.14, {0.2, 0.1, 0.24}
  for _, b in ipairs(L.back or {}) do
    if b.x + b.w + 80 > x0 and b.x - 80 < x1 then
      if b.kind == 'void' then K.col('void'); lg.rectangle('fill', b.x, b.top, b.w, b.h)
      elseif b.kind == 'interior' then K.interior(b.x, b.top, b.w, b.h)
      else K[b.kind](b.x, b.top + (b.h or 1500), b.w, b.h or 1500, b.seed or b.x, b.wall) end
    end
  end
  -- plano de juego
  K.shade, K.depth = F.th.shade or 0.6, 0
  for _, p in ipairs(L.props or {}) do if p.back then K.prop[p.kind](p) end end
  for i, s in ipairs(L.solids) do
    if s.x+s.w > x0-20 and s.x < x1+20 and (not s.gone or (s.kind == 'gate' and (s.openT or 1) < 1)) then
      ((L.kit and K[L.kit][s.kind]) or K.solid[s.kind])(s, i)
    end
  end
  for _, p in ipairs(L.props or {}) do if not p.back then K.prop[p.kind](p) end end
  for _, h in ipairs(L.hazards or {}) do if not h.wheel and not h.jaw then K.spikes(h.x, h.y, h.w, h.h, h.side) end end
  if not L.kit then for _, lv in ipairs(L.levers or {}) do if not lv.candle then K.lever(lv.x, lv.y, G.flags and G.flags[lv.id]) end end end
  for _, pl in ipairs(L.plates or {}) do K.plate(pl, G.flags and G.flags[pl.id]) end
  for _, tr in ipairs(L.traps or {}) do if tr.kind == 'pendulum' then K.pendulum(tr) elseif tr.kind == 'darts' then K.darts(tr) end end
  K.shade = 1
  drawDoor(G, t)
  for i, c in ipairs(L.checkpoints) do
    if i > 1 and c.x > x0 and c.x < x1 then
      local cc = c
      if c.ride then for _, s in ipairs(L.solids) do if s.name == c.ride then cc = {x=c.x, y=c.y + (s.y-s.by)} end end end
      drawLantern(cc, i <= G.cp, t)
    end
  end
  -- sogas para deslizarse
  for _, r in ipairs(L.ropes or {}) do
    if max(r.x1, r.x2) > x0 and min(r.x1, r.x2) < x1 then
      if not K.ropeLine(r.x1, r.y1, r.x2, r.y2, 7.5, 1) then
      lg.setColor(0.05, 0.03, 0.04); lg.setLineWidth(4.5); lg.line(r.x1, r.y1, r.x2, r.y2)
      lg.setColor(0.62, 0.5, 0.34); lg.setLineWidth(2.4); lg.line(r.x1, r.y1, r.x2, r.y2)
      local n = floor(abs(r.x2-r.x1)/26)
      lg.setColor(0.4, 0.3, 0.2); lg.setLineWidth(1)
      for k = 1, n-1 do local u = k/n; local px, py = r.x1+(r.x2-r.x1)*u, r.y1+(r.y2-r.y1)*u; lg.line(px-2, py-2, px+2, py+2) end
      end
      lg.setColor(RIM[1], RIM[2], RIM[3], 0.5); lg.setLineWidth(1); lg.line(r.x1, r.y1-1.5, r.x2, r.y2-1.5)
    end
  end

  -- carteles de ayuda
  for _, h in ipairs(L.hints) do
    local d = abs(h.x - (p.x+p.w/2))
    if d < 240 and G.st == 'play' then
      local a = clamp01((240-d)/90)
      E.tip((h.txt or HINT[h.id][ui.mode]):gsub('\n', ' '), a)   -- lo dice el cronista, abajo
    end
  end

  -- doblones
  for _, c in ipairs(G.coins) do
    if not c.got and not c.hidden and c.x > x0 and c.x < x1 then
      local y = c.y + sin(t*3 + c.x*0.02)*4
      local rx = abs(cos(t*4 + c.x*0.013))*9 + 1.5
      lg.setBlendMode('add'); lg.setColor(1, 0.65, 0.25, 0.4); lg.draw(A.glow, c.x-34, y-34, 0, 68/64); lg.setBlendMode('alpha')
      local cb = K.box and K.box.coin
      if cb then
        local sx = (rx+1)/(cb[3]/2)
        lg.setColor(0.5, 0.32, 0.08); lg.ellipse('fill', c.x+1.6, y, rx+1, 11)
        lg.setColor(1, 0.96, 0.85); lg.draw(K.obj, K.oq.coin, c.x, y, 0, sx, 11/(cb[4]/2), cb[3]/2, cb[4]/2)
        lg.setBlendMode('add'); lg.setColor(1, 0.85, 0.5, 0.35); lg.draw(K.obj, K.oq.coin, c.x, y, 0, sx, 11/(cb[4]/2), cb[3]/2, cb[4]/2); lg.setBlendMode('alpha')
        lg.setColor(1, 1, 0.85, 0.75*max(0, cos(t*4 + c.x*0.013))^8); lg.ellipse('fill', c.x-rx*0.3, y-4, rx*0.3, 2.4)
      else
      lg.setColor(0.6, 0.4, 0.1); lg.ellipse('fill', c.x, y, rx+1.5, 10.5)
      lg.setColor(0.98, 0.78, 0.3); lg.ellipse('fill', c.x, y, rx, 9)
      if rx > 5 then -- canto y cruz acuñada
        lg.setColor(0.72, 0.5, 0.14); lg.setLineWidth(1.1); lg.ellipse('line', c.x, y, rx*0.72, 6.5)
        lg.line(c.x, y-4, c.x, y+4); lg.line(c.x-rx*0.4, y, c.x+rx*0.4, y)
      end
      lg.setColor(1, 0.95, 0.7, 0.9); lg.ellipse('fill', c.x-rx*0.3, y-3.2, rx*0.32, 2.6)
      end
    end
  end

  E.drawWorld(G, t, A, x0, x1)
  D.draw(A)

  -- enemigos
  for _, e in ipairs(G.enemies) do
    if e.x > x0-100 and e.x < x1+100 then
      if e.state == 'still' then
        A.fighter(e, 'flat', {0.36, 0.26, 0.17, 1})   -- quieto entre las figuras de madera: solo respira
      elseif e.state == 'dead' and e.yield then
        if e.t < 2.2 then A.fighter(e) else A.fighter(e, 'flat', {0.08, 0.05, 0.12, clamp01((2.8-e.t)/0.6)}) end
      elseif e.state == 'dead' then
        if e.t < 0.95 then A.fighter(e) else A.fighter(e, 'flat', {0.08, 0.05, 0.12, clamp01(1-(e.t-0.95)/(e.fall and 1.2 or 0.55))}) end
      elseif e.flash > 0 then
        -- golpe: un filo de luz alrededor y un brillo leve, sin tapar el gesto
        local f = clamp01(e.flash/0.1)
        for _, o in ipairs{{1.5, 0}, {-1.5, 0}, {0, 1.5}, {0, -1.5}} do
          lg.push(); lg.translate(o[1], o[2]); A.fighter(e, 'flat', {1, 0.86, 0.6, 0.6*f}); lg.pop()
        end
        A.fighter(e)
        A.fighter(e, 'flat', {1, 0.85, 0.65, 0.16*f})
      else
        A.fighter(e)
      end
      if e.lamp and e.state ~= 'dead' then
        local lx, ly = e.x+e.w/2 - e.face*15, e.y+48
        K.shade = 1
        if not K.sprite('handlamp', lx, ly+14, nil, 40, 0.5, 1, 1) then
          lg.setColor(0.2, 0.17, 0.12); lg.rectangle('fill', lx-5, ly-8, 10, 16, 2, 2)
          lg.setColor(1, 0.85, 0.45); lg.rectangle('fill', lx-3, ly-5, 6, 10)
        end
        lg.setBlendMode('add'); lg.setColor(1, 0.75, 0.35, 0.45); lg.draw(A.glow, lx-60, ly-60, 0, 120/64); lg.setBlendMode('alpha')
      end
      if e.state == 'sand' and e.t < 0.5 then
        -- el puñado de arena en alto: es el aviso
        local hx, hy = e.x+e.w/2 - e.face*22, e.y - 8 - 20*min(1, e.t/0.5)
        lg.setColor(0.86, 0.72, 0.42, 0.9)
        for i = 0, 5 do lg.circle('fill', hx + sin(t*30 + i*2)*7, hy + cos(t*23 + i*3)*6, 3) end
        lg.setColor(1, 0.9, 0.6, 0.8); lg.setLineWidth(2); lg.circle('line', hx, hy, 12 + 10*sin(t*20)^2)
      end
      -- aguante de la guardia: aparece en cuanto se la tocas
      if e.gmax and e.gmax > 0 and e.state ~= 'dead' and e.state ~= 'kneel' and (e.guard < e.gmax or e.state == 'stun') then
        local bx, by, bw = e.x+e.w/2-22, e.y-34, 44
        lg.setColor(0.03, 0.02, 0.06, 0.75); lg.rectangle('fill', bx-2, by-2, bw+4, 8, 3, 3)
        if e.state == 'stun' then
          lg.setColor(1, 0.35, 0.25, 0.6+0.4*sin(t*18)); lg.rectangle('fill', bx, by, bw, 4, 2, 2)
        else
          lg.setColor(0.75, 0.88, 1); lg.rectangle('fill', bx, by, bw*e.guard/e.gmax, 4, 2, 2)
        end
      end
      if (e.tell or 0) > 0 and e.state == 'windup' then
        -- destello de aviso en la hoja armada: ahora vale parar
        local k = e.tell/0.3
        local gx, gy = e.x+e.w/2 - e.face*16, e.y - 30
        local r = 10 + 26*(1-k)
        if e.sub == 'club' then r = r*1.5; lg.setColor(1, 0.25, 0.18, k) else lg.setColor(1, 0.97, 0.8, k) end   -- rojo: este golpe no se para
        lg.setLineWidth(2.5)
        lg.line(gx-r, gy, gx+r, gy); lg.line(gx, gy-r, gx, gy+r)
        lg.setLineWidth(1.5); lg.line(gx-r*0.5, gy-r*0.5, gx+r*0.5, gy+r*0.5); lg.line(gx-r*0.5, gy+r*0.5, gx+r*0.5, gy-r*0.5)
        lg.setColor(1, 1, 1, k); lg.circle('fill', gx, gy, 3.5*k+1)
      end
      if e.shout and (e.shoutT or 0) > 0 then
        E.bubble(A, e.x+e.w/2, e.y-48, e.x+e.w/2, e.y-14, e.shout, {shout=true, a=clamp01(e.shoutT*4)})
      elseif e.state == 'pistol' then
        -- pistola de rueda: la línea marca el tiro
        local k = clamp01(e.t/0.95)
        local ax, ay = e.x+e.w/2+e.face*30, e.y+30
        if not e.shot then
          aimDots(ax, ay, e.face, 0, k)
          lg.setColor(1, 0.9, 0.6, 0.9*k); lg.circle('fill', ax-e.face*6, ay-5, 2.5+sin(t*40)*1.5)
        end
        lg.setColor(0.12, 0.09, 0.08); lg.setLineWidth(5); lg.line(ax-e.face*12, ay, ax+e.face*8, ay); lg.line(ax-e.face*12, ay, ax-e.face*15, ay+9)
        lg.setColor(0.7, 0.6, 0.4); lg.circle('fill', ax-e.face*5, ay-3, 2.6)
      end
      if e.watch and e.state == 'patrol' and (e.sus or 0) > 0.04 then
        shadowText(A.fBig, '?', e.x+e.w/2-20, e.y-74, 40, 'center', 1, 0.95, 0.75, clamp01(e.sus*2.5))   -- le ha parecido ver algo
      end
      if e.tag and e.state ~= 'dead' and not (e.shout and (e.shoutT or 0) > 0) and e.alert <= 0 and (e.sus or 0) <= 0.04 then
        shadowText(A.fSmall, e.tag, e.x+e.w/2-70, e.y-40, 140, 'center', 0.9, 0.9, 0.95, 0.7)             -- rótulo de figura provisional
      end
      if e.alert > 0 then
        shadowText(A.fBig, '!', e.x+e.w/2-20, e.y-74-(0.6-e.alert)*30, 40, 'center', 1, 0.85, 0.3, clamp01(e.alert*3))
      end
    end
  end

  if p.lock then
    -- espadas trabadas: el aro se cierra sobre el cruce; cuando toca el círculo pequeño, ESPADA
    local lk = p.lock
    local lx, ly = p.x+p.w/2 + p.face*39, p.y + 2
    local r = 15 + 46*max(0, (lk.at - lk.t)/lk.lead)
    local ok = abs(lk.t - lk.at) < lk.win
    lg.setBlendMode('add'); lg.setColor(1, 0.8, 0.45, 0.5 + 0.2*sin(t*40)); lg.draw(A.glow, lx-34, ly-34, 0, 68/64); lg.setBlendMode('alpha')
    lg.setColor(0.05, 0.02, 0.05, 0.55); lg.setLineWidth(6); lg.circle('line', lx, ly, 15)
    if ok then lg.setColor(1, 0.95, 0.6) else lg.setColor(1, 0.9, 0.7, 0.75) end
    lg.setLineWidth(3); lg.circle('line', lx, ly, 15)
    if ok then lg.setColor(1, 1, 0.85) else lg.setColor(1, 0.55, 0.3, 0.9) end
    lg.setLineWidth(ok and 5 or 3); lg.circle('line', lx, ly, r)
    shadowText(A.fText, 'ESPADA', lx-80, ly-104, 160, 'center', 1, ok and 0.95 or 0.8, ok and 0.5 or 0.6, ok and 1 or 0.7)
  end
  do -- la espada cargada brilla cuando ya puede soltarse
    local p = G.p
    if p.charging and not p.dead then
      local k = clamp01(((p.hold or 0) - 0.2)/0.3)
      local gx, gy = p.x+p.w/2 - p.face*22, p.y - 26
      lg.setBlendMode('add')
      if p.charged then
        lg.setColor(1, 0.9, 0.6, 0.7 + 0.25*sin(t*30)); lg.draw(A.glow, gx-46, gy-46, 0, 92/64)
      else
        lg.setColor(1, 0.9, 0.6, 0.35*k); lg.draw(A.glow, gx-26, gy-26, 0, 52/64)
      end
      lg.setBlendMode('alpha')
      if not p.charged then lg.setColor(1, 0.95, 0.8, 0.6); lg.setLineWidth(2); lg.arc('line', 'open', gx, gy, 15, -pi/2, -pi/2 + k*2*pi) end
    end
  end
  do -- lo que suelta el capitán
    local p = G.p
    if p.shout and (p.shoutT or 0) > 0 and not p.dead then
      E.bubble(A, p.x+p.w/2, p.y-48, p.x+p.w/2, p.y-14, p.shout, {shout=true, a=clamp01(p.shoutT*4)})
    end
  end

  -- líneas de puntería de los ballesteros y virotes en vuelo
  for _, e in ipairs(G.enemies) do
    if e.kind == 'archer' and e.state == 'aim' then
      local k = clamp01(e.t/0.95)
      local ax, ay = e.x+e.w/2+e.face*26, e.y+26
      local dx, dy = e.face*cos(e.aimL), sin(e.aimL)
      aimDots(ax, ay, dx, dy, k)
      if e.t > 0.62 then lg.setColor(1, 0.8, 0.6, 0.9); lg.circle('fill', ax+dx*8, ay+dy*8, 3+sin(t*40)*1.5) end
    end
  end
  for _, b in ipairs(G.bolts) do
    local d = sqrt(b.vx*b.vx+b.vy*b.vy)
    local dx, dy = b.vx/d, b.vy/d
    lg.setColor(1, 0.9, 0.7, 0.35); lg.setLineWidth(3); lg.line(b.x-dx*46, b.y-dy*46, b.x-dx*14, b.y-dy*14)
    if b.knife then local a = t*22; dx, dy = cos(a), sin(a) end
    local ks = b.knife and S.skin.sailor
    if ks then lg.setColor(1, 1, 1); S.weapon('sailor', ks, b.x-dx*8, b.y-dy*8, atan2(dy, dx)) else
    if b.shot then lg.setColor(1, 0.8, 0.4); lg.setLineWidth(4); lg.line(b.x-dx*70, b.y-dy*70, b.x, b.y) end
    if b.from == 'player' then lg.setColor(1, 0.85, 0.4) else lg.setColor(0.9, 0.86, 0.8) end
    lg.setLineWidth(2.2); lg.line(b.x-dx*22, b.y-dy*22, b.x, b.y)
    lg.polygon('fill', b.x+dx*5, b.y+dy*5, b.x-dy*3, b.y+dx*3, b.x+dy*3, b.y-dx*3)
    end
  end

  -- héroe y sus imágenes fantasma
  for _, g in ipairs(G.ghosts) do A.fighter(g, 'flat', {0.95, 0.3, 0.28, g.life/0.26*0.45}) end
  if not (p.inv > 0 and not p.dead and not p.lock and p.capaT <= 0 and floor(t*18) % 2 == 0 and p.hurtT <= 0 and G.st == 'play') then
    A.fighter(p)
  end

  -- partículas
  for _, f in ipairs(G.fx) do
    local k = f.life/f.max
    if f.kind == 'spr' then
      if not f.delay then
        if A.fxImg == nil then
          local ok, img = pcall(lg.newImage, 'img/esgrima.png', {mipmaps=true})
          A.fxImg = ok and img or false
          if ok then A.fxQ = {}; local c = img:getWidth()/3; for i = 0, 8 do A.fxQ[i+1] = lg.newQuad((i % 3)*c, floor(i/3)*c, c, c, img:getDimensions()) end end
        end
        if A.fxImg then
          local c = A.fxImg:getWidth()/3
          local sc = f.size/c*(1 + (f.grow or 0)*(1-k))
          local dusty = f.cell == 7 or f.cell == 8
          if not dusty then lg.setBlendMode('add') end
          lg.setColor(1, 1, 1, min(1, k*2.2)*(f.a or 1))
          lg.draw(A.fxImg, A.fxQ[f.cell], f.x, f.y, f.rot or 0, sc*(f.sx or 1), sc*(f.sy or 1), c/2, dusty and c*0.88 or c/2)
          lg.setBlendMode('alpha')
        end
      end
    elseif f.kind == 'dust' then
      if f.puff == nil then f.puff = f.size > 6.5 end
      if f.puff and A.fxImg then
        local c = A.fxImg:getWidth()/3
        local sc = f.size*7/c*(1.5-k*0.5)
        lg.setColor(1, 0.95, 0.9, k*0.55); lg.draw(A.fxImg, A.fxQ[7], f.x, f.y+4, 0, sc*(f.vx < 0 and -1 or 1), sc, c/2, c*0.88)
      else lg.setColor(0.95, 0.78, 0.72, k*0.4); lg.circle('fill', f.x, f.y, f.size*(1.6-k*0.6)) end
    elseif f.kind == 'blade' then
      local a = f.rot + (f.max-f.life)*f.spin
      if f.wood then lg.setColor(0.45, 0.3, 0.17, min(1, k*3)); lg.setLineWidth(3.6) else lg.setColor(0.9, 0.93, 1, min(1, k*3)); lg.setLineWidth(2.6) end
      lg.line(f.x-cos(a)*f.size, f.y-sin(a)*f.size, f.x+cos(a)*f.size, f.y+sin(a)*f.size)
      if not f.wood then lg.setColor(0.88, 0.66, 0.26, min(1, k*3)); lg.circle('fill', f.x-cos(a)*f.size, f.y-sin(a)*f.size, 3.5) end
    elseif f.kind == 'drop' then
      lg.setColor(0.8, 0.9, 1, k*0.8); lg.setLineWidth(f.size); lg.line(f.x, f.y, f.x-f.vx*0.03, f.y-f.vy*0.03)
    elseif f.kind == 'tile' then
      K.col('tile', 0.6, k); lg.rectangle('fill', f.x-f.size/2, f.y-f.size/2, f.size, f.size*0.8, 2, 2)
    elseif f.kind == 'ring' then
      -- la onda va pintada (casilla 9 de esgrima.png)
    else
      if f.kind == 'gold' then lg.setColor(1, 0.8, 0.3, k) else lg.setColor(1, 0.9, 0.65, k) end
      lg.setLineWidth(f.size)
      lg.line(f.x, f.y, f.x-f.vx*0.035, f.y-f.vy*0.035)
    end
  end
  if L.water and not L.waterRooms then K.water(x0, x1, L.water, t) end      -- waterRooms: el agua la pinta el capítulo, sala por sala (11)
  if E.story and E.story.drawFront then E.story.drawFront(G, E, t, A, x0, x1) end      -- lo que el capítulo pinta por delante de los personajes (gentío del 12)
  lg.pop()

  if not L.kit then F.drawFront(G, t); F.particles(G, t) end
  darkness(G, t, W, shx, shy)
  if (p.blindT or 0) > 0 then
    -- arena en los ojos: casi no se ve
    local k = clamp01(p.blindT/0.5)
    lg.setColor(0.74, 0.62, 0.4, 0.93*k); lg.rectangle('fill', 0, 0, W, 720)
    lg.setColor(0.5, 0.4, 0.24, 0.5*k)
    for i = 1, 60 do lg.circle('fill', hash(i, 3, floor(t*12))*W, hash(i, 5, floor(t*12))*720, 2 + hash(i, 9)*5) end
  end
  if G.night or G.dusk then
    local k = G.night and 1 or G.dusk                                    -- G.dusk (0..1): anochece poco a poco (capítulo 5)
    lg.setBlendMode('multiply', 'premultiplied'); lg.setColor(1-0.28*k, 1-0.23*k, 1-0.02*k); lg.rectangle('fill', 0, 0, W, 720); lg.setBlendMode('alpha')
  end
  lg.setColor(1, 1, 1); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54)
  if G.red > 0 then lg.setColor(0.8, 0.05, 0.05, G.red*0.5); lg.draw(A.vignette, 0, 0, 0, W/96, 720/54) end
  if G.flash > 0 then lg.setColor(1, 0.95, 0.85, G.flash*0.6); lg.rectangle('fill', 0, 0, W, 720) end
  if G.fade > 0 then lg.setColor(0.03, 0.01, 0.06, G.fade); lg.rectangle('fill', 0, 0, W, 720) end
  if G.rew then -- rebobinando: velo frío y rayas que corren hacia atrás
    lg.setColor(0.35, 0.55, 0.9, 0.2); lg.rectangle('fill', 0, 0, W, 720)
    lg.setColor(0.8, 0.9, 1, 0.22)
    for i = 1, 14 do lg.rectangle('fill', (hash(i, 7)*W + t*900) % W, hash(i, 9)*720, 60+hash(i, 3)*120, 1.5) end
  end
end

local function diamond(x, y, r) lg.polygon('fill', x, y-r, x+r*0.8, y, x, y+r, x-r*0.8, y) end

function A.drawHud(G, ui, t)
  local W, p = G.W, G.p
  local x, y = ui.hudX, 38
  -- vidas: cruces de Santiago en su venera
  for i = 1, p.maxhp do
    local cx = x + (i-1)*34
    local on = i <= p.hp
    lg.setColor(0.05, 0.02, 0.1, 0.6); lg.circle('fill', cx+1.5, y+2.5, 15.5)
    if not K.icon(on and 'cross' or 'crossOff', cx, y, 32) then
    lg.setColor(0.72, 0.52, 0.2); lg.circle('fill', cx, y, 15)
    if on then lg.setColor(0.95, 0.9, 0.76) else lg.setColor(0.2, 0.15, 0.2) end
    lg.circle('fill', cx, y, 12.6)
    if on then lg.setColor(0.78, 0.1, 0.12) else lg.setColor(0.34, 0.27, 0.33) end
    lg.polygon('fill', cx-2.6, y-1, cx+2.6, y-1, cx, y+11.5)                       -- la hoja
    lg.rectangle('fill', cx-2, y-8, 4, 8)                                          -- el puño
    lg.circle('fill', cx, y-8.6, 2.7); lg.circle('fill', cx-2.6, y-6.6, 1.7); lg.circle('fill', cx+2.6, y-6.6, 1.7)
    lg.rectangle('fill', cx-8, y-4.2, 16, 3.4)                                     -- los gavilanes, con sus lises
    lg.circle('fill', cx-8.6, y-2.5, 2.3); lg.circle('fill', cx+8.6, y-2.5, 2.3)
    lg.circle('fill', cx-7.2, y-5.4, 1.5); lg.circle('fill', cx-7.2, y+0.4, 1.5); lg.circle('fill', cx+7.2, y-5.4, 1.5); lg.circle('fill', cx+7.2, y+0.4, 1.5)
    end
  end
  -- doblones: la moneda con su cruz
  local gx = x + p.maxhp*34 + 26
  lg.setColor(0.05, 0.02, 0.1, 0.6); lg.circle('fill', gx+1.5, y+2.5, 14)
  if not K.icon('doubloon', gx, y, 31) then
  lg.setColor(0.6, 0.4, 0.1); lg.circle('fill', gx, y, 13.5)
  lg.setColor(0.98, 0.78, 0.3); lg.circle('fill', gx, y, 11.5)
  lg.setColor(0.72, 0.5, 0.14); lg.setLineWidth(1.2); lg.circle('line', gx, y, 9)
  lg.rectangle('fill', gx-1.3, y-7, 2.6, 14); lg.rectangle('fill', gx-7, y-1.3, 14, 2.6)
  lg.rectangle('fill', gx-3, y-7.6, 6, 1.8); lg.rectangle('fill', gx-3, y+5.8, 6, 1.8); lg.rectangle('fill', gx-7.6, y-3, 1.8, 6); lg.rectangle('fill', gx+5.8, y-3, 1.8, 6)
  lg.setColor(1, 0.95, 0.7, 0.8); lg.circle('fill', gx-4.5, y-4.5, 2.2)
  end
  shadowText(A.fHud, G.gold..' / '..G.goldMax, gx+20, y-17, 200, 'left', 1, 0.92, 0.75)
  -- cargas de rebobinado: relojes de arena con su armazón de madera
  for i = 1, G.rewMax or 0 do
    local rx = gx + 152 + (i-1)*28
    local on = i <= (G.rewN or 0)
    lg.setColor(0.05, 0.02, 0.1, 0.5); lg.rectangle('fill', rx-8.5, y-12, 20, 28, 2, 2)
    if not K.icon(on and 'glass' or 'glassOff', rx, y, nil, 36, on and 1 or 0.75) then
    lg.setColor(0.5, 0.33, 0.16); lg.rectangle('fill', rx-9.5, y-14, 19, 4, 1, 1); lg.rectangle('fill', rx-9.5, y+11, 19, 4, 1, 1)
    lg.rectangle('fill', rx-8.5, y-11, 2, 23); lg.rectangle('fill', rx+6.5, y-11, 2, 23)
    lg.setColor(0.8, 0.9, 1, 0.35); lg.polygon('fill', rx-5.5, y-10, rx+5.5, y-10, rx, y+0.5); lg.polygon('fill', rx-5.5, y+11, rx+5.5, y+11, rx, y+0.5)
    if on then
      lg.setColor(0.96, 0.82, 0.48); lg.polygon('fill', rx-3.6, y-6.5, rx+3.6, y-6.5, rx, y); lg.polygon('fill', rx-5, y+11, rx+5, y+11, rx, y+6)
    else
      lg.setColor(0.45, 0.42, 0.4); lg.polygon('fill', rx-5.2, y+11, rx+5.2, y+11, rx, y+3)
    end
    end
  end
  if G.hasGun then
    -- la pistola de rueda: cargada, o apagada cuando ya se ha gastado el tiro
    if not (K.box and K.box.pistol) then K.sheet('arenal2') end        -- la pistola sale de la hoja del Arenal
    local on = (G.gunN or 0) > 0
    local px, py = gx + 22, y + 34
    lg.setColor(0.05, 0.02, 0.1, 0.5); lg.rectangle('fill', px-30, py-13, 60, 26, 3, 3)
    if on then K.icon('pistol', px, py, 52, nil, 1) else lg.setColor(0.35, 0.35, 0.4, 1); lg.draw(K.img.pistol, K.oq.pistol, px, py, 0, 52/K.box.pistol[3], 52/K.box.pistol[3], K.box.pistol[3]/2, K.box.pistol[4]/2) end
  end
  if E.story and #E.names > 0 then
    -- nombres escondidos del capítulo (los de la 2.71 no llevan)
    local k, n = E.count()
    local nx = gx + 152 + (G.rewMax or 0)*28 + 22
    if not K.icon('letter', nx, y, 34) then
    lg.setColor(0.1, 0.06, 0.05); lg.rectangle('fill', nx-12, y-9, 24, 18, 2, 2)
    lg.setColor(0.9, 0.84, 0.68); lg.rectangle('fill', nx-10.5, y-7.5, 21, 15, 2, 2)
    lg.setColor(0.72, 0.1, 0.12); lg.circle('fill', nx, y+1, 3.4)
    end
    shadowText(A.fHud, k..' / '..n, nx+20, y-17, 120, 'left', 1, 0.92, 0.75)
  end
  if G.windWarn and G.windHere then shadowText(A.fText, '¡Arrecia el viento!', 0, 150, W, 'center', 0.85, 0.92, 1, 0.6+0.4*sin(t*10)) end
  if G.cpFlash > 0 then
    E.tip('Farol encendido: aquí volverás', clamp01(G.cpFlash*2))
  end
  -- vida del Alguacil
  for _, e in ipairs(G.enemies) do
    if e.kind == 'elite' and not e.sub and e.state ~= 'dead' and e.state ~= 'kneel' and abs(e.x-p.x) < 900 and abs(e.y-p.y) < 320 then
      local bw = 380
      shadowText(A.fHud, L.bossName or 'EL ALGUACIL', 0, 62, W, 'center', 1, 0.9, 0.75)
      lg.setColor(0.05, 0.02, 0.1, 0.8); lg.rectangle('fill', W/2-bw/2-3, 97, bw+6, 16, 4, 4)
      lg.setColor(0.82, 0.13, 0.16); lg.rectangle('fill', W/2-bw/2, 100, bw*max(0, e.hp)/e.maxhp, 10, 3, 3)
    end
  end
  do -- vida de los dos hermanos, una barra por cabeza
    local tw, up = {}, false
    for _, e in ipairs(G.enemies) do
      if ((e.sub == 'twin' and abs(e.x-p.x) < 1000) or ((e.sub == 'vogel' or G.DUELO[e.sub]) and abs(e.x-p.x) < 620)) and abs(e.y-p.y) < 320 then tw[#tw+1] = e; if e.state ~= 'kneel' and e.state ~= 'wait' then up = true end end
    end
    if up then
      shadowText(A.fHud, L.bossName or '', 0, 62, W, 'center', 1, 0.9, 0.75)
      local bw = 190
      for i, e in ipairs(tw) do
        local bx = #tw == 1 and W/2 - bw/2 or W/2 + (i == 1 and -bw-10 or 10)
        lg.setColor(0.05, 0.02, 0.1, 0.8); lg.rectangle('fill', bx-3, 97, bw+6, 16, 4, 4)
        local c = e.tint or {0.82, 0.13, 0.16}
        lg.setColor(c[1]*1.5, c[2]*1.5, c[3]*1.5); lg.rectangle('fill', bx, 100, bw*max(0, e.hp)/e.maxhp, 10, 3, 3)
        shadowText(A.fSmall, (e.label or '')..(e.rage and ' · furioso' or ''), bx, 116, bw, 'center', 1, 0.9, 0.75, 0.9)
      end
    end
  end
  if G.doorOpen and G.st == 'play' and G.doorT < 1 then
    shadowText(A.fText, 'La puerta está abierta', 0, 62, W, 'center', 1, 0.9, 0.7, 0.6+0.4*sin(t*4))
  end
end

local function ornament(cx, y, w)
  lg.setColor(0.9, 0.7, 0.3); lg.setLineWidth(2)
  lg.line(cx-w/2, y, cx-14, y); lg.line(cx+14, y, cx+w/2, y)
  diamond(cx, y, 8)
  lg.circle('fill', cx-w/2, y, 3); lg.circle('fill', cx+w/2, y, 3)
end

function A.drawTitle(G, ui, t)
  local W = G.W
  local ty, my = 118, 262                                  -- alto del título y del menú
  if A.keyArt then                                        -- ilustración a toda pantalla, con el espadachín siempre a la vista
    local iw, ih = A.keyArt:getDimensions()
    local s = max(W/iw, 720/ih)
    lg.setColor(1, 1, 1); lg.draw(A.keyArt, (W-iw*s)*0.9, (720-ih*s)*0.5, 0, s, s)
    ty, my = 20, 556                                       -- arriba y abajo, para no tapar al espadachín
    lg.setColor(0.04, 0.01, 0.08, 0.92); lg.draw(K.gradUp, 0, 440, 0, W, 280/64)
  else
    lg.setColor(0.04, 0.01, 0.08, 0.35); lg.rectangle('fill', 0, 0, W, 720)
  end
  shadowText(A.fMid, 'EL CAPITÁN', 0, ty-14, W, 'center', 1, 0.93, 0.82)
  shadowText(A.fTitle, 'DE LAS SOMBRAS', 4, ty+34, W, 'center', 0.05, 0.02, 0.1, 0.6)
  shadowText(A.fTitle, 'DE LAS SOMBRAS', 0, ty+28, W, 'center', 1, 0.86, 0.5)
  if not A.keyArt then ornament(W/2, 246, 520) else ornament(W/2, my-14, 420) end
  shadowText(A.fText, L.sala and (L.name..' · '..(L.sub or 'para probar las peleas')) or ((L.epilogue and 'Epílogo' or (L.story and 'Capítulo ' or 'Escenario ')..L.num)..' · '..L.name), 0, my, W, 'center', 1, 0.93, 0.82)
  if ui.acts > 1 then
    -- flechas para elegir acto
    local a = 0.6 + 0.4*sin(t*4)
    lg.setColor(1, 0.86, 0.5, L.index > 1 and a or 0.15); lg.polygon('fill', W/2-330, my+16, W/2-306, my+2, W/2-306, my+30)
    lg.setColor(1, 0.86, 0.5, L.index < ui.acts and a or 0.15); lg.polygon('fill', W/2+330, my+16, W/2+306, my+2, W/2+306, my+30)
    local hint = ui.mode == 'touch' and 'Toca a los lados para cambiar' or 'Izquierda / derecha: cambiar'
    shadowText(A.fSmall, hint, 0, my+38, W, 'center', 1, 0.93, 0.82, 0.7)
  end
  shadowText(A.fSmall, require('version'), W-180, 680, 160, 'right', 1, 0.93, 0.82, 0.7)
  local msg = ui.mode == 'touch' and 'Toca en el centro' or 'Pulsa Intro o A'
  shadowText(A.fBig, msg, 0, my+82, W, 'center', 1, 0.95, 0.85, 0.55+0.45*sin(t*3.5))
end

function A.drawPause(G, ui, t)
  local W = G.W
  lg.setColor(0.04, 0.01, 0.08, 0.72); lg.rectangle('fill', 0, 0, W, 720)
  shadowText(A.fBig, 'PAUSA', 0, 150, W, 'center', 1, 0.86, 0.5)
  ornament(W/2, 226, 320)
  local txt
  if ui.mode == 'kb' then
    txt = 'Flechas o A / D: moverse\nEspacio o Z: saltar (doble salto, salto de muro)\nX: espada      C: carrera      V: parada (dos veces: golpe de capa)\nM: silenciar      Esc o P: seguir      R: salir a la portada'
  elseif ui.mode == 'pad' then
    txt = 'Stick o cruceta: moverse\nA: saltar (doble salto, salto de muro)\nX: espada      B: carrera      Y: parada (dos veces: golpe de capa)\nStart: seguir      B o SELECT: salir a la portada'
  else
    txt = 'Flechas: moverse\nSALTO: doble salto y salto de muro\nESPADA, CARRERA y PARADA a la derecha\nPARADA dos veces: golpe de capa\nToca arriba para seguir'
  end
  txt = txt..(D.on and '\nLa Urraca: A salta, X pincha con la daga, SELECT la deja' or '\nSegundo jugador: pulsa Y en su mando y lleva a la Urraca')
  shadowText(A.fText, txt, 0, 262, W, 'center', 1, 0.93, 0.82)
  if ui.mode ~= 'kb' and ui.mode ~= 'pad' then                -- táctil: el tercio de abajo es el botón de salir
    lg.setColor(0.93, 0.85, 0.66, 0.92); lg.rectangle('fill', W/2 - 250, 560, 500, 70, 10, 10)
    lg.setColor(0.35, 0.22, 0.1); lg.setLineWidth(3); lg.rectangle('line', W/2 - 250, 560, 500, 70, 10, 10)
    lg.setFont(A.fText); lg.setColor(0.25, 0.12, 0.06); lg.printf('Salir a la portada y elegir capítulo', W/2 - 250, 580, 500, 'center')
  end
end

function A.drawEnd(G, ui, t)
  local W = G.W
  lg.setColor(0.04, 0.01, 0.08, min(0.78, G.endT*1.2)); lg.rectangle('fill', 0, 0, W, 720)
  local a = clamp01(G.endT-0.3)
  shadowText(A.fBig, L.epilogue and 'Fin' or L.story and 'Fin del capítulo '..L.num or 'Fin del escenario', 0, 170, W, 'center', 1, 0.86, 0.5, a)
  local s = floor(G.t)
  local txt = string.format('Doblones: %d de %d      Tiempo: %d:%02d', G.gold, G.goldMax, floor(s/60), s % 60)
  if E.story and #E.names > 0 then local k, n = E.count(); txt = txt..string.format('      Nombres: %d de %d', k, n) end
  shadowText(A.fText, txt, 0, 290, W, 'center', 1, 0.93, 0.82, a)
  shadowText(A.fText, L.outro or 'Continuará…', 0, 340, W, 'center', 1, 0.93, 0.82, a)
  if G.endT > 1.5 then
    local msg = ui.mode == 'touch' and 'Toca para seguir' or 'Pulsa Intro o A para seguir'
    shadowText(A.fBig, msg, 0, 450, W, 'center', 1, 0.95, 0.85, 0.55+0.45*sin(t*3.5))
  end
end

A.PAL = PAL
return A
