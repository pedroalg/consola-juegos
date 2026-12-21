"""Comprueba la música sin oírla: compone cada pieza con el LÖVE simulado, la guarda en WAV y
mide pico, volumen medio por compás y las notas más fuertes (para ver que suena en su tonalidad)."""
import sys, wave, struct, math
import numpy as np
try:
    import lupa.luajit21 as lupa
except ImportError:
    import lupa.luajit20 as lupa
here, game, out = sys.argv[1], sys.argv[2], sys.argv[3]
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
g = lua.globals(); g.HERE = here; g.DIR = game
lua.execute("package.path = DIR..'/?.lua;'..package.path; dofile(HERE..'/mock.lua'); M = require 'musica'")
NAMES = ['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def dump(kind, name):
    lua.execute("SOUNDS = {}; " + ("M.render('%s')" % name if kind == 'song' else "M.renderAmbient('%s')" % name))
    d = lua.eval("SOUNDS[1]")
    n = int(d['n']); x = np.array([d[i+1] or 0 for i in range(n)], dtype=np.float64)
    with wave.open('%s/%s.wav' % (out, name), 'w') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(22050)
        w.writeframes(struct.pack('<%dh' % n, *(np.clip(x, -1, 1)*32767).astype(int)))
    seg = np.array_split(x, 8)
    rms = [float(np.sqrt((s*s).mean())) for s in seg]
    sp = np.abs(np.fft.rfft(x*np.hanning(n))); fr = np.fft.rfftfreq(n, 1/22050)
    pc = np.zeros(12)
    for f, a in zip(fr, sp):
        if 70 < f < 2000:
            m = 69 + 12*math.log2(f/440); pc[int(round(m)) % 12] += a*a*(1 - min(1, abs(m-round(m))*2))
    top = [NAMES[i] for i in np.argsort(pc)[::-1][:7]]
    print('%-11s %5.1fs pico=%.2f rms por tramo=%s' % (name, n/22050, np.abs(x).max(), ' '.join('%.2f' % r for r in rms)))
    if kind == 'song': print('            notas dominantes:', ' '.join(top))
for s in ['tejados', 'arenal', 'alcazar', 'monasterio']: dump('song', s)
for a in ['waves', 'wind']: dump('amb', a)
