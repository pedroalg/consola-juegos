"""Coches, personas y cosas sueltas -> ../Candela/datos/m_*.bin.  x = hacia delante, z = 0 en el suelo.  Formato de malla.py (32 bytes).
mat = pintura1, pintura2, brillo, luz. En color.a va qué pieza se mueve: 255 fija; coches: 128 rueda delantera; personas: 200 pierna izq, 160 pierna der, 120 brazo izq, 80 brazo der.
En las personas mat = camisa, pantalón, piel, pelo (cada una con su color)."""
import os, numpy as np
from malla import *
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Candela', 'datos')
P1, P2 = (1, 0, .75, 0), (0, 1, .6, 0); B = '#ffffff'; NEG = '#22252b'; CRIS = '#1b2935'; CROMO = '#d3d8df'; MET = (0, 0, 1, 0); FARO = (0, 0, 1, .5); LUZR = (0, 0, 1, .3)
def cuerpo(m, secs, mat=P1, color=B, k=3):
    for t in loft([anillo(*s, k=k) for s in secs]): m.tri(t, color, mat)
def pir(x0, x1, w0, z0, x2, x3, w1, z1): return np.array([(x0, -w0, z0), (x1, -w0, z0), (x1, w0, z0), (x0, w0, z0)]), np.array([(x2, -w1, z1), (x3, -w1, z1), (x3, w1, z1), (x2, w1, z1)])
def cabina(m, a, b, medio=(), g=.045, mat=P1, techo=P1):
    for i in range(4):
        j = (i+1) % 4; m.tri([a[i], a[j], b[j], a[i], b[j], b[i]], CRIS, MET); m.tri(tubo(a[i], b[i], g, 5), B, mat); m.tri(tubo(b[i], b[j], g, 5), B, mat)
    for f in medio:
        for i, j in ((0, 1), (3, 2)): m.tri(tubo(a[i]+(a[j]-a[i])*f, b[i]+(b[j]-b[i])*f, g, 5), B, mat)
    x0, x1, w, z = b[0][0], b[1][0], b[2][1], b[0][2]; m.tri(caja((x0+x1)/2, 0, z+.02, x1-x0+.06, 2*w+.06, .09, .04), B, techo)
def rueda(r=.33, w=.22):
    o = Malla(); n = 14
    o.tri(tubo((0, -w/2, 0), (0, w/2, 0), r, n), '#26262a', (0, 0, .15, 0))
    for s in (-1, 1): o.tri(tubo((0, s*w*.45, 0), (0, s*w*.56, 0), r*.62, 10), '#c9ced6', MET); o.tri(tubo((0, s*w*.5, 0), (0, s*w*.62, 0), r*.2, 6), '#6a7078', MET)
    return o
def comun(m, w, xd, xt, r=.33, y=None, frente=2.0, tras=-2.0, zf=.62, zt=.72, wf=.62, wt=.66):
    y = y or w-.10; ru = rueda(r)
    for x in (xd, xt):
        for s in (-1, 1): k = m.k; m.une(ru, None, (x, s*y, r)); m.dir = getattr(m, 'dir', []); m.dir += [(k, m.k)] if x == xd else []
        for s in (-1, 1):                                    # paso de rueda oscuro
            t = np.linspace(0, np.pi, 9); P = np.stack([np.stack([x+(r+.07)*np.cos(t), np.full(9, s*(w+.012)), r+(r+.07)*np.sin(t)], 1), np.stack([x+(r+.07)*np.cos(t)*.2, np.full(9, s*(w+.012)), r+(r+.07)*np.sin(t)*.2], 1)]); m.tri(rejilla(P), '#15161a')
    for s in (-1, 1):
        m.tri(caja(frente, s*wf, zf, .10, .34, .16, .04), '#fff3cf', FARO); m.tri(caja(tras, s*wt, zt, .08, .26, .18, .03), '#ff2a1c', LUZR)
    m.tri(caja(tras-.02, 0, zt-.12, .05, .46, .12), '#f2f2ee')
def retro(m, x, w, z):
    for s in (-1, 1): m.tri(caja(x, s*(w+.07), z, .12, .18, .12, .03), B, P1)
