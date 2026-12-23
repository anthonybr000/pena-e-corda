extends Control
## Painel de configurações: vídeo, efeitos, áudio e acessibilidade (pergaminho, abas por coluna).

const UiKit = preload("res://scripts/ui_kit.gd")
const Hud = preload("res://scripts/ui_hud.gd")

signal closed

var reset_armed := false
var reset_btn: Button
var close_btn: Button
var panel: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiKit.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(self, 0.65, _close)
	panel = UiKit.window("Opções", 850, "wood", 34)
	UiKit.center_in(self, panel)
	var v := UiKit.body(panel)
	v.add_theme_constant_override("separation", 14)
	var cols := VBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cols)
	var g := _column(cols, "Vídeo")
	var desk := not OS.has_feature("mobile")
	if desk:
		_option(g, "Modo de janela", ["Janela", "Tela cheia", "Tela cheia exclusiva"], "window_mode")
	var res_names := []
	for r in GameData.RESOLUTIONS:
		res_names.append("%d × %d" % [r.x, r.y])
	if desk:
		_option(g, "Resolução (janela)", res_names, "resolution")
		_check(g, "Sincronia vertical (VSync)", "vsync")
	var fps_vals := [0, 30, 60, 120, 144, 240]
	var fps_opt := _option(g, "Limite de FPS", ["Sem limite", "30", "60", "120", "144", "240"], "", maxi(0, fps_vals.find(int(GameData.settings.fps_cap))))
	fps_opt.item_selected.connect(func(i): _apply_setting("fps_cap", fps_vals[i]))
	_option(g, "Qualidade dos efeitos", GameData.FX_NAMES, "fx_quality")

	var g2 := _column(cols, "Jogo e áudio")
	_slider(g2, "Volume dos efeitos", "sfx_volume")
	_slider(g2, "Volume da música", "music_volume")
	_option(g2, "Desafios de toque", ["Normal", "Fácil", "Desligado"], "touch_qte")
	_check(g2, "Dica após 7 s parado", "hint")
	_check(g2, "Tremor de tela", "shake")
	_check(g2, "Flashes de tela", "flashes")
	var ts := _option(g2, "Tamanho do texto", ["Normal", "Grande", "Maior"], "", UiKit.text_scale_index())
	ts.item_selected.connect(_text_scale)

	var note := UiKit.wrap(UiKit.ink("Efeitos e tamanho do texto valem a partir da próxima tela.", 17, UiKit.INK_SOFT), 740.0)
	v.add_child(note)
	v.add_child(UiKit.divider(740))
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 14)
	btns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(btns)
	reset_btn = UiKit.button("Apagar progresso…", Vector2(330, 60), false, 19)
	reset_btn.tooltip_text = "Apaga fases, estrelas, moedas e melhorias. Pede confirmação."
	reset_btn.pressed.connect(_reset)
	btns.add_child(reset_btn)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btns.add_child(sp)
	close_btn = UiKit.button("Fechar", Vector2(300, 68), true, 26)
	close_btn.pressed.connect(_close)
	btns.add_child(close_btn)
	UiKit.add_keycap(close_btn, "Esc")
	UiKit.keys(self, {KEY_ESCAPE: close_btn, KEY_ENTER: close_btn})
	UiKit.pop_in(panel)


func _column(parent: Control, title: String) -> GridContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(col)
	var h := UiKit.ink(title, 24, UiKit.FOREST, HORIZONTAL_ALIGNMENT_LEFT, true)
	col.add_child(h)
	col.add_child(UiKit.divider(740, Color(0.18, 0.35, 0.22, 0.6)))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 8)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(g)
	return g


func _row_label(g: GridContainer, txt: String) -> void:
	var l := UiKit.ink(txt, 20, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT)
	l.custom_minimum_size = Vector2(370, 78)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.add_child(l)


