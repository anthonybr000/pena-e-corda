extends CanvasLayer
## Cenas curtas da guilda, montadas na hora com os bonecos e cenários do jogo (nada de vídeo nem imagem nova):
## a chegada de cada herói e o fim de cada missão, que muda com a missão, com quem foi e com quem mais ajudou.
##   await Cena.chegada(pai, ["kaia"])          await Cena.fim(pai, dados)

const Actor = preload("res://scripts/actor.gd")
const Bg = preload("res://scripts/bg.gd")
const Fx = preload("res://scripts/fx.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")
const Guilda = preload("res://scripts/guilda.gd")
const GUi = preload("res://scripts/guilda_ui.gd")

## O que diz quem mais ajudou, em cada missão.
const FALA := {
	"ninho": {
		"kaia": "Oito patas. Contei uma por uma enquanto cortava os fios.",
		"toras": "Ela pulou três vezes. Meu escudo só reclamou de uma.",
		"mirela": "O veneno era feio, mas a folha certa cresce em qualquer gruta.",
		"teo": "Já tenho o refrão: \"Tecelã, Tecelã, hoje não tem amanhã\"!",
		"dorn": "Teia gruda em tudo, menos em martelo bem batido.",
		"pim": "Seda queima LINDO. Digo... salvamos os aldeões!"},
	"estrada": {
		"kaia": "Ladrão que avisa que vai atirar merece perder o arco.",
		"toras": "Esta estrada agora tem portão. O portão sou eu.",
		"mirela": "Ninguém rouba comida de quem já perdeu a casa.",
		"teo": "Eles levaram meu alaúde. Por dez segundos. Foram os piores dez da vida deles.",
		"dorn": "Porta fechada, meus amigos. Voltem outro dia. Ou melhor, não voltem.",
		"pim": "Eles correram pro mato, o mato fez BUM. Ninguém ficou bravo comigo, né?"},
	"urso": {
		"kaia": "Bicho grande, coração mole. Saiu lambendo a pata.",
		"toras": "Ele empurrou, eu empurrei. Foi respeitoso.",
		"mirela": "Ele só queria mel e silêncio. Agora tem os dois, longe daqui.",
		"teo": "Cantei baixinho e ele bocejou. Não sei se fico feliz ou ofendido.",
		"dorn": "Ferro! Sentem esse cheiro? Tem ferro bom nesta encosta!",
		"pim": "Prometi não explodir o urso. Cumpri! A pedra do lado, não."},
}
## Nas outras missões, uma fala do jeito de cada um.
const FIM := {
	"kaia": ["Rápido, limpo e sem barulho. Quase sem barulho.", "Ele piscou. Foi aí que acabou."],
	"toras": ["Fiquei na frente. É onde eu sei ficar.", "Ninguém passou. Ninguém ia passar."],
	"mirela": ["Está todo mundo inteiro? Deixa eu contar os dedos.", "Até bicho bravo merece um chazinho depois."],
	"teo": ["Isso não foi uma luta. Foi um refrão!", "Alguém anotou a parte em que eu fui incrível?"],
	"dorn": ["Bati onde precisava. Só onde precisava.", "Trabalho firme. Gostei do encaixe."],
	"pim": ["Vocês viram? VOCÊS VIRAM? De novo, de novo!", "Sobrou meio foguete. Posso?"],
}
## A resposta de outro da equipe.
const RESP := {
	"kaia": ["Dividimos o crédito. O pagamento, não.", "Da próxima, eu vou na frente."],
	"toras": ["Todo mundo de volta. É isso que conta.", "Fecho a porta quando o último entrar."],
	"mirela": ["Sentem aí, deixa eu ver esses arranhões.", "Plantei uma flor no caminho. Para marcar."],
	"teo": ["Isso rende uns quatro versos. Cinco, se eu aumentar um pouco.", "Quem está com fome? Eu estou com fome."],
	"dorn": ["Me dá essa lâmina. Está pedindo um fio novo.", "Trouxe uma pedra para o muro. Só faltam umas mil."],
	"pim": ["Posso contar essa história com mais explosão?", "Na minha caverna ninguém volta para buscar ninguém. Gostei daqui."],
}
const SEM_PODER := "E sem poder nenhum! Só no braço e na cabeça."

