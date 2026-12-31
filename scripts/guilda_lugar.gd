extends CanvasLayer
## Um lugar da guilda visto de perto, como numa visual novel: o cenário, quem está ali agora, o que dá
## para olhar e o que dá para fazer. No Salão acontece a reunião, a única hora em que as tarefas mudam:
## fora dela ninguém troca de lugar na frente do jogador.

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/art.gd")
const Bg = preload("res://scripts/bg.gd")
const Foco = preload("res://scripts/foco.gd")
const Lay = preload("res://scripts/lay.gd")
const Guilda = preload("res://scripts/guilda.gd")
const GUi = preload("res://scripts/guilda_ui.gd")

const PAINEL := 390.0
const PAINEL_REUNIAO := 660.0
const INT := Vector2(900, 1350)       # tamanho dos interiores

## Aula de cada novidade que uma obra traz: título, figura e texto.
const AULA := {
	"cozinha1": [["Ordem do dia", "it_g_sopa", "Quem fica em casa trabalha, até com o jogo fechado: caça, colhe, minera, cozinha.\n\nCada um tem um ofício, que faz na metade do tempo."],
		["Cada um no seu canto", "it_erva_lua", "Quem colhe está na Campina. Quem caça, na Mata Velha. Passeie pelo mapa para ver.\n\nAs tarefas só mudam na reunião do Salão."]],
	"aloj1": [["Alojamento", "v_estalagem_1", "Quem volta de missão vem dormir aqui.\n\nCinco vezes por dia, o Descanso rápido corta pela metade o que falta para todos."]],
	"portao1": [["Encomendas", "it_selo", "Os vizinhos pedem coisas e pagam em selos, sem precisar de missão.\n\nElas esperam o tempo que for."]],
	"portao2": [["Mercador e visitas", "ui_bolsa", "O mercador compra o que sobra e vende o que falta, com um limite por dia.\n\nE de vez em quando alguém para no portão com uma proposta."]],
	"patio1": [["Pátio de Treino", "ui_espada", "Na reunião, agora dá para mandar alguém Treinar.\n\nO Pátio também decide até que nível os heróis podem subir. Hoje, o limite passou de 3 para 4."]],
	"oficina1": [["Oficina", "it_g_amolar", "Dorn já pode fazer pedra de amolar: mais dano por 4 jogadas.\n\nOs próximos níveis ensinam itens novos."]],
	"oficina2": [["Receita nova: Óleo", "it_g_oleo", "Solta teias, pedras e gelo, e faz os inimigos escorregarem."]],
	"oficina3": [["Receita nova: Broquel", "it_g_broquel", "Um escudo de bolso, para aquele golpe forte que vem avisado."]],
	"salao3": [["Duas equipes!", "v_torre_2", "Agora duas missões podem correr ao mesmo tempo, com seis heróis descansados."]],
	"salao6": [["Duas obras!", "it_obra", "O Salão organiza o trabalho: duas obras ao mesmo tempo."]],
}

var tela: Node2D
var id := "salao"
var mundo: Node2D             # tudo que se mexe com a câmera
var cena: Node2D
var fx: Node2D
var ui: Control
var painel: Control
var caixa: Control            # fala ou descrição aberta
var preto: ColorRect
var gente := {}               # id -> {"node", "x", "placa"}
var visita_node: Node2D
var chao := 1000.0
var E := 1.7                  # escala dos bonecos
var topo_painel := 1200.0
var img_s := 1.0
var img_p := Vector2.ZERO
var dentro := false           # interior desenhado
var reuniao := false
var quer := {}                # rascunho da reunião: id -> {"t", "dorme"}
var sel := ""
var t := 0.0
var trabalho := 0.0


func _ready() -> void:
	layer = 13
	mundo = Node2D.new()
	add_child(mundo)
	ui = Control.new()
	ui.theme = UiKit.get_theme()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.z_index = 30
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preto = ColorRect.new()
	preto.color = Color(0.05, 0.03, 0.02, 1)
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preto.z_index = 40
	add_child(preto)
	preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_monta()
	create_tween().tween_property(preto, "color:a", 0.0, 0.28)
	_ao_entrar.call_deferred()


func _d() -> Dictionary:
	return Guilda.LUGARES[id]


func _sala() -> bool:
	return Guilda.SALAS.has(id)


func _nivel() -> int:
	return Guilda.sala(id) if _sala() else 1


# ---------------- cenário ----------------

func _monta(fora := false) -> void:
	if caixa:
		_fecha_caixa()
	for c in mundo.get_children():
		mundo.remove_child(c)
		c.queue_free()
	gente.clear()
	visita_node = null
	topo_painel = Lay.h() - Lay.bottom() - PAINEL
	chao = topo_painel - 46.0
	mundo.position = Vector2.ZERO
	cena = Node2D.new()
	mundo.add_child(cena)
	var bg: Variant = _d()["bg"]
	dentro = bg is String and _nivel() >= 1 and not fora
	if dentro:
		img_s = maxf(1.0, (topo_painel - 40.0 - tela.TOPO) / 1134.0)
		img_p = Vector2((900.0 - INT.x * img_s) * 0.5, topo_painel - 40.0 - 1134.0 * img_s)
		var s := Sprite2D.new()
		s.texture = load("res://art/gi_%s_%d.webp" % [bg, Guilda.capricho(id)])
		s.centered = false
		s.position = img_p
		s.scale = Vector2.ONE * img_s * INT.x / s.texture.get_width()
		cena.add_child(s)
	else:
		var b := Bg.new()
		b.fit(chao, Vector2(450, Lay.h() * 0.5))
		cena.add_child(b)
		b.setup(int(bg) if bg is int else 0)
		var z := clampf((chao - tela.TOPO) / 1000.0, 1.0, 1.35)      # tela alta: chega mais perto
		b.scale = Vector2(z, z)
		b.position = Vector2(450, chao) * (1.0 - z)
		img_s = 1.0
		img_p = Vector2(0, chao - 1100.0)
		if _sala():
			b.modulate = Color(0.80, 0.74, 0.76) if Guilda.sala(id) == 0 and not fora else Color.WHITE
			var pr := Sprite2D.new()
			pr.name = "Predio"
			pr.texture = Art.tex(str(Guilda.SALAS[id]["art"]) + str(Guilda.fase_arte(id)))
			pr.scale = Vector2.ONE * 560.0 / pr.texture.get_width()
			pr.position = Vector2(450, chao - 66.0 - pr.texture.get_height() * pr.scale.y * 0.42)
			if id == "patio" and _nivel() > 0:
				pr.position.x = 560.0
			cena.add_child(pr)
	fx = Fx.new()
	fx.z_index = 20
	mundo.add_child(fx)
	if id == "mirante":
		cena.modulate = Color(0.92, 0.94, 1.1)
	_poe_todos()
	_olhares()
	_monta_painel()


