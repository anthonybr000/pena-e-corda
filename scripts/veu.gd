extends ColorRect
## Escuridão e tinta do tabuleiro, desenhadas por um shader só (um retângulo por cima das peças).
## Cada casa tem um valor que anda aos poucos até o alvo: a luz se espalha a partir do conjunto com um clarão
## quente, treme antes de acabar e a névoa volta devagar. A tinta é um líquido: as manchas vizinhas se juntam,
## brilham, tremem e escorrem.

const Art = preload("res://scripts/art.gd")

const CODIGO := "shader_type canvas_item;
render_mode unshaded;
uniform sampler2D mapa : filter_nearest, repeat_disable;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec2 grade = vec2(8.0);
uniform vec3 tinta = vec3(0.13, 0.06, 0.24);
uniform float tem_escuro = 1.0;
uniform float tem_tinta = 1.0;

vec4 casa(ivec2 c) {
	return texelFetch(mapa, clamp(c, ivec2(0), ivec2(grade) - 1), 0);
}

void fragment() {
	vec2 g = UV * grade;
	float n1 = texture(ruido, UV * 1.4 + vec2(TIME * 0.021, -TIME * 0.032)).r;
	float n2 = texture(ruido, UV * 2.3 + vec2(-TIME * 0.027, TIME * 0.018)).r;
	vec4 cor = vec4(0.0);
	if (tem_escuro > 0.5) {
		// borda ondulada: a consulta à casa é empurrada pela névoa
		vec2 p = g - 0.5 + (vec2(n1, n2) - 0.5) * 0.75;
		ivec2 b = ivec2(floor(p));
		vec2 f = smoothstep(0.0, 1.0, p - floor(p));
		vec4 a0 = casa(b);
		vec4 a1 = casa(b + ivec2(1, 0));
		vec4 a2 = casa(b + ivec2(0, 1));
		vec4 a3 = casa(b + ivec2(1, 1));
		vec4 m = mix(mix(a0, a1, f.x), mix(a2, a3, f.x), f.y);
		float d = smoothstep(0.10, 0.62, m.r);
		float borda = d * (1.0 - d) * 4.0;
		float nevoa = smoothstep(0.25, 0.85, n1 * 0.6 + n2 * 0.5);
		vec3 breu = mix(vec3(0.016, 0.018, 0.045), vec3(0.070, 0.085, 0.175), nevoa);
		breu += vec3(0.10, 0.16, 0.34) * borda * 0.55;
		cor = vec4(breu, d * 0.965);
		// clarão de quando a casa acende: ouro que corre na frente da luz
		float q = m.b * m.b;
		vec3 ouro = mix(vec3(1.0, 0.56, 0.16), vec3(1.0, 0.93, 0.62), q);
		float aq = clamp(q * 0.62 + borda * m.b * 0.8, 0.0, 0.9);
		cor.rgb = mix(cor.rgb, ouro, clamp(aq * 1.15, 0.0, 1.0));
		cor.a = max(cor.a, aq * 0.78);
	}
	if (tem_tinta > 0.5) {
		vec2 p = g + (vec2(n2, n1) - 0.5) * 0.34;
		ivec2 b = ivec2(floor(p));
		float s = 0.0;
		vec2 gr = vec2(0.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec2 c = b + ivec2(x, y);
				if (c.x < 0 || c.y < 0 || c.x >= int(grade.x) || c.y >= int(grade.y)) { continue; }
				float v = casa(c).g;
				if (v < 0.01) { continue; }
				float h = fract(sin(dot(vec2(c), vec2(12.98, 78.23))) * 437.5);
				vec2 o = vec2(c) + 0.5 + vec2(h - 0.5, fract(h * 7.0) - 0.5) * 0.10;
				float r = 0.86 * v * (1.0 + 0.035 * sin(TIME * 2.6 + h * 20.0));
				vec2 q = (p - o) / max(r, 0.001);
				float k = clamp(1.0 - dot(q, q), 0.0, 1.0);
				s += k * k;
				gr += q * k;
				// pingo que escorre para baixo
				vec2 o2 = o + vec2((h - 0.5) * 0.5, 0.40 + 0.20 * v + 0.05 * sin(TIME * 1.3 + h * 9.0));
				vec2 q2 = (p - o2) / vec2(max(0.24 * v, 0.001), max(0.38 * v, 0.001));
				float k2 = clamp(1.0 - dot(q2, q2), 0.0, 1.0);
				s += k2 * k2 * 0.8;
				gr += q2 * k2 * 0.6;
			}
		}
		float a = smoothstep(0.10, 0.17, s);
		if (a > 0.0) {
			float alto = clamp(s * 1.5, 0.0, 1.0);
			vec3 nn = normalize(vec3(gr * 1.9 + (vec2(n1, n2) - 0.5) * 0.7, 0.42 + alto * 0.45));
			float luz = clamp(dot(nn, normalize(vec3(-0.45, -0.65, 0.75))), 0.0, 1.0);
			float bri = smoothstep(0.945, 0.985, luz);
			float aro = 1.0 - smoothstep(0.10, 0.42, s);
			vec3 c = tinta * (0.60 + 1.25 * luz);
			c = mix(c, tinta * 2.4 + vec3(0.10, 0.08, 0.14), pow(1.0 - nn.z, 2.0) * 0.55);
			c *= 1.0 - 0.45 * aro;
			c += vec3(0.92, 0.88, 1.0) * bri * 0.62;
			c += vec3(0.55, 0.5, 0.8) * pow(clamp(dot(nn, normalize(vec3(0.5, 0.6, 0.5))), 0.0, 1.0), 6.0) * 0.30;
			cor.rgb = mix(cor.rgb, c, a);
			cor.a = max(cor.a, a * 0.985);
		}
	}
	COLOR = cor;
}"

