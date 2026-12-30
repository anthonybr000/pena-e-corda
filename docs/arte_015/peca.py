from cavaleiro import *
from coracao import *
import cv2
def front(): cena(0,0,64,mundo=0.55,contra=250,chave=1250)
def pol(P,pts,f): 
    """distância a polígono convexo/qualquer no plano xz"""
    return poligono(P,pts,9,(0,0,0),f)
def almofada(P,pts,r,meia,bor):
    d=poligono(P,pts,9,(0,0,0),r); y=np.abs(P[...,1]); k=np.clip(-d/bor,0,1); esp=meia*np.sqrt(1-(1-k)**2)
    return np.maximum(d,y-esp)*0.6
ELM=[(-0.62,0.42),(-0.36,0.70),(0.36,0.70),(0.62,0.42),(0.60,-0.30),(0.42,-0.62),(0,-0.76),(-0.42,-0.62),(-0.60,-0.30)]
def base(M,cor=None):
    b=F().fn(lambda P:almofada(P,[(x*1.0,z*1.0) for x,z in ELM],0.16,0.34,0.34),(-1,-0.6,-1.1),(1,0.6,1.1)).malha('b',mat('pb',0.22,0.7,0.25),lambda v:mistura(hx('c3cad6'),hx('7d8798'),sst(0.5,-0.8,v[:,2])),0.018)
    return b
def icone():
    """elmo branco: cúpula, visor e nariz"""
    y0=-0.36
    f=lambda P:(lambda x,z:np.maximum(np.maximum(np.where(z>0.12,np.sqrt((x/0.36)**2+((z-0.12)/0.32)**2)*0.33-0.33,np.abs(x)-0.36+0.10*np.clip(-z-0.1,0,1)),-0.44+0.10*np.abs(x)*2-z),-np.minimum(np.maximum(np.abs(z-0.03)-0.055,np.abs(x)-0.29),np.maximum(np.abs(x)-0.028,np.abs(z+0.19)-0.20)))) (P[...,0],P[...,2])
    return F().fn(lambda P:np.maximum(f(P),np.abs(P[...,1]-y0)-0.05)*0.8,(-0.5,-0.5,-0.6),(0.5,-0.25,0.6)).malha('ic',mat('br',0.35,0.4,emite=0.25,cor=(1,1,1)),None,0.010)
def seta(vert):
    p=[(-0.86,0),(-0.46,0.36),(-0.46,0.15),(0.46,0.15),(0.46,0.36),(0.86,0),(0.46,-0.36),(0.46,-0.15),(-0.46,-0.15),(-0.46,-0.36)]
    if vert: p=[(z,x) for x,z in p]
    g=F().fn(lambda P:np.maximum(poligono(P,p,9,(0,0,0),0.065),np.abs(P[...,1]+0.36)-0.09)*0.8,(-1.1,-0.6,-1.1),(1.1,-0.2,1.1)).malha('g',mat('ou',0.28,0.5,0.3),OURO,0.014)
    w=F().fn(lambda P:np.maximum(poligono(P,p,9,(0,0,0),0.0),np.abs(P[...,1]+0.44)-0.07)*0.8,(-1.1,-0.6,-1.1),(1.1,-0.3,1.1)).malha('w',mat('br',0.35,0.4,emite=0.25,cor=(1,1,1)),None,0.012); return [g,w]
