extends Node2D
## O que o elemento faz com o corpo do inimigo, e as cargas que ele carrega. Cada carga é uma coisa que dá para
## contar: brasas acesas na cintura, lanças de gelo nos pés, esferas de raio girando em volta do peito.
## detona.gd leva as cargas embora (toma) quando o poder do arco as consome.
## Aqui também ficam o anel do Laço em Chamas, a grade da Prisão de Gelo e a aura dourada do Despertar.

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

const CHAMA := "shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float forca = 0.0;
uniform float frente = 0.0;
uniform vec3 c0 = vec3(0.86, 0.14, 0.02);
uniform vec3 c1 = vec3(1.0, 0.50, 0.08);
uniform vec3 c2 = vec3(1.0, 0.92, 0.50);
uniform float semente = 0.0;
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float n1 = texture(ruido, vec2(UV.x * 0.9 + semente, UV.y * 0.55 + TIME * 0.62)).r;
	float n2 = texture(ruido, vec2(UV.x * 1.9 - semente, UV.y * 1.10 + TIME * 1.05)).r;
	float n = n1 * 0.62 + n2 * 0.38;
	p.x += (n1 - 0.5) * 0.55 * p.y;
	// línguas: a altura muda ao longo da base
	float lingua = 0.62 + 0.38 * sin(p.x * 7.5 + TIME * 3.1 + semente * 9.0) * sin(p.x * 3.7 - TIME * 2.2);
	float corpo = 1.0 - smoothstep(0.35, 1.0, abs(p.x) * (1.0 + p.y * 0.55));
	float alt = mix(0.30, 1.0, forca) * mix(1.0, 0.62, frente);
	float f = corpo * (1.0 - p.y / max(alt * (0.55 + 0.5 * lingua), 0.01)) + (n - 0.5) * 1.15;
	f *= smoothstep(0.0, 0.07, p.y);
	float a = smoothstep(0.24, 0.36, f);
	vec3 c = mix(c0, c1, smoothstep(0.34, 0.52, f));
	c = mix(c, c2, smoothstep(0.60, 0.80, f));
	a *= smoothstep(0.0, 0.25, forca) * mix(0.95, 0.74, frente);
	COLOR = vec4(c * a, a * 0.82);
}"

static var _sh: Shader

var b: Node2D
var fx: Node2D
var t := 0.0
var fogo := 0.0          # 0..1 mostrado
var gelo := 0.0
var bloco := 0.0         # bloco de gelo fechado (segundos que faltam)
var raio := 0.0          # segundos de choque
var aura := 0.0          # Despertar em Arch
var marca := 0.0         # marca do lobo
var _tras: ColorRect
var _frente: ColorRect
var _aura_r: ColorRect
var _arcos: Array = []
var _tom := Color.WHITE
var frente: Node2D       # desenha por cima do inimigo
var _atras: Node2D       # figuras do atlas atrás do inimigo e de Arch
var _cima: Node2D        # figuras do atlas na frente deles
var cargas := {"fogo": [], "gelo": [], "raio": []}      # idade de cada carga (s)
var _giro := 0.0
var anel := 0.0          # Laço em Chamas (0..1)
var _anel_alt := 1.0
var grade := 0.0         # Prisão de Gelo: 0..1 = barras fechadas
var grade_n := 0
var silhueta := 0.0      # o inimigo vira sombra contra o clarão (s)
var asas := 0.0          # Despertar: asas de luz atrás de Arch, só no começo (s que faltam)
var _penas: Array = []   # Despertar: uma pena dourada em órbita por jogada que falta


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx
	if _sh == null:
		_sh = Shader.new()
		_sh.code = CHAMA
	_tras = _nova_chama(0.13, 0.0)
	_frente = _nova_chama(0.71, 1.0)
	_aura_r = _nova_chama(0.37, 0.0)
	var m := _aura_r.material as ShaderMaterial
	m.set_shader_parameter("c0", Vector3(1.0, 0.66, 0.16))
	m.set_shader_parameter("c1", Vector3(1.0, 0.86, 0.42))
	m.set_shader_parameter("c2", Vector3(1.0, 1.0, 0.94))
	b.world.add_child(_tras)
	b.world.move_child(_tras, b.hero.get_index())
	b.world.add_child(_aura_r)
	b.world.move_child(_aura_r, b.hero.get_index())
	frente = Node2D.new()
	b.world.add_child(frente)
	frente.add_child(_frente)
	_cima = Node2D.new()
	_cima.material = Fx.material_lote()
	frente.add_child(_cima)
	_cima.draw.connect(_draw_cima)
	b.world.move_child(frente, b.board.get_index())
	frente.draw.connect(_draw_frente)
	_atras = Node2D.new()
	_atras.material = Fx.material_lote()
	b.world.add_child(_atras)
	b.world.move_child(_atras, _aura_r.get_index())
	_atras.draw.connect(_draw_atras)


