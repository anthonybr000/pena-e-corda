"""Oficina de bonecos: formas macias por campo de distância -> malha -> Cycles -> atlas + rig.json.
Unidade: 1 = 100 px do quadro mestre. Bicho olha para -x, z para cima, câmera do lado -y."""
import bpy, math, json, os, sys, tempfile
import numpy as np
from mathutils import Vector, Matrix
from skimage import measure
from PIL import Image
import cv2

def hx(s, a=None):
    s=s.lstrip('#'); c=[int(s[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(c)
def lin(c):
    c=np.asarray(c,float); return np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
def V(*a): return np.array(a,float)
def mistura(a,b,k):
    k=np.clip(k,0,1)[...,None] if hasattr(k,'shape') and np.ndim(k)>0 else k
    return np.asarray(a)*(1-k)+np.asarray(b)*k
def sst(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)

# ---------------------------------------------------------------- formas
def rotm(rx=0,ry=0,rz=0):
    return np.array(Matrix.Rotation(math.radians(rz),3,'Z')@Matrix.Rotation(math.radians(ry),3,'Y')@Matrix.Rotation(math.radians(rx),3,'X'))
class F:
    """soma suave de formas"""
    def __init__(s,k=0.12): s.p=[]; s.k=k
    def el(s,c,r,rot=(0,0,0),k=None,op='+'):
        c=V(*c); r=V(*r) if np.ndim(r) else V(r,r,r); R=rotm(*rot)
        def f(P,c=c,r=r,R=R):
            q=(P-c)@R; k0=np.linalg.norm(q/r,axis=-1); k1=np.linalg.norm(q/(r*r),axis=-1)+1e-9
            return k0*(k0-1)/k1
        m=max(r); s.p.append((f,s.k if k is None else k,op,c-m,c+m)); return s
    def cx(s,c,h,ar=0.05,rot=(0,0,0),k=None,op='+'):
        c=V(*c); h=V(*h); R=rotm(*rot)
        def f(P):
            q=np.abs((P-c)@R)-h+ar; return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-ar
        m=np.linalg.norm(h); s.p.append((f,s.k if k is None else k,op,c-m,c+m)); return s
    def tb(s,pts,rs,k=None,op='+',n=6,achata=None):
        """tubo que passa pelos pontos (curva suave), raio interpolado; achata=(eixo,fator)"""
        pts=[V(*p) for p in pts]
        if not np.ndim(rs): rs=[rs]*len(pts)
        if len(pts)>2 and n>1: pts,rs=curva(pts,rs,n)
        A=np.array(pts); Rr=np.array(rs,float)
        def f(P):
            d=np.full(P.shape[:-1],1e9)
            for i in range(len(A)-1):
                a,b=A[i],A[i+1]; ab=b-a; L=ab@ab+1e-12
                h=np.clip(((P-a)@ab)/L,0,1)
                q=P-a-h[...,None]*ab
                if achata is not None:
                    e=V(*achata[0]); e/=np.linalg.norm(e); q=q+(q@e)[...,None]*e*(achata[1]-1)
                d=np.minimum(d,np.linalg.norm(q,axis=-1)-(Rr[i]+(Rr[i+1]-Rr[i])*h))
            return d
        m=Rr.max(); s.p.append((f,s.k if k is None else k,op,A.min(0)-m,A.max(0)+m)); return s
    def fn(s,f,lo,hi,k=None,op='+'):
        s.p.append((f,s.k if k is None else k,op,V(*lo),V(*hi))); return s
    def campo(s,P):
        d=None
        for f,k,op,lo,hi in s.p:
            e=f(P)
            if d is None: d=e; continue
            if op=='+':
                h=np.maximum(k-np.abs(d-e),0)/max(k,1e-6); d=np.minimum(d,e)-h*h*k*0.25
            elif op=='-':
                e=-e; h=np.maximum(k-np.abs(d-e),0)/max(k,1e-6); d=np.maximum(d,e)+h*h*k*0.25
            else:
                h=np.maximum(k-np.abs(d-e),0)/max(k,1e-6); d=np.maximum(d,e)+h*h*k*0.25
        return d
    def malha(s,nome,mat,cor=None,res=0.03,liso=4,ruido=0):
        lo=np.min([q[3] for q in s.p if q[2]=='+'],0)-0.12; hi=np.max([q[4] for q in s.p if q[2]=='+'],0)+0.12
        n=np.ceil((hi-lo)/res).astype(int)+1
        ax=[lo[i]+np.arange(n[i])*res for i in range(3)]
        P=np.stack(np.meshgrid(*ax,indexing='ij'),-1)
        d=np.empty(P.shape[:3])
        for i in range(0,P.shape[0],32): d[i:i+32]=s.campo(P[i:i+32])
        v,f,_,_=measure.marching_cubes(d,0.0,spacing=(res,)*3); v=v+lo
        # alisa a escadinha
        import scipy.sparse as sp
        e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); N=len(v)
        A=sp.coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(N,N)).tocsr(); A.data[:]=1
        g=np.maximum(np.asarray(A.sum(1)).ravel(),1)
        for it in range(liso):
            v=v+0.5*(A@v/g[:,None]-v); v=v-0.52*(A@v/g[:,None]-v)
        return obj(nome,v,f[:,::-1],mat,cor)
def curva(pts,rs,n):
    P=np.array(pts); r=np.array(rs,float); P2=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); r2=np.r_[r[0],r,r[-1]]
    o=[];q=[]
    for i in range(1,len(P2)-2):
        for j in range(n):
            t=j/n; o.append(0.5*((2*P2[i])+(-P2[i-1]+P2[i+1])*t+(2*P2[i-1]-5*P2[i]+4*P2[i+1]-P2[i+2])*t*t+(-P2[i-1]+3*P2[i]-3*P2[i+1]+P2[i+2])*t**3))
            q.append(r2[i]+(r2[i+1]-r2[i])*t)
    o.append(P2[-2]); q.append(r2[-2]); return o,q

