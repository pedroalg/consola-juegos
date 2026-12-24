"""Viñetas de la historia (960x540). python3 vinetas.py fondos/ ../../Bigotes/arte [nombre...]"""
import kit3d
from nube import NUBE
from fauna import *
import piezas, cv2, bichos
W, H = 960, 540; FO, OUT = sys.argv[1:3]
def actor(kind, anim, t, h, flip=False, light=None, rimc='#a8c4ff', yaw=0, **o):
    """Render grande de un personaje; h = alto en píxeles del encuadre"""
    kit3d.CMAP.clear(); piezas.MM.clear()
    if kind == 'nube': kit3d.CMAP.update(NUBE)
    bichos._f.clear(); reset(40); rig(o.get('key', 2.2), o.get('fill', .55), 4.2); random.seed(4)
    if light: # luz cálida puntual (la Llama, una farola)
        l = bpy.data.lights.new('p', 'POINT'); l.energy = light[3]; l.color = hexc('#ffa040')[:3]; l.shadow_soft_size = .2; q = bpy.data.objects.new('p', l); q.location = light[:3]; bpy.context.scene.collection.objects.link(q)
    if kind == 'estatua': piezas.o_statue(); box = (-1.3, 1.3, -.1, 4)
    elif kind in ('gato', 'nube'): r = gato(); p = an_gato()[anim]['f'](t); p.update(o.get('pose', {})); pose_gato(r, p); box = BOX['gato']
    else: f, ps, an, box, tl = LIST[kind]; r = f(); p = an()[anim]['f'](t); p.update(o.get('pose', {})); ps(r, p)
    im = shot(*box, ppt=h/(box[3]-box[2]), tilt=radians(o.get('tilt', 5))); return im[:, ::-1] if flip else im
def fondo(n, x, z, w, tint, fog, k0, k1, sky, moon=None):
    im = cv2.imread(f'{FO}/{n}.png').astype(np.float32)/255; d = cv2.imread(f'{FO}/{n}_z.png', 0).astype(np.float32)/255; h = int(w*H/W); im = np.roll(im, -x, 1)[z:z+h, :w]; d = np.roll(d, -x, 1)[z:z+h, :w]
    im = cv2.resize(im, (W, H), interpolation=cv2.INTER_CUBIC); d = cv2.resize(d, (W, H), interpolation=cv2.INTER_LINEAR); a = np.clip((d-.02)/.22, 0, 1)[..., None]; nn = np.clip((d-.25)/.75, 0, 1)[..., None]
    y, xx = np.mgrid[0:H, 0:W].astype(np.float32); y /= H; xx = xx/W*W/H; S = np.stack([np.interp(y, [0, .8], [p, q]) for p, q in zip(col(sky[0]), col(sky[1]))], 2)
    rng = np.random.default_rng(3); st = np.zeros((H, W), np.float32); st[rng.integers(0, H, 220), rng.integers(0, W, 220)] = rng.random(220); S += cv2.GaussianBlur(st, (3, 3), .7)[..., None]*1.6*(1-y[..., None])
    if moon: r = np.hypot(xx-moon[0], y-moon[1]); m = np.clip((moon[2]-r)*260, 0, 1)[..., None]; S = S*(1-m)+col('#ffeec8')*m*(1-.2*np.clip(r/moon[2], 0, 1)[..., None]**2); S += (np.exp(-np.maximum(r-moon[2], 0)*5)*.42)[..., None]*col('#ffeec8')*(1-m)
    f = k1+(k0-k1)*(1-nn); c = im*col(tint)*1.5; c = c*(1-f)+col(fog)*f; return S*(1-a)+c*a
