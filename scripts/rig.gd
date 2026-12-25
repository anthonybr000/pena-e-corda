extends RefCounted
## Boneco de peças (cutout): carrega art/pers/<nome>/rig.json + atlas.png e desenha todas as
## peças num lote só. Coordenadas em pixels do quadro mestre, com o pé em (0,0) e y para baixo.
## Quem anima (actor.gd) chama neutro(), gira/move/estica as peças, resolve pernas e braços com
## perna()/braco() e no fim desenha(). Gerado por tools/empacota_pers.py.

const PASTA := "res://art/pers/%s/"

static var _dados := {}

var nome := ""
var tex: Texture2D
var altura := 520.0
var pontos := {}
var gelo: Array = []
var rostos := {}              # expressão -> [Rect2 destino, Rect2 região]
var util := {}                # desenho de apoio -> Rect2 região
var skins := {}               # roupa trocável -> {peça: [Rect2 destino, Rect2 região]}
var _orig := {}               # peça -> [destino, região] originais (para tirar a roupa)
var idx := {}                 # peça -> índice
var nomes: Array = []
var pai := PackedInt32Array()
var piv := PackedVector2Array()
var sola := {}                # peça -> ponto que toca o chão
var _dst: Array = []
var _reg: Array = []
var _prof := PackedInt32Array()     # ordem em que o pai vem antes do filho
var _ordem := PackedInt32Array()    # ordem de desenho
# pose
var rot := PackedFloat32Array()
var desl := PackedVector2Array()
var esc := PackedVector2Array()
var esp := PackedFloat32Array()     # espelho horizontal na junta (passa para os filhos)
var vis := PackedByteArray()
var rosto := ""
var g: Array = []                   # transformação global de cada peça (sem a escala própria)
var gr := PackedFloat32Array()      # giro global


static func existe(n: String) -> bool:
	if not _dados.has(n):
		var c := PASTA % n + "rig.json"
		var d = null
		if FileAccess.file_exists(c) and ResourceLoader.exists(PASTA % n + "atlas.png"):
			d = JSON.parse_string(FileAccess.get_file_as_string(c))
		_dados[n] = d if d is Dictionary else null
	return _dados[n] != null


