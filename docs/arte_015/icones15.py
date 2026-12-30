from cavaleiro import *
import cavalo as CV, coracao as CF, pickle, sys
AR='/home/claude/pena-e-corda/art/'; TMP='/home/claude/arte/tmp/'; os.makedirs(TMP,exist_ok=True)
def quadro(objs,W,H,folga=0.06,ct=True,px=2.6,sup=1.0):
    lo,hi=limites(objs,0); c=(lo+hi)/2; w,h=hi-lo; k=max(w/W,h/H)*(1+folga*2); im,_,_=render(objs,1/k,(c-np.array([W,H])*k/2,c+np.array([W,H])*k/2)); im=im.resize((W,H),Image.LANCZOS) if im.size!=(W,H) else im; return contorno(im,px,(38,30,44)) if ct else im
def salva(n,im): im.save(AR+n+'.png',optimize=True); print('ok',n,im.size)
def armas():
    cena(20,8,64,mundo=0.7,contra=420,chave=1250); M=mats(); salva('eq_maca',quadro(maca(M,(0,0,0)),192,192))
    cena(20,8,64,mundo=0.7,contra=420,chave=1250); M=mats(); salva('eq_espadao',quadro(espadao(M,(0,0,0)),192,192))
    cena(52,6,64,mundo=0.7,contra=420,chave=1250); M=mats(); salva('eq_torre',quadro(torre(M,(0,0,0)),192,192))
    cena(28,9,64,mundo=0.7,contra=420,chave=1250); M=mats(); b=Bicho('x',560); corpo(b,M); braco(b,M,'t',7,0.46,(-0.40,0.52,2.16),(-0.92,0.34,2.26),True); braco(b,M,'f',18,-0.46,(-0.18,-0.56,2.08),(-0.72,-0.40,2.18),False); P={p['n']:p['objs'] for p in b.p}; salva('eq_armadura',quadro(P['tronco']+P['braco_f_sup']+P['braco_t_sup'],192,192))
def joia():
    cena(10,24,64,mundo=0.7,contra=500,chave=1250); M=mats(); f=F().fn(lambda P:(lambda a,R,z:np.maximum(np.abs(R-0.78)-0.085,np.abs(z)-0.075))(0,np.hypot(P[...,0],P[...,2]),P[...,1]),(-1,-0.3,-1),(1,0.3,1)).malha('an',M['ouro'],OURO,0.018); s=F().fn(lambda P:sol(P,(0,-0.02,0),(0,-1,0),0.72,0.09,12),(-0.9,-0.3,-0.9),(0.9,0.3,0.9)).malha('so',M['ouro'],OURO*1.05,0.016)
    g=F().fn(lambda P:np.maximum(np.maximum(np.abs(P[...,0])+np.abs(P[...,2])*0.8-0.34,np.abs(P[...,1]+0.12)+0.45*np.hypot(P[...,0],P[...,2])-0.20),-9)*0.6,(-0.5,-0.5,-0.5),(0.5,0.2,0.5)).malha('ge',mat('ge',0.08,1.0,emite=0.25),np.array(hx('e23a5a')),0.012); ar=F(0.02).tb([(-0.12,0,0.86),(-0.14,0,1.06),(0,0,1.18),(0.14,0,1.06),(0.12,0,0.86)],0.05).malha('ar',M['ouro'],OURO,0.014); salva('it_joia',quadro([f,s,g,ar],192,192))
