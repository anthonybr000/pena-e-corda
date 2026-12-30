extends Node
## Luta contra dois inimigos ao mesmo tempo (fase 140 e algumas da mina).
## A batalha foi escrita para um inimigo só; aqui cada um tem o seu "contexto" (vida, contagem, cargas, placa)
## e usa() troca qual deles está nas variáveis de battle.gd. alvo = quem o jogador escolheu atacar.

const Foco = preload("res://scripts/foco.gd")
const Hud = preload("res://scripts/ui_hud.gd")
const CombatFx = preload("res://scripts/combat_fx.gd")
const CAMPOS := ["enemy", "enemy_node", "_enemy_id", "countdown", "burn", "frost", "raios", "laco", "marca_t", "enemy_bar", "enemy_name_lbl", "count_lbl", "est_foe", "wave_lbl", "ENEMY_POS", "intent", "_corda_t"]
const ATK := 0.72             # dois batendo: cada golpe é menor
const VIDA := 0.88

var b: Node2D
var s: Array = [{}, {}]
var atual := 0
var alvo := 0
var ocupado := false          # no meio da vez dos inimigos ou de um golpe no outro
var _pedido := -1
var seta: Node2D
var t := 0.0


func setup(batalha: Node2D) -> void:
	b = batalha


## Placas lado a lado (chamado por battle.gd no lugar da placa única).
func placas(root: Control, y: float) -> void:
	for i in 2:
		var d: Dictionary = b._placa_inimigo(root, Vector2(12 + i * 442, y), 434.0)
		var p: PanelContainer = d["placa"]
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: escolhe(i))
		p.name = "Inimigo%d" % i
		s[i] = {"placa": p, "medal": d["medal"], "enemy_bar": d["bar"], "enemy_name_lbl": d["nome"], "count_lbl": d["count"], "est_foe": d["est"], "wave_lbl": d["wave"]}


## Põe os dois em cena.
func monta() -> void:
	var base: Vector2 = b.ENEMY_POS
	var esp: float = b.ACTOR_S
	for i in 2:
		_carrega_ui(i)
		b.enemy_node = null
		b.ENEMY_POS = base + (Vector2(-62.0, 10.0) if i == 0 else Vector2(66.0, -22.0)) * esp
		if i == 1:
			b.intent = CombatFx.Intent.new()
			b.world.add_child(b.intent)
		b._spawn_enemy(i, false)
		var e: Dictionary = b.enemy
		e["atk"] = maxi(1, int(roundf(float(e["atk"]) * ATK)))
		e["hp"] = roundf(float(e["hp"]) * VIDA)
		e["hp_cur"] = e["hp"]
		b.enemy_bar.max_v = e["hp"]
		b.enemy_bar.set_value(e["hp"], true)
		# não atacam juntos logo de cara
		b.countdown = int(e["every"]) + i
		_guarda(i)
	atual = 1
	s[1]["intent"].visible = false
	b.world.move_child(s[1]["enemy_node"], s[0]["enemy_node"].get_index())
	usa(0)
	seta = Node2D.new()
	b.world.add_child(seta)
	seta.draw.connect(_desenha_seta)
	# tocar no próprio inimigo também escolhe
	for i in 2:
		var c := Control.new()
		c.name = "Toca%d" % i
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.size = Vector2(150, 230) * esp
		c.position = (s[i]["ENEMY_POS"] as Vector2) - Vector2(75, 226) * esp
		c.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: escolhe(i))
		b.skill_btn.get_parent().add_child(c)
		b.skill_btn.get_parent().move_child(c, 0)
	_marca()
	b._refresh_intent()
	b._update_ui()


func _carrega_ui(i: int) -> void:
	for k in ["enemy_bar", "enemy_name_lbl", "count_lbl", "est_foe", "wave_lbl"]:
		b.set(k, s[i][k])
	b.ui.set_meta("intent", s[i]["medal"])


func _guarda(i: int) -> void:
	for k in CAMPOS:
		s[i][k] = b.get(k)


## Troca o contexto (não muda o alvo do jogador).
func usa(i: int) -> void:
	if i == atual:
		return
	_guarda(atual)
	for k in CAMPOS:
		b.set(k, s[i][k])
	b.ui.set_meta("intent", s[i]["medal"])
	atual = i


func vivo(i: int) -> bool:
	var e: Dictionary = b.enemy if i == atual else s[i]["enemy"]
	return not e.get("dead", false)


func outro() -> int:
	return 1 - alvo


## Roda f com cada inimigo no lugar (sem esperar).
func cada(f: Callable) -> void:
	var antes := atual
	for i in 2:
		usa(i)
		f.call()
	usa(antes)


## Faz alguma coisa no inimigo que não é o alvo, se ele ainda estiver de pé.
func no_outro(f: Callable) -> void:
	var o := 1 - atual
	if not vivo(o):
		return
	var antes := atual
	usa(o)
	f.call()
	usa(antes)


