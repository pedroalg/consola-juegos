"""Genera los sprites de los futbolistas de Golazo vistos desde arriba (cenital).
Cada jugador se modela en 3D con esferas, se ilumina y se guarda por capas de material
(piel, pelo, camiseta, pantalón, medias, botas...). En el juego cada capa se tiñe con los
colores del equipo y la figura se gira hacia donde corre.
   python3 sprites.py ../Golazo/sprites"""
import sys, os, math
import numpy as np
from PIL import Image

CELL = 96             # píxeles del sprite final
SS = 4                # supermuestreo
PXM = 36.0            # píxeles por metro (en el sprite final)
N = CELL*SS
LIGHT = np.array([-.35, .45, 1.0]); LIGHT /= np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0, 0, 1.0]); HALF /= np.linalg.norm(HALF)
MATS = ['skin', 'hair', 'hands', 'shirt', 'shirt2', 'shorts', 'socks', 'boots']
PATTERNS = ['solid', 'stripes', 'band', 'sash']

def v(*a): return np.array(a, dtype=float)
def rotx(p, a):  # giro alrededor del eje x (adelante/atrás)
    c, s = math.cos(a), math.sin(a); return v(p[0], p[1]*c - p[2]*s, p[1]*s + p[2]*c)
def roty(p, a):
    c, s = math.cos(a), math.sin(a); return v(p[0]*c + p[2]*s, p[1], -p[0]*s + p[2]*c)

# ---------------------------------------------------------------- poses
def pose(kind, ph=0.0):
    """Devuelve articulaciones en metros. y = hacia delante, x = derecha, z = arriba."""
    J = {}
    run = kind in ('run', 'kick')
    s = math.sin(ph) if kind == 'run' else 0
    c = math.cos(ph) if kind == 'run' else 0
    lean = .22 if kind == 'run' else (.1 if kind == 'kick' else 0)
    bob = abs(c)*.03 if kind == 'run' else 0
    pel = v(0, 0, .95 + bob)
    J['pelvis'] = pel
    up = rotx(v(0, 0, 1), lean)
    J['chest'] = pel + up*.42
    J['neck'] = pel + up*.58
    J['head'] = pel + up*.74
    lat = v(1, 0, 0)
    for side, sg in (('L', -1), ('R', 1)):
        hip = pel + lat*.1*sg
        sw = s*sg              # balanceo de la pierna
        if kind == 'kick':
            sw = -.5 if sg > 0 else .9    # pierna derecha atrás, izquierda apoyo... (patada con la derecha hacia delante)
            sw = 1.1 if sg > 0 else -.25
        a_th = sw*.55
        knee = hip + rotx(v(0, 0, -.45), a_th)
        bend = (.2 + max(0, -sw)*.7 + max(0, sw)*.15) if kind == 'run' else (.1 if kind != 'kick' else (.05 if sg > 0 else .5))
        ankle = knee + rotx(v(0, 0, -.44), a_th - bend)
        toe = ankle + rotx(v(0, .16, -.02), 0)
        J['hip'+side], J['knee'+side], J['ankle'+side], J['toe'+side] = hip, knee, ankle, toe
        sh = J['chest'] + lat*.21*sg + up*.03
        a_arm = -s*sg*.8 if kind == 'run' else (.6*sg if kind == 'kick' else 0)
        elbow = sh + rotx(v(.04*sg, 0, -.27), a_arm)
        hand = elbow + rotx(v(.02*sg, .05, -.24), a_arm + (.9 if run else .25))
        if kind == 'kick': hand = elbow + v(.18*sg, 0, -.12)
        J['sh'+side], J['elbow'+side], J['hand'+side] = sh, elbow, hand
    return J

def lying(J, ang, lift=0.0, armsUp=False):
    """Tumba la figura hacia delante (ang = pi/2) alrededor de los pies y la sube 'lift' metros."""
    out = {}
    pel = J['pelvis']
    for k, p in J.items():
        q = rotx(p - pel, -ang)
        q = q + v(0, 0, .16 + lift)
        out[k] = q
    if armsUp:
        for side, sg in (('L', -1), ('R', 1)):
            sh = out['sh'+side]
            fwd = out['head'] - out['pelvis']; fwd /= np.linalg.norm(fwd)
            out['elbow'+side] = sh + fwd*.27 + v(.08*sg, 0, 0)
            out['hand'+side] = sh + fwd*.52 + v(.1*sg, 0, 0)
    return out

