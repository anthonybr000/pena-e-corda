from cenas import *
import trono_pecas as T
CENA = [a for a in sys.argv[1:] if a in ('1', '2', '3')]


def cume(m):
    terreno(lambda x, y: -.12 + .20 * noise.noise(Vector((x * .45, y * .45, 4))) + .05 * noise.noise(Vector((x * 1.7, y * 1.7, 9))) - (max(0, y - 9) ** 1.6) * .25, -14, 14, -9, 16, m, 150, 120)


def sombra_pe():
    """a Sombra de pé, cabeça baixa, asas caídas"""
    pt = mat('manto', '231c42', .5, .25, borda=('7a4cff', 1.4)); pc = mat('capuz', '2a2150', .45, .3, borda=('8a5cff', 1.6)); br = mat('breu', '07060f', .9, 0)
    rev([(.0, 2.42), (.36, 2.36), (.58, 2.05), (.60, 1.6), (.66, 1.1), (.86, .5), (1.12, .05), (1.2, .0)], pt, 100, lambda a, f: 1 + .08 * f * sin(a * 9) + .03 * f * sin(a * 21 + 1))
    for q in (-1, 1): tubo([(q * .5, 0, 2.1), (q * .72, -.12, 1.5), (q * .62, -.34, 1.02)], [.2, .19, .15], pt)
    rev([(.2, 2.5), (.55, 2.38), (.80, 2.08), (.88, 1.86)], pc, 80, lambda a, f: 1 + .09 * f * f * sin(a * 11), grosso=.04)
    with grupo((0, -.10, 2.80), (rad(10), 0, 0)):
        esf((0, .06, 0), .58, pc, (1, 1, 1.06)); esf((0, -.17, -.02), .48, br, (1, .9, 1.02))
        tubo([(.48 * cos(a), -.40 + .10 * cos(2 * a), .53 * sin(a)) for a in [tau * i / 24 for i in range(24)]], .06, pc, ciclo=True)
        tubo([(0, .2, .5), (0, .5, .6), (0, .8, .4)], [.3, .16, .02], pc)
    pn = mat('penaS', '241c48', .45, .3, borda=('7a4cff', 1.5))
    for q in (-1, 1):
        tubo([(q * .3, .25, 2.2), (q * .85, .35, 2.55), (q * 1.35, .3, 2.2)], [.2, .19, .12], pn)
        for i in range(8):
            f = i / 7; a = rad(-98 + 40 * f); L = 1.5 + .7 * f
            o = Vector((q * (.45 + .95 * f), .3 + .03 * i, 2.35 - .15 * f)); d = Vector((q * cos(a), 0, sin(a)))
            pena_asa(o, d, .2, L, pn)


def f1():
    novo(samples=36)
    mundo('5a68b0', .7)
    camada('fundo')
    T.aurora_ceu(seed=5)
    nv = mat('monte', 'bac6f6', .7, .05, var='6a78bc', vesc=.05, topo='ffffff', topo_lim=.62)
    T.montes(110, -14, [(-34, 74, 30), (30, 80, 32), (4, 36, 26)], nv, 5)
    cume(mat('neve', 'cfdcff', .65, .1, bump=.12, bescala=2.2))
    with grupo((0, 7.5, -.3), (0, 0, 0), .85): T.trono_gelo()
    g = gelo_mat('gelo', '9fdcff', .3)
    for i, (x, y, s) in enumerate(((-3.4, 3, 1.5), (3.5, 3.4, 1.8), (-3.0, -.6, .8), (3.0, -.9, .9), (-4.2, 6, 2.2), (4.4, 6.2, 2.4))): tufo_gelo((x, y, -.2), s, g, 6, i)
    camada('corpo')
    with grupo((0, .6, 0), (0, 0, 0), 1.12): sombra_pe()
    sol((52, 0, 160), 2.4, 'ccd9ff', 10); area((0, -5, 3), (0, 0, 1.5), 3, 170, '94a8ff')
    camera((0, -9.2, 2.1), (0, 0, 2.55), 33)
    rende('fim1', ['fundo', 'corpo'])


def amanhecer(sol_z, brilho=1.0):
    ceu = grad('ceu', [(0, 'ffe2a6'), (.10, 'ffc490'), (.24, 'f79aa0'), (.46, 'a98ccc'), (.75, '6a7fcf'), (1, '4a62b8')], 2, -14, 150)
    malha([(-160, 160, -90), (160, 160, -90), (160, 160, 190), (-160, 160, 190)], [(0, 1, 2, 3)], ceu, False)


