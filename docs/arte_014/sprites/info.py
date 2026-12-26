import json,os,sys
from PIL import Image
P='/home/claude/wt/sprites/art/pers/'
for n in sorted(os.listdir(P)):
    d=json.load(open(P+n+'/rig.json'))
    im=Image.open(P+n+'/atlas.png')
    print(n,im.size,'alt',d['altura'],'rostos',list(d['rostos']),'util',list(d['util']),'pt',list(d['pontos']),'gelo',len(d['gelo']),'sk',list(d.get('skins',{})))
    print('   ',' '.join(f"{p['n']}<{p['pai']}" for p in sorted(d['partes'],key=lambda p:p['z'])))
