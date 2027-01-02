"""Cuerpo del futbolista como superficie continua (3.25, prueba): campos de distancia fundidos y malla por cubos en marcha.
Usa las articulaciones de sprites.py (las mismas poses). Devuelve una malla por material: piel, manos, camiseta, pantalón,
medias, botas y pelo. La ropa es el propio cuerpo engordado unos milímetros y recortado por zonas, así tiene borde y grosor."""
import numpy as np
from skimage import measure

def _n(a): return a/np.linalg.norm(a)

def smin(a, b, k):
    h = np.clip(.5 + .5*(b - a)/k, 0, 1)
    return b*(1 - h) + a*h - k*h*(1 - h)

class Field:
    def __init__(self, P): self.P = P; self.d = np.full(P.shape[:-1], 1e3)
    def add(self, d, k=.03): self.d = smin(self.d, d, k) if k > 0 else np.minimum(self.d, d)

def cone(P, a, b, ra, rb):
    ab = b - a; L2 = ab @ ab
    t = np.clip(((P - a) @ ab)/L2, 0, 1)
    return np.linalg.norm(P - a - t[..., None]*ab, axis=-1) - (ra + (rb - ra)*t)

def ell(P, c, ax, ay, az):
    # elipsoide con ejes (vectores con su radio); distancia aproximada, buena cerca de la superficie
    M = np.stack([ax/(ax @ ax), ay/(ay @ ay), az/(az @ az)], axis=0)
    q = (P - c) @ M.T
    k0 = np.linalg.norm(q, axis=-1)
    rmin = min(np.linalg.norm(ax), np.linalg.norm(ay), np.linalg.norm(az))
    return (k0 - 1)*rmin

def ortho(d, hint):
    # dos vectores perpendiculares a d (y entre sí); el primero, lo más parecido posible a hint
    d = _n(d); a = hint - d*(hint @ d)
    if np.linalg.norm(a) < 1e-3: a = np.cross(d, [1.0, 0, 0]); 
    if np.linalg.norm(a) < 1e-3: a = np.cross(d, [0, 1.0, 0])
    a = _n(a)
    return d, a, np.cross(d, a)

def frame(J):
    up = _n(J['chest'] - J['pelvis']); lat = _n(J['hipR'] - J['hipL'])
    fwd = _n(np.cross(up, lat)); lat = np.cross(fwd, up)
    slat = _n(J['shR'] - J['shL'])
    hf = _n(np.cross(up, slat*.5 + lat*.5)); hl = np.cross(hf, up)
    return dict(up=up, lat=lat, fwd=fwd, slat=slat, hf=hf, hl=hl, sfw=np.cross(up, slat))

HEAD = 1.3     # tamaño de la cabeza: 1 realista, 1.15 intermedio, 1.3 cabezón (el que eligió Pedro)
BULK = .013    # engorde de todo el cuerpo, en metros, para que el jugador no se vea más pequeño que el de antes

