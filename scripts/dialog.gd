extends Control
## Caixa de diálogo da história (só nos marcos).
## API: Dialog.new(); setup(lines: Array de [falante, texto]); sinal finished.
## Falante "Narrador" (ou "") vira uma linha de conto: itálico, centralizada, sem retrato.

signal finished

const UiKit = preload("res://scripts/ui_kit.gd")

const Lay = preload("res://scripts/lay.gd")

var BOX_SIZE := Vector2(852, 330)
var BOX_POS := Vector2(24, 1200)
const PORTRAIT := 190.0
const CPS := 52.0 # letras por segundo

# cor do nome, cor do anel do retrato, tom da "voz" (pitch do clique de digitação)
const CAST := {
	"Arch": {"color": Color("9be37a"), "voice": 1.75},
	"Mestre Oren": {"color": Color("e8c27a"), "voice": 1.15},
	"Tomé, o pastor": {"color": Color("f0a868"), "voice": 1.55},
	"Vó Ilda": {"color": Color("d9a8e8"), "voice": 1.35},
	"Lobo Alfa": {"color": Color("ff6b5a"), "voice": 0.55},
	"Filhote": {"color": Color("bcd8f0"), "voice": 2.4},
	"Narrador": {"color": Color("e6dcc4"), "voice": 1.0},
}

var lines: Array = []
var idx := 0
var shown_chars := 0.0
var pause := 0.0
var t := 0.0
var talk := 0.0
var blink := 0.0
var next_blink := 2.0
var speaking := ""
var narrator := false

var dim_rect: ColorRect
var box: PanelContainer
var box_style: StyleBoxFlat
var name_tab: PanelContainer
var name_style: StyleBoxFlat
var name_lbl: Label
var text_lbl: Label
var hint_lbl: Label
var avatar: Control
var italic_settings: LabelSettings
var normal_settings: LabelSettings


func setup(l: Array) -> void:
	lines = l


func _ready() -> void:
	theme = UiKit.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	BOX_POS = Vector2(24, Lay.h() - Lay.bottom() - BOX_SIZE.y - 60.0)
	if lines.is_empty():
		lines = [["Narrador", "..."]]
	dim_rect = ColorRect.new()
	dim_rect.color = Color(0.01, 0.02, 0.015, 0.0)
	dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim_rect)

	box = PanelContainer.new()
	box_style = UiKit.sb(Color(0.06, 0.09, 0.07, 0.96), Color("c9a54a"), 3, 18, 18.0)
	box_style.shadow_size = 12
	box_style.shadow_color = Color(0, 0, 0, 0.5)
	box.add_theme_stylebox_override("panel", box_style)
	box.position = BOX_POS
	box.size = BOX_SIZE
	box.custom_minimum_size = BOX_SIZE
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	normal_settings = LabelSettings.new()
	normal_settings.font_size = 36
	normal_settings.font_color = UiKit.CREAM
	normal_settings.line_spacing = 4
	italic_settings = LabelSettings.new()
	var it := FontVariation.new()
	it.base_font = ThemeDB.fallback_font
	it.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.24, 1), Vector2.ZERO)
	italic_settings.font = it
	italic_settings.font_size = 36
	italic_settings.font_color = Color("e6dcc4")
	italic_settings.line_spacing = 4

	text_lbl = Label.new()
	text_lbl.label_settings = normal_settings
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_lbl.position = BOX_POS + Vector2(36, 48)
	text_lbl.size = Vector2(BOX_SIZE.x - 72, BOX_SIZE.y - 84)
	add_child(text_lbl)

	hint_lbl = UiKit.label("▸", 26, UiKit.GOLD, 4)
	hint_lbl.position = BOX_POS + BOX_SIZE - Vector2(50, 60)
	add_child(hint_lbl)

	name_tab = PanelContainer.new()
	name_style = UiKit.sb(Color("1d2b21"), UiKit.GOLD, 2, 10, 4.0)
	name_tab.add_theme_stylebox_override("panel", name_style)
	name_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_tab.position = BOX_POS + Vector2(PORTRAIT + 40, -34)
	add_child(name_tab)
	name_lbl = UiKit.label("", 26, UiKit.GOLD, 5)
	name_tab.add_child(name_lbl)

	avatar = Control.new()
	avatar.size = Vector2(PORTRAIT, PORTRAIT)
	avatar.pivot_offset = avatar.size * 0.5
	avatar.position = BOX_POS + Vector2(22, -166)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.draw.connect(_draw_avatar)
	add_child(avatar)

	_show(0)
	_intro()


