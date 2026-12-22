extends Node2D
## Mapa do Ato 1: trilha com 30 fases, progresso, estrelas e acesso à Vila.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Dialog = preload("res://scripts/dialog.gd")
const Actor = preload("res://scripts/actor.gd")
const Meta = preload("res://scripts/meta.gd")
const BoosterPicker = preload("res://scripts/booster_picker.gd")

const REGION_NAMES := ["Pedravale", "Bosque das Bétulas", "Colina dos Uivos"]
const ROW_Y := [262.0, 492.0, 722.0]
const TOP_H := 112.0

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
	for i in GameData.stages.size():
		var row := i / 10
		var col := i % 10
		var x := 170.0 + col * 140.0 if row % 2 == 0 else 1430.0 - col * 140.0
		var y: float = ROW_Y[row] + sin(col * 1.3 + row) * 20.0
		nodes.append(Vector2(x, y))
	_build_path()
	drawer = Node2D.new()
	add_child(drawer)
	drawer.draw.connect(_draw_map)
	var unl: int = int(params.get("unlocked", 0))
	var cur := GameData.unlocked
	# Arch em miniatura em cima da fase atual
	if not GameData.act_done:
		arch = Actor.new()
		arch.look = "arch"
		arch.scale = Vector2(0.3, 0.3)
		arch.bob_amp = 1.5
		add_child(arch)
		var at := unl if unl > 0 else cur
		arch.position = _arch_spot(maxi(at - 1, 1) if unl > 0 else at)
	fx = Fx.new()
	add_child(fx)
	if unl > 0:
		reveal = node_path_idx[maxi(unl - 2, 0)]
	else:
		reveal = node_path_idx[cur - 1]
	reveal_target = node_path_idx[cur - 1]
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
	return p + Vector2(-6, -_radius(n) + 6)


func _build_path() -> void:
	var ctrl := []
	for i in nodes.size():
		ctrl.append(nodes[i])
		if i % 10 == 9 and i + 1 < nodes.size():
			var a: Vector2 = nodes[i]
			var b: Vector2 = nodes[i + 1]
			var side := 1.0 if (i / 10) % 2 == 0 else -1.0
			ctrl.append(Vector2(a.x + side * 90, (a.y + b.y) * 0.5))
	path_pts = PackedVector2Array()
	node_path_idx = []
	var ni := 0
	for i in ctrl.size() - 1:
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(i + 2, ctrl.size() - 1)]
		if ni < nodes.size() and p1 == nodes[ni]:
			node_path_idx.append(float(path_pts.size()))
			ni += 1
		for k in 12:
			var tt := k / 12.0
			path_pts.append(_catmull(p0, p1, p2, p3, tt))
	path_pts.append(ctrl[ctrl.size() - 1])
	if ni < nodes.size():
		node_path_idx.append(float(path_pts.size() - 1))


func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, tt: float) -> Vector2:
	var t2 := tt * tt
	var t3 := t2 * tt
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * tt + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _animate_unlock(n: int) -> void:
	await get_tree().create_timer(0.5).timeout
	var tw := create_tween()
	tw.tween_property(self, "reveal", reveal_target, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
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
	var mp := get_local_mouse_position()
	var h := -1
	if popup == null and mp.y > TOP_H:
		for i in nodes.size():
			if mp.distance_to(nodes[i]) < _radius(i + 1) + 8:
				h = i
				break
	if h != hover:
		hover = h
		if h >= 0 and h + 1 <= GameData.unlocked:
			Sfx.play("click", 1.4, -14.0)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover >= 0 and hover + 1 <= GameData.unlocked else Input.CURSOR_ARROW)
	drawer.queue_redraw()


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _radius(n: int) -> float:
	return 44.0 if bool(GameData.stage(n).hard) else 34.0


func _unhandled_input(event: InputEvent) -> void:
	if popup != null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if hover >= 0:
			var n := hover + 1
			if n <= GameData.unlocked:
				Sfx.play("click")
				_open_stage(n)
			else:
				Sfx.play("nope", 1.0, -6.0)
				fx.text(nodes[hover] + Vector2(0, -64), "Vença a fase %d primeiro" % GameData.unlocked, Color(1, 0.92, 0.85), 24, 1.1)


# ---------------- desenho ----------------

