extends Node2D
## Os três poderes do arco, cada um com a sua cena:
##   mira  — Disparo Certeiro: a tela escurece, penas violeta giram em volta do arco e a flecha da águia
##           atravessa o alvo numa linha reta.
##   corda — Flecha de Corda: Arch gira o laço sobre a cabeça, lança o gancho, a corda enrola o bicho e um
##           puxão o derruba. A corda fica em volta dele enquanto estiver preso.
##   solar — Flecha Solar: a flecha sobe, o amuleto abre um sol em cima do inimigo e uma coluna de luz desce.

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const BREU := Color(0.02, 0.01, 0.06)

var b: Node2D               # a batalha
var fx: Node2D
var t := 0.0
var modo := ""              # o que está sendo desenhado
var k := 0.0                # andamento da parte atual
var arco := Vector2.ZERO
var alvo := Vector2.ZERO
var ponta := Vector2.ZERO   # onde está a flecha
var ang := 0.0
var folga := 1.0            # barriga da corda (1 = frouxa, 0 = esticada)
var aperto := 0.0           # voltas da corda em volta do inimigo
var sol := 0.0              # tamanho do sol
var coluna := 0.0           # coluna de luz (0..1)
var gira := 0.0             # laço sobre a cabeça
var claro: ColorRect
var brilho: Node2D          # figuras do atlas somadas por cima (asas da águia, coluna de sol)
var breu: ColorRect         # escurece só o cenário e o tabuleiro: os personagens e a luz ficam acesos


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx


func _ready() -> void:
	claro = ColorRect.new()
	claro.color = Color(1.0, 0.9, 0.6, 0.0)
	claro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	claro.size = Vector2(1100, 2600)
	claro.position = Vector2(-100, -100)
	add_child(claro)
	claro.show_behind_parent = true
	brilho = Node2D.new()
	brilho.material = Fx.material_lote()
	brilho.draw.connect(_draw_brilho)
	add_child(brilho)
	breu = ColorRect.new()
	breu.color = Color(BREU, 0.0)
	breu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	breu.size = Vector2(1100, 2600)
	breu.position = Vector2(-100, -100)
	b.world.add_child.call_deferred(breu)
	b.world.move_child.call_deferred(breu, 1)


## Escurece (0..1) o fundo e o tabuleiro.
func apaga(k_: float, dur: float) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(breu, "color:a", 0.72 * k_, dur)
	tw.tween_property(b.board, "modulate", Color.WHITE.lerp(Color(0.32, 0.30, 0.42), k_), dur)


## Clarão atrás dos personagens: por um instante o fundo vira uma cor só e o inimigo, uma silhueta preta.
func contra_luz(dur: float, cor: Color) -> void:
	b.reacoes.silhueta = dur
	if b.enemy_node and is_instance_valid(b.enemy_node):
		b.enemy_node.modulate = Color(0.04, 0.03, 0.12)
	if not bool(GameData.settings.flashes):
		return
	var a := breu.color.a
	breu.color = Color(cor, 0.94)
	get_tree().create_timer(dur).timeout.connect(func(): breu.color = Color(BREU, a))


func _process(delta: float) -> void:
	t += delta
	if modo != "" or aperto > 0.0:
		queue_redraw()
		brilho.queue_redraw()


func _s() -> float:
	return b.ACTOR_S


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _tw(prop: String, ate: float, dur: float, trans := Tween.TRANS_SINE, ease_ := Tween.EASE_IN_OUT) -> Tween:
	var tw := create_tween()
	tw.tween_property(self, prop, ate, dur).set_trans(trans).set_ease(ease_)
	return tw


# ======================= antes do toque =======================

