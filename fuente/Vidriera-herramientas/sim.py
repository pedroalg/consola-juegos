"""Ejecuta el juego en LuaJIT con una API love.* simulada sobre cairo."""
import math, os, sys, random
import cairocffi as cairo
from lupa import luajit21 as lupa
AQUI = os.path.dirname(os.path.abspath(__file__))
G = os.path.join(AQUI, "..", "Vidriera") + "/"

class Sim:
    def __init__(s, w=1280, h=720, osname="OS X", safe=None, red=None, seed=3):
        s.w, s.h, s.files, s.sounds = w, h, {}, []
        s.lua = L = lupa.LuaRuntime(unpack_returned_tuples=True)
        s.color, s.lw, s.font = (1,1,1,1), 1, None
        s.surf = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
        s.c = cairo.Context(s.surf); s.c.select_font_face("Bitstream Vera Sans")
        g = L.globals(); g.package.path = G + "?.lua"
        L.execute("""
        love={joystick={getJoysticks=function() return PADS_ON or {} end},keyboard={isDown=function() return CMD==true end},graphics={},audio={},math={},system={},window={},filesystem={},event={}}
        jit.off() -- como en iOS
        """)
        lv = g.love
        if red: g.package.loaded['consola.red'] = red.attach(L)
        def put(t, **k):
            for n, f in k.items(): t[n] = f
        def col(*a):
            if len(a) and not isinstance(a[0], (int, float)): a = tuple(a[0].values())
            assert all(isinstance(v,(int,float)) for v in a if v is not None), a
            a = [v for v in a if v is not None]
            s.color = tuple(max(0,min(1,v)) for v in (a + [1])[:4])
        def paint(m):
            s.c.set_source_rgba(*s.color)
            if m == "fill": s.c.fill()
            else: s.c.set_line_width(s.lw); s.c.stroke()
        def rect(m,x,y,w,h,r=0,*_):
            c = s.c; c.new_path()
            if r:
                c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2)
                c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
            else: c.rectangle(x,y,w,h)
            paint(m)
        def poly(m,*p):
            assert len(p)%2==0 and len(p)>=6
            s.c.new_path(); s.c.move_to(p[0],p[1])
            for i in range(2,len(p),2): s.c.line_to(p[i],p[i+1])
            s.c.close_path(); paint(m)
        def circle(m,x,y,r,*_): s.c.new_path(); s.c.arc(x,y,r,0,2*math.pi); paint(m)
        def arc(m,kind,x,y,r,a,b,*_): s.c.new_path(); s.c.arc(x,y,r,a,b); paint(m)
        def line(*p):
            s.c.new_path(); s.c.move_to(p[0],p[1])
            for i in range(2,len(p),2): s.c.line_to(p[i],p[i+1])
            paint("line")
        def newfont(path,size,h,d):
            assert os.path.exists(G+path), path
            t = L.table(); t.size = size; t.getHeight = lambda *_: size*1.164; t.getWidth = lambda _, x: len(x)*size*.5; return t
        def setfont(f): s.font = f.size
        def printf(txt,x,y,w,al="left"):
            txt = str(txt); s.c.set_font_size(s.font); s.c.new_path()
            tw = s.c.text_extents(txt)[4]
            assert tw <= w, f"texto se parte: {txt!r} {tw:.0f}>{w}"
            s.c.move_to(x+((w-tw)/2 if al=="center" else 0), y+s.font*.93)
            s.c.set_source_rgba(*s.color); s.c.show_text(txt)
        put(lv.graphics, setColor=col, rectangle=rect, polygon=poly, circle=circle, arc=arc, line=line,
            newFont=newfont, setFont=setfont, printf=printf, push=lambda *_: s.c.save(), pop=lambda: s.c.restore(),
            translate=lambda x,y: s.c.translate(x,y), rotate=lambda a: s.c.rotate(a),
            scale=lambda a,b=None: s.c.scale(a, a if b is None else b),
            setLineWidth=lambda v: setattr(s,"lw",v), getDimensions=lambda: (s.w,s.h), getDPIScale=lambda: 2,
            clear=lambda r,g,b: (s.c.set_source_rgb(r,g,b), s.c.paint()))
        # las imagenes solo se comprueban; para verlas, probar.sh usa LÖVE de verdad
        def image(path, *_):
            assert os.path.exists(G+path), path
            t = L.table(); t.setFilter = lambda *_: None; t.getDimensions = lambda *_: (144, 144); return t
        def mesh(*_): t = L.table(); t.setTexture = lambda *_: None; return t
        put(lv.graphics, newImage=image, newMesh=mesh, newQuad=lambda *_: L.table(),
            draw=lambda d, *a: None if d is not None else 1/0, setBlendMode=lambda *_: None)
        rng = random.Random(seed); s.rng = rng
        put(lv.math, random=lambda n=None, m=None: rng.random() if n is None else rng.randint(1,int(n)) if m is None else rng.randint(int(n),int(m)))
        put(lv.system, getOS=lambda: osname)
        put(lv.window, getSafeArea=lambda: safe or (0,0,s.w,s.h))
        put(lv.filesystem, read=lambda n: s.files.get(n), write=lambda n,d: s.files.__setitem__(n,d))
        def source(path, kind):
            assert os.path.exists(G+path), path
            t = L.table(); t.on = False
            t.play = lambda *_: (setattr_(t,True), s.sounds.append(path)); t.stop = t.pause = lambda *_: setattr_(t,False)
            t.isPlaying = lambda *_: t.on
            t.setVolume = t.setPitch = t.setLooping = lambda *_: None
            return t
        def setattr_(t,v): t.on = v
        lv.audio.newSource = source
        s.love = lv
        # deja a la vista los locales de main.lua solo para la prueba
        src = open(G+"main.lua", encoding="utf8").read() + """
        function PEEK() return state, game, showPad, menuSel, best, #parts end
        function INFO() return mode, require('red') end
        function PADS() return padButtons() end"""
        L.execute(src); lv.load()
    def peek(s): return s.lua.globals().PEEK()
    def step(s, n=1, dt=1/60):
        for _ in range(n): s.love.update(dt)
    def key(s, k, hold=0):
        s.love.keypressed(k, k, False); s.step(hold) if hold else None; s.love.keyreleased(k)
    def shot(s, path=None):
        s.c.identity_matrix(); s.love.draw()
        if path: s.surf.write_to_png(path)

