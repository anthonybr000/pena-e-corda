extends Node2D
## O Cavaleiro na luta (Ato 3): a peça cinza, o medidor de dois círculos, a oração e o cavalo.
## battle.gd cria este nó nas fases em que ele luta. O escudo do grupo só vem dele.
##   1 círculo  -> golpe (dano + escudo); a maça quebra guardas, a espada acerta também o segundo inimigo
##   2 círculos -> oração: BENCAO_JOGADAS jogadas sem sofrer dano e +10% de dano para os dois

const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Foco = preload("res://scripts/foco.gd")
const Vibra = preload("res://scripts/vibra.gd")
const CHEIO := 0.995
const PLANO := 0.95           # ele está um plano atrás de Arch: um tico menor
const OURO := Color("ffd98a")
const ACO := Color("c4d2ea")

var b: Node2D
var fx: Node2D
var ator: Node2D
var cavalo: Node2D
var btn
var meter := 0.0
var bencao := 0
var t := 0.0
var _luz := 0.0              # 0..1 halo da bênção
var _toque := 0.0            # clarão quando um golpe bate na bênção
var _frente: Node2D
var _agora := false


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx
	ator = Actor.new()
	ator.look = "cavaleiro"
	ator.arma = GameData.cav_arma
	ator.position = b.CAV_POS
	ator.scale = Vector2(-b.ACTOR_S, b.ACTOR_S) * PLANO   # no desenho ele olha para a esquerda
	ator.attack_reach = maxf(60.0, (b.ENEMY_POS.x - b.CAV_POS.x) / b.ACTOR_S - 128.0)
	b.world.add_child(ator)
	b.world.move_child(ator, b.hero.get_index())
	b.world.add_child(self)
	b.world.move_child(self, ator.get_index())
	_frente = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_frente.material = m
	material = m
	b.world.add_child(_frente)
	b.world.move_child(_frente, b.hero.get_index() + 1)
	_frente.draw.connect(_desenha_frente)
	if GameData.autotest and int(b.st.escuro) == 3:
		b.board.lanterna = true


func topo() -> Vector2:
	return fx.to_local(ator.global_position + Vector2(0, -120) * b.ACTOR_S)


func _process(delta: float) -> void:
	t += delta
	_luz = move_toward(_luz, 1.0 if bencao > 0 and not b.ended else 0.0, delta * 2.4)
	_toque = move_toward(_toque, 0.0, delta * 2.2)
	if _luz > 0.0 or _toque > 0.0 or _agora:
		_agora = _luz > 0.0 or _toque > 0.0
		queue_redraw()
		_frente.queue_redraw()
		if _luz > 0.4 and randf() < delta * 7.0 * fx.q():
			fx.sparkles(b.CAV_POS + Vector2(randf_range(-190, 60), randf_range(-230, -10)) * b.ACTOR_S, OURO, 1, 10, 0.9)


## Chão: um sol dourado deitado gira embaixo dos dois.
func _draw() -> void:
	if _luz <= 0.0:
		return
	var s: float = b.ACTOR_S
	var c: Vector2 = (b.HERO_POS + b.CAV_POS) * 0.5 + Vector2(0, 6)
	draw_set_transform(c, 0.0, Vector2(1.0, 0.27))
	var r := 158.0 * s * (0.86 + 0.14 * _luz)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.78, 0.32, 0.16 * _luz))
	draw_arc(Vector2.ZERO, r, 0, TAU, 64, Color(1, 0.86, 0.5, 0.75 * _luz), 6.0, true)
	draw_arc(Vector2.ZERO, r * 0.62, 0, TAU, 48, Color(1, 0.86, 0.5, 0.5 * _luz), 4.0, true)
	for i in 12:
		var d := Vector2.from_angle(t * 0.5 + TAU * i / 12.0)
		var n := d.orthogonal() * (11.0 if i % 2 == 0 else 7.0) * s
		draw_colored_polygon(PackedVector2Array([d * r * 0.66 + n, d * r * (0.97 if i % 2 == 0 else 0.86), d * r * 0.66 - n]), Color(1, 0.82, 0.42, 0.5 * _luz))
	draw_set_transform(Vector2.ZERO)


