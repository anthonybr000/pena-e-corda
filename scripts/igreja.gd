extends "res://scripts/city.gd"
## A Igreja (da fase 136 em diante): as armas e a armadura do Cavaleiro e os aprimoramentos do cavalo.
## O cavalo só tem efeitos passivos. Custos em Joias da Capela, que os ladrões deixam cair.

const ABAS_IGREJA := [["cavaleiro", "Cavaleiro", "eq_maca"], ["cavalo", "Cavalo", "eq_galope"]]

var cav_ator: Node2D
var cavalo_ator: Node2D


func _init() -> void:
	tab = "cavaleiro"


func _titulo() -> String:
	return "Igreja"


func _abas() -> Array:
	return ABAS_IGREJA


func _vizinho() -> Array:
	return []


func _tab_open(_id: String) -> bool:
	return true


func _tab_badge(id: String) -> int:
	var c := 0
	for k in (["galope"] if id == "cavalo" else GameData.CAV_PECAS.map(func(p): return p["id"])):
		if GameData.cav_lv(k) < GameData.cav_max(k) and GameData.can_afford(GameData.cav_cost(k)):
			c += 1
	return c


func _build_top() -> void:
	super()
	for a in [["cavalo", 640.0], ["cavaleiro", 292.0]]:
		var n = Actor.new()
		n.look = a[0] if a[0] == "cavaleiro" else GameData.cavalo_look()
		n.position = Vector2(float(a[1]), row_y[0] + 34.0)
		n.scale = Vector2(1.18, 1.18) * Vector2(-1.0 if a[0] == "cavaleiro" else 1.0, 1.0)
		add_child(n)
		if a[0] == "cavalo":
			cavalo_ator = n
		else:
			cav_ator = n
	_veste()


func _veste() -> void:
	if cav_ator:
		cav_ator.arma = GameData.cav_arma


func _refresh(first := false) -> void:
	super(first)
	res_box.add_child(Widgets.chip(0, str(GameData.mat("joia")), "joia", "", Color(0, 0, 0, 0), 22))
	res_box.move_child(res_box.get_child(res_box.get_child_count() - 1), 0)


func _build_tab(first: bool) -> void:
	if tab == "cavalo":
		_build_cavalo(first)
	else:
		_build_cavaleiro(first)


func _build_cavaleiro(first: bool) -> void:
	content.add_child(_fala("retrato_cavaleiro", "Cavaleiro", "Cada joia que voltar para o altar vira aço bento. Escolha como quer que eu lute."))
	# as duas armas, lado a lado
	var p := UiKit.panel(Vector2(CARD_W, 0))
	content.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UiKit.label("Arma em uso", 24, UiKit.GOLD, 4))
	for id: String in ["maca", "espada"]:
		var d: Dictionary = GameData.CAV_ARMAS[id]
		var on := GameData.cav_arma == id
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		v.add_child(h)
		h.add_child(Art.rect(str(d["icon"]), Vector2(98, 98)))
		var t2 := VBoxContainer.new()
		t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t2)
		t2.add_child(UiKit.label(str(d["name"]), 22, UiKit.CREAM, 4))
		t2.add_child(UiKit.wrap(UiKit.label(str(d["desc"]), 17, Color(1, 1, 1, 0.78), 3), 500.0))
		var b := UiKit.button("Em uso" if on else "Usar", Vector2(180, 62), not on, 20)
		b.name = "Usar_" + id
		b.disabled = on
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			GameData.cav_arma = id
			GameData.save_game()
			Sfx.play("shield", 1.1)
			_veste()
			cav_ator.ergue_guarda(0.3)
			_refresh())
		h.add_child(b)
	v.add_child(UiKit.wrap(UiKit.label(_resumo(), 17, Color("bfe0ff"), 3), 820.0))
	var i := 0
	for d in GameData.CAV_PECAS:
		var c := _carta(d["id"], d)
		content.add_child(c)
		if first:
			UiKit.pop_in(c, i * 0.04)
		i += 1


## Os números de agora, com a arma escolhida.
func _resumo() -> String:
	return tr("Peça de aço: %d de dano e %d de escudo. Golpe: %d de dano e %d de escudo.") % [int(round(GameData.cav_pec_dano())), int(round(GameData.cav_pec_escudo())), int(round(GameData.cav_p1_dano())), int(round(GameData.cav_p1_escudo()))]


func _build_cavalo(first: bool) -> void:
	content.add_child(_fala("retrato_cavaleiro", "Cavaleiro", "Ele não carrega espada, mas nunca lutei bem sem ele por perto."))
	if not GameData.skins.is_empty():
		content.add_child(_aparencias())
	var i := 0
	for d in GameData.CAVALO:
		var c := _carta(str(d["id"]), d) if str(d["id"]) != "" else _trancado(d)
		content.add_child(c)
		if first:
			UiKit.pop_in(c, i * 0.04)
		i += 1


