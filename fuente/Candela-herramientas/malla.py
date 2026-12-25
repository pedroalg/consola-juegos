"""Mallas sencillas: primitivas, normales suaves con arista viva y guardado en el formato que lee mundo.lua.
Vértice: pos 3f · normal 4B · color 4B (a = 1) · mat 4B (pintura1, pintura2, brillo, luz/vaivén) · uv 2f  = 32 bytes.
Ejes: x este, y sur, z arriba (metros)."""
import numpy as np
V = np.dtype([('p', '<f4', 3), ('n', 'u1', 4), ('c', 'u1', 4), ('m', 'u1', 4), ('uv', '<f4', 2)])

def hexc(h):
    if isinstance(h, str):
        h = h.lstrip('#'); return tuple(int(h[i:i+2], 16)/255 for i in (0, 2, 4))
    return h

class Malla:
    def __init__(s): s.t = []; s.c = []; s.m = []; s.uv = []; s.g = []; s.k = 0
    def tri(s, T, color, mat=(0, 0, 0, 0), uv=None):
        T = np.asarray(T, float).reshape(-1, 3, 3); n = len(T)
        s.t.append(T); c = np.asarray(hexc(color), float)
        s.c.append(np.broadcast_to(c if c.ndim == 1 else c[:, None, :], (n, 3, 3)).copy())
        s.m.append(np.broadcast_to(np.asarray(mat, float), (n, 3, 4)).copy())
        s.uv.append(np.full((n, 3, 2), -1.) if uv is None else np.asarray(uv, float).reshape(-1, 3, 2))
        s.g.append(np.full(n, s.k)); s.k += 1
        return s
    def une(s, o, M=None, d=(0, 0, 0), tinte=None):
        for t, c, m, uv, g in zip(o.t, o.c, o.m, o.uv, o.g):
            t = t @ np.asarray(M).T if M is not None else t
            s.t.append(t + np.asarray(d, float)); s.c.append(c if tinte is None else np.clip(c*tinte, 0, 1)); s.m.append(m); s.uv.append(uv)
            s.g.append(np.full(len(t), s.k)); s.k += 1
        return s
    def tris(s): return np.concatenate(s.t)
    def buf(s, arista=38, ao=None):
        T = np.concatenate(s.t); G = np.concatenate(s.g)
        fn = np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]); ar = np.linalg.norm(fn, axis=1); ok = ar > 1e-9
        T, G, fn, ar = T[ok], G[ok], fn[ok], ar[ok]
        C, M, U = (np.concatenate(a)[ok] for a in (s.c, s.m, s.uv))
        fu = fn/ar[:, None]
        key = np.concatenate([np.round(T.reshape(-1, 3), 3), np.repeat(G, 3)[:, None]], 1)
        _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel()
        orden = np.argsort(inv, kind='stable'); cor = inv[orden]
        ini = np.flatnonzero(np.r_[True, cor[1:] != cor[:-1]]); fin = np.r_[ini[1:], len(cor)]
        N = np.zeros((len(inv), 3)); lim = np.cos(np.radians(arista)); fr = np.repeat(np.arange(len(T)), 3)
        for a, b in zip(ini, fin):
            v = orden[a:b]; f = fr[v]; W = fu[f] @ fu[f].T > lim
            N[v] = W @ fn[f]
        N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
        o = np.zeros(len(N), V); o['p'] = T.reshape(-1, 3)
        o['n'][:, :3] = np.round((N*.5+.5)*255); o['n'][:, 3] = 255 if ao is None else np.round(255*np.clip(ao(T.reshape(-1, 3), N), 0, 1))
        o['c'][:, :3] = np.round(np.clip(C.reshape(-1, 3), 0, 1)*255); o['c'][:, 3] = 255
        o['m'] = np.round(np.clip(M.reshape(-1, 4), 0, 1)*255); o['uv'] = U.reshape(-1, 2)
        return o

def rejilla(P, cierra_u=False):
    """P[u, v, 3] -> triángulos; cierra_u une la última fila con la primera"""
    if cierra_u: P = np.concatenate([P, P[:1]])
    a, b, c, d = P[:-1, :-1], P[1:, :-1], P[1:, 1:], P[:-1, 1:]
    return np.concatenate([np.stack([a, b, c], 2).reshape(-1, 3, 3), np.stack([a, c, d], 2).reshape(-1, 3, 3)])

def abanico(R):
    c = R.mean(0); return np.stack([np.broadcast_to(c, R.shape), R, np.roll(R, -1, 0)], 1)

def loft(secs):
    """secs: anillos (n,3); une y tapa los extremos"""
    P = np.stack(secs, 0); P = np.concatenate([P, P[:, :1]], 1)
    return [rejilla(P), abanico(secs[0]), abanico(secs[-1])]

def anillo(x, hb, ht, zb, zt, r=.12, k=3):
    """sección redondeada en el plano y-z para el x dado (hb/ht = medio ancho abajo/arriba)"""
    pts = []
    for (cx, cz, a0) in ((ht-r, zt-r, 0), (-(ht-r), zt-r, 90), (-(hb-r), zb+r, 180), (hb-r, zb+r, 270)):
        for i in range(k+1):
            a = np.radians(a0+90*i/k); pts.append((x, cx+r*np.cos(a), cz+r*np.sin(a)))
    return np.array(pts)

def caja(cx, cy, cz, lx, ly, lz, r=.0):
    if r <= 0:
        s = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])*np.array([lx, ly, lz])/2+np.array([cx, cy, cz])
        q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        return np.concatenate([[s[[a, b, c]], s[[a, c, d]]] for a, b, c, d in q])
    r = min(r, lx/2-1e-3, ly/2-1e-3, lz/2-1e-3)
    A = [anillo(-lx/2, ly/2-r, ly/2-r, -lz/2+r, lz/2-r, r*.5, 2), anillo(-lx/2+r, ly/2, ly/2, -lz/2, lz/2, r, 2),
         anillo(lx/2-r, ly/2, ly/2, -lz/2, lz/2, r, 2), anillo(lx/2, ly/2-r, ly/2-r, -lz/2+r, lz/2-r, r*.5, 2)]
    return np.concatenate(loft(A))+np.array([cx, cy, cz])

def tubo(a, b, r, n=8, r2=None):
    a, b = np.array(a, float), np.array(b, float); d = b-a; d /= np.linalg.norm(d)
    u = np.cross(d, [0, 0, 1] if abs(d[2]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); w = np.cross(d, u)
    t = np.linspace(0, 2*np.pi, n, endpoint=False); o = np.outer(np.cos(t), u)+np.outer(np.sin(t), w)
    return np.concatenate(loft([a+o*r, b+o*(r if r2 is None else r2)]))

def ico(n=2):
    f = (1+5**.5)/2
    v = np.array([(-1, f, 0), (1, f, 0), (-1, -f, 0), (1, -f, 0), (0, -1, f), (0, 1, f), (0, -1, -f), (0, 1, -f), (f, 0, -1), (f, 0, 1), (-f, 0, -1), (-f, 0, 1)])
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    T = v[np.array(F)]; T /= np.linalg.norm(T, axis=2, keepdims=True)
    for _ in range(n):
        a, b, c = T[:, 0], T[:, 1], T[:, 2]; ab, bc, ca = a+b, b+c, c+a
        for q in (ab, bc, ca): q /= np.linalg.norm(q, axis=1, keepdims=True)
        T = np.concatenate([np.stack(x, 1) for x in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
    return T

def rotz(a): c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.]])
