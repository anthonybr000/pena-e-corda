extends Node2D
## Luta da guilda: três heróis, cada um com a própria peça e dois poderes (1 e 2 círculos), contra os perigos
## da missão. A quarta peça é o objetivo do lugar; a quinta é a Provisão de quem ficou em casa.
## Usa o mesmo tabuleiro da campanha (board.gd); as regras do combate são daqui.

const Board = preload("res://scripts/board.gd")
const Fx = preload("res://scripts/fx.gd")
const Actor = preload("res://scripts/actor.gd")
const Bg = preload("res://scripts/bg.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Hud = preload("res://scripts/ui_hud.gd")
const Art = preload("res://scripts/art.gd")
const Juice = preload("res://scripts/juice.gd")
const Vibra = preload("res://scripts/vibra.gd")
const Flash = preload("res://scripts/flash.gd")
const CombatFx = preload("res://scripts/combat_fx.gd")
const Guide = preload("res://scripts/guide.gd")
const Foco = preload("res://scripts/foco.gd")
const Guilda = preload("res://scripts/guilda.gd")
const GUi = preload("res://scripts/guilda_ui.gd")
const Cena = preload("res://scripts/guilda_cena.gd")
const Lay = preload("res://scripts/lay.gd")

const OBJ := 3
const PROV := 4
const CARGA := 0.115          # cada peça enche isto do círculo
const VIDA := {"dps": 56.0, "tank": 86.0, "suporte": 62.0}
const BARRA := 250.0          # vida do grupo + os três botões
const VENENO_DANO := 6.0

var main: Node
var missao := "ninho"
var d: Dictionary
var viagem: Dictionary
var world: Node2D
var bg: Node2D
var board: Node2D
var fx: Node2D
var ui: CanvasLayer
var root: Control
var S := 1.0
var chao := 540.0
var eq: Array = []            # heróis: {id, papel, node, btn, pos, meter, veneno, ferido, travado, feito}
var ini: Array = []           # inimigos: {nome, node, hp, hp_cur, seq, i, cd, bar, ...}
var alvo := 0
var hp := 100.0
var hp_max := 100.0
var escudo := 0.0
var hino := 0                 # jogadas com +40%
var forja := 0                # jogadas com o dano da forja
var forja_v := 0.0
var provoca := 0
var calmo := 0                # jogadas sem males novos (Jardim Sereno)
var obj := 0
var obj_ok := 0
var prov := 0
var prov_d: Dictionary
var usou_poder := false
var jogadas := 0
var ended := false
var pronto := false
var in_flight := 0
var _fila := -1
var _robo_t := 0.0
var _seta: Node2D
var t := 0.0

var hp_bar
var esc_lbl: Label
var esc_icon: Control
var obj_lbl: Label
var obj_ic: Control
var prov_lbl: Label
var prov_ic: Control
var buff_lbl: Label
var pausa: CanvasLayer
var _pend_guia: Array = []

# câmera e tempo (o mesmo tremor da campanha, enxuto)
var trauma := 0.0
var _kick := Vector2.ZERO
var _zoom := 0.0
var _foco := Vector2(450, 500)
var _noise: FastNoiseLite
var _cam_t := 0.0
var _tick := 0
var _stop_ate := 0
var _lento_ate := 0
var edge
var flash_rect: ColorRect
var escurece: ColorRect
var _aggs := {}


func setup(m: Node, id: String) -> void:
	main = m
	missao = id
	d = Guilda.MISSOES[id]
	viagem = Guilda.viagem(id)
	if viagem.is_empty():
		viagem = {"equipe": ["kaia", "toras", "mirela"], "casa": [], "prov": Guilda.provisao([])}
	prov_d = viagem["prov"]


func _ready() -> void:
	var ids: Array = viagem["equipe"].duplicate()
	var ord := {"suporte": 0, "dps": 1, "tank": 2}
	ids.sort_custom(func(a, b): return ord[Guilda.HEROIS[a]["papel"]] < ord[Guilda.HEROIS[b]["papel"]])
	GameData.pecas_guilda = ids.map(func(x): return int(Guilda.HEROIS[x]["peca"])) + [int(d["peca"]), 9]
	GameData.cores_guilda = ids.map(func(x): return Guilda.HEROIS[x]["cor"]) + [Color("b79af2") if missao == "ninho" else Color("b98352"), Color("ffd23f")]
	world = Node2D.new()
	add_child(world)
	var cel := 860.0 / 8.0
	var larg := cel * 8.0
	var by := Lay.h() - Lay.bottom() - BARRA - cel * 7.0 - 18.0
	chao = by - 42.0
	S = clampf((chao - Lay.top() - 250.0) / 300.0, 0.85, 1.5)
	bg = Bg.new()
	bg.fit(chao, Vector2(450, by + 300))
	world.add_child(bg)
	bg.setup(int(d["regiao"]))
	if missao == "ninho":
		bg.modulate = Color(1.5, 1.42, 1.75)
	elif missao == "urso":
		bg.modulate = Color(1.4, 1.4, 1.45)
	_monta_heroes(ids)
	board = Board.new()
	world.add_child(board)
	fx = Fx.new()
	world.add_child(fx)
	board.position = Vector2(450 - larg * 0.5, by)
	board.teia = true
	board.setup(8, 7, cel, [0, 1, 2, 3, 4], 0, 0, fx)
	board.locked = true
	_monta_ui()
	_monta_inimigos()
	_liga()
	_atualiza()
	hp_bar.set_value(hp, true)
	Sfx.play_music("battle")
	_abre()


func _exit_tree() -> void:
	GameData.pecas_guilda = []
	GameData.cores_guilda = []
	Engine.time_scale = GameData.base_time_scale


# ---------------- montagem ----------------

func _monta_heroes(ids: Array) -> void:
	hp_max = 0.0
	var x := 66.0 + 34.0 * S
	for i in ids.size():
		var id: String = ids[i]
		var h: Dictionary = Guilda.HEROIS[id]
		var a = Actor.new()
		a.look = id
		a.scale = Vector2(-S, S)
		a.position = Vector2(x + 90.0 * S * i, chao + [-34.0, 6.0, -20.0][i] * S)
		eq.append({"id": id, "papel": h["papel"], "node": a, "pos": a.position, "meter": 1.0 if Guilda.talento(id, "Pronto para tudo") else 0.0, "veneno": 0, "ferido": 0, "travado": 0, "feito": 0.0, "k": i, "f": Guilda.forca(id)})
		hp_max += float(VIDA[h["papel"]]) * (1.0 + 0.07 * (Guilda.nivel(id) - 1))
	hp_max = roundf(hp_max)
	hp = hp_max
	# quem está mais embaixo fica na frente
	var fila := eq.duplicate()
	fila.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	for h in fila:
		world.add_child(h["node"])


func _monta_inimigos() -> void:
	var n: int = d["inimigos"].size()
	var dif := 1.0 + 0.12 * mini(8, int(Guilda.feita(missao)["v"]))
	for i in n:
		var m: Dictionary = d["inimigos"][i]
		var a = Actor.new()
		a.look = str(m["look"])
		a.big = 1.0
		var g: float = float(m["big"]) * S
		a.scale = Vector2(g, g)
		var px := 900.0 - 46.0 - 104.0 * S if n == 1 else 900.0 - 60.0 - 62.0 * S - (0.0 if i == 1 else 128.0 * S)
		a.position = Vector2(px, chao - 6.0 + (0.0 if n == 1 or i == 0 else -30.0 * S))
		if missao == "ninho":
			a.modulate = Color(1.3, 1.24, 1.3)
		a.attack_reach = maxf(60.0, (a.position.x - eq[2]["pos"].x) / g - 48.0)
		world.add_child(a)
		world.move_child(a, eq[0]["node"].get_index())
		var v := roundf(float(m["hp"]) * dif)
		var u := _placa(i, n)
		ini.append({"nome": m["nome"], "look": m["look"], "node": a, "pos": a.position, "g": g, "hp": v, "hp_cur": v, "seq": m["seq"], "i": 0, "cd": int(m["seq"][0][1]), "couro": false, "mira": -1, "dead": false, "dif": 1.0 + 0.07 * mini(8, int(Guilda.feita(missao)["v"]))}.merged(u))
		u["bar"].max_v = v
		u["bar"].set_value(v, true)
	if n > 1:
		_seta = Node2D.new()
		_seta.z_index = 4
		world.add_child(_seta)
		_seta.draw.connect(func():
			_seta.draw_colored_polygon(PackedVector2Array([Vector2(-22, -26), Vector2(22, -26), Vector2(0, 6)]), Color(0, 0, 0, 0.5))
			_seta.draw_colored_polygon(PackedVector2Array([Vector2(-18, -28), Vector2(18, -28), Vector2(0, 0)]), Color("ffd84a")))


func _placa(i: int, n: int) -> Dictionary:
	var meia := n > 1
	var larg := 434.0 if meia else 876.0
	var p := Hud.plate(Vector2(12 + i * 442, Lay.top() + 92), larg)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.name = "Inimigo%d" % i
	p.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _toca_inimigo(i))
	root.add_child(p)
	var h := UiKit.hbox(10, false)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(92, 92) if not meia else Vector2(74, 74)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var nome := UiKit.label(str(d["inimigos"][i]["nome"]), 23 if not meia else 20, UiKit.CREAM, 6, HORIZONTAL_ALIGNMENT_LEFT, true)
	v.add_child(nome)
	var bar := Widgets.bar(Vector2(larg - (142.0 if not meia else 124.0), 36), Color("e5484d"))
	v.add_child(bar)
	var plano := UiKit.label("", 20 if not meia else 17, Color("ffcfa8"), 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	plano.clip_text = true
	plano.custom_minimum_size = Vector2(larg - (142.0 if not meia else 124.0), 28)
	v.add_child(plano)
	return {"placa": p, "ic": ic, "bar": bar, "plano": plano}


func _monta_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	root = Control.new()
	root.theme = UiKit.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in [Color(1, 1, 1, 0), Color(0.02, 0.0, 0.08, 0)]:
		var r := ColorRect.new()
		r.color = c
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(r)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if c.r > 0.5:
			flash_rect = r
		else:
			escurece = r
	var y := Lay.top()
	# objetivo e provisão
	var pl := Hud.plate(Vector2(12, y + 8), 0)
	root.add_child(pl)
	var l := UiKit.hbox(8, false)
	pl.add_child(l)
	var chaves: Array = ["kaia", "pim", "toras", "dorn", "mirela", "teo", "casulo", "caixa", "mel", "provisao"]
	obj_ic = Art.rect("pg_" + str(chaves[int(d["peca"])]), Vector2(56, 56))
	l.add_child(obj_ic)
	obj_lbl = UiKit.label("", 22, Color("fff0d0"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
	l.add_child(obj_lbl)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(12, 0)
	l.add_child(sp)
	prov_ic = Art.rect("pg_provisao", Vector2(56, 56))
	l.add_child(prov_ic)
	prov_lbl = UiKit.label("", 22, Color("ffe58a"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
	l.add_child(prov_lbl)
	buff_lbl = UiKit.label("", 19, Color("ffd6f0"), 6, HORIZONTAL_ALIGNMENT_RIGHT, true)
	buff_lbl.position = Vector2(490, y + 30)
	buff_lbl.size = Vector2(300, 30)
	root.add_child(buff_lbl)
	var pb := UiKit.button("II", Vector2(84, 62), false, 26)
	pb.position = Vector2(804, y + 14)
	pb.pressed.connect(toggle_pause)
	root.add_child(pb)
	# vida do grupo
	var bar_y := Lay.h() - Lay.bottom() - BARRA
	var hb := UiKit.hbox(8, false)
	hb.position = Vector2(20, bar_y + 6)
	root.add_child(hb)
	hb.add_child(Widgets.icon(Widgets.IC_HEART, 16))
	hp_bar = Widgets.bar(Vector2(690, 46), Color("43c159"))
	hp_bar.max_v = hp_max
	hp_bar.low_warn = 0.25
	hb.add_child(hp_bar)
	var ch := Widgets.chip(1, 0, "", "", Color("a9cdff"), 26)
	hb.add_child(ch)
	esc_lbl = ch.lbl
	esc_icon = ch.icon_node
	for i in eq.size():
		var b := GUi.BotaoHeroi.new()
		b.id = eq[i]["id"]
		b.name = "Heroi%d" % i
		b.position = Vector2(12 + i * 294, bar_y + 60)
		b.size = Vector2(288, 178)
		b.tocou.connect(_toca_heroi.bind(i))
		root.add_child(b)
		eq[i]["btn"] = b
	var el := CanvasLayer.new()
	el.layer = 9
	add_child(el)
	edge = CombatFx.EdgeFlash.new()
	el.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_noise = FastNoiseLite.new()
	_noise.frequency = 1.0
	_tick = Time.get_ticks_usec()
	get_tree().process_frame.connect(_relogio)


func _liga() -> void:
	board.pieces_cleared.connect(_estourou)
	board.group_formed.connect(func(shape, kind, c, _n, combo): _grupo(shape, kind, c, combo))
	board.cascade.connect(func(c): if c >= 3: Sfx.play("sparkle", 0.9 + 0.08 * c, -6.0))
	board.move_done.connect(func(): jogadas += 1)
	board.settled.connect(func(_c): _assentou())
	board.shake.connect(func(a): treme(clampf(a / 32.0, 0.0, 0.8)))
	board.hitstop.connect(func(s): para(s))
	board.flash.connect(func(c, a): clarao(c, a))
	board.dupla.connect(_dupla)
	board.shuffled.connect(func(): fx.text(_topo_tab(), "Sem jogadas. Embaralhando!", Color("bfe3ff"), 34, 1.4, Vector2(0, -20), 0.5))
	board.juice.connect(func(ev, nivel, pos, dir):
		var j := Juice.ev(ev, nivel)
		Vibra.ev(ev, nivel)
		para(float(j["hitstop"]))
		treme(float(j["trauma"]), dir)
		_zoom = minf(0.10, _zoom + float(j["zoom"]))
		_foco = pos
		if float(j["flash"]) > 0.0:
			edge.pulse(Color(1, 0.9, 0.6), float(j["flash"]) * 2.0 * (1.0 if GameData.settings.flashes else 0.35)))


# ---------------- câmera, tempo e utilidades ----------------

func treme(v: float, dir := Vector2.ZERO) -> void:
	if not bool(GameData.settings.shake) or v <= 0.0:
		return
	trauma = minf(1.0, trauma + v)
	if dir.length() > 0.01:
		_kick += dir.normalized() * 34.0 * v


func para(s: float) -> void:
	if s > 0.0:
		_stop_ate = maxi(_stop_ate, Time.get_ticks_msec() + int(s * 1000.0 / maxf(1.0, GameData.base_time_scale)))


func clarao(c: Color, a: float) -> void:
	flash_rect.color = Color(c, a * (1.0 if GameData.settings.flashes else 0.25))
	create_tween().tween_property(flash_rect, "color:a", 0.0, 0.35)


func _relogio() -> void:
	var us := Time.get_ticks_usec()
	var rd := clampf((us - _tick) / 1000000.0, 0.0, 0.1)
	_tick = us
	if not is_inside_tree():
		return
	var base := GameData.base_time_scale
	if get_tree().paused:
		Engine.time_scale = base
		return
	var ms := Time.get_ticks_msec()
	Engine.time_scale = base * (0.06 if ms < _stop_ate else (0.3 if ms < _lento_ate else 1.0))
	var rt := rd * maxf(1.0, base)
	_cam_t += rt
	trauma = maxf(0.0, trauma - 1.5 * rt)
	_kick *= exp(-11.0 * rt)
	_zoom *= exp(-4.0 * rt)
	var q := trauma * trauma
	var off := _kick + Vector2(_noise.get_noise_2d(_cam_t * 22.0, 0.0), _noise.get_noise_2d(_cam_t * 22.0, 77.0)) * 44.0 * q
	var s := 1.0 + _zoom
	world.transform = Transform2D(0.0, Vector2(s, s), 0.0, _foco - _foco * s + off) if s - 1.0 > 0.0005 or off.length() > 0.05 else Transform2D.IDENTITY


func _topo_tab() -> Vector2:
	return board.position + Vector2(430, 60)


func _ph(i: int) -> Vector2:
	return eq[i]["pos"] + Vector2(0, -104) * S


func _pi(i: int) -> Vector2:
	return ini[i]["node"].position + Vector2(-14, -62) * float(ini[i]["g"])


func _pc(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _vivos() -> Array:
	return range(ini.size()).filter(func(i): return not ini[i]["dead"])


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _num(chave: String, pos: Vector2, v: float, cor: Color, tam: int) -> void:
	var a: Dictionary = _aggs.get(chave, {})
	var ag := Time.get_ticks_msec()
	if not a.is_empty() and ag - int(a["t"]) < int(450.0 / maxf(1.0, GameData.base_time_scale)) and fx.text_alive(a["p"]):
		a["v"] = float(a["v"]) + v
		a["t"] = ag
		a["p"]["txt"] = ("" if chave.begins_with("d") else "+") + str(maxi(1, int(round(a["v"]))))
		a["p"]["sz"] = mini(int(a["p"]["sz"]) + 2, 78)
		fx.retext(a["p"], a["p"]["txt"], 0.35, 0.55)
		return
	_aggs[chave] = {"v": v, "t": ag, "p": fx.text(pos, ("" if chave.begins_with("d") else "+") + str(maxi(1, int(round(v)))), cor, tam, 1.0, Vector2(randf_range(-20, 20), -80), 1.0)}


func _pisca(node: CanvasItem, cor: Color, k := 0.6) -> void:
	node.create_tween().tween_method(func(v): Flash.apply(node, v, cor), k, 0.0, 0.16)


# ---------------- começo e tutoriais ----------------

func _abre() -> void:
	var qa: bool = GameData.args.has("shots") or GameData.autotest or GameData.args.has("qa")
	fx.text(Vector2(450, board.position.y + 300), str(d["nome"]), Color("ffe08a"), 50, 1.7, Vector2(0, -8), 1.2, 0.0, Color(1, 0.7, 0.2, 0.35))
	fx.text(Vector2(450, board.position.y + 360), str(d["lugar"]), Color("fff0d0"), 28, 1.7, Vector2(0, -8), 0.6)
	for i in ini.size():
		var a: Node2D = ini[i]["node"]
		a.position.x += 420
		var tw := a.create_tween()
		tw.tween_interval(0.25 + 0.2 * i)
		tw.tween_property(a, "position", ini[i]["pos"], 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			fx.dust(ini[i]["pos"], 8, 90, 30, 0.7)
			treme(0.2)
			Sfx.play("land", 0.7, -4.0))
	Sfx.play("roar", 0.8, -4.0)
	await _espera(maxf(1.1, board.intro_duration()))
	pronto = true
	_mostra_planos()
	if not qa:
		await _aula_inicial()
	board.locked = false


func _aula_inicial() -> void:
	var vis: Dictionary = Guilda.e()["vistos"]
	if vis.has("luta"):
		if not vis.has("m_" + missao):
			vis["m_" + missao] = 1
			await _guia([{"title": str(d["obj"]), "art": _arte("pg_" + {"ninho": "casulo", "estrada": "caixa", "urso": "mel"}[missao]), "text": str(d["obj_diz"])}])
		return
	vis["luta"] = 1
	vis["m_" + missao] = 1
	Guilda.salva()
	await _guia([{"title": "Cada herói tem a sua peça", "art": _linha_pecas([0, 1, 2]), "text": "O DPS causa dano. O Tank ergue escudo. O Suporte cura.\n\nA peça também enche os dois círculos do dono."}])
	var kd := _acha("dps")
	var m: Array = board.arma_linha(kd)
	if not m.is_empty():
		board.so_troca = m
		board.locked = false
		var a: Vector2 = board.to_global(board.cpos(m[0]))
		var c: Vector2 = board.to_global(board.cpos(m[1]))
		var meia: Vector2 = Vector2.ONE * float(board.cell) * 0.5
		var area := Rect2(a - meia, meia * 2.0).merge(Rect2(c - meia, meia * 2.0))
		await Foco.passo(self, {"txt": "Junte três peças de %s para ela atacar!" % Guilda.HEROIS[eq[kd]["id"]]["nome"], "alvo": func() -> Rect2: return area, "arrasta": [a, c], "folga": 6.0, "feito": func() -> bool: return board.so_troca.is_empty()})
		board.so_troca = []


## Depois da primeira jogada: as duas peças que não são de herói; depois, os poderes.
func _aulas_da_vez() -> void:
	if GameData.args.has("shots") or GameData.autotest or GameData.args.has("qa") or ended:
		return
	var vis: Dictionary = Guilda.e()["vistos"]
	if jogadas == 1 and not vis.has("pecas"):
		vis["pecas"] = 1
		await _guia([
			{"title": str(d["obj"]), "art": _arte("pg_" + {"ninho": "casulo", "estrada": "caixa", "urso": "mel"}[missao]), "text": str(d["obj_diz"])},
			{"title": "Provisão", "art": _arte("pg_provisao"), "text": "Vem de quem ficou em casa. Junte %d para usar.\n\n%s" % [Guilda.prov_n(), Guilda.provisao_txt(viagem["casa"])]}])
	for i in eq.size():
		if ended:
			return
		var ch := "poder2" if eq[i]["meter"] >= 1.99 else "poder1"
		if eq[i]["meter"] >= 0.995 and eq[i]["travado"] <= 0 and not vis.has(ch) and not (ch == "poder1" and vis.has("poder2")):
			vis[ch] = 1
			var h: Dictionary = Guilda.HEROIS[eq[i]["id"]]
			var feito := [false]
			eq[i]["btn"].tocou.connect(func(): feito[0] = true, CONNECT_ONE_SHOT)
			var p: Array = h["p1"] if ch == "poder1" else h["p2"]
			await Foco.passo(self, {"txt": ("Um círculo cheio! Toque em %s: %s. %s Se guardar até encher dois, o poder é outro." if ch == "poder1" else "Dois círculos! Toque em %s: %s. %s") % [h["nome"], str(p[0]).trim_suffix("!"), p[1]], "alvo": func() -> Rect2: return eq[i]["btn"].get_global_rect(), "feito": func() -> bool: return feito[0]})
			break
	Guilda.salva()


func _arte(n: String) -> Control:
	var c := CenterContainer.new()
	c.add_child(Art.rect(n, Vector2(170, 170)))
	return c


func _linha_pecas(ks: Array) -> Control:
	var h := UiKit.hbox(26)
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for k in ks:
		var v := VBoxContainer.new()
		v.add_child(Art.rect("pg_" + str(eq[k]["id"]), Vector2(130, 130)))
		v.add_child(UiKit.ink("%s · %s" % [Guilda.HEROIS[eq[k]["id"]]["nome"], Guilda.PAPEL[eq[k]["papel"]]["nome"]], 19, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
		h.add_child(v)
	return h


func _guia(pags: Array) -> void:
	var ok := [false]
	Guide.open(self, pags, func(): ok[0] = true)
	while not ok[0] and is_inside_tree():
		await get_tree().process_frame


func _guia_perigo(id: String) -> void:
	var vis: Dictionary = Guilda.e()["vistos"]
	if vis.has("p_" + id) or GameData.args.has("shots") or GameData.autotest or GameData.args.has("qa"):
		return
	vis["p_" + id] = 1
	Guilda.salva()
	var p: Dictionary = Guilda.PERIGO[id]
	await _guia([{"title": "Perigo: " + str(p["nome"]), "art": _arte(str(p["art"])), "text": "%s\n\nO que fazer: %s" % [p["diz"], p["resp"]]}])


func _acha(papel: String) -> int:
	for i in eq.size():
		if eq[i]["papel"] == papel:
			return i
	return 0


# ---------------- peças ----------------

func _grupo(shape: String, kind: int, c: Vector2, combo: int) -> void:
	if shape.begins_with("combo:"):
		fx.text(c, shape.substr(6), Color("ffe08a"), 44, 1.2, Vector2(0, -50), 1.2)
	elif combo >= 3:
		fx.text(c, ["", "", "Bom!", "Ótimo!", "Incrível!", "Espetacular!", "Fenomenal!", "LENDÁRIO!"][mini(combo, 7)], GameData.cor_peca(kind).lightened(0.4), 34 + 3 * mini(combo, 7), 1.0, Vector2(0, -60), 1.0)


func _estourou(entries: Array) -> void:
	var por := {}
	for e in entries:
		if int(e.kind) <= 4:
			por[e.kind] = por.get(e.kind, []) + [e]
	for k in por:
		var l: Array = por[k]
		var soma := 0.0
		for e in l:
			soma += float(e.mult)
		var n: int = mini(l.size(), [4, 6, 8, 10][clampi(int(GameData.settings.fx_quality), 0, 3)])
		var cor := GameData.cor_peca(k).lightened(0.25)
		for i in n:
			var e: Dictionary = l[int(i * l.size() / float(n))]
			in_flight += 1
			var ate: Vector2 = _ph(k) if k < 3 else _pc(obj_ic if k == OBJ else prov_ic)
			fx.orb(e.pos, ate, cor, float(e.delay) + 0.10 + 0.03 * i, randf_range(0.38, 0.5), _chegou.bind(k, soma / n, float(l.size()) / n), 0, 11.0)


## A peça chegou no dono: ele age (dano, escudo ou cura) e o círculo enche.
func _chegou(k: int, partes: float, casas: float) -> void:
	in_flight -= 1
	if ended:
		return
	if k == OBJ:
		if obj_ok < 3:
			obj = mini(int(d["obj_n"]) * (3 - obj_ok), obj + int(round(casas)))
		Sfx.play("tick", 1.4, -8.0, 0.04)
		_atualiza()
		return
	if k == PROV:
		prov += int(round(casas))
		Sfx.play("tick", 1.1, -8.0, 0.04)
		_atualiza()
		return
	var h: Dictionary = eq[k]
	var f: float = h["f"]
	if h["ferido"] > 0:
		fx.dust(_ph(k), 1, 30, 18, 0.4)
		return
	var al := _alvo()
	match h["papel"]:
		"dps":
			fx.streak(_ph(k) + Vector2(40, 0) * S, _pi(al) if al >= 0 else _ph(k), GameData.cor_peca(k).lightened(0.4), 12.0, 0.16)
			_dano(al, 6.2 * f * partes * (1.25 if Guilda.talento(h["id"], "Lâmina Afiada") else 1.0), k, "peca")
		"tank":
			_escuda(2.1 * f * partes, k)
			_dano(al, 2.6 * f * partes, k, "peca")
		"suporte":
			_cura(2.2 * f * partes, k)
			_dano(al, 1.3 * f * partes, k, "peca")
	_carrega(k, CARGA * casas * (1.25 if Guilda.talento(h["id"], "Pressa") else 1.0))
	h["node"].squash = Vector2(1.06, 0.95)
	h["node"].create_tween().tween_property(h["node"], "squash", Vector2.ONE, 0.18)


func _carrega(k: int, v: float) -> void:
	var antes: float = eq[k]["meter"]
	eq[k]["meter"] = minf(2.0, antes + v)
	for q: float in [1.0, 2.0]:
		if antes < q - 0.005 and eq[k]["meter"] >= q - 0.005:
			eq[k]["meter"] = maxf(eq[k]["meter"], q)
			var h: Dictionary = Guilda.HEROIS[eq[k]["id"]]
			eq[k]["btn"].pulo = 1.0
			fx.text(_pc(eq[k]["btn"]) + Vector2(0, -112), str(h["p1"][0] if q < 1.5 else h["p2"][0]).trim_suffix("!") + "!", h["cor"].lightened(0.45), 26, 1.3, Vector2(0, -50), 1.0)
			fx.ring(_pc(eq[k]["btn"]) - Vector2(70, 0), h["cor"], 110, 10, 0.5)
			Sfx.play("chime", 0.9 + 0.2 * q, -3.0)
	eq[k]["btn"].meter = eq[k]["meter"]


func _alvo() -> int:
	if alvo < ini.size() and not ini[alvo]["dead"]:
		return alvo
	var v := _vivos()
	return v[0] if not v.is_empty() else -1


func _cura(v: float, k := -1) -> void:
	if k >= 0 and Guilda.talento(eq[k]["id"], "Mãos Leves"):
		v *= 1.3
	var real := minf(v, hp_max - hp)
	hp += real
	if k >= 0:
		eq[k]["feito"] += real * 1.1
	if real > 0.05:
		_num("cura", _pc(hp_bar) + Vector2(-120, -44), real, Color("8dff9a"), 30)
	hp_bar.set_value(hp)


func _escuda(v: float, k := -1) -> void:
	if k >= 0:
		if Guilda.talento(eq[k]["id"], "Muralha"):
			v *= 1.3
		eq[k]["feito"] += v * 0.8
	escudo = minf(hp_max * 0.6, escudo + v)
	_num("esc", _pc(esc_icon) + Vector2(-20, -44), v, Color("a9cdff"), 28)
	_atualiza()


## Dano num inimigo. de = herói (para saber quem mais ajudou); tipo = "peca", "poder" ou "outro".
func _dano(i: int, v: float, de := -1, tipo := "outro") -> void:
	if i < 0 or ini[i]["dead"] or v <= 0.0:
		return
	var m: Dictionary = ini[i]
	if hino > 0:
		v *= 1.4
	if forja > 0:
		v *= 1.0 + forja_v
	if tipo == "poder" and m["couro"]:
		m["couro"] = false
		fx.text(_pi(i) + Vector2(0, -120 * S), "O couro abriu!", Color("ffe0b0"), 34, 1.3)
		fx.shards(_pi(i), Color("a08868"), 18, 520, 13, 0.7)
		Sfx.play("shield_break", 0.8)
		_mostra_planos()
	if m["couro"]:
		v *= 0.5
	m["hp_cur"] = maxf(0.0, float(m["hp_cur"]) - v)
	if de >= 0:
		eq[de]["feito"] += v
	m["bar"].set_value(m["hp_cur"])
	var p := _pi(i) + Vector2(randf_range(-30, 30), randf_range(-26, 20))
	var grande := tipo == "poder" or tipo == "dupla"
	if grande:
		fx.text(_pi(i) + Vector2(0, -80 * S), str(int(round(v))) + "!", Color("ffd84a"), 72, 1.4, Vector2(0, -60), 1.3, randf_range(-0.08, 0.08), Color(1, 0.6, 0.3, 0.4))
		para(0.06)
		treme(0.35, Vector2(1, -0.2))
		Sfx.play("bighit", 1.0, -2.0)
	else:
		_num("d%d" % i, _pi(i) + Vector2(0, -70 * S), v, Color("fff1d6"), 32)
		Sfx.play("hit", randf_range(0.9, 1.15), -8.0, 0.04)
	fx.sparks(p, Color(1, 0.95, 0.75), 10 if grande else 3, 480, 0.25, Vector2(-1, 0.1), 0.9)
	_pisca(m["node"], Color(1, 0.96, 0.86), 0.8 if grande else 0.45)
	m["node"].hurt(0.9 if grande else 0.3)
	if m["hp_cur"] <= 0.0:
		_cai(i)


func _cai(i: int) -> void:
	var m: Dictionary = ini[i]
	m["dead"] = true
	_lento_ate = Time.get_ticks_msec() + int(420.0 / maxf(1.0, GameData.base_time_scale))
	_foco = _pi(i)
	_zoom = 0.07
	m["node"].anticipate(false)
	m["node"].defeat(true)
	m["placa"].modulate = Color(0.55, 0.55, 0.6, 0.8)
	m["plano"].text = "Fugiu!"
	fx.dust(ini[i]["pos"], 12, 110, 36, 0.9)
	fx.sparkles(_pi(i), Color("ffe7a0"), 18, 110, 1.0)
	Sfx.play("roar", 1.4, -6.0)
	for h in eq:
		h["btn"].mira = false
	_mostra_planos()


# ---------------- fim da jogada ----------------

func _assentou() -> void:
	board.locked = true
	var t0 := Time.get_ticks_msec()
	while in_flight > 0 and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	in_flight = 0
	if ended:
		return
	await _marcos()
	if _acabou():
		return
	# males que correm
	var doente := eq.filter(func(h): return h["veneno"] > 0).size()
	if doente > 0:
		_fere(VENENO_DANO * doente * float(ini[0]["dif"]), Color("b8f07a"))
		for h in eq:
			if h["veneno"] > 0:
				h["veneno"] -= 1
				fx.sparkles(_ph(h["k"]), Color("9be36a"), 6, 50, 0.6)
	for h in eq:
		h["ferido"] = maxi(0, h["ferido"] - 1)
		h["travado"] = maxi(0, h["travado"] - 1)
	_atualiza()
	if hp <= 0.0:
		_perdeu()
		return
	for i in _vivos():
		var m: Dictionary = ini[i]
		m["cd"] -= 1
		if m["cd"] <= 0:
			await _age(i)
			m["i"] = (int(m["i"]) + 1) % m["seq"].size()
			m["cd"] = int(m["seq"][m["i"]][1])
			m["mira"] = -1
			if hp <= 0.0:
				_mostra_planos()
				_perdeu()
				return
			if _acabou():
				return
	hino = maxi(0, hino - 1)
	forja = maxi(0, forja - 1)
	calmo = maxi(0, calmo - 1)
	_mostra_planos()
	# o que pede preparo é avisado antes; o resto se explica quando acontece
	for i in _vivos():
		if str(_plano(i)[0]) in ["bote", "mira", "rugido"]:
			await _guia_perigo(str(_plano(i)[0]))
	await _aulas_da_vez()
	await board.garante_jogada()
	if not ended:
		board.locked = false


func _acabou() -> bool:
	if _vivos().is_empty():
		if not ended:
			_venceu()
		return true
	return ended


func _fere(v: float, cor: Color) -> void:
	hp = maxf(0.0, hp - v)
	hp_bar.set_value(hp)
	fx.text(_pc(hp_bar) + Vector2(-60, -40), "-%d" % int(round(v)), cor, 34, 1.0)


## Objetivo do lugar e Provisão.
func _marcos() -> void:
	var n := int(d["obj_n"])
	while obj >= n and obj_ok < 3 and not ended:
		obj -= n
		obj_ok += 1
		_atualiza()
		await _objetivo()
		if _acabou():
			return
	while prov >= Guilda.prov_n() and not ended:
		prov -= Guilda.prov_n()
		_atualiza()
		await _provisao()


func _objetivo() -> void:
	var c := Vector2(450, board.position.y - 130.0)
	Sfx.play("fanfare", 1.2, -5.0)
	fx.ring(_pc(obj_ic), Color("fff0c0"), 130, 12, 0.5)
	match missao:
		"ninho":
			var g = Actor.new()
			g.look = "nico"
			g.modulate = [Color(1, 1, 1), Color(0.86, 0.92, 1.1), Color(1.08, 0.95, 0.86)][obj_ok - 1]
			g.scale = Vector2(-S, S) * 0.92
			g.position = Vector2(-90, chao + 16)
			world.add_child(g)
			world.move_child(g, board.get_index())
			fx.text(c, "Aldeão solto! (%d de 3)" % obj_ok, Color("e6d8ff"), 40, 1.5, Vector2(0, -12), 1.1)
			var tw: Tween = g.create_tween()
			tw.tween_property(g, "position:x", eq[1]["pos"].x + 34.0 * S, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			await _espera(0.55)
			g.play_attack()
			await _espera(0.3)
			var al := _alvo()
			if al >= 0:
				fx.orb(g.position + Vector2(20, -80) * S, _pi(al), Color("d8c8b0"), 0.0, 0.26, func(): _dano(al, 34.0 + 0.03 * float(ini[al]["hp"]), -1, "poder"), 1, 15.0)
			_cura(hp_max * 0.10)
			await _espera(0.5)
			var t2: Tween = g.create_tween()
			g.scale.x = absf(g.scale.x)
			t2.tween_property(g, "position:x", -120.0, 0.5)
			t2.tween_callback(g.queue_free)
		"estrada":
			fx.text(c, "Carga recuperada! (%d de 3)" % obj_ok, Color("ffe0b0"), 40, 1.5, Vector2(0, -12), 1.1)
			_escuda(30.0)
			fx.converge(_ph(2), Color("ffd8a0"), 18, 190, 0.4, 7.0)
			await _espera(0.5)
		"urso":
			fx.text(c, "O urso parou para comer mel!", Color("ffd890"), 38, 1.6, Vector2(0, -12), 1.1)
			for i in _vivos():
				ini[i]["cd"] += 2
				ini[i]["node"].anticipate(false)
				ini[i]["node"].celebrate(true)
				fx.sparkles(_pi(i), Color("ffcf5a"), 18, 100, 1.0)
			await _espera(0.8)
			for i in _vivos():
				ini[i]["node"].celebrate(false)
			_mostra_planos()


func _provisao() -> void:
	var quem := []
	Sfx.play("heal")
	fx.ring(_pc(prov_ic), Color("ffe58a"), 120, 12, 0.5)
	for i in 3:
		fx.orb(_pc(prov_ic), _ph(i), Color("ffe58a"), 0.06 * i, 0.4, Callable(), 0, 12.0)
	await _espera(0.45)
	if float(prov_d["cura"]) > 0.0:
		_cura(float(prov_d["cura"]))
		quem.append("Pão seco" if prov_d["pao"] else "Comida quente")
	if prov_d["limpa"]:
		_limpa(["veneno", "ferido"])
		quem.append("frasco")
	if float(prov_d["forja"]) > 0.0:
		forja = 3
		forja_v = float(prov_d["forja"])
		quem.append("lâminas afiadas")
	fx.text(_topo_tab() + Vector2(0, -20), "Provisão: " + ", ".join(quem), Color("ffe58a"), 32, 1.5, Vector2(0, -14), 0.9)
	_atualiza()
	await _espera(0.3)


func _limpa(quais: Array) -> void:
	for h in eq:
		for q in quais:
			if h[q] > 0:
				h[q] = 0
				fx.sparkles(_ph(h["k"]), Color("c8ffd0"), 12, 60, 0.8)
				fx.ring(_ph(h["k"]), Color("a8ffb8"), 80, 8, 0.35)
	_atualiza()


# ---------------- a vez dos inimigos ----------------

func _plano(i: int) -> Array:
	return ini[i]["seq"][int(ini[i]["i"])]


func _mostra_planos() -> void:
	for h in eq:
		h["btn"].mira = false
	for i in ini.size():
		var m: Dictionary = ini[i]
		if m["dead"]:
			continue
		var p := _plano(i)
		var g: Dictionary = Guilda.PERIGO[p[0]]
		m["ic"].texture = Art.tex(str(g["art"]))
		var cd := int(m["cd"])
		m["plano"].text = ("%s na próxima!" % g["nome"] if cd <= 1 else "%s em %d jogadas" % [g["nome"], cd]) + ("  ·  Couro grosso" if m["couro"] else "")
		m["plano"].add_theme_color_override("font_color", Color("ff8a6a") if cd <= 1 else Color("ffcfa8"))
		m["node"].anticipate(cd <= 1 and p[0] in ["bote", "golpe", "mira", "furto"])
		if p[0] == "mira":
			if int(m["mira"]) < 0:
				# o mais fraco: quem tem menos vida própria (nunca o Tank, se houver outro)
				var c := eq.filter(func(h): return h["papel"] != "tank")
				m["mira"] = (c if not c.is_empty() else eq).pick_random()["k"]
			eq[int(m["mira"])]["btn"].mira = true
	if _seta:
		var a := _alvo()
		_seta.visible = a >= 0 and _vivos().size() > 1
		if a >= 0:
			_seta.position = ini[a]["pos"] + Vector2(-4, -205) * float(ini[a]["g"])
	for i in ini.size():
		if ini.size() > 1 and not ini[i]["dead"]:
			ini[i]["placa"].modulate = Color.WHITE if i == _alvo() else Color(0.78, 0.78, 0.82)


func _age(i: int) -> void:
	var m: Dictionary = ini[i]
	var p := _plano(i)
	var dn := float(p[2]) * float(m["dif"])
	fx.text(_pi(i) + Vector2(-10, -118 * S), str(Guilda.PERIGO[p[0]]["nome"]) + "!", Color("ffb08a"), 38, 1.2, Vector2(0, -20), 1.1)
	match str(p[0]):
		"bote", "golpe":
			await _bate(i, dn, p[0] == "bote")
		"veneno":
			await _bate(i, dn, false, Color("a8e85a"))
			if not _protegido(i):
				var c := eq.filter(func(h): return h["veneno"] <= 0)
				if c.is_empty():
					c = eq
				var h: Dictionary = c.pick_random()
				h["veneno"] = 5
				fx.text(_ph(h["k"]) + Vector2(0, -90 * S), "Envenenado!", Color("c8ff8a"), 28, 1.2)
				fx.sparkles(_ph(h["k"]), Color("a8e85a"), 14, 60, 0.9)
		"teia":
			m["node"].play_attack()
			Sfx.play("whoosh", 0.8)
			await _espera(0.35)
			var n := 5 if board.presas() < 8 else 2
			var casas: Array = board.soltas().slice(0, n)
			for j in casas.size():
				var c: Vector2i = casas[j]
				fx.orb(_pi(i), board.position + board.cpos(c), Color("f2f4ff"), 0.05 * j, 0.34, func(): if board.grid[c.x][c.y] != null and board.grid[c.x][c.y].kind <= 4: board.prende(c), 1, 14.0)
			await _espera(0.36 + 0.05 * casas.size() + 0.15)
			_golpeia(i, dn, 2)
		"furto":
			await _bate(i, dn, false)
			if not _protegido(i):
				var h: Dictionary = eq.reduce(func(a, b): return a if a["meter"] >= b["meter"] else b)
				if h["meter"] > 0.05:
					h["meter"] = maxf(0.0, h["meter"] - 0.8)
					h["btn"].meter = h["meter"]
					for j in 5:
						fx.orb(_ph(h["k"]), _pi(i), Guilda.HEROIS[h["id"]]["cor"], 0.04 * j, 0.34, Callable(), 0, 10.0)
					fx.text(_ph(h["k"]) + Vector2(0, -90 * S), "Roubou a carga!", Color("ffd0a0"), 28, 1.2)
		"mira":
			var k := int(m["mira"]) if provoca <= 0 else _tank()
			m["node"].play_attack()
			await _espera(0.42)
			var tinha := escudo
			fx.orb(_pi(i) + Vector2(-20, -10), _ph(k), Color("fff1d6"), 0.0, 0.2, Callable(), 1, 15.0, 0.0)
			await _espera(0.2)
			var passou := _golpeia(i, dn, k)
			if passou > 0.5 and not _protegido(i) and tinha < dn:
				eq[k]["ferido"] = 3
				fx.text(_ph(k) + Vector2(0, -90 * S), "Ferido!", Color("ff9a8a"), 30, 1.2)
		"couro":
			m["couro"] = true
			m["node"].celebrate(true)
			Sfx.play("roar", 0.7)
			fx.converge(_pi(i), Color("b89a70"), 26, 220, 0.5, 9.0)
			treme(0.3)
			await _espera(0.6)
			m["node"].celebrate(false)
		"rugido":
			m["node"].celebrate(true)
			Sfx.play("roar", 0.55, 2.0)
			for j in 3:
				fx.onda(_pi(i), (260.0 + 130.0 * j) * S, 0.5)
			treme(0.6, Vector2(-1, 0))
			await _espera(0.45)
			_golpeia(i, dn, 2)
			if not _protegido(i):
				for h in eq:
					h["travado"] = 3     # a jogada que está fechando não conta
				fx.text(_topo_tab(), "Poderes travados!", Color("ffb0a0"), 38, 1.4, Vector2(0, -16), 1.0)
			await _espera(0.35)
			m["node"].celebrate(false)
	if provoca > 0 and str(p[0]) != "couro":
		provoca -= 1
	_atualiza()
	await _espera(0.25)
	if hp > 0.0:
		await _guia_perigo(str(p[0]))


## Males novos não pegam com o Jardim Sereno nem quando o Tank provoca.
func _protegido(_i: int) -> bool:
	if calmo > 0 or provoca > 0:
		var k := _tank() if provoca > 0 else 0
		fx.text(_ph(k) + Vector2(0, -96 * S), "Não pegou!", Color("d0ffd8"), 28, 1.1)
		return true
	return false


func _tank() -> int:
	return _acha("tank") if eq.any(func(h): return h["papel"] == "tank") else 2


func _bate(i: int, v: float, forte: bool, _cor := Color.WHITE) -> void:
	var a: Node2D = ini[i]["node"]
	var k := _tank() if provoca > 0 else (2 if forte else randi() % 3)
	var bateu := [false]
	var f := func():
		if bateu[0]:
			return
		bateu[0] = true
		_golpeia(i, v, k, forte)
	if str(ini[i]["look"]) == "arqueiro":
		a.play_attack()
		await _espera(0.42)
		fx.orb(_pi(i) + Vector2(-20, -10), _ph(k), Color("fff1d6"), 0.0, 0.2, f, 1, 13.0, 0.0)
		await _espera(0.35)
		f.call()
		return
	a.hit_frame.connect(f, CONNECT_ONE_SHOT)
	var dur: float = a.play_attack()
	await _espera(dur + 0.05)
	f.call()
	if a.hit_frame.is_connected(f):
		a.hit_frame.disconnect(f)


## O golpe chega: o escudo segura primeiro. Devolve o que passou.
func _golpeia(i: int, v: float, k: int, forte := false) -> float:
	if provoca > 0:
		k = _tank()
		v *= 0.5
	v = roundf(v)
	var seg := minf(escudo, v)
	escudo -= seg
	var pas := v - seg
	var p := _ph(k)
	if eq[k]["papel"] == "tank":
		eq[k]["feito"] += seg
	if seg > 0.0:
		fx.ring(p + Vector2(50, 0) * S, Color("a9d2ff"), 130, 13, 0.34)
		fx.shards(p + Vector2(50, 0) * S, Color("8fc0ff"), 9, 380, 11, 0.6, Vector2(1, -0.3), 1.0)
		fx.text(p + Vector2(60, -70) * S, "Bloqueou %d" % int(seg), Color("a9cdff"), 26, 1.1)
		Sfx.play("shield", 0.85)
		for h in eq:
			if h["papel"] == "tank" and Guilda.talento(h["id"], "Espinhos"):
				_dano(i, seg * 0.4, h["k"])
	if pas > 0.0:
		_fere(pas, Color("ff6a5a"))
		eq[k]["node"].hurt(minf(1.0, pas / 24.0 + 0.3))
		_pisca(eq[k]["node"], Color(1, 0.4, 0.34))
		fx.sparks(p, Color(1, 0.8, 0.7), 10, 500, 0.3, Vector2(-1, 0.1), 0.8)
		edge.pulse(Color(1, 0.12, 0.08), 0.55 if forte else 0.35, 0.1)
		Sfx.play("slash", 0.9)
		Vibra.ev("hurt")
		treme(0.5 if forte else 0.28, Vector2(-1, 0.1))
		para(0.07 if forte else 0.03)
	_atualiza()
	return pas


# ---------------- poderes ----------------

func _toca_heroi(k: int) -> void:
	if ended or not pronto:
		return
	var h: Dictionary = eq[k]
	if not h["btn"].pronto():
		Sfx.play("nope", 1.0, -8.0)
		var p: Dictionary = Guilda.HEROIS[h["id"]]
		fx.text(_pc(h["btn"]) + Vector2(0, -110), "Travado pelo rugido" if h["travado"] > 0 else "Junte peças de %s" % p["nome"], Color("ffd8b0"), 24, 1.1)
		return
	if board.busy or board.locked:
		_fila = k
		return
	_poder(k)


func _poder(k: int) -> void:
	var h: Dictionary = eq[k]
	var forte: bool = h["meter"] >= 1.99
	board.locked = true
	usou_poder = true
	h["meter"] = 0.0 if forte else maxf(0.0, h["meter"] - 1.0)
	h["btn"].meter = h["meter"]
	var id: String = h["id"]
	var info: Dictionary = Guilda.HEROIS[id]
	var f: float = h["f"] * (1.3 if Guilda.talento(id, "Golpe Treinado") else 1.0)
	var cor: Color = info["cor"]
	Vibra.ev("skill")
	Sfx.play("charge", 1.1 if forte else 1.4, -4.0)
	fx.converge(_ph(k), cor.lightened(0.4), 22 if forte else 14, 190, 0.32, 8.0)
	if forte:
		create_tween().tween_property(escurece, "color:a", 0.34, 0.18)
		_foco = _ph(k)
		_zoom = 0.05
		fx.text(_topo_tab() + Vector2(0, -10), str(info["p2"][0]).trim_suffix("!") + "!", cor.lightened(0.35), 58, 1.5, Vector2(0, -12), 1.4, 0.0, Color(cor, 0.5))
	else:
		fx.text(_ph(k) + Vector2(10, -112 * S), str(info["p1"][0]).trim_suffix("!") + "!", cor.lightened(0.45), 32, 1.1)
	await _espera(0.34 if forte else 0.18)
	match id + ("2" if forte else "1"):
		"kaia1":
			await _avanca(k, func(): _corte(_alvo(), 52.0 * f, k, 2))
			_solta_teias(4, k)
		"kaia2":
			await _avanca(k, func():
				for q in 5:
					get_tree().create_timer(0.09 * q).timeout.connect(func(): _corte(_alvo(), 27.0 * f, k, 1)))
			await _espera(0.35)
			_solta_teias(99, k)
		"pim1":
			await _bomba(k, 34.0 * f, false)
		"pim2":
			await _bomba(k, 92.0 * f, true)
			_solta_teias(99, k)
			_solta_pedras()
		"toras1":
			h["node"].celebrate(true)
			_redoma(k, 150.0)
			_escuda(23.0 * f, k)
			await _espera(0.4)
		"toras2":
			h["node"].celebrate(true)
			_redoma(k, 230.0)
			_escuda(34.0 * f, k)
			provoca = 2
			for i in _vivos():
				fx.lance(_pi(i), _ph(k), _pi(i), Color("ffb08a"), 30, 0.5)
			fx.text(_ph(k) + Vector2(0, -150 * S), "Venham em mim!", Color("cfe0ff"), 32, 1.4)
			await _espera(0.55)
		"dorn1":
			await _avanca(k, func(): _pancada(_alvo(), 40.0 * f, k))
			_escuda(12.0 * f, k)
		"dorn2":
			await _avanca(k, func():
				for i in _vivos():
					ini[i]["cd"] += 2
					fx.text(_pi(i) + Vector2(0, -130 * S), "Atordoado!", Color("ffe9a0"), 30, 1.3)
					_pancada(i, 56.0 * f, k))
			_escuda(24.0 * f, k)
			_mostra_planos()
		"mirela1":
			_floresce(k, 12)
			_cura(20.0 * f, k)
			_limpa(["veneno", "ferido"])
			h["feito"] += 12.0
			await _espera(0.45)
		"mirela2":
			_floresce(k, 40)
			_cura(46.0 * f, k)
			_limpa(["veneno", "ferido", "travado"])
			calmo = 3
			h["feito"] += 25.0
			await _espera(0.6)
		"teo1":
			_canta(k, 8)
			_cura(13.0 * f, k)
			_limpa(["travado", "ferido"])
			for j in 3:
				if j != k:
					_carrega(j, 0.35)
			h["feito"] += 16.0
			await _espera(0.45)
		"teo2":
			_canta(k, 24)
			hino = 3
			_limpa(["travado"])
			for j in 3:
				if j != k:
					_carrega(j, 0.8)
			h["feito"] += 45.0
			await _espera(0.6)
	h["node"].celebrate(false)
	if forte:
		create_tween().tween_property(escurece, "color:a", 0.0, 0.3)
	_atualiza()
	await _espera(0.2)
	if _acabou():
		return
	if board.find_moves().is_empty():
		await board.garante_jogada()
	board.locked = false
	await _aulas_da_vez()


func _avanca(k: int, hit: Callable) -> void:
	var a: Node2D = eq[k]["node"]
	var al := _alvo()
	a.attack_reach = maxf(50.0, (ini[al]["pos"].x - eq[k]["pos"].x) / S - 110.0)
	var bateu := [false]
	var f := func():
		if not bateu[0]:
			bateu[0] = true
			hit.call()
	a.hit_frame.connect(f, CONNECT_ONE_SHOT)
	var dur: float = a.play_attack()
	await _espera(dur + 0.05)
	f.call()
	if a.hit_frame.is_connected(f):
		a.hit_frame.disconnect(f)


func _corte(i: int, v: float, k: int, n: int) -> void:
	if i < 0:
		return
	var p := _pi(i)
	Sfx.play("slash", randf_range(1.0, 1.4))
	for q in n:
		var a := randf_range(-0.9, 0.9)
		var dd := Vector2.from_angle(a) * 150.0 * S
		fx.lance(p, p - dd, p + dd, Color("ffd0d4"), 34, 0.28)
	_dano(i, v, k, "poder")


func _pancada(i: int, v: float, k: int) -> void:
	if i < 0:
		return
	var p := _pi(i)
	Sfx.play("bomb", 0.9)
	fx.onda(p + Vector2(0, 60) * S, 280.0 * S, 0.42)
	fx.ring(p, Color("9ff0ea"), 200, 16, 0.42)
	fx.shards(p, Color("d8f4f0"), 14, 540, 12, 0.6)
	_dano(i, v, k, "poder")


func _bomba(k: int, v: float, forte: bool) -> void:
	eq[k]["node"].celebrate(true)
	var vs := _vivos()
	for j in vs.size():
		var i: int = vs[j]
		fx.orb(_ph(k), _pi(i), Color("ffb04a"), 0.10 * j, 0.42, func():
			var p := _pi(i)
			Sfx.play("bomb", 1.0 if forte else 1.3)
			fx.burst(p, Color("ff9a3a"), 26 if forte else 14, 460, 14)
			fx.glow_flash(p, Color(1, 0.75, 0.35), 230 if forte else 130, 0.28)
			fx.onda(p, (330.0 if forte else 200.0) * S, 0.4)
			fx.dust(p, 9, 110, 38, 0.9, Color(0.35, 0.3, 0.32, 0.6))
			clarao(Color(1, 0.85, 0.6), 0.35 if forte else 0.15)
			_dano(i, v, k, "poder"), 0, 18.0, 260.0)
	await _espera(0.62 + 0.10 * vs.size())


func _redoma(k: int, raio: float) -> void:
	var p := _ph(k) + Vector2(30, 10) * S
	Sfx.play("shield", 0.75)
	fx.ring(p, Color("a9d2ff"), raio * S, 18, 0.5)
	fx.ring(p, Color("ffffff"), raio * 0.7 * S, 10, 0.4)
	fx.glow_flash(p, Color(0.5, 0.72, 1.0), raio * S, 0.35)
	fx.sparkles(p, Color("cfe2ff"), 14, raio * 0.6, 0.9)


func _floresce(k: int, n: int) -> void:
	eq[k]["node"].celebrate(true)
	Sfx.play("heal")
	for i in 3:
		fx.ring(_ph(i), Color("9df0a8"), 110, 10, 0.5)
		fx.feathers(_ph(i) + Vector2(0, -60), Color("ffb0d8"), n / 3.0, 200, 12, 1.2, "folha")
		fx.sparkles(_ph(i), Color("c8ffd0"), n / 3.0, 70, 1.0)


func _canta(k: int, n: int) -> void:
	eq[k]["node"].celebrate(true)
	Sfx.play("chime", 0.8)
	Sfx.play("chime", 1.0, -4.0)
	for i in 3:
		fx.text(_ph(i) + Vector2(randf_range(-20, 20), -60 * S), "♪" if i % 2 == 0 else "♫", Color("ffb8e0"), 46, 1.3, Vector2(randf_range(-20, 20), -90), 1.0)
		fx.ring(_ph(i), Color("ff9ad4"), 110, 10, 0.5)
		fx.sparkles(_ph(i), Color("ffd0ec"), n / 2.0, 80, 1.0)


func _solta_teias(n: int, k: int) -> void:
	var casas: Array = board._casas_cipo()
	casas.shuffle()
	var q := 0
	for c in casas.slice(0, n):
		var p = board.grid[c.x][c.y]
		p.set_ice(0)
		board._cipo_fx(p)
		q += 1
	eq[k]["feito"] += 4.0 * q


func _solta_pedras() -> void:
	for x in board.W:
		for y in board.H:
			var p = board.grid[x][y]
			if p != null and p.kind == Board.PEDRA:
				p.set_ice(0)
				p.set_kind(board._sorteia(board.kinds))
				fx.sparkles(board.wpos(Vector2i(x, y)), Color("ffe0b0"), 6, 40)


## Duas peças especiais de heróis diferentes trocadas entre si: os dois atacam juntos.
func _dupla(ka: int, kb: int, _pos: Vector2) -> void:
	if ka > 2 or kb > 2 or ka == kb or ended:
		return
	var a: Dictionary = eq[ka]
	var b: Dictionary = eq[kb]
	var par := Guilda.par(a["id"], b["id"])
	var lac := Guilda.laco(a["id"], b["id"])
	var novo: bool = not Guilda.e()["vistos"].has("dupla_" + par)
	Guilda.e()["vistos"]["dupla_" + par] = 1
	var v: float = 30.0 * (a["f"] + b["f"]) * (1.0 + 0.12 * lac)
	for h in [a, b]:
		if Guilda.talento(h["id"], "Parceria"):
			v *= 1.25
	in_flight += 1
	Sfx.play("drum", 1.2)
	clarao(Color(1, 0.95, 0.8), 0.25)
	fx.text(Vector2(450, board.position.y - 150.0), "Golpe em dupla!", Color("ffe08a"), 52, 1.5, Vector2(0, -12), 1.3, 0.0, Color(1, 0.7, 0.2, 0.4))
	fx.text(Vector2(450, board.position.y - 98.0), "%s e %s" % [Guilda.HEROIS[a["id"]]["nome"], Guilda.HEROIS[b["id"]]["nome"]] + ("  ·  dupla nova!" if novo else ""), Color("fff0d0"), 28, 1.5, Vector2(0, -12), 0.8)
	for h in [a, b]:
		h["node"].attack_reach = maxf(50.0, (ini[maxi(0, _alvo())]["pos"].x - h["pos"].x) / S - 100.0)
		h["node"].play_attack()
	await _espera(0.42)
	var al := _alvo()
	if al >= 0:
		for h in [a, b]:
			fx.lance(_pi(al), _pi(al) + Vector2(-160, randf_range(-90, 90)) * S, _pi(al) + Vector2(160, randf_range(-90, 90)) * S, Guilda.HEROIS[h["id"]]["cor"].lightened(0.3), 46, 0.36)
			h["feito"] += v * 0.5
		_dano(al, v, -1, "dupla")
	in_flight -= 1


# ---------------- toque no inimigo e tela ----------------

func _toca_inimigo(i: int) -> void:
	if ended or not pronto or ini[i]["dead"]:
		return
	if i != _alvo():
		alvo = i
		Sfx.play("click")
		_mostra_planos()
		return
	if board.busy or board.locked:
		return
	var p: Dictionary = Guilda.PERIGO[_plano(i)[0]]
	Guide.open(self, [{"title": str(p["nome"]), "art": _arte(str(p["art"])), "text": "%s\n\nO que fazer: %s" % [p["diz"], p["resp"]]}])


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and ini.size() > 1 and not ended:
		var p: Vector2 = ev.position
		if p.y < board.position.y and p.y > Lay.top() + 200:
			for i in _vivos():
				if absf(p.x - ini[i]["pos"].x) < 62.0 * S and i != _alvo():
					_toca_inimigo(i)
					return


func _atualiza() -> void:
	hp_bar.set_value(hp)
	esc_lbl.text = str(int(round(escudo)))
	obj_lbl.text = ("%d/%d " % [obj, int(d["obj_n"])] if obj_ok < 3 else "") + "●".repeat(obj_ok) + "○".repeat(3 - obj_ok)
	prov_lbl.text = "%d/%d" % [prov, Guilda.prov_n()]
	var b := []
	if hino > 0:
		b.append("Hino %d" % hino)
	if forja > 0:
		b.append("Afiado %d" % forja)
	if calmo > 0:
		b.append("Jardim %d" % calmo)
	buff_lbl.text = "  ".join(b)
	for h in eq:
		var bt = h["btn"]
		bt.meter = h["meter"]
		bt.veneno = h["veneno"]
		bt.ferido = h["ferido"]
		bt.travado = h["travado"]
		bt.provoca = provoca if h["k"] == _tank() else 0


func _process(delta: float) -> void:
	t += delta
	if _seta and _seta.visible:
		_seta.position.y += sin(t * 5.0) * 0.5
	if ended or not pronto or board.busy or board.locked:
		return
	if _fila >= 0:
		var k := _fila
		_fila = -1
		if eq[k]["btn"].pronto():
			_poder(k)
			return
	if GameData.autotest:
		_robo_t += delta
		if _robo_t > 0.2:
			_robo_t = 0.0
			_robo()


## Robô de teste: joga como alguém atento, sem ser perfeito.
func _robo() -> void:
	var sem: bool = GameData.args.has("sempoder")
	var perto := _vivos().any(func(i): return int(ini[i]["cd"]) <= 1 and str(_plano(i)[0]) in ["bote", "mira", "rugido"])
	for k in eq.size():
		var h: Dictionary = eq[k]
		if sem or not h["btn"].pronto():
			continue
		var usa: bool = h["meter"] >= 1.99
		match str(h["papel"]):
			"tank": usa = usa and perto or perto and escudo < 30.0
			"suporte": usa = usa and hp < hp_max * 0.75 or hp < hp_max * 0.45 or (h["id"] == "teo" and h["meter"] >= 1.99)
			"dps": usa = usa or ini[_alvo()]["couro"] or board.presas() > 8
		if usa:
			_poder(k)
			return
	board.auto_move()


# ---------------- pausa e fim ----------------

func toggle_pause() -> void:
	if pausa:
		pausa.queue_free()
		pausa = null
		get_tree().paused = false
		return
	if ended:
		return
	get_tree().paused = true
	pausa = CanvasLayer.new()
	pausa.layer = 40
	pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pausa)
	var r := Control.new()
	r.theme = UiKit.get_theme()
	pausa.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(r, 0.66)
	var w := UiKit.window("Pausa", 720, "wood", 40)
	UiKit.center_in(r, w).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(w)
	v.add_theme_constant_override("separation", 14)
	for i in eq.size():
		var h: Dictionary = Guilda.HEROIS[eq[i]["id"]]
		var l := UiKit.hbox(12, false)
		v.add_child(l)
		l.add_child(Art.rect("pg_" + str(eq[i]["id"]), Vector2(74, 74)))
		l.add_child(UiKit.wrap(UiKit.ink("%s: %s\n%s: %s" % [h["p1"][0], h["p1"][1], h["p2"][0], h["p2"][1]], 17, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT), 570.0))
	var b := UiKit.button("Continuar", Vector2(420, 74), true, 28)
	b.pressed.connect(toggle_pause)
	var s := UiKit.button("Recuar para a sede", Vector2(420, 66), false, 22)
	s.pressed.connect(func():
		toggle_pause()
		ended = true
		main.goto_guilda())
	var bs := [b, s]
	if OS.has_feature("dev") or GameData.args.has("dev"):
		var x := UiKit.button("DEV: vencer agora", Vector2(420, 62), false, 20)
		x.pressed.connect(func():
			toggle_pause()
			obj_ok = 3
			for i in _vivos():
				_dano(i, 99999.0, 1, "poder")
			_acabou())
		bs.append(x)
	for q in bs:
		q.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(q)
	UiKit.keys(w, {KEY_ESCAPE: b})
	UiKit.pop_in(w)


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and not ev.is_echo() and ev.keycode == KEY_ESCAPE and pausa == null:
		get_viewport().set_input_as_handled()
		toggle_pause()


func destaque() -> int:
	var m := 0
	for i in eq.size():
		if eq[i]["feito"] > eq[m]["feito"]:
			m = i
	return m


func _estrelas() -> Array:
	return [true, not usou_poder, obj_ok >= 3 if missao != "urso" else hp >= hp_max * 0.5]


func _venceu() -> void:
	ended = true
	board.locked = true
	if GameData.autotest:
		print("GUILDA %s vitoria jogadas=%d hp=%d%% obj=%d prov=%s feito=%s nivel=%s" % [missao, jogadas, int(100 * hp / hp_max), obj_ok, str(prov_d.get("pao")), str(eq.map(func(h): return [h["id"], int(h["feito"])])), str(eq.map(func(h): return Guilda.nivel(h["id"])))])
		get_tree().quit()
		return
	await _espera(0.6)
	fx.text(Vector2(450, board.position.y + 250), "VITÓRIA!", UiKit.GOLD, 84, 1.8, Vector2(0, -12), 1.6, -0.03, Color(1, 0.75, 0.2, 0.45))
	Sfx.play("fanfare")
	edge.pulse(Color(1, 0.85, 0.4), 0.4, 0.2)
	for h in eq:
		h["node"].celebrate(true)
	var r: float = board.finale_blast(4)
	await _espera(minf(r, 2.6) + 0.5)
	var est := _estrelas()
	var ids := eq.map(func(h): return h["id"])
	var quem: String = eq[destaque()]["id"]
	var res := Guilda.vence(missao, est)
	main.goto_guilda({"fim": {"missao": missao, "equipe": ids, "destaque": quem, "est": est, "res": res, "sem_poder": not usou_poder, "obj": obj_ok}})


func _perdeu() -> void:
	ended = true
	board.locked = true
	if GameData.autotest:
		print("GUILDA %s DERROTA jogadas=%d resta=%s obj=%d" % [missao, jogadas, str(ini.map(func(m): return int(100 * m["hp_cur"] / m["hp"]))), obj_ok])
		get_tree().quit()
		return
	Sfx.play("lose")
	for h in eq:
		h["node"].mood = -1.0
	create_tween().tween_property(escurece, "color:a", 0.45, 0.5)
	await _espera(0.9)
	var l := CanvasLayer.new()
	l.layer = 20
	add_child(l)
	var r := Control.new()
	r.theme = UiKit.get_theme()
	l.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(r, 0.6)
	var w := UiKit.window("Quase!", 740, "danger", 44)
	UiKit.center_in(r, w).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(w)
	v.add_theme_constant_override("separation", 16)
	v.add_child(UiKit.wrap(UiKit.ink("Os três se esconderam ali perto. Ninguém se feriu de verdade.", 23), 640.0))
	var i := _alvo()
	if i >= 0:
		var pg: Array = d["perigos"]
		v.add_child(UiKit.wrap(UiKit.ink("Dica: " + str(Guilda.PERIGO[pg[jogadas % pg.size()]]["resp"]), 20, UiKit.INK_SOFT), 640.0))
	var b := UiKit.button("Tentar de novo", Vector2(440, 76), true, 28)
	b.pressed.connect(func(): main.goto_guilda_luta(missao))
	var s := UiKit.button("Voltar para casa", Vector2(440, 66), false, 22)
	s.pressed.connect(func():
		Guilda.volta_sem(missao)
		main.goto_guilda())
	for q in [b, s]:
		q.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(q)
	UiKit.pop_in(w)