signal fim_cena
signal _segue

var palco: Node2D
var bg: Node2D
var fx: Node2D
var root: Control
var preto: ColorRect
var caixa: PanelContainer
var pulou := false
var papo := false             # conversa: a fala espera o toque
var _toque := false
var chao := 1000.0
var H := 1600.0


static func _nova(pai: Node) -> CanvasLayer:
	var c = load("res://scripts/guilda_cena.gd").new()
	pai.add_child(c)
	return c


static func chegada(pai: Node, ids: Array) -> void:
	var c = _nova(pai)
	await c._chegada(ids)
	c.queue_free()


## Conversa na fogueira. Devolve o presente da resposta escolhida ("xp" ou "sono").
static func fogueira(pai: Node, id: String, n: int) -> String:
	var c = _nova(pai)
	c.papo = true
	var r: String = await c._fogueira(id, n)
	c.queue_free()
	return r


static func fim(pai: Node, dd: Dictionary) -> void:
	var c = _nova(pai)
	await c._fim(dd)
	c.queue_free()


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	H = Lay.h()
	chao = H - Lay.bottom() - 330.0 - 112.0
	palco = Node2D.new()
	add_child(palco)
	root = Control.new()
	root.theme = UiKit.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _toque = true; _segue.emit())
	for r in [Rect2(0, 0, 900, Lay.top() + 118), Rect2(0, H - Lay.bottom() - 330, 900, 340 + Lay.bottom())]:
		var b := ColorRect.new()
		b.color = Color(0.04, 0.03, 0.05)
		b.position = r.position
		b.size = r.size
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(b)
	var pular := UiKit.button("Pular", Vector2(150, 62), false, 22)
	pular.position = Vector2(734, Lay.top() + 26)
	pular.pressed.connect(func(): pulou = true; _segue.emit())
	root.add_child(pular)
	preto = ColorRect.new()
	preto.color = Color(0.04, 0.03, 0.05, 1)
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(preto)
	preto.position = Vector2(0, Lay.top() + 118)
	preto.size = Vector2(900, H - Lay.top() - Lay.bottom() - 118 - 330)


func _limpa_palco(regiao: int, tom: Color) -> void:
	for c in palco.get_children():
		c.queue_free()
	palco.transform = Transform2D.IDENTITY
	bg = Bg.new()
	bg.fit(chao, Vector2(450, H * 0.5))
	palco.add_child(bg)
	bg.setup(regiao)
	bg.modulate = tom
	if regiao == 10 or regiao == 11:      # gruta: o teto precisa alcançar o alto da cena
		bg.scale = Vector2(1.55, 1.55)
		bg.position = Vector2(450, chao) * (1.0 - 1.55)
	fx = Fx.new()
	fx.z_index = 20
	palco.add_child(fx)


func _boneco(look: String, x: float, dy: float, esc: float, direita: bool) -> Node2D:
	var a = Actor.new()
	esc *= 1.12
	a.look = Guilda.look(look) if Guilda.HEROIS.has(look) else look
	a.position = Vector2(x, chao + dy)
	a.scale = Vector2(-esc if direita else esc, esc)
	palco.add_child(a)
	palco.move_child(fx, -1)
	return a


func _t(s: float) -> void:
	if not pulou and is_inside_tree():
		await get_tree().create_timer(s).timeout


func _escuro(v: float, s := 0.28) -> void:
	if pulou:
		return
	var tw := create_tween()
	tw.tween_property(preto, "color:a", v, s)
	await tw.finished


