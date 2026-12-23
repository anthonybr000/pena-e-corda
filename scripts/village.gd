extends Node2D
## Vila de Pedravale: cena desenhada por código (as construções mudam ao serem restauradas)
## + painéis em abas: Construções, Oficina (receitas e consumíveis), Melhorias e Missões/Baús.
## Regras e dados em meta.gd; atributos em game_data.gd.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Meta = preload("res://scripts/meta.gd")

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
var chest_shake := 0.0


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
	_refresh(true)
	Sfx.play_music("calm")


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
			_res_item(Widgets.icon(0, 10, k), str(GameData.mat(k)), GameData.MATERIALS[k]["color"].lightened(0.3))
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


func _res_item(ic: Control, txt: String, col: Color) -> void:
	var h := UiKit.hbox(3, false)
	h.add_child(ic)
	h.add_child(UiKit.label(txt + " ", 18, col, 4))
	res_box.add_child(h)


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
	row.add_theme_constant_override("h_separation", 3)
	if stars > 0:
		var hs := UiKit.hbox(3, false)
		row.add_child(hs)
		hs.add_child(_star_icon(12))
		var ok_s := GameData.build_stars() >= stars
		hs.add_child(UiKit.label("%d/%d  " % [GameData.build_stars(), stars], 17, Color("cfe8c0") if ok_s else Color("ff8a7a"), 3))
	for k in cost:
		var have := GameData.coins if k == "coins" else GameData.mat(k)
		var ok := have >= int(cost[k])
		var hc := UiKit.hbox(3, false)
		row.add_child(hc)
		hc.add_child(Widgets.icon(4, 9) if k == "coins" else Widgets.icon(0, 9, k))
		var nm: String = "" if k == "coins" else " " + str(GameData.MATERIALS[k]["name"])
		var txt := "%d%s  " % [int(cost[k]), nm] if k == "coins" else "%d/%d%s  " % [have, int(cost[k]), nm]
		hc.add_child(UiKit.label(txt, 16, Color("cfe8c0") if ok else Color("ff8a7a"), 3))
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
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	h.add_child(UiKit.label(str(b["name"]), 24, UiKit.GOLD, 4))
	h.add_child(_spacer())
	var dots := ""
	for k in levels.size():
		dots += "●" if k < lv else "○"
	h.add_child(UiKit.label("Nível %d/%d %s" % [lv, levels.size(), dots], 16, Color(1, 1, 1, 0.7)))
	if lv > 0:
		var cur: Dictionary = levels[lv - 1]
		var have := UiKit.label("✔ " + str(cur["perk"]), 15, Color("9be3a0"))
		have.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		have.custom_minimum_size = Vector2(800, 0)
		v.add_child(have)
	if state == "max":
		v.add_child(UiKit.label("Totalmente restaurada!", 18, Color("9be3a0"), 3))
		return p
	var nl: Dictionary = levels[lv]
	var perk := UiKit.label(("Restaurar: " if lv == 0 else "Próximo: ") + str(nl["perk"]), 16, UiKit.CREAM)
	perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	perk.custom_minimum_size = Vector2(800, 0)
	v.add_child(perk)
	if state == "locked":
		v.add_child(UiKit.label("Chegue à fase %d para liberar esta obra." % int(nl["req"]), 16, Color("ffb39a"), 3))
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
	if not Meta.build(id):
		Sfx.play("nope")
		return
	Sfx.play("upgrade")
	Sfx.play("fanfare", 1.0, -4.0)
	var b := Meta.building(id)
	var c := _spot(id) + Vector2(0, -80)
	fx.ring(c, UiKit.GOLD, 220, 12, 0.6)
	fx.burst(c, Color("ffe08a"), 40, 480, 12, 0.9)
	fx.sparkles(c, Color(1, 0.95, 0.7), 30, 140)
	fx.text(c + Vector2(0, -120), "Restaurada!" if GameData.bld(id) == 1 else "Ampliada!", UiKit.GOLD, 40, 1.4)
	selected = id
	_refresh()


# ======================= aba: oficina =======================

