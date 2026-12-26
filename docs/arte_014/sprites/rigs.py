"""abrir, mexer e regravar um rig existente sem perder qualidade"""
from b3 import *
def abre_rig(n):
    d=json.load(open(PERS+n+'/rig.json')); A=Image.open(PERS+n+'/atlas.png').convert('RGBA')
    cr=lambda r:A.crop((r[0],r[1],r[0]+r[2],r[1]+r[3]))
    for p in d['partes']: p['im']=cr(p['reg'])
    for r in d['rostos'].values(): r['im']=cr(r['reg'])
    d['util_im']={k:cr(r) for k,r in d['util'].items()}
    for s in d.get('skins',{}).values():
        for r in s.values(): r['im']=cr(r['reg'])
    d['pasta']=n; return d
def _p(n,d): d['pasta']=n; return d
def P_(d,n): return next(p for p in d['partes'] if p['n']==n)
def grava_rig(d,tam=((512,256),(512,512),(1024,512),(1024,1024))):
    n=d.pop('pasta',d['nome']); ims={}
    for p in d['partes']: ims['p_'+p['n']]=p['im']
    for k,r in d['rostos'].items(): ims['r_'+k]=r['im']
    for k,i in d['util_im'].items(): ims['u_'+k]=i
    for s,q in d.get('skins',{}).items():
        for k,r in q.items(): ims['s_'+s+'_'+k]=r['im']
    for W,H in tam:
        pos=empacota({k:i.size for k,i in ims.items()},W,H)
        if pos: break
    assert pos,'não coube '+n
    A=Image.new('RGBA',(W,H),(0,0,0,0))
    for k,i in ims.items(): A.paste(sangra(i),pos[k])
    reg=lambda k:[pos[k][0],pos[k][1],ims[k].width,ims[k].height]
    J={k:v for k,v in d.items() if k!='util_im'}; J['atlas']=[W,H]
    lp=lambda q,r:{**{k:([round(float(x),1) for x in v] if k in('piv','sola') else ([int(x) if float(x)==int(x) else round(float(x),2) for x in v] if k in('off','tam') else v)) for k,v in q.items() if k!='im'},'reg':r}
    J['partes']=[lp(p,reg('p_'+p['n'])) for p in d['partes']]
    J['rostos']={k:{**{x:[round(float(z),2) for z in y] if x in('off','tam') else y for x,y in r.items() if x!='im'},'reg':reg('r_'+k)} for k,r in d['rostos'].items()}
    J['util']={k:reg('u_'+k) for k in d['util_im']}
    if 'skins' in d: J['skins']={s:{k:lp(r,reg('s_'+s+'_'+k)) for k,r in q.items()} for s,q in d['skins'].items()}
    os.makedirs(PERS+n,exist_ok=True); A.save(PERS+n+'/atlas.png',optimize=True); json.dump(J,open(PERS+n+'/rig.json','w'),ensure_ascii=False); print('gravou',n,(W,H))
def media(im,cx=None):
    a=np.asarray(im.convert('RGBA')).astype(float)
    if cx: a=a[int(cx[1]*a.shape[0]):int(cx[3]*a.shape[0]),int(cx[0]*a.shape[1]):int(cx[2]*a.shape[1])]
    m=a[...,3]>240; return a[m][:,:3].mean(0)
def ganho(im,g):
    a=np.asarray(im).astype(float); a[...,:3]=np.clip(a[...,:3]*np.asarray(g),0,255); return Image.fromarray(a.astype(np.uint8),'RGBA')
def poe(d,n,im,off,tam,piv=None,**k):
    p=P_(d,n); p.update(im=im,off=off,tam=tam,**k)
    if piv is not None: p['piv']=piv
