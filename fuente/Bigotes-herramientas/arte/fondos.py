"""Fondos por capas. RGB = color; el canal de profundidad va aparte (gris): 0 = cielo, 64..255 = de lejos a cerca. python3 fondos.py salida/ [nombre]"""
from piezas import *
F = {}
def fondo(W, z0, z1, ppt, near, far, tilt=TILT, seamw=0, samples=9, light='night'):
    def d(f): F[f.__name__] = (f, W, z0, z1, ppt, near, far, tilt, samples, light); return f
    return d
def rep(W):
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        for dx in (-W, W): copy(o, dx)
COL = ['#b88a62', '#c8a47c', '#a86c50', '#d0b490', '#9a8878', '#b87a5a']
def wallm(i):
    k = f'casa{i}'
    if k not in MM: MM[k] = mat(k, [COL[i], COL[(i+1) % 6], COL[i]], .9, .7, .5, 7, .12, wear='#7a6858')
    return MM[k]
class City:
    def __init__(s): s.w = [Mesh() for _ in COL]; s.roof = Mesh(); s.trim = Mesh(); s.lit = Mesh(); s.dk = Mesh(); s.sh = Mesh(); s.br = Mesh(); s.gr = []
    def house(s, x, y, z, w, d, h, roof=True, lit=.3, sc=1.):
        m = s.w[random.randrange(len(COL))]; m.box((x, y+d/2, z+h/2-6), (w, d, h+12), b=.03)
        if roof:
            r = w*R(.18, .28); e = .12*sc
            if random.random() < .6: # hastial de lado: se ve el faldón
                n = max(3, int(w/.16/sc)); 
                for i in range(n):
                    xx = x-w/2-e+(w+2*e)*(i+.5)/n; ww = (w+2*e)/n
                    s.roof.tube([(xx, y-e, z+h-.06), (xx, y+d/2, z+h+r)], ww*.56, 6, True)
                s.roof.box((x, y+d/2, z+h+r), (w+2*e, .14*sc, .12*sc), b=.03)
                m.poly([(x-w/2, z+h), (x+w/2, z+h), (x+w/2, z+h+r*.9), (x-w/2, z+h+r*.9)], y+d*.45, y+d*.55)
            else:
                m.poly([(x-w/2, z+h-.02), (x+w/2, z+h-.02), (x, z+h+r)], y, y+d)
                for sg in (-1, 1):
                    a = (x, z+h+r+.05); b = (x+sg*(w/2+e*1.5), z+h-.1); 
                    s.roof.add([(a[0], y-e, a[1]+.08), (b[0], y-e, b[1]+.08), (b[0], y-e, b[1]-.04), (a[0], y-e, a[1]-.04), (a[0], y+d, a[1]+.08), (b[0], y+d, b[1]+.08), (b[0], y+d, b[1]-.04), (a[0], y+d, a[1]-.04)], [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (3, 2, 6, 7), (1, 5, 6, 2)])
            for _ in range(random.randrange(0, 3)): cx = x+R(-.35, .35)*w; s.br.box((cx, y+d*.3, z+h+r*.7), (.3*sc, .3*sc, r*1.2+.5*sc), b=.03); s.trim.box((cx, y+d*.3, z+h+r*1.3+.27*sc), (.4*sc, .4*sc, .08), b=.02)
        s.trim.box((x, y-.03, z+h-.12), (w+.1, .1, .1), b=.02)
        cols = max(1, int(w/(1.05*sc))); fl = int((h+3)/(1.35*sc))
        for j in range(fl):
            for i in range(cols):
                if random.random() < .18: continue
                wx = x-w/2+w*(i+.5)/cols; wz = z+h-1.0*sc-j*1.35*sc; ww, wh = .36*sc, .62*sc; on = random.random() < lit
                (s.lit if on else s.dk).box((wx, y-.005, wz), (ww, .03, wh), b=.005); s.trim.box((wx, y-.03, wz-wh/2-.04), (ww+.16, .1, .05), b=.01)
                if on: s.dk.box((wx, y-.025, wz), (.035*sc, .02, wh)); s.dk.box((wx, y-.025, wz+.05), (ww, .02, .03*sc))
                if random.random() < .7:
                    for q in (-1, 1): s.sh.box((wx+q*(ww/2+.1*sc), y-.03, wz), (.17*sc, .04, wh), b=.01)
    def tower(s, x, y, z, w, h, dome=True):
        m = s.w[random.choice((1, 3, 4))]; m.box((x, y, z+h/2-5), (w, w, h+10), b=.04)
        for k in (.55, .8, 1): s.trim.box((x, y, z+h*k), (w+.25, w+.25, .14), b=.03)
        for q in (-1, 1): (s.lit if random.random() < .7 else s.dk).poly([(x+q*w*.22+p[0], z+h*.84+p[1]) for p in archpts(w*.24, h*.1+.2)], y-w/2-.02, y-w/2)
        if dome: s.roof.lathe([(w*.52, z+h), (w*.5, z+h+w*.2), (w*.36, z+h+w*.45), (w*.12, z+h+w*.6), (.05, z+h+w*.85), (.01, z+h+w*1.1)], (x, y, 0), 20)
        else:
            n = 4; s.roof.lathe([(w*.78, z+h), (.02, z+h+w*1.1)], (x, y, 0), 4)
    def cypress(s, x, y, z, h): s.gr += [(x+R(-.04, .04), y, z+h*t, h*.13*sin(min(1, t*1.15+.08)*pi)**.6+.02, 46) for t in np.linspace(.05, 1, 12)]
    def bush(s, x, y, z, r): s.gr += [(x+R(-r, r), y+R(-r, r)*.4, z+R(0, r), r*.7, 70) for _ in range(6)]
    def done(s, W, roof='tile'):
        for i, m in enumerate(s.w):
            if m.n: m.obj(wallm(i))
        for m, k in ((s.roof, roof), (s.trim, 'stonew'), (s.lit, 'lit'), (s.dk, 'dark'), (s.sh, 'shutter'), (s.br, 'brick')):
            if m.n: m.obj(M_(k), k == roof and roof == 'x')
        if s.gr: ivy(s.gr, 'leafd', (.06, .13))
        rep(W)
