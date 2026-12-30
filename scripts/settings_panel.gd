extends Control
## Painel de configurações: vídeo, efeitos, áudio e acessibilidade (pergaminho, abas por coluna).

const UiKit = preload("res://scripts/ui_kit.gd")
const Hud = preload("res://scripts/ui_hud.gd")
const Loc = preload("res://scripts/loc.gd")
const Legal = preload("res://scripts/legal.gd")
const Opiniao = preload("res://scripts/opiniao.gd")
const Vibra = preload("res://scripts/vibra.gd")
const Unlocks = preload("res://scripts/unlocks.gd")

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
	v.add_theme_constant_override("separation", 12)
	var g := _grid(v)
	var lg := _option(g, "Idioma", Loc.names(), "", Loc.index())
	lg.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lg.get_popup().auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lg.item_selected.connect(_language)
	_slider(g, "Volume dos efeitos", "sfx_volume")
	_slider(g, "Volume da música", "music_volume")
	if Unlocks.has("toques"):
		_option(g, "Desafios de toque", ["Normal", "Fácil", "Desligado"], "touch_qte")
	var ts := _option(g, "Tamanho do texto", ["Normal", "Grande", "Maior"], "", UiKit.text_scale_index())
	ts.item_selected.connect(_text_scale)
	_option(g, "Qualidade dos efeitos", GameData.FX_NAMES, "fx_quality")
	if not OS.has_feature("mobile"):
		_option(g, "Modo de janela", ["Janela", "Tela cheia", "Tela cheia exclusiva"], "window_mode")
	_check(g, "Dica após 7 s parado", "hint")
	if OS.has_feature("mobile") or GameData.autotest or GameData.args.has("shots") or GameData.args.has("qa"):
		_check(g, "Vibração", "vibrate")
	_check(g, "Tremor de tela", "shake")
	_check(g, "Flashes de tela", "flashes")
	v.add_child(UiKit.divider(740))
	var op := UiKit.button("Enviar opinião", Vector2(734, 62), false, 24, "buy")
	op.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	op.pressed.connect(func(): Opiniao.open(get_parent()))
	v.add_child(op)
	var links := UiKit.hbox(12)
	v.add_child(links)
	var pv := UiKit.button("Privacidade", Vector2(250, 60), false, 20)
	pv.pressed.connect(_privacy)
	links.add_child(pv)
	var tm := UiKit.button("Termos de uso", Vector2(250, 60), false, 20)
	tm.pressed.connect(func(): Legal.open(get_parent(), "terms"))
	links.add_child(tm)
	var cr := UiKit.button("Créditos", Vector2(220, 60), false, 20)
	cr.pressed.connect(func(): Legal.open(get_parent(), "credits"))
	links.add_child(cr)
	var cines := _cines()
	if not cines.is_empty():
		var rv := UiKit.button("Rever cinemáticas", Vector2(734, 62), false, 22)
		rv.name = "ReverCinemas"
		rv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rv.pressed.connect(_rever.bind(cines))
		v.add_child(rv)
	if GameData.dev():
		var dv := UiKit.button("Modo desenvolvedor", Vector2(734, 62), false, 24, "danger")
		dv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		dv.pressed.connect(func():
			var m = get_tree().root.get_node_or_null("Main")
			if m:
				m.open_dev()
			_close())
		v.add_child(dv)
	var btns := UiKit.hbox(14)
	v.add_child(btns)
	reset_btn = UiKit.button("Apagar progresso", Vector2(380, 64), false, 20)
	reset_btn.pressed.connect(_reset)
	btns.add_child(reset_btn)
	close_btn = UiKit.button("Fechar", Vector2(340, 68), true, 26)
	close_btn.pressed.connect(_close)
	btns.add_child(close_btn)
	UiKit.keys(self, {KEY_ESCAPE: close_btn, KEY_ENTER: close_btn})
	UiKit.pop_in(panel)


