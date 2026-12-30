"""Imagens das cinemáticas da 0.15: festa em Alcor, a passagem do dragão, as cinzas de Pedravale e a sala do tesouro."""
from fundos15 import *
W,H=832,1728; CN=AR+'cine/'
def svc(n,im,q=88): (im if isinstance(im,Image.Image) else im_(im)).save(CN+n+'.webp',quality=q,method=6); print('ok',n,im.size if isinstance(im,Image.Image) else im.shape)
def grad(pts):
    Y=np.arange(H); a=np.zeros((H,W,4),np.float32); 
    for i in range(3): a[...,i]=np.interp(Y,[p[0] for p in pts],[p[1][i] for p in pts])[:,None]
    a[...,3]=255; return a
def estrelas(a,n,y1,seed=1):
    r=np.random.default_rng(seed); Yy,Xx=np.mgrid[0:H,0:W]
    for i in range(n):
        x,y=r.uniform(0,W),r.uniform(0,y1); s=r.uniform(0.7,1.9); x0,x1,yy0,yy1=int(max(0,x-8)),int(min(W,x+8)),int(max(0,y-8)),int(min(H,y+8)); g=np.exp(-(((Xx[yy0:yy1,x0:x1]-x)**2+(Yy[yy0:yy1,x0:x1]-y)**2)/(2*s*s)))[...,None]; a[yy0:yy1,x0:x1,:3]+=g*r.uniform(90,220)*np.array([1,0.98,0.9])
    return a
def brilho(a,x,y,r,cor,ach=1.0): Yy,Xx=np.mgrid[0:H,0:W]; g=np.exp(-(((Xx-x)/r)**2+((Yy-y)/(r*ach))**2))[...,None]; a[...,:3]+=g*np.array(cor); return a
def poe(b,im,x,y,s=1.0,tom=None):
    im=im.resize((max(1,int(im.width*s)),max(1,int(im.height*s))),Image.LANCZOS)
    if tom: a=ar(im); a[...,:3]*=np.array(tom); im=im_(a)
    t=Image.new('RGBA',b.size,(0,0,0,0)); t.paste(im,(int(x-im.width/2),int(y-im.height))); b.alpha_composite(t)
def janelas(im,forca=1.0):
    """acende o que já é amarelo nas casas"""
    a=ar(im); m=np.clip((a[...,0]-a[...,2]-70)/60,0,1)*np.clip((a[...,0]-175)/40,0,1)*np.clip((a[...,1]-130)/40,0,1); return a,m[...,None]*forca
def noite(im,k=(0.36,0.38,0.66),luz=1.0):
    a,m=janelas(im,luz); b=a.copy(); b[...,:3]=a[...,:3]*np.array(k); b[...,:3]=b[...,:3]*(1-m)+np.minimum(a[...,:3]*np.array([1.05,0.95,0.7]),255)*m; return im_(b)