func _build_oficina(first: bool) -> void:
	var g := _grid(1)
	var i := 0
	for r in Meta.RECIPES:
		var card := _recipe_card(r)
		g.add_child(card)
		if first:
			UiKit.pop_in(card, i * 0.03)
		i += 1


func _recipe_card(r: Dictionary) -> Control:
	var out: String = r["out"]
	var m: Dictionary = GameData.MATERIALS[out]
	var is_booster := str(m["cat"]) == "booster"
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(Widgets.icon(0, 18, out))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	top.add_child(UiKit.label(str(m["name"]), 21, m["color"].lightened(0.35), 4))
	top.add_child(UiKit.label("   tem %d" % GameData.mat(out), 16, Color(1, 1, 1, 0.65)))
	if is_booster:
		var d := UiKit.label("Consumível · " + str(m["desc"]), 14, Color("bfe9a0"))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(500, 0)
		v.add_child(d)
	if not Meta.recipe_open(r):
		v.add_child(UiKit.label(Meta.need_text(r), 15, Color("ffb39a")))
		return p
	v.add_child(_cost_row(r["in"]))
	var ok := Meta.can_craft(r)
	var btn := UiKit.button("Fazer", Vector2(150, 60), ok, 21)
	btn.disabled = not ok
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_do_craft.bind(out, p))
	h.add_child(btn)
	return p


func _do_craft(out: String, card: Control) -> void:
	if not Meta.craft(out):
		Sfx.play("nope")
		return
	Sfx.play("upgrade", 1.2)
	var c := card.get_global_rect().get_center()
	fx.ring(c, GameData.MATERIALS[out]["color"], 160, 8, 0.4)
	fx.sparkles(c, Color(1, 0.95, 0.7), 14, 120)
	fx.text(c + Vector2(0, -40), "+1 " + str(GameData.MATERIALS[out]["name"]), GameData.MATERIALS[out]["color"].lightened(0.4), 30, 1.0)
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
	chest_ctrl.custom_minimum_size = Vector2(150, 120)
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
	civ.add_child(UiKit.wrap(UiKit.label("Baú %d: %s" % [k + 1, Meta.cost_text(Meta.chest_content(k))], 15, UiKit.CREAM), 610.0))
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
	v.add_child(UiKit.wrap(UiKit.label("Recompensa: " + Meta.cost_text(d["rew"]), 15, Color("cfe8c0")), 560.0))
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


func _claim(i: int, row: Control) -> void:
	var rew := Meta.claim_quest(i)
	if rew.is_empty():
		Sfx.play("nope")
		return
	Sfx.play("fanfare", 1.1, -2.0)
	var c := row.get_global_rect().get_center()
	fx.burst(c, Color("9be3a0"), 24, 380, 10, 0.7)
	fx.text(c + Vector2(0, -30), Meta.cost_text(rew), Color("cfe8c0"), 28, 1.4)
	_refresh()


func _open_chest() -> void:
	if Meta.chests_ready() <= 0 or chest_ctrl == null:
		return
	# antecipação: o baú treme 3 vezes, cada vez mais forte
	for i in 3:
		chest_shake = 0.35 + 0.3 * i
		Sfx.play("click", 0.8 + 0.15 * i, -2.0)
		await get_tree().create_timer(0.28).timeout
	chest_shake = 0.0
	var c := chest_ctrl.get_global_rect().get_center()
	var got := Meta.open_chest()
	Sfx.play("win", 1.1, -4.0)
	fx.glow_flash(c, Color("ffe08a"), 260, 0.4)
	fx.ring(c, Color.WHITE, 240, 14, 0.5)
	fx.burst(c, UiKit.GOLD, 50, 560, 12, 1.0)
	var i := 0
	for k in got:
		var txt := "+%d %s" % [int(got[k]), "moedas" if k == "coins" else str(GameData.MATERIALS[k]["name"])]
		var col: Color = UiKit.GOLD if k == "coins" else GameData.MATERIALS[k]["color"].lightened(0.35)
		var ang := -PI / 2.0 + (i - (got.size() - 1) * 0.5) * 0.55
		fx.text(c + Vector2(cos(ang), sin(ang)) * 70, txt, col, 28, 1.8, Vector2(cos(ang), sin(ang)) * 90, 0.8)
		i += 1
	_refresh()