def obj(nome,v,f,mat,cor=None):
    me=bpy.data.meshes.new(nome); me.from_pydata(v.tolist(),[],f.tolist()); me.update()
    me.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
    ob=bpy.data.objects.new(nome,me); bpy.context.scene.collection.objects.link(ob)
    if cor is not None:
        c=np.asarray(cor(v) if callable(cor) else np.tile(np.asarray(cor,float),(len(v),1)),float)
        c4=np.c_[lin(c),np.ones(len(v))].astype(np.float32)
        a=me.color_attributes.new('Cor','FLOAT_COLOR','POINT'); a.data.foreach_set('color',c4.ravel())
    me.materials.append(mat); ob['v']=0
    ob_v[ob.name]=v
    return ob
ob_v={}

# ---------------------------------------------------------------- cena
def cena(yaw=28,pitch=9,amostras=40,mundo=0.62,contra=700,chave=1250):
    bpy.ops.wm.read_factory_settings(use_empty=True); ob_v.clear()
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'
    sc.cycles.samples=amostras; sc.cycles.use_denoising=True; sc.cycles.max_bounces=4; sc.cycles.diffuse_bounces=2
    sc.cycles.use_adaptive_sampling=True; sc.cycles.adaptive_threshold=0.03
    sc.render.film_transparent=True; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
    sc.view_settings.view_transform='Standard'; sc.render.resolution_percentage=100
    sc.render.threads_mode='FIXED'; sc.render.threads=2; sc.render.use_persistent_data=False
    w=bpy.data.worlds.new('m'); sc.world=w; w.use_nodes=True
    bg=w.node_tree.nodes['Background']; bg.inputs[0].default_value=(*lin((0.86,0.87,1.0)),1); bg.inputs[1].default_value=mundo
    y=math.radians(yaw); p=math.radians(pitch)
    fr=V(-math.sin(y)*math.cos(p),-math.cos(y)*math.cos(p),math.sin(p))   # do alvo para a câmera
    dirx=V(math.cos(y),-math.sin(y),0); up=np.cross(dirx,-fr); up=-up if up[2]<0 else up
    C.update(fr=fr,rt=dirx,up=up)
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
    cam.clip_end=200
    M=Matrix.Identity(4)
    for i in range(3): M[i][0]=dirx[i]; M[i][1]=up[i]; M[i][2]=fr[i]
    C['M']=M; C['cam']=co
    # luz no referencial da câmera: principal de cima-esquerda, enchimento e contraluz frio
    def luz(d,en,tam,cor):
        l=bpy.data.lights.new('l','AREA'); l.energy=en; l.size=tam; l.color=tuple(lin(cor)); o=bpy.data.objects.new('l',l); sc.collection.objects.link(o)
        pos=dirx*d[0]+up*d[1]+fr*d[2]+V(0,0,1.5); o.location=pos
        o.rotation_euler=(Vector(V(0,0,1.5))-Vector(pos)).to_track_quat('-Z','Y').to_euler()
    luz((-7,8,9),chave,5,(1,0.97,0.91)); luz((8,2,7),260,7,(0.88,0.9,1)); luz((5,7,-8),contra,4,(0.8,0.86,1))
