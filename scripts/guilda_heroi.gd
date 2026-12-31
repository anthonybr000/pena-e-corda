extends CanvasLayer
## Detalhes de um herói: poderes, evolução e caderno. Em cima fica uma arena de treino, onde o herói
## mostra de verdade o ataque, os poderes e cada aprimoramento, antes de o jogador escolher.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")
const Guilda = preload("res://scripts/guilda.gd")
const GUi = preload("res://scripts/guilda_ui.gd")
const Papo = preload("res://scripts/guilda_papo.gd")
const Luta = preload("res://scripts/guilda_luta.gd")

const ARENA := 500.0
const TROCA := 60             # selos para trocar um aprimoramento já escolhido
const PECA := {"dps": "Causa dano.", "tank": "Ergue escudo e bate de leve.", "suporte": "Cura e bate de leve."}

var tela: Node2D
var id := "kaia"
var aba := "poderes"
var r: Control
var corpo: VBoxContainer
var rol: ScrollContainer
var vp: SubViewport
var luta: Node2D
var legenda: Label
var bts := {}
var y0 := 0.0
var volta := 0                # muda quando a prévia troca: o laço antigo para
var escolhe_n := 0            # nível do aprimoramento que está sendo escolhido (0 = nenhum)
var sel := 0


func _ready() -> void:
	layer = 24
	y0 = Lay.top() + 84.0
	r = Control.new()
	r.theme = UiKit.get_theme()
	add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f := ColorRect.new()
	f.color = Color("241911")
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	r.add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var h: Dictionary = Guilda.HEROIS[id]
	var l := UiKit.hbox(14, false)
	l.position = Vector2(20, Lay.top() + 12)
	r.add_child(l)
	l.add_child(UiKit.label(str(h["nome"]), 40, UiKit.GOLD, 8, HORIZONTAL_ALIGNMENT_LEFT, true))
	for q in [UiKit.label(str(h["titulo"]), 22, UiKit.CREAM, 5), GUi.etiqueta(h["papel"], 24)]:
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(q)
	var nv: Control = tela.barra_xp(id, 330.0)
	nv.position = Vector2(556, Lay.top() + 22)
	r.add_child(nv)
	_monta_arena()
	# abas
	var x := 16.0
	for q in [["poderes", "Poderes"], ["evolui", "Evolução"], ["caderno", "Caderno"]]:
		var b := GUi.bt(str(q[1]), Vector2(284, 72), false, 24)
		b.name = "Aba_" + str(q[0])
		b.position = Vector2(x, y0 + ARENA + 12)
		b.pressed.connect(func(): _troca(q[0]))
		r.add_child(b)
		x += 292.0
		bts[q[0]] = b
		if q[0] == "evolui":
			var dot := UiKit.badge_dot()
			b.add_child(dot)
			dot.position = Vector2(250, -12)
			b.set_meta("dot", dot)
	rol = ScrollContainer.new()
	rol.position = Vector2(16, y0 + ARENA + 96)
	rol.size = Vector2(868, Lay.h() - Lay.bottom() - GUi.folga() - 100 - rol.position.y)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	rol.scroll_deadzone = 14
	r.add_child(rol)
	corpo = VBoxContainer.new()
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 10)
	rol.add_child(corpo)
	var fe := GUi.bt("Fechar", Vector2(320, 76), false, 27)
	fe.name = "FechaHeroi"
	fe.position = Vector2(290, Lay.h() - Lay.bottom() - GUi.folga() - 90)
	fe.pressed.connect(_fecha)
	r.add_child(fe)
	_troca(aba)
	if tela.quieto():
		return
	if not Guilda.vistos("detalhes"):
		tela._viu("detalhes")
		await tela._guia([{"title": "Arena de treino", "art": tela._figura("ui_espada", 200.0), "text": "Toque em Ver e o herói mostra na hora o que aquele ataque faz.\n\nNa luta, segurar o dedo no cartão dele abre este mesmo resumo."}])
	if not Guilda.talentos_livres(id).is_empty() and not Guilda.vistos("aprimora"):
		tela._viu("aprimora")
		await tela._guia([{"title": "Aprimoramento", "art": tela._apresenta(id), "text": "Nos níveis 3, 6 e 9, cada herói aprende algo novo. São dois caminhos, e cada um muda a luta e a aparência.\n\nToque nos dois para assistir antes de escolher."}])


