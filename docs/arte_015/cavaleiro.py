from bicho import *
import sys
# paleta
ACO=np.array(hx('cfd3da')); ACO2=np.array(hx('979dab')); ESC=np.array(hx('4a5164')); OURO=np.array(hx('e6b43c')); CREME=np.array(hx('f2ead8')); RUBRO=np.array(hx('a3283a')); RUB2=np.array(hx('7a1a2c')); COURO=np.array(hx('6a4028')); NEG=np.array(hx('16141c')); MAD=np.array(hx('7b4a2a'))
def mats():
    return dict(aco=mat('aco',0.27,0.5,0.55),ouro=mat('ouro',0.28,0.5,0.5),pano=mat('pano',0.62,0.12),couro=mat('couro',0.5,0.25),neg=mat('neg',0.5,0.1),mad=mat('mad',0.5,0.3),luz=mat('luz',0.4,0.0,emite=1.6))
def sol(P,c,n,r,meia=0.03,raios=8):
    """sol dourado em relevo: disco e raios num plano de normal n"""
    n=V(*n); n/=np.linalg.norm(n); u=np.cross(V(0,0,1),n); u/=np.linalg.norm(u); w=np.cross(n,u); q=P-V(*c); x=q@u; y=q@w; z=np.abs(q@n)-meia
    R=np.hypot(x,y); a=np.arctan2(y,x); k=np.abs(((a/(2*np.pi)*raios+0.5)%1)-0.5)*2     # 0 na ponta do raio
    disco=R-r*0.46; raio=np.maximum(R-r,np.maximum(r*0.54-R,(k*R*np.pi/raios-(r-R)*0.42)))
    return np.maximum(np.minimum(disco,raio),z)