C={}
def proj(p):
    p=np.asarray(p,float); return np.stack([p@C['rt']*100,-(p@C['up'])*100],-1)

def mat(nome='m',rug=0.42,brilho=0.35,metal=0.0,emite=0.0,cor=None,sss=0.0,alfa=1.0):
    m=bpy.data.materials.new(nome); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    if cor is None:
        a=nt.nodes.new('ShaderNodeVertexColor'); a.layer_name='Cor'; saida=a.outputs[0]
        nt.links.new(saida,b.inputs['Base Color'])
        if emite: nt.links.new(saida,b.inputs['Emission Color'])
    else:
        b.inputs['Base Color'].default_value=(*lin(cor),1)
        if emite: b.inputs['Emission Color'].default_value=(*lin(cor),1)
    b.inputs['Roughness'].default_value=rug; b.inputs['Coat Weight'].default_value=brilho; b.inputs['Coat Roughness'].default_value=0.25
    b.inputs['Metallic'].default_value=metal; b.inputs['Emission Strength'].default_value=emite
    if sss: b.inputs['Subsurface Weight'].default_value=sss; b.inputs['Subsurface Radius'].default_value=(0.12,0.05,0.03)
    if alfa<1: b.inputs['Alpha'].default_value=alfa
    return m

def mostra(objs):
    s={o.name for o in objs}
    for o in bpy.context.scene.objects:
        if o.type=='MESH': o.hide_render=o.name not in s
def limites(objs,folga=5):
    p=np.concatenate([proj(ob_v[o.name]) for o in objs]); lo=np.floor(p.min(0)-folga); hi=np.ceil(p.max(0)+folga); return lo,hi
_tmp=tempfile.mktemp(suffix='.png')
def render(objs,esc=0.75,lim=None,folga=5):
    """devolve (imagem RGBA, off, tam) em px do quadro mestre"""
    lo,hi=lim if lim is not None else limites(objs,folga); lo=np.floor(np.asarray(lo,float)); hi=np.ceil(np.asarray(hi,float))
    w,h=hi-lo; W,H=max(1,int(round(w*esc))),max(1,int(round(h*esc)))
    mostra(objs); sc=bpy.context.scene; sc.render.resolution_x=W; sc.render.resolution_y=H
    c=(lo+hi)/2; pos=C['rt']*c[0]/100+C['up']*(-c[1]/100)+C['fr']*30
    M=C['M'].copy()
    for i in range(3): M[i][3]=pos[i]
    C['cam'].matrix_world=M; C['cam'].data.ortho_scale=max(W,H)/esc/100
    sc.render.filepath=_tmp; bpy.ops.render.render(write_still=True)
    return Image.open(_tmp).convert('RGBA').copy(),(lo[0],lo[1]),(w,h)

def contorno(im,px=2.2,cor=(32,26,44),forca=0.95):
    """linha escura em volta, como nos ícones"""
    a=np.asarray(im).astype(np.float32); al=a[...,3]/255
    d=cv2.distanceTransform((al<0.5).astype(np.uint8),cv2.DIST_L2,5)
    o=np.clip(px+0.5-d,0,1)*forca; o=np.maximum(o,al)
    out=np.zeros_like(a); k=al/np.maximum(o,1e-5)
    for i in range(3): out[...,i]=a[...,i]*k+cor[i]*(1-k)
    out[...,3]=o*255; return Image.fromarray(np.clip(out,0,255).astype(np.uint8),'RGBA')

