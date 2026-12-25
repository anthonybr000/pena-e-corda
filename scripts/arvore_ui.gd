extends Control
## A árvore de habilidades desenhada: um tronco, quatro galhos (fogo, gelo, veneno e raio) e quatro graus em
## cada um. Grau aprendido acende o galho e faz nascer folhas da cor do elemento. A segunda página é a
## árvore do Despertar: um sol no centro e os próximos ícones trancados (1 ponto a cada 100 fases).

const Art = preload("res://scripts/art.gd")
const UiKit = preload("res://scripts/ui_kit.gd")

signal escolheu(id: String)

const TAM := Vector2(868, 690)
const RAIZ := Vector2(434, 452)
const PONTAS := {"fogo": [Vector2(250, 420), Vector2(104, 214)], "gelo": [Vector2(372, 300), Vector2(316, 112)], "veneno": [Vector2(496, 300), Vector2(552, 112)], "raio": [Vector2(618, 420), Vector2(764, 214)]}
const PASSOS := [0.34, 0.56, 0.78, 1.0]
const SOL := Vector2(434, 300)
const LUAS := [Vector2(150, 170), Vector2(718, 170), Vector2(150, 500), Vector2(718, 500)]

var pagina := "elementos"
var sel := "fogo"
var t := 0.0
var brota := {}              # elemento -> 1..0 (o grau que acabou de nascer)
var font: Font
var _folhas := {}


func _ready() -> void:
	custom_minimum_size = TAM
	font = UiKit.bold_font()
	mouse_filter = Control.MOUSE_FILTER_PASS
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for el in PONTAS:
		var l := []
		for i in 44:
			# as folhas moram na metade de fora do galho; as primeiras nascem mais perto do tronco
			var k := lerpf(0.30, 1.04, i / 43.0)
			l.append([k, r.randf_range(-1.0, 1.0), r.randf_range(0.7, 1.25), r.randf() * TAU, r.randf_range(26, 66)])
		_folhas[el] = l


func _process(delta: float) -> void:
	t += delta
	for k in brota.keys():
		brota[k] = float(brota[k]) - delta * 1.1
		if brota[k] <= 0.0:
			brota.erase(k)
	queue_redraw()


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
	var d0 := 90.0
	for el in PONTAS:
		for k in 14:
			var d: float = _ponto(el, 0.3 + 0.7 * k / 13.0).distance_to(e.position)
			if d < d0:
				d0 = d
				melhor = el
	if melhor != "":
		sel = melhor
		Sfx.play("click")
		escolheu.emit(melhor)


func _ponto(el: String, k: float) -> Vector2:
	var c: Vector2 = PONTAS[el][0]
	var b: Vector2 = PONTAS[el][1]
	return RAIZ * (1 - k) * (1 - k) + c * 2.0 * (1 - k) * k + b * k * k


func _normal(el: String, k: float) -> Vector2:
	return (_ponto(el, minf(1.0, k + 0.02)) - _ponto(el, maxf(0.0, k - 0.02))).normalized().orthogonal()


func _draw() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("141a33") if pagina == "elementos" else Color("1d1530")
	sb.border_color = Color("c9a54a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	draw_style_box(sb, Rect2(Vector2.ZERO, TAM))
	# céu: brilho no meio e estrelas que piscam
	_luz(Vector2(434, 300), 460.0, Color(0.32, 0.42, 0.85, 0.35) if pagina == "elementos" else Color(1.0, 0.62, 0.2, 0.32))
	for i in 34:
		var p := Vector2(fmod(i * 173.0 + 40.0, 820.0) + 24.0, fmod(i * 97.0 + 30.0, 560.0) + 24.0)
		draw_circle(p, 1.4 + 1.2 * float(i % 3), Color(0.85, 0.9, 1.0, 0.18 + 0.28 * (0.5 + 0.5 * sin(t * (1.0 + i % 4 * 0.4) + i))))
	if pagina == "elementos":
		_elementos()
	else:
		_despertar()


func _luz(p: Vector2, r: float, c: Color) -> void:
	draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(896, 128, 128, 128), c)