def corpo(b,M):
    # pernas: grevas e sapatos de aço, joelheira
    def perna(l,z,y,dx,longe):
        q=(0.02,y,1.58); j=(-0.06+dx,y,0.92); t=(-0.02+dx,y,0.22)
        cx=F(0.10).tb([(q[0],y,1.62),(j[0],y,1.0)],[0.265,0.225]).malha('cx'+l,M['pano'],np.array(hx('4c4350')),0.022)
        ch=F(0.05).tb([(q[0]-0.03,y-0.02,1.45),(j[0]-0.02,y-0.02,1.12)],[0.27,0.245]).malha('cc'+l,M['aco'],lambda v:mistura(ACO,ACO2,sst(1.2,1.0,v[:,2])),0.02)
        b.parte('perna_%s_coxa'%l,'tronco',z+1,q,[cx,ch],longe=longe)
        g=F(0.06).tb([(j[0],y,0.90),(t[0]+0.02,y,0.55),(t[0],y,0.26)],[0.235,0.255,0.205]).malha('gr'+l,M['aco'],lambda v:mistura(ACO,ACO2,sst(0.5,0.25,v[:,2])*0.7),0.02)
        jo=F(0.05).el((j[0]-0.14,y-0.03,0.93),(0.15,0.20,0.20)).el((j[0]-0.05,y-0.20,0.93),(0.17,0.07,0.17)).malha('jo'+l,M['aco'],ACO*1.05,0.018)
        an=F(0.03).tb([(j[0]+0.01,y,0.74),(j[0]+0.01,y,0.70)],[0.258,0.258]).malha('an'+l,M['ouro'],OURO,0.018)
        s=F(0.12).el((t[0]-0.18,y,0.17),(0.36,0.215,0.165)).el((t[0]+0.02,y,0.22),(0.22,0.205,0.20)).cx((t[0]-0.14,y,0.045),(0.38,0.20,0.045),0.04).malha('sa'+l,M['aco'],lambda v:mistura(ACO2,ESC,sst(0.12,0.05,v[:,2])),0.02)
        bi=F(0.03)
        for i in range(3): bi.tb([(t[0]-0.20-0.10*i,y-0.20,0.17-0.02*i),(t[0]-0.22-0.10*i,y,0.335-0.045*i),(t[0]-0.20-0.10*i,y+0.20,0.17-0.02*i)],0.022)
        b.parte('perna_%s_pe'%l,'perna_%s_coxa'%l,z,j,[g,jo,an,s,bi.malha('bi'+l,M['aco'],ESC*1.3,0.012)],sola=(t[0]-0.16,y,0.0),longe=longe)
    perna('t',5,0.19,0.08,True); perna('f',11,-0.19,-0.07,False)
    # tronco: peitoral, tabardo branco com o sol, cinto, saiote de placas
    pe=F(0.18).el((0.0,0,2.42),(0.46,0.50,0.46)).el((-0.10,0,2.52),(0.42,0.44,0.34)).el((0.02,0,2.02),(0.40,0.42,0.30)).malha('peito',M['aco'],lambda v:mistura(ACO,ACO2,sst(2.3,1.9,v[:,2])*0.6),0.024)
    gola=F(0.04).tb([(0.27*math.cos(a),0.29*math.sin(a),2.83+0.03*math.cos(a)) for a in np.linspace(0,2*math.pi,17)],0.085,n=1).malha('gola',M['aco'],ACO*1.04,0.02)
    def saia(P,rr=0.0):
        x,y,z=P[...,0],P[...,1],P[...,2]; a=np.arctan2(y,x); k=np.clip((2.02-z)/0.72,0,1); R=0.43+0.26*k+0.022*np.sin(a*9)*k; d=np.hypot(x,y*0.94)-R-rr
        return np.maximum(np.abs(d)-0.032,np.maximum(z-2.04,1.30+0.03*np.sin(a*9)-z))*0.8
    sa=F().fn(saia,(-0.8,-0.8,1.2),(0.8,0.8,2.1)).malha('saia',M['pano'],lambda v:mistura(CREME,mistura(OURO,CREME,0.0),sst(1.42,1.40,v[:,2]))*(0.90+0.10*np.cos(np.arctan2(v[:,1],v[:,0])*9))[:,None],0.02)
    def tab(P):
        x,y,z=P[...,0],P[...,1],P[...,2]; q=np.sqrt(((x+0.04)/0.515)**2+(y/0.535)**2+((z-2.36)/0.62)**2)-1; return np.maximum(np.abs(q*0.45)-0.022,np.maximum(np.maximum(np.abs(y)-0.30,x-0.02),np.maximum(1.98-z,z-2.74)))
    ta=F().fn(tab,(-0.7,-0.6,1.9),(0.2,0.6,2.8)).malha('tab',M['pano'],lambda v:np.where((np.abs(np.abs(v[:,1])-0.27)<0.032)[:,None],OURO,CREME),0.018)
    so=F().fn(lambda P:sol(P,(-0.545,-0.02,2.40),(-1,-0.10,0.12),0.225,0.05),(-0.8,-0.3,2.1),(-0.3,0.3,2.7)).malha('sol',M['ouro'],OURO,0.012)
    ci=F(0.03).tb([(0.445*math.cos(a),0.455*math.sin(a),2.03) for a in np.linspace(0,2*math.pi,25)],0.062,n=1).malha('cinto',M['couro'],COURO,0.018)
    fi=F(0.03).cx((-0.47,-0.06,2.03),(0.05,0.10,0.085),0.03).malha('fivela',M['ouro'],OURO,0.014)
    b.parte('tronco','',13,(0,0,1.70),[pe,gola,sa,ta,so,ci,fi])
    # capa em dois panos
    def capa(P,z0,z1,x0,larg):
        x,y,z=P[...,0],P[...,1],P[...,2]; k=np.clip((2.78-z)/2.1,0,2); X=0.34+0.42*k**0.9+0.05*np.sin(y*11+0.6)*k; hw=0.40+0.30*k
        return np.maximum(np.abs(x-X+0.28*y*y*(1-k*0.5))-0.032,np.maximum(np.abs(y)-hw,np.maximum(z-z1,z0-z+0.03*np.sin(y*9))))*0.75
    cor=lambda v:np.where((v[:,2]<0.80)[:,None],OURO,mistura(RUBRO,RUB2,0.5-0.5*np.sin(v[:,1]*11+0.6)))
    c1=F().fn(lambda P:capa(P,1.62,2.80,0,0),(0.0,-0.8,1.5),(1.2,0.8,2.9)).malha('c1',M['pano'],cor,0.022)
    c2=F().fn(lambda P:capa(P,0.72,1.86,0,0),(0.1,-0.9,0.6),(1.4,0.9,1.95)).malha('c2',M['pano'],cor,0.022)
    b.parte('capa1','tronco',3,(0.34,0,2.72),[c1]); b.parte('capa2','capa1',2,(0.56,0,1.80),[c2])
