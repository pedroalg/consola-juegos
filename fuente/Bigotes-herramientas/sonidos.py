"""Efectos (sintetizados y algunos de Capa y Acero), ambientes y música de Bigotes. python3 sonidos.py ../Bigotes/snd ../CapaYAcero/snd
La música se escribe aquí como partitura y se toca con FluidSynth y el banco libre FluidR3 GM (licencia MIT)."""
import sys, os, subprocess, tempfile, random
import numpy as np, soundfile as sf, mido
from scipy.signal import butter, sosfilt, lfilter, resample_poly
OUT, CYA = sys.argv[1], sys.argv[2]; os.makedirs(OUT, exist_ok=True); SR = 44100; rng = np.random.default_rng(7)
def norm(x, pk=.8): return x/(np.abs(x).max()+1e-9)*pk
def ogg(p, x): # por trozos: libsndfile se cae con bloques vorbis muy largos
    x = np.asarray(x, np.float32)
    with sf.SoundFile(p, 'w', SR, 1 if x.ndim == 1 else x.shape[1], format='OGG', subtype='VORBIS') as f:
        for i in range(0, len(x), 4096): f.write(x[i:i+4096])
def save(n, x, pk=.8): ogg(f'{OUT}/{n}.ogg', norm(np.asarray(x, np.float32), pk))
def t(d): return np.arange(int(d*SR))/SR
def env(d, a=.005, k=6): x = t(d); return np.minimum(1, x/a)*np.exp(-x*k/d)*np.minimum(1, (d-x)/.01)
def filt(x, lo=None, hi=None, o=2):
    if lo: x = sosfilt(butter(o, lo, 'high', fs=SR, output='sos'), x)
    if hi: x = sosfilt(butter(o, hi, 'low', fs=SR, output='sos'), x)
    return x
def noise(d): return rng.normal(0, 1, int(d*SR))
def glide(pts, d): x = t(d); return np.interp(x/d, [p[0] for p in pts], [p[1] for p in pts])
def voz(d, f0, forms, breath=.05, tilt=.97, rough=0, vib=0): # voz con formantes: maullidos, ladridos, graznidos
    x = t(d); f = glide(f0, d)*(1+vib*np.sin(2*np.pi*6*x)); f = f*(1+rough*filt(noise(d), None, 90)*3); ph = np.cumsum(f)/SR; src = 2*(ph % 1)-1; src = np.append(0, np.diff(src))*.6+src*.4+noise(d)*breath; out = np.zeros_like(src); B = 256
    zi = [np.zeros(2) for _ in forms]
    for i in range(0, len(src), B):
        u = (i+B/2)/len(src); s = src[i:i+B]
        for j, (pts, bw, g) in enumerate(forms):
            fr = np.interp(u, [p[0] for p in pts], [p[1] for p in pts]); r = np.exp(-np.pi*bw/SR); a = [1, -2*r*np.cos(2*np.pi*fr/SR), r*r]; y, zi[j] = lfilter([(1-r)*g*8], a, s, zi=zi[j]); out[i:i+B] += y
    return out
