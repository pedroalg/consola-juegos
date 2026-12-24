"""Todas las piezas del decorado. python3 piezas.py salida/ [nombre...]"""
from kit3d import *
import sys, json, zlib
from math import sin, cos, pi, radians
R = random.uniform
OUT = sys.argv[1] if len(sys.argv) > 1 else '/tmp/piezas'
MM = {}
def M_(k):
    if k in MM: return MM[k]
    D = dict(
        brick=lambda: mat('brick', ['#5e2c22', '#a04e36', '#c57850', '#824431'], .85, 2.2, .5, 18, .5),
        brickg=lambda: mat('brickg', ['#3c3a30', '#626048', '#87805e', '#4c5040'], .7, 2.2, .5, 18, .5, moss='#4a6a34'),
        mortar=lambda: mat('mortar', ['#5c5048', '#867668'], .95, 3, .6, 30),
        dark=lambda: mat('dark', ['#17151c', '#2a2830'], .9, 3, .4, 20),
        plaster=lambda: mat('plaster', ['#a39a8c', '#d8cfbd', '#f0e8d8', '#b8ab98'], .9, .9, .35, 9, 0),
        stone=lambda: mat('stone', ['#5a5d6a', '#868a96', '#a9aab0', '#6c6e78'], .85, 1.6, .7, 9, .4),
        stonew=lambda: mat('stonew', ['#8a8478', '#bdb5a4', '#ddd4c0', '#9a9384'], .8, 1.8, .5, 10, .3),
        slab=lambda: mat('slab', ['#5a6070', '#7f8696', '#9ea2ac', '#666c7c'], .5, 1.6, .4, 12, .35, wet=.12),
        cobble=lambda: mat('cobble', ['#363c4e', '#59607a', '#7c829a', '#444a60'], .38, 2, .4, 14, .5, wet=.1),
        concrete=lambda: mat('concrete', ['#6e6c6c', '#96928c', '#aeaaa0', '#7c7874'], .9, 1.2, .5, 12, .2, wear='#5a5652'),
        metal=lambda: mat('metal', ['#3c5058', '#587078', '#74909a', '#465a62'], .45, 1.8, .25, 16, .25, metal=.7, wear='#7a3e20'),
        rust=lambda: mat('rust', ['#6e3018', '#a04a20', '#c8692c', '#5a2a18'], .7, 2, .5, 16, .3, metal=.4),
        girder=lambda: mat('girder', ['#a8501c', '#d87a24', '#eda038', '#a04c1c'], .55, 1.4, .3, 14, .15, metal=.3, wear='#5c2c18'),
        iron=lambda: mat('iron', ['#22262e', '#363c48', '#4a5260'], .5, 3, .25, 20, .2, metal=.8),
        wood=lambda: mat('wood', ['#5a3a22', '#8a5e38', '#b48250', '#6e482a'], .75, 2, .5, 9, .4, stretch=(1, 1, 7)),
        woodh=lambda: mat('woodh', ['#54361f', '#855a34', '#ac7a48', '#694426'], .75, 2, .5, 9, .4, stretch=(.8, 7, 7)),
        woodw=lambda: mat('woodw', ['#4a4038', '#786a5a', '#988a74', '#5c5044'], .8, 2, .5, 9, .4, stretch=(.8, 7, 7)),
        woodd=lambda: mat('woodd', ['#2e1c14', '#4c3020', '#6a462c', '#38241a'], .7, 2, .5, 9, .4, stretch=(1, 1, 7)),
        tile=lambda: mat('tile', ['#7a3220', '#b8542e', '#d87844', '#92402a'], .7, 2, .4, 14, .55),
        tileb=lambda: mat('tileb', ['#2a3450', '#465478', '#6a7a9a', '#364262'], .6, 2, .4, 14, .5),
        sand=lambda: mat('sand', ['#a87844', '#d0a064', '#ecc488', '#b8874e'], .92, 1.4, .5, 10, .35),
        sandf=lambda: mat('sandf', ['#c08e54', '#e0b06c', '#f0cc90'], .95, .8, .5, 22, 0),
        dirt=lambda: mat('dirt', ['#4a3426', '#6e5038', '#8a6a4a'], .95, 1.6, .9, 12, .3),
        rock=lambda: mat('rock', ['#3e4450', '#5e6672', '#868c94', '#4a505c'], .85, 1.2, .9, 6, .2, moss='#5a7a3c'),
        leaf=lambda: mat('leaf', ['#1e4228', '#3a6e38', '#6a9a48', '#2a5430'], .6, 3, .1, 9, .6),
        leafd=lambda: mat('leafd', ['#163428', '#265848', '#3c7a5c'], .6, 3, .1, 9, .6),
        shutter=lambda: mat('shutter', ['#24503e', '#3a7058', '#54907a'], .65, 2.4, .3, 12, .2, wear='#5a4a34'),
        shutterb=lambda: mat('shutterb', ['#2c4470', '#446494', '#6486b4'], .65, 2.4, .3, 12, .2, wear='#5a4a34'),
        white=lambda: mat('white', ['#c0b8aa', '#ece4d4', '#fbf6ea'], .6, 2, .15, 12, .1),
        red=lambda: mat('red', ['#8a2420', '#c23a30', '#dc5a44'], .55, 2, .2, 12, .2, wear='#6a4a3a'),
        blue=lambda: mat('blue', ['#1e4a7c', '#2f6fae', '#4c90cc'], .5, 2, .2, 12, .2),
        cream=lambda: mat('cream', ['#c8b48c', '#ead8b0', '#f8ecd0'], .75, 2, .2, 14, .2),
        clay=lambda: mat('clay', ['#8a4426', '#b8643a', '#d88452'], .75, 2.4, .25, 14, .15),
        gold=lambda: mat('gold', ['#a06a18', '#dc9c2c', '#ffd060'], .3, 2, .2, 12, .1, metal=.85),
        bone=lambda: mat('bone', ['#9a8c70', '#d2c4a2', '#ece0c0'], .7, 3, .3, 14, .3),
        glass=lambda: mat('glass', ['#0e1a30', '#1c3050', '#2c4a70'], .12, .8, .02, 6, .4, spec=.9),
        lit=lambda: glow('lit', '#ffb24a', 2.6), litw=lambda: glow('litw', '#ffe2a0', 7), flame=lambda: glow('flame', '#ff9a30', 9), litc=lambda: glow('litc', '#bfe8ff', 6),
        bark=lambda: mat('bark', ['#2e2420', '#4e3e34', '#6c5848'], .9, 2, .9, 9, .1, stretch=(1, 1, .3)),
        orange=lambda: mat('orange', ['#c84a14', '#f07024', '#ff9040'], .6, 2, .1, 12, .1),
        cactus=lambda: mat('cactus', ['#2c5a34', '#4a8448', '#74a860'], .7, 2, .3, 12, .1),
        bottle=lambda: mat('bottle', ['#16301e', '#2c5636', '#44784a'], .15, 2, .02, 9, .7, spec=.9),
        cloth=lambda: mat('cloth', ['#8a2c30', '#c24a3e', '#e0705a'], .9, 1, .15, 30, .1),
    )
    MM[k] = D[k](); return MM[k]

P = {}
def piece(x0, x1, z0, z1, emit=False, **o):
    def d(f): P[f.__name__] = (f, x0, x1, z0, z1, emit, o); return f
    return d
def per(o, W, H=0):
    """Repite un objeto alrededor para que la textura salga periódica."""
    for dx in (-W, 0, W):
        for dz in ((-H, 0, H) if H else (0,)):
            if dx or dz: copy(o, dx, 0, dz)
def course(W, H, m, bw, bh, gap=.03, depth=.14, jit=.012, miss=0, vary=0, y=0, b=.018):
    M = Mesh(); rows = round(H/bh); bh = H/rows
    for r in range(rows):
        n = round(W/bw); cuts = [i*W/n+(R(-vary, vary) if vary else 0) for i in range(n)]; off = (W/n/2 if r % 2 else 0)
        for i in range(n):
            if random.random() < miss: continue
            a = cuts[i]; e = cuts[i+1] if i < n-1 else cuts[0]+W
            M.box(((a+e)/2+off, y+R(-.02, .02)-depth/2, (r+.5)*bh), (e-a-gap, depth, bh-gap), (R(-.02, .02), R(-.01, .01), R(-.03, .03)), b, jit)
    o = M.obj(m); per(o, W, H); return o
def slab(W, H, m, y=.1): q = Mesh(); q.box((W/2, y, H/2), (W*4, .1, H*4)); return q.obj(m)

