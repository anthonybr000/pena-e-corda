extends Node2D
## Efeitos da luta final (fase 100). A batalha chama estas funções nos momentos certos; aqui não há regra de jogo.
## Três atos: a noite (aurora, neve fina, as asas da Sombra), o inverno que fecha (vento, geada nas bordas,
## chão rachando, tambor, contagem) e o amanhecer (o gelo estoura, a neve vira brasa de luz e sobe).
## O estado são números de 0 a 1 que andam até um alvo; o desenho lê esses números. Tudo para com b.ended.

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Lay = preload("res://scripts/lay.gd")
const UiKit = preload("res://scripts/ui_kit.gd")

## Geada que cresce das bordas: o mapa diz em que instante cada ponto congela (vermelho) e o desenho dos cristais (verde).
const GEADA := "shader_type canvas_item;
uniform sampler2D mapa : repeat_disable, filter_linear;
uniform float k = 0.0;
uniform float pulso = 0.0;
void fragment() {
	vec3 m = texture(mapa, UV).rgb;
	// ao lado do tabuleiro ela avança menos, para não cobrir as peças
	float meio = smoothstep(0.38, 0.45, UV.y) * (1.0 - smoothstep(0.86, 0.92, UV.y));
	float lim = k * mix(1.0, 0.32, meio);
	float a = smoothstep(m.r, m.r + 0.05, lim) * (0.20 + 0.80 * m.g);
	float ponta = smoothstep(m.r, m.r + 0.03, lim) - smoothstep(m.r + 0.03, m.r + 0.13, lim);
	vec3 c = mix(vec3(0.42, 0.62, 0.95), vec3(0.93, 0.98, 1.0), m.g) + vec3(ponta * 0.35 + pulso * 0.25);
	COLOR = vec4(c, clamp(a * (0.86 + 0.14 * pulso) + ponta * 0.25, 0.0, 0.96));
}"

## O instante do golpe: o mundo perde a cor, menos em volta de Bram, e uma onda branca varre a tela. Dura pouco.
const CINZA := "shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 foco = vec2(0.3, 0.3);
uniform float aspecto = 2.0;
uniform float k = 0.0;
uniform float raio = 0.2;
uniform float onda = 0.0;
void fragment() {
	vec3 c = textureLod(tela, SCREEN_UV, 0.0).rgb;
	float d = length((UV - foco) * vec2(1.0, aspecto));
	float fora = smoothstep(raio, raio + 0.10, d);
	float g = dot(c, vec3(0.30, 0.59, 0.11));
	vec3 pb = mix(vec3(g * 0.92, g * 0.97, g * 1.08), vec3(0.90, 0.94, 1.0), 0.10);
	c = mix(c, pb, fora * k);
	float b1 = (d - onda * 2.4) / 0.22;
	float faixa = exp(-min(b1 * b1, 40.0)) * (1.0 - smoothstep(0.55, 1.0, onda)) * step(0.001, onda);
	COLOR = vec4(mix(c, vec3(1.0), clamp(faixa, 0.0, 1.0)), 1.0);
}"

const CEU0 := Color(0.58, 0.60, 0.92)

var b: Node2D
var fx: Node2D
var t := 0.0
# estado mostrado e para onde ele anda: [valor, alvo, velocidade por segundo]
var e := {"noite": [0.0, 0.0, 0.6], "vento": [0.0, 0.0, 0.5], "frio": [0.0, 0.0, 0.45], "ouro": [0.0, 0.0, 0.7],
	"asas": [0.0, 0.0, 0.9], "anjo": [0.0, 0.0, 3.0], "racha": [0.0, 0.0, 0.8], "neve": [0.0, 0.0, 0.6], "manha": [0.0, 0.0, 0.5]}
