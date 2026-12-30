extends Control
## Caixa de diálogo da história (só nos marcos).
## API: Dialog.new(); setup(lines: Array de [falante, texto, emoção opcional]); sinal finished.
## Emoções: "bravo", "triste", "surpreso", "serio", "feliz", "medo", "dor". Os rostos são recortes sobre o
## retrato parado: art/retrato_<quem>_emocoes.png, com as medidas em art/pers/retratos.json. Quem não tem
## aquele rosto fala com o de repouso.
## Falante "Narrador" (ou "") vira uma linha de conto: itálico, centralizada, sem retrato.

signal finished

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")

const Lay = preload("res://scripts/lay.gd")

var BOX_SIZE := Vector2(852, 330)
var BOX_POS := Vector2(24, 1200)
const PORTRAIT := 400.0
const CPS := 52.0 # letras por segundo

# img = retrato, voice = tom da "voz" (clique de digitação), dir = fala do lado direito, vira = espelhar
const CAST := {
	"Arch": {"img": "arch", "voice": 1.75},
	"Mestre Oren": {"img": "oren", "vira": true, "voice": 1.15, "dir": true},
	"Tomé, o pastor": {"img": "tome", "vira": true, "voice": 1.55, "dir": true},
	"Vó Ilda": {"img": "ilda", "vira": true, "voice": 1.35, "dir": true},
	"Lobo Alfa": {"img": "lobo_alfa", "voice": 0.55, "dir": true},
	"Filhote": {"img": "filhote", "voice": 2.4, "dir": true},
	"Batedor": {"img": "batedor", "voice": 1.0, "dir": true},
	"Cardo": {"img": "cardo", "voice": 0.75, "dir": true},
	"Nico": {"img": "nico", "voice": 2.0, "dir": true},
	"Guarda": {"img": "guarda", "voice": 0.95, "dir": true},
	"Capitã Íris": {"img": "iris", "voice": 1.5, "dir": true},
	"Rei Aldemar": {"img": "rei", "voice": 0.85, "dir": true},
	"Malva": {"img": "malva", "voice": 1.6, "dir": true},
	"Brígida": {"img": "brigida", "voice": 1.2, "dir": true},
	"Goblin": {"img": "goblin", "voice": 2.2, "dir": true},
	"Grumo": {"img": "goblin_rei", "voice": 0.6, "dir": true},
	"Pirata": {"img": "pirata", "voice": 0.9, "dir": true},
	"A Sombra": {"img": "sombra", "voice": 0.45, "dir": true},
	"Eco da Sombra": {"img": "sombra", "voice": 0.55, "dir": true},
	"Teodor": {"img": "teodor", "voice": 0.6, "dir": true},
	"Capa Cinzenta": {"img": "bram", "voice": 0.8, "dir": true},
	"Bram": {"img": "bram", "voice": 0.8, "dir": true},
	"Cavaleiro": {"img": "cavaleiro", "voice": 0.7, "dir": true},
	"Lia": {"img": "lia", "voice": 2.1, "dir": true},
	"Mãe da Lia": {"img": "mae", "voice": 1.45, "dir": true},
	"Grumaço": {"img": "goblin_pai", "voice": 0.5, "dir": true},
	"Diário de Celeste": {"voice": 1.4},
	"Narrador": {"voice": 1.0},
}

var lines: Array = []
var fundo := ""                 # cenário atrás da conversa ("" = a própria tela, escurecida)
var idx := 0
var shown_chars := 0.0
var pause := 0.0
var t := 0.0
var talk := 0.0
var blink := 0.0
var next_blink := 2.0
var speaking := ""
var emocao := ""
var narrator := false

