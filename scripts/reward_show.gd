extends CanvasLayer
## Abertura de baú em tela cheia (inspirada nos jogos de coleção): o baú cai, espera o toque,
## treme juntando luz, estoura e entrega um item de cada vez; no fim, o resumo.
## Também mostra o resultado da colheita rápida (chest = false: sem baú, direto aos itens).

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")

signal closed

const RARITY := {"raw": ["Material", Color("e0b878")], "craft": ["Fabricado", Color("7fc4ff")], "booster": ["Consumível", Color("d59aff")], "coins": ["Moedas", Color("ffd95a")]}

var items: Array = []          # [[chave, quantidade], ...]
var chest := true
var title := ""
var sub := ""
var root: Control
var dim: ColorRect
var rays: Control
var stage: Node2D
var body: Node2D               # baú inteiro
var lid: Sprite2D
var lock: Sprite2D
var glow_a := 0.0
var fx: Node2D
var hint: Label
var left_badge: Label
var card: Control
var state := "enter"           # enter → wait → opening → item → summary
var idx := -1
var t := 0.0
var shake := 0.0
var auto := false
var _tap_ok := 0.0


static func open(parent: Node, content: Dictionary, with_chest: bool, head: String, subtitle := "") -> CanvasLayer:
	var r = load("res://scripts/reward_show.gd").new()
	r.chest = with_chest
	r.title = head
	r.sub = subtitle
	# moedas primeiro, o mais especial por último
	var rank := {"coins": 0, "raw": 1, "craft": 2, "booster": 3}
	for k in content:
		r.items.append([k, int(content[k])])
	r.items.sort_custom(func(a, b): return rank[_cat(a[0])] < rank[_cat(b[0])])
	parent.add_child(r)
	return r


static func _cat(k: String) -> String:
	return "coins" if k == "coins" else str(GameData.MATERIALS[k]["cat"])


static func item_name(k: String) -> String:
	return "Moedas" if k == "coins" else str(GameData.MATERIALS[k]["name"])


func _ready() -> void:
	layer = 36
	root = Control.new()
	root.theme = UiKit.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.gui_input.connect(_input_tap)
	dim = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.88, 0.25)
	rays = Control.new()
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rays.modulate.a = 0.0
	rays.draw.connect(_draw_rays)
	root.add_child(rays)
	stage = Node2D.new()
	root.add_child(stage)
	stage.draw.connect(_draw_glow)
	fx = Fx.new()
	fx.z_index = 5
	root.add_child(fx)
	var tl := UiKit.label(title, 40, UiKit.GOLD, 9, HORIZONTAL_ALIGNMENT_CENTER, true)
	tl.position = Vector2(0, Lay.top() + 60)
	tl.size = Vector2(900, 70)
	root.add_child(tl)
	if sub != "":
		var sl := UiKit.label(sub, 21, UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_CENTER)
		sl.position = Vector2(0, Lay.top() + 136)
		sl.size = Vector2(900, 50)
		root.add_child(sl)
	hint = UiKit.label("Toque para abrir!", 32, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_CENTER, true)
	hint.position = Vector2(0, _floor() + 130)
	hint.size = Vector2(900, 60)
	hint.modulate.a = 0.0
	root.add_child(hint)
	if chest:
		_build_chest()
		_enter()
	else:
		state = "opening"
		await get_tree().create_timer(0.25).timeout
		create_tween().tween_property(rays, "modulate:a", 1.0, 0.3)
		Sfx.play("arrow", 0.8)
		_summary()


func _floor() -> float:
	return Lay.h() * 0.66


func _build_chest() -> void:
	body = Node2D.new()
	body.position = Vector2(450, _floor())
	stage.add_child(body)
	var k := 0.8      # os SVG são importados com o dobro do tamanho
	var bs := Sprite2D.new()
	bs.texture = Art.tex("bau_base")
	bs.scale = Vector2(k, k)
	bs.position = Vector2(0, -130.0 * k * 2.0 + 24.0 * k * 2.0)
	body.add_child(bs)
	lid = Sprite2D.new()
	lid.texture = Art.tex("bau_tampa")
	lid.scale = Vector2(k, k)
	lid.offset = Vector2(0, -126)      # gira em torno da borda de baixo da tampa
	lid.position = Vector2(0, -260.0 * k * 2.0 + 24.0 * k * 2.0 + 126.0 * k * 2.0)
	body.add_child(lid)
	lock = Sprite2D.new()
	lock.texture = Art.tex("bau_fecho")
	lock.scale = Vector2(k, k) * 0.86
	lock.position = lid.position + Vector2(0, 22)
	body.add_child(lock)


