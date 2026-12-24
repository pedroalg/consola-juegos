# Pasa los sonidos bajados de ElevenLabs (mp3) a CapaYAcero/snd/*.ogg: recorta los silencios, iguala el volumen
# y corta la música en compases enteros para que se repita sin que se note.
# Uso: python3 sonidos.py <carpeta con los mp3>
import os, subprocess, sys
import numpy as np
from concurrent.futures import ThreadPoolExecutor
D = sys.argv[1]; SAL = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'CapaYAcero', 'snd'); SR = 44100

def lee(n, ch=1):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{D}/{n}.mp3', '-ac', str(ch), '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True)
    return np.frombuffer(r.stdout, 'f4').astype(float).reshape(-1, ch)
def guarda(n, x, q):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', str(x.shape[1]), '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), f'{SAL}/{n}.ogg'], input=x.astype('f4').tobytes(), check=True)
def oido(x):                                              # lo que se oye: quita graves que un iPhone no da
    F = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1/SR); return np.fft.irfft(F*(f**2/(f**2+200**2))[:, None], len(x), axis=0)
def fuerza(x, s=.05):                                     # volumen del tramo más fuerte de 50 ms
    w = int(s*SR); p = (oido(x)**2).mean(1); c = np.cumsum(np.r_[0, p]); w = min(w, len(p)); return np.sqrt((c[w:]-c[:-w]).max()/w)+1e-9
def limita(x, tope=.95, r=.6):                            # recta hasta r y curva suave hasta el tope
    a = np.abs(x); return np.where(a < r, x, np.sign(x)*(r+(tope-r)*np.tanh((np.maximum(a, r)-r)/(tope-r))))
def corte(x, hz):
    F = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1/SR); return np.fft.irfft(F*(f**4/(f**4+hz**4))[:, None], len(x), axis=0)

def efecto(sal, orig, dur, desde=None, vol=.22, graves=40, mezcla=None):
    x = corte(lee(orig), graves)
    if desde is None:                                     # empieza justo en el golpe, para que responda al botón
        w = 220; e = np.sqrt((x[:len(x)//w*w, 0].reshape(-1, w)**2).mean(1)); desde = max(0, np.argmax(e > e.max()*.15)*w/SR-.005)
    x = x[int(desde*SR):int((desde+dur)*SR)].copy()
    n = min(len(x)//2, int(max(.03, dur*.3)*SR)); x[-n:] *= np.linspace(1, 0, n)[:, None]**1.5
    x[:44] *= np.linspace(0, 1, 44)[:, None]
    if mezcla is not None: x = mezcla(x/fuerza(x))
    guarda(sal, limita(x/fuerza(x)*vol, .85), 6)

def campanillas(x):                                       # el farol: se enciende (ElevenLabs) y suena el arpegio de siempre
    t = np.arange(int(1.1*SR))/SR; v = np.zeros_like(t)
    for i, f in enumerate((329.63, 440.0, 523.25, 659.25)):
        u = t-.05-i*.09; v += np.where(u > 0, np.sin(2*np.pi*f*u)*np.exp(-np.maximum(u, 0)*5)*np.minimum(1, np.maximum(u, 0)*400), 0)
    y = v[:, None]/fuerza(v[:, None])*.8; y[:len(x)] += x[:len(y)]*.7; y[-4410:] *= np.linspace(1, 0, 4410)[:, None]; return y

def ambiente(sal, orig, rms):                             # ya vienen hechos para repetirse: solo el volumen
    x = lee(orig, 2); guarda(sal, limita(x/np.sqrt((oido(x)**2).mean())*rms, .8, .4), 5)
def musica(n, a, pulsos, bpm, rms=.13):
    x = lee('mus_'+n, 2); m = x.mean(1); largo = int(round(pulsos*60/bpm*SR))
    if a > 0:                                             # ajusta el corte al golpe más claro cerca de a
        w = 128; i0 = int((a-.25)*SR); e = np.log(np.sqrt((m[i0:i0+w*172].reshape(-1, w)**2).mean(1))+1e-3)
        i = i0+(np.argmax(e[4:]-e[:-4])+2)*w-int(.03*SR)
    else: i = 0
    f = int(.03*SR); k = np.linspace(0, 1, f)[:, None]; y = x[i:i+largo].copy()
    y[:f] = y[:f]*np.sqrt(k)+x[i+largo:i+largo+f]*np.sqrt(1-k)   # lo que seguía tras el final se funde con el principio
    guarda('mus_'+n, limita(y/np.sqrt((oido(y)**2).mean())*rms, .8, .4), 5)
    print(f'{n}: de {i/SR:.2f} a {(i+largo)/SR:.2f} s')

E = []
def e(*a, **k): E.append((efecto, a, k))
for i in 1, 2, 3, 4:
    e(f'clang{i}', f'clang{i}', .6); e(f'swish{i}', f'swish{i}', .2, graves=250); e(f'dash{i}', f'dash{i}', .3)
    e(f'jump{i}', f'jump{i}', .2); e(f'hit{i}', f'hit{i}', .3); e(f'hurt{i}', f'hurt{i}', .4)
for i in 1, 2:
    e(f'step{i}', f'step{i}', .12); e(f'thud{i}', f'thud{i}', .4); e(f'block{i}', f'block{i}', .35)
    e(f'lever{i}', f'lever{i}', .4); e(f'crumble{i}', f'crumble{i}', .65); e(f'twang{i}', f'twang{i}', .25)
e('land1', 'land1', .25); e('land2', 'land3', .25)        # land2 y land4 salieron casi mudos
e('coin1', 'coin1', .5); e('check1', 'check2', .5, mezcla=campanillas); e('fanfare1', 'fanfare2', 2.6)
e('thunder1', 'thunder1', 3.9); e('thunder2', 'thunder4', 3); e('splash1', 'splash1', 1.1); e('splash2', 'splash3', 1.1)
e('wind1', 'wind1', 2.4, desde=0, vol=.15); e('wind2', 'wind2', 2.2, desde=.2, vol=.15); e('gate1', 'gate2', 1.1); e('rope1', 'rope1', .65, desde=.2)
e('bell1', 'bell1', 3.4); e('rewind1', 'rewind1', 1.1, desde=.38, vol=.18)
E += [(ambiente, ('amb_waves', 'amb_puerto', .13), {}), (ambiente, ('amb_wind', 'amb_viento', .13), {}),
      (musica, ('tejados', 1.02, 272, 120), {}), (musica, ('arenal', 16.67, 224, 130), {}),
      (musica, ('alcazar', 0, 192, 100), {}), (musica, ('monasterio', 35.29, 192, 85), {})]
os.makedirs(SAL, exist_ok=True)
with ThreadPoolExecutor(4) as p:
    for r in [p.submit(f, *a, **k) for f, a, k in E]: r.result()
