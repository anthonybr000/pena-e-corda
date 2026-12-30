extends Node2D
## Arch desperto (0.15): cada poder do arco fica maior, e com 3 cargas ou mais de um elemento sai um golpe novo
## no lugar da reação comum (GameData.DESPERTOS, 3 elementos x 3 poderes). Quanto mais cargas e mais elementos
## fortes no mesmo tiro, maior a cena (forca). Os três elementos fortes juntos fecham com a Convergência.
## Tudo sai do lote do fx, como em detona.gd: `cena` desenha as figuras de cada quadro.

const Fx = preload("res://scripts/fx.gd")
const OURO := Color(1.0, 0.86, 0.42)
const CORES := {"fogo": Color(1.0, 0.52, 0.16), "gelo": Color(0.56, 0.86, 1.0), "raio": Color(1.0, 0.93, 0.36)}

var b: Node2D
var fx: Node2D
var t := 0.0
var s := 1.0
var cena := Callable()       # f(nó do lote): desenho do quadro
var u := 0.0                 # 0..1 da cena


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx
	fx.desenhos.append(func(f: Node2D): if cena.is_valid(): cena.call(f))


func _process(delta: float) -> void:
	t += delta


func _espera(seg: float) -> void:
	await get_tree().create_timer(seg).timeout


## Leva u de 0 a 1 em `seg` segundos, chamando `cada` (opcional) a cada quadro.
func _roda(seg: float, cada := Callable()) -> void:
	u = 0.0
	while u < 1.0:
		await get_tree().process_frame
		u = minf(1.0, u + get_process_delta_time() / seg)
		if cada.is_valid():
			cada.call()


func _chao() -> Vector2:
	return b._to_fx(b.enemy_node.position) if is_instance_valid(b.enemy_node) else b._to_fx(b.ENEMY_POS)


func _estrondo(cor: Color, k: float) -> void:
	b.hitstop(0.05 + 0.025 * k)
	b.slowmo(0.30 + 0.10 * k, 0.4)
	b.add_trauma(minf(1.0, 0.5 + 0.2 * k), Vector2(1, -0.3))
	b.screen_flash(cor.lightened(0.5), minf(0.75, 0.34 + 0.12 * k))
	b.edge_flash(cor, minf(1.0, 0.7 + 0.1 * k), 0.25)
	Sfx.impact(1.0, 0.65, 0.0)


# ======================= o poder sozinho, com Arch desperto =======================

## Chamado no impacto do poder: por cima do efeito normal, a versão dourada dele.
func impacto(id: String) -> void:
	s = b.ACTOR_S
	var p: Vector2 = b._enemy_hit_pos()
	var ch := _chao()
	match id:
		"corda":
			# o chão se abre em veios de luz e quatro cordas douradas estalam para fora
			for i in 9:
				var a := PI * (i + 0.5) / 9.0
				var d := Vector2(cos(a), 0.32 * sin(a))
				fx.solta("risco", ch + d * 130.0 * s, d * 180.0, 0.9, randf_range(110, 170) * s, OURO, {"rot": d.angle(), "soma": true, "t0": 0.2, "pico": 0.14, "some": 0.6, "arr": 3.0})
			for i in 5:
				fx.lance(ch, ch + Vector2((i - 2) * 58.0 * s, 0), ch + Vector2((i - 2) * 76.0 * s, -330.0 * s), OURO, 40 + 10 * (i % 2), 0.5)
			fx.ring(ch, OURO, 420 * s, 22, 0.5, 30.0, 0.3)
			fx.dust(ch, 14, 230, 56, 1.0, Color(0.95, 0.84, 0.6, 0.7), 130)
			Sfx.play("bomb", 0.7, -1.0)
			b.add_trauma(0.35, Vector2(0, 1))
		"solar":
			# explosão bem maior: três ondas, coroa de lanças e pétalas de fogo dourado
			fx.onda(p, 640.0 * s, 0.6)
			fx.glow_flash(p, OURO, 460 * s, 0.5)
			for i in 14:
				var a := TAU * i / 14.0 + 0.11
				fx.lance(p, p, p + Vector2.from_angle(a) * (430.0 if i % 2 == 0 else 300.0) * s, OURO, 46 if i % 2 == 0 else 30, 0.55)
			for i in fx._n(12.0):
				var a: float = TAU * i / 12.0
				fx.solta("chama%d" % (i % 4 + 1), p + Vector2.from_angle(a) * 70.0 * s, Vector2.from_angle(a) * 760.0 * s, 0.5, 116.0 * s, Color(1.4, 1.25, 0.8), {"rot": a + PI * 0.5, "t0": 0.35, "pico": 0.2, "arr": 5.0, "some": 0.55})
			for i in 3:
				fx.ring(p, OURO, (300.0 + 130.0 * i) * s, 24, 0.42 + 0.13 * i)
			b.screen_flash(Color(1, 0.92, 0.6), 0.5)
			b.add_trauma(0.45, Vector2(0, 1))
			Sfx.play("bomb", 0.55, 2.0)
		_:
			# a águia vem em trio: duas asas de luz cruzam o alvo atrás da flecha
			var d: Vector2 = (p - b._hero_pos()).normalized()
			for q: float in [-1.0, 1.0]:
				var w: Vector2 = d.rotated(q * 0.52)
				fx.lance(p, p - w * 560 * s, p + w * 420 * s, OURO, 64, 0.5)
				fx.solta("asa", p + Vector2(-40.0, 26.0 * q) * s, Vector2(380.0, 90.0 * q), 0.42, 190.0 * s, Color(1.0, 0.84, 0.42), {"rot": 0.5 * q, "soma": true, "t0": 0.4, "pico": 0.25, "t1": 1.3, "arr": 3.0, "some": 0.6})
			fx.onda(p, 560.0 * s, 0.5)
			fx.ring(p, OURO, 400 * s, 24, 0.5)
			fx.feathers(p, Color("ffe7a0"), 18, 620, 17, 1.8)
			b.add_trauma(0.3, d)
			Sfx.play("roar", 1.5, -4.0)


