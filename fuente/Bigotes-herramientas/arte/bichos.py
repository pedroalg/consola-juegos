"""Personajes en 3D con esqueleto calculado, renderizados fotograma a fotograma. python3 bichos.py salida/ gato [anim...]"""
from kit3d import *
import sys, json
from math import sin, cos, pi, atan2, sqrt, radians
R = random.uniform
def lerp(a, b, t): return a+(b-a)*t
def smooth(t): t = max(0, min(1, t)); return t*t*(3-2*t)

# ------------------------------------------------------------------ piel y pelo
def furmat():
    b = N('pelo'); c = b.n('VertexColor', dict(layer_name='c')).outputs[0]
    p = b.n('BsdfPrincipled', Base_Color=c, Roughness=.62); p.inputs['Sheen Weight'].default_value = .35; p.inputs['Specular IOR Level'].default_value = .25
    p.inputs['Subsurface Weight'].default_value = 0
    return b.out(p.outputs[0])
def plain(name, col, rough=.5, spec=.5, bump=0, coat=0, scale=40):
    b = N(name); p = b.n('BsdfPrincipled', Roughness=rough); p.inputs['Base Color'].default_value = hexc(col); p.inputs['Specular IOR Level'].default_value = spec; p.inputs['Coat Weight'].default_value = coat
    if bump:
        co = b.n('TexCoord').outputs['Object']; n = b.n('TexNoise', Vector=co, Scale=scale, Detail=4.).outputs[0]
        b.t.links.new(b.n('Bump', Strength=bump, Distance=.02, Height=n).outputs[0], p.inputs['Normal'])
        c = b.mix(b.ramp(b.n('TexNoise', Vector=co, Scale=4., Detail=4.).outputs[0], [(.35, 0.), (.7, 1.)]), tuple(x*.55 for x in hexc(col)[:3])+(1,), tuple(min(1, x*1.25) for x in hexc(col)[:3])+(1,)); b.t.links.new(c, p.inputs['Base Color'])
    return b.out(p.outputs[0])
def tris(v, f):
    out = []
    for q in f:
        for i in range(1, len(q)-1): out.append((q[0], q[i], q[i+1]))
    return np.array(out)
def furry(M, colf, n=1500, L=.07, w=.013, comb=(0, 0, 0), up=.45, seed=0, m=None, skin=.82):
    """Convierte una malla en pieza peluda: piel + mechones triangulares peinados. colf(p)->color."""
    rng = np.random.default_rng(seed); v = np.concatenate(M.v); T = tris(v, M.f)
    a, b, c = v[T[:, 0]], v[T[:, 1]], v[T[:, 2]]; nn = np.cross(b-a, c-a); ar = np.linalg.norm(nn, axis=1); ok = ar > 1e-9; T, a, b, c, nn, ar = T[ok], a[ok], b[ok], c[ok], nn[ok], ar[ok]
    N_ = nn/ar[:, None]; k = rng.choice(len(T), n, p=ar/ar.sum()); r1, r2 = np.sqrt(rng.random(n)), rng.random(n)
    p = a[k]*(1-r1)[:, None]+b[k]*(r1*(1-r2))[:, None]+c[k]*(r1*r2)[:, None]; nr = N_[k]
    cb = np.array([comb(q) for q in p]) if callable(comb) else np.tile(np.array(comb, float), (n, 1))
    d = nr*up+cb*.7+rng.normal(0, .16, (n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]
    s = np.cross(d, rng.normal(0, 1, (n, 3))*.35+np.array([0, -1, 0])); s /= np.linalg.norm(s, axis=1)[:, None]+1e-9
    ln = L*rng.uniform(.6, 1.25, n)[:, None]; q = p-nr*.01
    bl = np.stack([q-s*w, q+s*w, q+d*ln*.6+s*w*.55, q+d*ln, q+d*ln*.6-s*w*.55], 1).reshape(-1, 3)
    vs = np.concatenate([v, bl]); base = len(v); fs = list(M.f)+[(base+i*5, base+i*5+1, base+i*5+2, base+i*5+3, base+i*5+4) for i in range(n)]
    col = np.empty((len(vs), 4)); col[:, 3] = 1
    for i, q in enumerate(v): col[i, :3] = np.array(hexc(colf(q))[:3])*skin*.7
    for i in range(n): cc = np.array(hexc(colf(p[i]))[:3])*rng.uniform(.8, 1.2); col[base+i*5:base+i*5+2, :3] = cc*.62; col[base+i*5+2:base+i*5+5, :3] = np.minimum(cc*1.12, 1)
    me = bpy.data.meshes.new('pelo'); me.from_pydata(vs.tolist(), [], fs); me.materials.append(m or FUR()); me.shade_smooth()
    at = me.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); at.data.foreach_set('color', col.ravel())
    o = bpy.data.objects.new('pelo', me); bpy.context.scene.collection.objects.link(o); return o
