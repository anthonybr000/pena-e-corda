extends Node2D
## Sede da guilda (protótipo): Pedravale queimada, que se reergue com as missões. Em cima, a cena com as quatro
## salas e quem está em casa; embaixo, cinco abas: Missões, Casa, Pedidos, Heróis e Obras.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/art.gd")
const Bg = preload("res://scripts/bg.gd")
const Guide = preload("res://scripts/guide.gd")
const Foco = preload("res://scripts/foco.gd")
const Lay = preload("res://scripts/lay.gd")
const Guilda = preload("res://scripts/guilda.gd")
const GUi = preload("res://scripts/guilda_ui.gd")
const Cena = preload("res://scripts/guilda_cena.gd")
const Mapa = preload("res://scripts/guilda_mapa.gd")
const Papo = preload("res://scripts/guilda_papo.gd")

const CARD := 868.0
const PE := 112.0
const ABAS := [["missoes", "Missões", "ui_missao"], ["casa", "Casa", "it_g_sopa"], ["pedidos", "Pedidos", "it_selo"], ["herois", "Heróis", "gr_kaia"], ["sede", "Obras", "it_obra"]]

var main: Node
var params := {}
var ui: CanvasLayer
var root: Control
var fx: Node2D
var palco: Node2D
var predios := {}
var gente: Array = []
var porta: Button
var rec: HBoxContainer
var scroller: ScrollContainer
var lista: VBoxContainer
var abas := {}
var aba := "missoes"
var TOPO := 170.0
var CENA_H := 700.0
var chao := 640.0
var relogios: Array = []       # [Label, Callable] atualizados a cada segundo
var folha: CanvasLayer
var ocupado := false
var balao: Button              # "Conversar", em cima de quem chama
var quem_chama := ""
var _ganhos := {}              # o que renderam enquanto você esteve fora
var _seg := 0.0
var _tt := 0.0


func setup(m: Node, p: Dictionary) -> void:
	main = m
	params = p


func dev() -> bool:
	return OS.has_feature("dev") or GameData.args.has("dev")


func quieto() -> bool:
	return GameData.args.has("shots") or GameData.args.has("qa") or GameData.autotest


func _ready() -> void:
	Guilda.e()
	_ganhos = Guilda.acerta()
	TOPO = Lay.top() + 128.0
	CENA_H = TOPO + clampf(Lay.h() * 0.27, 400.0, 560.0)
	chao = CENA_H - 74.0
	palco = Node2D.new()
	add_child(palco)
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	root = Control.new()
	root.theme = UiKit.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fl := CanvasLayer.new()
	fl.layer = 12
	add_child(fl)
	fx = Fx.new()
	fl.add_child(fx)
	_monta_cena()
	_monta_topo()
	Sfx.play_music("calm")
	_atualiza(true)
	_roteiro.call_deferred()


# ---------------- roteiro: chegadas, fim de missão e aulas ----------------

func _roteiro() -> void:
	if quieto():
		return
	if params.has("fim"):
		var f: Dictionary = params["fim"]
		await Cena.fim(self, f)
		await _resultado(f)
	if Guilda.todos().is_empty():
		await Cena.chegada(self, ["kaia", "toras", "mirela"])
		for x in ["kaia", "toras", "mirela"]:
			Guilda.entra(x)
		_atualiza(true)
		await _guia([
			{"title": "A guilda abriu!", "art": _figura("v_torre_1"), "text": "Você recebe pedidos, escolhe três heróis e paga o trabalho deles.\n\nQuando chegam ao lugar, você luta com os três."},
			{"title": "A casa cresce junto", "art": _figura("v_estalagem_0"), "text": "Cada missão traz selos e materiais. Com eles, a Pedravale queimada volta a ficar de pé."}])
	if not Guilda.e()["vistos"].has("partida") and Guilda.e()["viagens"].is_empty() and Guilda.vitorias() == 0:
		var b := _botao("Equipe_ninho")
		if b:
			await Foco.passo(self, {"txt": "O primeiro pedido chegou. Toque para montar a equipe.", "alvo": func() -> Rect2: return b.get_global_rect() if is_instance_valid(b) else Rect2(450, 900, 0, 0), "feito": func() -> bool: return folha != null})
	await _contas()
	_mostra_visita()
	if porta == null:
		await _novidades()


## O que rendeu fora daqui: o trabalho da casa e os chefes da campanha.
func _contas() -> void:
	if quieto():
		return
	if not _ganhos["itens"].is_empty() or not _ganhos["xp"].is_empty():
		await _resumo(_ganhos)
		_ganhos = {"itens": {}, "xp": {}, "sobe": [], "oficio": []}
	if Guilda.vitorias() < 1:
		return
	var at := Guilda.atrasados()
	if at > 0:
		Guilda.salva()
		_atualiza()
		await _guia([{"title": "Selos da campanha: +%d" % at, "art": _figura("it_selo"), "text": "Os chefes que você já venceu na campanha também pagam a guilda.\n\nDaqui em diante, cada chefe novo vale 25 selos, e um dos presentes da semana também traz selos."}])


## Aulas da casa, uma de cada vez: ordem do dia, pedidos e conversas.
func _novidades() -> void:
	if quieto() or ocupado or folha or Guilda.vitorias() < 1:
		return
	var vis: Dictionary = Guilda.e()["vistos"]
	if not vis.has("ordem"):
		vis["ordem"] = 1
		Guilda.salva()
		await _guia([
			{"title": "Ordem do dia", "art": _figura("it_g_sopa"), "text": "Quem fica em casa trabalha, até com o jogo fechado: caça, colhe, minera, cozinha, forja, treina ou ajuda na obra.\n\nCada um faz o seu ofício na metade do tempo."},
			{"title": "Mochila", "art": _figura("it_g_antidoto"), "text": "O que eles fazem vai para a despensa. Antes de cada missão, você escolhe três itens para levar.\n\nA despensa tem limite, mas nada estraga."},
			{"title": "Obras", "art": _figura("it_obra"), "text": "Reerguer uma sala pede selos, material e mão de obra. Quem você salva ajuda, e os heróis também."}])
		if await _foca_aba("casa", "Toque em Casa para dar a ordem do dia."):
			await get_tree().create_timer(0.6).timeout
		return
	if not vis.has("pedidos") and Guilda.vitorias() >= 1 and aba != "casa":
		vis["pedidos"] = 1
		Guilda.salva()
		await _guia([{"title": "Encomendas", "art": _figura("it_selo"), "text": "Os vizinhos pedem coisas e pagam em selos, sem precisar de missão.\n\nNa aba Pedidos também há um mercador, que compra o que sobra, e visitantes com propostas."}])
		await _foca_aba("pedidos", "Toque em Pedidos para ver as encomendas.")
		return
	if balao and balao.visible and not vis.has("papo"):
		vis["papo"] = 1
		Guilda.salva()
		await Foco.passo(self, {"txt": "%s quer conversar. Toque para sentar na fogueira." % Guilda.HEROIS[quem_chama]["nome"], "alvo": func() -> Rect2: return balao.get_global_rect() if is_instance_valid(balao) else Rect2(450, 500, 0, 0), "feito": func() -> bool: return ocupado})


func _foca_aba(id: String, txt: String) -> bool:
	var b: Button = abas[id]
	var foi := [false]
	b.pressed.connect(func(): foi[0] = true, CONNECT_ONE_SHOT)
	await Foco.passo(self, {"txt": txt, "alvo": func() -> Rect2: return b.get_global_rect(), "feito": func() -> bool: return foi[0]})
	return foi[0]


## O que a casa rendeu enquanto você esteve fora.
func _resumo(g: Dictionary) -> void:
	var c := _janela("Enquanto você esteve fora", 760, "gold", 34)
	var v: VBoxContainer = c["v"]
	var fl := HFlowContainer.new()
	fl.alignment = FlowContainer.ALIGNMENT_CENTER
	fl.custom_minimum_size = Vector2(660, 0)
	fl.add_theme_constant_override("h_separation", 26)
	v.add_child(fl)
	for k in g["itens"]:
		var q := VBoxContainer.new()
		q.add_child(Art.rect(str(Guilda.MAT[k][1]), Vector2(84, 84)))
		var n := int(g["itens"][k])
		q.add_child(UiKit.ink("%+d" % n, 24, UiKit.INK if n > 0 else Color("a8501a"), HORIZONTAL_ALIGNMENT_CENTER, true))
		fl.add_child(q)
	for x in g["xp"]:
		v.add_child(UiKit.ink("%s treinou: +%d de experiência" % [Guilda.HEROIS[x]["nome"], int(g["xp"][x])], 20))
	for x in g["sobe"]:
		v.add_child(UiKit.ink("%s subiu para o nível %d!" % [Guilda.HEROIS[x]["nome"], Guilda.nivel(x)], 21, Color("9a6a10"), HORIZONTAL_ALIGNMENT_CENTER, true))
	for x in g["oficio"]:
		v.add_child(UiKit.ink("%s melhorou no ofício: %s nível %d" % [Guilda.HEROIS[x]["nome"], Guilda.PROF[Guilda.HEROIS[x]["prof"]]["nome"], Guilda.oficio(x)], 21, Color("9a6a10"), HORIZONTAL_ALIGNMENT_CENTER, true))
	var b := UiKit.button("Muito bem!", Vector2(400, 76), true, 28)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ok := [false]
	b.pressed.connect(func(): ok[0] = true)
	v.add_child(b)
	Sfx.play("coin")
	while not ok[0] and is_inside_tree():
		await get_tree().process_frame
	c["camada"].queue_free()


