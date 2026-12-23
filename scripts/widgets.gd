extends RefCounted
## Fábrica de pequenos widgets desenhados (barras, ícones, chips, retratos, botão de habilidade).

const Piece = preload("res://scripts/piece.gd")
const Actor = preload("res://scripts/actor.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")

# ícones especiais (além das peças 0-6 e dos materiais)
const IC_ICE := 99
const IC_ACORN := 98
const IC_SWORD := 97
const IC_STAR := 96
const IC_MOVES := 95
const IC_HEART := 94
const IC_SKULL := 93
const IC_LOCK := 92
const IC_SCROLL := 91


static func _text(ci: CanvasItem, font: Font, pos: Vector2, txt: String, fsz: int, col: Color, outline := 5, outline_col := Color(0.08, 0.05, 0.02, 0.85)) -> void:
	if outline > 0:
		ci.draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outline, outline_col)
	ci.draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)


static func _text_c(ci: CanvasItem, font: Font, center: Vector2, txt: String, fsz: int, col: Color, outline := 5) -> void:
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	_text(ci, font, Vector2(center.x - w * 0.5, center.y + fsz * 0.34), txt, fsz, col, outline)


static func star_points(c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 10:
		var rr := s if k % 2 == 0 else s * 0.47
		var a := -PI / 2.0 + TAU * k / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


## Estrela com contorno escuro e brilho (usada no mapa, chips e resultado).
static func draw_star(ci: CanvasItem, c: Vector2, s: float, on: bool) -> void:
	var pts := star_points(c, s)
	var sh := star_points(c + Vector2(0, s * 0.12), s * 1.12)
	ci.draw_colored_polygon(sh, Color(0.12, 0.07, 0.02, 0.85) if on else Color(0, 0, 0, 0.45))
	ci.draw_colored_polygon(pts, Color("f2c94c") if on else Color(0.28, 0.25, 0.2, 0.95))
	if on:
		ci.draw_colored_polygon(star_points(c + Vector2(-s * 0.08, -s * 0.1), s * 0.5), Color(1, 0.95, 0.7, 0.55))


class Bar extends Control:
	var max_v := 100.0
	var value := 100.0
	var shown := 100.0
	var ghost := 100.0
	var fill := Color("e5484d")
	var shield := 0.0
	var show_text := true
	var flash := 0.0
	var font: Font
	var low_warn := 0.0   # pulsa em vermelho abaixo desta fração (0 = desligado)
	var t := 0.0

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(v: float, instant := false) -> void:
		if v < value:
			flash = 1.0
		value = clampf(v, 0.0, max_v)
		if instant:
			shown = value
			ghost = value

	func _process(delta: float) -> void:
		t += delta
		shown = lerpf(shown, value, 1.0 - exp(-10.0 * delta))
		if ghost > shown:
			ghost = move_toward(ghost, shown, max_v * 0.5 * delta)
		else:
			ghost = shown
		flash = maxf(0.0, flash - delta * 3.0)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var rad := int(size.y * 0.5)
		var low := low_warn > 0.0 and value / maxf(max_v, 1.0) <= low_warn and value > 0.0
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.09, 0.06, 0.035, 0.92)
		bg.border_color = Color("e2c072") if not low else Color(1.0, 0.45 + 0.3 * sin(t * 8.0), 0.35)
		bg.set_border_width_all(3)
		bg.set_corner_radius_all(rad)
		bg.anti_aliasing = true
		bg.shadow_color = Color(0, 0, 0, 0.45)
		bg.shadow_size = 3
		bg.shadow_offset = Vector2(0, 3)
		draw_style_box(bg, r)
		var inner := r.grow(-5)
		var fr := StyleBoxFlat.new()
		fr.set_corner_radius_all(int(inner.size.y * 0.5))
		fr.anti_aliasing = true
		if ghost > shown + 0.1:
			fr.bg_color = Color(1, 0.95, 0.8, 0.85)
			draw_style_box(fr, Rect2(inner.position, Vector2(inner.size.x * ghost / max_v, inner.size.y)))
		if shown > 0.2:
			var fw := maxf(inner.size.y, inner.size.x * shown / max_v)
			fr.bg_color = fill.darkened(0.25).lerp(Color.WHITE, flash * 0.6)
			draw_style_box(fr, Rect2(inner.position, Vector2(fw, inner.size.y)))
			fr.bg_color = fill.lerp(Color.WHITE, flash * 0.6)
			draw_style_box(fr, Rect2(inner.position, Vector2(fw, inner.size.y * 0.78)))
			draw_rect(Rect2(inner.position + Vector2(inner.size.y * 0.4, 2), Vector2(maxf(0.0, fw - inner.size.y * 0.8), inner.size.y * 0.22)), Color(1, 1, 1, 0.3))
		if shield > 0.5:
			var sw := minf(1.0, shield / max_v) * inner.size.x
			fr.bg_color = Color(0.4, 0.68, 1.0, 0.6)
			fr.border_color = Color("cfe4ff")
			fr.set_border_width_all(2)
			draw_style_box(fr, Rect2(inner.position + Vector2(inner.size.x - sw, 0), Vector2(sw, inner.size.y)))
		if show_text:
			var txt := "%d / %d" % [int(ceil(value)), int(max_v)]
			var fsz := int(size.y * 0.6)
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var pos := Vector2((size.x - w) * 0.5, size.y * 0.5 + fsz * 0.36)
			draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 6, Color(0.08, 0.05, 0.02, 0.9))
			draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)


