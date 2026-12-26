extends Node2D
## Efeitos: partículas com textura (cacos, fumaça, penas, faíscas), fitas de luz, flechas e números.
## Tudo sai de um atlas (art/fx_atlas.png) e de um shader que mistura desenho normal e brilho no
## mesmo lote, então centenas de partículas custam 1 chamada de desenho. As fitas custam outra.
## Regras de direção: cada efeito herda a força de quem bateu; trinca é discreta, especial é grande.

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const REG := {
	"anel": Rect2(0, 0, 256, 256), "raio": Rect2(256, 0, 128, 256),
	"fumaca1": Rect2(384, 0, 128, 128), "fumaca2": Rect2(512, 0, 128, 128), "fumaca3": Rect2(640, 0, 128, 128), "fumaca4": Rect2(768, 0, 128, 128),
	"caco1": Rect2(384, 128, 128, 128), "caco2": Rect2(512, 128, 128, 128), "caco3": Rect2(640, 128, 128, 128), "caco4": Rect2(768, 128, 128, 128),
	"estrela": Rect2(896, 0, 128, 128), "nucleo": Rect2(896, 128, 128, 128),
	"folha1": Rect2(0, 256, 128, 128), "folha2": Rect2(128, 256, 128, 128), "pena1": Rect2(256, 256, 128, 128), "pena2": Rect2(384, 256, 128, 128),
	"poeira": Rect2(512, 256, 128, 128), "respingo": Rect2(640, 256, 128, 128), "faisca": Rect2(768, 256, 128, 32),
	"flecha": Rect2(0, 400, 512, 96), "flecha_pena": Rect2(512, 400, 170, 96),
	# 0.14: elementos, lobo, conjuntos e a luta final
	"asa": Rect2(0, 512, 256, 256), "lobo": Rect2(256, 512, 256, 256), "garra": Rect2(512, 512, 256, 256), "selo": Rect2(768, 512, 256, 256),
	"brasa": Rect2(0, 768, 128, 128), "chama1": Rect2(128, 768, 128, 128), "chama2": Rect2(256, 768, 128, 128), "chama3": Rect2(384, 768, 128, 128), "chama4": Rect2(512, 768, 128, 128),
	"orbe": Rect2(640, 768, 128, 128), "floco": Rect2(768, 768, 128, 128), "gota": Rect2(896, 768, 128, 128),
	"lasca": Rect2(0, 896, 256, 128), "dentes": Rect2(256, 896, 256, 128), "pata": Rect2(512, 896, 128, 128), "casa": Rect2(640, 896, 128, 128), "risco": Rect2(768, 896, 256, 64),
}
const MAX := 760
## Cor com alfa negativo = soma (brilho); positivo = mistura normal. O sumiço é por erosão da borda.
const LOTE := "shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
varying float soma;
varying vec4 cor;
void vertex() {
	soma = step(COLOR.a, 0.0);
	cor = vec4(COLOR.rgb, abs(COLOR.a));
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float e = 1.0 - clamp(cor.a, 0.0, 1.0);
	float a = max(t.a - e, 0.0) / max(1.0 - e, 0.05) * smoothstep(0.0, 0.55, cor.a);
	COLOR = vec4(t.rgb * cor.rgb * a, a * (1.0 - step(0.5, soma)));
}"

## Onda que entorta a imagem por baixo (um golpe grande por vez).
const ONDA := "shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float k = 0.0;
uniform float forca = 0.045;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float e = 1.0 - pow(clamp(1.0 - k, 0.0001, 1.0), 2.6);
	float d = (r - mix(0.05, 0.86, e)) / mix(0.10, 0.26, e);
	float onda = exp(-d * d * 3.0) * (1.0 - k);
	vec2 dir = r > 0.001 ? p / r : vec2(0.0);
	vec2 desl = dir * onda * forca * vec2(1.0, SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x);
	vec3 c = textureLod(tela, SCREEN_UV - desl, 0.0).rgb;
	COLOR = vec4(c * (1.0 + onda * 0.35), 1.0 - smoothstep(0.92, 1.0, r));
}"

static var _sh: Shader
static var _sh_onda: Shader
var _onda: ColorRect


class P:
	var reg: Rect2
	var pos: Vector2
	var vel: Vector2
	var t := 0.0
	var vida := 1.0
	var tam := 20.0            # meia-largura
	var asp := 1.0
	var t0 := 1.0              # escala ao nascer
	var t1 := 1.0              # escala ao morrer
	var pico := 0.12
	var rot := 0.0
	var giro := 0.0
	var arr := 0.0             # arrasto (1/s)
	var grav := 0.0
	var c0 := Color.WHITE
	var c1 := Color.WHITE
	var some := 0.4            # fração final em que apaga
	var soma := false
	var estica := 0.0          # alinha com a velocidade
	var vira := 0.0            # vira no ar como folha
	var fase := 0.0
	var conv := false          # converge de `de` até `ate`
	var de := Vector2.ZERO
	var ate := Vector2.ZERO


