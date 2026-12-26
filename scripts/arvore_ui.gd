extends Control
## A Árvore elemental de Alcor: tronco e copa pré-renderizados (art/arv_fundo.jpg e art/arv_atlas.webp), três
## galhos (fogo, gelo e raio) e cinco graus em cada um. Cada grau aprendido faz crescer um pedaço da copa e
## acende a seiva; o quinto abre a flor do elemento. A segunda página é o Despertar: um sol no centro e os
## próximos ícones trancados (1 ponto a cada 100 fases).
##
## Camadas: fundo (imagem) > tronco > seiva > copa (um Sprite por grau) > nós > vida (partículas num lote só).
## Só "seiva" e "vida" redesenham a cada quadro, com poucas dezenas de quadrados da mesma textura.
##
## Sinal escolheu(id): "fogo:3" ao tocar num nó (elemento:grau); na página do Despertar, "despertar" ou "tranca<i>".

const Art = preload("res://scripts/art.gd")
const UiKit = preload("res://scripts/ui_kit.gd")

signal escolheu(id: String)

const TAM := Vector2(868, 590)
const ARTE := Vector2(868, 620)     # tamanho em que o fundo foi pintado (o pé da grama passa da moldura)
const RAIZ := Vector2(434, 402)
const PONTAS := {"fogo": [Vector2(232, 430), Vector2(92, 150)], "gelo": [Vector2(452, 262), Vector2(434, 92)], "raio": [Vector2(636, 430), Vector2(776, 150)]}
const PASSOS := [0.30, 0.48, 0.66, 0.83, 1.0]
const SOL := Vector2(434, 270)
const LUAS := [Vector2(140, 150), Vector2(728, 150), Vector2(140, 446), Vector2(728, 446)]
const NUCLEO := Rect2(896, 128, 128, 128)
const ESTRELA := Rect2(896, 0, 128, 128)

## Onde cada pedaço mora no atlas: [região x, y, largura, altura, posição x, y na tela, escala].
const PECAS := {
	"tronco": [2, 2, 876, 620, 85.6, 88.8, 0.8000],
	"fogo5": [882, 2, 252, 270, 0.0, 40.0, 0.8000],
	"raio5": [1138, 2, 232, 246, 682.4, 46.4, 0.8000],
	"gelo5": [1374, 2, 209, 233, 350.4, 0.0, 0.8000],
	"fogo3": [1587, 2, 141, 181, 128.0, 213.6, 0.8000],
	"raio2": [1732, 2, 127, 172, 564.8, 280.8, 0.8000],
	"fogo2": [1863, 2, 167, 167, 168.0, 278.4, 0.8000],
	"raio1": [2, 626, 118, 158, 519.2, 314.4, 0.8000],
	"fogo1": [124, 626, 145, 155, 243.2, 315.2, 0.8000],
	"raio3": [273, 626, 186, 155, 609.6, 232.0, 0.8000],
	"raio4": [463, 626, 170, 155, 640.8, 164.8, 0.8000],
	"fogo4": [637, 626, 180, 149, 57.6, 169.6, 0.8000],
	"gelo3": [821, 626, 207, 91, 357.6, 179.2, 0.8000],
	"gelo1": [1032, 626, 265, 86, 336.0, 293.6, 0.8000],
	"gelo4": [1301, 626, 177, 83, 371.2, 129.6, 0.8000],
	"gelo2": [1482, 626, 235, 81, 352.0, 236.8, 0.8000],
}

var pagina := "elementos"
var sel := "fogo"
var sel_grau := 0             # 1..5: o nó que o painel mostra (0 = o próximo a aprender)
var t := 0.0
var segura := ""              # elemento cuja essência ainda está voando: mostra o grau de antes
var brota := {}               # elemento -> 1..0 (o grau que acabou de nascer)
var font: Font
var _copa := {}               # "fogo1" -> Sprite2D
var _seiva: Seiva
var _nos: Nos
var _vida: Vida
var _onda := {"t": 9.0, "p": Vector2.ZERO, "cor": Color.WHITE}
var _soma_mat: CanvasItemMaterial


