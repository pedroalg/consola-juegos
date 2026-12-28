-- El recorrido: pista de prueba para los movimientos de soltura.lua, sobre los tejados de Madrid y con las piezas ya pintadas del capítulo 1.
-- Lo propio (casas del fondo, palos, sogas, viga y tapiz) lo pinta capR.lua.
local L = {}
L.theme = 'villa'
L.story = 'capR'
L.sala = true
L.sub = 'para probar los movimientos nuevos'
L.soltura = true
L.heavy = true
L.width = 13900
L.camMinX = 0
L.killY = 1050
local D = 1500
local function roof(x0, x1, y, name, wall) return {x=x0, y=y, w=x1-x0, h=D, kind='roof', wall=wall, name=name, ivy=false} end
local function chim(x, y, w, h) return {x=x, y=y, w=w, h=h, kind='chimney'} end
L.solids = {
  {x=-300, y=-900, w=300, h=2400, kind='tower', spire=true},
  -- 1. chimeneas bajas
  roof(0, 1500, 600, 'uno', 'plaster1'),
  chim(640, 554, 70, 46), chim(900, 542, 70, 58), chim(1130, 554, 150, 46),
  -- 2. la fachada
  roof(2440, 2980, 600, 'dos', 'brick'),
  -- 3. las sogas
  roof(4180, 4700, 560, 'tres', 'plaster2'),
  -- 4. muro arriba y caída larga
  roof(4700, 5080, 190, 'cuatro', 'stone'),
  roof(5080, 5760, 600, 'cinco', 'plaster3'),
  chim(5420, 548, 70, 52),
  -- 5. todo seguido
  roof(8380, 9400, 560, 'seis', 'plaster1'),
  -- 6. entre dos muros
  {x=9100, y=-150, w=120, h=590, kind='arch'},
  roof(9400, 9660, 60, 'siete', 'stone'),
  -- 7. la viga
  {x=9660, y=60, w=500, h=14, kind='none', beam=true, name='viga'},
  roof(10160, 10460, 60, 'ocho', 'brick'),
  -- 8. el tapiz
  roof(10960, 11330, 700, 'nueve', 'plaster2'),
  -- 9. los toldos
  roof(12330, 12640, 520, 'diez', 'stone'),
  -- 10. la cornisa
  roof(13340, 13900, 520, 'once', 'plaster1'),
  {x=13900, y=-900, w=300, h=2400, kind='tower'},
}
-- casas del fondo de cuya fachada salen los palos (solo decorado)
L.casas = {
  {x=1440, y=250, w=1060, h=390},
  {x=5720, y=230, w=760, h=410},
  {x=7180, y=70, w=720, h=490},
  {x=11370, y=380, w=800, h=400},
  {x=12620, y=190, w=800, h=400},
}
-- toldos de lona que hacen rebotar y cornisa de la que colgarse
L.toldos = {{x=11420, y=740, w=220}, {x=11880, y=740, w=220}}
L.cornisas = {{12665, 13395, 330}}
-- de dónde se cuelga: palos que salen de la fachada (rigid) y sogas (la punta en reposo; LINES, en capR, dice de qué maroma cuelgan)
L.maromas = {
  {a={2960, 130}, b={4215, 110}, bars={3, 4, 5}},
  {a={6470, 150}, b={7190, 120}, bars={8, 9}},
  {a={7890, 60},  b={8345, 0},   bars={12}},
}
L.bars = {
  {x=1790, y=350, rigid=true}, {x=2120, y=350, rigid=true},
  {x=3190, y=360}, {x=3530, y=340}, {x=3870, y=330},
  {x=6040, y=360, rigid=true}, {x=6370, y=345, rigid=true},
  {x=6690, y=330}, {x=7030, y=300},
  {x=7360, y=280, rigid=true}, {x=7680, y=255, rigid=true},
  {x=7990, y=230},
}
-- tirolina: una maroma tensa cuesta abajo, de la casa alta al tejado siguiente
L.tiros = {{5092, 112, 5650, 440, b0=190, b1=600}}
L.tapices = {{x=10560, y=110, w=150, h=600}}
L.back = {
  {kind='tower', x=2890, top=40,   w=110, h=1700, wall='stone'},
  {kind='tower', x=4195, top=20,   w=110, h=1700, wall='brick'},
  {kind='tower', x=8330, top=-90,  w=110, h=1700, wall='stone'},
  {kind='house', x=10480, top=40,  w=320, h=1600, wall='plaster3'},
}
L.hazards, L.traps, L.props, L.coins, L.enemies, L.hooks = {}, {}, {}, {}, {}, nil
L.start = {x=160, y=600}
L.checkpoints = {{x=160, y=600}, {x=2600, y=600}, {x=4320, y=560}, {x=5200, y=600}, {x=8560, y=560}, {x=10240, y=60}, {x=11090, y=700}, {x=12440, y=520}}
L.hints = {
  {x=420, y=600, txt='Corre contra las chimeneas bajas: Montiel las pasa solo de un brinco'},
  {x=1340, y=600, txt='Salta al palo que sale de la fachada: Montiel se cuelga solo. SALTO para lanzarte al siguiente'},
  {x=2860, y=600, txt='Las sogas ceden y se balancean. SALTO para lanzarte a la siguiente'},
  {x=4520, y=560, txt='Salta contra el muro y sigue empujando: sube corriendo hasta el borde'},
  {x=4900, y=190, txt='Corre hasta el borde: Montiel pasa la espada sobre la maroma y baja por ella'},
  {x=5640, y=600, txt='Ahora todo seguido, sin pararte'},
  {x=8900, y=560, txt='Entre la torre y la casa: salta contra un muro y, al subir, SALTO hacia el otro'},
  {x=9560, y=60, txt='La viga se cruza despacio'},
  {x=10330, y=60, txt='Salta al tapiz: Montiel clava el acero y baja rasgándolo. SALTO para soltarte'},
  {x=11200, y=700, txt='Los toldos hacen rebotar: déjate caer encima'},
  {x=12500, y=520, txt='Salta a la cornisa de la fachada y crúzala colgado, mano sobre mano'},
}
L.door = {x=13740, y=520}
return L
