"""a Árvore elemental: fundo, tronco e 15 crescimentos (um por grau), na mesma câmera reta.
1 unidade = 100 pontos da tela; x = (px-434)/100, z = (620-py)/100. As curvas são as de arvore_ui.gd (_ponto)."""
from cenas import *
W, H = 868, 620
novo(W, H, 22)
s = bpy.context.scene
s.render.resolution_percentage = 60 if RAP else 125
RAIZ = (434, 402)
PONTAS = {'fogo': ((232, 430), (92, 150)), 'gelo': ((452, 262), (434, 92)), 'raio': ((636, 430), (776, 150))}
PASSOS = [.30, .48, .66, .83, 1.0]


def pt(el, k, y=0.0):
    c, b = PONTAS[el]
    x = RAIZ[0] * (1 - k) ** 2 + 2 * c[0] * (1 - k) * k + b[0] * k * k
    z = RAIZ[1] * (1 - k) ** 2 + 2 * c[1] * (1 - k) * k + b[1] * k * k
    return Vector(((x - 434) / 100, y, (620 - z) / 100))


mundo('6a78c8', .55)
rd = random.Random(7)
# ---------- fundo: noite sobre Alcor
camada('fundo')
ceu = grad('ceu', [(0, '3a56a8'), (.22, '2b3f8c'), (.6, '1a2560'), (1, '0f1540')], 2, 0, 6.4)
malha([(-6, 9, -1), (6, 9, -1), (6, 9, 8), (-6, 9, 8)], [(0, 1, 2, 3)], ceu, False)
es = ilum('estr', 'dfe8ff', 1.3)
for i in range(80): esf((rd.uniform(-4.4, 4.4), 8.8, 1.4 + 4.8 * rd.random() ** .7), rd.uniform(.006, .018), es, seg=8)
esf((3.15, 8.5, 5.25), .40, ilum('lua', 'fff6e0', 1.0)); esf((3.32, 8.05, 5.36), .37, ceu)
nv = mat('nuv', '4a5cb0', .95, 0, emis=.10, emis_cor='6a7ce0')
for x, z, l, q in ((-2.9, 4.5, 2.6, 1), (2.6, 3.7, 2.2, 2), (-3.3, 2.9, 2.0, 4), (.9, 5.55, 1.8, 6)): nuvem((x, 8.2, z), l, nv, q, .2)
sil = mat('sil', '26367e', .9, 0, emis=.08, emis_cor='4a62c8')
for x, h, w in ((-3.9, 1.9, 1.5), (-2.5, 1.3, 1.6), (3.7, 1.7, 1.6), (2.2, 1.15, 1.5)): rocha((x, 7.6, .3), (w, .5, h), sil, int(h * 10), .16, 3)
cs = mat('cast', '33479a', .8, .05, emis=.08, emis_cor='5a74dc'); tl = mat('telh', '26347c', .8, .05); jn = ilum('janela', 'ffc964', 2.4)
for x, h, r in ((-.95, 1.55, .20), (-.45, 2.2, .24), (.35, 2.7, .28), (.95, 2.0, .23), (1.4, 1.5, .19)):
    rev([(r, 0), (r, h), (r * 1.18, h + .03), (r * 1.18, h + .14), (0, h + .14)], cs, 32, loc=(x - .2, 6.6, .3)); rev([(r * 1.3, h + .12), (r * .5, h + .55), (0, h + .85)], tl, 32, loc=(x - .2, 6.6, .3))
    for k in range(3): caixa((x - .2 + rd.uniform(-.5, .5) * r, 6.6 - r - .01, .3 + h * (.35 + .22 * k)), (.05, .05, .09), jn, .015)
caixa((0, 6.7, .85), (2.6, .3, 1.1), cs, .04)
gr = mat('morro', '2f7a5c', .85, .05, var='256650', vesc=1.4, bump=.15)
terreno(lambda x, y: .62 - .035 * x * x - .02 * (y - 1) ** 2 + .07 * noise.noise(Vector((x * 1.2, y * 1.2, 0))) - max(0, -y - 1.5) * 2.2, -5.5, 5.5, -3, 5.5, gr, 90, 50)
gc = [mat('gc%d' % i, c, .7, .05) for i, c in enumerate(('3f9a68', '348a5c', '58ad72'))]
for i in range(70):
    x = rd.uniform(-4.3, 4.3); y = rd.uniform(-1.4, 1.6); capim((x, y, .60 - .035 * x * x - .02 * (y - 1) ** 2), rd.choice(gc), 6, rd.uniform(.14, .28), i, .6)
fl = [mat('fl%d' % i, c, .5, .1, emis=.35, emis_cor=c) for i, c in enumerate(('ff9a4a', '9fe0ff', 'ffe46a'))]
for i in range(30):
    x = rd.uniform(-4.2, 4.2); y = rd.uniform(-1.6, .6); z = .74 - .035 * x * x - .02 * (y - 1) ** 2
    for k in range(5): esf((x + .035 * cos(k * tau / 5), y - .02, z + .035 * sin(k * tau / 5)), .024, fl[i % 3], seg=10)
