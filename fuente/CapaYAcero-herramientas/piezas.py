# Pasa las hojas de piezas pintadas (personajes 3x3 y objetos 4x4, png con transparencia) a CapaYAcero/img/pj_*.png
# y objetos.png, y anota en CapaYAcero/piezas.lua el recuadro de cada pieza.
# Uso: python3 piezas.py <carpeta con las hojas>
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
D = sys.argv[1]; J = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'CapaYAcero')
PJ = ['head', 'torso', 'feather', 'upper', 'fore', 'thigh', 'boot', 'cape', 'weapon']
OBJ = ['coin', 'lantern', 'barrel', 'crate', 'pots', '_pino', '_cipres', 'brazier', 'chandelier', 'candelabra', 'armor',
       'torch', 'banner', 'stork', 'cross', 'bell']

def hoja(src, dst, names, n, size):
    im = Image.open(f'{D}/{src}.png').convert('RGBA')
    a = np.asarray(im).copy(); al = a[..., 3]; W = a.shape[0]
    # cada mancha suelta pertenece a la casilla donde cae su centro
    lab, k = nd.label(nd.binary_dilation(al > 40, iterations=3)); boxes = {}
    for i, sl in enumerate(nd.find_objects(lab), 1):
        area = ((lab[sl] == i) & (al[sl] > 40)).sum()
        if area < 150: al[lab == i] = 0; continue
        cy, cx = (sl[0].start+sl[0].stop)/2, (sl[1].start+sl[1].stop)/2
        c = int(cy*n/W)*n + int(cx*n/W); b = boxes.get(c)
        q = [sl[1].start, sl[0].start, sl[1].stop, sl[0].stop]
        boxes[c] = q if not b else [min(b[0], q[0]), min(b[1], q[1]), max(b[2], q[2]), max(b[3], q[3])]
    al[lab == 0] = 0
    # el color se extiende bajo la zona transparente para que el borde no se oscurezca al reducir
    idx = nd.distance_transform_edt(al < 128, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][idx[0], idx[1]]
    Image.fromarray(a).resize((size, size), Image.LANCZOS).save(f'{J}/img/{dst}.png')
    f = size/W; out = []
    for c, b in sorted(boxes.items()): out.append('%s={%s}' % (names[c], ', '.join('%g' % round(v*f, 1) for v in (b[0], b[1], b[2]-b[0], b[3]-b[1]))))
    print(dst, {names[c]: b for c, b in sorted(boxes.items())})
    return '  %s = {%s},\n' % (dst, ', '.join(out))

# hoja que no es cuadrada: cols x rows casillas; se guarda con el ancho dado (2.59: piezas de la soltura)
def hoja2(src, dst, names, cols, rows, width):
    im = Image.open(f'{D}/{src}.png').convert('RGBA')
    a = np.asarray(im).copy(); al = a[..., 3]; H, W = al.shape
    lab, k = nd.label(nd.binary_dilation(al > 40, iterations=3)); boxes = {}
    for i, sl in enumerate(nd.find_objects(lab), 1):
        area = ((lab[sl] == i) & (al[sl] > 40)).sum()
        if area < 150: al[lab == i] = 0; continue
        cy, cx = (sl[0].start+sl[0].stop)/2, (sl[1].start+sl[1].stop)/2
        c = int(cy*rows/H)*cols + int(cx*cols/W); b = boxes.get(c)
        q = [sl[1].start, sl[0].start, sl[1].stop, sl[0].stop]
        boxes[c] = q if not b else [min(b[0], q[0]), min(b[1], q[1]), max(b[2], q[2]), max(b[3], q[3])]
    al[lab == 0] = 0
    idx = nd.distance_transform_edt(al < 128, return_distances=False, return_indices=True)
    a[..., :3] = a[..., :3][idx[0], idx[1]]
    f = width/W
    Image.fromarray(a).resize((width, round(H*f)), Image.LANCZOS).save(f'{J}/img/{dst}.png')
    out = ['%s={%s}' % (names[c], ', '.join('%g' % round(v*f, 1) for v in (b[0], b[1], b[2]-b[0], b[3]-b[1]))) for c, b in sorted(boxes.items())]
    return '  %s = {%s},\n' % (dst, ', '.join(out))

