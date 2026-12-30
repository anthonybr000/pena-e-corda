extends "res://scripts/village.gd"
## Alcor, a segunda cidade: treinadores (peças do nível 5 ao 10), a curandeira Malva (o lobo) e a Forja
## de Brígida (arcos e capas). Usa a mesma tela da Vila; a Vila continua com tudo o que tinha.

signal despertou            # Arch acabou de aprender o Despertar (depois do efeito)

const ABAS := [["treino", "Treinadores", "c_quartel"], ["cura", "Curandeira", "c_cura"], ["forja", "Forja", "c_forja"], ["arvore", "Árvore", "retrato_oren"]]
const PREDIOS := {"treino": ["c_quartel", 158.0, "Quartel"], "cura": ["c_cura", 450.0, "Casa da Malva"], "forja": ["c_forja", 742.0, "Forja de Brígida"]}

var pet_actor: Node2D


func _init() -> void:
	tab = "treino"


func _titulo() -> String:
	return "Alcor"


func _vizinho() -> Array:
	return ["Bairro", func(): main.goto_village(), Meta.village_alert() != ""] if GameData.bairro() else []


func _teto() -> int:
	return GameData.upg_cap()


func _abas() -> Array:
	return ABAS


func _tab_open(id: String) -> bool:
	match id:
		"forja":
			return Unlocks.has("forja")
		"arvore":
			return GameData.tree_open()
	return true


func _tab_badge(id: String) -> int:
	var c := 0
	match id:
		"treino":
			for u in GameData.UPGRADES:
				if GameData.upg(u.id) < _teto() and GameData.can_afford(GameData.upgrade_cost(u)):
					c += 1
		"cura":
			var d := GameData.pet_next()
			c = 1 if not d.is_empty() and GameData.unlocked >= int(d.get("req", 0)) and GameData.can_afford(d["cost"]) else 0
		"forja":
			for g in GameData.GEAR:
				if not GameData.gear.has(g["id"]) and GameData.can_afford(g["cost"]) and GameData.unlocked >= int(g.get("req", 0)):
					c += 1
		"arvore":
			if GameData.tree_free() > 0:
				for el in GameData.TREE_ORDER:
					if GameData.tree_rank(el) < GameData.TREE_MAX and GameData.can_afford(GameData.tree_cost(el)):
						c = 1
			if GameData.awake_free() > 0:
				c = 1
	return c


func _build_top() -> void:
	super()
	# uma rua só, com o castelo ao fundo
	row_y = [HEAD_H + 336.0, HEAD_H + 336.0]
	SCENE_H = row_y[0] + 92.0
	for k in 2:
		rows[k].position = Vector2(0, row_y[k] - BASE_Y)


func _build_tab(first: bool) -> void:
	match tab:
		"treino":
			content.add_child(_fala("retrato_iris", "Capitã Íris", "Na minha guarda, ninguém para no nível 7. Traga ferro e disposição."))
			_build_equip(first)
			if Unlocks.has("poder"):
				content.add_child(_poderes())
		"cura":
			_build_cura(first)
			if GameData.postura_ativa() != "":
				_build_posturas()
		"forja": _build_forja(first)
		"arvore":
			_build_arvore(first)
			_ensina_arvore.call_deferred()


## Quem atende no prédio: retrato e uma frase.
func _fala(img: String, nome: String, texto: String) -> Control:
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	h.add_child(Art.rect(img, Vector2(118, 118)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.label(nome, 22, UiKit.GOLD, 4))
	v.add_child(UiKit.wrap(UiKit.label(texto, 18, UiKit.CREAM, 3), 660.0))
	return p


func _poderes() -> Control:
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiKit.label("Poder do arco", 24, UiKit.GOLD, 4))
	for id: String in GameData.powers_open():
		var d: Dictionary = GameData.POWERS[id]
		var on := GameData.power_id() == id
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		v.add_child(h)
		h.add_child(Art.rect("eq_arco" if id == "mira" else str(d["icon"]), Vector2(86, 86)))
		var t2 := VBoxContainer.new()
		t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t2)
		t2.add_child(UiKit.label(str(d["name"]), 21, UiKit.CREAM, 4))
		t2.add_child(UiKit.wrap(UiKit.label(str(d["desc"]), 16, Color(1, 1, 1, 0.75), 3), 480.0))
		var b := UiKit.button("Em uso" if on else "Usar", Vector2(180, 60), not on, 20)
		b.disabled = on
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			GameData.power = id
			GameData.save_game()
			_refresh())
		h.add_child(b)
	return p


# ======================= curandeira =======================

