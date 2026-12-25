"""Convierte las láminas generadas (ElevenLabs) en las imágenes del juego.
Uso: python3 imagenes.py CARPETA_ORIGINALES ../Vidriera
Crea img/ y cover.png. Necesita Pillow, numpy y scipy."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

SRC, DST = sys.argv[1], sys.argv[2]
IMG = os.path.join(DST, "img")
os.makedirs(IMG, exist_ok=True)
abre = lambda n: Image.open(os.path.join(SRC, n + ".png"))


def escala(im, w, h):
    """Reduce con alfa premultiplicado para no dejar halos."""
    return im.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")


def objetos(im, n):
    """Cajas de las n figuras mayores, de arriba abajo y de izquierda a derecha."""
    lab, _ = ndimage.label(np.array(im.getchannel("A")) > 128)
    cajas = [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in ndimage.find_objects(lab)]
    cajas = sorted(cajas, key=lambda c: (c[0] - c[2]) * (c[3] - c[1]))[:n]
    return sorted(cajas, key=lambda c: (c[1] // 400, c[0]))


# Cristales: siete piezas y uno blanco para el destello al romper filas
hoja, cristal = abre("cristales"), []
for i, (x0, y0, x1, y1) in enumerate(objetos(hoja, 8), 1):
    c = hoja.crop((x0 + 5, y0 + 5, x1 - 5, y1 - 5))
    cristal.append(c)
    escala(c, 144, 144).save(os.path.join(IMG, f"cristal{i}.png"))

# Marcos: solo las esquinas y una tira de cada lado, que el juego estira.
# (ancho y alto de esquina en la lámina; arte.lua usa las mismas medidas)
TIRA = 8
marcos = sorted(objetos(abre("marcos"), 2))
for nombre, caja, cw, ch in (("marco", marcos[0], 175, 240), ("panel", marcos[1], 150, 210)):
    m = abre("marcos").crop(caja)
    w, h = m.size
    out = Image.new("RGBA", (cw * 2 + TIRA, ch * 2 + TIRA))
    xs = ((0, cw, 0), (w // 2, w // 2 + TIRA, cw), (w - cw, w, cw + TIRA))
    ys = ((0, ch, 0), (h // 2, h // 2 + TIRA, ch), (h - ch, h, ch + TIRA))
    for a, b, dx in xs:
        for c, d, dy in ys:
            out.paste(m.crop((a, c, b, d)), (dx, dy))
    out.save(os.path.join(IMG, nombre + ".png"))
    print(nombre, w, h)

# Rosetón: recentrado en el sol (1019, 1013) y sin el negro de alrededor
R = 1010
rosa = abre("roseton").crop((1019 - R, 1013 - R, 1019 + R, 1013 + R)).convert("RGB")
rosa.resize((1536, 1536), Image.LANCZOS).save(os.path.join(IMG, "roseton.jpg"), quality=88)

catedral = abre("catedral").convert("RGB")
catedral.resize((1920, 1080), Image.LANCZOS).save(os.path.join(IMG, "catedral.jpg"), quality=88)

r = abre("rotulo")
rotulo = r.crop(r.getchannel("A").point(lambda v: 255 * (v > 40)).getbbox())
escala(rotulo, 1280, round(1280 * rotulo.height / rotulo.width)).save(os.path.join(IMG, "rotulo.png"))

# Carátula: la Consola tapa el 30 % inferior con el nombre
N = 1024
cov = catedral.crop((448, 0, 1600, 1152)).resize((N, N), Image.LANCZOS).point(lambda v: v * 0.45).convert("RGBA")
D = 860
disco = Image.new("L", (D * 2, D * 2))
ImageDraw.Draw(disco).ellipse((6, 6, D * 2 - 6, D * 2 - 6), fill=255)
halo = Image.new("RGBA", (N, N), (255, 190, 90, 0))
m = Image.new("L", (N, N))
ImageDraw.Draw(m).ellipse((40, 40, 984, 984), fill=150)
halo.putalpha(m.filter(ImageFilter.GaussianBlur(50)))
cov.alpha_composite(halo)
cov.paste(rosa.resize((D, D), Image.LANCZOS), ((N - D) // 2, 130), disco.resize((D, D), Image.LANCZOS))
S = 148


def pieza(celdas, p, x, y, giro=0):
    capa = Image.new("RGBA", (S * 5, S * 5))
    t = escala(cristal[p - 1], S, S)
    for cx, cy in celdas:
        capa.alpha_composite(t, (S // 2 + cx * S, S // 2 + cy * S))
    capa = capa.rotate(giro, Image.BICUBIC, expand=True)
    capa = capa.crop(capa.getbbox())
    som = Image.new("RGBA", capa.size, (0, 0, 0, 0))
    som.putalpha(capa.getchannel("A").point(lambda v: v * 0.75))
    lienzo = Image.new("RGBA", (N, N))
    lienzo.paste(som, (round(x - capa.width / 2) + 12, round(y - capa.height / 2) + 18))
    cov.alpha_composite(lienzo.filter(ImageFilter.GaussianBlur(12)))
    lienzo = Image.new("RGBA", (N, N))
    lienzo.paste(capa, (round(x - capa.width / 2), round(y - capa.height / 2)))
    cov.alpha_composite(lienzo)


pieza([(1, 0), (0, 1), (1, 1), (2, 1)], 5, 285, 520, 12)
pieza([(1, 0), (2, 0), (0, 1), (1, 1)], 4, 745, 560, -10)
for i in range(7):
    pieza([(0, 0)], (3, 1, 6, 2, 7, 3, 5)[i], S / 2 + (i - 0.04) * S, 792)
    pieza([(0, 0)], (2, 7, 4, 5, 1, 6, 4)[i], S / 2 + (i - 0.04) * S, 792 + S)
w = 960
rot = escala(rotulo, w, round(w * rotulo.height / rotulo.width))
som = Image.new("RGBA", (N, N))
som.paste((5, 3, 15, 255), (32, 36), rot.getchannel("A"))
a = som.getchannel("A").filter(ImageFilter.MaxFilter(25)).filter(ImageFilter.GaussianBlur(9))
som = Image.new("RGBA", (N, N), (5, 3, 15, 255))
som.putalpha(a)
cov.alpha_composite(som)
cov.alpha_composite(rot, (32, 36))
cov.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(DST, "cover.png"))
