"""Coches en 3D: siete carrocerías y la rueda -> ../Polvareda/datos/coche_<id>.bin, rueda.bin.  x = hacia delante, z = 0 en el suelo.
Todas comparten ejes (x = ±1.42) y tamaño de choque; ancho y diámetro de cada rueda están en C.MODELOS (carrera.lua)."""
import os, numpy as np
from malla import *
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Polvareda', 'datos')
P1, P2 = (1, 0, .75, 0), (0, 1, .75, 0)          # pintura principal y secundaria
B = '#ffffff'; NEG = '#22252b'; GRIS = '#8d949e'; CRIS = '#16222e'; CROMO = '#d3d8df'
MET = (0, 0, 1, 0); FARO = (0, 0, 1, .75); LUZR = (0, 0, 1, .7)

# piezas comunes -------------------------------------------------------------
def cuerpo(m, secs, mat, color=B, k=3):
    for t in loft([anillo(*s, k=k) for s in secs]): m.tri(t, color, mat)
def pir(x0, x1, w0, z0, x2, x3, w1, z1):
    a = np.array([(x0, -w0, z0), (x1, -w0, z0), (x1, w0, z0), (x0, w0, z0)]); b = np.array([(x2, -w1, z1), (x3, -w1, z1), (x3, w1, z1), (x2, w1, z1)])
    return a, b
def cabina(m, a, b, medio=None, g=.05, mat=P1):
    """cristales entre las bases a y b, con montantes; medio = fracciones de los montantes laterales"""
    for i in range(4):
        j = (i+1) % 4; m.tri([a[i], a[j], b[j], a[i], b[j], b[i]], CRIS, MET); m.tri(tubo(a[i], b[i], g, 6), B, mat); m.tri(tubo(b[i], b[j], g, 6), B, mat)
    for f in medio or ():
        for i, j in ((0, 1), (3, 2)): m.tri(tubo(a[i]+(a[j]-a[i])*f, b[i]+(b[j]-b[i])*f, g*.85, 6), B, mat)
def numero(m, x, z, l=.76, w=1.1):
    q = [(x+l/2, -w/2, z), (x+l/2, w/2, z), (x-l/2, w/2, z), (x-l/2, -w/2, z)]; u = [(0, 0), (1, 0), (1, 1), (0, 1)]
    m.tri([q[0], q[1], q[2], q[0], q[2], q[3]], B, (0, 0, .5, 0), [u[0], u[1], u[2], u[0], u[2], u[3]])
def raya(m, pts, y, w, mat=P2):                    # banda pintada sobre el capó, a los dos lados (y = 0: una sola)
    for s in ((-1, 1) if y else (1,)):
        P = np.array([[(x, s*y-w/2, z+.012), (x, s*y+w/2, z+.012)] for x, z in pts]); m.tri(rejilla(P), B, mat)
def aletas(m, R, y0, y1, zc=.56, mat=P1, xs=(1.42, -1.42), a0=12, a1=168, cae=.05):
    for x in xs:
        for s in (-1, 1):
            t = np.linspace(np.radians(a0), np.radians(a1), 11)
            ext = np.stack([x+R*np.cos(t), np.full(11, s*y1), zc+R*np.sin(t)*.98], 1); inn = ext.copy(); inn[:, 1] = s*y0; inn[:, 2] += cae
            baj = ext.copy(); baj[:, 0] = x+(R-.07)*np.cos(t); baj[:, 2] = zc-.06+(R-.07)*np.sin(t)*.98
            m.tri(rejilla(np.stack([inn, ext, baj], 0)), B, mat)
def bola(m, c, r, color, mat, esc=(1, 1, 1)): m.tri(ico(2)*r*np.array(esc)+np.array(c), color, mat)
def faro(m, x, y, z, r=.13):                       # faro redondo
    m.tri(tubo((x-.10, y, z), (x+.02, y, z), r*1.18, 12), GRIS, MET); m.tri(tubo((x, y, z), (x+.05, y, z), r, 12), '#fff3cf', FARO)
def pilotos(m, x, y, z, ly=.2, lz=.2):
    for s in (-1, 1): m.tri(caja(x, s*y, z, .07, ly, lz, .02), '#ff2a1c', LUZR)
