extends CanvasLayer
## Janela das vidas: quantas há, quando volta a próxima e o convite para ver 2 anúncios por +1 vida.

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")

signal closed

var root: Control
var win: Control
var hearts: Array = []
var clock: Label
var ad_btn: Button
var ad_note: Label
var note: Label


static func open(parent: Node) -> CanvasLayer:
	var g = load("res://scripts/lives.gd").new()
	parent.add_child(g)
	return g


func _ready() -> void:
	layer = 92
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = UiKit.get_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.7, _close)
	win = UiKit.window("Vidas", 800, "gold", 34)
	UiKit.center_in(root, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 16)
	var row := UiKit.hbox(10)
	v.add_child(row)
	for i in GameData.LIVES_MAX:
		var h := Art.rect("heart0", Vector2(116, 116))
		h.pivot_offset = Vector2(58, 58)
		row.add_child(h)
		hearts.append(h)
	clock = UiKit.ink("", 28, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true)
	v.add_child(clock)
	note = UiKit.wrap(UiKit.ink("Versão de teste: jogar não gasta vida. Os corações valem só para a colheita rápida." if GameData.beta()
			else "Vencer não gasta vida. Perder ou desistir gasta 1. Uma volta a cada 20 minutos.", 19, UiKit.INK_SOFT), 700.0)
	v.add_child(note)
	ad_btn = UiKit.button("", Vector2(620, 80), false, 26, "buy")
	ad_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ad_btn.pressed.connect(_watch)
	v.add_child(ad_btn)
	ad_note = UiKit.wrap(UiKit.ink("", 18, UiKit.INK_SOFT), 700.0)
	v.add_child(ad_note)
	var b := UiKit.button("Fechar", Vector2(300, 64), false, 24)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_close)
	v.add_child(b)
	UiKit.keys(win, {KEY_ESCAPE: b})
	UiKit.pop_in(win)
	_refresh()
	var tm := Timer.new()
	tm.wait_time = 0.5
	tm.autostart = true
	tm.timeout.connect(_refresh)
	add_child(tm)


func _refresh() -> void:
	var n := GameData.lives_now()
	for i in hearts.size():
		var on: bool = i < n
		var had = hearts[i].get_meta("on") if hearts[i].has_meta("on") else null
		if on != had:
			hearts[i].texture = Art.tex("heart1" if on else "heart0")
			hearts[i].set_meta("on", on)
			if on and had == false:
				# vida nova: salta com mola
				hearts[i].scale = Vector2(0.4, 0.4)
				hearts[i].create_tween().tween_property(hearts[i], "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				Sfx.play("heal", 1.2)
	var full := n >= GameData.LIVES_MAX
	clock.text = tr("Vidas cheias!") if full else tr("Próxima vida em %s") % GameData.life_clock()
	var can := Ads.ready() and not full
	ad_btn.visible = can
	ad_note.visible = can
	if can:
		ad_btn.text = tr("Ver anúncio (%d de %d)") % [GameData.life_ads + 1, GameData.ADS_PER_LIFE]
		ad_note.text = tr("%d anúncios = +1 vida. É opcional.") % GameData.ADS_PER_LIFE


func _watch() -> void:
	ad_btn.disabled = true
	var ok: bool = await Ads.rewarded("vida")
	ad_btn.disabled = false
	if ok:
		GameData.life_ad_watched()
	else:
		ad_note.text = tr("Nenhum anúncio disponível agora. Tente mais tarde.")
		ad_note.visible = true
		return
	_refresh()


func _close() -> void:
	closed.emit()
	queue_free()