func _ready() -> void:
	custom_minimum_size = TAM
	font = UiKit.bold_font()
	mouse_filter = Control.MOUSE_FILTER_PASS
	_soma_mat = CanvasItemMaterial.new()
	_soma_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if sel_grau <= 0:
		sel_grau = mini(GameData.TREE_MAX, GameData.tree_rank(sel) + 1)
	# o quadro corta os cantos do que passa da borda
	var quadro := Panel.new()
	quadro.size = TAM
	quadro.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(22)
	quadro.add_theme_stylebox_override("panel", sb)
	add_child(quadro)
	var fundo := TextureRect.new()
	fundo.texture = Art.tex("arv_fundo")
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.size = ARTE
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.add_child(fundo)
	if pagina == "elementos":
		_monta_arvore(quadro)
	else:
		fundo.modulate = Color(1.0, 0.72, 0.62)
	_vida = Vida.new()
	_vida.av = self
	_vida.material = _soma_mat
	if pagina == "despertar":
		var d := Despertar.new()
		d.av = self
		quadro.add_child(d)
	quadro.add_child(_vida)
	# moldura por cima de tudo
	var borda := Panel.new()
	borda.size = TAM
	borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb2 := StyleBoxFlat.new()
	sb2.draw_center = false
	sb2.border_color = Color("c9a54a")
	sb2.set_border_width_all(3)
	sb2.set_corner_radius_all(22)
	borda.add_theme_stylebox_override("panel", sb2)
	add_child(borda)


func _peca(n: String) -> Sprite2D:
	var s := Sprite2D.new()
	var p: Array = PECAS.get(n, [0, 0, 1, 1, 0, 0, 1])
	s.texture = Art.tex("arv_atlas")
	s.region_enabled = true
	s.region_rect = Rect2(p[0], p[1], p[2], p[3])
	s.centered = false
	s.scale = Vector2(p[6], p[6])
	return s


func _monta_arvore(quadro: Control) -> void:
	var tr_ := _peca("tronco")
	tr_.position = Vector2(PECAS["tronco"][4], PECAS["tronco"][5]) if PECAS.has("tronco") else Vector2.ZERO
	quadro.add_child(tr_)
	_seiva = Seiva.new()
	_seiva.av = self
	_seiva.material = _soma_mat
	quadro.add_child(_seiva)
	for el in PONTAS:
		for g in range(1, 6):
			var n: String = el + str(g)
			if not PECAS.has(n):
				continue
			# a peça gira e cresce em volta do ponto em que nasce no galho
			var p: Array = PECAS[n]
			var s := _peca(n)
			var eixo := _ponto(el, float(PASSOS[g - 1]))
			s.position = eixo
			s.offset = (Vector2(p[4], p[5]) - eixo) / float(p[6])
			s.visible = g <= GameData.tree_rank(el)
			quadro.add_child(s)
			_copa[n] = s
	_nos = Nos.new()
	_nos.av = self
	quadro.add_child(_nos)


func _process(delta: float) -> void:
	t += delta
	if not is_visible_in_tree():
		return
	for k in brota.keys():
		if float(brota[k]) >= 1.0:
			_nasce(k)
		brota[k] = float(brota[k]) - delta * 0.75
		if brota[k] <= 0.0:
			brota.erase(k)
			if _nos:
				_nos.queue_redraw()
	_onda.t += delta
	# vento: cada pedaço da copa balança no seu tempo; a onda de um grau novo atravessa a árvore inteira
	for n in _copa:
		var s: Sprite2D = _copa[n]
		if not s.visible:
			continue
		var el: String = n.left(-1)
		var g := int(n.right(1))
		var vento := sin(t * 1.15 + g * 0.8 + s.position.x * 0.01) * 0.6 + sin(t * 2.3 + g * 1.7) * 0.4
		var amp := 0.030 if el == "fogo" else (0.010 if el == "gelo" else 0.012)
		var cresce := 1.0
		if brota.has(el) and g == GameData.tree_rank(el):
			cresce = _mola(clampf((1.0 - float(brota[el])) * 1.5, 0.0, 1.0))
		var chega: float = _onda.t - (_onda.p as Vector2).distance_to(s.position) / 900.0
		var sac := exp(-chega * 3.2) * sin(chega * 15.0) if chega > 0.0 and chega < 2.0 else 0.0
		s.rotation = vento * amp + sac * 0.07
		s.scale = Vector2.ONE * float(PECAS[n][6]) * maxf(0.001, cresce * (1.0 + 0.09 * sac))
		var br := 1.0 + 0.30 * maxf(0.0, sac)
		if el == "fogo":
			br += 0.06 * sin(t * 3.1 + g)
		s.modulate = Color(br, br, br)


