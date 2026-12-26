# fx_geada.png: mapa da geada que fecha as bordas da tela. R = instante (0..1) em que o ponto congela; G = brilho do desenho; A cheio
import numpy as np, math, random
from PIL import Image, ImageFilter
W,H=450,975; R=random.Random(7)
T=np.full((H,W),9.0,np.float32); B=np.zeros((H,W),np.float32)
def seg(p,q,t0,v,lw,br):
    # traço com tempo crescente ao longo do comprimento
    x0=int(max(0,min(p[0],q[0])-lw-46)); x1=int(min(W,max(p[0],q[0])+lw+47)); y0=int(max(0,min(p[1],q[1])-lw-46)); y1=int(min(H,max(p[1],q[1])+lw+47))
    if x1<=x0 or y1<=y0: return
    y,x=np.mgrid[y0:y1,x0:x1].astype(np.float32); dx,dy=q[0]-p[0],q[1]-p[1]; L=math.hypot(dx,dy)+1e-6
    f=np.clip(((x-p[0])*dx+(y-p[1])*dy)/L/L,0,1); d=np.hypot(x-p[0]-dx*f,y-p[1]-dy*f)
    larg=lw*(1-.75*f)
    t=t0+f*L/v+np.maximum(d-larg,0)*.024
    T[y0:y1,x0:x1]=np.minimum(T[y0:y1,x0:x1],t)
    b=br*np.exp(-(np.maximum(d-larg*.5,0)/1.1)**2)
    B[y0:y1,x0:x1]=np.maximum(B[y0:y1,x0:x1],b)
def cristal(p,a,L,t0,lw,niv):
    v=170.0; q=(p[0]+math.cos(a)*L,p[1]+math.sin(a)*L); seg(p,q,t0,v,lw,[1,.8,.6][niv])
    if niv<2:
        n=int(L/ (13 if niv==0 else 8)); 
        for i in range(1,n):
            f=i/n; pp=(p[0]+(q[0]-p[0])*f,p[1]+(q[1]-p[1])*f); l=L*(.52 if niv==0 else .42)*(1-f)**.8*R.uniform(.75,1.1)
            for s in (-1,1):
                if l>5: cristal(pp,a+s*math.pi/3,l,t0+f*L/v,lw*.6,niv+1)
bordas=[]
def lado(n,fn):
    for i in range(n): bordas.append(fn((i+R.uniform(.2,.8))/n))
lado(9,lambda f:(f*W,-4,math.pi/2)); lado(9,lambda f:(f*W,H+4,-math.pi/2)); lado(17,lambda f:(-4,f*H,0)); lado(17,lambda f:(W+4,f*H,math.pi))
for x,y,a in bordas:
    canto=max(0,1-min(math.hypot(x-cx,y-cy) for cx in(0,W) for cy in(0,H))/230)
    cristal((x,y),a+R.uniform(-.55,.55),R.uniform(62,104)*(1+.75*canto),R.uniform(0,.30),2.6,0)
# neblina gelada perto da borda, fecha entre os cristais
y,x=np.mgrid[0:H,0:W].astype(np.float32); d=np.minimum(np.minimum(x,W-1-x),np.minimum(y,H-1-y))
r=np.random.RandomState(2); n=np.zeros((H,W),np.float32)
for f,a in [(9,1),(20,.5),(44,.25)]:
    n+=np.asarray(Image.fromarray(r.rand(int(f*2.2),f).astype(np.float32),'F').resize((W,H),Image.BICUBIC))*a
n/=1.75; T=np.minimum(T,.12+d*.0125+n*.55)
T=np.clip(T/1.35,0,1); T=np.where(d>150,1.0,T)
B=np.clip(B*.85+(1-np.clip(d/60,0,1))**2*.35+ (n-.5)*.15,0,1)
out=np.stack([T,B,np.zeros_like(T)],-1); Image.fromarray((out*255).astype(np.uint8),'RGB').save('/home/claude/wt/efeitos/art/fx_geada.png',optimize=True)
fs=[]
for k in (.25,.5,.75,.98):
    a=np.clip((k-T)/.06,0,1)*(.35+.65*B); c=np.array([.12,.12,.25])*(1-a[...,None])+np.array([.85,.95,1])*a[...,None]; fs.append((np.clip(c,0,1)*255).astype(np.uint8))
Image.fromarray(np.concatenate(fs,1)).save('v.png')
