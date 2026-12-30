extends RefCounted
## Peças de interface da guilda: botão do herói (retrato, dois círculos de poder e males) e etiquetas.

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const Guilda = preload("res://scripts/guilda.gd")


class BotaoHeroi extends Control:
	signal tocou
	var id := "kaia"
	var meter := 0.0
	var visto := 0.0
	var veneno := 0
	var ferido := 0
	var travado := 0
	var mira := false
	var provoca := 0
	var fila := false
	var t := 0.0
	var aperta := 0.0
	var pulo := 0.0
	var font: Font

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_STOP

	func pronto() -> bool:
		return meter >= 0.995 and travado <= 0

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			aperta = 1.0
			tocou.emit()
			accept_event()

	func _process(d: float) -> void:
		t += d
		aperta = move_toward(aperta, 0.0, d * 5.0)
		pulo = move_toward(pulo, 0.0, d * 3.0)
		visto = lerpf(visto, meter, minf(1.0, d * 9.0))
		queue_redraw()

	func _draw() -> void:
		var h: Dictionary = Guilda.HEROIS[id]
		var cor: Color = h["cor"]
		var ok := pronto()
		var c := Vector2(74, size.y * 0.5)
		var k := 1.0 - 0.06 * aperta + 0.12 * pulo + (0.025 * sin(t * 6.0) if ok else 0.0)
		# placa
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(cor.darkened(0.72), 0.96)
		sb.border_color = Color("ffe08a") if ok else (Color("ff5a4a") if mira else cor.darkened(0.25))
		sb.set_border_width_all(4 if ok or mira else 3)
		sb.set_corner_radius_all(26)
		if ok:
			sb.shadow_color = Color(1, 0.8, 0.3, 0.30 + 0.18 * sin(t * 6.0))
			sb.shadow_size = 14
		draw_style_box(sb, Rect2(Vector2(2, 6), size - Vector2(4, 12)))
		var r := 56.0 * k
		draw_circle(c, r, cor.darkened(0.35))
		draw_circle(c, r - 4, cor.lightened(0.30))
		var im := Art.tex("gr_" + id)
		if im:
			var pts := PackedVector2Array()
			var uv := PackedVector2Array()
			for i in 40:
				var v := Vector2.from_angle(TAU * i / 40.0)
				pts.append(c + v * (r - 4))
				uv.append(Vector2(0.5, 0.5) + v * 0.48)
			draw_colored_polygon(pts, Color(0.45, 0.45, 0.5) if travado > 0 or ferido > 0 else Color.WHITE, uv, im)
		# dois círculos: o de dentro enche primeiro, o de fora depois
		for i in 2:
			var rr := r + 5.0 + 10.0 * i
			draw_arc(c, rr, 0, TAU, 48, Color(0, 0, 0, 0.55), 9.0, true)
			var v := clampf(visto - i, 0.0, 1.0)
			if v > 0.005:
				var cheio := v >= 0.985
				draw_arc(c, rr, -PI / 2, -PI / 2 + TAU * v, 48, (Color("ffe08a") if i == 0 else Color("fff6d0")) if cheio else cor.lightened(0.25), 7.0, true)
		# texto
		var x := 158.0
		var w := size.x - x - 8.0
		_txt(Vector2(x, 42), str(h["nome"]), 25, Color("fff4dc"), w)
		var linhas := []
		if travado > 0:
			linhas = ["Travado: %d" % travado]
		elif meter >= 1.99:
			linhas = _quebra(str(h["p2"][0]), 19, w)
		elif meter >= 0.995:
			linhas = _quebra(str(h["p1"][0]), 19, w)
		else:
			linhas = [str(Guilda.PAPEL[h["papel"]]["nome"])]
		var cc: Color = Color("ff9a8a") if travado > 0 else (Color("ffe08a") if ok else Guilda.PAPEL[h["papel"]]["cor"])
		for i in linhas.size():
			_txt(Vector2(x, 70 + 23 * i), tr(linhas[i]), 19, cc, w)
		# males
		var px := x + 14.0
		for m in [["ic_veneno", veneno, Color("c8ff8a")], ["ui_saude", ferido, Color("ffb0a0")], ["ui_espada", 1 if mira else 0, Color("ff8a7a")], ["eq_torre", provoca, Color("bcd8ff")]]:
			if int(m[1]) > 0:
				Art.draw(self, str(m[0]), Vector2(px, size.y - 36), 34)
				if m[0] != "ui_espada":
					_txt(Vector2(px + 14, size.y - 28), str(m[1]), 18, m[2], 30)
				px += 46.0

	func _quebra(s: String, tam: int, w: float) -> Array:
		s = tr(s)
		if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= w:
			return [s]
		var p := s.rfind(" ")
		var q := s.find(" ", s.length() / 3)
		if q > 0:
			p = q
		return [s.substr(0, p), s.substr(p + 1)] if p > 0 else [s]

	func _txt(p: Vector2, s: String, tam: int, cor: Color, w: float) -> void:
		var larg := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		if larg > w:
			tam = int(tam * w / larg)
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.05, 0.03, 0.02, 0.9))
		draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


## Retrato redondo do herói (parado), com o anel da cor dele.
class Retrato extends Control:
	var id := "kaia"
	var apagado := false
	var marcado := false

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		var c := size * 0.5
		var cor: Color = Guilda.HEROIS[id]["cor"]
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.35))
		draw_circle(c, r, Color("ffe08a") if marcado else cor.darkened(0.3))
		draw_circle(c, r - (6 if marcado else 4), cor.lightened(0.3))
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in 40:
			var v := Vector2.from_angle(TAU * i / 40.0)
			pts.append(c + v * (r - 5))
			uv.append(Vector2(0.5, 0.5) + v * 0.48)
		draw_colored_polygon(pts, Color(0.42, 0.42, 0.48) if apagado else Color.WHITE, uv, Art.tex("gr_" + id))


static func retrato(id: String, d: float, apagado := false) -> Retrato:
	var r := Retrato.new()
	r.id = id
	r.apagado = apagado
	r.custom_minimum_size = Vector2(d, d)
	r.size = Vector2(d, d)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func etiqueta(papel: String, tam := 16) -> Label:
	return UiKit.label(str(Guilda.PAPEL[papel]["nome"]), tam, Guilda.PAPEL[papel]["cor"], 5, HORIZONTAL_ALIGNMENT_LEFT, true)


## Ícone de material + número.
static func item(k: String, txt: String, falta := false, lado := 46.0) -> HBoxContainer:
	var h := UiKit.hbox(4, false)
	var im := Art.rect(str(Guilda.MAT[k][1]), Vector2(lado, lado))
	im.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(im)
	h.add_child(UiKit.label(txt, 20, Color("ff9a8a") if falta else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	return h
