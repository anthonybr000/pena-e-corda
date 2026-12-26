import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from rosto import *
import json
OR='/home/claude/tmp/spr/orig_ret/retrato_'; ART='/home/claude/wt/sprites/art/retrato_'
CAST=dict(brown=(98,54,36))
# E1 = olho da esquerda da imagem, E2 = o da direita; o nariz fica entre os dois
G={
 'arch':dict(E1=(187.5,160,16.5,24.5),E2=(249.5,156.5,13,24),B=(217.5,202,15.5,-0.0),sob=(98,54,36),w=7.0,velha=[(247,122,15,7.5),(195,125,11,6)]),
 'oren':dict(E1=(191,164,10.5,13),E2=(240.5,162,9,13.5),B=None,sob=(250,248,246),w=13,velha=[(184.5,140.5,27,12.5),(244,137,24,12.5)],alto=6),
 'bram':dict(E1=(90.5,176,12.8,24.6),E2=(157.5,180,19.4,24.6),B=(124.5,228.5,16,0.08),sob=(56,40,36),w=8.5,velha=[(94,132,17,11),(160,135.5,23,11)],barba=1),
 'iris':dict(E1=(74,180,15.2,29),E2=(147.5,185,22,29),B=(112,241,18,0.08),sob=(150,42,36),w=8.0,velha=[(77.5,130.5,18,12),(136,139,13,9)]),
 'malva':dict(E1=(106,154,12.6,25),E2=(164.5,157.5,19.6,25),B=(136,203,15.5,0.06),sob=(58,42,40),w=7.0,velha=[(109,117,15,9),(166,121,22,9)]),
 'nico':dict(E1=(89,197.5,14.0,27.8),E2=(158,202.5,22,28.2),B=(123,250,16.5,0.08),sob=(128,62,32),w=8.0,velha=[(92.5,157.5,16,10),(160.5,160,22,10)]),
 'cardo':dict(E1=(75.5,188.5,13.6,24.6),E2=(140,191.5,20,24.6),B=None,sob=(84,48,140),w=9.0,velha=[]),
 'goblin_rei':dict(E1=(68.5,183,13.6,23.2),E2=(138,191.5,20.6,25.6),B=None,sob=(44,48,44),w=9.0,velha=[(70,152,17,20),(138,155,31,19)],nariz=(94,201,32,30)),
 'teodor':dict(E1=(96,206,11,20),E2=(160,206.5,17,23),B=(129.5,250,15.5,0.05),sob=(150,160,180),w=8.0,velha=[],elmo=1,barba=2),
 'guarda':dict(E1=(96,206,11,20),E2=(160,206.5,17,23),B=(129.5,250,16,0.05),sob=(86,50,38),w=8.0,velha=[],elmo=1),
 'pirata':dict(E1=(75.5,175,15.2,27),E2=(152.5,180,22.6,27),B=(115.5,236.5,19,0.08),sob=(40,32,34),w=10.0,velha=[],corte=[(30,120),(40,126),(75,146),(120,152.5),(170,151.5),(220,147),(295,121),(340,100)]),
 'tome':dict(E1=(194,163.5,10.6,18.6),E2=(248.5,159.5,9.2,18.2),B=(222,200,14,-0.03),sob=(84,54,40),w=6.5,velha=[(193.5,135,17,7.5),(246.5,131.5,12.5,8)],boca_escura=1),
 'ilda':dict(E1=(205,157.5,10.6,18.6),E2=(264,153.5,9.6,19),B=(237.5,194,14.5,0.0),sob=(236,230,232),w=7.0,velha=[],oculos=1),
 'rei':dict(E1=(93.5,161,12.8,23.2),E2=(154,165,18.8,24.6),B=None,sob=(250,248,246),w=8.5,velha=[(97,119.5,15,9),(157.5,123,21,10)]),
 'batedor':dict(E1=(90.5,173,12.8,23.2),E2=(158,177.5,19.6,23.8),B=None,sob=(56,40,36),w=8.5,velha=[(94,142.5,16,16),(158.5,146,25,15)]),
}
ELMO=[(40,181),(52,184),(95,188.5),(140,191.5),(172,192),(210,190),(245,187),(295,180),(330,174)]
def abre(n,e=''): return Image.open(OR+n+('_'+e if e else '')+'.png').convert('RGBA')
def cabelo(T,g):
    a=np.clip(T.a[...,:3],0,255).astype(np.uint8); hsv=cv2.cvtColor(a,cv2.COLOR_RGB2HSV).astype(int); lab=cv2.cvtColor(a,cv2.COLOR_RGB2LAB).astype(int); Y,X=np.mgrid[0:T.h,0:T.w]
    e=np.zeros((T.h,T.w),bool)
    for k in('E1','E2'):
        x,y,rx,ry=g[k]; e|=((X-x)/(rx*1.12))**2+((Y-y)/(ry*1.08))**2<=1
    x,y,rx,ry=g['E2']; anel=(((X-x)/(rx*1.6))**2+((Y-y)/(ry*1.35))**2<=1)&~e&(T.a[...,3]>250)
    ref=np.median(lab[anel],0); d=np.sqrt(((lab[...,0]-ref[0])*0.55)**2+((lab[...,1]-ref[1])*1.6)**2+((lab[...,2]-ref[2])*1.3)**2); m=((d>34)&~e).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((3,3),np.uint8)); n,L,st,_=cv2.connectedComponentsWithStats(m); o=np.zeros_like(m)
    for i in range(1,n):
        if st[i,4]>420: o|=(L==i).astype(np.uint8)
    for (vx,vy,vrx,vry) in g['velha']: o[((X-vx)/vrx)**2+((Y-vy)/vry)**2<=1]&=0      # a sobrancelha antiga não é cabelo
    return o>0
