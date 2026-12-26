extends Node2D
## Efeitos da luta final (fase 100). A batalha chama estas funções nos momentos certos; aqui não há regra de jogo.

var b: Node2D
var fx: Node2D


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx


## Começo da luta (não segura o jogo).
func entrada() -> void:
	pass


## A Sombra chegou à metade da saúde e começa a juntar o Golpe do Inverno.
func metade() -> void:
	pass


## A cada jogada da contagem: faltam 2, 1, 0.
func contagem(_faltam: int) -> void:
	pass


## O Golpe do Inverno acerta Bram em p.
func golpe_em_bram(_p: Vector2) -> void:
	pass


## Arch desperta em p.
func despertar(_p: Vector2) -> void:
	pass


## Um conjunto vira disparo dourado, de `de` até o inimigo.
func tiro_desperto(_de: Vector2) -> void:
	pass


## A Sombra cai e se desfaz em neve.
func queda(_p: Vector2) -> void:
	pass