static var _sh: Shader

var tab: Node2D
var esc := PackedFloat32Array()
var tin := PackedFloat32Array()
var quente := PackedFloat32Array()
var espera := PackedFloat32Array()
var img: Image
var tex: ImageTexture
var mat: ShaderMaterial
var olhos: Node2D
var _t := 0.0
var _par := {"c": Vector2i(-1, -1), "t": 0.0}
var _prox := 2.5
var _apagou := 0.0
var _som := 0.0


func setup(t: Node2D) -> void:
	tab = t


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	size = tab.board_size() if tab.W > 0 else Vector2(100, 100)
	var n: int = tab.W * tab.H
	esc.resize(n)
	tin.resize(n)
	quente.resize(n)
	espera.resize(n)
	img = Image.create_empty(tab.W, tab.H, false, Image.FORMAT_RGBA8)
	tex = ImageTexture.create_from_image(img)
	if _sh == null:
		_sh = Shader.new()
		_sh.code = CODIGO
	mat = ShaderMaterial.new()
	mat.shader = _sh
	mat.set_shader_parameter("mapa", tex)
	mat.set_shader_parameter("ruido", Art.tex("fx_ruido"))
	mat.set_shader_parameter("grade", Vector2(tab.W, tab.H))
	material = mat
	visible = false
	olhos = Node2D.new()
	add_child(olhos)
	olhos.draw.connect(_draw_olhos)


func _i(c: Vector2i) -> int:
	return c.y * int(tab.W) + c.x


## A casa só começa a mudar daqui a s segundos (a luz e a tinta se espalham).
func atraso(c: Vector2i, s: float) -> void:
	if tab.W > 0 and _i(c) < espera.size():
		espera[_i(c)] = s


## Conjunto feito no escuro: um clarão no centro.
func clarao(c: Vector2i) -> void:
	if esc.size() > 0 and esc[_i(c)] > 0.4:
		tab.fx.glow_flash(tab.wpos(c), Color(1.0, 0.72, 0.34, 0.8), tab.cell * 1.2, 0.35)
		tab.fx.sparkles(tab.wpos(c), Color("ffdf9a"), 4, tab.cell * 0.6, 0.6)
		if _som <= 0.0:
			_som = 0.25
			Sfx.play("fuse", 1.6, -9.0)