func _build_cura(first: bool) -> void:
	var lv := GameData.pet
	var falas := ["A pata dele ainda está gelada. Com as ervas-lua e o mel, eu resolvo.", "Olha esse rabo! Quando ele crescer, traga mais coisas da lista.", "Este já caça sozinho. Falta pouco para virar um Guardião.", "Nunca vi um lobo assim. E ele ainda não parou de crescer.", "Ele ouve o que a gente não ouve. A caverna ensinou isso a ele.", "Este é o lobo mais forte que já passou por esta porta. Cuide bem dele."]
	content.add_child(_fala("retrato_malva", "Malva", falas[lv]))
	var p := UiKit.panel(Vector2(CARD_W, 0))
	content.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	# o lobo como ele está hoje
	var quadro := Control.new()
	quadro.custom_minimum_size = Vector2(300, 230)
	quadro.clip_contents = true
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(quadro)
	var atual: Dictionary = GameData.PET[maxi(0, lv - 1)]
	pet_actor = Actor.new()
	pet_actor.look = atual["look"]
	pet_actor.position = Vector2(150, 206)
	pet_actor.scale = Vector2(1.25, 1.25) * float(atual["scale"])
	pet_actor.mood = -1.0 if lv == 0 else 1.0
	if lv == 0:
		pet_actor.modulate = Color(0.78, 0.9, 1.1)
		pet_actor.frost = 0.9
	quadro.add_child(pet_actor)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(info)
	info.add_child(UiKit.label("Filhote ferido" if lv == 0 else str(atual["name"]), 28, UiKit.GOLD, 5))
	info.add_child(UiKit.wrap(UiKit.label("A geada tomou a pata. Curado, ele luta ao seu lado em todas as fases." if lv == 0 else str(atual["desc"]), 18, UiKit.CREAM, 3), 500.0))
	if lv > 0:
		info.add_child(UiKit.wrap(UiKit.label("Ele luta em todas as fases. Junte Patas e toque no botão dele para morder.", 16, Color("bfe9a0"), 3), 500.0))
	var nx := GameData.pet_next()
	if nx.is_empty():
		v.add_child(UiKit.label("O lobo chegou ao último estágio!", 20, Color("9be3a0"), 3))
	else:
		if lv > 0:
			v.add_child(UiKit.wrap(UiKit.label(tr("Próximo: %s") % tr(str(nx["name"])) + ". " + tr(str(nx["desc"])), 18, Color("9be3a0"), 3), 800.0))
		var row := HBoxContainer.new()
		v.add_child(row)
		row.add_child(_cost_row(nx["cost"]))
		var req := int(nx.get("req", 0))
		var ok := GameData.can_afford(nx["cost"]) and GameData.unlocked >= req
		if GameData.unlocked < req:
			v.add_child(UiKit.wrap(UiKit.label(tr("A Malva só consegue seguir depois da fase %d.") % (req - 1), 18, Color("ffcfa8"), 3), 800.0))
		var b := UiKit.button("Curar" if lv == 0 else "Evoluir", Vector2(230, 72), ok, 25)
		b.disabled = not ok
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_do_pet)
		row.add_child(b)
		v.add_child(UiKit.wrap(UiKit.label("Toque num item para ver quais fases o dão. Os da Malva caem sempre, com qualquer número de estrelas.", 15, Color(1, 1, 1, 0.65), 3), 800.0))
	if first:
		UiKit.pop_in(p)


func _do_pet() -> void:
	var antes := GameData.pet
	if busy or not GameData.pet_up():
		Sfx.play("nope")
		return
	busy = true
	var c := scroller.get_global_rect().position + Vector2(170, 260)
	Sfx.play("heal")
	Sfx.play("upgrade")
	fx.converge(c, Color("bcd8ff"), 30, 260, 0.6, 9.0)
	if not GameData.args.has("qa"):
		await get_tree().create_timer(0.6).timeout
	fx.ring(c, Color("cfe2ff"), 260, 14, 0.6)
	fx.sparkles(c, Color(1, 0.95, 0.7), 34, 200)
	Sfx.play("roar", 1.7 - 0.3 * antes, -3.0)
	Sfx.play("fanfare")
	busy = false
	_refresh()
	if pet_actor:
		pet_actor.celebrate()
	var d: Dictionary = GameData.PET[GameData.pet - 1]
	var quem := Control.new()
	quem.custom_minimum_size = Vector2(420, 290)
	quem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a = Actor.new()
	a.look = d["look"]
	a.position = Vector2(210, 262)
	a.scale = Vector2(1.55, 1.55) * float(d["scale"])
	a.mood = 1.0
	quem.add_child(a)
	Guide.open(self, [{"title": "Ele está curado!" if antes == 0 else str(d["name"]) + "!", "art": quem, "text": str(d["desc"]) + "", "ok": "Bom garoto!"}])


# ======================= forja =======================

func _build_forja(first: bool) -> void:
	content.add_child(_fala("retrato_brigida", "Brígida", "Arco bom não é o mais caro, é o que serve para a luta de hoje. Troque quando quiser."))
	var i := 0
	for s in [["arco", "Arcos"], ["capa", "Capas"]]:
		content.add_child(UiKit.label("  " + tr(str(s[1])), 24, UiKit.GOLD, 4))
		for g in GameData.GEAR:
			if g["slot"] == s[0] and GameData.unlocked >= int(g.get("req", 0)):
				var c := _gear_card(g)
				content.add_child(c)
				if first:
					UiKit.pop_in(c, i * 0.04)
				i += 1