# ------------------------------ muros (6x6 casillas, periódicos)
@piece(0, 6, 0, 6, tilt=0, wall=1)
def w_brick(): course(6, 6, M_('brick'), .5, .214); slab(6, 6, M_('mortar'), .03)
@piece(0, 6, 0, 6, tilt=0, wall=1)
def w_sewer(): course(6, 6, M_('brickg'), .5, .214, miss=.02); slab(6, 6, M_('mortar'), .03)
@piece(0, 7, 0, 7, tilt=0, wall=1, seam=1)
def w_plaster():
    course(6, 6, M_('brick'), .5, .214, depth=.1); slab(6, 6, M_('mortar'), .03)
    b = N('peel'); co = b.n('TexCoord').outputs['Object']
    n = b.n('TexNoise', Vector=co, Scale=.75, Detail=7., Roughness=.6).outputs[0]
    n2 = b.n('TexNoise', Vector=co, Scale=11., Detail=6., Roughness=.6).outputs[0]
    c = b.mix(.6, b.ramp(b.n('TexNoise', Vector=co, Scale=1.1, Detail=6.).outputs[0], [(.3, '#a89c8a'), (.5, '#d6ccba'), (.7, '#f0e8da')]), b.ramp(n2, [(.3, .35), (.7, 1.)]), 'OVERLAY')
    c = b.mix(b.ramp(n, [(.585, 0.), (.625, 1.)]), c, '#80705c')
    p = b.n('BsdfPrincipled', Base_Color=c, Roughness=.9, Normal=b.n('Bump', Strength=.45, Distance=.1, Height=b.math('ADD', b.math('MULTIPLY', n2, .5), b.math('MULTIPLY', b.ramp(n, [(.57, 1.), (.63, 0.)]), 1.4))).outputs[0]).outputs[0]
    mx = b.n('MixShader', Fac=b.ramp(n, [(.625, 0.), (.63, 1.)], 'CONSTANT')); b.t.links.new(p, mx.inputs[1]); b.t.links.new(b.n('BsdfTransparent').outputs[0], mx.inputs[2])
    q = Mesh(); q.add([(-3, -.16, -3), (10, -.16, -3), (10, -.16, 10), (-3, -.16, 10)], [(0, 1, 2, 3)]); q.obj(b.out(mx.outputs[0]))
@piece(0, 6, 0, 6, tilt=0, wall=1)
def w_stone(): course(6, 6, M_('stone'), 1.2, .6, .04, .2, .03, vary=.22, b=.05); slab(6, 6, M_('dark'), .03)
@piece(0, 6, 0, 6, tilt=0, wall=1)
def w_sand(): course(6, 6, M_('sand'), 1.5, .75, .03, .2, .02, vary=.2, b=.04); slab(6, 6, M_('dirt'), .03)
@piece(0, 7, 0, 7, tilt=0, wall=1, seam=1)
def w_concrete():
    course(6, 6, M_('concrete'), 3, 3, .02, .2, 0, b=.015); slab(6, 6, M_('dark'), .03); q = Mesh()
    for i in range(3):
        for j in range(3):
            for u in (.5, 2.5):
                for v in (.5, 2.5): q.ball((i*3+u, -.2, j*3+v), (.07, .02, .07), 12, 8)
    q.obj(M_('dark'))
@piece(0, 6, 0, 6, tilt=0, wall=1)
def w_metal():
    course(6, 6, M_('metal'), 2, 1.5, .03, .1, 0, b=.03); slab(6, 6, M_('dark'), .03); q = Mesh()
    for i in range(3):
        for j in range(4):
            x0 = i*2+(1 if j % 2 else 0)
            for u in np.linspace(.12, 1.88, 7):
                for v in (.12, 1.38): q.ball((x0+u, -.1, j*1.5+v), (.045, .03, .045), 10, 6)
    per(q.obj(M_('metal'), True), 6, 6)
def rocky(m, W=6, H=6, n=110, y=0, s=(.35, .95)):
    M = Mesh()
    for i in range(n):
        c = (R(0, W), R(-.1, .2)+y, R(0, H)); r = R(*s); k = Mesh(); k.ball((0, 0, 0), (r, r*.5, r*.8), 14, 9)
        v = k.v[0]; h = np.sin(v*5.1/r*.6+R(0, 9)).sum(1, keepdims=True)*.06; v = v*(1+h); v = np.sign(v)*np.minimum(np.abs(v), r*np.array([R(.6, .9), .45, R(.5, .8)]))
        M.add(v+np.array(c), k.f)
    o = M.obj(m); per(o, W, H); return o
@piece(0, 6, 0, 6, tilt=0, wall=1)
def w_rock(): rocky(M_('rock')); slab(6, 6, M_('dark'), .15)
@piece(0, 6, 0, 6, tilt=0, wall=1)
def w_wood():
    M = Mesh()
    for i in range(12): M.box((i*.5+.25, R(-.03, .03)-.05, 3), (.47, .1, 6.2), (0, 0, R(-.03, .03)), .02)
    per(M.obj(M_('woodd')), 6); q = Mesh()
    for z in (.4, 3.4): q.box((3, -.14, z), (6.2, .1, .34), b=.03)
    per(q.obj(M_('woodd')), 6, 6)

# ------------------------------ suelos: acera + calzada vista en escorzo. z=0 es donde se pisa. 8 casillas periódicas
G0 = -2.3
def ground(f, W=8):
    P[f.__name__] = (f, 0, W, G0, .5, False, dict(period=W)); return f
def flags(W, m, y0, y1, bw, bd, z=0, h=.3, gap=.03, jit=.01, vary=.1, b=.03):
    M = Mesh(); rows = max(1, round((y1-y0)/bd)); bd = (y1-y0)/rows
    for r in range(rows):
        n = round(W/bw); cuts = [i*W/n+R(-vary, vary) for i in range(n)]; off = W/n/2 if r % 2 else 0
        for i in range(n):
            a = cuts[i]; e = cuts[i+1] if i < n-1 else cuts[0]+W
            M.box(((a+e)/2+off, y0+(r+.5)*bd, z-h/2+R(-.012, .012)), (e-a-gap, bd-gap, h), (R(-.012, .012), R(-.008, .008), 0), b, jit)
    o = M.obj(m); per(o, W); return o
def bed(m, z, W=8): q = Mesh(); q.box((W/2, -5.6, z-.1), (W*4, 12.8, .2)); return q.obj(m)
@ground
def g_street():
    flags(8, M_('slab'), -.45, .8, 1, .62); flags(8, M_('stonew'), -.66, -.46, 1.33, .2, -.02, .5, vary=0)
    flags(8, M_('cobble'), -11, -.68, .44, .85, -.2, .16, .05, .008, .05, .055); bed(M_('dark'), -.32)
@ground
def g_pavers():
    flags(8, M_('sand'), -.45, .8, .8, .42); flags(8, M_('sand'), -11, -.47, .57, .45, -.12, .3, .03, .015, .06, .05); bed(M_('dirt'), -.22)
@ground
def g_dirt():
    q = Mesh(); q.box((4, -4, -1), (40, 9.4, 2)); q.obj(M_('dirt')); M = Mesh()
    for i in range(170): r = R(.03, .16); M.ball((R(0, 8), R(-9, .6), R(-.05, .02)), (r, r, r*.6), 8, 6)
    per(M.obj(M_('stone')), 8); t = Mesh()
    for k in (-2.4, -3.4):
        for i in range(32): t.box((i*.25, k, .0), (.12, .55, .05), (0, 0, .25), .02)
    t.obj(M_('dirt'))
@ground
def g_plank():
    M = Mesh()
    for i in range(16): M.box((i*.5+.25, -4.6, -.1+R(-.02, .02)), (.47, 10.8, .2), (0, R(-.01, .01), 0), .02)
    per(M.obj(M_('woodd')), 8)
@ground
def g_stone(): flags(8, M_('stone'), -11, .8, 1.15, .85, 0, .4, .04, .03, .2, .05); bed(M_('dark'), -.12)
@ground
def g_sewer():
    flags(8, M_('stone'), -.7, .8, 1.3, .75, 0, .5, .03, .02, .15, .05); flags(8, M_('brickg'), -1, -.72, .5, .26, -.1, .5, vary=0)
    b = N('agua'); co = b.n('TexCoord').outputs['Object']; n = b.n('TexNoise', Vector=co, Scale=1.6, Detail=4.).outputs[0]
    p = b.n('BsdfPrincipled', Base_Color=b.ramp(n, [(.35, '#142a1c'), (.6, '#2e5234'), (.72, '#6c8a50')]), Roughness=.12, Normal=b.n('Bump', Strength=.3, Height=n).outputs[0])
    q = Mesh(); q.box((4, -8, -.5), (40, 14, .1)); q.obj(b.out(p.outputs[0]))
@ground
def g_metal():
    flags(8, M_('metal'), -11, .8, 2, 1.45, 0, .2, .04, 0, 0, .03); q = Mesh()
    for i in range(64):
        for j in range(40): q.box((i*.125+(.06 if j % 2 else 0), .7-j*.28, .005), (.09, .025, .02), (0, 0, .8 if (i+j) % 2 else -.8), .005)
    q.obj(M_('metal'))
@ground
def g_rubble():
    flags(8, M_('concrete'), -11, .8, 2, 1.6, 0, .4, .06, .05, .3, .03); bed(M_('dirt'), -.15); M = Mesh()
    for i in range(130): r = R(.04, .2); M.box((R(0, 8), R(-9, .5), r*.2), (r*R(1, 2), r, r), (R(0, 3), R(0, 3), R(0, 3)), .02)
    per(M.obj(M_('concrete')), 8)
@ground
def g_pier():
    M = Mesh()
    for i in range(20): M.box((i*.4+.2, -.1, -.08+R(-.02, .02)), (.37, 1.7, .16), (R(-.01, .01), R(-.015, .015), R(-.01, .01)), .025)
    per(M.obj(M_('woodw')), 8); q = Mesh(); q.box((4, -.8, -.3), (9, .18, .26), b=.03)
    for x in (1, 5):
        q.tube([(x, -.62, .1), (x, -.62, -4)], .2, 14); 
    per(q.obj(M_('woodw')), 8); r = Mesh()
    for x in (1, 5):
        for k in range(3): r.tube([(x+.23*cos(a), -.62+.23*sin(a), -.5-k*.09) for a in np.linspace(0, 2*pi, 20)], .045, 8)
    r.obj(M_('cream'))