## Faixa que afina de a até b seguindo os pontos.
func _faixa(pts: Array, w0: float, w1: float, cor: Color) -> void:
	for i in pts.size() - 1:
		var f := float(i) / (pts.size() - 1)
		draw_line(pts[i], pts[i + 1], cor, lerpf(w0, w1, f), true)
		draw_circle(pts[i + 1], lerpf(w0, w1, f) * 0.5, cor)


func _elementos() -> void:
	var casca := Color("5a3d2c")
	var casca2 := Color("7d5a3e")
	# chão e raízes
	draw_set_transform(Vector2(434, 640), 0.0, Vector2(1, 0.2))
	draw_circle(Vector2.ZERO, 250, Color(0.10, 0.16, 0.20, 0.9))
	draw_circle(Vector2(0, -20), 200, Color(0.16, 0.28, 0.26, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for q in [-1.0, 1.0]:
		_faixa([Vector2(434 + q * 14, 586), Vector2(434 + q * 54, 618), Vector2(434 + q * 110, 634), Vector2(434 + q * 156, 640)], 34, 6, casca)
	_faixa([Vector2(434, 640), Vector2(428, 580), Vector2(440, 510), RAIZ], 78, 50, casca)
	_faixa([Vector2(420, 632), Vector2(416, 575), Vector2(428, 510), RAIZ + Vector2(-8, 6)], 20, 12, casca2)
	# o amuleto de Teodor gravado no tronco
	_luz(Vector2(434, 548), 60.0 + 6.0 * sin(t * 2.0), Color(1, 0.75, 0.3, 0.5))
	Art.draw(self, "ui_solar", Vector2(434, 548), 56.0)
	for el in PONTAS:
		var rk := GameData.tree_rank(el)
		var cor: Color = GameData.TREE[el]["cor"]
		var pts := []
		for i in 25:
			pts.append(_ponto(el, i / 24.0))
		_faixa(pts, 40, 11, casca)
		var pts2 := []
		for i in 25:
			pts2.append(_ponto(el, i / 24.0) + _normal(el, i / 24.0) * lerpf(-9, -2, i / 24.0))
		_faixa(pts2, 11, 3, casca2)
		# seiva: o galho acende até o último grau aprendido
		if rk > 0:
			var ate := float(PASSOS[rk - 1])
			var vivo := []
			for i in 25:
				vivo.append(_ponto(el, ate * i / 24.0))
			_faixa(vivo, 15, 8, Color(cor, 0.35))
			_faixa(vivo, 6, 4, cor.lightened(0.35))
			for i in 3:
				var k := fmod(t * 0.35 + i / 3.0, 1.0) * ate
				_luz(_ponto(el, k), 26.0, Color(cor.lightened(0.5), 0.9))
		# folhas: 11 por grau
		var n_f := rk * 11
		for i in n_f:
			var f: Array = _folhas[el][i]
			var nasce := 1.0
			if brota.has(el) and i >= n_f - 11:
				nasce = clampf((1.0 - float(brota[el])) * 2.0 - (i - n_f + 11) * 0.08, 0.0, 1.0)
			var c := _ponto(el, float(f[0])) + _normal(el, float(f[0])) * float(f[1]) * float(f[4])
			var ang: float = float(f[3]) + 0.12 * sin(t * 1.3 + float(f[3]) * 3.0)
			var s: float = 15.0 * float(f[2]) * nasce
			draw_set_transform(c, ang, Vector2(1.0, 0.55))
			draw_circle(Vector2.ZERO, s, cor.darkened(0.35 - 0.2 * float(i % 3) * 0.5))
			draw_circle(Vector2(-s * 0.2, -s * 0.25), s * 0.55, cor.lightened(0.25))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for el in PONTAS:
		_nos(el)


func _nos(el: String) -> void:
	var rk := GameData.tree_rank(el)
	var cor: Color = GameData.TREE[el]["cor"]
	for i in 4:
		var p := _ponto(el, PASSOS[i])
		var r := 27.0 if i < 3 else 52.0
		var tem := i < rk
		var prox := i == rk
		if tem:
			_luz(p, r * 2.1, Color(cor, 0.65 + 0.15 * sin(t * 2.4 + i)))
		if prox and GameData.tree_free() > 0:
			var k := fmod(t * 0.8, 1.0)
			draw_arc(p, r + 4 + 20 * k, 0, TAU, 40, Color(cor, 1.0 - k), 4.0, true)
		draw_circle(p + Vector2(0, 4), r + 4, Color(0, 0, 0, 0.45))
		draw_circle(p, r + 4, cor if tem else (cor.darkened(0.25) if prox else Color("4a4e66")))
		draw_circle(p, r, cor.darkened(0.55) if tem else Color("20263f"))
		var ic := "it_" + str(GameData.ESSENCIA[el])
		Art.draw(self, ic, p, r * 1.75, Color.WHITE if tem else (Color(0.75, 0.75, 0.8, 0.8) if prox else Color(0.4, 0.42, 0.5, 0.7)))
		if i == 3 and sel == el:
			draw_arc(p, r + 12, 0, TAU, 48, Color("ffe7a0"), 5.0, true)
	var ponta: Vector2 = PONTAS[el][1]
	var nome := tr(str(GameData.TREE[el]["name"]))
	var fs := 25
	var w := font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := ponta + Vector2(-w * 0.5, -66)
	pos.x = clampf(pos.x, 12.0, TAM.x - w - 12.0)
	draw_string_outline(font, pos, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.05, 0.05, 0.1, 0.9))
	draw_string(font, pos, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, cor.lightened(0.3))


func _despertar() -> void:
	var tem := GameData.awake.has("despertar")
	var pode := GameData.awake_free() > 0 and not tem
	# raios que giram devagar atrás do sol
	for i in 16:
		var a := TAU * i / 16.0 + t * 0.12
		var l := (300.0 if i % 2 == 0 else 230.0) * (1.0 if tem else 0.72)
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([SOL + d * 90 + n * 16, SOL + d * l, SOL + d * 90 - n * 16]), Color(1.0, 0.72, 0.25, 0.20 if tem else 0.07))
	for i in LUAS.size():
		var p: Vector2 = LUAS[i]
		var pts := []
		for k in 13:
			var f := k / 12.0
			pts.append(SOL.lerp(p, f) + (p - SOL).normalized().orthogonal() * sin(f * PI) * (26.0 if i % 2 == 0 else -26.0))
		for k in 12:
			if k % 2 == 0:
				draw_line(pts[k], pts[k + 1], Color(0.75, 0.62, 0.4, 0.45), 4.0, true)
	_luz(SOL, 250.0 + (14.0 * sin(t * 2.0) if tem or pode else 0.0), Color(1, 0.66, 0.2, 0.85 if tem else (0.6 if pode else 0.25)))
	if pode:
		var k := fmod(t * 0.7, 1.0)
		draw_arc(SOL, 112 + 40 * k, 0, TAU, 64, Color(1, 0.85, 0.4, 1.0 - k), 6.0, true)
	draw_circle(SOL + Vector2(0, 6), 112, Color(0, 0, 0, 0.4))
	draw_circle(SOL, 112, Color("f0b93a") if tem or pode else Color("6a6070"))
	draw_circle(SOL, 100, Color("4a2410") if tem or pode else Color("272234"))
	Art.draw(self, "ui_despertar", SOL + Vector2(0, -4), 176.0, Color.WHITE if tem or pode else Color(0.35, 0.33, 0.42))
	if not tem and not pode:
		Art.draw(self, "ui_cadeado", SOL + Vector2(0, 30), 84.0)
	_nome(SOL + Vector2(0, 158), tr("Despertar"), 30, Color("ffe7a0"))
	for i in LUAS.size():
		var p: Vector2 = LUAS[i]
		draw_circle(p + Vector2(0, 5), 62, Color(0, 0, 0, 0.4))
		draw_circle(p, 62, Color("5a5468"))
		draw_circle(p, 54, Color("241f33"))
		Art.draw(self, "ui_cadeado", p, 62.0, Color(0.8, 0.78, 0.86))
		_nome(p + Vector2(0, 96), tr("Fase %d") % int(GameData.AWAKE[i + 1]["at"]), 21, Color(0.8, 0.78, 0.88))


func _nome(p: Vector2, s: String, fs: int, c: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(font, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.05, 0.03, 0.08, 0.9))
	draw_string(font, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