def bajos(m, w=.8, x0=-2.2, x1=2.2): m.tri(np.concatenate(loft([anillo(x, a, a, .42, .74, .1) for x, a in ((x0, w*.88), (x0+.3, w), (x1-.3, w), (x1, w*.75))])), NEG)
def casco(m, x, y, z): bola(m, (x, y, z), .19, B, P2); m.tri(caja(x+.12, y, z+.01, .14, .26, .10, .04), CRIS, MET); m.tri(caja(x-.05, y, z-.32, .26, .42, .4, .1), '#3a4150')
def motor(m, x, z, e=1.):                          # motor a la vista con tapas y colectores
    m.tri(caja(x, 0, z, .74*e, .46*e, .30*e, .04), '#6d747e', MET)
    for s in (-1, 1):
        m.tri(caja(x, s*.25*e, z+.13*e, .70*e, .20*e, .16*e, .05), CROMO, MET)
        for i in range(4): m.tri(tubo((x+(.27-.18*i)*e, s*.30*e, z), (x+(.22-.18*i)*e, s*.50*e, z-.22*e), .045*e, 6), CROMO, MET)
def ao(p, n): return np.clip(.50+.55*np.clip((p[:, 2]-.35)/.9, 0, 1)+.1*n[:, 2], .35, 1)

def rueda(r=.56, w=.44, tacos=18):
    o = Malla(); n = tacos*2; t = np.linspace(0, 2*np.pi, n, endpoint=False)
    def aro(rad, y): return np.stack([rad*np.cos(t), np.full(n, y) if np.isscalar(y) else y, rad*np.sin(t)], 1)
    k = np.where(np.arange(n) % 2 == 0, 1., .915)
    h = w/2
    P = np.stack([aro(r*.60, -h*.85), aro(r*.90, -h), aro(r*k, -h*.72), aro(r*np.roll(k, 1), 0), aro(r*k, h*.72), aro(r*.90, h), aro(r*.60, h*.85)], 0)
    P = np.concatenate([P, P[:, :1]], 1); o.tri(rejilla(P), '#2a2826', (0, 0, .12, 0))
    for s in (-1, 1):
        A = aro(r*.60, s*h*.85); C = aro(r*.52, s*h*.62); Q = np.stack([A, C], 0); Q = np.concatenate([Q, Q[:, :1]], 1); o.tri(rejilla(Q), '#c9ced6', (0, 0, 1, 0))
        o.tri(abanico(C), '#5a6068', (0, 0, .7, 0))
        for i in range(5):
            a = i*2*np.pi/5; o.tri(tubo((0, s*h*.68, 0), (r*.54*np.cos(a), s*h*.72, r*.54*np.sin(a)), .055, 5), '#d6dae0', (0, 0, 1, 0))
        o.tri(tubo((0, s*h*.6, 0), (0, s*h*.86, 0), .10, 8), '#d6dae0', (0, 0, 1, 0))
    return o

