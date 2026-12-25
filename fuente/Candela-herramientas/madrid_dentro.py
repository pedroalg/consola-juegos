# Interiores pintados (lo ejecuta madrid.py después de madrid_iconos.py): la pared del fondo de cada sala (dentro.jpg, malla dentro.bin) y sus muebles recortados (en iconos)
DEN = json.load(open(os.path.join(AQUI, 'dentro.json'))); den = []
def pared(nom, x0, y0, ancho=14., alto=4.6):
    u0, v0, u1, v1, _ = DEN[nom]; k = [0, 1, 2, 0, 2, 3]; o = np.zeros(6, F); y = y0+.03
    o['p'] = np.array([(x0, y, Z+alto), (x0+ancho, y, Z+alto), (x0+ancho, y, Z), (x0, y, Z)])[k]; o['n'] = (128, 255, 150, 255); o['c'] = (190, 190, 190, 255)
    o['uv'] = np.array([(u0, v0), (u1, v0), (u1, v1), (u0, v1)])[k]; den.append(o)
ALTO_M = dict(mesa=1.1, barril=1.3, taburete=.85, palmera=2.0, gondola=1.75, fruta=1.3, carrito=1.0, nevera=2.0, expositor=1.7, postales=1.7, vitrina=1.2, busto=1.25, cordon=1.0, cajero=1.75, asiento=.9, registradora=1.35)
CRUZ_M = set('barril taburete palmera postales busto'.split())
def mueble_p(nom, x, y, choca=True):
    h = ALTO_M[nom]; w = h*ICO[nom][4]
    if nom in CRUZ_M: estatua(nom, x, y, h, Z, 0., 0)
    else: icono(nom, (x, y), (0., 1.), w, h, Z)
    if choca: r = min(w, 1.2)/2; cajas.append((x-r, y-.3, x+r, y+.3))
MUEBLES = dict(
    bar=[('mesa', 2.2, 5.6), ('mesa', 2.6, 8.0), ('mesa', 5.2, 6.6), ('barril', 12.6, 8.4), ('barril', 1.0, 3.0), ('taburete', 9.0, 3.9), ('taburete', 10.2, 3.9), ('taburete', 11.8, 3.9), ('palmera', 13.2, 5.2), ('mesa', 10.8, 6.8)],
    tienda=[('fruta', 2.0, 4.6), ('fruta', 4.2, 4.6), ('fruta', 2.0, 7.4), ('barril', 5.4, 7.6), ('gondola', 11.2, 7.0), ('palmera', 13.2, 8.8), ('registradora', 7.4, 2.9), ('barril', 1.0, 2.6)],
    super=[('gondola', 2.0, 4.4), ('gondola', 4.4, 4.4), ('gondola', 2.0, 7.0), ('gondola', 4.4, 7.0), ('fruta', 10.2, 7.2), ('fruta', 12.2, 7.2), ('nevera', 1.0, 1.6), ('nevera', 2.6, 1.6), ('nevera', 4.2, 1.6), ('carrito', 9.4, 9.0), ('carrito', 6.2, 5.6)],
    farmacia=[('expositor', 2.0, 4.8), ('expositor', 4.4, 4.8), ('expositor', 2.0, 7.6), ('palmera', 13.2, 8.8), ('asiento', 11.4, 7.6), ('expositor', 5.6, 2.2), ('postales', 12.8, 4.6)],
    estanco=[('postales', 2.0, 5.0), ('postales', 4.0, 6.6), ('postales', 12.6, 5.2), ('expositor', 2.2, 8.0), ('palmera', 13.2, 8.8), ('registradora', 7.2, 2.9), ('barril', 1.0, 2.6)],
    joyeria=[('vitrina', 2.4, 5.4), ('vitrina', 11.6, 5.4), ('vitrina', 7.0, 6.4), ('busto', 1.2, 2.6), ('busto', 12.8, 2.6), ('palmera', 1.0, 8.8), ('palmera', 13.0, 8.8), ('cordon', 4.6, 8.6)],
    sucursal=[('cordon', 4.2, 5.4), ('cordon', 6.6, 5.4), ('cordon', 9.0, 5.4), ('cajero', 1.0, 4.2), ('cajero', 1.0, 6.4), ('asiento', 11.6, 7.8), ('palmera', 13.2, 4.4), ('palmera', 13.2, 9.0)],
    banco=[('cordon', 3.6, 5.2), ('cordon', 6.0, 5.2), ('cordon', 8.4, 5.2), ('cordon', 3.6, 7.0), ('cordon', 6.0, 7.0), ('cordon', 8.4, 7.0), ('cajero', 13.0, 4.4), ('cajero', 13.0, 6.6), ('asiento', 2.2, 8.6), ('palmera', 1.0, 4.2), ('palmera', 13.2, 9.0)])
for clase, base, x0, y0 in SALAS:
    pared('banco' if clase == 'sucursal' else clase, x0, y0)
    for nom, a, b in MUEBLES[clase]: mueble_p(nom, x0+a, y0+b)
print(len(den), 'paredes pintadas en', len(SALAS), 'salas')