@fondo(44, -2, 17, 48, 0, 60)
def ciudad_lejos():
    c = City(); W = 44
    for row in range(9):
        y = 58-row*6.4; sc = .62; base = 5.2*(1-row/9)**1.2-2.6*(row/9)-y*.2; x = R(0, 1)
        while x < W-1: w = R(1.6, 3.2); h = R(1.6, 3.4)+1.2; c.house(x+w/2, y+R(-1, 1), base+R(-.3, .3), w, 2.2, h, lit=.24, sc=sc); x += w+R(-.25, .35)
        for _ in range(3): c.cypress(R(0, W), y-1, base+1.5, R(1.6, 3))
    c.tower(29, 60, -8.4, 3.6, 9.6); c.tower(26.4, 60, -8.4, 1.1, 10.2); c.tower(31.8, 60, -8.4, 1.1, 10.2); c.tower(9, 48, -6.4, 1.5, 9.4, False); c.tower(38, 40, -6.5, 1.3, 7.6, False); c.tower(17.5, 54, -8, 1.2, 8.8); c.done(W)
@fondo(40, -5, 14, 64, 0, 30)
def ciudad_medio():
    c = City(); W = 40
    for row in range(3):
        y = 22-row*9; base = [1.5, -1, -4][row]-y*.2; x = R(0, 1)
        while x < W-2: w = R(3, 5.4); h = R(3.2, 6.4); c.house(x+w/2, y+R(-1, 1), base, w, 3.4, h, lit=.26, sc=1.05); x += w+R(-.1, 1.6 if row == 2 else .8)
        for _ in range(3): c.cypress(R(0, W), y-1.2, base+1, R(3, 6))
    for _ in range(5): c.bush(R(0, W), 3, -1, 1)
    c.tower(12, 24, -4.5, 2.4, 12, False); c.done(W)
@fondo(44, -2, 17, 48, 0, 60)
def ruinas_lejos(): ruins(44, [(58-i*7, -y0) for i, y0 in enumerate((6, 7, 8, 8.5, 9, 9, 8.6, 8))], .62)
@fondo(40, -5, 14, 64, 0, 30)
def ruinas_medio(): ruins(40, [(22, -4.5), (12, -5.5), (3, -6.5)], 1.1)
def ruins(W, rows, sc):
    C = Mesh(); D = Mesh(); I = Mesh(); L = Mesh()
    for y, base in rows:
        x = R(0, 2)
        while x < W-2*sc:
            w = R(2.6, 5)*sc; h = R(8, 17)*sc; cols = int(w/(.8*sc)); fl = int(h/(1.2*sc)); cut = [fl-int(abs(random.gauss(0, 2.4))) for _ in range(cols+1)]
            for i in range(cols+1): # pilares
                hh = max(1, cut[i])*1.2*sc; C.box((x+i*w/cols, y, base+hh/2-3), (.2*sc, .4, hh+6), (0, R(-.02, .02), 0), .02)
            for j in range(-2, fl):
                for i in range(cols):
                    if j >= min(cut[i], cut[i+1]): 
                        if random.random() < .25: I.tube([(x+i*w/cols, y, base+j*1.2*sc), (x+i*w/cols+R(-.3, .3), y, base+j*1.2*sc+.6)], .025, 5)
                        continue
                    C.box((x+(i+.5)*w/cols, y, base+j*1.2*sc), (w/cols+.02, .5, .18*sc), (0, R(-.05, .05) if random.random() < .15 else 0, 0), .02)
                    if random.random() < .6: C.box((x+(i+.5)*w/cols, y-.03, base+(j+.3)*1.2*sc), (w/cols, .2, .42*sc), b=.02)
                    D.box((x+(i+.5)*w/cols, y+.6, base+(j+.5)*1.2*sc), (w/cols, .1, 1.2*sc))
                    if random.random() < .025: L.box((x+(i+.5)*w/cols, y+.3, base+(j+.72)*1.2*sc), (w/cols*.7, .05, .4*sc))
            x += w+R(.1, 1.8)*sc
        for _ in range(60): r = R(.1, .5)*sc; C.box((R(0, W), y-1, base+R(1, 1.8)), (r*2, r, r), (R(0, 3), R(0, 3), 0), .02)
    C.obj(M_('concrete')); D.obj(M_('dark')); I.obj(M_('rust')); L.obj(M_('flame')); rep(W)