def braco(b,M,l,z,y,cot,mao,longe):
    s=(0.0,y,2.56); f=-1 if y<0 else 1
    ma=F(0.06).tb([s,cot],[0.175,0.15]).malha('br'+l,M['pano'],np.array(hx('4c4350')),0.02)
    om=F(0.05).el((0.0,y+f*0.05,2.63),(0.30,0.27,0.26)).malha('om'+l,M['aco'],lambda v:mistura(ACO*1.05,ACO2,sst(2.62,2.42,v[:,2])*0.6),0.02)
    ol=F(0.03).fn(lambda P:np.maximum(np.abs(np.linalg.norm((P-V(0.0,y+f*0.05,2.60))/V(0.31,0.285,0.27),axis=-1)*0.28-0.28)-0.022,np.abs(P[...,2]-2.485)-0.028),(-0.5,y-0.5,2.3),(0.5,y+0.5,2.8)).malha('ol'+l,M['ouro'],OURO,0.014)
    l2=F(0.04).el((s[0]*0.45+cot[0]*0.55,s[1]*0.45+cot[1]*0.55+f*0.01,s[2]*0.45+cot[2]*0.55),(0.19,0.19,0.13)).malha('l2'+l,M['aco'],ACO2*1.05,0.018)
    b.parte('braco_%s_sup'%l,'tronco',z,s,[ma,l2,om,ol],longe=longe)
    d=V(*mao)-V(*cot); L=np.linalg.norm(d); d/=L
    an=F(0.05).tb([V(*cot),V(*cot)+d*L*0.62],[0.165,0.20]).malha('an'+l,M['aco'],ACO,0.018)
    co=F(0.03).el(V(*cot)+V(0.03,f*0.10,0),(0.15,0.10,0.15)).malha('co'+l,M['aco'],ACO*1.05,0.016)
    pu=F(0.02).tb([V(*cot)+d*L*0.60,V(*cot)+d*L*0.66],[0.222,0.222]).malha('pu'+l,M['ouro'],OURO,0.014)
    lv=F(0.05).el(mao,(0.17,0.155,0.165))
    for i in range(4): lv.tb([V(*mao)+V(-0.10,f*0.10,0.115-0.075*i),V(*mao)+V(-0.175,f*0.01,0.115-0.075*i),V(*mao)+V(-0.11,-f*0.11,0.115-0.075*i)],0.047,k=0.02)
    b.parte('braco_%s_ant'%l,'braco_%s_sup'%l,z+2,cot,[an,co,pu,lv.malha('lv'+l,M['couro'],mistura(ACO2,ESC,0.45),0.016)],longe=longe)
