"""El guardia pasa a ser un agente de la Policía Nacional: uniforme azul marino y POLICÍA en la espalda y el pecho. Retoca datos/gente.jpg en su sitio
(celdas de la columna 3, filas 2 y 3). Hay que pasarlo después de gente.py, una sola vez."""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFont
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Candela', 'datos'); CW, CH = 341, 512
im = Image.open(f'{D}/gente.jpg').convert('RGB'); a = np.asarray(im).astype('f4')
for fila in (2, 3):
    x0, y0 = 3*CW, fila*CH; c = a[y0:y0+CH, x0:x0+CW]; lum = c @ [.3, .59, .11]; sat = c.max(2)-c.min(2); yy, xx = np.mgrid[:CH, :CW]
    ropa = (sat < 26) & (lum > 40) & (lum < 200) & (yy > 118) & (yy < 300) & (np.abs(xx-CW/2) < 78)      # la camisa gris (no la piel, que es casi blanca, ni el cinturón)
    k = np.clip(lum/135, .35, 1.5)[..., None]; c[ropa] = (np.array([26, 38, 84.])*k)[ropa]
    pant = (yy >= 300) & (yy < 470) & (lum < 120) & (np.abs(xx-CW/2) < 70); c[pant] = (np.array([22, 30, 66.])*np.clip(lum/60, .5, 1.8)[..., None])[pant]
    gorra = (yy < 60) & (lum < 110) & (sat < 40); c[gorra] = (np.array([22, 32, 74.])*np.clip(lum/60, .5, 1.9)[..., None])[gorra]
    a[y0:y0+CH, x0:x0+CW] = c
im = Image.fromarray(np.clip(a, 0, 255).astype('u1')); d = ImageDraw.Draw(im); f = ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', 19)
d.text((3*CW+CW/2, 3*CH+172), 'POLICÍA', font=f, fill=(240, 240, 240), anchor='mm')                         # espalda
f2 = ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', 9); d.text((3*CW+CW/2+22, 2*CH+178), 'POLICÍA', font=f2, fill=(235, 235, 235), anchor='mm')
im.save(f'{D}/gente.jpg', quality=93)
im.crop((3*CW, 2*CH, 4*CW, 4*CH)).save('/tmp/guardia.png')
