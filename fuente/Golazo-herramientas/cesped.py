"""Baldosa de césped sin costuras (3.21): briznas finas en varias direcciones y matas suaves, hecha por código.
Uso: python3 cesped.py <carpeta sprites>. Sustituye a la baldosa recortada de la imagen generada, que dejaba ver la junta."""
import sys, os, numpy as np
from PIL import Image
n = 512
rng = np.random.default_rng(11)
fx = np.fft.fftfreq(n)[None, :]; fy = np.fft.fftfreq(n)[:, None]
def noise(sx, sy, ang=0.0):
    # ruido periódico (por eso no hay junta) alargado sx por sy píxeles y girado
    c, s = np.cos(ang), np.sin(ang)
    u, v = fx*c + fy*s, -fx*s + fy*c
    k = np.exp(-((u*sx)**2 + (v*sy)**2)*20)
    r = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n)))*k))
    return r/np.abs(r).std()
blades = sum(noise(.25, 2.2, a) for a in (1.35, 1.57, 1.8, 1.1, 2.05))/2.2      # briznas casi a lo largo del campo, peinadas
grain = noise(.3, .3)
tufts = noise(5, 5) - .6*noise(11, 11)
t = blades*.5 + grain*.22 + tufts*.3
t = np.tanh(t*.8)
img = np.zeros((n, n, 4), dtype=np.uint8)
img[..., :3] = np.where(t[..., None] > 0, 255, 0)
img[..., 3] = (np.abs(t)*np.where(t > 0, .17, .2)*255).astype(np.uint8)
Image.fromarray(img, 'RGBA').save(os.path.join(sys.argv[1], 'cesped.png'))
