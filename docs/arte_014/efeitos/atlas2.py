# Metade de baixo do fx_atlas.png (0.14): brasa, chamas, orbe, floco, gota, lasca, garra, dentes, pata, lobo, asa, selo, casa, risco
import numpy as np, math, random
from PIL import Image, ImageDraw, ImageFilter
A='/home/claude/wt/efeitos/art/fx_atlas.png'
S=4
def novo(w,h): return Image.new('RGBA',(w*S,h*S),(0,0,0,0))
def fim(im): 
    w,h=im.size
    # reduz com alfa pré-multiplicado
    a=np.asarray(im).astype(np.float32)/255; a[...,:3]*=a[...,3:]
    ch=[np.asarray(Image.fromarray(a[...,i],'F').resize((w//S,h//S),Image.LANCZOS)) for i in range(4)]
    a=np.clip(np.stack(ch,-1),0,1); al=np.maximum(a[...,3:],1e-4); a[...,:3]=np.clip(a[...,:3]/al,0,1)
    return Image.fromarray((a*255+.5).astype(np.uint8),'RGBA')
def fromnp(a): return Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8),'RGBA')
def noise(w,h,f,seed,oct=4):
    r=np.random.RandomState(seed); out=np.zeros((h,w),np.float32); amp=1; tot=0
    for o in range(oct):
        n=f*2**o
        g=r.rand(n+1,n+1).astype(np.float32); g[-1]=g[0]; g[:,-1]=g[:,0]
        im=Image.fromarray(g,'F').resize((w,h),Image.BICUBIC); out+=np.asarray(im)*amp; tot+=amp; amp*=.5
    return out/tot
def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def grid(w,h):
    y,x=np.mgrid[0:h*S,0:w*S].astype(np.float32); return x/S,y/S

def brasa():
    w=h=128; x,y=grid(w,h); cx,cy=64,66
    dx,dy=x-cx,y-cy; ang=np.arctan2(dy,dx); r=np.hypot(dx,dy)
    # contorno facetado
    R=random.Random(5); n=9; pts=[]
    for i in range(n):
        a=2*math.pi*i/n+R.uniform(-.18,.18); rr=R.uniform(38,49); pts.append((cx+math.cos(a)*rr,cy+math.sin(a)*rr*.92))
    m=Image.new('L',(w*S,h*S),0); ImageDraw.Draw(m).polygon([(p[0]*S,p[1]*S) for p in pts],fill=255)
    m=m.filter(ImageFilter.GaussianBlur(3)); m=np.asarray(m)/255.; m=smooth(.45,.6,m)
    # celulas de Voronoi: trincas acesas
    P=[(cx+R.uniform(-44,44),cy+R.uniform(-42,42)) for _ in range(9)]
    d=np.stack([np.hypot(x-p[0],y-p[1]) for p in P],0); ds=np.sort(d,0); e=ds[1]-ds[0]; idx=np.argmin(d,0)
    rach=1-smooth(1.0,7.5,e)
    miolo=1-smooth(6,46,r)
    tone=np.array([.17,.26,.13,.22,.30,.15,.24,.19,.27])[idx]+ (noise(w*S,h*S,16,3)-.5)*.10
    luz=(-dx*.5-dy*.8)/50
    tone=tone*(1+.35*luz)
    col=np.zeros((h*S,w*S,4),np.float32)
    c0=np.stack([tone*1.15,tone*.62,tone*.55],-1)
    q=np.clip(rach*(.75+.5*miolo)+.35*miolo**2,0,1)[...,None]
    quente=np.where(q<.5,(np.array([.95,.25,.03])*(q*2)+c0*(1-q*2)),(np.array([.95,.25,.03])*(2-2*q)+np.array([1,.86,.42])*(2*q-1)))
    col[...,:3]=quente; col[...,3]=m
    # halo quente em volta
    halo=(1-smooth(30,63,r))*.55
    a=np.maximum(m,halo*(1-m)); hc=np.array([1,.36,.06])
    rgb=col[...,:3]*m[...,None]+hc*(1-m[...,None])
    return fim(fromnp(np.dstack([rgb,a])))

def chama(k):
    w=h=128; x,y=grid(w,h); W,H=w*S,h*S
    p=(y/128); u=1-p                      # u=0 base,1 topo
    n1=noise(W,H,3,11,4); n1=np.roll(n1,int(H*k/4),0); n2=noise(W,H,6,23,3); n2=np.roll(n2,int(H*k/2)%H,0)
    n=n1*.6+n2*.4
    # lingua principal que balança e duas laterais
    sw=math.sin(k*math.pi/2); f=np.zeros_like(x)
    for (cx,larg,alt,fase) in [(64,30,.88,0),(40,19,.60,1.7),(89,18,.55,3.1)]:
        ax=cx+ (np.sin(u*4.2+fase+k*math.pi/2)*13*u + (n-.5)*44*u)
        al=alt*(1+.08*math.sin(k*math.pi/2+fase))
        v=u/al
        lw=larg*np.clip(1-v,0,1)**.75*(1+.55*np.clip(.28-np.abs(v-.22),0,1))
        g=1-np.abs(x-ax)/np.maximum(lw,.01); g=np.where(v<1,g,-1)
        f=np.maximum(f,g*(1-.12*v))
    base=1-smooth(.0,.10,.10-u) 
    f=f*smooth(-.01,.10,u+.02)
    f=f+ (n-.5)*.25*(f>0)
    a=smooth(.02,.16,f)
    c0=np.array([.90,.16,.02]);c1=np.array([1,.52,.08]);c2=np.array([1,.93,.55])
    t1=smooth(.10,.40,f)[...,None]; t2=smooth(.42,.80,f-.25*u)[...,None]
    c=c0*(1-t1)+c1*t1; c=c*(1-t2)+c2*t2
    return fim(fromnp(np.dstack([c,a*(1-.25*u)])))

def raio_pts(R,a,b,j,n=7):
    pts=[a]
    for i in range(1,n):
        f=i/n; px=a[0]+(b[0]-a[0])*f; py=a[1]+(b[1]-a[1])*f; L=math.hypot(b[0]-a[0],b[1]-a[1]); nx,ny=-(b[1]-a[1])/L,(b[0]-a[0])/L
        q=R.uniform(-j,j)*math.sin(f*math.pi); pts.append((px+nx*q,py+ny*q))
    return pts+[b]
def orbe():
    w=h=128; x,y=grid(w,h); r=np.hypot(x-64,y-64)
    base=np.zeros((h*S,w*S,4),np.float32)
    halo=np.exp(-(r/30)**2)*.65
    casca=np.exp(-((r-27)/3.0)**2)*.8
    nuc=np.exp(-(r/11)**2)
    im=Image.new('L',(w*S,h*S),0); d=ImageDraw.Draw(im); R=random.Random(4)
    for i in range(6):
        a0=2*math.pi*i/6+R.uniform(-.3,.3); a1=a0+R.uniform(-.5,.5); r1=R.uniform(26,44)
        ps=raio_pts(R,(64+5*math.cos(a0),64+5*math.sin(a0)),(64+r1*math.cos(a1),64+r1*math.sin(a1)),7,5)
        d.line([(p[0]*S,p[1]*S) for p in ps],fill=255,width=int(1.9*S),joint='curve')
    g=np.asarray(im.filter(ImageFilter.GaussianBlur(1.2*S/2)))/255.; g2=np.asarray(im.filter(ImageFilter.GaussianBlur(5*S/2)))/255.
    a=np.clip(halo*(1-smooth(48,63,r))+casca+nuc+g+g2*.8,0,1)
    br=np.clip(nuc*1.2+g+casca*.35,0,1)[...,None]
    c=np.array([1,.80,.20])*(1-br)+np.array([1,1,.93])*br
    return fim(fromnp(np.dstack([c,a])))

def floco():
    w=h=128; im=Image.new('L',(w*S,h*S),0); d=ImageDraw.Draw(im); c=64
    def ln(p,q,l): d.line([(p[0]*S,p[1]*S),(q[0]*S,q[1]*S)],fill=255,width=int(l*S)); 
    for i in range(6):
        a=math.pi/6+i*math.pi/3; u=(math.cos(a),math.sin(a)); 
        ln((c,c),(c+u[0]*52,c+u[1]*52),5)
        for (rr,l) in [(18,13),(31,15),(43,9)]:
            p=(c+u[0]*rr,c+u[1]*rr)
            for s in (-1,1):
                b=a+s*math.pi/3.2; ln(p,(p[0]+math.cos(b)*l,p[1]+math.sin(b)*l),3.6)
    hx=[(c+math.cos(i*math.pi/3)*11,c+math.sin(i*math.pi/3)*11) for i in range(7)]
    d.polygon([(p[0]*S,p[1]*S) for p in hx],fill=255)
    m=np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)))/255.; g=np.asarray(im.filter(ImageFilter.GaussianBlur(5*S)))/255.
    a=np.clip(m+g*.55,0,1); return fim(fromnp(np.dstack([np.ones_like(a)]*3+[a])))