@fondo(44, -2, 17, 48, 0, 60)
def medina_lejos(): medina(44, [(58-i*6.4, 3-i*.75) for i in range(9)], .6, True)
@fondo(40, -5, 14, 64, 0, 30)
def medina_medio(): medina(40, [(22, 0), (12, -2.5), (3, -4.5)], 1.05, False)
def medina(W, rows, sc, far):
    M = Mesh(); L = Mesh(); D = Mesh(); G = Mesh(); T = Mesh(); gr = []; Aw = Mesh()
    for y, base in rows:
        base -= y*.2; x = R(0, 1)
        while x < W-1.5*sc:
            w = R(2.2, 4.6)*sc; h = R(2.6, 6)*sc; M.box((x+w/2, y+1, base+h/2-5), (w, 2, h+10), b=.03)
            n = int(w/(.42*sc))
            for i in range(n):
                if i % 2 == 0: M.box((x+(i+.5)*w/n, y+.1, base+h+.12*sc), (w/n, .22, .3*sc), b=.02)
            M.box((x+w/2, y-.02, base+h-.12*sc), (w+.08, .14, .12*sc), b=.02)
            for j in range(int((h+2)/(1.4*sc))):
                for i in range(max(1, int(w/(1.1*sc)))):
                    if random.random() < .35: continue
                    c = max(1, int(w/(1.1*sc))); wx = x+w*(i+.5)/c; wz = base+h-1.25*sc-j*1.4*sc; (L if random.random() < .32 else D).poly([(wx+p[0], wz+p[1]) for p in archpts(.36*sc, .7*sc)], y-.02, y+.02)
            k = random.random()
            if k < .22: rr = w*.3; G.lathe([(rr, base+h), (rr*1.08, base+h+rr*.5), (rr*.8, base+h+rr*1.15), (rr*.3, base+h+rr*1.55), (.03, base+h+rr*1.95), (.01, base+h+rr*2.5)], (x+w/2, y+1, 0), 22)
            elif k < .32: hh = R(3, 5)*sc; T.box((x+w/2, y+1, base+h+hh/2), (.9*sc, .9*sc, hh), b=.03); T.box((x+w/2, y+1, base+h+hh), (1.2*sc, 1.2*sc, .16*sc), b=.03); T.box((x+w/2, y+1, base+h+hh+.5*sc), (.55*sc, .55*sc, 1*sc), b=.03); G.lathe([(.32*sc, 0), (.3*sc, .3*sc), (.03, .7*sc), (.01, 1*sc)], (x+w/2, y+1, base+h+hh+1*sc), 14); L.poly([(x+w/2+p[0], base+h+hh*.7+p[1]) for p in archpts(.26*sc, .6*sc)], y+1-.47*sc, y+1-.44*sc)
            x += w+R(-.1, .3)*sc
        for _ in range(2):
            px = R(0, W); pz = base+R(4.5, 6.5)*sc; G2 = [(px, y-.6, base), (px+.2, y-.6, pz)]; T.tube(G2, .09*sc, 7)
            for a in range(9): e = a*.7; gr += [(px+.2+cos(e)*q*1.1*sc, y-.6, pz+(.5*q-.75*q*q)*sc, .1*sc, 14) for q in np.linspace(.15, 1, 7)]
    M.obj(M_('sand')); T.obj(M_('stonew')); G.obj(M_('blue'), True); L.obj(M_('lit')); D.obj(M_('dark')); ivy(gr, 'leafd', (.05*sc, .11*sc)); rep(W)
