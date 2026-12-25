"""Pruebas a dobles: dos consolas simuladas con retardo, pérdidas y cortes, y dos en un aparato."""
import sys, tempfile
from sim import Sim, Red, bot
O = (sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp()) + "/"

def info(s): return s.lua.globals().INFO()
def pair(delay=.02, jitter=.02, loss=.05, w=((1280,720),(1180,820))):
    r = Red(delay, jitter, loss)
    return r, Sim(*w[0], red=r.side(0), seed=5), Sim(*w[1], red=r.side(1), seed=6)
def run(r, a, b, n=1):
    for _ in range(n): r.tick(1/60); a.step(1); b.step(1)
def st(s): return s.peek()[0]
def game(s): return s.peek()[1]
def grid(s): g = game(s); return [g.grid[y][x] or 0 for y in range(1, 21) for x in range(1, g.cols+1)]
def same(a, b):
    ga, gb = game(a), game(b)
    assert grid(a) == grid(b) and (ga.score, ga.lines, ga.level, ga.held) == (gb.score, gb.lines, gb.level, gb.held)
def wait(s): # menu: A dobles > Entre dos consolas
    s.key("down"); s.key("return"); assert st(s) == "dobles"; s.key("return")
def together(r, a, b):
    run(r, a, b, 10); wait(b); run(r, a, b, 20)
    assert st(b) == "espera" and st(a) == "titulo" and info(a)[1].other
    wait(a); run(r, a, b, 30); assert st(a) == st(b) == "jugando"
def play(r, a, b, n, every=22):
    for i in range(n):
        if i % 2: bot(a, 1)
        else: bot(b, 2)
        run(r, a, b, every)
        if st(a) == "fin": break

# partida completa con distintas redes
for net in ((.005,.005,0), (.03,.03,.1), (.09,.06,.3)):
    r, a, b = pair(*net); together(r, a, b)
    assert game(a).cols == 16 and info(b)[1].me == 2
    play(r, a, b, 160); assert st(a) == st(b)
    if st(a) == "jugando":
        a.key("p"); run(r, a, b, 40); assert st(b) == "pausa"; same(a, b)
        b.key("p"); run(r, a, b, 40); assert st(a) == "jugando"
    print("red", net, "lineas", game(a).lines, "bytes", r.big, "mensajes", r.count); assert game(a).lines > 12
    for _ in range(80):
        if st(a) == "fin": break
        a.key("up"); b.key("up"); run(r, a, b, 25)
    run(r, a, b, 60); assert st(a) == st(b) == "fin"; same(a, b)
    assert a.files["datos.txt"].split()[5] == str(int(game(a).score)) == b.files["datos.txt"].split()[5]
    # revancha: solo cuando los dos la piden
    run(r, a, b, 60); a.key("return"); run(r, a, b, 30); assert st(a) == "espera" and st(b) == "fin"
    b.key("return"); run(r, a, b, 30); assert st(a) == st(b) == "jugando" and game(a).score < 100

# la invitada mueve al instante y la anfitriona acaba en el mismo sitio
r, a, b = pair(.06, .03, .1); together(r, a, b)
me = game(b).players[2]; x = me.piece.x; b.key("left"); assert game(b).players[2].piece.x == x-1
for _ in range(20): run(r, a, b); assert game(b).players[2].piece.x == x-1
assert game(a).players[2].piece.x == x-1
b.key("right", 0); b.love.keypressed("right", "right", False)
for _ in range(60): run(r, a, b)
b.love.keyreleased("right"); run(r, a, b, 20); assert game(a).players[2].piece.x == game(b).players[2].piece.x > x+2
# reserva comun: uno guarda y el otro la coge
p = game(a).players[1].piece.p; a.key("c"); run(r, a, b, 20); assert game(b).held == p
q = game(b).players[2].piece.p; b.key("c"); run(r, a, b, 30); assert game(b).players[2].piece.p == p and game(a).held == q
# corte y vuelta
play(r, a, b, 20); r.cut(); run(r, a, b, 10); assert st(a) == st(b) == "pausa" and info(a)[1].lost == info(b)[1].lost == "corte"; b.shot(O+"corte.png")
a.key("p"); assert st(a) == "pausa"
r.join(); run(r, a, b, 40); assert not info(a)[1].lost and not info(b)[1].lost
b.key("return"); run(r, a, b, 30); assert st(a) == st(b) == "jugando"; play(r, a, b, 10); run(r, a, b, 40)
# corte sin vuelta: las dos siguen por su cuenta
r.cut(); run(r, a, b, 5)
for s in (a, b):
    s.key("return"); assert st(s) == "jugando" and info(s)[0] == "solo"
    n = game(s).time
    for _ in range(12): bot(s, 1); s.step(30)
    assert game(s).time > n; s.shot(O+"sola.png")