@ground
def g_sand():
    q = Mesh(); nx, ny = 120, 60; vs = []; 
    for j in range(ny):
        for i in range(nx): x = i/(nx-1)*16-4; y = .8-j*.2; vs.append((x, y, .03*sin(x*pi/4*5+y*3)+.05*sin(x*pi/2+y*1.3)*(1 if y < -.8 else .2)-.02*sin(y*7+sin(x*pi/2))))
    q.add(vs, [(j*nx+i, (j+1)*nx+i, (j+1)*nx+i+1, j*nx+i+1) for j in range(ny-1) for i in range(nx-1)]); q.obj(M_('sandf'), True)
    M = Mesh()
    for i in range(40): r = R(.03, .1); M.ball((R(0, 8), R(-8, .4), 0), (r, r, r*.7), 8, 6)
    per(M.obj(M_('sand')), 8)
@ground
def g_tomb(): flags(8, M_('sand'), -11, .8, 1.6, 1.2, 0, .4, .03, .015, .05, .04); bed(M_('dirt'), -.1)

# ------------------------------ repisas de 6 casillas: extremo, centro repetible, extremo
def cap(z0=-1, z1=.45):
    def d(f): P[f.__name__] = (f, -.35, 6.35, z0, z1, False, dict(cap=1)); return f
    return d
@cap()
def c_cornice():
    M = Mesh()
    M.box((3, -.02, -.07), (6.5, .95, .14), b=.03); M.box((3, .06, -.2), (6.3, .75, .12), b=.05); M.box((3, .14, -.3), (6.14, .55, .09), b=.02)
    for i in range(6): M.box((i+.5, -.02, -.42), (.22, .5, .24), b=.05); M.box((i+.5, .08, -.58), (.15, .3, .12), b=.04)
    M.obj(M_('stonew'), bevel=.012)
@cap(-.8, .6)
def c_tiles():
    M = Mesh(); M.box((3, .2, -.42), (6.3, .7, .16), b=.03); M.obj(M_('stonew')); T = Mesh()
    for i in range(27):
        x = -.24+i*.24
        for j in range(4):
            y = -.55+j*.3; z = -.3+j*.13; a = [(x+.13*cos(q), y+R(-.01, .01), z+.1*sin(q)) for q in np.linspace(0, pi, 8)]; c = [(p[0], p[1]+.36, p[2]+.13) for p in a]
            in_ = [(x+.1*cos(q), y+.01, z+.07*sin(q)) for q in np.linspace(0, pi, 8)]; n = 8
            T.add(a+c+in_, [(k, k+1, n+k+1, n+k) for k in range(7)]+[(k+1, k, 2*n+k, 2*n+k+1) for k in range(7)])
        T.ball((x+.12, -.5, -.3), (.07, .1, .06), 8, 6)
    T.tube([(-.3, .55, .1), (6.3, .55, .1)], .15, 12); T.obj(M_('tile'), True)
@cap()
def c_plank():
    M = Mesh()
    for j in range(3): M.box((3, -.33+j*.33, -.07+R(-.01, .01)), (6.2+R(-.12, .12), .31, .14), (0, R(-.003, .003), 0), .025)
    M.obj(M_('woodh')); q = Mesh()
    for i in range(6): q.box((i+.5, .05, -.22), (.16, .8, .16), b=.02); q.box((i+.5, .2, -.42), (.12, .12, .4), (-.6, 0, 0), .02)
    q.obj(M_('woodd')); n = Mesh()
    for i in range(6): n.ball((i+.5, -.36, .005), (.03, .03, .015), 8, 6)
    n.obj(M_('iron'))
@cap()
def c_girder():
    M = Mesh(); M.box((3, 0, -.05), (6, .9, .1), b=.015); M.box((3, 0, -.6), (6, .9, .1), b=.015); M.box((3, .1, -.32), (6, .08, .5), b=.01)
    for i in range(7): M.box((min(max(i, .05), 5.95), -.15, -.32), (.08, .5, .5), b=.01)
    M.obj(M_('girder')); q = Mesh()
    for i in range(24):
        for z in (-.05, -.6): q.ball((i*.25+.12, -.46, z), (.035, .03, .035), 8, 6)
    q.obj(M_('girder'), True)
@cap()
def c_ledge():
    course_ = Mesh()
    for i in range(6): course_.box((i+.5, -.05, -.17+R(-.015, .015)), (.97, .95, .34), (0, R(-.01, .01), 0), .06, .03)
    for i in range(5): course_.box((i+1, .15, -.45), (R(.5, .85), .6, .26), (0, R(-.05, .05), 0), .06, .04)
    course_.obj(M_('stone'))
@cap()
def c_sand():
    M = Mesh()
    for i in range(4): M.box((i*1.5+.75, -.05, -.17), (1.47, .95, .34), (0, R(-.006, .006), 0), .05, .02)
    for i in range(5): M.box((i+1, .15, -.44), (.7, .55, .22), b=.04, jit=.02)
    M.obj(M_('sand'))
@cap()
def c_pipe():
    M = Mesh(); M.tube([(0, 0, -.34), (6, 0, -.34)], .34, 24)
    for x in (.12, 2, 4, 5.88): M.tube([(x-.11, 0, -.34), (x+.11, 0, -.34)], .4, 24)
    M.obj(M_('metal'), True, bevel=.02); q = Mesh()
    for x in (.12, 2, 4, 5.88):
        for a in range(8): q.ball((x-.13, -.4*sin(a*pi/4)*.93, -.34+.4*cos(a*pi/4)*.93), .035, 8, 6); q.ball((x+.13, -.4*sin(a*pi/4)*.9, -.34+.4*cos(a*pi/4)*.9), .035, 8, 6)
    q.obj(M_('iron'), True)
@cap(-1.2, .5)
def c_awning():
    for k in range(12):
        M = Mesh(); x = k*.5; n = 8; vs = []; fs = []
        for i in range(n+1):
            t = i/n; y = .45-t*1.15; z = .08-.42*t*t-.06*sin(t*pi)
            for u in range(5): vs.append((x+u*.125, y, z-.02*sin(u/4*pi)*-1))
        for u in range(5): vs.append((x+u*.125, -.7, -.36-.24*sin(max(.12, u/4*pi if 0 < u < 4 else .12))))
        for i in range(n+1):
            for u in range(4): a = i*5+u; fs.append((a, a+1, a+6, a+5))
        M.add(vs, fs); M.obj(M_('cloth' if k % 2 else 'cream'), True)
    q = Mesh(); q.tube([(0, .45, .08), (6, .45, .08)], .05); q.tube([(0, -.68, -.33), (6, -.68, -.33)], .035)
    for x in (.05, 5.95): q.tube([(x, -.66, -.35), (x, .45, -1.1)], .035)
    q.obj(M_('iron'), True)
@cap()
def c_rock():
    M = Mesh()
    for i in range(46):
        r = R(.18, .42); M.box((R(.1, 5.9), R(-.3, .3), -r*.75), (r*2.2, r*2, r*1.5), (0, R(-.06, .06), R(-.3, .3)), r*.35, .04)
    M.obj(M_('rock')); g = Mesh()
    for i in range(420):
        x = R(0, 6); y = R(-.5, .4); h = R(.05, .17); g.add([(x-.015, y, -.05), (x+.015, y, -.05), (x+R(-.06, .06), y-.02, h-.02)], [(0, 1, 2)])
    g.obj(M_('leaf'))

# ------------------------------ fachadas
def frame(w, h, m='stonew', t=.13, y=-.1, sill=True):
    M = Mesh(); M.box((-w/2-t/2, y, h/2), (t, .22, h), b=.02); M.box((w/2+t/2, y, h/2), (t, .22, h), b=.02); M.box((0, y-.02, h+t*.6), (w+t*2.6, .28, t*1.2), b=.03)
    if sill: M.box((0, y-.1, -.06), (w+.5, .42, .12), b=.03)
    M.obj(M_(m))
def glassp(w, h, g, cols=2, rows=3, y=.02):
    q = Mesh(); q.box((0, y+.06, h/2), (w, .04, h)); q.obj(M_(g)); M = Mesh()
    for i in range(cols+1): M.box((-w/2+w*i/cols, y, h/2), (.05, .07, h), b=.01)
    for j in range(rows+1): M.box((0, y, h*j/rows), (w, .06, .05), b=.01)
    M.obj(M_('white'))
def shutters(w, h, m, a=.25):
    M = Mesh()
    for s in (-1, 1):
        cx = s*(w/2+.34); M.box((cx-s*.25, -.2, h/2), (.05, .05, h), b=.01); M.box((cx+s*.25, -.22, h/2), (.05, .05, h), b=.01)
        for z in (0.03, h/2, h-.03): M.box((cx, -.21, z), (.54, .05, .07), b=.01)
        for i in range(int(h/.09)): M.box((cx, -.21, .05+i*.09), (.46, .02, .08), (.6, 0, 0), .005)
    M.obj(M_(m))
def flowers(w):
    q = Mesh(); q.box((0, -.3, .1), (w, .26, .2), b=.03); q.obj(M_('clay')); L = Mesh(); F = Mesh()
    for i in range(90): L.ball((R(-w/2, w/2), R(-.46, -.16), R(.18, .4)), (R(.03, .07), .03, R(.02, .06)), 6, 5)
    for i in range(22): F.ball((R(-w/2, w/2), R(-.48, -.2), R(.28, .46)), .045, 8, 6)
    L.obj(M_('leaf')); F.obj(M_('red'), True)
