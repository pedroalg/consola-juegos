"""Hornea un circuito: relieve, superficies, muros, trazada, decorado, color y sombras -> ../Polvareda/datos/
python3 circuito.py            (1-2 min; necesita numpy, scipy y pillow)"""
import os, sys, numpy as np
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates, zoom
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from malla import *
AQ = os.path.dirname(os.path.abspath(__file__)); D = os.path.join(AQ, '..', 'Polvareda', 'datos')
rng = np.random.default_rng(7)
ANCHO, ALTO = 384, 288         # metros; rejilla de 1 m
MW, MH = 3072, 2304            # mapa de color, 8 px/m
MX, MY = 22, 18                 # margen añadido alrededor (las coordenadas de abajo no lo incluyen)
HW = 6.6                       # medio ancho de pista
BORDE = HW+4.2                 # aquí está el muro
SOL = np.array([-.52, -.50, .69]); SOL /= np.linalg.norm(SOL)
# ---------------------------------------------------------------- trazado
CP = np.array([(84, 214), (150, 216), (214, 214), (272, 209), (314, 184), (312, 144), (272, 126), (232, 142), (194, 160), (158, 142), (162, 106),
               (204, 90), (252, 92), (300, 88), (322, 60), (292, 36), (232, 38), (164, 32), (96, 36), (46, 48), (30, 84), (56, 112), (96, 126), (98, 156), (52, 168), (36, 196)], float)+[MX, MY]
c2 = np.vstack([CP, CP[:1]]); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c2, axis=0), axis=1)**.75)]
cs = CubicSpline(u, c2, bc_type='periodic'); f = cs(np.linspace(0, u[-1], 40001))
sl = np.r_[0, np.cumsum(np.linalg.norm(np.diff(f, axis=0), axis=1))]; L = sl[-1]
N = int(round(L/2))*4; paso = L/N                      # cada ~0,5 m
s = np.arange(N)*paso; P = np.stack([np.interp(s, sl, f[:, i]) for i in (0, 1)], 1)
def per(a): return np.roll(a, -1, 0)-np.roll(a, 1, 0)
T = per(P); T /= np.linalg.norm(T, axis=1)[:, None]; NO = np.stack([-T[:, 1], T[:, 0]], 1)   # NO = a la derecha de la marcha (y sur)
def curv(Q):
    t = per(Q); l = np.linalg.norm(t, axis=1); an = np.unwrap(np.arctan2(t[:, 1], t[:, 0])); d = per(an); d = (d+np.pi) % (2*np.pi)-np.pi
    return gaussian_filter1d(d/l, 5, mode='wrap')
K = curv(P)                                             # >0 gira a la derecha
def S(x, y): return s[np.argmin(((P-[x+MX, y+MY])**2).sum(1))]
# ---------------------------------------------------------------- perfil
h0 = np.zeros(N)
def dif(a): return (s-a+L/2) % L-L/2
def colina(x, y, alt, an): h0[:] += alt*np.exp(-(dif(S(x, y))/an)**2)
colina(292, 36, 2.6, 42); colina(110, 34, 2.8, 40); colina(204, 90, 1.8, 28); colina(194, 160, -1.3, 20); colina(43, 90, -.9, 28); colina(96, 126, 1.6, 26); colina(314, 165, 1.2, 30)
salto = np.zeros(N); saltos = []
def trap(x, pts): return np.interp(x, [p[0] for p in pts], [p[1] for p in pts], left=0, right=0)
def pon(x, y, pts, nombre): a = S(x, y); salto[:] += trap(dif(a), pts); saltos.append((a, nombre))
pon(262, 210, [(-11, 0), (-7, .35), (0, 1.75), (4, 1.75), (13, .3), (16, 0)], 'mesa')
pon(258, 92, [(-7, 0), (0, 1.25), (4, .15), (8, .15), (12, 1.2), (19, 0)], 'doble')
pon(222, 37.5, [(-15, 0), (-9, .5), (0, 2.5), (1.6, 2.3), (4, .3), (13, .3), (16, 2.2), (28, 0)], 'canon')
a0 = S(140, 32)
for i in range(6): salto += .62*np.maximum(0, np.cos(np.clip((dif(a0)+i*6.2)/6.2*np.pi, -np.pi/2, np.pi/2)))
saltos.append((a0, 'baches'))
pon(76, 119, [(-8, 0), (0, 1.5), (3, 1.4), (13, 0)], 'lomo')
salto = gaussian_filter1d(salto, .9/paso*.5, mode='wrap')
peralte = np.clip(gaussian_filter1d(K, 14, mode='wrap')*3.4, -.17, .17)*np.exp(-(salto/.6)**2)
# ---------------------------------------------------------------- relieve
def ruido(h, w, esc, sem):
    r = np.random.default_rng(sem).normal(size=(max(4, int(h/esc)+6), max(4, int(w/esc)+6)))
    yy, xx = np.mgrid[0:h, 0:w]/esc+2
    return map_coordinates(r, [yy, xx], order=3)
