extends Node2D
## Cenários desenhados por código, em camadas (céu, Serra Branca, colinas, detalhes, neblina, chão),
## com partículas de ambiente (folhas, vaga-lumes, neve) e a geada avançando nas regiões do Bosque e da Colina.
## API: setup(region: int). Opcional: frost (0..1; -1 = automático pela fase da batalha).

var region := 0
var t := 0.0
var frost := -1.0
var amb: Array = []
var W := 1600.0
var H := 900.0
var rng := RandomNumberGenerator.new()
var arng := RandomNumberGenerator.new()
var static_layer: Node2D
var amb_layer: Node2D
var tufts: Array = []

const SKIES := [
	[Color("7ec4ea"), Color("cfe8ee"), Color("f7e3b4")],
	[Color("e59a5c"), Color("f0c08a"), Color("f7dca8")],
	[Color("1c1838"), Color("3b2f5c"), Color("8a5a72")],
	[Color("6fb3d9"), Color("cfe3e0"), Color("e6f0d0")],
]
const FROST := Color("cfeaff")
const GROUND := 735.0   # linha dos pés dos personagens no desenho original
var BOARD_C := Vector2(800, 492)


## Retrato: escala o cenário para o chão cair em `ground` (tela) e cobre a tela toda,
## com folga nas bordas para o tremor de câmera. Chamar antes de setup().
func fit(ground: float, board_center: Vector2) -> void:
	const PADX := 40.0
	var s := (ground + PADX) / GROUND
	scale = Vector2(s, s)
	position = Vector2(-PADX, -PADX)
	W = (900.0 + PADX * 2.0) / s
	H = (preload("res://scripts/lay.gd").h() + PADX * 2.0) / s
	BOARD_C = (board_center - position) / s


## x do desenho original (1600 de largura) → largura atual.
func _x(v: float) -> float:
	return v * W / 1600.0



func setup(r: int) -> void:
	region = clampi(r, 0, 3)
	if region == 3:
		region = 0
	if frost < 0.0:
		frost = _auto_frost()
	rng.seed = 7 + region * 13
	static_layer = Node2D.new()
	add_child(static_layer)
	static_layer.draw.connect(_draw_static)
	amb_layer = Node2D.new()
	add_child(amb_layer)
	amb_layer.draw.connect(_draw_amb)
	var n := int(40 * GameData.fx_mult())
	for i in n:
		amb.append(_new_amb(true))
	var tr := RandomNumberGenerator.new()
	tr.seed = 99 + region
	for i in 34:
		var x := tr.randf() * W
		tufts.append({"x": x, "y": tr.randf_range(772, 800), "h": tr.randf_range(16, 34), "ph": tr.randf() * TAU})


func _auto_frost() -> float:
	var stage_n := 0
	var p := get_parent()
	var b = p.get_parent() if p != null else null
	if b != null and "st" in b and "n" in b:
		stage_n = int(b.get("n"))
	match region:
		0:
			return 0.0 if stage_n < 6 else 0.12
		1:
			return 0.2 + 0.3 * clampf((stage_n - 10) / 9.0, 0.0, 1.0)
		2:
			return 0.55 + 0.45 * clampf((stage_n - 20) / 10.0, 0.0, 1.0)
	return 0.0


func _new_amb(anywhere: bool) -> Dictionary:
	var p := Vector2(arng.randf() * W, arng.randf() * H if anywhere else -20.0)
	match region:
		2:
			if arng.randf() < 0.3:
				return {"p": Vector2(arng.randf() * W, arng.randf_range(380, H)), "v": Vector2(arng.randf_range(-12, 12), arng.randf_range(-10, 10)), "s": arng.randf_range(2, 4), "ph": arng.randf() * TAU, "k": 1}
			return {"p": p, "v": Vector2(arng.randf_range(-40, -10), arng.randf_range(30, 70)), "s": arng.randf_range(1.5, 3.5), "ph": arng.randf() * TAU, "k": 2}
		1:
			if arng.randf() < frost * 0.6:
				return {"p": p, "v": Vector2(arng.randf_range(-10, 10), arng.randf_range(20, 45)), "s": arng.randf_range(1.5, 3.0), "ph": arng.randf() * TAU, "k": 2}
			return {"p": p, "v": Vector2(arng.randf_range(10, 40), arng.randf_range(25, 60)), "s": arng.randf_range(4, 8), "ph": arng.randf() * TAU, "k": 0}
		_:
			return {"p": p, "v": Vector2(arng.randf_range(10, 40), arng.randf_range(25, 60)), "s": arng.randf_range(4, 8), "ph": arng.randf() * TAU, "k": 0}