def curtains(w, h, m='cream'):
    M = Mesh()
    for s in (-1, 1):
        n = 9; vs = []; fs = []
        for j in range(9):
            t = j/8; ww = w*.42*(1-.55*sin(t*pi*.8))
            for i in range(n): vs.append((s*(w/2-ww*i/(n-1)), .06+.02*sin(i*2.4), h*(1-t)))
        for j in range(8):
            for i in range(n-1): fs.append((j*n+i, j*n+i+1, (j+1)*n+i+1, (j+1)*n+i))
        M.add(vs, fs)
    b = N('visillo'); t = b.n('BsdfTranslucent'); t.inputs[0].default_value = hexc('#ffd8a0'); d = b.n('BsdfDiffuse'); d.inputs[0].default_value = hexc('#c89868'); x = b.n('MixShader', Fac=.6); b.t.links.new(d.outputs[0], x.inputs[1]); b.t.links.new(t.outputs[0], x.inputs[2])
    M.obj(b.out(x.outputs[0]), True)
WN = dict(tilt=radians(8))
@piece(-1.1, 1.1, -.4, 1.9, True, **WN)
def v_lit(): frame(.78, 1.45); glassp(.78, 1.45, 'glass', y=-.02); clearglass(); shutters(.78, 1.45, 'shutter')
def clearglass():
    # ventana encendida: quita el cristal oscuro y pone luz detrás de los visillos
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o.data.materials and o.data.materials[0] == MM.get('glass'): bpy.data.objects.remove(o)
    q = Mesh(); q.box((0, .3, .72), (.9, .02, 1.6)); q.obj(M_('lit')); curtains(.78, 1.45)
@piece(-1.1, 1.1, -.4, 1.9, True, **WN)
def v_litf(): frame(.78, 1.45); glassp(.78, 1.45, 'glass', y=-.02); clearglass(); shutters(.78, 1.45, 'shutterb'); flowers(.95)
@piece(-1.1, 1.1, -.4, 1.9, **WN)
def v_dark(): frame(.78, 1.45); glassp(.78, 1.45, 'glass', y=-.02); shutters(.78, 1.45, 'shutter')
@piece(-1.1, 1.1, -.4, 1.9, **WN)
def v_shut():
    frame(.78, 1.45); M = Mesh()
    for s in (-1, 1):
        for x in (.03, .36): M.box((s*x, -.06, .72), (.05, .06, 1.45), b=.01)
        for i in range(16): M.box((s*.2, -.05, .06+i*.09), (.3, .02, .08), (.6, 0, 0), .005)
    M.obj(M_('shutterb'))
@piece(-1.1, 1.1, -.4, 1.9, **WN)
def v_open(): # hueco abierto donde se asoma la vecina
    frame(.88, 1.35); shutters(.88, 1.35, 'shutter'); q = Mesh(); q.box((0, .3, .68), (.95, .02, 1.4)); q.obj(M_('dark'))
def archpts(w, h, n=14, pt=.0):
    a = [(w/2*cos(t), h-w/2+w/2*sin(t)*(1+pt*abs(sin(t))**6)) for t in np.linspace(0, pi, n)]; return [(w/2, 0)]+a+[(-w/2, 0)]
def archframe(w, h, m, t=.14, y=-.12, d=.25, pt=.0):
    o = archpts(w+t*2, h+t, pt=pt); i = archpts(w, h, pt=pt); M = Mesh(); n = len(o); vs = [(p[0], y, p[1]) for p in o]+[(p[0], y, p[1]) for p in i]+[(p[0], y+d, p[1]) for p in o]+[(p[0], y+d, p[1]) for p in i]
    fs = []
    for k in range(n-1): fs += [(k, n+k, n+k+1, k+1), (k, k+1, 2*n+k+1, 2*n+k), (n+k+1, n+k, 3*n+k, 3*n+k+1)]
    M.add(vs, fs); M.obj(M_(m))
def lattice(w, h, m='woodd', s=.13):
    M = Mesh()
    for i in range(-20, 21):
        for sg in (1, -1):
            pts = [];  
            for k in range(41):
                z = h*k/40; x = i*s*1.4+sg*(z-h/2)
                ww = w/2 if z < h-w/2 else math.sqrt(max(0, (w/2)**2-(z-h+w/2)**2))
                if abs(x) <= ww: pts.append((x, -.02, z))
            if len(pts) > 1: M.tube([pts[0], pts[-1]], .02, 6)
    M.obj(M_(m))
@piece(-1, 1, -.4, 1.9, True, **WN)
def a_lit(): archframe(.72, 1.4, 'sand'); lattice(.72, 1.4); q = Mesh(); q.poly(archpts(.72, 1.4), .1, .12); q.obj(M_('lit')); s = Mesh(); s.box((0, -.2, -.06), (1.1, .4, .12), b=.03); s.obj(M_('sand'))
@piece(-1, 1, -.4, 1.9, **WN)
def a_dark(): archframe(.72, 1.4, 'sand'); lattice(.72, 1.4); q = Mesh(); q.poly(archpts(.72, 1.4), .1, .12); q.obj(M_('dark')); s = Mesh(); s.box((0, -.2, -.06), (1.1, .4, .12), b=.03); s.obj(M_('sand'))
@piece(-1.2, 1.2, -.5, 2, **WN)
def r_hole(): # ventana de ruina
    q = Mesh(); q.box((0, .3, .7), (1.2, .02, 1.7)); q.obj(M_('dark')); M = Mesh()
    for s in (-1, 1):
        for i in range(7): M.box((s*(.62+R(-.08, .08)), -.05, i*.24-.05), (R(.2, .45), .3, .23), (0, R(-.1, .1), R(-.2, .2)), .03, .03)
    for i in range(5): M.box((-.5+i*.25, -.05, 1.6+R(-.05, .1)), (.24, .3, R(.2, .4)), (0, R(-.2, .2), 0), .03, .03)
    M.obj(M_('concrete')); b = Mesh()
    for x in (-.3, .05, .3): b.tube([(x, 0, 1.5), (x+R(-.1, .1), 0, 1.15), (x+R(-.2, .2), -.05, .95)], .018, 6)
    b.obj(M_('rust'))
@piece(-1.4, 1.4, -.1, 2.75, True)
def d_wood():
    archframe(1.15, 2.1, 'stonew', .2); q = Mesh(); q.poly(archpts(1.15, 2.1), .02, .1); q.obj(M_('woodd')); M = Mesh()
    for s in (-1, 1):
        for z, h in ((.42, .6), (1.2, .65)): M.box((s*.28, -.01, z), (.4, .05, h), b=.04); M.box((s*.28, -.04, z), (.26, .04, h-.16), b=.04)
    M.obj(M_('wood')); k = Mesh(); k.ball((.06, -.08, .95), .05, 12, 8); k.obj(M_('gold'), True); s = Mesh(); s.box((0, -.3, .03), (1.8, .6, .1), b=.03); s.obj(M_('slab')); lampw(0, 2.45)
def lampw(x, z):
    a = Mesh(); a.tube([(x, .05, z+.12), (x, -.2, z+.2), (x, -.32, z+.08)], .025, 8); a.lathe([(.02, .12), (.13, .02), (.13, 0)], (x, -.32, z), 8); a.obj(M_('iron')); g = Mesh(); g.lathe([(.08, 0), (.05, -.16)], (x, -.32, z), 8); g.obj(M_('litw'))
@piece(-1.6, 1.6, -.1, 2.9, True)
def d_home(): # la puerta de casa: abierta y con luz
    archframe(1.25, 2.2, 'stonew', .22); q = Mesh(); q.poly(archpts(1.25, 2.2), .9, .95); q.obj(M_('lit')); f = Mesh(); f.box((0, .4, -.02), (1.3, 1.2, .06)); f.obj(M_('wood')); M = Mesh(); M.box((.86, -.42, 1), (.08, .7, 1.95), b=.02); M.obj(M_('shutter')); lampw(-.95, 1.75); lampw(.95, 1.75)
    s = Mesh(); s.box((0, -.35, .03), (2, .7, .1), b=.03); s.obj(M_('slab')); m = Mesh(); m.box((0, -.4, .1), (.9, .4, .05), b=.02); m.obj(M_('red'))
@piece(-1.4, 1.4, -.1, 2.9, True)
def d_arab():
    archframe(1.2, 2.2, 'sand', .22, pt=.18); q = Mesh(); q.poly(archpts(1.2, 2.2, pt=.18), .02, .1); q.obj(M_('blue')); k = Mesh()
    for i in range(-3, 4):
        for j in range(9): k.ball((i*.15, .01, .2+j*.2), .03, 8, 6)
    k.obj(M_('gold'), True); lampw(0, 2.5)
@piece(-1.8, 1.8, -.1, 3.3, True)
def salida(): # arco de meta con luz al fondo
    archframe(1.7, 2.5, 'stone', .34, -.25, .7); q = Mesh(); q.poly(archpts(1.7, 2.5), .9, .95); q.obj(M_('lit')); lampw(-1.25, 1.9); lampw(1.25, 1.9); k = Mesh(); k.box((0, -.3, 2.72), (.4, .5, .5), b=.05); k.obj(M_('stonew'))
    s = Mesh()
    for i in range(3): s.box((0, .5-i*.3, .02-i*.02), (1.7, .4, .12), b=.03)
    s.obj(M_('stone'))
