extends Node2D
## Vila de Pedravale: cena desenhada por código (as construções mudam ao serem restauradas)
## + painéis em abas: Construções, Oficina (receitas e consumíveis), Melhorias e Missões/Baús.
## Regras e dados em meta.gd; atributos em game_data.gd.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Meta = preload("res://scripts/meta.gd")
const Art = preload("res://scripts/art.gd")
const Guide = preload("res://scripts/guide.gd")
const ItemInfo = preload("res://scripts/item_info.gd")
const RewardShow = preload("res://scripts/reward_show.gd")


const Lay = preload("res://scripts/lay.gd")
const BASE_Y := 392.0     # linha do chão no desenho de cada fileira
const CARD_W := 868.0
const FOOT_H := 118.0
const TABS := [["obras", "Obras"], ["oficina", "Oficina"], ["melhorias", "Melhorias"], ["missoes", "Missões"]]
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
var res_box: HFlowContainer
var content: Control
var tab_btns := {}
var tab := "obras"
var hp_bar
var rest_btn: Button
var star_lbl: Label
var font: Font
var t := 0.0
var hover := -1
var selected := ""
var smoke: Array = []
var chest_ctrl: Control
var res_items := {}
var works := {}               # obra em andamento: id -> {"t": tempo, "from": nível antigo}
var birds: Array = []
var folk: Array = []          # moradores andando
var flock: Array = []         # ovelhas do Curral
var busy := false