func _exit_tree() -> void:
	Sfx.mudo = false


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and not ev.is_echo() and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_fecha()


func _fecha() -> void:
	volta += 1
	Sfx.mudo = false
	queue_free()
	tela._atualiza()


func _troca(q: String) -> void:
	aba = q
	escolhe_n = 0
	if q == "evolui" and not Guilda.talentos_livres(id).is_empty():
		escolhe_n = int(Guilda.talentos_livres(id)[0])
		sel = 0
	rol.scroll_vertical = 0
	_pinta()
	if escolhe_n > 0:
		_mostra(_chave())
	else:
		_arena("")


func _chave() -> String:
	return "%d%s" % [escolhe_n, "a" if sel == 0 else "b"]


# ---------------- arena ----------------

func _monta_arena() -> void:
	var c := SubViewportContainer.new()
	c.position = Vector2(0, y0)
	c.size = Vector2(900, ARENA)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(c)
	vp = SubViewport.new()
	vp.size = Vector2i(900, int(ARENA))
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	c.add_child(vp)
	for y in [y0 - 4.0, y0 + ARENA]:
		var li := ColorRect.new()
		li.color = Color("c9a54a")
		li.position = Vector2(0, y)
		li.size = Vector2(900, 4)
		r.add_child(li)
	legenda = UiKit.label("", 28, Color("fff2c0"), 10, HORIZONTAL_ALIGNMENT_CENTER, true)
	legenda.position = Vector2(0, y0 + 10)
	legenda.size = Vector2(900, 44)
	r.add_child(legenda)


## Troca a arena: o herói como ele é ("") ou com um aprimoramento.
func _arena(q: String) -> void:
	volta += 1
	if luta:
		luta.queue_free()
	luta = Luta.new()
	luta.setup_demo(id, q)
	vp.add_child(luta)
	vp.canvas_transform = Transform2D(0.0, Vector2(0, ARENA - 74.0 - luta.chao))
	legenda.text = ""


## A prévia repete até trocar. Só a primeira volta tem som.
func _mostra(q: String) -> void:
	_arena(q)
	var v := volta
	var l := luta
	legenda.text = str(Guilda.TALENTO[id][int(q[0])][0 if q[1] == "a" else 1][0]) if q != "" else ""
	UiKit.pop_in(legenda)
	Sfx.mudo = false
	await get_tree().create_timer(0.5).timeout
	while v == volta and is_inside_tree():
		await l.demo_roda()
		if v != volta or not is_inside_tree():
			return
		Sfx.mudo = true
		await get_tree().create_timer(1.1).timeout


func _ve(n: int) -> void:
	Sfx.mudo = false
	_arena("")
	var v := volta
	var h: Dictionary = Guilda.HEROIS[id]
	legenda.text = tr("A peça") if n == 0 else tr(h["p%d" % n][0]).trim_suffix("!")
	UiKit.pop_in(legenda)
	await get_tree().create_timer(0.35).timeout
	if v != volta or not is_inside_tree():
		return
	if n == 0:
		await luta.demo_peca()
	else:
		await luta.demo_poder(n)


# ---------------- corpo ----------------

func _pinta() -> void:
	for a in bts:
		bts[a].theme_type_variation = "Primary" if a == aba else ""
	bts["evolui"].get_meta("dot").set_text("!" if not Guilda.talentos_livres(id).is_empty() and aba != "evolui" else "")
	for c in corpo.get_children():
		corpo.remove_child(c)
		c.queue_free()
	match aba:
		"poderes": _poderes()
		"evolui": _evolui()
		"caderno": _caderno()
	tela._passa(corpo)