# ======================= 3 cargas ou mais: os nove golpes =======================

## As cargas acendem, voam para o centro e a cena do par começa. `acerta` entra no instante do impacto.
func combo(el: String, poder: String, cargas: int, forca: float, acerta: Callable) -> void:
	s = b.ACTOR_S
	var c := clampi(cargas, 1, 8)
	var ps: Array[Vector2] = b.reacoes.toma(el, c)
	var p: Vector2 = b._enemy_hit_pos()
	var cor: Color = CORES[el]
	if b.intent:
		create_tween().tween_property(b.intent, "modulate:a", 0.0, 0.1)
	b.poderes.apaga(1.0, 0.18)
	b._zoom_hold_focus = p
	b._zoom_hold_target = 0.03 + 0.012 * forca
	# a contagem: uma nota por carga, todas correm para dentro
	cena = func(f: Node2D):
		for i in ps.size():
			var k := clampf(u * 1.5 - 0.5 * i / ps.size(), 0.0, 1.0)
			var q := ps[i].lerp(p, k * k * k)
			var r := (30.0 + 34.0 * k) * s
			f.quad("nucleo", q, 0.0, r * 2.2, r * 2.2, Color(cor, -0.8))
			f.quad({"fogo": "brasa", "gelo": "floco", "raio": "orbe"}[el], q, t * 6.0 + i, r, r, Color(1.6, 1.5, 1.4))
	for i in c:
		get_tree().create_timer(0.20 * i / c).timeout.connect(func(): Sfx.note(i + 2, -4.0))
	fx.converge(p, cor.lerp(OURO, 0.4), 30, 340 * s, 0.4, 9.0)
	await _roda(0.36)
	match el + "_" + poder:
		"fogo_mira": await _fenix(p, forca, acerta)
		"fogo_corda": await _ciclone(p, forca, acerta)
		"fogo_solar": await _supernova(p, forca, acerta)
		"gelo_mira": await _zero(p, forca, acerta)
		"gelo_corda": await _carcere(p, forca, acerta)
		"gelo_solar": await _aurora(p, forca, acerta)
		"raio_mira": await _ira(p, forca, acerta)
		"raio_corda": await _rede(p, forca, acerta)
		_: await _juizo(p, forca, acerta)
	cena = Callable()
	b.poderes.apaga(0.0, 0.35)
	b._zoom_hold_target = 0.0
	if b.intent:
		var tw := create_tween()
		tw.tween_interval(1.0)
		tw.tween_property(b.intent, "modulate:a", 1.0, 0.25)


