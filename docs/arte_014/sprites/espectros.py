import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from humanos import *
from rigs import *
import cv2
GELO=[(0,(18,32,82)),(.42,(82,150,232)),(.78,(172,226,255)),(1,(246,253,255))]
VIOL=[(0,(26,16,66)),(.42,(98,70,206)),(.78,(186,160,255)),(1,(246,240,255))]
MUSGO=[(0,(14,40,66)),(.42,(44,128,172)),(.78,(138,226,226)),(1,(238,255,250))]
ACO=[(0,(20,30,62)),(.42,(74,112,180)),(.78,(164,206,246)),(1,(242,250,255))]
def ruido2(h,w,ex,ey,seed):
    rg=np.random.default_rng(seed); n=np.zeros((h,w),np.float32); a=1.0; s=0
    for o in range(3):
        g=rg.random((max(2,int(h/ey*2**o)+2),max(2,int(w/ex*2**o)+2))).astype(np.float32); n+=a*cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC); s+=a; a*=0.5
    return np.clip(n/s,0,1)
def rampa(L,r):
    x=[a for a,_ in r]; c=np.array([b for _,b in r],float); return np.stack([np.interp(L,x,c[:,i]) for i in range(3)],-1)
class Tinta:
    def __init__(s,d,ramp,forca=1.0,fade=(-150,-12),fadex=None,alfa=0.86,seed=1,clar=1.0,some=(),nuvem=(26,46)):
        s.d=d; s.r=ramp; s.f=forca; s.fade=fade; s.fadex=fadex; s.alfa=alfa; s.some=some
        ps=d['partes']; xs=np.array([[p['off'][0],p['off'][1],p['off'][0]+p['tam'][0],p['off'][1]+p['tam'][1]] for p in ps]); s.x0,s.y0=np.floor(xs[:,:2].min(0))-4; s.x1,s.y1=np.ceil(xs[:,2:].max(0))+4
        W,H=int(s.x1-s.x0),int(s.y1-s.y0); U=np.zeros((H,W),np.float32); Ls=[]
        for p in ps:
            a=np.asarray(p['im']).astype(np.float32); al=cv2.resize(a[...,3]/255,(int(round(p['tam'][0])),int(round(p['tam'][1]))),interpolation=cv2.INTER_LINEAR); i,j=int(round(p['off'][1]-s.y0)),int(round(p['off'][0]-s.x0)); h,w=al.shape; U[i:i+h,j:j+w]=np.maximum(U[i:i+h,j:j+w],al[:U.shape[0]-i,:U.shape[1]-j])
            m=a[...,3]>240; Ls.append(a[m][:,:3]@[.3,.55,.15])
        L=np.concatenate(Ls); s.lo,s.hi=np.percentile(L,3),np.percentile(L,97); s.cl=clar
        D=cv2.distanceTransform((U>0.5).astype(np.uint8),cv2.DIST_L2,5); s.borda=np.exp(-D/5.5); s.n=ruido2(H,W,nuvem[0],nuvem[1],seed)
    def onde(s,off,tam,h,w):
        X=off[0]+(np.arange(w)+.5)*tam[0]/w; Y=off[1]+(np.arange(h)+.5)*tam[1]/h; mx,my=np.meshgrid(X-s.x0,Y-s.y0); f=lambda M:cv2.remap(M.astype(np.float32),mx.astype(np.float32)-.5,my.astype(np.float32)-.5,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); return np.meshgrid(X,Y),f
    def pinta(s,im,off,tam,nome='',olhos=True):
        a=np.asarray(im).astype(np.float64); h,w=a.shape[:2]; (X,Y),f=s.onde(off,tam,h,w); al=a[...,3]/255
        L=np.clip((a[...,:3]@[.3,.55,.15]-s.lo)/(s.hi-s.lo+1e-6),0,1); L=0.06+0.80*L**1.15*s.cl
        # contorno próprio da peça (fraco) + silhueta do corpo todo (forte)
        d=cv2.distanceTransform(np.pad((al>0.5).astype(np.uint8),1),cv2.DIST_L2,5)[1:-1,1:-1]*tam[0]/w; prop=np.exp(-d/3.6)*0.26; b=np.clip(f(s.borda)*0.95*s.f+prop,0,1)
        n=f(s.n); L=np.clip(L+0.10*(n-0.5),0,1); c=rampa(L,s.r); luz=np.array(s.r[-1][1],float); c=c*(1-b[...,None]*0.80)+luz*b[...,None]*0.80
        A=s.alfa+(1-s.alfa)*np.clip(b*1.2+L*0.35,0,1)
        if nome=='cabeca': A=np.ones_like(A)      # o rosto é trocado por cima: precisa ser opaco
        k=(Y-s.fade[0])/(s.fade[1]-s.fade[0]); A=A*(1-sst(n*0.62,n*0.62+0.40,k)); fr=np.exp(-((k-n*0.62-0.16)/0.13)**2)*(k>-0.2); c=c*(1-0.55*fr[...,None])+luz*0.55*fr[...,None]
        if s.fadex is not None:
            for (x,y,r0,r1) in s.fadex:   # (centro, raio onde começa a sumir, raio onde sumiu)
                q=(np.hypot(X-x,Y-y)-r0)/(r1-r0); A=A*(1-sst(n*0.6,n*0.6+0.42,q)); fr=np.exp(-((q-n*0.6-0.16)/0.14)**2)*(q>-0.2); c=c*(1-0.5*fr[...,None])+luz*0.5*fr[...,None]
        return img(np.dstack([np.clip(c,0,255),al*A*255]))
