from cenas import *
CENA = [a for a in sys.argv[1:] if a in ('1', '2', '3')]


def c1():
    """a boca da caverna na Planície dos Ventos"""
    novo(samples=26)
    mundo('a9cdf5', .85)
    camada('fundo')
    ceu = grad('ceu', [(0, 'fff0cf'), (.14, 'd8ecf4'), (.4, '86c0ee'), (1, '3f86d6')], 2, 0, 150)
    malha([(-150, 160, -40), (150, 160, -40), (150, 160, 170), (-150, 160, 170)], [(0, 1, 2, 3)], ceu, False)
    nv = mat('nuvem', 'ffffff', .9, 0, emis=.35, emis_cor='cfe2ff')
    for x, z, l, s in ((-30, 74, 40, 1), (24, 96, 46, 2), (-6, 116, 34, 3), (38, 60, 30, 5), (-44, 40, 26, 8)): nuvem((x, 140 - s, z), l, nv, s, .24)
    cp = mat('campo', 'd9b75a', .85, 0, var='b9a24c', vesc=.12)
    terreno(lambda x, y: -.6 + 1.6 * noise.noise(Vector((x * .05, y * .05, 3))), -90, 90, 14, 130, cp, 80, 80)
    mt = mat('mont', '8fa7c8', .9, 0, var='7a93ba', vesc=.1, emis=.12, emis_cor='a9c8f0')
    for x, y, a, b in ((-40, 118, 26, 20), (44, 124, 30, 26), (0, 130, 34, 15)): rocha((x, y, -3), (a, 9, b), mt, int(a), .2)
    camada('meio')
    pd = mat('rocha', '8a7a72', .8, .05, var='6e6266', vesc=.55, bump=.4, bescala=2.6, topo='a9a55a', topo_lim=.86)
    pe = mat('rochae', '4c4350', .85, .05, var='3a3444', vesc=.6, bump=.4, bescala=2.5)
    # o morro: uma parede de rocha com um buraco enorme
    def morro(u, v):
        a = pi * u                                                       # volta da boca
        r0x, r0z = 2.9, 4.5
        r = v ** .9
        x = -(r0x + 7.5 * r) * cos(a); z = (r0z + 5.2 * r * (1 - .25 * sin(3 * a) ** 2)) * sin(a) ** .75
        y = 5.0 - 1.9 * sin(min(1, v * 2.2) * pi / 2) + 6.5 * v * v
        q = Vector((x * .42, y * .3, z * .42))
        d = noise.fractal(q, .9, 2, 4) * (.75 if v > 0 else .3) + noise.cell(q * 1.7) * .28
        return (x + d * .55, y - d * 1.1, z + d * .5 - .4)
    n, k = 130, 60
    malha([morro(i / n, j / k) for j in range(k + 1) for i in range(n + 1)], [(j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1) for j in range(k) for i in range(n)], pd)
    # garganta escura
    def garg(u, v):
        a = pi * u; s = 1 - .45 * v
        d = noise.fractal(Vector((cos(a) * 2, v * 3, sin(a) * 2)), .9, 2, 3) * .35
        return (-(2.95 * s + d) * cos(a), 4.9 + 7 * v, (4.55 * s + d) * sin(a) ** .75 - .4)
    malha([garg(i / 60, j / 20) for j in range(21) for i in range(61)], [(j * 61 + i, (j + 1) * 61 + i, (j + 1) * 61 + i + 1, j * 61 + i + 1) for j in range(20) for i in range(60)], pe)
    caixa((0, 12.2, 2), (9, .2, 9), ilum('breu', '0a0814', 1), 0)
    ponto((0, 10.6, 1.0), 130, '49d6e8', .5)                              # um brilho de cristal lá no fundo
    rd = random.Random(3)
    for i in range(15):                                                  # dentes de pedra
        u = (i + .5) / 15; a = pi * (.13 + .74 * u); L = rd.uniform(.5, 1.7) * (.6 + .6 * sin(a))
        x, z = -2.75 * cos(a), 4.35 * sin(a) ** .75 - .25
        tubo([(x, 4.7 + rd.uniform(-.2, .8), z + .4), (x, 4.7, z - L * .45), (x + rd.uniform(-.05, .05), 4.7, z - L)], [.30, .16, .01], pe)
    for i in range(9):
        x = rd.choice((-1, 1)) * rd.uniform(1.5, 2.9); tubo([(x, 4.4, -.6), (x, 4.4, rd.uniform(.3, .9))], [.24, .015], pe, suave=False)
    gr = mat('chaocp', 'dcb95c', .85, 0, var='a98f48', vesc=.7, bump=.2)
    def chao(x, y): return -.35 + .22 * noise.noise(Vector((x * .35, y * .35, 1))) + .02 * abs(x) ** 1.5
    terreno(chao, -9, 9, -9, 13, gr, 90, 100)
    tr = mat('trilhac', 'b98e63', .9, 0, var='d0a878', vesc=1.5)
    vs, fs = [], []
    N = 60
    for i in range(N + 1):
        y = -9 + 14.5 * i / N; x = 1.1 * sin(i / N * 4.4 + .6) * (1 - i / N) ; w = .72 - .25 * i / N
        for q in range(7):
            u = q / 6 * 2 - 1; vs.append((x + u * w, y, chao(x + u * w, y) + .02 + .03 * (1 - u * u)))
    for i in range(N):
        for q in range(6): a = i * 7 + q; fs.append((a, a + 1, a + 8, a + 7))
    malha(vs, fs, tr)
    ca = [mat('capa%d' % i, c, .7, .05) for i, c in enumerate(('e2c25e', 'c9a64a', 'b7b254'))]
    for i in range(70):
        y = rd.uniform(-7, 3.6); x = rd.uniform(-5, 5); px = 1.1 * sin((y + 9) / 14.5 * 4.4 + .6) * (1 - (y + 9) / 14.5)
        if abs(x - px) < 1.0: continue
        capim((x, y, chao(x, y)), rd.choice(ca), 7, rd.uniform(.35, .7), i, .55)
    for i in range(16):
        y = rd.uniform(-6, 4.4); q = rd.choice((-1, 1)); x = q * rd.uniform(1.6, 4.6); r = rd.uniform(.2, .6); rocha((x, y, chao(x, y) + r * .25), (r * 1.25, r, r * .85), pd, i, .25, 3)
    camada('frente')
    cf = mat('capf', '8a6c34', .8, 0); rf = mat('rf', '4c4048', .85, .05)
    for i in range(10):
        q = -1 if i < 5 else 1; capim((q * (.80 + .16 * (i % 5)), -9.8 + .1 * (i % 3), .55 + .10 * (i % 4)), cf, 12, 1.15, 60 + i, .4)
    rocha((-1.5, -9.4, .25), (.6, .5, .65), rf, 5); rocha((1.55, -9.4, .2), (.55, .5, .75), rf, 7)
    sol((46, 8, -38), 4.0, 'fff0cf', 5); sol((60, 0, 150), 1.2, 'ffd9a0', 30)
    camera((0, -14.5, 2.1), (0, 0, 3.6), 33)
    rende('caverna1', ['fundo', 'meio', 'frente'])