func _janela(titulo: String, larg := 800.0, tipo := "wood", tam := 32, camada := 20) -> Dictionary:
	var l := CanvasLayer.new()
	l.layer = camada
	add_child(l)
	var r := Control.new()
	r.theme = UiKit.get_theme()
	l.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(r, 0.68)
	var w := UiKit.window(titulo, larg, tipo, tam)
	UiKit.center_in(r, w).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(w)
	v.add_theme_constant_override("separation", 12)
	UiKit.pop_in(w)
	return {"camada": l, "v": v, "w": w}


func _guia(p: Array) -> void:
	var ok := [false]
	Guide.open(self, p, func(): ok[0] = true)
	while not ok[0] and is_inside_tree():
		await get_tree().process_frame


func _figura(n: String, lado := 260.0) -> Control:
	var c := CenterContainer.new()
	c.add_child(Art.rect(n, Vector2(lado, lado)))
	return c


func _botao(nome: String) -> Control:
	var l := root.find_children(nome, "Button", true, false)
	return l[0] if not l.is_empty() else null


# ---------------- cena ----------------

func _monta_cena() -> void:
	for c in palco.get_children():
		c.queue_free()
	predios.clear()
	gente.clear()
	var bg = Bg.new()
	bg.fit(chao, Vector2(450, CENA_H + 200))
	palco.add_child(bg)
	bg.setup(0)
	bg.modulate = Color(0.80, 0.60, 0.54).lerp(Color.WHITE, Guilda.erguido())
	for id in Guilda.SALAS:
		var d: Dictionary = Guilda.SALAS[id]
		var s := Sprite2D.new()
		palco.add_child(s)
		predios[id] = s
		_veste_predio(id)
	for x in Guilda.em_casa():
		_poe_gente(x)
	var tampa := Node2D.new()
	palco.add_child(tampa)
	tampa.draw.connect(func():
		tampa.draw_rect(Rect2(0, 0, 900, TOPO), Color(0.10, 0.07, 0.06, 0.96))
		tampa.draw_rect(Rect2(0, TOPO - 4, 900, 4), Color("c9a54a"))
		tampa.draw_rect(Rect2(0, CENA_H, 900, Lay.h() - CENA_H + 10), Color("221a18"))
		tampa.draw_rect(Rect2(0, CENA_H, 900, 3), Color("c9a54a")))


func _veste_predio(id: String) -> void:
	var d: Dictionary = Guilda.SALAS[id]
	var s: Sprite2D = predios[id]
	var lv := Guilda.sala(id)
	s.texture = Art.tex(str(d["art"]) + str(lv))
	var w: float = {"mesa": 232.0, "aloj": 264.0, "cozinha": 252.0, "patio": 216.0}[id]
	s.scale = Vector2.ONE * w / s.texture.get_width()
	s.position = Vector2(float(d["x"]), chao - 34.0 - s.texture.get_height() * s.scale.y * 0.42)
	s.modulate = Color(0.55, 0.46, 0.45) if lv == 0 else Color.WHITE


func _poe_gente(id: String) -> void:
	var a = Actor.new()
	a.look = id
	var n := gente.size()
	a.position = Vector2([190.0, 450.0, 690.0, 320.0, 570.0, 810.0][n % 6], chao + [22.0, 34.0, 20.0, 46.0, 50.0, 42.0][n % 6])
	a.scale = Vector2(0.86, 0.86) * Vector2(-1.0 if n % 2 == 0 else 1.0, 1.0)
	palco.add_child(a)
	gente.append({"id": id, "node": a, "esp": randf_range(2.0, 6.0), "casa": a.position.x})
	var tag := Node2D.new()
	tag.z_index = 3
	palco.add_child(tag)
	tag.draw.connect(func():
		if not is_instance_valid(a) or (balao and balao.visible and quem_chama == id):
			return
		var p: Vector2 = a.position + Vector2(0, -196)
		if Guilda.trabalha(id):
			tag.draw_circle(p, 25, Color(0.10, 0.07, 0.06, 0.85))
			tag.draw_arc(p, 25, 0, TAU, 32, Color("c9a54a") if Guilda.parado(id) == "" else Color("e0643a"), 3.0, true)
			var tr2 := str(Guilda.h(id)["tar"])
			Art.draw(tag, str(Guilda.MAT[tr2][1]) if Guilda.MAT.has(tr2) else "ui_espada", p, 38)
		elif Guilda.descansa_em(id) > 0:
			for q in 3:
				var u := fposmod(_tt * 0.5 + q / 3.0, 1.0)
				tag.draw_string_outline(UiKit.bold_font(), p + Vector2(14 + 26 * u, 40 - 56 * u), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 + 16 * u), 6, Color(0.1, 0.1, 0.3, 1.0 - u))
				tag.draw_string(UiKit.bold_font(), p + Vector2(14 + 26 * u, 40 - 56 * u), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 + 16 * u), Color(0.9, 0.95, 1.0, 1.0 - u)))
	gente[-1]["tag"] = tag


func _process(delta: float) -> void:
	_tt += delta
	for g in gente:
		if is_instance_valid(g.get("tag")):
			g["tag"].queue_redraw()
	if balao and balao.visible:
		for g in gente:
			if g["id"] == quem_chama and is_instance_valid(g["node"]):
				balao.position = Vector2(clampf(g["node"].position.x - 95.0, 8.0, 702.0), maxf(TOPO + 8.0, g["node"].position.y - 262.0 + 5.0 * sin(_tt * 3.0)))
	_seg += delta
	if _seg >= 1.0:
		_seg = 0.0
		_bate_ponto()
		for r in relogios:
			if is_instance_valid(r[0]):
				r[1].call()
	# quem está em casa passeia um pouco
	for g in gente:
		if not is_instance_valid(g["node"]):
			continue
		g["esp"] -= delta
		if g["esp"] <= 0.0:
			g["esp"] = randf_range(4.0, 9.0)
			var a: Node2D = g["node"]
			if randf() < 0.3:
				a.celebrate(true)
				get_tree().create_timer(0.8).timeout.connect(func(): if is_instance_valid(a): a.celebrate(false))
				continue
			var x := clampf(float(g["casa"]) + randf_range(-90, 90), 70, 830)
			a.scale.x = absf(a.scale.x) * (-1.0 if x > a.position.x else 1.0)
			a.create_tween().tween_property(a, "position:x", x, absf(x - a.position.x) / 62.0 + 0.2)


## A cada segundo: se alguém terminou algo, mostra na hora.
func _bate_ponto() -> void:
	if ocupado:
		return
	var g := Guilda.acerta()
	if g["itens"].is_empty() and g["xp"].is_empty():
		return
	Guilda.salva()
	var i := 0
	for k in g["itens"]:
		if int(g["itens"][k]) > 0:
			fx.text(Vector2(300 + 130 * i, CENA_H - 150), "+%d %s" % [int(g["itens"][k]), Guilda.MAT[k][0]], Color("ffe9a8"), 28, 1.5, Vector2(0, -50), 1.0)
			i += 1
	if i > 0:
		Sfx.play("coin", 1.1, -8.0)
	if not folha:
		_atualiza()


## "Voltar" do Android: fecha a folha aberta; sem nada aberto, vai para o mapa.
func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and not ev.is_echo() and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if folha:
			_fecha()
		elif not get_children().any(func(c): return c is CanvasLayer and c.layer >= 20):
			main.goto_map({})


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and ev.position.y > TOPO and ev.position.y < CENA_H:
		for g in gente:
			var a: Node2D = g["node"]
			if absf(a.position.x - ev.position.x) < 44 and ev.position.y > a.position.y - 180:
				a.celebrate(true)
				Sfx.play("pop1")
				get_tree().create_timer(0.8).timeout.connect(func(): if is_instance_valid(a): a.celebrate(false))
				return
		for id in predios:
			if absf(predios[id].position.x - ev.position.x) < 110:
				_troca("sede")
				return


