import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from rigs import *
CORDA=hx('e3c48d'); CORDA2=hx('b08a55'); CHUMBO=hx('6b7488')
def fio(nome,pts,r,mat_,cor=None):
    cu=bpy.data.curves.new(nome,'CURVE'); cu.dimensions='3D'; cu.bevel_depth=1.0; cu.bevel_resolution=3
    s=cu.splines.new('POLY'); s.points.add(len(pts)-1); rr=r if np.ndim(r) else [r]*len(pts)
    for i,p in enumerate(pts): s.points[i].co=(*p,1); s.points[i].radius=rr[i]
    o=bpy.data.objects.new(nome,cu); bpy.context.scene.collection.objects.link(o)
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
    v=np.array([x.co[:] for x in me.vertices]); f=[list(p.vertices) for p in me.polygons]
    m2=bpy.data.meshes.new(nome); m2.from_pydata(v.tolist(),[],f); m2.polygons.foreach_set('use_smooth',np.ones(len(f),bool)); m2.materials.append(mat_)
    ob=bpy.data.objects.new(nome,m2); bpy.context.scene.collection.objects.link(ob); ob_v[ob.name]=v; return ob
def bola(p,r,M,nome='peso'):
    o=F().el(p,(r,r,r*1.12)).malha(nome,M,CHUMBO,max(0.012,r/9),2); return o
def sino(prof,alt,z0,x0=0,y0=0,n=9,giro=1.15,achata=0.7,rc=0.032,pesos=7,rp=0.12,recorte=0.10):
    """rede pendurada: prof(h 0..1)->raio; cordas em duas famílias inclinadas"""
    M=mat('corda',0.7,0.05,cor=CORDA); M2=mat('corda2',0.7,0.05,cor=CORDA2); C2=mat('chumbo',0.28,0.5,0.35); o=[]
    def pt(h,a): r=prof(h); s=1-recorte*(1-abs(math.sin(a*pesos/2)))*max(0,(h-0.75)/0.25); return V(x0+math.cos(a)*r,y0+math.sin(a)*r*achata,z0-h*alt*s)
    for s in (1,-1):
        for i in range(n*2):
            a0=i*math.pi/n; ps=[pt(h,a0+s*giro*h) for h in np.linspace(0,1,22)]
            for k in range(0,21,3):   # trechos de trás mais escuros
                tr=ps[k:k+4]; atras=np.mean([p[1] for p in tr])>y0+0.01
                o.append(fio('f',tr,rc*(0.85 if atras else 1),M2 if atras else M))
    o.append(fio('barra',[pt(1,a) for a in np.linspace(0,2*math.pi,60)],rc*1.45,M))
    for i in range(pesos):
        a=math.pi*(2*i+1)/pesos+0.3; p=pt(1,a); o.append(bola(p+V(0,-0.02,-rp*0.6),rp,C2))
    return o
def junta_obs(o): return o
def roda(o_ab,seed=3,R=1.0,n=16,pesos=8,rc=0.024):
    """rede aberta vista de frente, com o quanto abriu (0..1)"""
    M=mat('corda',0.7,0.05,cor=CORDA); C2=mat('chumbo',0.28,0.5,0.35); o=[]; ab=o_ab
    def pt(q,a):
        r=R*(0.16+0.84*ab)*q**(0.9)*(1-0.10*(1-abs(math.cos(a*pesos/2)))*(q**3))
        r*=1+0.22*(1-ab)*math.sin(3*a+1.0)*q
        return V(math.cos(a)*r,(1-ab)*0.5*(1-q)-0.04*math.sin(q*3),math.sin(a)*r)
    tw=1.05+0.8*(1-ab)
    for s in (1,-1):
        for i in range(n):
            a0=2*math.pi*i/n; o.append(fio('f',[pt(q,a0+s*tw*q) for q in np.linspace(0.06,1,18)],rc*(1.0 if ab>.5 else 1.1),M))
    for q in (0.36,0.68): o.append(fio('an',[pt(q,a) for a in np.linspace(0,2*math.pi,70)],rc,M))
    o.append(fio('b',[pt(1,a) for a in np.linspace(0,2*math.pi,80)],rc*1.6,M))
    o.append(F().el((0,-0.05,0),0.085).malha('no',mat('no',0.6,0.1),hx('b88a4e'),0.012))
    for i in range(pesos):
        a=2*math.pi*i/pesos; p=pt(1,a); k=1.02+0.05*(1-ab); o.append(bola(V(p[0]*k,p[1]-0.08,p[2]*k),0.095,C2))
    return o
