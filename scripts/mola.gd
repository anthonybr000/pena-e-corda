extends RefCounted
## Mola de 2ª ordem (só visual). f = velocidade (Hz), z = amortecimento (<1 passa do ponto),
## r = resposta inicial (<0 antecipa ao contrário, 0 suave, 1 responde já, >1 exagera na saída).
## Uso:  var m := Mola.new(4.0, 0.45, 1.0, 0.0);  em _process: valor = m.passo(delta, alvo)
##       m.impulso(6.0)  -> "peteleco" sem mudar o alvo (dano, pouso, clique)

var y := 0.0            # valor atual
var v := 0.0            # velocidade
var alvo := 0.0
var _x := 0.0
var _k1: float
var _k2: float
var _k3: float


func _init(f := 4.0, z := 0.5, r := 0.0, y0 := 0.0) -> void:
	y = y0
	alvo = y0
	_x = y0
	ajusta(f, z, r)


func ajusta(f: float, z: float, r: float) -> void:
	var w := TAU * f
	_k1 = 2.0 * z / w
	_k2 = 1.0 / (w * w)
	_k3 = r * z / w


func impulso(dv: float) -> void:
	v += dv


func passo(dt: float, novo_alvo := INF) -> float:
	if novo_alvo != INF:
		alvo = novo_alvo
	if dt <= 0.0:
		return y
	var vx := (alvo - _x) / dt
	_x = alvo
	# subpassos: no máximo 1/120 s cada; estável mesmo com queda de quadros
	var n := clampi(ceili(dt * 120.0), 1, 12)
	var h := dt / n
	for i in n:
		v += h * (alvo + _k3 * vx - y - _k1 * v) / maxf(_k2, h * h * 0.5 + h * _k1 * 0.5)
		y += h * v
	return y


func parada(eps := 0.001) -> bool:
	return absf(v) < eps * 10.0 and absf(alvo - y) < eps