func _draw_chest() -> void:
	var ci := chest_ctrl
	var c := ci.size * 0.5 + Vector2(0, 8)
	var has_chest := Meta.chests_ready() > 0
	var wob := 0.0
	if chest_shake > 0.0:
		wob = sin(t * 60.0) * 0.12 * chest_shake
	elif has_chest:
		wob = sin(t * 5.0) * 0.04
	ci.draw_set_transform(c, wob, Vector2.ONE)
	if has_chest:
		ci.draw_circle(Vector2(0, -6), 64 + 4 * sin(t * 4.0), Color(1, 0.85, 0.3, 0.18))
	ci.draw_rect(Rect2(-56, -6, 112, 52), Color("6b4423"))
	ci.draw_rect(Rect2(-56, -6, 112, 52), Color("3a2412"), false, 3.0)
	var lid := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		lid.append(Vector2(cos(a) * 56, -6 + sin(a) * 30))
	ci.draw_colored_polygon(lid, Color("8a5a30"))
	ci.draw_rect(Rect2(-60, -10, 120, 8), Color("c9a54a"))
	for x in [-36.0, 36.0]:
		ci.draw_rect(Rect2(x - 5, -36, 10, 82), Color("c9a54a"))
	ci.draw_rect(Rect2(-10, -2, 20, 22), Color("f2c94c"))
	ci.draw_circle(Vector2(0, 8), 4, Color("3a2412"))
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
	# fumaça das chaminés
	for s in smoke:
		s["p"] += Vector2(8, -26) * delta
		s["a"] -= delta * 0.35
		s["r"] += delta * 5.0
	smoke = smoke.filter(_alive)
	if int(t * 10.0) != int((t - delta) * 10.0):
		for b in Meta.BUILDINGS:
			var lv := GameData.bld(b["id"])
			if lv > 0 and (b["id"] == "estalagem" or b["id"] == "oficina") and randf() < 0.5:
				var off := Vector2(34, -150) if b["id"] == "estalagem" else Vector2(-40, -128)
				smoke.append({"p": _spot(b["id"]) + off, "a": 0.5, "r": 6.0})
	for rn in rows:
		rn.queue_redraw()
	scene.queue_redraw()
	if chest_ctrl and is_instance_valid(chest_ctrl):
		chest_ctrl.queue_redraw()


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
		if hover < 0:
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
	for i in 3:
		var cx := fmod(120.0 + i * 380.0 + t * (8.0 + i * 2.0), 1100.0) - 100.0
		for k in 3:
			d.draw_circle(Vector2(cx + k * 26, HEAD_H + 44.0 + (i % 2) * 30.0 - (k % 2) * 10), 22 - (k % 2) * 4, Color(1, 1, 1, 0.75))
	_hill(d, hz - 62, 20, 0.008, Color("7fb36a"), 0.0, hz + 10)
	_hill(d, hz - 20, 14, 0.011, Color("5f9a50"), 2.0, hz + 10)
	d.draw_rect(Rect2(0, hz, 900, SCENE_H - hz), Color("4e8a44"))
	for k in 2:
		var y: float = row_y[k] + 26.0
		d.draw_polyline(PackedVector2Array([Vector2(0, y), Vector2(230, y - 8), Vector2(450, y + 6), Vector2(680, y - 6), Vector2(900, y + 4)]), Color("b8955a") if k == 1 else Color("a08850"), 16, true)
	# cabeçalho e fundo dos painéis
	d.draw_rect(Rect2(0, 0, 900, HEAD_H), Color(0.05, 0.09, 0.07, 0.94))
	d.draw_rect(Rect2(0, HEAD_H - 4, 900, 4), Color("c9a54a"))
	d.draw_rect(Rect2(0, SCENE_H, 900, Lay.h() - SCENE_H), Color("14211a"))
	d.draw_rect(Rect2(0, SCENE_H, 900, 3), Color("c9a54a"))


