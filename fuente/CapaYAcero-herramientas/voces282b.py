# Voces de la Urraca de los capítulos 11 y 15 (2.82), cortadas por silencios. Después de voces282.py, desde esta carpeta:
#   python3 voces282b.py        (enseña los cortes)
#   python3 voces282b.py ok     (corta y las apunta en voces.lua)
import sys; sys.path.insert(0,'.'); OK='ok' in sys.argv; sys.argv=['x']
import voces; import json,subprocess,numpy as np
voces.lee=lambda n: np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i','/mnt/project-files/capa-y-acero/sonidos-originales/v282-%s.mp3'%n,'-ac','1','-ar','44100','-f','f32le','-'],capture_output=True).stdout,'f4').astype(float)
src=open('sonidos268_voces.py').read().split("if __name__")[0]
exec(src); lee=voces.lee
d=json.load(open('/mnt/project-files/capa-y-acero/sonidos-originales/v282-estado.json')); m=[x for x in d['media'] if x['prompt'].startswith('¿Su')][0]
L=[t for t in m['prompt'].split('\n') if t!='[long pause]']
x=lee('urraca'); seg,rat=dp(x,L)
for t,(a,b),r in zip(L,seg,rat): print(round(a/SR,2),round(b/SR,2),r,t)
e=np.sqrt((x[:len(x)//441*441].reshape(-1,441)**2).mean(1)); on=np.flatnonzero(e>max(e.max()*.02,.0012))
g=sorted([((b-a)/100,a/100,b/100) for a,b in zip(on,on[1:]) if b-a>25],reverse=True); print([round(q[0],2) for q in g[:30]])
cut=sorted(q[1] for q in g[:18]); print(cut)
if OK:
    for i,(a,b) in enumerate(seg): sal(f'zu_d{i+1}',x[a:b])
    p=J+'/voces.lua'; t=open(p).read(); import re
    t=re.sub(r"(?m)^  zu = .*\n",'',t); t=t.replace("  ze = {d","  zu = {d = {%s}},\n  ze = {d"%', '.join("'%s'"%q for q in L),1); open(p,'w').write(t)