func _painel() -> VBoxContainer:
	var p := UiKit.panel(Vector2(868, 0))
	corpo.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(v)
	return v


func _poderes() -> void:
	var h: Dictionary = Guilda.HEROIS[id]
	var cor: Color = h["cor"]
	for n in 3:
		var v := _painel()
		var l := UiKit.hbox(16, false)
		v.add_child(l)
		if n == 0:
			l.add_child(Art.rect("pg_" + id, Vector2(76, 76)))
		else:
			l.add_child(_bola(str(n), cor))
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(t)
		t.add_child(UiKit.label(tr("A peça") if n == 0 else tr(h["p%d" % n][0]).trim_suffix("!"), 25, cor.lightened(0.45), 6, HORIZONTAL_ALIGNMENT_LEFT, true))
		t.add_child(UiKit.wrap(UiKit.label(PECA[h["papel"]] if n == 0 else str(h["p%d" % n][1]), 20, UiKit.CREAM, 3), 540.0))
		var b := GUi.bt("Ver", Vector2(140, 74), true, 25)
		b.name = "Ver%d" % n
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_ve.bind(n))
		l.add_child(b)
	# números
	var v := _painel()
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	var vida := int(round(float(Luta.VIDA[h["papel"]]) * (1.0 + 0.07 * (Guilda.nivel(id) - 1))))
	for q in [["Saúde", str(vida)], ["Força", "+%d%%" % int(round((Guilda.forca(id) - 1.0) * 100))], ["Ofício", "%s, %s" % [tr(Guilda.PROF[h["prof"]]["nome"]), tr("nível %d") % Guilda.oficio(id)]]]:
		var li := UiKit.hbox(12, false)
		li.custom_minimum_size = Vector2(390, 0)
		li.add_child(UiKit.label(q[0], 20, Color("e8c98a"), 4, HORIZONTAL_ALIGNMENT_LEFT, true))
		var lb := UiKit.label(q[1], 20, UiKit.CREAM, 4)
		lb.clip_text = true
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		li.add_child(lb)
		g.add_child(li)
	v.add_child(UiKit.label(tela.estado(id), 20, Color("ffd0a0"), 4))
	if GameData.skins.has(id + "_ano"):
		var w := _painel()
		var li := UiKit.hbox(14, false)
		w.add_child(li)
		var on := str(Guilda.e()["veste"].get(id, "")) == "ano"
		for q in [["", "Roupa de sempre"], ["ano", "Roupa de Ano-Novo"]]:
			var b := GUi.bt(str(q[1]), Vector2(405, 72), (q[0] == "ano") == on, 22)
			b.name = "Veste_" + str(q[0])
			b.pressed.connect(func():
				Guilda.veste(id, q[0])
				Sfx.play("upgrade", 1.2, -4.0)
				_arena("")
				_pinta())
			li.add_child(b)


func _bola(s: String, cor: Color) -> Control:
	var c := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.border_color = Color("fff2d0")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(40)
	c.add_theme_stylebox_override("panel", sb)
	var n := UiKit.label(s, 36, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_CENTER, true)
	n.custom_minimum_size = Vector2(76, 76)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(n)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


func _retrato(look: String, d: float) -> Control:
	var q := GUi.retrato(id, d)
	q.visual = look
	return q


# ---------------- evolução ----------------

