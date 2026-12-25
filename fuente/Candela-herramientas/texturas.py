"""Texturas -> ../Candela/datos: atlas.png (fachadas, tejados y rótulos; alfa = cuánto se tiñe con el color del edificio)
y suelos repetibles (asfalto, acera, hierba, arena). Celdas de 256 px; CEL dice qué hay en cada una."""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
AQUI = os.path.dirname(os.path.abspath(__file__)); D = os.path.join(AQUI, '..', 'Candela', 'datos')
FU = os.path.join(AQUI, '..', 'Candela', 'font', 'baloo2-bold.ttf')
N = 256; K = 2; S = N*K                                       # se pinta al doble
CEL = {n: i for i, n in enumerate("""pared verde azul madera persiana balcon arco moderna
tienda cafe portal cierre bajo tienda2 portal2 zocalo
oficina chapa porton ladrillo ladrillov hormigon piedra seto
teja baldosa grava tejachapa solar claraboya toldo tablones
r0 r1 r2 r3 r4 r5 r6 r7
r8 r9 r10 r11 r12 r13 r14 r15
piscina contenedor pista cartel cartel2 ropa puertacasa ventanuco
flores pescaderia libros barberia moda heladeria fruteria taberna
vceleste vreja volivo vbalcon pverde proja vcristal porton2
pared2 hiedra cartel3 cartel4 pizarra""".split())}
NUEVAS = 64-8                                                  # desde esta celda, solo hay imagen generada: las pone laminas.py
ROTULOS = [('PANADERÍA LOLA', '#8a3b1c', '#ffe9c4'), ('BAR EL ANCLA', '#143a5a', '#ffffff'), ('TALLER PACO', '#c9a21a', '#1c1c1c'), ('ULTRAMARINOS', '#1f5a3a', '#f7e7b0'),
           ('HOTEL CANDELA', '#7a1f3a', '#ffe3a0'), ('FARMACIA', '#0e8a4a', '#ffffff'), ('CINE MIRAMAR', '#b3261e', '#fff2c0'), ('PELUQUERÍA', '#d86a94', '#ffffff'),
           ('LIBRERÍA', '#3c3a6a', '#ffe9c4'), ('PESCADOS', '#1c6f8f', '#ffffff'), ('HELADOS', '#f08a9a', '#ffffff'), ('DISCOS', '#1a1a1f', '#ffcf3a'),
           ('FRUTERÍA', '#3f8a2a', '#fff6c8'), ('ZAPATOS', '#5a3a22', '#ffe0b0'), ('CAFÉ SOL', '#e08a1a', '#40200a'), ('MERCERÍA', '#6a2f7a', '#ffe3ff')]
r = np.random.default_rng(4)