# ---------- tronco
camada('tronco')
cas = mat('casca', '7a5238', .7, .12, var='5a3a2c', vesc=3.2, bump=.55, bescala=7)
cas2 = mat('casca2', '8d6244', .65, .15, var='6b4630', vesc=3.0, bump=.4, bescala=8)
b0 = pt('gelo', 0)
rev([(1.18, .30), (.78, .48), (.54, .78), (.44, 1.15), (.40, 1.6), (.46, 2.0), (.40, 2.32), (.18, 2.5), (0, 2.52)], cas, 72, lambda a, f: 1 + (.20 * (1 - f) ** 1.6 + .05) * sin(a * 5 + f * 2.6) + .035 * sin(a * 11 + f * 6))
for q, (dx, dy) in enumerate(((-1.75, -.5), (1.8, -.45), (-1.1, -1.15), (1.15, -1.15), (-.2, -1.35), (2.2, .3), (-2.2, .25))):
    tubo([(dx * .22, dy * .2, .95), (dx * .5, dy * .5, .62), (dx * .82, dy * .85, .55), (dx * 1.12, dy * 1.1, .38)], [.26, .19, .12, .03], cas)
for el in PONTAS:
    n = 9
    pts = [pt(el, k / n, .02 * sin(k * 2.0)) for k in range(n + 1)]
    pts[0] = Vector((pts[0].x, 0, pts[0].z - .35))
    tubo(pts, [.30 - .235 * (k / n) ** .8 for k in range(n + 1)], cas2 if el != 'gelo' else cas)
    for i in range(9):                                                   # galhinhos nus
        k = .26 + .72 * i / 9; p = pt(el, k); d = (pt(el, k + .02) - pt(el, k - .02)).normalized(); q = 1 if i % 2 else -1
        n_ = Vector((-d.z, 0, d.x)) * q; L = rd.uniform(.28, .55) * (1.1 - .4 * k)
        tubo([p, p + n_ * L * .5 + d * L * .3 + Vector((0, rd.uniform(-.1, .1), 0)), p + n_ * L * .8 + d * L * .95], [.055 * (1.2 - .6 * k), .032, .008], cas2, 6)
# amuleto gravado
am = mat('amul', 'f2b63a', .3, .5, metal=.3, emis=.4, emis_cor='ffb030')
tubo([(.24 * cos(tau * i / 24), -.50, 1.28 + .24 * sin(tau * i / 24)) for i in range(24)], .028, am, ciclo=True); esf((0, -.47, 1.28), .12, am, (1, .4, 1))
for i in range(8): a = tau * i / 8; tubo([(.15 * cos(a), -.49, 1.28 + .15 * sin(a)), (.20 * cos(a), -.50, 1.28 + .20 * sin(a))], .018, am, suave=False)
# ---------- fogo: folhas em brasa, e a flor de fogo no quinto grau
fg = [mat('fg%d' % i, c, .4, .3, emis=.55, emis_cor=e, var=v, vesc=4) for i, (c, v, e) in enumerate((('ff6a24', 'e23a18', 'ff4a10'), ('ff9a34', 'ff5a20', 'ff7a18'), ('ffc850', 'ff8a2c', 'ffa028')))]


def chama(p, d, L, m, larg=.42):
    """folha em forma de chama: gota com a ponta torta"""
    z = Vector(d).normalized(); y = Vector((0, 1, 0)); x = y.cross(z).normalized(); y = z.cross(x)
    M = Matrix((x, y, z)).transposed().to_4x4()
    pf = [(0, 0), (.16, .05), (.24, .22), (.22, .42), (.13, .66), (.05, .86), (0, 1)]
    o = rev(pf, m, 20)
    for v in o.data.vertices: v.co.x += .16 * v.co.z ** 2.2; v.co.x *= larg / .42; v.co.y *= .5
    o.matrix_basis = Matrix.Translation(Vector(p)) @ M @ Matrix.Diagonal((L, L, L, 1))


def redor(el, g, n, raio, seed):
    """pontos em volta do nó g, espalhados ao longo do galho"""
    r_ = random.Random(seed); k0 = PASSOS[g]; l = []
    for i in range(n):
        k = min(1.02, max(.18, k0 + r_.uniform(-.085, .085))); p = pt(el, k); d = (pt(el, k + .01) - pt(el, k - .01)).normalized(); q = 1 if i % 2 else -1
        nn = Vector((-d.z, 0, d.x)) * q; dirr = (nn * r_.uniform(.6, 1) + d * r_.uniform(-.1, .8)).normalized()
        l.append((p + nn * raio * r_.uniform(.12, .5) + Vector((0, r_.uniform(-.18, .10), 0)), dirr, r_))
    return l