## O que cada construção faz, em palavras simples (cartão mostrado logo após a obra e no botão "?").
const INFO := {
	"estalagem": {"what": "É aqui que Arch descansa e recupera vida.", "how": "Depois de uma fase difícil, toque em Descansar, no alto da Vila. Custa poucas moedas.", "go": ""},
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
	scroller.position = Vector2(16, SCENE_H + 98)
	scroller.size = Vector2(CARD_W, Lay.h() - Lay.bottom() - FOOT_H - SCENE_H - 104)
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroller.scroll_deadzone = 14
	root.add_child(scroller)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(content)
	if Meta.chests_ready() > 0 or Meta.quests_ready() > 0:
		tab = "missoes"
	_make_folk()
	_refresh(true)
	Sfx.play_music("calm")
	_welcome.call_deferred()


# ======================= topo =======================

func _build_top() -> void:
	var y := Lay.top() + 8.0
	var title := UiKit.label("Vila de Pedravale", 34, UiKit.GOLD, 8)
	title.position = Vector2(20, y)
	root.add_child(title)
	var sh := UiKit.hbox(8, false)
	sh.alignment = BoxContainer.ALIGNMENT_END
	sh.position = Vector2(520, y + 6)
	sh.size = Vector2(360, 44)
	root.add_child(sh)
	sh.add_child(_star_icon(16))
	star_lbl = UiKit.label("", 21, UiKit.GOLD, 5)
	sh.add_child(star_lbl)
	# estalagem (descanso) sempre à mão
	var inn := UiKit.hbox(10, false)
	inn.position = Vector2(18, y + 62)
	root.add_child(inn)
	inn.add_child(Widgets.icon(5, 13))
	hp_bar = Widgets.bar(Vector2(400, 44), Color("43c159"))
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inn.add_child(hp_bar)
	rest_btn = UiKit.button("", Vector2(406, 62), false, 20)
	rest_btn.pressed.connect(_rest)
	inn.add_child(rest_btn)
	# materiais (quebra em mais linhas quando preciso)
	res_box = UiKit.flow(4, 864.0)
	res_box.alignment = FlowContainer.ALIGNMENT_BEGIN
	res_box.position = Vector2(20, y + 156)
	root.add_child(res_box)
	HEAD_H = y + 156.0 + 82.0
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
	var nxt := UiKit.button("Jogar fase %d" % mini(GameData.unlocked, GameData.stages.size()), Vector2(592, 72), true, 30)
	nxt.position = Vector2(292, by)
	nxt.pressed.connect(_go_play)
	root.add_child(nxt)


func _build_tabs() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(16, SCENE_H + 6)
	row.add_theme_constant_override("separation", 6)
	root.add_child(row)
	for tb in TABS:
		var b := UiKit.button(tb[1], Vector2(212, 60), false, 16)
		b.add_theme_font_size_override("font_size", 26)  # as 4 abas precisam caber na largura
		b.pressed.connect(_set_tab.bind(tb[0]))
		row.add_child(b)
		tab_btns[tb[0]] = b


func _set_tab(id: String) -> void:
	tab = id
	scroller.scroll_vertical = 0
	_refresh(true)


func _go_map() -> void:
	main.goto_map({})


func _go_play() -> void:
	main.goto_battle(mini(GameData.unlocked, GameData.stages.size()))


func _star_icon(r: float) -> Control:
	var s = Widgets.Stars.new()
	s.count = 1
	s.lit = 1
	s.star_size = r
	s.custom_minimum_size = Vector2(r * 2.4, r * 2.4)
	return s


# ======================= atualização =======================

func _refresh(first := false) -> void:
	star_lbl.text = "%d para obras" % GameData.build_stars()
	for c in res_box.get_children():
		c.queue_free()
	_res_item(Widgets.icon(4, 11), UiKit.fmt_int(GameData.coins), UiKit.GOLD)
	for k in GameData.MATERIAL_ORDER + GameData.CRAFT_ORDER:
		if GameData.mat(k) > 0:
			_res_item(Widgets.icon(0, 12, k), str(GameData.mat(k)), UiKit.CREAM, k)
	for id in tab_btns:
		var b: Button = tab_btns[id]
		b.theme_type_variation = "Primary" if id == tab else ""
		var badge := _tab_badge(id)
		var base_txt := ""
		for tb in TABS:
			if tb[0] == id:
				base_txt = tb[1]
		b.text = base_txt + (" (%d)" % badge if badge > 0 else "")
	hp_bar.max_v = GameData.max_hp()
	hp_bar.set_value(GameData.hp, first)
	var full := GameData.hp >= GameData.max_hp() - 0.5
	rest_btn.text = "Vida cheia" if full else "Descansar +%d%% (%d)" % [int(GameData.rest_ratio() * 100), GameData.rest_cost()]
	rest_btn.disabled = full or GameData.coins < GameData.rest_cost()
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	chest_ctrl = null
	match tab:
		"obras": _build_obras(first)
		"oficina": _build_oficina(first)
		"melhorias": _build_melhorias(first)
		"missoes": _build_missoes(first)
	_pass_touch(content)
	scene.queue_redraw()


func _res_item(ic: Control, txt: String, col: Color, key := "") -> void:
	var h := UiKit.hbox(4, false)
	h.add_child(ic)
	h.add_child(UiKit.label(txt + " ", 18, col, 4))
	if key != "":
		h.mouse_filter = Control.MOUSE_FILTER_STOP
		h.gui_input.connect(Widgets._tap_input.bind(h, _info.bind(key)))
	res_box.add_child(h)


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
		"melhorias":
			for u in GameData.UPGRADES:
				if GameData.upg(u.id) < int(u.max) and GameData.can_afford(GameData.upgrade_cost(u)):
					n += 1
		"missoes":
			n = Meta.quests_ready() + Meta.chests_ready()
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
	top.add_child(UiKit.label("Nível %d/%d %s" % [lv, levels.size(), dots], 16, Color(1, 1, 1, 0.7)))
	if lv > 0:
		var cur: Dictionary = levels[lv - 1]
		var have := UiKit.label("✔ " + str(cur["perk"]), 15, Color("9be3a0"))
		have.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		have.custom_minimum_size = Vector2(620, 0)
		top.add_child(have)
	if state == "max":
		top.add_child(UiKit.label("Totalmente restaurada!", 18, Color("9be3a0"), 3))
		return p
	var nl: Dictionary = levels[lv]
	var perk := UiKit.label(("Restaurar: " if lv == 0 else "Próximo: ") + str(nl["perk"]), 16, UiKit.CREAM)
	perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	perk.custom_minimum_size = Vector2(620, 0)
	top.add_child(perk)
	if state == "locked":
		top.add_child(UiKit.label("Chegue à fase %d para liberar." % int(nl["req"]), 16, Color("ffb39a"), 3))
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
		c.add_child(Widgets.tile(str(e["drop"]), str(GameData.MATERIALS[e["drop"]]["name"]).split(" ")[0], 0, 116.0, Callable(), true))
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
	g3.add_child(Art.rect("it_folego", Vector2(150, 150)))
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
		{"title": "Colheita rápida", "art": g3, "text": "Já venceu a fase? Pegue os itens dela na hora, sem jogar de novo. Cada colheita gasta 1 de fôlego; você tem até 5, e 1 volta a cada 20 minutos."},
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
		content.add_child(UiKit.label("  " + str(gr[0]), 22, UiKit.GOLD, 4))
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
	top.add_child(UiKit.label("você tem %d" % GameData.mat(out), 17, Color(1, 1, 1, 0.75)))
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
	fx.text(c + Vector2(0, -60), "+1 " + str(GameData.MATERIALS[out]["name"]), col.lightened(0.4), 32, 1.1)
	_refresh()


# ======================= aba: melhorias =======================

func _stat_text(id: String) -> String:
	match id:
		"arco": return "Dano por Flecha: %.1f" % GameData.arrow_dmg()
		"escudo": return "Bloqueio por Escudo: %.1f" % GameData.shield_val()
		"ervas": return "Cura por Erva: %.1f" % GameData.herb_val()
		"vigor": return "Vida máxima: %d" % int(GameData.max_hp())
		"aljava": return "Disparo Certeiro: %d de dano" % int(GameData.skill_dmg())
		"pontas": return "Bônus de especiais: +%d%%" % int(round((GameData.special_mult() - 1.0) * 100))
	return ""


func _next_text(id: String) -> String:
	GameData.upgrades[id] = GameData.upg(id) + 1
	var s := _stat_text(id)
	GameData.upgrades[id] = GameData.upg(id) - 1
	return s.split(":")[1].strip_edges() if ":" in s else s


func _build_melhorias(first: bool) -> void:
	var g := _grid(1)
	var i := 0
	for u in GameData.UPGRADES:
		var card := _upgrade_card(u)
		g.add_child(card)
		if first:
			UiKit.pop_in(card, i * 0.04)
		i += 1


func _upgrade_card(u: Dictionary) -> Control:
	var lvl := GameData.upg(u.id)
	var maxed := lvl >= int(u.max)
	var cost := GameData.upgrade_cost(u)
	var afford := GameData.can_afford(cost) and not maxed
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	h.add_child(Widgets.icon(int(u.icon), 18))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	h.add_child(hv)
	hv.add_child(UiKit.label(u.name, 22, UiKit.GOLD, 4))
	var dots := ""
	for k in int(u.max):
		dots += "●" if k < lvl else "○"
	hv.add_child(UiKit.label("Nível %d/%d  %s" % [lvl, int(u.max), dots], 14, Color(1, 1, 1, 0.7)))
	var desc := UiKit.label(u.desc, 15, UiKit.CREAM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(800, 0)
	v.add_child(desc)
	var stat := _stat_text(u.id)
	if not maxed:
		stat += "  →  " + _next_text(u.id)
	v.add_child(UiKit.label(stat, 16, Color("9be3a0")))
	var row := HBoxContainer.new()
	v.add_child(row)
	if not maxed:
		row.add_child(_cost_row(cost))
	else:
		row.add_child(_spacer())
	var b := UiKit.button("Máximo" if maxed else "Melhorar", Vector2(220, 60), afford, 21)
	b.disabled = not afford
	b.pressed.connect(_buy.bind(u.id, p))
	row.add_child(b)
	return p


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
	qv.add_child(UiKit.wrap(UiKit.label("Pedidos curtos, sempre na mesma ordem. Conclua jogando qualquer fase (as já vencidas também valem).", 15, Color(1, 1, 1, 0.65)), 800.0))
	for i in GameData.quests.size():
		qv.add_child(_quest_row(i))
	if GameData.bld("campo") < 1:
		qv.add_child(UiKit.wrap(UiKit.label("Restaure o Campo de Tiro para ter 3 missões ao mesmo tempo.", 15, Color("ffcfa8")), 800.0))
	# baú + sequência
	var cp := UiKit.panel(Vector2(CARD_W, 0))
	h.add_child(cp)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	cp.add_child(cv)
	cv.add_child(UiKit.label("Baú de Estrelas", 26, UiKit.GOLD, 4))
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 14)
	cv.add_child(ch)
	chest_ctrl = Control.new()
	chest_ctrl.custom_minimum_size = Vector2(180, 170)
	chest_ctrl.draw.connect(_draw_chest)
	ch.add_child(chest_ctrl)
	var civ := VBoxContainer.new()
	civ.add_theme_constant_override("separation", 4)
	ch.add_child(civ)
	var n_ready := Meta.chests_ready()
	var k := GameData.chests_opened
	var need := Meta.chest_threshold(k)
	civ.add_child(UiKit.wrap(UiKit.label("Um baú a cada %d estrelas de fase." % Meta.CHEST_STEP, 15, Color(1, 1, 1, 0.65)), 610.0))
	var bar = Widgets.bar(Vector2(600, 40), UiKit.GOLD)
	bar.max_v = float(Meta.CHEST_STEP)
	bar.set_value(float(clampi(GameData.total_stars() - (need - Meta.CHEST_STEP), 0, Meta.CHEST_STEP)), true)
	civ.add_child(bar)
	var inside := UiKit.hbox(8, false)
	civ.add_child(inside)
	var cont := Meta.chest_content(k)
	for ck in cont:
		inside.add_child(Widgets.tile(ck, "x%d" % int(cont[ck]), 0, 92.0, Callable() if ck == "coins" else _info.bind(ck)))
	var ob := UiKit.button("Abrir baú" + (" (%d)" % n_ready if n_ready > 1 else "") if n_ready > 0 else "Faltam %d estrelas" % maxi(0, need - GameData.total_stars()), Vector2(400, 60), n_ready > 0, 19)
	ob.disabled = n_ready <= 0
	ob.pressed.connect(_open_chest)
	civ.add_child(ob)
	var nxt := UiKit.label("Depois: " + Meta.cost_text(Meta.chest_content(k + 1)), 14, Color(1, 1, 1, 0.55))
	nxt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nxt.custom_minimum_size = Vector2(800, 0)
	cv.add_child(nxt)
	var sp := Meta.streak_specials()
	var stxt := "Vitórias seguidas: %d. " % GameData.streak
	stxt += ("A próxima fase começa com %d Perfurante." % sp) if sp > 0 else ("Com %d seguidas, a fase começa com 1 Perfurante." % Meta.STREAK_STEP)
	var sl := UiKit.label(stxt, 16, Color("ffd27a"))
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.custom_minimum_size = Vector2(800, 0)
	cv.add_child(sl)
	if first:
		UiKit.pop_in(qp)
		UiKit.pop_in(cp, 0.05)


func _quest_row(i: int) -> Control:
	var d := Meta.quest_info(i)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiKit.wrap(UiKit.label(str(d["text"]), 20, UiKit.CREAM, 3), 560.0))
	var rwr := UiKit.hbox(8, false)
	v.add_child(rwr)
	for k in d["rew"]:
		rwr.add_child(Widgets.icon(4 if k == "coins" else 0, 13, "" if k == "coins" else k))
		rwr.add_child(UiKit.label("%d  " % int(d["rew"][k]), 18, Color("cfe8c0"), 3))
	var bar = Widgets.bar(Vector2(560, 36), Color("43c159") if d["done"] else Color("3b8cf2"))
	bar.max_v = float(d["goal"])
	bar.set_value(float(d["prog"]), true)
	v.add_child(bar)
	var b := UiKit.button("Pegar" if d["done"] else "Em curso", Vector2(200, 60), bool(d["done"]), 20)
	b.disabled = not bool(d["done"])
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_claim.bind(i, row))
	row.add_child(b)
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


