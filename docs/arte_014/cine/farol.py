from cenas import *
CENA = [a for a in sys.argv[1:] if a.isdigit()]


def f1():
    novo(samples=40)
    mundo('6a62a8', .75)
    sol((74, 0, 152), 5.0, 'ff9a55', 6)        # sol baixo atrás, à esquerda
    sol((40, 14, -30), 1.3, 'a9b8ff', 30)
    # céu e mar
    camada('fundo')
    ceu = grad('ceu', [(0, 'ffd28a'), (.10, 'ffab6b'), (.24, 'f07a78'), (.45, '9a5fa8'), (.72, '4a4a96'), (1, '252a66')], 2, 0, 150)
    malha([(-150, 160, -40), (150, 160, -40), (150, 160, 170), (-150, 160, 170)], [(0, 1, 2, 3)], ceu, False)
    esf((-26, 156, 9.5), 7.5, ilum('sol', 'fff0b8', 1.6))
    nv = mat('nuvem', 'f2b0a4', .9, 0, emis=.28, emis_cor='c0608c')
    for x, z, l, s in ((-34, 34, 34, 1), (22, 52, 42, 2), (-14, 74, 30, 3), (36, 88, 38, 5), (-40, 100, 36, 8), (30, 20, 24, 6), (-4, 14, 20, 9)):
        nuvem((x, 140 - s, z), l, nv, s, .2)
    mar = mat('mar', '3d5f9c', .12, .0, bump=.55, bescala=1.1, emis=.1, emis_cor='6a4a9c')
    malha([(-150, 0, -.4), (150, 0, -.4), (150, 160, -.4), (-150, 160, -.4)], [(0, 1, 2, 3)], mar, False)
    il = mat('ilha', '6a5688', .9, 0, emis=.12, emis_cor='8a5a90')
    for x, y, a, b in ((-24, 120, 14, 4), (30, 130, 18, 6), (44, 120, 10, 9)):
        rocha((x, y, -.8), (a, 5, b), il, int(a), .2)
    # ponta de pedra com a trilha
    camada('meio')
    PX, PY, PZ = 1.0, 9.0, 3.3
    def tril(y):
        f = max(0, min(1, (y + 9) / 14.6))
        return (-2.0 + 3.0 * f + 1.45 * sin(f * pi * 1.65 + .3) * (1 - f) ** .5, .25 + (PZ - .25) * (f ** 1.5))
    def h(x, y):
        tx, tz = tril(y)
        d = abs(x - tx)
        larg = 2.6 + 1.2 * noise.noise(Vector((y * .3, 1, 0))) + (1.2 if y > 5 else 0)
        rp = math.hypot(x - PX, (y - PY) * .9)
        z = tz + .28 * noise.noise(Vector((x * .8, y * .8, 2))) * min(1, max(0, d - .5))
        lado = max(0, d - larg)
        if rp < 4.2: lado = min(lado, max(0, rp - 3.0))
        if y > 12: lado = max(lado, (y - 12) * .9)
        z -= lado * 1.7 + lado * lado * .35
        return max(z, -2)
    pedra = mat('pedra', 'a08a74', .8, .05, topo='e6efff', topo_lim=.93, var='8c8a5c', vesc=.9, bump=.35, bescala=5)
    terreno(h, -7, 8, -9, 15, pedra, 150, 190)
    # trilha: fita de terra batida com geada
    ter = mat('terra', 'c79a72', .85, 0, var='dfd8e6', vesc=1.6, bump=.3)
    vs, fs = [], []
    N = 70
    for i in range(N + 1):
        y = -9 + 14.7 * i / N; x, z = tril(y); w = .62 - .2 * i / N + .05 * sin(i * .9)
        for k in range(7):
            u = k / 6 * 2 - 1
            vs.append((x + u * w, y, h(x + u * w, y) + .05 * (1 - u * u) + .015))
    for i in range(N):
        for k in range(6):
            a = i * 7 + k; fs.append((a, a + 1, a + 8, a + 7))
    malha(vs, fs, ter)
    rd = random.Random(4)
    pdr = mat('pedrinha', 'a69aa8', .7, .1, topo='f0f6ff', topo_lim=.6, **PEDRA)
    for i in range(46):
        y = rd.uniform(-8, 8); x, z = tril(y); q = rd.choice((-1, 1)); x += q * rd.uniform(.75, 1.9); r = rd.uniform(.12, .42)
        rocha((x, y, h(x, y) + r * .2), (r * 1.2, r, r * .8), pdr, i, .25, 2)
    for i, (x, y, z, r) in enumerate(((3.6, 6.5, 1.2, 1.5), (-1.9, 8.0, 1.6, 1.4), (4.6, 9.5, .6, 1.8), (-2.6, 11, .5, 1.7), (3.1, 3.6, .3, 1.1), (-3.9, 2.0, -.2, 1.2), (3.8, 0.2, -.3, 1.2), (-4.6, 6.5, -.4, 1.3))):
        rocha((x, y, z), (r, r * .9, r * .85), pdr, 60 + i, .3, 3)
    cp = mat('capim', '7d8f5c', .7, .05, topo='e6f0ff', topo_lim=.6)
    for i in range(20):
        y = rd.uniform(-7, 7); x, z = tril(y); x += rd.choice((-1, 1)) * rd.uniform(.8, 2.0)
        capim((x, y, h(x, y)), cp, 7, rd.uniform(.3, .55), i, .7)
    # o farol, com a geada subindo
    with grupo((PX, PY, PZ), (0, 0, 0), 1.0):
        gd = ('eaf6ff', 3.0, 7.6)
        V = mat('fverm', 'd23a34', .4, .3, base=gd); B = mat('fbran', 'f4ece2', .45, .3, base=gd)
        T = 7.4
        raio = lambda z: 1.32 - .52 * (z / T) ** .85
        for k in range(6):
            a, b = T * k / 6, T * (k + 1) / 6
            rev([(raio(a) + .012, a), (raio((a + b) / 2) + .012, (a + b) / 2), (raio(b) + .012, b)], B if k % 2 == 0 else V, 72)
        md = mat('madeira', '6a4028', .55, .1); fe = mat('ferro', '3b3a4c', .4, .3, metal=.3)
        rev([(1.38, -.3), (1.55, -.1), (1.55, .1), (1.36, .22)], mat('pbase', '9a94a4', .7, .1, topo='f2f8ff', topo_lim=.5), 72)
        rev([(raio(T), T - .05), (1.12, T + .02), (1.2, T + .12), (1.18, T + .22), (.7, T + .24)], md, 64)
        for i in range(14):
            a = tau * i / 14; tubo([(1.12 * cos(a), 1.12 * sin(a), T + .2), (1.12 * cos(a), 1.12 * sin(a), T + .72)], .026, fe, suave=False)
        for z in (.48, .74):
            tubo([(1.12 * cos(tau * i / 24), 1.12 * sin(tau * i / 24), T + z) for i in range(24)], .028, fe, ciclo=True)
        vid = mat('vapag', '2f3a68', .08, .8, emis=.10, emis_cor='6f86d8')
        rev([(.62, T + .2), (.62, T + 1.25)], vid, 48)
        rev([(.0, T + .3), (.2, T + .35), (.27, T + .7), (.2, T + 1.05), (0, T + 1.1)], mat('lente', '8b97bd', .15, .6), 32)
        for i in range(8):
            a = tau * i / 8; tubo([(.63 * cos(a), .63 * sin(a), T + .2), (.63 * cos(a), .63 * sin(a), T + 1.28)], .03, fe, suave=False)
        rev([(.86, T + 1.24), (.88, T + 1.3), (.6, T + 1.62), (.3, T + 1.92), (.08, T + 2.1), (0, T + 2.12)], mat('fteto', 'c23630', .4, .35, topo='f2f8ff', topo_lim=.78), 64)
        esf((0, 0, T + 2.2), .12, mat('ouro', 'f0b429', .3, .5, metal=.2))
        # porta e janelas, viradas para a trilha
        for z, s in ((2.5, 1.0), (4.9, .85)):
            y = -raio(z) - .0
            caixa((-.05, y, z), (.46 * s, .2, .62 * s), md, .05); caixa((-.05, y - .07, z), (.33 * s, .12, .48 * s), mat('jan', '20264a', .15, .6), .04)
            caixa((-.05, y - .12, z), (.05, .06, .5 * s), md, .015); caixa((-.05, y - .12, z), (.36 * s, .06, .05), md, .015)
        caixa((-.05, -1.33, .62), (.95, .3, 1.35), mat('pbase', '9a94a4'), .16)
        caixa((-.05, -1.42, .56), (.66, .26, 1.12), mat('escuro', '14132a', .8, 0), .12)      # porta entreaberta: escuro lá dentro
        with grupo((-.38, -1.52, .56), (0, 0, rad(-62))): caixa((.29, 0, 0), (.58, .07, 1.08), md, .03); esf((.5, -.05, -.02), .045, mat('ouro', 'f0b429'))
        for i in range(3): caixa((-.05, -1.75 - .28 * i, -.04 - .13 * i), (1.0 + .12 * i, .42, .16), mat('pbase', '9a94a4'), .05)
        g = gelo_mat('gelo', 'b9e8ff', .30)
        for a, hh in ((-2.6, 1.2), (-2.15, .75), (-.95, .95), (-.55, 1.5), (-.2, .8), (-3.0, .8)):
            tufo_gelo((1.5 * cos(a), 1.5 * sin(a), -.1), hh, g, 5, int(abs(a) * 9), .5)
    # primeiro plano desfocado
    camada('frente')
    e = mat('frentep', '3c3658', .8, .05, topo='9fb0e8', topo_lim=.66, var='2c2a48', vesc=2)
    for i, (x, y, z, r) in enumerate(((-1.55, -10.2, .55, .62), (1.62, -10.4, .5, .72), (1.35, -9.4, .35, .5), (-1.9, -9.0, .9, .6))):
        rocha((x, y, z), (r, r * .8, r), e, 90 + i, .3)
    cf = mat('capimf', '4a5070', .7, .05, topo='a8b8ee', topo_lim=.55)
    for i, (x, y, z) in enumerate(((-1.05, -10.4, .75), (-1.35, -10.0, 1.05), (1.0, -10.7, .8), (1.3, -10.2, 1.1), (-.75, -10.9, .55))):
        capim((x, y, z), cf, 12, .8, 40 + i, .6)
    camera((0, -15.5, 3.0), (.1, 0, 5.0), 32)
    rende('farol1', ['fundo', 'meio', 'frente'])