def elmo(b,M):
    c=V(-0.05,0,3.86)
    def base(P,e=0.0):
        x,y,z=P[...,0]-c[0],P[...,1],P[...,2]-c[2]
        # balde arredondado: cilindro largo que afina embaixo e fecha em cúpula
        R=0.93-0.10*sst(-0.1,-0.95,z)-0.02*sst(0.3,0.0,z); Q=np.hypot(x*(1.0-0.03*(x<0)),y*1.05)
        lado=Q-R; topo=np.sqrt((Q/0.93)**2+(np.maximum(z-0.18,0)/0.70)**2)*0.75-0.75
        return np.maximum(np.where(z>0.18,topo,lado),-0.92-z+0.10*np.clip(-x,0,1))-e
    fenda=lambda P:np.maximum(np.abs(P[...,2]-(c[2]+0.05))-0.075,P[...,0]-(c[0]-0.18))
    nariz=lambda P:np.maximum(np.abs(P[...,1])-0.062,np.maximum(P[...,0]-c[0],np.maximum(P[...,2]-c[2]-0.05,(c[2]-0.62)-P[...,2])))
    casco=F(0.0).fn(lambda P:np.maximum(np.maximum(base(P),-base(P,-0.10)),-fenda(P)),(-1.15,-1.05,2.8),(1.1,1.05,5.0)).malha('elmo',M['aco'],lambda v:mistura(ACO*1.03,ACO2,sst(3.6,2.95,v[:,2])*0.55),0.026)
    dentro=F().fn(lambda P:base(P,-0.07),(-1.1,-1,2.8),(1.0,1,4.8)).malha('dentro',M['neg'],NEG,0.04)
    # faixas douradas: cruz de luz no visor, coroa e borda
    fx=lambda P,m:np.maximum(np.maximum(base(P,0.045),-base(P,-0.03)),m)
    def orn(P):
        x,y,z=P[...,0]-c[0],P[...,1],P[...,2]-c[2]
        sup=np.maximum(np.abs(z-0.17)-0.045,x+0.12); inf=np.maximum(np.abs(z+0.075)-0.045,x+0.12)
        vert=np.maximum(np.abs(y)-0.075,np.maximum(x,np.maximum(z-0.62,-0.60-z))); vert=np.where((np.abs(z-0.05)<0.078),1.0,vert)
        bor=np.abs(z+0.83-0.10*np.clip(-x,0,1))-0.055; cor=np.abs(z-0.17)-0.045
        return fx(P,np.minimum(np.minimum(np.minimum(sup,inf),vert),np.minimum(bor,np.maximum(cor,-0.12-x))))
    orn_=F().fn(orn,(-1.2,-1.1,2.8),(1.1,1.1,5.0)).malha('orn',M['ouro'],OURO,0.016)
    fu=[]
    for s in(-1,1):
        for i in range(3):
            for j in range(2):
                a=math.radians(180+s*(20+13*i)); z=-0.34-0.17*j; R=0.93-0.10*float(sst(-0.1,-0.95,np.array(z))); fu.append((c[0]+R*math.cos(a),R*math.sin(a)/1.05,c[2]+z))
    f=F(0.0)
    for q in fu: f.el(q,0.040)
    furos=f.malha('furos',M['neg'],NEG,0.012)
    reb=F(0.0)
    for a in np.linspace(0,2*math.pi,15)[:-1]: reb.el((c[0]+0.94*math.cos(a+0.2),0.90*math.sin(a+0.2),c[2]+0.17),0.045)
    # brilho dos olhos: dois pontos quentes no fundo do visor
    ol=F(0.0).el((c[0]-0.80,-0.30,c[2]+0.05),(0.05,0.085,0.045)).el((c[0]-0.80,0.30,c[2]+0.05),(0.05,0.085,0.045)).malha('olhos',M['luz'],np.array(hx('ffd98a')),0.014)
    # pluma rubra em gomos
    pl=F(0.10)
    N=9
    for i in range(N):
        k=i/(N-1); x=-0.30+1.25*k; z=4.66+0.52*math.sin(math.pi*(0.18+0.62*k))-0.95*max(0,k-0.55)**1.3; r=0.10+0.17*math.sin(math.pi*min(1,k*0.9+0.12)); pl.tb([(x-0.10,0,z-0.12),(x+0.05,0,z+0.10),(x+0.20,0,z+0.05)],[r*0.75,r,r*0.45],k=0.06)
    plu=pl.malha('pluma',M['pano'],lambda v:mistura(RUBRO*1.12,RUB2,0.5+0.5*np.sin(v[:,0]*24+v[:,2]*6)),0.022)
    tubo=F(0.02).tb([(-0.12,0,4.52),(-0.12,0,4.72)],[0.12,0.09]).malha('tubo',M['ouro'],OURO,0.014)
    b.parte('pluma','cabeca',15,(-0.12,0,4.66),[plu])
    b.parte('cabeca','tronco',16,(0,0,2.98),[casco,dentro,orn_,furos,reb.malha('reb',M['ouro'],OURO,0.014),ol,tubo])
