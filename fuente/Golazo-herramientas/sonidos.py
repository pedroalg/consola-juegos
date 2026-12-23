#!/usr/bin/env python3
"""Genera la música y los sonidos de Golazo (carpeta Golazo/snd) por síntesis. Necesita numpy, scipy y ffmpeg.
Uso: python3 sonidos.py            (escribe en ../Golazo/snd)"""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import fftconvolve

SR = 44100
rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Golazo', 'snd')


# ------------------------------------------------------------------ utilidades
def band(n, lo, hi, tilt=0.0, edge=.25):
    """Ruido de banda [lo, hi] Hz, periódico (se puede repetir en bucle sin corte). tilt en dB/octava."""
    f = np.fft.rfftfreq(n, 1/SR)
    mag = np.zeros_like(f)
    ok = f > 0
    lf = np.log2(np.maximum(f, 1e-9))
    a = np.clip((lf - np.log2(lo))/edge + .5, 0, 1)
    b = np.clip((np.log2(hi) - lf)/edge + .5, 0, 1)
    mag[ok] = (a*b)[ok]*10**(tilt*(lf[ok] - np.log2(lo))/20)
    spec = mag*np.exp(1j*rng.uniform(0, 2*np.pi, len(f)))
    x = np.fft.irfft(spec, n)
    return x/(np.sqrt(np.mean(x*x)) + 1e-12)


def slow(n, cycles, depth=1.0, k=4):
    """Envolvente lenta periódica entre (1 - depth) y 1."""
    t = np.arange(n)/n
    e = np.zeros(n)
    for _ in range(k):
        e += np.sin(2*np.pi*(rng.integers(1, cycles + 1)*t + rng.uniform()))*rng.uniform(.4, 1)
    e = (e - e.min())/(e.max() - e.min() + 1e-9)
    return 1 - depth + depth*e


def reverb(x, wet=.3, decay=.28, length=.9, loop=False):
    n = int(length*SR)
    ir = rng.standard_normal(n)*np.exp(-np.arange(n)/SR/decay)
    ir[:int(.012*SR)] = 0
    ir /= np.sqrt(np.sum(ir*ir))
    y = fftconvolve(x, ir)
    if loop:
        out = y[:len(x)].copy(); tail = y[len(x):]; out[:len(tail)] += tail
    else:
        out = y
        x = np.concatenate([x, np.zeros(len(y) - len(x))])
    return x*(1 - wet*.4) + out*wet


def env(n, a=.005, r=.05):
    e = np.ones(n)
    na, nr = max(1, int(a*SR)), max(1, int(r*SR))
    e[:na] = np.linspace(0, 1, na); e[-nr:] *= np.linspace(1, 0, nr)
    return e


def norm(x, peak=.89):
    return x*(peak/(np.max(np.abs(x)) + 1e-12))


def soft(x, drive=1.0):
    return np.tanh(x*drive)/np.tanh(drive)


def put(buf, x, at, loop=False):
    i = int(at*SR)
    if loop:
        idx = (i + np.arange(len(x))) % len(buf)
        np.add.at(buf, idx, x)
    else:
        j = min(len(buf), i + len(x))
        if j > i: buf[i:j] += x[:j - i]


# Estos los pone sonidos_reales.py a partir de grabaciones; aquí no se pisan.
REALES = {'grada', 'cantico', 'gol', 'uy', 'aplauso', 'chut', 'pase', 'toque'}

def save(name, x, q=4):
    if name in REALES and '--todo' not in sys.argv: return
    os.makedirs(OUT, exist_ok=True)
    wav = os.path.join(OUT, name + '.wav')
    with wave.open(wav, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1)*32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', str(q), os.path.join(OUT, name + '.ogg')], check=True)
    os.remove(wav)
    print('%-12s %5.1f s  rms %.3f' % (name, len(x)/SR, np.sqrt(np.mean(x*x))))


# ------------------------------------------------------------------ público
def crowd_bed(dur):
    n = int(dur*SR)
    x = band(n, 180, 3200, tilt=-4.5)*.8*slow(n, 3, .35)
    for _ in range(36):                      # grupos de voces que suben y bajan
        fc = rng.uniform(350, 2100)
        x += band(n, fc*.82, fc*1.22, edge=.12)*slow(n, int(dur*.9), .9, 3)**2*rng.uniform(.12, .3)
    x += band(n, 60, 180)*.25*slow(n, 4, .6)
    x += band(n, 3200, 9000, tilt=-6)*.1*slow(n, 5, .6)
    return x


