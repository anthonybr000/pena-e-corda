from bicho import *
def auroque():
    cena(28,9,40,mundo=0.60,contra=300,chave=1080); PE=mat('pelo',0.6,0.12); CH=mat('chifre',0.3,0.5); CS=mat('casco',0.35,0.45); NA=mat('nariz',0.22,0.65)
    CL=np.array(hx('ece7de')); SO=np.array(hx('b9b0ac')); ES=np.array(hx('6a5d5c')); b=Bicho('auroque_branco',380)
    r=lambda v,f=8,a=0.05:a*np.sin(v[:,0]*f+0.7)*np.cos(v[:,1]*6+v[:,2]*5)
    # cupim alto, garupa baixa: a linha do lombo desce para trás
    f=F(0.45).el((-0.55,0,1.95),(0.80,0.66,0.86)).el((-0.50,0,2.62),(0.52,0.36,0.46)).el((0.30,0,1.78),(0.80,0.58,0.66)).el((0.98,0,1.80),(0.52,0.50,0.58)).tb([(-1.05,0,1.7),(-1.15,0,1.3)],[0.34,0.16],k=0.3)
    def cor(v): c=mistura(CL,SO,sst(2.15,2.95,v[:,2]+r(v))*0.75); return mistura(c,SO*0.93,sst(1.28,1.02,v[:,2]+r(v))*0.8)
    b.parte('corpo','',10,(0.15,0,1.8),[f.malha('corpo',PE,cor,0.036)])
    # pelo comprido em cima do cupim
    c=F(0.06)
    for i in range(9):
        x=-1.02+0.19*i; z=[2.66,2.86,2.99,3.04,3.00,2.88,2.70,2.52,2.40][i]
        c.tb([(x-0.04,0,z-0.20),(x+0.02,0,z+0.02),(x+0.20,0,z+0.16),(x+0.34,0,z+0.10)],[0.20,0.15,0.09,0.010])
    b.parte('crina','corpo',8,(-0.45,0,2.7),[c.malha('crina',PE,mistura(SO,ES,0.25),0.024)])
    t=F(0.05).tb([(1.42,0,2.10),(1.60,0,1.92),(1.62,0,1.50),(1.56,0,1.18)],[0.095,0.065,0.05,0.05])
    for a in(-0.07,0.0,0.07): t.tb([(1.56+a*0.3,0,1.26),(1.56+a,0,1.04),(1.55+a*1.5,0,0.80)],[0.07,0.09,0.010])
    b.parte('rabo','corpo',3,(1.42,0,2.10),[t.malha('rabo',PE,lambda v:mistura(ES,CL,sst(1.10,1.28,v[:,2])),0.02)])
    def perna(n,z,tras,y,longe):
        if tras: H=(0.98,y,1.42); f=F(0.16).el((0.98,y,1.55),(0.50,0.32,0.60),(0,8,0)).tb([(0.98,y,1.2),(0.92,y,0.92),(1.08,y,0.64)],[0.34,0.25,0.185]).tb([(1.08,y,0.64),(1.00,y,0.34),(0.99,y,0.20)],[0.185,0.145,0.165]); px=0.96
        else: H=(-0.56,y,1.40); f=F(0.16).el((-0.56,y,1.55),(0.44,0.30,0.66)).tb([(-0.56,y,1.2),(-0.55,y,0.90),(-0.56,y,0.64)],[0.33,0.225,0.185]).tb([(-0.56,y,0.64),(-0.56,y,0.36),(-0.57,y,0.20)],[0.185,0.145,0.165]); px=-0.60
        o=[f.malha('p'+n,PE,lambda v:mistura(SO*0.86,CL,sst(0.35,0.85,v[:,2]+0.03*np.sin(v[:,0]*24))),0.028)]
        for s in(-1,1): o.append(F(0.04).tb([(px+0.02,y+s*0.085,0.22),(px-0.04,y+s*0.095,0.12),(px-0.09,y+s*0.098,0.075)],[0.12,0.14,0.085]).malha('c'+n+str(s),CS,hx('33282b'),0.014))
        b.parte('perna_'+n,'corpo',z,H,o,sola=(px-0.05,y,0.0),longe=longe)
    perna('tt',4,True,0.36,True); perna('dt',5,False,0.38,True); perna('tf',11,True,-0.36,False); perna('df',12,False,-0.38,False)
    # cabeça larga e baixa, focinho quadrado
    f=F(0.26).tb([(-0.92,0,2.10),(-1.28,0,2.14),(-1.55,0,2.20)],[0.60,0.50,0.44]).el((-1.66,0,2.24),(0.46,0.46,0.46)).tb([(-1.74,0,2.16),(-2.10,0,1.86),(-2.28,0,1.70)],[0.40,0.335,0.30]).el((-2.32,0,1.66),(0.27,0.31,0.25),(0,-30,0))
    def corc(v): n=r(v); c=mistura(CL,SO,sst(2.42,2.70,v[:,2]+n)*0.5); return mistura(c,hx('fbf8f2'),sst(-1.98,-2.16,v[:,0]+n)*0.8)
    cab=[f.malha('cab',PE,corc,0.03)]
    na=F(0.05).el((-2.53,0,1.77),(0.135,0.27,0.19),(0,-28,0))
    for s in(-1,1): na.el((-2.66,s*0.13,1.80),(0.07,0.065,0.055),k=0.02,op='-')
    cab.append(na.malha('nar',NA,hx('5a474c'),0.014))
    # topete encaracolado
    t=F(0.06)
    for (x,y,z,dx,dy,dz) in [(-1.72,0,2.62,-.26,0,-.10),(-1.70,-.2,2.60,-.24,-.10,-.14),(-1.70,.2,2.60,-.24,.10,-.14),(-1.60,-.1,2.70,-.22,-.02,.0),(-1.60,.12,2.70,-.22,.04,.0),(-1.86,-.1,2.50,-.16,-.04,-.20),(-1.86,.1,2.50,-.16,.04,-.20)]: t.tb([(x,y,z),(x+dx*0.6,y+dy*0.6,z+0.06),(x+dx,y+dy,z+dz)],[0.16,0.13,0.012])
    cab.append(t.malha('topete',PE,mistura(SO,ES,0.18),0.02))
    # chifres largos: saem dos lados, abrem e viram para a frente e para cima
    def chifre(s):
        B=[(-1.62,s*0.30,2.52),(-1.68,s*0.66,2.62),(-1.92,s*0.98,2.72),(-2.32,s*1.02,2.90),(-2.60,s*0.82,3.22)]; P,Q=curva([V(*p) for p in B],[0.185,0.165,0.135,0.095,0.012],8); P=np.array(P); L=np.linspace(0,1,len(P))
        def ch(v): j=((v[:,None,:]-P[None])**2).sum(-1).argmin(1); return mistura(mistura(hx('8d7a68'),hx('f1e6cf'),sst(0.0,0.35,L[j])),hx('2c2426'),sst(0.74,0.86,L[j]))
        return F(0.01).tb(B,[0.185,0.165,0.135,0.095,0.012]).el(B[0],(0.21,0.14,0.21),k=0.05).malha('ch%d'%s,CH,ch,0.02)
    cab+=[chifre(1),chifre(-1)]
    pele=lambda v:np.tile(mistura(CL,SO,0.45),(len(v),1))
    for e in ['','brava','dor','pisca']: b.caras[e]=olho((-1.90,-0.375,2.28),(-0.58,-1,0.10),0.19,hx('b4401f'),pele,e,1,0.34,0.36)+olho((-1.90,0.375,2.28),(-0.58,1,0.10),0.19,hx('b4401f'),pele,e,-1,0.34,0.36)
    b.parte('cabeca','corpo',18,(-1.02,0,2.12),cab,some=((-1.02,0,2.12),(-1,0,0.02),-0.52,-0.06))
    b.parte('mandibula','cabeca',16,(-1.72,0,1.86),[F(0.10).tb([(-1.70,0,1.88),(-2.02,0,1.58),(-2.26,0,1.46)],[0.27,0.225,0.20]).malha('mand',PE,lambda v:mistura(CL,SO,0.35*np.ones(len(v))),0.02)])
    def orelha(s):
        r0=V(-1.50,s*0.40,2.36); d=V(0.40,s*0.85,-0.22); d/=np.linalg.norm(d); fr=V(-0.72,-0.6,0.25); fr-=d*(fr@d); fr/=np.linalg.norm(fr); u=np.cross(d,fr)
        f=F(0.03).fn(lambda P:(lambda q:np.maximum((np.sqrt(((q@d-0.26)/0.33)**2+((q@u)/(0.17*(1.1-0.45*np.clip(q@d/0.5,0,1))))**2+((q@fr)/0.07)**2)-1)*0.06,-((np.sqrt(((q@d-0.26)/0.26)**2+((q@u)/0.115)**2+((q@fr-0.07)/0.055)**2)-1)*0.055)))(P-r0),r0-0.7,r0+0.8)
        return f.malha('or%d'%s,PE,lambda v:np.where((((v-r0)@fr>-0.012)&(np.abs((v-r0)@u)<0.12)&((v-r0)@d>0.06))[:,None],np.array(hx('dcaaa0')),mistura(CL,SO,0.4)),0.014,3),r0
    o,p=orelha(1); b.parte('orelha_t','cabeca',15,p,[o]); o,p=orelha(-1); b.parte('orelha_f','cabeca',20,p,[o])
    b.pt=dict(olho=(-1.90,-0.38,2.28),boca=(-2.3,-0.1,1.5),topo=(-1.6,0,2.75),focinho=(-2.5,0,1.76)); b.gelo=[['corpo',(-0.6,-0.4,2.7)],['corpo',(0.2,-0.4,2.35)],['corpo',(0.95,-0.4,2.3)],['cabeca',(-1.6,-0.2,2.7)]]
    b.monta()
if __name__=='__main__': auroque()
