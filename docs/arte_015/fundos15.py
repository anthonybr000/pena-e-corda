"""Cenários da 0.15: f11 vila queimada, f12 estrada da capela, f13 mina, f14 mina tomada pelos fungos; interior da igreja."""
from icones15 import *
import cv2
W,H=1000,1080; LINHA=900
def ab(n): return Image.open(AR+n+'.png').convert('RGBA')
def ar(im): return np.asarray(im).astype(np.float32)
def im_(a): return Image.fromarray(np.clip(a,0,255).astype(np.uint8),'RGBA')
def sv(n,a): (a if isinstance(a,Image.Image) else im_(a)).save(AR+n+'.png',optimize=True); print('ok',n)
def rui(w,h,e,seed,o=5):
    r=np.random.default_rng(seed); t=np.zeros((h,w),np.float32); s=0; a=1
    for k in range(o):
        g=r.random((max(2,int(h/e*2**k)+2),max(2,int(w/e*2**k)+2))).astype(np.float32); t+=a*cv2.resize(g,(w,h),interpolation=cv2.INTER_CUBIC); s+=a; a*=0.55
    return t/s
def cinza(im,k,cor=(1,1,1),g=1.0):
    a=ar(im); l=(a[...,:3]@np.array([.3,.55,.15],np.float32))[...,None]; a[...,:3]=(a[...,:3]*(1-k)+l*k)*np.array(cor)*g; return a
def fumaca(a,x,y0,larg,alt,seed,forca=0.7,cor=(46,38,44)):
    """coluna de fumaça que sobe torcida"""
    Y,X=np.mgrid[0:H,0:W].astype(np.float32); u=np.clip((y0-Y)/alt,0,1); n=rui(W,H,150,seed); n2=rui(W,H,60,seed+9); cx=x+140*u**1.4+60*np.sin(u*5+seed)*u; w=larg*(0.35+1.5*u); d=np.abs(X-cx)/w; k=np.clip(1.25-d-(n-0.5)*1.6-(n2-0.5)*0.8,0,1)*(Y<y0)*np.clip((1-u)*2.2,0,1)*np.clip((y0-Y)/40,0,1)*forca; luz=np.clip(0.6+(n2-0.5)*2.2-(X-cx)/w*0.35,0.4,1.7)[...,None]
    k=k[...,None]; a[...,:3]=a[...,:3]*(1-k)+np.array(cor)*luz*k; return a
def cola(base,im,x,y,s=1.0):
    im=im.resize((max(1,int(im.width*s)),max(1,int(im.height*s))),Image.LANCZOS); t=Image.new('RGBA',base.size,(0,0,0,0)); t.paste(im,(int(x-im.width/2),int(y-im.height))); base.alpha_composite(t)
FX=Image.open(AR+'fx_atlas.png').convert('RGBA')
def vila():
    c=cinza(ab('f5_ceu'),0.25,(1.02,0.62,0.52),0.72); Y=np.mgrid[0:H,0:W][0]; c[...,:3]+= (np.clip((Y-380)/420,0,1)*np.clip((860-Y)/200,0,1))[...,None]*np.array([95,34,8]); 
    for x,s in((170,3),(520,5),(850,8)): c=fumaca(c,x,760,85,820,s,0.80)
    n=rui(W,H,330,21)[...,None]; t=np.clip((520-Y)/420,0,1)[...,None]*np.clip((n-0.38)*3,0,1)*0.65; c[...,:3]=c[...,:3]*(1-t)+np.array([40,30,38])*t; sv('f11_ceu',c)
    m=cinza(ab('f0_meio'),0.80,(0.62,0.50,0.46),0.62); m=im_(m); B=Image.new('RGBA',(W,H),(0,0,0,0)); B.alpha_composite(m)
    for n_,x,y,s in(('v_estalagem_0',210,800,0.62),('v_oficina_0',775,792,0.56),('v_torre_0',520,742,0.40),('v_horta_0',470,812,0.36)): cola(B,im_(cinza(ab(n_),0.62,(0.72,0.56,0.52),0.60)),x,y,s)
    # brilho de brasa nas ruínas
    a=ar(B); Yy,Xx=np.mgrid[0:H,0:W]
    for x,y,r in((215,730,130),(790,725,120),(520,700,80)): g=np.exp(-(((Xx-x)/r)**2+((Yy-y)/(r*0.8))**2))[...,None]*(a[...,3:]>0); a[...,:3]+=g*np.array([150,58,10])
    sv('f11_meio',a)
    q=cinza(ab('f0_chao'),0.78,(0.66,0.53,0.47),0.66); r=rui(W,H,26,4); e=np.clip((r-0.70)*9,0,1)[...,None]*(q[...,3:]>0); q[...,:3]+=e*np.array([190,64,8]); sv('f11_chao',q); f=cinza(ab('f0_frente'),0.8,(0.6,0.5,0.46),0.6); sv('f11_frente',f)