def utilitario(m):
    cuerpo(m, [(1.82, .62, .56, .30, .62, .10), (1.66, .80, .74, .24, .78, .14), (.95, .84, .78, .22, .92, .14), (.6, .85, .80, .22, .96, .12), (-1.55, .85, .80, .22, .98, .12), (-1.76, .78, .72, .28, .92, .12)])
    a, b = pir(-1.60, .92, .78, .93, -1.25, .28, .62, 1.46); cabina(m, a, b, (.48,)); comun(m, .85, 1.18, -1.15, .31, None, 1.76, -1.76, .62, .78, .56, .62); retro(m, .62, .82, .98); m.tri(caja(1.80, 0, .42, .06, 1.1, .16, .02), NEG)
def berlina(m, taxi=False):
    cuerpo(m, [(2.22, .66, .60, .32, .62, .08), (2.05, .86, .78, .24, .76, .14), (1.0, .90, .84, .22, .90, .14), (.6, .91, .86, .22, .94, .12), (-1.4, .91, .86, .22, .96, .12), (-2.05, .87, .80, .26, .90, .14), (-2.20, .76, .70, .34, .80, .10)])
    a, b = pir(-1.55, 1.05, .82, .92, -.95, .30, .66, 1.42); cabina(m, a, b, (.45,)); comun(m, .91, 1.38, -1.32, .33, None, 2.13, -2.18, .60, .72, .60, .64); retro(m, .72, .88, .98); m.tri(caja(2.19, 0, .46, .06, .9, .16, .02), NEG)
    for x in (2.24, -2.24): m.tri(caja(x, 0, .36, .08, 1.5, .10, .03), CROMO, MET)
    if taxi:
        m.tri(caja(-.25, 0, 1.56, .28, .66, .18, .05), '#ffe27a', (0, 0, .6, .5)); m.tri(caja(-.10, 0, 1.56, .02, .4, .08), NEG)
        for s in (-1, 1): m.tri([(-.9, s*.915, .84), (.7, s*.915, .84), (.7, s*.922, .60), (-.9, s*.915, .84), (.7, s*.922, .60), (-.9, s*.922, .60)], B, P2)
def taxi(m): berlina(m, True)
def deportivo(m):
    cuerpo(m, [(2.18, .60, .52, .26, .46, .06), (1.95, .88, .80, .20, .62, .12), (1.1, .94, .86, .18, .78, .14), (.5, .94, .88, .18, .82, .12), (-.9, .96, .90, .18, .88, .14), (-1.85, .94, .86, .22, .86, .14), (-2.08, .84, .76, .30, .78, .08)])
    a, b = pir(-1.35, .88, .80, .80, -.62, .05, .60, 1.20); cabina(m, a, b, (.55,), .04); comun(m, .955, 1.32, -1.30, .34, None, 2.04, -2.06, .52, .68, .62, .62); retro(m, .62, .86, .86)
    m.tri(caja(-1.86, 0, 1.06, .34, 1.7, .05, .02), B, P1); [m.tri(caja(-1.86, s*.62, .96, .20, .05, .2), NEG) for s in (-1, 1)]
    for y in (-.28, .28): m.tri(np.array([[(x, y-.10, z), (x, y+.10, z)] for x, z in ((1.94, .635), (1.1, .797), (.9, .80))])[None][0].reshape(3, 2, 3).__array__() if False else rejilla(np.array([[(x, y-.10, z+.012), (x, y+.10, z+.012)] for x, z in ((1.93, .625), (1.1, .785), (.88, .80))])), B, P2)
    m.tri(caja(-1.45, 0, .885, .5, .9, .03), NEG)
def furgon(m):
    cuerpo(m, [(2.42, .78, .72, .34, .84, .10), (2.25, .94, .88, .28, 1.02, .12), (1.75, .97, .92, .26, 1.12, .12), (-2.35, .97, .92, .26, 1.12, .12), (-2.44, .92, .88, .30, 1.06, .10)])
    a, b = pir(.95, 2.05, .92, 1.08, 1.02, 1.45, .80, 1.82); cabina(m, a, b, (), .05)
    cuerpo(m, [(1.35, .84, .78, 1.72, 1.92, .08), (1.05, .94, .88, 1.05, 2.12, .10), (-2.28, .95, .90, 1.05, 2.14, .10), (-2.42, .90, .84, 1.08, 2.06, .08)])
    comun(m, .97, 1.55, -1.45, .35, None, 2.36, -2.42, .74, 1.0, .66, .80); retro(m, 1.62, .95, 1.22); m.tri(caja(2.42, 0, .44, .10, 1.7, .18, .05), NEG)
    for s in (-1, 1): m.tri([(-1.9, s*.965, 1.78), (.6, s*.965, 1.78), (.6, s*.975, 1.30), (-1.9, s*.965, 1.78), (.6, s*.975, 1.30), (-1.9, s*.975, 1.30)], B, P2)
    m.tri(rejilla(np.array([[(-1.9, -.55, 2.148), (-1.9, .55, 2.148)], [(.5, -.55, 2.132), (.5, .55, 2.132)]])), B, P2)