func _process(delta: float) -> void:
	t += delta
	for a in amb:
		a.ph += delta * 2.0
		var sway := 20.0 if a.k != 2 else 8.0
		a.p += (a.v + Vector2(sin(a.ph) * sway, 0)) * delta
		if a.p.y > H + 20 or a.p.x > W + 40 or a.p.x < -40 or a.p.y < -30:
			var nn := _new_amb(false)
			if nn.k == 1:
				a.p = nn.p
			else:
				a.p = Vector2(arng.randf() * (W + 200) - 100, -20)
			a.k = nn.k
			a.v = nn.v
			a.s = nn.s
	amb_layer.queue_redraw()


# ======================================================================
# Primitivas
# ======================================================================

func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	ci.draw_colored_polygon(pts, col)


func _grad_rect(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([top, top, bottom, bottom]))


func _sky(ci: CanvasItem, c: Array) -> void:
	_grad_rect(ci, Rect2(0, 0, W, 420), c[0], c[1])
	_grad_rect(ci, Rect2(0, 420, W, H - 420), c[1], c[2])


func _radial(ci: CanvasItem, p: Vector2, rx: float, ry: float, inner: Color, outer: Color, mid := 0.45) -> void:
	# gradiente radial suave (anel interno + anel externo), sem faixas
	var n := 48
	var midc := inner.lerp(outer, 0.6)
	var ring0 := PackedVector2Array()
	var ring1 := PackedVector2Array()
	for i in n + 1:
		var a := TAU * i / n
		var d := Vector2(cos(a) * rx, sin(a) * ry)
		ring0.append(p + d * mid)
		ring1.append(p + d)
	for i in n:
		ci.draw_polygon(PackedVector2Array([p, ring0[i], ring0[i + 1]]), PackedColorArray([inner, midc, midc]))
		ci.draw_polygon(PackedVector2Array([ring0[i], ring1[i], ring1[i + 1], ring0[i + 1]]), PackedColorArray([midc, outer, outer, midc]))