## Quem deve estar aqui agora.
func _quem() -> Array:
	if reuniao:
		return Guilda.em_casa()
	if id == "mirante":
		return [Guilda.chama()] if Guilda.chama() != "" else []
	return Guilda.todos().filter(func(x): return Guilda.lugar_de(x) == id)


func _xs(n: int) -> Array:
	var meio := 450.0
	var passo: float = [0.0, 0.0, 330.0, 250.0, 200.0, 164.0, 142.0][mini(n, 6)]
	return range(n).map(func(i): return meio + (i - (n - 1) * 0.5) * passo)


func _escala(n: int) -> float:
	return [1.85, 1.85, 1.8, 1.7, 1.5, 1.35, 1.22][mini(n, 6)]


func _poe_todos() -> void:
	var q := _quem()
	var xs := _xs(q.size())
	E = _escala(q.size())
	for i in q.size():
		_poe(q[i], xs[i], i)
	if id == "portao" and Guilda.visitante() >= 0 and _nivel() > 0:
		visita_node = Actor.new()
		visita_node.look = "nico"
		visita_node.scale = Vector2(1.5, 1.5)
		visita_node.position = Vector2(790, chao + 18)
		visita_node.modulate = [Color.WHITE, Color(0.9, 1.05, 0.9), Color(0.92, 0.95, 1.1), Color(1.1, 0.95, 0.9)][Guilda.visitante() % 4]
		mundo.add_child(visita_node)


func _poe(x: String, px: float, i: int, de := -1.0) -> void:
	var a := Actor.new()
	a.look = Guilda.look(x)
	a.scale = Vector2(-E if i % 2 == 0 else E, E)
	a.attack_reach = 10.0
	a.position = Vector2(px if de == -1.0 else de, chao + (16.0 if i % 2 == 0 else -8.0))
	mundo.add_child(a)
	mundo.move_child(fx, -1)
	var pl := Node2D.new()
	pl.z_index = 8
	mundo.add_child(pl)
	gente[x] = {"node": a, "x": px, "placa": pl}
	pl.draw.connect(_draw_placa.bind(x, pl))
	if de != -1.0:
		_anda(x, px)


func _anda(x: String, ate: float, some := false) -> void:
	var a: Node2D = gente[x]["node"]
	var pl: Node2D = gente[x]["placa"]
	var dir := signf(ate - a.position.x)
	a.scale.x = -absf(a.scale.x) if dir > 0.0 else absf(a.scale.x)
	var s := absf(ate - a.position.x) / 420.0 + 0.15
	a.anda = 0.42
	var tw := a.create_tween()
	tw.tween_property(a, "position:x", ate, s)
	tw.tween_callback(func():
		a.anda = 0.0
		if some:
			a.queue_free()
			pl.queue_free())


