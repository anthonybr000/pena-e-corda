"""Pintor de feições: apaga boca/sobrancelha com a cor da pele e põe outras com volume de argila.
Tudo em px da imagem dada; por dentro trabalha S vezes maior e só compõe o que mudou."""
import numpy as np, cv2, math
from PIL import Image
import scipy.sparse as sp, scipy.sparse.linalg as sl
S=8
def arr(im): return np.asarray(im.convert('RGBA')).astype(np.float64)
def img(a): return Image.fromarray(np.clip(a+0.5,0,255).astype(np.uint8),'RGBA')
def membrana(rgb,m,bloq=None):
    """preenche m (bool) com a superfície mais lisa que casa com a borda; vizinho bloqueado (chapéu, cabelo, fora) não puxa cor"""
    m=m.copy(); m[0]=m[-1]=False; m[:,0]=m[:,-1]=False
    if bloq is None: bloq=np.zeros(m.shape,bool)
    m&=~bloq; ys,xs=np.where(m); n=len(ys)
    if n==0: return rgb
    idx=-np.ones(m.shape,int); idx[ys,xs]=np.arange(n); out=rgb.copy()
    r=[];c=[];v=[];B=np.zeros((n,rgb.shape[2])); D=np.full(n,1e-6)
    for dy,dx in((0,1),(0,-1),(1,0),(-1,0)):
        k=idx[ys+dy,xs+dx]; d=k>=0; bl=bloq[ys+dy,xs+dx]; r+=list(np.where(d)[0]); c+=list(k[d]); v+=[-1.0]*int(d.sum()); f=~d&~bl; B[f]+=rgb[ys+dy,xs+dx][f]; D+=(d|f)
    if B.max()<=0: return rgb
    A=sp.csr_matrix((v+list(D),(r+list(range(n)),c+list(range(n)))),shape=(n,n)); lu=sl.splu(A.tocsc())
    out[ys,xs]=lu.solve(B); return out
class Tela:
    def __init__(s,im): s.a=arr(im); s.h,s.w=s.a.shape[:2]; s.prot=np.zeros((s.h,s.w),bool); s.cab=np.zeros((s.h,s.w),bool)
    def bloq(s): return s.prot|(s.a[...,3]<250)|s.cab
    def grade(s):
        y,x=np.mgrid[0:s.h*S,0:s.w*S]; return (x+0.5)/S,(y+0.5)/S
    def reduz(s,m): return cv2.resize(m.astype(np.float32),(s.w,s.h),interpolation=cv2.INTER_AREA)
    def apaga(s,m,folga=1.0):
        """m: máscara em px (bool)"""
        k=int(math.ceil(folga)); m=cv2.dilate(m.astype(np.uint8),np.ones((2*k+1,2*k+1),np.uint8))>0 if k>0 else m
        m&=(s.a[...,3]>250)&~s.prot; s.a[...,:3]=membrana(s.a[...,:3],m,s.bloq())
    def compoe(s,cor,al,respeita=True):
        """cor (H*S,W*S,3) ou (3,), al (H*S,W*S) 0..1"""
        al=al.astype(np.float32)
        if np.ndim(cor)==1: c=np.asarray(cor,float)[None,None]*np.ones((s.h,s.w,1)); a=s.reduz(al)
        else:
            a=s.reduz(al); c=cv2.resize((cor*al[...,None]).astype(np.float32),(s.w,s.h),interpolation=cv2.INTER_AREA)/np.maximum(a,1e-5)[...,None]
        if respeita: a=a*(~s.prot)*(s.a[...,3]/255)
        s.a[...,:3]=s.a[...,:3]*(1-a[...,None])+c*a[...,None]
    def imagem(s): return img(s.a)
