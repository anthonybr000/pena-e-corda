extends RefCounted
## Balanço secundário (capa, cauda, orelha, ponta de capuz): cadeia de ângulos com mola.
## Cada elo persegue o descanso com atraso e reage ao movimento de quem o carrega.
##   var capa := Cadeia.new([0.0, 0.1, 0.1], 20.0, 3.2, 0.32, PI * 0.5)
##   _process: capa.passo_v(delta, velocidade_local, aceleracao_local, vento, giro_do_corpo)
##   _draw:    capa.pontos(raiz_local)

var desc: PackedFloat32Array       # ângulo de descanso de cada elo, relativo ao anterior
var elo := 20.0                    # comprimento de cada elo (px)
var base := PI * 0.5               # direção do primeiro elo em repouso
var ang: PackedFloat32Array        # desvio de cada elo
var vel: PackedFloat32Array
var f := 3.2                       # Hz na raiz; cada elo seguinte fica 18 % mais mole
var z := 0.32
var lim := 0.6                     # desvio máximo por elo (rad)
var inercia := 0.000022            # rad por px/s² (arranque e freada)
var arrasto := 0.00020             # rad por px/s (ar batendo durante o movimento)
var desvio := 0.0                  # empurra o descanso (orelha baixa, cauda eriçada)
var _pp := Vector2.INF
var _pv := Vector2.ZERO
var _t := randf() * 100.0


func _init(descanso: Array, comprimento := 20.0, freq := 3.2, amort := 0.32, direcao := PI * 0.5) -> void:
	desc = PackedFloat32Array(descanso)
	elo = comprimento
	f = freq
	z = amort
	base = direcao
	ang.resize(desc.size())
	vel.resize(desc.size())


## Peteleco: a ponta recebe mais que a raiz.
func impulso(w: float) -> void:
	for i in vel.size():
		vel[i] += w * (0.5 + 0.5 * i)


## v e ac em px/s e px/s² no espaço do desenho; giro = velocidade angular do corpo (rad/s).
func passo_v(dt: float, v: Vector2, ac := Vector2.ZERO, vento := 0.0, giro := 0.0) -> void:
	if dt <= 0.0:
		return
	_t += dt
	var forca := -(v * arrasto + ac.limit_length(9000.0) * inercia)
	var n := clampi(ceili(dt * 90.0), 1, 6)
	var h := dt / n
	for s in n:
		var pai := 0.0
		var a := base
		for i in ang.size():
			a += desc[i] + ang[i]
			var w := TAU * f * pow(0.82, i)
			# dois senos sem múltiplo comum: o vento nunca repete igual
			var ve := vento * (sin(_t * 1.7 - i * 0.8) + 0.6 * sin(_t * 2.7507 - i * 1.1)) * (0.4 + 0.3 * i)
			var alvo := pai * 0.3 + ve + desvio + Vector2.from_angle(a).cross(forca) * (1.0 + i * 0.25) - giro * 0.045
			vel[i] += h * (w * w * (alvo - ang[i]) - 2.0 * z * w * vel[i])
			ang[i] = clampf(ang[i] + h * vel[i], -lim, lim)
			if absf(ang[i]) >= lim:
				vel[i] *= -0.2
			pai = ang[i]


## Versão que só recebe a posição da raiz (mede velocidade e aceleração sozinha).
func passo(dt: float, raiz: Vector2, inclina := 0.0, vento := 0.0) -> void:
	if dt <= 0.0:
		return
	if _pp == Vector2.INF or raiz.distance_to(_pp) > 250.0:
		_pp = raiz
		_pv = Vector2.ZERO
	var v := (raiz - _pp) / dt
	var ac := (v - _pv) / dt
	_pp = raiz
	_pv = v
	desvio = -inclina * 0.6
	passo_v(dt, v, ac, vento)


func pontos(raiz: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array([raiz])
	var a := base
	var p := raiz
	for i in ang.size():
		a += desc[i] + ang[i]
		p += Vector2.from_angle(a) * elo
		r.append(p)
	return r