class Icon extends Control:
	var kind := 0
	var mat := ""
	var radius := 14.0
	var t := 0.0
	var pulse := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func bump() -> void:
		pulse = 1.0

	func _process(delta: float) -> void:
		if pulse > 0.0:
			pulse = maxf(0.0, pulse - delta * 4.0)
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := radius * (1.0 + 0.35 * pulse)
		var ink := Color(0.12, 0.07, 0.03, 0.9)
		if mat != "" and Art.has("it_" + mat):
			# item ilustrado (art/it_*.svg), um pouco maior que o raio pedido
			var s := r * 2.5
			draw_texture_rect(Art.tex("it_" + mat), Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
			return
		if kind == 4 and mat == "":
			var s4 := r * 2.35
			draw_texture_rect(Art.tex("it_moeda"), Rect2(c - Vector2(s4, s4) * 0.5, Vector2(s4, s4)), false)
			return
		if mat != "":
			var col: Color = GameData.MATERIALS[mat]["color"] if GameData.MATERIALS.has(mat) else Color.GRAY
			_mat(c, r, col, ink)
			return
		match kind:
			IC_ICE:
				draw_circle(c, r, Color(0.2, 0.4, 0.6, 0.5))
				for i in 3:
					var d := Vector2.from_angle(PI / 3.0 * i + PI / 6.0) * r * 0.85
					draw_line(c - d, c + d, Color(0.85, 0.96, 1.0), maxf(2.0, r * 0.18), true)
				draw_circle(c, r * 0.22, Color.WHITE)
				return
			IC_ACORN:
				draw_circle(c + Vector2(0, r * 0.22), r * 0.72, ink)
				draw_circle(c + Vector2(0, r * 0.18), r * 0.62, Color("f2c037"))
				draw_circle(c + Vector2(-r * 0.2, r * 0.02), r * 0.18, Color(1, 1, 0.85, 0.7))
				var cap := PackedVector2Array()
				for i in 13:
					var a := PI + PI * i / 12.0
					cap.append(c + Vector2(cos(a) * r * 0.82, sin(a) * r * 0.5 - r * 0.1))
				draw_colored_polygon(cap, Color("7a4a22"))
				draw_line(c + Vector2(0, -r * 0.55), c + Vector2(r * 0.18, -r * 0.92), Color("5a3416"), maxf(2.0, r * 0.16), true)
				return
			IC_SWORD:
				draw_circle(c, r, Color(0.45, 0.08, 0.05, 0.9))
				draw_line(c + Vector2(-r * 0.55, r * 0.55), c + Vector2(r * 0.6, -r * 0.6), Color("e6e9ef"), r * 0.26, true)
				draw_line(c + Vector2(-r * 0.62, r * 0.12), c + Vector2(-r * 0.12, r * 0.62), Color("d9b25a"), r * 0.22, true)
				return
			IC_STAR:
				UiKit_star(self, c, r)
				return
			IC_MOVES:
				# pegadas (jogadas)
				draw_circle(c, r, Color(0.12, 0.07, 0.03, 0.85))
				for s in [-1.0, 1.0]:
					var p := c + Vector2(s * r * 0.3, s * r * 0.18)
					draw_circle(p, r * 0.26, Color("f5ecd7"))
					draw_circle(p + Vector2(0, -r * 0.38), r * 0.1, Color("f5ecd7"))
				return
			IC_HEART:
				Piece.draw_icon(self, 5, c + Vector2(0, 1.5), r * 0.95, ink)
				Piece.draw_icon(self, 5, c, r * 0.85, Color("e5484d"))
				draw_circle(c + Vector2(-r * 0.3, -r * 0.25), r * 0.16, Color(1, 1, 1, 0.5))
				return
			IC_LOCK:
				draw_arc(c + Vector2(0, -r * 0.2), r * 0.42, PI, TAU, 14, Color("cfc6b0"), r * 0.2, true)
				draw_rect(Rect2(c + Vector2(-r * 0.62, -r * 0.2), Vector2(r * 1.24, r * 0.95)), Color("cfc6b0"))
				draw_circle(c + Vector2(0, r * 0.22), r * 0.14, Color("3a342c"))
				return
			IC_SCROLL:
				draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.75), Vector2(r * 1.2, r * 1.5)), ink)
				draw_rect(Rect2(c + Vector2(-r * 0.5, -r * 0.65), Vector2(r * 1.0, r * 1.3)), Color("f5e7c6"))
				for i in 3:
					draw_line(c + Vector2(-r * 0.3, -r * 0.3 + i * r * 0.3), c + Vector2(r * 0.3, -r * 0.3 + i * r * 0.3), Color("7a5230"), maxf(1.5, r * 0.1))
				draw_circle(c + Vector2(r * 0.45, r * 0.55), r * 0.25, Color("b8402f"))
				return
		var k := kind if kind <= 4 else 2
		var pts := Piece.body_points(k, r)
		var sh := Piece.body_points(k, r * 1.08)
		for i in pts.size():
			pts[i] += c
		for i in sh.size():
			sh[i] += c + Vector2(0, r * 0.08)
		var col2: Color = GameData.KIND_COLORS[kind] if kind <= 4 else (Color("e5484d") if kind == 5 else Color("8a8f98"))
		draw_colored_polygon(sh, ink)
		draw_colored_polygon(pts, col2)
		Piece.draw_icon(self, kind, c, r * 0.62)

	func UiKit_star(ci: CanvasItem, c: Vector2, r: float) -> void:
		var pts := PackedVector2Array()
		var sh := PackedVector2Array()
		for k in 10:
			var rr := r if k % 2 == 0 else r * 0.47
			var a := -PI / 2.0 + TAU * k / 10.0
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
			sh.append(c + Vector2(0, r * 0.12) + Vector2(cos(a), sin(a)) * rr * 1.12)
		ci.draw_colored_polygon(sh, Color(0.12, 0.07, 0.02, 0.85))
		ci.draw_colored_polygon(pts, Color("f2c94c"))

	func _mat(c: Vector2, r: float, col: Color, ink: Color) -> void:
		draw_circle(c + Vector2(0, 2), r * 1.05, ink)
		draw_circle(c, r, col.darkened(0.3))
		draw_circle(c + Vector2(0, -1), r * 0.82, col)
		match mat:
			"palha":
				for i in 3:
					var x := (i - 1) * r * 0.32
					draw_line(c + Vector2(x - r * 0.1, r * 0.55), c + Vector2(x + r * 0.1, -r * 0.55), col.darkened(0.45), maxf(1.5, r * 0.12), true)
			"pelagem":
				for i in 3:
					var x := (i - 1) * r * 0.32
					draw_arc(c + Vector2(x, 0), r * 0.3, PI * 0.2, PI * 0.9, 8, col.darkened(0.45), maxf(1.5, r * 0.11), true)
			"penas":
				Piece.draw_icon(self, 3, c, r * 0.75, Color("e6e8f5"))
			"couro":
				draw_arc(c, r * 0.55, 0, TAU, 16, col.lightened(0.3), maxf(1.2, r * 0.09), true)
			"bolota":
				draw_rect(Rect2(c + Vector2(-r * 0.6, -r * 0.55), Vector2(r * 1.2, r * 0.4)), Color("7a4a22"))
			"presa":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.5), c + Vector2(r * 0.3, -r * 0.5), c + Vector2(r * 0.05, r * 0.6)]), Color("8a7a5a"))
			_:
				pass
		draw_circle(c + Vector2(-r * 0.32, -r * 0.36), r * 0.2, Color(1, 1, 1, 0.45))