func _nova_chama(sem: float, na_frente: float) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("ruido", Art.tex("fx_ruido"))
	m.set_shader_parameter("semente", sem)
	m.set_shader_parameter("frente", na_frente)
	r.material = m
	r.visible = false
	return r


## Novo inimigo: tudo começa limpo.
func limpa() -> void:
	fogo = 0.0
	gelo = 0.0
	bloco = 0.0
	raio = 0.0
	marca = 0.0
	anel = 0.0
	grade = 0.0
	silhueta = 0.0
	for el in cargas:
		(cargas[el] as Array).clear()
	_tom = Color.WHITE


func congelou() -> void:
	if grade > 0.0:
		return      # já está atrás das barras
	bloco = 1.5
	Sfx.play("ice", 0.6)


func choque() -> void:
	raio = 0.9


# ---------------- cargas ----------------

func _corpo() -> float:
	return b.ACTOR_S * (1.1 if b.enemy.get("boss", false) else 1.0)


## Onde está a carga i de n (posição do mundo) e a profundidade dela (-1 atrás .. 1 na frente).
func lugar(el: String, i: int, n: int) -> Vector3:
	var s := _corpo()
	var pe: Vector2 = b.enemy_node.position if b.enemy_node and is_instance_valid(b.enemy_node) else b.ENEMY_POS
	var m := i - (n - 1) * 0.5
	match el:
		"fogo":
			# meia volta pela frente do corpo, como um cinto de brasas
			var a := PI * 0.5 - m * (0.46 if n < 6 else 0.40)
			return Vector3(pe.x + (cos(a) * 92.0 - 8.0) * s, pe.y + (-70.0 + sin(a) * 26.0 + sin(t * 2.4 + i * 1.9) * 3.0) * s, 1.0)
		"gelo":
			return Vector3(pe.x + (m * 40.0 - 6.0) * s, pe.y + (12.0 + 5.0 * (i % 2)) * s, 1.0)
	var g := _giro + TAU * i / maxi(1, n)
	return Vector3(pe.x + (cos(g) * 116.0 - 8.0) * s, pe.y + (-126.0 + sin(g) * 30.0) * s, sin(g))


func pontos(el: String, n: int) -> Array[Vector2]:
	var r: Array[Vector2] = []
	for i in n:
		var v := lugar(el, i, n)
		r.append(Vector2(v.x, v.y))
	return r


## Entrega as cargas a quem vai consumi-las: devolve onde cada uma está e para de desenhá-las aqui.
func toma(el: String, n: int) -> Array[Vector2]:
	var r := pontos(el, n)
	(cargas[el] as Array).clear()
	return r


func _acerta_cargas(delta: float, vivo: bool) -> void:
	_giro += delta * (1.5 + 0.12 * (cargas["raio"] as Array).size())
	for el in cargas:
		var l: Array = cargas[el]
		var n: int = b.cargas(el) if vivo else 0
		for i in l.size():
			l[i] += delta
		while l.size() < n:
			l.append(-0.05 * (n - l.size() - 1))
			var v := lugar(el, l.size() - 1, n)
			var cor: Color = GameData.TREE[el]["cor"]
			fx.sparks(Vector2(v.x, v.y), cor, 6, 420, 0.3)
			Sfx.play({"fogo": "fuse", "gelo": "ice", "raio": "zap"}[el], 1.7 + 0.08 * l.size(), -15.0, 0.05)
		while l.size() > n:
			var v := lugar(el, l.size() - 1, l.size())
			l.pop_back()
			if vivo:
				fx.solta("nucleo", Vector2(v.x, v.y), Vector2.ZERO, 0.25, 40.0, GameData.TREE[el]["cor"], {"soma": true})