def f2():
    """escada em caracol presa na parede, com o vão aberto no meio; Arch sobe do outro lado"""
    novo(samples=44)
    mundo('3a4678', .5)
    camada('fundo')
    R, RI = 3.1, 1.95
    pr = [mat('par%d' % k, c, .8, .05, bump=.25, bescala=7, topo='eaf5ff', topo_lim=.7) for k, c in enumerate(('6f72a0', '62658e', '7a7dac', '686b98'))]
    rev([(R + .16, -4), (R + .16, 14)], mat('junta', '30325a', .9, 0), 96)
    rd = random.Random(2)
    PAS, SOBE = 5.0, 15.0                                               # altura de uma volta; graus por degrau
    za = lambda a, v: (a / tau) * PAS + v * PAS                          # a = 0 em +x; cresce no sentido anti-horário
    jan = [(rad(112), 5.75), (rad(66), 1.35), (rad(60), 10.6)]
    z = -3.0; fi = 0
    while z < 13:
        hh = .52; n = 24
        for i in range(n):
            a = tau * (i + .5 * (fi % 2)) / n
            if any(abs((a - ja + pi) % tau - pi) < .23 and abs(z + hh / 2 - jz) < .85 for ja, jz in jan): continue
            L = tau * R / n - .045
            caixa(((R + .1) * cos(a), (R + .1) * sin(a), z + hh / 2), (.26, L, hh - .045), rd.choice(pr), .07, (0, 0, a), 3)
        z += hh; fi += 1
    pe = mat('peit', '9a9dc6', .7, .05, topo='f2f8ff', topo_lim=.5)
    CEU2 = None
    for ja, jz in jan:
        CEU2 = grad('ceuj%.1f' % jz, [(0, 'ffc98a'), (.35, 'f28a80'), (1, '8a66b4')], 2, jz - .9, jz + .9, 1.15)
        with grupo(((R + .5) * cos(ja), (R + .5) * sin(ja), jz), (0, 0, ja)):
            caixa((-.37, 0, 0), (.02, 1.5, 2.0), CEU2, 0)
            caixa((-.40, 0, .90), (.5, 1.5, .2), pe, .06); caixa((-.44, 0, -.88), (.62, 1.55, .18), pe, .06)
            for q in (-1, 1): caixa((-.38, .68 * q, 0), (.46, .18, 1.72), pe, .06)
            f = mat('ferro', '2b2a40', .5, .2); caixa((-.25, 0, 0), (.07, .08, 1.75), f, .02); caixa((-.25, 0, .1), (.07, 1.2, .08), f, .02)
    dg = mat('degrau', '7d80b0', .75, .08, topo='f0f8ff', topo_lim=.55, var='686b96', vesc=1.6, bump=.2)
    g = gelo_mat('gelo', 'c4ecff', .35)
    md = mat('poste', '6b4636', .55, .15, topo='eaf4ff', topo_lim=.6); cd = mat('corda', 'c9a06a', .7, .1)
    corda = {'fundo': [], 'frente': []}
    pts = []
    from bpy_extras.object_utils import world_to_camera_view
    cam = camera((-.1, -1.62, 3.0), (.08, 3.0, 3.55), 19.5)
    for k in range(-24, 60):
        am = rad(SOBE) * k; zt = PAS * am / tau - 2.3
        a = am % tau
        if zt < -3 or zt > 12: continue
        lado = 'fundo' if sin(a + rad(7)) > -.12 else 'frente'
        d_ = abs((a + pi / 2 + pi) % tau - pi)
        if lado == 'frente' and (1.1 < zt < 5.0): continue
        camada(lado)
        n = 4; vs = []; fs = []; w = rad(SOBE) * 1.1
        for zz in (zt - .30, zt):
            for i in range(n + 1):
                b = a + w * i / n
                vs += [(RI * cos(b), RI * sin(b), zz + (.0 if zz == zt else -.02)), ((R + .1) * cos(b), (R + .1) * sin(b), zz)]
        m_ = 2 * (n + 1)
        for i in range(n):
            p = 2 * i; fs += [(p, p + 1, p + 3, p + 2), (m_ + p, m_ + p + 1, m_ + p + 3, m_ + p + 2), (p + 1, p + 3, m_ + p + 3, m_ + p + 1), (p, p + 2, m_ + p + 2, m_ + p)]
        fs += [(0, 1, m_ + 1, m_), (2 * n, 2 * n + 1, m_ + 2 * n + 1, m_ + 2 * n)]
        o = malha(vs, fs, dg, False)
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
        b = o.modifiers.new('b', 'BEVEL'); b.width = .05; b.segments = 3
        am2 = a + w * .5
        if k % 2 == 0:
            tubo([(2.02 * cos(am2), 2.02 * sin(am2), zt), (2.02 * cos(am2), 2.02 * sin(am2), zt + .62)], .035, md, suave=False); esf((2.02 * cos(am2), 2.02 * sin(am2), zt + .66), .06, md)
            corda[lado].append((k, (2.02 * cos(am2), 2.02 * sin(am2), zt + .56)))
        for i in range(4):
            b = a + rd.uniform(0, w); L = rd.uniform(.14, .5); q = Vector((RI * cos(b), RI * sin(b), zt - .28))
            tubo([q, q - Vector((0, 0, L))], [.045, .004], g, suave=False)
        if lado == 'fundo':
            u = world_to_camera_view(bpy.context.scene, cam, Vector((2.5 * cos(am2), 2.5 * sin(am2), zt))) if (bpy.context.view_layer.update() or True) else 0
            if 0 < u.x < 1 and 0 < u.y < 1: print('DEGRAU', k, round(u.x, 3), round(1 - u.y, 3), round(u.z, 2))
    for l in corda:
        camada(l); c = corda[l]
        for (k0, p), (k1, q) in zip(c, c[1:]):
            if k1 - k0 == 2: tubo([p, ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, (p[2] + q[2]) / 2 - .09), q], .022, cd, 6)
    for (ja, jz), fz in zip(jan, (1500, 1100, 900)):
        foco(((R - .05) * cos(ja), (R - .05) * sin(ja), jz + .3), (-.9 * cos(ja) * 2, -1.2, jz - 2.6), fz * .3, 'ffc0a8', 100, .6, .4)
    ponto((.2, .2, 0.2), 90, 'ff9c62', .5); ponto((0, .3, 5.2), 75, '9fb0ff', .6); ponto((-.4, .4, 9.0), 90, 'b9c6ff', .6)
    rende('farol2', ['fundo'])