func _enter() -> void:
	# cai do alto, amassa e assenta
	body.position.y = -420.0
	body.rotation = -0.12
	Sfx.play("whoosh", 0.7)
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(body, "position:y", _floor(), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(body, "rotation", 0.0, 0.42)
	tw.tween_callback(_landed)
	tw.tween_property(body, "scale", Vector2(1.22, 0.74), 0.07)
	tw.tween_property(body, "scale", Vector2(0.9, 1.12), 0.12)
	tw.tween_property(body, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_wait_tap)


func _landed() -> void:
	Sfx.play("land")
	Sfx.play("bighit", 0.9, -3.0)
	var p := Vector2(450, _floor() + 20)
	fx.dust(p, 18, 190, 44, 0.9, Color(0.85, 0.75, 0.6, 0.55), 160)
	fx.ring(p, Color(1, 0.9, 0.6, 0.6), 300, 10, 0.45)
	shake = 1.0


func _wait_tap() -> void:
	state = "wait"
	hint.modulate.a = 1.0
	UiKit.pulse(hint, 1.06, 0.9)
	create_tween().tween_property(rays, "modulate:a", 0.45, 0.6)
	if auto:
		_tap()


func _input_tap(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_tap()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and state != "summary":
		get_viewport().set_input_as_handled()
		_tap()


func _tap() -> void:
	match state:
		"wait":
			_open_lid()
		"item":
			if t >= _tap_ok:
				_next_item()


func _open_lid() -> void:
	state = "opening"
	hint.visible = false
	# três sacudidas cada vez mais fortes, com a luz vazando pela fresta
	for i in 3:
		Sfx.play("drum", 0.9 + i * 0.2, -3.0 + i)
		Sfx.play("click", 0.8 + i * 0.2)
		var tw := create_tween()
		var a := 0.05 + 0.035 * i
		for k in 4:
			tw.tween_property(body, "rotation", a * (1 if k % 2 == 0 else -1), 0.045)
		tw.tween_property(body, "rotation", 0.0, 0.05)
		var tl := create_tween()
		tl.tween_property(lid, "position:y", lid.position.y - 10.0 - 6.0 * i, 0.08)
		tl.tween_property(lid, "position:y", lid.position.y, 0.14)
		create_tween().tween_property(self, "glow_a", 0.3 + 0.3 * i, 0.12)
		fx.sparkles(Vector2(450, _floor() - 190), Color("ffe08a"), 8 + 6 * i, 150, 0.6)
		await get_tree().create_timer(0.36 - i * 0.03).timeout
	# junta luz, encolhe e estoura
	Sfx.play("charge", 1.3)
	fx.converge(Vector2(450, _floor() - 150), Color("ffe9a8"), 34, 380, 0.4, 10.0)
	var sq := create_tween()
	sq.tween_property(body, "scale", Vector2(1.14, 0.8), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await sq.finished
	_burst()


func _burst() -> void:
	var c := Vector2(450, _floor() - 170)
	shake = 1.6
	glow_a = 1.0
	var fl := ColorRect.new()
	fl.color = Color(1, 0.97, 0.85, 0.85 if GameData.settings.flashes else 0.2)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(fl)
	var tf := create_tween()
	tf.tween_property(fl, "color:a", 0.0, 0.4)
	tf.tween_callback(fl.queue_free)
	Sfx.play("bighit", 1.1)
	Sfx.play("fanfare")
	Sfx.play("coin", 1.2)
	# o fecho voa; a tampa salta e assenta aberta
	var tk := create_tween()
	tk.tween_property(lock, "position", lock.position + Vector2(230, 300), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tk.parallel().tween_property(lock, "rotation", 7.0, 0.6)
	tk.parallel().tween_property(lock, "modulate:a", 0.0, 0.6)
	lid.texture = Art.tex("bau_aberta")
	var y := lid.position.y
	var tl := create_tween()
	tl.tween_property(lid, "position:y", y - 70.0, 0.1).set_ease(Tween.EASE_OUT)
	tl.tween_property(lid, "position:y", y - 6.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var tb := create_tween()
	tb.tween_property(body, "scale", Vector2(0.86, 1.2), 0.08)
	tb.tween_property(body, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(rays, "modulate:a", 1.0, 0.2)
	fx.glow_flash(c, Color("ffe08a"), 420, 0.5)
	fx.ring(c, Color.WHITE, 420, 22, 0.5)
	fx.ring(c, Color("ffd34f"), 300, 14, 0.6)
	fx.burst(c, Color("ffd34f"), 60, 900, 15, 1.2)
	fx.shards(c, Color("fff1b8"), 26, 900, 13, 1.0, Vector2(0, -1), 1.1)
	fx.sparks(c, Color(1, 0.95, 0.7), 34, 1200, 0.6, Vector2(0, -1), 1.2)
	left_badge = UiKit.label("", 34, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_CENTER, true)
	left_badge.position = Vector2(350, _floor() + 60)
	left_badge.size = Vector2(200, 50)
	root.add_child(left_badge)
	await get_tree().create_timer(0.45).timeout
	_next_item()


func _next_item() -> void:
	idx += 1
	if idx >= items.size():
		_summary()
		return
	state = "item"
	_tap_ok = t + 0.35
	var left := items.size() - idx - 1
	left_badge.text = "mais %d" % left if left > 0 else "último!"
	var k: String = items[idx][0]
	var n: int = items[idx][1]
	var rar: Array = RARITY[_cat(k)]
	var from := Vector2(450, _floor() - 190)
	var to := Vector2(450, Lay.h() * 0.345)
	if card:
		var old := card
		var to_ := create_tween()
		to_.tween_property(old, "modulate:a", 0.0, 0.12)
		to_.parallel().tween_property(old, "position:x", old.position.x - 160.0, 0.12)
		to_.tween_callback(old.queue_free)
	card = _big_card(k, rar)
	root.add_child(card)
	root.move_child(fx, -1)
	card.size = card.custom_minimum_size
	card.pivot_offset = card.size * 0.5
	card.position = from - card.size * 0.5
	card.scale = Vector2(0.12, 0.12)
	Sfx.play("whoosh", 1.2, -4.0)
	var hop := create_tween()
	hop.tween_property(body, "scale", Vector2(1.08, 0.9), 0.06)
	hop.tween_property(body, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	var tw := create_tween()
	tw.tween_property(card, "position", to - card.size * 0.5, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "scale", Vector2(0.05, 1.05), 0.2)
	tw.tween_property(card, "scale", Vector2(1.12, 1.12), 0.12)
	tw.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var mine := card
	await get_tree().create_timer(0.34).timeout
	if not is_instance_valid(mine) or card != mine:
		return
	Sfx.play("star", 1.0 + idx * 0.1)
	if _cat(k) == "booster" or _cat(k) == "craft":
		Sfx.play("sparkle", 1.2)
		fx.ring(to, rar[1], 380, 14, 0.5)
	fx.glow_flash(to, rar[1], 300, 0.35)
	fx.sparkles(to, rar[1], 22, 220, 0.9)
	fx.burst(to, rar[1], 18, 460, 10, 0.6)
	var lbl: Label = mine.get_meta("count")
	for i in 13:
		if not is_instance_valid(mine):
			return
		lbl.text = "x%d" % maxi(1, int(round(n * i / 12.0))) if k != "coins" else "+%d" % int(round(n * i / 12.0))
		if n > 3 and i % 3 == 0:
			Sfx.play("coin", 1.0 + i * 0.05, -10.0)
		await get_tree().create_timer(0.022).timeout
	if auto:
		_next_item()


func _big_card(k: String, rar: Array) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(440, 520)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sbx := UiKit.sb(Color("2b2036"), rar[1], 7, 30, 20.0)
	sbx.bg_color = (rar[1] as Color).darkened(0.72)
	sbx.shadow_size = 26
	sbx.shadow_color = Color(rar[1].r, rar[1].g, rar[1].b, 0.35)
	p.add_theme_stylebox_override("panel", sbx)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	v.add_child(UiKit.label(rar[0], 19, rar[1], 4, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(Art.rect("it_moeda" if k == "coins" else "it_" + k, Vector2(250, 250)))
	v.add_child(UiKit.wrap(UiKit.label(item_name(k), 28, Color.WHITE, 6, HORIZONTAL_ALIGNMENT_CENTER, true), 390.0))
	var c := UiKit.label("x1", 44, UiKit.GOLD, 9, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(c)
	p.set_meta("count", c)
	return p


func _summary() -> void:
	state = "summary"
	if card:
		card.queue_free()
		card = null
	if left_badge:
		left_badge.visible = false
	if body:
		create_tween().tween_property(body, "scale", Vector2(0.72, 0.72), 0.3).set_trans(Tween.TRANS_BACK)
	Sfx.play("win", 1.1, -4.0)
	var f := UiKit.flow(18, 800.0)
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	f.position = Vector2(50, Lay.h() * 0.24)
	f.size = Vector2(800, 10)
	root.add_child(f)
	var i := 0
	for it in items:
		var rar: Array = RARITY[_cat(it[0])]
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(240, 0)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", UiKit.sb((rar[1] as Color).darkened(0.72), rar[1], 5, 22, 12.0))
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		p.add_child(v)
		v.add_child(Art.rect("it_moeda" if it[0] == "coins" else "it_" + str(it[0]), Vector2(120, 120)))
		v.add_child(UiKit.label("+%d" % int(it[1]), 30, UiKit.GOLD, 7, HORIZONTAL_ALIGNMENT_CENTER, true))
		v.add_child(UiKit.wrap(UiKit.label(item_name(it[0]), 16, Color.WHITE, 4, HORIZONTAL_ALIGNMENT_CENTER), 206.0))
		f.add_child(p)
		UiKit.pop_in(p, i * 0.09)
		i += 1
	var b := UiKit.button("Continuar", Vector2(440, 78), true, 30)
	b.position = Vector2(230, Lay.h() - Lay.bottom() - 170)
	b.pressed.connect(_close)
	root.add_child(b)
	UiKit.keys(root, {KEY_ENTER: b, KEY_SPACE: b, KEY_ESCAPE: b})
	UiKit.pop_in(b, 0.3)
	if auto:
		_close()


func _close() -> void:
	if state == "bye":
		return
	state = "bye"
	closed.emit()
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	t += delta
	shake = maxf(0.0, shake - delta * 3.0)
	var off := Vector2(sin(t * 71.0), cos(t * 63.0)) * 14.0 * shake * shake if GameData.settings.shake else Vector2.ZERO
	stage.position = off
	if state == "wait" and body:
		# respira e dá um pulinho de vez em quando
		var c := fmod(t, 1.7)
		body.rotation = sin(c * 40.0) * 0.045 if c < 0.3 else 0.0
		body.scale = Vector2.ONE * (1.0 + 0.015 * sin(t * 3.0))
		glow_a = 0.18 + 0.08 * sin(t * 3.0)
	stage.queue_redraw()
	rays.queue_redraw()


func _draw_rays() -> void:
	var c := Vector2(450, Lay.h() * 0.345) if idx >= 0 or not chest else Vector2(450, _floor() - 130)
	for i in 18:
		var a := t * 0.3 + TAU * i / 18.0
		var w := TAU / (34.0 if i % 2 == 0 else 60.0)
		rays.draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 1500.0, c + Vector2.from_angle(a + w) * 1500.0]),
			PackedColorArray([Color(1, 0.85, 0.4, 0.34), Color(1, 0.7, 0.3, 0.0), Color(1, 0.7, 0.3, 0.0)]))
	for k in 5:
		rays.draw_circle(c, 330.0 - k * 55.0, Color(1, 0.85, 0.45, 0.035))


func _draw_glow() -> void:
	if body == null:
		return
	var f := _floor()
	stage.draw_set_transform(Vector2(450, f + 12), 0.0, Vector2(1, 0.16))
	stage.draw_circle(Vector2.ZERO, 215.0, Color(0, 0, 0, 0.45))
	stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if glow_a > 0.0:
		var c := Vector2(450, f - 200)
		for k in 6:
			stage.draw_circle(c, 90.0 + k * 42.0, Color(1, 0.82, 0.35, 0.11 * glow_a))
		if state != "wait" and state != "enter":
			# coluna de luz saindo do baú
			stage.draw_polygon(PackedVector2Array([Vector2(330, f - 190), Vector2(570, f - 190), Vector2(760, f - 820), Vector2(140, f - 820)]),
				PackedColorArray([Color(1, 0.9, 0.55, 0.42 * glow_a), Color(1, 0.9, 0.55, 0.42 * glow_a), Color(1, 0.85, 0.5, 0.0), Color(1, 0.85, 0.5, 0.0)]))