func _gear_card(g: Dictionary) -> Control:
	var id: String = g["id"]
	var tem := GameData.gear.has(id)
	var usa := GameData.wears(id)
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var pic := Art.rect("eq_" + id, Vector2(120, 120))
	if not tem:
		pic.modulate = Color(0.8, 0.8, 0.85)
	h.add_child(pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.label(str(g["name"]), 23, UiKit.GOLD, 4))
	v.add_child(UiKit.wrap(UiKit.label(str(g["desc"]), 18, UiKit.CREAM, 3), 480.0))
	if not tem:
		v.add_child(_cost_row(g["cost"]))
	var ok := tem or GameData.can_afford(g["cost"])
	var b := UiKit.button(("Tirar" if usa else "Usar") if tem else "Forjar", Vector2(190, 66), ok and not usa, 22)
	b.disabled = not ok
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		if tem:
			GameData.wear(id)
			Sfx.play("click")
		elif GameData.forge_gear(id):
			Sfx.play("thud", 1.3)
			Sfx.play("upgrade")
			var c := p.get_global_rect().get_center()
			fx.sparks(c, Color("ffb347"), 30, 800, 0.5)
			fx.ring(c, UiKit.GOLD, 240, 12, 0.5)
			fx.text(c + Vector2(0, -40), "Forjado!", UiKit.GOLD, 40, 1.2)
		_refresh())
	h.add_child(b)
	return p


# ======================= árvore de habilidades (Oren) =======================

const ArvoreUi = preload("res://scripts/arvore_ui.gd")
const Vibra = preload("res://scripts/vibra.gd")
var pagina := "elementos"     # "elementos" ou "despertar"
var ramo := "fogo"
var grau_sel := 0             # grau mostrado no painel (0 = o próximo a aprender)
var _brotou := ""
var _viu_arvore := false
var _av: Control

func _build_arvore(first: bool) -> void:
	if (first or not _viu_arvore) and GameData.awake_free() > 0:
		pagina = "despertar"
	_viu_arvore = true
	# as duas partes da árvore
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 10)
	content.add_child(abas)
	for a in [["elementos", "Elementos", "it_brasa"], ["despertar", "Despertar", "ui_despertar"]]:
		var b := UiKit.button("", Vector2((CARD_W - 10.0) / 2.0, 66), pagina == a[0], 22)
		b.name = "Aba_" + str(a[0])
		var h := UiKit.hbox(10)
		b.add_child(h)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.add_child(Art.rect(str(a[2]), Vector2(50, 50)))
		h.add_child(UiKit.label(str(a[1]), 23, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true))
		b.pressed.connect(func():
			pagina = a[0]
			_refresh())
		if a[0] == "despertar" and GameData.awake_free() > 0 and pagina != "despertar":
			var dot := UiKit.badge_dot()
			b.add_child(dot)
			dot.position = Vector2((CARD_W - 10.0) / 2.0 - 40.0, -10)
			dot.set_text("!")
		abas.add_child(b)
	var av := ArvoreUi.new()
	av.pagina = pagina
	av.sel = ramo
	av.sel_grau = grau_sel
	content.add_child(av)
	_av = av
	if _brotou != "":
		av.brota[_brotou] = 1.0
		_brotou = ""
	if pagina == "despertar":
		av.escolheu.connect(func(id: String):
			if id != "despertar":
				UiKit.toast(self, tr("Um ponto novo a cada 100 fases. Este ícone ainda está trancado."), av.get_global_rect().position + Vector2(434, 120)))
		_painel_despertar()
		return
	# tocar num nó troca só o painel: a árvore continua viva
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10)
	content.add_child(caixa)
	av.escolheu.connect(func(id: String):
		ramo = id.get_slice(":", 0)
		grau_sel = int(id.get_slice(":", 1))
		if grau_sel == GameData.tree_rank(ramo) + 1:
			grau_sel = 0
		for c in caixa.get_children():
			caixa.remove_child(c)
			c.queue_free()
		_painel_ramo(av, caixa)
		_pass_touch(caixa))
	_painel_ramo(av, caixa)
	_painel_refazer()


