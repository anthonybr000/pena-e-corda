"""fundo da árvore em jpg e o resto (tronco + 15 crescimentos) num atlas só; escreve PECAS em arvore_ui.gd"""
import os, re
from PIL import Image, ImageFilter
O = '/home/claude/bl_cine/out/arv_'; D = '/home/claude/wt/cine/art/'
f = Image.open(O + 'fundo.png').convert('RGB'); e = 868 / f.width
f.filter(ImageFilter.UnsharpMask(1.2, 40, 0)).save(D + 'arv_fundo.jpg', quality=88)
ps = []
for n in ['tronco'] + ['%s%d' % (a, g) for a in ('fogo', 'gelo', 'raio') for g in range(1, 6)]:
    im = Image.open(O + n + '.png').convert('RGBA'); a = im.getchannel('A').point(lambda v: 0 if v < 6 else v)
    im = im.convert('RGB').filter(ImageFilter.UnsharpMask(1.2, 40, 0)).convert('RGBA'); im.putalpha(a)
    if n == 'tronco':
        # as raízes entram no capim: o pé some aos poucos
        import math
        px = im.load()
        for yy in range(int(556 / e), im.height):
            for xx in range(im.width):
                r_, g_, b_, a_ = px[xx, yy]
                if a_:
                    dx = abs(xx * e - 434) / 300
                    lim = 588 - 26 * dx * dx + 5 * math.sin(xx * .11) + 3 * math.sin(xx * .37)
                    k = max(0, min(1, (lim - yy * e) / 12))
                    if r_ + g_ + b_ < 60: k *= max(0, min(1, (574 - yy * e) / 8))
                    px[xx, yy] = (r_, g_, b_, int(a_ * k))
        a = im.getchannel('A')
    b = a.getbbox(); ps.append((n, im.crop(b), b[0], b[1]))
ps.sort(key=lambda p: -p[1].height)
W = 2048; x = y = 2; lin = 0; pos = []
for n, im, ox, oy in ps:
    if x + im.width + 2 > W: x = 2; y += lin + 4; lin = 0
    pos.append((n, im, ox, oy, x, y)); x += im.width + 4; lin = max(lin, im.height)
H = y + lin + 2
A = Image.new('RGBA', (W, H)); L = []
for n, im, ox, oy, x, y in pos:
    A.paste(im, (x, y)); L.append('\t"%s": [%d, %d, %d, %d, %.1f, %.1f, %.4f],' % (n, x, y, im.width, im.height, ox * e, oy * e, e))
A.save(D + 'arv_atlas.webp', quality=88, method=6)
g = '/home/claude/wt/cine/scripts/arvore_ui.gd'; s = open(g).read()
s = re.sub(r'(static var|const) PECAS := \{.*?\n?\}', lambda m: 'const PECAS := {\n' + '\n'.join(L) + '\n}', s, count=1, flags=re.S)
open(g, 'w').write(s); print(A.size, os.path.getsize(D + 'arv_atlas.webp') // 1024, os.path.getsize(D + 'arv_fundo.jpg') // 1024)