_f = {}
def FUR():
    if 'f' not in _f: _f['f'] = furmat()
    return _f['f']
def capsule(L, r0, r1, n=8, bulge=0): # a lo largo de +Z
    M = Mesh(); pts = []; rs = []
    for i in range(5): a = pi/2*i/4; pts.append((0, 0, -r0*cos(a))); rs.append(max(.004, r0*sin(a)))
    for i in range(1, n): t = i/n; pts.append((0, 0, L*t)); rs.append(lerp(r0, r1, t)+bulge*sin(t*pi))
    for i in range(5): a = pi/2*i/4; pts.append((0, 0, L+r1*sin(a))); rs.append(max(.004, r1*cos(a)))
    prof = [(r, p[2]) for r, p in zip(rs, pts)]; M.lathe(prof, seg=20); return M

class Rig:
    def __init__(self): self.p = {}
    def add(self, k, *objs): self.p[k] = list(objs)
    def set(self, k, m):
        for o in self.p[k]: o.matrix_world = self.root @ m
    def show(self, k, on):
        for o in self.p[k]: o.hide_render = not on
def T3(x, y, z): return Matrix.Translation((x, y, z))
def RY(a): return Matrix.Rotation(a, 4, 'Y')
def RZ(a): return Matrix.Rotation(a, 4, 'Z')
def RX(a): return Matrix.Rotation(a, 4, 'X')
def ik(a, b, l1, l2, bend):
    dx, dz = b[0]-a[0], b[1]-a[1]; d = sqrt(dx*dx+dz*dz); m = l1+l2-.004
    if d > m: b = (a[0]+dx/d*m, a[1]+dz/d*m); dx, dz, d = b[0]-a[0], b[1]-a[1], m
    d = max(d, abs(l1-l2)+.01); k = (l1*l1-l2*l2+d*d)/(2*d); h = sqrt(max(0, l1*l1-k*k))
    return (a[0]+dx/d*k-dz/d*h*bend, a[1]+dz/d*k+dx/d*h*bend), b
def bone(r, k, a, b, y0, y1=None):
    y1 = y0 if y1 is None else y1; dx, dz, dy = b[0]-a[0], b[1]-a[1], y1-y0
    L = sqrt(dx*dx+dz*dz)+1e-6
    r.set(k, T3(a[0], y0, a[1])@RY(atan2(dx, dz))@RX(-atan2(dy, L)))

