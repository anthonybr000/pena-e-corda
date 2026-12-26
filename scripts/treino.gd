extends CanvasLayer
## Campo de treino: uma cena curta e segura em que o jogador faz o movimento novo com as próprias mãos.
##   await Treino.elementos(pai)   — escolhe um elemento, atira, junta cargas e solta tudo com o arco
##   await Treino.despertar(pai)   — toca no fio dourado e vê o dano dobrar
## Não gasta nada e não mexe no progresso.

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")
const Actor = preload("res://scripts/actor.gd")
const Bg = preload("res://scripts/bg.gd")
const Fx = preload("res://scripts/fx.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Vibra = preload("res://scripts/vibra.gd")

signal fim

var modo := "elementos"
var mundo: Node2D
var fx: Node2D
var hero: Node2D
var alvo: Node2D
var root: Control
var fala_lbl: Label
var pe: VBoxContainer          # botões do passo atual
var est                        # cargas do alvo
var arco                       # botão do arco
var barra                      # fio do Despertar
var chao := 900.0
var el := "fogo"
var cargas := 0
var _sinal := ""
var S := 1.6


static func elementos(pai: Node) -> void:
	await _abre(pai, "elementos")


static func despertar(pai: Node) -> void:
	await _abre(pai, "despertar")


static func _abre(pai: Node, m: String) -> void:
	if GameData.autotest:
		return
	var c = load("res://scripts/treino.gd").new()
	c.modo = m
	pai.add_child(c)
	await c.fim
	c.queue_free()


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var preto := ColorRect.new()
	preto.color = Color("0c1a12")
	preto.size = Vector2(900, Lay.h())
	add_child(preto)
	mundo = Node2D.new()
	add_child(mundo)
	chao = Lay.h() * 0.585
	var bg = Bg.new()
	bg.fit(chao, Vector2(450, Lay.h() * 0.8))
	mundo.add_child(bg)
	bg.setup(0)
	hero = Actor.new()
	hero.look = "arch"
	hero.position = Vector2(230, chao)
	hero.scale = Vector2(S, S)
	mundo.add_child(hero)
	alvo = Actor.new()
	alvo.look = "alvo"
	alvo.position = Vector2(690, chao)
	alvo.scale = Vector2(S, S)
	mundo.add_child(alvo)
	fx = Fx.new()
	mundo.add_child(fx)
	root = Control.new()
	root.theme = UiKit.get_theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	# Oren ensina, no alto
	var p := UiKit.panel(Vector2(868, 0))
	p.position = Vector2(16, Lay.top() + 24)
	root.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	h.add_child(Art.rect("retrato_oren", Vector2(150, 150)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.label("Mestre Oren", 22, UiKit.GOLD, 4))
	fala_lbl = UiKit.wrap(UiKit.label("", 23, UiKit.CREAM, 4), 640.0)
	fala_lbl.custom_minimum_size.y = 96
	v.add_child(fala_lbl)
	est = Widgets.Estados.new()
	est.lado = 56.0
	est.position = Vector2(560, chao - 262.0 * S)
	est.custom_minimum_size = Vector2(260, 60)
	est.size = Vector2(260, 60)
	root.add_child(est)
	# mesa de couro para os botões
	var mesa := UiKit.panel(Vector2(868, Lay.h() - Lay.bottom() - chao - 70))
	mesa.position = Vector2(16, chao + 54)
	mesa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mesa)
	pe = VBoxContainer.new()
	pe.add_theme_constant_override("separation", 14)
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(pe)
	pe.position = Vector2(60, chao + 70)
	pe.size = Vector2(780, Lay.h() - Lay.bottom() - chao - 170)
	var pula := UiKit.button("Pular treino", Vector2(230, 54), false, 18)
	pula.name = "PularTreino"
	pula.position = Vector2(636, Lay.h() - Lay.bottom() - 92)
	pula.pressed.connect(_acaba)
	root.add_child(pula)
	pula.resized.connect(func(): pula.position.x = 866.0 - pula.size.x)      # textos longos crescem para a esquerda
	pula.position.x = 866.0 - maxf(pula.size.x, pula.get_combined_minimum_size().x)
	Sfx.play_music("calm")
	if modo == "despertar":
		_roteiro_despertar()
	else:
		_roteiro_elementos()


func _acaba() -> void:
	if is_queued_for_deletion() or has_meta("fim"):
		return
	set_meta("fim", true)
	Engine.time_scale = GameData.base_time_scale
	fim.emit()


func _limpa() -> void:
	for c in pe.get_children():
		pe.remove_child(c)
		c.queue_free()


func _fala(s: String) -> void:
	fala_lbl.text = s
	fala_lbl.visible_ratio = 0.0
	fala_lbl.create_tween().tween_property(fala_lbl, "visible_ratio", 1.0, minf(1.2, 0.02 * s.length()))
	Sfx.play("click", 0.8, -12.0)


## Um botão grande; devolve quando for tocado.
func _botao(txt: String, nome: String) -> void:
	var b := UiKit.button(txt, Vector2(560, 96), true, 34)
	b.name = nome
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): _sinal = nome)
	pe.add_child(b)
	UiKit.pop_in(b)
	_mao(b)


