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
