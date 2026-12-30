extends Node2D
## Vila de Pedravale: cena desenhada por código (as construções mudam ao serem restauradas)
## + painéis em abas: Construções, Oficina (receitas e consumíveis), Melhorias e Missões/Baús.
## Regras e dados em meta.gd; atributos em game_data.gd.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Meta = preload("res://scripts/meta.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/art.gd")
const Guide = preload("res://scripts/guide.gd")
const ItemInfo = preload("res://scripts/item_info.gd")
const RewardShow = preload("res://scripts/reward_show.gd")


const Lay = preload("res://scripts/lay.gd")
const BASE_Y := 392.0     # linha do chão no desenho de cada fileira
const CARD_W := 868.0
const FOOT_H := 118.0
## [id, nome, desenho]. Cada aba só existe depois de apresentada (ver _tab_open).
const TABS := [
	["equip", "Equipamento", "eq_arco"], ["obras", "Obras", "v_estalagem_1"], ["itens", "Itens", "eq_ervas"],
	["oficina", "Oficina", "v_oficina_1"], ["loja", "Loja", "ui_loja"], ["missoes", "Missões", "ui_missao"],
]
## Lugar de cada peça em volta de Arch na aba Equipamento: [coluna, linha].
const SLOTS := {"arco": [0, 0], "aljava": [0, 1], "pontas": [0, 2], "escudo": [1, 0], "vigor": [1, 1], "ervas": [1, 2]}
## Lugar das construções na cena em retrato: [fileira (0 = fundo), x].
const SPOT := {"torre": [0, 748.0], "estalagem": [0, 160.0], "oficina": [0, 455.0], "horta": [1, 158.0], "curral": [1, 450.0], "campo": [1, 745.0]}

var SCENE_H := 760.0
var HEAD_H := 250.0
var row_y := [500.0, 700.0]
var rows: Array = []
var scroller: ScrollContainer

var main: Node
var fx: Node2D
var scene: Node2D
var ui: CanvasLayer
var root: Control
var res_box: HBoxContainer
var content: Control
var tab_btns := {}
var tab_row: HBoxContainer
var tab := "equip"
var slot := "arco"            # equipamento escolhido
var hp_bar
var rest_btn: Button
var font: Font
var t := 0.0
var hover := -1
var selected := ""
var smoke: Array = []
var works := {}               # obra em andamento: id -> {"t": tempo, "from": nível antigo}
var birds: Array = []
var folk: Array = []          # moradores andando
var flock: Array = []         # ovelhas do Curral
var busy := false

## O que cada construção faz, em palavras simples (cartão mostrado logo após a obra e no botão "?").
const INFO := {
	"estalagem": {"what": "É aqui que Arch descansa e recupera saúde.", "how": "Depois de uma fase difícil, toque em Descansar, no alto da Vila. Custa poucas moedas.", "go": ""},
	"oficina": {"what": "Oren transforma o que os bichos soltam em itens melhores.", "how": "Na aba Oficina, junte os ingredientes e toque em Fazer. Cordas e Couro Curtido servem para obras e melhorias; consumíveis ajudam numa fase.", "go": "oficina"},
	"horta": {"what": "Marta planta as ervas e ensina o Chá de Bolota.", "how": "Faça o chá na Oficina e escolha-o antes de jogar: ele cura no começo da fase.", "go": "oficina"},
	"curral": {"what": "As ovelhas dão lã. Nenhum bicho das fases solta lã.", "how": "Cada vitória enche o Curral com 1 Lã. Toque nas ovelhas aqui na Vila para colher antes de lotar.", "go": ""},
	"campo": {"what": "Um lugar para treinar: você ganha mais uma missão ao mesmo tempo.", "how": "Veja a aba Missões. Aqui também se aprende a Isca de Fumaça, feita na Oficina.", "go": "missoes"},
	"torre": {"what": "Os Vigias voltam ao posto e já deixam o arco preparado.", "how": "Não precisa fazer nada: toda fase começa com parte do Disparo Certeiro carregada.", "go": ""},
}


func setup(main_node: Node) -> void:
	main = main_node


func _ready() -> void:
	font = ThemeDB.fallback_font
	Meta.fill_quests()
	scene = Node2D.new()
	scene.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(scene)
	scene.draw.connect(_draw_scene)
	for k in 2:
		var rn := Node2D.new()
		add_child(rn)
		rn.draw.connect(_draw_row.bind(k))
		rows.append(rn)
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	root = Control.new()
	root.theme = UiKit.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 12
	add_child(fx_layer)
	fx = Fx.new()
	fx_layer.add_child(fx)
	_build_top()
	_build_tabs()
	scroller = ScrollContainer.new()
	scroller.position = Vector2(16, SCENE_H + 132)
	scroller.size = Vector2(CARD_W, Lay.h() - Lay.bottom() - FOOT_H - SCENE_H - 138)
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroller.scroll_deadzone = 14
	root.add_child(scroller)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(content)
	if _abas() != TABS:
		pass
	elif Unlocks.has("missoes") and Meta.quests_ready() > 0:
		tab = "missoes"
	elif Unlocks.has("obras") and _tab_badge("obras") > 0:
		tab = "obras"
	if has_meta("tab"):
		tab = get_meta("tab")
	_make_folk()
	_refresh(true)
	Sfx.play_music("calm")
	_welcome.call_deferred()


# ======================= topo =======================

func _titulo() -> String:
	return "Bairro de Pedravale" if GameData.bairro() else "Pedravale"


## [nome, para onde vai, tem novidade] do outro lugar de Alcor; [] = não há.
func _vizinho() -> Array:
	return ["Alcor", func(): main.goto_city(), Meta.city_alert() != ""] if GameData.bairro() else []


## Até que nível esta cidade ensina: a Vila vai até o 7 (o 6 e o 7 pedem ferro), Alcor segue depois.
func _teto() -> int:
	return GameData.vila_teto()


func _abas() -> Array:
	return TABS


func _build_top() -> void:
	var y := Lay.top() + 8.0
	var title := UiKit.label(_titulo(), 34, UiKit.GOLD, 8)
	title.position = Vector2(20, y)
	root.add_child(title)
	# moedas e estrelas livres
	res_box = UiKit.hbox(12, false)
	res_box.alignment = BoxContainer.ALIGNMENT_END
	res_box.position = Vector2(400, y + 2)
	res_box.size = Vector2(484, 60)
	root.add_child(res_box)
	# saúde de Arch e descanso
	var inn := UiKit.hbox(10, false)
	inn.position = Vector2(18, y + 70)
	root.add_child(inn)
	inn.add_child(Widgets.icon(5, 13))
	hp_bar = Widgets.bar(Vector2(400, 44), Color("43c159"))
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inn.add_child(hp_bar)
	rest_btn = UiKit.button("", Vector2(406, 62), false, 20)
	rest_btn.pressed.connect(_rest)
	inn.add_child(rest_btn)
	HEAD_H = y + 176.0
	var gap := clampf((Lay.h() - 1600.0) * 0.12, 0.0, 40.0)
	row_y = [HEAD_H + 212.0 + gap, HEAD_H + 212.0 + 222.0 + gap * 1.6]
	SCENE_H = row_y[1] + 74.0
	for k in 2:
		rows[k].position = Vector2(0, row_y[k] - BASE_Y)
	# barra de baixo
	var by := Lay.h() - Lay.bottom() - FOOT_H + 12.0
	var back := UiKit.button("◂ Mapa", Vector2(260, 72), false, 26)
	back.position = Vector2(16, by)
	back.pressed.connect(_go_map)
	root.add_child(back)
	# do Bairro para Alcor e de Alcor para o Bairro, sem passar pelo mapa
	var vizinho := _vizinho()
	var nxt := UiKit.button("Jogar", Vector2(592 if vizinho.is_empty() else 322, 72), true, 32)
	nxt.position = Vector2(292 if vizinho.is_empty() else 562, by)
	if not vizinho.is_empty():
		var vz := UiKit.button(str(vizinho[0]), Vector2(254, 72), false, 24)
		vz.name = "Vizinho"
		vz.position = Vector2(292, by)
		vz.pressed.connect(vizinho[1])
		root.add_child(vz)
		var dot := UiKit.badge_dot()
		vz.add_child(dot)
		dot.position = Vector2(216, -12)
		dot.set_text("!" if bool(vizinho[2]) else "")
	nxt.pressed.connect(_go_play)
	root.add_child(nxt)


func _tab_open(id: String) -> bool:
	match id:
		"obras", "itens", "missoes", "loja": return Unlocks.has(id)
		"oficina": return GameData.bld("oficina") > 0
	return true


