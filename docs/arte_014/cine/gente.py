"""Bonecos das cinemáticas. Frente = -y (quem olha para o fundo da cena está de costas: gire 180)."""
from lib import *

def _paleta():
    P = {}
    P['verde'] = mat('verde', '1f8a4a', .38, .35)
    P['verde2'] = mat('verde2', '2ba357', .38, .35)
    P['lima'] = mat('lima', '7ab93a', .42)
    P['marrom'] = mat('marrom', '6b4026', .45)
    P['couro'] = mat('couro', '8a5230', .45)
    P['ouro'] = mat('ouro', 'f0b429', .3, .5, metal=.2)
    P['pele'] = mat('pele', 'f0b98a', .45, .2, sss=.15)
    P['pele2'] = mat('pele2', 'c98a5e', .45, .2, sss=.15)
    P['cabelo'] = mat('cabelo', '4a2c1c', .4)
    P['verm'] = mat('verm', 'd6322e', .4)
    P['branco'] = mat('branco', 'f3efe6', .5)
    P['cinza'] = mat('cinza', '7e8088', .42)
    P['cinza2'] = mat('cinza2', '9a9ca4', .42)
    P['cinzae'] = mat('cinzae', '50525c', .45)
    P['preto'] = mat('preto', '15131c', .4)
    P['blush'] = mat('blush', 'ee8c72', .6, 0)
    return P


def capa(m, r0, r1, z0, z1, abre=1.9, dobras=7, fundo=.05, joga=0.0, barra=None, seed=0.0, chao=False):
    """capa pelas costas (+y); joga = quanto a barra voa para trás/lado"""
    n = 22
    pf = []
    for i in range(n + 1):
        f = i / n
        r = r0 + (r1 - r0) * (f ** .8)
        if chao and f > .82:
            r += (f - .82) * .55
        pf.append((r, z0 + (z1 - z0) * (f if not chao else min(1, f / .86))))
    def md(a, f):
        return 1 + fundo * f * sin(a * dobras + seed) + .02 * f * sin(a * dobras * 2.3 + 1.7 * seed)
    o = rev(pf, m, 90, md, pi / 2 - abre, pi / 2 + abre, grosso=.022)
    if joga:
        for v in o.data.vertices:
            f = (z0 - v.co.z) / max(.01, z0 - z1)
            v.co.x += joga * f * f * .8
            v.co.y += abs(joga) * f * f * .35
    if barra:
        pts = [(r1 * md(a, 1) * cos(a), r1 * md(a, 1) * sin(a), z1) for a in [pi / 2 - abre + 2 * abre * i / 80 for i in range(81)]]
        if joga: pts = [(p[0] + joga * .8, p[1] + abs(joga) * .35, p[2]) for p in pts]
        tubo(pts, .016, barra, res=2)
    return o


def aljava(P, incl=.45, x=.10):
    with grupo((x, .27, .82), (rad(-6), incl, 0)):
        rev([(0, -.30), (.085, -.29), (.095, -.2), (.09, .0), (.1, .16), (.085, .17), (.0, .16)], P['couro'], 32)
        rev([(.098, -.16), (.102, -.12), (.098, -.08)], P['branco'], 32)
        rev([(.1, .1), (.112, .13), (.1, .165)], P['marrom'], 32)
        for i, (a, b) in enumerate([(-.035, .0), (.03, .02), (.0, -.035), (.045, -.03)]):
            tubo([(a, b, .1), (a * 1.3, b, .27)], .011, P['couro'], suave=False)
            for k in range(3):
                esf((a * 1.3 + .02 * cos(k * 2.1 + i), b + .02 * sin(k * 2.1 + i), .29), .03, P['verm'], (.45, .8, 1.7))


def arco(P, m=None, h=.72):
    """arco em pé, corda em +y"""
    m = m or P['marrom']
    tubo([(0, .13, -h), (0, .02, -h * .72), (0, -.07, -h * .3), (0, -.02, 0), (0, -.07, h * .3), (0, .02, h * .72), (0, .13, h)], [.018, .028, .036, .032, .036, .028, .018], m, 14)
    for z in (-h * .3, h * .3, -h * .7, h * .7):
        esf((0, -.07 if abs(z) < h * .5 else .015, z), .04, P['ouro'], (1, 1, .5))
    tubo([(0, .13, -h), (0, .13, h)], .006, P['branco'], suave=False)