func prepara(id: String) -> void:
	if b.intent:      # a etiqueta do próximo golpe sai da frente enquanto o poder acontece
		create_tween().tween_property(b.intent, "modulate:a", 0.0, 0.15)
	alvo = b._enemy_hit_pos()
	arco = fx.to_local(b.hero.global_position + Vector2(58, -118) * _s())
	match id:
		"corda":
			modo = "laco"
			gira = 0.0
			_tw("gira", 1.0, 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
			Sfx.play("whoosh", 1.2, -2.0)
			b.edge_flash(Color(0.85, 0.6, 0.25), 0.3, 0.3)
			await _espera(0.25)
			Sfx.play("whoosh", 1.35, -4.0)
			await _espera(0.2)
		"solar":
			modo = "mira_ceu"
			Sfx.play("charge", 1.3)
			b.hero.shoot_pose(1.0)
			_puxa(0.45)
			b.hero.look_at_point(b.hero.global_position + Vector2(260, -900) * _s())
			_entardece(0.55, 0.4)
			fx.converge(arco, Color("ffe27a"), 30, 260, 0.5, 9.0)
			b.edge_flash(Color(1.0, 0.8, 0.3), 0.55, 0.5)
			await _espera(0.35)
		_:
			modo = "penas"
			k = 0.0
			_tw("k", 1.0, 0.5)
			Sfx.play("charge")
			apaga(1.0, 0.25)
			b.hero.shoot_pose(1.0)
			_puxa(0.5)
			b.hero.look_at_point(b.enemy_node.global_position)
			fx.converge(arco, Color("c9a6ff"), 26, 240, 0.5, 8.0)
			b.edge_flash(Color(0.6, 0.4, 1.0), 0.45, 0.5)
			b._zoom_hold_focus = (arco + alvo) * 0.5
			b._zoom_hold_target = 0.03
			await _espera(0.3)


func _puxa(s: float) -> void:
	b.hero.create_tween().tween_property(b.hero, "pull", 1.0, s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _solta_arco() -> void:
	b.hero.pull = 0.0
	if "segura" in b.hero:
		b.hero.segura = false
	var h0: Vector2 = b.hero.position
	var rec: Tween = b.hero.create_tween()
	rec.tween_property(b.hero, "position", h0 + Vector2(-26, 0), 0.06).set_ease(Tween.EASE_OUT)
	rec.tween_property(b.hero, "position", h0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ======================= depois do toque =======================

## Dispara. "acerta" é chamada no instante do impacto.
func solta(id: String, acerta: Callable) -> void:
	alvo = b._enemy_hit_pos()
	match id:
		"corda": await _corda(acerta)
		"solar": await _solar(acerta)
		_: await _certeiro(acerta)
	modo = ""
	queue_redraw()
	brilho.queue_redraw()
	if b.intent:
		var tw := create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(b.intent, "modulate:a", 1.0, 0.25)


func _certeiro(acerta: Callable) -> void:
	fx.aim_line(arco, alvo, Color(0.85, 0.7, 1.0), 0.4)
	await _espera(0.12)
	_solta_arco()
	Sfx.play("arrow", 0.6, 2.0)
	Sfx.play("whoosh", 0.7, -2.0)
	fx.glow_flash(arco, Color(0.85, 0.7, 1.0), 120, 0.18)
	fx.sparks(arco, Color(0.95, 0.85, 1.0), 14, 600, 0.3, Vector2(1, 0), 0.6)
	b.add_trauma(0.22, Vector2(-1, 0))
	b.slowmo(0.24, 0.35)
	modo = "aguia"
	k = 0.0
	var fim := alvo + (alvo - arco).normalized() * 620.0
	ang = (alvo - arco).angle()
	var dur := 0.24
	var passou := false
	var u := 0.0
	var ate := arco.distance_to(alvo) / arco.distance_to(fim)
	# linha reta: entra no alvo, atravessa e some do outro lado
	while u < 1.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		u = minf(1.0, u + d / dur * ate)
		var antes := ponta if u > 0.05 else arco
		ponta = arco.lerp(fim, u)
		if fx.q() > 0.5:
			fx.streak(antes, ponta, Color(0.72, 0.5, 1.0, 0.9), 26.0, 0.35)
			for q in [-1.0, 1.0]:
				var w: Vector2 = (ponta - arco).normalized().orthogonal() * sin(u * 26.0) * 34.0 * q
				fx.sparkles(ponta + w, Color("e6d2ff"), 1, 8, 0.5)
		if not passou and u >= ate:
			passou = true
			contra_luz(0.075, Color(0.62, 0.36, 1.0))
			fx.lance(alvo, alvo - (alvo - arco).normalized() * 520, alvo + (alvo - arco).normalized() * 520, Color(1, 0.96, 1.0), 46, 0.3)
			Sfx.play("slash", 0.6, 0.0)
			b.add_trauma(0.35, alvo - arco)
			await _espera(0.06)
			_impacto_certeiro()
			acerta.call()
	apaga(0.0, 0.35)


func _impacto_certeiro() -> void:
	var p := alvo
	fx.glow_flash(p, Color("e2ccff"), 260, 0.34)
	fx.ring(p, Color("e8d2ff"), 290, 20, 0.5)
	fx.onda(p, 420.0, 0.5)
	var d := (alvo - arco).normalized()
	fx.lance(p, p - d * 420, p + d * 520, Color(0.8, 0.6, 1.0), 70, 0.5)
	for q in [-1.0, 1.0]:
		fx.lance(p, p, p + d.rotated(q * 1.2) * 260, Color(1, 0.9, 1.0), 40, 0.4)
	fx.shards(p, Color("e8d8ff"), 24, 820, 13, 0.9, d, 0.7)
	fx.feathers(p, Color("e9ddff"), 14, 420, 15, 1.6)
	fx.feathers(p, Color("b48aff"), 8, 320, 12, 1.4)
	# marca da águia: as três garras abertas no ponto do tiro
	fx.solta("garra", p, Vector2.ZERO, 0.34, 150.0 * _s(), Color(0.86, 0.68, 1.0), {"rot": -1.1, "soma": true, "t0": 0.5, "pico": 0.2, "t1": 1.1, "some": 0.7})
	b.screen_flash(Color(0.85, 0.7, 1.0), 0.32)
	b.edge_flash(Color(0.75, 0.55, 1.0), 0.6, 0.1)
	Sfx.play("crit", 0.8, 0.0)


func _corda(acerta: Callable) -> void:
	# lança o gancho: a corda corre atrás dele
	_solta_arco()
	b.hero.shoot_pose(0.9)
	Sfx.play("whoosh", 0.9, 2.0)
	Sfx.play("arrow", 0.75)
	modo = "gancho"
	folga = 1.0
	var mao := arco
	k = 0.0
	var dur := 0.3
	while k < 1.0:
		await get_tree().process_frame
		k = minf(1.0, k + get_process_delta_time() / dur)
		var a := ponta
		ponta = mao.lerp(alvo, k) + Vector2(0, -150.0 * 4.0 * k * (1.0 - k))
		ang = (ponta - a).angle() if k > 0.08 else -0.7
	# prende e enrola
	Sfx.play("thud", 1.3)
	Sfx.play("slash", 0.7, -4.0)
	fx.sparks(alvo, Color("dfe8f6"), 12, 560, 0.35)
	modo = "enrola"
	aperto = 0.01
	_tw("aperto", 1.0, 0.28, Tween.TRANS_BACK, Tween.EASE_OUT)
	_tw("folga", 0.0, 0.25, Tween.TRANS_QUAD, Tween.EASE_IN)
	for i in 3:
		get_tree().create_timer(0.07 * i).timeout.connect(func(): Sfx.play("whoosh", 1.4 + 0.15 * i, -8.0))
	await _espera(0.3)
	# o puxão: o bicho vem, bate no chão e volta
	var en: Node2D = b.enemy_node
	var casa: Vector2 = en.position
	b.hero.position.x -= 10.0
	b.hero.create_tween().tween_property(b.hero, "position:x", b.hero.position.x + 10.0, 0.4)
	Sfx.play("whoosh", 0.6, 2.0)
	b.add_trauma(0.3, Vector2(-1, 0))
	var meio := (arco + alvo) * 0.5
	for i in 5:
		fx.solta("risco", meio + Vector2(randf_range(-60, 60), randf_range(-46, 46)) * _s(), Vector2(-820, 0), 0.24, randf_range(70, 130) * _s(), Color(1, 0.88, 0.6), {"soma": true, "arr": 4.0, "some": 0.7})
	fx.glow_flash(alvo, Color(1, 0.85, 0.5), 130 * _s(), 0.18)
	var tw := en.create_tween()
	tw.tween_property(en, "position", casa + Vector2(-90, -46) * _s(), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(en, "position", casa + Vector2(-120, 0) * _s(), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	alvo = b._enemy_hit_pos()
	var chao: Vector2 = en.position
	fx.dust(chao, 16, 170, 46, 0.9, Color(0.86, 0.76, 0.58, 0.75), 90)
	fx.ring(chao, Color("ffdf9a"), 260, 16, 0.4, 20.0, 0.3)
	fx.shards(chao, Color("b98a52"), 12, 520, 12, 0.7, Vector2(0, -1), 1.2)
	# o chão racha embaixo dele
	for i in 7:
		var a := PI * (i + 0.5) / 7.0
		var d := Vector2(cos(a), 0.30 * sin(a))
		for q in [Color(0.16, 0.09, 0.05, 0.85), Color(1, 0.80, 0.45)]:
			fx.solta("risco", chao + d * 74.0 * _s(), Vector2.ZERO, 0.75 if q.r < 0.5 else 0.3, randf_range(58, 96) * _s(), q, {"rot": d.angle(), "soma": q.r > 0.5, "t0": 0.2, "pico": 0.12, "some": 0.6})
	b.hitstop(0.04)
	b.add_shake(22.0, Vector2(0, 1))
	Sfx.play("bighit", 0.75)
	Sfx.play("land", 0.6)
	Sfx.impact(0.8, 0.8, 0.0)
	acerta.call()
	en.squash = Vector2(1.3, 0.65)
	var tw2 := en.create_tween()
	tw2.tween_property(en, "squash", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw2.parallel().tween_property(en, "position", casa, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	modo = "enrola_solto"
	_tw("folga", 1.4, 0.35)
	await _espera(0.45)


## O inimigo se soltou (ou caiu): a corda arrebenta.
func solta_corda() -> void:
	if aperto <= 0.0:
		return
	aperto = 0.0
	queue_redraw()
	if b.enemy_node and is_instance_valid(b.enemy_node):
		var p: Vector2 = b._enemy_hit_pos()
		fx.shards(p, Color("d8a860"), 10, 380, 9, 0.6)
		Sfx.play("slash", 1.2, -8.0)


func _solar(acerta: Callable) -> void:
	# a flecha sobe e some no céu
	_solta_arco()
	Sfx.play("arrow", 0.9)
	Sfx.play("whoosh", 1.3)
	fx.streak(arco, arco + Vector2(90, -760), Color(1, 0.88, 0.45), 34, 0.4)
	fx.sparks(arco, Color(1, 0.9, 0.5), 16, 760, 0.4, Vector2(0.1, -1), 0.5)
	await _espera(0.16)
	# o sol se abre sobre o inimigo
	modo = "sol"
	sol = 0.01
	coluna = 0.0
	_tw("sol", 1.0, 0.42, Tween.TRANS_BACK, Tween.EASE_OUT)
	_entardece(0.80, 0.35)
	create_tween().tween_property(claro, "color:a", 0.10, 0.35)
	Sfx.play("chime", 0.5)
	Sfx.play("fanfare", 0.7, -5.0)
	b._zoom_hold_focus = alvo
	b._zoom_hold_target = 0.035
	await _espera(0.34)
	fx.converge(_pos_sol(), Color("fff0b0"), 24, 240, 0.24, 9.0)
	await _espera(0.22)
	# a coluna desce
	Sfx.play("zap", 0.5, 2.0)
	Sfx.play("bighit", 0.7)
	_tw("coluna", 1.0, 0.09, Tween.TRANS_QUAD, Tween.EASE_IN)
	await _espera(0.09)
	var chao: Vector2 = b._to_fx(b.ENEMY_POS)
	b.screen_flash(Color(1, 0.90, 0.6), 0.42)
	b.edge_flash(Color(1, 0.82, 0.35), 0.9, 0.35)
	b.hitstop(0.05)
	fx.onda(chao + Vector2(0, -60) * _s(), 420.0 * _s(), 0.5)
	for i in 9:
		var a := TAU * i / 9.0
		var d := Vector2(cos(a), 0.28 * sin(a))
		fx.solta("risco", chao + d * 120.0 * _s(), d * 300.0, 0.55, randf_range(70, 120) * _s(), Color(1, 0.84, 0.4), {"rot": d.angle(), "soma": true, "arr": 4.0, "some": 0.8})
	b.add_shake(18.0, Vector2(0, 1))
	for i in 3:
		fx.ring(chao, Color("ffe27a"), 220 + 120 * i, 18, 0.45 + 0.12 * i, 30.0, 0.3)
	fx.sparks(chao, Color(1, 0.9, 0.5), 34, 900, 0.6, Vector2(0, -1), 0.9)
	fx.sparkles(alvo, Color("fff3c0"), 26, 190, 1.2)
	acerta.call()
	# o calor continua por um instante
	for i in 4:
		await _espera(0.09)
		fx.sparks(alvo + Vector2(randf_range(-70, 70), randf_range(-60, 80)), Color(1, 0.85, 0.4), 8, 520, 0.45, Vector2(0, -1), 0.7)
		b.add_shake(5.0)
	_tw("coluna", 0.0, 0.28)
	_tw("sol", 0.0, 0.35, Tween.TRANS_BACK, Tween.EASE_IN)
	create_tween().tween_property(claro, "color:a", 0.0, 0.4)
	_entardece(0.0, 0.45)
	await _espera(0.35)


## O céu atrás dos personagens fica cor de brasa para o sol aparecer (sem lavar a tela inteira).
func _entardece(a: float, dur: float) -> void:
	if breu.color.a < 0.02:
		breu.color = Color(0.50, 0.17, 0.06, 0.0)
	var tw := create_tween()
	tw.tween_property(breu, "color", Color(0.50, 0.17, 0.06, a) if a > 0.0 else Color(BREU, 0.0), dur)


func _pos_sol() -> Vector2:
	return Vector2(alvo.x, alvo.y - 205.0 * _s())


# ======================= desenho =======================

func _luz(p: Vector2, r: Vector2, c: Color, a := 0.0) -> void:
	draw_set_transform(p, a, Vector2.ONE)
	draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(-r, r * 2.0), Rect2(896, 128, 128, 128), c)
	draw_set_transform(Vector2.ZERO)


## Corda torcida entre dois pontos, com barriga.
func _corda_de(a: Vector2, c: Vector2, barriga: float, larg := 9.0) -> void:
	var pts := []
	var n := 26
	for i in n + 1:
		var f := float(i) / n
		pts.append(a.lerp(c, f) + Vector2(0, barriga * 4.0 * f * (1.0 - f)) + Vector2(0, sin(f * 9.0 - t * 14.0) * barriga * 0.10))
	_torcida(pts, larg)


func _torcida(pts: Array, larg: float) -> void:
	for i in pts.size() - 1:
		draw_line(pts[i], pts[i + 1], Color("5a3a1a"), larg + 4.0, true)
	for i in pts.size() - 1:
		draw_line(pts[i], pts[i + 1], Color("d8a860") if i % 2 == 0 else Color("b07f3c"), larg, true)
	for i in pts.size() - 1:
		var d: Vector2 = (pts[i + 1] - pts[i]).normalized().orthogonal() * larg * 0.22
		draw_line(pts[i] - d, pts[i + 1] - d, Color(1, 0.92, 0.7, 0.55), larg * 0.25, true)


## Volta de corda em volta do corpo: só a metade da frente aparece.
func _volta(c: Vector2, rx: float, ry: float, inc: float, larg: float) -> void:
	var pts := []
	for i in 17:
		var a := PI * i / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(inc))
	_torcida(pts, larg)


func _flecha(nome: String, p: Vector2, a: float, comp: float) -> void:
	var tx := Art.tex(nome)
	if tx == null:
		return
	var h := comp * tx.get_height() / tx.get_width()
	draw_set_transform(p, a, Vector2.ONE)
	draw_texture_rect(tx, Rect2(-comp * 0.93, -h * 0.5, comp, h), false)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var s := _s()
	if aperto > 0.0 and b.enemy_node and is_instance_valid(b.enemy_node):
		var c: Vector2 = b._enemy_hit_pos() + Vector2(4, 0) * s
		var ap := clampf(aperto, 0.0, 1.2)
		for i in 3:
			var u := clampf(ap * 3.0 - i, 0.0, 1.0)
			if u > 0.0:
				var tremor := sin(t * 3.0 + i) * 1.5
				_volta(c + Vector2(tremor, (-34 + i * 36) * s), lerpf(150.0, 74.0 - 4.0 * absf(i - 1), u) * s, 20.0 * s, 0.10 * (i - 1), 9.0 * s)
	match modo:
		"laco":
			var c := arco + Vector2(-58, -150) * s
			var r := 92.0 * s * gira
			var pts := []
			for i in 25:
				var a := TAU * i / 24.0 + t * 15.0
				pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.34))
			_corda_de(arco, pts[0], 10.0, 8.0 * s)
			_torcida(pts, 8.0 * s)
			_luz(c, Vector2(r * 1.5, r * 0.6), Color(1, 0.85, 0.5, 0.22))
			_flecha("flecha_gancho", pts[12], t * 15.0, 120.0 * s)
		"gancho":
			_corda_de(arco, ponta - Vector2.from_angle(ang) * 90.0 * s, 46.0 * folga)
			_flecha("flecha_gancho", ponta, ang, 190.0 * s)
		"enrola", "enrola_solto":
			_corda_de(arco, b._enemy_hit_pos() + Vector2(-54, 0) * s, 60.0 * folga * s)
		"penas":
			_luz(arco, Vector2(130, 130) * s * (0.8 + 0.2 * sin(t * 20.0)), Color(0.65, 0.45, 1.0, 0.55 * k))
		"aguia":
			_luz(ponta, Vector2(220, 90) * s, Color(0.7, 0.5, 1.0, 0.9), ang)
			_flecha("flecha_aguia", ponta, ang, 330.0 * s)
		"mira_ceu":
			_luz(arco, Vector2(150, 150) * s * (0.85 + 0.15 * sin(t * 18.0)), Color(1, 0.82, 0.35, 0.8))
			for i in 8:
				var a := TAU * i / 8.0 + t * 1.6
				_luz(arco + Vector2.from_angle(a) * 70.0 * s, Vector2(60, 7) * s, Color(1, 0.9, 0.55, 0.7), a)
		"sol":
			var p := _pos_sol()
			var r := 100.0 * s * sol
			_luz(p, Vector2(r, r) * 3.4, Color(1, 0.75, 0.25, 0.75))
			for i in (12 if r > 6.0 else 0):
				var a := TAU * i / 12.0 - t * 0.9
				var l := r * (1.9 + 0.35 * sin(t * 6.0 + i * 2.0))
				var d := Vector2.from_angle(a)
				var n := d.orthogonal() * r * 0.16
				draw_colored_polygon(PackedVector2Array([p + d * r * 0.8 + n, p + d * l, p + d * r * 0.8 - n]), Color(1, 0.86, 0.4, 0.5))
			draw_set_transform(p, t * 1.4, Vector2.ONE)
			var tx := Art.tex("sol_poder")
			if tx:
				draw_texture_rect(tx, Rect2(-r * 1.25, -r * 1.25, r * 2.5, r * 2.5), false)
			draw_set_transform(Vector2.ZERO)
			_luz(p, Vector2(r, r) * 0.9, Color(1, 1, 0.9, 0.65 + 0.3 * sin(t * 24.0)))


func _draw_brilho() -> void:
	var s := _s()
	match modo:
		"penas":
			# seis penas da águia giram e fecham no arco
			for i in 6:
				var a := t * 7.0 + TAU * i / 6.0
				var r := lerpf(230.0, 70.0, k) * s
				var p := arco + Vector2(cos(a) * r, sin(a) * r * 0.62)
				var f := (0.8 + 0.25 * sin(a)) * s
				Fx.figura(brilho, "nucleo", p, 0.0, 62.0 * f, 62.0 * f, Color(0.55, 0.28, 1.0, -0.9 * k))
				Fx.figura(brilho, "pena1", p, a + 0.9, 42.0 * f, 42.0 * f, Color(1.0, 0.92, 1.15, k))
		"aguia":
			# asas abertas para trás, batendo uma vez durante o voo; a cabeça da flecha é o bico
			var dir := Vector2.from_angle(ang)
			var m := 178.0 * s
			var raiz := Vector2(18.0 / 128.0 - 1.0, 226.0 / 128.0 - 1.0) * m
			var tx := Art.tex("fx_atlas")
			var bate := 0.16 * sin(t * 22.0)
			for lado in [1.0, -1.0]:
				for camada in 2:
					brilho.draw_set_transform(ponta - dir * 118.0 * s, ang + (0.10 + bate) * lado, Vector2(-1.0, lado))
					brilho.draw_texture_rect_region(tx, Rect2(-raiz - Vector2(m, m), Vector2(m, m) * 2.0).grow(10.0 * s * (1 - camada)), Fx.REG["asa"], Color(0.55, 0.26, 1.0, -0.9) if camada == 0 else Color(0.86, 0.74, 1.0, -0.95))
			Fx.figura(brilho, "nucleo", ponta, 0.0, 150.0 * s, 150.0 * s, Color(0.8, 0.6, 1.0, -0.9))
			Fx.figura(brilho, "risco", ponta - dir * 210.0 * s, ang, 380.0 * s, 34.0 * s, Color(0.95, 0.85, 1.0, -0.9))
		"sol":
			var p := _pos_sol()
			var chao: Vector2 = b._to_fx(b.ENEMY_POS)
			var pulsa := 0.92 + 0.08 * sin(t * 40.0)
			if coluna > 0.02:
				var h := (chao.y - p.y) * minf(1.0, coluna)
				var meio := p + Vector2(0, h * 0.5)
				var w := 150.0 * s * pulsa * minf(1.0, coluna)
				# três luzes esticadas: larga e laranja, média e dourada, miolo branco
				Fx.figura(brilho, "nucleo", meio, 0.0, w * 2.3, h * 1.15, Color(1.0, 0.45, 0.08, -0.95))
				Fx.figura(brilho, "nucleo", meio, 0.0, w * 1.35, h * 1.25, Color(1.0, 0.74, 0.25, -1.0))
				Fx.figura(brilho, "risco", meio, PI * 0.5, h * 0.78, w * 1.5, Color(1.0, 0.92, 0.62, -1.0))
				Fx.figura(brilho, "risco", meio, PI * 0.5, h * 0.74, w * 0.8, Color(1.0, 1.0, 0.92, -1.0))
				# grãos de luz que descem na coluna
				for i in 9:
					var u := fmod(t * 2.6 + i * 0.37, 1.0)
					Fx.figura(brilho, "estrela", p + Vector2(sin(i * 2.4) * w * 0.62, h * u), t + i, 26.0 * s, 26.0 * s, Color(1, 0.95, 0.7, -sin(u * PI)))
				Fx.figura(brilho, "nucleo", Vector2(p.x, chao.y), 0.0, w * 3.0, w * 0.9, Color(1, 0.82, 0.4, -coluna))
			var r := 100.0 * s * sol
			Fx.figura(brilho, "nucleo", p, 0.0, r * 3.6, r * 3.6, Color(1.0, 0.55, 0.12, -0.8))
			Fx.figura(brilho, "nucleo", p, 0.0, r * 1.5 * pulsa, r * 1.5 * pulsa, Color(1.0, 0.92, 0.65, -0.9))
	brilho.draw_set_transform(Vector2.ZERO)