def gota():
    w=h=128; x,y=grid(w,h)
    # gota deitada: a ponta (cauda) para a esquerda, a cabeça para a direita (voa para a direita)
    cx,cy,R=84,64,24
    d1=np.hypot(x-cx,y-cy)-R
    u=np.clip((cx-x)/72,0,1); lw=R*(1-u)**1.35
    d2=np.where((x<cx)&(x>12),np.abs(y-cy)-lw,99)
    d=np.minimum(d1,d2); m=1-smooth(-.6,.9,d)
    prof=np.clip(-d/R,0,1)
    borda=1-smooth(0,.30,prof)
    br=np.exp(-(((x-92)/6)**2+((y-54)/5)**2)); br2=np.exp(-(((x-76)/14)**2+((y-78)/3.4)**2))*.6
    c0=np.array([.30,.66,.98]); c1=np.array([.80,.96,1.])
    c=c0*(1-borda[...,None])+c1*borda[...,None]; k=np.clip(br+br2,0,1)[...,None]; c=c*(1-k)+k
    a=m*(.72+.28*borda+.28*k[...,0])
    halo=(1-smooth(0,14,d))*.30*(1-m); aa=a+halo
    c=c*m[...,None]+np.array([.55,.86,1.])*(1-m[...,None])
    return fim(fromnp(np.dstack([c,aa])))

