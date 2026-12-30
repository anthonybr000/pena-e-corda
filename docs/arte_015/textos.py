import re,subprocess,json,glob,sys
SKIP={'qa.gd','dev_panel.gd','shots15.gd','shots14.gd','cavaleiro_x.gd'}
def lits(src):
    out=[];i=0;n=len(src)
    while i<n:
        c=src[i]
        if c=='#':
            j=src.find('\n',i); i=n if j<0 else j; continue
        if c=='"':
            if src.startswith('"""',i): i=src.index('"""',i+3)+3; continue
            j=i+1; b=''
            while src[j]!='"':
                if src[j]=='\\':
                    b+={'n':'\n','t':'\t'}.get(src[j+1],src[j+1]); j+=2
                else: b+=src[j]; j+=1
            out.append(b); i=j+1; continue
        if c=="'":
            j=src.find("'",i+1); i=j+1; continue
        i+=1
    return out
en=json.load(open('i18n/en.json'))
seen=set(); res=[]
for f in sorted(glob.glob('scripts/*.gd')):
    b=f.split('/')[-1]
    if b in SKIP or b.startswith('shots'): continue
    try: old=set(lits(subprocess.run(['git','show','HEAD:'+f],capture_output=True,text=True,check=True).stdout))
    except subprocess.CalledProcessError: old=set()
    for s in lits(open(f).read()):
        if s in old or s in en or s in seen: continue
        if not re.search(r'[A-Za-zÀ-ú]',s): continue
        if re.fullmatch(r'[a-z0-9_./%:\-\[\]{}]+',s) or s.startswith('res://') or re.fullmatch(r'[A-Z][A-Za-z0-9]*_?[A-Za-z0-9_]*',s) and '_' in s: continue
        seen.add(s); res.append((b,s))
json.dump([s for _,s in res],open('/tmp/novos.json','w'),ensure_ascii=False,indent=0)
cur=''
for i,(b,s) in enumerate(res):
    if b!=cur: print('##',b); cur=b
    print(i,repr(s)[1:-1])
