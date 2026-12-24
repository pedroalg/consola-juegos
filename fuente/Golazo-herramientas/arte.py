"""Prepara para el juego las imágenes generadas (ElevenLabs, diciembre 2026).
Uso: python3 arte.py <carpeta con los originales>   (cesped, grada, vallas, banquillo, fondo, caratula .png)
Escribe en ../Golazo/sprites y ../Golazo/fondo.jpg; la carátula va a cover-base.png (luego version.py)."""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

src = sys.argv[1]
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', 'Golazo', 'sprites')

def op(n): return Image.open(os.path.join(src, n + '.png'))

def tile(a, axes):
    """Hace que la imagen case consigo misma al repetirse: mezcla con su copia desplazada media imagen."""
    a = a.astype(np.float32)
    for ax in axes:
        n = a.shape[ax]
        w = np.abs(np.linspace(-1, 1, n, endpoint=False))          # 1 en los bordes, 0 en el centro
        w = np.clip((w - .55)/.4, 0, 1)
        sh = [1]*a.ndim; sh[ax] = n
        w = w.reshape(sh)
        a = a*(1 - w) + np.roll(a, n//2, axis=ax)*w
    return a

# césped: solo el detalle (claros y oscuros) como capa sobre las franjas que pinta el juego
g = op('cesped').convert('L').crop((384, 104, 896, 616))
a = tile(np.asarray(g), (0, 1))
low = np.asarray(Image.fromarray(a.astype(np.uint8)).filter(ImageFilter.GaussianBlur(20)), np.float32)
d = a - low
d = np.asarray(Image.fromarray(np.clip(d + 128, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6)), np.float32) - 128
al = np.clip(np.abs(d)/30, 0, 1)*.2
img = np.zeros((512, 512, 4), np.uint8)
img[..., :3] = np.where(d[..., None] > 0, 255, 0)
img[..., 3] = (al*255).astype(np.uint8)
Image.fromarray(img, 'RGBA').save(os.path.join(out, 'cesped.png'))

# grada: se repite a lo largo
c = op('grada').convert('RGB').resize((640, 360), Image.LANCZOS)
a = tile(np.asarray(c), (1,))*.86
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(out, 'grada.jpg'), quality=88)

# vallas: recorta cada cartel del fondo negro y los apila
v = np.asarray(op('vallas').convert('RGB'), np.int32)
m = v.max(2) > 60
def runs(p, least):
    r, s = [], None
    for i, on in enumerate(list(p) + [False]):
        if on and s is None: s = i
        if not on and s is not None:
            if i - s >= least: r.append((s, i))
            s = None
    return r
rows = runs(m.mean(1) > .3, 30)
boards = []
for y0, y1 in rows:
    for x0, x1 in runs(m[y0:y1].mean(0) > .5, 100):
        boards.append(Image.fromarray(v[y0+2:y1-2, x0+2:x1-2].astype(np.uint8)).resize((320, 72), Image.LANCZOS))
print('vallas:', len(boards))
sheet = Image.new('RGB', (320, 72*len(boards)))
for i, b in enumerate(boards): sheet.paste(b, (0, 72*i))
sheet.save(os.path.join(out, 'vallas.png'))

# banquillo
b = op('banquillo').convert('RGBA')
b = b.crop(b.getchannel('A').point(lambda x: 255 if x > 40 else 0).getbbox())
b = b.resize((384, round(384*b.height/b.width)), Image.LANCZOS)
b.save(os.path.join(out, 'banquillo.png'))
print('banquillo:', b.size)

op('fondo').convert('RGB').save(os.path.join(here, '..', 'Golazo', 'fondo.jpg'), quality=88)
if os.path.exists(os.path.join(src, 'caratula2.png')):
    op('caratula2').convert('RGB').resize((512, 512), Image.LANCZOS).save(os.path.join(here, 'cover-base.png'))