def terrain(W, y0, y1, hf, m, nx=260, ny=60):
    q = Mesh(); vs = [(i/(nx-1)*3*W-W, y0+(y1-y0)*(j/(ny-1)), hf(i/(nx-1)*3*W-W, y0+(y1-y0)*(j/(ny-1)))) for j in range(ny) for i in range(nx)]
    q.add(vs, [(j*nx+i, j*nx+i+1, (j+1)*nx+i+1, (j+1)*nx+i) for j in range(ny-1) for i in range(nx-1)]); q.obj(m, True)
@fondo(44, -2, 17, 48, 0, 60)
def desierto_lejos():
    W = 44; w = 2*pi/W
    terrain(W, -6, 60, lambda x, y: 1.6*abs(sin((x+y*.35)*w*1.5+.6*sin(y*.12)))**1.5*(1+.3*sin(y*.3))+1.5*sin(x*w+y*.07)-1.0-y*.075, M_('sandf'), 300, 110)
    P_ = Mesh()
    for x, y, h in ((30, 50, 6.5), (35, 54, 4.6), (9, 56, 3.4)):
        for k in range(int(h/.35)): s = (h-k*.35)*.8; P_.box((x, y, -5.5+k*.35), (s*2, s*2, .34), b=.02)
    P_.obj(M_('sand')); rep(W)
@fondo(40, -5, 14, 64, 0, 30)
def desierto_medio():
    W = 40; w = 2*pi/W; terrain(W, -3, 26, lambda x, y: 1.7*abs(sin((x-y*.4)*w*1+1))**1.4+.8*sin(x*w*2+y*.2)-1.8-y*.09, M_('sandf'), 300, 80); M = Mesh()
    for x, y, h in ((7, 14, 9), (19, 20, 7), (31, 10, 8.5)):
        z0 = -2.4-y*.1
        for a, b in zip(np.linspace(0, 1, 9), np.linspace(0, 1, 9)[1:]):
            for t in (-1, 1):
                p = lambda s, k: (x+s*(1.7-1.3*k), y+t*.6*(1-.6*k), z0+h*k); M.tube([p(-1, a), p(-1, b)], .08, 6); M.tube([p(1, a), p(1, b)], .08, 6); M.tube([p(-1, a), p(1, b)], .04, 5); M.tube([p(1, a), p(-1, b)], .04, 5); M.tube([p(-1, b), p(1, b)], .05, 5)
        M.box((x, y, z0+h+.1), (1.2, .8, .2))
    M.obj(M_('dark')); rocks = Mesh()
    for _ in range(30): x, y = R(0, W), R(0, 20); r = R(.3, 1.1); rocks.box((x, y, 1.7*abs(sin((x-y*.4)*w+1))**1.4+.8*sin(x*w*2+y*.2)-1.8-y*.09), (r*1.6, r, r*1.3), (R(0, .4), R(-.3, .3), R(0, 3)), r*.3, .1*r)
    rocks.obj(M_('sand')); rep(W)
@fondo(44, -2, 17, 48, 0, 60)
def mar_lejos():
    W = 44; w = 2*pi/W; b = N('mar'); co = b.n('TexCoord').outputs['Object']; mp = b.n('Mapping', Vector=co); mp.inputs['Scale'].default_value = (.5, 1.6, 1); n = b.n('TexNoise', Vector=mp.outputs[0], Scale=1.1, Detail=6., Roughness=.6).outputs[0]; p = b.n('BsdfPrincipled', Roughness=.16, Normal=b.n('Bump', Strength=.9, Distance=.5, Height=n).outputs[0]); p.inputs[0].default_value = hexc('#14384e'); q = Mesh(); q.box((W/2, 20, -4.6), (W*4, 60, .2)); q.obj(b.out(p.outputs[0]))
    terrain(W, 46, 60, lambda x, y: -4.8+max(0, 2.2*sin(x*w+1)+1.5*sin(x*w*2)+.6*sin(x*w*5))*(1-abs(y-53)/7), M_('rock'), 220, 26); c = City()
    for i in range(16): x = 3+i*1.1; c.house(x, 45+R(-1, 1), -5.1+abs(sin(i*.6))*.8, R(.9, 1.4), 1, R(1.1, 1.9), lit=.6, sc=.5)
    c.done(W)
