extends Node2D
## Uma peça do tabuleiro, desenhada por código.

const Flash = preload("res://scripts/flash.gd")
const COLLECT := 9
const SP_NONE := 0
const SP_LINE_H := 1
const SP_LINE_V := 2
const SP_BOMB := 3

var kind := 0
var special := 0
var ice := 0
var cell := Vector2i.ZERO
var size := 86.0
var anim: Tween
var move_tw: Tween
var t := 0.0
var _ice_box: StyleBoxFlat
## flash branco real (shader), rastro de queda e brilho de "carga" — só visual
var flash := 0.0:
	set(v):
		flash = v
		Flash.apply(self, v, flash_col)
var flash_col := Color.WHITE
var trail := 0.0:
	set(v):
		trail = v
		queue_redraw()
var glow := 0.0:
	set(v):
		glow = v
		queue_redraw()


func _ready() -> void:
	t = randf() * 10.0
	_update_process()


func _update_process() -> void:
	set_process(special != SP_NONE or kind == COLLECT)


func set_special(s: int) -> void:
	special = s
	_update_process()
	queue_redraw()


func set_kind(k: int) -> void:
	kind = k
	_update_process()
	queue_redraw()


func set_ice(v: int) -> void:
	ice = v
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func kill_anim() -> void:
	if anim and anim.is_valid():
		anim.kill()
	scale = Vector2.ONE
	rotation = 0.0
	if flash > 0.0:
		flash = 0.0
	if glow > 0.0:
		glow = 0.0


func _draw() -> void:
	var r := size * 0.4
	if kind == COLLECT:
		_draw_acorn(r)
		if ice > 0:
			_draw_ice(r)
		return
	var col: Color = GameData.KIND_COLORS[kind]
	if trail > 0.02:
		_draw_trail(r, col)
	if glow > 0.02:
		draw_circle(Vector2.ZERO, r * (1.25 + 0.35 * glow), Color(col.lightened(0.5), 0.35 * glow))
		draw_circle(Vector2.ZERO, r * (1.05 + 0.2 * glow), Color(1, 1, 1, 0.25 * glow))
	if special != SP_NONE:
		var pulse := 0.5 + 0.5 * sin(t * 6.0)
		draw_circle(Vector2.ZERO, r * (1.12 + 0.08 * pulse), Color(col.lightened(0.3), 0.22 + 0.2 * pulse))
	_body(Vector2(0, r * 0.13), r, Color(0, 0, 0, 0.35))
	_body(Vector2.ZERO, r, col.darkened(0.38))
	_body(Vector2(0, -r * 0.07), r * 0.9, col)
	draw_set_transform(Vector2(-r * 0.22, -r * 0.42), -0.35, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r * 0.45, Color(1, 1, 1, 0.26))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_icon(self, kind, Vector2(0, -r * 0.05), r * 0.6, Color(1, 1, 1, 0.96))
	if special != SP_NONE:
		_draw_special(r, col)
	if ice > 0:
		_draw_ice(r)


func _draw_trail(r: float, col: Color) -> void:
	# rastro de queda: fantasmas da peça acima dela, afinando
	var ln := r * 2.2 * trail
	for i in 3:
		var f := float(i + 1) / 3.0
		var w := r * (0.9 - 0.25 * f)
		var y := -ln * f
		draw_rect(Rect2(-w * 0.5, y - r * 0.2, w, r * 0.9), Color(col.lightened(0.25), 0.16 * trail * (1.0 - f * 0.6)))
	draw_line(Vector2(0, -r * 0.6), Vector2(0, -r * 0.6 - ln), Color(1, 1, 1, 0.18 * trail), r * 0.18, true)


func _body(off: Vector2, r: float, c: Color) -> void:
	var pts := body_points(kind, r)
	for i in pts.size():
		pts[i] += off
	draw_colored_polygon(pts, c)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, c, 1.5, true)