for g in range(5):
    camada('fogo%d' % (g + 1))
    for i, (p, d, r_) in enumerate(redor('fogo', g, 13 + g, .55, g + 1)):
        d2 = (d + Vector((0, 0, .55))).normalized()
        chama(p, d2, r_.uniform(.34, .58), fg[r_.randrange(3)], .5)
    if g == 4:
        c = pt('fogo', 1.0) + Vector((0, .12, 0))
        for anel, (n, L, m) in enumerate(((11, .92, fg[0]), (9, .74, fg[1]), (7, .54, fg[2]))):
            for i in range(n):
                a = tau * i / n + anel * .3; chama(c + Vector((.16 * cos(a), -.06 * anel, .16 * sin(a))), (cos(a), -.10, sin(a) + .12), L, m, .62)
# ---------- gelo: neve no galho, cristais pendentes, floco no topo
gl = gelo_mat('g1', 'b4e6ff', .28); gl2 = gelo_mat('g2', '7cc4f8', .30); nev = mat('nev', 'f4f9ff', .7, .1, emis=.06, emis_cor='cfe4ff')
for g in range(5):
    camada('gelo%d' % (g + 1))
    r_ = random.Random(20 + g)
    for q in (-1, 1):                                                    # ramos de gelo dos dois lados com pingentes
        k = PASSOS[g] - .05; p = pt('gelo', k); L = (.98 - .12 * g) * (1.0 if g < 4 else .8)
        tubo([p, p + Vector((q * L * .55, 0, .16)), p + Vector((q * L, 0, .10))], [.075, .055, .02], gl2)
        for i in range(5):
            u = .22 + .19 * i; b = p + Vector((q * L * u, 0, .15 * sin(u * 2.4))); h = r_.uniform(.18, .40) * (1.1 - .4 * abs(u - .5))
            tubo([b, b - Vector((0, 0, h * .5)), b - Vector((0, 0, h))], [.055, .036, .004], gl if i % 2 else gl2)
            if i % 2 == 0: cristal(b + Vector((0, .02, 0)), r_.uniform(.16, .30), .05, gl, (0, q * r_.uniform(.1, .6), 0))
        meta([(p.x + q * L * f, p.y - .02, p.z + .06 + .13 * sin(f * 2.4), .075 - .03 * f) for f in (.1, .28, .46, .64, .82)], nev, .03)
    if g == 4:
        c = pt('gelo', 1.0) + Vector((0, .14, .02))
        for i in range(6):
            a = pi / 2 + i * pi / 3; d = Vector((cos(a), 0, sin(a)))
            cristal(c + d * .18, .78, .085, gl, (0, pi / 2 - a, 0))
            for q in (-1, 1): cristal(c + d * .50, .34, .055, gl2, (0, pi / 2 - a + q * .9, 0))
        for i in range(6):
            a = i * pi / 3; cristal(c + Vector((cos(a), 0, sin(a))) * .18, .46, .07, gl2, (0, pi / 2 - a, 0))
# ---------- raio: cristais amarelos em pontas
ra = [mat('ra%d' % i, c, .15, .6, emis=.42, emis_cor=e) for i, (c, e) in enumerate((('ffe04a', 'ffb400'), ('fff2a0', 'ffd020'), ('f7b52a', 'ff9000')))]
for g in range(5):
    camada('raio%d' % (g + 1))
    r_ = random.Random(40 + g)
    for i, (p, d, _) in enumerate(redor('raio', g, 9 + g, .42, 50 + g)):
        a = math.atan2(d.x, d.z); cristal(p, r_.uniform(.30, .62), r_.uniform(.07, .115), ra[r_.randrange(3)], (r_.uniform(-.2, .2), a, r_.random()), 5 + i % 2, .4)
    if g == 4:
        c = pt('raio', 1.0) + Vector((0, .14, 0))
        for i in range(10):
            a = tau * i / 10 + .16; cristal(c + Vector((cos(a), 0, sin(a))) * .22, .82 if i % 2 == 0 else .50, .12 if i % 2 == 0 else .09, ra[i % 3], (0, pi / 2 - a, 0), 5, .45)
sol((42, 12, 30), 2.6, 'ffeccf', 12); sol((58, 0, 165), 1.8, '8fa8ff', 20)
area((-3.2, -2.5, 3.6), (-2.4, 0, 3), 1.5, 45, 'ff9a50'); area((3.2, -2.5, 3.6), (2.4, 0, 3), 1.5, 45, 'ffe070'); area((0, -2.5, 5.2), (0, 0, 4), 1.5, 40, '9fd8ff')
camera((0, -14, 3.1), (0, 0, 3.1), orto=6.2)
rende('arv', ['fundo', 'tronco'] + ['%s%d' % (e, g) for e in ('fogo', 'gelo', 'raio') for g in (1, 2, 3, 4, 5)])
