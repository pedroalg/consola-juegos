import subprocess, sys, json, os
import numpy as np
SR=44100; SO='/mnt/project-files/capa-y-acero/sonidos-originales'
def lee(n):
    r=subprocess.run(['ffmpeg','-v','error','-i',f'{SO}/v268-{n}.mp3','-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True); return np.frombuffer(r.stdout,'f4').astype(float)
def tramos(x,k,w=441):
    e=np.sqrt((x[:len(x)//w*w].reshape(-1,w)**2).mean(1)); th=max(e.max()*.02,.0012); on=e>th
    idx=np.flatnonzero(on); g=[(idx[i+1]-idx[i],idx[i],idx[i+1]) for i in range(len(idx)-1) if idx[i+1]-idx[i]>12]
    g.sort(reverse=True); sel=sorted(g[:k-1],key=lambda q:q[1])
    a=[idx[0]]+[q[2] for q in sel]; b=[q[1] for q in sel]+[idx[-1]]
    return [(max(0,(p-6)*w),min(len(x),(q+14)*w)) for p,q in zip(a,b)], [round(q[0]/100,2) for q in g[:k+4]]
if __name__=='__main__':
    P={'montiel1':20,'montiel2':18,'urraca':18,'serrana':3,'bernabe':8,'vela':6,'nuno':8,'lesage':5,'fadrique':7,'bracamonte':4,'vogel':2,'soldado':3,'guarda':2,'correo':1,'vendedora':1,'vw1':5,'vw2':5,'vw3':5}
    for n,k in P.items():
        x=lee(n); t,g=tramos(x,k); print(n,k,round(len(x)/SR,1),'corte',g[:k-1][-1:] ,'sig',g[k-1:k+2],[round((b-a)/SR,1) for a,b in t])
