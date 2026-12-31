extends Node2D
## Luta da guilda: três heróis, cada um com a própria peça e dois poderes (1 e 2 círculos), contra os perigos
## da missão. A quarta peça é o objetivo do lugar; a quinta enche a mochila (3 itens feitos em casa).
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
const PAO := 9.0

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
var moch: Array = []          # itens levados: até 3
var gastos: Array = []        # índices já usados
var usos := 0                 # quantas vezes dá para abrir a mochila agora
var _fila_item := -1
var slots: Array = []
var pilulas: HBoxContainer
var _pil := ""
var usou_poder := false
var jogadas := 0
var ended := false
var pronto := false
var in_flight := 0
var _fila := -1
var _robo_t := 0.0
var _seta: Node2D
var aura: Node2D
var t := 0.0
# aprimoramentos e descobertas em uso
var fogo := 0                 # grupo em chamas: jogadas que faltam
var fogo_v := 0.0
var regen := 0                # cura por jogada
var regen_v := 0.0
var guarda := 0               # impede o próximo mal
var fumaca := false           # o próximo golpe vem mais fraco
var calor := 0                # Martelo Quente: % de dano a mais
var hino_v := 0.4
var estufa := false
var sem_usar := 0             # jogadas seguidas sem poder (Kaia)
var conta := {}               # contadores por aprimoramento
var fez := {}                 # o que só vale uma vez por luta
var usos_item := {}           # espaço da mochila -> usos feitos (óleo do Dorn vale 2)
var ficha: CanvasLayer        # detalhes ao segurar
var _hold := -1.0
var _hold_q := []
# prévia: um herói contra o alvo de palha, sem tabuleiro nem interface
var demo := ""
var demo_q := ""

var hp_bar
var esc_lbl: Label
var esc_icon: Control
var obj_lbl: Label
var obj_ic: Control
var prov_lbl: Label
var prov_ic: Control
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
		viagem = {"equipe": ["kaia", "toras", "mirela"], "casa": [], "moch": []}
	moch = viagem.get("moch", []).duplicate()


## Prévia de um aprimoramento ("3a", "6b"...) ou dos poderes ("").
func setup_demo(id: String, q := "") -> void:
	demo = id
	demo_q = q
	missao = "celeiro"
	d = Guilda.MISSOES["celeiro"].duplicate(true)
	d["regiao"] = 1
	d["inimigos"] = [{"nome": "Alvo", "look": "brutamontes", "big": 1.0, "hp": 9999999, "seq": [["golpe", 99, 0]]}]
	var papel: String = Guilda.HEROIS[id]["papel"]
	viagem = {"equipe": [id] + ["kaia", "toras", "mirela"].filter(func(x): return x != id and Guilda.HEROIS[x]["papel"] != papel), "moch": []}


func _tal(k: int, q: String) -> bool:
	if demo != "":
		return eq[k]["id"] == demo and demo_q == q
	return Guilda.tal(eq[k]["id"], q)


func _sabe(k: int, i: int) -> bool:
	return demo == "" and Guilda.sabe(eq[k]["id"], i)


## Posição na equipe (-1 = não veio).
func _quem(id: String) -> int:
	for i in eq.size():
		if eq[i]["id"] == id:
			return i
	return -1


func _uma(q: String) -> bool:
	if fez.has(q):
		return false
	fez[q] = 1
	return true


func _ready() -> void:
	var ids: Array = viagem["equipe"].duplicate()
	var ord := {"suporte": 0, "dps": 1, "tank": 2}
	ids.sort_custom(func(a, b): return ord[Guilda.HEROIS[a]["papel"]] < ord[Guilda.HEROIS[b]["papel"]])
	GameData.pecas_guilda = ids.map(func(x): return int(Guilda.HEROIS[x]["peca"])) + [int(d["peca"]), 9]
	GameData.cores_guilda = ids.map(func(x): return Guilda.HEROIS[x]["cor"]) + [d["cor"], Color("ffd23f")]
	world = Node2D.new()
	add_child(world)
	var cel := 860.0 / 8.0
	var larg := cel * 8.0
	var by := Lay.h() - Lay.bottom() - BARRA - cel * 7.0 - 18.0
	chao = by - 42.0
	S = clampf((chao - Lay.top() - 264.0) / 300.0, 0.85, 1.5)
	bg = Bg.new()
	bg.fit(chao, Vector2(450, by + 300))
	world.add_child(bg)
	bg.setup(int(d["regiao"]))
	if missao in ["ninho", "cristal", "mina"]:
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
	if demo != "":
		ui.visible = false
		board.visible = false
		pronto = true
		return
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
		a.look = Guilda.look(id) if demo == "" or not demo_q.begins_with("3") or id != demo else id + ("_a" if demo_q == "3a" else "_b")
		a.scale = Vector2(-S, S)
		a.position = Vector2(x + 90.0 * S * i, chao + [-34.0, 6.0, -20.0][i] * S)
		eq.append({"id": id, "papel": h["papel"], "node": a, "pos": a.position, "meter": 0.0, "sono": 0, "veneno": 0, "ferido": 0, "travado": 0, "feito": 0.0, "k": i, "f": Guilda.forca(id)})
		hp_max += float(VIDA[h["papel"]]) * (1.0 + 0.07 * (Guilda.nivel(id) - 1))
	if Guilda.sala("aloj") >= 8:
		hp_max *= 1.1
	if demo == "":
		if "pim" in ids and Guilda.sabe("pim", 0) and "sopa" in moch:
			eq[ids.find("pim")]["meter"] = 1.0
		if "toras" in ids and Guilda.sabe("toras", 0):
			escudo = 25.0
		if "toras" in ids and Guilda.sabe("toras", 4):
			provoca = 1
	hp_max = roundf(hp_max)
	hp = hp_max
	# quem está mais embaixo fica na frente
	var fila := eq.duplicate()
	fila.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	aura = GUi.Aura.new()
	aura.estado = _estado_aura
	world.add_child(aura)
	for h in fila:
		world.add_child(h["node"])
	var fr := GUi.Aura.new()
	fr.estado = _estado_aura
	fr.frente = true
	world.add_child(fr)


func _estado_aura() -> Dictionary:
	return {"hino": hino, "forja": forja, "calmo": calmo, "provoca": provoca, "escudo": escudo / (hp_max * 0.35), "pes": eq.map(func(h): return h["node"].position), "s": S, "tank": _tank()}


func _monta_inimigos() -> void:
	var n: int = d["inimigos"].size()
	var dif := 1.0 + 0.06 * mini(10, int(Guilda.feita(missao)["v"]))
	for i in n:
		var m: Dictionary = d["inimigos"][i]
		var a = Actor.new()
		a.look = str(m["look"])
		a.big = 1.0
		var g: float = float(m["big"]) * S
		a.scale = Vector2(g, g)
		var px := 900.0 - 46.0 - 104.0 * S if n == 1 else 900.0 - 60.0 - 62.0 * S - (0.0 if i == 1 else 128.0 * S)
		a.position = Vector2(px, chao - 6.0 + (0.0 if n == 1 or i == 0 else -30.0 * S))
		if missao in ["ninho", "cristal", "mina"]:
			a.modulate = Color(1.3, 1.24, 1.3)
		a.attack_reach = maxf(60.0, (a.position.x - eq[2]["pos"].x) / g - 48.0)
		world.add_child(a)
		world.move_child(a, aura.get_index())
		var v := roundf(float(m["hp"]) * dif)
		var u := _placa(i, n)
		ini.append({"nome": m["nome"], "look": m["look"], "node": a, "pos": a.position, "g": g, "hp": v, "hp_cur": v, "seq": m["seq"], "i": 0, "cd": int(m["seq"][0][1]), "couro": false, "mira": -1, "queima": 0, "queima_v": 0.0, "pavio": 0, "pavio_v": 0.0, "rebite": 0, "dead": false, "dif": 1.0 + 0.04 * mini(10, int(Guilda.feita(missao)["v"]))}.merged(u))
		u["bar"].max_v = v
		u["bar"].set_value(v, true)
		# o aviso do golpe, em cima da cabeça
		var bl := GUi.Balao.new()
		bl.z_index = 6
		bl.visible = false
		world.add_child(bl)
		ini[i]["balao"] = bl
	if n > 1:
		_seta = Node2D.new()
		world.add_child(_seta)
		world.move_child(_seta, 1)
		_seta.draw.connect(func():
			for q in 2:
				var pts := PackedVector2Array()
				for w in 41:
					var a := TAU * w / 40.0
					pts.append(Vector2(cos(a) * (82.0 - 14.0 * q), sin(a) * (25.0 - 5.0 * q)) * S)
				_seta.draw_polyline(pts, Color("ffd84a") if q == 0 else Color(1, 0.95, 0.6, 0.6), 8.0 - 4.0 * q, true)
			for q in 4:
				var a := t * 1.6 + q * TAU / 4.0
				var c := Vector2(cos(a) * 100.0, sin(a) * 31.0) * S
				var u := Vector2(-cos(a), -sin(a) * 0.4).normalized()
				_seta.draw_colored_polygon(PackedVector2Array([c + u * 22.0, c + u.orthogonal() * 13.0, c - u.orthogonal() * 13.0]), Color("ffd84a")))