## Na frente: colunas de luz e, quando o golpe bate, a redoma aparece inteira.
func _desenha_frente() -> void:
	var s: float = b.ACTOR_S
	var c: Vector2 = (b.HERO_POS + b.CAV_POS) * 0.5
	if _luz > 0.0:
		for i in 5:
			var x := c.x + (i - 2) * 58.0 * s + sin(t * 0.7 + i * 1.7) * 9.0
			var a := (0.055 + 0.045 * sin(t * 1.6 + i * 2.1)) * _luz
			var l := 20.0 * s
			_frente.draw_polygon(PackedVector2Array([Vector2(x - l * 0.6, c.y - 330 * s), Vector2(x + l * 0.6, c.y - 330 * s), Vector2(x + l, c.y + 8), Vector2(x - l, c.y + 8)]), PackedColorArray([Color(1, 0.9, 0.6, 0), Color(1, 0.9, 0.6, 0), Color(1, 0.84, 0.46, a), Color(1, 0.84, 0.46, a)]))
	var k := maxf(_toque, 0.24 * _luz)
	if k > 0.01:
		var pts := PackedVector2Array()
		for i in 41:
			var a := PI + PI * i / 40.0
			pts.append(c + Vector2(cos(a) * 176.0, sin(a) * 262.0) * s)
		_frente.draw_polyline(pts, Color(1, 0.88, 0.55, 0.85 * k), (4.0 + 7.0 * _toque) * s, true)
		if _toque > 0.02:
			_frente.draw_colored_polygon(pts, Color(1, 0.85, 0.5, 0.20 * _toque))


# ---------------- a peça cinza ----------------

## Uma peça (ou um grupo delas) chegou nele: o golpe vai ao inimigo, o escudo sobe e o círculo enche.
func peca(partes: float, carga: float, crit: bool) -> void:
	var p := topo()
	var alvo: Vector2 = b._enemy_hit_pos()
	fx.glow_flash(p, ACO, 70, 0.18)
	fx.streak(p + Vector2(40, 0) * b.ACTOR_S, alvo, Color("e6eefc"), 13.0, 0.18)
	b._damage_enemy(GameData.cav_pec_dano() * partes, false, crit)
	escudo(GameData.cav_pec_escudo() * partes, false)
	enche(carga)
	Sfx.play("shield", randf_range(1.1, 1.25), -9.0, 0.05)


func escudo(v: float, grande := true) -> void:
	b.block = minf(b.block + v, GameData.max_hp() * 0.75)
	var p: Vector2 = b._ctrl_pos(b.shield_icon)
	fx.sparks(p, Color("8fc0ff"), 10 if grande else 4, 420, 0.25)
	b._agg_text("shield", p + Vector2(60, -10), v, Color("a9cdff"), 32 if grande else 26)
	b.shield_icon.bump()


func enche(v: float) -> void:
	var antes := meter
	meter = minf(2.0, meter + v)
	for k: float in [1.0, 2.0]:
		if meter >= k - 0.005 and meter < k:
			meter = k
		if antes < k - 0.004 and meter >= k:
			var c: Vector2 = b._ctrl_pos(btn)
			fx.text(c + Vector2(0, -104), "Golpe do Cavaleiro pronto!" if k < 1.5 else "Oração pronta!", ACO if k < 1.5 else OURO, 28, 1.4, Vector2(0, -60), 1.0)
			fx.ring(c, ACO if k < 1.5 else OURO, 110, 10, 0.5)
			fx.converge(c, OURO, 12, 140, 0.4, 6.0)
			Sfx.play("chime", 0.9 + 0.2 * k, -3.0)


# ---------------- os dois poderes ----------------

func toque() -> void:
	if b.ended or meter < CHEIO:
		return
	if b.board.busy or b.board.locked or b.enemy.get("dead", false):
		b._fila = "cavaleiro"
		b._update_ui()
		return
	b.board.locked = true
	if meter >= 2.0 * CHEIO:
		await _oracao()
	else:
		await _golpe()
	b._depois_do_poder()


