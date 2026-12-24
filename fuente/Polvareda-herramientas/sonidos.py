"""Sonidos y música sintetizados -> ../Polvareda/snd/*.ogg (necesita ffmpeg)"""
import os, subprocess, tempfile, wave, numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Polvareda', 'snd'); SR = 32000; g = np.random.default_rng(1)
def filt(x, lo, hi, circ=False):
    s = butter(2, [lo, hi], 'band', fs=SR, output='sos')
    if circ: n = len(x); return sosfilt(s, np.tile(x, 3))[n:2*n]
    return sosfilt(s, x)
def T(d): return np.arange(int(d*SR))/SR
def guarda(n, x, pico=.8, q=4):
    x = np.asarray(x, float); x = x/np.abs(x).max()*pico
    with tempfile.NamedTemporaryFile(suffix='.wav') as f:
        w = wave.open(f.name, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f.name, '-c:a', 'libvorbis', '-q:a', str(q), os.path.join(D, n+'.ogg')], check=True)
    print(n, '%.2fs rms %.3f' % (len(x)/SR, np.sqrt((x**2).mean())))
def sat(x, k): return np.tanh(x*k)/np.tanh(k)
# motor V8: tren de explosiones desiguales por un par de resonancias de escape; bucle exacto
def motor(f0, ciclos, brillo, sem):
    r = np.random.default_rng(sem); per = int(SR/f0); n = per*ciclos; x = np.zeros(n)
    amp = np.array([1, .72, .92, .66, .97, .78, .86, .7])*r.uniform(.92, 1.08, 8); jit = r.uniform(-.018, .018, 8)
    for c in range(ciclos):
        for k in range(8):
            p = int((c+(k+jit[k])/8)*per) % n; a = amp[k]*r.uniform(.93, 1.07); m = int(per/8*1.6); t = np.arange(m)/SR
            idx = (p+np.arange(m)) % n; x[idx] += a*np.exp(-t*f0*14)*np.sin(2*np.pi*f0*4*t*(1+.5*np.exp(-t*200)))
    y = filt(x, 45, 300, 1)*1.5+filt(x, 260, 900, 1)*.9*brillo+filt(x, 900, 3400, 1)*.55*brillo
    y = sat(y/np.abs(y).max(), 2.6); y += filt(r.normal(size=n), 500, 3000, 1)*.035*(1+.5*np.abs(y)); return y
guarda('motor1', motor(16, 20, .7, 2), .5); guarda('motor2', motor(34, 44, 1.35, 3), .5)
n = SR*3; b = g.normal(size=n)
grava = filt(b, 700, 5200, 1)*(1+.5*filt(g.normal(size=n), 8, 40, 1)*4); imp = np.zeros(n); imp[g.integers(0, n, 420)] = g.uniform(.3, 1, 420); grava += filt(imp, 900, 4200, 1)*6
guarda('tierra', grava, .7)
t = T(1.5); e = np.minimum(t*14, 1)*np.exp(-np.maximum(t-.9, 0)*7); f = 220+900*(1-np.exp(-t*4))
guarda('nitro', (filt(g.normal(size=len(t)), 500, 6000)*1.1+.35*np.sin(2*np.pi*np.cumsum(f)/SR))*e, .75)
t = T(.55); guarda('cae', np.sin(2*np.pi*(62*t+34*(1-np.exp(-t*22))/22*2.2))*np.exp(-t*11)*1.3+filt(g.normal(size=len(t)), 150, 1800)*np.exp(-t*17)*.9, .9)
t = T(.4); guarda('golpe', filt(g.normal(size=len(t)), 200, 2600)*np.exp(-t*24)*1.4+sum(np.sin(2*np.pi*f*t+f)*np.exp(-t*(16+f/90)) for f in (190, 417, 655, 1130))*.35, .85)
t = T(1.0); guarda('agua', filt(g.normal(size=len(t)), 350, 5000)*np.minimum(t*30, 1)*np.exp(-t*4.8)*(1+.4*np.sin(t*70)), .75)
def nota(f, d, dec, arm=(1, .4, .2, .1)): t = T(d); return sum(a*np.sin(2*np.pi*f*(k+1)*t) for k, a in enumerate(arm))*np.exp(-t*dec)*np.minimum(t*300, 1)
def seq(l, d): n = int(d*SR); x = np.zeros(n); [x.__setitem__(slice(int(a*SR), min(n, int(a*SR)+len(y))), x[int(a*SR):min(n, int(a*SR)+len(y))]+y[:max(0, n-int(a*SR))]) for a, y in l]; return x
guarda('cuenta', nota(440, .35, 9), .6); guarda('verde', nota(880, .8, 5)+nota(1320, .8, 6)*.5, .65)
guarda('bote', seq([(0, nota(784, .3, 12)), (.07, nota(988, .3, 12)), (.14, nota(1319, .5, 8))], .65), .55)
guarda('menu', nota(620, .09, 40), .4); guarda('ok', seq([(0, nota(620, .1, 30)), (.06, nota(930, .2, 20))], .26), .5)
guarda('vuelta', seq([(0, nota(659, .3, 9)), (.12, nota(880, .5, 7))], .6), .5)
guarda('gana', seq([(i*.13, nota(f, .9 if i > 3 else .4, 4 if i > 3 else 7)) for i, f in enumerate((523, 659, 784, 659, 1047))]+[(.52, nota(784, .9, 4)*.6), (.52, nota(659, .9, 4)*.6)], 1.5), .6)
guarda('pierde', seq([(i*.2, nota(f, .6, 5)) for i, f in enumerate((523, 466, 392))], 1.1), .5)
# público lejano
n = SR*4; voz = sum(filt(g.normal(size=n), f, f*1.35, 1)*a for f, a in ((320, 1), (600, .9), (1100, .55), (2100, .25))); mod = 1+.35*filt(g.normal(size=n), 1, 4, 1)*9
guarda('publico', voz*np.clip(mod, .4, 1.8), .6)
# música del menú: rock surfero en mi menor, 8 compases a 138
BPM = 138; neg = 60/BPM; L = int(32*neg*SR); mz = np.zeros(L)
def pon(p, y, v): i = int(p*neg*SR); idx = (i+np.arange(len(y))) % L; np.add.at(mz, idx, y*v)
def cuerda(m, d, br=.5, dec=.996):
    f = 440*2**((m-69)/12); N = int(SR/f-.5); q = g.uniform(-1, 1, N); q = br*q+(1-br)*np.convolve(np.r_[q, q], np.ones(5)/5, 'same')[:N]; n = int(d*SR); o = np.empty(n+N); o[:N] = q
    for a in range(N, n+N, N-1):
        b_ = min(a+N-1, n+N); k = np.arange(a, b_)-N; o[a:b_] = dec*.5*(o[k]+o[np.maximum(k-1, 0)])
    y = o[N:]; return y*np.minimum(1, np.arange(n)/60)*np.minimum(1, (n-np.arange(n))/600)