## Fita de luz: segue um projétil (preso) ou nasce pronta (raio).
class Fita:
	var pts := PackedVector2Array()
	var ts := PackedFloat32Array()
	var cor := Color.WHITE
	var larg := 16.0
	var vida := 0.22
	var preso := true
	var inteira := false      # mesma largura da base à ponta (raios)

	func ponto(p: Vector2) -> void:
		if pts.is_empty() or pts[-1].distance_squared_to(p) > 30.0:
			pts.append(p)
			ts.append(0.0)


var parts: Array[P] = []
var orbs: Array = []
var jatos: Array = []
var texts: Array = []
var fitas: Array[Fita] = []
var lancas: Array = []         # rasgos retos (especial de linha)
var miras: Array = []
var desenhos: Array[Callable] = []   # quem desenha figuras próprias dentro do lote (detona, brilhos, cena100): recebe este nó
var lote: Node2D
var luz: Node2D
var text_layer: Node2D
var atlas: Texture2D
var fita_tex: Texture2D


func _ready() -> void:
	atlas = Art.tex("fx_atlas")
	fita_tex = Art.tex("fx_rastro")
	luz = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	luz.material = m
	add_child(luz)
	lote = Node2D.new()
	lote.material = material_lote()
	add_child(lote)
	text_layer = Node2D.new()
	add_child(text_layer)
	luz.draw.connect(_draw_luz)
	lote.draw.connect(_draw_lote)
	text_layer.draw.connect(_draw_text)


## Par de asas a partir das costas em c. m = meia largura do desenho; a raiz da asa fica em (18, 226) de 256.
static func asas(ci: CanvasItem, c: Vector2, m: float, gira: float, cor: Color, halo: Color) -> void:
	if m < 2.0:
		return
	var tex := Art.tex("fx_atlas")
	var raiz := Vector2(18.0 / 128.0 - 1.0, 226.0 / 128.0 - 1.0) * m
	var rect := Rect2(-raiz - Vector2(m, m), Vector2(m, m) * 2.0)
	for lado in [1.0, -1.0]:
		ci.draw_set_transform(c, gira * lado, Vector2(lado, 1.0))
		ci.draw_texture_rect_region(tex, rect.grow(m * 0.055), REG["asa"], halo)
		ci.draw_texture_rect_region(tex, rect, REG["asa"], cor)
	ci.draw_set_transform(Vector2.ZERO)


func q() -> float:
	return GameData.fx_mult()


## O material do lote, para outro nó desenhar o mesmo atlas em outra camada (atrás do inimigo, no céu...).
static func material_lote() -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = LOTE
	var sm := ShaderMaterial.new()
	sm.shader = _sh
	return sm


## Uma figura do atlas num nó qualquer com o material do lote. Alfa negativo = soma (brilho).
static func figura(ci: CanvasItem, nome: String, pos: Vector2, ang: float, hx: float, hy: float, cor: Color) -> void:
	ci.draw_set_transform(pos, ang, Vector2.ONE)
	ci.draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(-hx, -hy, hx * 2.0, hy * 2.0), REG[nome], cor)


func _n(n: float) -> int:
	return maxi(1, int(round(n * q())))


func _nova(nome: String, pos: Vector2, vel: Vector2, vida: float, tam: float, cor: Color) -> P:
	var p := P.new()
	p.reg = REG[nome]
	p.asp = p.reg.size.y / p.reg.size.x
	p.pos = pos
	p.vel = vel
	p.vida = vida
	p.tam = tam
	p.c0 = cor
	p.c1 = cor
	p.fase = randf() * TAU
	if parts.size() < MAX:
		parts.append(p)
	return p


## Partícula sob medida: `op` troca qualquer campo de P (giro, grav, arr, t0, t1, pico, some, soma, rot, t...).
func solta(nome: String, pos: Vector2, vel: Vector2, vida: float, tam: float, cor: Color, op := {}) -> P:
	var p := _nova(nome, pos, vel, vida, tam, cor)
	for k in op:
		p.set(k, op[k])
	return p


static func _ang(dir: Vector2, spread: float) -> float:
	return dir.angle() + randf_range(-spread, spread) if dir.length() > 0.01 else randf() * TAU


# ---------------- peças e golpes ----------------

## Peça que quebra: poucos cacos grandes que giram, um brilho curto e pó. `emp` = de onde veio a força.
func quebra(pos: Vector2, cor: Color, emp := Vector2.ZERO, forca := 1.0) -> void:
	var n := _n(5 + 2.5 * forca)
	for i in n:
		var a := (TAU * i / n) + randf_range(-0.5, 0.5)
		var rap := randf()
		var v := Vector2.from_angle(a) * lerpf(130, 560, rap * rap) * forca + emp * randf_range(0.3, 1.0) + Vector2(0, -170)
		var p := _nova("caco%d" % (randi() % 4 + 1), pos + Vector2.from_angle(a) * 14.0, v, randf_range(0.42, 0.75), lerpf(31, 13, rap) * randf_range(0.8, 1.2), cor.lightened(randf_range(0.0, 0.3)))
		p.rot = randf() * TAU
		p.giro = randf_range(6, 16) * (1.0 if randf() < 0.5 else -1.0)
		p.arr = 1.3
		p.grav = 1900.0
		p.t1 = 0.55
		p.some = 0.25
	var f := _nova("nucleo", pos, Vector2.ZERO, 0.13, 74.0 * minf(forca, 1.4), cor.lightened(0.5))
	f.soma = true
	f.t0 = 0.7
	f.some = 0.8
	var po := _nova("poeira", pos, emp * 0.15, 0.34, 46.0, Color(cor.lightened(0.5), 0.9))
	po.rot = randf() * TAU
	po.t0 = 0.4
	po.t1 = 1.5
	po.pico = 0.5
	po.soma = true


