"""Junta los renders en atlas para LÖVE y escribe datos.lua. python3 empaquetar.py piezas/ bichos/ fondos/ ../../Bigotes [solo]"""
import sys, os, glob, json, subprocess, re
import numpy as np, cv2
PZ, BI, FO, OUT = sys.argv[1:5]; ART = OUT+'/arte'; os.makedirs(ART, exist_ok=True); U = 16/96
Q = '--no-quant' not in sys.argv
def wr(name, im, cols=256):
    p = f'{ART}/{name}.png'; cv2.imwrite(p, im, [cv2.IMWRITE_PNG_COMPRESSION, 6])
    if Q: subprocess.run(['pngquant', '--force', '--speed', '3', '--quality', '55-98', '--output', p, str(cols), p], check=False)
class Atlas:
    def __init__(s, base, W=2048, H=2048): s.base, s.W, s.H = base, W, H; s.items = []; s.pages = []
    def add(s, im, cb): s.items.append((im, cb))
    def build(s):
        s.items.sort(key=lambda t: -t[0].shape[0]); names = []; page = None; x = y = h = 0
        def new(): s.pages.append(np.zeros((s.H, s.W, 4), np.uint8)); return s.pages[-1]
        for im, cb in s.items:
            ih, iw = im.shape[:2]
            if page is None or x+iw+2 > s.W: 
                if page is not None: y += h+2
                x = 0; h = ih
                if page is None or y+ih+2 > s.H: page = new(); x = y = 0
            page[y+1:y+1+ih, x+1:x+1+iw] = im; cb(f'{s.base}{len(s.pages)}', x+1, y+1); x += iw+2; h = max(h, ih)
            s.maxy = getattr(s, 'maxy', {}); s.maxy[len(s.pages)] = max(s.maxy.get(len(s.pages), 0), y+ih+2)
        for i, p in enumerate(s.pages): wr(f'{s.base}{i+1}', p[:s.maxy[i+1]])
def trim(im, th=6):
    ys, xs = np.where(im[..., 3] > th)
    if len(ys) == 0: return im[:1, :1], 0, 0
    a, b, c, d = xs.min(), xs.max()+1, ys.min(), ys.max()+1; return im[c:d, a:b], a, c
D = dict(p={}, w={}, anim={}, bg={})
src = open(os.path.dirname(os.path.abspath(__file__))+'/piezas.py').read(); geo = {}
import importlib.util
def load_geo():
    sys.argv = ['x']; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import piezas; return {k: v[1:5]+(v[6],) for k, v in piezas.P.items()}
geo = load_geo(); at = Atlas('pz')
for name, (x0, x1, z0, z1, o) in geo.items():
    f = f'{PZ}/{name}.png'
    if not os.path.exists(f): continue
    im = cv2.imread(f, -1)
    if name[:2] == 'w_': wr(name, cv2.resize(im, (512, 512), interpolation=cv2.INTER_AREA)[..., :3]); D['w'][name] = dict(u=96, v=96); continue
    if name[:2] == 'g_': wr(name, cv2.resize(im, (1024, 256), interpolation=cv2.INTER_AREA)); D['w'][name] = dict(u=128, v=round((z1-z0)*16, 2)); continue
    full = o.get('cap') or o.get('period') or o.get('tilt') == 0 or name in ('o_colshaft', 'o_pipev')
    t, a, c = (im, 0, 0) if full else trim(im)
    def cb(n, name=name, t=t, a=a, c=c): return lambda A, x, y: D['p'].__setitem__(n, dict(a=A, x=x, y=y, w=t.shape[1], h=t.shape[0], ox=round(x0_*16+a*U, 3), oy=round(-z1_*16+c*U, 3)))
    x0_, z1_ = x0, z1
    at.add(t, (lambda n, t, ox, oy: lambda A, x, y: D['p'].__setitem__(n, dict(a=A, x=x, y=y, w=t.shape[1], h=t.shape[0], ox=ox, oy=oy)))(name, t, round(x0*16+a*U, 3), round(-z1*16+c*U, 3)))
    e = f'{PZ}/{name}_e.png'
    if os.path.exists(e):
        q = cv2.imread(e, -1).astype(np.float32); q[..., :3] *= q[..., 3:]/255; q[..., 3] = q[..., :3].max(2); t, a, c = trim(q.astype(np.uint8), 10); t = t.copy(); t[..., 3] = 255
        at.add(t, (lambda n, t, ox, oy: lambda A, x, y: D['p'].__setitem__(n, dict(a=A, x=x, y=y, w=t.shape[1], h=t.shape[0], ox=ox, oy=oy)))(name+'_e', t, round(x0*16+a*U, 3), round(-z1*16+c*U, 3)))