## fogo + mira: uma fênix sai do arco, atravessa o inimigo e sobe.
func _fenix(p: Vector2, k: float, acerta: Callable) -> void:
	var de: Vector2 = b._hero_pos() + Vector2(40, -10) * s
	var sai := p + Vector2(330, -470) * s
	Sfx.play("roar", 1.9, 0.0)
	Sfx.play("fuse", 0.8, 2.0)
	var pos := {"p": de, "a": 0.0}
	cena = func(f: Node2D): _ave(f, pos["p"], pos["a"], (1.0 + 0.16 * k) * (0.5 + 0.7 * minf(1.0, u * 2.2)))
	var bateu := [false]
	await _roda(0.72, func():
		var antes: Vector2 = pos["p"]
		var q: Vector2 = de.lerp(p, u / 0.55) + Vector2(0, -70.0 * sin(PI * u / 0.55)) * s if u < 0.55 else p.bezier_interpolate(p + Vector2(130, 30) * s, sai + Vector2(-40, 210) * s, sai, (u - 0.55) / 0.45)
		pos["p"] = q
		if q.distance_to(antes) > 1.0:
			pos["a"] = lerp_angle(float(pos["a"]), (q - antes).angle(), 0.35)
		for i in 2:
			fx.solta("nucleo", q + Vector2(randf_range(-60, 0), randf_range(-24, 24)) * s, Vector2(randf_range(-160, -20), randf_range(-60, 60)), 0.5, randf_range(50, 90) * s, Color(1.0, randf_range(0.3, 0.7), 0.1), {"soma": true, "t0": 0.8, "some": 0.7, "arr": 2.0})
			fx.solta("brasa", q + Vector2(randf_range(-60, 0), randf_range(-24, 24)) * s, Vector2(randf_range(-260, -20), randf_range(-160, 60)), 0.7, randf_range(8, 18) * s, Color(1.3, 1.1, 0.9), {"giro": 6.0, "grav": 700.0, "some": 0.4})
		if u >= 0.55 and not bateu[0]:
			bateu[0] = true
			b.poderes.contra_luz(0.09, Color(1.0, 0.5, 0.12))
			b.detona.s = s
			b.detona.bola_de_fogo(p, 1.25 + 0.16 * k)
			_estrondo(CORES["fogo"], k)
			Sfx.play("bomb", 0.55, 3.0)
			acerta.call())
	# penas de fogo caem sobre o grupo
	fx.feathers(b._hero_pos() + Vector2(0, -120) * s, Color("ffb45a"), 14, 300, 15, 1.7)


## Ave de fogo: duas asas grandes que batem, corpo de luz, cabeça e cauda comprida de penas em brasa.
func _ave(f: Node2D, p: Vector2, ang: float, k: float) -> void:
	var fr := Vector2.from_angle(ang)
	var lado := fr.orthogonal()
	var bate := 0.62 + 0.38 * sin(t * 14.0)
	f.quad("nucleo", p, ang, 300 * k * s, 230 * k * s, Color(1.0, 0.42, 0.08, -0.55))
	for q: float in [-1.0, 1.0]:
		# três asas sobrepostas, da brasa escura ao ouro; a raiz fica no ombro e a ponta varre para trás
		for c in 3:
			var g: float = [1.20, 1.0, 0.70][c]
			var cor: Color = [Color(0.85, 0.16, 0.03), Color(1.2, 0.50, 0.10), Color(1.3, 0.95, 0.38)][c]
			var hx := 120.0 * g * k * s
			var hy := 150.0 * g * k * s * (bate if q < 0.0 else 0.72 * bate)
			var ombro := p + fr * (26.0 - 14.0 * c) * k * s
			f.lote.draw_set_transform(ombro - fr * hx * 0.86 + lado * q * hy * 0.86, ang, Vector2(-1.0, -q))
			f.lote.draw_texture_rect_region(f.atlas, Rect2(-hx, -hy, hx * 2.0, hy * 2.0), Fx.REG["asa"], Color(cor, -1.0) if c > 0 else cor)
	for i in 7:
		var q2 := p - fr * (66.0 + 40.0 * i) * k * s + lado * sin(t * 9.0 - i * 0.8) * 7.0 * i * s
		f.quad("nucleo", q2, ang, (60 - 4 * i) * k * s, (26 - 2.6 * i) * k * s, Color(1.0, 0.62 - 0.05 * i, 0.16, -0.9))
	f.quad("nucleo", p, ang, 92 * k * s, 38 * k * s, Color(1.0, 0.9, 0.55, -1.0))
	f.quad("nucleo", p + fr * 74.0 * k * s, ang, 38 * k * s, 24 * k * s, Color(1, 1, 0.86, -1.0))
	f.quad("risco", p + fr * 112.0 * k * s, ang, 34 * k * s, 12 * k * s, Color(1, 0.8, 0.3, -1.0))