def perna(P, x, passo, alt=.42, bota='marrom', calca='marrom'):
    """passo = -1..1 (pé atrás..à frente, frente = -y)"""
    y = -.16 * passo
    z = .05 + max(0, -passo) * .07
    tubo([(x, 0, alt), (x, y * .35, alt * .55), (x, y, z + .10)], [.085, .078, .075], P[calca])
    esf((x, y - .035, z), .1, P[bota], (.85, 1.35, .72))
    rev([(.09, -.03), (.1, 0), (.09, .03)], P['couro'], 24, loc=(x, y, z + .13))


def arch(passo=0.0, joga=.12, pose='anda', bow='mao', cabeca=0.0, vira=0.0, desperto=False):
    P = _paleta()
    joelho = pose == 'joelho'
    dz = -.27 if joelho else 0
    if not joelho:
        perna(P, -.1, passo); perna(P, .1, -passo)
    else:
        for x in (-.12, .12):
            esf((x, -.02, .12), .13, P['marrom'], (.9, 1.6, .85))
            esf((x, .30, .07), .1, P['marrom'], (.8, 1.2, .8))       # sola da bota atrás
    with grupo((0, 0, dz + .015 * abs(passo)), (rad(10) if joelho else 0, 0, 0)):
        rev([(.0, .36), (.24, .37), (.27, .42), (.22, .62), (.2, .78), (.17, .92), (.09, .98), (0, .98)], P['lima'], 48, lambda a, f: 1 + (.05 * sin(a * 8) if f < .3 else 0))
        rev([(.23, .595), (.245, .63), (.23, .665)], P['marrom'], 48)
        # braços
        s = 1 if not joelho else 0
        tubo([(-.19, 0, .88), (-.31, -.03 + .08 * passo, .72), (-.3, -.10 + .14 * passo, .56)], [.075, .07, .062], P['lima'])
        esf((-.3, -.12 + .15 * passo, .5), .065, P['pele'])
        if joelho:
            tubo([(.19, 0, .88), (.29, -.16, .74), (.16, -.36, .62)], [.075, .07, .06], P['lima']); esf((.13, -.41, .6), .065, P['pele'])
        else:
            tubo([(.19, 0, .88), (.32, -.05 - .06 * passo, .74), (.36, -.13 - .1 * passo, .6)], [.075, .07, .062], P['lima'])
            esf((.37, -.15 - .1 * passo, .55), .065, P['pele'])
        if bow == 'mao' and not joelho:
            with grupo((.39, -.16 - .1 * passo, .55), (rad(12), rad(-10), 0)): arco(P)
        if bow == 'costas' or joelho:
            with grupo((-.02, .33, .75), (rad(-5), rad(-38), 0)): arco(P, h=.62)
        capa(P['verde'], .19, .36, .93, .20 if not joelho else .30, 1.75, 7, .06, joga, P['verde2'], chao=joelho)
        rev([(.1, .99), (.2, .95), (.29, .87), (.33, .80), (.325, .785)], P['verde2'], 72, lambda a, f: 1 + .05 * f * f * sin(a * 11), grosso=.02)
        aljava(P)
        # cabeça e capuz com a ponta caída e o guizo
        with grupo((0, -.01, 1.0), (rad(16) if joelho else rad(cabeca), 0, vira)):
            esf((0, -.05, .25), .27, P['pele'], (1, .95, .95))
            for i in range(7):
                a = -1.2 + 2.4 * i / 6
                esf((.2 * sin(a), -.05 - .2 * cos(a), .40), .09, P['cabelo'], (1, 1, .8))
            for q in (-1, 1): esf((.09 * q, -.305, .26), .035, P['preto'], (.8, .5, 1.2))
            esf((0, .02, .27), .325, P['verde2'], (1, .98, 1))
            tubo([(.29 * cos(a), -.17, .27 + .30 * sin(a)) for a in [tau * i / 20 for i in range(20)]], .035, P['verde2'], ciclo=True)
            tubo([(0, .16, .47), (.05, .33, .50), (.14, .43, .36), (.17, .44, .20)], [.17, .115, .07, .035], P['verde2'])
            esf((.175, .44, .155), .045, P['ouro'])