var tom := CEU0               # cor do cenário
var num := ""                 # contagem no céu
var num_t := 0.0
var bate := 0.0               # intervalo do tambor (0 = parado)
var _bate_t := 0.0
var _pulso := 0.0
var _flocos: Array[PackedFloat32Array] = []      # [x, y, profundidade, fase, figura]
var _trincas: Array = []
var _luz: Node2D              # aurora e raios de sol (soma)
var _atras: Node2D            # figuras atrás dos personagens
var _letra: Node2D            # contagem
var _borda: Node2D
var _borda_m: ShaderMaterial
var _camada: CanvasLayer
var _cinza: ColorRect
var _alma := Vector2.ZERO     # a luz que sai de Bram e espera Arch
var _alma_a := 0.0
var _tiro_ms := 0
var _fim := 0.0
var _caiu := false
var s := 1.0
var gy := 700.0               # chão


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx
	s = b.ACTOR_S
	gy = b.ENEMY_POS.y
	material = Fx.material_lote()
	_luz = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_luz.material = m
	_luz.draw.connect(_draw_luz)
	_atras = Node2D.new()
	_atras.material = Fx.material_lote()
	_atras.draw.connect(_draw_atras)
	_letra = Node2D.new()
	_letra.draw.connect(_draw_letra)
	for n in [_luz, _letra, _atras]:
		b.world.add_child(n)
	# logo depois do cenário e do breu dos poderes, atrás de todo mundo
	_pos_no_fundo.call_deferred()
	_camada = CanvasLayer.new()
	_camada.layer = 8
	b.add_child(_camada)
	_borda = Node2D.new()
	var sh := Shader.new()
	sh.code = GEADA
	_borda_m = ShaderMaterial.new()
	_borda_m.shader = sh
	_borda_m.set_shader_parameter("mapa", Art.tex("fx_geada"))
	_borda.material = _borda_m
	_borda.visible = false
	_borda.draw.connect(_draw_borda)
	_camada.add_child(_borda)
	for i in int(74 * clampf(fx.q(), 0.4, 1.2)):
		_flocos.append(PackedFloat32Array([randf() * 960.0 - 30.0, randf() * Lay.h(), randf_range(0.35, 1.25), randf() * TAU, 1.0 if randf() < 0.22 else 0.0]))
	_risca_chao()
	tom = b.bg.modulate


func _pos_no_fundo() -> void:
	var i := 1
	for n in [_luz, _letra, _atras]:
		b.world.move_child(n, i)
		i += 1


func _alvo(nome: String, v: float, vel := -1.0) -> void:
	e[nome][1] = v
	if vel > 0.0:
		e[nome][2] = vel


func _v(nome: String) -> float:
	return e[nome][0]


# ======================= ato 1: a noite =======================

## Começo da luta (não segura o jogo): a noite fecha, a aurora acende e a Sombra abre as asas.
func entrada() -> void:
	_alvo("noite", 1.0)
	_alvo("neve", 0.55)
	tom = Color(0.52, 0.54, 0.90)
	Sfx.play("whoosh", 0.35, -4.0)
	await get_tree().create_timer(0.7).timeout
	if b.ended:
		return
	b.enemy_node.anticipate(true)
	_alvo("asas", 1.0, 1.7)
	Sfx.play("roar", 0.55, -1.0)
	Sfx.play("whoosh", 0.5, 0.0)
	Sfx.play("drum", 0.45, 0.0)
	await get_tree().create_timer(0.38).timeout
	if b.ended or not is_instance_valid(b.enemy_node):
		return
	var p: Vector2 = b._enemy_hit_pos()
	fx.ring(Vector2(p.x, gy), Color(0.62, 0.52, 1.0), 380 * s, 20, 0.6, 40.0, 0.26)
	fx.feathers(p, Color(0.13, 0.09, 0.26), 12, 460, 15, 2.0)
	fx.dust(Vector2(p.x, gy), 10, 220, 44, 1.0, Color(0.78, 0.86, 1.0, 0.55), 70)
	b.add_trauma(0.62, Vector2(0, 1))
	b.edge_flash(Color(0.45, 0.32, 0.9), 0.7, 0.3)
	Sfx.play("bighit", 0.5, -2.0)
	b.enemy_node.anticipate(false)


# ======================= ato 2: o inverno fecha =======================

## A Sombra chegou à metade da saúde e começa a juntar o Golpe do Inverno.
func metade() -> void:
	_alvo("vento", 0.35)
	_alvo("frio", 0.34)
	_alvo("neve", 1.0, 1.2)
	_alvo("racha", 0.25)
	_alvo("asas", 1.25, 1.2)
	tom = Color(0.42, 0.45, 0.80)
	bate = 1.9
	_bate_t = 0.0
	var p: Vector2 = b._enemy_hit_pos()
	fx.converge(p, Color("bfe0ff"), 30, 420, 0.7, 9.0)
	Sfx.play("ice", 0.45, 2.0)
	Sfx.play("whoosh", 0.4, 0.0)