# expressão: (pálpebra cima, inclinação, sobrancelha dentro, meio, fora [px acima do olho, em raios-y], boca, boca falando)
EXP={
 'bravo':(0.24,0.36,(-0.06,0.24,0.50),'brava','rosna'),
 'serio':(0.20,0.12,(0.14,0.36,0.32),'reta','oh'),
 'desafio':(0.13,0.22,(0.12,0.40,0.48),'torta','oh'),
 'triste':(0.17,-0.36,(0.62,0.52,0.10),'triste','falatriste'),
 'surpreso':(0.0,0.0,(0.62,0.92,0.62),'o','grito'),
 'medo':(0.0,0.0,(0.78,0.66,0.26),'oh','grito'),
 'dor':(0.10,-0.42,(0.70,0.52,0.02),'grito','grito'),
 'feliz':(0.0,0.0,(0.42,0.74,0.38),'feliz','ri'),
}
def pinta(n,emo,est=''):
    """est: '' parado, 'fala', 'pisca'"""
    g=G[n]; cobre=g['B'] is None; base=abre(n)
    if est=='fala' and cobre:      # só a boca vem do retrato falando; a testa fica como estava
        A,B=arr(base),arr(abre(n,'fala')); yk=g['E2'][1]+(g['E2'][3]*0.55 if n!='goblin_rei' else 8); k=np.clip((np.arange(360)-yk)/4,0,1)[:,None,None]; base=img(A*(1-k)+B*k)
    T=Tela(base); Y,X=np.mgrid[0:T.h,0:T.w]
    if g.get('corte') or g.get('elmo'):
        c=np.array(g.get('corte') or ELMO,float); T.prot|=Y<np.interp(X[0],c[:,0],c[:,1])[None,:]
    if g.get('elmo'): T.prot|=((X>=105)&(X<=126)&(Y<227))|((X<=82)&(Y<250)&(X>40)&(Y>180))|((X>=236)&(X<=270)&(Y<261))
    if g.get('oculos'):    # aro dos óculos fica por cima
        a=T.a; T.prot|=cv2.dilate(((a[...,0]>150)&(a[...,2]<120)&(a[...,1]>95)&(np.abs(X-235)<62)&(np.abs(Y-156)<34)).astype(np.uint8),np.ones((2,2),np.uint8))>0
    if n in('teodor','pirata','guarda'):      # menos bochecha
        for (x,y,rx,ry) in {'pirata':[(63.5,212,15,15),(185,223,28,14)]}.get(n,[(89,234,15,15),(182.5,240,25,13)]):
            m=(((X-x)/rx)**2+((Y-y)/ry)**2<=1)&(T.a[...,3]>250); l=membrana(T.a[...,:3],m,T.bloq()); k={'teodor':1.0,'pirata':0.6,'guarda':0.5}[n]; T.a[...,:3]=np.where(m[...,None],T.a[...,:3]*(1-k)+l*k,T.a[...,:3])
    T.cab=cabelo(T,g); E1=(*g['E1'],1); E2=(*g['E2'],-1); cb=(112,42,34) if n!='teodor' else (92,66,84)
    if g.get('nariz'): x,y,rx,ry=g['nariz']; T.prot|=((X-x)/rx)**2+((Y-y)/ry)**2<=1
    for (x,y,rx,ry) in g['velha']: 
        m=(((X-x)/rx)**2+((Y-y)/ry)**2<=1)&~T.cab
        for q in(E1,E2): m&=~(((X-q[0])/(q[2]*1.06))**2+((Y-q[1])/(q[3]*1.04))**2<=1)
        T.apaga(m,0)
    if n=='bram': 
        for (x,y,rx,ry) in [(64,211,12,12),(181,217,24,12)]:
            m=(((X-x)/rx)**2+((Y-y)/ry)**2<=1)&(T.a[...,3]>250); l=membrana(T.a[...,:3],m,T.bloq()); T.a[...,:3]=np.where(m[...,None],T.a[...,:3]*0.3+l*0.7,T.a[...,:3])
    cm,inc,(di,dm,do),b0,bf=EXP[emo]
    if n=='teodor':
        for q in(E1,E2): T.apaga(((X-q[0])/(q[2]*1.12))**2+((Y-q[1])/(q[3]*1.08))**2<=1,1)
        mancha(T,(E2[0]+2,E2[1]+25),17,6,(74,88,124),0.34,-4); mancha(T,(E1[0]-2,E1[1]+24),9,5,(74,88,124),0.30,4); mancha(T,(186,247),14,17,(96,108,134),0.26,24)
        if est=='pisca': fecha(T,E2,'triste',(44,56,86)); fecha(T,E1,'triste',(44,56,86))
        else:
            k={'serio':(0.30,0.12),'triste':(0.36,-0.30),'surpreso':(0.10,0.0)}[emo]; olho_aceso(T,(E2[0],E2[1]+1,E2[2]*0.94,E2[3]*0.92,-1),cansado=k[0],incl=k[1],halo=0.8); olho_aceso(T,(E1[0],E1[1]+1,E1[2]*0.92,E1[3]*0.94,1),cansado=k[0],incl=k[1],halo=0.8,dir=-1)
    elif est=='pisca':
        for q in(E1,E2): fecha(T,q,'triste' if emo in('triste','dor','medo') else 'sereno')
    elif emo=='dor' and n=='bram':
        for q in(E1,E2): fecha(T,q,'dor')
    else:
        if cm>0:
            for q in(E1,E2): palpebra(T,q,cm,inc)
        if emo=='feliz' and n=='oren':
            for q in(E1,E2): palpebra(T,q,0,0,baixo=0.20)
    # sobrancelhas
    if n not in('teodor',) and not (g.get('oculos') and emo=='serio') and not (n=='cardo') and not (n in('goblin_rei',) and emo=='bravo'):
        old=T.cab.copy(); T.prot|=T.cab; w=g['w']; al=g.get('alto',0)
        for q in(E1,E2):
            x,y,rx,ry,nz=q; topo=y-ry-al; ex=min(1.0,rx/18.0)*0.30+0.70; h=ry if n not in('oren',) else 17
            p=[(x+nz*rx*0.86,topo-di*h+(2 if di<0.1 else 0)),(x-nz*rx*0.05,topo-dm*h),(x-nz*rx*1.12,topo-do*h)]
            L=[w*0.78,w*1.05,w*0.35] if n not in('oren','rei') else [w*0.8,w*1.05,w*0.55]
            sobrancelha(T,p,[l*ex for l in L],g['sob'],0.12 if n in('oren','rei','ilda') else 0.25)
        T.prot&=~old
    # boca e barba
    if not cobre:
        x,y,mw,gg=g['B']; m=T.reduz(traco(T,bez([(x-mw*1.12,y-mw*0.52),(x-mw*0.45,y+mw*0.62),(x+mw*0.55,y+mw*0.72),(x+mw*1.15,y-mw*0.36)]),[mw*0.62,mw*0.92,mw*0.92,mw*0.62]))>0.02
        if n=='ilda': m=(((X-x)/(mw*1.5))**2+((Y-(y+1))/(mw*1.15))**2<=1)&(T.a[...,:3].sum(-1)<420); m=cv2.dilate(m.astype(np.uint8),np.ones((7,7),np.uint8))>0
        if n=='tome': m=(((X-x)/(mw*1.35))**2+((Y-(y+2))/(mw*0.86))**2<=1)&(Y>y-7)&(T.a[...,:3].sum(-1)<330); m=cv2.dilate(m.astype(np.uint8),np.ones((5,5),np.uint8))>0; m&=Y>y-8
        T.cab&=~(((X-x)/(mw*1.8))**2+((Y-y)/(mw*1.5))**2<=1); T.apaga(m,1)
        forma=bf if est=='fala' else b0; esc=1.0
        if g.get('barba'):
            u=mw/7.5; bp=(x-1.6*u,y+0.8*u); L=(1.12 if n=='bram' else 1.0); cola_barba(T,'bram' if n=='bram' else 'teodor',bp,u*1.0,larg=L,bloq=(T.cab&(Y<y-3*u))|(T.prot&(Y<y+20)))
            if emo=='dor' or est=='fala': esc=0.86
        esc*={'grito':0.92 if emo!='dor' else 1.08,'oh':0.72,'o':0.95,'falatriste':0.95,'rosna':1.02}.get(forma,1.0)
        cc=cb if n not in('tome','ilda') else (44,34,36)
        if n=='ilda': cc=(44,34,36)
        boca(T,(x,y+(1.5 if forma in('grito','o','oh') else 0)),mw*esc,forma,cor=cc,g=gg)
    if emo=='dor' and n=='arch': lagrima(T,(E1[0]-E1[2]*0.55,E1[1]+E1[3]+9),6.0); lagrima(T,(E2[0]+E2[2]*0.42,E2[1]+E2[3]+5),5.0)
    return T.imagem()