func _placa(i: int, n: int) -> Dictionary:
	var meia := n > 1
	var larg := 434.0 if meia else 876.0
	var p := Hud.plate(Vector2(12 + i * 442, Lay.top() + 106), larg)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.name = "Inimigo%d" % i
	p.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_hold = 0.0
				_hold_q = ["inimigo", i]
			elif _hold >= 0.0:
				_hold = -1.0
				_toca_inimigo(i))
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
	obj_ic = Art.rect("pg_" + str(d["pg"]), Vector2(56, 56))
	l.add_child(obj_ic)
	obj_lbl = UiKit.label("", 22, Color("fff0d0"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
	l.add_child(obj_lbl)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(10, 0)
	l.add_child(sp)
	prov_ic = Art.rect("pg_provisao", Vector2(56, 56))
	l.add_child(prov_ic)
	prov_lbl = UiKit.label("", 22, Color("ffe58a"), 6, HORIZONTAL_ALIGNMENT_LEFT, true)
	prov_lbl.custom_minimum_size = Vector2(62, 0)
	l.add_child(prov_lbl)
	for i in 3:
		var e := GUi.Espaco.new()
		e.item = str(moch[i]) if i < moch.size() else ""
		e.custom_minimum_size = Vector2(74, 74)
		e.name = "Mochila%d" % i
		e.tocou.connect(_toca_item.bind(i))
		l.add_child(e)
		slots.append(e)
	pilulas = UiKit.hbox(8, false)
	pilulas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pilulas)
	var pb := UiKit.button("II", Vector2(84, 62), false, 26)
	pb.position = Vector2(804, y + 18)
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
		b.visual = Guilda.look(eq[i]["id"])
		b.name = "Heroi%d" % i
		b.position = Vector2(12 + i * 294, bar_y + 60)
		b.size = Vector2(288, 178)
		b.tocou.connect(_toca_heroi.bind(i))
		b.segurou.connect(_ficha.bind("heroi", i))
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
	if not is_inside_tree() or demo != "":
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
			await _guia([{"title": str(d["obj"]), "art": _arte("pg_" + str(d["pg"])), "text": str(d["obj_diz"])}])
		return
	vis["luta"] = 1
	vis["m_" + missao] = 1
	Guilda.salva()
	await _guia([{"title": "Cada herói tem a sua peça", "art": _linha_pecas([0, 1, 2]), "text": "O DPS causa dano. O Tank ergue escudo. O Suporte cura.\n\nA peça também enche os poderes 1 e 2 do dono, no cartão dele."}])
	await _aula_ficha()
	var kd := _acha("dps")
	var m: Array = board.arma_linha(kd)
	if not m.is_empty():
		board.so_troca = m
		board.locked = false
		var a: Vector2 = board.to_global(board.cpos(m[0]))
		var c: Vector2 = board.to_global(board.cpos(m[1]))
		var meia: Vector2 = Vector2.ONE * float(board.cell) * 0.5
		var area := Rect2(a - meia, meia * 2.0).merge(Rect2(c - meia, meia * 2.0))
		await Foco.passo(self, {"txt": tr("Junte três peças de %s para atacar!") % tr(Guilda.HEROIS[eq[kd]["id"]]["nome"]), "alvo": func() -> Rect2: return area, "arrasta": [a, c], "folga": 6.0, "feito": func() -> bool: return board.so_troca.is_empty()})
		board.so_troca = []


## Segurar no cartão (ou no próprio herói) mostra o que ele faz.
func _aula_ficha() -> void:
	if Guilda.vistos("ficha"):
		return
	Guilda.e()["vistos"]["ficha"] = 1
	var kd := _acha("dps")
	await Foco.passo(self, {"txt": tr("Segure o dedo no cartão de %s para ler os poderes. Vale para qualquer herói e para o inimigo.") % eq_nome(kd), "alvo": func() -> Rect2: return eq[kd]["btn"].get_global_rect(), "feito": func() -> bool: return ficha != null})
	while ficha != null and is_inside_tree():
		await get_tree().process_frame


func eq_nome(k: int) -> String:
	return str(Guilda.HEROIS[eq[k]["id"]]["nome"])


## Depois da primeira jogada: as duas peças que não são de herói; depois, os poderes.
func _aulas_da_vez() -> void:
	if GameData.args.has("shots") or GameData.autotest or GameData.args.has("qa") or ended:
		return
	var vis: Dictionary = Guilda.e()["vistos"]
	if jogadas == 1 and not vis.has("pecas"):
		vis["pecas"] = 1
		await _guia([
			{"title": str(d["obj"]), "art": _arte("pg_" + str(d["pg"])), "text": str(d["obj_diz"])},
			{"title": "Mochila", "art": _arte("pg_provisao"), "text": tr("A cada %d peças destas, você pode abrir a mochila e usar um item, lá em cima.\n\nCom a mochila vazia, sai um pão seco, que cura %d.") % [Guilda.prov_n(), int(PAO)]}])
	if usos > 0 and gastos.size() < moch.size() and not vis.has("mochila"):
		vis["mochila"] = 1
		var sl: Array = range(moch.size()).filter(func(q): return not q in gastos)
		var foi := [false]
		slots[sl[0]].tocou.connect(func(): foi[0] = true, CONNECT_ONE_SHOT)
		await Foco.passo(self, {"txt": tr("Mochila aberta! %s: %s Toque para usar agora, ou guarde para a hora certa.") % [tr(Guilda.MAT[moch[sl[0]]][0]), Guilda.item_diz(moch[sl[0]])], "alvo": func() -> Rect2: return slots[sl[0]].get_global_rect(), "feito": func() -> bool: return foi[0]})
		Guilda.salva()
		return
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
			await Foco.passo(self, {"txt": (tr("Poder 1 pronto! Toque em %s: %s. %s Se guardar até encher o 2, o poder é outro.") if ch == "poder1" else tr("Poder 2 pronto! Toque em %s: %s. %s")) % [tr(h["nome"]), tr(p[0]).trim_suffix("!"), tr(p[1])], "alvo": func() -> Rect2: return eq[i]["btn"].get_global_rect(), "feito": func() -> bool: return feito[0]})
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
		v.add_child(UiKit.ink("%s · %s" % [tr(Guilda.HEROIS[eq[k]["id"]]["nome"]), tr(Guilda.PAPEL[eq[k]["papel"]]["nome"])], 19, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, true))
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
	await _guia([{"title": tr("Perigo: %s") % tr(p["nome"]), "art": _arte(str(p["art"])), "text": tr("%s\n\nO que fazer: %s") % [tr(p["diz"]), tr(p["resp"])]}])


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
	if h["ferido"] > 0 or h["sono"] > 0:
		fx.dust(_ph(k), 1, 30, 18, 0.4)
		return
	var al := _alvo()
	var ant := int(conta.get(h["id"], 0))
	conta[h["id"]] = ant + int(round(casas))
	match h["papel"]:
		"dps":
			var v: float = 6.2 * f * partes
			if h["id"] == "kaia" and _sabe(k, 0) and "amolar" in moch and _uma("kaia0"):
				v *= 3.0
				fx.text(_ph(k) + Vector2(0, -120 * S), "O primeiro corte!", Color("ffd0d4"), 34, 1.4)
			if h["id"] == "pim" and _sabe(k, 3) and hino > 0:
				v *= 2.0
			fx.streak(_ph(k) + Vector2(40, 0) * S, _pi(al) if al >= 0 else _ph(k), GameData.cor_peca(k).lightened(0.4), 12.0, 0.16)
			_dano(al, v, k, "peca")
			_estilo_dps(k, al, v)
		"tank":
			_escuda(2.1 * f * partes, k)
			_dano(al, 2.6 * f * partes, k, "peca")
			if _tal(k, "3a") and h["id"] == "dorn" and calor < 18 and int(conta["dorn"]) / 3 > ant / 3:
				calor += 3
				fx.sparks(_ph(k), Color("ffb03a"), 12, 420, 0.4, Vector2(0.4, -1), 0.8)
				fx.text(_ph(k) + Vector2(0, -110 * S), "+%d%%" % calor, Color("ffb45a"), 30, 0.9)
			if _tal(k, "3b") and h["id"] == "dorn" and int(conta["dorn"]) / 3 > ant / 3:
				fx.onda(eq[k]["pos"], 170.0 * S, 0.3)
				_quebra_um()
			if h["id"] == "toras" and _tal(k, "3b"):
				fx.ring(_ph(k) + Vector2(46, 0) * S, Color("c8a8ff"), 90, 8, 0.3)
			if h["id"] == "toras" and _quem("mirela") >= 0 and _sabe(_quem("mirela"), 3):
				_cura(0.7 * f * partes)
		"suporte":
			_cura(2.2 * f * partes, k)
			var grave: bool = h["id"] == "teo" and _tal(k, "3b")
			_dano(al, 1.3 * f * partes * (3.0 if grave else 1.0), k, "peca")
			if grave and al >= 0 and randf() < 0.5:
				fx.onda(_pi(al), 130.0 * S, 0.3)
			if h["id"] == "teo" and _tal(k, "3a") and int(conta["teo"]) / 10 > ant / 10:
				fx.text(_ph(k) + Vector2(0, -120 * S), "Compasso!", Color("9fd0ff"), 32, 1.2)
				for j in 3:
					if j != k:
						fx.orb(_ph(k), _ph(j), Color("9fd0ff"), 0.0, 0.3, Callable(), 0, 14.0, 80.0)
						_carrega(j, 0.15)
			if h["id"] == "mirela" and _tal(k, "3b") and int(conta["mirela"]) / 12 > ant / 12:
				_raizes(al)
	_carrega(k, CARGA * casas)
	h["node"].squash = Vector2(1.06, 0.95)
	h["node"].create_tween().tween_property(h["node"], "squash", Vector2.ONE, 0.18)


## O jeito de atacar que o aprimoramento do nível 3 muda.
func _estilo_dps(k: int, al: int, v: float) -> void:
	if al < 0 or ini[al]["dead"]:
		return
	var id: String = eq[k]["id"]
	if id == "kaia" and _tal(k, "3a"):
		get_tree().create_timer(0.11).timeout.connect(func():
			if ini[al]["dead"] or ended:
				return
			var p := _pi(al)
			var dd := Vector2.from_angle(randf_range(0.5, 1.1)) * 120.0 * S
			fx.lance(p, p - dd, p + dd, Color("8fd0ff"), 26, 0.22)
			_dano(al, v * 0.35, k, "peca"))
	elif id == "kaia" and _tal(k, "3b"):
		ini[al]["queima"] = 3
		ini[al]["queima_v"] = minf(float(ini[al]["queima_v"]) + v * 0.12, 9.0 * eq[k]["f"])
		for q in 3:
			fx.solta("chama%d" % (1 + q), _pi(al) + Vector2(randf_range(-40, 40), 30) * S, Vector2(randf_range(-30, 30), -120), 0.5, 34.0 * S, Color("ff9a3a"), {"t1": 0.2, "some": 0.6})
	elif id == "pim" and _tal(k, "3a"):
		var vs := _vivos()
		var j: int = vs[(vs.find(al) + 1) % vs.size()]
		fx.orb(_pi(al), _pi(j) + Vector2(0, -50 if j == al else 0) * S, Color("6ad0ff"), 0.0, 0.16, func(): _dano(j, v * 0.4, k, "peca"), 0, 13.0, 60.0)
		fx.sparks(_pi(al), Color("6ad0ff"), 5, 420, 0.3)
	elif id == "pim" and _tal(k, "3b"):
		ini[al]["pavio_v"] = float(ini[al]["pavio_v"]) + v * 0.45
		if int(ini[al]["pavio"]) <= 0:
			ini[al]["pavio"] = 3
		fx.sparks(_pi(al) + Vector2(20, -60) * S, Color("ffd84a"), 5, 260, 0.35)


func _raizes(al: int) -> void:
	if al < 0:
		return
	ini[al]["cd"] += 1
	Sfx.play("whoosh", 0.6, -6.0)
	for q in 6:
		var x: float = ini[al]["pos"].x + (q - 2.5) * 34.0 * S
		fx.lance(Vector2(x, chao - 40 * S), Vector2(x - 20, chao + 10), Vector2(x + randf_range(-30, 30), chao - 120 * S), Color("9a6a3a"), 22, 0.7)
	fx.text(_pi(al) + Vector2(0, -100 * S), "Preso! +1", Color("c8e89a"), 30, 1.2)
	_mostra_planos()


## Quebra uma teia, pedra ou gelo do tabuleiro.
func _quebra_um() -> void:
	if board.presas() > 0:
		_solta_teias(1, -1)
	else:
		_solta_pedras(1)


func _carrega(k: int, v: float) -> void:
	var antes: float = eq[k]["meter"]
	eq[k]["meter"] = minf(2.0, antes + v)
	for q: float in [1.0, 2.0]:
		if antes < q - 0.005 and eq[k]["meter"] >= q - 0.005:
			eq[k]["meter"] = maxf(eq[k]["meter"], q)
			var h: Dictionary = Guilda.HEROIS[eq[k]["id"]]
			eq[k]["btn"].pulo = 1.0
			fx.text(_pc(eq[k]["btn"]) + Vector2(0, -112), tr(h["p1"][0] if q < 1.5 else h["p2"][0]).trim_suffix("!") + "!", h["cor"].lightened(0.45), 26, 1.3, Vector2(0, -50), 1.0)
			fx.ring(_pc(eq[k]["btn"]) + Vector2(-67 if q < 1.5 else 67, 40), Color("ffe08a"), 120, 12, 0.5)
			fx.sparkles(_pc(eq[k]["btn"]) + Vector2(-67 if q < 1.5 else 67, 40), Color("ffe08a"), 14, 70, 0.8)
			Sfx.play("chime", 0.9 + 0.2 * q, -3.0)
	eq[k]["btn"].meter = eq[k]["meter"]


func _alvo() -> int:
	if alvo < ini.size() and not ini[alvo]["dead"]:
		return alvo
	var v := _vivos()
	return v[0] if not v.is_empty() else -1


func _cura(v: float, k := -1) -> void:
	if k >= 0 and eq[k]["id"] == "mirela" and _tal(k, "3a"):
		var sobra := v - (hp_max - hp)
		fx.sparkles(_ph(k), Color("ffd84a"), 3, 60, 0.7)
		if sobra > 0.5:
			_escuda(sobra * 0.6)
	var real := minf(v, hp_max - hp)
	hp += real
	if k >= 0:
		eq[k]["feito"] += real * 1.1
	if real > 0.05:
		_num("cura", _pc(hp_bar) + Vector2(-120, -44), real, Color("8dff9a"), 30)
	hp_bar.set_value(hp)


func _escuda(v: float, k := -1) -> void:
	if k >= 0:
		if eq[k]["id"] == "toras" and _tal(k, "3b"):
			v *= 1.3
		if _quem("toras") >= 0 and _quem("dorn") >= 0 and _sabe(_quem("toras"), 3):
			v *= 1.2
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
		v *= 1.0 + hino_v
	if forja > 0:
		v *= 1.0 + forja_v
	v *= 1.0 + calor * 0.01
	if m["rebite"] > 0:
		v *= 1.25
	if estufa and calmo > 0:
		v *= 1.2
	if demo == "" and Guilda.sala("salao") >= 9:
		v *= 1.1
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
		fx.text(_pi(i) + Vector2(0, -80 * S), str(int(round(v))) + "!", Color("ff8ada") if hino > 0 else (Color("ffa03a") if forja > 0 else Color("ffd84a")), 88 if hino > 0 or forja > 0 else 72, 1.4, Vector2(0, -60), 1.3, randf_range(-0.08, 0.08), Color(1, 0.6, 0.3, 0.4))
		para(0.06)
		treme(0.35, Vector2(1, -0.2))
		Sfx.play("bighit", 1.0, -2.0)
	else:
		_num("d%d" % i, _pi(i) + Vector2(0, -70 * S), v, Color("ff9adf") if hino > 0 else (Color("ffb45a") if forja > 0 else Color("fff1d6")), 44 if hino > 0 or forja > 0 else 32)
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
	m["balao"].visible = false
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
	# o que corre sozinho: brasas no inimigo, pavio, cura que continua
	for i in _vivos():
		var mm: Dictionary = ini[i]
		if mm["queima"] > 0:
			mm["queima"] -= 1
			for q in 4:
				fx.solta("chama%d" % (1 + q), _pi(i) + Vector2(randf_range(-40, 40), 30) * S, Vector2(0, -130), 0.55, 40.0 * S, Color("ff8a2e"), {"t1": 0.2, "some": 0.6})
			_dano(i, float(mm["queima_v"]), _quem("kaia"))
			if mm["queima"] <= 0:
				mm["queima_v"] = 0.0
		if mm["pavio"] > 0:
			mm["pavio"] -= 1
			if mm["pavio"] <= 0 and not mm["dead"]:
				Sfx.play("bomb", 1.4, -4.0)
				_explode(_pi(i), 0.8)
				_dano(i, float(mm["pavio_v"]), _quem("pim"), "poder")
				mm["pavio_v"] = 0.0
			elif not mm["dead"]:
				fx.text(_pi(i) + Vector2(30, -70) * S, str(mm["pavio"]), Color("ffd84a"), 40, 0.8)
		mm["rebite"] = maxi(0, int(mm["rebite"]) - 1)
	if regen > 0:
		regen -= 1
		_cura(regen_v)
		for q in 3:
			fx.solta("orbe", _ph(q) + Vector2(randf_range(-30, 30), -80) * S, Vector2(0, 90), 0.6, 18.0 * S, Color("9fe8ff"))
	if _acabou():
		return
	sem_usar += 1
	if fogo > 0:
		fogo -= 1
		_fere(fogo_v, Color("ffa04a"))
		for q in 3:
			fx.solta("chama%d" % (1 + q), _ph(q) + Vector2(0, 40) * S, Vector2(0, -120), 0.5, 44.0 * S, Color("ff8a2e"), {"t1": 0.2, "some": 0.6})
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
		h["sono"] = maxi(0, h["sono"] - 1)
	_atualiza()
	if hp <= 0.0:
		_perdeu()
		return
	for i in _vivos():
		var m: Dictionary = ini[i]
		m["cd"] -= 1
		if m["cd"] <= 0:
			_baloes(0.0)
			await _age(i)
			_baloes(1.0)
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
	if calmo <= 0:
		estufa = false
	_mostra_planos()
	# o que pede preparo é avisado antes; o resto se explica quando acontece
	for i in _vivos():
		if str(_plano(i)[0]) in ["bote", "mira", "rugido", "dreno"]:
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
	_salva_vidas()


## O que só acende quando a saúde aperta.
func _salva_vidas() -> void:
	var tk := _quem("toras")
	if hp <= 0.0 and tk >= 0 and _tal(tk, "9b") and _uma("ultimo"):
		hp = 1.0
		_escuda(40.0 * eq[tk]["f"], tk)
		_redoma(tk, 260.0)
		for q in [-1, 1]:
			for w in 4:
				fx.lance(_ph(tk), _ph(tk) + Vector2(20 * q, 0) * S, _ph(tk) + Vector2(q * (90 + 26 * w), -120 + 34 * w) * S, Color("fff0b0"), 30, 0.9)
		fx.text(_ph(tk) + Vector2(0, -160 * S), "Ainda de pé!", Color("fff0b0"), 46, 1.7)
	var mk := _quem("mirela")
	if hp > 0.0 and hp < hp_max * 0.3 and mk >= 0 and _tal(mk, "9b") and _uma("semente"):
		_floresce(mk, 24)
		_cura(44.0 * eq[mk]["f"], mk)
		fx.text(_ph(mk) + Vector2(0, -150 * S), "Teimosa!", Color("c8ffb0"), 44, 1.6)
	var kk := _quem("kaia")
	if hp > 0.0 and hp < hp_max * 0.4 and kk >= 0 and _sabe(kk, 3) and _uma("pavio"):
		fx.text(_ph(kk) + Vector2(0, -150 * S), "Obrigada, Pim!", Color("ffd0d4"), 36, 1.6)
		for i in _vivos():
			_explode(_pi(i), 0.9)
			_dano(i, 45.0 * eq[kk]["f"], kk, "poder")
	hp_bar.set_value(hp)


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
		await _provisao()


func _objetivo() -> void:
	var c := Vector2(450, board.position.y - 130.0)
	Sfx.play("fanfare", 1.2, -5.0)
	fx.ring(_pc(obj_ic), Color("fff0c0"), 130, 12, 0.5)
	var tit := tr(str(d["obj_ok"])) % obj_ok
	match missao:
		"celeiro":
			fx.text(c, tit, Color("ffffff"), 40, 1.5, Vector2(0, -12), 1.1)
			for q in 3:
				fx.sparkles(_ph(q), Color("ffffff"), 12, 70, 0.9)
			_cura(hp_max * 0.16)
			await _espera(0.4)
		"ponte":
			fx.text(c, tit, Color("ffe0b0"), 40, 1.5, Vector2(0, -12), 1.1)
			for i in _vivos():
				var sp := Sprite2D.new()
				sp.texture = Art.tex("pg_tabua")
				sp.scale = Vector2.ONE * 0.8 * S
				sp.position = _pi(i) - Vector2(0, 420)
				sp.z_index = 7
				world.add_child(sp)
				var tw := sp.create_tween().set_parallel()
				tw.tween_property(sp, "position", _pi(i) + Vector2(0, -40), 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				tw.tween_property(sp, "rotation", 1.4, 0.34)
				tw.chain().tween_callback(func():
					fx.dust(_pi(i), 8, 90, 32, 0.7)
					Sfx.play("land", 0.8)
					ini[i]["cd"] += 1
					_dano(i, 30.0 + 0.05 * float(ini[i]["hp"]), -1, "poder")
					sp.queue_free())
			await _espera(0.7)
			_mostra_planos()
		"farol", "mina":
			fx.text(c, tit, Color("fff0b0"), 40, 1.5, Vector2(0, -12), 1.1)
			clarao(Color(1, 0.92, 0.6), 0.5)
			_limpa(["veneno", "ferido", "travado", "sono"])
			if missao == "mina":
				_solta_teias(99, -1)
			for i in _vivos():
				fx.glow_flash(_pi(i), Color("fff0a0"), 240, 0.4)
				_dano(i, 30.0 + 0.05 * float(ini[i]["hp"]), -1, "poder")
			await _espera(0.5)
		"cristal":
			fx.text(c, tit, Color("e8c8ff"), 40, 1.5, Vector2(0, -12), 1.1)
			for q in 3:
				fx.converge(_ph(q), Color("d09aff"), 16, 170, 0.4, 7.0)
				_carrega(q, 0.5)
			await _espera(0.5)
		"cume":
			fx.text(c, tit, Color("ffd0a0"), 40, 1.5, Vector2(0, -12), 1.1)
			clarao(Color(1, 0.7, 0.4), 0.3)
			_derrete(99)
			_cura(hp_max * 0.12)
			await _espera(0.5)
		"cinzas":
			fx.text(c, tit, Color("bfe8ff"), 40, 1.5, Vector2(0, -12), 1.1)
			fogo = 0
			for i in _vivos():
				fx.jato(Vector2(450, chao - 300 * S), _pi(i), Color("7ad0ff"), 0.0, 0.3, 40.0)
				ini[i]["cd"] += 1
				_dano(i, 30.0 + 0.05 * float(ini[i]["hp"]), -1, "poder")
			await _espera(0.5)
			_mostra_planos()
		"ninho", "celas":
			var g = Actor.new()
			g.look = "nico"
			g.modulate = [Color(1, 1, 1), Color(0.86, 0.92, 1.1), Color(1.08, 0.95, 0.86)][obj_ok - 1]
			g.scale = Vector2(-S, S) * 0.92
			g.position = Vector2(-90, chao + 16)
			world.add_child(g)
			world.move_child(g, board.get_index())
			fx.text(c, tit, Color("e6d8ff"), 40, 1.5, Vector2(0, -12), 1.1)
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
			fx.text(c, tit, Color("ffe0b0"), 40, 1.5, Vector2(0, -12), 1.1)
			_escuda(30.0)
			fx.converge(_ph(2), Color("ffd8a0"), 18, 190, 0.4, 7.0)
			await _espera(0.5)
		"urso":
			fx.text(c, tit, Color("ffd890"), 38, 1.6, Vector2(0, -12), 1.1)
			for i in _vivos():
				ini[i]["cd"] += 2
				ini[i]["node"].anticipate(false)
				ini[i]["node"].celebrate(true)
				fx.sparkles(_pi(i), Color("ffcf5a"), 18, 100, 1.0)
			await _espera(0.8)
			for i in _vivos():
				ini[i]["node"].celebrate(false)
			_mostra_planos()


## A peça da mochila encheu: abre a mochila; se ela já acabou, sai um pão seco.
func _provisao() -> void:
	fx.ring(_pc(prov_ic), Color("ffe58a"), 120, 12, 0.5)
	if usos + gastos.size() < moch.size() + _extra_item():
		usos += 1
		Sfx.play("special", 1.2, -4.0)
		_atualiza()
		for q in slots.size():
			if q < moch.size() and not q in gastos:
				fx.sparkles(_pc(slots[q]), Color("ffe58a"), 12, 46, 0.8)
		fx.text(Vector2(450, _baixo_placa() + 34), "Mochila aberta: use um item!", Color("ffe58a"), 32, 1.6, Vector2(0, -10), 0.9)
		return
	Sfx.play("heal")
	_atualiza()
	for i in 3:
		fx.orb(_pc(prov_ic), _ph(i), Color("ffe58a"), 0.06 * i, 0.4, Callable(), 0, 12.0)
	await _espera(0.45)
	_cura(PAO)
	fx.text(_topo_tab() + Vector2(0, -20), tr("Pão seco: +%d") % int(PAO), Color("ffe58a"), 30, 1.3, Vector2(0, -14), 0.8)
	await _espera(0.2)


## Óleo do Dorn: cada um vale por dois usos.
func _extra_item() -> int:
	return moch.count("oleo") if _quem("dorn") >= 0 and _sabe(_quem("dorn"), 0) else 0


func _baixo_placa() -> float:
	return ini[0]["placa"].get_rect().end.y if not ini.is_empty() else Lay.top() + 220.0


func _toca_item(i: int) -> void:
	if ended or not pronto or i >= moch.size() or i in gastos:
		return
	if usos <= 0:
		Sfx.play("nope", 1.0, -8.0)
		fx.text(Vector2(450, _baixo_placa() + 34), "%s: %s" % [tr(Guilda.MAT[moch[i]][0]), Guilda.item_diz(moch[i])], Color("ffe9b8"), 26, 2.0, Vector2(0, -6), 0.5)
		fx.text(Vector2(450, _baixo_placa() + 72), tr("Junte mais %d para abrir a mochila") % (Guilda.prov_n() - prov), Color("ffd8b0"), 22, 2.0, Vector2(0, -6), 0.4)
		return
	if board.busy or board.locked:
		_fila_item = i
		return
	_usa_item(i)


func _usa_item(i: int) -> void:
	var k: String = moch[i]
	board.locked = true
	usos -= 1
	usos_item[i] = int(usos_item.get(i, 0)) + 1
	if not (k == "oleo" and _extra_item() > 0 and usos_item[i] < 2):
		gastos.append(i)
	_atualiza()
	Sfx.play("whoosh", 1.3, -4.0)
	Vibra.ev("skill")
	# o item voa da mochila até o grupo, cresce e se abre
	var c: Vector2 = eq[1]["pos"] + Vector2(10, -235) * S
	c.y = maxf(c.y, Lay.top() + 300)
	var sp := Sprite2D.new()
	sp.texture = Art.tex(str(Guilda.MAT[k][1]))
	sp.z_index = 8
	sp.position = _pc(slots[i])
	sp.scale = Vector2.ONE * 0.28
	world.add_child(sp)
	var tw := sp.create_tween().set_parallel()
	tw.tween_property(sp, "position", c, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "scale", Vector2.ONE * 0.78, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.16)
	tw.chain().tween_property(sp, "scale", Vector2.ONE * 1.05, 0.14)
	tw.parallel().tween_property(sp, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(sp.queue_free)
	await _espera(0.52)
	var cor: Color = {"sopa": Color("ffb45a"), "antidoto": Color("9bea5a"), "amolar": Color("ffb03a"), "oleo": Color("ffd25a"), "broquel": Color("9cc8ff")}[k]
	fx.glow_flash(c, cor, 210, 0.3)
	fx.ring(c, cor, 210, 16, 0.45)
	fx.sparkles(c, cor.lightened(0.4), 26, 130, 1.0)
	fx.text(c + Vector2(0, -40), tr(Guilda.MAT[k][0]) + "!", cor.lightened(0.45), 44, 1.3, Vector2(0, -40), 1.1)
	match k:
		"sopa":
			Sfx.play("heal")
			for q in 3:
				fx.orb(c, _ph(q), cor, 0.05 * q, 0.3, Callable(), 0, 14.0)
			_cura(float(Guilda.item_n("sopa")))
			if _quem("teo") >= 0 and _sabe(_quem("teo"), 0):
				for q in 3:
					_carrega(q, 0.35)
		"antidoto":
			Sfx.play("heal", 1.2)
			_limpa(["veneno", "ferido", "sono"])
			_cura(float(Guilda.item_n("antidoto")))
		"amolar":
			Sfx.play("upgrade")
			forja = 5      # a jogada que fecha agora não conta
			forja_v = Guilda.item_n("amolar") * 0.01
			for q in 3:
				fx.sparks(_ph(q) + Vector2(40, 0) * S, Color("ffc23a"), 18, 560, 0.5, Vector2(1, -0.6), 0.8)
			fx.text(_topo_tab() + Vector2(0, -20), tr("+%d%% de dano!") % Guilda.item_n("amolar"), Color("ffb45a"), 46, 1.5, Vector2(0, -14), 1.1)
		"oleo":
			Sfx.play("whoosh", 0.8)
			for x in 5:
				fx.jato(c, board.position + Vector2(90 + 170 * x, 300), Color("f2a51e"), 0.04 * x, 0.32, 26.0)
			await _espera(0.34)
			_solta_teias(99, -1)
			_solta_pedras()
			for q in _vivos():
				ini[q]["cd"] += 1
				fx.text(_pi(q) + Vector2(0, -60 * S), "Escorregou! +1", Color("ffe0a0"), 30, 1.3)
			_mostra_planos()
		"broquel":
			_redoma(1, 210.0)
			_escuda(float(Guilda.item_n("broquel")))
	_atualiza()
	await _espera(0.35)
	if ended:
		return
	if board.find_moves().is_empty():
		await board.garante_jogada()
	board.locked = false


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
		var dn := int(round(float(p[2]) * float(m["dif"])))
		m["plano"].text = (tr("%s na próxima!") % tr(g["nome"]) if cd <= 1 else tr("%s em %d jogadas" if ini.size() == 1 else "%s em %d") % [tr(g["nome"]), cd]) + ("  ·  " + tr("Couro grosso") if m["couro"] else "")
		var bl = m["balao"]
		bl.visible = true
		bl.poe(str(g["art"]), cd, dn, m["couro"])
		var alt: float = {"aranha": 118.0, "urso_caverna": 190.0, "lobo": 140.0, "morcego": 190.0, "espectro": 200.0, "guardiao_gelo": 214.0, "auroque_brasa": 176.0, "goblin_guerreiro": 160.0, "goblin_xama": 166.0, "brutamontes_fungo": 196.0}.get(m["look"], 172.0)
		bl.position = m["pos"] + Vector2(-10 if ini.size() == 1 else 4, -alt * float(m["g"]))
		bl.position.y = maxf(bl.position.y, m["placa"].get_rect().end.y + 122.0)
		bl.position.x = minf(bl.position.x, 826.0)
		m["plano"].add_theme_color_override("font_color", Color("ff8a6a") if cd <= 1 else Color("ffcfa8"))
		m["node"].anticipate(cd <= 1 and p[0] in ["bote", "golpe", "mira", "furto", "dreno", "brasa"])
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
			_seta.position = ini[a]["pos"] + Vector2(0, -4)
	for i in ini.size():
		if ini.size() > 1 and not ini[i]["dead"]:
			ini[i]["placa"].modulate = Color.WHITE if i == _alvo() else Color(0.78, 0.78, 0.82)


func _age(i: int) -> void:
	var m: Dictionary = ini[i]
	var p := _plano(i)
	var dn := float(p[2]) * float(m["dif"])
	fx.text(_pi(i) + Vector2(-10, -118 * S), tr(Guilda.PERIGO[p[0]]["nome"]) + "!", Color("ffb08a"), 38, 1.2, Vector2(0, -20), 1.1)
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
				if _pim_escapa(h):
					return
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
		"pedra":
			m["node"].play_attack()
			Sfx.play("whoosh", 0.7)
			await _espera(0.35)
			var casas: Array = board.soltas().filter(func(c): return c.y >= 2).slice(0, 3 if _pedras() < 6 else 1)
			for j in casas.size():
				var c: Vector2i = casas[j]
				fx.orb(_pi(i), board.position + board.cpos(c), Color("b8a898"), 0.06 * j, 0.32, func():
					var pc = board.grid[c.x][c.y]
					if pc != null and pc.kind <= 4 and pc.ice == 0:
						pc.special = 0
						pc.set_kind(Board.PEDRA)
						pc.set_ice(1)
						fx.dust(board.wpos(c), 4, 40, 26, 0.5)
						Sfx.play("land", 1.2, -6.0), 1, 18.0)
			await _espera(0.6)
			_golpeia(i, dn, 2)
		"gelo":
			m["node"].play_attack()
			Sfx.play("ice", 0.7)
			await _espera(0.3)
			var casas: Array = board.soltas().slice(0, 5)
			for j in casas.size():
				var c: Vector2i = casas[j]
				fx.orb(_pi(i), board.position + board.cpos(c), Color("bfeaff"), 0.04 * j, 0.34, func():
					var pc = board.grid[c.x][c.y]
					if pc != null and pc.kind <= 4 and pc.ice == 0:
						pc.set_ice(1), 1, 14.0)
			await _espera(0.62)
			_golpeia(i, dn, 2)
		"sono":
			m["node"].celebrate(true)
			Sfx.play("chime", 0.5)
			for j in 3:
				fx.onda(_pi(i), (220.0 + 110.0 * j) * S, 0.6)
			await _espera(0.5)
			_golpeia(i, dn, 2)
			if not _protegido(i):
				var c := eq.filter(func(h): return h["sono"] <= 0 and h["papel"] != "suporte")
				var h: Dictionary = (c if not c.is_empty() else eq).pick_random()
				if not _pim_escapa(h):
					h["sono"] = 4
					fx.text(_ph(h["k"]) + Vector2(0, -90 * S), "Dormiu!", Color("cfe0ff"), 30, 1.3)
			m["node"].celebrate(false)
			await _espera(0.25)
		"dreno":
			var antes := hp
			await _bate(i, dn, false)
			var chupou := maxf(0.0, antes - hp)
			if chupou > 0.5 and not m["dead"]:
				m["hp_cur"] = minf(float(m["hp"]), float(m["hp_cur"]) + chupou * 2.0)
				m["bar"].set_value(m["hp_cur"])
				for j in 5:
					fx.orb(_ph(1), _pi(i), Color("ff7a8a"), 0.04 * j, 0.32, Callable(), 0, 12.0)
				fx.text(_pi(i) + Vector2(0, -90 * S), "+%d" % int(chupou * 2.0), Color("8dff9a"), 36, 1.2)
		"brasa":
			await _bate(i, dn, false)
			if not _protegido(i):
				fogo = 4
				fogo_v = 7.0 * float(m["dif"]) * (1.0 + dn / 90.0)
				fx.text(_ph(1) + Vector2(0, -110 * S), "Pegou fogo!", Color("ffb05a"), 34, 1.3)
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
			if passou > 0.5 and not _protegido(i) and tinha < dn and not _pim_escapa(eq[k]):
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
	if guarda > 0 and calmo <= 0 and provoca <= 0:
		guarda = 0
		fx.text(_ph(_tank()) + Vector2(0, -96 * S), "Guarda alta!", Color("d8c8ff"), 30, 1.1)
		return true
	if calmo > 0 or provoca > 0:
		var k := _tank() if provoca > 0 else 0
		fx.text(_ph(k) + Vector2(0, -96 * S), "Não pegou!", Color("d0ffd8"), 28, 1.1)
		return true
	return false


## Pim: o primeiro mal da luta não pega nele.
func _pim_escapa(h: Dictionary) -> bool:
	if h["id"] == "pim" and _sabe(h["k"], 2) and _uma("pim2"):
		fx.text(_ph(h["k"]) + Vector2(0, -100 * S), "Hoje não!", Color("ffd0a0"), 32, 1.3)
		return true
	return false


func _pedras() -> int:
	return board.pedras_left()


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
		if eq[k]["id"] == "toras" and _tal(k, "9a"):
			Sfx.play("chime", 0.6)
			fx.ring(_ph(k) + Vector2(0, -120) * S, Color("ffe08a"), 150, 16, 0.6)
			fx.glow_flash(_ph(k) + Vector2(0, -120) * S, Color("ffe08a"), 170, 0.35)
			for j in 3:
				if j != k:
					_carrega(j, 0.4)
	if fumaca:
		fumaca = false
		v *= 0.6
		fx.dust(_pi(i), 8, 80, 60, 1.0, Color(0.5, 0.45, 0.55, 0.7))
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
			if h["id"] == "toras" and _tal(h["k"], "3a"):
				fx.lance(_pi(i), _ph(h["k"]), _pi(i), Color("9ae87a"), 26, 0.3)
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
		fx.text(_pc(h["btn"]) + Vector2(0, -110), tr("Travado pelo rugido") if h["travado"] > 0 else (tr("Está dormindo") if h["sono"] > 0 else tr("Junte peças de %s") % p["nome"]), Color("ffd8b0"), 24, 1.1)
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
	var f: float = h["f"]
	if id == "kaia" and _sabe(k, 4) and sem_usar >= 4:
		f *= 1.5
		fx.text(_ph(k) + Vector2(0, -150 * S), "O passo da mãe!", Color("ffd0d4"), 34, 1.4)
	sem_usar = 0
	var cor: Color = info["cor"]
	_baloes(0.0)
	Vibra.ev("skill")
	Sfx.play("charge", 1.1 if forte else 1.4, -4.0)
	fx.converge(_ph(k), cor.lightened(0.4), 22 if forte else 14, 190, 0.32, 8.0)
	if forte:
		create_tween().tween_property(escurece, "color:a", 0.34, 0.18)
		_foco = _ph(k)
		_zoom = 0.05
		fx.text(_topo_tab() + Vector2(0, -10), tr(info["p2"][0]).trim_suffix("!") + "!", cor.lightened(0.35), 58, 1.5, Vector2(0, -12), 1.4, 0.0, Color(cor, 0.5))
	else:
		fx.text(_ph(k) + Vector2(10, -112 * S), tr(info["p1"][0]).trim_suffix("!") + "!", cor.lightened(0.45), 32, 1.1)
	await _espera(0.34 if forte else 0.18)
	match id + ("2" if forte else "1"):
		"kaia1":
			var surdo := _tal(k, "6b")
			var todos_ := _tal(k, "6a")
			await _avanca(k, func():
				var al := _alvo()
				_corte(al, 52.0 * f, k, 2)
				if surdo and al >= 0:
					ini[al]["cd"] += 1
					for q in 6:
						fx.solta("estrela", _pi(al) + Vector2.from_angle(TAU * q / 6.0) * 50.0 * S, Vector2.from_angle(TAU * q / 6.0) * 90.0, 0.8, 30.0 * S, Color("ffe08a"))
					fx.text(_pi(al) + Vector2(0, -120 * S), "Zonzo! +1", Color("ffe9a0"), 32, 1.2)
				if todos_:
					fx.lance(Vector2(450, _pi(maxi(0, al)).y), Vector2(-40, _pi(maxi(0, al)).y + 30), Vector2(940, _pi(maxi(0, al)).y - 40), Color("ff5a6a"), 70, 0.45)
					for i in _vivos():
						if i != al:
							_corte(i, 44.0 * f, k, 1))
			_solta_teias(4, k)
			_mostra_planos()
		"kaia2":
			var salto := _tal(k, "9a")
			await _avanca(k, func():
				for q in 5:
					get_tree().create_timer(0.09 * q).timeout.connect(func(): _corte(_alvo(), 27.0 * f * _resta(_alvo(), salto), k, 1)))
			await _espera(0.35)
			if salto and _alvo() >= 0:
				var p := _pi(_alvo())
				fx.lance(p, p + Vector2(-60, -330) * S, p + Vector2(30, 90) * S, Color("ffe08a"), 90, 0.5)
				fx.onda(p, 300.0 * S, 0.45)
				clarao(Color(1, 0.9, 0.5), 0.3)
			_solta_teias(99, k)
			if _tal(k, "9b"):
				for q in 8:
					var a := TAU * q / 8.0
					fx.lance(_ph(k), _ph(k) + Vector2.from_angle(a) * 60.0 * S, _ph(k) + Vector2.from_angle(a + 1.0) * 120.0 * S, Color("ffb0ba"), 24, 0.7)
				_carrega(k, 1.0)
		"pim1":
			await _estopim(k, 34.0 * f)
			if _tal(k, "6a") and not _vivos().is_empty():
				await _estopim(k, 34.0 * f * 0.45)
			if _tal(k, "6b"):
				fumaca = true
				for i in _vivos():
					fx.dust(_pi(i), 16, 130, 90, 1.8, Color(0.55, 0.48, 0.62, 0.8))
				fx.text(_topo_tab() + Vector2(0, -20), "Fumaça! Próximo golpe -40%", Color("d8c8e8"), 32, 1.4)
		"pim2":
			var gf := _tal(k, "9b")
			await _kabum(k, 92.0 * f * ((1.7 if hino > 0 else 1.35) if gf else 1.0), gf)
			if _sabe(k, 4) and not _vivos().is_empty():
				await _dourado(k, 26.0 * f)
			_solta_teias(99, k)
			_solta_pedras()
			_derrete(99)
			if _tal(k, "9a"):
				_estrelas_no_tabuleiro(3)
		"toras1":
			if _tal(k, "6b"):
				await _avanca(k, func(): _pancada(_alvo(), 26.0 * f, k))
			h["node"].celebrate(true)
			_redoma(k, 150.0)
			_escuda(23.0 * f, k)
			if _tal(k, "6a"):
				guarda = 1
				_redoma(1, 270.0)
				fx.text(_topo_tab() + Vector2(0, -20), "O próximo mal não pega", Color("d8c8ff"), 32, 1.4)
			await _espera(0.4)
		"toras2":
			h["node"].celebrate(true)
			_redoma(k, 230.0)
			_escuda(34.0 * f, k)
			provoca = 2
			for i in _vivos():
				fx.lance(_pi(i), _ph(k), _pi(i), Color("ffb08a"), 30, 0.5)
			fx.text(_ph(k) + Vector2(0, -150 * S), "Venham em mim!", Color("cfe0ff"), 32, 1.4)
			if demo != "" and _tal(k, "9a"):
				await _espera(0.5)
				_golpeia(0, 12.0, k)
			if demo != "" and _tal(k, "9b"):
				await _espera(0.4)
				hp = 0.0
				fez.clear()
				_salva_vidas()
				hp = hp_max
			await _espera(0.55)
		"dorn1":
			await _avanca(k, func(): _pancada(_alvo(), 40.0 * f, k))
			_escuda(12.0 * f + (20.0 * f if _tal(k, "6b") else 0.0), k)
			if _tal(k, "6b"):
				for q in 3:
					fx.orb(_pi(maxi(0, _alvo())), _ph(q), Color("9fe0ff"), 0.05 * q, 0.35, Callable(), 0, 16.0, 70.0)
			if _tal(k, "6a") and _alvo() >= 0:
				ini[_alvo()]["rebite"] = 4
				fx.solta("selo", _pi(_alvo()), Vector2.ZERO, 1.2, 70.0 * S, Color("ffd84a"))
				fx.ring(_pi(_alvo()), Color("ffd84a"), 110, 14, 0.6)
				fx.text(_pi(_alvo()) + Vector2(0, -120 * S), "Rebite! +25% de dano", Color("ffe08a"), 30, 1.4)
		"dorn2":
			var terra := _tal(k, "9a")
			await _avanca(k, func():
				for i in _vivos():
					var n := 3 if _sabe(k, 4) and int(ini[i]["cd"]) <= 1 else 2
					ini[i]["cd"] += n
					fx.text(_pi(i) + Vector2(0, -130 * S), "Atordoado!", Color("ffe9a0"), 30, 1.3)
					_pancada(i, 56.0 * f * (2.0 if terra else 1.0), k))
			if terra:
				treme(1.0, Vector2(0, 1))
				for q in 7:
					fx.lance(Vector2(130 + 110 * q, chao), Vector2(110 + 110 * q, chao + 26), Vector2(170 + 110 * q, chao - randf_range(10, 60)), Color("ffb05a"), 30, 0.7)
					fx.dust(Vector2(130 + 110 * q, chao), 4, 60, 40, 0.8)
				_solta_teias(99, k)
				_solta_pedras()
				_derrete(99)
			if _tal(k, "9b"):
				forja = 4
				forja_v = maxf(forja_v, 0.25)
				for q in 3:
					fx.sparks(_ph(q) + Vector2(40, 0) * S, Color("ff8a2e"), 22, 560, 0.6, Vector2(1, -0.6), 0.8)
				fx.text(_topo_tab() + Vector2(0, -20), "Armas em brasa! +25%", Color("ffb45a"), 36, 1.4)
			_escuda(24.0 * f, k)
			_mostra_planos()
		"mirela1":
			_floresce(k, 12)
			_cura(20.0 * f, k)
			_apaga()
			_limpa(["veneno", "ferido", "sono"])
			if _tal(k, "6a"):
				regen = 3
				regen_v = 6.0 * f
				for q in 3:
					for w in 4:
						fx.solta("orbe", _ph(q) + Vector2(-40 + 26 * w, -130) * S, Vector2(0, 60), 1.0, 20.0 * S, Color("9fe8ff"))
			if _tal(k, "6b"):
				for q in 3:
					if q != k:
						fx.dust(_ph(q) + Vector2(0, 20), 7, 50, 44, 1.2, Color(1, 0.96, 0.86, 0.75))
						_carrega(q, 0.3)
			_flor_ferro(k)
			h["feito"] += 12.0
			await _espera(0.45)
		"mirela2":
			_floresce(k, 40)
			_cura(46.0 * f, k)
			_apaga()
			_limpa(["veneno", "ferido", "travado", "sono"])
			calmo = 3
			if _tal(k, "9a"):
				estufa = true
				for q in 14:
					fx.feathers(Vector2(60 + 60 * q, chao + 20), Color("ff9ac8") if q % 2 == 0 else Color("ffe08a"), 3, 120, 14, 1.8, "folha")
				fx.text(_topo_tab() + Vector2(0, -20), "Estufa: +20% de dano", Color("d0ffb0"), 36, 1.5)
			if demo != "" and _tal(k, "9b"):
				hp = hp_max * 0.2
				fez.clear()
				_salva_vidas()
			if _sabe(k, 4):
				regen = 3
				regen_v = maxf(regen_v, 5.0 * f)
			_flor_ferro(k)
			h["feito"] += 25.0
			await _espera(0.6)
		"teo1":
			await _cancao(k)
			var coro: bool = _tal(k, "6a") and (hp < hp_max * 0.5 or demo != "")
			_cura(13.0 * f * (2.0 if coro else 1.0), k)
			if coro:
				await _espera(0.15)
				await _cancao(k)
			if _tal(k, "6b"):
				Sfx.play("chime", 2.0)
				for q in 3:
					fx.onda(_ph(k), (240.0 + 160.0 * q) * S, 0.4)
				fx.shards(board.position + Vector2(430, 300), Color("ffd0f0"), 26, 900, 14, 0.7)
				_solta_teias(99, k)
				_solta_pedras()
				_derrete(99)
			_apaga()
			_limpa(["travado", "ferido", "sono"])
			for j in 3:
				if j != k:
					_carrega(j, 0.35)
			h["feito"] += 16.0
			await _espera(0.45)
		"teo2":
			var fogo_h := _tal(k, "9b")
			hino_v = 0.7 if fogo_h else 0.4
			await _hino(k, fogo_h)
			if _tal(k, "9a"):
				await _hino(k, false)
			hino = 5 if _tal(k, "9a") else (2 if fogo_h else 3)
			_limpa(["travado", "sono"])
			if _sabe(k, 4):
				_cura(20.0 * f, k)
			for j in 3:
				if j != k:
					_carrega(j, 0.8)
			h["feito"] += 45.0
			await _espera(0.6)
	h["node"].celebrate(false)
	_baloes(1.0)
	if forte:
		create_tween().tween_property(escurece, "color:a", 0.0, 0.3)
	_atualiza()
	await _espera(0.2)
	if demo != "" or _acabou():
		return
	if board.find_moves().is_empty():
		await board.garante_jogada()
	board.locked = false
	await _aulas_da_vez()


## Quanto mais perto de cair, mais o Último Passo machuca (até o dobro).
func _resta(i: int, liga: bool) -> float:
	if not liga or i < 0:
		return 1.0
	return 2.0 if demo != "" else 2.0 - float(ini[i]["hp_cur"]) / float(ini[i]["hp"])


## Qualquer cura de poder apaga o fogo do grupo.
func _apaga() -> void:
	if fogo > 0:
		fogo = 0
		fx.dust(_ph(1), 10, 120, 50, 1.0, Color(0.9, 0.95, 1.0, 0.7))


func _flor_ferro(k: int) -> void:
	var d2 := _quem("dorn")
	if d2 >= 0 and _sabe(d2, 3):
		_escuda(10.0 * eq[k]["f"])


## Peças especiais que caem do céu (Chuva de Estrelas).
func _estrelas_no_tabuleiro(n: int) -> void:
	var casas: Array = board.soltas()
	casas.shuffle()
	for j in mini(n, casas.size()):
		var c: Vector2i = casas[j]
		var a: Vector2 = board.wpos(c)
		fx.orb(Vector2(a.x - 200, -60), a, Color("ffe08a"), 0.08 * j, 0.4, func():
			var p = board.grid[c.x][c.y]
			if p != null and p.kind <= 4 and p.ice == 0:
				p.special = 1 + j % 3
				p.queue_redraw()
				fx.sparkles(a, Color("ffe08a"), 14, 60, 0.9), 1, 20.0)
	if demo != "":
		for j in 3:
			fx.orb(Vector2(200 + 200 * j, -60), Vector2(400 + 160 * j, chao + 10), Color("ffe08a"), 0.08 * j, 0.45, Callable(), 1, 24.0)
	await _espera(0.6)


## O foguete com o seu nome.
func _dourado(k: int, v: float) -> void:
	var al := _alvo()
	if al < 0:
		return
	var b := GUi.Projetil.new()
	b.foguete = true
	b.cor = Color("ffd23a")
	b.z_index = 7
	b.scale = Vector2.ONE * S * 1.5
	b.position = Vector2(-80, _pi(al).y - 260 * S)
	b.rotation = (_pi(al) - b.position).angle()
	world.add_child(b)
	var tw := b.create_tween()
	tw.tween_property(b, "position", _pi(al), 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	b.queue_free()
	Sfx.play("bomb", 1.2)
	fx.burst(_pi(al), Color("ffd23a"), 34, 620, 14)
	fx.sparkles(_pi(al), Color("fff0a0"), 30, 160, 1.2)
	_dano(al, v, k, "poder")
	await _espera(0.3)


## Derrete até n peças geladas.
func _derrete(n: int) -> void:
	for x in board.W:
		for y in board.H:
			var p = board.grid[x][y]
			if n > 0 and p != null and p.kind <= 4 and p.ice in [1, 2]:
				p.set_ice(0)
				fx.sparkles(board.wpos(Vector2i(x, y)), Color("bfeaff"), 5, 40)
				n -= 1


# ---------------- prévia ----------------

## Uma volta da prévia: o ataque, o poder 1 ou o poder 2, conforme o aprimoramento.
func demo_roda() -> void:
	if demo_q == "" or demo_q.begins_with("3"):
		var k := _quem(demo)
		conta[demo] = 11
		for i in 3:
			_chegou(k, 1.0, 1.0)
			await _espera(0.24)
		await _espera(0.7)
		if demo_q == "3b" and demo == "pim":
			_explode(_pi(0), 0.8)
		elif demo_q == "3a" and demo == "toras":
			_golpeia(0, 14.0, k)
		if demo_q != "":
			return
	await demo_poder(1 if demo_q == "" or demo_q.begins_with("6") else 2)


func demo_peca() -> void:
	var k := _quem(demo)
	for i in 4:
		_chegou(k, 1.0, 1.0)
		await _espera(0.26)
	await _espera(0.4)


func demo_poder(n: int) -> void:
	var k := _quem(demo)
	eq[k]["meter"] = 1.0 if n == 1 else 2.0
	hp = hp_max * 0.6
	await _poder(k)
	hino = 0
	forja = 0
	calmo = 0
	provoca = 0
	estufa = false
	regen = 0
	fumaca = false


## Os avisos somem enquanto um poder acontece, para não cobrir o efeito.
func _baloes(a: float) -> void:
	for m in ini:
		m["balao"].create_tween().tween_property(m["balao"], "modulate:a", a, 0.15)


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


## Explosão com fogo, fumaça e clarão. m = tamanho.
func _explode(p: Vector2, m: float, cor := Color("ff8a2e")) -> void:
	fx.glow_flash(p, Color(1, 0.8, 0.45), 190.0 * m, 0.30)
	fx.onda(p, 230.0 * m * S, 0.42)
	fx.ring(p, cor.lightened(0.35), 190.0 * m, 20, 0.45)
	fx.dust(p, 10 * m, 120 * m, 44 * m, 1.1, Color(0.30, 0.26, 0.30, 0.65))
	for i in int(12 * m):
		var a := randf() * TAU
		var v := Vector2.from_angle(a) * randf_range(120, 420) * m
		fx.solta("chama%d" % (1 + i % 4), p + v * 0.06, v + Vector2(0, -80), randf_range(0.45, 0.85), randf_range(34, 58) * m, [Color("ffcf4a"), Color("ff7a22"), Color("ff4a2a")][i % 3], {"arr": 4.0, "grav": -260.0, "t1": 0.2, "some": 0.55})
	fx.burst(p, cor, 18 * m, 520, 13)
	fx.shards(p, Color("ffe08a"), 10 * m, 620, 11, 0.7)


## Pim 1: bomba de pavio aceso, que quica no meio dos inimigos antes de estourar.
func _estopim(k: int, v: float) -> void:
	eq[k]["node"].play_attack()
	Sfx.play("whoosh", 1.1)
	var vs := _vivos()
	var m := Vector2.ZERO
	for i in vs:
		m += Vector2(ini[i]["pos"].x - 50.0 * S, chao - 26.0)
	m /= maxi(1, vs.size())
	var b := GUi.Projetil.new()
	b.z_index = 7
	b.scale = Vector2.ONE * S * 0.95
	world.add_child(b)
	var de := _ph(k) + Vector2(20, -40) * S
	var chegou := de.lerp(m, 0.72)
	chegou.y = m.y
	var voa := func(u: float, a: Vector2, c: Vector2, alt: float):
		b.position = a.lerp(c, u) + Vector2(0, -alt * 4.0 * u * (1.0 - u))
		b.rotation = u * 7.0
		if randf() < 0.7:
			fx.sparks(b.position + Vector2(18, -40).rotated(b.rotation) * S, Color("ffd84a"), 2, 260, 0.3)
	var t1 := create_tween()
	t1.tween_method(voa.bind(de, chegou, 190.0 * S), 0.0, 1.0, 0.36)
	await t1.finished
	Sfx.play("land", 1.3, -6.0)
	fx.dust(chegou + Vector2(0, 26), 4, 40, 20, 0.5)
	var t2 := create_tween()
	t2.tween_method(voa.bind(chegou, m, 70.0 * S), 0.0, 1.0, 0.22)
	await t2.finished
	b.rotation = 0.0
	Sfx.play("charge", 1.7, -6.0)
	var t3 := create_tween()
	t3.tween_method(func(u: float):
		b.pavio = 1.0 - u
		b.scale = Vector2.ONE * S * (0.95 + 0.45 * u + 0.08 * sin(u * 50.0))
		b.modulate = Color.WHITE.lerp(Color(2.0, 0.9, 0.7), 0.5 + 0.5 * sin(u * 45.0)), 0.0, 1.0, 0.36)
	await t3.finished
	b.queue_free()
	Sfx.play("bomb", 1.1)
	_explode(m + Vector2(0, -40) * S, 1.35)
	clarao(Color(1, 0.85, 0.6), 0.28)
	treme(0.5, Vector2(1, -0.4))
	para(0.07)
	fx.text(m + Vector2(0, -190) * S, "BUM!", Color("ffcf4a"), 70, 1.1, Vector2(0, -50), 1.4, -0.08, Color(1, 0.4, 0.1, 0.5))
	for i in _vivos():
		_dano(i, v, k, "poder")
	await _espera(0.35)


## Pim 2: seis foguetes sobem, caem um a um sobre os inimigos, e o último, gigante, leva quase todo o dano.
func _kabum(k: int, v: float, ouro := false) -> void:
	eq[k]["node"].celebrate(true)
	var cores := [Color("ff4a5a"), Color("ffd23a"), Color("5ad86a"), Color("4ab0ff"), Color("ff7ad0"), Color("ff8a2e")]
	var boca := _ph(k) + Vector2(10, -30) * S
	for i in 6:
		var b := GUi.Projetil.new()
		b.foguete = true
		b.cor = cores[i]
		b.z_index = 7
		b.scale = Vector2.ONE * S * 0.9
		b.position = boca
		world.add_child(b)
		var alto := Vector2(boca.x + 40.0 + 78.0 * i, -90.0)
		b.rotation = (alto - boca).angle()
		var tw := b.create_tween()
		b.visible = false
		tw.tween_interval(0.075 * i)
		tw.tween_callback(func():
			b.visible = true
			Sfx.play("whoosh", 1.2 + 0.07 * i, -5.0)
			fx.dust(boca, 3, 30, 24, 0.6))
		tw.tween_property(b, "position", alto, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func():
			var vs := _vivos()
			var ate: Vector2 = _pi(vs[i % vs.size()]) + Vector2(randf_range(-60, 60), randf_range(-70, 40)) * S if not vs.is_empty() else Vector2(700, chao - 80)
			b.set_meta("ate", ate)
			b.position = Vector2(ate.x - 150.0 + 40.0 * (i % 3), -90.0)
			b.rotation = (ate - b.position).angle()
			var t2 := b.create_tween()
			t2.tween_interval(0.10 + 0.05 * i)
			t2.tween_property(b, "position", ate, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t2.tween_callback(func():
				Sfx.play("bomb", 1.35 + 0.06 * i, -4.0)
				fx.glow_flash(ate, cores[i], 150, 0.25)
				fx.burst(ate, cores[i], 22, 560, 12)
				fx.sparkles(ate, cores[i].lightened(0.4), 14, 110, 0.9)
				fx.ring(ate, cores[i].lightened(0.3), 150, 12, 0.4)
				treme(0.16, Vector2(1, 0))
				if not vs.is_empty():
					_dano(vs[i % vs.size()], v * 0.08 * (vs.size() if vs.size() > 1 else 1), k, "outro")
				b.queue_free()))
	var rastro := 0.0
	while rastro < 1.02:
		await get_tree().process_frame
		rastro += get_process_delta_time()
		for b in world.get_children():
			if b is GUi.Projetil and b.visible and randf() < 0.55:
				fx.solta("chama%d" % randi_range(1, 4), b.position, Vector2(randf_range(-30, 30), 40), 0.35, 20.0 * S, Color("ffb03a"), {"t1": 0.2, "some": 0.6})
	# o grande: vem do alto, aponta e explode
	var g := GUi.Projetil.new()
	g.foguete = true
	g.cor = Color("ffd23a") if ouro else Color("ff3a4a")
	g.z_index = 7
	g.scale = Vector2.ONE * S * (3.4 if ouro else 2.7)
	var m := Vector2.ZERO
	var vv := _vivos()
	if vv.is_empty():
		return
	for i in vv:
		m += _pi(i)
	m /= vv.size()
	g.position = Vector2(m.x - 260, -160)
	g.rotation = (m - g.position).angle()
	world.add_child(g)
	Sfx.play("whoosh", 0.6, 2.0)
	for i in vv:
		fx.aim_line(g.position, _pi(i), Color("ff6a4a"), 0.25)
	var tg := g.create_tween()
	tg.tween_property(g, "position", m, 0.36).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	await tg.finished
	g.queue_free()
	para(0.12)
	Sfx.play("bomb", 0.7, 3.0)
	Sfx.play("bomb", 1.0)
	clarao(Color(1, 0.95, 0.8), 0.7)
	treme(0.95, Vector2(1, -0.5))
	_zoom = 0.09
	_foco = m
	_explode(m, 2.2)
	for q in 6:
		var a := TAU * q / 6.0
		get_tree().create_timer(0.05 + 0.05 * q).timeout.connect(func():
			fx.burst(m + Vector2.from_angle(a) * 130.0 * S, cores[q], 18, 480, 12)
			fx.ring(m + Vector2.from_angle(a) * 130.0 * S, cores[q].lightened(0.3), 120, 10, 0.4))
	fx.text(Vector2(minf(640.0, m.x), m.y - 150.0 * S), "KABUM!", Color("ffe04a"), 104, 1.4, Vector2(0, -30), 1.7, -0.10, Color(1, 0.3, 0.05, 0.6))
	for i in vv:
		_dano(i, v * 0.52, k, "poder")
	# o tabuleiro todo sente o estouro
	for x in 8:
		get_tree().create_timer(0.03 * x).timeout.connect(func(): fx.glow_flash(board.position + Vector2(54 + 107 * x, 60 + 60 * (x % 4)), Color(1, 0.75, 0.35), 90, 0.3))
	await _espera(0.55)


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


## Téo 1: uma frase musical que passa de herói em herói.
func _cancao(k: int) -> void:
	eq[k]["node"].celebrate(true)
	Sfx.play("chime", 0.9)
	var ordem := [k] + range(3).filter(func(j): return j != k)
	for q in ordem.size():
		var i: int = ordem[q]
		if q > 0:
			for w in 4:
				fx.orb(_ph(ordem[q - 1]), _ph(i), Color("ffa8dc"), 0.03 * w, 0.24, Callable(), 0, 14.0, 90.0)
			await _espera(0.2)
		Sfx.play("chime", 1.0 + 0.2 * q, -3.0)
		fx.ring(_ph(i), Color("ff8ad0"), 150, 14, 0.5)
		fx.ring(_ph(i), Color("fff0fa"), 100, 8, 0.4)
		fx.glow_flash(_ph(i), Color(1, 0.5, 0.8), 120, 0.3)
		fx.sparkles(_ph(i), Color("ffd0ec"), 14, 80, 1.0)
		for w in 3:
			fx.text(_ph(i) + Vector2(-46 + 46 * w, -40) * S, "♪" if (w + q) % 2 == 0 else "♫", Color("ffb8e4"), 58, 1.3, Vector2(-30 + 30 * w, -110), 1.2, -0.2 + 0.2 * w, Color(1, 0.3, 0.7, 0.4))


## Téo 2: a pauta atravessa a tela, todos se acendem e o reforço fica visível enquanto durar.
func _hino(k: int, em_fogo := false) -> void:
	eq[k]["node"].celebrate(true)
	for h in eq:
		h["node"].celebrate(true)
	var p := GUi.Pauta.new()
	p.position = Vector2(0, eq[1]["pos"].y - 128.0 * S)
	p.z_index = 7
	p.alt = clampf(S, 0.9, 1.25)
	world.add_child(p)
	var tw := p.create_tween()
	tw.tween_method(func(u: float):
		p.u = u
		p.queue_redraw(), 0.0, 1.0, 1.7)
	tw.tween_callback(p.queue_free)
	clarao(Color(1, 0.6, 0.3) if em_fogo else Color(1, 0.55, 0.85), 0.3)
	if em_fogo:
		for q in 26:
			get_tree().create_timer(0.03 * q).timeout.connect(func(): fx.solta("chama%d" % (1 + q % 4), Vector2(30 + 34 * q, p.position.y + randf_range(-40, 40)), Vector2(20, -110), 0.7, 54.0 * S, Color("ff9a3a"), {"t1": 0.2, "some": 0.6}))
	for q in 5:
		Sfx.play("chime", [0.75, 0.95, 1.12, 1.27, 1.5][q], -2.0)
		if q < 3:
			fx.glow_flash(_ph(q), Color(1, 0.5, 0.8), 190, 0.4)
			fx.ring(_ph(q), Color("ff8ad0"), 190, 18, 0.55)
			fx.sparkles(_ph(q), Color("ffd0ec"), 20, 100, 1.1)
		# a onda também passa pelo tabuleiro
		fx.glow_flash(board.position + Vector2(100 + 165 * q, 380), Color(1, 0.45, 0.75, 0.7), 230, 0.4)
		fx.text(board.position + Vector2(100 + 165 * q, 300 - 60 * (q % 2)), "♫" if q % 2 == 0 else "♪", Color("ffc8ea"), 80, 1.0, Vector2(0, -120), 1.3)
		await _espera(0.11)
	Sfx.play("fanfare", 1.15, -3.0)
	fx.text(Vector2(450, board.position.y + 250), tr("+%d%% DE DANO!") % int(round(hino_v * 100)), Color("ff9ade"), 82, 1.7, Vector2(0, -14), 1.5, -0.03, Color(1, 0.2, 0.6, 0.55))
	treme(0.3)
	await _espera(0.35)
	for h in eq:
		h["node"].celebrate(false)


func _solta_teias(n: int, k: int) -> void:
	var casas: Array = board._casas_cipo()
	casas.shuffle()
	var q := 0
	for c in casas.slice(0, n):
		var p = board.grid[c.x][c.y]
		p.set_ice(0)
		board._cipo_fx(p)
		q += 1
	if k >= 0:
		eq[k]["feito"] += 4.0 * q


func _solta_pedras(n := 99) -> void:
	for x in board.W:
		for y in board.H:
			var p = board.grid[x][y]
			if n > 0 and p != null and p.kind == Board.PEDRA:
				n -= 1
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
	if a["id"] in ["teo", "kaia"] and b["id"] in ["teo", "kaia"] and _sabe(_quem("teo"), 3):
		v *= 1.6
	in_flight += 1
	Sfx.play("drum", 1.2)
	clarao(Color(1, 0.95, 0.8), 0.25)
	fx.text(Vector2(450, board.position.y - 150.0), "Golpe em dupla!", Color("ffe08a"), 52, 1.5, Vector2(0, -12), 1.3, 0.0, Color(1, 0.7, 0.2, 0.4))
	fx.text(Vector2(450, board.position.y - 98.0), tr("%s e %s") % [tr(Guilda.HEROIS[a["id"]]["nome"]), tr(Guilda.HEROIS[b["id"]]["nome"])] + ("  ·  " + tr("dupla nova!") if novo else ""), Color("fff0d0"), 28, 1.5, Vector2(0, -12), 0.8)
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
	_ficha("inimigo", i)


## Detalhes ao segurar: os poderes do herói ou o que o inimigo sabe fazer. Um toque fecha.
func _ficha(tipo: String, i: int) -> void:
	if ficha or ended or not pronto:
		return
	Vibra.ev("tick")
	Sfx.play("click", 0.9)
	ficha = CanvasLayer.new()
	ficha.layer = 36
	add_child(ficha)
	var r := Control.new()
	r.theme = UiKit.get_theme()
	ficha.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veu := UiKit.dim(r, 0.55)
	r.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: _fecha_ficha())
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	if veu is Control:
		veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := UiKit.window(eq_nome(i) if tipo == "heroi" else str(ini[i]["nome"]), 820, "gold", 36)
	UiKit.center_in(r, w).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.body(w)
	v.add_theme_constant_override("separation", 14)
	if tipo == "heroi":
		var id: String = eq[i]["id"]
		var h: Dictionary = Guilda.HEROIS[id]
		var l0 := UiKit.hbox(14)
		v.add_child(l0)
		l0.add_child(GUi.retrato(id, 110))
		l0.add_child(Art.rect("pg_" + id, Vector2(90, 90)))
		l0.add_child(UiKit.wrap(UiKit.ink("%s · %s" % [tr(Guilda.PAPEL[h["papel"]]["nome"]), tr({"dps": "A peça causa dano.", "tank": "A peça ergue escudo e bate de leve.", "suporte": "A peça cura e bate de leve."}[h["papel"]])], 21, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true), 500.0))
		for q in 2:
			var pw: Array = h["p1"] if q == 0 else h["p2"]
			var cheio: bool = eq[i]["meter"] >= q + 0.995
			v.add_child(_linha_ficha(str(q + 1), tr(pw[0]).trim_suffix("!"), tr(pw[1]), h["cor"], tr("Pronto!") if cheio else "%d%%" % int(clampf(eq[i]["meter"] - q, 0.0, 1.0) * 100)))
		for n in Guilda.h(id)["tal"]:
			var tl: Array = Guilda.TALENTO[id][int(n)][int(Guilda.h(id)["tal"][n])]
			v.add_child(_linha_ficha("✦", tr(tl[0]), tr(tl[1]), Color("d8a83a"), ""))
	else:
		var ja := []
		for s in ini[i]["seq"]:
			if s[0] in ja:
				continue
			ja.append(s[0])
			var p: Dictionary = Guilda.PERIGO[s[0]]
			v.add_child(_linha_ficha(str(p["art"]), tr(p["nome"]), tr(p["diz"]) + " " + tr(p["resp"]), Color("c8483a"), "-%d" % int(round(float(s[2]) * float(ini[i]["dif"]))) if float(s[2]) > 0 else ""))
	v.add_child(UiKit.ink("Toque para fechar", 18, UiKit.INK_SOFT))
	_passa_toque(w)
	UiKit.pop_in(w)


func _passa_toque(c: Node) -> void:
	if c is Control:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in c.get_children():
		_passa_toque(q)


func _fecha_ficha() -> void:
	if ficha:
		ficha.queue_free()
		ficha = null


func _linha_ficha(ic: String, nome: String, txt: String, cor: Color, lado: String) -> Control:
	var l := UiKit.hbox(14, false)
	if ic.length() <= 2:
		var c := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = cor
		sb.set_corner_radius_all(30)
		sb.set_content_margin_all(6)
		c.add_theme_stylebox_override("panel", sb)
		var n := UiKit.label(ic, 28, Color.WHITE, 6, HORIZONTAL_ALIGNMENT_CENTER, true)
		n.custom_minimum_size = Vector2(46, 46)
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.add_child(n)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(c)
	else:
		var im := Art.rect(ic, Vector2(58, 58))
		im.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(im)
	var t2 := VBoxContainer.new()
	t2.add_theme_constant_override("separation", 0)
	t2.add_child(UiKit.ink(nome, 23, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, true))
	t2.add_child(UiKit.wrap(UiKit.ink(txt, 19, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT), 540.0))
	l.add_child(t2)
	if lado != "":
		var s2 := UiKit.ink(lado, 22, Color("9a5a10"), HORIZONTAL_ALIGNMENT_RIGHT, true)
		s2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(s2)
	return l


func _unhandled_input(ev: InputEvent) -> void:
	if demo != "" or not (ev is InputEventMouseButton) or ev.button_index != MOUSE_BUTTON_LEFT or ended:
		return
	if not ev.pressed:
		if _hold >= 0.0:
			_hold = -1.0
			if _hold_q[0] == "inimigo" and int(_hold_q[1]) != _alvo():
				_toca_inimigo(int(_hold_q[1]))
		return
	var p: Vector2 = ev.position
	if p.y < board.position.y and p.y > Lay.top() + 214:
		for i in _vivos():
			if absf(p.x - ini[i]["pos"].x) < 62.0 * S * float(ini[i]["g"]) / S:
				_hold = 0.0
				_hold_q = ["inimigo", i]
				return
		for h in eq:
			if absf(p.x - h["pos"].x) < 46.0 * S and p.y > h["pos"].y - 230.0 * S:
				_hold = 0.0
				_hold_q = ["heroi", h["k"]]
				return


func _atualiza() -> void:
	hp_bar.set_value(hp)
	esc_lbl.text = str(int(round(escudo)))
	obj_lbl.text = ("%d/%d " % [obj, int(d["obj_n"])] if obj_ok < 3 else "") + "●".repeat(obj_ok) + "○".repeat(3 - obj_ok)
	prov_lbl.text = "%d/%d" % [prov, Guilda.prov_n()]
	if usos > 0:
		prov_lbl.text = "Use!"
	for i in slots.size():
		slots[i].usado = i in gastos
		slots[i].pode = usos > 0
	_reforcos()
	for h in eq:
		var bt = h["btn"]
		bt.meter = h["meter"]
		bt.veneno = h["veneno"]
		bt.ferido = h["ferido"]
		bt.travado = h["travado"]
		bt.sono = h["sono"]
		bt.provoca = provoca if h["k"] == _tank() else 0


## Reforços ativos, em pílulas grandes com as jogadas que faltam.
func _reforcos() -> void:
	var l := []
	if hino > 0:
		l.append(["", tr("+%d%% de dano") % int(round(hino_v * 100)), hino, 3, Color("ff62b8")])
	if forja > 0:
		l.append(["it_g_amolar", tr("+%d%% de dano") % int(round(forja_v * 100)), forja, 4, Color("ff9a2e")])
	if calmo > 0:
		l.append(["pg_mirela", "Protegidos", calmo, 3, Color("4fcf5a")])
	if provoca > 0:
		l.append(["eq_torre", "Provocando", provoca, 2, Color("3f8cff")])
	if calor > 0:
		l.append(["pg_dorn", tr("+%d%% de dano") % calor, 1, 1, Color("ff8a3a")])
	if fogo > 0:
		l.append(["ic_fogo", "Em chamas", fogo, 4, Color("ff5a2a")])
	if regen > 0:
		l.append(["pg_mirela", "Curando", regen, 3, Color("5ad0e8")])
	if guarda > 0:
		l.append(["eq_torre", "Guarda alta", 1, 1, Color("a87aff")])
	if str(l) == _pil:
		return
	_pil = str(l)
	for c in pilulas.get_children():
		pilulas.remove_child(c)
		c.queue_free()
	for x in l:
		var p := GUi.Pilula.new()
		p.art = x[0]
		p.txt = x[1]
		p.n = x[2]
		p.mx = x[3]
		p.cor = x[4]
		pilulas.add_child(p)
	pilulas.position = Vector2(14, _baixo_placa() + 8)


func _process(delta: float) -> void:
	t += delta
	if _hold >= 0.0:
		_hold += delta / maxf(0.05, Engine.time_scale)
		if _hold > 0.36:
			_hold = -1.0
			_ficha(_hold_q[0], int(_hold_q[1]))
	if _seta and _seta.visible:
		_seta.queue_redraw()
	if demo != "" or ended or not pronto or board.busy or board.locked or ficha:
		return
	if _fila >= 0:
		var k := _fila
		_fila = -1
		if eq[k]["btn"].pronto():
			_poder(k)
			return
	if _fila_item >= 0:
		var i := _fila_item
		_fila_item = -1
		if usos > 0 and not i in gastos:
			_usa_item(i)
			return
	if GameData.autotest:
		_robo_t += delta
		if _robo_t > 0.2:
			_robo_t = 0.0
			_robo()


## Robô de teste: joga como alguém atento, sem ser perfeito.
func _robo() -> void:
	var sem: bool = GameData.args.has("sempoder")
	if usos > 0:
		for i in moch.size():
			if i in gastos:
				continue
			var bom: bool = {"sopa": hp < hp_max - 34.0, "antidoto": eq.any(func(h): return h["veneno"] > 0 or h["ferido"] > 0 or h["sono"] > 0), "amolar": forja <= 0, "oleo": board.presas() > 4 or _pedras() > 4, "broquel": escudo < 20.0}[moch[i]]
			if bom:
				_usa_item(i)
				return
	var perto := _vivos().any(func(i): return int(ini[i]["cd"]) <= 1 and str(_plano(i)[0]) in ["bote", "mira", "rugido", "dreno"])
	for k in eq.size():
		var h: Dictionary = eq[k]
		if sem or not h["btn"].pronto():
			continue
		var usa: bool = h["meter"] >= 1.99
		match str(h["papel"]):
			"tank": usa = usa and perto or perto and escudo < 30.0
			"suporte": usa = usa and hp < hp_max * 0.75 or hp < hp_max * 0.45 or fogo > 0 or eq.any(func(q): return q["sono"] > 1) or (h["id"] == "teo" and h["meter"] >= 1.99)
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
	v.add_child(UiKit.wrap(UiKit.ink("Segure o dedo num herói, no cartão dele ou no inimigo para ler o que cada um faz.", 21, UiKit.INK_SOFT), 620.0))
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
		print("GUILDA %s vitoria jogadas=%d hp=%d%% obj=%d prov=%s feito=%s nivel=%s" % [missao, jogadas, int(100 * hp / hp_max), obj_ok, str(gastos.size()), str(eq.map(func(h): return [h["id"], int(h["feito"])])), str(eq.map(func(h): return Guilda.nivel(h["id"])))])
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
	var res := Guilda.vence(missao, est, gastos.map(func(i): return moch[i]))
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
		v.add_child(UiKit.wrap(UiKit.ink(tr("Dica: %s") % tr(Guilda.PERIGO[pg[jogadas % pg.size()]]["resp"]), 20, UiKit.INK_SOFT), 640.0))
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