## O nó escolhido: os números de antes e de depois, o custo do próximo grau e o que o poder do arco faz.
func _painel_ramo(av: Control, caixa: Control) -> void:
	var livre := GameData.tree_free()
	var trava := GameData.tree_lock - int(Time.get_unix_time_from_system())
	var el := ramo
	var d: Dictionary = GameData.TREE[el]
	var cor: Color = d["cor"]
	var r := GameData.tree_rank(el)
	var g := grau_sel if grau_sel > 0 else mini(r + 1, GameData.TREE_MAX)
	var p := UiKit.panel(Vector2(CARD_W, 0))
	caixa.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	# título e pontos
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	v.add_child(topo)
	topo.add_child(UiKit.label(tr("%s, grau %d") % [tr(str(d["name"])), g], 27, cor.lightened(0.2), 6, HORIZONTAL_ALIGNMENT_LEFT, true))
	var est := "Aprendido" if g <= r else ("Próximo grau" if g == r + 1 else "Trancado")
	var el_ := UiKit.label(est, 15, Color("b8f0a0") if g <= r else (Color("ffe7a0") if g == r + 1 else Color(0.78, 0.78, 0.88)), 3)
	el_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topo.add_child(el_)
	topo.add_child(_spacer())
	topo.add_child(UiKit.label((tr("Os pontos voltam em %d min") % int(ceil(trava / 60.0))) if trava > 0 else tr("Pontos: %d livres de %d") % [livre, GameData.tree_points()], 18, UiKit.GOLD, 4))
	# agora -> depois, linha por linha
	var antes := GameData.tree_info(el, g - 1)
	var depois := GameData.tree_info(el, g)
	for i in depois.size():
		v.add_child(_linha_grau(str(depois[i][0]), str(antes[i][1]), str(depois[i][1]), cor))
	# custo e botão, sempre à vista
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var custo := {}
	if r < GameData.TREE_MAX:
		custo = GameData.tree_cost(el)
		h.add_child(_cost_row(custo))
	else:
		h.add_child(_spacer())
	var ok := r < GameData.TREE_MAX and livre > 0 and GameData.can_afford(custo)
	var b := UiKit.button("Completo" if r >= GameData.TREE_MAX else "Aprender", Vector2(250, 74), ok, 25)
	b.name = "Aprender"
	b.disabled = not ok
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_aprende_grau.bind(av, el, b))
	h.add_child(b)
	if g > r + 1:
		v.add_child(UiKit.wrap(UiKit.label(tr("Aprenda antes o grau %d.") % (r + 1), 15, Color("ffd0a0"), 3), 820.0))
	elif livre <= 0 and r < GameData.TREE_MAX and trava <= 0:
		v.add_child(UiKit.wrap(UiKit.label(tr("Sem pontos livres. Arch ganha 1 a cada 10 níveis (nível atual: %d).") % GameData.hero_level(), 15, Color("ffd0a0"), 3), 820.0))
	_painel_reacoes(caixa, el)


## Uma linha da tabela: o que é, quanto vale antes, seta, quanto passa a valer.
func _linha_grau(nome: String, antes: String, depois: String, cor: Color) -> Control:
	var muda := antes != depois
	var fundo := PanelContainer.new()
	var sb := UiKit.sb(Color(cor.darkened(0.55), 0.42) if muda else Color(0, 0, 0, 0.20), Color(cor, 0.55) if muda else Color(1, 1, 1, 0.06), 1, 9, 2.0)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	fundo.add_theme_stylebox_override("panel", sb)
	fundo.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	fundo.add_child(h)
	var l := UiKit.label(nome, 17, UiKit.CREAM, 3)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(l)
	if muda:
		var a := UiKit.label(antes, 18, Color(0.80, 0.78, 0.74), 3, HORIZONTAL_ALIGNMENT_RIGHT)
		a.custom_minimum_size.x = 92
		h.add_child(a)
		var s := Seta.new()
		s.cor = cor.lightened(0.25)
		s.custom_minimum_size = Vector2(38, 22)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(s)
	var q := UiKit.label(depois, 22 if muda else 18, cor.lightened(0.45) if muda else Color(0.86, 0.84, 0.80), 5 if muda else 3, HORIZONTAL_ALIGNMENT_LEFT if muda else HORIZONTAL_ALIGNMENT_RIGHT, muda)
	q.custom_minimum_size.x = 104
	h.add_child(q)
	return fundo


class Seta extends Control:
	var cor := Color.WHITE

	func _draw() -> void:
		var m := size.y * 0.5
		draw_line(Vector2(2, m), Vector2(size.x - 12, m), cor, 5.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 15, m - 10), Vector2(size.x, m), Vector2(size.x - 15, m + 10)]), cor)