var dim_rect: ColorRect
var box: PanelContainer
var name_tab: PanelContainer
var name_lbl: Label
var text_lbl: Label
var hint_lbl: Label
var avatar: Control
var pal: Control               # tudo que sobe junto: busto, caixa, texto e nome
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
	if fundo != "":
		var pic := TextureRect.new()
		pic.texture = Art.tex(fundo)
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
	dim_rect = ColorRect.new()
	dim_rect.color = Color(0.01, 0.02, 0.015, 0.0)
	dim_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim_rect)

	pal = Control.new()
	pal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pal)
	avatar = Control.new()
	avatar.size = Vector2(PORTRAIT, PORTRAIT)
	avatar.pivot_offset = Vector2(PORTRAIT * 0.5, PORTRAIT)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.draw.connect(_draw_avatar)
	pal.add_child(avatar)

	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.parchment_box())
	box.position = BOX_POS
	box.size = BOX_SIZE
	box.custom_minimum_size = BOX_SIZE
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pal.add_child(box)

	normal_settings = LabelSettings.new()
	normal_settings.font_size = 36
	normal_settings.font_color = UiKit.INK
	normal_settings.line_spacing = 4
	italic_settings = LabelSettings.new()
	var it := FontVariation.new()
	it.base_font = ThemeDB.fallback_font
	it.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.24, 1), Vector2.ZERO)
	italic_settings.font = it
	italic_settings.font_size = 36
	italic_settings.font_color = UiKit.INK
	italic_settings.line_spacing = 4

	text_lbl = Label.new()
	text_lbl.label_settings = normal_settings
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_lbl.position = BOX_POS + Vector2(36, 48)
	text_lbl.size = Vector2(BOX_SIZE.x - 72, BOX_SIZE.y - 84)
	pal.add_child(text_lbl)

	hint_lbl = UiKit.label("▸", 30, Color("c4761a"), 0)
	hint_lbl.position = BOX_POS + BOX_SIZE - Vector2(50, 60)
	pal.add_child(hint_lbl)

	name_tab = PanelContainer.new()
	name_tab.add_theme_stylebox_override("panel", UiKit.button_box("wood", 0))
	name_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pal.add_child(name_tab)
	name_lbl = UiKit.label("", 26, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
	name_tab.add_child(name_lbl)

	_show(0)
	_intro()


# ---------------- entrada e troca de falas ----------------

func _intro() -> void:
	create_tween().tween_property(dim_rect, "color:a", 0.6, 0.35)
	pal.position.y = 720.0
	create_tween().tween_property(pal, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("swap", 0.8, -10.0)


func _show(i: int) -> void:
	var prev := speaking
	var emo_antes := emocao
	idx = i
	speaking = str(lines[i][0])
	emocao = str(lines[i][2]) if (lines[i] as Array).size() > 2 else ""
	narrator = speaking == "" or speaking == "Narrador"
	var info: Dictionary = CAST.get(speaking, {"voice": 1.4})
	text_lbl.text = tr(str(lines[i][1]))
	text_lbl.visible_characters = 0
	shown_chars = 0.0
	pause = 0.12
	text_lbl.label_settings = italic_settings if narrator else normal_settings
	text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narrator else HORIZONTAL_ALIGNMENT_LEFT
	text_lbl.position = BOX_POS + Vector2(46, 36 if narrator else 50)
	text_lbl.size = Vector2(BOX_SIZE.x - 92, BOX_SIZE.y - (72 if narrator else 92))
	name_tab.visible = not narrator
	avatar.visible = not narrator
	name_lbl.text = tr(speaking)
	name_tab.reset_size()
	# Arch à esquerda, os outros à direita; a placa do nome fica do lado livre do busto
	var dir := bool(info.get("dir", false))
	avatar.position = Vector2(BOX_POS.x + BOX_SIZE.x - PORTRAIT - 6.0 if dir else BOX_POS.x + 6.0, BOX_POS.y - PORTRAIT + 34.0)
	name_tab.position = Vector2(BOX_POS.x + 34.0 if dir else BOX_POS.x + BOX_SIZE.x - name_tab.size.x - 34.0, BOX_POS.y - 36.0)
	if speaking == prev and not narrator and emocao != emo_antes:
		_troca_rosto()
	if speaking != prev and not narrator:
		_pop_portrait(dir)
		if speaking == "Lobo Alfa":
			Sfx.play("roar", 0.75, -6.0)
		elif speaking == "Filhote":
			Sfx.play("sparkle", 1.6, -12.0)
	text_lbl.modulate.a = 1.0
	if narrator:
		text_lbl.modulate.a = 0.0
		text_lbl.create_tween().tween_property(text_lbl, "modulate:a", 1.0, 0.4)
	avatar.queue_redraw()


## Mudou de humor no meio da conversa: um tranco curto, sem sair do lugar.
func _troca_rosto() -> void:
	avatar.scale = Vector2(1.03, 0.95)
	avatar.create_tween().tween_property(avatar, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Quem começa a falar entra de baixo, esticado, e assenta com mola.
func _pop_portrait(dir: bool) -> void:
	var y := avatar.position.y
	avatar.position.y = y + 150.0
	avatar.scale = Vector2(0.90, 1.12)
	avatar.rotation = 0.10 if dir else -0.10
	var tw := avatar.create_tween().set_parallel()
	tw.tween_property(avatar, "position:y", y, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(avatar, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(avatar, "rotation", 0.0, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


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
				if ch in ".!?。！？":
					pause = 0.2
				elif ch in ",，、":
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

## Busto em 3D (art/retrato_<quem>[_fala|_pisca].png) que sai de trás da caixa. Arch fala da
## esquerda; os outros, da direita, virados para ele. A emoção troca só o pedaço do rosto que muda.
static var _emocoes = null


static func recortes(quem: String, emo: String) -> Dictionary:
	if _emocoes == null:
		var c := "res://art/pers/retratos.json"
		var d = JSON.parse_string(FileAccess.get_file_as_string(c)) if FileAccess.file_exists(c) else null
		_emocoes = d if d is Dictionary else {}
	return (_emocoes.get(quem, {}) as Dictionary).get(emo, {})


func _draw_avatar() -> void:
	var info: Dictionary = CAST.get(speaking, {})
	if not info.has("img"):
		return
	var quem := str(info["img"])
	var n := "retrato_" + quem
	var estado := ""
	if talk > 0.4 and sin(t * 21.0) + sin(t * 13.7) > 0.15:
		estado = "fala"
	elif blink > 0.0:
		estado = "pisca"
	var rec := recortes(quem, emocao)
	var folha := Art.tex(n + "_emocoes") if not rec.is_empty() else null
	var tx: Texture2D = Art.tex(n + "_" + estado) if estado != "" and folha == null else null
	if tx == null:
		tx = Art.tex(n)
	if tx == null:
		return
	var vira := -1.0 if bool(info.get("vira", false)) else 1.0
	var resp := sin(t * 2.1) * 0.008
	var fala := talk * absf(sin(t * 10.0)) * 0.02
	avatar.draw_set_transform(Vector2(PORTRAIT * 0.5, PORTRAIT), sin(t * 1.3) * 0.012, Vector2(vira * (1.0 - resp), 1.0 + resp + fala))
	avatar.draw_texture_rect(tx, Rect2(-PORTRAIT * 0.5, -PORTRAIT, PORTRAIT, PORTRAIT), false)
	if folha != null:
		# [x, y, largura, altura no retrato de 360, x, y na folha]
		var r: Array = rec.get(estado if estado != "" else "base", rec.get("base", []))
		if r.size() == 6:
			var k := PORTRAIT / 360.0
			avatar.draw_texture_rect_region(folha, Rect2(-PORTRAIT * 0.5 + r[0] * k, -PORTRAIT + r[1] * k, r[2] * k, r[3] * k), Rect2(r[4], r[5], r[2], r[3]))
	avatar.draw_set_transform(Vector2.ZERO)
