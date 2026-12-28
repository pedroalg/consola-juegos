-- Epílogo: Cuarenta y tres (guion y dibujo propio en cap13.lua). Sin enemigos: la calle nevada (0..1700), la subida por dentro de la
-- torre (1780..2360) y arriba, la campana (2360..3700, suelo -780).
local L = {}
L.theme = 'epilogo'
L.story = 'cap13'
L.soltura = true
L.epilogue = true          -- los rótulos dicen «Epílogo» en vez de «Capítulo 13»
L.outro = 'Fin de El Capitán de las Sombras'
L.width = 3700
L.killY = 1300
L.camMaxY = 90
L.camMinY = -1500
local function plk(x, y, w, name) return {x=x, y=y, w=w, h=16, kind='plank', oneway=true, name=name} end
L.solids = {
  {x=-300, y=-1600, w=300, h=3000, kind='tower'},
  {x=0, y=520, w=3700, h=800, kind='floor', name='calle'},
  {x=1700, y=-1000, w=80, h=1380, kind='tower', name='muro'},
  plk(2150, 390, 200, 't1'), plk(1790, 260, 200, 't2'), plk(2150, 130, 200, 't3'), plk(1790, 0, 200, 't4'), plk(2150, -130, 200, 't5'),
  plk(1790, -260, 200, 't6'), plk(2150, -390, 200, 't7'), plk(1790, -520, 200, 't8'), plk(2150, -650, 200, 't9'), plk(1780, -780, 190, 't10'),
  {x=2360, y=-780, w=1340, h=2100, kind='roof', wall='stone', ivy=false, name='torre'},
  {x=3640, y=-1900, w=300, h=1120, kind='tower'},
}
L.indoor = {{1780, 2360}}
L.back = {}
L.levers = {}
L.props = {
  {kind='pine', x=60, y=520, back=true, h=260}, {kind='brazier', x=700, y=520},
  {kind='torch', x=1800, y=440}, {kind='torch', x=2340, y=60}, {kind='torch', x=1800, y=-330}, {kind='torch', x=2340, y=-560},
  {kind='brazier', x=2560, y=-780}, {kind='brazier', x=3480, y=-780},
}
L.start = {x=180, y=520}
L.checkpoints = {{x=180, y=520}, {x=1580, y=520}, {x=2470, y=-780, near=60}}
L.enemies = {}
L.door = {x=3650, y=3000}
L.coins = {}
local function row(x, y, n, dx, dy) for i = 0, n-1 do L.coins[#L.coins+1] = {x=x+i*dx, y=y+i*(dy or 0)} end end
row(420, 480, 3, 60); row(1180, 480, 4, 60)
for i = 0, 4 do row(2200, 350 - i*260, 2, 60); row(1840, 220 - i*260, 2, 60) end
L.hints = {{x=1980, y=450, txt='Sube por los andamios de la torre'}}
return L
