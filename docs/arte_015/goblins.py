from cavaleiro import *
from rigs import *
import cv2, colorsys
def cor_hsv(im,f):
    a=np.asarray(im.convert('RGBA')).copy(); h=cv2.cvtColor(a[...,:3],cv2.COLOR_RGB2HSV).astype(np.float32); h=f(h); h[...,0]%=180; h=np.clip(h,0,255); a[...,:3]=cv2.cvtColor(h.astype(np.uint8),cv2.COLOR_HSV2RGB); return Image.fromarray(a,'RGBA')
def todas(d,f,so=None,fora=()):
    for p in d['partes']:
        if (so is None or p['n'] in so) and p['n'] not in fora: p['im']=cor_hsv(p['im'],f)
    if so is None or 'cabeca' in so:
        for r in d['rostos'].values(): r['im']=cor_hsv(r['im'],f)
def faixa(h0,h1,dh=0,ks=1.0,kv=1.0,smin=40):
    def f(h):
        m=((h[...,0]>=h0)&(h[...,0]<=h1)|((h0==0)&(h[...,0]>=160)))&(h[...,1]>smin); h[...,0]=np.where(m,h[...,0]+dh,h[...,0]); h[...,1]=np.where(m,h[...,1]*ks,h[...,1]); h[...,2]=np.where(m,h[...,2]*kv,h[...,2]); return h
    return f
def copia(de,para):
    d=abre_rig(de); d['pasta']=para; d['nome']=para; return d
def cola(d,parte,im,off,tam,atras=False):
    """soma um desenho (px do quadro mestre) a uma peça, crescendo a peça se preciso"""
    p=P_(d,parte); e=p['im'].width/p['tam'][0]; x0=min(p['off'][0],off[0]); y0=min(p['off'][1],off[1]); x1=max(p['off'][0]+p['tam'][0],off[0]+tam[0]); y1=max(p['off'][1]+p['tam'][1],off[1]+tam[1]); x0,y0,x1,y1=math.floor(x0),math.floor(y0),math.ceil(x1),math.ceil(y1)
    C_=Image.new('RGBA',(round((x1-x0)*e),round((y1-y0)*e)),(0,0,0,0)); a=im.resize((max(1,round(tam[0]*e)),max(1,round(tam[1]*e))),Image.LANCZOS); pa=(round((off[0]-x0)*e),round((off[1]-y0)*e)); pp=(round((p['off'][0]-x0)*e),round((p['off'][1]-y0)*e))
    for i,q in ([(a,pa),(p['im'],pp)] if atras else [(p['im'],pp),(a,pa)]):
        t=Image.new('RGBA',C_.size,(0,0,0,0)); t.paste(i,q); C_.alpha_composite(t)
    p.update(im=C_,off=[x0,y0],tam=[x1-x0,y1-y0])
def luz(): cena(28,9,36,mundo=0.66,contra=420,chave=1150); return mats()
def P3(x,z,y=-0.45):
    """ponto 3D cuja projeção cai em (x,z) px"""
    rt,up=C['rt'],C['up']; X=(x/100-y*rt[1])/rt[0]; Z=(-z/100-X*up[0]-y*up[1])/up[2]; return V(X,y,Z)
def cogumelos(pts,vivo=True):
    M=mats(); a=F(0.0);h=F(0.0);t=F(0.02)
    for (p,r,inc) in pts:
        p=V(*p); up=V(inc[0],inc[1],1.0); up/=np.linalg.norm(up); c=p+up*r*0.9
        def f(P,c=c,up=up,r=r): q=P-c; z=q@up; R=np.sqrt(np.maximum((q**2).sum(-1)-z*z,0)); return np.maximum(np.sqrt((R/r)**2+(z/(r*0.72))**2)-1,-z/r)*r*0.6
        def g(P,c=c,up=up,r=r): q=P-c; z=q@up; R=np.sqrt(np.maximum((q**2).sum(-1)-z*z,0)); return np.maximum(R-r*0.92,np.abs(z+r*0.06)-r*0.06)
        a.fn(f,c-r*1.4,c+r*1.4); h.fn(g,c-r*1.3,c+r*1.3); t.tb([c-up*r*0.05,p-up*r*0.2],[r*0.26,r*0.34])
    v=mat('viol',0.3,0.2,emite=1.4); T1=np.array(hx('3a7f8c')); T2=np.array(hx('1d4a5c'))
    return [a.malha('ca',mat('ch',0.35,0.5),lambda v_:mistura(T1,T2,0.5+0.5*np.sin(v_[:,0]*23)*np.sin(v_[:,2]*21)),0.016,2),h.malha('la',v,np.array(hx('c884ff')),0.014,2),t.malha('ta',mat('t',0.5,0.2),np.array(hx('e6dcc8')),0.014,2)]
