"""compose rigs at rest: comp.compose(name, scale, rosto)"""
import json,os,sys,math
from PIL import Image
P='/home/claude/wt/sprites/art/pers/'
def load(n):
    return json.load(open(P+n+'/rig.json')), Image.open(P+n+'/atlas.png').convert('RGBA')
def compose(n,s=0.8,rosto='',bg=(96,128,104,255),pad=20):
    d,im=load(n)
    xs=[];ys=[]
    for p in d['partes']:
        xs+= [p['off'][0],p['off'][0]+p['tam'][0]]; ys+=[p['off'][1],p['off'][1]+p['tam'][1]]
    x0,x1,y0,y1=min(xs)-pad,max(xs)+pad,min(ys)-pad,max(ys)+pad
    c=Image.new('RGBA',(int((x1-x0)*s),int((y1-y0)*s)),bg)
    def put(off,tam,reg):
        a=im.crop((reg[0],reg[1],reg[0]+reg[2],reg[1]+reg[3])).resize((max(1,round(tam[0]*s)),max(1,round(tam[1]*s))),Image.LANCZOS)
        c.alpha_composite(a,(max(0,round((off[0]-x0)*s)),max(0,round((off[1]-y0)*s))))
    for p in sorted(d['partes'],key=lambda p:p['z']):
        put(p['off'],p['tam'],p['reg'])
        if p['n']=='cabeca' and rosto and rosto in d['rostos']:
            r=d['rostos'][rosto]; put(r['off'],r['tam'],r['reg'])
    return c
def sheet(ims,cols=4,bg=(60,60,60)):
    w=max(i.width for i in ims);h=max(i.height for i in ims)
    rows=math.ceil(len(ims)/cols)
    o=Image.new('RGB',(w*cols,h*rows),bg)
    for k,i in enumerate(ims):
        o.paste(i.convert('RGB'),((k%cols)*w,(k//cols)*h))
    return o
if __name__=='__main__':
    out=sys.argv[1];s=float(sys.argv[2]);cols=int(sys.argv[3])
    ims=[]
    for a in sys.argv[4:]:
        n,_,r=a.partition(':'); ims.append(compose(n,s,r))
    sheet(ims,cols).save(out)
