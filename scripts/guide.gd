extends CanvasLayer
## Tutorial em cartões: páginas com desenho, título e texto curto, uma ideia por página.
## Uso: Guide.open(pai, [{"title", "text", "art": Control, "ok": texto do botão}], ao_fechar)

const UiKit = preload("res://scripts/ui_kit.gd")

signal closed

var pages: Array = []
var idx := 0
var root: Control
var holder: Control
var fast := false


static func open(parent: Node, list: Array, on_close := Callable()) -> CanvasLayer:
	var g = load("res://scripts/guide.gd").new()
	g.pages = list
	if on_close.is_valid():
		g.closed.connect(on_close)
	parent.add_child(g)
	return g


func _ready() -> void:
	layer = 34
	root = Control.new()
	root.theme = UiKit.get_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.72)
	_show()


func _show() -> void:
	if holder:
		holder.queue_free()
	var p: Dictionary = pages[idx]
	var win := UiKit.window(str(p["title"]), 820, "gold", 32)
	holder = UiKit.center_in(root, win)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 16)
	if p.has("art"):
		v.add_child(p["art"])
	v.add_child(UiKit.wrap(UiKit.ink(str(p["text"]), 21), 730.0))
	if p.has("extra"):
		v.add_child(p["extra"])
	if pages.size() > 1:
		var dots := ""
		for i in pages.size():
			dots += "● " if i == idx else "○ "
		v.add_child(UiKit.ink(dots.strip_edges(), 18, UiKit.INK_SOFT))
	var last := idx == pages.size() - 1
	var b := UiKit.button(str(p.get("ok", "Entendi!" if last else "Continuar  ▸")), Vector2(440, 74), true, 28)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(next)
	v.add_child(b)
	UiKit.keys(win, {KEY_ENTER: b, KEY_SPACE: b, KEY_ESCAPE: b})
	UiKit.pop_in(win)
	Sfx.play("sparkle", 1.1 + idx * 0.12, -6.0)


func next() -> void:
	idx += 1
	if idx < pages.size():
		_show()
		return
	closed.emit()
	queue_free()