def col(h): return np.array([int(h[i:i+2], 16)/255 for i in (5, 3, 1)], np.float32)
def put(c, im, x, y, k=1., blur=0, a=1.): # x,y = centro inferior
    im = im.astype(np.float32)/255; h, w = im.shape[:2]; x0, y0 = int(x-w/2), int(y-h); L = np.zeros((H, W, 4), np.float32); X0, Y0, X1, Y1 = max(0, x0), max(0, y0), min(W, x0+w), min(H, y0+h)
    if X1 <= X0 or Y1 <= Y0: return
    L[Y0:Y1, X0:X1] = im[Y0-y0:Y1-y0, X0-x0:X1-x0]; L[..., :3] *= L[..., 3:]
    if blur: L = cv2.GaussianBlur(L, (0, 0), blur)
    c[:] = c*(1-L[..., 3:]*a)+L[..., :3]*k*a
def glow_(c, x, y, r, h, k=1.): yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); d = np.hypot(xx-x, yy-y)/r; c += (np.clip(1-d, 0, 1)**2)[..., None]*col(h)*k
def llama(c, x, y, s):
    glow_(c, x, y-s*.4, s*6, '#ff8a30', .55); glow_(c, x, y-s*.3, s*2.4, '#ffb050', .8); L = np.zeros((H, W), np.uint8); I = L.copy()
    pt = lambda k, w: np.array([[x+w*s*.5*sin(t)*(1-.0*t)*(1 if t < pi else 1)*(abs(sin(t/2))**.6), y-s*k*(.5+.5*cos(t))**1.25] for t in np.linspace(0, 2*pi, 60)], np.int32); cv2.fillPoly(L, [pt(1.7, 1.25)], 255, cv2.LINE_AA); cv2.fillPoly(I, [pt(1.05, .7)], 255, cv2.LINE_AA)
    a = cv2.GaussianBlur(L, (0, 0), s*.05).astype(np.float32)[..., None]/255; b = cv2.GaussianBlur(I, (0, 0), s*.06).astype(np.float32)[..., None]/255; c[:] = c*(1-a)+col('#ff9a2c')*1.05*a; c[:] = c*(1-b)+col('#fff2b0')*b
def suelo(c, y, piece, tint, k=1.): # cornisa o tejado en primer término
    im = cv2.imread(f'/tmp/piezas/{piece}.png', -1); im = im[:, 34:-34]; r = 1.6; im = cv2.resize(im, None, fx=r, fy=r, interpolation=cv2.INTER_CUBIC).astype(np.float32); im[..., :3] *= col(tint)*k
    x = -30
    while x < W+im.shape[1]: put(c, np.clip(im, 0, 255), x+im.shape[1]/2, y+im.shape[0]-38); x += im.shape[1]-1
    c[min(H, int(y)+im.shape[0]-50):] *= .12
def fin(c, n):
    y, x = np.mgrid[0:H, 0:W].astype(np.float32); v = 1-.55*(((x/W-.5)**2+(y/H-.5)**2)*2)**1.1; b = cv2.GaussianBlur(np.maximum(c-.6, 0), (0, 0), 14); c = (c+b*.6)*v[..., None]; c = c*(1+c*.1)/(1+c*c*.12); c += np.random.default_rng(1).normal(0, .008, c.shape); cv2.imwrite(f'{OUT}/v_{n}.jpg', np.clip(c*255, 0, 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90]); print('VINETA', n, flush=True)
CIU = dict(tint='#a8bcff', fog='#5068a8', k0=.86, k1=.4, sky=('#0a1230', '#4a5a96'))
OSC = dict(tint='#5a6cb0', fog='#141c3c', k0=.8, k1=.45, sky=('#04060f', '#1a2244'))
V = {}
def v(f): V[f.__name__] = f; return f
@v
def llama_barrio():
    c = fondo('ciudad_lejos', 1000, 150, 1240, **CIU, moon=(1.45, .2, .07)); s = actor('estatua', None, 0, 430, light=(0, -2.2, 3.4, 260), key=1.2, fill=.4); glow_(c, 330, 200, 420, '#ff9a40', .35); put(c, s, 330, 560); llama(c, 330, 128, 62); fin(c, 'llama')