r.join(); run(r, a, b, 30); assert st(a) == st(b) == "jugando"
# uno sale a mitad
for s in (a, b): s.key("p"); [s.key("up") for _ in range(1)]; s.key("return"); assert st(s) == "titulo"
r, a, b = pair(); together(r, a, b); play(r, a, b, 6)
b.key("p"); b.key("up"); b.key("return"); assert st(b) == "titulo"; run(r, a, b, 20)
assert st(a) == "pausa" and info(a)[1].lost == "salio"; a.key("return"); a.step(60); assert st(a) == "jugando"
# basura por la red: ni se cuelga ni cambia nada
r, a, b = pair(0, 0, 0); together(r, a, b); g = info(a)[1].id
for m in ({"t":"estado"}, {"t":"estado","g":g,"k":0,"c":"9"*320}, {"t":"estado","g":g,"k":0,"c":"0"*320,"s":1,"l":1,"v":1,"h":0,"p":{1:{"n":1,"p":3,"r":9,"x":1,"y":1,"q":"123"}}},
          {"t":"pasa","n":"linea","d":{"rows":{1:"x"},"colors":{},"combo":1,"pts":1,"n":1}}, {"t":"hace","n":1,"a":"nada"}, {"t":"empieza"}, {"t":"quiero","v":99}, {}, 7, "x"):
    for box in r.box: box.append((0, 0, True, m))
    run(r, a, b, 3)
assert st(a) == st(b) == "jugando"

# dos en el mismo aparato, con un teclado
s = Sim(); s.key("down"); s.key("return"); s.step(5); s.shot(O+"dobles.png"); s.key("down"); s.key("return")
g = game(s); assert st(s) == "jugando" and g.cols == 16
x1, x2 = g.players[1].piece.x, g.players[2].piece.x
s.key("a"); s.key("right"); assert (g.players[1].piece.x, g.players[2].piece.x) == (x1-1, x2+1)
for i in range(120):
    bot(s, 1, dict(a="space", left="a", right="d", up="w")); s.step(12)
    bot(s, 2, dict(a="return", left="left", right="right", up="up")); s.step(12)
    if g.over: break
print("local: lineas", g.lines); assert g.lines > 8; s.shot(O+"local.png")
# con un mando: el mando es el segundo; con dos, uno cada uno
s = Sim(); L = s.lua
L.execute("local function P(i) return {isGamepad=function() return true end, getID=function() return i end} end M1, M2 = P(1), P(2) PADS_ON = {M1}")
s.key("down"); s.key("return"); s.key("down"); s.key("return"); g = game(s); M1, M2 = L.globals().M1, L.globals().M2
def xs(): return g.players[1].piece.x, g.players[2].piece.x
x = xs(); s.love.gamepadpressed(M1, "dpleft"); s.love.gamepadreleased(M1, "dpleft"); s.key("right"); assert xs() == (x[0]+1, x[1]-1)
L.execute("PADS_ON = {M1, M2}")
x = xs(); s.love.gamepadaxis(M1, "leftx", 1.0); s.love.gamepadaxis(M2, "leftx", -1.0); assert xs() == (x[0]+1, x[1]-1)
print("DOBLES OK")