def celeste(P):
    """deitada de lado, cabeça em -x, rosto para -y: serena como quem dorme"""
    cab = mat('branca', 'f4f1ee', .5, .2); xal = mat('xale', '2f6fb8', .5, .15, var='3f86d0', vesc=4, topo='eaf4ff', topo_lim=.86); ves = mat('vestido', '8a6a9c', .55, .12)
    pele = P['pele']
    # vestido e pernas dobradas debaixo da saia
    meta([(-.25, .05, .24, .26), (.05, .06, .25, .29), (.38, -.02, .24, .29), (.70, -.14, .2, .24), (.98, -.02, .16, .19), (1.18, .10, .12, .14)], ves, .035)
    for q, (x, y) in enumerate(((1.36, .16), (1.30, .32))):
        esf((x, y, .1), .095, mat('sapato', '4a3a52', .5), (1.45, .85, .85), (0, 0, .5))
    # xale: manta por cima do ombro e das costas
    def xh(u, v):  # u ao longo do corpo, v em volta
        a = -.42 + v * 3.35
        r = .345 + .02 * sin(u * 21 + v * 5) + .028 * sin(v * 9 + u * 4) * (.4 + u)
        s = 1.0 - .22 * (1 - u) ** 2 + .12 * u
        return (-.50 + 1.02 * u + .07 * sin(v * 7), .05 - r * s * cos(a) * 1.02, max(.012, .23 + r * s * sin(a) * .98))
    n = 48
    vs = [xh(i / n, j / n) for i in range(n + 1) for j in range(n + 1)]
    fs = [(i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j) for i in range(n) for j in range(n)]
    o = malha(vs, fs, xal); s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = .03
    for v in range(0, 25):                                               # franja
        p = xh(1, v / 24)
        tubo([p, (p[0] + .07, p[1], max(.02, p[2] - .035))], [.014, .008], cab, 4, False)
    # braço esticado para o lampião, mão aberta
    tubo([(-.36, -.16, .26), (-.42, -.42, .12), (-.55, -.68, .07)], [.085, .075, .06], ves); esf((-.60, -.76, .06), .062, pele, (1.1, 1.3, .7))
    for i in range(3): tubo([(-.60 + .035 * (i - 1), -.8, .055), (-.635 + .05 * (i - 1), -.885, .04)], [.02, .015], pele, suave=False)
    # cabeça apoiada no outro braço
    tubo([(-.45, .02, .14), (-.72, -.12, .07), (-.95, -.22, .06)], [.08, .07, .055], ves); esf((-1.02, -.26, .06), .06, pele)
    with grupo((-.77, -.03, .31), (rad(-24), rad(-74), rad(10))):         # topo da cabeça para -x, rosto para a câmera
        esf((0, 0, 0), .27, pele, (1, .97, 1))
        rosto_dorme(P, pele, cab)
        esf((0, .035, .035), .285, cab, (1.02, .98, 1.0))
        for q in (-1, 1):
            tubo([(.0, -.21, .215), (q * .12, -.225, .17), (q * .22, -.14, .06), (q * .25, -.03, -.05)], [.05, .07, .06, .03], cab)
        esf((0, .10, .36), .135, cab); esf((0, .1, .30), .1, mat('fita', '2f6fb8', .5), (1.15, 1.15, .35))
        for q in (-1, 1): esf((q * .268, .0, -.05), .05, pele, (.5, .8, 1.1))


