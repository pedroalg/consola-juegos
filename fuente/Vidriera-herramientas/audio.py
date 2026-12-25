"""Musica y efectos originales de Vidriera."""
import numpy as np, wave, subprocess, os
SR = 44100
OUT = "/home/claude/vidriera"

def save(name, x):
    x = np.clip(x, -1, 1)
    w = wave.open(f"/tmp/{name}.wav", "wb")
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((x * 32000).astype("<i2").tobytes()); w.close()

def bell(f, d, bright=1.0):
    t = np.arange(int(SR * d)) / SR
    x = (np.sin(2*np.pi*f*t) * np.exp(-3.2*t/d)
         + .35*bright*np.sin(2*np.pi*f*2.0*t) * np.exp(-6*t/d)
         + .16*bright*np.sin(2*np.pi*f*3.01*t) * np.exp(-11*t/d))
    a = min(len(t), 150)
    x[:a] *= np.linspace(0, 1, a)
    x[-600:] *= np.linspace(1, 0, 600)
    return x

def hz(m): return 440 * 2 ** ((m - 69) / 12)

# --- musica: 16 compases, arpegio + bajo + melodia, en re dorico ---
beat = 60 / 104
e = beat / 2
bars = 16
N = int(bars * 8 * e * SR)
mix = np.zeros(N)
def add(at, x, g):
    i = (int(at * SR) + np.arange(len(x))) % N   # la cola vuelve al principio: bucle sin corte
    np.add.at(mix, i, x * g)
chords = [(50,57,60,65),(48,55,60,64),(43,55,59,62),(50,57,60,65),
          (53,57,60,64),(48,55,60,64),(52,55,59,62),(45,57,60,64),
          (46,58,62,65),(53,57,60,65),(43,55,58,62),(50,57,60,64),
          (46,58,62,65),(48,55,60,64),(45,57,60,64),(45,55,61,64)]
pat = [1,3,2,3,1,3,2,3]
mel = {0:[(0,81,3),(3,79,1),(4,77,4)],1:[(0,76,2),(2,72,2),(4,79,4)],2:[(0,74,3),(3,76,1),(4,71,4)],
       3:[(2,69,2),(4,72,2),(6,74,2)],4:[(0,76,3),(3,77,1),(4,81,4)],5:[(0,79,4),(4,76,2),(6,72,2)],
       6:[(0,74,3),(3,71,1),(4,67,4)],7:[(0,69,6)],
       8:[(0,77,2),(2,74,2),(4,82,4)],9:[(0,81,3),(3,77,1),(4,72,4)],10:[(0,74,2),(2,70,2),(4,79,4)],
       11:[(0,77,2),(2,76,2),(4,69,4)],12:[(0,70,2),(2,74,2),(4,77,4)],13:[(0,79,3),(3,76,1),(4,72,4)],
       14:[(0,76,4),(4,81,4)],15:[(0,79,2),(2,76,2),(4,73,4)]}
for b, ch in enumerate(chords):
    t0 = b * 8 * e
    for k in (0, 4): add(t0 + k*e, bell(hz(ch[0]-12 if ch[0] > 45 else ch[0]), 1.6, .8), .30)
    for k, p in enumerate(pat): add(t0 + k*e, bell(hz(ch[p]), .8, .5), .13)
    for s, m, d in mel[b]: add(t0 + s*e, bell(hz(m), d*e + .7), .20)
wet = mix.copy()
for d, g in ((.19, .28), (.37, .18), (.61, .10)):
    wet += np.roll(mix, int(d*SR)) * g
save("musica", wet / np.abs(wet).max() * .8)

# --- efectos ---
def seq(notes, gap, d):
    x = np.zeros(int(SR * (gap*len(notes) + d)))
    for i, m in enumerate(notes):
        b = bell(hz(m), d); k = int(i*gap*SR); x[k:k+len(b)] += b
    return x / np.abs(x).max()
rng = np.random.default_rng(7)
def noise(d, k):
    n = rng.standard_normal(int(SR*d)); t = np.arange(len(n))/SR
    return np.diff(n, prepend=0) * np.exp(-k*t) * .3
def thud(f, d):
    t = np.arange(int(SR*d))/SR
    return np.sin(2*np.pi*(f*t - f*.8*t*t)) * np.exp(-14*t)
save("mover", bell(1250, .05) * .25)
save("girar", seq([86, 91], .025, .10) * .3)
save("fijar", thud(170, .16) * .6)
c = thud(120, .25) * .8; q = noise(.1, 50); c[:len(q)] += q * .5; save("caer", c)
save("guardar", seq([74, 81], .06, .18) * .4)
def shatter(notes):
    x = seq(notes, .05, .6) * .6; q = noise(.35, 12); x[:len(q)] += q * .55; return x
save("linea", shatter([77, 81, 84]))
save("vitral", shatter([74, 77, 81, 84, 86, 93]))
save("nivel", seq([69, 74, 77, 81, 86], .08, .7) * .6)
save("fin", seq([74, 72, 69, 65, 62], .2, 1.2) * .6)
save("menu", bell(880, .1) * .3)

os.makedirs(f"{OUT}/sonido", exist_ok=True)
for n in "musica mover girar fijar caer guardar linea vitral nivel fin menu".split():
    if n == "musica":
        subprocess.run(["ffmpeg","-y","-loglevel","error","-i",f"/tmp/{n}.wav","-c:a","libvorbis","-q:a","3",f"{OUT}/sonido/{n}.ogg"], check=True)
    else:
        subprocess.run(["ffmpeg","-y","-loglevel","error","-i",f"/tmp/{n}.wav","-ar","22050","-c:a","pcm_s16le",f"{OUT}/sonido/{n}.wav"], check=True)
print(N/SR, "s"); print(os.listdir(f"{OUT}/sonido"))
