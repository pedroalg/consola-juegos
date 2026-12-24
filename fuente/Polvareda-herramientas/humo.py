"""Bocanada de polvo y gota -> ../Polvareda/datos/polvo.png (128x64: polvo a la izquierda, gota a la derecha)"""
import os, numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Polvareda', 'datos')
n = 128; y, x = (np.mgrid[0:n, 0:n]-n/2+.5)/(n/2); r = np.hypot(x, y); g = np.random.default_rng(4)
q = gaussian_filter(g.normal(size=(n, n)), 9); q /= q.std(); q2 = gaussian_filter(g.normal(size=(n, n)), 4); q2 /= q2.std()
a = np.clip(1.05-r*(1.15+.13*q+.05*q2), 0, 1)**1.3*np.clip(.8+.12*q2, 0, 1)
l = np.clip(.86+.12*q-.10*y+.03*q2, .5, 1)
gota = np.clip((.62-r)*7, 0, 1); lg = np.clip(.8-.35*y, 0, 1)
A = np.concatenate([a, gota], 1); Lz = np.concatenate([l, lg], 1)
Image.fromarray((np.stack([Lz, Lz, Lz, A], 2)*255).astype('u1')).save(os.path.join(D, 'polvo.png'))