## Abas com desenho e nome curto. A lista cresce com a campanha.
func _build_tabs() -> void:
	if tab_row:
		tab_row.queue_free()
	tab_btns.clear()
	tab_row = HBoxContainer.new()
	tab_row.position = Vector2(16, SCENE_H + 8)
	tab_row.add_theme_constant_override("separation", 6)
	root.add_child(tab_row)
	var open := _abas().filter(func(e): return _tab_open(e[0]))
	tab_row.visible = open.size() > 1
	var w: float = minf(300.0, (CARD_W - 6.0 * (open.size() - 1)) / open.size())
	for tb in open:
		var b := UiKit.button("", Vector2(w, 82), false, 16)
		b.pressed.connect(_set_tab.bind(tb[0]))
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", -4)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.add_child(Art.rect(tb[2], Vector2(58, 58)))
		var l := UiKit.label(tb[1], 13, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.clip_text = true
		v.add_child(l)
		var dot := UiKit.badge_dot()
		b.add_child(dot)
		dot.position = Vector2(w - 38, -10)
		b.set_meta("dot", dot)
		tab_row.add_child(b)
		tab_btns[tb[0]] = b


func _set_tab(id: String) -> void:
	tab = id
	_confirma = ""
	scroller.scroll_vertical = 0
	_refresh(true)


func _go_map() -> void:
	main.goto_map({})


## Volta ao mapa já com a janela da próxima fase aberta.
func _go_play() -> void:
	main.goto_map({"open": mini(GameData.unlocked, GameData.stages.size())})


func _star_icon(r: float) -> Control:
	var s = Widgets.Stars.new()
	s.count = 1
	s.lit = 1
	s.star_size = r
	s.custom_minimum_size = Vector2(r * 2.4, r * 2.4)
	return s


# ======================= atualização =======================

func _refresh(first := false) -> void:
	for c in res_box.get_children():
		c.queue_free()
	res_box.add_child(Widgets.chip(4, UiKit.fmt_int(GameData.coins), "", "", UiKit.GOLD, 22))
	if Unlocks.has("obras"):
		res_box.add_child(Widgets.chip(Widgets.IC_STAR, str(GameData.build_stars()), "", "", UiKit.GOLD, 22))
	for id in tab_btns:
		var b: Button = tab_btns[id]
		b.theme_type_variation = "Primary" if id == tab else ""
		b.get_meta("dot").set_count(_tab_badge(id) if id != tab else 0)
	hp_bar.max_v = GameData.max_hp()
	hp_bar.set_value(GameData.hp, first)
	var full := GameData.hp >= GameData.max_hp() - 0.5
	rest_btn.text = tr("Saúde cheia") if full else tr("Descansar (%d moedas)") % GameData.rest_cost()
	rest_btn.disabled = full or GameData.coins < GameData.rest_cost()
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	_build_tab(first)
	_pass_touch(content)
	scene.queue_redraw()


func _build_tab(first: bool) -> void:
	match tab:
		"obras": _build_obras(first)
		"oficina": _build_oficina(first)
		"equip": _build_equip(first)
		"itens": _build_itens(first)
		"loja": _build_loja(first)
		"missoes": _build_missoes(first)


func _info(key: String) -> void:
	ItemInfo.open(self, key, main, _refresh)


## Deixa o dedo rolar a lista mesmo começando em cima de um cartão ou botão.
func _pass_touch(c: Node) -> void:
	if c is Control and c.mouse_filter == Control.MOUSE_FILTER_STOP:
		c.mouse_filter = Control.MOUSE_FILTER_PASS
	for k in c.get_children():
		_pass_touch(k)


func _tab_badge(id: String) -> int:
	var n := 0
	match id:
		"obras":
			for b in Meta.BUILDINGS:
				if Meta.build_state(b) == "ok":
					n += 1
		"oficina":
			for r in Meta.RECIPES:
				if Meta.can_craft(r):
					n += 1
			n = mini(n, 1)
		"equip":
			for u in GameData.UPGRADES:
				if GameData.upg(u.id) < _teto() and GameData.can_afford(GameData.upgrade_cost(u)):
					n += 1
		"missoes":
			n = Meta.quests_ready()
	return n


func _grid(cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 12)
	content.add_child(g)
	return g


## Linha de custo: ícone + "tem/precisa" em verde ou vermelho.
func _cost_row(cost: Dictionary, stars := 0) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("h_separation", 6)
	if stars > 0:
		var st := GameData.build_stars()
		row.add_child(Widgets.tile("stars", "%d/%d" % [st, stars], 1 if st >= stars else 2))
	for k in cost:
		var have := GameData.coins if k == "coins" else GameData.mat(k)
		var ok := have >= int(cost[k])
		if k == "coins":
			row.add_child(Widgets.tile("coins", UiKit.fmt_int(int(cost[k])), 1 if ok else 2))
		else:
			row.add_child(Widgets.tile(k, "%d/%d" % [mini(have, 999), int(cost[k])], 1 if ok else 2, 92.0, _info.bind(k)))
	return row


func _spacer() -> Control:
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sp


# ======================= aba: construções =======================

func _build_obras(first: bool) -> void:
	var g := _grid(1)
	var i := 0
	for b in Meta.BUILDINGS:
		var card := _building_card(b)
		g.add_child(card)
		if first:
			UiKit.pop_in(card, i * 0.04)
		i += 1


func _building_card(b: Dictionary) -> Control:
	var id: String = b["id"]
	var lv := GameData.bld(id)
	var levels: Array = b["levels"]
	var state := Meta.build_state(b)
	var p := UiKit.panel(Vector2(CARD_W, 0))
	if id == selected:
		p.modulate = Color(1.12, 1.08, 0.9)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var outer := HBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	v.add_child(outer)
	var pic := Art.rect("v_%s_%d" % [id, lv], Vector2(168, 160))
	if lv == 0:
		pic.modulate = Color(0.8, 0.8, 0.85)
	outer.add_child(pic)
	var top := VBoxContainer.new()
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	outer.add_child(top)
	var h := HBoxContainer.new()
	top.add_child(h)
	h.add_child(UiKit.label(str(b["name"]), 24, UiKit.GOLD, 4))
	h.add_child(_spacer())
	if lv > 0:
		var qm := UiKit.button("?", Vector2(62, 52), false, 22)
		qm.pressed.connect(_explain.bind(id))
		h.add_child(qm)
	var dots := ""
	for k in levels.size():
		dots += "●" if k < lv else "○"
	top.add_child(UiKit.label(tr("Nível %d/%d %s") % [lv, levels.size(), dots], 16, Color(1, 1, 1, 0.7)))
	if lv > 0:
		var cur: Dictionary = levels[lv - 1]
		var have := UiKit.label("✔ " + tr(cur["perk"]), 15, Color("9be3a0"))
		have.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		have.custom_minimum_size = Vector2(620, 0)
		top.add_child(have)
	if state == "max":
		top.add_child(UiKit.label("Totalmente restaurada!", 18, Color("9be3a0"), 3))
		return p
	var nl: Dictionary = levels[lv]
	var perk := UiKit.label((tr("Restaurar: %s") if lv == 0 else tr("Próximo: %s")) % tr(nl["perk"]), 16, UiKit.CREAM)
	perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	perk.custom_minimum_size = Vector2(620, 0)
	top.add_child(perk)
	if state == "locked":
		top.add_child(UiKit.label(tr("Chegue à fase %d para liberar.") % int(nl["req"]), 16, Color("ffb39a"), 3))
		return p
	var row := HBoxContainer.new()
	v.add_child(row)
	row.add_child(_cost_row(nl["cost"], int(nl["stars"])))
	var ok := state == "ok"
	var btn := UiKit.button("Restaurar" if lv == 0 else "Ampliar", Vector2(220, 60), ok, 21)
	btn.disabled = not ok
	btn.pressed.connect(_do_build.bind(id))
	row.add_child(btn)
	return p


func _do_build(id: String) -> void:
	if busy:
		return
	var from := GameData.bld(id)
	if not Meta.build(id):
		Sfx.play("nope")
		return
	selected = id
	scroller.scroll_vertical = 0
	var quick := (GameData.autotest or GameData.args.has("qa")) and not GameData.args.has("novo")
	if quick:
		_refresh()
		return
	# obra: poeira e marteladas, a construção salta do chão pronta e vem a explicação
	busy = true
	works[id] = {"t": 0.0, "from": from}
	_refresh()
	var c := _spot(id) + Vector2(0, -70)
	for i in 5:
		Sfx.play("drum" if i % 2 == 0 else "thud", 1.2 + i * 0.08, -4.0)
		fx.dust(c + Vector2(randf_range(-80, 80), 60), 7, 90, 34, 0.7, Color(0.9, 0.82, 0.68, 0.7), 90)
		fx.sparks(c + Vector2(randf_range(-60, 60), randf_range(-30, 30)), Color("ffe08a"), 7, 420, 0.25)
		await get_tree().create_timer(0.24).timeout
	works[id]["t"] = 10.0
	Sfx.play("upgrade")
	Sfx.play("fanfare", 1.0, -4.0)
	fx.dust(c + Vector2(0, 60), 16, 140, 44, 0.9, Color(1, 0.95, 0.85, 0.7), 120)
	fx.ring(c, UiKit.GOLD, 220, 12, 0.6)
	fx.burst(c, Color("ffe08a"), 40, 480, 12, 0.9)
	fx.sparkles(c, Color(1, 0.95, 0.7), 30, 140)
	fx.text(c + Vector2(0, -120), "Restaurada!" if GameData.bld(id) == 1 else "Ampliada!", UiKit.GOLD, 44, 1.5)
	await get_tree().create_timer(1.1).timeout
	works.erase(id)
	busy = false
	if GameData.bld(id) == 1:
		_explain(id)


## Cartão que explica a construção: o que faz e como usar.
func _explain(id: String) -> void:
	var b := Meta.building(id)
	var lv := GameData.bld(id)
	var inf: Dictionary = INFO[id]
	GameData.seen_story["ex_" + id] = true
	var ex := VBoxContainer.new()
	ex.add_theme_constant_override("separation", 6)
	ex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ex.add_child(UiKit.divider(700))
	ex.add_child(UiKit.ink("Como usar", 21, UiKit.P_ACTION, HORIZONTAL_ALIGNMENT_CENTER, true))
	ex.add_child(UiKit.wrap(UiKit.ink(str(inf["how"]), 20), 730.0))
	var pages := [{"title": str(b["name"]), "art": Art.rect("v_%s_%d" % [id, maxi(1, lv)], Vector2(330, 310)), "text": str(inf["what"]), "extra": ex}]
	var go := str(inf["go"])
	Guide.open(self, pages, func():
		if go != "" and go != tab:
			_set_tab(go))


## Primeira visita depois da fase 6: como funcionam os itens das fases e a colheita.
func _welcome() -> void:
	if GameData.autotest and not GameData.args.has("guia"):
		return
	if GameData.unlocked >= 7 and not GameData.seen_story.has("farm"):
		GameData.seen_story["farm"] = true
		GameData.save_game()
		_farm_guide()
	elif GameData.wool > 0 and not GameData.seen_story.has("ex_la"):
		GameData.seen_story["ex_la"] = true
		UiKit.tip(root, "wool", "Tem lã pronta! Toque nas ovelhas para colher.", _spot("curral") + Vector2(0, -130))


func _farm_guide() -> void:
	var g1 := GridContainer.new()
	g1.columns = 5
	g1.add_theme_constant_override("h_separation", 16)
	g1.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id in ["coelho", "raposa", "corvo", "javali", "lobo_jovem"]:
		var e: Dictionary = GameData.ENEMIES[id]
		var c := VBoxContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pc := CenterContainer.new()
		pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(Widgets.portrait(str(e["look"]), 124.0))
		c.add_child(pc)
		c.add_child(Widgets.tile(str(e["drop"]), tr(str(GameData.MATERIALS[e["drop"]]["name"])), 0, 116.0, Callable(), true))
		g1.add_child(c)
	var ex := 7
	var r := GameData.stage_range(ex)
	var g2 := UiKit.hbox(26)
	for s in [1, 3]:
		var c2 := VBoxContainer.new()
		c2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sw = Widgets.Stars.new()
		sw.count = 3
		sw.lit = s
		sw.star_size = 30
		sw.custom_minimum_size = Vector2(300, 80)
		c2.add_child(sw)
		var rowt := UiKit.hbox(8)
		var loot := GameData.stage_loot(ex, s)
		for k in r:
			rowt.add_child(Widgets.tile(k, "x%d" % int(loot[k]), 1 if s == 3 else 0, 110.0, Callable(), true))
		c2.add_child(rowt)
		g2.add_child(c2)
	var g3 := UiKit.hbox(20)
	g3.add_child(Art.rect("heart1", Vector2(150, 150)))
	var g3b := UiKit.button("Colheita rápida", Vector2(330, 66), false, 23, "buy")
	g3b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g3b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g3.add_child(g3b)
	var g4 := UiKit.hbox(20)
	g4.add_child(Widgets.tile("couro", "1/3", 2, 150.0, Callable(), true))
	g4.add_child(UiKit.ink("▸", 50, UiKit.P_ACTION))
	g4.add_child(Art.rect("it_couro", Vector2(130, 130)))
	Guide.open(self, [
		{"title": "Cada bicho, um item", "art": g1, "text": "Cada bicho solta sempre o mesmo item. Quer pelagem? Vá atrás de coelhos e raposas. A lã é a exceção: ela vem das ovelhas do Curral."},
		{"title": "Mais estrelas, mais itens", "art": g2, "text": "Exemplo da fase 7. A quantidade é certa, sem sorteio: veja no mapa quanto cada fase rende e escolha a melhor para o que falta."},
		{"title": "Colheita rápida", "art": g3, "text": "Já venceu a fase? Pegue os itens dela na hora, sem jogar de novo. Cada colheita gasta 1 vida."},
		{"title": "Falta um item?", "art": g4, "text": "Toque no desenho de qualquer item, na Vila ou no mapa, para ver para que serve e quais fases rendem mais."},
	])


# ======================= aba: oficina =======================

func _build_oficina(first: bool) -> void:
	# explicação curta sempre visível no alto
	var ip := UiKit.panel(Vector2(CARD_W, 0))
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	ip.add_child(iv)
	content.add_child(ip)
	if GameData.bld("oficina") < 1:
		iv.add_child(UiKit.label("A Oficina ainda está em ruínas", 24, UiKit.GOLD, 4))
		iv.add_child(UiKit.wrap(UiKit.label("Restaure a Oficina de Oren na aba Obras. Depois, aqui você transforma itens simples em cordas, couro e consumíveis.", 17, UiKit.CREAM), 800.0))
		var gb := UiKit.button("Ver a obra", Vector2(280, 58), true, 21)
		gb.pressed.connect(_set_tab.bind("obras"))
		iv.add_child(gb)
	else:
		iv.add_child(UiKit.wrap(UiKit.label("Junte os ingredientes e toque em Fazer. Toque num item para ver onde achá-lo.", 18, UiKit.CREAM), 800.0))
	var groups := [["Peças para obras e melhorias", false], ["Consumíveis: escolha 1 antes de jogar", true]]
	var i := 0
	for gr in groups:
		content.add_child(UiKit.label("  " + tr(str(gr[0])), 22, UiKit.GOLD, 4))
		var g := _grid(1)
		# primeiro as receitas já abertas
		for want_open in [true, false]:
			for r in Meta.RECIPES:
				if (str(GameData.MATERIALS[r["out"]]["cat"]) == "booster") != bool(gr[1]) or Meta.recipe_open(r) != want_open:
					continue
				var card := _recipe_card(r)
				g.add_child(card)
				if first:
					UiKit.pop_in(card, i * 0.03)
				i += 1


func _recipe_card(r: Dictionary) -> Control:
	var out: String = r["out"]
	var m: Dictionary = GameData.MATERIALS[out]
	var is_booster := str(m["cat"]) == "booster"
	var open := Meta.recipe_open(r)
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	top.add_child(UiKit.label(str(m["name"]), 23, UiKit.GOLD if open else Color(1, 1, 1, 0.6), 4))
	top.add_child(_spacer())
	top.add_child(UiKit.label(tr("você tem %d") % GameData.mat(out), 17, Color(1, 1, 1, 0.75)))
	var d := UiKit.label(str(m["desc"]) if is_booster else str(ItemInfo.USES[out]), 16, Color("bfe9a0") if is_booster else UiKit.CREAM)
	v.add_child(UiKit.wrap(d, 800.0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	if not open:
		var pic := Art.rect("it_" + out, Vector2(84, 84))
		pic.modulate = Color(0.35, 0.35, 0.4)
		h.add_child(pic)
		var nt := UiKit.wrap(UiKit.label(Meta.need_text(r), 18, Color("ffb39a"), 3), 640.0)
		nt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(nt)
		return p
	var ins := _cost_row(r["in"])
	ins.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ins.custom_minimum_size = Vector2((r["in"] as Dictionary).size() * 98.0, 0)
	h.add_child(ins)
	var ar := UiKit.label("▸", 40, UiKit.GOLD, 5)
	ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ar)
	h.add_child(Widgets.tile(out, "+1", 0, 104.0, _info.bind(out)))
	h.add_child(_spacer())
	var ok := Meta.can_craft(r)
	var btn := UiKit.button("Fazer", Vector2(190, 66), ok, 24)
	btn.disabled = not ok
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_do_craft.bind(out, p))
	h.add_child(btn)
	return p


func _do_craft(out: String, card: Control) -> void:
	var r := Meta.recipe_for(out)
	if not Meta.craft(out):
		Sfx.play("nope")
		return
	Sfx.play("upgrade", 1.2)
	Sfx.play("drum", 1.4, -6.0)
	# os ingredientes voam para a peça pronta
	var rc := card.get_global_rect()
	var c := Vector2(rc.position.x + 60.0 + (r["in"] as Dictionary).size() * 98.0 + 60.0, rc.end.y - 80.0)
	var i := 0
	for k in r["in"]:
		var ic := Widgets.icon(4 if k == "coins" else 0, 22, "" if k == "coins" else k)
		fx.get_parent().add_child(ic)
		ic.position = Vector2(rc.position.x + 60.0 + i * 98.0, rc.end.y - 80.0) - ic.size * 0.5
		var tw := ic.create_tween()
		tw.tween_property(ic, "position", c - ic.size * 0.5, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(ic, "scale", Vector2(0.4, 0.4), 0.28)
		tw.tween_callback(ic.queue_free)
		i += 1
	var col: Color = GameData.MATERIALS[out]["color"]
	fx.ring(c, col, 130, 8, 0.45)
	fx.glow_flash(c, Color("ffe08a"), 130, 0.35)
	fx.sparkles(c, Color(1, 0.95, 0.7), 18, 90)
	fx.text(c + Vector2(0, -60), "+1 " + tr(GameData.MATERIALS[out]["name"]), col.lightened(0.4), 32, 1.1)
	_refresh()


# ======================= aba: equipamento =======================

## Atributo da peça: [frase com lugar para o número, número].
func _stat(id: String) -> Array:
	match id:
		"arco": return ["Dano por Flecha", "%.1f" % GameData.arrow_dmg()]
		"escudo": return ["Bloqueio por Escudo", "%.1f" % GameData.shield_val()]
		"ervas": return ["Cura por Erva", "%.1f" % GameData.herb_val()]
		"vigor": return ["Saúde máxima", str(int(GameData.max_hp()))]
		"aljava": return ["Dano do Disparo Certeiro", str(int(GameData.skill_dmg()))]
		"pontas": return ["Bônus das peças especiais", "+%d%%" % int(round((GameData.special_mult() - 1.0) * 100))]
	return ["", ""]


func _next_stat(id: String) -> String:
	GameData.upgrades[id] = GameData.upg(id) + 1
	var s: String = _stat(id)[1]
	GameData.upgrades[id] = GameData.upg(id) - 1
	return s


## Arch no centro com as 6 peças em volta; embaixo, a peça escolhida e o botão de melhorar.
## Nível de Arch e quanto falta para o próximo.
func _nivel_card() -> Control:
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var lb := UiKit.label(tr("Nível %d") % GameData.hero_level(), 28, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	h.add_child(lb)
	var bar = Widgets.bar(Vector2(330, 38), Color("8a6af0"))
	bar.max_v = float(GameData.XP_LEVEL)
	bar.set_value(GameData.xp_ratio() * GameData.XP_LEVEL, true)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	var no_teto := GameData.hero_level() >= GameData.level_cap()
	var tx := UiKit.label((tr("Máximo por aqui: %d") % GameData.level_cap()) if no_teto else "+1 de saúde e +1% de dano por nível", 15, Color(1, 1, 1, 0.75), 3)
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(tx)
	return p


func _build_equip(first: bool) -> void:
	if Unlocks.has("obras"):
		content.add_child(_nivel_card())
		content.add_child(_melhorar_card())
	var doll := Control.new()
	doll.custom_minimum_size = Vector2(CARD_W, 452)
	doll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(doll)
	var back := UiKit.panel(Vector2(CARD_W, 452))
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doll.add_child(back)
	var glow := Control.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.draw.connect(func():
		glow.draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(94, -110, 680, 680), Rect2(896, 128, 128, 128), Color(1, 0.8, 0.42, 0.42))
		glow.draw_set_transform(Vector2(434, 402), 0.0, Vector2(1, 0.22))
		glow.draw_circle(Vector2.ZERO, 120, Color(0, 0, 0, 0.35))
		glow.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	doll.add_child(glow)
	var a = Actor.new()
	a.look = "arch"
	a.position = Vector2(424, 402)
	a.scale = Vector2(1.34, 1.34)
	doll.add_child(a)
	var k := 0
	for u in GameData.UPGRADES:
		var sp: Array = SLOTS[u.id]
		var b := _slot(u)
		b.position = Vector2(26.0 + float(sp[0]) * 650.0, 18.0 + float(sp[1]) * 142.0)
		doll.add_child(b)
		if first:
			UiKit.pop_in(b, k * 0.04)
		k += 1
	content.add_child(_slot_detail(GameData.upgrade_def(slot)))


## "Melhorar tudo": gasta o que dá na melhor ordem e fabrica na Oficina o que faltar.
func _melhorar_card() -> Control:
	var pl: Dictionary = Meta.melhorar_tudo(_teto(), true)
	var pecas: Dictionary = pl["pecas"]
	var total := 0
	for id in pecas:
		total += int(pecas[id])
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.label("Melhorar tudo", 22, UiKit.GOLD, 4))
	if total == 0:
		v.add_child(UiKit.wrap(UiKit.label("Ainda falta material ou moeda para o próximo nível.", 16, Color(1, 1, 1, 0.7), 3), 520.0))
	else:
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 10)
		v.add_child(row)
		for id in pecas:
			var c := HBoxContainer.new()
			c.add_theme_constant_override("separation", 2)
			c.add_child(Art.rect("eq_" + id, Vector2(52, 52)))
			c.add_child(UiKit.label("+%d" % int(pecas[id]), 21, Color("9be3a0"), 4, HORIZONTAL_ALIGNMENT_LEFT, true))
			row.add_child(c)
		if int(pl["feitos"]) > 0:
			v.add_child(UiKit.wrap(UiKit.label(tr("Fabrica %d itens na Oficina.") % int(pl["feitos"]), 15, Color(1, 1, 1, 0.7), 3), 520.0))
	var b := UiKit.button("Melhorar tudo", Vector2(260, 72), total > 0, 22)
	b.name = "MelhorarTudo"
	b.disabled = total == 0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_melhora_tudo)
	h.add_child(b)
	return p


