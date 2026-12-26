import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from rosto import *
from rigs import abre_rig,grava_rig,P_,PERS
import json
O='/home/claude/tmp/spr/orig_pers/'
# medidas do molde (px do atlas do Arqueiro, a partir de `olho`, distância olho-boca 28,2)
GENTE={
 'armadilheiro':dict(sob=(104,98,92),corte=[(20,89),(40,92),(60,95),(80,95.5),(110,93)],face='bravo',cheek=0.8,w=1.15),
 'arqueiro':dict(sob=(98,54,38),corte=[(0,82),(20,86.5),(45,88),(80,85.5)],face='bravo',cheek=0.35),
 'pirata':dict(sob=(40,32,34),corte=[(0,58),(15,61),(35,61.5),(70,61)],face='bravo',cheek=0.55,w=1.2),
 'guarda':dict(sob=(86,50,38),corte=[(0,104),(25,109),(50,112),(80,113)],face='serio',cheek=0.45,elmo=True),
 'guarda_geada':dict(sob=(70,112,158),corte=[(0,104),(25,109),(50,112),(80,113)],face='bravo',cheek=0.9,elmo=True,boca=(70,110,165),lash=(40,70,120)),
 'bram':dict(barba=1,sob=(56,40,36),face='serio',cheek=0.75,velha=True),
 'iris':dict(sob=(150,40,34),face='serio',cheek=0.15,velha=True),
 'nico':dict(olhe=1.09,sob=(128,62,32),face='desafio',cheek=0.0,velha=True),
}
def geo(d):
    p=P_(d,'cabeca'); W,H=p['im'].size; e=(W/p['tam'][0],H/p['tam'][1]); f=lambda n:((d['pontos'][n][0]-p['off'][0])*e[0],(d['pontos'][n][1]-p['off'][1])*e[1])
    o,b=f('olho'),f('boca'); u=math.dist(o,b)/28.2
    return o,b,u,dict(N=(o[0]+18.6*u,o[1]+1.9*u,9.5*u,13.7*u,-1),F=(o[0]-11.2*u,o[1]-1.6*u,7.6*u,12.5*u,1),B=(b[0]+1.6*u,b[1]-0.8*u))
def prepara(T,g,o,u,q):
    if 'corte' in q:
        c=np.array(q['corte'],float); yl=np.interp(np.arange(T.w),c[:,0],c[:,1]); T.prot|=np.arange(T.h)[:,None]<yl[None,:]
    if q.get('elmo'): T.prot[:,:int(o[0]+0.2*u)]|=(np.arange(T.h)[:,None]<o[1]+12.5*u)
def protege_cabelo(T,g,u):
    """fora dos olhos, só pinta em cima de pele: cabelo e capuz ficam na frente"""
    a=T.a[...,:3]; ref=a[int(g['N'][1]+17*u),int(g['N'][0]-9*u)]
    hsv=cv2.cvtColor(np.clip(a,0,255).astype(np.uint8),cv2.COLOR_RGB2HSV).astype(int); hr=cv2.cvtColor(np.uint8([[ref]]),cv2.COLOR_RGB2HSV)[0,0].astype(int)
    dif=(np.abs(hsv[...,2]-hr[2])>95)|(np.abs(hsv[...,1]-hr[1])>85)
    e=np.zeros(dif.shape,bool)
    for k in('N','F'):
        x,y,rx,ry,_=g[k]; Y,X=np.mgrid[0:T.h,0:T.w]; e|=((X-x)/(rx*1.25))**2+((Y-y)/(ry*1.2))**2<=1
    dif=cv2.morphologyEx(dif.astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,3),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(dif)
    g2=np.zeros_like(dif)
    for i in range(1,n):
        if st[i,4]>260*u*u and not (np.median(hsv[...,2][lab==i])>212 and np.median(hsv[...,1][lab==i])<70): g2|=(lab==i).astype(np.uint8)
    return (g2>0)&~e