## Explosão: cacos, faíscas e fumaça da cor quente, tudo saindo do centro.
func burst(pos: Vector2, color: Color, n := 14.0, speed := 280.0, size := 11.0, life := 0.6) -> void:
	shards(pos, color, n * 0.35, speed * 1.1, size, life)
	sparks(pos, color.lightened(0.4), n * 0.5, speed * 1.9, life * 0.6)
	for i in _n(n * 0.12):
		var p := _nova("poeira", pos, Vector2.ZERO, life * randf_range(0.6, 0.9), size * randf_range(6.0, 9.0), color.lightened(0.35))
		p.rot = randf() * TAU
		p.t0 = 0.3
		p.t1 = 1.4
		p.pico = 0.5
		p.soma = true


## Estilhaços com faces, espalhados num cone (dir zero = em volta).
func shards(pos: Vector2, color: Color, n := 8.0, speed := 320.0, size := 9.0, life := 0.55, dir := Vector2.ZERO, spread := PI) -> void:
	for i in _n(n):
		var k := randf()
		var v := Vector2.from_angle(_ang(dir, spread)) * speed * lerpf(0.35, 1.5, k * k) + Vector2(0, -120)
		var p := _nova("caco%d" % (randi() % 4 + 1), pos, v, life * randf_range(0.8, 1.35), size * lerpf(2.3, 1.1, k) * randf_range(0.8, 1.2), color.lightened(randf_range(0.0, 0.3)))
		p.rot = randf() * TAU
		p.giro = randf_range(6, 16) * (1.0 if randf() < 0.5 else -1.0)
		p.arr = 1.4
		p.grav = 1700.0
		p.t1 = 0.5
		p.some = 0.25


func sparks(pos: Vector2, color: Color, n := 8.0, speed := 520.0, life := 0.3, dir := Vector2.ZERO, spread := PI) -> void:
	for i in _n(n):
		var k := randf()
		var p := _nova("faisca", pos, Vector2.from_angle(_ang(dir, spread)) * speed * lerpf(0.45, 1.6, k * k), life * randf_range(0.6, 1.3), randf_range(16, 34), Color(1, 0.98, 0.9))
		p.c1 = color
		p.estica = 0.0011
		p.arr = 5.5
		p.grav = 700.0
		p.soma = true
		p.some = 0.6


## Penas (ou folhas) que caem virando no ar.
func feathers(pos: Vector2, color: Color, n := 5.0, speed := 220.0, size := 12.0, life := 1.2, nome := "pena") -> void:
	for i in _n(n):
		var v := Vector2.from_angle(-PI / 2 + randf_range(-1.35, 1.35)) * speed * randf_range(0.5, 1.9)
		var p := _nova("%s%d" % [nome, randi() % 2 + 1], pos, v, life * randf_range(0.9, 1.5), size * randf_range(1.5, 2.4), color.lightened(randf_range(0.0, 0.2)))
		p.rot = randf() * TAU
		p.giro = randf_range(-2.5, 2.5)
		p.arr = 3.4
		p.grav = 520.0
		p.vira = randf_range(5.0, 9.0)
		p.some = 0.3


## Fumaça baixa que rola para os lados e se desfaz em fiapos.
func dust(pos: Vector2, n := 6.0, spread := 60.0, size := 26.0, life := 0.7, color := Color(0.92, 0.86, 0.74, 0.55), up := 60.0) -> void:
	for i in _n(minf(n, 14.0) * 0.8):
		var a := randf() * TAU
		var p := _nova("fumaca%d" % (randi() % 4 + 1), pos + Vector2(randf_range(-spread, spread) * 0.45, 0), Vector2(cos(a) * spread * 4.0, -absf(sin(a)) * up * 1.5), life * randf_range(0.8, 1.35), size * randf_range(0.9, 1.7), Color(color, minf(1.0, color.a * 1.5)))
		p.rot = randf() * TAU
		p.giro = randf_range(-1.1, 1.1)
		p.arr = 4.2
		p.grav = -40.0
		p.t0 = 0.35
		p.t1 = 1.45
		p.pico = 0.45
		p.some = 0.7


func sparkles(pos: Vector2, color: Color, n := 8.0, radius := 30.0, life := 0.7) -> void:
	for i in _n(n * 0.75):
		var p := _nova("estrela", pos + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radius, Vector2(0, randf_range(-60, -10)), life * randf_range(0.45, 0.95), randf_range(16, 40), color)
		p.t = -randf() * 0.25
		p.t0 = 0.0
		p.t1 = 0.0
		p.pico = 0.3
		p.giro = randf_range(-0.7, 0.7)
		p.soma = true