func _melhora_tudo() -> void:
	var r: Dictionary = Meta.melhorar_tudo(_teto())
	if (r["pecas"] as Dictionary).is_empty():
		Sfx.play("nope")
		return
	Sfx.play("upgrade")
	Sfx.play("fanfare", 1.1, -4.0)
	var c := scroller.get_global_rect().position + Vector2(CARD_W * 0.5, 260)
	fx.ring(c, UiKit.GOLD, 360, 14, 0.6)
	fx.burst(c, UiKit.GOLD, 40, 520, 12, 0.9)
	fx.sparkles(c, Color(1, 0.95, 0.7), 36, 300)
	var i := 0
	for id in r["pecas"]:
		fx.text(c + Vector2(0, -150 + i * 46), "%s +%d" % [tr(str(GameData.upgrade_def(id)["name"])), int(r["pecas"][id])], UiKit.GOLD if i == 0 else UiKit.CREAM, 34, 1.6 + 0.12 * i, Vector2(0, -26))
		i += 1
	_refresh()


func _slot(u: Dictionary) -> Control:
	var lvl := GameData.upg(u.id)
	var maxed := lvl >= _teto()
	var afford := not maxed and GameData.can_afford(GameData.upgrade_cost(u))
	var b := UiKit.button("", Vector2(166, 98), u.id == slot, 18)
	b.pressed.connect(func():
		slot = u.id
		_refresh())
	var ic := Art.rect("eq_" + str(u.id), Vector2(104, 104))
	b.add_child(ic)
	ic.position = Vector2(8, 10)
	if lvl == 0:
		ic.modulate = Color(0.8, 0.8, 0.86)
	var l := UiKit.label(str(lvl), 24, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.position = Vector2(108, 66)
	l.size = Vector2(50, 44)
	b.add_child(l)
	if afford:
		var dot := UiKit.badge_dot()
		b.add_child(dot)
		dot.position = Vector2(130, -8)
		dot.set_text("+")
	return b


func _slot_detail(u: Dictionary) -> Control:
	var lvl := GameData.upg(u.id)
	var maxed := lvl >= _teto()
	var cost := GameData.upgrade_cost(u)
	var afford := GameData.can_afford(cost) and not maxed
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	h.add_child(UiKit.label(u.name, 24, UiKit.GOLD, 4))
	h.add_child(_spacer())
	h.add_child(UiKit.label(tr("Nível %d") % lvl, 18, Color(1, 1, 1, 0.75)))
	var st := _stat(u.id)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	v.add_child(line)
	line.add_child(UiKit.label(st[0], 19, UiKit.CREAM))
	line.add_child(UiKit.label(st[1], 22, Color.WHITE, 3, HORIZONTAL_ALIGNMENT_LEFT, true))
	if not maxed:
		line.add_child(UiKit.label("→", 22, Color("9be3a0")))
		line.add_child(UiKit.label(_next_stat(u.id), 22, Color("9be3a0"), 3, HORIZONTAL_ALIGNMENT_LEFT, true))
	var row := HBoxContainer.new()
	v.add_child(row)
	if not maxed:
		row.add_child(_cost_row(cost))
	elif lvl < int(u.max):
		var av := UiKit.wrap(UiKit.label("A Vila ensina até o nível 7. Os treinadores de Alcor seguem daí em diante.", 17, Color("ffcfa8"), 3), 520.0)
		av.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(av)
		if GameData.alcor():
			var go := UiKit.button("Ir para Alcor", Vector2(260, 72), true, 22)
			go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			go.pressed.connect(func(): main.goto_city("treino"))
			row.add_child(go)
			return p
	else:
		row.add_child(_spacer())
	var b := UiKit.button("Máximo" if maxed else "Melhorar", Vector2(260, 72), afford, 24)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not afford
	b.pressed.connect(_buy.bind(u.id, p))
	row.add_child(b)
	return p


# ======================= aba: itens =======================

## A bolsa: tudo o que já dá para achar. Tocar abre a ficha (uso, fases que rendem, colheita).
func _build_itens(first: bool) -> void:
	content.add_child(UiKit.wrap(UiKit.label("Toque num item para ver para que serve e onde achar.", 18, UiKit.CREAM, 3, HORIZONTAL_ALIGNMENT_CENTER), CARD_W))
	# no máximo 3 em destaque: o que esta região dá e as próximas melhorias pedem
	var dst := Meta.destaques(GameData.unlocked)
	if not dst.is_empty():
		var dp := UiKit.panel(Vector2(CARD_W, 0))
		content.add_child(dp)
		var dv := VBoxContainer.new()
		dp.add_child(dv)
		dv.add_child(UiKit.wrap(UiKit.label(tr("Em destaque: %s") % tr(str(GameData.REGION_INTRO[GameData.region_of(GameData.unlocked)]["title"])), 22, UiKit.GOLD, 4, HORIZONTAL_ALIGNMENT_CENTER), 800.0))
		var dh := UiKit.hbox(40)
		dv.add_child(dh)
		for k in dst:
			dh.add_child(Widgets.tile(k, str(GameData.mat(k)), 0, 168.0, _info.bind(k)))
	content.add_child(UiKit.label("  " + tr("Na bolsa"), 22, UiKit.GOLD, 4))
	var g := _grid(4)
	var i := 0
	for k in GameData.MATERIAL_ORDER + GameData.CRAFT_ORDER + GameData.BOOSTER_ORDER:
		if not _known(k):
			continue
		var p := UiKit.panel(Vector2((CARD_W - 48.0) / 4.0, 0))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -2)
		p.add_child(v)
		var pic := Art.rect("it_" + k, Vector2(124, 124))
		if GameData.mat(k) == 0:
			pic.modulate = Color(0.55, 0.55, 0.6)
		v.add_child(pic)
		v.add_child(UiKit.label(str(GameData.mat(k)), 26, UiKit.GOLD if GameData.mat(k) > 0 else Color(1, 1, 1, 0.45), 5, HORIZONTAL_ALIGNMENT_CENTER, true))
		var nl := UiKit.label(str(GameData.MATERIALS[k]["name"]), 14, UiKit.CREAM, 3, HORIZONTAL_ALIGNMENT_CENTER)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.custom_minimum_size = Vector2(150, 62)
		v.add_child(nl)
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		p.gui_input.connect(Widgets._tap_input.bind(p, _info.bind(k)))
		g.add_child(p)
		if first:
			UiKit.pop_in(p, i * 0.03)
		i += 1


