"""Oficina das cinemáticas: formas arredondadas de vinil, cenário e bonecos vistos de costas (bpy 5.1, Cycles CPU)."""
import bpy, bmesh, math, random, os, sys, time
from mathutils import Vector, Matrix, noise, Euler
from math import pi, sin, cos, tau, radians as rad

SAIDA = '/home/claude/bl_cine/out'
os.makedirs(SAIDA, exist_ok=True)
RAP = '--rap' in sys.argv          # prova rápida
_CAM = ['fundo']
_M = {}
_pai = [None]


def novo(w=832, h=1728, samples=40):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _M.clear()
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.samples = 10 if RAP else min(samples, 16)
    s.cycles.use_denoising = True
    s.cycles.use_adaptive_sampling = True
    s.cycles.adaptive_threshold = .04
    s.cycles.use_light_tree = True
    s.cycles.max_bounces = 5
    s.cycles.diffuse_bounces = 2
    s.cycles.glossy_bounces = 2
    s.cycles.transmission_bounces = 4
    s.cycles.sample_clamp_indirect = 4
    s.cycles.caustics_reflective = False
    s.cycles.caustics_refractive = False
    s.render.resolution_x = w
    s.render.resolution_y = h
    s.render.resolution_percentage = 40 if RAP else 75
    s.view_settings.view_transform = 'Standard'
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.render.use_persistent_data = True
    w_ = bpy.data.worlds.new('W')
    s.world = w_
    w_.use_nodes = True
    return s


def mundo(cor, forca=1.0):
    n = bpy.context.scene.world.node_tree.nodes['Background']
    n.inputs[0].default_value = (*lin(cor), 1)
    n.inputs[1].default_value = forca


def lin(c):
    if isinstance(c, str):
        c = c.lstrip('#')
        c = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)
    return tuple(c[:3])


def camada(n):
    _CAM[0] = n


def _bsdf(m):
    return m.node_tree.nodes['Principled BSDF']