def fade(x, a=.01, b=.03): n, m = int(a*SR), int(b*SR); x = x.copy(); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m); return x
def cya(n, k=1.): # reutiliza una grabación, con el tono cambiado
    x, r = sf.read(f'{CYA}/{n}.ogg'); x = x.mean(1) if x.ndim > 1 else x; q = int(1000*k); return resample_poly(x, SR//100*10, r//100*10*q//1000) if abs(k-1) > .01 or r != SR else x
def mix(*l): n = max(len(x) for x in l); o = np.zeros(n); [o.__setitem__(slice(0, len(x)), o[:len(x)]+x) for x in l]; return o
def later(x, d): return np.concatenate([np.zeros(int(d*SR)), x])
def bell(f, d=.6, k=7, ps=((1, 1), (2.76, .35), (5.4, .15))): x = t(d); return sum(a*np.sin(2*np.pi*f*p*x)*np.exp(-x*k*(1+.4*i)) for i, (p, a) in enumerate(ps))

def efectos():
    miau = lambda d, h=1.: fade(voz(d, [(0, 420*h), (.25, 640*h), (.6, 600*h), (1, 380*h)], [([(0, 500), (.35, 1050), (1, 550)], 120, 1), ([(0, 2100), (.35, 1700), (1, 1000)], 180, .7), ([(0, 3200), (1, 2900)], 250, .3)], .03, vib=.015), .03, .1)
    for i in range(1, 4): s = noise(.16)*env(.16, .02, 5); save(f'jump{i}', mix(filt(s, 500, 2600+i*300)*.5, np.sin(2*np.pi*np.cumsum(glide([(0, 210+i*15), (1, 430+i*25)], .13))/SR)*env(.13, .01, 4)*.5), .32)
    for i in (1, 2): save(f'land{i}', cya(f'land{i}', 1.25), .4)
    for i in (1, 2): save(f'step{i}', filt(cya(f'step{i}', 1.5), 200), .16)
    for i in range(1, 5): save(f'swipe{i}', cya(f'swish{i}', 1.3), .5)
    for i in (1, 2): save(f'dash{i}', cya(f'dash{i}', 1.2), .5)
    save('slide1', filt(noise(.35), 700, 5000)*env(.35, .02, 4), .3); save('slam1', mix(cya('thud1'), np.sin(2*np.pi*np.cumsum(glide([(0, 130), (1, 38)], .3))/SR)*env(.3, .003, 5)*.8), .8)
    for i in range(1, 4): save(f'hit{i}', mix(filt(noise(.12), 300, 3800-i*400)*env(.12, .002, 7)*.6, np.sin(2*np.pi*np.cumsum(glide([(0, 260-i*20), (1, 75)], .15))/SR)*env(.15, .002, 5)), .7)
    for i in range(1, 4): save(f'clang{i}', cya(f'clang{i}', 1.3), .4)
    save('hurt1', miau(.34, 1.45), .6); save('hurt2', miau(.3, 1.6), .6); save('die1', miau(.9, 1.1), .6); save('meow1', miau(.65), .45); save('meow2', miau(.5, 1.2), .45)
    def guau(h, d=.17): return fade(voz(d, [(0, 190*h), (.2, 330*h), (1, 130*h)], [([(0, 500), (.3, 900), (1, 450)], 160, 1), ([(0, 1300), (.3, 1600), (1, 1000)], 220, .6)], .22, rough=.05), .004, .05)
    for i, h in enumerate((1, .9, 1.15)): save(f'bark{i+1}', np.concatenate([guau(h), np.zeros(int(.07*SR)), guau(h*1.06, .15)]), .6)
    save('growl1', fade(voz(.5, [(0, 75), (1, 95)], [([(0, 350), (1, 500)], 140, 1), ([(0, 950), (1, 1100)], 260, .4)], .25, rough=.16), .05, .12), .5); save('lunge1', fade(voz(.24, [(0, 150), (.3, 230), (1, 150)], [([(0, 600), (1, 800)], 160, 1), ([(0, 1400), (1, 1500)], 260, .5)], .3, rough=.12), .01, .06), .55); save('effort1', guau(.8, .1), .3)
    for i, h in enumerate((1, 1.15)): save(f'whine{i+1}', fade(voz(.42, [(0, 820*h), (.2, 1150*h), (1, 520*h)], [([(0, 900), (1, 700)], 200, 1), ([(0, 2300), (1, 1900)], 300, .5)], .02, vib=.03), .01, .12), .45)
    for i in (1, 2, 3): save(f'squeak{i}', np.sin(2*np.pi*np.cumsum(glide([(0, 2300+i*150), (.4, 3300+i*200), (1, 2500)], .11))/SR)*env(.11, .008, 3), .25)
    def caw(h): return fade(voz(.3, [(0, 480*h), (.3, 560*h), (1, 400*h)], [([(0, 1100), (1, 950)], 140, 1), ([(0, 1900), (1, 1750)], 200, .9)], .3, rough=.2), .01, .08)
    save('caw1', np.concatenate([caw(1), np.zeros(3000), caw(.94)]), .45); save('caw2', caw(1.1), .45)
    for i in (1, 2): x = np.zeros(int(.3*SR)); [x.__setitem__(slice(a, a+900), x[a:a+900]+np.sin(2*np.pi*np.linspace(5200, 3300, 900)*np.arange(900)/SR)*np.hanning(900)) for a in rng.integers(0, len(x)-900, 7)]; save(f'bat{i}', x, .25)
    save('snip1', mix(filt(noise(.03), 2000)*env(.03, .001, 6), later(filt(noise(.04), 1500)*env(.04, .001, 6), .09)), .4); save('roll1', filt(noise(.6), 120, 900)*(1+np.sin(2*np.pi*22*t(.6)))*env(.6, .05, 2), .4)
    save('hey1', fade(voz(.42, [(0, 260), (.3, 380), (1, 270)], [([(0, 450), (.4, 650), (1, 400)], 110, 1), ([(0, 2100), (.4, 1800), (1, 2300)], 170, .5)], .03, vib=.02), .02, .1), .45); save('grunt1', fade(voz(.2, [(0, 300), (1, 220)], [([(0, 700), (1, 500)], 110, 1), ([(0, 1200), (1, 1100)], 170, .5)], .05), .01, .06), .4)
    for i in (1, 2): save(f'pot{i}', mix(filt(noise(.12), 900, 6000)*env(.12, .001, 8), *[later(bell(1500+300*k*rng.random(), .12, 40), .02+.04*rng.random()*k)*.25 for k in range(1, 7)]), .5)
    save('pick1', mix(filt(noise(.08), 300, 2200)*env(.08, .004, 6), np.sin(2*np.pi*170*t(.09))*env(.09, .004, 6)), .4); save('drop1', cya('thud2', 1.3), .5); save('throw1', cya('swish2', .9), .45); save('grab1', filt(noise(.09), 1400, 7000)*env(.09, .002, 5), .22); save('climb1', filt(noise(.14), 400, 2500)*env(.14, .02, 4), .22); save('rung1', filt(noise(.05), 250, 1300)*env(.05, .002, 6), .22); save('rung2', filt(noise(.05), 220, 1050)*env(.05, .002, 6), .22)
    for i, m in enumerate((0, 2, 4, 7, 9, 12, 14, 16)): f = 880*2**(m/12); save(f'fish{i+1}', mix(bell(f, .5, 9), later(bell(f*1.5, .45, 9), .05)*.6), .3)
    save('milk1', mix(*[later(bell(660*2**(m/12), .5, 7), i*.07) for i, m in enumerate((0, 4, 7, 12))]), .4); save('cp1', mix(*[later(bell(440*2**(m/12), 1.1, 4), i*.11) for i, m in enumerate((0, 7, 12, 16))]), .45); save('win1', mix(*[later(bell(523*2**(m/12), 1.2, 4), i*.12) for i, m in enumerate((0, 4, 7, 12, 7, 12, 16))]), .5); save('tick1', bell(1300, .07, 40), .2); save('stomp1', np.sin(2*np.pi*np.cumsum(glide([(0, 240), (.3, 560), (1, 300)], .18))/SR)*env(.18, .005, 4), .4)
    save('splash1', cya('splash1'), .6); save('thunder1', cya('thunder1'), .7); save('thunder2', cya('thunder2'), .7)
    # ronroneo cuando descansa
    x = t(3.); p = filt(noise(3.), 60, 420)*(.5+.5*np.sin(2*np.pi*25*x))**2*(.6+.4*np.sin(2*np.pi*x/1.5)); save('purr1', p, .4)
def lazo(x, ov=1.): n = int(ov*SR); r = x[:-n].copy(); k = np.linspace(0, 1, n); r[:n] = r[:n]*np.sqrt(k)+x[-n:]*np.sqrt(1-k); return r
def ambientes():
    d = 13.; g = lambda *a: [o.__setitem__(slice(i, i+len(s)), o[i:i+len(s)]+s*k) for i, s, k in a if i+len(s) < len(o)]
    o = filt(noise(d), 500, 7500)*.5+filt(noise(d), 100, 500)*.25
    for _ in range(900): s = np.sin(2*np.pi*rng.uniform(1200, 4200)*t(.012))*env(.012, .001, 5); g((rng.integers(0, len(o)-600), s, rng.uniform(.1, .9)))
    save('amb_lluvia', lazo(o), .3)
    o = filt(noise(d), 60, 260)*.25; x = t(d)
    for k, f in enumerate((4100, 4450, 3800)): ph = rng.random()*6; o += np.sin(2*np.pi*f*x)*(np.sin(2*np.pi*(17+k*2)*x+ph) > .2)*(np.sin(2*np.pi*x*(.7+k*.21)+ph) > .1)*.10
    save('amb_noche', lazo(filt(o, None, 6000)), .12)
    o = filt(noise(d), 40, 160)*.6
    for _ in range(16): f = rng.uniform(700, 1700); s = np.sin(2*np.pi*np.cumsum(glide([(0, f), (1, f*1.5)], .09))/SR)*env(.09, .002, 6); i = rng.integers(0, len(o)-SR*2); [g((i+int(q*SR*.21), s, .5*.45**q)) for q in range(5)]
    save('amb_cueva', lazo(o), .28)
    o = filt(noise(d), 40, 130)*.7+np.sin(2*np.pi*55*x)*.2+np.sin(2*np.pi*110.4*x)*.08
    for i in range(int(d/1.0)): s = filt(noise(.35), 900, 5000)*env(.35, .05, 3); g((int(i*SR*1.0), s, .22), (int((i*1.0+.5)*SR), np.sin(2*np.pi*88*t(.12))*env(.12, .002, 6), .6))
    save('amb_fabrica', lazo(o), .3)
    for a, b in (('viento', 'amb_wind'), ('mar', 'amb_waves')): save('amb_'+a, cya(b), .35)

# ------------------------------------------------------------------ música
N_ = {'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11}
def nota(s):
    if s == 'r': return None
    m = N_[s[0]]; i = 1
    while i < len(s) and s[i] in '#-': m += 1 if s[i] == '#' else -1; i += 1
    return m+12*(int(s[i:])+1)
SOLO = os.environ.get('SOLO') # SOLO=jefe: rehace solo esa pieza
def tocar(nombre, bpm, pistas, compases, tiempos=4, swing=0., pk=.6, gan=.55):
    if SOLO and nombre != SOLO: return
    """pistas: (programa, canal, volumen, panorama, [(tiempo, nota o lista, duración, fuerza)])"""
    mid = mido.MidiFile(ticks_per_beat=480); tr = mido.MidiTrack(); mid.tracks.append(tr); tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(bpm))); ev = []; tot = compases*tiempos
    for prog, ch, vol, pan, ns in pistas:
        ev += [(0, 0, mido.Message('program_change', channel=ch, program=prog)), (0, 0, mido.Message('control_change', channel=ch, control=7, value=vol)), (0, 0, mido.Message('control_change', channel=ch, control=10, value=pan)), (0, 0, mido.Message('control_change', channel=ch, control=91, value=62))]
        for rep in (0, 1):
            for b, n, d, v in ns:
                f = b % 1; bb = b+(swing if abs(f-.5) < .01 else 0)+rep*tot
                for q in (n if isinstance(n, (list, tuple)) else [n]):
                    m = nota(q) if isinstance(q, str) else q
                    if m is None: continue
                    a = max(0, int((bb+random.gauss(0, .008))*480)); vv = int(max(8, min(127, v+random.gauss(0, 4)))); ev += [(a, 2, mido.Message('note_on', channel=ch, note=m, velocity=vv)), (a+max(20, int(d*470)), 1, mido.Message('note_off', channel=ch, note=m))]
    ev.sort(key=lambda e: (e[0], e[1])); at = 0
    for a, _, m in ev: tr.append(m.copy(time=a-at)); at = a
    p = tempfile.mktemp('.mid'); w = tempfile.mktemp('.wav'); mid.save(p); subprocess.run(['fluidsynth', '-ni', '-g', str(gan), '-r', str(SR), '-F', w, '/usr/share/sounds/sf2/FluidR3_GM.sf2', p], check=True, capture_output=True)
    x, _ = sf.read(w); L = int(tot*60/bpm*SR); y = x[L:2*L].copy(); c = int(.02*SR); y[:c] = y[:c]*np.linspace(0, 1, c)[:, None]+x[2*L:2*L+c]*np.linspace(1, 0, c)[:, None]*0+x[L:L+c]*np.linspace(1, 0, c)[:, None]
    y = y/np.abs(y).max()*pk; ogg(f'{OUT}/mus_{nombre}.ogg', y); print(nombre, round(len(y)/SR, 1), 's')