func _option(g: GridContainer, txt: String, items: Array, key: String, selected := -1) -> OptionButton:
	_row_label(g, txt)
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(350, 78)
	o.focus_mode = Control.FOCUS_NONE
	o.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for it in items:
		o.add_item(str(it))
	if key != "":
		o.select(clampi(int(GameData.settings[key]), 0, items.size() - 1))
		o.item_selected.connect(func(i): _apply_setting(key, i))
	else:
		o.select(selected)
	o.pressed.connect(func(): Sfx.play("click", 1.1, -6.0))
	o.item_selected.connect(func(_i): Sfx.play("click", 1.3, -4.0))
	g.add_child(o)
	return o


func _check(g: GridContainer, txt: String, key: String) -> void:
	_row_label(g, txt)
	var h := UiKit.hbox(10, false)
	var c := CheckButton.new()
	c.focus_mode = Control.FOCUS_NONE
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.custom_minimum_size = Vector2(96, 78)
	c.button_pressed = bool(GameData.settings[key])
	h.add_child(c)
	var state := UiKit.ink("Ligado" if c.button_pressed else "Desligado", 19, UiKit.P_BUY if c.button_pressed else UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true)
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(state)
	c.toggled.connect(_toggled.bind(key, state))
	g.add_child(h)


func _toggled(on: bool, key: String, state: Label) -> void:
	state.text = "Ligado" if on else "Desligado"
	state.label_settings.font_color = UiKit.P_BUY if on else UiKit.INK_SOFT
	Sfx.play("click", 1.25 if on else 0.9, -4.0)
	_apply_setting(key, on)


func _slider(g: GridContainer, txt: String, key: String) -> void:
	_row_label(g, txt)
	var h := UiKit.hbox(12, false)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(GameData.settings[key])
	s.custom_minimum_size = Vector2(250, 78)
	s.focus_mode = Control.FOCUS_NONE
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	h.add_child(s)
	var val := UiKit.ink("%d%%" % int(round(s.value * 100)), 20, UiKit.INK, HORIZONTAL_ALIGNMENT_RIGHT, true)
	val.custom_minimum_size = Vector2(90, 0)
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(val)
	s.value_changed.connect(_slid.bind(key, val))
	s.drag_ended.connect(func(_c): Sfx.play("coin"))
	g.add_child(h)


func _slid(v: float, key: String, val: Label) -> void:
	val.text = "%d%%" % int(round(v * 100))
	_apply_setting(key, v)


func _text_scale(i: int) -> void:
	UiKit.set_text_scale(float(UiKit.TEXT_SCALES[i]))
	get_tree().root.theme = UiKit.get_theme()


func _apply_setting(key: String, val) -> void:
	GameData.settings[key] = val
	GameData.save_settings()
	GameData.apply_settings()


func _reset() -> void:
	if reset_armed:
		return
	reset_armed = true
	# confirmação em janela própria, com o perigo em vermelho
	var layer := Control.new()
	layer.theme = UiKit.get_theme()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(layer, 0.55, _cancel_reset.bind(layer))
	var win := UiKit.window("Apagar progresso?", 800, "danger", 30)
	UiKit.center_in(layer, win)
	var v := UiKit.body(win)
	var msg := UiKit.ink("Isso apaga todas as fases, estrelas, moedas, materiais e melhorias. Não dá para desfazer.", 20, UiKit.INK)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(700, 0)
	v.add_child(msg)
	var row := UiKit.hbox(14)
	v.add_child(row)
	var keep := UiKit.button("Manter progresso", Vector2(360, 64), true, 22)
	keep.pressed.connect(_cancel_reset.bind(layer))
	row.add_child(keep)
	UiKit.add_keycap(keep, "Esc")
	var del := UiKit.button("Apagar tudo", Vector2(270, 64), false, 22, "danger")
	del.pressed.connect(_do_reset)
	row.add_child(del)
	UiKit.keys(layer, {KEY_ESCAPE: keep, KEY_ENTER: keep})
	UiKit.pop_in(win)


func _cancel_reset(layer: Control) -> void:
	reset_armed = false
	layer.queue_free()


func _do_reset() -> void:
	GameData.reset_progress()
	_close()
	var m = get_tree().root.get_node_or_null("Main")
	if m:
		m.goto_map({})


func _close() -> void:
	closed.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(get_parent().queue_free)