def martelo(M,m):
    d=V(-0.80,0,0.60); d/=np.linalg.norm(d); m=V(*m); t=m+d*1.75; u=np.cross(d,V(0,1,0)); u/=np.linalg.norm(u)
    cb=F(0.02).tb([m-d*0.55,m+d*1.7],[0.085,0.095]).malha('cb',M['mad'],MAD*0.85,0.018)
    def pedra(P): q=P-t; x=q@u; y=q@d; z=q@np.cross(d,u); f=np.maximum(np.maximum(np.abs(x)-0.62,np.abs(y)-0.36),np.abs(z)-0.36); ch=(np.abs(x)+np.abs(y)+np.abs(z))*0.62-0.66; return np.maximum(f,ch)-0.05+0.025*np.sin(P[...,0]*9)*np.sin(P[...,2]*8+P[...,1]*7)
    pd=F().fn(pedra,t-1.1,t+1.1).malha('pd',mat('pd',0.7,0.1),lambda v:mistura(hx('8b8f99'),hx('5b5f6e'),0.5+0.5*np.sin(v[:,0]*11)*np.sin(v[:,2]*12)),0.03)
    f=F(0.0)
    for s in(-0.40,0.40):
        c=t+u*s; w=np.cross(d,u); f.tb([c+(d*math.cos(a)+w*math.sin(a))*0.43 for a in np.linspace(0,6.283,13)],0.05,n=1)
    return [cb,pd,f.malha('f',M['ouro'],OURO*0.9,0.018)]
def cajado(M,m):
    m=V(*m); a=m+V(0.12,0,-1.05); t=m+V(-0.22,0,1.55); cb=F(0.03).tb([a,m,m+V(-0.10,0,0.9),t,t+V(-0.18,0,0.24),t+V(-0.02,0,0.42),t+V(0.18,0,0.28)],[0.06,0.075,0.07,0.075,0.06,0.05,0.02]).malha('cb',M['mad'],MAD*0.8,0.016)
    cr=F(0.03).el(t+V(-0.01,0,0.20),(0.13,0.13,0.17)).malha('cr',mat('cr',0.2,0.6,emite=1.3),np.array(hx('8dff6a')),0.014); pn=F(0.02)
    for i in range(3): pn.tb([t+V(0.02,-0.05,-0.10-0.05*i),t+V(0.20+0.05*i,-0.12,-0.34),t+V(0.24+0.06*i,-0.14,-0.62)],[0.03,0.055,0.01],k=0.02)
    return [cb,cr,pn.malha('pn',M['pano'],np.array(hx('d8553a')),0.012)]
def rodela(M,m):
    c=V(*m)+V(-0.20,-0.10,0.0); n=V(-0.85,-0.52,0.05); n/=np.linalg.norm(n); u=np.cross(V(0,0,1),n); u/=np.linalg.norm(u); w=np.cross(n,u)
    pl=F().fn(lambda P:(lambda x,y,z:np.maximum(np.hypot(x,y)-0.62,np.abs(z+0.16*(x*x+y*y))-0.05))((P-c)@u,(P-c)@w,(P-c)@n),c-0.9,c+0.9).malha('pl',M['mad'],lambda v:MAD*(0.85+0.25*np.sign(np.sin(((v-c)@u)*17)))[:,None],0.018)
    a=F(0).tb([c+(u*math.cos(q)+w*math.sin(q))*0.62-n*0.06 for q in np.linspace(0,6.283,21)],0.06,n=1).el(c+n*0.03,(0.16,0.16,0.16)).malha('ar',M['aco'],ACO2*0.9,0.018); e=F(0.0)
    for q in np.linspace(0,6.283,7)[:-1]: e.tb([c+(u*math.cos(q)+w*math.sin(q))*0.40,c+(u*math.cos(q)+w*math.sin(q))*0.42+n*0.22],[0.06,0.008])
    return [pl,a,e.malha('es',mat('os',0.4,0.3),np.array(hx('efe6cf')),0.012)]