# ---------------------------------------------------------------- modelo: cápsulas y elipsoides
def build(J):
    P = []   # ('cap', a, b, r, mat, kind) / ('ell', c, R(3x3 ejes*radios), mat, kind)
    up = J['chest'] - J['pelvis']; up /= np.linalg.norm(up)
    lat = J['hipR'] - J['hipL']; lat /= np.linalg.norm(lat)
    fwd = np.cross(up, lat); fwd /= np.linalg.norm(fwd)
    lat = np.cross(fwd, up)
    def cap(a, b, r, mat, kind=0): P.append(('cap', a, b, r, mat, kind))
    def ell(c, rx, ry, rz, mat, kind=0):
        R = np.stack([lat*rx, fwd*ry, up*rz], axis=1)
        P.append(('ell', c, R, mat, kind))
    for sd in 'LR':
        h, k, a, t = J['hip'+sd], J['knee'+sd], J['ankle'+sd], J['toe'+sd]
        cap(h, h*.45 + k*.55, .1, 'shorts')
        cap(h, k, .085, 'skin')
        cap(k, k*.8 + a*.2, .075, 'skin')
        cap(k*.8 + a*.2, a, .072, 'socks')
        cap(a + (a - t)*.15, t, .06, 'boots')
    pel = J['pelvis']
    ell(pel + up*.03, .2, .13, .13, 'shorts')
    ell(pel + up*.27, .2, .135, .2, 'shirt', 1)
    ell(J['chest'] - up*.02, .24, .14, .12, 'shirt', 1)
    cap(J['chest'], J['neck'], .065, 'skin')
    for sd in 'LR':
        sh, e, hd = J['sh'+sd], J['elbow'+sd], J['hand'+sd]
        cap(sh, sh*.4 + e*.6, .068, 'shirt', 3)
        cap(sh*.4 + e*.6, e, .056, 'skin')
        cap(e, hd, .05, 'skin')
        P.append(('ell', hd, np.eye(3)*.058, 'hands', 0))
    h = J['head']
    P.append(('ell', h, np.stack([lat*.15, fwd*.16, up*.165], axis=1), 'skin', 2))
    cap(h + fwd*.1 - up*.01, h + fwd*.13 - up*.03, .025, 'skin')
    for sg in (-1, 1): cap(h + lat*.125*sg, h + lat*.13*sg - up*.02, .028, 'skin')
    return P, dict(pelvis=pel, up=up, lat=lat, head=h, fwd=fwd)

ELEV = math.radians(62)
DIR = np.array([0, math.cos(ELEV), -math.sin(ELEV)])      # rayos: hacia delante (norte) y hacia abajo
SUP = np.array([0, math.sin(ELEV), math.cos(ELEV)])       # "arriba" de la pantalla
GROUND_OFF = .22   # metros por debajo del centro de la celda donde caen los pies

