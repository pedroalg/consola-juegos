-- Niveles. Coordenadas en casillas de 16 unidades.
-- GY = fila del suelo. Cada planta de un edificio mide 3 casillas.
-- Las tablas (map, lad, deco, spawns, cps) son siempre las mismas: L.load(n) las vacía y las rellena.
local L = {TS=16, ROWS=22, GY=20, S=1, P=2, COLS=206}
local TS, ROWS, GY, S, P = L.TS, L.ROWS, L.GY, L.S, L.P
local COLS = L.COLS
local map, lad, deco, spawns, cps = {}, {}, {}, {}, {}
L.map, L.lad, L.deco, L.spawns, L.cps = map, lad, deco, spawns, cps
L.LH = ROWS*TS

local function fill(x, y, w, h, v)
  for j = y, y+h-1 do for i = x, x+w-1 do
    if j >= 0 and j < ROWS and i >= 0 and i < COLS then map[j][i] = v end
  end end
end
local function add(t, o) o.t = t; deco[#deco+1] = o; return o end
local function spawn(o) spawns[#spawns+1] = o; o.id = #spawns end

local B = {fill=fill, S=S, P=P, GY=GY}
local function ladder(x, y1, y2) for y = y1, y2 do lad[y][x] = true end add('lad', {x=x, y1=y1, y2=y2}) end
B.ladder = ladder
function B.building(x, w, fl, o)
  o = o or {}
  local top, door = GY-fl*3, o.door or math.floor(w/2)-1
  add('bld', {x=x, w=w, fl=fl, top=top, col=o.col, door=door, goal=o.goal, chim=o.chim or w-3})
  for f = 1, fl-1 do fill(x, GY-f*3, w, 1, P) end
  fill(x-1, top, w+2, 1, P)
  for _, l in ipairs(o.lad or {}) do ladder(x+l[1], GY-(l[2]+1)*3, GY-l[2]*3-1) end
  for _, n in ipairs(o.nb or {}) do spawn{t='nb', x=(x+n[1])*TS+1, y=(GY-n[2]*3)*TS-30, w=14, h=20} end
  if o.goal then spawn{t='goal', x=(x+door)*TS+10, y=GY*TS-14, w=12, h=14} end
  return top
end
function B.fence(x, w, h) fill(x, GY-h, w, 1, P); add('fence', {x=x, w=w, h=h}) end
function B.wall(x, w, h) fill(x, GY-h, w, h, S); add('wall', {x=x, w=w, h=h}) end
function B.bin(x) fill(x, GY-1, 1, 1, S); add('bin', {x=x, w=1}) end
function B.bench(x, w) fill(x, GY-1, w, 1, P); add('bench', {x=x, w=w}) end
function B.line(x1, x2, y) fill(x1, y, x2-x1, 1, P); add('line', {x=x1, w=x2-x1, y=y}) end
function B.pit(x, w, k) fill(x, GY, w, ROWS-GY, 0); add('pit', {x=x, w=w, k=k}) end
function B.tree(x) add('tree', {x=x, w=1}) end
function B.railing(x, w) add('rail', {x=x, w=w}) end
function B.scaffold(x, w, n)
  add('scaf', {x=x, w=w, n=n})
  for l = 1, n do fill(x, GY-l*3, w, 1, P) end
  for l = 0, n-1 do ladder(l%2 == 1 and x+w-2 or x+1, GY-(l+1)*3, GY-l*3-1) end
end
-- Piezas nuevas (niveles 2 a 15)
function B.plat(x, y, w, k) fill(x, y, w, 1, P); add('plat', {x=x, y=y, w=w, k=k}) end
function B.block(x, y, w, h, k) fill(x, y, w, h, S); add('block', {x=x, y=y, w=w, h=h, k=k}) end
function B.ceil(x, w, h) fill(x, 0, w, h, S); add('ceil', {x=x, w=w, h=h}) end
function B.prop(k, x, y, o) o = o or {}; o.k, o.x, o.y = k, x, y or GY; o.w = o.w or 1; add('prop', o) end
function B.exit(x, y) y = y or GY; add('exit', {x=x, y=y, w=3}); spawn{t='goal', x=(x+1)*TS+2, y=y*TS-14, w=12, h=14} end
function B.lamp(x, y) spawn{t='cp', x=x, y=y or GY} end
function B.crate(x, y) spawn{t='crate', x=x*TS+1, y=(y or GY)*TS-14} end
function B.fish(x, y) spawn{t='fish', x=x*TS+2, y=y*TS+6, w=12, h=8} end
function B.milk(x, y) spawn{t='milk', x=x*TS+5, y=y*TS+5, w=6, h=10} end
-- animales a cuatro patas: el perro mide 20x15 y la rata 14x9
function B.dog(a, b, y) spawn{t='dog', x=(a+1)*TS, y=(y or GY)*TS-15, w=20, h=15, x1=a*TS, x2=b*TS} end
function B.rat(a, b, y) spawn{t='rat', x=(a+1)*TS, y=(y or GY)*TS-9, w=14, h=9, x1=a*TS, x2=b*TS} end
-- n pescados desde x, cada 'step' casillas, en la fila y
function B.fishes(x, y, n, step) for i = 0, n-1 do B.fish(x+i*(step or 2), y) end end

-- repisa elástica: al caer encima se rebota (con salto, mucho más)
function B.toldo(x, y, w) B.plat(x, y, w, 'awning'); L.bou[y] = L.bou[y] or {}; for i = x, x+w-1 do L.bou[y][i] = true end end
function B.gold(x, y) L.golds = (L.golds or 0)+1; spawn{t='gold', n=L.golds, x=x*TS+2, y=y*TS+5, w=12, h=9} end
-- historia: bocadillo al acercarse (who: B Bigotes, N Nube, V la vecina, D el Mastín). solo=true: no sale en cooperativo
function B.say(x, y, who, text, r, solo) spawn{t='say', x=x*TS+8, y=(y or GY)*TS-18, w=1, h=1, who=who, text=text, r=r, solo=solo} end
function B.npc(x, y, o) o = o or {}; spawn{t='npc', x=x*TS, y=(y or GY)*TS-18, w=10, h=18, dir=-1, pose=o.pose, leave=o.leave, solo=true} end
function B.thief(x, y) spawn{t='thief', x=x*TS, y=y*TS, w=12, h=10} end
function B.boss(x, a, b) spawn{t='boss', x=x*TS, y=GY*TS-28, w=40, h=28, a=a*TS, b=b*TS}; add('arena', {x=a, w=b-a}) end
-- B.off(n): lo que se coloque después se desplaza n casillas a la derecha
local OX = 0
function B.off(n) OX = n end
for _, k in ipairs{'building', 'fence', 'wall', 'bin', 'bench', 'pit', 'tree', 'railing', 'scaffold', 'block', 'ceil', 'exit', 'lamp', 'crate', 'fish', 'milk', 'gold', 'say', 'npc', 'thief', 'ladder'} do local f = B[k]; B[k] = function(x, ...) return f(x+OX, ...) end end
for _, k in ipairs{'line', 'dog', 'rat'} do local f = B[k]; B[k] = function(a, b, ...) return f(a+OX, b+OX, ...) end end
do local p, t, q, b = B.plat, B.toldo, B.prop, B.boss
  B.plat = function(x, ...) return p(x+OX, ...) end
  B.toldo = function(x, y, w) p(x+OX, y, w, 'awning'); L.bou[y] = L.bou[y] or {}; for i = x+OX, x+OX+w-1 do L.bou[y][i] = true end end
  B.prop = function(k, x, ...) return q(k, x+OX, ...) end
  B.boss = function(x, a, c) return b(x+OX, a+OX, c+OX) end end

local defs = require 'levels'
L.COUNT = #defs
L.names = {}
for i, d in ipairs(defs) do L.names[i] = d.name end

local function clear(t) for k in pairs(t) do t[k] = nil end end
function L.load(n)
  n = math.max(1, math.min(n, #defs))
  local d = defs[n]
  COLS = d.cols
  L.COLS, L.LW, L.n, L.name, L.theme, L.final = COLS, COLS*TS, n, d.name, require('themes')[d.theme], n == #defs
  clear(deco); clear(spawns); clear(cps); L.bou = {}; L.golds = 0; B.off(0)
  for y = 0, ROWS-1 do map[y], lad[y] = {}, {} for x = 0, COLS-1 do map[y][x] = 0 end end
  fill(0, GY, COLS, ROWS-GY, S); fill(0, 0, 1, GY, S); fill(COLS-1, 0, 1, GY, S)
  d.build(B)
  -- voladores: se posan en lo más alto cada cierto trecho (bajo tierra cuelgan del techo)
  if n > 1 then
    local av = {}; for _, d in ipairs(deco) do if d.t == 'arena' then av[1], av[2] = d.x-8, d.x+d.w+8 end end
    local gap = math.max(26, 44-n)
    for x = 24+n%5, COLS-22, gap do
      local top
      if not (av[1] and x > av[1] and x < av[2]) then
      for y = 0, ROWS-1 do if map[y][x] ~= 0 then top = y break end end
      if d.under then
        local y = top or 0
        while y < GY and map[y][x] == S do y = y+1 end
        if GY-y >= 8 then spawn{t='fly', x=x*TS+2, y=y*TS+6, w=12, h=10, roost=true} end
      elseif top and top >= 5 then spawn{t='fly', x=x*TS+2, y=top*TS-10, w=12, h=10}
      elseif not top then spawn{t='fly', x=x*TS+2, y=9*TS, w=12, h=10, air=true} end
      end
    end
  end
  L.fishTotal = 0
  for _, s in ipairs(spawns) do
    if s.t == 'cp' then cps[#cps+1] = s elseif s.t == 'fish' then L.fishTotal = L.fishTotal+1 end
  end
end
L.load(1)
return L