## O item já apareceu para o jogador: tem algum, alguma fase aberta o solta ou a receita está aberta.
func _known(k: String) -> bool:
	if GameData.mat(k) > 0:
		return true
	if k == "la":
		return GameData.bld("curral") > 0
	if str(GameData.MATERIALS[k]["cat"]) == "raw":
		for s in GameData.sources(k):
			if int(s["n"]) <= GameData.unlocked:
				return true
		return false
	var r := Meta.recipe_for(k)
	return not r.is_empty() and Meta.recipe_open(r)


func _buy(id: String, card: Control) -> void:
	if not GameData.buy_upgrade(id):
		Sfx.play("nope")
		return
	Sfx.play("upgrade")
	var c := card.get_global_rect().get_center()
	fx.ring(c, UiKit.GOLD, 260, 12, 0.5)
	fx.burst(c, UiKit.GOLD, 30, 420, 11, 0.8)
	fx.sparkles(c, Color(1, 0.95, 0.7), 20, 160)
	fx.text(c + Vector2(0, -40), "Melhorado!", UiKit.GOLD, 40, 1.2)
	_refresh()


# ======================= aba: loja =======================

var _confirma := ""          # botão da loja que espera o segundo toque

func _build_loja(first: bool) -> void:
	var p := UiKit.panel(Vector2(CARD_W, 0))
	content.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	h.add_child(Art.rect("retrato_ilda", Vector2(118, 118)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.label("Vó Ilda", 22, UiKit.GOLD, 4))
	v.add_child(UiKit.wrap(UiKit.label("Compro o que sobra e vendo o que falta. O estoque é pequeno e volta amanhã.", 18, UiKit.CREAM, 3), 660.0))
	# vender só o que não faz falta
	var sb := Meta.sobras()
	var ganho := 0
	var n_s := 0
	for k in sb:
		ganho += int(sb[k]) * int(Meta.preco(k)[0])
		n_s += int(sb[k])
	var sp := UiKit.panel(Vector2(CARD_W, 0))
	content.add_child(sp)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 14)
	sp.add_child(sh)
	var sv := UiKit.wrap(UiKit.label(tr("Sobras: %d itens. O que as próximas melhorias pedem fica guardado.") % n_s if n_s > 0 else tr("Nada sobrando: tudo o que você tem ainda vai ser usado."), 17, UiKit.CREAM, 3), 520.0)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.add_child(sv)
	var tudo := UiKit.button(tr("Confirmar: +%d") % ganho if _confirma == "sobras" else tr("Vender sobras"), Vector2(280, 72), n_s > 0, 21)
	tudo.name = "VenderSobras"
	tudo.disabled = n_s == 0
	tudo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tudo.pressed.connect(func():
		if _confirma != "sobras":
			_confirma = "sobras"
			Sfx.play("click")
			_refresh()
			return
		_confirma = ""
		for k in sb:
			Meta.loja_vende(k, int(sb[k]))
		_moedas_fx(ganho)
		_refresh())
	sh.add_child(tudo)
	var i := 0
	var pede := Meta.needs_raw(1)
	for k in Meta.loja_itens():
		var c := _loja_card(k, int(pede.get(k, 0)))
		content.add_child(c)
		if first:
			UiKit.pop_in(c, i * 0.03)
		i += 1