def bram(passo=0.0, joga=.15, vira=0.0):
    P = _paleta()
    with grupo(esc=1.16):
        perna(P, -.11, passo, bota='cinzae', calca='cinzae'); perna(P, .11, -passo, bota='cinzae', calca='cinzae')
        rev([(.0, .32), (.25, .33), (.27, .4), (.23, .62), (.24, .8), (.2, .95), (.09, 1.02), (0, 1.02)], P['cinzae'], 48)
        tubo([(-.21, 0, .9), (-.33, -.03 + .08 * passo, .74), (-.33, -.10 + .12 * passo, .58)], [.085, .078, .066], P['cinza'])
        esf((-.33, -.12 + .12 * passo, .52), .068, P['pele2'])
        tubo([(.21, 0, .9), (.34, -.05, .74), (.36, -.12, .6)], [.085, .078, .066], P['cinza']); esf((.37, -.14, .55), .068, P['pele2'])
        with grupo((.4, -.15, .56), (rad(10), rad(-8), 0)): arco(P, h=.78)
        capa(P['cinza'], .22, .42, .97, .13, 1.85, 8, .06, joga, P['cinza2'])
        rev([(.1, 1.03), (.22, 1.0), (.31, .92), (.36, .83), (.355, .815)], P['cinza2'], 72, lambda a, f: 1 + .06 * f * f * sin(a * 13), grosso=.02)
        aljava(P, -.4, -.1)
        with grupo((0, -.01, 1.02), (0, 0, vira)):
            esf((0, -.05, .25), .26, P['pele2'])
            esf((0, .02, .27), .325, P['cinza2'], (1, 1, 1))
            tubo([(.29 * cos(a), -.17, .27 + .30 * sin(a)) for a in [tau * i / 20 for i in range(20)]], .035, P['cinza2'], ciclo=True)
            esf((0, .2, .1), .2, P['cinza2'], (1.2, .8, .8))


def _pelo(z0=.22, z1=.52):
    """pelo azul-claro que clareia embaixo (altura contada no próprio objeto)"""
    m = mat('pelo%.2f%.2f' % (z0, z1), '7f97bd', .5, .12)
    if m.get('ok'): return m
    m['ok'] = 1
    nt = m.node_tree; N, L = nt.nodes, nt.links
    tc = N.new('ShaderNodeTexCoord'); s = N.new('ShaderNodeSeparateXYZ'); no = N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = 5
    ad = N.new('ShaderNodeMath'); ad.operation = 'MULTIPLY_ADD'; ad.inputs[1].default_value = .22
    r = N.new('ShaderNodeValToRGB')
    L.new(tc.outputs['Object'], s.inputs[0]); L.new(tc.outputs['Object'], no.inputs['Vector']); L.new(no.outputs[0], ad.inputs[0]); L.new(s.outputs[2], ad.inputs[2]); L.new(ad.outputs[0], r.inputs[0])
    mr = N.new('ShaderNodeMapRange'); L.new(ad.outputs[0], mr.inputs[0]); mr.inputs[1].default_value = z0 + .11; mr.inputs[2].default_value = z1 + .4
    L.new(mr.outputs[0], r.inputs[0])
    e = r.color_ramp.elements
    e[0].position = .0; e[0].color = (*lin('eef4fb'), 1); e[1].position = .4; e[1].color = (*lin('8aa2c8'), 1)
    q = e.new(1.0); q.color = (*lin('6c84b0'), 1)
    L.new(r.outputs[0], _bsdf_(m).inputs['Base Color'])
    return m


def _bsdf_(m): return m.node_tree.nodes['Principled BSDF']


