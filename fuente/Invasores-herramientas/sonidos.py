# Pasa los sonidos de ElevenLabs (mp3) a snd/*.ogg. Uso: python3 sonidos.py <carpeta de originales>   (numpy y ffmpeg)
import subprocess, sys, os
import numpy as np
O = sys.argv[1]; S = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Invasores', 'snd'); R = 44100
def lee(n, c): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{O}/{n}.mp3', '-ac', str(c), '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, 'f4').reshape(-1, c).astype(float)
def guarda(n, x, q): subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', str(x.shape[1]), '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), f'{S}/{n}.ogg'], input=x.astype('f4').tobytes(), check=True)
def efecto(n, dur, nivel):                          # quita el silencio inicial, recorta e iguala por el tramo más fuerte
    x = lee(n, 1); a = np.abs(x[:, 0]); x = x[max(0, int(np.argmax(a > a.max()*.1))-100):][:int(dur*R)].copy(); m = min(len(x)//3, 6000); x[-m:, 0] *= np.linspace(1, 0, m)
    w = 2205; e = np.sqrt(np.convolve(x[:, 0]**2, np.ones(w)/w, 'same')).max(); guarda(n, np.tanh(x/e*nivel/.9)*.9, 5)
def musica(n, compases, bpm):                       # largo de compases exactos: el final se funde con el principio
    x = lee(n, 2); L = min(len(x), int(round(compases*4*60/bpm*R))); x = x[:L].copy(); k = 700; r = np.linspace(0, 1, k)[:, None]
    x[:k] *= r; x[-k:] *= 1-r; guarda(n, np.tanh(x/np.sqrt((x**2).mean())*.19/.95)*.95, 3)
for n, d, v in (('disparo', .3, .16), ('laser', .5, .2), ('misil', .7, .2), ('coraza', .4, .22), ('muere', .45, .28), ('explosion', 1.3, .42), ('picado', 1, .2), ('mejora', .8, .28), ('bomba', 1.9, .5), ('rugido', 2.4, .42), ('victoria', 2.4, .32), ('hielo', .6, .2), ('rayito', 1.3, .2)): efecto(n, d, v)
musica('mus_nivel', 24, 120); musica('mus_jefe', 24, 144)
for n, c, b in (('cementerio', 16, 120), ('luna', 14, 105), ('colmena', 18, 135), ('estrella', 20, 150), ('jefefinal', 22, 165), ('final', 9, 90)): musica('mus_'+n, c, b)