def camioneta(m):
    cuerpo(m, [(2.30, .70, .64, .36, .74, .08), (2.12, .90, .82, .30, .92, .14), (1.2, .94, .86, .28, 1.02, .14), (.75, .94, .88, .28, 1.06, .10), (-.55, .94, .88, .28, 1.08, .10)])
    for s in (-1, 1): m.tri(caja(-1.42, s*.87, .78, 1.80, .14, .62, .05), B, P1)
    m.tri(caja(-2.28, 0, .78, .12, 1.86, .62, .05), B, P1); m.tri(caja(-1.42, 0, .62, 1.8, 1.66, .3), '#2b2e34')
    a, b = pir(-.55, 1.12, .84, 1.05, -.42, .42, .70, 1.62); cabina(m, a, b, (.42,), .05); comun(m, .95, 1.42, -1.42, .38, None, 2.22, -2.33, .72, .82, .64, .78); retro(m, .85, .90, 1.12); m.tri(caja(2.30, 0, .46, .12, 1.6, .18, .05), CROMO, MET)
def autobus(m):
    cuerpo(m, [(4.0, 1.12, 1.04, .34, 2.55, .16), (3.85, 1.20, 1.14, .30, 2.70, .16), (-3.85, 1.20, 1.14, .30, 2.70, .16), (-4.0, 1.12, 1.04, .34, 2.60, .16)])
    for s in (-1, 1):
        for i in range(6): x = 2.9-i*1.22; m.tri(caja(x, s*1.185, 1.75, 1.08, .06, .86, .02), CRIS, MET)
        m.tri(caja(-.1, s*1.20, .88, 7.4, .03, .34), B, P2)
    m.tri(caja(3.97, 0, 1.70, .08, 2.0, 1.05, .03), CRIS, MET); m.tri(caja(3.98, 0, 2.38, .08, 1.3, .22), '#ffd23a', (0, 0, .4, .5)); m.tri(caja(-3.98, 0, 1.85, .06, 1.7, .7), CRIS, MET)
    for x in (1.6, -1.8): m.tri(caja(x, 0, 2.76, 1.5, 1.4, .18, .05), '#d8dcdc')
    comun(m, 1.21, 2.6, -2.5, .46, 1.08, 4.0, -4.0, .70, .90, .86, .92)
COCHES = [utilitario, berlina, taxi, deportivo, furgon, camioneta, autobus]
def ao(p, n): return np.clip(.50+.55*np.clip((p[:, 2]-.2)/.8, 0, 1)+.1*n[:, 2], .35, 1)
def suelta(m, f=ao, arista=35, partes=None):
    b = m.buf(arista, f); T = np.concatenate(m.t); G = np.concatenate(m.g); ar = np.linalg.norm(np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]), axis=1) > 1e-9; g = np.repeat(G[ar], 3)
    for a, z, v in partes or []: b['c'][(g >= a) & (g < z), 3] = v
    return b