static func ngon(n: int, r: float, rot := 0.0, sx := 1.0, sy := 1.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := rot + TAU * i / n
		p.append(Vector2(cos(a) * r * sx, sin(a) * r * sy))
	return p


static func body_points(k: int, r: float) -> PackedVector2Array:
	match k:
		0:
			return ngon(6, r * 1.02, -PI / 2.0)
		1:
			var p := PackedVector2Array()
			p.append(Vector2(-r * 0.86, -r * 0.82))
			p.append(Vector2(0, -r * 0.98))
			p.append(Vector2(r * 0.86, -r * 0.82))
			for i in range(0, 9):
				var a := float(i) / 8.0
				var x := lerpf(r * 0.86, 0.0, a)
				var y := lerpf(-r * 0.1, r * 1.02, a * a * 0.5 + a * 0.5)
				p.append(Vector2(x, y + sin(a * PI) * r * 0.05))
			for i in range(1, 9):
				var a := 1.0 - float(i) / 8.0
				var x := -lerpf(r * 0.86, 0.0, a)
				var y := lerpf(-r * 0.1, r * 1.02, a * a * 0.5 + a * 0.5)
				p.append(Vector2(x, y + sin(a * PI) * r * 0.05))
			return p
		2:
			return ngon(28, r * 0.98)
		3:
			return ngon(4, r * 1.12, -PI / 2.0, 0.86, 1.0)
		4:
			return ngon(8, r * 1.0, PI / 8.0)
	return ngon(5, r)


static func draw_icon(ci: CanvasItem, k: int, c: Vector2, s: float, col := Color.WHITE) -> void:
	match k:
		0:
			var a := c + Vector2(-0.62, 0.62) * s
			var b := c + Vector2(0.55, -0.55) * s
			ci.draw_line(a, b, col, s * 0.17, true)
			var dir := (b - a).normalized()
			var perp := Vector2(-dir.y, dir.x)
			var tip := b + dir * s * 0.25
			ci.draw_colored_polygon(PackedVector2Array([tip, b - dir * s * 0.12 + perp * s * 0.3, b - dir * s * 0.12 - perp * s * 0.3]), col)
			for i in 2:
				var base := a + dir * s * (0.08 + i * 0.2)
				ci.draw_line(base, base - dir * s * 0.18 + perp * s * 0.24, col, s * 0.11, true)
				ci.draw_line(base, base - dir * s * 0.18 - perp * s * 0.24, col, s * 0.11, true)
		1:
			var pts := body_points(1, s * 0.62)
			for i in pts.size():
				pts[i] += c + Vector2(0, -s * 0.04)
			var o := pts.duplicate()
			o.append(pts[0])
			ci.draw_polyline(o, col, s * 0.13, true)
			ci.draw_line(c + Vector2(0, -s * 0.5), c + Vector2(0, s * 0.5), col, s * 0.12, true)
			ci.draw_line(c + Vector2(-s * 0.4, -s * 0.12), c + Vector2(s * 0.4, -s * 0.12), col, s * 0.12, true)
		2:
			var leaf := PackedVector2Array()
			for i in 13:
				var a := float(i) / 12.0
				leaf.append(c + Vector2(lerpf(-0.7, 0.7, a), -sin(a * PI) * 0.42).rotated(-0.75) * s)
			for i in range(11, 0, -1):
				var a := float(i) / 12.0
				leaf.append(c + Vector2(lerpf(-0.7, 0.7, a), sin(a * PI) * 0.42).rotated(-0.75) * s)
			ci.draw_colored_polygon(leaf, col)
			ci.draw_line(c + Vector2(-0.82, 0).rotated(-0.75) * s, c + Vector2(0.55, 0).rotated(-0.75) * s, Color(0.15, 0.45, 0.2, 0.9), s * 0.09, true)
		3:
			var f := PackedVector2Array()
			for i in 13:
				var a := float(i) / 12.0
				f.append(c + Vector2(lerpf(-0.75, 0.75, a), -sin(a * PI) * 0.3 - a * 0.08).rotated(-0.9) * s)
			for i in range(11, 0, -1):
				var a := float(i) / 12.0
				f.append(c + Vector2(lerpf(-0.75, 0.75, a), sin(a * PI) * 0.26 - a * 0.08).rotated(-0.9) * s)
			ci.draw_colored_polygon(f, col)
			ci.draw_line(c + Vector2(-0.95, 0.05).rotated(-0.9) * s, c + Vector2(0.7, -0.05).rotated(-0.9) * s, Color(0.4, 0.2, 0.6, 0.9), s * 0.08, true)
			for i in 3:
				var p := c + Vector2(-0.2 + i * 0.3, 0.0).rotated(-0.9) * s
				ci.draw_line(p, p + Vector2(0.12, 0.25).rotated(-0.9) * s, Color(0.4, 0.2, 0.6, 0.8), s * 0.06, true)
		4:
			var star := PackedVector2Array()
			for i in 10:
				var rr := s * (0.72 if i % 2 == 0 else 0.32)
				var a := -PI / 2.0 + TAU * i / 10.0
				star.append(c + Vector2(cos(a), sin(a)) * rr)
			ci.draw_colored_polygon(star, col)
		5:
			# coração (vigor)
			var h := PackedVector2Array()
			for i in 32:
				var a := TAU * i / 32.0
				var x := 16.0 * pow(sin(a), 3)
				var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
				h.append(c + Vector2(x, y) * s / 18.0)
			ci.draw_colored_polygon(h, col)
		6:
			# ponta de flecha (pontas afiadas)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.8) * s, c + Vector2(0.5, 0.3) * s, c + Vector2(0, 0.1) * s, c + Vector2(-0.5, 0.3) * s]), col)
			ci.draw_line(c + Vector2(0, 0.1) * s, c + Vector2(0, 0.85) * s, col, s * 0.16, true)


func _draw_special(r: float, col: Color) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 7.0)
	var w := Color(1, 1, 1, 0.75 + 0.25 * pulse)
	if special == SP_LINE_H or special == SP_LINE_V:
		var rot := 0.0 if special == SP_LINE_H else PI / 2.0
		draw_set_transform(Vector2.ZERO, rot, Vector2.ONE)
		draw_rect(Rect2(-r * 0.95, -r * 0.13, r * 1.9, r * 0.26), Color(1, 1, 1, 0.35 + 0.3 * pulse))
		draw_line(Vector2(-r * 0.95, 0), Vector2(r * 0.95, 0), w, r * 0.09, true)
		for sgn in [-1.0, 1.0]:
			var tip := Vector2(sgn * r * (1.2 + 0.06 * pulse), 0)
			draw_colored_polygon(PackedVector2Array([tip, tip - Vector2(sgn * r * 0.38, -r * 0.28), tip - Vector2(sgn * r * 0.38, r * 0.28)]), w)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif special == SP_BOMB:
		draw_arc(Vector2.ZERO, r * 0.78, 0, TAU, 32, Color(1, 0.85, 0.4, 0.9), r * 0.12, true)
		for i in 8:
			var a := t * 1.8 + TAU * i / 8.0
			var d := Vector2(cos(a), sin(a))
			draw_line(d * r * 0.92, d * r * (1.16 + 0.1 * pulse), Color(1, 0.9, 0.5, 0.9), r * 0.09, true)
		draw_circle(Vector2(0, -r * 0.05), r * (0.18 + 0.06 * pulse), Color(1, 0.95, 0.7, 0.95))