def capela_():
    c=ar(ab('f4_ceu')); c[...,:3]*=np.array([1.0,0.90,0.86]); c=fumaca(c,560,720,42,520,3,0.42,(120,112,118)); sv('f12_ceu',c)
    m=ab('f0_meio'); a=cinza(m,0.30,(1.0,0.92,0.72),0.92); a=im_(a); cp=Image.open(TMP+'capela_ruina.png').convert('RGBA'); cola(a,cp,500,800,0.62); sv('f12_meio',a)
    q=cinza(ab('f4_chao'),0.22,(1.0,0.95,0.86),0.95); sv('f12_chao',q); sv('f12_frente',cinza(ab('f4_frente'),0.2,(1,0.95,0.85),0.95))
def mina_obj(fungo):
    cena(0,3,40,mundo=0.35,contra=300,chave=700); MA=mat('mad',0.7,0.08); FE=mat('fe',0.4,0.3,0.6); LU=mat('lu',0.4,0,emite=3.0); PE=mat('pe',0.8,0.05); o=[]; veio=lambda v:mistura(hx('8a5a34'),hx('4e2f1c'),0.5+0.5*np.sin(v[:,0]*3+np.sin(v[:,2]*2.1)*3+v[:,1]*7))
    def quadro_(y,x0,x1,z,r):
        f=F(0.04).cx((x0,y,z/2),(r,r,z/2+0.1),0.05).cx((x1,y,z/2),(r,r,z/2+0.1),0.05).cx(((x0+x1)/2,y,z),((x1-x0)/2+0.45,r*1.05,r),0.05).tb([(x0,y-0.05,z-0.95),(x0+0.85,y-0.05,z-0.1)],r*0.6).tb([(x1,y-0.05,z-0.95),(x1-0.85,y-0.05,z-0.1)],r*0.6); return f.malha('q%.1f'%y,MA,veio,0.045,2)
    o+=[quadro_(0.0,-3.9,3.9,5.6,0.24),quadro_(3.0,-2.55,2.55,4.25,0.18),quadro_(6.0,-1.65,1.65,3.2,0.13)]
    # lanternas penduradas
    for x,y,z,s in((-3.35,-0.2,4.55,1.0),(3.35,-0.2,4.55,1.0),(-2.15,2.8,3.45,0.7),(2.15,2.8,3.45,0.7)):
        L=V(x,y,z); o.append(F(0.02).cx(L+V(0,0,0.27*s),(0.17*s,0.17*s,0.05*s),0.03).cx(L-V(0,0,0.27*s),(0.19*s,0.19*s,0.05*s),0.03).tb([L+V(0,0,0.3*s),L+V(0,0,1.0*s)],0.02).tb([L+V(0.15*s,-0.1,0.24*s),L+V(0.15*s,-0.1,-0.24*s)],0.03*s).tb([L+V(-0.15*s,-0.1,0.24*s),L+V(-0.15*s,-0.1,-0.24*s)],0.03*s).malha('l%.1f%.1f'%(x,y),FE,np.array(hx('6a5a48')),0.022)); o.append(F(0).el(L,(0.13*s,0.13*s,0.2*s)).malha('f%.1f%.1f'%(x,y),LU,np.array(hx('ffb54a')),0.022))
    # vagonete e pepitas
    if not fungo:
        c=V(2.35,1.0,0.62); o.append(F(0.03).fn(lambda P:(lambda q:np.maximum(np.maximum(np.abs(q[...,0])-0.72-0.18*q[...,2],np.abs(q[...,1])-0.5),np.abs(q[...,2])-0.42))(P-c),c-1.2,c+1.2).malha('vg',FE,lambda v:mistura(hx('6d7484'),hx('8a5a3a'),sst(0.1,0.9,np.sin(v[:,0]*6)*np.sin(v[:,2]*7))),0.03)); r=F(0.05); rs=np.random.default_rng(2)
        for i in range(14): r.el(c+V(rs.uniform(-0.6,0.6),rs.uniform(-0.4,0.2),0.45+rs.uniform(0,0.25)),rs.uniform(0.13,0.22))
        o.append(r.malha('ou',mat('ou',0.3,0.5,0.3),lambda v:np.where((np.sin(v[:,0]*9+v[:,1]*5)>0.2)[:,None],np.array(hx('e6b43c')),np.array(hx('7a6e70'))),0.03)); w=F(0)
        for x in(-0.45,0.45): w.tb([c+V(x,-0.56,-0.48),c+V(x,-0.44,-0.48)],0.18)
        o.append(w.malha('rd',FE,np.array(hx('3c3a44')),0.025))
    if fungo:
        rs=np.random.default_rng(11); CH=mat('ch',0.3,0.5); LM=mat('lm',0.4,0.1,emite=1.7); TA=mat('ta',0.5,0.2,emite=0.15)
        P0=[(-3.3,-0.6,0.05,0.75,1.5),(-2.5,0.4,0.05,0.5,1.0),(3.2,-0.6,0.05,0.85,1.8),(2.4,0.5,0.05,0.45,0.8),(-1.7,1.8,0.05,0.4,0.9),(1.6,2.4,0.05,0.5,1.2),(-3.95,-0.4,3.0,0.5,0.35),(3.95,-0.4,2.4,0.55,0.35),(-0.9,5.0,0.05,0.35,0.8),(0.8,5.6,0.05,0.3,0.6),(-3.0,-0.3,5.75,0.45,0.3),(2.7,-0.3,5.75,0.4,0.3)]
        a=F(0);h=F(0);t=F(0.05)
        for (x,y,z,r,hh) in P0:
            c=V(x,y,z+hh)
            a.fn(lambda P,c=c,r=r:(lambda q,R:np.maximum(np.sqrt((R/r)**2+(q[...,2]/(r*0.75))**2)-1,-(q[...,2]+0.12*r)/r)*r*0.6)(P-c,np.hypot(P[...,0]-c[0],P[...,1]-c[1])),c-r*1.4,c+r*1.4); h.fn(lambda P,c=c,r=r:(lambda q,R:np.maximum(R-r*0.93,np.abs(q[...,2]+0.16*r)-0.09*r)*0.7)(P-c,np.hypot(P[...,0]-c[0],P[...,1]-c[1])),c-r*1.3,c+r*1.3); t.tb([(x,y,z-0.1),(x+0.06,y,z+hh*0.5),c],[r*0.34,r*0.24,r*0.28])
        o+=[a.malha('a',CH,lambda v:mistura(hx('6a3aa8'),hx('2f1c5c'),0.5+0.5*np.sin(v[:,0]*8)*np.sin(v[:,1]*9+v[:,2]*7)),0.035),h.malha('h',LM,np.array(hx('d070ff')),0.035),t.malha('t',TA,np.array(hx('b89ad0')),0.035)]; ra=F(0.06)
        for i in range(9): x=rs.uniform(-3.8,3.8); ra.tb([(x,-0.3,5.9),(x+rs.uniform(-.3,.3),-0.4,5.0),(x+rs.uniform(-.5,.5),-0.4,rs.uniform(3.4,4.6))],[0.09,0.06,0.01])
        o.append(ra.malha('ra',PE,mistura(hx('5a3a4a'),hx('2a1a2a'),0.4),0.03))
    return o