bombo = lambda: np.sin(2*np.pi*(48*T(.3)+60*(1-np.exp(-T(.3)*30))/30))*np.exp(-T(.3)*13)
caja = lambda: filt(g.normal(size=int(.2*SR)), 900, 7000)*np.exp(-T(.2)*20)+.6*np.sin(2*np.pi*190*T(.2))*np.exp(-T(.2)*26)
hat = lambda d: filt(g.normal(size=int(.12*SR)), 6500, 14500)*np.exp(-T(.12)*d)
AC = [40, 40, 45, 40, 48, 50, 40, 47]
MEL = [(0, 76, 1), (1, 79, .5), (1.5, 78, .5), (2, 76, 1), (3, 71, 1), (4, 74, .5), (4.5, 76, 1.5), (6, 71, 2), (8, 76, 1), (9, 81, .5), (9.5, 79, .5), (10, 76, 1), (11, 72, 1), (12, 71, .5), (12.5, 74, .5), (13, 76, 3),
       (16, 79, 1), (17, 84, .5), (17.5, 83, .5), (18, 79, 1), (19, 76, 1), (20, 78, 1), (21, 81, .5), (21.5, 79, .5), (22, 78, 1), (23, 74, 1), (24, 76, .5), (24.5, 79, .5), (25, 76, .5), (25.5, 74, .5), (26, 76, 2), (28, 75, 1), (29, 78, 1), (30, 83, 2)]
for c in range(8):
    b0 = c*4; r_ = AC[c]
    for k in range(8): pon(b0+k*.5, sat(cuerda(r_+(12 if k in (3, 6) else 0), .28, .4, .99), 1.6), .62); pon(b0+k*.5, hat(45 if k % 2 == 0 else 22), .20)
    for k in (0, 1.5, 2.5): pon(b0+k, bombo(), 1.0)
    for k in (1, 3, 3.5) if c % 2 else (1, 3): pon(b0+k, caja(), .55)
    for k in (.5, 1.5, 2.5, 3.5):
        for m in (12, 19, 24, 27 if c not in (4, 5, 7) else 28): pon(b0+k, cuerda(r_+m, .22, .8, .985), .17)
for p, m, d in MEL:
    nrep = max(1, int(round(d*4))) if d >= 1 else 1            # trémolo de púa en las notas largas
    for k in range(nrep): y = cuerda(m, d*neg/nrep+.10, .9, .994); pon(p+k*d/nrep, y, .50); pon(p+k*d/nrep+.31, y, .13); pon(p+k*d/nrep+.62, y, .06)
guarda('musica', sat(mz/np.abs(mz).max(), 1.7), .8, 4)
