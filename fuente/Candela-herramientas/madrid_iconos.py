# Monumentos, estatuas y la Plaza Mayor (lo ejecuta madrid.py): alzados pintados y recortados, de pie delante de su casa, en su propia malla (iconos.bin + iconos.png)
ICO = json.load(open(os.path.join(AQUI, 'iconos.json'))); ico = []
def icono(nom, C, n, ancho, alto, z=0., u=(0., 1.), v=(0., 1.)):
    """una lámina de pie: C es el centro de su base, n hacia dónde mira"""
    u0, v0, u1, v1, _ = ICO[nom]; t = np.array([n[1], -n[0]])*ancho/2; C = np.asarray(C, float); k = [0, 1, 2, 0, 2, 3]; o = np.zeros(6, F)
    o['p'] = np.array([(*(C-t), z+alto), (*(C+t), z+alto), (*(C+t), z), (*(C-t), z)])[k]; o['n'] = (round((n[0]*.5+.5)*255), round((n[1]*.5+.5)*255), 150, 255); o['c'] = (182, 182, 182, 255)
    ua, ub, va, vb = u0+(u1-u0)*u[0], u0+(u1-u0)*u[1], v0+(v1-v0)*v[0], v0+(v1-v0)*v[1]; o['uv'] = np.array([(ua, va), (ub, va), (ub, vb), (ua, vb)])[k]; ico.append(o)
def estatua(nom, x, y, alto, z=None, a=0., r=.9):
    asp = ICO[nom][4]
    for b in (a, a+math.pi/2): icono(nom, (x, y), (math.sin(b), math.cos(b)), alto*asp, alto, Z if z is None else z)
    if r: circ.append((x, y, r))
def sitio(lon, lat, r=2.5, lejos=16):
    """el hueco libre más cercano, mejor fuera de la calzada"""
    c = xy(lon, lat); cand = [(c[0]+dx, c[1]+dy) for dx in range(-lejos, lejos+1) for dy in range(-lejos, lejos+1)]
    cand = [q for q in cand if libre(q[0], q[1], r)]; return min(cand, key=lambda q: (q[0]-c[0])**2+(q[1]-c[1])**2+(400 if tipo_en(*q) == 255 else 0)) if cand else tuple(c)

postales = []                                                   # sitios que visitar («Postales de Madrid»)
def postal(nombre, x, y):
    cand = [(x+dx, y+dy) for dx in range(-22, 23, 2) for dy in range(-22, 23, 2) if libre(x+dx, y+dy, 1.6) and 12 < x+dx < W-12 and 12 < y+dy < H-12]
    if cand: q = min(cand, key=lambda q: (q[0]-x)**2+(q[1]-y)**2); postales.append((q[0], q[1], nombre))
    else: print('sin sitio para la postal de', nombre)
NOMBRE = dict(carlos3='Carlos III', oso='El Oso y el Madroño', mariblanca='La Mariblanca', isabel2='Isabel II', cervantes='Cervantes', calderon='Calderón de la Barca', velazquez='Velázquez')
RENOMBRA = {'Edificio Villanueva': 'Museo del Prado', 'Telefónica': 'Edificio Telefónica', 'Edificio Carrión': 'Edificio Capitol', 'Palacio del Congreso de los Diputados': 'Congreso de los Diputados'}
# La Plaza Mayor ---------------------------------------------------------------------------------
pan = next(e for e in edif if e['nombre'] == 'Casa de la Panadería' and e.get('anillo')); car = [e for e in edif if e['nombre'] == 'Casa de la Carnicería' and e.get('anillo')]
anillo = shapely.union_all([e['g'] for e in edif if e.get('anillo')]); frente = LineString(np.asarray(PMI.exterior.coords)[::-1]); HPM = 14.9; nb_ = 0
P_ = np.asarray(frente.coords)
for A, B in zip(P_[:-1], P_[1:]):
    d = B-A; L_ = np.hypot(*d)
    if L_ < 1.: continue
    d /= L_; n = np.array([-d[1], d[0]])
    if not PM.contains(Point(*((A+B)/2+n*3))): n = -n
    k_ = max(1, round(L_/3.3)); w = L_/k_
    for j in range(k_):
        m = A+d*w*(j+.5)
        if pan['g'].distance(Point(*m)) < 1.6: continue                                  # ahí va la Casa de la Panadería
        arco = CORTE.buffer(-.6).contains(Point(*(m-n*2.2)))
        uu = ((j % 4)/4, (j % 4+1)/4) if n[0]*d[1]-n[1]*d[0] < 0 else ((j % 4+1)/4, (j % 4)/4)
        icono('plazamayor', m, n, w+.02, HPM*(.785 if arco else 1.), HPM*.215 if arco else 0., uu, (0, .785 if arco else 1.)); nb_ += 1
        if j % 3 == 1 and not arco and CORTE.distance(Point(*m)) > 5:           # las terrazas de la plaza, delante de los soportales
            for s_ in (2.4, 4.2):
                if libre(*(m+n*s_), .8): terraza(*(m+n*s_), math.atan2(d[1], d[0]))