def poly(d,pts,fill): d.polygon([(p[0]*S,p[1]*S) for p in pts],fill=fill)
def lasca():
    w,h=256,128; im=novo(w,h); d=ImageDraw.Draw(im)
    # lança de gelo: ponta para a direita, com facetas
    top=[(10,62),(40,34),(120,24),(206,44),(250,66)]; bot=[(250,66),(196,92),(104,104),(34,90),(10,62)]
    espinha=[(10,62),(60,58),(140,60),(214,62),(250,66)]
    def c(v,a=235): return tuple(int(k) for k in v)+(a,)
    f=[([top[0],top[1],espinha[1]],(205,236,255)),([top[1],top[2],espinha[2],espinha[1]],(238,250,255)),([top[2],top[3],espinha[3],espinha[2]],(190,228,252)),([top[3],top[4],espinha[3]],(250,254,255)),
       ([bot[4],espinha[1],bot[3]],(120,184,236)),([espinha[1],espinha[2],bot[2],bot[3]],(146,204,246)),([espinha[2],espinha[3],bot[1],bot[2]],(96,164,224)),([espinha[3],bot[0],bot[1]],(160,214,250))]
    for p,cc in f: poly(d,p,c(cc))
    ov=novo(w,h); o=ImageDraw.Draw(ov)
    o.line([(p[0]*S,p[1]*S) for p in top+bot],fill=(255,255,255,255),width=3*S,joint='curve')
    o.line([(p[0]*S,p[1]*S) for p in espinha],fill=(255,255,255,200),width=2*S,joint='curve')
    poly(o,[(56,42),(116,33),(110,42),(60,50)],(255,255,255,190)); poly(o,[(150,36),(186,44),(184,50),(148,44)],(255,255,255,150))
    im.alpha_composite(ov); return fim(im)