## Faíscas que são puxadas até `pos` (carga de um golpe).
func converge(pos: Vector2, color: Color, n := 16.0, radius := 180.0, life := 0.45, _size := 7.0) -> void:
	for i in _n(n):
		var off := Vector2.from_angle(randf() * TAU) * radius * randf_range(0.55, 1.15)
		var p := _nova("faisca", pos + off, Vector2.ZERO, life * randf_range(0.7, 1.0), randf_range(16, 30), color.lightened(0.3))
		p.t = -randf() * life * 0.4
		p.conv = true
		p.de = pos + off
		p.ate = pos
		p.soma = true
		p.t0 = 0.3
		p.pico = 0.5
		p.some = 0.12


## Anel pincelado. Reserve para golpe grande: um por evento.
func ring(pos: Vector2, color: Color, r1 := 90.0, _width := 10.0, life := 0.4, r0 := 8.0, achata := 1.0) -> void:
	var fecha := r0 > r1
	var p := _nova("anel", pos, Vector2.ZERO, life, maxf(r0, r1) * 1.33, color)
	p.asp = achata
	if achata > 0.95:
		p.rot = randf() * TAU
		p.giro = randf_range(-1.2, 1.2)
	p.soma = true
	if fecha:
		p.t0 = 1.0
		p.t1 = r1 / r0
		p.pico = 0.01
		p.some = 0.3
	else:
		p.t0 = clampf(r0 / r1, 0.16, 0.8)
		p.pico = 0.9
		p.some = 0.85


func onda(pos: Vector2, raio: float, vida := 0.38) -> void:
	if q() < 0.9 or not GameData.settings.flashes or is_instance_valid(_onda):
		return
	if _sh_onda == null:
		_sh_onda = Shader.new()
		_sh_onda.code = ONDA
	_onda = ColorRect.new()
	_onda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_onda.size = Vector2(raio, raio) * 2.0
	_onda.position = pos - Vector2(raio, raio)
	var m := ShaderMaterial.new()
	m.shader = _sh_onda
	_onda.material = m
	add_child(_onda)
	move_child(_onda, 0)
	var tw := _onda.create_tween()
	tw.tween_method(func(v): m.set_shader_parameter("k", v), 0.0, 1.0, vida)
	tw.tween_callback(_onda.queue_free)


func glow_flash(pos: Vector2, color: Color, size := 80.0, life := 0.25) -> void:
	var p := _nova("nucleo", pos, Vector2.ZERO, life, size * 1.5, color)
	p.soma = true
	p.t0 = 0.55
	p.t1 = 1.15
	p.pico = 0.25
	p.some = 0.75


# ---------------- fitas e raios ----------------

## Rasgo de luz que corre de `o` até as duas pontas e se apaga de dentro para fora.
func lance(o: Vector2, a: Vector2, b: Vector2, color: Color, width := 60.0, life := 0.42) -> void:
	for fim in [a, b]:
		if o.distance_to(fim) > 4.0:
			lancas.append({"a": o, "b": fim, "t": 0.0, "life": life, "w": width, "color": color})


func beam(a: Vector2, b: Vector2, color: Color, width := 34.0, life := 0.35) -> void:
	lance((a + b) * 0.5, a, b, color, width * 1.6, life)


func streak(a: Vector2, b: Vector2, color: Color, width := 10.0, life := 0.2) -> void:
	lancas.append({"a": a, "b": b, "t": 0.0, "life": life, "w": width * 1.4, "color": color})


func aim_line(a: Vector2, b: Vector2, color: Color, life := 0.5) -> void:
	miras.append({"a": a, "b": b, "t": 0.0, "life": life, "color": color})


func bolt(a: Vector2, b: Vector2, color: Color, life := 0.3, jag := 22.0) -> void:
	var perp := (b - a).normalized().orthogonal()
	for camada in 2:
		var f := Fita.new()
		f.preso = false
		f.vida = life * (1.0 - 0.3 * camada)
		f.larg = 34.0 - 20.0 * camada
		f.cor = color if camada == 0 else Color(1, 1, 1, color.a)
		for i in 9:
			var k := i / 8.0
			var j := 0.0 if i == 0 or i == 8 else randf_range(-1.0, 1.0) * jag * sin(k * PI)
			f.pts.append(a.lerp(b, k) + perp * j)
			f.ts.append(-0.01 * i * life)
		fitas.append(f)


## Raio grosso com galhos: tronco em três camadas e ramos que saem dele para baixo.
func trovao(a: Vector2, b: Vector2, cor: Color, larg := 60.0, vida := 0.34, galhos := 5, jag := 46.0) -> void:
	var eixo := b - a
	var perp := eixo.normalized().orthogonal()
	var n := 11
	var tronco := PackedVector2Array()
	var j := 0.0
	for i in n + 1:
		var k := float(i) / n
		j = clampf(j + randf_range(-1.0, 1.0) * 0.9, -1.0, 1.0)
		tronco.append(a.lerp(b, k) + perp * j * jag * minf(1.0, k * 4.0) * (1.0 - pow(k, 6.0)))
	for camada in 3:
		_fita_pronta(tronco, [Color(cor, 0.55), cor, Color.WHITE][camada], larg * [1.9, 1.0, 0.42][camada], vida * [0.8, 1.0, 0.85][camada])
	for g in _n(galhos):
		var i0 := randi_range(2, n - 2)
		var lado := 1.0 if randf() < 0.5 else -1.0
		var d := eixo.normalized().rotated(lado * randf_range(0.45, 0.95))
		var p := tronco[i0]
		var pts := PackedVector2Array([p])
		var passo := eixo.length() * randf_range(0.035, 0.065)
		for k in randi_range(4, 7):
			p += d.rotated(randf_range(-0.6, 0.6)) * passo
			pts.append(p)
		_fita_pronta(pts, cor, larg * 0.42, vida * 0.7)
		_fita_pronta(pts, Color.WHITE, larg * 0.16, vida * 0.6)