func _moedas_fx(n: int) -> void:
	var c := res_box.get_global_rect().get_center()
	Sfx.play("coin", 0.9)
	Sfx.play("coin", 1.2, -4.0)
	fx.sparkles(c, UiKit.GOLD, 16, 90)
	fx.text(c + Vector2(0, 60), "+%d" % n, UiKit.GOLD, 40, 1.2)


func _loja_card(k: String, pede: int) -> Control:
	var pr := Meta.preco(k)
	var tem := GameData.mat(k)
	var est := Meta.loja_estoque(k)
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	h.add_child(Widgets.tile(k, str(tem), 0, 96.0, _info.bind(k)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.wrap(UiKit.label(str(GameData.MATERIALS[k]["name"]), 20, UiKit.GOLD, 4), 270.0))
	var falta := pede - tem
	v.add_child(UiKit.wrap(UiKit.label(tr("Faltam %d para as próximas melhorias") % falta if falta > 0 else tr("Hoje na loja: %d") % est, 15, Color("ffb39a") if falta > 0 else Color(1, 1, 1, 0.7), 3), 270.0))
	# vender: se o próximo nível de alguma peça vai pedir, avisa antes
	var chave := "v_" + k
	var avisa := tem > 0 and tem - 1 < pede
	var bv := UiKit.button("", Vector2(196, 74), false, 18)
	bv.name = "Vender_" + k
	bv.disabled = tem <= 0
	_rotulo_moeda(bv, "Vai fazer falta!" if _confirma == chave else "Vender", int(pr[0]))
	bv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bv.pressed.connect(func():
		if avisa and _confirma != chave:
			_confirma = chave
			Sfx.play("nope", 1.2, -6.0)
			_refresh()
			return
		_confirma = ""
		_moedas_fx(Meta.loja_vende(k, 1))
		_refresh())
	h.add_child(bv)
	var pode := est > 0 and GameData.coins >= int(pr[1])
	var bc := UiKit.button("", Vector2(196, 74), pode and falta > 0, 18)
	bc.name = "Comprar_" + k
	bc.disabled = not pode
	_rotulo_moeda(bc, "Comprar" if est > 0 else "Volte amanhã", int(pr[1]) if est > 0 else 0)
	bc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bc.pressed.connect(func():
		_confirma = ""
		if Meta.loja_compra(k, 1):
			Sfx.play("coin", 0.8)
			var c := p.get_global_rect().get_center()
			fx.sparkles(c, UiKit.GOLD, 10, 80)
			fx.text(c + Vector2(-250, -30), "+1", Color("9be3a0"), 34, 1.0)
		_refresh())
	h.add_child(bc)
	return p


## Botão com o nome em cima e o preço em moedas embaixo.
func _rotulo_moeda(b: Button, txt: String, valor: int) -> void:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var l := UiKit.label(txt, 17, Color("fff8e6"), 5, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.clip_text = true
	v.add_child(l)
	if valor > 0:
		var h := UiKit.hbox(4)
		v.add_child(h)
		h.add_child(Widgets.icon(4, 9))
		h.add_child(UiKit.label(str(valor), 19, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))


# ======================= aba: missões e baús =======================

func _build_missoes(first: bool) -> void:
	var h := VBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	content.add_child(h)
	# missões
	var qp := UiKit.panel(Vector2(CARD_W, 0))
	h.add_child(qp)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 8)
	qp.add_child(qv)
	qv.add_child(UiKit.label("Missões de Oren", 26, UiKit.GOLD, 4))
	qv.add_child(UiKit.wrap(UiKit.label("Pedidos curtos, sempre do lugar onde Arch está. Não gostou de um? Troque por algumas moedas.", 15, Color(1, 1, 1, 0.65)), 800.0))
	for i in GameData.quests.size():
		qv.add_child(_quest_row(i))
	if GameData.bld("campo") < 1:
		qv.add_child(UiKit.wrap(UiKit.label("Restaure o Campo de Tiro para ter 3 missões ao mesmo tempo.", 15, Color("ffcfa8")), 800.0))
	if first:
		UiKit.pop_in(qp)


func _quest_row(i: int) -> Control:
	var d := Meta.quest_info(i)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiKit.wrap(UiKit.label(str(d["text"]), 20, UiKit.CREAM, 3), 500.0))
	var rwr := UiKit.hbox(8, false)
	v.add_child(rwr)
	for k in d["rew"]:
		rwr.add_child(Widgets.icon(4 if k == "coins" else 0, 13, "" if k == "coins" else k))
		rwr.add_child(UiKit.label("%d  " % int(d["rew"][k]), 18, Color("cfe8c0"), 3))
	var bar = Widgets.bar(Vector2(500, 36), Color("43c159") if d["done"] else Color("3b8cf2"))
	bar.max_v = float(d["goal"])
	bar.set_value(float(d["prog"]), true)
	v.add_child(bar)
	var b := UiKit.button("Pegar" if d["done"] else "Em curso", Vector2(200, 60), bool(d["done"]), 20)
	b.disabled = not bool(d["done"])
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_claim.bind(i, row))
	var lado := VBoxContainer.new()
	lado.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lado.add_theme_constant_override("separation", 6)
	lado.add_child(b)
	row.add_child(lado)
	if not d["done"]:
		var tb := UiKit.button(tr("Trocar: %d moedas") % Meta.quest_troca_custo(), Vector2(200, 48), false, 16)
		tb.name = "Trocar_%d" % i
		tb.disabled = GameData.coins < Meta.quest_troca_custo()
		# dois toques: o primeiro só pergunta
		tb.pressed.connect(func():
			if not tb.has_meta("certeza"):
				tb.set_meta("certeza", true)
				tb.text = tr("Confirmar?")
				UiKit.toast(self, tr("Trocar este pedido por outro? O progresso dele se perde."), tb.get_global_rect().get_center() + Vector2(-140, -70))
				return
			if Meta.quest_troca(i):
				Sfx.play("coin", 0.8)
			_refresh())
		lado.add_child(tb)
	return row