arb = cKDTree(P)
def pista(X, Y):
    d, i = arb.query(np.stack([X.ravel(), Y.ravel()], 1), workers=-1); d = d.reshape(X.shape); i = i.reshape(X.shape)
    lat = (X-P[i, 0])*NO[i, 0]+(Y-P[i, 1])*NO[i, 1]
    return np.abs(d), i, lat
ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
Y, X = np.mgrid[0:ALTO+1, 0:ANCHO+1].astype(float)
d, i, lat = pista(X, Y)
n1, n2 = ruido(ALTO+1, ANCHO+1, 26, 1), ruido(ALTO+1, ANCHO+1, 7, 2)
hacia = NO[i, 1]*np.sign(lat)                           # +1: el terreno queda al sur de la pista (delante de la cámara)
alza = gaussian_filter(np.where(hacia > 0, .5, 3.2)+.9*np.clip(-hacia, 0, 1), 5)
fuera = 1.1*n1+.35*n2+alza*ss(d, BORDE, BORDE+12)
bmar = np.minimum.reduce([X, Y, ANCHO-X, ALTO-Y]); norte = ss(-Y, -26, 0)
fuera += 7*norte*(1+.35*n2)+3*ss(-np.minimum(X, ANCHO-X), -16, 0)
mesetas = np.round(fuera/2.3+.25*n2)*2.3; fuera = np.where(fuera > 2.2, fuera*.35+mesetas*.65, fuera)   # estratos de cañón
fuera = gaussian_filter(fuera, .8)
en = h0[i]+salto[i]*(1-ss(d, HW+1.2, HW+3.8))-peralte[i]*np.clip(lat, -HW-2, HW+2)
talud = .55*ss(d, HW-.2, HW+1.8)*(1-.6*ss(d, HW+1.8, HW+4))+.05*n2*ss(d, 2, HW)
H = en+talud; w = ss(d, HW+3.2, HW+11); H = H*(1-w)+fuera*w+.9*ss(d, BORDE-.6, BORDE+2.2)*(1-ss(d, BORDE+3, BORDE+12))
H = H.astype('<f4')
gy, gx = np.gradient(H); NT = np.stack([-gx, -gy, np.ones_like(H)], 2); NT /= np.linalg.norm(NT, axis=2)[:, :, None]
def alt(x, y): return map_coordinates(H, [np.atleast_1d(y), np.atleast_1d(x)], order=1, mode='nearest')
# charcos (elipses alargadas a lo largo de la pista)
CH = []
def charco(x, y, dl, la, lo, an): j = np.argmin(((P-[x+MX, y+MY])**2).sum(1)); q = P[j]+NO[j]*dl; CH.append((q[0], q[1], np.arctan2(T[j, 1], T[j, 0]), lo, an))
charco(192, 160, -2.0, 0, 8.5, 3.6); charco(33, 78, 2.6, 0, 7.5, 3.0); charco(314, 176, 3.4, 0, 5, 2.4); charco(97, 144, -3.2, 0, 5, 2.3)
def agua(X, Y, borde=.12, sem=5):
    m = np.full(X.shape, 9.)
    for x, y, a, lo, an in CH:
        dx, dy = X-x, Y-y; p, q = dx*np.cos(a)+dy*np.sin(a), -dx*np.sin(a)+dy*np.cos(a); th = np.arctan2(q, p)
        m = np.minimum(m, np.hypot(p/lo, q/an)+borde*np.sin(3*th+x)+borde*.7*np.sin(5*th+y))
    return m                                            # <1 dentro
ag = agua(X, Y); H -= (.22*(1-ss(ag, .65, 1.25))).astype('<f4')
# ---------------------------------------------------------------- trazada ideal
o = np.zeros(N); lim = HW-1.9; paso2 = 6
idx = np.arange(0, N, paso2); Pq, Nq = P[idx], NO[idx]; oq = np.zeros(len(idx))
for it in range(9000):
    Q = Pq+Nq*oq[:, None]; q2 = np.roll(Q, 1, 0)+np.roll(Q, -1, 0); q4 = np.roll(Q, 2, 0)+np.roll(Q, -2, 0)
    g = (6*Q-4*q2+q4); g2 = 2*Q-q2
    oq = np.clip(oq-.055*(g*Nq).sum(1)-.004*(g2*Nq).sum(1), -lim, lim)
for x, y, a, lo, an in CH:                              # esquiva el agua
    j = np.argmin(((Pq-[x, y])**2).sum(1)); lado = ((x, y)-Pq[j])@Nq[j]; m = np.exp(-(((np.arange(len(idx))-j+len(idx)/2) % len(idx)-len(idx)/2)*paso*paso2/12)**2)
    oq = oq*(1-m)+m*np.clip(lado-np.sign(lado)*(an+1.9), -lim, lim)
oq = gaussian_filter1d(oq, 2, mode='wrap'); o = np.interp(s, np.r_[s[idx], L], np.r_[oq, oq[0]]); KR = curv(P+NO*o[:, None])
# ---------------------------------------------------------------- decorado
W = Malla(); bloq = []                                  # bloq: círculos con choque (x, y, r)
def libre(x, y, r):
    return arb.query([x, y])[0] > BORDE+r and 3 < x < ANCHO-3 and 3 < y < ALTO-3
def sube(o, x, y, giro=0, esc=1., dz=0, tinte=None): W.une(o, rotz(giro)*esc, (x, y, float(alt(x, y)[0])+dz), tinte)
def roca(sem, color, n=2):
    r = np.random.default_rng(sem); t = ico(n); v = t.reshape(-1, 3); k = r.normal(size=(7, 3)); k /= np.linalg.norm(k, axis=1)[:, None]; c = r.uniform(.55, .95, 7)
    e = np.ones(len(v))
    for a, b in zip(k, c): pr = v@a; e = np.minimum(e, np.where(pr > b, b/np.maximum(pr, 1e-3), 1))
    v = v*e[:, None]*[1.2, 1, .8]; t = v.reshape(-1, 3, 3); z = t[:, :, 2].mean(1); m = Malla()
    est = .82+.18*np.sin(z*14+r.uniform(0, 6)); m.tri(t, np.asarray(hexc(color))*np.clip(est*(.9+.22*z), .5, 1.25)[:, None]); return m