func _fita_pronta(pts: PackedVector2Array, cor: Color, larg: float, vida: float) -> Fita:
	var f := Fita.new()
	f.preso = false
	f.vida = vida
	f.larg = larg
	f.cor = cor
	f.pts = pts
	f.ts.resize(pts.size())
	f.inteira = true
	fitas.append(f)
	return f


# ---------------- textos ----------------

## Texto flutuante: cada letra entra com a sua mola. Devolve o dicionário para quem quiser atualizar
## (números que somam). glowc: brilho atrás; rot: inclinação.
func text(pos: Vector2, txt: String, color: Color, size := 40, life := 0.95, vel := Vector2(0, -70), pop := 1.0, rot := 0.0, glowc := Color(0, 0, 0, 0)) -> Dictionary:
	size = int(size * 1.12 + 5.0)
	txt = tr(txt)
	var tw := UiKit.bold_font().get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if tw > 830.0:
		size = int(size * 830.0 / tw)
		tw = 830.0
	pos.x = clampf(pos.x, 30.0 + tw * 0.5, 870.0 - tw * 0.5)
	var p := {"pos": pos, "vel": vel, "t": 0.0, "life": life, "txt": txt, "sz": size, "color": color, "pop": pop, "rot": rot, "glowc": glowc, "pt": 0.0, "novo": true}
	if texts.size() > 40:
		texts[0]["gone"] = true
		texts.pop_front()
	texts.append(p)
	return p


## Reanima um texto já existente (contador que cresce): peteleco, não recria.
func retext(p: Dictionary, txt: String, pop := 0.5, extend := 0.5) -> void:
	p["txt"] = txt
	if float(p["t"]) > 0.16:
		p["pt"] = 0.0
		p["novo"] = false
	p["pop"] = pop
	p["life"] = maxf(float(p["life"]), float(p["t"]) + extend)


func text_alive(p: Dictionary) -> bool:
	return not p.is_empty() and not p.has("gone") and float(p["t"]) < float(p["life"]) * 0.7


# ---------------- projéteis ----------------

## Projétil que viaja em arco até o alvo e chama cb ao chegar.
## style: 0 = bola de luz, 1 = flecha, 2 = flecha gigante (Disparo Certeiro), 3 = flecha caindo (chuva), 4 = gota d'água, 5 = brasa
func orb(from: Vector2, to: Vector2, color: Color, delay: float, dur: float, cb: Callable, style := 0, size := 12.0, arc := -1.0) -> void:
	var mid := (from + to) * 0.5
	var perp := (to - from).normalized().orthogonal()
	if arc < 0.0:
		arc = randf_range(-1.0, 1.0) * minf(220.0, from.distance_to(to) * 0.35)
	var ctrl := mid + perp * arc + Vector2(0, -minf(160.0, from.distance_to(to) * 0.25))
	if style == 3:
		ctrl = mid
	var f := Fita.new()
	f.cor = Color(color, 0.9)
	f.larg = size * [2.4, 2.2, 7.0, 2.2, 1.6, 2.6][style]
	f.vida = [0.20, 0.15, 0.30, 0.14, 0.16, 0.22][style]
	fitas.append(f)
	orbs.append({"from": from, "ctrl": ctrl, "to": to, "t": -delay, "dur": dur, "color": color, "cb": cb, "style": style, "sz": size, "pos": from, "prev": from, "emit": 0.0, "fita": f})


## Jato de tinta ou lama: uma bola escura que voa em arco e pinga pelo caminho.
func jato(de: Vector2, ate: Vector2, cor: Color, espera: float, dur: float, tam: float) -> void:
	var n := 6
	var alto := Vector2(0, -170.0 - randf() * 60.0)
	for i in n:
		# a trilha é a mesma bola, menor e atrasada
		var g := {"de": de, "ate": ate, "alto": alto, "cor": cor, "t": -espera - i * 0.022, "dur": dur, "tam": tam * (1.0 - i * 0.12)}
		jatos.append(g)


## Respingos que saem do centro, grudam e escorrem. cai = só pingos descendo.
func respingo(pos: Vector2, cor: Color, n := 8.0, raio := 60.0, cai := false) -> void:
	for i in _n(n):
		var d := Vector2.from_angle(randf_range(0.2, PI - 0.2) if cai else randf() * TAU)
		var p := _nova("respingo" if randf() < 0.45 else "nucleo", pos + d * raio * randf_range(0.2, 0.6), d * raio * randf_range(1.2, 3.4), randf_range(0.45, 0.85), randf_range(7, 17), cor)
		p.arr = 5.0
		p.grav = 520.0 if cai else 260.0
		p.rot = d.angle()
		p.t0 = 0.5
		p.t1 = 0.35