# modelos ---------------------------------------------------------------------
def camioneta(m):
    # bajos y chasis
    m.tri(np.concatenate(loft([anillo(x, w, w, .42, .74, .1) for x, w in ((-2.2, .7), (-1.9, .8), (1.9, .8), (2.2, .6))])), NEG)
    # carrocería: capó, cabina inferior y caja
    cuerpo(m, [(2.28, .62, .55, .62, .95, .12), (2.12, .80, .74, .56, 1.08, .14), (1.4, .90, .80, .56, 1.22, .15), (.62, .94, .86, .56, 1.30, .15), (.5, .95, .88, .56, 1.30, .12)], P1)
    cuerpo(m, [(.55, .95, .90, .54, 1.30, .12), (-.85, .95, .90, .54, 1.30, .12)], P1)
    # caja trasera (laterales y portón, abierta por arriba)
    for s in (-1, 1): m.tri(caja(-1.52, s*.86, .93, 1.42, .16, .72, .06), B, P1)
    m.tri(caja(-2.2, 0, .93, .14, 1.84, .72, .05), B, P1); m.tri(caja(-1.5, 0, .74, 1.4, 1.6, .1), '#33373f')
    # cabina: cristales y techo
    a, b = pir(-.86, .60, .86, 1.27, -.66, .02, .70, 1.80)
    for i in range(4):
        j = (i+1) % 4; m.tri([a[i], a[j], b[j], a[i], b[j], b[i]], CRIS, (0, 0, 1, 0))
    for i in range(4): m.tri(tubo(a[i], b[i], .055, 6), B, P1)
    m.tri(tubo((a[0]+a[1])/2+[-.1, 0, 0], (b[0]+b[1])/2+[-.05, 0, 0], .045, 6), B, P1); m.tri(tubo((a[2]+a[3])/2+[-.05, 0, 0], (b[2]+b[3])/2+[-.05, 0, 0], .045, 6), B, P1)
    m.tri(caja(-.33, 0, 1.83, .84, 1.52, .13, .06), B, P2)
    # número en el techo y en el capó una franja
    z = 1.905; q = [(.05, -.55, z), (.05, .55, z), (-.71, .55, z), (-.71, -.55, z)]; u = [(0, 0), (1, 0), (1, 1), (0, 1)]
    m.tri([q[0], q[1], q[2], q[0], q[2], q[3]], B, (0, 0, .5, 0), [u[0], u[1], u[2], u[0], u[2], u[3]])
    for s in (-1, 1):
        p = [(2.10, .27, 1.092), (1.4, .30, 1.234), (.60, .33, 1.314)]
        P = np.array([[(x, s*(y-.13), zz+.004), (x, s*(y+.13), zz+.004)] for x, y, zz in p]); m.tri(rejilla(P), B, P2)
    m.tri(caja(1.2, 0, 1.29, .5, .34, .12, .05), NEG, (0, 0, .4, 0))      # toma de aire
    # aletas sobre las ruedas
    for x in (1.42, -1.42):
        for s in (-1, 1):
            t = np.linspace(np.radians(12), np.radians(168), 11); R = .70
            ext = np.stack([x+R*np.cos(t), np.full(11, s*1.20), .56+R*np.sin(t)*.98], 1); inn = ext.copy(); inn[:, 1] = s*.80; inn[:, 2] += .05
            baj = ext.copy(); baj[:, 0] = x+(R-.07)*np.cos(t); baj[:, 2] = .50+(R-.07)*np.sin(t)*.98
            m.tri(rejilla(np.stack([inn, ext, baj], 0)), B, P1)
    # parachoques, defensa, faros
    m.tri(caja(2.36, 0, .62, .2, 1.56, .24, .08), NEG); m.tri(caja(-2.36, 0, .62, .2, 1.7, .2, .07), NEG)
    for y in (-.42, .42): m.tri(tubo((2.45, y, .6), (2.40, y, 1.05), .04, 6), GRIS, (0, 0, 1, 0))
    m.tri(tubo((2.40, -.5, 1.05), (2.40, .5, 1.05), .04, 6), GRIS, (0, 0, 1, 0))
    for s in (-1, 1):
        m.tri(caja(2.18, s*.60, .88, .14, .24, .17, .04), '#fff3cf', (0, 0, 1, .75)); m.tri(caja(-2.28, s*.76, 1.05, .06, .2, .26, .02), '#ff2a1c', (0, 0, 1, .7))
        m.tri(caja(.35, s*1.02, 1.38, .1, .2, .16, .03), NEG)              # retrovisores
        m.tri(tubo((-1.95, s*.45, .50), (-2.45, s*.48, .55), .07, 8), GRIS, (0, 0, 1, 0))  # escapes
    # barra de luces y jaula
    m.tri(caja(.12, 0, 1.96, .13, 1.24, .1, .03), NEG)
    for y in (-.45, -.15, .15, .45): m.tri(caja(.17, y, 1.98, .12, .22, .17, .05), '#ffe9a8', (0, 0, 1, .6))
    for s in (-1, 1): m.tri(tubo((-.80, s*.74, 1.80), (-1.95, s*.80, 1.27), .05, 7), GRIS, (0, 0, .9, 0))
    m.tri(tubo((-.90, -.74, 1.76), (-.90, .74, 1.76), .05, 7), GRIS, (0, 0, .9, 0)); m.tri(tubo((-1.40, -.77, 1.53), (-1.40, .77, 1.53), .045, 7), GRIS, (0, 0, .9, 0))
    m.une(rueda(.50, .30, 14), TUMBADA, (-1.52, 0, .98))

