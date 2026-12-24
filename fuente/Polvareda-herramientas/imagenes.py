"""Prepara las ilustraciones de ElevenLabs para el juego. Los originales no están en el repo.
python3 imagenes.py <carpeta de originales>  ->  ../Polvareda/datos/pilotos/*.png y ../Polvareda/datos/<circuito>/{pista,campo}.jpg
La carátula aparte: python3 portada.py <carpeta>/caratula.png"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
O = sys.argv[1]; D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Polvareda', 'datos')
abre = lambda n: Image.open(os.path.join(O, n+'.png')).convert('RGB')
# retratos: el piloto n de C.PILOTOS, con las esquinas redondeadas
os.makedirs(os.path.join(D, 'pilotos'), exist_ok=True)
for i, n in enumerate(('panda', 'coyote', 'cobra', 'husky', 'cuervo', 'nevera', 'mapache'), 1):
    m = Image.new('L', (1024, 1024), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, 1023, 1023), 150, fill=255)
    im = abre(n).resize((256, 256), Image.LANCZOS); im.putalpha(m.resize((256, 256), Image.LANCZOS)); im.save(os.path.join(D, 'pilotos', '%d.png' % i))
# suelos: solo el detalle. Se quita el color medio (lo pone color.jpg) y se guarda la proporción, con 128 = 1
def detalle(n, fuerza):
    a = np.asarray(abre(n).resize((512, 512), Image.LANCZOS), 'f4')/255; h = 256
    # el centro es la imagen y los bordes la misma imagen corrida media vuelta, que ahí es continua: así encaja al repetirse
    v = np.abs(np.arange(512)+.5-h)/h; k = np.clip((np.maximum(v[:, None], v[None])-.72)/.22, 0, 1); k = (k*k*(3-2*k))[..., None]
    a = a*(1-k)+np.roll(a, (h, h), (0, 1))*k
    a = a/np.maximum(gaussian_filter(a, (60, 60, 0), mode='wrap'), .02)
    a = np.clip(1+(a-1)*fuerza, 0, 1.99); return a/a.mean((0, 1))
for c, pista, fp, campo, fc in (('canon', 'canon_pista', 1.15, 'canon_campo', .95), ('barro', 'barro_pista', .95, 'barro_campo', .70),
                                ('nieve', 'nieve_pista', .75, 'nieve_campo', 1.0), ('playa', 'canon_pista', 1.0, 'playa_campo', 1.0)):
    for f, n, q in (('pista', pista, fp), ('campo', campo, fc)):
        Image.fromarray(np.clip(detalle('suelo_'+n, q)*128, 0, 255).astype('u1')).save(os.path.join(D, c, f+'.jpg'), quality=88, subsampling=0)