def olho_f(T,c,rx,ry,g,cor=(120,205,255),nu=(255,255,255),k=1.0):
    T.cab[:]=False; T.prot[:]=False; e=elipse(T,c,rx,ry,g)
    T.compoe(cor,np.clip(suave(elipse(T,c,rx*1.35,ry*1.5,g),ry*0.42)*0.95,0,1)*k); T.compoe(cor,e); T.compoe(nu,suave(elipse(T,c,rx*0.84,ry*0.74,g),ry*0.10)); 
def rostos_f(T0,N,F,B,u,esc=1.0,cor=(120,205,255),boca_=True,g=24,rn=(8.6,4.4),rf=(4.6,4.2),gf=None,orbita=None):
    """N/F: centros dos olhos; devolve dict de imagens"""
    out={}
    for face in ['','brava','dor','pisca']:
        T=Tela(img(T0))
        if orbita:
            for q,rx,ry in ((N,rn[0]*1.25,rn[1]*2.2),(F,rf[0]*1.1,rf[1]*2.2)): T.compoe(orbita,np.clip(suave(elipse(T,q,rx*u,ry*u),1.8*u),0,1)*0.80)
        if face in('','brava'):
            k=1.0 if face=='' else 1.22
            olho_f(T,N,rn[0]*u*k,rn[1]*u*k,-g-(5 if face else 0),cor); 
            if F: olho_f(T,F,rf[0]*u*k,rf[1]*u*k,gf if gf is not None else g*1.7,cor)
        elif face=='pisca':
            olho_f(T,N,rn[0]*u,rn[1]*u*0.22,-g,cor); 
            if F: olho_f(T,F,rf[0]*u,rf[1]*u*0.25,gf if gf is not None else g,cor)
        else:
            for c,s,r in ((N,1,rn),(F,-1,(rf[0]*0.9,rf[1]))) if F else ((N,1,rn),):
                q=[(c[0]+s*r[0]*0.75*u,c[1]-r[1]*0.95*u),(c[0]-s*r[0]*0.55*u,c[1]),(c[0]+s*r[0]*0.75*u,c[1]+r[1]*0.95*u)]; m=traco(T,q,[2.0*u,2.8*u,2.0*u]); T.compoe(cor,np.clip(suave(m,1.6*u),0,1)*0.9); T.compoe((255,255,255),m)
        if B and boca_ and face in('brava','dor'):
            x,y=B; z=[(-7,-1.5),(-3.5,1.2),(-1.5,-1.0),(1.5,1.6),(4,-0.6),(7.5,0.8),(6.8,3.4),(3.6,2.6),(1.4,4.8),(-1.6,2.4),(-4,4.2),(-7.5,1.4)] if face=='brava' else [(3.2*math.cos(a),4.2*math.sin(a)) for a in np.linspace(0,6.28,24)]
            m=poli(T,[(x+p*u,y+q*u) for p,q in z]); T.compoe(cor,np.clip(suave(m,1.5*u),0,1)*0.8); T.compoe((250,254,255),m)
        out[face]=T.imagem()
    return out
