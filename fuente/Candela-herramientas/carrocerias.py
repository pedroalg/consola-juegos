"""Coches de una sola piel continua: secciones suaves a lo largo del coche, y las ventanillas, faros, juntas y molduras se recortan
sobre esa piel (se parten los triángulos por donde pasa la línea, así que los bordes salen limpios). La sombra suave de cada vértice se calcula con
el buscador de rayos de Blender (pip install bpy). x = hacia delante, y = izquierda y derecha, z = arriba. Las guarda modelos.py."""
import numpy as np
from malla import *
P1, P2 = (1, 0, .75, 0), (0, 1, .6, 0); MET = (0, 0, 1, 0); FARO = (0, 0, 1, .5); LUZR = (0, 0, 1, .3); MATE = (0, 0, .12, 0); B = '#ffffff'; NEG = '#191b20'; CRIS = '#22384a'; CROMO = '#d3d8df'
inter = lambda x, P: np.interp(x, [p[0] for p in P][::-1], [p[1] for p in P][::-1]) if P[0][0] > P[-1][0] else np.interp(x, [p[0] for p in P], [p[1] for p in P])
def suave(x, P, r=.09):                                        # la línea quebrada P, redondeada en un tramo r
    q = np.linspace(-1, 1, 9); g = np.exp(-(q*1.7)**2); return sum(inter(x+r*a, P)*b for a, b in zip(q, g))/g.sum()