def mat(nome, cor, rough=.42, coat=.25, emis=0.0, emis_cor=None, metal=0.0, bump=0.0, bescala=6.0, sss=0.0, trans=0.0, var=None, vesc=2.0, borda=None, topo=None, topo_lim=.55, alpha=1.0, base=None):
    """vinil: cor lisa; var = segunda cor misturada por ruído; topo = cor (neve/geada) nas faces viradas para cima;
    borda = cor que acende no contorno (fresnel); base=(cor,z0,z1) = cor que sobe do chão até z1."""
    if nome in _M:
        return _M[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    b = _bsdf(m)
    b.inputs['Base Color'].default_value = (*lin(cor), 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Coat Weight'].default_value = coat
    b.inputs['Coat Roughness'].default_value = .25
    b.inputs['Metallic'].default_value = metal
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Radius'].default_value = (.12, .06, .04)
    if trans:
        b.inputs['Transmission Weight'].default_value = trans
        b.inputs['IOR'].default_value = 1.25
    if emis:
        b.inputs['Emission Color'].default_value = (*lin(emis_cor or cor), 1)
        b.inputs['Emission Strength'].default_value = emis
    if alpha < 1:
        b.inputs['Alpha'].default_value = alpha
    saida = None
    geo = N.new('ShaderNodeNewGeometry')

    def ruido(esc, det=4.0):
        n = N.new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value = esc
        n.inputs['Detail'].default_value = det
        L.new(geo.outputs['Position'], n.inputs['Vector'])
        return n

    def mistura(fac, a, c):
        x = N.new('ShaderNodeMix')
        x.data_type = 'RGBA'
        L.new(fac, x.inputs[0])
        if a is None:
            x.inputs[6].default_value = (*lin(cor), 1)
        else:
            L.new(a, x.inputs[6])
        x.inputs[7].default_value = (*lin(c), 1)
        return x.outputs[2]

    def faixa(v, a, c):
        r = N.new('ShaderNodeMapRange')
        r.interpolation_type = 'SMOOTHSTEP'
        L.new(v, r.inputs[0])
        r.inputs[1].default_value = a
        r.inputs[2].default_value = c
        return r.outputs[0]

    if var:
        n = ruido(vesc)
        saida = mistura(faixa(n.outputs[0], .38, .64), saida, var)
    if base:
        c, z0, z1 = base
        sep = N.new('ShaderNodeSeparateXYZ')
        L.new(geo.outputs['Position'], sep.inputs[0])
        n = ruido(3.0 / max(.2, z1 - z0) * 1.6, 6.0)
        ad = N.new('ShaderNodeMath'); ad.operation = 'MULTIPLY_ADD'
        L.new(n.outputs[0], ad.inputs[0]); ad.inputs[1].default_value = (z1 - z0) * 1.3; L.new(sep.outputs[2], ad.inputs[2])
        saida = mistura(faixa(ad.outputs[0], z1 + (z1 - z0) * .75, z0 + (z1 - z0) * .35), saida, c)
    if topo:
        sep = N.new('ShaderNodeSeparateXYZ')
        L.new(geo.outputs['Normal'], sep.inputs[0])
        n = ruido(2.6, 3.0)
        ad = N.new('ShaderNodeMath'); ad.operation = 'MULTIPLY_ADD'
        L.new(n.outputs[0], ad.inputs[0]); ad.inputs[1].default_value = .5; L.new(sep.outputs[2], ad.inputs[2])
        saida = mistura(faixa(ad.outputs[0], topo_lim + .2, topo_lim + .36), saida, topo)
    if saida:
        L.new(saida, b.inputs['Base Color'])
        if emis and not emis_cor:
            L.new(saida, b.inputs['Emission Color'])
    if borda:
        fr = N.new('ShaderNodeLayerWeight'); fr.inputs[0].default_value = .35
        c, f = borda
        ml = N.new('ShaderNodeMath'); ml.operation = 'MULTIPLY'
        L.new(faixa(fr.outputs[1], .35, .95), ml.inputs[0]); ml.inputs[1].default_value = f
        b.inputs['Emission Color'].default_value = (*lin(c), 1)
        L.new(ml.outputs[0], b.inputs['Emission Strength'])
    if bump:
        n = ruido(bescala, 5.0)
        bp = N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = bump; bp.inputs['Distance'].default_value = .1
        L.new(n.outputs[0], bp.inputs['Height']); L.new(bp.outputs[0], b.inputs['Normal'])
    _M[nome] = m
    return m


def ilum(nome, cor, f=1.0):
    """material que só brilha (sem sombra)"""
    if nome in _M:
        return _M[nome]
    m = bpy.data.materials.new(nome); m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    e = nt.nodes.new('ShaderNodeEmission'); o = nt.nodes.new('ShaderNodeOutputMaterial')
    e.inputs[0].default_value = (*lin(cor), 1); e.inputs[1].default_value = f
    nt.links.new(e.outputs[0], o.inputs[0])
    _M[nome] = m
    return m


def grad(nome, paradas, eixo=2, a=0.0, b=1.0, forca=1.0):
    """céu: degradê que só brilha, ao longo de um eixo do mundo"""
    m = bpy.data.materials.new(nome); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    N, L = nt.nodes, nt.links
    g = N.new('ShaderNodeNewGeometry'); s = N.new('ShaderNodeSeparateXYZ'); r = N.new('ShaderNodeMapRange')
    cr = N.new('ShaderNodeValToRGB'); e = N.new('ShaderNodeEmission'); o = N.new('ShaderNodeOutputMaterial')
    L.new(g.outputs['Position'], s.inputs[0]); L.new(s.outputs[eixo], r.inputs[0])
    r.inputs[1].default_value = a; r.inputs[2].default_value = b
    L.new(r.outputs[0], cr.inputs[0]); L.new(cr.outputs[0], e.inputs[0]); e.inputs[1].default_value = forca
    L.new(e.outputs[0], o.inputs[0])
    el = cr.color_ramp.elements
    cr.color_ramp.interpolation = 'EASE'
    while len(el) < len(paradas):
        el.new(.5)
    for i, (p, c) in enumerate(paradas):
        el[i].position = p; el[i].color = (*lin(c), 1)
    return m


# ------------------------------------------------------------------ formas

def _poe(o, m, suave=True):
    if m:
        o.data.materials.clear(); o.data.materials.append(m)
    if suave and o.type == 'MESH':
        o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons))
    o['cam'] = _CAM[0]
    if _pai[0]:
        o.parent = _pai[0]
    return o


