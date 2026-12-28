# Recorta las láminas de ElevenLabs y crea img/ y cover.png. Uso: python3 imagenes.py <originales>   (Pillow, numpy, scipy)
import sys, os
import numpy as np
from scipy import ndimage
from PIL import Image, ImageFilter, ImageDraw, ImageFont
O = sys.argv[1]; J = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Acequia'); S = J + '/img/'
L = Image.LANCZOS
def celdas(n, nombres, lado):
    im = Image.open(f'{O}/{n}.png').convert('RGBA'); w = im.width // 4
    for i, nom in enumerate(nombres):
        if not nom: continue
        c = im.crop((i % 4 * w, i // 4 * w, (i % 4 + 1) * w, (i // 4 + 1) * w)); z = np.array(c)
        et, _ = ndimage.label(z[..., 3] > 8); tam = np.bincount(et.ravel()); tam[0] = 0; z[tam[et] < tam.max() * .04] = 0; c = Image.fromarray(z)      # fuera restos de la celda vecina
        a = z[..., 3] > 24; ys, xs = np.where(a)
        c = c.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)); e = lado / max(c.size); c.resize((max(1, round(c.width * e)), max(1, round(c.height * e))), L).save(f'{S}{nom}.png')
celdas('plantas', [f'{p}{k}' for p in 'tls' for k in (1, 2, 3, 4)] + ['seca', 'cesta_t', 'cesta_l', 'cesta_s'], 200)
celdas('objetos', ['fuente0', 'fuente1', 'compuerta', None, 'topo1', 'topo2', 'roca1', 'roca2', 'olivo', 'naranjo', 'amapolas', 'lavanda', 'sol', 'estrella', 'estrella0', 'gota'], 220)

m = Image.open(f'{O}/materiales.png').convert('RGB'); w, h = m.width / 3, m.height / 2
def muestra(i, lado): x, y = i % 3 * w, i // 3 * h; return m.crop((round(x + 14), round(y + 14), round(x + w - 14), round(y + h - 14))).resize((lado, lado), L)
muestra(0, 512).save(S + 'tierra.jpg', quality=88); muestra(4, 512).save(S + 'agua.jpg', quality=90)

# Canales: muro de piedra y cauce, a 400 px por casilla y reducidos a la mitad. La luz viene de arriba a la izquierda en todos los giros.
N = 400; DEN, FUE = .150, .262
Y, X = np.mgrid[0:N, 0:N]; X = (X + .5) / N - .5; Y = (Y + .5) / N - .5
def forma(lados, r):
    f = (np.abs(X) <= r) & (np.abs(Y) <= r)
    for d in lados: f |= [(np.abs(X) <= r) & (Y <= 0), (np.abs(Y) <= r) & (X >= 0), (np.abs(X) <= r) & (Y >= 0), (np.abs(Y) <= r) & (X <= 0)][d]
    return f
def borrosa(a, r, p=80):       # el borde de la casilla continúa, para que casen las vecinas
    b = np.pad(a.astype(np.float32), p, mode='edge'); im = Image.fromarray((b * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)); return np.asarray(im)[p:-p, p:-p] / 255.