## O poder do arco gasta as cargas do elemento: um efeito para cada poder.
func _painel_reacoes(caixa: Control, el: String) -> void:
	var cor: Color = GameData.TREE[el]["cor"]
	var tem := GameData.tree_rank(el) > 0
	var p := UiKit.panel(Vector2(CARD_W, 0))
	caixa.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	p.add_child(v)
	v.add_child(UiKit.label("Com o poder do arco", 22, Color("ffe7a0"), 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(UiKit.wrap(UiKit.label(str(GameData.TREE[el]["desc"]), 16, Color(UiKit.CREAM, 0.88), 3), 820.0))
	for par in [["mira", "it_b_perf", true], ["corda", "ui_corda", Unlocks.has("poder")], ["solar", "ui_solar", GameData.unlocked > 70 or GameData.act_done]]:
		var re: Dictionary = GameData.REACOES[el][par[0]]
		var vale: bool = tem and par[2]
		var f := PanelContainer.new()
		var sb := UiKit.sb(Color(cor.darkened(0.6), 0.50) if vale else Color(0, 0, 0, 0.24), Color(cor, 0.65) if vale else Color(1, 1, 1, 0.08), 2, 12, 8.0)
		f.add_theme_stylebox_override("panel", sb)
		f.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(f)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		f.add_child(h)
		var ic := Art.rect(par[1], Vector2(58, 58))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.modulate = Color.WHITE if vale else Color(0.55, 0.55, 0.62, 0.8)
		h.add_child(ic)
		var t2 := VBoxContainer.new()
		t2.add_theme_constant_override("separation", 0)
		t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t2)
		t2.add_child(UiKit.label(str(re["name"]), 20, cor.lightened(0.35) if vale else Color(0.76, 0.75, 0.80), 4, HORIZONTAL_ALIGNMENT_LEFT, true))
		t2.add_child(UiKit.wrap(UiKit.label(str(re["desc"]), 16, UiKit.CREAM if vale else Color(0.72, 0.71, 0.74), 3), 690.0))
		if vale and GameData.awake.has("despertar"):
			# com o Despertar e 3 cargas, outro golpe
			var de: Dictionary = GameData.DESPERTOS[el][par[0]]
			t2.add_child(UiKit.wrap(UiKit.label(tr("Desperto, com 3 cargas: %s.") % tr(str(de["name"])) + " " + tr(str(de["desc"])), 16, Color("ffd36a"), 3), 690.0))
	v.add_child(UiKit.wrap(UiKit.label(tr("Um ponto a cada 10 níveis de Arch (nível atual: %d). Toque num nó para ver os números daquele grau.") % GameData.hero_level(), 15, Color(1, 1, 1, 0.65), 3), 820.0))


## Aprender é um momento: a essência voa até o nó, o galho cresce e a copa responde.
func _aprende_grau(av: Control, el: String, b: Button) -> void:
	var cor: Color = GameData.TREE[el]["cor"]
	var g := GameData.tree_rank(el) + 1
	if g > GameData.TREE_MAX:
		return
	av.segura = el
	if not GameData.tree_up(el):
		av.segura = ""
		_refresh()
		return
	b.disabled = true
	grau_sel = 0
	var alvo: Vector2 = av.pos_no(el, g)
	if scroller.scroll_vertical > 90:
		scroller.scroll_vertical = 0
		await get_tree().process_frame
		if not is_instance_valid(av) or not av.is_inside_tree():
			return
		alvo = av.pos_no(el, g)
	if not GameData.args.has("qa"):
		Sfx.play("charge", 1.1, -4.0)
		var de := b.get_global_rect().position + Vector2(-190, 36)
		for i in 7:
			var e := Art.rect("it_" + str(GameData.ESSENCIA[el]), Vector2(54, 54))
			e.size = Vector2(54, 54)
			e.pivot_offset = Vector2(27, 27)
			var halo := Sprite2D.new()
			halo.texture = Art.tex("fx_atlas")
			halo.region_enabled = true
			halo.region_rect = Rect2(896, 128, 128, 128)
			halo.position = Vector2(27, 27)
			halo.modulate = Color(cor, 0.95)
			halo.show_behind_parent = true
			e.add_child(halo)
			fx.get_parent().add_child(e)      # a camada dos efeitos, por cima da interface
			var a := de + Vector2(randf_range(-60, 60), randf_range(-14, 14))
			var meio := (a + alvo) * 0.5 + Vector2(randf_range(-190, 190), randf_range(-60, 40))
			e.global_position = a - Vector2(27, 27)
			e.scale = Vector2.ZERO
			var tw := e.create_tween()
			tw.tween_interval(0.045 * i)
			tw.tween_property(e, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_method(func(k: float):
				e.global_position = a * (1 - k) * (1 - k) + meio * 2.0 * k * (1 - k) + alvo * k * k - Vector2(27, 27)
				e.rotation = k * 5.0
				e.scale = Vector2.ONE * (1.0 - 0.55 * k), 0.0, 1.0, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				Sfx.play("note%d" % mini(i, 7), 1.0, -9.0)
				e.queue_free())
		await get_tree().create_timer(0.80).timeout
		if tab != "arvore" or pagina != "elementos":
			return
	_brotou = el
	Sfx.play("upgrade")
	Sfx.play("chime", 0.9)
	Sfx.play({"fogo": "bomb", "gelo": "ice", "raio": "zap"}[el], 1.1, -7.0)
	Vibra.ev("L" if g < GameData.TREE_MAX else "chest")
	_refresh()
	fx.glow_flash(alvo, cor, 300 if g < GameData.TREE_MAX else 520, 0.5)
	fx.sparks(alvo, cor, 26, 760, 0.6)
	fx.feathers(alvo, cor, 10 if g < GameData.TREE_MAX else 26, 260, 11, 1.3, "folha")
	if g >= GameData.TREE_MAX:
		Sfx.play("fanfare", 1.1, -4.0)
		fx.ring(alvo, cor.lightened(0.4), 420, 18, 0.8)


## Refazer: caro e demorado.
func _painel_refazer() -> void:
	var rp := UiKit.panel(Vector2(CARD_W, 0))
	content.add_child(rp)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 14)
	rp.add_child(rh)
	var rt := UiKit.wrap(UiKit.label(tr("Refazer a árvore: %d moedas. Os pontos só voltam depois de 1 hora; moedas e essências gastas não voltam.") % GameData.tree_respec_cost(), 17, UiKit.CREAM, 3), 520.0)
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(rt)
	var pode := GameData.tree_spent() > 0 and GameData.coins >= GameData.tree_respec_cost()
	var rb := UiKit.button("Refazer", Vector2(190, 66), false, 22)
	rb.disabled = not pode
	# dois toques: o primeiro só pergunta
	rb.pressed.connect(func():
		if not rb.has_meta("certeza"):
			rb.set_meta("certeza", true)
			rb.text = tr("Confirmar?")
			UiKit.toast(self, tr("Toque de novo para refazer. Os pontos voltam daqui a 1 hora."), rb.get_global_rect().get_center() + Vector2(0, -80))
			return
		if GameData.tree_respec():
			Sfx.play("thud")
		_refresh())
	rh.add_child(rb)


## O modo Despertar: custa o ponto da fase 100.
func _painel_despertar() -> void:
	var tem := GameData.awake.has("despertar")
	var livre := GameData.awake_free()
	var d: Dictionary = GameData.AWAKE[0]
	var p := UiKit.panel(Vector2(CARD_W, 0))
	content.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	topo.add_child(UiKit.label("Despertar", 26, Color("ffd36a"), 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	topo.add_child(_spacer())
	topo.add_child(UiKit.label(tr("Pontos do Despertar: %d") % livre, 19, UiKit.GOLD, 4))
	v.add_child(UiKit.wrap(UiKit.label(str(d["desc"]), 18, UiKit.CREAM, 3), 820.0))
	var b := UiKit.button("Despertar aprendido" if tem else ("Despertar" if livre > 0 else "Vença a fase 100"), Vector2(480, 78), livre > 0 and not tem, 26)
	b.name = "Despertar"
	b.disabled = tem or livre <= 0
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_aprende_despertar)
	v.add_child(b)
	for par in [["it_b_perf", "Disparo Certeiro: devolve 40% da carga."], ["ui_corda", "Flecha de Corda: prende por 1 turno a mais."], ["ui_solar", "Flecha Solar: cura 15% da saúde."], ["ui_pata", "Lobo da Serra: a barra dele enche em dobro."]]:
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 10)
		v.add_child(l)
		l.add_child(Art.rect(par[0], Vector2(44, 44)))
		var tx := UiKit.wrap(UiKit.label(par[1], 17, Color("ffe7a0"), 3), 740.0)
		tx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(tx)


func _aprende_despertar() -> void:
	if not GameData.awake_up("despertar"):
		Sfx.play("nope")
		return
	scroller.scroll_vertical = 0
	var c: Vector2 = scroller.get_global_rect().position + Vector2(434, 346)
	if is_instance_valid(_av) and _av.is_inside_tree():
		c = _av.get_global_rect().position + ArvoreUi.SOL
	Sfx.play("charge", 0.8)
	fx.converge(c, Color("ffd36a"), 50, 420, 0.7, 11.0)
	if not GameData.args.has("qa"):
		await get_tree().create_timer(0.7).timeout
	fx.glow_flash(c, Color(1, 0.88, 0.5), 460, 0.8)
	fx.ring(c, Color("ffe27a"), 420, 20, 0.8)
	fx.feathers(c, Color("cfd8ea"), 24, 420, 15, 2.0)
	for i in 12:
		fx.lance(c, c, c + Vector2.from_angle(TAU * i / 12.0) * 360, Color(1, 0.9, 0.5), 34, 0.7)
	Sfx.play("fanfare", 0.8)
	Sfx.play("roar", 1.4, -3.0)
	_refresh()
	if not GameData.args.has("qa"):
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return
	# quem estiver ouvindo (o treino do Despertar) assume daqui; sem ninguém, o cartão explica
	if not despertou.get_connections().is_empty():
		despertou.emit()
		return
	Guide.open(self, [{"title": "Arch despertou!", "art": Art.rect("ui_despertar", Vector2(260, 260)), "text": "Na luta, uma barra dourada enche quando você perde saúde (o escudo não conta) e não esvazia se você se curar. Cheia, toque nela: dobro de dano, causado e recebido, por 3 jogadas.", "ok": "Estou pronto!"}])


# ======================= cena =======================

func _spot(id: String) -> Vector2:
	return Vector2(float(PREDIOS[id][1]) if PREDIOS.has(id) else 450.0, row_y[0])


func _make_folk() -> void:
	folk = [
		{"n": "malva", "x": 560.0, "to": 560.0, "wait": 2.0, "v": 26.0, "dir": 1.0, "a": 520.0, "b": 610.0, "ph": 0.0, "mv": 0.0, "h": 104.0, "row": 0},
		{"n": "brigida", "x": 660.0, "to": 650.0, "wait": 1.0, "v": 30.0, "dir": 1.0, "a": 630.0, "b": 850.0, "ph": 1.4, "mv": 0.0, "h": 114.0, "row": 0},
	]


func _process(delta: float) -> void:
	t += delta
	for f in folk:
		_walk(f, delta)
	rows[0].queue_redraw()
	scene.queue_redraw()


const Foco = preload("res://scripts/foco.gd")
const Treino = preload("res://scripts/treino.gd")
var _ensinando := false


func _welcome() -> void:
	if has_signal("despertou"):
		connect("despertou", _depois_do_despertar)
	if GameData.postura_ativa() != "" and not GameData.seen_story.has("tut_postura") and tab == "treino" and not _mudo():
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree() or not tab_btns.has("cura"):
			return
		await Foco.passo(self, {"txt": tr("O Lobo da Serra aprendeu posturas de luta! Toque na Curandeira para ver."), "alvo": func() -> Rect2: return tab_btns["cura"].get_global_rect(), "feito": func() -> bool: return tab == "cura"})


func _mudo() -> bool:
	return GameData.autotest or GameData.args.has("qa") and not GameData.args.has("tut")


## Posturas do Lobo da Serra: uma de cada vez, troca livre aqui.
func _build_posturas() -> void:
	var p := UiKit.panel(Vector2(CARD_W, 0))
	p.name = "Posturas"
	content.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UiKit.label("Postura do lobo", 24, UiKit.GOLD, 4))
	for id: String in GameData.POSTURAS:
		var d: Dictionary = GameData.POSTURAS[id]
		var on := GameData.postura == id
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		v.add_child(h)
		h.add_child(Art.rect(str(d["icon"]) if Art.tex(str(d["icon"])) else "ui_pata", Vector2(86, 86)))
		var t2 := VBoxContainer.new()
		t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t2)
		t2.add_child(UiKit.label(str(d["name"]), 22, UiKit.GOLD if on else UiKit.CREAM, 4))
		t2.add_child(UiKit.wrap(UiKit.label(str(d["desc"]), 17, Color(1, 1, 1, 0.8), 3), 480.0))
		var b := UiKit.button("Em uso" if on else "Usar", Vector2(180, 62), not on, 20)
		b.name = "Post_" + id
		b.disabled = on
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			GameData.postura = id
			GameData.save_game()
			Sfx.play("roar", 1.5, -6.0)
			_refresh())
		h.add_child(b)
	if not GameData.seen_story.has("tut_postura") and not _mudo():
		_ensina_postura.call_deferred(p)