## O robô de teste: guarda para a oração quando o golpe do inimigo está longe.
func robo_usa() -> bool:
	if meter >= 2.0 * CHEIO:
		return b.countdown <= 2 or b.block > GameData.max_hp() * 0.4
	return meter >= CHEIO and b.countdown <= 1 and b.block < b.hooks.attack_damage()


func _golpe() -> void:
	meter = maxf(0.0, meter - 1.0)
	b._update_ui()
	GameData.count("cav_golpe")
	var espada := GameData.cav_arma == "espada"
	var alvo: Vector2 = b._enemy_hit_pos()
	b.world.move_child(ator, b.enemy_node.get_index())
	ator.attack_reach = maxf(60.0, (b.enemy_node.position.x - ator.position.x) / b.ACTOR_S - 128.0)
	fx.converge(topo(), ACO, 16, 170, 0.28, 7.0)
	Sfx.play("charge", 1.3, -5.0)
	var bateu := [false]
	var hit := func():
		if bateu[0]:
			return
		bateu[0] = true
		_acerta(alvo, espada)
	ator.hit_frame.connect(hit, CONNECT_ONE_SHOT)
	var dur: float = ator.play_attack()
	await get_tree().create_timer(dur + 0.04).timeout
	hit.call()
	if ator.hit_frame.is_connected(hit):
		ator.hit_frame.disconnect(hit)
	b.world.move_child(ator, b.hero.get_index())
	ator.ergue_guarda(0.35)
	escudo(roundf(GameData.cav_p1_escudo()))
	fx.ring(topo(), Color("a9d2ff"), 170, 14, 0.4)
	fx.text(topo() + Vector2(20, -170), tr("Escudo +%d") % int(round(GameData.cav_p1_escudo())), Color("a9cdff"), 32, 1.1)
	Sfx.play("shield", 0.85)
	await b._wait_flight()


func _acerta(p: Vector2, espada: bool) -> void:
	var s: float = b.ACTOR_S
	Vibra.ev("skill")
	b.add_trauma(0.4, Vector2(1, 0.2))
	b.hitstop(0.07)
	if espada:
		# um corte largo, de cima a baixo, que alcança quem estiver do lado
		Sfx.play("slash", 0.75, 1.0)
		for i in 5:
			var a := lerpf(-1.9, 0.7, i / 4.0)
			var d := Vector2.from_angle(a)
			var e := Vector2.from_angle(a + 0.55)
			fx.streak(p + d * 150 * s, p + e * 165 * s, Color("f2f6ff"), 30.0, 0.26 + 0.03 * i)
		fx.lance(p, p + Vector2(-150, -120) * s, p + Vector2(170, 90) * s, Color("dfe9ff"), 46, 0.36)
		fx.sparks(p, Color("eaf1ff"), 22, 820, 0.4, Vector2(1, 0.2), 1.2)
	else:
		# a maça afunda o chão e racha guarda e couraça
		Sfx.play("bomb", 0.9, 0.0)
		fx.onda(p + Vector2(0, 60) * s, 300.0 * s, 0.42)
		fx.ring(p, OURO, 210, 18, 0.42)
		fx.shards(p, Color("e8dcc0"), 16, 560, 12, 0.7)
		fx.dust(b._to_fx(b.ENEMY_POS), 12, 130, 36, 0.8)
		b.hooks.quebra_defesas()
	fx.glow_flash(p, Color(1, 0.94, 0.78), 190 * s, 0.22)
	b.hooks.acorda()
	var v := roundf(GameData.cav_p1_dano())
	if espada and b.duo:
		b.duo.no_outro(func():
			fx.sparks(b._enemy_hit_pos(), Color("eaf1ff"), 14, 620, 0.35)
			b._damage_enemy(roundf(v * 0.8), false, true))
	b._damage_enemy(v, not espada, true)


