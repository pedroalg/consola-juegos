import time, sys
sys.path.insert(0, "/home/claude/tools")
from sim import Sim, bot
O = "/home/claude/tools/"
s = Sim(); s.step(30); s.shot(O+"titulo.png")
assert s.peek()[0] == "titulo"
s.key("return"); assert s.peek()[0] == "jugando" and not s.peek()[2]
g = s.peek()[1]
# desplazamiento mantenido hasta la pared
s.key("left", 40); p = g.piece
assert not g.fits(g, p.p, p.r, p.x-1, p.y)
s.key("c"); assert g.held; h = g.held; s.key("c"); assert g.held == h
# pausa: el tiempo no corre
s.key("p"); assert s.peek()[0] == "pausa"; s.shot(O+"pausa.png")
t = g.time; s.step(60); assert g.time == t
s.key("escape"); assert s.peek()[0] == "jugando"
s.love.focus(False); assert s.peek()[0] == "pausa"; s.key("escape")
best = 0; shots = 0; frames = 0
for i in range(700):
    bot(s); s.step(1)
    n = len(g.clearing.rows) if g.clearing else 0
    if n and g.clearing.t < .1 and (n > best or (n >= 2 and shots == 0)):
        best = max(n,best); s.step(6); s.shot(O+"linea.png"); shots += 1
    s.step(24)
    if g.over: break
print("piezas", i+1, "lineas", g.lines, "nivel", g.level, "puntos", g.score, "max fila doble", best)
assert g.lines > 50 and g.level == 1 + g.lines//10
# invariantes y ventana de juego
s.shot(O+"juego.png")
t0 = time.time(); s.step(600); print("ms por update", (time.time()-t0)/600*1000)
# fin de partida por amontonar
for _ in range(60):
    if g.over: break
    s.key("up"); s.step(30)
assert g.over and s.peek()[0] == "fin"; s.step(90); s.shot(O+"fin.png")
assert s.files["datos.txt"].split()[0] == str(int(g.score)); print("guardado:", s.files)
s.key("return"); assert s.peek()[0] == "jugando" and s.peek()[1].score == 0
# Cmd+W no suelta la pieza
g = s.peek()[1]; q = (g.piece.p, g.piece.x, g.piece.y); s.lua.execute("CMD=true"); s.key("w"); s.key("escape"); s.lua.execute("CMD=nil")
assert s.peek()[0] == "jugando" and (g.piece.p, g.piece.x, g.piece.y) == q and g.score == 0
# mando
g = s.peek()[1]; x = g.piece.x
s.love.gamepadpressed(None,"dpleft"); s.love.gamepadreleased(None,"dpleft"); assert g.piece.x == x-1
s.love.gamepadaxis(None,"leftx",1.0); s.step(40); s.love.gamepadaxis(None,"leftx",0.0); assert g.piece.x > x
s.love.gamepadaxis(None,"lefty",-1.0); assert not any(g.grid[y][c] for y in range(1,21) for c in range(1,11)); s.love.gamepadaxis(None,"lefty",0.0)
# rotaciones al azar en todos los niveles: nunca se solapa ni se cuelga
for lvl in (1, 9, 20, 40):
    g2 = s.lua.eval("function(l) return require('juego').new(l, love.math.random) end")(lvl)
    it = s.lua.eval("function(l,r,d) return {left=l,right=r,down=d} end")
    k = 0
    while not g2.over and k < 20000:
        q = s.rng.random()
        if q < .2: g2.rotate(g2, 1 if q < .1 else -1)
        elif q < .22: g2.swap(g2)
        elif q < .24: g2.drop(g2)
        g2.update(g2, 1/60, it(s.rng.random()<.3, s.rng.random()<.3, s.rng.random()<.2))
        if g2.piece and not g2.over: assert g2.fits(g2, g2.piece.p, g2.piece.r, g2.piece.x, g2.piece.y)
        k += 1
    assert g2.over, lvl
# tactil: iPhone e iPad
for name, w, h, safe in (("iphone",852,393,(59,0,734,372)), ("ipad",1180,820,(0,24,1180,776))):
    m = Sim(w,h,"iOS",safe); m.step(5); m.shot(O+name+"_titulo.png")
    sc = min(w/1280,h/720); ty = (h-720*sc)/2+(372+29)*sc
    m.love.mousepressed(w/2,ty,1,True); m.love.touchpressed("t",w/2,ty); m.love.touchreleased("t")
    st, g, pad, *_ = m.peek(); assert st == "jugando" and pad
    bs = {b[1]: b for b in m.lua.globals().PADS()[0].values()}
    for b in bs.values(): assert safe[0] <= b[2]-b[4]+.1 and b[2]+b[4] <= safe[0]+safe[2]+.1 and b[3]+b[4] <= safe[1]+safe[3]+.1 and b[3]-b[4] >= safe[1]-.1, (name,b[1])
    x = g.piece.x
    m.love.touchpressed("a",bs["left"][2],bs["left"][3]); m.step(2); assert g.piece.x == x-1
    m.love.touchmoved("a",bs["right"][2],bs["right"][3]); m.step(2); assert g.piece.x == x
    m.love.touchreleased("a")
    for _ in range(25): bot2 = None; m.love.touchpressed("u",bs["up"][2],bs["up"][3]); m.love.touchreleased("u"); m.step(30) if g.lines else m.step(20)
    if m.peek()[0] != "jugando": m.key("return"); m.love.touchpressed("z",1,1)
    m.shot(O+name+".png")
    m.key("left"); assert not m.peek()[2]
    m.love.touchpressed("q",5,5); assert m.peek()[2]
print("TODO OK")