## Uma fileira de construções. O nó da fileira já está posicionado: aqui o chão é BASE_Y.
func _draw_row(k: int) -> void:
	var d: Node2D = rows[k]
	for i in Meta.BUILDINGS.size():
		var b: Dictionary = Meta.BUILDINGS[i]
		if int(SPOT[b["id"]][0]) != k:
			continue
		var x := float(SPOT[b["id"]][1])
		var lv := GameData.bld(b["id"])
		var st := Meta.build_state(b)
		if b["id"] == selected:
			d.draw_circle(Vector2(x, BASE_Y - 60), 120, Color(1, 0.95, 0.6, 0.16))
		match str(b["id"]):
			"estalagem": _draw_inn(d, x, lv)
			"oficina": _draw_workshop(d, x, lv)
			"horta": _draw_garden(d, x, lv)
			"curral": _draw_pen(d, x, lv)
			"campo": _draw_range(d, x, lv)
			"torre":
				# a torre é alta: um pouco menor para não entrar no cabeçalho
				d.draw_set_transform(Vector2(x, BASE_Y) * 0.2, 0.0, Vector2(0.8, 0.8))
				_draw_tower(d, x, lv)
				d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if st == "ok":
			var by := BASE_Y - (150 if k == 0 else 112) - absf(sin(t * 4.0 + i)) * 10
			d.draw_circle(Vector2(x, by), 25, Color("2a1d0a"))
			d.draw_circle(Vector2(x, by), 21, UiKit.GOLD)
			_txt(d, Vector2(x, by + 11), "!", 32, Color("2a1d0a"), false)
		var info := "Nível %d" % lv if lv > 0 else ("ruína" if st != "locked" else "na fase %d" % int(Meta.next_level(b).get("req", 0)))
		_txt(d, Vector2(x, BASE_Y + 34), str(b["name"]), 26, Color.WHITE if lv > 0 else Color(1, 1, 1, 0.85), true)
		_txt(d, Vector2(x, BASE_Y + 62), info, 23, Color("ffe08a") if lv > 0 else Color(1, 1, 1, 0.7), true)
	if k == 1:
		for s in smoke:
			d.draw_circle(s["p"] - d.position, float(s["r"]), Color(0.92, 0.92, 0.95, float(s["a"])))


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
		d.draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.75))
	d.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _q(d: Node2D, pts: Array, col: Color) -> void:
	var pa := PackedVector2Array(pts)
	d.draw_colored_polygon(pa, col)


func _shadow(d: Node2D, x: float, w: float) -> void:
	_q(d, [Vector2(x - w, BASE_Y + 4), Vector2(x + w, BASE_Y + 4), Vector2(x + w * 0.9, BASE_Y + 12), Vector2(x - w * 0.9, BASE_Y + 12)], Color(0, 0, 0, 0.2))


## Parede de pedra; ruined = metade da altura com borda quebrada.
func _wall(d: Node2D, r: Rect2, ruined: bool) -> void:
	var stone := Color("b9b2a3") if not ruined else Color("8d877c")
	if ruined:
		var top := r.position.y + r.size.y * 0.45
		var pts := [Vector2(r.position.x, r.end.y), Vector2(r.position.x, top + 10)]
		var n := 6
		for k in range(1, n):
			pts.append(Vector2(r.position.x + r.size.x * k / n, top + (18.0 if k % 2 == 0 else -4.0)))
		pts.append(Vector2(r.end.x, top + 26))
		pts.append(Vector2(r.end.x, r.end.y))
		_q(d, pts, stone)
		# pedras caídas e musgo
		d.draw_circle(Vector2(r.end.x + 12, r.end.y - 4), 7, stone.darkened(0.2))
		d.draw_circle(Vector2(r.position.x - 8, r.end.y - 3), 5, stone.darkened(0.2))
		d.draw_circle(Vector2(r.position.x + 10, top + 14), 6, Color("5e8a3e"))
		return
	d.draw_rect(r, stone)
	for row in int(r.size.y / 14.0):
		var y := r.position.y + 14.0 * (row + 1)
		d.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), stone.darkened(0.15), 1.0)
	d.draw_rect(r, stone.darkened(0.4), false, 2.0)


