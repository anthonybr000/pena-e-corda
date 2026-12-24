extends CanvasLayer
## Privacidade, termos e créditos dentro do jogo: resumo no idioma escolhido e link para o texto completo.

const UiKit = preload("res://scripts/ui_kit.gd")
const Loc = preload("res://scripts/loc.gd")

## Endereços públicos dos textos completos (repositório anthonybr000.github.io).
const URL_PRIVACY := "https://anthonybr000.github.io/politica_privacidade.html"
const URL_TERMS := "https://anthonybr000.github.io/termos_de_uso.html"
const EMAIL := "anthonybr000@gmail.com"

const CREDITS := "Pena & Corda\n\nGodot Engine © 2014-presente Godot Engine contributors, © 2007-2014 Juan Linietsky, Ariel Manzur. Licença MIT.\n\nFontes: Fredoka, Nunito, M PLUS Rounded 1c, Jua, Noto Sans SC, Noto Sans KR e Noto Sans Symbols. SIL Open Font License 1.1.\n\nPlugin de anúncios: Poing Studios Godot AdMob. Licença MIT.\n\nImagens 3D feitas com Blender."

var kind := "privacy"
var root: Control


static func open(parent: Node, what: String) -> CanvasLayer:
	var g = load("res://scripts/legal.gd").new()
	g.kind = what
	parent.add_child(g)
	return g


func _ready() -> void:
	layer = 98
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = UiKit.get_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.7, _close)
	var win := UiKit.window({"privacy": "Privacidade", "terms": "Termos de uso", "credits": "Créditos e licenças"}[kind], 850, "wood", 32)
	UiKit.center_in(root, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 14)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(760, 820)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	v.add_child(sc)
	var l := UiKit.ink(_text(), 20, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.custom_minimum_size = Vector2(740, 0)
	sc.add_child(l)
	var url: String = {"privacy": URL_PRIVACY, "terms": URL_TERMS, "credits": ""}[kind]
	if url != "":
		var full := UiKit.button("Ler o texto completo", Vector2(520, 66), false, 23)
		full.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		full.pressed.connect(func(): OS.shell_open(url + "?lang=" + Loc.current()))
		v.add_child(full)
	var b := UiKit.button("Fechar", Vector2(320, 68), true, 26)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_close)
	v.add_child(b)
	UiKit.keys(win, {KEY_ESCAPE: b, KEY_ENTER: b})
	UiKit.pop_in(win)


func _text() -> String:
	if kind == "credits":
		return tr(CREDITS)
	var f := FileAccess.open("res://i18n/legal.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text()) if f else null
	if typeof(d) != TYPE_DICTIONARY:
		return ""
	var t := str(d[kind].get(Loc.current(), d[kind]["en"]))
	if kind == "privacy" and Ads.mode == "nenhum":
		t = tr("Esta versão de teste não mostra anúncios e não envia dados ao Google AdMob. O texto sobre anúncios abaixo vale para a versão final.") + "\n\n" + t
	return t.replace("[E-MAIL DE CONTATO]", EMAIL if EMAIL != "" else "—")


func _close() -> void:
	queue_free()
