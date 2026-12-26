extends Node2D
## As cargas de um elemento consumidas pelo poder do arco (GameData.REACOES): 3 elementos x 3 poderes, nove cenas.
## reacao() segura a batalha até terminar (no máximo ~1,1 s) e chama `acerta` no instante do impacto.
## Toda cena começa igual: as cargas que estavam no inimigo acendem uma a uma, com nota subindo, para a pessoa
## contar o que juntou. O que vem depois é de cada par. Tudo é desenhado no lote do fx (sem nó por figura).

const Fx = preload("res://scripts/fx.gd")


## Figura do atlas que uma cena anima (posição, giro, tamanho, cor).
class Fig:
	var nome := "nucleo"
	var p := Vector2.ZERO
	var ang := 0.0
	var hx := 20.0
	var hy := 20.0
	var esc := 1.0
	var cor := Color.WHITE
	var brilho := 0.0        # halo somado por trás
	var halo := Color(1, 0.5, 0.1)
	var treme := 0.0
	var quadros := false     # chama animada (4 quadros)
	var fase := 0


var b: Node2D
var fx: Node2D
var t := 0.0
var figs: Array[Fig] = []
var s := 1.0


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx
	fx.desenhos.append(_desenha)


func _process(delta: float) -> void:
	t += delta


func _desenha(f: Node2D) -> void:
	for g in figs:
		if g.esc < 0.01 or absf(g.cor.a) < 0.004:
			continue
		var p := g.p
		if g.treme > 0.0:
			p += Vector2(sin(t * 91.0 + g.fase * 2.0), cos(t * 77.0 + g.fase)) * g.treme
		if g.brilho > 0.0:
			var r := maxf(g.hx, g.hy) * g.esc * 2.4
			f.quad("nucleo", p, 0.0, r, r, Color(g.halo, -g.brilho))
		var nome := g.nome
		if g.quadros:
			nome = "chama%d" % ((int(t * 13.0) + g.fase) % 4 + 1)
		f.quad(nome, p, g.ang, g.hx * g.esc, g.hy * g.esc, g.cor)


func _fig(nome: String, p: Vector2, hx: float, hy := -1.0, cor := Color.WHITE) -> Fig:
	var g := Fig.new()
	g.nome = nome
	g.p = p
	g.hx = hx
	g.hy = hy if hy > 0.0 else hx
	g.cor = cor
	g.fase = figs.size()
	figs.append(g)
	return g


func _tira(g: Fig) -> void:
	figs.erase(g)


func _espera(dur: float) -> void:
	await get_tree().create_timer(dur).timeout


func _depois(dur: float, f: Callable) -> void:
	get_tree().create_timer(dur).timeout.connect(f)


func reacao(el: String, poder: String, cargas: int, acerta: Callable) -> void:
	s = b.ACTOR_S
	figs.clear()
	var c := clampi(cargas, 1, 8)
	var ps: Array[Vector2] = b.reacoes.toma(el, c)
	if b.intent:      # a etiqueta do próximo golpe sai da frente do espetáculo
		create_tween().tween_property(b.intent, "modulate:a", 0.0, 0.1)
	match el + "_" + poder:
		"fogo_mira": await _explosao_de_brasa(ps, acerta)
		"fogo_corda": await _laco_em_chamas(ps, acerta)
		"fogo_solar": await _sol_de_brasa(ps, acerta)
		"gelo_mira": await _estilhaco(ps, acerta)
		"gelo_corda": await _prisao(ps, acerta)
		"gelo_solar": await _orvalho(ps, acerta)
		"raio_mira": await _trovao(ps, acerta)
		"raio_corda": await _corda_eletrica(ps, acerta)
		_: await _tempestade(ps, acerta)
	figs.clear()
	if b.intent:
		var tw := create_tween()
		tw.tween_interval(1.1)
		tw.tween_property(b.intent, "modulate:a", 1.0, 0.25)


# ======================= fogo =======================

func _brasas(ps: Array[Vector2]) -> Array[Fig]:
	var r: Array[Fig] = []
	for i in ps.size():
		var g := _fig("brasa", ps[i], 27.0 * s)
		g.brilho = 0.7
		g.ang = i * 1.3
		r.append(g)
	return r