def capacete_mina(M,d,k=1.0,dy=0.0):
    """capacete de mineiro com vela/lamparina na testa"""
    t=d['pontos']['topo']; c=P3(t[0]+2,t[1]+62*k+dy,0.0); R=0.90*k
    a=F(0.02).fn(lambda P:np.maximum(np.abs(np.linalg.norm((P-c)/V(1,0.98,0.80),axis=-1)-R)-0.05,c[2]+0.12-P[...,2]),c-1.3,c+1.3).fn(lambda P:np.maximum(np.abs(P[...,2]-c[2]-0.13)-0.045,np.hypot(P[...,0]-c[0],P[...,1])-R*1.13),c-1.3,c+1.3).malha('cap',mat('cap',0.4,0.35),np.array(hx('8a6a3a')),0.024)
    l=c+V(-R*0.93,-0.16,0.46); b_=F(0.02).tb([l+V(0.14,0,0),l+V(-0.05,0,0)],[0.17,0.20]).malha('lp',M['ouro'],OURO*0.9,0.016); f=F(0).el(l+V(-0.09,-0.01,0),(0.10,0.15,0.15)).malha('fl',mat('f',0.4,0,emite=2.0),np.array(hx('ffd88a')),0.014); return [a,b_,f]
def troca(d,parte,objs,esc=0.75):
    im,off,tam=render(objs,esc); p=P_(d,parte); p.update(im=im,off=list(off),tam=list(tam))
def novo(d,n,pai,z,piv,objs,esc=0.75):
    im,off,tam=render(objs,esc); d['partes'].append(dict(n=n,pai=pai,piv=[float(x) for x in piv],off=list(off),tam=list(tam),z=z,im=im))