## A cada jogada da contagem: faltam 2, 1, 0.
func contagem(faltam: int) -> void:
	var k := clampi(3 - faltam, 1, 3)
	_alvo("vento", [0.0, 0.58, 0.82, 1.0][k])
	_alvo("frio", [0.0, 0.58, 0.80, 1.0][k], 0.9)
	_alvo("racha", [0.0, 0.5, 0.78, 1.0][k], 2.2)
	_alvo("asas", 1.25 + 0.1 * k)
	tom = [Color.WHITE, Color(0.35, 0.38, 0.72), Color(0.26, 0.28, 0.60), Color(0.15, 0.17, 0.42)][k]
	bate = [0.0, 1.45, 1.0, 0.62][k]
	_bate_t = 0.0
	num = str(faltam) if faltam > 0 else ""
	num_t = 0.0
	var c := Vector2(450, gy)
	fx.ring(Vector2(b.enemy_node.position.x, gy), Color(0.72, 0.88, 1.0), (260 + 90 * k) * s, 18, 0.55, 30.0, 0.26)
	for i in 3 + k:
		var q := c + Vector2(randf_range(-330, 330), randf_range(-8, 16)) * s
		fx.shards(q, Color("cdeaff"), 3 + k, 460, 11, 0.7, Vector2(0, -1), 0.7)
	fx.dust(c, 6 + 2 * k, 320, 40, 0.8, Color(0.82, 0.92, 1.0, 0.5), 50)
	b.edge_flash(Color(0.55, 0.78, 1.0), 0.35 + 0.2 * k, 0.2)
	b.add_trauma(0.18 + 0.12 * k, Vector2(0, 1))
	Sfx.play("ice", 0.7 - 0.08 * k, 0.0)
	Sfx.play("bighit", 0.6 - 0.05 * k, -4.0)
	Sfx.play("whoosh", 0.55 - 0.05 * k, -2.0 + k)


## O Golpe do Inverno acerta Bram em p: o som some, o mundo fica cinza menos ele, e uma luz pequena sai do peito.
func golpe_em_bram(p: Vector2) -> void:
	bate = 0.0
	num = ""
	_alvo("vento", 0.0, 4.0)
	_alvo("neve", 0.25, 2.0)
	Sfx.music.stop()
	_poe_cinza(p)
	fx.ring(p, Color.WHITE, 620 * s, 30, 0.7)
	_alma = p + Vector2(0, -10) * s
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(self, "_alma_a", 1.0, 0.5)
	tw.parallel().tween_property(self, "_alma", p + Vector2(10, -96) * s, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): Sfx.play("chime", 0.6, -8.0))