func _process(delta: float) -> void:
	t += delta
	var en: Node2D = b.enemy_node if b.enemy_node and is_instance_valid(b.enemy_node) else null
	var vivo: bool = en != null and not b.enemy.is_empty() and not b.enemy.get("dead", false)
	var laco := int(b.laco[1]) if vivo else 0
	fogo = move_toward(fogo, clampf(b.burn / 9.0 + 0.25, 0.0, 0.8) if vivo and b.burn > 0 else 0.0, delta * 1.6)
	gelo = move_toward(gelo, clampf(float(b.frost) / b._frost_need(), 0.0, 1.0) if vivo else 0.0, delta * 1.8)
	anel = move_toward(anel, 1.0 if laco > 0 else 0.0, delta * 3.0)
	_anel_alt = lerpf(_anel_alt, 0.55 + 0.15 * laco, 1.0 - exp(-4.0 * delta))
	if grade > 0.0 and (not vivo or b.poderes.aperto <= 0.0):
		solta_grade()
	silhueta = maxf(0.0, silhueta - delta)
	_acerta_cargas(delta, vivo)
	marca = move_toward(marca, 1.0 if vivo and b.marca_t > 0 else 0.0, delta * 3.0)
	var acordado: bool = b.desperto() and not b.ended
	if acordado and aura <= 0.0 and b.desp_t > 0:
		asas = 2.5       # abrem no estouro, meio segundo depois do toque
	aura = move_toward(aura, 1.0 if acordado else 0.0, delta * 2.2)
	asas = maxf(0.0, asas - delta)
	_conta_penas(delta, b.desp_t if acordado else 0)
	if bloco > 0.0:
		bloco -= delta
		if bloco <= 0.0 and vivo:
			var p: Vector2 = b._enemy_hit_pos()
			fx.shards(p, Color("dff4ff"), 26, 620, 14, 0.8)
			fx.sparkles(p, Color("eaf8ff"), 14, 120, 0.8)
			Sfx.play("ice", 1.1, -2.0)
	raio = maxf(0.0, raio - delta)
	var s: float = b.ACTOR_S
	if en:
		var pe: Vector2 = en.position + Vector2(0, 10 * s)
		_poe(_tras, pe, Vector2(300, 300) * s, fogo)
		_poe(_frente, pe + Vector2(0, 8 * s), Vector2(250, 120) * s, fogo * 0.8)
		if fogo > 0.2 and randf() < delta * 14.0 * fogo * fx.q():
			fx.sparks(pe + Vector2(randf_range(-90, 90), randf_range(-190, -40)) * s, Color(1, 0.65, 0.25), 1, 260, 0.7, Vector2(0, -1), 0.6)
		# o corpo pega a cor do elemento
		var alvo := Color.WHITE
		if vivo:
			alvo = alvo.lerp(Color(1.16, 0.80, 0.62), fogo * 0.75)
			alvo = alvo.lerp(Color(0.66, 0.92, 1.22), gelo * 0.7 if bloco <= 0.0 else 0.95)
			if raio > 0.0 and fmod(raio, 0.16) > 0.08:
				alvo = Color(1.35, 1.35, 0.95)
		_tom = _tom.lerp(alvo, 1.0 - exp(-10.0 * delta))
		if silhueta > 0.0:
			en.modulate = Color(0.04, 0.03, 0.12, en.modulate.a)
			_tom = Color(0.6, 0.6, 0.8)
		elif vivo and not b._cena_corre():
			en.modulate = Color(_tom.r, _tom.g, _tom.b, en.modulate.a)
	_poe(_aura_r, b.hero.position + Vector2(0, 12 * s), Vector2(236, 240) * s, aura * 0.85)
	_aura_r.modulate.a = 0.62
	if aura > 0.3 and randf() < delta * 7.0 * fx.q():
		fx.sparkles(b.hero.position + Vector2(randf_range(-80, 80), randf_range(-220, -10)) * s, Color("ffe7a0"), 1, 10, 0.8)
	frente.queue_redraw()
	_cima.queue_redraw()
	_atras.queue_redraw()


func _poe(r: ColorRect, pe: Vector2, tam: Vector2, f: float) -> void:
	r.visible = f > 0.01
	if not r.visible:
		return
	r.size = tam
	r.position = pe - Vector2(tam.x * 0.5, tam.y)
	(r.material as ShaderMaterial).set_shader_parameter("forca", f)


# ---------------- figuras do atlas (atrás e na frente do inimigo) ----------------

