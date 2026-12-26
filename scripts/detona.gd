extends Node2D
## As cargas de um elemento consumidas pelo poder do arco (GameData.REACOES): 3 elementos x 3 poderes, nove cenas.
## reacao() segura a batalha até terminar (no máximo ~1,1 s) e chama `acerta` no instante do impacto.

var b: Node2D
var fx: Node2D


func setup(batalha: Node2D) -> void:
	b = batalha
	fx = b.fx


func reacao(el: String, _poder: String, _cargas: int, acerta: Callable) -> void:
	var p: Vector2 = b._enemy_hit_pos()
	var cor: Color = GameData.TREE[el]["cor"]
	fx.converge(p, cor, 20, 220, 0.25, 8.0)
	await get_tree().create_timer(0.25).timeout
	fx.onda(p, 360.0, 0.4)
	fx.sparks(p, cor, 26, 800, 0.5)
	acerta.call()
	await get_tree().create_timer(0.35).timeout