def buggy(m):
    cuerpo(m, [(2.22, .20, .16, .52, .70, .06), (1.9, .32, .28, .46, .82, .08), (.95, .50, .46, .40, .98, .10), (.5, .62, .60, .40, 1.04, .10), (-.75, .64, .62, .40, 1.06, .10), (-1.15, .52, .48, .44, .98, .10)], P1)
    raya(m, [(2.1, .765), (1.9, .82), (.95, .98), (.55, 1.03)], 0, .30)
    m.tri(caja(-.12, 0, 1.03, 1.05, 1.02, .08, .03), '#14161a')
    for s in (-1, 1):
        m.tri(caja(-.42, s*.27, 1.20, .16, .42, .60, .07), '#33373f'); casco(m, -.18, s*.27, 1.46)
        # jaula
        for a, b in (((.62, .58, 1.02), (.18, .50, 1.80)), ((.18, .50, 1.80), (-.70, .50, 1.86)), ((-.70, .50, 1.86), (-.78, .62, 1.02)), ((-.70, .50, 1.86), (-1.95, .40, 1.02)), ((-1.95, .40, 1.02), (-1.1, .50, .62)), ((.62, .58, 1.02), (-.78, .62, 1.34)), ((-1.32, .45, 1.44), (-.78, .62, 1.06))):
            m.tri(tubo((a[0], s*a[1], a[2]), (b[0], s*b[1], b[2]), .055, 7), B, P2)
        # brazos y amortiguadores
        for x, xi in ((1.42, 1.62), (1.42, 1.18), (-1.42, -1.1), (-1.42, -1.75)): m.tri(tubo((xi, s*.34, .60), (x, s*.86, .54), .04, 6), GRIS, MET)
        for x in (1.42, -1.42): m.tri(tubo((x, s*.36, 1.10 if x < 0 else .92), (x, s*.78, .60), .065, 8), '#e8b21c', MET)
        m.tri(tubo((-1.5, s*.18, .95), (-2.3, s*.24, 1.36), .07, 8), CROMO, MET); faro(m, 1.62, s*.30, 1.0, .12)
    for x, z in ((.18, 1.80), (-.70, 1.86), (-1.95, 1.02)): m.tri(tubo((x, -.50 if x > -1 else -.40, z), (x, .50 if x > -1 else .40, z), .055, 7), B, P2)
    m.tri(caja(-.26, 0, 1.90, .90, 1.06, .05, .02), B, P1); numero(m, -.26, 1.932, .74, .94)
    motor(m, -1.52, .98, .95); m.tri(caja(-1.98, 0, .66, .10, 1.0, .12, .03), NEG); pilotos(m, -2.0, .36, .84, .16, .12)
    m.tri(tubo((2.28, -.42, .62), (2.28, .42, .62), .05, 7), GRIS, MET)
    for s in (-1, 1): m.tri(tubo((2.28, s*.42, .62), (1.7, s*.30, .58), .045, 6), GRIS, MET)

def bolido(m):
    bajos(m, .62)
    cuerpo(m, [(2.24, .40, .36, .50, .98, .08), (1.9, .46, .43, .48, 1.06, .09), (.5, .62, .58, .48, 1.14, .09), (.05, .84, .78, .48, 1.18, .10)], P1)
    cuerpo(m, [(.08, .86, .80, .48, 1.18, .10), (-1.3, .90, .82, .48, 1.20, .12), (-1.95, .84, .72, .50, 1.12, .16), (-2.32, .66, .52, .56, .92, .12)], P1)
    m.tri(caja(2.25, 0, .78, .06, .62, .42, .03), CROMO, MET)
    for y in (-.2, -.1, 0, .1, .2): m.tri(caja(2.29, y, .78, .03, .04, .36), NEG)
    # motor que asoma por el capó, con compresor
    motor(m, 1.15, 1.16, 1.05); m.tri(caja(1.15, 0, 1.44, .62, .34, .22, .05), CROMO, MET); m.tri(caja(1.20, 0, 1.62, .46, .46, .17, .06), B, P2); m.tri(caja(1.44, 0, 1.62, .03, .36, .10), NEG)
    m.tri(tubo((.84, 0, 1.44), (.70, 0, 1.10), .05, 6), NEG)
    a, b = pir(-1.42, .02, .76, 1.17, -1.05, -.36, .58, 1.62); cabina(m, a, b, (.5,)); m.tri(caja(-.70, 0, 1.65, .78, 1.22, .09, .05), B, P2); numero(m, -.70, 1.70, .68, 1.0)
    for s in (-1, 1):
        m.tri(tubo((1.0, s*.76, .72), (-.55, s*.98, .56), .085, 9), CROMO, MET)       # escape lateral
        for i in range(4): m.tri(tubo((1.48-.2*i, s*.52, 1.0), (.95-.2*i, s*.79, .70), .05, 6), CROMO, MET)
        faro(m, 1.98, s*.58, .98, .14); m.tri(tubo((1.9, s*.44, .9), (1.9, s*.58, .98), .035, 6), GRIS, MET)
        # llamas pintadas en los costados
        for x0, l, z in ((.0, 1.05, 1.02), (-.05, .75, .88), (-.05, .5, .74)): m.tri([(x0, s*(.865), z-.07), (x0, s*(.855), z+.07), (x0-l, s*.915, z)], B, P2)
    aletas(m, .66, .86, 1.16, xs=(1.42,), a0=25, a1=155, mat=P2); aletas(m, .78, .80, 1.24, xs=(-1.42,), zc=.60, a0=8, a1=172)
    pilotos(m, -2.32, .42, .82, .16, .14); m.tri(caja(-2.40, 0, .60, .1, 1.3, .12, .05), CROMO, MET); m.tri(caja(2.36, 0, .56, .1, 1.1, .12, .05), CROMO, MET)