def garra():
    w=h=256; im=Image.new('L',(w*S,h*S),0); d=ImageDraw.Draw(im)
    for i,(ox,esc) in enumerate([(-58,.82),(0,1.0),(56,.80)]):
        # foice: larga no meio, afiada nas pontas
        L=[];Rr=[]; n=40
        for k in range(n+1):
            f=k/n; t=f*2-1
            px=128+ox*.95+ t*-46*esc + (1-t*t)*22; py=128+t*112*esc
            lw=15*esc*(math.sin(f*math.pi)**.8)*(1.25-.5*f)
            dx,dy=-46*esc-2*t*22,112*esc; Lh=math.hypot(dx,dy); nx,ny=-dy/Lh,dx/Lh
            L.append((px+nx*lw*.45,py+ny*lw*.45)); Rr.append((px-nx*lw,py-ny*lw))
        poly(d,L+Rr[::-1],255)
    m=np.asarray(im.filter(ImageFilter.GaussianBlur(1.5)))/255.; g=np.asarray(im.filter(ImageFilter.GaussianBlur(7*S)))/255.
    a=np.clip(m+g*.6,0,1); return fim(fromnp(np.dstack([np.ones_like(a)]*3+[a])))

def dentes():
    w,h=256,128; im=novo(w,h); d=ImageDraw.Draw(im)
    # arcada de cima: gengiva em arco e presas para baixo
    def arco(x): return 30-18*(1-((x-128)/118)**2)
    comp=[(20,26),(46,30),(74,64),(104,38),(128,34),(152,38),(182,64),(210,30),(236,26)]
    for i,(cx,l) in enumerate(comp):
        lw=17 if l>50 else 13; y0=arco(cx)+4
        inc=(128-cx)*.06
        pts=[(cx-lw,y0),(cx-lw*.55+inc*.5,y0+l*.55),(cx+inc,y0+l),(cx+lw*.62+inc*.5,y0+l*.5),(cx+lw,y0)]
        poly(d,pts,(238,246,255,255)); poly(d,[(cx+lw*.1,y0),(cx+inc,y0+l),(cx+lw*.62+inc*.5,y0+l*.5),(cx+lw,y0)],(176,200,232,255))
    up=[(x,arco(x)-10) for x in range(4,253,8)]; lo=[(x,arco(x)+7) for x in range(252,3,-8)]
    poly(d,up+lo,(214,230,250,255))
    a=np.asarray(im).astype(np.float32)/255; g=np.asarray(im.split()[3].filter(ImageFilter.GaussianBlur(5*S))).astype(np.float32)/255
    m=a[...,3]; aa=np.clip(m+g*.5*(1-m),0,1); rgb=a[...,:3]*m[...,None]+np.array([.72,.86,1.])*(1-m[...,None])
    return fim(fromnp(np.dstack([rgb,aa])))

def pata():
    w=h=128; im=Image.new('L',(w*S,h*S),0); d=ImageDraw.Draw(im)
    def el(cx,cy,rx,ry,rot):
        pts=[]
        for i in range(48):
            a=2*math.pi*i/48; px,py=math.cos(a)*rx,math.sin(a)*ry; pts.append((cx+px*math.cos(rot)-py*math.sin(rot),cy+px*math.sin(rot)+py*math.cos(rot)))
        poly(d,pts,255)
    el(64,84,27,21,0); el(47,93,12,11,0.3); el(81,93,12,11,-.3)
    for cx,cy,r in [(28,58,-.45),(50,38,-.14),(78,38,.14),(100,58,.45)]:
        el(cx,cy,10.5,15.5,r)
        ux,uy=math.sin(r),-math.cos(r); poly(d,[(cx+ux*14-uy*5,cy+uy*14+ux*5),(cx+ux*29,cy+uy*29),(cx+ux*14+uy*5,cy+uy*14-ux*5)],255)
    m=np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)))/255.; g=np.asarray(im.filter(ImageFilter.GaussianBlur(5*S)))/255.
    a=np.clip(m+g*.5,0,1); return fim(fromnp(np.dstack([np.ones_like(a)]*3+[a])))

