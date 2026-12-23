extends Node2D
## Mapa do Ato 1 em retrato: trilha vertical que rola (fase 1 embaixo, chefe no alto),
## cabeçalho com recursos e barra de baixo com Vila, Jogar e Opções.

const UiKit = preload("res://scripts/ui_kit.gd")
const RewardShow = preload("res://scripts/reward_show.gd")
const ItemInfo = preload("res://scripts/item_info.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Dialog = preload("res://scripts/dialog.gd")
const Actor = preload("res://scripts/actor.gd")
const Meta = preload("res://scripts/meta.gd")
const BoosterPicker = preload("res://scripts/booster_picker.gd")

const REGION_NAMES := ["Pedravale", "Bosque das Bétulas", "Colina dos Uivos"]
const Lay = preload("res://scripts/lay.gd")
const STEP := 172.0        # distância vertical entre fases
const NODE_S := 1.45       # escala do desenho dos nós
const HEAD_H := 146.0
const FOOT_H := 150.0

var TOP_H := 146.0
var map_h := 5600.0
var cam := 0.0             # rolagem (0 = alto do mapa)
var cam_v := 0.0
var world: Node2D
var ground: Node2D
var pressing := false
var press_pos := Vector2.ZERO
var moved := 0.0

var main: Node
var params := {}
var nodes: Array = []
var path_pts: PackedVector2Array
var node_path_idx: Array = []
var hover := -1
var t := 0.0
var reveal := 0.0
var reveal_target := 0.0
var font: Font
var bold: Font
var fx: Node2D
var ui: CanvasLayer
var popup: Control
var popup_play: Button
var hp_bar
var coin_lbl: Label
var mats_box: HBoxContainer
var drawer: Node2D
var play_btn: Button
var vila_btn: Button
var arch: Node2D
var plank_box: StyleBox
var tip_box: StyleBoxFlat


func setup(main_node: Node, p: Dictionary) -> void:
	main = main_node
	params = p


func _ready() -> void:
	font = ThemeDB.fallback_font
	bold = UiKit.bold_font()
	plank_box = UiKit.button_box("wood", 0)
	tip_box = UiKit.sb(Color("f5e7c6"), Color("6e5234"), 2, 8, 4.0)
	TOP_H = Lay.top() + HEAD_H
	var total := GameData.stages.size()
	var foot := FOOT_H + Lay.bottom()
	# fases difíceis pedem mais espaço embaixo (estrelas + faixa "DIFÍCIL")
	var up := [0.0]
	for i in range(1, total):
		up.append(up[i - 1] + STEP + (62.0 if bool(GameData.stage(i + 1).hard) else 0.0))
	map_h = maxf(Lay.h(), TOP_H + 300.0 + up[total - 1] + foot + 190.0)
	for i in total:
		nodes.append(Vector2(Lay.CX + sin(i * 0.85 + 0.5) * 262.0, map_h - foot - 190.0 - up[i]))
	_build_path()
	world = Node2D.new()
	add_child(world)
	ground = Node2D.new()
	world.add_child(ground)
	ground.draw.connect(_draw_ground)
	drawer = Node2D.new()
	world.add_child(drawer)
	drawer.draw.connect(_draw_map)
	var unl: int = int(params.get("unlocked", 0))
	var cur := GameData.unlocked
	# Arch em miniatura em cima da fase atual
	if not GameData.act_done:
		arch = Actor.new()
		arch.look = "arch"
		arch.scale = Vector2(0.44, 0.44)
		arch.bob_amp = 1.5
		world.add_child(arch)
		var at := unl if unl > 0 else cur
		arch.position = _arch_spot(maxi(at - 1, 1) if unl > 0 else at)
	fx = Fx.new()
	world.add_child(fx)
	if unl > 0:
		reveal = node_path_idx[maxi(unl - 2, 0)]
	else:
		reveal = node_path_idx[cur - 1]
	reveal_target = node_path_idx[cur - 1]
	_focus(maxi(unl - 1, 1) if unl > 0 else cur)
	_build_ui()
	Sfx.play_music("calm")
	if unl > 0:
		_animate_unlock(unl)
	if params.get("story", "") == "end":
		_show_story("end")
	else:
		_check_region_intro(unl if unl > 0 else cur)
		_maybe_tip()


func _arch_spot(n: int) -> Vector2:
	var p: Vector2 = nodes[clampi(n, 1, nodes.size()) - 1]
	return p + Vector2(-6, -_radius(n) * NODE_S + 8)


func _focus(n: int) -> void:
	_set_cam(nodes[clampi(n, 1, nodes.size()) - 1].y - Lay.h() * 0.56)


func _set_cam(y: float) -> void:
	cam = clampf(y, 0.0, map_h - Lay.h())
	world.position.y = -cam


func _build_path() -> void:
	path_pts = PackedVector2Array()
	node_path_idx = []
	for i in nodes.size() - 1:
		var p0: Vector2 = nodes[maxi(i - 1, 0)]
		var p3: Vector2 = nodes[mini(i + 2, nodes.size() - 1)]
		node_path_idx.append(float(path_pts.size()))
		for k in 12:
			path_pts.append(_catmull(p0, nodes[i], nodes[i + 1], p3, k / 12.0))
	path_pts.append(nodes[nodes.size() - 1])
	node_path_idx.append(float(path_pts.size() - 1))


func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, tt: float) -> Vector2:
	var t2 := tt * tt
	var t3 := t2 * tt
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * tt + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _animate_unlock(n: int) -> void:
	await get_tree().create_timer(0.5).timeout
	var tw := create_tween()
	tw.tween_property(self, "reveal", reveal_target, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var to := clampf(nodes[n - 1].y - Lay.h() * 0.56, 0.0, map_h - Lay.h())
	create_tween().tween_method(_set_cam, cam, to, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if arch:
		var tw2 := create_tween()
		tw2.tween_property(arch, "position", _arch_spot(n) + Vector2(0, -50), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw2.tween_property(arch, "position", _arch_spot(n), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tw.finished
	var p: Vector2 = nodes[n - 1]
	fx.ring(p, UiKit.GOLD, 120, 10, 0.5)
	fx.burst(p, UiKit.GOLD, 26, 380, 11, 0.8)
	fx.sparkles(p, Color(1, 0.95, 0.7), 16, 60)
	fx.text(p + Vector2(0, -110), "Nova fase!", UiKit.GOLD, 34, 1.4)
	Sfx.play("fanfare")


func _process(delta: float) -> void:
	t += delta
	if not pressing and absf(cam_v) > 4.0:
		_set_cam(cam + cam_v * delta)
		cam_v *= exp(-3.6 * delta)
	drawer.queue_redraw()


func _radius(n: int) -> float:
	return 44.0 if bool(GameData.stage(n).hard) else 34.0


## Arrastar rola o mapa (com inércia); toque curto escolhe a fase.
func _unhandled_input(event: InputEvent) -> void:
	if popup != null:
		pressing = false
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_set_cam(cam - 120.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_set_cam(cam + 120.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressing = true
				press_pos = event.position
				moved = 0.0
				cam_v = 0.0
				hover = _node_at(event.position)
			elif pressing:
				pressing = false
				var h := hover
				hover = -1
				if moved < 24.0 and h >= 0:
					cam_v = 0.0
					_tap(h)
	elif event is InputEventMouseMotion and pressing:
		var dy: float = event.relative.y
		moved = maxf(moved, event.position.distance_to(press_pos))
		if moved >= 24.0:
			hover = -1
			_set_cam(cam - dy)
			cam_v = lerpf(cam_v, clampf(-event.velocity.y, -5000.0, 5000.0), 0.5)


func _node_at(screen: Vector2) -> int:
	var p := screen - world.position
	for i in nodes.size():
		if p.distance_to(nodes[i]) < _radius(i + 1) * NODE_S + 16.0:
			return i
	return -1


func _tap(i: int) -> void:
	var n := i + 1
	if n <= GameData.unlocked:
		Sfx.play("click")
		_open_stage(n)
	else:
		Sfx.play("nope", 1.0, -6.0)
		fx.text(nodes[i] + Vector2(0, -90), "Vença a fase %d primeiro" % GameData.unlocked, Color(1, 0.92, 0.85), 26, 1.3)


# ---------------- desenho ----------------

func _band_poly(y0: float, y1: float, phase: float, c0: Color, c1: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var steps := 32
	for i in steps + 1:
		var x := 900.0 * i / steps
		pts.append(Vector2(x, y0 + sin(x * 0.006 + phase) * 14.0 + sin(x * 0.017 + phase * 2.0) * 6.0))
		cols.append(c0)
	pts.append(Vector2(900, y1))
	cols.append(c1)
	pts.append(Vector2(0, y1))
	cols.append(c1)
	ground.draw_polygon(pts, cols)


## Fronteira (y) entre a região r e a de baixo; a região 2 vai até o alto do mapa.
func _region_top(r: int) -> float:
	var last := (r + 1) * 10 - 1
	if last + 1 >= nodes.size():
		return -40.0
	return (nodes[last].y + nodes[last + 1].y) * 0.5


func _region_at(y: float) -> int:
	for r in 2:
		if y > _region_top(r):
			return r
	return 2


## Parte parada do mapa (regiões, árvores, placas, trilha): desenhada uma vez só.
func _draw_ground() -> void:
	var d := ground
	var bands := [[Color("8ccb72"), Color("5f9f52")], [Color("d3ae62"), Color("9a7a3e")], [Color("4a4268"), Color("2b2742")]]
	for r in [2, 1, 0]:
		var y0 := _region_top(r)
		var y1: float = map_h + 40.0 if r == 0 else _region_top(r - 1) + 60.0
		if r < 2:
			_band_poly(y0 - 8.0, y1, r * 1.7, Color(0, 0, 0, 0.18), Color(0, 0, 0, 0.18))
		_band_poly(y0, y1, r * 1.7, bands[r][0], bands[r][1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 330:
		var p := Vector2(rng.randf() * 900, rng.randf_range(40, map_h))
		var sz := rng.randf_range(1.05, 1.7)
		var close := false
		for k in range(0, path_pts.size(), 3):
			if p.distance_to(path_pts[k]) < 104 or (p + Vector2(0, -60)).distance_to(path_pts[k]) < 104:
				close = true
				break
		if close or _in_sign(p):
			continue
		var row := _region_at(p.y - 20.0)
		d.draw_circle(p + Vector2(0, 4), 18 * sz, Color(0, 0, 0, 0.12))
		if row == 0:
			d.draw_circle(p, 20 * sz, Color("4f8a48"))
			d.draw_circle(p + Vector2(-6, -7) * sz, 12 * sz, Color("6fae5e"))
			d.draw_circle(p + Vector2(8, -2) * sz, 9 * sz, Color("5c9a50"))
		elif row == 1:
			d.draw_rect(Rect2(p.x - 4 * sz, p.y - 44 * sz, 8 * sz, 44 * sz), Color("ece8dc"))
			d.draw_line(p + Vector2(-4, -30) * sz, p + Vector2(0, -30) * sz, Color("3a3a36"), 2.0)
			d.draw_line(p + Vector2(0, -16) * sz, p + Vector2(4, -16) * sz, Color("3a3a36"), 2.0)
			d.draw_circle(p + Vector2(0, -50) * sz, 22 * sz, Color(0.86, 0.6, 0.22))
			d.draw_circle(p + Vector2(-7, -56) * sz, 11 * sz, Color(0.95, 0.72, 0.3))
		else:
			d.draw_colored_polygon(PackedVector2Array([p + Vector2(-24, 0) * sz, p + Vector2(24, 0) * sz, p + Vector2(0, -64) * sz]), Color("1d2a2c"))
			d.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -30) * sz, p + Vector2(0, -30) * sz, p + Vector2(0, -64) * sz]), Color("2c3d40"))
	for r in 3:
		_draw_sign(_sign_rect(r), REGION_NAMES[r], r)
	d.draw_polyline(path_pts, Color(0, 0, 0, 0.25), 44, true)
	d.draw_polyline(path_pts, Color("5a4228"), 36, true)
	d.draw_polyline(path_pts, Color("8a6a40"), 26, true)


func _draw_map() -> void:
	var d := drawer
	var lo := cam - 120.0
	var hi := cam + Lay.h() + 120.0
	var k := int(reveal)
	for i in range(0, path_pts.size(), 4):
		if i > k and path_pts[i].y > lo and path_pts[i].y < hi:
			d.draw_circle(path_pts[i], 3.5, Color(0.25, 0.17, 0.08, 0.55))
	if k > 0:
		var done := path_pts.slice(0, mini(k + 1, path_pts.size()))
		if done.size() >= 2:
			d.draw_polyline(done, Color("8a5a12"), 23, true)
			d.draw_polyline(done, Color("eab84a"), 16, true)
			d.draw_polyline(done, Color("fff2c0", 0.8), 4, true)
	for i in nodes.size():
		if nodes[i].y > lo and nodes[i].y < hi:
			_draw_node(i)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _sign_rect(r: int) -> Rect2:
	var w := bold.get_string_size(REGION_NAMES[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 52.0
	var p: Vector2 = nodes[mini(r * 10, nodes.size() - 1)]
	return Rect2(900.0 - 26.0 - w if p.x < Lay.CX else 26.0, p.y + 34.0, w, 60)


func _in_sign(p: Vector2) -> bool:
	for r in 3:
		if _sign_rect(r).grow(30).has_point(p) or _sign_rect(r).grow(30).has_point(p + Vector2(0, -50)):
			return true
	return false


func _draw_sign(rc: Rect2, txt: String, r: int) -> void:
	var d := ground
	for sx in [rc.position.x + 16, rc.end.x - 20]:
		d.draw_rect(Rect2(sx, rc.end.y - 6, 5, 26), Color("4a2f17"))
	d.draw_style_box(plank_box, rc)
	var pos := Vector2(rc.position.x + 26, rc.position.y + rc.size.y * 0.5 + 8)
	d.draw_string_outline(bold, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 8, Color("3a2110"))
	d.draw_string(bold, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("fff8e6"))
	var region_done := GameData.unlocked > (r + 1) * 10 - (1 if r == 0 else 0) or GameData.act_done
	if region_done:
		d.draw_circle(Vector2(rc.end.x - 2, rc.position.y + 2), 11, Color("1d4413"))
		d.draw_circle(Vector2(rc.end.x - 2, rc.position.y + 2), 9, Color("4c9a38"))
		d.draw_polyline(PackedVector2Array([Vector2(rc.end.x - 7, rc.position.y + 2), Vector2(rc.end.x - 3, rc.position.y + 6), Vector2(rc.end.x + 3, rc.position.y - 3)]), Color.WHITE, 2.5, true)


func _draw_node(i: int) -> void:
	var d := drawer
	var n := i + 1
	# desenha em volta da origem, na escala dos nós
	d.draw_set_transform(nodes[i], 0.0, Vector2(NODE_S, NODE_S))
	var p := Vector2.ZERO
	var r := _radius(n)
	var hard: bool = GameData.stage(n).hard
	var locked := n > GameData.unlocked
	var cur := n == GameData.unlocked and not GameData.act_done
	var s := GameData.stage_stars(n)
	var sc := 1.1 if i == hover and not locked else 1.0
	if cur:
		sc *= 1.0 + 0.04 * sin(t * 4.0)
	r *= sc
	# sombra
	d.draw_circle(p + Vector2(0, 7), r + 2, Color(0, 0, 0, 0.32))
	if cur:
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		d.draw_circle(p, r + 14 + 8 * pulse, Color(1, 0.85, 0.3, 0.16 + 0.14 * pulse))
		d.draw_arc(p, r + 9 + 5 * pulse, 0, TAU, 48, Color(1, 0.92, 0.55, 0.85 - 0.5 * pulse), 3.0, true)
	if hard and not locked:
		# coroa de espinhos (fase difícil)
		var spikes := PackedVector2Array()
		for k in 24:
			var a := TAU * k / 24.0 + t * 0.15
			var rr := r + (13.0 if k % 2 == 0 else 3.0)
			spikes.append(p + Vector2.from_angle(a) * rr)
		d.draw_colored_polygon(spikes, Color("5a140a"))
	var fill: Color
	var rim: Color
	if locked:
		fill = Color("77736a") if not hard else Color("7a5a52")
		rim = Color("4a4740")
	elif hard:
		fill = Color("c4432e")
		rim = Color("5a140a")
	elif cur:
		fill = Color("eeae36")
		rim = Color("6b3c05")
	else:
		fill = Color("4c9a38") if s > 0 else Color("eeae36")
		rim = Color("1d4413") if s > 0 else Color("6b3c05")
	# disco com base 3D
	d.draw_circle(p + Vector2(0, 4), r, rim)
	d.draw_circle(p, r, rim)
	d.draw_circle(p + Vector2(0, -1), r - 3, fill.darkened(0.15))
	d.draw_circle(p + Vector2(0, -3), r - 6, fill)
	d.draw_arc(p + Vector2(0, -3), r - 9, PI * 1.1, PI * 1.75, 16, Color(1, 1, 1, 0.35 if not locked else 0.15), 4.0, true)
	if locked:
		var lc := Color("d9d3c4")
		d.draw_arc(p + Vector2(0, -8), 8.5, PI, TAU, 14, lc, 4.5, true)
		d.draw_rect(Rect2(p + Vector2(-12, -8), Vector2(24, 18)), lc)
		d.draw_circle(p + Vector2(0, 0), 3.2, Color("4a4740"))
		d.draw_rect(Rect2(p + Vector2(-1.2, 0), Vector2(2.4, 6)), Color("4a4740"))
	else:
		var txt := str(n)
		var fsz := 30 if not hard else 34
		var w := bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var tp := p + Vector2(-w * 0.5, fsz * 0.36 - 3)
		d.draw_string_outline(bold, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 8, rim.darkened(0.3))
		d.draw_string(bold, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)
	# selo de história (vem das chaves de STORY)
	if GameData.STORY.has("m%d" % n) and not locked:
		var sp := p + Vector2(r * 0.78, -r * 0.78)
		var seen := GameData.seen_story.has("m%d" % n)
		d.draw_circle(sp + Vector2(0, 2), 13, Color(0, 0, 0, 0.35))
		d.draw_rect(Rect2(sp + Vector2(-10, -12), Vector2(20, 24)), Color("4a2f17"))
		d.draw_rect(Rect2(sp + Vector2(-8, -10), Vector2(16, 20)), Color("f5e7c6"))
		for li in 3:
			d.draw_line(sp + Vector2(-5, -5 + li * 5), sp + Vector2(5, -5 + li * 5), Color("7a5230"), 1.6)
		if not seen:
			d.draw_circle(sp + Vector2(8, 10), 6 + sin(t * 5.0), Color("e5484d"))
	# estrelas / rótulo difícil
	if not locked:
		var by := r + 15.0
		d.draw_style_box(_pill(), Rect2(p + Vector2(-34, by - 12), Vector2(68, 24)))
		for si in 3:
			Widgets.draw_star(d, p + Vector2((si - 1) * 21, by), 9.5, si < s)
	if hard:
		var ty := r + (40.0 if not locked else 14.0)
		var tw := bold.get_string_size("DIFÍCIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var rc := Rect2(p + Vector2(-tw * 0.5 - 10, ty - 10), Vector2(tw + 20, 22))
		d.draw_colored_polygon(PackedVector2Array([rc.position + Vector2(-10, 0), rc.position, rc.position + Vector2(0, rc.size.y), rc.position + Vector2(-10, rc.size.y), rc.position + Vector2(-4, rc.size.y * 0.5)]), Color("7a1d10"))
		d.draw_colored_polygon(PackedVector2Array([Vector2(rc.end.x + 10, rc.position.y), Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.end.x + 10, rc.end.y), Vector2(rc.end.x + 4, rc.position.y + rc.size.y * 0.5)]), Color("7a1d10"))
		d.draw_rect(rc, Color("c4432e") if not locked else Color("8a5a52"))
		d.draw_string_outline(bold, rc.position + Vector2(10, 16), "DIFÍCIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color("5a140a"))
		d.draw_string(bold, rc.position + Vector2(10, 16), "DIFÍCIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


var _pill_box: StyleBoxFlat


func _pill() -> StyleBoxFlat:
	if _pill_box == null:
		_pill_box = UiKit.sb(Color(0.12, 0.08, 0.04, 0.72), Color(0, 0, 0, 0), 0, 12, 0.0)
		_pill_box.shadow_size = 0
	return _pill_box


func _draw_topbar(d: Control) -> void:
	d.draw_rect(Rect2(0, 0, 900, TOP_H + 6), Color(0, 0, 0, 0.3))
	d.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(900, 0), Vector2(900, TOP_H), Vector2(0, TOP_H)]), PackedColorArray([Color("3a2716"), Color("3a2716"), Color("24180d"), Color("24180d")]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 16:
		var y := rng.randf_range(6, TOP_H - 8)
		d.draw_line(Vector2(0, y), Vector2(900, y + rng.randf_range(-3, 3)), Color(0, 0, 0, 0.12), rng.randf_range(1, 3))
	d.draw_rect(Rect2(0, TOP_H - 5, 900, 5), Color("c9a54a"))
	d.draw_rect(Rect2(0, TOP_H, 900, 2), Color("3a2110"))


func _draw_foot(d: Control) -> void:
	var y := Lay.h() - Lay.bottom() - FOOT_H
	d.draw_polygon(PackedVector2Array([Vector2(0, y - 50), Vector2(900, y - 50), Vector2(900, Lay.h()), Vector2(0, Lay.h())]),
		PackedColorArray([Color(0.08, 0.05, 0.02, 0.0), Color(0.08, 0.05, 0.02, 0.0), Color(0.08, 0.05, 0.02, 0.92), Color(0.08, 0.05, 0.02, 0.92)]))


# ---------------- interface ----------------

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	var back := Control.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.draw.connect(func(): _draw_topbar(back); _draw_foot(back))
	root.add_child(back)
	var y0 := Lay.top()
	var title := UiKit.label("Pena & Corda", 38, UiKit.GOLD, 8)
	title.position = Vector2(24, y0 + 8)
	root.add_child(title)
	# moedas e estrelas (os materiais ficam na Vila)
	var res := UiKit.hbox(10, false)
	res.alignment = BoxContainer.ALIGNMENT_END
	res.position = Vector2(400, y0 + 14)
	res.size = Vector2(480, 50)
	root.add_child(res)
	mats_box = res
	var coin_chip := Widgets.chip(4, GameData.coins, "", "", UiKit.GOLD, 22)
	res.add_child(coin_chip)
	coin_lbl = coin_chip.lbl
	res.add_child(Widgets.chip(Widgets.IC_STAR, "%d/%d" % [GameData.total_stars(), GameData.stages.size() * 3], "", "", UiKit.GOLD, 22))
	# vida
	var hp_row := UiKit.hbox(10, false)
	hp_row.position = Vector2(24, y0 + 80)
	root.add_child(hp_row)
	var heart := Widgets.icon(Widgets.IC_HEART, 15)
	heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_row.add_child(heart)
	hp_bar = Widgets.bar(Vector2(792, 44), Color("43c159"))
	hp_bar.max_v = GameData.max_hp()
	hp_bar.low_warn = 0.4
	hp_bar.set_value(GameData.hp, true)
	hp_row.add_child(hp_bar)
	# barra de baixo: Vila, Jogar, Opções
	var by := Lay.h() - Lay.bottom() - FOOT_H + 14.0
	vila_btn = UiKit.button("Vila", Vector2(186, 84), false, 26)
	vila_btn.position = Vector2(16, by + 4)
	vila_btn.pressed.connect(func(): main.goto_village())
	root.add_child(vila_btn)
	var cfg := UiKit.button("Opções", Vector2(186, 84), false, 24)
	cfg.position = Vector2(698, by + 4)
	cfg.pressed.connect(func(): main.open_settings())
	root.add_child(cfg)
	var nxt := mini(GameData.unlocked, GameData.stages.size())
	play_btn = UiKit.button("Jogar fase %d" % nxt, Vector2(464, 90), true, 34)
	play_btn.position = Vector2(218, by)
	play_btn.pressed.connect(func(): _open_stage(mini(GameData.unlocked, GameData.stages.size())))
	root.add_child(play_btn)
	play_btn.resized.connect(_pulse_play, CONNECT_ONE_SHOT)
	var alert := Meta.village_alert()
	if alert != "":
		# selo verde ("comprar/melhorar/pegar") preso ao botão da Vila
		vila_btn.tooltip_text = alert + ""
		var badge := PanelContainer.new()
		badge.theme_type_variation = "ChipDone"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(UiKit.label(alert.trim_suffix("!").split(" ")[0] + "!", 15, Color.WHITE, 4, HORIZONTAL_ALIGNMENT_CENTER, true))
		vila_btn.add_child(badge)
		badge.position = Vector2(14, -30)
		var tw := badge.create_tween().set_loops()
		tw.tween_property(badge, "modulate:a", 0.55, 0.6)
		tw.tween_property(badge, "modulate:a", 1.0, 0.6)
	UiKit.keys(self, {
		KEY_ENTER: _key.bind(play_btn), KEY_SPACE: _key.bind(play_btn),
		KEY_V: _key.bind(vila_btn), KEY_O: _key.bind(cfg),
	})


func _key(b: Button) -> void:
	if popup == null:
		UiKit.activate(b)


func _pulse_play() -> void:
	if GameData.act_done:
		return
	var tw := play_btn.create_tween().set_loops()
	tw.tween_interval(1.2)
	tw.tween_callback(func(): play_btn.pivot_offset = play_btn.size / 2.0)
	tw.tween_property(play_btn, "scale", Vector2(1.06, 1.06), 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(play_btn, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK)


func _maybe_tip() -> void:
	await get_tree().create_timer(1.2).timeout
	if popup != null or not is_inside_tree():
		return
	if GameData.unlocked <= 1:
		UiKit.tip(ui, "tip_map_play", "Comece por aqui! Toque em Jogar para a fase 1.", Vector2(450, Lay.h() - Lay.bottom() - FOOT_H), false)
		return
	var alert := Meta.village_alert()
	if alert != "":
		UiKit.tip(ui, "tip_village", "%s Visite a Vila (selo verde) para fortalecer Arch." % alert, Vector2(110, Lay.h() - Lay.bottom() - FOOT_H - 16), false)
	elif GameData.hp < GameData.max_hp() * 0.4:
		UiKit.tip(ui, "tip_low_hp", "A vida de Arch não volta sozinha. Descanse na Estalagem da Vila.", Vector2(450, TOP_H), true)


func _stage_rewards(n: int) -> Dictionary:
	var first := GameData.stage_stars(n) == 0
	var coins := 8 + 2 * n + ((15 + n) if first else 0)
	return {"coins": coins, "first": first}


func _open_stage(n: int) -> void:
	if popup:
		return
	var st := GameData.stage(n)
	var hard := bool(st.hard)
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	popup = Control.new()
	popup.theme = UiKit.get_theme()
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(popup)
	UiKit.dim(popup, 0.6, _close_popup)
	var win := UiKit.window(str(st.title), 850, "danger" if hard else "gold", 32)
	var cc := UiKit.center_in(popup, win)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 10)
	# cabeçalho: fase, região e estrelas
	var region: String = REGION_NAMES[GameData.region_of(n)]
	v.add_child(UiKit.ink("Fase %d · %s" % [n, region], 19, UiKit.INK_SOFT))
	var stw = Widgets.Stars.new()
	stw.count = 3
	stw.lit = GameData.stage_stars(n)
	stw.star_size = 32
	stw.custom_minimum_size = Vector2(300, 80)
	v.add_child(stw)
	# dificuldade
	var diff := UiKit.hbox(10)
	v.add_child(diff)
	if hard:
		var b := PanelContainer.new()
		b.theme_type_variation = "BadgeAlert"
		b.add_child(UiKit.label("FASE DIFÍCIL", 18, Color.WHITE, 4, HORIZONTAL_ALIGNMENT_CENTER, true))
		diff.add_child(b)
		diff.add_child(Widgets.chip(Widgets.IC_MOVES, "%d jogadas" % int(st.moves), "", "", Color.WHITE, 19))
	else:
		var lvl := "Tranquila" if n <= 3 else "Normal"
		diff.add_child(UiKit.ink("%s  ·  sem limite de jogadas" % lvl, 19, UiKit.P_BUY, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UiKit.divider(740))
	# inimigos com mini-retrato
	v.add_child(UiKit.ink("Inimigos", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
	var foes := UiKit.hbox(8)
	v.add_child(foes)
	var counted := {}
	var order := []
	for id in st.enemies:
		if not counted.has(id):
			order.append(id)
		counted[id] = int(counted.get(id, 0)) + 1
	for id in order:
		var e := GameData.enemy_stats(id, n)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.custom_minimum_size = Vector2(minf(330.0, 752.0 / order.size()), 0)
		var cw := col.custom_minimum_size.x
		foes.add_child(col)
		var pc := CenterContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(pc)
		var boss := bool(e.get("boss", false))
		var por := Widgets.portrait(str(e["look"]), 128.0 if not boss else 148.0, boss)
		pc.add_child(por)
		if int(counted[id]) > 1:
			var cnt := PanelContainer.new()
			cnt.theme_type_variation = "Badge"
			cnt.add_child(UiKit.label("x%d" % int(counted[id]), 16, UiKit.GOLD, 3, HORIZONTAL_ALIGNMENT_CENTER, true))
			por.add_child(cnt)
			cnt.position = Vector2(por.custom_minimum_size.x - 26, -6)
		var nm := UiKit.wrap(UiKit.ink(str(e["name"]), 19, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true), cw)
		col.add_child(nm)
		col.add_child(UiKit.ink("Vida %d" % int(e["hp"]), 16, UiKit.INK_SOFT))
		if int(e["every"]) <= 0:
			col.add_child(UiKit.ink("Não ataca", 16, UiKit.P_BUY))
		else:
			col.add_child(UiKit.wrap(UiKit.ink("Ataca %d a cada %d turnos" % [int(e["atk"]), int(e["every"])], 16, UiKit.P_LACK), cw))
		# o que este bicho solta (sempre o mesmo item)
		var dr := UiKit.hbox(4)
		col.add_child(dr)
		dr.add_child(UiKit.ink("solta", 16, UiKit.INK_SOFT))
		dr.add_child(Widgets.icon(0, 15, str(e["drop"])))
		dr.add_child(UiKit.ink("x%d" % GameData.drop_amount(e, n), 17, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	# objetivos
	v.add_child(UiKit.divider(740))
	var obj := UiKit.flow(12)
	v.add_child(obj)
	obj.add_child(UiKit.ink("Objetivo:", 19, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	obj.add_child(Widgets.chip(Widgets.IC_SWORD, "Vencer %d" % st.enemies.size() if st.enemies.size() > 1 else "Vencer", "", "", UiKit.CREAM, 18))
	if int(st.ice) > 0:
		obj.add_child(Widgets.chip(Widgets.IC_ICE, "%d gelos" % int(st.ice), "", "", Color("cfeaff"), 18, "Quebre o gelo fazendo conjuntos ao lado das peças congeladas."))
	if int(st.collect) > 0:
		obj.add_child(Widgets.chip(Widgets.IC_ACORN, "%d bolotas" % int(st.collect), "", "", UiKit.GOLD, 18, "Leve as Bolotas Douradas até o fundo do tabuleiro."))
	# recompensas: quantidade exata, do mínimo (1 estrela) ao máximo (3 estrelas)
	var rw := _stage_rewards(n)
	v.add_child(UiKit.divider(740))
	v.add_child(UiKit.ink("Você ganha", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
	var rew := UiKit.hbox(14)
	v.add_child(rew)
	rew.add_child(Widgets.tile("coins", "%d+" % int(rw["coins"]), 0, 100.0, Callable(), true))
	var rg := GameData.stage_range(n)
	for k in rg:
		var lo := int(rg[k][0])
		var hi := int(rg[k][1])
		rew.add_child(Widgets.tile(k, ("%d a %d" % [lo, hi]) if lo != hi else str(hi), 0, 100.0, _item_info.bind(k), true))
	v.add_child(UiKit.ink("1 estrela = mínimo  ·  3 estrelas = máximo", 16, UiKit.INK_SOFT))
	if bool(rw["first"]):
		v.add_child(UiKit.ink("Bônus de primeira vitória incluído!", 16, UiKit.P_ACTION, HORIZONTAL_ALIGNMENT_CENTER, true))
	# consumíveis, habilidades dos inimigos e sequência (do meta-jogo), sobre couro para manter o contraste
	var picker = BoosterPicker.new()
	picker.setup(n)
	var pbox := PanelContainer.new()
	pbox.add_theme_stylebox_override("panel", UiKit.leather_box(8.0))
	pbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pbox.add_child(picker)
	v.add_child(pbox)
	# o _ready do picker já rodou no add_child acima: decide a visibilidade agora
	pbox.visible = picker.get_child_count() > 0
	if GameData.hp < GameData.max_hp() * 0.4:
		v.add_child(UiKit.ink("Vida baixa (%d/%d). Descanse na Vila antes!" % [int(GameData.hp), int(GameData.max_hp())], 19, UiKit.P_LACK, HORIZONTAL_ALIGNMENT_CENTER, true))
	if GameData.stage_stars(n) > 0:
		var fr := UiKit.hbox(12)
		v.add_child(fr)
		var fo := GameData.folego_now()
		var qb := UiKit.button("Colheita rápida", Vector2(370, 66), false, 23, "buy")
		qb.disabled = fo <= 0
		qb.pressed.connect(_quick.bind(n))
		fr.add_child(qb)
		fr.add_child(Widgets.icon(0, 17, "folego"))
		fr.add_child(UiKit.wrap(UiKit.ink("%d/%d fôlego\n%s" % [fo, GameData.FOLEGO_MAX, "" if fo >= GameData.FOLEGO_MAX else GameData.folego_wait()], 17, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true), 230.0))
	var btns := UiKit.hbox(16)
	v.add_child(btns)
	var close := UiKit.button("Fechar", Vector2(230, 74), false, 24)
	close.pressed.connect(_close_popup)
	btns.add_child(close)
	UiKit.add_keycap(close, "Esc")
	popup_play = UiKit.button("Jogar  ▸", Vector2(400, 74), true, 32)
	popup_play.pressed.connect(_play.bind(n))
	btns.add_child(popup_play)
	UiKit.add_keycap(popup_play, "Enter")
	UiKit.keys(popup, {KEY_ESCAPE: close, KEY_ENTER: popup_play, KEY_SPACE: popup_play})
	UiKit.pop_in(win)


func _item_info(k: String) -> void:
	ItemInfo.open(self, k, main)


## Colheita rápida: gasta 1 de fôlego e entrega na hora os itens da fase, sem jogar de novo.
func _quick(n: int) -> void:
	var got: Dictionary = preload("res://scripts/meta.gd").quick_farm(n)
	if got.is_empty():
		Sfx.play("nope")
		return
	var stars := GameData.stage_stars(n)
	var r = RewardShow.open(self, got, false, "Colheita rápida", "%s · com %d %s" % [GameData.stage(n).title, stars, "estrela" if stars == 1 else "estrelas"])
	r.closed.connect(func():
		_close_popup()
		_open_stage(n))


func _play(n: int) -> void:
	if popup_play:
		popup_play.disabled = true
	main.goto_battle(n)


func _dim_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_close_popup()


func _close_popup() -> void:
	if popup:
		popup.get_parent().queue_free()
		popup = null
		popup_play = null


func _show_story(key: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var dlg = Dialog.new()
	dlg.setup(GameData.STORY[key])
	layer.add_child(dlg)
	await dlg.finished
	layer.queue_free()
	GameData.seen_story[key] = true
	GameData.save_game()
	if key == "end":
		fx.text(Vector2(450, cam + Lay.h() * 0.5), "Obrigado por jogar o Ato 1!", UiKit.GOLD, 48, 3.0)
		Sfx.play("win")


# ---------------- bandeira de região (primeira vez) ----------------

func _check_region_intro(n: int) -> void:
	var r := GameData.region_of(n)
	var key := "r%d" % r
	if GameData.seen_story.has(key) or r >= GameData.REGION_INTRO.size() or GameData.act_done:
		return
	if GameData.autotest and not GameData.args.has("banner"):
		return
	GameData.seen_story[key] = true
	GameData.save_game()
	await get_tree().create_timer(1.6 if n > 1 else 0.6).timeout
	var info: Dictionary = GameData.REGION_INTRO[r]
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.01, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var by := Lay.h() * 0.34
	bg.position = Vector2(0, by)
	bg.size = Vector2(900, 300)
	layer.add_child(bg)
	for y in [0.0, 294.0]:
		var line := ColorRect.new()
		line.color = Color("c9a54a")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.position = Vector2(0, y)
		line.size = Vector2(900, 6)
		bg.add_child(line)
	var banner := VBoxContainer.new()
	banner.theme = UiKit.get_theme()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.alignment = BoxContainer.ALIGNMENT_CENTER
	banner.position = Vector2(30, by + 30)
	banner.size = Vector2(840, 240)
	layer.add_child(banner)
	banner.add_child(UiKit.label("— Nova região —", 22, Color(1, 0.95, 0.85, 0.8), 4, HORIZONTAL_ALIGNMENT_CENTER))
	banner.add_child(UiKit.label(str(info["title"]), 60, UiKit.GOLD, 9, HORIZONTAL_ALIGNMENT_CENTER))
	var txt := UiKit.label(str(info["text"]), 24, UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_CENTER)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_child(txt)
	banner.modulate.a = 0.0
	bg.modulate.a = 0.0
	Sfx.play("fanfare", 0.8, -6.0)
	var tw := layer.create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(bg, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(banner, "position:y", by + 14.0, 3.8)
	tw.tween_interval(0.1)
	tw.tween_property(banner, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(bg, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)