# personas (1,78 m; mira hacia +x) ------------------------------------------------------------
CAM, PAN, PIEL, PELO = (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1); NADA = (0, 0, 0, 0)
def el(cx, cy, z, rx, ry, n=10): t = np.linspace(0, 2*np.pi, n, endpoint=False); return np.stack([cx+rx*np.cos(t), cy+ry*np.sin(t), np.full(n, z)], 1)
def tronco(m, secs, mat, col=B, n=10): m.tri(np.concatenate(loft([el(*s, n=n) for s in secs])), col, mat)
def persona(tipo):
    m = Malla(); P = []; e = 1.12                             # cabeza y manos algo grandes: se leen mejor desde lejos
    def pieza(v, f): a = m.k; f(); P.append((a, m.k, v))
    falda, gordo = tipo == 'vestido', tipo == 'senor'; g = 1.22 if gordo else 1; h = .92 if tipo in ('mujer', 'vestido') else 1
    for s, v in ((-1, 200), (1, 160)):
        def pierna():
            y = s*.105; mat = PIEL if falda else PAN
            tronco(m, [(0, y, .90, .10, .095), (.01, y, .70, .098, .09), (0, y, .48, .075, .072), (0, y, .46, .075, .072), (-.01, y, .30, .07, .065), (0, y, .10, .052, .05)], mat, n=8)
            m.tri(caja(.045, y, .055, .29, .12, .11, .04), '#3a2e2a' if tipo != 'chico' else '#f4f4f0')
        pieza(v, pierna)
    for s, v in ((-1, 120), (1, 80)):
        def brazo():
            y = s*.235*h*g; tronco(m, [(0, y-s*.02, 1.46, .06, .06), (0, y, 1.40, .072, .068), (0, y+s*.03, 1.18, .058, .055), (.01, y+s*.035, 1.14, .055, .05)], CAM, n=8)
            tronco(m, [(.01, y+s*.035, 1.15, .046, .044), (.03, y+s*.04, .92, .038, .036)], PIEL if tipo in ('chico', 'mujer', 'vestido') else CAM, n=7); m.tri(ico(1)*np.array([.052, .045, .065])+np.array([.035, y+s*.04, .86]), B, PIEL)
        pieza(v, brazo)
    if falda: tronco(m, [(0, 0, .52, .27, .29), (0, 0, .80, .20, .22), (0, 0, 1.03, .125, .15), (0, 0, 1.30, .15, .19), (0, 0, 1.47, .11, .17), (0, 0, 1.52, .06, .07)], CAM, n=12)
    else:
        tronco(m, [(0, 0, .84, .12*g, .16*g), (0, 0, .95, .135*g, .18*g), (0, 0, 1.02, .13*g, .172*g)], PAN, n=12); tronco(m, [(.01*(g > 1), 0, .99, .14*g, .185*g), (.03*(g > 1), 0, 1.12, .135*g*(1.12 if gordo else 1), .172*g), (0, 0, 1.32, .15, .21*h), (0, 0, 1.46, .115, .19*h), (0, 0, 1.52, .06, .075)], CAM, n=12)
    tronco(m, [(0, 0, 1.49, .055, .055), (.01, 0, 1.58, .055, .055)], PIEL, n=8)
    c = np.array([.02, 0, 1.70]); m.tri(ico(2)*np.array([.115, .10, .135])*e+c, B, PIEL); m.tri(ico(0)*.025+c+np.array([.13, 0, -.01]), B, PIEL)
    for s in (-1, 1): m.tri(ico(0)*.017+c+np.array([.118, s*.045, .02]), '#201a18')
    T = ico(2)*np.array([.128, .115, .142])*e; q = T.mean(1); m.tri(T[(q[:, 2] > .035+.55*np.maximum(0, q[:, 0])) | (q[:, 0] < -.03)]+c+np.array([-.012, 0, .012]), B, PELO)
    if tipo == 'mujer': m.tri(ico(1)*np.array([.06, .06, .13])+c+np.array([-.17, 0, -.05]), B, PELO)
    if tipo == 'vestido': tronco(m, [(-.06, 0, 1.40, .07, .12), (-.05, 0, 1.55, .09, .14), (-.03, 0, 1.70, .12, .13)], PELO)
    if tipo == 'senor': tronco(m, [(.02, 0, 1.77, .25, .24), (.02, 0, 1.79, .25, .24)], NADA, '#e8d9b0', 14); tronco(m, [(.02, 0, 1.78, .14, .135), (.02, 0, 1.90, .115, .11)], NADA, '#e8d9b0', 12)
    if tipo == 'heroe':                                      # el recadero: gorra y mochila
        T = ico(2)*np.array([.140, .126, .13])*e; q = T.mean(1); m.tri(T[q[:, 2] > .02]+c+np.array([-.005, 0, .04]), '#d8322a'); tronco(m, [(.15, 0, 1.755, .13, .10), (.15, 0, 1.775, .13, .10)], NADA, '#b0241e')
        m.tri(caja(-.23, 0, 1.24, .20, .34, .44, .07), '#e8b22a'); m.tri(caja(-.34, 0, 1.18, .06, .24, .22, .025), '#c98e18')
    return m, P