def f2():
    """o menino, o lobo e o tio que dorme"""
    novo(samples=46)
    mundo('a59cd0', .7)
    P = _p()
    camada('fundo')
    amanhecer(0)
    nv = mat('monte', 'd8d2f2', .7, .05, var='8d86c4', vesc=.05, topo='ffffff', topo_lim=.62)
    T.montes(120, -26, [(-36, 62, 34), (33, 70, 34), (-6, 34, 30), (14, 40, 24)], nv, 2)
    esf((-9, 150, 13), 6.0, ilum('solzinho', 'fff6d0', 1.7))
    nevem = mat('neve', 'eef0ff', .65, .1, bump=.12, bescala=2.2)
    cume(nevem)
    pd = mat('pedraT', '7c80b4', .72, .1, topo='f6f8ff', topo_lim=.62, var='686ca2', vesc=1.4, bump=.22)
    for k in range(4): caixa((2.75, 4.2, .3 + .62 * k), (.8, .8, .62), pd, .1, (0, 0, .13 * k), 4, .02, k)
    caixa((1.7, 3.2, .15), (.75, 1.5, .7), pd, .1, (0, rad(8), .5), 4, .02, 9)
    g = gelo_mat('gelo', 'c4eaff', .22)
    for i, (x, y, s) in enumerate(((-3.0, 3.6, 1.3), (-2.4, 4.8, .9), (3.5, 3.0, 1.1), (-3.6, 1.0, .7))): tufo_gelo((x, y, -.15), s, g, 6, i)
    # Bram: deitado de costas, cabeça para a esquerda, a capa por cima como um cobertor
    capa_ = mat('cinzaB', '868996', .55, .15, var='9a9daa', vesc=2.5)
    with grupo((-.18, .62, .05), (0, 0, rad(5)), 1.12):
        rocha((-.98, .0, .04), (.42, .36, .16), nevem, 5, .1, 2)                    # travesseiro de neve
        with grupo((-.95, -.02, .34), (rad(-62), rad(-70), rad(22))):
            esf((0, 0, 0), .26, P['pele2'], (1, .97, 1)); rosto_dorme(P, P['pele2'], P['cabelo'], .26)
            esf((0, .05, .03), .275, P['cabelo'], (1.03, .97, 1.02))
            for i in range(6): esf((-.17 + .068 * i, -.16 - .03 * sin(i * 1.4), .19), .075, P['cabelo'], (1, .8, .9), (0, .3 * (i - 2.5) / 2.5, 0))
        rev([(.13, 0), (.24, .05), (.30, .13), (.27, .2)], P['cinza2'], 48, lambda a, f: 1 + .06 * sin(a * 11) * f, loc=(-.74, 0, .22), rot=(0, rad(80), 0), grosso=.03)
        n = 60
        for q, y in ((-1, -.13), (1, .15)):                                          # botas
            esf((1.62, y, .16), .12, P['cinzae'], (.8, .85, 1.45), (0, rad(12), 0)); esf((1.52, y, .12), .11, P['cinzae'])
        for q, x, y in ((-1, -.12, -.10), (1, -.02, .06)):                            # mãos juntas sobre o peito
            tubo([(-.52, q * .34, .30), (-.28, q * .36, .42), (x, y, .47)], [.10, .085, .07], P['cinza']); esf((x + .06, y, .485), .068, P['pele2'], (1.3, .9, .8))
        def cob(u, v):
            x = -.55 + 2.0 * u
            meia = .50 - .10 * u + .035 * sin(u * 19)
            y = (v * 2 - 1) * (meia + .12)
            corpo = .38 - .16 * u + .03 * sin(u * 5)
            k = max(0, 1 - (abs(v * 2 - 1)) ** 2.6)
            dobra = .012 * sin(v * 17 + u * 5) + .010 * sin(u * 23 + v * 6)
            return (x, y, .02 + corpo * k ** .62 + dobra * (.35 + k))
        vs = [cob(i / n, j / n) for i in range(n + 1) for j in range(n + 1)]
        malha(vs, [(i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j) for i in range(n) for j in range(n)], capa_).modifiers.new('s', 'SOLIDIFY').thickness = .035
        # a pena cinzenta sobre a capa, com brilho de sol
        pn = mat('penac', 'e9ecf6', .5, .1, emis=.10, emis_cor='ffd9a0'); pr = mat('penar', 'b98a4a', .4, .3)
        with grupo((-.42, .02, .56), (rad(-78), rad(0), rad(-92))): pena(pn, pr, 1.15, .17, .06)
    camada('meio')
    with grupo((.40, -.70, .0), (0, 0, rad(180 + 18)), 1.0): arch(pose='joelho', joga=.03)
    with grupo((1.30, -.5, .0), (0, 0, rad(180 + 30)), .92): lobo(pose='deita', cabeca=4)
    sol((80, 0, 176), 3.4, 'ffcf96', 5); sol((40, -10, 30), 1.5, 'b6b4ff', 40)
    area((-2, 4, 2.4), (0, 0, .3), 2, 90, 'ffd6a0')
    camera((0, -6.6, 3.5), (0, .6, 1.20), 31)
    rende('fim2', ['fundo', 'meio'])


