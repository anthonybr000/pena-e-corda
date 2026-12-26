import sys; sys.path.insert(0,'/home/claude/tmp/spr')
from b3 import *
def barba(nome,lobos,cor,cor2,gris,esc=8,k=0.02,ponta=None,L=(-22,-34,66,46)):
    """lobos em unidades do molde: [(pontos, raios, camada, gris)], y para baixo; grava PNG com `esc` px por unidade"""
    cena(0,0,72,mundo=0.62,contra=160); M=mat('b',0.5,0.25); f=F(k); cs=[]
    E=0.1
    for pts,rs,cam,g in lobos:
        P=[(x*E,-cam*0.12-0.02*i,-y*E) for i,(x,y) in enumerate(pts)]; f.tb(P,[r*E for r in rs],k=0.10,n=6); C_,_=curva([V(*p) for p in P],rs,6); cs.append((np.array(C_),g))
    f.k=k
    def pinta(v):
        d=np.stack([((v[:,None,:]-c[None])**2).sum(-1).min(1) for c,_ in cs],1); w=np.exp(-d/0.012); w/=w.sum(1,keepdims=True)+1e-9; g=(w*np.array([x for _,x in cs])).sum(1)
        g=np.clip(g+0.10*np.sin(v[:,0]*46+v[:,2]*8),0,1); c=mistura(np.array(cor),np.array(cor2),g)
        if ponta is not None: c=mistura(c,np.array(ponta),sst(-1.4,-3.2,v[:,2])*0.7)
        return c
    o=f.malha('barba',M,pinta,0.028,3)
    lim=(np.array(L[:2])*10.0,np.array(L[2:])*10.0); im,_,_=render([o],esc/10,lim); im.save('/home/claude/tmp/spr/barba_%s.png'%nome); print(nome,im.size)
def lobo(pts,r,cam=0,g=0.0): 
    n=len(pts); return (pts,[r*0.62,r,r*0.92,r*0.10][:n] if n==4 else [r*0.7,r,r*0.12],cam,g)
if __name__=='__main__':
    big=[]
    for (x,y),(tx,ty),r,c,g in [((47,-24),(53,-4),3.4,0,.55),((45,-12),(52,10),4.4,0,.25),((40,-2),(48,21),5.2,0.3,.05),((34,3.5),(41,28),5.6,0.6,.5),((27,6.5),(32,32),5.8,0.9,.1),((20,8),(23,32.5),5.8,1.2,.05),((13,8.5),(13.5,29.5),5.6,1.4,.75),((6,8.5),(4,25),5.0,1.3,.15),((0,7.5),(-3.5,19),4.4,1.0,.1),((-5,5),(-9,12),3.4,0.7,.5)]:
        big.append(lobo([(x,y),(x+(tx-x)*0.3,y+(ty-y)*0.35),(x+(tx-x)*0.7,y+(ty-y)*0.75),(tx,ty)],r,c,g))
    big+=[lobo([(3.5,-6.6),(9.5,-5.4),(15,-0.5),(17.5,6.5)],3.0,2.2,.45),lobo([(2.5,-6.6),(-3.5,-5.6),(-8.5,-2),(-10.5,4)],2.7,2.1,.2)]
    barba('bram',big,hx('6e4a34'),hx('b4aa9e'),None)
    big=[]
    for (x,y),(tx,ty),r,c,g in [((37,2),(42,22),3.8,0,.2),((33,4.5),(38,33),5.0,0.4,.6),((27,6.5),(30,40),5.6,0.8,.1),((20,8),(21,43),5.8,1.2,.8),((13,8.5),(11.5,40),5.6,1.4,.2),((6,8.5),(2.5,32),5.0,1.3,.7),((0,7.5),(-5,22),4.2,1.0,.1),((-5,5),(-9,13),3.2,0.7,.5)]:
        big.append(lobo([(x,y),(x+(tx-x)*0.3,y+(ty-y)*0.35),(x+(tx-x)*0.7,y+(ty-y)*0.75),(tx,ty)],r,c,g))
    big+=[lobo([(3.5,-6.6),(9.5,-5.4),(15,-0.5),(19,9)],3.0,2.2,.4),lobo([(2.5,-6.6),(-3.5,-5.6),(-8.5,-2),(-11.5,6)],2.7,2.1,.2)]
    barba('teodor',big,hx('d5dfec'),hx('ffffff'),None,ponta=hx('a9d6f5'))
