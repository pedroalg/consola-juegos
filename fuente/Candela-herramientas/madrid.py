"""Candela, Madrid de verdad: la ciudad sale del plano real (Overture Maps: edificios, calles, parques y agua), no de una cuadrícula.
Genera ../Candela/datos/ciudad.bin, hojas.bin, suelo_*.bin, luz.png, mapa.png (choques y tipo de suelo, 1 px por metro) y plano.lua.
Los datos se bajan con baja.py a la carpeta DAT. x este, y sur, z arriba, en metros, con el origen en la esquina noroeste.
Las piezas (Trozo, árboles, farolas, atlas) son las de ciudad.py: se ejecuta su primera parte."""
import os, sys, math, numpy as np, pyarrow.parquet as pq, shapely, shapely.ops, mapbox_earcut
from shapely import wkb
from shapely.geometry import box, Point, LineString
from shapely.geometry.polygon import orient
from shapely.strtree import STRtree
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt
AQUI = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(AQUI, 'ciudad.py')).read().split('# Plano ---')[0], globals())
DAT = os.environ.get('DAT', '/mnt/project-files/candela/madrid-plano')
LON0, LAT1, LON1, LAT0 = -3.7160, 40.4215, -3.6915, 40.4110    # del Palacio Real a Cibeles y el Prado; de la Gran Vía a Tirso de Molina
KX, KY = 111320*math.cos(math.radians(40.416)), 110950.
W, H = round((LON1-LON0)*KX), round((LAT1-LAT0)*KY); MAR = 70    # MAR: lo que se dibuja más allá del borde, de decorado
Z = .15; R = np.random.default_rng(21); RT = np.random.default_rng(55)
def aqui(g): return shapely.transform(g, lambda c: np.c_[(c[:, 0]-LON0)*KX, (LAT1-c[:, 1])*KY])
def lee(n): return pq.read_table(f'{DAT}/{n}.parquet').to_pylist()
def polis(g):
    if g.geom_type == 'Polygon': yield g
    elif hasattr(g, 'geoms'):
        for q in g.geoms: yield from polis(q)
JUEGO, TODO = box(0, 0, W, H), box(-MAR, -MAR, W+MAR, H+MAR)
print('plano', W, 'x', H, 'm')

# Calles ------------------------------------------------------------------------------------------
ANCHO = {'motorway': 8, 'trunk': 8, 'primary': 8, 'secondary': 6.5, 'tertiary': 5, 'residential': 3.6, 'unclassified': 3.6, 'living_street': 3.0}   # media calzada
calles, peatonal, a_pie = [], [], []                                       # (línea, media, clase, nombre, sentido, conectores)
for r in lee('segment'):
    if r['subtype'] != 'road': continue
    fl = [f for q in (r['road_flags'] or []) for f in (q.get('values') or [])]
    if 'is_tunnel' in fl or any((q.get('value') or 0) != 0 for q in (r['level_rules'] or [])): continue
    g = aqui(wkb.loads(r['geometry']))
    if not g.intersects(TODO): continue
    c = r['class']; nom = (r['names'] or {}).get('primary')
    if c in ANCHO:
        s = 0
        for q in r['access_restrictions'] or []:
            w = q.get('when') or {}
            if q.get('access_type') == 'denied' and w.get('heading') and not w.get('mode') and not w.get('using'): s = 1 if w['heading'] == 'backward' else -1
        calles.append((g, ANCHO[c], c, nom, s, [(q['connector_id'], q['at']) for q in r['connectors'] or []]))
    elif c == 'pedestrian': peatonal.append(g.buffer(3.2)); a_pie.append((g, 0, 'peatonal', nom, 0, [(q['connector_id'], q['at']) for q in r['connectors'] or []]))
cal_buf = [c[0].buffer(c[1], cap_style='round') for c in calles]; t_cal = STRtree(cal_buf)
print(len(calles), 'tramos de calle', len(peatonal), 'peatonales')

# Suelos: parques, plazas y agua ------------------------------------------------------------------
verde, agua = [], []
for r in lee('land_use'):
    g = aqui(wkb.loads(r['geometry']))
    if not g.intersects(TODO) or g.geom_type not in ('Polygon', 'MultiPolygon'): continue
    if r['class'] in ('park', 'garden', 'grass', 'forest', 'flowerbed', 'meadow', 'village_green', 'recreation_ground', 'playground') or r['subtype'] in ('park', 'grass'): verde.append(g.buffer(0))
    elif r['class'] in ('pedestrian', 'plaza') or r['subtype'] == 'pedestrian': peatonal.append(g.buffer(0))
for r in lee('water'):
    g = aqui(wkb.loads(r['geometry']))
    if g.intersects(TODO) and g.geom_type in ('Polygon', 'MultiPolygon') and g.area > 12: agua.append(g.buffer(0))
t_pea, t_ver = STRtree(peatonal), STRtree(verde)
print(len(verde), 'verdes', len(agua), 'aguas')