def pinta(im,d,q,face,limpa_boca=True):
    o,b,u,g=geo(d); k=q.get('olhe',1); g['N']=(*g['N'][:2],g['N'][2]*k,g['N'][3]*k,-1); g['F']=(*g['F'][:2],g['F'][2]*k,g['F'][3]*k,1); T=Tela(im); prepara(T,g,o,u,q); cab=protege_cabelo(T,g,u); T.cab=cab; N,F,B=g['N'],g['F'],g['B']; lash=q.get('lash',LASH)
    if q.get('velha'):      # sobrancelha antiga
        T.cab=cab; lum=T.a[...,:3].sum(-1)
        for c,rx,ry in [((o[0]+22*u,o[1]-20*u),16*u,12.5*u),((o[0]-6*u,o[1]-20*u),8*u,12.5*u)]:
            m=(T.reduz(elipse(T,c,rx,ry))>0.5)&~cab
            for k in('N','F'): m&=~(T.reduz(elipse(T,g[k][:2],g[k][2]*1.12,g[k][3]*1.06))>0.02)
            ref=np.median(lum[m]) if m.any() else 0; esc=cv2.dilate((m&(lum<ref*0.80)).astype(np.uint8),np.ones((5,5),np.uint8))>0
            T.apaga(esc&m,0)
    if q.get('cheek'):      # menos bochecha rosada
        x,y=o[0]+34*u,o[1]+22.5*u; m=T.reduz(elipse(T,(x,y),14*u,7.6*u))>0.02; lis=membrana(T.a[...,:3],m&(T.a[...,3]>250)); k=q['cheek']; T.a[...,:3]=np.where(m[...,None],T.a[...,:3]*(1-k)+lis*k,T.a[...,:3])
    if limpa_boca:
        m=T.reduz(traco(T,bez([(b[0]-6*u,b[1]-4.6*u),(b[0]-1*u,b[1]+3*u),(b[0]+5*u,b[1]+4.5*u),(b[0]+9.5*u,b[1]-3*u)]),[5.4*u,6.4*u,6.4*u,5.4*u]))>0.02
        T.apaga(m,1)
    cs=q['sob']; w=5.0*u*q.get('w',1.0); cb=q.get('boca',(112,42,34))
    aberto=face not in('dor','pisca')
    if face=='bravo' or face=='brava':
        palpebra(T,N,0.24,0.34,lash=lash); palpebra(T,F,0.22,0.34,lash=lash)
    elif face=='serio': palpebra(T,N,0.24,0.10,lash=lash); palpebra(T,F,0.22,0.10,lash=lash)
    elif face=='desafio': palpebra(T,N,0.16,0.20,lash=lash); palpebra(T,F,0.15,0.20,lash=lash)
    elif face=='pisca': fecha(T,N,'sereno',lash); fecha(T,F,'sereno',lash) if not q.get('elmo') else None
    T.prot|=cab
    s={'bravo':[(-7.5,-9.5),(2,-14.5),(11,-18.5),(-9.0,-9.5),(-4,-13),(-1.5,-20)],'serio':[(-8.5,-14.5),(2,-18),(10.5,-16.5),(-3,-15),(-2,-18),(1.5,-20)],
       'desafio':[(-8.0,-12.5),(2,-18),(10.5,-18.5),(-2.5,-13.5),(-3,-17),(0.5,-20.5)],'dor':[(-7.5,-17.5),(1,-17),(10,-10.5),(-2,-21),(-4,-19),(-5,-14)]}
    s=s.get({'brava':'bravo','pisca':q['face']}.get(face,face)); nx,ny=N[0],N[1]; fx,fy=F[0],F[1]
    if s:
        sobrancelha(T,[(nx+s[0][0]*u,ny+s[0][1]*u),(nx+s[1][0]*u,ny+s[1][1]*u),(nx+s[2][0]*u,ny+s[2][1]*u)],[w*0.75,w*1.05,w*0.35],cs)
        # a de lá vai do nariz para a beirada do rosto, encurtada
        fz={'bravo':[(8.0,-8.0),(4.0,-13),(-1.0,-17.5)],'serio':[(8.0,-12.5),(4,-16),(-1,-14.5)],'desafio':[(8,-11),(4,-15.5),(-1,-16)],'dor':[(7.5,-16.5),(3.5,-16),(-1.5,-10.5)]}[{'brava':'bravo','pisca':q['face']}.get(face,face)]
        if not q.get('elmo'): sobrancelha(T,[(fx+x*u,fy+y*u) for x,y in fz],[w*0.7,w*0.9,w*0.35],cs)
    if q.get('barba'):
        ori=T.a.copy(); cola_barba(T,'bram',b,u,None if limpa_boca else ((B[0]-0.6*u,B[1]+(1.8 if face=='dor' else 0.6)*u),(5.6 if face=='dor' else 8.4)*u,(8.0 if face=='dor' else 5.4)*u,12),ori,bloq=cab&(np.mgrid[0:T.h,0:T.w][0]<b[1]-3*u))
    if limpa_boca: boca(T,B,7.6*u,{'bravo':'brava','serio':'reta','desafio':'torta','pisca':{'bravo':'brava','serio':'reta','desafio':'torta'}[q['face']]}[face],cor=cb,g=0.10,esp=0.95)
    return T.imagem()