def filhote(emo,est):
    T=Tela(abre('filhote','fala' if est=='fala' else '')); a=T.a; E2=(155,186,28,29.5,-1); E1=(87.5,181,11.5,27,1); pele=membrana(a[...,:3],(T.reduz(elipse(T,E2[:2],31,32))>0.02)|(T.reduz(elipse(T,E1[:2],14,30))>0.02)|(T.reduz(elipse(T,(160,141),24,13))>0.02)|(T.reduz(elipse(T,(100,143),13,14))>0.02),a[...,3]<250)
    m=((T.reduz(elipse(T,(160,141),23,12))>0.02)|(T.reduz(elipse(T,(100,143),12,13))>0.02))&~(T.reduz(elipse(T,E2[:2],29,30))>0.02)&~(T.reduz(elipse(T,E1[:2],12.5,28))>0.02); a[...,:3]=np.where(m[...,None],pele,a[...,:3])
    if est=='pisca': 
        for q in(E1,E2):
            e=(T.reduz(elipse(T,q[:2],q[2]*1.12,q[3]*1.08))>0.02); a[...,:3]=np.where(e[...,None],pele,a[...,:3])
        for q in(E1,E2): x,y,rx,ry,nz=q; T.compoe(LASH,traco(T,bez([(x-rx*.85,y+ry*(.30 if nz<0 else .02)),(x-rx*.3,y+ry*.40),(x+rx*.3,y+ry*.40),(x+rx*.85,y+ry*(.02 if nz<0 else .30))]),[2,4,4,2]))
    else:
        palpebra(T,E2,0.20,-0.46,pele=pele,lash=(38,30,36),cilio=0.7); palpebra(T,E1,0.20,-0.46,pele=pele,lash=(38,30,36),cilio=0.7)
    sobrancelha(T,[(140,139),(158,141),(180,157)],[13,14,6],(252,250,250),0.05); sobrancelha(T,[(104,136),(98,138),(88,150)],[10,10,5],(252,250,250),0.05); return T.imagem()
