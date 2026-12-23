#!/usr/bin/env python3
"""Prepara las grabaciones reales de grada y balón (Mixkit y Pixabay, licencia de uso libre dentro de un juego)
y las deja en ../Golazo/snd con los nombres que usa el juego. Los originales no se guardan en el repositorio.
Uso: python3 sonidos_reales.py carpeta_con_los_originales_en_wav_mono_44100"""
import os, sys, wave, subprocess
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Golazo', 'snd')
SRC = sys.argv[1]

def load(name):
    w = wave.open(os.path.join(SRC, name))
    assert w.getframerate() == SR and w.getnchannels() == 1
    return np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float)/32768

def save(name, x, q=4):
    wav = os.path.join(OUT, name + '.wav')
    with wave.open(wav, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1)*32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', str(q), os.path.join(OUT, name + '.ogg')], check=True)
    os.remove(wav)
    print('%-10s %5.1f s  pico %.2f  rms %.3f' % (name, len(x)/SR, np.abs(x).max(), np.sqrt(np.mean(x*x))))

def cut(x, a, b): return x[int(a*SR):int(b*SR)].copy()
def fade(x, fin=.01, fout=.05):
    n1, n2 = int(fin*SR), int(fout*SR)
    x[:n1] *= np.linspace(0, 1, n1); x[-n2:] *= np.linspace(1, 0, n2)
    return x
def norm(x, peak): return x*(peak/np.abs(x).max())
def rmsnorm(x, rms, limit=.95):
    x = x*(rms/np.sqrt(np.mean(x*x)))
    return np.tanh(x/limit)*limit            # limitador suave
def loop(x, xf):
    """Bucle sin corte: funde la cola con el principio (potencia constante)."""
    n = int(xf*SR)
    t = np.linspace(0, np.pi/2, n)
    body = x[:-n].copy()
    body[:n] = body[:n]*np.sin(t) + x[-n:]*np.cos(t)
    return body
def onset(x, thr=.05):
    i = int(np.argmax(np.abs(x) > thr*np.abs(x).max()))
    return x[max(0, i - int(.004*SR)):]

amb = load('ambient-sports-crowd-sound-2097.wav')
save('grada', rmsnorm(loop(cut(amb, 6, 56), 3), .16), 3)
live = load('live-football-match-stadium-crowd-cheering-563439.wav')
save('cantico', rmsnorm(loop(cut(live, 1.2, 16.6), 1.5), .14), 3)
joy = load('stadium-joy-shouting-crowd-3022.wav')
save('gol', rmsnorm(fade(cut(joy, 2.2, 12.5), .25, 3.0), .2), 4)
save('uy', rmsnorm(fade(cut(load('crowd-at-the-stadium-2111.wav'), 0, 4.2), .03, 1.2), .15), 3)
save('aplauso', rmsnorm(fade(cut(load('crowd-yelling-at-stadium-2110.wav'), .25, 5.2), .1, 1.5), .13), 3)
hit = onset(load('hitting-soccer-ball-2112.wav'))
save('chut', norm(fade(hit[:int(.45*SR)], .001, .15), .95))
qk = onset(load('soccer-ball-quick-kick-2108.wav'))
save('pase', norm(fade(qk[:int(.32*SR)], .001, .12), .85))
save('toque', norm(fade(qk[:int(.2*SR)], .001, .1), .6))