def shout(dur, vowel='o', n_voices=1):
    """Grito colectivo con formantes de vocal."""
    n = int(dur*SR)
    F = {'o': [(430, 1.0), (820, .6), (2500, .12)], 'a': [(720, 1.0), (1150, .7), (2600, .2)],
         'u': [(330, 1.0), (760, .4), (2300, .06)], 'e': [(480, 1.0), (1800, .5), (2500, .25)]}[vowel]
    x = np.zeros(n)
    for fc, g in F:
        x += band(n, fc*.8, fc*1.25, edge=.2)*g
    x += band(n, 150, 4000, tilt=-5)*.35
    return x/np.sqrt(np.mean(x*x))


def claps(count=28, spread=.03):
    n = int(.4*SR)
    x = np.zeros(n)
    for _ in range(count):
        m = int(rng.uniform(.03, .06)*SR)
        c = band(m, rng.uniform(800, 1300), rng.uniform(2800, 4500))*np.exp(-np.arange(m)/SR/rng.uniform(.008, .016))
        put(x, c*rng.uniform(.4, 1), abs(rng.normal(0, spread)))
    return x/np.max(np.abs(x))


def drum(f0=85, dur=.35):
    t = np.arange(int(dur*SR))/SR
    f = f0*(1 + 1.2*np.exp(-t/.02))
    return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.11) + band(len(t), 150, 900)*np.exp(-t/.02)*.25


def chant():
    """Palmas a ritmo con bombo y grito al final: 4 compases en bucle."""
    beat = .5
    dur = 16*beat
    x = np.zeros(int(dur*SR))
    pat = [0, 1, 2, 2.5, 3, 4, 4.5, 5, 5.5, 6, 6.5]          # 1-2, 1-2-3, 1-2-3-4, y grito
    for rep in range(2):
        base = rep*8*beat
        for p in pat:
            put(x, claps()*rng.uniform(.8, 1), base + p*beat, True)
            if p == int(p): put(x, drum()*.9, base + p*beat, True)
        s = shout(.55, 'e')*env(int(.55*SR), .03, .35)
        put(x, s*.55, base + 7*beat, True)
    return reverb(x, .35, .35, 1.2, loop=True)


def ole():
    """Cántico: 'oooo-oo-oo' en tres notas, hecho con bandas estrechas de voces."""
    beat = .46
    notes = [(0, 3, 57), (3, 1, 59), (4, 2, 61), (6, 2, 59), (8, 3, 57), (11, 1, 56), (12, 4, 57)]
    dur = 16*beat
    x = np.zeros(int(dur*SR))
    for st, ln, midi in notes:
        n = int(ln*beat*SR)
        f0 = 440*2**((midi - 69)/12)
        v = np.zeros(n)
        for h, g in ((1, 1), (2, .8), (3, .55), (4, .3), (5, .2), (6, .1)):
            v += band(n, f0*h*.972, f0*h*1.028, edge=.04)*g       # coro desafinado alrededor de cada armónico
        v *= env(n, .07, .12)
        put(x, v, st*beat, True)
    x = x/np.max(np.abs(x))
    return reverb(x, .4, .4, 1.3, loop=True)


def roar():
    dur = 6.0
    n = int(dur*SR)
    t = np.arange(n)/SR
    x = shout(dur, 'a')*1.0 + crowd_bed(dur)*.5 + band(n, 2500, 9000, tilt=-5)*.25
    e = np.minimum(1, t/.12)*(.22 + .78*np.exp(-np.maximum(0, t - 1.4)/1.5))*np.minimum(1, (dur - t)/.8)
    x *= e*(1 + .12*np.sin(2*np.pi*5.5*t)*np.exp(-t/2))
    for _ in range(6):                        # silbidos de la grada
        st = rng.uniform(.2, 3.5); ln = rng.uniform(.4, 1.0)
        tt = np.arange(int(ln*SR))/SR
        f = rng.uniform(1900, 2900)*(1 + .12*tt/ln) + 40*np.sin(2*np.pi*7*tt)
        put(x, np.sin(2*np.pi*np.cumsum(f)/SR)*env(len(tt), .08, .3)*.035, st)
    return reverb(x, .25, .4, 1.0)[:n]