def body(P, J, F):
    """Devuelve las distancias: cuerpo desnudo sin cabeza ni manos ni pies, cabeza, manos."""
    up, lat, fwd, slat, hf, hl, sfw = (F[k] for k in ('up', 'lat', 'fwd', 'slat', 'hf', 'hl', 'sfw'))
    B = Field(P)
    pel, ch = J['pelvis'], J['chest']
    # tronco: cadera, cintura más estrecha, costillas y hombros anchos, pecho y omóplatos
    B.add(ell(P, pel + up*.02, lat*.155, fwd*.1, up*.13), 0)
    B.add(ell(P, pel + up*.2, (lat + slat)*.5*.135, fwd*.088, up*.15), .06)
    B.add(ell(P, ch - up*.03, slat*.19, sfw*.108, up*.15), .06)
    B.add(cone(P, J['shL'] - up*.01, J['shR'] - up*.01, .075, .075), .05)
    for sg in (-1, 1):
        B.add(ell(P, ch + slat*.09*sg + sfw*.07 - up*.01, slat*.08, sfw*.04, up*.065), .04)      # pectoral
        B.add(ell(P, ch + slat*.1*sg - sfw*.08 + up*.0, slat*.09, sfw*.045, up*.09), .04)        # omóplato
        B.add(ell(P, pel - fwd*.085 + lat*.075*sg - up*.02, lat*.085, fwd*.07, up*.09), .04)      # glúteo
    B.add(cone(P, ch + up*.08, J['neck'] + up*.05, .06, .052), .035)
    for sd, sg in (('L', -1), ('R', 1)):
        h, k, a = J['hip'+sd], J['knee'+sd], J['ankle'+sd]
        B.add(cone(P, h, k, .092, .062), .045)
        th = _n(k - h); back = _n(np.cross(np.cross(th, a - k), a - k) ) if np.linalg.norm(np.cross(th, a - k)) > 1e-3 else -fwd
        B.add(cone(P, h + th*.1 + fwd*.02, h*.35 + k*.65 + fwd*.012, .07, .05), .04)            # cuádriceps
        B.add(cone(P, k, a, .056, .04), .03)
        sh_ = _n(a - k)
        calf = k + (a - k)*.3 - fwd*.0
        cb = _n(np.cross(np.cross(sh_, th), sh_)) if np.linalg.norm(np.cross(sh_, th)) > 1e-3 else -fwd
        B.add(ell(P, calf - cb*.022, cb*.05, np.cross(sh_, cb)*.05, sh_*.12), .035)                # gemelo
        s, e, hd = J['sh'+sd], J['elbow'+sd], J['hand'+sd]
        dd, da, db = ortho(e - s, slat)
        B.add(ell(P, s + dd*.04, dd*.08, da*.068, db*.068), .04)                                   # deltoides
        B.add(cone(P, s, e, .056, .044), .035)
        B.add(cone(P, e, hd - _n(hd - e)*.03, .046, .033), .025)
    # cabeza: cráneo, mandíbula, nariz, cejas y orejas
    P0 = P
    h = J['head'] + up*(HEAD - 1)*.1
    P = h + (P - h)/HEAD                      # la cabeza se calcula en su tamaño y luego se agranda
    H = Field(P)
    H.add(ell(P, h + up*.02, hl*.128, hf*.142, up*.135), 0)
    H.add(ell(P, h - up*.06 + hf*.03, hl*.098, hf*.105, up*.085), .05)
    H.add(cone(P, h + hf*.13 - up*.0, h + hf*.155 - up*.05, .014, .022), .015)
    H.add(cone(P, h + hf*.118 + up*.035 - hl*.055, h + hf*.118 + up*.035 + hl*.055, .018, .018), .02)
    for sg in (-1, 1): H.add(ell(P, h + hl*.128*sg - up*.02 - hf*.005, hl*.014, hf*.028, up*.04), .008)
    H.d = H.d*HEAD
    P = P0
    B.d = B.d - BULK
    # manos: palma, dedos juntos y pulgar
    Hd = Field(P)
    for sd, sg in (('L', -1), ('R', 1)):
        e, hd = J['elbow'+sd], J['hand'+sd]
        d, nrm, side = ortho(hd - e, slat*sg + fwd*.4)      # nrm: hacia fuera del cuerpo (dorso de la mano); side: grosor
        Hd.add(ell(P, hd + d*.01, d*.052, nrm*.022, side*.04), 0)
        Hd.add(ell(P, hd + d*.06, d*.04, nrm*.018, side*.034), .02)
        Hd.add(cone(P, hd - d*.01 + side*.03, hd + d*.035 + side*.055, .013, .011), .012)
    return B.d, H.d, Hd.d

