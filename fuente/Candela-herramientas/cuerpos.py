"""Personas (0.21): los cuerpos base de Quaternius («Universal Base Characters», CC0) vestidos, con las animaciones de su «Universal Animation Library».
Los zip están en /mnt/project-files/candela/animaciones/; este guion espera los personajes descomprimidos en /tmp/ubc.
Saca, para los doce tipos de persona del juego: datos/m_<tipo>.bin y .idx (vértices con huesos en `m` y pesos en `c`, e índices de 16 bits), datos/gente.jpg y datos/mascara.png (un hueco de
640 px por tipo; máscara: r camiseta, g pantalón, a pelo), datos/anim_h.bin y anim_m.bin (poses de piel de hombre y de mujer: 23 huesos x 3 filas por imagen)
y ../Candela/anim.lua (índice).  La ropa se pinta sobre la textura del cuerpo según dónde cae cada punto en su pose en T.  Uso: python3 cuerpos.py  (unos 2 min)"""
import json, os, numpy as np
from PIL import Image, ImageDraw, ImageFont
from malla import V
from esqueleto import Esqueleto, HUESOS, CLIPS, FPS, C, mat, gira_a, AQUI, D
R = '/tmp/ubc/Universal Base Characters[Standard]/'; T = R+'Base Characters/Godot - UE/'; TX = R+'Base Characters/Textures/'; PELOS = R+'Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/'
C3 = C[:3, :3]
def gltf(ruta):
    j = json.load(open(ruta)); b = open(os.path.join(os.path.dirname(ruta), j['buffers'][0]['uri']), 'rb').read()
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; nc = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)[a['type']]; t = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]
        paso = v.get('byteStride') or np.dtype(t).itemsize*nc; o = v.get('byteOffset', 0)+a.get('byteOffset', 0)
        x = np.ndarray((a['count'], nc), t, b, o, (paso, np.dtype(t).itemsize)).astype('f8')
        if a.get('normalized'): x = x/{'u1': 255., '<u2': 65535.}[t]
        return x
    return j, acc
class Cuerpo:
    """el esqueleto de un personaje: nodos por nombre, reposo e inversas de su piel"""
    def __init__(s, ruta):
        s.j, s.acc = gltf(ruta); N = s.j['nodes']; s.N = N; s.padre = {c: i for i, n in enumerate(N) for c in n.get('children', [])}; sk = s.j['skins'][0]; s.art = sk['joints']; s.nom = [N[i]['name'] for i in s.art]
        s.ibm = s.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1); s.orden = []
        s.base = {i: (np.array(n.get('translation', (0, 0, 0)), float), np.array(n.get('rotation', (0, 0, 0, 1)), float), np.array(n.get('scale', (1, 1, 1)), float)) for i, n in enumerate(N)}
        def baja(i):
            s.orden.append(i)
            for c in N[i].get('children', []): baja(c)
        for i in range(len(N)):
            if i not in s.padre: baja(i)
        s.de = {N[i]['name']: i for i in s.art}
    def reposo(s): return s.pose({}, {})
    def pose(s, rot, tras):
        """globales con las rotaciones dadas (por nombre de hueso) sobre los huesos propios; solo la pelvis y la raíz se trasladan"""
        G = {}
        for i in s.orden:
            t, r, e = s.base[i]; n = s.N[i]['name']; M = mat(tras.get(n, t), rot.get(n, r), e); G[i] = G[s.padre[i]] @ M if i in s.padre else M
        return G
    def punto(s, G, h): return (G[s.de[h]] @ [0, 0, 0, 1])[:3]
    def gira(s, G, h, hasta, d):
        """gira en el mundo la rama que cuelga de h hasta que (h -> hasta) apunte a d (ejes del juego)"""
        G = dict(G); a = s.punto(G, h); b = s.punto(G, hasta); Rm = np.eye(4); Rm[:3, :3] = C3.T @ gira_a(C3 @ (b-a), np.asarray(d, float)) @ C3; A = np.eye(4); A[:3, 3] = a; B = np.eye(4); B[:3, 3] = -a; M = A @ Rm @ B
        def baja(i):
            G[i] = M @ G[i]
            for c in s.N[i].get('children', []): baja(c)
        baja(s.de[h]); return G
    def piel(s, G): return np.array([C @ G[s.de[h]] @ s.ibm[s.nom.index(h)] @ C.T for h in HUESOS])[:, :3, :].astype('f4')