func _roof(d: Node2D, x: float, y: float, w: float, h: float, col: Color) -> void:
	_q(d, [Vector2(x - w, y), Vector2(x + w, y), Vector2(x, y - h)], col)
	d.draw_line(Vector2(x - w, y), Vector2(x, y - h), col.darkened(0.3), 3.0, true)
	d.draw_line(Vector2(x + w, y), Vector2(x, y - h), col.darkened(0.3), 3.0, true)


func _window(d: Node2D, p: Vector2, lit: bool) -> void:
	var glow := 0.85 + 0.15 * sin(t * 3.0 + p.x)
	d.draw_rect(Rect2(p, Vector2(18, 16)), Color(1, 0.86, 0.45, glow) if lit else Color("3a3328"))
	d.draw_line(p + Vector2(9, 0), p + Vector2(9, 16), Color("5a3a26"), 2.0)


func _beams(d: Node2D, x: float, y: float, w: float) -> void:
	# andaime/vigas soltas de uma ruína
	d.draw_line(Vector2(x - w, y), Vector2(x + w * 0.3, y - 60), Color("6b4423"), 5.0)
	d.draw_line(Vector2(x + w * 0.6, y), Vector2(x - w * 0.1, y - 48), Color("5a3a1e"), 4.0)


func _draw_inn(d: Node2D, x: float, lv: int) -> void:
	_shadow(d, x, 90)
	var r := Rect2(x - 80, BASE_Y - 110, 160, 110)
	if lv == 0:
		_wall(d, r, true)
		_beams(d, x, BASE_Y - 40, 70)
		return
	_wall(d, r, false)
	_roof(d, x, BASE_Y - 108, 98, 64, Color("d8b35a") if lv == 1 else Color("9b4a34"))
	d.draw_rect(Rect2(x + 24, BASE_Y - 176, 20, 40), Color("8d877c"))
	d.draw_rect(Rect2(x - 14, BASE_Y - 48, 28, 48), Color("5a3a26"))
	_window(d, Vector2(x - 60, BASE_Y - 92), true)
	_window(d, Vector2(x + 40, BASE_Y - 92), true)
	_window(d, Vector2(x - 60, BASE_Y - 44), true)
	# placa com caneca
	d.draw_line(Vector2(x + 80, BASE_Y - 70), Vector2(x + 112, BASE_Y - 70), Color("5a3a26"), 3.0)
	var sw := sin(t * 2.0) * 3.0
	d.draw_rect(Rect2(x + 94 + sw, BASE_Y - 66, 30, 22), Color("c9a054"))
	d.draw_rect(Rect2(x + 102 + sw, BASE_Y - 62, 12, 14), Color("f5ecd7"))
	if lv >= 2:
		# varanda e flores
		for k in 5:
			d.draw_circle(Vector2(x - 70 + k * 12, BASE_Y - 2), 5, [Color("e5484d"), Color("f2c037"), Color("a56ef0")][k % 3])
		d.draw_rect(Rect2(x - 100, BASE_Y - 30, 20, 30), Color("8a5a34"))


