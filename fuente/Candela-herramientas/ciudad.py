"""Candela, la ciudad: genera ../Candela/datos/ciudad.bin (edificios y mobiliario por trozos), suelo_*.bin, luz.png y plano.lua.
x este, y sur, z arriba, en metros. Las calles son una cuadrícula irregular (X, Y) con algunos tramos quitados.
Vértice: pos 3f · normal 4B (w = oclusión) · color 4B (a = sol 0..1) · uv 2f (u < 0: sin textura) = 28 bytes."""
import os, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from malla import *
from texturas import CEL
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Candela', 'datos')
F = np.dtype([('p', '<f4', 3), ('n', 'u1', 4), ('c', 'u1', 4), ('uv', '<f4', 2)])
R = np.random.default_rng(21)
# El centro de Madrid, enderezado en cuadrícula. Calles de oeste a este: Cuesta de la Vega, Bailén, Preciados y Carretas, Montera y Sevilla,
# paseo del Prado, Alfonso XII, Menéndez Pelayo y Doctor Esquerdo. De norte a sur: Gran Vía, Arenal y Alcalá, Mayor y San Jerónimo, Atocha, las Rondas y el paseo del río.
X = [30, 96, 162, 234, 300, 372, 438, 510]; Y = [30, 90, 150, 210, 270, 324]
HR, AC, Z = 6.2, 3.2, .15                                     # media calzada, ancho de acera y altura del bordillo
QUITA_V = {(4, 4)}                                             # tramo vertical x=X[i] entre Y[j] e Y[j+1] que no existe
QUITA_H = {(2, 2), (5, 1), (5, 2)}                                             # tramo horizontal y=Y[j] entre X[i] y X[i+1]
SOL = np.array([.46, .42, .78]); SOL /= np.linalg.norm(SOL)
COSTA, PLAYA = Y[-1]+HR+9.8, -999.; EX0, EY0, EX1, EY1 = -40, -44, X[-1]+90, Y[-1]+76; BUS = [0, 0]                                        # borde del paseo; a la derecha de PLAYA hay arena, a la izquierda muelle
u = lambda a, b: R.uniform(a, b)
elige = lambda l: l[R.integers(len(l))]

# Noche: lo que se enciende. A u se le suma 2·turno (0..7): dibujo.lua enciende la celda si turno < Mu.prende; las tiendas llevan 0
RN = np.random.default_rng(77); focos, charcoluz, fuentes = [], [], []      # farolas (x, y, z) y claros de luz en el suelo (x, y, radio, fuerza)
VENTANAS = set('verde azul madera persiana balcon arco moderna oficina bajo ladrillov ventanuco puertacasa vceleste vreja volivo vbalcon vcristal pverde proja'.split())
ATLAS = np.array([2048, 4096.]); RT = np.random.default_rng(55)
# qué rótulos le van a cada tienda
ROT = {'tienda': [0], 'cafe': [1, 3], 'tienda2': [3, 11, 5], 'flores': [14], 'pescaderia': [9], 'libros': [8], 'barberia': [7], 'moda': [15, 13], 'heladeria': [10], 'fruteria': [12], 'taberna': [1], 'cierre': [2], 'portal2': [4, 5]}
TIENDAS = [t for t in ROT if t not in ('cierre', 'portal2')]