static func _mola(k: float) -> float:
	if k >= 1.0:
		return 1.0
	return 1.0 - pow(2.0, -9.0 * k) * cos(k * 13.0) if k > 0.0 else 0.0


## O grau novo: onda pela copa, faíscas na cor do elemento.
func _nasce(el: String) -> void:
	var g := GameData.tree_rank(el)
	if g <= 0 or pagina != "elementos":
		return
	_onda = {"t": 0.0, "p": _no(el, g - 1), "cor": GameData.TREE[el]["cor"]}
	_vida.estoura(_onda.p, _onda.cor, el, g)


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if e.pressed:
		set_meta("tap", e.position)
		return
	if not has_meta("tap") or (get_meta("tap") as Vector2).distance_to(e.position) > 20.0:
		return
	remove_meta("tap")
	if pagina == "despertar":
		var alvo := ""
		if e.position.distance_to(SOL) < 130.0:
			alvo = "despertar"
		for i in LUAS.size():
			if e.position.distance_to(LUAS[i]) < 80.0:
				alvo = "tranca%d" % i
		if alvo != "":
			Sfx.play("click")
			escolheu.emit(alvo)
		return
	var melhor := ""
	var qual := 0
	var d0 := 74.0
	for el in PONTAS:
		for i in 5:
			var d: float = _no(el, i).distance_to(e.position) - (18.0 if i == 4 else 0.0)
			if d < d0:
				d0 = d
				melhor = el
				qual = i + 1
	if melhor != "":
		sel = melhor
		sel_grau = qual
		Sfx.play("click")
		Sfx.play("note%d" % qual, 1.0, -10.0)
		_vida.toque(_no(melhor, qual - 1), GameData.TREE[melhor]["cor"])
		_nos.queue_redraw()
		escolheu.emit("%s:%d" % [melhor, qual])


## Grau que a tela mostra agora.
func grau(el: String) -> int:
	return GameData.tree_rank(el) - (1 if segura == el else 0)


func _ponto(el: String, k: float) -> Vector2:
	var c: Vector2 = PONTAS[el][0]
	var b: Vector2 = PONTAS[el][1]
	return RAIZ * (1 - k) * (1 - k) + c * 2.0 * (1 - k) * k + b * k * k


## Centro do nó i (0..4). Os do gelo ficam ora de um lado, ora do outro, para não se encostarem.
func _no(el: String, i: int) -> Vector2:
	var p := _ponto(el, float(PASSOS[i]))
	if el == "gelo" and i < 4:
		p += Vector2(-36.0 if i % 2 == 0 else 36.0, 0)
	return p


## Posição do nó na tela (global), para o tutorial apontar. grau de 1 a 5.
func pos_no(el: String, grau_: int) -> Vector2:
	return get_global_transform() * _no(el, clampi(grau_, 1, 5) - 1)


# ======================= seiva =======================