def mel(s, v=80, leg=.92): # "nota:duración ..." seguido
    o = []; b = 0.
    for k in s.split(): n, d = k.split(':'); d = float(d); (n != 'r') and o.append((b, n, d*leg, v)); b += d
    return o, b
def des(ns, b): return [(a+b, n, d, v) for a, n, d, v in ns]
def acorde(raiz, t_): r = N_[raiz[0]]+(1 if '#' in raiz else -1 if '-' in raiz[1:] else 0); return [r+i for i in {'m': (0, 3, 7), 'm6': (0, 3, 7, 9), 'm7': (0, 3, 7, 10), '7': (0, 4, 7, 10), 'M': (0, 4, 7), 'M7': (0, 4, 7, 11), 'd': (0, 3, 6, 10), '7b9': (4, 7, 10, 13), '6': (0, 4, 7, 9)}[t_]]
def voces(c, base): return sorted({base+((n-base) % 12) for n in c})
def andante(prog, n=4): # contrabajo caminando hacia el siguiente acorde
    o = []
    for i, (r, k) in enumerate(prog):
        c = acorde(r, k); x = 36+((c[0]-4) % 12)+4-0; nx = acorde(*prog[(i+1) % len(prog)])[0]; nx = 36+((nx-4) % 12)+4; ap = nx+(1 if nx < x else -1); w = [x, x+c[1]-c[0], x+c[2]-c[0], ap] if i % 2 == 0 else [x, x+c[2]-c[0], x+c[1]-c[0]+0, ap]
        o += [(i*n+j, w[j], .9, 92-6*(j % 2)) for j in range(n)]
    return o