func _poe_cinza(p: Vector2) -> void:
	if is_instance_valid(_cinza):
		_cinza.queue_free()
	_cinza = ColorRect.new()
	_cinza.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinza.size = Vector2(900, Lay.h())
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CINZA
	m.set_shader_parameter("foco", (p + Vector2(-52, 46) * s) / _cinza.size)      # ele cai para trás
	m.set_shader_parameter("aspecto", Lay.h() / 900.0)
	m.set_shader_parameter("raio", 0.15 * s)
	_cinza.material = m
	_camada.add_child(_cinza)
	_camada.move_child(_cinza, 0)
	var pisca: bool = GameData.settings.flashes
	m.set_shader_parameter("k", 1.0)
	var r := _cinza
	var tw := r.create_tween()
	if pisca:
		tw.tween_method(func(v: float): m.set_shader_parameter("onda", v), 0.02, 1.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(1.5 if not pisca else 1.0)
	tw.tween_method(func(v: float): m.set_shader_parameter("k", v), 1.0, 0.0, 0.7)
	tw.tween_callback(r.queue_free)


# ======================= ato 3: o amanhecer =======================

## Arch desperta em p: a luz de Bram entra nele, o gelo das bordas estoura e a noite vira amanhecer.
func despertar(p: Vector2) -> void:
	bate = 0.0
	num = ""
	if is_instance_valid(_cinza):
		_cinza.queue_free()
	if _alma_a > 0.0:
		var tw := create_tween()
		tw.tween_property(self, "_alma", p, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "_alma_a", 0.0, 0.1)
	_estoura_bordas()
	_alvo("ouro", 1.0, 0.8)
	_alvo("vento", 0.0, 5.0)
	_alvo("neve", 0.9, 2.0)
	_alvo("noite", 0.0, 0.5)
	_alvo("racha", 1.0)
	_alvo("asas", 0.72, 1.5)
	_alvo("anjo", 1.0, 4.5)
	tom = Color(1.10, 0.84, 0.66)
	Sfx.play_music("battle")
	Sfx.play("shield_break", 0.7, 1.0)
	Sfx.play("ice", 1.1, 0.0)
	Sfx.play("chime", 0.5, 0.0)
	fx.onda(p, 560.0 * s, 0.7)
	for i in 3:
		fx.ring(Vector2(p.x, gy + 6), Color(1, 0.86, 0.42), (260 + 170 * i) * s, 22, 0.55 + 0.14 * i, 40.0, 0.24)
	fx.sparks(p, Color(1, 0.85, 0.4), 34, 1300, 0.7)
	var tw2 := create_tween()
	tw2.tween_interval(1.9)
	tw2.tween_callback(func(): _alvo("anjo", 0.0, 0.8))


func _estoura_bordas() -> void:
	if _v("frio") < 0.05:
		return
	e["frio"] = [0.0, 0.0, 1.0]
	_borda.visible = false
	var h := Lay.h()
	var n: int = fx._n(34.0)
	for i in n:
		var f := float(i) / n
		var lado := i % 4
		var q: Vector2 = [Vector2(randf_range(0, 70), f * h), Vector2(900 - randf_range(0, 70), f * h), Vector2(f * 900.0, randf_range(0, 90)), Vector2(f * 900.0, h - randf_range(0, 110))][lado]
		var d: Vector2 = (Vector2(450, h * 0.42) - q).normalized()
		fx.solta("lasca", q, d * randf_range(160, 620) + Vector2(0, -160), randf_range(0.8, 1.3), randf_range(26, 74), Color(1.15, 1.08, 0.95), {"rot": randf() * TAU, "giro": randf_range(-9, 9), "grav": 1500.0, "arr": 0.6, "t1": 0.6, "some": 0.25})
	for i in fx._n(16.0):
		fx.sparks(Vector2(randf() * 900.0, [20.0, h - 40.0][i % 2]), Color(1, 0.94, 0.75), 2, 620, 0.5)


## Um conjunto vira disparo dourado, de `de` até o inimigo.
func tiro_desperto(de: Vector2) -> void:
	if b.enemy_node == null or not is_instance_valid(b.enemy_node):
		return
	var agora := Time.get_ticks_msec()
	var fraco := agora - _tiro_ms < 60       # vários no mesmo instante: só o primeiro tem tudo
	_tiro_ms = agora
	var p: Vector2 = b._enemy_hit_pos() + Vector2(randf_range(-34, 34), randf_range(-50, 40)) * s
	var d := (p - de).normalized()
	fx.solta("casa", de, Vector2.ZERO, 0.4, b.board.cell * 0.7, Color(1, 0.82, 0.35), {"soma": true, "t0": 0.6, "pico": 0.2, "t1": 1.5, "some": 0.8})
	fx.lance(de, de, p + d * 90.0, Color(1, 0.80, 0.30), 46.0 if fraco else 74.0, 0.40)
	fx.streak(de, p, Color(1, 0.98, 0.82), 12, 0.3)
	if fraco:
		return
	fx.sparks(de, Color(1, 0.88, 0.45), 8, 720, 0.35, d, 0.7)
	Sfx.play("whoosh", 1.5, -8.0)
	Sfx.play("chime", 1.6, -12.0)
	await get_tree().create_timer(0.13).timeout
	if not is_instance_valid(b.enemy_node):
		return
	fx.solta("raio", p, Vector2.ZERO, 0.3, 60 * s, Color(1, 0.88, 0.45), {"soma": true, "rot": d.angle() - PI * 0.5, "t0": 0.6, "some": 0.8})
	fx.glow_flash(p, Color(1, 0.9, 0.5), 120 * s, 0.22)
	fx.sparks(p, Color(1, 0.9, 0.5), 9, 820, 0.35, d, 0.9)
	b.add_trauma(0.10, d)


## A Sombra cai e se desfaz: as penas pretas soltam, viram neve branca, e fica a luz da manhã.
func queda(p: Vector2) -> void:
	_caiu = true
	if p.x > 860.0 or p.y < 0.0:      # o boneco pode já ter saído do lugar
		p = b.ENEMY_POS + Vector2(-20, -100) * s
	bate = 0.0
	num = ""
	_estoura_bordas()
	for k in ["vento", "frio", "racha", "anjo", "noite", "ouro"]:
		_alvo(k, 0.0, 0.7)
	_alvo("asas", 0.0, 1.1)
	_alvo("manha", 1.0, 0.45)
	_alvo("neve", 1.0, 0.8)
	tom = Color(1.02, 0.98, 0.98)
	Sfx.play("whoosh", 0.4, -2.0)
	Sfx.play("chime", 0.5, -6.0)
	var w := 120.0 * s
	# três levas de penas: sobem, viram brancas no alto e descem como neve
	for leva in 3:
		var n: int = fx._n(16.0 - 3.0 * leva)
		for i in n:
			var q := p + Vector2(randf_range(-w, w * 1.4), randf_range(-130, 90) * s)
			fx.solta("pena%d" % (randi() % 2 + 1), q, Vector2(randf_range(-190, 150), randf_range(-420, -140)), randf_range(1.7, 2.9), randf_range(18, 40) * s, Color(0.09, 0.06, 0.18), {
				"c1": Color(2.3, 2.35, 2.5), "t": -0.28 * leva - randf() * 0.2, "rot": randf() * TAU, "giro": randf_range(-1.8, 1.8), "arr": 1.5, "grav": 190.0, "vira": randf_range(3.0, 6.0), "some": 0.35, "t0": 0.5})
		for i in fx._n(6.0):
			fx.solta("floco", p + Vector2(randf_range(-w, w), randf_range(-190, 20) * s), Vector2(randf_range(-90, 90), randf_range(-160, -30)), randf_range(1.6, 2.6), randf_range(10, 22) * s, Color(0.95, 0.98, 1.0, 0.95), {"t": -0.7 - 0.3 * leva - randf() * 0.4, "giro": randf_range(-1.4, 1.4), "arr": 1.4, "grav": 110.0, "some": 0.5, "t0": 0.0})


# ======================= vida =======================

func _process(delta: float) -> void:
	t += delta
	num_t += delta
	for k in e:
		var l: Array = e[k]
		l[0] = move_toward(l[0], l[1], l[2] * delta)
	_pulso = maxf(0.0, _pulso - delta * 3.0)
	if b.ended:
		_fim += delta
		bate = 0.0
		if _fim > (5.0 if _caiu else 1.2):
			_alvo("neve", 0.0, 0.8)
			if _v("neve") <= 0.0:
				_apaga_tudo()
				return
	# o cenário acompanha o tom do momento (sem brigar com a cena das combinações raras, que é mais escura)
	if not b.board.busy or _v("ouro") > 0.0 or _caiu:
		b.bg.modulate = b.bg.modulate.lerp(tom, 1.0 - exp(-1.9 * delta))
	if bate > 0.0:
		_bate_t -= delta
		if _bate_t <= 0.0:
			_bate_t = bate
			_tambor()
	var k_frio := _v("frio")
	_borda.visible = k_frio > 0.005
	if _borda.visible:
		_borda_m.set_shader_parameter("k", k_frio)
		_borda_m.set_shader_parameter("pulso", _pulso)
	_anda_neve(delta)
	_luz.queue_redraw()
	_atras.queue_redraw()
	if num != "" or num_t < 1.0:
		_letra.queue_redraw()
	queue_redraw()


func _apaga_tudo() -> void:
	set_process(false)
	for n in [self, _luz, _atras, _letra, _borda]:
		n.visible = false


## Batida dupla, como um coração: o gelo das bordas clareia junto.
func _tambor() -> void:
	if get_tree().paused or not GameData.settings:
		return
	_pulso = 1.0
	Sfx.play("drum", 0.5, -7.0)
	b.add_trauma(0.07)
	get_tree().create_timer(0.2).timeout.connect(func():
		if bate > 0.0 and not b.ended:
			Sfx.play("drum", 0.42, -11.0))


func _anda_neve(delta: float) -> void:
	var v := _v("vento")
	var ouro := _v("ouro")
	var h := Lay.h()
	for f in _flocos:
		var z := f[2]
		var vx := -lerpf(26.0, 1500.0, v * v) * z + sin(t * 1.1 + f[3]) * 26.0 * (1.0 - v)
		var vy := lerpf(lerpf(78.0, 250.0, v), -120.0, ouro) * z
		f[0] += vx * delta
		f[1] += vy * delta
		if f[0] < -60.0:
			f[0] = 960.0
			f[1] = randf() * h
		elif f[0] > 961.0:
			f[0] = -50.0
		if f[1] > h + 20.0:
			f[1] = -20.0
			f[0] = randf() * 960.0
		elif f[1] < -21.0:
			f[1] = h + 10.0
			f[0] = randf() * 960.0


# ======================= desenho =======================

## Neve (ou brasas de luz) na frente de tudo; sobre o tabuleiro ela fica fraca para não atrapalhar a leitura.
func _draw() -> void:
	var q := _v("neve")
	if q > 0.01:
		var v := _v("vento")
		var ouro := _v("ouro")
		var topo: float = b.board.position.y - 20.0
		var n := int(_flocos.size() * minf(1.0, 0.45 + 0.55 * q))
		var ang := Vector2(-lerpf(26.0, 1500.0, v * v), lerpf(78.0, 250.0, v)).angle()
		for i in n:
			var f := _flocos[i]
			var p := Vector2(f[0], f[1])
			var z := f[2]
			var a := q * (0.35 + 0.5 * z)
			if p.y > topo:
				a *= 0.30 + 0.12 * v
			if ouro > 0.5:
				var br := 0.6 + 0.4 * sin(t * 4.0 + f[3])
				var r := (7.0 + 9.0 * z) * br
				Fx.figura(self, "nucleo", p, 0.0, r * 1.5, r * 1.5, Color(1, 0.74, 0.26, -a))
			elif v > 0.3:
				Fx.figura(self, "nucleo", p, ang, 15.0 * z * (1.0 + 6.0 * v), 8.0 * z, Color(0.92, 0.97, 1.0, minf(1.0, a * 1.25)))
			elif f[4] > 0.5:
				Fx.figura(self, "floco", p, t * 0.6 + f[3], 11.0 * z, 11.0 * z, Color(0.95, 0.98, 1.0, a))
			else:
				Fx.figura(self, "nucleo", p, 0.0, 14.0 * z, 14.0 * z, Color(0.95, 0.98, 1.0, a))
	if _alma_a > 0.01:
		var p2 := _alma + Vector2(sin(t * 2.1) * 6.0, sin(t * 3.3) * 5.0) * s
		var r2 := (46.0 + 6.0 * sin(t * 6.0)) * s
		Fx.figura(self, "nucleo", p2, 0.0, r2 * 2.4, r2 * 2.4, Color(1, 0.66, 0.22, -0.7 * _alma_a))
		Fx.figura(self, "nucleo", p2, 0.0, r2, r2, Color(1, 0.96, 0.8, -_alma_a))
		Fx.figura(self, "estrela", p2, t * 0.7, r2 * 1.2, r2 * 1.2, Color(1, 0.9, 0.6, -0.8 * _alma_a))
	draw_set_transform(Vector2.ZERO)


## Aurora (três cortinas) e, no amanhecer, feixes de sol saindo de trás do castelo.
func _draw_luz() -> void:
	var a := _v("noite") * (1.0 - 0.75 * _v("vento"))
	if a > 0.01:
		var v := PackedVector2Array()
		var cs := PackedColorArray()
		var ix := PackedInt32Array()
		var N := 13
		for c in 3:
			var base := v.size()
			var y0 := gy - (262.0 - 48.0 * c) * s
			for i in N:
				var f := float(i) / (N - 1)
				var x := -40.0 + 980.0 * f
				var onda := sin(f * 5.0 + t * (0.34 + 0.1 * c) + c * 2.0) * 34.0 + sin(f * 11.0 - t * 0.5 + c) * 13.0
				var pe := Vector2(x, y0 + onda * s)
				var alto := (170.0 + 46.0 * sin(f * 7.0 + t * 0.8 + c * 1.7)) * s
				var forca: float = (0.55 + 0.45 * sin(f * 9.0 - t * 0.9 + c * 2.6)) * a * [0.50, 0.42, 0.34][c]
				var cor: Color = [Color(0.18, 0.95, 0.72), Color(0.30, 0.62, 1.0), Color(0.66, 0.34, 1.0)][c]
				var cor2: Color = [Color(0.25, 0.55, 1.0), Color(0.55, 0.35, 1.0), Color(0.95, 0.35, 0.8)][c]
				v.append(pe)
				v.append(pe + Vector2(0, -26.0 * s))
				v.append(pe + Vector2(14.0 * s, -alto))
				cs.append(Color(cor, 0.0))
				cs.append(Color(cor, forca))
				cs.append(Color(cor2, 0.0))
				if i > 0:
					var k := base + i * 3
					ix.append_array([k - 3, k - 2, k, k - 2, k + 1, k, k - 2, k - 1, k + 1, k - 1, k + 2, k + 1])
		RenderingServer.canvas_item_add_triangle_array(_luz.get_canvas_item(), ix, v, cs)
	var o := maxf(_v("ouro"), 0.75 * _v("manha"))
	if o > 0.01:
		var c0 := Vector2(450, gy - 96.0 * s)
		var cor := Color(1, 0.72, 0.30).lerp(Color(1, 0.94, 0.80), _v("manha"))
		var at := Art.tex("fx_atlas")
		_luz.draw_texture_rect_region(at, Rect2(c0 - Vector2(620, 330) * s, Vector2(1240, 660) * s), Fx.REG["nucleo"], Color(cor, 0.42 * o))
		_luz.draw_texture_rect_region(at, Rect2(c0 - Vector2(300, 170) * s, Vector2(600, 340) * s), Fx.REG["nucleo"], Color(cor, 0.34 * o))
		for i in 7:
			var ang := (i - 3) * 0.40 + 0.06 * sin(t * 0.5 + i * 1.9)
			var comp := (430.0 + 50.0 * sin(t * 0.7 + i * 2.3)) * s
			_luz.draw_set_transform(c0, ang, Vector2.ONE)
			_luz.draw_texture_rect_region(at, Rect2(-74.0 * s, -comp, 148.0 * s, comp), Fx.REG["raio"], Color(cor, (0.40 + 0.14 * sin(t * 0.9 + i)) * o))
		_luz.draw_set_transform(Vector2.ZERO)


## Asas de sombra do inimigo, asas de luz de Arch e o chão rachado.
func _draw_atras() -> void:
	var r := _v("racha")
	if r > 0.01:
		var luz := 1.0 - _v("ouro")
		var cor := Color(0.55, 0.86, 1.0).lerp(Color(1.0, 0.74, 0.28), 1.0 - luz)
		for l in _trincas:
			var k := clampf((r - float(l[2])) / 0.18, 0.0, 1.0)
			if k <= 0.0:
				continue
			var a: Vector2 = l[0]
			var c: Vector2 = a.lerp(l[1], k)
			var ang := (c - a).angle()
			var comp := a.distance_to(c) * 0.60 + 5.0
			Fx.figura(_atras, "risco", (a + c) * 0.5, ang, comp, 13.0 * l[3] * s, Color(0.03, 0.05, 0.16, 0.9))
			Fx.figura(_atras, "risco", (a + c) * 0.5, ang, comp, 26.0 * l[3] * s, Color(cor, -(0.45 + 0.4 * _pulso)))
	var asas := _v("asas")
	if asas > 0.01 and b.enemy_node and is_instance_valid(b.enemy_node):
		var en: Vector2 = b.enemy_node.position
		var ab := 1.0 - exp(-4.5 * asas) * cos(8.0 * asas) if asas < 1.0 else asas
		var alfa := clampf(asas * 2.0, 0.0, 1.0) * clampf(b.enemy_node.modulate.a, 0.0, 1.0)
		_asas(en + Vector2(26, -132) * s, 1.45 * ab, 0.045 * sin(t * 1.5), 0.42 - 0.42 * ab, Color(0.055, 0.035, 0.15, 0.90 * alfa), Color(0.46, 0.30, 1.0, -0.55 * alfa))
	var anjo := _v("anjo")
	if anjo > 0.01:
		var h: Vector2 = b.hero.position
		var ab2 := 1.0 - exp(-5.0 * anjo) * cos(9.0 * anjo)
		var c2 := h + Vector2(-6, -112) * s
		Fx.figura(_atras, "nucleo", c2, 0.0, 330.0 * s, 290.0 * s, Color(1, 0.72, 0.26, -0.8 * anjo))
		_asas(c2, 1.32 * ab2, 0.05 * sin(t * 2.6), 0.35 - 0.35 * ab2, Color(1.0, 0.86, 0.48, -0.95 * anjo), Color(1.0, 0.62, 0.16, -0.8 * anjo))


## Par de asas a partir das costas em c: `cor` é o corpo da pena e `halo` a mesma asa maior por trás.
func _asas(c: Vector2, tam: float, bate_: float, dobra: float, cor: Color, halo: Color) -> void:
	if tam < 0.02:
		return
	var m := 128.0 * tam * s
	for lado in [1.0, -1.0]:
		# a raiz da asa no desenho fica em (18, 226) de 256
		var raiz := Vector2(18.0 / 128.0 - 1.0, 226.0 / 128.0 - 1.0) * m
		var ang: float = (bate_ + dobra) * lado
		_atras.draw_set_transform(c, ang, Vector2(lado, 1.0))
		var rect := Rect2(-raiz - Vector2(m, m), Vector2(m, m) * 2.0)
		_atras.draw_texture_rect_region(Art.tex("fx_atlas"), rect.grow(m * 0.055), Fx.REG["asa"], halo)
		_atras.draw_texture_rect_region(Art.tex("fx_atlas"), rect, Fx.REG["asa"], cor)
	_atras.draw_set_transform(Vector2.ZERO)


## Contagem enorme no céu, atrás dos personagens: cai pesada, treme com o tambor e fica apagada até a próxima.
func _draw_letra() -> void:
	if num == "":
		return
	var font := UiKit.bold_font()
	var tam := int(330 * s)
	var u := num_t
	var esc := 1.0 + 1.6 * exp(-13.0 * u) + 0.05 * _pulso
	var a := lerpf(0.95, 0.34, smoothstep(0.5, 1.6, u))
	var c := Vector2(450, gy - 172.0 * s)
	var w := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	_letra.draw_set_transform(c, -0.05, Vector2(esc, esc))
	var o := Vector2(-w * 0.5, tam * 0.36)
	_letra.draw_string_outline(font, o + Vector2(0, 8), num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, int(26 * s), Color(0.05, 0.08, 0.28, a * 0.9))
	_letra.draw_string_outline(font, o, num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, int(9 * s), Color(0.55, 0.82, 1.0, a))
	_letra.draw_string(font, o, num, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.93, 0.98, 1.0, a))
	_letra.draw_set_transform(Vector2.ZERO)