def muestra(P, e, t):
    """rotaciones y traslaciones (por nombre) de la animación en el instante t"""
    rot, tras = {}, {}
    for (i, k), (tt, vv) in P.items():
        q = min(max(np.searchsorted(tt, t, 'right')-1, 0), len(tt)-1); q2 = min(q+1, len(tt)-1); f = 0 if q2 == q else min(1, max(0, (t-tt[q])/(tt[q2]-tt[q]))); a, b = vv[q], vv[q2]; n = e.j['nodes'][i]['name']
        if k == 'rotation':
            if a @ b < 0: b = -b
            v = a+(b-a)*f; rot[n] = v/np.linalg.norm(v)
        elif k == 'translation': tras[n] = a+(b-a)*f
    return rot, tras
PIERNAS = ('thigh', 'calf', 'foot', 'ball')
def anima(e, cu, nombre):
    """todas las animaciones para un cuerpo: las rotaciones de la librería sobre sus propios huesos (así no se estira si es más bajo); devuelve poses e índice"""
    P0, _ = e.pistas('A_TPose'); r0, t0 = muestra(P0, e, 0.); kp = cu.base[cu.de['pelvis']][0]/np.where(np.abs(e.base[e.art[e.nombre.index('pelvis')]][0]) > 1e-6, e.base[e.art[e.nombre.index('pelvis')]][0], 1)
    alto = np.linalg.norm(cu.punto(cu.reposo(), 'pelvis'))/np.linalg.norm((e.globales(P0, 0.)[e.art[e.nombre.index('pelvis')]] @ [0, 0, 0, 1])[:3])
    def tr(t): return {n: v*alto for n, v in t.items() if n in ('pelvis', 'root')}
    datos = []; idx = {}
    rm = Esqueleto('/mnt/project-files/candela/animaciones/UAL1_Standard_RM.glb'); raiz = rm.art[rm.nombre.index('root')]
    for n, (clip, bucle) in CLIPS.items():
        P, dur = e.pistas(clip); nf = max(1, int(round(dur*FPS))); n0 = len(datos)
        for f in range(nf):
            rot, tras = muestra(P, e, f/FPS)
            tt = tr(tras)
            # el maniquí espera agachado, con las piernas abiertas y echado adelante, y anda algo inclinado: se endereza hacia la postura recta
            for grupo, f in (((PIERNAS+('pelvis', 'spine', 'neck', 'Head')), .8), ) if n in ('quieto', 'habla') else ((('spine', 'neck', 'Head', 'pelvis'), .45), ) if n in ('anda', 'formal') else ():
                for h in list(rot):
                    if h.split('_')[0] in grupo and h in r0:
                        a, b = rot[h], r0[h]; b = -b if a @ b < 0 else b; v = a*(1-f)+b*f; rot[h] = v/np.linalg.norm(v)
                if n in ('quieto', 'habla'): tt['pelvis'] = tt['pelvis']*(1-f)+t0['pelvis']*alto*f
            datos.append(cu.piel(cu.pose(rot, tt)))
        Pr, _ = rm.pistas(clip); a = (rm.globales(Pr, 0.)[raiz] @ [0, 0, 0, 1])[:3]; b = (rm.globales(Pr, dur)[raiz] @ [0, 0, 0, 1])[:3]; idx[n] = (n0, nf, bucle, np.linalg.norm(b-a)/max(dur, 1e-6)*alto)
    G = cu.pose(r0, tr(t0))                                     # manos arriba: codos pegados y antebrazos arriba
    for l, sg in (('l', -1), ('r', 1)): G = cu.gira(G, 'upperarm_'+l, 'hand_'+l, (.10, sg*.16, -1.)); G = cu.gira(G, 'lowerarm_'+l, 'hand_'+l, (.30, sg*.30, .9))
    idx['manos'] = (len(datos), 1, 0, 0.); datos.append(cu.piel(G))
    np.array(datos).tofile(D+'/anim_%s.bin' % nombre); print('animaciones', nombre, len(datos), 'poses, talla relativa', round(alto, 3)); return idx
# ---------------- mallas y ropa ----------------
HUECO = 640; ATLAS = Image.new('RGB', (4096, 2048)); MASC = np.zeros((2048, 4096, 4), 'u1')
def pega(ruta, caja): ATLAS.paste(Image.open(ruta).convert('RGB').resize((caja[2], caja[3]), Image.LANCZOS), caja[:2]); return caja
OJO = pega(TX+'T_Eye_Brown.png', (3840, 0, 256, 256)); PELO = {'MI_Hair_1': pega(TX+'T_Hair_1_BaseColor.png', (3840, 256, 256, 256)), 'MI_Hair_2': pega(TX+'T_Hair_2_BaseColor.png', (3840, 512, 256, 256))}
for c in PELO.values():                                         # el pelo va en gris: su color lo pone cada persona
    x, y, w, h = c; g = np.asarray(ATLAS.crop((x, y, x+w, y+h))).astype('f4').mean(2); g = np.clip(g/max(1, g.mean())*158, 0, 255).astype('u1'); ATLAS.paste(Image.fromarray(np.dstack([g, g, g])), (x, y)); MASC[y:y+h, x:x+w, 3] = 255