## Câmera: aproxima de um ponto do palco.
func _camera(p: Vector2, z: float, s: float) -> void:
	var de := palco.transform
	var meio := Vector2(450, Lay.top() + 118 + (H - Lay.top() - Lay.bottom() - 448) * 0.52)
	var o := meio - p * z
	# nunca mostra além das beiradas do cenário
	o.x = clampf(o.x, 900.0 - 900.0 * z, 0.0)
	o.y = clampf(o.y, (H - Lay.bottom() - 330.0) - (chao + 150.0) * z, 0.0) if z > 1.001 else 0.0
	var ate := Transform2D(0.0, Vector2(z, z), 0.0, o)
	create_tween().tween_method(func(k): palco.transform = de.interpolate_with(ate, k), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _fala(id: String, texto: String, seg := 3.4) -> void:
	if pulou:
		return
	if caixa:
		caixa.queue_free()
	var p := UiKit.panel(Vector2(868, 0))
	caixa = p
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = Vector2(16, H - Lay.bottom() - 300)
	root.add_child(p)
	var h := UiKit.hbox(16, false)
	p.add_child(h)
	if Guilda.HEROIS.has(id):
		h.add_child(GUi.retrato(id, 150))
	elif id == "":
		h.add_child(Art.rect("it_selo", Vector2(120, 120)))
	else:
		h.add_child(Art.rect("retrato_arch", Vector2(160, 160)))
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.label(str(Guilda.HEROIS[id]["nome"]) if Guilda.HEROIS.has(id) else ("Arch" if id != "" else "Diário da guilda"), 26, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	var l := UiKit.label(texto, 25, UiKit.CREAM, 4)
	v.add_child(UiKit.wrap(l, 640.0))
	if papo:
		v.add_child(UiKit.label("toque para continuar", 17, Color(1, 1, 1, 0.5), 3))
	l.visible_ratio = 0.0
	var dur := texto.length() / 46.0
	var tw := l.create_tween()
	tw.tween_property(l, "visible_ratio", 1.0, dur)
	_toque = false
	var t0 := Time.get_ticks_msec()
	while is_inside_tree() and not pulou:
		await get_tree().process_frame
		var q := (Time.get_ticks_msec() - t0) / 1000.0
		if _toque:
			_toque = false
			if l.visible_ratio < 1.0:
				tw.kill()
				l.visible_ratio = 1.0
			else:
				break
		if q > dur + (90.0 if papo else seg):
			break
	if is_instance_valid(p):
		p.queue_free()
	caixa = null


# ---------------- chegada ----------------

func _chegada(ids: Array) -> void:
	Sfx.play_music("calm")
	_limpa_palco(0, Color(0.84, 0.62, 0.55).lerp(Color.WHITE, Guilda.erguido()))
	for q in [["v_estalagem_%d" % Guilda.fase_arte("aloj"), 660.0, -60.0, 380.0], ["v_torre_%d" % Guilda.fase_arte("salao"), 240.0, -86.0, 360.0]]:
		var s := Sprite2D.new()
		s.texture = Art.tex(str(q[0]))
		s.scale = Vector2.ONE * float(q[3]) / s.texture.get_width()
		s.position = Vector2(float(q[1]), chao + float(q[2]) - s.texture.get_height() * s.scale.y * 0.40)
		if str(q[0]).ends_with("0"):
			s.modulate = Color(0.62, 0.52, 0.50)
		palco.add_child(s)
	var arch := _boneco("arch", 700, 26, 1.45, false)
	arch.scale.x = -absf(arch.scale.x)      # Arch olha para a direita no desenho; aqui ele espera quem vem da esquerda
	await _escuro(0.0, 0.5)
	if ids.size() > 1:
		await _fala("arch", "Esta foi a casa dos Vigias. Queimou há doze anos, mas a lareira ficou. Quem quiser ajudar a reerguer tem trabalho, sopa e pagamento.", 4.2)
	var lugar := [330.0, 440.0, 220.0]
	for i in ids.size():
		if pulou:
			break
		var id: String = ids[i]
		var h: Dictionary = Guilda.HEROIS[id]
		var a := _boneco(id, -120.0, [30.0, -4.0, 8.0][i % 3], 1.45, true)
		var x: float = lugar[i % 3] if ids.size() > 1 else 400.0
		var tw := a.create_tween()
		tw.tween_property(a, "position:x", x, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		for q in 4:
			get_tree().create_timer(0.24 * q + 0.1).timeout.connect(func(): Sfx.play("thud", 1.7, -16.0))
		await _t(1.2)
		if pulou:
			break
		a.celebrate(true)
		fx.sparkles(Vector2(x, chao - 160), h["cor"].lightened(0.3), 18, 120, 1.1)
		fx.ring(Vector2(x, chao - 130), h["cor"], 190, 14, 0.5)
		Sfx.play("fanfare", 1.15, -4.0)
		_camera(Vector2(x + 40, chao - 170), 1.32, 0.5)
		var nome := UiKit.label(tr(h["nome"]).to_upper(), 84, h["cor"].lightened(0.35), 14, HORIZONTAL_ALIGNMENT_CENTER, true)
		nome.position = Vector2(0, Lay.top() + 150)
		nome.size = Vector2(900, 100)
		root.add_child(nome)
		var sub := UiKit.label("%s  ·  %s" % [tr(h["titulo"]), tr(Guilda.PAPEL[h["papel"]]["nome"])], 27, UiKit.CREAM, 8, HORIZONTAL_ALIGNMENT_CENTER, true)
		sub.position = Vector2(0, Lay.top() + 252)
		sub.size = Vector2(900, 40)
		root.add_child(sub)
		UiKit.pop_in(nome)
		await _fala(id, str(h["chega"]), 3.0)
		nome.queue_free()
		sub.queue_free()
		a.celebrate(false)
		_camera(Vector2(450, Lay.top() + 118 + (H - Lay.top() - Lay.bottom() - 448) * 0.52), 1.0, 0.45)
		await _t(0.45)
	if ids.size() == 1 and not pulou:
		var resp := {"teo": "Então a cozinha é sua. Só não queime a casa de novo.", "dorn": "Aquela parede ali já pediu socorro duas vezes.", "pim": "Combinado. E as bombas ficam do lado de fora."}
		if resp.has(ids[0]):
			await _fala("arch", str(resp[ids[0]]), 2.6)
	await _escuro(1.0)
	fim_cena.emit()


# ---------------- conversa na fogueira ----------------

func _fogueira(id: String, n: int) -> String:
	const Papo = preload("res://scripts/guilda_papo.gd")
	var c: Dictionary = Papo.CONVERSA[id][n]
	Sfx.play_music("calm")
	_limpa_palco(2, Color(1.0, 1.0, 1.08))
	# luz do fogo no chão
	var luz := Node2D.new()
	luz.position = Vector2(450, chao + 40)
	palco.add_child(luz)
	luz.draw.connect(func():
		for i in 9:
			luz.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
			luz.draw_circle(Vector2.ZERO, 430.0 - 42.0 * i, Color(1.0, 0.55, 0.22, 0.055)))
	var ele := _boneco(id, 250, 30, 1.5, true)
	var arch := _boneco("arch", 655, 34, 1.4, false)
	ele.modulate = Color(1.08, 0.92, 0.80)
	arch.modulate = Color(1.08, 0.92, 0.80)
	arch.scale.x = -absf(arch.scale.x)
	_brasas(1.7)
	_camera(Vector2(450, chao - 120.0), 1.18, 0.01)
	await _escuro(0.0, 0.5)
	var nome := UiKit.label(str(c["nome"]), 46, Color("ffd9a0"), 10, HORIZONTAL_ALIGNMENT_CENTER, true)
	nome.position = Vector2(0, Lay.top() + 150)
	nome.size = Vector2(900, 70)
	root.add_child(nome)
	UiKit.pop_in(nome)
	Sfx.play("chime", 0.8, -6.0)
	for i in c["fala"].size():
		if i == c["fala"].size() - 1:
			_camera(Vector2(330, chao - 160.0), 1.42, 0.7)
		await _fala(id, str(c["fala"][i]))
	# pular leva direto à escolha: ela sempre é sua
	pulou = false
	preto.color.a = 0.0
	var esc := [-1]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.position = Vector2(30, H - Lay.bottom() - 316)
	root.add_child(v)
	v.add_child(UiKit.label("O que você diz?", 24, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	for i in 2:
		var b := UiKit.button(str(c["ops"][i][0]), Vector2(840, 86), true, 26)
		b.name = "Resposta_%d" % i
		b.pressed.connect(func(): esc[0] = i)
		v.add_child(b)
		UiKit.pop_in(b, 0.08 * i)
	while esc[0] < 0 and is_inside_tree():
		await get_tree().process_frame
	v.queue_free()
	var op: Array = c["ops"][esc[0]]
	await _fala("arch", str(op[0]))
	ele.celebrate(true)
	fx.sparkles(ele.position + Vector2(0, -170), Color("ffc0d8"), 16, 90, 1.1)
	await _fala(id, str(op[1]))
	ele.celebrate(false)
	await _escuro(1.0, 0.25)
	return str(op[2])


# ---------------- fim de missão ----------------

func _fim(dd: Dictionary) -> void:
	var m: String = dd["missao"]
	var info: Dictionary = Guilda.MISSOES[m]
	var eq: Array = dd["equipe"]
	var astro: String = dd["destaque"]
	var outros := eq.filter(func(x): return x != astro)
	Sfx.play_music("calm")
	# 1. o lugar: quem perdeu vai embora e quem foi salvo aparece
	_limpa_palco(int(info["regiao"]), Color(1.5, 1.42, 1.75) if m == "ninho" else Color.WHITE)
	var xs := [150.0, 262.0, 366.0]
	var tr := []
	for i in 3:
		tr.append(_boneco(eq[i], xs[i], [-26.0, 24.0, 0.0][i], 1.4, true))
	var foge := []
	for i in info["inimigos"].size():
		var e: Dictionary = info["inimigos"][i]
		var a := _boneco(str(e["look"]), 640.0 + 90.0 * i, 10.0 - 20.0 * i, 1.4 * float(e["big"]), true)
		foge.append(a)
	await _escuro(0.0, 0.4)
	for a in foge:
		var tw: Tween = a.create_tween()
		tw.tween_property(a, "position:x", 1250.0, 2.1 if m in ["urso", "cinzas"] else 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fx.dust(a.position, 10, 90, 34, 0.9)
	Sfx.play("roar", 1.3, -8.0)
	for a in tr:
		a.celebrate(true)
	await _t(1.1)
	match m:
		"ninho":
			for i in int(dd["obj"]):
				var g := _boneco("nico", 880.0, 18.0 - 14.0 * i, 1.3, false)
				g.modulate = [Color.WHITE, Color(0.86, 0.92, 1.1), Color(1.08, 0.95, 0.86)][i % 3]
				var tw: Tween = g.create_tween()
				tw.tween_interval(0.12 * i)
				tw.tween_property(g, "position:x", 560.0 + 96.0 * i, 0.7).set_ease(Tween.EASE_OUT)
			await _t(1.0)
		_:
			for i in maxi(1, int(dd["obj"])):
				var s := Sprite2D.new()
				s.texture = Art.tex("pg_" + str(info["pg"]))
				s.scale = Vector2.ONE * 0.62
				var fim_p := Vector2(560 + 108 * i, chao - 34)
				s.position = fim_p - Vector2(0, 420)
				palco.add_child(s)
				var tw: Tween = s.create_tween()
				tw.tween_interval(0.12 * i)
				tw.tween_property(s, "position", fim_p, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				tw.tween_callback(func(): fx.dust(fim_p + Vector2(0, 30), 5, 60, 26, 0.6); Sfx.play("land", 1.0, -6.0))
			await _t(1.0)
	# 2. quem mais ajudou, de perto
	if not pulou:
		var k := eq.find(astro)
		for i in 3:
			if i != k:
				tr[i].celebrate(false)
		_camera(Vector2(xs[k] + 60.0, chao - 165.0), 1.55, 0.6)
		tr[k].play_attack()
		await _t(0.55)
		fx.sparkles(tr[k].position + Vector2(0, -160), Guilda.HEROIS[astro]["cor"].lightened(0.3), 20, 130, 1.1)
		Sfx.play("chime", 1.0)
		await _fala(astro, str(FALA[m][astro]) if FALA.has(m) else str(FIM[astro][int(Guilda.feita(m)["v"]) % 2]), 3.4)
	# 3. de volta à sede, ao entardecer: os outros dois respondem
	await _escuro(1.0, 0.25)
	if not pulou:
		_limpa_palco(0, Color(1.0, 0.82, 0.72))
		for q in [["v_oficina_%d" % Guilda.fase_arte("oficina"), 660.0, -60.0, 400.0], ["v_torre_%d" % Guilda.fase_arte("salao"), 210.0, -86.0, 350.0]]:
			var s := Sprite2D.new()
			s.texture = Art.tex(str(q[0]))
			s.scale = Vector2.ONE * float(q[3]) / s.texture.get_width()
			s.position = Vector2(float(q[1]), chao + float(q[2]) - s.texture.get_height() * s.scale.y * 0.40)
			if str(q[0]).ends_with("0"):
				s.modulate = Color(0.62, 0.52, 0.50)
			palco.add_child(s)
		var a := _boneco(outros[0], 300, 18, 1.5, true)
		var b := _boneco(outros[1], 590, 22, 1.5, false)
		_boneco(astro, 450, -14, 1.4, true).celebrate(true)
		_brasas()
		await _escuro(0.0, 0.3)
		var n := int(Guilda.feita(m)["v"])
		a.celebrate(true)
		await _fala(outros[0], SEM_PODER if bool(dd.get("sem_poder", false)) else str(RESP[outros[0]][n % 2]), 2.8)
		a.celebrate(false)
		if n <= 1:
			await _fala("", str(info["final"]), 4.2)
		else:
			b.celebrate(true)
			await _fala(outros[1], str(RESP[outros[1]][(n + 1) % 2]), 2.8)
	await _escuro(1.0)
	fim_cena.emit()


## Fogueira no meio do pátio.
func _brasas(esc := 1.0) -> void:
	var f := Node2D.new()
	f.scale = Vector2(esc, esc)
	f.position = Vector2(450, chao + 54)
	palco.add_child(f)
	palco.move_child(fx, -1)
	var tt := [0.0]
	f.draw.connect(func():
		for i in 3:
			f.draw_line(Vector2(-46 + 14 * i, 8), Vector2(40 - 10 * i, -6 + 6 * i), Color("5a3a22"), 13.0, true)
		for i in 5:
			var x := (i - 2) * 13.0
			var alt := 52.0 + 18.0 * sin(tt[0] * (6.0 + i) + i * 1.9) - absf(x) * 0.7
			f.draw_colored_polygon(PackedVector2Array([Vector2(x - 13, 2), Vector2(x + sin(tt[0] * 5.0 + i) * 6.0, -alt), Vector2(x + 13, 2)]), Color(1.0, 0.55 + 0.1 * (i % 3), 0.18, 0.85))
			f.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, 2), Vector2(x + sin(tt[0] * 5.0 + i) * 3.0, -alt * 0.55), Vector2(x + 6, 2)]), Color(1.0, 0.88, 0.45, 0.95)))
	var tm := Timer.new()
	tm.wait_time = 0.04
	tm.autostart = true
	f.add_child(tm)
	tm.timeout.connect(func():
		tt[0] += 0.04
		f.queue_redraw()
		if randf() < 0.22:
			fx.sparkles(f.position + Vector2(0, -50), Color("ffb04a"), 1, 30, 1.0))
