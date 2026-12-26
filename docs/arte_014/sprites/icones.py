import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from b3 import *
ART='/home/claude/wt/sprites/art/'
def salva(objs,nome,tam=160,uso=146):
    lo,hi=limites(objs,2); e=min(uso/(hi-lo)[0],uso/(hi-lo)[1])
    c=(lo+hi)/2; h=tam/e/2; im,_,_=render(objs,e*2,(c-h,c+h)); im=im.resize((tam*2,tam*2),Image.LANCZOS)
    im=contorno(im,3.6).resize((tam,tam),Image.LANCZOS); im.save(ART+nome+'.png'); print(nome)
quais=sys.argv[1:]
def quer(n): return not quais or n in quais
COURO=hx('a8683a'); ESC=hx('7a4626'); OURO=hx('f2b530')
if quer('bolsa'):
    cena(14,14,64); M=mat('c',0.5,0.3); G=mat('g',0.28,0.5,0.55)
    o=[]
    o.append(F(0.25).el((0,0,0.95),(1.15,0.55,0.85)).el((0,0,0.55),(1.25,0.62,0.6)).malha('saco',M,ESC and hx('9a5c32'),0.03))
    # aba na frente, com a borda costurada
    aba=F(0.12).fn(lambda P:np.maximum(np.linalg.norm((P-V(0,-0.05,0.95))/V(1.22,0.72,0.95),axis=-1)*0.8-0.8,np.maximum(0.62+0.42*(P[...,0]/1.2)**2-P[...,2],P[...,1]-0.15)),(-1.3,-0.9,0.4),(1.3,0.2,2.0))
    def cab(v):
        b=np.abs(v[:,2]-(0.76+0.42*(v[:,0]/1.2)**2)); d=(np.sin(v[:,0]*23+1.57)>-0.2)
        c=np.tile(np.array(hx('c17a44')),(len(v),1)); m=(b<0.03)&d&(v[:,1]<-0.1); c[m]=hx('f6dfae'); return c
    o.append(aba.malha('aba',M,cab,0.014,3))
    o.append(F(0.05).tb([(-1.05,0,1.2),(-1.0,0.05,2.0),(-0.4,0.1,2.45),(0.4,0.1,2.45),(1.0,0.05,2.0),(1.05,0,1.2)],0.105,achata=((0,1,0),0.6)).malha('alca',M,hx('7a4626'),0.025))
    o.append(F(0.03).cx((0,-0.78,0.72),(0.26,0.07,0.24),0.07).cx((0,-0.8,0.72),(0.13,0.2,0.11),0.04,op='-').malha('fivela',G,OURO,0.014))
    o.append(F(0.03).cx((0,-0.74,0.62),(0.12,0.05,0.34),0.05).malha('tira',M,hx('6a3a20'),0.014))
    salva(o,'ui_bolsa')
if quer('fisico'):
    cena(0,0,64); M=mat('c',0.45,0.35); E_=mat('e',0.35,0.4,emite=0.25)
    o=[]
    # estrela do impacto
    def est(P,n=9,r1=1.55,r2=0.98):
        x,z=P[...,0],P[...,2]; a=np.arctan2(z,x); r=np.hypot(x,z); f=np.abs(((a*n/(2*math.pi)+0.25)%1)*2-1)
        R=r2+(r1-r2)*f**1.3*(1+0.13*np.sin(a*3+1)); return np.maximum((r-R)*0.6,np.abs(P[...,1]-0.7)-0.12)
    o.append(F(0.04).fn(est,(-1.9,0.4,-1.9),(1.9,1.0,1.9)).malha('est',E_,lambda v:mistura(hx('fff0a0'),hx('ff9a1f'),sst(0.5,1.35,np.hypot(v[:,0],v[:,2]))),0.03,3))
    # punho enluvado vindo de frente, em três quartos
    L=hx('b5713f'); f=F(0.07)
    f.el((0.05,0,-0.02),(0.72,0.55,0.62))
    for i in range(4):
        x=-0.52+0.35*i; f.tb([(x,-0.32,0.42-0.03*abs(i-1.2)),(x,-0.66,0.30),(x,-0.70,-0.04),(x,-0.42,-0.2)],[0.185,0.2,0.185,0.17],k=0.03)
    o.append(f.malha('punho',M,L,0.022))
    o.append(F(0.06).tb([(0.78,-0.35,-0.1),(0.5,-0.72,-0.3),(-0.08,-0.82,-0.32)],[0.2,0.2,0.175]).malha('polegar',M,hx('a96537'),0.022))
    o.append(F(0.05).cx((0.12,0.05,-0.82),(0.52,0.42,0.22),0.14).malha('punh',M,hx('6e4024'),0.025))
    o.append(F(0.05).cx((0.12,0.03,-0.66),(0.57,0.47,0.07),0.06).malha('aro',mat('g',0.28,0.5,0.5),OURO,0.02))
    for i in range(4):
        x=-0.52+0.35*i; o.append(F(0.02).el((x,-0.62,0.38),(0.11,0.11,0.11)).malha('r%d'%i,mat('g2',0.25,0.5,0.6),hx('dfe5f2'),0.014))
    salva(o,'ui_fisico')