func clear_all() -> void:
	for p in texts:
		p["gone"] = true
	texts.clear()
	parts.clear()
	orbs.clear()
	jatos.clear()
	fitas.clear()
	lancas.clear()
	miras.clear()


# ---------------- simulação ----------------

func _process(delta: float) -> void:
	# na parada de impacto o mundo quase congela, mas a faísca do golpe continua viva
	var dt := delta
	var rel := Engine.time_scale / maxf(0.00001, GameData.base_time_scale)
	if rel < 0.2:
		dt = delta / rel * 0.35
	var i := parts.size() - 1
	while i >= 0:
		var p := parts[i]
		p.t += dt
		if p.t >= p.vida:
			parts[i] = parts[parts.size() - 1]
			parts.pop_back()
		elif p.t > 0.0:
			if p.conv:
				var f := p.t / p.vida
				p.pos = p.de.lerp(p.ate, f * f * f)
			else:
				if p.arr > 0.0:
					p.vel *= exp(-p.arr * dt)
				p.vel.y += p.grav * dt
				if p.vira > 0.0:
					p.vel.x += cos(p.t * p.vira + p.fase) * 340.0 * dt
				p.pos += p.vel * dt
				p.rot += p.giro * dt
		i -= 1
	for lista in [lancas, miras]:
		for k in range(lista.size() - 1, -1, -1):
			lista[k]["t"] += dt
			if lista[k]["t"] >= lista[k]["life"]:
				lista.remove_at(k)
	for k in range(texts.size() - 1, -1, -1):
		var p: Dictionary = texts[k]
		p["t"] += delta
		p["pt"] += delta
		p["vel"] *= maxf(0.0, 1.0 - 2.2 * delta)
		p["pos"] += p["vel"] * delta
		if p["t"] >= p["life"]:
			p["gone"] = true
			texts.remove_at(k)
	_voa(delta)
	for k in range(fitas.size() - 1, -1, -1):
		var f := fitas[k]
		var fora := 0
		for j in f.ts.size():
			f.ts[j] += dt
			if f.ts[j] > f.vida:
				fora = j + 1
		if fora > 0:
			f.pts = f.pts.slice(fora)
			f.ts = f.ts.slice(fora)
		if not f.preso and f.pts.size() < 2:
			fitas.remove_at(k)
	luz.queue_redraw()
	lote.queue_redraw()
	text_layer.queue_redraw()


func _voa(delta: float) -> void:
	for i in range(jatos.size() - 1, -1, -1):
		jatos[i]["t"] += delta
		if jatos[i]["t"] > jatos[i]["dur"]:
			jatos.remove_at(i)
	var j := orbs.size() - 1
	while j >= 0:
		var o: Dictionary = orbs[j]
		o.t += delta
		if o.t >= 0.0:
			var f := clampf(o.t / o.dur, 0.0, 1.0)
			# sai rápida da corda e ganha peso no fim; a chuva só acelera
			var e := f * (0.72 + 0.28 * f)
			if o.style == 3:
				e = f * f
			elif o.style == 0 or o.style >= 4:
				e = f * f * (1.6 - 0.6 * f)
			var a: Vector2 = o.from
			var c: Vector2 = o.ctrl
			var b: Vector2 = o.to
			o.prev = o.pos
			o.pos = a * (1 - e) * (1 - e) + c * 2.0 * (1 - e) * e + b * e * e
			(o.fita as Fita).ponto(o.pos)
			o.emit += delta
			var rate: float = [0.05, 0.06, 0.016, 0.07, 0.08, 0.04][o.style] / q()
			while o.emit > rate:
				o.emit -= rate
				var p := _nova("estrela" if randf() < 0.4 else "faisca", o.pos + Vector2(randf_range(-8, 8), randf_range(-8, 8)) * (2.0 if o.style == 2 else 1.0), Vector2(randf_range(-50, 50), randf_range(-70, 20)), 0.3, randf_range(9, 16) * (1.6 if o.style == 2 else 1.0), (o.color as Color).lightened(0.4))
				p.soma = true
				p.t1 = 0.0
				p.rot = randf() * TAU
			if f >= 1.0:
				(o.fita as Fita).preso = false
				orbs[j] = orbs[orbs.size() - 1]
				orbs.pop_back()
				var cb: Callable = o.cb
				if cb.is_valid():
					cb.call()
		j -= 1


# ---------------- desenho ----------------

func quad(nome: String, pos: Vector2, ang: float, hx: float, hy: float, cor: Color) -> void:
	_quad(nome, pos, ang, hx, hy, cor)


func _quad(nome: String, pos: Vector2, ang: float, hx: float, hy: float, cor: Color) -> void:
	lote.draw_set_transform(pos, ang, Vector2.ONE)
	lote.draw_texture_rect_region(atlas, Rect2(-hx, -hy, hx * 2.0, hy * 2.0), REG[nome], cor)