def cogumelo(loc, h, m, ca):
    with grupo(loc):
        tubo([(0, 0, -.05), (.03 * h, 0, h * .5), (0, 0, h * .86)], [.13 * h, .09 * h, .08 * h], ca)
        rev([(0, h * 1.1), (.22 * h, h * 1.06), (.42 * h, h * .92), (.48 * h, h * .78), (.40 * h, h * .76), (.0, h * .84)], m, 40)


def morcego(loc, s, rot=0.0):
    m = mat('morc', '7a6796', .6, .1); mo = mat('morco', '9a84b4', .6, .1); asa = mat('morcasa', '5a4d7c', .6, .1); pr = mat('preto', '15131c', .4)
    with grupo(loc, (0, 0, rot), s):                                      # pendurado: cabeça embaixo
        esf((0, 0, -.42), .22, m, (.9, .85, 1.25)); esf((0, -.04, -.78), .2, mo)
        for q in (-1, 1):
            esf((q * .13, -.0, -.95), .08, m, (.7, .5, 1.3), (0, -q * .4, 0)); esf((q * .13, -.10, -.42), .24, asa, (.55, .55, 1.35), (0, q * .12, 0))
            tubo([(q * .035, -.225, -.79), (q * .075, -.22, -.77), (q * .115, -.19, -.785)], [.006, .011, .006], pr); tubo([(q * .06, 0, -.12), (q * .06, 0, .06)], .03, m, suave=False)
        esf((0, -.235, -.735), .028, pr)