class Red:
    """consola.red de mentira entre dos Sim: retardo, pérdida de mensajes rápidos y cortes."""
    def __init__(s, delay=.02, jitter=.02, loss=.05, seed=1):
        s.now, s.up, s.session, s.delay, s.jitter, s.loss = 0, True, 1, delay, jitter, loss
        s.rng, s.box, s.count, s.big = random.Random(seed), ([], []), [0, 0], 0
        s.last = [0, 0]
    def tick(s, dt): s.now += dt
    def cut(s): s.up = False; s.box[0].clear(); s.box[1].clear()
    def join(s): s.up = True; s.session += 1
    def side(s, i): return Side(s, i)

class Side:
    def __init__(s, r, i): s.r, s.i = r, i
    def attach(s, L):
        r, i, t = s.r, s.i, L.table()
        def plain(v):
            if lupa.lua_type(v) == "table": return {k: plain(x) for k, x in v.items()}
            assert v is None or isinstance(v, (bool, int, float, str)), v
            return v
        def lua(v): return L.table_from({k: lua(x) for k, x in v.items()}) if isinstance(v, dict) else v
        def send(sure):
            def f(m):
                if not r.up: return False
                m = plain(m); r.count[i] += 1; r.big = max(r.big, len(repr(m)))
                at = r.now + r.delay + r.rng.random() * r.jitter
                if sure: at = r.last[i] = max(at, r.last[i])  # seguro: en orden
                elif r.rng.random() < r.loss: return True
                r.box[1-i].append((at, len(r.box[1-i]), sure, m)); return True
            return f
        fast = [-1]
        def recv(*_):
            ready = sorted(q for q in r.box[i] if q[0] <= r.now)
            if not ready: return None
            r.box[i].remove(ready[0]); return lua(ready[0][3])
        t.listo = lambda: True if r.up else (False, "sin conexion")
        t.sesion = lambda: r.session
        t.anfitrion = lambda: i == 0
        t.enviar, t.enviarRapido, t.recibir, t.mensajes = send(True), send(False), recv, lambda: recv
        return t

PLAN = """function(g, me)
  local J=require('juego'); local a=me.piece; if not a then return end
  local bs,bx,br=1e9
  for r=1,4 do for x=-2,g.cols+1 do
    if g:fits(a.p,r,x,a.y) then local y=a.y; while g:fits(a.p,r,x,y+1) do y=y+1 end
      for _,c in ipairs(J.SHAPES[a.p][r]) do if y+c[2]>=1 then g.grid[y+c[2]][x+c[1]]=9 end end
      local sum,holes,bump,full,prev=0,0,0,0
      for cx=1,g.cols do local h=0 for cy=1,20 do if g.grid[cy][cx] then if h==0 then h=21-cy end elseif h>0 then holes=holes+1 end end
        sum=sum+h if prev then bump=bump+math.abs(h-prev) end prev=h end
      for cy=1,20 do local n=0 for cx=1,g.cols do if g.grid[cy][cx] then n=n+1 end end if n==g.cols then full=full+1 end end
      for _,c in ipairs(J.SHAPES[a.p][r]) do if y+c[2]>=1 then g.grid[y+c[2]][x+c[1]]=nil end end
      local sc=.51*sum+3.6*holes+.18*bump-.76*full*5
      if sc<bs then bs,bx,br=sc,x,r end end end end
  return bx,br end"""
KEYS1 = dict(a="z", left="left", right="right", up="up")

def bot(s, i=1, keys=KEYS1):
    """Coloca la pieza del jugador i en el mejor sitio usando solo teclas."""
    if not hasattr(s, "plan"): s.plan = s.lua.eval(PLAN)
    g = s.peek()[1]; me = g.players[i]
    if me is None or me.piece is None or g.clearing: return
    x, r = s.plan(g, me)
    if x is None: return
    for _ in range(4):
        if me.piece.r == r: break
        s.key(keys["a"])
    for _ in range(g.cols):
        if me.piece.x == x: break
        s.key(keys["right"] if x > me.piece.x else keys["left"])
    s.key(keys["up"])