@piece(-.35, .35, 0, 3, tilt=0)
def e_quoin(): # esquina de sillares
    M = Mesh()
    for i in range(8): M.box((0, -.08, i*.375+.19), (.62 if i % 2 else .42, .2, .36), b=.03, jit=.008)
    M.obj(M_('stonew'))
@piece(-.4, .4, 0, 3, tilt=0)
def e_gutter():
    M = Mesh(); M.tube([(0, -.12, -1), (0, -.12, 4)], .09, 12)
    for z in (.4, 1.9): M.tube([(0, -.12, z), (0, -.12, z+.1)], .12, 12); M.box((0, 0, z+.05), (.34, .1, .05))
    M.obj(M_('iron'), True, bevel=.01)
@piece(-1.6, 1.6, -.9, 1.2)
def e_balcony():
    M = Mesh(); M.box((0, -.4, -.08), (2.4, .9, .16), b=.04); M.box((-.8, -.2, -.3), (.2, .5, .3), b=.05); M.box((.8, -.2, -.3), (.2, .5, .3), b=.05); M.obj(M_('stonew')); q = Mesh()
    for i in range(17): x = -1.1+i*.1375; q.tube([(x, -.75, 0), (x, -.82, .35), (x, -.75, .75)], .018, 6)
    q.tube([(-1.15, -.75, .77), (1.15, -.75, .77)], .035, 8); q.tube([(-1.15, -.75, .06), (1.15, -.75, .06)], .025, 8)
    for s in (-1, 1): q.tube([(s*1.15, -.75, .77), (s*1.15, 0, .77)], .03, 8); q.tube([(s*1.15, -.75, 0), (s*1.15, -.75, .85)], .035, 8)
    q.obj(M_('iron'), True); p = Mesh(); p.lathe([(.1, 0), (.17, .28), (.19, .28), (.19, .34)], (-.7, -.5, 0)); p.lathe([(.1, 0), (.17, .28), (.19, .28), (.19, .34)], (.75, -.5, 0)); p.obj(M_('clay'), True)
    ivy([(-.7, -.6, .5, .32, 120), (.75, -.6, .45, .28, 100), (-.95, -.85, .2, .22, 60)])
def ivy(cl, m='leaf', s=(.05, .11)):
    L = Mesh()
    for cx, cy, cz, r, n in cl:
        for i in range(n):
            d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))); d.normalize(); p = Vector((cx, cy, cz))+d*r*R(.5, 1); k = R(*s); e = Euler((R(-1, .6), R(-1, 1), R(-3, 3))).to_matrix()
            L.add([tuple(p+e@Vector(q)*k) for q in ((0, 0, -1), (.6, -.12, -.1), (0, .1, 1), (-.6, -.12, -.1))], [(0, 1, 2), (0, 2, 3)])
    L.obj(M_(m))
@piece(-1.6, 1.6, -3.4, .5)
def e_ivy():
    ivy([(-1.2+i*.3, -.12, -.1-abs(sin(i*2.1))*.3, .3, 80) for i in range(9)]+[(-1+R(-.1, .1), -.12, -.3-i*.25, .2, 34) for i in range(10)]+[(.1+R(-.1, .1), -.12, -.3-i*.22, .17, 24) for i in range(6)]+[(1+R(-.1, .1), -.12, -.3-i*.25, .2, 30) for i in range(8)])
@piece(-.6, .6, -.1, 2.2)
def e_chimney():
    q = Mesh()
    for r in range(7):
        for i in range(3): q.box((-.27+i*.27+(.06 if r % 2 else -.06), -.2, r*.2+.1), (.25, .3, .18), b=.015, jit=.008)
    q.obj(M_('brick')); M = Mesh(); M.box((0, 0, 1.46), (.95, .7, .12), b=.03); M.lathe([(.13, 0), (.11, .4), (.15, .4), (.15, .46)], (-.2, 0, 1.5)); M.lathe([(.13, 0), (.11, .3), (.15, .3), (.15, .36)], (.2, 0, 1.5)); M.obj(M_('clay'))
@piece(-.7, .7, 0, 3, tilt=0)
def l_ladder():
    M = Mesh()
    for s in (-1, 1): M.tube([(s*.36+R(-.015, .015), -.3, z) for z in np.linspace(-1, 4, 11)], .06, 10)
    M.obj(M_('wood')); q = Mesh()
    for i in range(-2, 12): q.tube([(-.42, -.32, i*.375+.19), (.42, -.32, i*.375+.19)], .045, 8)
    q.obj(M_('woodh')); r = Mesh()
    for i in range(-2, 12):
        for s in (-1, 1): r.tube([(s*.36-.07, -.36, i*.375+.14), (s*.36+.07, -.36, i*.375+.24)], .02, 6); r.tube([(s*.36-.07, -.36, i*.375+.24), (s*.36+.07, -.36, i*.375+.14)], .02, 6)
    r.obj(M_('cream'))

# ------------------------------ calle
@piece(0, 4, -.05, 3.35, period=4)
def f_fence():
    M = Mesh()
    for i in range(12):
        x = i/3+.166; h = 3+R(-.06, .08); w = .3; M.poly([(x-w/2, 0), (x+w/2, 0), (x+w/2, h), (x, h+.2), (x-w/2, h)], -.06+R(-.01, .01), .02)
    per(M.obj(M_('wood'), bevel=.012), 4); q = Mesh()
    for z in (.5, 1.5, 2.55): q.box((2, .08, z), (4.4, .1, .2), b=.02)
    q.obj(M_('woodd')); n = Mesh()
    for i in range(12):
        for z in (.5, 1.5, 2.55): n.ball((i/3+.166, -.07, z), .025, 6, 5)
    n.obj(M_('iron'))
@piece(-.75, .75, -.1, 1.5)
def o_bin():
    M = Mesh(); n = 28; prof = [(.38, 0), (.4, .1), (.38, .14), (.42, .5), (.44, .5), (.44, .56), (.42, .56), (.46, .92), (.49, .92), (.49, .97)]; M.lathe(prof); M.lathe([(.5, .96), (.5, 1.0), (.34, 1.1), (.1, 1.13)]); M.tube([(-.1, 0, 1.13), (-.08, 0, 1.2), (.08, 0, 1.2), (.1, 0, 1.13)], .025, 8); M.obj(M_('metal'), True, bevel=.008)
@piece(-1.6, 1.6, -.1, 2)
def o_bench():
    M = Mesh()
    for j in range(4): M.box((0, -.3+j*.17, .97), (3, .14, .06), b=.02)
    for j in range(3): M.box((0, .36+j*.03, 1.2+j*.2), (3, .05, .15), (-.12, 0, 0), .02)
    M.obj(M_('woodh')); q = Mesh()
    for s in (-1.25, 1.25): q.tube([(s, -.3, .93), (s, -.36, .5), (s, -.3, 0)], .045, 8); q.tube([(s, .3, 0), (s, .24, .5), (s, .32, .95), (s, .46, 1.75)], .045, 8); q.tube([(s, -.32, .92), (s, .34, .92)], .045, 8); q.tube([(s, -.34, .95), (s, -.36, 1.25), (s, .38, 1.28)], .035, 8)
    q.obj(M_('iron'), True)
@piece(-3, 3, -.1, 6.4)
def o_tree():
    M = Mesh(); random.seed(5)
    def br(p, d, r, n):
        pts = [p]; rs = [r]
        for i in range(4): d = (d+Vector((R(-.25, .25), R(-.2, .2), R(-.05, .15)))).normalized(); p = p+d*(.2 if n else .5)*(1 if n < 2 else .8); pts.append(p); rs.append(r*(1-.1*(i+1)))
        M.tube(pts, rs, 10)
        if n < 4:
            for k in range(3 if n else 4): br(p, (d+Vector((R(-1, 1), R(-.7, .7), R(-.05, .6)))).normalized(), r*.62, n+1)
        else: tips.append(p)
        if n >= 3: tips.append(p)
    tips = []; br(Vector((0, 0, 0)), Vector((.05, 0, 1)), .24, 0); M.lathe([(.5, -.05), (.34, .15), (.27, .5)]); M.obj(M_('bark'), True)
    ivy([(p.x, p.y, p.z, .62, 34) for p in random.sample(tips, min(260, len(tips)))], 'leaf', (.07, .15))
@piece(0, 4, -.05, 1.8, period=4)
def o_rail():
    M = Mesh()
    for i in range(16):
        x = i*.25+.125; M.tube([(x, 0, .15), (x, 0, 1.25)], .025, 6); M.lathe([(.05, 0), (.001, .16)], (x, 0, 1.25), 6)
    for z in (.18, 1.1): M.box((2, 0, z), (4.2, .06, .05), b=.01)
    for i in range(3): M.box((i*2, 0, .7), (.1, .1, 1.4), b=.02); M.ball((i*2, 0, 1.46), .09, 12, 8)
    for i in range(8): x = i*.5+.25; M.tube([(x+.1*cos(a), 0, .97+.1*sin(a)) for a in np.linspace(0, 6.3, 12)], .015, 6)
    M.obj(M_('iron'))
@piece(-.5, .5, 0, 3, tilt=0)
def s_pole():
    M = Mesh(); M.tube([(0, -.3, -1), (0, -.3, 4)], .075, 12); M.obj(M_('metal'), True); q = Mesh()
    for z in (.2, 2.8): q.box((0, -.32, z), (.24, .24, .2), b=.03)
    q.obj(M_('rust'))
