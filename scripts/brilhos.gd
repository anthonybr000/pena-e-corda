extends Node2D
## Brilho extra da 0.14: conjuntos, quadrado 2x2, golpes do lobo e itens da bolsa. Só visual e som.
## Tudo sai no lote do fx: as figuras que precisam de movimento próprio ficam em `figs` (idade e regra de desenho).

const Fx = preload("res://scripts/fx.gd")

var b: Node2D
var fx: Node2D
var figs: Array = []          # {t, vida, f: Callable(ci, k 0..1, t)}
var _cresce := 0              # combo já mostrado nesta jogada


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx
	fx.desenhos.append(_desenha)
	b.board.group_formed.connect(_no_conjunto)
	b.board.cascade.connect(_na_cascata)


func _process(delta: float) -> void:
	for i in range(figs.size() - 1, -1, -1):
		figs[i]["t"] += delta
		if figs[i]["t"] >= figs[i]["vida"]:
			figs.remove_at(i)


func _desenha(ci: Node2D) -> void:
	for g in figs:
		if g["t"] >= 0.0:
			g["f"].call(ci, g["t"] / g["vida"], g["t"])


func _fig(vida: float, f: Callable, espera := 0.0) -> void:
	figs.append({"t": -espera, "vida": vida, "f": f})


func _depois(dur: float, f: Callable) -> void:
	var tw := create_tween()
	tw.tween_interval(dur)
	tw.tween_callback(f)


static func _sai(k: float) -> float:       # 1 no começo, 0 no fim, sem degrau
	return 1.0 - smoothstep(0.55, 1.0, k)


static func _mola(t: float) -> float:
	return 1.0 - exp(-11.0 * t) * cos(24.0 * t)


# ======================= conjuntos =======================

## Conjunto 2x2 formado no centro c (posição do fx): um carimbo desce, bate, e as quatro peças viram um selo só.
func quadrado(c: Vector2, kind: int) -> void:
	var cel: float = b.board.cell
	var cor: Color = GameData.KIND_COLORS[kind]
	c = _meio_do_quadrado(c, kind)
	var alto := cel * 1.62
	_fig(0.44, func(ci: Node2D, k: float, t: float):
		var desce := clampf(t / 0.07, 0.0, 1.0)
		var m := lerpf(alto * 1.7, alto, desce * desce)
		var bate := exp(-maxf(0.0, t - 0.07) * 16.0) * sin(maxf(0.0, t - 0.07) * 46.0)
		m *= 1.0 + 0.07 * bate
		var a := _sai(k) * (0.35 + 0.65 * desce)
		ci.quad("casa", c, 0.0, m * 0.92, m * 0.92, Color(cor.lightened(0.25), -0.55 * a * (1.0 - k)))
		ci.quad("selo", c, 0.0, m, m, Color(cor.lightened(0.55), a))
		ci.quad("selo", c, 0.0, m * 1.02, m * 1.02, Color(cor.lightened(0.2), -0.8 * a)))
	# o que falta vem no instante da batida
	_depois(0.07, func():
		for q in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			# estouro quadrado: quatro frentes retas, uma para cada lado
			var larg: Vector2 = Vector2(q.y, q.x) * cel * 0.95
			for i in 3:
				var de: Vector2 = c + q * cel * 0.95 + larg * (i - 1.0) * 0.8
				fx.solta("risco", de, q * 620.0, 0.24, cel * 0.55, cor.lightened(0.45), {"rot": q.angle() + PI * 0.5, "soma": true, "arr": 6.0, "some": 0.7})
			fx.shards(c + q * cel * 0.9, cor.lightened(0.15), 3, 520, 10, 0.5, q, 0.6)
		for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			fx.solta("estrela", c + q * cel * 0.95, q * 90.0, 0.34, 34.0, Color(1, 0.97, 0.85), {"soma": true, "t0": 0.0, "t1": 0.0, "pico": 0.3})
		b.add_trauma(0.20)
		b.zoom_punch(0.006, c)
		Sfx.play("thud", 1.25, -3.0)
		Sfx.play("special", 1.25, -7.0))