def partes(ruta, cu=None):
    """mallas de un glTF: lista de (material, vértices V con p, n y uv sin recolocar, índices de triángulo ya en nuestro sentido)"""
    j, acc = gltf(ruta); N = j['nodes']; o = []
    for n in N:
        if 'mesh' not in n: continue
        sk = j['skins'][n['skin']]; nom = [N[i]['name'] for i in sk['joints']]; ibm = acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
        def hueso(x):
            i = sk['joints'][x]
            while N[i]['name'] not in HUESOS: i = next(k for k, m in enumerate(N) if i in m.get('children', []))
            return HUESOS.index(N[i]['name'])
        mapa = np.array([hueso(x) for x in range(len(nom))])
        for pr in j['meshes'][n['mesh']]['primitives']:
            at = pr['attributes']; p = acc(at['POSITION']); nn = acc(at['NORMAL']); uv = acc(at['TEXCOORD_0']); ix = acc(pr['indices'])[:, 0].astype(int); jo = acc(at['JOINTS_0']).astype(int); w = acc(at['WEIGHTS_0'])
            W = np.zeros((len(p), len(HUESOS))); np.add.at(W, (np.arange(len(p))[:, None], mapa[jo]), w)
            if cu is not None:                                  # un peinado: va pegado a la cabeza del cuerpo que lo lleva
                Mh = np.linalg.inv(cu.ibm[cu.nom.index('Head')]) @ ibm[nom.index('Head')]; p = p @ Mh[:3, :3].T+Mh[:3, 3]; nn = nn @ Mh[:3, :3].T; W[:] = 0; W[:, HUESOS.index('Head')] = 1
            a = np.zeros(len(p), V); a['p'] = p @ C3.T; a['n'][:, :3] = np.clip((nn @ C3.T)*127.5+127.5, 0, 255); a['n'][:, 3] = 225; a['uv'] = np.clip(uv, 0, 1)
            oo = np.argsort(-W, 1)[:, :4]; ww = np.take_along_axis(W, oo, 1); ww = ww/ww.sum(1, keepdims=True); wb = np.round(ww*255).astype(int); wb[:, 0] += 255-wb.sum(1); a['m'] = oo; a['c'] = wb
            o.append((j['materials'][pr['material']]['name'], a, ix.reshape(-1, 3)[:, ::-1]))
    return o
# prendas: 1 camiseta (color 1), 2 pantalón (color 2), 3 zapatilla, 4 suela, 5..: colores fijos del estilo
def estilo(nombre, k):
    """k: alto relativo del cuerpo (las medidas son las del hombre)"""
    manga = dict(short=.40, corta=.40, larga=.71, tirantes=.185, traje=.71, camarero=.71, policia=.40, vestido=.30)[nombre]; bajo = dict(short=.50, vestido=.58).get(nombre, .085)
    def f(x, y, z):
        x, y, z = x/k, y/k, z/k; ay = np.abs(y); e = np.zeros(x.shape, int)
        ancho, pico = (.10, .11) if nombre in ('tirantes', 'vestido') else (.072, .05)      # el cuello: lo que queda sin tela alrededor de la nuca, con algo de pico por delante
        piel = (ay < ancho) & (z > 1.485-np.where(x > 0, pico*np.clip(1-ay/ancho, 0, 1), 0)) | (z > 1.60)
        cint = 1.0 if nombre != 'vestido' else bajo+.0
        e[(z >= cint) & (ay < manga) & ~piel] = 1
        e[(z < cint) & (z >= bajo) & (ay < .36)] = 2
        if nombre == 'vestido': e[(z < 1.0) & (z >= bajo) & (ay < .36)] = 1
        if nombre in ('traje', 'camarero'):                     # camisa blanca en pico y corbata o pajarita
            pico = (x > 0) & (z > 1.12) & (ay < (z-1.12)*.26) & (z < 1.56); e[pico] = 5; e[pico & (ay < .017+(nombre == 'camarero')*.03*(z > 1.44)) & ((nombre == 'traje') | (z > 1.44))] = 6
            if nombre == 'camarero': e[(e == 1) & (ay > .21)] = 5                                               # chaleco: las mangas son de la camisa
        if nombre == 'policia': e[(e == 1) & (z > 1.0) & (z < 1.035)] = 7                                        # cinturón
        e[z < .085] = 3; e[z < .022] = 4
        return e
    return f