def families(P, J, look=None):
    """Distancia por material en los puntos P."""
    look = look or {}
    F = frame(J)
    up, lat, fwd, slat, hf, hl = (F[k] for k in ('up', 'lat', 'fwd', 'slat', 'hf', 'hl'))
    B, H, Hd = body(P, J, F)
    out = {}
    pel, ch = J['pelvis'], J['chest']
    # zonas de la ropa
    torso = cone(P, pel + up*.05, ch + up*.07, .3, .3)
    sleeves = np.minimum(*[cone(P, J['sh'+sd], J['sh'+sd] + (J['elbow'+sd] - J['sh'+sd])*.62, .1, .1) for sd in 'LR'])
    zone = np.minimum(torso, sleeves)
    neckcut = ell(P, J['neck'] + up*.075 + F['sfw']*.03, slat*.085, F['sfw']*.09, up*.075)       # escote
    shirt = np.maximum(np.maximum(B - .014, zone), -neckcut)
    out['shirt'] = shirt
    legz = np.minimum(*[cone(P, J['hip'+sd], J['hip'+sd] + (J['knee'+sd] - J['hip'+sd])*.6, .16, .15) for sd in 'LR'])
    shz = np.minimum(legz, ell(P, pel + up*.01, lat*.3, fwd*.3, up*.14))
    loose = np.minimum(*[cone(P, J['hip'+sd] + up*.02, J['hip'+sd] + (J['knee'+sd] - J['hip'+sd])*.6, .098, .104) for sd in 'LR'])
    out['shorts'] = np.maximum(smin(B - .012, loose, .03), shz)
    sockz = np.minimum(*[cone(P, J['knee'+sd] + (J['ankle'+sd] - J['knee'+sd])*.16, J['ankle'+sd], .1, .1) for sd in 'LR'])
    out['socks'] = np.maximum(B - .008, sockz)
    bt = Field(P)
    for sd in 'LR':
        a, t = J['ankle'+sd], J['toe'+sd]
        d = _n(t - a); sole = _n(np.cross(np.cross(d, J['knee'+sd] - a), d)) if np.linalg.norm(np.cross(d, J['knee'+sd] - a)) > 1e-3 else up
        side = np.cross(d, sole)
        f1 = Field(P)
        f1.add(ell(P, a + d*.075 - sole*.035, d*.135, side*.05, sole*.04), 0)       # empeine y puntera
        f1.add(ell(P, a - d*.03 - sole*.02, d*.05, side*.045, sole*.055), .03)     # talón
        f1.add(cone(P, a - sole*.01, a + sole*.03, .047, .045), .02)                # caña
        bt.add(f1.d, 0)
    out['boots'] = bt.d
    out['hands'] = Hd
    out['skin'] = smin(np.minimum(B, 1e3), H, .02)
    # pelo: casquete sobre el cráneo con borde en frente, sienes y nuca
    P0 = P
    h = J['head'] + up*(HEAD - 1)*.1
    P = h + (P - h)/HEAD
    cap = ell(P, h + up*.035 - hf*.012, hl*.14, hf*.155, up*.14)
    rel = P - h
    u, f = rel @ up, rel @ hf
    line = .055 - .9*np.clip(.03 - f, 0, .15)          # por delante el pelo empieza sobre la frente; por detrás baja a la nuca
    hair = np.maximum(cap, line - u)
    fr = ell(P, h + up*.115 + hf*.09, hl*.1, hf*.06, up*.045)
    out['hair'] = smin(hair, fr, .02)*HEAD
    # peinados que se pintan encima (capas aparte): rizado, melena, coleta y moño, a la medida de la cabeza grande
    P = P0
    rel = P - h
    u, f = rel @ up, rel @ hf
    E = lambda c, rl, rf, ru: ell(P, c, hl*rl, hf*rf, up*ru)
    out['afro'] = np.maximum(E(h + up*.03 - hf*.015, .222, .228, .21), np.minimum(f - .085, .05 - u))
    lg = Field(P)
    lg.add(E(h + up*.005 - hf*.022, .18, .19, .186), 0)
    lg.add(cone(P, h - hf*.085 - up*.05, h - hf*.13 - up*.26, .128, .12), .03)
    for sg in (-1, 1): lg.add(cone(P, h + hl*.11*sg - hf*.03 - up*.07, h + hl*.135*sg - hf*.07 - up*.26, .062, .055), .03)
    out['long'] = np.maximum(lg.d, np.minimum(f - .065, .065 - u))
    tl = Field(P)
    tl.add(E(h - hf*.175 + up*.04, .05, .05, .05), 0)
    tl.add(cone(P, h - hf*.18 + up*.04, h - hf*.28 - up*.03, .058, .052), .02)
    tl.add(cone(P, h - hf*.28 - up*.03, h - hf*.3 - up*.27, .05, .03), .03)
    out['tail'] = tl.d
    out['bun'] = smin(E(h - hf*.09 + up*.165, .095, .095, .085), E(h - hf*.07 + up*.125, .11, .11, .05), .02)
    # 3.26: tupé (volumen arriba y delante, con cresta hacia atrás) y degradado (los lados y la nuca casi al cero: se pinta del color de la piel)
    out['quiff'] = smin(E(h + up*.2 + hf*.1, .135, .12, .115), E(h + up*.225 - hf*.03, .09, .17, .07), .03)
    out['fade'] = np.maximum(out['hair'] - .007, u - .14)
    return out