# ---------------- topo, abas e rodapé ----------------

func _monta_topo() -> void:
	var y := Lay.top() + 8.0
	var tt := UiKit.label("Guilda de Pedravale", 34, UiKit.GOLD, 8, HORIZONTAL_ALIGNMENT_LEFT, true)
	tt.position = Vector2(20, y)
	root.add_child(tt)
	var pt := UiKit.label("protótipo", 18, Color(1, 1, 1, 0.55), 4)
	pt.position = Vector2(776, y + 14)
	root.add_child(pt)
	rec = UiKit.hbox(18, false)
	rec.position = Vector2(20, y + 58)
	root.add_child(rec)
	var linha := HBoxContainer.new()
	linha.position = Vector2(16, CENA_H + 10)
	linha.add_theme_constant_override("separation", 8)
	root.add_child(linha)
	for a in ABAS:
		var b := UiKit.button("", Vector2(167.0, 84), false, 18)
		b.name = "Aba_" + str(a[0])
		var h := UiKit.hbox(4)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_bottom = -8
		h.add_child(Art.rect(str(a[2]), Vector2(40, 40)))
		h.add_child(UiKit.label(str(a[1]), 18, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_LEFT, true))
		var dot := UiKit.badge_dot()
		b.add_child(dot)
		dot.position = Vector2(134, -10)
		b.set_meta("dot", dot)
		b.pressed.connect(_troca.bind(a[0]))
		linha.add_child(b)
		abas[a[0]] = b
	scroller = ScrollContainer.new()
	scroller.position = Vector2(16, CENA_H + 112)
	scroller.size = Vector2(CARD, Lay.h() - Lay.bottom() - PE - CENA_H - 118)
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroller.scroll_deadzone = 14
	root.add_child(scroller)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 12)
	scroller.add_child(lista)
	var by := Lay.h() - Lay.bottom() - PE + 14.0
	var v := UiKit.button("◂ Mapa", Vector2(260, 72), false, 26)
	v.position = Vector2(16, by)
	v.pressed.connect(func(): main.goto_map({}))
	root.add_child(v)
	if dev():
		var b := UiKit.button("DEV", Vector2(150, 66), false, 22)
		b.position = Vector2(734, by + 4)
		b.pressed.connect(_dev)
		root.add_child(b)


func _troca(id: String) -> void:
	aba = id
	scroller.scroll_vertical = 0
	_atualiza(true)