func _open_chest() -> void:
	if Meta.chests_ready() <= 0 or busy:
		return
	var k := GameData.chests_opened + 1
	var got := Meta.open_chest()
	var r = RewardShow.open(self, got, true, "Baú de Estrelas %d" % k)
	r.auto = GameData.args.has("qa")
	r.closed.connect(_refresh)


func _draw_chest() -> void:
	var ci := chest_ctrl
	var c := ci.size * 0.5 + Vector2(0, 64)
	var ready_ := Meta.chests_ready() > 0
	var hop := 0.0
	var wob := 0.0
	if ready_:
		var ph := fmod(t, 1.6)
		if ph < 0.4:
			hop = sin(ph / 0.4 * PI) * 14.0
			wob = sin(ph * 34.0) * 0.05
		for i in 10:
			var a := t * 0.5 + TAU * i / 10.0
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -50), c + Vector2(0, -50) + Vector2.from_angle(a) * 110.0, c + Vector2(0, -50) + Vector2.from_angle(a + 0.2) * 110.0]), Color(1, 0.85, 0.35, 0.16))
	var k := 0.56
	var tint := Color.WHITE if ready_ else Color(0.72, 0.72, 0.78)
	ci.draw_set_transform(c + Vector2(0, -hop), wob, Vector2(k, k))
	ci.draw_texture_rect(Art.tex("bau_base"), Rect2(-150, -236, 300, 260), false, tint)
	ci.draw_texture_rect(Art.tex("bau_tampa"), Rect2(-150, -236, 300, 130), false, tint)
	ci.draw_texture_rect(Art.tex("bau_fecho"), Rect2(-36, -150, 72, 80), false, tint)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ======================= estalagem =======================