static func _r(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


func abre(n: String) -> bool:
	if not existe(n):
		return false
	var d: Dictionary = _dados[n]
	nome = n
	tex = load(PASTA % n + "atlas.png")
	altura = float(d.altura)
	for k in d.pontos:
		pontos[k] = _v(d.pontos[k])
	gelo = d.gelo
	for k in d.rostos:
		var r: Dictionary = d.rostos[k]
		rostos[k] = [Rect2(_v(r.off), _v(r.tam)), _r(r.reg)]
	for k in d.util:
		util[k] = _r(d.util[k])
	var sk: Dictionary = d.get("skins", {})
	for k in sk:
		skins[k] = {}
		for pn in sk[k]:
			var r: Dictionary = sk[k][pn]
			skins[k][pn] = [Rect2(_v(r.off), _v(r.tam)), _r(r.reg)]
	var ps: Array = d.partes
	for i in ps.size():
		idx[ps[i].n] = i
	var z: Array = []
	for i in ps.size():
		var p: Dictionary = ps[i]
		nomes.append(p.n)
		pai.append(idx.get(p.pai, -1))
		piv.append(_v(p.piv))
		_dst.append(Rect2(_v(p.off), _v(p.tam)))
		_reg.append(_r(p.reg))
		if p.has("sola"):
			sola[p.n] = _v(p.sola)
		z.append([float(p.z), i])
	z.sort_custom(func(a, b): return a[0] < b[0])
	for q in z:
		_ordem.append(q[1])
	# pais primeiro
	var feitos := {}
	while _prof.size() < ps.size():
		var antes := _prof.size()
		for i in ps.size():
			if not feitos.has(i) and (pai[i] < 0 or feitos.has(pai[i])):
				feitos[i] = true
				_prof.append(i)
		if _prof.size() == antes:
			push_error("rig %s: pais em círculo" % n)
			return false
	rot.resize(ps.size())
	desl.resize(ps.size())
	esc.resize(ps.size())
	esp.resize(ps.size())
	vis.resize(ps.size())
	gr.resize(ps.size())
	for i in ps.size():
		g.append(Transform2D.IDENTITY)
	neutro()
	calcula()
	return true


## Veste as peças de uma roupa (arco ou capa da Forja); "" devolve as peças de antes daquela parte.
func veste(skin: String, pecas: Array) -> void:
	for pn in pecas:
		if not idx.has(pn):
			continue
		var i: int = idx[pn]
		if not _orig.has(pn):
			_orig[pn] = [_dst[i], _reg[i]]
		var r: Array = skins.get(skin, {}).get(pn, _orig[pn])
		_dst[i] = r[0]
		_reg[i] = r[1]


func tem(p: String) -> bool:
	return idx.has(p)


# ---------------- pose ----------------

func neutro() -> void:
	rot.fill(0.0)
	desl.fill(Vector2.ZERO)
	esc.fill(Vector2.ONE)
	esp.fill(1.0)
	vis.fill(1)
	rosto = ""


func gira(p: String, a: float) -> void:
	if idx.has(p):
		rot[idx[p]] += a


func move(p: String, v: Vector2) -> void:
	if idx.has(p):
		desl[idx[p]] += v


func estica(p: String, v: Vector2) -> void:
	if idx.has(p):
		esc[idx[p]] *= v


func espelha(p: String, e: float) -> void:
	if idx.has(p):
		esp[idx[p]] = e


func some(p: String) -> void:
	if idx.has(p):
		vis[idx[p]] = 0


func _calc(i: int) -> void:
	var o := piv[i]
	var m := Transform2D(rot[i], Vector2(esp[i], 1.0), 0.0, o + desl[i]) * Transform2D(0.0, -o)
	if pai[i] >= 0:
		g[i] = g[pai[i]] * m
		gr[i] = gr[pai[i]] + rot[i]
	else:
		g[i] = m
		gr[i] = rot[i]


## Atualiza as globais de todas as peças (ou só de uma, se o pai já estiver certo).
func calcula(p := "") -> void:
	if p != "":
		if idx.has(p):
			_calc(idx[p])
		return
	for i in _prof:
		_calc(i)


## Ponto do desenho neutro levado para a pose atual.
func ponto(p: String, v: Vector2) -> Vector2:
	return g[idx[p]] * v if idx.has(p) else v


## Põe a junta da peça num lugar do espaço da raiz, com um giro global.
func fixa(p: String, onde: Vector2, giro: float) -> void:
	var i: int = idx[p]
	var q := pai[i]
	if q >= 0:
		desl[i] = (g[q] as Transform2D).affine_inverse() * onde - piv[i]
		rot[i] = giro - gr[q]
	else:
		desl[i] = onde - piv[i]
		rot[i] = giro
	_calc(i)


## Leva um osso da junta atual até `fim`: gira e, se faltar ou sobrar, estica no próprio eixo.
func _osso(i: int, ini: Vector2, fim: Vector2, fim0: Vector2, minimo: float, maximo: float) -> void:
	var v0 := fim0 - piv[i]
	var v := fim - ini
	var s := clampf(v.length() / maxf(v0.length(), 0.01), minimo, maximo)
	fixa(nomes[i], ini, v.angle() - v0.angle())
	# as peças longas são quase verticais ou quase horizontais no desenho neutro
	if absf(v0.y) >= absf(v0.x):
		esc[i] = Vector2(lerpf(1.0, 1.0 / s, 0.35), s)
	else:
		esc[i] = Vector2(s, lerpf(1.0, 1.0 / s, 0.35))


## Perna de duas peças com o pé plantado: a de baixo leva a bota inteira (quase não gira),
## a coxa liga o quadril ao joelho.
func perna(coxa: String, pe: String, alvo: Vector2, giro_pe := 0.0) -> void:
	if not idx.has(coxa) or not idx.has(pe):
		return
	var a: int = idx[coxa]
	var b: int = idx[pe]
	var s0: Vector2 = sola[pe]
	var joelho := alvo + (piv[b] - s0).rotated(giro_pe)
	var quadril: Vector2 = g[pai[a]] * piv[a] if pai[a] >= 0 else piv[a]
	_osso(a, quadril, joelho, piv[b], 0.66, 1.22)
	fixa(pe, joelho, giro_pe)


## Perna de uma peça só: gira no quadril e estica até o chão.
func pata(p: String, alvo: Vector2) -> void:
	if not idx.has(p):
		return
	var i: int = idx[p]
	var h: Vector2 = g[pai[i]] * piv[i] if pai[i] >= 0 else piv[i]
	_osso(i, h, alvo, sola[p], 0.8, 1.14)


## Cotovelo (ou joelho) que alcança `fim` com os comprimentos do desenho. lado: +1/-1.
func junta(sup: String, inf: String, ponta0: Vector2, fim: Vector2, lado: float) -> Vector2:
	var a: int = idx[sup]
	var b: int = idx[inf]
	var h: Vector2 = g[pai[a]] * piv[a] if pai[a] >= 0 else piv[a]
	var l1 := piv[a].distance_to(piv[b])
	var l2 := piv[b].distance_to(ponta0)
	var d := fim - h
	var r := clampf(d.length(), absf(l1 - l2) + 1.0, l1 + l2 - 0.5)
	var c := acos(clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0))
	return h + Vector2.from_angle(d.angle() + lado * c) * l1