# la galería: techo, pared del fondo con sus tiendas y los puentes sobre los arcos
T = Trozo(); gal = PMO.difference(PMI).intersection(anillo.buffer(.3))
for p in polis(gal):
    t = triang(p)
    if len(t): tris(T, np.c_[t.reshape(-1, 3, 2)[:, ::-1].reshape(-1, 2), np.full(len(t), 3.3)], None, None, '#6f655c', (0, 0, -1), .7)
P_ = np.asarray(PMO.exterior.coords); fa_ = FACH['austrias']['bajo']
for A, B in zip(P_[:-1], P_[1:]):
    d = B-A; L_ = np.hypot(*d); d /= L_; n = np.array([-d[1], d[0]])
    if not PMO.contains(Point(*((A+B)/2+n*1))): n = -n
    k_ = max(1, round(L_/3.3)); w = L_/k_
    for j in range(k_):
        g0, g1 = A+d*w*j, A+d*w*(j+1); m = (g0+g1)/2
        if not anillo.contains(Point(*(m-n*.6))) or CORTE.contains(Point(*m)): continue
        if n[0]*d[1]-n[1]*d[0] > 0: g0, g1 = g1, g0
        fquad(T, [(*g0, 3.3), (*g1, 3.3), (*g1, 0), (*g0, 0)], fa_+(0 if j % 5 == 2 else 2 if j % 2 else 3), '#f2eee6', (n[0], n[1], 0), ao=.8)
        if j % 3 == 1: charcoluz.append((*(m+n*1.5), 2.6, .5)); focos.append((*(m+n*1.6), 3.0))
for g in pasos:
    for p in polis(g.buffer(2.4, cap_style='flat').intersection(PMS.buffer(8.5).difference(PMI))):
        if p.area < 6: continue
        t = triang(p); tris(T, np.c_[t.reshape(-1, 3, 2)[:, ::-1].reshape(-1, 2), np.full(len(t), 3.3)], None, None, '#6f655c', (0, 0, -1), .7); tris(T, np.c_[t, np.full(len(t), 13.2)], t/5 % 1, 'pizarra', '#ffffff', (0, 0, 1))
        Q_ = np.asarray(orient(p, 1.).exterior.coords)
        for A, B in zip(Q_[:-1], Q_[1:]): d = B-A; l = max(np.hypot(*d), 1e-6); T.quad([(*A, 13.2), (*B, 13.2), (*B, 3.3), (*A, 3.3)], 'pared2', '#a8402e', (d[1]/l, -d[0]/l, 0), ao=1.)
        alt.append((p, 13.2))
trozo_de(PMC.x, PMC.y).append((T, None))
# la Casa de la Panadería, con sus torres, y los chapiteles de la Carnicería
s_ = max((LineString([a_, b_]) for a_, b_ in zip(pan['g'].exterior.coords[:-1], pan['g'].exterior.coords[1:])), key=lambda l: l.length*(PM.distance(l.centroid) < 2)); c_ = np.asarray(s_.centroid.coords[0])
icono('panaderia', c_+[0, 1.], (0, 1), s_.length+3, 31.)
for e in car:
    x0, y0, x1, y1 = e['g'].bounds
    if x1-x0 > 20:
        for x in (x0+3, x1-3): estatua('chapitel', x, e['g'].bounds[1]+4, 11., 13.2, r=0)
