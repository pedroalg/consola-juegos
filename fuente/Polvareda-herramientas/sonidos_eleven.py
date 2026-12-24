# Pasa los sonidos bajados de ElevenLabs (mp3) a snd/*.ogg: recorta, iguala el volumen y cierra los bucles.
# Uso: python3 sonidos_eleven.py <carpeta con los mp3>. Los que no salen de aquí los hace sonidos.py (ejecutar este después).
import subprocess, sys, os
import numpy as np
D = sys.argv[1]; SAL = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Polvareda', 'snd'); SR = 32000

def lee(n, sr=SR, ch=1):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{D}/{n}.mp3', '-ac', str(ch), '-ar', str(sr), '-f', 'f32le', '-'], capture_output=True, check=True)
    return np.frombuffer(r.stdout, 'f4').astype(float).reshape(-1, ch)
def guarda(n, x, sr=SR, q=5):
    x = np.clip(x, -.98, .98)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(sr), '-ac', str(x.shape[1]), '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), f'{SAL}/{n}.ogg'], input=x.astype('f4').tobytes(), check=True)
def env(x, s): w = int(s*SR); p = np.pad((x**2).mean(1), (w//2, w-w//2-1), 'wrap'); return np.sqrt(np.convolve(p, np.ones(w)/w, 'valid'))+1e-6
def suave(x, tope):                                       # limitador blando
    return np.tanh(x/tope)*tope
def cierra(x, s=.25):                                     # funde el final con el principio para que no se note la vuelta
    n = int(s*SR); k = np.linspace(0, 1, n)[:, None]; y = x[:-n].copy(); y[:n] = x[:n]*np.sqrt(k)+x[-n:]*np.sqrt(1-k); return y
def bucle(n, rms, igualar=0, fuerza=.8):
    x = lee(n)
    x -= x.mean(0)
    if igualar: x /= (env(x, igualar)[:, None])**fuerza   # quita subidas y bajadas
    x = cierra(x); x = suave(x/x.std()*rms, .95); guarda(n, x)
def golpe(n, dur, pico=.95, dens=2.0, antes=.004):
    x = lee(n); x -= x.mean(0); a = np.abs(x).max(1); i = max(0, int(np.argmax(a > a.max()*.12)-antes*SR))
    x = x[i:i+int(dur*SR)]; m = min(len(x)//3, int(.12*SR)); x[-m:] *= np.linspace(1, 0, m)[:, None]**1.5; x[:40] *= np.linspace(0, 1, 40)[:, None]
    guarda(n, suave(x/np.abs(x).max()*dens, 1)*pico)

if __name__ == '__main__':
    bucle('motor1', .30, .5, .6); bucle('motor2', .28, .5, .6); bucle('rival', .28, .3)
    bucle('tierra', .24, .25); bucle('publico', .22, .5)
    golpe('nitro', 1.6, .85, 1.3); golpe('cae', .8); golpe('golpe', .6); golpe('agua', 1.2, .9, 2.5); golpe('gana', 2.2, .8, 1.2)
    if os.path.exists(f'{D}/musica.mp3'):
        # la música se corta en un número entero de compases (ver TRAMO) y se cierra con un fundido muy corto
        x = lee('musica', 44100, 2); a, b = [int(float(v)*44100) for v in os.environ['TRAMO'].split(',')]; n = 1300
        k = np.linspace(0, 1, n)[:, None]; y = x[a:b].copy(); y[-n:] = y[-n:]*(1-k)+x[a-n:a]*k
        guarda('musica', y/np.abs(y).max()*.85, 44100, 4)
