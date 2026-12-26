from cenas import *
CENA = [a for a in sys.argv[1:] if a in ('1', '2', '3', '4', '5', '6')]
P = None


def aurora_ceu(lua=None, seed=0):
    """céu da noite no cume: degradê, estrelas; a aurora entra depois, em código"""
    ceu = grad('ceu', [(0, '7f9be6'), (.16, '5a6fcb'), (.4, '34409a'), (.75, '1c2360'), (1, '12163f')], 2, -10, 150)
    malha([(-160, 160, -60), (160, 160, -60), (160, 160, 420), (-160, 160, 420)], [(0, 1, 2, 3)], ceu, False)
    rd = random.Random(seed); es = ilum('estr', 'e8f0ff', 1.6)
    for i in range(110):
        esf((rd.uniform(-60, 60), 158, 25 + rd.random() ** .8 * 125), rd.uniform(.14, .42), es, seg=8)
    if lua:
        esf(lua[:3], lua[3], ilum('lua', 'fff8ea', 1.05), seg=48)
        for i in range(9):
            a = rd.uniform(0, tau); q = rd.uniform(.1, .78) * lua[3]
            esf((lua[0] + q * cos(a), lua[1] - math.sqrt(max(0, lua[3] ** 2 - q * q)), lua[2] + q * sin(a)), lua[3] * rd.uniform(.05, .16), ilum('cratera', 'd8d2ee', 1.0), (1, .25, 1), seg=24)


def montes(y, base, lista, m, seed=0):
    for i, (x, h, w) in enumerate(lista):
        n = 9
        def hh(px, py):
            d = math.hypot(px, py * 1.3)
            k = max(0, 1 - d) ** 1.25
            r = noise.fractal(Vector((px * 2.2 + i * 9 + seed, py * 2.2, 3)), .8, 2, 5)
            return k * (1 + .10 * r) + .05 * r * max(0, 1 - d)
        o = terreno(hh, -1.05, 1.05, -1.05, 1.05, m, 90, 90)
        o.location = (x, y + i, base); o.scale = (w, w * .6, h)


def pedestal_degraus(m, larg=3.0, n=12, y0=0.0, z0=0.0, dy=.55, dz=.28, curva=.0, seed=0, estreita=0.0):
    rd = random.Random(seed)
    for i in range(n):
        L = larg * (1 - estreita * i / n)
        caixa((curva * sin(i * .35), y0 + dy * i, z0 + dz * i - 1.0), (L, dy * 1.5, 2.0), m, .09, (0, rad(rd.uniform(-.6, .6)), rad(rd.uniform(-.8, .8))), 4, .015, i)


