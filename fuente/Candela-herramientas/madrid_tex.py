"""Fachadas y mobiliario de Madrid pintados (láminas de ElevenLabs) -> ../Candela/datos/fachadas.jpg, hojas.png y madrid_tex.json.
python3 madrid_tex.py [carpeta de láminas]   (por defecto /mnt/project-files/candela/imagenes-originales/madrid2)
Cada fachada es un alzado de 4 vanos; se corta en filas (cornisa+último piso, pisos medios, principal, bajo) y cada fila en 4 celdas
de 256 px que van a la mitad derecha del atlas (el juego junta atlas.png y fachadas.jpg al cargar). Después: python3 madrid.py"""
import sys, os, json, numpy as np
from PIL import Image
O = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/candela/imagenes-originales/madrid2'
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Candela', 'datos'); N = 256; M = 6
# filas en % de la altura: última planta (con la cornisa, que ocupa `c` %), medias, principal y bajo
EST = {'austrias': dict(top=(0, 23), c=4.5, med=[(23, 45.7)], pri=(45.7, 69.5), bajo=(69.5, 97)),
       'castizo': dict(top=(0, 26), c=5, med=[(26, 49)], pri=(49, 70), bajo=(70, 97.5)),
       'salmon': dict(top=(0, 25), c=4, med=[(25, 48.5)], pri=(48.5, 70.5), bajo=(70.5, 98.5)),
       'burgues': dict(top=(0, 26), c=5.5, med=[(26, 47.5)], pri=(47.5, 69.5), bajo=(69.5, 98.5)),
       'crema': dict(top=(0, 27.5), c=4, med=[], pri=(43.5, 67.5), bajo=(67.5, 98)),
       'granvia': dict(top=(0, 34), c=9, med=[], pri=(34, 63.5), bajo=(63.5, 96)),
       'banco': dict(top=(0, 27.5), c=8.5, med=[(27.5, 47.5)], pri=(47.5, 68.5), bajo=(68.5, 97)),
       'bloque': dict(top=(0, 23.5), c=4, med=[(23.5, 45.5)], pri=(45.5, 68.5), bajo=(68.5, 96.5))}