func _evolui() -> void:
	if escolhe_n > 0:
		_escolha()
		return
	for n in [3, 6, 9]:
		var v := _painel()
		var tl: Dictionary = Guilda.h(id)["tal"]
		if tl.has(str(n)):
			var i := int(tl[str(n)])
			var o: Array = Guilda.TALENTO[id][n][i]
			var l := UiKit.hbox(16, false)
			v.add_child(l)
			l.add_child(_retrato(id + ("_a" if i == 0 else "_b"), 104) if n == 3 else _bola("1" if n == 6 else "2", Guilda.HEROIS[id]["cor"]))
			var t := VBoxContainer.new()
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.add_child(t)
			t.add_child(UiKit.label(str(o[0]), 25, UiKit.GOLD, 6, HORIZONTAL_ALIGNMENT_LEFT, true))
			t.add_child(UiKit.wrap(UiKit.label(str(o[1]), 20, UiKit.CREAM, 3), 540.0))
			var cb := VBoxContainer.new()
			cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l.add_child(cb)
			var b := GUi.bt("Ver", Vector2(140, 66), true, 23)
			b.pressed.connect(func(): _mostra("%d%s" % [n, "a" if i == 0 else "b"]))
			cb.add_child(b)
			var c := GUi.bt("Trocar", Vector2(140, 52), false, 18)
			c.name = "Troca%d" % n
			c.pressed.connect(func():
				escolhe_n = n
				sel = 1 - i
				_pinta()
				_mostra(_chave()))
			cb.add_child(c)
		elif Guilda.nivel(id) >= n:
			var b := GUi.bt("Escolher aprimoramento", Vector2(820, 84), true, 26)
			b.name = "Escolhe%d" % n
			b.pressed.connect(func():
				escolhe_n = n
				sel = 0
				_pinta()
				_mostra(_chave()))
			v.add_child(b)
		else:
			var l := UiKit.hbox(18, false)
			v.add_child(l)
			l.add_child(Art.rect("ui_cadeado", Vector2(72, 72)))
			var q := UiKit.label(tr("Nível %d: dois caminhos novos, ainda em segredo.") % n, 22, Color(1, 1, 1, 0.7), 4)
			q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l.add_child(UiKit.wrap(q, 720.0))


## Os dois caminhos lado a lado; a arena mostra o que está marcado.
func _escolha() -> void:
	var tem: bool = Guilda.h(id)["tal"].has(str(escolhe_n))
	corpo.add_child(UiKit.label({3: "Um novo jeito de atacar", 6: "Um novo poder 1", 9: "Um novo poder 2"}[escolhe_n], 26, UiKit.GOLD, 6, HORIZONTAL_ALIGNMENT_CENTER, true))
	var l := UiKit.hbox(12, false)
	corpo.add_child(l)
	for i in 2:
		var o: Array = Guilda.TALENTO[id][escolhe_n][i]
		var b := GUi.bt("", Vector2(428, 440 if escolhe_n == 3 else 340), false, 20)
		b.name = "Caminho%d" % i
		if i == sel:      # o marcado ganha a moldura dourada
			var mol := Panel.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 0.8, 0.3, 0.12)
			sb.border_color = Color("ffd23f")
			sb.set_border_width_all(8)
			sb.set_corner_radius_all(18)
			mol.add_theme_stylebox_override("panel", sb)
			mol.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(mol)
			mol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			b.modulate = Color(0.74, 0.72, 0.72)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 4)
		b.add_child(v)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_left = 18
		v.offset_right = -18
		v.offset_top = 14
		v.offset_bottom = -16
		if escolhe_n == 3:
			var rt := _retrato(id + ("_a" if i == 0 else "_b"), 112)
			rt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(rt)
		v.add_child(UiKit.label(str(o[0]), 26, Color("fff2c0"), 8, HORIZONTAL_ALIGNMENT_CENTER, true))
		for q in [[o[1], 20, Color("fff8e6")], [o[2], 18, Color("ffd9a0")]]:
			var tx := UiKit.label(str(q[0]), q[1], q[2], 6, HORIZONTAL_ALIGNMENT_CENTER)
			tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tx.custom_minimum_size = Vector2(390, 0)
			tx.size_flags_vertical = Control.SIZE_EXPAND_FILL
			tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			v.add_child(tx)
		b.pressed.connect(func():
			sel = i
			_pinta()
			_mostra(_chave()))
		l.add_child(b)
	var o: Array = Guilda.TALENTO[id][escolhe_n][sel]
	var ja := tem and int(Guilda.h(id)["tal"][str(escolhe_n)]) == sel
	var ok := GUi.bt(tr("Trocar por %d selos") % TROCA if tem else tr("Escolher: %s") % tr(o[0]), Vector2(868, 88), true, 28)
	ok.name = "Confirma"
	ok.disabled = ja or (tem and Guilda.tem_mat("selo") < TROCA)
	ok.pressed.connect(_confirma)
	corpo.add_child(ok)
	corpo.add_child(UiKit.label("Dá para trocar depois, com selos." if not tem else "", 18, Color(1, 1, 1, 0.6), 3, HORIZONTAL_ALIGNMENT_CENTER))


