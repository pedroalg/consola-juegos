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
# La Plaza Mayor: se entra por sus arcos (los pasos bajo las casas, que el plano da como túneles) y se anda bajo los soportales
PMC = Point((-3.7074-LON0)*KX, (LAT1-40.4155)*KY); PM = max((p for g in peatonal for p in polis(g) if p.contains(PMC)), key=lambda p: p.area); pasos = []; SOP = 3.4
PMS = PM.simplify(.8); PMO = PMS.buffer(SOP, join_style=2); PMI = PMS.buffer(-.9, join_style=2)
for r in lee('segment'):
    fl = [f for q in (r['road_flags'] or []) for f in (q.get('values') or [])]; nom = (r['names'] or {}).get('primary')
    if r['subtype'] != 'road' or 'is_tunnel' not in fl or r['class'] not in ('pedestrian', 'footway', 'steps') or nom == 'Plaza Mayor': continue
    g = aqui(wkb.loads(r['geometry']))
    if g.intersects(PM.buffer(26)) and g.length < 150: pasos.append(g); peatonal.append(g.buffer(3.2)); a_pie.append((g, 0, 'peatonal', nom, 0, [(q['connector_id'], q['at']) for q in r['connectors'] or []]))
peatonal.append(PMO); CORTE = shapely.union_all([g.buffer(2.4, cap_style='square') for g in pasos]).intersection(PM.buffer(30)); print(len(pasos), 'arcos de la Plaza Mayor')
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
nuevo = []
for e in edif:                                                 # las casas de la Plaza Mayor: todas iguales, con soportal, y abiertas por donde pasan los arcos
    if e['g'].distance(PM) > 30: nuevo.append(e); continue
    for k, p in enumerate(polis(e['g'].difference(CORTE).buffer(0))):
        if p.area < 14: continue
        d = dict(e, g=orient(p, 1.), q=np.random.default_rng(int(p.area*100)+k))
        if p.distance(PM) < 1.5:
            d.update(anillo=True, pisos=3, h=13.2, estf='austrias')
            if e['nombre'] == 'Casa de la Panadería': d.update(pisos=4, h=16.3)
            else: gs = p.difference(PMO).buffer(0); d['gs'] = gs if not gs.is_empty else p
        nuevo.append(d)
edif = nuevo
MONU = {'Palacio de Cibeles': ('cibeles', 'ONSE', 62, 8, 'banco'), 'Banco de España': ('bancoesp', 'EN', 34, 6, 'banco'), 'Edificio Metrópolis': ('metropolis', 'ENSO', 46, 6, 'granvia'), 'Telefónica': ('telefonica', 'SNEO', 86, 12, 'granvia'),
        'Edificio Carrión': ('capitol', 'E', 46, 12, 'granvia'), 'Círculo de Bellas Artes': ('bellasartes', 'NSEO', 58, 9, 'banco'), 'Teatro Real': ('teatroreal', 'OE', 30, 7, 'banco'), 'Palacio del Congreso de los Diputados': ('congreso', 'S', 22, 3, 'banco'),
        'Catedral de la Almudena': ('almudena', 'NS', 68, 7, 'banco'), 'Edificio Villanueva': ('prado', 'OE', 22, 4, 'banco'), 'Mercado de San Miguel': ('sanmiguel', 'NSEO', 9.5, 1, 'banco')}
for n_ in ('Colegiata de San Isidro', 'Parroquia de San Ginés', 'Real Iglesia de San Andrés', 'Basílica Pontificia de San Miguel', 'Parroquia de Santa Cruz', 'Basílica de Jesús de Medinaceli', 'Parroquia San José', 'Real Monasterio de la Encarnación'): MONU[n_] = ('iglesia', '?', 38, 5, 'banco')
monus = []
for n_, m_ in MONU.items():
    c_ = [e for e in edif if e['nombre'] == n_]
    if not c_: print('no está', n_); continue
    e = max(c_, key=lambda e: e['g'].area); e.update(pisos=m_[3], h=3.9+3.1*m_[3], estf=m_[4], icono=m_); monus.append(e)
t_edi = STRtree([e['g'] for e in edif]); print(len(edif), 'edificios')
def edificio_en(lon, lat):
    p = Point((lon-LON0)*KX, (LAT1-lat)*KY); k = t_edi.query(p, predicate='within'); return edif[k[0]] if len(k) else edif[t_edi.nearest(p)]
# fachadas pintadas enteras (lámina monumentos.png): la Real Casa de Correos, en Sol, y el Palacio Real
edificio_en(-3.70380, 40.41650).update(mon='m0', mh=15., nombre='Real Casa de Correos')
for e in edif:
    if e['nombre'] == 'Palacio Real' and e['g'].area > 3000: e.update(mon='m1', mh=26.)
for e in edif:
    if e.get('mon'): e['h'] = e['mh']; e['pisos'] = 4

ATLAS = np.array([4096., 4096.])                               # atlas.png a la izquierda y fachadas.jpg a la derecha (el juego los junta al cargar)
import json
TEX = json.load(open(os.path.join(AQUI, 'madrid_tex.json'))); FACH, MOB = TEX['fachadas'], TEX['mobiliario']
def xy(lon, lat): return np.array([(lon-LON0)*KX, (LAT1-lat)*KY])
AVENIDAS = [LineString([xy(-3.7107, 40.4225), xy(-3.7059, 40.4200), xy(-3.7018, 40.4199), xy(-3.6975, 40.4186)]), LineString([xy(-3.7030, 40.4170), xy(-3.6990, 40.4180), xy(-3.6935, 40.4192)])]
PRADO = LineString([xy(-3.6935, 40.4192), xy(-3.6942, 40.4153), xy(-3.6925, 40.4110)])
OFICIAL = ('Banco', 'Ministerio', 'Congreso', 'Teatro', 'Palacio', 'Real ', 'Museo', 'Ayuntamiento', 'Casa de', 'Iglesia', 'Basílica', 'Catedral', 'Convento', 'Monasterio', 'Parroquia', 'Senado', 'Academia', 'Bolsa', 'Círculo', 'Instituto')
MEDIANERA = dict(austrias='#b8604a', castizo='#e0b25a', salmon='#e09a84', burgues='#b9836a', crema='#e6dcc6', granvia='#d9d6cc', banco='#d4cfc2', bloque='#c48a5c')
def estilo(e):
    """qué tipo de casa toca según el barrio: Austrias junto a la Plaza Mayor, piedra en Gran Vía y Alcalá, bancos en el Prado, corralas al sur..."""
    p, q = e['g'], e['q']; c = p.centroid; x, y = c.x, c.y; nom = e['nombre'] or ''
    if any(k in nom for k in OFICIAL) or p.area > 3200: return 'banco'
    if min(l.distance(p) for l in AVENIDAS) < 30: return 'banco' if p.area > 1400 and q.random() < .5 else 'granvia' if q.random() < .8 else 'crema'
    if PRADO.distance(p) < 60 or x > 1780: R_ = dict(banco=.4, crema=.4, burgues=.2)
    elif x < 900 and y > 470: R_ = dict(austrias=.45, castizo=.2, salmon=.2, crema=.1, burgues=.05)
    elif x < 700: R_ = dict(crema=.4, burgues=.2, castizo=.15, salmon=.15, austrias=.1)
    elif y < 250: R_ = dict(burgues=.3, salmon=.25, castizo=.2, crema=.15, bloque=.1)
    elif y < 650 and x < 1300: R_ = dict(crema=.4, burgues=.25, castizo=.15, salmon=.1, granvia=.1)
    elif y < 900 and x >= 1150: R_ = dict(castizo=.3, salmon=.25, burgues=.25, crema=.15, bloque=.05)
    else: R_ = dict(castizo=.35, salmon=.3, bloque=.15, austrias=.1, burgues=.1)
    return str(q.choice(list(R_), p=np.array(list(R_.values()))/sum(R_.values())))
