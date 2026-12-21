"""Pega un futbolista renderizado en alta resolución sobre el fondo de la carátula.
   python3 portada.py fondo.png salida.png"""
import sys, math
import numpy as np
from PIL import Image
import sprites as S
S.CELL, S.SS, S.PXM = 380, 2, 140.0
S.N = S.CELL*S.SS
J = S.heading(S.frameJoints('strike'), -2*2*math.pi/8 + .35)
P, F = S.build(J)
geo = S.render(P, F)
L = S.layers(geo, S.materials(P, F, geo, 'stripes'))
L.update(S.common(geo))
cols = {'skin': (.85, .64, .48), 'hair': (.12, .08, .06), 'hands': (.85, .64, .48), 'shirt': (.1, .3, .62),
        'shirt2': (.66, .07, .29), 'shorts': (.1, .3, .62), 'socks': (.1, .3, .62), 'boots': (.08, .08, .1)}
bg = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float)/255
C = S.CELL
img = np.zeros((C, C, 3)); alpha = np.zeros((C, C, 1))
sd = L['shadow'][1][..., None]
alpha = sd*.38
o = L['outline'][1][..., None]
img = img*(1 - o*.7); alpha = alpha + o*.7*(1 - alpha)
for n in ['boots', 'socks', 'skin', 'shorts', 'shirt', 'shirt2', 'hands', 'hair']:
    sh, a = L[n]; a = a[..., None]
    img = img*(1 - a) + sh[..., None]*np.array(cols[n])*a
    alpha = alpha + a*(1 - alpha)
img = np.clip(img + L['spec'][1][..., None]*.45, 0, 1)
x0, y0 = 10, 105
reg = bg[y0:y0 + C, x0:x0 + C]
h, w = reg.shape[:2]
reg[:] = reg*(1 - alpha[:h, :w]) + img[:h, :w]*alpha[:h, :w]
Image.fromarray((bg*255).astype(np.uint8)).save(sys.argv[2])