def folga_baixo(d,px):
    """mais espaço embaixo da cabeça (barba que passa do queixo)"""
    p=P_(d,'cabeca'); c=Image.new('RGBA',(p['im'].width,p['im'].height+px)); c.paste(p['im'],(0,0)); e=p['tam'][1]/p['im'].height; p['im']=c; p['tam']=[p['tam'][0],p['tam'][1]+px*e]
def mostra_rosto(d,n):
    """cabeça + rosto como o jogo desenha"""
    p=P_(d,'cabeca'); c=p['im'].copy()
    if n:
        r=d['rostos'][n]; e=c.width/p['tam'][0]; x=round((r['off'][0]-p['off'][0])*e); y=round((r['off'][1]-p['off'][1])*e); im=r['im']; t=Image.new('RGBA',c.size); t.paste(im,(x,y)); a=c.getchannel('A'); c.alpha_composite(t); c.putalpha(a)
    return c
def recorta(d,novo,cheia,folga=2):
    """o que muda entre a cabeça nova e a expressão, como recorte alinhado"""
    p=P_(d,'cabeca'); A,B=arr(novo),arr(cheia); dif=(np.abs(A-B).max(-1)>5)&(B[...,3]>8); ys,xs=np.where(dif)
    x0,x1=max(0,xs.min()-folga),min(novo.width,xs.max()+1+folga); y0,y1=max(0,ys.min()-folga),min(novo.height,ys.max()+1+folga)
    ex,ey=p['tam'][0]/novo.width,p['tam'][1]/novo.height
    return dict(im=cheia.crop((x0,y0,x1,y1)),off=[round(p['off'][0]+x0*ex,2),round(p['off'][1]+y0*ey,2)],tam=[round((x1-x0)*ex,2),round((y1-y0)*ey,2)])