func _band_poly(y0: float, y1: float, phase: float, c0: Color, c1: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var steps := 32
	for i in steps + 1:
		var x := 1600.0 * i / steps
		pts.append(Vector2(x, y0 + sin(x * 0.006 + phase) * 14.0 + sin(x * 0.017 + phase * 2.0) * 6.0))
		cols.append(c0)
	pts.append(Vector2(1600, y1))
	cols.append(c1)
	pts.append(Vector2(0, y1))
	cols.append(c1)
	drawer.draw_polygon(pts, cols)


func _draw_map() -> void:
	var d := drawer
	# faixas das regiões (bordas onduladas, como colinas)
	var bands := [[Color("8ccb72"), Color("5f9f52")], [Color("d3ae62"), Color("9a7a3e")], [Color("4a4268"), Color("232036")]]
	for r in 3:
		var y0: float = TOP_H - 10.0 if r == 0 else (ROW_Y[r - 1] + ROW_Y[r]) * 0.5
		var c0: Color = bands[r][0]
		var c1: Color = bands[r][1]
		if r > 0:
			_band_poly(y0 - 6.0, 900.0, r * 1.7, Color(0, 0, 0, 0.18), Color(0, 0, 0, 0.18))
		_band_poly(y0, 900.0, r * 1.7, c0, c1)
	# decoração
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 90:
		var p := Vector2(rng.randf() * 1600, rng.randf_range(TOP_H + 30, 890))
		var sz := rng.randf_range(0.8, 1.25)
		var close := false
		for k in range(0, path_pts.size(), 3):
			if p.distance_to(path_pts[k]) < 72 or (p + Vector2(0, -46)).distance_to(path_pts[k]) < 72:
				close = true
				break
		if close or _in_sign(p):
			continue
		var row := 0 if p.y < 377 else (1 if p.y < 607 else 2)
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
	# placas das regiões
	for r in 3:
		_draw_sign(_sign_rect(r), REGION_NAMES[r], r)
	# trilha
	d.draw_polyline(path_pts, Color(0, 0, 0, 0.25), 32, true)
	d.draw_polyline(path_pts, Color("5a4228"), 26, true)
	d.draw_polyline(path_pts, Color("8a6a40"), 18, true)
	var k := int(reveal)
	for i in range(0, path_pts.size(), 5):
		if i > k:
			d.draw_circle(path_pts[i], 2.5, Color(0.25, 0.17, 0.08, 0.55))
	if k > 0:
		var done := path_pts.slice(0, mini(k + 1, path_pts.size()))
		if done.size() >= 2:
			d.draw_polyline(done, Color("8a5a12"), 16, true)
			d.draw_polyline(done, Color("eab84a"), 11, true)
			d.draw_polyline(done, Color("fff2c0", 0.8), 3, true)
	# nós
	for i in nodes.size():
		_draw_node(i)
	# barra superior de madeira escura
	_draw_topbar()
	# etiqueta flutuante do nó sob o mouse
	if hover >= 0:
		_draw_hover_tag(hover)


func _sign_rect(r: int) -> Rect2:
	var w := font.get_string_size(REGION_NAMES[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 46.0
	match r:
		0: return Rect2(24, TOP_H + 16, w, 40)
		1: return Rect2(24, (ROW_Y[0] + ROW_Y[1]) * 0.5 + 14, w, 40)
	return Rect2(1576 - w, (ROW_Y[1] + ROW_Y[2]) * 0.5 + 14, w, 40)


func _in_sign(p: Vector2) -> bool:
	for r in 3:
		if _sign_rect(r).grow(30).has_point(p) or _sign_rect(r).grow(30).has_point(p + Vector2(0, -50)):
			return true
	return false


func _draw_sign(rc: Rect2, txt: String, r: int) -> void:
	var d := drawer
	for sx in [rc.position.x + 16, rc.end.x - 20]:
		d.draw_rect(Rect2(sx, rc.end.y - 6, 5, 26), Color("4a2f17"))
	d.draw_style_box(plank_box, rc)
	var pos := Vector2(rc.position.x + 23, rc.position.y + rc.size.y * 0.5 + 5)
	d.draw_string_outline(bold, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color("3a2110"))
	d.draw_string(bold, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("fff8e6"))
	var region_done := GameData.unlocked > (r + 1) * 10 - (1 if r == 0 else 0) or GameData.act_done
	if region_done:
		d.draw_circle(Vector2(rc.end.x - 2, rc.position.y + 2), 11, Color("1d4413"))
		d.draw_circle(Vector2(rc.end.x - 2, rc.position.y + 2), 9, Color("4c9a38"))
		d.draw_polyline(PackedVector2Array([Vector2(rc.end.x - 7, rc.position.y + 2), Vector2(rc.end.x - 3, rc.position.y + 6), Vector2(rc.end.x + 3, rc.position.y - 3)]), Color.WHITE, 2.5, true)


func _draw_node(i: int) -> void:
	var d := drawer
	var n := i + 1
	var p: Vector2 = nodes[i]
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


func _draw_hover_tag(i: int) -> void:
	var d := drawer
	var n := i + 1
	var p: Vector2 = nodes[i]
	var locked := n > GameData.unlocked
	var txt: String = ("%d · %s" % [n, GameData.stage(n).title]) if not locked else "Fase %d · bloqueada" % n
	var w := bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var y := p.y - _radius(n) - (88.0 if n == GameData.unlocked and arch else 50.0)
	var rc := Rect2(clampf(p.x - w * 0.5 - 14, 6, 1594 - w - 28), y, w + 28, 32)
	d.draw_style_box(tip_box, rc)
	d.draw_string(bold, rc.position + Vector2(14, 23), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiKit.INK if not locked else UiKit.INK_SOFT)


func _draw_topbar() -> void:
	var d := drawer
	d.draw_rect(Rect2(0, 0, 1600, TOP_H + 6), Color(0, 0, 0, 0.3))
	d.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1600, 0), Vector2(1600, TOP_H), Vector2(0, TOP_H)]), PackedColorArray([Color("3a2716"), Color("3a2716"), Color("24180d"), Color("24180d")]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 16:
		var y := rng.randf_range(6, TOP_H - 8)
		d.draw_line(Vector2(0, y), Vector2(1600, y + rng.randf_range(-3, 3)), Color(0, 0, 0, 0.12), rng.randf_range(1, 3))
	d.draw_rect(Rect2(0, TOP_H - 5, 1600, 5), Color("c9a54a"))
	d.draw_rect(Rect2(0, TOP_H - 5, 1600, 1.5), Color("fff2c0", 0.6))
	d.draw_rect(Rect2(0, TOP_H, 1600, 2), Color("3a2110"))
	for x in [10, 1590]:
		d.draw_circle(Vector2(x, 14), 4, Color("c9a54a"))
		d.draw_circle(Vector2(x, TOP_H - 18), 4, Color("c9a54a"))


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
	var title := UiKit.label("Pena & Corda", 42, UiKit.GOLD, 8)
	title.position = Vector2(28, 10)
	root.add_child(title)
	var sub := UiKit.label("Ato 1 · O Lobo de Pedravale", 19, Color(1, 0.95, 0.85, 0.75), 3)
	sub.position = Vector2(32, 68)
	root.add_child(sub)
	# vida
	var hp_row := UiKit.hbox(8, false)
	hp_row.position = Vector2(370, 14)
	root.add_child(hp_row)
	var heart := Widgets.icon(Widgets.IC_HEART, 15)
	heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_row.add_child(heart)
	hp_bar = Widgets.bar(Vector2(290, 32), Color("43c159"))
	hp_bar.max_v = GameData.max_hp()
	hp_bar.low_warn = 0.4
	hp_bar.set_value(GameData.hp, true)
	hp_bar.tooltip_text = "Vida de Arch. Ela não volta sozinha: +15% por vitória ou descanse na Estalagem (Vila)."
	hp_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	hp_row.add_child(hp_bar)
	# moedas, estrelas e materiais
	var res := UiKit.hbox(8, false)
	res.position = Vector2(370, 58)
	root.add_child(res)
	mats_box = res
	var coin_chip := Widgets.chip(4, GameData.coins, "", "", UiKit.GOLD, 20, "Moedas: compram melhorias e descanso na Vila.")
	res.add_child(coin_chip)
	coin_lbl = coin_chip.lbl
	res.add_child(Widgets.chip(Widgets.IC_STAR, "%d/%d" % [GameData.total_stars(), GameData.stages.size() * 3], "", "", UiKit.GOLD, 20, "Estrelas conquistadas no Ato 1."))
	for k in GameData.MATERIAL_ORDER:
		if int(GameData.mats.get(k, 0)) > 0:
			res.add_child(Widgets.chip(-1, int(GameData.mats[k]), k, "", Color(0, 0, 0, 0), 20, GameData.MATERIALS[k].name))
	# botões
	var btns := UiKit.hbox(12, false)
	btns.position = Vector2(938, 18)
	root.add_child(btns)
	vila_btn = UiKit.button("Vila", Vector2(124, 66), false, 24)
	vila_btn.tooltip_text = "Melhorias e descanso (V)"
	vila_btn.pressed.connect(func(): main.goto_village())
	btns.add_child(vila_btn)
	var cfg := UiKit.button("Opções", Vector2(124, 66), false, 22)
	cfg.tooltip_text = "Configurações (O)"
	cfg.pressed.connect(func(): main.open_settings())
	btns.add_child(cfg)
	var quit := UiKit.button("Sair", Vector2(92, 66), false, 20)
	quit.pressed.connect(func(): get_tree().quit())
	btns.add_child(quit)
	var nxt := mini(GameData.unlocked, GameData.stages.size())
	play_btn = UiKit.button("Jogar fase %d  ▸" % nxt, Vector2(246, 74), true, 27)
	play_btn.pressed.connect(func(): _open_stage(mini(GameData.unlocked, GameData.stages.size())))
	root.add_child(play_btn)
	_layout_topbar(title, sub, hp_row, res, btns)
	UiKit.add_keycap(play_btn, "Enter")
	play_btn.resized.connect(_pulse_play, CONNECT_ONE_SHOT)
	var alert := Meta.village_alert()
	if alert != "":
		# selo verde ("comprar/melhorar/pegar") preso ao botão da Vila
		vila_btn.tooltip_text = alert + " (V)"
		var badge := PanelContainer.new()
		badge.theme_type_variation = "ChipDone"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(UiKit.label(alert.trim_suffix("!").split(" ")[0] + "!", 14, Color.WHITE, 4, HORIZONTAL_ALIGNMENT_CENTER, true))
		vila_btn.add_child(badge)
		badge.position = Vector2(18, 52)
		var tw := badge.create_tween().set_loops()
		tw.tween_property(badge, "modulate:a", 0.55, 0.6)
		tw.tween_property(badge, "modulate:a", 1.0, 0.6)
	UiKit.keys(self, {
		KEY_ENTER: _key.bind(play_btn), KEY_SPACE: _key.bind(play_btn),
		KEY_V: _key.bind(vila_btn), KEY_O: _key.bind(cfg),
	})


## Barra superior que se ajusta ao tamanho do texto (Normal/Grande/Maior):
## botões encostados à direita, vida/recursos logo após o título, e os chips de
## material que não couberem antes dos botões ficam de fora (estão na Vila).
func _layout_topbar(title: Label, sub: Label, hp_row: Control, res: HBoxContainer, btns: HBoxContainer) -> void:
	var pw := play_btn.get_combined_minimum_size().x
	play_btn.position = Vector2(1600.0 - 18.0 - pw, 14)
	var bw := btns.get_combined_minimum_size().x
	btns.position.x = play_btn.position.x - 14.0 - bw
	var left := 28.0 + maxf(title.get_combined_minimum_size().x, sub.get_combined_minimum_size().x + 4.0) + 22.0
	left = maxf(left, 370.0)
	hp_row.position.x = left
	res.position.x = left
	var room := btns.position.x - 14.0 - left
	# remove chips de material (do fim para o começo) até caber; moedas e estrelas ficam
	while res.get_child_count() > 2 and res.get_combined_minimum_size().x > room:
		var last := res.get_child(res.get_child_count() - 1)
		res.remove_child(last)
		last.queue_free()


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
		UiKit.tip(ui, "tip_map_play", "Comece por aqui! Toque em Jogar (ou aperte Enter) para a fase 1.", Vector2(1459, 92), true)
		return
	var alert := Meta.village_alert()
	if alert != "":
		UiKit.tip(ui, "tip_village", "%s Visite a Vila (selo verde) para fortalecer Arch." % alert, Vector2(1000, 88), true)
	elif GameData.hp < GameData.max_hp() * 0.4:
		UiKit.tip(ui, "tip_low_hp", "A vida de Arch não volta sozinha. Descanse na Estalagem da Vila.", Vector2(520, 50), true)


func _stage_rewards(n: int) -> Dictionary:
	var st := GameData.stage(n)
	var first := GameData.stage_stars(n) == 0
	var drops := {"palha": true}
	for id in st.enemies:
		drops[str(GameData.ENEMIES[id]["drop"])] = true
	var coins := 8 + 2 * n + ((15 + n) if first else 0)
	return {"coins": coins, "first": first, "drops": drops}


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
	var win := UiKit.window(str(st.title), 660, "danger" if hard else "gold", 32)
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
	stw.star_size = 21
	stw.custom_minimum_size = Vector2(200, 52)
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
		diff.add_child(UiKit.ink("Dificuldade: %s  ·  sem limite de jogadas" % lvl, 19, UiKit.P_BUY, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UiKit.divider(560))
	# inimigos com mini-retrato
	v.add_child(UiKit.ink("Inimigos", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
	var foes := UiKit.hbox(18)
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
		col.custom_minimum_size = Vector2(180, 0)
		foes.add_child(col)
		var pc := CenterContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(pc)
		var boss := bool(e.get("boss", false))
		var por := Widgets.portrait(str(e["look"]), 84.0 if not boss else 96.0, boss)
		pc.add_child(por)
		if int(counted[id]) > 1:
			var cnt := PanelContainer.new()
			cnt.theme_type_variation = "Badge"
			cnt.add_child(UiKit.label("x%d" % int(counted[id]), 16, UiKit.GOLD, 3, HORIZONTAL_ALIGNMENT_CENTER, true))
			por.add_child(cnt)
			cnt.position = Vector2(por.custom_minimum_size.x - 26, -6)
		var nm := UiKit.ink(str(e["name"]), 19, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true)
		col.add_child(nm)
		col.add_child(UiKit.ink("Vida %d" % int(e["hp"]), 16, UiKit.INK_SOFT))
		if int(e["every"]) <= 0:
			col.add_child(UiKit.ink("Não ataca", 16, UiKit.P_BUY))
		else:
			col.add_child(UiKit.ink("Ataca %d a cada %d turnos" % [int(e["atk"]), int(e["every"])], 16, UiKit.P_LACK))
	# objetivos
	v.add_child(UiKit.divider(560))
	var obj := UiKit.hbox(14)
	v.add_child(obj)
	obj.add_child(UiKit.ink("Objetivo:", 19, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	obj.add_child(Widgets.chip(Widgets.IC_SWORD, "Vencer %d" % st.enemies.size() if st.enemies.size() > 1 else "Vencer", "", "", UiKit.CREAM, 18))
	if int(st.ice) > 0:
		obj.add_child(Widgets.chip(Widgets.IC_ICE, "%d gelos" % int(st.ice), "", "", Color("cfeaff"), 18, "Quebre o gelo fazendo conjuntos ao lado das peças congeladas."))
	if int(st.collect) > 0:
		obj.add_child(Widgets.chip(Widgets.IC_ACORN, "%d bolotas" % int(st.collect), "", "", UiKit.GOLD, 18, "Leve as Bolotas Douradas até o fundo do tabuleiro."))
	# recompensas
	var rw := _stage_rewards(n)
	var rew := UiKit.hbox(10)
	v.add_child(rew)
	rew.add_child(UiKit.ink("Prêmios:", 19, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	rew.add_child(Widgets.chip(4, "%d+" % int(rw["coins"]), "", "", UiKit.GOLD, 18, "Moedas garantidas na vitória, mais as que você juntar no tabuleiro."))
	for k in GameData.MATERIAL_ORDER:
		if (rw["drops"] as Dictionary).has(k):
			rew.add_child(Widgets.chip(-1, GameData.MATERIALS[k].name, k, "", Color(0, 0, 0, 0), 17))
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
	var btns := UiKit.hbox(16)
	v.add_child(btns)
	var close := UiKit.button("Fechar", Vector2(160, 64), false, 22)
	close.pressed.connect(_close_popup)
	btns.add_child(close)
	UiKit.add_keycap(close, "Esc")
	popup_play = UiKit.button("Jogar  ▸", Vector2(260, 68), true, 28)
	popup_play.pressed.connect(_play.bind(n))
	btns.add_child(popup_play)
	UiKit.add_keycap(popup_play, "Enter")
	UiKit.keys(popup, {KEY_ESCAPE: close, KEY_ENTER: popup_play, KEY_SPACE: popup_play})
	UiKit.pop_in(win)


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
		fx.text(Vector2(800, 450), "Obrigado por jogar o Ato 1!", UiKit.GOLD, 48, 3.0)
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
	bg.position = Vector2(0, 340)
	bg.size = Vector2(1600, 220)
	layer.add_child(bg)
	for y in [340.0, 554.0]:
		var line := ColorRect.new()
		line.color = Color("c9a54a")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.position = Vector2(0, y)
		line.size = Vector2(1600, 6)
		bg.add_child(line)
		line.position = Vector2(0, y - 340.0)
	var banner := VBoxContainer.new()
	banner.theme = UiKit.get_theme()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.alignment = BoxContainer.ALIGNMENT_CENTER
	banner.position = Vector2(300, 360)
	banner.size = Vector2(1000, 180)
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
	tw.parallel().tween_property(banner, "position:y", 345.0, 3.8)
	tw.tween_interval(0.1)
	tw.tween_property(banner, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(bg, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)