# Edificios ---------------------------------------------------------------------------------------
edif = []
for k, r in enumerate(lee('building')):
    g = aqui(wkb.loads(r['geometry']))
    if not g.intersects(TODO): continue
    q = np.random.default_rng(1000+k)
    for p in polis(g.simplify(.45).buffer(0)):
        if p.area < 14 or not TODO.contains(p.centroid): continue
        if r['height']: h = float(r['height'])
        elif r['num_floors']: h = 3.9+3.1*(r['num_floors']-1)
        else: h = 3.9+3.1*int(q.choice([0, 1, 2]) if p.area < 50 else q.choice([3, 4, 4, 5, 5, 5, 6, 6, 7]))
        pisos = int(np.clip(round((h-3.9)/3.1), 0, 12)); edif.append(dict(g=orient(p, 1.), h=3.9+3.1*pisos, pisos=pisos, nombre=(r['names'] or {}).get('primary'), q=q))
t_edi = STRtree([e['g'] for e in edif]); print(len(edif), 'edificios')
def edificio_en(lon, lat):
    p = Point((lon-LON0)*KX, (LAT1-lat)*KY); k = t_edi.query(p, predicate='within'); return edif[k[0]] if len(k) else edif[t_edi.nearest(p)]
# fachadas pintadas enteras (lámina monumentos.png): la Real Casa de Correos, en Sol, y el Palacio Real
edificio_en(-3.70380, 40.41650).update(mon='m0', mh=15., nombre='Real Casa de Correos')
for e in edif:
    if e['nombre'] == 'Palacio Real' and e['g'].area > 3000: e.update(mon='m1', mh=26.)
for e in edif:
    if e.get('mon'): e['h'] = e['mh']; e['pisos'] = 4

# Mallas ------------------------------------------------------------------------------------------
suelo = {k: Trozo() for k in ('asfalto', 'adoquin', 'acera', 'hierba', 'arena', 'plaza', 'paseo', 'marcas', 'calcos', 'medallon')}
def triang(p):                                                 # triángulos (3m, 2) de un polígono con huecos
    an = [np.asarray(p.exterior.coords)[:-1]]+[np.asarray(i.coords)[:-1] for i in p.interiors]; v = np.concatenate(an)
    return v[mapbox_earcut.triangulate_float64(v, np.cumsum([len(a) for a in an]).astype('u4'))]
