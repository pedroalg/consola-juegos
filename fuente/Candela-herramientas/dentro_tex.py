"""Interiores pintados (0.16): la pared del fondo de cada local y 16 muebles recortados -> ../Candela/datos/dentro.png y dentro.json (nombre -> u0, v0, u1, v1, ancho/alto)."""
import os, json, numpy as np
from PIL import Image
AQUI = os.path.dirname(os.path.abspath(__file__)); D = os.path.join(AQUI, '..', 'Candela', 'datos'); O = '/mnt/project-files/candela/imagenes-originales/dentro/'
PAR = ['bar', 'tienda', 'farmacia', 'estanco', 'joyeria', 'banco', 'super']
MUE = 'mesa barril taburete palmera gondola fruta carrito nevera expositor postales vitrina busto cordon cajero asiento registradora'.split()
A = Image.new('RGB', (4096, 1536), (120, 110, 100)); J = {}; AW, AH = 1365, 507
for i, n in enumerate(PAR):
    im = Image.open(O+n+'.png').convert('RGB'); w, h = im.size; im = im.crop((0, int(h*.34), w, h)).resize((AW-4, AH-4), Image.LANCZOS)
    x, y = (i % 3)*AW+2, (i//3)*AH+2; A.paste(im, (x, y)); J[n] = [(x+1)/4096, (y+1)/1536, (x+AW-5)/4096, (y+AH-5)/1536, (AW-4)/(AH-4)]
A.save(D+'/dentro.jpg', quality=88); json.dump(J, open(AQUI+'/dentro.json', 'w'))
# los muebles van en el hueco de abajo de iconos.png (hay que pasarlo después de iconos_tex.py)
I = Image.open(D+'/iconos.png').convert('RGBA'); IJ = json.load(open(AQUI+'/iconos.json')); I.paste((0, 0, 0, 0), (0, 1782, 4096, 2048))
m = Image.open(O+'muebles.png').convert('RGBA'); c = m.size[0]//4; y0 = 1786
for i, n in enumerate(MUE):
    t = m.crop(((i % 4)*c, (i//4)*c, (i % 4)*c+c, (i//4)*c+c)); a = np.asarray(t)[..., 3] > 40; ys, xs = np.where(a)
    t = t.crop((xs.min(), ys.min(), xs.max()+1, ys.max()+1)); e = min(248/t.size[0], 258/t.size[1]); t = t.resize((max(1, round(t.size[0]*e)), max(1, round(t.size[1]*e))), Image.LANCZOS)
    x = i*256+4; I.paste(t, (x, y0)); IJ[n] = [x/4096, y0/2048, (x+t.size[0])/4096, (y0+t.size[1])/2048, t.size[0]/t.size[1]]
I.save(D+'/iconos.png'); json.dump(IJ, open(AQUI+'/iconos.json', 'w')); print(len(J), 'paredes', len(MUE), 'muebles', os.path.getsize(D+'/dentro.jpg')//1024, 'KB')
