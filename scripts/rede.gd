extends Node2D
## A rede do Armadilheiro (art/rede.png, 5 quadros: enrolada, abrindo ×2, aberta, caída sobre o alvo).
## Sai da mão enrolada, gira e se abre no ar com os pesos puxando a borda, e cai por cima do alvo.

const Art = preload("res://scripts/art.gd")
const Q := 256.0

var de := Vector2.ZERO
var ate := Vector2.ZERO
var voo := 0.42
var esc := 1.0
var t := 0.0
var _caiu := false


func lanca(origem: Vector2, alvo: Vector2, dur: float, escala: float) -> void:
	de = origem
	ate = alvo
	voo = maxf(dur, 0.05)
	esc = escala


func _process(delta: float) -> void:
	t += delta
	if not _caiu and t >= voo:
		_caiu = true
		Sfx.play("land", 0.8, -2.0)
	if t > voo + 0.95:
		queue_free()
		return
	queue_redraw()


func _quadro(i: int, lado: float, alfa := 1.0) -> void:
	var tx := Art.tex("rede")
	if tx != null and alfa > 0.01:
		draw_texture_rect_region(tx, Rect2(-lado * 0.5, -lado * 0.5, lado, lado), Rect2(Q * i, 0, Q, Q), Color(1, 1, 1, alfa))


func _draw() -> void:
	if t < voo:
		var k := clampf(t / voo, 0.0, 1.0)
		var p := de.lerp(ate + Vector2(0, -34) * esc, k) + Vector2(0, -78.0 * esc * 4.0 * k * (1.0 - k))
		# enrolada até 22 % do caminho; abre depressa e passa um pouco do tamanho antes de assentar
		var ab := smoothstep(0.20, 0.72, k)
		var lado := lerpf(110.0, 268.0, ab) * (1.0 + 0.10 * sin(PI * smoothstep(0.6, 1.0, k))) * esc
		var giro := -(k * 7.5 + 2.6 * k * (1.0 - k))
		# vista de lado no voo, de frente ao chegar: achata no sentido do arremesso
		draw_set_transform_matrix(Transform2D(0.0, Vector2(lerpf(0.78, 0.94, k), 1.0), 0.0, p) * Transform2D(giro, Vector2.ZERO))
		var f := ab * 3.0
		var i := mini(int(f), 2)
		var m := clampf((f - i - 0.35) / 0.3, 0.0, 1.0)
		_quadro(i, lado * (1.0 if i > 0 else 1.05), 1.0 - m)
		_quadro(i + 1, lado, m)
		return
	# sobre o alvo: cai com peso, sacode enquanto ele se solta e escorrega para o chão
	var u := t - voo
	var chega := clampf(u / 0.10, 0.0, 1.0)
	var mola := exp(-u * 9.0) * cos(u * 34.0)
	var sai := smoothstep(0.55, 0.92, u)
	var sac := sin(u * 46.0) * 5.0 * smoothstep(0.2, 0.32, u) * (1.0 - smoothstep(0.5, 0.6, u))
	var e := Vector2(1.0 + 0.26 * mola + 0.42 * sai, maxf(0.12, (1.0 - 0.24 * mola) * (1.0 - 0.86 * sai)))
	var lado2 := 238.0 * esc
	# presa pela barra: o que amassa é o alto
	var pe := ate + Vector2(sac, 112.0) * Vector2(1.0, esc)
	draw_set_transform_matrix(Transform2D(sac * 0.012, e, 0.0, pe) * Transform2D(0.0, Vector2(0, -lado2 * 0.40)))
	if chega < 1.0:
		_quadro(3, lado2 * 1.05, 1.0 - chega)
	_quadro(4, lado2, chega * (1.0 - smoothstep(0.72, 0.95, u)))