def faz(nome,fonte,ramp,orig_=False,nomej=None,prep=None,limpa=None,olhos=None,remove=(),util_extra=None,altura=None,**kw):
    src=(O if orig_ else PERS)+fonte; import b3
    d=json.load(open(src+'/rig.json')); A=Image.open(src+'/atlas.png').convert('RGBA'); cr=lambda r:A.crop((r[0],r[1],r[0]+r[2],r[1]+r[3]))
    for p in d['partes']: p['im']=cr(p['reg'])
    for r in d['rostos'].values(): r['im']=cr(r['reg'])
    d['util_im']={k:cr(r) for k,r in d['util'].items() if k not in('moeda','pluma')}; d['pasta']=nome; d['nome']=nome
    d['partes']=[p for p in d['partes'] if p['n'] not in remove]
    if prep: prep(d)
    if limpa: limpa(d)
    T=Tinta(d,ramp,**kw); cab=P_(d,'cabeca'); geo_=geo(d) if 'olho' in d['pontos'] else None
    for p in d['partes']: p['im']=T.pinta(p['im'],p['off'],p['tam'],p['n'])
    fs=olhos(d,cab,geo_); novo=fs.pop(''); cab['im']=novo; d['rostos']={k:recorta(d,novo,f) for k,f in fs.items()}
    if altura: d['altura']=altura
    grava_rig(d)
# ---- cabeças
def limpa_gente(d):
    p=P_(d,'cabeca'); o,b,u,g=geo(d); T=Tela(p['im'])
    for q in(g['N'],g['F']): T.apaga(T.reduz(elipse(T,q[:2],q[2]*1.22,q[3]*1.14))>0.02,1)
    p['im']=T.imagem()
def olhos_gente(boca_=True,cor=(120,205,255),dy=0.0,orbita=(18,26,76)):
    def f(d,cab,G):
        o,b,u,g=G; return rostos_f(arr(cab['im']),(o[0]+18.6*u,o[1]+(2.2+dy)*u),(o[0]-10.8*u,o[1]+(0.6+dy)*u),(b[0]+1.6*u,b[1]+0.5*u),u,cor=cor,boca_=boca_,rn=(9.6,4.9),rf=(5.0,4.4),gf=38,orbita=orbita)
    return f
def limpa_sombra(d):
    p=P_(d,'cabeca'); o,b,u,g=geo(d); T=Tela(p['im']); a=T.a; claro=(a[...,:3].min(-1)>70); Y,X=np.mgrid[0:T.h,0:T.w]; m=claro&(X>12)&(X<74)&(Y>84)&(Y<120); m=cv2.dilate(m.astype(np.uint8),np.ones((5,5),np.uint8))>0; T.apaga(m,1); p['im']=T.imagem()
def olhos_sombra(cor):
    def f(d,cab,G):
        o,b,u,g=G; return rostos_f(arr(cab['im']),(o[0]+20.6*u,o[1]+1.6*u),(o[0]-8.4*u,o[1]-3.6*u),(b[0]+3*u,b[1]+0.5*u),u,cor=cor,g=24,rn=(12.8,5.4),rf=(9.0,4.2),gf=56)
    return f
def limpa_bicho(rx,ry):
    def f(d):
        p=P_(d,'cabeca'); e=(p['im'].width/p['tam'][0],p['im'].height/p['tam'][1]); q=d['pontos']['olho_c'] if 'olho_c' in d['pontos'] else d['pontos']['olho']; T=Tela(p['im']); T.apaga(T.reduz(elipse(T,((q[0]-p['off'][0])*e[0],(q[1]-p['off'][1])*e[1]),rx,ry))>0.02,1); p['im']=T.imagem()
    return f