@v
def robo():
    c = fondo('ciudad_lejos', 200, 60, 1300, **OSC, moon=(.35, .24, .1))
    for a, t, h, x, y, fl in (('fly', .1, 330, 640, 350, False), ('fly', .55, 190, 380, 260, False), ('fly', .3, 150, 250, 420, False)): put(c, actor('cuervo', a, t, h, flip=fl, light=(1.4, -1.2, .4, 160) if h > 300 else None, fill=.7), x, y, 1.1)
    llama(c, 748, 270, 40); fin(c, 'robo')
@v
def oscuro():
    c = fondo('ciudad_medio', 300, 330, 1500, **OSC, moon=None); suelo(c, 430, 'c_tiles', '#5a6cb8', .55); put(c, actor('gato', 'idle', .2, 330, key=.7, fill=.5, pose=dict(yaw=110, hyaw=10)), 300, 478, .75); fin(c, 'oscuro')
@v
def parte():
    c = fondo('ciudad_medio', 1300, 420, 900, **OSC); c = cv2.GaussianBlur(c, (0, 0), 5); glow_(c, 690, 250, 520, '#ffa040', .55); put(c, actor('gato', 'swipe', .75, 860, light=(2.2, -1.6, 1.8, 330), key=1.4, pose=dict(mood='a', claws=0)), 420, 800); llama(c, 742, 300, 34); fin(c, 'parte')
@v
def nube_tejado():
    c = fondo('ciudad_lejos', 1500, 100, 1300, **CIU, moon=(1.15, .36, .2)); suelo(c, 440, 'c_tiles', '#8c9cf0', .8); put(c, actor('nube', 'sit', .1, 420, flip=True, pose=dict(mood='', hL=(.2, -.3))), 640, 494, 1.05); put(c, actor('gato', 'idle', .1, 330, pose=dict(head=-.25)), 230, 482, .95); fin(c, 'nube')
@v
def mastin():
    c = fondo('ciudad_medio', 700, 420, 1000, tint='#e8a8c0', fog='#3c2448', k0=.7, k1=.3, sky=('#1c1440', '#b05870')); c = cv2.GaussianBlur(c, (0, 0), 3); glow_(c, 250, 420, 420, '#ff6040', .3); put(c, actor('mastin', 'bark', .125, 760, flip=True, light=(1.8, -1.8, .6, 260)), 520, 640); fin(c, 'mastin')
@v
def ascua():
    c = fondo('ciudad_medio', 100, 360, 1300, tint='#e8a8c0', fog='#6c4078', k0=.7, k1=.25, sky=('#1c1440', '#e08884')); suelo(c, 452, 'c_cornice', '#e0b0c8', .8); glow_(c, 480, 400, 520, '#ff9a40', .4); put(c, actor('gato', 'idle', 0, 400, light=(2, -1.4, 1.2, 230), pose=dict(hL=(.34, .0), hR=(.3, -.06), head=.05)), 330, 556); put(c, actor('nube', 'idle', .5, 390, flip=True, light=(2, -1.4, 1.2, 230)), 640, 552); llama(c, 486, 462, 40); fin(c, 'ascua')
@v
def chacal():
    c = fondo('desierto_lejos', 500, 120, 1300, tint='#d8a0a0', fog='#5c3060', k0=.8, k1=.3, sky=('#0c0824', '#a84858'), moon=(1.25, .35, .15)); y, x = np.mgrid[0:H, 0:W].astype(np.float32); m = np.clip((y-(455+22*np.sin(x/150)))/3, 0, 1)[..., None]; c = c*(1-m)+col('#1c1020')*m; glow_(c, 640, 380, 430, '#ff8030', .45); put(c, actor('chacal', 'alert', .2, 470, light=(2.0, -1.2, .9, 300), key=.8), 420, 500)
    for x_, y_, h in ((200, 210, 110), (770, 150, 90), (860, 250, 120)): put(c, actor('cuervo', 'fly', x_/900, h, key=.6), x_, y_, .7)
    llama(c, 705, 440, 60); fin(c, 'chacal')
if __name__ == '__main__':
    for k in (sys.argv[3:] or V): V[k]()
