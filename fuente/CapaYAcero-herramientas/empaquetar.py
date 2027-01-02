# Empaqueta el juego en juegos/CapaYAcero.love adelgazando las imágenes (la carpeta fuente se queda como está).
#   python3 empaquetar.py            (necesita: pip install imagequant pillow)
# - PNG con color y transparencia: paleta de 256 colores con tramado (libimagequant); a la vista no cambia y pesa un tercio.
# - JPG de los fondos: calidad 78 (84 hasta la 2.83) con color a media resolución.
# - Música (mus_*) y ambientes (amb_*): Vorbis de calidad 3 (unos 110 kb/s). GitHub no admite archivos de más de 100 MB
#   y el .love rondaba los 97: si se acerca otra vez, hay que adelgazar más aquí. Necesita ffmpeg.
# - cover.png y las texturas en gris (tex_*.png) no se tocan.
import os, shutil, subprocess, sys, tempfile, zipfile
from concurrent.futures import ThreadPoolExecutor
import imagequant
from PIL import Image
AQUI = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(AQUI, '..', 'CapaYAcero')
DST = os.path.join(AQUI, '..', '..', 'juegos', 'CapaYAcero.love')
tmp = tempfile.mkdtemp()
T = os.path.join(tmp, 'j')
shutil.copytree(SRC, T, ignore=shutil.ignore_patterns('.*'))
antes = despues = 0
for f in sorted(os.listdir(os.path.join(T, 'img'))):
    p = os.path.join(T, 'img', f)
    a = os.path.getsize(p)
    if f.endswith('.png') and not f.startswith('tex_'):
        im = Image.open(p)
        if im.mode == 'RGBA':
            imagequant.quantize_pil_image(im, dithering_level=1.0, max_colors=256, min_quality=0, max_quality=100).save(p)
    elif f.endswith('.jpg'):
        Image.open(p).convert('RGB').save(p, quality=78, subsampling=2, optimize=True)
    if os.path.getsize(p) > a: shutil.copyfile(os.path.join(SRC, 'img', f), p)
    antes += a; despues += os.path.getsize(p)
def suena(f):
    p = os.path.join(T, 'snd', f); q = p+'.tmp.ogg'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', p, '-c:a', 'libvorbis', '-q:a', '3', q], check=True)
    if os.path.getsize(q) < os.path.getsize(p): os.replace(q, p)
    else: os.remove(q)
with ThreadPoolExecutor(4) as ex: list(ex.map(suena, [f for f in os.listdir(os.path.join(T, 'snd')) if f.startswith(('mus_', 'amb_'))]))
if os.path.exists(DST): os.remove(DST)
with zipfile.ZipFile(DST, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for d, ds, fs in os.walk(T):
        ds.sort()
        for f in sorted(fs):
            p = os.path.join(d, f)
            zi = zipfile.ZipInfo(os.path.relpath(p, T).replace(os.sep, '/'), (2026, 1, 1, 0, 0, 0))
            zi.compress_type = zipfile.ZIP_STORED if f.endswith(('.ogg', '.jpg', '.png')) else zipfile.ZIP_DEFLATED
            zi.external_attr = 0o644 << 16
            with open(p, 'rb') as h: z.writestr(zi, h.read())
shutil.rmtree(tmp)
print('img: %.1f MB -> %.1f MB; .love: %.1f MB' % (antes/1e6, despues/1e6, os.path.getsize(DST)/1e6))