def volume(m,cor,h,brilho=0.35,amb=0.66):
    """argila: altura pela distância à borda, luz de cima-esquerda. m bool grande, h em px grandes"""
    d=cv2.distanceTransform(m.astype(np.uint8),cv2.DIST_L2,5); z=h*np.sqrt(np.clip(1-(1-np.minimum(d/h,1))**2,0,1)); z=cv2.GaussianBlur(z,(0,0),h*0.12+0.6)
    gy,gx=np.gradient(z); n=np.stack([-gx,-gy,np.ones_like(gx)*0.9],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    L=np.array([-0.42,-0.66,0.62]); L/=np.linalg.norm(L); dif=np.clip(n@L,0,1); H=L+np.array([0,0,1]); H/=np.linalg.norm(H); esp=np.clip(n@H,0,1)**38
    c=np.asarray(cor,float)[None,None]*(amb+0.52*dif)[...,None]+255*brilho*esp[...,None]; return np.clip(c,0,255)
def bez(p,n=40):
    p=np.array(p,float); t=np.linspace(0,1,n)[:,None]
    if len(p)==2: return p[0]*(1-t)+p[1]*t
    if len(p)==3: return p[0]*(1-t)**2+2*p[1]*t*(1-t)+p[2]*t**2
    return p[0]*(1-t)**3+3*p[1]*t*(1-t)**2+3*p[2]*t*t*(1-t)+p[3]*t**3
def traco(T,pts,larg):
    """fita com largura variável (lista) ao longo da curva -> máscara grande"""
    m=np.zeros((T.h*S,T.w*S),np.uint8); P=np.asarray(pts)*S; w=np.interp(np.linspace(0,1,len(P)),np.linspace(0,1,len(larg)),larg)*S/2
    for i in range(len(P)-1):
        nk=max(6,int(np.linalg.norm(P[i+1]-P[i])/max(1.5,min(w[i],w[i+1])*0.35)))
        for k in range(nk):
            q=P[i]+(P[i+1]-P[i])*k/nk; r=w[i]+(w[i+1]-w[i])*k/nk; cv2.circle(m,(int(round(q[0]*16)),int(round(q[1]*16))),int(max(1,r*16)),1,-1,cv2.LINE_8,4)
    return m>0
def elipse(T,c,rx,ry,g=0):
    x,y=T.grade(); a=math.radians(g); u=(x-c[0])*math.cos(a)+(y-c[1])*math.sin(a); v=-(x-c[0])*math.sin(a)+(y-c[1])*math.cos(a); return (u/rx)**2+(v/ry)**2<=1
def poli(T,pts):
    m=np.zeros((T.h*S,T.w*S),np.uint8); cv2.fillPoly(m,[np.round(np.asarray(pts)*S).astype(np.int32)],1); return m>0
def suave(m,s): return cv2.GaussianBlur(m.astype(np.float32),(0,0),max(s*S,0.01))

LASH=(46,30,34)
def palpebra(T,olho,cima,incl,barriga=0.10,baixo=0.0,pele=None,cilio=1.0,sombra=0.35,lash=LASH,cor=None):
    """cima: fração coberta (0..1) no meio; incl: fração a mais do lado do nariz (positivo = brava). olho=(cx,cy,rx,ry,nariz) nariz=-1 se o nariz está à esquerda"""
    cx,cy,rx,ry,nz=olho; ex,ey=rx*1.10,ry*1.07
    e1=cv2.resize(elipse(T,(cx,cy),ex,ey).astype(np.float32),(T.w,T.h),interpolation=cv2.INTER_AREA)
    if pele is None: pele=membrana(T.a[...,:3],cv2.dilate((e1>0.02).astype(np.uint8),np.ones((3,3),np.uint8))>0,T.bloq())
    if cor is not None: pele=np.ones_like(pele)*np.asarray(cor,float)
    P=cv2.resize(pele.astype(np.float32),(T.w*S,T.h*S),interpolation=cv2.INTER_LINEAR)
    x,y=T.grade(); u=(x-cx)/ex
    E=elipse(T,(cx,cy),ex,ey)
    if cima>0:
        yc=cy-ey+2*ey*(cima+incl*0.5*u*nz)+barriga*2*ey*(1-u*u)*0.5
        m=E&(y<yc); k=np.clip((yc-y)/(ey*0.9),0,1)
        # rolinho da pálpebra: claro em cima, dobra escura junto do corte
        sh=0.90+0.13*np.clip(k*1.6,0,1); T.compoe(LASH,suave(E&(y>=yc)&(y<yc+ry*0.20),0.35)*sombra*(E))
        T.compoe(np.clip(P*sh[...,None],0,255),m)
        us=np.linspace(-1.04,1.04,40); ycs=cy-ey+2*ey*(cima+incl*0.5*us*nz)+barriga*2*ey*(1-us*us)*0.5
        ok=(us**2+((ycs-cy)/ey)**2)<=1.10
        if ok.sum()>3:
            pts=np.c_[cx+us*ex,ycs][ok]; w=rx*0.20*cilio
            T.compoe(lash,traco(T,pts,[w*0.7,w,w*1.05,w] if nz<0 else [w,w*1.05,w,w*0.7]))
    if baixo>0:
        yb=cy+ey-2*ey*baixo-0.05*ey*(1-u*u); m=E&(y>yb); T.compoe(np.clip(P*0.97,0,255),m)
        us=np.linspace(-1,1,30); pts=np.c_[cx+us*ex,cy+ey-2*ey*baixo-0.05*ey*(1-us*us)]; ok=(us**2+((pts[:,1]-cy)/ey)**2)<=1.05
        if ok.sum()>3: T.compoe(np.asarray(lash),traco(T,pts[ok],[rx*0.07,rx*0.11,rx*0.07])*0.75)
def sobrancelha(T,p,larg,cor,brilho=0.25):
    m=traco(T,bez(p),larg); s=suave(m,0.5); dy=int(0.7*S); T.compoe((90,50,40),np.roll(s,dy,0)*0.22); T.compoe(volume(m,cor,max(larg)*S*0.5,brilho),m)
def boca(T,c,meia,forma,cor=(112,42,34),dentro=(86,24,30),g=0.0,esp=1.0,dx=0.0):
    """c centro, meia = meia largura; g inclinação em rad; dx = perspectiva"""
    def R(pts):
        ca,sa=math.cos(g),math.sin(g); return [(c[0]+(x*ca-y*sa)*meia,c[1]+(x*sa+y*ca)*meia) for x,y in pts]
    w=meia*0.36*esp
    if forma in('brava','triste','reta','torta','feliz'):
        q={'brava':[(-1,0.34),(-0.45,-0.42),(0.40,-0.44),(1,0.30)],'triste':[(-0.85,0.34),(-0.4,-0.30),(0.35,-0.32),(0.85,0.36)],'reta':[(-0.85,0.06),(-0.3,-0.06),(0.3,-0.06),(0.85,0.10)],
           'torta':[(-0.9,0.22),(-0.3,-0.36),(0.3,0.10),(0.95,-0.22)],'feliz':[(-1,-0.25),(-0.45,0.62),(0.45,0.62),(1,-0.25)]}[forma]
        m=traco(T,bez(R(q)),[w*0.45,w,w*1.05,w*0.45]); T.compoe((255,225,205),np.roll(suave(m,0.35),int(0.75*S),0)*0.30); T.compoe(volume(m,cor,w*S*0.5,0.12,0.72),m); return
    if forma=='grito':     # aberta, triste/espanto grande
        ps=bez(R([(-0.80,0.55),(-0.75,-0.75),(0.70,-0.80),(0.78,0.52)]),30); ps2=bez(R([(0.78,0.52),(0.45,0.98),(-0.45,1.0),(-0.80,0.55)]),30); P=np.r_[ps,ps2]
    elif forma=='o':
        t=np.linspace(0,2*math.pi,50); P=np.array(R([(0.44*math.cos(a),0.60*math.sin(a)) for a in t]))
    elif forma=='oh':
        t=np.linspace(0,2*math.pi,50); P=np.array(R([(0.62*math.cos(a),0.52*math.sin(a)+0.10*math.cos(2*a)) for a in t]))
    elif forma=='rosna':   # dentes cerrados, cantos para baixo
        P=np.r_[bez(R([(-1.0,0.50),(-0.85,-0.40),(0.80,-0.45),(1.05,0.46)]),30),bez(R([(1.05,0.46),(0.55,0.22),(-0.5,0.24),(-1.0,0.50)]),30)]
    elif forma=='ri':      # aberta e feliz
        P=np.r_[bez(R([(-0.95,-0.35),(-0.4,-0.15),(0.4,-0.15),(0.95,-0.35)]),20),bez(R([(0.95,-0.35),(0.7,0.95),(-0.7,0.95),(-0.95,-0.35)]),30)]
    elif forma=='falatriste':
        P=np.r_[bez(R([(-0.72,0.34),(-0.4,-0.50),(0.4,-0.52),(0.74,0.34)]),24),bez(R([(0.74,0.34),(0.35,0.42),(-0.35,0.44),(-0.72,0.34)]),20)]
    elif forma=='falabrava':
        P=np.r_[bez(R([(-1.0,0.52),(-0.7,-0.62),(0.65,-0.68),(1.05,0.46)]),30),bez(R([(1.05,0.46),(0.6,0.80),(-0.55,0.82),(-1.0,0.52)]),30)]
    m=poli(T,P); borda=cv2.dilate(m.astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(int(w*S*0.62)|1,)*2))>0
    T.compoe((255,225,205),np.roll(suave(borda,0.35),int(0.6*S),0)*0.25); T.compoe(volume(borda,cor,w*S*0.36,0.12,0.72),borda)
    x,y=T.grade(); gr=np.clip((y-P[:,1].min())/(np.ptp(P[:,1])+1e-6),0,1); D=np.asarray(dentro,float)*(0.55+0.45*gr)[...,None]; T.compoe(D,m)
    if forma in('grito','ri','falabrava'):     # língua
        l=elipse(T,R([(0.05,0.92 if forma!='falabrava' else 0.80)])[0],meia*0.46,meia*0.34); T.compoe((214,98,96),l&m)
    if forma in('rosna','falabrava','ri'):     # dentes
        top=P[:len(P)//2 if forma!='ri' else 20]; h=meia*(0.62 if forma=='rosna' else 0.26); yt=np.interp(x[0],np.sort(top[:,0]),top[np.argsort(top[:,0]),1]); fx=m&(y<yt[None,:]+h)
        T.compoe(np.clip(np.array([250,244,232.])*(0.86+0.14*np.clip((y-yt[None,:])/h,0,1))[...,None],0,255),fx)
        if forma=='rosna':
            for u in np.linspace(-0.6,0.62,5): T.compoe((150,110,104),traco(T,[R([(u,-0.6)])[0],R([(u,0.6)])[0]],[meia*0.07,meia*0.07])&m)
            T.compoe((150,110,104),traco(T,bez(R([(-1.0,0.40),(-0.6,-0.02),(0.6,-0.04),(1.05,0.36)])),[meia*0.07,meia*0.07])&m)
def lagrima(T,p,t):
    x0,y0=p; m=poli(T,np.r_[bez([(x0,y0-1.25*t),(x0+0.25*t,y0-0.5*t),(x0+0.62*t,y0-0.15*t),(x0+0.60*t,y0+0.28*t)],20),bez([(x0+0.60*t,y0+0.28*t),(x0+0.5*t,y0+0.9*t),(x0-0.5*t,y0+0.9*t),(x0-0.60*t,y0+0.28*t)],20),bez([(x0-0.60*t,y0+0.28*t),(x0-0.62*t,y0-0.15*t),(x0-0.25*t,y0-0.5*t),(x0,y0-1.25*t)],20)])
    b=cv2.dilate(m.astype(np.uint8),np.ones((3,3),np.uint8),iterations=int(max(1,0.10*t*S/2)))>0
    T.compoe((70,130,190),b*0.75); T.compoe(volume(m,(160,216,250),t*S*0.55,0.6,0.74),m*0.95); T.compoe((255,255,255),elipse(T,(x0-0.18*t,y0+0.05*t),0.15*t,0.24*t,20)*0.95)
def fecha(T,olho,forma='sereno',cor=LASH,pele=None):
    """olho fechado: apaga o olho e desenha a linha"""
    cx,cy,rx,ry,nz=olho; e=cv2.resize(elipse(T,(cx,cy),rx*1.14,ry*1.10).astype(np.float32),(T.w,T.h),interpolation=cv2.INTER_AREA)>0.01
    T.apaga(e,1); w=rx*0.26
    if forma=='sereno': T.compoe(cor,traco(T,bez([(cx-rx*0.85,cy+ry*0.10),(cx-rx*0.4,cy+ry*0.48),(cx+rx*0.4,cy+ry*0.48),(cx+rx*0.85,cy+ry*0.10)]),[w*0.6,w,w,w*0.6]))
    elif forma=='triste': T.compoe(cor,traco(T,bez([(cx-rx*0.85*1,cy+ry*(0.30 if nz>0 else 0.14)),(cx-rx*0.3,cy+ry*0.50),(cx+rx*0.3,cy+ry*0.50),(cx+rx*0.85,cy+ry*(0.14 if nz>0 else 0.30))]),[w*0.6,w,w,w*0.6]))
    elif forma=='dor':
        d=-nz; T.compoe(cor,traco(T,[(cx+d*rx*0.7,cy-ry*0.42),(cx-d*rx*0.55,cy+ry*0.05),(cx+d*rx*0.75,cy+ry*0.40)],[w*0.9,w*1.15,w*0.8]))
def mancha(T,c,rx,ry,cor,al,g=0): T.compoe(cor,suave(elipse(T,c,rx,ry,g),min(rx,ry)*0.10)*al)
def barba(T,borda,furo,cor,cor2,u,seed=1,tam=11.0,gris=0.3,limite=None):
    """barba curta em mechas grandes de argila: borda = curva de cima (px), furo = (cx,cy,rx,ry) da boca; vai até a beirada do rosto"""
    rg=np.random.default_rng(seed); C=np.array(borda,float); o=np.argsort(C[:,0]); C=C[o]
    from scipy.interpolate import PchipInterpolator
    xs_=(np.arange(T.w*S)+0.5)/S; yb=np.where((xs_>=C[0,0])&(xs_<=C[-1,0]),PchipInterpolator(C[:,0],C[:,1],extrapolate=True)(xs_),1e4)
    x,y=T.grade(); A=cv2.resize(((T.a[...,3]>200)&~T.bloq()).astype(np.float32),(T.w*S,T.h*S),interpolation=cv2.INTER_LINEAR); M=(y>yb[None,:])&(A>0.5)
    if furo: M&=((x-furo[0])/furo[2])**2+((y-furo[1])/furo[3])**2>1
    if not M.any(): return
    d=T.reduz(M)>0.5; luz=cv2.GaussianBlur(T.a[...,:3].sum(-1).astype(np.float32),(0,0),5*u); ref=np.median(luz[d]); L=np.clip(luz/ref,0.70,1.15); G=cv2.resize(L,(T.w*S,T.h*S))[...,None]
    T.compoe((60,34,28),np.roll(suave(M,0.9),-int(1.0*S),0)*0.20)
    cor=np.array(cor,float); cor2=np.array(cor2,float)
    T.compoe(np.clip(volume(M,cor*0.80,5*u*S,0.10,0.72)*G,0,255),M)
    ys,xs=np.where(d); w=tam*u; pts=[]; fila=0
    for yy in np.arange(ys.min()+w*0.15,ys.max()+w*0.6,w*0.62):
        for xx in np.arange(xs.min()-w,xs.max()+w,w*0.74):
            q=(xx+(fila%2)*w*0.37+rg.uniform(-.06,.06)*w,yy+rg.uniform(-.05,.05)*w); i,j=int(np.clip(q[1],0,T.h-1)),int(np.clip(q[0],0,T.w-1))
            if d[max(0,i-int(w*.3)):i+int(w*.3)+1,max(0,j-int(w*.3)):j+int(w*.3)+1].any(): pts.append(q)
        fila+=1
    M2=cv2.dilate(M.astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(int(S*1.6)|1,)*2))>0
    if furo: M2&=((x-furo[0])/(furo[2]*0.94))**2+((y-furo[1])/(furo[3]*0.9))**2>1
    for (px,py) in pts:
        k=gris*(0.5+0.9*rg.random()) if rg.random()<0.55 else 0.0; c=(cor*(1-k)+cor2*k)*rg.uniform(0.95,1.06); dx=-0.10*w
        m=traco(T,bez([(px+0.05*w,py-w*0.55),(px,py),(px+dx,py+w*0.72)]),[w*0.72,w*0.92,w*0.66,w*0.10])&M2
        T.compoe((40,26,26),np.roll(suave(m,0.5),int(0.8*S),0)*M2*0.22); T.compoe(np.clip(volume(m,c,w*S*0.42,0.14,0.68)*G,0,255),m)