func _nasce(idade: float) -> float:
	if idade <= 0.0:
		return 0.0
	return 1.0 - exp(-9.0 * idade) * cos(20.0 * idade)


func _conta_penas(delta: float, n: int) -> void:
	for i in _penas.size():
		_penas[i] += delta
	while _penas.size() < n:
		_penas.append(-0.12 * _penas.size())
	while _penas.size() > n:
		var p := _lugar_pena(_penas.size() - 1, _penas.size())
		_penas.pop_back()
		fx.sparks(Vector2(p.x, p.y), Color("ffd36a"), 8, 480, 0.4)
		fx.feathers(Vector2(p.x, p.y), Color("ffe7a0"), 2, 160, 12, 1.0)


func _lugar_pena(i: int, n: int) -> Vector3:
	var g := t * 2.1 + TAU * i / maxi(1, n)
	return Vector3(b.hero.position.x + cos(g) * 104.0 * b.ACTOR_S, b.hero.position.y + (-116.0 + sin(g) * 26.0 + 5.0 * sin(t * 3.0 + i)) * b.ACTOR_S, sin(g))


## Aura do Despertar: círculo de luz no chão, colunas finas que sobem e as penas que contam as jogadas.
func _desenha_aura(ci: CanvasItem, na_frente: bool) -> void:
	var s: float = b.ACTOR_S
	var h: Vector2 = b.hero.position + Vector2(0, 6) * s
	if not na_frente:
		if asas > 0.0 and asas < 2.0:
			var ab := 1.0 - exp(-6.0 * (2.0 - asas)) * cos(10.0 * (2.0 - asas))
			var al := minf(1.0, asas * 1.6)
			Fx.figura(ci, "nucleo", h + Vector2(-6, -120) * s, 0.0, 300.0 * s, 270.0 * s, Color(1, 0.72, 0.26, -0.75 * al))
			Fx.asas(ci, h + Vector2(-6, -118) * s, 156.0 * ab * s, 0.05 * sin(t * 2.6) + 0.35 - 0.35 * ab, Color(al, 0.86 * al, 0.48 * al, -1.0), Color(0.8 * al, 0.5 * al, 0.13 * al, -1.0))
		var pulso := fmod(t * 0.8, 1.0)
		ci.draw_set_transform(h, 0.0, Vector2(1.0, 0.27))
		var tx := Art.tex("fx_atlas")
		for k in 2:
			var r: float = [118.0, 80.0 + 90.0 * pulso][k] * 1.33 * s
			var a: float = [0.95, 0.8 * (1.0 - pulso)][k] * aura
			ci.draw_texture_rect_region(tx, Rect2(-r, -r, r * 2.0, r * 2.0), Fx.REG["anel"], Color(1.0, 0.80, 0.32, -a))
		Fx.figura(ci, "nucleo", h, 0.0, 190.0 * s, 56.0 * s, Color(1.0, 0.70, 0.22, -0.8 * aura))
	# colunas: metade atrás, metade na frente
	for i in 5:
		var g := i * 2.513 + (0.0 if na_frente else PI)
		var f := fmod(t * (0.55 + 0.09 * i) + i * 0.37, 1.0)
		var x := cos(g) * 96.0
		if (sin(g) > 0.0) != na_frente:
			x = -x * 0.8
		var y := absf(sin(g)) * 22.0 * (1.0 if na_frente else -1.0)
		var a := sin(f * PI) * aura * (0.75 if na_frente else 0.6)
		Fx.figura(ci, "risco", h + Vector2(x, y - 40.0 - 150.0 * f) * s, PI * 0.5, (30.0 + 34.0 * sin(f * PI)) * s, 9.0 * s, Color(1.0, 0.84, 0.42, -a))
	for i in _penas.size():
		var v := _lugar_pena(i, _penas.size())
		if (v.z >= 0.0) != na_frente:
			continue
		var k := _nasce(_penas[i]) * (0.88 + 0.16 * v.z) * s
		if k < 0.03:
			continue
		var luz := 1.0 if na_frente else 0.75
		Fx.figura(ci, "nucleo", Vector2(v.x, v.y), 0.0, 44.0 * k, 44.0 * k, Color(1.0, 0.72, 0.22, -0.75 * luz))
		Fx.figura(ci, "pena1", Vector2(v.x, v.y), -0.9 + 0.25 * sin(t * 2.4 + i * 2.0), 30.0 * k, 30.0 * k, Color(1.35 * luz, 1.05 * luz, 0.50 * luz))