ROCP = [roca(j, c, 1) for j, c in enumerate(('#c8754a', '#b96540', '#d08a5a', '#a95a3c'))]
ROCAS = [roca(j, c) for j, c in enumerate(('#c8754a', '#b96540', '#d08a5a', '#a95a3c'))]
def saguaro(sem):
    r = np.random.default_rng(sem); m = Malla(); alto = r.uniform(3, 4.6); v = '#5f8f4e'
    def col(a, b, ra): 
        m.tri(tubo(a, b, ra, 8, ra*.92), v); m.tri(ico(1)*ra*.95+np.array(b), '#74a55c')
    col((0, 0, -.2), (0, 0, alto), .34)
    for q in range(r.integers(1, 4)):
        a = r.uniform(0, 6.28); z = r.uniform(1.1, alto*.6); l = r.uniform(.8, 1.15); e = np.array([np.cos(a)*l, np.sin(a)*l, 0]); col((0, 0, z), e+[0, 0, z+.12], .2); col(e+[0, 0, z+.1], e+[0, 0, z+r.uniform(.9, 1.7)], .22)
    return m
def mata(sem, c1, c2):
    r = np.random.default_rng(sem); m = Malla(); Tt = []; C = []
    for _ in range(26):
        a = r.uniform(0, 6.28); l = r.uniform(.4, .95); inc = r.uniform(.25, 1.1); w = .07; ba = np.array([np.cos(a), np.sin(a), 0]); pe = np.array([-ba[1], ba[0], 0]); pt = ba*l*np.sin(inc)+[0, 0, l*np.cos(inc)+.1]
        Tt.append([pe*w+ba*.05, -pe*w+ba*.05, pt]); C.append(np.array(hexc(c1))*(1-(q := r.uniform()))+np.array(hexc(c2))*q)
    m.tri(Tt, np.array(C)); return m
def arbusto(sem, c):
    r = np.random.default_rng(sem); m = Malla()
    for _ in range(3): m.tri(ico(1)*r.uniform(.4, .65)*[1, 1, .8]+np.array([r.uniform(-.45, .45), r.uniform(-.45, .45), r.uniform(.2, .5)]), np.array(hexc(c))*r.uniform(.8, 1.2))
    return m
def neumaticos(n, c):
    m = Malla(); t = np.linspace(0, 2*np.pi, 10)
    for k in range(n):
        ph = np.linspace(-.9, 2.6, 4); G = np.array([[((.40+.17*np.cos(p))*np.cos(a), (.40+.17*np.cos(p))*np.sin(a), .22+k*.43+.21*np.sin(p)) for p in ph] for a in t]); m.tri(rejilla(G), '#26262a' if k < n-1 else c)
    return m
PIL3 = {c: neumaticos(2, c) for c in ('#f4f1e8', '#e2392f')}
def bala():
    m = Malla(); m.tri(caja(0, 0, .42, 1.5, .8, .84), '#e3b655')
    for x in (-.35, .35): m.tri(caja(x, 0, .42, .06, .83, .87), '#9c6a2c')
    return m
BALA = bala()
def cartel(uv, ancho=6., alto=1.15, col='#f4f1e8'):
    m = Malla(); u0, v0, u1, v1 = uv
    for yy in (-.05, .05):
        a, b = -ancho/2, ancho/2; q = [(a, yy, .25), (b, yy, .25), (b, yy, .25+alto), (a, yy, .25+alto)]; k = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
        if yy < 0: k = [k[1], k[0], k[3], k[2]]
        m.tri([q[0], q[1], q[2], q[0], q[2], q[3]], '#ffffff', (0, 0, .2, 0), [k[0], k[1], k[2], k[0], k[2], k[3]])
    for x in (-ancho/2+.3, 0, ancho/2-.3): m.tri(tubo((x, -.25, 0), (x, -.06, .25+alto*.9), .05, 5), '#6b5a4a')
    return m