def bola_rede():
    """rede ainda enrolada: trouxa de corda com os pesos pendendo"""
    M=mat('corda',0.7,0.05,cor=CORDA); M2=mat('corda2',0.7,0.05,cor=hx('c9a566')); C2=mat('chumbo',0.28,0.5,0.35); o=[]
    o.append(F(0.1).el((0,0,0),(0.40,0.36,0.34)).malha('miolo',mat('mm',0.8,0.0),hx('a07a45'),0.02))
    rg=np.random.default_rng(2)
    for i in range(9):
        ax=rg.normal(size=3); ax/=np.linalg.norm(ax); u=np.cross(ax,V(0.3,0.9,0.2)); u/=np.linalg.norm(u); w=np.cross(ax,u)
        o.append(fio('v',[(u*math.cos(a)+w*math.sin(a))*V(0.43,0.39,0.37)*(1+0.02*i/9) for a in np.linspace(0,2*math.pi,40)],0.042,M if i%2 else M2))
    for i,(x,z) in enumerate([(-0.62,-0.22),(-0.42,-0.62),(0.02,-0.72),(0.55,-0.45),(0.66,0.1),(0.35,0.55),(-0.5,0.42)]):
        o.append(fio('c',[(x*0.6,-0.2,z*0.6),(x*0.85+0.03,-0.22,z*0.8),(x,-0.2,z)],0.03,M)); o.append(bola((x,-0.2,z),0.10,C2))
    return o
quais=sys.argv[1:]
if not quais or 'mao' in quais:
    d=json.load(open('/home/claude/tmp/spr/orig_pers/armadilheiro/rig.json'))
    os.system('cp /home/claude/tmp/spr/orig_pers/armadilheiro/{atlas.png,rig.json} '+PERS+'armadilheiro/') if 'zera' in quais else None
    d=abre_rig('armadilheiro')
    cena(0,12,64); up=lambda x,y: V(x/100,0,(-y/100)/math.cos(math.radians(12)))
    c=up(-94,-232)
    o=sino(lambda h:0.10+0.05*max(0,1-h*9)+0.42*sst(0.06,1.0,np.array(h))**1.0,1.42,c[2],c[0],0,n=7,giro=0.9,rc=0.030,pesos=6,rp=0.105)
    im,off,tam=render(o,0.75); poe(d,'arma_t',im,off,tam,[-96.9,-217.9],z=8)
    # laço de corda na outra mão, no lugar do porrete
    M=mat('corda',0.65,0.08,cor=hx('d2a869')); M2=mat('corda2',0.65,0.08,cor=hx('a87c45')); o=[]; c=up(-30,-186)
    for i in range(5):
        w=0.22+0.035*i; h=0.40+0.05*((i*2)%5); dx=-0.02+0.03*((i*3)%5-2); y=-0.14+0.07*i
        o.append(fio('l',[V(c[0]+dx+w*math.sin(a),y,c[2]-h+h*math.cos(a)+0.04) for a in np.linspace(0,2*math.pi,50)],0.044,M if i%2==0 else M2))
    o.append(fio('ponta',[V(c[0]+0.05,-0.2,c[2]),V(c[0]+0.22,-0.22,c[2]-0.35),V(c[0]+0.19,-0.2,c[2]-0.75),V(c[0]+0.27,-0.2,c[2]-1.0)],0.042,M))
    o.append(F().el((c[0]+0.27,-0.2,c[2]-1.0),0.075).malha('no',mat('no',0.6,0.1),hx('a87c45'),0.012))
    im,off,tam=render(o,0.75); poe(d,'arma',im,off,tam,[-34.1,-187.3])
    grava_rig(d)
if not quais or 'voo' in quais:
    T=256; tiras=[]
    cena(0,0,48); o=bola_rede(); L=100/0.82
    lim=((-L,-L),(L,L)); tiras.append(render(o,T/(2*L),lim)[0])
    for ab in (0.28,0.66,1.0): tiras.append(render(roda(ab),T/(2*L),lim)[0])
    # caída sobre o alvo: um sino com ombros, da altura do Arch
    o=sino(lambda h:0.03+0.60*math.sqrt(min(1,h/0.34)*(2-min(1,h/0.34)))+0.24*h**2,1.9,1.0,n=9,giro=1.0,rc=0.028,pesos=8,rp=0.085,achata=0.6,recorte=0.05)
    tiras.append(render(o,T/(2*L),lim)[0])
    A=Image.new('RGBA',(T*5,T)); [A.paste(sangra(contorno(t,1.4,(70,46,26),0.8)),(i*T,0)) for i,t in enumerate(tiras)]
    A.save('/home/claude/wt/sprites/art/rede.png',optimize=True); print('rede')