## Botão de habilidade com progresso radial. Quando pronto: dourado, pulsando, "PRONTO!".
class SkillButton extends Control:
	signal fired
	var meter := 0.0
	var shown := 0.0
	var t := 0.0
	var hover := false
	var enabled := true
	var font: Font
	var ready_t := 0.0
	var press := 0.0
	var caption := "Disparo Certeiro"

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Disparo Certeiro: junte Penas (roxas) para carregar.\nQuando estiver PRONTO, toque nele."
		mouse_entered.connect(func(): hover = true)
		mouse_exited.connect(func(): hover = false)

	func ready_to_fire() -> bool:
		return meter >= 0.999

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			try_fire()
			accept_event()

	func try_fire() -> void:
		press = 1.0
		if ready_to_fire() and enabled:
			fired.emit()
		else:
			Sfx.play("nope", 1.3, -8.0)

	func _process(delta: float) -> void:
		t += delta
		press = maxf(0.0, press - delta * 5.0)
		shown = lerpf(shown, meter, 1.0 - exp(-8.0 * delta))
		if ready_to_fire() and enabled:
			ready_t += delta
		else:
			ready_t = 0.0
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		var rdy := ready_to_fire() and enabled
		var sc := 1.0 - press * 0.08 + (0.05 * sin(t * 6.0) if rdy else 0.0)
		r *= sc
		if rdy:
			var p := 0.5 + 0.5 * sin(t * 6.0)
			draw_circle(c, r * (1.42 + 0.1 * p), Color(1.0, 0.8, 0.3, 0.12 + 0.12 * p))
			draw_circle(c, r * (1.22 + 0.06 * p), Color(1.0, 0.85, 0.35, 0.22 + 0.15 * p))
			for i in 8:
				var a := t * 1.4 + TAU * i / 8.0
				var d := Vector2.from_angle(a)
				draw_line(c + d * r * 1.18, c + d * r * (1.38 + 0.08 * p), Color(1, 0.9, 0.5, 0.75), 4.0, true)
		# moldura de latão
		draw_circle(c + Vector2(0, 5), r + 12, Color(0, 0, 0, 0.4))
		draw_circle(c, r + 12, Color("3a240f"))
		draw_circle(c, r + 9, Color("c9a54a") if rdy else Color("8a6a3a"))
		draw_circle(c, r + 3, Color(0.08, 0.05, 0.1, 0.95))
		# progresso radial
		var prog := clampf(shown, 0.0, 1.0)
		if prog > 0.003:
			draw_arc(c, r - 2, -PI / 2.0, -PI / 2.0 + TAU * prog, 72, Color("f2c94c") if rdy else Color("b98af7"), 11.0, true)
		# marcas de 25%
		for i in 4:
			var d := Vector2.from_angle(-PI / 2.0 + TAU * i / 4.0)
			draw_line(c + d * (r - 8), c + d * (r + 4), Color(0, 0, 0, 0.5), 2.0, true)
		var inner := Color("7c52c9") if rdy else Color("34264f")
		draw_circle(c, r - 9, inner.darkened(0.25))
		draw_circle(c + Vector2(0, -2), r - 12, inner)
		draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.25, Color(1, 1, 1, 0.12))
		Piece.draw_icon(self, 0, c, r * 0.62, Color(1, 1, 1, 1.0 if rdy else 0.55))
		# selo de estado
		var txt := "PRONTO!" if rdy else "%d%%" % int(round(prog * 100))
		var fsz := 27 if rdy else 26
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var pill := Rect2(c.x - w * 0.5 - 14, c.y + r + 2, w + 28, fsz + 14)
		var sbx := StyleBoxFlat.new()
		sbx.bg_color = Color("eeae36") if rdy else Color(0.12, 0.08, 0.15, 0.95)
		sbx.border_color = Color("6b3c05") if rdy else Color("8a6a3a")
		sbx.set_border_width_all(3)
		sbx.set_corner_radius_all(14)
		sbx.anti_aliasing = true
		draw_style_box(sbx, pill)
		var pos := Vector2(c.x - w * 0.5, pill.position.y + pill.size.y * 0.5 + fsz * 0.34)
		draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 6, Color("4a2a04") if rdy else Color(0, 0, 0, 0.8))
		draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE if rdy else Color("dccbf5"))
		if hover:
			draw_arc(c, r + 15, 0, TAU, 48, Color(1, 1, 1, 0.55), 3.0, true)