s = '-- Recuadros (x, y, ancho, alto) de las piezas pintadas dentro de img/*.png. Lo escribe piezas.py.\nreturn {\n'
for k in 'hero', 'guard', 'archer', 'sailor', 'halberd', 'monk', 'elite', 'urraca', 'ibarra':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
# capítulo 2: Vela (su novena pieza es la pata de palo), el matón y los hermanos Cordero
for k in 'vela', 'thug', 'blas', 'gil':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ[:8] + ['peg' if k == 'vela' else 'weapon'], 3, 512)
if os.path.exists(f'{D}/arboles.png'): s += hoja('arboles', 'arboles', ['fir1', 'fir2', 'cypress', 'umbrella'], 2, 1024)
s += hoja('objetos', 'objetos', OBJ, 4, 1024)
# reposteros azul y verde: el mismo dibujo con el rojo cambiado de tono, en una franja nueva bajo la hoja
im = Image.open(f'{J}/img/objetos.png'); big = Image.new('RGBA', (1024, 1280)); big.paste(im, (0, 0))
b = [40, 764, 225, 1008]; ban = im.crop(b); q = eval(s[s.rindex('banner={')+8:].split('}')[0].join('[]')); extra = ''
for i, (n, h) in enumerate((('bannerB', 152), ('bannerG', 95))):
    hsv = np.asarray(ban.convert('RGB').convert('HSV')).copy(); red = (hsv[..., 0] < 12) | (hsv[..., 0] > 240)
    hsv[..., 0][red] = h; hsv[..., 1][red] = (hsv[..., 1][red]*(.7 if h > 120 else .55)).astype('u1')
    o = Image.fromarray(hsv, 'HSV').convert('RGB').convert('RGBA'); o.putalpha(ban.getchannel('A'))
    x = 10+i*220; big.paste(o, (x, 1028)); extra += ', %s={%g, %g, %g, %g}' % (n, x+q[0]-b[0], 1028+q[1]-b[1], q[2], q[3])
big.save(f'{J}/img/objetos.png'); k = s.rindex('},\n'); s = s[:k] + extra + s[k:]
# edificios, barcos y mecanismos
s += hoja('huecos', 'huecos', ['win', 'winL', 'shutter', 'shutterL', 'arched', 'archedL', 'grille', 'grilleL', 'balcony', 'balconyL',
          'rose', 'dormer', 'chimney', 'portal', 'gable', 'bay'], 4, 1024)
s += hoja('remates', 'remates', ['spire', 'dome', 'belfry', 'doorC', 'doorO', 'gate', 'blade', 'lion', 'merlon'], 3, 1024)
s += hoja('puerto', 'puerto', ['galleon', 'caravel', 'boat', 'crane', 'wheel', 'nest', 'furled', 'sail', 'castle'], 3, 1536)
# la rueda de la grúa gira: el sector de abajo, tapado por el soporte, se copia del de al lado (hay ocho radios)
q = [float(v) for v in s[s.rindex('wheel={')+7:].split('}')[0].split(',')]
im = Image.open(f'{J}/img/puerto.png'); r = int(min(q[2], q[3])/2); cx, cy = int(q[0]+q[2]/2), int(q[1]+q[3]/2)
w = im.crop((cx-r, cy-r, cx+r, cy+r)); g = np.asarray(w).copy(); t = np.asarray(w.rotate(-90, Image.BICUBIC))
yy, xx = np.mgrid[-r:r, -r:r]; sec = (yy > 0) & (abs(xx) < yy*np.tan(np.pi/8)+2)
g[sec] = t[sec]; im.paste(Image.fromarray(g), (cx-r, cy-r)); im.save(f'{J}/img/puerto.png')
# casco del galeón (una pieza) y franjas horizontales que se repiten en espejo
im = Image.open(f'{D}/casco.png').convert('RGBA').resize((2048, 683), Image.LANCZOS); im.save(f'{J}/img/casco.png')
s += '  casco = {hull={0, 0, 2048, 683}},\n'
a = np.asarray(Image.open(f'{D}/franjas.png').convert('RGBA')).copy()
rows = (a[..., 3] > 128).mean(1) > .25; lab, n = nd.label(rows); y = [(q[0].start, q[0].stop) for q in nd.find_objects(lab)]; assert n == 8, y
Image.fromarray(a).save(f'{J}/img/franjas.png')
s += '  franjas = {%s},\n' % ', '.join('%s={0, %d, 1024, %d}' % (k, y0, y1-y0) for k, (y0, y1) in zip(['eave', 'cornice', 'plank', 'coping', 'balusters', 'tiles', 'slates', 'coffer'], y))
# vida de los tejados y aparejos (2.11), y los iconos del marcador
s += hoja('tejados', 'tejados', ['shirt', 'sheet', 'breeches', 'doublet', 'dove', 'dovePeck', 'doveUp', 'doveDown', 'catSit', 'catRun',
          'bucket', 'pulley', 'scaffold', 'rope', 'coil', 'loft'], 4, 1024)