# siluetas desenfocadas de primer plano
for n, s, b in (('e_ivy', 1., 9), ('o_rail', 1., 8), ('o_tree', .7, 8), ('o_barrel', 1.2, 9), ('o_palm', .8, 8), ('o_rubble', 1., 9), ('o_cactus', .9, 9), ('o_crates', 1., 9), ('c_pipe', 1., 9), ('o_colshaft', 1.2, 9), ('e_balcony', 1., 8), ('o_amphora', 1.4, 9), ('s_pole', 1.3, 7)):
    f = f'{PZ}/{n}.png'
    if os.path.exists(f):
        im = cv2.resize(cv2.imread(f, -1), None, fx=s*.5, fy=s*.5, interpolation=cv2.INTER_AREA); im = np.pad(im, ((14, 14), (14, 14), (0, 0))); lum = im[..., :3].mean(2); k = b*2+1; al = cv2.GaussianBlur(im[..., 3], (k, k), 0); o = np.zeros(im.shape, np.uint8); lb = cv2.GaussianBlur((lum*(im[..., 3]/255.)).astype(np.float32), (k, k), 0)/np.maximum(al/255., .05); o[..., :3] = np.clip(18+lb[..., None]*.16, 0, 60); o[..., 3] = al
        at.add(o, (lambda n, t: lambda A, x, y: D['p'].__setitem__('fg_'+n, dict(a=A, x=x, y=y, w=t.shape[1], h=t.shape[0], ox=0, oy=0)))(n, o))
at.build()
SC = {}
crs = {}
for f in sorted(glob.glob(BI+'/*.npz')):
    c, a = os.path.basename(f)[:-4].split('_'); crs.setdefault(c, []).append((a, f))
small = Atlas('fx')
for c, l in crs.items():
    A = small if c in ('rata', 'cangrejo', 'escarabajo', 'pez', 'pezoro', 'corazon', 'cuervo', 'gaviota', 'murcielago', 'vecina') else Atlas(c); D['anim'][c] = {}
    for a, f in l:
        z = np.load(f); fr = z['f']; x0, x1, z0, z1 = z['box']; n = len(fr); u = 16/float(z['ppt']); D.setdefault('unit', {})[c] = round(u, 6); m = dict(fps=int(z['fps']), loop=bool(z['loop']), f=[None]*n); D['anim'][c][a] = m; nk = z['neck']
        for i in range(n):
            t, ax, cy = trim(fr[i]); ex = [round(float(nk[i][0])*16, 2), round(-float(nk[i][2]+nk[i][1]*.087)*16, 2)] if c in ('gato', 'nube') else []
            A.add(t, (lambda m, i, t, ox, oy, ex: lambda P, x, y: m['f'].__setitem__(i, [P, x, y, t.shape[1], t.shape[0], ox, oy]+ex))(m, i, t, round(x0*16+ax*u, 2), round(-z1*16+cy*u, 2), ex))
    if A is not small: A.build()
small.build()
for f in sorted(glob.glob(FO+'/*_z.png')):
    n = os.path.basename(f)[:-6]; im = cv2.imread(f'{FO}/{n}.png'); z = cv2.imread(f, 0); cv2.imwrite(f'{ART}/{n}.jpg', im, [cv2.IMWRITE_JPEG_QUALITY, 88]); cv2.imwrite(f'{ART}/{n}_z.png', z, [cv2.IMWRITE_PNG_COMPRESSION, 9]); D['bg'][n] = dict(w=im.shape[1], h=im.shape[0])
def lua(v):
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, dict): return '{'+','.join((k if re.match(r'^[A-Za-z_]\w*$', k) and k not in ('end', 'and', 'or', 'not') else f'["{k}"]')+'='+lua(x) for k, x in v.items())+'}'
    if isinstance(v, (list, tuple)): return '{'+','.join(lua(x) for x in v)+'}'
    if isinstance(v, str): return f'"{v}"'
    if isinstance(v, (float, np.floating)): return f'{float(v):g}'
    return str(int(v))
open(OUT+'/datos.lua', 'w').write('-- Generado por empaquetar.py: posiciones de cada pieza en los atlas.\nreturn '+lua(D)+'\n')
print(sum(os.path.getsize(p) for p in glob.glob(ART+'/*'))/1e6, 'MB', {c: len(l) for c, l in crs.items()})