def maca(M,m):
    d=V(-0.74,0.0,0.68); d/=np.linalg.norm(d); m=V(*m); t=m+d*1.42
    cabo=F(0.02).tb([m-d*0.42,m+d*1.25],[0.062,0.068]).malha('cabo',M['mad'],MAD,0.014)
    gr=F(0.01)
    for i in range(6): gr.tb([m-d*(0.30-0.10*i)-d*0.02,m-d*(0.30-0.10*i)+d*0.02],[0.082,0.082],k=0)
    pm=F(0.02).el(m-d*0.46,0.105).tb([t-d*0.36,t-d*0.28],[0.13,0.13]).el(t+d*0.36,(0.10,0.10,0.10)).malha('pm',M['ouro'],OURO,0.014)
    u=np.cross(d,V(0,1,0)); u/=np.linalg.norm(u); w=np.cross(d,u)
    def flange(P):
        q=P-t; a=q@d; x=q@u; y=q@w; R=np.hypot(x,y); an=np.arctan2(y,x); k=np.abs((((an/(2*np.pi)*7)+0.5)%1)-0.5)*2*np.pi/7*R; per=0.40-0.55*np.abs(a)**1.4-0.02
        return np.minimum(np.maximum(np.maximum(k-0.045,R-per),np.abs(a)-0.30)*0.8,np.maximum(R-0.17,np.abs(a)-0.29))
    fl=F().fn(flange,t-0.6,t+0.6).malha('fl',M['aco'],lambda v:mistura(ACO2,ACO*1.08,sst(0.18,0.38,np.linalg.norm((v-t)-((v-t)@d)[:,None]*d,axis=1))),0.014)
    return [cabo,gr.malha('gr',M['couro'],COURO*0.8,0.012),pm,fl]
def torre(M,m):
    """escudo de corpo inteiro: placa curva virada para o inimigo e um pouco para a câmera"""
    n=V(-0.80,-0.60,0.03); n/=np.linalg.norm(n); u=np.cross(V(0,0,1),n); u/=np.linalg.norm(u); w=np.cross(n,u); c=V(*m)+n*0.22+w*(-0.12)
    def q3(P): q=P-c; return q@u,q@w,q@n
    def forma(x,y,f=0.0):
        hw=0.60-0.10*sst(-0.4,-1.30,y); topo=y-(1.18+0.12*(1-(x/0.62)**2)); base=-(y+1.28-0.45*np.abs(x)**1.5); return np.maximum(np.abs(x)-hw,np.maximum(topo,base))+f
    cur=lambda x,y:-0.42*x*x-0.02*y*y
    pl=F().fn(lambda P:(lambda x,y,z:np.maximum(forma(x,y),np.abs(z-cur(x,y))-0.045)*0.85)(*q3(P)),c-1.7,c+1.7)
    def cor(v):
        x,y,z=q3(v); return np.where((z>cur(x,y))[:,None],np.where(((np.abs(x)<0.105)|(np.abs(y-0.12)<0.105))[:,None],CREME,RUBRO),MAD)
    ar=F().fn(lambda P:(lambda x,y,z:np.maximum(np.maximum(forma(x,y,-0.035),-forma(x,y,0.075)),np.abs(z-cur(x,y))-0.082)*0.85)(*q3(P)),c-1.7,c+1.7).malha('aro',M['ouro'],OURO,0.018)
    ub=c+n*0.02+w*0.12; so=F().fn(lambda P:sol(P,ub+n*0.06,n,0.40,0.045,12),ub-0.6,ub+0.6).malha('solE',M['ouro'],OURO,0.014)
    reb=F(0.0)
    for x,y in [(-0.50,1.05),(0.50,1.05),(-0.50,0.12),(0.50,0.12),(-0.42,-0.78),(0.42,-0.78)]: reb.el(c+u*x+w*y+n*(cur(x,y)+0.06),0.055)
    return [pl.malha('placa',M['pano'],cor,0.022),ar,so,reb.malha('rebE',M['aco'],ACO*1.05,0.014)]
