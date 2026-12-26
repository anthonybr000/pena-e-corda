from bicho import *
def ruido(v,f=9,a=0.03): return a*(np.sin(v[:,0]*f+1.3)*np.cos(v[:,2]*f*0.8+v[:,1]*3))
def cervo():
    cena(28,9,40,mundo=0.78,contra=380,chave=1450); PE=mat('pelo',0.55,0.18); CH=mat('chifre',0.5,0.25); CS=mat('casco',0.35,0.45); NA=mat('nariz',0.2,0.7)
    R_=np.array(hx('c27038')); ES=np.array(hx('874a26')); CR=np.array(hx('f1dcbb')); 
    b=Bicho('cervo',330)
    # corpo: peito fundo, barriga esgalga, anca redonda
    f=F(0.35).el((-0.42,0,2.02),(0.56,0.42,0.56),(0,-14,0)).el((0.12,0,2.06),(0.62,0.36,0.42)).el((0.70,0,2.12),(0.47,0.40,0.47)).tb([(-0.55,0,2.25),(-0.80,0,2.55)],[0.40,0.30])
    def cor(v):
        z=v[:,2]+0.10*v[:,0]*0+ruido(v); c=mistura(R_,ES,sst(2.35,2.62,z)*0.65); c=mistura(c,CR,sst(1.80,1.62,z)); an=np.hypot(v[:,0]-1.08,v[:,2]-2.12); return mistura(c,CR,sst(0.36,0.24,an))
    b.parte('corpo','',10,(0.10,0,2.0),[f.malha('corpo',PE,cor,0.03)])
    # rabinho branco em gota, levantado
    b.parte('rabo','corpo',3,(1.08,0,2.36),[F(0.08).tb([(1.02,0,2.36),(1.22,0,2.46),(1.40,0,2.40),(1.50,0,2.26)],[0.08,0.135,0.11,0.015]).malha('rabo',PE,lambda v:mistura(CR,ES,sst(2.44,2.54,v[:,2])),0.02)])
    # pernas longas e finas
    def perna(n,z,tras,y,longe):
        o=[]
        if tras:
            H=(0.74,y,1.98); f=F(0.14).el((0.72,y,1.96),(0.36,0.20,0.44),(0,12,0)).tb([(0.72,y,1.75),(0.66,y,1.38),(0.90,y,0.98)],[0.24,0.16,0.095]).tb([(0.90,y,0.98),(0.80,y,0.50),(0.78,y,0.24)],[0.098,0.068,0.078]); px=0.76
        else:
            H=(-0.44,y,1.90); f=F(0.14).el((-0.44,y,1.92),(0.27,0.18,0.40),(0,-8,0)).tb([(-0.44,y,1.7),(-0.42,y,1.30),(-0.44,y,0.92)],[0.20,0.12,0.09]).el((-0.44,y,0.90),(0.092,0.085,0.10)).tb([(-0.44,y,0.92),(-0.44,y,0.50),(-0.45,y,0.24)],[0.082,0.062,0.076]); px=-0.47
        o.append(f.malha('p'+n,PE,lambda v:mistura(mistura(ES,R_,sst(0.9,1.5,v[:,2])),CR*0.96,sst(0.24,0.10,np.abs(v[:,1]*0+v[:,2]-0.36))*0),0.022))
        for s in(-1,1): o.append(F(0.03).tb([(px+0.02,y+s*0.045,0.25),(px-0.03,y+s*0.05,0.13),(px-0.09,y+s*0.052,0.055)],[0.062,0.074,0.05]).malha('c'+n+str(s),CS,hx('33262a'),0.012))
        b.parte('perna_'+n,'corpo',z,H,o,sola=(px-0.04,y,0.0),longe=longe)
    perna('tt',4,True,0.25,True); perna('dt',5,False,0.24,True); perna('tf',11,True,-0.25,False); perna('df',12,False,-0.24,False)
    # pescoço + cabeça de focinho fino
    f=F(0.20).tb([(-0.62,0,2.22),(-0.92,0,2.72),(-1.10,0,3.20)],[0.38,0.25,0.21]).el((-1.17,0,3.46),(0.37,0.32,0.34),(0,18,0)).tb([(-1.26,0,3.42),(-1.68,0,3.23),(-2.00,0,3.11)],[0.285,0.19,0.15]).el((-2.04,0,3.10),(0.145,0.14,0.12))
    def corc(v):
        n=ruido(v); c=mistura(R_,ES,sst(3.58,3.76,v[:,2]+n)*0.8); c=mistura(c,CR,sst(-1.55,-1.82,v[:,0]+n)*(1-sst(3.18,3.26,v[:,2]))); g=(v[:,0]+0.62*(v[:,2]-2.2)); 
        gar=sst(-0.70,-0.94,g+n)*(v[:,2]<3.28)*(v[:,0]>-1.62)*sst(2.10,2.60,v[:,2]); c=mistura(c,CR,gar); ol=np.hypot((v[:,0]+1.38)/1.2,v[:,2]-3.47); return mistura(c,CR,sst(0.27,0.225,ol)*(np.abs(v[:,1])>0.08)*0.55)
    cab=[f.malha('cab',PE,corc,0.024),F(0.05).el((-2.16,0,3.165),(0.092,0.125,0.085)).malha('nar',NA,hx('241a20'),0.012)]
    # tufo do peito
    t=F(0.05)
    for i,(x,z,l) in enumerate([(-0.98,2.58,.26),(-0.92,2.42,.28),(-0.84,2.28,.27)]): 
        for y in(-0.12,0.02): t.tb([(x+0.10,y,z+0.12),(x,y-0.02,z),(x-0.02,y,z-l)],[0.10,0.085,0.008])
    cab.append(t.malha('tufo',PE,CR,0.018))
    # galhada: haste em lira com quatro pontas
    def galho(s):
        B=[(-1.10,s*0.13,3.62),(-0.94,s*0.34,3.98),(-0.86,s*0.62,4.36),(-1.00,s*0.72,4.72),(-1.20,s*0.62,5.02)]; f=F(0.05).tb(B,[0.075,0.068,0.058,0.044,0.010]).el((-1.10,s*0.13,3.63),(0.105,0.105,0.05))
        f.tb([(-1.06,s*0.18,3.74),(-1.30,s*0.24,3.86),(-1.46,s*0.25,4.10)],[0.05,0.042,0.008]).tb([(-0.92,s*0.42,4.08),(-1.16,s*0.52,4.22),(-1.30,s*0.54,4.48)],[0.05,0.042,0.008]).tb([(-0.87,s*0.65,4.42),(-0.64,s*0.76,4.62),(-0.58,s*0.80,4.88)],[0.046,0.036,0.008]).tb([(-0.97,s*0.71,4.66),(-0.84,s*0.74,4.86),(-0.86,s*0.72,5.08)],[0.036,0.03,0.008])
        return desloca(f.malha('gal%d'%s,CH,lambda v:mistura(hx('8a6243'),hx('f3e3c4'),sst(3.7,4.9,v[:,2])),0.016),(0,0,0.13))
    cab+=[galho(-1),galho(1)]
    pele=lambda v:mistura(R_,CR,0.12*np.ones(len(v)))
    for e in ['','brava','dor','pisca']:
        b.caras[e]=olho((-1.375,-0.235,3.50),(-0.50,-1,0.10),0.19,hx('9a5420'),pele,e,1,0.30,0.30)+olho((-1.375,0.235,3.50),(-0.50,1,0.10),0.19,hx('9a5420'),pele,e,-1,0.30,0.30)
    b.parte('cabeca','corpo',18,(-0.66,0,2.28),cab,some=((-0.62,0,2.22),(-0.30,0,0.55),-0.30,0.12))
    b.parte('mandibula','cabeca',16,(-1.32,0,3.22),[F(0.08).tb([(-1.34,0,3.17),(-1.66,0,3.06),(-1.98,0,2.995)],[0.16,0.11,0.09]).malha('mand',PE,CR,0.016)])
    def orelha(s):
        r=V(-1.00,s*0.26,3.60); d=V(0.30,s*0.80,0.16); d/=np.linalg.norm(d); fr=V(-0.75,-0.25*s*0-0.5,0.1); fr-=d*(fr@d); fr/=np.linalg.norm(fr); u=np.cross(d,fr)
        f=F(0.03).fn(lambda P:(lambda q:np.maximum((np.sqrt(((q@d-0.30)/0.34)**2+((q@u)/(0.15*(1.15-0.55*np.clip(q@d/0.56,0,1))))**2+((q@fr)/0.055)**2)-1)*0.05,-((np.sqrt(((q@d-0.30)/0.28)**2+((q@u)/0.10)**2+((q@fr-0.055)/0.045)**2)-1)*0.045)))(P-r),r-0.6,r+0.7)
        return f.malha('or%d'%s,PE,lambda v:np.where((((v-r)@fr>-0.012)&(np.abs((v-r)@u)<0.103)&((v-r)@d>0.06))[:,None],np.array(hx('f0b9a4')),R_*0.92),0.012,3),r
    o,r=orelha(1); b.parte('orelha_t','cabeca',15,r,[o],longe=False); o,r=orelha(-1); b.parte('orelha_f','cabeca',20,r,[o])
    b.pt=dict(olho=(-1.33,-0.2,3.45),boca=(-1.98,-0.05,3.04),topo=(-1.1,0,3.70),focinho=(-2.16,0,3.16)); b.gelo=[['corpo',(-0.4,-0.3,2.5)],['corpo',(0.2,-0.3,2.42)],['corpo',(0.8,-0.3,2.5)],['cabeca',(-1.1,-0.2,3.62)]]
    b.monta()
if __name__=='__main__': cervo()
