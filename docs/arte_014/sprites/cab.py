from comp import *
import sys
def cab(n,r,s=1.5):
    d,im=load(n); p=next(q for q in d['partes'] if q['n']=='cabeca'); W,H=int(p['tam'][0]*s),int(p['tam'][1]*s)
    c=Image.new('RGBA',(W,H),(96,128,104,255))
    def put(q):
        g=q['reg']; a=im.crop((g[0],g[1],g[0]+g[2],g[1]+g[3])).resize((max(1,round(q['tam'][0]*s)),max(1,round(q['tam'][1]*s))),Image.LANCZOS)
        c.alpha_composite(a,(max(0,round((q['off'][0]-p['off'][0])*s)),max(0,round((q['off'][1]-p['off'][1])*s))))
    put(p)
    if r and r in d['rostos']: put(d['rostos'][r])
    return c
if __name__=='__main__':
    ns=sys.argv[2].split(','); rs=sys.argv[3].split(',') if len(sys.argv)>3 else ['','brava','dor','pisca']; s=float(sys.argv[4]) if len(sys.argv)>4 else 1.2
    ims=[cab(n,r if r!='n' else '',s) for n in ns for r in rs]
    k=int(sys.argv[5]) if len(sys.argv)>5 else 8
    sheet(ims,k).save(sys.argv[1])