func _draw_lote() -> void:
	for d in desenhos:
		d.call(self)
	for p in parts:
		if p.t < 0.0:
			continue
		var k := p.t / p.vida
		var s: float
		if k < p.pico:
			var u := 1.0 - k / p.pico
			s = lerpf(p.t0, 1.0, 1.0 - u * u * u)
		else:
			s = lerpf(1.0, p.t1, (k - p.pico) / (1.0 - p.pico))
		var c := p.c0.lerp(p.c1, k)
		if k > 1.0 - p.some:
			var f := (1.0 - k) / p.some
			c.a *= f * f * (3.0 - 2.0 * f)
		if c.a < 0.004 or s < 0.01:
			continue
		if p.soma:
			c.a = -c.a
		var hx := p.tam * s
		var hy := hx * p.asp
		var ang := p.rot
		if p.conv:
			ang = (p.ate - p.de).angle()
			hx *= 0.6 + k * 1.4
		elif p.estica > 0.0:
			ang = p.vel.angle()
			hx *= 0.35 + p.vel.length() * p.estica
		if p.vira > 0.0:
			hy *= 0.25 + 0.75 * absf(sin(p.t * p.vira * 0.8 + p.fase))
		lote.draw_set_transform(p.pos, ang, Vector2.ONE)
		lote.draw_texture_rect_region(atlas, Rect2(-hx, -hy, hx * 2.0, hy * 2.0), p.reg, c)
	for g in jatos:
		if g["t"] < 0.0:
			continue
		var u: float = clampf(g["t"] / g["dur"], 0.0, 1.0)
		var pj: Vector2 = (g["de"] as Vector2).lerp(g["ate"], u) + (g["alto"] as Vector2) * 4.0 * u * (1.0 - u)
		var sj: float = g["tam"]
		_quad("nucleo", pj, 0.0, sj * 2.0, sj * 2.0, g["cor"])
		_quad("nucleo", pj, 0.0, sj * 1.5, sj * 1.5, g["cor"])
	for m in miras:
		_draw_mira(m)
	for o in orbs:
		if o.t < 0.0:
			continue
		var col: Color = o.color
		if o.style == 0:
			var s: float = o.sz * 3.0
			_quad("nucleo", o.pos, 0.0, s, s, Color(col, -0.95))
			_quad("nucleo", o.pos, 0.0, s * 0.5, s * 0.5, Color(1, 1, 1, -0.95))
			continue
		if o.style == 5:
			_quad("nucleo", o.pos, 0.0, o.sz * 3.4, o.sz * 3.4, Color(1, 0.5, 0.12, -0.9))
			_quad("brasa", o.pos, o.t * 9.0, o.sz * 1.7, o.sz * 1.7, Color(1.3, 1.2, 1.1))
			continue
		var dir: Vector2 = o.pos - o.prev
		var ang := dir.angle() if dir.length() > 0.01 else ((o.to - o.from) as Vector2).angle()
		if o.style == 4:
			_quad("nucleo", o.pos, 0.0, o.sz * 3.0, o.sz * 3.0, Color(0.45, 0.8, 1.0, -0.6))
			_quad("gota", o.pos, ang, o.sz * 2.3, o.sz * 2.3, Color.WHITE)
			continue
		var hx: float = 40.0 * [1.0, 1.0, 2.7, 1.25][o.style]
		if o.style == 2:
			_quad("nucleo", o.pos, 0.0, 150, 150, Color(col, -0.8))
		# a ponta da flecha fica na posição do projétil
		var centro: Vector2 = o.pos - Vector2.from_angle(ang) * hx * 0.7
		_quad("flecha", centro, ang, hx, hx * 96.0 / 512.0, Color.WHITE)
		_quad("flecha_pena", centro - Vector2.from_angle(ang) * hx * (1.0 - 170.0 / 512.0), ang, hx * 170.0 / 512.0, hx * 96.0 / 512.0, col.lightened(0.25))
	lote.draw_set_transform(Vector2.ZERO)


## Mira: riscos que correm até o alvo e um anel que fecha em cima dele.
func _draw_mira(m: Dictionary) -> void:
	var a: Vector2 = m["a"]
	var b: Vector2 = m["b"]
	var f: float = m["t"] / m["life"]
	var al := minf(1.0, f * 5.0) * minf(1.0, (1.0 - f) * 4.0)
	var c := Color(m["color"], -al)
	var dl := a.distance_to(b)
	var d := (b - a) / maxf(1.0, dl)
	var x := fmod(m["t"] * 420.0, 58.0)
	while x < dl - 40.0:
		_quad("faisca", a + d * x, d.angle(), 24, 7, Color(c, c.a * smoothstep(0.0, 90.0, x)))
		x += 58.0
	var r := lerpf(110.0, 56.0, 1.0 - pow(1.0 - f, 3.0))
	_quad("anel", b, m["t"] * 2.4, r, r, c)
	for i in 4:
		var u := Vector2.from_angle(TAU * i / 4.0 + m["t"] * 1.2)
		_quad("faisca", b + u * r * 1.05, u.angle() + PI, 20, 6, c)


