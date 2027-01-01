# Recorta las hojas de ElevenLabs en piezas sueltas. Uso: python3 imagenes.py <carpeta de originales>   (pillow y numpy)
# Las cajas van en una hoja de 1400x700 (la original mide 2048x1024).
import sys, os
import numpy as np
from PIL import Image, ImageFilter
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
# aviones del jugador: lienzo común con la hélice siempre a la misma altura
h = abre('heroes')
for n, x0, x1, filas in (('spit', 50, 674, ((117, 30, 200), (331, 224, 456), (563, 480, 665))), ('p38', 732, 1362, ((128, 28, 195), (339, 219, 440), (575, 460, 662)))):
    for i, (ym, y0, y1) in enumerate(filas):
        p = trozo(h, x0, y0, x1, y1); q = Image.new('RGBA', (p.width, int(244*E))); q.paste(p, (0, int(round((y0-ym+120)*E)))); guarda(q, f'{n}{i+1}', 560, 0)
e = abre('enemigos')
for n, c, an in (('caza', (45, 80, 420, 200), 250), ('cazag', (540, 0, 850, 274), 215), ('picado', (955, 55, 1360, 245), 290), ('bombardero', (15, 295, 480, 440), 470),
                 ('lancha', (510, 285, 905, 457), 440), ('canonero', (960, 268, 1385, 457), 760), ('globo', (65, 490, 410, 648), 420), ('mina', (610, 482, 800, 680), 150)):
    guarda(ajusta(trozo(e, *c)), n, an)
t = trozo(e, 1005, 520, 1335, 662); guarda(ajusta(t), 'torreta', 230)
canon = e.copy()
j = abre('jefe')
a = np.array(j); y0, y1, x0, x1 = (int(v*E) for v in (440, 484, 1076, 1110)); a[y0:y1, x0:x1] = a[y0:y1, x0+int(44*E):x1+int(44*E)]; j = Image.fromarray(a)   # tapa una marca del panel
guarda(ajusta(j), 'jefe', 1900, 4)
p = abre('paisaje')
guarda(ajusta(trozo(p, 0, 15, 1400, 212)), 'acantilado', 2000); guarda(ajusta(trozo(p, 0, 245, 1400, 398)), 'puerto', 2000)
v = trozo(p, 66, 435, 1317, 528); guarda(ajusta(v), 'viga', 1800, 0)
for i, (x0, x1) in enumerate(((10, 355), (410, 645), (695, 1035), (1070, 1390))): 
    n = np.array(ajusta(trozo(p, x0, 540, x1, 680))).astype(np.float32); f = np.clip(np.arange(n.shape[0])[::-1]/(n.shape[0]*.38), 0, 1); n[..., 3] *= (f*f*(3-2*f))[:, None]   # la base se deshace
    guarda(Image.fromarray(n.astype(np.uint8)), f'nube{i+1}', 440 if i != 1 else 300)
o = abre('obstaculos')
for n, c, an in (('pila', (0, 25, 202, 668), 230), ('grua', (210, 35, 500, 668), 330), ('fuerte', (504, 38, 812, 668), 350), ('mastil', (815, 5, 1020, 668), 234)): guarda(ajusta(trozo(o, *c)), n, an)
for i, n in enumerate(('balas', 'cohete', 'bomba', 'vida', 'escolta', 'paracaidas')):
    x, y = (1032, 1214)[i % 2], (83, 264, 447)[i//2]; guarda(ajusta(trozo(o, x-4, y-3, x+174, y+175)), 'm_'+n, 150)
c = abre('cielo').convert('RGB'); c.resize((2048, 878), Image.LANCZOS).save(f'{S}/cielo.jpg', quality=88)
# escolta amarilla: el caza azul de lado, teñido
m = np.array(Image.open(f'{S}/spit1.png')).astype(np.float32); g = m[..., :3].mean(-1, keepdims=True)
m[..., :3] = np.clip(g*np.array([1.5, 1.15, .35]), 0, 255); Image.fromarray(m.astype(np.uint8)).resize((220, round(220*m.shape[0]/m.shape[1])), Image.LANCZOS).save(f'{S}/escolta.png', optimize=True)
# carátula: un fotograma del juego sin letras (dev.lua, SOLO=caratula) con el título encima
P = os.path.join(O, '..', 'caratula_base.png')
if os.path.exists(P):
    from PIL import ImageDraw, ImageFont
    B = Image.open(P).convert('RGB').resize((1024, 1024), Image.LANCZOS); L = ImageDraw.Draw(B); F = os.path.join(S, '..', 'font', 'baloo2-bold.ttf')
    for t, y, w in (('ESCUADRÓN', 20, 900), ('CANAL', 165, 700)):
        k = 400
        while ImageFont.truetype(F, k).getlength(t) > w or k > 235: k -= 2
        f = ImageFont.truetype(F, k); x = 512-f.getlength(t)/2
        L.text((x, y+12-k*.22), t, font=f, fill=(14, 28, 66), stroke_width=16, stroke_fill=(14, 28, 66)); L.text((x, y-k*.22), t, font=f, fill=(255, 250, 235) if y < 100 else (255, 208, 84), stroke_width=12, stroke_fill=(20, 42, 92))
    B.resize((512, 512), Image.LANCZOS).save(os.path.join(S, '..', 'cover.png'), optimize=True)