def c2():
    """por dentro: a luz da boca fica para trás e o brilho mora lá embaixo"""
    novo(samples=26)
    mundo('3a3060', .75)
    pd = mat('rocha', '6f5f72', .85, .05, var='4c4058', vesc=.5, bump=.45, bescala=2.2)
    pe = mat('rochaf', '4a3f58', .9, .05, var='332c44', vesc=.5, bump=.4, bescala=2.2)
    rd = random.Random(12)
    def tunel(u, v, R, y0, y1, seed, m):
        pass
    camada('fundo')
    # salão fundo: anel de rocha que desce para um clarão dourado
    def casca(R0, R1, y0, y1, seed, m, amp=1.0, nu=110, nv=46, cz=2.6, a0=0.0, a1=tau):
        def p(u, v):
            a = a0 + (a1 - a0) * u; R = R0 + (R1 - R0) * v; y = y0 + (y1 - y0) * v
            d = noise.fractal(Vector((cos(a) * 1.7 + seed, y * .28, sin(a) * 1.7)), .85, 2, 5) * amp
            return ((R + d) * cos(a) * .82, y, cz + (R * 1.25 + d) * sin(a) - (y - y0) * .12)
        malha([p(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)], [(j * (nu + 1) + i, (j + 1) * (nu + 1) + i, (j + 1) * (nu + 1) + i + 1, j * (nu + 1) + i + 1) for j in range(nv) for i in range(nu)], m)
    casca(3.6, 2.4, 5, 24, 3, pe, .9)
    casca(1.9, 1.2, 14, 34, 8, mat('rochad', '5a4450', .9, 0, var='3e3040', vesc=.6, bump=.4, bescala=2), .6, cz=1.0)
    caixa((0, 33, -1), (12, .2, 14), ilum('ouroF', 'ffb648', 1.0), 0)
    ponto((0, 29, 0), 2600, 'ffb040', .8); ponto((0, 21, .6), 700, 'ffa030', .6)
    cz = mat('cristz', '58e6f2', .15, .6, emis=1.5, emis_cor='2fc8e8'); cr = mat('cristr', 'f29af0', .15, .6, emis=1.3, emis_cor='d85ae0')
    cgm = mat('cogum', '63f0d0', .35, .4, emis=1.3, emis_cor='22d8b0'); cgc = mat('cogc', 'd8f4ea', .5, .1, emis=.35, emis_cor='60e0c0')
    for i, (x, y, z, h, m) in enumerate(((-1.9, 13, -.6, 1.4, cz), (1.8, 15, -.5, 1.5, cr), (-1.5, 18, -.3, 1.2, cr), (1.6, 20, -.4, 1.2, cz))): tufo_gelo((x, y, z), h, m, 6, i, .5)
    for x, y, z, c in ((-1.6, 12.6, .3, '30d0f0'), (1.6, 14.6, .4, 'e060e8')): ponto((x, y - .5, z), 90, c, .3)
    camada('meio')
    casca(3.05, 3.4, -6, 6.5, 5, pd, .85, 130, 60, 2.7)
    # chão de lajes que desce
    terreno(lambda x, y: -.45 + .22 * noise.noise(Vector((x * .7, y * .5, 2))) + .10 * noise.cell(Vector((x * .9, y * .8, 0))) + .10 * abs(x) ** 1.6 - max(0, y - 1) * .10, -4, 4, -6, 9, pd, 90, 110)
    for i in range(26):                                                  # estalactites
        a = rad(rd.uniform(28, 152)); y = rd.uniform(-1.5, 6); x = 2.5 * cos(a); z = 2.7 + 3.75 * sin(a) + .3; L = rd.uniform(.5, 1.9)
        tubo([(x, y, z + .3), (x, y, z - L * .4), (x, y, z - L)], [rd.uniform(.2, .34), .15, .012], pd)
    for i in range(11):
        q = rd.choice((-1, 1)); x = q * rd.uniform(1.35, 2.3); y = rd.uniform(-1, 6); L = rd.uniform(.4, 1.3); tubo([(x, y, -.6), (x, y, -.4 + L * .5), (x, y, -.4 + L)], [.28, .14, .012], pd)
    for i, (x, y, h, m) in enumerate(((-1.75, .6, 1.0, cz), (1.85, 1.8, 1.25, cr), (-1.9, 4.6, 1.2, cr), (1.7, 5.6, .9, cz))): tufo_gelo((x, y, -.2), h, m, 6, i + 4, .5)
    for x, y, c in ((-1.5, .3, '30d0f0'), (1.55, 1.4, 'e060e8'), (-1.6, 4.2, 'e060e8')): ponto((x, y, .5), 42, c, .25)
    for i, (x, y, h) in enumerate(((1.35, -.3, .42), (1.62, -.05, .6), (1.85, -.45, .34), (-1.35, 2.2, .5), (-1.62, 2.0, .36), (-1.5, -1.2, .4), (-1.75, -1.0, .58))): cogumelo((x, y, -.32), h, cgm, cgc)
    ponto((1.55, -.5, .45), 22, '30e8c0', .2); ponto((-1.5, -1.4, .4), 20, '30e8c0', .2)
    for i, (x, y, z, s) in enumerate(((-.95, -.2, 5.35, .95), (-.30, .3, 5.65, .85), (.38, -.3, 5.5, .95), (1.02, .4, 5.3, .8), (-1.45, .8, 4.9, .75))): morcego((x, y, z), s, .3 * sin(i * 2))
    camada('frente')
    pf = mat('rochafr', '2a2238', .9, .05, bump=.3, bescala=2)
    for i in range(9):
        q = -1 if i % 2 else 1; x = q * (.62 + .10 * i); L = 1.0 + .22 * i; tubo([(x, -4.2, 6.6), (x, -4.2, 5.6 - L * .3), (x, -4.2, 5.4 - L)], [.32, .18, .014], pf)
    rocha((-1.35, -4.0, -.1), (.55, .5, .8), pf, 3); rocha((1.4, -4.1, -.15), (.6, .5, .7), pf, 9)
    # a luz do dia que entra pela boca, atrás de quem olha
    foco((-1.5, -7.4, 5.5), (.35, 1.6, -.2), 1500, 'fff0d0', 34, .6, .25); area((0, -1.5, 2.2), (0, 1.4, 6), 2.0, 60, 'b9a8ff')
    area((0, -9, 5), (0, 0, 2), 3, 120, 'c8d0ff')
    camera((0, -8.0, 2.5), (0, 2, 2.75), 29)
    rende('caverna2', ['fundo', 'meio', 'frente'])