class Celda:
    def __init__(s, base=(236, 234, 228), tinte=255, ruido=5):
        n = r.normal(0, 1, (S//8, S//8)); g = np.asarray(Image.fromarray(n.astype('f4')).resize((S, S), Image.BICUBIC))*ruido+r.normal(0, ruido*.6, (S, S))
        s.im = Image.fromarray(np.clip(np.array(base)[None, None]+g[..., None], 0, 255).astype('u1')); s.t = Image.new('L', (S, S), tinte)
        s.d = ImageDraw.Draw(s.im); s.dt = ImageDraw.Draw(s.t)
    def r(s, x0, y0, x1, y1, c, t=0):
        q = [v*S for v in (x0, y0, x1, y1)]; q[2] = max(q[2], q[0]+1); q[3] = max(q[3], q[1]+1); s.d.rectangle(q, fill=c); s.dt.rectangle(q, fill=t)
    def sombra(s, x0, y0, x1, y1, a=70, d=.02):               # hueco: sombra arriba y a la izquierda
        m = Image.new('L', (S, S), 0); ImageDraw.Draw(m).rectangle([(x0+d)*S, (y0+d)*S, (x1+d)*S, (y1+d)*S], fill=a); m = m.filter(ImageFilter.GaussianBlur(5))
        s.im.paste((60, 50, 50), mask=m); s.d = ImageDraw.Draw(s.im)
    def cristal(s, x0, y0, x1, y1, cortina=True, claro=0):
        h = int((y1-y0)*S); w = int((x1-x0)*S)
        t = np.linspace(0, 1, h)[:, None, None]; g = (np.array([118, 158, 186])*(1-t)+np.array([42, 60, 80])*t)*(1+claro)*np.ones((1, w, 1))
        yy, xx = np.mgrid[:h, :w]; g += (((xx+yy*.7)/w*2.2 % 1) < .22)[..., None]*26
        s.im.paste(Image.fromarray(np.clip(g, 0, 255).astype('u1')), (int(x0*S), int(y0*S))); s.d = ImageDraw.Draw(s.im); s.dt.rectangle([x0*S, y0*S, x1*S, y1*S], fill=0)
        if cortina and r.random() < .7:
            q = (x1-x0)*.24
            for a, b in ((x0, x0+q), (x1-q, x1)): s.r(a, y0, b, y1, (214, 206, 190)); s.r((a+b)/2, y0, (a+b)/2+.004, y1, (180, 172, 158))
    def marco(s, x0, y0, x1, y1, c=(245, 243, 236), g=.016, cruz=1, barra=1):
        for a in ((x0, y0, x1, y0+g), (x0, y1-g, x1, y1), (x0, y0, x0+g, y1), (x1-g, y0, x1, y1)): s.r(*a, c)
        for i in range(cruz): x = x0+(x1-x0)*(i+1)/(cruz+1); s.r(x-g/2, y0, x+g/2, y1, c)
        for i in range(barra): y = y0+(y1-y0)*(i+1)/(barra+1); s.r(x0, y-g/2, x1, y+g/2, c)
    def lamas(s, x0, y0, x1, y1, c):
        s.r(x0, y0, x1, y1, c); o = tuple(int(v*.66) for v in c); n = int((y1-y0)/.034)
        for i in range(1, n): y = y0+(y1-y0)*i/n; s.r(x0+.012, y, x1-.012, y+.010, o)
    def suma(s, f): s.im = Image.fromarray(np.clip(np.asarray(s.im)*f[..., None], 0, 255).astype('u1')); s.d = ImageDraw.Draw(s.im)

def ventana(cont=None, abierta=True, x0=.33, x1=.67, y0=.20, y1=.72, marco=(245, 243, 236)):
    c = Celda(); c.r(x0-.03, y0-.035, x1+.03, y1+.03, (250, 247, 240), 90); c.cristal(x0, y0, x1, y1); c.sombra(x0-.02, y0-.02, x1, y0+.02, 120); c.marco(x0, y0, x1, y1, marco)
    c.r(x0-.05, y1+.02, x1+.05, y1+.055, (240, 236, 226), 60); c.r(x0-.04, y1+.055, x1+.04, y1+.07, (150, 142, 134), 120)
    if cont:
        w = (x1-x0)/2
        if abierta:
            for a in (x0-w-.012, x1+.012): c.sombra(a, y0, a+w, y1, 80, .015); c.lamas(a, y0-.01, a+w, y1+.01, cont)
        else: c.lamas(x0, y0, x0+w-.004, y1, cont); c.lamas(x0+w+.004, y0, x1, y1, cont)
    return c
def oculta(f, base=(236, 234, 228), **k): c = Celda(base, **k); f(c); return c
def ladrillo(c, col=(172, 92, 66)):
    n = 20; h = S/n
    for j in range(n):
        for i in range(-1, 7):
            x = (i+(j % 2)*.5)*S/6; v = r.uniform(.84, 1.12); c.d.rectangle([x+2, j*h+2, x+S/6-2, j*h+h-2], fill=tuple(int(min(255, q*v)) for q in col))
def escaparate(c, marcoc, luces):
    c.r(.05, .16, .95, .96, marcoc); c.cristal(.08, .19, .66, .88, False, .25); c.cristal(.70, .19, .92, .94, False, .15)
    for i in range(9):
        x = .11+i*.06; h = r.uniform(.06, .22); c.r(x, .88-h, x+.045, .88, luces[i % len(luces)])
    c.r(.08, .60, .66, .612, (90, 80, 70)); 
    for i in range(8): x = .12+i*.066; h = r.uniform(.05, .13); c.r(x, .60-h, x+.04, .60, luces[(i*2+1) % len(luces)])
    c.r(.885, .52, .90, .64, (240, 220, 150)); c.marco(.08, .19, .66, .88, marcoc, .014, 1, 0)
def zocalo(c, col=(120, 112, 106)): c.r(0, .84, 1, 1, col, 60); c.r(0, .835, 1, .845, (90, 84, 80), 60)

def pinta(n):
    if n == 'pared': return Celda()
    if n == 'verde': return ventana((52, 104, 78))
    if n == 'azul': return ventana((58, 104, 150))
    if n == 'madera': return ventana((134, 84, 48), abierta=False)
    if n == 'persiana':
        c = ventana(None, x0=.26, x1=.74); c.lamas(.26, .20, .74, .20+.52*.45, (222, 214, 196)); return c
    if n == 'balcon':
        c = Celda(); c.r(.27, .10, .73, 1, (250, 247, 240), 90); c.cristal(.30, .13, .70, .97); c.sombra(.28, .11, .7, .15, 120); c.marco(.30, .13, .70, 1, (240, 236, 226), .018, 1, 2)
        for a in (.13, .715): c.lamas(a, .12, a+.155, .985, (62, 98, 84))
        return c
    if n == 'arco':
        c = Celda(); c.d.ellipse([.30*S, .10*S, .70*S, .50*S], fill=(250, 246, 236)); c.dt.ellipse([.30*S, .10*S, .70*S, .50*S], fill=60); c.r(.30, .30, .70, .76, (250, 246, 236), 60)
        c.d.ellipse([.34*S, .14*S, .66*S, .46*S], fill=(84, 112, 136)); c.dt.ellipse([.34*S, .14*S, .66*S, .46*S], fill=0); c.cristal(.34, .30, .66, .73, False); c.marco(.34, .30, .66, .73, (110, 74, 48), .016, 1, 1); return c
    if n == 'moderna':
        c = Celda(); c.r(.07, .20, .93, .74, (70, 74, 80)); c.cristal(.09, .22, .91, .72); c.marco(.09, .22, .91, .72, (225, 228, 230), .012, 2, 0); c.sombra(.07, .18, .93, .22, 110); return c
    if n in ('tienda', 'tienda2', 'cafe'):
        c = Celda(); m = {'tienda': (96, 52, 34), 'tienda2': (36, 78, 92), 'cafe': (30, 52, 44)}[n]
        escaparate(c, m, {'tienda': [(214, 150, 80), (236, 206, 140), (170, 90, 50), (240, 230, 210)], 'tienda2': [(230, 90, 80), (90, 170, 210), (250, 220, 90), (240, 240, 240), (120, 190, 110)], 'cafe': [(240, 210, 150), (150, 80, 50), (200, 220, 210)]}[n]); zocalo(c) if n == 'tienda' else None; return c
    if n == 'portal':
        c = Celda(); zocalo(c); c.r(.28, .16, .72, 1, (226, 214, 192), 40); c.r(.33, .21, .67, 1, (112, 66, 38))
        for a in (.355, .515):
            for y0, y1 in ((.26, .46), (.50, .70), (.74, .94)): c.r(a, y0, a+.13, y1, (92, 52, 28)); c.r(a+.01, y0+.012, a+.12, y1-.004, (128, 78, 46))
        c.r(.497, .21, .503, 1, (60, 34, 20)); c.r(.52, .60, .535, .64, (230, 196, 90)); c.sombra(.30, .18, .67, .22, 130); return c
    if n == 'portal2':
        c = Celda(); c.r(.20, .14, .80, 1, (60, 64, 70)); c.cristal(.23, .18, .77, .98, False, .1); c.marco(.23, .18, .77, 1, (200, 204, 208), .014, 1, 0); return c
    if n in ('cierre', 'porton'):
        c = Celda(); a, b, t = (.08, .92, .18) if n == 'cierre' else (.03, .97, .08)
        c.r(a, t, b, 1, (150, 156, 162) if n == 'cierre' else (70, 108, 128))
        for i in range(40):
            y = t+(1-t)*i/40; c.r(a, y, b, y+.004, (104, 110, 116) if n == 'cierre' else (46, 78, 96))
        if n == 'cierre':                                      # pintada
            for k, col in enumerate([(230, 70, 110), (60, 180, 200), (250, 210, 60)]):
                p = [((.2+.13*i)*S, (.62+.16*np.sin(i*2.1+k)+k*.03)*S) for i in range(6)]; c.d.line(p, fill=col, width=13, joint='curve')
        else: c.r(.48, .08, .52, 1, (46, 78, 96)); c.r(.03, .74, .97, .80, (236, 200, 60))
        return c
    if n == 'bajo': c = ventana(None, x0=.34, x1=.66, y0=.26, y1=.62, marco=(90, 60, 40)); zocalo(c); [c.r(x, .26, x+.008, .62, (50, 50, 54)) for x in (.38, .43, .485, .54, .60)]; return c
    if n == 'zocalo': c = Celda(); zocalo(c); return c
    if n == 'oficina':
        c = Celda((120, 130, 138), 120)
        for i in range(3):
            for j in range(2): c.cristal(.02+i*.327, .03+j*.49, .31+i*.327, .47+j*.49, False, r.uniform(-.05, .35))
        return c
    if n in ('chapa', 'tejachapa', 'contenedor'):
        c = Celda((222, 224, 226)); x = np.arange(S)/S; k = {'chapa': 18, 'tejachapa': 12, 'contenedor': 14}[n]
        f = .90+.13*np.sin(x*2*np.pi*k); c.suma(np.broadcast_to(f, (S, S)))
        if n == 'chapa': zocalo(c, (110, 108, 104))
        if n == 'contenedor': [c.r(*q, (170, 172, 176), 255) for q in ((0, 0, 1, .05), (0, .95, 1, 1))]
        if n == 'tejachapa': c.r(0, .97, 1, 1, (150, 150, 154), 255)
        return c
    if n in ('ladrillo', 'ladrillov'):
        c = Celda((206, 196, 184), 0); ladrillo(c)
        if n == 'ladrillov': c.r(.26, .16, .74, .76, (232, 226, 214)); c.cristal(.29, .19, .71, .73); c.marco(.29, .19, .71, .73, (240, 238, 230), .016, 1, 1)
        return c
    if n == 'hormigon':
        c = Celda((196, 194, 188), 150, 7); c.r(0, .49, 1, .496, (150, 148, 142), 150); c.r(.49, 0, .496, 1, (150, 148, 142), 150); return c
    if n == 'piedra':
        c = Celda((150, 140, 126), 60)
        for j in range(8):
            x = -r.uniform(0, .1)
            while x < 1: w = r.uniform(.10, .22); v = r.uniform(.85, 1.15); c.r(max(0, x+.006), j/8+.006, min(1, x+w-.006), (j+1)/8-.006, tuple(int(q*v) for q in (204, 188, 160)), 60); x += w
        return c
    if n == 'seto':
        c = Celda((88, 140, 62), 255, 16)
        for _ in range(1500): x, y = r.random(2)*S; q = r.uniform(3, 8); v = r.uniform(.6, 1.5); c.d.ellipse([x-q, y-q, x+q, y+q], fill=tuple(int(min(255, p*v)) for p in (98, 160, 66)))
        return c
    if n == 'teja':
        c = Celda((214, 128, 92), 200, 4); yy, xx = np.mgrid[:S, :S]/S; k = 13; f = .74+.34*np.abs(np.sin(xx*np.pi*k)); fil = yy*9 % 1; f = f*(.80+.26*fil); f[fil < .06] *= .7
        v = r.uniform(.84, 1.14, (9, k+1)); f = f*v[(yy*9).astype(int), (xx*k).astype(int)]; c.suma(f); return c
    if n == 'baldosa':
        c = Celda((206, 150, 122), 200, 4); k = 10
        for j in range(k):
            for i in range(k): v = r.uniform(.92, 1.06); c.r(i/k+.004, j/k+.004, (i+1)/k-.004, (j+1)/k-.004, tuple(int(q*v) for q in (216, 160, 130)), 200)
        return c
    if n == 'grava': return Celda((186, 182, 174), 120, 15)
    if n == 'solar':
        c = Celda((190, 194, 200), 0)
        for i in range(2):
            for j in range(3):
                x, y = .02+i*.49, .02+j*.327; c.r(x, y, x+.47, y+.31, (24, 40, 86))
                for q in range(1, 6): c.r(x+q*.078, y, x+q*.078+.004, y+.31, (74, 96, 146))
                for q in range(1, 4): c.r(x, y+q*.078, x+.47, y+q*.078+.004, (74, 96, 146))
        return c
    if n == 'claraboya': c = Celda((150, 156, 160), 0); [c.cristal(.04+i*.32, .05, .33+i*.32, .95, False, .3) for i in range(3)]; return c
    if n == 'toldo':
        c = Celda((248, 244, 234), 0)
        for i in range(5): c.r(i/5, 0, i/5+.1, 1, (244, 242, 238), 255)
        return c
    if n == 'tablones':
        c = Celda((168, 124, 82), 60, 6)
        for i in range(9): c.suma(np.where((np.arange(S)//(S//9) == i), r.uniform(.86, 1.1), 1.)[:, None]*np.ones((1, S))); c.r(0, i/9, 1, i/9+.006, (84, 58, 38))
        return c
    if n == 'piscina':
        c = Celda((70, 190, 214), 0, 3)
        for i in range(12): c.r(0, i/12, 1, i/12+.003, (110, 214, 230)); c.r(i/12, 0, i/12+.003, 1, (110, 214, 230))
        for _ in range(60): x, y = r.random(2); w = r.uniform(.04, .12); c.d.arc([x*S, y*S, (x+w)*S, (y+w*.5)*S], 190, 350, fill=(196, 244, 250), width=4)
        return c
    if n == 'pista': return Celda((186, 92, 62), 0, 4)
    if n in ('cartel', 'cartel2'):
        a = n == 'cartel'; c = Celda((40, 150, 190) if a else (246, 186, 60), 0, 1)
        if a: c.d.ellipse([.55*S, .10*S, .90*S, .45*S], fill=(255, 220, 90)); c.d.polygon([(0, .8*S), (.35*S, .55*S), (.7*S, .82*S), (S, .66*S), (S, S), (0, S)], fill=(20, 96, 140)); t = 'VEN A CANDELA'
        else: c.d.ellipse([.30*S, .34*S, .70*S, .74*S], fill=(236, 90, 50)); c.d.rectangle([.46*S, .24*S, .54*S, .36*S], fill=(60, 130, 60)); t = 'NARANJINA'
        f = ImageFont.truetype(FU, int(S*.115 if a else S*.17)); w = c.d.textlength(t, font=f); c.d.text(((S-w)/2, S*(.02 if a else .76)), t, font=f, fill=(255, 255, 255)); return c
    if n == 'ropa': return Celda((245, 245, 245), 255, 2)
    if n == 'puertacasa': c = Celda(); c.r(.30, .20, .70, 1, (250, 247, 240)); c.r(.34, .24, .66, 1, (46, 104, 130)); c.cristal(.40, .30, .60, .52, False); c.r(.60, .62, .62, .66, (240, 210, 110)); return c
    if n == 'ventanuco': return ventana(None, x0=.40, x1=.60, y0=.30, y1=.55)
    raise KeyError(n)

def atlas():
    A = Image.new('RGBA', (N*8, N*16))
    for n, i in CEL.items():
        if n[0] == 'r' and n[1:].isdigit() or i >= NUEVAS: continue
        c = pinta(n); im = c.im.resize((N, N), Image.LANCZOS).convert('RGBA'); im.putalpha(c.t.resize((N, N), Image.BOX)); A.paste(im, (i % 8*N, i//8*N))   # color y alfa por separado: si no, se pierde el color donde alfa = 0
    for k, (t, fondo, tinta) in enumerate(ROTULOS):            # rótulos 4:1 en las filas 4 y 5: 512x128 cada uno
        im = Image.new('RGB', (1024, 256), fondo); d = ImageDraw.Draw(im); d.rectangle([14, 14, 1009, 241], outline=tinta, width=6); s = 190
        while True:
            f = ImageFont.truetype(FU, s); w = d.textlength(t, font=f)
            if w < 930: break
            s -= 4
        d.text((512-w/2, 134), t, font=f, fill=tinta, anchor='lm'); im = im.resize((512, 128), Image.LANCZOS).convert('RGBA'); im.putalpha(0)
        A.paste(im, (k % 4*512, 4*N+k//4*128))
    A.save(f'{D}/atlas.png')

def ruidop(n, k, seed):                                        # ruido repetible
    q = np.random.default_rng(seed).normal(0, 1, (k, k)).astype('f4'); q = np.tile(q, (3, 3)); im = Image.fromarray(q).resize((n*3, n*3), Image.BICUBIC); return np.asarray(im)[n:2*n, n:2*n]
def guarda(a, n): Image.fromarray(np.clip(a, 0, 255).astype('u1')).save(f'{D}/{n}.jpg', quality=88)
def suelos():
    n = 1024
    f = ruidop(n, 256, 1)*6+ruidop(n, 512, 2)*7+ruidop(n, 16, 3)*4+ruidop(n, 5, 5)*3
    a = np.array([112, 112, 117])[None, None]+f[..., None]
    im = Image.fromarray(np.clip(a, 0, 255).astype('u1')); d = ImageDraw.Draw(im); q = np.random.default_rng(8)
    for _ in range(7):                                         # grietas selladas
        x, y = q.random(2)*n; an = q.random()*6.28; p = [(x, y)]
        for _ in range(14): an += q.normal(0, .45); x += np.cos(an)*22; y += np.sin(an)*22; p.append((x, y))
        if all(6 < u < n-6 for w in p for u in w): d.line(p, fill=(84, 84, 90), width=3)
    for x, y, w, h in ((120, 600, 210, 130), (640, 180, 150, 240)): im.paste(Image.fromarray(np.clip(np.asarray(im.crop((x, y, x+w, y+h)))*.95, 0, 255).astype('u1')), (x, y))
    im.save(f'{D}/asfalto.jpg', quality=88)
    n = 512; f = ruidop(n, 128, 11)*4+ruidop(n, 8, 12)*3; a = np.array([204, 194, 178])[None, None]+f[..., None]; k = 8; c = n//k
    v = q.normal(1, .035, (k, k)); a = a*np.kron(v, np.ones((c, c)))[..., None]; yy, xx = np.mgrid[:n, :n]; j = (xx % c < 3) | (yy % c < 3); a[j] = a[j]*.80
    guarda(a, 'acera')
    f = ruidop(n, 256, 21)*12+ruidop(n, 64, 22)*9+ruidop(n, 7, 23)*7; guarda(np.array([104, 140, 62])[None, None]+f[..., None]*np.array([1, 1, .6]), 'hierba')
    f = ruidop(n, 256, 31)*7+ruidop(n, 24, 32)*5; yy = np.arange(n)[:, None]/n; f = f+4*np.sin(yy*2*np.pi*9+ruidop(n, 6, 33)*1.2); guarda(np.array([232, 208, 158])[None, None]+f[..., None], 'arena')
    a = np.full((n, n, 3), (150, 140, 128.)); im = Image.fromarray(a.astype('u1')); d = ImageDraw.Draw(im)   # plaza: adoquines en damero con cenefa
    k = 8; c = n//k
    for j in range(k):
        for i in range(k):
            b = (214, 186, 152) if (i+j) % 2 else (188, 148, 122)
            for y in range(2):
                for x in range(2): v = q.normal(1, .04); d.rectangle([i*c+x*c//2+2, j*c+y*c//2+2, i*c+(x+1)*c//2-2, j*c+(y+1)*c//2-2], fill=tuple(int(min(255, p*v)) for p in b))
    guarda(np.asarray(im)+ruidop(n, 200, 41)[..., None]*4, 'plaza')
if __name__ == '__main__': atlas(); suelos()