# Geometría ------------------------------------------------------------------------------
class Trozo:
    def __init__(s): s.v = []; s.h = []
    def quad(s, P, cel=None, col=(1, 1, 1), n=None, uv=(0, 0, 1, 1), ao=None):
        """P: arriba-izq, arriba-der, abajo-der, abajo-izq, visto de frente"""
        P = np.asarray(P, float); q = np.cross(P[1]-P[0], P[3]-P[0]) if n is None else np.asarray(n, float); q = q/max(1e-9, np.linalg.norm(q))
        if cel is None: U = np.full((4, 2), -1.)
        elif cel[0] == 'm' and cel[1:].isdigit(): b = 2560+int(cel[1:])*384; U = np.array([(4+2040*uv[0], b+4+376*uv[1]), (4+2040*uv[2], b+4+376*uv[1]), (4+2040*uv[2], b+4+376*uv[3]), (4+2040*uv[0], b+4+376*uv[3])])/ATLAS
        elif cel[0] == 'r' and cel[1:].isdigit(): k = int(cel[1:]); a, b = k % 4*512, 1024+k//4*128; U = np.array([(a+4, b+4), (a+508, b+4), (a+508, b+124), (a+4, b+124)])/ATLAS
        else:
            i = CEL[cel]; a, b = i % 8*256+6, i//8*256+6; w = 244; U = (np.array([a, b])+np.array([(uv[0], uv[1]), (uv[2], uv[1]), (uv[2], uv[3]), (uv[0], uv[3])])*w)/ATLAS
        if cel in VENTANAS: U = U+[2*int(RN.integers(1, 8)), 0]
        o = np.zeros(6, F); k = [0, 1, 2, 0, 2, 3]; o['p'] = P[k]; o['n'][:, :3] = np.round((q*.5+.5)*255); a = np.clip(.58+.42*P[:, 2]/3.2, .5, 1) if ao is None else np.broadcast_to(ao, 4)
        o['n'][:, 3] = np.round(a[k]*255); o['c'][:, :3] = np.round(np.clip(np.asarray(hexc(col)), 0, 1)*255); o['c'][:, 3] = 255; o['uv'] = U[k]; s.v.append(o)
    def caja(s, x0, y0, z0, x1, y1, z1, col, cel=None, lados='NSEOT', ao=None):
        q = {'S': [(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], 'N': [(x1, y0, z1), (x0, y0, z1), (x0, y0, z0), (x1, y0, z0)],
             'E': [(x1, y1, z1), (x1, y0, z1), (x1, y0, z0), (x1, y1, z0)], 'O': [(x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (x0, y0, z0)], 'T': [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
        for l in lados: s.quad(q[l], cel, col, NOR[l], ao=ao)
    def pon(s, proto, x, y, z=0., a=0., e=1., tinte=None):
        if isinstance(proto, Planta):
            s.pon(proto.duro, x, y, z, a, e); q = Trozo(); q.pon(proto.hojas, x, y, z, a, e, tinte); s.h += q.v; return
        o = proto.copy(); c, q = np.cos(a), np.sin(a); M = np.array([[c, -q, 0], [q, c, 0], [0, 0, 1]]); e = np.broadcast_to(np.asarray(e, float), 3)
        o['p'] = (proto['p']*e)@M.T+[x, y, z]; n = (proto['n'][:, :3]/127.5-1)@M.T; o['n'][:, :3] = np.round((n*.5+.5)*255)
        if proto is FA: focos.append((x+1.45*c, y+1.45*q, z+5.3)); charcoluz.append((x+1.45*c, y+1.45*q, 5.2, 1.))
        if tinte is not None: o['c'][:, :3] = np.clip(proto['c'][:, :3]*np.asarray(tinte), 0, 255)
        s.v.append(o)
    def fin(s): return np.concatenate(s.v) if s.v else np.zeros(0, F)
NOR = {'N': (0, -1, 0), 'S': (0, 1, 0), 'E': (1, 0, 0), 'O': (-1, 0, 0), 'T': (0, 0, 1)}
# los árboles y las palmeras son una Planta: la parte maciza va en ciudad.bin y las hojas recortadas en hojas.bin
class Planta:
    def __init__(s, duro, hojas): s.duro, s.hojas = duro, hojas
def naipe(c, t, w, n, cel, col, ao=1., uv=(0, 0, 1, 1)):       # cartulina con hojas; cel: 0 plátano, 1 naranjo, 2 palma, 3 buganvilla
    c, t, w = (np.asarray(v, float) for v in (c, t, w)); P = np.array([c-w+t, c+w+t, c+w-t, c-w-t]); U = (np.array([cel % 2, cel//2])+np.array([(uv[0], uv[1]), (uv[2], uv[1]), (uv[2], uv[3]), (uv[0], uv[3])])*.984+.008)/2
    k = [0, 1, 2, 0, 2, 3]; o = np.zeros(6, F); o['p'] = P[k]; n = np.broadcast_to(np.asarray(n, float), (4, 3)); n = n/np.linalg.norm(n, axis=1, keepdims=True); o['n'][:, :3] = np.round((n[k]*.5+.5)*255); o['n'][:, 3] = np.round(255*np.broadcast_to(ao, 4)[k]); o['c'][:, :3] = np.round(np.clip(np.asarray(col)/1.4, 0, 1)*255); o['c'][:, 3] = 255; o['uv'] = U[k]; return o
def proto(m, ao=None, arista=40):
    b = m.buf(arista, ao); o = np.zeros(len(b), F)
    for k in ('p', 'n', 'c', 'uv'): o[k] = b[k]
    return o

# Prototipos ------------------------------------------------------------------------------
def arbol(k):
    """tronco con ramas, unas bolas oscuras por dentro y cartulinas de hojas por fuera, con la normal de la copa para que la luz sea suave"""
    q = np.random.default_rng(100+k); m = Malla(); h = q.uniform(2.0, 2.6); cel = 0                                                    # plátanos de sombra: en Madrid no hay naranjos por la calle
    m.tri(tubo((0, 0, 0), (.06, 0, h*.8), .17, 7, .12), '#6b4a30')
    for i in range(4): a = i*1.6+q.uniform(0, .5); m.tri(tubo((.06, 0, h*.72), (np.cos(a)*.7, np.sin(a)*.7, h+.7), .08, 5, .04), '#5c3f2a')
    tono = np.array([(1.12, 1.12, 1.05), (1.15, 1.15, 1.1), (1.38, 1.18, .85), (1.0, 1.05, 1.05), (1.6, 1.12, .6)][k]); B = []
    for i in range(9): a = i*2.4; d = 0 if i == 0 else q.uniform(.75, 1.15); r = 1.15 if i == 0 else q.uniform(.55, .85); B.append((np.cos(a)*d, np.sin(a)*d, h+1.2+(.55 if i == 0 else q.uniform(-.35, .4)), r))
    for x, y, z, r in B: m.tri(ico(0 if r < 1 else 1)*np.array([r, r, r*.85])*.80+np.array([x, y, z]), '#2c4218')
    duro = proto(m, lambda p, n: np.clip(.40+.30*(p[:, 2]-h)/1.6+.22*n[:, 2], .3, 1), 80); H = []; cen = np.array([0, 0, h+1.0])
    for x, y, z, r in B:
        N = int(15*r*r)+7
        for i in range(N):
            v = 1-(i+.5)/N*1.45; a = i*2.39996+q.uniform(-.3, .3); n = np.array([np.cos(a)*np.sqrt(max(0, 1-v*v)), np.sin(a)*np.sqrt(max(0, 1-v*v)), v]); p = np.array([x, y, z])+n*np.array([r, r, r*.85])*.92
            if any(np.linalg.norm((p-b[:3])/[1, 1, .85]) < b[3]*.72 for b in B): continue
            g = n+q.normal(0, .30, 3); g /= np.linalg.norm(g); t = np.cross(g, q.normal(size=3)); t /= np.linalg.norm(t); w = np.cross(g, t); l = q.uniform(.46, .68)
            N4 = [((p+sx*w*l+sy*t*l)-cen)*[1, 1, 1.15]/2.0+n*.6+[0, 0, .25] for sx, sy in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
            H.append(naipe(p, t*l, w*l, N4, cel, tono*q.uniform(.80, 1.12)*np.array([q.uniform(.94, 1.08), 1, 1]), np.clip(.58+.32*(p[2]-h)/1.9+.10*n[2], .4, 1)))
    return Planta(duro, np.concatenate(H))
def palmera(k):
    q = np.random.default_rng(200+k); m = Malla(); h = q.uniform(5.2, 6.8); L = q.uniform(-.5, .5)
    P = [np.array([L*(t**2), 0, h*t]) for t in np.linspace(0, 1, 9)]
    for i in range(8): m.tri(tubo(P[i], P[i+1], .20-.012*i, 8, .165-.010*i), '#8f7354' if i % 2 else '#7c6248')
    c = P[-1]; m.tri(ico(1)*[.26, .26, .34]+c, '#6a5a2a'); H = []; n = 17
    for i in range(n):
        a = i*2.39996+q.uniform(-.15, .15); alto = 1-i/n; l = q.uniform(2.5, 3.0)*(.80+.25*(1-alto)); d = np.array([np.cos(a), np.sin(a), 0]); w = np.array([-d[1], d[0], 0]); S = []
        for t in np.linspace(0, 1, 5): S.append(c+d*l*(t-.10*t*t)+np.array([0, 0, .10+(.35+.75*alto)*np.sin(t*2.2)-(1.9-1.1*alto)*t**2.1]))
        for j in range(4):
            u0, u1 = 1-j/4, 1-(j+1)/4; A, B_ = S[j], S[j+1]; eje = (B_-A)/np.linalg.norm(B_-A); up = np.cross(eje, w); up = up if up[2] > 0 else -up
            for s_ in (-1, 1):                                 # dos mitades dobladas en uve
                an = .62; e0, e1 = w*s_*an-up*an*.38, w*s_*an-up*an*.38; o = np.zeros(6, F); Q = np.array([A, B_, B_+e1, A+e0]); U = (np.array([0, 1])+np.array([(.5, u0), (.5, u1), (.5+s_*.5*.96, u1), (.5+s_*.5*.96, u0)])*.984+.008)/2; k6 = [0, 1, 2, 0, 2, 3]
                o['p'] = Q[k6]; N = up*.8+w*s_*.45+np.array([0, 0, .3]); N /= np.linalg.norm(N); o['n'][:, :3] = np.round((N*.5+.5)*255); o['n'][:, 3] = int(255*(.62+.38*alto)); o['c'][:, :3] = np.round(np.clip(np.array([1.12, 1.12, 1.0])*(.78+.27*alto)/1.4, 0, 1)*255); o['c'][:, 3] = 255; o['uv'] = U[k6]; H.append(o)
    return Planta(proto(m, lambda p, n: np.clip(.6+.4*(p[:, 2]/h), .5, 1), 60), np.concatenate(H))
def farola():
    m = Malla(); m.tri(tubo((0, 0, 0), (0, 0, .5), .13, 8), '#2c3a3c'); m.tri(tubo((0, 0, .5), (0, 0, 5.2), .065, 7), '#2c3a3c'); m.tri(tubo((0, 0, 5.1), (1.3, 0, 5.45), .05, 6), '#2c3a3c')
    m.tri(caja(1.45, 0, 5.42, .7, .26, .13, .05), '#2c3a3c'); m.tri(caja(1.45, 0, 5.34, .5, .18, .06), '#fff6da'); return proto(m)
def semaforo():                                                # mira hacia -x (a quien llega yendo hacia +x)
    m = Malla(); m.tri(tubo((0, 0, 0), (0, 0, 2.6), .07, 7), '#3a3d42'); m.tri(caja(0, 0, 3.1, .30, .40, 1.15, .06), '#1d1f23'); m.tri(caja(.0, 0, 3.70, .36, .46, .06), '#f2c230'); return proto(m)
def banco():
    m = Malla()
    for y in (-.18, 0, .18): m.tri(caja(0, y, .45, 1.8, .13, .05), '#a4703f')
    for z in (.65, .82): m.tri(caja(0, .30, z, 1.8, .05, .12), '#a4703f')
    for x in (-.7, .7): m.tri(caja(x, 0, .22, .07, .5, .44), '#2c3a3c'); m.tri(caja(x, .32, .62, .07, .05, .5), '#2c3a3c')
    return proto(m)
def barca(k):
    m = Malla(); c = ['#d8412f', '#2f7fb8', '#f0f0ea'][k]; S = []
    for x, w, zb in ((-2.6, .85, -.1), (-1.2, 1.1, -.25), (.6, 1.05, -.25), (2.0, .62, -.05), (2.9, .08, .30)): S.append(np.array([(x, w, .75), (x, w*.75, .1), (x, 0, zb), (x, -w*.75, .1), (x, -w, .75)]))
    m.tri(rejilla(np.stack(S)), c); T = np.array([[s[0], s[4]] for s in S])+[0, 0, -.12]; m.tri(rejilla(T), '#c79a63'); m.tri(caja(-1.3, 0, 1.15, 1.5, 1.2, 1.1, .08), '#f4f1e8'); m.tri(caja(-1.3, 0, 1.75, 1.7, 1.4, .1, .04), c)
    m.tri(caja(-.53, 0, 1.3, .04, .9, .4), '#22384a'); m.tri(tubo((-1.6, 0, 1.7), (-1.6, 0, 3.4), .04, 5), '#8a8d92'); return proto(m)
def sombrilla(k):
    m = Malla(); m.tri(tubo((0, 0, 0), (0, 0, 2.2), .035, 5), '#e8e4da'); n = 12; t = np.linspace(0, 2*np.pi, n+1); c = ['#e8483a', '#2f8fc8', '#f2b52c', '#3aa86a'][k]
    for i in range(n): m.tri([(0, 0, 2.45), (1.45*np.cos(t[i]), 1.45*np.sin(t[i]), 2.0), (1.45*np.cos(t[i+1]), 1.45*np.sin(t[i+1]), 2.0)], c if i % 2 else '#fbf8f0')
    m.tri(caja(.2, 1.0, .06, 1.9, .8, .08), c); m.tri(caja(-.5, 1.0, .14, .4, .6, .1, .03), '#ffffff'); return proto(m, lambda p, n: np.clip(.6+.2*p[:, 2], 0, 1), 10)
def fuente():
    m = Malla(); n = 20
    def anil(r0, r1, z0, z1, col):
        t = np.linspace(0, 2*np.pi, n, endpoint=False); C = np.stack([np.cos(t), np.sin(t)], 1); a = [np.c_[C*r, np.full(n, z)] for r, z in ((r1, z0), (r1, z1), (r0, z1), (r0, z0))]; P = np.stack(a); P = np.concatenate([P, P[:, :1]], 1); m.tri(rejilla(P), col)
    anil(3.0, 3.5, 0, .6, '#d9cdb4'); t = np.linspace(0, 2*np.pi, n, endpoint=False); m.tri(abanico(np.c_[np.cos(t)*3, np.sin(t)*3, np.full(n, .42)]), '#5fc4dc')
    m.tri(tubo((0, 0, 0), (0, 0, 1.5), .35, 10, .25), '#d9cdb4'); m.tri(tubo((0, 0, 1.4), (0, 0, 1.62), .5, 14, 1.3), '#d9cdb4'); m.tri(abanico(np.c_[np.cos(t)*1.15, np.sin(t)*1.15, np.full(n, 1.63)]), '#7fd4e6')
    m.tri(tubo((0, 0, 1.6), (0, 0, 2.3), .14, 8), '#d9cdb4'); m.tri(ico(1)*.28+np.array([0, 0, 2.45]), '#e0b84a'); return proto(m)
def grua():
    m = Malla(); c, a = '#e2a21c', '#d2452c'
    for x in (-4, 4):
        for y in (-3, 3): m.tri(caja(x, y, 5.5, .6, .6, 11), c); m.tri(caja(x, y, .3, 1.4, .9, .6), '#33363b')
        m.tri(caja(x, 0, 6.2, .4, 6, .4), c)
    for y in (-3, 3): m.tri(caja(0, y, 10.8, 8.6, .5, .7), c)
    m.tri(caja(0, 3, 12.0, 1.5, 20, .8), a); m.tri(caja(0, -2, 13.4, 3, 4, 2.2, .1), '#eee7d8'); m.tri(tubo((0, 0, 12), (0, 0, 17), .22, 6), a)
    for y in (-6.5, 12.5): m.tri(tubo((0, 0, 17), (0, y, 12.4), .08, 5), '#33363b')
    m.tri(tubo((0, 9, 12), (0, 9, 6), .05, 4), '#33363b'); m.tri(caja(0, 9, 5.8, .8, .8, .5), '#33363b'); return proto(m)
def faro_():
    m = Malla(); cols = ['#f6f2e8', '#c8382c']
    for i in range(6): r = 2.4-.2*i; m.tri(tubo((0, 0, i*2.1), (0, 0, i*2.1+2.1), r, 18, r-.2), cols[i % 2])
    m.tri(tubo((0, 0, 12.6), (0, 0, 12.9), 1.9, 18), '#3a3d42'); m.tri(tubo((0, 0, 12.9), (0, 0, 14.6), .95, 12), '#ffe9a0'); m.tri(tubo((0, 0, 14.6), (0, 0, 15.7), 1.25, 14, .1), '#c8382c'); return proto(m)
AR = [arbol(k) for k in range(5)]; PA = [palmera(k) for k in range(3)]; FA, SE, BA, FU, GR, FO = farola(), semaforo(), banco(), fuente(), grua(), faro_(); BC = [barca(k) for k in range(3)]; SO = [sombrilla(k) for k in range(4)]

# Plano ------------------------------------------------------------------------------------
edif, cajas, circ, props, aparca, trozos, zonas, charcos = [], [], [], [], [], [], [], []
suelo = {k: Trozo() for k in ('asfalto', 'adoquin', 'acera', 'hierba', 'arena', 'plaza', 'paseo', 'marcas', 'calcos', 'medallon')}
CAL_ = {n: i for i, n in enumerate('pozo tapa rejilla alcorque aceite grietas parche charco hojas petalos flecha bici rojas lavanda matas arena'.split())}
def calco(n, x, y, z, a=0., e=1., col=(1, 1, 1), alfa=1.):   # detalle suelto en el suelo; e: ancho en metros (o ancho y largo)
    i = CAL_[n]; ex, ey = np.broadcast_to(e, 2)/2; c, q = np.cos(a), np.sin(a); P = [(x+px*ex*c-py*ey*q, y+px*ex*q+py*ey*c, z) for px, py in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    s = suelo['calcos']; s.quad(P, None, col, (0, 0, 1), ao=1.); s.v[-1]['c'][:, 3] = int(255*alfa); s.v[-1]['uv'] = ((np.array([i % 4, i//4])+np.array([(0, 0), (1, 0), (1, 1), (0, 1)])*.976+.012)/4)[[0, 1, 2, 0, 2, 3]]
sombra_arboles = []
def alcorque(x, y):
    calco('alcorque', x, y, Z+.015, 0, 1.55)
    if RT.random() < .45: calco('hojas', x+RT.normal(0, .9), y+RT.normal(0, .9), Z+.02, RT.uniform(0, 6.3), RT.uniform(1.3, 2.1), (.85, .85, .8))
def en_arbol(b, x, y, e=1.):
    if e == .8: alcorque(x, y)
    k = R.integers(5); t = Trozo(); t.pon(AR[k], x, y, altura(x, y), u(0, 6.3), e*u(.9, 1.15)); circ.append((x, y, .32)); sombra_arboles.append((x, y, 1.9*e, 4.2*e, 2.0*e)); b.append((t, (x-2, y-2, x+2, y+2, 4.8*e)))
def en_palmera(b, x, y):
    alcorque(x, y); k = R.integers(3); t = Trozo(); t.pon(PA[k], x, y, altura(x, y), u(0, 6.3), u(.9, 1.1)); circ.append((x, y, .30)); sombra_arboles.append((x, y, 1.9, 6.2, 5.2)); b.append((t, (x-2.5, y-2.5, x+2.5, y+2.5, 6.8)))
def altura(x, y):
    if y > COSTA and x > PLAYA: return Z-(y-COSTA)*.05
    return Z
def plano(tex, x0, y0, x1, y1, z, col=(1, 1, 1), esc=4., paso=30):
    if tex == 'hierba' and x1-x0 < 90:
        for _ in range(int((x1-x0)*(y1-y0)/22)): calco('matas', RT.uniform(x0+.8, x1-.8), RT.uniform(y0+.8, y1-.8), z+.02, RT.uniform(0, 6.3), RT.uniform(.9, 1.5), (1, 1, 1), .5)
    nx, ny = max(1, int(np.ceil((x1-x0)/paso))), max(1, int(np.ceil((y1-y0)/paso))); xs, ys = np.linspace(x0, x1, nx+1), np.linspace(y0, y1, ny+1)
    for i in range(nx):
        for j in range(ny): sq(tex, [(xs[i], ys[j], z), (xs[i+1], ys[j], z), (xs[i+1], ys[j+1], z), (xs[i], ys[j+1], z)], col, esc)
def sq(tex, P, col=(1, 1, 1), esc=4., n=(0, 0, 1)):
    s = suelo[tex]; s.quad(P, None, col, n, ao=1.); P = np.asarray(P, float); s.v[-1]['uv'] = P[[0, 1, 2, 0, 2, 3], :2]/esc
def losa(x0, y0, x1, y1, tex='acera', r=3., col=(1, 1, 1), esc=4.):
    """manzana elevada con esquinas redondeadas y bordillo"""
    def cont(d, z):
        p = []
        for cx, cy, a0 in ((x1-r, y1-r, 0), (x0+r, y1-r, 90), (x0+r, y0+r, 180), (x1-r, y0+r, 270)):
            for t in range(7): a = np.radians(a0+15*t); p.append((cx+(r-d)*np.cos(a), cy+(r-d)*np.sin(a), z))
        return np.array(p)
    a, b, c = cont(0, 0), cont(0, Z), cont(.32, Z); n = len(a)
    for i in range(n):
        j = (i+1) % n; m = (a[i]+a[j])/2-[(x0+x1)/2, (y0+y1)/2, 0]
        sq('acera', [b[i], b[j], a[j], a[i]], (.80, .80, .80), esc, m/np.linalg.norm(m)); sq('acera', [b[i], b[j], c[j], c[i]], (1.12, 1.12, 1.12), 1.7)
        cen = np.array([(x0+x1)/2, (y0+y1)/2, Z]); sq(tex, [c[i], c[j], cen, cen], col, esc)
def raya(x0, y0, x1, y1, col=(1, 1, 1)): sq('marcas', [(x0, y0, .012), (x1, y0, .012), (x1, y1, .012), (x0, y1, .012)], col)
def hayV(i, j): return 0 <= i < len(X) and 0 <= j < len(Y)-1 and (i, j) not in QUITA_V
def hayH(i, j): return 0 <= i < len(X)-1 and 0 <= j < len(Y) and (i, j) not in QUITA_H

CAL = ['#ead9b8', '#e2c59c', '#d9a585', '#efe6d2', '#d4aa6c', '#e2d0bd', '#d9d6cc', '#dba890', '#e6d7a6', '#c88466', '#c9705a', '#e8e0cf']    # ocres, cremas, salmón y almagre
CEN = ['#ece7db', '#e0d8c8', '#d6d4cf', '#e9dcc4', '#cfcbc0', '#e3d2bf']; PLA = ['#ffffff', '#f7f4ec', '#fdf0dc', '#e8f3f6', '#ffe9e0']; NAV = ['#c9d3d6', '#d9c49a', '#a9c4cc', '#d8a08a']
TOL = ['#c8382c', '#2f7a5a', '#2f6fa8', '#e0962a', '#7a3a6a']
rotulo = [0]
def anade(x0, y0, x1, y1, pisos, est, calles, techo=None, col=None, manz=None, mon=None, h=None):
    edif.append(dict(r=(x0, y0, x1, y1), pisos=pisos, est=est, calles=calles, techo=techo, col=col, manz=manz, mon=mon, h=h or (5.8 if est == 'nave' else 3.7+3.1*(pisos-1))))
def hilera(x0, y0, x1, y1, est, manz, lado, pisos, pat=0., horiz=True):
    """fila de casas pegadas; lado = por dónde da a la calle principal"""
    L0, L1 = (x0, x1) if horiz else (y0, y1); p = L0
    while p < L1-.1:
        w = u(9, 16.5)
        if L1-p-w < 8.5: w = L1-p if L1-p < 18 else (L1-p)/2
        cal = lado
        if p <= L0+.01: cal += ('O' if horiz else 'N')
        if p+w >= L1-.01: cal += ('E' if horiz else 'S')
        d = u(0, pat)
        a = [p, y0, p+w, y1] if horiz else [x0, p, x1, p+w]
        if lado == 'N': a[3] -= d
        elif lado == 'S': a[1] += d
        elif lado == 'O': a[2] -= d
        elif lado == 'E': a[0] += d
        yield a, cal; p += w

def manzana(k, x0, y0, x1, y1, tipo):
    """x0..y1: borde de la acera. Devuelve los trozos sueltos (árboles, mobiliario)"""
    b = []; m = Trozo(); a = (x0+AC, y0+AC, x1-AC, y1-AC); W, H = x1-x0, y1-y0; ym = (y0+y1)/2
    losa(x0, y0, x1, y1, esc=4.8 if tipo != 'viejo' else 4., tex='acera' if tipo != 'viejo' else 'adoquin', col=(1, 1, 1) if tipo != 'viejo' else (1, .98, .95))
    if tipo in ('viejo', 'centro', 'mixto', 'playa'):
        pis = {'viejo': (2, 4), 'centro': (4, 6), 'mixto': (2, 4), 'playa': (2, 4)}[tipo]
        for lado, yy in (('N', (a[1], ym-1)), ('S', (ym+1, a[3]))):
            for q, cal in hilera(a[0], yy[0], a[2], yy[1], tipo, k, lado, pis, 3.5):
                t = R.random(); hueco = .16 if tipo != 'centro' else .10
                if t < hueco and len(cal) == 1:                # solar: jardín o aparcamiento
                    if R.random() < .5:
                        plano('hierba', q[0]+.6, q[1], q[2]-.6, q[3], Z+.012)
                        for _ in range(3): en_arbol(b, u(q[0]+2, q[2]-2), u(q[1]+2, q[3]-2))
                    else:
                        plano('asfalto', q[0]+.3, q[1], q[2]-.3, q[3], Z+.012, (1.1, 1.1, 1.1), 16.)
                        for i in range(int((q[2]-q[0]-1)/2.9)): aparca.append((q[0]+2+i*2.9, (q[1]+q[3])/2, np.pi/2*(1 if R.random() < .5 else -1)))
                    continue
                anade(*q, int(R.integers(pis[0], pis[1]+1)), tipo, cal, manz=k)
    elif tipo == 'lomas':                                      # casas con jardín y piscina
        plano('hierba', a[0], a[1], a[2], a[3], Z+.012); n = 3
        for lado, (ya, yb) in (('N', (a[1], ym)), ('S', (ym, a[3]))):
            for i in range(n):
                xa, xb = a[0]+(a[2]-a[0])*i/n, a[0]+(a[2]-a[0])*(i+1)/n; w, d = u(8.5, 10.5), u(8, 9.5); cx = (xa+xb)/2+u(-1.5, 1.5)
                cy = ya+3+d/2 if lado == 'N' else yb-3-d/2; anade(cx-w/2, cy-d/2, cx+w/2, cy+d/2, int(R.integers(1, 3)), 'chalet', 'NSEO', 'teja', elige(PLA+CAL[:4]), k)
                py = yb-3.2 if lado == 'N' else ya+3.2
                if R.random() < .75: m.caja(cx-3, py-1.7, Z, cx+3, py+1.7, Z+.10, '#efe6d2', 'baldosa', ao=1.); m.quad([(cx-2.5, py-1.25, Z+.115), (cx+2.5, py-1.25, Z+.115), (cx+2.5, py+1.25, Z+.115), (cx-2.5, py+1.25, Z+.115)], 'piscina', n=(0, 0, 1), ao=1.)
                en_arbol(b, xa+1.8, py+u(-1, 1), .85)
                e = .45                                        # setos entre casas y al frente, con hueco para entrar
                def seto(p0, q0, p1, q1): m.caja(p0, q0, 0, p1, q1, 1.15, '#a8a8a8', 'seto', ao=.95); cajas.append((p0, q0, p1, q1))
                yf = ya if lado == 'N' else yb-e
                seto(xa, yf, cx-2.2, yf+e); seto(cx+2.2, yf, xb, yf+e)
                if i: seto(xa-e/2, ya, xa+e/2, yb)
        for xx in (a[0], a[2]-.45): m.caja(xx, a[1], 0, xx+.45, a[3], 1.15, '#a8a8a8', 'seto', ao=.95); cajas.append((xx, a[1], xx+.45, a[3]))
        m.caja(a[0], ym-.2, 0, a[2], ym+.2, 1.15, '#a8a8a8', 'seto', ao=.95); cajas.append((a[0], ym-.2, a[2], ym+.2))
    elif tipo == 'plaza':
        plano('plaza', a[0], a[1], a[2], a[3], Z+.012, esc=6.); cx, cy = (x0+x1)/2, (y0+y1)/2+6
        # iglesia al norte
        w = min(48, a[2]-a[0]-4); ix = cx-w/2; iy = a[1]+1; anade(ix, iy, ix+w, iy+15, 3, 'monumento', 'NSEO', 'pizarra', '#f3e6c8', k, 0, w/5.3)      # la Real Casa de Correos, con el reloj
        for sx in (-1, 1):
            for sy in (-1, 1):
                gx0, gx1 = sorted((cx+sx*6.5, cx+sx*22)); gy0, gy1 = sorted((cy+4+sy*6.5, cy+4+sy*18)); m.caja(gx0-.25, gy0-.25, Z, gx1+.25, gy1+.25, Z+.22, '#d9cdb4', ao=.9); sq('hierba', [(gx0, gy0, Z+.235), (gx1, gy0, Z+.235), (gx1, gy1, Z+.235), (gx0, gy1, Z+.235)])
                for fx, fy in ((.22, .3), (.78, .3), (.5, .75)): en_arbol(b, gx0+(gx1-gx0)*fx, gy0+(gy1-gy0)*fy, 1.12)
                xb = cx+sx*14; m.pon(BA, xb, cy+4+sy*5.6, Z, 0 if sy > 0 else np.pi); cajas.append((xb-.9, cy+4+sy*5.6-.3, xb+.9, cy+4+sy*5.6+.3))
        mr = .5; suelo['medallon'].quad([(cx-mr, cy+4-mr, Z+.03), (cx+mr, cy+4-mr, Z+.03), (cx+mr, cy+4+mr, Z+.03), (cx-mr, cy+4+mr, Z+.03)], None, (1, 1, 1), (0, 0, 1), ao=1.); suelo['medallon'].v[-1]['uv'] = np.array([(0, 0), (1, 0), (1, 1), (0, 1)])[[0, 1, 2, 0, 2, 3]]
        for sx in (-1, 1):
            for sy in (-1, 1): calco('rojas' if sx == sy else 'lavanda', cx+sx*14.2, cy+4+sy*12, Z+.25, 0, 4.6)
        m.pon(FU, cx, cy+4, Z); circ.append((cx, cy+4, 3.6)); fuentes.append((cx, cy+4)); charcoluz.append((cx, cy+4, 4., .5))
        for kf in range(4): af = kf*np.pi/2+np.pi/4; fx, fy = cx+np.cos(af)*9, cy+4+np.sin(af)*7; m.pon(FA, fx, fy, Z, af+np.pi); circ.append((fx, fy, .14))
        for i in range(5): props.append(('mesa', a[0]+4+i*3.2, a[1]+31+(i % 2)*2.2, 0))
        for i in range(4): props.append(('maceta', cx-6+i*4, iy+27, 0))
    elif tipo in ('parque', 'jardin'):                         # el Retiro (con estanque), el Botánico y la plaza de España
        plano('hierba', a[0], a[1], a[2], a[3], Z+.012); cx, cy = (x0+x1)/2, (y0+y1)/2; libres = []
        plano('paseo', cx-2.2, a[1], cx+2.2, a[3], Z+.02, esc=8.); libres.append((cx-3.4, a[1], cx+3.4, a[3]))
        for yy in ([cy] if tipo == 'jardin' else [a[1]+H*.12, a[1]+H*.56, a[1]+H*.84]): plano('paseo', a[0], yy-2, a[2], yy+2, Z+.02, esc=8.); libres.append((a[0], yy-3.2, a[2], yy+3.2))
        if tipo == 'parque':
            anade(a[0]+5, a[1]+4, a[0]+23, a[1]+7.4, 1, 'monumento', 'NSEO', 'liso', '#e6e2d6', k, 3, 5.2); libres.append((a[0]+2, a[1]+1, a[0]+26, a[1]+11)); plano('plaza', a[0]+2, a[1]+1.5, a[0]+26, a[1]+10, Z+.021, esc=8.)      # la Puerta de Alcalá
            e0, e1, f0, f1 = cx-17, cx+17, a[1]+H*.20, a[1]+H*.46; libres.append((e0-5, f0-9, e1+5, f1+5))
            plano('paseo', e0-4, f0-8, e1+4, f1+4, Z+.02, esc=8.)
            m.caja(e0-.5, f0-.5, Z, e1+.5, f1+.5, Z+.38, '#e6dfcc', ao=1.); cajas.append((e0-.5, f0-.5, e1+.5, f1+.5))
            m.quad([(e0, f0, Z+.39), (e1, f0, Z+.39), (e1, f1, Z+.39), (e0, f1, Z+.39)], None, '#2a7186', n=(0, 0, 1), ao=1.)
            for i in range(3): bx, by = u(e0+4, e1-4), u(f0+4, f1-4); m.caja(bx-.9, by-.35, Z+.39, bx+.9, by+.35, Z+.62, elige(['#f4f1ea', '#c8482f', '#2f6f9a']))
            t = Trozo()                                        # el monumento: columnata en media luna y la estatua
            for i in range(9): an = np.pi*(1.08+.84*i/8); px, py = cx+np.cos(an)*13, f0-1+np.sin(an)*6.5; t.caja(px-.45, py-.45, Z, px+.45, py+.45, Z+5.2, '#efe9da', 'piedra'); cajas.append((px-.45, py-.45, px+.45, py+.45))
            t.caja(cx-13.6, f0-7.9, Z+5.2, cx+13.6, f0-6.3, Z+5.9, '#efe9da', 'piedra'); t.caja(cx-2.2, f0-5.2, Z, cx+2.2, f0-2.2, Z+7.5, '#e9e2d0', 'piedra'); cajas.append((cx-2.2, f0-5.2, cx+2.2, f0-2.2))
            t.caja(cx-1.4, f0-4.2, Z+7.5, cx+1.4, f0-3.2, Z+9.6, '#5d6b58'); t.caja(cx-.5, f0-4.4, Z+9.6, cx+.5, f0-3.0, Z+11.2, '#5d6b58'); b.append((t, (cx-14, f0-8, cx+14, f0-2, 11.)))
            for i in range(6): sx_ = e0+3+i*(e1-e0-6)/5; m.pon(BA, sx_, f1+2.2, Z, np.pi); cajas.append((sx_-.9, f1+1.9, sx_+.9, f1+2.5))
        else:
            t = Trozo(); t.caja(cx-1.6, cy-1.6, Z, cx+1.6, cy+1.6, Z+3.2, '#e9e2d0', 'piedra'); t.caja(cx-.7, cy-.7, Z+3.2, cx+.7, cy+.7, Z+8.5, '#d9d2c0', 'piedra'); t.caja(cx-.5, cy-.5, Z+8.5, cx+.5, cy+.5, Z+10., '#5d6b58')
            b.append((t, (cx-1.6, cy-1.6, cx+1.6, cy+1.6, 10.))); cajas.append((cx-1.6, cy-1.6, cx+1.6, cy+1.6)); libres.append((cx-6, cy-6, cx+6, cy+6)); plano('paseo', cx-5, cy-5, cx+5, cy+5, Z+.021, esc=8.)
        for _ in range(int(W*H/(75 if tipo == 'parque' else 55))):
            qx, qy = u(a[0]+1.5, a[2]-1.5), u(a[1]+1.5, a[3]-1.5)
            if not any(l[0] < qx < l[2] and l[1] < qy < l[3] for l in libres): en_arbol(b, qx, qy, u(.9, 1.3))
        for yy in np.arange(a[1]+12, a[3]-6, 21.): m.pon(BA, cx+2.9, yy, Z, np.pi/2); cajas.append((cx+2.6, yy-.9, cx+3.2, yy+.9)); m.pon(FA, cx-2.7, yy+9, Z, 0); circ.append((cx-2.7, yy+9, .14))
    elif tipo == 'plazamayor':                                 # cuatro lados de soportales rojos y la estatua en medio
        t_, g = 10., 7.; cx, cy = (x0+x1)/2, (y0+y1)/2; ROJO = '#b9583f'
        for q in ((a[0], a[1], cx-g/2, a[1]+t_), (cx+g/2, a[1], a[2], a[1]+t_), (a[0], a[3]-t_, cx-g/2, a[3]), (cx+g/2, a[3]-t_, a[2], a[3]),
                  (a[0], a[1]+t_, a[0]+t_, cy-g/2), (a[0], cy+g/2, a[0]+t_, a[3]-t_), (a[2]-t_, a[1]+t_, a[2], cy-g/2), (a[2]-t_, cy+g/2, a[2], a[3]-t_)): anade(*q, 4, 'centro', 'NSEO', 'pizarra', ROJO, k)
        plano('plaza', a[0], a[1], a[2], a[3], Z+.012, esc=6.)
        tt = Trozo(); tt.caja(cx-1.7, cy-1.0, Z, cx+1.7, cy+1.0, Z+2.8, '#e2dccb', 'piedra'); tt.caja(cx-1.2, cy-.35, Z+2.8, cx+1.2, cy+.35, Z+4.2, '#4f5d4c'); tt.caja(cx-.3, cy-.3, Z+4.2, cx+.3, cy+.3, Z+5.4, '#4f5d4c')
        b.append((tt, (cx-1.7, cy-1, cx+1.7, cy+1, 5.4))); cajas.append((cx-1.7, cy-1.0, cx+1.7, cy+1.0))
        for sx in (-1, 1):
            for sy in (-1, 1): fx, fy = cx+sx*9, cy+sy*7; m.pon(FA, fx, fy, Z, 0); circ.append((fx, fy, .14))
        for i in range(4): props.append(('mesa', a[0]+t_+3+i*3.4, a[1]+t_+2.2, 0)); props.append(('mesa', a[2]-t_-3-i*3.4, a[3]-t_-2.2, 0))
    elif tipo in ('palacio', 'museo'):                         # un gran edificio de piedra con jardines delante
        plano('plaza' if tipo == 'palacio' else 'hierba', a[0], a[1], a[2], a[3], Z+.012, esc=6.); cx, cy = (x0+x1)/2, (y0+y1)/2
        if tipo == 'palacio':
            anade(a[0]+1, a[1]+1, a[2]-1, a[1]+17, 3, 'monumento', 'NSEO', 'liso', '#ebe7db', k, 1, (a[2]-a[0]-2)/4.6)      # el Palacio, con su fachada al sur
            for sx in (-1, 1):
                gx0, gx1 = sorted((cx+sx*5, cx+sx*(W/2-AC-2))); gy0, gy1 = a[1]+22, a[3]-2; m.caja(gx0-.25, gy0-.25, Z, gx1+.25, gy1+.25, Z+.22, '#d9cdb4', ao=.9); sq('hierba', [(gx0, gy0, Z+.235), (gx1, gy0, Z+.235), (gx1, gy1, Z+.235), (gx0, gy1, Z+.235)]); cajas.append((gx0-.25, gy0-.25, gx1+.25, gy1+.25))
                for fy in (.25, .75): en_arbol(b, (gx0+gx1)/2, gy0+(gy1-gy0)*fy, 1.05)
            sy_ = a[1]+32; tt = Trozo(); tt.caja(cx-1.2, sy_-1.2, Z, cx+1.2, sy_+1.2, Z+3.4, '#e2dccb', 'piedra'); tt.caja(cx-.8, sy_-.3, Z+3.4, cx+.8, sy_+.3, Z+4.9, '#4f5d4c'); b.append((tt, (cx-1.2, sy_-1.2, cx+1.2, sy_+1.2, 4.9))); cajas.append((cx-1.2, sy_-1.2, cx+1.2, sy_+1.2))
        else:
            anade(a[0]+4, cy-10, a[2]-4, cy+6, 2, 'monumento', 'NSEO', 'pizarra', '#e6dccb', k, 2, (a[2]-a[0]-8)/5.1)      # el Museo del Prado
            plano('paseo', a[0], cy+9, a[2], cy+13, Z+.02, esc=8.)
            for s_ in np.arange(a[0]+4, a[2]-3, 7.): en_arbol(b, s_, a[3]-3, 1.05); en_arbol(b, s_, a[1]+3, 1.05)
            tt = Trozo(); tt.caja(cx-1, cy+10, Z, cx+1, cy+12, Z+2.2, '#e2dccb', 'piedra'); tt.caja(cx-.45, cy+10.5, Z+2.2, cx+.45, cy+11.5, Z+4., '#4f5d4c'); b.append((tt, (cx-1, cy+10, cx+1, cy+12, 4.))); cajas.append((cx-1, cy+10, cx+1, cy+12))
    elif tipo == 'mercado':
        xm = a[0]+(a[2]-a[0])*.52
        m.caja(a[0]+1, a[1]+3, Z, xm-1, a[3]-3, Z+.02, '#ffffff', 'pista', 'T', 1.)
        for q in ((a[0]+1.6, a[1]+3.6, xm-1.6, a[1]+3.75), (a[0]+1.6, a[3]-3.75, xm-1.6, a[3]-3.6), (a[0]+1.6, a[1]+3.6, a[0]+1.75, a[3]-3.6), (xm-1.75, a[1]+3.6, xm-1.6, a[3]-3.6), (a[0]+1.6, ym-.07, xm-1.6, ym+.07)): m.caja(q[0], q[1], Z, q[2], q[3], Z+.035, '#ffffff', None, 'T', 1.)
        cx = (a[0]+xm)/2
        for i in range(20): t0, t1 = i*np.pi/10, (i+1)*np.pi/10; m.quad([(cx+3*np.cos(t0), ym+3*np.sin(t0), Z+.036), (cx+3*np.cos(t1), ym+3*np.sin(t1), Z+.036), (cx+2.85*np.cos(t1), ym+2.85*np.sin(t1), Z+.036), (cx+2.85*np.cos(t0), ym+2.85*np.sin(t0), Z+.036)], None, '#ffffff', (0, 0, 1), ao=1.)
        for s, yy in ((1, a[1]+4.4), (-1, a[3]-4.4)): m.caja(cx-.08, yy-.08, 0, cx+.08, yy+.08, 3.4, '#5a6068'); m.caja(cx-.9, yy+s*.3-.04, 2.7, cx+.9, yy+s*.3+.04, 3.8, '#ffffff'); m.caja(cx-.3, yy+s*.35, 3.0, cx+.3, yy+s*.8, 3.06, '#e8622a'); circ.append((cx, yy, .2))
        for f in range(3):                                     # puestos con toldo
            for i in range(4):
                px, py = xm+2.5+i*5.6, a[1]+5+f*13
                if px+3.6 > a[2]: continue
                t = Trozo(); c = elige(TOL)
                for ax in (0, 3.6):
                    for ay in (0, 2.6): t.caja(px+ax-.04, py+ay-.04, 0, px+ax+.04, py+ay+.04, 2.4, '#e8e4da')
                t.quad([(px-.3, py-.5, 2.75), (px+3.9, py-.5, 2.75), (px+3.9, py+3.1, 2.3), (px-.3, py+3.1, 2.3)], 'toldo', c, (0, .12, 1), ao=1.); t.quad([(px-.3, py+3.1, 2.3), (px+3.9, py+3.1, 2.3), (px+3.9, py+3.1, 2.0), (px-.3, py+3.1, 2.0)], 'toldo', c, (0, 1, 0), ao=1.)
                t.caja(px+.2, py+.6, 0, px+3.4, py+1.9, .85, '#b98a56', 'tablones'); b.append((t, (px-.3, py-.5, px+3.9, py+3.1, 2.7))); cajas.append((px+.2, py+.6, px+3.4, py+1.9))
                for g in range(4): cc = elige(['#e8622a', '#d8322a', '#8ab83a', '#f2c230', '#7a3a7a']); t.caja(px+.35+g*.76, py+.8, .85, px+.95+g*.76, py+1.7, 1.02, cc)
                for g in range(2): props.append(('fruta', px+.8+g*1.6, py+2.7, u(-.3, .3)))
        for xx in (a[0]+.5, xm): en_arbol(b, xx, a[1]+1); en_arbol(b, xx, a[3]-1)
    elif tipo == 'puerto':
        plano('asfalto', a[0], a[1], a[2], a[3], Z+.012, (1.15, 1.12, 1.08), 16.)
        x = a[0]+2
        for i, w in enumerate((26, 24, 30)):
            anade(x, a[1]+1, x+w, a[1]+17, 1, 'nave', 'NSEO', 'nave', NAV[i], k); x += w+5
        for i in range(9):
            for f in range(2):
                if R.random() < .2: continue
                cx, cy = a[0]+4+i*7.4, a[3]-9+f*4.4
                if cx+6 > a[2]: continue
                t = Trozo(); n = int(R.integers(1, 4))
                for z in range(n): dx = u(-.15, .15); t.caja(cx+dx, cy, Z+z*2.5, cx+dx+6, cy+2.45, Z+z*2.5+2.45, elige(['#c8482f', '#2f6f9a', '#d8962a', '#4a8a5a', '#8a9298', '#a03a4a']), 'contenedor')
                b.append((t, (cx, cy, cx+6, cy+2.45, n*2.5))); cajas.append((cx, cy, cx+6, cy+2.45))
                if R.random() < .4: props.append(('caja', cx+u(0, 6), cy-1.2, u(0, 3)))
        for i in range(5): aparca.append((a[2]-10+(i % 2)*0, a[1]+3+i*3, 0.))
        BUS[0], BUS[1] = a[2]-6.6, a[1]+13.6
    # mobiliario de la acera
    for (px, py, dx, dy, L, nx, ny) in ((x0, y0, 1, 0, W, 0, 1), (x0, y1, 1, 0, W, 0, -1), (x0, y0, 0, 1, H, 1, 0), (x1, y0, 0, 1, H, -1, 0)):
        n = max(1, int((L-14)/8.5)); 
        for i in range(n+1):
            s = 7+(L-14)*i/n; qx, qy = px+dx*s+nx*.72, py+dy*s+ny*.72
            if i % 3 == 0: m.pon(FA, qx, qy, Z, np.arctan2(-ny, -nx)); circ.append((qx, qy, .14)); props.append(('cubo', qx+dx*1.1, qy+dy*1.1, 0)) if R.random() < .5 else None
            elif tipo not in ('puerto', 'centro', 'plazamayor') or R.random() < .3: en_arbol(b, qx, qy, .8)
            elif tipo == 'centro': props.append(('maceta', qx, qy, 0))
    b.append((m, None)); return b

# manzanas
TIPO = {(0, 0): 'jardin', (1, 0): 'centro', (2, 0): 'centro', (3, 0): 'centro', (4, 0): 'centro', (5, 0): 'parque', (6, 0): 'lomas',
        (0, 1): 'palacio', (1, 1): 'viejo', (2, 1): 'plaza', (3, 1): 'centro', (4, 1): 'museo', (6, 1): 'lomas',
        (0, 2): 'viejo', (1, 2): 'plazamayor', (3, 2): 'viejo', (4, 2): 'jardin', (6, 2): 'mixto',
        (0, 3): 'viejo', (1, 3): 'viejo', (2, 3): 'viejo', (3, 3): 'centro', (4, 3): 'mixto', (5, 3): 'lomas', (6, 3): 'mixto',
        (0, 4): 'mixto', (1, 4): 'mercado', (2, 4): 'mixto', (3, 4): 'puerto', (5, 4): 'mixto', (6, 4): 'mixto'}
OCUPA = {(2, 1): (1, 2), (5, 0): (1, 3), (3, 4): (2, 1)}        # manzanas que ocupan más de un hueco (ancho, alto)
sueltos = {}; rects = []
for (i, j), t in TIPO.items():
    di, dj = OCUPA.get((i, j), (1, 1)); x1, y1 = X[i+di], Y[j+dj]
    r = (X[i]+HR, Y[j]+HR, x1-HR, y1-HR); k = len(rects); rects.append(r); sueltos[k] = manzana(k, *r, t)
# cinturón de casas alrededor
K0 = len(rects); xa, xb, ya, yb = X[0]-HR, X[-1]+HR, Y[0]-HR, Y[-1]+HR
cn = list(np.arange(-14., xb+30, 72.))+[xb+46]; ce = [ya-AC]+Y[1:-1]+[yb]
bel = [('N', a, b_) for a, b_ in zip(cn[:-1], cn[1:])]+[(s, a, b_) for s in 'OE' for a, b_ in zip(ce[:-1], ce[1:])]
plano('acera', EX0, ya-AC, xa, yb, Z); plano('acera', xb, ya-AC, EX1, yb, Z); plano('acera', EX0, EY0, EX1, ya-AC, Z)
plano('acera', xa, ya-AC, xb, ya, Z)
for P, n in (([(xa, ya, Z), (xb, ya, Z), (xb, ya, 0), (xa, ya, 0)], (0, 1, 0)), ([(xa, ya, Z), (xa, yb, Z), (xa, yb, 0), (xa, ya, 0)], (1, 0, 0)), ([(xb, ya, Z), (xb, yb, Z), (xb, yb, 0), (xb, ya, 0)], (-1, 0, 0))): sq('acera', P, (.8, .8, .8), 4., n)
for lado, p0, p1 in bel:
    k = len(rects); b = []; m = Trozo(); est = ('centro' if (p0+p1)/2 < X[5] else 'mixto') if lado == 'N' else 'viejo' if lado == 'O' else 'mixto'
    if lado == 'N':
        r = (p0, ya-AC-34, p1, ya); f = [(p0, ya-AC-14, p1, ya-AC, 'S'), (p0, ya-AC-32, p1, ya-AC-17, 'S')]
        for s in np.arange(max(p0, xa+4), min(p1, xb-4), 9.): c = round(s/9) % 3; (m.pon(FA, s, ya-.72, Z, np.pi/2), circ.append((s, ya-.72, .14))) if c == 0 else en_arbol(b, s, ya-.72, .8)
    elif lado == 'O': r = (xa-AC-32, p0, xa, p1); f = [(xa-AC-14, p0, xa-AC, p1, 'E'), (xa-AC-31, p0, xa-AC-17, p1, 'E')]
    else: r = (xb, p0, xb+AC+32, p1); f = [(xb+AC, p0, xb+AC+14, p1, 'O'), (xb+AC+17, p0, xb+AC+31, p1, 'O')]
    if lado != 'N':
        q = xa-.72 if lado == 'O' else xb+.72
        for s in np.arange(p0+4, p1-3, 9.): (m.pon(FA, q, s, Z, 0 if lado == 'O' else np.pi), circ.append((q, s, .14))) if round(s/9) % 3 == 0 else en_arbol(b, q, s, .8)
    for (a0, b0, a1, b1, l) in f:
        for q, cal in hilera(a0, b0, a1, b1, est, k, l, None, 2.5, lado == 'N'): anade(*q, int(R.integers(2, 5)), est, l, manz=k)
    b.append((m, None)); rects.append(r); sueltos[k] = b

# el río: el paseo de Madrid Río, la ribera y el Manzanares; al otro lado, la Casa de Campo
sq('acera', [(xa, yb, Z), (xb, yb, Z), (xb, yb, 0), (xa, yb, 0)], (.8, .8, .8), 4., (0, -1, 0))
for x0 in np.arange(EX0, EX1, 70.):
    x1 = min(x0+70, EX1); k = len(rects); b = []; m = Trozo(); rects.append((x0, yb, x1, COSTA+30))
    plano('paseo', x0, yb, x1, COSTA, Z, esc=8.)
    for s in np.arange(x0+4, x1-1, 9.):
        if not xa+4 < s < xb-4: continue
        if int(s/9) % 2: en_arbol(b, s, yb+1.0, .9)
        else: m.pon(FA, s, yb+.72, Z, -np.pi/2); circ.append((s, yb+.72, .14))
    for s in np.arange(x0+8, x1-2, 13.): m.pon(BA, s, COSTA-1.3, Z, np.pi); cajas.append((s-.9, COSTA-1.6, s+.9, COSTA-1.0))
    for s in np.arange(x0+5, x1-2, 11.): en_arbol(b, s+u(-2, 2), COSTA+u(2.5, 7), u(.95, 1.25))
    b.append((m, None)); sueltos[k] = b
for x0 in np.arange(EX0-120, EX1+120, 10.):
    sq('hierba', [(x0, COSTA, Z), (x0+10, COSTA, Z), (x0+10, COSTA+11, Z-11*.05), (x0, COSTA+11, Z-11*.05)], esc=8., n=(0, .05, 1))
    sq('arena', [(x0, COSTA+11, Z-11*.05), (x0+10, COSTA+11, Z-11*.05), (x0+10, COSTA+32, Z-32*.05), (x0, COSTA+32, Z-32*.05)], esc=8., n=(0, .05, 1))
plano('hierba', EX0-120, COSTA+50, EX1+120, COSTA+140, .5, esc=8., paso=60); sq('acera', [(EX0-120, COSTA+50, .5), (EX1+120, COSTA+50, .5), (EX1+120, COSTA+50, -2), (EX0-120, COSTA+50, -2)], (.6, .6, .6), 4., (0, -1, 0))
for x0 in np.arange(EX0, EX1, 70.):
    k = len(rects); b = []; rects.append((x0, COSTA+50, x0+70, COSTA+70))
    for s in np.arange(x0+3, x0+70, 6.5): en_arbol(b, s+u(-1.5, 1.5), COSTA+u(53, 64), u(1.1, 1.5))
    sueltos[k] = b

# Edificios ---------------------------------------------------------------------------------
def dentro(px, py, z, yo):
    for e in cerca[id(yo)]:
        a = e['r']
        if a[0]+.01 < px < a[2]-.01 and a[1]+.01 < py < a[3]-.01 and e['h'] >= z: return True
    return False
cerca = {}
for e in edif:
    a = e['r']; cerca[id(e)] = [o for o in edif if o is not e and o['r'][0] < a[2]+1.5 and o['r'][2] > a[0]-1.5 and o['r'][1] < a[3]+1.5 and o['r'][3] > a[1]-1.5]
def baranda(T, P0, P1, fuera, z, prof=.75, col='#2c2f33', solida=None):
    P0, P1, f = np.array(P0, float), np.array(P1, float), np.array(fuera, float)*prof; a, b, c, d = P0, P0+f, P1+f, P1
    q = lambda p, zz: (p[0], p[1], zz)
    T.quad([q(a, z), q(d, z), q(c, z), q(b, z)], None, '#e9e2d4', (0, 0, 1)); T.quad([q(b, z), q(c, z), q(c, z-.16), q(b, z-.16)], None, '#d6cdbd', (*fuera, 0))
    for p, r, n in ((a, b, None), (b, c, fuera), (d, c, None)):
        L = np.linalg.norm(r-p); nn = (*n, 0) if n is not None else (*((d-a)/np.linalg.norm(d-a)*(1 if p is d else -1)), 0)
        if solida: T.quad([q(p, z+.95), q(r, z+.95), q(r, z), q(p, z)], None, solida, nn); continue
        T.quad([q(p, z+1.0), q(r, z+1.0), q(r, z+.93), q(p, z+.93)], None, col, (0, 0, 1)); k = max(2, int(L/.22)); w = (r-p)/L*.022
        for i in range(k+1): s = p+(r-p)*i/k; T.quad([q(s-w, z+.93), q(s+w, z+.93), q(s+w, z), q(s-w, z)], None, col, nn)
def buganvilla(T, a, b, nor, z):                               # mata que cuelga pegada a la pared
    c = (a+b)/2; w = (b-a)/np.linalg.norm(b-a)
    for i in range(9): p = c+w*RT.normal(0, .55)+nor*RT.uniform(.08, .30); T.h.append(naipe((*p, z+RT.uniform(-.9, 1.1)), np.array([0, 0, 1])*.5+np.array([*nor, 0])*-.22, np.array([*w, 0])*.52, (*(nor*1.0), .7), 3, (1.05,)*3, RT.uniform(.75, 1)))
def fachada(T, e, l, x0, y0, x1, y1):
    A = {'S': ((x0, y1), (x1, y1)), 'N': ((x1, y0), (x0, y0)), 'E': ((x1, y1), (x1, y0)), 'O': ((x0, y0), (x0, y1))}[l]
    p, q = np.array(A[0], float), np.array(A[1], float); L = np.linalg.norm(q-p); n = max(1, round(L/3.1)); est, col = e['est'], e['col']; nor = np.array(NOR[l][:2]); calle = l in e['calles']
    hs = [3.7]+[3.1]*(e['pisos']-1)
    if est == 'nave': hs = [5.8]
    z = 0.; vt = e['vent']; pto = int(R.integers(n))
    for f, h in enumerate(hs):
        for i in range(n):
            a, b = p+(q-p)*i/n, p+(q-p)*(i+1)/n; c = (a+b)/2+nor*.5
            if dentro(c[0], c[1], z+h, e): continue
            cel = 'pared' if f else 'zocalo'
            if est == 'nave': cel = 'porton' if (l == 'S' and i % 3 == 1) else 'chapa'
            elif est == 'iglesia':
                cel = ('portal' if f == 0 and l == 'S' and i == n//2 else 'arco' if f == 1 and l in 'EOS' else 'piedra' if f == 0 else 'pared')
            elif est == 'torre': cel = 'arco' if f == 4 else 'piedra' if f < 1 else 'pared'
            elif est == 'chiringuito': cel = 'cafe' if l == 'S' and i % 2 else 'tablones'
            elif calle:
                if f == 0:
                    if est == 'chalet': cel = 'puertacasa' if i == n//2 else 'azul'
                    elif i == pto: cel = 'portal2' if est == 'centro' else e['puerta']
                    else: cel = e['bajo'][i % len(e['bajo'])]
                elif est == 'centro' and e['vidrio']: cel = 'oficina'
                else: cel = vt[(i+f*(1 if est == 'viejo' and e['alt'] else 0)) % len(vt)]
            elif R.random() < .16 and f: cel = 'ventanuco'
            elif e['lad'] and f: cel = 'ladrillo'
            if e['lad'] and calle and f and est != 'nave': cel = 'ladrillov' if cel != 'balcon' else cel
            uv = (0, 0, 1, 1)
            if cel == 'zocalo' and not calle and RT.random() < .22: cel = 'hiedra'
            if cel == 'pared': cel = 'pared2'; uv = (1, 0, 0, 1) if RT.random() < .5 else uv
            P = [(*a, z+h), (*b, z+h), (*b, z), (*a, z)]; T.quad(P, cel, col, (*nor, 0), uv)
            w = (b-a)
            if calle and f and not (e['lad']) and est != 'centro' and RT.random() < .05: buganvilla(T, a, b, nor, z)
            if calle and cel == 'balcon' and l in 'SEON': baranda(T, a+w*.16, b-w*.16, nor, z+.02, .7 if est != 'playa' else .9, solida='#f7f4ec' if est == 'playa' else None)
            if calle and f == 0 and cel in TIENDAS:
                if i % 2 == 0 or n < 3:
                    j = ROT[cel][RT.integers(len(ROT[cel]))]; charcoluz.append((*((a+b)/2+nor*1.5), 2.6, .55)); o = nor*.10; g = a+w*.06+o; g2 = b-w*.06+o; T.quad([(*g, z+h-.02), (*g2, z+h-.02), (*g2, z+h-.72), (*g, z+h-.72)], f'r{j}', '#ffffff', (*nor, 0), ao=1.)
                    T.quad([(*(g-o), z+h), (*(g2-o), z+h), (*g2, z+h-.02), (*g, z+h-.02)], None, '#e8e2d6', (0, 0, 1))
                else:
                    o = nor*1.35; c0 = e['toldo']; g, g2 = a+w*.04, b-w*.04; T.quad([(*g, z+3.05), (*g2, z+3.05), (*(g2+o), z+2.5), (*(g+o), z+2.5)], 'toldo', c0, (*nor*.4, 1), ao=1.); T.quad([(*(g+o), z+2.5), (*(g2+o), z+2.5), (*(g2+o), z+2.25), (*(g+o), z+2.25)], 'toldo', c0, (*nor, 0), ao=.9)
                    if cel in ('cafe', 'taberna', 'heladeria') and e['manz'] < K0: c1 = (a+b)/2+nor*1.05; props.append(('mesa', c1[0], c1[1], u(0, 1)))
                    elif cel in ('fruteria', 'tienda', 'tienda2') and e['manz'] < K0 and R.random() < .7: c1 = (a+b)/2+nor*.55; props.append(('fruta', c1[0], c1[1], np.arctan2(w[1], w[0])))
        z += h
    if est in ('viejo', 'mixto', 'playa') and calle:           # línea de imposta entre plantas
        g, g2 = p+nor*.07, q+nor*.07; zz = 3.7; T.quad([(*g, zz+.07), (*g2, zz+.07), (*g2, zz-.07), (*g, zz-.07)], None, '#f6f0e4', (*nor, 0)); T.quad([(*p, zz+.07), (*q, zz+.07), (*g2, zz+.07), (*g, zz+.07)], None, '#f6f0e4', (0, 0, 1))
def tejado2(T, x0, y0, x1, y1, z, cel, col, pend, vuelo, pared, colp):
    """a dos aguas, con la cumbrera en el sentido largo"""
    largo = x1-x0 >= y1-y0; a0, a1, b0, b1 = (x0, x1, y0, y1) if largo else (y0, y1, x0, x1); bm = (b0+b1)/2; hh = (b1-b0)/2*pend
    pt = (lambda a, b, zz: (a, b, zz)) if largo else (lambda a, b, zz: (b, a, zz))
    A0, A1 = a0-vuelo*.5, a1+vuelo*.5; n = max(1, round((A1-A0)/3)); mv = max(1, round(np.hypot((b1-b0)/2, hh)/3))
    for s in (-1, 1):
        be, ze = bm+s*((b1-b0)/2+vuelo), z-vuelo*pend; nn = np.array(pt(0, s*pend, 1.)); nn = (nn[0], nn[1], 1.)
        for i in range(n):
            for k in range(mv):
                f0, f1 = k/mv, (k+1)/mv; P = [pt(A0+(A1-A0)*i/n, bm+(be-bm)*f0, z+hh+(ze-z-hh)*f0), pt(A0+(A1-A0)*(i+1)/n, bm+(be-bm)*f0, z+hh+(ze-z-hh)*f0), pt(A0+(A1-A0)*(i+1)/n, bm+(be-bm)*f1, z+hh+(ze-z-hh)*f1), pt(A0+(A1-A0)*i/n, bm+(be-bm)*f1, z+hh+(ze-z-hh)*f1)]
                T.quad(P, cel, col, nn, ao=1.)
        T.quad([pt(A0, be, ze+.02), pt(A1, be, ze+.02), pt(A1, be, ze-.12), pt(A0, be, ze-.12)], None, '#8a5a42' if cel == 'teja' else '#8a9094', pt(0, s, 0), ao=.8)
    T.quad([pt(A0, bm-.16, z+hh+.03), pt(A1, bm-.16, z+hh+.03), pt(A1, bm+.16, z+hh+.03), pt(A0, bm+.16, z+hh+.03)], None, '#b06a4a' if cel == 'teja' else '#a8b0b4', (0, 0, 1), ao=1.)
    for a, s in ((a0, -1), (a1, 1)): T.quad([pt(a, bm, z+hh), pt(a, bm, z+hh), pt(a, b1, z), pt(a, b0, z)], pared, colp, pt(s, 0, 0), (.4, .05, .6, .15), ao=1.)
    return largo, bm, hh
def azotea(T, e, x0, y0, x1, y1, z, est):
    c = {'viejo': 'baldosa', 'mixto': 'baldosa', 'playa': 'baldosa', 'centro': 'grava', 'chiringuito': 'tablones'}.get(est, 'grava'); tc = {'baldosa': elige(['#ffffff', '#ffe9dc', '#e8d0c0']), 'grava': '#f4f2ec'}.get(c, '#ffffff')
    nx, ny = max(1, round((x1-x0)/3)), max(1, round((y1-y0)/3)); xs, ys = np.linspace(x0, x1, nx+1), np.linspace(y0, y1, ny+1)
    for i in range(nx):
        for j in range(ny): T.quad([(xs[i], ys[j], z), (xs[i+1], ys[j], z), (xs[i+1], ys[j+1], z), (xs[i], ys[j+1], z)], c, tc, (0, 0, 1), ao=1.)
    p, g = .85, .22; col = e['col'] if est != 'centro' else '#d8d4cc'; borde = '#f8f3e8'
    for q in ((x0, y0, x1, y0+g), (x0, y1-g, x1, y1), (x0, y0+g, x0+g, y1-g), (x1-g, y0+g, x1, y1-g)): T.caja(q[0], q[1], z-.02, q[2], q[3], z+p, col, None, 'NSEO', ao=.92); T.caja(q[0]-.05, q[1]-.05, z+p, q[2]+.05, q[3]+.05, z+p+.08, borde, ao=1.)
    W, H = x1-x0, y1-y0
    if min(W, H) < 6: return
    ocup = []
    def sitio(w, d):
        for _ in range(12):
            px, py = u(x0+.8, x1-.8-w), u(y0+.8, y1-.8-d)
            if all(px > o[2]+.4 or px+w < o[0]-.4 or py > o[3]+.4 or py+d < o[1]-.4 for o in ocup): ocup.append((px, py, px+w, py+d)); return px, py
    q = sitio(2.8, 2.6)
    if q: T.caja(q[0], q[1], z, q[0]+2.8, q[1]+2.6, z+2.4, col, None, 'NEO', .95); T.quad([(q[0], q[1]+2.6, z+2.4), (q[0]+2.8, q[1]+2.6, z+2.4), (q[0]+2.8, q[1]+2.6, z), (q[0], q[1]+2.6, z)], 'puertacasa', col, (0, 1, 0), ao=.95); T.caja(q[0]-.15, q[1]-.15, z+2.4, q[0]+2.95, q[1]+2.75, z+2.52, borde, ao=1.)
    ops = ['aire', 'aire', 'dep', 'solar', 'ropa', 'ropa', 'mesa', 'maceta'] if est != 'centro' else ['aire', 'aire', 'aire', 'solar', 'claraboya', 'dep', 'solar']
    for _ in range(int(W*H/38)+1):
        o = elige(ops); w, d = {'aire': (1.1, .8), 'dep': (1.8, 1.8), 'solar': (3.2, 2.2), 'ropa': (3.6, 1.6), 'mesa': (2.6, 2.6), 'maceta': (.8, .8), 'claraboya': (3, 2)}[o]
        if w > W-2 or d > H-2: continue
        q = sitio(w, d)
        if not q: continue
        a, b = q
        if o == 'aire': T.caja(a, b, z+.1, a+1.1, b+.8, z+.95, '#dfe2e2', ao=.95); T.caja(a+.2, b+.12, z+.95, a+.9, b+.68, z+.97, '#5a6066', None, 'T', 1.)
        elif o == 'dep':
            m = Malla(); m.tri(tubo((0, 0, .5), (0, 0, 2.1), .8, 12), elige(['#d8d2c4', '#3f6f8a', '#b0603c'])); m.tri(tubo((0, 0, 2.1), (0, 0, 2.4), .85, 12, .15), '#c8c2b4'); [m.tri(tubo((x*.5, y*.5, 0), (x*.5, y*.5, .5), .05, 4), '#5a6066') for x in (-1, 1) for y in (-1, 1)]; T.pon(proto(m), a+.9, b+.9, z)
        elif o in ('solar', 'claraboya'):
            zz = .9 if o == 'solar' else .35; T.quad([(a, b, z+zz), (a+w, b, z+zz), (a+w, b+d, z+.25), (a, b+d, z+.25)], o, '#ffffff', (0, .3, 1), ao=1.); T.quad([(a+w, b, z+zz), (a, b, z+zz), (a, b, z), (a+w, b, z)], None, '#8a9096', (0, -1, 0))
        elif o == 'ropa':
            for x in (a, a+3.6): T.caja(x-.03, b+.77, z, x+.03, b+.83, z+1.8, '#7a7f84')
            x = a+.2
            while x < a+3.1: ww = u(.4, .9); hh = u(.6, 1.1); T.quad([(x, b+.8, z+1.72), (x+ww, b+.8, z+1.72), (x+ww, b+.95, z+1.72-hh), (x, b+.95, z+1.72-hh)], 'ropa', elige(['#ffffff', '#e8584a', '#4a90c8', '#f2c84a', '#f4f0e6', '#7ab87a', '#e8a0b8']), (0, .8, .6), ao=1.); x += ww+.1
        elif o == 'mesa': T.pon(SO[R.integers(4)], a+1.3, b+1.0, z, 0, .85)
        elif o == 'maceta': T.caja(a, b, z, a+.7, b+.7, z+.45, '#b8643c'); T.pon(MATA, a+.35, b+.35, z+.45)
m = Malla(); [m.tri(ico(1)*r_+np.array(c), '#4f7f34') for r_, c in ((.24, (0, 0, .12)),)]; _q = np.random.default_rng(7); MATA = Planta(proto(m, None, 80), np.concatenate([naipe((_q.normal(0, .14), _q.normal(0, .14), .28+_q.uniform(0, .25)), np.array([np.cos(i*1.3), np.sin(i*1.3), .35])*.30, np.array([-np.sin(i*1.3), np.cos(i*1.3), 0])*.30, (np.cos(i), np.sin(i), 1.6), 3 if i % 5 in (0, 2) else 1, (1.05,)*3, .9) for i in range(15)]))

alt = []                                                       # (x0,y0,x1,y1,z o función) para sombras
for e in edif:
    x0, y0, x1, y1 = e['r']; est = e['est']; T = Trozo(); h = e['h']
    if e['col'] is None: e['col'] = elige({'viejo': CAL, 'mixto': CAL+CEN, 'centro': CEN, 'playa': PLA}[est])
    e['col'] = tuple(np.array(hexc(e['col']))*u(.95, 1.03)); e['lad'] = est in ('mixto', 'centro', 'viejo') and R.random() < (.42 if est == 'mixto' else .22); e['vidrio'] = R.random() < .35; e['alt'] = R.random() < .5; e['toldo'] = elige(TOL)
    v = elige(['verde', 'azul', 'madera', 'persiana', 'arco']); v = [v, v, 'vceleste', 'vreja', 'volivo'][RT.integers(5)]; e['vent'] = {'viejo': [v, 'balcon'] if R.random() < .7 else [v], 'mixto': [elige(['persiana', 'moderna', 'verde']), 'balcon'], 'centro': [elige(['moderna', 'persiana'])]*3+['balcon'], 'playa': ['balcon', 'azul'] if R.random() < .6 else ['azul']}.get(est, ['azul'])
    e['bajo'] = [['tienda', 'tienda2'], ['cafe', 'cafe'], ['bajo', 'zocalo'], ['cierre', 'tienda'], ['tienda2', 'bajo']][R.integers(5)] if est != 'centro' else [['tienda', 'tienda2'], ['cafe', 'tienda2']][R.integers(2)]
    if RT.random() < .5: e['vent'] = [{'balcon': 'vbalcon', 'moderna': 'vcristal' if est == 'centro' else 'moderna', 'azul': 'vceleste'}.get(w, w) for w in e['vent']]
    if est in ('viejo', 'mixto', 'centro', 'playa'):           # tiendas distintas en cada bajo
        n = 4; e['bajo'] = [TIENDAS[RT.integers(len(TIENDAS))] if RT.random() < {'centro': .95, 'viejo': .62, 'mixto': .55, 'playa': .7}[est] else ['bajo', 'cierre', 'porton2', 'vreja'][RT.integers(4)] for _ in range(n)]
    e['puerta'] = ['portal', 'pverde', 'proja'][RT.integers(3)]
    if est == 'monumento':                                      # la fachada entera pintada, al sur y al norte; a los lados, un trozo de ella
        k_ = 'm%d' % e['mon']; f = min(1., (y1-y0)/(x1-x0))
        T.quad([(x0, y1, h), (x1, y1, h), (x1, y1, 0), (x0, y1, 0)], k_, '#ffffff', (0, 1, 0), ao=1.); T.quad([(x1, y0, h), (x0, y0, h), (x0, y0, 0), (x1, y0, 0)], k_, '#ffffff', (0, -1, 0), ao=1.)
        T.quad([(x1, y1, h), (x1, y0, h), (x1, y0, 0), (x1, y1, 0)], k_, '#f2f2f2', (1, 0, 0), (0, 0, f, 1), ao=1.); T.quad([(x0, y0, h), (x0, y1, h), (x0, y1, 0), (x0, y0, 0)], k_, '#f2f2f2', (-1, 0, 0), (1-f, 0, 1, 1), ao=1.)
        if e['mon'] == 0:                                       # la torre del reloj de la Casa de Correos
            cx = (x0+x1)/2; T.caja(cx-2.3, y1-5.2, h, cx+2.3, y1-.6, h+5., '#efe9dc', 'piedra'); T.caja(cx-1.1, y1-.6, h+2.2, cx+1.1, y1-.5, h+4.4, '#f6f3ea'); T.caja(cx-.7, y1-.5, h+2.6, cx+.7, y1-.46, h+4., '#2c2f33')
            for i in range(4): a_, b_ = [(cx-2.5, y1-5.4), (cx+2.5, y1-5.4), (cx+2.5, y1-.4), (cx-2.5, y1-.4)][i], [(cx+2.5, y1-5.4), (cx+2.5, y1-.4), (cx-2.5, y1-.4), (cx-2.5, y1-5.4)][i]; T.quad([(cx, y1-2.9, h+8.2), (cx, y1-2.9, h+8.2), (*b_, h+5.), (*a_, h+5.)], 'pizarra', '#ffffff', ((a_[0]+b_[0])/2-cx, (a_[1]+b_[1])/2-y1+2.9, 3), ao=1.)
    else:
        for l in 'NSEO': fachada(T, e, l, x0, y0, x1, y1)
    top = h
    te = e['techo'] or ('teja' if est == 'viejo' and R.random() < .7 or est == 'mixto' and R.random() < .4 or est == 'centro' and R.random() < .55 else 'plano')
    if te == 'liso': T.quad([(x0, y0, h), (x1, y0, h), (x1, y1, h), (x0, y1, h)], 'piedra', '#f0ece2', (0, 0, 1), ao=1.); T.caja(x0-.25, y0-.25, h-.5, x1+.25, y1+.25, h+.25, '#ebe6da', None, 'NSEO', ao=1.); top = h+.3; alt.append((x0, y0, x1, y1, h, True, 0, 0, 1))
    elif te in ('teja', 'pizarra'):
        piz = te == 'pizarra' or est == 'centro'; pend = .42 if est != 'iglesia' else .75; tc = '#ffffff' if piz else elige(['#ffffff', '#f4e6dc', '#ecdcd0'])      # pizarra en el centro y los monumentos, teja parda en los barrios
        L, bm, hh = tejado2(T, x0, y0, x1, y1, h, 'pizarra' if piz else 'teja', tc, pend if est != 'monumento' else .3, .45, 'pared' if est != 'monumento' else 'piedra', e['col']); top = h+hh
        if est in ('viejo', 'mixto', 'chalet'):
            for _ in range(int(R.integers(1, 3))):
                a = u(.2, .8); cx, cy = (x0+(x1-x0)*a, bm+u(-1.5, 1.5)) if L else (bm+u(-1.5, 1.5), y0+(y1-y0)*a); T.caja(cx-.35, cy-.3, h+hh-1.2, cx+.35, cy+.3, h+hh+.75, '#e8dcc8', ao=1.); T.caja(cx-.45, cy-.4, h+hh+.75, cx+.45, cy+.4, h+hh+.87, '#b06a4a', ao=1.)
        alt.append((x0, y0, x1, y1, h, L, bm, hh, (y1-y0 if L else x1-x0)/2))
    elif te == 'nave':
        L, bm, hh = tejado2(T, x0, y0, x1, y1, h, 'tejachapa', e['col'], .25, .3, 'pared', e['col']); top = h+hh; alt.append((x0, y0, x1, y1, h, L, bm, hh, (y1-y0 if L else x1-x0)/2))
        for i in range(2): cx = x0+(x1-x0)*(i+1)/3; T.caja(cx-.7, bm-.7, h+hh-.5, cx+.7, bm+.7, h+hh+.7, '#aab2b6', ao=1.)
    elif te == 'torre':
        cx, cy = (x0+x1)/2, (y0+y1)/2; q = .5; T.caja(x0-.3, y0-.3, h, x1+.3, y1+.3, h+.3, '#f8f3e8', ao=1.); A = [(x0-q, y0-q), (x1+q, y0-q), (x1+q, y1+q), (x0-q, y1+q)]
        for i in range(4): a, b = A[i], A[(i+1) % 4]; T.quad([(cx, cy, h+5), (cx, cy, h+5), (*b, h+.3), (*a, h+.3)], 'teja', '#ffffff', ((a[0]+b[0])/2-cx, (a[1]+b[1])/2-cy, 3), ao=1.)
        top = h+5; alt.append((x0, y0, x1, y1, h+2, True, 0, 0, 1))
    else: azotea(T, e, x0, y0, x1, y1, h, est); top = h+1.; alt.append((x0, y0, x1, y1, h+.6, True, 0, 0, 1))
    if est == 'centro' and 'S' in e['calles'] and R.random() < .55: w = x1-x0; cx = (x0+x1)/2; T.caja(cx-2.1, y1-1.2, h+.9, cx+2.1, y1-1.0, h+1.3, '#5a6066'); T.quad([(cx-2.1, y1-.98, h+5.0), (cx+2.1, y1-.98, h+5.0), (cx+2.1, y1-.98, h+1.2), (cx-2.1, y1-.98, h+1.2)], ['cartel', 'cartel2', 'cartel3', 'cartel4'][RT.integers(4)], '#ffffff', (0, 1, 0), ao=1.); T.caja(cx-2.1, y1-1.2, h+1.2, cx+2.1, y1-1., h+5., '#5a6066', None, 'NEOT')
    sueltos[e['manz']].append((T, (x0, y0, x1, y1, top))); cajas.append((x0, y0, x1, y1))
# Interiores: los locales que se atracan. Están fuera del plano (al este) y solo se dibujan cuando el jugador está dentro
DENTRO, interiores, puertas = set(), [], []
def interior(tipo, x0, y0):
    k = len(rects); m = Trozo(); x1, y1 = x0+14, y0+10; zf = Z+.01; RI = np.random.default_rng(len(tipo)*7)
    cel, col, pared = {'super': ('baldosa', '#f2efe8', '#e9e2d0'), 'joyeria': ('tablones', '#b98a5e', '#6d2f3a'), 'banco': ('hormigon', '#d9dde0', '#c9d3cf')}[tipo]
    for i in range(7):
        for j in range(5): m.quad([(x0+2*i, y0+2*j, zf), (x0+2*i+2, y0+2*j, zf), (x0+2*i+2, y0+2*j+2, zf), (x0+2*i, y0+2*j+2, zf)], cel, col, n=(0, 0, 1), ao=1.)
    def mueble(a, b, c, d, h, color, z0=None, choca=True, cel=None):
        m.caja(x0+a, y0+b, Z if z0 is None else Z+z0, x0+c, y0+d, Z+h, color, cel, ao=1.)
        if choca: cajas.append((x0+a, y0+b, x0+c, y0+d))
    def generos(a, b, c, d, h, colores, paso=.45, alto=.28):   # cajitas de colores encima de un mueble
        for q in np.arange(a+.08, c-paso+.05, paso):
            for r in np.arange(b+.08, d-.3, .42): mueble(q, r, q+paso-.1, r+.3, h+alto*RI.uniform(.6, 1.2), colores[RI.integers(len(colores))], h, False)
    mueble(-.3, -.3, 14.3, 0, 2.4, pared); mueble(-.3, 0, 0, 10, 1.5, pared); mueble(14, 0, 14.3, 10, 1.5, pared)
    mueble(-.3, 10, 6, 10.3, .6, pared); mueble(8, 10, 14.3, 10.3, .6, pared)
    cajas.extend([(x0+5.7, y1+.3, x0+6, y1+1.4), (x0+8, y1+.3, x0+8.3, y1+1.4), (x0+5.7, y1+1.1, x0+8.3, y1+1.4)])
    m.quad([(x0+6, y1-1.2, zf+.01), (x0+8, y1-1.2, zf+.01), (x0+8, y1+.3, zf+.01), (x0+6, y1+.3, zf+.01)], None, '#2f7d4f', n=(0, 0, 1), ao=1.)   # felpudo de la salida
    VIVOS = ['#d8482f', '#e8b22a', '#2f8f5a', '#2f6f9a', '#e07a2c', '#f2efe8', '#8a4fa0']
    if tipo == 'super':
        mueble(8.5, 2.3, 12.5, 3.1, 1.0, '#c9ccd1'); mueble(10.9, 2.4, 11.5, 2.9, 1.38, '#2c2f33', 1.0, False); mueble(9.0, 2.45, 10.2, 2.95, 1.04, '#3a3d42', 1.0, False)
        mueble(.15, .05, 7.6, .7, 1.9, '#e8e4da'); generos(.15, .05, 7.6, .9, 1.9, VIVOS)
        for b in (4.2, 6.6): mueble(1.4, b, 6.6, b+.8, 1.25, '#dcd7ca'); generos(1.4, b, 6.6, b+1.05, 1.25, VIVOS)
        mueble(.05, 1.6, .8, 8.6, 1.8, '#dfe9ee'); mueble(.8, 1.7, .86, 8.5, 1.7, '#9fd0df', .25, False)
        for q in (9.2, 10.4, 11.6): mueble(q, 6.9, q+.9, 7.6, .75, '#a8703f'); generos(q, 6.9, q+.9, 7.85, .75, ['#e8532f', '#f0c030', '#7fb23a'], .3, .2)
    elif tipo == 'joyeria':
        m.quad([(x0+3.5, y0+4, zf+.01), (x0+10.5, y0+4, zf+.01), (x0+10.5, y0+9, zf+.01), (x0+3.5, y0+9, zf+.01)], None, '#8e2434', n=(0, 0, 1), ao=1.)
        def vitrina(a, b, c, d, h=1.0):
            mueble(a, b, c, d, h, '#4a2c20'); mueble(a+.06, b+.06, c-.06, d-.06, h+.05, '#cfeef2', h, False)
            for _ in range(int((c-a)*(d-b)*5)): q, r = RI.uniform(a+.15, c-.3), RI.uniform(b+.12, d-.27); mueble(q, r, q+.16, r+.16, h+.1, ['#f0c84a', '#f0c84a', '#e9eef2', '#d8482f'][RI.integers(4)], h+.05, False)
        vitrina(3, 2.4, 11, 3.2); vitrina(.2, 3, 1.0, 8.4); vitrina(13, 3, 13.8, 8.4); vitrina(5.6, 5.6, 8.4, 6.6)
        mueble(6.6, 2.5, 7.4, 3.0, 1.42, '#2c2f33', 1.05, False); mueble(1.5, .05, 12.5, .5, 2.0, '#3b241b'); generos(1.5, .05, 12.5, .75, 2.0, ['#f0c84a', '#e9eef2'], .7, .15)
    else:
        mueble(2, 2.6, 12, 3.3, 1.1, '#3d4a57'); mueble(2, 2.6, 12, 2.72, 1.7, '#a9d3dd', 1.1, False)
        for q in (4.5, 7, 9.5): mueble(q-.05, 2.6, q+.05, 3.3, 1.7, '#3d4a57', 1.1, False)
        mueble(9.6, .0, 13.7, 1.9, 2.15, '#9aa1a8'); mueble(10.9, 1.9, 12.5, 2.02, 1.85, '#555b62', .25, False); mueble(11.5, 2.02, 11.9, 2.1, 1.25, '#e8c14a', .85, False)
        mueble(.9, 5.2, 2.7, 6.2, .78, '#7a5236'); mueble(1.5, 5.5, 2.1, 5.9, 1.05, '#2c2f33', .78, False); mueble(.9, 7.4, 2.7, 8.4, .78, '#7a5236')
        mueble(9.6, 8.2, 12.8, 8.95, .48, '#2f6f9a'); mueble(9.6, 8.8, 12.8, 8.95, .95, '#285e83', .48, False)
        for q in (5.2, 6.6, 8.0): mueble(q, 5.4, q+.14, 5.54, .95, '#c8a23a'); mueble(q, 7.0, q+.14, 7.14, .95, '#c8a23a')
        m.quad([(x0+5.2, y0+5.4, zf+.01), (x0+8.14, y0+5.4, zf+.01), (x0+8.14, y0+7.14, zf+.01), (x0+5.2, y0+7.14, zf+.01)], None, '#7b2a34', n=(0, 0, 1), ao=1.)
    rects.append((x0-1, y0-1, x1+1, y1+2)); sueltos[k] = [(m, None)]; DENTRO.add(k); interiores.append((tipo, x0, y0))
def puerta(tipo, x, y, lado, color):                          # toldo y felpudo en la fachada: por aquí se entra
    k = len(rects); m = Trozo(); nx_, ny_ = NOR[lado][:2]; tx, ty = abs(ny_), abs(nx_)
    a, b = x-tx*1.7, y-ty*1.7; c, d = x+tx*1.7+nx_*1.25, y+ty*1.7+ny_*1.25
    m.caja(min(a, c), min(b, d), Z+2.75, max(a, c), max(b, d), Z+2.95, color); m.caja(min(a, c), min(b, d), Z+2.5, max(a, c), max(b, d), Z+2.75, '#f4f1ea')
    a, b = x-tx*.9+nx_*.1, y-ty*.9+ny_*.1; c, d = x+tx*.9+nx_*1.3, y+ty*.9+ny_*1.3
    m.quad([(min(a, c), min(b, d), Z+.012), (max(a, c), min(b, d), Z+.012), (max(a, c), max(b, d), Z+.012), (min(a, c), max(b, d), Z+.012)], None, color, n=(0, 0, 1), ao=1.)
    rects.append((x-3, y-3, x+3, y+3)); sueltos[k] = [(m, None)]; puertas.append((tipo, x+nx_*.9, y+ny_*.9, nx_, ny_))
for n_, t in enumerate(('super', 'joyeria', 'banco')): interior(t, EX1-20, 14+46*n_)
puerta('super', X[1]+34, Y[1]-HR-AC, 'S', '#2f8f5a'); puerta('joyeria', X[3]+30, Y[2]-HR-AC, 'S', '#8e2434'); puerta('banco', X[3]+34, Y[1]-HR-AC, 'S', '#2f5f8f')
# muros invisibles de los bordes
cajas += [(-60, -60, EX1+20, ya-AC-13), (-60, -60, xa-AC-13, EY1+20), (xb+AC+13, -60, EX1-25, EY1+20), (EX1-25, -60, EX1+20, 9), (EX1-25, 151, EX1+20, EY1+20), (EX1-3, 9, EX1+20, 151), (-60, COSTA+15.5, EX1+20, EY1+20), (-60, yb, xa-2, EY1+20), (xb+4, yb, EX1+20, EY1+20)]

# Calzada -----------------------------------------------------------------------------------
plano('asfalto', xa, ya, xb, yb, 0, esc=22., paso=40); plano('adoquin', X[0]+HR, Y[1]+HR, X[3]-HR, Y[4]-HR, .005, (.70, .70, .74), 4.6, 20); plano('hierba', EX0-120, EY0-150, EX1+120, EY0+4, Z-.05, esc=8., paso=60); plano('hierba', EX0-120, EY0, EX0+2, yb, Z-.05, esc=8., paso=60); plano('hierba', EX1-5, EY0, EX1+120, yb, Z-.05, esc=8., paso=60)
B, A_ = (.92, .92, .90), (.93, .74, .24)
def tramo(P0, P1, vert):
    a, b = P0+HR, P1-HR; r = (lambda s0, l0, s1, l1, c=B: raya(l0, s0, l1, s1, c)) if vert else (lambda s0, l0, s1, l1, c=B: raya(s0, l0, s1, l1, c)); return a, b, r
def pinta_calle(c, P0, P1, vert, ex0, ex1):
    a, b, r = tramo(P0, P1, vert)
    ini, fin = a+(5.4 if ex0 else 0), b-(5.4 if ex1 else 0)
    s = ini+1
    while s < fin-1: r(s, c-.08, min(s+2, fin), c+.08, A_); s += 4.4
    for ex, p, d in ((ex0, a, 1), (ex1, b, -1)):
        if not ex: continue
        for i in range(11): l = c-HR+.45+i*1.09; r(min(p+d*.9, p+d*3.9), l, max(p+d*.9, p+d*3.9), l+.55)
        lado = (c-HR+.3, c-.2) if (d == 1) != vert else (c+.2, c+HR-.3)        # línea de detención del carril que llega
        r(min(p+d*4.6, p+d*5.0), lado[0], max(p+d*4.6, p+d*5.0), lado[1])
    pt = lambda s, l: (l, s) if vert else (s, l)
    viejo = (X[0] < c < X[3] and Y[1] <= P0 < Y[4]) if vert else (Y[1] < c < Y[4] and X[0] <= P0 < X[3]); gi = np.pi/2 if vert else 0.; carril = lambda: c+RT.choice([-1, 1])*RT.uniform(1.4, 2.4)
    for ex, p, d in ((ex0, a, 1), (ex1, b, -1)):               # flecha en el carril que llega al cruce
        if ex and fin-ini > 26: v = (0, -d) if vert else (-d, 0); l = c+(-1.9 if (d == 1) != vert else 1.9); calco('flecha', *pt(p+d*8.6, l), .014, np.arctan2(v[0], -v[1]), (3.4, 3.4), (.95, .95, .93))
    for k in range(max(1, int((b-a)/34))): calco('pozo' if k % 3 else 'tapa', *pt(RT.uniform(ini+2, fin-2), carril()), .014, gi, RT.uniform(.95, 1.15))
    for sd in (-1, 1):
        for s in np.arange(ini+4, fin-3, 23.): calco('rejilla', *pt(s, c+sd*(HR-.32)), .014, gi, (.95, .95))
        for _ in range(int((b-a)/24)): calco('aceite', *pt(RT.uniform(ini+2, fin-2), c+sd*(HR-RT.uniform(.9, 1.6))), .014, RT.uniform(0, 6.3), RT.uniform(1.0, 1.9), (.9, .9, .9), RT.uniform(.3, .55))
        if RT.random() < .5: calco('hojas', *pt(RT.uniform(ini, fin), c+sd*(HR-.8)), .014, RT.uniform(0, 6.3), RT.uniform(1.4, 2.2), (.8, .8, .75))
        if RT.random() < .16: calco('charco', *pt(RT.uniform(ini+4, fin-4), c+sd*(HR-1.3)), .014, gi, (2.6, 2.0), (.85, .85, .85))
    if not viejo:
        for _ in range(max(1, int((b-a)/38))): calco('parche', *pt(RT.uniform(ini+3, fin-3), carril()), .013, gi, (RT.uniform(2.2, 4.2), RT.uniform(1.6, 2.4)), (1.0, 1.0, 1.0), .6)
        for _ in range(max(1, int((b-a)/30))): calco('grietas', *pt(RT.uniform(ini+3, fin-3), carril()), .014, RT.uniform(0, 6.3), RT.uniform(2.8, 4.6), (1, 1, 1), .62)
    # aparcamiento junto al bordillo
    L = fin-ini; n = int((L-6)/5.6)
    for sd in (-1, 1):
        if R.random() < .15: continue
        for i in range(n+1): s = ini+3+i*5.6; l0, l1 = sorted((c+sd*(HR-.1), c+sd*(HR-2.35))); r(s-.05, l0, s+.05, l1)
        for i in range(n):
            if R.random() < .42:
                s = ini+3+i*5.6+2.8; l = c+sd*(HR-1.22); ang = (0 if sd > 0 else np.pi) if not vert else (np.pi/2 if sd < 0 else -np.pi/2); aparca.append((l, s, ang) if vert else (s, l, ang))
grado = lambda i, j: hayH(i, j)+hayH(i-1, j)+hayV(i, j)+hayV(i, j-1)
for i in range(len(X)):
    for j in range(len(Y)-1):
        if hayV(i, j): pinta_calle(X[i], Y[j], Y[j+1], True, grado(i, j) > 2, grado(i, j+1) > 2)
for j in range(len(Y)):
    for i in range(len(X)-1):
        if hayH(i, j): pinta_calle(Y[j], X[i], X[i+1], False, grado(i, j) > 2, grado(i+1, j) > 2)
sem = {}
for i in range(len(X)):
    for j in range(len(Y)):
        if grado(i, j) < 3: continue
        for dx, dy, ok in ((1, 0, hayH(i-1, j)), (-1, 0, hayH(i, j)), (0, 1, hayV(i, j-1)), (0, -1, hayV(i, j))):
            if ok:
                q = 7.0; px, py = X[i]+dx*q-dy*q, Y[j]+dy*q+dx*q; k = min(range(len(rects)), key=lambda k: max(rects[k][0]-px, px-rects[k][2], rects[k][1]-py, py-rects[k][3]))
                t = [t for t, bb in sueltos[k] if bb is None][0]; t.pon(SE, px, py, Z, np.arctan2(dy, dx)); circ.append((px, py, .15))

# Luz: sombra y oclusión del suelo, y sol en cada vértice --------------------------------------
E = 4; OX, OY, LW, LH = EX0, EY0, EX1-EX0, EY1-EY0; nx, ny = LW*E, LH*E; Hm = np.zeros((ny, nx), 'f4'); xx = OX+(np.arange(nx)+.5)/E; yy = OY+(np.arange(ny)+.5)/E
def ran(a, b, o, n): return max(0, int(round((a-o)*E))), min(n, int(round((b-o)*E)))
for (x0, y0, x1, y1, h, L, bm, hh, half) in alt:
    a, b = ran(x0, x1, OX, nx); c, d = ran(y0, y1, OY, ny); G = np.full((d-c, b-a), h)
    if hh: G = G+(hh*(1-np.abs(yy[c:d]-bm)/half))[:, None] if L else G+(hh*(1-np.abs(xx[a:b]-bm)/half))[None]
    Hm[c:d, a:b] = np.maximum(Hm[c:d, a:b], G)
for bl in sueltos.values():
    for t, bb in bl:
        if bb and bb[4] < 9 and (bb[2]-bb[0]) > 5.5 and bb[4] % 2.5 < .2: a, b = ran(bb[0], bb[2], OX, nx); c, d = ran(bb[1], bb[3], OY, ny); Hm[c:d, a:b] = np.maximum(Hm[c:d, a:b], bb[4])     # contenedores
def tapado(px, py, pz):
    k = np.zeros(px.shape, bool)
    for s in np.arange(.5, 34, .42):
        qx, qy, qz = px+SOL[0]/SOL[2]*s, py+SOL[1]/SOL[2]*s, pz+s; i = np.clip(((qx-OX)*E).astype(int), 0, nx-1); j = np.clip(((qy-OY)*E).astype(int), 0, ny-1); k |= Hm[j, i] > qz
    return k
gx, gy = np.meshgrid(xx, yy); som = np.where(tapado(gx, gy, np.zeros_like(gx)), 0., 1.)
for (x, y, r, z, z0) in sombra_arboles:                        # copas: manchas con huecos, desplazadas según el sol
    cx, cy = x-SOL[0]/SOL[2]*(z-.8), y-SOL[1]/SOL[2]*(z-.8); a, b = ran(cx-r*1.7, cx+r*1.7, OX, nx); c, d = ran(cy-r*1.7, cy+r*1.7, OY, ny)
    X_, Y_ = np.meshgrid(xx[a:b]-cx, yy[c:d]-cy); an = np.arctan2(Y_, X_); rr = np.hypot(X_, Y_)/(r*(1.12+.12*np.sin(an*5+x)+.08*np.sin(an*9+y))); som[c:d, a:b] = np.minimum(som[c:d, a:b], np.clip((rr-1)*5, .12, 1))
    n = max(2, int(z/.3))                                      # tronco
    for q in np.linspace(0, 1, n*2): i = int((x-SOL[0]/SOL[2]*z0*q-OX)*E); j = int((y-SOL[1]/SOL[2]*z0*q-OY)*E); som[j:j+1, i:i+1] = np.minimum(som[j:j+1, i:i+1], .3)
occ = 1-np.clip(gaussian_filter(np.minimum(Hm, 9.), 1.6*E)/9*.62+gaussian_filter((Hm > 1).astype('f4'), .5*E)*.22, 0, .7)
lamp = np.zeros_like(som)                                      # azul: farolas y escaparates de noche
for x, y, rad, f in charcoluz: a, b = ran(x-rad*3, x+rad*3, OX, nx); c, d = ran(y-rad*3, y+rad*3, OY, ny); X_, Y_ = np.meshgrid(xx[a:b]-x, yy[c:d]-y); q = (X_**2+Y_**2)/(rad*1.35)**2; lamp[c:d, a:b] += .8*f*np.clip((1+q)**-1.9-.02, 0, 1)*(Hm[c:d, a:b] < 2.6)
lamp = np.maximum(lamp, gaussian_filter(lamp, .5*E)*.9)        # un poco sobre las fachadas
Image.fromarray(np.stack([gaussian_filter(som, .55)*255, occ*255, (1-np.exp(-lamp*1.25))*255], 2).round().astype('u1')).save(f'{D}/luz.png')

# Guardar -------------------------------------------------------------------------------------
buf, n, L, hbuf, hn = [], 0, [], [], 0
for k, r in enumerate(rects):
    P = []
    for t, bb in sorted(sueltos[k], key=lambda q: q[1] is not None):
        v = t.fin()
        if not len(v): continue
        nn = v['n'][:, :3]/127.5-1; s = ~tapado(v['p'][:, 0]+nn[:, 0]*.45, v['p'][:, 1]+nn[:, 1]*.45, v['p'][:, 2]+.12+.3*nn[:, 2]); v['c'][:, 3] = np.where(s, 255, 20)
        H = None
        if t.h:
            w = np.concatenate(t.h); nn = w['n'][:, :3]/127.5-1; w['c'][:, 3] = np.where(~tapado(w['p'][:, 0]+nn[:, 0]*.6, w['p'][:, 1]+nn[:, 1]*.6, w['p'][:, 2]+.3), 255, 20); H = (hn, len(w)); hbuf.append(w); hn += len(w)
        P.append((n, len(v), bb, H)); buf.append(v); n += len(v)
    L.append((r, P))
np.concatenate(buf).tofile(f'{D}/ciudad.bin'); np.concatenate(hbuf).tofile(f'{D}/hojas.bin'); print('hojas', hn//3, 'triángulos'); f2 = lambda v: f'{v:.2f}'.rstrip('0').rstrip('.')
for k, t in suelo.items(): v = t.fin(); v.tofile(f'{D}/suelo_{k}.bin'); print('suelo', k, len(v)//3)
o = ['-- Generado por ciudad.py: no editar a mano', 'return {', f'X={{{",".join(map(str, X))}}}, Y={{{",".join(map(str, Y))}}}, media={HR}, acera={AC}, bordillo={Z}, costa={COSTA}, playa={PLAYA}, lim={{{EX0},{EY0},{EX1},{EY1}}}, bus={{{BUS[0]:.1f},{BUS[1]:.1f}}},',
     f'sol={{{",".join(f"{v:.4f}" for v in SOL)}}}, luz={{{OX},{OY},{LW},{LH}}},', 'quitaV={'+','.join(f'["{i},{j}"]=true' for i, j in sorted((i+1, j+1) for i, j in QUITA_V))+'}, quitaH={'+','.join(f'["{i},{j}"]=true' for i, j in sorted((i+1, j+1) for i, j in QUITA_H))+'},']
o.append('manzanas={'); ni = len(TIPO)
for k, (r, P) in enumerate(L):
    o.append('{r={'+','.join(map(f2, r))+'},'+('calle=true,' if k < ni else '')+('dentro=true,' if k in DENTRO else '')+'p={'+','.join('{%d,%d%s%s}' % (a, c, ','+','.join(map(f2, b)) if b else '', ',h={%d,%d}' % h if h else '') for a, c, b, h in P)+'}},')
o.append('},'); o.append('cajas={'+','.join('{'+','.join(map(f2, c))+'}' for c in cajas)+'},'); o.append('circulos={'+','.join('{'+','.join(map(f2, c))+'}' for c in circ)+'},')
o.append('interiores={'+','.join('{"%s",%s,%s}' % (t, f2(a), f2(b)) for t, a, b in interiores)+'}, puertas={'+','.join('{"%s",%s,%s,%s,%s}' % (t, f2(a), f2(b), f2(c), f2(d)) for t, a, b, c, d in puertas)+'},'); o.append('aparcados={'+','.join('{'+','.join(map(f2, c))+'}' for c in aparca)+'},'); o.append('cosas={'+','.join('{"%s",%s,%s,%s}' % (t, f2(x), f2(y), f2(a)) for t, x, y, a in props)+'},'); o.append('fuente={'+f2(fuentes[0][0])+','+f2(fuentes[0][1])+'},'); o.append('focos={'+','.join('{'+','.join(map(f2, c))+'}' for c in focos)+'},'); o.append('}')
open(f'{D}/plano.lua', 'w').write('\n'.join(o)+'\n')
print(len(focos), 'farolas', len(sombra_arboles), 'árboles');  print(len(edif), 'edificios', n//3, 'triángulos', n*28/1e6, 'MB', len(cajas), 'cajas', len(circ), 'círculos', len(aparca), 'aparcados', len(props), 'cosas')
