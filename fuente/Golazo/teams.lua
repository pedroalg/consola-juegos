-- Equipos de LaLiga 2026/27 (solo nombres y colores de equipación, nombres y escudos reales opcionales en liga.lua y escudos/)
local function c(hex)
  return {tonumber(hex:sub(1, 2), 16)/255, tonumber(hex:sub(3, 4), 16)/255, tonumber(hex:sub(5, 6), 16)/255}
end
local WHITE, BLACK, NAVY = 'f4f4f2', '1b1b22', '1d2a5c'

local function kit(shirt, second, pattern, shorts, socks)
  return {shirt=c(shirt), second=c(second), pattern=pattern, shorts=c(shorts), socks=c(socks)}
end

local T = {
  {name='Alavés',          short='ALA', stars=2, home=kit('1f5bb5', WHITE, 'stripes', '1f5bb5', WHITE),   away=kit('ff7a1a', BLACK, 'solid', BLACK, 'ff7a1a'),   gk='2bb673'},
  {name='Athletic Club',   short='ATH', stars=4, home=kit('d8232a', WHITE, 'stripes', BLACK, BLACK),      away=kit('20232b', '7ed957', 'solid', '20232b', '20232b'), gk='f2c94c'},
  {name='Atlético',        short='ATM', stars=4, home=kit('cb2027', WHITE, 'stripes', '1e3a8a', 'cb2027'), away=kit('2a2f6b', 'e8e3ff', 'solid', '2a2f6b', '2a2f6b'), gk='38c172'},
  {name='Barcelona',       short='BAR', stars=5, home=kit('1a4d9c', 'a7124a', 'stripes', '1a4d9c', '1a4d9c'), away=kit('f2d33b', 'c8102e', 'solid', 'f2d33b', 'f2d33b'), gk='ff8a00'},
  {name='Celta',           short='CEL', stars=3, home=kit('8cc4ee', WHITE, 'solid', WHITE, '8cc4ee'),     away=kit('c8102e', WHITE, 'solid', 'c8102e', 'c8102e'), gk='3a3a3a'},
  {name='Deportivo',       short='DEP', stars=2, home=kit('0f4fa8', WHITE, 'stripes', '0f4fa8', '0f4fa8'), away=kit('7b2d8e', WHITE, 'solid', '7b2d8e', '7b2d8e'), gk='f5a623'},
  {name='Elche',           short='ELC', stars=2, home=kit(WHITE, '108a3b', 'band', WHITE, WHITE),         away=kit('108a3b', WHITE, 'solid', '108a3b', '108a3b'), gk='e0457b'},
  {name='Espanyol',        short='ESP', stars=2, home=kit('0a5ebd', WHITE, 'stripes', '0a5ebd', WHITE),   away=kit('ffcc00', NAVY, 'solid', NAVY, 'ffcc00'),     gk='9b1fbf'},
  {name='Getafe',          short='GET', stars=3, home=kit('1b3f94', '3b6be0', 'solid', '1b3f94', '1b3f94'), away=kit(WHITE, '1b3f94', 'solid', WHITE, WHITE),     gk='ffb703'},
  {name='Levante',         short='LEV', stars=2, home=kit('1f3c8c', 'a3172d', 'stripes', '1f3c8c', '1f3c8c'), away=kit(WHITE, 'a3172d', 'solid', WHITE, WHITE),   gk='40c4a0'},
  {name='Málaga',          short='MAL', stars=2, home=kit('5ab0e8', WHITE, 'stripes', '0e3b7a', '0e3b7a'), away=kit('2c2c34', 'ffd166', 'solid', '2c2c34', '2c2c34'), gk='e85d2a'},
  {name='Osasuna',         short='OSA', stars=3, home=kit('c4161c', NAVY, 'solid', NAVY, NAVY),           away=kit(WHITE, 'c4161c', 'solid', WHITE, WHITE),       gk='2fbf71'},
  {name='Racing',          short='RAC', stars=2, home=kit(WHITE, '0f8a4a', 'solid', '0f8a4a', WHITE),     away=kit('0f8a4a', WHITE, 'solid', '0f8a4a', '0f8a4a'), gk='f0b429'},
  {name='Rayo Vallecano',  short='RAY', stars=3, home=kit(WHITE, 'd9232d', 'sash', WHITE, WHITE),         away=kit('1b1b22', 'd9232d', 'sash', '1b1b22', '1b1b22'), gk='2e86de'},
  {name='Real Betis',      short='BET', stars=4, home=kit('0a9b4a', WHITE, 'stripes', WHITE, '0a9b4a'),   away=kit('2b2f8f', '0a9b4a', 'solid', '2b2f8f', '2b2f8f'), gk='f7b500'},
  {name='Real Madrid',     short='RMA', stars=5, home=kit(WHITE, 'c9a227', 'solid', WHITE, WHITE),       away=kit('1d1f2b', 'c9a227', 'solid', '1d1f2b', '1d1f2b'), gk='7bd148'},
  {name='Real Sociedad',   short='RSO', stars=4, home=kit('1f5fb8', WHITE, 'stripes', WHITE, '1f5fb8'),   away=kit('f39c12', '1d2a5c', 'solid', '1d2a5c', 'f39c12'), gk='a3e635'},
  {name='Sevilla',         short='SEV', stars=3, home=kit(WHITE, 'd0021b', 'solid', WHITE, WHITE),       away=kit('d0021b', WHITE, 'solid', 'd0021b', 'd0021b'), gk='4caf50'},
  {name='Valencia',        short='VAL', stars=3, home=kit(WHITE, 'f39200', 'solid', BLACK, BLACK),       away=kit('f39200', BLACK, 'solid', BLACK, 'f39200'),   gk='18a999'},
  {name='Villarreal',      short='VIL', stars=4, home=kit('ffe114', '1b3f94', 'solid', '1b3f94', 'ffe114'), away=kit('1b3f94', 'ffe114', 'solid', '1b3f94', '1b3f94'), gk='e83f6f'},
}

