import json,subprocess
from fontTools.ttLib import TTFont
B='/home/claude/fontes/'
SRC={'ja':B+'expo-google-fonts-m-plus-rounded-1c-0.4.4/package/800ExtraBold/MPLUSRounded1c_800ExtraBold.ttf','ko':B+'expo-google-fonts-jua-0.4.1/package/400Regular/Jua_400Regular.ttf','ko2':B+'expo-google-fonts-noto-sans-kr-0.4.4/package/800ExtraBold/NotoSansKR_800ExtraBold.ttf','zh':B+'expo-google-fonts-noto-sans-sc-0.4.4/package/800ExtraBold/NotoSansSC_800ExtraBold.ttf'}
legal=json.load(open('i18n/legal.json'))
def chars(l): return set(''.join(json.load(open(f'i18n/{l}.json')).values()))
lat=set()
for f in ('texto','titulo','sim1','sim2'): lat|=set(TTFont(f'fonts/{f}.ttf').getBestCmap())
for n,src in SRC.items():
    old=TTFont(f'fonts/{n}.ttf'); oc=set(old.getBestCmap()); l='ko' if n=='ko2' else n
    need=oc|{ord(c) for c in chars(l)}
    full=set(TTFont(src).getBestCmap())
    novo=sorted(chr(c) for c in need-oc if c in full)
    miss=[chr(c) for c in need if c not in full and c not in oc and c not in lat]
    print(n,'novos',len(novo),'sem glifo',miss)
    if not novo: continue
    open('/tmp/u.txt','w').write(''.join(chr(c) for c in sorted(need)))
    import os
    a=os.path.getsize(f'fonts/{n}.ttf')
    subprocess.run(['pyftsubset',src,'--text-file=/tmp/u.txt',f'--output-file=fonts/{n}.ttf','--layout-features=*','--no-hinting'],check=True)
    t=TTFont(f'fonts/{n}.ttf'); print('  ',a,os.path.getsize(f'fonts/{n}.ttf'),t['hhea'].ascent,old['hhea'].ascent,t['hhea'].descent,old['hhea'].descent,t['head'].unitsPerEm,old['head'].unitsPerEm, 'perdidos',len(oc-set(t.getBestCmap())))