func _draw_atras() -> void:
	var s := _corpo()
	if aura > 0.01:
		_desenha_aura(_atras, false)
	if anel > 0.01:
		_desenha_anel(_atras, false, s)
	_orbes(_atras, false, s)
	if grade > 0.0:
		_desenha_grade(_atras, false, s)


func _draw_cima() -> void:
	if aura > 0.01:
		_desenha_aura(_cima, true)
	if b.enemy_node == null or not is_instance_valid(b.enemy_node):
		return
	var s := _corpo()
	if grade > 0.0:
		_desenha_grade(_cima, true, s)
	var l: Array = cargas["gelo"]
	for i in l.size():
		var v := lugar("gelo", i, l.size())
		lanca(_cima, Vector2(v.x, v.y), (i - (l.size() - 1) * 0.5) * 0.13, 1.0 + 0.24 * ((i * 7) % 3), _nasce(l[i]), s)
	l = cargas["fogo"]
	for i in l.size():
		var v := lugar("fogo", i, l.size())
		brasa(_cima, Vector2(v.x, v.y), i, _nasce(l[i]), s)
	_orbes(_cima, true, s)
	if anel > 0.01:
		_desenha_anel(_cima, true, s)


## Lança de gelo cravada no chão: base em p, inclinada, com reflexo que corre de vez em quando.
func lanca(ci: CanvasItem, p: Vector2, inc: float, alt: float, k: float, s: float, luz := 0.0) -> void:
	if k < 0.03:
		return
	var h := 36.0 * alt * k * s
	var d := Vector2(sin(inc), -cos(inc))
	Fx.figura(ci, "lasca", p + d * h * 0.86, d.angle(), h, 21.0 * s * minf(1.0, k), Color(1, 1, 1).lerp(Color(1.5, 1.5, 1.5), luz))
	var b_ := pow(maxf(0.0, sin(t * 1.3 + p.x * 0.05)), 18.0)
	Fx.figura(ci, "estrela", p + d * h * 1.35, 0.4, 17.0 * s * b_, 17.0 * s * b_, Color(0.9, 1.0, 1.0, -0.9))


## Brasa acesa: a pedra em brasa, um halo que respira e uma chaminha em cima.
func brasa(ci: CanvasItem, p: Vector2, i: int, k: float, s: float, calor := 0.0) -> void:
	if k < 0.03:
		return
	var r := (23.0 + 2.0 * sin(t * 5.0 + i * 1.7)) * k * s * (1.0 + 0.9 * calor)
	Fx.figura(ci, "nucleo", p, 0.0, r * 2.5, r * 2.5, Color(1.0, 0.45, 0.10, -0.75 - 0.25 * calor))
	Fx.figura(ci, "chama%d" % ((int(t * 11.0) + i * 3) % 4 + 1), p + Vector2(0, -r * 0.95), 0.0, r * 0.95, r * 1.15, Color(1, 1, 1, 0.92))
	Fx.figura(ci, "brasa", p, i * 1.3 + calor * sin(t * 60.0) * 0.12, r * 1.18, r * 1.18, Color(1.12, 1.08, 1.0).lerp(Color(1.9, 1.7, 1.3), calor))


func _orbes(ci: CanvasItem, na_frente: bool, s: float) -> void:
	var l: Array = cargas["raio"]
	for i in l.size():
		var v := lugar("raio", i, l.size())
		if (v.z >= 0.0) != na_frente:
			continue
		var k := _nasce(l[i]) * (0.86 + 0.16 * v.z)
		if k < 0.03:
			continue
		var p := Vector2(v.x, v.y)
		var r := (25.0 + 3.0 * sin(t * 13.0 + i * 2.1)) * k * s
		var luz := 1.0 if na_frente else 0.7
		Fx.figura(ci, "nucleo", p, 0.0, r * 2.3, r * 2.3, Color(1.0, 0.86, 0.25, -0.6 * luz))
		# rastro curto da órbita
		for j in 3:
			var g := _giro + TAU * i / l.size() - 0.16 * (j + 1)
			var q := p + (Vector2(cos(g), sin(g) * 0.26) - Vector2(cos(g + 0.16 * (j + 1)), sin(g + 0.16 * (j + 1)) * 0.26)) * 116.0 * s
			Fx.figura(ci, "nucleo", q, 0.0, r * (1.1 - 0.25 * j), r * (1.1 - 0.25 * j), Color(1.0, 0.80, 0.2, (-0.5 + 0.13 * j) * luz))
		Fx.figura(ci, "orbe", p, float(int(t * 14.0 + i * 5) % 6) * 1.05, r, r, Color(luz, luz, luz, 1.0))
	# de vez em quando a carga salta de uma esfera para a vizinha
	if na_frente and l.size() > 1 and fx.q() > 0.5 and randf() < 0.035:
		var i := randi() % l.size()
		var a := lugar("raio", i, l.size())
		var c := lugar("raio", (i + 1) % l.size(), l.size())
		fx.bolt(Vector2(a.x, a.y), Vector2(c.x, c.y), Color("ffe85a"), 0.14, 16.0)