EXTRA = ('afro', 'long', 'tail', 'bun', 'quiff', 'fade')
def tags(name, V, J):
    """Marcas por vértice (0 o 1) que luego salen como capas: dibujos de la camiseta, barba y cinta."""
    F = frame(J); up, lat, fwd, hf = F['up'], F['lat'], F['fwd'], F['hf']
    z = np.zeros(len(V)); T = {}
    if name == 'shirt':
        rel = V - J['pelvis']; u, w, fz = rel @ lat, rel @ up, rel @ fwd
        tor = cone(V, J['pelvis'], J['chest'] + up*.05, .215, .215) < 0
        slv = np.minimum(*[cone(V, J['sh'+sd] + (J['elbow'+sd] - J['sh'+sd])*.25, J['elbow'+sd], .075, .075) for sd in 'LR']) < 0
        tor = tor & ~slv
        T['stripes'] = tor & (np.floor((u + .5)/.09).astype(int) % 2 == 1)
        T['band'] = tor & (np.abs(w - .3) < .07)
        T['sash'] = tor & (np.abs(u*np.sign(fz + 1e-6) + (w - .3)*.9) < .075)
        T['solid'] = tor & (w > .47) & (np.abs(u) < .1)
    if name in ('skin', 'hair'):
        h = J['head'] + up*(HEAD - 1)*.1
        rel = V - h; u, f = rel @ up, rel @ hf
        near = np.linalg.norm(rel, axis=1) < .26
        T['hband'] = near & (np.abs(u - .07) < .026)
        if name == 'skin': T['beard'] = near & (u < -.02) & (u > -.17) & (f > -.02) & ~((u > -.07) & (f > .135))
    return {k: v.astype(np.float32) for k, v in T.items()}

def meshes(J, res=.012, look=None, only=None):
    """Mallas {material: (vértices, caras, marcas)} de la pose J."""
    pts = np.array(list(J.values()))
    lo, hi = pts.min(0) - .3, pts.max(0) + .34
    n = np.ceil((hi - lo)/res).astype(int)
    ax = [lo[i] + np.arange(n[i])*res for i in range(3)]
    P = np.stack(np.meshgrid(*ax, indexing='ij'), axis=-1).astype(np.float32)
    D = families(P, J, look)
    out = {}
    for name, d in D.items():
        if only and name not in only: continue
        if d.min() >= 0 or d.max() <= 0: continue
        v, f, _, _ = measure.marching_cubes(d, 0.0, spacing=(res, res, res))
        v = v + lo
        out[name] = (v, f, tags(name, v, J))
    return out
