import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from rigs import *
rng=np.random.default_rng(4)
def cauda(nome,pts,rs,cor,cor_ponta,t_ponta=0.72,tufos=9,tt=1.0,aneis=None,lado=(1,1),alvo=None,corte=(0.34,0.67),pelo=0.32,dorso=None,ponta_mole=0.10):
    """pts/rs em px do quadro mestre (y para cima negativo)"""
    cena(0,0,48,contra=90); M=mat('pelo',0.75,0.0)
    P=[V(x/100,0,-y/100) for x,y in pts]; C_,R_=curva(P,[r/100 for r in rs],8); C_=np.array(C_); R_=np.array(R_)
    L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C_,axis=0),axis=1))]; L/=L[-1]
    ip=lambda t:(np.array([np.interp(t,L,C_[:,i]) for i in range(3)]),float(np.interp(t,L,R_)))
    def tg(t): a,_=ip(max(0,t-.03)); b,_=ip(min(1,t+.03)); d=b-a; return d/np.linalg.norm(d)
    def pinta(v):
        d=((v[:,None,:]-C_[None])**2).sum(-1); j=d.argmin(1); t=L[j]
        n=V(0,1,0); c=np.tile(np.array(cor),(len(v),1))
        if dorso is not None:
            T=np.gradient(C_,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; N=np.cross(T,n); N*=np.sign(N[:,2:3]+1e-6)
            s=((v-C_[j])*N[j]).sum(1)/np.maximum(R_[j],.03); c=mistura(c,np.array(dorso),sst(-0.1,0.75,s)*0.8)
        if aneis:
            for (a,b) in aneis: c=mistura(c,np.array(cor_ponta),sst(a-.02,a+.01,t)*(1-sst(b-.01,b+.02,t))*0.9)
        ond=0.025*np.sin(v[:,0]*31+v[:,2]*17); return mistura(c,np.array(cor_ponta),sst(t_ponta-.05,t_ponta+.05,t+ond))
    segs=[(0,corte[0]),(corte[0],corte[1]),(corte[1],1.0)]; out=[]; fs=[]
    for i,(a,b) in enumerate(segs):
        f=F(0.06); ts=np.linspace(a,b,10); f.tb([ip(t)[0] for t in ts],[ip(t)[1] for t in ts],n=1); fs.append(f)
    # tufos: mechas que nascem no tubo e apontam para a ponta, alternando os lados
    for q in range(tufos):
        t=0.10+0.80*q/max(1,tufos-1); s=1 if q%2 else -1
        for (dn,dy,fr) in [(s,-0.25,1.0),(0.15*s,-1.0,0.8)]:
            if dn*s>0.5 and rng.random()>lado[0 if s>0 else 1]: continue
            p,r=ip(t); T=tg(t); N=np.cross(T,V(0,1,0)); N*=np.sign(N[2]) or 1
            D=N*dn+V(0,dy,0); D/=np.linalg.norm(D); c=pelo*tt*fr*(0.75+0.5*rng.random())*max(0.45,min(1,r/0.2))
            i=0 if t<corte[0] else 1 if t<corte[1] else 2
            fs[i].tb([p+D*r*0.35,p+D*r*0.98+T*c*0.45,p+D*r*(1.12+0.12*rng.random())+T*c],[r*0.55,r*0.30,0.008],k=0.05,n=4)
    # ponta: três mechas que se fecham em bico
    p,r=ip(0.93); T=tg(0.96); N=np.cross(T,V(0,1,0))
    for dn,c in [(0,0.30),(0.55,0.22),(-0.55,0.2)]:
        fs[2].tb([p,p+T*ponta_mole+N*dn*r*0.8,p+T*(ponta_mole+c*tt)+N*dn*r*(0.9 if dn else 0)+N*0.02],[r*0.85,r*0.5,0.006],k=0.05,n=4)
    d=abre_rig(nome); obs=[f.malha('c%d'%i,M,pinta,0.018,3) for i,f in enumerate(fs)]
    g=np.ones(3); ims=[render([o],d['esc'],folga=4) for o in obs]
    if alvo is not None: g=np.array(alvo)/media(ims[0][0])
    for i in range(3):
        piv=ip([0,corte[0],corte[1]][i])[0]
        poe(d,'cauda%d'%(i+1),ganho(ims[i][0],g),ims[i][1],ims[i][2],[piv[0]*100,-piv[2]*100])
    grava_rig(d)
def tom(n,parte='corpo',cx=(0.6,0.15,0.9,0.5)): return media(P_(abre_rig(n),parte)['im'],cx)
quais=sys.argv[1:]
q=lambda n: not quais or n in quais
if q('mastim'):
    t=tom('mastim'); print(t)
    cauda('mastim',[(128,-186),(172,-206),(212,-246),(224,-296),(204,-338)],[21,19.5,17,12.5,5],hx('8a6546'),hx('4a3527'),0.70,11,1.0,alvo=t*0.98,dorso=hx('5f4634'))
if q('marmota'):
    t=tom('marmota'); print(t)
    cauda('marmota',[(128,-126),(166,-124),(202,-108),(228,-82)],[21,26,24,9],hx('a9764c'),hx('4b3020'),0.62,11,1.0,alvo=t*0.84)
if q('texugo'):
    t=tom('texugo','corpo',(0.55,0.05,0.75,0.3)); print(t)
    cauda('texugo',[(120,-128),(156,-126),(190,-108),(216,-84)],[17,22,20,7],hx('b9b9bd'),hx('f2f0ec'),0.66,11,1.0,alvo=t*0.84,dorso=hx('77777e'))
if q('lince'):
    t=tom('lince'); print(t)
    cauda('lince',[(128,-190),(160,-200),(190,-222),(204,-252)],[18,19,17,8],hx('c79a62'),hx('2b2220'),0.60,8,0.8,alvo=t*0.93)
if q('leopardo'):
    t=tom('leopardo'); print(t)
    cauda('leopardo',[(126,-186),(186,-182),(246,-160),(296,-168),(318,-210),(300,-246)],[21,24,25,23,17,6],hx('e9e6e2'),hx('5c5c66'),0.86,11,0.75,aneis=[(0.24,0.30),(0.42,0.49),(0.60,0.67),(0.75,0.81)],alvo=t*0.99,pelo=0.24)
if q('dente_frio'):
    t=tom('dente_frio'); print(t)
    cauda('dente_frio',[(150,-216),(206,-216),(258,-192),(300,-150),(316,-104)],[24,28,27,20,7],hx('eef2fa'),hx('8fc8ee'),0.68,12,1.05,alvo=t*0.99)
if q('lobo'):
    t=tom('lobo'); print(t)
    cauda('lobo',[(124,-180),(180,-190),(232,-166),(262,-116),(268,-60)],[24,31,31,23,8],hx('8290ab'),hx('4e5a75'),0.74,13,1.05,alvo=t*0.88,dorso=hx('66738f'))
if q('lobo_alfa'):
    t=tom('lobo_alfa'); print(t)
    cauda('lobo_alfa',[(146,-212),(212,-224),(272,-196),(308,-136),(314,-70)],[28,37,37,27,9],hx('eceff6'),hx('97a5c4'),0.72,13,1.15,alvo=t*0.97,dorso=hx('c3cbdc'))
if q('lobinho'):
    t=tom('lobinho'); print(t)
    cauda('lobinho',[(104,-152),(152,-162),(198,-142),(224,-98),(229,-50)],[21,28,28,21,7],hx('9cb2dc'),hx('6078a8'),0.74,13,1.0,alvo=t*0.9,dorso=hx('7f95c2'))
