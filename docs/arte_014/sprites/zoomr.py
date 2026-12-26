from cab import *
import sys
ims=[]
for n in sys.argv[2].split(','):
    for r in sys.argv[3].split(','):
        c=cab(n,'' if r=='n' else r,4.0); d,_=load(n); p=next(q for q in d['partes'] if q['n']=='cabeca'); o=[(d['pontos']['olho'][i]-p['off'][i])*4 for i in (0,1)]
        x,y=int(o[0]-90),int(o[1]-130); t=Image.new('RGBA',(320,330),(96,128,104,255)); t.paste(c,(-x,-y)); ims.append(t.resize((240,248)))
sheet(ims,int(sys.argv[4])).save(sys.argv[1])
