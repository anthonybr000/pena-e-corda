from goblins import *
AR='/home/claude/pena-e-corda/art/'
def ab(n): return Image.open(AR+n+'.png').convert('RGBA')
def px2(x,y,k,yp=0.0):
    """pixel do retrato -> ponto 3D (câmera de retrato 38/7), k = px por unidade, origem no centro"""
    rt,up=C['rt'],C['up']; X=((x-180)/k-yp*rt[1])/rt[0]; return V(X,yp,((180-y)/k-X*up[0]-yp*up[1])/up[2])
def por(objs,k): im,_,_=render(objs,k/100,((-18000/k,-18000/k),(18000/k,18000/k))); return im.resize((360,360),Image.LANCZOS)
def junta(base,frente=None,atras=None):
    c=Image.new('RGBA',(360,360),(0,0,0,0)); 
    if atras: c.alpha_composite(atras)
    c.alpha_composite(base)
    if frente: c.alpha_composite(frente)
    return c
J=json.load(open('/home/claude/pena-e-corda/art/pers/retratos.json'))
def tinge(im,cor,y0=0,y1=300,a=0.66,b=0.58,livres=(),mistura_=0.9):
    """escurece/tinge só o que é cabelo (ou roupa) pela proporção verde/vermelho, com passagem suave"""
    q=np.asarray(im).astype(float); r=np.maximum(q[...,0],1); k=np.clip((a-q[...,1]/r)/(a-b),0,1)*(r>45); Y,X=np.mgrid[0:q.shape[0],0:q.shape[1]]; k*=np.clip((Y-y0)/3,0,1)*np.clip((y1-Y)/3,0,1)
    for (x,y,rx,ry) in livres: k*=np.clip((np.sqrt(((X-x)/rx)**2+((Y-y)/ry)**2)-1)*6,0,1)
    k=cv2.GaussianBlur(k.astype(np.float32),(0,0),0.7)[...,None]*mistura_; lum=(q[...,:3]@[.35,.45,.2])[...,None]/110.0; q[...,:3]=np.clip(q[...,:3]*(1-k)+np.array(cor)*lum*k,0,255); return Image.fromarray(q.astype(np.uint8),'RGBA')
def lia():
    # menina: cabelo castanho escuro com marias-chiquinhas e laços, vestido rosa
    ROS=[(86,196,22,32),(157,203,28,34),(82,234,16,14),(180,239,26,14),(123,250,24,12),(116,224,14,14)]
    cab=lambda im:tinge(im,(104,60,38),0,296,0.68,0.60,ROS) if im.width==360 else im
    roupa=lambda im:cor_hsv(im,lambda h:(lambda m:np.dstack([np.where(m,166,h[...,0]),np.where(m,h[...,1]*0.62,h[...,1]),np.where(m,np.clip(h[...,2]*1.10,0,250),h[...,2])]))((np.mgrid[0:h.shape[0],0:h.shape[1]][0]>300)&(h[...,0]>14)&(h[...,0]<30)&(h[...,1]>90)))
    cena(38,7,48,mundo=0.7,contra=380,chave=1150); PE=mat('c',0.5,0.25); LA=mat('l',0.45,0.25); k=100
    def chuca(x,y,s,yp):
        p=px2(x,y,k,yp); f=F(0.10).el(p,(0.20,0.2,0.2)).tb([p,p+V(0.26*s,0,0.10),p+V(0.46*s,0,-0.30),p+V(0.40*s,0,-0.80)],[0.20,0.28,0.24,0.02]); lz=F(0.03).el(p+V(-0.04*s,-0.24,0.12),(0.20,0.08,0.13),(0,25*s,0)).el(p+V(0.02*s,-0.24,-0.12),(0.20,0.08,0.13),(0,-35*s,0)).el(p+V(0,-0.30,0),0.075); return [f.malha('ch%d'%x,PE,lambda v:mistura(hx('7e4630'),hx('522a18'),0.5+0.5*np.sin(v[:,0]*19+v[:,2]*7)),0.018),lz.malha('lz%d'%x,LA,np.array(hx('ff8fb8')),0.014)]
    tr=por(chuca(78,128,-1,0.3),k); fr=por(chuca(283,140,1,-0.3),k)
    # tira os três topetes espetados do Nico
    def limpa(im):
        a=np.asarray(im).copy(); Y,X=np.mgrid[0:360,0:360]; e=((X-178)/118.0)**2+((Y-160)/98.0)**2; m=(Y<150)&(((X-178)/112.0)**2+((Y-172)/110.0)**2>1.0)&(X>96); a[m,3]=0; a[(X<104)&(Y<66),3]=0; return Image.fromarray(a,'RGBA')
    f=lambda n:junta(limpa(roupa(cab(ab(n)))),fr,tr)
    for e in('','_fala','_pisca'): f('retrato_nico'+e).save(AR+'retrato_lia'+e+'.png',optimize=True)
    fo=ab('retrato_nico_emocoes'); nv=fo.copy(); vz=Image.new('RGBA',(360,360),(0,0,0,0))
    for emo in J['nico'].values():
        for x,y,w,h,u,v in emo.values():
            t=ab('retrato_nico'); t.paste(fo.crop((u,v,u+w,v+h)),(x,y)); nv.paste(cab(t).crop((x,y,x+w,y+h)),(u,v))
    nv.save(AR+'retrato_lia_emocoes.png',optimize=True); J['lia']=J['nico']
    b=ab('retrato_lia'); r=J['lia']['triste']['base']; fo=ab('retrato_lia_emocoes'); b.alpha_composite(fo.crop((r[4],r[5],r[4]+r[2],r[5]+r[3])),(r[0],r[1])); b.save(TMPD+'lia.png')