def escobillas(comp):
    o = []
    for i in range(comp): b = i*4; o += [(b, 51, .2, 58), (b+1, 51, .2, 50), (b+1.5, 51, .1, 34), (b+2, 51, .2, 56), (b+3, 51, .2, 50), (b+3.5, 51, .1, 34), (b+1, 44, .1, 55), (b+3, 44, .1, 55), (b+1, 38, .1, 24), (b+3, 38, .1, 26), (b, 36, .1, 34)]+([(b+3.5, 38, .1, 34)] if i % 4 == 3 else [])
    return o
def musica():
    random.seed(11); PJ = 9
    # tema de Bigotes en do menor: curioso, de puntillas
    A = "g4:0.5 c5:0.5 e-5:0.5 d5:0.5 c5:1 g4:1 a-4:0.5 c5:0.5 e-5:0.5 d5:0.5 c5:1.5 r:0.5 b4:0.5 d5:0.5 f5:0.5 e-5:0.5 d5:1 b4:1 c5:1.5 g4:0.5 e-4:1 r:1"
    B = "e-5:1 d5:0.5 c5:0.5 d5:1 g4:1 f5:1 e-5:0.5 d5:0.5 e-5:1.5 r:0.5 g5:1 f5:0.5 e-5:0.5 d5:0.5 e-5:0.5 f5:0.5 d5:0.5 c5:2.5 r:1.5"
    a, la = mel(A, 78); b, lb = mel(B, 82); pa = [('c', 'm6'), ('a-', '7'), ('g', '7'), ('c', 'm6')]; pb = [('c', 'm7'), ('f', 'm7'), ('g', '7'), ('c', 'm6')]
    prog = pa+pa+pb+pb+pa+pa; form = [(a, 0), (a, 16), (b, 32), (b, 48), (a, 64), (a, 80)]
    comp = [(i*4+q, voces(acorde(*c), 58), d, v) for i, c in enumerate(prog) for q, d, v in ((1.5, .3, 46), (3, .5, 42))]
    tocar('barrio', 104, [(32, 0, 112, 60, andante(prog)), (11, 1, 92, 84, comp), (71, 2, 100, 48, des(form[0][0], 0)+des(b, 32)+des(a, 64)), (59, 3, 78, 76, des(a, 16)+des(b, 48)+des(a, 80)), (0, PJ, 74, 64, escobillas(24))], 24, 4, swing=.16)
    # tejados: vals de pizzicatos y celesta
    p3 = [('a', 'm'), ('a', 'm'), ('d', 'm'), ('d', 'm'), ('e', '7'), ('e', '7'), ('a', 'm'), ('a', 'm'), ('f', 'M'), ('f', 'M'), ('c', 'M'), ('c', 'M'), ('b', 'd'), ('e', '7'), ('a', 'm'), ('a', 'm')]*2
    bj = [(i*3, 40+((acorde(*c)[0]-4) % 12), .8, 82) for i, c in enumerate(p3)]; ac = [(i*3+q, voces(acorde(*c)[:3], 60), .3, 56) for i, c in enumerate(p3) for q in (1, 2)]
    m1, _ = mel("e5:1 a5:1 g#5:1 a5:2 e5:1 f5:1 e5:1 d5:1 f5:2 r:1 d5:1 e5:1 f5:1 e5:2 b4:1 c5:1 d5:1 b4:1 a4:2 r:1 c5:1 f5:1 a5:1 c6:2 a5:1 g5:1 e5:1 g5:1 c5:2 r:1 d5:1 f5:1 b5:1 g#5:2 e5:1 a5:3 r:3", 78)
    tocar('tejados', 138, [(45, 0, 112, 56, bj), (45, 1, 96, 78, ac), (8, 2, 104, 64, m1+[(q+48, n, d, v-8) for q, n, d, v in m1]), (71, 3, 84, 46, des(m1, 48)), (48, 4, 44, 70, [(i*3, voces(acorde(*c)[:3], 52), 2.9, 44) for i, c in enumerate(p3)]), (0, PJ, 60, 64, [(i*3+q, 81 if q else 80, .1, 34) for i in range(32) for q in (0, 1, 2)])], 32, 3)
    # bajo tierra: ostinato grave, gotas de celesta y clarinete bajo
    os_, _ = mel("d2:0.5 r:0.5 d2:0.5 a2:0.5 g#2:0.5 r:0.5 f2:0.5 e2:0.5", 88); ost = [n for i in range(16) for n in des([(q, x_, d, v) for q, x_, d, v in os_], i*4)]
    gl = [(rng.integers(0, 64*2)/2, ['d6', 'f6', 'a5', 'g#5', 'c#6', 'e6', 'a6'][rng.integers(0, 7)], 1.2, int(rng.integers(38, 62))) for _ in range(34)]; c2, _ = mel("r:8 d4:1.5 e4:0.5 f4:1 g#4:1 a4:3 r:1 a4:1 g#4:1 f4:1 e4:1 d4:3 r:1 r:8 f4:1.5 g4:0.5 g#4:1 b4:1 a4:2 f4:2 e4:1 f4:0.5 e4:0.5 c#4:2 d4:4 r:4", 74)
    tocar('bajo', 88, [(45, 0, 108, 60, ost), (8, 1, 84, 80, gl), (70, 2, 92, 46, c2), (48, 3, 52, 64, [(i*8, c, 7.8, 50) for i, c in enumerate((['d3', 'a3', 'f4'], ['d3', 'g#3', 'f4'], ['d3', 'a3', 'e4'], ['c#3', 'g3', 'e4'])*2)]), (0, PJ, 70, 64, [(i*4+q, n, .2, v) for i in range(16) for q, n, v in ((0, 41, 58), (2.5, 41, 34), (3, 76, 26), (3.5, 77, 22))])], 16, 4, swing=.1)
    # puerto: vals de acordeón
    p4 = [('d', 'm'), ('d', 'm'), ('g', 'm'), ('d', 'm'), ('b-', 'M'), ('f', 'M'), ('a', '7'), ('d', 'm')]*4; mm, _ = mel("a4:1.5 d5:0.5 f5:1 e5:1.5 d5:0.5 a4:1 b-4:1 d5:1 g5:1 f5:2 r:1 f5:1.5 e5:0.5 d5:1 c5:2 a4:1 c#5:1 e5:1 g5:1 f5:2 r:1", 84); mb, _ = mel("d6:2 a5:1 f5:2 d5:1 g5:1 b-5:1 d6:1 a5:3 b-5:1.5 a5:0.5 g5:1 a5:1 f5:1 c5:1 e5:1 g5:1 c#5:1 d5:2 r:1", 80)
    tocar('puerto', 150, [(21, 0, 92, 64, des(mm, 0)+des(mm, 24)+des(mb, 48)+des(mm, 72)), (32, 1, 108, 58, [(i*3, 38+((acorde(*c)[0]-2) % 12), .9, 88) for i, c in enumerate(p4)]), (24, 2, 92, 84, [(i*3+q, voces(acorde(*c)[:3], 57), .5, 60) for i, c in enumerate(p4) for q in (1, 2)]), (73, 3, 78, 44, des(mm, 24)+des([(q, nota(n)+0, d, v-10) for q, n, d, v in mm], 72)), (48, 4, 44, 70, [(i*3, voces(acorde(*c)[:3], 50), 2.9, 46) for i, c in enumerate(p4)])], 32, 3)
    # medina: modo hijaz sobre re, laúd, flauta y darbuka
    mh, _ = mel("d5:1 e-5:0.5 f#5:0.5 g5:0.5 f#5:0.5 e-5:0.5 d5:0.5 c5:0.5 d5:0.5 e-5:1 d5:2 f#5:1 g5:0.5 a5:0.5 b-5:0.5 a5:0.5 g5:0.5 f#5:0.5 g5:0.5 f#5:0.5 e-5:0.5 f#5:0.5 d5:2", 80); mk, _ = mel("a5:1.5 b-5:0.5 a5:0.5 g5:0.5 f#5:1 g5:1 a5:0.5 g5:0.5 f#5:0.5 e-5:0.5 d5:1 r:0 e-5:0.5 f#5:0.5 g5:0.5 a5:0.5 f#5:1 e-5:1 d5:3 r:1", 78)
    lb_, _ = mel("d3:1 a3:0.5 d3:0.5 e-3:0.5 d3:0.5 a2:1", 84); lb2, _ = mel("g2:1 d3:0.5 g3:0.5 f#3:0.5 e-3:0.5 d3:1", 84); lb3 = [n for i in range(16) for n in des(lb2 if i % 8 in (5, 6) else lb_, i*4)]
    dar = [(i*4+q, n, .2, v) for i in range(16) for q, n, v in ((0, 64, 88), (.5, 62, 44), (1, 62, 62), (1.5, 62, 40), (2, 64, 78), (2.5, 62, 38), (3, 62, 64), (3.5, 54, 34), (1, 54, 30))]
    tocar('medina', 100, [(24, 0, 108, 50, lb3), (105, 1, 78, 82, des(mh, 0)+des(mh, 32)), (75, 2, 92, 62, des(mk, 16)+des(mk, 48)+des(mh, 32)), (48, 3, 48, 64, [(i*8, ['d3', 'a3', 'd4'], 7.9, 46) for i in range(8)]), (0, PJ, 92, 64, dar)], 16, 4)
    # de vuelta a casa: el tema en mayor
    A2 = "g4:0.5 c5:0.5 e5:0.5 d5:0.5 c5:1 g4:1 a4:0.5 c5:0.5 e5:0.5 d5:0.5 c5:1.5 r:0.5 b4:0.5 d5:0.5 f5:0.5 e5:0.5 d5:1 b4:1 c5:1.5 g4:0.5 e4:1 r:1"; B2 = "e5:1 d5:0.5 c5:0.5 d5:1 g4:1 f5:1 e5:0.5 d5:0.5 e5:1.5 r:0.5 g5:1 f5:0.5 e5:0.5 d5:0.5 e5:0.5 f5:0.5 d5:0.5 c5:2.5 r:1.5"
    a2, _ = mel(A2, 80); b2, _ = mel(B2, 82); q1 = [('c', '6'), ('a', 'm7'), ('g', '7'), ('c', '6')]; q2 = [('c', 'M7'), ('d', 'm7'), ('g', '7'), ('c', '6')]; pr = q1+q1+q2+q1
    tocar('casa', 112, [(32, 0, 110, 60, andante(pr)), (26, 1, 90, 84, [(i*4+q, voces(acorde(*c), 55), d, v) for i, c in enumerate(pr) for q, d, v in ((0, .5, 48), (1.5, .3, 44), (3, .5, 46))]), (71, 2, 100, 48, des(a2, 0)+des(b2, 32)), (11, 3, 92, 74, des(a2, 16)+des(a2, 48)), (0, PJ, 74, 64, escobillas(16))], 16, 4, swing=.16)