class Casco:
    def __init__(s, x0, x1, ancho, cintura, techo, wt, zb=.24, nx=26, H=None, romo=(5, 5), morro=.16):
        """x0 cola, x1 morro; ancho, cintura y techo: listas (x, valor); wt: medio ancho del techo"""
        s.x0, s.x1, s.wt, s.zb = x0, x1, wt, zb; s.cin, s.tec, s.anc = cintura, techo, ancho; s.H = H or max(p[1] for p in techo)-np.mean([p[1] for p in cintura])
        nud = [p[0] for p in cintura+techo+ancho if x0+.1 < p[0] < x1-.1]; t = np.linspace(0, np.pi, 11)
        ex = np.concatenate([x1-morro*(1-np.cos(t[:6])) if False else x1-morro*np.array([0, .02, .10, .27, .55, 1.]), x0+morro*np.array([0, .02, .10, .27, .55, 1.])])
        xs = np.unique(np.round(np.concatenate([np.linspace(x0+morro*1.3, x1-morro*1.3, nx), nud, [n+d for n in nud for d in (-.05, .05)], ex]), 3)); s.xs = xs[(xs >= x0) & (xs <= x1)]
        P = np.stack([s.seccion(x, romo, morro) for x in s.xs]); s.nv = P.shape[1]
        # normales de la piel
        dx = np.gradient(P, axis=0); dv = (np.roll(P, -1, 1)-np.roll(P, 1, 1)); N = np.cross(dx, dv); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
        if (N[len(N)//2, :, 2]*(P[len(P)//2, :, 2]-.6)).sum() < 0: N = -N
        N[0], N[-1] = (-1, 0, 0), (1, 0, 0); q = np.concatenate([P, N], 2); q = np.concatenate([q, q[:, :1]], 1)
        a, b, c, d = q[:-1, :-1], q[1:, :-1], q[1:, 1:], q[:-1, 1:]; T = np.concatenate([np.stack([a, b, c], 2).reshape(-1, 3, 6), np.stack([a, c, d], 2).reshape(-1, 3, 6)])
        for R, n in ((q[0], (-1, 0, 0)), (q[-1], (1, 0, 0))): c = R[:-1].mean(0); T = np.concatenate([T, np.stack([np.broadcast_to(c, R[:-1].shape), R[:-1], R[1:]], 1)])
        s.T = T; s.C = []; s.quita = []
    def seccion(s, x, romo, morro):
        w, ci, te = suave(x, s.anc), suave(x, s.cin), suave(x, s.tec, .07); h = max(0, te-ci); f = min(1, h/s.H); w0 = w*.90; wg = w0-(w0-s.wt)*f; zb = s.zb
        C = np.array([(0, zb), (w*.78, zb), (w*.955, zb+.09), (w, zb+(ci-zb)*.50), (w*.985, ci-.09), (w*.945, ci-.015), (w0-.01*f, ci+.02*f+.004), (wg+.035*f-.10*(1-f), te-.09*f-.002), (wg-.06-.12*(1-f), te-.012*f+.004), (wg*.5, te+.018), (0, te+.026)])
        n = [1, 1, 2, 2, 1, 1, 3, 2, 1, 2]; pts = [C[0]]; E = np.concatenate([[C[1]*[-1, 1]], C, [C[-2]*[-1, 1]]])
        for i in range(len(C)-1):
            p0, p1, p2, p3 = E[i], E[i+1], E[i+2], E[i+3]; l = max(1e-6, np.linalg.norm(p2-p1)); m1 = (p2-p0)/max(1e-6, np.linalg.norm(p2-p1)+np.linalg.norm(p1-p0))*l; m2 = (p3-p1)/max(1e-6, np.linalg.norm(p3-p2)+l)*l
            for k in range(1, n[i]+1): t = k/n[i]; pts.append((2*t**3-3*t*t+1)*p1+(t**3-2*t*t+t)*m1+(3*t*t-2*t**3)*p2+(t**3-t*t)*m2)
        M = np.array(pts); d = min(abs(x-s.x0), abs(x-s.x1))/morro; e = romo[0]; k = 1. if d >= 1 else (1-(1-max(d, 0))**2.6)**(1/2.6); k = .72+.28*k
        zc = zb+(ci-zb)*.45; M = np.stack([M[:, 0]*(.80+.20*(k-.72)/.28), zc+(M[:, 1]-zc)*k], 1)
        L = np.concatenate([M, (M*[-1, 1])[-2:0:-1]]); return np.concatenate([np.full((len(L), 1), x), L], 1)
    # campos: f(p, n) > 0 dentro
    def parte(s, f):
        """parte los triángulos por donde f vale cero"""
        T = s.T; v = f(T[..., :3], T[..., 3:]); v = np.where(np.abs(v) < 1e-5, 1e-5, v); g = v > 0; c = g.sum(1); out = [T[(c == 0) | (c == 3)]]
        for solo in (1, 2):
            m = c == solo; t, q, gg = T[m], v[m], g[m]
            if not len(t): continue
            i = np.argmax(gg if solo == 1 else ~gg, axis=1); r = np.arange(len(t)); A, b, C = (t[r, (i+k) % 3] for k in range(3)); a0, b0, c0 = (q[r, (i+k) % 3] for k in range(3))
            u, w = (a0/(a0-b0))[:, None], (a0/(a0-c0))[:, None]; AB, AC = A+(b-A)*u, A+(C-A)*w; out += [np.stack([A, AB, AC], 1), np.stack([AB, b, C], 1), np.stack([AB, C, AC], 1)]
        s.T = np.concatenate(out)
    def pinta(s, f, color, mat, *campos, antes=(), menos=()):
        """campos: cada uno se corta; la zona es donde todos (y f) son positivos"""
        for k in [*campos, *antes]:                            # solo se parten los triángulos que pueden tocar la zona
            v = np.logical_and.reduce([q(s.T[..., :3], s.T[..., 3:]).max(1) > 0 for q in campos])
            if f: v &= f(s.T[..., :3], s.T[..., 3:]).any(1)
            T = s.T; s.T = T[v]; s.parte(k); s.T = np.concatenate([T[~v], s.T])
        s.C.append((lambda p, n, f=f, campos=campos: np.logical_and.reduce([k(p, n) > 0 for k in campos]+[~k(p) for k in menos]+([f(p, n)] if f else [])), color, mat)); return s
    def buf(s):
        T = s.T; c = T.mean(1); p, n = c[None, :, :3], c[None, :, 3:]; col = np.ones((len(T), 3)); mat = np.tile(P1, (len(T), 1)).astype(float); fuera = np.zeros(len(T), bool)
        for f, co, ma in s.C:
            z = f(p, n)[0]
            if co is None: fuera |= z
            else: col[z] = hexc(co); mat[z] = ma
        T, col, mat = T[~fuera], col[~fuera], mat[~fuera]; ar = np.linalg.norm(np.cross(T[:, 1, :3]-T[:, 0, :3], T[:, 2, :3]-T[:, 0, :3]), axis=1) > 1e-7; T, col, mat = T[ar], col[ar], mat[ar]
        o = np.zeros(len(T)*3, V); q = T.reshape(-1, 6); N = q[:, 3:]/np.maximum(np.linalg.norm(q[:, 3:], axis=1, keepdims=True), 1e-9); o['p'] = q[:, :3]; o['n'][:, :3] = np.round((N*.5+.5)*255); o['n'][:, 3] = 255
        o['c'][:, :3] = np.round(np.repeat(col, 3, 0)*255); o['c'][:, 3] = 255; o['m'] = np.round(np.repeat(mat, 3, 0)*255); o['uv'] = -1; return o
    # piezas habituales
    def lunas(s, xa, xb, montantes=(), marco=.055, sin=lambda x: False):
        """parabrisas, luneta y ventanillas; xa y xb: dónde empieza y acaba el techo plano; montantes: x de los postes"""
        ci = lambda p: suave(p[..., 0], s.cin); te = lambda p: suave(p[..., 0], s.tec, .07); al = lambda p: te(p)-ci(p); lad = lambda p: s.wt+(suave(p[..., 0], s.anc)*.90-s.wt)*(1-np.clip(al(p)/s.H, 0, 1))
        s.cinta, s.lad = ci, lad
        for g, co, ma in ((0, NEG, MATE), (.016, CRIS, MET)):
            for x, sg in ((xb, 1), (xa, -1)):                  # delante y detrás
                if x is None: continue
                s.pinta(None, co, ma, lambda p, n, x=x, sg=sg, g=g: sg*(p[..., 0]-x)-.035-g, lambda p, n, g=g: p[..., 2]-ci(p)-.045-g, lambda p, n, g=g: lad(p)-marco-.02-g-np.abs(p[..., 1]), lambda p, n: p[..., 2]-te(p)+.09, lambda p, n, g=g: al(p)-.075-g)
            s.pinta(None, co, ma, lambda p, n, g=g: p[..., 2]-ci(p)-.05-g, lambda p, n, g=g: te(p)-marco-.035-g-p[..., 2], lambda p, n: np.abs(p[..., 1])-lad(p),
                    antes=[(lambda p, n, x=x, g=g, q=q: p[..., 0]-x+q*(.035+g)) for x in montantes for q in (-1, 1)], menos=[(lambda p, x=x, g=g: np.abs(p[..., 0]-x) < .035+g) for x in montantes])
        return s
    def junta(s, x, z0, z1, a=.008): return s.pinta(None, '#5a5d64', P1, lambda p, n: p[..., 0]-x+a, lambda p, n: x+a-p[..., 0], lambda p, n: p[..., 2]-z0, lambda p, n: z1-p[..., 2], lambda p, n: np.abs(p[..., 1])-.5)
    def raya(s, x0, x1, z, a=.007): return s.pinta(None, '#5a5d64', P1, lambda p, n: p[..., 2]-z+a, lambda p, n: z+a-p[..., 2], lambda p, n: p[..., 0]-x0, lambda p, n: x1-p[..., 0], lambda p, n: np.abs(p[..., 1])-.5)
    def tapa(s, x, y, a=.009): return s.pinta(lambda p, n: n[..., 2] > .6, '#5a5d64', P1, lambda p, n: p[..., 0]-x+a, lambda p, n: x+a-p[..., 0], lambda p, n: y-np.abs(p[..., 1]))
    def frente(s, sg, y0, y1, z0, z1, color, mat, prof=.42):  # rectángulo de esquinas redondas en el morro (sg 1) o la cola (-1)
        cy, cz, hy, hz = (y0+y1)/2, (z0+z1)/2, (y1-y0)/2, (z1-z0)/2; r = min(hy, hz)*.7; x = s.x1 if sg > 0 else s.x0
        def f(p, n): a = np.maximum(np.abs(np.abs(p[..., 1])-cy)-hy+r, 0); b = np.maximum(np.abs(p[..., 2]-cz)-hz+r, 0); return r-np.hypot(a, b)-np.maximum(0, 0)
        return s.pinta(lambda p, n: (sg*(p[..., 0]-x) > -prof), color, mat, f, antes=[lambda p, n, q=q: np.abs(p[..., 1])-q for q in (y0, y1) if q > 0]+[lambda p, n, q=q: p[..., 2]-q for q in (z0, z1)])
    def ruedas(s, xs, r, R): 
        for x in xs: s.pinta(lambda p, n: (np.abs(p[..., 1]) > .45) & (n[..., 2] < .75), '#2a2c31', MATE, lambda p, n, x=x: R+.035-np.hypot(p[..., 0]-x, p[..., 2]-r)); s.pinta(lambda p, n: (np.abs(p[..., 1]) > .40) & (n[..., 2] < .75), None, None, lambda p, n, x=x: R-np.hypot(p[..., 0]-x, p[..., 2]-r))
        return s

def rueda(r=.33, w=.22, radios=5):
    o = Malla(); n = 14; t = np.linspace(0, 2*np.pi, n, endpoint=False); A = lambda y, q: np.stack([q*np.cos(t), np.full(n, y), q*np.sin(t)], 1)
    P = np.stack([A(y, q) for y, q in ((-w*.42, r*.66), (-w*.5, r*.82), (-w*.40, r*.985), (w*.40, r*.985), (w*.5, r*.82), (w*.42, r*.66))]); P = np.concatenate([P, P[:, :1]], 1); o.tri(rejilla(P), '#232327', (0, 0, .12, 0))
    for s in (-1, 1):
        o.tri(abanico(A(s*w*.30, r*.68)), '#15161a', MATE); Q = np.stack([A(s*w*.42, r*.68), A(s*w*.47, r*.64), A(s*w*.40, r*.58)]); o.tri(rejilla(np.concatenate([Q, Q[:, :1]], 1)), '#c9ced6', MET); o.tri(tubo((0, s*w*.30, 0), (0, s*w*.46, 0), r*.17, 8), '#c9ced6', MET)
        for k in range(radios):
            a = k*2*np.pi/radios; c, q = np.cos(a), np.sin(a); b = caja(r*.36, 0, 0, r*.56, w*.10, r*.17); o.tri(np.stack([b[..., 0]*c-b[..., 2]*q, b[..., 1]+s*w*.39, b[..., 0]*q+b[..., 2]*c], -1), '#c9ced6', MET)
    return o
def monta(m, w, xd, xt, r, y, R, zb=.36):                              # ruedas y huecos
    ru = rueda(r); m.dir = []
    for x in (xd, xt):
        for s in (-1, 1): k = m.k; m.une(ru, None, (x, s*y, r)); m.dir += [(k, m.k)] if x == xd else []
        q0 = np.arcsin((zb-r)/R); t = np.linspace(q0, np.pi-q0, 14)
        for s in (-1, 1): m.tri(rejilla(np.stack([np.stack([x+R*np.cos(t), np.full(14, s*q), r+R*np.sin(t)], 1) for q in (w-.03, w-.42)])), '#0e0f12', MATE); m.tri(abanico(np.stack([x+R*np.cos(t), np.full(14, s*(w-.42)), r+R*np.sin(t)], 1)), '#0e0f12', MATE)
def retro(m, x, w, z, h=.13):
    for s in (-1, 1): m.tri(caja(x, s*(w+.05), z, .13, .20, h, .045), B, P1); m.tri(caja(x-.07, s*(w+.05), z, .015, .16, h*.7), CRIS, MET); m.tri(tubo((x+.02, s*(w-.12), z-.07), (x+.02, s*(w+.02), z-.03), .025, 5), NEG)
def tirador(m, x, y, z):
    for s in (-1, 1): m.tri(caja(x, s*y, z, .17, .03, .032, .012), CROMO, MET)
def placa(m, x0, x1, z):
    for x in (x0, x1): m.tri(caja(x, 0, z, .03, .46, .11), '#f2f2ee')
def limpias(m, x, z, w):
    for y in (-w*.45, w*.15): m.tri(tubo((x, y, z), (x-.16, y+w*.45, z+.13), .012, 4), NEG)

def utilitario(m):
    s = Casco(-1.76, 1.80, [(1.8, .74), (1.4, .82), (.8, .85), (-1.3, .85), (-1.76, .78)], [(1.8, .62), (1.55, .74), (.95, .88), (-1.76, .95)], [(1.8, .63), (1.55, .75), (.95, .90), (.22, 1.42), (-.2, 1.47), (-1.18, 1.43), (-1.62, .96), (-1.76, .95)], .60, .23, H=.55, morro=.20)
    s.ruedas((1.18, -1.15), .31, .39); s.lunas(-1.16, .24, (-.50,)); s.junta(.76, .34, .88); s.junta(-.50, .34, .92); s.raya(-.50, .76, .34); s.tapa(.98, .72)
    s.frente(1, .40, .72, .54, .72, '#fff3cf', FARO, .5); s.frente(-1, .56, .80, .62, .88, '#ff2a1c', LUZR, .22); s.frente(1, 0, .52, .32, .46, NEG, MATE); s.frente(-1, 0, .60, .25, .40, NEG, MATE)
    monta(m, .85, 1.18, -1.15, .31, .75, .39); retro(m, .66, .82, .98); tirador(m, -.36, .855, .80); placa(m, 1.80, -1.76, .50); limpias(m, .86, .99, .62); return s
def berlina(m, taxi=False, poli=False):
    s = Casco(-2.20, 2.20, [(2.2, .78), (1.8, .88), (1, .91), (-1.5, .91), (-2.2, .82)], [(2.2, .63), (1.9, .74), (1.05, .86), (-1.6, .92), (-2.2, .88)], [(2.2, .64), (1.9, .75), (1.05, .88), (.30, 1.36), (-.1, 1.42), (-.85, 1.39), (-1.55, .96), (-2.2, .90)], .65, .23, H=.52, morro=.20)
    s.ruedas((1.38, -1.32), .33, .41); s.lunas(-.88, .32, (-.28,)); s.junta(.88, .34, .87); s.junta(-.28, .34, .90); s.junta(-1.02, .60, .90); s.raya(-.95, .88, .34); s.tapa(1.10, .76); s.tapa(-1.66, .74)
    s.frente(1, .46, .82, .55, .70, '#fff3cf', FARO, .5); s.frente(-1, .46, .86, .66, .82, '#ff2a1c', LUZR, .22); s.frente(1, 0, .40, .54, .68, NEG, MATE); s.frente(1, 0, .62, .30, .42, NEG, MATE); s.frente(-1, 0, .66, .25, .40, NEG, MATE)
    monta(m, .91, 1.38, -1.32, .33, .81, .41); retro(m, .76, .87, .98); tirador(m, -.13, .915, .80); tirador(m, -.88, .912, .82); placa(m, 2.20, -2.20, .53); limpias(m, .98, .96, .66)
    if taxi:
        # taxi de Madrid: blanco, con la franja roja en diagonal en las puertas de delante y el piloto verde de «libre»
        m.tri(caja(-.25, 0, 1.52, .22, .52, .15, .05), '#f6f6f2', (0, 0, .6, .25)); m.tri(caja(-.13, 0, 1.52, .02, .34, .07), NEG); m.tri(caja(-.25, .34, 1.50, .10, .10, .09, .03), '#3fe07a', (0, 0, .6, .7))
        s.pinta(None, B, P2, lambda p, n: .075-np.abs((p[..., 2]-.63)-.62*(p[..., 0]-.30)), lambda p, n: p[..., 0]+.26, lambda p, n: .86-p[..., 0], lambda p, n: p[..., 2]-.36, lambda p, n: .90-p[..., 2], lambda p, n: np.abs(p[..., 1])-.6)
    if poli:                                                   # Policía Nacional: azul marino, POLICÍA en blanco en los costados y el capó, y puente de luces azul
        m.tri(caja(-.25, 0, 1.50, .24, .98, .07, .03), NEG)
        for y in (.30, -.30): m.tri(caja(-.25, y, 1.56, .22, .40, .10, .04), '#2a5cff', (0, 0, .6, .42))
        LET = dict(P=[(0, 0, 1, 5), (0, 4, 4, 5), (0, 2, 4, 3), (3, 2, 4, 5)], O=[(0, 0, 1, 5), (3, 0, 4, 5), (0, 0, 4, 1), (0, 4, 4, 5)], L=[(0, 0, 1, 5), (0, 0, 4, 1)], I=[(1.5, 0, 2.5, 5)], C=[(0, 0, 1, 5), (0, 0, 4, 1), (0, 4, 4, 5)], A=[(0, 0, 1, 5), (3, 0, 4, 5), (0, 4, 4, 5), (0, 2, 4, 3)])
        u = .066; x0 = -1.22; BL = '#f4f5f6'; MA = (0, 0, .5, 0)
        for lado in (1, -1):
            for i, ch in enumerate('POLICIA'):
                for a, b, c, d in LET[ch]:
                    xa, xb = x0+(i*5+a)*u, x0+(i*5+c)*u
                    if lado < 0: xa, xb = -.13-(xb+.13), -.13-(xa+.13)       # en el otro costado se lee al revés: se refleja
                    s.pinta(None, BL, MA, lambda p, n, xa=xa: p[..., 0]-xa, lambda p, n, xb=xb: xb-p[..., 0], lambda p, n, b=b: p[..., 2]-(.47+b*u), lambda p, n, d=d: (.47+d*u)-p[..., 2], lambda p, n, lado=lado: lado*p[..., 1]-.6)
        for lado in (1, -1):                                   # la bandera, detrás del rótulo
            for i, co in enumerate(('#c8102e', '#f6c400', '#f6c400', '#c8102e')):
                s.pinta(None, co, MA, lambda p, n: p[..., 0]+1.72, lambda p, n: -1.42-p[..., 0], lambda p, n, i=i: p[..., 2]-(.56+i*.05), lambda p, n, i=i: (.61+i*.05)-p[..., 2], lambda p, n, lado=lado: lado*p[..., 1]-.6)
        v = .042                                               # y en el capó, para que se lea desde arriba y de frente
        for i, ch in enumerate('POLICIA'):
            for a, b, c, d in LET[ch]:
                s.pinta(lambda p, n: n[..., 2] > .5, BL, MA, lambda p, n, a=a, i=i: -p[..., 1]-(-.71+(i*5+a)*v), lambda p, n, c=c, i=i: (-.71+(i*5+c)*v)+p[..., 1], lambda p, n, d=d: p[..., 0]-(1.63-d*v), lambda p, n, b=b: (1.63-b*v)-p[..., 0])
    return s
def taxi(m): return berlina(m, True)
def patrulla(m): return berlina(m, poli=True)
def deportivo(m):
    s = Casco(-2.10, 2.16, [(2.16, .74), (1.75, .90), (1.2, .945), (.3, .90), (-.6, .93), (-1.3, .965), (-2.1, .86)], [(2.16, .50), (1.8, .66), (1.32, .80), (.6, .79), (-.8, .84), (-1.4, .88), (-2.1, .82)], [(2.16, .51), (1.8, .67), (1.32, .80), (.95, .81), (.12, 1.17), (-.2, 1.21), (-.62, 1.18), (-1.55, .92), (-2.1, .84)], .60, .18, H=.40, morro=.24)
    s.ruedas((1.32, -1.30), .34, .39); s.lunas(-.66, .13, (-.42,), .05); s.junta(.80, .30, .77); s.junta(-.48, .30, .83); s.raya(-.48, .80, .30); s.tapa(.98, .74)
    for y in (.24,): s.pinta(lambda p, n: (n[..., 2] > .25) & (p[..., 0] > .9), B, P2, lambda p, n: np.abs(p[..., 1])-.14, lambda p, n: .34-np.abs(p[..., 1]), lambda p, n: p[..., 0]-1.0)
    s.pinta(lambda p, n: (n[..., 2] > .3) & (p[..., 2] > 1.1), B, P2, lambda p, n: np.abs(p[..., 1])-.14, lambda p, n: .34-np.abs(p[..., 1]), lambda p, n: .10-p[..., 0], lambda p, n: p[..., 0]+.64)
    s.pinta(None, NEG, MATE, lambda p, n: p[..., 0]+.82, lambda p, n: -.50-p[..., 0], lambda p, n: p[..., 2]-.55, lambda p, n: .69-p[..., 2], lambda p, n: np.abs(p[..., 1])-.6)
    s.frente(1, .48, .84, .46, .57, '#fff3cf', FARO, .55); s.frente(-1, .30, .84, .66, .77, '#ff2a1c', LUZR, .25); s.frente(1, 0, .60, .24, .38, NEG, MATE); s.frente(-1, 0, .72, .20, .38, NEG, MATE)
    monta(m, .95, 1.32, -1.30, .34, .855, .39); retro(m, .60, .86, .87, .11); tirador(m, -.34, .90, .72); placa(m, 2.17, -2.10, .48); limpias(m, .86, .86, .6)
    m.tri(caja(-1.95, 0, 1.08, .30, 1.62, .045, .02), B, P1); [m.tri(caja(-1.93, y*.58, .97, .16, .04, .20), NEG) for y in (-1, 1)]; [m.tri(tubo((-2.06, y*.42, .27), (-2.14, y*.42, .27), .05, 8), CROMO, MET) for y in (-1, 1)]; return s
def furgon(m):
    s = Casco(-2.44, 2.42, [(2.42, .84), (2.05, .94), (1.5, .97), (-2.2, .97), (-2.44, .92)], [(2.42, .86), (2.2, 1.0), (1.8, 1.12), (-2.44, 1.16)], [(2.42, .87), (2.2, 1.01), (1.95, 1.12), (1.12, 1.98), (.7, 2.12), (-2.2, 2.14), (-2.44, 2.05)], .84, .26, H=1.0, morro=.16)
    s.ruedas((1.55, -1.45), .35, .43); s.lunas(None, 1.12, (), .07)
    s.pinta(lambda p, n: (p[..., 0] < .62) & (np.abs(p[..., 1]) > .5) & (p[..., 2] > 1.12), B, P1, lambda p, n: .62-p[..., 0])
    s.junta(1.66, .40, 1.10); s.junta(.58, .36, 1.95); s.junta(-.62, .36, 1.95); s.raya(-2.3, .58, .36); s.raya(-2.3, .58, 1.18); s.tapa(1.98, .80)
    s.pinta(None, B, P2, lambda p, n: p[..., 2]-1.30, lambda p, n: 1.80-p[..., 2], lambda p, n: 1.3-np.abs(p[..., 0]+.82), lambda p, n: np.abs(p[..., 1])-.6)
    s.pinta(lambda p, n: (n[..., 2] > .6) & (p[..., 2] > 1.9), B, P2, lambda p, n: .55-np.abs(p[..., 1]), lambda p, n: 1.2-np.abs(p[..., 0]+.75))
    s.frente(1, .52, .86, .66, .88, '#fff3cf', FARO, .5); s.frente(-1, .78, .94, .84, 1.20, '#ff2a1c', LUZR, .16); s.frente(1, 0, .46, .62, .78, NEG, MATE); s.frente(1, 0, .8, .28, .46, NEG, MATE); s.frente(-1, 0, .74, 1.30, 1.72, CRIS, MET, .16); s.frente(-1, 0, .85, .27, .42, NEG, MATE)
    monta(m, .97, 1.55, -1.45, .35, .87, .43); retro(m, 1.52, .95, 1.28, .22); tirador(m, .74, .975, 1.0); tirador(m, .42, .975, 1.0); placa(m, 2.42, -2.45, .56); limpias(m, 1.86, 1.24, .8); return s
def camioneta(m):
    s = Casco(-2.32, 2.28, [(2.28, .82), (1.9, .92), (1.2, .95), (-2.0, .95), (-2.32, .92)], [(2.28, .76), (2.0, .90), (1.15, 1.02), (-2.32, 1.06)], [(2.28, .77), (2.0, .91), (1.15, 1.04), (.42, 1.55), (.1, 1.62), (-.34, 1.60), (-.52, 1.08), (-2.32, 1.07)], .70, .30, H=.56, morro=.16)
    s.ruedas((1.42, -1.42), .38, .47); s.lunas(-.36, .44, (), .055); s.junta(.98, .42, 1.02); s.junta(-.46, .42, 1.06); s.raya(-.46, .98, .42); s.tapa(1.20, .82); s.junta(-.60, .36, 1.05)
    s.pinta(lambda p, n: p[..., 2] > .95, None, None, lambda p, n: .82-np.abs(p[..., 1]), lambda p, n: -.68-p[..., 0], lambda p, n: p[..., 0]+2.20)
    a, b, w, z0, z1 = -2.20, -.68, .82, .62, 1.10; e = [(a, -w), (b, -w), (b, w), (a, w)]
    for i in range(4): p, q = e[i], e[(i+1) % 4]; m.tri([(*p, z0), (*q, z0), (*q, z1-.03), (*p, z0), (*q, z1-.03), (*p, z1-.03)], '#34373e', MATE)
    m.tri([(a, -w, z0), (b, -w, z0), (b, w, z0), (a, -w, z0), (b, w, z0), (a, w, z0)], '#3c4048', MATE); [m.tri(caja((a+b)/2, y, z0+.012, b-a, .05, .024), '#4a4e57', MATE) for y in np.linspace(-.66, .66, 7)]
    for x in (-1, 1): m.tri(caja((a+b)/2, x*.875, 1.085, b-a+.1, .13, .035, .015), NEG, MATE)
    s.frente(1, .50, .86, .62, .82, '#fff3cf', FARO, .5); s.frente(-1, .76, .92, .64, .96, '#ff2a1c', LUZR, .16); s.frente(1, 0, .46, .56, .80, NEG, MATE); s.frente(1, 0, .80, .32, .46, '#aab0b8', MET); s.frente(-1, 0, .85, .31, .46, '#aab0b8', MET)
    monta(m, .95, 1.42, -1.42, .38, .85, .47, .42); retro(m, .86, .91, 1.16, .17); tirador(m, -.32, .955, .94); placa(m, 2.28, -2.33, .56); limpias(m, 1.08, 1.13, .7); return s
def autobus(m):
    s = Casco(-4.0, 4.0, [(4, 1.10), (3.7, 1.19), (-3.7, 1.19), (-4, 1.12)], [(4, 1.24), (-4, 1.24)], [(4, 2.58), (3.6, 2.74), (-3.6, 2.74), (-4, 2.62)], 1.10, .30, nx=22, H=1.5, morro=.20)
    s.ruedas((2.6, -2.5), .46, .56)
    for g, co, ma in ((0, NEG, MATE), (.02, CRIS, MET)):
        s.pinta(None, co, ma, lambda p, n, g=g: p[..., 2]-1.30-g, lambda p, n, g=g: 2.30-g-p[..., 2], lambda p, n: np.abs(p[..., 1])-.7, lambda p, n, g=g: 3.62-g-np.abs(p[..., 0]), *([] if g else []), antes=[lambda p, n, x=x: p[..., 0]-x for i in range(-3, 3) for x in (i*1.24+.535, i*1.24+.605)] if g else [], menos=[lambda p: np.abs((p[..., 0]+.05) % 1.24-.62) < .035] if g else [])
    s.pinta(None, B, P2, lambda p, n: p[..., 2]-2.36)       # autobús de la EMT: azul, con el techo blanco
    for x in (2.95, 2.25, -.35, -1.15): s.junta(x, .40, 1.27)
    s.frente(1, 0, 1.02, 1.10, 2.22, CRIS, MET, .3); s.frente(1, 0, .72, 2.32, 2.52, '#ffd23a', (0, 0, .4, .5), .3); s.frente(1, .66, 1.04, .62, .84, '#fff3cf', FARO, .3); s.frente(1, 0, .9, .34, .48, NEG, MATE)
    s.frente(-1, 0, .92, 1.45, 2.25, CRIS, MET, .3); s.frente(-1, .86, 1.10, .74, 1.10, '#ff2a1c', LUZR, .3); s.frente(-1, 0, .7, .50, 1.0, '#3a3d44', MATE, .3)
    for x in (1.6, -1.8): m.tri(caja(x, 0, 2.82, 1.5, 1.3, .16, .06), '#d8dcdc'); [m.tri(caja(x+d, 0, 2.905, .07, 1.0, .012), '#8d9296') for d in np.linspace(-.5, .5, 6)]
    monta(m, 1.19, 2.6, -2.5, .46, 1.08, .56, .42); retro(m, 3.88, 1.18, 1.95, .34); placa(m, 4.01, -4.01, .58); return s
COCHES = [utilitario, berlina, taxi, deportivo, furgon, camioneta, autobus, patrulla]

def oclusion(b, n=40, lejos=1.6, suelo=True):                  # cuánto cielo ve cada vértice, con el suelo debajo
    import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
    p = b['p'].astype(float); N = b['n'][:, :3]/127.5-1; tri = np.arange(len(p)).reshape(-1, 3)
    P = [tuple(v) for v in p]; F = [tuple(int(k) for k in t) for t in tri]
    if suelo: k = len(P); P += [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)]; F += [(k, k+1, k+2, k+3)]
    arbol = BVHTree.FromPolygons(P, F); i = np.arange(n)+.5; f = np.pi*(1+5**.5)*i; z = np.sqrt(1-i/n); D = np.stack([np.cos(f)*np.sqrt(1-z*z), np.sin(f)*np.sqrt(1-z*z), z], 1)      # repartidas según el coseno
    key = np.round(np.concatenate([p, N], 1), 2); _, uno, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); r = np.zeros(len(uno))
    for j, q in enumerate(uno):
        m = N[q]/max(1e-9, np.linalg.norm(N[q])); t = np.cross(m, [0, 0, 1.] if abs(m[2]) < .9 else [1., 0, 0]); t /= np.linalg.norm(t); w = np.cross(m, t); o = Vector(p[q]+m*.012); c = 0
        for d in D[:, :1]*t+D[:, 1:2]*w+D[:, 2:]*m:
            h = arbol.ray_cast(o, Vector(d), lejos)[3]; c += 1 if h is None else (h/lejos)**.7*.8
        r[j] = c/n
    return r[inv.ravel()]
def hazlo(f):
    m = Malla(); s = f(m); b = m.buf(35); T = np.concatenate(m.t); G = np.concatenate(m.g); ar = np.linalg.norm(np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]), axis=1) > 1e-9; g = np.repeat(G[ar], 3); giro = np.zeros(len(g), bool)
    for a, z in m.dir: giro |= (g >= a) & (g < z)
    b['c'][giro, 3] = 128; b = np.concatenate([s.buf(), b]); b['n'][:, 3] = np.round(255*np.clip(.22+.86*oclusion(b), .2, 1)); return b