FIJO = {5: (.93, .93, .93), 6: (.55, .08, .10), 7: (.07, .07, .08)}
FUENTE = ImageFont.truetype(os.path.join(AQUI, '..', 'Candela', 'font', 'baloo2-bold.ttf'), 60)
ROT = Image.new('L', (360, 80), 0); ImageDraw.Draw(ROT).text((180, 34), 'POLICÍA', 255, FUENTE, 'mm'); ROT = np.asarray(ROT)/255.
def viste(hueco, cuerpo, tri, k, est, fijos=None, short=False):
    """pinta la ropa en el hueco del atlas. cuerpo: vértices; tri: índices; fijos: (color camiseta, color pantalón) si no los pone cada persona"""
    x0h, y0h = hueco; S = HUECO; etq = np.zeros((S, S), 'u1'); pos = np.zeros((S, S, 3), 'f4'); f = estilo(est, k); fs = estilo('short', k) if short else None
    for t3 in tri:
        tr = cuerpo[t3]; u = tr['uv']*S; a0, b0 = np.maximum(np.floor(u.min(0)).astype(int)-1, 0); a1, b1 = np.minimum(np.ceil(u.max(0)).astype(int)+1, S-1)
        d = (u[1, 1]-u[2, 1])*(u[0, 0]-u[2, 0])+(u[2, 0]-u[1, 0])*(u[0, 1]-u[2, 1])
        if abs(d) < 1e-9 or a1 < a0 or b1 < b0: continue
        gx, gy = np.meshgrid(np.arange(a0, a1+1)+.5, np.arange(b0, b1+1)+.5); l0 = ((u[1, 1]-u[2, 1])*(gx-u[2, 0])+(u[2, 0]-u[1, 0])*(gy-u[2, 1]))/d; l1 = ((u[2, 1]-u[0, 1])*(gx-u[2, 0])+(u[0, 0]-u[2, 0])*(gy-u[2, 1]))/d; l2 = 1-l0-l1
        mg = -.9/np.sqrt(abs(d))-.02; m = (l0 >= mg) & (l1 >= mg) & (l2 >= mg); p = l0[..., None]*tr['p'][0]+l1[..., None]*tr['p'][1]+l2[..., None]*tr['p'][2]
        e = f(p[..., 0], p[..., 1], p[..., 2])
        if short: es = fs(p[..., 0], p[..., 1], p[..., 2]); e = np.where((e == 2) & (es != 2), 0, e)
        etq[b0:b1+1, a0:a1+1][m] = e[m]+1; pos[b0:b1+1, a0:a1+1][m] = p[m]
    A = np.asarray(ATLAS.crop((x0h, y0h, x0h+S, y0h+S))).astype('f4')/255; lum = A.mean(2); som = np.clip(lum/max(.001, np.median(lum[etq > 0])), .6, 1.2); O = A.copy(); M = np.zeros((S, S, 4), 'u1'); gris = np.clip(.60+.22*som, 0, 1)
    for e, canal in ((2, 0), (3, 1)):
        v = etq == e
        if fijos: O[v] = gris[v, None]*np.array(fijos[canal])
        else: O[v] = gris[v, None]; M[v, canal] = 255
    v = etq == 4; O[v] = (.86*som[v])[:, None]*np.ones(3); O[etq == 5] = (.16, .16, .17)
    for e, c in FIJO.items(): v = etq == e+1; O[v] = gris[v, None]*np.array(c)/.82
    z = pos[..., 2]/k
    for z0 in (1.0, .085, .50 if short else -1, .58 if est == 'vestido' else -1): v = (np.abs(z-z0) < .010) & (etq > 1) & (etq < 5); O[v] *= .80
    if est == 'policia':                                        # POLICÍA en la espalda y en el pecho, y una raya blanca en la manga
        y, zz, x = pos[..., 1]/k, z, pos[..., 0]/k
        for atras, (ancho, zc) in ((True, (.30, 1.36)), (False, (.13, 1.37))):
            alto_r = ancho*80/360; uu = (y*(-1 if atras else 1)+ancho/2)/ancho; vv = (zc+alto_r/2-zz)/alto_r; ok = (etq == 2) & ((x < -.02) if atras else (x > .04)) & (uu > 0) & (uu < 1) & (vv > 0) & (vv < 1)
            if not atras: uu = uu*.5+.25+0*uu; ok &= (y < -.02)
            r = ROT[np.clip((vv*79).astype(int), 0, 79), np.clip((uu*359).astype(int), 0, 359)]*ok; O = O*(1-r[..., None])+r[..., None]*.95
    ATLAS.paste(Image.fromarray((np.clip(O, 0, 1)*255).astype('u1')), (x0h, y0h)); MASC[y0h:y0h+S, x0h:x0h+S] = M