def empacota(itens,larg,alt,folga=2):
    """prateleiras simples; itens: {nome:(w,h)} -> {nome:(x,y)}; None se não couber"""
    from operator import itemgetter
    livres=[(0,0,larg,alt)]; out={}
    for n,(w,h) in sorted(itens.items(),key=lambda q:-max(q[1])*1000-min(q[1])):
        W,H=w+folga,h+folga; best=None
        for r in livres:
            if r[2]>=W and r[3]>=H:
                s=min(r[2]-W,r[3]-H)
                if best is None or s<best[0]: best=(s,r)
        if best is None: return None
        x,y=best[1][0],best[1][1]; out[n]=(x+1,y+1); novo=[]
        for r in livres:
            if x>=r[0]+r[2] or x+W<=r[0] or y>=r[1]+r[3] or y+H<=r[1]: novo.append(r); continue
            if x>r[0]: novo.append((r[0],r[1],x-r[0],r[3]))
            if x+W<r[0]+r[2]: novo.append((x+W,r[1],r[0]+r[2]-x-W,r[3]))
            if y>r[1]: novo.append((r[0],r[1],r[2],y-r[1]))
            if y+H<r[1]+r[3]: novo.append((r[0],y+H,r[2],r[1]+r[3]-y-H))
        livres=[r for i,r in enumerate(novo) if not any(j!=i and q[0]<=r[0] and q[1]<=r[1] and q[0]+q[2]>=r[0]+r[2] and q[1]+q[3]>=r[1]+r[3] and (q!=r or j<i) for j,q in enumerate(novo))]
    return out
PERS='/home/claude/wt/sprites/art/pers/'
def monta_atlas(nome,altura,partes,rostos,pontos,gelo,esc=0.75,util_de=None,tam=((512,256),(512,512),(1024,512),(1024,1024)),pasta=None):
    """partes: lista de dicts com n,pai,piv,off,tam,z,(sola),im ; rostos: {nome:(im,off,tam)}"""
    d0=json.load(open(PERS+(util_de or nome)+'/rig.json')); at0=Image.open(PERS+(util_de or nome)+'/atlas.png').convert('RGBA')
    ims={'p_'+p['n']:p['im'] for p in partes}; ims.update({'r_'+k:v[0] for k,v in rostos.items()})
    for k,r in d0['util'].items(): ims['u_'+k]=at0.crop((r[0],r[1],r[0]+r[2],r[1]+r[3]))
    for W,H in tam:
        pos=empacota({k:i.size for k,i in ims.items()},W,H)
        if pos: break
    assert pos,'não coube '+nome
    A=Image.new('RGBA',(W,H),(0,0,0,0))
    for k,i in ims.items(): A.paste(sangra(i),pos[k])
    reg=lambda k:[pos[k][0],pos[k][1],ims[k].width,ims[k].height]
    f1=lambda v:[round(float(x),1) for x in v]
    J={'nome':nome,'altura':altura,'atlas':[W,H],'esc':esc,'partes':[],'rostos':{},'pontos':{k:f1(v) for k,v in pontos.items()},'gelo':[[g[0],round(float(g[1]),1),round(float(g[2]),1)] for g in gelo],'util':{}}
    for p in partes:
        q={'n':p['n'],'pai':p['pai'],'piv':f1(p['piv']),'off':[int(v) for v in p['off']],'tam':[int(v) for v in p['tam']],'z':p['z'],'reg':reg('p_'+p['n'])}
        if 'sola' in p: q['sola']=f1(p['sola'])
        J['partes'].append(q)
    for k,(im,off,t) in rostos.items(): J['rostos'][k]={'off':[int(v) for v in off],'tam':[int(v) for v in t],'reg':reg('r_'+k)}
    for k in d0['util']: J['util'][k]=reg('u_'+k)
    ds=(pasta or PERS)+nome+'/'; os.makedirs(ds,exist_ok=True)
    A.save(ds+'atlas.png',optimize=True); json.dump(J,open(ds+'rig.json','w'),ensure_ascii=False); print(nome,(W,H),len(partes)); return J
def sangra(im):
    """cor da borda vaza para os pixels transparentes (sem franja escura no filtro)"""
    a=np.asarray(im.convert('RGBA')).copy(); m=(a[...,3]<8).astype(np.uint8)
    if m.all() or not m.any(): return im
    _,lab=cv2.distanceTransformWithLabels(m,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
    ys,xs=np.where(m==0); L=np.zeros(lab.max()+1,int); L[lab[ys,xs]]=np.arange(len(ys))
    k=L[lab]; a[...,:3]=np.where(m[...,None]>0,a[ys[k],xs[k]][...,:3],a[...,:3]); return Image.fromarray(a,'RGBA')
