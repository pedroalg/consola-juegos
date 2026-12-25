"""La gente y las cosas de la calle, sacadas de las láminas generadas: ../Candela/datos/gente.jpg, mascara.png, cosas.png y sus m_*.bin.
Uso: python3 gente.py <carpeta con gente1.png, gente2.png, gente3.png y cosas.png>

Cada personaje viene de frente (arriba) y de espaldas (abajo). De su silueta se mide el ancho de cada parte a cada altura y con eso se hace el cuerpo;
la lámina se pega delante y detrás. En la lámina la camisa es verde y el pantalón azul: ahí se guarda solo el claroscuro, y la máscara
(camisa, pantalón, piel, pelo) dice dónde pone el juego los colores de cada persona. El color se guarda al 80 %.
x = hacia delante, y = a su izquierda en la lámina de frente, z = 0 en el suelo. En color.a va la pieza que se mueve (ver modelos.py)."""
import os, sys, numpy as np
from PIL import Image
from scipy import ndimage
from malla import *
from modelos import suelta, oclusion, D
# lámina, columna, altura en metros, cuánto fondo tiene el cuerpo, tripa
GENTE = {'chico': (1, 0, 1.80, 1., 0), 'mujer': (1, 1, 1.71, 1., 0), 'vestido': (1, 2, 1.71, 1., 0), 'senor': (1, 3, 1.80, 1.1, .05), 'traje': (2, 0, 1.82, 1., 0), 'abuela': (2, 1, 1.64, 1.1, 0),
         'rizos': (2, 2, 1.76, 1.05, 0), 'camarero': (2, 3, 1.82, 1., 0), 'heroe': (3, 0, 1.80, 1., 0), 'guardia': (3, 1, 1.86, 1., 0), 'turista': (3, 2, 1.80, 1.05, .01), 'corredora': (3, 3, 1.74, 1., 0)}
AW, AH, CW, CH, HP = 2048, 2048, 341, 512, 494                 # lámina final, celda y alto de la figura
paso = lambda a, b, x: np.clip((x-a)/(b-a), 0, 1)

def sangra(rgb, al, n=(1.5, 4, 12, 40)):                       # extiende el color por fuera del borde
    hecho = al > .6; r = rgb.copy(); c, d = rgb*al[..., None], al
    for s in n: g, h = ndimage.gaussian_filter(c, (s, s, 0)), ndimage.gaussian_filter(d, s); r = np.where(hecho[..., None], r, g/np.maximum(h, 1e-4)[..., None]); hecho |= h > .02
    return r
def tramos(fila, ancho=5):                                     # trozos seguidos de figura en una fila: (x0, x1)
    f = np.flatnonzero(np.diff(np.r_[0, fila.astype(int), 0])); return [(a, b) for a, b in zip(f[::2], f[1::2]) if b-a >= ancho]