class grupo:
    """peças criadas aqui dentro andam, giram e crescem juntas"""
    def __init__(self, loc=(0, 0, 0), rot=(0, 0, 0), esc=1.0):
        self.e = bpy.data.objects.new('g', None)
        bpy.context.collection.objects.link(self.e)
        self.e.location = loc; self.e.rotation_euler = rot
        self.e.scale = (esc,) * 3 if not isinstance(esc, tuple) else esc
    def __enter__(self):
        self.ant = _pai[0]
        if self.ant: self.e.parent = self.ant
        _pai[0] = self.e
        return self.e
    def __exit__(self, *a):
        _pai[0] = self.ant


def malha(vs, fs, m, suave=True):
    me = bpy.data.meshes.new('m'); me.from_pydata(vs, [], fs); me.update()
    o = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(o)
    return _poe(o, m, suave)


def esf(loc, r, m, esc=(1, 1, 1), rot=(0, 0, 0), seg=40):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1)
    me = bpy.data.meshes.new('e'); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('e', me); bpy.context.collection.objects.link(o)
    o.location = loc; o.rotation_euler = rot
    o.scale = tuple(r * k for k in esc)
    return _poe(o, m)


def caixa(loc, tam, m, bev=.06, rot=(0, 0, 0), seg=4, torto=0.0, seed=0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    rd = random.Random(seed)
    for v in bm.verts:
        v.co = Vector((v.co.x * tam[0], v.co.y * tam[1], v.co.z * tam[2]))
        if torto:
            v.co += Vector([rd.uniform(-torto, torto) for _ in range(3)])
    me = bpy.data.meshes.new('c'); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('c', me); bpy.context.collection.objects.link(o)
    o.location = loc; o.rotation_euler = rot
    if bev:
        b = o.modifiers.new('b', 'BEVEL'); b.width = min(bev, min(tam) * .49); b.segments = seg
    return _poe(o, m)


def rev(perfil, m, n=64, mod=None, a0=0.0, a1=tau, loc=(0, 0, 0), rot=(0, 0, 0), grosso=0.0, sub=0):
    """torno: perfil [(raio, z)...]; mod(ang, i/total) multiplica o raio; a0..a1 abre a volta (capas)"""
    fecha = abs(a1 - a0 - tau) < 1e-5
    cols = n if fecha else n + 1
    vs, fs = [], []
    tot = len(perfil) - 1
    for i, (r, z) in enumerate(perfil):
        for j in range(cols):
            a = a0 + (a1 - a0) * j / n
            k = mod(a, i / tot) if mod else 1.0
            vs.append((r * k * cos(a), r * k * sin(a), z))
    for i in range(tot):
        for j in range(n):
            j2 = (j + 1) % cols
            fs.append((i * cols + j, i * cols + j2, (i + 1) * cols + j2, (i + 1) * cols + j))
    o = malha(vs, fs, m)
    o.location = loc; o.rotation_euler = rot
    if grosso:
        s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = grosso; s.offset = 0
    if sub:
        s = o.modifiers.new('sb', 'SUBSURF'); s.levels = sub; s.render_levels = sub
    return o


def tubo(pts, raios, m, res=10, suave=True, ciclo=False):
    """linha macia com grossura (NURBS vira curva lisa)"""
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'
    c.bevel_depth = 1.0; c.bevel_resolution = 6; c.resolution_u = res; c.use_fill_caps = True
    if isinstance(raios, (int, float)): raios = [raios] * len(pts)
    if suave and len(pts) > 2:
        sp = c.splines.new('BEZIER'); sp.bezier_points.add(len(pts) - 1)
        for p, q, r in zip(sp.bezier_points, pts, raios):
            p.co = q; p.radius = r; p.handle_left_type = p.handle_right_type = 'AUTO'
        sp.use_cyclic_u = ciclo
    else:
        sp = c.splines.new('POLY'); sp.points.add(len(pts) - 1)
        for p, q, r in zip(sp.points, pts, raios):
            p.co = (*q, 1); p.radius = r
    o = bpy.data.objects.new('t', c); bpy.context.collection.objects.link(o)
    c.materials.append(m)
    o['cam'] = _CAM[0]
    if _pai[0]: o.parent = _pai[0]
    return o


def capsula(a, b, r0, r1, m):
    tubo([a, b], [r0, r1], m, suave=False)
    esf(a, r0, m, seg=24); esf(b, r1, m, seg=24)


def rocha(loc, tam, m, seed=0, forca=.28, sub=3, rot=(0, 0, 0), freq=1.1):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=1)
    of = Vector((seed * 7.3, seed * 3.1, seed * 5.7))
    for v in bm.verts:
        n = v.co.normalized()
        d = noise.noise(n * freq + of) * forca * 2 + noise.noise(n * freq * 2.7 + of) * forca * .6
        c = noise.cell(n * freq * 1.6 + of) * forca * .5
        v.co = n * (1 + d + c)
    for _ in range(2):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    me = bpy.data.meshes.new('r'); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('r', me); bpy.context.collection.objects.link(o)
    o.location = loc; o.scale = tam if isinstance(tam, tuple) else (tam,) * 3
    o.rotation_euler = rot
    return _poe(o, m)


