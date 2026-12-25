"""Pone piel a los muñecos (0.18): a cada vértice de m_<persona>.bin le da hasta cuatro huesos y sus pesos, según lo cerca que cae de cada hueso del maniquí
en la pose de partida (esqueleto.partida), escalado a la talla de la persona. Los huesos van en `m` (Mat) y los pesos en `c` (VertexColor): la ropa no usaba ninguno de los dos.
Lee los modelos rígidos de /mnt/project-files/candela/modelos-rigidos/ (copia de lo que saca gente.py, con la pieza en c.a).  Uso: python3 piel.py"""
import os, numpy as np
from malla import V
from esqueleto import *
from gente import GENTE
ORI = '/mnt/project-files/candela/modelos-rigidos/'
HIJO = dict(pelvis='spine_01', spine_01='spine_02', spine_02='spine_03', spine_03='neck_01', neck_01='Head', clavicle_l='upperarm_l', upperarm_l='lowerarm_l', lowerarm_l='hand_l', clavicle_r='upperarm_r', upperarm_r='lowerarm_r',
            lowerarm_r='hand_r', thigh_l='calf_l', calf_l='foot_l', foot_l='ball_l', thigh_r='calf_r', calf_r='foot_r', foot_r='ball_r')
PUNTA = dict(Head=(0, 0, .22), hand_l=(0, -.01, -.16), hand_r=(0, .01, -.16), ball_l=(.09, 0, 0), ball_r=(.09, 0, 0))
RADIO = dict(pelvis=.19, spine_01=.19, spine_02=.20, spine_03=.21, neck_01=.08, Head=.15, clavicle_l=.06, clavicle_r=.06, upperarm_l=.05, upperarm_r=.05, lowerarm_l=.045, lowerarm_r=.045, hand_l=.05, hand_r=.05,
             thigh_l=.10, thigh_r=.10, calf_l=.07, calf_r=.07, foot_l=.06, foot_r=.06, ball_l=.05, ball_r=.05)
CUERPO = ['pelvis', 'spine_01', 'spine_02', 'spine_03', 'neck_01', 'Head', 'upperarm_l', 'upperarm_r', 'lowerarm_l', 'lowerarm_r']
PIEZA = {255: CUERPO, 80: ['upperarm_r', 'lowerarm_r', 'hand_r'], 120: ['upperarm_l', 'lowerarm_l', 'hand_l'], 160: ['pelvis', 'thigh_r', 'calf_r', 'foot_r', 'ball_r'], 200: ['pelvis', 'thigh_l', 'calf_l', 'foot_l', 'ball_l']}
e, red = reduce(); G0 = partida(e); J = {h: (C @ G0[e.art[e.nombre.index(h)]] @ [0, 0, 0, 1])[:3] for h in HUESOS}
def dist(p, a, b):
    d = b-a; t = np.clip(((p-a) @ d)/(d @ d), 0, 1); return np.linalg.norm(p-(a+t[:, None]*d), axis=1)
for n, g in GENTE.items():
    a = np.fromfile(ORI+f'm_{n}.bin', V); k = g[2]/ALTO_MANIQUI; p = a['p'].astype('f8'); pieza = a['c'][:, 3].copy(); W = np.zeros((len(a), len(HUESOS)))
    for pz, cand in PIEZA.items():
        v = pieza == pz
        if not v.any(): continue
        # los brazos y las piernas de la lámina no caen justo donde los del maniquí: se mide a lo largo, con el hueso llevado al eje de la pieza
        cx, cy = (p[v, 0].min()+p[v, 0].max())/2, (p[v, 1].min()+p[v, 1].max())/2
        for h in cand:
            A = J[h]*k; B = (J[HIJO[h]] if h in HIJO else J[h]+np.array(PUNTA[h]))*k
            if pz != 255 and h != 'pelvis': A = np.array([cx, cy, A[2]]); B = np.array([cx if not h.startswith(('foot', 'ball')) else B[0], cy, B[2]])
            W[v, HUESOS.index(h)] = 1/((dist(p[v], A, B)/(RADIO[h]*k))**6+1e-3)
        if pz == 255:                                           # el antebrazo solo manda en el cuerpo donde de verdad hay manga (lejos del tronco)
            f = np.clip((np.abs(p[v, 1])-.14*k)/(.05*k), 0, 1); f2 = f*((p[v, 2] > .85*k) & (p[v, 2] < 1.47*k))
            for h in ('lowerarm_l', 'lowerarm_r', 'upperarm_l', 'upperarm_r'): W[v, HUESOS.index(h)] *= f
            for h in ('pelvis', 'spine_01', 'spine_02', 'spine_03'): W[v, HUESOS.index(h)] *= 1-.97*f2          # la manga es del brazo, no del tronco
    o = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, o, 1); w[w < w[:, :1]*.04] = 0; w = w/w.sum(1, keepdims=True); wb = np.round(w*255).astype(int); wb[:, 0] += 255-wb.sum(1)
    a['m'] = o.astype('u1'); a['c'] = wb.astype('u1'); a.tofile(D+f'/m_{n}.bin'); print(n, len(a), 'vértices, talla', round(k, 3))
