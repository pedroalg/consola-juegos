import sys,subprocess,re; from voces import *
J='/home/user/consola-juegos/fuente/CapaYAcero'
T={
'montiel1':('wm',['Vengo a por los papeles del marqués, fray Bernabé.','Una hora. No más.','Un fraile no lleva botas de soldado.','Este paso... Santa Brígida.','Viene. Aguantad.','¿Urraca? ¡Urraca!','Aguantad. Nuño traerá más.','Con nadie. Ya no queda nadie.','Eran cuarenta y tres. Les dije que venía ayuda.','Ha aguantado, sargento.','Pues a Segovia. Primero lo enterramos.','Aquí está la cuenta. Pero faltan los recibos firmados.','«Guardados en el Ingenio de Segovia.»','Me entregaste en Sevilla.','En Santa Brígida no vino nadie.','Esta vez sí.','Vela...','Hoy no.','Tampoco.','Seguid.']),
'montiel2':('wn',['No sale. Sujetó la puerta para que saliera yo.','Todos. Y llevan la misma firma: don Fadrique, marqués de Valdehierro.','Pues volvemos a Madrid.','Pues subiré con ellas.','Vengo a por los recibos.','¡Los tengo!','¡Ven conmigo!','Te mandé a por el socorro. ¿Por qué no volviste?','Eso quería oír.','Vos negasteis el socorro en Santa Brígida. Murieron cuarenta y tres hombres.','Lo sé. No voy a correr.','Falta contarlo. Que traigan a un escribano.','Nos vemos en su puerta.','Ya ha llegado la noticia.','Gracias, Vogel.','¿Y ahora?','Una sola ventana con luz. Ahí está.','Y por eso la vendisteis.']),
'urraca':('wu',['Mirad abajo. Antorchas. Son muchos.','¿Con esta nieve?','Soldados del marqués. Han mandado gente por delante.','Te he dejado dos sogas. Espera a que pare el viento.','Mira, unos frailes. Nos darán sopa.','¡La montaña se viene abajo! ¡Corre!','¡El campanario! Ya casi estamos.','¡Montiel! ¡Despierta! ¿Con quién peleas?','Pues que te vean llegar arriba. Venga.','El marqués guarda los recibos en Segovia. En la casa de la moneda.','¿Con qué?','Están rompiendo las ventanas.','¿Y Nuño?','¿Están los recibos?','Vive en Madrid. Con guardias.','La puerta está tomada. Pero las ruedas suben hasta el tejado.','¡Pero si has ganado!','Los corchetes tienen tu retrato. Métete entre la gente.']),
'serrana':('ws',['Hasta aquí llegan mis mulas. Arriba se va a pie.','Por eso no sube nadie. Llegaréis antes que ellos.','¡Arriba, los míos! ¡A por ellos!']),
'bernabe':('wb',['Llegas tarde, capitán. Tres años. Pasa, que estás helado.','Aquí están. Junto a las cartas de tus hombres.','Entonces habrá que cerrar la puerta.','Descansa, Tomás.','Entran por los tres portillos del claustro. Ciérralos.','Corta la soga y cae el rastrillo.','Bajan con hachas a quitar la tranca. ¡Que no lleguen!','¡Traen un ariete! ¡La tranca se parte!']),
'vela':('wv',['¿Ha aguantado la puerta, mi capitán?','Yo os vendí por mi hijo. Hoy ya no debo nada.','Capitán. Soy Vela.','Sí. Vengo a pagarlo. Van a tirar la puerta de la iglesia.','Yo la sostengo. Vos, a la campana: que os oiga la sierra.','¡Arriba, mi capitán!']),
'nuno':('wo',['Bajo yo a buscarlo, mi capitán.','Otra vez tú, mi capitán.','Entonces hay que pelear.','¡Por aquí! ¡Yo sujeto la viga!','Si la suelto, se cae todo.','Me dijeron que no lo habría. Y que arriba moriríais todos.','Tuve miedo, mi capitán. No volví a subir.','¡No! Coge los recibos. ¡Están en el arcón!']),
'lesage':('wl',['Mis hombres se han ido, señor. Yo he cobrado. Hasta el alba, peleo.','Me rindo yo, entonces. Nadie más subirá esta noche.','Os ofrezco rendiros. Saldréis vivos.','Segunda vez, señor. Es buen trato.','Tercera y última. No hay más.']),
'fadrique':('wf',['Ahí están las cuentas. Si las publicáis, nadie volverá a prestarle al rey.','Cada flota paga otro año de guerra, capitán. Y cada año mueren quince mil hombres.','No hundí una flota. Hundí una guerra.','Basta. Tomad mi espada.','Las cuentas están sobre la mesa. Todas.','Ya lo sé. La vendí yo en mayo.','Una sola vela. Así escribía yo las cuentas.']),
'bracamonte':('wr',['Marqués, venís conmigo. Y vos también, capitán.','El marqués me ha pagado por mataros. He devuelto el dinero.','Ahora os prenderé. Pero después de esto.','Yo guardo la escalera. Id por el tejado.']),
'vogel':('wg',['Capitán. Hoy he olvidado cerrar esta puerta.','No sé de qué me habla.']),
'soldado':('wt',['Capitán, ¿viene el socorro?','No queda pólvora, capitán.','Quedamos diecisiete. Nuño no vuelve.']),
'guarda':('wi',['¡Gente en la nave! ¡A él!','¡Prended los libros! ¡Orden del marqués!']),
'correo':('wc',['¡Señor! ¡Se ha perdido la flota!']),
'vendedora':('we',['¡Se ha perdido la flota! ¡Los holandeses la cogieron en Matanzas!']),
'vw1':(1,['¡Ahí está! ¡Es él!','¡En avant!','¡Toma esto!','¡A muerte!','¡Mon Dieu!']),
}
# epílogo (2.69)
X={
'xmontiel':('xm',['Con una hora me sobra.','De todos.','Nuño Salcedo. Volvió para sujetar la puerta.','Ya está. Cuarenta y tres.','A casa de Antón de Cuéllar. Tenía quince años. Su madre aún lo espera.','Después quedan cuarenta y dos casas.']),
'xurraca':('xu',['¿Te acuerdas de todos?','Déjame ayudarte. Tiramos los dos.','Mira abajo. Por cada campanada encienden una luz.','¿Y ahora adónde vamos?','Pues nos hace falta una mula.']),
'xbracamonte':('xr',['Tenéis una hora, capitán. Luego volvéis conmigo.','Se ha acabado la hora, capitán.','Aunque con tanta campana, yo no la he oído dar. Marchaos.']),
'xbernabe':('xb',['Yo guardé los papeles. Los nombres los guardasteis vos.']),
'xvogel':('xg',['Subid, capitán. Yo no he visto a nadie.']),
'xserrana':('xs',['He traído a mi gente. Quieren oír los nombres.']),
}
T['vw2']=(2,T['vw1'][1]); T['vw3']=(3,T['vw1'][1])
w=441
def dp(x,txt):
    e=np.sqrt((x[:len(x)//w*w].reshape(-1,w)**2).mean(1)); on=e>max(e.max()*.02,.0012); idx=np.flatnonzero(on)
    g=[(idx[i],idx[i+1]) for i in range(len(idx)-1) if idx[i+1]-idx[i]>25]
    st=[idx[0]]+[b for a,b in g]; en=[a for a,b in g]+[idx[-1]]; gap=[(b-a)/100 for a,b in g]
    n=len(st); k=len(txt); ch=np.array([len(re.sub(r'[^\w]','',t))+3+4*(len(re.findall(r'[.?!:,]+ ',t))) for t in txt],float)
    tot=(idx[-1]-idx[0])/100-sum(sorted(gap)[-(k-1):] if k>1 else [0]); r=tot/ch.sum()
    INF=1e9; C=np.full((k+1,n+1),INF); C[0,0]=0; P={}
    for i in range(1,k+1):
        for j in range(i,n+1):
            for s in range(i-1,j):
                if C[i-1,s]>=INF: continue
                d=(en[j-1]-st[s])/100; c=C[i-1,s]+(np.log(max(d,.1)/(ch[i-1]*r))**2)*2-(min(gap[j-1],1.2)*1.5 if j<n else 0)
                if c<C[i,j]: C[i,j]=c; P[i,j]=s
    out=[]; j=n
    for i in range(k,0,-1): s=P[i,j]; out.append((st[s],en[j-1])); j=s
    out=out[::-1]; return [(max(0,a-5)*w,min(len(x),(b+16)*w)) for a,b in out],[round((b-a)/100/(c*r),2) for (a,b),c in zip(out,ch)]
def fuerza(x):
    F=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); y=np.fft.irfft(F*(f**2/(f**2+200**2)),len(x)); n=int(.05*SR); c=np.cumsum(np.r_[0,y**2]); return np.sqrt((c[n:]-c[:-n]).max()/n)+1e-9
def lim(x,t=.95,r=.6): a=np.abs(x); return np.where(a<r,x,np.sign(x)*(r+(t-r)*np.tanh((np.maximum(a,r)-r)/(t-r))))
def sal(n,x,v=.21):
    x=x.copy(); x[:220]*=np.linspace(0,1,220); x[-2205:]*=np.linspace(1,0,2205); x=lim(x/fuerza(x)*v)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-map_metadata','-1','-c:a','libvorbis','-q:a','4',f'{J}/snd/{n}.ogg'],input=x.astype('f4').tobytes(),check=True)
if __name__=='__main__':
  if 'epilogo' in sys.argv: T=X
  lua=[];tom=[]
  for n,(b,txt) in T.items():
    x=lee(n); seg,rat=dp(x,txt); bad=[(txt[i][:18],q) for i,q in enumerate(rat) if q<.6 or q>1.6]; print(n,rat,bad)
    if isinstance(b,int):
        for nm,(a,c) in zip(['alert1','alert2','atk1','atk2','die1'],seg): sal(f'vw{b}_{nm}',x[a:c])
    else:
        for i,(a,c) in enumerate(seg): sal(f'{b}_d{i+1}',x[a:c])
        lua.append('  %s = {d = {%s}},'%(b,', '.join("'%s'"%t for t in txt))); tom.append(f'{b}_d={len(txt)}')
  open('/tmp/w/voces_nuevas.lua','w').write('\n'.join(lua)); print(', '.join(tom))