# atlas de rótulos: 8 filas
FA = 8; at = Image.new('RGB', (1024, 1024)); dr = ImageDraw.Draw(at); ttf = os.path.join(AQ, '..', 'Polvareda', 'font', 'baloo2-bold.ttf')
ROT = [('POLVAREDA', '#e2392f', '#fff6df'), ('Aceites BIGOTES', '#1f4fa3', '#ffd23f'), ('GOLAZO RADIO', '#1d7a43', '#ffffff'), ('Neumáticos TOCHO', '#f2b01e', '#2a1d14'), ('ESTRELLAS', '#222a55', '#ffe35a'), ('Taller LA TUERCA', '#e8e2d2', '#c33b22'), None, None]
for k, r in enumerate(ROT):
    y0 = k*128
    if r is None:
        for a in range(0, 1024, 32):
            for b in range(4): dr.rectangle((a, y0+b*32, a+31, y0+b*32+31), fill='#f7f4ec' if (a//32+b) % 2 else '#17181c')
        if k == 6:
            dr.rounded_rectangle((212, y0+8, 812, y0+120), 20, fill='#e2392f'); ft = ImageFont.truetype(ttf, 104); dr.text((512, y0+68), 'META', font=ft, fill='#fff6df', anchor='mm')
        continue
    dr.rectangle((0, y0, 1024, y0+128), fill=r[1]); dr.rectangle((0, y0, 1024, y0+9), fill=r[2]); dr.rectangle((0, y0+119, 1024, y0+128), fill=r[2])
    tam = 104
    while ImageFont.truetype(ttf, tam).getlength(r[0]) > 960: tam -= 4
    dr.text((512, y0+68), r[0], font=ImageFont.truetype(ttf, tam), fill=r[2], anchor='mm')
at.save(os.path.join(D, 'rotulos.png'))
def fila(k): return (0, k/FA+.002, 1, (k+1)/FA-.002)
ZONA = []                                               # sitios ocupados fuera de pista
def ocupa(x, y, r): ZONA.append((x, y, r))
def ocupado(x, y, r): return any((x-a)**2+(y-b)**2 < (r+c)**2 for a, b, c in ZONA)
# protecciones en el borde: neumáticos en el exterior de las curvas, estacas en el resto
KS = gaussian_filter1d(K, 24, mode='wrap'); q = 0.
def borde(ss_, lado, sep=0): j = int(ss_/paso) % N; return P[j]+NO[j]*lado*(BORDE+.55+sep), j
def bien(p): return arb.query(p)[0] > BORDE+.2
for lado in (-1, 1):
    pos = 0.; k = 0
    while pos < L-1:
        p, j = borde(pos, lado); kk = -KS[j]*lado
        if kk > .013:
            if bien(p): sube(PIL3['#e2392f' if (k//2) % 2 else '#f4f1e8'], *p, giro=k)
            pos += 1.16/max(.6, 1+BORDE*abs(KS[j])); k += 1
        else:
            if bien(p):
                m = Malla(); m.tri(tubo((0, 0, -.1), (0, 0, 1.0), .07, 6), '#f4f1e8'); m.tri(tubo((0, 0, .68), (0, 0, 1.03), .085, 6), '#e2392f'); sube(m, *p)
            pos += 5.2
# carteles
def pon_cartel(x, y, lado, k, sep=1.6, n=1):
    a = S(x, y)
    for c in range(n):
        p, j = borde(a+c*6.3, lado, sep); g = np.arctan2(T[j, 1], T[j, 0]); g = g if np.cos(g) >= 0 else g+np.pi
        if arb.query(p)[0] > BORDE+1: sube(cartel(fila((k+c) % 6)), *p, giro=g); ocupa(*p, 4)
pon_cartel(120, 215, -1, 1, n=4); pon_cartel(196, 214, -1, 5, n=3); pon_cartel(284, 35, 1, 0, n=1); pon_cartel(200, 36, 1, 2, n=3); pon_cartel(120, 34, 1, 1, n=2); pon_cartel(270, 92, -1, 3, n=2)
pon_cartel(214, 92, -1, 4, n=2); pon_cartel(222, 147, 1, 0, n=2); pon_cartel(76, 119, -1, 2, n=1)
# arco de meta
META = S(150, 216); j = int(META/paso); c, t, nn = P[j], T[j], NO[j]; g = np.arctan2(t[1], t[0]); zc = float(alt(*c)[0]); arco = Malla(); an = BORDE+.9
for yy in (-an, an):
    for dx in (-.45, .45):
        for dy in (-.4, .4): arco.tri(tubo((dx, yy+dy, -.5), (dx, yy+dy, 6.4), .09, 6), '#d8dce2', (0, 0, .8, 0))
    for z in np.arange(.4, 6.2, 1.15):
        for a, b in (((-.45, -.4), (.45, -.4)), ((.45, -.4), (.45, .4)), ((.45, .4), (-.45, .4)), ((-.45, .4), (-.45, -.4))): arco.tri(tubo((a[0], yy+a[1], z), (b[0], yy+b[1], z+1.1), .05, 4), '#c3c8d0', (0, 0, .8, 0))
arco.tri(caja(0, 0, 6.55, 1.1, 2*an+1.3, .22, .08), '#3a3e46')
for sx in (-1, 1):
    u0, v0, u1, v1 = fila(6); q = [(sx*.57, -an, 5.0), (sx*.57, an, 5.0), (sx*.57, an, 6.7), (sx*.57, -an, 6.7)]; k = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]
    if sx > 0: k = [k[1], k[0], k[3], k[2]]
    arco.tri([q[0], q[1], q[2], q[0], q[2], q[3]], '#fff', (0, 0, .1, 0), [k[0], k[1], k[2], k[0], k[2], k[3]]) if False else arco.tri([q[0], q[1], q[2], q[0], q[2], q[3]], '#ffffff', (0, 0, .1, 0), [k[0], k[1], k[2], k[0], k[2], k[3]])
# cara superior del travesaño: la que más se ve desde la cámara
u0, v0, u1, v1 = fila(6); q = [(-.9, -an, 6.72), (.9, -an, 6.72), (.9, an, 6.72), (-.9, an, 6.72)]; k = [(u0, v1), (u0, v0), (u1, v0), (u1, v1)]
arco.tri([q[0], q[1], q[2], q[0], q[2], q[3]], '#ffffff', (0, 0, .1, 0), [k[0], k[1], k[2], k[0], k[2], k[3]])
W.une(arco, rotz(g), (c[0], c[1], zc)); ocupa(*(c+nn*an), 3); ocupa(*(c-nn*an), 3)
# gradas con público (al norte de la recta de meta, de cara a la pista)
ROPA = ['#e2392f', '#f2b01e', '#2f79d0', '#ffffff', '#38a05a', '#e87bb0', '#7a4fc0', '#2bb5b0', '#f07a28', '#30343c']; PIEL = ['#f0c8a0', '#d9a072', '#a36b44', '#6e452c']
def persona(m, x, y, z, r):
    f_ = r.uniform(); m.tri(caja(x, y, z+.48, .34, .46, .62), ROPA[r.integers(len(ROPA))], (0, 0, 0, .05+f_*.2))
    m.tri(ico(0)*.2+np.array([x, y, z+.98]), PIEL[r.integers(4)], (0, 0, 0, .05+f_*.2)); m.tri(ico(0)[:10]*[.22, .22, .13]+np.array([x, y, z+1.07]), ['#2a1c14', '#5a3a20', '#c9a050', ROPA[r.integers(len(ROPA))]][r.integers(4)], (0, 0, 0, .05+f_*.2))
def grada(largo, filas, sem):
    r = np.random.default_rng(sem); m = Malla()
    for k in range(filas):
        m.tri(caja(0, -k*1.0, .3+k*.35, largo, 1.0, .6+k*.7), '#b9bec6' if k % 2 else '#cdd2d9')
        x = -largo/2+.6
        while x < largo/2-.4:
            if r.uniform() < .86: persona(m, x, -k*1.0, .6+k*.7, r)
            x += r.uniform(.62, .86)
    zt = .6+filas*.7
    for x in np.linspace(-largo/2, largo/2, 5): m.tri(tubo((x, -filas*1.0, 0), (x, -filas*1.0, zt+2.6), .09, 6), '#e8eaee')
    m.tri(np.array([[(-largo/2-.5, -filas-.4, zt+2.7), (largo/2+.5, -filas-.4, zt+2.7), (largo/2+.5, -filas+2.6, zt+2.3)], [(-largo/2-.5, -filas-.4, zt+2.7), (largo/2+.5, -filas+2.6, zt+2.3), (-largo/2-.5, -filas+2.6, zt+2.3)]]), '#e2392f')
    return m
for x, l, k in ((128, 20, 1), (172, 20, 2)):
    p, j = borde(S(x, 215), -1, 4.6); g = np.arctan2(T[j, 1], T[j, 0]); sube(grada(l, 5, k), *p, giro=g, dz=-.6); ocupa(p[0], p[1]-3, 13)
def corrillo(x, y, lado, n, sem):
    r = np.random.default_rng(sem); a = S(x, y)
    for _ in range(n):
        p, j = borde(a+r.uniform(-9, 9), lado, r.uniform(2.6, 5.5))
        if arb.query(p)[0] > BORDE+1.6: m = Malla(); persona(m, 0, 0, 0, r); sube(m, *p, giro=r.uniform(0, 6.28)); ocupa(*p, .8)
corrillo(222, 37, 1, 26, 3); corrillo(262, 210, -1, 22, 4); corrillo(140, 32, 1, 16, 5); corrillo(318, 160, -1, 14, 6); corrillo(76, 119, -1, 16, 7); corrillo(258, 92, 1, 18, 8); corrillo(30, 84, -1, 10, 9)
# carpas, banderas, molino, caravana
def carpa(c1, c2):
    m = Malla(); a = 1.9
    for x in (-a, a):
        for y in (-a, a): m.tri(tubo((x, y, 0), (x, y, 2.2), .05, 5), '#e8eaee')
    top = np.array([0, 0, 3.3]); e = [np.array(p+(2.2,)) for p in ((-a, -a), (0, -a), (a, -a), (a, 0), (a, a), (0, a), (-a, a), (-a, 0))]
    for k in range(8): m.tri([e[k], e[(k+1) % 8], top], c1 if k % 2 else c2); lo_ = [0, 0, -.35]; m.tri([e[k], e[(k+1) % 8], e[(k+1) % 8]+lo_, e[k], e[(k+1) % 8]+lo_, e[k]+lo_], c1 if k % 2 else c2)
    return m
def bandera(c):
    m = Malla(); m.tri(tubo((0, 0, -.2), (0, 0, 5.2), .05, 5), '#eceef2'); G = np.array([[(x, .16*np.sin(x*3.2), z) for z in (3.7, 5.1)] for x in np.linspace(.05, 1.9, 8)]); m.tri(rejilla(G), c, (0, 0, 0, .3)); return m
def molino():
    m = Malla()
    for a in range(4):
        x, y = [(1, 1), (1, -1), (-1, -1), (-1, 1)][a]; x2, y2 = [(1, 1), (1, -1), (-1, -1), (-1, 1)][(a+1) % 4]; m.tri(tubo((x*1.5, y*1.5, -.4), (x*.3, y*.3, 8.5), .1, 5), '#8a5a3c')
        for z in (1.5, 3.6, 5.7):
            k, k2 = 1.5-1.2*(z+.4)/8.9, 1.5-1.2*(z+2.3)/8.9; m.tri(tubo((x*k, y*k, z), (x2*k2, y2*k2, z+1.9), .05, 4), '#9c6a48')
    for a in np.linspace(0, 2*np.pi, 14, endpoint=False):
        r1, r2, w_ = .4, 2.3, .20; q = [(np.cos(a-w_*.6)*r1, .8, 8.7+np.sin(a-w_*.6)*r1), (np.cos(a-w_)*r2, .8, 8.7+np.sin(a-w_)*r2), (np.cos(a+w_*.6)*r2, .95, 8.7+np.sin(a+w_*.6)*r2), (np.cos(a+w_*.6)*r1, .9, 8.7+np.sin(a+w_*.6)*r1)]
        m.tri([q[0], q[1], q[2], q[0], q[2], q[3]], '#dfe3e8', (0, 0, .6, 0))
    m.tri([(0, -.5, 8.7), (0, -2.9, 9.5), (0, -2.9, 7.9)], '#e2392f'); m.tri(tubo((0, -2.4, 8.7), (0, .8, 8.7), .09, 6), '#8d949e'); return m
def caravana(c):
    m = Malla(); m.tri(np.concatenate(loft([anillo(x, 1.15, 1.05, .5, z, .3) for x, z in ((-2.8, 2.5), (-2.5, 2.9), (2.2, 2.9), (2.8, 2.3))])), '#f3efe4', (0, 0, .4, 0)); m.tri(caja(0, 0, 1.15, 5.3, 2.36, .4, .05), c)
    m.tri(caja(-.4, 0, 2.1, 3.2, 2.33, .6, .05), CR, (0, 0, 1, 0)); m.tri(caja(-.8, 0, 3.0, 1.2, .9, .25, .08), '#c9ced6')
    for x in (-1.6, 1.6):
        for y in (-1.05, 1.05): m.tri(tubo((x, y-.14, .42), (x, y+.14, .42), .42, 12), '#232326')
    return m
CR = '#1c2b38'
for x, y, o_, g in ((206, 187, carpa('#e2392f', '#fff6df'), .2), (213, 188, carpa('#1f4fa3', '#fff6df'), .1), (199, 189, carpa('#f2b01e', '#fff6df'), -.1), (228, 185, caravana('#e2392f'), .3), (238, 181, caravana('#2f79d0'), .1), (250, 177, caravana('#38a05a'), -.2),
                   (250, 63, molino(), .5), (120, 78, molino(), -.3), (90, 188, carpa('#38a05a', '#fff6df'), 0), (99, 187, caravana('#f2b01e'), 0)):
    x += MX; y += MY
    if libre(x, y, 3) and not ocupado(x, y, 2): sube(o_, x, y, g); ocupa(x, y, 4)
    else: print('no cabe', x, y)
for k, x in enumerate(np.linspace(100, 250, 14)):
    p, j = borde(S(x, 214), 1, 1.4); sube(bandera(ROPA[k % 7]), *p)
for k in range(8):
    p, j = borde(S(222, 37)+(k-4)*6, 1, 6.5); 
    if arb.query(p)[0] > BORDE+2: sube(bandera(ROPA[(k*3) % 7]), *p)
for a_, nom in saltos:
    for lado in (-1, 1):
        for q_, c_ in ((-1.2, '#ffd23f'), (.4, '#ffd23f')):
            p, j = borde(a_+q_*2, lado, -2.6); m = Malla(); m.tri(tubo((0, 0, -.2), (0, 0, 1.9), .06, 5), '#30343c'); m.tri(caja(0, 0, 1.55, .12, .7, .8), c_); m.tri(caja(0, 0, 1.55, .14, .2, .5), '#26242a'); sube(m, *p, giro=np.arctan2(T[j, 1], T[j, 0]))
# rocas, cactus y matas al azar
SAG = [saguaro(j) for j in range(5)]; MAT = [mata(j, '#b7a04e', '#8c9a4a') for j in range(4)]+[mata(j+9, '#d8b765', '#c79a4c') for j in range(3)]; ARB = [arbusto(j, c) for j, c in enumerate(('#7d9150', '#8f9a55', '#6c8a52', '#a08a4c'))]
def reparte(n, r, fn, minimo=0, maximo=99):
    k = 0
    for _ in range(n*30):
        x, y = rng.uniform(4, ANCHO-4), rng.uniform(4, ALTO-4); dd = arb.query([x, y])[0]
        if BORDE+r+minimo < dd < BORDE+maximo and not ocupado(x, y, r): fn(x, y); ocupa(x, y, r*.8); k += 1
        if k >= n: break
reparte(42, 2.2, lambda x, y: sube(ROCAS[rng.integers(4)], x, y, rng.uniform(0, 6), rng.uniform(1.3, 2.9), .1), 1.5)
reparte(120, 1.0, lambda x, y: sube(ROCP[rng.integers(4)], x, y, rng.uniform(0, 6), rng.uniform(.4, 1.0)), .3)
reparte(75, 1.2, lambda x, y: sube(SAG[rng.integers(5)], x, y, rng.uniform(0, 6), rng.uniform(.8, 1.15), tinte=rng.uniform(.88, 1.1)), .6)
reparte(130, .9, lambda x, y: sube(ARB[rng.integers(4)], x, y, rng.uniform(0, 6), rng.uniform(.7, 1.5), tinte=rng.uniform(.85, 1.12)), .2)
reparte(900, .5, lambda x, y: sube(MAT[rng.integers(7)], x, y, rng.uniform(0, 6), rng.uniform(.6, 1.15), tinte=rng.uniform(.85, 1.12)), -.2)
for x, y, l_ in ((300, 128, 1), (172, 126, -1), (30, 100, 1), (306, 78, 1)):   # balas de paja
    a = S(x, y)
    for k in range(5):
        p, j = borde(a+k*1.8, l_, .9)
        if arb.query(p)[0] > BORDE+1: sube(BALA, *p, giro=np.arctan2(T[j, 1], T[j, 0]))
b = W.buf(35); tr = b.reshape(-1, 3); cen = tr['p'].mean(1); C = 32
ce = np.clip(cen[:, 0]//C, 0, ANCHO//C-1).astype(int)+np.clip(cen[:, 1]//C, 0, ALTO//C-1).astype(int)*(ANCHO//C); orden = np.argsort(ce, kind='stable'); tr = tr[orden]; ce = ce[orden]
tr.tofile(os.path.join(D, 'decorado.bin')); print('decorado', len(tr), 'triángulos')
losas = [(int(np.searchsorted(ce, k)), int(np.searchsorted(ce, k, 'right'))) for k in range((ANCHO//C)*(ALTO//C))]
# ---------------------------------------------------------------- terreno: losas de 32 x 32 celdas
gy, gx = np.gradient(H); NT = np.stack([-gx, -gy, np.ones_like(H)], 2); NT /= np.linalg.norm(NT, axis=2)[:, :, None]
VT = np.dtype([('p', '<f4', 3), ('n', 'u1', 4)]); G = np.zeros(H.shape, VT); G['p'] = np.stack([X, Y, H], 2); G['n'][:, :, :3] = np.round((NT*.5+.5)*255); G['n'][:, :, 3] = 255
with open(os.path.join(D, 'terreno.bin'), 'wb') as fo:
    for a in range(ALTO//C):
        for e in range(ANCHO//C): fo.write(G[a*C:a*C+C+1, e*C:e*C+C+1].tobytes())
muro = (BORDE-d).astype('<f4')
H.tofile(os.path.join(D, 'alturas.bin')); np.round(np.clip(muro, -8, 8)*15+127).astype('u1').tofile(os.path.join(D, 'muro.bin'))
sup = np.where(ag < 1.0, 2, np.where(d > HW+.4, 1, 0)).astype('u1'); sup.tofile(os.path.join(D, 'suelo.bin'))
# ---------------------------------------------------------------- mapa de color y de luz
esc = MW/ANCHO; Yp, Xp = (np.mgrid[0:MH, 0:MW]+.5)/esc
Dp = np.zeros((MH, MW), 'f4'); Ip = np.zeros((MH, MW), 'i4'); Lp = np.zeros((MH, MW), 'f4')
for a in range(0, MH, 256): Dp[a:a+256], Ip[a:a+256], Lp[a:a+256] = pista(Xp[a:a+256], Yp[a:a+256])
def rp(e, sem): return ruido(MH, MW, e*esc, sem).astype('f4')
r40, r12, r4, r1, r03 = rp(38, 11), rp(11, 12), rp(3.4, 13), rp(.9, 14), rp(.3, 15)
def mz(A, B_, k): return A*(1-k[..., None])+B_*k[..., None]
col = lambda h: np.array(hexc(h), 'f4')
suelo = mz(np.broadcast_to(col('#bd7748'), (MH, MW, 3)), col('#cf9560'), np.clip(.5+.45*r12+.2*r4, 0, 1)); suelo = mz(suelo, col('#b8733f'), np.clip(.35*r40+.3*r4-.05, 0, .7)); suelo = mz(suelo, col('#9c9450'), np.clip(.55*r12-.35*r40+.35*r1-.35, 0, .55))
Hp = zoom(H, (MH/(ALTO+1), MW/(ANCHO+1)), order=1); gy, gx = np.gradient(gaussian_filter(Hp, 2)); pend = np.hypot(gx, gy)*esc
roc = np.clip((pend-.55)/.5, 0, 1)*(Dp > BORDE); estr = .5+.5*np.sin(Hp*5+r4*.8); suelo = mz(suelo, mz(np.broadcast_to(col('#a4552f'), (MH, MW, 3)), col('#cf8152'), estr), roc)
tierra = mz(np.broadcast_to(col('#cfa27a'), (MH, MW, 3)), col('#b98a62'), np.clip(.5+.35*r4+.12*r1, 0, 1))
sp = Ip*paso+(Xp-P[Ip, 0])*T[Ip, 0]+(Yp-P[Ip, 1])*T[Ip, 1]
# roderas a lo largo de la trazada
ro = np.zeros((MH, MW), 'f4'); of = o[Ip]
for k, (dl, a_, fu_) in enumerate(((0, .85, .5), (-2.6, .5, .35), (2.4, .5, .35), (-4.6, .3, .2), (4.4, .3, .2))):
    v_ = np.sin(sp/L*2*np.pi*(5+k)+k)*.7
    for e in (-.95, .95): ro = np.maximum(ro, fu_*np.exp(-((Lp-of-dl*(1-abs(of)/9)-v_-e)/(a_*.42))**2))
ro *= np.clip(.75+.3*r1+.25*r4, 0, 1.2); tierra = mz(tierra, col('#7d5233'), np.clip(ro, 0, .8)); tierra = mz(tierra, col('#e6c8a0'), np.clip(np.exp(-((Dp-HW+.7)/.8)**2)*.5*(1+.5*r1), 0, .7))
# rampas de los saltos: tierra más clara y canto marcado
sj = salto[Ip]; dsj = np.gradient(salto, paso)[Ip]; tierra = mz(tierra, col('#eccb9c'), np.clip(dsj*2.2, 0, .6)); tierra = mz(tierra, col('#84583a'), np.clip(-dsj*1.8, 0, .62))
cal = np.zeros((MH, MW), 'f4')
for a_, nom in saltos:
    if nom == 'baches': continue
    for b_ in ((-1.0, .55), (-3.4, .5), (-5.4, .45)) if nom != 'lomo' else ((-1.0, .5), (-3.4, .45)):
        ds = (sp-a_-b_[0]+np.abs(Lp)*.42-1.0+L/2) % L-L/2; cal = np.maximum(cal, b_[1]*np.clip((.42-np.abs(ds))*5, 0, 1)*(np.abs(Lp) < HW-1.2)*(np.abs(Lp) > .0))
    if nom == 'doble': pass
cal *= np.clip(.95+.25*r1+.25*r03, 0, 1.15); tierra = mz(tierra, col('#fbf4e6'), np.clip(cal*1.45, 0, .85))
bd = Dp+.35*r1+.25*r03; col_ = mz(tierra, suelo, ss(bd, HW-.1, HW+1.1).astype('f4')); col_ *= (1+.045*r03+.015*r1)[..., None]
agp = agua(Xp, Yp)+.05*r1; barro = 1-ss(agp, 1.0, 1.55); col_ = mz(col_, col('#7a5233'), (barro*.85).astype('f4'))
mj = np.abs((sp-META+L/2) % L-L/2); da = (np.floor((sp-META)/.75)+np.floor(Lp/.75)) % 2; lin = (mj < 1.5) & (Dp < HW+.3); col_[lin] = col_[lin]*.25+np.where(da[lin][:, None] > 0, col('#f4efe2'), col('#26242a'))*.75
# cajones de salida
SAL = []
for k in range(6):
    b_ = 7+k*5.2; la = -2.7 if k % 2 == 0 else 2.7; SAL.append((b_, la)); ds = (sp-(META-b_)+L/2) % L-L/2
    m_ = ((np.abs(ds-2.7) < .13) & (np.abs(Lp-la) < 1.7)) | ((np.abs(np.abs(Lp-la)-1.7) < .12) & (ds < 2.7) & (ds > 1.2)); col_[m_] = col_[m_]*.3+.7*col('#f4efe2')
# sombras: relieve por marcha y decorado proyectado triángulo a triángulo
sh = np.ones((MH//2, MW//2), 'f4'); h2 = zoom(Hp, .5, order=1); e2 = esc/2; hh = np.hypot(SOL[0], SOL[1]); tz = SOL[2]/hh; yy, xx = np.mgrid[0:MH//2, 0:MW//2].astype('f4')
for k in np.arange(1.5, 60, 1.5): sh = np.minimum(sh, np.clip(1-(map_coordinates(h2, [yy+SOL[1]/hh*k, xx+SOL[0]/hh*k], order=1, mode='nearest')-h2-k/e2*tz)/.25, 0, 1))
im = Image.new('L', (MW, MH), 255); dw = ImageDraw.Draw(im); pp = tr['p'].astype(float); zs = map_coordinates(H, [pp[:, :, 1].ravel(), pp[:, :, 0].ravel()], order=1, mode='nearest').reshape(-1, 3)
for _ in range(2):
    al = np.maximum(pp[:, :, 2]-zs, 0); qx = pp[:, :, 0]-SOL[0]/SOL[2]*al; qy = pp[:, :, 1]-SOL[1]/SOL[2]*al; zs = map_coordinates(H, [qy.ravel(), qx.ravel()], order=1, mode='nearest').reshape(-1, 3)
Q = np.stack([qx, qy], 2)*esc
for t_ in Q: dw.polygon([tuple(v) for v in t_], fill=0)
sd = np.asarray(im.filter(ImageFilter.GaussianBlur(1.6)), 'f4')/255; sombra = np.minimum(sd, zoom(sh, 2, order=1))
# oclusión ambiental: huecos del relieve y contacto con objetos
ao = np.clip(1-.09*np.clip(gaussian_filter(Hp, 22)-Hp, -2, 4), .55, 1.08); im2 = Image.new('L', (MW, MH), 255); dw = ImageDraw.Draw(im2); baj = (pp[:, :, 2]-map_coordinates(H, [pp[:, :, 1].ravel(), pp[:, :, 0].ravel()], order=1).reshape(-1, 3)).min(1) < .8
for t_ in (pp[baj][:, :, :2]*esc): dw.polygon([tuple(v) for v in t_], fill=0)
ao *= .55+.45*np.asarray(im2.filter(ImageFilter.GaussianBlur(5)), 'f4')/255
img = Image.fromarray((np.clip(col_, 0, 1)*255).astype('u1')); img.save(os.path.join(D, 'color.jpg'), quality=88, subsampling=0)
luz = np.stack([sombra, np.clip(ao, 0, 1), 1-ss(agp, .86, 1.04)], 2); Image.fromarray((luz*255).astype('u1')).resize((MW//2, MH//2), Image.BOX).save(os.path.join(D, 'luz.png'))
# textura de grano (se repite cada 6 m)
def teja(n, e, sem): return gaussian_filter(np.random.default_rng(sem).normal(size=(n, n)), e, mode='wrap')
n = 512; g_ = sum(a*(lambda q: q/q.std())(teja(n, e, k)) for k, (e, a) in enumerate(((.8, .17), (2, .10), (7, .05), (20, .03)))); r = np.random.default_rng(3); pi = Image.new('F', (n, n), 0); dp = ImageDraw.Draw(pi)
for _ in range(900):
    x, y, ra, v_ = r.uniform(0, n), r.uniform(0, n), r.choice([1.5, 2, 2.5, 3, 4, 6]), r.uniform(-.1, .28)
    for ax in (-n, 0, n):
        for ay in (-n, 0, n): dp.ellipse((x+ax-ra+1.5, y+ay-ra+1.5, x+ax+ra+1.5, y+ay+ra+1.5), fill=-.32); dp.ellipse((x+ax-ra, y+ay-ra*.8, x+ax+ra, y+ay+ra*.8), fill=v_)
g_ = g_+gaussian_filter(np.asarray(pi), .7, mode='wrap'); Image.fromarray(np.clip(127+g_*110, 0, 255).astype('u1')).save(os.path.join(D, 'grano.png'))
q = teja(256, 6, 8); gy, gx = np.gradient(q/q.std()); k = 2.2; Image.fromarray(np.stack([np.clip(127+gx*k*127, 0, 255), np.clip(127+gy*k*127, 0, 255), np.full_like(gx, 255)], 2).astype('u1')).save(os.path.join(D, 'ondas.png'))
# ---------------------------------------------------------------- datos para el juego
M = 4; F = lambda v: '%.3f' % v
with open(os.path.join(D, 'circuito.lua'), 'w') as fo:
    fo.write('-- generado por Polvareda-herramientas/circuito.py\nreturn {nombre="Cañón del Coyote", ancho=%d, alto=%d, losa=%d, L=%s, medio=%s, borde=%s, meta=%s, sol={%s},\n' % (ANCHO, ALTO, C, F(L), HW, F(BORDE), F(META), ','.join(map(F, SOL))))
    fo.write('salida={%s},\n' % ','.join('{%s,%s}' % (F(a), F(b_)) for a, b_ in SAL)); fo.write('saltos={%s},\n' % ','.join('{%s,"%s"}' % (F(a), b_) for a, b_ in saltos)); fo.write('losas={%s},\n' % ','.join('{%d,%d}' % l_ for l_ in losas))
    fo.write('-- x, y, desvío de la trazada, curvatura de la trazada\npuntos={\n'); [fo.write('%s,%s,%s,%.5f,\n' % (F(P[j, 0]), F(P[j, 1]), F(o[j]), KR[j])) for j in range(0, N, M)]; fo.write('}}\n')
print('L', L, 'n', N//M, 'k max', np.abs(K).max(), np.abs(KR).max()); np.savez('/tmp/pista.npz', P=P)
img.resize((1408, 1024)).save('/tmp/color.png')
vis = Image.fromarray((np.clip(col_*(0.45+.65*sombra[..., None])*ao[..., None], 0, 1)*255).astype('u1')).resize((1408, 1024)); vis.save('/tmp/vis.png')
