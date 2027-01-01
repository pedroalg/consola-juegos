# Recorta las hojas de ElevenLabs en piezas sueltas y monta la carátula.
# Uso: python3 imagenes.py <carpeta de originales>   (pillow y numpy)
import sys, os
import numpy as np
from PIL import Image, ImageFilter
O = sys.argv[1]; S = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Invasores')
def corta(im, caja, aire=.10):
    p = im.crop(caja); a = np.array(p)[..., 3]; a = np.where(a > 24, a, 0)
    ys, xs = np.nonzero(a); p = p.crop((xs.min(), ys.min(), xs.max()+1, ys.max()+1))
    m = int(max(p.size)*aire)                       # margen para que el movimiento no se corte en el borde
    q = Image.new('RGBA', (p.width+2*m, p.height+2*m)); q.paste(p, (m, m)); return sangra(q)
def sangra(q):                                      # da color a lo transparente para que no salgan bordes oscuros
    a = np.array(q).astype(np.float32); al = a[..., 3:]/255; k = a.copy(); k[..., :3] *= al; k[..., 3] = al[..., 0]*255
    b = np.array(Image.fromarray(k.astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))).astype(np.float32)
    c = b[..., :3]/np.maximum(b[..., 3:]/255, .02); a[..., :3] = np.where(al > .05, a[..., :3], np.clip(c, 0, 255))
    return Image.fromarray(a.astype(np.uint8))
def zona(im, x0, y0):                               # deja solo la pieza más cercana a ese punto
    a = np.array(im); vis = a[..., 3] > 24; ys, xs = np.nonzero(vis); d = np.argmin((ys-y0)**2+(xs-x0)**2)
    m = np.zeros(vis.shape, bool); m[ys[d], xs[d]] = True
    while True:
        g = m.copy(); g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]; g &= vis
        if (g == m).all(): break
        m = g
    a[..., 3] = np.where(m, a[..., 3], 0); return Image.fromarray(a)
def abre(n): return Image.open(f'{O}/{n}.png').convert('RGBA')

# hojas de los mundos 2 a 5: tres piezas arriba y tres abajo; el nombre de cada pieza es su letra en niveles.lua
for mundo, letras in (('cementerio', 'mrcxf'), ('luna', 'mrcek'), ('colmena', 'mrsqn'), ('estrella', 'mrlxn')):
    D = f'{S}/img/{mundo}'; os.makedirs(D, exist_ok=True); c = abre(mundo+'-criaturas')
    for i, n in enumerate(list(letras)+['escudo']):
        p = corta(zona(c, 170+341*(i%3), (280 if i < 3 else 740)), (0, 0, 1024, 1024), .02 if n == 'escudo' else .10); p.save(f'{D}/{n}.png'); print(mundo, n, p.size)
    j = abre(mundo+'-jefe')
    for n, x, y in (('jefe', 512, 300), ('pinza', 110, 830)): p = corta(zona(j, x, y), (0, 0, 1024, 1024), .06); p.save(f'{D}/{n}.png'); print(mundo, n, p.size)
    abre(mundo+'-fondo').convert('RGB').save(f'{D}/fondo.jpg', quality=90)
abre('final').convert('RGB').save(f'{S}/img/final.jpg', quality=90)

mundo = 'arrecife'
D = f'{S}/img/{mundo}'
c = abre('criaturas')
centros = {'medusa': (160, 230), 'raya': (515, 260), 'cangrejo': (858, 200), 'erizo': (165, 700), 'nautilus': (505, 620), 'pez': (850, 700)}
for n, (x, y) in centros.items(): p = corta(zona(c, x, y), (0, 0, 1024, 1024)); p.save(f'{D}/{n}.png'); print(n, p.size)
j = abre('jefe')
for n, x, y in (('jefe', 500, 300), ('pinza', 60, 720)): p = corta(zona(j, x, y), (0, 0, 1024, 1024), .06); p.save(f'{D}/{n}.png'); print(n, p.size)
abre('fondo').convert('RGB').save(f'{D}/fondo.jpg', quality=92)
v = abre('nave')
for n, i, h in (('nave', 0, 0), ('misil', 1, 0), ('coral', 2, 0), ('m_doble', 0, 1), ('m_laser', 1, 1), ('m_misil', 2, 1), ('m_escudo', 0, 2), ('m_bomba', 1, 2), ('m_vida', 2, 2)):
    p = corta(zona(v, (i+.5)*v.width/3, (h+(.3 if h == 0 else .5))*v.height/3), (0, 0, 1024, 1024), .02 if n == 'coral' else .04); p.save(f'{S}/img/{n}.png'); print(n, p.size)

# carátula
f = abre('fondo').resize((910, 512)).crop((200, 0, 712, 512)); f = Image.blend(f, Image.new('RGBA', f.size, (20, 8, 60, 255)), .15)
def pon(p, w, x, y, g=0, brillo=None):
    p = Image.open(p).convert('RGBA'); p = p.resize((w, p.height*w//p.width), Image.LANCZOS).rotate(g, expand=True, resample=Image.BICUBIC)
    if brillo:
        z = Image.new('RGBA', f.size); s = Image.new('RGBA', p.size, brillo); s.putalpha(p.getchannel('A').point(lambda v: v*7//10)); z.paste(s, (x-p.width//2, y-p.height//2), s)
        f.alpha_composite(z.filter(ImageFilter.GaussianBlur(16)))
    z = Image.new('RGBA', f.size); z.paste(p, (x-p.width//2, y-p.height//2)); f.alpha_composite(z)
pon(f'{D}/jefe.png', 540, 256, 140, 0, (255, 70, 170, 255))
pon(f'{D}/medusa.png', 104, 62, 292, 12, (255, 90, 200, 255)); pon(f'{D}/raya.png', 130, 448, 290, -14, (60, 190, 255, 255))
l = Image.new('RGBA', f.size); l.paste((120, 255, 255, 255), (251, 215, 261, 300)); f.alpha_composite(l.filter(ImageFilter.GaussianBlur(9))); f.alpha_composite(l.filter(ImageFilter.GaussianBlur(3)))
pon(f'{S}/img/nave.png', 140, 256, 350, 0, (90, 240, 255, 255))
f.convert('RGB').save(f'{S}/cover.png')