x, y = PMC.x, PMC.y+10; estatua('felipe3', x, y, 9.5, r=1.6); postal('Felipe III', x, y+5); postal('Casa de la Panadería', c_[0], c_[1]+9)
for dx, dy in ((-24, -13), (24, -13), (-24, 15), (24, 15)): estatua('farolon', x+dx, y+dy, 6.2, r=1.3); focos.append((x+dx, y+dy, Z+5.)); charcoluz.append((x+dx, y+dy, 5., 1.2))
print(nb_, 'vanos de la Plaza Mayor')

# Estatuas y fuentes, donde están de verdad ---------------------------------------------------------
def en_agua(lon, lat, r=70):
    c = Point(*xy(lon, lat)); g = [a for a in agua if a.distance(c) < r]; return max(g, key=lambda a: a.area).centroid.coords[0] if g else c.coords[0]
for nom, lon, lat, alto in (('carlos3', -3.70330, 40.41688, 9.5), ('oso', -3.70228, 40.41707, 5.2), ('mariblanca', -3.70420, 40.41672, 6.), ('isabel2', -3.70935, 40.41812, 6.5), ('cervantes', -3.69690, 40.41642, 6.),
                            ('calderon', -3.70085, 40.41455, 6.5), ('velazquez', -3.69262, 40.41385, 5.5), ('leon', -3.69668, 40.41622, 3.2)):
    x, y = sitio(lon, lat); estatua(nom, x, y, alto, r=1.3)
    if nom in NOMBRE: postal(NOMBRE[nom], x, y+4)
x, y = en_agua(-3.6931, 40.4193); estatua('cibelesf', x, y, 7.5, Z+.4, r=0); postal('La Cibeles', x-24, y)
x, y = en_agua(-3.6942, 40.4153); estatua('neptuno', x, y, 7.5, Z+.4, r=0); postal('Neptuno', x-24, y)
x, y = en_agua(-3.69385, 40.41715, 45); estatua('apolo', x, y, 9., Z+.2, r=0 if any(a.contains(Point(x, y)) for a in agua) else 1.5); postal('Fuente de Apolo', x, y+8)
c_ = [a for a in agua if a.distance(Point(*xy(-3.7120, 40.4183))) < 60]
x, y = (shapely.union_all(c_).centroid.coords[0] if c_ else sitio(-3.7120, 40.4183)); x, y = sitio((x/KX)+LON0, LAT1-y/KY, 2.5, 20); estatua('felipe4', x, y, 12.5, r=2.); postal('Felipe IV', x, y+6)

# Edificios icónicos -------------------------------------------------------------------------------
RUMBO = dict(N=(0, -1), S=(0, 1), E=(1, 0), O=(-1, 0))
def lados_de(e):
    mr = np.asarray(orient(e['g'].minimum_rotated_rectangle, 1.).exterior.coords); c = np.asarray(e['g'].centroid.coords[0]); r = []
    for A, B in zip(mr[:-1], mr[1:]):
        d = B-A; L_ = np.hypot(*d); n = np.array([d[1], -d[0]])/L_
        if np.dot((A+B)/2-c, n) < 0: n = -n
        r.append(((A+B)/2, n, L_))
    return r