func _ensina_postura(p: Control) -> void:
	if _ensinando:
		return
	_ensinando = true
	GameData.seen_story["tut_postura"] = true
	GameData.save_game()
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(p):
		scroller.ensure_control_visible(p)
		await get_tree().create_timer(0.3).timeout
	var antes := GameData.postura
	if is_instance_valid(p):
		await Foco.passo(self, {"txt": tr("Escolha como o lobo luta. Dá para trocar quando quiser, sempre aqui. Toque em Usar!"), "alvo": func() -> Rect2: return p.get_global_rect() if is_instance_valid(p) else Rect2(16, 800, 860, 300), "feito": func() -> bool: return GameData.postura != antes})
	_ensinando = false


## Árvore: na primeira visita, o treino com Oren; depois a mão mostra onde aprender. No fim do Ato 2, o Despertar.
func _ensina_arvore() -> void:
	if _ensinando or _mudo() or tab != "arvore":
		return
	if GameData.awake_free() > 0 and pagina == "despertar" and not GameData.seen_story.has("tut_desp_btn"):
		_ensinando = true
		await get_tree().create_timer(0.5).timeout
		var bd := content.find_child("Despertar", true, false) as Button
		if bd:
			GameData.seen_story["tut_desp_btn"] = true
			scroller.ensure_control_visible(bd)
			await get_tree().create_timer(0.3).timeout
			if is_instance_valid(bd):
				await Foco.passo(self, {"txt": tr("Você ganhou um ponto do Despertar. Toque aqui para aprender!"), "alvo": func() -> Rect2: return bd.get_global_rect() if is_instance_valid(bd) else Rect2(200, 1200, 480, 80), "feito": func() -> bool: return GameData.awake.has("despertar")})
		_ensinando = false
		return
	if pagina != "elementos" or GameData.seen_story.has("treino_elem"):
		return
	_ensinando = true
	GameData.seen_story["treino_elem"] = true
	GameData.save_game()
	await get_tree().create_timer(0.5).timeout
	await Treino.elementos(self)
	await get_tree().create_timer(0.3).timeout
	var ba := content.find_child("Aprender", true, false) as Button
	if ba and not ba.disabled:
		scroller.ensure_control_visible(ba)
		await get_tree().create_timer(0.3).timeout
		var gasto := GameData.tree_spent()
		if is_instance_valid(ba):
			await Foco.passo(self, {"txt": tr("Escolha um galho e aprenda o primeiro grau. A tabela mostra o quanto você melhora."), "alvo": func() -> Rect2: return ba.get_global_rect() if is_instance_valid(ba) else Rect2(600, 1200, 230, 72), "feito": func() -> bool: return GameData.tree_spent() > gasto})
	_ensinando = false