def pinta_teodor(im,d,face):
    o,b,u,g=geo(d); T=Tela(im); q=dict(corte=[(0,108),(25,114),(50,117),(80,118.5)],elmo=True); prepara(T,g,o,u,q); T.cab=protege_cabelo(T,g,u)&False; N,F,B=g['N'],g['F'],g['B']; lash=(44,56,86)
    x,y=o[0]+34*u,o[1]+22.5*u; m=T.reduz(elipse(T,(x,y),14.5*u,8*u))>0.02; T.a[...,:3]=membrana(T.a[...,:3],m&(T.a[...,3]>250),T.bloq())
    # a borda rosada da outra bochecha
    Y,X=np.mgrid[0:T.h,0:T.w]; a=T.a; ol=(a[...,0]>a[...,2]+25)&(X<o[0]-4*u)&(Y>o[1]-13*u)&(Y<o[1]+12*u); a[ol,:3]=np.array([96,200,255.])*(0.6+0.4*a[ol,:3].max(-1,keepdims=True)/255); ros=(a[...,0]>a[...,2]+18)&(X<b[0]-2*u)&(Y>o[1]+12*u)&(Y<b[1]+10*u); a[ros,:3]=a[ros,:3].mean(-1,keepdims=True)*np.array([0.90,0.98,1.08])
    if face in('bravo','brava','pisca'):
        m=T.reduz(traco(T,bez([(b[0]-6*u,b[1]-4.6*u),(b[0]-1*u,b[1]+3*u),(b[0]+5*u,b[1]+4.5*u),(b[0]+9.5*u,b[1]-3*u)]),[5.4*u,6.4*u,6.4*u,5.4*u]))>0.02
        if face!='brava': T.apaga(m,1)
    mancha(T,(o[0]+20*u,o[1]+16*u),9.5*u,3.4*u,(74,88,124),0.30,-6)       # olheira
    mancha(T,(o[0]+29*u,o[1]+31*u),8*u,9*u,(96,108,134),0.26,24)           # rosto fundo
    e=cv2.resize(elipse(T,N[:2],N[2]*1.12,N[3]*1.08).astype(np.float32),(T.w,T.h),interpolation=cv2.INTER_AREA)>0.01
    if face!='dor': T.apaga(e,1)
    if face=='bravo': olho_aceso(T,N,cansado=0.30,incl=0.10)
    elif face=='brava': olho_aceso(T,N,cansado=0.20,incl=0.42,halo=0.8)
    elif face=='pisca': fecha(T,N,'triste',lash)
    # barba de geada
    ori=T.a.copy(); gd=np.zeros((T.h,T.w),bool); gd[:int(b[1]+13*u),int(o[0]+39*u):]=True
    cola_barba(T,'teodor',b,u,None if face in('bravo','pisca') else ((B[0]-0.6*u,B[1]+(1.8 if face=='dor' else 0.6)*u),(5.6 if face=='dor' else 8.4)*u,(8.0 if face=='dor' else 5.4)*u,12),ori,bloq=gd)
    if face in('bravo','pisca'): boca(T,B,7.2*u,'triste',cor=(92,66,84),g=0.10,esp=0.95)
    return T.imagem()
if __name__=='__main__':
    for n in sys.argv[1:] or list(GENTE)+['teodor']:
        q=GENTE.get(n); d=abre_rig(n) if n=='armadilheiro' else None
        d0=json.load(open(O+n+'/rig.json')); 
        d0['nome']=n
        # cabeça e rostos sempre a partir do original; o resto do atlas atual
        d=abre_rig(n); d['pasta']=n; A0=Image.open(O+n+'/atlas.png').convert('RGBA'); cr=lambda r:A0.crop((r[0],r[1],r[0]+r[2],r[1]+r[3]))
        P_(d,'cabeca')['im']=cr(next(p for p in d0['partes'] if p['n']=='cabeca')['reg']); d['rostos']={k:{**r,'im':cr(r['reg'])} for k,r in d0['rostos'].items()}
        P_(d,'cabeca')['tam']=list(next(p for p in d0['partes'] if p['n']=='cabeca')['tam'])
        if n=='teodor': folga_baixo(d,30)
        base=mostra_rosto(d,''); br=mostra_rosto(d,'brava'); dr=mostra_rosto(d,'dor'); fl=mostra_rosto(d,'fala') if 'fala' in d['rostos'] else None
        if n=='teodor': novo=pinta_teodor(base,d,'bravo'); fs={'brava':pinta_teodor(br,d,'brava'),'dor':pinta_teodor(dr,d,'dor'),'pisca':pinta_teodor(base,d,'pisca')}
        else: novo=pinta(base,d,q,q['face']); fs={'brava':pinta(br,d,q,'brava',False),'dor':pinta(dr,d,q,'dor',False),'pisca':pinta(base,d,q,'pisca')}
        if fl is not None: fs['fala']=pinta(fl,d,q,q['face'],False)
        P_(d,'cabeca')['im']=novo; d['rostos']={k:recorta(d,novo,f) for k,f in fs.items()}; grava_rig(d)
