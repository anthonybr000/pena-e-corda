extends Node2D
## Tabuleiro match-3: lógica, animação dos conjuntos, especiais, gelo, bolotas, dica e embaralhar.

signal pieces_cleared(entries: Array)
signal group_formed(shape: String, kind: int, center: Vector2, count: int, combo: int)
signal cascade(combo: int)
signal move_done
signal settled(combo: int)
signal shake(amount: float)
signal hitstop(duration: float)
signal ice_cracked(pos: Vector2, broken: bool)
signal collected(pos: Vector2)
signal shuffled
signal tocha_acesa(pos: Vector2, faltam: int)
signal cipo_cortado(pos: Vector2)
signal flash(color: Color, alpha: float)
## combinação rara descoberta (id da tabela SEGREDOS) — a batalha mostra o nome e a conquista
signal secret_combo(id: String, pos: Vector2)
signal dupla(ka: int, kb: int, pos: Vector2)   # duas peças especiais trocadas entre si
signal pedra_quebrada(pos: Vector2, faltam: int)
## evento de "juice" (nome da tabela Juice, nível, posição no espaço do fx, direção do tremor)
signal juice(ev: String, level: int, pos: Vector2, dir: Vector2)

const Piece = preload("res://scripts/piece.gd")
const Juice = preload("res://scripts/juice.gd")
const Queda = preload("res://scripts/queda.gd")
const Art = preload("res://scripts/art.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Veu = preload("res://scripts/veu.gd")
const COMBO_COLS := [Color.WHITE, Color.WHITE, Color("bff0ff"), Color("ffe58a"), Color("ffb347"), Color("ff7ad9"), Color("c08cff"), Color("ff5a5a")]
const COLLECT := 9
const TOCHA := 10
const CIPO := 3
const PATA := 5             # peça do lobo (só com o lobo na luta)
const COR := 11             # peça de cores (5 em linha): troca com qualquer peça e apaga a cor dela
const PEDRA := 12           # pedra: não troca nem forma conjunto; racha com conjuntos ao lado (ice = resistência)
const SP_NONE := 0
const SP_LINE_H := 1
const SP_LINE_V := 2
const SP_BOMB := 3
const SP_CROSS := 4
const SP_CROSS3 := 5
const SP_MEGA := 6
const SP_COLOR := 7
## Combinações raras: juntar 3 ou mais especiais encostados, ou a peça de cores com outro especial.
const SEGREDOS := ["rosa", "tempestade", "terremoto", "erupcao", "aurora", "chuva", "constelacao", "furia"]
const NONE := Vector2i(-1, -1)

var W := 8
var H := 8
var cell := 86.0
var kinds: Array = [0, 1, 2, 3, 4]
var grid: Array = []
var fx: Node2D
var busy := false
var locked := false
var combo := 0
var idle_t := 0.0
var hint_cells: Array = []
var demo_on := false   # a mão do tutorial está na tela (a dica automática espera)
var sel := NONE
var drag_start := Vector2.ZERO
var dragging := false
var collect_to_spawn := 0
var collect_on_board := 0
var ice_total := 0
var quadrados := true       # 2x2 de peças iguais também forma conjunto
var so_troca := []          # tutorial: a única troca aceita agora [de, para]
var escolhe := Callable()   # item da bolsa: o próximo toque escolhe uma peça (recebe a casa)
var tochas := 0             # quantas tochas a fase tem
var cipos := 0              # cipós no começo (0 = a fase não tem)
var pedras := 0             # pedras no começo (0 = a fase não tem)
var teia := false           # o que prende peças aqui é teia de aranha (luta da guilda)
var esporo := false         # os cipós desta fase são os esporos da mina (roxos, venenosos)
var lanterna := false       # mina: a lanterna do cavalo já ilumina dois terços do tabuleiro
var escuro := 0             # 0 = claro; 1 = metade de baixo escura; 2 = tudo escuro (só a luz dos conjuntos e das tochas)
var luz := {}               # casa -> jogadas que ainda fica iluminada (escuridão)
var tinta := {}             # casa -> jogadas que a tinta do polvo ainda cobre
var tinta_cor := Color(0.17, 0.08, 0.33)   # tinta do polvo; a lama dos goblins é marrom
var veu: ColorRect          # escuridão e tinta (scripts/veu.gd)
var cortou := false         # algum cipó foi cortado nesta jogada
var rng := RandomNumberGenerator.new()
var _pop_seq := 0
var _time := 0.0
var _parts := 1.0          # multiplicador de partículas da onda atual (Juice)
var _aura := 0.0           # aura de combo em volta do tabuleiro (0..1)
var _aura_combo := 0       # combo mostrado no selo
var _aura_pop := 0.0
var _land_seq := 0
var _land_ms := 0
var _font: Font
var _emp := Vector2.ZERO    # direção da força da onda atual (os cacos herdam)
var _fired_now: Array = []

var clip: Control
var layer: Node2D
var overlay: Node2D


func setup(w: int, h: int, cell_size: float, kinds_list: Array, ice_count: int, collect_count: int, fx_node: Node2D) -> void:
	W = w
	H = h
	cell = cell_size
	kinds = kinds_list
	fx = fx_node
	collect_to_spawn = collect_count
	rng.randomize()
	if GameData.args.has("seed"):
		rng.seed = int(GameData.args.seed)
	clip = Control.new()
	clip.clip_contents = true
	clip.size = Vector2(W * cell, H * cell)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	layer = Node2D.new()
	clip.add_child(layer)
	veu = Veu.new()
	veu.setup(self)
	add_child(veu)
	overlay = Node2D.new()
	add_child(overlay)
	overlay.draw.connect(_draw_overlay)
	grid = []
	for x in W:
		var col := []
		col.resize(H)
		grid.append(col)
	_fill_initial(ice_count)
	queue_redraw()


func board_size() -> Vector2:
	return Vector2(W * cell, H * cell)


func cpos(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * cell, (c.y + 0.5) * cell)


## posição no espaço do nó de efeitos
func wpos(c: Vector2i) -> Vector2:
	return fx.to_local(to_global(cpos(c)))


func _draw() -> void:
	var sz := board_size()
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color("1c2136")
	sh.set_corner_radius_all(16)
	sh.shadow_color = Color(0.05, 0.03, 0.10, 0.45)
	sh.shadow_size = 16
	sh.shadow_offset = Vector2(0, 9)
	draw_style_box(sh, Rect2(Vector2(-8, -8), sz + Vector2(16, 16)))
	var at := Art.tex("peca_atlas")
	for x in W:
		for y in H:
			draw_texture_rect_region(at, Rect2(x * cell + 0.5, y * cell + 0.5, cell - 1.0, cell - 1.0), Rect2(4 * 204 + 6, 4 * 204 + 6, 192, 192), Color.WHITE if (x + y) % 2 == 0 else Color(1.25, 1.22, 1.18))
	# moldura de madeira e ouro (9 fatias)
	var fr := StyleBoxTexture.new()
	fr.texture = Art.tex("frame")
	fr.set_texture_margin_all(24)
	fr.draw_center = false
	draw_style_box(fr, Rect2(Vector2(-18, -18), sz + Vector2(36, 36)))


func _draw_overlay() -> void:
	if sel != NONE and _valid(sel) and grid[sel.x][sel.y] != null:
		var p := cpos(sel)
		var pulse := 0.5 + 0.5 * sin(_time * 8.0)
		_marca(p, cell * (0.49 + 0.02 * pulse), Color(1, 0.9, 0.45, 0.9), 6)
	if hint_cells.size() == 2:
		var a := cpos(hint_cells[0])
		var b := cpos(hint_cells[1])
		var pulse := 0.5 + 0.5 * sin(_time * 6.0)
		for c in [a, b]:
			_marca(c, cell * (0.47 + 0.03 * pulse), Color(1, 1, 1, 0.45 + 0.45 * pulse), 5)
		var mid := (a + b) * 0.5
		var d := (b - a).normalized()
		var n := d.orthogonal()
		var col := Color(1, 0.95, 0.5, 0.6 + 0.4 * pulse)
		overlay.draw_colored_polygon(PackedVector2Array([mid + d * 14, mid - d * 8 + n * 11, mid - d * 8 - n * 11]), col)
	_draw_combo_aura()


func _marca(c: Vector2, r: float, col: Color, w: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = col
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(int(cell * 0.2))
	overlay.draw_style_box(sb, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0))


## Aura de combo: faíscas correm em volta da moldura (mais e mais depressa a cada cascata) e o número
## cresce no canto, batendo a cada onda.
func _draw_combo_aura() -> void:
	if _aura < 0.02:
		return
	var sz := board_size()
	var n := _aura_combo
	var col: Color = COMBO_COLS[mini(n, COMBO_COLS.size() - 1)]
	var pulse := 0.5 + 0.5 * sin(_time * (8.0 + n))
	var rect := Rect2(Vector2(-12, -12), sz + Vector2(24, 24))
	var esp := 5.0 + 1.4 * mini(n, 7) + 3.0 * pulse
	overlay.draw_rect(rect.grow(esp * 0.5), Color(col, 0.20 * _aura), false, esp * 2.6)
	overlay.draw_rect(rect.grow(esp * 0.3), Color(col, 0.55 * _aura), false, esp)
	overlay.draw_rect(rect, Color(1, 1, 1, 0.55 * _aura), false, 2.0)
	var at := Art.tex("fx_atlas")
	var volta := 2.0 * (rect.size.x + rect.size.y)
	var qtd := mini(2 + n, 9)
	for i in qtd:
		var u := fposmod(_time * (0.22 + 0.05 * mini(n, 8)) + float(i) / qtd, 1.0) * volta
		var p := _na_moldura(rect, u)
		var d := (p - _na_moldura(rect, u - 6.0)).angle()
		var c1 := 34.0 + 9.0 * mini(n, 7)
		overlay.draw_set_transform(p, d, Vector2.ONE)
		overlay.draw_texture_rect_region(at, Rect2(-c1 * 1.7, -c1 * 0.30, c1 * 2.0, c1 * 0.60), Rect2(768, 256, 128, 32), Color(col.lightened(0.35), _aura))
		overlay.draw_texture_rect_region(at, Rect2(-c1 * 0.4, -c1 * 0.4, c1 * 0.8, c1 * 0.8), Rect2(896, 0, 128, 128), Color(1, 1, 0.94, _aura))
	overlay.draw_set_transform(Vector2.ZERO)
	if n >= 2:
		if _font == null:
			_font = UiKit.bold_font()
		var txt := tr("COMBO x%d") % n
		var fs := 28 + mini(n, 8) * 5
		var w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var s := 1.0 + 0.55 * _aura_pop
		var c := Vector2(sz.x + 6.0 - (w * 0.5 + 34.0) * s, -fs * 0.55 * s - 8.0)
		var al := minf(1.0, _aura * 2.6)
		overlay.draw_set_transform(c, -0.05 - 0.03 * _aura_pop, Vector2(s, s))
		# faixa inclinada com pontas de flecha
		var h := fs * 0.66
		var fita := PackedVector2Array([Vector2(-w * 0.5 - 30, -h), Vector2(w * 0.5 + 10, -h), Vector2(w * 0.5 + 34, 0), Vector2(w * 0.5 + 10, h), Vector2(-w * 0.5 - 30, h), Vector2(-w * 0.5 - 12, 0)])
		overlay.draw_colored_polygon(fita, Color(0.09, 0.05, 0.10, 0.90 * al))
		fita.append(fita[0])
		overlay.draw_polyline(fita, Color(col, al), 4.0, true)
		overlay.draw_string_outline(_font, Vector2(-w * 0.5, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.13, 0.06, 0.08, al))
		overlay.draw_string(_font, Vector2(-w * 0.5, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.lerp(Color.WHITE, _aura_pop), al))
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Ponto a u pixels do começo da moldura, no sentido do relógio.
func _na_moldura(r: Rect2, u: float) -> Vector2:
	u = fposmod(u, 2.0 * (r.size.x + r.size.y))
	if u < r.size.x:
		return r.position + Vector2(u, 0)
	u -= r.size.x
	if u < r.size.y:
		return r.position + Vector2(r.size.x, u)
	u -= r.size.y
	if u < r.size.x:
		return r.end - Vector2(u, 0)
	return Vector2(r.position.x, r.end.y - (u - r.size.x))


func _process(delta: float) -> void:
	_time += delta
	var target := 0.0
	if busy and combo >= 2:
		target = clampf(0.35 + 0.11 * (combo - 2), 0.0, 1.0)
	_aura = move_toward(_aura, target, delta * (4.0 if target > _aura else 1.6))
	_aura_pop = maxf(0.0, _aura_pop - delta * 4.0)
	if busy and combo > _aura_combo:
		_aura_combo = combo
		_aura_pop = 1.0
	elif not busy and _aura < 0.03:
		_aura_combo = 0
	overlay.queue_redraw()
	if busy or locked:
		idle_t = 0.0
		return
	idle_t += delta
	# nas primeiras fases a dica vem mais cedo: quem está começando não fica parado sem saber o que fazer
	if bool(GameData.settings.hint) and idle_t > (3.5 if GameData.unlocked <= 5 else 7.0) and hint_cells.is_empty() and not demo_on:
		_show_hint()


# ---------------- grade ----------------

func _kcol(k: int) -> Color:
	return GameData.cor_peca(k)


func _valid(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H


func _k(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return -1
	var p = grid[x][y]
	if p == null or p.kind >= COLLECT:
		return -1
	return p.kind


func _new_piece(kind: int, c: Vector2i) -> Node2D:
	var p = Piece.new()
	p.kind = kind
	p.cell = c
	p.size = cell
	p.esporo = esporo
	p.teia = teia
	p.position = cpos(c)
	layer.add_child(p)
	return p


func _fill_initial(ice_count: int) -> void:
	for x in W:
		for y in H:
			grid[x][y] = _new_piece(0, Vector2i(x, y))
	for attempt in 60:
		_randomize_kinds(false)
		if not find_moves().is_empty():
			break
	var cand := []
	for x in W:
		for y in range(1, H):
			cand.append(Vector2i(x, y))
	cand.shuffle()
	ice_total = 0
	for i in mini(ice_count, cand.size()):
		var c: Vector2i = cand[i]
		grid[c.x][c.y].set_ice(2 if rng.randf() < 0.35 else 1)
		ice_total += 1
	_poe_lugar(cand.slice(ice_count))
	if pedras > 0:
		var resto := cand.slice(ice_count)
		resto.shuffle()
		_poe_pedras(resto)
	if find_moves().is_empty():
		for c in cand.slice(0, ice_count):
			grid[c.x][c.y].set_ice(0)
		ice_total = 0
	if collect_to_spawn > 0:
		var c := Vector2i(rng.randi() % W, 0)
		var p = grid[c.x][c.y]
		if p.ice == 0:
			p.set_kind(COLLECT)
			collect_to_spawn -= 1
			collect_on_board += 1
	if escuro == 2:
		# o lampião da entrada: um clarão no meio do tabuleiro nas primeiras jogadas
		ilumina(Vector2i(W / 2, H / 2), 1, 5)
		ilumina(Vector2i(W / 2 - 1, H / 2 - 1), 1, 5)
	_intro_drop()


## Tochas (espalhadas, nunca na borda de cima nem coladas) e cipós (em moitas) do lugar.
func _poe_lugar(livres: Array) -> void:
	var postas := []
	for c in livres:
		if postas.size() >= tochas:
			break
		if c.y < 2 or c.y > H - 2 or postas.any(func(o): return _dist(o, c) < 2.5):
			continue
		grid[c.x][c.y].set_kind(TOCHA)
		postas.append(c)
	tochas = postas.size()
	if cipos <= 0:
		return
	var moitas := livres.filter(func(c): return c.y >= H - 4 and not postas.has(c)).slice(0, 2)
	var n := 0
	for c in moitas:
		if grid[c.x][c.y].kind < COLLECT:
			grid[c.x][c.y].set_ice(CIPO)
			n += 1
	while n < cipos and _espalha(false):
		n += 1


func _casas_cipo() -> Array:
	var out := []
	for x in W:
		for y in H:
			var p = grid[x][y]
			if p != null and p.ice == CIPO:
				out.append(Vector2i(x, y))
	return out


func cipo_left() -> int:
	return _casas_cipo().size()


## Um cipó toma uma peça comum vizinha. Devolve se cresceu.
func _espalha(efeito := true) -> bool:
	var cand := []
	for c in _casas_cipo():
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if _valid(n):
				var p = grid[n.x][n.y]
				if p != null and p.kind < COLLECT and p.ice == 0 and p.special == SP_NONE:
					cand.append(n)
	if cand.is_empty():
		return false
	var alvo: Vector2i = cand[rng.randi() % cand.size()]
	prende(alvo, efeito)
	return true


## Prende a peça com cipó (crescimento no brejo ou a rede do Armadilheiro).
func prende(c: Vector2i, efeito := true) -> void:
	var p = grid[c.x][c.y]
	if p == null:
		return
	p.set_ice(CIPO)
	if efeito:
		p.kill_anim()
		p.scale = Vector2(0.7, 0.7)
		p.anim = p.create_tween()
		p.anim.tween_property(p, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if teia:
			fx.sparkles(wpos(c), Color("eef2ff"), 7, cell * 0.45, 0.6)
		elif esporo:
			fx.sparkles(wpos(c), Color("c78aff"), 7, cell * 0.45, 0.8)
			fx.dust(wpos(c), 4, cell * 0.4, cell * 0.36, 0.7, Color(0.62, 0.40, 0.85, 0.5), 50)
		else:
			fx.feathers(wpos(c), Color("7cd048"), 5, 200, 10, 0.8, "folha")
		Sfx.play("whoosh", 1.3, -8.0)


## Peças comuns soltas, embaralhadas (alvos da rede).
func soltas() -> Array:
	var out := []
	for x in W:
		for y in H:
			var p = grid[x][y]
			if p != null and p.kind < COLLECT and p.ice == 0 and p.special == SP_NONE:
				out.append(Vector2i(x, y))
	out.shuffle()
	return out


## Fim da jogada no brejo: se nenhum cipó foi cortado, um cresce (até 14).
func cresce_cipo() -> bool:
	var n := cipo_left()
	return cipos > 0 and not cortou and n > 0 and n < 14 and _espalha()


func casas_tocha() -> Array:
	var out := []
	for x in W:
		for y in H:
			var p = grid[x][y]
			if p != null and p.kind == TOCHA:
				out.append(Vector2i(x, y))
	return out


func tochas_apagadas() -> int:
	return casas_tocha().filter(func(c): return not grid[c.x][c.y].acesa).size()


func apaga_tochas() -> void:
	for c in casas_tocha():
		var p = grid[c.x][c.y]
		p.acesa = false
		p.queue_redraw()
		fx.dust(wpos(c) + Vector2(0, -cell * 0.3), 3, cell * 0.3, cell * 0.3, 0.6, Color(0.4, 0.4, 0.45, 0.5), 60)


func _acende(c: Vector2i) -> void:
	var p = grid[c.x][c.y]
	if p == null or p.kind != TOCHA or p.acesa:
		return
	p.acesa = true
	p.kill_anim()
	p.scale = Vector2(1.35, 1.35)
	p.anim = p.create_tween()
	p.anim.tween_property(p, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	p.queue_redraw()
	var pos := wpos(c)
	fx.glow_flash(pos, Color(1, 0.72, 0.32), cell * 1.7, 0.3)
	fx.sparks(pos, Color(1, 0.75, 0.35), 12, 560, 0.4, Vector2(0, -1), 1.2)
	Sfx.play("fuse", 1.3, -4.0)
	# o calor racha o gelo em volta
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var n := c + Vector2i(dx, dy)
			if _valid(n):
				var q = grid[n.x][n.y]
				if q != null and q.ice > 0 and q.ice < CIPO:
					q.ice -= 1
					_ice_fx(q, q.ice)
	tocha_acesa.emit(pos, tochas_apagadas())


func _randomize_kinds(only_normal: bool) -> void:
	for x in W:
		for y in H:
			var p = grid[x][y]
			if p == null:
				continue
			if only_normal and (p.special != SP_NONE or p.kind >= COLLECT or p.ice > 0):
				continue
			var options := kinds.duplicate()
			if x >= 2 and _k(x - 1, y) == _k(x - 2, y):
				options.erase(_k(x - 1, y))
			if y >= 2 and _k(x, y - 1) == _k(x, y - 2):
				options.erase(_k(x, y - 1))
			if quadrados and x >= 1 and y >= 1 and _k(x - 1, y) == _k(x, y - 1) and _k(x - 1, y) == _k(x - 1, y - 1):
				options.erase(_k(x - 1, y))
			if options.is_empty():
				options = kinds.duplicate()
			p.set_kind(_sorteia(options))


func _intro_drop() -> void:
	# a mesma gravidade das cascatas, com as colunas largando em onda
	for x in W:
		for y in H:
			var p = grid[x][y]
			p.modulate.a = 0.0
			_fall(p, H + 1, 0.035 * x + 0.022 * (H - 1 - y), 1.0)


func intro_duration() -> float:
	return 0.035 * W + 0.022 * H + Queda.tempo(H + 1) + 0.2


func _swap_grid(a: Vector2i, b: Vector2i) -> void:
	var t = grid[a.x][a.y]
	grid[a.x][a.y] = grid[b.x][b.y]
	grid[b.x][b.y] = t


func _run_len(x: int, y: int) -> Vector2i:
	var k := _k(x, y)
	if k < 0:
		return Vector2i.ZERO
	var h := 1
	var i := x - 1
	while _k(i, y) == k:
		h += 1
		i -= 1
	i = x + 1
	while _k(i, y) == k:
		h += 1
		i += 1
	var v := 1
	i = y - 1
	while _k(x, i) == k:
		v += 1
		i -= 1
	i = y + 1
	while _k(x, i) == k:
		v += 1
		i += 1
	return Vector2i(h, v)


func _score_at(c: Vector2i) -> int:
	var r := _run_len(c.x, c.y)
	var s := 0
	if r.x >= 3:
		s += r.x
	if r.y >= 3:
		s += r.y
	if r.x >= 3 and r.y >= 3:
		s += 4
	if s == 0 and quadrados and _quad_em(c):
		s = 4 if _k(c.x, c.y) in [0, PATA] else 3
	return s


## A casa c faz parte de um 2x2 de peças iguais?
func _quad_em(c: Vector2i) -> bool:
	var k := _k(c.x, c.y)
	if k < 0:
		return false
	for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		var o: Vector2i = c + d
		if _k(o.x, o.y) == k and _k(o.x + 1, o.y) == k and _k(o.x, o.y + 1) == k and _k(o.x + 1, o.y + 1) == k:
			return true
	return false


## Para o tutorial: arruma o tabuleiro para que uma troca só feche um 2x2 da peça `kind`. Devolve [de, para] ou [].
func arma_quadrado(kind: int) -> Array:
	for tenta in 60:
		var o := Vector2i(rng.randi_range(1, W - 3), rng.randi_range(2, H - 3))
		var fora := o + Vector2i(2, 1)          # a quarta peça espera ao lado
		var casas := [o, o + Vector2i(1, 0), o + Vector2i(0, 1), o + Vector2i(1, 1), fora]
		if not casas.all(func(c): return _valid(c) and grid[c.x][c.y] != null and grid[c.x][c.y].kind < COLLECT and grid[c.x][c.y].ice == 0 and grid[c.x][c.y].special == SP_NONE):
			continue
		var antes := casas.map(func(c): return grid[c.x][c.y].kind)
		var outra: int = kinds[(kinds.find(kind) + 1) % kinds.size()]
		for c in [casas[0], casas[1], casas[2], fora]:
			grid[c.x][c.y].set_kind(kind)
		grid[casas[3].x][casas[3].y].set_kind(outra)
		if find_groups().is_empty():
			_swap_grid(casas[3], fora)
			var gs := find_groups()
			_swap_grid(casas[3], fora)
			if gs.size() == 1 and _shape(gs[0]) == "Q":
				return [fora, casas[3]]
		for i in casas.size():
			grid[casas[i].x][casas[i].y].set_kind(antes[i])
	return []


func _movable(c: Vector2i) -> bool:
	var p = grid[c.x][c.y]
	return p != null and p.ice == 0 and p.kind != TOCHA and p.kind != PEDRA


func find_moves() -> Array:
	var moves := []
	for x in W:
		for y in H:
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a := Vector2i(x, y)
				var b: Vector2i = a + d
				if not _valid(b) or not _movable(a) or not _movable(b):
					continue
				var pa = grid[a.x][a.y]
				var pb = grid[b.x][b.y]
				if pa.special != SP_NONE and pb.special != SP_NONE:
					moves.append([a, b, 30])
					continue
				if pa.kind == COR or pb.kind == COR:
					if pa.kind < COLLECT or pb.kind < COLLECT:
						moves.append([a, b, 26])
					continue
				_swap_grid(a, b)
				var score := _score_at(a) + _score_at(b)
				_swap_grid(a, b)
				if score > 0:
					if pa.special != SP_NONE or pb.special != SP_NONE:
						score += 6
					moves.append([a, b, score])
	return moves


## Para a mão do tutorial: a troca que forma a maior linha da peça `kind` (a mais longa primeiro).
## Sem nenhuma dessas, a melhor troca qualquer.
func demo_move(kind: int) -> Array:
	var best := []
	var best_len := 0
	for m in find_moves():
		var a: Vector2i = m[0]
		var b: Vector2i = m[1]
		var pa = grid[a.x][a.y]
		var pb = grid[b.x][b.y]
		if pa.special != SP_NONE or pb.special != SP_NONE:
			continue
		_swap_grid(a, b)
		for c in [a, b]:
			var q = grid[c.x][c.y]
			if q != null and q.kind == kind:
				var r := _run_len(c.x, c.y)
				var l := maxi(r.x if r.x >= 3 else 0, r.y if r.y >= 3 else 0)
				if l > best_len:
					best_len = l
					best = [a, b] if c == b else [b, a]
		_swap_grid(a, b)
	return best if not best.is_empty() else best_move()


## visivel = só as jogadas em que dá para ver as peças que trocam e as que formam o conjunto.
func best_move(visivel := false) -> Array:
	var moves := find_moves()
	if visivel and (escuro > 0 or not tinta.is_empty()):
		moves = moves.filter(func(m): return _jogada_visivel(m[0], m[1]))
	if moves.is_empty():
		return []
	moves.sort_custom(func(m1, m2): return m1[2] > m2[2])
	var top := []
	for m in moves:
		if m[2] >= moves[0][2] - 1:
			top.append(m)
	return top[rng.randi() % top.size()]


func _jogada_visivel(a: Vector2i, b: Vector2i) -> bool:
	if escura(a) or escura(b):
		return false
	var pa = grid[a.x][a.y]
	var pb = grid[b.x][b.y]
	if pa.kind == COR or pb.kind == COR or (pa.special != SP_NONE and pb.special != SP_NONE):
		return true
	_swap_grid(a, b)
	var ok := false
	for g in find_groups():
		if g["cs"].has(a) or g["cs"].has(b):
			ok = g["cs"].keys().all(func(c): return not escura(c))
			if ok:
				break
	_swap_grid(a, b)
	return ok


func find_groups() -> Array:
	var runs := []
	for y in H:
		var x := 0
		while x < W:
			var k := _k(x, y)
			if k < 0:
				x += 1
				continue
			var e := x
			while e + 1 < W and _k(e + 1, y) == k:
				e += 1
			if e - x + 1 >= 3:
				var cells := []
				for i in range(x, e + 1):
					cells.append(Vector2i(i, y))
				runs.append({"cells": cells, "h": true, "kind": k})
			x = e + 1
	for x in W:
		var y := 0
		while y < H:
			var k := _k(x, y)
			if k < 0:
				y += 1
				continue
			var e := y
			while e + 1 < H and _k(x, e + 1) == k:
				e += 1
			if e - y + 1 >= 3:
				var cells := []
				for i in range(y, e + 1):
					cells.append(Vector2i(x, i))
				runs.append({"cells": cells, "h": false, "kind": k})
			y = e + 1
	# quadrado 2x2: quatro peças iguais juntas (0.14)
	if quadrados:
		for x in W - 1:
			for y in H - 1:
				var k := _k(x, y)
				if k >= 0 and _k(x + 1, y) == k and _k(x, y + 1) == k and _k(x + 1, y + 1) == k:
					runs.append({"cells": [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)], "h": true, "q": true, "kind": k})
	var groups := []
	for r in runs:
		var hits := []
		for g in groups:
			if g["kind"] != r["kind"]:
				continue
			for c in r["cells"]:
				if g["cs"].has(c):
					hits.append(g)
					break
		var ng := {"cs": {}, "kind": r["kind"], "has_h": false, "has_v": false, "quad": false, "max_len": 0, "runs": []}
		for g in hits:
			for c in g["cs"]:
				ng["cs"][c] = true
			ng["has_h"] = ng["has_h"] or g["has_h"]
			ng["has_v"] = ng["has_v"] or g["has_v"]
			ng["quad"] = ng["quad"] or g["quad"]
			ng["max_len"] = maxi(ng["max_len"], g["max_len"])
			ng["runs"].append_array(g["runs"])
			groups.erase(g)
		for c in r["cells"]:
			ng["cs"][c] = true
		if r.has("q"):
			ng["quad"] = true
		elif r["h"]:
			ng["has_h"] = true
			ng["max_len"] = maxi(ng["max_len"], r["cells"].size())
		else:
			ng["has_v"] = true
			ng["max_len"] = maxi(ng["max_len"], r["cells"].size())
		ng["runs"].append(r)
		groups.append(ng)
	return groups


func _shape(g: Dictionary) -> String:
	if g["max_len"] >= 5:
		return "5"
	if g["has_h"] and g["has_v"]:
		return "L"
	if g["max_len"] == 4:
		return "4"
	return "Q" if g["quad"] else "3"


func _suitable_pivot(c: Vector2i) -> bool:
	var p = grid[c.x][c.y]
	return p != null and p.special == SP_NONE and p.ice == 0


func _pivot(g: Dictionary, swapped: Array) -> Vector2i:
	for c in swapped:
		if g["cs"].has(c) and _suitable_pivot(c):
			return c
	var best: Dictionary = g["runs"][0]
	for r in g["runs"]:
		if r["cells"].size() > best["cells"].size():
			best = r
	var mid: Vector2i = best["cells"][best["cells"].size() / 2]
	if _suitable_pivot(mid):
		return mid
	for c in g["cs"]:
		if _suitable_pivot(c):
			return c
	return NONE


func _longest_is_h(g: Dictionary) -> bool:
	var best: Dictionary = g["runs"][0]
	for r in g["runs"]:
		if r["cells"].size() > best["cells"].size():
			best = r
	return best["h"]


func _center(cells: Array) -> Vector2i:
	var s := Vector2.ZERO
	for c in cells:
		s += Vector2(c)
	s /= maxf(1.0, cells.size())
	return Vector2i(int(round(s.x)), int(round(s.y)))


func _area(sp: int, c: Vector2i) -> Array:
	var out := []
	match sp:
		SP_LINE_H:
			for x in W:
				out.append(Vector2i(x, c.y))
		SP_LINE_V:
			for y in H:
				out.append(Vector2i(c.x, y))
		SP_BOMB:
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					if absi(dx) + absi(dy) <= 3:
						out.append(c + Vector2i(dx, dy))
		SP_CROSS:
			for x in W:
				out.append(Vector2i(x, c.y))
			for y in H:
				out.append(Vector2i(c.x, y))
		SP_CROSS3:
			for o in range(-1, 2):
				for x in W:
					out.append(Vector2i(x, c.y + o))
				for y in H:
					out.append(Vector2i(c.x + o, y))
		SP_MEGA:
			for dx in range(-3, 4):
				for dy in range(-3, 4):
					out.append(c + Vector2i(dx, dy))
	var valid := []
	for a in out:
		if _valid(a):
			valid.append(a)
	return valid


func _dist(a: Vector2i, b: Vector2i) -> float:
	return Vector2(a - b).length()


# ---------------- entrada ----------------

var last_touch := -10000


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		last_touch = Time.get_ticks_msec()
	if busy or locked:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var lp := (make_input_local(event) as InputEventMouse).position
		var c := Vector2i(floori(lp.x / cell), floori(lp.y / cell))
		if event.pressed:
			if not _valid(c):
				sel = NONE
				return
			_clear_hint()
			idle_t = 0.0
			if escolhe.is_valid():
				escolhe.call(c)
				get_viewport().set_input_as_handled()
				return
			if sel != NONE and sel != c and absi(sel.x - c.x) + absi(sel.y - c.y) == 1:
				var s := sel
				sel = NONE
				try_swap(s, c)
				return
			if sel == c:
				sel = NONE
				return
			sel = c
			drag_start = lp
			dragging = true
			var p = grid[c.x][c.y]
			if p:
				p.kill_anim()
				p.anim = p.create_tween()
				p.scale = Vector2(1.10, 1.10)
				p.anim.tween_property(p, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			get_viewport().set_input_as_handled()
		else:
			dragging = false
	elif event is InputEventMouseMotion and dragging and sel != NONE:
		var d := (make_input_local(event) as InputEventMouse).position - drag_start
		if d.length() > cell * 0.33:
			var dir := Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y)))
			var t := sel + dir
			dragging = false
			var s := sel
			sel = NONE
			if _valid(t):
				try_swap(s, t)


# ---------------- dica ----------------

## A dica nunca mostra peça escondida no escuro, na tinta ou na lama. Se só houver jogada assim, ela aponta
## para a borda da luz, sem dizer qual é a peça.
func _show_hint() -> void:
	var m := best_move(true)
	if m.is_empty():
		idle_t = -4.0
		if escuro > 0 or not tinta.is_empty():
			fx.text(fx.to_local(to_global(Vector2(W * cell * 0.5, cell * 1.2))), "Junte peças perto da luz para enxergar mais", Color("ffe7b0"), 28, 2.0, Vector2(0, -8), 0.6)
			for c in casas_tocha():
				if not grid[c.x][c.y].acesa:
					fx.ring(wpos(c), Color("ffc070"), cell * 0.8, 8, 0.8)
		return
	hint_cells = [m[0], m[1]]
	for c in hint_cells:
		var p = grid[c.x][c.y]
		if p == null:
			continue
		p.kill_anim()
		p.anim = p.create_tween().set_loops()
		p.anim.tween_property(p, "rotation", 0.16, 0.09)
		p.anim.tween_property(p, "rotation", -0.16, 0.12)
		p.anim.tween_property(p, "rotation", 0.0, 0.08)
		p.anim.parallel().tween_property(p, "scale", Vector2(1.1, 1.1), 0.08)
		p.anim.tween_property(p, "scale", Vector2.ONE, 0.1)
		p.anim.tween_interval(0.9)
	Sfx.play("sparkle", 1.4, -12.0)


func _clear_hint() -> void:
	for c in hint_cells:
		if _valid(c) and grid[c.x][c.y] != null:
			grid[c.x][c.y].kill_anim()
	hint_cells = []


# ---------------- troca ----------------

func try_swap(a: Vector2i, b: Vector2i) -> void:
	if busy or locked or not _valid(a) or not _valid(b):
		return
	var pa = grid[a.x][a.y]
	var pb = grid[b.x][b.y]
	if pa == null or pb == null:
		return
	_clear_hint()
	idle_t = 0.0
	if not so_troca.is_empty() and not (a in so_troca and b in so_troca):
		busy = true
		await _anim_nope(pa, pb, a, b)
		busy = false
		return
	so_troca = []
	if not _movable(a) or not _movable(b):
		var frozen = pa if not _movable(a) else pb
		frozen.kill_anim()
		frozen.anim = frozen.create_tween()
		for i in 3:
			frozen.anim.tween_property(frozen, "rotation", 0.12, 0.04)
			frozen.anim.tween_property(frozen, "rotation", -0.12, 0.04)
		frozen.anim.tween_property(frozen, "rotation", 0.0, 0.04)
		Sfx.play("ice" if frozen.ice in [1, 2] else "nope", 0.7, -6.0)
		return
	busy = true
	cortou = false
	Sfx.play("swap", randf_range(0.95, 1.1))
	_swap_grid(a, b)
	var de_cor: bool = pa.kind == COR or pb.kind == COR
	if not de_cor and (pa.special == SP_NONE or pb.special == SP_NONE) and find_groups().is_empty():
		# não forma nada: as peças vão só até a metade, batem e voltam
		_swap_grid(a, b)
		await _anim_nope(pa, pb, a, b)
		busy = false
		return
	pa.cell = b
	pb.cell = a
	await _anim_swap(pa, pb, a, b)
	if pa.special != SP_NONE and pb.special != SP_NONE:
		move_done.emit()
		combo = 0
		await _special_combo(a, b)
		await _resolve([], [])
	elif de_cor:
		move_done.emit()
		combo = 0
		await _cor_troca(a, b)
		await _resolve([], [])
	else:
		var groups := find_groups()
		move_done.emit()
		combo = 0
		await _resolve(groups, [a, b])
	busy = false
	settled.emit(combo)


func _anim_nope(pa: Node2D, pb: Node2D, a: Vector2i, b: Vector2i) -> void:
	pa.kill_anim()
	pb.kill_anim()
	pa.z_index = 2
	var d := (cpos(b) - cpos(a)) * 0.40
	var tw := create_tween().set_parallel()
	tw.tween_property(pa, "position", cpos(a) + d, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pb, "position", cpos(b) - d * 0.55, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(Sfx.play.bind("nope"))
	tw.chain().tween_property(pa, "position", cpos(a), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pb, "position", cpos(b), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pa, "rotation", 0.0, 0.3).from(0.16 * signf(d.x + d.y)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	pa.z_index = 0


func _anim_swap(pa: Node2D, pb: Node2D, a: Vector2i, b: Vector2i) -> void:
	pa.kill_anim()
	pb.kill_anim()
	pa.z_index = 2
	var arco := Vector2(cpos(b) - cpos(a)).orthogonal() * 0.10
	var tw := create_tween()
	tw.tween_method(_passo_troca.bind(pa, pb, cpos(a), cpos(b), arco), 0.0, 1.0, 0.16)
	await tw.finished
	pa.z_index = 0


## As duas peças trocam em arco, uma passando por cima da outra.
func _passo_troca(k: float, pa: Node2D, pb: Node2D, de: Vector2, ate: Vector2, arco: Vector2) -> void:
	var e := k * k * (3.0 - 2.0 * k)
	var alto := sin(k * PI)
	pa.position = de.lerp(ate, e) - arco * alto
	pb.position = ate.lerp(de, e) + arco * alto
	pa.scale = Vector2.ONE * (1.0 + 0.16 * alto)
	pb.scale = Vector2.ONE * (1.0 - 0.10 * alto)


# ---------------- resolução ----------------

func _resolve(groups: Array, swapped: Array) -> void:
	var first := true
	while true:
		if not first or not groups.is_empty():
			if groups.is_empty():
				break
			await _process_wave(groups, swapped)
		first = false
		swapped = []
		var gt := _gravity()
		await get_tree().create_timer(gt).timeout
		while _collect_bottom():
			gt = _gravity()
			await get_tree().create_timer(gt).timeout
		groups = find_groups()
	if find_moves().is_empty():
		await _shuffle()


const PRE := 0.055          # antecipação: peças "puxam" antes de estourar
const RANK := {"3": 0, "4": 1, "L": 2, "5": 3, "combo": 4}


## Perfurante como no Candy Crush: o risco segue o movimento. Troca na horizontal = limpa a coluna;
## na vertical = limpa a linha. Em cascata (sem movimento), o sentido é sorteado.
func _linha(g: Dictionary, swapped: Array) -> int:
	if swapped.size() == 2 and (g["cs"].has(swapped[0]) or g["cs"].has(swapped[1])):
		var d: Vector2i = swapped[1] - swapped[0]
		return SP_LINE_V if d.x != 0 else SP_LINE_H
	return SP_LINE_H if rng.randi() % 2 == 0 else SP_LINE_V
const PRELUDE := 0.34      # especial+especial: as duas peças giram e se fundem


func _process_wave(groups: Array, swapped: Array) -> void:
	combo += 1
	cascade.emit(combo)
	_emp = Vector2(swapped[1] - swapped[0]) * 230.0 if swapped.size() == 2 else Vector2(0, 170)
	var clear := {}
	var protect := {}
	var creates := []
	var converge := []
	var l_groups := []
	var match_cells := {}
	var biggest := "3"
	var big_ctr := Vector2.ZERO
	for g in groups:
		var shape := _shape(g)
		var cells: Array = g["cs"].keys()
		for c in cells:
			match_cells[c] = true
		var ctr := _center(cells)
		if big_ctr == Vector2.ZERO:
			big_ctr = wpos(ctr)
		group_formed.emit(shape, g["kind"], wpos(ctr), cells.size(), combo)
		match shape:
			"3":
				_em_sequencia(clear, cells, swapped)
			"Q":
				# as quatro fecham juntas
				for c in cells:
					_set_min(clear, c, 0.05)
			"4", "5", "L":
				if RANK[shape] > RANK[biggest]:
					biggest = shape
					big_ctr = wpos(ctr)
				var pv := _pivot(g, swapped)
				if pv == NONE:
					for c in cells:
						_set_min(clear, c, 0.0)
				else:
					var sp := SP_COLOR if shape == "5" else (SP_BOMB if shape == "L" else _linha(g, swapped))
					protect[pv] = true
					creates.append([pv, sp])
					converge.append([cells, pv])
					for c in cells:
						if c != pv:
							_set_min(clear, c, 0.13)
	# gelo vizinho racha com conjuntos formados ao lado
	for c in match_cells:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not _valid(n) or grid[n.x][n.y] == null or clear.has(n):
				continue
			if grid[n.x][n.y].ice > 0 or grid[n.x][n.y].kind == TOCHA:
				clear[n] = 0.05
	# conjuntos iluminam o escuro em volta
	if escuro > 0:
		for c in match_cells:
			ilumina(c, 1, 3)
	var fired := _expand_chain(clear, protect)
	# intensidade da onda: o maior entre a forma e o nível da cascata
	var jw := Juice.ev(biggest)
	var jc := Juice.ev("cascade", combo)
	_parts = maxf(float(jw["parts"]), float(jc["parts"]))
	if biggest != "3":
		_after(PRE, _emit_juice.bind(biggest, combo, big_ctr, Vector2.ZERO))
	if combo >= 2:
		_after(PRE, _emit_juice.bind("cascade", combo, big_ctr, Vector2.ZERO))
	await _execute(clear, fired, creates, converge, l_groups, protect, biggest, PRE)


func _em_sequencia(clear: Dictionary, cells: Array, swapped: Array) -> void:
	var o: Vector2 = Vector2(cells[cells.size() / 2])
	for c in swapped:
		if c in cells:
			o = Vector2(c)
	var ord := cells.duplicate()
	ord.sort_custom(func(u, v): return Vector2(u).distance_squared_to(o) < Vector2(v).distance_squared_to(o))
	for i in ord.size():
		_set_min(clear, ord[i], 0.025 * mini(i, 4))


func _emit_juice(ev: String, level: int, pos: Vector2, dir: Vector2) -> void:
	juice.emit(ev, level, pos, dir)


func _set_min(d: Dictionary, c: Vector2i, v: float) -> void:
	if not d.has(c) or v < float(d[c]):
		d[c] = v


func _expand_chain(clear: Dictionary, protect: Dictionary) -> Array:
	var fired := []
	var fired_set := {}
	var queue: Array = clear.keys()
	queue.sort_custom(func(a, b): return float(clear[a]) < float(clear[b]))
	var qi := 0
	while qi < queue.size():
		var c: Vector2i = queue[qi]
		qi += 1
		if protect.has(c) or fired_set.has(c):
			continue
		var p = grid[c.x][c.y]
		if p == null or p.special == SP_NONE or p.ice > 0:
			continue
		fired_set[c] = true
		var d0 := float(clear[c]) + 0.07
		if p.special == SP_COLOR:
			var alvo := _cor_alvo()
			var lista := []
			for x in W:
				for y in H:
					if _k(x, y) == alvo:
						lista.append(Vector2i(x, y))
			lista.sort_custom(func(u, v): return _dist(u, c) < _dist(v, c))
			for i in lista.size():
				var nd := d0 + 0.15 + 0.03 * i
				if not clear.has(lista[i]) or nd < float(clear[lista[i]]):
					clear[lista[i]] = nd
					queue.append(lista[i])
			_after(d0, _cor_fx.bind(c, lista, alvo, clear))
			continue
		fired.append({"cell": c, "sp": p.special, "delay": d0, "kind": p.kind})
		for a in _area(p.special, c):
			var nd := d0 + _dist(c, a) * 0.03
			if not clear.has(a) or nd < float(clear[a]):
				clear[a] = nd
				queue.append(a)
	return fired


func _special_combo(a: Vector2i, b: Vector2i) -> void:
	dupla.emit(int(grid[a.x][a.y].kind), int(grid[b.x][b.y].kind), wpos(b))
	var seg := _qual_segredo(a, b)
	if seg != "":
		await _segredo(seg, a, b)
		return
	combo += 1
	cascade.emit(combo)
	var pa = grid[a.x][a.y]
	var pb = grid[b.x][b.y]
	var s1: int = pa.special
	var s2: int = pb.special
	var sp := SP_CROSS
	var label_txt := "Cruz de Flechas!"
	if s1 == SP_BOMB and s2 == SP_BOMB:
		sp = SP_MEGA
		label_txt = "Mega Explosão!"
	elif s1 == SP_BOMB or s2 == SP_BOMB:
		sp = SP_CROSS3
		label_txt = "Tempestade de Flechas!"
	# prelúdio: as duas peças giram, se aproximam e se fundem antes da explosão
	_combo_prelude(pa, pb, a, b)
	await get_tree().create_timer(PRELUDE).timeout
	group_formed.emit("combo:" + label_txt, pb.kind, wpos(b), 2, combo)
	pa.set_special(SP_NONE)
	pb.set_special(SP_NONE)
	var clear := {a: 0.0, b: 0.0}
	var fired := [{"cell": b, "sp": sp, "delay": 0.02, "kind": pb.kind}]
	for c in _area(sp, b):
		_set_min(clear, c, 0.04 + _dist(c, b) * 0.03)
	fired.append_array(_expand_chain(clear, {}))
	_parts = float(Juice.ev("combo")["parts"])
	juice.emit("combo", combo, wpos(b), Vector2.ZERO)
	await _execute(clear, fired, [], [], [], {}, "combo", 0.0)


func _combo_prelude(pa: Node2D, pb: Node2D, a: Vector2i, b: Vector2i) -> void:
	var mid := (cpos(a) + cpos(b)) * 0.5
	var wmid := fx.to_local(to_global(mid))
	var col: Color = _kcol(pb.kind)
	for p in [pa, pb]:
		p.kill_anim()
		p.z_index = 3
		var tw = p.create_tween().set_parallel(true)
		p.anim = tw
		var target: Vector2 = p.position.lerp(mid, 0.62)
		tw.tween_property(p, "position", target, PRELUDE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "rotation", TAU * (1.0 if p == pa else -1.0), PRELUDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "scale", Vector2(1.35, 1.35), PRELUDE * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "flash", 0.8, PRELUDE).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "glow", 1.0, PRELUDE * 0.5)
	fx.converge(wmid, col.lightened(0.5), 22, cell * 2.4, PRELUDE, 8.0)
	fx.ring(wmid, col.lightened(0.5), cell * 0.4, 6.0, PRELUDE, cell * 1.9)
	Sfx.play("fuse", 1.0, -3.0)
	juice.emit("line", 1, wmid, Vector2.ZERO)


func _execute(clear: Dictionary, fired: Array, creates: Array, converge: Array, l_groups: Array, protect: Dictionary, biggest: String, pre := 0.0) -> void:
	var max_d := 0.0
	var entries := []
	var converging := {}
	var combo_mult := 1.0 + 0.08 * (combo - 1)
	var smult := GameData.special_mult()
	_pop_seq = 0
	_fired_now = fired
	# convergência: as peças do conjunto são puxadas como ímã até onde nasce o especial
	for cv in converge:
		var pv: Vector2i = cv[1]
		var target := cpos(pv)
		var col: Color = _kcol(grid[pv.x][pv.y].kind)
		for c in cv[0]:
			if c == pv:
				continue
			var p = grid[c.x][c.y]
			if p == null or p.ice > 0:
				continue
			converging[c] = true
			p.kill_anim()
			p.z_index = 1
			var tw = p.create_tween()
			p.anim = tw
			tw.tween_property(p, "scale", Vector2(1.12, 1.12), pre).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(p, "flash", 0.3, pre)
			tw.tween_property(p, "position", target, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(p, "scale", Vector2(0.45, 0.45), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_after(pre + 0.02, fx.streak.bind(wpos(c), wpos(pv), col.lightened(0.45), cell * 0.32, 0.2))
		var pvp = grid[pv.x][pv.y]
		if pvp != null:
			pvp.kill_anim()
			var tw2 = pvp.create_tween()
			pvp.anim = tw2
			tw2.tween_property(pvp, "glow", 1.0, pre + 0.1)
		_after(pre, fx.converge.bind(wpos(pv), col.lightened(0.5), 8, cell * 1.4, 0.15, 6.0))
	# raios da Rajada (conjunto em L): os alvos acendem, depois o raio salta em cadeia
	for lg in l_groups:
		var kind: int = lg[0]
		var ctr: Vector2i = lg[1]
		var col: Color = _kcol(kind)
		_after(pre + 0.02, _rajada_start.bind(ctr, col))
		var targets := []
		for c in clear:
			if c != ctr and _k(c.x, c.y) == kind and float(clear[c]) >= 0.15:
				targets.append(c)
		targets.sort_custom(func(t1, t2): return float(clear[t1]) < float(clear[t2]))
		var prev := ctr
		for c in targets:
			var d := float(clear[c]) + pre
			var p = grid[c.x][c.y]
			if p != null:
				var tw = p.create_tween()
				tw.tween_property(p, "glow", 1.0, maxf(0.05, d - 0.06))
			_after(d - 0.07, fx.bolt.bind(wpos(prev), wpos(c), col.lightened(0.45), 0.22, 16.0))
			if prev != ctr:
				_after(d - 0.07, fx.bolt.bind(wpos(ctr), wpos(c), Color(col.lightened(0.6), 0.5), 0.16, 10.0))
			prev = c
	# especiais disparados
	for f in fired:
		_after(float(f["delay"]) + pre, _fire_fx.bind(f))
	# destruição
	for c in clear:
		if protect.has(c):
			continue
		var p = grid[c.x][c.y]
		if p == null or p.kind == COLLECT:
			continue
		var d := float(clear[c]) + pre
		if p.kind == TOCHA:
			_after(d, _acende.bind(c))
			continue
		if p.kind == PEDRA:
			p.ice -= 2 if float(clear[c]) > 0.14 and _perto_de_bomba(c) else 1
			if p.ice > 0:
				_after(d, _pedra_fx.bind(p, false))
				continue
			grid[c.x][c.y] = null
			_after(d, _pedra_fx.bind(p, true))
			continue
		if p.ice == CIPO:
			p.ice = 0
			cortou = true
			_after(d, _cipo_fx.bind(p))
			continue
		if p.ice > 0:
			p.ice -= 1
			_after(d, _ice_fx.bind(p, p.ice))
			continue
		grid[c.x][c.y] = null
		var raw := float(clear[c])
		var via_special := raw > 0.14 and not converging.has(c)
		var mult := combo_mult * ((0.55 * smult) if (via_special or biggest == "L" or biggest == "combo") else 1.0)
		# "crit" é só visual: peças vindas de especiais/combos altos chegam douradas
		var crit := via_special or biggest == "combo" or biggest == "L" or combo >= 4
		if p.kind < COLLECT:
			entries.append({"kind": p.kind, "pos": wpos(c), "delay": d, "mult": mult, "crit": crit})
		_destroy(p, c, d, converging.has(c), pre if raw < 0.12 else 0.0)
		max_d = maxf(max_d, d)
	# nascimento dos especiais
	for cr in creates:
		var pv: Vector2i = cr[0]
		var sp: int = cr[1]
		var p = grid[pv.x][pv.y]
		if p == null:
			continue
		_after(0.13 + pre, _birth_special.bind(p, sp))
	if not entries.is_empty():
		pieces_cleared.emit(entries)
	var lvl := combo - 1 + (2 if biggest != "3" else 0)
	_after(pre, Sfx.cascade_note.bind(mini(lvl, 13), -2.0))
	await get_tree().create_timer(maxf(max_d, (0.13 + pre) if not creates.is_empty() else 0.0) + 0.13).timeout


func _rajada_start(ctr: Vector2i, col: Color) -> void:
	var p := wpos(ctr)
	fx.ring(p, Color(col.lightened(0.45), 0.8), cell * 1.9, 14.0, 0.4)
	fx.glow_flash(p, col.lightened(0.5), cell * 2.2, 0.35)
	fx.sparks(p, Color(1, 1, 0.85), 18, 800, 0.35)
	Sfx.play("zap")
	Sfx.play("chime", 1.2, -6.0)


func _ice_fx(p: Node2D, still: int) -> void:
	if not is_instance_valid(p):
		return
	p.queue_redraw()
	var pos := fx.to_local(p.global_position)
	fx.shards(pos, Color(0.78, 0.92, 1.0), 9 if still == 0 else 6, 380, 11, 0.55)
	fx.sparks(pos, Color(0.8, 0.95, 1), 5, 520, 0.22)
	if still == 0:
		fx.dust(pos, 3, cell * 0.4, cell * 0.36, 0.5, Color(0.85, 0.95, 1.0, 0.55), 30)
	p.flash_col = Color(0.85, 0.97, 1.0)
	p.flash = 0.8
	var tw = p.create_tween()
	tw.tween_property(p, "flash", 0.0, 0.16)
	tw.parallel().tween_method(_treme.bind(p, cpos(p.cell)), 1.0, 0.0, 0.22)
	tw.tween_callback(func(): p.flash_col = Color.WHITE)
	Sfx.play("ice", randf_range(0.9, 1.2), -2.0, 0.03)
	ice_cracked.emit(pos, still == 0)


func _cipo_fx(p: Node2D) -> void:
	if not is_instance_valid(p):
		return
	p.queue_redraw()
	var pos := fx.to_local(p.global_position)
	if teia:
		fx.feathers(pos, Color("f4f6ff"), 6, 260, 11, 0.8)
		fx.sparkles(pos, Color("eef2ff"), 6, cell * 0.4, 0.5)
	elif esporo:
		fx.shards(pos, Color("b06ae0"), 7, 380, 9, 0.5)
		fx.dust(pos, 5, cell * 0.4, cell * 0.42, 0.7, Color(0.62, 0.40, 0.85, 0.55), 70)
		fx.sparkles(pos, Color("7af0dc"), 5, cell * 0.4, 0.6)
	else:
		fx.feathers(pos, Color("7cd048"), 7, 320, 12, 0.9, "folha")
		fx.shards(pos, Color("4f9a3a"), 7, 380, 9, 0.5)
	var tw = p.create_tween()
	tw.tween_method(_treme.bind(p, cpos(p.cell)), 1.0, 0.0, 0.22)
	Sfx.play("slash", 1.5, -8.0, 0.03)
	cipo_cortado.emit(pos)


func _treme(k: float, p: Node2D, casa: Vector2) -> void:
	if p.anim == null or not p.anim.is_valid():
		p.position = casa + Vector2(sin(k * 26.0), cos(k * 31.0)) * 7.0 * k * k


## Quem está em volta de uma explosão é empurrado para fora e volta por mola.
func _empurra(o: Vector2i, raio: int, px: float) -> void:
	for x in range(maxi(0, o.x - raio), mini(W, o.x + raio + 1)):
		for y in range(maxi(0, o.y - raio), mini(H, o.y + raio + 1)):
			var p = grid[x][y]
			if p == null or (p.anim and p.anim.is_valid()):
				continue
			var d := Vector2(Vector2i(x, y) - o)
			if d == Vector2.ZERO:
				continue
			var casa := cpos(Vector2i(x, y))
			p.move_tw = p.create_tween()
			p.move_tw.tween_interval(0.02 * d.length())
			p.move_tw.tween_property(p, "position", casa + d.normalized() * px / maxf(1.0, d.length() * 0.6), 0.06).set_ease(Tween.EASE_OUT)
			p.move_tw.tween_property(p, "position", casa, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _birth_special(p: Node2D, sp: int) -> void:
	if not is_instance_valid(p):
		return
	if sp == SP_COLOR:
		p.set_kind(COR)
	p.set_special(sp)
	p.kill_anim()
	p.scale = Vector2(1.5, 1.5)
	p.flash = 0.9
	p.glow = 1.0
	p.z_index = 2
	p.anim = p.create_tween()
	p.anim.tween_property(p, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	p.anim.parallel().tween_property(p, "flash", 0.0, 0.16)
	p.anim.parallel().tween_property(p, "glow", 0.0, 0.45)
	p.anim.parallel().tween_property(p, "z_index", 0, 0.3)
	var pos := fx.to_local(p.global_position)
	var col: Color = _kcol(p.kind)
	fx.solta("casa", pos, Vector2.ZERO, 0.45, cell * 0.62, col.lightened(0.35), {"soma": true, "t0": 0.7, "pico": 0.18, "t1": 1.35, "some": 0.75})
	fx.sparkles(pos, Color(1, 0.95, 0.7), 8, cell * 0.6)
	fx.sparks(pos, col.lightened(0.5), 9, 620, 0.28)
	match sp:
		SP_LINE_H, SP_LINE_V:
			# o risco mostra para que lado ela vai atirar
			var ang := 0.0 if sp == SP_LINE_H else PI * 0.5
			var d := Vector2.from_angle(ang)
			fx.solta("risco", pos, Vector2.ZERO, 0.42, cell * 2.0, col.lightened(0.55), {"rot": ang, "soma": true, "t0": 0.15, "pico": 0.35, "t1": 1.15, "some": 0.7})
			for q in [-1.0, 1.0]:
				fx.solta("faisca", pos + d * q * cell * 0.4, d * q * 760.0, 0.3, 40.0, Color(1, 0.98, 0.88), {"rot": ang + (PI if q < 0.0 else 0.0), "soma": true, "arr": 4.0, "some": 0.6})
			_empurra(p.cell, 1, cell * 0.08)
		SP_BOMB:
			# brasa que pulsa: o anel abre e volta, a vizinhança salta
			fx.ring(pos, Color(1, 0.78, 0.4), cell * 1.7, 14.0, 0.4)
			fx.ring(pos, Color(1, 0.55, 0.2), cell * 0.95, 9.0, 0.3, cell * 1.8)
			fx.dust(pos, 4, cell * 0.8, cell * 0.36, 0.5, Color(1, 0.86, 0.66, 0.5), 40)
			_empurra(p.cell, 2, cell * 0.11)
			Sfx.play("thud", 0.9, -5.0)
		SP_COLOR:
			fx.ring(pos, Color(1, 0.96, 0.8), cell * 2.6, 18.0, 0.45)
			for i in 10:
				var a := TAU * i / 10.0
				fx.solta("risco", pos + Vector2.from_angle(a) * cell * 0.7, Vector2.from_angle(a) * 420.0, 0.42, cell * 0.6, Color.from_hsv(i / 10.0, 0.5, 1.0), {"rot": a, "soma": true, "arr": 4.0, "some": 0.7})
			_empurra(p.cell, 3, cell * 0.13)
			Sfx.play("chime", 1.2, -4.0)
	Sfx.play("special", 1.0 if sp != SP_BOMB else 0.8)


func _pop_fx(c: Vector2i, col: Color) -> void:
	var emp := _emp
	for f in _fired_now:
		var o: Vector2i = f["cell"]
		if o != c and (o.x == c.x or o.y == c.y or _dist(o, c) <= 3.0):
			emp = Vector2(c - o).normalized() * 420.0
			break
	fx.quebra(wpos(c), col, emp, clampf(0.75 + 0.22 * _parts, 0.9, 1.35))
	# a casa fica acesa um instante na cor da peça; a primeira do conjunto empurra as vizinhas (mais a cada cascata)
	fx.solta("casa", wpos(c), Vector2.ZERO, 0.34 + 0.03 * mini(combo, 6), cell * 0.56, col.darkened(0.12), {"soma": true, "t0": 1.12, "pico": 0.12, "t1": 0.92, "some": 0.8})
	if _pop_seq == 0:
		_empurra(c, 1 + mini(combo / 2, 3), cell * (0.035 + 0.018 * mini(combo, 6)))
	_pop_seq += 1
	Sfx.pop(_pop_seq)


func _absorb_fx(p: Node2D, col: Color) -> void:
	if is_instance_valid(p):
		fx.sparkles(fx.to_local(p.global_position), col.lightened(0.4), 2, 10)


func _destroy(p: Node2D, c: Vector2i, delay: float, absorbed: bool, antic := 0.0) -> void:
	var kind: int = p.kind
	var col: Color = _kcol(kind)
	if absorbed:
		var tw0 = p.create_tween()
		tw0.tween_interval(maxf(0.0, delay))
		tw0.tween_property(p, "scale", Vector2.ZERO, 0.06)
		tw0.tween_callback(_absorb_fx.bind(p, col))
		tw0.tween_callback(p.queue_free)
		return
	p.kill_anim()
	var tw = p.create_tween()
	p.anim = tw
	if antic > 0.0:
		# antecipação: a peça "inspira" (cresce, clareia e treme) antes do estouro
		tw.tween_property(p, "scale", Vector2(1.13, 1.13), antic).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(p, "rotation", randf_range(-0.09, 0.09), antic)
		tw.tween_interval(maxf(0.0, delay - antic))
	else:
		tw.tween_interval(maxf(0.0, delay - 0.05))
		tw.tween_property(p, "scale", Vector2(1.12, 1.12), 0.05)
	# some no pico: quem continua a animação são os cacos
	tw.tween_property(p, "scale", Vector2(1.26, 0.86), 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "flash", 1.0, 0.03)
	tw.tween_callback(_pop_fx.bind(c, col))
	tw.tween_property(p, "scale", Vector2(0.3, 0.3), 0.045).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.queue_free)


func _fire_fx(f: Dictionary) -> void:
	var c: Vector2i = f["cell"]
	var col: Color = _kcol(f["kind"])
	var pos := wpos(c)
	var sp: int = f["sp"]
	var left := wpos(Vector2i(0, c.y)) - Vector2(cell * 0.5, 0)
	var right := wpos(Vector2i(W - 1, c.y)) + Vector2(cell * 0.5, 0)
	var top := wpos(Vector2i(c.x, 0)) - Vector2(0, cell * 0.5)
	var bottom := wpos(Vector2i(c.x, H - 1)) + Vector2(0, cell * 0.5)
	var k := GameData.fx_mult()
	match sp:
		SP_LINE_H, SP_LINE_V:
			var a := left if sp == SP_LINE_H else top
			var b := right if sp == SP_LINE_H else bottom
			# quem limpa a linha são duas flechas rasgando o tabuleiro
			fx.lance(pos, a, b, col.lightened(0.25), cell * 1.15, 0.42)
			_arrow_sweep(pos, a, b)
			_acende_casas(_area(sp, c), c, col, 0.022)
			fx.glow_flash(pos, col.lightened(0.45), cell * 1.5, 0.2)
			var dir := (b - a).normalized()
			fx.sparks(a, Color(1, 0.95, 0.8), 7, 620, 0.3, -dir, 0.5)
			fx.sparks(b, Color(1, 0.95, 0.8), 7, 620, 0.3, dir, 0.5)
			fx.feathers(pos, col.lightened(0.4), 3, 200, 10, 0.9)
			Sfx.play("line", randf_range(0.95, 1.08))
			Sfx.play("whoosh", randf_range(1.0, 1.2), -6.0, 0.05)
			juice.emit("line", 1, pos, dir)
		SP_BOMB:
			fx.glow_flash(pos, Color(1, 0.72, 0.32), cell * 2.6, 0.26)
			fx.ring(pos, Color(1, 0.82, 0.45), cell * 2.3, 18.0, 0.36)
			fx.dust(pos, 9 * k, cell * 1.0, cell * 0.62, 0.75, Color(0.55, 0.40, 0.36, 0.8), 90)
			fx.sparks(pos, Color(1, 0.7, 0.3), 22, 1250, 0.4)
			fx.shards(pos, Color("ffd36a"), 9, 760, 14, 0.7)
			_acende_casas(_area(sp, c), c, Color(1, 0.62, 0.25), 0.03)
			for i in fx._n(8.0):
				var a: float = TAU * i / 8.0 + randf_range(-0.2, 0.2)
				fx.solta("chama%d" % (i % 4 + 1), pos + Vector2.from_angle(a) * cell * 0.45, Vector2.from_angle(a) * cell * 5.5, 0.34, cell * 0.66, Color.WHITE, {"rot": a + PI * 0.5, "t0": 0.4, "pico": 0.25, "arr": 6.0, "some": 0.6})
			_empurra(c, 3, cell * 0.18)
			Sfx.play("bomb")
			Sfx.impact(0.7, 1.0, 0.0)
			juice.emit("bomb", 1, pos, Vector2.ZERO)
		SP_CROSS:
			fx.lance(pos, left, right, col.lightened(0.25), cell * 1.4, 0.5)
			fx.lance(pos, top, bottom, col.lightened(0.25), cell * 1.4, 0.5)
			_arrow_sweep(pos, left, right)
			_arrow_sweep(pos, top, bottom)
			_acende_casas(_area(sp, c), c, col, 0.022)
			fx.glow_flash(pos, Color(1, 0.95, 0.8), cell * 2.2, 0.28)
			fx.sparks(pos, Color(1, 1, 0.85), 24, 1200, 0.4)
			_empurra(c, 2, cell * 0.12)
			Sfx.play("line", 0.85)
			Sfx.play("zap", 1.2)
			Sfx.impact(0.8, 0.9, 0.0)
			juice.emit("cross", 1, pos, Vector2.ZERO)
		SP_CROSS3:
			for o in range(-1, 2):
				var yy := clampi(c.y + o, 0, H - 1)
				var xx := clampi(c.x + o, 0, W - 1)
				var po := wpos(Vector2i(xx, yy))
				var l := wpos(Vector2i(0, yy)) - Vector2(cell * 0.5, 0)
				var r := wpos(Vector2i(W - 1, yy)) + Vector2(cell * 0.5, 0)
				var tt := wpos(Vector2i(xx, 0)) - Vector2(0, cell * 0.5)
				var bb := wpos(Vector2i(xx, H - 1)) + Vector2(0, cell * 0.5)
				_after(0.05 * absi(o), fx.lance.bind(Vector2(pos.x, po.y), l, r, col.lightened(0.25), cell * 1.2, 0.5))
				_after(0.05 * absi(o), fx.lance.bind(Vector2(po.x, pos.y), tt, bb, col.lightened(0.25), cell * 1.2, 0.5))
				_after(0.05 * absi(o), _arrow_sweep.bind(Vector2(pos.x, po.y), l, r))
				_after(0.05 * absi(o), _arrow_sweep.bind(Vector2(po.x, pos.y), tt, bb))
			fx.ring(pos, Color(1, 0.8, 0.4), cell * 3.6, 20.0, 0.5)
			fx.shards(pos, col, 14, 800, 14, 0.8)
			fx.sparks(pos, Color(1, 0.95, 0.7), 26, 1300, 0.45)
			fx.onda(pos, cell * 3.6, 0.42)
			_empurra(c, 4, cell * 0.16)
			Sfx.play("bomb", 0.9)
			Sfx.play("line", 0.75)
			Sfx.impact(0.9, 0.85, 0.0)
			juice.emit("cross3", 1, pos, Vector2.ZERO)
		SP_MEGA:
			fx.glow_flash(pos, Color(1, 0.72, 0.32), cell * 4.4, 0.4)
			fx.ring(pos, Color(1, 0.8, 0.42), cell * 4.6, 22.0, 0.55)
			fx.dust(pos, 13 * k, cell * 2.2, cell * 0.95, 1.0, Color(0.55, 0.40, 0.36, 0.8), 140)
			fx.sparks(pos, Color(1, 0.7, 0.3), 40, 1700, 0.5)
			fx.shards(pos, Color("ffd36a"), 20, 1050, 17, 0.9)
			fx.feathers(pos, Color(1, 0.95, 0.8), 7, 340, 13, 1.3)
			fx.onda(pos, cell * 4.2, 0.45)
			_empurra(c, 6, cell * 0.22)
			Sfx.play("bomb", 0.7)
			Sfx.play("bighit", 0.8)
			Sfx.impact(1.0, 0.75, 0.0)
			juice.emit("mega", 1, pos, Vector2.ZERO)


## Mostra o alcance de uma especial: cada casa atingida acende, da mais perto para a mais longe.
func _acende_casas(casas: Array, o: Vector2i, col: Color, passo: float) -> void:
	for a in casas:
		if _valid(a):
			fx.solta("casa", wpos(a), Vector2.ZERO, 0.36, cell * 0.58, col.darkened(0.45), {"soma": true, "t": -passo * _dist(o, a), "t0": 1.2, "pico": 0.15, "t1": 0.95, "some": 0.75})


func _arrow_sweep(from: Vector2, a: Vector2, b: Vector2) -> void:
	for fim in [a, b]:
		if from.distance_to(fim) > cell * 0.6:
			fx.orb(from, fim + (fim - from).normalized() * cell * 0.4, Color(1, 0.95, 0.75), 0.0, 0.2, Callable(), 1, 12.0, 0.0)


func _after(delay: float, f: Callable) -> void:
	if delay <= 0.0:
		f.call()
		return
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(f)


# ---------------- gravidade e reposição ----------------

func _spawn_kind() -> int:
	if collect_to_spawn > 0 and collect_on_board < 2 and rng.randf() < 0.16:
		collect_to_spawn -= 1
		collect_on_board += 1
		return COLLECT
	return _sorteia(kinds)


## Sorteio das peças: a Pata (lobo) vem com metade da chance das outras, para não roubar as Flechas.
func _sorteia(opcoes: Array) -> int:
	var k: int = opcoes[rng.randi() % opcoes.size()]
	if k == PATA and opcoes.size() > 1 and rng.randf() < 0.5:
		var sem := opcoes.duplicate()
		sem.erase(PATA)
		k = sem[rng.randi() % sem.size()]
	return k


func _gravity() -> float:
	var max_t := 0.0
	# a queda começa perto de onde a peça sumiu e se espalha para os lados
	var meio := 0.0
	var nv := 0
	for x in W:
		for y in H:
			if grid[x][y] == null:
				meio += x
				nv += 1
	if nv == 0:
		return 0.0
	meio /= nv
	var ritmo := maxf(0.72, 1.0 - 0.07 * (combo - 1))
	for x in W:
		var empties := 0
		var ordem := 0
		for y in range(H - 1, -1, -1):
			var p = grid[x][y]
			if p == null:
				empties += 1
			elif empties > 0:
				grid[x][y + empties] = p
				grid[x][y] = null
				p.cell = Vector2i(x, y + empties)
				max_t = maxf(max_t, _fall(p, empties, Queda.atraso(ordem, absf(x - meio)), ritmo))
				ordem += 1
		for i in empties:
			var y := empties - 1 - i
			var c := Vector2i(x, y)
			var p = _new_piece(_spawn_kind(), c)
			grid[x][y] = p
			p.modulate.a = 0.0
			max_t = maxf(max_t, _fall(p, empties, Queda.atraso(ordem, absf(x - meio)), ritmo))
			ordem += 1
	return max_t


## Uma gravidade só para todas as peças; estica no ar, amassa conforme a pancada, com o pé no chão.
func _fall(p: Node2D, rows: int, delay: float, ritmo := 1.0) -> float:
	p.kill_anim()
	var h := float(rows)
	var tp := Queda.tempo(h)
	var fim := delay + tp + 0.24
	var tw = p.create_tween()
	p.anim = tw
	tw.tween_method(_passo_queda.bind(p, cpos(p.cell), h, delay), 0.0, fim, fim * ritmo)
	_after((delay + tp) * ritmo, _landed.bind(p, h))
	return (delay + tp + 0.03) * ritmo


func _passo_queda(t: float, p: Node2D, destino: Vector2, h: float, delay: float) -> void:
	var u := t - delay
	var d := Queda.deforma(u, h)
	p.position = destino + Vector2(0, (-h + Queda.caiu(u, h) + float(d.dy)) * cell)
	p.scale = d.esc
	p.modulate.a = clampf((p.position.y + cell * 0.1) / (cell * 0.45), 0.0, 1.0)


func _landed(p: Node2D, h: float) -> void:
	if not is_instance_valid(p):
		return
	_land_seq += 1
	var ms := Time.get_ticks_msec()
	if ms - _land_ms > 38:
		_land_ms = ms
		Sfx.play("land", randf_range(0.95, 1.3), -19.0 + minf(h, 6.0), 0.03)


func _collect_bottom() -> bool:
	var any := false
	for x in W:
		var p = grid[x][H - 1]
		if p != null and p.kind == COLLECT and p.ice == 0:
			grid[x][H - 1] = null
			collect_on_board -= 1
			any = true
			var pos := wpos(Vector2i(x, H - 1))
			collected.emit(pos)
			fx.sparkles(pos, Color(1, 0.9, 0.4), 12, cell * 0.5)
			fx.feathers(pos, Color("8ed06a"), 4, 260, 12, 1.0, "folha")
			var tw = p.create_tween()
			tw.tween_property(p, "position:y", p.position.y - cell * 0.6, 0.15).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(p, "scale", Vector2(1.4, 1.4), 0.15)
			tw.tween_property(p, "modulate:a", 0.0, 0.12)
			tw.tween_callback(p.queue_free)
	return any


# ---------------- embaralhar ----------------

func _shuffle() -> void:
	shuffled.emit()
	Sfx.play("swap", 0.7)
	for attempt in 80:
		_randomize_kinds(true)
		if find_groups().is_empty() and not find_moves().is_empty():
			break
	for x in W:
		for y in H:
			var p = grid[x][y]
			if p == null:
				continue
			p.kill_anim()
			var tw = p.create_tween()
			p.anim = tw
			tw.tween_interval((x + y) * 0.02)
			tw.tween_property(p, "scale", Vector2(0.2, 0.2), 0.12)
			tw.parallel().tween_property(p, "rotation", PI, 0.12)
			tw.tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(p, "rotation", TAU, 0.18)
			tw.tween_callback(func(): p.rotation = 0.0)
	await get_tree().create_timer((W + H) * 0.02 + 0.35).timeout


## Peças que não trocam de lugar agora (gelo, cipó e corda).
func presas() -> int:
	var n := 0
	for x in W:
		for y in H:
			var p = grid[x][y]
			if p != null and p.ice > 0 and p.kind < COLLECT:
				n += 1
	return n


## Última garantia antes de devolver a vez: se nada forma conjunto, mistura; se ainda assim nada
## forma, solta peças presas e tira pedras até existir uma jogada.
func garante_jogada() -> void:
	if not find_moves().is_empty():
		return
	await _shuffle()
	var tenta := 0
	while find_moves().is_empty() and tenta < 12:
		tenta += 1
		var lista := []
		for x in W:
			for y in H:
				var p = grid[x][y]
				if p != null and p.ice > 0:
					lista.append(Vector2i(x, y))
		lista.shuffle()
		for c in lista.slice(0, 6):
			var p = grid[c.x][c.y]
			p.set_ice(0)
			if p.kind == PEDRA:
				p.set_kind(_sorteia(kinds))
			fx.sparkles(wpos(c), Color("fff0b0"), 5, cell * 0.4)
		await _shuffle()


# ---------------- utilidades para o combate ----------------

func ice_left() -> int:
	var n := 0
	for x in W:
		for y in H:
			if grid[x][y] != null and grid[x][y].ice > 0 and grid[x][y].ice < CIPO:
				n += 1
	return n


func auto_move() -> void:
	var m := best_move()
	if not m.is_empty():
		try_swap(m[0], m[1])


## "Chuva de Flechas" (fim de fase, estilo Sugar Crush): só celebração.
## n flechas caem do céu sobre peças e as detonam em sequência com notas subindo;
## especiais que sobraram no tabuleiro também disparam. Não altera a grade nem as
## recompensas (as moedas das jogadas restantes já eram previstas). Devolve a duração.
func finale_blast(n: int) -> float:
	var cells := []
	var specials := []
	for x in W:
		for y in H:
			var p = grid[x][y]
			if p == null or p.kind >= COLLECT or p.ice > 0:
				continue
			if p.special != SP_NONE:
				specials.append(Vector2i(x, y))
			else:
				cells.append(Vector2i(x, y))
	cells.shuffle()
	var picks := cells.slice(0, mini(n, cells.size()))
	picks.sort_custom(func(c1, c2): return c1.x * 100 + c1.y < c2.x * 100 + c2.y)
	var step := 0.11
	var fall := 0.32
	var t := 0.0
	var i := 0
	for c in picks:
		_after(t, _finale_arrow.bind(c, i, fall))
		t += step
		i += 1
	for c in specials.slice(0, 6):
		_after(t + fall, _finale_special.bind(c, i))
		t += step * 1.6
		i += 1
	if picks.is_empty() and specials.is_empty():
		return 0.0
	return t + fall + 0.35


func _finale_arrow(c: Vector2i, i: int, fall: float) -> void:
	var to := wpos(c)
	var from := to + Vector2(-cell * 1.2 + randf_range(-cell, cell) * 0.4, -cell * (H + 2.5))
	fx.orb(from, to, Color(1, 0.9, 0.55), 0.0, fall, _finale_hit.bind(c, i), 3, 9.0, 0.0)
	if i % 3 == 0:
		Sfx.play("fall", randf_range(1.0, 1.25), -12.0, 0.05)


func _finale_hit(c: Vector2i, i: int) -> void:
	if not _valid(c):
		return
	var p = grid[c.x][c.y]
	var pos := wpos(c)
	var col := Color(1, 0.85, 0.45)
	if p != null and is_instance_valid(p):
		col = _kcol(p.kind) if p.kind < COLLECT else col
		p.kill_anim()
		p.flash = 1.0
		p.anim = p.create_tween()
		p.scale = Vector2(1.35, 0.75)
		p.anim.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		p.anim.parallel().tween_property(p, "flash", 0.0, 0.3)
	fx.quebra(pos, col, Vector2(120, 380), 1.1)
	fx.sparks(pos, Color(1, 0.95, 0.7), 6, 700, 0.25, Vector2(-0.2, -1), 0.9)
	# beam curto aleatório: cada flecha "perfura" uma linha ou coluna
	if i % 2 == 0:
		fx.beam(wpos(Vector2i(0, c.y)) - Vector2(cell * 0.5, 0), wpos(Vector2i(W - 1, c.y)) + Vector2(cell * 0.5, 0), Color(col.lightened(0.3), 0.7), cell * 0.35, 0.28)
	else:
		fx.beam(wpos(Vector2i(c.x, 0)) - Vector2(0, cell * 0.5), wpos(Vector2i(c.x, H - 1)) + Vector2(0, cell * 0.5), Color(col.lightened(0.3), 0.7), cell * 0.35, 0.28)
	Sfx.cascade_note(mini(i, 13), -4.0)
	Sfx.impact(0.25, 1.2, 0.04)
	juice.emit("rain", i, pos, Vector2(0.3, 1.0))


func _finale_special(c: Vector2i, i: int) -> void:
	var p = grid[c.x][c.y]
	if p == null or not is_instance_valid(p) or p.special == SP_NONE:
		return
	var sp: int = p.special
	_fire_fx({"cell": c, "sp": sp, "delay": 0.0, "kind": p.kind})
	p.flash = 1.0
	p.kill_anim()
	p.anim = p.create_tween()
	p.anim.tween_property(p, "scale", Vector2(1.5, 1.5), 0.08)
	p.anim.parallel().tween_property(p, "flash", 0.0, 0.3)
	p.anim.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	p.set_special(SP_NONE)
	Sfx.cascade_note(mini(i, 13), -2.0)


# ---------------- depuração (capturas de tela) ----------------

func debug_setup(mode: String) -> void:
	if mode in ["sk", "win", "atk"]:
		var b := get_parent().get_parent() if get_parent() else null
		if b != null and b.has_method("debug_demo"):
			b.debug_demo(mode)
		return
	if mode == "sp":
		for sp in [[Vector2i(2, 3), SP_LINE_H], [Vector2i(3, 3), SP_BOMB], [Vector2i(5, 6), SP_LINE_V], [Vector2i(6, 6), SP_LINE_H]]:
			var p = grid[sp[0].x][sp[0].y]
			if p:
				p.set_ice(0)
				p.set_special(sp[1])
	elif mode == "L":
		var set_k := {Vector2i(0, 0): 0, Vector2i(0, 1): 0, Vector2i(0, 2): 1, Vector2i(1, 2): 0, Vector2i(2, 2): 0, Vector2i(3, 2): 2, Vector2i(0, 3): 0, Vector2i(1, 3): 2, Vector2i(0, 4): 3, Vector2i(1, 0): 3, Vector2i(1, 1): 4}
		for c in set_k:
			var p = grid[c.x][c.y]
			p.set_ice(0)
			p.set_special(SP_NONE)
			p.set_kind(set_k[c])


# ======================= peça de cores =======================

## Tipo mais comum no tabuleiro (alvo da peça de cores quando outra explosão a dispara).
func _cor_alvo() -> int:
	var cont := {}
	for x in W:
		for y in H:
			var k := _k(x, y)
			if k >= 0:
				cont[k] = int(cont.get(k, 0)) + 1
	var best: int = kinds[0]
	var bn := -1
	for k in cont:
		if int(cont[k]) > bn:
			bn = int(cont[k])
			best = k
	return best


## Troca com a peça de cores: apaga todas as peças do tipo da outra (a bomba colorida do Candy Crush).
func _cor_troca(a: Vector2i, b: Vector2i) -> void:
	var ca: Vector2i = a if grid[a.x][a.y].kind == COR else b
	var co: Vector2i = b if ca == a else a
	var outra = grid[co.x][co.y]
	var k: int = outra.kind if outra.kind < COLLECT else _cor_alvo()
	combo += 1
	cascade.emit(combo)
	grid[ca.x][ca.y].set_special(SP_NONE)
	var clear := {ca: 0.0}
	var alvos := []
	for x in W:
		for y in H:
			if _k(x, y) == k:
				alvos.append(Vector2i(x, y))
	alvos.sort_custom(func(u, v): return _dist(u, ca) < _dist(v, ca))
	for i in alvos.size():
		_set_min(clear, alvos[i], 0.22 + 0.035 * i)
	_cor_fx(ca, alvos, k, clear)
	group_formed.emit("cor", k, wpos(ca), alvos.size(), combo)
	var fired := _expand_chain(clear, {})
	_parts = float(Juice.ev("combo")["parts"])
	juice.emit("combo", combo, wpos(ca), Vector2.ZERO)
	await _execute(clear, fired, [], [], [], {}, "combo", 0.0)


## A estrela gira, acende e solta um raio em cada peça daquela cor, da mais perto para a mais longe.
func _cor_fx(o: Vector2i, alvos: Array, k: int, clear: Dictionary) -> void:
	var po := wpos(o)
	var col := _kcol(k)
	var p = grid[o.x][o.y]
	if p != null:
		p.kill_anim()
		p.z_index = 3
		p.anim = p.create_tween()
		p.anim.tween_property(p, "scale", Vector2(1.55, 1.55), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		p.anim.parallel().tween_property(p, "rotation", TAU, 0.24)
		p.anim.parallel().tween_property(p, "glow", 1.0, 0.18)
	fx.glow_flash(po, Color(1, 0.95, 0.75), cell * 2.8, 0.34)
	fx.ring(po, col.lightened(0.5), cell * 2.4, 14.0, 0.42)
	fx.converge(po, Color(1, 1, 0.9), 18, cell * 2.0, 0.2, 7.0)
	Sfx.play("zap", 0.9)
	Sfx.play("chime", 1.3, -4.0)
	for c in alvos:
		if not clear.has(c):
			continue
		var d := float(clear[c])
		var q = grid[c.x][c.y]
		if q != null:
			var tw = q.create_tween()
			tw.tween_property(q, "glow", 1.0, maxf(0.05, d - 0.05))
		_after(d - 0.06, fx.bolt.bind(po, wpos(c), col.lightened(0.5), 0.22, 14.0))
		_after(d - 0.02, fx.sparkles.bind(wpos(c), Color(1, 1, 0.85), 3, cell * 0.3))


# ======================= combinações raras (conquistas secretas) =======================

const SEGREDO_PAUSA := 0.95      # tempo do prelúdio: a batalha escurece a tela e mostra o nome
var _cluster: Array = []


## Qual combinação rara a troca forma. Vazio = combinação comum (cruz, tempestade, mega).
func _qual_segredo(a: Vector2i, b: Vector2i) -> String:
	var pa = grid[a.x][a.y]
	var pb = grid[b.x][b.y]
	var ca: bool = pa.kind == COR
	var cb: bool = pb.kind == COR
	_cluster = [a, b]
	if ca and cb:
		return "aurora"
	if ca or cb:
		var outro = pb if ca else pa
		return "chuva" if outro.special == SP_LINE_H or outro.special == SP_LINE_V else "constelacao"
	# especiais encostados nas duas peças trocadas contam junto
	var vistos := {a: true, b: true}
	var fila := [a, b]
	var i := 0
	while i < fila.size():
		var c: Vector2i = fila[i]
		i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not _valid(n) or vistos.has(n):
				continue
			var q = grid[n.x][n.y]
			if q != null and q.special != SP_NONE and q.ice == 0 and q.kind != COR:
				vistos[n] = true
				fila.append(n)
	if fila.size() < 3:
		return ""
	_cluster = fila
	var nl := 0
	var nb := 0
	for c in fila:
		var sp: int = grid[c.x][c.y].special
		if sp == SP_BOMB:
			nb += 1
		elif sp == SP_LINE_H or sp == SP_LINE_V:
			nl += 1
	if nb == 0:
		return "tempestade" if nl >= 4 else "rosa"
	if nl == 0:
		return "erupcao" if nb >= 4 else "terremoto"
	return "furia"


func _segredo(id: String, a: Vector2i, b: Vector2i) -> void:
	combo += 1
	cascade.emit(combo)
	var pa = grid[a.x][a.y]
	var pb = grid[b.x][b.y]
	var ctr := b
	var k_alvo := -1
	var sp_alvo := SP_NONE
	if id == "chuva" or id == "constelacao":
		var outro = pb if pa.kind == COR else pa
		k_alvo = outro.kind if outro.kind < COLLECT else _cor_alvo()
		sp_alvo = outro.special
		ctr = a if pa.kind == COR else b
	elif id != "aurora":
		var soma := Vector2.ZERO
		for c in _cluster:
			soma += Vector2(c)
		ctr = Vector2i((soma / _cluster.size()).round())
	secret_combo.emit(id, wpos(ctr))
	_segredo_prelude(_cluster, ctr)
	await get_tree().create_timer(SEGREDO_PAUSA).timeout
	for c in _cluster:
		var q = grid[c.x][c.y]
		if q != null:
			q.set_special(SP_NONE)
	var clear := {}
	for c in _cluster:
		clear[c] = 0.0
	var fired := []
	var po := wpos(ctr)
	match id:
		"rosa":
			# Rosa dos Ventos: oito flechas saem do centro, uma por vez, girando no sentido do relógio
			var dirs := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
			for i in dirs.size():
				var t0 := 0.06 * i
				var c := ctr
				var fim := ctr
				while _valid(c + dirs[i]):
					c += dirs[i]
					fim = c
					_set_min(clear, c, t0 + 0.05 + 0.035 * _dist(c, ctr))
				var pf := wpos(fim) + Vector2(dirs[i]) * cell * 0.5
				_after(t0, fx.lance.bind(po, po, pf, Color("ffe08a"), cell * 0.95, 0.5))
				_after(t0, _arrow_sweep.bind(po, po, pf))
				_after(t0, Sfx.play.bind("line", 0.8 + 0.06 * i, -3.0))
			fx.ring(po, Color("ffe7a0"), cell * 3.2, 12.0, 0.6)
			_after(0.1, fx.ring.bind(po, Color("fff6d2"), cell * 2.0, 8.0, 0.5))
			fx.sparkles(po, Color(1, 0.95, 0.7), 26, cell * 1.6, 1.0)
			_after(0.45, fx.onda.bind(po, cell * 5.0, 0.5))
		"tempestade":
			# Tempestade Celeste: um arco de estrelas acende no céu e chove flecha em todas as colunas
			for x in W:
				var t0 := 0.18 + 0.07 * x
				var topo := wpos(Vector2i(x, 0)) - Vector2(0, cell * 3.0)
				var chao := wpos(Vector2i(x, H - 1)) + Vector2(0, cell * 0.5)
				for y in H:
					_set_min(clear, Vector2i(x, y), t0 + 0.03 * y)
				_after(t0 - 0.08, fx.orb.bind(topo, chao, Color(1, 0.95, 0.75), 0.0, 0.26, Callable(), 1, 16.0, 0.0))
				_after(t0, fx.lance.bind(wpos(Vector2i(x, 0)), wpos(Vector2i(x, 0)) - Vector2(0, cell * 0.5), chao, Color("bfe6ff"), cell * 0.8, 0.45))
				_after(t0, Sfx.play.bind("whoosh", 1.0 + 0.05 * x, -6.0))
			for i in 18:
				var u := float(i) / 17.0
				var pt := wpos(Vector2i(0, 0)) + Vector2(u * (W - 1) * cell, -cell * (1.6 + 1.2 * sin(u * PI)))
				_after(0.02 * i, fx.sparkles.bind(pt, Color(1, 0.97, 0.8), 3, cell * 0.25, 1.1))
			_after(0.15, fx.glow_flash.bind(po, Color(0.75, 0.88, 1.0), cell * 6.0, 0.5))
			_after(0.2, Sfx.play.bind("chime", 0.8, -2.0))
		"terremoto":
			# Terremoto: a terra racha a partir do centro e engole tudo num raio de 4
			for x in W:
				for y in H:
					var c := Vector2i(x, y)
					if absi(c.x - ctr.x) + absi(c.y - ctr.y) <= 4:
						_set_min(clear, c, 0.12 + 0.06 * _dist(c, ctr))
			for i in 7:
				var ang := TAU * i / 7.0 + rng.randf() * 0.4
				var fim := po + Vector2(cos(ang), sin(ang)) * cell * 4.2
				_after(0.04 * i, fx.bolt.bind(po, fim, Color("c08a5a"), 0.5, 26.0))
			_after(0.05, shake.emit.bind(28.0))
			_after(0.35, shake.emit.bind(18.0))
			_after(0.05, fx.dust.bind(po, 18, cell * 2.6, cell * 0.9, 1.1, Color(0.55, 0.42, 0.32, 0.85), 70))
			_after(0.1, fx.shards.bind(po, Color("8d6a4a"), 24, 900, 15, 0.9))
			_after(0.1, fx.onda.bind(po, cell * 4.6, 0.5))
			_after(0.4, fx.onda.bind(po, cell * 3.0, 0.4))
			Sfx.play("thud", 0.6)
			_after(0.12, Sfx.play.bind("bighit", 0.6))
			_after(0.4, Sfx.play.bind("bomb", 0.55))
		"erupcao":
			# Erupção: colunas de fogo sobem do fundo, depois tudo vai pelos ares em ondas
			for x in W:
				for y in H:
					var c := Vector2i(x, y)
					_set_min(clear, c, 0.30 + 0.05 * _dist(c, ctr))
			var cols := range(W)
			cols.shuffle()
			for i in 5:
				var x: int = cols[i]
				var base := wpos(Vector2i(x, H - 1)) + Vector2(0, cell * 0.5)
				var topo := wpos(Vector2i(x, 0)) - Vector2(0, cell * 1.2)
				_after(0.05 * i, fx.lance.bind(base, base, topo, Color("ff7a2a"), cell * 1.1, 0.55))
				_after(0.05 * i, fx.sparks.bind(base, Color(1, 0.65, 0.2), 16, 1100, 0.6, Vector2(0, -1), 0.5))
			_after(0.25, fx.glow_flash.bind(po, Color(1, 0.5, 0.2), cell * 6.0, 0.5))
			_after(0.3, fx.onda.bind(po, cell * 6.0, 0.6))
			_after(0.3, shake.emit.bind(30.0))
			for i in 4:
				_after(0.35 + 0.12 * i, fx.sparks.bind(po + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)) * cell, Color(1, 0.7, 0.3), 14, 900, 0.8, Vector2(0, -1), 1.0))
			Sfx.play("fuse", 0.8)
			_after(0.3, Sfx.play.bind("bomb", 0.6))
			_after(0.32, Sfx.play.bind("bighit", 0.7))
		"aurora":
			# Aurora: a noite cai, faixas de cor dançam no céu e o tabuleiro inteiro se desfaz em espiral
			for x in W:
				for y in H:
					var c := Vector2i(x, y)
					var v := Vector2(c - ctr)
					var ang := fposmod(atan2(v.y, v.x), TAU) / TAU
					_set_min(clear, c, 0.30 + 0.03 * v.length() + 0.18 * ang)
			var arco := [Color("ff6b8a"), Color("ffb347"), Color("ffe66b"), Color("7dffa1"), Color("6bd3ff"), Color("b38cff")]
			for i in arco.size():
				var y0 := wpos(Vector2i(0, 0)).y - cell * (0.8 + 0.35 * i)
				var l := Vector2(wpos(Vector2i(0, 0)).x - cell, y0)
				var r := Vector2(wpos(Vector2i(W - 1, 0)).x + cell, y0 - cell * 0.3)
				_after(0.04 * i, fx.lance.bind((l + r) * 0.5, l, r, arco[i], cell * 0.7, 0.9))
			for i in 30:
				var pt := wpos(Vector2i(rng.randi() % W, rng.randi() % H))
				_after(0.3 + 0.02 * i, fx.sparkles.bind(pt, arco[i % arco.size()], 3, cell * 0.4, 0.8))
			_after(0.25, fx.glow_flash.bind(po, Color(0.7, 1.0, 0.9), cell * 7.0, 0.7))
			Sfx.play("chime", 0.7)
			_after(0.2, Sfx.play.bind("sparkle", 0.8))
			_after(0.45, Sfx.play.bind("fanfare", 1.1, -4.0))
		"chuva", "constelacao":
			# todas as peças da cor viram especiais (linhas ou bombas) e disparam em sequência
			var alvos := []
			for x in W:
				for y in H:
					var c := Vector2i(x, y)
					if _k(x, y) == k_alvo and c != ctr:
						alvos.append(c)
			alvos.sort_custom(func(u, v): return _dist(u, ctr) < _dist(v, ctr))
			var prev := po
			for i in alvos.size():
				var c: Vector2i = alvos[i]
				var q = grid[c.x][c.y]
				var sp := SP_BOMB if id == "constelacao" else (SP_LINE_H if i % 2 == 0 else SP_LINE_V)
				q.set_special(sp)
				q.kill_anim()
				q.scale = Vector2(1.4, 1.4)
				q.glow = 1.0
				var tw = q.create_tween()
				tw.tween_property(q, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				_set_min(clear, c, 0.35 + 0.07 * i)
				if id == "constelacao":
					fx.bolt(prev, wpos(c), Color("fff3c4"), 0.6, 6.0)
					prev = wpos(c)
				else:
					fx.streak(po, wpos(c), _kcol(k_alvo).lightened(0.5), cell * 0.25, 0.3)
			fx.glow_flash(po, Color(1, 0.95, 0.8), cell * 3.0, 0.4)
			fx.sparkles(po, Color(1, 1, 0.85), 20, cell * 1.4, 0.9)
			Sfx.play("special", 0.9)
			_after(0.3, Sfx.play.bind("zap", 1.1))
		"furia":
			# Fúria do Vigia: cada especial do grupo vira uma tempestade de três linhas e três colunas
			for i in _cluster.size():
				var c: Vector2i = _cluster[i]
				var t0 := 0.1 + 0.09 * i
				fired.append({"cell": c, "sp": SP_CROSS3, "delay": t0, "kind": grid[c.x][c.y].kind})
				for a2 in _area(SP_CROSS3, c):
					_set_min(clear, a2, t0 + 0.03 * _dist(a2, c))
			fx.glow_flash(po, Color(1, 0.85, 0.4), cell * 5.0, 0.5)
			_after(0.1, shake.emit.bind(24.0))
	fired.append_array(_expand_chain(clear, {}))
	_parts = 2.4
	juice.emit("mega", combo, po, Vector2.ZERO)
	await _execute(clear, fired, [], [], [], {}, "combo", 0.0)


## Prelúdio das combinações raras: as peças do grupo tremem, brilham e se puxam para o centro.
func _segredo_prelude(cells: Array, ctr: Vector2i) -> void:
	var alvo := cpos(ctr)
	for c in cells:
		var p = grid[c.x][c.y]
		if p == null:
			continue
		p.kill_anim()
		p.z_index = 3
		var tw = p.create_tween().set_parallel(true)
		p.anim = tw
		tw.tween_property(p, "scale", Vector2(1.45, 1.45), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "glow", 1.0, 0.4)
		tw.tween_property(p, "position", p.position.lerp(alvo, 0.35), SEGREDO_PAUSA * 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "rotation", TAU * 1.5, SEGREDO_PAUSA * 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "flash", 0.9, SEGREDO_PAUSA).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	var po := wpos(ctr)
	fx.converge(po, Color(1, 0.95, 0.75), 30, cell * 3.2, SEGREDO_PAUSA * 0.8, 8.0)
	_after(SEGREDO_PAUSA * 0.5, fx.converge.bind(po, Color(1, 1, 1), 20, cell * 2.0, SEGREDO_PAUSA * 0.4, 6.0))
	_after(SEGREDO_PAUSA * 0.85, fx.glow_flash.bind(po, Color(1, 1, 0.9), cell * 3.0, 0.25))
	Sfx.play("charge", 0.8)


# ======================= pedras =======================

## Explosão perto: uma Explosiva ou combo grande racha a pedra duas vezes.
func _perto_de_bomba(c: Vector2i) -> bool:
	for f in _fired_now:
		if int(f["sp"]) in [SP_BOMB, SP_CROSS3, SP_MEGA] and _dist(f["cell"], c) <= 2.5:
			return true
	return false


func _pedra_fx(p: Node2D, quebrou: bool) -> void:
	if not is_instance_valid(p):
		return
	var pos := fx.to_local(p.global_position)
	fx.shards(pos, Color("9a9488"), 10 if quebrou else 6, 420, 12, 0.6)
	fx.dust(pos, 4 if quebrou else 2, cell * 0.4, cell * 0.4, 0.6, Color(0.6, 0.57, 0.52, 0.6), 30)
	Sfx.play("thud", randf_range(1.1, 1.3), -3.0, 0.03)
	if quebrou:
		Sfx.play("ice", 0.6, -6.0)
		p.kill_anim()
		var tw = p.create_tween()
		tw.tween_property(p, "scale", Vector2(0.2, 0.2), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(p.queue_free)
		pedra_quebrada.emit(pos, pedras_left())
	else:
		p.queue_redraw()
		var tw = p.create_tween()
		tw.tween_method(_treme.bind(p, cpos(p.cell)), 1.0, 0.0, 0.22)


func pedras_left() -> int:
	var n := 0
	for x in W:
		for y in H:
			var p = grid[x][y]
			if p != null and p.kind == PEDRA:
				n += 1
	return n


func _poe_pedras(livres: Array) -> void:
	var n := 0
	for c in livres:
		if n >= pedras:
			break
		var p = grid[c.x][c.y]
		if c.y < 2 or p.kind >= COLLECT or p.ice > 0:
			continue
		p.set_kind(PEDRA)
		p.set_ice(2)
		n += 1
	pedras = n


# ======================= escuridão e tinta =======================

func escura(c: Vector2i) -> bool:
	if tinta.has(c):
		return true
	if escuro == 0:
		return false
	if escuro == 1 and c.y < H / 2 or na_lanterna(c):
		return false
	if int(luz.get(c, 0)) > 0:
		return false
	for t in casas_tocha():
		if grid[t.x][t.y].acesa and _dist(t, c) <= 2.2:
			return false
	return true


## Mina: a lanterna pendurada no cavalo (canto de cima, à esquerda) alcança 43 das 64 casas.
func na_lanterna(c: Vector2i) -> bool:
	return escuro == 3 and lanterna and c.y + 0.3 * c.x < 5.95 * H / 8.0


func acende_lanterna() -> void:
	if lanterna:
		return
	lanterna = true
	for x in W:
		for y in H:
			veu.atraso(Vector2i(x, y), 0.06 * Vector2(x, y).length())
	Sfx.play("fuse", 1.1, -3.0)


## Ilumina em volta da casa por algumas jogadas.
func ilumina(c: Vector2i, raio: int, jogadas: int) -> void:
	for dx in range(-raio, raio + 1):
		for dy in range(-raio, raio + 1):
			var n := c + Vector2i(dx, dy)
			if _valid(n):
				if veu and int(luz.get(n, 0)) <= 0:
					veu.atraso(n, 0.05 * _dist(n, c))
				luz[n] = maxi(int(luz.get(n, 0)), jogadas)
	if veu:
		veu.clarao(c)


## O faro do lobo: tudo claro por algumas jogadas.
func clareia_tudo(jogadas: int) -> void:
	var de := Vector2i(0, H - 1)
	for x in W:
		for y in H:
			if veu:
				veu.atraso(Vector2i(x, y), 0.055 * _dist(Vector2i(x, y), de))
			luz[Vector2i(x, y)] = maxi(int(luz.get(Vector2i(x, y), 0)), jogadas)
	for c in tinta:
		_estoura_tinta(c, 0.055 * _dist(c, de))
	tinta.clear()


## Fim de cada jogada: a luz dos conjuntos e a tinta vão acabando.
func passa_jogada() -> void:
	for c in luz.keys():
		luz[c] = int(luz[c]) - 1
		if int(luz[c]) <= 0:
			luz.erase(c)
	for c in tinta.keys():
		tinta[c] = int(tinta[c]) - 1
		if int(tinta[c]) <= 0:
			tinta.erase(c)
			_estoura_tinta(c, 0.0)


## Tinta do polvo: cobre n casas por duas jogadas.
func espirra_tinta(n: int, de := Vector2.INF, cor := Color(0.17, 0.08, 0.33)) -> void:
	tinta_cor = cor
	var cand := []
	for x in W:
		for y in H:
			if not tinta.has(Vector2i(x, y)):
				cand.append(Vector2i(x, y))
	cand.shuffle()
	var gota := cor.lightened(0.18)
	for i in mini(n, cand.size()):
		var c: Vector2i = cand[i]
		var voo := 0.0
		if de != Vector2.INF:
			# cada jato sai do bicho, faz um arco e se esparrama na casa
			voo = 0.34 + 0.05 * i
			fx.jato(de, wpos(c), gota, 0.05 * i, 0.34, 34.0)
		veu.atraso(c, voo)
		tinta[c] = 2
		_after(voo, _espalha_tinta.bind(c, gota))
	Sfx.play("whoosh", 0.8, -4.0)


func _espalha_tinta(c: Vector2i, gota: Color) -> void:
	var p := wpos(c)
	fx.respingo(p, gota, 9, cell * 0.55)
	Sfx.play("land", randf_range(0.6, 0.85), -9.0, 0.03)
	var q = grid[c.x][c.y]
	if q != null and not busy:
		q.kill_anim()
		q.anim = q.create_tween()
		q.scale = Vector2(1.14, 0.84)
		q.anim.tween_property(q, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A mancha se desfaz: encolhe (veu.gd) e escorre em gotas.
func _estoura_tinta(c: Vector2i, espera: float) -> void:
	veu.atraso(c, espera)
	_after(espera, func():
		fx.respingo(wpos(c), tinta_cor.lightened(0.2), 6, cell * 0.4, true)
		Sfx.play("pop" if false else "land", 1.5, -14.0, 0.04))


## Nevasca: congela n peças comuns.
func congela(n: int) -> void:
	var lista := soltas()
	# nunca mais de um terço do tabuleiro preso
	for i in mini(mini(n, lista.size()), maxi(0, W * H / 3 - presas())):
		var c: Vector2i = lista[i]
		var p = grid[c.x][c.y]
		p.set_ice(1)
		ice_total += 1
		fx.shards(wpos(c), Color("dff4ff"), 6, 260, 9, 0.5)
		fx.sparkles(wpos(c), Color(0.9, 0.97, 1.0), 4, cell * 0.35)
	Sfx.play("ice", 1.3, -3.0)


# ======================= truques dos inimigos e do lugar =======================

## Esporos: n peças soltas ficam presas no fungo. Devolve quantas.
func semeia(n: int, de := Vector2.INF) -> int:
	var alvos: Array = soltas().slice(0, mini(n, maxi(0, W * H / 3 - presas())))
	for i in alvos.size():
		var c: Vector2i = alvos[i]
		var voo := 0.0
		if de != Vector2.INF:
			voo = 0.32 + 0.05 * i
			fx.jato(de, wpos(c), Color("b98af0"), 0.05 * i, 0.32, 26.0)
		_after(voo, prende.bind(c))
	return alvos.size()


## Um tentáculo rasga a coluna de baixo para cima e deixa as três peças de baixo presas.
func tentaculo(coluna: int) -> void:
	var x := clampi(coluna, 0, W - 1)
	var sp := Sprite2D.new()
	sp.texture = Art.tex("tentaculo")
	sp.centered = false
	var alt := cell * 3.6
	var k := alt / maxf(1.0, sp.texture.get_height())
	sp.offset = Vector2(-sp.texture.get_width() * 0.5, 0)
	sp.scale = Vector2(k * 1.15, k)
	sp.position = Vector2((x + 0.5) * cell, H * cell + 10.0)
	clip.add_child(sp)
	var topo := H * cell - alt * 0.94
	fx.dust(wpos(Vector2i(x, H - 1)), 8, cell * 0.7, cell * 0.5, 0.7, Color(0.36, 0.26, 0.40, 0.75), 90)
	Sfx.play("thud", 0.7, -1.0)
	shake.emit(9.0)
	var tw := sp.create_tween()
	tw.tween_property(sp, "position:y", topo, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(sp, "rotation", 0.10, 0.26)
	tw.tween_property(sp, "rotation", -0.10, 0.24).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sp, "rotation", 0.05, 0.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sp, "position:y", H * cell + 20.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(sp.queue_free)
	for i in 3:
		var y := H - 1 - i
		var p = grid[x][y]
		if p != null and p.kind < COLLECT and p.ice == 0 and p.special == SP_NONE and presas() < W * H / 3:
			_after(0.10 + 0.07 * i, prende.bind(Vector2i(x, y)))


## Tutorial: prepara uma linha de três da peça `kind` que falta um movimento. [de, para] ou [].
func arma_linha(kind: int) -> Array:
	for tenta in 80:
		var o := Vector2i(rng.randi_range(1, W - 4), rng.randi_range(2, H - 3))
		var alto := o + Vector2i(2, -1)          # a terceira peça desce e fecha a linha
		var casas := [o, o + Vector2i(1, 0), o + Vector2i(2, 0), alto]
		if not casas.all(func(c): return _valid(c) and grid[c.x][c.y] != null and grid[c.x][c.y].kind < COLLECT and grid[c.x][c.y].ice == 0 and grid[c.x][c.y].special == SP_NONE and not escura(c)):
			continue
		var antes := casas.map(func(c): return grid[c.x][c.y].kind)
		for c in [casas[0], casas[1], alto]:
			grid[c.x][c.y].set_kind(kind)
		grid[casas[2].x][casas[2].y].set_kind(kinds[(kinds.find(kind) + 1) % kinds.size()])
		if find_groups().is_empty():
			_swap_grid(alto, casas[2])
			var ok := not find_groups().is_empty()
			_swap_grid(alto, casas[2])
			if ok:
				return [alto, casas[2]]
		for i in casas.size():
			grid[casas[i].x][casas[i].y].set_kind(antes[i])
	return []

## Derruba n pedras em casas comuns (clava de Grumo, cabras na encosta).
func cai_pedras(n: int) -> int:
	var feitas := 0
	if pedras_left() >= 12:
		return 0
	for c in soltas():
		if feitas >= n:
			break
		var p = grid[c.x][c.y]
		p.set_kind(PEDRA)
		p.set_ice(2)
		p.kill_anim()
		var alvo := cpos(c)
		p.position = alvo - Vector2(0, cell * 5.0)
		p.anim = p.create_tween()
		p.anim.tween_interval(0.08 * feitas)
		p.anim.tween_property(p, "position", alvo, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		p.anim.tween_callback(func():
			fx.dust(wpos(c), 4, cell * 0.5, cell * 0.4, 0.6, Color(0.6, 0.57, 0.52, 0.7), 40)
			fx.shards(wpos(c), Color("9a9488"), 5, 320, 10, 0.5)
			Sfx.play("thud", randf_range(0.8, 1.0), -2.0)
			shake.emit(6.0))
		feitas += 1
	if find_moves().is_empty():
		_shuffle()
	return feitas


## O estouro da manada: uma linha é pisoteada. As peças se misturam e as especiais dela se perdem.
func pisoteia() -> void:
	var linhas := range(1, H)
	linhas.shuffle()
	var y: int = linhas[0]
	for tenta in 40:
		for x in W:
			var p = grid[x][y]
			if p != null and p.ice == 0 and (p.kind < COLLECT or p.kind == COR):
				if p.special != SP_NONE or p.kind == COR:
					p.set_special(SP_NONE)
				p.set_kind(_sorteia(kinds))
		if find_groups().is_empty() and not find_moves().is_empty():
			break
	for x in W:
		var p = grid[x][y]
		if p == null:
			continue
		var c := Vector2i(x, y)
		_after(0.045 * x, func():
			if is_instance_valid(p):
				p.kill_anim()
				p.anim = p.create_tween()
				p.scale = Vector2(1.25, 0.55)
				p.anim.tween_property(p, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			fx.dust(wpos(c) + Vector2(0, cell * 0.3), 3, cell * 0.4, cell * 0.5, 0.6, Color(0.82, 0.74, 0.6, 0.7), 50)
			Sfx.play("thud", 0.8 + 0.04 * x, -5.0))
	shake.emit(14.0)


## O vento da serra empurra uma linha inteira uma casa para o lado (nunca forma conjunto sozinho).
func vento() -> bool:
	var linhas := range(0, H)
	linhas.shuffle()
	for y in linhas:
		var livre := true
		for x in W:
			var p = grid[x][y]
			if p == null or p.ice > 0 or p.kind in [TOCHA, PEDRA]:
				livre = false
				break
		if not livre:
			continue
		for dir in ([1, -1] if rng.randf() < 0.5 else [-1, 1]):
			var antes := []
			for x in W:
				antes.append(grid[x][y])
			for x in W:
				grid[x][y] = antes[posmod(x - dir, W)]
			if not find_groups().is_empty() or find_moves().is_empty():
				for x in W:
					grid[x][y] = antes[x]
				continue
			for x in W:
				var p = grid[x][y]
				var c := Vector2i(x, y)
				p.cell = c
				p.kill_anim()
				# quem sai por um lado entra pelo outro
				if absf(p.position.x - cpos(c).x) > cell * 1.5:
					p.position.x = cpos(c).x - dir * cell
				p.anim = p.create_tween()
				p.anim.tween_property(p, "position", cpos(c), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var l := wpos(Vector2i(0, y))
			var r := wpos(Vector2i(W - 1, y))
			for k in 4:
				var o := Vector2(0, (k - 1.5) * cell * 0.22)
				fx.streak((l if dir > 0 else r) + o - Vector2(dir * 60.0, 0), (r if dir > 0 else l) + o, Color(0.9, 0.97, 1.0, 0.8), 9.0, 0.45 + 0.06 * k)
			fx.feathers((l + r) * 0.5, Color(0.95, 0.98, 1.0), 6, 420, 8, 0.9, "folha")
			Sfx.play("whoosh", 0.7, -1.0)
			return true
	return false