def render(P, F):
    xs = (np.arange(N) + .5)/SS - CELL/2
    U, V = np.meshgrid(xs/PXM, -xs/PXM)
    V = V - GROUND_OFF*0   # el origen (pies) en el centro desplazado
    O = U[..., None]*np.array([1, 0, 0]) + (V + GROUND_OFF)[..., None]*SUP - DIR*20
    tbuf = np.full((N, N), 1e9)
    nrm = np.zeros((N, N, 3)); pid = np.full((N, N), -1, dtype=int)
    D = DIR
    for i, pr in enumerate(P):
        if pr[0] == 'cap':
            _, a, b, r = pr[:4]
            ba = b - a; oa = O - a
            baba = ba @ ba; bard = ba @ D; baoa = oa @ ba; rdoa = oa @ D; oaoa = (oa*oa).sum(-1)
            A = baba - bard*bard
            B = baba*rdoa - baoa*bard
            C = baba*oaoa - baoa*baoa - r*r*baba
            hdis = B*B - A*C
            t = np.full((N, N), 1e9)
            ok = hdis >= 0
            with np.errstate(invalid='ignore', divide='ignore'):
                tt = (-B - np.sqrt(np.maximum(hdis, 0)))/A
                y = baoa + tt*bard
                body = ok & (y > 0) & (y < baba)
                t = np.where(body, tt, t)
                for cc in (a, b):
                    oc = O - cc
                    bb = oc @ D
                    cc2 = (oc*oc).sum(-1) - r*r
                    h2 = bb*bb - cc2
                    t2 = -bb - np.sqrt(np.maximum(h2, 0))
                    t = np.where((h2 >= 0) & ~body & (t2 < t), t2, t)
            p = O + t[..., None]*D
            q = p - a
            hh = np.clip((q @ ba)/baba, 0, 1)
            n = (q - hh[..., None]*ba)/r
        else:
            _, c, R = pr[:3]
            Ri = np.linalg.inv(R)
            oc = (O - c) @ Ri.T
            dd = Ri @ D
            aa = dd @ dd; bb = oc @ dd; cc2 = (oc*oc).sum(-1) - 1
            h2 = bb*bb - aa*cc2
            t = np.where(h2 >= 0, (-bb - np.sqrt(np.maximum(h2, 0)))/aa, 1e9)
            p = O + t[..., None]*D
            n = ((p - c) @ Ri.T) @ Ri
        better = t < tbuf
        tbuf = np.where(better, t, tbuf)
        nl = np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
        nrm = np.where(better[..., None], n/nl, nrm)
        pid = np.where(better, i, pid)
    hit = pid >= 0
    pos = O + np.where(hit, tbuf, 0)[..., None]*D
    lam = np.clip(nrm @ LIGHT, 0, 1)
    wrap = np.clip((nrm @ LIGHT + .35)/1.35, 0, 1)
    rim = np.clip(1 - np.abs(nrm @ (-D)), 0, 1)**3*.25
    ao = .7 + .3*np.clip(pos[..., 2]/1.7, 0, 1)
    shade = np.clip((.42 + .78*wrap)*ao + rim, 0, 1)
    spec = np.clip(nrm @ HALF, 0, 1)**26*.5
    return (hit, pos, pid, shade, spec)

def materials(P, F, geo, pattern):
    hit, pos, pid, shade, spec = geo
    mats = np.array([pr[-2] for pr in P] + ['none'])
    kinds = np.array([pr[-1] for pr in P] + [0])
    m = mats[pid]; k = kinds[pid]
    h, up, lat, fwd = F['head'], F['up'], F['lat'], F['fwd']
    rel = pos - h
    a_up = rel @ up; a_fw = rel @ fwd
    hairm = (k == 2) & ((a_up > .03) | (a_fw < -.02)) & ~((a_fw > .08) & (a_up < .08))
    m = np.where(hairm, 'hair', m)
    rel = pos - F['pelvis']
    u = rel @ lat; w = rel @ up; fz = rel @ fwd
    tor = (k == 1)
    if pattern == 'stripes': sec = tor & (np.floor((u + .5)/.09).astype(int) % 2 == 1)
    elif pattern == 'band': sec = tor & (np.abs(w - .3) < .07)
    elif pattern == 'sash': sec = tor & (np.abs(u*np.sign(fz + 1e-6) + (w - .3)*.9) < .075)
    else: sec = tor & (w > .46) & (np.abs(u) < .1)
    m = np.where(sec, 'shirt2', m)
    return hit, m, shade, spec

def heading(J, ang):
    c, s = math.cos(ang), math.sin(ang)
    return {k: v(p[0]*c - p[1]*s, p[0]*s + p[1]*c, p[2]) for k, p in J.items()}

def down(a):
    return a.reshape(CELL, SS, CELL, SS).mean(axis=(1, 3))

def layers(hit, m, shade, spec):
    from PIL import ImageFilter
    out = {}
    for mat in MATS:
        cov = (m == mat) & hit
        c = down(cov.astype(float))
        sh = down(np.where(cov, shade, 0))
        sh = np.where(c > 0, sh/np.maximum(c, 1e-6), 0)
        out[mat] = (sh, c)
    tot = down(hit.astype(float))
    sp = down(np.where(hit, spec, 0))
    out['spec'] = (np.ones_like(tot), np.clip(sp, 0, 1))
    sil = Image.fromarray((tot*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.5))
    out['outline'] = (np.zeros_like(tot), np.asarray(sil)/255.0)
    return out

FRAMES = [('idle', 0)] + [('run', i/8*2*math.pi) for i in range(8)] + [('kick', 0), ('slide', 0), ('down', 0), ('dive', 0)]
NDIR = 8