def f3():
    novo(samples=48)
    P = _p()
    mundo('3a4884', .6)
    camada('fundo')
    # chão de tábuas com geada
    rd = random.Random(5)
    tb = [mat('tab%d' % k, c, .6, .12, var='c3d6f2', vesc=.9, bump=.12, bescala=4) for k, c in enumerate(('6b4a48', '624348', '75524e'))]
    for i in range(-9, 10):
        y = rd.uniform(-1, 1)
        for k in (-1, 0, 1): caixa((i * .52, y + 5.2 * k, -.08), (.49, 5.15, .16), rd.choice(tb), .03, seg=2)
    # paredes: janelões em volta, crepúsculo lá fora
    ceu = grad('ceu3', [(0, 'f28f7a'), (.22, 'b0689f'), (.5, '5a56a4'), (1, '232a66')], 2, 0, 7)
    rev([(7.5, -1), (7.5, 9)], ceu, 64, a0=rad(-35), a1=rad(215))
    md = mat('caix', '4a3550', .55, .15); pb = mat('mureta', '6d6890', .75, .05, bump=.25, bescala=6, topo='eaf4ff', topo_lim=.55)
    R = 4.4
    rev([(R + .2, -.1), (R + .2, .9), (R - .15, .95), (R - .15, .85), (R - .1, -.1)], pb, 8, a0=rad(-30), a1=rad(210), rot=(0, 0, 0))
    for i in range(12):
        a = tau * i / 12
        if sin(a) < -.55: continue
        x, y = R * cos(a), R * sin(a)
        caixa((x, y, 2.6), (.2, .24, 3.7), md, .05, (0, 0, a))
        a2 = a + tau / 24; x, y = R * cos(a2) * .966, R * sin(a2) * .966
        for z in (2.2, 4.4): caixa((x, y, z), (.1, 2.25, .11 if z < 4 else .3), md, .03, (0, 0, a2))
    vid = mat('geadav', 'dbefff', .5, .3, alpha=.28)
    rev([(R - .02, .95), (R - .02, 1.75)], vid, 8, a0=rad(-30), a1=rad(210))
    rev([(R + .3, 4.45), (.6, 6.2), (0, 6.3)], mat('forro', '3c3058', .7, .05), 8, a0=rad(-30), a1=rad(210))
    # a grande lâmpada apagada
    ft = mat('latao', 'c08a3c', .3, .4, metal=.55, topo='eaf4ff', topo_lim=.8); vl = mat('vlente', '6f86b8', .1, .8, emis=.05, emis_cor='9fb8ff')
    with grupo((.55, 1.5, 0)):
        rev([(0, 0), (1.0, 0), (1.02, .12), (.8, .2), (.62, .32), (.55, .9), (.7, 1.02), (.95, 1.08), (.95, 1.18), (0, 1.2)], ft, 72)
        for k in range(7):
            f = abs(k - 3) / 3; r = .82 - .28 * f * f; z = 1.42 + k * .27
            rev([(r - .12, z - .10), (r, z - .05), (r + .03, z), (r, z + .05), (r - .12, z + .10)], vl, 72)
        rev([(0, 1.2), (.2, 1.25), (.24, 2.2), (.18, 3.1), (0, 3.15)], mat('pavio', '2b3358', .3, .5), 40)
        for i in range(6):
            a = tau * i / 6; tubo([(.9 * cos(a), .9 * sin(a), 1.1), (.93 * cos(a), .93 * sin(a), 2.2), (.6 * cos(a), .6 * sin(a), 3.4)], .035, ft)
        rev([(.0, 3.42), (.62, 3.4), (.66, 3.48), (.3, 3.75), (0, 3.85)], ft, 64)
        g = gelo_mat('gelo', 'b9e8ff', .22)
        for i in range(16):
            a = -2.9 + 2.7 * i / 15; tubo([(.95 * cos(a), .95 * sin(a), 1.08), (.95 * cos(a), .95 * sin(a), 1.02 - rd.uniform(.08, .35))], [.035, .004], g, suave=False)
    # Celeste
    with grupo((.05, -.72, 0), (0, 0, rad(-9)), 1.12): celeste(P)
    # lampião caído e páginas soltas
    with grupo((-1.05, -1.95, .13), (rad(90), 0, rad(35)), 1.05): lamparina(P)
    pp = mat('papel', 'f3e8cf', .8, 0)
    for i, (x, y, r_, q) in enumerate(((.55, -1.95, .3, .1), (1.35, -1.6, -.6, .16), (-1.75, -1.1, .9, .12), (1.0, -2.6, 1.2, .1), (-.3, -2.5, -.35, .2), (1.75, -.5, .2, .12), (-1.9, .3, -.3, .1))):
        n = 8
        with grupo((x, y, .015), (0, 0, r_)):
            malha([((a / n - .5) * .42, (b - .5) * .56, q * (a / n - .3) ** 2 * (1 + b * .5)) for a in range(n + 1) for b in (0, 1)], [(2 * a, 2 * a + 1, 2 * a + 3, 2 * a + 2) for a in range(n)], pp).modifiers.new('s', 'SOLIDIFY').thickness = .008
            tn = mat('tinta', '6a5a78', .9, 0)
            for l in range(5): caixa((0, -.18 + l * .085, q * .03 + .008), (.27 - .06 * (l % 3 == 2), .014, .004), tn, 0)
    for i, (x, y, s) in enumerate(((-2.6, 1.4, .7), (2.7, .9, .9), (2.4, -.6, .4), (-2.3, 2.2, 1.0), (-1.2, 2.9, .6), (2.2, 2.6, 1.1))): tufo_gelo((x, y, 0), s, g, 5, i, .5)
    # Arch e o lobo na porta, de costas
    camada('frente')
    with grupo((-.70, -3.9, 0), (0, 0, rad(180 - 20)), 1.0): arch(0, .05, cabeca=14, bow='mao')
    with grupo((.34, -3.6, 0), (0, 0, rad(180 + 4)), .95): lobo(pose='senta', cabeca=16)
    # luz fria da janela sobre ela; poente morno por trás
    foco((-3.6, 3.2, 5.6), (-.2, -.8, .2), 1500, 'cfe0ff', 34, .7, .3)
    foco((4.6, 5.0, 3.4), (.4, -.6, .3), 700, 'ff9f80', 50, .7, .5)
    area((0, -4.5, 4.5), (0, 0, .5), 3, 70, '8f9cf0')
    camera((-.15, -7.7, 3.95), (.08, .0, 1.42), 34)
    rende('farol3', ['fundo', 'frente'])