## Aparência do cavalo: a de sempre ou as que o jogador ganhou.
func _aparencias() -> Control:
	var p := UiKit.panel(Vector2(CARD_W, 0))
	p.name = "Aparencias"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiKit.label("Aparência", 24, UiKit.GOLD, 4))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	for o in [["", "De sempre"], ["natal", "Cavalo de Natal"]]:
		if o[0] != "" and not GameData.skins.has("cavalo_" + str(o[0])):
			continue
		var on: bool = GameData.skin_cavalo == o[0]
		var b := UiKit.button("", Vector2(400, 116), on, 20)
		b.name = "Skin_" + str(o[0])
		var por := Widgets.portrait("cavalo" if o[0] == "" else "cavalo_" + str(o[0]), 104.0)
		b.add_child(por)
		por.position = Vector2(12, 14)
		var l := UiKit.label(str(o[1]), 21, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.offset_left = 124
		l.offset_right = -10
		l.offset_bottom = -6
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		b.pressed.connect(func():
			GameData.skin_cavalo = str(o[0])
			GameData.save_game()
			Sfx.play("chime", 1.2)
			cavalo_ator.look = GameData.cavalo_look()
			cavalo_ator.celebrate(true)
			get_tree().create_timer(0.8).timeout.connect(func(): if is_instance_valid(cavalo_ator): cavalo_ator.celebrate(false))
			_refresh())
		h.add_child(b)
	return p


func _carta(id: String, d: Dictionary) -> Control:
	var lv := GameData.cav_lv(id)
	var mx := GameData.cav_max(id)
	var p := UiKit.panel(Vector2(CARD_W, 0))
	p.name = "Carta_" + id
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	h.add_child(Art.rect(str(d["icon"]), Vector2(116, 116)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	v.add_child(topo)
	topo.add_child(UiKit.label(str(d["name"]), 23, UiKit.GOLD, 4))
	topo.add_child(UiKit.label(tr("Nível %d") % lv, 18, Color(1, 1, 1, 0.8), 4))
	v.add_child(UiKit.wrap(UiKit.label(str(d["desc"]), 17, UiKit.CREAM, 3), 480.0))
	v.add_child(UiKit.label(_efeito(id, lv) + ("  ▸  " + ("+%d%%" % int(round(GameData.galope(lv + 1) * 100)) if id == "galope" else _efeito(id, lv + 1)) if lv < mx else ""), 18, Color("9be3a0"), 3))
	if lv >= mx:
		h.add_child(UiKit.label("Completo", 20, Color("9be3a0"), 4))
		return p
	var custo := GameData.cav_cost(id)
	v.add_child(_cost_row(custo))
	var ok := GameData.can_afford(custo)
	var b := UiKit.button("Melhorar", Vector2(196, 66), ok, 22)
	b.name = "Melhorar"
	b.disabled = not ok
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_melhora.bind(id, p))
	h.add_child(b)
	return p


func _efeito(id: String, lv: int) -> String:
	match id:
		"galope": return tr("Dano e escudo +%d%%") % int(round(GameData.galope(lv) * 100))
		"armadura": return tr("Saúde +%d") % (10 * (lv - 1))
		"torre": return tr("Escudo +%d%%") % (7 * (lv - 1))
	return tr("Dano +%d%%") % (7 * (lv - 1))


func _melhora(id: String, p: Control) -> void:
	if not GameData.cav_up(id):
		Sfx.play("nope")
		return
	Sfx.play("thud", 1.3)
	Sfx.play("upgrade")
	Sfx.play("chime", 0.9, -4.0)
	var c := p.get_global_rect().get_center()
	fx.ring(c, UiKit.GOLD, 240, 12, 0.5)
	fx.sparkles(c, Color("ffe7a0"), 22, 150)
	(cavalo_ator if id == "galope" else cav_ator).celebrate(true)
	get_tree().create_timer(1.0).timeout.connect(func():
		for a in [cavalo_ator, cav_ator]:
			if is_instance_valid(a):
				a.celebrate(false))
	_refresh()


## Lugares guardados para a história que vem.
func _trancado(d: Dictionary) -> Control:
	var p := UiKit.panel(Vector2(CARD_W, 0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var ic := Art.rect(str(d["icon"]), Vector2(92, 92))
	ic.modulate = Color(0.35, 0.35, 0.42)
	h.add_child(ic)
	var l := UiKit.label(tr("Trancado. A história do cavalo continua mais à frente."), 19, Color(1, 1, 1, 0.6), 3)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(UiKit.wrap(l, 640.0))
	return p


# ---------------- cena ----------------

func _make_folk() -> void:
	folk = []


func _welcome() -> void:
	if GameData.seen_story.has("tut_igreja") or _mudo():
		return
	GameData.seen_story["tut_igreja"] = true
	GameData.save_game()
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return
	await Foco.passo(self, {"txt": tr("O cavalo também cresce com você. Toque aqui para ver o Galope Abençoado."), "alvo": func() -> Rect2: return tab_btns["cavalo"].get_global_rect(), "feito": func() -> bool: return tab == "cavalo"})


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.position.y > HEAD_H and event.position.y < SCENE_H:
		var novo := "cavalo" if event.position.x > 470.0 else "cavaleiro"
		(cavalo_ator if novo == "cavalo" else cav_ator).celebrate(true)
		get_tree().create_timer(0.7).timeout.connect(func():
			if is_instance_valid(cav_ator):
				cav_ator.celebrate(false)
				cavalo_ator.celebrate(false))
		if tab != novo:
			_set_tab(novo)


func _draw_scene() -> void:
	var d := scene
	var im := Art.tex("igreja_dentro")
	if im:
		# mostra o meio da nave: altar no alto, piso embaixo dos dois
		var alt := SCENE_H - HEAD_H + 8.0
		var esc := 900.0 / im.get_width()
		var visivel := alt / esc
		d.draw_texture_rect_region(im, Rect2(0, HEAD_H - 4.0, 900, alt), Rect2(0, maxf(0.0, im.get_height() * 0.80 - visivel), im.get_width(), visivel))
	d.draw_rect(Rect2(0, 0, 900, HEAD_H), Color(0.10, 0.07, 0.08, 0.96))
	d.draw_rect(Rect2(0, HEAD_H - 4, 900, 4), Color("c9a54a"))
	d.draw_rect(Rect2(0, SCENE_H, 900, Lay.h() - SCENE_H), Color("211a22"))
	d.draw_rect(Rect2(0, SCENE_H, 900, 3), Color("c9a54a"))


func _draw_row(_k: int) -> void:
	pass