def tris(T, P, U, cel, col, nor, ao=1.):                       # P (3m, 3); U (3m, 2) de 0 a 1 dentro de la celda del atlas (None: sin textura)
    o = np.zeros(len(P), F); o['p'] = P; o['n'][:, :3] = np.round((np.asarray(nor, float)*.5+.5)*255); o['n'][:, 3] = round(ao*255); o['c'][:, :3] = np.round(np.clip(np.asarray(hexc(col)), 0, 1)*255); o['c'][:, 3] = 255
    if cel is None: o['uv'] = -1
    elif cel == '': o['uv'] = U
    else: i = CEL[cel]; o['uv'] = (np.array([i % 8*256+6, i//8*256+6])+np.clip(U, 0, 1)*244)/ATLAS
    T.v.append(o)
def pon_suelo(tex, g, z, esc, col=(1, 1, 1)):
    for p in polis(g):
        if p.area < .05: continue
        t = triang(p)
        if len(t): tris(suelo[tex], np.c_[t, np.full(len(t), z)], t/esc, '', col, (0, 0, 1))
TESELA = 60
for i in range(-2, (W+2*MAR)//TESELA+2):
    for j in range(-2, (H+2*MAR)//TESELA+2):
        b = box(i*TESELA-MAR, j*TESELA-MAR, (i+1)*TESELA-MAR, (j+1)*TESELA-MAR)
        ca = shapely.union_all([cal_buf[k] for k in t_cal.query(b)]).intersection(b); pe = shapely.union_all([peatonal[k] for k in t_pea.query(b)]).intersection(b).difference(ca); ve = shapely.union_all([verde[k] for k in t_ver.query(b)]).intersection(b).difference(ca).difference(pe)
        pon_suelo('asfalto', ca, 0, 22.); pon_suelo('acera', b.difference(ca).difference(pe).difference(ve), Z, 4.); pon_suelo('plaza', pe, Z, 4.5); pon_suelo('hierba', ve, Z+.01, 8.)
print('suelo hecho')

CAL = ['#ead9b8', '#e2c59c', '#d9a585', '#efe6d2', '#e6d7a6', '#e2d0bd', '#d9d6cc', '#dba890', '#c88466', '#e8e0cf', '#d4b48c', '#f0e2c0', '#e9cfa8', '#dcc7b0']
VENT = [['balcon'], ['balcon'], ['verde', 'balcon'], ['azul'], ['persiana', 'balcon'], ['balcon', 'arco'], ['verde'], ['azul', 'balcon'], ['persiana']]
TOL = ['#c8382c', '#2f7a5a', '#2f6fa8', '#e0962a', '#7a3a6a', '#f4f1ea']
BAJOS = ['tienda', 'cafe', 'tienda2', 'flores', 'pescaderia', 'libros', 'barberia', 'moda', 'heladeria', 'fruteria', 'taberna', 'cierre', 'bajo', 'bajo']
# qué hay al otro lado de cada pared: otro edificio (medianera) o la calle
def vecinos(e):
    P = np.asarray(e['g'].exterior.coords); a, b = P[:-1], P[1:]; d = b-a; L = np.hypot(d[:, 0], d[:, 1]); nor = np.c_[d[:, 1], -d[:, 0]]/np.maximum(L, 1e-6)[:, None]; m = (a+b)/2+nor*.7
    hv = np.zeros(len(a))
    for i, j in zip(*t_edi.query(shapely.points(m), predicate='within')): hv[i] = max(hv[i], edif[j]['h'])
    return a, b, L, nor, hv
trozos = {}; alt = []; charcoluz = charcoluz; props, aparca, circ = [], [], []
def trozo_de(x, y): return trozos.setdefault((int(x//90), int(y//90)), [])
def techo(T, e):
    """Tejado a dos aguas sobre cualquier planta: se trocea en el sentido de la cumbrera y cada trozo lleva su teja. Devuelve la altura del alero en cada punto"""
    p, h, q = e['g'], e['h'], e['q']; mr = np.asarray(p.minimum_rotated_rectangle.exterior.coords); l0, l1 = mr[1]-mr[0], mr[2]-mr[1]; eje = l0 if np.hypot(*l0) >= np.hypot(*l1) else l1; eje = eje/np.hypot(*eje); per = np.array([-eje[1], eje[0]]); c0 = np.asarray(p.centroid.coords[0])
    M = np.array([eje, per]); loc = shapely.transform(p, lambda c: (c-c0)@M.T); u0, v0, u1, v1 = loc.bounds; medio = (v1-v0)/2; vc = (v0+v1)/2
    plano_ = p.area > 900 and q.random() < .5 or q.random() < .14 or medio < 1.6
    cel = ('grava' if q.random() < .6 else 'baldosa') if plano_ else 'pizarra' if p.area > 2600 or q.random() < .06 else 'teja'; pend = 0 if plano_ else .34; tope = 2.3
    col = '#f2f0ea' if plano_ else '#ffffff' if cel == 'pizarra' else ['#ffffff', '#f6e4d8', '#ecd6c8', '#fff0e2', '#e4d0c4'][q.integers(5)]
    zr = (lambda v: h+np.minimum(pend*(medio-np.abs(v-vc)), tope)) if pend else (lambda v: h+0*v)
    vs = sorted(set([v0, v1]+([vc] if pend else [])+([vc-medio+tope/pend, vc+medio-tope/pend] if pend and medio > tope/pend+.5 else []))); cv = []
    for a, b in zip(vs[:-1], vs[1:]): n = max(1, round((b-a)/5.)); cv += [(a+(b-a)*i/n, a+(b-a)*(i+1)/n) for i in range(n)]
    nu = max(1, round((u1-u0)/5.)); us = np.linspace(u0, u1, nu+1); cu = list(zip(us[:-1], us[1:]))
    cel_ = [(a, c, b, d) for a, b in cu for c, d in cv]; pz = shapely.intersection(loc, shapely.box(*np.array(cel_).T))
    for (a, c, b, d), g in zip(cel_, pz):
        for s in polis(g):
            if s.area < .02: continue
            t = triang(s)
            if not len(t): continue
            vm = (c+d)/2; lado = -1 if vm < vc else 1; inc = pend if pend and abs(vm-vc) > medio-tope/pend-.01 else 0; n2 = per*lado*-inc; nor = np.array([n2[0], n2[1], 1.]); nor /= np.linalg.norm(nor)
            U = np.c_[(t[:, 0]-a)/(b-a), (t[:, 1]-c)/(d-c)] if lado < 0 else np.c_[(b-t[:, 0])/(b-a), (d-t[:, 1])/(d-c)]
            tris(T, np.c_[t@M+c0, zr(t[:, 1])], U, cel, col, nor)
    alt.append((p, h+(min(pend*medio, tope)*.6 if pend else 0)))
    return lambda P: zr((np.asarray(P)-c0)@per)
def edificio(e):
    T = Trozo(); p, h, q = e['g'], e['h'], e['q']; zr = techo(T, e); det = -12 < p.centroid.x < W+12 and -12 < p.centroid.y < H+12; a, b, L, nor, hv = vecinos(e)
    lad = q.random() < .22; col = CAL[q.integers(len(CAL))] if not lad else '#ffffff'; vt = VENT[q.integers(len(VENT))]; bajo = [BAJOS[q.integers(len(BAJOS))] for _ in range(3)]; toldo = TOL[q.integers(len(TOL))]
    hs = [3.9]+[3.1]*e['pisos']; largo = int(np.argmax(np.where(hv < 1, L, 0))); pto = None
    for i in range(len(a)):
        A, B, n3 = a[i], b[i], (nor[i][0], nor[i][1], 0)
        za, zb = float(zr(A)), float(zr(B))
        if max(za, zb) > h+.05 and hv[i] < h+1: T.quad([(*A, za), (*B, zb), (*B, h), (*A, h)], 'pared2', col if not lad else '#b9836a', n3, ao=1.)    # hastial
        if hv[i] >= h-.5: continue
        if e.get('mon') and hv[i] < 1:                        # monumento: la fachada pintada, repetida a lo largo de la pared
            n = max(1, round(L[i]/(h*4.8))) if L[i] > 14 else 0
            for j in range(n): g0, g1 = A+(B-A)*j/n, A+(B-A)*(j+1)/n; T.quad([(*g0, h), (*g1, h), (*g1, 0), (*g0, 0)], e['mon'], '#ffffff', n3, ao=1.)
            if not n: f_ = min(1., L[i]/(h*4.8)); T.quad([(*A, h), (*B, h), (*B, 0), (*A, 0)], e['mon'], '#ffffff', n3, (.02, 0, .02+f_*.3, 1), ao=1.)
            continue
        if hv[i] > 1 or L[i] < 1.5 or not det:                              # medianera, o un quiebro: pared lisa
            T.quad([(*A, h), (*B, h), (*B, hv[i]), (*A, hv[i])], 'pared2', col if not lad else '#b9836a', n3, ao=.9 if hv[i] > 1 else None); continue
        n = max(1, round(L[i]/3.3)); z = 0.
        if i == largo: pto = int(q.integers(n))
        for f, hp in enumerate(hs):
            for j in range(n):
                g0, g1 = A+(B-A)*j/n, A+(B-A)*(j+1)/n
                if f == 0: cel = ('portal2' if q.random() < .5 else 'portal') if (i == largo and j == pto) else bajo[j % 3]
                else: cel = 'ladrillov' if lad else vt[(j+f) % len(vt)] if len(vt) > 1 and vt[1] == 'arco' and j % 3 else vt[j % len(vt)] if vt[-1] != 'arco' else 'balcon' if j % 3 else 'arco'
                T.quad([(*g0, z+hp), (*g1, z+hp), (*g1, z), (*g0, z)], cel, '#ffffff' if (lad and f) else col if not lad else '#d9c2ae', n3)
                if f == 0 and cel in TIENDAS:
                    w = g1-g0; nn = nor[i]
                    if (j+i) % 2 == 0: o = nn*.10; s0, s1 = g0+w*.06+o, g1-w*.06+o; T.quad([(*s0, 3.85), (*s1, 3.85), (*s1, 3.15), (*s0, 3.15)], 'r%d' % ROT[cel][RT.integers(len(ROT[cel]))], '#ffffff', n3, ao=1.); charcoluz.append((*((g0+g1)/2+nn*1.5), 2.6, .55))
                    elif q.random() < .7: o = nn*1.3; s0, s1 = g0+w*.04, g1-w*.04; T.quad([(*s0, 3.05), (*s1, 3.05), (*(s1+o), 2.5), (*(s0+o), 2.5)], 'toldo', toldo, (*nn*.4, 1), ao=1.); T.quad([(*(s0+o), 2.5), (*(s1+o), 2.5), (*(s1+o), 2.25), (*(s0+o), 2.25)], 'toldo', toldo, n3, ao=.9)
            z += hp
    for r in p.interiors:                                       # patios de luces: paredes lisas
        P = np.asarray(r.coords)
        for A, B in zip(P[:-1], P[1:]): d = B-A; l = np.hypot(*d); T.quad([(*A, h), (*B, h), (*B, 0), (*A, 0)], 'pared2', '#cfc6b6', (d[1]/max(l, 1e-6), -d[0]/max(l, 1e-6), 0), ao=.75)
    x0, y0, x1, y1 = p.bounds; c = p.centroid; trozo_de(c.x, c.y).append((T, (x0, y0, x1, y1, h+2.5)))
for k, e in enumerate(edif):
    edificio(e)
    if k % 1000 == 999: print(k+1, 'edificios levantados', flush=True)
for g in agua:                                                  # estanques y fuentes: brocal de piedra y agua
    for p in polis(g):
        if not TODO.contains(p.centroid): continue
        T = Trozo(); t = triang(p); tris(T, np.c_[t, np.full(len(t), Z+.3)], None, None, '#2a7186', (0, 0, 1)); P = np.asarray(orient(p, 1.).exterior.coords)
        for A, B in zip(P[:-1], P[1:]): d = B-A; l = max(np.hypot(*d), 1e-6); T.quad([(*A, Z+.42), (*B, Z+.42), (*B, 0), (*A, 0)], 'piedra', '#e6dfcc', (d[1]/l, -d[0]/l, 0), ao=1.)
        x0, y0, x1, y1 = p.bounds; trozo_de(p.centroid.x, p.centroid.y).append((T, None)); alt.append((p, .4))

# Atracos: la puerta va en una fachada de verdad que mire al sur (se ve desde la cámara) y el interior, fuera del plano, al este
rects, sueltos, cajas, DENTRO, interiores, puertas = [], {}, [], set(), [], []
exec('def interior'+open(os.path.join(AQUI, 'ciudad.py')).read().split('def interior')[1].split("for n_, t in enumerate(('super'")[0], globals())
def puerta_en(tipo, color, lon=None, lat=None, nombre=None):
    p = np.array([(lon-LON0)*KX, (LAT1-lat)*KY]) if lon else None; mejor = None
    for e in edif:
        if nombre and e['nombre'] != nombre or not nombre and e['g'].distance(Point(p)) > 45 or e.get('mon'): continue
        a, b, L, nor, hv = vecinos(e)
        for i in range(len(a)):
            m = (a[i]+b[i])/2
            if hv[i] < 1 and L[i] >= 7 and nor[i][1] > .92 and libre(*(m+nor[i]*2.2), .8) and 20 < m[0] < W-20 and 20 < m[1] < H-20:
                d = -L[i] if nombre else np.hypot(*(m-p))
                if mejor is None or d < mejor[0]: mejor = (d, m, nor[i])
    _, m, n = mejor; NOR['X'] = (0., 1., 0.); puerta(tipo, m[0], m[1]+.05, 'X', color); print('puerta', tipo, m.round(), n.round(2))
for n_, t in enumerate(('super', 'joyeria', 'banco')): interior(t, W+MAR+60, 14+46*n_)

# Mapa de choques y de suelo: 3 px por metro para medir, 1 px por metro para guardar ---------------------
E3 = 3
def pinta(geoms, val, im, e, ox=0, oy=0, hueco=None):
    d = ImageDraw.Draw(im)
    for g in geoms:
        for p in polis(g):
            d.polygon([((x-ox)*e, (y-oy)*e) for x, y in p.exterior.coords], fill=val)
            for i in p.interiors:
                if hueco is not None: d.polygon([((x-ox)*e, (y-oy)*e) for x, y in i.coords], fill=hueco)
im = Image.new('L', (W*E3, H*E3), 0); pinta([e['g'] for e in edif]+agua, 255, im, E3, hueco=255)      # los patios también son macizos: no se entra
duro = np.asarray(im) > 0; duro[:2] = duro[-2:] = True; duro[:, :2] = duro[:, -2:] = True
sdf = (distance_transform_edt(~duro)-distance_transform_edt(duro))/E3; sdf1 = sdf[1::3, 1::3]
im = Image.new('L', (W, H), 0); pinta(verde, 150, im, 1); pinta(peatonal, 100, im, 1); pinta(cal_buf, 255, im, 1); tipo = np.asarray(im).copy()
Image.fromarray(np.stack([np.clip(128+sdf1*14, 0, 255).round().astype('u1'), tipo, np.zeros_like(tipo)], 2)).save(f'{D}/mapa.png')
def libre(x, y, r=1.):
    i, j = int(x), int(y); return 0 <= i < W and 0 <= j < H and sdf1[j, i] > r
def tipo_en(x, y):
    i, j = int(x), int(y); return tipo[j, i] if 0 <= i < W and 0 <= j < H else 0

puerta_en('super', '#2f8f5a', nombre='El Corte Inglés'); puerta_en('joyeria', '#8e2434', -3.7015, 40.4168); puerta_en('banco', '#2f5f8f', nombre='Banco de España')
for k in sorted(sueltos): trozos[('x', k)] = [(sueltos[k][0][0], None)]

# La red de calles para el tráfico: nudos (conectores) y tramos entre ellos ----------------------------
nudos, tramos, nombres = {}, [], {}
def nudo(cid, x, y):
    if cid not in nudos: nudos[cid] = [len(nudos)+1, x, y]
    return nudos[cid][0]
CAMPO = box(6, 6, W-6, H-6)
for g, media, clase, nom, sentido, con in calles+a_pie:
    con = sorted(con, key=lambda c: c[1]); Lg = g.length
    for (c0, a0), (c1, a1) in zip(con[:-1], con[1:]):
        if a1-a0 < 1e-6: continue
        s = shapely.ops.substring(g, a0*Lg, a1*Lg)
        if s.geom_type != 'LineString' or s.length < 2 or not CAMPO.contains(s): continue
        P = np.asarray(s.simplify(.3).coords)
        if sentido < 0: P = P[::-1]; c0, c1 = c1, c0
        ni = nombres.setdefault(nom, len(nombres)+1) if nom else 0
        tramos.append((nudo(c0, *P[0]), nudo(c1, *P[-1]), media, 1 if sentido else 0, ni, clase, P))
print(len(nudos), 'nudos', len(tramos), 'tramos', sum(1 for t in tramos if t[3]), 'de sentido único')

# Árboles, farolas, rayas y coches aparcados a lo largo de las calles ---------------------------------
sombra_arboles = []
def calco(n, x, y, z, a=0., e=1., col=(1, 1, 1), alfa=1.):
    CAL_ = {n: i for i, n in enumerate('pozo tapa rejilla alcorque aceite grietas parche charco hojas petalos flecha bici rojas lavanda matas arena'.split())}
    i = CAL_[n]; ex, ey = np.broadcast_to(e, 2)/2; c, q = np.cos(a), np.sin(a); P = [(x+px*ex*c-py*ey*q, y+px*ex*q+py*ey*c, z) for px, py in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    s = suelo['calcos']; s.quad(P, None, col, (0, 0, 1), ao=1.); s.v[-1]['c'][:, 3] = int(255*alfa); s.v[-1]['uv'] = ((np.array([i % 4, i//4])+np.array([(0, 0), (1, 0), (1, 1), (0, 1)])*.976+.012)/4)[[0, 1, 2, 0, 2, 3]]
def arbol_en(x, y, e=1., alc=True):
    if alc: calco('alcorque', x, y, Z+.015, 0, 1.55)
    k = R.integers(5); t = Trozo(); t.pon(AR[k], x, y, Z, R.uniform(0, 6.3), e*R.uniform(.9, 1.15)); circ.append((x, y, .32)); sombra_arboles.append((x, y, 1.9*e, 4.2*e, 2.0*e)); trozo_de(x, y).append((t, (x-2, y-2, x+2, y+2, 4.8*e)))
def farola_en(x, y, a):
    t = Trozo(); t.pon(FA, x, y, Z, a); circ.append((x, y, .14)); trozo_de(x, y).append((t, (x-2, y-2, x+2, y+2, 5.6)))
def raya(P0, P1, ancho, col):
    d = P1-P0; l = np.hypot(*d); n = np.array([-d[1], d[0]])/l*ancho/2; s = suelo['marcas']; Q = [(*(P0+n), .012), (*(P1+n), .012), (*(P1-n), .012), (*(P0-n), .012)]; s.quad(Q, None, col, (0, 0, 1), ao=1.); s.v[-1]['uv'] = np.asarray(Q)[[0, 1, 2, 0, 2, 3], :2]/4.
for a, b, media, unico, ni, clase, P in tramos:
    if clase == 'peatonal': continue
    ls = LineString(P); Lg = ls.length; grande = media >= 5
    def en(s, lado):                                           # punto a s metros del principio y a `lado` metros a la derecha del sentido de marcha
        p = ls.interpolate(s); q = ls.interpolate(min(Lg, s+.5)) if s < Lg-.5 else p; p0 = ls.interpolate(max(0, s-.5)); d = np.array([q.x-p0.x, q.y-p0.y]); d /= max(np.hypot(*d), 1e-6)
        return np.array([p.x-d[1]*lado, p.y+d[0]*lado]), math.atan2(d[1], d[0])
    if not unico and media >= 5:                                # raya partida en el centro
        for s in np.arange(4, Lg-5, 6.): p0, _ = en(s, 0); p1, _ = en(s+2.4, 0); raya(p0, p1, .16, (.93, .74, .24))
    for sd in (-1, 1):
        if grande:
            for s in np.arange(9+R.uniform(0, 4), Lg-8, 17.):
                p, an = en(s, sd*(media+1.9))
                if libre(*p, 2.2) and tipo_en(*p) != 255 and R.random() < .8: arbol_en(*p, .8)
        for s in np.arange(6+(0 if sd > 0 else 20), Lg-5, 40.) if (grande or sd > 0) else []:
            p, an = en(s, sd*(media+.75))
            if libre(*p, .6) and tipo_en(*p) != 255: farola_en(*p, an-sd*math.pi/2)
        if (unico and media >= 3.6 and sd > 0 or media >= 6.5) and Lg > 22:  # aparcados junto al bordillo
            for s in np.arange(9, Lg-9, 5.6):
                p, an = en(s, sd*(media-1.15))
                if R.random() < .34 and libre(*p, 1.5): aparca.append((p[0], p[1], an if sd > 0 else an+math.pi))
# semáforos: el poste, donde ciudad.lua pone las luces (mismas cuentas que allí)
porn = {}
for t in [t for t in tramos if t[5] != 'peatonal']: porn.setdefault(t[0], []).append(t); porn.setdefault(t[1], []).append(t)
for nn, ts in porn.items():
    if len(ts) < 3 or max({'primary': 3, 'trunk': 3, 'motorway': 3, 'secondary': 2, 'tertiary': 2}.get(t[5], 1) for t in ts) < 2: continue
    for a, b, media, unico, ni, clase, P in ts:
        ls = LineString(P); Lg = ls.length; llega = 1 if b == nn else (-1 if not unico and a == nn else 0)
        if not llega or Lg <= 16: continue
        rec = min(Lg*.34, max(media, 4.5)+2.5); s = Lg-rec if llega > 0 else rec; p = ls.interpolate(s); q = ls.interpolate(min(Lg, s+.3)); p0 = ls.interpolate(max(0, s-.3)); d = np.array([q.x-p0.x, q.y-p0.y]); d = d/max(np.hypot(*d), 1e-6)*llega; m = media+.9
        x, y = p.x-d[1]*m, p.y+d[0]*m; t_ = Trozo(); t_.pon(SE, x, y, Z, math.atan2(d[1], d[0])); circ.append((x, y, .15)); trozo_de(x, y).append((t_, (x-1, y-1, x+1, y+1, 4.5)))
for g in verde:                                                 # arbolado de parques y jardines
    for p in polis(g):
        x0, y0, x1, y1 = p.bounds
        for _ in range(int(min(p.area/120, 90))):
            x, y = R.uniform(x0, x1), R.uniform(y0, y1)
            if libre(x, y, 1.5) and tipo_en(x, y) == 150 and -MAR < x < W+MAR: arbol_en(x, y, R.uniform(.9, 1.3), False)
print(len(sombra_arboles), 'árboles', len(focos), 'farolas', len(aparca), 'aparcados')

# Luz: sombra y oclusión del suelo, y sol en cada vértice --------------------------------------------
E = 1.5; OX, OY, LW, LH = -MAR, -MAR, W+2*MAR, H+2*MAR; nx, ny = int(LW*E), int(LH*E); im = Image.new('F', (nx, ny), 0.); d = ImageDraw.Draw(im)
for p, h in sorted(alt, key=lambda q: q[1]):
    d.polygon([((x-OX)*E, (y-OY)*E) for x, y in p.exterior.coords], fill=float(h))
    for i in p.interiors: d.polygon([((x-OX)*E, (y-OY)*E) for x, y in i.coords], fill=0.)
Hm = np.asarray(im).copy(); xx = OX+(np.arange(nx)+.5)/E; yy = OY+(np.arange(ny)+.5)/E
def ran(a, b, o, n): return max(0, int(round((a-o)*E))), min(n, int(round((b-o)*E)))
def tapado(px, py, pz):
    k = np.zeros(px.shape, bool)
    for s in np.arange(.5, 48, .6):
        qx, qy, qz = px+SOL[0]/SOL[2]*s, py+SOL[1]/SOL[2]*s, pz+s; i = np.clip(((qx-OX)*E).astype(int), 0, nx-1); j = np.clip(((qy-OY)*E).astype(int), 0, ny-1); k |= Hm[j, i] > qz
    return k
gx, gy = np.meshgrid(xx, yy); som = np.where(tapado(gx, gy, np.zeros_like(gx)), 0., 1.); del gx, gy
for (x, y, r, z, z0) in sombra_arboles:
    cx, cy = x-SOL[0]/SOL[2]*(z-.8), y-SOL[1]/SOL[2]*(z-.8); a, b = ran(cx-r*1.7, cx+r*1.7, OX, nx); c, d_ = ran(cy-r*1.7, cy+r*1.7, OY, ny)
    if b <= a or d_ <= c: continue
    X_, Y_ = np.meshgrid(xx[a:b]-cx, yy[c:d_]-cy); an = np.arctan2(Y_, X_); rr = np.hypot(X_, Y_)/(r*(1.12+.12*np.sin(an*5+x)+.08*np.sin(an*9+y))); som[c:d_, a:b] = np.minimum(som[c:d_, a:b], np.clip((rr-1)*5, .12, 1))
occ = 1-np.clip(gaussian_filter(np.minimum(Hm, 9.), 1.6*E)/9*.62+gaussian_filter((Hm > 1).astype('f4'), .5*E)*.22, 0, .7)
lamp = np.zeros_like(som)
for x, y, rad, f in charcoluz:
    a, b = ran(x-rad*3, x+rad*3, OX, nx); c, d_ = ran(y-rad*3, y+rad*3, OY, ny)
    if b <= a or d_ <= c: continue
    X_, Y_ = np.meshgrid(xx[a:b]-x, yy[c:d_]-y); q = (X_**2+Y_**2)/(rad*1.35)**2; lamp[c:d_, a:b] += .8*f*np.clip((1+q)**-1.9-.02, 0, 1)*(Hm[c:d_, a:b] < 2.6)
lamp = np.maximum(lamp, gaussian_filter(lamp, .5*E)*.9)
Image.fromarray(np.stack([gaussian_filter(som, .55)*255, occ*255, (1-np.exp(-lamp*1.25))*255], 2).round().astype('u1')).save(f'{D}/luz.png'); print('luz', nx, ny)

# Guardar ---------------------------------------------------------------------------------------------
buf, n, L, hbuf, hn = [], 0, [], [], 0
extra = {k: v for k, v in trozos.items() if k[0] == 'x'}
for k, lista in sorted((k, v) for k, v in trozos.items() if k[0] != 'x')+sorted(extra.items(), key=lambda q: q[0][1]):
    P = []; x0 = y0 = 1e9; x1 = y1 = -1e9; fijo = Trozo(); sueltos_ = []
    for t, bb in lista:
        if bb is None: fijo.v += t.v                               # cada edificio es una pieza suelta: se abre un hueco en él si tapa al jugador
        else: sueltos_.append((t, bb))
        if bb: x0, y0, x1, y1 = min(x0, bb[0]), min(y0, bb[1]), max(x1, bb[2]), max(y1, bb[3])
    if k[0] == 'x': x0, y0, x1, y1 = rects[k[1]]
    elif x0 > x1: x0, y0, x1, y1 = k[0]*90, k[1]*90, k[0]*90+90, k[1]*90+90
    for t, bb in [(fijo, None)]+sueltos_:
        v = t.fin()
        if not len(v): continue
        nn = v['n'][:, :3]/127.5-1; s = ~tapado(v['p'][:, 0]+nn[:, 0]*.45, v['p'][:, 1]+nn[:, 1]*.45, v['p'][:, 2]+.12+.3*nn[:, 2]); v['c'][:, 3] = np.where(s, 255, 20)
        Hh = None
        if t.h:
            w = np.concatenate(t.h); nn = w['n'][:, :3]/127.5-1; w['c'][:, 3] = np.where(~tapado(w['p'][:, 0]+nn[:, 0]*.6, w['p'][:, 1]+nn[:, 1]*.6, w['p'][:, 2]+.3), 255, 20); Hh = (hn, len(w)); hbuf.append(w); hn += len(w)
        P.append((n, len(v), bb, Hh)); buf.append(v); n += len(v)
    L.append(((x0, y0, x1, y1), P, k[0] == 'x' and k[1] in DENTRO))
np.concatenate(buf).tofile(f'{D}/ciudad.bin'); np.concatenate(hbuf).tofile(f'{D}/hojas.bin'); f2 = lambda v: f'{v:.2f}'.rstrip('0').rstrip('.')
for k, t in suelo.items():
    v = t.fin()
    if len(v): nn = v['n'][:, :3]/127.5-1; v['c'][:, 3] = np.where(v['c'][:, 3] < 255, v['c'][:, 3], 255)
    if not len(v): v = np.zeros(3, F)                           # capa vacía: un triángulo sin área, que LÖVE no admite mallas vacías
    v.tofile(f'{D}/suelo_{k}.bin'); print('suelo', k, len(v)//3)
ZONAS = [('Palacio Real', -3.7142, 40.4180), ('Ópera', -3.7095, 40.4180), ('Plaza Mayor', -3.7074, 40.4155), ('Puerta del Sol', -3.7035, 40.4169), ('Callao', -3.7059, 40.4200), ('Gran Vía', -3.7010, 40.4200), ('Barrio de las Letras', -3.6985, 40.4145),
         ('Cibeles', -3.6935, 40.4190), ('Paseo del Prado', -3.6935, 40.4150), ('La Latina', -3.7105, 40.4125), ('Tirso de Molina', -3.7045, 40.4125), ('Sevilla', -3.6990, 40.4180), ('Santo Domingo', -3.7090, 40.4205), ('Las Vistillas', -3.7140, 40.4130), ('Lavapiés', -3.7010, 40.4118)]
o = ['-- Generado por madrid.py: no editar a mano', 'return {', f'ancho={W}, alto={H}, bordillo={Z}, costa=99999, playa=-999, lim={{{-MAR},{-MAR},{W+MAR},{H+MAR}}},', f'sol={{{",".join(f"{v:.4f}" for v in SOL)}}}, luz={{{OX},{OY},{LW},{LH}}},']
o.append('zonas={'+','.join('{"%s",%d,%d}' % (nm, (lo-LON0)*KX, (LAT1-la)*KY) for nm, lo, la in ZONAS)+'},')
o.append('nombres={'+','.join('"%s"' % nm.replace('"', '') for nm, _ in sorted(nombres.items(), key=lambda q: q[1]))+'},')
o.append('nudos={'+','.join('{%s,%s}' % (f2(x), f2(y)) for _, x, y in sorted(nudos.values()))+'},')
o.append('tramos={'); o += ['{%d,%d,%s,%d,%d,%d,{%s}},' % (a, b, f2(m), u_, ni, {'primary': 3, 'trunk': 3, 'motorway': 3, 'secondary': 2, 'tertiary': 2, 'peatonal': 0}.get(cl, 1), ','.join(f2(v) for v in P.ravel())) for a, b, m, u_, ni, cl, P in tramos]; o.append('},')
o.append('manzanas={')
for r, P, den in L: o.append('{r={'+','.join(map(f2, r))+'},'+('dentro=true,' if den else '')+'p={'+','.join('{%d,%d%s%s}' % (a, c, ','+','.join(map(f2, b)) if b else '', ',h={%d,%d}' % h if h else '') for a, c, b, h in P)+'}},')
o.append('},'); o.append('cajas={'+','.join('{'+','.join(map(f2, c))+'}' for c in cajas)+'},'); o.append('circulos={'+','.join('{'+','.join(map(f2, c))+'}' for c in circ)+'},')
o.append('interiores={'+','.join('{"%s",%s,%s}' % (t, f2(a), f2(b)) for t, a, b in interiores)+'}, puertas={'+','.join('{"%s",%s,%s,%s,%s}' % (t, f2(a), f2(b), f2(c), f2(d)) for t, a, b, c, d in puertas)+'},'); o.append('aparcados={'+','.join('{'+','.join(map(f2, c))+'}' for c in aparca)+'},'); o.append('cosas={},')
o.append('edificios={'+','.join('{"%s",%d,%d}' % (e['nombre'].replace('"', ''), e['g'].centroid.x, e['g'].centroid.y) for e in edif if e['nombre'] and e['g'].area > 700 and JUEGO.contains(e['g'].centroid))+'},')
sx, sy = (-3.70357-LON0)*KX, (LAT1-40.41690)*KY                # el punto de salida: la Puerta del Sol
sx, sy = min(((sx+dx, sy+dy) for dx in range(-30, 31, 3) for dy in range(-30, 31, 3)), key=lambda q: (not (libre(q[0], q[1], 5) and libre(q[0]+5, q[1]+2.7, 3) and libre(q[0]-7, q[1]+2.7, 3)), (q[0]-sx)**2+(q[1]-sy)**2))
o.append('inicio={%d,%d},' % (sx, sy))
COL = {0: (204, 194, 168), 255: (247, 245, 237), 100: (226, 219, 200), 150: (158, 194, 128)}; mini = np.zeros((H, W, 3), 'u1')
for v, c in COL.items(): mini[tipo == v] = c
mini[sdf1 < 0] = (168, 153, 133); im = Image.fromarray(mini); pinta(agua, (77, 158, 189), im, 1); im.save(f'{D}/minimapa.png')
SITIOS = dict(taxi=(-3.7038, 40.4172), reparto=(-3.7090, 40.4152), carrera=(-3.7058, 40.4200), fuga=(-3.7010, 40.4147), bus=(-3.6935, 40.4188), taller1=(-3.7100, 40.4122), taller2=(-3.7095, 40.4188), taller3=(-3.6990, 40.4180), taller4=(-3.6993, 40.4125))
o.append('sitios={'+','.join('%s={%d,%d}' % (k, (lo-LON0)*KX, (LAT1-la)*KY) for k, (lo, la) in SITIOS.items())+'},')
o.append('fuente={%d,%d},' % (W/2, H/2)); o.append('focos={'+','.join('{%s,%s,%s}' % (f2(x), f2(y), f2(z)) for x, y, z in focos)+'}}')
open(f'{D}/plano.lua', 'w').write('\n'.join(o)+'\n')
print(len(edif), 'edificios', n//3, 'triángulos', round(n*28/1e6, 1), 'MB', len(circ), 'círculos')