func _confirma() -> void:
	var n := escolhe_n
	var i := sel
	if Guilda.h(id)["tal"].has(str(n)) and not Guilda.paga({"selo": TROCA}):
		Sfx.play("nope")
		return
	volta += 1
	Sfx.mudo = false
	var antes := Guilda.look(id)
	Guilda.escolhe(id, n, i)
	await _transforma(n, i, antes)
	escolhe_n = 0
	_pinta()
	_arena("")


## A mudança acontece no palco: luz, a roupa nova e o nome do que ele aprendeu.
func _transforma(n: int, i: int, antes: String) -> void:
	var c := Control.new()
	c.theme = UiKit.get_theme()
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	r.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f := ColorRect.new()
	f.color = Color(0.06, 0.04, 0.09, 0.0)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cor: Color = Guilda.HEROIS[id]["cor"]
	var ch := Lay.h() * 0.56
	var luz := Node2D.new()
	c.add_child(luz)
	var k := [0.0, 0.0]
	luz.draw.connect(func():
		for q in 14:
			var a: float = TAU * q / 14.0 + k[1] * 0.5
			var d := Vector2.from_angle(a)
			luz.draw_colored_polygon(PackedVector2Array([Vector2(450, ch - 210), Vector2(450, ch - 210) + d.rotated(-0.09) * 1300.0, Vector2(450, ch - 210) + d.rotated(0.09) * 1300.0]), Color(cor.lightened(0.3), 0.20 * k[0]))
		luz.draw_circle(Vector2(450, ch - 210), 330.0 * k[0], Color(cor.lightened(0.5), 0.22 * k[0]))
		luz.draw_circle(Vector2(450, ch - 210), 230.0 * k[0], Color(1, 1, 1, 0.25 * k[0])))
	var tm := Timer.new()
	tm.wait_time = 0.03
	tm.autostart = true
	tm.timeout.connect(func():
		k[1] += 0.03
		luz.queue_redraw())
	c.add_child(tm)
	var a := Actor.new()
	a.look = antes
	a.position = Vector2(450, ch)
	a.scale = Vector2(-2.7, 2.7)
	c.add_child(a)
	var ef := Fx.new()
	c.add_child(ef)
	create_tween().tween_property(f, "color:a", 0.96, 0.3)
	create_tween().tween_property(luz, "modulate:a", 1.0, 0.3)
	create_tween().tween_method(func(v): k[0] = v, 0.0, 1.0, 1.0)
	Sfx.play("special", 0.8)
	ef.converge(Vector2(450, ch - 210), cor.lightened(0.4), 40, 420, 0.9, 10.0)
	await get_tree().create_timer(1.0).timeout
	var br := ColorRect.new()
	br.color = Color.WHITE
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(br)
	br.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	a.queue_free()
	var b := Actor.new()
	b.look = Guilda.look(id)
	b.position = Vector2(450, ch)
	b.scale = Vector2(-2.7, 2.7)
	b.attack_reach = 12.0
	c.add_child(b)
	c.move_child(ef, -1)
	c.move_child(br, -1)
	br.create_tween().tween_property(br, "color:a", 0.0, 0.5 if bool(GameData.settings.flashes) else 0.1)
	Sfx.play("fanfare")
	ef.sparkles(Vector2(450, ch - 210), Color("fff0b0"), 60, 340, 1.8)
	ef.burst(Vector2(450, ch - 210), cor.lightened(0.3), 40, 760, 16)
	b.celebrate(true)
	var o: Array = Guilda.TALENTO[id][n][i]
	var t1 := UiKit.label(str(o[0]), 54, Color("fff2c0"), 14, HORIZONTAL_ALIGNMENT_CENTER, true)
	t1.position = Vector2(0, ch + 60)
	t1.size = Vector2(900, 70)
	c.add_child(t1)
	UiKit.pop_in(t1, 0.25)
	var t2 := UiKit.label(str(o[1]), 27, UiKit.CREAM, 7, HORIZONTAL_ALIGNMENT_CENTER)
	t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t2.position = Vector2(60, ch + 146)
	t2.size = Vector2(780, 120)
	c.add_child(t2)
	UiKit.pop_in(t2, 0.45)
	var t3 := UiKit.label("toque para continuar", 21, Color(1, 1, 1, 0.6), 4, HORIZONTAL_ALIGNMENT_CENTER)
	t3.position = Vector2(0, ch + 300)
	t3.size = Vector2(900, 30)
	c.add_child(t3)
	await get_tree().create_timer(0.7).timeout
	b.celebrate(false)
	b.play_attack()
	var ok := [tela.quieto()]
	c.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: ok[0] = true)
	while not ok[0] and is_inside_tree():
		await get_tree().process_frame
	c.queue_free()