def mina():
    for fungo,n in((False,13),(True,14)):
        o=mina_obj(fungo); k=1.12; im,_,_=render(o,k,((-W/2/k,-(LINHA-170)/k),(W/2/k,(H-LINHA+170)/k))); im=im.resize((W,H),Image.LANCZOS)
        c=cinza(ab('f8_ceu'),0.0,(1.18,0.98,0.80) if not fungo else (0.92,0.78,1.25),1.05); Y,X=np.mgrid[0:H,0:W]; g=np.exp(-(((X-500)/170)**2+((Y-640)/190)**2))[...,None]; c[...,:3]=c[...,:3]*(1-0.75*g)+(np.array([16,10,12]) if not fungo else np.array([70,24,110]))*0.75*g
        for x,y in((120,300),(880,300)): c[...,:3]+=np.exp(-(((X-x)/210)**2+((Y-y)/210)**2))[...,None]*(np.array([92,52,16]) if not fungo else np.array([50,24,40]))
        c[...,3]=255; c[:60]=c[60:61]; sv('f%d_ceu'%n,c)
        a=ar(im); 
        for x,y in((105,262),(895,262)): a[...,:3]+=np.exp(-(((X-x)/120)**2+((Y-y)/120)**2))[...,None]*(a[...,3:]>0)*np.array([90,50,14])
        sv('f%d_meio'%n,a)
        q=cinza(ab('f8_chao'),0.55 if not fungo else 0.0,(1.75,1.35,1.05) if not fungo else (1.25,1.0,1.75),1.15); t=im_(q); d=Image.new('RGBA',(W*2,H*2),(0,0,0,0)); from PIL import ImageDraw; D=ImageDraw.Draw(d)
        # trilhos que somem no fundo do túnel
        vx,vy=1000,1420; 
        for i in range(12): u=(i/11)**1.8; y=1500+u*640; l=70+u*620; e=8+u*22; D.rounded_rectangle((vx-l,y,vx+l,y+e),6,fill=(74,46,28,255)); D.rounded_rectangle((vx-l,y,vx+l,y+e*0.35),4,fill=(116,76,46,255))
        for s in(-1,1): D.polygon([(vx+s*44,1480),(vx+s*52,1480),(vx+s*470,2160),(vx+s*424,2160)],fill=(92,98,112,255)); D.polygon([(vx+s*44,1480),(vx+s*47,1480),(vx+s*438,2160),(vx+s*424,2160)],fill=(172,180,194,255))
        d=d.resize((W,H),Image.LANCZOS); da=ar(d); da[...,3]*=np.clip((Y-742)/60,0,1); da[...,:3]*=(1.0 if not fungo else 0.8); t.alpha_composite(im_(da)); sv('f%d_chao'%n,t); f=cinza(ab('f8_frente'),0.2,(1.2,1.0,0.85) if not fungo else (1,0.8,1.3),1.0); sv('f%d_frente'%n,f)
