extends Node2D
## Uma peça do tabuleiro. Todas dividem o mesmo atlas e o mesmo material: o clarão é um valor por
## peça (instance uniform), então 64 peças piscando continuam numa única chamada de desenho.

const Art = preload("res://scripts/art.gd")
const COLLECT := 9
const SP_NONE := 0
const SP_LINE_H := 1
const SP_LINE_V := 2
const SP_BOMB := 3
const CEL_BOLOTA := 20
const CEL_GELO := 21
const CEL_LUZ := 23
const SHADER := "shader_type canvas_item;
instance uniform vec4 flash_cor : source_color = vec4(1.0);
instance uniform float flash = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_cor.rgb, flash);
}"

static var _mat: ShaderMaterial

var kind := 0
var special := 0
var ice := 0
var cell := Vector2i.ZERO
var size := 86.0
var anim: Tween
var move_tw: Tween
var t := 0.0
## clarão na cor clara da própria peça (nunca branco puro: a cor é a informação do jogo)
var flash := 0.0:
	set(v):
		flash = v
		set_instance_shader_parameter("flash_cor", flash_col if flash_col != Color.WHITE or kind == COLLECT else (GameData.KIND_COLORS[kind] as Color).lightened(0.62))
		set_instance_shader_parameter("flash", clampf(v, 0.0, 1.0) * 0.85)
var flash_col := Color.WHITE
var glow := 0.0:
	set(v):
		glow = v
		queue_redraw()


func _ready() -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = SHADER
	material = _mat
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
	if move_tw and move_tw.is_valid():
		move_tw.kill()
		position = (Vector2(cell) + Vector2(0.5, 0.5)) * size
	scale = Vector2.ONE
	rotation = 0.0
	if flash > 0.0:
		flash = 0.0
	if glow > 0.0:
		glow = 0.0


func _draw() -> void:
	var at := Art.tex("peca_atlas")
	if glow > 0.02:
		var g := size * (1.5 + 0.5 * glow)
		_cel(at, CEL_LUZ, Vector2.ZERO, g, Color((GameData.KIND_COLORS[kind] as Color).lightened(0.45) if kind != COLLECT else Color.WHITE, glow))
	# figura em 3D pré-renderizada; sombra e gelo saem do mesmo atlas (tabuleiro inteiro num lote só)
	var s := size * 1.17
	var n := CEL_BOLOTA
	if kind == COLLECT:
		s = size * 1.12 * (1.0 + 0.03 * sin(t * 3.0))
	else:
		n = kind * 4 + special
		if special != SP_NONE:
			s *= 1.0 + 0.035 * sin(t * 5.0)
	_cel(at, n, Vector2(0, size * 0.055), s, Color(0, 0, 0, 0.32))
	_cel(at, n, Vector2.ZERO, s, Color.WHITE)
	if ice > 0:
		_cel(at, CEL_GELO + mini(ice, 2) - 1, Vector2.ZERO, size * 1.1, Color.WHITE)


func _cel(at: Texture2D, n: int, c: Vector2, s: float, col: Color) -> void:
	draw_texture_rect_region(at, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), Rect2((n % 5) * 204 + 6, (n / 5) * 204 + 6, 192, 192), col)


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
