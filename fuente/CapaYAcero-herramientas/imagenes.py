# Pasa las imágenes generadas con ElevenLabs a CapaYAcero/img: fondos y portada a jpg, y texturas a gris de 512x512
# sin costura y con gris medio 0,5 (kit.lua las tiñe). También hace cover.png a partir de la portada.
# Uso: python3 imagenes.py <carpeta con los png>
import os, re, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = sys.argv[1]; AQ = os.path.dirname(os.path.abspath(__file__)); J = os.path.join(AQ, '..', 'CapaYAcero'); SAL = os.path.join(J, 'img')
os.makedirs(SAL, exist_ok=True)
for n in 'fondo_villa', 'fondo_arenal', 'fondo_alcazar', 'fondo_sierra', 'portada', 'fondo_plaza', 'fondo_taberna', 'fondo_minas', 'fondo_cocinas', 'fondo_galeria', 'fondo_obrador', 'fondo_archivo', 'fondo_toledo', 'fondo_calle', 'fondo_forja', 'fondo_patio', 'fondo_camino', 'fondo_venta', 'fondo_cadiz', 'fondo_bateria', 'fondo_bodega', 'fondo_camara', 'fondo_celdas', 'fondo_patiocarcel', 'fondo_cocinacarcel', 'fondo_azotea':
    Image.open(f'{D}/{n}.png').convert('RGB').save(f'{SAL}/{n}.jpg', quality=90, subsampling=0)
# capítulos 9 a 12 (2.68), algo más comprimidos porque el .love no puede pasar de 100 MB
for n in 'sanblas', 'claustro', 'refectorio', 'biblioteca', 'cripta', 'iglesia', 'segovia', 'laminado', 'canal', 'fundicion', 'recibos', 'navidad', 'soportales', 'retratos', 'despacho', 'brigida', 'epilogo', 'torre':
    Image.open(f'{D}/fondo_{n}.png').convert('RGB').save(f'{SAL}/fondo_{n}.jpg', quality=86)

CONTRASTE = {'stone': .13, 'brick': .14, 'plaster': .055, 'rock': .13, 'wood': .13}
for n, c in CONTRASTE.items():
    im = Image.open(f'{D}/tex_{n}.png').convert('L').resize((512, 512), Image.LANCZOS)
    a = np.asarray(im).astype('f4')/255
    # quita las manchas grandes, que delatarían la repetición (en mosaico, para no crear bordes)
    g = np.tile(a, (3, 3)); b = np.asarray(Image.fromarray((g*255).astype('u1')).filter(ImageFilter.GaussianBlur(70))).astype('f4')[512:1024, 512:1024]/255
    a = a-b; a = a/a.std()*c
    Image.fromarray((np.clip(.5+a, .04, 1)*255).astype('u1')).save(f'{SAL}/tex_{n}.png')

# carátula del cartucho: el espadachín grande, con el título y la versión arriba
im = Image.open(f'{D}/portada.png').convert('RGB'); X, Y, L = [int(v) for v in os.environ.get('RECORTE', '1024,0,1024').split(',')]
im = im.crop((X, Y, X+L, Y+L)).resize((512, 512), Image.LANCZOS)
v = np.linspace(1, 0, 190)[:, None, None]; a = np.asarray(im).astype('f4').copy(); a[:190] = a[:190]*(1-.6*v)+np.array([10, 4, 26])*.6*v
im = Image.fromarray(a.astype('u1')); d = ImageDraw.Draw(im); F = f'{J}/font/TorreFarfan.ttf'
ver = re.search(r"return '(.+)'", open(f'{J}/version.lua').read()).group(1)
f = ImageFont.truetype(F, 30); d.text((258, 30), 'EL CAPITÁN', font=f, fill=(14, 5, 28), anchor='mm'); d.text((256, 28), 'EL CAPITÁN', font=f, fill=(255, 240, 210), anchor='mm')
f = ImageFont.truetype(F, 52); d.text((259, 76), 'DE LAS SOMBRAS', font=f, fill=(14, 5, 28), anchor='mm'); d.text((256, 73), 'DE LAS SOMBRAS', font=f, fill=(255, 219, 128), anchor='mm')
d.rounded_rectangle((28, 112, 130, 148), 10, fill=(14, 5, 28), outline=(255, 219, 128), width=2)
d.text((79, 129), ver, font=ImageFont.truetype(F, 27), fill=(255, 219, 128), anchor='mm'); im.save(f'{J}/cover.png')

# ilustraciones de las escenas (esc_*.png), a 1280x720
for f in sorted(os.listdir(D)):
    if f.startswith('esc_') and f.endswith('.png'):
        im = Image.open(f'{D}/{f}').convert('RGB')   # las viñetas (esc_v_*) son cuadradas
        im.resize((900, 900) if im.width == im.height else (1280, 720), Image.LANCZOS).save(f'{SAL}/{f[:-4]}.jpg', quality=88)
        print(f)