@piece(-1.2, 1.2, -.1, 4.7, True)
def l_lamp():
    M = Mesh(); M.lathe([(.34, 0), (.34, .1), (.24, .16), (.22, .5), (.28, .55), (.14, .68), (.1, .75), (.09, 1.3), (.13, 1.35), (.09, 1.42), (.065, 1.6), (.055, 3), (.1, 3.05), (.055, 3.12), (.05, 3.35), (.12, 3.42), (.18, 3.46)], seg=16)
    for s in (-1, 1): M.tube([(0, 0, 2.95), (s*.3, 0, 2.98), (s*.4, 0, 3.02)], .025, 8); M.ball((s*.42, 0, 3.02), .04)
    for a in range(6): q = a*pi/3+.5; M.tube([(.17*cos(q), .17*sin(q), 3.46), (.25*cos(q), .25*sin(q), 4.0)], .016, 6)
    M.lathe([(.29, 4.0), (.3, 4.04), (.12, 4.24), (.09, 4.3), (.04, 4.36), (.05, 4.42), (.005, 4.55)], seg=6); M.obj(M_('iron')); g = Mesh(); g.lathe([(.05, 3.5), (.11, 3.62), (.1, 3.8), (.03, 3.92)], seg=12); g.obj(M_('litw'), True)
@piece(-.8, .8, -.1, 3.4, True)
def l_torch():
    M = Mesh(); M.lathe([(.3, 0), (.26, .1), (.08, .2), (.07, 2.2), (.12, 2.25), (.24, 2.5), (.26, 2.56), (.22, 2.56)], seg=14); M.obj(M_('iron')); q = Mesh(); q.lathe([(.2, 2.5), (.12, 2.6)], seg=12); q.obj(M_('dark')); g = Mesh(); g.ball((0, 0, 2.6), (.16, .16, .1)); g.obj(M_('flame'), True)
@piece(-.8, .8, -.1, 3.8, True)
def l_lantern():
    M = Mesh(); M.lathe([(.3, 0), (.26, .12), (.09, .2), (.07, 2.3), (.2, 2.4), (.24, 2.42)], seg=8)
    for a in range(8): q = a*pi/4; M.tube([(.24*cos(q), .24*sin(q), 2.42), (.27*cos(q), .27*sin(q), 2.7), (.2*cos(q), .2*sin(q), 3.0)], .016, 6)
    M.lathe([(.25, 3.0), (.26, 3.03), (.16, 3.12), (.2, 3.2), (.17, 3.3), (.03, 3.45), (.005, 3.62)], seg=8); M.obj(M_('gold')); g = Mesh(); g.ball((0, 0, 2.7), (.14, .14, .2)); g.obj(M_('litw'), True)
@piece(-.8, .8, -.1, 3.4, True)
def l_bulb():
    M = Mesh(); M.lathe([(.28, 0), (.28, .1), (.07, .16), (.06, 2.5), (.17, 2.55), (.17, 2.66)], seg=14)
    for a in range(6): q = a*pi/3; M.tube([(.17*cos(q), .17*sin(q), 2.62), (.24*cos(q), .24*sin(q), 2.85), (.12*cos(q), .12*sin(q), 3.1), (0, 0, 3.14)], .014, 6)
    M.obj(M_('metal')); g = Mesh(); g.ball((0, 0, 2.85), (.13, .13, .18)); g.obj(M_('litc'), True)
@piece(-1.8, 1.8, -.1, 1.7)
def o_barrier():
    M = Mesh()
    for s in (-1.1, 1.1): M.box((s, -.12, .6), (.09, .06, 1.3), (.2, 0, 0), .01); M.box((s, .12, .6), (.09, .06, 1.3), (-.2, 0, 0), .01)
    M.obj(M_('woodw'))
    for z in (1.05, .65):
        for k in range(8):
            q = Mesh(); x = -1.4+k*.36; q.poly([(x, z-.14), (x+.36, z-.14), (x+.46, z+.14), (x+.1, z+.14)], -.18, -.12); q.obj(M_('red' if k % 2 else 'white'))
@piece(-.5, .5, -.05, 1)
def o_cone():
    q = Mesh(); q.box((0, 0, .03), (.6, .6, .06), b=.02); q.lathe([(.22, .06), (.04, .78)]); q.obj(M_('orange')); w = Mesh(); w.lathe([(.17, .3), (.12, .5)]); w.obj(M_('white'))
# ------------------------------ bodega, cripta, fábrica
def barrel(M, H, c, r=.42, h=1.05, ax=None):
    n = 18
    for k in range(n):
        a = 2*pi*k/n; prof = [(r*(.82+.18*sin(t*pi)), t*h) for t in np.linspace(0, 1, 9)]; vs = []
        for rr, z in prof:
            for q in (a+.02, a+2*pi/n-.02): vs.append((c[0]+rr*cos(q), c[1]+rr*sin(q), c[2]+z))
        M.add(vs, [(i*2, i*2+1, i*2+3, i*2+2) for i in range(8)])
    M.lathe([(r*.78, h-.04), (.001, h-.04)], c, 18)
    for t in (.06, .28, .72, .94): rr = r*(.82+.18*sin(t*pi))+.012; H.lathe([(rr, t*h-.035), (rr+.008, t*h+.035)], c, 28)
@piece(-.7, .7, -.1, 1.4)
def o_barrel(): M = Mesh(); H = Mesh(); barrel(M, H, (0, 0, 0), .46, 1.15); M.obj(M_('wood')); H.obj(M_('iron'), True)
@piece(-1.6, 1.6, -.1, 3.4)
def o_rack():
    M = Mesh()
    for x in (-1.4, 0, 1.4): M.box((x, .1, 1.6), (.12, .7, 3.2), b=.02)
    for z in (.1, .9, 1.7, 2.5, 3.15): M.box((0, .1, z), (2.9, .7, .1), b=.02)
    M.obj(M_('woodd')); B = Mesh()
    for z in (.1, .9, 1.7, 2.5):
        for x in (-1.12, -.7, -.28, .28, .7, 1.12):
            for k in (0, .27): 
                if random.random() < .85: B.tube([(x+R(-.02, .02), .4, z+.2+k), (x, -.15, z+.2+k), (x, -.24, z+.2+k)], [.12, .12, .05], 12); B.tube([(x, -.24, z+.2+k), (x, -.38, z+.2+k)], .045, 10)
    B.obj(M_('bottle'), True)
def skull(c, s=.2, r=0):
    M = Mesh(); M.ball((c[0], c[1], c[2]), (s, s*1.1, s*.95), 18, 12); M.box((c[0], c[1]-s*.6, c[2]-s*.75), (s*1.1, s*.7, s*.6), b=s*.2); M.obj(M_('bone'), True); d = Mesh()
    for q in (-1, 1): d.ball((c[0]+q*s*.4, c[1]-s*.98, c[2]-s*.05), (s*.27, s*.2, s*.3), 10, 8)
    d.ball((c[0], c[1]-s*1.02, c[2]-s*.4), (s*.1, s*.1, s*.16), 8, 6); d.obj(M_('dark'))
@piece(-1.2, 1.2, -.1, 1.2)
def o_bones():
    M = Mesh()
    for i in range(16): x = R(-.8, .8); a = R(-.5, .5); l = R(.25, .4); z = R(.05, .3)*(1-abs(x)); p = (x-l*cos(a), R(-.3, .3), z-l*sin(a)*.4+.05); q = (x+l*cos(a), R(-.3, .3), z+l*sin(a)*.4+.05); M.tube([p, q], .04, 8); M.ball(p, .065, 8, 6); M.ball(q, .065, 8, 6)
    M.obj(M_('bone'), True); skull((-.35, -.2, .42), .23); skull((.3, -.3, .28), .22); skull((0, 0, .72), .22)
@piece(-.9, .9, -.05, 1, )
def o_colbase(): M = Mesh(); M.box((0, 0, .12), (1.5, 1.2, .24), b=.04); M.lathe([(.68, .24), (.7, .34), (.62, .42), (.56, .5), (.6, .56), (.54, .64), (.52, 1.4)]); M.obj(M_('stone'), False)
@piece(-.9, .9, 0, 2, tilt=0, seam=0)
def o_colshaft():
    M = Mesh(); n = 48; vs = []
    for z in (-1, 0, 1, 2, 3):
        for k in range(n): a = 2*pi*k/n; r = .5-.035*abs(sin(a*8)); vs.append((r*cos(a), r*sin(a), z))
    M.add(vs, [(i*n+k, i*n+(k+1) % n, (i+1)*n+(k+1) % n, (i+1)*n+k) for i in range(4) for k in range(n)]); M.obj(M_('stone'))
@piece(-1, 1, -.9, .1, tilt=0)
def o_colcap(): M = Mesh(); M.box((0, 0, -.1), (1.7, 1.2, .2), b=.03); M.lathe([(.5, -1.2), (.52, -.7), (.6, -.64), (.54, -.58), (.72, -.24), (.74, -.2)]); M.obj(M_('stone'))
@piece(-.7, .7, 0, 2, tilt=0)
def o_pipev():
    M = Mesh(); M.tube([(0, 0, -1), (0, 0, 3)], .32, 24)
    for z in (0, 2): M.tube([(0, 0, z-.1), (0, 0, z+.1)], .42, 24)
    M.obj(M_('metal'), True, bevel=.02); q = Mesh()
    for z in (-.12, .12, 1.88, 2.12):
        for a in range(10): q.ball((.37*cos(a*pi/5+.1), .37*sin(a*pi/5+.1), z), .035, 8, 6)
    q.obj(M_('iron'), True)