if quer('magico'):
    cena(0,0,64); M=mat('c',0.25,0.6,emite=0.32); E_=mat('e',0.3,0.5,emite=0.75)
    o=[]
    # redemoinho: duas caudas de luz em volta de um cristal de quatro pontas
    def braco(a0,cor1,cor2,nome):
        ps=[];rs=[]
        for i in range(12):
            t=i/11; a=a0+t*3.9; r=0.42+1.06*t**0.8; ps.append((math.cos(a)*r,0.25-0.1*t,math.sin(a)*r)); rs.append(0.08+0.24*math.sin(math.pi*min(1,t*1.02))**0.9*(1-0.35*t))
        A=np.array(ps); o.append(F(0.08).tb(ps,rs,n=3).malha(nome,M,lambda v:mistura(cor1,cor2,sst(0.4,1.5,np.hypot(v[:,0],v[:,2]))),0.025))
    braco(0.6,hx('d9a6ff'),hx('7b3ff2'),'b1'); braco(0.6+math.pi,hx('b9b0ff'),hx('4f46e8'),'b2')
    def dia(P,R=1.0,e=0.62):
        q=np.abs(P-V(0,-0.35,0))/V(0.62,0.34,1.0); return ((q**e).sum(-1)**(1/e)-0.98)*0.3
    o.append(F(0.02).fn(dia,(-0.75,-0.8,-1.15),(0.75,0.1,1.15)).malha('cristal',E_,lambda v:mistura(hx('ffffff'),hx('f2b8ff'),sst(0.1,0.7,np.hypot(v[:,0],v[:,2]))),0.016,3))
    for p,r in [((-1.02,-0.2,0.92),0.10),((1.08,-0.2,-0.86),0.14),((0.98,-0.2,1.02),0.09)]: o.append(F().el(p,r).malha('p',E_,hx('f4d8ff'),0.015))
    salva(o,'ui_magico')
def pata(o,M,cor,cor2,y=0,s=1.0,cz=0.0,garras=False,GM=None):
    o.append(F(0.22).el((0,y,-0.42*s+cz),(0.66*s,0.3,0.44*s)).el((-0.36*s,y,-0.62*s+cz),(0.33*s,0.28,0.28*s)).el((0.36*s,y,-0.62*s+cz),(0.33*s,0.28,0.28*s)).malha('alm',M,lambda v:mistura(cor2,cor,sst(-0.9*s+cz,-0.1*s+cz,v[:,2])),0.02))
    for x,z,r in [(-0.86,0.18,24),(-0.33,0.64,8),(0.33,0.64,-8),(0.86,0.18,-24)]:
        o.append(F().el((x*s,y,z*s+cz),(0.25*s,0.26,0.34*s),(0,-r,0)).malha('d',M,cor,0.018))
        if garras:
            a=math.radians(-r); d=V(-math.sin(a)*-1,0,math.cos(a)); d=V(math.sin(math.radians(-r)),0,math.cos(math.radians(r)))
            b=V(x*s,y-0.12,z*s+cz)+d*0.28*s; o.append(F().tb([b,b+d*0.22*s+V(0,-0.05,0),b+d*0.5*s+V(0.03,0,0)],[0.13*s,0.1*s,0.012]).malha('g',GM,hx('fff8e8'),0.012))
if quer('ofensiva'):
    cena(0,4,64); M=mat('c',0.4,0.45); GM=mat('g',0.25,0.6)
    o=[]
    # três rasgos de garra por trás
    R=mat('r',0.35,0.45,emite=0.35)
    pata(o,M,hx('ff6a4a'),hx('d32f2f'),0,1.0,-0.05,True,GM)
    salva(o,'ui_post_ofensiva')