func _oracao() -> void:
	meter = 0.0
	b._update_ui()
	GameData.count("oracao")
	var c: Vector2 = (topo() + b._hero_pos()) * 0.5
	b.poderes.apaga(1.0, 0.25)
	b._zoom_hold_focus = c
	b._zoom_hold_target = 0.04
	ator.reza(1.25)
	Sfx.play("chime", 0.6)
	Sfx.play("charge", 0.8, -4.0)
	await get_tree().create_timer(0.38).timeout
	# a luz desce sobre os dois
	for i in 7:
		var x: float = c.x + (i - 3) * 44.0 * b.ACTOR_S
		fx.lance(Vector2(x, c.y - 100), Vector2(x + 30, c.y - 560 * b.ACTOR_S), Vector2(x, c.y + 110 * b.ACTOR_S), Color(1, 0.88, 0.52), 34 + 10 * (i % 2), 0.8)
	fx.glow_flash(c, Color(1, 0.88, 0.5), 380, 0.7)
	fx.sparkles(c, OURO, 26, 190, 1.2)
	b.screen_flash(Color(1, 0.93, 0.7), 0.4)
	b.edge_flash(Color(1, 0.8, 0.35), 0.7, 0.5)
	bencao = GameData.BENCAO_JOGADAS
	b.poison = 0
	_toque = 1.0
	Vibra.ev("chest")
	Sfx.play("fanfare", 0.9, -3.0)
	fx.text(b._board_top() + Vector2(0, 40), "BÊNÇÃO!", OURO, 66, 1.8, Vector2(0, -10), 1.5, 0.0, Color(1, 0.7, 0.2, 0.55))
	fx.text(b._board_top() + Vector2(0, 112), tr("%d jogadas sem sofrer dano e +10%% de dano") % bencao, Color("fff0c0"), 27, 2.0)
	b._update_ui()
	await get_tree().create_timer(0.95).timeout
	b._zoom_hold_target = 0.0
	b.poderes.apaga(0.0, 0.3)
	await get_tree().create_timer(0.35).timeout


## O golpe do inimigo bate na redoma: nada passa.
func protegeu(v: float) -> void:
	_toque = 1.0
	var p := topo()
	fx.ring(p + Vector2(60, 0), OURO, 200, 16, 0.45)
	fx.shards(p + Vector2(70, 0), OURO, 14, 460, 10, 0.6, Vector2(1, -0.3), 1.1)
	fx.text(p + Vector2(10, -180), tr("Protegidos! -%d") % int(v), OURO, 36, 1.2, Vector2(0, -50), 1.1)
	Sfx.play("shield", 0.7)
	Sfx.play("chime", 1.3, -6.0)
	b.add_trauma(0.2, Vector2(-1, 0))


## Fim da jogada, depois do ataque dos inimigos.
func passa_jogada() -> void:
	if bencao <= 0:
		return
	bencao -= 1
	if bencao == 0:
		fx.text(topo() + Vector2(0, -190), "A bênção passou", Color("ffe7b0"), 28, 1.3)
		Sfx.play("whoosh", 0.7, -5.0)


# ---------------- o cavalo ----------------