# ---------------- o que a reação deixa em volta do inimigo ----------------

## Laço em Chamas: línguas de fogo em volta da corda, metade atrás e metade na frente. Baixa a cada jogada.
func _desenha_anel(ci: CanvasItem, na_frente: bool, s: float) -> void:
	var c: Vector2 = b._enemy_hit_pos() + Vector2(4, 30) * s
	var n := 9
	for i in n:
		var a := PI * (i + 0.5) / n
		if not na_frente:
			a += PI
		var p := c + Vector2(cos(a) * 100.0, sin(a) * 25.0) * s
		var tam := (30.0 + 9.0 * sin(t * 7.0 + i * 2.3) + (6.0 if na_frente else 0.0)) * _anel_alt * anel * s
		Fx.figura(ci, "nucleo", p, 0.0, tam * 1.7, tam * 1.1, Color(1.0, 0.42, 0.08, -0.55))
		Fx.figura(ci, "chama%d" % ((int(t * 12.0) + i * 3) % 4 + 1), p + Vector2(0, -tam * 0.85), sin(t * 5.0 + i) * 0.12 + cos(a) * 0.25, tam * 0.95, tam * 1.25, Color(1, 1, 1, 0.95 if na_frente else 0.8))


## Barras da Prisão de Gelo: sobem do chão em volta do bicho; ficam enquanto a corda o prende.
func _desenha_grade(ci: CanvasItem, na_frente: bool, s: float) -> void:
	var pe: Vector2 = b.enemy_node.position if b.enemy_node and is_instance_valid(b.enemy_node) else b.ENEMY_POS
	var n := maxi(3, grade_n)
	for i in n:
		var a := PI * (i + 0.5) / n + (0.0 if na_frente else PI)
		var x := cos(a) * 118.0
		var y := sin(a) * 24.0 + 6.0
		var u := clampf(grade * (n + 2.0) - i * 1.0, 0.0, 1.0) if grade < 1.0 else 1.0
		var alt := 176.0 * (1.0 - pow(1.0 - u, 3.0)) * (0.92 + 0.08 * ((i * 5) % 3))
		if alt < 6.0:
			continue
		var p := pe + Vector2(x, y) * s
		var luz := 1.0 if na_frente else 0.72
		Fx.figura(ci, "lasca", p + Vector2(0, -alt * 0.5) * s, -PI * 0.5 + x * 0.0006, alt * 0.56 * s, 21.0 * s, Color(luz, luz, luz, 0.86))
	if grade >= 1.0:
		# aro que amarra as barras
		for i in 7:
			var a := PI * (i + 0.5) / 7.0 + (0.0 if na_frente else PI)
			Fx.figura(ci, "lasca", pe + Vector2(cos(a) * 118.0, sin(a) * 24.0 - 112.0) * s, -cos(a) * 0.22 * (1.0 if na_frente else -1.0), 33.0 * s, 11.0 * s, Color(0.95, 1.0, 1.0, 0.95 if na_frente else 0.6))


func solta_grade() -> void:
	if grade <= 0.0:
		return
	grade = 0.0
	var pe: Vector2 = b.enemy_node.position if b.enemy_node and is_instance_valid(b.enemy_node) else b.ENEMY_POS
	for i in 5:
		fx.shards(pe + Vector2((i - 2) * 50.0, -90) * b.ACTOR_S, Color("cdeaff"), 5, 420, 12, 0.7)
	Sfx.play("ice", 1.0, -3.0)