@fondo(40, -5, 14, 64, 0, 30)
def mar_medio():
    W = 40; M = Mesh(); S = Mesh(); Wd = Mesh()
    for x, y, k in ((6, 14, 1.2), (21, 18, 1.0), (33, 9, 1.35)):
        z = -4.6-y*.02; n = 17; vs = []
        for i in range(n):
            t = i/(n-1)*2-1; ww = .8*k*(1-abs(t)**2.5)+.02
            for j in range(7): q = j/6*pi; top = .9*k+.7*k*t*t; vs.append((x+t*3.2*k, y-cos(q)*ww, z+(top-(top+.6)*sin(q)**.6 if 0 < j < 6 else top)))
        Wd.add(vs, [(i*7+j, i*7+j+1, (i+1)*7+j+1, (i+1)*7+j) for i in range(n-1) for j in range(6)])
        for mx, h in ((-1.1, 6.2), (.8, 7.6)):
            Wd.tube([(x+mx*k, y, z), (x+mx*k, y, z+h*k)], .07*k, 8)
            for hh in (.45, .7, .88): Wd.tube([(x+mx*k-1.2*k*(1.2-hh), y-.1, z+h*k*hh), (x+mx*k+1.2*k*(1.2-hh), y-.1, z+h*k*hh)], .04*k, 6); S.tube([(x+mx*k-1.1*k*(1.2-hh), y-.15, z+h*k*hh-.05), (x+mx*k+1.1*k*(1.2-hh), y-.15, z+h*k*hh-.05)], .1*k, 8)
            for e in (-3, 3): Wd.tube([(x+mx*k, y, z+h*k*.95), (x+e*k, y, z+1.2*k)], .012, 4)
    Wd.obj(M_('woodd'), False); S.obj(M_('cream'), True); b = N('mar2'); co = b.n('TexCoord').outputs['Object']; mp = b.n('Mapping', Vector=co); mp.inputs['Scale'].default_value = (.4, 1.5, 1); nn = b.n('TexNoise', Vector=mp.outputs[0], Scale=1., Detail=6., Roughness=.6).outputs[0]; p = b.n('BsdfPrincipled', Roughness=.14, Normal=b.n('Bump', Strength=1., Distance=.5, Height=nn).outputs[0]); p.inputs[0].default_value = hexc('#123044'); q = Mesh(); q.box((W/2, 10, -4.6), (W*4, 40, .2)); q.obj(b.out(p.outputs[0])); rep(W)
# ------------------------------ interiores: pared con arcos y profundidad detrás
def arcade(W, H, wm, tm, n, span, hgt, deco, y2=5):
    bay = W/n; K = Mesh(); T = Mesh(); 
    for i in range(n):
        cx = (i+.5)*bay; arc = archpts(span, hgt, 22); N0 = len(arc)
        out = []
        for p in arc: # cara frontal: del arco al borde del vano
            if p[1] <= 0.01: out.append((bay/2*(1 if p[0] > 0 else -1), 0))
            else:
                a = atan2_(p[1]-(hgt-span/2), p[0]); dx, dz = cos(a), sin(a); t = min((bay/2)/abs(dx) if abs(dx) > 1e-6 else 1e9, (H-(hgt-span/2))/dz if dz > 1e-6 else 1e9); out.append((dx*t, hgt-span/2+dz*t))
        vs = [(cx+p[0], 0, p[1]) for p in arc]+[(cx+p[0], 0, p[1]) for p in out]+[(cx+p[0], 1.6, p[1]) for p in arc]; K.add(vs, [(k, k+1, N0+k+1, N0+k) for k in range(N0-1)]+[(k+1, k, 2*N0+k, 2*N0+k+1) for k in range(N0-1)])
        for sx in (-1, 1): K.add([(cx+sx*bay/2, 0, H), (cx+sx*bay/2, 0, H-.01), (cx+sx*bay/2*.98, 0, H)], [(0, 1, 2)])
        m = 17
        for k in range(m): a = pi*(k+.5)/m; r = span/2+.24; T.box((cx+r*cos(a), -.05, hgt-span/2+r*sin(a)), (pi*r/m*.96, .3, .46), (0, -a-pi/2, 0), .03, .012)
        for s in (-1, 1):
            z = .25
            while z < hgt-span/2: T.box((cx+s*(span/2+.24), -.05, z), (.5, .3, .47), b=.03, jit=.012); z += .5
    K.obj(wm); T.obj(tm); deco(bay)