func _draw_ice(r: float) -> void:
	if _ice_box == null:
		_ice_box = StyleBoxFlat.new()
		_ice_box.set_corner_radius_all(int(r * 0.35))
		_ice_box.anti_aliasing = true
	_ice_box.bg_color = Color(0.72, 0.9, 1.0, 0.5 if ice >= 2 else 0.32)
	_ice_box.border_color = Color(0.92, 0.98, 1.0, 0.9)
	_ice_box.set_border_width_all(4 if ice >= 2 else 2)
	draw_style_box(_ice_box, Rect2(-r * 1.12, -r * 1.12, r * 2.24, r * 2.24))
	draw_line(Vector2(-r * 0.8, -r * 0.3), Vector2(-r * 0.3, -r * 0.8), Color(1, 1, 1, 0.75), 3.0, true)
	draw_line(Vector2(-r * 0.7, 0.1 * r), Vector2(0.1 * r, -r * 0.7), Color(1, 1, 1, 0.45), 2.0, true)
	if ice == 1:
		var crack := PackedVector2Array([Vector2(r * 0.9, -r * 0.6), Vector2(r * 0.35, -r * 0.1), Vector2(r * 0.5, r * 0.25), Vector2(0, r * 0.85)])
		draw_polyline(crack, Color(1, 1, 1, 0.85), 2.5, true)
		draw_line(Vector2(r * 0.35, -r * 0.1), Vector2(-r * 0.1, -r * 0.05), Color(1, 1, 1, 0.7), 2.0, true)


func _draw_acorn(r: float) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	draw_circle(Vector2.ZERO, r * (1.05 + 0.08 * pulse), Color(1.0, 0.85, 0.3, 0.18 + 0.12 * pulse))
	draw_set_transform(Vector2(0, r * 0.2), 0.0, Vector2(0.78, 0.9))
	draw_circle(Vector2(0, r * 0.06), r * 0.7, Color(0, 0, 0, 0.3))
	draw_circle(Vector2.ZERO, r * 0.7, Color("d99a1e"))
	draw_circle(Vector2(-r * 0.05, -r * 0.08), r * 0.6, Color("f2c037"))
	draw_circle(Vector2(-r * 0.25, -r * 0.2), r * 0.18, Color(1, 1, 0.85, 0.65))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var cap := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		cap.append(Vector2(cos(a) * r * 0.72, sin(a) * r * 0.42 - r * 0.18))
	cap.append(Vector2(r * 0.72, -r * 0.12))
	cap.append(Vector2(-r * 0.72, -r * 0.12))
	draw_colored_polygon(cap, Color("7a4a22"))
	for i in 4:
		var x := -r * 0.5 + i * r * 0.33
		draw_line(Vector2(x, -r * 0.5), Vector2(x + r * 0.15, -r * 0.14), Color("5a3416"), 2.0, true)
	draw_line(Vector2(0, -r * 0.55), Vector2(r * 0.12, -r * 0.85), Color("5a3416"), r * 0.12, true)