class Stars extends Control:
	var count := 0
	var lit := 0
	var star_size := 26.0
	var anim := []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in count:
			var c := Vector2(size.x * 0.5 + (i - (count - 1) * 0.5) * star_size * 2.3, size.y * 0.5)
			var s := star_size
			if count == 3 and i == 1:
				c.y -= star_size * 0.3
				s *= 1.15
			if i < anim.size():
				s *= anim[i]
			if s < 0.5:
				continue
			var on := i < lit
			if on and i < anim.size() and float(anim[i]) > 1.05:
				draw_circle(c, s * 1.3, Color(1, 0.9, 0.5, 0.25))
			draw_star(self, c, s, on)

	func draw_star(ci: CanvasItem, c: Vector2, s: float, on: bool) -> void:
		var pts := PackedVector2Array()
		var sh := PackedVector2Array()
		var hi := PackedVector2Array()
		for k in 10:
			var rr := s if k % 2 == 0 else s * 0.47
			var a := -PI / 2.0 + TAU * k / 10.0
			var d := Vector2(cos(a), sin(a))
			pts.append(c + d * rr)
			sh.append(c + Vector2(0, s * 0.1) + d * rr * 1.14)
			hi.append(c + Vector2(-s * 0.08, -s * 0.1) + d * rr * 0.5)
		ci.draw_colored_polygon(sh, Color(0.15, 0.08, 0.02, 0.9) if on else Color(0, 0, 0, 0.45))
		ci.draw_colored_polygon(pts, Color("f2c94c") if on else Color(0.3, 0.27, 0.22, 0.95))
		if on:
			ci.draw_colored_polygon(hi, Color(1, 0.96, 0.75, 0.55))


