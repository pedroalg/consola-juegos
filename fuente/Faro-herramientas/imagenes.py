"""Recorta las láminas de ElevenLabs y crea img/ y cover.png de Faro.
Uso: python3 imagenes.py CARPETA_ORIGINALES      (Pillow, numpy, scipy)"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

O = sys.argv[1]
J = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Faro")
I = os.path.join(J, "img")
os.makedirs(I, exist_ok=True)


def encoge(im, w, h):
    """Con alfa premultiplicado, para no dejar halos."""
    return im.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")


def objetos(nombre):
    """Las nueve figuras de una lámina de 3 x 3, recortadas a su caja."""
    im = Image.open(os.path.join(O, nombre + ".png")).convert("RGBA")
    lab, n = ndimage.label(np.asarray(im)[..., 3] > 60)
    tam = np.bincount(lab.ravel())[1:]
    cajas = ndimage.find_objects(lab)
    mayores = sorted(np.argsort(tam)[-9:], key=lambda k: ((cajas[k][0].start + cajas[k][0].stop) * 3 // (2 * im.height),
                                                          cajas[k][1].start))
    for k in mayores:
        y, x = cajas[k]
        yield im.crop((x.start - 3, y.start - 3, x.stop + 3, y.stop + 3))


def guarda(im, nombre, lado):
    e = lado / max(im.size)
    encoge(im, round(im.width * e), round(im.height * e)).save(os.path.join(I, nombre + ".png"))


for im, (n, l) in zip(objetos("piezas"), [("espejo", 256), ("medio", 256), ("prisma", 224), ("lente", 224), ("faro", 224),
                                          ("marco", 224), ("isla", 256), ("balsa", 256), ("isla8", 256)]):
    guarda(im, n, l)
for im, (n, l) in zip(objetos("cosas"), [("barco", 256), ("gaviota1", 256), ("gaviota2", 256), ("roca1", 256), ("roca2", 256),
                                         ("concha", 128), ("ojo", 224), ("tabla", 512), ("losa", 256)]):
    guarda(im, n, l)

# La vela va aparte para teñirla: lo claro y sin color del barco, solo la mancha mayor
b = np.asarray(Image.open(os.path.join(I, "barco.png"))).astype(float)
claro = (b[..., :3].min(-1) > 135) & (b[..., :3].max(-1) - b[..., :3].min(-1) < 60) & (b[..., 3] > 120)
lab, n = ndimage.label(claro)
vela = ndimage.binary_fill_holes(lab == 1 + np.argmax(np.bincount(lab.ravel())[1:]))
vela = ndimage.gaussian_filter(ndimage.binary_dilation(vela).astype(float), .7)
v = b[..., :3].mean(-1)
v = np.clip(v / np.percentile(v[vela > .9], 85), 0, 1) * 255
Image.fromarray(np.dstack([v, v, v, vela * b[..., 3]]).astype("uint8")).save(os.path.join(I, "vela.png"))

for k in range(1, 5):
    Image.open(f"{O}/mar{k}.png").convert("RGB").resize((1600, 900), Image.LANCZOS).save(f"{I}/mar{k}.jpg", quality=86)
p = Image.open(f"{O}/portada.png").convert("RGB")
p.save(f"{I}/portada.jpg", quality=88)
p.crop((p.width - p.height, 0, p.width, p.height)).resize((512, 512), Image.LANCZOS).save(os.path.join(J, "cover.png"))

# Luz: corte de un rayo (halo ancho y centro vivo) y un brillo redondo
y = np.abs(np.linspace(-1, 1, 64))
halo = np.exp(-(y / .34) ** 2) * .38 + np.exp(-(y / .1) ** 2) * .75
halo *= np.clip((1 - y) * 4, 0, 1)
rayo = np.repeat((np.clip(halo, 0, 1) * 255)[:, None], 4, 1)
Image.fromarray(np.dstack([np.full_like(rayo, 255)] * 3 + [rayo]).astype("uint8")).save(f"{I}/rayo.png")
g = np.hypot(*np.meshgrid(np.linspace(-1, 1, 128), np.linspace(-1, 1, 128)))
g = np.clip(1 - g, 0, 1) ** 2 * 255
Image.fromarray(np.dstack([np.full_like(g, 255)] * 3 + [g]).astype("uint8")).save(f"{I}/brillo.png")
