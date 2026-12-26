"""recorta as camadas com alfa, grava webp em art/cine e escreve RECORTE em cinema.gd"""
import os, re, glob, sys
from PIL import Image, ImageFilter
O = '/home/claude/bl_cine/out/'; D = '/home/claude/wt/cine/art/cine/'
W, H = 832, 1728
nomes = ['farol1_fundo', 'farol1_meio', 'farol1_frente', 'farol2_fundo', 'farol3_fundo', 'farol3_frente', 'farol4_fundo', 'trono1_fundo', 'trono1_meio', 'trono1_frente', 'trono2_fundo', 'trono2_meio', 'trono2_penas', 'trono3_fundo', 'trono3_corpo', 'trono3_asa',
         'fim1_fundo', 'fim1_corpo', 'fim2_fundo', 'fim2_meio', 'fim3_fundo', 'fim3_montes', 'fim3_meio', 'fim3_gente', 'fim3_frente', 'parede_fundo', 'parede_frente', 'caverna1_fundo', 'caverna1_meio', 'caverna1_frente', 'caverna2_fundo', 'caverna2_meio', 'caverna2_frente']
LISO = {'fim3_fundo': .5}
rec = []
for n in nomes:
    p = O + n + '.png'
    if not os.path.exists(p): continue
    im = Image.open(p); w0 = im.width
    larg = 1728 if n == 'trono3_asa' else W
    e = larg / w0
    q = 90
    if n.endswith('_fundo'):
        im = im.convert('RGB').filter(ImageFilter.UnsharpMask(1.2, 45, 0))
        if n in LISO: im = im.resize((int(im.width * LISO[n]), int(im.height * LISO[n])), Image.LANCZOS)
    else:
        im = im.convert('RGBA'); a = im.getchannel('A').point(lambda v: 0 if v < 6 else v)
        rgb = im.convert('RGB').filter(ImageFilter.UnsharpMask(1.2, 45, 0)); im = rgb.convert('RGBA'); im.putalpha(a)
        if not a.getbbox(): continue
        x0, y0, x1, y1 = a.getbbox(); x0, y0 = max(0, x0 - 2), max(0, y0 - 2); x1, y1 = min(im.width, x1 + 2), min(im.height, y1 + 2)
        im = im.crop((x0, y0, x1, y1))
        off = -(1728 - W) / 2 if n == 'trono3_asa' else 0
        rec.append('\t"%s": [%.1f, %.1f, %.4f],' % (n, x0 * e + off, y0 * e, e))
    im.save(D + n + '.webp', quality=q, method=6)
for quem in ('arch', 'lobo', 'bram'):
    p = O + 'costas_%s.png' % quem
    im = Image.open(p).convert('RGBA'); w = im.width // 3
    x0 = min(im.crop((w * i, 0, w * i + w, im.height)).getbbox()[0] for i in range(3)); x1 = max(im.crop((w * i, 0, w * i + w, im.height)).getbbox()[2] for i in range(3))
    b = im.getbbox(); m = max(w // 2 - x0, x1 - w // 2) + 2; m = min(m, w // 2)
    t = Image.new('RGBA', (m * 6, b[3] - b[1] + 2))
    for i in range(3): t.paste(im.crop((w * i + w // 2 - m, b[1], w * i + w // 2 + m, b[3])), (m * 2 * i, 2))
    t.save(D + 'costas_%s.webp' % quem, quality=86, method=6)
g = '/home/claude/wt/cine/scripts/cinema.gd'
s = open(g).read()
s = re.sub(r'const RECORTE := \{.*?\n?\}', lambda m: 'const RECORTE := {\n' + '\n'.join(rec) + '\n}', s, count=1, flags=re.S)
open(g, 'w').write(s)
tot = sum(os.path.getsize(f) for f in glob.glob(D + '*.webp')) / 1024
print('total %.0f KB' % tot, sorted(((os.path.getsize(f) // 1024, os.path.basename(f)) for f in glob.glob(D + '*.webp')), reverse=True)[:6])