func _claim(i: int, _row: Control) -> void:
	var rew := Meta.claim_quest(i)
	if rew.is_empty():
		Sfx.play("nope")
		return
	_refresh()
	if GameData.args.has("qa"):
		return
	RewardShow.open(self, rew, false, "Missão cumprida!")


# ======================= estalagem =======================

func _rest() -> void:
	var before := GameData.hp
	if GameData.rest():
		Sfx.play("heal")
		var c: Vector2 = hp_bar.get_global_rect().get_center()
		fx.sparkles(c, Color("7dff8f"), 24, 200)
		fx.text(c + Vector2(0, 40), tr("+%d de saúde") % int(GameData.hp - before), Color("7dff8f"), 30, 1.2)
		_refresh()


# ======================= cena desenhada =======================

func _process(delta: float) -> void:
	t += delta
	for s in smoke:
		s["p"] += Vector2(8, -26) * delta
		s["a"] -= delta * 0.35
		s["r"] += delta * 5.0
	smoke = smoke.filter(_alive)
	if int(t * 10.0) != int((t - delta) * 10.0):
		for id in ["estalagem", "oficina"]:
			if GameData.bld(id) > 0 and not works.has(id) and randf() < 0.45:
				var off := Vector2(72, -236) if id == "estalagem" else Vector2(-43, -226)
				smoke.append({"p": _spot(id) + off, "a": 0.55, "r": 5.0})
	for id in works:
		works[id]["t"] = float(works[id]["t"]) + delta
	for f in folk:
		_walk(f, delta)
	for s in flock:
		_walk(s, delta)
	for rn in rows:
		rn.queue_redraw()
	scene.queue_redraw()


## Moradores e ovelhas: andam, param um pouco e voltam.
func _make_folk() -> void:
	var names := ["nino"]
	if GameData.bld("estalagem") > 0:
		names.append("tome")
	if GameData.bld("horta") > 0:
		names.append("marta")
	if GameData.bld("oficina") > 0:
		names.append("ilda")
	var i := 0
	for n in names:
		folk.append({"n": n, "row": i % 2, "x": 160.0 + i * 190.0, "to": 700.0 - i * 120.0, "wait": i * 0.8, "v": 34.0 + i * 5.0, "dir": 1.0, "a": 60.0, "b": 840.0, "ph": i * 1.3, "mv": 0.0})
		i += 1
	var cx := _spot("curral").x
	for k in 4:
		flock.append({"x": cx - 90.0 + k * 55.0, "to": cx, "wait": 0.6 * k, "v": 16.0 + k * 3.0, "dir": 1.0, "a": cx - 112.0, "b": cx + 104.0, "ph": k * 0.9, "mv": 0.0, "hop": 0.0})


func _walk(f: Dictionary, delta: float) -> void:
	if f.has("hop"):
		f["hop"] = maxf(0.0, float(f["hop"]) - delta * 2.4)
	if float(f["wait"]) > 0.0:
		f["wait"] = float(f["wait"]) - delta
		f["mv"] = 0.0
		return
	var dx := float(f["to"]) - float(f["x"])
	if absf(dx) < 3.0:
		f["wait"] = randf_range(0.8, 3.2)
		f["to"] = randf_range(float(f["a"]), float(f["b"]))
		return
	f["dir"] = signf(dx)
	f["mv"] = 1.0
	f["x"] = float(f["x"]) + signf(dx) * float(f["v"]) * delta


func _alive(s: Dictionary) -> bool:
	return float(s["a"]) > 0.0


func _spot(id: String) -> Vector2:
	return Vector2(float(SPOT[id][1]), row_y[int(SPOT[id][0])])