func _rest() -> void:
	var before := GameData.hp
	if GameData.rest():
		Sfx.play("heal")
		var c: Vector2 = hp_bar.get_global_rect().get_center()
		fx.sparkles(c, Color("7dff8f"), 24, 200)
		fx.text(c + Vector2(0, 40), "+%d de vida" % int(GameData.hp - before), Color("7dff8f"), 30, 1.2)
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
				var off := Vector2(60, -170) if id == "estalagem" else Vector2(-55, -160)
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
	if chest_ctrl and is_instance_valid(chest_ctrl):
		chest_ctrl.queue_redraw()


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
	fx.text(c + Vector2(0, -90), "+%d Lã" % n, Color.WHITE, 44, 1.3)
	_refresh()


func _draw_scene() -> void:
	var d := scene
	var hz: float = row_y[0]
	d.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(900, 0), Vector2(900, hz), Vector2(0, hz)]),
		PackedColorArray([Color("7cc4e8"), Color("7cc4e8"), Color("f3e2b6"), Color("f3e2b6")]))
	# Serra Branca
	var peaks := [[0, 90], [90, 160], [200, 100], [330, 205], [450, 120], [560, 190], [680, 110], [790, 200], [900, 90]]
	var serra := PackedVector2Array([Vector2(0, hz - 40)])
	for pk in peaks:
		serra.append(Vector2(pk[0], hz - 40 - pk[1]))
	serra.append(Vector2(900, hz - 40))
	d.draw_colored_polygon(serra, Color("8c9bb3"))
	for pk in peaks:
		if pk[1] > 150:
			var p := Vector2(pk[0], hz - 40 - pk[1])
			d.draw_colored_polygon(PackedVector2Array([p, p + Vector2(24, 32), p + Vector2(8, 24), p + Vector2(-6, 36), p + Vector2(-22, 32)]), Color("eef4fa"))
	# sol com raios suaves
	var sun := Vector2(108, HEAD_H + 58.0)
	for k in 5:
		d.draw_circle(sun, 30.0 + k * 16.0 + sin(t * 1.2 + k) * 3.0, Color(1, 0.95, 0.7, 0.12))
	d.draw_circle(sun, 27.0, Color("fff3b8"))
	for i in 3:
		var cx := fmod(120.0 + i * 380.0 + t * (8.0 + i * 2.0), 1100.0) - 100.0
		var cy := HEAD_H + 44.0 + (i % 2) * 34.0
		d.draw_circle(Vector2(cx + 26, cy + 8), 24, Color(0.82, 0.9, 0.96, 0.8))
		for k in 4:
			d.draw_circle(Vector2(cx + k * 24, cy - (k % 2) * 12), 20 + (k % 3) * 4, Color(1, 1, 1, 0.92))
	# pássaros
	for i in 4:
		var bx := fmod(i * 60.0 + (float(i) / 2.0) * 340.0 + t * 42.0, 1200.0) - 140.0
		var by := HEAD_H + 60.0 + (i % 3) * 22.0 + sin(t * 1.4 + i) * 9.0
		var wing := sin(t * 9.0 + i * 1.7) * 9.0
		d.draw_polyline(PackedVector2Array([Vector2(bx - 13, by - wing), Vector2(bx, by), Vector2(bx + 13, by - wing)]), Color("3b4a5c"), 3.5, true)
	_hill(d, hz - 62, 20, 0.008, Color("8fc47a"), 0.0, hz + 10)
	for tr in [[40, 0], [250, 1], [330, 1], [590, 0], [650, 1], [868, 1]]:
		_tree(d, Vector2(tr[0], hz - 44 + sin(tr[0] * 0.02) * 8), 0.62, int(tr[1]), float(tr[0]))
	_hill(d, hz - 20, 14, 0.011, Color("74b05e"), 2.0, hz + 10)
	d.draw_polygon(PackedVector2Array([Vector2(0, hz), Vector2(900, hz), Vector2(900, SCENE_H), Vector2(0, SCENE_H)]),
		PackedColorArray([Color("6aa955"), Color("6aa955"), Color("4a8a3e"), Color("4a8a3e")]))
	# estradas de terra com borda
	for k in 2:
		var y: float = row_y[k] + 18.0
		var path := PackedVector2Array()
		for i in 19:
			path.append(Vector2(i * 50.0, y + sin(i * 0.8 + k * 2.0) * 6.0))
		d.draw_polyline(path, Color("9a7a48"), 36, true)
		d.draw_polyline(path, Color("cda868"), 28, true)
		for i in 16:
			d.draw_circle(Vector2(20 + i * 57.0, y + sin(i * 2.7) * 9.0), 3.0, Color("b08c52"))
	# moitas e flores do gramado (posições fixas)
	for i in 26:
		var gx := fmod(i * 137.5, 900.0)
		var gy: float = row_y[0] + 62.0 + fmod(i * 53.0, maxf(30.0, SCENE_H - row_y[0] - 76.0))
		var sw := sin(t * 1.8 + i) * 2.0
		if i % 3 == 0:
			d.draw_line(Vector2(gx, gy), Vector2(gx + sw, gy - 11), Color("3f7a36"), 2.5)
			d.draw_circle(Vector2(gx + sw, gy - 13), 5, [Color("ff8fb0"), Color("ffe08a"), Color("ffffff")][i % 9 / 3])
			d.draw_circle(Vector2(gx + sw, gy - 13), 2, Color("e2a02c"))
		else:
			for q in 3:
				d.draw_line(Vector2(gx + q * 4 - 4, gy), Vector2(gx + q * 7 - 7 + sw, gy - 10), Color("3f7a36"), 2.5)
	# cabeçalho e fundo dos painéis
	d.draw_rect(Rect2(0, 0, 900, HEAD_H), Color(0.05, 0.09, 0.07, 0.94))
	d.draw_rect(Rect2(0, HEAD_H - 4, 900, 4), Color("c9a54a"))
	d.draw_rect(Rect2(0, SCENE_H, 900, Lay.h() - SCENE_H), Color("14211a"))
	d.draw_rect(Rect2(0, SCENE_H, 900, 3), Color("c9a54a"))