## Luz que corre do tronco até o último grau aprendido.
class Seiva extends Node2D:
	var av

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var at := Art.tex("fx_atlas")
		# o amuleto de Teodor no tronco respira
		var p0 := Vector2(434, 492)
		var pr := 74.0 + 9.0 * sin(av.t * 1.9)
		draw_texture_rect_region(at, Rect2(p0 - Vector2(pr, pr), Vector2(pr, pr) * 2.0), NUCLEO, Color(1, 0.70, 0.25, 0.42))
		for el in PONTAS:
			var rk: int = av.grau(el)
			if rk <= 0:
				continue
			var cor: Color = GameData.TREE[el]["cor"]
			var ate := float(PASSOS[rk - 1])
			if av.brota.has(el):
				var antes := float(PASSOS[rk - 2]) if rk > 1 else 0.0
				ate = lerpf(antes, ate, clampf((1.0 - float(av.brota[el])) * 3.0, 0.0, 1.0))
			var pts := PackedVector2Array()
			for i in 21:
				pts.append(av._ponto(el, ate * i / 20.0))
			var pulsa := 0.8 + 0.2 * sin(av.t * 2.0)
			draw_polyline(pts, Color(cor, 0.16 * pulsa), 24.0, true)
			draw_polyline(pts, Color(cor, 0.55 * pulsa), 6.0, true)
			# três gotas de luz por galho, mais rápidas quanto mais ele cresceu
			for i in 3:
				var k := fmod(av.t * (0.22 + 0.03 * rk) + i / 3.0, 1.0)
				var p: Vector2 = av._ponto(el, k * ate)
				var r := 20.0 * sin(PI * minf(1.0, k * 1.1 + 0.05))
				draw_texture_rect_region(at, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), NUCLEO, Color(cor.lightened(0.55), 0.95))


# ======================= nós =======================