def bomba():
    def eng(P): x,z=P[...,0],P[...,2]; R=np.hypot(x,z); a=np.arctan2(z,x); k=np.abs((((a/(2*np.pi)*10)+0.25)%1)-0.5)*2; r=0.80+0.20*sst(0.45,0.75,k); return np.maximum(np.maximum(R-r,0.58-R),np.abs(P[...,1]+0.25)-0.16)*0.6
    def est(P): x,z=P[...,0],P[...,2]; R=np.hypot(x,z); a=np.arctan2(z,x); k=np.abs((((a/(2*np.pi)*8))%1)-0.5)*2; return np.maximum(R-(0.24+0.24*k),np.abs(P[...,1]+0.42)-0.06)*0.6
    return [F().fn(eng,(-1.1,-0.6,-1.1),(1.1,0.1,1.1)).malha('en',mat('ou',0.28,0.5,0.3),OURO,0.016),F().fn(est,(-0.6,-0.6,-0.6),(0.6,-0.3,0.6)).malha('es',mat('br',0.35,0.4,emite=0.25,cor=(1,1,1)),None,0.012),F(0).el((0,-0.50,0),(0.13,0.06,0.13)).malha('mi',mat('mi',0.25,0.6),hx('8f9aac'),0.012)]
def cel(objs,c=204,lado=2.32):
    im,_,_=render(objs,192/(lado*100),((-lado*50,-lado*50),(lado*50,lado*50))); return contorno(im,3.0,(38,32,48))
def esporos():
    """moldura de fungos por cima da peça, no lugar do cipó"""
    M=mats(); rs=np.random.default_rng(3); a=F(0.03); 
    for q in range(4):
        for i in range(6):
            t=(i+0.5)/6*1.9-0.95; j=0.92+0.03*math.sin(i*3+q); p=[(t,j),(j,t),(t,-j),(-j,t)][q]; a.el((p[0],-0.1,p[1]),(0.12+0.03*math.sin(i*5+q),0.10,0.09+0.03*math.cos(i*4+q)))
    a.tb([(-0.9,-0.2,0.5),(-0.3,-0.3,0.12),(0.2,-0.3,-0.15),(0.9,-0.2,-0.5)],[0.06,0.045,0.045,0.06]).tb([(-0.6,-0.2,-0.9),(-0.2,-0.3,-0.35),(0.2,-0.3,-0.15)],[0.05,0.035,0.03])
    fio=a.malha('fio',mat('fio',0.5,0.2),lambda v:mistura(hx('6b3f8a'),hx('3c2358'),0.5+0.5*np.sin(v[:,0]*17+v[:,2]*13)),0.016)
    c=F(0);h=F(0);pt=F(0)
    for (x,z,r) in [(-0.82,0.80,0.27),(0.84,0.74,0.21),(0.78,-0.80,0.28),(-0.80,-0.72,0.22),(-0.30,0.90,0.15),(0.22,-0.90,0.16),(0.92,0.05,0.14),(-0.92,-0.02,0.15)]:
        c.el((x,-0.34,z+r*0.15),(r,r,r*0.72)); h.el((x,-0.36,z-r*0.28),(r*0.80,r*0.8,r*0.30))
        for k in range(3): pt.el((x+r*0.5*math.cos(k*2.2+x*5),-0.34-r*0.86,z+r*(0.18+0.28*math.sin(k*2.2+x*5))),(r*0.15,r*0.10,r*0.13))
    return [fio,c.malha('c',mat('c',0.3,0.5),lambda v:mistura(hx('9a4fd0'),hx('5b2a90'),sst(0.2,-0.2,np.sin(v[:,2]*9))),0.014),h.malha('h',mat('h',0.4,0.2,emite=1.2),np.array(hx('ff9af0')),0.014),pt.malha('pt',mat('pt',0.4,0.3,emite=0.3),np.array(hx('f4e6ff')),0.010)]
if __name__=='__main__':
    front(); M=mats(); AR='/home/claude/pena-e-corda/art/'
    b=base(M); ims=[cel([b,icone()]),cel([b]+seta(False)),cel([b]+seta(True)),cel([b]+bomba())]; front(); ims.append(cel(esporos()))
    import pickle; pickle.dump(ims,open('/tmp/pecas.pkl','wb')); ims[0].save(AR+'p6.png'); ims[4].save(AR+'ic_esporo.png'); print([i.size for i in ims])
    W=Image.new('RGB',(1000,200),(60,66,90)); [W.paste(i,(k*200,4),i) for k,i in enumerate(ims)]; W.save('/tmp/c.png')
