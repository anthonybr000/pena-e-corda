extends Node2D
## A guilda: o mapa da casa dos Vigias, com as construções espalhadas e quem está em cada canto.
## Tocar num lugar entra nele (guilda_lugar.gd). Aqui ficam o topo, as folhas (missões, preparo, heróis,
## encomendas, despensa) e o roteiro de chegadas, aulas e avisos.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/art.gd")
const Guide = preload("res://scripts/guide.gd")
const Foco = preload("res://scripts/foco.gd")
const Lay = preload("res://scripts/lay.gd")
const Guilda = preload("res://scripts/guilda.gd")
const GUi = preload("res://scripts/guilda_ui.gd")
const Cena = preload("res://scripts/guilda_cena.gd")
const Mapa = preload("res://scripts/guilda_mapa.gd")
const Papo = preload("res://scripts/guilda_papo.gd")
const Lugar = preload("res://scripts/guilda_lugar.gd")
const Heroi = preload("res://scripts/guilda_heroi.gd")

const PE := 100.0             # rodapé
const FAIXA := 118.0          # o que está acontecendo agora
const MAPA := Vector2(900, 1320)

var main: Node
var params := {}
var ui: CanvasLayer
var root: Control
var topo: Control
var titulo: Label
var rec: HBoxContainer
var fx: Node2D
var palco: Node2D
var pinos: Control            # os lugares, por cima do mapa
var faixa: HBoxContainer
var bts := {}
var lugar: CanvasLayer        # lugar aberto (guilda_lugar.gd)
var TOPO := 124.0
var relogios: Array = []      # [nó, Callable] a cada segundo
var folha: CanvasLayer
var refaz := Callable()       # monta de novo a folha aberta
var ocupado := false
var _ganhos := {}             # o que renderam enquanto você esteve fora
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
	TOPO = Lay.top() + 112.0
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
	fl.layer = 18
	add_child(fl)
	fx = Fx.new()
	fl.add_child(fx)
	_monta_mapa()
	_monta_topo()
	Sfx.play_music("calm")
	_atualiza()
	if Guilda.festa():
		_fogos()
	_roteiro.call_deferred()


# ---------------- roteiro: chegadas, fim de missão e aulas ----------------

func _roteiro() -> void:
	if quieto():
		return
	ocupado = true
	if params.has("fim"):
		var f: Dictionary = params["fim"]
		await Cena.fim(self, f)
		await _resultado(f)
	if Guilda.todos().is_empty():
		await _guia([{"title": "A casa dos Vigias", "art": _figura("v_torre_0"), "text": "Perto de Pedravale há uma ruína que ninguém reergueu. Seis Vigias moravam ali, e Oren era um deles.\n\nHoje tem fumaça saindo da lareira."}])
		await Cena.chegada(self, ["kaia", "toras", "mirela"])
		for x in ["kaia", "toras", "mirela"]:
			Guilda.entra(x)
		_atualiza()
		await _guia([
			{"title": "A guilda abriu!", "art": _figura("v_torre_1"), "text": "Vizinhos mandam pedidos. Você escolhe três heróis, eles viajam até o lugar, e você luta com os três."},
			{"title": "Uma coisa de cada vez", "art": _figura("v_estalagem_0"), "text": "Conforme você avança na campanha, chegam missões novas. Com o que elas rendem, a casa volta a ficar de pé.\n\nPasse aqui quando quiser: nada expira."}])
	ocupado = false
	if Guilda.vitorias() == 0 and Guilda.e()["viagens"].is_empty() and lugar == null and not Guilda.vistos("partida"):
		await _foca(func(): return _pino("salao"), "O Salão é onde se decidem as missões. Toque para entrar.", func(): return lugar != null)
		return
	await _contas()
	if not _mostra_visita():
		await _aulas()


## Um passo de aula com alvo que pode sumir.
func _foca(alvo: Callable, txt: String, feito: Callable) -> void:
	if quieto():
		return
	await Foco.passo(self, {"txt": txt, "feito": feito, "alvo": func() -> Rect2:
		var c: Control = alvo.call()
		return c.get_global_rect() if is_instance_valid(c) and c.is_inside_tree() else Rect2(450, 900, 0, 0)})


## Fogos discretos nos dias da festa.
func _fogos() -> void:
	var tm := Timer.new()
	tm.wait_time = 2.4
	tm.autostart = true
	add_child(tm)
	tm.timeout.connect(func():
		if ocupado or folha or lugar:
			return
		var p := Vector2(randf_range(90, 810), TOPO + randf_range(50, 300))
		var c: Color = [Color("ffd84a"), Color("ff7a9a"), Color("7ad0ff"), Color("b0f090")].pick_random()
		fx.burst(p, c, 20, 300, 9, 0.9)
		fx.sparkles(p, c.lightened(0.4), 12, 90, 1.3))


func _pino(id: String) -> Control:
	return pinos.get_node_or_null("Lugar_" + id)


## O que rendeu fora daqui: o trabalho da casa e os chefes da campanha.
func _contas() -> void:
	if quieto():
		return
	if not _ganhos["itens"].is_empty() or not _ganhos["xp"].is_empty():
		await _resumo(_ganhos)
		_ganhos = {"itens": {}, "xp": {}, "sobe": [], "oficio": []}
	if Guilda.vitorias() < 1:
		return
	if Guilda.flor_do_dia():
		Guilda.salva()
		fx.text(Vector2(450, TOPO + 180), "A flor da Mirela: +1 antídoto", Color("b8f0a8"), 32, 2.2, Vector2(0, -30))
		Sfx.play("chime")
	var at := Guilda.atrasados()
	if at > 0:
		Guilda.salva()
		_atualiza()
		await _guia([{"title": tr("Selos da campanha: +%d") % at, "art": _figura("it_selo"), "text": "Os chefes que você já venceu na campanha também pagam a guilda.\n\nDaqui em diante, cada chefe novo vale 25 selos, e um dos presentes da semana também traz selos."}])
	if Guilda.fase() >= 105 and not Guilda.vistos("abrigo") and Guilda.sala("aloj") >= 1:
		_viu("abrigo")
		await _guia([{"title": "Teto para mais gente", "art": _figura("v_estalagem_2"), "text": "Pedravale queimou, mas a casa dos Vigias fica longe do fogo. Alguns vizinhos dormiram aqui naquela noite.\n\nDona Celina trouxe a panela dela. A sopa melhorou."}])


func _viu(k: String) -> void:
	Guilda.e()["vistos"][k] = 1
	Guilda.salva()