if quer('defensiva'):
    cena(0,4,64); M=mat('c',0.4,0.45); G=mat('g',0.3,0.5,0.5)
    def esc(k,y0,e):
        def f(P):
            x,z=P[...,0]/k,P[...,2]/k
            # escudo: topo reto com bico, lados que fecham em ponta
            w=np.where(z>0.1,1.12+0.05*np.sin(np.clip((z-0.1)/1.1,0,1)*3.14),1.12*np.sqrt(np.clip(1-((0.1-np.minimum(z,0.1))/1.55)**2.1,0,1)))
            d=np.maximum(np.abs(x)-w,z-(1.12+0.12*np.cos(np.clip(x,-1.2,1.2)*2.6)))
            curv=0.22*(x**2)*0.6
            return np.maximum(d*0.62,np.abs(P[...,1]-y0-curv)-e)
        return f
    o=[F(0.08).fn(esc(1.0,0.35,0.16),(-1.3,-0.1,-1.6),(1.3,0.9,1.35)).malha('aro',G,hx('c9d6ea'),0.02,14)]
    o.append(F(0.08).fn(esc(0.82,0.22,0.14),(-1.1,-0.2,-1.35),(1.1,0.7,1.1)).malha('campo',M,lambda v:mistura(hx('1f59c9'),hx('56a4ff'),sst(-1.1,0.9,v[:,2])),0.02,14))
    pata(o,M,hx('fff4dc'),hx('f0d6a8'),0.0,0.62,0.02)
    salva(o,'ui_post_defensiva')
if quer('elemental'):
    cena(0,4,64); M=mat('c',0.35,0.5,emite=0.12); E_=mat('e',0.25,0.6,emite=0.3)
    o=[]
    o.append(F(0.22).el((0,0,-0.6),(0.7,0.3,0.46)).el((-0.38,0,-0.82),(0.35,0.28,0.29)).el((0.38,0,-0.82),(0.35,0.28,0.29)).malha('alm',M,lambda v:mistura(hx('7a5cf0'),hx('b59bff'),sst(-1.1,-0.2,v[:,2])),0.02))
    # dedos = fogo, gelo e raio
    fogo=F(0.10).tb([(-0.88,0,-0.02),(-0.93,0,0.25),(-0.80,0,0.58),(-0.93,0,1.0)],[0.24,0.31,0.17,0.015]).tb([(-1.02,0,0.1),(-1.22,0,0.42),(-1.17,0,0.70)],[0.16,0.11,0.012]).tb([(-0.72,0,0.1),(-0.55,0,0.36),(-0.62,0,0.56)],[0.15,0.09,0.012])
    o.append(fogo.malha('fogo',E_,lambda v:mistura(hx('ff8a1f'),hx('ff4a1a'),sst(0.1,0.85,v[:,2])),0.018,4))
    o.append(F(0.06).tb([(-0.88,-0.22,0.02),(-0.92,-0.24,0.2),(-0.86,-0.18,0.46)],[0.13,0.16,0.015]).malha('fogo2',E_,hx('ffe25a'),0.015,3))
    def gelo(P,c=V(0,0,0.62)):
        q=np.abs(P-c); x,y,z=q[...,0],q[...,1],q[...,2]
        h=np.maximum(np.maximum(x*0.866+y*0.5,y)-0.27, (x*0.75+y*0.4)+z*0.62-0.46); return h
    o.append(F(0.02).fn(gelo,(-0.5,-0.5,-0.2),(0.5,0.5,1.5)).malha('gelo',E_,lambda v:mistura(hx('5fc4ff'),hx('eafcff'),sst(0.2,1.2,v[:,2]+0.5*v[:,0])),0.016,1))
    poly=np.array([(0.10,0.62),(-0.26,-0.06),(-0.02,-0.02),(-0.16,-0.56),(0.30,0.14),(0.05,0.12),(0.34,0.62)])*0.98
    ca,sa=math.cos(-0.30),math.sin(-0.30); poly=np.c_[poly[:,0]*ca-poly[:,1]*sa+0.90,poly[:,0]*sa+poly[:,1]*ca+0.30]
    def raio(P):
        x=np.stack([P[...,0],P[...,2]],-1); d=np.full(x.shape[:-1],1e9); s=np.ones(x.shape[:-1])
        for i in range(len(poly)):
            a=poly[i]; b=poly[i-1]; e=b-a; w=x-a; t=np.clip((w@e)/(e@e),0,1); d=np.minimum(d,((w-t[...,None]*e)**2).sum(-1))
            c1=x[...,1]>=a[1]; c2=x[...,1]<b[1]; c3=e[0]*w[...,1]>e[1]*w[...,0]; al=(c1&c2&c3)|(~c1&~c2&~c3); s=np.where(al,-s,s)
        return np.maximum(s*np.sqrt(d)-0.05,np.abs(P[...,1])-0.17)
    o.append(F(0.05).fn(raio,(0.3,-0.3,-0.5),(1.5,0.3,1.05)).malha('raio',E_,lambda v:mistura(hx('ffc61a'),hx('fff27a'),sst(-0.2,0.9,v[:,2])),0.018,3))
    salva(o,'ui_post_elemental')
