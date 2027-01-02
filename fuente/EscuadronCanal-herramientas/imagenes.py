# Recorta las hojas de ElevenLabs en piezas sueltas. Uso: python3 imagenes.py <carpeta de originales>   (pillow, numpy, scipy y pngquant)
# Las cajas van en una hoja de 1400x700 (la original mide 2048x1024).
import sys, os
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
O = sys.argv[1]; S = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'EscuadronCanal', 'img'); E = 2048/1400
def abre(n): return Image.open(f'{O}/{n}.png').convert('RGBA')
def sangra(q):                                      # da color a lo transparente para que no salgan bordes oscuros
    a = np.array(q).astype(np.float32); al = a[..., 3:]/255; k = a.copy(); k[..., :3] *= al; k[..., 3] = al[..., 0]*255
    b = np.array(Image.fromarray(k.astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(np.float32)
    c = b[..., :3]/np.maximum(b[..., 3:]/255, .02); a[..., :3] = np.where(al > .05, a[..., :3], np.clip(c, 0, 255)); return Image.fromarray(a.astype(np.uint8))
def trozo(im, x0, y0, x1, y1): return im.crop(tuple(int(round(v*E)) for v in (x0, y0, x1, y1)))
def ajusta(p):                                      # quita lo vacío alrededor
    a = np.array(p)[..., 3] > 20; ys, xs = np.nonzero(a); return p.crop((xs.min(), ys.min(), xs.max()+1, ys.max()+1))
def guarda(p, n, ancho, m=3):
    p = sangra(p); p = p.resize((ancho, max(1, round(p.height*ancho/p.width))), Image.LANCZOS)
    q = Image.new('RGBA', (p.width+2*m, p.height+2*m)); q.paste(p, (m, m)); sangra(q).save(f'{S}/{n}.png', optimize=True); return q
def gris(im, sat, luz): a = np.array(im).astype(np.float32); g = a[..., :3].mean(-1, keepdims=True); a[..., :3] = np.clip((g+(a[..., :3]-g)*sat)*luz, 0, 255); return Image.fromarray(a.astype(np.uint8))
# aviones del jugador: lienzo común con la hélice siempre a la misma altura
h = abre('heroes')
for n, x0, x1, filas in (('spit', 50, 674, ((117, 30, 200), (331, 224, 456), (563, 480, 665))), ('p38', 732, 1362, ((128, 28, 195), (339, 219, 440), (575, 460, 662)))):
    for i, (ym, y0, y1) in enumerate(filas):
        p = trozo(h, x0, y0, x1, y1); p = gris(p, 1.15, 1.32); q = Image.new('RGBA', (p.width, int(244*E))); q.paste(p, (0, int(round((y0-ym+120)*E)))); guarda(q, f'{n}{i+1}', 560, 0)
e = abre('enemigos')
for n, c, an in (('caza', (15, 75, 460, 215), 250), ('cazag', (530, 0, 860, 292), 215), ('picado', (940, 65, 1395, 262), 290), ('bombardero', (10, 295, 506, 455), 470),
                 ('lancha', (503, 270, 934, 465), 440), ('canonero', (944, 255, 1395, 470), 760), ('globo', (45, 480, 435, 665), 420), ('mina', (605, 468, 800, 690), 150), ('torreta', (1000, 515, 1345, 680), 230)): guarda(gris(ajusta(trozo(e, *c)), 1.1, 1.16), n, an)
j = abre('jefe')
a = np.array(j).astype(np.float32); y0, y1, x0, x1 = 395, 485, 1335, 1485; r = a[y0:y1, x0:x1, :3].copy(); m = (r.mean(-1) > 78) | (r.mean(-1) < 26)   # borra media cruz que quedó suelta en el lomo
m = np.array(Image.fromarray((m*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))) > 0; w = (~m).astype(np.float32); num, den = np.zeros_like(r), np.zeros(w.shape)
for k in (4, 9, 20, 40):
    kk = np.exp(-(np.arange(-3*k, 3*k+1)/k)**2/2); kk /= kk.sum(); una = lambda v: np.convolve(np.pad(v, 3*k, mode='edge'), kk, 'valid'); f = lambda q: np.apply_along_axis(una, 0, np.apply_along_axis(una, 1, q)); d = f(w); peso = 1/k**3; den += d*peso
    for q in range(3): num[..., q] += f(r[..., q]*w)*peso
rng = np.random.default_rng(1); r[m] = (num/np.maximum(den, 1e-6)[..., None])[m]+rng.normal(0, 7, (int(m.sum()), 1)); a[y0:y1, x0:x1, :3] = np.clip(r, 0, 255); j = Image.fromarray(a.astype(np.uint8))
guarda(ajusta(j), 'jefe', 1900, 4)
p = abre('paisaje')
guarda(ajusta(trozo(p, 0, 0, 1400, 241)), 'acantilado', 2000); guarda(ajusta(trozo(p, 0, 246, 1400, 406)), 'puerto', 2000)
v = ajusta(trozo(p, 12, 418, 1388, 481)); guarda(gris(v.resize((v.width, int(v.width*.0625)), Image.LANCZOS), 1, 1.25), 'viga', 1800, 0)
for i, (x0, x1) in enumerate(((20, 340), (365, 705), (728, 1055), (1075, 1392))): 
    n = np.array(ajusta(trozo(p, x0, 510, x1, 692))).astype(np.float32); f = np.clip(np.arange(n.shape[0])[::-1]/(n.shape[0]*.38), 0, 1); n[..., 3] *= (f*f*(3-2*f))[:, None]   # la base se deshace
    guarda(Image.fromarray(n.astype(np.uint8)), f'nube{i+1}', 440)
o = gris(abre('obstaculos'), .42, .74)
for n, c, an in (('pila', (0, 25, 202, 668), 230), ('grua', (210, 35, 500, 668), 330), ('fuerte', (504, 38, 812, 668), 350), ('mastil', (815, 5, 1020, 668), 234)): guarda(ajusta(trozo(o, *c)), n, an)
for i, n in enumerate(('balas', 'cohete', 'bomba', 'vida', 'escolta', 'paracaidas')):
    x, y = (1032, 1214)[i % 2], (83, 264, 447)[i//2]; guarda(gris(ajusta(trozo(o, x-4, y-3, x+174, y+175)), 1.35, 1.5), 'm_'+n, 150)
c = abre('cielo').convert('RGB'); c.resize((2048, 878), Image.LANCZOS).save(f'{S}/cielo.jpg', quality=88)
# escolta: otro Spitfire
m = np.array(Image.open(f'{S}/spit1.png')).astype(np.float32)
Image.fromarray(m.astype(np.uint8)).resize((220, round(220*m.shape[0]/m.shape[1])), Image.LANCZOS).save(f'{S}/escolta.png', optimize=True)
# ---- misiones 2 a 6: cajas en píxeles de la hoja original
def caja(im, *c): return ajusta(im.crop(c))
def borra(im, x0, y0, x1, y1, dx, dy): im.paste(im.crop((x0+dx, y0+dy, x1+dx, y1+dy)), (x0, y0)); return im
e = abre('enemigos2')
q = Image.new('L', (64, 56), 0); q.paste(255, (12, 10, 52, 46)); q = q.filter(ImageFilter.GaussianBlur(4)); e.paste(e.crop((1290-28, 62+62, 1290+36, 62+118)), (1290-34, 84-28), q)   # quita la estrella que salió en la cola del Me 262
for n, c, an in (('fw190', (40, 55, 632, 238), 280), ('me262', (698, 36, 1350, 265), 320), ('v1', (1420, 88, 2027, 226), 280), ('tigre', (28, 353, 639, 664), 400), ('flak', (749, 315, 1339, 662), 400), ('semioruga', (1418, 351, 2002, 666), 360),
                 ('submarino', (38, 780, 776, 957), 700), ('bunker', (824, 755, 1506, 977), 520), ('v2', (1683, 671, 1794, 999), 104)): guarda(gris(caja(e, *c), 1, 1.12), n, an)
o = abre('obstaculos2')
for n, c, an in (('iglesia', (12, 20, 305, 1024), 285), ('chimenea', (366, 60, 552, 1024), 180), ('poste', (624, 88, 938, 1024), 290), ('proa', (995, 85, 1349, 1024), 330), ('chimbarco', (1397, 9, 1668, 1024), 250), ('tromba', (1640, 0, 2034, 1024), 340)):
    t = o.crop(c)
    if n == 'chimbarco':                            # fuera lo suelto: un trozo de la tromba de al lado
        b = np.array(t); l, k = ndimage.label(ndimage.binary_dilation(b[..., 3] > 40, iterations=3)); b[..., 3] *= (l == 1+np.argmax(ndimage.sum(b[..., 3] > 40, l, range(1, k+1)))).astype(np.uint8); t = Image.fromarray(b)
    if n == 'tromba': b = np.array(t).astype(np.float32); y = np.arange(b.shape[0])/b.shape[0]; b[..., 3] *= np.clip((.86-y)/.2, 0, 1)[:, None]; t = Image.fromarray(b.astype(np.uint8))   # cuelga de las nubes y se deshace antes del agua
    guarda(gris(ajusta(t), .85, 1.05), n, an)
o = np.array(abre('obstaculos3')); l, _ = ndimage.label(ndimage.binary_dilation(o[..., 3] > 40, iterations=3))
for n, (x, y), an in (('pico', (200, 900), 320), ('colgante', (450, 300), 260), ('antena', (725, 800), 255), ('abeto', (1010, 900), 285), ('tronco', (1290, 800), 200), ('pilar', (1580, 500), 250), ('v2torre', (1900, 700), 270)):
    b = o.copy(); b[..., 3] *= (l == l[y, x]).astype(np.uint8); guarda(ajusta(Image.fromarray(b)), n, an)
for i, an in ((2, 1900), (3, 1750), (4, 1024), (5, 1750), (6, 1750)): guarda(gris(ajusta(abre(f'jefe{i}').crop((0, 0, 2048, 871 if i == 3 else 1024))), 1, 1.06), f'jefe{i}', an, 4 if i != 4 else 0)
def tira(im, c, n, an=2000, borde=.1):              # paisaje lejano: los extremos se desvanecen para encadenar copias
    t = np.array(caja(im, *c)).astype(np.float32); w = t.shape[1]; x = np.arange(w)/w; f = np.clip(np.minimum(x, 1-x)/borde, 0, 1); t[..., 3] *= (f*f*(3-2*f))[None, :]
    guarda(Image.fromarray(t.astype(np.uint8)), n, an, 0)
for m, l in ((2, ((62, 365), (370, 678), (680, 984))), (3, ((70, 380), (418, 673), (718, 964))), (4, ((26, 468), (478, 979))), (5, ((38, 313), (314, 640), (662, 996))), (6, ((48, 469), (499, 961)))):
    p = abre(f'paisaje{m}')
    if m == 4: a = np.array(p).astype(np.float32); a[478:600, :, 3] *= (np.linspace(0, 1, 122)**1.3)[:, None]; p = Image.fromarray(a.astype(np.uint8))   # la pared del fiordo se pierde en la niebla por arriba
    for i, (y0, y1) in enumerate(l): tira(p, (0, y0, 2048, y1), f'lejos{m}{"abc"[i]}', 1900)
for m in range(2, 7): abre(f'cielo{m}').convert('RGB').resize((1600, 686), Image.LANCZOS).save(f'{S}/cielo{m}.jpg', quality=88)
for m in (2, 5, 6): gris(abre(f'suelo{m}'), .8, .92 if m != 5 else .8).convert('RGB').save(f'{S}/suelo{m}.jpg', quality=86)
gris(abre('tunel'), .9, 1.15).convert('RGB').save(f'{S}/tunel.jpg', quality=88)
abre('final').convert('RGB').resize((1600, 900), Image.LANCZOS).save(f'{S}/final.jpg', quality=88)
# carátula: un fotograma del juego sin letras (dev.lua, SOLO=caratula) con el título encima
P = os.path.join(O, '..', 'caratula_base.png')
if os.path.exists(P):
    from PIL import ImageDraw, ImageFont
    B = Image.open(P).convert('RGB').resize((1024, 1024), Image.LANCZOS); L = ImageDraw.Draw(B); F = os.path.join(S, '..', 'font', 'saira-stencil.ttf')
    for t, y, w in (('ESCUADRÓN', 50, 900), ('CANAL', 185, 620)):
        k = 400
        while ImageFont.truetype(F, k).getlength(t) > w or k > 235: k -= 2
        f = ImageFont.truetype(F, k); x = 512-f.getlength(t)/2
        L.text((x, y+12-k*.22), t, font=f, fill=(18, 19, 17), stroke_width=12, stroke_fill=(18, 19, 17)); L.text((x, y-k*.22), t, font=f, fill=(236, 230, 212) if y < 100 else (214, 186, 110), stroke_width=7, stroke_fill=(30, 32, 27))
    B.resize((512, 512), Image.LANCZOS).save(os.path.join(S, '..', 'cover.png'), optimize=True)
# miniaturas del mapa de misiones: cielo, paisaje y jefe de cada una
for m in range(1, 7):
    t = Image.open(f'{S}/cielo{m if m > 1 else ""}.jpg').convert('RGBA'); t = t.resize((480, int(t.height*480/t.width))).crop((40, 20, 400, 200)); t = t if t.height == 180 else t.resize((360, 180))
    l = Image.open(f'{S}/{("acantilado" if m == 1 else f"lejos{m}a")}.png').convert('RGBA'); l = l.resize((600, int(l.height*600/l.width))); t.alpha_composite(l.crop((100, 0, 460, l.height)), (0, 150-l.height))
    b = np.array(t); b[150:] = (b[150:]*.25+np.array((60, 58, 52, 255))*.55); b[..., 3] = 255; t = Image.fromarray(b.astype(np.uint8))
    j = Image.open(f'{S}/jefe{m if m > 1 else ""}.png').convert('RGBA'); w = (300, 330, 290, 190, 270, 310)[m-1]; j = j.resize((w, int(j.height*w/j.width)), Image.LANCZOS); y = (40, 168-j.height, 172-j.height, -12, 172-j.height, 20)[m-1]
    c = Image.new('RGBA', t.size); c.paste(j, (360-w+(0 if m == 4 else -18), y)); t.alpha_composite(c); gris(t.convert('RGBA'), .9, 1.1).convert('RGB').save(f'{S}/mini{m}.jpg', quality=86)
# paleta con tramado (pngquant): la tercera parte de peso y no se nota bajo el grano de película
import subprocess, glob
subprocess.run(['pngquant', '--force', '--ext', '.png', '--speed', '1', '--quality', '70-98', '--skip-if-larger']+glob.glob(f'{S}/*.png'))