def c3():
    """a parede lisa de Teodor; Arch e o lobo pequenos olhando para cima"""
    novo(samples=26)
    mundo('2c2646', .55)
    camada('fundo')
    pd = mat('parede', '7b6a7e', .82, .06, var='675870', vesc=.7, bump=.20, bescala=3.0)
    pl = mat('lisa', '94829a', .7, .1, var='857590', vesc=.6, bump=.08, bescala=5)
    def par(x, z):
        k = max(0, 1 - max(abs(x) / 1.75, abs(z - 3.4) / 3.0) ** 6)         # miolo liso
        b = noise.fractal(Vector((x * .7, z * .7, 1)), .9, 2, 5) * .5 + noise.cell(Vector((x * 1.1, z * 1.1, 3))) * .22
        return -(b * (1 - .88 * k)) + .28 * k
    nx, nz = 120, 200
    malha([(-4 + 8 * i / nx, par(-4 + 8 * i / nx, -2.5 + 12 * j / nz), -2.5 + 12 * j / nz) for j in range(nz + 1) for i in range(nx + 1)], [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(nz) for i in range(nx)], pl)
    terreno(lambda x, y: -.35 + .15 * noise.noise(Vector((x * .8, y * .8, 2))) + .07 * abs(x) ** 1.8, -4, 4, -6, .6, pd, 70, 60)
    rd = random.Random(5)
    for q in (-1, 1):
        for i in range(7): rocha((q * (2.3 + rd.uniform(0, .5)), -.4 - .5 * rd.random(), -.2 + 1.35 * i), (.62, .6, .8), pd, i + (9 if q > 0 else 0), .25, 3)
    cz = mat('cristz', '58e6f2', .15, .6, emis=1.4, emis_cor='2fc8e8'); cr = mat('cristr', 'f29af0', .15, .6, emis=1.2, emis_cor='d85ae0')
    cgm = mat('cogum', '63f0d0', .35, .4, emis=1.2, emis_cor='22d8b0'); cgc = mat('cogc', 'd8f4ea', .5, .1, emis=.35, emis_cor='60e0c0')
    tufo_gelo((-1.75, -.7, -.3), .95, cz, 6, 2, .5); tufo_gelo((1.8, -.6, -.3), 1.1, cr, 6, 4, .5)
    for i, (x, h) in enumerate(((-1.2, .32), (-1.42, .46), (1.25, .4), (1.45, .28))): cogumelo((x, -.75, -.3), h, cgm, cgc)
    ponto((-1.6, -1.2, .5), 34, '30d0f0', .3); ponto((1.6, -1.2, .5), 34, 'e060e8', .3)
    camada('frente')
    with grupo((-.42, -2.6, -.3), (0, 0, rad(180 - 10)), .78): arch(0, .05, cabeca=-14, bow='mao')
    with grupo((.42, -2.5, -.3), (0, 0, rad(180 + 12)), .74): lobo(pose='senta', cabeca=-14)
    foco((-3.0, -5.5, 9.0), (0, 0, 3.2), 620, 'ffe6c0', 46, .9, .5); area((0, -5, 1.5), (0, 0, 2.5), 2, 60, 'ffb684')
    camera((0, -9.0, 2.6), (0, 0, 2.95), 38)
    rende('parede', ['fundo', 'frente'])


for c in CENA or ['1', '2', '3']:
    {'1': c1, '2': c2, '3': c3}[c]()