# ------------------------------------------------------------------ BIGOTES
O1, O2, OD, CR = '#f0913a', '#dc7226', '#9c3f14', '#fbeed6'
TH, SH, UA, FA = .30, .30, .27, .27
def gato():
    r = Rig(); random.seed(3)
    navy = plain('cazadora', '#234a86', .62, .3, .5, scale=30); navyd = plain('punos', '#16284c', .8, .2, .6, scale=60); brown = plain('pantalon', '#7a5230', .85, .2, .5, scale=45)
    pink = plain('rosa', '#e87a86', .45, .5); ink = plain('tinta', '#140c14', .25, .8); green = plain('iris', '#7ed048', .12, .9, coat=1); red = plain('panuelo', '#cc2a30', .75, .3, .35, scale=26); shirt = plain('camiseta', '#efe4d0', .85, .2, .3); hi = glow('brillo', '#ffffff', 1.6); wh = plain('bigote', '#fffaf0', .4, .5)
    zip_ = plain('cremallera', '#d8b868', .3, .8)
    # cabeza (mira a +X)
    H = Mesh(); H.ball((0, 0, 0), (.40, .43, .36), 28, 20); H.ball((.10, .19, -.12), (.24, .2, .19), 18, 12); H.ball((.10, -.19, -.12), (.24, .2, .19), 18, 12)
    def ch(p):
        x, y, z = p
        if x > .24 and z < -.02 and abs(y) < .2: return CR
        if z < -.2 and x > -.05: return CR
        if x > .16 and abs(abs(y)-.17) < .1 and .13 < z < .2: return '#f8c890'
        t = z+.02*sin(y*30)
        if z > .13 and x > -.3 and (abs(y) < .03 or .095 < abs(y) < .15): return OD
        if abs(y) > .24 and (abs(z+.02-x*.2) < .025 or abs(z+.13-x*.2) < .025) and x < .24: return OD
        if x < -.12 and sin(z*26+1) > .55: return OD
        return O1 if z > -.05 else O2
    def comb(p): x, y, z = p; return (-.9, y*1.6, -.25+z*.4)
    head = [furry(H, ch, 5200, .085, .012, comb, .42, 1)]
    ck = Mesh()
    for s in (-1, 1): ck.ball((.0, s*.34, -.16), (.14, .1, .12), 12, 8)
    head.append(furry(ck, lambda p: '#f6b468' if p[2] > -.2 else CR, 700, .15, .014, lambda p: (-.7, 1.2*np.sign(p[1]), -.6), .3, 2))
    mz = Mesh(); mz.ball((.36, .085, -.12), (.125, .115, .095), 16, 10); mz.ball((.36, -.085, -.12), (.125, .115, .095), 16, 10); mz.ball((.33, 0, -.2), (.1, .1, .075), 14, 8)
    head.append(furry(mz, lambda p: '#fff6e6', 1100, .035, .008, (-.6, 0, -.2), .5, 3, skin=1.2))
    no = Mesh(); no.ball((.475, 0, -.055), (.04, .062, .042), 14, 10); head.append(no.obj(pink, True))
    mo = Mesh(); mo.tube([(.47, 0, -.09), (.475, 0, -.15)], .009, 6); mo.tube([(.40, -.13, -.165), (.45, -.07, -.20), (.475, 0, -.15), (.45, .07, -.20), (.40, .13, -.165)], .010, 6); head.append(mo.obj(ink, True))
    wk = Mesh()
    for s in (-1, 1):
        for i in range(3):
            a = -.05+i*.045; wk.tube([(.40, s*.15, -.15+i*.03), (.40, s*.38, -.17+i*.075), (.33, s*.66, -.24+i*.12)], [.009, .008, .002], 6)
    head.append(wk.obj(wh, True)); r.add('head', *head)
    for s, k in ((-1, 'earR'), (1, 'earL')):
        E = Mesh(); n = 9; vs = []
        for j in range(n):
            t = j/(n-1); w = .17*(1-t)**.75+.004; d = .075*(1-t)+.004
            for q in range(14): a = 2*pi*q/14; vs.append((d*cos(a)-.05*t, w*sin(a)+s*.05*t, t*.38))
        E.add(vs, [(j*14+q, j*14+(q+1) % 14, (j+1)*14+(q+1) % 14, (j+1)*14+q) for j in range(n-1) for q in range(14)])
        eo = furry(E, lambda p: OD if p[2] > .31 else O1, 900, .06, .01, (-.4, 0, .8), .35, 4); I = Mesh(); I.add([(.074, -.10, .03), (.074, .10, .03), (.0, s*.04, .3)], [(0, 1, 2)]); F_ = Mesh()
        F_.ball((.03, 0, .04), (.05, .09, .05), 10, 6)
        r.add(k, eo, I.obj(pink), furry(F_, lambda p: CR, 160, .16, .008, (.3, -s*.2, 1), .2, 5))
    # ojos: abiertos, cerrados, enfadados
    eo = Mesh(); pu = Mesh(); hl = Mesh(); rim = Mesh(); cl = Mesh(); lid = Mesh(); wide = Mesh()
    for s in (-1, 1):
        c = (.285, s*.155, .045); rim.ball((c[0]-.004, c[1], c[2]), (.092, .103, .122), 20, 14); eo.ball((c[0]+.012, c[1], c[2]), (.09, .092, .111), 20, 14); pu.ball((c[0]+.058, c[1]+s*.004-.0, c[2]), (.052, .036, .078), 16, 12); wide.ball((c[0]+.058, c[1], c[2]), (.052, .024, .05), 16, 12); hl.ball((c[0]+.098, c[1]-.03, c[2]+.045), (.014, .02, .022), 10, 8)
        cl.tube([(c[0]+.07, c[1]-.085, c[2]+.0), (c[0]+.098, c[1], c[2]-.045), (c[0]+.06, c[1]+.085, c[2]+.0)], .014, 8)
        lid.ball((c[0]+.018, c[1], c[2]+.02), (.1, .108, .108), 20, 14)
    v = np.concatenate(lid.v) if 0 else None
    r.add('eye', rim.obj(ink, True), eo.obj(green, True), hl.obj(hi, True)); r.add('pup', pu.obj(ink, True)); r.add('pupw', wide.obj(ink, True)); r.add('shut', cl.obj(ink, True))
    # párpado de enfado: media esfera inclinada
    A = Mesh()
    for s in (-1, 1):
        c = (.285, s*.155, .045); B = Mesh(); B.ball((0, 0, 0), (.106, .108, .127), 24, 16); q = B.v[0]; keep = q[:, 2] > .028+s*q[:, 1]*.42
        idx = {i: j for j, i in enumerate(np.where(keep)[0])}; A.add(q[keep]+np.array(c)+np.array([.012, 0, 0]), [tuple(idx[i] for i in f) for f in B.f if all(i in idx for i in f)])
    r.add('angry', A.obj(plain('parpado', O2, .8, .2), True))
    mw = Mesh(); mw.ball((.425, 0, -.235), (.055, .075, .07), 14, 10); r.add('mouth', mw.obj(plain('boca', '#7a1c28', .4, .5), True))
    # tronco: 0 = cadera, crece en +Z
    J = Mesh(); J.lathe([(.05, .0), (.235, .02), (.262, .07), (.275, .16), (.285, .27), (.265, .37), (.205, .45), (.11, .49)], seg=26); J.v[0][:, 1] *= 1.02; J.v[0][:, 0] *= .92
    cz = Mesh(); cz.lathe([(.238, -.01), (.25, .015), (.25, .06), (.262, .075)], seg=26); cz.v[0][:, 0] *= .94; st = Mesh(); st.ball((.115, 0, .27), (.165, .135, .2), 18, 12); zz = Mesh()
    for s in (-1, 1): zz.tube([(.245, s*.05, .04), (.262, s*.085, .2), (.225, s*.125, .37)], .013, 6)
    pk = Mesh()
    for s in (-1, 1): pk.box((.10, s*.262, .15), (.14, .03, .025), (0, .5, s*.3), .008)
    co = Mesh()
    for i in range(20): a = 2*pi*i/20; co.ball((.175*cos(a)-.01, .2*sin(a), .37+.035*cos(a+pi)), (.075, .075, .06), 10, 8)
    r.add('torso', J.obj(navy, True), cz.obj(navyd, True), st.obj(shirt, True), zz.obj(zip_, True), pk.obj(navyd), furry(co, lambda p: '#f4e6cc', 2200, .085, .011, (0, 0, -.1), .7, 6))
    hp = Mesh(); hp.ball((0, 0, 0), (.225, .235, .19), 22, 14); r.add('hip', hp.obj(brown, True))
    sc = Mesh(); 
    sc.tube([(.235*cos(a)+.015, .25*sin(a), -.045*cos(a)-.02*sin(3*a)) for a in np.linspace(0, 2*pi, 30)], [.078+.014*sin(a*5) for a in np.linspace(0, 2*pi, 30)], 10); sc.ball((-.2, -.14, .03), (.09, .085, .08), 12, 8); r.add('scarf', sc.obj(red, True))
    for s, k in ((-1, 'R'), (1, 'L')):
        r.add('ua'+k, capsule(UA, .088, .076).obj(navy, True)); r.add('fa'+k, capsule(FA-.02, .076, .07).obj(navy, True), (lambda M: (M.lathe([(.07, FA-.06), (.081, FA-.05), (.081, FA-.005), (.07, FA)], seg=18), M.obj(navyd, True))[1])(Mesh()))
        hd = Mesh(); hd.ball((0, 0, .05), (.085, .075, .085), 16, 12)
        for q in (-1, 0, 1): hd.ball((.035*q+.0, 0, .12), (.032, .035, .04), 10, 8)
        cw = Mesh()
        for q in (-1, 0, 1): cw.tube([(.035*q, 0, .14), (.04*q+.01, 0, .2)], [.012, .001], 6)
        r.add('ha'+k, furry(hd, lambda p: CR if p[2] > .1 else O1, 520, .04, .009, (0, 0, .4), .5, 7)); r.add('cl'+k, cw.obj(wh, True))
        r.add('th'+k, capsule(TH, .135, .105).obj(brown, True)); r.add('sh'+k, capsule(SH-.09, .105, .092).obj(brown, True), (lambda M: (M.lathe([(.09, SH-.15), (.118, SH-.14), (.12, SH-.08), (.09, SH-.07)], seg=18), M.obj(plain('vuelta', '#9a6c40', .85, .2, .5), True))[1])(Mesh()), furry(capsule(SH-.03, .06, .062), lambda p: O2, 420, .045, .009, (0, 0, .5), .4, 8))
        ft = Mesh(); ft.ball((.0, 0, .0), (.085, .08, .075), 16, 10); ft.ball((.09, 0, -.015), (.12, .09, .062), 16, 10)
        for q in (-1, 0, 1): ft.ball((.185, .045*q, -.025), (.042, .035, .04), 10, 8)
        r.add('ft'+k, furry(ft, lambda p: CR if p[0] > .06 else O1, 800, .042, .009, (.3, 0, -.1), .45, 9))
    for i in range(13):
        t = i/12; rr = .078-.02*abs(t-.45); b = Mesh(); b.ball((0, 0, 0), (rr, rr, .085), 14, 10); c = CR if i > 10 else (OD if i % 3 == 2 else O1)
        r.add(f't{i}', furry(b, lambda p, c=c: c, 420, .075, .011, (0, 0, 1), .45, 20+i))
    return r

