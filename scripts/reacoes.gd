extends Node2D
## O que o elemento faz com o corpo do inimigo: fogo lambe o bicho inteiro, o gelo cresce dos pés e o fecha
## num bloco, o veneno borbulha e escorre, o raio corre pelo corpo. A mesma chama, dourada, é a aura do Despertar.

const Art = preload("res://scripts/art.gd")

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
var veneno := 0.0
var bloco := 0.0         # bloco de gelo fechado (segundos que faltam)
var raio := 0.0          # segundos de choque
var aura := 0.0          # Despertar em Arch
var marca := 0.0         # marca do lobo
var _tras: ColorRect
var _frente: ColorRect
var _aura_r: ColorRect
var _bolhas: Array = []
var _arcos: Array = []
var _prox := 0.0
var _tom := Color.WHITE
var frente: Node2D       # desenha por cima do inimigo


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
	b.world.move_child(frente, b.board.get_index())
	frente.draw.connect(_draw_frente)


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
	veneno = 0.0
	bloco = 0.0
	raio = 0.0
	marca = 0.0
	_tom = Color.WHITE


func congelou() -> void:
	bloco = 1.5
	Sfx.play("ice", 0.6)


func choque() -> void:
	raio = 0.9


func _process(delta: float) -> void:
	t += delta
	var en: Node2D = b.enemy_node if b.enemy_node and is_instance_valid(b.enemy_node) else null
	var vivo: bool = en != null and not b.enemy.is_empty() and not b.enemy.get("dead", false)
	fogo = move_toward(fogo, clampf(b.burn / 5.0 + 0.25, 0.0, 1.0) if vivo and b.burn > 0 else 0.0, delta * 1.6)
	gelo = move_toward(gelo, clampf(float(b.frost) / b._frost_need(), 0.0, 1.0) if vivo else 0.0, delta * 1.8)
	veneno = move_toward(veneno, clampf(b.venom / 5.0 + 0.2, 0.0, 1.0) if vivo and b.venom > 0 else 0.0, delta * 1.8)
	marca = move_toward(marca, 1.0 if vivo and b.marca_t > 0 else 0.0, delta * 3.0)
	aura = move_toward(aura, 1.0 if b.desperto() and not b.ended else 0.0, delta * 2.2)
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
		_poe(_tras, pe, Vector2(330, 330) * s, fogo)
		_poe(_frente, pe + Vector2(0, 8 * s), Vector2(290, 230) * s, fogo * 0.9)
		if fogo > 0.2 and randf() < delta * 14.0 * fogo * fx.q():
			fx.sparks(pe + Vector2(randf_range(-90, 90), randf_range(-190, -40)) * s, Color(1, 0.65, 0.25), 1, 260, 0.7, Vector2(0, -1), 0.6)
		# o corpo pega a cor do elemento
		var alvo := Color.WHITE
		if vivo:
			alvo = alvo.lerp(Color(1.16, 0.80, 0.62), fogo * 0.75)
			alvo = alvo.lerp(Color(0.66, 0.92, 1.22), gelo * 0.7 if bloco <= 0.0 else 0.95)
			alvo = alvo.lerp(Color(0.78, 1.08, 0.66), veneno * 0.6)
			if raio > 0.0 and fmod(raio, 0.16) > 0.08:
				alvo = Color(1.35, 1.35, 0.95)
		_tom = _tom.lerp(alvo, 1.0 - exp(-10.0 * delta))
		if vivo and not b._cena_corre():
			en.modulate = Color(_tom.r, _tom.g, _tom.b, en.modulate.a)
	_poe(_aura_r, b.hero.position + Vector2(0, 14 * s), Vector2(290, 400) * s, aura)
	_aura_r.modulate.a = 0.86
	if aura > 0.3 and randf() < delta * 10.0 * fx.q():
		fx.sparkles(b.hero.position + Vector2(randf_range(-80, 80), randf_range(-220, -10)) * s, Color("ffe7a0"), 1, 10, 0.8)
	_solta_bolhas(delta, en, s)
	frente.queue_redraw()


func _poe(r: ColorRect, pe: Vector2, tam: Vector2, f: float) -> void:
	r.visible = f > 0.01
	if not r.visible:
		return
	r.size = tam
	r.position = pe - Vector2(tam.x * 0.5, tam.y)
	(r.material as ShaderMaterial).set_shader_parameter("forca", f)


func _solta_bolhas(delta: float, en: Node2D, s: float) -> void:
	_prox -= delta
	if veneno > 0.05 and en and _prox <= 0.0:
		_prox = lerpf(0.22, 0.07, veneno)
		_bolhas.append([en.position + Vector2(randf_range(-80, 70), randf_range(-150, -20)) * s, 0.0, randf_range(5, 13) * s, randf() * TAU, randf() < 0.35])
	for i in range(_bolhas.size() - 1, -1, -1):
		var o: Array = _bolhas[i]
		o[1] += delta
		# umas sobem e estouram, outras escorrem
		o[0] += (Vector2(0, 90.0) if o[4] else Vector2(sin(o[1] * 5.0 + o[3]) * 16.0, -70.0)) * s * delta
		if o[1] > 0.9:
			_bolhas.remove_at(i)