def lee(n, lam):
    """las dos vistas en su celda, color preparado y máscara"""
    _, col, _, _, _ = GENTE[n]; o = []
    for v in (0, 1):
        q = lam[v*1024:v*1024+1024, col*512:col*512+512]; ys, xs = np.nonzero(ndimage.binary_opening(q[..., 3] > 128, iterations=2)); y0, y1 = ys.min(), ys.max()+1; cx = (xs.min()+xs.max()+1)/2; e = HP/(y1-y0); m = CW/e/2
        im = Image.fromarray(q).convert('RGBA'); pm = np.asarray(im).astype('f4'); pm[..., :3] *= pm[..., 3:]/255; capa = [np.asarray(Image.fromarray(pm[..., i]).transform((CW, CH), Image.AFFINE, (1/e, 0, cx-m, 0, 1/e, y0-9/e), Image.BICUBIC)) for i in range(4)] if e > 1 else None
        if capa is None: s = ndimage.gaussian_filter(pm, (.45/e, .45/e, 0)); capa = [np.asarray(Image.fromarray(s[..., i]).transform((CW, CH), Image.AFFINE, (1/e, 0, cx-m, 0, 1/e, y0-9/e), Image.BILINEAR)) for i in range(4)]
        al = np.clip(capa[3]/255, 0, 1); rgb = np.clip(np.stack(capa[:3], 2)/np.maximum(al, .02)[..., None], 0, 255); rgb = sangra(rgb, al)
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]; mx = np.maximum(rgb.max(2), 1); lum = rgb@np.array([.35, .5, .15]); yy = np.arange(CH)[:, None]/CH; M = np.zeros((CH, CW, 4), 'f4')
        if n != 'guardia': M[..., 0] = paso(.10, .28, (g-np.maximum(r, b))/mx); M[..., 1] = paso(.10, .26, (b-np.maximum(r, g))/mx)
        rg, rb = (r-g)/mx, (r-b)/mx; piel = paso(.17, .22, rg)*(1-paso(.44, .52, rg))*(1-paso(.60, .68, rb))*paso(120, 160, r); claro = paso(.05, .10, rg)*paso(150, 180, r)*(1-paso(.44, .52, rg)); piel = np.maximum(piel, ndimage.grey_closing(piel, 13)*claro)   # los brillos de la cara también son piel
        if n != 'abuela': M[..., 3] = paso(.06, .14, rb)*(1-paso(130, 165, r))*(yy < (.40 if n in ('mujer', 'vestido', 'corredora') else .22))*(rg < .45)*(1-M[..., 0]); M[..., 3] = np.maximum.reduce([M[..., 3], ndimage.grey_closing(M[..., 3], 9)*(1-piel)*(rg < .45)*(1-M[..., 0]), (ndimage.grey_closing(M[..., 3], 21) > .5)*(lum < 95)*(rg < .45)*(1-M[..., 0])*(yy < (.40 if n in ('mujer', 'vestido', 'corredora') else .22))]) if n != 'abuela' else 0
        M[..., 2] = piel*(1-M[..., 0])*(1-M[..., 3]); M *= yy[..., None] > {'senor': .185, 'turista': .165}.get(n, 0);   # el sombrero de paja no es piel
        resto = 1-np.clip(M.sum(2), 0, 1); den = al > .9; F = np.zeros_like(rgb)
        for k in range(4):
            w = (M[..., k] > .8) & den
            if w.sum() < 40: continue
            if k == 2: ref = np.array([np.percentile(rgb[..., i][w], 62) for i in range(3)]); a = rgb/ref
            else: a = np.repeat((lum/np.percentile(lum[w], 72))[..., None], 3, 2); a = 1+(a-1)*1.15 if k != 3 else np.clip(a, .42, 2)**.6*.95
            F += M[..., k:k+1]*a*204
        verdea = np.clip((g-np.maximum(r, b))/mx*5, 0, 1)[..., None] if n != 'guardia' else 0; F += resto[..., None]*(rgb*(1-verdea)+lum[..., None]*verdea)*.8; o.append((F, M, al))
    return o

