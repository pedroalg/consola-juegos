# Animación pintada de Montiel a partir de clips de vídeo (ElevenLabs, fondo verde): recorta el verde, elige fotogramas
# y monta una hoja por movimiento en img/mt_<nombre>.png, con sus datos en film_datos.lua.
#   python3 -I animacion.py <carpeta con montiel-<clip>-original.mp4>
# Los clips salen de la misma figura de partida (animacion/montiel_guardia_verde.png), así que todos comparten ancla.
import os, subprocess, sys, tempfile
import numpy as np
from PIL import Image
D = sys.argv[1]
J = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'CapaYAcero')
ESC = 0.25                       # de 1080p al tamaño de la hoja
X0, X1, Y0, Y1 = -560, 1000, -900, 30   # recorte alrededor del ancla (los pies en el primer fotograma), en píxeles de 1080p
# movimiento = (clip, fotogramas del clip a 24 por segundo, recentrar)
MOV = [
  ('guardia', 'estocada', [0], False),
  ('estocada', 'estocada', [24, 30, 34, 38, 42, 46, 54, 62, 68, 74, 80], False),
  ('tajo', 'tajo', [12, 18, 22, 26, 30, 33, 36, 39, 45, 54, 60, 66, 72], False),
  ('reves', 'reves', [18, 21, 24, 27, 30, 33, 36, 39, 42, 45, 48, 54], False),
  ('parada', 'parada', [12, 15, 18, 21, 24, 30, 36, 40, 44, 48], False),
  ('fuerte', 'fuerte', [12, 16, 20, 24, 30, 36, 39, 42, 45, 48, 56, 64, 72, 78, 84], False),
  ('avance', 'pasos', list(range(6, 49, 3)), True),
  ('atras', 'pasos', list(range(72, 109, 3)), True),
]
def recorta(im):
    a = np.asarray(im.convert('RGB')).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    sobra = g - np.maximum(r, b)
    alfa = 1 - np.clip((sobra - 18)/50.0, 0, 1)
    g2 = np.minimum(g, np.maximum(r, b) + 8)
    return np.dstack([r, g2, b, alfa*255]).astype(np.uint8)
tmp = tempfile.mkdtemp()
cache = {}
def cuadro(clip, i):
    if clip not in cache:
        d = os.path.join(tmp, clip); os.makedirs(d)
        subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{D}/montiel-{clip}-original.mp4', f'{d}/f%03d.png'], check=True)
        cache[clip] = d
    return recorta(Image.open(f'{cache[clip]}/f{i+1:03d}.png'))
def pies(k):
    al = k[..., 3] > 128
    ys = np.where(al.any(axis=1))[0]; y1 = ys.max()
    xs = np.where(al[y1-25:y1+1].any(axis=0))[0]
    return (xs.min() + xs.max())/2, y1
def centro(k, ay):            # centro del cuerpo a la altura de las caderas (la espada y la capa no cuentan)
    al = k[int(ay-420):int(ay-250), :, 3] > 128
    xs = np.where(al.any(axis=0))[0]
    return np.median(np.where(al)[1]) if len(xs) else None
ax, ay = pies(cuadro('estocada', 0))
print('ancla', ax, ay)
w, h = int((X1-X0)*ESC), int((Y1-Y0)*ESC)
out = ['-- Hecho por herramientas/animacion.py: no tocar a mano.', 'return {', '  w=%d, h=%d, ax=%.1f, ay=%.1f,' % (w, h, -X0*ESC, -Y0*ESC), '  mov = {']
for nombre, clip, idx, rec in MOV:
    cols = min(8, len(idx)); rows = (len(idx)+cols-1)//cols
    hoja = Image.new('RGBA', (cols*w, rows*h), (0, 0, 0, 0))
    c0 = centro(cuadro(clip, 0), ay) if rec else None
    for n, i in enumerate(idx):
        k = cuadro(clip, i)
        dx = 0
        if rec:
            c = centro(k, ay); dx = (c - c0) if c is not None else 0
        im = Image.fromarray(k, 'RGBA')
        x0 = int(round(ax + dx + X0)); y0 = int(round(ay + Y0))
        tr = Image.new('RGBA', (X1-X0, Y1-Y0), (0, 0, 0, 0)); tr.paste(im, (-x0, -y0))
        hoja.paste(tr.resize((w, h), Image.LANCZOS), ((n % cols)*w, (n//cols)*h))
    a = np.asarray(hoja).copy(); a[a[..., 3] == 0] = 0
    Image.fromarray(a, 'RGBA').save(f'{J}/img/mt_{nombre}.png')
    out.append("    %s = {n=%d, cols=%d}," % (nombre, len(idx), cols))
    print(nombre, len(idx), hoja.size)
out += ['  },', '}', '']
open(f'{J}/film_datos.lua', 'w').write('\n'.join(out))