def lobo():
    # brasão: cabeça de lobo de frente dentro de um escudo aberto
    w=h=256; im=Image.new('L',(w*S,h*S),0); d=ImageDraw.Draw(im)
    def esp(p): return p+[(256-x,y) for x,y in p[::-1]]
    esc=esp([(128,8),(92,20),(52,26),(18,22),(20,84),(28,140),(50,188),(88,226),(128,250)])
    d.line([(p[0]*S,p[1]*S) for p in esc+[esc[0]]],fill=255,width=9*S,joint='curve')
    cab=esp([(128,86),(110,80),(96,72),(80,34),(64,82),(54,112),(42,136),(66,142),(60,160),(86,166),(104,196),(118,214),(128,218)])
    poly(d,cab,200)
    # planos escuros
    for p in [[(80,48),(74,84),(92,82)],[(86,122),(112,136),(108,146),(90,138)],[(128,190),(112,186),(118,202),(128,206)]]:
        poly(d,p,40); poly(d,[(256-x,y) for x,y in p],40)
    for p in [[(128,92),(110,86),(118,134),(128,172)]]: poly(d,p,255); poly(d,[(256-x,y) for x,y in p],255)
    for p in [[(62,112),(84,132),(100,170),(76,158),(82,150),(58,136)]]: poly(d,p,240); poly(d,[(256-x,y) for x,y in p],240)
    m=np.asarray(im.filter(ImageFilter.GaussianBlur(1.6)))/255.; g=np.asarray(im.filter(ImageFilter.GaussianBlur(7*S)))/255.
    a=np.clip(m+g*.45,0,1); return fim(fromnp(np.dstack([np.ones_like(a)]*3+[a])))

def asa():
    # asa aberta para a direita e para cima; a raiz fica em (20,196)
    w=h=256; im=novo(w,h)
    def pena(p,a,L,lw,v,cv=.30):
        im2=novo(w,h); d=ImageDraw.Draw(im2); n=26; A=[];B=[];M=[]; px,py=p
        for k in range(n+1):
            f=k/n; cur=a-cv*f*f
            if k: px+=math.cos(cur)*L/n; py+=math.sin(cur)*L/n
            l=lw*min(1,.35+f*3.0)**.7*max(0,1-f**4.5)**.6
            nx,ny=-math.sin(cur),math.cos(cur); A.append((px+nx*l,py+ny*l)); B.append((px-nx*l*.7,py-ny*l*.7)); M.append((px,py))
        c=int(255*v); poly(d,A+B[::-1],(c,c,c,255))
        c2=int(255*min(1,v*1.16)); poly(d,M+B[::-1],(c2,c2,c2,255))
        d.line([(q[0]*S,q[1]*S) for q in M],fill=(int(255*v*.70),)*3+(255,),width=int(1.5*S))
        d.line([(q[0]*S,q[1]*S) for q in A],fill=(int(255*v*.62),)*3+(210,),width=int(1.5*S))
        im.alpha_composite(im2)
    # braço: sobe da raiz até o punho e dobra
    def br(f): return (18+110*f, 226-112*math.sin(f*math.pi*.5)**1.1)
    N=9
    for i in range(N):      # remiges longas, do punho para dentro
        f=1-i/(N-1); pena(br(.42+.58*f), .52-1.42*f, 76+32*f**.8, 12.5, .62+.14*f)
    for i in range(9):
        f=1-i/8; pena(br(.10+.84*f), .52-1.25*f, 52+16*f, 11.5, .78+.08*f,.22)
    for i in range(9):
        f=1-i/8; pena(br(.03+.90*f), .46-1.15*f, 27+9*f, 10, .93,.15)
    return fim(im)