func _draw_frente() -> void:
	var en: Node2D = b.enemy_node if b.enemy_node and is_instance_valid(b.enemy_node) else null
	if en == null:
		return
	var s: float = b.ACTOR_S
	var d := frente
	var pe := en.position
	# gelo: cristais que crescem dos pés para cima
	if gelo > 0.02:
		for i in 9:
			var f := clampf(gelo * 1.5 - 0.06 * i, 0.0, 1.0)
			if f <= 0.0:
				continue
			var x := (-104.0 + 26.0 * i) * s
			var h := (26.0 + 46.0 * absf(sin(i * 2.4 + 0.7))) * f * s
			var inc := (i - 4) * 0.10
			_cristal(d, pe + Vector2(x, 10 * s), h, 15.0 * s * (0.6 + 0.4 * f), inc, 0.92)
	if bloco > 0.0:
		var a := minf(1.0, bloco * 5.0)
		var w := 118.0 * s
		var h := 218.0 * s
		var pts := PackedVector2Array([pe + Vector2(-w, 14 * s), pe + Vector2(-w * 1.08, -h * 0.45), pe + Vector2(-w * 0.72, -h * 0.95), pe + Vector2(-w * 0.05, -h * 1.08), pe + Vector2(w * 0.70, -h * 0.92), pe + Vector2(w * 1.05, -h * 0.40), pe + Vector2(w * 0.92, 14 * s)])
		var cs := PackedColorArray()
		for p in pts:
			cs.append(Color(0.62, 0.86, 1.0, (0.40 + 0.18 * (p.y - pe.y + h) / h) * a))
		d.draw_polygon(pts, cs)
		var volta := pts.duplicate()
		volta.append(pts[0])
		d.draw_polyline(volta, Color(0.93, 0.99, 1.0, 0.95 * a), 5.0, true)
		d.draw_line(pts[1].lerp(pts[2], 0.3), pts[2].lerp(pts[5], 0.45), Color(1, 1, 1, 0.45 * a), 12.0, true)
		d.draw_line(pts[0].lerp(pts[1], 0.4), pts[3].lerp(pts[6], 0.55), Color(1, 1, 1, 0.25 * a), 8.0, true)
		for i in 3:
			d.draw_line(pts[i * 2].lerp(pts[3], 0.2), pts[i * 2].lerp(pts[3], 0.52), Color(0.8, 0.95, 1.0, 0.55 * a), 3.0, true)
	for o in _bolhas:
		var k: float = o[1] / 0.9
		var r: float = o[2] * (0.5 + 0.5 * minf(1.0, k * 4.0))
		var al := 1.0 - smoothstep(0.75, 1.0, k)
		if r < 0.8:
			continue
		if o[4]:
			d.draw_circle(o[0], r * 0.7, Color(0.42, 0.78, 0.16, 0.9 * al))
			d.draw_colored_polygon(PackedVector2Array([o[0] + Vector2(-r * 0.6, 0), o[0] + Vector2(0, -r * 2.4), o[0] + Vector2(r * 0.6, 0)]), Color(0.42, 0.78, 0.16, 0.9 * al))
		else:
			d.draw_circle(o[0], r, Color(0.55, 0.92, 0.25, 0.42 * al))
			d.draw_arc(o[0], r, 0, TAU, 20, Color(0.75, 1.0, 0.45, 0.95 * al), 2.5, true)
		d.draw_circle(o[0] + Vector2(-r * 0.3, -r * 0.35), r * 0.24, Color(1, 1, 1, 0.85 * al))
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


func _cristal(d: Node2D, p: Vector2, h: float, w: float, inc: float, a: float) -> void:
	if h < w * 1.1 or w < 1.5:
		return      # ainda nascendo: baixo demais para desenhar as faces
	var topo := p + Vector2(sin(inc), -cos(inc)) * h
	var meio := p + Vector2(sin(inc), -cos(inc)) * h * 0.62
	var n := Vector2(cos(inc), sin(inc)) * w
	d.draw_colored_polygon(PackedVector2Array([p - n * 0.7, meio - n, topo, meio + n, p + n * 0.7]), Color(0.52, 0.80, 0.98, a))
	d.draw_colored_polygon(PackedVector2Array([p - n * 0.7, meio - n, topo, p]), Color(0.84, 0.96, 1.0, a))
	d.draw_line(meio - n, topo, Color(1, 1, 1, a), 2.0, true)
