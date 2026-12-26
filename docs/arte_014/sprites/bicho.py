import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from b3 import *
from rosto import arr
class Bicho:
    def __init__(s,nome,altura,pasta=None): s.nome=nome; s.alt=altura; s.p=[]; s.caras={}; s.pt={}; s.gelo=[]; s.dep=pasta
    def parte(s,n,pai,z,piv,objs,sola=None,longe=False,some=None):
        """some=(ponto,direção,a,b): a peça some aos poucos entre a e b (unidades) ao longo da direção, para casar com a de baixo"""
        s.p.append(dict(some=some,n=n,pai=pai,z=z,piv=proj(V(*piv)),objs=objs,longe=longe,**({'sola':proj(V(*sola))} if sola is not None else {})))
    def monta(s,esc=0.75,util_de='lobo',tons=None,partes=None):
        P=[]; ros={}
        for p in s.p:
            objs=p['objs']+(s.caras.get('',[]) if p['n']=='cabeca' else [])
            lim=None
            if p['n']=='cabeca':
                L=[limites(p['objs']+o) for o in s.caras.values()] or [limites(objs)]; lim=(np.min([l[0] for l in L],0),np.max([l[1] for l in L],0))
            im,off,tam=render(objs,esc,lim)
            if p['longe']: im=sombreia(im)
            if p['some']: im=esmaece(im,off,tam,*p['some'])
            q={k:v for k,v in p.items() if k not in('objs','longe','some')}; q.update(im=im,off=off,tam=tam); P.append(q)
            if p['n']=='cabeca':
                for k,o in s.caras.items():
                    if k=='': continue
                    im2,_,_=render(p['objs']+o,esc,lim); im2=esmaece(im2,off,tam,*p['some']) if p['some'] else im2; A,B=arr(im),arr(im2); d=(np.abs(A-B).max(-1)>14)&(B[...,3]>8)
                    d=cv2.morphologyEx(d.astype(np.uint8),cv2.MORPH_OPEN,np.ones((2,2),np.uint8)); ys,xs=np.where(d); f=2
                    x0,x1=max(0,xs.min()-f),min(im.width,xs.max()+1+f); y0,y1=max(0,ys.min()-f),min(im.height,ys.max()+1+f); ex,ey=tam[0]/im.width,tam[1]/im.height
                    ros[k]=(im2.crop((x0,y0,x1,y1)),(off[0]+x0*ex,off[1]+y0*ey),((x1-x0)*ex,(y1-y0)*ey))
        return grava(s.dep or s.nome,s.alt,P,ros,{k:proj(V(*v)) for k,v in s.pt.items()},[[g[0],*proj(V(*g[1]))] for g in s.gelo],esc,util_de)
def desloca(o,d):
    v=ob_v[o.name]+V(*d); ob_v[o.name]=v; o.data.vertices.foreach_set('co',v.astype(np.float32).ravel()); o.data.update(); return o
def esmaece(im,off,tam,p,d,a,b):
    q=proj(V(*p)); e=proj(V(*p)+V(*d))-q; e/=np.linalg.norm(e); m=arr(im); Y,X=np.mgrid[0:im.height,0:im.width]; x=off[0]+(X+.5)*tam[0]/im.width-q[0]; y=off[1]+(Y+.5)*tam[1]/im.height-q[1]
    m[...,3]*=sst(a*100,b*100,x*e[0]+y*e[1]); return Image.fromarray(np.clip(m,0,255).astype(np.uint8),'RGBA')
def sombreia(im,k=(0.80,0.80,0.90)):
    a=arr(im); a[...,:3]*=np.array(k); return Image.fromarray(np.clip(a,0,255).astype(np.uint8),'RGBA')
def grava(nome,alt,P,ros,pts,gelo,esc,util_de):
    d0=json.load(open('/home/claude/tmp/spr/orig_pers/%s/rig.json'%util_de)); A0=Image.open('/home/claude/tmp/spr/orig_pers/%s/atlas.png'%util_de).convert('RGBA'); uq=['sombra','po','cristal','estrela','fio','branco']
    d=dict(nome=nome,pasta=nome,altura=alt,esc=esc,partes=P,rostos={k:dict(im=v[0],off=list(v[1]),tam=list(v[2])) for k,v in ros.items()},pontos={k:[round(float(x),1) for x in v] for k,v in pts.items()},gelo=[[g[0],round(float(g[1]),1),round(float(g[2]),1)] for g in gelo],util={})
    d['util_im']={k:A0.crop((r[0],r[1],r[0]+r[2],r[1]+r[3])) for k,r in d0['util'].items() if k in uq}
    from rigs import grava_rig
    o=dict(nome=nome,altura=alt,atlas=[0,0],esc=esc); o.update({k:v for k,v in d.items() if k not in o}); grava_rig(o); return o