## fogo + corda: o laço vira um redemoinho que cresce do chão ao céu.
func _ciclone(p: Vector2, k: float, acerta: Callable) -> void:
	var ch := _chao() + Vector2(0, 8) * s
	var alt := (300.0 + 60.0 * k) * s
	Sfx.play("whoosh", 0.5, 3.0)
	Sfx.play("fuse", 0.6, 2.0)
	cena = func(f: Node2D):
		var h := minf(1.0, u * 1.9)
		var some := 1.0 - smoothstep(0.82, 1.0, u)
		f.quad("nucleo", ch + Vector2(0, -alt * 0.45 * h), 0.0, 190 * s, alt * 0.75 * h, Color(1.0, 0.42, 0.10, -0.55 * some))
		# faixas de fogo que giram: cada anel é uma fila de brasas alongadas na direção do giro
		for frente in 2:
			for j in 15:
				var g := j / 14.0
				if g > h:
					break
				var r := (40.0 + 128.0 * pow(g, 1.6) + 12.0 * sin(t * 6.0 + j)) * (1.0 + 0.10 * k) * s
				var eixo := ch + Vector2(sin(t * 4.0 + g * 3.0) * 24.0 * g * s, -alt * g)
				for i in 12:
					var a := t * (12.0 - 4.0 * g) + TAU * i / 12.0 + j * 0.9
					var z := sin(a)
					if (z > 0.0) != (frente == 1):
						continue
					var dir := Vector2(-sin(a), cos(a) * 0.26)
					var fio := 0.5 + 0.5 * sin(i * 1.9 + j * 1.3)
					f.quad("nucleo", eixo + Vector2(cos(a) * r, z * r * 0.26), dir.angle() + 0.12, (70.0 + 0.62 * r) * (0.5 + 0.5 * dir.length()), (34 + 22 * fio) * s, Color(Color(1.0, 0.34 + 0.5 * fio, 0.08 + 0.25 * fio * fio) if frente == 1 else Color(0.55, 0.12, 0.03), -some))
			if frente == 0 and is_instance_valid(b.enemy_node):
				f.quad("nucleo", ch + Vector2(0, -90 * s), 0.0, 70 * s, 120 * s, Color(0.10, 0.02, 0.0, 0.35 * some))
	var bateu := [false]
	await _roda(1.0, func():
		b.add_trauma(0.03)
		if is_instance_valid(b.enemy_node) and u < 0.85:
			b.enemy_node.squash = Vector2(1.0 - 0.10 * sin(t * 30.0), 1.0 + 0.06 * sin(t * 30.0))
		if randf() < 0.6:
			fx.sparks(ch + Vector2(randf_range(-90, 90) * s, randf_range(-alt, 0)), CORES["fogo"], 3, 620, 0.5, Vector2(0, -1), 0.8)
		if u >= 0.55 and not bateu[0]:
			bateu[0] = true
			fx.onda(p, 520.0 * s, 0.5)
			fx.ring(ch, Color(1, 0.62, 0.25), 460 * s, 24, 0.5, 60.0, 0.3)
			_estrondo(CORES["fogo"], k)
			Sfx.play("bomb", 0.6, 2.0)
			acerta.call())
	if is_instance_valid(b.enemy_node):
		b.enemy_node.squash = Vector2.ONE
	b.reacoes.anel = 1.0
	b.reacoes._anel_alt = 2.2


## fogo + solar: tudo é engolido por um ponto branco e então explode do tamanho da tela.
func _supernova(p: Vector2, k: float, acerta: Callable) -> void:
	Sfx.play("charge", 0.6, 2.0)
	cena = func(f: Node2D):
		var r := lerpf(300.0, 30.0, u * u) * s
		f.quad("nucleo", p, 0.0, r * 2.3, r * 2.3, Color(1.0, 0.5, 0.14, -0.6 * u))
		for i in 16:
			var a := TAU * i / 16.0 + u * 5.0
			f.quad("risco", p + Vector2.from_angle(a) * r, a + 0.5, 96 * s, 30 * s, Color(1.0, 0.72, 0.28, -u))
		f.quad("nucleo", p, 0.0, (40 + 46 * u) * s, (40 + 46 * u) * s, Color(1, 1, 0.94, -1.0))
	await _roda(0.34)
	cena = Callable()
	b.poderes.contra_luz(0.12, Color(1.0, 0.86, 0.5))
	await _espera(0.09)
	b.detona.s = s
	b.detona.bola_de_fogo(p, 1.75 + 0.22 * k)
	fx.onda(p, 900.0 * s, 0.7)
	for i in 18:
		var a := TAU * i / 18.0
		fx.lance(p, p, p + Vector2.from_angle(a) * (620.0 if i % 3 == 0 else 420.0) * s, Color(1, 0.80, 0.36), 60 if i % 3 == 0 else 36, 0.6)
	for i in 4:
		fx.ring(p, [Color(1, 0.95, 0.7), OURO, Color(1, 0.62, 0.25), Color(0.9, 0.3, 0.12)][i], (320.0 + 150.0 * i) * s, 28, 0.4 + 0.14 * i)
	_estrondo(OURO, k + 1.0)
	Sfx.play("bomb", 0.42, 5.0)
	Sfx.play("bighit", 0.6, 2.0)
	acerta.call()
	# chuva de brasas sobre o tabuleiro
	var topo: float = b.board.position.y
	for i in fx._n(26.0):
		fx.solta("brasa", p + Vector2(randf_range(-40, 40), randf_range(-60, 20)) * s, Vector2(randf_range(-760, 420), randf_range(-900, -300)), randf_range(1.0, 1.7), randf_range(10, 24) * s, Color(1.3, 1.15, 1.0), {"grav": 1500.0, "giro": randf_range(-9, 9), "some": 0.3, "t1": 0.4})
	await _espera(0.25)
	fx.ring(Vector2(450, topo + 60), OURO, 520, 18, 0.5, 80.0, 0.3)
	await _espera(0.35)