## Só no começo da luta: chega galopando, dá força ao Cavaleiro (na mina, a lanterna acende o tabuleiro) e vai embora.
func cavalo_entra() -> void:
	if GameData.autotest and not GameData.args.has("shots"):
		return
	var mina := int(b.st.escuro) == 3
	var s: float = b.ACTOR_S * 0.98
	cavalo = Actor.new()
	cavalo.look = GameData.cavalo_look()
	cavalo.lanterna = mina
	cavalo.scale = Vector2(-s, s)
	cavalo.position = Vector2(-240, b.HERO_POS.y - 16)
	b.world.add_child(cavalo)
	b.world.move_child(cavalo, get_index())
	var ate := Vector2(b.HERO_POS.x + 6.0, b.HERO_POS.y - 16)
	for i in 4:
		get_tree().create_timer(0.12 * i).timeout.connect(func(): Sfx.play("thud", 1.5 + 0.12 * (i % 2), -9.0))
	var tw := cavalo.create_tween()
	tw.tween_property(cavalo, "position", ate, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	if not is_instance_valid(cavalo) or b.ended:
		return
	cavalo.celebrate(true)
	Sfx.play("roar", 1.9, -8.0)
	fx.dust(b._to_fx(ate + Vector2(60, 10)), 8, 90, 30, 0.7)
	await get_tree().create_timer(0.26).timeout
	if not is_instance_valid(cavalo):
		return
	# a força passa do cavalo para o Cavaleiro
	var de: Vector2 = b._to_fx(ate + Vector2(30, -150) * s)
	fx.ring(de, OURO, 170, 14, 0.45)
	for i in 5:
		fx.orb(de + Vector2(randf_range(-30, 30), randf_range(-40, 40)), topo(), OURO, 0.05 * i, 0.34, Callable(), 0, 9.0)
	Sfx.play("chime", 1.1, -3.0)
	await get_tree().create_timer(0.36).timeout
	if b.ended:
		return
	fx.glow_flash(topo(), Color(1, 0.86, 0.5), 200, 0.35)
	fx.sparkles(topo(), OURO, 14, 100, 0.9)
	fx.text(topo() + Vector2(-30, -196), tr("Galope Abençoado! +%d%%") % int(round(GameData.galope() * 100)), OURO, 34, 1.7, Vector2(0, -26), 1.1, 0.0, Color(1, 0.65, 0.15, 0.4))
	fx.text(topo() + Vector2(-30, -156), "Dano e escudo do Cavaleiro", Color("fff0c8"), 22, 1.7, Vector2(0, -26), 0.8)
	ator.ergue_guarda(0.3)
	cavalo.celebrate(false)
	await get_tree().create_timer(0.3).timeout
	if not is_instance_valid(cavalo):
		return
	if mina:
		b.board.acende_lanterna()      # a luz fica; o cavalo segue
	cavalo.scale.x = absf(cavalo.scale.x)
	var tf := cavalo.create_tween()
	tf.tween_property(cavalo, "position:x", -280.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tf.tween_callback(cavalo.queue_free)


# ---------------- aulas na primeira vez ----------------

## A peça cinza: o jogador junta três e vê o que ela faz.
func ensina_peca() -> void:
	b._visto("tut_cav_peca")
	var m: Array = b.board.arma_linha(GameData.CAVALEIRO)
	if m.is_empty():
		return
	b.board.so_troca = m
	var a: Vector2 = b.board.to_global(b.board.cpos(m[0]))
	var c: Vector2 = b.board.to_global(b.board.cpos(m[1]))
	var meia: Vector2 = Vector2.ONE * float(b.board.cell) * 0.5
	var area := Rect2(a - meia, meia * 2.0).merge(Rect2(c - meia, meia * 2.0))
	await Foco.passo(b, {"txt": tr("As peças de aço são do Cavaleiro: causam dano, dão escudo e carregam o golpe dele. Junte três!"), "alvo": func() -> Rect2: return area, "arrasta": [a, c], "folga": 6.0, "feito": func() -> bool: return b.board.so_troca.is_empty()})
	b.board.so_troca = []


## Primeiro círculo cheio, depois o segundo: o jogador solta cada poder com o próprio dedo.
func ensina_poder() -> void:
	if GameData.autotest or GameData.args.has("qa") and not GameData.args.has("tut") or b.ended or b.enemy.get("dead", false):
		return
	var dois := meter >= 2.0 * CHEIO
	var chave := "tut_cav_oracao" if dois else "tut_cav_golpe"
	if meter < CHEIO or GameData.seen_story.has(chave) or not dois and GameData.seen_story.has("tut_cav_oracao"):
		return
	b._visto(chave)
	var feito := [false]
	btn.fired.connect(func(): feito[0] = true, CONNECT_ONE_SHOT)
	await Foco.passo(b, {"txt": tr("Dois círculos! O Cavaleiro reza e abençoa os dois: 2 jogadas sem sofrer dano e +10% de dano. Toque!") if dois else tr("Um círculo cheio: o Cavaleiro golpeia e ergue o escudo. Toque! Se guardar até encher dois, ele faz uma oração."), "alvo": func() -> Rect2: return btn.get_global_rect(), "feito": func() -> bool: return feito[0]})
