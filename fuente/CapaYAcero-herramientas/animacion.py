# Animación pintada de Montiel a partir de clips de vídeo (ElevenLabs, fondo verde): recorta el verde, elige fotogramas
# y monta una hoja por movimiento en img/mt_<nombre>.png, con sus datos en film_datos.lua.
#   python3 -I animacion.py <carpeta con montiel-<clip>-original.mp4>
# Los clips salen de la misma figura de partida (animacion/montiel_guardia_verde.png), así que todos comparten ancla.
import os, subprocess, sys, tempfile
import numpy as np
from PIL import Image
from scipy import ndimage
D = sys.argv[1]
J = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'CapaYAcero')
ESC = 0.25                       # de 1080p al tamaño de la hoja
YA, YB = -960, 30                # recorte en vertical alrededor del ancla (los pies en el primer fotograma), en píxeles de 1080p
ANCHO = (-560, 1000)             # recorte en horizontal para los golpes (la espada llega lejos)
CORTO = (-420, 520)              # y para lo demás
COLG = (-420, 520, -960, 260)    # colgado: la figura baja, hacen falta píxeles por debajo del ancla
# movimiento = (clip, fotogramas del clip a 24 por segundo, recorte, modo)
#   modo: None = tal cual; 'c' = recentrar por las caderas (ciclos en el sitio); 's' = además apoyar el punto más bajo en el suelo
#   (saltos: la altura la pone el juego); 't' = colgar: lo más alto de la figura queda a una altura fija (las manos en la cornisa)
r3 = lambda a, b: list(range(a, b+1, 3))
MOV = [
  ('guardia', 'estocada', [0], ANCHO, None),
  ('estocada', 'estocada', [24, 30, 34, 38, 42, 46, 54, 62, 68, 74, 80], ANCHO, None),
  ('tajo', 'tajo', [12, 18, 22, 26, 30, 33, 36, 39, 45, 54, 60, 66, 72], ANCHO, None),
  ('reves', 'reves', [18, 21, 24, 27, 30, 33, 36, 39, 42, 45, 48, 54], ANCHO, None),
  ('parada', 'parada', [12, 15, 18, 21, 24, 30, 36, 40, 44, 48], ANCHO, None),
  ('fuerte', 'fuerte', [12, 16, 20, 24, 30, 36, 39, 42, 45, 48, 56, 64, 72, 78, 84], ANCHO, None),
  ('avance', 'pasos', r3(6, 48), ANCHO, 'c'),
  ('atras', 'pasos', r3(72, 108), ANCHO, 'c'),
  ('correr', 'correr', list(range(24, 47, 2)), ANCHO, 'c'),             # un ciclo entero dura unos 23 fotogramas del vídeo
  ('salto', 'salto', [18, 21, 24, 39, 42, 45, 48], CORTO, 's'),      # 1-2 despega, 3 sube, 4-6 arriba, 7 cae
  ('agachado', 'salto', [51, 57, 66, 81, 90, 99], ANCHO, None),      # cae en cuclillas y se levanta
  ('herido', 'herido', [63, 66, 69, 72, 78, 87], ANCHO, None),
  ('muerte', 'muerte', [15, 18, 21, 24, 27, 30, 33, 36, 39, 42, 45, 48, 54, 60, 72], ANCHO, None),
  ('barrido', 'barrido', [12, 15, 18, 21, 30, 45, 60, 63, 66, 69], ANCHO, None),
  ('aire', 'aire', [24, 27, 30, 33, 36, 39], ANCHO, 's'),             # tajo en el aire
  ('picado', 'aire', [81, 84, 87], ANCHO, 's'),                       # punta abajo
  ('pistola', 'pistola', [24, 27, 30, 33, 39, 45, 51], CORTO, None),
  ('colgado', 'colgado', [33, 36, 39, 42, 45], COLG, 't'),
  ('trepar', 'colgado', [48, 51, 54, 57], CORTO, None),
  ('limpia', 'envainar', r3(9, 45), ANCHO, None),                     # pasa la mano por la hoja
  ('envaina', 'envainar', r3(48, 72), CORTO, None),
  ('reposo', 'envainar', [78, 84, 90, 96, 99, 102, 105, 108, 111, 114, 117], CORTO, None),   # 1-3 tranquilo; 4-11 se cala el sombrero
  ('trote', 'paseo', list(range(70, 86, 2)), CORTO, 'c'),             # corre con la espada envainada: un ciclo, unos 16 fotogramas
]
def recorta(im):
    a = np.asarray(im.convert('RGB')).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    sobra = g - np.maximum(r, b)
    alfa = 1 - np.clip((sobra - 18)/50.0, 0, 1)
    g2 = np.minimum(g, np.maximum(r, b) + 8)
    # fuera las motas sueltas (salpicaduras que pinta el modelo): solo queda lo que toca a la figura
    lab, n = ndimage.label(alfa > 0.5)
    if n > 1:
        tam = ndimage.sum(np.ones_like(lab), lab, range(1, n+1))
        gordo = ndimage.binary_dilation(lab == (1 + int(np.argmax(tam))), iterations=6)
        alfa = alfa*ndimage.binary_dilation(np.isin(lab, [i+1 for i in range(n) if tam[i] > 600]) | gordo, iterations=2)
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
def centro(k):                # centro del cuerpo: la mediana de la masa (la espada y la capa pesan poco)
    al = k[..., 3] > 128
    return np.median(np.where(al)[1])
ax, ay = pies(cuadro('estocada', 0))
print('ancla', ax, ay)
out = ['-- Hecho por herramientas/animacion.py: no tocar a mano.', 'return {', '  mov = {']
for nombre, clip, idx, caja, modo in MOV:
    X0, X1 = caja[:2]
    Y0, Y1 = caja[2:] if len(caja) > 2 else (YA, YB)
    w = int((X1-X0)*ESC); h = int((Y1-Y0)*ESC)
    cols = min(8, len(idx)); rows = (len(idx)+cols-1)//cols
    hoja = Image.new('RGBA', (cols*w, rows*h), (0, 0, 0, 0))
    c0 = centro(cuadro(clip, 0))
    for n, i in enumerate(idx):
        k = cuadro(clip, i)
        dx = dy = 0
        if modo:
            dx = centro(k) - c0
            ys = np.where((k[..., 3] > 128).sum(axis=1) > 8)[0]
            if modo == 's': dy = ys.max() - ay
            if modo == 't': dy = ys.min() - (ay - 714)   # 714 px del vídeo = 100 px en el juego
        im = Image.fromarray(k, 'RGBA')
        x0 = int(round(ax + dx + X0)); y0 = int(round(ay + dy + Y0))
        tr = Image.new('RGBA', (X1-X0, Y1-Y0), (0, 0, 0, 0)); tr.paste(im, (-x0, -y0))
        hoja.paste(tr.resize((w, h), Image.LANCZOS), ((n % cols)*w, (n//cols)*h))
    a = np.asarray(hoja).copy(); a[a[..., 3] == 0] = 0
    Image.fromarray(a, 'RGBA').save(f'{J}/img/mt_{nombre}.png')
    out.append("    %s = {n=%d, cols=%d, w=%d, h=%d, ax=%.1f, ay=%.1f}," % (nombre, len(idx), cols, w, h, -X0*ESC, -Y0*ESC))
    print(nombre, len(idx), hoja.size)
out += ['  },', '}', '']
open(f'{J}/film_datos.lua', 'w').write('\n'.join(out))