## gelo + mira: a cena inteira congela em azul; um floco enorme se abre atrás do alvo e oito lanças fecham nele.
func _zero(p: Vector2, k: float, acerta: Callable) -> void:
	Sfx.play("ice", 0.4, 3.0)
	Sfx.play("chime", 0.4, 0.0)
	b.slowmo(0.5, 0.5)
	cena = func(f: Node2D):
		var g := smoothstep(0.0, 0.4, u)
		var fim_ := smoothstep(0.72, 0.86, u)
		var r := 210.0 * (1.0 + 0.14 * k) * g * s
		f.quad("nucleo", p, 0.0, r * 2.0, r * 2.0, Color(0.30, 0.66, 1.0, -0.5 * g))
		f.quad("floco", p, t * 0.5, r, r, Color(1.2, 1.4, 1.6, 0.95 * g))
		f.quad("floco", p, -t * 0.7, r * 0.62, r * 0.62, Color(0.8, 1.1, 1.5, 0.8 * g))
		for i in 8:
			var a := TAU * i / 8.0 + 0.39
			var dist := lerpf(lerpf(420.0, 250.0, g), 46.0, fim_) * s
			f.quad("lasca", p + Vector2.from_angle(a) * dist, a + PI, 130 * g * s, 44 * g * s, Color(1.25, 1.3, 1.35, g))
	await _roda(0.62)
	cena = Callable()
	b.reacoes.bloco = 2.4
	for i in fx._n(26.0):
		var a := randf() * TAU
		fx.solta("lasca", p + Vector2.from_angle(a) * 50.0 * s, Vector2.from_angle(a) * randf_range(520, 1500), randf_range(0.6, 1.05), randf_range(36, 92) * s, Color(1.1, 1.15, 1.2, 0.95), {"rot": a, "giro": randf_range(-10, 10), "grav": 1300.0, "arr": 1.2, "t1": 0.6, "some": 0.25})
	fx.shards(p, Color("d6efff"), 26, 1200, 15, 1.0)
	for i in 3:
		fx.ring(p, Color("d9f2ff"), (280.0 + 140.0 * i) * s, 24, 0.42 + 0.12 * i)
	fx.onda(p, 720.0 * s, 0.6)
	_estrondo(CORES["gelo"], k)
	Sfx.play("shield_break", 0.7, 3.0)
	Sfx.play("ice", 0.6, 3.0)
	acerta.call()
	for i in fx._n(18.0):
		fx.solta("floco", Vector2(randf_range(40, 860), p.y + randf_range(-300, 60)), Vector2(randf_range(-40, 40), randf_range(40, 140)), randf_range(1.2, 2.0), randf_range(12, 30) * s, Color(0.92, 0.98, 1.0, 0.95), {"giro": randf_range(-2, 2), "some": 0.5})
	await _espera(0.5)


## gelo + corda: uma coroa de estacas de gelo rompe o chão em volta dele, a de trás mais alta.
func _carcere(p: Vector2, k: float, acerta: Callable) -> void:
	var ch := _chao() + Vector2(0, 12) * s
	Sfx.play("ice", 0.5, 2.0)
	cena = func(f: Node2D):
		for ordem in 2:
			for i in 12:
				var a := TAU * i / 12.0
				var z := sin(a)
				if (z >= 0.0) != (ordem == 1):
					continue
				var g := clampf(u * 3.2 - 0.9 * absf(cos(a)) - 0.2 * ordem, 0.0, 1.0)
				g = 1.0 - pow(1.0 - g, 3.0)
				var h := (170.0 - 60.0 * z + 26.0 * (i % 3)) * (1.0 + 0.12 * k) * g * s
				var q := ch + Vector2(cos(a) * 124.0, z * 32.0) * s
				f.quad("lasca", q + Vector2(cos(a) * 18.0 * s, -h * 0.5), -PI * 0.5 + cos(a) * 0.24, h * 0.62, 34 * s, Color(1.05, 1.15, 1.25, 0.96 if ordem == 1 else 0.75))
		f.quad("nucleo", ch + Vector2(0, -70) * s, 0.0, 260 * s, 190 * s, Color(0.35, 0.72, 1.0, -0.4 * minf(1.0, u * 2.0)))
	var bateu := [false]
	await _roda(0.95, func():
		if u < 0.4 and randf() < 0.7:
			fx.shards(ch + Vector2(randf_range(-130, 130), 0) * s, Color("d6efff"), 3, 520, 11, 0.6, Vector2(0, -1), 0.9)
			b.add_trauma(0.05)
		if u >= 0.42 and not bateu[0]:
			bateu[0] = true
			fx.ring(ch, Color("d9f2ff"), 430 * s, 22, 0.5, 60.0, 0.3)
			fx.dust(ch, 14, 220, 60, 1.0, Color(0.86, 0.95, 1.0, 0.65), 100)
			_estrondo(CORES["gelo"], k)
			Sfx.play("shield_break", 0.8, 1.0)
			acerta.call())
	b.reacoes.bloco = 1.6