## Em cima de cada um: o que faz, com o tempo que falta.
func _draw_placa(x: String, ci: Node2D) -> void:
	if not gente.has(x) or not is_instance_valid(gente[x]["node"]):
		return
	var p: Vector2 = gente[x]["node"].position + Vector2(0, -238.0 * E - 26.0)
	var tar := str(quer[x]["t"]) if reuniao and quer.has(x) else str(Guilda.h(x)["tar"])
	var dorme: bool = bool(quer[x]["dorme"]) if reuniao and quer.has(x) else (Guilda.h(x)["dorme"] and Guilda.descansa_em(x) > 0)
	var f := UiKit.bold_font()
	if dorme:
		for i in 3:
			var u := fposmod(t * 0.45 + i / 3.0 + hash(x) % 10 * 0.1, 1.0)
			var tam := int(26 + 22 * u)
			var q := p + Vector2(34 + 34 * u, 70 - 70 * u)
			ci.draw_string_outline(f, q, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0.1, 0.1, 0.3, 1.0 - u))
			ci.draw_string(f, q, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.9, 0.95, 1.0, 1.0 - u))
		return
	if not Guilda.vistos("ordem") or id == "mirante":
		return
	var ic := Art.tex(icone_tarefa(tar))
	ci.draw_circle(p, 38, Color(0.16, 0.10, 0.06, 0.92))
	ci.draw_arc(p, 38, 0, TAU, 40, Color("c9a54a"), 4.0, true)
	ci.draw_texture_rect(ic, Rect2(p - Vector2(27, 27), Vector2(54, 54)), false)
	if reuniao:
		return
	if Guilda.parado(x) != "":
		ci.draw_circle(p + Vector2(28, -26), 16, Color("d8402e"))
		ci.draw_string(f, p + Vector2(22, -16), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
	elif tar != "obra":
		var c := Guilda.ciclo(x, tar)
		var k := clampf(1.0 - float(int(Guilda.h(x)["t0"]) + c - Guilda.agora()) / c, 0.0, 1.0)
		ci.draw_arc(p, 38, -PI / 2, -PI / 2 + TAU * k, 40, Color("8fe07a"), 7.0, true)


static func icone_tarefa(k: String) -> String:
	return str(Guilda.MAT[k][1]) if Guilda.MAT.has(k) else ("it_obra" if k == "obra" else "ui_espada")


func _process(d: float) -> void:
	t += d
	trabalho -= d
	for x in gente:
		if is_instance_valid(gente[x]["placa"]):
			gente[x]["placa"].queue_redraw()
	if trabalho <= 0.0 and not tela.ocupado and not reuniao and not gente.is_empty() and caixa == null:
		trabalho = randf_range(0.8, 1.7)
		_mexe(gente.keys().pick_random())


## Um gesto de trabalho.
func _mexe(x: String) -> void:
	var a: Node2D = gente[x]["node"]
	if not is_instance_valid(a) or a.anda > 0.0 or not Guilda.trabalha(x) or id == "mirante" or Guilda.parado(x) != "":
		return
	var p := a.position + Vector2(60.0 * -signf(a.scale.x) * -1.0, -70.0) * 1.0
	p.x = a.position.x - signf(a.scale.x) * 70.0
	match str(Guilda.h(x)["tar"]):
		"minerio", "amolar", "broquel":
			a.play_attack()
			get_tree().create_timer(0.18).timeout.connect(func():
				if is_instance_valid(fx):
					fx.sparks(p, Color("ffd27a"), 9, 320, 0.35)
					Sfx.play("tick", 0.7, -14.0))
		"obra":
			a.play_attack()
			get_tree().create_timer(0.18).timeout.connect(func():
				if is_instance_valid(fx):
					fx.dust(p + Vector2(0, 30), 4, 50, 30, 0.7)
					Sfx.play("thud", 1.5, -16.0))
		"treina", "carne":
			a.play_attack()
		"erva":
			a.celebrate(true)
			get_tree().create_timer(0.6).timeout.connect(func(): if is_instance_valid(a): a.celebrate(false))
			fx.feathers(p + Vector2(0, 40), Color("9ae07a"), 4, 90, 12, 1.0, "folha")
		_:
			fx.dust(p, 3, 26, 34, 1.3, Color(1, 1, 1, 0.6))


# ---------------- coisas para olhar ----------------

func _olhares() -> void:
	for c in ui.get_children():
		if c.name.begins_with("Olhar"):
			ui.remove_child(c)
			c.queue_free()
	if _nivel() == 0 or not _d().has("olhar"):
		return
	for i in _d()["olhar"].size():
		var o: Array = _d()["olhar"][i]
		var ch := "ol_%s%d" % [id, i]
		var b := Control.new()
		b.name = "Olhar%d" % i
		b.size = Vector2(96, 96)
		b.position = img_p + Vector2(float(o[0]) * 900.0, float(o[1]) * 1350.0 * (1.0 if dentro else 0.94)) * img_s - b.size * 0.5
		b.position.x = clampf(b.position.x, 6, 798)
		b.position.y = clampf(b.position.y, tela.TOPO + 10, chao - 190)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		ui.add_child(b)
		var novo := [not Guilda.vistos(ch)]
		b.draw.connect(func():
			var u := 0.5 + 0.5 * sin(t * 3.0 + i)
			var c := Vector2(48, 48)
			var cor := Color("ffe9a0") if novo[0] else Color(1, 1, 1, 0.55)
			b.draw_circle(c, 17, Color(0.1, 0.06, 0.03, 0.55))
			b.draw_circle(c, 8.0 + (2.0 * u if novo[0] else 0.0), cor)
			b.draw_arc(c, 17.0 + (7.0 * u if novo[0] else 0.0), 0, TAU, 32, Color(cor, (1.0 - 0.6 * u) if novo[0] else 0.6), 4.0, true))
		var tm := Timer.new()
		tm.wait_time = 0.05
		tm.autostart = true
		tm.timeout.connect(b.queue_redraw)
		b.add_child(tm)
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not reuniao:
				Sfx.play("pop1")
				var premio := bool(novo[0])
				if premio:
					novo[0] = false
					tela._viu(ch)
					Guilda.ganha("selo", 2)
					Guilda.salva()
					fx.sparkles(b.position + Vector2(48, 48), Color("ffe9a0"), 16, 90)
					tela.fx.text(Vector2(450, tela.TOPO + 60), tr("+%d selos") % 2, Color("ffe08a"), 30, 1.4)
					tela._atualiza()
				_mostra_caixa("", str(o[2]), str(o[3]), []))


# ---------------- caixa de fala ----------------

## quem = herói, "nico" (visita) ou "" (algo do lugar). bts = [[texto, Callable, dourado]].
func _mostra_caixa(quem: String, nome: String, texto: String, bts: Array) -> void:
	if caixa:
		_fecha_caixa()
	var veu := Control.new()
	veu.name = "Caixa"
	veu.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(veu)
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa = veu
	veu.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: _fecha_caixa())
	var p := UiKit.panel(Vector2(872, PAINEL - 18.0))
	p.position = Vector2(14, topo_painel + 6)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veu.add_child(p)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var h := UiKit.hbox(18, false)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	if Guilda.HEROIS.has(quem):
		h.add_child(GUi.retrato(quem, 168))
	elif quem != "":
		h.add_child(Widgets.portrait(quem, 150.0))
	var c := VBoxContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(c)
	c.add_child(UiKit.label(nome, 29, UiKit.GOLD, 6, HORIZONTAL_ALIGNMENT_LEFT, true))
	var l := UiKit.label(texto, 25, UiKit.CREAM, 4)
	c.add_child(UiKit.wrap(l, 630.0 if quem != "" else 820.0))
	l.visible_ratio = 0.0
	l.create_tween().tween_property(l, "visible_ratio", 1.0, tr(texto).length() / 60.0)
	var e := Control.new()
	e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(e)
	var ln := UiKit.hbox(14)
	ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ln.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(ln)
	for b in bts + [["Fechar", _fecha_caixa, false]]:
		var bt := GUi.bt(str(b[0]), Vector2(250, 72), b[2], 23)
		bt.name = "Cx_" + str(b[0]).replace(" ", "_")
		bt.pressed.connect(func():
			_fecha_caixa()
			b[1].call())
		ln.add_child(bt)
	UiKit.pop_in(p)


func _fecha_caixa() -> void:
	if caixa:
		caixa.queue_free()
		caixa = null
	for x in gente:
		if is_instance_valid(gente[x]["node"]):
			gente[x]["node"].celebrate(false)


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or caixa or (tela.ocupado and not reuniao) or tela.folha:
		return
	var p: Vector2 = ev.position - mundo.position
	if ev.position.y > topo_painel and not reuniao:
		return
	if visita_node and absf(p.x - visita_node.position.x) < 70 and p.y > chao - 300 and not reuniao:
		get_viewport().set_input_as_handled()
		_visita()
		return
	for x in gente:
		var a: Node2D = gente[x]["node"]
		if is_instance_valid(a) and absf(p.x - a.position.x) < 46.0 * E and p.y > a.position.y - 220.0 * E and p.y < a.position.y + 30.0:
			get_viewport().set_input_as_handled()
			if reuniao:
				_escolhe(x)
			else:
				_fala_com(x)
			return


