import re
p='/home/claude/wt/sprites/scripts/historia.gd'; L=open(p).read().split('\n')
E={
'm1':'- serio feliz feliz','m3':'serio serio','m4':'medo surpreso serio serio','m10':'medo serio bravo serio','m16':'- surpreso medo serio','m18':'- surpreso triste triste triste',
'm19':'- medo bravo serio','m20':'medo bravo serio serio','w20':'- triste surpreso triste serio feliz','m21':'serio serio -','m22':'bravo serio bravo','w22':'- serio surpreso','m25':'surpreso - serio',
'm26':'bravo serio triste','w26':'triste serio surpreso feliz','m28':'- serio','m30':'bravo bravo bravo','w30':'bravo bravo feliz triste triste','m33':'bravo serio','m35':'bravo serio serio',
'w35':'surpreso - serio surpreso triste serio feliz','m36':'triste triste feliz','m37':'serio serio','m38':'- bravo','m40':'bravo serio bravo','w40':'triste - serio','m41':'serio surpreso','m44':'- serio',
'm46':'surpreso -','m48':'bravo serio serio','m49':'medo','m50':'medo - bravo','x50':'bravo surpreso bravo','w50':'- feliz serio triste triste triste',
'm51':'serio serio serio triste triste surpreso serio serio','m54':'surpreso','m55':'- serio','m56':'serio -','m60':'medo','m61':'- serio','m65':'surpreso serio','w65':'serio feliz -','m66':'- serio',
'm70':'- serio feliz triste','w70':'surpreso triste - triste','m71':'- serio','m72':'surpreso','m75':'- serio bravo','w75':'serio triste bravo triste','m76':'serio serio','m77':'-','m78':'-','m79':'- triste',
'm80':'serio serio','w80':'- serio feliz','m81':'serio serio','m86':'- serio','m90':'- serio','m91':'-','m95':'- medo bravo','w95':'surpreso','m96':'- serio','m97':'triste bravo','m98':'- triste','m99':'- medo serio',
'w99':'- serio','m100':'bravo bravo serio','x100':'bravo','y100':'dor dor','w100':'triste surpreso - - feliz feliz','fim2':'feliz triste -'}
k=None;i=0;usa={};vis=set()
for n,l in enumerate(L):
    m=re.match(r'\t"(\w+)": \[$',l)
    if m: k=m.group(1); i=0; vis.add(k); continue
    if k and l.startswith('\t],'):
        assert i==len(E[k].split()),(k,i,len(E[k].split())); k=None; continue
    m=re.match(r'^(\t\t\[")((?:[^"\\]|\\.)*)(", ")((?:[^"\\]|\\.)*)("(?:, "\w+")?)\],$',l)
    if k and l.startswith('\t\t["'):
        assert m,l; e=E[k].split()[i]; i+=1; f=m.group(2)
        assert (e=='-')==(f in('Narrador','Diário de Celeste')),(k,i,f,e)
        L[n]=m.group(1)+f+m.group(3)+m.group(4)+'"'+('' if e=='-' else ', "%s"'%e)+'],'
        if e!='-': usa.setdefault(f,set()).add(e)
assert vis==set(E),(vis^set(E))
s='\n'.join(L)
s=s.replace('Três dias sem abrir os olhos."]','Três dias sem abrir os olhos.", "serio"]')
s=s.replace('''## Regra: poucas falas''','''## Cada fala é [falante, texto, emoção]; a emoção é opcional ("bravo", "triste", "surpreso", "serio", "feliz",
## "medo", "dor") e escolhe o rosto do retrato (dialog.gd). Sem ela, vale o rosto de repouso de cada um.
## Regra: poucas falas''',1)
open(p,'w').write(s)
for f,e in sorted(usa.items()): print(f,sorted(e))