def flecha(m):
    bajos(m, .84)
    cuerpo(m, [(2.42, .74, .70, .44, .66, .08), (2.25, .90, .84, .40, .84, .10), (1.3, .97, .88, .40, 1.04, .12), (.6, .98, .90, .40, 1.12, .12), (-1.6, .98, .90, .40, 1.18, .12), (-2.22, .94, .84, .44, 1.14, .12), (-2.36, .84, .76, .52, 1.02, .10)], P1)
    a, b = pir(-1.95, 1.0, .85, 1.08, -1.15, .02, .64, 1.62); cabina(m, a, b, (.42,)); m.tri(caja(-.56, 0, 1.65, 1.16, 1.34, .08, .04), B, P1); numero(m, -.62, 1.70, .74, 1.08)
    m.tri(caja(-.06, 0, 1.73, .26, .40, .12, .05), NEG, (0, 0, .6, 0))
    raya(m, [(2.22, .86), (1.3, 1.04), (1.02, 1.075)], .46, .34); raya(m, [(2.22, .86), (1.3, 1.04), (1.02, 1.075)], 0, .16)
    for s in (-1, 1):
        # banda diagonal en los costados
        m.tri([(.55, s*.975, .62), (.15, s*.975, .62), (-.55, s*.95, 1.02), (.55, s*.975, .62), (-.55, s*.95, 1.02), (-.15, s*.95, 1.02)], B, P2)
        m.tri(caja(-2.08, s*.62, 1.36, .34, .05, .44, .015), NEG); m.tri(caja(-2.12, s*1.0, 1.60, .62, .05, .34, .02), B, P1)
        m.tri(caja(2.34, s*.62, .76, .12, .36, .13, .04), '#fff3cf', FARO); m.tri(caja(.70, s*1.02, 1.18, .12, .22, .14, .04), B, P1)
        m.tri(tubo((-2.2, s*.18, .52), (-2.48, s*.18, .52), .08, 9), CROMO, MET)
        m.tri(caja(-1.95, s*1.12, .34, .04, .34, .40), NEG)
    m.tri(caja(-2.14, 0, 1.62, .52, 1.96, .06, .025), B, P2)                                # alerón
    m.tri(caja(2.38, 0, .98, .10, 1.16, .20, .05), NEG)
    for y in (-.42, -.14, .14, .42): faro(m, 2.44, y, .98, .125)
    m.tri(caja(2.40, 0, .46, .22, 1.70, .10, .04), NEG); pilotos(m, -2.36, .66, .94, .34, .12)
    aletas(m, .70, .84, 1.24, a0=5, a1=175, cae=.10)

