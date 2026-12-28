"""Corta las caras de dolor y esfuerzo (hojas de ElevenLabs, 5x5) y las encaja sobre la cabeza original de cada personaje.
Uso: python3 cortar.py dolor.png esfuerzo.png      ->  ../../CapaYAcero/img/caras.png y caras.lua
     python3 cortar.py dolor.png esfuerzo.png 2    ->  caras2.png y caras2.lua (capítulos 9 a 12, hoja 3x3)"""
import os, re, sys
import cv2, numpy as np
from scipy import ndimage as nd
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'CapaYAcero')
NAMES = ('hero guard archer sailor halberd elite thug alumno alumno2 alumno3 bandolero bandolero2 blas gil vogel lujan serrana '
         'mondragon nuno gris mosquetero contra portero preso preso2').split()
N, SAL, MG = 5, 'caras', .14
if len(sys.argv) > 3: N, SAL, MG, NAMES = 3, 'caras2', .165, 'lesage fadrique bernabe valon hachero valon2 corchete librea monedero'.split()
txt = open(os.path.join(G, 'piezas.lua'), encoding='utf8').read()
PAD, W = 14, 1024
TOPE = {('alumno3', 0): 126, ('mondragon', 0): 121, ('nuno', 0): 117}    # aquí la cabeza de abajo se mete bajo el cuello: corte a mano
sheets = [cv2.imread(p) for p in sys.argv[1:3]]
tiles = []
for i, n in enumerate(NAMES):
    x, y, w, h = (int(float(v)) for v in re.search(r'pj_%s = \{.*?head=\{([^}]*)\}' % n, txt).group(1).split(','))
    im = cv2.imread(os.path.join(G, 'img', 'pj_%s.png' % n), cv2.IMREAD_UNCHANGED)
    c = np.zeros((h+2*PAD, w+2*PAD, 4), np.uint8); part = im[y:y+h, x:x+w]
    c[PAD:PAD+part.shape[0], PAD:PAD+part.shape[1]] = part
    a = c[..., 3:].astype(np.float32)/255
    ref = (c[..., :3]*a + 128*(1-a)).astype(np.uint8)
    ys, xs = np.where(c[..., 3] > 60)
    y0, y1, x0, x1 = ys.min(), ys.max(), xs.min(), xs.max()
    cut = y0 + int((y1-y0)*0.55)                     # la mitad de arriba (sombrero, pelo) no cambia con el gesto
    tpl, tm = ref[y0:cut, x0:x1+1], c[y0:cut, x0:x1+1, 3]
    for s, sh in enumerate(sheets):
        H, L = sh.shape[:2]
        cx, cy = (i % N + .5)*L/N, (i//N + .5)*H/N
        X0, Y0 = int(max(0, cx-L*MG)), int(max(0, cy-H*MG))
        reg = cv2.copyMakeBorder(sh[Y0:int(cy+H*MG), X0:int(cx+L*MG)], 40, 40, 40, 40, cv2.BORDER_CONSTANT, value=tuple(float(q) for q in np.median(sh[:, L//N-10:L//N+10].reshape(-1, 3), 0)))
        best = None
        for k in np.arange(.45, 1.45, .01):
            r = cv2.resize(reg, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC)
            if r.shape[0] < tpl.shape[0] or r.shape[1] < tpl.shape[1]: continue
            _, v, _, p = cv2.minMaxLoc(cv2.matchTemplate(r, tpl, cv2.TM_CCORR_NORMED, mask=tm))
            d = r[p[1]:p[1]+tpl.shape[0], p[0]:p[0]+tpl.shape[1]].astype(np.float32) - tpl
            v = -np.abs(d[tm > 60]).mean()
            if best is None or v > best[0]: best = (v, k, p, r)
        v, k, p, r = best
        ox, oy = p[0]-x0, p[1]-y0
        big = cv2.copyMakeBorder(r, 80, 80, 80, 80, cv2.BORDER_REPLICATE)
        new = big[oy+80:oy+80+c.shape[0], ox+80:ox+80+c.shape[1]]
        # recorte: lo que no es gris de fondo, cerrado por dentro, sin las cabezas vecinas
        f = new.astype(int); diff = np.abs(f - np.median(big[[0, -1]].reshape(-1, 3), 0)).max(2)
        near = nd.binary_dilation(c[..., 3] > 40, iterations=6); near[y1+2:] = False
        core = nd.binary_erosion(c[..., 3] > 200, iterations=6); core[cut+8:] = False
        m = nd.binary_fill_holes(((diff > 20) & near) | core)
        lab, q = nd.label(nd.binary_opening(m, iterations=1)); m = lab == (1+np.argmax(nd.sum(m, lab, range(1, q+1))))
        # la punta del sombrero de la cabeza de abajo a veces roza el cuello: fuera
        wd = m.sum(1); r0 = int(y0+(y1-y0)*.74)
        q, z = max(((wd[z:].max()+3)/(wd[z]+3), -z) for z in range(r0, y1-2))      # la fila más estrecha antes de volver a ensanchar
        if q > 1.25: m[-z-1:] = False
        if (n, s) in TOPE: m[TOPE[n, s]:] = False
        soft = np.clip((diff-14)/30, 0, 1)*m
        al = np.maximum(soft, nd.binary_erosion(m, iterations=3))*255
        al = cv2.GaussianBlur(al.astype(np.float32), (3, 3), 0)
        # la copa del sombrero, el casco o el pelo de arriba se quedan como estaban; de las cejas para abajo, la cara nueva
        mid = y0 + (y1-y0)*0.36
        rows = np.clip((np.arange(c.shape[0]) - mid + 6)/12, 0, 1)[:, None]
        al = al*rows + c[..., 3]*(1-rows)
        col = new*rows[..., None] + c[..., :3]*(1-rows[..., None])
        # el gris del fondo no debe asomar en el filo
        t = np.clip(al/255, .25, 1)[..., None]; col = np.where(rows[..., None] > .5, (col - 128*(1-t))/t, col)
        tiles.append((n, s, np.dstack([col, al]).clip(0, 255).astype(np.uint8), x-PAD, y-PAD, round(v, 1), round(k, 2), c))
        print(n, s, 'dif', round(-v, 1), 'escala', round(k, 2))
X = Y = R = 0; pos = []
for t in tiles:
    h, w = t[2].shape[:2]
    if X+w > W: X, Y, R = 0, Y+R+2, 0
    pos.append((X, Y)); X += w+2; R = max(R, h)
at = np.zeros((Y+R, W, 4), np.uint8)
out = ['-- Caras de dolor (1) y esfuerzo (2): x, y, ancho, alto en img/'+SAL+'.png y esquina dentro de la hoja del personaje. Lo escribe caras/cortar.py.', 'return {']
for j, (n, s, t, x, y, *_r) in enumerate(tiles):
    h, w = t.shape[:2]; X, Y = pos[j]; at[Y:Y+h, X:X+w] = t
    if s == 0: out.append('  %s = {' % n)
    out[-1] += '{%d, %d, %d, %d, %d, %d}%s' % (X, Y, w, h, x, y, ', ' if s == 0 else '},')
out.append('}')
cv2.imwrite(os.path.join(G, 'img', SAL+'.png'), at)
open(os.path.join(G, SAL+'.lua'), 'w', encoding='utf8').write('\n'.join(out)+'\n')
# hoja de repaso: original, dolor, esfuerzo
prev = []
for j in range(0, len(tiles), 2):
    cs = [tiles[j][7], tiles[j][2], tiles[j+1][2]]; row = []
    for q in cs:
        a = q[..., 3:]/255.; b = (q[..., :3]*a + np.array([150, 170, 120])*(1-a)).astype(np.uint8)
        cv = np.zeros((190, 195, 3), np.uint8); cv[:min(190, b.shape[0]), :min(195, b.shape[1])] = b[:190, :195]; row.append(cv)
    prev.append(np.hstack(row))
while len(prev) % 3: prev.append(prev[0]*0)
os.makedirs('/tmp/caras', exist_ok=True); cv2.imwrite('/tmp/caras/repaso.png', np.vstack([np.hstack(prev[i:i+3]) for i in range(0, len(prev), 3)]))