## gelo + solar: cortinas de aurora varrem a cena do inimigo até o grupo e fecham em escudo.
func _aurora(p: Vector2, k: float, acerta: Callable) -> void:
	var h: Vector2 = b._hero_pos()
	Sfx.play("chime", 0.5, 2.0)
	Sfx.play("whoosh", 0.5, 0.0)
	cena = func(f: Node2D):
		var x0 := lerpf(p.x + 200.0 * s, h.x, smoothstep(0.25, 0.9, u))
		var g := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.85, 1.0, u))
		for c in 3:
			var cor: Color = [Color(0.24, 1.0, 0.66), Color(0.34, 0.74, 1.0), Color(0.72, 0.42, 1.0)][c]
			for i in 15:
				var x := x0 + (i - 7) * 30.0 * s + sin(t * 1.7 + i * 0.5 + c * 2.0) * 26.0 * s
				var alt := (250.0 + 80.0 * sin(i * 0.9 + t * 2.0 + c)) * (1.0 + 0.10 * k) * s
				f.quad("nucleo", Vector2(x, p.y - 90.0 * s - 40.0 * c * s), 0.06 * sin(t + i), 96 * s, alt * 1.25, Color(cor * 0.42 * g, -1.0))
	var bateu := [false]
	await _roda(1.05, func():
		if randf() < 0.7:
			fx.sparkles(Vector2(randf_range(minf(h.x, p.x), p.x + 80), p.y + randf_range(-240, 80) * s), Color("baffe6"), 2, 20, 0.8)
		if u >= 0.30 and not bateu[0]:
			bateu[0] = true
			fx.glow_flash(p, Color(0.6, 1.0, 0.9), 330 * s, 0.4)
			fx.shards(p, Color("c8fff0"), 20, 820, 13, 0.8)
			fx.onda(p, 540.0 * s, 0.5)
			_estrondo(Color(0.45, 0.95, 0.9), k)
			Sfx.play("ice", 0.8, 1.0)
			acerta.call())
	fx.ring(h, Color("a8ffe4"), 60, 20, 0.5, 300.0 * s)
	fx.sparkles(h, Color("c8fff0"), 24, 130 * s, 1.2)
	Sfx.play("shield", 0.8, 0.0)


## raio + mira: três raios, cada um maior; no último a tela vira contraluz.
func _ira(p: Vector2, k: float, acerta: Callable) -> void:
	var ch := _chao()
	var n := 3 + (1 if k > 1.5 else 0)
	for i in n:
		var g := 1.0 + 0.45 * i
		var de := Vector2(p.x + randf_range(-160, 160) * s, -80.0)
		if i == n - 1:
			Sfx.play("charge", 1.4, 0.0)
			fx.converge(p, CORES["raio"], 34, 380 * s, 0.22, 9.0)
			await _espera(0.20)
			b.poderes.contra_luz(0.13, Color(1.0, 0.95, 0.55))
		fx.trovao(de, ch, Color(1.0, 0.92, 0.42), 58.0 * g * s, 0.30 + 0.08 * i, 4 + 2 * i, 60.0)
		fx.glow_flash(ch, Color(1, 0.97, 0.7), 190 * g * s, 0.26)
		fx.sparks(ch, Color(1, 0.95, 0.5), 14 + 8 * i, 1000, 0.45, Vector2(0, -1), 1.2)
		fx.ring(ch, Color("fff3a0"), 210 * g * s, 18, 0.35, 20.0, 0.3)
		b.reacoes.choque()
		b.add_trauma(0.3 + 0.1 * i, Vector2(0, 1))
		b.screen_flash(Color(1, 1, 0.82), 0.16 + 0.07 * i)
		Sfx.play("zap", 1.0 - 0.18 * i, 1.0 + i)
		if i < n - 1:
			await _espera(0.17)
	fx.onda(p, 700.0 * s, 0.6)
	_estrondo(CORES["raio"], k)
	Sfx.play("bomb", 0.5, 4.0)
	acerta.call()
	await _espera(0.42)