def mae():
    ROS=[(86,196,20,30),(150,201,26,32),(82,234,16,14),(178,238,26,14),(118,246,24,14),(110,224,16,16)]
    def f(im):
        a=cor_hsv(im,lambda h:(lambda Y,g:np.dstack([np.where(g,6,h[...,0]),h[...,1],np.where(g,h[...,2]*0.7,h[...,2])]))(np.mgrid[0:h.shape[0],0:h.shape[1]][0],(h[...,0]>15)&(h[...,0]<32)&(h[...,1]>185)&(np.mgrid[0:h.shape[0],0:h.shape[1]][0]<152)))
        a=tinge(a,(112,66,44),0,292,0.66,0.58,ROS); return tinge(a,(80,150,160),300,361,0.80,0.72)
    for e in('','_fala','_pisca'): f(ab('retrato_brigida'+e)).save(AR+'retrato_mae'+e+'.png',optimize=True)
def pai_goblin():
    pele=faixa(35,75,-6,0.62,0.78); roupa=faixa(0,16,120,0.6,0.7,70)
    def f(im):
        a=cor_hsv(im,pele); b=np.asarray(cor_hsv(a,roupa)).copy(); o=np.asarray(a); b[:262]=o[:262]; return Image.fromarray(b,'RGBA')
    cena(38,7,48,mundo=0.7,contra=380,chave=1150); M=mats(); k=100; BR=np.array(hx('ece6da')); ba=F(0.08); p=px2(104,262,k,-0.3)
    for i in range(9): q=(i-4)/4; ba.tb([p+V(0.62*q+0.06,0,0.02+0.26*q*q),p+V(0.60*q+0.02,-0.08,-0.34),p+V(0.42*q,-0.06,-1.0+0.42*abs(q))],[0.13,0.18,0.012])
    b=por([ba.malha('ba',M['pano'],lambda v:BR*(0.88+0.12*np.sin(v[:,0]*26+v[:,2]*3))[:,None],0.02)],k)
    cs=F(0.05)
    for (x,y,s) in((82,152,-1),(142,153,1)): c=px2(x,y,k,-0.5); cs.tb([c+V(-0.22*s*-1,0,-0.02),c+V(0,-0.02,0.05),c+V(0.26*s,0,0.18)],[0.05,0.085,0.02])
    s_=por([cs.malha('cs',M['pano'],BR,0.012)],k)
    for e in('','_fala','_pisca'): im=f(ab('retrato_goblin_rei'+e)); im=junta(im,b); im.save(AR+'retrato_goblin_pai'+e+'.png',optimize=True)
TMPD='/home/claude/arte/tmp/'
if __name__=='__main__':
    lia(); mae(); pai_goblin(); json.dump(J,open('/home/claude/pena-e-corda/art/pers/retratos.json','w'))
    W=Image.new('RGB',(1500,720),(90,110,120))
    for i,n in enumerate([TMPD+'lia.png',AR+'retrato_lia.png',AR+'retrato_mae.png',AR+'retrato_goblin_pai.png']): im=Image.open(n).convert('RGBA'); W.paste(im,(i*370,0),im)
    W.save('/tmp/c.png')
