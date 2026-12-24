"""Recorta las frases de los comentaristas (ElevenLabs, voces Mario y Aaron Abad, diciembre 2026).
Uso: python3 voces.py <carpeta con n1..n4.mp3, a1..a3.mp3 y cortes.txt>
cortes.txt: «tanda nombre inicio fin» en segundos (tiempos de palabra que devuelve la generación).
Escribe ../Golazo/snd/voz/<nombre>.ogg"""
import os, subprocess, sys
import numpy as np

src = sys.argv[1]
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', 'Golazo', 'snd', 'voz')
os.makedirs(out, exist_ok=True)
SR = 44100
def load(n):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(src, n + '.mp3'), '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-'],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()
cuts = {}
for l in open(os.path.join(src, 'cortes.txt')):
    p = l.split()
    if len(p) == 4: cuts.setdefault(p[0], []).append((p[1], float(p[2]), float(p[3])))
def quiet(a, t0, t1):
    """El instante más callado entre t0 y t1 (ventanas de 40 ms)."""
    i0, i1 = int(t0*SR), max(int(t0*SR) + 1, int(t1*SR))
    w = int(.04*SR)
    best, bi = 1e9, i0
    for i in range(i0, min(i1, len(a) - w), w//4):
        e = float(np.sqrt(np.mean(a[i:i+w]**2)))
        if e < best: best, bi = e, i + w//2
    return bi
for take, lines in cuts.items():
    a = load(take)
    dur = len(a)/SR
    for k, (name, t0, t1) in enumerate(lines):
        prev_end = lines[k-1][2] if k > 0 else 0
        nxt = lines[k+1][1] if k + 1 < len(lines) else dur
        i0 = quiet(a, max(prev_end, t0 - .6), t0 + .02) if k > 0 else 0
        i1 = quiet(a, t1 - .02, min(nxt, t1 + .9)) if k + 1 < len(lines) else len(a)
        seg = a[i0:i1].copy()
        # quita el silencio de los extremos y suaviza el corte
        thr = max(.012, np.abs(seg).max()*.03)
        on = np.where(np.abs(seg) > thr)[0]
        if len(on): seg = seg[max(0, on[0] - int(.03*SR)):min(len(seg), on[-1] + int(.12*SR))]
        f = int(.012*SR)
        seg[:f] *= np.linspace(0, 1, f); seg[-f:] *= np.linspace(1, 0, f)
        rms = np.sqrt(np.mean(seg**2)) + 1e-9
        seg = np.clip(seg*min(.16/rms, .97/np.abs(seg).max()), -1, 1)
        p = subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3',
                            os.path.join(out, name + '.ogg')], input=seg.tobytes(), check=True)
        print('%-12s %5.2f s (previsto %5.2f)' % (name, len(seg)/SR, t1 - t0))
