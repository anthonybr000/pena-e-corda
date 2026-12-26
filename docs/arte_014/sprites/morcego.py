from bicho import *
def morcego():
    cena(28,6,40,mundo=0.76,contra=420,chave=1420); PE=mat('pelo',0.65,0.08); ME=mat('memb',0.42,0.3); OS=mat('osso',0.42,0.35); DE=mat('dente',0.2,0.6,cor=hx('fffaf0')); NA=mat('nariz',0.35,0.5); b=Bicho('morcego',330)
    P1=np.array(hx('6d5062')); P2=np.array(hx('493446')); CL=np.array(hx('b99a94')); MB=np.array(hx('8c4a5c')); MB2=np.array(hx('4c2a44')); RO=np.array(hx('e59a96'))
    r=lambda v,a=0.05:a*np.sin(v[:,0]*13+0.7)*np.cos(v[:,2]*11+v[:,1]*5)
    # corpo felpudo
    f=F(0.12).el((0.06,0,2.00),(0.40,0.38,0.50),(0,-16,0)).el((-0.12,0,2.24),(0.36,0.36,0.34))
    k=F(0.05)
    for i in range(12):
        a=i*2.39; h=1.72+0.065*i; x=0.10-0.38*math.cos(a)*(0.8+0.02*i); y=-abs(0.36*math.sin(a)); k.tb([(x*0.85,y*0.8,h+0.10),(x,y,h),(x*1.03,y*1.04,h-0.18)],[0.11,0.085,0.008])
    f.p+=k.p; b.parte('corpo','',10,(0.0,0,2.0),[f.malha('corpo',PE,lambda v:mistura(mistura(P1,P2,sst(2.2,2.55,v[:,2])*0.4),CL,sst(-0.06,-0.30,v[:,0]+0.25*(v[:,2]-2.0)+r(v))),0.024)])
    # membrana entre as pernas no lugar da cauda
    b.parte('cauda','corpo',6,(0.30,0,1.74),[F(0.02).fn(lambda P:poligono(P,[(0.22,1.86),(0.42,1.80),(0.72,1.52),(0.60,1.46),(0.52,1.30),(0.40,1.40),(0.24,1.36),(0.18,1.58)],0.02,(0,0,0),0.02),(0.1,-0.1,1.2),(0.85,0.1,1.95)).tb([(0.26,0,1.80),(0.44,0,1.60),(0.62,0,1.42)],[0.045,0.032,0.012]).malha('cauda',ME,lambda v:mistura(MB,MB2,sst(1.45,1.8,v[:,2])*0.6),0.014,3)])
    p=F(0.02)
    for y in(-0.17,0.13):
        p.tb([(0.02,y,1.62),(-0.02,y,1.42),(-0.06,y,1.32)],[0.085,0.055,0.05])
        for d in(-0.10,-0.02,0.06): p.tb([(-0.06,y,1.33),(-0.08+d,y-0.02,1.24),(-0.05+d*1.3,y-0.02,1.13)],[0.040,0.032,0.007])
    b.parte('pes','corpo',7,(0.02,0,1.64),[p.malha('pes',OS,P2*0.9,0.013)])
    # asa: braço + membrana de dentro; mão com dedos compridos + membrana de fora
    def asa(n,s,z1,z2,longe):
        y=lambda x,zz:s*(0.24+0.20*(x-0.1)+0.08*(zz-2.1)); S=(0.08,2.22); W=(0.66,3.10); E=(1.62,2.42); Q=(0.50,1.62)
        def arco(a,c,f,k=8):
            a,c=np.array(a),np.array(c); m=(a+c)/2+(np.array(f)-(a+c)/2)*1.0; t=np.linspace(0,1,k)[:,None]; return [tuple(q) for q in (a*(1-t)**2+2*m*t*(1-t)+c*t**2)[1:-1]]
        pl=(s*(0.24-0.02-0.168),s*0.20,s*0.08)
        mem=[S,W,(1.10,2.92),E]+arco(E,(0.98,1.92),(1.18,2.32))+[(0.98,1.92)]+arco((0.98,1.92),Q,(0.72,1.92))+[Q,(0.20,1.80)]
        X=lambda q:(q[0],y(*q),q[1])
        g1=F(0.02).fn(lambda P:poligono(P,mem,0.018,pl,0.015),(-0.1,-1.0,1.4),(1.8,1.0,3.3))
        o1=F(0.03).tb([X(S),X((0.34,2.72)),X(W)],[0.10,0.082,0.068]).tb([X(W),X((1.14,2.88)),X(E)],[0.055,0.040,0.014]).tb([X((0.20,2.46)),X((0.62,2.26)),X((0.98,1.92))],[0.045,0.034,0.012])
        cm=lambda v:mistura(MB,MB2,np.clip(sst(0.9,0.0,np.hypot(v[:,0]-0.2,v[:,2]-2.3))*0.8+0.12*np.sin(v[:,0]*9+v[:,2]*4),0,1))
        co=lambda v:np.tile(P1*1.02,(len(v),1))
        b.parte('asa_%s1'%n,'corpo',z1,X(S),[g1.malha('m1'+n,ME,cm,0.018,3),o1.malha('o1'+n,OS,co,0.018)],longe=longe)
        T1,T2,T3=(0.92,4.42),(1.72,4.10),(2.10,3.34); T4=(1.76,2.52)
        mem=[W,(0.70,3.7),T1]+arco(T1,T2,(1.22,3.98))+[T2]+arco(T2,T3,(1.74,3.58))+[T3]+arco(T3,T4,(1.74,2.94))+[T4,(1.18,2.72)]
        g2=F(0.02).fn(lambda P:poligono(P,mem,0.018,pl,0.015),(0.4,-1.2,2.2),(2.3,1.2,4.6))
        o2=F(0.02).el(X(W),(0.095,0.08,0.095)).tb([X(W),X((0.66,3.78)),X(T1)],[0.060,0.046,0.012]).tb([X(W),X((1.24,3.70)),X(T2)],[0.055,0.040,0.012]).tb([X(W),X((1.46,3.30)),X(T3)],[0.052,0.038,0.012]).tb([X(W),X((1.24,2.88)),X(T4)],[0.048,0.035,0.012]).tb([X(W),X((0.52,3.30)),X((0.40,3.34))],[0.055,0.040,0.010])
        cm2=lambda v:mistura(MB,MB2,np.clip(sst(1.0,0.1,np.hypot(v[:,0]-0.66,v[:,2]-3.10))*0.65+0.12*np.sin(v[:,0]*9+v[:,2]*4),0,1))
        b.parte('asa_%s2'%n,'asa_%s1'%n,z2,X(W),[g2.malha('m2'+n,ME,cm2,0.018,3),o2.malha('o2'+n,OS,co,0.018)],longe=longe)
    asa('t',1,3,2,True); asa('f',-1,23,22,False)
    # cabeça redonda, focinho curto e achatado, orelhas enormes
    f=F(0.10).el((-0.46,0,2.66),(0.43,0.43,0.41)).el((-0.80,0,2.52),(0.17,0.24,0.17)).el((-0.86,-0.09,2.47),(0.11,0.115,0.10),k=0.05).el((-0.86,0.09,2.47),(0.11,0.115,0.10),k=0.05)
    for s in(-1,1): f.tb([(-0.28,s*0.34,2.52),(-0.18,s*0.46,2.40),(-0.10,s*0.50,2.24)],[0.12,0.09,0.008],k=0.05).tb([(-0.40,s*0.36,2.44),(-0.34,s*0.46,2.32),(-0.28,s*0.48,2.16)],[0.11,0.08,0.008],k=0.05)
    cab=[f.malha('cab',PE,lambda v:mistura(mistura(P1,P2,sst(2.85,3.05,v[:,2])*0.5),CL,sst(-0.72,-0.86,v[:,0]+r(v,0.02))),0.022)]
    na=F(0.03).el((-0.985,0,2.60),(0.055,0.11,0.07),(0,-20,0)).el((-0.965,0,2.685),(0.035,0.05,0.075),(0,-12,0))
    for s in(-1,1): na.el((-1.035,s*0.05,2.595),(0.03,0.026,0.026),k=0.01,op='-')
    cab.append(na.malha('nar',NA,RO,0.011))
    for y in(-0.115,0.10): cab.append(F(0.01).tb([(-0.93,y,2.41),(-0.955,y,2.33),(-0.945,y,2.24)],[0.042,0.034,0.004]).malha('d%d'%(y*100),DE,None,0.009))
    def orelha(s):
        r0=V(-0.38,s*0.24,2.94); d=V(0.16,s*0.42,1.0); d/=np.linalg.norm(d); fr=V(-0.80,-0.62,0.0); fr-=d*(fr@d); fr/=np.linalg.norm(fr); u=np.cross(d,fr)
        def g(P):
            q=P-r0; h=q@d; w=0.25*np.sqrt(np.clip(1-((h-0.26)/0.62)**2,0.0,1)); w=np.where(h>0.26,0.25*np.clip(1-((h-0.26)/0.62)**1.6,0,1),w)
            a=np.maximum(np.abs(q@u)-w,np.maximum(-h-0.12,h-0.90))*0.6; dish=0.085-0.55*(q@u)**2; e=np.abs(q@fr+dish*0.0)-0.055; cav=(np.abs(q@u)-(w-0.065)); c2=np.maximum(np.maximum(cav*0.6,-(q@fr)+0.0),np.maximum(-h+0.02,h-0.78)*0.6)
            return np.maximum(np.maximum(a,e),-c2)
        return F(0.02).fn(g,r0-V(0.7,0.7,0.25),r0+V(0.8,0.8,1.2)).malha('or%d'%s,PE,lambda v:np.where((((v-r0)@fr<0.012)&((v-r0)@fr>-0.02)&((v-r0)@d>0.0)&((v-r0)@d<0.80)&(np.abs((v-r0)@u)<0.20))[:,None],RO,P1*0.95),0.014,4)
    cab+=[orelha(1),orelha(-1)]
    for e in ['','brava','dor','pisca']: b.caras[e]=olho((-0.70,-0.27,2.76),(-0.72,-1,0.10),0.165,hx('ffb21f'),P1*0.92,e,1,0.27,0.40,pup=0.36)+olho((-0.70,0.27,2.76),(-0.72,1,0.10),0.165,hx('ffb21f'),P1*0.92,e,-1,0.27,0.40,pup=0.36)
    b.parte('cabeca','corpo',18,(-0.22,0,2.38),cab)
    b.parte('bico','cabeca',17,(-0.66,0,2.42),[F(0.05).tb([(-0.66,0,2.42),(-0.80,0,2.365),(-0.90,0,2.36)],[0.13,0.12,0.09]).malha('mand',PE,mistura(CL,P1,0.35),0.014)])
    b.pt=dict(olho=(-0.72,-0.27,2.76),boca=(-0.95,-0.05,2.42),topo=(-0.4,0,3.05),moeda=(-0.05,0,1.2)); b.gelo=[['corpo',(-0.2,-0.3,2.5)],['corpo',(0.15,-0.3,2.45)],['corpo',(0.4,-0.3,2.2)],['cabeca',(-0.5,-0.2,3.0)]]
    b.monta()
if __name__=='__main__': morcego()