## Os quinze medalhões. Só redesenha quando alguma coisa muda.
class Nos extends Node2D:
	var av

	func _draw() -> void:
		for el in PONTAS:
			var rk: int = av.grau(el)
			var cor: Color = GameData.TREE[el]["cor"]
			for i in 5:
				var p: Vector2 = av._no(el, i)
				var r := 27.0 if i < 4 else 40.0
				var tem: bool = i < rk
				var prox: bool = i == rk
				var alvo: bool = av.sel == el and av.sel_grau == i + 1
				draw_circle(p + Vector2(0, 5), r + 6, Color(0, 0, 0, 0.38), true, -1.0, true)
				if alvo:
					draw_circle(p, r + 11, Color("fff3c4"), true, -1.0, true)
				# aro: aceso, à espera (tracejado) ou de pedra
				if tem:
					draw_circle(p, r + 6, cor.lightened(0.25), true, -1.0, true)
					draw_circle(p, r + 1, cor.darkened(0.62), true, -1.0, true)
				elif prox:
					draw_circle(p, r + 6, Color("2a3054"), true, -1.0, true)
					for k in 10:
						draw_arc(p, r + 3.5, TAU * k / 10.0, TAU * (k + 0.58) / 10.0, 6, cor.lightened(0.15), 5.0, true)
					draw_circle(p, r - 1, Color("1c2342"), true, -1.0, true)
				else:
					draw_circle(p, r + 5, Color("5c6184"), true, -1.0, true)
					draw_circle(p, r + 1, Color("262c4c"), true, -1.0, true)
				var ic := "it_" + str(GameData.ESSENCIA[el])
				if tem:
					Art.draw(self, ic, p, r * 1.75)
				elif prox:
					Art.draw(self, ic, p, r * 1.6, Color(0.80, 0.80, 0.88, 0.85))
				else:
					Art.draw(self, "ui_cadeado", p, r * 1.15, Color(0.74, 0.76, 0.90, 0.9))
				# o número do grau, numa plaquinha
				var np := p + Vector2(r * 0.80, r * 0.74)
				draw_circle(np, 14, Color("141832"), true, -1.0, true)
				draw_circle(np, 12, (cor.darkened(0.15) if tem else Color("3d4468")), true, -1.0, true)
				var tx := str(i + 1)
				var w: float = av.font.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
				draw_string(av.font, np + Vector2(-w * 0.5, 6.5), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		for el in PONTAS:
			var nome := tr(str(GameData.TREE[el]["name"]))
			var cor: Color = GameData.TREE[el]["cor"]
			var fs := 27
			var w: float = av.font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			# o nome mora ao pé do galho, onde a copa não o cobre
			var pos: Vector2 = {"fogo": Vector2(176, 476), "gelo": Vector2(566, 82), "raio": Vector2(692, 476)}[el] - Vector2(w * 0.5, 0)
			draw_string_outline(av.font, pos, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(0.05, 0.06, 0.16, 0.92))
			draw_string(av.font, pos, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor.lightened(0.35))


# ======================= vida =======================

## Tudo que se mexe em volta da árvore, num lote só (soma): brilho dos nós, fagulhas, neve, descargas,
## vaga-lumes e a explosão de um grau novo.
class Vida extends Node2D:
	var av
	var _p: Array = []            # [pos, vel, idade, vida, tamanho, cor, peso]
	var _raio_t := 0.0
	var _raio: Array = []         # [pontos, idade]
	var _anel: Array = []         # [pos, cor, idade, alcance]

	func _process(d: float) -> void:
		if av.pagina == "elementos":
			_nasce_ambiente(d)
		for i in range(_p.size() - 1, -1, -1):
			var q: Array = _p[i]
			q[2] += d
			if q[2] >= q[3]:
				_p.remove_at(i)
				continue
			q[1].y += q[6] * d
			q[1] *= exp(-1.1 * d)
			q[0] += (q[1] + Vector2(sin(av.t * 2.2 + q[4] * 9.0) * 14.0, 0)) * d
		for i in range(_raio.size() - 1, -1, -1):
			_raio[i][1] += d
			if _raio[i][1] > 0.22:
				_raio.remove_at(i)
		for i in range(_anel.size() - 1, -1, -1):
			_anel[i][2] += d
			if _anel[i][2] > 0.9:
				_anel.remove_at(i)
		queue_redraw()

	func _joga(p: Vector2, v: Vector2, vida: float, tam: float, c: Color, peso := 0.0) -> void:
		if _p.size() < 130:
			_p.append([p, v, 0.0, vida, tam, c, peso])

	func _nasce_ambiente(d: float) -> void:
		var m := GameData.fx_mult()
		var f: int = av.grau("fogo")
		if f > 0 and randf() < d * (1.6 + 2.2 * f) * m:
			var p: Vector2 = av._ponto("fogo", randf_range(0.2, float(PASSOS[f - 1]))) + Vector2(randf_range(-40, 40), randf_range(-24, 14))
			_joga(p, Vector2(randf_range(-14, 26), randf_range(-70, -30)), randf_range(1.0, 2.0), randf_range(3, 7), Color(1.0, randf_range(0.45, 0.75), 0.2), -26.0)
		var g: int = av.grau("gelo")
		if g > 0 and randf() < d * (1.4 + 1.8 * g) * m:
			var p: Vector2 = av._ponto("gelo", float(PASSOS[randi() % g])) + Vector2(randf_range(-100, 100), 10)
			_joga(p, Vector2(randf_range(-10, 10), randf_range(16, 34)), randf_range(1.6, 2.8), randf_range(3, 6), Color(0.80, 0.94, 1.0, 0.9), 6.0)
		var r: int = av.grau("raio")
		_raio_t -= d
		if r > 0 and _raio_t <= 0.0:
			_raio_t = randf_range(0.5, 2.6) / (0.5 + 0.35 * r)
			# a descarga salta de um cristal para outro, por fora do galho
			var a := randf_range(0.2, float(PASSOS[r - 1]))
			var b := clampf(a + (0.16 if randf() < 0.5 else -0.16), 0.12, 1.0)
			var pa: Vector2 = av._ponto("raio", a) + Vector2(randf_range(-34, 34), randf_range(-34, 20))
			var pb: Vector2 = av._ponto("raio", b) + Vector2(randf_range(-34, 34), randf_range(-34, 20))
			var pts := PackedVector2Array([pa])
			for i in range(1, 7):
				pts.append(pa.lerp(pb, i / 7.0) + (pb - pa).orthogonal().normalized() * randf_range(-13, 13))
			pts.append(pb)
			_raio.append([pts, 0.0])
			for i in 3:
				_joga(pb, Vector2.from_angle(randf() * TAU) * randf_range(40, 120), 0.4, randf_range(3, 6), Color(1, 0.92, 0.5), 60.0)

	func toque(p: Vector2, c: Color) -> void:
		_anel.append([p, c, 0.0, 74.0])

	func estoura(p: Vector2, c: Color, el: String, g: int) -> void:
		_anel.append([p, c, 0.0, 330.0])
		_anel.append([p, Color.WHITE, -0.10, 210.0])
		for i in int((26 + 8 * g) * clampf(GameData.fx_mult(), 0.4, 1.4)):
			var d := Vector2.from_angle(randf() * TAU)
			_joga(p + d * 20.0, d * randf_range(120, 520), randf_range(0.6, 1.5), randf_range(5, 13), c.lightened(randf_range(0.0, 0.5)), -30.0 if el == "fogo" else 110.0)
		if el == "raio":
			for i in 5:
				var d := Vector2.from_angle(TAU * i / 5.0 + 0.4)
				var pts := PackedVector2Array([p])
				for k in range(1, 7):
					pts.append(p + d * 26.0 * k + d.orthogonal() * randf_range(-16, 16))
				_raio.append([pts, -0.08 * i])

	func _bola(p: Vector2, r: float, c: Color) -> void:
		draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), NUCLEO, c)

	func _draw() -> void:
		var at := Art.tex("fx_atlas")
		if av.pagina == "elementos":
			var livre := GameData.tree_free() > 0
			for el in PONTAS:
				var rk: int = av.grau(el)
				var cor: Color = GameData.TREE[el]["cor"]
				for i in rk:
					var p: Vector2 = av._no(el, i)
					_bola(p, (58.0 if i < 4 else 96.0) + 4.0 * sin(av.t * 2.1 + i), Color(cor, 0.26))
				if rk < 5 and livre:
					# o próximo grau chama: brilho que respira e um anel que se abre
					var p: Vector2 = av._no(el, rk)
					var r := 30.0 if rk < 4 else 44.0
					var k := fmod(av.t * 0.7, 1.0)
					_bola(p, r * 2.1, Color(cor, 0.22 + 0.16 * sin(av.t * 3.0)))
					draw_arc(p, r + 6.0 + 24.0 * k, 0, TAU, 36, Color(cor, (1.0 - k) * 0.9), 4.0, true)
			# vaga-lumes no capim
			for i in 9:
				var p := Vector2(90.0 + i * 86.0 + 40.0 * sin(av.t * 0.31 + i * 2.1), 540.0 + 34.0 * sin(av.t * 0.47 + i * 1.3) - 30.0 * (i % 3))
				var a := pow(0.5 + 0.5 * sin(av.t * 1.4 + i * 1.9), 3.0)
				_bola(p, 13.0, Color(0.80, 1.0, 0.45, 0.75 * a))
				_bola(p, 4.0, Color(1.0, 1.0, 0.85, a))
		for q in _p:
			var f: float = q[2] / q[3]
			_bola(q[0], q[4] * (1.0 - 0.4 * f), Color(q[5], (q[5] as Color).a * sin(PI * minf(1.0, f * 0.85 + 0.15))))
		for l in _raio:
			if l[1] < 0.0:
				continue
			var a: float = 1.0 - l[1] / 0.22
			draw_polyline(l[0], Color(1.0, 0.80, 0.25, 0.35 * a), 13.0, true)
			draw_polyline(l[0], Color(1.0, 0.97, 0.80, a), 3.5, true)
		for q in _anel:
			if q[2] < 0.0:
				continue
			var f: float = q[2] / 0.9
			var k: float = 1.0 - pow(1.0 - f, 3.0)
			draw_arc(q[0], 24.0 + float(q[3]) * k, 0, TAU, 56, Color(q[1], (1.0 - f) * 0.85), lerpf(16.0, 2.0, k), true)
			_bola(q[0], 60.0 + float(q[3]) * 0.9 * k, Color(q[1], 0.55 * (1.0 - f)))


