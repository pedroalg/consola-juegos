"""Pone en el atlas y en los suelos las láminas generadas con ElevenLabs. Uso, siempre después de texturas.py:
python3 laminas.py <carpeta con fachadas.png, materiales.png y suelos.png>"""
import sys, numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
from texturas import CEL, D, N, guarda, ruidop
O = sys.argv[1]; S = 512
abre = lambda n: np.asarray(Image.open(f'{O}/{n}.png').convert('RGB')).astype('f4')
escala = lambda a, w, h: np.asarray(Image.fromarray(np.clip(a, 0, 255).astype('u1')).resize((w, h), Image.LANCZOS)).astype('f4')
def cose(a, m, ejes=(0, 1)):                                   # repetible: funde m píxeles de un borde con el contrario
    for e in ejes:
        a = np.moveaxis(a, e, 0); t = np.linspace(0, 1, m)[:, None, None]; b = a[:len(a)-m].copy(); b[:m] = a[:m]*t+a[len(a)-m:]*(1-t); a = np.moveaxis(b, 0, e)
    return a
def ajusta(a, media, contraste=1, cuanto=.75):                 # acerca el color medio al que ya estaba equilibrado con la luz
    m = a.mean((0, 1)); return (a-m)*contraste*(np.mean(media)/m.mean())+np.array(media)*cuanto+m*np.mean(media)/m.mean()*(1-cuanto)