def olho(c,d,r,iris,pele,estado='',lado=1,cima=0.30,tilt=0.30,achata=0.72,pup=0.40,nome='o',branco=False,cil=(38,28,34),baixo=0.0):
    """olho de bicho embutido na cabeça. c centro, d para onde olha, r raio. lado=+1 olho de cá (y<0), -1 de lá.
    tilt>0 = pálpebra desce para o focinho (bravo); <0 = triste"""
    c=V(*c); d=V(*d); d/=np.linalg.norm(d); up=V(0,0,1)-d*d[2]; up/=np.linalg.norm(up); fr=np.cross(up,d); fr=fr if fr[0]<0 else -fr     # fr aponta para o focinho (-x)
    M=mat('olho',0.18,0.75); Mp=mat('palp',0.45,0.25); Mb=mat('br',0.2,0.3,emite=0.9,cor=(1,1,1)); o=[]; cil=tuple(x/255 for x in cil)
    base=lambda k,dd=0.0: F(0.02).fn(lambda P:(lambda q:(np.linalg.norm(np.stack([q@fr/(0.94),q@up,q@d/achata],-1),axis=-1)-r*k)*achata)(P-c-d*dd),c-r*1.35,c+r*1.35)
    if estado in('','brava','triste'):
        def cor(v):
            q=(v-c)/r; x=q@fr; y=q@up; f=q@d; R=np.hypot(x-0.10,y+0.02); ci=np.array(iris); k=np.tile(np.array(hx('241c26')),(len(v),1))
            if branco: k=np.where((np.hypot(x,y)<0.90)[:,None],np.array(hx('fbf7f2')),k)
            i=(R<0.70)&(f>0); lum=np.clip(0.72-0.55*y,0.35,1.25)[:,None]; k=np.where(i[:,None],np.clip(ci*lum,0,1),k); k=np.where(((R<pup)&(f>0))[:,None],np.array(hx('140e16')),k); 
            return np.where(((R>0.70)&(R<0.76)&(f>0))[:,None],np.array(hx('181119')),k)
        o.append(base(1.0).malha(nome+'b',M,cor,r/22,2))
        s=1.0
        o.append(F().el(c+d*r*achata*0.86+up*r*0.36+fr*r*0.02,(r*0.20,r*0.20,r*0.24)).malha(nome+'h',Mb,None,r/14,1)); o.append(F().el(c+d*r*achata*0.80-up*r*0.34+fr*r*0.36,r*0.09).malha(nome+'h2',Mb,None,r/22,1))
        cm,tl={'':(cima,tilt),'brava':(min(0.52,cima+0.13),tilt+0.30),'triste':(cima+0.04,-0.45)}[estado]
        yc=1.0-2*cm
        def casca(P,inv=False):
            q=P-c; x=q@fr/r; y=q@up/r; f=q@d/r; sd=(np.linalg.norm(np.stack([x/0.94,y,f/achata],-1),axis=-1)-1.13)*r*achata; cut=(yc-tl*x-y+0.16*(1-x*x)*-1)*r*0.8; return np.maximum(sd,cut)
        def corp(v):
            q=(v-c)/r; x=q@fr; y=q@up; cut=y-(yc-tl*x-0.16*(1-x*x)); f=q@d; k=(cut<0.13)&(f>-0.15); pl=pele(v) if callable(pele) else np.tile(np.array(pele),(len(v),1)); return np.where(k[:,None],np.array(cil),pl)
        o.append(F(0.02).fn(casca,c-r*1.35,c+r*1.35).malha(nome+'p',Mp,corp,r/24,3))
        if baixo: pass
    else:
        o.append(base(1.05).malha(nome+'f',Mp,pele,r/16,2)); S_=lambda x,y:c+fr*x*r+up*y*r+d*r*achata*1.06*math.sqrt(max(0.02,1-(x/1.05)**2*0.9-(y/1.05)**2*0.9)); T=[hx('2a1d24')]
        if estado=='pisca': pts=[S_(x,-0.10-0.36*(1-(x/0.85)**2)) for x in np.linspace(-0.82,0.82,9)]; rs=[r*0.07]+[r*0.12]*7+[r*0.07]
        else: pts=[S_(-0.72,0.42),S_(-0.1,0.24),S_(0.55,0.02),S_(-0.1,-0.20),S_(-0.72,-0.42)]; rs=[r*0.09,r*0.13,r*0.13,r*0.13,r*0.09]
        o.append(F(0.01).tb(pts,rs,n=1 if estado=='dor' else 2).malha(nome+'t',mat('lin',0.4,0.3),T[0],r/18,2))
    return o
def poligono(P,poly,meia,plano,folga=0.0):
    """chapa fina recortada: poly em (x,z); plano=(y0,ax,az) dá a inclinação; meia = metade da espessura"""
    x=np.stack([P[...,0],P[...,2]],-1); d=np.full(x.shape[:-1],1e9); s=np.ones(x.shape[:-1]); poly=np.asarray(poly,float)
    for i in range(len(poly)):
        a=poly[i]; b=poly[i-1]; e=b-a; w=x-a; t=np.clip((w@e)/(e@e+1e-12),0,1); d=np.minimum(d,((w-t[...,None]*e)**2).sum(-1))
        c1=x[...,1]>=a[1]; c2=x[...,1]<b[1]; c3=e[0]*w[...,1]>e[1]*w[...,0]; al=(c1&c2&c3)|(~c1&~c2&~c3); s=np.where(al,-s,s)
    y=plano[0]+plano[1]*P[...,0]+plano[2]*P[...,2]; return np.maximum(s*np.sqrt(d)-folga,np.abs(P[...,1]-y)-meia)