func _process(delta: float) -> void:
	_t += delta
	_som -= delta
	var tem_e: bool = tab.escuro > 0
	var tem_t: bool = not (tab.tinta as Dictionary).is_empty()
	var vivo := false
	var molhado := tem_t
	var apagando := 0
	for y in tab.H:
		for x in tab.W:
			var c := Vector2i(x, y)
			var i := _i(c)
			if espera[i] > 0.0:
				espera[i] -= delta
			else:
				var alvo_e := 0.0
				var alvo_t := 1.0 if tab.tinta.has(c) else 0.0
				if tem_e and _no_escuro(c):
					alvo_e = 1.0
				elif tem_e and int(tab.luz.get(c, 0)) == 1 and not _perto_de_tocha(c):
					# última jogada de luz: a chama falha
					alvo_e = 0.20 + 0.16 * sin(_t * 7.0 + x * 1.3 + y * 2.1) * sin(_t * 2.3 + x)
				if alvo_e < esc[i] - 0.3 and esc[i] > 0.75:
					quente[i] = 1.0
				if alvo_e > 0.9 and esc[i] < 0.5:
					apagando += 1
				esc[i] = move_toward(esc[i], alvo_e, delta * (4.6 if alvo_e < esc[i] else 1.25))
				tin[i] = move_toward(tin[i], alvo_t, delta * (5.0 if alvo_t > tin[i] else 2.6))
			quente[i] = maxf(0.0, quente[i] - delta * 1.5)
			molhado = molhado or tin[i] > 0.004
			vivo = vivo or esc[i] > 0.004 or tin[i] > 0.004 or quente[i] > 0.01
			img.set_pixel(x, y, Color(clampf(esc[i], 0, 1), clampf(tin[i], 0, 1), quente[i], 1.0))
	if apagando >= 3 and _apagou <= 0.0:
		_apagou = 2.0
		Sfx.play("whoosh", 0.45, -10.0)
	_apagou -= delta
	visible = vivo
	if not vivo:
		return
	tex.update(img)
	mat.set_shader_parameter("tem_escuro", 1.0 if tem_e else 0.0)
	mat.set_shader_parameter("tem_tinta", 1.0 if molhado else 0.0)
	mat.set_shader_parameter("tinta", Vector3(tab.tinta_cor.r, tab.tinta_cor.g, tab.tinta_cor.b))
	_olhar(delta)


func _perto_de_tocha(c: Vector2i) -> bool:
	for t in tab.casas_tocha():
		if tab.grid[t.x][t.y].acesa and tab._dist(t, c) <= 2.2:
			return true
	return false


func _no_escuro(c: Vector2i) -> bool:
	if tab.escuro == 1 and c.y < tab.H / 2 or tab.na_lanterna(c):
		return false
	return int(tab.luz.get(c, 0)) <= 0 and not _perto_de_tocha(c)


## De vez em quando, dois olhinhos espiam do breu e piscam.
func _olhar(delta: float) -> void:
	_prox -= delta
	if _par["t"] > 0.0:
		_par["t"] -= delta
		if esc[_i(_par["c"])] < 0.9:
			_par["t"] = 0.0
	elif _prox <= 0.0:
		_prox = randf_range(3.0, 6.5)
		var cand := []
		for y in tab.H:
			for x in tab.W:
				if esc[_i(Vector2i(x, y))] > 0.95:
					cand.append(Vector2i(x, y))
		if cand.size() > 6:
			_par = {"c": cand[randi() % cand.size()], "t": 2.2}
	olhos.queue_redraw()


func _draw_olhos() -> void:
	var r: float = _par["t"]
	if r <= 0.0:
		return
	var a := minf(1.0, r * 3.0) * minf(1.0, (2.2 - r) * 3.0)
	var p: Vector2 = tab.cpos(_par["c"])
	var pisca := 0.12 if fmod(r, 1.1) < 0.13 else 1.0
	for q in [-1.0, 1.0]:
		olhos.draw_set_transform(p + Vector2(q * tab.cell * 0.15, 0), q * 0.12, Vector2(1.0, 1.25 * pisca))
		olhos.draw_circle(Vector2.ZERO, tab.cell * 0.085, Color(1.0, 0.86, 0.35, 0.85 * a))
		olhos.draw_circle(Vector2(sin(_t * 1.1) * 3.0, 0), tab.cell * 0.035, Color(0.05, 0.04, 0.1, a))
	olhos.draw_set_transform(Vector2.ZERO)