def igreja_dentro():
    """nave da igreja: colunas, arcos, vitral com o sol e velas (tela inteira, 900x1600)"""
    cena(0,2,56,mundo=0.42,contra=200,chave=900); PD=mat('pd',0.7,0.1); M=mats(); LU=mat('lu',0.4,0,emite=2.6); VT=mat('vt',0.2,0.4,emite=1.1); o=[]
    parede=F().fn(lambda P:np.maximum(np.abs(P[...,1]-6)-0.3,-np.where(P[...,2]>9.2,np.hypot(P[...,0],P[...,2]-9.2)-1.75,np.maximum(np.abs(P[...,0])-1.75,5.6-P[...,2]))),(-6,5.5,-0.5),(6,6.5,16)).malha('pa',PD,lambda v:mistura(hx('d8ccb4'),hx('a8977c'),0.5+0.5*np.sin(np.floor(v[:,2]/0.6)*3.1+np.floor(v[:,0]/1.1+0.5*(np.floor(v[:,2]/0.6)%2))*5.7))*(1-0.25*((np.abs(v[:,2]/0.6-np.round(v[:,2]/0.6))<0.05)))[:,None],0.09,1); o.append(parede)
    def cv(v):
        x,z=v[:,0],v[:,2]-9.0; R=np.hypot(x,z); a=np.arctan2(z,x); k=np.floor(a/(2*np.pi)*16)%2; c=np.where((R<0.55)[:,None],hx('ffe48a'),np.where((R<1.15)[:,None],np.where((k>0)[:,None],hx('ffb63a'),hx('ff7d3a')),np.where((k>0)[:,None],hx('4aa0f0'),hx('3a5cc8')))); g=(np.abs(R-0.55)<0.04)|(np.abs(R-1.15)<0.04)|((np.abs(((a/(2*np.pi)*16)+0.5)%1-0.5)<0.035/np.maximum(R,0.2)*0.8)&(R>0.55)); c=np.where((v[:,2]<7.4)[:,None],np.where(((np.floor(x/0.58+0.5)+np.floor(v[:,2]/0.6))%2>0)[:,None],hx('c84a5a'),hx('7a3aa0')),c); g|=(v[:,2]<7.4)&((np.abs(x/0.58-np.round(x/0.58))<0.05)|(np.abs(v[:,2]/0.6-np.round(v[:,2]/0.6))<0.05)); return np.where(g[:,None],np.array(hx('3a2a26')),c)
    o.append(F().fn(lambda P:np.maximum(np.abs(P[...,1]-6.1)-0.08,np.where(P[...,2]>9.2,np.hypot(P[...,0],P[...,2]-9.2)-1.8,np.maximum(np.abs(P[...,0])-1.8,5.5-P[...,2]))),(-2,5.9,5.2),(2,6.3,11.4)).malha('vi',VT,cv,0.035,0))
    for s in(-1,1):
        for j,(y,x) in enumerate(((0.5,3.9),(3.4,3.35))):
            f=F(0.05).tb([(s*x,y,0),(s*x,y,8.0)],0.46-0.06*j,n=1).cx((s*x,y,0.25),(0.68,0.6,0.3),0.06).cx((s*x,y,8.1),(0.70,0.6,0.26),0.06); o.append(f.malha('co%d%d'%(s,j),PD,lambda v:mistura(hx('e6dcc6'),hx('b4a488'),0.5+0.5*np.sin(np.arctan2(v[:,1]-y,v[:,0]-s*x)*8)*0.6),0.06,1))
            b=F(0.0).cx((s*(x-0.05),y-0.62,5.9),(0.44,0.03,1.35),0.02); o.append(b.malha('ba%d%d'%(s,j),M['pano'],lambda v,yy=y:np.where((np.abs(v[:,2]-4.7)<0.1)[:,None],OURO,RUBRO),0.05,0)); o.append(F().fn(lambda P,c=(s*(x-0.05),y-0.68,6.1):sol(P,c,(0,-1,0),0.34,0.05,10),(s*x-0.6,y-0.9,5.6),(s*x+0.6,y-0.5,6.6)).malha('sb%d%d'%(s,j),M['ouro'],OURO,0.025))
            c=V(s*(x-0.95),y-0.3,0); o.append(F(0.02).tb([c,c+V(0,0,1.9)],0.05).tb([c+V(0,0,1.9),c+V(0,0,1.95)],0.20).el(c+V(0,0,0.05),(0.28,0.28,0.08)).malha('ca%d%d'%(s,j),M['ouro'],OURO*0.9,0.03)); o.append(F(0).tb([c+V(0,0,1.95),c+V(0,0,2.45)],0.10).malha('ve%d%d'%(s,j),M['pano'],CREME,0.025)); o.append(F(0).el(c+V(0,0,2.66),(0.07,0.07,0.16)).malha('fo%d%d'%(s,j),LU,np.array(hx('ffc85a')),0.02))
    for y,r in((0.5,3.9),(3.4,3.35)): o.append(F(0.03).tb([(r*math.cos(a),y,8.3+r*1.0*math.sin(a)) for a in np.linspace(0,math.pi,25)],0.36,n=1).malha('ar%.1f'%y,PD,mistura(hx('dccfb6'),hx('b0a084'),0.3),0.07,1))
    o.append(F(0).cx((0,3,-0.1),(6,6,0.1),0.02).malha('pi',PD,lambda v:np.where(((np.floor(v[:,0]/0.9)+np.floor(v[:,1]/0.9))%2>0)[:,None],hx('c9b897'),hx('8d7a62')),0.08,0)); o.append(F(0).cx((0,2.4,0.03),(1.05,4,0.05),0.02).malha('tp',M['pano'],lambda v:np.where((np.abs(np.abs(v[:,0])-0.92)<0.07)[:,None],OURO,RUBRO),0.05,0)); o.append(F(0.03).cx((0,5.0,0.75),(1.3,0.5,0.75),0.05).cx((0,5.0,1.55),(1.5,0.62,0.10),0.04).malha('al',PD,hx('efe6d4'),0.05,1))
    k=1.0; im,_,_=render(o,k,((-450,-1370),(450,230))); a=ar(im); Y,X=np.mgrid[0:1600,0:900]; bg=np.zeros_like(a); bg[...,:3]=np.array([40,30,34]); bg[...,3]=255; b=Image.fromarray(bg.astype(np.uint8),'RGBA'); b.alpha_composite(im_(a)); a=ar(b)
    # feixes de luz do vitral
    for dx,l in((-190,70),(0,95),(170,60)): u=np.clip((Y-430)/900,0,1); q=np.clip(1-np.abs(X-450-dx*u*1.7-dx*0.2)/(l*(0.6+1.3*u)),0,1)*np.clip((Y-430)/80,0,1)*np.clip((1330-Y)/420,0,1); a[...,:3]+=q[...,None]*np.array([64,52,26])
    v=np.clip(1.12-0.55*np.hypot((X-450)/520,(Y-800)/980)**2,0.45,1.1)[...,None]; a[...,:3]*=v; im_(a).convert('RGB').save(AR+'igreja_dentro.jpg',quality=90); print('ok igreja')
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
