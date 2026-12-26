extends CanvasLayer
## Cinemáticas curtas (2.5D: camadas de art/cine/ com paralaxe, luz, neve e legenda). Toque avança; "Pular" encerra.
## Uso: await Cinema.toca(pai, "farol"). Ids: farol, caverna, parede, trono, fim100.

signal fim

const CENAS := {}


static func tem(id: String) -> bool:
	return CENAS.has(id)


static func toca(pai: Node, id: String) -> void:
	if not tem(id):
		return
	var c = load("res://scripts/cinema.gd").new()
	c.set_meta("id", id)
	pai.add_child(c)
	await c.fim
	c.queue_free()