def ooh():
    dur = 1.9
    n = int(dur*SR)
    t = np.arange(n)/SR
    mixv = np.clip(t/.9, 0, 1)
    x = shout(dur, 'u')*(1 - mixv*.6) + shout(dur, 'o')*.5 + crowd_bed(dur)*.3
    x *= np.minimum(1, t/.07)*np.exp(-np.maximum(0, t - .35)/.55)
    return reverb(x, .25, .35, .9)


def applause():
    dur = 3.0
    n = int(dur*SR)
    x = np.zeros(n)
    for _ in range(700):
        m = int(rng.uniform(.02, .05)*SR)
        c = band(m, rng.uniform(700, 1500), rng.uniform(2500, 5000))*np.exp(-np.arange(m)/SR/rng.uniform(.006, .014))
        st = rng.beta(1.3, 2.2)*(dur - .1)
        put(x, c*rng.uniform(.3, 1), st)
    x = x/np.max(np.abs(x)) + crowd_bed(dur)*.12*np.linspace(1, .3, n)
    return reverb(x, .3, .3, .8)


# ------------------------------------------------------------------ efectos
def rain():
    """Lluvia sobre el estadio: siseo constante con un fondo más grave, en bucle."""
    n = int(SR*6)
    return band(n, 2200, 11000, tilt=-1.5)*.8*slow(n, 3, .25) + band(n, 300, 1400, tilt=-4)*.45*slow(n, 2, .3)


def whistle(parts):
    """parts: lista de (inicio, duración)."""
    dur = max(s + d for s, d in parts) + .15
    x = np.zeros(int(dur*SR))
    for s, d in parts:
        n = int(d*SR)
        t = np.arange(n)/SR
        trill = 1 + .38*np.sin(2*np.pi*47*t + .4*np.sin(2*np.pi*9*t))
        f = 3350*(1 + .012*np.sin(2*np.pi*47*t)) + 120*np.exp(-t/.03)
        ph = 2*np.pi*np.cumsum(f)/SR
        w = (np.sin(ph) + .22*np.sin(2*ph + .5) + .07*np.sin(3*ph))*trill
        w += band(n, 2500, 9000)*.1
        put(x, w*env(n, .012, .04), s)
    return reverb(norm(x, .7), .22, .3, .7)


def kick(power=1.0):
    n = int(.22*SR)
    t = np.arange(n)/SR
    f = 55 + (150 + 60*power)*np.exp(-t/.022)
    thump = np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/(.04 + .025*power))
    slap = band(n, 700, 3800 + 1500*power)*np.exp(-t/.011)*(.5 + .35*power)
    leather = band(n, 250, 900)*np.exp(-t/.03)*.5
    return soft((thump + slap + leather)*env(n, .001, .03), 1.5)


def bounce():
    n = int(.14*SR)
    t = np.arange(n)/SR
    f = 110 + 160*np.exp(-t/.015)
    return (np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.035) + band(n, 400, 2500)*np.exp(-t/.012)*.3)*env(n, .001, .02)


def net():
    n = int(.7*SR)
    t = np.arange(n)/SR
    sw = band(n, 1500, 8000, tilt=-3)*np.minimum(1, t/.02)*np.exp(-t/.16)*(1 + .5*np.sin(2*np.pi*31*t))
    return sw*.8 + np.pad(kick(.4), (0, n - int(.22*SR)))*.6


def post():
    n = int(.9*SR)
    t = np.arange(n)/SR
    x = np.zeros(n)
    for f, g, d in ((412, .9, .28), (1037, 1, .32), (1869, .7, .25), (2790, .5, .18), (3930, .3, .12), (5210, .2, .08)):
        x += np.sin(2*np.pi*f*t + rng.uniform(0, 6))*g*np.exp(-t/d)
    x += band(n, 1000, 8000)*np.exp(-t/.004)*1.5
    return x*env(n, .0005, .1)


def tackle():
    n = int(.25*SR)
    t = np.arange(n)/SR
    return band(n, 300, 2600, tilt=-3)*np.exp(-t/.05) + np.sin(2*np.pi*90*t)*np.exp(-t/.04)*.8


def slide():
    n = int(.45*SR)
    t = np.arange(n)/SR
    return band(n, 1200, 7000, tilt=-3)*np.minimum(1, t/.03)*np.exp(-t/.14)*(1 + .3*np.sin(2*np.pi*23*t))