@piece(-.6, .6, -.6, .6, tilt=0)
def o_valve():
    M = Mesh(); M.tube([(.4*cos(a), -.5, .4*sin(a)) for a in np.linspace(0, 2*pi, 30)], .05, 10)
    for a in range(5): M.tube([(0, -.45, 0), (.4*cos(a*2*pi/5), -.5, .4*sin(a*2*pi/5))], .035, 8)
    M.ball((0, -.5, 0), .09); M.obj(M_('red'), True)
@piece(-1.8, 1.8, -.1, 1.5)
def o_rubble():
    M = Mesh()
    for i in range(46): x = random.gauss(0, .65); r = R(.12, .42); M.box((x, R(-.5, .4), max(.05, (1-abs(x)*.75)*R(.1, .8))), (r*R(1, 1.8), r, r*.8), (R(0, 3), R(0, 3), R(0, 3)), .03, .03)
    M.obj(M_('concrete')); b = Mesh()
    for i in range(7): x = R(-.8, .8); b.tube([(x, 0, .3), (x+R(-.2, .2), -.1, .8), (x+R(-.4, .4), -.1, R(1, 1.35))], .02, 6)
    b.obj(M_('rust'))
def crate(M, Q, c, s=.85, r=0):
    h = s/2
    for a in range(4): M.box((c[0], c[1]-h+.03, c[2]+s*(a+.5)/4), (s*.94, .05, s/4-.02), b=.012, jit=.004)
    M.box((c[0], c[1], c[2]+s-.02), (s*.96, s*.96, .05), b=.01); M.box((c[0], c[1]+.05, c[2]+h), (s*.9, s*.9, s*.9))
    for z in (.07, s-.07): Q.box((c[0], c[1]-h-.02, c[2]+z), (s, .06, .14), b=.015)
    for x in (-h+.07, h-.07): Q.box((c[0]+x, c[1]-h-.03, c[2]+h), (.14, .06, s-.2), b=.015)
    Q.box((c[0], c[1]-h-.015, c[2]+h), (.12, .05, s*1.12), (0, pi/4, 0), .012)
@piece(-.6, .6, -.6, .7)
def o_crate():
    M = Mesh(); Q = Mesh(); crate(M, Q, (0, 0, -.4375), .875); M.obj(M_('woodh')); Q.obj(M_('wood')); n = Mesh()
    for a in (-.36, .36):
        for b in (-.36, .36): n.ball((a, -.5, b), .025, 8, 6)
    n.obj(M_('iron'))
@piece(-1.7, 1.7, -.1, 2.5)
def o_crates():
    M = Mesh(); Q = Mesh(); crate(M, Q, (-.75, 0, 0), 1.05); crate(M, Q, (.5, .1, 0), 1.15); crate(M, Q, (-.2, .05, 1.1), .95); M.obj(M_('woodw')); Q.obj(M_('woodh')); H = Mesh(); B = Mesh(); barrel(B, H, (1.4, -.1, 0), .3, .8); B.obj(M_('wood')); H.obj(M_('iron'))
# ------------------------------ puerto
@piece(-2.6, 2.6, -1, 3.2)
def o_boat():
    M = Mesh(); n = 15; k = 7; vs = []
    for i in range(n):
        t = i/(n-1)*2-1; w = .75*(1-abs(t)**2.6)+.02; b = -.55+.35*abs(t)**3; top = .1+.35*t*t
        for j in range(k): a = j/(k-1); q = a*pi; vs.append((t*2.3, -cos(q)*w, top-(top-b)*sin(q)**.6 if 0 < j < k-1 else top))
    M.add(vs, [(i*k+j, i*k+j+1, (i+1)*k+j+1, (i+1)*k+j) for i in range(n-1) for j in range(k-1)]); M.obj(M_('blue'), True); q = Mesh()
    for s in (0, k-1): q.tube([vs[i*k+s] for i in range(n)], .06, 8)
    for x in (-1, .1, 1.1): q.box((x, 0, .05), (.3, 1.3, .06), b=.01)
    q.tube([(-.2, 0, -.3), (-.2, 0, 3)], .05, 10); q.tube([(-.2, 0, .8), (1.7, 0, .9)], .035, 8); q.obj(M_('wood')); f = Mesh(); f.tube([(-.2, 0, 1.0), (1.6, 0, 1.05)], .12, 10); f.obj(M_('cream'))
@piece(-.8, .8, -.6, 1.9, True)
def o_buoy():
    M = Mesh(); M.lathe([(.1, -.5), (.5, -.2), (.52, .1), (.3, .3), (.22, .9)]); M.obj(M_('red'), True); q = Mesh(); q.lathe([(.53, -.06), (.535, .06)]); q.lathe([(.27, .5), (.25, .65)]); q.obj(M_('white')); r = Mesh()
    for a in range(4): r.tube([(.2*cos(a*pi/2), .2*sin(a*pi/2), .9), (.1*cos(a*pi/2), .1*sin(a*pi/2), 1.4)], .02, 6)
    r.obj(M_('iron')); g = Mesh(); g.ball((0, 0, 1.45), .1); g.obj(M_('flame'), True)
@piece(-3, 3, -.1, 13.2, True)
def o_lighthouse():
    for i in range(7):
        M = Mesh(); a = 1.75-i*.12; M.lathe([(a, i*1.4), (a-.12, (i+1)*1.4)], seg=40); M.obj(M_('red' if i % 2 else 'white'), False)
    q = Mesh(); q.lathe([(1.35, 9.8), (1.5, 9.95), (1.5, 10.1), (.9, 10.1)], seg=32)
    for a in range(16): c = a*pi/8; q.tube([(1.42*cos(c), 1.42*sin(c), 10.1), (1.42*cos(c), 1.42*sin(c), 10.7)], .03, 6)
    q.tube([(1.42*cos(a), 1.42*sin(a), 10.7) for a in np.linspace(0, 2*pi, 33)], .035, 6)
    for a in range(8): c = a*pi/4+.2; q.tube([(.8*cos(c), .8*sin(c), 10.1), (.8*cos(c), .8*sin(c), 11.7)], .045, 6)
    q.lathe([(1, 11.7), (1.02, 11.8), (.5, 12.4), (.1, 12.7), (.08, 12.9), (.01, 13.1)], seg=16); q.obj(M_('iron')); g = Mesh(); g.lathe([(.3, 10.4), (.4, 10.9), (.3, 11.4)], seg=16); g.obj(M_('litw'), True)
    for z, a in ((2.6, -.35), (5.2, .3), (7.8, -.1)): w = Mesh(); r = 1.75-z/1.4*.12; w.box((r*sin(a), -r*cos(a)+.05, z), (.4, .2, .7), (0, 0, a), .1); w.obj(M_('lit'))
    d = Mesh(); d.box((0, -1.72, .9), (.9, .2, 1.8), b=.05); d.obj(M_('woodd'))
# ------------------------------ desierto, tumba, medina
@piece(-1.6, 1.6, -.1, 3.9)
def o_cactus():
    def rib(pts, r):
        M = Mesh(); S = Mesh(); M.tube(pts, r, 40, True); v = M.v[0]
        P_ = np.asarray(pts); 
        for i in range(len(pts)):
            for k in range(40): c = P_[i]; q = v[i*40+k]; v[i*40+k] = c+(q-c)*(1-.13*abs(sin(k*pi/4)))
        M.obj(M_('cactus'), True)
        for i in range(170): j = random.randrange(len(pts)); k = random.randrange(0, 10)*4; q = v[j*40+k]; c = P_[j]; d = (q-c)/(np.linalg.norm(q-c)+1e-6); S.tube([q, q+d*.09+np.array([0, 0, R(-.04, .04)])], .006, 4)
        S.obj(M_('cream'))
    def dome(pts, r): n = len(pts); return pts, [r*(min(1, math.sqrt(max(.02, (n-1-i)/3))) if i > n-4 else 1) for i in range(n)]
    rib(*dome([(0, 0, z) for z in np.linspace(-.1, 3.7, 26)], .36)); rib(*dome([(-.3-.6*min(1, t*2), 0, 1.3+.15*t+max(0, t-.4)*2) for t in np.linspace(0, 1, 18)], .22)); rib(*dome([(.3+.55*min(1, t*2), 0, 1.75+.1*t+max(0, t-.4)*1.9) for t in np.linspace(0, 1, 18)], .2))
@piece(-3.2, 3.2, -.1, 10.5)
def o_derrick():
    M = Mesh(); H = 9.2
    def p(s, t, z): w = 2.3-1.75*z/H; return (s*w, t*w*.6, z)
    for s in (-1, 1):
        for t in (-1, 1): M.tube([p(s, t, 0), p(s, t, H)], .09, 8)
    zs = [0, 1.7, 3.2, 4.6, 5.8, 6.9, 7.8, 8.6, H]
    for a, b in zip(zs, zs[1:]):
        for t in (-1, 1): M.tube([p(-1, t, b), p(1, t, b)], .055, 6); M.tube([p(-1, t, a), p(1, t, b)], .035, 6); M.tube([p(1, t, a), p(-1, t, b)], .035, 6)
        for s in (-1, 1): M.tube([p(s, -1, b), p(s, 1, b)], .055, 6)
    M.box((0, 0, H+.1), (1.5, 1, .16), b=.02); M.tube([(0, 0, H), (0, 0, 0)], .06, 8); M.box((0, 0, H-.6), (.5, .4, .5), b=.05); M.obj(M_('woodw')); q = Mesh(); q.lathe([(.5, 0), (.5, .5), (.3, .6), (.3, 1.1)]); q.obj(M_('rust'))
