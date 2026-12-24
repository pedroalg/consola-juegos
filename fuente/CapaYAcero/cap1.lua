-- Capítulo 1: Los tejados de Madrid. Guion, disparadores y sucesos sobre el nivel1 (ver escena.lua).
-- Solo datos y pequeñas funciones: lo que se dice, dónde y cuándo.
local S = require 'sfx'
local C = {}
local abs, min, max, sin, cos, floor = math.abs, math.min, math.max, math.sin, math.cos, math.floor

local M, CE, U, I, B = 'MONTIEL', 'CERRILLO', 'LA URRACA', 'IBARRA', 'BRACAMONTE'
local function off(who, txt) return {who=who, txt=txt, off=true} end
local function say(who, txt) return {who=who, txt=txt} end
local function note(txt) return {txt=txt} end

---------------------------------------------------------------- nombres escondidos
-- soldados de la compañía de Montiel, muertos y todavía en nómina
C.names = {
  {id='c1_cuellar', x=3130, y=-6, name='Antón de Cuéllar', role='Tambor. Quince años.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c1_machuca', x=11005, y=-575, name='Pero Machuca', role='Cocinero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c1_arteta', x=17480, y=-690, name='Martín Arteta', role='Piquero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
  {id='c1_leal', x=21940, y=14, name='Gaspar Leal', role='Mosquetero.', txt='Uno de tus cuarenta y tres soldados muertos.'},
}

---------------------------------------------------------------- escenas
local function nightfall(G, E)
  -- tras la campana: de noche, en el tejado vecino, con la ronda detrás
  local p = G.p
  G.night = true
  p.x = 11352 - p.w/2; p.y = -380 - p.h; p.vx, p.vy = 0, 0; p.ground = true; p.face = 1
  p.hp = p.maxhp; G.rewN = G.rewMax; G.hist = {}
  for i, c in ipairs(G.L.checkpoints) do if c.x == 11390 then G.cp = max(G.cp, i) end end
  G.snapCamera()
  if C.ibarra then C.ibarra.state = 'dead' end
  E.setGoal('Escapa por los tejados', {x=22800, y=-140}, 'Salida')
end

-- Lenguaje llano y frases cortas (lo pidió Pedro). Solo paran el juego el arranque (una frase), la campana y el final.
-- Las tres se cuentan como páginas de cómic: {page={anchos}} y luego una viñeta por paso.
-- En says: {quién, frase, x=, y= (a dónde apunta el pico, en fracción de la viñeta), at= (borde de la caja), cx=}
C.scenes = {
  intro = {
    {page={1}},
    {panel={img='v_torre', fy=0, cap='Madrid, 1628', big=true,
      says={{M, 'Me pagan por recoger un libro en esa torre.', x=0.4, y=0.22, at=0.36, cx=0.6}}}},
    {page=false, fn=function(G, E) E.setGoal('Llega a la torre', {x=11160, y=-430}, 'Torre') end},
  },

  contador = {
    {page={1, 1, 1}},
    {panel={img='v_libro', fx=0.4, says={
      {I, 'Toma el libro. Alguien cobra la paga de mil soldados muertos.', x=0.2, y=0.4, at=0.58, cx=0.42},
      {I, 'Me han matado por saberlo. Ahora irán a por ti.', x=0.2, y=0.4, at=0.82, cx=0.5, notail=true}}},
      fn=function(G, E) if C.ibarra then C.ibarra.state = 'dead' end end},
    {panel={img='v_campana', fx=0.3, cap='Los guardias rodean la torre.',
      says={{M, '¡La campana los distraerá!', x=0.24, y=0.36, at=0.62, cx=0.45}}},
      prompt='Tira de la soga', n=3, each=function(G, E, n)
        if n < 3 then S.play('rope', 0.7, 0.8); G.shake = 6
        else S.play('bell', 1); G.shake = 16; G.flash = 0.7 end
      end},
    {panel={img='caida', fx=0.29, foot='La soga se rompe. ¡Caes al vacío!'}, prompt='Rebobina', need='rew'},
    {page=false, fn=nightfall},
  },

  final = {
    {page={1.25, 0.85, 1.1}},
    {panel={img='sacristia', says={
      {M, 'En el libro están mis 43 soldados. Muertos. Y todos cobran.', x=0.42, y=0.5, at=0.6, cx=0.4},
      {U, '¿Y quién se queda el dinero?', x=0.86, y=0.3, at=0.25, cx=0.68}}}},
    {panel={img='v_cuentas', fx=0.6, says={
      {M, 'Uno firmó hace un mes, en Sevilla. ¡Está vivo!', x=0.75, y=0.06, at=0.16, cx=0.5}}}},
    {panel={img='gabinete', fx=0.3, cap='En un palacio de Madrid...', foot='Alguien ya sabe que tienes el libro.'}},
    {page=false, img='negro', snd={'bell', 0.8}}, {title='Capítulo 2', sub='Sevilla'},
    {fn=function(G, E) G.st = 'end'; G.endT = 0; S.play('fanfare', 0.6) end},
  },
}

-- quién dice cada frase suelta, para ponerle el bocadillo encima
function C.who(G, E, who)
  local p = G.p
  if who == M then return p end
  if who == I then return C.ibarra end
  if who == U then
    local a, b = C.urraca, C.urraca2
    if not a or a.hidden then return b end
    return (b and abs(b.x-p.x) < abs(a.x-p.x)) and b or a
  end
  local best, bd
  for _, e in ipairs(G.enemies) do
    if e.state ~= 'dead' and ((who == B) == (e.boss and true or false)) then
      local d = abs(e.x-p.x)
      if d < 1100 and (not bd or d < bd) then best, bd = e, d end
    end
  end
  return best
end

---------------------------------------------------------------- disparadores por lugar
local function zoneDead(G, z)
  for _, e in ipairs(G.enemies) do if e.zone == z and e.state ~= 'dead' then return false end end
  return true
end

C.triggers = {
  {id='corchete1', x0=1990, x1=2250, y0=470, y1=490, say={{'GUARDIA', '¡Alto! ¡El del antifaz!'}}},
  {id='urraca1', x0=8704, x1=8900, y0=370, y1=390, fn=function(G, E)
    E.walk(C.urraca, {{8790, 380}, {8935, 380}, {9110, 380, h=90}, {9335, 380}}, 400)
  end, say={{U, 'Te he quitado la bolsa. ¡Cógeme si puedes!'}}},
  {id='urraca2', x0=9120, air=true, fn=function(G, E)
    E.walk(C.urraca, {{C.urraca.x+14, 380}, {9335, 380}, {9495, 400, h=70}, {9695, 350, h=90}, {9895, 400, h=70}, {10135, 420, h=90}, {10270, 420}, {10330, 130, h=30}}, 410,
      function(n) n.hidden = true end)
  end},
  {id='bolsa', x0=10110, x1=10500, y0=410, y1=430, fn=function(G, E)
    if C.coin then C.coin.hidden = false end
  end, say={{U, 'Corres bien. Toma, te dejo una moneda.'}}},
  {id='contador', x0=11060, x1=11260, sup='p5', scene='contador'},
  {id='tregua', x0=15560, x1=15700, sup='r1', say={{U, 'Conozco una salida: la iglesia de San Felipe. Sigue por los tejados.'}}},
  {id='desvan', x0=21040, x1=21200, y0=110, y1=130, say={{M, 'Estatuas de madera... Alguna respira.'}}},
  {id='bracamonte', x0=22750, x1=23000, y0=-110, y1=-90, fn=function(G, E) E.setGoal('Vence al alguacil', function(G) for _, e in ipairs(G.enemies) do if e.boss then return e end end end) end, say={
    {B, 'Soy el alguacil Bracamonte. Dame el libro y la espada.'}}},
}

---------------------------------------------------------------- sucesos
C.on = {
  turno = function(G, E) if E.once('turno') then E.say(B, 'Primero, mis hombres.') end end,
  fase2 = function(G, E) E.q = {}; E.say(B, 'Ahora yo. Aviso cada golpe: así de bueno soy.') end,
  fase3 = function(G, E) E.q = {}; E.say(B, '¡Se acabaron las reglas!') end,
  bossdown = function(G, E)
    E.q = {}; E.setGoal('Sal por la puerta', {x=G.L.door.x, y=G.L.door.y-60}, 'Puerta')
    E.say{{B, 'Me rindo. Vete.'}}
  end,
  door = function(G, E) E.setGoal(nil); return E.play('final') end,
}

---------------------------------------------------------------- vida del capítulo
function C.setup(G, E)
  G.night = false; G.memo = 0; E.goal = nil
  C.urraca = E.npc('urraca', 8790, 380, 'sit', -1)
  C.urraca2 = E.npc('urraca', 15668, 260, 'sit', -1)
  C.ibarra = E.npc('ibarra', 11228, -380, 'slump', -1)
  -- la moneda que la Urraca deja en la bolsa
  C.coin = {x=10240, y=372, got=false, hidden=true}
  G.coins[#G.coins+1] = C.coin; G.goldMax = G.goldMax + 1
  -- figuras del desván: sayones de madera, quietos de verdad
  C.statues = {}
  for i, d in ipairs{{21215, 'guard', 'windup'}, {21480, 'halberd', 'patrol'}, {21560, 'guard', 'block'}, {21790, 'monk', 'patrol'}, {21940, 'halberd', 'patrol'}, {22190, 'guard', 'windup'}} do
    C.statues[i] = {kind=d[2], state=d[3], x=d[1]-14, y=120-90, w=28, h=90, vx=0, vy=0, face=(i % 2 == 0) and 1 or -1, ground=true,
      t=0.3, wind=0.5, animT=i*1.7, runPh=0, flash=0, alert=0, home=d[1], statue=true}
  end
end

function C.update(G, E, dt) end

---------------------------------------------------------------- dibujo propio del capítulo
local WOOD = {0.36, 0.26, 0.17, 1}
function C.draw(G, E, t, A, x0, x1)
  local lg = love.graphics
  -- corredores de la corrala, con vecinos y velas
  if x1 > 13950 and x0 < 14760 then
    for row = 0, 1 do
      local y = 150 - row*150
      lg.setColor(0.1, 0.06, 0.07); lg.rectangle('fill', 13980, y, 760, 12)
      lg.setColor(0.16, 0.1, 0.09); lg.rectangle('fill', 13980, y-46, 760, 7)
      for x = 13990, 14730, 74 do lg.setColor(0.13, 0.08, 0.08); lg.rectangle('fill', x, y-150+12, 9, 150-12) end
      lg.setColor(0.16, 0.1, 0.09); lg.setLineWidth(3)
      for x = 14000, 14730, 18.5 do lg.line(x, y-44, x, y) end
      for i = 0, 8 do
        local x = 14030 + i*78 + row*37 + sin(i*5.3 + row)*14
        local hh = 58 + sin(i*3.1 + row*2)*10
        local bob = sin(t*1.7 + i*1.3 + row)*1.5
        lg.setColor(0.07, 0.045, 0.08); lg.ellipse('fill', x, y-hh*0.45+bob, 15, hh*0.5); lg.circle('fill', x, y-hh-4+bob, 9.5)
        if (i + row) % 2 == 0 then
          local cx, cy = x+17, y-hh*0.55+bob
          lg.setBlendMode('add'); lg.setColor(1, 0.7, 0.3, 0.5 + 0.12*sin(t*9 + i)); lg.draw(A.glow, cx-34, cy-40, 0, 68/64); lg.setBlendMode('alpha')
          lg.setColor(0.95, 0.9, 0.75); lg.rectangle('fill', cx-1.5, cy-4, 3, 12)
          lg.setColor(1, 0.85, 0.45); lg.ellipse('fill', cx, cy-8, 2.2, 4)
        end
      end
    end
  end
  -- la torre brilla mientras sea el objetivo
  if E.goal == 'Llega a la torre' and x1 > 10700 and x0 < 11600 then
    lg.setBlendMode('add')
    lg.setColor(1, 0.78, 0.35, 0.35 + 0.12*sin(t*3)); lg.draw(A.glow, 11160-190, -470-190, 0, 380/64)
    lg.setColor(1, 0.9, 0.6, 0.5 + 0.2*sin(t*4.3)); lg.draw(A.glow, 11160-70, -470-70, 0, 140/64)
    lg.setBlendMode('alpha')
  end
  -- figuras del desván
  for _, s in ipairs(C.statues or {}) do
    if s.x > x0-60 and s.x < x1+60 then
      lg.setColor(0.2, 0.14, 0.1); lg.rectangle('fill', s.x-12, s.y+s.h-7, s.w+24, 7, 2, 2)
      lg.push(); lg.translate(0, -7)
      A.fighter(s, 'flat', WOOD)
      lg.pop()
    end
  end
  -- círculo de tiza del alguacil
  if x1 > 22900 then
    local a = 0.55
    for _, e in ipairs(G.enemies) do if e.boss and (e.phase or 1) >= 3 then a = 0.18 end end
    lg.setColor(0.95, 0.94, 0.9, a); lg.setLineWidth(3)
    lg.ellipse('line', 23330, -99, 250, 9)
    lg.setColor(0.95, 0.94, 0.9, a*0.5); lg.setLineWidth(1.5)
    lg.ellipse('line', 23330, -99, 150, 5); lg.line(23080, -99, 23580, -99)
  end
end

-- nieve y frío de la memoria, por encima de todo
function C.overlay(G, E, t, A)
  local k = G.memo or 0
  if k <= 0.01 then return end
  local lg = love.graphics
  local W = G.W
  lg.setColor(0.55, 0.66, 0.85, 0.32*k); lg.rectangle('fill', 0, 0, W, 720)
  lg.setColor(1, 1, 1, 0.8*k)
  for i = 1, 70 do
    local sp = 60 + (i*37 % 90)
    local x = (i*197.3 + sin(t*0.7 + i)*30 - t*25) % W
    local y = (i*83.1 + t*sp) % 720
    lg.circle('fill', x, y, 1.4 + (i % 3)*0.8)
  end
end

return C