## raio + corda: a eletricidade tece uma rede em volta dele e volta inteira para o arco.
func _rede(p: Vector2, k: float, acerta: Callable) -> void:
	var nos := []
	for i in 8:
		nos.append(Vector2(cos(TAU * i / 8.0) * 158.0, sin(TAU * i / 8.0) * 172.0) * (1.0 + 0.10 * k) * s)
	var solto := [0.0]
	Sfx.play("zap", 1.3, 0.0)
	var onde := func(i: int) -> Vector2: return p + (nos[i % 8] as Vector2).rotated(0.4 * u) * (1.0 - 0.45 * smoothstep(0.7, 1.0, u))
	cena = func(f: Node2D):
		var ate := int(u * 13.0)
		# fios: cada nó novo se liga ao anterior, ao oposto e a mais um
		for i in mini(ate, 8):
			for j: int in [1, 3, 4]:
				if i + j > ate and i + j < 8:
					continue
				var a: Vector2 = onde.call(i)
				var c: Vector2 = onde.call(i + j)
				var m := (a + c) * 0.5 + (c - a).orthogonal().normalized() * sin(t * 47.0 + i * 3.0 + j) * 15.0 * s
				for par: Array in [[a, m], [m, c]]:
					var d: Vector2 = par[1] - par[0]
					f.quad("risco", (par[0] + par[1]) * 0.5, d.angle(), d.length() * 0.58, 15 * s, Color(1.0, 0.86, 0.26, -1.0))
					f.quad("risco", (par[0] + par[1]) * 0.5, d.angle(), d.length() * 0.54, 6 * s, Color(1, 1, 0.9, -1.0))
		for i in mini(ate + 1, 8):
			var q: Vector2 = onde.call(i)
			var r := (42.0 + 9.0 * sin(t * 30.0 + i)) * s
			f.quad("nucleo", q, 0.0, r * 2.6, r * 2.6, Color(1.0, 0.8, 0.22, -1.0))
			f.quad("orbe", q, t * 5.0, r, r, Color(1.5, 1.45, 1.1))
	await _roda(0.72, func():
		solto[0] -= get_process_delta_time()
		if solto[0] <= 0.0:
			solto[0] = 0.07
			Sfx.play("zap", randf_range(1.5, 1.9), -9.0, 0.05))
	cena = Callable()
	for i in 8:
		fx.trovao(p + nos[i], p, Color(1.0, 0.92, 0.42), 26.0 * s, 0.26, 2, 26.0)
	fx.onda(p, 520.0 * s, 0.5)
	b.reacoes.choque()
	_estrondo(CORES["raio"], k)
	Sfx.play("bomb", 0.75, 1.0)
	acerta.call()
	var bt: Vector2 = b._ctrl_pos(b.skill_btn)
	for i in 6:
		fx.orb(p, bt, Color("ffe85a"), 0.04 * i, 0.34, Callable(), 0, 15.0)
	await _espera(0.40)
	fx.trovao(p, bt, Color(1.0, 0.92, 0.42), 34.0 * s, 0.3, 3, 40.0)
	fx.ring(bt, Color("ffe85a"), 190, 16, 0.5)
	await _espera(0.16)


## raio + solar: colunas de luz marcham pela arena; a última cai no alvo e as outras acendem o tabuleiro.
func _juizo(p: Vector2, k: float, acerta: Callable) -> void:
	var ch := _chao()
	var topo: float = b.board.position.y
	Sfx.play("fanfare", 0.6, -4.0)
	for i in 4:
		var x := lerpf(b._hero_pos().x + 140.0 * s, p.x, i / 4.0)
		_coluna(Vector2(x, ch.y), 0.7 + 0.12 * i)
		Sfx.play("zap", 0.9 - 0.06 * i, -1.0)
		b.add_trauma(0.16, Vector2(0, 1))
		await _espera(0.10)
	await _espera(0.08)
	b.poderes.contra_luz(0.11, Color(1.0, 0.92, 0.6))
	_coluna(ch, 2.0 + 0.3 * k)
	fx.trovao(Vector2(p.x, -80), ch, Color(1.0, 0.94, 0.5), 80.0 * s, 0.4, 7, 60.0)
	fx.onda(p, 760.0 * s, 0.6)
	for i in 3:
		fx.ring(ch, OURO, (260.0 + 150.0 * i) * s, 22, 0.42 + 0.12 * i, 30.0, 0.3)
	_estrondo(OURO, k + 0.5)
	Sfx.play("bomb", 0.5, 4.0)
	acerta.call()
	for i in 5:
		var x := 90.0 + 180.0 * i
		fx.trovao(Vector2(x + randf_range(-60, 60), topo - 220.0), Vector2(x, topo + randf_range(80, 420)), Color(1.0, 0.92, 0.42), 24.0, 0.28, 3, 30.0)
		await _espera(0.05)
	await _espera(0.25)