A = np.asarray(Image.open(f'{D}/atlas.png')).astype('f4').copy()
celda = lambda n: (slice(CEL[n]//8*N, CEL[n]//8*N+N), slice(CEL[n] % 8*N, CEL[n] % 8*N+N))
def pon(n, rgb, alfa=None):
    A[celda(n)][..., :3] = escala(rgb, N, N)
    if alfa is not None: A[celda(n)][..., 3] = np.asarray(Image.fromarray(np.clip(alfa, 0, 255).astype('u1')).resize((N, N), Image.BOX))

# materiales
M = abre('materiales'); k = 2048/3
mat = lambda i, x0=0, y0=0, x1=400, y1=400: M[int(i//3*k+y0*k/400)+4:int(i//3*k+y1*k/400)-4, int(i % 3*k+x0*k/400)+4:int(i % 3*k+x1*k/400)-4]
MAT = {'teja': mat(0), 'baldosa': mat(1), 'grava': cose(mat(2), 90), 'ladrillo': mat(3, 0, 2, 380, 388), 'hormigon': mat(4), 'piedra': cose(mat(5, 0, 55, 400, 343), 60, (1,)),
       'seto': cose(mat(6), 90), 'tablones': cose(mat(7), 60, (1,))}
CON = {'teja': .95, 'baldosa': .7, 'grava': .42, 'hormigon': .8, 'seto': .7}
for n, a in MAT.items(): pon(n, ajusta(a, A[celda(n)][..., :3].mean((0, 1)), CON.get(n, .9), .55))
pared = escala(ajusta(cose(mat(8), 120), (236, 234, 228), .5, .8), S, S)
pon('pared', pared); LAD = escala(ajusta(MAT['ladrillo'], A[celda('ladrillo')][..., :3].mean((0, 1)), .9, .55), S, S)

# fachadas: cada pieza se recorta del fondo liso y se coloca en su hueco
F = abre('fachadas'); fondo = F[2:12, 2:12].mean((0, 1)); dif = np.abs(F-fondo).max(2)
L, _ = ndimage.label(ndimage.binary_dilation(dif > 26, iterations=3)); cajas = {}
for i, c in enumerate(ndimage.find_objects(L)):
    h, w = c[0].stop-c[0].start, c[1].stop-c[1].start
    if h > 150 and w > 150: cajas[int((c[0].start+c[0].stop)/2//S*4+(c[1].start+c[1].stop)/2//S)] = (i+1, c)
assert len(cajas) == 16, sorted(cajas)
def pieza(i, x0=0, y0=0, x1=1, y1=1):
    j, c = cajas[i]; a = F[c]; m = ndimage.binary_erosion(ndimage.binary_fill_holes(L[c] == j), iterations=4).astype('f4')*255; h, w = m.shape
    q = (slice(int(y0*h), int(y1*h)), slice(int(x0*w), int(x1*w))); return a[q], m[q]
def cristal(p):                                                # apaga el paisaje de los cristales grandes: de lejos parecía una foto pegada
    a, m = p; g = ndimage.gaussian_filter(a, (30, 18, 0))*.80+np.array([4, 10, 18]); q = ndimage.gaussian_filter((a.min(2) < 165).astype('f4'), 1.5)[..., None]*.66; return a*(1-q)+g*q, m
def coloca(n, p, x0, y0, x1, y1, pared=pared, tinte=255, zocalo=False, sombra=.42):
    a, m = p; X0, Y0, X1, Y1 = (int(v*S) for v in (x0, y0, x1, y1)); w, h = X1-X0, Y1-Y0
    im = pared.copy(); al = np.full((S, S), float(tinte), 'f4')
    if zocalo: im[int(.84*S):] = im[int(.84*S):]*.62; al[int(.84*S):] = 90; im[int(.832*S):int(.845*S)] *= .8
    g = np.zeros((S, S), 'f4'); mm = np.asarray(Image.fromarray(m.astype('u1')).resize((w, h), Image.BOX)).astype('f4')/255; g[Y0:Y1, X0:X1] = mm
    im = im*(1-sombra*np.clip(ndimage.gaussian_filter(ndimage.shift(g, (9, 9), order=0), 7), 0, 1))[..., None]
    b = np.clip((escala(a, w, h)-14)*1.18, 0, 255); im[Y0:Y1, X0:X1] = im[Y0:Y1, X0:X1]*(1-mm[..., None])+b*mm[..., None]; al *= 1-g; pon(n, im, al)
coloca('verde', pieza(0), .14, .14, .86, .80); coloca('azul', pieza(1), .14, .14, .86, .80); coloca('madera', pieza(2), .24, .14, .76, .80); coloca('persiana', pieza(3), .13, .17, .87, .79)
coloca('balcon', pieza(4), .13, .11, .87, 1); coloca('arco', pieza(5), .23, .09, .77, .79); coloca('moderna', cristal(pieza(6)), .05, .16, .95, .80); coloca('oficina', pieza(7, .01, .01, .99, .99), 0, 0, 1, 1)
coloca('tienda', pieza(8), .02, .12, .98, 1); coloca('cafe', pieza(9), .02, .12, .98, 1); coloca('portal', pieza(10), .17, .12, .83, 1, zocalo=True); coloca('cierre', pieza(11), .02, .13, .98, 1)
coloca('bajo', pieza(12), .24, .18, .76, .80, zocalo=True); coloca('tienda2', pieza(13), .02, .12, .98, 1); coloca('portal2', cristal(pieza(14)), .13, .12, .87, 1); coloca('puertacasa', pieza(15), .23, .13, .77, 1)
coloca('ventanuco', pieza(2), .36, .26, .64, .61); coloca('ladrillov', pieza(1, .245, 0, .755, 1), .27, .12, .73, .82, LAD, 0)
z = pared.copy(); z[int(.84*S):] *= .62; al = np.full((S, S), 255.); al[int(.84*S):] = 90; pon('zocalo', z, al)
Image.fromarray(np.clip(A, 0, 255).astype('u1'), 'RGBA').save(f'{D}/atlas.png')

# suelos: el color medio y las manchas grandes siguen siendo los de texturas.py
G = abre('suelos'); q = lambda i: G[i//2*1024+4:i//2*1024+1020, i % 2*1024+4:i % 2*1024+1020]
viejo = lambda n: np.asarray(Image.open(f'{D}/{n}.jpg')).astype('f4')
v = viejo('asfalto'); a = np.tile(escala(cose(q(0), 140), 512, 512), (2, 2, 1)); a = a-ndimage.gaussian_filter(a, (60, 60, 0), mode='wrap')
guarda(ndimage.gaussian_filter(v, (1.6, 1.6, 0), mode='wrap')+a*.32, 'asfalto')
guarda(escala(ajusta(q(1), viejo('acera').mean((0, 1)), .8, .7), 1024, 1024), 'acera')
v = viejo('hierba'); a = escala(cose(q(2), 140), 512, 512); guarda(np.tile(ajusta(a, v.mean((0, 1)), .8, .7), (2, 2, 1))+ruidop(1024, 5, 77)[..., None]*3, 'hierba')
guarda(escala(ajusta(q(3), viejo('plaza').mean((0, 1)), .72, .8), 1024, 1024), 'plaza')
