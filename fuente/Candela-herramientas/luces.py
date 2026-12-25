"""Máscara de lo que brilla de noche (../Candela/datos/luces.jpg, la mitad del atlas). Uso, después de laminas.py: python3 luces.py"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from texturas import CEL, D
N = 128; A = np.asarray(Image.open(f'{D}/atlas.png').convert('RGB').resize((1024, 2048), Image.BOX)).astype('f4')/255; L = np.zeros_like(A)
CALIDA, FRIA = np.array([1., .70, .34]), np.array([.80, .92, 1.])
# cristales de cada celda: x0, y0, x1, y1 en tantos por uno
V = {'verde': (.34, .22, .66, .72), 'azul': (.34, .22, .66, .72), 'persiana': (.20, .47, .80, .71), 'balcon': (.32, .17, .68, .95), 'arco': (.33, .19, .67, .74), 'moderna': (.09, .20, .92, .76), 'oficina': (.02, .02, .98, .98),
     'bajo': (.34, .27, .66, .73), 'ladrillov': (.34, .21, .66, .74), 'madera': (.31, .22, .69, .74), 'ventanuco': (.40, .32, .60, .58), 'puertacasa': (.40, .32, .60, .52), 'portal2': (.17, .16, .83, .95),
     'vceleste': (.36, .20, .64, .74), 'vreja': (.29, .16, .71, .58), 'volivo': (.26, .20, .74, .74), 'vbalcon': (.31, .18, .69, .62), 'pverde': (.31, .18, .69, .30), 'proja': (.35, .20, .65, .30), 'vcristal': (.16, .14, .84, .60)}
for n, (x0, y0, x1, y1) in V.items():
    i, j = CEL[n] % 8*N, CEL[n]//8*N; a, b, c, d = (int(round(v*N)) for v in (x0, y0, x1, y1)); q = A[j+b:j+d, i+a:i+c]; h, w = q.shape[:2]
    lum = q.mean(2); marco = np.clip((lum-.80)*7, 0, 1); yy = np.linspace(1.12, .72, h)[:, None]; luz = (.62+.5*lum)*(1-.72*marco)*yy
    if n in ('madera', 'ventanuco', 'puertacasa', 'volivo'): luz = np.clip((.30-lum)*5, 0, 1)*.55                # contraventanas cerradas: solo se cuela por las rendijas
    L[j+b:j+d, i+a:i+c] = luz[..., None]*(FRIA*.62*(.55+.9*(1-yy[..., None])*2) if n in ('oficina', 'portal2') else CALIDA)
for n, (x0, y0, x1, y1) in {'tienda': (.10, .27, .92, .82), 'cafe': (.10, .27, .92, .82), 'tienda2': (.08, .27, .92, .82), **{t: (.08, .26, .92, .84) for t in 'flores pescaderia libros barberia moda heladeria fruteria taberna'.split()}}.items():
    i, j = CEL[n] % 8*N, CEL[n]//8*N; a, b, c, d = (int(round(v*N)) for v in (x0, y0, x1, y1)); L[j+b:j+d, i+a:i+c] = np.clip(A[j+b:j+d, i+a:i+c]*1.25+.10, 0, 1)*[1, .82, .55]
L[512:768] = A[512:768]*.75                                    # rótulos
for n in ('cartel', 'cartel2', 'cartel3', 'cartel4'): i, j = CEL[n] % 8*N, CEL[n]//8*N; L[j:j+N, i:i+N] = A[j:j+N, i:i+N]*.8
i, j = CEL['piscina'] % 8*N, CEL['piscina']//8*N; L[j:j+N, i:i+N] = A[j:j+N, i:i+N]*.45
for f in range(16):
    for c in range(8): q = L[f*N:f*N+N, c*N:c*N+N]; L[f*N:f*N+N, c*N:c*N+N] = gaussian_filter(q, (.5, .5, 0))
Image.fromarray((np.clip(L, 0, 1)*255).astype('u1')).save(f'{D}/luces.jpg', quality=88)
# nubes: ruido grande repetible, para las sombras que cruzan la ciudad
from texturas import ruidop
r = np.random.default_rng(9); f = np.fft.fft2(r.normal(size=(256, 256))); k = np.hypot(*np.meshgrid(np.fft.fftfreq(256), np.fft.fftfreq(256)))*256; k[0, 0] = 1
a = np.real(np.fft.ifft2(f*k**-1.5*np.exp(-(k/22)**2)*(k > 1.5))); a = np.argsort(np.argsort(a.ravel())).reshape(a.shape)/a.size
Image.fromarray((a*255).astype('u1')).save(f'{D}/nubes.png')