s += hoja('marcador', 'marcador', ['cross', 'crossOff', 'doubloon', 'glass', 'glassOff', 'letter', 'quill', 'arrow', 'scroll'], 3, 768)
# la cara del cronista (arriba) y la procesión (abajo, muchas figuras sueltas: un solo recuadro)
a = np.asarray(Image.open(f'{D}/cronista.png').convert('RGBA')).copy(); a[a[..., 3] < 40] = 0; cut = 680; out = []
for nm, y0, y1 in (('chronicler', 0, cut), ('procession', cut, a.shape[0])):
    ys, xs = np.nonzero(a[y0:y1, :, 3] > 40); out.append('%s={%d, %d, %d, %d}' % (nm, xs.min(), y0+ys.min(), xs.max()-xs.min()+1, ys.max()-ys.min()+1))
Image.fromarray(a).save(f'{J}/img/cronista.png'); s += '  cronista = {%s},\n' % ', '.join(out)
# página de la introducción (2.14): papel antiguo y grabados de imprenta (cabecera, taco de la capital, emblema, remate y filete)
Image.open(f'{D}/papel.png').convert('RGB').resize((1200, 800), Image.LANCZOS).save(f'{J}/img/papel.jpg', quality=88)
a = np.asarray(Image.open(f'{D}/grabados.png').convert('RGBA')).copy(); a[a[..., 3] < 30] = 0
lab, k = nd.label(nd.binary_dilation(a[..., 3] > 30, iterations=6)); bx = [q for q in nd.find_objects(lab) if (q[0].stop-q[0].start)*(q[1].stop-q[1].start) > 9000]
assert len(bx) == 5, len(bx)
def pick(f): return min(bx, key=f)
cy = lambda q: (q[0].start+q[0].stop)/2
cx = lambda q: (q[1].start+q[1].stop)/2
names = {'head': pick(cy), 'initial': pick(lambda q: abs(cy(q)-510)+cx(q)), 'emblem': pick(lambda q: abs(cy(q)-540)-cx(q)),
         'tail': pick(lambda q: -cy(q)+cx(q)), 'rule': pick(lambda q: -cy(q)-cx(q))}
assert len({id(v) for v in names.values()}) == 5
Image.fromarray(a).save(f'{J}/img/grabados.png')
s += '  grabados = {%s},\n' % ', '.join('%s={%d, %d, %d, %d}' % (n, q[1].start, q[0].start, q[1].stop-q[1].start, q[0].stop-q[0].start) for n, q in names.items())
# capítulo 2 (2.24): piezas de la taberna, de las minas del agua y el fuego
s += hoja('taberna', 'taberna', ['table', 'bench', 'jar', 'jarSeal', 'shards', 'hatch', 'counter', 'shelf', 'twindow', 'sign', 'hams', 'hearth',
          'club', 'stool', 'cask', 'burnbeam'], 4, 1024)