def f4():
    novo(samples=44)
    mundo('2c2f58', .45)
    camada('fundo')
    rd = random.Random(8)
    pr = [mat('par%d' % k, c, .82, .05, bump=.35, bescala=6) for k, c in enumerate(('6a6688', '5f5c80', '736f92', '656186'))]
    caixa((0, .3, 3), (9, .3, 12), mat('junta', '2f2d4c', .9, 0), 0)
    z = -1.6; fi = 0
    while z < 8:
        hh = rd.choice((.62, .7, .78)); x = -3.4 + (.45 if fi % 2 else 0)
        while x < 3.4:
            L = rd.uniform(.9, 1.5)
            cx = x + L / 2
            # vão da escada à direita
            if z < 2.0 and x + L > .12:
                if .12 - x < .3: break
                L = .12 - x; cx = x + L / 2
            if L > .2: caixa((cx, 0, z + hh / 2), (L - .05, .42, hh - .05), rd.choice(pr), .09, (0, rad(rd.uniform(-.5, .5)), 0), 4, .012, rd.randrange(999))
            x += L
        z += hh; fi += 1
    for i in range(7):
        for k in range(8):
            x, z = .18 + .42 * i + .1 * (k % 2), .3 + .36 * k
            if math.hypot(x - 1.62, z - .75) > 1.56 and z < 2.5 and x < 2.6: caixa((x, .06, z), (.42, .3, .35), rd.choice(pr), .07)
    esc = mat('breu', '0b0a18', .95, 0)
    caixa((2.0, 1.6, .5), (3.8, .1, 5), esc, 0); caixa((1.8, .3, 3.9), (3.4, .2, 3.4), esc, 0)
    for i in range(7):                                                   # arco do vão
        a = pi - (pi / 2) * i / 6
        caixa((1.62 + 1.4 * cos(a), -.06, .75 + 1.35 * sin(a)), (.5, .56, .46), pr[i % 4], .1, (0, -(a - pi / 2), 0))
    for i in range(4): caixa((.24, -.06, .42 - .72 * i), (.62 + .1 * (i % 2), .56, .67), pr[(i + 1) % 4], .1)
    dg = mat('degrau', '6d6f98', .75, .08, topo='eaf5ff', topo_lim=.45, var='5a5c84', vesc=1.6)
    for i in range(6): caixa((1.7 + .1 * i, .4 + .22 * i, -1.5 + .42 * i), (2.4, .5, .42), dg, .06)
    chao = mat('chao', '56547a', .8, .05, topo='d8e6fb', topo_lim=.8, var='4b4a70'); caixa((0, -2, -1.75), (9, 5, .3), chao, 0)
    g = gelo_mat('gelo', 'b9e8ff', .22)
    for x, y, s in ((-2.3, -.4, .8), (-1.5, -.35, .4), (-2.0, -.9, .5)): tufo_gelo((x, y, -1.6), s, g, 6, int(s * 10), .5)
    with grupo((-.8, -.95, -1.05), (0, 0, .4), 1.25): lamparina(_p(), True)
    ponto((-.8, -1.25, -.45), 150, 'ffa860', .16); ponto((-1.2, -2.6, 2.6), 90, 'ffb480', .6)
    caixa((-1.0, -.75, -1.35), (1.3, .8, .6), mat('banco', '6d5a70', .7, .08, topo='eaf4ff', topo_lim=.7), .08)
    foco((-3.5, -4, 6), (-.6, 0, 2.6), 900, 'a9bcff', 40, .8, .4)
    camera((-.05, -7.4, 1.9), (.12, 0, 1.75), 37)
    rende('farol4', ['fundo'])


from gente import _paleta as _p
for c in CENA or ['1', '2', '3', '4']:
    {'1': f1, '2': f2, '3': f3, '4': f4}[c]()