def cola_barba(T,nome,b,u,furo=None,original=None,L=(-22,-34,66,46),esc=8,larg=1.0,alfa_fora=True,bloq=None):
    """barba renderizada no Blender (barba3d.py), presa pelo ponto da boca. furo=(c,rx,ry): por dentro volta a imagem `original` (boca aberta)"""
    im=np.asarray(Image.open('/home/claude/tmp/spr/barba_%s.png'%nome).convert('RGBA')).astype(np.float32); k=u/esc
    M=np.float32([[k*larg,0,b[0]+L[0]*u*larg],[0,k,b[1]+L[1]*u]]); pm=im.copy(); pm[...,:3]*=pm[...,3:]/255
    q=S//2; M2=M*q; W=cv2.warpAffine(pm,M2,(T.w*q,T.h*q),flags=cv2.INTER_AREA if k*q<1 else cv2.INTER_LINEAR); W=cv2.resize(W,(T.w,T.h),interpolation=cv2.INTER_AREA)
    a=W[...,3]/255; 
    if bloq is not None: a=a*(1-cv2.GaussianBlur(bloq.astype(np.float32),(0,0),0.6))
    a=a*(~T.prot)
    som=cv2.GaussianBlur(np.roll(a,-1,0).astype(np.float32),(0,0),1.4*u)*(T.a[...,3]/255)*0.30*(1-a); T.a[...,:3]*=(1-som[...,None])
    c=W[...,:3]/np.maximum(W[...,3:]/255,1e-4); A0=T.a[...,3]/255; A1=a+A0*(1-a)
    T.a[...,:3]=(c*a[...,None]+T.a[...,:3]*(A0*(1-a))[...,None])/np.maximum(A1,1e-4)[...,None]; T.a[...,3]=A1*255
    if furo is not None:
        m=T.reduz(suave(elipse(T,*furo),0.6))[...,None]; T.a[...,:3]=T.a[...,:3]*(1-m)+original[...,:3]*m