s += hoja('minas', 'minas', ['rubble', 'planks', 'sluice', 'chain', 'grate', 'vault', 'spout', 'handlamp', 'well', 'roots', 'prop', 'puddle',
          'rat', 'bat', 'wlamp', 'ladder'], 4, 1024)
s += hoja('fuego', 'fuego', ['fl1', 'fl2', 'fl3', 'fl4', 'smoke1', 'smoke2', 'brand', 'sparks', 'embers'], 3, 1024)
# capítulo 3 (2.26): Vogel, Inés (abanico, faldón y libro en vez de pluma, capa y arma) y el pintor (paleta y pincel); obrador, archivo y cocinas
for k in 'vogel', 'ines', 'pintor':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
s += hoja('obrador', 'obrador', ['easel', 'dais', 'ptable', 'canvases', 'desk', 'cipher', 'cabinet', 'ladderL', 'chest', 'files', 'globe', 'chair',
          'curtain', 'portraitM', 'portraitF', 'bust'], 4, 1024)
# el globo y el retrato de la dama se tocan y salen como una sola mancha: se parte por la fila más vacía entre los dos
al = np.asarray(Image.open(f'{J}/img/obrador.png'))[..., 3]; k = s.rindex('globe={'); q = [float(v) for v in s[k+7:].split('}')[0].split(',')]
x0, x1 = int(q[0]), int(q[0]+q[2]); cut = 660 + int(np.argmin((al[660:760, x0:x1] > 40).sum(1)))
s = s[:k] + 'globe={%g, %g, %g, %g}, portraitF={%g, %g, %g, %g}' % (q[0], q[1], q[2], cut-q[1], q[0], cut+1, q[2], q[1]+q[3]-cut-1) + s[k:][s[k:].index('}')+1:]
s += hoja('cocinas', 'cocinas', ['fireplace', 'ktable', 'coppers', 'barrels3', 'sacks', 'kwell', 'game', 'kshelf', 'oven', 'crates', 'basket', 'cauldron',
          'kgrate', 'firewood', 'cupboard', 'tub'], 4, 1024)
# capítulo 4 (2.30): Luján y el alumno de la escuela; la calle del Corpus, la forja, el patio y la tarasca (tres piezas sueltas en una lámina 3:1)
for k in 'lujan', 'alumno':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
# los alumnos no son todos iguales (2.32): el gordo rubio de verde y el veterano flaco de ocre, cada uno con su hoja
for k in 'alumno2', 'alumno3':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
s += hoja('toldos', 'toldos', ['awning', 'awningOld', 'ring', 'grapple', 'balcloth', 'garland', 'flowers', 'altar', 'crowd', 'drummers', 'crucifer', 'acolytes',
          'giant', 'canopy', 'thyme', 'barrier'], 4, 1024)
s += hoja('forja', 'forja', ['mace', 'mbeam', 'anvil', 'grind', 'trestle', 'quench', 'forge', 'bellows', 'blades', 'crates3', 'crate1', 'bars',
          'tools', 'coal', 'hlamp', 'spark'], 4, 1024)
s += hoja('patio', 'patio', ['panoply', 'dummy', 'pwell', 'tbench', 'orange', 'swords', 'pennon', 'target', 'lectern', 'jugs', 'gloves', 'wlantern',
          'fountain', 'pstool', 'broom', 'pchest'], 4, 1024)
