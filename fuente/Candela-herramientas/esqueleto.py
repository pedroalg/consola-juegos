"""Animación con esqueleto (0.18). Lee la Universal Animation Library de Quaternius (CC0; UAL1_Standard.glb, en /mnt/project-files/candela/animaciones/)
y saca ../Candela/datos/anim.bin (float32: por imagen, 23 huesos x 3 filas de 4) y ../Candela/anim.lua (índice de animaciones).
Las matrices ya llevan dentro la inversa de la pose de partida (primera imagen de Idle_Loop, brazos abajo), en los ejes del juego (x delante, y a la derecha del muñeco, z arriba)
y en metros del maniquí: el juego multiplica la traslación por la talla de cada persona.  Uso: python3 esqueleto.py  (después, piel.py)"""
import json, struct, os, numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); D = os.path.join(AQUI, '..', 'Candela', 'datos'); GLB = '/mnt/project-files/candela/animaciones/UAL1_Standard.glb'
HUESOS = ['root', 'pelvis', 'spine_01', 'spine_02', 'spine_03', 'neck_01', 'Head', 'clavicle_l', 'upperarm_l', 'lowerarm_l', 'hand_l', 'clavicle_r', 'upperarm_r', 'lowerarm_r', 'hand_r',
          'thigh_l', 'calf_l', 'foot_l', 'ball_l', 'thigh_r', 'calf_r', 'foot_r', 'ball_r']
# nombre en el juego -> (animación, en bucle)
CLIPS = dict(quieto=('Idle_Loop', 1), anda=('Walk_Loop', 1), trota=('Jog_Fwd_Loop', 1), corre=('Sprint_Loop', 1), habla=('Idle_Talking_Loop', 1), golpe=('Hit_Chest', 0), cae=('Death01', 0), coge=('Interact', 0),
             punio=('Punch_Jab', 0), sentado=('Sitting_Idle_Loop', 1), baila=('Dance_Loop', 1), formal=('Walk_Formal_Loop', 1), agachado=('Crouch_Idle_Loop', 1), apunta=('Pistol_Idle_Loop', 1))
FPS = 30
def lee(ruta):
    f = open(ruta, 'rb'); f.read(12); n, _ = struct.unpack('<II', f.read(8)); j = json.loads(f.read(n)); n, _ = struct.unpack('<II', f.read(8)); b = f.read(n)
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; nc = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)[a['type']]; t = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]
        assert not v.get('byteStride') or v['byteStride'] == np.dtype(t).itemsize*nc
        x = np.frombuffer(b, t, a['count']*nc, v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(a['count'], nc).astype('f8')
        if a.get('normalized'): x = x/{'u1': 255., '<u2': 65535.}[t]
        return x
    return j, acc
def mat(t, r, s):
    x, y, z, w = r; M = np.eye(4)
    M[:3, :3] = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])*np.asarray(s)[None, :]; M[:3, 3] = t; return M
class Esqueleto:
    def __init__(s, ruta=GLB):
        s.j, s.acc = lee(ruta); j = s.j; N = j['nodes']; s.padre = {c: i for i, n in enumerate(N) for c in n.get('children', [])}; sk = j['skins'][0]; s.art = sk['joints']; s.ibm = s.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
        s.nombre = [N[i]['name'] for i in s.art]; s.base = {i: (np.array(n.get('translation', (0, 0, 0)), float), np.array(n.get('rotation', (0, 0, 0, 1)), float), np.array(n.get('scale', (1, 1, 1)), float)) for i, n in enumerate(N)}
        s.orden = []
        def baja(i):
            s.orden.append(i)
            for c in N[i].get('children', []): baja(c)
        for i in range(len(N)):
            if i not in s.padre: baja(i)
        s.anim = {a['name']: a for a in j['animations']}
    def pistas(s, nombre):
        a = s.anim[nombre]; P = {}; dur = 0
        for c in a['channels']:
            sm = a['samplers'][c['sampler']]; t = s.acc(sm['input'])[:, 0]; v = s.acc(sm['output']); assert sm.get('interpolation', 'LINEAR') in ('LINEAR', 'STEP'); P[(c['target']['node'], c['target']['path'])] = (t, v); dur = max(dur, t[-1])
        return P, dur
    def globales(s, P, t):
        """matriz global de cada nodo en el instante t"""
        G = {}
        for i in s.orden:
            T, R, S = s.base[i]; o = []
            for k, v0 in (('translation', T), ('rotation', R), ('scale', S)):
                if (i, k) in P:
                    tt, vv = P[(i, k)]; q = np.searchsorted(tt, t, 'right')-1; q = min(max(q, 0), len(tt)-1); q2 = min(q+1, len(tt)-1); f = 0 if q2 == q else min(1, max(0, (t-tt[q])/(tt[q2]-tt[q]))); a, b = vv[q], vv[q2]
                    if k == 'rotation':
                        if a @ b < 0: b = -b
                        v0 = a+(b-a)*f; v0 = v0/np.linalg.norm(v0)
                    else: v0 = a+(b-a)*f
                o.append(v0)
            M = mat(*o); G[i] = G[s.padre[i]] @ M if i in s.padre else M
        return G
    def piel(s, G):                                             # matrices de piel de todas las articulaciones (65)
        return np.array([G[a] @ s.ibm[k] for k, a in enumerate(s.art)])