for e in monus:
    nom, rumbos, alto, _, _ = e['icono']; asp = ICO[nom][4]; ld = lados_de(e)
    if rumbos == '?':                                           # las iglesias: el lado corto con más sitio delante
        def hueco(l): return sum(libre(*(l[0]+l[1]*s), 1.) for s in (3, 6, 10, 15, 22))-(.5 if l[2] > 1.3*min(q[2] for q in ld) else 0)
        elegidos = [max(ld, key=hueco)]
    else: elegidos = [max(ld, key=lambda l: np.dot(l[1], RUMBO[r])) for r in rumbos]
    if nom == 'capitol':                                        # planta en cuña con la proa hacia Callao: la lámina se dobla en tres (un lado, la proa, el otro lado), pegada a las fachadas, sin salirse a la Gran Vía
        Q_ = np.asarray(orient(e['g'].simplify(1.5), 1.).exterior.coords); c_ = np.asarray(e['g'].centroid.coords[0]); ld = []
        for A, B in zip(Q_[:-1], Q_[1:]):
            d = B-A; L_ = np.hypot(*d); n = np.array([d[1], -d[0]])/L_; n = -n if np.dot((A+B)/2-c_, n) < 0 else n; ld.append((A, B, n, L_))
        pr = Q_[:-1][np.argmax(Q_[:-1, 0])]; lad = sorted([l for l in ld if l[3] > 20 and min(np.hypot(*(l[0]-pr)), np.hypot(*(l[1]-pr))) < 9], key=lambda l: l[2][1])    # los dos lados largos que llegan a la proa: el del norte y el del sur
        ex = [(l[0] if np.hypot(*(l[0]-pr)) < np.hypot(*(l[1]-pr)) else l[1], l[1] if np.hypot(*(l[0]-pr)) < np.hypot(*(l[1]-pr)) else l[0], l[2]) for l in (lad[0], lad[-1])]
        hh = alto; an_ = hh*asp; pn, ps = ex[0][0], ex[1][0]; fr = np.hypot(*(pn-ps)); f_ = min(.5, fr/an_); ll = an_*(1-f_)/2; ne = np.array([1., 0.])
        nt = np.array([(pn-ps)[1], -(pn-ps)[0]])/fr; nt = -nt if np.dot(nt, (pn+ps)/2-c_) < 0 else nt
        V_ = np.asarray(e['g'].exterior.segmentize(.5).coords)
        def fuera(C, n, an):                                    # la lámina, por delante de la pared de verdad (el contorno simplificado se come los picos)
            t = np.array([n[1], -n[0]]); q = V_[np.abs((V_-C)@t) < an/2+.3]; return C+n*(max(0., float(((q-C)@n).max()) if len(q) else 0.)+.35)
        for (p0, p1, n), uu in zip(ex, (((1+f_)/2, 1.), (0., (1-f_)/2))): d = (p1-p0)/np.hypot(*(p1-p0)); icono(nom, fuera(p0+d*ll/2, n, ll), n, ll, hh, 0., uu)
        icono(nom, fuera((pn+ps)/2, nt, fr), nt, fr+1.2, hh, 0., ((1-f_)/2, (1+f_)/2)); postal(RENOMBRA.get(e['nombre'], e['nombre']), *((pn+ps)/2+nt*11)); print('  Capitol: proa en', np.round(pr, 1).tolist(), 'frente', round(fr, 1)); continue
    for k_, (m, n, L_) in enumerate(elegidos):
        if nom == 'sanmiguel': w, hh = L_+.6, alto
        else: w = min(L_+1., alto*asp*1.3); hh = min(alto, w/asp) if k_ == 0 else alto      # los demás lados, a la misma altura aunque se estrechen
        icono(nom, m+n*.4, n, w, hh)
        if k_ == 0: postal(RENOMBRA.get(e['nombre'], e['nombre']), *(m+n*9))
    print(' ', e['nombre'], nom, [np.round(l[1], 1).tolist() for l in elegidos])
# el reloj de la Puerta del Sol y los chapiteles de los Austrias
e = next(e for e in edif if e.get('mon') == 'm0'); m, n, L_ = max(lados_de(e), key=lambda l: np.dot(l[1], (0, -1))); estatua('reloj', *(m-n*3.), 9., e['h'], r=0); postal('Reloj de la Puerta del Sol', *(m+n*10))
e = next(e for e in edif if e.get('mon') == 'm1'); m, n, L_ = max(lados_de(e), key=lambda l: np.dot(l[1], (1, 0))); postal('Palacio Real', *(m+n*12))
for n_ in ('Casa de la Villa', 'Palacio de Santa Cruz'):
    for e in edif:
        if e['nombre'] == n_ and e['g'].area > 800:
            mr = np.asarray(e['g'].minimum_rotated_rectangle.exterior.coords)[:-1]; c = mr.mean(0)
            for q_ in mr:
                p_ = q_+(c-q_)/np.hypot(*(c-q_))*4.
                if e['g'].contains(Point(*p_)): estatua('chapitel', *p_, 11., e['h'], r=0)
print(len(ico), 'láminas de monumentos y estatuas', len(postales), 'postales')