# ---------------- caderno ----------------

func _caderno() -> void:
	var np := int(Guilda.h(id)["papo"])
	if Guilda.papo_pronto(id):
		var b := GUi.bt("Conversar na fogueira", Vector2(868, 80), true, 26)
		b.name = "Conversar"
		b.pressed.connect(func():
			tela._fecha()
			_fecha()
			tela._conversa(id))
		corpo.add_child(b)
	for i in 5:
		var v := _painel()
		if i >= np:
			v.add_child(UiKit.label("Página em branco", 22, Color(1, 1, 1, 0.45), 3))
			if i == np and not Guilda.papo_pronto(id):
				var nv: int = [1, 2, 4, 6, 8][i]
				v.add_child(UiKit.wrap(UiKit.label(tr("Abre no nível %d.") % nv if Guilda.nivel(id) < nv else (tr("Quer conversar de novo mais tarde.") if Guilda.vitorias() >= 3 else tr("As conversas começam depois de 3 missões.")), 19, Color(1, 1, 1, 0.6), 3), 820.0))
			continue
		var ds: Array = Papo.DESCOBERTA[id][i]
		v.add_child(UiKit.label(str(ds[0]), 25, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
		v.add_child(UiKit.wrap(UiKit.label(str(Papo.CONVERSA[id][i]["nota"]), 20, Color("e8d8c0"), 3), 820.0))
		v.add_child(UiKit.wrap(UiKit.label(str(ds[1]), 21, Color("cfe8b0"), 4), 820.0))
	var lc := Guilda.todos().filter(func(y): return y != id and Guilda.laco(id, y) > 0)
	if not lc.is_empty():
		var v := _painel()
		v.add_child(UiKit.wrap(UiKit.label("Laços: crescem quando lutam juntos e deixam os golpes em dupla mais fortes.", 19, Color("ffc0d8"), 3), 820.0))
		var l := UiKit.hbox(14, false)
		v.add_child(l)
		for y in lc:
			l.add_child(GUi.retrato(y, 70))
			var q := UiKit.label("♥%d" % Guilda.laco(id, y), 24, Color("ff9ac0"), 5, HORIZONTAL_ALIGNMENT_LEFT, true)
			q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l.add_child(q)