def selo():
    # carimbo quadrado: moldura dupla, cantos com ponta de flecha, borda gasta
    w=h=256; im=Image.new('L',(w*S,h*S),0); d=ImageDraw.Draw(im)
    def q(m,c): return [(m+c,m),(256-m-c,m),(256-m,m+c),(256-m,256-m-c),(256-m-c,256-m),(m+c,256-m),(m,256-m-c),(m,m+c)]
    p=q(22,26); d.line([(a*S,b*S) for a,b in p+[p[0],p[1]]],fill=255,width=12*S,joint='curve')
    p=q(42,22); d.line([(a*S,b*S) for a,b in p+[p[0],p[1]]],fill=190,width=4*S,joint='curve')
    for sx,sy in [(1,1),(-1,1),(1,-1),(-1,-1)]:
        def g(a,b): return (128+sx*a,128+sy*b)
        poly(d,[g(118,118),g(74,100),g(86,86),g(100,74)],255)
    a=np.asarray(im.filter(ImageFilter.GaussianBlur(1.5)))/255.
    n=noise(w*S,h*S,14,9,3); gasto=smooth(.30,.42,n); a=a*(.35+.65*gasto)
    g=np.asarray(im.filter(ImageFilter.GaussianBlur(6*S)))/255.; a=np.clip(a+g*.45,0,1)
    return fim(fromnp(np.dstack([np.ones_like(a)]*3+[a])))

def casa():
    w=h=128; x,y=grid(w,h); r=26; dx=np.abs(x-64)-(50-r); dy=np.abs(y-64)-(50-r)
    d=np.hypot(np.maximum(dx,0),np.maximum(dy,0))+np.minimum(np.maximum(dx,dy),0)-r
    dentro=1-smooth(-1,1,d); borda=np.exp(-(d/3.2)**2); halo=np.exp(-np.maximum(d,0)/5.0)*.35*(1-smooth(6,13,d))
    a=np.clip(dentro*(.34+.22*smooth(-40,0,d))+borda*.75+halo,0,1); return fim(fromnp(np.dstack([np.ones_like(a)]*3+[a])))

def risco():
    w,h=256,64; x,y=grid(w,h); f=x/256
    lw=5.5*np.clip(np.sin(np.clip(f,0,1)*math.pi),0,1)**.6; m=1-smooth(-.8,.8,np.abs(y-32)-lw)
    g=np.exp(-(np.abs(y-32)/9)**1.4)*np.sin(np.clip(f,0,1)*math.pi)**1.2*.45*(1-smooth(22,31,np.abs(y-32)))
    a=np.clip(m*(f>.004)+g,0,1); return fim(fromnp(np.dstack([np.ones_like(a)]*3+[a])))

if __name__=='__main__':
    base=Image.open(A).convert('RGBA').crop((0,0,1024,512)); out=Image.new('RGBA',(1024,1024),(0,0,0,0)); out.paste(base,(0,0))
    P={ 'asa':(0,512),'lobo':(256,512),'garra':(512,512),'selo':(768,512),'brasa':(0,768),'orbe':(640,768),'floco':(768,768),'gota':(896,768),'lasca':(0,896),'dentes':(256,896),'pata':(512,896),'casa':(640,896),'risco':(768,896)}
    for n,p in P.items(): out.paste(globals()[n](),p); print(n)
    for k in range(4): out.paste(chama(k),(128+128*k,768))
    out.save(A,optimize=True)
    v=Image.new('RGBA',out.size,(52,50,84,255)); v.alpha_composite(out); v.crop((0,512,1024,1024)).convert('RGB').save('/home/claude/tmp/ef/atlas_novo.png')