def mariquita(m):
    bajos(m, .64)
    cuerpo(m, [(2.12, .24, .18, .56, .74, .07), (1.92, .46, .36, .50, .98, .16), (1.5, .60, .50, .48, 1.16, .22), (.95, .72, .62, .48, 1.25, .22), (.5, .80, .72, .48, 1.28, .18), (-.9, .82, .74, .48, 1.30, .18), (-1.5, .72, .56, .50, 1.22, .24), (-1.95, .50, .32, .54, .98, .18), (-2.14, .30, .20, .58, .78, .08)], P1, k=4)
    cuerpo(m, [(.80, .66, .56, 1.18, 1.24, .02), (.42, .72, .52, 1.18, 1.62, .14), (.05, .74, .56, 1.18, 1.80, .22), (-.45, .74, .56, 1.18, 1.84, .24), (-.95, .72, .52, 1.18, 1.70, .22), (-1.45, .60, .40, 1.14, 1.36, .10)], MET, CRIS, 4)
    cuerpo(m, [(.34, .54, .46, 1.60, 1.665, .03), (.05, .62, .50, 1.64, 1.86, .10), (-.45, .64, .52, 1.66, 1.905, .12), (-.92, .60, .46, 1.60, 1.76, .08), (-1.12, .54, .40, 1.50, 1.64, .06)], P1, k=4)
    for s in (-1, 1):
        for a, b in (((.80, .64, 1.24), (.36, .52, 1.66)), ((-.32, .755, 1.24), (-.32, .60, 1.76)), ((-1.42, .56, 1.24), (-1.05, .52, 1.62))): m.tri(tubo((a[0], s*a[1], a[2]), (b[0], s*b[1], b[2]), .055, 7), B, P1)
        bola(m, (1.98, s*.80, .98), .19, B, P1, (1.2, 1, 1)); faro(m, 2.16, s*.80, .98, .15)
        m.tri(caja(0, s*.95, .56, 1.5, .26, .09, .04), NEG)                            # estribos
        bola(m, (-2.02, s*.86, .92), .11, '#ff2a1c', LUZR); m.tri(tubo((-1.9, s*.22, .56), (-2.42, s*.26, .74), .06, 8), CROMO, MET)
    aletas(m, .76, .58, 1.20, zc=.54, a0=-4, a1=184, cae=.0, mat=P2)
    raya(m, [(1.88, .995), (1.5, 1.16), (.95, 1.25), (.84, 1.262)], 0, .34)
    numero(m, -.40, 1.918, .66, .84); motor(m, -1.72, 1.12, .62)
    m.tri(caja(.60, 0, 1.76, .10, 1.0, .08, .03), NEG)
    for y in (-.34, 0, .34): faro(m, .66, y, 1.82, .11)
    m.tri(tubo((2.30, -.60, .66), (2.30, .60, .66), .055, 7), CROMO, MET); m.tri(tubo((-2.30, -.56, .66), (-2.30, .56, .66), .055, 7), CROMO, MET)

def furgoneta(m):
    bajos(m, .86)
    cuerpo(m, [(2.38, .84, .80, .46, 1.00, .12), (2.28, .95, .90, .42, 1.22, .14), (1.95, .98, .93, .42, 1.32, .12), (-2.25, .98, .93, .42, 1.32, .12), (-2.34, .92, .88, .46, 1.26, .10)], P2)
    a, b = pir(.55, 2.12, .93, 1.28, .62, 1.52, .84, 2.06); cabina(m, a, b, (.30,), .06)
    cuerpo(m, [(1.60, .82, .76, 1.96, 2.12, .06), (1.30, .90, .84, 1.96, 2.24, .10), (.62, .96, .88, 1.28, 2.28, .12), (-2.20, .96, .88, 1.28, 2.28, .12), (-2.32, .90, .82, 1.30, 2.20, .10)], P1)
    numero(m, -.10, 2.293, .84, 1.22)
    for s in (-1, 1):
        # cubito de hielo pintado en cada costado, puertas y retrovisores
        m.tri(caja(-.75, s*.955, 1.76, .66, .05, .62, .02), B, P2); m.tri(caja(-.75, s*.975, 1.76, .40, .05, .38, .02), '#bfeaff', MET)
        m.tri(caja(1.86, s*1.08, 1.60, .08, .16, .30, .04), NEG); m.tri(caja(2.36, s*.66, .86, .08, .26, .24, .05), '#fff3cf', FARO)
        m.tri(tubo((-2.30, s*.80, 1.36), (-2.30, s*.80, 2.10), .035, 6), GRIS, MET)
    m.tri(caja(2.40, 0, .84, .05, .84, .20, .03), NEG); m.tri(caja(2.44, 0, .52, .16, 1.80, .20, .07), CROMO, MET); m.tri(caja(-2.42, 0, .54, .14, 1.80, .18, .06), CROMO, MET)
    m.tri(caja(-1.50, 0, 2.40, .84, 1.10, .28, .08), '#c4cad2', MET); m.tri(tubo((-1.50, 0, 2.53), (-1.50, 0, 2.57), .34, 16), NEG)      # equipo de frío
    for y in (-.50, -.17, .17, .50): faro(m, 1.40, y, 2.34, .12)
    m.tri(caja(1.33, 0, 2.27, .1, 1.3, .06, .02), NEG); pilotos(m, -2.35, .74, 1.10, .2, .26)
    m.tri(tubo((-2.0, -.6, .44), (-2.5, -.62, .46), .07, 8), CROMO, MET)
    aletas(m, .70, .90, 1.22, a0=8, a1=172, mat=P2)