func _draw_workshop(d: Node2D, x: float, lv: int) -> void:
	_shadow(d, x, 100)
	var r := Rect2(x - 90, BASE_Y - 92, 180, 92)
	if lv == 0:
		_wall(d, r, true)
		_beams(d, x - 20, BASE_Y - 30, 80)
		d.draw_rect(Rect2(x + 30, BASE_Y - 20, 30, 20), Color("4a4a48"))
		return
	_wall(d, r, false)
	_roof(d, x, BASE_Y - 90, 108, 56, Color("6b4423"))
	d.draw_rect(Rect2(x - 50, BASE_Y - 140, 18, 40), Color("8d877c"))
	d.draw_rect(Rect2(x - 26, BASE_Y - 62, 52, 62), Color("4a3020"))
	d.draw_arc(Vector2(x, BASE_Y - 62), 26, PI, TAU, 16, Color("4a3020"), 6.0)
	# brasa da forja
	var g := 0.6 + 0.4 * sin(t * 6.0)
	d.draw_circle(Vector2(x, BASE_Y - 16), 10, Color(1, 0.5, 0.15, g))
	_window(d, Vector2(x + 48, BASE_Y - 70), true)
	# arcos pendurados
	for k in mini(lv, 3):
		var ax := x - 76 + k * 14
		d.draw_arc(Vector2(ax, BASE_Y - 50), 18, -PI / 2.0 - 0.9, -PI / 2.0 + 0.9, 10, Color("8a5a30"), 3.0)
	if lv >= 2:
		d.draw_rect(Rect2(x + 96, BASE_Y - 34, 34, 34), Color("a8794a"))
		d.draw_circle(Vector2(x + 113, BASE_Y - 17), 11, Color("c8a064"))
	if lv >= 3:
		var fl := sin(t * 3.0) * 6.0
		d.draw_line(Vector2(x, BASE_Y - 146), Vector2(x, BASE_Y - 196), Color("5a3a26"), 3.0)
		_q(d, [Vector2(x, BASE_Y - 196), Vector2(x + 40, BASE_Y - 186 + fl), Vector2(x, BASE_Y - 174)], Color("2f5a3a"))


func _draw_garden(d: Node2D, x: float, lv: int) -> void:
	_shadow(d, x, 100)
	_q(d, [Vector2(x - 100, BASE_Y), Vector2(x + 100, BASE_Y), Vector2(x + 84, BASE_Y - 46), Vector2(x - 84, BASE_Y - 46)], Color("7a5230"))
	for row in 3:
		var y := BASE_Y - 8 - row * 15
		d.draw_line(Vector2(x - 92 + row * 6, y), Vector2(x + 92 - row * 6, y), Color("5a3a1e"), 3.0)
		for k in 7:
			var px := x - 78 + k * 26 + row * 3
			if lv == 0:
				if (k + row) % 3 == 0:
					d.draw_line(Vector2(px, y), Vector2(px + 4, y - 10), Color("8a8a40"), 2.0)
			else:
				var sway := sin(t * 2.0 + k + row) * 2.0
				d.draw_circle(Vector2(px + sway, y - 7), 7, Color("4fa64a"))
				if lv >= 2 and (k + row) % 2 == 0:
					d.draw_circle(Vector2(px + sway, y - 9), 4, [Color("e5484d"), Color("f2a03a"), Color("f2c037")][(k + row) % 3])
	# cerca
	for k in 9:
		var fx2 := x - 104 + k * 26
		var broken := lv == 0 and k % 3 == 1
		d.draw_line(Vector2(fx2, BASE_Y + 2), Vector2(fx2 + (12.0 if broken else 0.0), BASE_Y - (14.0 if broken else 28.0)), Color("8a5a34"), 4.0)
	if lv > 0:
		d.draw_line(Vector2(x - 104, BASE_Y - 20), Vector2(x + 104, BASE_Y - 20), Color("8a5a34"), 3.0)
		# espantalho
		d.draw_line(Vector2(x + 70, BASE_Y - 40), Vector2(x + 70, BASE_Y - 110), Color("6b4423"), 4.0)
		d.draw_line(Vector2(x + 46, BASE_Y - 90), Vector2(x + 94, BASE_Y - 90), Color("6b4423"), 4.0)
		d.draw_circle(Vector2(x + 70, BASE_Y - 116), 12, Color("d8b35a"))
		_q(d, [Vector2(x + 52, BASE_Y - 122), Vector2(x + 88, BASE_Y - 122), Vector2(x + 70, BASE_Y - 142)], Color("c9a054"))
	else:
		d.draw_line(Vector2(x + 50, BASE_Y - 30), Vector2(x + 90, BASE_Y - 60), Color("6b4423"), 4.0)


