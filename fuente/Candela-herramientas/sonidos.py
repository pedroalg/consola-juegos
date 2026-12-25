"""Pasa los mp3 de ElevenLabs a ../Candela/snd/*.ogg y copia los que se comparten con Polvareda.  Uso: python3 sonidos.py <carpeta con los mp3>"""
import os, shutil, subprocess, sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); SAL = f'{AQUI}/../Candela/snd'; PO = f'{AQUI}/../Polvareda/snd'; SR = 32000; D = sys.argv[1]
for n in ('motor1', 'motor2', 'rival', 'golpe', 'menu', 'ok'): shutil.copy(f'{PO}/{n}.ogg', SAL)
def lee(n): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{D}/{n}.mp3', '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, 'f4').astype(float)
def guarda(n, x): subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '4', f'{SAL}/{n}.ogg'], input=np.clip(x, -.98, .98).astype('f4').tobytes(), check=True)
def bucle(n, rms, igualar=0):
    x = lee(n); x = x-x.mean()
    if igualar: w = int(igualar*SR); e = np.sqrt(np.convolve(np.pad(x**2, (w//2, w-w//2-1), 'wrap'), np.ones(w)/w, 'valid'))+1e-4; x = x/e**.7
    k = int(.25*SR); f = np.linspace(0, 1, k); y = x[:-k].copy(); y[:k] = x[:k]*np.sqrt(f)+x[-k:]*np.sqrt(1-f); y = y/y.std()*rms; guarda(n, np.tanh(y/.95)*.95)
def golpe(n, sal, dur, fuerza=1.6):
    x = lee(n); x = x-x.mean(); a = np.abs(x); i = max(0, int(np.argmax(a > a.max()*.10)-.004*SR)); x = x[i:i+int(dur*SR)]; m = min(len(x)//3, int(.10*SR)); x[-m:] *= np.linspace(1, 0, m)**1.5; guarda(sal, np.tanh(x/np.abs(x).max()*fuerza)*.9)
bucle('ambiente', .10); bucle('noche', .08); bucle('derrape', .20, .25)
golpe('claxon', 'claxon', .8); golpe('puerta', 'puerta', 1.1); golpe('cajas', 'trasto', .9); golpe('eh1', 'eh1', .7); golpe('eh2', 'eh2', .7); golpe('gaviota', 'gaviota', 3.6, 1.2)
r = np.random.default_rng(2); n = int(.09*SR); t = np.arange(n)/SR; x = r.normal(0, 1, n); x = np.convolve(x, np.ones(14)/14, 'same')*np.exp(-t*60)+.5*np.sin(2*np.pi*110*t)*np.exp(-t*70); guarda('paso', x/np.abs(x).max()*.8)
