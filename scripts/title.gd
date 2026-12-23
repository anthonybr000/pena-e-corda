extends Node2D
## Tela de abertura: Arch no campo, o nome do jogo, Jogar, idioma e os textos legais.

const UiKit = preload("res://scripts/ui_kit.gd")
const Lay = preload("res://scripts/lay.gd")
const Art = preload("res://scripts/art.gd")
const Bg = preload("res://scripts/bg.gd")
const Actor = preload("res://scripts/actor.gd")
const Fx = preload("res://scripts/fx.gd")
const Loc = preload("res://scripts/loc.gd")
const Legal = preload("res://scripts/legal.gd")

var main: Node
var t := 0.0
var fx: Node2D
var logo: Node2D
var play: Button
var gems: Array = []
var going := false


func setup(m: Node) -> void:
	main = m


func _ready() -> void:
	var hh := Lay.h()
	var ground := hh * 0.66
	var bg = Bg.new()
	bg.fit(ground, Vector2(450, hh * 0.5))
	add_child(bg)
	bg.setup(GameData.region_of(GameData.unlocked))
	var hero = Actor.new()
	hero.look = "arch"
	hero.position = Vector2(300, ground)
	hero.scale = Vector2(1.75, 1.75)
	add_child(hero)
	# peças do tabuleiro flutuando, como no jogo
	for i in 5:
		var s := Sprite2D.new()
		s.texture = Art.tex("p%d" % i)
		s.position = Vector2(610 + (i % 2) * 150, ground - 90 - i * 88)
		s.scale = Vector2(0.52, 0.52)
		add_child(s)
		gems.append(s)
	logo = Node2D.new()
	logo.position = Vector2(450, Lay.top() + hh * 0.15)
	add_child(logo)
	logo.draw.connect(_draw_logo)
	fx = Fx.new()
	add_child(fx)
	_build_ui()
	Sfx.play_music("calm")
	# entrada: o nome cai com mola e as peças saltam em sequência
	logo.scale = Vector2(0.2, 0.2)
	logo.create_tween().tween_property(logo, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for i in gems.size():
		var g: Sprite2D = gems[i]
		g.scale = Vector2.ZERO
		var tw := g.create_tween()
		tw.tween_interval(0.25 + i * 0.09)
		tw.tween_property(g, "scale", Vector2(0.52, 0.52), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	t += delta
	for i in gems.size():
		var g: Sprite2D = gems[i]
		g.offset = Vector2(sin(t * 0.9 + i * 1.7) * 14.0, sin(t * 1.5 + i * 2.3) * 26.0)
		g.rotation = sin(t * 0.8 + i) * 0.12


## O nome do jogo cabe em qualquer idioma: a letra encolhe até caber.
func _draw_logo() -> void:
	var lg := Art.tex("logo")
	if lg:
		var lw := 830.0
		var lh := lw * lg.get_height() / lg.get_width()
		logo.draw_texture_rect(lg, Rect2(-lw * 0.5, -lh * 0.42, lw, lh), false)
		return
	var f := UiKit.bold_font()
	var txt := tr("Pena & Corda")
	var fs := 128
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > 800.0:
		fs = int(fs * 800.0 / w)
		w = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(-w * 0.5, fs * 0.36)
	logo.draw_string_outline(f, p + Vector2(0, 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 44, Color(0.05, 0.03, 0.02, 0.45))
	logo.draw_string_outline(f, p + Vector2(0, 8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 40, Color("5a2f10"))
	logo.draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 36, Color("8a4f1c"))
	logo.draw_string_outline(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 16, Color("fff1c4"))
	logo.draw_string(f, p + Vector2(0, 4), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("c9731a"))
	logo.draw_string(f, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("ffb52e"))


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	var by := Lay.h() - Lay.bottom()
	play = UiKit.button("Jogar", Vector2(520, 100), true, 48)
	play.position = Vector2(190, by - 430)
	play.pressed.connect(_play)
	root.add_child(play)
	UiKit.pulse(play, 1.04, 1.3)
	var lang := UiKit.button(Loc.names()[Loc.index()], Vector2(320, 64), false, 24)
	lang.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lang.position = Vector2(290, by - 274)
	lang.pressed.connect(func(): main.open_settings())
	root.add_child(lang)
	var note := UiKit.label("Ao jogar, você aceita os Termos de uso e a Política de privacidade.", 16, Color.WHITE, 6, HORIZONTAL_ALIGNMENT_CENTER)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.position = Vector2(60, by - 172)
	note.size = Vector2(780, 40)
	root.add_child(note)
	var row := UiKit.hbox(40)
	row.position = Vector2(0, by - 76)
	row.size = Vector2(900, 56)
	root.add_child(row)
	for e in [["Termos de uso", "terms"], ["Política de privacidade", "privacy"]]:
		var b := LinkButton.new()
		b.text = e[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_font_size_override("font_size", UiKit.fs(17))
		b.add_theme_color_override("font_color", Color("ffe08a"))
		b.add_theme_constant_override("outline_size", 6)
		b.add_theme_color_override("font_outline_color", Color(0.09, 0.05, 0.02, 0.85))
		b.pressed.connect(func(): Legal.open(self, e[1]))
		row.add_child(b)
	UiKit.keys(root, {KEY_ENTER: play, KEY_SPACE: play})


func _play() -> void:
	if going:
		return
	going = true
	GameData.settings.terms_seen = true
	GameData.save_settings()
	fx.burst(play.get_global_rect().get_center(), UiKit.GOLD, 24, 480, 11, 0.7)
	main.goto_map({})