## Aprendeu o Despertar: treina o toque e só então o jogo se despede do Ato 2.
func _depois_do_despertar() -> void:
	if not _mudo():
		await Treino.despertar(self)
	if not GameData.seen_story.has("fim2") and not GameData.args.has("qa"):
		await main.show_story("fim2")
	if GameData.unlocked > 100 and not _mudo():
		main.goto_map({"unlocked": GameData.unlocked})


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not busy:
		for id in PREDIOS:
			var s := _spot(id)
			if absf(event.position.x - s.x) < 135 and event.position.y < s.y + 50 and event.position.y > s.y - 210 and _tab_open(id):
				Sfx.play("click")
				_set_tab(id)
				return


func _draw_scene() -> void:
	var d := scene
	var ceu := Art.tex("alcor_ceu")
	if ceu:
		var hh := 900.0 * ceu.get_height() / ceu.get_width()
		var topo: float = SCENE_H - hh
		if topo > HEAD_H - 4.0:
			d.draw_rect(Rect2(0, HEAD_H - 4.0, 900, topo - HEAD_H + 6.0), Color("3a96e6"))
		d.draw_texture_rect(ceu, Rect2(0, topo, 900, hh), false)
	d.draw_rect(Rect2(0, 0, 900, HEAD_H), Color(0.06, 0.08, 0.14, 0.95))
	d.draw_rect(Rect2(0, HEAD_H - 4, 900, 4), Color("c9a54a"))
	d.draw_rect(Rect2(0, SCENE_H, 900, Lay.h() - SCENE_H), Color("171d2c"))
	d.draw_rect(Rect2(0, SCENE_H, 900, 3), Color("c9a54a"))


