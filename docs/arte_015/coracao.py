from bicho import *
import sys
rg=np.random.default_rng(7)
def coracao(esc=0.62,am=40):
    cena(28,9,am,mundo=0.50,contra=900,chave=900)
    RA=mat('raiz',0.62,0.15); CH=mat('chapeu',0.38,0.45); LA=mat('lam',0.5,0.1,emite=0.55); LV=mat('viol',0.3,0.2,emite=1.5); PT=mat('pinta',0.5,0.2)
    R1=np.array(hx('6d4c3e')); R2=np.array(hx('3b2a35')); MU=np.array(hx('7f9a4a')); TE=np.array(hx('2f6a72')); TE2=np.array(hx('163c4a')); AM=np.array(hx('ffb14a')); AM2=np.array(hx('c8602a')); VI=np.array(hx('b46bff')); VI2=np.array(hx('ff8af0')); CR=np.array(hx('e8dcc0'))
    fib=lambda v,f=26:0.5+0.5*np.sin(np.arctan2(v[:,1],v[:,0]+0.1)*f*0.5+np.sin(v[:,2]*3)*2.2)
    def raiz(v): c=mistura(R1,R2,fib(v)*0.75); return mistura(c,MU,sst(0.62,0.95,np.sin(v[:,0]*5+1)*np.sin(v[:,2]*4+v[:,1]*3))*0.75)
    b=Bicho('coracao_fungico',760)
    def cogus(pts):
        """cogumelos pequenos presos ao corpo: chapéu verde-azulado, lamelas acesas por baixo"""
        a=F(0.0);h=F(0.0)
        for (p,n,r) in pts:
            p=V(*p); n=V(*n); n/=np.linalg.norm(n); up=n*0.55+V(0,0,0.8); up/=np.linalg.norm(up); c=p+n*r*0.5
            def f(P,c=c,up=up,r=r): q=P-c; z=q@up; R=np.sqrt(np.maximum((q**2).sum(-1)-z*z,0)); return np.maximum(np.sqrt((R/r)**2+(z/(r*0.62))**2)-1,-z/r-0.02)*r*0.6
            a.fn(f,c-r*1.3,c+r*1.3)
            def g(P,c=c,up=up,r=r): q=P-c; z=q@up; R=np.sqrt(np.maximum((q**2).sum(-1)-z*z,0)); return np.maximum(np.maximum(R-r*0.93,np.abs(z+r*0.05)-r*0.05),0*z-1)
            h.fn(g,c-r*1.3,c+r*1.3); h.tb([c,p-n*0.05],[r*0.28,r*0.34],k=0.02)
        i=str(len(b.p))
        cor=lambda v:mistura(TE,TE2,0.5+0.5*np.sin(v[:,0]*31)*np.sin(v[:,2]*29))
        return [a.malha('ca'+i,CH,cor,0.018,2),h.malha('la'+i,LV,mistura(VI,VI2,0.2),0.016,2)]
    def perna(l,z,y,dx,longe):
        q=(0.0,y*0.8,2.10); j=(-0.08+dx,y,1.22)
        cx=F(0.12).tb([(0,y*0.7,2.2),(-0.04+dx*0.5,y,1.7),j],[0.36,0.33,0.27])
        for i in range(5): a=i*1.26; cx.tb([(0.24*math.cos(a),y+0.24*math.sin(a),2.1),(-0.05+0.27*math.cos(a+0.7),y+0.27*math.sin(a+0.7),1.3)],0.075,k=0.05)
        b.parte('perna_%s_coxa'%l,'tronco',z+1,q,[cx.malha('cx'+l,RA,raiz,0.028)]+cogus([((-0.28+dx*0.6,y-0.18,1.72),(-0.8,-0.6,0),0.13)]),longe=longe)
        pe=F(0.12).tb([(j[0],y,1.30),(j[0]+0.04,y,0.75),(j[0]+0.0,y,0.30)],[0.27,0.23,0.32])
        for i in range(8): a=i*math.pi/4+0.3; L=0.62+0.14*math.sin(i*2.3); pe.tb([(j[0]+0.12*math.cos(a),y+0.12*math.sin(a),0.42),(j[0]+0.36*math.cos(a),y+0.34*math.sin(a),0.14),(j[0]+L*math.cos(a),y+L*0.72*math.sin(a),0.03)],[0.14,0.10,0.02],k=0.07)
        b.parte('perna_%s_pe'%l,'perna_%s_coxa'%l,z,j,[pe.malha('pe'+l,RA,raiz,0.028)]+cogus([((j[0]-0.20,y-0.16,0.82),(-0.7,-0.7,0),0.11),((j[0]+0.17,y-0.20,0.55),(0.6,-0.8,0),0.09)]),sola=(j[0]-0.04,y,0.0),longe=longe)
    perna('t',5,0.27,0.16,True); perna('f',11,-0.27,-0.10,False)
    # tronco de raízes trançadas com uma fenda: o coração aceso lá dentro
    HC=V(-0.44,-0.34,3.02)
    t=F(0.22).el((0.0,0,3.05),(0.66,0.62,0.66)).el((0.02,0,2.42),(0.48,0.46,0.52)).el((0,0,2.10),(0.46,0.46,0.30))
    for i in range(12): a=i*math.pi/6; t.tb([(0.42*math.cos(a),0.42*math.sin(a),2.0),(0.50*math.cos(a+0.45),0.50*math.sin(a+0.45),2.55),(0.66*math.cos(a+0.9),0.62*math.sin(a+0.9),3.1),(0.36*math.cos(a+1.2),0.36*math.sin(a+1.2),3.62)],[0.10,0.095,0.10,0.09],k=0.05)
    t.el(HC+V(-0.12,-0.09,0),(0.33,0.33,0.36),op='-',k=0.08)
    co=F(0.05).el(HC+V(0.04,0.0,0.07),(0.17,0.20,0.19)).el(HC+V(-0.06,-0.10,0.09),(0.15,0.15,0.17)).tb([HC+V(0,-0.03,-0.02),HC+V(-0.02,-0.04,-0.24)],[0.19,0.04],k=0.08).malha('cor',LV,lambda v:mistura(hx('ff4fae'),hx('ffa0e0'),0.5+0.5*np.sin(v[:,2]*30+v[:,0]*18)),0.014)
    gr=F(0.02)
    for i in range(3): y=-0.22+0.20*i; gr.tb([HC+V(-0.18+0.1*i,y*0.6,0.42),HC+V(-0.30+0.12*i,y-0.12,0.02),HC+V(-0.16+0.1*i,y*0.5,-0.42)],[0.05,0.035,0.05])
    pts=[((0.46,-0.42,3.25),(0.6,-0.8,0.2),0.19),((0.30,-0.52,2.86),(0.4,-0.9,0),0.14),((0.05,-0.60,3.42),(0,-0.8,0.5),0.16),((0.38,-0.36,2.45),(0.6,-0.8,0),0.13),((-0.10,-0.48,2.40),(-0.2,-1,0),0.11),((0.60,-0.12,2.98),(1,-0.3,0),0.15),((-0.40,0.36,3.38),(-0.8,0.4,0.4),0.14),((0.22,-0.58,3.14),(0.3,-1,0),0.15),((-0.02,-0.60,2.72),(0,-1,0),0.12),((0.18,-0.50,2.58),(0.2,-1,0),0.10),((-0.46,-0.10,2.52),(-1,-0.3,0),0.12),((-0.34,-0.30,2.22),(-0.8,-0.7,0),0.10),((0.12,-0.46,2.22),(0.2,-1,0),0.12),((-0.62,0.10,3.30),(-1,0,0.3),0.12),((0.62,-0.30,2.70),(1,-0.6,0),0.10)]
    b.parte('tronco','',13,(0,0,2.25),[t.malha('tronco',RA,raiz,0.028),co,gr.malha('gr',RA,R2*1.2,0.016)]+cogus(pts))
    # véu de fios nas costas, no lugar da capa
    vf=F(0.03)
    for i in range(9): y=-0.44+0.11*i; vf.tb([(0.42,y,3.3),(0.62+0.03*(i%3),y,2.6),(0.66+0.05*(i%2),y,1.75-0.22*(i%3))],[0.05,0.035,0.008])
    b.parte('capa1','tronco',3,(0.44,0,3.2),[vf.malha('veu',RA,mistura(R1,CR,0.35),0.018)])
    def braco(l,z,y,cot,mao,longe):
        s=(0.0,y,3.28); f=-1 if y<0 else 1; m=V(*mao)
        a=F(0.10).tb([s,cot],[0.24,0.19]).el(s,(0.29,0.27,0.28))
        for i in range(4): q=i*1.57; a.tb([V(*s)+V(0.17*math.cos(q),0.17*math.sin(q),0.1),V(*cot)+V(0.16*math.cos(q+1),0.16*math.sin(q+1),0)],0.06,k=0.05)
        b.parte('braco_%s_sup'%l,'tronco',z,s,[a.malha('bs'+l,RA,raiz,0.026)]+cogus([((0.02,y+f*0.20,3.52),(0.1,f*0.5,0.9),0.17),((-0.16,y+f*0.20,3.30),(-0.5,f*1,0.3),0.11),((-0.02,y+f*0.24,3.02),(0,f*1,0),0.10),((0.18,y+f*0.18,3.22),(0.7,f*0.7,0.1),0.12)]),longe=longe)
        g=F(0.08).tb([cot,mao],[0.19,0.23]).el(mao,(0.24,0.20,0.24))
        for i in range(4): y2=(i-1.5)*0.12; g.tb([m+V(-0.08,y2,-0.08),m+V(-0.26,y2*1.3,-0.26),m+V(-0.24,y2*1.5,-0.52)],[0.085,0.07,0.012],k=0.04)
        g.tb([m+V(0.02,f*0.12,-0.02),m+V(-0.22,f*0.24,0.02),m+V(-0.34,f*0.22,-0.16)],[0.08,0.065,0.012],k=0.04)
        b.parte('braco_%s_ant'%l,'braco_%s_sup'%l,z+2,cot,[g.malha('ba'+l,RA,raiz,0.024)]+cogus([((cot[0]+0.02,cot[1]+f*0.16,cot[2]-0.05),(0.2,f*1,0.2),0.12)]),longe=longe)
    braco('t',7,0.60,(-0.34,0.70,2.72),(-0.86,0.50,2.50),True); braco('f',18,-0.62,(-0.10,-0.80,2.60),(-0.62,-0.70,2.12),False)
    # cabeça = chapéu largo: por baixo, lamelas acesas; no talo, os olhos
    c=V(0,0,4.50); RR=1.72
    ax=V(0.883,-0.469,0); th=math.radians(25); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); RT=np.eye(3)+math.sin(-th)*K+(1-math.cos(th))*K@K
    if (RT@V(0,0,1))@V(-0.47,-0.88,0)>0: RT=RT.T       # a borda da frente sobe e mostra as lamelas
    onda=lambda a:1+0.035*np.sin(a*5+0.8)+0.02*np.sin(a*9)
    def chapeu(P):
        q=(P-c)@RT; R=np.hypot(q[...,0],q[...,1]); a=np.arctan2(q[...,1],q[...,0]); rr=RR*onda(a); u=R/rr; alto=0.80*np.sqrt(np.clip(1-u**2.4,0,1)); fundo=0.36*(1-u**2)-0.04; z=q[...,2]; return np.maximum(np.maximum(z-alto,fundo-z),R-rr)*0.6
    def corc(v):
        q=(v-c)@RT; n=np.sin(q[:,0]*4.1+1)*np.sin(q[:,1]*4.7)*np.sin(q[:,2]*5+2); k=mistura(TE*1.15,TE2*1.3,sst(0.1,0.8,n+0.3)); return mistura(k,MU,sst(0.45,0.8,np.sin(q[:,0]*2.3+4)*np.cos(q[:,1]*2.1))*0.55)
    ch=F().fn(chapeu,c-V(2,2,1.1),c+V(2,2,1.5)).malha('chap',CH,corc,0.040)
    def lam(P):
        q=(P-c)@RT; R=np.hypot(q[...,0],q[...,1]); a=np.arctan2(q[...,1],q[...,0]); u=R/(RR*onda(a)); fundo=0.34*(1-u**2)-0.13+0.075*np.abs(np.sin(a*22))*sst(0.12,0.4,u); z=q[...,2]; return np.maximum(np.maximum(fundo-z,z-0.36*(1-u**2)-0.02),u*RR-RR*0.93)*0.5
    la=F().fn(lam,c-V(2,2,1.1),c+V(2,2,1.5)).malha('lamelas',LA,lambda v:(lambda q:mistura(mistura(AM,AM2,sst(0.3,0.9,0.5+0.5*np.cos(np.arctan2(q[:,1],q[:,0])*44))),AM2*0.6,sst(1.1,1.75,np.hypot(q[:,0],q[:,1]))*0.5))((v-c)@RT),0.024,1)
    ve=F(0.0)
    for i in range(22):
        a=rg.uniform(0,6.28); u=math.sqrt(rg.uniform(0.02,0.72)); R=u*RR; z=0.80*math.sqrt(max(0,1-u**2.4)); r=rg.uniform(0.07,0.19)*(1.1-u*0.5); ve.el(c+RT@V(R*math.cos(a),R*math.sin(a),z-0.01),(r,r,r*0.55))
    ver=ve.malha('ver',PT,lambda v:mistura(CR,MU,0.25+0.2*np.sin(v[:,0]*20)),0.022,2)
    ta=F(0.14).tb([(0,0,3.42),(0,0,3.92),(0.0,0,4.55)],[0.40,0.42,0.56])
    for i in range(11): a=i*0.571; ta.tb([(0.36*math.cos(a),0.36*math.sin(a),3.45),(0.40*math.cos(a+0.2),0.40*math.sin(a+0.2),4.0),(0.72*math.cos(a+0.35),0.72*math.sin(a+0.35),4.56)],[0.065,0.06,0.05],k=0.05)
    talo=ta.malha('talo',RA,lambda v:mistura(mistura(CR,R1,0.45),R1,fib(v,40)*0.6),0.024)
    b.parte('cabeca','tronco',16,(0,0,3.50),[talo,ch,la,ver])
    def cara(e):
        o=[]
        for s in(-1,1):
            p=V(-0.395,-0.10+s*0.20,3.98); d=V(-0.9,-0.35+s*0.3,0)
            alt={'':0.055,'brava':0.075,'dor':0.026,'pisca':0.016}[e]; inc={'':30,'brava':42,'dor':-24,'pisca':0}[e]
            cav=F(0).el(p+V(0.01,0,0),(0.09,0.165,0.13),(s*inc,0,0)).malha('cv%s%d'%(e,s),mat('cv',0.8,0),hx('1a0f1c'),0.014); ol=F(0).el(p+V(-0.055,-0.01,0),(0.055,0.115,alt),(s*inc,0,0)).malha('ol%s%d'%(e,s),LV,np.array(hx('ffd86a')),0.010); o+=[cav,ol]
        if e in('brava','dor'): o+=[F(0).el((-0.40,-0.10,3.70),(0.08,0.17,0.10 if e=='brava' else 0.06)).malha('bo'+e,mat('cv',0.8,0),hx('1a0f1c'),0.014),F(0).el((-0.445,-0.10,3.66),(0.045,0.10,0.045 if e=='brava' else 0.02)).malha('bl'+e,LV,np.array(hx('ff9a3a')),0.010)]
        return o
    for e in['','brava','dor','pisca']: b.caras[e]=cara(e)
    b.pt=dict(olho=(-0.45,-0.3,3.98),boca=(-0.45,-0.1,3.68),topo=(0,0,5.25),mao=(-0.62,-0.70,2.12),coracao=tuple(HC)); b.gelo=[['tronco',(-0.3,-0.4,3.3)],['tronco',(0.3,-0.4,3.2)],['cabeca',(0,-0.6,5.0)]]
    b.monta(esc)
if __name__=='__main__': coracao(*( [float(sys.argv[1]),int(sys.argv[2])] if len(sys.argv)>2 else []))