func escolhe(i: int) -> void:
	if b.ended or i == alvo or not vivo(i):
		return
	if b.board.busy or b.board.locked or ocupado:
		_pedido = i
		return
	Sfx.play("click", 1.2, -3.0)
	troca(i)


func troca(i: int) -> void:
	alvo = i
	_pedido = -1
	if ocupado:
		return
	var velho: Node2D = b.enemy_node
	b.poderes.solta_corda()
	usa(i)
	if velho and is_instance_valid(velho) and vivo(1 - i):
		velho.modulate = Color.WHITE
	b._incoming = 0.0
	b._final_armed = false
	b.reacoes.limpa()
	_marca()
	b.hero.look_at_point(b.enemy_node.head_point())
	b.fx.ring(b._enemy_hit_pos(), Color("ffe08a"), 60, 10, 0.35, 170.0)
	b._refresh_intent()
	b._update_ui()


## A placa do alvo fica acesa; a do outro, apagada.
func _marca() -> void:
	for i in 2:
		var p: Control = s[i]["placa"]
		p.modulate = Color.WHITE if i == alvo else Color(0.72, 0.72, 0.78)


func _process(delta: float) -> void:
	t += delta
	if _pedido >= 0 and not b.ended and not b.board.busy and not b.board.locked and not ocupado:
		var i := _pedido
		_pedido = -1
		if vivo(i) and i != alvo:
			troca(i)
	if seta:
		seta.visible = not b.ended and vivo(0) and vivo(1)
		var n: Node2D = b.enemy_node if atual == alvo else s[alvo]["enemy_node"]
		if is_instance_valid(n):
			seta.position = n.position + Vector2(-8, -258 * b.ACTOR_S - 8.0 * absf(sin(t * 3.4)))
			seta.queue_redraw()


func _desenha_seta() -> void:
	var k: float = b.ACTOR_S
	var f := PackedVector2Array([Vector2(-25, -26) * k, Vector2(25, -26) * k, Vector2(0, 12) * k])
	var g := PackedVector2Array([Vector2(-34, -32) * k, Vector2(34, -32) * k, Vector2(0, 23) * k])
	seta.draw_colored_polygon(g, Color("4a2a08"))
	seta.draw_colored_polygon(f, Color("ffd45a"))


## Um dos dois caiu. Se era o alvo, a mira passa para o que sobrou.
func caiu() -> void:
	(s[atual]["placa"] as Control).modulate = Color(0.5, 0.5, 0.55)
	if atual != alvo:
		return
	var o := 1 - atual
	await get_tree().create_timer(0.65).timeout
	if not b.ended and is_instance_valid(b) and alvo != o:
		troca(o)


## A vez dos inimigos: cada um conta e, se for a hora, ataca.
func turno() -> void:
	ocupado = true
	b.reacoes.set_process(false)
	for i in 2:
		usa(i)
		await b._turno_inimigo()
		if GameData.hp <= 0.0:
			break
	b.reacoes.set_process(true)
	ocupado = false
	usa(alvo)
	_marca_viva()


## Fogo que já estava no outro continua queimando.
func queima_outro() -> void:
	var o := outro()
	if not vivo(o):
		return
	usa(o)
	ocupado = true
	if b.burn > 0 or int(b.laco[1]) > 0:
		b._queima_brasas()
		await get_tree().create_timer(0.2).timeout
	ocupado = false
	usa(alvo)
	_marca_viva()


## O alvo pode ter caído enquanto o contexto era o do outro.
func _marca_viva() -> void:
	if not vivo(alvo) and vivo(1 - alvo):
		troca(1 - alvo)
	elif atual != alvo:
		usa(alvo)


## Dano que ainda vai entrar em Arch na próxima jogada, somando os dois (o escudo segura o primeiro).
func golpe_previsto() -> float:
	var antes := atual
	var bloco: float = b.block
	var soma := 0.0
	for i in 2:
		usa(i)
		if vivo(i) and int(b.enemy.get("every", 0)) > 0 and int(b.countdown) <= 1 and not b.hooks.oculto() and not b.hooks.dormindo():
			var g: float = b._golpe_liquido()
			soma += g
			b.block = maxf(0.0, b.block - b.hooks.attack_damage())
	b.block = bloco
	usa(antes)
	return soma


## Fase 140: o jogador troca de alvo com o próprio dedo.
func ensina() -> void:
	b._visto("tut_duo")
	var o := outro()
	await Foco.passo(b, {"txt": tr("Dois ao mesmo tempo! Tudo o que você junta acerta o alvo marcado com a seta. Toque no outro bandido para mudar de alvo."), "alvo": func() -> Rect2: return (s[o]["placa"] as Control).get_global_rect(), "feito": func() -> bool: return alvo == o})
