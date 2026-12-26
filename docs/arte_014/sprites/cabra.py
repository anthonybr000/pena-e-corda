from bicho import *
def cabra():
    cena(28,9,40,mundo=0.66,contra=320,chave=1180); PE=mat('pelo',0.6,0.12); CH=mat('chifre',0.42,0.35); CS=mat('casco',0.35,0.45); NA=mat('nariz',0.25,0.6)
    CL=np.array(hx('e4ddd0')); CZ=np.array(hx('a2958a')); ES=np.array(hx('5d4d46')); BR=np.array(hx('fbf7ee')); b=Bicho('cabra',330)
    f=F(0.32).el((-0.42,0,1.55),(0.60,0.48,0.60)).el((0.15,0,1.52),(0.62,0.45,0.50)).el((0.68,0,1.60),(0.48,0.45,0.50))
    r=lambda v,f=11,a=0.05:a*np.sin(v[:,0]*f+0.7)*np.cos(v[:,1]*7+v[:,2]*5)
    def cor(v): c=mistura(CL,CZ,sst(1.80,2.06,v[:,2]+r(v))*0.75); c=mistura(c,ES,sst(2.07,2.13,v[:,2]+0.02*np.sin(v[:,0]*22))*0.55); return mistura(c,BR,sst(1.22,1.05,v[:,2]+r(v)))
    # pelagem longa na barriga e no peito
    k=F(0.06)
    for i in range(9):
        x=-0.78+0.19*i; l=0.30-0.02*abs(i-3); 
        for y in(-0.32,-0.12): k.tb([(x+0.06,y,1.24),(x,y-0.04,1.08),(x+0.03,y,1.10-l)],[0.13,0.11,0.010])
    f.p+=k.p; b.parte('corpo','',10,(0.10,0,1.5),[f.malha('corpo',PE,cor,0.028)])
    b.parte('rabo','corpo',3,(1.08,0,1.86),[F(0.05).tb([(1.04,0,1.84),(1.22,0,2.00),(1.30,0,2.16)],[0.10,0.10,0.012]).tb([(1.08,0,1.80),(1.26,0,1.88),(1.37,0,1.98)],[0.09,0.075,0.01]).malha('rabo',PE,lambda v:mistura(BR,CZ,sst(1.95,2.12,v[:,2])*0.6),0.018)])
    # crina curta no lombo
    c=F(0.05)
    for i in range(10): x=-0.72+0.17*i; z=2.02+0.05*math.sin(i*0.9)-0.02*i*0.4; c.tb([(x,0,z-0.12),(x+0.03,0,z+0.06),(x+0.15,0,z+0.19-0.006*i)],[0.13,0.085,0.008])
    b.parte('crina','corpo',8,(0.0,0,1.95),[c.malha('crina',PE,lambda v:mistura(ES,CZ,0.35*np.ones(len(v))),0.018)])
    def perna(n,z,tras,y,longe):
        if tras: H=(0.72,y,1.34); f=F(0.12).el((0.70,y,1.42),(0.36,0.24,0.42),(0,10,0)).tb([(0.70,y,1.2),(0.68,y,0.92),(0.84,y,0.66)],[0.27,0.19,0.13]).tb([(0.84,y,0.66),(0.77,y,0.34),(0.76,y,0.20)],[0.13,0.10,0.115]); px=0.74
        else: H=(-0.44,y,1.30); f=F(0.12).el((-0.44,y,1.36),(0.29,0.21,0.40)).tb([(-0.44,y,1.15),(-0.43,y,0.85),(-0.44,y,0.64)],[0.23,0.155,0.13]).tb([(-0.44,y,0.64),(-0.44,y,0.36),(-0.45,y,0.20)],[0.13,0.098,0.115]); px=-0.47
        o=[f.malha('p'+n,PE,lambda v:mistura(ES*0.95,CL,sst(0.52,0.74,v[:,2]+0.03*np.sin(v[:,0]*30))),0.022)]
        for s in(-1,1): o.append(F(0.03).tb([(px+0.01,y+s*0.06,0.20),(px-0.03,y+s*0.068,0.11),(px-0.07,y+s*0.070,0.06)],[0.085,0.10,0.06]).malha('c'+n+str(s),CS,hx('2e2428'),0.012))
        b.parte('perna_'+n,'corpo',z,H,o,sola=(px-0.04,y,0.0),longe=longe)
    perna('tt',4,True,0.27,True); perna('dt',5,False,0.27,True); perna('tf',11,True,-0.28,False); perna('df',12,False,-0.28,False)
    # pescoço grosso + cabeça
    f=F(0.20).tb([(-0.62,0,1.68),(-0.90,0,2.02),(-1.04,0,2.34)],[0.46,0.36,0.31]).el((-1.10,0,2.54),(0.40,0.36,0.37),(0,16,0)).tb([(-1.20,0,2.50),(-1.55,0,2.32),(-1.80,0,2.20)],[0.32,0.235,0.20]).el((-1.84,0,2.18),(0.18,0.185,0.15))
    def corc(v):
        n=r(v); c=mistura(CL,CZ,sst(2.62,2.84,v[:,2]+n)*0.8); fx=sst(0.115,0.07,np.abs((v[:,2]-2.44)-0.42*(v[:,0]+1.42)+0.0))*(v[:,0]<-1.36)*(np.abs(v[:,1])>0.12); c=mistura(c,ES,fx*0.7)
        c=mistura(c,BR,sst(-1.62,-1.80,v[:,0])*0.9); return mistura(c,CZ,sst(2.2,1.9,v[:,2])*(v[:,0]>-0.95)*0.0)
    cab=[f.malha('cab',PE,corc,0.024)]
    cab.append(F(0.03).el((-1.985,0,2.265),(0.075,0.115,0.062)).malha('nar',NA,hx('4a3336'),0.012))
    # franja e barbicha
    t=F(0.05).tb([(-1.22,0,2.90),(-1.42,0,2.92),(-1.50,0,2.78)],[0.13,0.10,0.01]).tb([(-1.18,-0.12,2.88),(-1.36,-0.18,2.90),(-1.44,-0.2,2.76)],[0.11,0.085,0.01]).tb([(-1.16,0.12,2.88),(-1.34,0.18,2.90),(-1.44,0.2,2.76)],[0.11,0.085,0.01]); cab.append(t.malha('franja',PE,mistura(CZ,ES,0.35),0.016))
    # chifres: arco grande para trás, com anéis
    def chifre(s):
        B=np.array([(-1.10,s*0.16,2.78),(-1.10,s*0.20,3.16),(-0.86,s*0.27,3.50),(-0.44,s*0.36,3.56),(-0.10,s*0.44,3.30),(0.02,s*0.48,2.98)]); R0=[0.165,0.158,0.135,0.105,0.066,0.012]
        P,Q=curva(list(B),R0,10); P=np.array(P); Q=np.array(Q); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; Q=Q*(1+0.13*np.clip(np.sin(L*36),-0.2,1)*(1-sst(1.45,1.9,L)))
        f=F(0.01).tb(list(P),list(Q),n=1,achata=((0,1,0),1.18))
        def ch(v): j=((v[:,None,:]-P[None])**2).sum(-1).argmin(1); a=np.clip(np.sin(L[j]*36),-1,1); return mistura(mistura(hx('6b4c38'),hx('8f6a4c'),0.5+0.5*a),hx('2f2322'),sst(1.2,1.95,L[j])*0.8)
        return f.malha('chif%d'%s,CH,ch,0.016,2)
    cab+=[chifre(-1),chifre(1)]
    pele=lambda v:np.tile(mistura(CL,CZ,0.35),(len(v),1))
    for e in ['','brava','dor','pisca']: b.caras[e]=olho((-1.34,-0.27,2.60),(-0.52,-1,0.10),0.19,hx('e0a02e'),pele,e,1,0.30,0.32,pup=0.34)+olho((-1.34,0.27,2.60),(-0.52,1,0.10),0.19,hx('e0a02e'),pele,e,-1,0.30,0.32,pup=0.34)
    b.parte('cabeca','corpo',18,(-0.64,0,1.76),cab,some=((-0.62,0,1.68),(-0.28,0,0.40),-0.38,0.08))
    m=F(0.07).tb([(-1.28,0,2.24),(-1.55,0,2.12),(-1.80,0,2.05)],[0.20,0.15,0.125])
    for y,l in((-0.05,0.42),(0.05,0.36),(0,0.50)): m.tb([(-1.70,y,2.02),(-1.74,y*1.2,1.86),(-1.66,y*1.3,2.02-l)],[0.10,0.085,0.010],k=0.05)
    b.parte('mandibula','cabeca',16,(-1.30,0,2.28),[m.malha('mand',PE,lambda v:mistura(BR,CZ,sst(1.98,1.6,v[:,2])*0.7),0.016)])
    def orelha(s):
        r0=V(-0.98,s*0.30,2.66); d=V(0.42,s*0.80,-0.12); d/=np.linalg.norm(d); fr=V(-0.72,-0.6,0.25); fr-=d*(fr@d); fr/=np.linalg.norm(fr); u=np.cross(d,fr)
        f=F(0.03).fn(lambda P:(lambda q:np.maximum((np.sqrt(((q@d-0.24)/0.29)**2+((q@u)/(0.13*(1.15-0.6*np.clip(q@d/0.5,0,1))))**2+((q@fr)/0.055)**2)-1)*0.05,-((np.sqrt(((q@d-0.24)/0.235)**2+((q@u)/0.085)**2+((q@fr-0.055)/0.045)**2)-1)*0.045)))(P-r0),r0-0.6,r0+0.7)
        return f.malha('or%d'%s,PE,lambda v:np.where((((v-r0)@fr>-0.012)&(np.abs((v-r0)@u)<0.088)&((v-r0)@d>0.06))[:,None],np.array(hx('e8b3a2')),mistura(CL,CZ,0.4)),0.012,3),r0
    o,p=orelha(1); b.parte('orelha_t','cabeca',15,p,[o]); o,p=orelha(-1); b.parte('orelha_f','cabeca',20,p,[o])
    b.pt=dict(olho=(-1.34,-0.28,2.6),boca=(-1.80,-0.05,2.08),topo=(-1.1,0,2.95),focinho=(-1.98,0,2.26)); b.gelo=[['corpo',(-0.4,-0.3,2.05)],['corpo',(0.2,-0.3,2.0)],['corpo',(0.75,-0.3,2.02)],['cabeca',(-1.1,-0.2,2.9)]]
    b.monta()
if __name__=='__main__': cabra()