func _draw_row(k: int) -> void:
	if k != 0:
		return
	var d: Node2D = rows[0]
	for id in PREDIOS:
		var x := float(PREDIOS[id][1])
		var aberto := _tab_open(id)
		if id == tab:
			_luz(d, Vector2(x, BASE_Y - 80), 200.0, Color(1, 0.95, 0.6, 0.6))
		var tx := Art.tex(PREDIOS[id][0])
		d.draw_set_transform(Vector2(x, BASE_Y + 14), 0.0, Vector2(1.0, 0.2))
		d.draw_circle(Vector2(6, 0), 122.0, Color(0, 0.03, 0.06, 0.2))
		d.draw_set_transform(Vector2(x, BASE_Y + 16), 0.0, Vector2(1.0, 1.0 + sin(t * 1.6 + x) * 0.005))
		if tx:
			d.draw_texture_rect(tx, Rect2(-140, -262, 280, 269), false, Color.WHITE if aberto else Color(0.75, 0.75, 0.82))
		d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for f in folk:
		_draw_gente(d, f)
	if GameData.pet == 0 or GameData.pet == 1:
		var tx2 := Art.tex("retrato_filhote")
		if tx2:
			d.draw_texture_rect(tx2, Rect2(372, BASE_Y - 24, 62, 62), false)
	for id in PREDIOS:
		var x := float(PREDIOS[id][1])
		_txt(d, Vector2(x, BASE_Y + 62), str(PREDIOS[id][2]), 24, Color.WHITE if _tab_open(id) else Color(1, 1, 1, 0.7), true)
		if not _tab_open(id):
			_txt(d, Vector2(x, BASE_Y + 88), tr("na fase %d") % Unlocks.at("forja"), 20, Color("ffe08a"), true)
		elif _tab_badge(id) > 0 and id != tab:
			_bubble(d, Vector2(x + 84, BASE_Y - 170), int(x), "!")


func _draw_gente(d: Node2D, f: Dictionary) -> void:
	var tx := Art.tex("g_" + str(f["n"]))
	if tx == null:
		return
	var mv := float(f["mv"])
	var ph := t * 7.5 + float(f["ph"])
	var h := float(f["h"])
	var w := h * tx.get_width() / tx.get_height()
	var p := Vector2(float(f["x"]), BASE_Y + 40.0)
	d.draw_set_transform(p, 0.0, Vector2(1, 0.3))
	d.draw_circle(Vector2.ZERO, w * 0.42, Color(0, 0, 0, 0.26))
	# o desenho olha para a esquerda
	d.draw_set_transform(p - Vector2(0, absf(sin(ph)) * mv * 6.0), sin(ph) * 0.05 * mv, Vector2(-float(f["dir"]), 1.0 + sin(t * 2.0 + float(f["ph"])) * 0.012))
	d.draw_texture_rect(tx, Rect2(-w * 0.5, -h, w, h), false)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