func _fala_com(x: String) -> void:
	var a: Node2D = gente[x]["node"]
	a.celebrate(true)
	Sfx.play("pop1")
	Guilda.conferiu("fala_" + x)
	var est := "cansado" if Guilda.descansa_em(x) > 0 else ("trabalha" if Guilda.vistos("ordem") and Guilda.lugar_de(x) != "salao" else "livre")
	var l: Array = Guilda.Dados.FALAS[x][est]
	var n := int(Guilda.h(x).get("fl", 0))
	Guilda.h(x)["fl"] = n + 1
	var bts := []
	if Guilda.papo_pronto(x):
		bts.append(["Conversar", func(): tela._conversa(x), true])
	bts.append(["Detalhes", func(): tela.abre_heroi(x), false])
	_mostra_caixa(x, str(Guilda.HEROIS[x]["nome"]), str(l[n % l.size()]), bts)


func _visita() -> void:
	var vi := Guilda.visitante()
	if vi < 0:
		return
	tela.abre_folha("Visita no portão", func(v: VBoxContainer):
		if Guilda.visitante() >= 0:
			v.add_child(tela._carta_visitante(Guilda.visitante())))


# ---------------- painel de baixo ----------------

func refresca() -> void:
	if not is_inside_tree() or reuniao or tela.ocupado:
		return
	# quem mudou de lugar sai andando; quem chegou entra
	var q := _quem()
	for x in gente.keys():
		if not x in q:
			_anda(x, -140.0 if gente[x]["x"] < 450.0 else 1040.0, true)
			gente.erase(x)
	var xs := _xs(q.size())
	E = _escala(q.size())
	for i in q.size():
		if not gente.has(q[i]):
			_poe(q[i], xs[i], i, -140.0 if xs[i] < 450.0 else 1040.0)
		else:
			gente[q[i]]["x"] = xs[i]
			var a: Node2D = gente[q[i]]["node"]
			if a.look != Guilda.look(q[i]):
				a.queue_free()
				gente[q[i]]["placa"].queue_free()
				gente.erase(q[i])
				_poe(q[i], xs[i], i)
			elif absf(a.position.x - xs[i]) > 6.0 and a.anda <= 0.0:
				_anda(q[i], xs[i])
	if visita_node and Guilda.visitante() < 0:
		visita_node.queue_free()
		visita_node = null
	_monta_painel()


func _monta_painel() -> void:
	if painel:
		ui.remove_child(painel)
		painel.queue_free()
	painel = Control.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(painel)
	ui.move_child(painel, 0)
	painel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var alt := PAINEL_REUNIAO if reuniao else PAINEL
	topo_painel = Lay.h() - Lay.bottom() - PAINEL
	var y := Lay.h() - Lay.bottom() - alt
	var f := ColorRect.new()
	f.color = Color(0.13, 0.085, 0.05)
	f.position = Vector2(0, y)
	f.size = Vector2(900, alt + Lay.bottom() + 4)
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	painel.add_child(f)
	var li := ColorRect.new()
	li.color = Color("c9a54a")
	li.position = Vector2(0, y)
	li.size = Vector2(900, 4)
	li.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(li)
	var v := VBoxContainer.new()
	v.position = Vector2(20, y + 14)
	v.custom_minimum_size = Vector2(860, 0)
	v.size = Vector2(860, 0)
	v.add_theme_constant_override("separation", 10)
	painel.add_child(v)
	if reuniao:
		_painel_reuniao(v)
		return
	var ln := _botoes_lugar()
	# descrição
	var o: Dictionary = Guilda.e()["obras"].get(id, {})
	if not _sala():
		v.add_child(_txt(str(_d()["diz"]), 22, UiKit.CREAM))
	elif not o.is_empty():
		_painel_obra(v, o)
	elif _nivel() == 0:
		v.add_child(_txt(str(_d()["ruina"]), 24, UiKit.CREAM))
		v.add_child(_txt(str(Guilda.SALAS[id]["diz"]), 20, Color("cfe8b0")))
	else:
		var h := UiKit.hbox(12, false)
		v.add_child(h)
		h.add_child(UiKit.label(tr("Nível %d") % _nivel(), 26, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
		var pt := UiKit.label("●".repeat(_nivel()) + "○".repeat(Guilda.Dados.NIVEL_SALA - _nivel()), 20, Color("e8b84a"), 3)
		pt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pt)
		v.add_child(_txt(str(Guilda.SALAS[id]["diz"]), 21, UiKit.CREAM))
	if not ln.is_empty():
		var g := HFlowContainer.new()
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 10)
		g.custom_minimum_size = Vector2(860, 0)
		v.add_child(g)
		var larg := 424.0 if ln.size() in [2, 4] else (860.0 if ln.size() == 1 else 278.0)
		for b in ln:
			var bt := GUi.bt(str(b[0]), Vector2(larg, 80), b[2], 25 if larg > 300 else 22)
			bt.name = "Faz_" + str(b[3])
			if b.size() > 4 and b[4] != "":
				var dot := UiKit.badge_dot()
				bt.add_child(dot)
				dot.position = Vector2(larg - 34.0, -12)
				dot.set_text(b[4])
			bt.pressed.connect(func():
				if not tela.ocupado and not tela.folha and caixa == null:
					b[1].call())
			g.add_child(bt)
	var vo := GUi.bt("◂ Mapa da guilda", Vector2(330, 68), false, 23)
	vo.name = "VoltaMapa"
	vo.position = Vector2(20, Lay.h() - Lay.bottom() - 80)
	vo.pressed.connect(func():
		if not tela.ocupado and not tela.folha:
			tela.sai_do_lugar())
	painel.add_child(vo)
	if not gente.is_empty() and id != "mirante":
		var dc := UiKit.label("Toque em alguém para ouvir.", 18, Color(1, 1, 1, 0.55), 3, HORIZONTAL_ALIGNMENT_RIGHT)
		dc.position = Vector2(440, Lay.h() - Lay.bottom() - 62)
		dc.size = Vector2(440, 30)
		painel.add_child(dc)


func _txt(s: String, tam: int, cor: Color) -> Label:
	return UiKit.wrap(UiKit.label(s, tam, cor, 4), 856.0)