def olho_aceso(T,olho,cor=(70,190,255),nucleo=(235,252,255),fundo=(22,40,78),cansado=0.30,incl=-0.12,halo=0.55,lash=(38,52,84),r=0.62,pal=True,dir=-1):
    cx,cy,rx,ry,nz=olho
    if halo: T.compoe(cor,np.clip(suave(elipse(T,(cx,cy),rx*1.15,ry*0.95),rx*0.42),0,1)*halo*0.55)
    T.compoe(fundo,elipse(T,(cx,cy),rx*1.02,ry*1.0)); x,y=T.grade(); ix,iy=cx+dir*rx*0.16,cy+ry*0.10
    d=np.sqrt(((x-ix)/(rx*r*1.12))**2+((y-iy)/(ry*r*1.02))**2); k=np.clip(1-d,0,1)[...,None]
    c=np.array(cor)*(1-k**0.8)+np.array(nucleo)*k**0.8; T.compoe(c,(d<1)&elipse(T,(cx,cy),rx*0.98,ry*0.96))
    T.compoe(cor,suave((d<1.18)&(d>=1)&elipse(T,(cx,cy),rx*0.98,ry*0.96),0.5)*0.55); T.compoe((255,255,255),elipse(T,(ix-rx*0.16,iy-ry*0.24),rx*0.17,ry*0.14))
    if pal: palpebra(T,olho,cansado,incl,lash=lash,sombra=0.45)
