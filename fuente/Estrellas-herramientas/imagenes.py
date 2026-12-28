# Recorta las láminas de ElevenLabs y crea img/ y cover.png. Uso: python3 imagenes.py <originales>   (Pillow, numpy)
import sys, os
import numpy as np
from PIL import Image
O = sys.argv[1]; J = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Estrellas'); S = J + '/img/'

def celdas(n, umbral=24):
    im = Image.open(f'{O}/{n}.png').convert('RGBA'); w = im.width // 4
    for i in range(16):
        c = im.crop((i % 4 * w, i // 4 * w, (i % 4 + 1) * w, (i // 4 + 1) * w))
        a = np.asarray(c)[..., 3] > umbral; ys, xs = np.where(a)
        yield i, c, (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)

# Personajes: los cuatro dibujos de cada uno van en una tira de celdas iguales, con los pies a la misma altura (y = 236).
for i, c, (x0, y0, x1, y1) in celdas('personajes'):
    if i % 4 == 0: tira = Image.new('RGBA', (1024, 256))
    x = (256 - (x1 - x0)) // 2 if i % 4 != 3 else x0
    tira.paste(c.crop((x0, y0, x1, y1)), (i % 4 * 256 + x, 236 - (y1 - y0)))
    if i % 4 == 3: tira.save(f'{S}p{i // 4 + 1}.png')

def suelta(lamina, nombres):
    for i, c, caja in celdas(lamina):
        if nombres[i]: c.crop(caja).save(f'{S}{nombres[i]}.png')
suelta('props', [f'{a}{k}' for a in ('prado', 'lago', 'dunas') for k in (1, 2, 3, 4)] + ['volcan1', 'volcan2', 'luna1', 'luna2'])
suelta('objetos', ['estrella', 'fugaz', None, 'nido', 'iman', 'botas', 'escudo', 'rayo', 'sombra1', 'sombra2', 'sombra3', None, 'portal1', 'portal2', 'geiser1', 'geiser2'])

for n in ('prado', 'lago', 'dunas', 'volcan', 'luna', 'portada'):
    Image.open(f'{O}/{n}.png').convert('RGB').save(f'{S}{n}.jpg', quality=88)
p = Image.open(f'{O}/portada.png').convert('RGB'); h = p.height
x = int(p.width * .985) - h
p.crop((x, 0, x + h, h)).resize((512, 512), Image.LANCZOS).save(J + '/cover.png')
for n in ('prado', 'lago', 'dunas', 'volcan', 'luna'):     # miniaturas del mapa
    Image.open(f'{O}/{n}.png').convert('RGB').resize((400, 225), Image.LANCZOS).save(f'{S}{n}_mini.jpg', quality=88)
