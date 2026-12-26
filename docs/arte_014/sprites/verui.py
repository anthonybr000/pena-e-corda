import sys
from PIL import Image
A='/home/claude/wt/sprites/art/'
ns=['ui_espada','ui_pata','ui_loja','ui_bolsa','ui_fisico','ui_magico','ui_post_ofensiva','ui_post_defensiva','ui_post_elemental']
o=Image.new('RGB',(5*330,2*330+90),(70,96,80))
for i,n in enumerate(ns):
    im=Image.open(A+n+'.png').convert('RGBA'); b=im.resize((320,320),Image.LANCZOS); o.paste(b,((i%5)*330,(i//5)*330),b)
    s=im.resize((52,52),Image.LANCZOS); o.paste(s,(20+i*70,680),s)
o.save('ui2.png')