def cavalo_ic():
    cena(28,9,8); 
    import rigs
    from comp import compose
    im=compose('cavalo',1.6,bg=(0,0,0,0),some=('lanterna',)); 
    x=im.crop((0,0,int(im.width*0.62),int(im.width*0.62))); salva('eq_galope',contorno(x.resize((184,184),Image.LANCZOS).crop((-4,-4,188,188)),2.6,(38,30,44))); 
    cena(28,9,64,mundo=0.7,contra=400,chave=1250); M=mats(); LU=mat('luz2',0.4,0,emite=2.2); L=V(0,0,0); la=[F(0.02).cx(L+V(0,0,0.25),(0.14,0.14,0.035),0.03).cx(L-V(0,0,0.24),(0.16,0.16,0.04),0.03).el(L+V(0,0,0.33),(0.10,0.10,0.07)).tb([L+V(0.12,-0.12,0.24),L+V(0.12,-0.12,-0.24)],0.025).tb([L+V(-0.12,-0.12,0.24),L+V(-0.12,-0.12,-0.24)],0.025).tb([L+V(-0.12,0.12,0.24),L+V(-0.12,0.12,-0.24)],0.025).tb([L+V(-0.1,0,0.38),L+V(0,0,0.58),L+V(0.1,0,0.38)],0.028).malha('lan',M['ouro'],OURO,0.012),F(0).el(L,(0.115,0.115,0.19)).malha('fogo',LU,np.array(hx('ffc65a')),0.012)]; salva('eq_lanterna',quadro(la,192,192))
    cena(20,20,64,mundo=0.7,contra=400,chave=1250); M=mats(); fe=F(0.0).tb([(0.62*math.sin(a),0,-0.66*math.cos(a)) for a in np.linspace(0.55,2*math.pi-0.55,17)][::-1],0.13,n=1,achata=((0,1,0),1.7)); fe=fe.malha('fe',M['ouro'],OURO,0.018); fu=F(0)
    for a in(1.1,1.8,2.5,3.78,4.48,5.18): fu.el((0.62*math.sin(a),-0.08,-0.66*math.cos(a)),0.05)
    salva('eq_ferradura',quadro([fe,fu.malha('fu',M['neg'],NEG,0.012)],192,192))
def oracao():
    """ícone da bênção: mãos de aço juntas com luz"""
    cena(0,0,64,mundo=0.7,contra=300,chave=1200); M=mats(); s=F().fn(lambda P:sol(P,(0,0.25,0),(0,-1,0),1.0,0.05,16),(-1.1,0,-1.1),(1.1,0.5,1.1)).malha('so',mat('l',0.4,0,emite=0.5),np.array(hx('ffd86a')),0.016); e=F(0.04).fn(lambda P:np.maximum(np.abs(P[...,1]+0.1)-0.09+0.10*P[...,0]**2,np.maximum(np.abs(P[...,0])-0.46,np.maximum(P[...,2]-0.52,-P[...,2]-0.62+0.8*np.abs(P[...,0])**1.3)))*0.7,(-0.7,-0.5,-0.9),(0.7,0.3,0.8)).malha('e',M['aco'],ACO,0.014); c=F(0.02).cx((0,-0.20,-0.02),(0.07,0.05,0.42),0.03).cx((0,-0.20,0.12),(0.28,0.05,0.07),0.03).malha('c',M['ouro'],OURO,0.012); salva('ui_oracao',quadro([s,e,c],192,192))
def retrato(objs,c,larg,n):
    k=360/larg; im,_,_=render(objs,k,((c[0]-larg/2,c[1]-larg),(c[0]+larg/2,c[1]))); return im.resize((360,360),Image.LANCZOS)
def cav_retrato():
    for est in('','_fala','_pisca'):
        cena(38,7,72,mundo=0.70,contra=420,chave=1250); M=mats()
        if est=='_fala': M['luz']=mat('luz',0.4,0,emite=3.2)
        if est=='_pisca': M['luz']=mat('luz',0.4,0,emite=0.25)
        b=Bicho('x',560); corpo(b,M); elmo(b,M); braco(b,M,'t',7,0.46,(-0.40,0.52,2.16),(-0.92,0.34,2.26),True); braco(b,M,'f',18,-0.46,(-0.18,-0.56,2.08),(-0.72,-0.40,2.18),False); P={p['n']:p['objs'] for p in b.p}
        if est=='_fala':
            for o in P['cabeca']+P['pluma']: desloca(o,(-0.02,0,0.035))
        salva('retrato_cavaleiro'+est,retrato(P['tronco']+P['capa1']+P['braco_f_sup']+P['braco_t_sup']+P['cabeca']+P['pluma'],(2,-232),318,''))