def olhos_bicho(rx,ry,F=None,cor=(120,205,255),B=None,g=22,c=None):
    def f(d,cab,G):
        p=cab; e=(p['im'].width/p['tam'][0],p['im'].height/p['tam'][1]); q=lambda v:((v[0]-p['off'][0])*e[0],(v[1]-p['off'][1])*e[1]); return rostos_f(arr(p['im']),q(c or d['pontos']['olho']),q(F) if F else None,q(B) if B else None,1.0,cor=cor,g=g,rn=(rx,ry),rf=(rx*0.42,ry*1.0),boca_=bool(B),gf=50)
    return f
def rosto_vazio(d):
    """Vigia sem rosto: debaixo do elmo só há escuro"""
    p=P_(d,'cabeca'); o,b,u,g=geo(d); a=arr(p['im']); Y,X=np.mgrid[0:a.shape[0],0:a.shape[1]]; c=np.array([(0,108),(25,114),(50,117.5),(80,119.5),(120,120.5),(170,118)],float); yl=np.interp(X[0],c[:,0],c[:,1])
    m=(Y>yl[None,:]+1); m&=~((X<o[0]+0.4*u)&(Y<o[1]+13*u)); m&=~((X>o[0]+37.5*u)&(X<o[0]+56*u)&(Y<b[1]+3*u)&(Y>o[1]-6*u)); k=np.clip((X-o[0]+10*u)/(70*u),0,1)[...,None]; a[...,:3]=np.where(m[...,None],np.array([4,6,14.])*(1-k)+np.array([46,52,74.])*k,a[...,:3]); p['im']=img(a)
if __name__=='__main__':
    q=sys.argv[1:]; tem=lambda n: not q or n in q
    if tem('espectro'): faz('espectro','sombra',GELO,orig_=True,limpa=limpa_sombra,olhos=olhos_sombra((120,205,255)),altura=585,forca=1.0,fade=(-150,-14),seed=3)
    if tem('eco_sombra'): faz('eco_sombra','sombra',VIOL,orig_=True,limpa=limpa_sombra,olhos=olhos_sombra((196,150,255)),altura=585,forca=1.0,fade=(-190,-30),seed=8)
    if tem('vigia_espectro'): faz('vigia_espectro','teodor',GELO,orig_=True,prep=lambda d:(limpa_gente(d),rosto_vazio(d)),olhos=olhos_gente(boca_=False,orbita=None),fade=(-165,-18),seed=5,clar=0.92)
    if tem('eco_teodor'): faz('eco_teodor','teodor',ACO,limpa=limpa_gente,olhos=olhos_gente(boca_=False),fade=(-175,-20),seed=6)
    if tem('eco_cardo'): faz('eco_cardo','cardo',VIOL,orig_=True,limpa=limpa_gente,olhos=olhos_gente(cor=(170,170,255),orbita=(30,16,84)),fade=(-180,-24),seed=7)
    if tem('eco_grumo'): faz('eco_grumo','goblin_rei',MUSGO,orig_=True,limpa=limpa_gente,olhos=olhos_gente(cor=(110,240,230),orbita=(10,44,76)),fade=(-180,-20),seed=9)
    if tem('corvo_espectro'):
        def semmoeda(d):
            for p in d['partes']:
                if p['n']=='pes':      # só os pés, sem a moeda
                    a=arr(p['im']); a[int(a.shape[0]*0.40):,:,3]=0; p['im']=img(a)
        faz('corvo_espectro','corvo',GELO,orig_=True,prep=semmoeda,limpa=limpa_bicho(15,13),olhos=olhos_bicho(10.5,4.8),fade=(-196,-108),fadex=[(0,-230,150,262)],seed=4,clar=1.1)
    if tem('urso_espectro'): faz('urso_espectro','urso_branco',GELO,orig_=True,limpa=limpa_bicho(20,17),olhos=olhos_bicho(14,6.4),fade=(-150,-14),seed=2,clar=0.9)