func _glow(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	_radial(ci, p, r, r, col, Color(col, 0.0), 0.35)


func _hills(ci: CanvasItem, base_y: float, amp: float, freq: float, col: Color, seed_off: float, rim := Color(0, 0, 0, 0)) -> void:
	var pts := PackedVector2Array()
	pts.append(Vector2(-10, H))
	var x := -10.0
	var top := PackedVector2Array()
	while x <= W + 30:
		var y := base_y + sin(x * freq + seed_off) * amp + sin(x * freq * 2.7 + seed_off * 1.7) * amp * 0.35
		pts.append(Vector2(x, y))
		top.append(Vector2(x, y))
		x += 20.0
	pts.append(Vector2(W + 30, H))
	_poly(ci, pts, col)
	if rim.a > 0.0:
		ci.draw_polyline(top, rim, 3.0, true)


func _mountains(ci: CanvasItem, base_y: float, hmin: float, hmax: float, col: Color, snow: Color, snow_k: float, seed_v: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var x := -80.0
	var peaks: Array = []
	while x < W + 80:
		var w := r.randf_range(160, 300)
		var h := r.randf_range(hmin, hmax)
		peaks.append([x + w * 0.5, base_y - h, w])
		x += w * 0.62
	ci.draw_rect(Rect2(-10, base_y - 2, W + 20, H - base_y + 2), col)
	for pk in peaks:
		var cx: float = pk[0]
		var py: float = pk[1]
		var w: float = pk[2]
		_poly(ci, PackedVector2Array([Vector2(cx - w * 0.5, base_y), Vector2(cx - w * 0.12, py + 14), Vector2(cx, py), Vector2(cx + w * 0.16, py + 18), Vector2(cx + w * 0.5, base_y)]), col)
		# face sombreada
		_poly(ci, PackedVector2Array([Vector2(cx, py), Vector2(cx + w * 0.16, py + 18), Vector2(cx + w * 0.5, base_y), Vector2(cx + w * 0.08, base_y)]), Color(0, 0, 0, 0.12))
		if snow_k > 0.0:
			var d := (base_y - py) * snow_k
			var s1 := Vector2(cx - w * 0.5, base_y).lerp(Vector2(cx, py), 1.0 - d / (base_y - py))
			var s2 := Vector2(cx + w * 0.5, base_y).lerp(Vector2(cx, py), 1.0 - d / (base_y - py))
			_poly(ci, PackedVector2Array([Vector2(cx, py), s2, Vector2(lerpf(cx, s2.x, 0.6), s2.y - 8), Vector2(cx + 4, s2.y + 10), Vector2(lerpf(cx, s1.x, 0.5), s1.y - 4), s1]), snow)


func _pine(ci: CanvasItem, p: Vector2, h: float, col: Color, snow := 0.0) -> void:
	ci.draw_rect(Rect2(p.x - h * 0.035, p.y - h * 0.16, h * 0.07, h * 0.16), col.darkened(0.35))
	for i in 4:
		var w := h * (0.34 - i * 0.07)
		var y0 := p.y - h * 0.1 - i * h * 0.2
		_poly(ci, PackedVector2Array([Vector2(p.x - w, y0), Vector2(p.x + w, y0), Vector2(p.x, y0 - h * 0.36)]), col)
		_poly(ci, PackedVector2Array([Vector2(p.x, y0 - h * 0.36), Vector2(p.x + w, y0), Vector2(p.x + w * 0.2, y0)]), Color(0, 0, 0, 0.18))
		if snow > 0.0:
			_poly(ci, PackedVector2Array([Vector2(p.x - w * 0.45, y0 - h * 0.2), Vector2(p.x, y0 - h * 0.36), Vector2(p.x + w * 0.4, y0 - h * 0.22), Vector2(p.x, y0 - h * 0.25)]), Color(FROST, snow))


func _birch(ci: CanvasItem, p: Vector2, h: float, w: float, leaf: Color, dim: float) -> void:
	var bark := Color("ece6d6").lerp(Color("8a7a6a"), dim)
	var mark := Color("2e2a28").lerp(Color("6a5a50"), dim)
	# copa atrás
	for i in 5:
		var lp := p + Vector2(rng.randf_range(-w * 5, w * 5), -h + rng.randf_range(-30, 50))
		var lr := rng.randf_range(w * 2.6, w * 4.2)
		ci.draw_circle(lp + Vector2(0, 6), lr, leaf.darkened(0.25))
		ci.draw_circle(lp, lr * 0.92, leaf)
		ci.draw_circle(lp + Vector2(-lr * 0.25, -lr * 0.3), lr * 0.45, Color(leaf.lightened(0.25), 0.6))
	_poly(ci, PackedVector2Array([Vector2(p.x - w * 0.6, p.y), Vector2(p.x + w * 0.6, p.y), Vector2(p.x + w * 0.4, p.y - h - 20), Vector2(p.x - w * 0.4, p.y - h - 20)]), bark)
	_poly(ci, PackedVector2Array([Vector2(p.x + w * 0.15, p.y), Vector2(p.x + w * 0.6, p.y), Vector2(p.x + w * 0.4, p.y - h - 20), Vector2(p.x + w * 0.1, p.y - h - 20)]), Color(0, 0, 0, 0.15))
	var y := p.y - 14.0
	while y > p.y - h:
		var mw := rng.randf_range(0.4, 0.9) * w
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x0 := p.x + side * (w * 0.5 - mw * 0.5) - mw * 0.5
		ci.draw_rect(Rect2(x0, y, mw, rng.randf_range(2, 5)), mark)
		y -= rng.randf_range(14, 34)


func _stone_house(ci: CanvasItem, p: Vector2, s: float, light_on := true) -> void:
	var stone := Color("a8a49a")
	var stone_d := Color("7e7a72")
	ci.draw_rect(Rect2(p.x - 44 * s, p.y - 54 * s, 88 * s, 54 * s), stone)
	ci.draw_rect(Rect2(p.x + 14 * s, p.y - 54 * s, 30 * s, 54 * s), stone_d)
	for i in 6:
		for j in 3:
			var bx := p.x - 40 * s + i * 14 * s + (j % 2) * 7 * s
			ci.draw_rect(Rect2(bx, p.y - 50 * s + j * 16 * s, 11 * s, 3 * s), Color(0, 0, 0, 0.08))
	# telhado de palha
	_poly(ci, PackedVector2Array([Vector2(p.x - 58 * s, p.y - 50 * s), Vector2(p.x + 58 * s, p.y - 50 * s), Vector2(p.x + 6 * s, p.y - 100 * s), Vector2(p.x - 8 * s, p.y - 100 * s)]), Color("c9a24a"))
	_poly(ci, PackedVector2Array([Vector2(p.x + 6 * s, p.y - 100 * s), Vector2(p.x + 58 * s, p.y - 50 * s), Vector2(p.x + 20 * s, p.y - 50 * s)]), Color("a07e32"))
	for i in 7:
		var lx := p.x - 50 * s + i * 15 * s
		ci.draw_line(Vector2(lx, p.y - 52 * s), Vector2(lerpf(lx, p.x, 0.5), p.y - 76 * s), Color("8a6a2a", 0.6), 1.5)
	ci.draw_rect(Rect2(p.x - 26 * s, p.y - 32 * s, 18 * s, 32 * s), Color("5a3a26"))
	ci.draw_rect(Rect2(p.x + 20 * s, p.y - 40 * s, 16 * s, 14 * s), Color("f7e3a0") if light_on else Color("3a3430"))
	ci.draw_rect(Rect2(p.x + 27 * s, p.y - 40 * s, 2 * s, 14 * s), Color("5a3a26"))
	# chaminé
	ci.draw_rect(Rect2(p.x + 22 * s, p.y - 96 * s, 12 * s, 26 * s), stone_d)


func _oak(ci: CanvasItem, p: Vector2, s: float, leaf: Color) -> void:
	var bark := Color("5a4030")
	_poly(ci, PackedVector2Array([Vector2(p.x - 30 * s, p.y), Vector2(p.x + 30 * s, p.y), Vector2(p.x + 16 * s, p.y - 40 * s), Vector2(p.x + 14 * s, p.y - 190 * s), Vector2(p.x - 14 * s, p.y - 190 * s), Vector2(p.x - 16 * s, p.y - 40 * s)]), bark)
	_poly(ci, PackedVector2Array([Vector2(p.x + 6 * s, p.y), Vector2(p.x + 30 * s, p.y), Vector2(p.x + 16 * s, p.y - 40 * s), Vector2(p.x + 14 * s, p.y - 190 * s), Vector2(p.x + 4 * s, p.y - 190 * s)]), bark.darkened(0.3))
	ci.draw_line(Vector2(p.x, p.y - 120 * s), Vector2(p.x + 60 * s, p.y - 175 * s), bark, 12 * s)
	ci.draw_line(Vector2(p.x, p.y - 110 * s), Vector2(p.x - 64 * s, p.y - 165 * s), bark, 12 * s)
	var blobs := [Vector2(-70, -190), Vector2(0, -230), Vector2(70, -196), Vector2(-30, -176), Vector2(40, -170), Vector2(-100, -160), Vector2(100, -160)]
	for b in blobs:
		ci.draw_circle(p + b * s + Vector2(0, 8 * s), 56 * s, leaf.darkened(0.3))
	for b in blobs:
		ci.draw_circle(p + b * s, 52 * s, leaf)
	for b in blobs:
		ci.draw_circle(p + b * s + Vector2(-14, -16) * s, 24 * s, Color(leaf.lightened(0.2), 0.5))


func _stone_wall(ci: CanvasItem, y: float, x0: float, x1: float, col: Color) -> void:
	var x := x0
	var r := RandomNumberGenerator.new()
	r.seed = int(y * 3 + x0)
	ci.draw_rect(Rect2(x0, y - 22, x1 - x0, 22), col.darkened(0.3))
	while x < x1:
		var w := r.randf_range(18, 30)
		ci.draw_circle(Vector2(x + w * 0.5, y - 14), w * 0.5, col.darkened(r.randf_range(0.0, 0.2)))
		ci.draw_circle(Vector2(x + w * 0.4, y - 17), w * 0.25, Color(col.lightened(0.2), 0.5))
		x += w * 0.9


func _windmill(ci: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	_poly(ci, PackedVector2Array([Vector2(p.x - 34 * s, p.y), Vector2(p.x + 34 * s, p.y), Vector2(p.x + 22 * s, p.y - 140 * s), Vector2(p.x - 22 * s, p.y - 140 * s)]), col)
	_poly(ci, PackedVector2Array([Vector2(p.x - 30 * s, p.y - 138 * s), Vector2(p.x + 30 * s, p.y - 138 * s), Vector2(p.x, p.y - 176 * s)]), col.darkened(0.15))
	ci.draw_rect(Rect2(p.x - 6 * s, p.y - 50 * s, 12 * s, 20 * s), Color("f0c070", 0.7))


func _windmill_sails(ci: CanvasItem, hub: Vector2, s: float, col: Color, ang: float) -> void:
	for i in 4:
		var a := ang + TAU * i / 4.0
		var d := Vector2(cos(a), sin(a))
		var n := d.orthogonal()
		ci.draw_line(hub, hub + d * 110 * s, col, 4.0 * s)
		_poly(ci, PackedVector2Array([hub + d * 30 * s, hub + d * 108 * s, hub + d * 108 * s + n * 22 * s, hub + d * 30 * s + n * 22 * s]), Color(col, 0.75))
	ci.draw_circle(hub, 7 * s, col)


func _ruined_tower(ci: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	_poly(ci, PackedVector2Array([Vector2(p.x - 46 * s, p.y), Vector2(p.x + 46 * s, p.y), Vector2(p.x + 40 * s, p.y - 190 * s), Vector2(p.x + 26 * s, p.y - 200 * s), Vector2(p.x + 18 * s, p.y - 186 * s), Vector2(p.x + 6 * s, p.y - 230 * s), Vector2(p.x - 8 * s, p.y - 222 * s), Vector2(p.x - 20 * s, p.y - 240 * s), Vector2(p.x - 40 * s, p.y - 210 * s)]), col)
	ci.draw_rect(Rect2(p.x - 8 * s, p.y - 150 * s, 14 * s, 24 * s), col.darkened(0.5))
	ci.draw_rect(Rect2(p.x - 12 * s, p.y - 34 * s, 22 * s, 34 * s), col.darkened(0.5))
	for k in 4:
		ci.draw_rect(Rect2(p.x + (30 + k * 16) * s, p.y - (10 + k * 3) * s, 14 * s, (10 + k * 3) * s), col)


func _dead_tree(ci: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	_poly(ci, PackedVector2Array([Vector2(p.x - 14 * s, p.y), Vector2(p.x + 14 * s, p.y), Vector2(p.x + 6 * s, p.y - 150 * s), Vector2(p.x - 6 * s, p.y - 150 * s)]), col)
	var branches := [[Vector2(0, -150), Vector2(-70, -230)], [Vector2(0, -120), Vector2(80, -200)], [Vector2(-40, -195), Vector2(-90, -205)], [Vector2(40, -165), Vector2(70, -240)], [Vector2(0, -150), Vector2(10, -250)], [Vector2(5, -210), Vector2(-30, -260)]]
	for b in branches:
		ci.draw_line(p + b[0] * s, p + b[1] * s, col, 7.0 * s)
	# corvos pousados
	for c in [Vector2(-60, -224), Vector2(64, -236), Vector2(8, -246), Vector2(70, -198)]:
		var q: Vector2 = p + c * s
		ci.draw_circle(q + Vector2(0, -6 * s), 8 * s, col)
		ci.draw_circle(q + Vector2(-7 * s, -14 * s), 5 * s, col)
		_poly(ci, PackedVector2Array([q + Vector2(-11, -15) * s, q + Vector2(-18, -13) * s, q + Vector2(-11, -12) * s]), col)
		_poly(ci, PackedVector2Array([q + Vector2(6, -6) * s, q + Vector2(18, 2) * s, q + Vector2(6, 0) * s]), col)


func _cloud(ci: CanvasItem, p: Vector2, s: float, col := Color(1, 1, 1, 0.8)) -> void:
	var offs := [Vector2(-44, 8), Vector2(0, 0), Vector2(44, 6), Vector2(-18, -20), Vector2(22, -16)]
	for o in offs:
		ci.draw_circle(p + o * s + Vector2(0, 6 * s), 30 * s, Color(col.darkened(0.12), col.a * 0.8))
	for o in offs:
		ci.draw_circle(p + o * s, 30 * s, col)
	ci.draw_circle(p + Vector2(-10, -24) * s, 16 * s, Color(1, 1, 1, col.a * 0.5))


func _fog(ci: CanvasItem, y: float, h: float, col: Color) -> void:
	_grad_rect(ci, Rect2(0, y - h, W, h), Color(col, 0.0), col)
	_grad_rect(ci, Rect2(0, y, W, h), col, Color(col, 0.0))


func _ground_frost(ci: CanvasItem, top_y: float, amount: float) -> void:
	if amount <= 0.01:
		return
	_grad_rect(ci, Rect2(0, top_y, W, H - top_y), Color(FROST, 0.0), Color(FROST, 0.28 * amount))
	var r := RandomNumberGenerator.new()
	r.seed = 404 + region
	var n := int(140 * amount)
	for i in n:
		var p := Vector2(r.randf() * W, r.randf_range(top_y + 6, H))
		var s := r.randf_range(1.5, 4.0)
		ci.draw_line(p - Vector2(s, 0), p + Vector2(s, 0), Color(FROST, 0.7), 1.2)
		ci.draw_line(p - Vector2(0, s), p + Vector2(0, s), Color(FROST, 0.7), 1.2)
	# bordas de geada subindo pelas laterais da tela
	for side in 2:
		var x0 := 0.0 if side == 0 else W
		var dir := 1.0 if side == 0 else -1.0
		for i in int(10 * amount):
			var y := H - r.randf_range(0, 380 * amount)
			var len := r.randf_range(30, 90) * amount
			var a := r.randf_range(-0.5, 0.5)
			var tip := Vector2(x0 + dir * len * cos(a), y + len * sin(a))
			ci.draw_line(Vector2(x0, y), tip, Color(FROST, 0.35), 2.0)
			ci.draw_line(Vector2(x0, y).lerp(tip, 0.5), Vector2(x0, y).lerp(tip, 0.5) + Vector2(dir * 10, -10), Color(FROST, 0.3), 1.5)


func _board_dim(ci: CanvasItem, strength: float) -> void:
	# escurece atrás do tabuleiro (foco no jogo), bordas suaves
	_radial(ci, BOARD_C, W * 0.8, W * 0.75, Color(0.04, 0.05, 0.08, strength), Color(0.04, 0.05, 0.08, 0.0), 0.62)


# ======================================================================
# Camada estática
# ======================================================================

func _draw_static() -> void:
	var ci := static_layer
	rng.seed = 7 + region * 13
	var sky: Array = SKIES[region]
	_sky(ci, sky)
	match region:
		1:
			_draw_bosque(ci)
		2:
			_draw_colina(ci)
		_:
			_draw_pedravale(ci)
	_board_dim(ci, 0.55 if region == 2 else 0.42)
	_grad_rect(ci, Rect2(0, 0, W, 140), Color(0, 0, 0, 0.28), Color(0, 0, 0, 0))
	_grad_rect(ci, Rect2(0, H - 140, W, 140), Color(0, 0, 0, 0), Color(0, 0, 0, 0.4))


func _draw_pedravale(ci: CanvasItem) -> void:
	_glow(ci, Vector2(_x(1240), 330), 240, Color(1, 0.95, 0.75, 0.35))
	ci.draw_circle(Vector2(_x(1240), 330), 62, Color(1, 0.97, 0.82))
	# Serra Branca ao fundo
	_mountains(ci, 470, 130, 230, Color("a9c0d2"), Color("eef4f8"), 0.34 + 0.2 * frost, 11)
	_fog(ci, 470, 50, Color(0.85, 0.92, 0.95, 0.5))
	_hills(ci, 500, 30, 0.004, Color("9cc788"), 1.0)
	# ovelhas pequenas no pasto distante
	for i in 7:
		var sp := Vector2(rng.randf_range(_x(80), _x(1520)), rng.randf_range(520, 560))
		ci.draw_circle(sp, 6, Color("f2efe6"))
		ci.draw_circle(sp + Vector2(5, 0), 5, Color("f2efe6"))
		ci.draw_circle(sp + Vector2(-6, -1), 2.5, Color("3a3430"))
	_hills(ci, 590, 34, 0.006, Color("7cb36a"), 3.0, Color(1, 1, 0.8, 0.25))
	_oak(ci, Vector2(_x(1480), 690), 0.9, Color("5f9a4c"))
	_stone_house(ci, Vector2(_x(1300), 650), 0.85)
	_stone_house(ci, Vector2(_x(120), 660), 0.95)
	_stone_house(ci, Vector2(_x(300), 630), 0.6)
	_hills(ci, 690, 20, 0.008, Color("5a9450"), 5.0, Color(1, 1, 0.8, 0.2))
	_stone_wall(ci, 760, -10, W + 10, Color("9a968c"))
	_grad_rect(ci, Rect2(0, 760, W, H - 760), Color("4c8a44"), Color("2c5a2a"))
	for i in 60:
		var gp := Vector2(rng.randf() * W, rng.randf_range(770, H))
		ci.draw_line(gp, gp + Vector2(rng.randf_range(-3, 3), -rng.randf_range(6, 12)), Color("6aa85a", 0.7), 2.0)
	_ground_frost(ci, 770, frost)


func _draw_bosque(ci: CanvasItem) -> void:
	_glow(ci, Vector2(_x(330), 330), 300, Color(1, 0.8, 0.5, 0.5))
	ci.draw_circle(Vector2(_x(330), 330), 74, Color(1, 0.88, 0.62))
	_mountains(ci, 470, 150, 260, Color("b7a0a8"), Color("f6eef0"), 0.3 + 0.25 * frost, 23)
	_fog(ci, 480, 60, Color(1, 0.86, 0.66, 0.45))
	_hills(ci, 520, 36, 0.004, Color("c09a62"), 2.0)
	# bétulas distantes (pálidas)
	for i in 16:
		_birch(ci, Vector2(30 + i * 105 + rng.randf_range(-25, 25), 640), rng.randf_range(220, 290), 6.0, Color(0.86, 0.62, 0.32, 0.45), 0.6)
	_fog(ci, 610, 50, Color(1, 0.85, 0.65, 0.35))
	# riacho frio
	var river := PackedVector2Array()
	var rpoly := PackedVector2Array()
	for i in 41:
		var x := i * W / 40.0
		river.append(Vector2(x, 700 + sin(x * 0.006) * 10))
	rpoly.append_array(river)
	for i in 41:
		var x := (40 - i) * W / 40.0
		rpoly.append(Vector2(x, 716 + sin(x * 0.006 + 1.0) * 8))
	_poly(ci, rpoly, Color("6a9ab0"))
	ci.draw_polyline(river, Color(1, 1, 1, 0.45), 2.0, true)
	if frost > 0.0:
		for i in 9:
			var fx := rng.randf() * W
			_poly(ci, PackedVector2Array([Vector2(fx - 40, 702), Vector2(fx + 50, 701), Vector2(fx + 34, 712), Vector2(fx - 30, 713)]), Color(FROST, 0.75 * frost))
	_hills(ci, 712, 14, 0.007, Color("8a7a3c"), 4.0)
	# bétulas próximas, emoldurando (lados)
	for x in [40.0, 180.0, 330.0, 1250.0, 1390.0, 1540.0]:
		var hh := rng.randf_range(560, 680)
		_birch(ci, Vector2(_x(x) + rng.randf_range(-20, 20), 800), hh, 22.0, Color(0.92, 0.62, 0.18, 0.92) if int(x) % 2 == 0 else Color(0.82, 0.7, 0.22, 0.92), 0.0)
	_grad_rect(ci, Rect2(0, 780, W, H - 780), Color("7a6a30"), Color("43391a"))
	# folhas douradas no chão
	for i in 120:
		var lp := Vector2(rng.randf() * W, rng.randf_range(784, H))
		var c := Color(0.95, 0.65, 0.2, 0.8) if i % 3 else Color(0.85, 0.45, 0.15, 0.8)
		var d := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4, 7)
		_poly(ci, PackedVector2Array([lp - d, lp + d.orthogonal() * 0.5, lp + d, lp - d.orthogonal() * 0.5]), c)
	_ground_frost(ci, 784, frost)


func _draw_colina(ci: CanvasItem) -> void:
	# estrelas e lua cheia
	for i in 90:
		var sp := Vector2(rng.randf() * W, rng.randf() * 400)
		ci.draw_circle(sp, rng.randf_range(0.8, 2.2), Color(1, 1, 1, rng.randf_range(0.25, 0.9)))
	var moon := Vector2(_x(1240), 330)
	_glow(ci, moon, 260, Color(0.85, 0.9, 1.0, 0.32))
	ci.draw_circle(moon, 66, Color(0.97, 0.96, 0.9))
	ci.draw_circle(moon + Vector2(-18, -12), 13, Color(0.86, 0.85, 0.8))
	ci.draw_circle(moon + Vector2(16, 18), 9, Color(0.86, 0.85, 0.8))
	ci.draw_circle(moon + Vector2(22, -20), 6, Color(0.88, 0.87, 0.82))
	# Serra Branca nevada sob a lua
	_mountains(ci, 500, 170, 290, Color("3f3b62"), Color(0.62, 0.66, 0.86, 0.9), 0.4 + 0.2 * frost, 37)
	_fog(ci, 500, 70, Color(0.55, 0.5, 0.75, 0.45))
	_hills(ci, 560, 60, 0.003, Color("3b3358"), 1.0, Color(0.75, 0.8, 1.0, 0.25))
	_ruined_tower(ci, Vector2(_x(1450), 600), 1.0, Color("2a2440"))
	_windmill(ci, Vector2(_x(170), 610), 0.9, Color("2a2440"))
	_hills(ci, 640, 30, 0.005, Color("2b2742"), 2.2, Color(0.75, 0.8, 1.0, 0.2))
	for i in 16:
		var px := i * 105 + rng.randf_range(-20, 20)
		if px > W + 60:
			continue
		_pine(ci, Vector2(px, 720 + rng.randf_range(-20, 10)), rng.randf_range(200, 300), Color("1c2230"), 0.5 * frost)
	_dead_tree(ci, Vector2(_x(1180), 740), 1.0, Color("161420"))
	_fog(ci, 720, 60, Color(0.5, 0.5, 0.7, 0.4))
	_hills(ci, 770, 18, 0.008, Color("1a1c26"), 3.0)
	_grad_rect(ci, Rect2(0, 790, W, H - 790), Color("1c1f2a"), Color("0d0f16"))
	_ground_frost(ci, 790, frost)


# ======================================================================
# Camada animada (nuvens, neblina, moinho, capim, partículas)
# ======================================================================

func _draw_amb() -> void:
	var ci := amb_layer
	match region:
		0:
			for i in 5:
				var x := fmod(150.0 + i * 360.0 + t * (8.0 + i * 1.5), W + 300.0) - 150.0
				_cloud(ci, Vector2(x, 300 + (i % 2) * 60), 0.9 + (i % 3) * 0.25)
		1:
			for i in 3:
				var x := fmod(300.0 + i * 600.0 + t * 6.0, W + 400.0) - 200.0
				_cloud(ci, Vector2(x, 280 + i * 40), 1.1, Color(1, 0.92, 0.82, 0.55))
			# feixes de luz entre as bétulas
			for i in 4:
				var a := 0.06 + 0.035 * sin(t * 0.6 + i * 1.7)
				var x0 := (160.0 + i * 360.0) * W / 1600.0 - 80.0
				_poly(ci, PackedVector2Array([Vector2(x0, 0), Vector2(x0 + 70, 0), Vector2(x0 + 360, 800), Vector2(x0 + 200, 800)]), Color(1, 0.9, 0.6, a))
		2:
			_windmill_sails(ci, Vector2(_x(170), 610 - 150), 0.9, Color("2a2440"), t * 0.35)
			for i in 3:
				var x := fmod(i * 700.0 + t * (18.0 + i * 6.0), W + 800.0) - 400.0
				var pts := PackedVector2Array()
				for j in 24:
					var a := TAU * j / 24.0
					pts.append(Vector2(x + cos(a) * 380, 690 + i * 50 + sin(a) * 34))
				_poly(ci, pts, Color(0.62, 0.62, 0.82, 0.1))
	# capim do primeiro plano balançando (vento da Serra mais forte na Colina)
	var wind := 0.25 if region != 2 else 0.5
	var gcols: Array = [Color("3f7a3a"), Color("6a5a24"), Color("262a38")]
	var gcol: Color = gcols[region]
	for tf in tufts:
		var base := Vector2(tf.x, tf.y)
		var h: float = tf.h
		for k in 3:
			var sw := sin(t * 1.8 + tf.ph + k * 0.4) * wind
			var tip := base + Vector2((k - 1) * 6 + sw * h, -h + absf(k - 1) * 6)
			ci.draw_line(base + Vector2((k - 1) * 3, 0), tip, gcol, 3.0, true)
			if frost > 0.3:
				ci.draw_circle(tip, 1.8, Color(FROST, 0.8))
	for a in amb:
		if a.k == 1:
			var g := 0.5 + 0.5 * sin(a.ph * 2.0)
			ci.draw_circle(a.p, a.s * 3.0, Color(0.9, 1.0, 0.5, 0.12 * g))
			ci.draw_circle(a.p, a.s, Color(0.95, 1.0, 0.6, 0.8 * g))
		elif a.k == 2:
			ci.draw_circle(a.p, a.s * 1.8, Color(FROST, 0.18))
			ci.draw_circle(a.p, a.s, Color(1, 1, 1, 0.85))
		else:
			var col := Color(0.95, 0.7, 0.25, 0.85) if region == 1 else Color(0.55, 0.8, 0.4, 0.85)
			var rot: float = a.ph
			var d: Vector2 = Vector2(cos(rot), sin(rot)) * a.s
			_poly(ci, PackedVector2Array([a.p - d, a.p + d.orthogonal() * 0.5, a.p + d, a.p - d.orthogonal() * 0.5]), col)
			ci.draw_line(a.p - d, a.p + d, col.darkened(0.3), 1.0)
