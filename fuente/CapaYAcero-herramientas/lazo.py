import sys, subprocess, numpy as np
src, dst, fade, lufs = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
raw = subprocess.run(['ffmpeg','-v','error','-i',src,'-f','f32le','-ac','2','-ar','44100','-'],capture_output=True,check=True).stdout
x = np.frombuffer(raw,'f4').reshape(-1,2).copy(); n = int(fade*44100)
k = np.linspace(0,1,n)[:,None]**0.5
y = x[n:].copy(); y[-n:] = x[-n:]*(1-k**2)**0.5 + x[:n]*k   # la cola se funde con el principio: el corte del lazo no se oye
p = subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ac','2','-ar','44100','-i','-','-af',f'loudnorm=I={lufs}:TP=-2','-ar','44100','-c:a','libvorbis','-q:a','4',dst],input=y.astype('f4').tobytes(),check=True)