## O tabuleiro avisa a casa mais perto do centro; o selo fica no meio das quatro.
func _meio_do_quadrado(c: Vector2, kind: int) -> Vector2:
	var o := _casa(c)
	for d in [Vector2i(-1, -1), Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var q: Vector2i = o + d
		if b.board._k(q.x, q.y) == kind and b.board._k(q.x + 1, q.y) == kind and b.board._k(q.x, q.y + 1) == kind and b.board._k(q.x + 1, q.y + 1) == kind:
			return (b.board.wpos(q) + b.board.wpos(q + Vector2i(1, 1))) * 0.5
	return c


## Todo conjunto deixa um rastro de luz ligando as peças; o que vem depois depende do tamanho.
func _no_conjunto(forma: String, kind: int, c: Vector2, n: int, combo: int) -> void:
	if forma.begins_with("combo:") or forma == "Q":
		return
	var cel: float = b.board.cell
	var cor: Color = GameData.KIND_COLORS[kind] if kind >= 0 and kind < GameData.KIND_COLORS.size() else Color("ffe7a0")
	match forma:
		"4":
			# as quatro correm para uma: um losango de luz fecha em cima da que fica
			for i in 2:
				var a := i * PI * 0.5 + 0.35
				fx.solta("risco", c, Vector2.ZERO, 0.32, cel * 1.5, cor.lightened(0.5), {"rot": a, "soma": true, "t0": 0.2, "pico": 0.35, "t1": 1.2, "giro": 2.4, "some": 0.7, "t": -0.12})
			Sfx.play("whoosh", 1.7, -12.0)
		"L":
			# o canto acende e a batida corre pelos dois braços
			_depois(0.18, func():
				fx.ring(c, Color(1, 0.78, 0.4), cel * 2.1, 16, 0.4)
				fx.dust(c, 4, cel * 0.8, cel * 0.4, 0.5, Color(1, 0.86, 0.66, 0.5), 40)
				b.board._empurra(_casa(c), 2, cel * 0.10))
			Sfx.play("drum", 1.1, -5.0)
		"5":
			# espiral com as cinco cores do jogo entrando na peça que nasce
			var fases := [Color("ff5a5a"), Color("ffc247"), Color("5fdc6a"), Color("4aa8ff"), Color("b06bff")]
			_fig(0.46, func(ci: Node2D, k: float, t: float):
				for i in 10:
					var a := TAU * i / 10.0 + t * 13.0
					var r := cel * 2.3 * (1.0 - k) * (1.0 - k) + cel * 0.2
					var p := c + Vector2.from_angle(a) * r
					var cc: Color = fases[i % 5]
					ci.quad("nucleo", p, 0.0, 30.0, 30.0, Color(cc, -0.9 * minf(1.0, k * 6.0)))
					ci.quad("faisca", p, a + PI * 0.5 + 0.5, 34.0, 9.0, Color(cc.lightened(0.4), -minf(1.0, k * 6.0))))
			_depois(0.24, func():
				fx.ring(c, Color(1, 0.96, 0.8), cel * 2.8, 18, 0.45)
				b.board._empurra(_casa(c), 3, cel * 0.12))
			Sfx.play("chime", 1.5, -7.0)
		"cor":
			pass
		_:
			if combo <= 1 and n == 3:
				fx.solta("nucleo", c, Vector2.ZERO, 0.16, cel * 1.5, cor.lightened(0.3), {"soma": true, "t0": 0.5, "some": 0.8, "t": -0.05})


func _casa(p: Vector2) -> Vector2i:
	var l: Vector2 = b.board.to_local(fx.to_global(p)) / b.board.cell
	return Vector2i(clampi(int(l.x), 0, b.board.W - 1), clampi(int(l.y), 0, b.board.H - 1))


## Cascata x3 em diante: o cenário respira junto, as bordas do tabuleiro soltam faíscas e o número cresce.
func _na_cascata(c: int) -> void:
	if c < 3:
		_cresce = c
		return
	_cresce = c
	var cores: Array = b.board.COMBO_COLS
	var cor: Color = cores[mini(c, cores.size() - 1)]
	var tam: Vector2 = b.board.board_size()
	var o: Vector2 = fx.to_local(b.board.global_position)
	var f := minf(1.0, (c - 2) / 5.0)
	# jatos pelos quatro cantos, para fora
	for q in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var p: Vector2 = o + tam * q
		var d: Vector2 = (q - Vector2(0.5, 0.75)).normalized()
		fx.sparks(p, cor.lightened(0.2), 4 + 2 * c, 520 + 90 * c, 0.42, d, 0.7)
	# uma linha de luz corre a moldura de baixo para cima, dos dois lados
	for x in [o.x - 8.0, o.x + tam.x + 8.0]:
		fx.lance(Vector2(x, o.y + tam.y), Vector2(x, o.y + tam.y), Vector2(x, o.y - 20.0), Color(cor, 0.9), 30.0 + 7.0 * c, 0.42)
	# o céu atrás dos personagens clareia um instante na cor do combo
	var chao: Vector2 = b._to_fx(b.ENEMY_POS)
	_fig(0.5, func(ci: Node2D, k: float, _t: float):
		var a := (0.16 + 0.22 * f) * (1.0 - k) * minf(1.0, k * 8.0)
		ci.quad("nucleo", Vector2(450, chao.y - 150.0 * b.ACTOR_S), 0.0, 760.0, 330.0 * b.ACTOR_S, Color(cor, -a)))
	if c >= 5:
		b.zoom_punch(0.004 * (c - 3), o + tam * 0.5)
		fx.feathers(o + Vector2(tam.x * 0.5, 0), cor.lightened(0.3), 3 + c, 420, 14, 1.3)
		if b.hero and not b.ended and not b.desperto():
			b.hero.squash = Vector2(0.92, 1.1)
			b.hero.create_tween().tween_property(b.hero, "squash", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ======================= lobo =======================

## O lobo salta e morde de leve (2x2) ou com força (barra cheia). p = onde acertou.
func mordida(p: Vector2, forte: bool) -> void:
	var s: float = b.ACTOR_S
	var k0 := 1.0 if forte else 0.66
	var cor := Color("bfe0ff")
	# garras: três riscos que entram de cima para baixo, na direção do salto
	_fig(0.40 if forte else 0.30, func(ci: Node2D, k: float, t: float):
		var e := 1.0 - pow(1.0 - minf(1.0, t / 0.07), 2.0)
		var a := _sai(k)
		var m := 128.0 * k0 * s
		ci.quad("garra", p + Vector2(10, 12) * s, -0.25, m * (0.7 + 0.3 * e) * 1.10, m * e * 1.12, Color(0.20, 0.55, 1.0, -0.9 * a))
		ci.quad("garra", p + Vector2(10, 12) * s, -0.25, m * (0.7 + 0.3 * e), m * e, Color(1, 1, 1, a)))
	if forte:
		# a mandíbula de luz fecha antes das garras
		_fig(0.34, func(ci: Node2D, k: float, t: float):
			var f := clampf(t / 0.09, 0.0, 1.0)
			var ab: float = lerpf(118.0, 26.0, f * f) + 7.0 * exp(-maxf(0.0, t - 0.09) * 18.0) * sin(t * 60.0)
			var a := _sai(k)
			var hx := 150.0 * s
			for q in [1.0, -1.0]:
				ci.quad("dentes", p + Vector2(0, -ab * q) * s, 0.0 if q > 0.0 else PI, hx, hx * 0.5, Color(1, 1, 1, 0.95 * a))
			ci.quad("nucleo", p, 0.0, 170.0 * s, 110.0 * s, Color(0.35, 0.65, 1.0, -0.7 * a * f)))
	var d := Vector2(1, -0.35)
	fx.shards(p, Color("e6eefc"), 16 if forte else 7, 620 if forte else 430, 12 if forte else 9, 0.6, d, 1.0)
	fx.sparks(p, cor, 16 if forte else 7, 900 if forte else 620, 0.35, d, 1.1)
	fx.dust(b._to_fx(b.ENEMY_POS), 10 if forte else 5, 150 if forte else 90, 38, 0.8, Color(0.88, 0.86, 0.80, 0.6), 70)
	if forte:
		fx.glow_flash(p, Color(0.8, 0.92, 1.0), 190 * s, 0.22)
		fx.onda(p, 300.0 * s, 0.4)
		fx.ring(p, Color("dfe8ff"), 230 * s, 16, 0.36)
		# pegadas de luz pelo caminho do salto
		var de: Vector2 = b._hero_pos() + Vector2(40, 100) * s
		var ate: Vector2 = b._to_fx(b.ENEMY_POS)
		for i in 4:
			var f := (i + 0.5) / 4.0
			fx.solta("pata", de.lerp(ate, f) + Vector2(0, 8 if i % 2 == 0 else -8) * s, Vector2.ZERO, 0.7, 17.0 * s, Color(0.72, 0.88, 1.0), {"rot": PI * 0.5, "soma": true, "t0": 1.5, "pico": 0.15, "some": 0.7, "t": -0.04 * i})
		b.add_trauma(0.45, Vector2(1, 0.1))
		b.hitstop(0.07)
		b.edge_flash(Color(0.5, 0.75, 1.0), 0.45, 0.08)
		Sfx.play("bighit", 1.15, -2.0)
		Sfx.play("slash", 0.7, 0.0)
	else:
		b.add_trauma(0.2, Vector2(1, 0.1))
		b.hitstop(0.03)
		Sfx.play("hit", 1.1, -4.0)


## A mordida do Guardião dá escudo a Arch: o brasão do lobo se forma na frente dele e entra no corpo.
func escudo_lobo(p: Vector2) -> void:
	var s: float = b.ACTOR_S
	_fig(0.85, func(ci: Node2D, k: float, t: float):
		var e := _mola(t)
		var entra := smoothstep(0.62, 1.0, k)
		var m := 142.0 * e * s * (1.0 - 0.35 * entra)
		var a := 1.0 - entra
		ci.quad("nucleo", p, 0.0, m * 1.9, m * 1.9, Color(0.30, 0.66, 1.0, -0.6 * a))
		ci.quad("lobo", p, 0.0, m * 1.05, m * 1.05, Color(0.30, 0.62, 1.0, -0.9 * a))
		ci.quad("lobo", p, 0.0, m, m, Color(0.92, 0.98, 1.0, 0.92 * a)))
	_depois(0.10, func():
		fx.ring(p, Color("9be3ff"), 200 * s, 16, 0.42)
		fx.sparks(p, Color("cfeeff"), 12, 620, 0.35)
		Sfx.play("shield", 0.8, 0.0))
	_depois(0.62, func():
		fx.sparkles(p, Color("cfeeff"), 12, 100 * s, 0.8)
		fx.glow_flash(p, Color(0.6, 0.86, 1.0), 130 * s, 0.25)
		Sfx.play("chime", 1.3, -8.0))
	Sfx.play("roar", 1.5, -10.0)


# ======================= bolsa =======================

## Item da bolsa usado (b_perf, b_cha, b_capa, b_isca) em p.
func item(id: String, p: Vector2) -> void:
	var s: float = b.ACTOR_S
	match id:
		"b_perf": _perfurante(p)
		"b_cha": _cha(p, s)
		"b_capa": _capa(p, s)
		"b_isca": _isca(p, s)
		_: fx.sparkles(p, Color("fff1d6"), 14, 90, 0.8)


## Perfurante: uma flecha dourada cai do alto e crava na peça, que se arma.
func _perfurante(p: Vector2) -> void:
	var cel: float = b.board.cell
	fx.solta("casa", p, Vector2.ZERO, 0.5, cel * 0.6, Color(1, 0.88, 0.5), {"soma": true, "t0": 1.8, "pico": 0.25, "t": -0.12, "some": 0.6})
	fx.orb(p + Vector2(-cel * 1.4, -cel * 6.0), p, Color(1, 0.88, 0.5), 0.0, 0.20, _cravou.bind(p), 3, 13.0, 0.0)
	Sfx.play("fall", 1.2, -6.0)


func _cravou(p: Vector2) -> void:
	var cel: float = b.board.cell
	fx.ring(p, Color(1, 0.9, 0.55), cel * 1.5, 14, 0.36)
	fx.shards(p, Color("ffe08a"), 9, 520, 10, 0.55, Vector2(0.3, -1), 1.1)
	fx.sparks(p, Color(1, 0.95, 0.7), 10, 760, 0.3)
	for a in [0.0, PI * 0.5]:
		fx.solta("risco", p, Vector2.ZERO, 0.34, cel * 1.7, Color(1, 0.92, 0.6), {"rot": a, "soma": true, "t0": 0.2, "pico": 0.3, "some": 0.7})
	b.board._empurra(_casa(p), 1, cel * 0.10)
	b.add_trauma(0.18, Vector2(0.2, 1))
	Sfx.impact(0.6, 1.1, 0.0)


## Chá: três fios de vapor sobem em espiral em volta de Arch e desabrocham em folhas.
func _cha(p: Vector2, s: float) -> void:
	_fig(0.95, func(ci: Node2D, k: float, t: float):
		for i in 3:
			for j in 9:
				var u := t * 1.5 - j * 0.045 - i * 0.07
				if u < 0.0 or u > 1.0:
					continue
				var a := u * 8.5 + TAU * i / 3.0
				var q := p + Vector2(cos(a) * 84.0, 112.0 - 235.0 * u + sin(a) * 17.0) * s
				var r := (19.0 - 1.5 * j) * s
				ci.quad("nucleo", q, 0.0, r * 1.7, r * 1.7, Color(0.45, 1.0, 0.55, -0.85 * sin(u * PI) * _sai(k))))
	for i in 3:
		_depois(0.10 + 0.13 * i, func():
			fx.feathers(p + Vector2(randf_range(-40, 40), -70 + 40 * i) * s, Color("8fe08a"), 3, 230, 11, 1.1, "folha")
			fx.sparkles(p + Vector2(0, 60 - 60 * i) * s, Color("b8ffb0"), 5, 70 * s, 0.7)
			Sfx.play("heal", 1.0 + 0.14 * i, -7.0))
	fx.ring(p + Vector2(0, 108) * s, Color("a8f0a0"), 170 * s, 12, 0.6, 20.0, 0.28)
	fx.glow_flash(p, Color(0.6, 1.0, 0.6), 130 * s, 0.5)


## Capa: duas asas de pano verde fecham em volta de Arch e viram um escudo de folhas.
func _capa(p: Vector2, s: float) -> void:
	_fig(0.72, func(ci: Node2D, k: float, t: float):
		var f := clampf(t / 0.22, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - f, 3.0)
		var a := _sai(k)
		var n := 13
		for i in n:
			# folhas grandes entram pelos dois lados e assentam numa concha
			var ang := TAU * i / n - PI * 0.5
			var r := lerpf(2.4, 1.0, e)
			var q := p + Vector2(cos(ang) * 88.0 * r, sin(ang) * 118.0 * r) * s
			ci.quad("folha%d" % (i % 2 + 1), q, ang + PI * 0.5 + (1.0 - e) * 2.0, 40.0 * s, 40.0 * s, Color(0.42, 0.82, 0.38, a))
		ci.quad("nucleo", p, 0.0, 190.0 * s, 220.0 * s, Color(0.35, 0.9, 0.45, -0.5 * a * e)))
	_depois(0.20, func():
		fx.ring(p, Color("b8f0a0"), 180 * s, 16, 0.4)
		fx.sparks(p, Color("d8ffc0"), 12, 560, 0.35)
		b.add_trauma(0.14)
		Sfx.play("shield", 0.95, -1.0)
		Sfx.play("land", 0.9, -8.0))
	_depois(0.66, func(): fx.feathers(p, Color("6fc85a"), 7, 300, 13, 1.2, "folha"))
	Sfx.play("whoosh", 1.0, -4.0)


## Isca: ela cai aos pés do inimigo, solta cheiro em ondas e estrelinhas giram na cabeça dele.
func _isca(p: Vector2, s: float) -> void:
	var chao: Vector2 = b._to_fx(b.ENEMY_POS) + Vector2(-74, 6) * s
	var de: Vector2 = b._hero_pos() + Vector2(40, -20) * s
	fx.orb(de, chao, Color("ffcf8a"), 0.0, 0.26, func():
		fx.dust(chao, 4, 60, 26, 0.6, Color(0.95, 0.88, 0.72, 0.6), 40)
		Sfx.play("land", 1.3, -4.0)
		for i in 3:
			fx.ring(chao, Color("ffb7c8"), (110 + 45 * i) * s, 10, 0.5 + 0.1 * i, 16.0, 0.32), 0, 13.0, -150.0)
	_fig(1.25, func(ci: Node2D, k: float, t: float):
		var a := minf(1.0, k * 7.0) * _sai(k)
		for i in 5:
			var g := t * 5.0 + TAU * i / 5.0
			var q := p + Vector2(cos(g) * 76.0, -104.0 + sin(g) * 20.0) * s
			var r := (26.0 + 7.0 * sin(g)) * s
			ci.quad("estrela", q, g * 0.5, r, r, Color(1, 0.9, 0.5, -a))
			ci.quad("nucleo", q, 0.0, r * 0.5, r * 0.5, Color(1, 1, 0.85, -a))
		# o cheiro sobe em duas ondas
		for i in 7:
			var u := fmod(t * 0.9 + i / 7.0, 1.0)
			ci.quad("nucleo", chao + Vector2(sin(u * 9.0 + i) * 20.0, -130.0 * u) * s, 0.0, 17.0 * s, 17.0 * s, Color(1, 0.55, 0.7, -0.75 * sin(u * PI) * a)), 0.26)
	Sfx.play("whoosh", 1.2, -6.0)
	_depois(0.45, func(): Sfx.play("sparkle", 0.8, -4.0))