## fogo + mira: cada brasa incha até ficar branca; estouram em cadeia e a última leva o corpo todo.
func _explosao_de_brasa(ps: Array[Vector2], acerta: Callable) -> void:
	var gs := _brasas(ps)
	var n := gs.size()
	var passo := 0.26 / n
	for i in n:
		var g := gs[i]
		var tw := create_tween()
		tw.tween_interval(passo * i)
		tw.tween_callback(func():
			Sfx.note(i, -5.0)
			Sfx.play("fuse", 1.2 + 0.1 * i, -9.0)
			fx.sparks(g.p, Color(1, 0.7, 0.3), 4, 420, 0.3, Vector2(0, -1), 1.0))
		tw.tween_property(g, "esc", 2.25, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(g, "cor", Color(2.4, 2.0, 1.5), 0.20)
		tw.parallel().tween_property(g, "brilho", 1.0, 0.18)
		tw.parallel().tween_property(g, "treme", 5.0, 0.20)
	await _espera(0.26 + 0.12)
	# a cadeia: da esquerda para a direita, cada estouro joga o vizinho
	var elo := minf(0.055, 0.26 / n)
	for i in n:
		_tira(gs[i])
		_estouro_de_brasa(ps[i], 0.8 + 0.06 * i)
		Sfx.play("bomb", 1.5 - 0.06 * i, -8.0)
		b.add_trauma(0.10, Vector2(1, -0.4))
		await _espera(elo)
	var p: Vector2 = b._enemy_hit_pos()
	bola_de_fogo(p, 1.0 + 0.05 * n)
	b.add_trauma(0.5, Vector2(1, -0.3))
	b.hitstop(0.07)
	b.screen_flash(Color(1, 0.72, 0.35), 0.34)
	b.edge_flash(Color(1, 0.45, 0.12), 0.8, 0.12)
	Sfx.play("bomb", 0.62, 2.0)
	Sfx.impact(1.0, 0.7, 0.0)
	acerta.call()
	# o que fica: fumaça e brasas caindo
	for i in 7:
		fx.solta("brasa", p + Vector2(randf_range(-60, 60), randf_range(-60, 40)) * s, Vector2(randf_range(-420, 420), randf_range(-620, -260)), randf_range(0.7, 1.1), randf_range(9, 16) * s, Color(1.2, 1.1, 1.0), {"grav": 1500.0, "giro": randf_range(-9, 9), "some": 0.3, "t1": 0.5})
	await _espera(0.24)


func _estouro_de_brasa(p: Vector2, k: float) -> void:
	fx.glow_flash(p, Color(1, 0.7, 0.3), 95 * k * s, 0.16)
	for i in fx._n(4.0):
		var a: float = TAU * i / 4.0 + randf_range(-0.5, 0.5)
		fx.solta("chama%d" % (randi() % 4 + 1), p + Vector2.from_angle(a) * 16.0 * s, Vector2.from_angle(a) * 260.0 * k, randf_range(0.22, 0.34), 44.0 * k * s, Color.WHITE, {"rot": a + PI * 0.5, "t0": 0.4, "pico": 0.3, "arr": 4.0, "some": 0.6})
	fx.sparks(p, Color(1, 0.6, 0.2), 6, 760, 0.3)


## Bola de fogo: pétalas de chama abrindo para fora, clarão, anel e fumaça escura subindo.
func bola_de_fogo(p: Vector2, k: float) -> void:
	fx.onda(p, 340.0 * k * s, 0.42)
	fx.glow_flash(p, Color(1, 0.62, 0.22), 250 * k * s, 0.32)
	for camada in 2:
		var n: int = fx._n(9.0 - 3.0 * camada)
		for i in n:
			var a: float = TAU * i / n + randf_range(-0.25, 0.25) + camada * 0.35
			var g: float = [1.0, 0.62][camada]
			fx.solta("chama%d" % (randi() % 4 + 1), p + Vector2.from_angle(a) * 46.0 * k * g * s, Vector2.from_angle(a) * 520.0 * k * g * s, randf_range(0.36, 0.52), 92.0 * k * g * s, Color.WHITE if camada == 0 else Color(1.4, 1.3, 1.1), {"rot": a + PI * 0.5, "t0": 0.35, "pico": 0.22, "t1": 0.7, "arr": 5.5, "some": 0.55})
	# miolo branco por cima das pétalas
	fx.solta("nucleo", p, Vector2.ZERO, 0.30, 190 * k * s, Color(1, 0.9, 0.6), {"soma": true, "t0": 0.6, "pico": 0.2, "t1": 1.2, "some": 0.8})
	fx.solta("nucleo", p, Vector2.ZERO, 0.20, 120 * k * s, Color.WHITE, {"soma": true, "t0": 0.6, "pico": 0.2, "some": 0.8})
	fx.ring(p, Color(1, 0.72, 0.36), 270 * k * s, 20, 0.4)
	fx.sparks(p, Color(1, 0.66, 0.25), 26, 1250, 0.5)
	for i in fx._n(5.0):
		fx.solta("fumaca%d" % (randi() % 4 + 1), p + Vector2(randf_range(-90, 90), randf_range(-70, 20)) * s, Vector2(randf_range(-70, 70), randf_range(-330, -190)), randf_range(0.6, 0.95), randf_range(40, 66) * s, Color(0.34, 0.24, 0.27, 0.42), {"rot": randf() * TAU, "giro": randf_range(-0.9, 0.9), "t": -0.12, "t0": 0.4, "t1": 1.6, "pico": 0.4, "some": 0.7, "arr": 1.2})


## fogo + corda: as brasas correm para a corda e o fogo dá as três voltas como um pavio. O anel fica (reacoes.gd).
func _laco_em_chamas(ps: Array[Vector2], acerta: Callable) -> void:
	var gs := _brasas(ps)
	var n := gs.size()
	b.poderes.aperto = maxf(b.poderes.aperto, 0.001)
	if b.poderes.aperto < 0.5:
		b.poderes._tw("aperto", 1.0, 0.2, Tween.TRANS_BACK, Tween.EASE_OUT)
	var passo := 0.16 / n
	for i in n:
		var g := gs[i]
		var tw := create_tween()
		tw.tween_interval(passo * i)
		tw.tween_callback(func(): Sfx.note(i, -6.0))
		tw.tween_method(func(k: float): g.p = ps[i].lerp(volta_da_corda(0.0), k * k) + Vector2(0, -50.0 * sin(k * PI)) * s, 0.0, 1.0, 0.16)
		tw.tween_callback(func():
			fx.sparks(g.p, Color(1, 0.7, 0.3), 5, 520, 0.3)
			_tira(g))
	await _espera(0.24)
	Sfx.play("fuse", 0.9, 0.0)
	var cabeca := _fig("nucleo", volta_da_corda(0.0), 66.0 * s, -1.0, Color(1, 0.85, 0.5, -1.0))
	var dur := 0.36
	var u := 0.0
	var solto := 0.0
	while u < 1.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		u = minf(1.0, u + d / dur)
		cabeca.p = volta_da_corda(u * 3.0)
		cabeca.hx = (60.0 + 18.0 * sin(t * 50.0)) * s
		cabeca.hy = cabeca.hx
		while solto < u * 3.0:
			var q := volta_da_corda(solto)
			fx.solta("chama%d" % (randi() % 4 + 1), q + Vector2(0, -16) * s, Vector2(0, -36), 0.46, 26.0 * s, Color.WHITE, {"t0": 0.3, "pico": 0.25, "some": 0.5})
			solto += 0.115
		if fx.q() > 0.5:
			fx.sparks(cabeca.p, Color(1, 0.7, 0.3), 1, 420, 0.3, Vector2(0, -1), 1.0)
	_tira(cabeca)
	var p: Vector2 = b._enemy_hit_pos()
	b.reacoes.anel = 1.0
	b.reacoes._anel_alt = 1.9      # sobe alto e baixa para a altura que dura
	fx.ring(p + Vector2(0, 30) * s, Color(1, 0.62, 0.25), 250 * s, 18, 0.4, 60.0, 0.36)
	fx.glow_flash(p, Color(1, 0.55, 0.2), 190 * s, 0.26)
	fx.sparks(p, Color(1, 0.7, 0.3), 20, 900, 0.5, Vector2(0, -1), 1.1)
	for i in 8:
		var a: float = PI * i / 7.0
		var d := Vector2(cos(a) * 100.0, sin(a) * 25.0 + 20.0) * s
		fx.solta("chama%d" % (i % 4 + 1), p + d + Vector2(0, -40) * s, Vector2(cos(a) * 90.0, -240), 0.4, 58.0 * s, Color.WHITE, {"t0": 0.4, "pico": 0.25, "some": 0.55, "arr": 3.0})
	b.add_trauma(0.4, Vector2(0, -1))
	b.hitstop(0.05)
	b.edge_flash(Color(1, 0.45, 0.12), 0.7, 0.12)
	Sfx.play("bomb", 0.95, -2.0)
	Sfx.play("whoosh", 0.7, -2.0)
	acerta.call()
	await _espera(0.28)


## Ponto na corda enrolada: 0..3 = as três voltas, sempre pela frente do corpo (de um lado para o outro).
func volta_da_corda(u: float) -> Vector2:
	var i := clampi(int(u), 0, 2)
	var f := clampf(u - i, 0.0, 1.0)
	var c: Vector2 = b._enemy_hit_pos() + Vector2(4, -34 + i * 36) * s
	var a: float = PI * (f if i % 2 == 0 else 1.0 - f)
	return c + Vector2(cos(a) * (74.0 - 4.0 * absf(i - 1)) * s, sin(a) * 20.0 * s).rotated(0.10 * (i - 1))


## fogo + solar: as brasas sobem em espiral e viram um sol; ele desaba no inimigo e a luz volta em cura.
func _sol_de_brasa(ps: Array[Vector2], acerta: Callable) -> void:
	var gs := _brasas(ps)
	var n := gs.size()
	var alvo: Vector2 = b._enemy_hit_pos()
	var ceu := alvo + Vector2(0, -215) * s
	var sol := _fig("nucleo", ceu, 105.0 * s, -1.0, Color(1, 0.97, 0.8, -1.0))
	sol.esc = 0.0
	sol.brilho = 1.0
	sol.halo = Color(1, 0.6, 0.18)
	var petalas: Array[Fig] = []
	for i in 9:
		var g := _fig("chama1", ceu, 30.0 * s, 40.0 * s)
		g.quadros = true
		g.esc = 0.0
		petalas.append(g)
	figs.erase(sol)      # o miolo branco vai por cima das pétalas
	figs.append(sol)
	var estado := {"r": 0.0}
	var gira := create_tween()
	gira.tween_method(func(k: float):
		for i in petalas.size():
			var a: float = TAU * i / petalas.size() + k * 5.0
			petalas[i].p = sol.p + Vector2.from_angle(a) * 46.0 * s * estado["r"]
			petalas[i].ang = a + PI * 0.5
			petalas[i].esc = estado["r"]
		sol.esc = estado["r"], 0.0, 1.0, 1.0)
	var passo := 0.20 / n
	for i in n:
		var g := gs[i]
		var tw := create_tween()
		tw.tween_interval(passo * i)
		tw.tween_callback(func(): Sfx.play("whoosh", 1.3 + 0.08 * i, -10.0))
		tw.tween_method(func(k: float):
			var e := k * k * (3.0 - 2.0 * k)
			g.p = ps[i].lerp(ceu, e) + Vector2(cos(k * 7.0 + i) * 60.0 * (1.0 - k) * k * 3.0, 0) * s
			g.esc = 1.0 + 0.4 * k, 0.0, 1.0, 0.26)
		tw.tween_callback(func():
			_tira(g)
			Sfx.note(i, -4.0)
			fx.sparks(ceu, Color(1, 0.8, 0.4), 5, 560, 0.3)
			var cresce := create_tween()
			cresce.tween_method(func(v: float): estado["r"] = v, estado["r"], 0.55 + 0.6 * (i + 1) / n, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	await _espera(0.20 + 0.28)
	# prende a respiração e desaba
	Sfx.play("charge", 1.7, -6.0)
	var tw2 := create_tween()
	tw2.tween_property(sol, "p", ceu + Vector2(0, -26) * s, 0.07)
	tw2.tween_property(sol, "p", alvo, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw2.finished
	gira.kill()
	figs.clear()
	bola_de_fogo(alvo, 0.95)
	for i in 8:
		var a: float = TAU * i / 8.0 + 0.2
		fx.lance(alvo, alvo, alvo + Vector2.from_angle(a) * 270 * s, Color(1, 0.82, 0.4), 34, 0.42)
	b.add_trauma(0.45, Vector2(0, 1))
	b.hitstop(0.06)
	b.screen_flash(Color(1, 0.85, 0.5), 0.4)
	b.edge_flash(Color(1, 0.7, 0.3), 0.8, 0.15)
	Sfx.play("bomb", 0.8)
	Sfx.play("chime", 0.8, -2.0)
	acerta.call()
	# a luz volta para Arch
	var h: Vector2 = b._hero_pos()
	for i in n:
		fx.orb(alvo, h + Vector2(randf_range(-26, 26), randf_range(-50, 40)) * s, Color("ffd873").lerp(Color("9dffa0"), float(i) / n), 0.02 + 0.03 * i, 0.30, _luz_em_arch.bind(i), 0, 13.0, (60.0 + 34.0 * i) * (1 if i % 2 == 0 else -1))
	await _espera(0.38)


func _luz_em_arch(i: int) -> void:
	var h: Vector2 = b._hero_pos()
	fx.sparkles(h, Color("b8ffb0"), 5, 70 * s, 0.8)
	Sfx.play("heal", 1.0 + 0.08 * i, -9.0)
	if i == 0:
		fx.glow_flash(h, Color(1, 0.88, 0.5), 170 * s, 0.4)
		fx.ring(h + Vector2(0, 100) * s, Color("ffe7a0"), 150 * s, 12, 0.5, 20.0, 0.3)


# ======================= gelo =======================

func _lancas(ps: Array[Vector2]) -> Array[Fig]:
	var r: Array[Fig] = []
	for i in ps.size():
		var g := _fig("lasca", ps[i] + Vector2(0, -31) * s, 36.0 * (1.0 + 0.24 * ((i * 7) % 3)) * s, 21.0 * s)
		g.ang = -PI * 0.5 + (i - (ps.size() - 1) * 0.5) * 0.13
		g.halo = Color(0.45, 0.8, 1.0)
		r.append(g)
	return r


## gelo + mira: as lanças fecham o bicho num bloco, uma trinca por carga, um instante parado e tudo voa em lascas.
func _estilhaco(ps: Array[Vector2], acerta: Callable) -> void:
	var gs := _lancas(ps)
	var n := gs.size()
	var p: Vector2 = b._enemy_hit_pos()
	for i in n:
		var g := gs[i]
		var alvo := p + Vector2((i - (n - 1) * 0.5) * 150.0 / n, -10.0 + 18.0 * (i % 2)) * s
		var tw := create_tween().set_parallel()
		tw.tween_property(g, "p", alvo, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(g, "hx", 120.0 * s, 0.13)
		tw.tween_property(g, "hy", 40.0 * s, 0.13)
		tw.tween_property(g, "brilho", 0.8, 0.12)
	Sfx.play("ice", 0.6)
	await _espera(0.13)
	b.reacoes.bloco = 3.0
	figs.clear()
	fx.glow_flash(p, Color(0.75, 0.93, 1.0), 200 * s, 0.2)
	b.add_trauma(0.16)
	await _espera(0.05)
	# uma trinca por carga
	var passo := 0.24 / n
	for i in n:
		var a: float = TAU * i / n + randf_range(-0.3, 0.3) + 0.6
		var de := p + Vector2(cos(a) * 112.0, sin(a) * 118.0) * s
		var ate := p + Vector2(randf_range(-26, 26), randf_range(-34, 34)) * s
		_trinca(de, ate, 2)
		fx.shards(de, Color("e6f6ff"), 3, 320, 9, 0.5, Vector2.from_angle(a), 0.7)
		Sfx.play("ice", 1.25 + 0.14 * i, -4.0)
		Sfx.note(i, -7.0)
		b.add_trauma(0.07)
		await _espera(passo)
	for g in figs:
		g.cor = Color(1.6, 1.6, 1.6)
	await _espera(0.06)
	# estouro
	figs.clear()
	b.reacoes.bloco = 0.0
	for i in fx._n(17.0):
		var a: float = randf() * TAU
		var k := randf()
		fx.solta("lasca", p + Vector2(cos(a) * 60.0, sin(a) * 80.0) * s, Vector2(cos(a), sin(a) - 0.25) * lerpf(420, 1150, k), randf_range(0.55, 0.95), lerpf(76, 30, k) * s, Color(1.1, 1.1, 1.1, 0.95), {"rot": a, "giro": randf_range(-11, 11), "grav": 1500.0, "arr": 1.2, "t1": 0.6, "some": 0.25})
	# duas lascas passam pela câmera
	for q in [-1.0, 1.0]:
		fx.solta("lasca", p + Vector2(40.0 * q, 0) * s, Vector2(520.0 * q, -260), 0.36, 84.0 * s, Color(1.2, 1.2, 1.2, 0.8), {"rot": randf() * TAU, "giro": 7.0 * q, "t0": 0.5, "t1": 2.1, "pico": 0.05, "some": 0.5})
	fx.shards(p, Color("d6efff"), 18, 900, 13, 0.8)
	for i in fx._n(8.0):
		fx.solta("floco", p + Vector2(randf_range(-90, 90), randf_range(-110, 60)) * s, Vector2(randf_range(-160, 160), randf_range(-220, -40)), randf_range(0.8, 1.3), randf_range(12, 24) * s, Color(0.92, 0.98, 1.0, 0.95), {"giro": randf_range(-2, 2), "grav": 160.0, "arr": 2.0, "some": 0.5})
	fx.dust(p, 8, 150, 60, 0.8, Color(0.86, 0.95, 1.0, 0.6), 60)
	fx.ring(p, Color("cfeeff"), 300 * s, 20, 0.42)
	fx.onda(p, 380.0 * s, 0.42)
	fx.glow_flash(p, Color(0.85, 0.96, 1.0), 260 * s, 0.26)
	b.add_trauma(0.5, Vector2(1, -0.2))
	b.hitstop(0.07)
	b.screen_flash(Color(0.82, 0.94, 1.0), 0.4)
	b.edge_flash(Color(0.6, 0.86, 1.0), 0.7, 0.12)
	Sfx.play("shield_break", 1.0, 1.0)
	Sfx.play("ice", 0.75, 2.0)
	Sfx.impact(0.9, 1.0, 0.0)
	acerta.call()
	await _espera(0.26)


## Linha de trinca em ziguezague com um galho: riscos brancos que ficam até o bloco estourar.
func _trinca(de: Vector2, ate: Vector2, galhos: int) -> void:
	var a := de
	var n := 4
	for i in n:
		var c := de.lerp(ate, (i + 1.0) / n) + (ate - de).orthogonal().normalized() * randf_range(-13, 13) * s
		var g := _fig("risco", (a + c) * 0.5, a.distance_to(c) * 0.62, 15.0 * s, Color(1, 1, 1, 1))
		g.ang = (c - a).angle()
		if galhos > 0 and i > 0:
			var d := (c - a).rotated(0.9 if i % 2 == 0 else -0.9) * 0.8
			var g2 := _fig("risco", a + d * 0.5, d.length() * 0.6, 10.0 * s, Color(0.9, 0.98, 1, 0.9))
			g2.ang = d.angle()
		a = c


## gelo + corda: cada lança vira uma barra que sobe do chão; o aro fecha por cima com um baque.
func _prisao(ps: Array[Vector2], acerta: Callable) -> void:
	var r = b.reacoes
	var n := ps.size()
	var gs := _lancas(ps)
	r.grade_n = clampi(n, 3, 6)
	r.grade = 0.001
	b.poderes.aperto = maxf(b.poderes.aperto, 0.6)
	var pe: Vector2 = b.enemy_node.position
	for i in n:
		var g := gs[i]
		var tw := create_tween().set_parallel()
		tw.tween_property(g, "p", g.p + Vector2(0, 40) * s, 0.12).set_delay(0.03 * i)
		tw.tween_property(g, "esc", 0.2, 0.12).set_delay(0.03 * i)
		tw.chain().tween_callback(_tira.bind(g))
	var dur := 0.40
	var u := 0.0
	var fez := 0
	while u < 1.0:
		await get_tree().process_frame
		u = minf(1.0, u + get_process_delta_time() / dur)
		r.grade = minf(0.999, u)
		while fez < r.grade_n and u * (r.grade_n + 2.0) > fez + 0.6:
			var a: float = PI * (fez + 0.5) / r.grade_n
			var q: Vector2 = pe + Vector2(cos(a) * 118.0, 24.0 * sin(a) + 6.0) * s
			fx.shards(q, Color("e6f6ff"), 5, 420, 10, 0.5, Vector2(0, -1), 0.9)
			fx.dust(q, 2, 50, 26, 0.5, Color(0.86, 0.95, 1.0, 0.6), 40)
			Sfx.play("ice", 1.0 + 0.12 * fez, -4.0)
			Sfx.note(fez, -7.0)
			b.add_trauma(0.08, Vector2(0, -1))
			fez += 1
	# o aro cai e tranca
	r.grade = 1.0
	var p: Vector2 = b._enemy_hit_pos()
	fx.ring(pe + Vector2(0, -112) * s, Color("d8f2ff"), 118 * s, 12, 0.34, 330.0 * s, 0.24)
	fx.glow_flash(p, Color(0.7, 0.92, 1.0), 210 * s, 0.26)
	for i in 6:
		var a: float = TAU * i / 6.0
		fx.sparks(pe + Vector2(cos(a) * 118.0, sin(a) * 24.0 - 112.0) * s, Color("d8f2ff"), 4, 520, 0.3, Vector2(cos(a), -0.4), 0.8)
	fx.dust(pe, 8, 170, 44, 0.8, Color(0.86, 0.95, 1.0, 0.65), 50)
	b.add_trauma(0.42, Vector2(0, 1))
	b.hitstop(0.06)
	b.edge_flash(Color(0.6, 0.86, 1.0), 0.65, 0.12)
	Sfx.play("shield", 0.6, 1.0)
	Sfx.play("thud", 0.7, 1.0)
	acerta.call()
	b.enemy_node.squash = Vector2(0.84, 1.1)
	b.enemy_node.create_tween().tween_property(b.enemy_node, "squash", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await _espera(0.34)


## gelo + solar: o gelo esquenta, amolece e vira gotas; elas voam e fecham uma bolha de escudo em volta de Arch.
func _orvalho(ps: Array[Vector2], acerta: Callable) -> void:
	var gs := _lancas(ps)
	var n := gs.size()
	var p: Vector2 = b._enemy_hit_pos()
	for i in n:
		var g := gs[i]
		g.halo = Color(1, 0.85, 0.5)
		var tw := create_tween().set_parallel()
		tw.tween_property(g, "brilho", 0.9, 0.18).set_delay(0.03 * i)
		tw.tween_property(g, "cor", Color(1.5, 1.45, 1.3), 0.18).set_delay(0.03 * i)
		tw.tween_property(g, "treme", 3.0, 0.2)
		tw.tween_property(g, "hx", g.hx * 0.45, 0.16).set_delay(0.12 + 0.03 * i)
		tw.tween_property(g, "hy", g.hy * 1.5, 0.16).set_delay(0.12 + 0.03 * i)
		tw.tween_property(g, "p:y", g.p.y + 18.0 * s, 0.16).set_delay(0.12 + 0.03 * i)
	Sfx.play("fuse", 1.8, -10.0)
	await _espera(0.25 + 0.015 * n)
	figs.clear()
	for i in fx._n(6.0):
		fx.solta("fumaca%d" % (randi() % 4 + 1), b.enemy_node.position + Vector2(randf_range(-110, 110), randf_range(-30, 0)) * s, Vector2(randf_range(-50, 50), randf_range(-260, -140)), randf_range(0.6, 0.9), randf_range(44, 70) * s, Color(1, 1, 1, 0.5), {"rot": randf() * TAU, "t0": 0.4, "t1": 1.6, "pico": 0.4, "some": 0.7, "arr": 1.5})
	fx.glow_flash(p, Color(0.75, 0.95, 1.0), 190 * s, 0.24)
	fx.respingo(p + Vector2(0, 60) * s, Color(0.55, 0.82, 1.0, 0.9), 9, 80 * s)
	b.add_trauma(0.25)
	Sfx.play("pop2", 0.7, -2.0)
	Sfx.play("whoosh", 1.2, -4.0)
	acerta.call()
	# as gotas
	var h: Vector2 = b._hero_pos()
	var bolha := _bolha(h)
	var total := n * 2
	for i in total:
		var de := ps[i / 2] + Vector2(randf_range(-14, 14), -30) * s
		var a: float = TAU * i / total - PI * 0.5
		fx.orb(de, h + Vector2(cos(a) * 92.0, sin(a) * 122.0) * s, Color("8fd6ff"), 0.016 * i, 0.28, _gota_chega.bind(bolha, i, total, h + Vector2(cos(a) * 92.0, sin(a) * 122.0) * s), 4, 11.0, -70.0 - 22.0 * (i % 4))
	await _espera(0.29 + 0.016 * total)
	# fecha
	var tw3 := create_tween()
	for g in bolha:
		tw3.parallel().tween_property(g, "cor", Color(1.6, 1.7, 1.8, 1.0), 0.06)
	for g in bolha:
		tw3.parallel().tween_property(g, "cor:a", 0.0, 0.24).set_delay(0.08)
	fx.ring(h, Color("bfe8ff"), 165 * s, 14, 0.4, 100.0 * s)
	fx.sparkles(h, Color("e6f8ff"), 12, 110 * s, 0.8)
	Sfx.play("shield", 1.15, 0.0)
	Sfx.play("chime", 1.4, -6.0)
	await _espera(0.16)


## Bolha feita de placas de gelo em volta de Arch: cada gota que chega acende uma placa.
func _bolha(h: Vector2) -> Array[Fig]:
	var r: Array[Fig] = []
	for i in 14:
		var a: float = TAU * i / 14.0 - PI * 0.5
		var g := _fig("lasca", h + Vector2(cos(a) * 92.0, sin(a) * 122.0) * s, 32.0 * s, 13.0 * s, Color(1, 1, 1, 0.0))
		g.ang = Vector2(-sin(a) * 92.0, cos(a) * 122.0).angle()
		g.halo = Color(0.5, 0.85, 1.0)
		r.append(g)
	return r


func _gota_chega(bolha: Array[Fig], i: int, total: int, q: Vector2) -> void:
	fx.respingo(q, Color(0.6, 0.86, 1.0, 0.9), 3, 26 * s)
	Sfx.play("pop3", 1.2 + 0.05 * i, -10.0, 0.02)
	for j in range(int(float(i) * 14 / total), int(float(i + 1) * 14 / total)):
		var g := bolha[j]
		g.cor = Color(1.4, 1.4, 1.4, 0.95)
		g.esc = 1.5
		var tw := create_tween().set_parallel()
		tw.tween_property(g, "esc", 1.0, 0.14)
		tw.tween_property(g, "cor", Color(1, 1, 1, 0.9), 0.14)


# ======================= raio =======================

func _esferas(ps: Array[Vector2]) -> Array[Fig]:
	var r: Array[Fig] = []
	for i in ps.size():
		var g := _fig("orbe", ps[i], 27.0 * s)
		g.halo = Color(1, 0.85, 0.25)
		g.brilho = 0.6
		r.append(g)
	return r


## Nuvem de tempestade: fumaça escura que se junta em cima, com clarões por dentro.
func _nuvem(c: Vector2, larg: float) -> Array[Fig]:
	var r: Array[Fig] = []
	for i in 6:
		var x := (i - 2.5) / 2.5
		var g := _fig("fumaca%d" % (i % 4 + 1), c + Vector2(x * larg + (90.0 if i % 2 == 0 else -90.0), (absf(x) * 16.0 + 10.0 * (i % 2))) * s, (92.0 - 26.0 * absf(x)) * s, -1.0, Color(0.40, 0.35, 0.58, 0.0))
		g.ang = i * 1.1
		g.halo = Color(1, 0.9, 0.45)
		var tw := create_tween().set_parallel()
		tw.tween_property(g, "p:x", c.x + x * larg * s, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(g, "cor:a", 0.94, 0.14)
		r.append(g)
	return r


## As esferas sobem uma a uma e cada uma acende a nuvem.
func _sobe_esferas(ps: Array[Vector2], nuvem: Array[Fig], c: Vector2, larg: float) -> float:
	var gs := _esferas(ps)
	var n := gs.size()
	var passo := 0.18 / n
	for i in n:
		var g := gs[i]
		var ate := c + Vector2(((i + 0.5) / n * 2.0 - 1.0) * larg * 0.7, 0) * s
		var tw := create_tween()
		tw.tween_interval(passo * i)
		tw.tween_callback(func(): Sfx.play("zap", 1.7 + 0.1 * i, -13.0))
		tw.tween_property(g, "p", ate, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(g, "hy", 40.0 * s, 0.17)
		tw.tween_callback(func():
			_tira(g)
			Sfx.note(i, -5.0)
			fx.glow_flash(ate, Color(1, 0.9, 0.5), 110 * s, 0.16)
			var q: Fig = nuvem[i % nuvem.size()]
			q.brilho = 0.7
			create_tween().tween_property(q, "brilho", 0.12, 0.22))
	return 0.18 + 0.18


## raio + mira: tudo escurece, a nuvem engole a carga e devolve num raio só, com o bicho em silhueta.
func _trovao(ps: Array[Vector2], acerta: Callable) -> void:
	var p: Vector2 = b._enemy_hit_pos()
	var chao: Vector2 = b.enemy_node.position + Vector2(0, 4) * s
	var ceu := Vector2(p.x, chao.y - 312.0 * s)
	b.poderes.apaga(1.0, 0.16)
	Sfx.play("whoosh", 0.5, -4.0)
	var nuvem := _nuvem(ceu, 150.0)
	var n := ps.size()
	await _espera(_sobe_esferas(ps, nuvem, ceu, 150.0) + 0.05)
	# guia fino, silêncio de um piscar, e desce
	fx.bolt(ceu, chao, Color(1, 0.95, 0.6, 0.7), 0.1, 30.0)
	Sfx.play("tick", 1.4, -4.0)
	await _espera(0.07)
	_contra_luz(0.10)
	fx.trovao(ceu, chao, Color(1, 0.88, 0.32), (58.0 + 6.0 * n) * s, 0.36, 6, 52.0 * s)
	for q in nuvem:
		q.brilho = 0.9
	# o chão acende em riscos
	for i in 9:
		var a: float = PI * (i + 0.3) / 9.0 * 2.0
		var d := Vector2(cos(a), sin(a) * 0.28)
		fx.solta("risco", chao + d * 100.0 * s, d * 260.0, 0.5, randf_range(70, 120) * s, Color(1, 0.92, 0.45), {"rot": d.angle(), "soma": true, "arr": 5.0, "some": 0.8})
	fx.sparks(chao, Color(1, 0.95, 0.6), 24, 1100, 0.5, Vector2(0, -1), 1.3)
	b.edge_flash(Color(1, 0.9, 0.45), 0.9, 0.15)
	b.add_trauma(0.62, Vector2(0, 1))
	Sfx.play("zap", 0.45, 3.0)
	Sfx.play("bighit", 0.5, 2.0)
	Sfx.impact(1.0, 0.6, 0.0)
	await _espera(0.10)
	var col := _fig("raio", (ceu + chao) * 0.5, 150.0 * s, (chao.y - ceu.y) * 0.56, Color(1, 0.96, 0.7, -0.9))
	col.ang = PI
	fx.trovao(ceu, chao, Color(1, 0.88, 0.32), (58.0 + 6.0 * n) * s, 0.34, 5, 52.0 * s)
	fx.glow_flash(chao, Color(1, 0.95, 0.6), 330 * s, 0.3)
	fx.ring(chao, Color(1, 0.92, 0.5), 330 * s, 22, 0.4, 40.0, 0.3)
	b.screen_flash(Color(1, 0.98, 0.85), 0.42)
	b.hitstop(0.06)
	acerta.call()
	await _espera(0.05)
	_tira(col)
	# segunda descarga, mais fina
	fx.trovao(ceu + Vector2(30, 0) * s, chao + Vector2(-24, 0) * s, Color(1, 0.9, 0.4), 34.0 * s, 0.24, 4, 70.0 * s)
	b.screen_flash(Color(1, 1, 0.9), 0.3)
	Sfx.play("zap", 0.8, -3.0)
	b.poderes.apaga(0.0, 0.3)
	for q in nuvem:
		var tw := create_tween().set_parallel()
		tw.tween_property(q, "cor:a", 0.0, 0.22)
		tw.tween_property(q, "brilho", 0.0, 0.12)
	Sfx.play("drum", 0.4, 0.0)
	fx.dust(chao, 5, 130, 40, 0.8, Color(0.5, 0.48, 0.6, 0.6), 60)
	await _espera(0.24)


## Clarão atrás dos personagens: o inimigo vira uma silhueta preta por um instante.
func _contra_luz(dur: float) -> void:
	b.reacoes.silhueta = dur
	if b.enemy_node and is_instance_valid(b.enemy_node):
		b.enemy_node.modulate = Color(0.04, 0.03, 0.12)
	if not bool(GameData.settings.flashes):
		return
	var r: ColorRect = b.poderes.breu
	var volta := Color(0.02, 0.01, 0.06, r.color.a)
	r.color = Color(1.0, 0.80, 0.30, 0.94)
	_depois(dur, func(): r.color = volta)


## raio + corda: a carga estala no bicho e volta serpenteando pela corda até acender o arco.
func _corda_eletrica(ps: Array[Vector2], acerta: Callable) -> void:
	var gs := _esferas(ps)
	var n := gs.size()
	var p: Vector2 = b._enemy_hit_pos()
	var passo := 0.18 / n
	for i in n:
		var g := gs[i]
		var tw := create_tween()
		tw.tween_interval(passo * i)
		tw.tween_property(g, "p", p, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			_tira(g)
			Sfx.note(i, -5.0)
			fx.sparks(p, Color(1, 0.92, 0.4), 4, 620, 0.25))
	await _espera(0.32)
	fx.glow_flash(p, Color(1, 0.95, 0.55), 210 * s, 0.24)
	fx.ring(p, Color(1, 0.92, 0.45), 200 * s, 16, 0.34)
	for i in 4:
		var a: float = TAU * i / 4.0 + 0.4
		fx.bolt(p, p + Vector2.from_angle(a) * 150 * s, Color(1, 0.9, 0.35), 0.24, 26.0)
	b.add_trauma(0.34)
	b.hitstop(0.04)
	b.edge_flash(Color(1, 0.88, 0.35), 0.6, 0.1)
	Sfx.play("zap", 0.7, 1.0)
	Sfx.impact(0.7, 1.1, 0.0)
	acerta.call()
	# a serpente: três fitas de fases diferentes seguindo a mesma corda
	var arco: Vector2 = b.poderes.arco if b.poderes.arco != Vector2.ZERO else b._hero_pos() + Vector2(58, -8) * s
	var de := p + Vector2(-54, 0) * s
	var fitas := []
	for i in 3:
		var f := Fx.Fita.new()
		f.preso = true
		f.vida = 1.0
		f.cor = [Color(1, 0.80, 0.2, 0.7), Color(1, 0.92, 0.45), Color.WHITE][i]
		f.larg = [46.0, 24.0, 10.0][i] * s
		fx.fitas.append(f)
		fitas.append(f)
	var cabeca := _fig("orbe", de, 46.0 * s)
	cabeca.brilho = 1.0
	cabeca.halo = Color(1, 0.88, 0.3)
	Sfx.play("whoosh", 1.5, -3.0)
	b.poderes.arco = arco
	b.poderes.modo = "enrola"
	b.poderes.folga = 0.25
	var u := 0.0
	var tique := 0.0
	while u < 1.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		u = minf(1.0, u + d / 0.36)
		tique -= d
		for i in 3:
			var f = fitas[i]
			var pts := PackedVector2Array()
			var ts := PackedFloat32Array()
			for j in 17:
				var v := clampf(u - 0.75 * (1.0 - j / 16.0), 0.0, 1.0)
				pts.append(_na_corda(de, arco, v, i))
				ts.append(0.0)
			f.pts = pts
			f.ts = ts
		cabeca.p = _na_corda(de, arco, u, 1)
		cabeca.ang = t * 30.0
		if tique <= 0.0:
			tique = 0.06
			fx.sparks(cabeca.p, Color(1, 0.92, 0.45), 4, 520, 0.28)
			fx.bolt(cabeca.p, cabeca.p + Vector2(randf_range(-70, 70), randf_range(-80, 80)) * s, Color(1, 0.9, 0.4), 0.12, 14.0)
			Sfx.play("zap", 1.5 + u * 0.6, -14.0)
	for f in fitas:
		f.preso = false
		f.vida = 0.12
	_tira(cabeca)
	b.poderes.modo = ""
	b.poderes.queue_redraw()
	# o arco acende e a carga corre para o botão
	fx.glow_flash(arco, Color(1, 0.93, 0.5), 180 * s, 0.3)
	fx.ring(arco, Color(1, 0.9, 0.4), 120 * s, 12, 0.34)
	fx.sparks(arco, Color(1, 0.95, 0.6), 14, 720, 0.35)
	Sfx.play("special", 1.2, -2.0)
	if b.skill_btn:
		var bt: Vector2 = b._ctrl_pos(b.skill_btn)
		for i in n:
			fx.orb(arco, bt, Color(1, 0.9, 0.4), 0.03 * i, 0.34, _carga_no_botao.bind(bt, i), 0, 11.0, (90.0 + 25.0 * i) * (1 if i % 2 == 0 else -1))
	await _espera(0.16)


func _na_corda(a: Vector2, c: Vector2, u: float, i: int) -> Vector2:
	var perp := (c - a).normalized().orthogonal()
	var env := sin(u * PI)
	return a.lerp(c, u) + Vector2(0, 40.0 * 4.0 * u * (1.0 - u) * s) + perp * (sin(u * 15.0 - t * 30.0 + i * 1.4) * 30.0 + sin(u * 37.0 + t * 47.0) * 8.0) * env * s


func _carga_no_botao(bt: Vector2, i: int) -> void:
	fx.sparkles(bt, Color("fff0a0"), 3, 46, 0.6)
	fx.sparks(bt, Color(1, 0.9, 0.4), 3, 380, 0.25)
	Sfx.play("sparkle", 1.2 + 0.1 * i, -9.0)


## raio + solar: a nuvem cresce sobre a arena; o primeiro raio bate no inimigo e os outros caem nas casas que
## viraram Perfurantes.
func _tempestade(ps: Array[Vector2], acerta: Callable) -> void:
	var p: Vector2 = b._enemy_hit_pos()
	var ceu := Vector2(lerpf(450.0, p.x, 0.35), b.enemy_node.position.y - 312.0 * s)
	b.poderes.apaga(0.6, 0.16)
	Sfx.play("whoosh", 0.5, -4.0)
	var nuvem := _nuvem(ceu, 290.0)
	await _espera(_sobe_esferas(ps, nuvem, ceu, 290.0) + 0.04)
	var antes := _especiais()
	_contra_luz(0.07)
	fx.trovao(ceu + Vector2(90, 0) * s, p + Vector2(0, 60) * s, Color(1, 0.88, 0.32), 46.0 * s, 0.3, 4, 44.0 * s)
	fx.glow_flash(p, Color(1, 0.95, 0.6), 210 * s, 0.24)
	fx.ring(p, Color(1, 0.92, 0.5), 200 * s, 16, 0.34)
	b.edge_flash(Color(1, 0.9, 0.45), 0.7, 0.15)
	b.add_trauma(0.4, Vector2(0, 1))
	Sfx.play("zap", 0.6, 1.0)
	Sfx.play("bighit", 0.7, -2.0)
	await _espera(0.05)
	b.screen_flash(Color(1, 0.98, 0.85), 0.3)
	b.hitstop(0.04)
	acerta.call()
	b.poderes.apaga(0.0, 0.45)
	# as Perfurantes já existem; só aparecem quando o raio delas cai
	var casas := []
	for c in _especiais():
		if not antes.has(c):
			var nova = b.board.grid[c.x][c.y]
			casas.append([c, nova.special])
			nova.set_special(0)
	for i in casas.size():
		await _espera(0.08)
		_raio_na_casa(ceu + Vector2((i - 1) * 130.0, 10.0) * s, casas[i][0], int(casas[i][1]), i)
		var q: Fig = nuvem[(i * 2) % nuvem.size()]
		q.brilho = 0.9
	for q in nuvem:
		var tw := create_tween().set_parallel()
		tw.tween_property(q, "cor:a", 0.0, 0.24)
		tw.tween_property(q, "brilho", 0.0, 0.14)
	await _espera(0.26)


func _especiais() -> Array:
	var r := []
	for x in b.board.W:
		for y in b.board.H:
			var q = b.board.grid[x][y]
			if q != null and q.special != 0:
				r.append(Vector2i(x, y))
	return r


func _raio_na_casa(ceu: Vector2, c: Vector2i, sp: int, i: int) -> void:
	var w: Vector2 = b.board.wpos(c)
	var cel: float = b.board.cell
	fx.trovao(ceu, w, Color(1, 0.88, 0.32), 34.0, 0.30, 3, 40.0)
	fx.glow_flash(w, Color(1, 0.95, 0.6), cel * 1.5, 0.28)
	fx.solta("casa", w, Vector2.ZERO, 0.5, cel * 0.62, Color(1, 0.92, 0.5), {"soma": true, "t0": 1.4, "pico": 0.2, "some": 0.7})
	fx.sparks(w, Color(1, 0.95, 0.6), 12, 820, 0.35)
	b.board._empurra(c, 1, cel * 0.12)
	var q = b.board.grid[c.x][c.y]
	if q != null:
		q.set_special(sp)
		q.scale = Vector2(1.5, 0.7)
		q.flash = 1.0
		var tw: Tween = q.create_tween()
		tw.tween_property(q, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(q, "flash", 0.0, 0.25)
	b.add_trauma(0.2, Vector2(0, 1))
	Sfx.play("zap", 0.9 + 0.15 * i, -1.0)
	Sfx.play("special", 1.0 + 0.1 * i, -3.0)
