import sys
from PIL import Image
fs=sys.argv[2:]; h=int(sys.argv[1])
ims=[]
for f in fs:
    p=f if f.startswith('/') else f'/home/claude/bl_cine/out/{f}.png'
    im=Image.open(p).convert('RGBA'); b=Image.new('RGBA',im.size,(120,90,140,255)); b.alpha_composite(im); im=b.convert('RGB'); ims.append(im.resize((int(im.width*h/im.height),h)))
W=Image.new('RGB',(sum(i.width+6 for i in ims),h)); x=0
for i in ims: W.paste(i,(x,0)); x+=i.width+6
W.save('/home/claude/tmp/v.png')