a = np.asarray(Image.open(f'{D}/tarasca.png').convert('RGBA').resize((1920, 640), Image.LANCZOS)).copy(); a[a[..., 3] < 40] = 0
lab, k = nd.label(nd.binary_dilation(a[..., 3] > 40, iterations=4)); bx = sorted(nd.find_objects(lab), key=lambda q: -(q[0].stop-q[0].start)*(q[1].stop-q[1].start))[:3]
body = bx[0]; necks = sorted(bx[1:], key=lambda q: q[0].start)
idx = nd.distance_transform_edt(a[..., 3] < 128, return_distances=False, return_indices=True); a[..., :3] = a[..., :3][idx[0], idx[1]]
Image.fromarray(a).save(f'{J}/img/tarasca.png')
s += '  tarasca = {%s},\n' % ', '.join('%s={%d, %d, %d, %d}' % (n, q[1].start, q[0].start, q[1].stop-q[1].start, q[0].stop-q[0].start) for n, q in zip(('tbody', 'tneckO', 'tneckC'), [body]+necks))
# capítulo 5 (2.34): bandoleros y la Serrana; piezas del camino; carro, mulas y galera (tres piezas en una lámina 3:1); el encinar y un roble suelto
for k in 'bandolero', 'bandolero2', 'serrana':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
s += hoja('camino', 'camino', ['wheel', 'branch', 'stump', 'trunk', 'bpost', 'ledge', 'deck', 'milestone', 'hay', 'trough', 'vlantern', 'sacks2',
          'hayrack', 'saddle', 'campfire', 'ringbeam'], 4, 1024)
a = np.asarray(Image.open(f'{D}/carros.png').convert('RGBA').resize((1920, 640), Image.LANCZOS)).copy(); a[a[..., 3] < 40] = 0
lab, k = nd.label(nd.binary_dilation(a[..., 3] > 40, iterations=4)); bx = sorted(sorted(nd.find_objects(lab), key=lambda q: -(q[0].stop-q[0].start)*(q[1].stop-q[1].start))[:3], key=lambda q: q[1].start)
idx = nd.distance_transform_edt(a[..., 3] < 128, return_distances=False, return_indices=True); a[..., :3] = a[..., :3][idx[0], idx[1]]
Image.fromarray(a).save(f'{J}/img/carros.png')
s += '  carros = {%s},\n' % ', '.join('%s={%d, %d, %d, %d}' % (n, q[1].start, q[0].start, q[1].stop-q[1].start, q[0].stop-q[0].start) for n, q in zip(('cart', 'mules', 'wagon'), bx))
a = np.asarray(Image.open(f'{D}/fondo_encinar.png').convert('RGBA').resize((1920, 640), Image.LANCZOS)).copy(); a[a[..., 3] < 40] = 0
idx = nd.distance_transform_edt(a[..., 3] < 128, return_distances=False, return_indices=True); a[..., :3] = a[..., :3][idx[0], idx[1]]
Image.fromarray(a).save(f'{J}/img/encinar.png')
s += '  encinar = {encinar={0, 0, 1920, 640}},\n'
r = a[60:640, 480:1090].copy(); w = r.shape[1]; win = np.clip(np.minimum(np.arange(w), w-1-np.arange(w))/70.0, 0, 1)
r[..., 3] = (r[..., 3]*win[None, :]).astype(np.uint8)
Image.fromarray(r).save(f'{J}/img/roble.png')
s += '  roble = {oak={0, 0, %d, %d}},\n' % (r.shape[1], r.shape[0])
# capítulo 6 (2.36): Esperanza, Nuño y el soldado de gris; pistola, puestos del mercado, cajas de Toledo, atalaya y trastos del puerto
for k in 'esperanza', 'nuno', 'gris':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
s += hoja('arenal2', 'arenal2', ['pistol', 'stallA', 'stallB', 'baskets', 'tcrates', 'tcrateOpen', 'cargonet', 'lookout', 'anchor', 'sacks3', 'amphorae', 'handcart',
          'nets', 'ctable', 'strongbox', 'plantern'], 4, 1024)
# capítulo 8 (2.39): el galeón (batería, bodega, cubierta, jarcia y fuego), el mosquetero y el contramaestre
for k in 'mosquetero', 'contra':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
s += hoja('galeon', 'galeon', ['gcannon', 'silver', 'kegs', 'papers', 'hlantern', 'chtable', 'hammock', 'casks', 'coil', 'sladder', 'capstan', 'shipbell',
          'leak', 'balls', 'sternlamp', 'cargo2'], 4, 1024)