def t1():
    """os últimos degraus: Arch, o lobo e Bram sobem para a luz fria do cume"""
    novo(samples=36)
    mundo('6f82cc', .75)
    camada('fundo')
    aurora_ceu(lua=(14, 157, 78, 13), seed=3)
    nv = mat('monte', 'c9d6ff', .7, .05, var='6f80c4', vesc=.05, topo='e6eeff', topo_lim=.62)
    montes(110, -12, [(-32, 70, 30), (30, 84, 34), (2, 40, 26)], nv, 1)
    montes(80, -14, [(-20, 40, 20), (22, 36, 22), (40, 52, 20)], mat('monte2', 'aebdf6', .7, .05, var='6374bc', vesc=.06, topo='dfe8ff', topo_lim=.62), 7)
    camada('meio')
    pd = mat('pedraT', '6c74ae', .72, .1, topo='eaf3ff', topo_lim=.62, var='5a6198', vesc=1.4, bump=.22)
    nevem = mat('neve', 'dfeaff', .65, .1, sss=.05, bump=.12, bescala=2.2)
    pedestal_degraus(pd, 4.4, 22, -6, 0, .60, .29, .25, 2, .42)
    def lado(q):
        def f(u, v):
            k = max(0, min(1, (v + 7) / 15))
            return 0
        def h(x, y):
            i = (y + 6) / .60; z = max(-.3, .29 * i); d = abs(x) - 1.75 * (1 - .42 * max(0, min(1, i / 22)))
            return z - .55 + min(1.5, max(-.5, d) * .95) + .35 * noise.noise(Vector((x * .5, y * .5, 5))) + (0 if y < 7 else -(y - 7) * .8)
        return h
    terreno(lado(1), -7, 7, -7, 12, nevem, 110, 130)
    g = gelo_mat('gelo', 'a4d8ff', .35)
    rd = random.Random(3)
    for i in range(18):
        q = rd.choice((-1, 1)); y = rd.uniform(-5, 6.5); x = q * rd.uniform(2.0, 4.6); tufo_gelo((x, y, .29 * (y + 6) / .6 - .2 + (abs(x) - 1.75) * .8), rd.uniform(.6, 1.9), g, 5, i, .45)
    # dois pilares partidos, com estandartes dos Vigias
    for q in (-1, 1):
        for k in range(5 - (q > 0)):
            caixa((q * 2.35, 4.6, 2.9 + .62 * k + .35), (.72, .72, .6), pd, .1, (0, 0, .12 * k), 4, .02, k + 9)
        if q < 0: caixa((q * 2.35, 4.6, 6.45), (1.0, 1.0, .25), pd, .08)
    camada('frente')
    pf = mat('pedraF', '3f4786', .75, .1, topo='a9baf4', topo_lim=.62)
    rocha((-1.45, -9.6, .25), (.55, .6, .95), pf, 3); rocha((1.5, -9.4, .3), (.55, .6, 1.1), pf, 6)
    gf = gelo_mat('gelof', '7fb4f0', .25)
    tufo_gelo((-1.12, -9.8, .25), .95, gf, 6, 4); tufo_gelo((1.15, -9.7, .2), 1.25, gf, 6, 8)
    sol((58, 0, 165), 2.6, 'cfe0ff', 8); sol((45, 10, -30), 1.1, '8ea2ff', 30)
    camera((0, -14.2, 2.3), (0, 0, 4.4), 33)
    rende('trono1', ['fundo', 'meio', 'frente'])


def trono_gelo(vazio=True):
    """cadeirão de pedra escura tomado por cristais"""
    pt = mat('pedraN', '3a3f78', .55, .25, var='2c3064', vesc=1.8, bump=.25, topo='dfeaff', topo_lim=.8)
    g = gelo_mat('gelo', '9fdcff', .4); g2 = gelo_mat('gelo2', '6fb2f5', .3)
    pd = mat('pedraT', '6c74ae', .72, .1, topo='eaf3ff', topo_lim=.62, var='5a6198', vesc=1.4, bump=.22)
    for i in range(4): caixa((0, -.35 * i + .5, .22 * (3 - i) - .4), (4.6 + .9 * i, 3.6 + .8 * i, 1.0), pd, .1, seg=4)
    with grupo((0, .6, .75)):
        caixa((0, 0, .35), (2.3, 1.7, .9), pt, .12)
        caixa((0, .78, 2.1), (2.3, .5, 4.0), pt, .16)
        caixa((0, .5, 2.3), (1.6, .2, 2.9), mat('encosto', '23264f', .4, .4), .1)
        for q in (-1, 1):
            caixa((q * 1.06, -.05, 1.15), (.42, 1.6, .8), pt, .12)
            esf((q * 1.06, -.86, 1.42), .27, pt)
            caixa((q * 1.05, .8, 4.0), (.45, .5, 1.3), pt, .12)
        rd = random.Random(6)
        for i in range(15):                                              # coroa de gelo
            u = i / 14 * 2 - 1
            cristal((u * 1.25, .85 + .1 * (i % 2), 3.7 + .5 * (1 - abs(u))), (2.9 - 1.9 * abs(u)) * rd.uniform(.75, 1.1), .19 + .1 * (1 - abs(u)), g if i % 3 else g2, (0, u * .75, rd.random()))
        for q in (-1, 1):                                                # asas de cristal dos lados
            for i in range(9):
                cristal((q * (1.2 + .12 * i), .5 - .05 * i, .1 + .32 * (i % 4)), rd.uniform(1.6, 3.4) * (1 - .06 * i), rd.uniform(.16, .28), g if i % 2 else g2, (rd.uniform(-.15, .2), q * (.25 + .13 * i), rd.random()))


