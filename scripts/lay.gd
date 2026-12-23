extends RefCounted
## Medidas do modo retrato. Largura fixa (900); a altura acompanha a tela do aparelho
## (16:9 = 1600, 19,5:9 = 1950...). Use h()/top()/bottom() em vez de números fixos.

const W := 900.0
const CX := 450.0
const MIN_H := 1600.0


static func mobile() -> bool:
	return OS.has_feature("mobile")


static func h() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	return maxf(MIN_H, tree.root.get_visible_rect().size.y)


## Recuo por causa da câmera frontal / cantos (em unidades do jogo). --notch=80 simula.
static func top() -> float:
	return _inset(0)


static func bottom() -> float:
	return _inset(1)


static func _inset(side: int) -> float:
	if GameData.args.has("notch"):
		return float(GameData.args.notch) if side == 0 else 20.0
	if not mobile():
		return 0.0
	var win := Vector2(DisplayServer.window_get_size())
	if win.x < 1.0 or win.y < win.x:
		return 0.0
	var sa := DisplayServer.get_display_safe_area()
	var k := W / win.x
	var v := sa.position.y * k if side == 0 else (win.y - sa.end.y) * k
	return clampf(v, 0.0, 130.0)
