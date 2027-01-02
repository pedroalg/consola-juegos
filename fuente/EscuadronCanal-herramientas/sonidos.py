# Pasa los sonidos de ElevenLabs (mp3) a snd/*.ogg. Uso: python3 sonidos.py <carpeta de originales>   (numpy y ffmpeg)
# Los demás efectos (explosion, coraza, muere, mejora, bomba, misil, victoria, rugido) vienen de Invasores.
import subprocess, sys, os, shutil
import numpy as np
O = sys.argv[1]; AQ = os.path.dirname(os.path.abspath(__file__)); S = os.path.join(AQ, '..', 'EscuadronCanal', 'snd'); R = 44100
def lee(n, c): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{O}/{n}.mp3', '-ac', str(c), '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, 'f4').reshape(-1, c).astype(float)
def guarda(n, x, q): subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', str(x.shape[1]), '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), f'{S}/{n}.ogg'], input=x.astype('f4').tobytes(), check=True)
def efecto(n, dur, nivel):                          # quita el silencio inicial, recorta e iguala por el tramo más fuerte
    x = lee(n, 1); a = np.abs(x[:, 0]); x = x[max(0, int(np.argmax(a > a.max()*.08))-100):][:int(dur*R)].copy(); m = min(len(x)//3, 6000); x[-m:, 0] *= np.linspace(1, 0, m)
    w = 2205; e = np.sqrt(np.convolve(x[:, 0]**2, np.ones(w)/w, 'same')).max(); guarda(n, np.tanh(x/e*nivel/.9)*.9, 5)
def bucle(n, L, nivel, c, q):                       # bucle exacto de L segundos: lo que sobra se funde con el principio
    x = lee(n, c); L = int(round(L*R)); cola = x[L:L+int(.6*R)]; x = x[:L].copy(); k = len(cola)
    if k: x[:k] += cola*np.linspace(1, 0, k)[:, None]**1.5
    guarda(n, np.tanh(x/np.sqrt((x**2).mean())*nivel/.95)*.95, q)
for n, d, v in (('ametralladora', .3, .2), ('sirena', 1.7, .24), ('canon', .8, .4), ('agua', 1.1, .26), ('pasada', 1.3, .3), ('v1', 1.6, .24), ('salva', 1.1, .4), ('bocina', 2.2, .26)): efecto(n, d, v)
bucle('motor', 4, .16, 1, 4); 
from concurrent.futures import ThreadPoolExecutor
M = [(f'mus{i}', 48) for i in range(1, 7)]+[('jefeA', 32), ('jefeB', 32), ('jefeC', 40), ('mus_portada', 32), ('mus_final', 48)]
list(ThreadPoolExecutor(4).map(lambda m: bucle(m[0], m[1], .19, 2, 3), M))
for n in 'explosion coraza muere mejora bomba misil victoria rugido'.split(): shutil.copy(os.path.join(AQ, '..', 'Invasores', 'snd', n+'.ogg'), S)