C = np.array([[0, 0, 1, 0], [-1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 1.]])       # glTF (x izquierda, y arriba, z delante) -> juego (x delante, y derecha, z arriba)
def reduce():                                                   # cada articulación del glb -> hueso que se queda (los dedos van a la mano)
    e = Esqueleto(); r = []
    for k, a in enumerate(e.art):
        i = a
        while e.j['nodes'][i]['name'] not in HUESOS: i = e.padre[i]
        r.append(HUESOS.index(e.j['nodes'][i]['name']))
    return e, np.array(r)
def gira_a(a, b):                                              # rotación (3x3) que lleva la dirección a a la b
    a = a/np.linalg.norm(a); b = b/np.linalg.norm(b); v = np.cross(a, b); c = a @ b; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3)+K+K @ K/(1+c)
def brazos(e, G, dirs, de='upperarm_'):
    """gira cada brazo entero alrededor del hombro hasta que apunte (hombro -> mano) a la dirección dada, en ejes del juego; devuelve otro G"""
    G = dict(G)
    for lado, d in dirs.items():
        ih, im = e.art[e.nombre.index(de+lado)], e.art[e.nombre.index('hand_'+lado)]; h = (G[ih] @ [0, 0, 0, 1])[:3]; m = (G[im] @ [0, 0, 0, 1])[:3]
        R = np.eye(4); R[:3, :3] = C[:3, :3].T @ gira_a(C[:3, :3] @ (m-h), np.asarray(d, float)) @ C[:3, :3]; T = np.eye(4); T[:3, 3] = h; Ti = np.eye(4); Ti[:3, 3] = -h; M = T @ R @ Ti
        def baja(i):
            G[i] = M @ G[i]
            for c in e.j['nodes'][i].get('children', []): baja(c)
        baja(ih)
    return G
ALTO_MANIQUI = 1.82
PIERNAS = [i for i, h in enumerate(HUESOS) if h.split('_')[0] in ('thigh', 'calf', 'foot', 'ball')]
def partida(e):
    """la pose de partida de nuestros muñecos: de pie, simétricos y con los brazos colgando (la T del maniquí con los brazos bajados)"""
    P, _ = e.pistas('A_TPose'); return brazos(e, e.globales(P, 0.), dict(l=(.02, -.07, -1.), r=(.02, .07, -1.)))
if __name__ == '__main__':
    e, red = reduce(); P0, _ = e.pistas('Idle_Loop'); G0 = partida(e); idx = [e.art[e.nombre.index(h)] for h in HUESOS]; inv0 = {i: np.linalg.inv(G0[i]) for i in idx}
    rm = Esqueleto(GLB.replace('.glb', '_RM.glb')); raiz = rm.art[rm.nombre.index('root')]
    datos = []; lua = ['-- Índice de animaciones (lo genera esqueleto.py): primera imagen (desde 0), cuántas, si va en bucle y a qué velocidad avanza el muñeco (m/s, talla del maniquí)', 'return {fps = %d, huesos = %d,' % (FPS, len(HUESOS))]
    lua.append('  talla = %.3f,' % ALTO_MANIQUI)
    for n, (clip, bucle) in CLIPS.items():
        P, dur = e.pistas(clip); nf = max(1, int(round(dur*FPS))); n0 = len(datos)
        for f in range(nf if bucle else nf+1):
            G = e.globales(P, f/FPS); S = np.array([C @ G[i] @ inv0[i] @ C.T for i in idx])
            if n == 'quieto': S = .5*S+.5*np.eye(4)             # el maniquí espera con las piernas muy abiertas: a medias con la pose de partida
            if n == 'habla': S[PIERNAS] = .5*S[PIERNAS]+.5*np.eye(4)
            datos.append(S[:, :3, :].astype('f4'))
        Pr, _ = rm.pistas(clip); a = (rm.globales(Pr, 0.)[raiz] @ [0, 0, 0, 1])[:3]; b = (rm.globales(Pr, dur)[raiz] @ [0, 0, 0, 1])[:3]; vel = np.linalg.norm(b-a)/max(dur, 1e-6)
        lua.append('  %s = {%d, %d, %s, %.3f},' % (n, n0, len(datos)-n0, 'true' if bucle else 'false', vel)); print(n, clip, len(datos)-n0, 'imágenes', round(vel, 2), 'm/s')
    G = brazos(e, brazos(e, partida(e), dict(l=(.10, -.16, -1.), r=(.10, .16, -1.))), dict(l=(.30, -.30, .9), r=(.30, .30, .9)), 'lowerarm_'); n0 = len(datos); datos.append(np.array([C @ G[i] @ inv0[i] @ C.T for i in idx])[:, :3, :].astype('f4'))      # manos arriba: la pose quieta con los brazos en alto
    lua.append('  manos = {%d, 1, false, 0},' % n0)
    lua.append('}'); np.array(datos).tofile(D+'/anim.bin'); open(os.path.join(AQUI, '..', 'Candela', 'anim.lua'), 'w').write('\n'.join(lua)+'\n'); print(len(datos), 'imágenes', os.path.getsize(D+'/anim.bin')//1024, 'KB')