func _draw_pen(d: Node2D, x: float, lv: int) -> void:
	_shadow(d, x, 100)
	# celeiro
	var r := Rect2(x - 40, BASE_Y - 96, 100, 96)
	if lv == 0:
		_q(d, [Vector2(x - 40, BASE_Y), Vector2(x - 40, BASE_Y - 50), Vector2(x + 10, BASE_Y - 70), Vector2(x + 60, BASE_Y - 40), Vector2(x + 60, BASE_Y)], Color("7a3a2a"))
		_beams(d, x + 20, BASE_Y - 20, 50)
	else:
		d.draw_rect(r, Color("a84a34"))
		_roof(d, x + 10, BASE_Y - 94, 62, 44, Color("5a3a26"))
		d.draw_rect(Rect2(x - 6, BASE_Y - 56, 32, 56), Color("e8dcc0"))
		d.draw_line(Vector2(x - 6, BASE_Y - 56), Vector2(x + 26, BASE_Y), Color("a84a34"), 3.0)
		d.draw_line(Vector2(x + 26, BASE_Y - 56), Vector2(x - 6, BASE_Y), Color("a84a34"), 3.0)
	# cerca
	for k in 8:
		var px := x - 104 + k * 30
		var broken := lv == 0 and k % 2 == 1
		if not broken:
			d.draw_line(Vector2(px, BASE_Y + 4), Vector2(px, BASE_Y - 26), Color("c9a27e"), 4.0)
	if lv > 0:
		d.draw_line(Vector2(x - 104, BASE_Y - 18), Vector2(x + 106, BASE_Y - 18), Color("c9a27e"), 3.0)
		d.draw_line(Vector2(x - 104, BASE_Y - 6), Vector2(x + 106, BASE_Y - 6), Color("c9a27e"), 3.0)
		# ovelhas (Dona Lã, Neve, Bolinha...)
		var n := 2 if lv == 1 else 4
		for k in n:
			var sx := x - 80 + fmod(k * 47.0 + t * (6.0 + k * 2.0), 70.0) + (k % 2) * 10
			var sy := BASE_Y - 14 + (k % 2) * 6
			_sheep(d, Vector2(sx, sy), 1.0 if k > 0 else 1.15)
	else:
		d.draw_line(Vector2(x - 104, BASE_Y - 18), Vector2(x - 20, BASE_Y - 4), Color("c9a27e"), 3.0)


func _sheep(d: Node2D, p: Vector2, s: float) -> void:
	for k in 4:
		d.draw_circle(p + Vector2(-8 + k * 6, -6 - (k % 2) * 3) * s, 7 * s, Color("f4f1e6"))
	d.draw_circle(p + Vector2(14, -6) * s, 5 * s, Color("3a3328"))
	d.draw_line(p + Vector2(-6, 0) * s, p + Vector2(-6, 6) * s, Color("3a3328"), 2.0)
	d.draw_line(p + Vector2(6, 0) * s, p + Vector2(6, 6) * s, Color("3a3328"), 2.0)


func _draw_range(d: Node2D, x: float, lv: int) -> void:
	_shadow(d, x, 100)
	var n := 1 if lv <= 1 else (2 if lv == 2 else 3)
	if lv == 0:
		# postes caídos e palha espalhada
		d.draw_line(Vector2(x - 60, BASE_Y), Vector2(x - 10, BASE_Y - 24), Color("6b4423"), 6.0)
		d.draw_line(Vector2(x + 20, BASE_Y), Vector2(x + 70, BASE_Y - 8), Color("6b4423"), 6.0)
		d.draw_circle(Vector2(x + 40, BASE_Y - 10), 16, Color("b8955a"))
		d.draw_circle(Vector2(x - 30, BASE_Y - 6), 10, Color("b8955a"))
		return
	for k in n:
		var tx := x - 60 + k * 60.0 if n > 1 else x
		var sw := sin(t * 1.6 + k) * 0.08 if lv >= 2 else 0.0
		d.draw_line(Vector2(tx, BASE_Y), Vector2(tx, BASE_Y - 60), Color("6b4423"), 5.0)
		d.draw_set_transform(Vector2(tx, BASE_Y - 80), sw, Vector2.ONE)
		d.draw_circle(Vector2.ZERO, 24, Color("d8b35a"))
		d.draw_circle(Vector2.ZERO, 18, Color("f5ecd7"))
		d.draw_circle(Vector2.ZERO, 12, Color("e5484d"))
		d.draw_circle(Vector2.ZERO, 5, Color("f2c037"))
		d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# fardo de palha e flechas no chão
	d.draw_rect(Rect2(x + 60, BASE_Y - 24, 40, 24), Color("d8b35a"))
	d.draw_line(Vector2(x + 72, BASE_Y - 24), Vector2(x + 86, BASE_Y - 44), Color("e5484d"), 2.0)
	if lv >= 3:
		for k in 3:
			var fl := sin(t * 3.0 + k) * 5.0
			var bx := x - 90 + k * 90
			d.draw_line(Vector2(bx, BASE_Y), Vector2(bx, BASE_Y - 130), Color("5a3a26"), 3.0)
			_q(d, [Vector2(bx, BASE_Y - 130), Vector2(bx + 30, BASE_Y - 122 + fl), Vector2(bx, BASE_Y - 110)], Color("2f5a3a"))


