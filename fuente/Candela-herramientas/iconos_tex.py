"""Monumentos y estatuas de Madrid pintados (láminas de ElevenLabs, con fondo transparente) -> ../Candela/datos/iconos.png y iconos.json.
Cada edificio es un alzado recortado que el juego pone de pie delante de su casa; las estatuas, una lámina de 4 × 4.   python3 iconos_tex.py [carpeta de originales]"""
import sys, os, json, numpy as np
from PIL import Image
from scipy import ndimage
O = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/candela/imagenes-originales/madrid3/'
AQUI = os.path.dirname(os.path.abspath(__file__)); D = os.path.join(AQUI, '..', 'Candela', 'datos')
ANCHO = dict(plazamayor=1024, panaderia=960, cibeles=860, bancoesp=720, almudena=720, iglesia=620, teatroreal=660, congreso=760, bellasartes=620, telefonica=520, metropolis=420, capitol=350, prado=1500, sanmiguel=800)
EST = 'felipe3 carlos3 oso cibelesf neptuno felipe4 cervantes leon calderon mariblanca isabel2 velazquez reloj chapitel apolo farolon'.split()
def recorta(im):
    a = np.asarray(im)[..., 3] > 150; filas = a.sum(1) > a.shape[1]*.03; cols = a.sum(0) > 4
    et, n = ndimage.label(filas); k = 1+int(np.argmax(ndimage.sum(filas, et, range(1, n+1)))); ys = np.where(et == k)[0]      # la franja de filas más alta: fuera queda cualquier resto suelto
    y0 = ys[0]
    while y0 > 0 and a[y0-1].any() and (et[y0-1] == k or a[y0-1].sum() > 2): y0 -= 1                                      # hacia arriba sí se sigue: agujas, veletas y estatuas
    xs = np.where(a[y0:ys[-1]+1].any(0))[0]; return im.crop((xs[0], y0, xs[-1]+1, ys[-1]+1))
piezas = []
for n, w in ANCHO.items():
    im = recorta(Image.open(f'{O}/{n}.png').convert('RGBA'))
    if n == 'plazamayor':                                       # los soportales: lo oscuro de entre los pilares se abre, para ver la galería de detrás
        q = np.asarray(im).copy(); y = int(q.shape[0]*.79); z = q[y:, :, :3].astype('f4'); lum = z @ [.3, .59, .11]; pil = ndimage.binary_dilation(ndimage.binary_opening(lum > 112, iterations=3), iterations=5)
        q[y:, :, 3] = np.where(pil, 255, 0); q[y:y+int(q.shape[0]*.035), :, 3] = 255; im = Image.fromarray(q)
    piezas.append((n, im, w))
h = Image.open(f'{O}/estatuas.png').convert('RGBA'); t = h.width//4
for i, n in enumerate(EST):
    c = h.crop((i % 4*t, i//4*t, i % 4*t+t, i//4*t+t)); bb = Image.fromarray((np.asarray(c)[..., 3] > 60).astype('u1')*255).getbbox(); c = c.crop(bb); piezas.append((n, c, round(264*c.width/max(c.size))))
W, H, M = 4096, 2048, 6
for esc in np.arange(1., .5, -.02):
    cajas = sorted(((n, im, max(8, round(w*esc)), max(8, round(w*esc*im.height/im.width))) for n, im, w in piezas), key=lambda q: -q[3]); x = y = alto = 0; sitio = {}; cabe = True
    for n, im, w, hh in cajas:
        if x+w+M > W: x = 0; y += alto+M; alto = 0
        if y+hh+M > H: cabe = False; break
        sitio[n] = (x+M//2, y+M//2, w, hh); x += w+M; alto = max(alto, hh)
    if cabe: break
print('escala', round(float(esc), 2)); o = Image.new('RGBA', (W, H)); info = {}
for n, im, _ in piezas:
    x, y, w, hh = sitio[n]; q = np.asarray(im.resize((w, hh), Image.LANCZOS)).astype('f4'); q[..., 3] = np.clip((q[..., 3]-90)*2.4, 0, 255); o.paste(Image.fromarray(q.astype('u1'), 'RGBA'), (x, y)); info[n] = [x/W, y/H, (x+w)/W, (y+hh)/H, w/hh]
a = np.asarray(o).astype('f4'); al = a[..., 3:]/255; rgb = a[..., :3]*al                                                # el color se extiende por fuera del borde, para que no salga un filo oscuro
for s_ in (2, 5): g = ndimage.gaussian_filter(rgb, (s_, s_, 0)); dn = ndimage.gaussian_filter(al, (s_, s_, 0)); a[..., :3] = np.where(al > .5, a[..., :3], np.where(dn > .02, g/np.maximum(dn, 1e-4), a[..., :3]))
Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA').save(f'{D}/iconos.png'); json.dump(info, open(os.path.join(AQUI, 'iconos.json'), 'w'), indent=1); print(len(info), 'piezas')