func _painel_obra(v: VBoxContainer, o: Dictionary) -> void:
	var l := UiKit.label("", 25, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	v.add_child(l)
	var br := Widgets.bar(Vector2(856, 38), Color("f0a83a"))
	br.show_text = false
	br.max_v = 1.0
	v.add_child(br)
	var q := UiKit.label("", 20, UiKit.CREAM, 4)
	v.add_child(q)
	var at := func():
		if Guilda.pronta(id):
			l.text = tr("Obra pronta!")
			br.set_value(1.0, true)
			q.text = tr("Só falta cortar a fita.")
			return
		l.text = tr("Em obra: pronta em %s") % Guilda.tempo(Guilda.falta_obra(id))
		br.set_value(1.0 - float(o["resta"]) / float(o["tot"]), true)
		var n := Guilda.ajudantes().size()
		q.text = tr("%d ajudando. Cada ajuda acelera; Tanks valem por dois.") % n if n > 0 else (tr("Na reunião do Salão, mande alguém ajudar e a obra acelera.") if Guilda.vistos("ordem") else tr("A primeira obra é rápida. Fique à vontade."))
	at.call()
	tela.relogios.append([l, at])


## O que dá para fazer aqui: [texto, ação, dourado, nome, aviso].
func _botoes_lugar() -> Array:
	var ln := []
	if Guilda.pronta(id):
		return [["Inaugurar!", _inaugura, true, "Inaugura"]]
	if _sala() and _nivel() == 0:
		return [] if Guilda.e()["obras"].has(id) else [["Reerguer", _folha_obra, true, "Obra"]]
	match id:
		"salao":
			ln.append(["Missões", tela._abre_missoes, true, "Missoes", "!" if Guilda.novidades().any(func(k): return k.begins_with("m_")) else ""])
			if Guilda.vistos("ordem"):
				ln.append(["Reunião", _abre_reuniao, false, "Reuniao"])
		"cozinha":
			ln.append(["Despensa", tela._abre_despensa, true, "Despensa"])
		"aloj":
			var n := Guilda.cansados().size()
			ln.append([tr("Descanso rápido (%d hoje)") % Guilda.rapidos_restam() if n > 0 else "Todos descansados", _descanso, n > 0 and Guilda.rapidos_restam() > 0, "Descanso"])
		"portao":
			var ok := Guilda.pedidos().any(func(p): return p.has("k") and Guilda.tem_mat(p["k"]) >= int(p["n"]))
			ln.append(["Encomendas", tela._abre_encomendas, true, "Encomendas", "!" if ok else ""])
			if _nivel() >= 2:
				ln.append(["Mercador", tela._abre_mercador, false, "Mercador"])
				if Guilda.visitante() >= 0:
					ln.append(["Visita", _visita, false, "Visita", "!"])
		"patio":
			ln.append(["Heróis", tela._abre_herois, true, "Herois"])
		"oficina":
			ln.append(["Itens", tela._abre_despensa, true, "Itens"])
		"mirante":
			if Guilda.chama() != "":
				ln.append([tr("Conversar com %s") % tr(Guilda.HEROIS[Guilda.chama()]["nome"]), func(): tela._conversa(Guilda.chama()), true, "Conversar"])
	if _sala() and _nivel() < Guilda.Dados.NIVEL_SALA and not Guilda.e()["obras"].has(id) and Guilda.vitorias() >= 1 and (id != "salao" or Guilda.sala_aparece("salao")):
		ln.append(["Melhorar", _folha_obra, false, "Obra", "+" if Guilda.trava_obra(id) == "" else ""])
	return ln


func _descanso() -> void:
	var n := Guilda.cansados().size()
	if n == 0:
		return
	if Guilda.rapidos_restam() <= 0:
		tela.fx.text(Vector2(450, topo_painel - 40), "Por hoje chega. Amanhã tem mais.", Color("ffe0b0"), 30, 1.6)
		return
	Guilda.descanso_rapido()
	Sfx.play("heal")
	for x in gente:
		fx.sparkles(gente[x]["node"].position + Vector2(0, -120), Color("a8e8ff"), 22, 120, 1.2)
	tela.fx.text(Vector2(450, chao - 330), "Metade do sono, o dobro do efeito!", Color("bfeaff"), 34, 1.8)
	tela._atualiza()


# ---------------- obra ----------------

func _folha_obra() -> void:
	var d: Dictionary = Guilda.SALAS[id]
	var n := Guilda.sala(id) + 1
	var j: Dictionary = tela._janela(str(d["nome"]), 840, "gold", 34)
	tela.folha = j["camada"]
	var v: VBoxContainer = j["v"]
	var h := UiKit.hbox(20)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var mx := int(d["looks"])
	var prox: int = clampi(1 + (n - 1) / 2, 1, mx) if mx > 2 else (1 if n < 4 else 2)
	var a := Art.rect(str(d["art"]) + str(Guilda.fase_arte(id)), Vector2(230, 200))
	h.add_child(a)
	h.add_child(UiKit.ink("▸", 54, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
	h.add_child(Art.rect(str(d["art"]) + str(prox), Vector2(270, 230)))
	v.add_child(UiKit.ink(tr("Nível %d") % n, 26, Color("9a6a10"), HORIZONTAL_ALIGNMENT_CENTER, true))
	if d["marcos"].has(n):
		v.add_child(UiKit.wrap(UiKit.ink("★ " + tr(d["marcos"][n]), 25, Color("2f6a9a"), HORIZONTAL_ALIGNMENT_CENTER, true), 740.0))
	if n > 1:
		v.add_child(UiKit.wrap(UiKit.ink(str(d["cada"]), 21, UiKit.INK), 740.0))
	var pf: Array = d["marcos"].keys().filter(func(q): return int(q) > n)
	if not pf.is_empty():
		v.add_child(UiKit.wrap(UiKit.ink(tr("Algo novo no nível %d.") % int(pf.min()), 19, UiKit.INK_SOFT), 740.0))
	v.add_child(UiKit.divider(740.0))
	var c := UiKit.hbox(26)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(c)
	var custo := Guilda.custo_sala(id)
	for k in custo:
		var q := VBoxContainer.new()
		q.add_child(Art.rect(str(Guilda.MAT[k][1]), Vector2(76, 76)))
		var falta: bool = Guilda.tem_mat(k) < int(custo[k])
		q.add_child(UiKit.ink("%d/%d" % [Guilda.tem_mat(k), int(custo[k])], 22, Color("b3321f") if falta else UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
		c.add_child(q)
	# o que falta e só existe numa missão: diz onde e leva até lá
	var ida := ""
	for k in custo:
		if not k in Guilda.RAROS or Guilda.tem_mat(k) >= int(custo[k]):
			continue
		var m := Guilda.onde_cai(k)
		var ab := Guilda.aberta(m)
		v.add_child(GUi.raro(k, tr("Só na missão: %s.") % tr(Guilda.MISSOES[m]["nome"]) if ab else (tr("Só em um pedido que ainda não chegou (fase %d).") % int(Guilda.MISSOES[m]["at"]) if Guilda.fase() < int(Guilda.MISSOES[m]["at"]) else tr("Só em um pedido que ainda não chegou. Antes, vença: %s.") % tr(Guilda.MISSOES[Guilda.LISTA[maxi(0, Guilda.LISTA.find(Guilda.proxima()) - 1)]]["nome"])), "%d%%" % Guilda.chance_raro(m) if ab else "?", "de chance" if ab else "", ab, 740.0))
		if ab and ida == "":
			ida = m
	v.add_child(UiKit.ink(tr("Tempo de obra: %s") % Guilda.tempo(Guilda.seg_obra(id)), 23, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
	var tv := Guilda.trava_obra(id)
	if tv != "":
		v.add_child(UiKit.wrap(UiKit.ink(tv, 20, Color("a8501a")), 740.0))
	var pe := UiKit.hbox(14)
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(pe)
	var x0 := GUi.bt("Voltar", Vector2(220, 78), false, 24)
	x0.pressed.connect(tela._fecha)
	pe.add_child(x0)
	if ida != "":
		var im := GUi.bt("Ir para a missão", Vector2(420, 82), true, 27)
		im.name = "IrMissao"
		im.pressed.connect(func():
			tela._fecha()
			tela._abre_missoes(ida))
		pe.add_child(im)
		return
	var b := GUi.bt("Começar a obra", Vector2(420, 82), true, 27)
	b.name = "ComecaObra"
	b.disabled = tv != ""
	b.pressed.connect(func():
		if not Guilda.comeca_obra(id):
			Sfx.play("nope")
			return
		tela._fecha()
		Sfx.play("thud", 0.9)
		Sfx.play("upgrade")
		fx.dust(Vector2(450, chao - 40), 24, 260, 60, 1.2)
		tela.fx.text(Vector2(450, tela.TOPO + 200), "Mãos à obra!", Color("ffe08a"), 52, 1.8)
		tela._atualiza()
		if not tela.quieto() and not Guilda.vistos("obra_corre"):
			tela._viu("obra_corre")
			await tela._guia([{"title": "A obra começou", "art": tela._figura("it_obra"), "text": "Ela anda sozinha, até com o jogo fechado. Aproveite para fazer uma missão ou avançar na campanha.\n\nQuando ficar pronta, venha cortar a fita."}]))
	pe.add_child(b)


## A fita: a construção nova aparece de verdade só quando o jogador está olhando.
func _inaugura() -> void:
	if tela.ocupado or not Guilda.pronta(id):
		return
	tela.ocupado = true
	var antes := Guilda.fase_arte(id)
	await _escurece(1.0)
	painel.visible = false
	_monta(true)
	painel.visible = false
	for c in ui.get_children():
		if c.name.begins_with("Olhar"):
			c.visible = false
	# a turma nas pontas, a construção no meio
	for x in gente:
		gente[x]["node"].queue_free()
		gente[x]["placa"].queue_free()
	var turma: Array = gente.keys() + Guilda.em_casa(gente.keys())
	gente.clear()
	E = 1.55
	for i in mini(4, turma.size()):
		_poe(turma[i], [118.0, 782.0, 236.0, 664.0][i], i)
		gente[turma[i]]["placa"].visible = false
		gente[turma[i]]["node"].scale.x = -E if i % 2 == 0 else E
	var pr: Sprite2D = cena.get_node("Predio")
	pr.texture = Art.tex(str(Guilda.SALAS[id]["art"]) + str(antes))
	var fita := Node2D.new()
	fita.z_index = 10
	mundo.add_child(fita)
	var corte := [0.0]
	fita.draw.connect(func():
		var y := chao - 150.0
		for lado in [-1, 1]:
			var pts := PackedVector2Array()
			for i in 13:
				var u := i / 12.0
				var k: float = corte[0]
				pts.append(Vector2(450.0 + lado * (430.0 - u * 430.0 * (1.0 - k * 0.55)), y + sin(u * PI * 0.5) * 26.0 * (1.0 - k) + k * u * u * 330.0))
			fita.draw_polyline(pts, Color("8a1420"), 34.0, true)
			fita.draw_polyline(pts, Color("e8344a"), 26.0, true)
		if corte[0] <= 0.01:
			for a in [-0.6, 0.6]:
				fita.draw_circle(Vector2(450 + 46 * a * 1.4, y + 20), 32, Color("8a1420"))
				fita.draw_circle(Vector2(450 + 46 * a * 1.4, y + 20), 26, Color("ff5a6e"))
			fita.draw_circle(Vector2(450, y + 26), 17, Color("ffd0d8")))
	await _escurece(0.0)
	var tq := Control.new()
	tq.name = "CortaFita"
	tq.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(tq)
	tq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dica := UiKit.label("Toque para cortar a fita!", 38, Color("fff2c0"), 10, HORIZONTAL_ALIGNMENT_CENTER, true)
	dica.position = Vector2(0, topo_painel + 60)
	dica.size = Vector2(900, 50)
	tq.add_child(dica)
	UiKit.pulse(dica)
	var ok := [tela.quieto()]
	tq.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: ok[0] = true)
	while not ok[0] and is_inside_tree():
		await get_tree().process_frame
	tq.queue_free()
	Sfx.play("whoosh", 1.4)
	create_tween().tween_method(func(k):
		corte[0] = k
		fita.queue_redraw(), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await get_tree().create_timer(0.3).timeout
	Guilda.inaugura(id)
	tela._viu("nv_s_" + id)
	Sfx.play("fanfare")
	fx.dust(pr.position + Vector2(0, 140), 26, 300, 70, 1.2)
	pr.texture = Art.tex(str(Guilda.SALAS[id]["art"]) + str(Guilda.fase_arte(id)))
	var e := Vector2.ONE * 560.0 / pr.texture.get_width()
	pr.position.y = chao - 66.0 - pr.texture.get_height() * e.y * 0.42
	pr.scale = e * Vector2(1.25, 0.6)
	pr.create_tween().tween_property(pr, "scale", e, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for x in gente:
		gente[x]["node"].celebrate(true)
	for q in 9:
		get_tree().create_timer(0.16 * q).timeout.connect(func():
			if is_instance_valid(fx):
				fx.feathers(Vector2(randf_range(80, 820), tela.TOPO + randf_range(60, 300)), [Color("ff5a6e"), Color("ffd84a"), Color("5ac8ff"), Color("8fe07a")][q % 4], 8, 260, 16, 1.8)
				fx.sparkles(Vector2(randf_range(120, 780), tela.TOPO + randf_range(80, 420)), Color("ffe9a0"), 12, 120, 1.0))
	var n := Guilda.sala(id)
	var nome := UiKit.label(str(Guilda.SALAS[id]["nome"]), 52, Color("fff2c0"), 14, HORIZONTAL_ALIGNMENT_CENTER, true)
	nome.position = Vector2(0, tela.TOPO + 40)
	nome.size = Vector2(900, 70)
	ui.add_child(nome)
	var gan: String = tr(Guilda.SALAS[id]["marcos"][n]) if Guilda.SALAS[id]["marcos"].has(n) else tr(Guilda.SALAS[id]["cada"])
	var sub := UiKit.label("%s  ·  %s" % [tr("Nível %d") % n, gan], 28, Color("cfe8ff"), 9, HORIZONTAL_ALIGNMENT_CENTER, true)
	sub.position = Vector2(20, tela.TOPO + 112)
	sub.size = Vector2(860, 80)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.add_child(sub)
	UiKit.pop_in(nome)
	UiKit.pop_in(sub, 0.3)
	await get_tree().create_timer(2.6).timeout
	if id == "cozinha" and n == 1:
		tela._viu("ordem")
		for x in Guilda.todos():
			Guilda.h(x)["tar"] = Guilda.tarefa_padrao(x)
			Guilda.h(x)["t0"] = maxi(Guilda.agora(), int(Guilda.h(x)["cansa"]))
		Guilda.salva()
	var ch := "%s%d" % [id, n]
	if AULA.has(ch) and not tela.quieto():
		await tela._guia(AULA[ch].map(func(a): return {"title": a[0], "art": tela._figura(a[1]), "text": a[2]}))
	if ch == "salao3":
		tela._viu("equipe2")
	await _escurece(1.0)
	nome.queue_free()
	sub.queue_free()
	tela.ocupado = false
	_monta()
	tela._atualiza()
	await _escurece(0.0)


func _escurece(a: float, s := 0.26) -> void:
	var tw := create_tween()
	tw.tween_property(preto, "color:a", a, s)
	await tw.finished


# ---------------- reunião: a ordem do dia ----------------

func _abre_reuniao() -> void:
	if reuniao or tela.ocupado:
		return
	tela.ocupado = true
	Sfx.play("chime", 0.6)
	tela.fx.text(Vector2(450, tela.TOPO + 200), "Reunião!", Color("ffe08a"), 60, 1.2)
	Guilda.acerta()
	await _escurece(1.0, 0.35)
	reuniao = true
	quer.clear()
	for x in Guilda.em_casa():
		quer[x] = {"t": str(Guilda.h(x)["tar"]), "dorme": bool(Guilda.h(x)["dorme"]) and Guilda.descansa_em(x) > 0}
	sel = quer.keys()[0] if not quer.is_empty() else ""
	_monta()
	mundo.position.y = -(PAINEL_REUNIAO - PAINEL)
	for c in ui.get_children():
		if c.name.begins_with("Olhar"):
			c.visible = false
	await _escurece(0.0, 0.35)
	if not tela.quieto() and not Guilda.vistos("reuniao"):
		tela._viu("reuniao")
		await tela._foca(func(): return painel.find_child("Q_" + sel, true, false), "Escolha alguém da mesa.", func(): return false if _toq == "" else true)
		_toq = ""
		await tela._foca(func(): return painel.find_child("Tarefas", true, false), "Agora escolha o que essa pessoa vai fazer. A estrela marca o ofício: metade do tempo.", func(): return _toq == "tarefa")
		await tela._foca(func(): return painel.find_child("Encerra", true, false), "Quando todos tiverem tarefa, encerre a reunião. Cada um vai para o seu lugar.", func(): return not reuniao)


var _toq := ""


func _escolhe(x: String) -> void:
	_toq = "gente"
	sel = x
	Sfx.play("pop1")
	for q in gente:
		gente[q]["node"].celebrate(q == x)
	_monta_painel()


func _painel_reuniao(v: VBoxContainer) -> void:
	var l := UiKit.hbox(8)
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(l)
	var lado := minf(136.0, 852.0 / maxf(1.0, quer.size()) - 8.0)
	for x in quer:
		var b := GUi.bt("", Vector2(lado, 124), x == sel, 18)
		b.name = "Q_" + str(x)
		var r := GUi.retrato(x, 86)
		r.position = Vector2(lado * 0.5 - 56, 16)
		b.add_child(r)
		var ic := Art.rect("v_estalagem_1" if quer[x]["dorme"] else icone_tarefa(quer[x]["t"]), Vector2(50, 50))
		ic.position = Vector2(lado * 0.5 + 12, 62)
		b.add_child(ic)
		b.pressed.connect(_escolhe.bind(x))
		l.add_child(b)
	if sel != "":
		var h: Dictionary = Guilda.HEROIS[sel]
		var c := Guilda.descansa_em(sel)
		v.add_child(UiKit.label("%s  ·  %s  ·  %s" % [tr(h["nome"]), tr(Guilda.PROF[h["prof"]]["nome"]), tr("ofício nível %d") % Guilda.oficio(sel)] + ("  ·  " + tr("cansado: %s") % Guilda.tempo(c) if c > 0 else ""), 22, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
		var g := GridContainer.new()
		g.name = "Tarefas"
		g.columns = 3
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 7)
		v.add_child(g)
		var ts := Guilda.tarefas()
		ts.sort_custom(func(a, b): return Guilda.especialista(sel, a) and not Guilda.especialista(sel, b))
		if c > 0:
			ts.push_front("dorme")
		for tf in ts:
			g.add_child(_bt_tarefa(tf))
	var en := GUi.bt("Encerrar reunião", Vector2(860, 74), true, 28)
	en.name = "Encerra"
	en.position = Vector2(20, Lay.h() - Lay.bottom() - 84)
	en.pressed.connect(_encerra)
	painel.add_child(en)


func _bt_tarefa(tf: String) -> Button:
	var on: bool = quer[sel]["dorme"] if tf == "dorme" else (quer[sel]["t"] == tf and not quer[sel]["dorme"])
	var esp := tf != "dorme" and Guilda.especialista(sel, tf)
	var b := GUi.bt("", Vector2(281, 94), on, 18)
	b.name = "Faz_" + tf
	var ic := Art.rect("v_estalagem_1" if tf == "dorme" else icone_tarefa(tf), Vector2(58, 58))
	ic.position = Vector2(8, 14)
	b.add_child(ic)
	var nm := UiKit.label(("★ " if esp else "") + tr("Descansar" if tf == "dorme" else (Guilda.MAT[tf][0] if Guilda.ITEM.has(tf) else Guilda.nome_tarefa(tf))), 18, Color("ffe08a") if esp and not on else Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
	nm.position = Vector2(72, 8)
	nm.clip_text = true
	nm.size = Vector2(204, 26)
	b.add_child(nm)
	var sub := ""
	if tf == "dorme":
		sub = tr("2x mais rápido")
	elif tf == "obra":
		sub = tr("vale por dois") if esp else tr("acelera a obra")
	elif tf == "treina":
		sub = "%s · %s" % [Guilda.tempo(Guilda.ciclo(sel, tf)), tr("+%d exp.") % Guilda.xp_treino()]
	else:
		sub = "%s · %d/%d" % [Guilda.tempo(Guilda.ciclo(sel, tf)), Guilda.tem_mat(tf), Guilda.cabe(tf)]
	var sl := UiKit.label(sub, 16, Color("ffb45a") if Guilda.MAT.has(tf) and Guilda.tem_mat(tf) >= Guilda.cabe(tf) else Color("fff0d0"), 5)
	sl.position = Vector2(72, 33)
	b.add_child(sl)
	if Guilda.ITEM.has(tf):
		var cx := UiKit.hbox(2, false)
		cx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cx.position = Vector2(72, 56)
		for k in Guilda.ITEM[tf]["custo"]:
			cx.add_child(Art.rect(str(Guilda.MAT[k][1]), Vector2(26, 26)))
			var falta: bool = Guilda.tem_mat(k) < int(Guilda.ITEM[tf]["custo"][k])
			cx.add_child(UiKit.label(str(Guilda.ITEM[tf]["custo"][k]) + "  ", 16, Color("ff9a8a") if falta else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
		b.add_child(cx)
	b.pressed.connect(func():
		_toq = "tarefa"
		quer[sel] = {"t": quer[sel]["t"], "dorme": true} if tf == "dorme" else {"t": tf, "dorme": false}
		Sfx.play("upgrade", 1.3, -8.0)
		fx.sparkles(gente[sel]["node"].position + Vector2(0, -150), Guilda.HEROIS[sel]["cor"].lightened(0.3), 10, 70)
		_monta_painel())
	return b


func _encerra() -> void:
	if not reuniao:
		return
	Sfx.play("chime", 0.8)
	for x in quer:
		if Guilda.descansa_em(x) > 0:
			Guilda.dorme(x, quer[x]["dorme"])
		if str(Guilda.h(x)["tar"]) != str(quer[x]["t"]):
			Guilda.manda(x, str(quer[x]["t"]))
	Guilda.salva()
	reuniao = false
	# todos saem andando, cada um para o seu lado
	for x in gente.keys():
		if Guilda.lugar_de(x) != "salao":
			_anda(x, -140.0 if gente[x]["x"] < 450.0 else 1040.0, true)
	for x in gente.keys():
		if Guilda.lugar_de(x) != "salao":
			gente.erase(x)
	for x in gente:
		gente[x]["node"].celebrate(false)
	create_tween().tween_property(mundo, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	for c in ui.get_children():
		if c.name.begins_with("Olhar"):
			c.visible = true
	tela.ocupado = false
	tela._atualiza()


# ---------------- aulas do lugar ----------------

func _ao_entrar() -> void:
	if tela.quieto():
		return
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or tela.ocupado:
		return
	if id == "salao" and not Guilda.vistos("partida") and Guilda.vitorias() == 0:
		await tela._foca(func(): return painel.find_child("Faz_Missoes", true, false), "Os pedidos chegam aqui. Toque em Missões.", func(): return tela.folha != null)
	elif id == "salao" and Guilda.vistos("ordem") and not Guilda.vistos("reuniao"):
		await tela._foca(func(): return painel.find_child("Faz_Reuniao", true, false), "Toque o sino da Reunião para combinar as tarefas.", func(): return tela.ocupado)
	elif id == "cozinha" and Guilda.sala("cozinha") == 0 and not Guilda.e()["obras"].has("cozinha") and Guilda.trava_obra("cozinha") == "":
		await tela._foca(func(): return painel.find_child("Faz_Obra", true, false), "Veja o que a obra pede. A primeira fica pronta em um minuto.", func(): return tela.folha != null)
		if tela.folha:
			await get_tree().create_timer(0.3).timeout
			await tela._foca(func(): return tela.folha.find_child("ComecaObra", true, false) if tela.folha else null, "Selos e materiais pagam a obra. Comece!", func(): return tela.folha == null)
	elif Guilda.pronta(id):
		await tela._foca(func(): return painel.find_child("Faz_Inaugura", true, false), "Tudo pronto. Vamos inaugurar?", func(): return tela.ocupado)
	elif _nivel() > 0 and not gente.is_empty() and not Guilda.vistos("toca_gente") and Guilda.vistos("reuniao") and id != "mirante":
		tela._viu("toca_gente")
		var x: String = gente.keys()[0]
		await Foco.passo(tela, {"txt": tr("%s está aqui. Toque para ouvir o que tem a dizer. Os pontos brilhantes também contam coisas do lugar.") % tr(Guilda.HEROIS[x]["nome"]), "feito": func() -> bool: return caixa != null, "alvo": func() -> Rect2:
			var a: Node2D = gente[x]["node"] if gente.has(x) else null
			return Rect2(a.position + Vector2(-70, -330), Vector2(140, 330)) if is_instance_valid(a) else Rect2(450, 900, 0, 0)})