## Aulas do mapa, uma por visita: a primeira obra, a construção nova e a primeira conversa.
func _aulas() -> void:
	if quieto() or ocupado or folha or lugar or Guilda.vitorias() < 1:
		return
	if not Guilda.vistos("obra") and Guilda.sala("cozinha") == 0:
		_viu("obra")
		await _guia([{"title": "Hora de reerguer", "art": _figura("v_curral_1"), "text": "Já dá para começar a primeira obra: a Cozinha.\n\nObras levam tempo, como as missões. Enquanto uma corre, a outra também."}, {"title": "Cada missão, um material", "art": _figura(Guilda.MAT["la"][1]), "text": "A equipe voltou com Lã do Vale. Ela só existe na missão do celeiro.\n\nCada missão tem o seu material, e cada obra pede os dela. Repita a missão certa para juntar o que falta."}])
		await _foca(func(): return _pino("cozinha"), "Esta é a velha cozinha. Toque para ver de perto.", func(): return lugar != null)
		return
	if Guilda.vistos("ordem") and not Guilda.vistos("reuniao"):
		await _foca(func(): return _pino("salao"), "Agora todos podem trabalhar. As tarefas se combinam no Salão.", func(): return lugar != null)
		return
	if Guilda.chama() != "" and not Guilda.vistos("papo"):
		_viu("papo")
		var q := Guilda.chama()
		await _foca(func(): return _pino("mirante"), tr("%s quer conversar no Mirante. Conhecer alguém melhor muda a luta.") % tr(Guilda.HEROIS[q]["nome"]), func(): return lugar != null)
		return
	if not Guilda.vistos("equipe2") and Guilda.equipes() == 2:
		_viu("equipe2")
		await _guia([{"title": "Duas equipes!", "art": _figura("v_torre_2"), "text": "O Salão cresceu. Agora duas missões podem correr ao mesmo tempo, se houver seis heróis descansados."}])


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
		v.add_child(UiKit.ink(tr("%s treinou: +%d de experiência") % [tr(Guilda.HEROIS[x]["nome"]), int(g["xp"][x])], 20))
	for x in g["sobe"]:
		v.add_child(UiKit.ink(tr("%s subiu para o nível %d!") % [tr(Guilda.HEROIS[x]["nome"]), Guilda.nivel(x)], 21, Color("9a6a10"), HORIZONTAL_ALIGNMENT_CENTER, true))
	for x in g["oficio"]:
		v.add_child(UiKit.ink(tr("%s melhorou no ofício: %s nível %d") % [tr(Guilda.HEROIS[x]["nome"]), tr(Guilda.PROF[Guilda.HEROIS[x]["prof"]]["nome"]), Guilda.oficio(x)], 21, Color("9a6a10"), HORIZONTAL_ALIGNMENT_CENTER, true))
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


# ---------------- mapa da guilda ----------------

## Escala (x, y) e canto do mapa na tela. Em tela alta ele estica um pouco mais na vertical.
func _mapa_em() -> Array:
	var alto := Lay.h() - Lay.bottom() - PE - FAIXA - TOPO
	var sy := maxf(1.0, alto / MAPA.y)
	var e := Vector2(minf(sy, 1.12), sy)
	return [e, Vector2((900.0 - MAPA.x * e.x) * 0.5, TOPO + (alto - MAPA.y * e.y) * 0.5)]


func _na_tela(p: Vector2) -> Vector2:
	var m := _mapa_em()
	return m[1] + p * m[0]


func _monta_mapa() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color("4f7a35")
	fundo.size = Vector2(900, Lay.h())
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(fundo)
	var m := _mapa_em()
	var s := Sprite2D.new()
	s.texture = load("res://art/guilda_local.webp")
	s.centered = false
	s.position = m[1]
	s.scale = m[0] * MAPA.x / s.texture.get_width()
	palco.add_child(s)
	pinos = Control.new()
	pinos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pinos)
	pinos.size = Vector2(900, Lay.h())


## Lugar que já dá para visitar? Aparecem aos poucos.
func aparece(id: String) -> bool:
	if Guilda.todos().is_empty():
		return false
	if Guilda.SALAS.has(id):
		return id == "salao" or Guilda.sala_aparece(id)
	if id == "mirante":
		return Guilda.vitorias() >= 3
	return Guilda.vistos("ordem")


