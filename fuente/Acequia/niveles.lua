-- Niveles. Cada letra es una casilla, dibujada YA RESUELTA; al empezar se giran las que no son fijas.
-- │─ └┌┐┘ ┴├┬┤ giran · ┼ y líneas dobles (║═╚╔╗╝╩╠╦╣) no giran · = H compuertas · + puente · F fuente · t tomates, l lechugas, s sandías · # roca
-- q: agua por segundo de cada fuente (1 = un huerto entero) · topo: segundos entre topos · sol: hay solano · tres, dos: litros perdidos para 3 y 2 estrellas
-- Los tableros salen de ../Acequia-herramientas/genera.lua, salvo los dos primeros y los de duelo.
local N = {}
N.solo = {
  { n = "Primer riego", q = .16, txt = 'Toca un canal para girarlo. Cuando esté listo, toca la fuente para abrir el agua.', m = {
    'F─┐..',
    '..│..',
    '..└─t' } },
  { n = "El cruce", q = .16, txt = 'En un cruce, el agua se reparte. Si una boca queda suelta, se derrama.', m = {
    '..F..',
    '..│..',
    't─┴─t',
    '.....' } },
  { n = "Dos bancales", q = 0.16, m = {
    '...F...',
    '...│...',
    '.┌─┴┐..',
    't┘..└─t',
    '.......' } },
  { n = "La lechuga tiene prisa", txt = 'La lechuga crece rápido, pero también se seca antes.', q = 0.16, m = {
    '........',
    '.....#t.',
    'F─┐.l┐│.',
    '..│#┌┴┘.',
    '..└─┘..#' } },
  { n = "Tres vecinos", q = 0.2, m = {
    '....F───t',
    '.#┌─┘....',
    '.#│......',
    '..├┐....#',
    '.l┘└t....' } },
  { n = "O tú o yo", txt = 'No llega para los dos a la vez: ve cambiando el agua de uno a otro.', q = 0.22, m = {
    '...F...',
    '..┌└─t.',
    '.┌┘....',
    '.t.....' } },
  { n = "La sandía", txt = 'Toca las compuertas para abrirlas. Cerradas, cortan el agua sin derramarla.', q = 0.22, m = {
    'F......l.',
    '└─┐....│.',
    '#.└┬─┐.│.',
    '...t#└=┴┐',
    '.......#s' } },
  { n = "Piedra vieja", txt = 'Los canales de piedra oscura no giran.', q = 0.22, m = {
    '......t═┐',
    '...#....│',
    '.......┌F',
    '..t=┬l.│.',
    '...#└──╝.',
    '....#....' } },
  { n = "Cuatro bocas", q = 0.26, m = {
    '..........',
    '..#..┌──┐#',
    '....F┴┐#t.',
    '...┌┴┐l...',
    's─=┘.└=──t',
    '..........' } },
  { n = "Reparto justo", q = 0.24, tres = 60, dos = 160, m = {
    '...t.....',
    '...│.....',
    '..┌┴=──┐.',
    '.┌┘t...│.',
    '.│.....└l',
    'F┘.......' } },
  { n = "El molino caído", q = 0.24, m = {
    '..........',
    '..l...l┐.t',
    't#║....╚┬┘',
    '└─┤#..#╔╝#',
    '..└─┐..H..',
    '....╚=─┴─F' } },
  { n = "Hay un topo", txt = 'Si asoma un topo, tócalo antes de que tape el canal.', q = 0.2, topo = 7, m = {
    '...F┐...',
    '....│...',
    '..┌─┴──t',
    '.┌┘.....',
    '.t......' } },
  { n = "Topos y lechugas", q = 0.22, topo = 6, m = {
    '.....#....',
    '....┌───l.',
    'F──┬┴l.##.',
    '...└─┐#...',
    '.....└─t..',
    '..........' } },
  { n = "La huerta minada", q = 0.24, topo = 5.5, m = {
    '.....├┌=─F',
    '......H...',
    '.l┐│..├─┐└',
    '..└───┤.└s',
    '.....t┘...',
    '..├.└.....' } },
  { n = "De uno en uno", q = 0.26, topo = 8, m = {
    't───┐.t...',
    '....┌┐│...',
    '....s├┘...',
    '.....│....',
    '....┌┘....',
    '....F.....' } },
  { n = "Sopla el solano", txt = 'Con el solano todo se seca más deprisa. Llena los huertos antes.', q = 0.24, sol = true, m = {
    '.t─┐.....',
    '...└┐....',
    '....F....',
    '..┌─┴──t.',
    '..s......' } },
  { n = "Agua contada", q = 0.28, sol = true, m = {
    'F┬───┬─┬s.',
    '.│.#.H.│..',
    '.│...│.t..',
    '.└┐..H....',
    '..t#.│....',
    '..##.└l...' } },
  { n = "Dos fuentes", txt = 'Dos fuentes: se abren y se cierran a la vez.', q = 0.22, sol = true, m = {
    '.┌─s.......',
    '┌┐....t┐...',
    'F│└....└──┐',
    '.└l.│.....F',
    '.........┌┘',
    '........t┘.' } },
  { n = "Verano largo", q = 0.3, topo = 9, sol = true, m = {
    '...┌─F─┐...',
    's─=┴┐..├──l',
    '....l..H...',
    '......┌┴┐..',
    '......│.└─t',
    '....t─┘....' } },
  { n = "La gran cosecha", q = 0.32, topo = 9, sol = true, m = {
    't.....t...t',
    '└─┐...│...│',
    '..│...│.l.│',
    '..H.s.└┬┴=┤',
    '..│.│.┌┘..│',
    '..└─┴F┘...s' } },
}
N.equipo = {
  { n = "Una acequia, dos orillas", txt = 'Cada uno gira los canales de su lado. La columna del centro es de los dos.', q = 0.2, m = {
    '.....F.....',
    '....┌┤.....',
    '...┌┘└────┐',
    '...│......t',
    '.t─┘.......' } },
  { n = "El vecino de arriba", q = 0.26, m = {
    'F┐.........',
    '.├t........',
    '.└┬─┐....┌l',
    '..└t└┐..┌┘.',
    '.....└─┬┘..',
    '.......└─l.' } },
  { n = "Pásame agua", q = 0.26, m = {
    '..t┐.......',
    '..┌┴─┐..┌s.',
    '..│..│..│..',
    '..│..│..H..',
    '┌─┘..├─=┴s.',
    't....F.....' } },
  { n = "Ahora yo, ahora tú", q = 0.28, m = {
    '.┌┬─┐F.....',
    '.│t.└┬─l...',
    '.│...│.....',
    '.H...└──t..',
    '.│.........',
    '.t.........' } },
  { n = "Topos a los dos lados", q = 0.28, topo = 4.5, m = {
    '..l......s...',
    '..│...┌──┴┐..',
    '..│...F...└┐.',
    '..│...│....│.',
    '.┌┴───┘....t.',
    '.t...........' } },
  { n = "Dos fuentes, un pueblo", q = 0.2, m = {
    '┌──=t.......F',
    '│.......l...│',
    '├t......└──┬┘',
    '│..........│.',
    '│..........│.',
    'F.........s┘.' } },
  { n = "Solano en el valle", q = 0.4, sol = true, m = {
    '......F──┬─┐.',
    '...┌┬─┘..│.└┐',
    '...t│....t..│',
    '....│.......│',
    '....│......┌┤',
    's=─=┤.....┌┘s',
    '....l....l┘..' } },
  { n = "El valle entero", q = 0.55, topo = 6, sol = true, m = {
    '...t┐....┌─l.',
    '.t..└┐..┌┘...',
    '.└┐..├┐┌┴┬s..',
    '┌─┴┬=┘F┘.│.┌s',
    '│..│.....└=┤.',
    'l.┌┘.......│.',
    '..s........└t' } },
}
-- Duelo: solo la mitad izquierda y la columna central; la derecha es su espejo. El centro empieza como está dibujado.
local MIT = { ['└'] = '┘', ['┘'] = '└', ['┌'] = '┐', ['┐'] = '┌', ['├'] = '┤', ['┤'] = '├' }
local function espejo(nv)
  for y, f in ipairs(nv.m) do local l = {}; for ch in f:gmatch('[%z\1-\127\194-\244][\128-\191]*') do l[#l + 1] = ch end
    for x = #l - 1, 1, -1 do l[#l + 1] = MIT[l[x]] or l[x] end; nv.m[y] = table.concat(l) end
  return nv
end
N.duelo = {
  espejo{ n = 'La plaza', q = .34, seca = .8, m = {
    't─┐...',
    '..├──┬',
    '..│..F',
    '..├──┴',
    'l─┘...' } },
  espejo{ n = 'Las cuatro bocas', q = .5, seca = .8, m = {
    '..t....',
    '..│┌──┐',
    '..├┼──├',
    's─┤│..F',
    '..├┼──┤',
    '..│└──└',
    '..l....' } },
  espejo{ n = 'Dos fuentes', q = .26, seca = .8, topo = 8, m = {
    '......F',
    's─┬───┴',
    '..H...│',
    't─┤┌──┬',
    '..H│..│',
    'l─┴┴──┼',
    '......F' } },
}
return N