s += hoja('galeon2', 'galeon2', ['mastseg', 'shrouds', 'burnsail', 'rail', 'pinrail', 'plankpanel', 'cabindoor', 'brokenlamp', 'burnheap', 'swivel', 'decksteps', 'flagburg',
          'bitts', 'pillar', 'spars', 'grating'], 4, 1024)
# capítulo 7 (2.40): la Cárcel Real de Sevilla; Mondragón, el portero, dos presos y el pregonero
for k in 'mondragon', 'portero', 'preso', 'preso2', 'pregonero':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
s += hoja('carcel', 'carcel', ['moneybox', 'vellon', 'pallet', 'stocks', 'pfountain', 'cauldron', 'jtable', 'cot', 'shackles', 'keyring', 'jbench', 'brazier2',
          'bundle', 'drum', 'ledgerdesk', 'ledgers'], 4, 1024)
# 2.59: asideros pintados de la soltura (rama de encina, viga, verga, barra de hierro, cornisa de piedra, argolla)
s += hoja2('soltura', 'soltura', ['so_branch', 'so_beam', 'so_spar', 'so_iron', 'so_cornice', 'so_ring'], 3, 2, 1024)   # con prefijo: K.box es común a todas las hojas
# capítulos 9 a 12 (2.68): nueve personajes, el alud (una pieza) y cinco hojas de objetos
for k in 'lesage', 'fadrique', 'bernabe', 'valon', 'hachero', 'valon2', 'corchete', 'librea', 'monedero':
    if os.path.exists(f'{D}/{k}.png'): s += hoja(k, 'pj_'+k, PJ, 3, 512)
a = np.asarray(Image.open(f'{D}/alud.png').convert('RGBA')).copy(); idx = nd.distance_transform_edt(a[..., 3] < 128, return_distances=False, return_indices=True)
a[..., :3] = a[..., :3][idx[0], idx[1]]; Image.fromarray(a).resize((1024, 1024), Image.LANCZOS).save(f'{J}/img/alud.png')
s += '  alud = {avalanche={0, 0, 1024, 1024}},\n'
s += hoja2('nevadas', 'nevadas', ['ice', 'snowlog', 'snowbridge', 'icewall', 'fireoff', 'fireon', 'snowtent', 'burgundy', 'cannon9', 'snowball', 'relics', 'snowbush'], 3, 4, 1280)
s += hoja('sanblas', 'sanblas', ['sbdoor', 'sbbar', 'sbbar2', 'sbarch', 'sbgate', 'sbmusket', 'gablebell', 'sbbell', 'pew', 'sbaltar', 'tomb', 'bookstand',
          'reftable', 'barricade', 'sbcolumn', 'sblantern'], 4, 1280)
s += hoja('ingenio', 'ingenio', ['mwheel', 'mstand', 'msluice', 'mill', 'ladle', 'mhammer', 'winch', 'tray', 'strongopen', 'mstrongbox', 'silver3', 'coinbench',
          'ingots', 'furnace', 'mbellows', 'charbeam'], 4, 1280)
s += hoja('navidad', 'navidad', ['stall1', 'stall2', 'stall3', 'stall4', 'folk1', 'folk2', 'folk3', 'folk4', 'vendor', 'wanted', 'xgarland', 'chestnuts',
          'sedan', 'snowwood', 'xlamp', 'xcart'], 4, 1280)
s += hoja('despacho', 'despacho', ['mdesk', 'mcandle', 'mcandle0', 'mchair', 'marqport', 'ladyport', 'tornframe', 'parmor', 'ebony', 'mclock', 'mglobe', 'ledgpile',
          'emperor', 'console', 'mcurtain', 'mbrazier'], 4, 1280)
# epílogo (2.69)
s += hoja('epilogo', 'epilogo', ['bigbell', 'bellyoke', 'belfry2', 'candle1', 'candle2', 'candle3', 'votives', 'churchdoor', 'parapet'], 3, 1280)
open(f'{J}/piezas.lua', 'w').write(s+'}\n')