func _coluna(ch: Vector2, k: float) -> void:
	fx.lance(ch, Vector2(ch.x, ch.y + 10), Vector2(ch.x, -60), Color(1, 0.86, 0.42), 74 * k * s, 0.5)
	fx.lance(ch, Vector2(ch.x, ch.y + 10), Vector2(ch.x, -60), Color(1, 1, 0.9), 30 * k * s, 0.4)
	fx.glow_flash(ch, OURO, 150 * k * s, 0.35)
	fx.sparks(ch, OURO, 12 * k, 860, 0.45, Vector2(0, -1), 0.9)
	fx.ring(ch, OURO, 130 * k * s, 14, 0.35, 16.0, 0.3)


# ======================= os três elementos fortes no mesmo tiro =======================

## Convergência: fogo, gelo e raio giram em volta do alvo, fecham num ponto e a cena some no branco.
func convergencia(k: float, acerta: Callable) -> void:
	s = b.ACTOR_S
	var p: Vector2 = b._enemy_hit_pos()
	b.poderes.apaga(1.0, 0.15)
	b._zoom_hold_focus = p
	b._zoom_hold_target = 0.075
	Sfx.play("charge", 0.45, 4.0)
	cena = func(f: Node2D):
		var r := 260.0 * (1.0 - u * u) * s + 8.0
		for i in 3:
			var el: String = ["fogo", "gelo", "raio"][i]
			var a := TAU * i / 3.0 + u * u * 16.0
			for j in 9:
				var q := p + Vector2(cos(a - j * 0.16), sin(a - j * 0.16) * 0.86) * r * (1.0 + 0.02 * j)
				var z := (74.0 - 6.0 * j) * s
				f.quad("nucleo", q, 0.0, z * 1.8, z * 1.8, Color(CORES[el], -0.62 * (1.0 - j / 9.0)))
			var c := p + Vector2(cos(a), sin(a) * 0.86) * r
			f.quad({"fogo": "brasa", "gelo": "floco", "raio": "orbe"}[el], c, t * 8.0, 58 * s, 58 * s, Color(1.6, 1.5, 1.4))
		f.quad("nucleo", p, 0.0, (30 + 150 * u * u) * s, (30 + 150 * u * u) * s, Color(1, 1, 1, -u))
	await _roda(0.80, func(): b.add_trauma(0.02 + 0.03 * u))
	cena = Callable()
	b.poderes.contra_luz(0.16, Color(1, 1, 1))
	b.hitstop(0.14)
	await _espera(0.10)
	b.detona.s = s
	b.detona.bola_de_fogo(p, 2.1 + 0.2 * k)
	for i in 21:
		var a := TAU * i / 21.0
		fx.lance(p, p, p + Vector2.from_angle(a) * (720.0 if i % 3 == 0 else 480.0) * s, CORES[["fogo", "gelo", "raio"][i % 3]], 62, 0.7)
	for i in 6:
		fx.ring(p, CORES[["fogo", "gelo", "raio"][i % 3]], (260.0 + 130.0 * i) * s, 28, 0.4 + 0.1 * i)
	for i in 3:
		fx.trovao(Vector2(p.x + (i - 1) * 220.0 * s, -80), _chao() + Vector2((i - 1) * 60.0 * s, 0), CORES["raio"], 60.0 * s, 0.45, 6, 60.0)
	for i in fx._n(20.0):
		var a := randf() * TAU
		fx.solta("lasca", p, Vector2.from_angle(a) * randf_range(700, 1700), randf_range(0.7, 1.1), randf_range(40, 90) * s, Color(1.1, 1.15, 1.2), {"rot": a, "giro": randf_range(-9, 9), "grav": 1200.0, "t1": 0.6, "some": 0.25})
	fx.onda(p, 1100.0 * s, 0.8)
	fx.feathers(p, Color("ffe7a0"), 22, 760, 18, 2.0)
	_estrondo(Color(1, 0.96, 0.86), k + 2.0)
	b.add_trauma(1.0, Vector2(1, -0.2))
	Sfx.play("bomb", 0.36, 6.0)
	Sfx.play("bighit", 0.5, 4.0)
	Sfx.play("fanfare", 0.8, 0.0)
	_vibra_forte()
	acerta.call()
	b.poderes.apaga(0.0, 0.5)
	await _espera(0.75)
	b._zoom_hold_target = 0.0


func _vibra_forte() -> void:
	preload("res://scripts/vibra.gd").ev("chest")