func _draw_luz() -> void:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	for r in fitas:
		var n := r.pts.size()
		if n < 2:
			continue
		var b := v.size()
		for i in n:
			var a := r.pts[maxi(i - 1, 0)]
			var c := r.pts[mini(i + 1, n - 1)]
			var nn := (c - a).normalized().orthogonal()
			var f := float(i) / (n - 1)
			var idade := clampf(1.0 - r.ts[i] / r.vida, 0.0, 1.0)
			var w := r.larg * 0.5 * (0.35 + 0.65 * idade) * (lerpf(1.0, 0.45, f) if r.inteira else pow(f if r.preso or r.ts[0] > 0.0 else 1.0, 0.7))
			v.append(r.pts[i] + nn * w)
			v.append(r.pts[i] - nn * w)
			uv.append(Vector2(f, 0.0))
			uv.append(Vector2(f, 1.0))
			var col := r.cor.lerp(Color(1, 1, 1, r.cor.a), f * f * 0.65)
			col.a *= (1.0 if r.inteira else sqrt(f)) * idade
			cs.append(col)
			cs.append(col)
			if i > 0:
				var k := b + i * 2
				ix.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	for l in lancas:
		var k: float = l["t"] / l["life"]
		var ponta := 1.0 - pow(1.0 - minf(1.0, k / 0.42), 2.2)
		var cauda := smoothstep(0.30, 1.0, k)
		var a: Vector2 = l["a"]
		var d: Vector2 = l["b"] - a
		var nn := d.normalized().orthogonal()
		for camada in 2:
			var b := v.size()
			for i in 11:
				var f := i / 10.0
				var u := lerpf(cauda, ponta, f)
				# gordo atrás da ponta, afinando para a cauda
				var perfil := pow(f, 0.55) * (1.0 - pow(f, 9.0) * 0.85)
				var w: float = l["w"] * 0.5 * perfil * (1.0 - 0.55 * k) * (1.0 if camada == 0 else 0.42)
				var p := a + d * u
				v.append(p + nn * w)
				v.append(p - nn * w)
				uv.append(Vector2(f, 0.0))
				uv.append(Vector2(f, 1.0))
				var col: Color = l["color"] if camada == 0 else Color(1, 1, 0.94, l["color"].a)
				col.a *= (0.25 + 0.75 * f) * (1.0 - k * k)
				cs.append(col)
				cs.append(col)
				if i > 0:
					var q0 := b + i * 2
					ix.append_array([q0 - 2, q0 - 1, q0, q0 - 1, q0 + 1, q0])
	if ix.size() >= 3:
		RenderingServer.canvas_item_add_triangle_array(luz.get_canvas_item(), ix, v, cs, uv, PackedInt32Array(), PackedFloat32Array(), fita_tex.get_rid())
	# halo atrás de textos especiais
	var g := Art.tex("fx_atlas")
	for p in texts:
		var gc: Color = p["glowc"]
		if gc.a > 0.01:
			var a := 1.0 - smoothstep(0.65, 1.0, p["t"] / p["life"])
			var s: float = float(p["sz"]) * 1.5
			luz.draw_texture_rect_region(g, Rect2(p["pos"] - Vector2(s * 2.6, s * 1.5), Vector2(s * 5.2, s * 3.0)), REG["nucleo"], Color(gc, gc.a * a))


func _draw_text() -> void:
	if texts.is_empty():
		return
	var font := UiKit.bold_font()
	for p in texts:
		var f: float = p["t"] / p["life"]
		var a := 1.0 - smoothstep(0.70, 1.0, f)
		var size: int = p["sz"]
		var s: String = p["txt"]
		var n := s.length()
		var ws := PackedFloat32Array()
		var tot := 0.0
		for i in n:
			var w := font.get_string_size(s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			ws.append(w)
			tot += w
		var passo := minf(0.022, 0.16 / maxf(1.0, n))
		var pop: float = p["pop"]
		var rot: float = p["rot"]
		# duas passadas: contorno de todas as letras, depois o miolo (nenhuma corta a vizinha)
		for passada in 2:
			var x := -tot * 0.5
			for i in n:
				var u: float = p["pt"] - i * passo if p["novo"] else p["pt"]
				var e := 1.0
				if p["novo"]:
					e = 0.0 if u <= 0.0 else 1.0 - exp(-13.0 * u) * cos(30.0 * u) * 0.85
				else:
					e = 1.0 + pop * 0.42 * exp(-11.0 * u) * cos(26.0 * u)
				if e > 0.02:
					var c := Vector2(x + ws[i] * 0.5, 0).rotated(rot)
					text_layer.draw_set_transform(p["pos"] + c, rot + (e - 1.0) * 0.22 * (1.0 if i % 2 == 0 else -1.0), Vector2(2.0 - e if e > 1.0 else e, e))
					var o := Vector2(-ws[i] * 0.5, size * 0.34)
					if passada == 0:
						text_layer.draw_string_outline(font, o + Vector2(0, size * 0.06), s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(8, size / 5), Color(0.13, 0.06, 0.08, a))
					else:
						var bate := 1.0 - smoothstep(0.0, 0.10, u)
						text_layer.draw_string(font, o, s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color((p["color"] as Color).lerp(Color.WHITE, bate), a))
				x += ws[i]
	text_layer.draw_set_transform(Vector2.ZERO)
