from cavaleiro import *
def cavalo_natal(esc=0.75,am=40):
    cena(28,9,am,mundo=0.72,contra=360,chave=1200); M=mats(); PE=mat('pelo',0.55,0.15); CR=mat('crina',0.6,0.15); CS=mat('casco',0.35,0.4); LU=mat('luz2',0.4,0,emite=2.2)
    BR=np.array(hx('f3ece0')); SM=np.array(hx('cbbfb6')); CZ=np.array(hx('8f868a')); CRI=np.array(hx('d9b36a')); CR2=np.array(hx('a87f3e')); b=Bicho('cavalo_natal',430)
    VD=np.array(hx('2f7d4c')); VD2=np.array(hx('1f5f3a')); NEVE=np.array(hx('fbf8f2'))
    r=lambda v:0.05*np.sin(v[:,0]*8+0.7)*np.cos(v[:,1]*6+v[:,2]*5)
    pel=lambda v:mistura(BR,SM,sst(1.75,1.35,v[:,2]+r(v))*0.9)
    f=F(0.34).el((-0.62,0,2.05),(0.62,0.56,0.62)).el((0.05,0,1.98),(0.72,0.54,0.54)).el((0.72,0,2.08),(0.60,0.56,0.62))
    corpo_=[f.malha('corpo',PE,pel,0.03)]
    # manta de gala: rubra com barra dourada, aberta na frente
    def manta(P):
        x,y,z=P[...,0],P[...,1],P[...,2]; q=(np.sqrt(((x-0.10)/1.22)**2+(y/0.70)**2+((z-2.0)/0.735)**2)-1)*0.6; bar=1.36+0.10*np.abs(np.sin(x*5.2)); saia=np.maximum(np.abs(np.abs(y)-0.655)-0.03,np.maximum(z-2.05,np.abs(x-0.10)-1.02)); a=np.maximum(np.abs(q)-0.028,1.98-z); return np.maximum(np.minimum(a,saia),np.maximum(bar-z,np.abs(x-0.12)-1.03))
    def cm(v):
        bar=1.36+0.10*np.abs(np.sin(v[:,0]*5.2)); o=(v[:,2]<bar+0.12)|(np.abs(np.abs(v[:,0]-0.12)-0.97)<0.06); lo=(np.abs(((v[:,0]*2.3+v[:,2]*2.3)%1)-0.5)<0.035)|(np.abs(((v[:,0]*2.3-v[:,2]*2.3)%1)-0.5)<0.035); c=np.where(lo[:,None],VD2,VD); return np.where(o[:,None],NEVE,c)
    corpo_.append(F().fn(manta,(-1.1,-0.8,1.2),(1.3,0.8,2.9)).malha('manta',M['pano'],cm,0.024))
    corpo_.append(F().fn(lambda P:sol(P,(0.42,-0.70,1.86),(0,-1,0.06),0.30,0.05,12),(0,-0.85,1.4),(0.85,-0.55,2.3)).malha('solm',M['ouro'],OURO,0.014))
    # sela
    se=F(0.10).el((-0.08,0,2.60),(0.40,0.36,0.13)).tb([(-0.42,-0.16,2.66),(-0.47,0,2.86),(-0.42,0.16,2.66)],0.075).tb([(0.30,-0.24,2.66),(0.38,0,2.90),(0.30,0.24,2.66)],0.085).malha('sela',M['couro'],COURO,0.02)
    es=F(0.02).tb([(-0.05,-0.62,2.42),(-0.06,-0.72,1.95),(-0.06,-0.73,1.70)],[0.035,0.03,0.03]).malha('loro',M['couro'],COURO*0.8,0.014); et=F(0.01).tb([(-0.16,-0.74,1.50),(-0.10,-0.74,1.69),(0.0,-0.74,1.69),(0.06,-0.74,1.50),(-0.16,-0.74,1.50)],0.028,n=2).malha('estribo',M['aco'],ACO,0.012)
    b.parte('corpo','',10,(0.05,0,2.0),corpo_+[se,es,et])
    # rabo cheio
    rb=F(0.06)
    for i,(y,l) in enumerate([(-0.10,0.0),(0.0,0.12),(0.10,-0.06),(0.0,-0.15)]): rb.tb([(1.22,y*0.5,2.36),(1.50,y,2.30),(1.68,y*1.4,1.85),(1.60+0.06*i,y*1.4,1.05-l)],[0.10,0.15,0.145,0.012])
    b.parte('rabo','corpo',3,(1.20,0,2.36),[rb.malha('rabo',CR,lambda v:mistura(CRI,CR2,0.5+0.5*np.sin(v[:,0]*26+v[:,1]*20)),0.022)])
    def perna(n,z,tras,y,longe):
        if tras: H=(0.84,y,1.72); f=F(0.14).el((0.82,y,1.82),(0.40,0.27,0.48)).tb([(0.84,y,1.5),(0.80,y,1.12),(0.95,y,0.84)],[0.30,0.20,0.155]).tb([(0.95,y,0.84),(0.88,y,0.46),(0.86,y,0.30)],[0.155,0.115,0.15]); px=0.84
        else: H=(-0.70,y,1.70); f=F(0.14).el((-0.68,y,1.78),(0.33,0.25,0.46)).tb([(-0.70,y,1.5),(-0.69,y,1.08),(-0.70,y,0.82)],[0.26,0.175,0.16]).tb([(-0.70,y,0.82),(-0.70,y,0.46),(-0.71,y,0.30)],[0.155,0.115,0.15]); px=-0.73
        o=[f.malha('p'+n,PE,lambda v:mistura(CZ,BR,sst(0.55,1.0,v[:,2])),0.024)]
        o.append(F(0.04).tb([(px+0.03,y,0.27),(px-0.04,y,0.06)],[0.155,0.205]).malha('c'+n,CS,hx('4a3a3c'),0.016))
        t=F(0.05)
        for a in np.linspace(0,2*math.pi,9)[:-1]: t.tb([(px+0.05+0.10*math.cos(a),y+0.10*math.sin(a),0.44),(px+0.03+0.20*math.cos(a),y+0.20*math.sin(a),0.17)],[0.075,0.012])
        o.append(t.malha('t'+n,CR,CRI,0.018)); b.parte('perna_'+n,'corpo',z,H,o,sola=(px-0.02,y,0.0),longe=longe)
    perna('tt',4,True,0.30,True); perna('dt',5,False,0.30,True); perna('tf',8,True,-0.32,False); perna('df',9,False,-0.32,False)
    # pescoço e cabeça grandes, no jeito dos outros bichos
    f=F(0.24).tb([(-0.86,0,2.20),(-1.16,0,2.74),(-1.26,0,3.22)],[0.52,0.40,0.35]).el((-1.36,0,3.50),(0.45,0.40,0.42),(0,18,0)).tb([(-1.48,0,3.44),(-1.88,0,3.16),(-2.14,0,2.96)],[0.35,0.27,0.245]).el((-2.18,0,2.92),(0.23,0.235,0.20))
    foc=np.array(hx('c9a59a')); cab=[f.malha('cab',PE,lambda v:mistura(BR,foc,sst(-1.98,-2.22,v[:,0])*0.85),0.026)]
    cab.append(F(0).el((-2.35,-0.11,2.99),(0.05,0.035,0.055)).el((-2.35,0.11,2.99),(0.05,0.035,0.055)).malha('nar',M['neg'],hx('5a3a3a'),0.012))
    # testeira de aço com chanfro dourado
    q=F(0.05).el((-1.62,0,3.70),(0.40,0.27,0.12),(0,36,0)).el((-1.95,0,3.38),(0.30,0.17,0.10),(0,38,0)).malha('chan',M['aco'],ACO,0.018); 
    red=F(0.01).tb([(-2.00,-0.27,3.10),(-1.66,-0.36,3.18),(-1.26,-0.40,3.40),(-1.12,-0.30,3.82)],0.036).tb([(-2.02,-0.265,3.10),(-2.06,-0.12,3.28),(-2.06,0.12,3.28)],0.036).tb([(-2.00,-0.27,3.08),(-1.60,-0.52,2.80),(-0.90,-0.62,2.70)],0.032).malha('redea',M['couro'],COURO,0.014); cab.append(red)
    cab.append(F(0).el((-1.98,-0.28,3.10),(0.07,0.035,0.07)).malha('arg',M['ouro'],OURO,0.012))
    pele=lambda v:np.tile(mistura(BR,SM,0.4),(len(v),1))
    for e in ['','brava','dor','pisca']: b.caras[e]=olho((-1.62,-0.345,3.42),(-0.45,-1,0.08),0.20,hx('5a3a24'),pele,e,1,0.16,0.10,pup=0.42)+olho((-1.62,0.345,3.42),(-0.45,1,0.08),0.20,hx('5a3a24'),pele,e,-1,0.16,0.10,pup=0.42)
    # crina e franja
    c=F(0.07)
    for i in range(9): k=i/8; x=-1.06+0.42*k; z=3.80-1.40*k; c.tb([(x-0.05,0,z),(x+0.16,-0.10,z+0.10),(x+0.34,-0.22,z-0.18),(x+0.30,-0.30,z-0.52)],[0.13,0.155,0.12,0.012])
    for y in(-0.10,0.06): c.tb([(-1.24,y*0.6,3.90),(-1.46,y,3.98),(-1.60,y*1.6,3.74)],[0.12,0.11,0.012])
    cab.append(c.malha('crina',CR,lambda v:mistura(CRI,CR2,0.5+0.5*np.sin(v[:,2]*15+v[:,0]*9)),0.022))
    b.parte('cabeca','corpo',18,(-0.90,0,2.30),cab)
    m=F(0.07).tb([(-1.62,0,3.10),(-1.90,0,2.90),(-2.12,0,2.80)],[0.22,0.19,0.16]).malha('mand',PE,lambda v:mistura(BR,foc,sst(-1.9,-2.1,v[:,0])*0.85),0.02); b.parte('mandibula','cabeca',16,(-1.62,0,3.12),[m])
    def orelha(s):
        p=(-1.18,s*0.22,3.84); o=F(0.03).tb([p,(-1.16,s*0.27,4.06),(-1.24,s*0.27,4.30)],[0.10,0.115,0.012],achata=((0,1,0),1.5)).malha('or%d'%s,PE,BR,0.014); return o,p
    o,p=orelha(1); b.parte('orelha_t','cabeca',15,p,[o]); o,p=orelha(-1); b.parte('orelha_f','cabeca',20,p,[o])
    # penacho e, na mina, a lanterna pendurada no peitoral
    gx=F(0.10).tb([(-1.30,0,3.98),(-1.22,0,4.28),(-1.00,0,4.52),(-0.72,0,4.50),(-0.52,0,4.26)],[0.33,0.255,0.19,0.13,0.07]).malha('gorro',M['pano'],lambda v:mistura(RUBRO*1.12,RUB2,0.35+0.35*np.sin(v[:,2]*13+v[:,0]*7)),0.018)
    br=F(0.10)
    for k in range(14):
        q=2*math.pi*k/14; br.el((-1.32+0.36*math.cos(q),0.34*math.sin(q),3.96+0.05*math.cos(q)+0.012*(k%2)),(0.125,0.125,0.115))
    br=br.malha('pelo_g',PE,NEVE,0.016); pom=F(0.05).el((-0.46,0,4.14),(0.155,0.155,0.155)).malha('pom',PE,NEVE,0.014)
    b.parte('penacho','cabeca',19,(-1.32,0,3.95),[gx,br,pom])
    # azevinho no gorro e guizos no peitoral
    L=V(-1.42,-0.50,1.98); la=[F(0.02).cx(L+V(0,0,0.25),(0.14,0.14,0.035),0.03).cx(L-V(0,0,0.24),(0.16,0.16,0.04),0.03).el(L+V(0,0,0.33),(0.10,0.10,0.07)).tb([L+V(0.12,-0.12,0.24),L+V(0.12,-0.12,-0.24)],0.025).tb([L+V(-0.12,-0.12,0.24),L+V(-0.12,-0.12,-0.24)],0.025).tb([L+V(-0.12,0.12,0.24),L+V(-0.12,0.12,-0.24)],0.025).tb([L+V(0,0,0.36),L+V(0.10,0.05,0.62),L+V(0.30,0.1,0.80)],0.028).malha('lan',M['ouro'],OURO,0.014),F(0).el(L,(0.115,0.115,0.19)).malha('fogo',LU,np.array(hx('ffc65a')),0.014)]
    gz=F(0.01)
    for x,yy,zz in((-1.12,-0.60,2.30),(-1.16,-0.52,2.02),(-1.10,-0.62,2.58)): gz.el((x,yy,zz),(0.10,0.10,0.10))
    b.parte('guizo','corpo',19.5,(-1.0,-0.5,2.6),[F(0.02).tb([(-0.86,-0.62,2.74),(-1.14,-0.58,2.34),(-1.20,-0.40,1.92)],0.045).malha('fita_g',M['pano'],RUBRO,0.014),gz.malha('gz',M['ouro'],OURO,0.012)])
    b.parte('lanterna','corpo',21,L+V(0.10,0.05,0.62),la)
    b.pt=dict(olho=(-1.62,-0.35,3.42),boca=(-2.2,-0.1,2.85),topo=(-1.3,0,4.0),focinho=(-2.38,0,3.0),lanterna=tuple(L)); b.gelo=[['corpo',(-0.4,-0.3,2.6)],['corpo',(0.4,-0.3,2.6)],['cabeca',(-1.4,-0.2,3.8)]]
    b.monta(esc)
if __name__=='__main__': cavalo_natal()
