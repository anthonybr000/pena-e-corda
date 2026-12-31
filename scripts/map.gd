extends Node2D
## Mapa do Ato 1 em retrato: trilha vertical que rola (fase 1 embaixo, chefe no alto),
## cabeçalho com recursos e barra de baixo com Vila, Jogar e Opções.

const UiKit = preload("res://scripts/ui_kit.gd")
const RewardShow = preload("res://scripts/reward_show.gd")
const ItemInfo = preload("res://scripts/item_info.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Fx = preload("res://scripts/fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Meta = preload("res://scripts/meta.gd")
const Unlocks = preload("res://scripts/unlocks.gd")
const Guilda = preload("res://scripts/guilda.gd")
const Guide = preload("res://scripts/guide.gd")
const Lives = preload("res://scripts/lives.gd")
const Art = preload("res://scripts/art.gd")
const Hud = preload("res://scripts/ui_hud.gd")
const Vibra = preload("res://scripts/vibra.gd")

## Marcos desenhados ao lado da trilha: fase -> [desenho, altura]
const MARCOS := {35: ["m_castelo", 262.0], 40: ["m_ponte", 118.0], 47: ["m_barco", 130.0], 50: ["m_farol", 330.0], 75: ["m_castelo", 230.0], 80: ["m_farol", 300.0], 135: ["m_igreja_ruina", 250.0]}
## Ato 2: chão emprestado de uma região do Ato 1 e o tom por cima (caverna escura, serra nevada)
const CHAO := [0, 1, 2, 3, 4, 5, 6, 7, 4, 5, 5, 5, 4, 7, 8, 8, 8, 8, 4, 5, 5, 5, 5, 4, 3, 5, 5]
const CHAO_TOM := [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE,
	Color(1.0, 0.94, 0.78), Color(0.62, 0.56, 0.52), Color(0.48, 0.44, 0.46), Color(0.40, 0.44, 0.58), Color(1.0, 0.82, 0.70), Color.WHITE,
	Color.WHITE, Color(0.90, 0.95, 1.0), Color(0.98, 0.88, 0.88), Color(0.52, 0.62, 0.92),
	Color.WHITE, Color(0.50, 0.42, 0.40), Color(0.92, 0.80, 0.74), Color(0.52, 0.58, 0.42), Color(0.68, 0.52, 0.38), Color(1.0, 0.96, 0.88), Color(0.92, 0.94, 0.84), Color(0.50, 0.47, 0.46), Color(0.50, 0.38, 0.58)]
const Lay = preload("res://scripts/lay.gd")
const N_REG := 27
const STEP := 172.0        # distância vertical entre fases
const NODE_S := 1.45       # escala do desenho dos nós
const HEAD_H := 104.0
const FOOT_H := 150.0

var TOP_H := 104.0
var map_h := 5600.0
var cam := 0.0             # rolagem (0 = alto do mapa)
var cam_v := 0.0
var world: Node2D
var ground: Node2D
var trees: Node2D
var pressing := false
var press_pos := Vector2.ZERO
var moved := 0.0

var main: Node
var params := {}
var nodes: Array = []
var path_pts: PackedVector2Array
var node_path_idx: Array = []
var hover := -1
var t := 0.0
var reveal := 0.0
var reveal_target := 0.0
var font: Font
var bold: Font
var fx: Node2D
var ui: CanvasLayer
var popup: Control
var popup_play: Button
var life_lbl: Label
var life_clock: Label
var bau_btn: Button
var coin_lbl: Label
var mats_box: HBoxContainer
var drawer: Node2D
var moeda_chip
var play_btn: Button
var vila_btn: Button
var arch: Node2D
var plank_box: StyleBox
var tip_box: StyleBoxFlat


func setup(main_node: Node, p: Dictionary) -> void:
	main = main_node
	params = p


func _ready() -> void:
	font = ThemeDB.fallback_font
	bold = UiKit.bold_font()
	plank_box = UiKit.button_box("wood", 0)
	tip_box = UiKit.sb(Color("f5e7c6"), Color("6e5234"), 2, 8, 4.0)
	TOP_H = Lay.top() + HEAD_H
	var total := GameData.stages.size()
	var foot := FOOT_H + Lay.bottom()
	# fases difíceis pedem mais espaço embaixo (estrelas + faixa "DIFÍCIL")
	var up := [0.0]
	for i in range(1, total):
		up.append(up[i - 1] + STEP + (62.0 if bool(GameData.stage(i + 1).hard) else 0.0))
	map_h = maxf(Lay.h(), TOP_H + 300.0 + up[total - 1] + foot + 190.0)
	for i in total:
		nodes.append(Vector2(Lay.CX + sin(i * 0.85 + 0.5) * 262.0, map_h - foot - 190.0 - up[i]))
	_build_path()
	world = Node2D.new()
	add_child(world)
	ground = Node2D.new()
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	world.add_child(ground)
	ground.draw.connect(_draw_ground)
	# trilha de terra: sombra e fita texturizada que repete
	for camada in 2:
		var ln := Line2D.new()
		ln.points = path_pts
		ln.width = 64.0
		ln.joint_mode = Line2D.LINE_JOINT_ROUND
		ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
		ln.end_cap_mode = Line2D.LINE_CAP_ROUND
		if camada == 0:
			ln.position = Vector2(0, 7)
			ln.default_color = Color(0, 0, 0, 0.2)
			ln.width = 58.0
		else:
			ln.texture = Art.tex("trilha")
			ln.texture_mode = Line2D.LINE_TEXTURE_TILE
			ln.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		world.add_child(ln)
	trees = Node2D.new()
	world.add_child(trees)
	trees.draw.connect(_draw_trees)
	drawer = Node2D.new()
	world.add_child(drawer)
	drawer.draw.connect(_draw_map)
	var unl: int = int(params.get("unlocked", 0))
	var cur := GameData.unlocked
	# Arch em miniatura em cima da fase atual
	if not GameData.act_done:
		arch = Actor.new()
		arch.look = "arch"
		arch.scale = Vector2(0.44, 0.44)
		arch.bob_amp = 1.5
		world.add_child(arch)
		var at := unl if unl > 0 else cur
		arch.position = _arch_spot(maxi(at - 1, 1) if unl > 0 else at)
	fx = Fx.new()
	world.add_child(fx)
	if unl > 0:
		reveal = node_path_idx[maxi(unl - 2, 0)]
	else:
		reveal = node_path_idx[cur - 1]
	reveal_target = node_path_idx[cur - 1]
	_focus(maxi(unl - 1, 1) if unl > 0 else cur)
	_build_ui()
	Sfx.play_music("calm")
	if unl > 0:
		_animate_unlock(unl)
	_arrive(unl, cur)


## Chegada ao mapa, em ordem: bandeira da região, novidades, presente do dia e, se for o caso, a janela da próxima fase.
func _arrive(unl: int, cur: int) -> void:
	await _check_region_intro(unl if unl > 0 else cur)
	var testando: bool = GameData.autotest or GameData.args.has("qa")
	if Guilda.festa() and is_inside_tree():
		_fogos()
	if not testando and popup == null and is_inside_tree() and Guilda.ganha_roupas():
		await _ano_novo()
	if GameData.daily_ready() and not GameData.autotest and not GameData.args.has("qa") and popup == null and is_inside_tree():
		await _open_diario()
	if unl > 0:
		await get_tree().create_timer(1.5).timeout
		if popup == null and is_inside_tree():
			await _show_news(unl)
	# quem já tinha passado da fase 26 quando a guilda chegou ao jogo
	if not testando and popup == null and is_inside_tree() and Guilda.liberada() and Guilda.todos().is_empty() and not GameData.seen_story.has("novo_guilda"):
		await _show_news(Unlocks.at("guilda"))
	if not is_inside_tree() or popup != null:
		return
	var o := int(params.get("open", 0))
	if o > 0 and not main.switching:
		_open_stage(o)
	else:
		_maybe_tip()


func _arch_spot(n: int) -> Vector2:
	var p: Vector2 = nodes[clampi(n, 1, nodes.size()) - 1]
	return p + Vector2(-6, -_radius(n) * NODE_S + 8)


func _focus(n: int) -> void:
	_set_cam(nodes[clampi(n, 1, nodes.size()) - 1].y - Lay.h() * 0.56)


func _set_cam(y: float) -> void:
	cam = clampf(y, 0.0, map_h - Lay.h())
	world.position.y = -cam


func _build_path() -> void:
	path_pts = PackedVector2Array()
	node_path_idx = []
	for i in nodes.size() - 1:
		var p0: Vector2 = nodes[maxi(i - 1, 0)]
		var p3: Vector2 = nodes[mini(i + 2, nodes.size() - 1)]
		node_path_idx.append(float(path_pts.size()))
		for k in 12:
			path_pts.append(_catmull(p0, nodes[i], nodes[i + 1], p3, k / 12.0))
	path_pts.append(nodes[nodes.size() - 1])
	node_path_idx.append(float(path_pts.size() - 1))


func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, tt: float) -> Vector2:
	var t2 := tt * tt
	var t3 := t2 * tt
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * tt + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _animate_unlock(n: int) -> void:
	await get_tree().create_timer(0.5).timeout
	var tw := create_tween()
	tw.tween_property(self, "reveal", reveal_target, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var to := clampf(nodes[n - 1].y - Lay.h() * 0.56, 0.0, map_h - Lay.h())
	create_tween().tween_method(_set_cam, cam, to, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if arch:
		var tw2 := create_tween()
		tw2.tween_property(arch, "position", _arch_spot(n) + Vector2(0, -50), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw2.tween_property(arch, "position", _arch_spot(n), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tw.finished
	var p: Vector2 = nodes[n - 1]
	fx.ring(p, UiKit.GOLD, 120, 10, 0.5)
	fx.burst(p, UiKit.GOLD, 26, 380, 11, 0.8)
	fx.sparkles(p, Color(1, 0.95, 0.7), 16, 60)
	fx.text(p + Vector2(0, -110), "Nova fase!", UiKit.GOLD, 34, 1.4)
	Sfx.play("fanfare")


func _process(delta: float) -> void:
	t += delta
	if not pressing and absf(cam_v) > 4.0:
		_set_cam(cam + cam_v * delta)
		cam_v *= exp(-3.6 * delta)
	drawer.queue_redraw()


func _radius(n: int) -> float:
	return 44.0 if bool(GameData.stage(n).hard) else 34.0


## Arrastar rola o mapa (com inércia); toque curto escolhe a fase.
func _unhandled_input(event: InputEvent) -> void:
	if popup != null:
		pressing = false
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_set_cam(cam - 120.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_set_cam(cam + 120.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressing = true
				press_pos = event.position
				moved = 0.0
				cam_v = 0.0
				hover = _node_at(event.position)
			elif pressing:
				pressing = false
				var h := hover
				hover = -1
				if moved < 24.0 and h >= 0:
					cam_v = 0.0
					_tap(h)
	elif event is InputEventMouseMotion and pressing:
		var dy: float = event.relative.y
		moved = maxf(moved, event.position.distance_to(press_pos))
		if moved >= 24.0:
			hover = -1
			_set_cam(cam - dy)
			cam_v = lerpf(cam_v, clampf(-event.velocity.y, -5000.0, 5000.0), 0.5)


func _node_at(screen: Vector2) -> int:
	var p := screen - world.position
	for i in nodes.size():
		if p.distance_to(nodes[i]) < _radius(i + 1) * NODE_S + 16.0:
			return i
	return -1


func _tap(i: int) -> void:
	var n := i + 1
	if n <= GameData.unlocked:
		Sfx.play("click")
		_open_stage(n)
	else:
		Sfx.play("nope", 1.0, -6.0)
		fx.text(nodes[i] + Vector2(0, -90), tr("Vença a fase %d primeiro") % GameData.unlocked, Color(1, 0.92, 0.85), 26, 1.3)


# ---------------- desenho ----------------

func _band_poly(y0: float, y1: float, phase: float, tom: Color, tx) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var steps := 32
	for i in steps + 1:
		var x := 900.0 * i / steps
		pts.append(Vector2(x, y0 + sin(x * 0.006 + phase) * 14.0 + sin(x * 0.017 + phase * 2.0) * 6.0))
	pts.append(Vector2(900, y1))
	pts.append(Vector2(0, y1))
	for p in pts:
		uvs.append(p / 512.0)
	if tx == null:
		ground.draw_colored_polygon(pts, tom)
	else:
		ground.draw_colored_polygon(pts, tom, uvs, tx)


## Fronteira (y) entre a região r e a de baixo; a região 2 vai até o alto do mapa.
func _region_top(r: int) -> float:
	var last: int = int(GameData.REGION_END[r]) - 1
	if last + 1 >= nodes.size():
		return -40.0
	return (nodes[last].y + nodes[last + 1].y) * 0.5


func _region_at(y: float) -> int:
	for r in N_REG - 1:
		if y > _region_top(r):
			return r
	return N_REG - 1


## Parte parada do mapa: chão de cada região com textura e borda ondulada.
func _draw_ground() -> void:
	for r in range(N_REG - 1, -1, -1):
		var y0 := _region_top(r)
		var y1: float = map_h + 40.0 if r == 0 else _region_top(r - 1) + 60.0
		if r < N_REG - 1:
			_band_poly(y0 - 12.0, y1, r * 1.7, Color(0, 0, 0, 0.16), null)
		_band_poly(y0, y1, r * 1.7, CHAO_TOM[r], Art.tex("chao%d" % CHAO[r]))


## Árvores, moitas, pedras e placas, de trás para a frente.
func _draw_trees() -> void:
	var d := trees
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var itens := []
	var tipos := [
		[["v_arvore", 150.0], ["v_moita", 78.0], ["v_arvore", 176.0], ["v_flores", 60.0], ["v_moita", 92.0], ["v_pedra", 56.0]],
		[["v_betula", 150.0], ["v_betula", 180.0], ["v_betula", 128.0], ["v_pedra", 54.0]],
		[["v_pinheiro", 160.0], ["v_pinheiro", 196.0], ["v_pinheiro", 132.0], ["v_pedra", 60.0]],
		[["v_arvore", 190.0], ["v_arvore", 210.0], ["v_pinheiro", 200.0], ["m_cogu", 62.0], ["v_moita", 84.0]],
		[["v_moita", 74.0], ["v_flores", 58.0], ["v_arvore", 146.0], ["v_flores", 64.0], ["v_betula", 150.0]],
		[["m_rocha", 74.0], ["m_rocha", 100.0], ["m_seca", 140.0], ["v_pinheiro", 150.0], ["m_rocha", 58.0]],
		[["m_junco", 92.0], ["m_junco", 110.0], ["m_seca", 156.0], ["v_moita", 74.0], ["m_junco", 84.0]],
		[["m_palmeira", 170.0], ["m_palmeira", 200.0], ["v_pedra", 54.0], ["m_junco", 70.0]],
		[["v_moita", 70.0], ["v_flores", 58.0], ["m_seca", 120.0], ["v_pedra", 50.0], ["v_flores", 52.0]],
		[["m_rocha", 80.0], ["m_rocha", 110.0], ["m_cogu", 62.0], ["v_pedra", 56.0]],
		[["m_rocha", 90.0], ["m_cogu", 70.0], ["m_rocha", 120.0], ["m_cogu", 54.0]],
		[["m_rocha", 100.0], ["m_cogu", 66.0], ["m_rocha", 70.0]],
		[["v_moita", 74.0], ["m_seca", 140.0], ["v_flores", 58.0], ["v_arvore", 150.0]],
		[["m_palmeira", 170.0], ["v_pedra", 54.0], ["m_junco", 70.0], ["m_rocha", 70.0]],
		[["m_pinheiro_neve", 170.0], ["m_pinheiro_neve", 200.0], ["m_pinheiro_neve", 140.0], ["m_pedra_neve", 56.0]],
		[["m_pedra_neve", 56.0], ["m_pinheiro_neve", 120.0], ["m_pedra_neve", 70.0], ["m_pedra_neve", 46.0]],
		[["m_pedra_neve", 80.0], ["m_pedra_neve", 64.0], ["m_pinheiro_neve", 140.0], ["m_pedra_neve", 96.0]],
		[["m_pedra_neve", 70.0], ["m_pinheiro_neve", 130.0], ["m_pedra_neve", 90.0]],
		[["v_arvore", 160.0], ["v_flores", 60.0], ["v_betula", 150.0], ["v_moita", 74.0]],
		[["m_seca", 150.0], ["m_seca", 180.0], ["v_pedra", 54.0], ["m_seca", 120.0], ["m_rocha", 70.0]],
		[["m_rocha", 84.0], ["m_seca", 140.0], ["m_rocha", 110.0], ["v_moita", 64.0]],
		[["m_rocha", 100.0], ["m_cogu", 62.0], ["m_rocha", 74.0]],
		[["m_rocha", 120.0], ["m_rocha", 80.0], ["v_pedra", 56.0]],
		[["v_arvore", 160.0], ["v_betula", 170.0], ["v_flores", 58.0], ["v_moita", 78.0]],
		[["v_arvore", 190.0], ["v_pinheiro", 190.0], ["m_cogu", 60.0], ["v_moita", 80.0]],
		[["m_rocha", 100.0], ["m_rocha", 70.0], ["m_seca", 120.0]],
		[["m_cogu", 90.0], ["m_cogu", 60.0], ["m_rocha", 90.0], ["m_cogu", 120.0]]]
	for i in int(420 * map_h / 5600.0):
		var p := Vector2(rng.randf_range(-10, 910), rng.randf_range(60, map_h))
		var row := _region_at(p.y - 20.0)
		var tp: Array = tipos[row][rng.randi() % tipos[row].size()]
		var alt: float = tp[1] * rng.randf_range(0.9, 1.12)
		var perto := false
		for k in range(0, path_pts.size(), 3):
			var q: Vector2 = path_pts[k]
			if absf(p.x - q.x) < 74.0 + alt * 0.24 and q.y < p.y + 74.0 and q.y > p.y - alt - 58.0:
				perto = true
				break
		if perto or _in_sign(p) or _in_sign(p - Vector2(0, alt * 0.6)) or _no_marco(p, alt):
			continue
		var junto := false
		for o in itens:
			if (o[0] as Vector2).distance_to(p) < 46.0 + minf(alt, o[2]) * 0.16:
				junto = true
				break
		if junto:
			continue
		itens.append([p, tp[0], alt, rng.randf() < 0.5])
	itens.sort_custom(func(a, b): return a[0].y < b[0].y)
	for k in MARCOS:
		var mk: Array = MARCOS[k]
		itens.append([_marco_pos(k), mk[0], mk[1], false])
	itens.sort_custom(func(a, b): return a[0].y < b[0].y)
	var tons := [Color.WHITE, Color.WHITE, Color(0.62, 0.66, 0.92), Color(0.66, 0.84, 0.72), Color(1.0, 0.98, 0.9), Color.WHITE, Color(0.78, 0.86, 0.74), Color.WHITE,
		Color(1.0, 0.96, 0.82), Color(0.62, 0.56, 0.54), Color(0.5, 0.46, 0.5), Color(0.44, 0.48, 0.64), Color(1.0, 0.84, 0.74), Color.WHITE,
		Color.WHITE, Color(1.0, 1.02, 1.06), Color(1.0, 0.90, 0.92), Color(0.66, 0.74, 1.0),
		Color.WHITE, Color(0.52, 0.42, 0.40), Color(0.92, 0.80, 0.74), Color(0.56, 0.62, 0.46), Color(0.74, 0.58, 0.44), Color(1.0, 0.97, 0.9), Color(0.82, 0.88, 0.78), Color(0.56, 0.52, 0.52), Color(0.72, 0.56, 0.92)]
	for o in itens:
		var tx := Art.tex(o[1])
		if tx == null:
			continue
		var p: Vector2 = o[0]
		var h: float = o[2]
		var w := h * tx.get_width() / tx.get_height()
		d.draw_set_transform(p, 0.0, Vector2(1.0, 0.32))
		d.draw_circle(Vector2(6, 0), w * 0.36, Color(0, 0.03, 0.08, 0.22))
		d.draw_set_transform(p, 0.0, Vector2(-1.0 if o[3] else 1.0, 1.0))
		d.draw_texture_rect(tx, Rect2(-w * 0.5, -h + h * 0.04, w, h), false, tons[_region_at(p.y - 20.0)])
	d.draw_set_transform(Vector2.ZERO)
	for r in N_REG:
		_draw_sign(_sign_rect(r), str(GameData.REGION_INTRO[r]["title"]), r)


## Marco no lado livre da trilha, na altura da fase k.
func _marco_pos(k: int) -> Vector2:
	var p: Vector2 = nodes[k - 1]
	var w: float = MARCOS[k][1] * (Art.tex(MARCOS[k][0]).get_width() / float(Art.tex(MARCOS[k][0]).get_height())) if Art.tex(MARCOS[k][0]) else 200.0
	var x := p.x + 150.0 + w * 0.5 if p.x < Lay.CX else p.x - 150.0 - w * 0.5
	return Vector2(clampf(x, w * 0.36, 900.0 - w * 0.36), p.y + (108.0 if k == 35 else 40.0))


func _no_marco(p: Vector2, alt: float) -> bool:
	for k in MARCOS:
		var m := _marco_pos(k)
		if absf(p.x - m.x) < float(MARCOS[k][1]) * 0.62 + 40.0 and p.y > m.y - float(MARCOS[k][1]) and p.y - alt < m.y + 20.0:
			return true
	return false


func _draw_map() -> void:
	var d := drawer
	var lo := cam - 120.0
	var hi := cam + Lay.h() + 120.0
	var k := int(reveal)
	# o caminho feito vira uma fileira de botões de ouro; o que falta, marcas na terra
	var ouro := Art.tex("no_ouro")
	for i in range(0, path_pts.size(), 4):
		var q: Vector2 = path_pts[i]
		if q.y <= lo or q.y >= hi:
			continue
		if i <= k:
			d.draw_texture_rect(ouro, Rect2(q - Vector2(12, 10), Vector2(24, 24)), false, Color(0, 0, 0, 0.3))
			d.draw_texture_rect(ouro, Rect2(q - Vector2(12, 14), Vector2(24, 24)), false)
		else:
			d.draw_circle(q, 5.0, Color(0.28, 0.17, 0.08, 0.38))
	for i in nodes.size():
		if nodes[i].y > lo and nodes[i].y < hi:
			_draw_node(i)
	d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _sign_rect(r: int) -> Rect2:
	var w := bold.get_string_size(tr(str(GameData.REGION_INTRO[r]["title"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 52.0
	var p: Vector2 = nodes[0 if r == 0 else mini(int(GameData.REGION_END[r - 1]), nodes.size() - 1)]
	return Rect2(900.0 - 26.0 - w if p.x < Lay.CX else 26.0, p.y + 34.0, w, 60)


func _in_sign(p: Vector2) -> bool:
	for r in N_REG:
		if _sign_rect(r).grow(30).has_point(p) or _sign_rect(r).grow(30).has_point(p + Vector2(0, -50)):
			return true
	return false


func _draw_sign(rc: Rect2, txt: String, r: int) -> void:
	txt = tr(txt)
	var d := trees
	for sx in [rc.position.x + 16, rc.end.x - 20]:
		d.draw_rect(Rect2(sx, rc.end.y - 6, 5, 26), Color("4a2f17"))
	d.draw_style_box(plank_box, rc)
	var pos := Vector2(rc.position.x + 26, rc.position.y + rc.size.y * 0.5 + 8)
	d.draw_string_outline(bold, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 8, Color("3a2110"))
	d.draw_string(bold, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("fff8e6"))
	var region_done := GameData.unlocked > int(GameData.REGION_END[r]) or GameData.act_done
	if region_done:
		d.draw_circle(Vector2(rc.end.x - 2, rc.position.y + 2), 11, Color("1d4413"))
		d.draw_circle(Vector2(rc.end.x - 2, rc.position.y + 2), 9, Color("4c9a38"))
		d.draw_polyline(PackedVector2Array([Vector2(rc.end.x - 7, rc.position.y + 2), Vector2(rc.end.x - 3, rc.position.y + 6), Vector2(rc.end.x + 3, rc.position.y - 3)]), Color.WHITE, 2.5, true)


func _draw_node(i: int) -> void:
	var d := drawer
	var n := i + 1
	# desenha em volta da origem, na escala dos nós
	d.draw_set_transform(nodes[i], 0.0, Vector2(NODE_S, NODE_S))
	var p := Vector2.ZERO
	var r := _radius(n)
	var hard: bool = GameData.stage(n).hard
	var locked := n > GameData.unlocked
	var cur := n == GameData.unlocked and not GameData.act_done
	var s := GameData.stage_stars(n)
	var sc := 1.1 if i == hover and not locked else 1.0
	if cur:
		sc *= 1.0 + 0.04 * sin(t * 4.0)
	r *= sc
	# botão em 3D: cinza (fechada), dourado (a jogar), verde (vencida), vermelho (difícil)
	var nome := "no_cinza" if locked else ("no_vermelho" if hard else ("no_verde" if s > 0 and not cur else "no_ouro"))
	var tx := Art.tex(nome)
	var lado := r * 2.0 * (1.36 if nome == "no_vermelho" else 1.14)
	if cur:
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		d.draw_circle(p, r + 14 + 8 * pulse, Color(1, 0.9, 0.4, 0.20 + 0.14 * pulse))
		d.draw_arc(p, r + 9 + 5 * pulse, 0, TAU, 48, Color(1, 0.95, 0.65, 0.85 - 0.5 * pulse), 3.0, true)
	d.draw_texture_rect(tx, Rect2(p - Vector2(lado, lado) * 0.5 + Vector2(0, 8), Vector2(lado, lado)), false, Color(0, 0, 0, 0.3))
	d.draw_texture_rect(tx, Rect2(p - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false)
	if locked:
		var cs := r * 1.02
		d.draw_texture_rect(Art.tex("ui_cadeado"), Rect2(p - Vector2(cs, cs) * 0.5, Vector2(cs, cs)), false, Color(1, 1, 1, 0.92))
	else:
		var txt := str(n)
		var fsz := 32 if not hard else 34
		var w := bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var tp := p + Vector2(-w * 0.5, fsz * 0.34)
		var rim: Color = {"no_verde": Color("0f4a1c"), "no_vermelho": Color("6a1020"), "no_ouro": Color("7a4205")}[nome]
		d.draw_string_outline(bold, tp + Vector2(0, 2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 9, rim)
		d.draw_string(bold, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)
	# selo de história (vem das chaves de STORY)
	if GameData.STORY.has("m%d" % n) and not locked:
		var sp := p + Vector2(r * 0.78, -r * 0.78)
		var seen := GameData.seen_story.has("m%d" % n)
		d.draw_circle(sp + Vector2(0, 2), 13, Color(0, 0, 0, 0.35))
		d.draw_rect(Rect2(sp + Vector2(-10, -12), Vector2(20, 24)), Color("4a2f17"))
		d.draw_rect(Rect2(sp + Vector2(-8, -10), Vector2(16, 20)), Color("f5e7c6"))
		for li in 3:
			d.draw_line(sp + Vector2(-5, -5 + li * 5), sp + Vector2(5, -5 + li * 5), Color("7a5230"), 1.6)
		if not seen:
			d.draw_circle(sp + Vector2(8, 10), 6 + sin(t * 5.0), Color("e5484d"))
	# estrelas / rótulo difícil
	if not locked:
		var by := r + 15.0
		d.draw_style_box(_pill(), Rect2(p + Vector2(-34, by - 12), Vector2(68, 24)))
		for si in 3:
			Widgets.draw_star(d, p + Vector2((si - 1) * 21, by), 9.5, si < s)
	if hard:
		var ty := r + (40.0 if not locked else 14.0)
		var tw := bold.get_string_size(tr("DIFÍCIL"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var rc := Rect2(p + Vector2(-tw * 0.5 - 10, ty - 10), Vector2(tw + 20, 22))
		d.draw_colored_polygon(PackedVector2Array([rc.position + Vector2(-10, 0), rc.position, rc.position + Vector2(0, rc.size.y), rc.position + Vector2(-10, rc.size.y), rc.position + Vector2(-4, rc.size.y * 0.5)]), Color("7a1d10"))
		d.draw_colored_polygon(PackedVector2Array([Vector2(rc.end.x + 10, rc.position.y), Vector2(rc.end.x, rc.position.y), rc.end, Vector2(rc.end.x + 10, rc.end.y), Vector2(rc.end.x + 4, rc.position.y + rc.size.y * 0.5)]), Color("7a1d10"))
		d.draw_rect(rc, Color("c4432e") if not locked else Color("8a5a52"))
		d.draw_string_outline(bold, rc.position + Vector2(10, 16), tr("DIFÍCIL"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color("5a140a"))
		d.draw_string(bold, rc.position + Vector2(10, 16), tr("DIFÍCIL"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


var _pill_box: StyleBoxFlat


func _pill() -> StyleBoxFlat:
	if _pill_box == null:
		_pill_box = UiKit.sb(Color(0.12, 0.08, 0.04, 0.72), Color(0, 0, 0, 0), 0, 12, 0.0)
		_pill_box.shadow_size = 0
	return _pill_box


func _draw_topbar(d: Control) -> void:
	d.draw_rect(Rect2(0, 0, 900, TOP_H + 6), Color(0, 0, 0, 0.3))
	d.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(900, 0), Vector2(900, TOP_H), Vector2(0, TOP_H)]), PackedColorArray([Color("3a2716"), Color("3a2716"), Color("24180d"), Color("24180d")]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 16:
		var y := rng.randf_range(6, TOP_H - 8)
		d.draw_line(Vector2(0, y), Vector2(900, y + rng.randf_range(-3, 3)), Color(0, 0, 0, 0.12), rng.randf_range(1, 3))
	d.draw_rect(Rect2(0, TOP_H - 5, 900, 5), Color("c9a54a"))
	d.draw_rect(Rect2(0, TOP_H, 900, 2), Color("3a2110"))


func _draw_foot(d: Control) -> void:
	var y := Lay.h() - Lay.bottom() - FOOT_H
	d.draw_polygon(PackedVector2Array([Vector2(0, y - 50), Vector2(900, y - 50), Vector2(900, Lay.h()), Vector2(0, Lay.h())]),
		PackedColorArray([Color(0.08, 0.05, 0.02, 0.0), Color(0.08, 0.05, 0.02, 0.0), Color(0.08, 0.05, 0.02, 0.92), Color(0.08, 0.05, 0.02, 0.92)]))


# ---------------- interface ----------------

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	var back := Control.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.draw.connect(func(): _draw_topbar(back); _draw_foot(back))
	root.add_child(back)
	var y0 := Lay.top()
	# vidas (toque para ver o tempo e ganhar mais)
	var lb := UiKit.button("", Vector2(262, 60), false, 20)
	lb.custom_minimum_size = Vector2(262, 80)
	lb.position = Vector2(14, y0 + 10)
	lb.pressed.connect(func(): Lives.open(self))
	root.add_child(lb)
	var hi := Art.rect("heart1", Vector2(74, 74))
	lb.add_child(hi)
	hi.position = Vector2(4, 1)
	life_lbl = UiKit.label("", 26, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_CENTER, true)
	life_lbl.position = Vector2(4, 0)
	life_lbl.size = Vector2(74, 72)
	life_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.add_child(life_lbl)
	life_clock = UiKit.label("", 19, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
	life_clock.position = Vector2(78, 0)
	life_clock.size = Vector2(174, 74)
	life_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.add_child(life_clock)
	# moedas e estrelas
	var res := UiKit.hbox(10, false)
	res.alignment = BoxContainer.ALIGNMENT_END
	res.position = Vector2(290, y0 + 20)
	res.size = Vector2(504, 60)
	root.add_child(res)
	if Unlocks.has("vila"):
		moeda_chip = Widgets.chip(4, UiKit.fmt_int(GameData.coins), "", "", UiKit.GOLD, 24)
		res.add_child(moeda_chip)
		# colheita, loja e baús mexem nas moedas com o mapa aberto: o contador acompanha na hora
		GameData.data_changed.connect(_moedas)
	res.add_child(Widgets.chip(Widgets.IC_STAR, str(GameData.total_stars()), "", "", UiKit.GOLD, 24))
	var cfg := UiKit.round_button("", 80.0, "ui_config")
	cfg.position = Vector2(806, y0 + 10)
	cfg.pressed.connect(func(): main.open_settings())
	root.add_child(cfg)
	# barra de baixo: Baú, Jogar, Vila (cada botão só aparece depois de apresentado)
	var by := Lay.h() - Lay.bottom() - FOOT_H + 14.0
	var nxt := mini(GameData.unlocked, GameData.stages.size())
	play_btn = UiKit.button(tr("Fase %d") % nxt, Vector2(500, 92), true, 38)
	play_btn.position = Vector2(200, by - 4)
	play_btn.pressed.connect(func(): _open_stage(mini(GameData.unlocked, GameData.stages.size())))
	root.add_child(play_btn)
	play_btn.resized.connect(_pulse_play, CONNECT_ONE_SHOT)
	if Unlocks.has("bau"):
		bau_btn = _corner_button("chest_00", "Baú", Vector2(14, by - 14))
		bau_btn.pressed.connect(_open_bau)
		root.add_child(bau_btn)
		bau_btn.get_meta("dot").set_count(Meta.chests_ready())
	if GameData.bairro():
		# Pedravale queimou: o canto de baixo é de Alcor, com o Bairro de Pedravale lá dentro
		vila_btn = _corner_button("c_quartel", "Alcor", Vector2(716, by - 14))
		vila_btn.pressed.connect(func(): main.goto_city())
		root.add_child(vila_btn)
		vila_btn.get_meta("dot").set_text("!" if Meta.city_alert() != "" or Meta.village_alert() != "" else "")
	elif Unlocks.has("vila"):
		vila_btn = _corner_button("v_estalagem_1", "Vila", Vector2(716, by - 14))
		vila_btn.pressed.connect(func(): main.goto_village())
		root.add_child(vila_btn)
		vila_btn.get_meta("dot").set_text("!" if Meta.village_alert() != "" else "")
	if Unlocks.has("missoes"):
		var sb := _corner_button("star1", "Segredos", Vector2(14, by - 164))
		sb.pressed.connect(_open_segredos)
		root.add_child(sb)
		sb.get_meta("dot").set_text("")
	if Unlocks.has("igreja"):
		var ib := _corner_button("m_igreja", "Igreja", Vector2(716, by - 164))
		ib.name = "Igreja"
		ib.pressed.connect(func(): main.goto_igreja())
		root.add_child(ib)
		ib.get_meta("dot").set_text("!" if Meta.igreja_alert() != "" else "")
	if Unlocks.has("alcor") and not GameData.bairro():
		var cb := _corner_button("c_quartel", "Alcor", Vector2(716, by - 164))
		cb.pressed.connect(func(): main.goto_city())
		root.add_child(cb)
		cb.get_meta("dot").set_text("!" if Meta.city_alert() != "" else "")
	if Guilda.liberada():
		var gb := _corner_button("v_torre_2", "Guilda", Vector2(14, by - 314))
		gb.name = "Guilda"
		gb.pressed.connect(func(): main.goto_guilda())
		root.add_child(gb)
		gb.get_meta("dot").set_text("!" if Meta.guilda_alert() else "")
		# algo novo por lá: fica escrito até o jogador conferir, sem piscar
		if Guilda.todos().is_empty() or not Guilda.novidades().is_empty():
			var et := UiKit.etiqueta("NOVO", Color("2f7ad0"))
			gb.add_child(et)
			et.position = Vector2(8, -16)
	var tm := Timer.new()
	tm.wait_time = 0.5
	tm.autostart = true
	tm.timeout.connect(_tick_lives)
	add_child(tm)
	_tick_lives()
	var km := {KEY_ENTER: _key.bind(play_btn), KEY_SPACE: _key.bind(play_btn), KEY_O: _key.bind(cfg)}
	if vila_btn:
		km[KEY_V] = _key.bind(vila_btn)
	UiKit.keys(self, km)


func _moedas() -> void:
	if is_instance_valid(moeda_chip):
		var novo := UiKit.fmt_int(GameData.coins)
		if moeda_chip.lbl.text != novo:
			moeda_chip.lbl.text = novo
			moeda_chip.icon_node.bump()


## Botão quadrado do rodapé: desenho grande, nome curto embaixo e aviso no canto.
func _corner_button(art: String, txt: String, pos: Vector2) -> Button:
	var b := UiKit.button("", Vector2(170, 126.0 / 1.35), false, 18)
	b.custom_minimum_size = Vector2(170, 126)
	b.position = pos
	var r := Art.rect(art, Vector2(132, 92))
	b.add_child(r)
	r.position = Vector2(19, 2)
	var l := UiKit.label(txt, 18, Color("fff8e6"), 7, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.position = Vector2(0, 82)
	l.size = Vector2(170, 36)
	b.add_child(l)
	var dot := UiKit.badge_dot()
	b.add_child(dot)
	dot.position = Vector2(136, -14)
	b.set_meta("dot", dot)
	return b


func _tick_lives() -> void:
	if GameData.beta():
		life_lbl.text = "∞"
		life_clock.text = tr("Teste")
		return
	var n := GameData.lives_now()
	life_lbl.text = str(n)
	life_clock.text = tr("Cheias") if n >= GameData.LIVES_MAX else GameData.life_clock()


# ---------------- baú de estrelas ----------------

func _open_bau() -> void:
	if popup:
		return
	var k := GameData.chests_opened
	var n_ready := Meta.chests_ready()
	popup = _popup_layer()
	var win := UiKit.window("Baú de Estrelas", 780, "gold", 32)
	UiKit.center_in(popup, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 12)
	var pic := Art.rect("chest_00", Vector2(380, 300))
	pic.pivot_offset = Vector2(190, 270)
	v.add_child(pic)
	if n_ready > 0:
		_wiggle(pic)
	var bar = Widgets.bar(Vector2(560, 46), UiKit.GOLD)
	bar.max_v = float(Meta.CHEST_STEP)
	var have := clampi(GameData.total_stars() - (Meta.chest_threshold(k) - Meta.CHEST_STEP), 0, Meta.CHEST_STEP)
	bar.set_value(float(have), true)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bar)
	if n_ready <= 0:
		v.add_child(UiKit.ink(tr("Faltam %d estrelas") % (Meta.CHEST_STEP - have), 21, UiKit.INK_SOFT))
	# sem prévia: o que vem é surpresa, e o baú pode virar de ferro, ouro ou lendário ao abrir
	var row := UiKit.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for i in 4:
		var chip := UiKit.label(tr(Meta.CHEST_TIERS[i]), 20, Meta.CHEST_COLORS[i], 6, HORIZONTAL_ALIGNMENT_CENTER)
		row.add_child(chip)
		if i < 3:
			row.add_child(UiKit.label("›", 22, UiKit.INK_SOFT, 0))
	v.add_child(UiKit.wrap(UiKit.ink(tr("Surpresa! Ao abrir, o baú pode subir de raridade. Quanto mais raro, melhor o que vem dentro."), 20, UiKit.INK_SOFT), 680.0))
	var ob := UiKit.button("Abrir!" if n_ready > 0 else "Fechar", Vector2(440, 78), n_ready > 0, 32)
	ob.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ob.pressed.connect(_do_open_bau if n_ready > 0 else _close_popup)
	v.add_child(ob)
	if n_ready > 1:
		var todos := UiKit.button(tr("Abrir todos (%d)") % n_ready, Vector2(440, 70), false, 26)
		todos.name = "AbrirTodos"
		todos.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		todos.pressed.connect(_do_open_todos)
		v.add_child(todos)
	UiKit.keys(popup, {KEY_ENTER: ob, KEY_ESCAPE: ob} if n_ready <= 0 else {KEY_ENTER: ob})
	UiKit.pop_in(win)


## Todos os baús acumulados de uma vez: uma abertura só, com a soma e a maior raridade.
func _do_open_todos() -> void:
	var got := Meta.open_all()
	_close_popup()
	if got.is_empty():
		return
	var conta: Array = got["_conta"]
	got.erase("_conta")
	var partes := []
	for i in 4:
		if int(conta[i]) > 0:
			partes.append("%d %s" % [int(conta[i]), tr(Meta.CHEST_TIERS[i])])
	var r = RewardShow.open(self, got, true, tr("%d baús de uma vez") % conta.reduce(func(a, x): return a + x, 0), ", ".join(partes))
	r.auto = GameData.args.has("qa")
	r.closed.connect(func(): main.goto_map({}))


func _wiggle(c: Control) -> void:
	var tw := c.create_tween().set_loops()
	tw.tween_interval(0.9)
	for a in [0.06, -0.05, 0.035, 0.0]:
		tw.tween_property(c, "rotation", a, 0.07).set_trans(Tween.TRANS_SINE)


func _do_open_bau() -> void:
	var k := GameData.chests_opened + 1
	var got := Meta.open_chest()
	_close_popup()
	if got.is_empty():
		return
	var r = RewardShow.open(self, got, true, tr("Baú de Estrelas %d") % k)
	r.auto = GameData.args.has("qa")
	r.closed.connect(func(): main.goto_map({}))


# ---------------- conquistas secretas ----------------

## As combinações raras: as que faltam aparecem como "???" e só uma dica vaga.
func _open_segredos() -> void:
	if popup:
		return
	popup = _popup_layer()
	var win := UiKit.window("Conquistas secretas", 820, "gold", 32)
	UiKit.center_in(popup, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 10)
	var achadas := 0
	for id in GameData.SECRET_ORDER:
		if GameData.secrets.has(id):
			achadas += 1
	v.add_child(UiKit.wrap(UiKit.ink(tr("%d de %d descobertas. Elas aparecem quando você junta peças especiais raras.") % [achadas, GameData.SECRET_ORDER.size()], 20, UiKit.INK_SOFT), 720.0))
	for id in GameData.SECRET_ORDER:
		var d: Dictionary = GameData.SECRETS[id]
		var tem := GameData.secrets.has(id)
		var h := UiKit.hbox(14, false)
		v.add_child(h)
		var ic := Art.rect("star1" if tem else "star0", Vector2(64, 64))
		h.add_child(ic)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		t.add_child(UiKit.ink(str(d["name"]) if tem else "???", 24, UiKit.INK if tem else UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))
		var how := tr(str(d["how"])) if tem else tr("Uma combinação que ninguém viu ainda...")
		if tem:
			how += "  " + tr("(%dx)") % int(GameData.secrets[id])
		t.add_child(UiKit.wrap(UiKit.ink(how, 18, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT), 600.0))
	var ob := UiKit.button("Fechar", Vector2(360, 70), true, 26)
	ob.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ob.pressed.connect(_close_popup)
	v.add_child(ob)
	UiKit.pop_in(win)


# ---------------- presente do dia ----------------

## Calendário de 7 dias: avança a cada dia em que o jogador entra (não zera se faltar). Seis cartões e, embaixo,
## o 7º dia em destaque: baú de Ouro para cima e, para quem está no teste, o Cavalo de Natal.
func _open_diario() -> void:
	if popup:
		return
	popup = _popup_layer()
	var win := UiKit.window("Presente do dia", 860, "gold", 34)
	UiKit.center_in(popup, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 14)
	var semana := GameData.daily_i / 7
	var hoje := GameData.daily_i % 7
	var pronto := GameData.daily_ready()
	var skin := GameData.skin_de_teste()
	var falta := 6 - hoje
	var frase := tr("É hoje! O presente grande chegou.") if falta == 0 else (tr("Amanhã é dia do presente grande!") if falta == 1 else tr("Faltam %d dias para o presente grande.") % falta)
	v.add_child(UiKit.wrap(UiKit.ink(frase, 23, UiKit.P_ACTION, HORIZONTAL_ALIGNMENT_CENTER, true), 760.0))
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 12)
	grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(grade)
	for i in 6:
		grade.add_child(_dia_card(i, GameData.daily_reward(semana * 7 + i), hoje, pronto))
	v.add_child(_dia_grande(GameData.daily_reward(semana * 7 + 6), hoje, pronto, skin))
	v.add_child(UiKit.wrap(UiKit.ink("Se faltar um dia, o calendário espera por você.", 17, UiKit.INK_SOFT), 720.0))
	var ob := UiKit.button("Pegar!" if pronto else "Fechar", Vector2(420, 82), true, 34)
	ob.name = "PegarDiario"
	ob.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ob)
	if pronto:
		UiKit.pulse(ob, 1.05, 1.0)
	UiKit.pop_in(win)
	var fim := [false]
	ob.pressed.connect(func(): fim[0] = true)
	UiKit.keys(win, {KEY_ESCAPE: ob, KEY_ENTER: ob})
	while not fim[0] and is_instance_valid(win):
		await get_tree().process_frame
	_close_popup()
	if not pronto:
		return
	var got := GameData.daily_take()
	if got.has("bau"):
		var c := Meta.open_daily_chest()
		c["coins"] = int(c.get("coins", 0)) + int(got.get("coins", 0))   # só para mostrar: já foram entregues
		var r = RewardShow.open(self, c, true, tr("Baú do 7º dia"))
		await r.closed
	elif not got.is_empty():
		var r = RewardShow.open(self, got, false, tr("Presente do dia"))
		await r.closed
	if got.has("skin_cavalo_natal") and is_inside_tree():
		await _ganhou_cavalo()
	if is_inside_tree():
		main.goto_map({})


## Um dia comum: número, até três prêmios com desenho e quantidade, e o visto de quem já pegou.
func _dia_card(i: int, rew: Dictionary, hoje: int, pronto: bool) -> Control:
	var foi := i < hoje
	var agora := i == hoje and pronto
	var c := PanelContainer.new()
	var borda := UiKit.GOLD if agora else (Color("7fae6a") if foi else Color("8a6a3a"))
	c.add_theme_stylebox_override("panel", UiKit.sb(Color("5a3c1c") if agora else (Color("38482c") if foi else Color("3c2a1a")), borda, 5 if agora else 3, 18, 8.0))
	c.custom_minimum_size = Vector2(250, 196)
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 6)
	c.add_child(cv)
	cv.add_child(UiKit.label(tr("Hoje") if agora else tr("Dia %d") % (i + 1), 22, UiKit.GOLD if agora else UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_CENTER, true))
	var h := UiKit.hbox(4)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_child(h)
	var lado := 104.0 if rew.size() == 1 else (88.0 if rew.size() == 2 else 70.0)
	for k: String in rew:
		var u := VBoxContainer.new()
		u.add_theme_constant_override("separation", -4)
		h.add_child(u)
		var ic := Art.rect("coin00" if k == "coins" else "it_" + k, Vector2(lado, lado))
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		u.add_child(ic)
		u.add_child(UiKit.label(UiKit.fmt_int(int(rew[k])) if k == "coins" else "x%d" % int(rew[k]), 21 if rew.size() < 3 else 18, Color.WHITE, 6, HORIZONTAL_ALIGNMENT_CENTER, true))
	if foi:
		h.modulate = Color(1, 1, 1, 0.45)
		var ok := Hud.Check.new()
		ok.custom_minimum_size = Vector2(40, 40)
		ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(ok)
	elif agora:
		UiKit.pulse(c, 1.03, 0.9)
	return c


## O 7º dia ocupa a largura toda. No teste, o cavalo de gorro aparece vivo, com o aviso de quando ele entra no jogo.
func _dia_grande(rew: Dictionary, hoje: int, pronto: bool, skin: bool) -> Control:
	var agora := hoje == 6 and pronto
	var c := PanelContainer.new()
	c.name = "Dia7"
	c.add_theme_stylebox_override("panel", UiKit.sb(Color("7a1f26") if skin else Color("4a3212"), UiKit.GOLD, 6 if agora else 4, 22, 10.0))
	c.custom_minimum_size = Vector2(774, 250)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	c.add_child(h)
	var quadro := Control.new()
	quadro.custom_minimum_size = Vector2(290, 236)
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quadro.clip_contents = true
	h.add_child(quadro)
	if skin:
		quadro.draw.connect(func(): quadro.draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(-20, -40, 330, 330), Rect2(896, 128, 128, 128), Color(1, 0.85, 0.5, 0.55)))
		var a = Actor.new()
		a.look = "cavalo_natal"
		a.position = Vector2(150, 226)
		a.scale = Vector2(-0.88, 0.88)
		quadro.add_child(a)
	else:
		var bau := Art.rect("chest_00", Vector2(270, 220))
		quadro.add_child(bau)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UiKit.label(tr("Hoje") if agora else tr("Dia %d") % 7, 22, UiKit.GOLD, 5, HORIZONTAL_ALIGNMENT_LEFT, true))
	if skin:
		v.add_child(UiKit.wrap(UiKit.label("Cavalo de Natal", 30, Color.WHITE, 7, HORIZONTAL_ALIGNMENT_LEFT, true), 440.0))
		v.add_child(UiKit.wrap(UiKit.label("Exclusivo de quem participou do teste.", 18, Color("ffe3b0"), 4), 440.0))
		var selo := PanelContainer.new()
		selo.name = "LiberadoNa"
		selo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var fundo := UiKit.sb(Color("f2c14a"), Color("5a3205"), 3, 12, 5.0)
		fundo.content_margin_left = 14
		fundo.content_margin_right = 14
		selo.add_theme_stylebox_override("panel", fundo)
		selo.add_child(UiKit.label(tr("LIBERADO NA FASE %d") % GameData.CAV_AT if not GameData.cav_aberto() else tr("PRONTO PARA USAR"), 21, Color("4a2404"), 0, HORIZONTAL_ALIGNMENT_CENTER, true))
		v.add_child(selo)
	else:
		v.add_child(UiKit.wrap(UiKit.label("Baú de Ouro ou Lendário", 28, Color.WHITE, 7, HORIZONTAL_ALIGNMENT_LEFT, true), 440.0))
	var pr := UiKit.hbox(8)
	pr.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(pr)
	if skin:
		pr.add_child(Art.rect("chest_00", Vector2(64, 52)))
		pr.add_child(UiKit.label("+", 22, Color.WHITE, 5))
	pr.add_child(Art.rect("coin00", Vector2(48, 48)))
	pr.add_child(UiKit.label(UiKit.fmt_int(int(rew["coins"])), 23, Color.WHITE, 6, HORIZONTAL_ALIGNMENT_LEFT, true))
	if agora:
		UiKit.pulse(c, 1.02, 0.9)
	return c


## A entrega do cavalo: ele grande, o que é e quando vai para a luta.
func _ganhou_cavalo() -> void:
	var quadro := Control.new()
	quadro.custom_minimum_size = Vector2(460, 370)
	quadro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a = Actor.new()
	a.look = "cavalo_natal"
	a.position = Vector2(236, 350)
	a.scale = Vector2(-1.42, 1.42)
	quadro.add_child(a)
	a.celebrate(true)
	Sfx.play("fanfare")
	Sfx.play("chime", 1.2)
	Vibra.ev("chest")
	var aberto := GameData.cav_aberto()
	var g = Guide.open(self, [{"title": "O Cavalo de Natal é seu!", "art": quadro, "text": "Ele já está com o Cavaleiro. Troque a aparência quando quiser, na Igreja." if aberto else tr("Só quem participou do teste tem este gorro. Ele espera por você na fase %d, quando o Cavaleiro entra na luta.") % GameData.CAV_AT, "ok": "Feliz Natal!"}])
	await g.closed


## Ano-Novo: roupas brancas para Téo e Mirela, para quem abrir o jogo de 1 a 3 de janeiro.
func _ano_novo() -> void:
	var quadro := Control.new()
	quadro.custom_minimum_size = Vector2(520, 330)
	quadro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var a = Actor.new()
		a.look = ["teo_ano", "mirela_ano"][i]
		a.position = Vector2(150 + 220 * i, 310)
		a.scale = Vector2(-1.5 if i == 0 else 1.5, 1.5)
		quadro.add_child(a)
		a.celebrate(true)
	Sfx.play("fanfare")
	Vibra.ev("chest")
	var tx := "Téo e Mirela ganharam roupas brancas de réveillon. Troque quando quiser, nos Detalhes de cada um."
	if not Guilda.liberada():
		tx = tr("Dois heróis já separaram a roupa branca: Téo e Mirela. Eles esperam por você na guilda, que abre na fase %d.") % Guilda.ABRE
	elif not Guilda.tem("teo"):
		tx = "Téo e Mirela já separaram a roupa branca. Quando entrarem para a sua guilda, chegam vestidos para a festa."
	var g = Guide.open(self, [{"title": "Feliz Ano-Novo!", "art": quadro, "text": tx, "ok": "Feliz 2027!"}])
	await g.closed


## Fogos discretos no alto do mapa, só nos dias da festa.
func _fogos() -> void:
	if GameData.args.has("qa") or GameData.autotest:
		return
	var tm2 := Timer.new()
	tm2.wait_time = 2.2
	tm2.autostart = true
	add_child(tm2)
	tm2.timeout.connect(func():
		if popup != null:
			return
		var p := Vector2(randf_range(90, 810), cam + TOP_H + randf_range(60, 330))
		var c: Color = [Color("ffd84a"), Color("ff7a9a"), Color("7ad0ff"), Color("b0f090")].pick_random()
		fx.burst(p, c, 20, 300, 9, 0.9)
		fx.sparkles(p, c.lightened(0.4), 12, 90, 1.3))


# ---------------- novidades ----------------

## Um cartão por novidade, na hora em que ela aparece; o botão leva direto a ela.
func _show_news(n: int) -> void:
	for key in Unlocks.cards_for(n):
		if GameData.seen_story.has("novo_" + key) or GameData.autotest:
			continue
		GameData.seen_story["novo_" + key] = true
		GameData.save_game()
		var c: Dictionary = Unlocks.CARDS[key]
		var art := "chest_00" if c["art"] == "bau" else str(c["art"])
		var g = Guide.open(self, [{"title": c["title"], "text": c["text"], "art": Art.rect(art, Vector2(340, 280)), "ok": "Ver agora" if c["go"] != "" else "Entendi!"}])
		await g.closed
		if not is_inside_tree():
			return
		if c["go"] == "vila":
			main.goto_village()
			return
		if c["go"] == "loja":
			main.goto_village("loja")
			return
		if c["go"] == "igreja":
			main.goto_igreja()
			return
		if c["go"] == "guilda":
			main.goto_guilda()
			return
		if c["go"] == "cidade":
			main.goto_city({"forja": "forja", "arvore": "arvore"}.get(key, "treino"))
			return
		if c["go"] == "bau" and Meta.chests_ready() > 0:
			_open_bau()
			return


func _key(b: Button) -> void:
	if popup == null:
		UiKit.activate(b)


func _pulse_play() -> void:
	if GameData.act_done:
		return
	var tw := play_btn.create_tween().set_loops()
	tw.tween_interval(1.2)
	tw.tween_callback(func(): play_btn.pivot_offset = play_btn.size / 2.0)
	tw.tween_property(play_btn, "scale", Vector2(1.06, 1.06), 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(play_btn, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK)


func _maybe_tip() -> void:
	await get_tree().create_timer(1.0).timeout
	if popup != null or not is_inside_tree():
		return
	if GameData.unlocked <= 1:
		UiKit.tip(ui, "tip_map_play", "Comece por aqui!", Vector2(450, Lay.h() - Lay.bottom() - FOOT_H), false)


func _stage_rewards(n: int) -> Dictionary:
	var first := GameData.stage_stars(n) == 0
	var coins := GameData.ouro_fase(n, first)
	return {"coins": coins, "first": first}


func _popup_layer() -> Control:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	var p := Control.new()
	p.theme = UiKit.get_theme()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(p)
	UiKit.dim(p, 0.6, _close_popup)
	return p


## Inimigos da fase sem repetir: [[id, quantos], ...]
func _foes(st: Dictionary) -> Array:
	var out := []
	for id in st.enemies:
		var hit := false
		for o in out:
			if o[0] == id:
				o[1] += 1
				hit = true
		if not hit:
			out.append([id, 1])
	return out


## Janela da fase: quem enfrentar, o que cumprir e Jogar. O resto mora em "Detalhes".
func _open_stage(n: int) -> void:
	if popup:
		return
	var st := GameData.stage(n)
	var hard := bool(st.hard)
	popup = _popup_layer()
	var win := UiKit.window(str(st.title), 760, "danger" if hard else "gold", 34)
	var cc := UiKit.center_in(popup, win)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 18)
	var stw = Widgets.Stars.new()
	stw.count = 3
	stw.lit = GameData.stage_stars(n)
	stw.star_size = 38
	stw.custom_minimum_size = Vector2(340, 96)
	v.add_child(stw)
	# inimigos: só o retrato e quantos são
	var foes := UiKit.hbox(18)
	v.add_child(foes)
	for f in _foes(st):
		var e: Dictionary = GameData.ENEMIES[f[0]]
		var boss := bool(e.get("boss", false))
		var por := Widgets.portrait(str(e["look"]), 190.0 if not boss else 220.0, boss)
		foes.add_child(por)
		if int(f[1]) > 1:
			var cnt := PanelContainer.new()
			cnt.theme_type_variation = "Badge"
			cnt.add_child(UiKit.label("x%d" % int(f[1]), 22, UiKit.GOLD, 3, HORIZONTAL_ALIGNMENT_CENTER, true))
			por.add_child(cnt)
			cnt.position = Vector2(por.custom_minimum_size.x - 40, -4)
	# objetivos em fichas (só quando há algo além de vencer)
	var obj := UiKit.hbox(12)
	v.add_child(obj)
	if hard:
		obj.add_child(Widgets.chip(Widgets.IC_MOVES, tr("%d jogadas") % int(st.moves), "", "", Color("ffd2c0"), 23))
	if int(st.ice) > 0:
		obj.add_child(Widgets.chip(Widgets.IC_ICE, str(int(st.ice)), "", "", Color("cfeaff"), 25))
	if int(st.collect) > 0:
		obj.add_child(Widgets.chip(Widgets.IC_ACORN, str(int(st.collect)), "", "", UiKit.GOLD, 25))
	for q in [["tochas", "ic_tocha", Color("ffd08a")], ["cipos", "ic_esporo" if int(st.esporos) > 0 else "ic_cipo", Color("dcbaff") if int(st.esporos) > 0 else Color("c4f0a0")]]:
		if int(st[q[0]]) > 0:
			var ch := Widgets.chip(4, str(int(st[q[0]])), "", "", q[2], 25)
			ch.icon_node.visible = false
			var pic := Art.rect(q[1], Vector2(46, 46))
			ch.icon_node.get_parent().add_child(pic)
			ch.icon_node.get_parent().move_child(pic, 0)
			obj.add_child(ch)
	obj.visible = obj.get_child_count() > 0
	if bool(st.duo):
		v.add_child(UiKit.ink("Os dois lutam ao mesmo tempo!", 22, UiKit.P_LACK, HORIZONTAL_ALIGNMENT_CENTER, true))
	# escolha do poder, da arma do Cavaleiro e aviso do lobo
	if Unlocks.has("poder"):
		v.add_child(_power_row())
	# na 135 ele ainda não se juntou a Arch: escolher a arma dele antes da luta contaria a surpresa
	if GameData.cav_fights(n) and GameData.unlocked > GameData.CAV_AT:
		v.add_child(_cav_row())
	if GameData.pet_fights(n) and not GameData.cav_fights(n):
		var lr := UiKit.hbox(10)
		lr.add_child(Art.rect("ui_pata", Vector2(52, 52)))
		lr.add_child(UiKit.ink("Seu lobo luta ao seu lado!", 21, UiKit.P_ACTION, HORIZONTAL_ALIGNMENT_CENTER, true))
		v.add_child(lr)
	elif n == 40 and GameData.pet == 0:
		v.add_child(UiKit.wrap(UiKit.ink("Dica: cure o filhote em Alcor antes desta luta. Ele ajuda!", 20, UiKit.P_LACK, HORIZONTAL_ALIGNMENT_CENTER, true), 640.0))
	# consumível: um toque liga, outro desliga
	if Unlocks.has("consumiveis") and not Meta.owned_boosters().is_empty():
		v.add_child(_booster_row())
	if Unlocks.has("vila") and GameData.hp < GameData.max_hp() * 0.4:
		v.add_child(UiKit.ink("Arch está ferido. Descanse na Vila!", 20, UiKit.P_LACK, HORIZONTAL_ALIGNMENT_CENTER, true))
	popup_play = UiKit.button("Jogar", Vector2(480, 92), true, 40)
	popup_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	popup_play.pressed.connect(_play.bind(n))
	v.add_child(popup_play)
	var more := UiKit.hbox(14)
	v.add_child(more)
	if Unlocks.has("itens"):
		var det := UiKit.button("Detalhes", Vector2(230, 62), false, 21)
		det.pressed.connect(_details.bind(n))
		more.add_child(det)
	if GameData.stage_stars(n) > 0 and Unlocks.has("colheita"):
		var qb := UiKit.button("Colheita rápida", Vector2(330, 62), false, 21, "buy")
		qb.disabled = GameData.lives_now() <= 0
		qb.pressed.connect(_quick.bind(n))
		more.add_child(qb)
	more.visible = more.get_child_count() > 0
	# fechar: X no canto da janela
	var close := UiKit.round_button("✕", 74.0, "", "danger")
	win.add_child(close)
	close.top_level = false
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(_close_popup)
	UiKit.keys(popup, {KEY_ESCAPE: close, KEY_ENTER: popup_play, KEY_SPACE: popup_play})
	UiKit.pop_in(win)


## Prende um filho à altura do botão, seja ela qual for: de x até a borda, ou com a largura dada.
func _encaixa(c: Control, x: float, larg := 0.0) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT if larg == 0.0 else Control.PRESET_LEFT_WIDE)
	c.offset_left = x
	c.offset_right = -10.0 if larg == 0.0 else x + larg
	c.offset_top = 0.0
	c.offset_bottom = -6.0
	if c is Label:
		c.add_theme_constant_override("line_spacing", -8)


## "-1 coração" no canto do botão Jogar.
## Poder do arco: Disparo Certeiro ou Flecha de Corda.
func _power_row() -> Control:
	var row := UiKit.hbox(12)
	var ids: Array = GameData.powers_open()
	var bw := 318.0 if ids.size() <= 2 else 226.0
	for id: String in ids:
		var d: Dictionary = GameData.POWERS[id]
		var b := UiKit.button("", Vector2(bw, 84), GameData.power_id() == id, 18)
		var ic := Art.rect("eq_arco" if id == "mira" else str(d["icon"]), Vector2(70, 70))
		b.add_child(ic)
		_encaixa(ic, 8.0, 70.0)
		var l := UiKit.label(str(d["name"]), 18 if ids.size() > 2 else 19, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_encaixa(l, 76.0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		b.pressed.connect(func():
			GameData.power = id
			GameData.save_game()
			for o in row.get_children():
				o.theme_type_variation = "Primary" if o == b else ""
			UiKit.toast(popup, str(d["desc"]), b.get_global_rect().get_center() + Vector2(0, -76)))
		row.add_child(b)
	return row


## Arma do Cavaleiro: maça e escudo de torre ou espada de duas mãos.
func _cav_row() -> Control:
	var row := UiKit.hbox(12)
	for id: String in ["maca", "espada"]:
		var d: Dictionary = GameData.CAV_ARMAS[id]
		var b := UiKit.button("", Vector2(318, 84), GameData.cav_arma == id, 18)
		b.name = "Arma_" + id
		var ic := Art.rect(str(d["icon"]), Vector2(74, 74))
		b.add_child(ic)
		_encaixa(ic, 8.0, 74.0)
		var l := UiKit.label(str(d["name"]), 19, Color("fff8e6"), 6, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_encaixa(l, 80.0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		b.pressed.connect(func():
			GameData.cav_arma = id
			GameData.save_game()
			for o in row.get_children():
				o.theme_type_variation = "Primary" if o == b else ""
			UiKit.toast(popup, str(d["desc"]), b.get_global_rect().get_center() + Vector2(0, -76)))
		row.add_child(b)
	return row


func _booster_row() -> Control:
	var row := UiKit.hbox(12)
	for k in Meta.owned_boosters():
		var b := UiKit.button("", Vector2(118, 118.0 / 1.35), GameData.next_booster == k, 18)
		b.custom_minimum_size = Vector2(118, 118)
		var ic := Art.rect("it_" + k, Vector2(92, 92))
		b.add_child(ic)
		ic.position = Vector2(13, 8)
		var c := UiKit.label(str(GameData.mat(k)), 22, Color.WHITE, 7, HORIZONTAL_ALIGNMENT_RIGHT, true)
		c.position = Vector2(58, 72)
		c.size = Vector2(52, 40)
		b.add_child(c)
		b.pressed.connect(func():
			var on: bool = GameData.next_booster != k
			Meta.select_booster(k if on else "")
			for o in row.get_children():
				o.theme_type_variation = "Primary" if o == b and on else ""
			if on:
				var p := b.get_global_rect().get_center() + Vector2(0, -76)
				UiKit.toast(popup, str(GameData.MATERIALS[k]["desc"]), p))
		row.add_child(b)
	return row


## Detalhes: vida, golpe, habilidade e item de cada bicho, e quanto a fase rende.
func _details(n: int) -> void:
	var st := GameData.stage(n)
	var layer := CanvasLayer.new()
	layer.layer = 16
	add_child(layer)
	var root := Control.new()
	root.theme = UiKit.get_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	UiKit.dim(root, 0.5, layer.queue_free)
	var win := UiKit.window(tr("Fase %d") % n, 850, "wood", 32)
	UiKit.center_in(root, win)
	var v := UiKit.body(win)
	v.add_theme_constant_override("separation", 12)
	for f in _foes(st):
		var e := GameData.enemy_stats(f[0], n)
		var h := UiKit.hbox(16, false)
		v.add_child(h)
		var por := Widgets.portrait(str(e["look"]), 120.0, bool(e.get("boss", false)))
		por.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(por)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 0)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(c)
		c.add_child(UiKit.ink(str(e["name"]), 22, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
		var line := tr("Saúde %d") % int(e["hp"])
		if int(e["every"]) > 0:
			line += "  ·  " + tr("Ataca %d a cada %d turnos") % [int(e["atk"]), int(e["every"])]
			if GameData.unlocked >= GameData.TIPO_AT:
				line += "  ·  " + tr("Golpe mágico" if str(e.get("tipo", "fisico")) == "magico" else "Golpe físico")
		c.add_child(UiKit.ink(line, 17, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT))
		var ab := str(e.get("ability", ""))
		if ab != "":
			var a: Dictionary = GameData.ABILITY_INFO[ab]
			var al := UiKit.wrap(UiKit.ink("%s: %s" % [tr(a["name"]), tr(a["desc"])], 17, UiKit.P_LACK, HORIZONTAL_ALIGNMENT_LEFT), 600.0)
			c.add_child(al)
		var dr := UiKit.hbox(6, false)
		c.add_child(dr)
		dr.add_child(UiKit.ink("Solta", 17, UiKit.INK_SOFT))
		dr.add_child(Widgets.icon(0, 16, str(e["drop"])))
		dr.add_child(UiKit.ink("x%d" % GameData.drop_amount(e, n), 18, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
		var ex: Dictionary = e.get("extra", {})
		for k in ex:
			dr.add_child(Widgets.icon(0, 16, k))
			dr.add_child(UiKit.ink("x%d" % int(ex[k]), 18, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(UiKit.divider(740))
	v.add_child(UiKit.ink("A fase rende", 22, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
	var rew := UiKit.hbox(14)
	v.add_child(rew)
	rew.add_child(Widgets.tile("coins", "%d+" % int(_stage_rewards(n)["coins"]), 0, 104.0, Callable(), true))
	# até 3 itens em destaque (os que mais fazem falta); o resto vai numa linha miúda
	var rg := GameData.stage_range(n)
	var pede := Meta.needs_raw(3)
	var ks: Array = rg.keys()
	ks.sort_custom(func(a, b): return int(pede.get(a, 0)) - GameData.mat(a) > int(pede.get(b, 0)) - GameData.mat(b))
	var resto := UiKit.hbox(8)
	resto.add_child(UiKit.ink("E mais:", 17, UiKit.INK_SOFT))
	for i in ks.size():
		var k: String = ks[i]
		var lo := int(rg[k][0])
		var hi := int(rg[k][1])
		var txt := ("%d–%d" % [lo, hi]) if lo != hi else str(hi)
		if i < 3:
			rew.add_child(Widgets.tile(k, txt, 0, 112.0, _item_info.bind(k), true))
		else:
			var ic := Widgets.icon(0, 14, k)
			ic.mouse_filter = Control.MOUSE_FILTER_PASS
			ic.gui_input.connect(Widgets._tap_input.bind(ic, _item_info.bind(k)))
			resto.add_child(ic)
			resto.add_child(UiKit.ink(txt, 17, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, true))
	if ks.size() > 3:
		v.add_child(resto)
	else:
		resto.queue_free()
	v.add_child(UiKit.wrap(UiKit.ink("Com 3 estrelas você ganha o máximo.", 18, UiKit.INK_SOFT), 720.0))
	if Meta.streak_specials() > 0:
		v.add_child(UiKit.wrap(UiKit.ink("Vitórias seguidas: você começa com uma peça especial!", 18, UiKit.P_ACTION, HORIZONTAL_ALIGNMENT_CENTER, true), 720.0))
	var b := UiKit.button("Fechar", Vector2(300, 66), true, 25)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(layer.queue_free)
	v.add_child(b)
	UiKit.keys(win, {KEY_ESCAPE: b, KEY_ENTER: b})
	UiKit.pop_in(win)


func _item_info(k: String) -> void:
	ItemInfo.open(self, k, main)


## Colheita rápida: gasta 1 vida e entrega na hora os itens da fase, sem jogar de novo.
func _quick(n: int) -> void:
	var got: Dictionary = preload("res://scripts/meta.gd").quick_farm(n)
	if got.is_empty():
		Sfx.play("nope")
		return
	_tick_lives()
	var r = RewardShow.open(self, got, false, "Colheita rápida", str(GameData.stage(n).title))
	r.closed.connect(func():
		_close_popup()
		_open_stage(n))


func _play(n: int) -> void:
	if not GameData.can_play():
		Lives.open(self)
		return
	if popup_play:
		popup_play.disabled = true
	main.goto_battle(n)


func _dim_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_close_popup()


func _close_popup() -> void:
	if popup:
		popup.get_parent().queue_free()
		popup = null
		popup_play = null


# ---------------- bandeira de região (primeira vez) ----------------

func _check_region_intro(n: int) -> void:
	var r := GameData.region_of(n)
	var key := "r%d" % r
	if GameData.seen_story.has(key) or r >= GameData.REGION_INTRO.size() or GameData.act_done:
		return
	if GameData.autotest and not GameData.args.has("banner"):
		return
	GameData.seen_story[key] = true
	GameData.save_game()
	await get_tree().create_timer(1.6 if n > 1 else 0.6).timeout
	var info: Dictionary = GameData.REGION_INTRO[r]
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.01, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var by := Lay.h() * 0.34
	bg.position = Vector2(0, by)
	bg.size = Vector2(900, 330)
	layer.add_child(bg)
	for y in [0.0, 324.0]:
		var line := ColorRect.new()
		line.color = Color("c9a54a")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.position = Vector2(0, y)
		line.size = Vector2(900, 6)
		bg.add_child(line)
	var banner := VBoxContainer.new()
	banner.theme = UiKit.get_theme()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.alignment = BoxContainer.ALIGNMENT_CENTER
	banner.position = Vector2(30, by + 30)
	banner.size = Vector2(840, 240)
	layer.add_child(banner)
	banner.add_child(UiKit.label("— Nova região —", 22, Color(1, 0.95, 0.85, 0.8), 4, HORIZONTAL_ALIGNMENT_CENTER))
	banner.add_child(UiKit.label(str(info["title"]), 60, UiKit.GOLD, 9, HORIZONTAL_ALIGNMENT_CENTER))
	var txt := UiKit.label(str(info["text"]), 24, UiKit.CREAM, 5, HORIZONTAL_ALIGNMENT_CENTER)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_child(txt)
	banner.modulate.a = 0.0
	bg.modulate.a = 0.0
	Sfx.play("fanfare", 0.8, -6.0)
	var tw := layer.create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(bg, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(banner, "position:y", by + 14.0, 3.8)
	tw.tween_interval(0.1)
	tw.tween_property(banner, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(bg, "modulate:a", 0.0, 0.6)
	tw.tween_callback(layer.queue_free)
	await tw.finished