func _tree(d: Node2D, p: Vector2, s: float, kind: int, ph: float) -> void:
	var tx := Art.tex("v_arvore" if kind == 0 else "v_pinheiro")
	var w := 120.0 if kind == 0 else 90.0
	d.draw_set_transform(p, sin(t * 0.9 + ph) * 0.02, Vector2(s, s))
	d.draw_texture_rect(tx, Rect2(-w * 0.5, -144, w, 150), false)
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
			for q in 4:
				d.draw_circle(Vector2(x, BASE_Y - 70), 70.0 + q * 18.0, Color(1, 0.95, 0.6, 0.07))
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
		var info := "Nível %d" % lv if lv > 0 else ("em ruínas" if not locked else "na fase %d" % int(Meta.next_level(b).get("req", 0)))
		_txt(d, Vector2(x, BASE_Y + 34), str(b["name"]), 26, Color.WHITE if lv > 0 else Color(1, 1, 1, 0.85), true)
		_txt(d, Vector2(x, BASE_Y + 62), info, 23, Color("ffe08a") if lv > 0 else Color(1, 1, 1, 0.75), true)
	if k == 1:
		for s in smoke:
			d.draw_circle(s["p"] - d.position, float(s["r"]), Color(0.95, 0.95, 0.98, float(s["a"])))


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
	var tx := Art.tex("v_%s_%d" % [id, show_lv])
	var k := 1.0 if id != "torre" else 0.94
	d.draw_set_transform(Vector2(x, BASE_Y) + off, 0.0, s * k)
	d.draw_texture_rect(tx, Rect2(-130, -226, 260, 250), false)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if show_lv <= 0 or works.has(id):
		return
	var fl := 0.5 + 0.5 * sin(t * 7.0 + sin(t * 3.1) * 2.0)
	match id:
		"estalagem":
			for wx in [-60.0, 0.0, 60.0]:
				d.draw_circle(Vector2(x + wx, BASE_Y - 91), 22, Color(1, 0.85, 0.4, 0.1 + 0.05 * fl))
		"oficina":
			for q in 3:
				d.draw_circle(Vector2(x - 10, BASE_Y - 12), 22.0 + q * 14.0, Color(1, 0.55, 0.15, 0.1 + 0.08 * fl))
			for q in 4:
				var ph := fmod(t * 0.9 + q * 0.25, 1.0)
				d.draw_circle(Vector2(x - 24 + q * 10 + sin(t * 3 + q) * 4, BASE_Y - 16 - ph * 44.0), 2.6 * (1.0 - ph) + 0.6, Color(1, 0.75, 0.3, 1.0 - ph))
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
			var tp := Vector2(x, BASE_Y - (190 if show_lv == 1 else 158))
			for q in 4:
				d.draw_circle(tp, 14.0 + q * 11.0, Color(1, 0.65, 0.2, 0.12 + 0.06 * fl))
			d.draw_colored_polygon(PackedVector2Array([tp + Vector2(-11, 10), tp + Vector2(-8, -6), tp + Vector2(sin(t * 8.0) * 4.0, -24 - 6 * fl), tp + Vector2(8, -6), tp + Vector2(11, 10)]), Color("ff8a2a"))
			d.draw_colored_polygon(PackedVector2Array([tp + Vector2(-6, 10), tp + Vector2(sin(t * 9.0) * 2.0, -10 - 4 * fl), tp + Vector2(6, 10)]), Color("ffe08a"))