NAVY = ((.10, .15, .36), (.08, .11, .26))
#        cuerpo, piel,   peinados,                 estilo,     short, colores fijos, escala
TIPOS = dict(heroe=('h', 'Ligh', ['Hair_SimpleParted'], 'corta', False, None, 1.0), chico=('h', 'Dark', ['Hair_Buzzed'], 'corta', True, None, .97), senor=('h', 'Ligh', ['Hair_Buzzed', 'Hair_Beard'], 'larga', False, None, 1.0),
             traje=('h', 'Ligh', ['Hair_SimpleParted'], 'traje', False, None, 1.01), camarero=('h', 'Dark', ['Hair_SimpleParted'], 'camarero', False, ((.10, .10, .11), (.09, .09, .10)), 1.0),
             turista=('h', 'Ligh', ['Hair_Buzzed'], 'corta', True, None, 1.0), guardia=('h', 'Ligh', ['Hair_Buzzed'], 'policia', False, NAVY, 1.02), mujer=('m', 'Light_BaseColor', ['Hair_Long'], 'corta', False, None, 1.0),
             vestido=('m', 'Dark_BaseColor', ['Hair_Buns'], 'vestido', False, None, 1.0), abuela=('m', 'Light_BaseColor', ['Hair_Buns'], 'larga', False, None, .94), rizos=('m', 'Dark_BaseColor', ['Hair_Long'], 'larga', False, None, .98),
             corredora=('m', 'Light_BaseColor', ['Hair_BuzzedFemale'], 'tirantes', True, None, 1.0))
if __name__ == '__main__':
    e = Esqueleto(); F = {'h': 'Superhero_Male', 'm': 'Superhero_Female'}; CU = {c: Cuerpo(T+f+'_FullBody.gltf') for c, f in F.items()}; IDX = {c: anima(e, cu, c) for c, cu in CU.items()}
    PA = {c: partes(T+f+'_FullBody.gltf') for c, f in F.items()}; lua = ['-- Lo genera cuerpos.py.  Por cuerpo (h hombre, m mujer): animación = {primera pose, cuántas, en bucle, m/s a los que avanza}', 'return {fps = %d, huesos = %d,' % (FPS, len(HUESOS))]
    for c in 'hm': lua.append('  %s = {%s},' % (c, ', '.join('%s = {%d, %d, %s, %.3f}' % (n, a, b, 'true' if bu else 'false', v) for n, (a, b, bu, v) in IDX[c].items())))
    lua.append('  tipo = {')
    for i, (n, (c, piel, pelos, est, short, fijos, esc)) in enumerate(TIPOS.items()):
        hueco = ((i % 6)*HUECO, (i//6)*HUECO); cu = CU[c]; pega(TX+'T_%s_%s.png' % (F[c], piel), hueco+(HUECO, HUECO)); ms = []; ixs = []; nv = 0
        alto = PA[c][-1][1]['p'][:, 2].max()/1.81
        for mat_, a, ix in PA[c]+[x for p in pelos for x in partes(PELOS+p+'.gltf', cu)]:
            a = a.copy(); caja = OJO if mat_ == 'MI_Eyes' else PELO[mat_] if mat_ in PELO else hueco+(HUECO, HUECO)
            if caja[:2] == hueco: viste(hueco, a, ix, alto, est, fijos, short)
            a['uv'] = (np.array(caja[:2])+a['uv']*(np.array(caja[2:])-1)+.5)/np.array(ATLAS.size); ms.append(a); ixs.append(ix.ravel()+nv); nv += len(a)
        m = np.concatenate(ms); m.tofile(D+'/m_%s.bin' % n); ii = np.concatenate(ixs); assert nv < 65536; ii.astype('<u2').tofile(D+'/m_%s.idx' % n); lua.append("    %s = {cuerpo = '%s', e = %.2f}," % (n, c, esc)); print(n, len(m), 'vértices', len(ii)//3, 'triángulos')
    lua += ['  },', '}']; open(os.path.join(AQUI, '..', 'Candela', 'anim.lua'), 'w').write('\n'.join(lua)+'\n')
    ATLAS.save(D+'/gente.jpg', quality=90); Image.fromarray(MASC).save(D+'/mascara.png')