# ======================= página do Despertar =======================

class Despertar extends Node2D:
	var av

	func _process(_d: float) -> void:
		queue_redraw()

	func _luz(p: Vector2, r: float, c: Color) -> void:
		draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), NUCLEO, c)

	func _draw() -> void:
		var t: float = av.t
		var tem := GameData.awake.has("despertar")
		var pode := GameData.awake_free() > 0 and not tem
		var vivo := 1.0 if tem else (0.75 if pode else 0.25)
		_luz(SOL, 420.0 + 16.0 * sin(t * 1.3), Color(1.0, 0.50, 0.16, 0.50 * vivo))
		# raios em duas voltas, uma contra a outra
		for v in 2:
			for i in 12:
				var a := TAU * i / 12.0 + t * (0.10 if v == 0 else -0.07) + v * 0.13
				var l := (330.0 if i % 2 == 0 else 250.0) * lerpf(0.7, 1.0, vivo) * (1.0 + 0.05 * sin(t * 1.7 + i * 1.3))
				var d := Vector2.from_angle(a)
				var n := d.orthogonal()
				draw_polygon(PackedVector2Array([SOL + d * 96 + n * 20, SOL + d * l, SOL + d * 96 - n * 20]), PackedColorArray([Color(1.0, 0.80, 0.36, 0.34 * vivo), Color(1.0, 0.6, 0.2, 0.0), Color(1.0, 0.80, 0.36, 0.34 * vivo)]))
		# caminhos até os próximos, com uma luz que tenta chegar e se apaga
		for i in LUAS.size():
			var p: Vector2 = LUAS[i]
			var nrm := (p - SOL).normalized().orthogonal() * (30.0 if i % 2 == 0 else -30.0)
			for k in 11:
				if k > 3 and k < 10:
					var f := k / 11.0
					draw_circle(SOL.lerp(p, f) + nrm * sin(f * PI), 4.0, Color(0.95, 0.80, 0.55, 0.45), true, -1.0, true)
			if tem:
				var f := fmod(t * 0.28 + i * 0.25, 1.0)
				_luz(SOL.lerp(p, 0.3 + 0.45 * f) + nrm * sin((0.3 + 0.45 * f) * PI), 20.0, Color(1.0, 0.86, 0.5, sin(f * PI)))
		# penas de luz subindo em volta
		for i in int(18 * vivo):
			var f := fmod(t * (0.10 + 0.03 * (i % 3)) + i * 0.137, 1.0)
			var p := SOL + Vector2(cos(i * 2.4 + t * 0.25) * (130.0 + 13.0 * (i % 7)), 250.0 - 470.0 * f)
			_luz(p, 6.0 + 3.0 * (i % 3), Color(1.0, 0.84, 0.46, 0.85 * sin(f * PI)))
		if pode:
			var k := fmod(t * 0.7, 1.0)
			draw_arc(SOL, 116 + 44 * k, 0, TAU, 64, Color(1, 0.85, 0.4, 1.0 - k), 7.0, true)
		draw_circle(SOL + Vector2(0, 7), 116, Color(0, 0, 0, 0.35), true, -1.0, true)
		draw_circle(SOL, 114, Color("ffd66a") if tem or pode else Color("6a6070"), true, -1.0, true)
		draw_circle(SOL, 102, Color("5a2a10") if tem or pode else Color("272234"), true, -1.0, true)
		_luz(SOL, 104, Color(1.0, 0.55, 0.15, 0.7 * vivo))
		Art.draw(self, "ui_despertar", SOL + Vector2(0, -4 + 3.0 * sin(t * 2.0) * vivo), 180.0 + 5.0 * sin(t * 2.0) * vivo, Color.WHITE if tem or pode else Color(0.35, 0.33, 0.42))
		if not tem and not pode:
			Art.draw(self, "ui_cadeado", SOL + Vector2(0, 30), 84.0)
		_nome(SOL + Vector2(0, 164), tr("Despertar"), 30, Color("ffe7a0"))
		for i in LUAS.size():
			var p: Vector2 = LUAS[i] + Vector2(0, 4.0 * sin(t * 0.9 + i * 1.6))
			draw_circle(p + Vector2(0, 6), 60, Color(0, 0, 0, 0.35), true, -1.0, true)
			draw_circle(p, 58, Color("7a6f92"), true, -1.0, true)
			draw_circle(p, 50, Color("2a2340"), true, -1.0, true)
			Art.draw(self, "ui_cadeado", p, 58.0, Color(0.84, 0.80, 0.92))
			_nome(LUAS[i] + Vector2(0, 94), tr("Fase %d") % int(GameData.AWAKE[i + 1]["at"]), 22, Color(0.88, 0.84, 0.96))

	func _nome(p: Vector2, s: String, fs: int, c: Color) -> void:
		var w: float = av.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(av.font, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(0.08, 0.04, 0.10, 0.92))
		draw_string(av.font, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