func _monta_pinos() -> void:
	for c in pinos.get_children():
		pinos.remove_child(c)
		c.queue_free()
	var esc: float = _mapa_em()[0].x
	var nv := Guilda.novidades()
	for id in Guilda.Dados.ORD_LUGAR:
		var d: Dictionary = Guilda.LUGARES[id]
		var c := _na_tela(d["pos"])
		var on := aparece(id)
		var tam := Vector2(190, 130) * esc
		var sala: bool = Guilda.SALAS.has(id)
		var pic: TextureRect
		if sala:
			var tx := Art.tex(str(Guilda.SALAS[id]["art"]) + str(Guilda.fase_arte(id)))
			tam = Vector2.ONE * float(d["larg"]) * esc
			tam.y = tam.x * tx.get_height() / tx.get_width()
			pic = Art.rect(str(Guilda.SALAS[id]["art"]) + str(Guilda.fase_arte(id)), tam)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if Guilda.sala(id) == 0:
				pic.modulate = Color(0.72, 0.64, 0.6) if on else Color(0.5, 0.46, 0.46, 0.85)
		var b := Control.new()
		b.name = "Lugar_" + id
		b.size = tam
		b.position = c - tam * 0.5
		b.position.x = clampf(b.position.x, 4.0, 896.0 - tam.x)
		b.pivot_offset = tam * 0.5
		b.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
		pinos.add_child(b)
		if pic:
			b.add_child(pic)
		if not on:
			continue
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					b.create_tween().tween_property(b, "scale", Vector2(0.94, 0.94), 0.06)
				else:
					b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12)
					if b.get_rect().grow(20).has_point(b.position + ev.position):
						entra(id))
		# quem está lá
		var gente := Guilda.todos().filter(func(x): return Guilda.lugar_de(x) == id)
		if id == "mirante":
			gente = [Guilda.chama()] if Guilda.chama() != "" else []
		var yp := tam.y - 6.0 if sala else tam.y * 0.5 + 6.0
		var l := UiKit.label(nome_lugar(id), 21, Color("fff6dc"), 8, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.size = Vector2(260, 30)
		l.position = Vector2(clampf(tam.x * 0.5 - 130.0, 6.0 - b.position.x, 894.0 - b.position.x - 260.0), yp)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		for i in gente.size():
			var r := GUi.retrato(gente[i], 58)
			r.position = Vector2(tam.x * 0.5 + (i - (gente.size() - 1) * 0.5) * (56.0 if gente.size() < 5 else 44.0) - 29.0, yp + (30.0 if sala else -64.0))
			b.add_child(r)
		var tag := _tag_de(id, nv)
		if tag != "":
			var et := _etiqueta(tag, tag != "NOVO")
			b.add_child(et)
			et.position = Vector2(tam.x * 0.5 - et.get_combined_minimum_size().x * 0.5, 2.0 if sala else tam.y * 0.5 - 106.0)
		if Guilda.em_obra().has(id):
			var o: Dictionary = Guilda.e()["obras"][id]
			var br := Widgets.bar(Vector2(150, 24), Color("f0a83a"))
			br.show_text = false
			br.max_v = 1.0
			br.position = Vector2(tam.x * 0.5 - 75.0, 6.0)
			br.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(br)
			var at := func(): br.set_value(1.0 - float(o["resta"]) / float(o["tot"]), true)
			at.call()
			relogios.append([br, at])


func nome_lugar(id: String) -> String:
	return str(Guilda.SALAS[id]["nome"]) if Guilda.SALAS.has(id) else str(Guilda.LUGARES[id]["nome"])


## O aviso de cada lugar: uma palavra só.
func _tag_de(id: String, nv: Array) -> String:
	if Guilda.pronta(id):
		return "Pronta!"
	if id == "portao" and Guilda.sala("portao") >= 1:
		if Guilda.visitante() >= 0:
			return "Visita"
		if Guilda.pedidos().any(func(p): return p.has("k") and Guilda.tem_mat(p["k"]) >= int(p["n"])):
			return "Entregar"
	if id == "mirante" and Guilda.chama() != "":
		return "Conversar"
	if id == "salao" and nv.any(func(k): return k.begins_with("m_")):
		return "Nova missão"
	if "s_" + id in nv and not (id == "salao" and Guilda.vitorias() < 2):
		return "NOVO"
	return ""


func _etiqueta(txt: String, quente := true) -> PanelContainer:
	return UiKit.etiqueta(txt, Color("d8402e") if quente else Color("2f7ad0"))


func entra(id: String) -> void:
	if ocupado or folha or lugar:
		return
	Sfx.play("whoosh", 1.2, -8.0)
	Guilda.conferiu("s_" + id)
	lugar = Lugar.new()
	lugar.tela = self
	lugar.id = id
	add_child(lugar)
	_atualiza()


func sai_do_lugar() -> void:
	if lugar:
		lugar.queue_free()
		lugar = null
	_atualiza()
	if not _mostra_visita():
		_aulas()


# ---------------- topo, faixa e rodapé ----------------

func _monta_topo() -> void:
	var tl := CanvasLayer.new()
	tl.layer = 16
	add_child(tl)
	topo = Control.new()
	topo.theme = UiKit.get_theme()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(topo)
	topo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var y := Lay.top() + 4.0
	var f := ColorRect.new()
	f.color = Color(0.13, 0.085, 0.05, 0.94)
	f.size = Vector2(900, TOPO)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(f)
	var li := ColorRect.new()
	li.color = Color("c9a54a")
	li.position.y = TOPO - 4
	li.size = Vector2(900, 4)
	li.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(li)
	titulo = UiKit.label("", 32, UiKit.GOLD, 8, HORIZONTAL_ALIGNMENT_LEFT, true)
	titulo.position = Vector2(20, y)
	topo.add_child(titulo)
	rec = UiKit.hbox(20, false)
	rec.position = Vector2(20, y + 50)
	topo.add_child(rec)
	if dev():
		var b := GUi.bt("DEV", Vector2(110, 50), false, 19)
		b.position = Vector2(778, y + 2)
		b.pressed.connect(_dev)
		topo.add_child(b)
	# o que está acontecendo agora
	var by := Lay.h() - Lay.bottom() - PE
	var ff := ColorRect.new()
	ff.color = Color(0.13, 0.085, 0.05, 0.94)
	ff.position = Vector2(0, by - FAIXA)
	ff.size = Vector2(900, Lay.h() - by + FAIXA)
	ff.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(ff)
	var l2 := li.duplicate()
	l2.position.y = by - FAIXA
	root.add_child(l2)
	faixa = UiKit.hbox(12, false)
	faixa.position = Vector2(14, by - FAIXA + 14)
	faixa.custom_minimum_size = Vector2(872, 92)
	root.add_child(faixa)
	var x := 14.0
	for q in [["mapa", "◂ Campanha", 250.0, func(): main.goto_map({})], ["missoes", "Missões", 300.0, _abre_missoes], ["herois", "Heróis", 300.0, _abre_herois]]:
		var b := GUi.bt(str(q[1]), Vector2(q[2], 76), q[0] == "missoes", 26)
		b.name = "Bt_" + str(q[0])
		b.position = Vector2(x, by + 8)
		b.pressed.connect(func():
			if not ocupado and not folha:
				q[3].call())
		root.add_child(b)
		x += float(q[2]) + 11.0
		var dot := UiKit.badge_dot()
		b.add_child(dot)
		dot.position = Vector2(float(q[2]) - 34.0, -12)
		bts[q[0]] = b
		b.set_meta("dot", dot)


func _atualiza(_x := false) -> void:
	titulo.text = nome_lugar(lugar.id) if lugar else "Guilda de Pedravale"
	for c in rec.get_children():
		rec.remove_child(c)
		c.queue_free()
	for k in ["selo"] + (Guilda.COLETA if Guilda.vitorias() > 0 else []):
		var it := GUi.item(k, str(Guilda.tem_mat(k)) + ("" if k == "selo" else "/%d" % Guilda.cabe(k)))
		if Guilda.COLETA.has(k) and Guilda.tem_mat(k) >= Guilda.cabe(k):
			it.get_child(1).add_theme_color_override("font_color", Color("ffb45a"))
		rec.add_child(it)
	relogios = relogios.filter(func(r): return is_instance_valid(r[0]) and not r[0].is_queued_for_deletion() and not pinos.is_ancestor_of(r[0]) and not faixa.is_ancestor_of(r[0]))
	_monta_pinos()
	_monta_faixa()
	bts["missoes"].get_meta("dot").set_text("!" if Guilda.novidades().any(func(k): return k.begins_with("m_")) or Guilda.LISTA.any(func(m): return not Guilda.viagem(m).is_empty() and Guilda.falta(m) <= 0) else "")
	bts["herois"].get_meta("dot").set_count(Guilda.todos().filter(func(x): return not Guilda.talentos_livres(x).is_empty()).size())
	for k in ["missoes", "herois"]:
		bts[k].visible = not Guilda.todos().is_empty()
	if lugar:
		lugar.refresca()
	if folha and refaz.is_valid():
		refaz.call()


## A faixa: equipes na estrada, obras e, se nada corre, o próximo passo.
func _monta_faixa() -> void:
	for c in faixa.get_children():
		faixa.remove_child(c)
		c.queue_free()
	var n := 0
	for m in Guilda.LISTA:
		if Guilda.viagem(m).is_empty():
			continue
		n += 1
		var b := _ficha_faixa("Faixa_" + m)
		var h: HBoxContainer = b.get_child(0)
		for x in Guilda.viagem(m)["equipe"]:
			h.add_child(GUi.retrato(x, 58))
		var l := UiKit.label("", 20, Color("fff0d0"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
		h.add_child(l)
		var at := func():
			var s := Guilda.falta(m)
			l.text = tr("Chegaram!") if s <= 0 else Guilda.tempo(s)
			b.theme_type_variation = "Primary" if s <= 0 else ""
		at.call()
		relogios.append([l, at])
		b.pressed.connect(_ve_viagem.bind(m))
	for id in Guilda.e()["obras"]:
		if n >= 3:
			break
		n += 1
		var b := _ficha_faixa("FaixaObra_" + str(id))
		var h: HBoxContainer = b.get_child(0)
		h.add_child(Art.rect(str(Guilda.SALAS[id]["art"]) + "1", Vector2(66, 62)))
		var l := UiKit.label("", 20, Color("fff0d0"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
		h.add_child(l)
		var at := func():
			l.text = tr("Inaugurar!") if Guilda.pronta(id) else Guilda.tempo(Guilda.falta_obra(id))
			b.theme_type_variation = "Primary" if Guilda.pronta(id) else ""
		at.call()
		relogios.append([l, at])
		b.pressed.connect(entra.bind(id))
	if n == 0:
		var l := UiKit.label(_proximo_passo(), 20, Color("ffeccb"), 5)
		l.custom_minimum_size = Vector2(860, 88)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		faixa.add_child(l)


func _ficha_faixa(nome: String) -> Button:
	var b := GUi.bt("", Vector2(282, 90), false, 18)
	b.name = nome
	var h := UiKit.hbox(4)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_bottom = -8
	faixa.add_child(b)
	return b


func _proximo_passo() -> String:
	if Guilda.todos().is_empty():
		return ""
	var novas := Guilda.LISTA.filter(func(m): return Guilda.aberta(m) and int(Guilda.feita(m)["v"]) == 0)
	if not novas.is_empty():
		return tr("Pedido esperando: %s. Monte a equipe em Missões.") % tr(Guilda.MISSOES[novas[0]]["nome"])
	var c := Guilda.Dados.ORD_SALA.filter(func(id): return aparece(id) and Guilda.trava_obra(id) == "")
	if not c.is_empty():
		return tr("Dá para começar uma obra: %s.") % tr(Guilda.SALAS[c[0]]["nome"])
	for id in Guilda.Dados.ORD_SALA:
		if not aparece(id) or Guilda.sala(id) >= Guilda.teto_sala() or Guilda.e()["obras"].has(id):
			continue
		var cs := Guilda.custo_sala(id)
		for k in cs:
			if k in Guilda.RAROS and Guilda.tem_mat(k) < int(cs[k]) and Guilda.aberta(Guilda.onde_cai(k)):
				return tr("%s: falta %s. Só na missão: %s.") % [tr(Guilda.Dados.CURTO[id]), tr(Guilda.MAT[k][0]), tr(Guilda.MISSOES[Guilda.onde_cai(k)]["nome"])]
	var p := Guilda.proxima()
	if p != "" and Guilda.fase() < int(Guilda.MISSOES[p]["at"]):
		return tr("A próxima missão nova chega na fase %d da campanha.") % int(Guilda.MISSOES[p]["at"])
	return tr("Repita uma missão para juntar material e deixar todos mais fortes.")


func _ve_viagem(m: String) -> void:
	if ocupado or folha:
		return
	if Guilda.falta(m) <= 0:
		_luta(m)
		return
	ocupado = true
	var r: String = await Mapa.ver(self, m)
	ocupado = false
	_atualiza()
	if r == "lutar":
		main.goto_guilda_luta(m)


func _process(delta: float) -> void:
	_tt += delta
	_seg += delta
	if _seg >= 1.0:
		_seg = 0.0
		_bate_ponto()
		for r in relogios:
			if is_instance_valid(r[0]) and not r[0].is_queued_for_deletion():
				r[1].call()


## A cada segundo: se alguém terminou algo, mostra na hora.
func _bate_ponto() -> void:
	if ocupado or Guilda.todos().is_empty():
		return
	var antes: int = Guilda.e()["obras"].keys().filter(Guilda.pronta).size()
	var g := Guilda.acerta()
	var agora: int = Guilda.e()["obras"].keys().filter(Guilda.pronta).size()
	if agora > antes:
		Guilda.salva()
		Sfx.play("fanfare", 1.1, -5.0)
		fx.text(Vector2(450, TOPO + 150), "Obra pronta!", Color("ffe08a"), 44, 2.0, Vector2(0, -30))
		_atualiza()
		return
	if g["itens"].is_empty() and g["xp"].is_empty():
		return
	Guilda.salva()
	var i := 0
	for k in g["itens"]:
		if int(g["itens"][k]) > 0:
			fx.text(Vector2(250 + 160 * i, TOPO + 60), "+%d %s" % [int(g["itens"][k]), tr(Guilda.MAT[k][0])], Color("ffe9a8"), 28, 1.5, Vector2(0, -20), 1.0)
			i += 1
	if i > 0:
		Sfx.play("coin", 1.1, -10.0)
	if not folha:
		_atualiza()


## "Voltar" do Android: fecha a folha, sai do lugar ou volta para a campanha.
func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and not ev.is_echo() and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if folha:
			_fecha()
		elif ocupado or get_children().any(func(c): return c is CanvasLayer and c.layer >= 20):
			return
		elif lugar:
			sai_do_lugar()
		else:
			main.goto_map({})


# ---------------- folhas: janela alta com rolagem ----------------

func abre_folha(nome: String, corpo: Callable) -> void:
	if folha:
		return
	Sfx.play("click")
	folha = CanvasLayer.new()
	folha.layer = 20
	folha.name = "Folha"
	add_child(folha)
	var r := Control.new()
	r.theme = UiKit.get_theme()
	folha.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f := ColorRect.new()
	f.color = Color("241911")
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	r.add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var y := Lay.top() + 14.0
	var t := UiKit.label(nome, 38, UiKit.GOLD, 8, HORIZONTAL_ALIGNMENT_CENTER, true)
	t.position = Vector2(0, y)
	t.size = Vector2(900, 54)
	r.add_child(t)
	var sc := ScrollContainer.new()
	sc.position = Vector2(16, y + 70)
	sc.size = Vector2(868, Lay.h() - Lay.bottom() - GUi.folga() - PE - y - 76)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.scroll_deadzone = 14
	r.add_child(sc)
	var v := _col(12)
	sc.add_child(v)
	var b := GUi.bt("Fechar", Vector2(320, 76), false, 27)
	b.name = "FechaFolha"
	b.position = Vector2(290, Lay.h() - Lay.bottom() - GUi.folga() - PE + 10)
	b.pressed.connect(_fecha)
	r.add_child(b)
	refaz = func():
		for c in v.get_children():
			v.remove_child(c)
			c.queue_free()
		corpo.call(v)
		_passa(v)
	refaz.call()
	var i := 0
	for c in v.get_children().slice(0, 7):
		UiKit.pop_in(c, 0.03 * i)
		i += 1


func _fecha() -> void:
	refaz = Callable()
	if folha:
		folha.queue_free()
		folha = null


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


# ---------------- missões ----------------

func _abre_missoes(alvo := "") -> void:
	abre_folha("Missões", _lista_missoes)
	if alvo != "":
		await get_tree().process_frame
		await get_tree().process_frame
		var c: Control = folha.find_child("Missao_" + alvo, true, false) if folha else null
		if c:
			(c.get_parent().get_parent() as ScrollContainer).scroll_vertical = int(c.position.y)
			UiKit.pulse(c.find_child("Equipe_" + alvo, true, false)) if c.find_child("Equipe_" + alvo, true, false) else null
	for k in Guilda.novidades():
		if k.begins_with("m_"):
			Guilda.conferiu(k)
	if Guilda.vitorias() == 0 and not Guilda.vistos("partida"):
		await get_tree().create_timer(0.35).timeout
		await _foca(func(): return folha.find_child("Equipe_celeiro", true, false) if folha else null, "O primeiro pedido chegou. Toque para montar a equipe.", func(): return folha == null or folha.name != "Folha")
	elif Guilda.vitorias() > 0 and not Guilda.vistos("raro") and not quieto():
		_viu("raro")
		await get_tree().create_timer(0.4).timeout
		if folha:
			var cx: Control = folha.find_child("Raro_*", true, false)
			await Foco.passo(self, {"txt": tr("Cada missão traz um material que só existe lá. Aqui você vê a chance de vir e qual obra pede. Mais estrelas, mais chance."), "alvo": func() -> Rect2: return cx.get_global_rect() if is_instance_valid(cx) else Rect2(450, 900, 0, 0)})


## Quem chegou primeiro, depois as novas, as que trazem o que falta para uma obra, o resto e, no fim, só a próxima trancada.
func _lista_missoes(v: VBoxContainer) -> void:
	var ab := Guilda.LISTA.filter(Guilda.aberta)
	var peso := func(m): return 0 if not Guilda.viagem(m).is_empty() else (1 if int(Guilda.feita(m)["v"]) == 0 else (2 if Guilda.procura(m) else 3))
	ab.reverse()
	for p in 4:
		for m in ab:
			if peso.call(m) == p:
				v.add_child(_carta_missao(m))
	var pr := Guilda.proxima()
	if pr != "":
		var p := UiKit.panel(Vector2(868, 0))
		var h := UiKit.hbox(16, false)
		p.add_child(h)
		h.add_child(Art.rect("ui_cadeado", Vector2(64, 64)))
		var i := Guilda.LISTA.find(pr)
		var l := UiKit.label(tr("O próximo pedido chega na fase %d da campanha.") % int(Guilda.MISSOES[pr]["at"]) if Guilda.fase() < int(Guilda.MISSOES[pr]["at"]) else tr("O próximo pedido chega depois de vencer: %s.") % tr(Guilda.MISSOES[Guilda.LISTA[i - 1]]["nome"]), 21, Color(1, 1, 1, 0.75), 4)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(UiKit.wrap(l, 740.0))
		v.add_child(p)
	v.add_child(UiKit.wrap(UiKit.label("As missões não gastam vidas e nunca expiram.", 17, Color(1, 1, 1, 0.55), 3), 840.0))


func _carta_missao(m: String) -> Control:
	var d: Dictionary = Guilda.MISSOES[m]
	var f := Guilda.feita(m)
	var via := Guilda.viagem(m)
	var p := UiKit.panel(Vector2(868, 0))
	p.name = "Missao_" + m
	var v := _col(8)
	p.add_child(v)
	var h := UiKit.hbox(16, false)
	v.add_child(h)
	var por := Widgets.portrait(str(d["inimigos"][0]["look"]), 116.0, true)
	por.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(por)
	var t := _col(2)
	h.add_child(t)
	var l := UiKit.hbox(10, false)
	t.add_child(l)
	l.add_child(UiKit.label(str(d["nome"]), 26, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	l.add_child(_sep())
	if int(f["v"]) == 0:
		l.add_child(_etiqueta("NOVO", false))
	else:
		l.add_child(UiKit.label("★".repeat(Guilda.estrelas(m)) + "☆".repeat(3 - Guilda.estrelas(m)), 26, Color("ffcf5a"), 5))
	t.add_child(UiKit.wrap(UiKit.label(str(d["pedido"]), 19, UiKit.CREAM, 3), 660.0))
	var pe := UiKit.hbox(12, false)
	v.add_child(pe)
	if via.is_empty():
		v.add_child(_caixa_raro(m))
		v.move_child(pe, -1)
		pe.add_child(GUi.item("selo", "+%d" % int(d["paga"])))
		for k in d["mat"]:
			pe.add_child(GUi.item(k, "+%d" % int(d["mat"][k])))
		pe.add_child(_sep())
		var tm := UiKit.label(Guilda.tempo(Guilda.dura(m)), 21, Color("cfe0ff"), 4, HORIZONTAL_ALIGNMENT_LEFT, true)
		tm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pe.add_child(tm)
		var b := GUi.bt("Montar equipe", Vector2(250, 68), true, 23)
		b.name = "Equipe_" + m
		b.pressed.connect(_prepara.bind(m))
		pe.add_child(b)
		return p
	for x in via["equipe"]:
		pe.add_child(GUi.retrato(x, 70))
	var est := UiKit.label("", 21, Color("ffe9b8"), 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	est.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	est.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(est)
	var b := GUi.bt("Ver no mapa", Vector2(250, 72), true, 24)
	b.name = "Mapa_" + m
	b.pressed.connect(func():
		_fecha()
		_ve_viagem(m))
	pe.add_child(b)
	var at := func():
		var s := Guilda.falta(m)
		est.text = tr("Chegaram!") if s <= 0 else tr("Na estrada") + "\n" + Guilda.tempo(s)
		b.text = "Lutar!" if s <= 0 else "Ver no mapa"
	at.call()
	relogios.append([est, at])
	return p


## O que só esta missão traz, a chance de vir e para qual obra serve.
func _caixa_raro(m: String, larg := 806.0) -> Control:
	var k: String = Guilda.MISSOES[m]["raro"]
	var c := Guilda.chance_raro(m)
	var nova := int(Guilda.feita(m)["v"]) == 0
	return GUi.raro(k, _uso_raro(k), "+2" if nova else "%d%%" % c, "na primeira vez" if nova else ("desta vez é certo" if c >= 100 else "de chance"), Guilda.procura(m), larg)


func _uso_raro(k: String) -> String:
	var u := Guilda.serve_para(k)
	if u.is_empty():
		return tr("Guarde: as próximas obras vão pedir.") if Guilda.tem_mat(k) == 0 else tr("Você tem %d. As próximas obras vão pedir.") % Guilda.tem_mat(k)
	return tr("Você tem %d. Pedem: %s.") % [Guilda.tem_mat(k), " · ".join(u.map(func(q): return "%s %d" % [tr(Guilda.Dados.CURTO[q[0]]), q[2]]))]


func _luta(m: String) -> void:
	if ocupado:
		return
	ocupado = true
	if not quieto():
		await Mapa.chega(self, m)
	main.goto_guilda_luta(m)


## Folha de preparo: perigos, escolha dos três, mochila e partida.
func _prepara(m: String) -> void:
	_fecha()
	Sfx.play("click")
	folha = CanvasLayer.new()
	folha.name = "Preparo"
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
	_corpo_preparo(v, m, esc, _mochila_boa(m) if Guilda.sala("cozinha") >= 1 else [])
	UiKit.pop_in(w)
	if not quieto() and not Guilda.vistos("preparo"):
		_viu("preparo")
		await get_tree().create_timer(0.3).timeout
		await _guia([{"title": "Papéis da equipe", "art": _figura("ui_missao", 180.0), "text": "DPS causa dano. Tank segura os golpes. Suporte cura e limpa males.\n\nO sinal verde mostra o perigo que a equipe já sabe responder."}])
	if not quieto() and not Guilda.vistos("mochila") and Guilda.sala("cozinha") >= 1:
		_viu("mochila")
		await _guia([{"title": "Mochila", "art": _figura("it_g_antidoto"), "text": "Leve até três itens da despensa. Na luta, cada um sai quando você junta peças de provisão.\n\nO que não for usado volta para casa."}])


## Sugestão de mochila: o que responde aos perigos primeiro, depois o que houver.
func _mochila_boa(m: String) -> Array:
	var bom := {"veneno": "antidoto", "mira": "antidoto", "sono": "antidoto", "teia": "oleo", "pedra": "oleo", "gelo": "oleo", "bote": "broquel", "furto": "broquel", "dreno": "broquel", "rugido": "sopa", "brasa": "sopa", "couro": "amolar"}
	var ordem: Array = []
	for p in Guilda.MISSOES[m]["perigos"]:
		if not bom[p] in ordem:
			ordem.append(bom[p])
	for k in ["sopa", "broquel", "amolar", "antidoto", "oleo"]:
		if not k in ordem:
			ordem.append(k)
	var out := []
	for volta in 3:
		for k in ordem:
			if out.size() < 3 and out.count(k) == volta and Guilda.tem_mat(k) > volta:
				out.append(k)
	return out


func _corpo_preparo(v: VBoxContainer, m: String, esc: Array, moch: Array) -> void:
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	var d: Dictionary = Guilda.MISSOES[m]
	var papeis := esc.map(func(x): return Guilda.HEROIS[x]["papel"])
	v.add_child(_caixa_raro(m, 780.0))
	if int(Guilda.feita(m)["v"]) > 0:
		v.add_child(UiKit.wrap(UiKit.ink(tr("Cada estrela aumenta a chance. Desafio cumprido traz +1: %s.") % tr(d["desafio"]), 17, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT), 780.0))
	v.add_child(UiKit.ink("O que espera por eles", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	for g in d["perigos"]:
		var p: Dictionary = Guilda.PERIGO[g]
		var l := UiKit.hbox(12, false)
		v.add_child(l)
		var ic := Art.rect(str(p["art"]), Vector2(58, 58))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(ic)
		var tem: bool = p["papel"] in papeis
		l.add_child(UiKit.wrap(UiKit.ink("%s. %s" % [tr(p["nome"]), tr(p["resp"])], 18, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT), 640.0))
		l.add_child(_sep())
		l.add_child(UiKit.ink("✔" if tem else "!", 30, Color("2f8a3a") if tem else Color("c8641a"), HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(UiKit.divider(780.0))
	v.add_child(UiKit.ink(tr("Quem vai? (%d de 3)") % esc.size(), 22, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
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
			var nv := UiKit.label(tr("nível %d") % Guilda.nivel(x), 17, Color("fff0d0"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
			nv.position = Vector2(112, 70)
			b.add_child(nv)
		if not livre:
			var ds := UiKit.label(tr("na estrada") if Guilda.fora(x) else tr("descansa %s") % Guilda.tempo(Guilda.descansa_em(x)), 15, Color("ffd0a0"), 5)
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
			v.add_child(UiKit.wrap(UiKit.ink(tr("Sem %s na equipe. Dá para ir, mas vai ser mais difícil.") % ", ".join(falta.map(func(q): return tr(Guilda.PAPEL[q]["nome"]))), 17, Color("a8501a")), 780.0))
		var lc := []
		for i in 3:
			for j in range(i + 1, 3):
				var q := Guilda.laco(esc[i], esc[j])
				if q > 0:
					lc.append(tr("%s e %s ♥%d") % [tr(Guilda.HEROIS[esc[i]]["nome"]), tr(Guilda.HEROIS[esc[j]]["nome"]), q])
		if not lc.is_empty():
			v.add_child(UiKit.ink(tr("Laços: %s") % " · ".join(lc), 17, UiKit.INK_SOFT))
	if Guilda.sala("cozinha") >= 1:
		v.add_child(UiKit.divider(780.0))
		v.add_child(UiKit.ink(tr("Mochila (%d de 3)") % moch.size(), 22, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
		var lm := UiKit.hbox(10, false)
		v.add_child(lm)
		for k in Guilda.ITENS.filter(func(q): return Guilda.sabe_fazer(q) or Guilda.tem_mat(q) > 0):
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
			var nm := UiKit.label({"amolar": "Amolar"}.get(k, Guilda.MAT[k][0]), 17, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
			nm.position = Vector2(0, 80)
			nm.size = Vector2(150, 24)
			b.add_child(nm)
			var qt := UiKit.label(tr("leva %d de %d") % [pos, pos + sobra] if pos > 0 else tr("tem %d") % sobra, 15, Color("ffe9a8") if pos > 0 else Color(1, 1, 1, 0.75), 5, HORIZONTAL_ALIGNMENT_CENTER)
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
		var ex: Array = moch.reduce(func(a, k): return a if k in a else a + [k], []).map(func(k): return "%s: %s" % [tr(Guilda.MAT[k][0]), Guilda.item_diz(k)])
		v.add_child(UiKit.wrap(UiKit.ink(" · ".join(ex) if not ex.is_empty() else "Mochila vazia: na luta só sai pão seco. Quem fica em casa pode fazer itens.", 16, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT), 780.0))
	var pe := UiKit.hbox(14)
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(pe)
	var x0 := UiKit.button("Voltar", Vector2(200, 72), false, 23)
	x0.pressed.connect(_fecha)
	pe.add_child(x0)
	var trava := Guilda.trava(m, esc)
	var ir := UiKit.button(tr("Partir (%s)") % Guilda.tempo(Guilda.dura(m)), Vector2(520, 78), true, 25)
	ir.name = "Partir"
	var sal := Guilda.salario(m, esc)
	if sal > 0:
		v.add_child(UiKit.ink(tr("Pagamento da equipe: %d selos") % sal, 18, UiKit.INK_SOFT))
		v.move_child(v.get_child(-1), pe.get_index())
	ir.disabled = trava != ""
	ir.pressed.connect(_parte.bind(m, esc, moch))
	pe.add_child(ir)
	if trava != "":
		v.add_child(UiKit.wrap(UiKit.ink(trava, 17, Color("a8501a")), 780.0))
	_passa(fl)


func _parte(m: String, esc: Array, moch: Array) -> void:
	if ocupado:
		return
	if not Guilda.parte(m, esc, moch):
		Sfx.play("nope")
		return
	ocupado = true
	_fecha()
	_viu("partida")
	Sfx.play("whoosh", 0.8)
	var r := ""
	if not quieto():
		if not Guilda.vistos("espera"):
			_viu("espera")
			_avisa_espera()
		r = await Mapa.ida(self, m)
	ocupado = false
	if r == "lutar":
		main.goto_guilda_luta(m)
		return
	if lugar:
		sai_do_lugar()
	else:
		_atualiza()


func _avisa_espera() -> void:
	await get_tree().create_timer(4.2).timeout
	await _guia([{"title": "Eles estão na estrada", "art": _figura("v_torre_1"), "text": tr("O tempo corre de verdade, até com o jogo fechado. Aqui no mapa você vê por onde eles andam.\n\nQuando chegarem, a equipe espera o tempo que for preciso.") + ("\n\nNesta versão de teste, o botão \"DEV: chegar já\" pula a espera." if dev() else "")}])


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
	var ds := [tr("Vencer"), tr("Sem usar poderes") + (" (" + tr("vale a partir da próxima") + ")" if res["primeira"] else ""), tr(d["desafio"])]
	for i in 3:
		var fez := bool(f["est"][i])
		v.add_child(UiKit.ink(("★  " if fez else "☆  ") + ds[i], 23, Color("9a6a10") if fez else UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER, fez))
	var rr: Array = res["raro"]
	var cr := GUi.raro(rr[0], _uso_raro(rr[0]) if rr[1] > 0 else tr("Desta vez não veio. Na próxima, vem com certeza."), "+%d" % rr[1] if rr[1] > 0 else "0", ("um a mais pelo desafio" if rr[1] > 1 and not res["primeira"] else "") if rr[1] > 0 else "", rr[1] > 0, 700.0)
	cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(cr)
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
		nt.append(tr("%s subiu para o nível %d!") % [tr(Guilda.HEROIS[x]["nome"]), Guilda.nivel(x)])
	for x in res["oficio"]:
		nt.append(tr("%s melhorou no ofício: %s nível %d") % [tr(Guilda.HEROIS[x]["nome"]), tr(Guilda.PROF[Guilda.HEROIS[x]["prof"]]["nome"]), Guilda.oficio(x)])
	for q in res["lacos"]:
		nt.append(tr("%s e %s ficaram mais próximos ♥%d") % [tr(Guilda.HEROIS[q[0]]["nome"]), tr(Guilda.HEROIS[q[1]]["nome"]), Guilda.laco(q[0], q[1])])
	for s in nt.slice(0, 6):
		v.add_child(UiKit.wrap(UiKit.ink(s, 19, UiKit.INK), 700.0))
	for m in res.get("abriu", []):
		v.add_child(UiKit.wrap(UiKit.ink(tr("Chegou um pedido novo: %s") % tr(Guilda.MISSOES[m]["nome"]), 21, Color("2f6a9a"), HORIZONTAL_ALIGNMENT_CENTER, true), 700.0))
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


# ---------------- quem bate à porta e conversas ----------------

## Alguém novo no portão. Devolve true se há alguém.
func _mostra_visita() -> bool:
	var velho := root.get_node_or_null("Porta")
	if velho:
		root.remove_child(velho)
		velho.queue_free()
	var id := Guilda.visita()
	if id == "" or Guilda.todos().is_empty():
		return false
	var porta := GUi.bt("Alguém bate à porta!", Vector2(420, 84), true, 26)
	porta.name = "Porta"
	porta.position = Vector2(240, TOPO + 16)
	root.add_child(porta)
	UiKit.pulse(porta)
	porta.pressed.connect(func():
		if ocupado:
			return
		ocupado = true
		porta.visible = false
		await Cena.chegada(self, [id])
		Guilda.entra(id)
		_atualiza()
		var h: Dictionary = Guilda.HEROIS[id]
		await _guia([{"title": tr("%s entrou para a guilda!") % tr(h["nome"]), "art": _apresenta(id), "text": "%s: %s\n\n%s: %s" % [tr(h["p1"][0]), tr(h["p1"][1]), tr(h["p2"][0]), tr(h["p2"][1])]}])
		ocupado = false
		if not _mostra_visita():
			_aulas())
	return true


func _conversa(x: String) -> void:
	if ocupado or not Guilda.papo_pronto(x):
		return
	ocupado = true
	_viu("papo")
	var n := int(Guilda.h(x)["papo"])
	var pres: String = await Cena.fogueira(self, x, n)
	var cansado := Guilda.descansa_em(x) > 0
	Guilda.conversou(x, pres)
	Sfx.play("chime")
	var gan := tr("+15 de experiência.") if pres == "xp" else (tr("Descansou bastante enquanto falava.") if cansado else "")
	var ds: Array = Papo.DESCOBERTA[x][n]
	await _guia([{"title": tr("Caderno: %s") % tr(Guilda.HEROIS[x]["nome"]), "art": _apresenta(x), "text": "%s\n\n%s\n%s%s" % [tr(Papo.CONVERSA[x][n]["nota"]), tr(ds[0]), tr(ds[1]), "\n\n" + gan if gan != "" else ""]}])
	ocupado = false
	_atualiza()


func _apresenta(id: String) -> Control:
	var h := UiKit.hbox(30)
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.add_child(GUi.retrato(id, 180))
	var p := Art.rect("pg_" + id, Vector2(140, 140))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(p)
	return h


# ---------------- heróis ----------------

func _abre_herois() -> void:
	abre_folha("Heróis", _lista_herois)


## Só o essencial. O resto está em Detalhes.
func _lista_herois(v: VBoxContainer) -> void:
	for x in Guilda.todos():
		v.add_child(_carta_heroi(x))
	var falta: int = Guilda.ORDEM.size() - Guilda.todos().size()
	if falta > 0:
		var p := UiKit.panel(Vector2(868, 0))
		var h := UiKit.hbox(16, false)
		p.add_child(h)
		for i in falta:
			var q := UiKit.label("?", 40, Color(1, 1, 1, 0.4), 4, HORIZONTAL_ALIGNMENT_CENTER, true)
			q.custom_minimum_size = Vector2(60, 60)
			h.add_child(q)
		var l := UiKit.label("Ainda há cadeiras vazias no Salão.", 20, Color(1, 1, 1, 0.65), 3)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		v.add_child(p)


func _carta_heroi(x: String) -> Control:
	var h: Dictionary = Guilda.HEROIS[x]
	var p := UiKit.panel(Vector2(868, 0))
	p.name = "Heroi_" + x
	var l := UiKit.hbox(18, false)
	p.add_child(l)
	l.add_child(GUi.retrato(x, 124))
	var t := _col(6)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(t)
	var l1 := UiKit.hbox(14, false)
	t.add_child(l1)
	l1.add_child(UiKit.label(str(h["nome"]), 32, UiKit.GOLD, 6, HORIZONTAL_ALIGNMENT_LEFT, true))
	var et := GUi.etiqueta(h["papel"], 22)
	et.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l1.add_child(et)
	t.add_child(barra_xp(x, 400.0))
	var est := UiKit.label("", 18, Color("ffd0a0"), 4)
	t.add_child(est)
	var at := func(): est.text = estado(x)
	at.call()
	relogios.append([est, at])
	var c := VBoxContainer.new()
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_child(c)
	var livre := not Guilda.talentos_livres(x).is_empty()
	var b := GUi.bt("Aprimorar!" if livre else "Detalhes", Vector2(240, 82), livre, 25)
	b.name = "Detalhes_" + x
	b.pressed.connect(abre_heroi.bind(x, "evolui" if livre else "poderes"))
	c.add_child(b)
	if livre:
		UiKit.pulse(b, 1.03)
	return p


func abre_heroi(x: String, aba := "poderes") -> void:
	if get_node_or_null("TelaHeroi"):
		return
	Sfx.play("click")
	var d := Heroi.new()
	d.name = "TelaHeroi"
	d.tela = self
	d.id = x
	d.aba = aba
	add_child(d)


func barra_xp(x: String, larg: float) -> Control:
	var n := Guilda.nivel(x)
	var h := UiKit.hbox(12, false)
	var nv := UiKit.label(tr("nível %d") % n, 21, UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	h.add_child(nv)
	var bar := Widgets.bar(Vector2(larg - 110.0, 28), Guilda.HEROIS[x]["cor"])
	bar.max_v = float(Guilda.xp_ate(n + 1) - Guilda.xp_ate(n))
	bar.set_value(minf(bar.max_v, float(int(Guilda.h(x)["xp"]) - Guilda.xp_ate(n))), true)
	h.add_child(bar)
	return h


## O que faz agora, numa linha.
func estado(x: String) -> String:
	var s := Guilda.descansa_em(x)
	if Guilda.fora(x):
		return tr("Em missão")
	if s > 0 and Guilda.h(x)["dorme"]:
		return tr("Descansando: pronto em %s") % Guilda.tempo(s)
	if not Guilda.vistos("ordem"):
		return tr("Pronto para partir")
	var t := str(Guilda.h(x)["tar"])
	var pr := Guilda.parado(x)
	if pr != "":
		return "%s. %s" % [tr(Guilda.nome_tarefa(t)), pr]
	if t == "obra":
		return tr("Ajudar na obra")
	return "%s · %s" % [tr(Guilda.nome_tarefa(t)), Guilda.tempo(maxi(0, int(Guilda.h(x)["t0"]) + Guilda.ciclo(x, t) - Guilda.agora()))]


# ---------------- cozinha: despensa e itens ----------------

func _abre_despensa() -> void:
	abre_folha("Despensa", func(v: VBoxContainer):
		v.add_child(UiKit.wrap(UiKit.label("Nada estraga. Com a Cozinha melhor, cabe mais. Material de missão não tem limite.", 19, Color(1, 1, 1, 0.7), 3), 840.0))
		for k in Guilda.COLETA + Guilda.RAROS + Guilda.ITENS:
			if k in Guilda.RAROS:
				var m := Guilda.onde_cai(k)
				if Guilda.aberta(m) or Guilda.tem_mat(k) > 0:
					v.add_child(GUi.raro(k, tr("Só na missão: %s.") % tr(Guilda.MISSOES[m]["nome"]) + "\n" + _uso_raro(k), str(Guilda.tem_mat(k)), "", Guilda.procura(m), 868.0))
				continue
			var ok: bool = k in Guilda.COLETA or Guilda.sabe_fazer(k)
			var p := UiKit.panel(Vector2(868, 0))
			v.add_child(p)
			var h := UiKit.hbox(16, false)
			p.add_child(h)
			var ic := Art.rect(str(Guilda.MAT[k][1]), Vector2(84, 84))
			h.add_child(ic)
			var t := _col(2)
			t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(t)
			if not ok and Guilda.tem_mat(k) == 0:
				ic.modulate = Color(0.1, 0.1, 0.1, 0.7)
				t.add_child(UiKit.label("???", 24, Color(1, 1, 1, 0.6), 5, HORIZONTAL_ALIGNMENT_LEFT, true))
				t.add_child(UiKit.wrap(UiKit.label("Alguém na Oficina saberia fazer isto.", 18, Color(1, 1, 1, 0.55), 3), 560.0))
				continue
			t.add_child(UiKit.label(str(Guilda.MAT[k][0]), 24, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
			var dz: String = Guilda.item_diz(k) if Guilda.ITEM.has(k) else tr({"carne": "Kaia traz da Mata Velha. Serve para sopa, broquel e obras.", "erva": "Vem da Campina. Serve para sopa, remédio, óleo e obras.", "minerio": "Vem da Pedreira. Serve para ferramentas e para quase toda obra."}[k])
			t.add_child(UiKit.wrap(UiKit.label(dz, 18, UiKit.CREAM, 3), 500.0))
			var q := UiKit.label("%d/%d" % [Guilda.tem_mat(k), Guilda.cabe(k)], 26, Color("ffb45a") if Guilda.tem_mat(k) >= Guilda.cabe(k) else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_RIGHT, true)
			q.custom_minimum_size = Vector2(110, 0)
			q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(q))


# ---------------- portão: visitante, encomendas e mercador ----------------

func _abre_encomendas() -> void:
	abre_folha("Encomendas", func(v: VBoxContainer):
		v.add_child(UiKit.wrap(UiKit.label("Os vizinhos pagam melhor que o mercador. Sem pressa: elas esperam.", 19, Color(1, 1, 1, 0.7), 3), 840.0))
		var ps := Guilda.pedidos()
		for i in Guilda.vagas_pedido():
			v.add_child(_carta_pedido(i, ps[i])))


func _carta_visitante(vi: int) -> Control:
	var d: Array = Guilda.VISITA[vi]
	var p := UiKit.panel(Vector2(868, 0))
	p.name = "Visitante"
	var v := _col(8)
	p.add_child(v)
	v.add_child(UiKit.label(tr("Visita: %s") % tr(d[0]), 24, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(UiKit.wrap(UiKit.label("“%s”" % tr(d[1]), 20, UiKit.CREAM, 3), 820.0))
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
		var hb := UiKit.hbox(8)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.position = Vector2(0, 46)
		hb.custom_minimum_size = Vector2(410, 56)
		for k in o[1]:
			hb.add_child(GUi.item(k, "-%d" % int(o[1][k]), Guilda.tem_mat(k) < int(o[1][k]), 44.0))
		hb.add_child(UiKit.label("▸" if not o[1].is_empty() else "", 26, UiKit.CREAM, 5))
		for k in o[2]:
			if k == "obra":
				if Guilda.em_obra().is_empty():
					hb.add_child(GUi.item("selo", "+%d" % maxi(2, int(o[2][k]) / 5), false, 44.0))
				else:
					hb.add_child(Art.rect("it_obra", Vector2(44, 44)))
					hb.add_child(UiKit.label(tr("-%d min") % int(o[2][k]), 20, UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
			else:
				hb.add_child(GUi.item(k, "+%d" % int(o[2][k]), false, 44.0))
		b.add_child(hb)
		b.pressed.connect(func():
			if not Guilda.atende(i):
				Sfx.play("nope")
				return
			Sfx.play("coin")
			_fecha()
			_atualiza()
			await _guia([{"title": str(d[0]), "art": _figura("it_obra" if o[2].keys()[0] == "obra" else str(Guilda.MAT[o[2].keys()[0]][1])), "text": "“%s”" % tr(o[3])}]))
		ln.add_child(b)
	return p


func _carta_pedido(i: int, d: Dictionary) -> Control:
	var p := UiKit.panel(Vector2(868, 0))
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
			l.text = tr("Próxima encomenda em %s.") % Guilda.tempo(s)
			if s <= 0 and not ocupado:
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
	t.add_child(UiKit.label("%s  %d/%d" % [tr(Guilda.MAT[k][0]), mini(Guilda.tem_mat(k), int(d["n"])), int(d["n"])], 23, UiKit.GOLD if tem else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	t.add_child(UiKit.wrap(UiKit.label("%s: “%s”" % [tr(Guilda.QUEM[int(d["quem"])]), tr(Guilda.MOTIVO[k][int(d["por"])])], 18, UiKit.CREAM, 3), 430.0))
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
			fx.text(b.get_global_rect().get_center() + Vector2(-60, -50), tr("+%d selos") % g, Color("ffe08a"), 36, 1.4)
			_atualiza())
	c.add_child(b)
	var n := UiKit.button("Recusar", Vector2(230, 48), false, 17)
	n.pressed.connect(func():
		Guilda.recusa(i)
		_atualiza())
	c.add_child(n)
	return p


## O mercador: escolhe quanto, com o limite do dia à vista.
func _abre_mercador() -> void:
	var quer := {}
	abre_folha("Mercador", func(v: VBoxContainer):
		v.add_child(UiKit.wrap(UiKit.label(tr("Compra o que sobra e vende o que falta: até %d de cada por dia. Reerguer o Portão aumenta o limite.") % Guilda.merc_max(), 20, UiKit.CREAM, 4), 840.0))
		for k in Guilda.COLETA:
			var p := UiKit.panel(Vector2(868, 0))
			p.name = "Merc_" + k
			v.add_child(p)
			var c := _col(10)
			p.add_child(c)
			var h := UiKit.hbox(14, false)
			c.add_child(h)
			h.add_child(Art.rect(str(Guilda.MAT[k][1]), Vector2(64, 64)))
			var n0 := UiKit.label(str(Guilda.MAT[k][0]), 26, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true)
			n0.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(n0)
			h.add_child(_sep())
			var t0 := UiKit.label(tr("Você tem %d de %d") % [Guilda.tem_mat(k), Guilda.cabe(k)], 21, UiKit.CREAM, 4)
			t0.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(t0)
			for lado in ["v", "c"]:
				c.add_child(_linha_mercador(k, lado, quer)))


func _linha_mercador(k: String, lado: String, quer: Dictionary) -> Control:
	var mx := Guilda.max_venda(k) if lado == "v" else Guilda.max_compra(k)
	var ch := lado + k
	quer[ch] = clampi(int(quer.get(ch, 1)), mini(1, mx), mx)
	var preco := Guilda.preco_venda(k) if lado == "v" else Guilda.preco_compra(k)
	var h := UiKit.hbox(8, false)
	var resta := Guilda.merc_max() - Guilda.merc_feito(lado, k)
	var rl := UiKit.label(tr("restam %d hoje") % resta, 17, Color("ffb45a") if resta <= 0 else Color(1, 1, 1, 0.65), 3)
	rl.custom_minimum_size = Vector2(150, 0)
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(rl)
	var num := UiKit.label(str(quer[ch]), 30, UiKit.CREAM, 6, HORIZONTAL_ALIGNMENT_CENTER, true)
	num.custom_minimum_size = Vector2(66, 0)
	num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ir := GUi.bt("", Vector2(286, 66), lado == "v", 20)
	ir.name = ("Vende_" if lado == "v" else "Compra_") + k
	ir.disabled = mx <= 0
	var bx := UiKit.hbox(6)
	bx.alignment = BoxContainer.ALIGNMENT_CENTER
	bx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ir.add_child(bx)
	bx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bx.offset_bottom = -8
	bx.add_child(UiKit.label("Vender" if lado == "v" else "Comprar", 21, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_LEFT, true))
	var tot := GUi.item("selo", "", false, 38.0)
	bx.add_child(tot)
	var pinta := func():
		num.text = str(quer[ch])
		tot.get_child(1).text = ("+%d" if lado == "v" else "-%d") % (preco * int(quer[ch]))
	for q in [["−", -1, 62.0], ["n", 0, 0.0], ["+", 1, 62.0], ["Máx", 99, 92.0]]:
		if q[0] == "n":
			h.add_child(num)
			continue
		var b := GUi.bt(str(q[0]), Vector2(q[2], 62), false, 24)
		b.name = ch + {-1: "_menos", 1: "_mais", 99: "_max"}[q[1]]
		b.disabled = mx <= 0
		b.pressed.connect(func():
			quer[ch] = clampi(int(quer[ch]) + int(q[1]), mini(1, mx), mx)
			pinta.call())
		h.add_child(b)
	h.add_child(ir)
	pinta.call()
	ir.pressed.connect(func():
		var n: int = Guilda.vende(k, quer[ch]) if lado == "v" else Guilda.compra(k, quer[ch])
		if n > 0:
			Sfx.play("coin", 1.1, -4.0)
			_atualiza())
	return h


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
		["Obras prontas", func():
			for q in Guilda.e()["obras"]:
				Guilda.e()["obras"][q]["resta"] = 0.0
			Guilda.salva()],
		["Campanha: +5 fases", func():
			GameData.unlocked = mini(150, GameData.unlocked + 5)
			GameData.save_game()],
		["Passar 1 hora na casa", func():
			for q in Guilda.e()["obras"]:
				Guilda.e()["obras"][q]["t"] = int(Guilda.e()["obras"][q]["t"]) - 3600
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
