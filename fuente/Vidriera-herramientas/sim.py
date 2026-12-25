"""Ejecuta el juego en LuaJIT con una API love.* simulada sobre cairo."""
import math, os, sys, random
import cairocffi as cairo
from lupa import luajit21 as lupa
AQUI = os.path.dirname(os.path.abspath(__file__))
G = os.path.join(AQUI, "..", "Vidriera") + "/"

class Sim:
    def __init__(s, w=1280, h=720, osname="OS X", safe=None):
        s.w, s.h, s.files, s.sounds = w, h, {}, []
        s.lua = L = lupa.LuaRuntime(unpack_returned_tuples=True)
        s.color, s.lw, s.font = (1,1,1,1), 1, None
        s.surf = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
        s.c = cairo.Context(s.surf); s.c.select_font_face("Bitstream Vera Sans")
        g = L.globals(); g.package.path = G + "?.lua"
        L.execute("""
        love={keyboard={isDown=function() return CMD==true end},graphics={},audio={},math={},system={},window={},filesystem={},event={}}
        jit.off() -- como en iOS
        """)
        lv = g.love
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
            t = L.table(); t.size = size; t.getHeight = lambda *_: size*1.164; return t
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
        rng = random.Random(3); s.rng = rng
        put(lv.math, random=lambda n=None: rng.random() if n is None else rng.randint(1,int(n)))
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

def bot(s, J=None):
    """Coloca la pieza actual en el mejor sitio usando solo teclas."""
    L = s.lua
    if not hasattr(s, "plan"):
        s.plan = L.eval("""function(g)
          local J=require('juego'); local a=g.piece; if not a then return end
          local bs,bx,br=1e9
          for r=1,4 do for x=-2,11 do
            if g:fits(a.p,r,x,a.y) then local y=a.y; while g:fits(a.p,r,x,y+1) do y=y+1 end
              for _,c in ipairs(J.SHAPES[a.p][r]) do if y+c[2]>=1 then g.grid[y+c[2]][x+c[1]]=9 end end
              local sum,holes,bump,full,prev=0,0,0,0
              for cx=1,10 do local h=0 for cy=1,20 do if g.grid[cy][cx] then if h==0 then h=21-cy end elseif h>0 then holes=holes+1 end end
                sum=sum+h if prev then bump=bump+math.abs(h-prev) end prev=h end
              for cy=1,20 do local n=0 for cx=1,10 do if g.grid[cy][cx] then n=n+1 end end if n==10 then full=full+1 end end
              for _,c in ipairs(J.SHAPES[a.p][r]) do if y+c[2]>=1 then g.grid[y+c[2]][x+c[1]]=nil end end
              local sc=.51*sum+3.6*holes+.18*bump-.76*full*10*.5
              if sc<bs then bs,bx,br=sc,x,r end end end end
          return bx,br end""")
    g = s.peek()[1]
    pl = s.plan(g)
    if not pl or g.piece is None: return
    x, r = pl
    for _ in range(4):
        if g.piece.r == r: break
        s.key("z")
        if g.piece is None: return
    for _ in range(12):
        if g.piece.x == x: break
        s.key("right" if x > g.piece.x else "left")
    s.key("up")