def sombra(emo,est):
    T=Tela(abre('sombra')); a=T.a; Y,X=np.mgrid[0:T.h,0:T.w]; m=(a[...,:3].min(-1)>90)&(Y>155)&(Y<205)&(X>70)&(X<200); T.apaga(cv2.dilate(m.astype(np.uint8),np.ones((7,7),np.uint8))>0,1); k=0.18 if est=='pisca' else 1.0
    for c,rx,ry,g in(((93,177),17,10.5,-30),((163,181),25,11.5,20)): T.compoe((150,110,240),np.clip(suave(elipse(T,c,rx*1.15,ry*1.35*max(k,.4),g),3),0,1)*0.55); T.compoe((255,255,255),elipse(T,c,rx,ry*k,g))
    return T.imagem()
PADRAO={'bram':'serio','iris':'serio','nico':'desafio','teodor':'serio','guarda':'bravo','pirata':'bravo'}      # rosto de repouso novo
USA={'arch':['serio','triste','surpreso','medo','bravo','dor'],'oren':['serio','triste','feliz'],'bram':['triste','bravo','dor','surpreso','feliz'],'iris':['surpreso','feliz'],'malva':['triste'],'nico':['bravo','triste','feliz'],
 'cardo':['bravo'],'goblin_rei':['triste'],'teodor':['triste','surpreso'],'tome':['medo','surpreso'],'ilda':['medo'],'rei':['serio','triste'],'guarda':['serio'],'pirata':['serio'],'filhote':['triste'],'sombra':['triste']}