const Cinema = preload("res://scripts/cinema.gd")
## Fase que precisa estar vencida (ou aberta) para rever cada cena.
const CINE_AT := [["farol", "O farol", 51], ["caverna", "A Caverna do Eco", 56], ["parede", "A parede de Teodor", 66], ["trono", "O Trono de Gelo", 100], ["fim100", "O amanhecer", 101], ["festa", "A festa no castelo", 101], ["cinzas", "Pedravale em chamas", 105], ["tesouro", "A sala do tesouro", 150]]


func _cines() -> Array:
	var n := 101 if GameData.stage_stars(100) > 0 else GameData.unlocked
	return CINE_AT.filter(func(c): return n >= int(c[2]) and Cinema.tem(str(c[0])))


func _rever(lista: Array) -> void:
	var layer := Control.new()
	layer.theme = UiKit.get_theme()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(layer, 0.55, layer.queue_free)
	var win := UiKit.window("Cinemáticas", 760, "wood", 32)
	UiKit.center_in(layer, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 12)
	for c in lista:
		var b := UiKit.button(str(c[1]), Vector2(600, 72), false, 25)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): Cinema.toca(get_tree().root, str(c[0])))
		v.add_child(b)
	var x := UiKit.button("Fechar", Vector2(320, 66), true, 24)
	x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(layer.queue_free)
	v.add_child(x)
	UiKit.pop_in(win)


func _grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 4)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)
	return g


## Troca de idioma: vale na hora; a tela de trás é refeita ao fechar.
func _language(i: int) -> void:
	Loc.set_lang(str(Loc.LANGS[i][0]))
	UiKit.reload_fonts()
	get_tree().root.theme = UiKit.get_theme()
	var layer := get_parent()
	var m = get_tree().root.get_node_or_null("Main")
	if m:
		m.refresh_screen()
	# reabre a janela já no idioma novo
	var p = load("res://scripts/settings_panel.gd").new()
	layer.add_child(p)
	queue_free()


## Privacidade: política, idade, anúncios personalizados e o formulário do Google quando exigido.
func _privacy() -> void:
	var layer := Control.new()
	layer.theme = UiKit.get_theme()
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(layer, 0.55, layer.queue_free)
	var win := UiKit.window("Privacidade", 820, "wood", 32)
	UiKit.center_in(layer, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 14)
	var pol := UiKit.button("Política de privacidade", Vector2(620, 66), false, 24)
	pol.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pol.pressed.connect(func(): Legal.open(get_parent(), "privacy"))
	v.add_child(pol)
	var g := _grid(v)
	var ages := ["", "13", "17", "18"]
	var ag := _option(g, "Faixa de idade", ["Não informada", "Menos de 13", "13 a 17", "18 ou mais"], "", maxi(0, ages.find(str(GameData.settings.age))))
	var box := VBoxContainer.new()
	v.add_child(box)
	ag.item_selected.connect(func(i):
		GameData.settings.age = ages[i]
		if ages[i] != "18":
			GameData.settings.ads_personal = false
		GameData.save_settings()
		Ads.apply_age()
		_ads_row(box))
	_ads_row(box)
	if Ads.privacy_form:
		var gf := UiKit.button("Opções de anúncios do Google", Vector2(620, 66), false, 22)
		gf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		gf.pressed.connect(func(): Ads.open_privacy_form())
		v.add_child(gf)
	v.add_child(UiKit.wrap(UiKit.ink("Seu progresso fica só neste aparelho. Não pedimos nome, e-mail nem login.", 18, UiKit.INK_SOFT), 720.0))
	var b := UiKit.button("Fechar", Vector2(320, 66), true, 25)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(layer.queue_free)
	v.add_child(b)
	UiKit.keys(layer, {KEY_ESCAPE: b})
	UiKit.pop_in(win)


## Chave dos anúncios personalizados: só aparece para maiores de 18.
func _ads_row(box: Control) -> void:
	for c in box.get_children():
		c.queue_free()
	if str(GameData.settings.age) == "18":
		_check(_grid(box), "Anúncios personalizados", "ads_personal")
	else:
		box.add_child(UiKit.wrap(UiKit.ink("Anúncios personalizados ficam desligados para menores de 18 anos.", 18, UiKit.INK_SOFT), 720.0))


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
	if key == "vibrate" and on:
		Vibra.ev("5")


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