A = np.zeros((4096, 2048, 3), 'u1'); info = {}; k = 0
for n, e in EST.items():
    im = Image.open(f'{O}/{n}.png').convert('RGB'); W, H = im.size; a = np.asarray(im); a3 = np.concatenate([a, a, a], 1)      # se repite a los lados: el margen de cada celda sale del vano vecino
    filas = [('top', e['top'])]+[('med%d' % i, r) for i, r in enumerate(e['med'])]+[('pri', e['pri']), ('bajo', e['bajo'])]; info[n] = {'cornisa': e['c']/(e['top'][1]-e['top'][0]), 'med': len(e['med'])}
    for nom, (y0, y1) in filas:
        info[n][nom] = k; Y0, Y1 = int(y0*H/100), int(y1*H/100)
        for b in range(4):
            x0, x1 = W+b*W/4, W+(b+1)*W/4; mx = (x1-x0)*M/(N-2*M); my = (Y1-Y0)*M/(N-2*M)
            c = Image.fromarray(a3).crop((int(x0-mx), int(max(0, Y0-my)), int(x1+mx), int(min(H, Y1+my)))).resize((N, N), Image.LANCZOS)
            A[k//8*N:k//8*N+N, k % 8*N:k % 8*N+N] = np.asarray(c); k += 1
# más bajos comerciales y portales (0.25): dos láminas de 4 × 4 escaparates, cada uno un vano entero con su granito alrededor.
# Los 8 primeros caben en la última fila de fachadas.jpg; los otros 24 van abajo a la izquierda, en atlas.png (y >= 3328, que Madrid no usaba).
O3 = os.path.join(os.path.dirname(O.rstrip('/')), 'madrid3')
BAJOS = ['taberna bodega churreria bar ultramarinos fruteria panaderia libreria merceria barberia alpargateria farmacia cierre ferreteria portal1 portal2'.split(),
         'moda almacen cine hotel cafe joyeria perfumeria banco recuerdos bocadillos libros zapateria helados telefonia portal3 teatro'.split()]
at = np.asarray(Image.open(f'{D}/atlas.png').convert('RGBA')).copy(); bajos = {}; kb = 120
for hoja, nombres in zip(('bajos_castizos', 'bajos_comerciales'), BAJOS):
    im = Image.open(f'{O3}/{hoja}.png').convert('RGB'); t = im.width//4
    for i, nom in enumerate(nombres):
        c = np.asarray(im.crop((i % 4*t+3, i//4*t+3, i % 4*t+t-3, i//4*t+t-3)).resize((N-2*M, N-2*M), Image.LANCZOS)); c = np.pad(c, ((M, M), (M, M), (0, 0)), mode='edge')
        if kb < 128: A[kb//8*N:kb//8*N+N, kb % 8*N:kb % 8*N+N] = c
        else: j = kb-128; y, x = 3328+j//8*N, j % 8*N; at[y:y+N, x:x+N, :3] = c; at[y:y+N, x:x+N, 3] = 255
        bajos[nom] = kb; kb += 1
Image.fromarray(at, 'RGBA').save(f'{D}/atlas.png'); print(len(bajos), 'bajos y portales nuevos')
Image.fromarray(A).save(f'{D}/fachadas.jpg', quality=90); print(k, 'celdas de fachada')

# mobiliario: dos láminas de 16 dibujos recortados, a la derecha de las hojas (hojas.png pasa a 2048 × 2048; se pintan como cartulinas)
MOB = ['fernandina baculo semaforo buzon papelera banco metro marquesina quiosco iglu bolardo once prohibido paso terraza contenedor'.split(),
       'valla barrera cono obras jersey saca excavadora arena boca reja parquimetro bicis fuente columna cortada vallaobra'.split()]
from scipy import ndimage
h = Image.open(f'{D}/hojas.png').convert('RGBA').crop((0, 0, 1024, 1024)); o = Image.new('RGBA', (2048, 2048)); o.paste(h, (0, 0)); mob = {}
for hoja, nombres in enumerate(MOB):
    m = Image.open(f'{O}/mobiliario{"2" if hoja else ""}.png').convert('RGBA'); t = m.width//4
    for i, nom in enumerate(nombres):
        c = m.crop((i % 4*t, i//4*t, i % 4*t+t, i//4*t+t)); al = np.asarray(c)[..., 3]; bb = Image.fromarray((al > 40).astype('u1')*255).getbbox(); c = c.crop(bb); e = (N-2*M)/max(c.size)
        s = (max(1, round(c.width*e)), max(1, round(c.height*e))); q = np.asarray(c.resize(s, Image.LANCZOS)).astype('f4'); q[..., 3] = np.clip((q[..., 3]-70)*2.2, 0, 255)
        x = 1024+i % 4*N+(N-s[0])//2; y = hoja*1024+i//4*N+(N-s[1])-M; o.paste(Image.fromarray(q.astype('u1'), 'RGBA'), (x, y))
        mob[nom] = [x/2048, y/2048, (x+s[0])/2048, (y+s[1])/2048, s[0]/s[1]]
a = np.asarray(o).astype('f4'); d = a[:, 1024:]; al = d[..., 3:]/255; rgb = d[..., :3]*al; den = al.copy()                # el color se extiende por fuera del borde, para que no salga un filo oscuro
for s_ in (2, 6): g = ndimage.gaussian_filter(rgb, (s_, s_, 0)); dn = ndimage.gaussian_filter(den, (s_, s_, 0)); d[..., :3] = np.where(al > .5, d[..., :3], np.where(dn > .02, g/np.maximum(dn, 1e-4), d[..., :3]))
a[:, 1024:] = d; Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA').save(f'{D}/hojas.png')
json.dump({'fachadas': info, 'mobiliario': mob, 'bajos': bajos}, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'madrid_tex.json'), 'w'), indent=1); print('mobiliario', len(mob))