func _atualiza(primeira := false) -> void:
	for c in rec.get_children():
		c.queue_free()
	for k in ["selo", "carne", "erva", "minerio", "obra"]:
		var it := GUi.item(k, str(Guilda.tem_mat(k)))
		if Guilda.COLETA.has(k) and Guilda.tem_mat(k) >= Guilda.cabe(k):
			it.get_child(1).add_theme_color_override("font_color", Color("ffb45a"))
		rec.add_child(it)
	rec.add_child(UiKit.label("★ %d" % _soma_estrelas(), 22, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	for a in abas:
		abas[a].theme_type_variation = "Primary" if a == aba else ""
	abas["missoes"].get_meta("dot").set_text("!" if Guilda.LISTA.any(func(m): return not Guilda.viagem(m).is_empty() and Guilda.falta(m) <= 0) and aba != "missoes" else "")
	abas["herois"].get_meta("dot").set_count(Guilda.todos().filter(func(x): return not Guilda.talentos_livres(x).is_empty()).size() if aba != "herois" else 0)
	abas["sede"].get_meta("dot").set_count(Guilda.SALAS.keys().filter(_pode_subir).size() if aba != "sede" else 0)
	abas["casa"].get_meta("dot").set_text("!" if aba != "casa" and Guilda.em_casa().any(func(x): return Guilda.trabalha(x) and Guilda.parado(x) != "") else "")
	var pr := Guilda.pedidos().filter(func(p): return p.has("k") and Guilda.tem_mat(p["k"]) >= int(p["n"])).size() + (1 if Guilda.visitante() >= 0 else 0) if Guilda.vitorias() > 0 else 0
	abas["pedidos"].get_meta("dot").set_count(pr if aba != "pedidos" else 0)
	_mostra_balao()
	relogios.clear()
	for c in lista.get_children():
		lista.remove_child(c)
		c.queue_free()
	match aba:
		"missoes": _lista_missoes()
		"casa": _lista_casa()
		"pedidos": _lista_pedidos()
		"herois": _lista_herois()
		"sede": _lista_salas()
	_passa(lista)
	if primeira:
		var i := 0
		for c in lista.get_children():
			UiKit.pop_in(c, 0.04 * i)
			i += 1


## Quem chama para conversar aparece com um balão na cena.
func _mostra_balao() -> void:
	quem_chama = Guilda.chama()
	if balao == null:
		balao = UiKit.button("Conversar", Vector2(190, 62), true, 22)
		balao.name = "Conversar"
		balao.pressed.connect(func(): _conversa(quem_chama))
		root.add_child(balao)
		UiKit.pulse(balao)
	balao.visible = quem_chama != "" and not ocupado


func _conversa(x: String) -> void:
	if ocupado or not Guilda.papo_pronto(x):
		return
	ocupado = true
	balao.visible = false
	var n := int(Guilda.h(x)["papo"])
	var pres: String = await Cena.fogueira(self, x, n)
	var cansado := Guilda.descansa_em(x) > 0
	Guilda.conversou(x, pres)
	Sfx.play("chime")
	var gan := "+15 de experiência." if pres == "xp" else ("Descansou 20 min num instante." if cansado else "Está mais à vontade com você.")
	await _guia([{"title": "Caderno: %s" % Guilda.HEROIS[x]["nome"], "art": _apresenta(x), "text": "%s\n\nDescoberta: %s\n\n%s" % [Papo.CONVERSA[x][n]["nota"], Papo.efeito(x, n, Guilda.nomes), gan]}])
	ocupado = false
	_atualiza(true)


func _soma_estrelas() -> int:
	var n := 0
	for m in Guilda.LISTA:
		n += Guilda.estrelas(m)
	return n


func _pode_subir(id: String) -> bool:
	if Guilda.sala(id) >= int(Guilda.SALAS[id]["max"]):
		return false
	var c := Guilda.custo_sala(id)
	return c.keys().all(func(k): return Guilda.tem_mat(k) >= int(c[k]))


func _passa(c: Node) -> void:
	if c is Control and c.mouse_filter == Control.MOUSE_FILTER_STOP:
		c.mouse_filter = Control.MOUSE_FILTER_PASS
	for k in c.get_children():
		_passa(k)


func _col(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


func _sep() -> Control:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


# ---------------- aba Missões ----------------

func _lista_missoes() -> void:
	for m in Guilda.LISTA:
		lista.add_child(_carta_missao(m))
	lista.add_child(UiKit.wrap(UiKit.label("As missões não gastam vidas e nunca expiram.", 17, Color(1, 1, 1, 0.55), 3), 840.0))


func _carta_missao(m: String) -> Control:
	var d: Dictionary = Guilda.MISSOES[m]
	var p := UiKit.panel(Vector2(CARD, 0))
	p.name = "Missao_" + m
	var v := _col(8)
	p.add_child(v)
	var h := UiKit.hbox(16, false)
	v.add_child(h)
	var por := Widgets.portrait(str(d["inimigos"][0]["look"]), 128.0, true)
	por.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(por)
	var t := _col(2)
	h.add_child(t)
	var l := UiKit.hbox(10, false)
	t.add_child(l)
	l.add_child(UiKit.label(str(d["nome"]), 25, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	l.add_child(_sep())
	l.add_child(UiKit.label("★".repeat(int(d["estrela"])) + "☆".repeat(3 - int(d["estrela"])), 20, Color("ffcf5a"), 4))
	if not Guilda.aberta(m):
		por.modulate = Color(0.35, 0.35, 0.4)
		t.add_child(UiKit.wrap(UiKit.label("Trancada. Reerga a Mesa de Missões, na aba Obras, para receber pedidos de 2 e 3 estrelas.", 19, Color(1, 1, 1, 0.65), 3), 660.0))
		return p
	t.add_child(UiKit.wrap(UiKit.label(str(d["pedido"]), 19, UiKit.CREAM, 3), 660.0))
	# as três estrelas da missão
	var f := Guilda.feita(m)
	var ds := ["Vencer", "Sem usar poderes" if int(f["v"]) > 0 else "Abre depois da 1ª vitória", str(d["desafio"])]
	var le := HFlowContainer.new()
	le.add_theme_constant_override("h_separation", 16)
	v.add_child(le)
	for i in 3:
		var ok := bool(f["est"][i])
		le.add_child(UiKit.label(("★ " if ok else "☆ ") + ds[i], 17, Color("ffe08a") if ok else Color(1, 1, 1, 0.62), 4))
	var via := Guilda.viagem(m)
	var pe := UiKit.hbox(12, false)
	v.add_child(pe)
	if via.is_empty():
		pe.add_child(GUi.item("selo", "+%d" % int(d["paga"])))
		for k in d["mat"]:
			pe.add_child(GUi.item(k, "+%d" % int(d["mat"][k])))
		pe.add_child(_sep())
		var tm := UiKit.label("⏱ " + Guilda.tempo(Guilda.dura(m)), 20, Color("cfe0ff"), 4, HORIZONTAL_ALIGNMENT_LEFT, true)
		tm.text = Guilda.tempo(Guilda.dura(m))
		tm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pe.add_child(tm)
		var b := UiKit.button("Montar equipe", Vector2(270, 68), true, 23)
		b.name = "Equipe_" + m
		b.pressed.connect(_prepara.bind(m))
		pe.add_child(b)
		return p
	for x in via["equipe"]:
		pe.add_child(GUi.retrato(x, 74))
	var est := UiKit.label("", 21, Color("ffe9b8"), 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	est.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	est.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(est)
	var lutar := UiKit.button("Lutar!", Vector2(230, 72), true, 28)
	lutar.name = "Lutar_" + m
	lutar.pressed.connect(_luta.bind(m))
	pe.add_child(lutar)
	var vm := UiKit.button("Ver no mapa", Vector2(230, 72), true, 22)
	vm.name = "Mapa_" + m
	vm.pressed.connect(func():
		if ocupado:
			return
		ocupado = true
		var r: String = await Mapa.ver(self, m)
		ocupado = false
		_atualiza()
		if r == "lutar":
			main.goto_guilda_luta(m))
	pe.add_child(vm)
	var ja := UiKit.button("DEV: já", Vector2(120, 62), false, 18)
	ja.name = "Ja_" + m
	ja.pressed.connect(func():
		Guilda.apressa(m)
		Sfx.play("chime")
		_atualiza())
	pe.add_child(ja)
	var at := func():
		var s := Guilda.falta(m)
		est.text = "Chegaram!" if s <= 0 else "Na estrada\n" + Guilda.tempo(s)
		if s <= 0 and not lutar.visible and not quieto():
			Sfx.play("fanfare", 1.2, -6.0)
			fx.sparkles(p.get_global_rect().get_center(), Color("ffe08a"), 20, 160)
		lutar.visible = s <= 0
		vm.visible = s > 0
		ja.visible = s > 0 and dev()
	lutar.visible = Guilda.falta(m) <= 0
	at.call()
	relogios.append([est, at])
	return p


func _luta(m: String) -> void:
	if ocupado:
		return
	ocupado = true
	if not quieto():
		await Mapa.chega(self, m)
	main.goto_guilda_luta(m)


## Folha de preparo: perigos, escolha dos três, mochila e partida.
func _prepara(m: String) -> void:
	if folha:
		return
	Sfx.play("click")
	folha = CanvasLayer.new()
	folha.layer = 20
	add_child(folha)
	var r := Control.new()
	r.theme = UiKit.get_theme()
	folha.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(r, 0.7)
	var esc: Array = []
	# já vem com uma equipe equilibrada de quem está livre
	for pp in ["dps", "tank", "suporte"]:
		for x in Guilda.todos():
			if Guilda.HEROIS[x]["papel"] == pp and Guilda.livre(x):
				esc.append(x)
				break
	for x in Guilda.todos():
		if esc.size() < 3 and Guilda.livre(x) and not x in esc:
			esc.append(x)
	var w := UiKit.window(str(Guilda.MISSOES[m]["nome"]), 868, "gold", 32)
	var cc := UiKit.center_in(r, w)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(w)
	v.add_theme_constant_override("separation", 10)
	_corpo_preparo(v, m, esc, _mochila_boa(m))
	UiKit.pop_in(w)


## Sugestão de mochila: o que responde aos perigos primeiro, depois o que houver.
func _mochila_boa(m: String) -> Array:
	var ordem := {"ninho": ["antidoto", "oleo", "sopa", "broquel", "amolar"], "estrada": ["broquel", "sopa", "antidoto", "amolar", "oleo"], "urso": ["broquel", "sopa", "amolar", "oleo", "antidoto"]}
	var out := []
	for volta in 3:
		for k in ordem[m]:
			if out.size() < 3 and out.count(k) == volta and Guilda.tem_mat(k) > volta:
				out.append(k)
	return out


func _corpo_preparo(v: VBoxContainer, m: String, esc: Array, moch: Array) -> void:
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	var d: Dictionary = Guilda.MISSOES[m]
	var papeis := esc.map(func(x): return Guilda.HEROIS[x]["papel"])
	v.add_child(UiKit.ink("O que espera por eles", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	for g in d["perigos"]:
		var p: Dictionary = Guilda.PERIGO[g]
		var l := UiKit.hbox(12, false)
		v.add_child(l)
		var ic := Art.rect(str(p["art"]), Vector2(58, 58))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(ic)
		var tem: bool = p["papel"] in papeis
		l.add_child(UiKit.wrap(UiKit.ink("%s. %s" % [p["nome"], p["resp"]], 18, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT), 640.0))
		l.add_child(_sep())
		l.add_child(UiKit.ink("✔" if tem else "!", 30, Color("2f8a3a") if tem else Color("c8641a"), HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UiKit.divider(780.0))
	v.add_child(UiKit.ink("Quem vai? (%d de 3)" % esc.size(), 22, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	var fl := UiKit.flow(12, 800.0)
	v.add_child(fl)
	for x in Guilda.todos():
		var h: Dictionary = Guilda.HEROIS[x]
		var on: bool = x in esc
		var livre := Guilda.livre(x)
		var b := UiKit.button("", Vector2(254, 126), on, 18)
		b.name = "Escolhe_" + x
		b.disabled = not livre
		var rt := GUi.retrato(x, 92, not livre)
		rt.position = Vector2(12, 12)
		b.add_child(rt)
		var nm := UiKit.label(str(h["nome"]), 23, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
		nm.position = Vector2(112, 14)
		b.add_child(nm)
		var pp := UiKit.label(Guilda.PAPEL[h["papel"]]["nome"], 18, Guilda.PAPEL[h["papel"]]["cor"].lightened(0.25), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
		pp.position = Vector2(112, 44)
		b.add_child(pp)
		if livre:
			var nv := UiKit.label("nível %d" % Guilda.nivel(x), 17, Color("fff0d0"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
			nv.position = Vector2(112, 70)
			b.add_child(nv)
		if not livre:
			var ds := UiKit.label("na estrada" if Guilda.fora(x) else "descansa " + Guilda.tempo(Guilda.descansa_em(x)), 15, Color("ffd0a0"), 5)
			ds.position = Vector2(112, 72)
			b.add_child(ds)
		elif on:
			var ds := UiKit.label("✔", 34, Color("fff2b0"), 8, HORIZONTAL_ALIGNMENT_LEFT, true)
			ds.position = Vector2(208, 58)
			b.add_child(ds)
		b.pressed.connect(func():
			if x in esc:
				esc.erase(x)
			else:
				if esc.size() >= 3:
					esc.pop_front()
				esc.append(x)
			_corpo_preparo(v, m, esc, moch))
		fl.add_child(b)
	if esc.size() == 3:
		var falta := ["dps", "tank", "suporte"].filter(func(q): return not q in papeis)
		if not falta.is_empty():
			v.add_child(UiKit.wrap(UiKit.ink("Sem %s na equipe. Dá para ir, mas vai ser mais difícil." % " nem ".join(falta.map(func(q): return Guilda.PAPEL[q]["nome"])), 17, Color("a8501a")), 780.0))
		var lc := []
		for i in 3:
			for j in range(i + 1, 3):
				var q := Guilda.laco(esc[i], esc[j])
				if q > 0:
					lc.append("%s e %s ♥%d" % [Guilda.HEROIS[esc[i]]["nome"], Guilda.HEROIS[esc[j]]["nome"], q])
		if not lc.is_empty():
			v.add_child(UiKit.ink("Laços: " + " · ".join(lc), 17, UiKit.INK_SOFT))
	v.add_child(UiKit.divider(780.0))
	v.add_child(UiKit.ink("Mochila (%d de 3)" % moch.size(), 22, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	var lm := UiKit.hbox(10, false)
	v.add_child(lm)
	for k in Guilda.ITENS:
		var pos := moch.count(k)
		var sobra := Guilda.tem_mat(k) - pos
		var b := UiKit.button("", Vector2(150, 150), pos > 0, 18)
		b.name = "Leva_" + k
		b.disabled = Guilda.tem_mat(k) <= 0
		var ic := Art.rect(str(Guilda.MAT[k][1]), Vector2(72, 72))
		ic.position = Vector2(39, 8)
		if Guilda.tem_mat(k) <= 0:
			ic.modulate = Color(0.4, 0.4, 0.44, 0.7)
		b.add_child(ic)
		var nm := UiKit.label(str(Guilda.MAT[k][0]).replace("Pedra de amolar", "Amolar"), 17, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
		nm.position = Vector2(0, 80)
		nm.size = Vector2(150, 24)
		b.add_child(nm)
		var qt := UiKit.label("leva %d de %d" % [pos, pos + sobra] if pos > 0 else "tem %d" % sobra, 15, Color("ffe9a8") if pos > 0 else Color(1, 1, 1, 0.75), 5, HORIZONTAL_ALIGNMENT_CENTER)
		qt.position = Vector2(0, 108)
		qt.size = Vector2(150, 22)
		b.add_child(qt)
		# toca para levar mais um; quando não cabe ou acabou, tira todos desse item
		b.pressed.connect(func():
			if moch.size() < 3 and sobra > 0:
				moch.append(k)
			else:
				while k in moch:
					moch.erase(k)
			_corpo_preparo(v, m, esc, moch))
		lm.add_child(b)
	var ex: Array = moch.reduce(func(a, k): return a if k in a else a + [k], []).map(func(k): return "%s: %s" % [Guilda.MAT[k][0], str(Guilda.ITEM[k]["diz"]).to_lower().trim_suffix(".")])
	v.add_child(UiKit.wrap(UiKit.ink(" · ".join(ex) if not ex.is_empty() else "Mochila vazia: na luta só sai pão seco. Quem fica em casa pode fazer itens.", 16, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT), 780.0))
	for x in Guilda.descobre_mochila(esc, moch):
		v.add_child(UiKit.ink("%s adora isso: começa com meio poder cheio." % Guilda.HEROIS[x]["nome"], 17, Color("2f7a3a"), HORIZONTAL_ALIGNMENT_LEFT, true))
	var pe := UiKit.hbox(14)
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(pe)
	var x0 := UiKit.button("Voltar", Vector2(200, 72), false, 23)
	x0.pressed.connect(_fecha)
	pe.add_child(x0)
	var trava := Guilda.trava(m, esc)
	var ir := UiKit.button("Partir  (%d selos · %s)" % [int(d["salario"]), Guilda.tempo(Guilda.dura(m))], Vector2(520, 78), true, 25)
	ir.name = "Partir"
	ir.disabled = trava != ""
	ir.pressed.connect(_parte.bind(m, esc, moch))
	pe.add_child(ir)
	if trava != "":
		v.add_child(UiKit.wrap(UiKit.ink(trava, 17, Color("a8501a")), 780.0))
	_passa(fl)
	_passa(lm)


func _fecha() -> void:
	if folha:
		folha.queue_free()
		folha = null


func _parte(m: String, esc: Array, moch: Array) -> void:
	if ocupado:
		return
	if not Guilda.parte(m, esc, moch):
		Sfx.play("nope")
		return
	ocupado = true
	_fecha()
	Guilda.e()["vistos"]["partida"] = 1
	Guilda.salva()
	Sfx.play("whoosh", 0.8)
	aba = "missoes"
	for g in gente.duplicate():
		if g["id"] in esc:
			gente.erase(g)
			g["node"].queue_free()
			if is_instance_valid(g.get("tag")):
				g["tag"].queue_free()
	var r := ""
	if not quieto():
		if not Guilda.e()["vistos"].has("espera"):
			Guilda.e()["vistos"]["espera"] = 1
			Guilda.salva()
			_avisa_espera()
		r = await Mapa.ida(self, m)
	ocupado = false
	if r == "lutar":
		main.goto_guilda_luta(m)
		return
	_atualiza()


func _avisa_espera() -> void:
	await get_tree().create_timer(4.2).timeout
	await _guia([{"title": "Eles estão na estrada", "art": _figura("v_torre_1"), "text": "O tempo corre de verdade, até com o jogo fechado. Você pode ver no mapa por onde eles andam.\n\nQuando chegarem, a equipe espera o tempo que for preciso." + ("\n\nNesta versão de teste, o botão \"DEV: chegar já\" pula a espera." if dev() else "")}])


# ---------------- resultado ----------------

func _resultado(f: Dictionary) -> void:
	var res: Dictionary = f["res"]
	var ok := [false]
	var l := CanvasLayer.new()
	l.layer = 20
	add_child(l)
	var r := Control.new()
	r.theme = UiKit.get_theme()
	l.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(r, 0.66)
	var w := UiKit.window("Missão cumprida!", 800, "gold", 42)
	UiKit.center_in(r, w).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(w)
	v.add_theme_constant_override("separation", 14)
	var d: Dictionary = Guilda.MISSOES[f["missao"]]
	var ds := ["Vencer", "Sem usar poderes" + (" (vale a partir da próxima)" if res["primeira"] else ""), str(d["desafio"])]
	for i in 3:
		var fez := bool(f["est"][i])
		v.add_child(UiKit.ink(("★  " if fez else "☆  ") + ds[i], 23, Color("9a6a10") if fez else UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, fez))
	var fl := UiKit.hbox(26)
	fl.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(fl)
	for k in res["itens"]:
		var q := VBoxContainer.new()
		q.add_child(Art.rect(str(Guilda.MAT[k][1]), Vector2(92, 92)))
		q.add_child(UiKit.ink("+%d" % int(res["itens"][k]), 24, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
		fl.add_child(q)
	var nt := []
	for x in res["sobe"]:
		nt.append("%s subiu para o nível %d!" % [Guilda.HEROIS[x]["nome"], Guilda.nivel(x)])
	for x in res["oficio"]:
		nt.append("%s melhorou no ofício: %s nível %d." % [Guilda.HEROIS[x]["nome"], Guilda.PROF[Guilda.HEROIS[x]["prof"]]["nome"], Guilda.oficio(x)])
	for q in res["lacos"]:
		nt.append("%s e %s ficaram mais próximos ♥%d" % [Guilda.HEROIS[q[0]]["nome"], Guilda.HEROIS[q[1]]["nome"], Guilda.laco(q[0], q[1])])
	for s in nt.slice(0, 6):
		v.add_child(UiKit.wrap(UiKit.ink(s, 19, UiKit.INK), 700.0))
	var b := UiKit.button("Ótimo!", Vector2(420, 78), true, 30)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): ok[0] = true)
	v.add_child(b)
	UiKit.pop_in(w)
	Sfx.play("win")
	while not ok[0] and is_inside_tree():
		await get_tree().process_frame
	l.queue_free()
	_atualiza(true)


# ---------------- visita à porta ----------------

func _mostra_visita() -> void:
	if porta:
		porta.queue_free()
		porta = null
	var id := Guilda.visita()
	if id == "" or Guilda.todos().is_empty():
		return
	porta = UiKit.button("Alguém bate à porta!", Vector2(400, 80), true, 25)
	porta.name = "Porta"
	porta.position = Vector2(250, TOPO + 14)
	root.add_child(porta)
	UiKit.pulse(porta)
	porta.pressed.connect(func():
		if ocupado:
			return
		ocupado = true
		porta.visible = false
		await Cena.chegada(self, [id])
		Guilda.entra(id)
		ocupado = false
		_monta_cena()
		_atualiza(true)
		var h: Dictionary = Guilda.HEROIS[id]
		var p: Dictionary = Guilda.PROF[h["prof"]]
		await _guia([{"title": "%s entrou para a guilda!" % h["nome"], "art": _apresenta(id), "text": "%s: %s\n%s: %s\n\nOfício: %s. %s" % [h["p1"][0], h["p1"][1], h["p2"][0], h["p2"][1], p["nome"], p["diz"]]}])
		_mostra_visita()
		_novidades())


func _apresenta(id: String) -> Control:
	var h := UiKit.hbox(30)
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.add_child(GUi.retrato(id, 180))
	var p := Art.rect("pg_" + id, Vector2(140, 140))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(p)
	return h


# ---------------- aba Heróis ----------------

func _lista_herois() -> void:
	for x in Guilda.todos():
		lista.add_child(_carta_heroi(x))
	var falta: int = Guilda.ORDEM.size() - Guilda.todos().size()
	if falta > 0:
		lista.add_child(UiKit.wrap(UiKit.label("Mais %d vão bater à porta conforme a guilda cumprir missões." % falta, 18, Color(1, 1, 1, 0.6), 3), 840.0))


func _carta_heroi(x: String) -> Control:
	var h: Dictionary = Guilda.HEROIS[x]
	var p := UiKit.panel(Vector2(CARD, 0))
	p.name = "Heroi_" + x
	var v := _col(8)
	p.add_child(v)
	var l := UiKit.hbox(16, false)
	v.add_child(l)
	l.add_child(GUi.retrato(x, 132))
	var t := _col(2)
	l.add_child(t)
	var l1 := UiKit.hbox(12, false)
	t.add_child(l1)
	l1.add_child(UiKit.label(str(h["nome"]), 28, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	l1.add_child(UiKit.label(str(h["titulo"]), 19, UiKit.CREAM, 4))
	l1.add_child(GUi.etiqueta(h["papel"], 20))
	l1.add_child(_sep())
	l1.add_child(UiKit.label("Nível %d" % Guilda.nivel(x), 22, UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	var n := Guilda.nivel(x)
	var bar := Widgets.bar(Vector2(560, 30), h["cor"])
	bar.max_v = float(Guilda.xp_ate(n + 1) - Guilda.xp_ate(n)) if n < Guilda.NIVEL_MAX else 1.0
	bar.set_value(float(int(Guilda.h(x)["xp"]) - Guilda.xp_ate(n)) if n < Guilda.NIVEL_MAX else 1.0, true)
	t.add_child(bar)
	var of: Dictionary = Guilda.PROF[h["prof"]]
	t.add_child(UiKit.wrap(UiKit.label("%s nível %d. %s" % [of["nome"], Guilda.oficio(x), of["diz"]], 17, Color("cfe8b0"), 3), 540.0))
	var pc := Art.rect("pg_" + x, Vector2(92, 92))
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(pc)
	for i in 2:
		var pw: Array = h["p1"] if i == 0 else h["p2"]
		v.add_child(UiKit.wrap(UiKit.label("%s  %s: %s" % ["1 " if i == 0 else "2 ", str(pw[0]).trim_suffix("!"), pw[1]], 18, UiKit.CREAM, 3), 830.0))
	var tl: Dictionary = Guilda.h(x)["tal"]
	for q in tl:
		var o: Array = Guilda.opcoes(x, int(q))[int(tl[q])]
		v.add_child(UiKit.label("✦ %s. %s" % [o[0], o[1]], 17, Color("ffe08a"), 3))
	var lc := Guilda.todos().filter(func(y): return y != x and Guilda.laco(x, y) > 0).map(func(y): return "%s ♥%d" % [Guilda.HEROIS[y]["nome"], Guilda.laco(x, y)])
	if not lc.is_empty():
		v.add_child(UiKit.label("Laços: " + "  ".join(lc), 17, Color("ffc0d8"), 3))
	var np := int(Guilda.h(x)["papo"])
	v.add_child(UiKit.label("Caderno: %d de 5 conversas" % np, 18, Color("ffd9a0"), 4, HORIZONTAL_ALIGNMENT_LEFT, true))
	for i in np:
		v.add_child(UiKit.wrap(UiKit.label("%s %s" % [Papo.CONVERSA[x][i]["nota"], Papo.efeito(x, i, Guilda.nomes)], 16, Color("e8d8c0"), 3), 830.0))
	if Guilda.papo_pronto(x):
		var cv := UiKit.button("Conversar na fogueira", Vector2(420, 68), true, 22)
		cv.name = "Papo_" + x
		cv.pressed.connect(_conversa.bind(x))
		v.add_child(cv)
	elif np < 5:
		v.add_child(UiKit.label("Próxima conversa: nível %d" % (np + 1) if Guilda.nivel(x) < np + 1 else "Quer conversar de novo mais tarde.", 16, Color(1, 1, 1, 0.6), 3))
	var est := UiKit.label("", 17, Color("ffd0a0"), 3)
	v.add_child(est)
	var at := func():
		var s := Guilda.descansa_em(x)
		est.visible = s > 0 or Guilda.fora(x)
		est.text = "Em missão." if Guilda.fora(x) else "Cansado por mais " + Guilda.tempo(s) + "."
	at.call()
	relogios.append([est, at])
	for q in Guilda.talentos_livres(x):
		var ln := UiKit.hbox(10, false)
		v.add_child(UiKit.label("Promoção! Escolha um talento:", 20, Color("ffe08a"), 4, HORIZONTAL_ALIGNMENT_LEFT, true))
		v.add_child(ln)
		var ops := Guilda.opcoes(x, q)
		for i in 2:
			var b := UiKit.button("", Vector2(412, 112), i == 0, 18)
			b.name = "Talento_%s_%d" % [x, i]
			var tx := UiKit.label("%s\n%s" % [ops[i][0], ops[i][1]], 18, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
			tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_child(tx)
			tx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tx.offset_left = 12
			tx.offset_right = -12
			tx.offset_bottom = -8
			tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.pressed.connect(func():
				Guilda.escolhe(x, q, i)
				Sfx.play("upgrade")
				fx.sparkles(b.get_global_rect().get_center(), Color("ffe08a"), 24, 160)
				_atualiza())
			ln.add_child(b)
		break
	return p


# ---------------- aba Casa: despensa, descanso e ordem do dia ----------------

func _lista_casa() -> void:
	# despensa
	var p := UiKit.panel(Vector2(CARD, 0))
	var v := _col(8)
	p.add_child(v)
	v.add_child(UiKit.label("Despensa", 24, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	for k in Guilda.ITENS + Guilda.COLETA:
		var c := VBoxContainer.new()
		c.custom_minimum_size = Vector2(90, 0)
		c.add_theme_constant_override("separation", 0)
		var ic := Art.rect(str(Guilda.MAT[k][1]), Vector2(64, 64))
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(ic)
		var cheio := Guilda.tem_mat(k) >= Guilda.cabe(k)
		c.add_child(UiKit.label("%d/%d" % [Guilda.tem_mat(k), Guilda.cabe(k)], 18, Color("ffb45a") if cheio else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_CENTER, true))
		g.add_child(c)
	v.add_child(UiKit.wrap(UiKit.label("Nada estraga. Reerguer a Cozinha aumenta o espaço.", 16, Color(1, 1, 1, 0.6), 3), 820.0))
	lista.add_child(p)
	# descanso
	if not Guilda.cansados().is_empty():
		lista.add_child(_carta_descanso())
	for x in Guilda.todos():
		lista.add_child(_carta_tarefa(x))


func _carta_descanso() -> Control:
	var p := UiKit.panel(Vector2(CARD, 0))
	p.name = "Descanso"
	var h := UiKit.hbox(12, false)
	p.add_child(h)
	var t := _col(2)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	var n := Guilda.cansados().size()
	t.add_child(UiKit.label("Descanso rápido", 23, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	var r := Guilda.anuncios_restam()
	t.add_child(UiKit.wrap(UiKit.label("Assista a um vídeo e tire %d min do descanso de %s. Restam %d hoje." % [Guilda.SEG_ANUNCIO / 60, "quem está cansado" if n == 1 else "todos os %d cansados" % n, r] if r > 0 else "Os vídeos de hoje acabaram. Amanhã tem mais.", 17, UiKit.CREAM, 3), 480.0))
	if r > 0:
		var b := UiKit.video_button("-%d min" % (Guilda.SEG_ANUNCIO / 60), Vector2(300, 84))
		b.name = "VideoDescanso"
		b.disabled = not Ads.ready()
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			if ocupado:
				return
			ocupado = true
			var ok: bool = await Ads.rewarded("descanso")
			ocupado = false
			if ok:
				Guilda.descanso_anuncio()
				Sfx.play("heal")
				fx.sparkles(Vector2(450, CENA_H + 260), Color("a8e8ff"), 30, 260, 1.2)
				fx.text(Vector2(450, CENA_H + 240), "-%d min de descanso!" % (Guilda.SEG_ANUNCIO / 60), Color("bfeaff"), 40, 1.6)
			_atualiza())
		h.add_child(b)
	return p


func _carta_tarefa(x: String) -> Control:
	var hd: Dictionary = Guilda.HEROIS[x]
	var p := UiKit.panel(Vector2(CARD, 0))
	p.name = "Tarefa_" + x
	var h := UiKit.hbox(14, false)
	p.add_child(h)
	h.add_child(GUi.retrato(x, 100, Guilda.fora(x)))
	var t := _col(3)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	var l := UiKit.hbox(10, false)
	t.add_child(l)
	l.add_child(UiKit.label(str(hd["nome"]), 24, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	l.add_child(UiKit.label("%s nível %d" % [Guilda.PROF[hd["prof"]]["nome"], Guilda.oficio(x)], 17, Color("cfe8b0"), 4))
	var est := UiKit.label("", 18, UiKit.CREAM, 4, HORIZONTAL_ALIGNMENT_LEFT, true)
	t.add_child(UiKit.wrap(est, 440.0))
	if Guilda.fora(x):
		est.text = "Em missão."
		return p
	var tf := str(Guilda.h(x)["tar"])
	var bar := Widgets.bar(Vector2(440, 24), hd["cor"])
	bar.show_text = false
	bar.max_v = 1.0
	t.add_child(bar)
	var at := func():
		var s := Guilda.descansa_em(x)
		var cic := Guilda.ciclo(x, tf)
		var falta := maxi(0, int(Guilda.h(x)["t0"]) + cic - Guilda.agora())
		var pr := Guilda.parado(x)
		if s > 0 and Guilda.h(x)["dorme"]:
			est.text = "Descansando: pronto em %s" % Guilda.tempo(s)
			bar.set_value(1.0 - float(s) / maxf(1.0, Guilda.seg_descanso(Guilda.em_casa()) / 2.0), true)
		elif pr != "":
			est.text = "%s. Parado: %s" % [Guilda.nome_tarefa(tf), pr]
			bar.set_value(0.0, true)
		else:
			est.text = "%s · %s" % [Guilda.nome_tarefa(tf), Guilda.tempo(falta)] + (" · cansado por %s" % Guilda.tempo(s) if s > 0 else "")
			bar.set_value(1.0 - float(falta) / cic, true)
		est.add_theme_color_override("font_color", Color("ffb08a") if pr != "" and not Guilda.h(x)["dorme"] else UiKit.CREAM)
	at.call()
	relogios.append([est, at])
	var bs := VBoxContainer.new()
	bs.add_theme_constant_override("separation", 6)
	bs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bs)
	var b := UiKit.button("Mudar tarefa", Vector2(220, 60), true, 20)
	b.name = "Mudar_" + x
	b.pressed.connect(_ordem.bind(x))
	bs.add_child(b)
	if Guilda.descansa_em(x) > 0:
		var dorme: bool = Guilda.h(x)["dorme"]
		var d := UiKit.button("Trabalhar já" if dorme else "Descansar 2x", Vector2(220, 54), false, 18)
		d.name = "Dorme_" + x
		d.pressed.connect(func():
			Guilda.dorme(x, not dorme)
			_atualiza())
		bs.add_child(d)
	return p


## Folha da ordem do dia: o que este herói faz em casa.
func _ordem(x: String) -> void:
	if folha or ocupado:
		return
	Sfx.play("click")
	var j := _janela("O que %s vai fazer?" % Guilda.HEROIS[x]["nome"], 868, "gold", 30)
	folha = j["camada"]
	var v: VBoxContainer = j["v"]
	v.add_child(UiKit.wrap(UiKit.ink("★ é o ofício: metade do tempo. O tempo vale para cada unidade.", 18, UiKit.INK_SOFT), 780.0))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	var tarefas := Guilda.tarefas()
	tarefas.sort_custom(func(a, b): return Guilda.especialista(x, a) and not Guilda.especialista(x, b))
	for t in tarefas:
		var esp := Guilda.especialista(x, t)
		var b := UiKit.button("", Vector2(395, 110), t == str(Guilda.h(x)["tar"]), 18)
		b.name = "Faz_" + str(t)
		var ic := Art.rect(str(Guilda.MAT[t][1]) if Guilda.MAT.has(t) else "ui_espada", Vector2(72, 72))
		ic.position = Vector2(12, 14)
		b.add_child(ic)
		var nm := UiKit.label(("★ " if esp else "") + Guilda.nome_tarefa(t), 19, Color("ffe08a") if esp else Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
		nm.position = Vector2(94, 8)
		b.add_child(nm)
		var sub := "%s · " % Guilda.tempo(Guilda.ciclo(x, t))
		if t == "treina":
			sub += "+%d de exp." % Guilda.xp_treino()
		elif t == "obra":
			sub += "+1 na obra"
		else:
			sub += "tem %d/%d" % [Guilda.tem_mat(t), Guilda.cabe(t)]
		var sl := UiKit.label(sub, 16, Color("fff0d0"), 5)
		sl.position = Vector2(94, 36)
		b.add_child(sl)
		if Guilda.ITEM.has(t):
			var cx := UiKit.hbox(4, false)
			cx.position = Vector2(94, 66)
			for k in Guilda.ITEM[t]["custo"]:
				cx.add_child(Art.rect(str(Guilda.MAT[k][1]), Vector2(30, 30)))
				var falta: bool = Guilda.tem_mat(k) < int(Guilda.ITEM[t]["custo"][k])
				cx.add_child(UiKit.label(str(Guilda.ITEM[t]["custo"][k]) + "  ", 17, Color("ff9a8a") if falta else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
			b.add_child(cx)
		b.pressed.connect(func():
			Guilda.manda(x, t)
			Sfx.play("upgrade", 1.2, -6.0)
			_fecha()
			_atualiza())
		g.add_child(b)
	var f := UiKit.button("Voltar", Vector2(260, 68), false, 23)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	f.pressed.connect(_fecha)
	v.add_child(f)


# ---------------- aba Pedidos: visitante, encomendas e mercador ----------------

func _lista_pedidos() -> void:
	if Guilda.vitorias() < 1:
		var q := UiKit.panel(Vector2(CARD, 0))
		q.add_child(UiKit.wrap(UiKit.label("Os vizinhos ainda não conhecem a guilda. Cumpra a primeira missão e eles começam a pedir ajuda.", 20, UiKit.CREAM, 4), 820.0))
		lista.add_child(q)
		return
	var vi := Guilda.visitante()
	if vi >= 0:
		lista.add_child(_carta_visitante(vi))
	var ps := Guilda.pedidos()
	for i in 3:
		lista.add_child(_carta_pedido(i, ps[i]))
	lista.add_child(_carta_mercador())


func _carta_visitante(vi: int) -> Control:
	var d: Array = Guilda.VISITA[vi]
	var p := UiKit.panel(Vector2(CARD, 0))
	p.name = "Visitante"
	var v := _col(8)
	p.add_child(v)
	v.add_child(UiKit.label("Visita: " + str(d[0]), 24, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(UiKit.wrap(UiKit.label("“%s”" % d[1], 20, UiKit.CREAM, 3), 820.0))
	var ln := UiKit.hbox(10, false)
	v.add_child(ln)
	for i in 2:
		var o: Array = d[2 + i]
		var tem: bool = o[1].keys().all(func(k): return Guilda.tem_mat(k) >= int(o[1][k]))
		var b := UiKit.button("", Vector2(410, 122), i == 0 and tem, 20)
		b.name = "Atende_%d" % i
		b.disabled = not tem
		var nm := UiKit.label(str(o[0]), 21, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
		nm.position = Vector2(0, 10)
		nm.size = Vector2(410, 30)
		b.add_child(nm)
		var tr := UiKit.hbox(8)
		tr.alignment = BoxContainer.ALIGNMENT_CENTER
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.position = Vector2(0, 46)
		tr.custom_minimum_size = Vector2(410, 56)
		for k in o[1]:
			tr.add_child(GUi.item(k, "-%d" % int(o[1][k]), Guilda.tem_mat(k) < int(o[1][k]), 44.0))
		tr.add_child(UiKit.label("▸" if not o[1].is_empty() else "", 26, UiKit.CREAM, 5))
		for k in o[2]:
			tr.add_child(GUi.item(k, "+%d" % int(o[2][k]), false, 44.0))
		b.add_child(tr)
		b.pressed.connect(func():
			if not Guilda.atende(i):
				Sfx.play("nope")
				return
			Sfx.play("coin")
			_atualiza()
			await _guia([{"title": str(d[0]), "art": _figura(str(Guilda.MAT[o[2].keys()[0]][1])), "text": "“%s”" % o[3]}]))
		ln.add_child(b)
	return p


func _carta_pedido(i: int, d: Dictionary) -> Control:
	var p := UiKit.panel(Vector2(CARD, 0))
	p.name = "Pedido_%d" % i
	var h := UiKit.hbox(14, false)
	p.add_child(h)
	if d.has("em"):
		var l := UiKit.label("", 19, Color(1, 1, 1, 0.65), 4)
		l.custom_minimum_size = Vector2(0, 54)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
		var at := func():
			var s := maxi(0, int(d["em"]) - Guilda.agora())
			l.text = "Próxima encomenda em %s." % Guilda.tempo(s)
			if s <= 0 and not ocupado and not folha:
				_atualiza.call_deferred()
		at.call()
		relogios.append([l, at])
		return p
	var k: String = d["k"]
	var ic := Art.rect(str(Guilda.MAT[k][1]), Vector2(92, 92))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var t := _col(2)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	var tem := Guilda.tem_mat(k) >= int(d["n"])
	t.add_child(UiKit.label("%s  %d/%d" % [Guilda.MAT[k][0], mini(Guilda.tem_mat(k), int(d["n"])), int(d["n"])], 23, UiKit.GOLD if tem else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	t.add_child(UiKit.wrap(UiKit.label("%s: “%s”" % [Guilda.QUEM[int(d["quem"])], Guilda.MOTIVO[k][int(d["por"])]], 18, UiKit.CREAM, 3), 430.0))
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 4)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c)
	var b := UiKit.button("", Vector2(230, 70), tem, 22)
	b.name = "Entrega_%d" % i
	b.disabled = not tem
	var bx := UiKit.hbox(6)
	bx.alignment = BoxContainer.ALIGNMENT_CENTER
	bx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(bx)
	bx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bx.offset_bottom = -8
	bx.add_child(UiKit.label("Entregar", 20, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_LEFT, true))
	bx.add_child(GUi.item("selo", "+%d" % int(d["paga"]), false, 42.0))
	b.pressed.connect(func():
		var g := Guilda.entrega(i)
		if g > 0:
			Sfx.play("coin")
			fx.sparkles(b.get_global_rect().get_center(), Color("ffe08a"), 24, 140, 1.0)
			fx.text(b.get_global_rect().get_center() + Vector2(-60, -50), "+%d selos" % g, Color("ffe08a"), 36, 1.4)
			_atualiza())
	c.add_child(b)
	var n := UiKit.button("Recusar", Vector2(230, 48), false, 17)
	n.pressed.connect(func():
		Guilda.recusa(i)
		_atualiza())
	c.add_child(n)
	return p


func _carta_mercador() -> Control:
	var p := UiKit.panel(Vector2(CARD, 0))
	p.name = "Mercador"
	var v := _col(8)
	p.add_child(v)
	v.add_child(UiKit.label("Mercador", 24, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(UiKit.wrap(UiKit.label("Compra o que sobra e vende o que falta. As encomendas pagam melhor.", 18, UiKit.CREAM, 3), 820.0))
	for k in Guilda.COLETA:
		var h := UiKit.hbox(12, false)
		v.add_child(h)
		var it := GUi.item(k, "%d/%d" % [Guilda.tem_mat(k), Guilda.cabe(k)], false, 54.0)
		it.custom_minimum_size = Vector2(170, 0)
		h.add_child(it)
		h.add_child(_sep())
		for q in 2:
			var preco := Guilda.preco_venda(k) if q == 0 else Guilda.preco_compra(k)
			var b := UiKit.button("", Vector2(300, 62), false, 19)
			b.name = ("Vende_" if q == 0 else "Compra_") + k
			b.disabled = Guilda.tem_mat(k) <= 0 if q == 0 else (Guilda.tem_mat(k) >= Guilda.cabe(k) or Guilda.tem_mat("selo") < preco)
			var bx := UiKit.hbox(6)
			bx.alignment = BoxContainer.ALIGNMENT_CENTER
			bx.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(bx)
			bx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			bx.offset_bottom = -8
			bx.add_child(UiKit.label("Vender 1" if q == 0 else "Comprar 1", 19, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_LEFT, true))
			bx.add_child(GUi.item("selo", ("+%d" if q == 0 else "-%d") % preco, false, 36.0))
			b.pressed.connect(func():
				if (Guilda.vende(k) if q == 0 else Guilda.compra(k)):
					Sfx.play("coin", 1.1, -4.0)
				_atualiza())
			h.add_child(b)
	return p


# ---------------- aba Obras ----------------

func _lista_salas() -> void:
	var p0 := UiKit.panel(Vector2(CARD, 0))
	var v0 := _col(6)
	p0.add_child(v0)
	v0.add_child(UiKit.label("Pedravale de pé: %d%%" % int(round(Guilda.erguido() * 100)), 24, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	var bar := Widgets.bar(Vector2(820, 32), Color("e8a83a"))
	bar.max_v = 1.0
	bar.show_text = false
	bar.set_value(Guilda.erguido(), true)
	v0.add_child(bar)
	lista.add_child(p0)
	for id in Guilda.SALAS:
		lista.add_child(_carta_sala(id))


func _carta_sala(id: String) -> Control:
	var d: Dictionary = Guilda.SALAS[id]
	var lv := Guilda.sala(id)
	var mx := int(d["max"])
	var p := UiKit.panel(Vector2(CARD, 0))
	p.name = "Sala_" + id
	var h := UiKit.hbox(16, false)
	p.add_child(h)
	var pic := Art.rect(str(d["art"]) + str(lv), Vector2(170, 164))
	if lv == 0:
		pic.modulate = Color(0.6, 0.52, 0.5)
	h.add_child(pic)
	var v := _col(4)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.label("%s  %s" % [d["nome"], "●".repeat(lv) + "○".repeat(mx - lv)], 23, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(UiKit.wrap(UiKit.label("Hoje: " + str(d["niveis"][lv]), 18, UiKit.CREAM, 3), 620.0))
	if lv >= mx:
		v.add_child(UiKit.label("Completa", 20, Color("9be3a0"), 4))
		return p
	v.add_child(UiKit.wrap(UiKit.label("Depois: " + str(d["niveis"][lv + 1]), 18, Color("9be3a0"), 3), 620.0))
	var ln := UiKit.hbox(8, false)
	v.add_child(ln)
	var c := Guilda.custo_sala(id)
	for k in c:
		ln.add_child(GUi.item(k, "%d/%d" % [Guilda.tem_mat(k), int(c[k])], Guilda.tem_mat(k) < int(c[k]), 34.0))
	ln.add_child(_sep())
	var ok := _pode_subir(id)
	var b := UiKit.button("Reerguer" if lv == 0 else "Melhorar", Vector2(158, 62), ok, 19)
	b.name = "Sobe_" + id
	b.disabled = not ok
	b.pressed.connect(_sobe.bind(id))
	ln.add_child(b)
	return p


func _sobe(id: String) -> void:
	if not Guilda.sobe_sala(id):
		Sfx.play("nope")
		return
	Sfx.play("thud", 0.9)
	Sfx.play("upgrade")
	var s: Sprite2D = predios[id]
	var c := s.position
	fx.dust(c + Vector2(0, 60), 18, 150, 46, 1.0)
	fx.sparkles(c, Color("ffe7a0"), 26, 150)
	_monta_cena()
	s = predios[id]
	var e := s.scale
	s.scale = e * Vector2(1.18, 0.7)
	s.create_tween().tween_property(s, "scale", e, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_atualiza()


# ---------------- atalhos de teste ----------------

func _dev() -> void:
	var l := CanvasLayer.new()
	l.layer = 30
	add_child(l)
	var r := Control.new()
	r.theme = UiKit.get_theme()
	l.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(r, 0.66)
	var w := UiKit.window("Atalhos de teste", 700, "wood", 32)
	UiKit.center_in(r, w).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(w)
	v.add_theme_constant_override("separation", 12)
	var ops := [
		["Ninguém cansado", func(): Guilda.descansa_ja()],
		["Todas as viagens chegam já", func():
			for m in Guilda.LISTA:
				Guilda.apressa(m)],
		["Passar 1 hora na casa", func():
			for x in Guilda.todos():
				Guilda.h(x)["t0"] = int(Guilda.h(x)["t0"]) - 3600
				Guilda.h(x)["cansa"] = maxi(0, int(Guilda.h(x)["cansa"]) - 3600)
				Guilda.h(x)["papo_em"] = 0
			for q in Guilda.e()["pedidos"]:
				if q.has("em"):
					q["em"] = 0
			Guilda.e()["visitante"]["em"] = 0
			Guilda.salva()],
		["+100 selos, materiais e itens", func():
			Guilda.ganha("selo", 100)
			Guilda.ganha("obra", 10)
			for k in Guilda.COLETA + Guilda.ITENS:
				Guilda.ganha(k, 6)
			Guilda.salva()],
		["Trazer os 6 heróis", func():
			for x in Guilda.ORDEM:
				if not Guilda.tem(x):
					Guilda.entra(x)],
		["+1 nível para todos", func():
			for x in Guilda.todos():
				Guilda.h(x)["xp"] = maxi(int(Guilda.h(x)["xp"]), Guilda.xp_ate(mini(Guilda.NIVEL_MAX, Guilda.nivel(x) + 1)))
			Guilda.salva()],
		["Recomeçar a guilda do zero", func(): Guilda.zera()],
	]
	for o in ops:
		var b := UiKit.button(str(o[0]), Vector2(600, 68), false, 22)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			ocupado = true      # quem faz as contas é a tela nova
			o[1].call()
			l.queue_free()
			main.goto_guilda())
		v.add_child(b)
	var f := UiKit.button("Fechar", Vector2(300, 66), true, 24)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	f.pressed.connect(l.queue_free)
	v.add_child(f)
	UiKit.pop_in(w)