func _draw_folk(d: Node2D, f: Dictionary) -> void:
	var p := Vector2(float(f["x"]), BASE_Y + 22.0)
	var mv := float(f["mv"])
	var st := sin(t * 9.0 + float(f["ph"])) * 7.0 * mv
	d.draw_set_transform(p, 0.0, Vector2(1, 0.3))
	d.draw_circle(Vector2.ZERO, 17, Color(0, 0, 0, 0.25))
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for q in [-1.0, 1.0]:
		var a := p + Vector2(q * 5.0, -13)
		var b := p + Vector2(q * 5.0 + st * q, -1)
		d.draw_line(a, b, Color("3a2312"), 8.0)
		d.draw_line(a, b, Color("6b4a30"), 4.5)
	var bob := absf(st) * 0.28 + (0.0 if mv > 0.0 else sin(t * 2.0 + float(f["ph"])) * 1.0)
	var small := 0.82 if f["n"] == "nino" else 1.0
	d.draw_set_transform(p + Vector2(0, -8 - bob), 0.0, Vector2(float(f["dir"]) * small, small))
	d.draw_texture_rect(Art.tex("v_gente_" + str(f["n"])), Rect2(-26, -52, 52, 56), false)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_sheep(d: Node2D, s: Dictionary, q: int) -> void:
	var y := BASE_Y - 2.0 - (q % 2) * 12.0 - sin(float(s["hop"]) * PI) * 26.0
	var x := float(s["x"])
	var st := sin(t * 10.0 + float(s["ph"])) * 4.0 * float(s["mv"])
	for lx in [-11.0, -4.0, 8.0, 14.0]:
		d.draw_line(Vector2(x + lx, y - 10), Vector2(x + lx + (st if int(lx) % 2 == 0 else -st), y + 2), Color("3a2312"), 4.5)
	var graze := 0.0 if float(s["mv"]) > 0.0 else maxf(0.0, sin(t * 1.1 + q * 2.0)) * 0.12
	d.draw_set_transform(Vector2(x, y - 18), graze * float(s["dir"]), Vector2(float(s["dir"]), 1.0) * (1.05 if GameData.wool > 0 else 0.92))
	d.draw_texture_rect(Art.tex("v_ovelha"), Rect2(-30, -24, 64, 48), false)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _hill(d: Node2D, base_y: float, amp: float, freq: float, col: Color, ph: float, floor_y: float) -> void:
	var pts := PackedVector2Array([Vector2(0, floor_y)])
	for i in 31:
		var x := i * 30.0
		pts.append(Vector2(x, base_y + sin(x * freq + ph) * amp))
	pts.append(Vector2(900, floor_y))
	d.draw_colored_polygon(pts, col)


func _txt(d: Node2D, p: Vector2, s: String, fs: int, col: Color, outline: bool) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(p.x - w * 0.5, p.y)
	if outline:
		d.draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0, 0, 0, 0.75))
	d.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
