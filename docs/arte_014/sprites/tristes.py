import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from humanos import *
def orig(n):
    d0=json.load(open(O+n+'/rig.json')); A0=Image.open(O+n+'/atlas.png').convert('RGBA'); d=abre_rig(n); cr=lambda r:A0.crop((r[0],r[1],r[0]+r[2],r[1]+r[3]))
    d['rostos']={k:{**r,'im':cr(r['reg'])} for k,r in d0['rostos'].items()}; return d
def arch():
    d=orig('arch'); base=mostra_rosto(d,''); N=(146.5,119.5,12.0,18.6,1); F=(183.5,114,8.4,18.6,-1); B=(162,153.8); u=1.31; cs=(98,54,36)
    def limpa(T):
        T.cab=protege(T); m=T.reduz(traco(T,bez([(150,148),(155,160),(166,161),(175,146)]),[6*u,7*u,7*u,6*u]))>0.02; T.apaga(m,1)
    def protege(T):
        a=T.a[...,:3]; hs=cv2.cvtColor(np.clip(a,0,255).astype(np.uint8),cv2.COLOR_RGB2HSV).astype(int); ver=(hs[...,0]>35)&(hs[...,0]<90)&(hs[...,1]>70); cab=(hs[...,2]<150)&(hs[...,1]>105); Y,X=np.mgrid[0:T.h,0:T.w]
        e=np.zeros(ver.shape,bool)
        for q in (N,F): e|=((X-q[0])/(q[2]*1.2))**2+((Y-q[1])/(q[3]*1.12))**2<=1
        return (ver|(cab&(Y<100)))&~e
    T=Tela(base); limpa(T)
    palpebra(T,N,0.13,-0.34); palpebra(T,F,0.12,-0.34)
    sobrancelha(T,[(158,90.5),(149,92),(137,100.5)],[4.2*u,5.2*u,1.8*u],cs); sobrancelha(T,[(175,86.5),(181,87.5),(187.5,93)],[4.0*u,4.4*u,1.6*u],cs)
    boca(T,B,8.2*u,'triste',g=-0.10); tr=T.imagem()
    T=Tela(base); limpa(T); palpebra(T,N,0.17,0.12); palpebra(T,F,0.16,0.12)
    sobrancelha(T,[(159,97.5),(149,93),(137,92.5)],[4.0*u,5.2*u,1.8*u],cs); sobrancelha(T,[(174,93),(180,88.5),(187.5,88)],[4.0*u,4.4*u,1.6*u],cs)
    boca(T,B,7.6*u,'reta',g=-0.10); se=T.imagem()
    d['rostos']['triste']=recorta(d,base,tr); d['rostos']['serio']=recorta(d,base,se); grava_rig(d)
def bicho(n,N,F,sob,lash_velha=None,tam=1.0):
    d=orig(n); base=mostra_rosto(d,''); T=Tela(base)
    # pálpebra e sobrancelha de antes saem; entram as caídas
    a=T.a; e=T.reduz(elipse(T,N[:2],N[2]*1.02,N[3]*1.0))>0.5
    m=(T.reduz(elipse(T,(sob[0],sob[1]),sob[2]*1.45,sob[3]*1.9))>0.3)
    if lash_velha: m|=T.reduz(elipse(T,lash_velha[:2],lash_velha[2],lash_velha[3]))>0.3
    pele=membrana(a[...,:3],cv2.dilate((m|e).astype(np.uint8),np.ones((3,3),np.uint8))>0,a[...,3]<250)
    m2=m&~(e if not lash_velha else (e&(np.mgrid[0:T.h,0:T.w][0]>lash_velha[1]+lash_velha[3]))); a[...,:3]=np.where(m2[...,None],pele,a[...,:3])
    palpebra(T,N,0.26,-0.52,pele=pele,lash=(38,30,36),cilio=0.85)
    if F: palpebra(T,F,0.30,-0.40,lash=(38,30,36),cilio=0.8)
    sobrancelha(T,[(N[0]-N[2]*0.62,sob[1]-1.0),(N[0]+N[2]*0.05,sob[1]-0.6),(N[0]+N[2]*0.95,sob[1]+sob[3]*1.25)],[sob[3]*1.7,sob[3]*1.9,sob[3]*0.8],(252,250,250),0.05)
    tr=T.imagem(); d['rostos']['triste']=recorta(d,base,tr); grava_rig(d)
if __name__=='__main__':
    q=sys.argv[1:]
    if not q or 'arch' in q: arch()
    if not q or 'lobinho' in q: bicho('lobinho',(45,47,12.6,10.4,-1),None,(49.5,30,9,4.6),(44,38.5,15.5,3.6))
    if not q or 'filhote' in q: bicho('filhote',(41,54,12.6,14.6,-1),(11.5,51,4.6,11.5,1),(44.5,35,8.2,4.6))