func _building_at(p: Vector2) -> int:
	for i in Meta.BUILDINGS.size():
		var s := _spot(Meta.BUILDINGS[i]["id"])
		if absf(p.x - s.x) < 135 and p.y < s.y + 50 and p.y > s.y - 160:
			return i
	return -1


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := _building_at(event.position)
		if h >= 0:
			hover = h
		if hover < 0 or busy:
			hover = -1
			return
		if Meta.BUILDINGS[hover]["id"] == "curral" and GameData.wool > 0:
			hover = -1
			_collect_wool()
			return
		if not _tab_open("obras"):
			hover = -1
			return
		selected = Meta.BUILDINGS[hover]["id"]
		var i := hover
		hover = -1
		Sfx.play("click")
		tab = "obras"
		_refresh()
		await get_tree().process_frame
		await get_tree().process_frame
		if content.get_child_count() > 0 and content.get_child(0).get_child_count() > i:
			var card: Control = content.get_child(0).get_child(i)
			create_tween().tween_property(scroller, "scroll_vertical", int(card.position.y), 0.25).set_trans(Tween.TRANS_QUAD)


func _collect_wool() -> void:
	var c := _spot("curral") + Vector2(0, -60)
	var n := Meta.collect_wool()
	Sfx.play("sparkle", 1.2)
	Sfx.play("coin", 0.9)
	for s in flock:
		s["hop"] = 1.0
	fx.ring(c, Color.WHITE, 170, 10, 0.45)
	for i in mini(n, 8):
		var ic := Widgets.icon(0, 22, "la")
		fx.get_parent().add_child(ic)
		ic.position = c + Vector2(randf_range(-90, 90), randf_range(-10, 30)) - ic.size * 0.5
		var tw := ic.create_tween()
		tw.tween_property(ic, "position", ic.position + Vector2(0, -80), 0.25 + i * 0.03).set_ease(Tween.EASE_OUT)
		tw.tween_property(ic, "position", res_box.position + Vector2(200, 20), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(ic.queue_free)
	fx.text(c + Vector2(0, -90), tr("+%d Lã") % n, Color.WHITE, 44, 1.3)
	_refresh()


func _draw_scene() -> void:
	var d := scene
	var hz: float = row_y[0]
	# céu e serra ao longe (vila_ceu, horizonte em 430/620); as nuvens passam por cima
	var ceu := Art.tex("vila_ceu")
	if GameData.bairro() and Art.tex("alcor_ceu"):
		# o Bairro fica ao pé do castelo
		var im := Art.tex("alcor_ceu")
		var ha := 900.0 * im.get_height() / im.get_width()
		d.draw_rect(Rect2(0, 0, 900, hz), Color("3a96e6"))
		d.draw_texture_rect(im, Rect2(0, hz + 40.0 - ha, 900, ha), false)
	elif ceu:
		var hh := 900.0 * ceu.get_height() / ceu.get_width()
		d.draw_texture_rect(ceu, Rect2(0, hz - 34.0 - hh * 430.0 / 620.0, 900, hh), false)
	else:
		d.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(900, 0), Vector2(900, hz), Vector2(0, hz)]),
			PackedColorArray([Color("7cc4e8"), Color("7cc4e8"), Color("f3e2b6"), Color("f3e2b6")]))
	var at := Art.tex("fx_atlas")
	for i in 4:
		var cx := fmod(120.0 + i * 310.0 + t * (7.0 + i * 2.0), 1200.0) - 150.0
		var cy := HEAD_H + 40.0 + (i % 2) * 38.0
		var cw := 210.0 + (i % 3) * 50.0
		d.draw_texture_rect_region(at, Rect2(cx, cy - cw * 0.22, cw, cw * 0.5), Rect2(384 + 128 * i, 0, 128, 128), Color(1, 1, 1, 0.55))
	# pássaros
	for i in 4:
		var bx := fmod(i * 60.0 + (float(i) / 2.0) * 340.0 + t * 42.0, 1200.0) - 140.0
		var by := HEAD_H + 60.0 + (i % 3) * 22.0 + sin(t * 1.4 + i) * 9.0
		var wing := sin(t * 9.0 + i * 1.7) * 9.0
		d.draw_polyline(PackedVector2Array([Vector2(bx - 13, by - wing), Vector2(bx, by), Vector2(bx + 13, by - wing)]), Color("3b4a5c"), 3.5, true)
	# gramado com textura, árvores no fundo e as duas ruas de terra
	var gr := PackedVector2Array([Vector2(0, SCENE_H)])
	for i in 31:
		gr.append(Vector2(i * 30.0, hz - 40.0 + sin(i * 0.33 + 2.0) * 9.0))
	gr.append(Vector2(900, SCENE_H))
	var uv := PackedVector2Array()
	for p in gr:
		uv.append(p / 460.0)
	d.draw_colored_polygon(gr, Color.WHITE, uv, Art.tex("chao0"))
	for tr_ in [[36, 0, 0.92], [300, 1, 0.86], [330, 1, 0.7], [598, 0, 0.8], [636, 1, 0.9], [874, 0, 0.86]]:
		_tree(d, Vector2(tr_[0], hz - 26 + sin(tr_[0] * 0.02) * 8), tr_[2], int(tr_[1]), float(tr_[0]))
	for k in 2:
		var y: float = row_y[k] + 20.0
		d.draw_texture_rect(Art.tex("trilha"), Rect2(-20, y - 26, 940, 60), true)
	for o in [["v_moita", 300, 70, 62], ["v_flores", 612, 78, 54], ["v_pedra", 20, 84, 50], ["v_flores", 880, 66, 52], ["v_moita", 604, 262, 58], ["v_flores", 306, 268, 50]]:
		var tx := Art.tex(o[0])
		var hh2 := float(o[3])
		var ww := hh2 * tx.get_width() / tx.get_height()
		d.draw_texture_rect(tx, Rect2(float(o[1]) - ww * 0.5, hz + float(o[2]) - hh2, ww, hh2), false)
	# cabeçalho e fundo dos painéis
	d.draw_rect(Rect2(0, 0, 900, HEAD_H), Color(0.05, 0.09, 0.07, 0.94))
	d.draw_rect(Rect2(0, HEAD_H - 4, 900, 4), Color("c9a54a"))
	d.draw_rect(Rect2(0, SCENE_H, 900, Lay.h() - SCENE_H), Color("14211a"))
	d.draw_rect(Rect2(0, SCENE_H, 900, 3), Color("c9a54a"))


func _tree(d: Node2D, p: Vector2, s: float, kind: int, ph: float) -> void:
	var tx := Art.tex("v_arvore" if kind == 0 else "v_pinheiro")
	var h := 150.0
	var w := h * tx.get_width() / tx.get_height()
	d.draw_set_transform(p, 0.0, Vector2(s, s * 0.3))
	d.draw_circle(Vector2(5, 0), w * 0.36, Color(0, 0.05, 0.05, 0.2))
	d.draw_set_transform(p, sin(t * 0.9 + ph) * 0.02, Vector2(s, s))
	d.draw_texture_rect(tx, Rect2(-w * 0.5, -h * 0.96, w, h), false)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Uma fileira de construções. O nó da fileira já está posicionado: aqui o chão é BASE_Y.
func _draw_row(k: int) -> void:
	var d: Node2D = rows[k]
	for i in Meta.BUILDINGS.size():
		var b: Dictionary = Meta.BUILDINGS[i]
		var id: String = b["id"]
		if int(SPOT[id][0]) != k:
			continue
		var x := float(SPOT[id][1])
		var lv := GameData.bld(id)
		var st := Meta.build_state(b)
		if id == selected and not works.has(id):
			_luz(d, Vector2(x, BASE_Y - 80), 190.0, Color(1, 0.95, 0.6, 0.55))
		_draw_building(d, id, x, lv)
		if works.has(id):
			continue
		if st == "ok":
			_bubble(d, Vector2(x + 72, BASE_Y - (150 if k == 0 else 118)), i, "!")
		if id == "curral" and GameData.wool > 0:
			_bubble(d, Vector2(x - 62, BASE_Y - 128), i, "la")
	for f in folk:
		if int(f["row"]) == k:
			_draw_folk(d, f)
	for b in Meta.BUILDINGS:
		if int(SPOT[b["id"]][0]) != k or works.has(b["id"]):
			continue
		var x := float(SPOT[b["id"]][1])
		var lv := GameData.bld(b["id"])
		var locked := Meta.build_state(b) == "locked"
		var info := tr("Nível %d") % lv if lv > 0 else ("em ruínas" if not locked else tr("na fase %d") % int(Meta.next_level(b).get("req", 0)))
		_txt(d, Vector2(x, BASE_Y + 34), str(b["name"]), 26, Color.WHITE if lv > 0 else Color(1, 1, 1, 0.85), true)
		_txt(d, Vector2(x, BASE_Y + 62), info, 23, Color("ffe08a") if lv > 0 else Color(1, 1, 1, 0.75), true)
	if k == 1:
		for s in smoke:
			var sr := float(s["r"]) * 1.7
			d.draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(s["p"] - d.position - Vector2(sr, sr), Vector2(sr, sr) * 2.0), Rect2(384 + 128 * (int(s["p"].x * 7.0) % 4), 0, 128, 128), Color(1, 1, 1, float(s["a"]) * 1.3))