def mosaico(i, lado): t = np.asarray(muestra(i, lado)); t = np.concatenate([t, t[:, ::-1]], 1); t = np.concatenate([t, t[::-1]], 0); return t[:N, :N].astype(np.float32)
BASE = {'recta': (0, 2), 'curva': (0, 1), 'te': (0, 1, 3), 'cruz': (0, 1, 2, 3)}
piedra = {'': mosaico(2, 300) * 1.0, 'f': mosaico(3, 300) * 1.12}
def sube(a, dx, dy): return np.roll(np.pad(a, 12, mode='edge'), (dy, dx), (0, 1))[12:-12, 12:-12]
for tipo, base in BASE.items():
    for r in range({'recta': 2, 'cruz': 1}.get(tipo, 4)):
        lados = [(d + r) % 4 for d in base]; den, fue = forma(lados, DEN), forma(lados, FUE)
        bf, bd = borrosa(fue, 5), borrosa(den, 5)
        luz = 1 + .55 * (sube(bf, -5, -5) - sube(bf, 5, 5)) * -1 + .55 * (sube(bd, -5, -5) - sube(bd, 5, 5))
        luz = np.clip(luz, .45, 1.4)
        for s, tex in piedra.items():
            if tipo == 'cruz' and s == '': continue
            col = tex * luz[..., None]
            cauce = np.array([74, 58, 44], np.float32) * (1 - .55 * borrosa(~den, 14))[..., None] * (tex.mean(2, keepdims=True) / 190 * .4 + .6)
            col = np.where(den[..., None], cauce, col); linea = (borrosa(den, 2) > .1) & ~den; col = np.where(linea[..., None], col * .55, col)
            somb = np.clip(borrosa(sube(fue, 7, 9), 9) * .55, 0, 1); a = np.where(fue, 1, somb); col = np.where(fue[..., None], col, 20)
            Image.fromarray(np.dstack([np.clip(col, 0, 255), a * 255]).astype(np.uint8), 'RGBA').resize((200, 200), L).save(f'{S}{tipo}{r}{s}.png')
        prof = 1 - .5 * borrosa(~den, 9)         # máscara del agua: rojo = lo clara que es, alfa = dónde hay
        Image.fromarray(np.dstack([prof * 255] * 3 + [den * 255]).astype(np.uint8), 'RGBA').resize((200, 200), L).save(f'{S}a_{tipo}{r}.png')

# Bancal del huerto
def redonda(n, m, r): im = Image.new('L', (n, n), 0); ImageDraw.Draw(im).rounded_rectangle((m, m, n - m, n - m), r, fill=255); return im
t = np.asarray(muestra(1, 560).crop((0, 0, 400, 400))).astype(np.float32) * 2.2 + 18; b = np.asarray(redonda(400, 12, 46)) / 255.; bb = borrosa(b, 6)
t *= np.clip(1 + .7 * (sube(bb, 5, 5) - sube(bb, -5, -5)) * -1, .5, 1.5)[..., None]
Image.fromarray(np.dstack([np.clip(t, 0, 255), b * 255]).astype(np.uint8), 'RGBA').resize((200, 200), L).save(S + 'bancal.png')
# Tablón de los botones y del marco: esquinas de 32 px, el resto se estira
t = np.asarray(muestra(5, 460).crop((0, 0, 256, 128))).astype(np.float32); f = Image.new('L', (256, 128), 0); ImageDraw.Draw(f).rounded_rectangle((2, 2, 253, 125), 26, fill=255); b = np.asarray(f) / 255.
bb = np.asarray(f.filter(ImageFilter.GaussianBlur(4))) / 255.; t *= np.clip(1 - .9 * (np.roll(bb, (-4, -3), (0, 1)) - np.roll(bb, (4, 3), (0, 1))) * -1, .4, 1.5)[..., None]; t *= np.clip(.35 + bb * .75, 0, 1.05)[..., None]
Image.fromarray(np.dstack([np.clip(t * 1.25, 0, 255), b * 255]).astype(np.uint8), 'RGBA').save(S + 'tablon.png')

for n in ('portada', 'campo'): Image.open(f'{O}/{n}.png').convert('RGB').save(f'{S}{n}.jpg', quality=88)
p = Image.open(f'{O}/portada.png').convert('RGB'); p = p.crop((850, 0, 850 + p.height, p.height)).resize((512, 512), L)
d = ImageDraw.Draw(p); f = ImageFont.truetype(J + '/font/baloo2-bold.ttf', 104); d.text((256, 70), 'ACEQUIA', font=f, anchor='mm', fill=(255, 246, 214), stroke_width=9, stroke_fill=(28, 74, 96)); p.save(J + '/cover.png')