def frameJoints(kind, ph):
    if kind == 'slide':
        J = pose('run', .9)
        J = lying(J, -1.15, -.05)       # tumbado hacia atrás, pies por delante
        return J
    if kind == 'down': return lying(pose('idle'), 1.5, -.1)
    if kind == 'dive':
        J0 = pose('idle')
        pel = J0['pelvis']
        J = {}
        for k, p in J0.items():
            q = roty(p - pel, 1.45) + v(0, 0, .45)
            J[k] = q
        for side, sg in (('L', -1), ('R', 1)):
            sh = J['sh'+side]
            d = J['head'] - J['pelvis']; d /= np.linalg.norm(d)
            J['elbow'+side] = sh + d*.27 + v(0, .09*sg, 0)
            J['hand'+side] = sh + d*.52 + v(0, .12*sg, 0)
        return J
    if kind == 'header':
        J = pose('idle')
        J = {k: p + v(0, 0, .25) for k, p in J.items()}
        return J
    return pose(kind, ph)

def main():
    OUT = sys.argv[1] if len(sys.argv) > 1 else 'sprites'
    os.makedirs(OUT, exist_ok=True)
    nF = len(FRAMES)
    sheets = {}
    for di in range(NDIR):
     for fi, (kind, ph) in enumerate(FRAMES):
        J = heading(frameJoints(kind, ph), -di*2*math.pi/NDIR)
        S, F = build(J)
        geo = render(S, F)
        for pat in PATTERNS:
            hit, m, shade, spec = materials(S, F, geo, pat)
            L = layers(hit, m, shade, spec)
            for name, (sh, a) in L.items():
                key = name if name != 'shirt2' else name + '_' + pat
                if name == 'shirt':
                    # la camiseta completa (con la segunda zona) es igual para todos los patrones
                    sh2, a2 = L['shirt2']
                    tot = a + a2
                    sh = np.where(tot > 0, (sh*a + sh2*a2)/np.maximum(tot, 1e-6), 0); a = tot
                if name != 'shirt2' and pat != 'solid': continue
                if key not in sheets: sheets[key] = np.zeros((CELL*NDIR, CELL*nF, 4), dtype=np.uint8)
                g = (np.clip(sh, 0, 1)*255).astype(np.uint8)
                cell = sheets[key][di*CELL:(di + 1)*CELL, fi*CELL:(fi + 1)*CELL]
                cell[..., 0] = g; cell[..., 1] = g; cell[..., 2] = g
                cell[..., 3] = (np.clip(a, 0, 1)*255).astype(np.uint8)
     print('dir', di)
    for key, arr in sheets.items():
        Image.fromarray(arr, 'RGBA').save(os.path.join(OUT, key + '.png'))
    # balón
    n = 64*SS
    xs = (np.arange(n) + .5)/n*2 - 1
    X, Y = np.meshgrid(xs, -xs)
    d2 = 1 - X*X - Y*Y
    hit = d2 > 0
    Z = np.sqrt(np.maximum(d2, 0))
    lam = np.clip(X*LIGHT[0] + Y*LIGHT[1] + Z*LIGHT[2], 0, 1)
    sp = np.clip(X*HALF[0] + Y*HALF[1] + Z*HALF[2], 0, 1)**30
    # paneles: puntos del icosaedro
    phi = (1 + 5**.5)/2
    ico = [v(0, a, b*phi) for a in (-1, 1) for b in (-1, 1)] + [v(a, b*phi, 0) for a in (-1, 1) for b in (-1, 1)] + [v(a*phi, 0, b) for a in (-1, 1) for b in (-1, 1)]
    dark = np.zeros_like(X, dtype=bool)
    for c in ico:
        c = c/np.linalg.norm(c)
        dark |= (X*c[0] + Y*c[1] + Z*c[2]) > .93
    col = np.where(dark, .16, .97)*(.45 + .6*lam) + sp*.7
    rgb = np.clip(col, 0, 1)
    a = down2(hit.astype(float), n)
    c = down2(np.where(hit, rgb, 0), n)
    c = np.where(a > 0, c/np.maximum(a, 1e-6), 0)
    img = np.zeros((64, 64, 4), dtype=np.uint8)
    for i in range(3): img[..., i] = (c*255).astype(np.uint8)
    img[..., 3] = (a*255).astype(np.uint8)
    Image.fromarray(img, 'RGBA').save(os.path.join(OUT, 'ball.png'))

def down2(a, n):
    return a.reshape(64, n//64, 64, n//64).mean(axis=(1, 3))

if __name__ == '__main__':
    main()