## Moldura (oco no meio): só as faixas onde a geada chega são desenhadas.
func _draw_borda() -> void:
	var h := Lay.h()
	var fx_ := [0.0, 0.30, 0.70, 1.0]
	var fy := [0.0, 0.17, 0.83, 1.0]
	for i in 3:
		for j in 3:
			if i == 1 and j == 1:
				continue
			var p0 := Vector2(fx_[i], fy[j])
			var p1 := Vector2(fx_[i + 1], fy[j + 1])
			var m := Vector2(900, h)
			_borda.draw_polygon(PackedVector2Array([p0 * m, Vector2(p1.x, p0.y) * m, p1 * m, Vector2(p0.x, p1.y) * m]), PackedColorArray([Color.WHITE]), PackedVector2Array([p0, Vector2(p1.x, p0.y), p1, Vector2(p0.x, p1.y)]))


## Trincas do chão: nascem sob a Sombra e correm até Arch, com galhos. Cada trecho sabe quando aparece.
func _risca_chao() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 100
	for ramo in 4:
		var p := Vector2(b.ENEMY_POS.x - 20.0, gy + (4.0 + 9.0 * ramo) * s)
		var ate := Vector2([60.0, 250.0, 880.0, 130.0][ramo], gy + [-26.0, 44.0, 22.0, 18.0][ramo] * s)
		var n := 8
		for i in n:
			var q := p.lerp(ate, 1.0 / (n - i)) + Vector2(r.randf_range(-12, 12), r.randf_range(-9, 9)) * s
			var quando := 0.10 * ramo + 0.78 * i / n * (1.0 - 0.10 * ramo)
			_trincas.append([p, q, quando, 1.35 - 0.8 * i / n])
			if i % 2 == 1:
				var g := q + Vector2(r.randf_range(-70, 50), r.randf_range(-24, 24)) * s
				_trincas.append([q, g, quando + 0.10, 0.6])
			p = q