def pena_presa(x, y, h, i, giro=0.0):
    """uma pena cinzenta dentro de um bloco de gelo claro"""
    pn = mat('penac', 'a4abc0', .6, .05, emis=.32, emis_cor='c4cde8'); pr = mat('penar', 'e6ebf6', .5, .1)
    with grupo((x, y, 0), (0, 0, giro)):
        with grupo((0, -.02, .20), (rad(-6), rad(-10 + 7 * (i % 4)), 0)): pena(pn, pr, 1.15 * h, .19 * h)
        vd = mat('gelovidro', 'd4f0ff', .05, .5, trans=1.0, emis=.05, emis_cor='7fc4ff')
        cristal((0, 0, 0), 1.75 * h, .40 * h, vd, (0, 0, .5), 6, .28)
        tufo_gelo((0, .1, -.05), .55 * h, gelo_mat('gelo', '9fdcff', .4), 7, i, .8, .16)


def t2():
    """o Trono visto de baixo; seis penas congeladas ao pé dele"""
    novo(samples=48)
    mundo('5d70c4', .6)
    camada('fundo')
    aurora_ceu(seed=9)
    nv = mat('monte', 'aab8f2', .7, .05, var='5e6db4', vesc=.05, topo='e6eeff', topo_lim=.62)
    montes(110, -30, [(-36, 78, 30), (36, 88, 32)], nv, 3)
    camada('meio')
    with grupo((0, 2.6, .3), (0, 0, 0), 1.85): trono_gelo()
    nevem = mat('neve', 'cfdcff', .65, .1, bump=.12, bescala=2.2)
    terreno(lambda x, y: -.28 + .22 * noise.noise(Vector((x * .6, y * .6, 1))) + .06 * abs(x) ** 1.3, -9, 9, -8, 9, nevem, 90, 90)
    camada('penas')
    for i, (x, y, h) in enumerate(((-1.95, -1.0, 1.0), (-1.18, -2.0, .98), (-.42, -2.75, .92), (.42, -2.75, .96), (1.18, -2.0, .94), (1.95, -1.0, 1.02))):
        pena_presa(x, y - .2, h, i, .3 * (i - 2.5) / 2.5)
    sol((52, 0, 150), 2.2, 'bcd0ff', 10)
    area((0, -6, 1.0), (0, 0, 2.5), 4, 260, '8fb6ff'); ponto((0, .6, 5.5), 260, '6fd8ff', .8); area((-4, -3, 6), (0, 0, 1), 2.5, 220, 'a99cff')
    camera((0, -9.4, .75), (0, 0, 3.75), 25)
    rende('trono2', ['fundo', 'meio', 'penas'])