## Chip de recurso padronizado: ícone + número (+ rótulo opcional). Use set_value para atualizar.
class Chip extends PanelContainer:
	var icon_node: Control
	var lbl: Label
	var name_lbl: Label

	func set_value(v, animate := true) -> void:
		var txt := str(v) if typeof(v) == TYPE_STRING else UiKit.fmt_int(float(v))
		if lbl.text == txt:
			return
		lbl.text = txt
		if animate and is_inside_tree():
			pivot_offset = size * 0.5
			scale = Vector2(1.12, 1.12)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
		if icon_node and icon_node.has_method("bump") and animate:
			icon_node.bump()

	func set_state(state: String) -> void:
		theme_type_variation = {"done": "ChipDone", "alert": "ChipAlert"}.get(state, "Chip")


## kind: índice de ícone (peça 0-6 ou IC_*) ou -1 para usar mat.
static func chip(kind: int, value, mat := "", text := "", col := Color(0, 0, 0, 0), fsz := 22, tip := "") -> Chip:
	var c := Chip.new()
	c.theme_type_variation = "Chip"
	c.mouse_filter = Control.MOUSE_FILTER_PASS if tip != "" else Control.MOUSE_FILTER_IGNORE
	c.tooltip_text = tip
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(h)
	var ic := icon(maxi(kind, 0), fsz * 0.62, mat)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	c.icon_node = ic
	var vc: Color = col
	if col.a == 0.0:
		vc = UiKit.CREAM
		if mat != "" and GameData.MATERIALS.has(mat):
			vc = (GameData.MATERIALS[mat]["color"] as Color).lightened(0.35)
		elif kind == 4:
			vc = UiKit.GOLD
	var txt := str(value) if typeof(value) == TYPE_STRING else UiKit.fmt_int(float(value))
	c.lbl = UiKit.label(txt, fsz, vc, 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	c.lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c.lbl)
	if text != "":
		c.name_lbl = UiKit.label(text, maxi(14, fsz - 5), Color(1, 1, 1, 0.78), 3)
		c.name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(c.name_lbl)
	return c