def fquad(T, P, k, col, n3, v0=0., v1=1., u0=0., u1=1., ao=None):
    T.quad(P, 'pared', col, n3, ao=ao); U = (np.array([2048+k % 8*256+6, k//8*256+6] if k < 128 else [(k-128) % 8*256+6, 3328+(k-128)//8*256+6])+np.array([(u0, v0), (u1, v0), (u1, v1), (u0, v1)])*244)/ATLAS; T.v[-1]['uv'] = U[[0, 1, 2, 0, 2, 3]]
BAJ = TEX["bajos"]; P_SOL = xy(-3.7036, 40.4169); LETRAS = box(*xy(-3.7010, 40.4160), *xy(-3.6945, 40.4122)); terr_c = []
TERR = set('taberna bodega bar churreria cafe bocadillos helados'.split()); UNICOS = set('cine hotel teatro banco almacen'.split())
def comercios(e):
    """qué tiendas y qué portal tocan en esta casa, según la calle: (pesos de cada tienda, portales posibles)"""
    p = e['g']; c = p.centroid; x, y = c.x, c.y
    if e['est'] == 'banco' or e.get('anillo') or e.get('mon'): return None, []
    if min(l.distance(p) for l in AVENIDAS) < 30: return dict(moda=3, almacen=2.5, cine=1, hotel=1.2, cafe=2, joyeria=1.5, perfumeria=1.5, banco=1.2, recuerdos=1.5, bocadillos=2, libros=1, zapateria=2, helados=1, telefonia=1.5, teatro=.8), ['portal3', 'portal3', None]
    if math.hypot(x-P_SOL[0], y-P_SOL[1]) < 300: return dict(moda=3, zapateria=3, recuerdos=3, bocadillos=2, helados=1.5, telefonia=2, joyeria=1.5, perfumeria=1.5, cafe=1.5, libros=1, bar=1.5, churreria=1, alpargateria=1, farmacia=.7, taberna=1), ['portal3', 'portal1', None]
    if x < 900 and y > 470 or LETRAS.contains(c): return dict(taberna=2.5, bodega=1.5, bar=2, churreria=1, ultramarinos=1.5, libreria=1.2, alpargateria=1, merceria=1, barberia=1, farmacia=.7, panaderia=1.2, fruteria=1, cierre=1, ferreteria=.7, recuerdos=.8), ['portal1', 'portal2', None]
    return dict(fruteria=2, panaderia=2, ferreteria=1.5, cierre=2.5, bar=1.8, farmacia=1, barberia=1.5, merceria=1.2, ultramarinos=1.5, telefonia=1, bocadillos=1, libreria=.8, taberna=1, bodega=.7), ['portal1', 'portal2', None, None]
CORRIDO = ('austrias', 'crema', 'granvia', 'banco')            # balcón corrido en el principal; en las demás, un balcón por hueco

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
        cu = shapely.union_all([cal_buf[k] for k in t_cal.query(b.buffer(1))]); ca = cu.intersection(b); pe = shapely.union_all([peatonal[k] for k in t_pea.query(b)]).intersection(b).difference(ca); ve = shapely.union_all([verde[k] for k in t_ver.query(b)]).intersection(b).difference(ca).difference(pe)
        bo = cu.buffer(.24).intersection(b).difference(ca).difference(pe); pon_suelo('asfalto', ca, 0, 22.); pon_suelo('acera', b.difference(ca).difference(pe).difference(ve).difference(bo), Z, 2.8); pon_suelo('plaza', pe, Z, 4.5); pon_suelo('plaza', bo, Z+.004, 1.7, (.70, .70, .70)); pon_suelo('hierba', ve, Z+.01, 8.)      # el bordillo es de granito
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
    if e.get('anillo'): e = dict(e, est='granvia')
    plano_ = not e.get('anillo') and p.area > 900 and q.random() < .5 or q.random() < .14 or medio < 1.6 or e.get('est') == 'bloque'
    cel = ('grava' if q.random() < .6 else 'baldosa') if plano_ else 'pizarra' if p.area > 2600 or q.random() < .06 or e.get('est') in ('granvia', 'banco') else 'teja'; pend = 0 if plano_ else .34; tope = 2.3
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
    T = Trozo(); p, h, q = e['g'], e['h'], e['q']; e['est'] = e.get('estf') or estilo(e); zr = techo(T, e); det = -12 < p.centroid.x < W+12 and -12 < p.centroid.y < H+12; a, b, L, nor, hv = vecinos(e)
    est = e['est']; fa = FACH[est]; col = ['#ffffff', '#f6f2ec', '#ece8e2', '#fff4e6', '#f2eee0', '#e8e4dc'][q.integers(6)]; med = MEDIANERA[est]; np_ = e['pisos']
    hs = [3.9]+[3.1]*np_; largo = int(np.argmax(np.where(hv < 1, L, 0))); pool, por_ = comercios(e); ult = None
    if pool: pool = {**pool, 0: 1.3, 2: 1.3, 3: 1.3}; por_ = por_[int(q.integers(len(por_)))]
    for i in range(len(a)):
        A, B, n3 = a[i], b[i], (nor[i][0], nor[i][1], 0)
        za, zb = float(zr(A)), float(zr(B))
        if max(za, zb) > h+.05 and hv[i] < h+1: T.quad([(*A, za), (*B, zb), (*B, h), (*A, h)], 'pared2', med, n3, ao=1.)    # hastial
        if hv[i] >= h-.5: continue
        if e.get('gs') is not None and PMS.exterior.distance(Point(*(A+B)/2)) < 1.3:      # da a la Plaza Mayor: delante va la fachada pintada y debajo, el soportal
            T.quad([(*A, h), (*B, h), (*B, 3.2), (*A, 3.2)], 'pared2', '#a8402e', n3, ao=1.); continue
        if e.get('mon') and hv[i] < 1:                        # monumento: la fachada pintada, repetida a lo largo de la pared
            n = max(1, round(L[i]/(h*4.8))) if L[i] > 14 else 0
            for j in range(n): g0, g1 = A+(B-A)*j/n, A+(B-A)*(j+1)/n; T.quad([(*g0, h), (*g1, h), (*g1, 0), (*g0, 0)], e['mon'], '#ffffff', n3, ao=1.)
            if not n: f_ = min(1., L[i]/(h*4.8)); T.quad([(*A, h), (*B, h), (*B, 0), (*A, 0)], e['mon'], '#ffffff', n3, (.02, 0, .02+f_*.3, 1), ao=1.)
            continue
        if hv[i] > 1 or L[i] < 1.5 or not det:                              # medianera, o un quiebro: pared lisa
            T.quad([(*A, h), (*B, h), (*B, hv[i]), (*A, hv[i])], 'pared2', med, n3, ao=.9 if hv[i] > 1 else None); continue
        n = max(1, round(L[i]/3.3)); z = 0.; off = (1-int(q.integers(n))) % 4 if i == largo else int(q.integers(4)); portal = False
        for f, hp in enumerate(hs):
            for j in range(n):
                g0, g1 = A+(B-A)*j/n, A+(B-A)*(j+1)/n; c = (j+off) % 4; v0 = 0.; kb = None
                if f == 0:
                    fila = fa['bajo']
                    if c == 1 and i == largo and not portal:
                        portal = True; ult = None
                        if pool and por_: kb = BAJ[por_]
                    else:
                        if c == 1: c = 2 if j % 2 else 0         # un solo portal por casa
                        elif est != 'banco' and (j+i) % 2 == 0: charcoluz.append((*((g0+g1)/2+nor[i]*1.5), 2.6, .5))
                        if pool:                                 # la tienda de este vano: de las de la calle, sin repetir la de al lado
                            ks = [k_ for k_ in pool if k_ != ult]; w_ = np.array([pool[k_] for k_ in ks]); ult = ks[int(q.choice(len(ks), p=w_/w_.sum()))]
                            if isinstance(ult, str):
                                kb = BAJ[ult]
                                if ult in UNICOS: pool.pop(ult)
                                if ult in TERR: terr_c.append(((g0+g1)/2, nor[i], float(np.hypot(*(g1-g0)))))
                            else: c = ult
                elif f == np_: fila = fa['top']
                elif f == 1: fila = fa['pri']
                elif fa['med']: fila = fa['med%d' % ((f-2) % fa['med'])]
                else: fila = fa['top']; v0 = fa['cornisa']
                fquad(T, [(*g0, z+hp), (*g1, z+hp), (*g1, z), (*g0, z)], fila+c if kb is None else kb, col if kb is None else '#ffffff', n3, v0, 1., *((0., 1.) if kb is None else (1., 0.)))       # visto desde la calle, g0 queda a la derecha: los escaparates con letras van al revés para que se lean
                nn = nor[i]
                if f == np_ and np_ > 0:                           # la cornisa vuela medio metro
                    o = nn*.45; cz = hp*fa['cornisa']; fquad(T, [(*(g0+o), z+hp+.04), (*(g1+o), z+hp+.04), (*(g1+o), z+hp-cz), (*(g0+o), z+hp-cz)], fa['top']+c, col, n3, 0, fa['cornisa'], ao=1.)
                elif f >= 1 and v0 == 0 and (f == 1 or (j+f) % 2 == 0):      # balcones con vuelo: se repite delante el trozo de fachada donde está pintada la barandilla
                    o = nn*.42; w = g1-g0; ha = hp*.36
                    if f == 1 and est in CORRIDO: fquad(T, [(*(g0+o), z+ha), (*(g1+o), z+ha), (*(g1+o), z-.1), (*(g0+o), z-.1)], fila+c, col, n3, .64, 1., ao=1.)
                    else: s0, s1 = g0+w*.14, g1-w*.14; fquad(T, [(*(s0+o), z+ha), (*(s1+o), z+ha), (*(s1+o), z-.06), (*(s0+o), z-.06)], fila+c, col, n3, .64, 1., .14, .86, ao=1.); T.quad([(*s0, z+.02), (*s1, z+.02), (*(s1+o), z+.02), (*(s0+o), z+.02)], 'pared2', '#8d8880', (0, 0, 1), ao=.8)
            if f == 1 and est in CORRIDO and np_ > 1: o = nor[i]*.42; T.quad([(*A, z+.02), (*B, z+.02), (*(B+o), z+.02), (*(A+o), z+.02)], 'pared2', '#8d8880', (0, 0, 1), ao=.8)
            if f == np_ and np_ > 0: o = nor[i]*.45; T.quad([(*A, z+hp+.04), (*B, z+hp+.04), (*(B+o), z+hp+.04), (*(A+o), z+hp+.04)], 'pared2', '#b9b2a4', (0, 0, 1), ao=1.)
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
# 0.16: un interior por clase de local, con la pared del fondo y los muebles pintados (las láminas se ponen en madrid_dentro.py)
SALAS = []
def sala(clase, base, x0, y0):
    k = len(rects); m = Trozo(); x1, y1 = x0+14, y0+10; zf = Z+.01
    cel, col, pared, mostr = dict(bar=('tablones', '#a9794f', '#5a3524', '#5b3626'), tienda=('baldosa', '#e6dcc6', '#6f4a2e', '#7a5232'), farmacia=('baldosa', '#f4f4f0', '#e8efe9', '#f2f2ee'), estanco=('tablones', '#96643f', '#6a2a22', '#5e2a20'),
                                 super=('baldosa', '#f2efe8', '#e9e2d0', '#c9ccd1'), joyeria=('tablones', '#8a5a3c', '#5a1f2a', '#3f241b'), sucursal=('hormigon', '#d9dde0', '#aeb6b8', '#3d4a57'), banco=('hormigon', '#e2e0da', '#8f9594', '#2f3a44'))[clase]
    for i in range(7):
        for j in range(5): m.quad([(x0+2*i, y0+2*j, zf), (x0+2*i+2, y0+2*j, zf), (x0+2*i+2, y0+2*j+2, zf), (x0+2*i, y0+2*j+2, zf)], cel, col, n=(0, 0, 1), ao=1.)
    def mueble(a, b, c, d, h, color, z0=None, choca=True):
        m.caja(x0+a, y0+b, Z if z0 is None else Z+z0, x0+c, y0+d, Z+h, color, None, ao=1.)
        if choca: cajas.append((x0+a, y0+b, x0+c, y0+d))
    mueble(-.3, -.3, 14.3, 0, 2.4, pared); mueble(-.3, 0, 0, 10, 1.5, pared); mueble(14, 0, 14.3, 10, 1.5, pared)
    mueble(-.3, 10, 6, 10.3, .6, pared); mueble(8, 10, 14.3, 10.3, .6, pared)
    cajas.extend([(x0+5.7, y1+.3, x0+6, y1+1.4), (x0+8, y1+.3, x0+8.3, y1+1.4), (x0+5.7, y1+1.1, x0+8.3, y1+1.4)])
    m.quad([(x0+6, y1-1.2, zf+.01), (x0+8, y1-1.2, zf+.01), (x0+8, y1+.3, zf+.01), (x0+6, y1+.3, zf+.01)], None, '#2f7d4f', n=(0, 0, 1), ao=1.)   # felpudo de la salida
    a, b, c, d = dict(super=(8.5, 2.3, 12.5, 3.1), joyeria=(3, 2.4, 11, 3.2), banco=(2, 2.6, 12, 3.3))[base]                                  # el mostrador, delante de quien atiende
    mueble(a, b, c, d, 1.05, mostr); mueble(a-.06, b-.06, c+.06, d+.06, 1.1, '#e9e4d8' if clase in ('bar', 'farmacia', 'super', 'banco', 'sucursal') else '#2a1a14', 1.05, False)
    rects.append((x0-1, y0-1, x1+1, y1+2)); sueltos[k] = [(m, None)]; DENTRO.add(k); interiores.append((clase, x0, y0)); SALAS.append((clase, base, x0, y0))
for n_, (c_, b_) in enumerate([('super', 'super'), ('joyeria', 'joyeria'), ('banco', 'banco'), ('bar', 'super'), ('tienda', 'super'), ('farmacia', 'super'), ('estanco', 'super'), ('sucursal', 'banco')]): sala(c_, b_, W+MAR+60+(n_//4)*40, 14+46*(n_ % 4))

# Mapa de choques y de suelo: 3 px por metro para medir, 1 px por metro para guardar ---------------------
E3 = 3
def pinta(geoms, val, im, e, ox=0, oy=0, hueco=None):
    d = ImageDraw.Draw(im)
    for g in geoms:
        for p in polis(g):
            d.polygon([((x-ox)*e, (y-oy)*e) for x, y in p.exterior.coords], fill=val)
            for i in p.interiors:
                if hueco is not None: d.polygon([((x-ox)*e, (y-oy)*e) for x, y in i.coords], fill=hueco)
im = Image.new('L', (W*E3, H*E3), 0); pinta([e.get('gs', e['g']) for e in edif]+agua, 255, im, E3, hueco=255)      # los patios también son macizos: no se entra
duro = np.asarray(im) > 0; duro[:2] = duro[-2:] = True; duro[:, :2] = duro[:, -2:] = True
sdf = (distance_transform_edt(~duro)-distance_transform_edt(duro))/E3; sdf1 = sdf[1::3, 1::3]
im = Image.new('L', (W, H), 0); pinta(verde, 150, im, 1); pinta(peatonal, 100, im, 1); pinta(cal_buf, 255, im, 1); tipo = np.asarray(im).copy()
Image.fromarray(np.stack([np.clip(128+sdf1*14, 0, 255).round().astype('u1'), tipo, np.zeros_like(tipo)], 2)).save(f'{D}/mapa.png')
def libre(x, y, r=1.):
    i, j = int(x), int(y); return 0 <= i < W and 0 <= j < H and sdf1[j, i] > r
def tipo_en(x, y):
    i, j = int(x), int(y); return tipo[j, i] if 0 <= i < W and 0 <= j < H else 0

puerta_en('super', '#2f8f5a', nombre='El Corte Inglés'); puerta_en('joyeria', '#8e2434', -3.7015, 40.4168); puerta_en('banco', '#2f5f8f', nombre='Banco de España')
# 0.15: muchos más locales donde entrar, repartidos por la ciudad. Comparten los tres interiores; nombres inventados.
CLASES = [('bar', 'super', '#8a3b2a', ['Bar La Paloma', 'Taberna del Oso', 'Café Cuatro Calles', 'Bodega El Chotis', 'Churrería La Villa', 'Mesón del Gato', 'Bar Los Claveles', 'Taberna La Corrala', 'Café del Príncipe', 'Casa Manolo', 'Bar El Organillo']), ('tienda', 'super', '#2f8f5a', ['Ultramarinos Paco', 'Frutería Lola', 'Bazar Sol', 'Librería Cervantes', 'Ferretería El Clavo']),
          ('farmacia', 'super', '#1f9a4c', ['Farmacia']*4), ('estanco', 'super', '#7a1f1f', ['Estanco']*4), ('joyeria', 'joyeria', '#8e2434', ['Joyería La Perla', 'Relojería Madrid', 'Casa de empeños', 'Platería Mayor']), ('sucursal', 'banco', '#2f5f8f', ['Caja de Ahorros', 'Banco del Oso', 'Caja Castiza', 'Banco de la Villa'])]
PNOM = {0: ('super', 'El Corte Inglés'), 1: ('joyeria', 'Joyería'), 2: ('banco', 'Banco de España')}
def mas_locales():
    cand = []
    for e in edif:
        if e.get('mon') or e.get('anillo') or e.get('estf'): continue
        a, b, L, nor, hv = vecinos(e)
        for i in range(len(a)):
            m = (a[i]+b[i])/2
            if hv[i] < 1 and L[i] >= 7 and nor[i][1] > .92 and libre(*(m+nor[i]*2.2), .8) and libre(*(m+nor[i]*4), 1.) and 40 < m[0] < W-40 and 40 < m[1] < H-40: cand.append(m)
    cand = np.array(cand); hechas = [np.array(p[1:3]) for p in puertas]; R = np.random.default_rng(15); orden = []; cuenta = {c[0]: 0 for c in CLASES}
    for j in range(4):
        for i in range(8): orden.append(np.array([(i+.5+R.uniform(-.25, .25))*W/8, (j+.5+R.uniform(-.25, .25))*H/4]))
    for n, p in enumerate(orden):
        d = np.hypot(*(cand-p).T); ok = d < 130
        for q in hechas: ok &= np.hypot(*(cand-q).T) > 55
        if not ok.any(): continue
        m = cand[np.where(ok)[0][np.argmin(d[ok])]]; cl, tipo, color, noms = CLASES[[0, 1, 0, 2, 4, 0, 3, 5, 1, 0, 4, 5][n % 12]]
        NOR['X'] = (0., 1., 0.); puerta(tipo, m[0], m[1]+.05, 'X', color); hechas.append(m); PNOM[len(puertas)-1] = (cl, noms[cuenta[cl] % len(noms)]); cuenta[cl] += 1
    print(len(puertas), 'locales donde entrar', cuenta)
mas_locales()
# pisos en venta: un portal con toldo verde en cada zona (misiones.lua los vende)
pisos = []
def pon_pisos():
    hechas = [np.array(p[1:3]) for p in puertas]; cand = []
    for e in edif:
        if e.get('mon') or e.get('anillo') or e.get('estf'): continue
        a, b, L, nor, hv = vecinos(e)
        for i in range(len(a)):
            m = (a[i]+b[i])/2
            if hv[i] < 1 and L[i] >= 7 and nor[i][1] > .92 and libre(*(m+nor[i]*2.2), .8) and libre(*(m+nor[i]*4), 1.) and 40 < m[0] < W-40 and 40 < m[1] < H-40: cand.append(m)
    cand = np.array(cand)
    for p in [(1250, 640), (620, 880), (330, 300), (1560, 250), (900, 330), (1750, 760), (1020, 560), (1850, 330)]:
        d = np.hypot(*(cand-np.array(p)).T); ok = d < 200
        for q in hechas: ok &= np.hypot(*(cand-q).T) > 40
        if not ok.any(): print('sin sitio para el piso', p); continue
        m = cand[np.where(ok)[0][np.argmin(d[ok])]]; NOR['X'] = (0., 1., 0.); puerta('piso', m[0], m[1]+.05, 'X', '#2e7d4a'); t = puertas.pop(); pisos.append((t[1], t[2])); hechas.append(m)
    print(len(pisos), 'pisos')
pon_pisos()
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
    for o_ in t.h: o_['uv'] *= .5
def farola_en(x, y, a):
    t = Trozo(); t.pon(FA, x, y, Z, a); circ.append((x, y, .14)); trozo_de(x, y).append((t, (x-2, y-2, x+2, y+2, 5.6)))
ALTO = dict(fernandina=4.2, baculo=8., buzon=1.5, papelera=1.15, banco=.95, metro=3.8, marquesina=2.7, quiosco=3.3, iglu=1.75, bolardo=.9, once=2.7, prohibido=2.7, paso=2.7, terraza=.95, contenedor=1.5, valla=1.15, barrera=1.25, cono=.75, obras=1.5,
            jersey=.9, saca=1.05, excavadora=2.5, arena=1.3, boca=3.9, reja=1.25, parquimetro=1.7, bicis=1.2, fuente=1.3, columna=3.6, cortada=1.45, vallaobra=2.0)
CRUZ = set('fernandina buzon papelera quiosco iglu bolardo once contenedor terraza cono saca fuente columna parquimetro'.split())
RADIO = dict(fernandina=.16, buzon=.32, quiosco=1.3, iglu=.9, once=.8, contenedor=.95, banco=.5, columna=.6, excavadora=1.2, fuente=.3, bicis=.9, saca=.5, arena=1.)
muebles = {}
def cartulina(nom, x, y, a=0., e=1., z=None):
    """un mueble pintado, de pie: una cartulina (o dos en cruz, si es redondo) que se pinta con las hojas"""
    u0, v0, u1, v1, asp = MOB[nom]; hh = ALTO[nom]*e; w = hh*asp/2; t = Trozo(); c, q = np.cos(a), np.sin(a); z = Z if z is None else z
    for dx, dy in ([(c, q), (-q, c)] if nom in CRUZ else [(c, q)]):
        P = np.array([(x-dx*w, y-dy*w, z+hh), (x+dx*w, y+dy*w, z+hh), (x+dx*w, y+dy*w, z), (x-dx*w, y-dy*w, z)]); o = np.zeros(6, F); k = [0, 1, 2, 0, 2, 3]; o['p'] = P[k]; o['n'] = (128, 128, 255, 255); o['c'] = (182, 182, 182, 255)
        o['uv'] = np.array([(u0, v0), (u1, v0), (u1, v1), (u0, v1)])[k]; t.h.append(o)
    if nom in RADIO: circ.append((x, y, RADIO[nom]))
    muebles[nom] = muebles.get(nom, 0)+1; trozo_de(x, y).append((t, None))
cosas_l = []
def terraza(x, y, a):
    """un velador con dos sillas a los lados (a: hacia dónde corre la pared); son cosas sueltas: se apartan y vuelan"""
    cosas_l.append(('velador', x, y, R.uniform(0, 6.3)))
    for sg in (-1, 1): b = a+(0 if sg > 0 else math.pi)+R.uniform(-.25, .25); cosas_l.append(('silla', x+math.cos(b)*.66, y+math.sin(b)*.66, b+R.uniform(-.2, .2)))
def banco(x, y, a):
    """banco madrileño de listones con volumen: respaldo, asiento, patas y costados (a: hacia dónde mira quien se sienta)"""
    if math.hypot(x-P_SOL[0], y-P_SOL[1]) < 45 and math.hypot(x-(-3.70357-LON0)*KX, y-(LAT1-40.41690)*KY) < 40: return     # despejado donde se empieza la partida
    u0, v0, u1, v1, _ = MOB['banco']; f = np.array([math.cos(a), math.sin(a)]); l = np.array([-f[1], f[0]]); c = np.array([x, y]); t = Trozo(); LB = .95
    def cara(P, ua, ub, va, vb):
        o = np.zeros(6, F); k = [0, 1, 2, 0, 2, 3]; o['p'] = np.array([(*(c+f*a_+l*b_), Z+z_) for a_, b_, z_ in P])[k]; o['n'] = (128, 128, 255, 255); o['c'] = (182, 182, 182, 255)
        o['uv'] = np.array([(u0+(u1-u0)*ua, v0+(v1-v0)*va), (u0+(u1-u0)*ub, v0+(v1-v0)*va), (u0+(u1-u0)*ub, v0+(v1-v0)*vb), (u0+(u1-u0)*ua, v0+(v1-v0)*vb)])[k]; t.h.append(o); o2 = o.copy(); o2[[1, 2]] = o[[2, 1]]; o2[[4, 5]] = o[[5, 4]]; t.h.append(o2)        # por las dos caras
    cara([(-.31, -LB*.9, .92), (-.31, LB*.9, .92), (-.21, LB*.9, .47), (-.21, -LB*.9, .47)], .08, .92, .36, .555)     # respaldo, algo tumbado
    cara([(-.21, -LB, .45), (-.21, LB, .45), (.24, LB, .45), (.24, -LB, .45)], .03, .97, .555, .64)                 # asiento
    for a_ in (.20, -.20): cara([(a_, -LB, .45), (a_, LB, .45), (a_, LB, 0), (a_, -LB, 0)], .03, .97, .64, .87)      # patas, por delante y por detrás
    for b_ in (-LB+.13, LB-.13): cara([(-.27, b_, .45), (.25, b_, .45), (.25, b_, 0), (-.27, b_, 0)], .055, .175, .64, .87)   # costados de hierro
    for b_ in (-.5, .5): circ.append((*(c+l*b_), .42))
    muebles['banco'] = muebles.get('banco', 0)+1; trozo_de(x, y).append((t, None))
ferns = set()
def fernandina(x, y):
    k = (int(x//9), int(y//9))
    if any((k[0]+i, k[1]+j) in ferns for i in (-1, 0, 1) for j in (-1, 0, 1)): return
    ferns.add(k); cartulina('fernandina', x, y, R.uniform(0, 3)); focos.append((x, y, Z+3.75)); charcoluz.append((x, y, 3.6, .85))
BLANCO = (.88, .88, .86)
def raya(P0, P1, ancho, col):
    d = P1-P0; l = np.hypot(*d); n = np.array([-d[1], d[0]])/l*ancho/2; s = suelo['marcas']; Q = [(*(P0+n), .012), (*(P1+n), .012), (*(P1-n), .012), (*(P0-n), .012)]; s.quad(Q, None, col, (0, 0, 1), ao=1.); s.v[-1]['uv'] = np.asarray(Q)[[0, 1, 2, 0, 2, 3], :2]/4.
for a, b, media, unico, ni, clase, P in tramos:
    ls = LineString(P); Lg = ls.length; grande = media >= 5
    if clase == 'peatonal':                                     # calles de peatones: farolas, terrazas y bancos
        for sd in (-1, 1):
            for s in np.arange(6+(0 if sd > 0 else 9), Lg-4, 18.):
                q_ = ls.interpolate(s); q2 = ls.interpolate(min(Lg, s+.5)); d_ = np.array([q2.x-q_.x, q2.y-q_.y]); d_ /= max(np.hypot(*d_), 1e-6); p = np.array([q_.x-d_[1]*sd*2.4, q_.y+d_[0]*sd*2.4]); an = math.atan2(d_[1], d_[0])
                if libre(*p, .5) and tipo_en(*p) != 255: fernandina(*p)
                p = np.array([q_.x-d_[1]*sd*2.4+d_[0]*9, q_.y+d_[0]*sd*2.4+d_[1]*9]); r_ = R.random()        # en la fila de las farolas: un banco mirando al paseo, o una papelera
                if libre(*p, 1.6) and tipo_en(*p) == 100 and r_ < .42: banco(*p, an+sd*math.pi/2) if r_ < .26 else cartulina('papelera', *p, an)
        continue
    def en(s, lado):                                           # punto a s metros del principio y a `lado` metros a la derecha del sentido de marcha
        p = ls.interpolate(s); q = ls.interpolate(min(Lg, s+.5)) if s < Lg-.5 else p; p0 = ls.interpolate(max(0, s-.5)); d = np.array([q.x-p0.x, q.y-p0.y]); d /= max(np.hypot(*d), 1e-6)
        return np.array([p.x-d[1]*lado, p.y+d[0]*lado]), math.atan2(d[1], d[0])
    if unico and media >= 5:
        for s in np.arange(4, Lg-5, 7.): p0, _ = en(s, 0); p1, _ = en(s+2.6, 0); raya(p0, p1, .14, BLANCO)
    if media >= 6.5:                                            # carriles de las avenidas
        for o_ in (-media/2, media/2):
            for s in np.arange(5, Lg-5, 7.): p0, _ = en(s, o_); p1, _ = en(s+2.6, o_); raya(p0, p1, .14, BLANCO)
    if unico and Lg > 30: p, an = en(Lg-3.5, -(media+.8)); cartulina('prohibido', *p, an+math.pi/2) if libre(*p, .5) and tipo_en(*p) != 255 else None
    if not unico and media >= 5:                                # raya partida en el centro
        for s in np.arange(4, Lg-5, 6.): p0, _ = en(s, 0); p1, _ = en(s+2.4, 0); raya(p0, p1, .16, BLANCO)
    for sd in (-1, 1):
        if grande:
            for s in np.arange(9+R.uniform(0, 4), Lg-8, 17.):
                p, an = en(s, sd*(media+1.9))
                if libre(*p, 2.2) and tipo_en(*p) != 255 and R.random() < .8: arbol_en(*p, .8)
        for s in np.arange(6+(0 if sd > 0 else 20), Lg-5, 40.) if (grande or sd > 0) else []:
            p, an = en(s, sd*(media+.75))
            if libre(*p, .6) and tipo_en(*p) != 255 and media >= 6.5: farola_en(*p, an-sd*math.pi/2)
        if media < 6.5:                                         # en las calles del centro, la farola fernandina
            for s in np.arange(5+(0 if sd > 0 else 11), Lg-4, 22.):
                p, an = en(s, sd*(media+.7))
                if libre(*p, .6) and tipo_en(*p) != 255: fernandina(*p)
        for s in np.arange(9+R.uniform(0, 6), Lg-7, 12.):        # papeleras, bancos, buzones, contenedores...
            p, an = en(s, sd*(media+.7)); r_ = R.random(); ancha = libre(*p, 2.3)        # todo en fila junto al bordillo, no en medio de la acera
            if not libre(*p, .75) or tipo_en(*p) == 255: continue
            m_ = 'papelera' if r_ < .26 else 'banco' if r_ < .34 and ancha else 'buzon' if r_ < .375 else 'parquimetro' if r_ < .43 else 'fuente' if r_ < .45 else 'bolardo' if r_ < .55 else 'contenedor' if r_ < .60 and ancha else 'iglu' if r_ < .63 and ancha else 'bicis' if r_ < .65 and ancha and media >= 5 else 'columna' if r_ < .665 and ancha and media >= 5 else 'quiosco' if r_ < .675 and libre(*p, 2.6) else 'once' if r_ < .685 and ancha else None
            if m_ == 'banco': p2, _ = en(s, sd*(media+1.0)); banco(*p2, an+sd*math.pi/2)                # de espaldas a la calzada, mirando a las casas
            elif m_: cartulina(m_, *p, an)
        if media >= 6.5 and sd > 0:
            for s in np.arange(35+R.uniform(0, 30), Lg-20, 170.):
                p, an = en(s, sd*(media+1.5))
                if libre(*p, 1.3) and tipo_en(*p) != 255: cartulina('marquesina', *p, an)
        if (unico and media >= 3.6 and sd > 0 or media >= 6.5) and Lg > 22:  # aparcados junto al bordillo
            for s in np.arange(9, Lg-9, 5.6):
                p, an = en(s, sd*(media-1.15))
                if R.random() < .34 and libre(*p, 1.5): aparca.append((p[0], p[1], an if sd > 0 else an+math.pi))
# plazas grandes: farolas y bancos repartidos
for g in peatonal:
    for p in polis(g):
        if p.area < 1800: continue
        x0, y0, x1, y1 = p.buffer(-4).bounds if not p.buffer(-4).is_empty else p.bounds
        for x in np.arange(x0+3, x1, 22.):
            for y in np.arange(y0+3, y1, 22.):
                if p.contains(Point(x, y)) and libre(x, y, 2.) and tipo_en(x, y) == 100:
                    fernandina(x, y)
                    if R.random() < .5 and libre(x+1.7, y, 1.2): banco(x+1.7, y, 0.)
                    if R.random() < .3 and libre(x-1.5, y, .8): cartulina('papelera', x-1.5, y)

# terrazas: solo delante de los bares, tabernas y cafés, pegadas a la fachada y si la acera da para ello
nt_ = 0; t_ya = set()
for m, n, w in terr_c:
    t_ = math.atan2(n[0], -n[1]); hay = False
    for k_, s_ in enumerate((1.25, 2.75)):
        p = m+n*s_
        if not (libre(*p, .8) and all(tipo_en(*(m+n*d_)) not in (255, 150) for d_ in (s_, s_+1., s_+2., s_+2.9)) and all(math.hypot(p[0]-u[1], p[1]-u[2]) > 3. for u in puertas)): break
        if (int(p[0]//2), int(p[1]//2)) in t_ya or R.random() > (.2 if k_ == 0 else .55): break
        terraza(*p, t_); hay = True; t_ya.add((int(p[0]//2), int(p[1]//2)))
    nt_ += hay
print(nt_, 'terrazas en', len(terr_c), 'bares;', len(cosas_l), 'cosas sueltas')

# donde se acaba el plano: calles cortadas por obras y vallas amarillas, para no chocar con nada invisible
borde = box(2.6, 2.6, W-2.6, H-2.6).exterior; nb = 0
for s_ in np.arange(0, borde.length, 1.75):
    p = borde.interpolate(s_); q_ = borde.interpolate((s_+.5) % borde.length); d_ = np.array([q_.x-p.x, q_.y-p.y]); d_ /= max(np.hypot(*d_), 1e-6); an = math.atan2(d_[1], d_[0]); den = np.array([d_[1], -d_[0]])       # hacia dentro del plano
    if not (0 <= int(p.x) < W and 0 <= int(p.y) < H) or sdf1[int(p.y), int(p.x)] < .1: continue
    if not (2 < p.x+den[0]*3 < W-2 and 2 < p.y+den[1]*3 < H-2): den = -den
    nb += 1
    if tipo_en(p.x, p.y) == 255:
        cartulina('cortada' if nb % 5 == 0 else 'barrera' if nb % 5 == 2 else 'jersey', p.x, p.y, an)
        if nb % 3 == 0: cartulina('cono', p.x+den[0]*1.8, p.y+den[1]*1.8)
        if nb % 7 == 3: cartulina('obras', p.x+den[0]*4.5, p.y+den[1]*4.5, an)
        if nb % 6 == 1: cartulina(('excavadora', 'arena', 'saca', 'vallaobra')[nb//6 % 4], p.x-den[0]*5, p.y-den[1]*5, an)
    elif nb % 5 != 4 or True: cartulina('valla', p.x, p.y, an) if nb % 5 else cartulina('vallaobra', p.x, p.y, an)

# bocas de Metro, donde están de verdad
METRO = [('Sol', -3.7033, 40.4169), ('Ópera', -3.7093, 40.4180), ('Callao', -3.7058, 40.4201), ('Gran Vía', -3.7017, 40.4200), ('Sevilla', -3.6990, 40.4180), ('Banco de España', -3.6945, 40.4193), ('Tirso de Molina', -3.7045, 40.4124),
         ('La Latina', -3.7084, 40.4113), ('Antón Martín', -3.6993, 40.4125), ('Santo Domingo', -3.7078, 40.4212), ('Sol', -3.7022, 40.4172), ('Lavapiés', -3.7009, 40.4112)]
letreros = []                                                   # (centro, hacia dónde mira, ancho, alto, texto)
def placa(x, y, z, nx, ny, texto, ancho=1.5, alto=.42): letreros.append(((x, y, z), (nx, ny), ancho, alto, texto))
bocas = []
for nom, lon, lat in METRO:
    c = xy(lon, lat); cand = [(c[0]+dx, c[1]+dy) for dx in range(-26, 27, 2) for dy in range(-26, 27, 2)]
    cand = [q for q in cand if libre(q[0], q[1], 4.2) and all(tipo_en(q[0]+ox, q[1]+oy) in (0, 100) for ox in (-3, 0, 3) for oy in (-1.5, 0, 1.5)) and 8 < q[0] < W-8 and 8 < q[1] < H-8 and all(abs(q[0]-b_[0])+abs(q[1]-b_[1]) > 12 for b_ in bocas)]
    if not cand: print('sin sitio para el Metro de', nom); continue
    x, y = min(cand, key=lambda q: (q[0]-c[0])**2+(q[1]-c[1])**2); bocas.append((x, y, nom))
    cartulina('boca', x-2.6, y, math.pi/2)                       # la entrada mira al oeste; verja por los otros tres lados
    for o_ in (-1.3, 1.3): cartulina('reja', x-1.3, y+o_, 0.); cartulina('reja', x+1.3, y+o_, 0.)
    cartulina('reja', x+2.6, y, math.pi/2); cajas.append((x-2.4, y-1.4, x+2.7, y-1.15)); cajas.append((x-2.4, y+1.15, x+2.7, y+1.4)); cajas.append((x+2.5, y-1.4, x+2.75, y+1.4))
    sm = suelo['marcas']; Qd = [(x-2.6, y-1.25, Z+.02), (x+2.6, y-1.25, Z+.02), (x+2.6, y+1.25, Z+.02), (x-2.6, y+1.25, Z+.02)]; sm.quad(Qd, None, (.10, .10, .11), (0, 0, 1), ao=1.); sm.v[-1]['uv'] = np.asarray(Qd)[[0, 1, 2, 0, 2, 3], :2]/4.
    for sgn in (-1, 1): placa(x, y+sgn*1.36, Z+1.62, 0, sgn, 'Metro · '+nom, 1.9, .46)
print(len(bocas), 'bocas de Metro', nb, 'vallas en el borde')
exec(open(os.path.join(AQUI, 'madrid_iconos.py')).read())

# placas con el nombre de la calle, como las de Madrid: en la fachada más cercana a cada extremo del tramo, enteras sobre un paño de pared y pegadas a ella
PA, PH = .84, .53
def en_pared(e_, p):
    """el sitio de la fachada más cercano a p donde la placa cabe entera, y hacia dónde mira esa pared"""
    Q = np.asarray(e_['g'].exterior.coords); mejor = None
    for A, B in zip(Q[:-1], Q[1:]):
        d = B-A; L_ = np.hypot(*d)
        if L_ < 4.6: continue
        d /= L_; nv = max(1, round(L_/3.3)); c = A+d*(L_/nv*np.clip(round(np.dot(p-A, d)/(L_/nv)), 1, nv-1) if nv > 1 else L_/2); n = np.array([d[1], -d[0]]); n = -n if np.dot(p-c, n) < 0 else n; l_ = np.hypot(*(p-c))
        if (mejor is None or l_ < mejor[0]) and not e_['g'].contains(Point(*(c+n*.3))) and libre(*(c+n*1.1), .5): mejor = (l_, c, n)
    return mejor
nom_de = {v: k for k, v in nombres.items()}; puestas = set()
for a, b, media, unico, ni, clase, P in tramos:
    ls = LineString(P); Lg = ls.length
    if not ni or Lg < 18: continue
    for s_ in (5., Lg-5.):
        p = ls.interpolate(s_)
        if not CAMPO.contains(p) or (ni, int(p.x//45), int(p.y//45)) in puestas: continue
        e_ = edif[t_edi.nearest(p)]
        if e_.get('mon') or e_.get('icono') or e_['pisos'] < 1: continue
        m_ = en_pared(e_, np.array([p.x, p.y]))
        if m_ is None or m_[0] < 1.5 or m_[0] > 17: continue
        puestas.add((ni, int(p.x//45), int(p.y//45))); placa(*(m_[1]+m_[2]*.035), 3.58 if e_.get('est') in CORRIDO or e_['pisos'] < 2 else 4.62, *m_[2], nom_de[ni], PA, PH)       # bajo el balcón corrido, o entre dos balcones del principal
# las placas van en su propia malla y su propia imagen (letreros.bin y letreros.png): chapa azul con filete, escudo y letras blancas (Barlow Condensed, OFL)
from PIL import ImageDraw, ImageFont
textos = sorted({t for *_, t in letreros}); LW, LH, SS = 170, 108, 3; im_l = Image.new('RGBA', (2048, 4096), (0, 0, 0, 0)); assert len(textos) <= 12*37, len(textos)
AZUL = (0, 32, 96, 255); ESC = Image.open(os.path.join(AQUI, 'escudo_madrid.png')).convert('L'); FU = os.path.join(AQUI, 'BarlowCondensed-600.ttf'); FU5 = os.path.join(AQUI, 'BarlowCondensed-500.ttf')
VIAS = ('CALLE', 'PLAZA', 'PLAZUELA', 'TRAVESÍA', 'COSTANILLA', 'CUESTA', 'CARRERA', 'PASEO', 'RONDA', 'AVENIDA', 'PASAJE', 'CALLEJÓN', 'CAVA', 'CORREDERA', 'RIBERA', 'GLORIETA', 'PUERTA', 'PASADIZO', 'ESCALINATA', 'CAMINO', 'JARDINES', 'JARDÍN', 'POSTIGO', 'BAJADA')
def parte(t):
    """«CALLE DE» arriba, pequeño, y el nombre debajo, grande"""
    w = t.upper().split(' ')
    if w[0] in VIAS and len(w) > 1:
        k = 1
        while k < len(w)-1 and w[k] in ('DE', 'DEL', 'LA', 'LAS', 'LOS', 'EL'): k += 1
        return ' '.join(w[:k]), ' '.join(w[k:])
    return '', ' '.join(w)
def cabe(d, t, ancho, tam0, tam1, fu=FU):
    for tam in range(tam0, tam1-1, -1):
        f = ImageFont.truetype(fu, tam)
        if d.textlength(t, font=f) <= ancho: return f
    return None
for k, t in enumerate(textos):
    metro = t.startswith('Metro'); w_, h_ = LW*SS, (41 if metro else LH)*SS; c = Image.new('RGBA', (w_, h_), (0, 0, 0, 0)); d = ImageDraw.Draw(c); u = SS
    d.rounded_rectangle([2*u, 2*u, w_-2*u-1, h_-2*u-1], radius=7*u, fill=AZUL); d.rounded_rectangle([5*u, 5*u, w_-5*u-1, h_-5*u-1], radius=5*u, outline=(255, 255, 255, 255), width=round(1.4*u))
    if metro: f = cabe(d, t.upper(), w_-22*u, 26*u, 10*u); d.text((w_/2, h_/2-u), t.upper(), font=f, fill='white', anchor='mm')
    else:
        for x_, y_ in ((9, 9), (LW-9, 9), (9, LH-9), (LW-9, LH-9)): d.ellipse([x_*u-1.3*u, y_*u-1.3*u, x_*u+1.3*u, y_*u+1.3*u], fill=(150, 165, 200, 255))
        eh = 58*u; ew = round(ESC.width*eh/ESC.height); c.paste(Image.new('RGBA', (ew, eh), (255, 255, 255, 255)), (14*u, (h_-eh)//2), ESC.resize((ew, eh), Image.LANCZOS))
        x0_ = 14*u+ew+7*u; an_ = w_-x0_-13*u; cx = x0_+an_/2; a_, b_ = parte(t); l2 = None
        fb = cabe(d, b_, an_, 46*u, 25*u)
        if fb is None:                                          # nombre largo: en dos renglones
            pal = b_.split(' ')
            if len(pal) > 1: m_ = min(range(1, len(pal)), key=lambda i: abs(len(' '.join(pal[:i]))-len(' '.join(pal[i:])))); l2 = (' '.join(pal[:m_]), ' '.join(pal[m_:])); fb = cabe(d, max(l2, key=len), an_, 30*u, 13*u) or ImageFont.truetype(FU, 13*u)
            else: fb = cabe(d, b_, an_, 25*u, 12*u) or ImageFont.truetype(FU, 12*u)
        fa_ = cabe(d, a_, an_, 19*u, 11*u, FU5) if a_ else None; tb = fb.size; ta = fa_.size if a_ else 0; alto_ = (ta*1.05 if a_ else 0)+(tb*1.9 if l2 else tb*.95); y_ = (h_-alto_)/2
        if a_: d.text((cx, y_+ta*.5), a_, font=fa_, fill='white', anchor='mm'); y_ += ta*1.05
        if l2: d.text((cx, y_+tb*.46), l2[0], font=fb, fill='white', anchor='mm'); d.text((cx, y_+tb*1.42), l2[1], font=fb, fill='white', anchor='mm')
        else: d.text((cx, y_+tb*.46), b_, font=fb, fill='white', anchor='mm')
    im_l.paste(c.resize((LW, h_//SS), Image.LANCZOS), (k % 12*LW, k//12*LH))
im_l.save(f'{D}/letreros.png'); lv = []
for (x, y, z), (nx, ny), an_, al_, t in letreros:
    k = textos.index(t); tx, ty = ny*an_/2, -nx*an_/2; P = np.array([(x-tx, y-ty, z+al_/2), (x+tx, y+ty, z+al_/2), (x+tx, y+ty, z-al_/2), (x-tx, y-ty, z-al_/2)]); o = np.zeros(6, F); kk = [0, 1, 2, 0, 2, 3]; o['p'] = P[kk]; lh = 41 if t.startswith('Metro') else LH
    o['n'] = (round((nx*.5+.5)*255), round((ny*.5+.5)*255), 200, 255); o['c'] = (182, 182, 182, 255); o['uv'] = (np.array([(k % 12*LW+1, k//12*LH+1), (k % 12*LW+LW-1, k//12*LH+1), (k % 12*LW+LW-1, k//12*LH+lh-1), (k % 12*LW+1, k//12*LH+lh-1)])/[2048, 4096])[kk]; lv.append(o)
exec(open(os.path.join(AQUI, 'madrid_dentro.py')).read())
np.concatenate(ico).tofile(f'{D}/iconos.bin'); np.concatenate(den).tofile(f'{D}/dentro.bin'); np.concatenate(lv).tofile(f'{D}/letreros.bin'); print(len(letreros), 'placas de calle,', len(textos), 'nombres')

# semáforos: el poste, donde ciudad.lua pone las luces (mismas cuentas que allí)
porn = {}
for t in [t for t in tramos if t[5] != 'peatonal']: porn.setdefault(t[0], []).append(t); porn.setdefault(t[1], []).append(t)
for nn, ts in porn.items():
    if len(ts) < 3 or max({'primary': 3, 'trunk': 3, 'motorway': 3, 'secondary': 2, 'tertiary': 2}.get(t[5], 1) for t in ts) < 2: continue
    for a, b, media, unico, ni, clase, P in ts:
        ls = LineString(P); Lg = ls.length; llega = 1 if b == nn else (-1 if not unico and a == nn else 0)
        if not llega or Lg <= 16: continue
        rec = min(Lg*.34, max(media, 4.5)+2.5); s = Lg-rec if llega > 0 else rec; p = ls.interpolate(s); q = ls.interpolate(min(Lg, s+.3)); p0 = ls.interpolate(max(0, s-.3)); d = np.array([q.x-p0.x, q.y-p0.y]); d = d/max(np.hypot(*d), 1e-6)*llega; m = media+.9
        p_ = np.array([p.x, p.y]); r_ = np.array([-d[1], d[0]])
        raya(p_+r_*(-media+.3 if unico else .1), p_+r_*(media-.3), .4, BLANCO)                                   # línea de detención y paso de cebra
        for o_ in np.arange(-media+.55, media-.3, 1.): raya(p_+d*.9+r_*o_, p_+d*3.7+r_*o_, .5, BLANCO)
        ps = p_+d*2.3+r_*(media+.9)
        if libre(*ps, .4) and tipo_en(*ps) != 255: cartulina('paso', *ps, math.atan2(d[1], d[0])+math.pi/2)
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
        if bb is None: fijo.v += t.v; fijo.h += t.h                 # cada edificio es una pieza suelta: se abre un hueco en él si tapa al jugador
        else: sueltos_.append((t, bb))
        if bb: x0, y0, x1, y1 = min(x0, bb[0]), min(y0, bb[1]), max(x1, bb[2]), max(y1, bb[3])
    if k[0] == 'x': x0, y0, x1, y1 = rects[k[1]]
    elif x0 > x1: x0, y0, x1, y1 = k[0]*90, k[1]*90, k[0]*90+90, k[1]*90+90
    for t, bb in [(fijo, None)]+sueltos_:
        v = t.fin()
        if not len(v) and not t.h: continue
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
o.append('interiores={'+','.join('{"%s",%s,%s}' % (t, f2(a), f2(b)) for t, a, b in interiores)+'}, puertas={'+','.join('{"%s",%s,%s,%s,%s,"%s","%s"}' % (t, f2(a), f2(b), f2(c), f2(d), *PNOM[i_]) for i_, (t, a, b, c, d) in enumerate(puertas))+'},'); o.append('aparcados={'+','.join('{'+','.join(map(f2, c))+'}' for c in aparca)+'},'); o.append('cosas={'+','.join('{"%s",%s,%s,%s}' % (t, f2(a), f2(b), f2(c)) for t, a, b, c in cosas_l)+'},')
o.append('edificios={'+','.join('{"%s",%d,%d}' % (e['nombre'].replace('"', ''), e['g'].centroid.x, e['g'].centroid.y) for e in edif if e['nombre'] and e['g'].area > 700 and JUEGO.contains(e['g'].centroid))+'},')
sx, sy = (-3.70357-LON0)*KX, (LAT1-40.41690)*KY                # el punto de salida: la Puerta del Sol
sx, sy = min(((sx+dx, sy+dy) for dx in range(-30, 31, 3) for dy in range(-30, 31, 3)), key=lambda q: (not (libre(q[0], q[1], 5) and libre(q[0]+5, q[1]+2.7, 3) and libre(q[0]-7, q[1]+2.7, 3)), (q[0]-sx)**2+(q[1]-sy)**2))
o.append('inicio={%d,%d},' % (sx, sy))
COL = {0: (204, 194, 168), 255: (247, 245, 237), 100: (226, 219, 200), 150: (158, 194, 128)}; mini = np.zeros((H, W, 3), 'u1')
for v, c in COL.items(): mini[tipo == v] = c
mini[sdf1 < 0] = (168, 153, 133); im = Image.fromarray(mini); pinta(agua, (77, 158, 189), im, 1); im.save(f'{D}/minimapa.png')
SITIOS = dict(taxi=(-3.7038, 40.4172), reparto=(-3.7090, 40.4152), carrera=(-3.7058, 40.4200), fuga=(-3.7010, 40.4147), bus=(-3.6935, 40.4188), taller1=(-3.7100, 40.4122), taller2=(-3.7095, 40.4188), taller3=(-3.6990, 40.4180), taller4=(-3.6993, 40.4125))
o.append('sitios={'+','.join('%s={%d,%d}' % (k, (lo-LON0)*KX, (LAT1-la)*KY) for k, (lo, la) in SITIOS.items())+'},')
o.append('fuente={%d,%d},' % (W/2, H/2)); o.append('pisos={'+','.join('{%s,%s}' % (f2(x), f2(y)) for x, y in pisos)+'},'); o.append('postales={'+','.join('{%s,%s,"%s"}' % (f2(x), f2(y), n_) for x, y, n_ in postales)+'},'); o.append('metro={'+','.join('{%s,%s,"%s"}' % (f2(x), f2(y), n_) for x, y, n_ in bocas)+'},'); o.append('focos={'+','.join('{%s,%s,%s}' % (f2(x), f2(y), f2(z)) for x, y, z in focos)+'}}')
open(f'{D}/plano.lua', 'w').write('\n'.join(o)+'\n')
print(len(edif), 'edificios', n//3, 'triángulos', round(n*28/1e6, 1), 'MB', len(circ), 'círculos')