def faz(n,e,s): return {'filhote':filhote,'sombra':sombra}[n](e,s) if n in('filhote','sombra') else pinta(n,e,s)
def grava():
    from b3 import empacota,sangra
    J={}
    for n in USA:
        if n in PADRAO:
            nova={s:faz(n,PADRAO[n],s) for s in('','fala','pisca')}
            for s,im in nova.items(): im.save(ART+n+('_'+s if s else '')+'.png',optimize=True)
            base=nova['']
        else: base=abre(n)
        B=arr(base); its={}; J[n]={}
        for e in USA[n]:
            for s in('','fala','pisca'):
                im=faz(n,e,s); D=(np.abs(arr(im)-B).max(-1)>6)&(arr(im)[...,3]>8); ys,xs=np.where(D); x0,x1,y0,y1=max(0,xs.min()-2),min(360,xs.max()+3),max(0,ys.min()-2),min(360,ys.max()+3); its[(e,s)]=(im.crop((x0,y0,x1,y1)),x0,y0)
        for W,H in((256,256),(512,256),(512,512),(1024,512),(1024,1024)):
            pos=empacota({k:v[0].size for k,v in its.items()},W,H)
            if pos: break
        A=Image.new('RGBA',(W,H),(0,0,0,0))
        for k,(im,x0,y0) in its.items(): A.paste(sangra(im),pos[k]); J[n].setdefault(k[0],{})[k[1] or 'base']=[int(x0),int(y0),im.width,im.height,*pos[k]]
        A.save(ART+n+'_emocoes.png',optimize=True); print(n,(W,H),len(its))
    json.dump(J,open('/home/claude/wt/sprites/art/pers/retratos.json','w'),ensure_ascii=False)
if __name__=='__main__' and sys.argv[1]=='grava': grava(); sys.exit()
if __name__=='__main__':
    ns=sys.argv[1].split(','); ims=[]
    for n in ns:
        for e in ([PADRAO[n]] if n in PADRAO else [])+USA.get(n,[]):
            for s in ('','fala'):
                im=faz(n,e,s); c=Image.new('RGBA',(360,360),(96,128,104,255)); c.alpha_composite(im); ims.append(c.crop((30,50,310,330)))
    k=int(sys.argv[2]) if len(sys.argv)>2 else 8; o=Image.new('RGB',(280*k,280*((len(ims)+k-1)//k)))
    for i,c in enumerate(ims): o.paste(c.convert('RGB'),((i%k)*280,(i//k)*280))
    o.save('/home/claude/tmp/spr/m1.png')
