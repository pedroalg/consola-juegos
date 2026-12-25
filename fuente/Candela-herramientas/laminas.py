"""Pone en el atlas y en los suelos las láminas generadas con ElevenLabs. Uso, siempre después de texturas.py:
python3 laminas.py <carpeta con las doce láminas: fachadas, fachadas2, materiales, materiales2, suelos, suelos2, rotulos, carteles, hojas, calcos, medallon, reflejo>"""
import sys, os, numpy as np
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
t = A[celda('teja')][..., :3].copy(); g = t.mean(2, keepdims=True)       # Madrid: teja vieja y parda, y pizarra para el centro y los monumentos
A[celda('teja')][..., :3] = (t*.3+g*.7)*np.array([.86, .72, .68]); tb = A[celda('baldosa')][..., :3].copy(); A[celda('baldosa')][..., :3] = (tb*.2+tb.mean(2, keepdims=True)*.8)*np.array([.84, .82, .80]); A[celda('pizarra')] = A[celda('teja')]; A[celda('pizarra')][..., :3] = np.clip((g-g.mean())*1.2+g.mean(), 0, 255)*np.array([.52, .56, .62])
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

# segunda tanda: más tiendas, ventanas y puertas (fondo magenta, que también se ve entre los barrotes)
F2 = abre('fachadas2'); mg = np.minimum(F2[..., 0], F2[..., 2])-F2[..., 1]; al2 = 1-np.clip((mg-70)/110, 0, 1); L2, _ = ndimage.label(ndimage.binary_dilation(al2 > .5, iterations=3)); caj2 = {}
for i, c in enumerate(ndimage.find_objects(L2)):
    h, w = c[0].stop-c[0].start, c[1].stop-c[1].start
    if h > 150 and w > 150: caj2[int((c[0].start+c[0].stop)/2//S*4+(c[1].start+c[1].stop)/2//S)] = (i+1, c)
assert len(caj2) == 16, sorted(caj2)
F2[..., [0, 2]] -= (np.clip(mg-25, 0, 255)*(al2 < 1))[..., None]
def pieza2(i):
    j, c = caj2[i]; m = al2[c]*(L2[c] == j)
    if i < 8: m = ndimage.binary_erosion(ndimage.binary_fill_holes(m > .5), iterations=3).astype('f4')      # escaparates: enteros
    else: m = np.minimum(m, ndimage.uniform_filter(m, 3))
    return F2[c], m*255
for i, n in enumerate('flores pescaderia libros barberia moda heladeria fruteria taberna'.split()): coloca(n, pieza2(i), .02, .12, .98, 1)
coloca('vceleste', pieza2(8), .10, .14, .90, .82); coloca('vreja', pieza2(9), .20, .08, .80, .80); coloca('volivo', pieza2(10), .20, .11, .80, .81); coloca('vbalcon', pieza2(11), .11, .10, .89, .93)
coloca('pverde', pieza2(12), .17, .08, .83, 1, zocalo=True); coloca('proja', pieza2(13), .22, .10, .78, 1, zocalo=True); coloca('vcristal', pieza2(14), .10, .08, .90, .96); coloca('porton2', pieza2(15), .03, .08, .97, 1)

# rótulos pintados: dos columnas de ocho; primero los de la izquierda
Rt = abre('rotulos_m' if os.path.exists(f'{O}/rotulos_m.png') else 'rotulos'); mgr = (np.minimum(Rt[..., 0], Rt[..., 2])-Rt[..., 1]) > 90
if mgr.mean() > .04:                                           # lámina con fondo magenta: se buscan las 16 tablas, primero la columna izquierda
    Lr, _ = ndimage.label(ndimage.binary_opening(~mgr, iterations=3)); tablas = [c for c in ndimage.find_objects(Lr) if c[1].stop-c[1].start > 500 and c[0].stop-c[0].start > 90]
    assert len(tablas) == 16, len(tablas); tablas.sort(key=lambda c: (c[1].start > 700, c[0].start)); trozos = [Rt[c[0].start+4:c[0].stop-4, c[1].start+4:c[1].stop-4] for c in tablas]
else:
    ys = [int(v/658*2048) for v in (0, 75, 153, 229, 308, 387, 467, 549, 658)]; trozos = [Rt[ys[k % 8]+7:ys[k % 8+1]-7, k//8*1024+(8 if k//8 else 12):k//8*1024+1012] for k in range(16)]
for k in range(16): y, x = 4*N+k//4*128, k % 4*512; A[y:y+128, x:x+512, :3] = escala(trozos[k], 512, 128); A[y:y+128, x:x+512, 3] = 0
if os.path.exists(f'{O}/monumentos.png'):                      # cuatro fachadas enteras de 4:1, debajo de las celdas (filas 10 a 15)
    Mo = abre('monumentos')
    for k, (mx0, my0, mx1, my1) in enumerate([(0, 128, 2048, 514), (0, 584, 2048, 1030), (0, 1044, 2048, 1446), (310, 1624, 1740, 2036)]): A[2560+k*384:2944+k*384, :, :3] = escala(Mo[my0:my1, mx0:mx1], 2048, 384); A[2560+k*384:2944+k*384, :, 3] = 0
Ca = abre('carteles')
for k, n in enumerate(('cartel', 'cartel2', 'cartel3', 'cartel4')): pon(n, Ca[k//2*512+7:k//2*512+505, k % 2*512+7:k % 2*512+505], np.zeros((N, N)))

# más materiales
M2 = abre('materiales2'); mat2 = lambda i, x0=0, y0=0, x1=1, y1=1: M2[int((i//3+y0)*k3)+5:int((i//3+y1)*k3)-5, int((i % 3+x0)*k3)+5:int((i % 3+x1)*k3)-5]; k3 = 2048/3
liso = lambda v: np.full((N, N), float(v))
pon('solar', mat2(0)*1.05, liso(0)); pon('claraboya', mat2(1), liso(0)); pon('porton', mat2(4)*1.05, liso(0)); pon('piscina', cose(mat2(8), 90)*1.08, liso(0))
for n, a, media in (('tejachapa', cose(mat2(2), 60, (1,)), 214), ('contenedor', mat2(3), 222), ('chapa', cose(mat2(3, .07, .05, .93, .93), 40, (1,)), 220)): pon(n, a*media/a.mean(), liso(255))
b = pared.copy(); h = escala(np.tile(cose(mat2(3, .07, .05, .93, .93), 40, (1,)), (1, 1, 1)), S, S); h = h*216/h.mean(); h[int(.86*S):] *= .5; pon('chapa', h, np.where(np.arange(S)[:, None] > .86*S, 80., 255.)*np.ones((1, S)))
t = escala(mat2(5, 0, 0, 1, .82), S, S); g = ndimage.gaussian_filter(t.mean(2), 5) < 200; g = np.broadcast_to(ndimage.gaussian_filter(g.mean(0), 3), (S, S)); lum = t.mean(2, keepdims=True); pon('toldo', np.repeat(np.clip(lum*(1+.42*g[..., None]), 0, 252), 3, 2), g*255)
b = mat2(6); pon('pared2', escala(ajusta(cose(b, 90), (236, 234, 228), .85, .6), S, S), liso(255))
b = escala(mat2(7), S, S); verde = ndimage.gaussian_filter(np.clip((b[..., 1]-np.maximum(b[..., 0], b[..., 2])*.97+2)/14+(b.mean(2) < 105), 0, 1), 1.); w = ajusta(b, (236, 234, 228), .9, .5); pon('hiedra', b*1.18*verde[..., None]+w*(1-verde[..., None]), 255*(1-verde))
Image.fromarray(np.clip(A, 0, 255).astype('u1'), 'RGBA').save(f'{D}/atlas.png')

# recortes con transparencia: el color se extiende por fuera del borde para que no salga un filo claro al reducir
def recorte(im, w, nombre, gana=1.):
    a = np.asarray(im.convert('RGBA')).astype('f4'); al = a[..., 3:]/255; q = np.concatenate([a[..., :3]*al, al*255], 2)
    q = np.stack([np.asarray(Image.fromarray(q[..., i]).resize((w, w), Image.BOX)) for i in range(4)], 2); al = q[..., 3:]/255
    rgb, den = q[..., :3].copy(), al.copy(); r_ = rgb/np.maximum(den, 1e-3)
    for s in (1.5, 4, 12, 40):
        g = ndimage.gaussian_filter(rgb, (s, s, 0)); d = ndimage.gaussian_filter(den, (s, s, 0)); r_ = np.where(al > .5 if s == 1.5 else hecho, r_, g/np.maximum(d, 1e-4)); hecho = (al > .5) | (d > .02) if s == 1.5 else hecho | (d > .02)
    Image.fromarray(np.clip(np.concatenate([r_, al*255*gana], 2), 0, 255).astype('u1'), 'RGBA').save(f'{D}/{nombre}.png')
def encaja(im, n, llena=.97, estira=()):                       # centra cada dibujo de la rejilla n×n y lo hace llenar su celda
    im = im.convert('RGBA'); t = im.width//n; o = Image.new('RGBA', im.size)
    for k in range(n*n):
        c = im.crop((k % n*t, k//n*t, k % n*t+t, k//n*t+t)); bb = c.getchannel('A').point(lambda v: 255 if v > 24 else 0).getbbox(); c = c.crop(bb); e = t*llena/max(c.size)
        s = (int(t*llena),)*2 if k in estira else (int(c.width*e), int(c.height*e)); c = c.resize(s, Image.LANCZOS); o.paste(c, (k % n*t+(t-s[0])//2, k//n*t+(t-s[1])//2))
    return o
recorte(encaja(Image.open(f'{O}/hojas.png'), 2, .985, (2,)), 1024, 'hojas', 1.15); recorte(encaja(Image.open(f'{O}/calcos.png'), 4, .97), 1024, 'calcos'); recorte(encaja(Image.open(f'{O}/medallon.png'), 1, .995), 1024, 'medallon')
Image.open(f'{O}/reflejo.png').convert('RGB').resize((512, 512), Image.LANCZOS).save(f'{D}/reflejo.jpg', quality=88)

# suelos: el color medio y las manchas grandes siguen siendo los de texturas.py
G = abre('suelos'); q = lambda i: G[i//2*1024+4:i//2*1024+1020, i % 2*1024+4:i % 2*1024+1020]
viejo = lambda n: np.asarray(Image.open(f'{D}/{n}.jpg')).astype('f4')
v = viejo('asfalto'); a = np.tile(escala(cose(q(0), 140), 512, 512), (2, 2, 1)); a = a-ndimage.gaussian_filter(a, (60, 60, 0), mode='wrap')
guarda(ndimage.gaussian_filter(v, (1.6, 1.6, 0), mode='wrap')+a*.32, 'asfalto')
guarda(escala(ajusta(q(1), viejo('acera').mean((0, 1)), .8, .7), 1024, 1024), 'acera')
v = viejo('hierba'); a = escala(cose(q(2), 140), 512, 512); guarda(np.tile(ajusta(a, v.mean((0, 1)), .8, .7), (2, 2, 1))+ruidop(1024, 5, 77)[..., None]*3, 'hierba')
guarda(escala(ajusta(q(3), viejo('plaza').mean((0, 1)), .72, .8), 1024, 1024), 'plaza')

G = abre('suelos2')
a = q(0); per = min(range(488, 530), key=lambda d: np.abs(a[d:, :, 0]-a[:-d, :, 0]).mean()); print('paseo: una onda cada', per)
a = cose(a[:per+40], 40, (0,)); xs = np.arange(a.shape[1]); f = np.unwrap(np.angle(np.exp(-2j*np.pi*np.arange(per)/per)@a.mean(2)))     # altura de la onda en cada columna
f = ndimage.gaussian_filter1d(f, 12); w = 2*np.pi*xs/len(xs); base = np.stack([np.ones(len(xs)), np.cos(w), np.sin(w)], 1); g = base@np.linalg.lstsq(base, f, rcond=None)[0]     # se endereza a un seno justo, que sí casa por los lados
def corre(a, d): yy = (np.arange(per)[:, None]-d[None]) % per; return np.stack([ndimage.map_coordinates(a[..., i], [yy, np.broadcast_to(xs, yy.shape)], order=1, mode='grid-wrap') for i in range(3)], 2)
a = corre(a, (f-f.mean())*per/(2*np.pi)); lu = ndimage.gaussian_filter(a.mean(2), 5); med = np.median(lu, 1)[:, None]; mal = np.abs(lu-med) > 38     # con las bandas rectas, lo que no es de su color se cambia por otro trozo de la misma fila
mal = ndimage.gaussian_filter(ndimage.binary_dilation(mal & (np.abs(ndimage.gaussian_gradient_magnitude(med[:, 0], 4)) < 2)[:, None], iterations=9).astype('f4'), 3)[..., None]; a = a*(1-mal)+np.roll(a, 430, 1)*mal; a = corre(a, -(g-g.mean())*per/(2*np.pi))
b = a.copy(); m_ = 60; t = np.linspace(0, .5, m_)[None, :, None]; b[:, -m_:] = a[:, -m_:]*(1-t)+a[:, :m_][:, ::-1]*t; b[:, :m_] = a[:, :m_]*(.5+t)+a[:, -m_:][:, ::-1]*(.5-t)
a = escala(np.tile(b, (2, 1, 1)), 1024, 1024); guarda(ajusta(a, (176, 170, 160), .86, .5), 'paseo')
a = escala(cose(q(1), 160), 1024, 1024); guarda(ajusta(a, (172, 160, 146), .9, .6), 'adoquin')
a = escala(ajusta(q(2), viejo('acera').mean((0, 1)), .85, .75), 1024, 1024); a = a-(ndimage.gaussian_filter(a, (110, 110, 0), mode='wrap')-a.mean((0, 1)))*.8; guarda(a, 'acera')
v = viejo('arena').mean((0, 1)); a = cose(q(3), 170); a = a-ndimage.gaussian_filter(a, (150, 150, 0), mode='wrap')*.7; guarda(escala((a-a.mean((0, 1)))*.8+v, 1024, 1024), 'arena')

# Madrid (0.9): granito en las plazas, albero en los paseos de los parques, baldosa de taco en las aceras y adoquín recto
import os
if os.path.exists(f'{O}/suelos3.png'):
    G = abre('suelos3')
    guarda(escala(ajusta(cose(q(0), 120), (178, 174, 166), .8, .6), 1024, 1024), 'plaza')
    guarda(escala(ajusta(cose(q(1), 160), (198, 172, 122), .8, .6), 1024, 1024), 'paseo')
    a = escala(ajusta(q(2), (168, 165, 158), .85, .7), 1024, 1024); a = a-(ndimage.gaussian_filter(a, (110, 110, 0), mode='wrap')-a.mean((0, 1)))*.8; guarda(a, 'acera')
    guarda(escala(ajusta(cose(q(3), 100), (150, 147, 142), .9, .6), 1024, 1024), 'adoquin')