@piece(-1.3, 1.3, -.1, 4)
def o_statue(): # gato dorado sentado, estilo antiguo
    s = Mesh(); s.box((0, 0, .3), (1.9, 1.3, .6), b=.05); s.box((0, 0, .68), (1.6, 1.1, .16), b=.04); s.obj(M_('sand')); M = Mesh()
    M.ball((0, .1, 1.35), (.52, .55, .62), 28, 18); M.ball((0, -.08, 2), (.4, .4, .75), 28, 18); M.ball((0, -.2, 2.95), (.4, .42, .38), 28, 18); M.ball((0, -.55, 2.85), (.17, .16, .13))
    for q in (-1, 1):
        M.tube([(q*.2, -.35, 2.1), (q*.2, -.42, 1.4), (q*.21, -.42, .8)], [.17, .13, .12], 14); M.ball((q*.21, -.55, .82), (.15, .23, .1)); M.ball((q*.38, 0, 1.15), (.26, .5, .4)); M.poly([(q*.1, 3.2), (q*.4, 3.1), (q*.36, 3.75)], -.22, -.1)
    M.tube([(.45, .2, .85), (.75, .0, .82), (.72, -.4, .82), (.45, -.6, .82)], .08, 10); M.obj(M_('gold'), True, bevel=.02); d = Mesh()
    for q in (-1, 1): d.ball((q*.16, -.56, 3.0), (.075, .05, .05))
    d.lathe([(.36, 2.5), (.44, 2.3), (.46, 2.2)], (0, -.08, 0)); d.obj(M_('blue'), True)
@piece(-.6, .6, -.05, 1.6)
def o_amphora():
    M = Mesh(); M.lathe([(.14, 0), (.16, .05), (.12, .1), (.36, .55), (.4, .8), (.3, 1.08), (.13, 1.2), (.12, 1.38), (.18, 1.45), (.17, 1.48)])
    for s in (-1, 1): M.tube([(s*.3, 0, 1.05), (s*.42, 0, 1.25), (s*.3, 0, 1.42), (s*.13, 0, 1.38)], .035, 8)
    M.obj(M_('clay'), True); q = Mesh(); q.lathe([(.375, .6), (.402, .7)]); q.lathe([(.4, .84), (.385, .9)]); q.obj(M_('dark'))
@piece(-2.8, 2.8, -.1, 6.4)
def o_palm():
    M = Mesh(); pts = [(.5*sin(t*1.3), 0, t*4.7) for t in np.linspace(0, 1, 24)]
    for i in range(23): p, q = np.array(pts[i]), np.array(pts[i+1]); M.tube([p, q+(q-p)*.25], [.17-.003*i, .215-.003*i], 12)
    M.obj(M_('bark')); L = Mesh(); top = np.array(pts[-1])
    for k in range(17):
        a = k*2.4; el = R(.1, .95); ln = R(2, 2.7); prev = None
        c = [top+np.array([cos(a)*cos(el)*ln*t, sin(a)*cos(el)*ln*t*.8, sin(el)*ln*t-1.7*t*t]) for t in np.linspace(0, 1, 22)]
        for i in range(1, 21):
            d = c[i+1 if i < 21 else i]-c[i]; d /= np.linalg.norm(d); s = np.cross(d, [0, 0, 1]); s /= np.linalg.norm(s)+1e-6; w = .5*sin(pi*min(1, i/21*1.0))**.6
            for sg in (-1, 1): L.add([c[i]-d*.03, c[i]+d*.05, c[i]+s*sg*w+d*.28+np.array([0, 0, -.16-w*.25])], [(0, 1, 2)])
        L.tube(c, [.035*(1-i/24) for i in range(22)], 5)
    L.obj(M_('leaf')); D = Mesh()
    for i in range(16): D.ball(top+np.array([R(-.25, .25), R(-.35, .1), R(-.4, -.1)]), .08, 10, 8)
    D.obj(M_('clay'), True)
@piece(-2.4, 2.4, -.1, 4.1, True)
def o_stall():
    M = Mesh()
    for x in (-2, 2): M.tube([(x, -.4, 0), (x, -.4, 3)], .06, 8); M.tube([(x, .6, 0), (x, .6, 3.7)], .06, 8)
    M.box((0, 0, 1.0), (4.2, 1.1, .1), b=.02); M.box((0, -.5, .5), (4.1, .06, .9), b=.02); M.obj(M_('wood'))
    for k in range(9): q = Mesh(); x = -2.25+k*.5; q.add([(x, .7, 3.75), (x+.5, .7, 3.75), (x+.5, -.8, 3.0), (x, -.8, 3.0), (x+.5, -.82, 2.75), (x+.25, -.82, 2.66), (x, -.82, 2.75)], [(0, 1, 2, 3), (3, 2, 4, 5, 6)]); q.obj(M_('cloth' if k % 2 else 'cream'))
    for i, m in enumerate(('red', 'orange', 'leaf', 'gold', 'clay')):
        B = Mesh(); B.lathe([(.2, 0), (.36, .2), (.38, .2)], (-1.6+i*.8, -.1, 1.05)); B.obj(M_('woodh')); F = Mesh()
        for j in range(26): F.ball((-1.6+i*.8+random.gauss(0, .13), -.1+random.gauss(0, .13), 1.27+R(0, .16)), .075, 10, 8)
        F.obj(M_(m), True)
    lampw(0, 2.6)
@piece(-.7, .7, -.95, .75)
def o_pot():
    M = Mesh(); M.lathe([(.18, -.35), (.27, .1), (.31, .1), (.31, .22), (.26, .22)]); M.obj(M_('clay'), True); ivy([(0, 0, .38, .28, 90)]); F = Mesh()
    for i in range(7): F.ball((R(-.25, .25), R(-.3, 0), R(.35, .62)), .07, 8, 6)
    F.obj(M_('red'), True)
@piece(-.4, .4, -.1, 1.1)
def o_milk():
    M = Mesh(); M.lathe([(.2, 0), (.22, .05), (.22, .5), (.1, .72), (.09, .86), (.11, .88), (.11, .93)]); M.obj(M_('white'), True); q = Mesh(); q.lathe([(.105, .9), (.12, .95), (.1, 1.0)]); q.obj(M_('blue'), True); w = Mesh(); w.lathe([(.223, .18), (.223, .4)]); w.obj(M_('blue'), True)
# hojas y ropa sueltas
@piece(-1, 1, -1.6, .2)
def k_shirt(): cloth_([(-.35, 0), (.35, 0), (.8, -.35), (.62, -.6), (.42, -.42), (.42, -1.3), (-.42, -1.3), (-.42, -.42), (-.62, -.6), (-.8, -.35)], 'white')
@piece(-1, 1, -1.6, .2)
def k_pants(): cloth_([(-.4, 0), (.4, 0), (.5, -1.4), (.12, -1.4), (0, -.5), (-.12, -1.4), (-.5, -1.4)], 'blue')
@piece(-1, 1, -1.6, .2)
def k_towel(): cloth_([(-.5, 0), (.5, 0), (.48, -1.2), (-.48, -1.15)], 'cloth')
def cloth_(p, m):
    M = Mesh(); M.poly(p, -.03, .03); M.obj(M_(m), bevel=.025); q = Mesh()
    for x in (-.28, .28): q.box((x, -.05, .03), (.06, .08, .2), b=.01)
    q.obj(M_('wood'))

def lights_off():
    st = []
    for o in bpy.data.objects:
        if o.type == 'LIGHT': st.append((o, o.data.energy)); o.data.energy = 0
    b = bpy.context.scene.world.node_tree.nodes['Background'].inputs[1]; w = b.default_value; b.default_value = 0
    def back():
        for o, e in st: o.data.energy = e
        b.default_value = w
    return back
def hide_emit(on):
    for k in ('lit', 'litw', 'flame', 'litc'):
        if k in MM:
            for n in MM[k].node_tree.nodes:
                if n.type == 'EMISSION': n.inputs[1].default_value = {'lit': 2.6, 'litw': 7, 'flame': 9, 'litc': 6}[k]*(1 if on else .0001)

if __name__ == '__main__':
    s = reset(int(os.environ.get('SPP', '28'))); rig(); want = sys.argv[2:] or list(P); meta = {}
    os.makedirs(OUT, exist_ok=True)
    for name in want:
        f, x0, x1, z0, z1, emit, o = P[name]
        if len(sys.argv) < 3 and os.path.exists(f'{OUT}/{name}.png'): continue
        clearobjs(); random.seed(zlib.crc32(name.encode())); t = time.time(); f()
        tl = o.get('tilt', TILT)
        if emit: hide_emit(False)
        im = shot(x0, x1, z0, z1, tilt=tl)
        if o.get('seam'): im = seam(seam(im, PPT), PPT, 0)
        save(im, f'{OUT}/{name}.png')
        if emit:
            hide_emit(True); b = lights_off(); e = shot(x0, x1, z0, z1, tilt=tl); b(); save(e, f'{OUT}/{name}_e.png')
        print('PIEZA', name, im.shape, round(time.time()-t, 1), flush=True)