def atan2_(a, b): return math.atan2(a, b)
def boxmap(name, src, sc, bw, bh, cols, moss=None): # sillares/ladrillo procedimental para caras planas
    b = N(name); co = b.n('TexCoord').outputs['Object']; sp = b.n('SeparateXYZ', Vector=co); v = b.n('CombineXYZ', X=b.math('ADD', sp.outputs[0], sp.outputs[1]), Y=sp.outputs[2]).outputs[0]
    t = b.n('TexBrick', Vector=v, Scale=1., Mortar_Size=.03, Mortar_Smooth=.4, Bias=0., Brick_Width=bw, Row_Height=bh); t.inputs[1].default_value = hexc(cols[0]); t.inputs[2].default_value = hexc(cols[1]); t.inputs[3].default_value = hexc(cols[2]); n = b.n('TexNoise', Vector=co, Scale=1.4, Detail=8., Roughness=.65).outputs[0]
    c = b.mix(.7, t.outputs[0], b.ramp(n, [(.3, .2), (.7, 1.)]), 'OVERLAY'); h = b.math('ADD', b.math('MULTIPLY', t.outputs[1], -.8), n)
    if moss: c = b.mix(b.ramp(b.n('TexNoise', Vector=co, Scale=.6, Detail=6.).outputs[0], [(.52, 0.), (.66, .8)]), c, moss)
    p = b.n('BsdfPrincipled', Base_Color=c, Roughness=.85, Normal=b.n('Bump', Strength=.8, Distance=.12, Height=h).outputs[0]); return b.out(p.outputs[0])
def spot(x, y, z, col, k, r=.3): l = bpy.data.lights.new('p', 'POINT'); l.energy = k; l.color = hexc(col)[:3]; l.shadow_soft_size = r; o = bpy.data.objects.new('p', l); o.location = (x, y, z); bpy.context.scene.collection.objects.link(o)
def interior(W, col, k, far): # luces cálidas/frías al fondo
    for i in range(-1, 5): spot((i+.5)*W/3, 3.4, 6, col, k)
    q = Mesh(); q.box((W/2, 9, 8), (W*4, .3, 40)); q.obj(far); q = Mesh(); q.box((W/2, 5, -.3), (W*4, 12, .4)); q.obj(far)
@fondo(24, 0, 17, 64, -1, 9, 0, light='in')
def in_bodega():
    m = boxmap('lad', 0, 1, .55, .22, ('#7a4430', '#9a5a3c', '#4a3228')); interior(24, '#ffb060', 420, m)
    def deco(bay):
        B = Mesh(); H = Mesh()
        for i in range(3):
            for j in range(3):
                for k in range(3-j): x = (i+.5)*bay-1.7+k*1.7+j*.85; z = .85+j*1.45; b0 = Mesh(); h0 = Mesh(); barrel(b0, h0, (0, 0, 0), .82, 1.6); r = lambda v: np.stack([v[:, 0]+x, v[:, 2]+2.2, v[:, 1]+z], 1); 
                    # tumbado: el eje Z pasa a Y
                for k in range(3-j):
                    x = (i+.5)*bay-1.7+k*1.7+j*.85; z = .85+j*1.45; b0 = Mesh(); h0 = Mesh(); barrel(b0, h0, (0, 0, 0), .82, 1.6); d = Mesh(); d.lathe([(.7, 1.54), (.02, 1.54)], seg=18)
                    for src, dst in ((b0, B), (h0, H), (d, B)):
                        for v in [np.concatenate(src.v)]: dst.add(np.stack([v[:, 0]+x, 3.6-v[:, 2], v[:, 1]+z], 1), src.f)
        B.obj(M_('wood')); H.obj(M_('iron'), True)
    arcade(24, 17, m, M_('stonew'), 3, 5.6, 8.6, deco); beams(24, 11.5)
def beams(W, z):
    M = Mesh(); M.box((W/2, -.3, z), (W*2, .5, .6), b=.05)
    for i in range(12): M.box((i*2+1, -.6, z+.5), (.4, 1.4, .4), b=.05)
    M.obj(M_('woodd'))
@fondo(24, 0, 17, 64, -1, 9, 0, light='in')
def in_cripta():
    m = boxmap('sill', 0, 1, 1.3, .62, ('#5a6072', '#747a8a', '#2e323e'), '#3e5a48'); interior(24, '#80b0ff', 380, m)
    def deco(bay):
        for i in range(3):
            c = (i+.5)*bay
            for j in range(3):
                for k in (-1, 0, 1):
                    if random.random() < .75: skull((c+k*1.3, 4.6, 2.2+j*1.7), .34)
                s = Mesh(); s.box((c, 4.9, 1.65+j*1.7), (4.6, .9, .16), b=.03); s.obj(M_('stone'))
            t = Mesh(); t.box((c, 2.4, .6), (3, 1.3, 1.2), b=.08); t.box((c, 2.4, 1.3), (3.3, 1.5, .24), b=.06); t.obj(M_('stone'))
    arcade(24, 17, m, M_('stone'), 3, 5.2, 9.2, deco); webs(24)
def webs(W):
    M = Mesh()
    for i in range(26): x = R(0, W); z = R(10, 16.5); M.tube([(x+t*R(1, 2.2), -.2, z-1.1*sin(t*pi)) for t in np.linspace(0, 1, 9)], .012, 4)
    M.obj(M_('cream'))
