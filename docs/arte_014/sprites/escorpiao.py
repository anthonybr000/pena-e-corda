from bicho import *
def escorpiao():
    cena(28,16,40,mundo=0.74,contra=360,chave=1380); M=mat('casca',0.28,0.6); b=Bicho('escorpiao',290)
    A=np.array(hx('d08a34')); E_=np.array(hx('6b3a1c')); C=np.array(hx('f2d08a')); PR=np.array(hx('3a2220'))
    # carapaça chata em placas
    f=F(0.04); xs=[-0.10,0.14,0.37,0.59,0.79,0.97]; rs=[0.50,0.53,0.52,0.47,0.39,0.29]
    for x,r in zip(xs,rs): f.el((x,0,0.60+0.03*math.sin(x*3)),(0.165,r,0.30*(0.6+0.4*r/0.5)),(0,8,0),k=0.03)
    f.el((-0.44,0,0.60),(0.40,0.50,0.30),k=0.04)
    def cor(v):
        d=np.stack([np.abs(v[:,0]-x) for x in xs],1).min(1); c=mistura(A,E_,np.where(v[:,0]>-0.2,sst(0.055,0.11,d),0)*0.8); c=mistura(c,E_,sst(0.80,0.95,v[:,2])*0.35); return mistura(c,C,sst(0.52,0.36,v[:,2])*0.8)
    b.parte('corpo','',10,(0.10,0,0.55),[f.malha('corpo',M,cor,0.022)])
    # cauda: quatro gomos + ferrão, cada peça gira na anterior
    J=[(1.02,0,0.66),(1.42,0,0.86),(1.70,0,1.28),(1.70,0,1.78),(1.40,0,2.18),(0.96,0,2.30)]; R=[0.225,0.215,0.20,0.185,0.17]
    def gomo(i,r):
        a,c=V(*J[i]),V(*J[i+1]); m=(a+c)/2; ex=c-a; n=np.linalg.norm(ex); ang=math.degrees(math.atan2(-ex[2],ex[0])); return F(0.06).el(m,(n*0.58,r*0.92,r),(0,ang,0)).el(a+(c-a)*0.86,(r*0.55,r*0.98,r*1.03),(0,ang,0),k=0.04)
    cg=lambda i:(lambda v:mistura(A,E_,np.clip(0.12+0.13*i+sst(0.72,0.92,((v-V(*J[i]))@(V(*J[i+1])-V(*J[i])))/((V(*J[i+1])-V(*J[i]))@(V(*J[i+1])-V(*J[i]))))*0.6,0,1)))
    ps=['cauda1','cauda2','cauda3','cauda4']; pai=['corpo']+ps[:3]
    for i in range(4): b.parte(ps[i],pai[i],[6,7,8,9][i],J[i],[gomo(i,R[i]).malha('g%d'%i,M,cg(i),0.018)])
    a,c=V(*J[4]),V(*J[5]); fe=F(0.06).el((a+c)/2,(0.29,0.165,0.17),(0,-15,0)).el((0.86,0,2.27),(0.235,0.20,0.20),(0,10,0)).tb([(0.80,0,2.26),(0.56,0,2.16),(0.42,0,1.96),(0.40,0,1.72)],[0.16,0.105,0.062,0.010],n=8)
    b.parte('ferrao','cauda4',9.5,J[4],[fe.malha('fe',M,lambda v:mistura(mistura(A,E_,0.5),PR,sst(0.80,0.62,v[:,0])),0.016)])
    # pernas: quatro de cada lado, joelho alto
    def patas(n,s,z,longe):
        f=F(0.02)
        for (x,kx,px) in [(-0.52,-0.92,-1.12),(-0.22,-0.42,-0.50),(0.10,0.22,0.30),(0.40,0.82,1.12)]:
            f.tb([(x,s*0.42,0.55),((x+kx)/2,s*0.72,0.80),(kx,s*0.95,0.74)],[0.095,0.085,0.068]).tb([(kx,s*0.95,0.74),((kx+px)/2,s*1.12,0.40),(px,s*1.22,0.03)],[0.068,0.054,0.018])
        b.parte('patas_'+n,'corpo',z,(0.0,s*0.4,0.55),[f.malha('pt'+n,M,lambda v:mistura(E_,A,sst(0.1,0.6,v[:,2])),0.017)],longe=longe)
    patas('t',1,4,True); patas('f',-1,16,False)
    # pinças: braço dobrado, palma gorda e dois dedos em tesoura
    def pinca(n,s,z,longe):
        dy=0 if s<0 else -0.10; ox,oz=(-0.50,-0.36) if s<0 else (0,0.10); f=F(0.05).tb([(-0.60,s*0.38,0.56),(-0.82+ox*0.5,s*0.72,0.72+oz*0.5),(-1.12+ox,s*0.86,0.92+oz)],[0.115,0.125,0.115]).tb([(-1.12+ox,s*0.86,0.92+oz),(-1.34+ox,s*0.80,1.14+oz)],[0.12,0.13],n=1)
        c=(-1.55+ox,s*0.74+dy,1.34+oz); f.el(c,(0.33,0.20,0.27),(0,38,0),k=0.06); D=lambda l:[(x+ox,y,z+oz) for x,y,z in l]
        f.tb(D([(-1.66,s*0.74+dy,1.50),(-1.88,s*0.72+dy,1.78),(-2.06,s*0.70+dy,1.86),(-2.24,s*0.68+dy,1.78)]),[0.155,0.115,0.082,0.012],k=0.04).tb(D([(-1.76,s*0.74+dy,1.28),(-2.00,s*0.72+dy,1.36),(-2.16,s*0.70+dy,1.50),(-2.24,s*0.68+dy,1.66)]),[0.135,0.10,0.07,0.012],k=0.03)
        def cp(v): return mistura(mistura(A,E_,sst(-1.30+ox,-1.62+ox,v[:,0])*0.55),PR,sst(-1.92+ox,-2.16+ox,v[:,0])*0.85)
        b.parte('garra_'+n,'corpo',z,(-0.58,s*0.38,0.62),[f.malha('ga'+n,M,cp,0.02)],longe=longe)
    pinca('t',1,5,True); pinca('f',-1,18,False)
    # cabeça: frente da carapaça, dois olhos no alto, quelíceras
    cab=[F(0.05).el((-0.66,0,0.66),(0.33,0.42,0.28),(0,10,0)).el((-0.72,-0.17,0.88),(0.17,0.16,0.15),k=0.08).el((-0.72,0.17,0.88),(0.17,0.16,0.15),k=0.08).tb([(-0.90,-0.12,0.56),(-1.05,-0.12,0.50),(-1.10,-0.10,0.38)],[0.10,0.085,0.018],k=0.02).tb([(-0.90,0.12,0.56),(-1.05,0.12,0.50),(-1.10,0.10,0.38)],[0.10,0.085,0.018],k=0.02).malha('cab',M,lambda v:mistura(A,E_,sst(-0.96,-1.08,v[:,0])*0.8+0.0),0.018)]
    for e in ['','brava','dor','pisca']: b.caras[e]=olho((-0.80,-0.20,0.97),(-0.85,-0.85,0.12),0.185,hx('e8452a'),A*0.95,e,1,0.28,0.40,pup=0.34)+olho((-0.80,0.20,0.97),(-0.85,0.55,0.12),0.185,hx('e8452a'),A*0.95,e,-1,0.28,0.40,pup=0.34)
    b.parte('cabeca','corpo',14,(-0.44,0,0.62),cab)
    b.pt=dict(olho=(-0.85,-0.2,0.98),boca=(-1.05,-0.05,0.5),topo=(-0.7,0,1.15)); b.gelo=[['corpo',(-0.3,-0.3,0.85)],['corpo',(0.2,-0.3,0.88)],['corpo',(0.7,-0.3,0.8)],['cabeca',(-0.7,-0.2,1.1)]]
    b.monta()
if __name__=='__main__': escorpiao()