def fungo_retrato(): pass
def telhado(P,c,hx_,hy,h,e=0.0):
    x,y,z=P[...,0]-c[0],P[...,1]-c[1],P[...,2]-c[2]; k=h/hy; return np.maximum(np.maximum((z-h+np.abs(y)*k)/math.hypot(1,k),-z),np.abs(x)-hx_)-e
def capela(ruina=False):
    """capela de pedra clara com torre, telhas vermelhas e o sol dourado; na ruína, telhado aberto e marcas de fogo"""
    cena(-32,20,56,mundo=0.62,contra=420,chave=1300); M=mats(); PD=mat('pd',0.75,0.08); TL=mat('tl',0.5,0.2); VT=mat('vt',0.2,0.6,emite=0.9 if not ruina else 0.0); rs=np.random.default_rng(5); PC=np.array(hx('e2d8c4')); PS=np.array(hx('b5a78f')); QU=np.array(hx('3a3034'))
    def pedra(v):
        z=v[:,2]; li=np.floor(z/0.17); u=(v[:,0]+v[:,1]*1.0)/0.36+0.5*(li%2); j=(np.abs(z/0.17-np.round(z/0.17))<0.09)|(np.abs(u-np.round(u))<0.045); t=0.5+0.5*np.sin(li*12.9+np.floor(u)*7.3); c=np.where(j[:,None],PS*0.86,mistura(PC,PS,t*0.45))
        if ruina: q=sst(0.35,0.9,np.sin(v[:,0]*2.1+1)*np.sin(z*1.9+0.5)+0.25*np.sin(v[:,0]*9)); c=mistura(c,QU,q*0.75)
        return c
    o=[]; quebra=lambda P:0.0
    nave=lambda P:np.maximum(np.maximum(np.abs(P[...,0]-0.5)-1.35,np.abs(P[...,1])-0.80),np.maximum(P[...,2]-1.45,-P[...,2]))
    oit=lambda P:np.maximum(np.maximum(np.minimum(nave(P),np.maximum(telhado(P,(0.5,0,1.40),1.35,0.80,0.98),-9)),-np.maximum(np.maximum(np.abs(P[...,0]-0.5)-1.20,np.abs(P[...,1])-0.66),-P[...,2]+0.1)),-9)
    jan=[(-0.35,),(0.45,),(1.25,)]
    def furo(P):
        d=np.full(P.shape[:-1],9.0)
        for (x,) in jan: d=np.minimum(d,np.maximum(np.maximum(np.abs(P[...,0]-x)-0.14,np.where(P[...,2]>1.0,np.hypot(P[...,0]-x,P[...,2]-1.0)-0.14,0.45-P[...,2])),P[...,1]+0.5))
        return d
    def corte(P): return (P[...,2]-(1.55+0.35*np.sin(P[...,0]*3.1+0.7)+0.18*np.sin(P[...,0]*7.7)-0.45*sst(0.6,1.7,P[...,0]))) if ruina else np.full(P.shape[:-1],-9.0)
    o.append(F().fn(lambda P:np.maximum(np.maximum(oit(P),-furo(P)),corte(P)),(-1.2,-1.1,-0.1),(2.2,1.1,2.8)).malha('nave',PD,pedra,0.026,2))
    if not ruina:
        def tel(P): t=telhado(P,(0.5,0,1.42),1.52,1.02,1.08); u=np.abs(P[...,1])*5.2; return np.maximum(t,-telhado(P,(0.5,0,1.30),1.60,0.94,1.02))-0.02*np.abs(np.sin(P[...,0]*9+np.floor(u)*1.57))
        o.append(F().fn(tel,(-1.3,-1.2,1.2),(2.3,1.2,2.8)).malha('tel',TL,lambda v:mistura(hx('c8503a'),hx('8e2f2a'),0.5+0.5*np.sin(np.floor(np.abs(v[:,1])*5.2)*2.4+np.floor(v[:,0]*2.9+0.5*np.floor(np.abs(v[:,1])*5.2))*3.7)),0.024,2))
        o.append(F().fn(lambda P:np.maximum(furo(P),np.abs(P[...,1]+0.72)-0.03),(-0.7,-0.9,0.3),(1.6,-0.6,1.3)).malha('vit',VT,lambda v:np.where(((np.abs(((v[:,0]+0.35)%0.8)-0.0)<0.02)|(np.abs(v[:,2]-0.8)<0.02))[:,None],hx('5a3a20'),np.where((np.floor(v[:,2]*6+np.floor(v[:,0]*9))%2>0)[:,None],hx('ffcf5a'),hx('5ab0e8'))),0.014))
    else:
        vg=F(0.0); 
        for i,x in enumerate((-0.55,0.05,0.70)): vg.tb([(x,-0.78,1.40),(x+0.05,-0.05,2.22-0.12*i)],0.055).tb([(x,0.78,1.40),(x+0.05,-0.02,2.24-0.12*i)],0.055)
        vg.tb([(-0.85,-0.02,2.26),(0.35,0,2.18)],0.06).tb([(1.0,-1.25,0.06),(1.85,-1.05,0.55)],0.07).tb([(1.45,-1.35,0.05),(0.75,-1.15,0.30)],0.06); o.append(vg.malha('vg',M['mad'],np.array(hx('3a2a26')),0.02))
        en=F(0.05)
        for i in range(26): en.cx((rs.uniform(-1.0,2.4),rs.uniform(-1.5,-0.9),0.07),(rs.uniform(0.07,0.17),rs.uniform(0.07,0.14),rs.uniform(0.05,0.12)),0.03,rot=(rs.uniform(-20,20),rs.uniform(-20,20),rs.uniform(0,90)),k=0.01)
        o.append(en.malha('en',PD,lambda v:mistura(PC,QU,0.35+0.3*np.sin(v[:,0]*13)),0.022))
    # torre
    T=(-1.35,0.0); H=3.0
    tor=lambda P:np.maximum(np.maximum(np.maximum(np.abs(P[...,0]-T[0]),np.abs(P[...,1]-T[1]))-0.56,P[...,2]-H),-P[...,2])
    def sino(P): x,y,z=P[...,0]-T[0],P[...,1],P[...,2]; a=np.where(z>2.55,np.hypot(y,z-2.55)-0.25,np.maximum(np.abs(y)-0.25,2.15-z)); b=np.where(z>2.55,np.hypot(x,z-2.55)-0.25,np.maximum(np.abs(x)-0.25,2.15-z)); return np.minimum(a,b)
    porta=lambda P:np.maximum(np.where(P[...,2]>0.75,np.hypot(P[...,0]-T[0],P[...,2]-0.75)-0.30,np.abs(P[...,0]-T[0])-0.30),P[...,1]+0.42)
    ct=lambda P:(P[...,2]-(2.45+0.35*np.sin(P[...,0]*4+2)+0.25*np.sin(P[...,1]*5+1))) if ruina else np.full(P.shape[:-1],-9.0)
    o.append(F().fn(lambda P:np.maximum(np.maximum(np.maximum(tor(P),-sino(P)),-porta(P)),ct(P)),(-2.1,-0.8,-0.1),(-0.6,0.8,3.2)).malha('torre',PD,pedra,0.024,2))
    o.append(F().fn(lambda P:np.maximum(porta(P)+0.02,np.abs(P[...,1]+0.46)-0.04),(-1.8,-0.6,-0.1),(-0.9,-0.35,1.2)).malha('porta',M['mad'],lambda v:MAD*(0.75+0.2*np.sign(np.sin(v[:,0]*34)))[:,None]*(0.55 if ruina else 1),0.016))
    o.append(F().fn(lambda P:sol(P,(T[0],-0.58,1.62),(0,-1,0),0.32,0.05,12),(-1.8,-0.75,1.2),(-0.9,-0.4,2.1)).malha('solt',M['ouro'],OURO*(0.75 if ruina else 1),0.014))
    if not ruina:
        def cone(P): x,y,z=P[...,0]-T[0],P[...,1],P[...,2]-H; r=np.maximum(np.abs(x),np.abs(y)); return np.maximum((r-0.74*(1-z/1.25))*0.86,-z-0.03)-0.015*np.abs(np.sin(z*14))
        o.append(F().fn(cone,(-2.3,-0.95,2.9),(-0.4,0.95,4.4)).malha('cone',TL,lambda v:mistura(hx('c8503a'),hx('8e2f2a'),0.5+0.5*np.sin(np.floor(v[:,2]*5)*2.4+np.floor((v[:,0]+v[:,1])*4)*3.1)),0.024,2)); o.append(F(0.02).tb([(T[0],0,4.2),(T[0],0,4.55)],0.03).malha('ha',M['ouro'],OURO,0.014)); o.append(F().fn(lambda P:sol(P,(T[0],0,4.72),(-0.4,-1,0),0.26,0.05,8),(-1.8,-0.4,4.3),(-0.9,0.4,5.1)).malha('sot',M['ouro'],OURO,0.014)); o.append(F(0.02).el((T[0],0,2.46),(0.15,0.15,0.16)).tb([(T[0],0,2.36),(T[0],0,2.30)],[0.15,0.20]).malha('sino',M['ouro'],OURO*0.9,0.014))
    # chão
    o.append(F(0.1).el((0.25,-0.1,-0.10),(2.45,1.75,0.16)).malha('chao',PD,lambda v:mistura(hx('7fae52') if not ruina else hx('6a5f4c'),hx('5d8f3e') if not ruina else hx('3e3530'),0.5+0.5*np.sin(v[:,0]*7)*np.sin(v[:,1]*8)),0.045))
    return o
