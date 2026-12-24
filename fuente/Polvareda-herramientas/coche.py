"""Todoterreno en 3D (carrocería y rueda) -> ../Polvareda/datos/coche.bin, rueda.bin.  x = hacia delante."""
import os, numpy as np
from malla import *
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Polvareda', 'datos')
P1, P2 = (1, 0, .75, 0), (0, 1, .75, 0)          # pintura principal y secundaria
B = '#ffffff'; NEG = '#22252b'; GRIS = '#8d949e'; CRIS = '#16222e'
m = Malla()
# bajos y chasis
m.tri(np.concatenate(loft([anillo(x, w, w, .42, .74, .1) for x, w in ((-2.2, .7), (-1.9, .8), (1.9, .8), (2.2, .6))])), NEG)
# carrocería: capó, cabina inferior y caja
def cuerpo(secs, mat):
    for t in loft([anillo(*s) for s in secs]): m.tri(t, B, mat)
cuerpo([(2.28, .62, .55, .62, .95, .12), (2.12, .80, .74, .56, 1.08, .14), (1.4, .90, .80, .56, 1.22, .15), (.62, .94, .86, .56, 1.30, .15), (.5, .95, .88, .56, 1.30, .12)], P1)
cuerpo([(.55, .95, .90, .54, 1.30, .12), (-.85, .95, .90, .54, 1.30, .12)], P1)
# caja trasera (laterales y portón, abierta por arriba)
for s in (-1, 1): m.tri(caja(-1.52, s*.86, .93, 1.42, .16, .72, .06), B, P1)
m.tri(caja(-2.2, 0, .93, .14, 1.84, .72, .05), B, P1); m.tri(caja(-1.5, 0, .74, 1.4, 1.6, .1), '#33373f')
# cabina: cristales y techo
def pir(x0, x1, w0, z0, x2, x3, w1, z1):
    a = np.array([(x0, -w0, z0), (x1, -w0, z0), (x1, w0, z0), (x0, w0, z0)]); b = np.array([(x2, -w1, z1), (x3, -w1, z1), (x3, w1, z1), (x2, w1, z1)])
    return a, b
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
# rueda de repuesto tumbada en la caja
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
R = rueda()
m.une(rueda(.50, .30, 14), np.array([[1, 0, 0], [0, 0, 1], [0, 1, 0.]]), (-1.52, 0, .98))
def ao(p, n): return np.clip(.50+.55*np.clip((p[:, 2]-.35)/.9, 0, 1)+.1*n[:, 2], .35, 1)
b = m.buf(35, ao); b.tofile(os.path.join(D, 'coche.bin')); print('coche', len(b)//3, 'triángulos')
b = R.buf(40); b.tofile(os.path.join(D, 'rueda.bin')); print('rueda', len(b)//3)