@fondo(24, 0, 17, 64, -1, 9, 0, light='in')
def in_alcantarilla():
    m = boxmap('ladv', 0, 1, .55, .22, ('#4c5a44', '#66745a', '#2a3428'), '#3c6a3a'); interior(24, '#b8ff9a', 380, m)
    def deco(bay):
        M = Mesh(); W_ = Mesh()
        for i in range(3):
            c = (i+.5)*bay; M.tube([(c, 8.6, 5), (c, 6.2, 5)], 1.25, 26); M.tube([(c, 6.5, 5), (c, 6.1, 5)], 1.42, 26); D = Mesh(); D.tube([(c, 6.05, 5), (c, 6.0, 5)], 1.12, 26); D.obj(M_('dark'))
            for k in range(5): W_.tube([(c-.6+k*.3, 6-.1*t, 4.0-t*4.2) for t in np.linspace(0, 1, 8)], .15, 6)
        M.obj(M_('metal'), True); b = N('chorro'); p = b.n('BsdfPrincipled', Roughness=.1); p.inputs[0].default_value = hexc('#7ab86a'); W_.obj(b.out(p.outputs[0]), True)
    arcade(24, 17, m, M_('stone'), 3, 6, 8.8, deco); pipes(24, 12.2)
def pipes(W, z):
    M = Mesh()
    for k, r in ((0, .34), (.95, .2), (1.5, .14)):
        M.tube([(-W, -.5, z+k), (2*W, -.5, z+k)], r, 18)
        for i in range(-6, 14): M.tube([(i*4+k-.1, -.5, z+k), (i*4+k+.1, -.5, z+k)], r*1.28, 18)
    M.obj(M_('metal'), True, bevel=.02)
@fondo(24, 0, 17, 64, -1, 9, 0, light='in')
def in_fabrica():
    m = boxmap('chapa', 0, 1, 2., 1.4, ('#36505a', '#48646e', '#1a2a30'), '#7a4a2a'); interior(24, '#ff9a4a', 420, m); M = Mesh(); G = Mesh(); L = Mesh()
    def gear(x, y, z, r, n):
        pts = []
        for i in range(n*4): a = tp_*i/(n*4); rr = r if i % 4 in (1, 2) else r*.84; pts.append((x+rr*cos(a), z+rr*sin(a)))
        G.poly(pts, y, y+.35); G.lathe([(r*.2, 0), (r*.2, .1)], (0, 0, 0), 4); q = Mesh(); q.tube([(x, y-.12, z), (x, y+.1, z)], r*.24, 16); q.obj(M_('iron'), True)
        for k in range(6): a = k*pi/3; D = Mesh(); D.tube([(x+r*.52*cos(a), y-.01, z+r*.52*sin(a)), (x+r*.52*cos(a), y-.03, z+r*.52*sin(a))], r*.17, 14); D.obj(M_('dark'))
    for i in range(3):
        c = i*8+4; gear(c-1.6, 2.4, 6.6, 2.1, 14); gear(c+1.5, 2.6, 4.2, 1.7, 11); gear(c+1.9, 2.2, 8.4, 1.1, 8); M.lathe([(1.4, 0), (1.5, .3), (1.5, 3.2), (1.1, 3.9), (.4, 4.2), (.4, 12)], (c-2.6, 5, 0), 26)
        for k in range(3): L.tube([(c+3.2, 4.4, 1.2+k*1.3), (c+3.2, 4.35, 1.2+k*1.3)], .4, 18)
    G.obj(M_('rust'), bevel=.03); M.obj(M_('metal'), True, bevel=.03); L.obj(M_('flame')); arcade(24, 17, m, M_('metal'), 3, 6.4, 10.4, lambda b: None); pipes(24, 12.6)