def catch():
    n = int(.2*SR)
    t = np.arange(n)/SR
    return np.sin(2*np.pi*(70 + 90*np.exp(-t/.02))*t)*np.exp(-t/.045) + band(n, 500, 3000)*np.exp(-t/.018)*.7


def blip(f1, f2=None, d=.07):
    n = int(d*SR)
    t = np.arange(n)/SR
    f = np.full(n, f1) if not f2 else np.where(t < d/2, f1, f2)
    ph = 2*np.pi*np.cumsum(f)/SR
    return (np.sin(ph) + .3*np.sin(2*ph))*env(n, .004, d*.5)


# ------------------------------------------------------------------ música
def mf(m): return 440*2**((m - 69)/12)


def saw(f, n, harm=14, detune=0.0):
    t = np.arange(n)/SR
    x = np.zeros(n)
    for k in range(1, harm + 1):
        if f*k > 9000: break
        x += np.sin(2*np.pi*f*k*(1 + detune)*t + k)/k
    return x


def brass(m, dur, vib=True):
    n = int(dur*SR)
    t = np.arange(n)/SR
    f = mf(m)*(1 + (.006*np.sin(2*np.pi*5.5*t)*np.minimum(1, t/.25) if vib else 0))
    ph = 2*np.pi*np.cumsum(f)/SR
    x = np.zeros(n)
    bright = .35 + .65*np.exp(-t/.25)
    for k in range(1, 11):
        if mf(m)*k > 8000: break
        x += np.sin(ph*k)*(1/k)*(bright**(k - 1) if k > 1 else 1)*(1.2 if k in (2, 3) else 1)
    a = np.minimum(1, t/.02)*np.minimum(1, (dur - t)/.05)*(.75 + .25*np.exp(-t/.15))
    return x*a


def bass(m, dur):
    n = int(dur*SR)
    t = np.arange(n)/SR
    x = saw(mf(m), n, 6)*.6*np.exp(-t/.25) + np.sin(2*np.pi*mf(m)*t)
    return x*np.minimum(1, t/.006)*np.minimum(1, (dur - t)/.03)


def stab(notes, dur=.2):
    n = int(dur*SR)
    t = np.arange(n)/SR
    x = sum(saw(mf(m), n, 9, d) for m in notes for d in (-.004, .004))
    return x*np.minimum(1, t/.004)*np.exp(-t/.07)


def d_kick():
    n = int(.3*SR); t = np.arange(n)/SR
    return np.sin(2*np.pi*np.cumsum(48 + 110*np.exp(-t/.025))/SR)*np.exp(-t/.09) + band(n, 1000, 5000)*np.exp(-t/.003)*.3


def d_snare():
    n = int(.25*SR); t = np.arange(n)/SR
    return band(n, 900, 8000)*np.exp(-t/.06)*.8 + np.sin(2*np.pi*190*t)*np.exp(-t/.04)*.6


def d_hat(open_=False):
    n = int((.18 if open_ else .05)*SR); t = np.arange(n)/SR
    return band(n, 6500, 15000)*np.exp(-t/(.06 if open_ else .012))


def d_clap():
    return claps(8, .012)[:int(.2*SR)]


CH = {'D': (38, [62, 66, 69]), 'G': (43, [62, 67, 71]), 'Bm': (35, [62, 66, 71]), 'A': (33, [61, 64, 69]),
      'Em': (40, [59, 64, 67])}
PROG = ['D', 'G', 'Bm', 'A', 'D', 'G', 'Bm', 'A', 'G', 'A', 'D', 'Bm', 'G', 'A', 'D', 'D']
MEL = [
    [(69, 2), (74, 2), (78, 3), (76, 1)], [(74, 2), (71, 2), (67, 2), (71, 2)],
    [(78, 3), (76, 1), (74, 2), (71, 2)], [(73, 2), (76, 2), (81, 4)],
    [(69, 2), (74, 2), (78, 3), (79, 1)], [(81, 2), (79, 2), (78, 2), (74, 2)],
    [(71, 2), (74, 2), (78, 2), (76, 1), (74, 1)], [(76, 6), (None, 2)],
    [(79, 3), (78, 1), (79, 2), (74, 2)], [(81, 3), (79, 1), (81, 2), (76, 2)],
    [(78, 2), (81, 2), (78, 2), (74, 2)], [(71, 2), (74, 2), (78, 4)],
    [(79, 3), (78, 1), (79, 2), (74, 2)], [(81, 3), (79, 1), (81, 2), (76, 2)],
    [(74, 1), (74, 1), (None, 1), (74, 1), (78, 2), (81, 2)], [(74, 6), (None, 2)],
]