## Balão que pede um toque (obra disponível ou lã pronta).
func _bubble(d: Node2D, p: Vector2, i: int, what: String) -> void:
	p.y -= absf(sin(t * 3.4 + i)) * 10.0
	d.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 26), p + Vector2(9, 26), p + Vector2(0, 44)]), Color("3a2312"))
	d.draw_circle(p, 34, Color("3a2312"))
	d.draw_circle(p, 29, UiKit.GOLD if what == "!" else Color("fff8e6"))
	if what == "!":
		_txt(d, p + Vector2(0, 13), "!", 38, Color("3a2312"), false)
	else:
		d.draw_texture_rect(Art.tex("it_la"), Rect2(p - Vector2(24, 26), Vector2(48, 48)), false)
		_txt(d, p + Vector2(0, -40), "%d/%d" % [GameData.wool, Meta.wool_cap()], 22, Color.WHITE, true)


## Construção ilustrada (art/v_<id>_<nível>.svg) com as partes vivas por cima.
func _draw_building(d: Node2D, id: String, x: float, lv: int) -> void:
	var s := Vector2.ONE
	var off := Vector2.ZERO
	var show_lv := lv
	if works.has(id):
		var w: Dictionary = works[id]
		var wt := float(w["t"])
		if wt < 10.0:
			show_lv = int(w["from"])
			off.x = sin(wt * 60.0) * 3.0
		else:
			# salta do chão com mola
			var q := clampf((wt - 10.0) / 0.7, 0.0, 1.0)
			var e := 1.0 - pow(2.0, -9.0 * q) * cos(q * 15.0)
			s = Vector2(2.0 - lerpf(1.55, 1.0, e), lerpf(0.35, 1.0, e))
	if s == Vector2.ONE and show_lv > 0:
		s.y = 1.0 + sin(t * 1.6 + x) * 0.006
	# quadro de 520x500 com o pé no meio, a 10 px da base
	var tx := Art.tex("v_%s_%d" % [id, show_lv])
	d.draw_set_transform(Vector2(x, BASE_Y + 14), 0.0, Vector2(1.0, 0.2))
	d.draw_circle(Vector2(6, 0), 122.0, Color(0, 0.05, 0.02, 0.2))
	d.draw_set_transform(Vector2(x, BASE_Y + 16) + off, 0.0, s)
	d.draw_texture_rect(tx, Rect2(-136, -256, 272, 262), false)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if show_lv <= 0 or works.has(id):
		return
	var fl := 0.5 + 0.5 * sin(t * 7.0 + sin(t * 3.1) * 2.0)
	match id:
		"estalagem":
			for wx in [-68.0, -10.0, 50.0]:
				_luz(d, Vector2(x + wx, BASE_Y - 91), 34.0, Color(1, 0.8, 0.35, 0.22 + 0.1 * fl))
		"oficina":
			_luz(d, Vector2(x - 8, BASE_Y - 46), 74.0, Color(1, 0.5, 0.12, 0.3 + 0.22 * fl))
			for q in 5:
				var ph := fmod(t * 0.9 + q * 0.2, 1.0)
				d.draw_circle(Vector2(x - 24 + q * 9 + sin(t * 3 + q) * 5, BASE_Y - 44 - ph * 60.0), 2.8 * (1.0 - ph) + 0.6, Color(1, 0.75, 0.3, 1.0 - ph))
		"horta":
			# borboletas
			for q in 2:
				var bp := Vector2(x + sin(t * 0.7 + q * 2.6) * 80.0, BASE_Y - 88 + cos(t * 1.3 + q) * 20.0)
				var wg := absf(sin(t * 12.0 + q)) * 8.0 + 2.0
				var bc: Color = [Color("ffd34f"), Color("9fd4ff")][q]
				d.draw_circle(bp + Vector2(-wg * 0.6, 0), 5, bc)
				d.draw_circle(bp + Vector2(wg * 0.6, 0), 5, bc)
				d.draw_line(bp + Vector2(0, -5), bp + Vector2(0, 6), Color("3a2312"), 2.0)
		"curral":
			for q in mini(2 * show_lv, flock.size()):
				_draw_sheep(d, flock[q], q)
			d.draw_texture_rect(Art.tex("v_cerca"), Rect2(x - 130, BASE_Y - 34, 260, 60), false)
		"torre":
			var tp := Vector2(x - 1, BASE_Y - (190 if show_lv == 1 else 168))
			_luz(d, tp, 78.0, Color(1, 0.55, 0.15, 0.32 + 0.2 * fl))
			for q in 4:
				var ph := fmod(t * 0.8 + q * 0.25, 1.0)
				d.draw_circle(tp + Vector2(-9 + q * 6 + sin(t * 3 + q) * 5, -ph * 46.0), 2.6 * (1.0 - ph) + 0.5, Color(1, 0.75, 0.3, 1.0 - ph))


## Brilho macio (mancha do atlas de efeitos).
func _luz(d: Node2D, p: Vector2, r: float, c: Color) -> void:
	d.draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(p - Vector2(r, r) * 1.4, Vector2(r, r) * 2.8), Rect2(896, 128, 128, 128), c)


## Moradores são bonequinhos de base chata: andam aos pulinhos, inclinando para os lados.
func _draw_folk(d: Node2D, f: Dictionary) -> void:
	var mv := float(f["mv"])
	var ph := t * 8.5 + float(f["ph"])
	var pulo := absf(sin(ph)) * mv
	var p := Vector2(float(f["x"]), BASE_Y + 34.0)
	var tx := Art.tex("v_gente_" + str(f["n"]))
	var h := 74.0 * (0.82 if f["n"] == "nino" else 1.0)
	var w := h * tx.get_width() / tx.get_height()
	d.draw_set_transform(p, 0.0, Vector2(1, 0.3) * (1.0 - pulo * 0.25))
	d.draw_circle(Vector2.ZERO, w * 0.36, Color(0, 0, 0, 0.26))
	var resp := sin(t * 2.0 + float(f["ph"])) * 0.02 * (1.0 - mv)
	var ama := mv * (0.10 * (1.0 - pulo) - 0.05 * pulo)
	d.draw_set_transform(p - Vector2(0, pulo * 9.0), sin(ph) * 0.09 * mv, Vector2(float(f["dir"]) * (1.0 + ama), 1.0 - ama + resp))
	d.draw_texture_rect(tx, Rect2(-w * 0.5, -h * 0.97, w, h), false)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_sheep(d: Node2D, s: Dictionary, q: int) -> void:
	var mv := float(s["mv"])
	var ph := t * 9.0 + float(s["ph"])
	var pulo := absf(sin(ph)) * mv * 5.0 + sin(float(s["hop"]) * PI) * 30.0
	var tx := Art.tex("v_ovelha")
	var h := 60.0 * (1.05 if GameData.wool > 0 else 0.92)
	var w := h * tx.get_width() / tx.get_height()
	var p := Vector2(float(s["x"]), BASE_Y + 6.0 - (q % 2) * 13.0)
	var graze := 0.0 if mv > 0.0 else maxf(0.0, sin(t * 1.1 + q * 2.0)) * 0.10
	d.draw_set_transform(p, 0.0, Vector2(1, 0.3))
	d.draw_circle(Vector2.ZERO, w * 0.34, Color(0, 0, 0, 0.24))
	d.draw_set_transform(p - Vector2(0, pulo), (graze + sin(ph) * 0.05 * mv) * float(s["dir"]), Vector2(float(s["dir"]), 1.0 + sin(ph * 2.0) * 0.03 * mv))
	d.draw_texture_rect(tx, Rect2(-w * 0.5, -h * 0.96, w, h), false)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _hill(d: Node2D, base_y: float, amp: float, freq: float, col: Color, ph: float, floor_y: float) -> void:
	var pts := PackedVector2Array([Vector2(0, floor_y)])
	for i in 31:
		var x := i * 30.0
		pts.append(Vector2(x, base_y + sin(x * freq + ph) * amp))
	pts.append(Vector2(900, floor_y))
	d.draw_colored_polygon(pts, col)


func _txt(d: Node2D, p: Vector2, s: String, fs: int, col: Color, outline: bool) -> void:
	s = tr(s)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(p.x - w * 0.5, p.y)
	if outline:
		d.draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0, 0, 0, 0.75))
	d.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