for _, t in ipairs(T) do
  local g = c(t.gk)
  t.gkit = {shirt=g, second={g[1]*.75, g[2]*.75, g[3]*.75}, pattern='solid', shorts=c('202028'), socks=g, gloves=true}
end

-- táctica habitual de cada equipo: formación y actitud
local TACT = {
  ALA = {'4-4-2', 'defensivo'},   ATH = {'4-2-3-1', 'ofensivo'},   ATM = {'5-3-2', 'defensivo'},    BAR = {'4-3-3', 'ofensivo'},
  CEL = {'4-3-3', 'ofensivo'},    DEP = {'4-2-3-1', 'equilibrado'}, ELC = {'5-3-2', 'equilibrado'},  ESP = {'4-4-2', 'defensivo'},
  GET = {'5-3-2', 'defensivo'},   LEV = {'4-4-2', 'equilibrado'},   MAL = {'4-4-2', 'equilibrado'},  OSA = {'4-2-3-1', 'equilibrado'},
  RAC = {'4-2-3-1', 'ofensivo'},  RAY = {'4-2-3-1', 'ofensivo'},    BET = {'4-2-3-1', 'equilibrado'}, RMA = {'4-3-3', 'ofensivo'},
  RSO = {'4-3-3', 'equilibrado'}, SEV = {'4-2-3-1', 'equilibrado'}, VAL = {'4-4-2', 'defensivo'},    VIL = {'4-4-2', 'ofensivo'},
}
for _, t in ipairs(T) do local tc = TACT[t.short] or {'4-4-2', 'equilibrado'}; t.form, t.style = tc[1], tc[2] end

-- nombres de los jugadores: de liga.lua si existe; si no, inventados
local okLiga, Liga = pcall(require, 'liga')
local INV = {'Arrieta', 'Bolaño', 'Cifuentes', 'Durán', 'Elorza', 'Figueras', 'Galdós', 'Hermida', 'Ibarra', 'Juncal', 'Lasarte', 'Mirabal',
  'Noguera', 'Olmedo', 'Peralta', 'Quiroga', 'Robledo', 'Sagasti', 'Tejero', 'Uriarte', 'Varela', 'Yáñez', 'Zabala', 'Montiel', 'Carrasco',
  'Bermejo', 'Lozoya', 'Pinedo', 'Sarabia', 'Tovar', 'Urrutia', 'Villalba', 'Aranda', 'Cuesta', 'Espina'}
for i, t in ipairs(T) do
  local names = okLiga and type(Liga) == 'table' and Liga.jugadores and Liga.jugadores[t.short]
  t.players = {}
  for j = 1, 11 do t.players[j] = names and names[j] or INV[(i*7 + j*3) % #INV + 1] end
  local rit = names and Liga.ritmo and Liga.ritmo[t.short]
  if type(rit) == 'string' and #rit >= 11 then t.pace = {}; for j = 1, 11 do t.pace[j] = tonumber(rit:sub(j, j)) or 3 end end
  -- aspecto (piel y pelo) de cada jugador, si liga.lua lo trae
  local asp = names and Liga.aspecto and Liga.aspecto[t.short]
  if type(asp) == 'string' then
    t.looks = {}
    for code in asp:gmatch('%S+') do t.looks[#t.looks+1] = {skin=tonumber(code:sub(1, 1)), hair=code:sub(2, 2)} end
  end
  local sup = names and Liga.suplentes and Liga.suplentes[t.short]
  t.bench = {}
  for k = 1, 5 do
    local nm, rl = (type(sup) == 'table' and sup[k] or ''):match('^(.-):([dma])$')
    t.bench[k] = {name=nm or INV[(i*11 + k*5) % #INV + 1], role=rl or ({'d', 'd', 'm', 'm', 'a'})[k]}
  end
  local atr = names and Liga.atributos and Liga.atributos[t.short]
  if type(atr) == 'string' then
    t.attrs = {}
    for code in atr:gmatch('%S+') do t.attrs[#t.attrs+1] = code end
  end
  local ras = names and Liga.rasgos and Liga.rasgos[t.short]
  if type(ras) == 'string' then
    t.traits = {}
    for code in ras:gmatch('%S+') do t.traits[#t.traits+1] = code end
  end
  local p = 'escudos/' .. t.short .. '.png'
  if love.filesystem.getInfo(p) then
    local ok, img = pcall(love.graphics.newImage, p, {mipmaps=true})
    if ok then img:setFilter('linear', 'linear'); t.crest = img end
  end
end

-- distancia de color entre dos equipaciones (camiseta, segundo color y pantalón)
local function cd(a, b) return math.abs(a[1]-b[1]) + math.abs(a[2]-b[2]) + math.abs(a[3]-b[3]) end
local function mix(k)
  if k.pattern == 'stripes' or k.pattern == 'halves' then
    return {(k.shirt[1]+k.second[1])/2, (k.shirt[2]+k.second[2])/2, (k.shirt[3]+k.second[3])/2}
  end
  return k.shirt
end
function T.clash(a, b)
  return cd(mix(a), mix(b)) + cd(a.shorts, b.shorts)*.25 < .75
end

return T
