# Pasa los sonidos de ElevenLabs (mp3) a snd/*.ogg. Uso: python3 sonidos.py <originales>   (numpy y ffmpeg)
import subprocess, sys, os
import numpy as np
O = sys.argv[1]; S = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Estrellas', 'snd'); R = 44100
def lee(n, c): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{O}/{n}.mp3', '-ac', str(c), '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, 'f4').reshape(-1, c).astype(float)
def guarda(n, x, q): subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', str(x.shape[1]), '-i', '-', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(q), f'{S}/{n}.ogg'], input=x.astype('f4').tobytes(), check=True)
def efecto(n, dur, nivel):                          # quita el silencio inicial, recorta e iguala por el tramo más fuerte
    x = lee(n, 1); a = np.abs(x[:, 0]); x = x[max(0, int(np.argmax(a > a.max()*.1))-100):][:int(dur*R)].copy(); m = min(len(x)//3, 6000); x[-m:, 0] *= np.linspace(1, 0, m)
    w = 2205; e = np.sqrt(np.convolve(x[:, 0]**2, np.ones(w)/w, 'same')).max(); guarda(n, np.tanh(x/e*nivel/.9)*.9, 5)
def musica(n, bpm):
    # Busca el largo de bucle (compases enteros, con ±60 ms de margen) en el que los golpes tras el corte caen como los del principio.
    x = lee(n, 2); p = 441; e = np.sqrt((x[:len(x)//p*p]**2).mean(1).reshape(-1, p).mean(1)); g = np.maximum(0, np.diff(e, prepend=e[0])); c = 4*60/bpm; v = int(c*2*100)
    def nota(L): a, b = g[:v], g[L:L+v]; return (a*b).sum()/np.sqrt((a*a).sum()*(b*b).sum()+1e-12)
    r = [(nota(L), k, L) for k in range(2, int(len(x)/R/c)+1) for L in range(int(k*c*100)-6, int(k*c*100)+7) if L*p > len(x)*.6 and L+v < len(g)]
    s, k, L = max(r); L *= p; print(n, 'compases', k, 'segundos', round(L/R, 2), 'parecido', round(s, 2))
    m = int(.25*R); t = np.linspace(0, 1, m)[:, None]; y = x[:L].copy(); y[:m] = y[:m]*np.sqrt(t) + x[L:L+m]*np.sqrt(1-t)   # el principio se funde con lo que seguía
    guarda(n, np.tanh(y/np.sqrt((y**2).mean())*.17/.95)*.95, 4)
if __name__ == '__main__':
    for n, d, v in (('coge', .6, .2), ('impulso', .5, .16), ('golpe', 1, .34), ('roba', .8, .28), ('poder', 1.2, .26), ('traga', 1.2, .38), ('geiser', 1.2, .32), ('victoria', 2.5, .32), ('portal', .8, .24), ('viento', 2.5, .24)): efecto(n, d, v)
    musica('mus_juego', 120); musica('mus_menu', 96)