def P0(**k):
    p = dict(x=0, z=.57, lean=.06, hipx=0, head=0., hx=.04, hz=0., yaw=-24, hyaw=-12, fL=(.13, 0, 0), fR=(-.12, 0, 0), hL=(.06, -.44), hR=(-.02, -.45), wL=.17, wR=.17, ey=.27, tail=(2.35, -.32, 0), twave=0, mood='', ear=0, sq=0, claws=0, twist=0, bendA=1, roll=0, pitch=0, sp=.12)
    p.update(k); return p
def pose_gato(r, p):
    piv = T3(p['x'], 0, p['z']); r.root = RZ(radians(p['yaw']))@piv@RY(p['pitch'])@Matrix.Diagonal((1+p['sq']*.6, 1+p['sq']*.6, 1-p['sq'], 1))@piv.inverted()
    hip = (p['x']+p['hipx'], p['z']); L = p['lean']; tx, tz = sin(L), cos(L)
    r.set('hip', T3(hip[0], 0, hip[1])@RY(L*.5)); r.set('torso', T3(hip[0], 0, hip[1]+.0)@RY(L)@RZ(p['twist'])@T3(0, 0, .02))
    neck = (hip[0]+tx*.47, hip[1]+tz*.47); sh = (hip[0]+tx*.38, hip[1]+tz*.38)
    r.set('scarf', T3(neck[0]+.01, 0, neck[1]+.0)@RY(L*.9+.1)); r.neck = r.root@Vector((neck[0]-.15, -.05, neck[1]))
    hc = (neck[0]+tx*.27+p['hx'], neck[1]+tz*.27+p['hz']); HM = T3(hc[0], 0, hc[1])@RZ(radians(p['hyaw']))@RY(p['head']+L*.25)@RX(p['roll'])@Matrix.Scale(1.06, 4)
    for k in ('head', 'eye', 'pup', 'pupw', 'shut', 'angry', 'mouth'): r.set(k, HM)
    for s, k in ((-1, 'earR'), (1, 'earL')): r.set(k, HM@T3(-.03, s*.235, .24)@RX(-s*(.32+p['ear']*.7))@RY(-.08-p['ear']*.7))
    m = p['mood']; r.show('eye', 'z' not in m); r.show('pup', 'z' not in m and 'w' not in m); r.show('pupw', 'w' in m and 'z' not in m); r.show('shut', 'z' in m); r.show('angry', 'a' in m); r.show('mouth', 'o' in m)
    for s, k in ((-1, 'R'), (1, 'L')):
        ys = s*.235; tw = p['twist']*s*.25; a = (sh[0]-tw, sh[1]); h = p['h'+k]; b = (a[0]+h[0], a[1]+h[1]); el, b = ik(a, b, UA, FA, p['bendA'])
        yh = s*p['w'+k]; ye = s*p['ey']; bone(r, 'ua'+k, a, el, ys, ye); bone(r, 'fa'+k, el, b, ye, yh); dx, dz = b[0]-el[0], b[1]-el[1]; HMx = T3(b[0], yh, b[1])@RY(atan2(dx, dz)); r.set('ha'+k, HMx); r.set('cl'+k, HMx); r.show('cl'+k, p['claws'] > 0)
        f = p['f'+k]; yy = s*p['sp']; ank = (p['x']*0+f[0], f[1]+.085); h0 = (hip[0], hip[1]-.02); kn, an = ik(h0, ank, TH, SH, -1); bone(r, 'th'+k, h0, kn, s*.1, yy); bone(r, 'sh'+k, kn, an, yy, yy); r.set('ft'+k, T3(an[0], yy, an[1]-.005)@RY(f[2])@RZ(s*.12))
    a, c, y = p['tail'][0]+pi/2*0, p['tail'][1], p['tail'][2]; q = [hip[0]-.17*cos(L), .0, hip[1]-.02]
    for i in range(13):
        t = i/12; w = sin(p['twave']-t*3.2)*.16*t*(1.4)
        dx, dz = cos(a+w), sin(a+w); r.set(f't{i}', T3(*q)@RY(atan2(dx, dz))); q[0] += dx*.085; q[2] += dz*.085; q[1] += y*.05*t; a += c*(.35+t)*.62