def medidas(al, falda):
    """por fila: cuerpo, brazos y piernas como (x0, x1) en píxeles de la celda, y lo que sobra (coletas)"""
    m = ndimage.binary_opening(al > .5, iterations=1); T = [tramos(m[y]) for y in range(CH)]; c = CW/2; P = {k: {} for k in ('cuerpo', 'bi', 'bd', 'pi', 'pd', 'extra')}
    pie = max(y for y in range(CH) if T[y]); alto = pie-9
    # la entrepierna: subiendo desde los pies, primera fila en la que lo del centro es un solo trozo
    def centro(y): return [t for t in T[y] if t[0] < c+.20*alto and t[1] > c-.20*alto and abs((t[0]+t[1])/2-c) < .155*alto]
    y = pie-int(.05*alto)
    while not any(a < c-3 and b > c+3 for a, b in T[y]): y -= 1
    cruz = y
    for y in range(cruz+1, pie+1):
        for a, b in T[y]:
            k = (a+b)/2
            if abs(k-c) < .175*alto and y > cruz: P['pi' if k < c else 'pd'][y] = (a, b) if (('pi' if k < c else 'pd') not in P or y not in P['pi' if k < c else 'pd']) else (min(a, P['pi' if k < c else 'pd'][y][0]), max(b, P['pi' if k < c else 'pd'][y][1]))
    # brazos: trozos de fuera, por encima y por debajo de la entrepierna
    for y in range(int(9+.18*alto), pie-int(.25*alto)):
        t = T[y]
        if y > cruz: iz = [q for q in t if (q[0]+q[1])/2 < c-.12*alto and q[1] < P['pi'].get(y, (c, c))[0]]; de = [q for q in t if (q[0]+q[1])/2 > c+.12*alto and q[0] > P['pd'].get(y, (c, c))[1]]
        else: cu = [q for q in t if q[0] < c < q[1]]; iz = [q for q in t if cu and q[1] < cu[0][0] and q[0] < c-.10*alto]; de = [q for q in t if cu and q[0] > cu[0][1] and q[1] > c+.10*alto]
        if iz: P['bi'][y] = (iz[0][0], iz[-1][1])
        if de: P['bd'][y] = (de[0][0], de[-1][1])
    for y in range(9, cruz+1):
        cu = [q for q in T[y] if q[0] <= c+4 and q[1] >= c-4]
        if cu: P['cuerpo'][y] = cu[0]
    # la mano toca el muslo: desde ahí hacia abajo se corta por donde venía el cuerpo
    for k, si, pi in (('bi', 0, 'pi'), ('bd', 1, 'pd')) if not falda else ():
        g = 1 if si else -1; ys = sorted(P[k]); y = max([q for q in ys if q in P['cuerpo'] or q in P[pi]], default=0); bor = lambda y: P['cuerpo'][y][si] if y in P['cuerpo'] else P[pi][y][si] if y in P[pi] else None
        libres = [q for q in ys if P[k][q][1-si]*g > (bor(q) or 0)*g and bor(q) is not None]
        if not libres: continue
        ult = max(libres); base = np.median([bor(q) for q in libres[-6:]]); den = P[k][ult][1-si]; fin = ult
        for y in range(ult+1, ult+int(.14*alto)):
            f = bor(y)
            if f is None or (f-base)*g < 9: break
            P[k][y] = (f, base+g*2) if si == 0 else (base+g*2, f); d = P['cuerpo'] if y in P['cuerpo'] else P[pi]; d[y] = (base, d[y][1]) if si == 0 else (d[y][0], base)
    return P, cruz, pie, alto

def lleva(d, y):                                               # borde suavizado de una parte en la fila y
    k = np.array(sorted(d)); return tuple(np.interp(y, k, ndimage.gaussian_filter1d(np.array([d[i][j] for i in k], float), 2.0, mode='nearest')) for j in (0, 1))