func _draw_frente() -> void:
	var en: Node2D = b.enemy_node if b.enemy_node and is_instance_valid(b.enemy_node) else null
	if en == null:
		return
	var s: float = b.ACTOR_S
	var d := frente
	var pe := en.position
	if bloco > 0.0:
		_desenha_bloco(d, pe, s, minf(1.0, bloco * 5.0))
	if raio > 0.0:
		if _arcos.is_empty() or fmod(raio, 0.07) < 0.02:
			_arcos.clear()
			for i in 4:
				var a0 := pe + Vector2(randf_range(-90, 90), randf_range(-190, -10)) * s
				var a1 := pe + Vector2(randf_range(-90, 90), randf_range(-190, -10)) * s
				var pts := PackedVector2Array([a0])
				for j in range(1, 7):
					pts.append(a0.lerp(a1, j / 7.0) + Vector2(randf_range(-20, 20), randf_range(-20, 20)) * s)
				pts.append(a1)
				_arcos.append(pts)
		for pts in _arcos:
			d.draw_polyline(pts, Color(1, 0.9, 0.25, 0.5), 11.0 * s, true)
			d.draw_polyline(pts, Color(1, 1, 0.92, 1.0), 3.5 * s, true)
	else:
		_arcos.clear()
	# marca do Lobo do Eco: três garras de luz sobre o peito
	if marca > 0.02:
		var c: Vector2 = b._enemy_hit_pos() + Vector2(10, -10) * s
		for i in 3:
			var o := Vector2((i - 1) * 24.0, 0) * s
			var p0 := c + o + Vector2(14, -44) * s
			var p1 := c + o + Vector2(-14, 44) * s
			d.draw_line(p0, p0.lerp(p1, marca), Color(0.35, 0.95, 1.0, 0.35 + 0.15 * sin(t * 6.0)), 15.0 * s, true)
			d.draw_line(p0, p0.lerp(p1, marca), Color(0.9, 1.0, 1.0, 0.95), 5.0 * s, true)


## Bloco de gelo em volta do bicho: cristal lapidado, com faces claras e escuras e a borda acesa.
func _desenha_bloco(d: Node2D, pe: Vector2, s: float, a: float) -> void:
	var w := 122.0 * s
	var h := 226.0 * s
	var f := func(x: float, y: float) -> Vector2: return pe + Vector2(x * w, 14.0 * s - y * h)
	var o := [f.call(-0.92, 0.0), f.call(-1.06, 0.34), f.call(-0.88, 0.80), f.call(-0.36, 1.06), f.call(0.30, 1.02), f.call(0.86, 0.84), f.call(1.05, 0.40), f.call(0.94, 0.0)]
	var q := [f.call(-0.66, 0.10), f.call(-0.72, 0.40), f.call(-0.52, 0.74), f.call(-0.18, 0.88), f.call(0.20, 0.86), f.call(0.56, 0.70), f.call(0.74, 0.42), f.call(0.66, 0.10)]
	var tons := [0.70, 0.95, 1.0, 0.80, 0.62, 0.50, 0.40]
	for i in 7:
		var k: float = tons[i]
		d.draw_colored_polygon(PackedVector2Array([o[i], o[i + 1], q[i + 1], q[i]]), Color(0.45 + 0.5 * k, 0.72 + 0.27 * k, 1.0, (0.34 + 0.34 * k) * a))
	d.draw_colored_polygon(PackedVector2Array([o[0], q[0], q[7], o[7]]), Color(0.42, 0.68, 0.95, 0.55 * a))
	d.draw_colored_polygon(PackedVector2Array(q), Color(0.60, 0.86, 1.0, 0.36 * a))
	for i in 8:
		d.draw_line(o[i], q[i], Color(1, 1, 1, 0.5 * a), 2.0, true)
	var borda := PackedVector2Array(o)
	borda.append(o[0])
	d.draw_polyline(borda, Color(0.93, 0.99, 1.0, 0.9 * a), 3.5, true)
	var dentro := PackedVector2Array(q)
	dentro.append(q[0])
	d.draw_polyline(dentro, Color(1, 1, 1, 0.45 * a), 2.0, true)
	d.draw_line(f.call(-0.46, 0.30), f.call(-0.10, 0.78), Color(1, 1, 1, 0.42 * a), 13.0 * s, true)
	d.draw_line(f.call(-0.20, 0.26), f.call(0.08, 0.64), Color(1, 1, 1, 0.26 * a), 6.0 * s, true)