def todoterreno(m):
    bajos(m, .80)
    m.tri(caja(1.42, 0, .94, 1.60, 1.36, .62, .07), B, P1); m.tri(caja(-.80, 0, .92, 2.86, 1.80, .72, .07), B, P1)
    a, b = pir(-2.18, .56, .87, 1.27, -2.10, .22, .80, 1.90); cabina(m, a, b, (.36, .70), .06)
    m.tri(caja(-.94, 0, 1.94, 2.42, 1.70, .10, .04), B, P2); numero(m, -.32, 1.995, .84, 1.2)
    # baca con bidón y caja
    for s in (-1, 1): m.tri(tubo((-2.08, s*.72, 2.12), (-.92, s*.72, 2.12), .035, 6), NEG); m.tri(tubo((.16, s*.74, 1.94), (.16, s*.74, 2.10), .03, 6), NEG)
    for x in (-2.08, -1.5, -.92): m.tri(tubo((x, -.72, 2.12), (x, .72, 2.12), .035, 6), NEG)
    m.tri(caja(-1.70, -.34, 2.18, .56, .52, .34, .06), '#c03a22', (0, 0, .5, 0)); m.tri(caja(-1.42, .36, 2.16, .76, .50, .28, .04), '#7a6a48')
    m.tri(caja(2.24, 0, 1.0, .05, 1.0, .42, .03), NEG)
    for y in (-.24, -.12, 0, .12, .24): m.tri(caja(2.275, y, 1.0, .03, .05, .36), B, P1)
    for s in (-1, 1):
        for x, l in ((1.45, 1.56), (-1.45, 1.40)): m.tri(caja(x, s*1.00, 1.23, l, .46, .08, .03), NEG, (0, 0, .4, 0)); m.tri(caja(x-l/2+.03, s*1.00, 1.05, .07, .44, .34, .02), NEG, (0, 0, .4, 0))
        faro(m, 2.25, s*.48, 1.02, .16); m.tri(caja(0, s*.99, .50, 1.3, .22, .08, .03), NEG); m.tri(caja(.52, s*1.02, 1.42, .1, .22, .2, .04), NEG)
        m.tri(caja(-.3, s*.905, .98, .95, .02, .22), B, P2); m.tri(tubo((2.50, s*.30, .5), (2.46, s*.30, 1.0), .045, 6), GRIS, MET)
    m.tri(tubo((2.46, -.30, 1.0), (2.46, .30, 1.0), .045, 6), GRIS, MET)
    m.tri(tubo((.72, .80, 1.20), (.34, .92, 1.98), .06, 8), NEG); m.tri(caja(.36, .92, 2.06, .20, .16, .14, .04), NEG)           # tubo de respiración
    m.tri(caja(2.36, 0, .62, .22, 1.80, .24, .05), NEG); m.tri(caja(-2.30, 0, .60, .16, 1.80, .20, .05), NEG)
    raya(m, [(2.18, 1.25), (.66, 1.25)], .36, .22); pilotos(m, -2.26, .78, 1.08, .16, .26)
    m.une(rueda(.44, .26, 14), DEPIE, (-2.40, 0, 1.22))
    m.tri(caja(.26, 0, 2.04, .1, 1.3, .08, .03), NEG)
    for y in (-.48, -.16, .16, .48): faro(m, .32, y, 2.10, .12)

MODELOS = [camioneta, buggy, bolido, flecha, mariquita, furgoneta, todoterreno]
TUMBADA = np.array([[1, 0, 0], [0, 0, 1], [0, 1, 0.]]); DEPIE = np.array([[0, 1, 0], [1, 0, 0], [0, 0, 1.]])
if __name__ == '__main__':
    for f in MODELOS:
        m = Malla(); f(m); b = m.buf(35, ao); b.tofile(os.path.join(D, f'coche_{f.__name__}.bin')); print(f.__name__, len(b)//3, 'triángulos')
    b = rueda().buf(40); b.tofile(os.path.join(D, 'rueda.bin')); print('rueda', len(b)//3)