def an_gato():
    A = {}; tp = 2*pi
    def anim(name, n, f, fps=30, loop=True): A[name] = dict(n=n, f=f, fps=fps, loop=loop)
    def idle(t):
        a = t*tp; b = sin(a); return P0(z=.565+b*.008, lean=.05+b*.012, hz=b*.008, head=.02*sin(a+.6), hL=(.05, -.44+b*.01), hR=(-.03, -.45+b*.01), twave=a, tail=(2.75, -.42, 0), mood='z' if .82 < t < .9 else '')
    anim('idle', 28, idle, 14)
    def look(t): # se aburre: mira a los lados y se estira
        a = t*tp; k = smooth(t*5)*smooth((1-t)*5); return P0(z=.56, hyaw=-12-50*sin(a)*k, head=-.05*k, lean=.03, twave=a*2, tail=(2.75, -.42, 0), ear=.15*sin(a*3)*k, mood='z' if .47 < t < .52 else '', hL=(.12*k+.05, -.40+.12*k), hR=(-.05, -.42), wL=.2)
    anim('look', 36, look, 14)
    def run(t, arms=True, amp=1.):
        a = t*tp; d = {}
        for k, o in (('L', 0), ('R', pi)):
            q = a+o; s, c = sin(q), cos(q); up = max(0, s); d['f'+k] = (.05+.44*c*amp+(-.10*up), .34*up**1.0*amp*(1.15 if c < 0 else .75), (.95*up if c < .2 else -.45*up-.25*max(0, c)))
            h = a+o+pi; ch_, sh_ = cos(h), sin(h); d['h'+k] = (.06+.32*ch_, -.24+.13*max(0, ch_)-.05*sh_) if arms else (.02+k_(k)*.04, .43)
        b = abs(cos(a)); air = -cos(2*a-.5)
        return P0(z=.545+.05*air*amp, lean=.36, head=-.16+.04*sin(2*a), hx=.07, hz=-.01+.015*sin(2*a+1), twist=.28*cos(a), twave=2*a, tail=(2.95, -.12, 0), ear=.45, ey=.29, wL=.2, wR=.2, mood='a', bendA=1 if arms else -1, **d)
    def k_(k): return 1 if k == 'L' else -1
    anim('run', 16, run, 30)
    def walk(t, arms=True):
        a = t*tp; d = {}
        for k, o in (('L', 0), ('R', pi)):
            q = a+o; s, c = sin(q), cos(q); up = max(0, s); d['f'+k] = (.02+.27*c, .15*up, (.55*up if c < 0 else -.35*up)); h = q+pi; d['h'+k] = (.04+.17*cos(h), -.41+.03*abs(cos(h))) if arms else (.02+k_(k)*.04, .43)
        return P0(z=.56+.018*cos(2*a), lean=.13, head=-.04+.02*sin(2*a), twist=.16*cos(a), twave=a, tail=(2.75, -.34, 0), bendA=1 if arms else -1, **d)
    anim('walk', 16, walk, 24)
    anim('crun', 16, lambda t: walk(t, False), 26); anim('cidle', 14, lambda t: {**idle(t), 'hL': (.06, .43), 'hR': (-.02, .43), 'bendA': -1, 'mood': '', 'lean': 0, 'head': -.08}, 14)
    anim('cair', 2, lambda t: P0(z=.62, lean=.02, fL=(.2, .16, .3), fR=(-.16, .02, .6), hL=(.06, .43), hR=(-.02, .43), bendA=-1, head=-.12, mood='w'), 10)
    def jump(t): return P0(z=.64+.02*t, lean=.16-.1*t, head=-.22, fL=(.22+.02*t, .30+.06*t, .15), fR=(-.24+.12*t, .02+.16*t, .85-.3*t), hL=(.32-.06*t, .10-.05*t), hR=(-.28, -.14+.1*t), wL=.26, wR=.32, tail=(3.6-.3*t, .1, 0), twave=t*2, ear=.3, mood='', bendA=1)
    anim('jump', 5, jump, 18, False)
    def fall(t): b = sin(t*tp); return P0(z=.64, lean=.1, head=.12, fL=(.2, .12+.02*b, -.1), fR=(-.12, .17-.02*b, .4), hL=(.34, .12+.05*b), hR=(-.30, .16-.05*b), wL=.36, wR=.4, tail=(2.05, .12, 0), twave=t*tp, ear=-.1, mood='wo', bendA=1)
    anim('fall', 8, fall, 18)
    def land(t): k = 1-smooth(t); return P0(z=.57-.2*k, lean=.1+.42*k, head=-.2*k, hx=.04+.03*k, sq=.1*k, fL=(.18, 0, 0), fR=(-.16, 0, 0), hL=(.18*k+.05, -.4), hR=(-.1*k, -.42), wL=.2+.1*k, tail=(2.75-.5*k, -.3, 0), mood='z' if k > .6 else '')
    anim('land', 6, land, 30, False)
    anim('turn', 3, lambda t: P0(z=.545, yaw=[-52, -88, -120][round(t*3) % 3], hyaw=[-5, -8, -30][round(t*3) % 3], lean=.02, fL=(.12, 0, 0), fR=(-.12, 0, 0), sp=.17, hL=(.1, -.36), hR=(-.1, -.36), wL=.3, wR=.3), 30, False)
    def climb(t):
        a = t*tp; d = {}
        for k, o in (('L', 0), ('R', pi)): c = sin(a+o); d['h'+k] = (.20, .22+.17*c); d['f'+k] = (.13, .16-.13*c, -.5)
        return P0(yaw=82, hyaw=8*sin(a), z=.66, lean=.1, head=-.1, wL=.46, wR=.46, ey=.50, sp=.17, bendA=1, roll=.06*sin(a), twave=a, tail=(3.9, .3, .5*sin(a)), **d)
    anim('climb', 16, climb, 24)
    def crouch(t): a = t*tp; b = sin(a); return P0(z=.29+.006*b, x=-.08, lean=.95, head=-.72, hx=.05, hz=-.07, fL=(.12, 0, 0), fR=(-.22, 0, 0), hL=(.10, -.33), hR=(-.02, -.33), wL=.2, wR=.2, tail=(3.0, -.22, 0), twave=a, ear=.55, mood='a', sp=.17)
    anim('crouch', 16, crouch, 14)
    def crawl(t):
        a = t*tp; d = {}
        for k, o in (('L', 0), ('R', pi)):
            c, s = cos(a+o), max(0, sin(a+o)); d['f'+k] = (-.12+.17*c, .09*s, .5*s); c, s = cos(a+o+pi), max(0, sin(a+o+pi)); d['h'+k] = (.06+.15*c, -.34+.1*s)
        return P0(x=-.12, z=.31+.012*cos(2*a), lean=1.12, head=-.9+.04*sin(2*a), hx=.06, hz=-.02, twave=a, tail=(3.05, -.2, 0), ear=.5, mood='a', sp=.15, wL=.17, wR=.17, **d)
    anim('crawl', 16, crawl, 26)
    def slide(t): return P0(x=-.1, z=.24, lean=-.55, head=.35, hx=.02, fL=(.52, .02, -.5), fR=(.34, .12, -.6), hL=(.1, -.2), hR=(-.24, -.2), wR=.3, wL=.3, tail=(2.7, .1, 0), twave=t*tp, ear=.6, mood='a')
    anim('slide', 4, slide, 16)
    def hang(t): a = t*tp; return P0(x=-.12, z=.58, lean=.02+.02*sin(a), head=-.42, hyaw=-4, hL=(.24, .42), hR=(.24, .42), wL=.12, wR=.2, ey=.24, fL=(.06+.04*sin(a), .12, .5), fR=(-.08-.04*sin(a), .06, .6), tail=(4.2, .16, 0), twave=a, claws=1, mood='', bendA=1)
    anim('hang', 12, hang, 14)
    def mantle(t):
        u = smooth(t*1.7); v = smooth((t-.45)*1.8)
        return P0(x=-.12+.12*v, z=.58-.12*sin(t*pi)+.0*v, lean=.05+.75*u*(1-v), head=-.35+.1*v, hL=(lerp(.24, .2, u), lerp(.42, -.36, u)), hR=(lerp(.24, .16, u), lerp(.42, -.36, u)), fL=(lerp(.06, .15, u), .28*sin(t*pi)*(1-v*.5), .4*(1-v)), fR=(-.1, .05*(1-v), .6*(1-v)), tail=(3.6-.9*v, .1-.3*v, 0), mood='a')
    anim('mantle', 9, mantle, 30, False)
    def wall(t): b = sin(t*tp); return P0(x=-.1, z=.6, lean=-.02, head=-.1, hyaw=-62, hL=(.27, .3+.01*b), hR=(.27, .12-.01*b), wL=.14, wR=.2, fL=(.2, .24, -1.2), fR=(.2, .02, -1.1), tail=(1.9, .14, 0), twave=t*tp, claws=1, ear=.4, mood='a')
    anim('wall', 6, wall, 18)
    def swipe(t):
        u = smooth(t/.28); v = smooth((t-.28)/.22); w = smooth((t-.6)/.4)
        hx, hz = lerp(lerp(-.05, -.36, u), .5, v), lerp(lerp(-.4, .28, u), -.16, v); hx, hz = lerp(hx, .05, w), lerp(hz, -.42, w)
        return P0(x=.08*v*(1-w), z=.54, lean=.05-.14*u*(1-v)+.34*v*(1-w), twist=(-.6*u+1.25*v)*(1-w), head=-.12*v, hR=(hx, hz), hL=(-.12*v*(1-w)+.05, -.36), wR=.2, fL=(.13+.2*v*(1-w), 0, 0), fR=(-.2, 0, .3*v*(1-w)), tail=(2.7+.5*v*(1-w), -.25, 0), mood='a' if t < .8 else '', claws=1 if t < .8 else 0, ear=.5*(1-w))
    anim('swipe', 10, swipe, 36, False)
    def pounce(t): u = smooth(t*3); return P0(z=.52, pitch=.95*u, lean=.25, head=-1.0*u, hL=(.30, .38), hR=(.22, .42), wL=.16, wR=.16, fL=(-.04, -.03, .9), fR=(-.12, .03, 1.0), tail=(4.4, .1, 0), twave=t*4, claws=1, ear=.8, mood='a')
    anim('pounce', 6, pounce, 24, False)
    def pound(t): b = sin(t*tp); return P0(z=.5, lean=-.12, head=.3, sq=-.05, fL=(.36, .38, -.6), fR=(.30, .30, -.5), hL=(.14, .36+.03*b), hR=(-.16, .36-.03*b), wL=.36, wR=.36, tail=(1.7, .06, 0), twave=t*tp, ear=-.2, mood='z')
    anim('pound', 4, pound, 18)
    def hurt(t): return P0(z=.6, lean=-.42, head=.3, hL=(.3, .12), hR=(.12, .24), wL=.34, wR=.36, fL=(.34, .2, -.4), fR=(.12, .06, -.2), tail=(2.2, .2, 0), twave=t*5, ear=.9, mood='zo', bendA=-1)
    anim('hurt', 3, hurt, 12, False)
    def throw(t): u = smooth(t*2.2); return P0(z=.56, lean=-.16+.5*u, twist=.3*u, head=-.05, hL=(lerp(-.1, .46, u), lerp(.42, .02, u)), hR=(lerp(-.14, .42, u), lerp(.42, .04, u)), fL=(.24, 0, 0), fR=(-.24, 0, .3*u), mood='a', bendA=-1)
    anim('throw', 6, throw, 26, False)
    def pick(t): u = sin(t*pi); return P0(z=.56-.18*u, lean=.1+.7*u, head=-.4*u, hL=(lerp(.3, .06, t), lerp(-.38, .43, smooth(t))), hR=(lerp(.26, -.02, t), lerp(-.38, .43, smooth(t))), fL=(.18, 0, 0), fR=(-.18, 0, 0), bendA=1 if t < .5 else -1)
    anim('pick', 6, pick, 30, False)
    def win(t): a = t*tp; j = max(0, sin(a)); return P0(z=.56+.2*j, yaw=-50, hyaw=-14, head=-.12, fL=(.14, .2*j, .5*j), fR=(-.12, .2*j, .5*j), hL=(.16, .34+.08*sin(2*a)), hR=(-.1, .36-.08*sin(2*a)), wL=.34, wR=.34, sp=.15, twave=a, tail=(2.75, -.4, 0), mood='zo' if j > .2 else 'o', bendA=-1, sq=.07*max(0, -sin(a)))
    anim('win', 18, win, 24)
    def sit(t): # sentado, se lame la pata
        a = t*tp; l = sin(a*3)*.5+.5; return P0(x=-.05, z=.24, yaw=-46, lean=.02, head=.18+.12*l, hyaw=-6, hx=.04, fL=(.36, 0, -.1), fR=(.30, 0, -.1), sp=.2, hL=(.26, .03+.06*l), hR=(.12, -.28), wL=.07, wR=.22, tail=(3.2, -.12, 1.6), twave=a, mood='z', bendA=-1)
    anim('sit', 30, sit, 16)
    return A
