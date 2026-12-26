"""peças de cenário usadas em várias cenas"""
from gente import *

PEDRA = dict(var='6d6a78', vesc=1.3, bump=.35, bescala=5)


def nuvem(loc, larg, m, seed=0, alt=.35):
    rd = random.Random(seed)
    B = []
    n = 9
    for i in range(n):
        f = i / (n - 1) * 2 - 1
        r = (.16 + .14 * rd.random()) * (1 - .55 * f * f)
        B.append((f * .5, rd.uniform(-.05, .05), r * .55, r))
        if rd.random() < .7: B.append((f * .45 + rd.uniform(-.05, .05), 0, r * 1.3, r * .7))
    with grupo(loc, (0, 0, 0), (larg, larg * .5, larg * alt * 2)):
        meta(B, m, .05)


def capim(loc, m, n=9, h=.5, seed=0, abre=.5):
    rd = random.Random(seed)
    for i in range(n):
        a = rd.uniform(0, tau); q = rd.uniform(.2, 1) * abre; hh = h * rd.uniform(.6, 1.15)
        x, y, z = loc
        p = [(x + .04 * cos(a), y + .04 * sin(a), z - .05), (x + q * .35 * hh * cos(a), y + q * .35 * hh * sin(a), z + hh * .6), (x + q * hh * cos(a), y + q * hh * sin(a), z + hh * (1 - .3 * q))]
        tubo(p, [.028 * h * 2, .024 * h * 2, .002], m, 6)


def tufo_gelo(loc, h, m, n=6, seed=0, abre=.45, r=.13):
    rd = random.Random(seed)
    for i in range(n):
        a = tau * i / n + rd.uniform(-.4, .4)
        k = rd.uniform(.35, 1) if i else 1.1
        d = rd.uniform(.12, .32) * h if i else 0
        inc = abre * rd.uniform(.4, 1) if i else .05
        cristal((loc[0] + d * cos(a), loc[1] + d * sin(a), loc[2]), h * k, h * r * rd.uniform(.8, 1.2), m, (-inc * sin(a), inc * cos(a), rd.random()))


def gelo_mat(nome='gelo', cor='a8e0ff', e=.35, trans=0.0):
    return mat(nome, cor, .16, .6, emis=e, emis_cor='4fa8f0', trans=trans, borda=None)


def lamparina(P, acesa=False):
    met = mat('metal', '5a4a3c', .35, .3, metal=.5)
    rev([(0, 0), (.13, 0), (.14, .03), (.11, .06), (.0, .06)], met, 32)
    rev([(.0, .33), (.12, .33), (.13, .35), (.05, .43), (0, .43)], met, 32)
    vd = ilum('fogo', 'ffb44a', 9) if acesa else mat('vidro', '8fb0c4', .1, .6)
    rev([(.0, .06), (.085, .07), (.1, .19), (.08, .32), (0, .33)], vd, 32)
    for k in range(4):
        a = k * pi / 2 + .4
        tubo([(.115 * cos(a), .115 * sin(a), .05), (.125 * cos(a), .125 * sin(a), .19), (.115 * cos(a), .115 * sin(a), .34)], .011, met)
    tubo([(-.09, 0, .4), (-.09, 0, .5), (0, 0, .57), (.09, 0, .5), (.09, 0, .4)], .011, met)


def pena_asa(o, d, lar, L, m, frente=0.0, esp=.07):
    """pena de vinil de face para a câmera (-y), saindo de o na direção d"""
    z = Vector(d).normalized(); y = Vector((0, 1, 0)); x = y.cross(z).normalized(); y = z.cross(x)
    e = esf((0, 0, 0), 1, m)
    e.scale = (1, 1, 1)
    c = Vector(o) + z * L * .5 + Vector((0, frente, 0))
    e.matrix_basis = Matrix.Translation(c) @ Matrix((x, y, z)).transposed().to_4x4() @ Matrix.Diagonal((lar, esp, L * .54, 1))
    q = tubo([Vector(o) + Vector((0, frente - esp - .005, 0)), c + Vector((0, -esp - .012, 0)), Vector(o) + z * L * .95 + Vector((0, frente - .01, 0))], [.022, .018, .006], m)