def cuerpo(n, vistas):
    i = list(GENTE).index(n); _, _, alto, fondo, tripa = GENTE[n]; e = alto/HP; m = Malla(); piezas = []
    A = medidas(vistas[0][2], n in ('vestido', 'abuela')); B = medidas(vistas[1][2], n in ('vestido', 'abuela')); (P, cruz, pie, _), (Q, cruzB, pieB, _) = A, B; Z = lambda y: max(0., (pie-y)*e); Yf = lambda z: pie-z/e
    # hombros y brazos: por encima de la axila el brazo se separa del cuerpo a ojo
    for R in (P, Q):
        for k, s in (('bi', 0), ('bd', 1)):
            d = R[k]; ys = sorted(d); lar = [ys[0]]
            for y in ys[1:]:
                if y-lar[-1] > 14 and y < CH*.42: lar = [y]                          # huecos entre el pelo y el hombro: no son brazo
                else: lar.append(y)
            for y in set(ys)-set(lar): del d[y]
            y0 = lar[0]+3; dentro_ = d[y0][1-s]; an = abs(d[y0][1]-d[y0][0])
            for y in range(9, y0): d.pop(y, None)
            for y in range(y0-1, 9, -1):
                if y not in R['cuerpo']: break
                f = R['cuerpo'][y][s]; w = abs(f-dentro_)
                if (f-dentro_)*(1 if s else -1) < 3 or w > an*1.7: break
                d[y] = (f, dentro_) if s == 0 else (dentro_, f)
                R['cuerpo'][y] = (dentro_-an*.45, R['cuerpo'][y][1]) if s == 0 else (R['cuerpo'][y][0], dentro_+an*.45)
    def uv(x, y, v): return ((i % 6*CW+x+.5)/AW, ((i//6*2+v)*CH+y+.5)/AH)
    def funda(nombre, ys, fx, fcx, N=12, mueve=None, tapa=(True, True)):
        """tubo de secciones elípticas a las alturas ys (filas de la vista de frente)"""
        an = []; t = np.arange(N)*2*np.pi/N
        for y in ys:
            yi = np.clip(y, ys[0]+(3 if n == 'guardia' else 9), ys[-1]-(10 if nombre[0] == 'b' else 3))
            a, b = lleva(P[nombre], y); ai, bi = lleva(P[nombre], yi); a2, b2 = lleva(Q[{'bi': 'bd', 'bd': 'bi', 'pi': 'pd', 'pd': 'pi'}.get(nombre, nombre)], yi); hi, h2 = max(1, (bi-ai)/2-2), max(1, (b2-a2)/2-2); z = Z(y); r = (b-a)/2*e; cy = -((a+b)/2-CW/2)*e; rx = fx(z, r); cx = fcx(z)
            if mueve: cy += mueve(z, cy)
            p = np.stack([cx+rx*np.cos(t), cy+r*np.sin(t), np.full(N, z)], 1); s = np.sin(t)*.90
            an.append((p, np.array([uv((ai+bi)/2-hi*q, yi, 0) for q in s]), np.array([uv((a2+b2)/2+h2*q, yi, 1) for q in s]), (cx, cy, z)))
        T, U = [], []
        for (p0, f0, b0, _), (p1, f1, b1, _) in zip(an[:-1], an[1:]):
            for j in range(N):
                k = (j+1) % N; u0, u1 = (f0, f1) if np.cos((j+.5)*2*np.pi/N) > 0 else (b0, b1); T += [[p0[j], p1[j], p1[k]], [p0[j], p1[k], p0[k]]]; U += [[u0[j], u1[j], u1[k]], [u0[j], u1[k], u0[k]]]
        for q, si in ((an[0], tapa[0]), (an[-1], tapa[1])):
            if si: c = np.array(q[3]); cu = (q[1][N//4]+q[1][3*N//4])/2; T += [[c, q[0][j], q[0][(j+1) % N]] for j in range(N)]; U += [[cu, *( (q[1][j], q[1][(j+1) % N]) if np.cos((j+.5)*2*np.pi/N) > 0 else (q[2][j], q[2][(j+1) % N]))] for j in range(N)]
        T = np.array(T); U = np.array(U); c = np.repeat(np.array([np.array(q[3]) for q in an[:-1]]), 2*N, 0); k = len(c); nn = np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]); cen = T.mean(1); ref = cen.copy(); ref[:k] -= c; ref[:k, 2] = 0
        mal = (nn[:k]*ref[:k]).sum(1) < 0; T[:k][mal] = T[:k][mal][:, ::-1]; U[:k][mal] = U[:k][mal][:, ::-1]
        for h in range(k, len(T)):
            arriba = T[h][:, 2].mean() > (an[0][3][2]+an[-1][3][2])/2
            if (nn[h][2] > 0) != arriba: T[h] = T[h][::-1]; U[h] = U[h][::-1]
        m.tri(T, '#ffffff', (0, 0, 0, 0), U)
    # piernas
    falda = n in ('vestido', 'abuela'); acerca = lambda z, y: -y*.34*paso(.95, .1, z)
    for k, v in (('pd', 200), ('pi', 160)):
        a = m.k; ys = sorted(P[k]); y0 = ys[0]; zs = [z for z in (.86, .78, .70, .60, .52, .47, .42, .34, .26, .18, .12) if Yf(z) > y0+3]; ys_ = [y0+2, *[Yf(z) for z in zs], Yf(.085), Yf(.045), pie-1.5]
        if not falda: P[k][cruz-int(.05/e)] = (P[k][y0][0]+3, P[k][y0][1]-1); Q[{'pi': 'pd', 'pd': 'pi'}[k]].setdefault(cruz-int(.05/e), lleva(Q[{'pi': 'pd', 'pd': 'pi'}[k]], cruz)); ys_ = [cruz-int(.05/e)]+ys_
        funda(k, ys_, lambda z, r: (.128 if z < .06 else .105 if z < .1 else min(r*1.10, .125)*fondo), lambda z: .045 if z < .06 else .02 if z < .1 else 0., 10, acerca); piezas.append((a, m.k, v))
    # brazos, algo más pegados al cuerpo que en la lámina
    for k, v in (('bd', 120), ('bi', 80)):
        a = m.k; ys = sorted(P[k]); y0, y1 = ys[0], ys[-1]; z0, z1 = Z(y0), Z(y1); ys_ = [y0+.5, *[Yf(z) for z in np.arange(z0-.03, z1+.05, -.055)], Yf(z1+.025), y1-1]
        funda(k, ys_, lambda z, r: min(r*(1.05 if z > z1+.16 else .72), .075, .024+.55*max(0, z0-z)), lambda z: .012*paso(1.2, .9, z), 9, lambda z, y: -np.sign(y)*.055*paso(z0-.1, z1, z)); piezas.append((a, m.k, v))
    # tronco y cabeza de una pieza; el cuello es la fila más estrecha
    an = {y: P['cuerpo'][y][1]-P['cuerpo'][y][0] for y in P['cuerpo']}; ya, yb = Yf(alto*.88), Yf(alto*.76); cue = min((y for y in an if ya < y < yb), key=lambda y: (an[y], y)); zc = Z(cue); zh = max(Z(min(P['bi'])), Z(min(P['bd'])))
    pel = {'vestido': .02, 'mujer': .0}.get(n, 0)
    def fx(z, r):
        if z > zc-.01: return max(r*1.12, .062) if z < alto-.02 else r*1.05
        t = paso(zc-.02, zh-.16, z); base = np.clip(r*(.66 if not falda or z > .98 else .86), .095, .30)*fondo; return .064*(1-t)+base*t
    def fcx(z): return (tripa*np.exp(-((z-1.10)/.17)**2)*1.5 if tripa else 0)+.014*paso(zc-.03, zc+.05, z)-pel
    zs = [*np.arange(Z(cruz)+(.0 if falda else -.03), zc-.02, .05), *np.arange(zc-.01, alto-.006, .026), alto-.012, alto-.003]
    ys_ = [min(cruz, Yf(z)) for z in zs][::-1]; funda('cuerpo', ys_, fx, fcx, 14)
    plano = lambda px, py, v=0: np.array(uv(px, py, v))
    if n in ('heroe', 'guardia'):                              # visera
        zv = {'heroe': 1.665, 'guardia': 1.685}[n]; t = np.linspace(-np.pi/2, np.pi/2, 9); w = .098; O = np.stack([.05+.17*np.cos(t), w*np.sin(t), zv-.018*np.cos(t)], 1); I = np.stack([np.full(9, .05), w*np.sin(t)*.9, np.full(9, zv+.012)], 1); T = rejilla(np.stack([I, O], 1)); T = np.concatenate([T, T[:, ::-1]-[0, 0, .012]])
        px = {'heroe': (CW/2-14, Yf(1.70)), 'guardia': (CW/2-22, Yf(1.80))}[n]; m.tri(T, '#ffffff', (0, 0, 0, 0), np.broadcast_to(plano(*px), (len(T), 3, 2)))
    if n == 'heroe':                                           # mochila, con la imagen de la espalda
        c = caja(-.205, 0, 1.18, .17, .30, .43, .055); cen = c.mean(1); yy = c[..., 1]; U = np.stack([(i % 6*CW+CW/2+np.clip(yy, -.128, .128)/e+.5)/AW, ((i//6*2+1)*CH+np.clip(pie-c[..., 2]/e, Yf(1.385), Yf(.985))+.5)/AH], 2); m.tri(c, '#ffffff', (0, 0, 0, 0), U)
    b = suelta(m, lambda p, nn: np.ones(len(p)), 62, piezas); b['n'][:, 3] = np.round(255*np.clip(.34+.76*oclusion(b, 40, .5), .32, 1)); return b

# cosas sueltas ------------------------------------------------------------------------------
CC = {n: i for i, n in enumerate('geranio lavanda margarita arbusto barro carton tabla papelera mesa naranjas tomates limones asiento respaldo boca tierra'.split())}
def celda(n, u, v): i = CC[n]; g = .012; return np.stack([(i % 4+g+np.asarray(u)*(1-2*g))/4, (i//4+g+np.asarray(v)*(1-2*g))/4], -1)
def manto(m, z, r, n, rep=2, N=16, mat=(0, 0, 0, 0)):          # pared de un cilindro de varias alturas
    t = np.linspace(0, 2*np.pi, N+1); P = np.stack([np.stack([rr*np.cos(t), rr*np.sin(t), np.full(N+1, zz)], 1) for zz, rr in zip(z, r)], 1); q = (np.array(z)-z[0])/(z[-1]-z[0])
    for j in range(N):
        a = abs((j/N*rep*2) % 2-1); b = abs(((j+1)/N*rep*2-1e-9) % 2-1)
        for k in range(len(z)-1): T = [[P[j, k], P[j+1, k], P[j+1, k+1]], [P[j, k], P[j+1, k+1], P[j, k+1]]]; m.tri(T, '#ffffff', mat, celda(n, [[a, b, b], [a, b, a]], [[1-q[k], 1-q[k], 1-q[k+1]], [1-q[k], 1-q[k+1], 1-q[k+1]]]))
def disco(m, z, r, n, N=18, mat=(0, 0, 0, 0), d=(0, 0)):
    t = np.linspace(0, 2*np.pi, N+1); c, s = np.cos(t), np.sin(t); T = [[(d[0], d[1], z), (d[0]+r*c[j], d[1]+r*s[j], z), (d[0]+r*c[j+1], d[1]+r*s[j+1], z)] for j in range(N)]; m.tri(T, '#ffffff', mat, [celda(n, [.5, .5+.485*c[j], .5+.485*c[j+1]], [.5, .5+.485*s[j], .5+.485*s[j+1]]) for j in range(N)])
def cajon(m, c, l, n, tapa=None, mat=(0, 0, 0, 0)):
    (x, y, z), (a, b, h) = c, np.array(l)/2; V_ = {'s': [(x-a, y+b, z+h), (x+a, y+b, z+h), (x+a, y+b, z-h), (x-a, y+b, z-h)], 'n': [(x+a, y-b, z+h), (x-a, y-b, z+h), (x-a, y-b, z-h), (x+a, y-b, z-h)], 'e': [(x+a, y+b, z+h), (x+a, y-b, z+h), (x+a, y-b, z-h), (x+a, y+b, z-h)], 'o': [(x-a, y-b, z+h), (x-a, y+b, z+h), (x-a, y+b, z-h), (x-a, y-b, z-h)]}
    if tapa: V_['t'] = [(x-a, y-b, z+h), (x+a, y-b, z+h), (x+a, y+b, z+h), (x-a, y+b, z+h)]
    for k, P in V_.items():
        P = np.array(P); T = P[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 3); nn = np.cross(T[0, 1]-T[0, 0], T[0, 2]-T[0, 0]); U = celda(tapa if k == 't' else n, [0, 1, 1, 0], [0, 0, 1, 1])[[0, 1, 2, 0, 2, 3]].reshape(2, 3, 2)
        if nn@(P.mean(0)-np.array(c)) < 0: T, U = T[:, ::-1], U[:, ::-1]
        m.tri(T, '#ffffff', mat, U)
def planta(b, n, z, r, k=11, semilla=1):                       # cartulinas con la normal de la mata; b: vértices ya hechos
    q = np.random.default_rng(semilla); o = []
    for i in range(k):
        a = i*2.39996; el_ = np.arccos(1-(i+.5)/k*.95); c = np.array([np.cos(a)*np.sin(el_), np.sin(a)*np.sin(el_), np.cos(el_)*.75]); g = c+q.normal(0, .22, 3); g /= np.linalg.norm(g); w = np.cross([0, 0, 1.], g); w = w/np.linalg.norm(w) if np.linalg.norm(w) > .1 else np.array([1., 0, 0]); t = np.cross(g, w); p = np.array([0, 0, z])+c*r*.62; l = r*q.uniform(.62, .80)
        P = np.array([p-w*l+t*l, p+w*l+t*l, p+w*l-t*l, p-w*l-t*l]); v = np.zeros(6, V); j = [0, 1, 2, 0, 2, 3]; v['p'] = P[j]; N = (P-[0, 0, z-r*.5]); N /= np.linalg.norm(N, axis=1, keepdims=True); v['n'][:, :3] = np.round((N[j]*.5+.5)*255); v['n'][:, 3] = np.round(255*np.clip(.55+.5*(P[j, 2]-z+r*.4)/r, .45, 1)); v['c'] = 255; v['uv'] = celda(n, [0, 1, 1, 0], [0, 0, 1, 1])[j]; o.append(v)
    return np.concatenate([b, *o])
def cosas():
    o = {}; ao = lambda p, n: np.clip(.66+.34*p[:, 2]/.5+.0*n[:, 2], 0, 1); hecho = lambda m, ar=35: suelta(m, ao, ar)
    m = Malla(); cajon(m, (0, 0, .30), (.62, .58, .60), 'carton', 'carton'); o['caja'] = hecho(m)
    m = Malla(); manto(m, [0, .05, .84, .92], [.23, .24, .29, .30], 'papelera', 2, 16, (0, 0, .25, 0)); disco(m, .905, .295, 'boca'); o['cubo'] = hecho(m)
    for i, n in enumerate(('geranio', 'lavanda', 'margarita', 'arbusto')):
        m = Malla(); manto(m, [0, .36, .37, .46], [.215, .30, .335, .34], 'barro', 1, 16); disco(m, .425, .32, 'tierra', 14); o['maceta'+('' if i == 0 else str(i+1))] = planta(hecho(m), n, .66, .42, 11, 5+i)
    m = Malla(); NEG = '#22252b'; m.tri(tubo((0, 0, 0), (0, 0, .70), .035, 7), NEG); m.tri(tubo((0, 0, 0), (0, 0, .04), .22, 12, .17), NEG); m.tri(tubo((0, 0, .70), (0, 0, .735), .43, 20), '#b8924a', (0, 0, .5, 0)); disco(m, .738, .43, 'mesa', 22, (0, 0, .35, 0))
    for a in (0, 2.1, 4.2):
        c, s = np.cos(a)*.76, np.sin(a)*.76; k = Malla(); k.tri(tubo((0, 0, .42), (0, 0, .45), .21, 14), '#a8803e'); disco(k, .453, .21, 'asiento', 16)
        for x in (-1, 1): [k.tri(tubo((x*.14, y*.14, .43), (x*.18, y*.17, 0), .016, 5), '#a8803e') for y in (-1, 1)]
        t = np.linspace(-1.05, 1.05, 7); P = np.stack([np.stack([.20*np.cos(t)+.02, .21*np.sin(t), np.full(7, .43)], 1), np.stack([.24*np.cos(t)+.04, .23*np.sin(t), np.full(7, .88)], 1)], 1)
        for j in range(6): T = np.array([[P[j, 0], P[j+1, 0], P[j+1, 1]], [P[j, 0], P[j+1, 1], P[j, 1]]]); U = celda('respaldo', [[j/6, (j+1)/6, (j+1)/6], [j/6, (j+1)/6, j/6]], [[1, 1, 0], [1, 0, 0]]); k.tri(T, '#ffffff', (0, 0, 0, 0), U)
        m.une(k, rotz(a), (c, s, 0))
    o['mesa'] = hecho(m)
    for i, n in enumerate(('naranjas', 'tomates', 'limones')):
        m = Malla(); cajon(m, (0, 0, .43), (.96, .62, .30), 'tabla'); [m.tri(caja(x*.42, y*.25, .14, .06, .06, .28), '#8a5e34') for x in (-1, 1) for y in (-1, 1)]; x, y = np.linspace(-.46, .46, 9), np.linspace(-.29, .29, 7); gx, gy = np.meshgrid(x, y, indexing='ij'); q = np.random.default_rng(i); gz = .53+.10*(1-(gx/.48)**2)*(1-(gy/.31)**2)+q.uniform(-.008, .012, gx.shape); P = np.stack([gx, gy, gz], 2)
        T = rejilla(P); m.tri(T, '#ffffff', (0, 0, .15, 0), celda(n, T[..., 0]/.96*.98+.5, T[..., 1]/.62*.66+.5)); o['fruta'+('' if i == 0 else str(i+1))] = hecho(m, 60)
    return o
def lamina_cosas(im):
    et, k = ndimage.label(ndimage.binary_opening(im[..., 3] > 60, iterations=3)); obj = ndimage.find_objects(et); obj = [q for q in obj if q[0].stop-q[0].start > 250 and q[1].stop-q[1].start > 250]; im = Image.fromarray(im); o = np.zeros((1024, 1024, 4), 'f4'); assert len(obj) == 16, len(obj)
    for f, c in obj:                                           # cada dibujo, a su casilla
        k = int((f.start+f.stop)//1024*4+(c.start+c.stop)//1024); d = 6 if 4 <= k < 8 or 8 < k < 12 else 0; q = np.asarray(im.crop((c.start+d, f.start+d, c.stop-d, f.stop-d))).astype('f4'); q[..., :3] *= q[..., 3:]/255
        w = 250; q = np.stack([np.asarray(Image.fromarray(q[..., i]).resize((w, w), Image.BOX)) for i in range(4)], 2); al = q[..., 3]/255; C = np.zeros((256, 256, 4), 'f4'); C[3:253, 3:253] = q
        al = np.clip(C[..., 3]/255, 0, 1); rgb = sangra(C[..., :3]/np.maximum(al, .02)[..., None], al)
        if k in (4, 5, 6, 7, 9, 10, 11) : al = np.ones_like(al)
        o[k//4*256:k//4*256+256, k % 4*256:k % 4*256+256] = np.concatenate([rgb, np.clip(al*1.15, 0, 1)[..., None]*255], 2)
    Image.fromarray(np.clip(o, 0, 255).astype('u1'), 'RGBA').save(f'{D}/cosas.png')
if __name__ == '__main__':
    from multiprocessing import Pool
    O = sys.argv[1]; lam = {k: np.asarray(Image.open(f'{O}/gente{k}.png').convert('RGBA')) for k in (1, 2, 3)}
    with Pool(4) as p:
        V2 = p.starmap(lee, [(n, lam[GENTE[n][0]]) for n in GENTE]); A = np.zeros((AH, AW, 3), 'f4'); K = np.zeros((AH, AW, 4), 'f4')
        for i, v in enumerate(V2):
            for k in (0, 1): y, x = (i//6*2+k)*CH, i % 6*CW; A[y:y+CH, x:x+CW] = v[k][0]; K[y:y+CH, x:x+CW] = v[k][1]*255
        Image.fromarray(np.clip(A, 0, 255).astype('u1')).save(f'{D}/gente.jpg', quality=90); Image.merge('RGBA', [Image.fromarray(np.clip(K[..., i], 0, 255).astype('u1')).resize((1024, 1024), Image.BOX) for i in range(4)]).save(f'{D}/mascara.png')
        for n, b in zip(GENTE, p.starmap(cuerpo, list(zip(GENTE, V2)))): b.tofile(f'{D}/m_{n}.bin'); print(n, len(b)//3)
    for n, b in cosas().items(): b.tofile(f'{D}/m_{n}.bin'); print(n, len(b)//3)
    lamina_cosas(np.asarray(Image.open(f'{O}/cosas.png').convert('RGBA')))
