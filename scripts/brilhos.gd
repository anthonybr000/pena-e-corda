extends Node2D
## Brilho extra da 0.14: conjuntos, quadrado 2x2, golpes do lobo e itens da bolsa. Só visual e som.

var b: Node2D
var fx: Node2D


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx


## Conjunto 2x2 formado no centro c (posição do fx).
func quadrado(c: Vector2, _kind: int) -> void:
	fx.ring(c, Color("ffe7a0"), 150, 12, 0.4)


## O lobo salta e morde de leve (2x2) ou com força (barra cheia). p = onde acertou.
func mordida(p: Vector2, _forte: bool) -> void:
	fx.shards(p, Color("e6eefc"), 14, 520, 11, 0.6, Vector2(1, -0.3), 1.0)


## A mordida do Guardião dá escudo a Arch.
func escudo_lobo(p: Vector2) -> void:
	fx.ring(p, Color("9be3ff"), 190, 16, 0.4)


## Item da bolsa usado (b_perf, b_cha, b_capa, b_isca) em p.
func item(_id: String, p: Vector2) -> void:
	fx.sparkles(p, Color("fff1d6"), 14, 90, 0.8)