# ---------------- entrada e troca de falas ----------------

func _intro() -> void:
	var tw := create_tween()
	tw.tween_property(dim_rect, "color:a", 0.6, 0.35)
	for c in [box, text_lbl, hint_lbl, name_tab, avatar]:
		var ctrl: Control = c
		var target := ctrl.position
		ctrl.position = target + Vector2(0, 520)
		var tw2 := ctrl.create_tween()
		tw2.tween_property(ctrl, "position", target, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("swap", 0.8, -10.0)


func _show(i: int) -> void:
	var prev := speaking
	idx = i
	speaking = str(lines[i][0])
	narrator = speaking == "" or speaking == "Narrador"
	var info: Dictionary = CAST.get(speaking, {"color": UiKit.GOLD, "voice": 1.4})
	var col: Color = info["color"]
	text_lbl.text = str(lines[i][1])
	text_lbl.visible_characters = 0
	shown_chars = 0.0
	pause = 0.12
	if narrator:
		text_lbl.label_settings = italic_settings
		text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text_lbl.position = BOX_POS + Vector2(40, 30)
		text_lbl.size = Vector2(BOX_SIZE.x - 80, BOX_SIZE.y - 60)
		box_style.bg_color = Color(0.09, 0.07, 0.05, 0.95)
		box_style.border_color = Color("8a7550")
	else:
		text_lbl.label_settings = normal_settings
		text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		text_lbl.position = BOX_POS + Vector2(36, 48)
		text_lbl.size = Vector2(BOX_SIZE.x - 72, BOX_SIZE.y - 84)
		box_style.bg_color = Color(0.06, 0.09, 0.07, 0.96)
		box_style.border_color = col.darkened(0.15)
	name_tab.visible = not narrator
	avatar.visible = not narrator
	name_lbl.text = speaking
	name_lbl.label_settings.font_color = col
	name_style.border_color = col
	name_tab.reset_size()
	if speaking != prev and not narrator:
		_pop_portrait()
		if speaking == "Lobo Alfa":
			Sfx.play("roar", 0.75, -6.0)
		elif speaking == "Filhote":
			Sfx.play("sparkle", 1.6, -12.0)
	if narrator:
		text_lbl.modulate.a = 0.0
		var tw := text_lbl.create_tween()
		tw.tween_property(text_lbl, "modulate:a", 1.0, 0.4)
	else:
		text_lbl.modulate.a = 1.0
	avatar.queue_redraw()


func _pop_portrait() -> void:
	avatar.scale = Vector2(0.82, 1.12)
	var tw := avatar.create_tween()
	tw.tween_property(avatar, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	name_tab.modulate = Color(2, 2, 2, 1)
	var tw2 := name_tab.create_tween()
	tw2.tween_property(name_tab, "modulate", Color.WHITE, 0.3)


func _process(delta: float) -> void:
	t += delta
	var total := text_lbl.text.length()
	var typing := text_lbl.visible_characters >= 0 and text_lbl.visible_characters < total
	if typing:
		if pause > 0.0:
			pause -= delta
		else:
			var speed := CPS * (0.8 if narrator else 1.0)
			shown_chars += delta * speed
			var before := text_lbl.visible_characters
			var now := mini(int(shown_chars), total)
			if now > before:
				text_lbl.visible_characters = now
				var ch := text_lbl.text[now - 1]
				_type_sound(ch, now)
				if ch in ".!?":
					pause = 0.2
				elif ch == ",":
					pause = 0.08
	talk = lerpf(talk, 1.0 if (typing and pause <= 0.0) else 0.0, minf(1.0, delta * 14.0))
	# piscar
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 0.14
		next_blink = randf_range(2.0, 4.5)
	blink = maxf(0.0, blink - delta)
	hint_lbl.visible = not typing
	hint_lbl.position.x = BOX_POS.x + BOX_SIZE.x - 46 + sin(t * 6.0) * 4.0
	if avatar.visible:
		avatar.queue_redraw()
	if GameData.autotest:
		_advance()


func _type_sound(ch: String, n: int) -> void:
	if ch == " " or narrator or n % 2 != 0:
		return
	var info: Dictionary = CAST.get(speaking, {"voice": 1.4})
	Sfx.play("click", float(info["voice"]) + randf() * 0.18, -17.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()


## O diálogo é modal: segura TODAS as teclas para que Espaço/Enter/Esc não acionem
## atalhos da tela de baixo (ex.: "Jogar" no mapa durante o diálogo final).
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not is_visible_in_tree():
		return
	get_viewport().set_input_as_handled()
	var k := event as InputEventKey
	if k.pressed and not k.echo and (k.keycode == KEY_SPACE or k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER):
		_advance()


func _advance() -> void:
	if text_lbl.visible_characters >= 0 and text_lbl.visible_characters < text_lbl.text.length():
		text_lbl.visible_characters = -1
		shown_chars = 9999.0
		pause = 0.0
		return
	if idx + 1 < lines.size():
		Sfx.play("click")
		_show(idx + 1)
	else:
		set_process(false)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		finished.emit()
		queue_free()


# ---------------- retratos ----------------

func _p(pts: Array, col: Color) -> void:
	if pts.size() < 3:
		return
	avatar.draw_colored_polygon(PackedVector2Array(pts), col)


func _ell(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	if rx < 0.6 or ry < 0.6:
		return
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	avatar.draw_colored_polygon(pts, col)


func _eye(c: Vector2, r: float, iris := Color("2a1d12"), shine := true) -> void:
	if blink > 0.0:
		avatar.draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), iris, 2.5, true)
		return
	_ell(c, r * 0.9, r, Color("fbf6ea"))
	_ell(c + Vector2(0.5, 0.8), r * 0.6, r * 0.7, iris)
	if shine:
		avatar.draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.22, Color(1, 1, 1, 0.9))


func _mouth(c: Vector2, w: float, col := Color("5a2a22")) -> void:
	var open := talk * (0.5 + 0.5 * absf(sin(t * 17.0)))
	if open < 0.12:
		avatar.draw_arc(c + Vector2(0, -w * 0.35), w * 0.6, 0.35, PI - 0.35, 10, col, 2.5, true)
	else:
		_ell(c, w * 0.42, maxf(1.0, w * 0.4 * open), col)


func _draw_avatar() -> void:
	var col: Color = CAST.get(speaking, {"color": UiKit.GOLD})["color"]
	var c := avatar.size * 0.5
	var bob := sin(t * 2.2) * 2.0
	avatar.draw_circle(c + Vector2(0, 6), 88, Color(0, 0, 0, 0.35))
	avatar.draw_circle(c, 86, Color("16110b"))
	avatar.draw_circle(c, 80, col.darkened(0.78))
	avatar.draw_circle(c + Vector2(0, -20), 54, Color(col.r, col.g, col.b, 0.08))
	var cc := c + Vector2(0, 8 + bob)
	match speaking:
		"Arch":
			_arch(cc)
		"Mestre Oren":
			_oren(cc)
		"Tomé, o pastor":
			_tome(cc)
		"Vó Ilda":
			_ilda(cc)
		"Lobo Alfa":
			_alfa(cc)
		"Filhote":
			_filhote(cc)
		_:
			_ell(cc + Vector2(0, 46), 54, 30, Color("3a3a36"))
			avatar.draw_circle(cc + Vector2(0, -8), 32, Color("4a4a44"))
	avatar.draw_arc(c, 86, 0, TAU, 64, col, 4.0, true)
	avatar.draw_arc(c, 80, 0, TAU, 64, Color(0, 0, 0, 0.5), 2.0, true)


func _arch(c: Vector2) -> void:
	var hood := Color("2f5a3a")
	var hood_d := Color("1f3d28")
	var skin := Color("e9c39b")
	_p([c + Vector2(-62, 70), c + Vector2(62, 70), c + Vector2(48, 20), c + Vector2(-48, 20)], hood_d)
	_p([c + Vector2(-50, 40), c + Vector2(-44, -30), c + Vector2(-6, -84), c + Vector2(44, -30), c + Vector2(50, 40)], hood)
	_ell(c + Vector2(0, -4), 32, 36, skin)
	# franja rebelde
	_p([c + Vector2(-34, -16), c + Vector2(-26, -42), c + Vector2(-4, -50), c + Vector2(20, -44), c + Vector2(34, -18), c + Vector2(18, -26), c + Vector2(10, -16), c + Vector2(-2, -28), c + Vector2(-14, -16)], Color("6b4423"))
	_p([c + Vector2(-40, -6), c + Vector2(-30, -48), c + Vector2(0, -64), c + Vector2(30, -48), c + Vector2(40, -6), c + Vector2(30, -34), c + Vector2(0, -54), c + Vector2(-30, -34)], hood_d)
	_eye(c + Vector2(-12, -2), 6.5)
	_eye(c + Vector2(13, -2), 6.5)
	avatar.draw_line(c + Vector2(-19, -14), c + Vector2(-6, -16), Color("6b4423"), 3.0, true)
	avatar.draw_line(c + Vector2(6, -16), c + Vector2(19, -15), Color("6b4423"), 3.0, true)
	for f in [Vector2(-8, 9), Vector2(-4, 12), Vector2(5, 12), Vector2(9, 9)]:
		avatar.draw_circle(c + f, 1.4, Color("c98a5e"))
	_mouth(c + Vector2(1, 20), 12)
	# corda do arco no ombro
	avatar.draw_line(c + Vector2(-56, 64), c + Vector2(30, 18), Color("a8713a"), 5.0, true)


func _oren(c: Vector2) -> void:
	var cloak := Color("4a5a3a")
	var beard := Color("c9c4b8")
	_p([c + Vector2(-70, 70), c + Vector2(70, 70), c + Vector2(54, 16), c + Vector2(-54, 16)], cloak.darkened(0.25))
	_p([c + Vector2(-58, 40), c + Vector2(-54, -30), c + Vector2(0, -78), c + Vector2(54, -30), c + Vector2(58, 40)], cloak)
	_ell(c + Vector2(0, -8), 32, 36, Color("d9b08c"))
	# barba em triângulo
	_p([c + Vector2(-32, 2), c + Vector2(32, 2), c + Vector2(20, 40), c + Vector2(0, 62), c + Vector2(-20, 40)], beard)
	_p([c + Vector2(-14, 10), c + Vector2(14, 10), c + Vector2(10, 16), c + Vector2(-10, 16)], beard.darkened(0.12))
	_p([c + Vector2(-44, -10), c + Vector2(-38, -50), c + Vector2(0, -62), c + Vector2(38, -50), c + Vector2(44, -10), c + Vector2(36, -38), c + Vector2(0, -50), c + Vector2(-36, -38)], cloak.darkened(0.3))
	# olhos estreitos e sobrancelhas grossas
	if blink > 0.0:
		avatar.draw_line(c + Vector2(-17, -10), c + Vector2(-5, -10), Color("2a1d12"), 2.5)
		avatar.draw_line(c + Vector2(5, -10), c + Vector2(17, -10), Color("2a1d12"), 2.5)
	else:
		_ell(c + Vector2(-11, -10), 5, 3, Color("2a1d12"))
		_ell(c + Vector2(11, -10), 5, 3, Color("2a1d12"))
	avatar.draw_line(c + Vector2(-22, -20), c + Vector2(-4, -17), beard, 6.0, true)
	avatar.draw_line(c + Vector2(4, -17), c + Vector2(22, -20), beard, 6.0, true)
	# cicatriz sobre a sobrancelha esquerda
	avatar.draw_line(c + Vector2(-13, -32), c + Vector2(-9, -4), Color("a8665a"), 2.5, true)
	var m := c + Vector2(0, 18)
	var open := talk * absf(sin(t * 15.0))
	_ell(m, 9, maxf(1.5, 5.0 * open + 1.5), Color("4a3028"))
	_p([m + Vector2(-16, -6), m + Vector2(16, -6), m + Vector2(10, 0), m + Vector2(-10, 0)], beard)
	# pena cinzenta cortada no capuz
	var f0 := c + Vector2(40, -42)
	_p([f0, f0 + Vector2(14, -26), f0 + Vector2(22, -30), f0 + Vector2(10, -4)], Color("9aa0a8"))
	avatar.draw_line(f0, f0 + Vector2(18, -30), Color("e6e8ec"), 1.5, true)


func _tome(c: Vector2) -> void:
	_p([c + Vector2(-66, 70), c + Vector2(66, 70), c + Vector2(50, 22), c + Vector2(-50, 22)], Color("8a5a34"))
	_p([c + Vector2(-16, 22), c + Vector2(16, 22), c + Vector2(0, 50)], Color("efe3c8"))
	_ell(c + Vector2(0, -2), 36, 36, Color("c98f62"))
	# barba por fazer
	for k in 14:
		var a := PI * 0.15 + PI * 0.7 * k / 13.0
		avatar.draw_circle(c + Vector2(cos(a) * 26, 6 + sin(a) * 22), 1.3, Color("7a5238"))
	_ell(c + Vector2(-20, 10), 8, 5, Color("e86a5a", 0.55))
	_ell(c + Vector2(20, 10), 8, 5, Color("e86a5a", 0.55))
	var worry := 2.0 + talk * 2.0
	_eye(c + Vector2(-12, -4), 6.0 + talk)
	_eye(c + Vector2(12, -4), 6.0 + talk)
	avatar.draw_line(c + Vector2(-20, -16), c + Vector2(-6, -14 - worry), Color("5a3a24"), 3.0, true)
	avatar.draw_line(c + Vector2(6, -14 - worry), c + Vector2(20, -16), Color("5a3a24"), 3.0, true)
	_ell(c + Vector2(0, 6), 5, 4, Color("b87a52"))
	_mouth(c + Vector2(0, 20), 14)
	# chapéu de palha
	var straw := Color("d8b35a")
	_ell(c + Vector2(0, -32), 72, 14, straw.darkened(0.15))
	_p([c + Vector2(-34, -32), c + Vector2(-28, -68), c + Vector2(28, -68), c + Vector2(34, -32)], straw)
	avatar.draw_rect(Rect2(c + Vector2(-33, -44), Vector2(66, 8)), Color("8a5a34"))
	for k in 5:
		avatar.draw_line(c + Vector2(-24 + k * 12, -66), c + Vector2(-26 + k * 13, -46), straw.darkened(0.2), 1.5)


func _ilda(c: Vector2) -> void:
	var shawl := Color("7a4a6a")
	_p([c + Vector2(-64, 70), c + Vector2(64, 70), c + Vector2(40, 10), c + Vector2(0, 30), c + Vector2(-40, 10)], shawl)
	for k in 7:
		avatar.draw_line(c + Vector2(-56 + k * 18, 66), c + Vector2(-58 + k * 18, 76), shawl.lightened(0.2), 2.0)
	_ell(c + Vector2(0, -4), 30, 34, Color("e2bfa0"))
	# coque branco com agulha
	avatar.draw_circle(c + Vector2(0, -50), 20, Color("efeee8"))
	_ell(c + Vector2(0, -30), 34, 14, Color("e4e2da"))
	avatar.draw_line(c + Vector2(-26, -62), c + Vector2(24, -40), Color("b8862a"), 3.0, true)
	avatar.draw_circle(c + Vector2(-26, -62), 4, Color("d9a8e8"))
	# olhos sorridentes e rugas
	avatar.draw_arc(c + Vector2(-11, -2), 6, PI + 0.3, TAU - 0.3, 8, Color("3a2a22"), 2.5, true)
	avatar.draw_arc(c + Vector2(11, -2), 6, PI + 0.3, TAU - 0.3, 8, Color("3a2a22"), 2.5, true)
	for s in [-1.0, 1.0]:
		avatar.draw_line(c + Vector2(s * 20, -2), c + Vector2(s * 26, -6), Color("b8957a"), 1.5)
		avatar.draw_line(c + Vector2(s * 20, 2), c + Vector2(s * 26, 4), Color("b8957a"), 1.5)
		avatar.draw_line(c + Vector2(s * 14, 10), c + Vector2(s * 10, 20), Color("c9a58a"), 1.5)
	_mouth(c + Vector2(0, 18), 11)
	# colar de contas de osso
	for k in 7:
		var a := PI * 0.2 + PI * 0.6 * k / 6.0
		avatar.draw_circle(c + Vector2(cos(a) * 28, 26 + sin(a) * 14), 3.2, Color("ece4cc"))


func _alfa(c: Vector2) -> void:
	var g := Color("4b4f5a")
	var gd := Color("2f323a")
	var light := Color("8a8f98")
	var snarl := talk * absf(sin(t * 9.0))
	# crina em serrote
	for k in 7:
		var x := -60.0 + k * 20.0
		_p([c + Vector2(x - 12, -30), c + Vector2(x, -70 - absf(3 - k) * -4.0), c + Vector2(x + 12, -30)], gd)
	# orelhas
	_p([c + Vector2(-46, -30), c + Vector2(-50, -84), c + Vector2(-16, -46)], g)
	_p([c + Vector2(46, -30), c + Vector2(50, -84), c + Vector2(16, -46)], g)
	_p([c + Vector2(-42, -38), c + Vector2(-46, -72), c + Vector2(-24, -48)], Color("6a4a4a"))
	_p([c + Vector2(42, -38), c + Vector2(46, -72), c + Vector2(24, -48)], Color("6a4a4a"))
	# cabeça
	_p([c + Vector2(-58, -30), c + Vector2(0, -56), c + Vector2(58, -30), c + Vector2(64, 20), c + Vector2(30, 60), c + Vector2(-30, 60), c + Vector2(-64, 20)], g)
	_p([c + Vector2(-30, 0), c + Vector2(30, 0), c + Vector2(26, 50), c + Vector2(0, 64), c + Vector2(-26, 50)], light)
	# queimadura de geada na bochecha
	_p([c + Vector2(30, -10), c + Vector2(54, -4), c + Vector2(58, 18), c + Vector2(40, 26), c + Vector2(34, 8)], Color("cfeaff", 0.85))
	avatar.draw_line(c + Vector2(36, 0), c + Vector2(50, 16), Color.WHITE, 1.5)
	avatar.draw_line(c + Vector2(44, -2), c + Vector2(40, 18), Color.WHITE, 1.5)
	# olhos vermelhos com brilho
	for s in [-1.0, 1.0]:
		var e := c + Vector2(s * 24, -16)
		avatar.draw_circle(e, 13, Color(1, 0.25, 0.15, 0.18 + 0.1 * sin(t * 4.0)))
		_p([e + Vector2(-11 * s, -4), e + Vector2(11 * s, -8), e + Vector2(8 * s, 4), e + Vector2(-8 * s, 3)], Color("ff4b3a"))
		avatar.draw_circle(e + Vector2(1 * s, -1), 2.6, Color("1a1a1a"))
		avatar.draw_line(e + Vector2(-14 * s, -14), e + Vector2(10 * s, -8), gd, 4.0, true)
	# cicatriz no olho esquerdo
	avatar.draw_line(c + Vector2(-34, -34), c + Vector2(-16, 2), Color("c26b5a"), 3.0, true)
	# focinho, nariz e dentes
	_ell(c + Vector2(0, 22), 10, 7, Color("1a1a1a"))
	var jaw := 34.0 + snarl * 10.0
	_ell(c + Vector2(0, jaw + 4), 18, 4 + snarl * 6.0, Color("3a1a1a"))
	for s in [-1.0, 1.0]:
		_p([c + Vector2(s * 14, jaw - 2), c + Vector2(s * 9, jaw - 2), c + Vector2(s * 11.5, jaw + 8 + snarl * 4.0)], Color("efe6d0"))


func _filhote(c: Vector2) -> void:
	var fur := Color("c9ccd2")
	var fur_d := Color("9aa0aa")
	var cream := Color("f3ead6")
	var tilt := sin(t * 1.6) * 0.08
	# orelhas grandes demais
	_ell(c + Vector2(-34, -44), 18, 34, fur_d, -0.45 + tilt)
	_ell(c + Vector2(34, -44), 18, 34, fur_d, 0.45 + tilt)
	_ell(c + Vector2(-34, -42), 10, 22, Color("e8b4b4"), -0.45 + tilt)
	_ell(c + Vector2(34, -42), 10, 22, Color("e8b4b4"), 0.45 + tilt)
	# floco de geada na orelha esquerda
	var fl := c + Vector2(-44, -66)
	for k in 3:
		var a := PI * k / 3.0
		avatar.draw_line(fl - Vector2(cos(a), sin(a)) * 7, fl + Vector2(cos(a), sin(a)) * 7, Color("e6f6ff"), 2.0, true)
	# corpo e cabeça redonda
	_ell(c + Vector2(0, 58), 46, 22, fur_d)
	_ell(c + Vector2(0, 2), 50, 46, fur)
	_ell(c + Vector2(0, 26), 28, 22, cream)
	# olhos enormes
	for s in [-1.0, 1.0]:
		var e := c + Vector2(s * 20, -4)
		if blink > 0.0:
			avatar.draw_arc(e, 9, 0.2, PI - 0.2, 10, Color("1a1a1a"), 3.0, true)
		else:
			_ell(e, 10, 12, Color("141414"))
			avatar.draw_circle(e + Vector2(-3, -4), 4, Color(1, 1, 1, 0.95))
			avatar.draw_circle(e + Vector2(3, 4), 1.8, Color(1, 1, 1, 0.7))
	_ell(c + Vector2(0, 16), 7, 5, Color("2a2a2a"))
	var open := talk * absf(sin(t * 12.0))
	avatar.draw_arc(c + Vector2(-5, 22), 5, 0.2, PI - 0.4, 8, Color("2a2a2a"), 2.0, true)
	avatar.draw_arc(c + Vector2(5, 22), 5, 0.4, PI - 0.2, 8, Color("2a2a2a"), 2.0, true)
	if open > 0.15:
		_ell(c + Vector2(0, 31), 4, 3 + open * 4.0, Color("e8848a"))
	_ell(c + Vector2(-32, 18), 7, 4, Color("e8a0a8", 0.5))
	_ell(c + Vector2(32, 18), 7, 4, Color("e8a0a8", 0.5))
