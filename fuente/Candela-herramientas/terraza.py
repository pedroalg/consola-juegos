"""Velador y silla de terraza de aluminio, con volumen (cosas sueltas del juego: se apartan, y un coche las manda por los aires)
python3 terraza.py   -> ../Candela/datos/m_velador.bin y m_silla.bin   (usa las piezas de gente.py; no toca nada más)"""
import numpy as np
from gente import *
ALU, ALU2, GRIS = '#cfd3d6', '#b4b9bd', '#8f959a'; BR = (0, 0, .55, 0)
def hecho(m): return suelta(m, lambda p, n: np.clip(.62+.38*p[:, 2]/.6, 0, 1), 35)
def velador():
    m = Malla(); m.tri(tubo((0, 0, .03), (0, 0, .71), .032, 8), ALU2, BR); m.tri(tubo((0, 0, 0), (0, 0, .035), .21, 14, .17), GRIS, BR)
    t = np.linspace(0, 2*np.pi, 15); c, s = np.cos(t), np.sin(t); m.tri([[(0, 0, .036), (.17*c[j], .17*s[j], .036), (.17*c[j+1], .17*s[j+1], .036)] for j in range(14)], GRIS, BR)
    m.tri(tubo((0, 0, .71), (0, 0, .74), .345, 20), ALU2, BR); t = np.linspace(0, 2*np.pi, 21); c, s = np.cos(t), np.sin(t)
    m.tri([[(0, 0, .741), (.345*c[j], .345*s[j], .741), (.345*c[j+1], .345*s[j+1], .741)] for j in range(20)], '#dfe2e4', (0, 0, .7, 0))
    m.tri([[(0, 0, .744), (.27*c[j], .27*s[j], .744), (.27*c[j+1], .27*s[j+1], .744)] for j in range(20)], '#c6cacd', (0, 0, .7, 0)); return hecho(m)
def silla():                                                    # el respaldo, hacia +x (como las de la mesa de siempre)
    m = Malla(); r = .013
    for y in (-.21, .21):
        m.tri(tubo((-.19, y, 0), (-.17, y, .66), r, 6), ALU, BR)                                   # pata de delante, que sube hasta el brazo
        m.tri(tubo((.22, y*.95, 0), (.17, y*.95, .45), r, 6), ALU, BR); m.tri(tubo((.17, y*.95, .45), (.25, y*.95, .86), r, 6), ALU, BR)   # pata de atrás y montante del respaldo
        m.tri(tubo((-.17, y, .66), (.215, y*.95, .66), r, 6), ALU, BR); m.tri(caja(.02, y, .672, .34, .045, .014), ALU2, BR)                # brazo
    m.tri(caja(0, 0, .45, .40, .40, .022), ALU2, BR)
    for k in range(5): m.tri(caja(-.16+k*.08, 0, .463, .055, .37, .008), '#dde0e2', (0, 0, .7, 0))                                        # lamas del asiento
    for z in (.60, .70, .80): x = .17+.08*(z-.45)/.41; m.tri(caja(x-.012, 0, z, .012, .40, .062), '#dde0e2', (0, 0, .7, 0))               # lamas del respaldo
    m.tri(tubo((.25, -.2, .86), (.25, .2, .86), r, 6), ALU, BR); return hecho(m)
for n, b in (('velador', velador()), ('silla', silla())): b.tofile(f'{D}/m_{n}.bin'); print(n, len(b)//3, 'triángulos')