## Mini-retrato de um inimigo desenhado pelo mesmo código da batalha (actor.gd), num medalhão.
class Portrait extends Control:
	const FRAMES := {
		"alvo": [0.0, -118.0, 250.0], "alvo2": [0.0, -112.0, 260.0],
		"coelho": [-12.0, -92.0, 205.0], "raposa": [-8.0, -82.0, 265.0],
		"corvo": [10.0, -122.0, 250.0], "javali": [-14.0, -64.0, 240.0],
		"javali_rei": [-14.0, -64.0, 240.0], "lobo": [-6.0, -86.0, 290.0],
		"lobo_alfa": [-6.0, -86.0, 290.0], "arch": [10.0, -112.0, 240.0],
	}
	var look := "alvo"
	var boss := false
	var ring := Color("8a6a3a")
	var actor: Node2D
	var on_parchment := true

	static var _mask: Shader

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		# o desenho do inimigo vai para um SubViewport e é recortado em círculo por shader
		var inner := size - Vector2(8, 8)
		var vp := SubViewport.new()
		vp.size = Vector2i(int(inner.x), int(inner.y))
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		vp.msaa_2d = Viewport.MSAA_2X
		add_child(vp)
		actor = Actor.new()
		actor.look = look
		actor.big = 1.0
		actor.bob_amp = 0.4
		# enquadramento por desenho: [centro x, centro y, tamanho] no espaço do actor
		var frame: Array = FRAMES.get(look, [0.0, -90.0, 240.0])
		var s: float = inner.x * 0.9 / float(frame[2])
		vp.add_child(actor)
		actor.scale = Vector2(s, s)
		actor.position = inner * 0.5 - Vector2(float(frame[0]), float(frame[1])) * s
		var tr := TextureRect.new()
		tr.texture = vp.get_texture()
		tr.position = Vector2(4, 4)
		tr.size = inner
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _mask == null:
			_mask = Shader.new()
			_mask.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat d = length(UV - vec2(0.5)) * 2.0;\n\tc.a *= 1.0 - smoothstep(0.95, 1.0, d);\n\tCOLOR = c;\n}\n"
		var m := ShaderMaterial.new()
		m.shader = _mask
		tr.material = m
		add_child(tr)

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.3))
		draw_circle(c, r, ring.darkened(0.4))
		draw_circle(c, r - 3, Color("c7d9b0") if not boss else Color("e6b9a0"))
		draw_circle(c + Vector2(0, r * 0.5), r * 0.46, Color(0.45, 0.6, 0.35, 0.35))


static func portrait(look: String, d := 76.0, boss := false) -> Portrait:
	var p := Portrait.new()
	p.look = look
	p.boss = boss
	p.ring = Color("b8402f") if boss else Color("8a6a3a")
	p.custom_minimum_size = Vector2(d, d)
	p.size = Vector2(d, d)
	return p


static func bar(sz: Vector2, col: Color) -> Bar:
	var b := Bar.new()
	b.custom_minimum_size = sz
	b.size = sz
	b.fill = col
	return b


static func icon(kind: int, r := 14.0, mat := "") -> Icon:
	var i := Icon.new()
	i.kind = kind
	i.mat = mat
	r *= 1.3
	i.radius = r
	i.custom_minimum_size = Vector2(r * 2.4, r * 2.4)
	return i


## Quadradinho de item: ícone grande e quantidade embaixo. need >= 0 mostra "tem/precisa" em verde ou
## vermelho; tocar abre a ficha do item (para que serve e onde conseguir).
static func tile(key: String, txt: String, state := 0, d := 92.0, on_tap := Callable(), paper := false) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.custom_minimum_size = Vector2(d, 0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot := PanelContainer.new()
	var border: Color = [Color("8a6a3a"), Color("6fbf5a"), Color("d0584a")][clampi(state, 0, 2)]
	slot.add_theme_stylebox_override("panel", UiKit.sb(Color("3b2d20") if state != 2 else Color("3f241e"), border, 3, 14, 4.0))
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(slot)
	var ic: Control
	if key == "coins":
		ic = icon(4, d * 0.22)
	elif key == "stars":
		ic = icon(IC_STAR, d * 0.2)
	else:
		ic = icon(0, d * 0.27, key)
	ic.custom_minimum_size = Vector2(d - 22, d - 26)
	slot.add_child(ic)
	var col: Color = [UiKit.CREAM, Color("b9f0a0"), Color("ff9a8a")][clampi(state, 0, 2)]
	if paper:
		v.add_child(UiKit.ink(txt, 18, [UiKit.INK, UiKit.P_BUY, UiKit.P_LACK][clampi(state, 0, 2)], HORIZONTAL_ALIGNMENT_CENTER, true))
	else:
		v.add_child(UiKit.label(txt, 17, col, 4, HORIZONTAL_ALIGNMENT_CENTER, true))
	if on_tap.is_valid():
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.gui_input.connect(_tap_input.bind(slot, on_tap))
	return v


## Toque simples que não atrapalha a rolagem da lista.
static func _tap_input(e: InputEvent, c: Control, cb: Callable) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			c.set_meta("tap", e.global_position)
		elif c.has_meta("tap"):
			var p: Vector2 = c.get_meta("tap")
			c.remove_meta("tap")
			if p.distance_to(e.global_position) < 18.0:
				Sfx.play("click", 1.2, -6.0)
				cb.call()
