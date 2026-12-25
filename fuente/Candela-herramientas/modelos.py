"""Personas y cosas sueltas, y los coches de carrocerias.py -> ../Candela/datos/m_*.bin.  x = hacia delante, z = 0 en el suelo.  Formato de malla.py (32 bytes).
mat = pintura1, pintura2, brillo, luz. En color.a va qué pieza se mueve: 255 fija; coches: 128 rueda delantera; personas: 200 pierna izq, 160 pierna der, 120 brazo izq, 80 brazo der.
En las personas mat = camisa, pantalón, piel, pelo (cada una con su color)."""
import os, numpy as np
from malla import *
from carrocerias import COCHES, hazlo, oclusion
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Candela', 'datos')
P1, P2 = (1, 0, .75, 0), (0, 1, .6, 0); B = '#ffffff'; NEG = '#22252b'; CRIS = '#1b2935'; CROMO = '#d3d8df'; MET = (0, 0, 1, 0); FARO = (0, 0, 1, .5); LUZR = (0, 0, 1, .3)
def ao(p, n): return np.clip(.50+.55*np.clip((p[:, 2]-.2)/.8, 0, 1)+.1*n[:, 2], .35, 1)
def suelta(m, f=ao, arista=35, partes=None):
    b = m.buf(arista, f); T = np.concatenate(m.t); G = np.concatenate(m.g); ar = np.linalg.norm(np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]), axis=1) > 1e-9; g = np.repeat(G[ar], 3)
    for a, z, v in partes or []: b['c'][(g >= a) & (g < z), 3] = v
    return b

def corta(T, f):                                             # la parte de la malla donde f > 0, con el borde limpio
    from carrocerias import Casco
    s = Casco.__new__(Casco); s.T = np.concatenate([T, T], 2); s.parte(lambda p, n: f(p)); T = s.T[..., :3]; return T[f(T.mean(1)) > 0]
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
    T = corta(ico(2)*np.array([.128, .115, .142])*e, lambda p: np.maximum(p[..., 2]-.035-.55*np.maximum(0, p[..., 0]), -.03-p[..., 0])); m.tri(T+c+np.array([-.012, 0, .012]), B, PELO)
    if tipo == 'mujer': m.tri(ico(1)*np.array([.06, .06, .13])+c+np.array([-.17, 0, -.05]), B, PELO)
    if tipo == 'vestido': tronco(m, [(-.06, 0, 1.40, .07, .12), (-.05, 0, 1.55, .09, .14), (-.03, 0, 1.70, .12, .13)], PELO)
    if tipo == 'senor': tronco(m, [(.02, 0, 1.77, .25, .24), (.02, 0, 1.79, .25, .24)], NADA, '#e8d9b0', 14); tronco(m, [(.02, 0, 1.78, .14, .135), (.02, 0, 1.90, .115, .11)], NADA, '#e8d9b0', 12)
    if tipo == 'heroe':                                      # el recadero: gorra y mochila
        T = ico(2)*np.array([.140, .126, .13])*e; m.tri(corta(T, lambda p: p[..., 2]-.02)+c+np.array([-.005, 0, .04]), '#d8322a'); tronco(m, [(.15, 0, 1.755, .13, .10), (.15, 0, 1.775, .13, .10)], NADA, '#b0241e')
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
def gente(t): m, P = persona(t); b = suelta(m, ao2, 60, P); b['n'][:, 3] = np.round(255*np.clip(.30+.78*oclusion(b, 40, .5), .3, 1)); return b
def coche(k): return hazlo(COCHES[k])
if __name__ == '__main__':
    from multiprocessing import Pool
    G = ('chico', 'mujer', 'vestido', 'senor', 'heroe')
    with Pool(4) as p: a, c = p.map_async(gente, G), p.map(coche, range(len(COCHES))); a = a.get()
    for n, b in [*zip([f.__name__ for f in COCHES], c), *zip(G, a)]: b.tofile(f'{D}/m_{n}.bin'); print(n, len(b)//3)
    for t, m in cosas().items(): b = suelta(m, lambda p, n: np.clip(.7+.3*p[:, 2]/.5, 0, 1)); b.tofile(f'{D}/m_{t}.bin'); print(t, len(b)//3)