def ao2(p, n): return np.clip(.62+.38*np.clip(p[:, 2]/1.3, 0, 1)+.06*n[:, 2], .4, 1)

# cosas que se pueden tirar ----------------------------------------------------------------
def cosas():
    o = {}
    m = Malla(); m.tri(caja(0, 0, .30, .62, .56, .58), '#c79a62'); m.tri(caja(0, 0, .595, .10, .57, .01), '#e4c998'); o['caja'] = m
    m = Malla(); m.tri(tubo((0, 0, 0), (0, 0, .85), .24, 12, .28), '#2f7a56', (0, 0, .4, 0)); m.tri(tubo((0, 0, .85), (0, 0, .93), .30, 12, .22), '#255f44', (0, 0, .4, 0)); o['cubo'] = m
    m = Malla(); m.tri(tubo((0, 0, 0), (0, 0, .42), .24, 10, .32), '#b8623a'); [m.tri(ico(1)*r+np.array(c), k) for r, c, k in ((.36, (0, 0, .72), '#4f8a36'), (.26, (.2, .12, .92), '#5f9a3c'), (.24, (-.18, -.12, .9), '#46802f'), (.09, (.25, -.15, .95), '#e8486a'), (.09, (-.1, .25, 1.0), '#e8486a'), (.08, (.05, -.05, 1.12), '#ffd84a'))]; o['maceta'] = m
    m = Malla(); m.tri(tubo((0, 0, 0), (0, 0, .70), .04, 6), NEG); m.tri(tubo((0, 0, .70), (0, 0, .74), .42, 14), '#f4f0e6', (0, 0, .5, 0)); m.tri(tubo((0, 0, 0), (0, 0, .04), .22, 10), NEG); m.tri(tubo((.1, .1, .74), (.1, .1, .84), .05, 8), '#ffffff'); m.tri(tubo((-.14, -.05, .74), (-.14, -.05, .92), .035, 7), '#d87a2a')
    for a in (0, 2.1, 4.2): c, s = np.cos(a)*.72, np.sin(a)*.72; R = rotz(a); m.tri(caja(0, 0, .44, .38, .38, .05, .02)@R.T+[c, s, 0], '#d8402f'); m.tri(caja(.18, 0, .68, .05, .38, .42, .02)@R.T+[c, s, 0], '#d8402f'); [m.tri(caja(x*.15, y*.15, .22, .04, .04, .44)@R.T+[c, s, 0], NEG) for x in (-1, 1) for y in (-1, 1)]
    o['mesa'] = m
    m = Malla(); q = np.random.default_rng(3); m.tri(caja(0, 0, .25, .95, .60, .06), '#a87442'); [m.tri(caja(*p), '#b98450') for p in ((0, .29, .42, .95, .04, .3), (0, -.29, .42, .95, .04, .3), (.46, 0, .42, .04, .6, .3), (-.46, 0, .42, .04, .6, .3))]; [m.tri(caja(x*.4, y*.24, .12, .06, .06, .24), '#8a5e34') for x in (-1, 1) for y in (-1, 1)]
    for i in range(5):
        for j in range(3): m.tri(ico(1)*.10+np.array([-.34+i*.17, -.18+j*.18, .50+q.uniform(0, .05)]), ('#ee7a22', '#e8562a', '#f2a02a')[(i+j) % 3], (0, 0, .4, 0))
    o['fruta'] = m
    m = Malla(); m.tri(ico(1), B, (1, 0, .2, 1)); o['luz'] = m
    return o
if __name__ == '__main__':
    for f in COCHES: m = Malla(); f(m); b = suelta(m, partes=[(a, z, 128) for a, z in m.dir]); b.tofile(f'{D}/m_{f.__name__}.bin'); print(f.__name__, len(b)//3)
    for t in ('chico', 'mujer', 'vestido', 'senor', 'heroe'): m, P = persona(t); b = suelta(m, ao2, 60, P); b.tofile(f'{D}/m_{t}.bin'); print(t, len(b)//3)
    for t, m in cosas().items(): b = suelta(m, lambda p, n: np.clip(.7+.3*p[:, 2]/.5, 0, 1)); b.tofile(f'{D}/m_{t}.bin'); print(t, len(b)//3)