## Duas peças ligadas passando por `meio` e terminando em `fim` (ponta0 = ponta no desenho neutro).
func membro(sup: String, inf: String, ponta0: Vector2, meio: Vector2, fim: Vector2) -> void:
	if not idx.has(sup) or not idx.has(inf):
		return
	var a: int = idx[sup]
	var b: int = idx[inf]
	var h: Vector2 = g[pai[a]] * piv[a] if pai[a] >= 0 else piv[a]
	_osso(a, h, meio, piv[b], 0.62, 1.2)
	_osso(b, meio, fim, ponta0, 0.72, 1.25)


# ---------------- desenho ----------------

## `antes`: {peça: Callable} chamado logo antes daquela peça (corda do arco, brilhos).
func desenha(ci: CanvasItem, base: Transform2D, cor := Color.WHITE, antes := {}) -> void:
	for i in _ordem:
		if not antes.is_empty() and antes.has(nomes[i]):
			(antes[nomes[i]] as Callable).call()
		if vis[i] == 0:
			continue
		var m: Transform2D = base * g[i]
		if esc[i] != Vector2.ONE:
			var o := piv[i]
			m = m * Transform2D(0.0, esc[i], 0.0, o - o * esc[i])
		ci.draw_set_transform_matrix(m)
		ci.draw_texture_rect_region(tex, _dst[i], _reg[i], cor)
		if rosto != "" and nomes[i] == "cabeca" and rostos.has(rosto):
			var r: Array = rostos[rosto]
			ci.draw_texture_rect_region(tex, r[0], r[1], cor)


## Desenho de apoio centrado na origem de `m`, com o tamanho dado.
func apoio(ci: CanvasItem, n: String, m: Transform2D, tam: Vector2, cor := Color.WHITE) -> void:
	if util.has(n):
		ci.draw_set_transform_matrix(m)
		ci.draw_texture_rect_region(tex, Rect2(-tam * 0.5, tam), util[n], cor)


func fio(ci: CanvasItem, base: Transform2D, a: Vector2, b: Vector2, larg: float, cor: Color) -> void:
	var r: Rect2 = util["fio"]
	ci.draw_set_transform_matrix(base * Transform2D((b - a).angle(), a))
	ci.draw_texture_rect_region(tex, Rect2(0.0, -larg * 1.4, a.distance_to(b), larg * 2.8), Rect2(r.position.x + 4.0, r.position.y, 6.0, r.size.y), cor)