def soma(d,parte,objs,esc=0.75,atras=False): im,off,tam=render(objs,esc); cola(d,parte,im,off,tam,atras)
def salva(d): grava_rig(d)
if __name__=='__main__':
    q=sys.argv[1:]; tem=lambda n: not q or n in q
    if tem('goblin_pai'):
        d=copia('goblin_rei','goblin_pai'); d['altura']=600; verde=faixa(35,75,-6,0.62,0.78); todas(d,verde,('cabeca','braco_f_ant','braco_t_ant','braco_f_sup','braco_t_sup')); todas(d,lambda h:faixa(0,14,120,0.6,0.66,70)(h),('tronco','braco_f_sup','braco_t_sup'))
        M=luz(); troca(d,'arma',martelo(M,P3(*d['pontos']['mao'],-0.40)))
        # barba e sobrancelhas brancas de avô
        bo=d['pontos']['boca']; p=P3(bo[0]+4,bo[1]+14,-0.36); ba=F(0.07); BR=np.array(hx('ece6da'))
        for i in range(7): k=(i-3)/3; ba.tb([p+V(0.10+0.42*max(k,0)-0.05*min(k,0),0.0+0.30*k*-1*0.0-0.22*k*-0.5,0.10+0.12*abs(k)),p+V(0.06+0.40*k,-0.12+0.10*k,-0.22),p+V(0.10+0.30*k,-0.10,-0.72+0.24*abs(k))],[0.13,0.16,0.012])
        soma(d,'cabeca',[ba.malha('ba',M['pano'],lambda v:BR*(0.90+0.10*np.sin(v[:,0]*30))[:,None],0.018)]); salva(d)
    if tem('goblin_xama'):
        d=copia('goblin','goblin_xama'); todas(d,faixa(35,80,8,0.85,0.85),('cabeca','braco_f_ant','braco_t_ant')); todas(d,faixa(0,30,118,0.9,0.75,60),('tronco','braco_f_sup','braco_t_sup')); M=luz(); troca(d,'arma',cajado(M,P3(*d['pontos']['mao'],-0.40)))
        t=d['pontos']['topo']; p=P3(t[0],t[1]+20,0); pe=F(0.02); cs=['d8553a','f0b43a','3aa0c8','f0b43a','d8553a']; o=[]
        for i in range(5): k=(i-2)/2; o.append(F(0.02).tb([p+V(0.40*k,0,-0.10-0.10*k*k),p+V(0.52*k,0,0.26-0.10*abs(k)),p+V(0.66*k,0,0.66-0.22*abs(k))],[0.05,0.125,0.012],achata=((0,1,0),2.2)).malha('pn%d'%i,M['pano'],np.array(hx(cs[i])),0.016))
        o.append(F(0.02).tb([p+V(-0.62,-0.20,-0.22),p+V(-0.30,-0.52,-0.12),p+V(0.25,-0.56,-0.12),p+V(0.62,-0.18,-0.22)],0.07).malha('fita',M['couro'],COURO,0.018)); soma(d,'cabeca',o); salva(d)
    if tem('goblin_guerreiro'):
        d=copia('goblin','goblin_guerreiro'); todas(d,faixa(0,30,0,0.5,0.8,60),('tronco','braco_f_sup','braco_t_sup')); M=luz(); p=P_(d,'braco_t_ant'); m=[p['off'][0]+14,p['off'][1]+p['tam'][1]*0.45]; novo(d,'arma_t','braco_t_ant',12.5,m,rodela(M,P3(m[0],m[1],0.30)))
        t=d['pontos']['topo']; c=P3(t[0]+4,t[1]+70,0.0); R=0.86; ca=F(0.02).fn(lambda P:np.maximum(np.abs(np.linalg.norm((P-c)/V(1,0.98,0.86),axis=-1)-R)-0.05,c[2]+0.20-P[...,2]),c-1.2,c+1.2).malha('el',M['aco'],lambda v:mistura(ACO2,hx('8a5a3a'),sst(0.2,0.9,np.sin(v[:,0]*9)*np.sin(v[:,2]*8))*0.7),0.024); ch=F(0.03)
        for s in(-1,1): ch.tb([c+V(0.0,s*0.62,0.55),c+V(-0.05,s*0.95,0.80),c+V(-0.10,s*0.98,1.20)],[0.14,0.10,0.012])
        soma(d,'cabeca',[ca,ch.malha('ch',mat('os',0.4,0.3),np.array(hx('efe6cf')),0.014)]); salva(d)
    roupa={'batedor':lambda h:faixa(28,75,-62,0.80,0.80,30)(h),'arqueiro':lambda h:faixa(28,75,-62,0.80,0.75,30)(h),'armadilheiro':lambda h:faixa(8,75,95,0.55,0.80,30)(h),'brutamontes':lambda h:h}
    cap={'batedor':None,'arqueiro':1.0,'armadilheiro':None,'brutamontes':0.86}
    for n in ('batedor','arqueiro','armadilheiro','brutamontes'):
        if tem(n+'_mina'):
            d=copia(n,n+'_mina'); 
            if n=='brutamontes': todas(d,faixa(0,20,100,0.5,0.8,50),('tronco','braco_f_sup','braco_t_sup'))
            else: todas(d,roupa[n],('tronco','braco_f_sup','braco_t_sup','capa1','capa2') if n!='batedor' else None)
            M=luz()
            if cap[n]: soma(d,'cabeca',capacete_mina(M,d,cap[n],{'brutamontes':14,'arqueiro':6}[n]))
            salva(d)
        if tem(n+'_fungo') and n!='armadilheiro':
            d=copia(n+'_mina',n+'_fungo'); luz(); f=lambda h:np.dstack([h[...,0],h[...,1]*0.80,h[...,2]*0.92]); todas(d,f)
            def viola(im): a=np.asarray(im).astype(float); a[...,:3]=a[...,:3]*np.array([0.90,0.92,1.08])+np.array([4,0,14]); return Image.fromarray(np.clip(a,0,255).astype(np.uint8),'RGBA')
            for p in d['partes']: p['im']=viola(p['im'])
            for r in d['rostos'].values(): r['im']=viola(r['im'])
            t=d['pontos']['topo']; H=lambda dx,dy,y=-0.4:P3(t[0]+dx,t[1]+dy,y); tr=P_(d,'tronco'); X=lambda fx,fy:P3(tr['off'][0]+fx*tr['tam'][0],tr['off'][1]+fy*tr['tam'][1],-0.55)
            soma(d,'cabeca',cogumelos([(H(30,8),0.24,(0.2,-0.2)),(H(62,30),0.17,(0.6,-0.2)),(H(4,2),0.14,(-0.3,-0.2))])); soma(d,'tronco',cogumelos([(X(0.72,0.22),0.19,(0.5,-0.4)),(X(0.86,0.36),0.13,(0.9,-0.3)),(X(0.40,0.55),0.12,(0,-0.8)),(X(0.62,0.70),0.10,(0.2,-0.9))])); salva(d)