func _draw_tower(d: Node2D, x: float, lv: int) -> void:
	_shadow(d, x, 80)
	# morrinho
	_q(d, [Vector2(x - 120, BASE_Y + 6), Vector2(x - 60, BASE_Y - 22), Vector2(x + 60, BASE_Y - 22), Vector2(x + 120, BASE_Y + 6)], Color("5f9a50"))
	var top := BASE_Y - 230.0
	if lv == 0:
		_q(d, [Vector2(x - 44, BASE_Y - 20), Vector2(x - 40, top + 90), Vector2(x - 18, top + 70), Vector2(x - 2, top + 100), Vector2(x + 22, top + 80), Vector2(x + 40, top + 120), Vector2(x + 44, BASE_Y - 20)], Color("8d877c"))
		d.draw_rect(Rect2(x - 10, BASE_Y - 70, 20, 50), Color("3a3328"))
		for k in 4:
			d.draw_circle(Vector2(x - 30 + k * 18, top + 112 + (k % 2) * 30), 8, Color("5e8a3e"))
		# a pena quebrada de Oren nas pedras
		d.draw_line(Vector2(x + 26, top + 96), Vector2(x + 40, top + 84), Color("c9ccd2"), 3.0)
		return
	d.draw_rect(Rect2(x - 40, top + 40, 80, BASE_Y - 20 - top - 40), Color("b9b2a3"))
	for row in 9:
		d.draw_line(Vector2(x - 40, top + 60 + row * 18), Vector2(x + 40, top + 60 + row * 18), Color("9a9384"), 1.0)
	for k in 4:
		d.draw_rect(Rect2(x - 48 + k * 26, top + 22, 18, 22), Color("b9b2a3"))
	d.draw_rect(Rect2(x - 50, top + 38, 100, 8), Color("8d877c"))
	d.draw_rect(Rect2(x - 10, BASE_Y - 70, 20, 50), Color("5a3a26"))
	_window(d, Vector2(x - 9, top + 80), true)
	# farol dos Vigias
	var g := 0.6 + 0.4 * sin(t * 5.0)
	d.draw_circle(Vector2(x, top + 14), 30, Color(1, 0.7, 0.25, 0.18 * g))
	d.draw_circle(Vector2(x, top + 14), 10 + 3 * g, Color(1, 0.65, 0.2, 0.9))
	d.draw_circle(Vector2(x, top + 12), 5, Color(1, 0.95, 0.6))
	if lv >= 2:
		var fl := sin(t * 3.0) * 6.0
		d.draw_line(Vector2(x + 36, top + 22), Vector2(x + 36, top - 30), Color("5a3a26"), 3.0)
		_q(d, [Vector2(x + 36, top - 30), Vector2(x + 82, top - 20 + fl), Vector2(x + 36, top - 6)], Color("2f5a3a"))
		d.draw_line(Vector2(x + 52, top - 20 + fl * 0.6), Vector2(x + 66, top - 14 + fl * 0.8), Color("c9ccd2"), 3.0)