def f3():
    """o sol nasce sobre a Serra Branca"""
    novo(samples=36)
    mundo('b8a4d4', .75)
    camada('fundo')
    amanhecer(0)
    camada('montes')
    nv = mat('monte', 'f3e6f2', .7, .05, var='9a8cc8', vesc=.05, topo='fff6ee', topo_lim=.62)
    T.montes(118, -30, [(-34, 78, 32), (32, 88, 34), (-58, 60, 30), (56, 60, 30)], nv, 4)
    nv2 = mat('monte2', 'e4d8f0', .7, .05, var='8478ba', vesc=.05, topo='ffffff', topo_lim=.62)
    T.montes(84, -34, [(-22, 46, 20), (20, 50, 20), (40, 60, 22), (-42, 56, 22)], nv2, 8)
    nu = mat('mnuv', 'fbdccb', .9, 0, emis=.30, emis_cor='ff9f86')
    rd = random.Random(4)
    for i in range(20): nuvem((rd.uniform(-34, 34), 62 + rd.uniform(-10, 30), -20 + rd.uniform(-5, 4)), rd.uniform(16, 30), nu, i, .26)
    camada('meio')
    pd = mat('pedraT', '7a74a4', .75, .1, topo='fff4f2', topo_lim=.70, var='645e90', vesc=1.0, bump=.3)
    rocha((0, 1.4, -2.9), (3.1, 2.6, 2.85), pd, 12, .13, 5, freq=1.6)
    rocha((-3.2, 2.2, -4.0), (2.2, 2.0, 2.4), pd, 15, .2, 4); rocha((3.2, 2.6, -4.2), (2.1, 2.0, 2.6), pd, 17, .2, 4)
    camada('gente')
    with grupo((-.42, .9, .03), (0, 0, rad(180 - 8)), 1.05): arch(0, .22, cabeca=-6, bow='mao')
    with grupo((.62, .75, .02), (0, 0, rad(180 + 14)), 1.05): lobo(pose='senta', cabeca=-6)
    camada('frente')
    g = mat('pingente', 'dff2ff', .08, .6, emis=.16, emis_cor='ffd0a8', trans=.55)
    t_ = mat('teto', '8e86b8', .6, .1, topo='ffffff', topo_lim=.2)
    rd = random.Random(8)
    for i in range(9): rocha((-2.0 + .5 * i, -4.0, 5.62 + .12 * sin(i * 2)), (.42, .4, .26), t_, i, .12, 2)
    for i in range(17):
        x = -1.75 + 3.5 * i / 16 + rd.uniform(-.06, .06); L = rd.uniform(.25, .95) * (1 - .45 * math.exp(-(x / .8) ** 2))
        tubo([(x, -4.0, 5.45), (x + .01, -4.0, 5.45 - L * .55), (x, -4.0, 5.42 - L)], [.085, .05, .006], g)
    sol((80, 0, 180), 4.2, 'ffcf96', 4); sol((40, -14, 25), 1.2, 'a8a4f4', 40)
    area((0, 14, 4), (0, 0, .6), 5, 1100, 'ffc890')
    camera((0, -9.4, 2.5), (0, 0, 2.45), 33)
    rende('fim3', ['fundo', 'montes', 'meio', 'gente', 'frente'])


from gente import _paleta as _p
for c in CENA or ['1', '2', '3']:
    {'1': f1, '2': f2, '3': f3}[c]()