def espadao(M,m):
    d=V(-0.40,0.0,0.92); d/=np.linalg.norm(d); m=V(*m); u=np.cross(d,V(0.35,1,0)); u/=np.linalg.norm(u); w=np.cross(d,u)
    def lam(P):
        q=P-m; a=q@d; x=q@u; y=q@w; hw=np.interp(a,[0.30,0.36,2.25,2.70,3.00],[0.02,0.185,0.155,0.115,0.0]); return np.maximum(np.maximum(np.abs(x)-hw,np.abs(y)-0.055*(1-np.abs(x)/np.maximum(hw,0.02)*0.85)),np.maximum(0.32-a,a-3.00))*0.7
    la=F().fn(lam,np.minimum(m,m+d*3.2)-0.35,np.maximum(m,m+d*3.2)+0.35).malha('lam',M['aco'],lambda v:(lambda x:np.where((np.abs(x)<0.030)[:,None],ACO2*0.85,ACO*1.12))((v-m)@u),0.013)
    gu=F(0.03).tb([m+d*0.30-u*0.42+d*0.06,m+d*0.27-u*0.18,m+d*0.27+u*0.18,m+d*0.30+u*0.42+d*0.06],[0.045,0.075,0.075,0.045]).el(m+d*0.28,(0.11,0.11,0.11)).el(m-d*0.66,0.115).malha('gu',M['ouro'],OURO,0.014)
    cb=F(0.0).tb([m-d*0.62,m+d*0.26],[0.066,0.072])
    pe=F(0.0).el(m+d*0.28-w*0.10,0.062).el(m+d*0.28+w*0.10,0.062).malha('pe',M['luz'],np.array(hx('ff6a5a'))*0.8,0.012)
    return [la,gu,cb.malha('cb',M['couro'],COURO*0.8,0.012),pe]
def monta(esc=0.75,am=40,nome='cavaleiro'):
    cena(28,9,am,mundo=0.70,contra=420,chave=1250); M=mats(); b=Bicho(nome,560)
    corpo(b,M); elmo(b,M)
    mf=(-0.72,-0.40,2.18); mt=(-0.92,0.34,2.26)
    braco(b,M,'t',7,0.46,(-0.40,0.52,2.16),mt,True); braco(b,M,'f',18,-0.46,(-0.18,-0.56,2.08),mf,False)
    b.parte('arma_t','braco_t_ant',12.5,mt,torre(M,mt)); b.parte('arma','braco_f_ant',19,mf,maca(M,mf))
    b.pt=dict(olho=(-0.90,-0.28,3.91),boca=(-0.90,-0.2,3.4),topo=(-0.05,0,4.7),mao=mf,mao_t=mt,copa=(0.4,0,5.0)); b.gelo=[['tronco',(-0.3,-0.4,2.8)],['tronco',(0.3,-0.3,2.8)],['cabeca',(-0.1,-0.2,4.7)]]
    b.monta(esc)
    # a outra arma entra como roupa trocável
    import rigs; d=rigs.abre_rig(nome); im,off,tam=render(espadao(M,mf),esc); a=rigs.P_(d,'arma'); d['skins']={'espada':{'arma':dict(im=im,off=list(off),tam=list(tam))}}; rigs.grava_rig(d)
if __name__=='__main__': monta(*( [float(sys.argv[1]),int(sys.argv[2])] if len(sys.argv)>2 else []))