BOX = {'gato': (-1.45, 1.45, -.55, 2.25)}

def render_all(nm, rigf, posef, anims, box, out, only=None, ppt=PPT, tilt=radians(5), extra=None):
    x0, x1, z0, z1 = box; r = rigf(); os.makedirs(out, exist_ok=True)
    for a, d in anims.items():
        if only and a not in only: continue
        t0 = time.time(); fr = []; nk = []
        for i in range(d['n']):
            posef(r, d['f'](i/(d['n'] if d['loop'] else max(1, d['n']-1)) if a != 'turn' else i/3)); fr.append(shot(x0, x1, z0, z1, ppt=ppt, tilt=tilt)); nk.append(tuple(getattr(r, 'neck', Vector((0, 0, 0)))))
        np.savez_compressed(f'{out}/{nm}_{a}.npz', f=np.stack(fr), neck=np.array(nk), fps=d['fps'], loop=d['loop'], box=np.array(box), ppt=ppt); print('ANIM', nm, a, d['n'], round(time.time()-t0, 1), flush=True)
def setup(spp=24): _f.clear(); reset(spp); rig(3.0, .8, 3.4)
if __name__ == '__main__':
    out, nm = sys.argv[1], sys.argv[2]; setup(int(os.environ.get('SPP', '24')))
    render_all(nm, gato, pose_gato, an_gato(), BOX['gato'], out, sys.argv[3:])
