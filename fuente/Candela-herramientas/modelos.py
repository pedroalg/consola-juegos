"""Los coches de carrocerias.py y la bombilla de los semáforos (la gente y las cosas, en gente.py) -> ../Candela/datos/m_*.bin.  x = hacia delante, z = 0 en el suelo.  Formato de malla.py (32 bytes).
mat = pintura1, pintura2, brillo, luz. En color.a va qué pieza se mueve: 255 fija; coches: 128 rueda delantera; personas: 200 pierna izq, 160 pierna der, 120 brazo izq, 80 brazo der."""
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

def coche(k): return hazlo(COCHES[k])
if __name__ == '__main__':
    from multiprocessing import Pool
    with Pool(4) as p: c = p.map(coche, range(len(COCHES)))
    m = Malla(); m.tri(ico(1), '#ffffff', (1, 0, .2, 1)); c.append(suelta(m, lambda p, n: np.clip(.7+.3*p[:, 2]/.5, 0, 1)))
    for n, b in zip([*(f.__name__ for f in COCHES), 'luz'], c): b.tofile(f'{D}/m_{n}.bin'); print(n, len(b)//3)