def igreja():
    salva('m_igreja',quadro(capela(False),560,500,0.03,px=2.2)); salva('m_igreja_ruina',quadro(capela(True),560,500,0.03,px=2.2)); im=quadro(capela(False),1000,900,0.02,False); im.save(TMP+'capela.png'); im=quadro(capela(True),1000,900,0.02,False); im.save(TMP+'capela_ruina.png')
def tentaculo():
    """raiz que brota do chão: quatro quadros curvados para animar"""
    cena(10,6,48,mundo=0.5,contra=700,chave=1000); RA=mat('raiz',0.55,0.25); LV=mat('viol',0.3,0.2,emite=1.4); f=F(0.05).tb([(0,0,-0.2),(0.10,0,0.8),(-0.10,0,1.7),(-0.05,0,2.5),(-0.42,0,3.1),(-0.80,0,2.95)],[0.34,0.29,0.22,0.16,0.10,0.02],n=10); g=F(0)
    for i in range(9): k=i/8; z=0.35+2.2*k; g.el((-0.18-0.13*math.sin(z*1.7)+0.02,-0.12+0.02*k,z),(0.10-0.05*k,0.10,0.085-0.04*k))
    o=[f.malha('t',RA,lambda v:mistura(hx('6d4c3e'),hx('3b2a35'),0.5+0.5*np.sin(np.arctan2(v[:,1],v[:,0])*6+v[:,2]*5)),0.022),g.malha('v',LV,np.array(hx('c884ff')),0.014)]; lo,hi=limites(o,6); im,_,_=render(o,0.8,(lo,hi)); im=contorno(im,2.0,(30,20,36)); salva('tentaculo',im)
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