def cristal(loc, h, r, m, rot=(0, 0, 0), lados=6, ponta=.3):
    vs, fs = [], []
    niveis = [(r * .82, -.15 * h), (r, h * (1 - ponta) * .6), (r * .92, h * (1 - ponta)), (r * .04, h)]
    for k, z in niveis:
        for j in range(lados):
            a = tau * j / lados
            vs.append((k * cos(a), k * sin(a), z))
    for i in range(len(niveis) - 1):
        for j in range(lados):
            j2 = (j + 1) % lados
            fs.append((i * lados + j, i * lados + j2, (i + 1) * lados + j2, (i + 1) * lados + j))
    fs.append(tuple(range((len(niveis) - 1) * lados, len(niveis) * lados)))
    o = malha(vs, fs, m, False)
    b = o.modifiers.new('b', 'BEVEL'); b.width = r * .09; b.segments = 2; b.limit_method = 'ANGLE'
    o.location = loc; o.rotation_euler = rot
    return o


def terreno(f, x0, x1, y0, y1, m, nx=120, ny=120):
    vs = [(x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny, 0) for j in range(ny + 1) for i in range(nx + 1)]
    vs = [(x, y, f(x, y)) for x, y, _ in vs]
    fs = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)]
    return malha(vs, fs, m)


def meta(bolas, m, res=.05):
    """massa de modelar: [(x,y,z,raio)] ou [(x,y,z,raio,(ex,ey,ez))] fundidas numa pele só"""
    mb = bpy.data.metaballs.new('mb%d' % random.randrange(1 << 30)); mb.resolution = res; mb.render_resolution = res; mb.threshold = .35
    o = bpy.data.objects.new(mb.name, mb); bpy.context.collection.objects.link(o)
    for q in bolas:
        e = mb.elements.new(type='ELLIPSOID' if len(q) > 4 else 'BALL')
        e.co = q[:3]; e.radius = q[3] * 1.55
        if len(q) > 4:
            e.size_x, e.size_y, e.size_z = q[4]
            if len(q) > 5: e.rotation = Euler(q[5]).to_quaternion()
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    bpy.data.objects.remove(o)
    n = bpy.data.objects.new('meta', me); bpy.context.collection.objects.link(n)
    s = n.modifiers.new('sm', 'SMOOTH'); s.iterations = 4; s.factor = .5
    return _poe(n, m)