def sombra_corpo(olhos=False):
    pt = mat('manto', '231c42', .5, .25, borda=('7a4cff', 1.5)); pc = mat('capuz', '2a2150', .45, .3, borda=('8a5cff', 1.8)); br = mat('breu', '07060f', .9, 0)
    dob = lambda a, f: 1 + .07 * f * sin(a * 9) + .03 * f * sin(a * 21 + 1)
    # sentada: saia do manto escorre do assento
    rev([(.0, 2.42), (.36, 2.36), (.62, 2.1), (.72, 1.75), (.66, 1.35), (.78, 1.05), (.98, .95)], pt, 80, dob)
    with grupo((0, -.55, 0)): rev([(.70, 1.32), (.82, 1.1), (.80, .6), (.92, .0), (1.12, -.55)], pt, 90, dob)
    for q in (-1, 1):
        tubo([(q * .55, 0, 2.05), (q * .95, -.2, 1.55), (q * 1.08, -.75, 1.42)], [.24, .22, .17], pt)
        for k in range(4): tubo([(q * 1.08 + .07 * (k - 1.5), -.82, 1.42), (q * 1.08 + .085 * (k - 1.5), -1.05, 1.40), (q * 1.08 + .09 * (k - 1.5), -1.13, 1.22)], [.05, .042, .012], br)
    rev([(.2, 2.5), (.55, 2.38), (.86, 2.1), (.95, 1.9)], pc, 80, lambda a, f: 1 + .09 * f * f * sin(a * 11), grosso=.04)
    with grupo((0, -.12, 2.85)):
        esf((0, .06, 0), .60, pc, (1, 1, 1.06)); esf((0, -.17, -.02), .50, br, (1, .9, 1.02))
        tubo([(.50 * cos(a), -.42 + .10 * cos(2 * a), -.0 + .55 * sin(a)) for a in [tau * i / 24 for i in range(24)]], .062, pc, ciclo=True)
        tubo([(0, .2, .52), (0, .5, .62), (0, .8, .42)], [.3, .16, .02], pc)


def asa(q=1):
    """asa de penas compridas, ombro na origem, aberta para +x*q"""
    pn = mat('penaS', '241c48', .45, .3, borda=('7a4cff', 1.6)); os_ = mat('osso', '30265e', .45, .3, borda=('8a5cff', 1.6))
    tubo([(0, 0, 0), (q * .9, .05, .75), (q * 1.9, .0, .95), (q * 2.7, -.05, .55)], [.2, .19, .15, .07], os_)
    n = 9
    for i in range(n):
        f = i / (n - 1)
        a = rad(-88 + 92 * f)                                            # de pendurada a quase na horizontal
        o = Vector((q * (.35 + 2.3 * f), .03 * i, .42 + .5 * sin(f * pi) + .05))
        L = 1.75 + 1.05 * sin(f * pi * .75)
        d = Vector((q * cos(a), 0, sin(a)))
        for (fr, lar, pro) in ((1.0, .23, 0), (.52, .2, -.12)):
            pena_asa(o, d, lar, L * fr, pn, pro)


def t3():
    """a Sombra no trono: corpo, asas (camadas separadas para abrir) e olhos em código"""
    novo(samples=44)
    mundo('48569c', .5)
    camada('fundo')
    aurora_ceu(seed=5)
    with grupo((0, 2.2, -1.0), (0, 0, 0), 1.15): trono_gelo()
    nevem = mat('neve', 'b9c8f8', .65, .1, bump=.12, bescala=2.2)
    terreno(lambda x, y: -1.3 + .2 * noise.noise(Vector((x * .6, y * .6, 1))) + .05 * abs(x) ** 1.3, -9, 9, -8, 9, nevem, 60, 60)
    camada('corpo')
    with grupo((0, 1.15, .1), (0, 0, 0), 1.05): sombra_corpo()
    camada('asa')
    with grupo((.45, 1.75, 2.35), (0, 0, 0), 1.0): asa(1)
    sol((50, 0, 155), 2.0, 'a9c0ff', 10)
    area((-3.5, -4, 5), (0, 1, 2), 3, 200, '8a7cff'); ponto((0, 2.4, 6.4), 320, '7fdcff', .8); area((0, -6, -.5), (0, 1, 2), 3, 110, '7fa8ff')
    camera((0, -8.4, 1.75), (0, 1, 2.95), 32)
    rende('trono3', ['fundo'])
    if RAP: return
    s = bpy.context.scene
    rende('trono3', ['corpo'])
    # a asa sai do quadro: câmera mais larga
    s.render.resolution_x = 1728; s.render.resolution_y = 1728
    rende('trono3', ['asa'], so=True)


for c in CENA or ['1', '2', '3']:
    {'1': t1, '2': t2, '3': t3}[c]()
