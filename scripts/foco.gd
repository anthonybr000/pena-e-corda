extends CanvasLayer
## Tutorial interativo: escurece a tela, deixa um buraco sobre o que importa e espera o jogador fazer.
## Só o que está no buraco aceita toque. Uso:
##   await Foco.passo(pai, {"txt": "...", "alvo": func() -> Rect2, "feito": func() -> bool})
## alvo   = retângulo global (900 de largura) do que deve ser tocado; pode se mover.
## feito  = termina quando devolver true. Sem ele, um toque no buraco basta.
## arrasta = [de, para] globais: a mão mostra o movimento de uma peça até a outra.
## O "Pular" fica sempre no canto do balão: ninguém trava no tutorial.

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")

signal fim

var d := {}
var root: Control
var veu: Control
var balao: PanelContainer
var mao: Sprite2D
var t := 0.0
var r := Rect2(450, 800, 0, 0)
var blocos: Array = []
var _acabou := false


static func passo(pai: Node, dados: Dictionary) -> void:
	if GameData.autotest:
		return
	var f = load("res://scripts/foco.gd").new()
	f.d = dados
	pai.add_child(f)
	await f.fim
	f.queue_free()


func _ready() -> void:
	layer = 33
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = UiKit.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r = _alvo()
	# quatro blocos em volta do buraco seguram os toques de fora
	for i in 4:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _treme())
		root.add_child(c)
		blocos.append(c)
	veu = Control.new()
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veu.draw.connect(_desenha)
	root.add_child(veu)
	if not d.has("feito"):
		var toca := Control.new()
		toca.name = "Toca"
		toca.mouse_filter = Control.MOUSE_FILTER_STOP
		toca.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _termina())
		root.add_child(toca)
		blocos.append(toca)
	balao = PanelContainer.new()
	balao.add_theme_stylebox_override("panel", UiKit.parchment_box())
	balao.custom_minimum_size = Vector2(760, 0)
	root.add_child(balao)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	balao.add_child(v)
	v.add_child(UiKit.wrap(UiKit.ink(str(d.get("txt", "")), 25, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true), 690.0))
	var pula := Button.new()
	pula.name = "Pular"
	pula.text = tr("Pular")
	pula.flat = true
	pula.add_theme_font_size_override("font_size", UiKit.fs(17))
	pula.add_theme_color_override("font_color", UiKit.INK_SOFT)
	pula.size_flags_horizontal = Control.SIZE_SHRINK_END
	pula.pressed.connect(_termina)
	v.add_child(pula)
	mao = Sprite2D.new()
	mao.texture = Art.tex("mao")
	mao.centered = false
	mao.offset = -Vector2(93, 14)
	mao.scale = Vector2(0.7, 0.7)
	root.add_child(mao)
	veu.modulate.a = 0.0
	veu.create_tween().tween_property(veu, "modulate:a", 1.0, 0.25)
	UiKit.pop_in(balao)
	Sfx.play("sparkle", 1.2, -6.0)
	_arruma()


func _alvo() -> Rect2:
	var a = d.get("alvo", Callable())
	return (a.call() as Rect2).grow(float(d.get("folga", 12.0))) if a is Callable and a.is_valid() else Rect2(450, 800, 0, 0)


func _termina() -> void:
	if _acabou:
		return
	_acabou = true
	fim.emit()


func _treme() -> void:
	Sfx.play("nope", 1.3, -10.0)
	var tw := balao.create_tween()
	for x in [8.0, -8.0, 5.0, 0.0]:
		tw.tween_property(balao, "position:x", 70.0 + x, 0.05)


func _process(delta: float) -> void:
	t += delta
	if _acabou:
		return
	if d.has("feito") and (d["feito"] as Callable).is_valid() and (d["feito"] as Callable).call():
		_termina()
		return
	var a := _alvo()
	r = Rect2(r.position.lerp(a.position, 1.0 - exp(-14.0 * delta)), r.size.lerp(a.size, 1.0 - exp(-14.0 * delta)))
	_arruma()
	veu.queue_redraw()


func _arruma() -> void:
	var h := Lay.h()
	var rs := [Rect2(0, 0, 900, maxf(0, r.position.y)), Rect2(0, r.end.y, 900, maxf(0, h - r.end.y)), Rect2(0, r.position.y, maxf(0, r.position.x), r.size.y), Rect2(r.end.x, r.position.y, maxf(0, 900 - r.end.x), r.size.y)]
	for i in 4:
		blocos[i].position = rs[i].position
		blocos[i].size = rs[i].size
	if blocos.size() > 4:
		blocos[4].position = r.position
		blocos[4].size = r.size
	balao.size = Vector2(760, 0)
	balao.position.x = 70.0 if absf(balao.position.x - 70.0) > 9.0 else balao.position.x
	var bh := balao.size.y
	# o balão fica do lado com mais espaço
	balao.position.y = clampf(r.position.y - bh - 46.0, Lay.top() + 20.0, h) if r.position.y > h * 0.5 else clampf(r.end.y + (60.0 if d.has("arrasta") else 128.0) - minf(40.0, r.size.y * 0.3), 0.0, h - bh - 30.0)
	if d.has("arrasta"):
		var k := fmod(t, 1.7) / 1.7
		var e := smoothstep(0.25, 0.7, k)
		mao.position = (d["arrasta"][0] as Vector2).lerp(d["arrasta"][1], e) + Vector2(6, 12)
		mao.modulate.a = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.85, 1.0, k))
		mao.scale = Vector2(0.7, 0.7) * (0.9 if k > 0.2 and k < 0.75 else 1.0)
	else:
		var b := absf(sin(t * 3.6))
		mao.position = r.get_center() + Vector2(8, 10 + 18 * b)
		mao.scale = Vector2(0.72, 0.72) * (0.92 + 0.08 * b)


func _desenha() -> void:
	var h := Lay.h()
	var c := Color(0.03, 0.02, 0.06, float(d.get("breu", 0.66)))
	veu.draw_rect(Rect2(0, 0, 900, r.position.y), c)
	veu.draw_rect(Rect2(0, r.end.y, 900, h - r.end.y), c)
	veu.draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), c)
	veu.draw_rect(Rect2(r.end.x, r.position.y, 900 - r.end.x, r.size.y), c)
	var p := 0.5 + 0.5 * sin(t * 4.5)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(1.0, 0.86, 0.42, 0.75 + 0.25 * p)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(1.0, 0.75, 0.25, 0.22 + 0.2 * p)
	sb.shadow_size = int(14 + 8 * p)
	sb.draw_center = false
	veu.draw_style_box(sb, r.grow(4.0 + 3.0 * p))