def cordao(b,p0,p1,q,n,cores,r=7):
    from PIL import ImageDraw, ImageFilter
    S=3; t=Image.new('RGBA',(W*S,H*S),(0,0,0,0)); d=ImageDraw.Draw(t); g=Image.new('RGBA',(W,H),(0,0,0,0)); pts=[]
    for i in range(41): u=i/40; pts.append(((p0[0]*(1-u)+p1[0]*u)*S,(p0[1]*(1-u)+p1[1]*u+q*4*u*(1-u))*S))
    d.line(pts,fill=(30,24,40,255),width=5); a=ar(b)
    for i in range(n):
        u=(i+0.5)/n; x=p0[0]*(1-u)+p1[0]*u; y=p0[1]*(1-u)+p1[1]*u+q*4*u*(1-u)+r; c=cores[i%len(cores)]; d.ellipse(((x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S),fill=c+(255,)); d.ellipse(((x-r*0.5)*S,(y-r*0.6)*S,(x+r*0.3)*S,(y+r*0.1)*S),fill=(255,250,225,255)); a=brilho(a,x,y,r*4.2,tuple(v*0.34 for v in c))
    b=im_(a); b.alpha_composite(t.resize((W,H),Image.LANCZOS)); return b
CORES=[(255,196,84),(255,128,96),(120,206,255),(170,230,120),(232,150,255)]
def castelo(): return ab('m_castelo')
def festa1():
    a=grad([(0,(10,12,40)),(700,(30,30,86)),(1060,(92,58,112)),(1200,(150,84,96)),(1728,(40,34,52))]); a=estrelas(a,170,900,3); a=brilho(a,416,1040,430,(120,64,30),0.5); b=im_(a)
    ce=ab('alcor_ceu'); m=np.asarray(ce).copy(); morro=im_(cinza(ab('f9_ceu').crop((0,250,1000,720)),0.5,(0.40,0.42,0.78),0.75)); 
    svc('festa1_fundo',b)
    f=Image.new('RGBA',(W,H),(0,0,0,0)); poe(f,noite(castelo(),(0.46,0.44,0.74),1.0),416,1330,1.42); ca=np.asarray(ce).astype(np.float32); vila_=ce.crop((0,360,900,620)); va=ar(vila_); Y,X=np.mgrid[0:260,0:900]; va[...,3]*=np.clip((Y-8)/22,0,1)*np.clip(np.abs(X-450)/150-0.9,0,1) ; 
    for x,y,s in((92,1420,0.62),(742,1428,0.62)): poe(f,noite(ab('v_estalagem_2'),(0.50,0.46,0.74)),x,y,s*0.95)
    poe(f,noite(ab('c_forja'),(0.50,0.46,0.74)),250,1452,0.42); poe(f,noite(ab('v_torre_2'),(0.50,0.46,0.74)),598,1450,0.44); ch=ar(f); Yy,Xx=np.mgrid[0:H,0:W]; terra=np.clip((Yy-1405-10*np.sin(Xx/90))/18,0,1); n=rui(W,H,40,3); cor=np.stack([70+50*n,54+38*n,72+34*n],-1); ch[...,:3]=ch[...,:3]*(1-terra[...,None]*(ch[...,3:]<10))+cor*terra[...,None]*(ch[...,3:]<10); ch[...,3]=np.maximum(ch[...,3],terra*255); f=im_(ch); svc('festa1_meio',f)
    g=Image.new('RGBA',(W,H),(0,0,0,0)); g=cordao(g,(-20,1010),(420,1080),46,11,CORES,10); 
    g2=Image.new('RGBA',(W,H),(0,0,0,0)); g=cordao(g,(400,1085),(860,1000),50,11,CORES,10); ga=ar(g); 
    # o brilho dos lampiões vira transparência
    ga[...,3]=np.maximum(ga[...,3],np.clip(ga[...,:3].max(-1),0,150)*0.75); svc('festa1_frente',im_(ga))
def festa2():
    a=grad([(0,(14,14,46)),(560,(44,36,92)),(1000,(128,72,92)),(1728,(60,44,60))]); a=estrelas(a,90,620,8); a=brilho(a,416,900,420,(130,70,30),0.7); b=im_(a); poe(b,noite(castelo(),(0.50,0.46,0.76),1.0),416,980,0.98)
    for x,y,s,n_ in((60,1130,0.74,'v_estalagem_2'),(790,1126,0.72,'c_forja')): poe(b,noite(ab(n_),(0.60,0.54,0.78)),x,y,s)
    ch=ar(b); Yy,Xx=np.mgrid[0:H,0:W]; te=np.clip((Yy-1080)/14,0,1)[...,None]; n=rui(W,H,36,5); lj=(np.abs(((Xx-416)/(0.35+(Yy-1040)/620.0)/92.0)%1-0.5)>0.47)|(np.abs((np.log(np.maximum(Yy-1010,1))*5.2)%1-0.5)>0.46); base=np.stack([176+30*n,138+26*n,118+20*n],-1)*np.where(lj,0.80,1.0)[...,None]*np.clip(0.62+0.5*np.exp(-(((Xx-416)/330.0)**2+((Yy-1290)/220.0)**2)),0,1.15)[...,None]; ch[...,:3]=ch[...,:3]*(1-te)+base*te; b=im_(ch)
    for y,q in((520,60),(640,72)): b=cordao(b,(-20,y),(852,y+20*(1 if y<600 else -1)),q,17,CORES if y<600 else CORES[::-1],11)
    svc('festa2_fundo',b)
    # mesa e barris da frente
    f=Image.new('RGBA',(W,H),(0,0,0,0))
    svc('g_rei_festa',ab('g_rei')); 
def dragao():
    """silhueta em 3D do dragão em voo, de lado, com as asas abertas: corpo escuro, brasas no peito"""
    ims=[]
    for k,ang in enumerate((48,14,-24)):
        cena(12,-14,40,mundo=0.20,contra=1500,chave=260); ES=mat('es',0.45,0.4); ME=mat('me',0.6,0.15); FO=mat('fo',0.4,0,emite=2.6); C1=np.array(hx('4a2430')); C2=np.array(hx('1c1224'))
        f=F(0.22).tb([(2.0,0,0.10),(1.0,0,0.18),(0.0,0,0.12),(-0.9,0,0.18)],[0.30,0.52,0.60,0.44]).tb([(-0.9,0,0.2),(-1.6,0,0.55),(-2.15,0,0.86),(-2.7,0,0.80)],[0.42,0.27,0.21,0.22]); f.tb([(1.9,0,0.10),(2.8,0,-0.06),(3.7,0,0.16),(4.5,0,0.52),(5.0,0,0.50)],[0.30,0.20,0.13,0.07,0.02])
        f.el((-2.75,0,0.84),(0.34,0.23,0.23)).tb([(-2.85,0,0.86),(-3.25,0,0.74),(-3.42,0,0.70)],[0.20,0.14,0.11]).tb([(-2.72,0,0.70),(-3.05,0,0.52),(-3.28,0,0.46)],[0.13,0.09,0.05])
        ch=F(0.04)
        for s in(-1,1): ch.tb([(-2.62,s*0.13,1.0),(-2.30,s*0.22,1.28),(-1.95,s*0.24,1.38)],[0.08,0.055,0.008]).tb([(-2.70,s*0.16,0.9),(-2.42,s*0.30,1.02),(-2.2,s*0.34,1.04)],[0.05,0.035,0.006])
        for i in range(17): x=-1.9+0.36*i; z=np.interp(x,[-2.2,-1.6,-0.9,0,1,2,2.8,3.7,4.5],[1.06,0.80,0.60,0.70,0.68,0.38,0.13,0.28,0.58]); ch.tb([(x-0.10,0,z-0.10),(x+0.02,0,z+0.05),(x+0.16,0,z+0.22-0.006*i)],[0.09,0.06,0.005],k=0.02)
        pe=F(0.08)
        for s in(-1,1): pe.tb([(1.15,s*0.34,-0.18),(1.55,s*0.42,-0.52),(2.05,s*0.42,-0.50),(2.30,s*0.42,-0.66)],[0.22,0.14,0.09,0.02]).tb([(-0.55,s*0.34,-0.16),(-0.35,s*0.44,-0.56),(-0.75,s*0.44,-0.72),(-0.92,s*0.44,-0.86)],[0.16,0.10,0.07,0.015])
        cd=F(0.03).tb([(4.8,0,0.5),(5.1,0,0.72),(5.45,0,0.62)],[0.05,0.03,0.005]).tb([(4.8,0,0.5),(5.12,0,0.32),(5.5,0,0.36)],[0.05,0.03,0.005])
        o=[f.malha('f',ES,lambda v:mistura(mistura(C1,C2,sst(-0.1,0.5,v[:,2]-0.1*np.sin(v[:,0]*9))),hx('c85a28'),sst(-0.12,-0.42,v[:,2])*(v[:,0]<1.4)*0.7),0.035),ch.malha('ch',ES,np.array(hx('8a6a5c')),0.025),pe.malha('pe',ES,C2*1.4,0.03),cd.malha('cd',ES,C1,0.025),F(0).el((-2.92,-0.17,0.93),(0.06,0.03,0.035)).el((-3.40,0,0.60),(0.10,0.08,0.05)).malha('ol',FO,np.array(hx('ffb04a')),0.012)]
        for s in(-1,1):
            a=math.radians(ang); R=V(-0.35,s*0.40,0.52); up=V(0,s*math.cos(a),math.sin(a)); T=lambda u,x:R+up*u+V(x,0,0)
            br=F(0.03).tb([T(0,0),T(1.1,-0.42),T(1.9,-0.30)],[0.14,0.10,0.09]); pontas=[(3.9,0.30),(3.55,1.15),(2.75,1.75),(1.75,1.95)]
            for (u,x) in pontas: br.tb([T(1.9,-0.30),T((1.9+u)/2+0.18,(x-0.30)/2-0.12),T(u,x)],[0.075,0.05,0.008])
            br.tb([T(1.9,-0.30),T(2.12,-0.62)],[0.05,0.005]); o.append(br.malha('br%d'%s,ES,C1*1.2,0.03))
            n_=np.cross(up,V(1,0,0)); borda=[(0,0.10),(0,1.75),(0.85,1.50),(1.75,1.95),(2.15,1.42),(2.75,1.75),(3.0,1.05),(3.55,1.15),(3.55,0.55),(3.9,0.30),(2.9,-0.20),(1.9,-0.30),(1.1,-0.42)]
            def mb(P,R=R,up=up,n_=n_): q=P-R; Q=np.stack([q@up,q@n_*0,q[...,0]],-1); return np.maximum(poligono(np.stack([q@up,np.zeros(P.shape[:-1]),q[...,0]],-1),borda,9,(0,0,0),0.0),np.abs(q@n_+0.10*np.sin((q@up)*0.8))-0.022)*0.8
            c=[R+up*u+V(x,0,0) for u,x in borda]; o.append(F().fn(mb,np.min(c,0)-0.3,np.max(c,0)+0.3).malha('mb%d'%s,ME,lambda v:mistura(hx('8a2f34'),hx('43182a'),0.5+0.5*np.sin(((v-R)@up)*5+(v[:,0])*3)),0.034,2))
        lo,hi=np.array([-420,-460.]),np.array([600,300.]); im,_,_=render(o,0.62,(lo,hi)); ims.append(im)
    T=Image.new('RGBA',(ims[0].width*3,ims[0].height),(0,0,0,0)); [T.paste(i,(k*ims[0].width,0)) for k,i in enumerate(ims)]; svc('dragao',T)
def festa3():
    a=grad([(0,(6,8,30)),(800,(18,22,64)),(1130,(44,44,96)),(1728,(14,16,34))]); a=estrelas(a,260,1050,12); a=brilho(a,560,430,330,(50,56,84)); Yy,Xx=np.mgrid[0:H,0:W]; R=np.hypot(Xx-560,Yy-430); n=rui(W,H,60,2); k=np.clip(132-R,0,1)[...,None]; a[...,:3]=a[...,:3]*(1-k)+np.stack([250-46*np.clip(n*2.2-1,0,1),246-46*np.clip(n*2.2-1,0,1),226-34*np.clip(n*2.2-1,0,1)],-1)*k; svc('festa3_fundo',a)
    def serra(y,amp,seed,cor,neve): 
        r=np.random.default_rng(seed); x=np.arange(W); h=sum(amp/(2**i)*np.abs(np.interp(x,np.linspace(0,W,5*2**i+2),r.uniform(-1,1,5*2**i+2))) for i in range(5)); top=y-h; q=np.zeros((H,W,4),np.float32); m=np.clip(Yy-top[None,:],0,1); lum=rui(W,H,24,seed+3)
        for i in range(3): q[...,i]=cor[i]*(0.8+0.4*lum)+neve*np.clip(1-(Yy-top[None,:])/(70+60*lum),0,1)*(150 if i<2 else 185)*0.45
        q[...,3]=m*255; return q
    f=im_(serra(1150,330,5,(34,40,84),1.0)); f.alpha_composite(im_(serra(1235,130,9,(20,26,54),0.0))); fa=ar(f); r=np.random.default_rng(4)
    for i in range(26): x,y=r.uniform(270,560),r.uniform(1236,1290); fa=brilho(fa,x,y,r.uniform(4,8),(255,190,90)); 
    fa=brilho(fa,415,1262,170,(60,38,14),0.35); svc('festa3_meio',im_(fa))
def cinzas():
    c=ar(ab('f11_ceu').resize((1600,1728),Image.LANCZOS).crop((380,0,1212,1728))); f=im_(c); me=Image.new('RGBA',(W,H),(0,0,0,0)); m=ab('f11_meio').resize((1500,1620),Image.LANCZOS); q=ab('f11_chao').resize((1500,1620),Image.LANCZOS); t=Image.new('RGBA',(1500,1728),(0,0,0,0)); t.alpha_composite(m,(0,0)); t.alpha_composite(q,(0,0)); a=ar(t); 
    b=t.crop((330,0,1162,1728)); z=ar(b); Yy=np.mgrid[0:H,0:W][0]; n=rui(W,H,30,4); g=np.clip((Yy-1560)/50,0,1)[...,None]; z[...,:3]=z[...,:3]*(1-g)+np.stack([42+26*n,34+18*n,34+16*n],-1)*g; z[...,3]=np.maximum(z[...,3],g[...,0]*255); svc('cinzas_fundo',f); svc('cinzas_meio',im_(z))
def tesouro():
    c=ab('f14_ceu').resize((1600,1728),Image.LANCZOS).crop((384,0,1216,1728)); a=ar(c); a=brilho(a,416,840,360,(70,20,96)); svc('tesouro_fundo',a)
    cena(0,8,48,mundo=0.32,contra=500,chave=620); M=mats(); OU=mat('ouro',0.25,0.6,0.55); rs=np.random.default_rng(6); mo=F(0.03); pil=lambda x,y:1.75*np.exp(-((x/1.9)**2+((y-1.2)/1.6)**2))
    m=F().fn(lambda P:(P[...,2]-pil(P[...,0],P[...,1])+0.05*np.sin(P[...,0]*17)*np.sin(P[...,1]*15)*np.sin(P[...,2]*13))*0.6,(-4.2,-1.4,-0.2),(4.2,3.6,2.1)).malha('m',OU,lambda v:mistura(hx('e8b43a'),hx('9a6a1e'),0.5+0.5*np.sin(v[:,0]*23)*np.sin(v[:,1]*21+v[:,2]*19)),0.045,1); co=F(0.0)
    for i in range(170): x,y=rs.normal(0,1.6),rs.uniform(-1.1,1.6); co.el((x,y,max(0.03,pil(x,y)+0.02)),(0.13,0.13,0.035),(rs.uniform(-50,50),rs.uniform(-50,50),0))
    moe=co.malha('co',OU,OURO*1.1,0.028,1); jo=F(0); cj=[]
    for i,cr in enumerate(('e23a5a','3aa0f0','5ad06a','e23a5a','c06aff','3aa0f0')): x,y=[(-1.5,-0.4),(-0.5,-0.9),(0.7,-0.6),(1.6,-0.3),(0.1,0.1),(-0.9,0.2)][i]; z=pil(x,y)+0.10; cj.append(F(0).el((x,y,z),(0.15,0.13,0.13)).malha('j%d'%i,mat('j%d'%i,0.08,1,emite=0.35),np.array(hx(cr)),0.02,1))
    o=[m,moe]+cj; im,_,_=render(o,1.0,((-416,-1000),(416,728))); g=im; svc('tesouro_ouro',g)
    q=ab('f14_chao').resize((1600,1728),Image.LANCZOS).crop((384,0,1216,1728)); mm=ab('f14_meio').resize((1600,1728),Image.LANCZOS).crop((384,0,1216,1728)); mm.alpha_composite(q); z=ar(mm); Yy=np.mgrid[0:H,0:W][0]; svc('tesouro_meio',im_(z))
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