def pena(m, m2, comp=1.0, larg=.2, curva=.12):
    """pena de vinil deitada ao longo de +z (no grupo atual)"""
    vs, fs = [], []
    n, k = 22, 6
    for i in range(n + 1):
        f = i / n
        w = larg * (sin(pi * min(1, f * 1.02)) ** .55) * (1 - .35 * f) if 0 < f < 1 else .004
        den = .012 * sin(f * 60) * (1 if f > .15 else 0)
        for j in range(k + 1):
            u = j / k * 2 - 1
            vs.append((u * (w + den), curva * comp * f * f + .05 * larg * (1 - u * u) + abs(u) * -.02, comp * (.16 + .84 * f) - abs(u) * w * .5))
    for i in range(n):
        for j in range(k):
            a = i * (k + 1) + j
            fs.append((a, a + 1, a + k + 2, a + k + 1))
    o = malha(vs, fs, m); s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = larg * .16
    sb = o.modifiers.new('sb', 'SUBSURF'); sb.render_levels = 1
    tubo([(0, 0, 0), (0, curva * comp * .25 + .012, comp * .5), (0, curva * comp + .01, comp * .97)], [larg * .1, larg * .08, larg * .02], m2)


# ------------------------------------------------------------------ luz, câmera e saída

def sol(rot, f, cor, ang=8):
    d = bpy.data.lights.new('sol', 'SUN'); d.energy = f; d.color = lin(cor); d.angle = rad(ang)
    o = bpy.data.objects.new('sol', d); bpy.context.collection.objects.link(o); o.rotation_euler = [rad(a) for a in rot]
    return o


def area(loc, alvo, tam, f, cor):
    d = bpy.data.lights.new('a', 'AREA'); d.energy = f; d.color = lin(cor); d.size = tam
    o = bpy.data.objects.new('a', d); bpy.context.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return o


def ponto(loc, f, cor, r=.1):
    d = bpy.data.lights.new('p', 'POINT'); d.energy = f; d.color = lin(cor); d.shadow_soft_size = r
    o = bpy.data.objects.new('p', d); bpy.context.collection.objects.link(o); o.location = loc
    return o


def foco(loc, alvo, f, cor, abre=40, borda=.5, r=.2):
    d = bpy.data.lights.new('s', 'SPOT'); d.energy = f; d.color = lin(cor); d.spot_size = rad(abre); d.spot_blend = borda; d.shadow_soft_size = r
    o = bpy.data.objects.new('s', d); bpy.context.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return o


def camera(loc, alvo, lente=35, dof=None, fstop=2.8, orto=None):
    c = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', c); bpy.context.collection.objects.link(o)
    o.location = loc; o.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    c.lens = lente; c.sensor_fit = 'VERTICAL'; c.sensor_height = 36
    c.clip_end = 2000
    if orto: c.type = 'ORTHO'; c.ortho_scale = orto
    if dof is not None:
        c.dof.use_dof = True; c.dof.focus_distance = dof; c.dof.aperture_fstop = fstop
    bpy.context.scene.camera = o
    return o


def rende(nome, camadas, so=False):
    """uma imagem por camada; as outras somem da câmera mas continuam a fazer sombra e luz"""
    s = bpy.context.scene
    quais = [a[8:] for a in sys.argv if a.startswith('--layer=')]
    lista = ['tudo'] if RAP and not quais else camadas
    if quais: lista = quais
    for c in lista:
        t = time.time()
        for o in bpy.data.objects:
            if 'cam' in o:
                o.visible_camera = True if c == 'tudo' else (o['cam'] == c)
                if so and c != 'tudo': o.hide_render = o['cam'] != c
        s.render.film_transparent = c not in ('tudo', 'fundo')
        s.render.filepath = f'{SAIDA}/{"rap_" if RAP else ""}{nome}_{c}.png'
        bpy.ops.render.render(write_still=True)
        print('RENDE', nome, c, round(time.time() - t, 1), 's', flush=True)
