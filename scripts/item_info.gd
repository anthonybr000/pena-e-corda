extends CanvasLayer
## Ficha de um item: para que serve e onde conseguir (fases da que rende mais para a que rende menos),
## com colheita rápida ou atalho para a fase.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Art = preload("res://scripts/art.gd")
const Meta = preload("res://scripts/meta.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Lay = preload("res://scripts/lay.gd")
const RewardShow = preload("res://scripts/reward_show.gd")

signal closed

const USES := {
	"palha": "O básico de tudo: cordas, obras e as primeiras melhorias.",
	"pelagem": "Fecha cordas reforçadas e melhora Escudo, Ervas e Gibão.",
	"penas": "Vão para a Aljava, a Corda de Arqueiro e os consumíveis.",
	"couro": "Vira Couro Curtido na Oficina e fortalece o Gibão.",
	"bolota": "Ingrediente do Chá de Bolota e da Bolsa de Ervas.",
	"presa": "Rara: melhorias avançadas, a Torre e a Corda de Arqueiro.",
	"la": "Vira Manta e Capa de Lã.",
	"ferro": "As aulas de Alcor e os arcos da Forja pedem ferro.",
	"mel": "A Malva usa para curar e fortalecer o lobo.",
	"erva_lua": "Só abre perto de tochas acesas. É o remédio do lobo.",
	"concha": "Do litoral: últimos níveis das peças, Capa do Mar e o Lobo Guardião.",
	"joia": "As joias roubadas da capela. Na Igreja viram melhorias do Cavaleiro e do cavalo.",
	"corda": "Peça de obras e do Arco de Teixo.",
	"corda_ref": "Corda mais forte, para obras maiores e o Arco.",
	"couro_cur": "Para o Escudo, a Aljava e as obras finais.",
	"manta": "Para Ervas e Gibão nos níveis altos.",
	"corda_arq": "A melhor corda: últimos níveis do Arco e da Aljava.",
}

var key := ""
var main: Node
var root: Control
var win: Control


static func open(parent: Node, item: String, main_node: Node, on_close := Callable()) -> CanvasLayer:
	var g = load("res://scripts/item_info.gd").new()
	g.key = item
	g.main = main_node
	if on_close.is_valid():
		g.closed.connect(on_close)
	parent.add_child(g)
	return g


func _ready() -> void:
	layer = 30
	root = Control.new()
	root.theme = UiKit.get_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(root, 0.65, _close)
	_build(true)


func _build(first := false) -> void:
	if win:
		win.get_parent().queue_free()
	var m: Dictionary = GameData.MATERIALS[key]
	win = UiKit.window(str(m["name"]), 840, "wood", 32)
	var cc := UiKit.center_in(root, win)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 12)
	var h := UiKit.hbox(18)
	v.add_child(h)
	h.add_child(Art.rect("it_" + key, Vector2(130, 130)))
	var hv := VBoxContainer.new()
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(hv)
	hv.add_child(UiKit.ink(tr("Você tem %d") % GameData.mat(key), 24, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	hv.add_child(UiKit.wrap(UiKit.ink(str(m.get("desc", USES.get(key, ""))), 18, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT), 560.0))
	v.add_child(UiKit.divider(740))
	if str(m["cat"]) == "raw":
		_sources(v)
	else:
		_recipe(v)
	var b := UiKit.button("Fechar", Vector2(300, 66), false, 24)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_close)
	v.add_child(b)
	UiKit.keys(win, {KEY_ESCAPE: b})
	if first:
		UiKit.pop_in(win)


func _sources(v: VBoxContainer) -> void:
	if key == "la":
		v.add_child(UiKit.ink("Onde conseguir", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
		v.add_child(Art.rect("v_curral_%d" % GameData.bld("curral"), Vector2(260, 200)))
		var txt := "Nenhum bicho solta lã: ela vem das ovelhas do Curral.\nCada vitória enche o Curral com 1 Lã. Toque nas ovelhas da Vila para colher." if GameData.bld("curral") > 0 else "Nenhum bicho solta lã: ela vem das ovelhas.\nRestaure o Curral do Tomé na Vila para tê-las de volta."
		v.add_child(UiKit.wrap(UiKit.ink(txt, 19), 740.0))
		return
	v.add_child(UiKit.ink("Onde conseguir", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
	var fh := UiKit.hbox(8)
	v.add_child(fh)
	fh.visible = Unlocks.has("colheita")
	fh.add_child(UiKit.ink("Colher na hora gasta 1 vida.", 18, UiKit.INK_SOFT))
	fh.add_child(Art.rect("heart1", Vector2(38, 38)))
	fh.add_child(UiKit.ink(str(GameData.lives_now()), 20, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	var shown := 0
	var next_n := 0
	for s in GameData.sources(key):
		if int(s["n"]) > GameData.unlocked:
			if next_n == 0 or int(s["n"]) < next_n:
				next_n = int(s["n"])
			continue
		if shown < 5:
			v.add_child(_row(s))
			shown += 1
	if shown == 0 and next_n > 0:
		v.add_child(UiKit.wrap(UiKit.ink(tr("Aparece a partir da fase %d · %s.") % [next_n, tr(GameData.stage(next_n).title)], 19, UiKit.P_LACK), 740.0))
	v.add_child(UiKit.wrap(UiKit.ink("Mais estrelas na fase, mais itens. Nada é sorteio.", 17, UiKit.INK_SOFT), 740.0))


func _row(s: Dictionary) -> Control:
	var n: int = s["n"]
	var st := GameData.stage_stars(n)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	var lv := VBoxContainer.new()
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_theme_constant_override("separation", 0)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lv)
	lv.add_child(UiKit.wrap(UiKit.ink("%d · %s" % [n, tr(GameData.stage(n).title)], 19, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true), 350.0))
	var sr := UiKit.hbox(6, false)
	lv.add_child(sr)
	var sw = Widgets.Stars.new()
	sw.count = 3
	sw.lit = st
	sw.star_size = 13
	sw.custom_minimum_size = Vector2(100, 34)
	sr.add_child(sw)
	var qty := tr("rende %d a %d") % [int(s["min"]), int(s["max"])] if st == 0 else tr("rende %d para você") % int(GameData.stage_loot(n, st).get(key, 0))
	if st == 0 and int(s["min"]) == int(s["max"]):
		qty = tr("rende %d") % int(s["max"])
	sr.add_child(UiKit.ink(qty, 17, UiKit.P_BUY, HORIZONTAL_ALIGNMENT_LEFT, true))
	var play := UiKit.button("Jogar", Vector2(130, 56), false, 18)
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func(): main.goto_battle(n))
	if st > 0 and Unlocks.has("colheita"):
		var q := UiKit.button("Colher", Vector2(150, 56), true, 18)
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		q.disabled = GameData.lives_now() <= 0
		q.pressed.connect(_farm.bind(n))
		h.add_child(q)
	h.add_child(play)
	return h


func _farm(n: int) -> void:
	var got := Meta.quick_farm(n)
	if got.is_empty():
		Sfx.play("nope")
		return
	var r = RewardShow.open(self, got, false, "Colheita rápida", tr("Fase %d · %s") % [n, tr(GameData.stage(n).title)])
	r.closed.connect(func(): _build())


func _recipe(v: VBoxContainer) -> void:
	var r := Meta.recipe_for(key)
	v.add_child(UiKit.ink("Feito na Oficina com", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
	var h := UiKit.hbox(14)
	v.add_child(h)
	for k in r["in"]:
		var have := GameData.coins if k == "coins" else GameData.mat(k)
		var cb := Callable() if k == "coins" else _swap.bind(k)
		h.add_child(Widgets.tile(k, "%d/%d" % [mini(have, 999), int(r["in"][k])], 1 if have >= int(r["in"][k]) else 2, 110.0, cb, true))
	v.add_child(UiKit.ink("Toque num ingrediente para ver onde achá-lo.", 17, UiKit.INK_SOFT))
	if not Meta.recipe_open(r):
		v.add_child(UiKit.wrap(UiKit.ink(Meta.need_text(r), 18, UiKit.P_LACK), 740.0))


func _swap(k: String) -> void:
	key = k
	_build(true)


func _close() -> void:
	closed.emit()
	queue_free()