def lobo(passo=0.0, pose='anda', rabo=0.0, cabeca=0.0, lenco=True):
    """lobinho (frente = -y); pose anda, senta ou deita"""
    m = _pelo(*{'anda': (.2, .48), 'senta': (.12, .4), 'deita': (.02, .2)}[pose]); P = _paleta()
    mc = _pelo(-.18, .02)
    rosa = mat('rosa', 'e8a9a4', .6)
    B = []
    if pose == 'anda':
        B += [(0, .28, .52, .2), (0, .08, .53, .19), (0, -.14, .55, .21), (0, -.26, .64, .16)]
        for x, y, s in ((-.1, -.2, 1), (.1, -.2, -1), (-.11, .32, -1), (.11, .32, 1)):
            dy = -.12 * passo * s; dz = max(0, passo * s) * .05
            B += [(x, y, .38, .11), (x, y + dy * .5, .24 + dz, .075), (x, y + dy, .12 + dz, .07), (x, y + dy - .03, .05 + dz, .075)]
        cab, rb = (0, -.40, .84), [(0, .44, .58), (.02 + .05 * rabo, .62, .60), (.05 + .14 * rabo, .78, .72), (.08 + .2 * rabo, .86, .88)]
    elif pose == 'senta':
        B += [(0, .16, .2, .25), (0, .06, .38, .2), (0, -.05, .55, .18), (-.16, .1, .12, .13), (.16, .1, .12, .13), (-.09, -.16, .3, .08), (.09, -.16, .3, .08), (-.09, -.18, .14, .07), (.09, -.18, .14, .07), (-.09, -.21, .05, .08), (.09, -.21, .05, .08)]
        cab, rb = (0, -.13, .82), [(0, .34, .1), (.18, .46, .08), (.36 + .05 * rabo, .4, .1), (.46 + .06 * rabo, .26, .16)]
    else:  # deita, focinho no chão
        B += [(0, .3, .19, .24), (0, .05, .2, .22), (0, -.2, .2, .19), (-.2, .3, .1, .13), (.2, .3, .1, .13), (-.13, -.4, .07, .08), (.13, -.4, .07, .08), (-.13, -.55, .06, .07), (.13, -.55, .06, .07)]
        cab, rb = (0, -.42, .26), [(0, .5, .14), (.16, .62, .08), (.36, .6, .07), (.52, .5, .08)]
    meta(B, m, .035)
    tubo(rb, [.07, .1, .095, .025], m)
    with grupo(cab, (rad(cabeca), 0, 0)):
        meta([(0, .02, .02, .24), (0, -.17, -.05, .12), (0, -.27, -.07, .085), (-.15, .0, -.06, .1), (.15, .0, -.06, .1)], mc, .03)
        esf((0, -.40, -.05), .035, P['preto'])
        for q in (-1, 1):
            with grupo((.13 * q, .04, .17), (rad(-8), rad(16) * q, 0)):
                rev([(.095, 0), (.08, .1), (.045, .22), (.012, .3), (0, .305)], mc, 24, lambda a, f: 1 - .35 * abs(sin(a)))
                esf((0, -.03, .1), .05, rosa, (1, .5, 1.7))
            if pose == 'deita':
                tubo([(.075 * q, -.225, .04), (.105 * q, -.215, .02), (.14 * q, -.19, .035)], .009, P['preto'])
            else:
                esf((.1 * q, -.2, .05), .04, P['preto'], (.8, .5, 1.1))
        esf((0, .06, .24), .06, mc, (1, 1.2, .8))
    if lenco:
        x, y, z = cab
        with grupo((0, y + .14, z - .2), (rad(-35 if pose != 'deita' else -60), 0, 0)):
            rev([(.175, -.05), (.215, 0), (.18, .05)], P['verm'], 40, lambda a, f: 1 + .02 * sin(a * 9))


def rosto_dorme(P, pele, sobr, r=.27, boca=True):
    """rosto sereno de olhos fechados, virado para -y, centro na origem"""
    for q in (-1, 1):
        tubo([(q * .055, -r * .985, .005), (q * .1, -r * .965, -.018), (q * .15, -r * .885, .008)], [.006, .010, .006], P['preto'])
        esf((q * .16, -r * .80, -.075), .05, P['blush'], (1, .35, .7), (0, 0, q * .6))
        tubo([(q * .05, -r * .95, .085), (q * .1, -r * .92, .1), (q * .155, -r * .83, .08)], [.012, .017, .010], sobr)
    esf((0, -r * 1.02, -.04), .034, pele)
    if boca:
        tubo([(-.04, -r * .97, -.105), (0, -r * .985, -.117), (.04, -r * .97, -.105)], [.004, .007, .004], P['verm'])
