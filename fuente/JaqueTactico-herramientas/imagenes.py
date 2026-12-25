"""Convierte las láminas generadas (ElevenLabs) en las imágenes del juego.
Uso: python3 imagenes.py CARPETA_ORIGINALES ../JaqueTactico
Crea img/*.png, img/*.jpg y cover.png. Necesita Pillow, numpy y scipy."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

SRC, DST = sys.argv[1], sys.argv[2]
IMG = os.path.join(DST, "img")
os.makedirs(IMG, exist_ok=True)
abre = lambda n: Image.open(os.path.join(SRC, n + ".png"))


def recorta(nombre):
    """Separa las seis figuras de una lámina de 3x2 por zonas conectadas (algunas se salen de su casilla)."""
    im = np.array(abre(nombre).convert("RGBA"))
    a = im[..., 3]
    lab, n = ndimage.label(a > 60)
    tam = ndimage.sum_labels(np.ones_like(lab), lab, range(1, n + 1))
    ids = np.argsort(tam)[::-1][:6] + 1
    H, W = a.shape
    figs = [None] * 6
    for i in ids:
        cy, cx = ndimage.center_of_mass(lab == i)
        # la figura y su borde suave, sin las motas sueltas del fondo
        m = ndimage.binary_dilation(lab == i, iterations=3)
        f = im.copy()
        f[..., 3] = np.where(m, a, 0)
        fi = Image.fromarray(f)
        figs[int(cy // (H / 2)) * 3 + int(cx // (W / 3))] = fi.crop(fi.getchannel("A").getbbox())
    assert all(figs), nombre
    return figs


def escala(im, k):
    """Reduce con alfa premultiplicado para no dejar halos."""
    s = (max(1, round(im.width * k)), max(1, round(im.height * k)))
    return im.convert("RGBa").resize(s, Image.LANCZOS).convert("RGBA")


# Piezas: 6 columnas (peón, caballo, alfil, torre, dama, rey) y 2 filas (blancas, negras)
CEL = 288
hoja = Image.new("RGBA", (CEL * 6, CEL * 2))
PIEZAS = {}
for fila, nombre in enumerate(("piezas_blancas", "piezas_negras")):
    figs = recorta(nombre)
    k = 268 / figs[5].height
    for i, f in enumerate(figs):
        PIEZAS[(fila, i)] = f
        # las bajas crecen, y todas se ensanchan un poco, para que se distingan en un móvil
        g = escala(f, k * (1.22, 1.10, 1.08, 1.14, 1.05, 1)[i])
        g = g.convert("RGBa").resize((round(g.width * 1.12), g.height), Image.LANCZOS).convert("RGBA")
        hoja.paste(g, (i * CEL + (CEL - g.width) // 2, fila * CEL + CEL - 10 - g.height), g)
hoja.save(os.path.join(IMG, "piezas.png"))

# Búho entrenador: 3x2 gestos, apoyados en el borde inferior
C = 400
figs = recorta("buho")
BUHO = figs
k = min((C - 8) / max(f.width for f in figs), (C - 8) / max(f.height for f in figs))
hoja = Image.new("RGBA", (C * 3, C * 2))
for i, f in enumerate(figs):
    g = escala(f, k)
    hoja.paste(g, (i % 3 * C + (C - g.width) // 2, i // 3 * C + C - 4 - g.height), g)
hoja.save(os.path.join(IMG, "buho.png"))

# Materiales
mat = abre("materiales").convert("RGB")
def trozo(cx, cy):
    return mat.crop((cx * 1024 + 14, cy * 1024 + 14, cx * 1024 + 1010, cy * 1024 + 1010))
arce, verde, nogal, cuero = trozo(0, 0), trozo(1, 0), trozo(0, 1), trozo(1, 1)

def tono(im, objetivo, contraste=1.0):
    """Lleva la media de la textura a un color y ajusta su contraste."""
    a = np.array(im).astype(np.float32)
    a = (a - a.mean((0, 1))) * contraste + np.array(objetivo, np.float32)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))

arce = tono(arce, (238, 219, 180), 0.8)
verde = tono(verde, (104, 146, 112), 0.8)
# cuero en gris claro: el juego lo tiñe de cada color
g = np.array(cuero.convert("L")).astype(np.float32)
g = (g - ndimage.gaussian_filter(g, 60)) * 1.6 + 226
Image.fromarray(g.clip(0, 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(os.path.join(IMG, "cuero.png"))

# Tablero: casillas de 160, marco de 48 y 40 de margen transparente para la sombra
S, M, P = 160, 48, 40
T = S * 8 + 2 * M
rng = np.random.default_rng(7)
tab = nogal.resize((T, T), Image.LANCZOS)
tab = tono(tab, (92, 56, 34), 0.9)
lados = tab.rotate(90)
mk = Image.new("L", (T, T), 0)
d = ImageDraw.Draw(mk)
d.polygon([(0, 0), (T // 2, T // 2), (0, T)], fill=255)
d.polygon([(T, 0), (T // 2, T // 2), (T, T)], fill=255)
tab.paste(lados, (0, 0), mk)
for r in range(8):
    for c in range(8):
        t = verde if (r + c) % 2 else arce
        x, y = rng.integers(0, t.width - S, 2)
        q = t.crop((x, y, x + S, y + S))
        if rng.random() < .5: q = q.transpose(Image.ROTATE_180)
        v = np.array(q).astype(np.float32) * rng.uniform(.965, 1.03)
        # bisel muy fino
        v[:2] *= 1.07; v[:, :2] *= 1.05; v[-2:] *= .86; v[:, -2:] *= .88
        tab.paste(Image.fromarray(v.clip(0, 255).astype(np.uint8)), (M + c * S, M + r * S))
luz = np.array(tab).astype(np.float32)
yy, xx = np.mgrid[0:T, 0:T] / T
luz *= (1.05 - 0.13 * (xx + yy) / 2)[..., None]
tab = Image.fromarray(luz.clip(0, 255).astype(np.uint8))
d = ImageDraw.Draw(tab)
d.rectangle((M - 7, M - 7, T - M + 6, T - M + 6), outline=(48, 28, 16), width=7)
d.rectangle((M - 7, M - 7, T - M + 6, T - M + 6), outline=(222, 176, 88), width=3)
mk = Image.new("L", (T, T), 0)
ImageDraw.Draw(mk).rounded_rectangle((0, 0, T - 1, T - 1), 22, fill=255)
d.rounded_rectangle((1, 1, T - 2, T - 2), 22, outline=(150, 100, 60), width=3)
tot = Image.new("RGBA", (T + 2 * P, T + 2 * P))
som = Image.new("L", tot.size, 0)
ImageDraw.Draw(som).rounded_rectangle((P, P + 10, P + T, P + T + 8), 24, fill=190)
tot.putalpha(som.filter(ImageFilter.GaussianBlur(13)))
tot.paste(tab, (P, P), mk)
tot.save(os.path.join(IMG, "tablero.png"))

# Dibujos de las lecciones: 4x3, cada uno a 480x322 (la parte de arriba de la casilla)
tem = abre("temas").convert("RGB")
xs, ys = [7, 517, 1028, 1539], [5, 517, 992]
alto = [504, 467, 538]
hoja = Image.new("RGB", (4 * 480, 3 * 322))
for i in range(12):
    c, r = i % 4, i // 4
    q = tem.crop((xs[c] + 2, ys[r] + 2, xs[c] + 500, ys[r] + alto[r] - 2))
    h = round(q.width * 322 / 480)
    y0 = min(q.height - h, round((q.height - h) * (.62 if r == 0 else .60 if r == 1 else .60)))
    # más luz en las sombras: en la tarjeta se ven pequeños
    q = q.point([round(255 * (v / 255) ** 0.72) for v in range(256)] * 3)
    hoja.paste(q.crop((0, y0, q.width, y0 + h)).resize((480, 322), Image.LANCZOS), (c * 480, r * 322))
hoja.save(os.path.join(IMG, "temas.jpg"), quality=88)

for n in ("fondo_menu", "mesa"):
    abre(n).convert("RGB").save(os.path.join(IMG, n.replace("fondo_", "") + ".jpg"), quality=87)

# Carátula, compuesta con las mismas piezas
N = 1024
f = abre("fondo_menu").convert("RGB").crop((330, 0, 330 + 1152, 1152)).resize((N, N), Image.LANCZOS)
f = Image.fromarray((np.array(f).astype(np.float32) * [1.25, 1.3, 1.6]).clip(0, 255).astype(np.uint8)).convert("RGBA")
# tablero en perspectiva
sr = Image.fromarray(np.array(tab.crop((M, M, T - M, T - M))))
y0 = 640
def coef(dst, src):
    A = []
    for (X, Y), (u, v) in zip(dst, src):
        A += [[X, Y, 1, 0, 0, 0, -u * X, -u * Y], [0, 0, 0, X, Y, 1, -v * X, -v * Y]]
    return np.linalg.solve(np.array(A, float), np.array(src, float).ravel())
dst = [(60, y0), (N - 60, y0), (N + 420, N), (-420, N)]
L = sr.width
b = sr.convert("RGBA").transform((N, N), Image.PERSPECTIVE, coef(dst, [(0, L * .5), (L, L * .5), (L, L), (0, L)]), Image.BICUBIC)
mk = Image.new("L", (N, N), 0); ImageDraw.Draw(mk).polygon(dst, fill=255)
f.paste(b, (0, 0), mk)

def pon(im, cx, base, alto, giro=0):
    q = escala(im, alto / im.height)
    if giro: q = q.rotate(giro, Image.BICUBIC, expand=True)
    s = Image.new("L", (N, N), 0)
    ImageDraw.Draw(s).ellipse((cx - q.width * .55, base - 34, cx + q.width * .55, base + 22), fill=170)
    f.paste((8, 8, 20), (0, 0), s.filter(ImageFilter.GaussianBlur(14)))
    f.alpha_composite(q, (int(cx - q.width / 2), int(base - q.height)))

halo = Image.new("L", (N, N), 0)
ImageDraw.Draw(halo).ellipse((190, 200, 834, 780), fill=150)
f.paste((255, 196, 90), (0, 0), halo.filter(ImageFilter.GaussianBlur(90)))
def al(im, cx, base, alto):
    q = escala(im, alto / im.height); f.alpha_composite(q, (int(cx - q.width / 2), int(base - q.height)))
al(BUHO[1], 512, 590, 420)
rayo = Image.new("L", (N, N), 0)
dr = ImageDraw.Draw(rayo)
for x in (165, 859):
    dr.line((512, 600, x, 470), fill=255, width=34)
f.paste((255, 170, 40), (0, 0), rayo.filter(ImageFilter.GaussianBlur(20)))
f.paste((255, 226, 130), (0, 0), rayo.resize((N, N)).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(4)))
pon(PIEZAS[(1, 5)], 160, 700, 440)
pon(PIEZAS[(1, 4)], 864, 700, 410)
pon(PIEZAS[(0, 1)], 512, 800, 370)
fu = ImageFont.truetype(os.path.join(DST, "font/baloo2-bold.ttf"), 156)
tit = "Jaque Táctico"
d = ImageDraw.Draw(f)
w = d.textlength(tit, font=fu)
x, y = (N - w) / 2, -28
capa = Image.new("L", (N, N), 0)
ImageDraw.Draw(capa).text((x, y + 8), tit, font=fu, fill=255, stroke_width=20)
f.paste((10, 10, 26), (0, 0), capa.filter(ImageFilter.GaussianBlur(5)))
d = ImageDraw.Draw(f)
d.text((x, y), tit, font=fu, fill=(24, 18, 34), stroke_width=13, stroke_fill=(24, 18, 34))
capa = Image.new("L", (N, N), 0)
ImageDraw.Draw(capa).text((x, y), tit, font=fu, fill=255)
gr = np.linspace(0, 1, N)[:, None]
t = ((np.arange(N) - 40) / 140).clip(0, 1)[:, None, None]
col = np.array([255, 236, 150]) * (1 - t) + np.array([240, 150, 40]) * t
f.paste(Image.fromarray(np.broadcast_to(col, (N, N, 3)).astype(np.uint8)), (0, 0), capa)
f.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(DST, "cover.png"))