def music():
    bpm = 126
    e = 60/bpm/2                    # corchea
    bar = 8*e
    n = int(round(16*bar*SR))
    drums, bs, st, ld = np.zeros(n), np.zeros(n), np.zeros(n), np.zeros(n)
    K, S, H, HO, CL = d_kick(), d_snare(), d_hat(), d_hat(True), d_clap()
    for b, ch in enumerate(PROG):
        t0 = b*bar
        root, triad = CH[ch]
        # batería
        for i in range(8):
            put(drums, H*(.35 if i % 2 == 0 else .22), t0 + i*e, True)
        put(drums, HO*.22, t0 + 7*e, True)
        for i in (0, 3, 4):
            put(drums, K*(1 if i != 3 else .7), t0 + i*e, True)
        for i in (2, 6):
            put(drums, S*.7, t0 + i*e, True); put(drums, CL*.5, t0 + i*e, True)
        if b in (7, 15):
            for i in range(4): put(drums, S*(.35 + .12*i), t0 + 6*e + i*e/2, True)
        # bajo
        for i, off in enumerate((0, None, 0, 12, None, 0, 7, 12)):
            if off is not None: put(bs, bass(root + off, e*.92), t0 + i*e, True)
        # acordes a contratiempo
        for i in (1, 3, 5, 7):
            put(st, stab(triad), t0 + i*e, True)
        # melodía (la segunda mitad lleva octava por debajo de refuerzo)
        pos = 0
        for m, ln in MEL[b]:
            if m is not None:
                v = brass(m, ln*e*.94)
                if b >= 8: v = v + brass(m - 12, ln*e*.94)*.6
                put(ld, v, t0 + pos*e, True)
            pos += ln
    mix = norm(drums)*.8 + norm(bs)*.62 + norm(st)*.2 + norm(reverb(norm(ld), .3, .3, .8, loop=True))*.5
    return norm(soft(norm(mix), 1.6), .8)


def fanfare(seq, tail=.6):
    e = .13
    dur = sum(l for _, l in seq)*e + tail
    x = np.zeros(int(dur*SR))
    pos = 0
    for notes, ln in seq:
        if notes:
            for m in notes: put(x, brass(m, ln*e*.95 + (tail*.6 if pos + ln == sum(l for _, l in seq) else 0)), pos*e)
        pos += ln
    return norm(reverb(norm(x), .3, .35, .9), .8)


def main():
    loop = 12.0
    save('grada', norm(soft(norm(crowd_bed(loop)), 1.3), .7), 3)
    save('cantico', norm(ole(), .7), 3)
    save('gol', norm(soft(norm(roar()), 1.4), .92), 4)
    save('uy', norm(ooh(), .8), 3)
    save('aplauso', norm(applause(), .7), 3)
    save('pito1', whistle([(0, .38)]))
    save('pito2', whistle([(0, .3), (.42, .6)]))
    save('pito3', whistle([(0, .28), (.4, .28), (.8, 1.0)]))
    save('toque', norm(kick(.3), .7)); save('pase', norm(kick(.6), .8)); save('chut', norm(kick(1.0), .95))
    save('bote', norm(bounce(), .6)); save('red', norm(net(), .8)); save('palo', norm(post(), .8))
    save('choque', norm(tackle(), .7)); save('plancha', norm(slide(), .6)); save('parada', norm(catch(), .8))
    save('menu1', norm(blip(990), .35)); save('menu2', norm(blip(660, 990, .12), .4)); save('menu3', norm(blip(520, 390, .12), .35))
    save('lluvia', norm(rain(), .5), 3)
    save('musica', music(), 5)
    save('fanfarria', fanfare([([62], 1), ([66], 1), ([69], 1), ([74, 66, 69], 5)]))
    save('victoria', fanfare([([62], 2), ([62], 1), ([66], 1), ([69], 2), ([66], 1), ([69], 1), ([74], 2), ([73], 2), ([74, 78, 81], 6)], .9))
    save('derrota', fanfare([([71], 3), ([69], 3), ([66], 3), ([59, 62, 66], 7)], .9))


if __name__ == '__main__':
    main()
