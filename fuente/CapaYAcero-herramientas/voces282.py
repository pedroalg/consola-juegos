# 2.82: corta las voces de La marea y El acueducto por las marcas de tiempo de ElevenLabs y las apunta en voces.lua.
# Uso: python3 voces282.py <estado.json de creative_get_flow_run_status>   (los mp3, en sonidos-originales/v282-*.mp3)
import sys, json, re, os
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); arg = sys.argv[1]; sys.argv = ['x', '/mnt/project-files/capa-y-acero/sonidos-originales']
src = open(AQUI+'/sonidos.py', encoding='utf8').read(); exec(compile(src[:src.index('\nE = []')].replace('__file__', repr(AQUI+'/sonidos.py')), 'sonidos', 'exec'))
B = {'Quien manda': ('zm', 'montiel'), '¿Su propio': ('zu', 'urraca'), 'Llegó ayer': ('ze', 'esperanza'), '[shouting] ¡Ese': ('zx', 'maton'), 'Alto, cap': ('zb', 'bracamonte'), '[shouting] ¡Dad': ('zc', 'capitan')}
d = json.load(open(arg)); lua = []
for m in d['media']:
    if not m.get('words'): continue
    bank, orig = next(v for k, v in B.items() if m['prompt'].startswith(k)); x = lee('v282-'+orig)[:, 0]
    L = [re.sub(r'^\[[^\]]*\] ', '', t) for t in m['prompt'].split('\n') if t != '[long pause]']
    W = []; tag = False; cur = []
    for w in m['words']:                                   # las acotaciones [..] separan; no se cortan
        t = w['text']
        if t.startswith('['): tag = True
        if not tag: cur.append(w)
        elif cur: W.append(cur); cur = []
        if t.endswith(']'): tag = False
    if cur: W.append(cur)
    assert [' '.join(w['text'] for w in g) for g in W] == L, (L, [' '.join(w['text'] for w in g) for g in W])
    w0 = 441; e = np.sqrt((x[:len(x)//w0*w0].reshape(-1, w0)**2).mean(1)); th = max(e.max()*.02, .0012)
    for i, g in enumerate(W):
        a, b = g[0]['start'], g[-1]['end']
        lo = W[i-1][-1]['end'] if i else 0; hi = W[i+1][0]['start'] if i+1 < len(W) else len(x)/SR
        ia, ib = int(a*100), min(int(b*100), len(e)-1)     # ajusta al silencio más cercano, sin pisar a las vecinas
        while ia > int(lo*100)+4 and e[ia-1] > th: ia -= 1
        while ib < min(len(e)-1, int(hi*100)-4) and e[ib] > th: ib += 1
        y = x[max(0, ia-4)*w0:(ib+8)*w0].copy(); y[:220] *= np.linspace(0, 1, 220); y[-1800:] *= np.linspace(1, 0, 1800); y = y[:, None]
        guarda(f'{bank}_d{i+1}', limita(y/fuerza(y)*.21), 4)
        print(bank, i+1, round(len(y)/SR, 2), L[i])
    f = ['«%s»' % t if bank == 'zm' and i < 2 else t for i, t in enumerate(L)]
    lua.append("  %s = {d = {%s}},\n" % (bank, ', '.join("'%s'" % t for t in f)))
p = AQUI+'/../CapaYAcero/voces.lua'; t = open(p, encoding='utf8').read()
t = re.sub(r"(?m)^  (z[muexbc] = |-- La marea y El acueducto).*\n", '', t)
t = t.replace('V.T = {\n', 'V.T = {\n  -- La marea y El acueducto (2.82): Montiel, la Urraca, Esperanza, el matón y el guardia, Bracamonte, el capitán de la guardia\n'+''.join(lua), 1); open(p, 'w', encoding='utf8').write(t)
ambiente('amb_molino', 'v282-amb_molino', .08)
def lee2(n, ch=1, _l=lee): return _l('v282-mus_marea' if n == 'mus_marea' else n, ch)
lee = lee2; musica('marea', .3, 72, 92, .06)