## Mão que bate no que deve ser tocado.
func _mao(c: Control) -> void:
	var m := Sprite2D.new()
	m.texture = Art.tex("mao")
	m.centered = false
	m.offset = -Vector2(93, 14)
	m.scale = Vector2(0.66, 0.66)
	m.z_index = 20
	c.add_child(m)
	var tw := m.create_tween().set_loops()
	tw.tween_method(func(k: float):
		m.position = c.size * Vector2(0.72, 0.55) + Vector2(0, 16.0 * absf(sin(k * PI))), 0.0, 1.0, 0.8)


func _espera(nome: String) -> bool:
	_sinal = ""
	while _sinal != nome:
		if has_meta("fim"):
			return false
		await get_tree().process_frame
	_sinal = ""
	return true


func _tempo(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _pos_alvo() -> Vector2:
	return Vector2(690, chao - 165.0 * S)


func _pos_arco() -> Vector2:
	return hero.position + Vector2(58, -118) * S


## Três flechas no alvo. Devolve quando chegam.
func _atira(cor: Color, n := 3, dano := 0, tam := 40) -> void:
	hero.shoot_pose(0.6)
	Sfx.play("arrow", 1.0, -2.0)
	for i in n:
		fx.orb(_pos_arco(), _pos_alvo() + Vector2(randf_range(-26, 26), randf_range(-26, 26)), cor, 0.10 + 0.07 * i, 0.26, Callable(), 1, 13.0, 0.0)
	await _tempo(0.10 + 0.07 * n + 0.26)
	alvo.hurt(0.7)
	fx.sparks(_pos_alvo(), cor, 14, 560, 0.4)
	Sfx.play("hit", 1.0, -2.0)
	if dano > 0:
		fx.text(_pos_alvo() + Vector2(0, -90), str(dano), Color("fff1d6"), tam, 1.1)


# ======================= elementos =======================

func _roteiro_elementos() -> void:
	_fala(tr("Teodor deixou a lição na parede. Vamos treinar, Arch. Qual elemento primeiro?"))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	pe.add_child(h)
	for e: String in GameData.TREE_ORDER:
		var b := UiKit.button("", Vector2(240, 210 / 1.35), false, 26)
		b.name = "El_" + e
		b.custom_minimum_size = Vector2(240, 210)
		var ic := Art.rect("it_" + str(GameData.ESSENCIA[e]), Vector2(120, 120))
		ic.position = Vector2(60, 14)
		b.add_child(ic)
		var l := UiKit.label(str(GameData.TREE[e]["name"]), 28, (GameData.TREE[e]["cor"] as Color).lightened(0.3), 8, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.position = Vector2(0, 138)
		l.size = Vector2(240, 44)
		b.add_child(l)
		b.pressed.connect(func():
			el = e
			_sinal = "el")
		h.add_child(b)
	UiKit.pop_in(h)
	if not await _espera("el"):
		return
	var cor: Color = GameData.TREE[el]["cor"]
	var marca: String = {"fogo": "brasa", "gelo": "geada", "raio": "faísca"}[el]
	_limpa()
	_fala(tr("Toque em Atirar. Cada jogada com 3 Flechas deixa uma carga no inimigo.") )
	_botao("Atirar!", "tiro")
	for i in 3:
		if not await _espera("tiro"):
			return
		await _atira(cor)
		cargas += 1
		_mostra_cargas()
		fx.text(_pos_alvo() + Vector2(0, -120), tr("+1 " + marca), cor.lightened(0.4), 38, 1.1)
		if i == 0:
			_fala(tr({"fogo": "Uma brasa! Ela queima o inimigo a cada jogada. Junte mais.", "gelo": "Geada! Quando enche, o inimigo congela e perde a vez. Junte mais.", "raio": "Uma faísca! Combos de x3 também fazem cair raios. Junte mais."}[el]))
	_limpa()
	_fala(tr("Três cargas! Agora o arco está cheio. Toque nele e solte tudo de uma vez."))
	var c := CenterContainer.new()
	pe.add_child(c)
	arco = Widgets.SkillButton.new()
	arco.name = "Arco"
	arco.custom_minimum_size = Vector2(260, 260)
	arco.meter = 1.0
	arco.shown = 1.0
	arco.fired.connect(func(): _sinal = "arco")
	c.add_child(arco)
	_mao(arco)
	if not await _espera("arco"):
		return
	_limpa()
	await _estoura(cor)
	var rs: Dictionary = GameData.REACOES[el]
	_fala(tr("Isso é uma reação! Quanto mais cargas, maior o estouro. E cada poder do arco reage de um jeito:"))
	for par in [["mira", "eq_arco"], ["corda", "ui_corda"], ["solar", "ui_solar"]]:
		var p := UiKit.panel(Vector2(780, 0))
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 14)
		p.add_child(l)
		l.add_child(Art.rect(par[1], Vector2(66, 66)))
		var vv := VBoxContainer.new()
		vv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(vv)
		vv.add_child(UiKit.label(str(rs[par[0]]["name"]), 24, cor.lightened(0.35), 4))
		vv.add_child(UiKit.wrap(UiKit.label(str(rs[par[0]]["desc"]), 19, UiKit.CREAM, 3), 640.0))
		pe.add_child(p)
		UiKit.pop_in(p)
	await _tempo(0.8)
	_botao("Entendi!", "ok")
	if await _espera("ok"):
		_acaba()


func _mostra_cargas() -> void:
	est.define([{"id": el, "art": "it_" + str(GameData.ESSENCIA[el]), "txt": "%d/3" % cargas, "cor": GameData.TREE[el]["cor"]}])


func _estoura(cor: Color) -> void:
	var p := _pos_alvo()
	hero.shoot_pose(1.0)
	Sfx.play("charge")
	fx.converge(_pos_arco(), cor, 26, 240, 0.4, 8.0)
	await _tempo(0.45)
	Sfx.play("arrow", 0.7)
	fx.streak(_pos_arco(), p, cor.lightened(0.5), 26.0, 0.25)
	await _tempo(0.12)
	for i in 3:
		fx.glow_flash(p + Vector2.from_angle(TAU * i / 3.0) * 60, cor, 130, 0.25)
		Sfx.play({"fogo": "fuse", "gelo": "ice", "raio": "zap"}[el], 1.0 + 0.15 * i, -3.0)
		await _tempo(0.10)
	cargas = 0
	est.define([])
	fx.onda(p, 460.0, 0.5)
	fx.glow_flash(p, cor.lightened(0.3), 420, 0.5)
	fx.ring(p, cor, 330, 24, 0.5)
	fx.sparks(p, cor.lightened(0.3), 44, 1100, 0.6)
	fx.shards(p, cor.lightened(0.2), 26, 820, 15, 0.9)
	if el == "raio":
		for i in 3:
			fx.bolt(p + Vector2(randf_range(-120, 120), -820), p, Color("fffbe0"), 0.4, 30.0)
	Sfx.play("bomb", 0.8)
	Sfx.play("bighit", 0.8)
	Vibra.ev("skill")
	alvo.hurt(1.4)
	fx.text(p + Vector2(0, -150), tr(str(GameData.REACOES[el]["mira"]["name"])) + "!", cor.lightened(0.4), 54, 1.8, Vector2(0, -30), 1.4, -0.04, Color(cor, 0.5))
	await _tempo(1.1)


# ======================= Despertar =======================

func _roteiro_despertar() -> void:
	_fala(tr("Sinta o golpe que você já levou, Arch. Essa força fica guardada no fio dourado, embaixo da sua saúde."))
	barra = Widgets.DespBar.new()
	barra.name = "Fio"
	barra.custom_minimum_size = Vector2(656, 62)
	barra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	barra.tocou.connect(func(): _sinal = "fio")
	pe.add_child(barra)
	await _tempo(0.9)
	for i in 4:
		barra.sobe((i + 1) / 4.0)
		hero.hurt(0.5)
		fx.sparkles(_pos_arco(), Color("ffd36a"), 8, 90, 0.6)
		Sfx.play("sparkle", 0.8 + 0.15 * i, -6.0)
		await _tempo(0.4)
	_fala(tr("Ele encheu! Só saúde perdida enche o fio. Curar não esvazia. Agora toque nele."))
	_mao(barra)
	if not await _espera("fio"):
		return
	for m in barra.get_children():
		m.queue_free()
	var p := hero.position + Vector2(0, -120) * S
	barra.valor = 0.0
	barra.jogadas = 3
	Sfx.play("charge", 0.7)
	fx.converge(p, Color("ffe27a"), 40, 380, 0.4, 10.0)
	await _tempo(0.45)
	fx.onda(p, 480.0, 0.6)
	fx.glow_flash(p, Color(1, 0.88, 0.45), 420, 0.7)
	for i in 14:
		fx.lance(p, p, p + Vector2.from_angle(TAU * i / 14.0) * 340, Color(1, 0.88, 0.45), 32, 0.6)
	fx.text(Vector2(450, chao - 330 * S), "DESPERTAR!", Color("ffe27a"), 72, 1.8, Vector2(0, -10), 1.6, 0.0, Color(1, 0.6, 0.1, 0.6))
	Sfx.play("fanfare", 0.75)
	Sfx.play("roar", 1.4, -2.0)
	hero.modulate = Color(1.22, 1.10, 0.74)
	await _tempo(0.9)
	_fala(tr("Por 3 jogadas, cada tiro vale o dobro. Experimente!"))
	_botao("Atirar!", "tiro")
	for i in 3:
		if not await _espera("tiro"):
			return
		await _atira(Color("ffe27a"), 4, 240, 64)
		fx.text(_pos_alvo() + Vector2(90, -150), "x2", Color("ffd24a"), 46, 1.0)
		fx.onda(_pos_alvo(), 220.0, 0.3)
		barra.jogadas = 2 - i
	hero.create_tween().tween_property(hero, "modulate", Color.WHITE, 0.6)
	_limpa()
	_fala(tr("Cuidado: enquanto dura, o golpe do inimigo também dobra. Use com escudo, ou quando ele estiver quase caindo."))
	await _tempo(0.6)
	_botao("Estou pronto!", "ok")
	if await _espera("ok"):
		_acaba()
