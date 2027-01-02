# 2.82: láminas y hojas de La marea y El acueducto. Uso: python3 nuevas282.py <carpeta con los png>
# Pasa los fondos a img/*.jpg y añade (o cambia) en piezas.lua solo las líneas de sus hojas; no toca las demás.
import os, re, sys
from PIL import Image
D = sys.argv[1]; J = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'CapaYAcero')
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'piezas.py')).read()
exec(compile(src[:src.index("s = '-- Recuadros")].replace('__file__', repr(os.path.abspath(__file__))), 'piezas', 'exec'))   # hoja() y hoja2()
def fondo(n, w, h, corte=None, dst=None):
    f = f'{D}/fondo_{n}.png'
    if not os.path.exists(f): print('falta', n); return
    im = Image.open(f).convert('RGB')
    if corte: im = im.crop(corte)
    im.resize((w, h), Image.LANCZOS).save(f'{J}/img/fondo_{dst or n}.jpg', quality=86)
for n in 'pajar', 'granero', 'muelas', 'carcavos', 'darsena', 'peciobat', 'peciobod', 'peciocam': fondo(n, 2160, 720)
fondo('engranajes', 1800, 900); fondo('salinas', 2880, 960)
fondo('almenara', 560, 1120); fondo('almenara', 560, 1120, dst='pozo')
L = []
MOLINO = ['saltheap', 'saltbasket', 'salttools', 'millstones', 'cogwheel', 'saltraft', 'bpostM', 'bpier', 'beacon', 'strawbed', 'sloop', 'windlass',
          'saltcone', 'wreckcannon', 'sluicegate', 'fishnets']
if os.path.exists(f'{D}/molino.png'): L.append(hoja('molino', 'molino', MOLINO, 4, 1280))
fondo('arrabal', 2160, 720)
# el acueducto: tres vanos que casan por los lados. Cada vano (ab1..ab3) va de eje a eje de pilar; apier es un pilar suelto
im = Image.open(f'{D}/arcos.png').convert('RGBA'); a = np.asarray(im).copy(); idx = nd.distance_transform_edt(a[..., 3] < 128, return_distances=False, return_indices=True)
a[..., :3] = a[..., :3][idx[0], idx[1]]; Image.fromarray(a).save(f'{J}/img/arcos.png')
top = 10
L.append('  arcos = {%s},\n' % ', '.join('%s={%d, %d, %d, %d}' % q for q in [('ab1', 0, top, 348, 1024-top), ('ab2', 348, top, 328, 1024-top), ('ab3', 676, top, 348, 1024-top),
  ('apier', 282, 268, 134, 756), ('aband', 0, top, 1024, 84)]))
L.append(hoja('acueducto', 'acueducto', ['slab', 'acrane', 'stonenet', 'ashlars', 'scafframe', 'mortar', 'sled', 'pulleyw', 'brokenpier', 'acbrazier', 'chevaux', 'flask',
  'sawhorse', 'snowdrift', 'icetrough', 'canvas'], 4, 1280))
t = open(f'{J}/piezas.lua').read()
for l in L:
    k = l.split('=')[0].strip(); t = re.sub(r'(?m)^  %s = .*\n' % k, '', t); i = t.rindex('}'); t = t[:i] + l + t[i:]
open(f'{J}/piezas.lua', 'w').write(t)