def jefe(): # persecución: bajo en corcheas, metales y tambores
    random.seed(5); P_ = [('c', 'm'), ('c', 'm'), ('a-', 'M'), ('g', '7'), ('c', 'm'), ('f', 'm'), ('d', 'd'), ('g', '7')]*2; bs = []
    for i, c in enumerate(P_):
        x = 36+((acorde(*c)[0]-4) % 12)+4-4*0; bs += [(i*4+q*.5, x+(12 if q in (3, 6) else 0)+(1 if q == 7 else 0), .42, 104-10*(q % 2)) for q in range(8)]
    a, _ = mel("c5:0.5 r:0.5 c5:0.5 e-5:0.5 d5:0.5 c5:0.5 g4:1 r:1 c5:0.5 e-5:0.5 f#5:1 f5:0.5 e-5:0.5 e-5:1.5 c5:0.5 a-4:1 c5:1 b4:0.5 d5:0.5 f5:0.5 a-5:0.5 g5:2 g5:1 f5:0.5 e-5:0.5 d5:0.5 e-5:0.5 c5:1 f5:1 e-5:0.5 d5:0.5 c5:0.5 d5:0.5 f5:1 a-5:1 g5:0.5 f5:0.5 e-5:0.5 d5:0.5 c5:1 b4:1 d5:1 g4:1 b4:0.5 c5:0.5", 92)
    st = [(i*4+q, voces(acorde(*c)[:3], 55), .25, 88) for i, c in enumerate(P_) for q in (0, 1.5, 3)]
    dr = [(i*4+q, n, .15, v) for i in range(16) for q, n, v in ((0, 36, 108), (1.5, 36, 84), (2, 36, 96), (1, 38, 104), (3, 38, 106), (3.75, 38, 60), (0, 42, 60), (.5, 42, 44), (1, 42, 58), (1.5, 42, 44), (2, 42, 60), (2.5, 42, 44), (3, 42, 58), (3.5, 46, 54))]+[(28+q, n, .2, 100) for q, n in ((2, 47), (2.5, 45), (3, 43), (3.5, 41))]+[(60+q, n, .2, 100) for q, n in ((2, 47), (2.5, 45), (3, 43), (3.5, 41))]+[(0, 49, 1, 90), (32, 49, 1, 90)]
    tocar('jefe', 152, [(33, 0, 112, 60, bs), (61, 1, 88, 78, st), (56, 2, 88, 50, des(a, 0)), (71, 3, 92, 52, des(a, 32)), (48, 4, 60, 64, [(i*4, voces(acorde(*c)[:3], 48), 3.9, 62) for i, c in enumerate(P_)]), (0, 9, 100, 64, dr)], 16, 4)
def rebote(): d = .28; x = t(d); save('boing1', np.sin(2*np.pi*np.cumsum(glide([(0, 170), (.25, 420), (1, 300)], d)*(1+.12*np.sin(2*np.pi*26*x)))/SR)*env(d, .004, 4), .42)
if not SOLO: efectos(); ambientes(); musica()
rebote(); jefe()
print(len(os.listdir(OUT)), sum(os.path.getsize(f'{OUT}/{f}') for f in os.listdir(OUT))/1e6, 'MB')