tp_ = 2*pi
@fondo(24, 0, 17, 64, -1, 9, 0, light='in')
def in_tumba():
    m = boxmap('silt', 0, 1, 1.6, .8, ('#a87c48', '#c89a5e', '#6a4c2c')); interior(24, '#ffc060', 420, m); C = Mesh(); G = Mesh()
    for i in range(3): # columnas y gatos sentados al fondo
        x = i*8; C.lathe([(1.0, 0), (1.05, .5), (.8, .7), (.72, 9.4), (1.0, 9.8), (1.35, 10.8), (1.4, 11.2)], (x, -.7, 0), 28); G.lathe([(.76, 8.4), (.78, 8.9)], (x, -.7, 0), 28); G.lathe([(.8, 1.2), (.82, 1.6)], (x, -.7, 0), 28); c = x+4
        G.ball((c, 4.5, 3.1), (1.0, .9, 1.4)); G.ball((c, 4.2, 4.9), (.75, .7, 1.2)); G.ball((c, 4, 6.7), (.8, .75, .75))
        for q in (-1, 1): G.poly([(c+q*.15, 7.2), (c+q*.8, 7), (c+q*.72, 8.3)], 3.9, 4.2); G.tube([(c+q*.45, 3.4, 5), (c+q*.45, 3.2, 1.6)], .26, 12)
        C.box((c, 4.4, .8), (3.6, 2.4, 1.6), b=.08)
    q = Mesh(); W = 24 # jeroglíficos inventados: gatos, peces, ojos y olas
    for i in range(48):
        x = i*.5+.25; z = 12.6; k = i % 6
        if k == 0: q.tube([(x+.16*cos(a), -.04, z+.09*sin(a)) for a in np.linspace(0, tp_, 14)], .02, 5); q.ball((x, -.04, z), .05)
        elif k == 1: q.poly([(x-.16, z), (x, z+.09), (x+.1, z), (x+.2, z+.09), (x+.2, z-.09), (x+.1, z), (x, z-.09)], -.05, 0)
        elif k == 2: q.poly([(x-.12, z-.18), (x+.1, z-.18), (x+.08, z+.02), (x+.12, z+.2), (x+.03, z+.13), (x-.06, z+.2), (x-.04, z)], -.05, 0)
        elif k == 3: q.tube([(x-.2+t*.4, -.03, z+.05*sin(t*18)) for t in np.linspace(0, 1, 24)], .02, 5)
        elif k == 4: q.poly([(x-.13, z-.15), (x+.13, z-.15), (x, z+.16)], -.05, 0)
        else: q.tube([(x, -.03, z-.18), (x, -.03, z+.18)], .025, 5); q.tube([(x-.1, -.03, z+.06), (x+.1, -.03, z+.06)], .025, 5)
    q.obj(M_('blue')); b = Mesh()
    for z in (12.15, 13.05): b.box((12, -.03, z), (72, .1, .08))
    b.obj(M_('gold')); C.obj(M_('sand'), True, bevel=.02); G.obj(M_('gold'), True); arcade(24, 17, m, M_('sand'), 3, 5.4, 9.6, lambda b: None)

def night():
    world('#5a78c0', .32); sun((50, 0, 140), '#a8c4ff', 3.4, .05); sun((42, 0, -50), '#7f94d8', .5, .3)
def inside():
    world('#6a7490', .28); sun((50, 0, -30), '#c8d4ff', .8, .4)
if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for name in (sys.argv[2:] or F):
        f, W, z0, z1, ppt, near, far, tl, spp, light = F[name]; MM.clear(); s = reset(spp); (night if light == 'night' else inside)(); random.seed(zlib.crc32(name.encode())); t = time.time(); f(); s.cycles.diffuse_bounces = 1
        im = shot(0, W, z0, z1, ppt=ppt, tilt=tl)
        # profundidad: mismo encuadre, material de emisión según la distancia
        d = N('prof'); cd = d.n('NewGeometry').outputs['Position']; y = d.n('SeparateXYZ', Vector=cd).outputs[1]; m = d.n('MapRange', Value=y); m.inputs[1].default_value = near; m.inputs[2].default_value = far; m.inputs[3].default_value = 1; m.inputs[4].default_value = 0; e = d.n('Emission', Strength=1.); d.t.links.new(m.outputs[0], e.inputs[0]); dm = d.out(e.outputs[0])
        bpy.context.view_layer.material_override = dm; s.view_settings.view_transform = 'Raw'; s.cycles.use_denoising = False; st = lights_off() if 'Background' in s.world.node_tree.nodes else None
        dp = shot(0, W, z0, z1, ppt=ppt, tilt=tl, samples=8); bpy.context.view_layer.material_override = None
        a = dp[..., 3].astype(np.float32)/255; g = a*(64+191*np.clip(dp[..., 0].astype(np.float32)/255, 0, 1))
        rgb = im[..., :3].copy(); h = im[..., 3] < 8
        if h.any(): rgb = cv2.inpaint(rgb, cv2.dilate(h.astype(np.uint8), np.ones((3, 3))) & cv2.dilate((~h).astype(np.uint8), np.ones((9, 9))), 3, cv2.INPAINT_TELEA); rgb[cv2.dilate((~h).astype(np.uint8), np.ones((9, 9))) == 0] = 0
        cv2.imwrite(f'{out}/{name}.png', rgb); cv2.imwrite(f'{out}/{name}_z.png', g.astype(np.uint8)); print('FONDO', name, rgb.shape, round(time.time()-t, 1), flush=True)
