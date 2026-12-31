extends CanvasLayer
## O mapa da região e a estrada: a equipe saindo, andando em tempo real e chegando ao lugar da missão.
##   await Mapa.ida(pai, "ninho")       sai de Pedravale; depois mostra o caminho em tempo real, até fechar
##   await Mapa.ver(pai, "ninho")       só o caminho em tempo real
##   await Mapa.chega(pai, "ninho")     o último trecho, antes da luta
## Devolve "lutar" quando o jogador toca em Lutar.

const Actor = preload("res://scripts/actor.gd")
const Fx = preload("res://scripts/fx.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")
const Widgets = preload("res://scripts/widgets.gd")
const Guilda = preload("res://scripts/guilda.gd")
const GUi = preload("res://scripts/guilda_ui.gd")

const TAM := Vector2(900, 1300)
const SAIDA := [Vector2(215, 980), Vector2(270, 860), Vector2(330, 760)]
const NORTE := [Vector2(400, 650), Vector2(480, 560)]
const SERRA := [Vector2(290, 650), Vector2(200, 560), Vector2(230, 450)]
static var ROTA := {
	"celeiro": [Vector2(215, 980), Vector2(250, 1080), Vector2(340, 1150)],
	"ninho": [Vector2(215, 980), Vector2(330, 1035), Vector2(450, 1010), Vector2(560, 965), Vector2(650, 905), Vector2(705, 860)],
	"estrada": SAIDA + NORTE,
	"ponte": SAIDA + NORTE + [Vector2(600, 610), Vector2(700, 600), Vector2(770, 570)],
	"farol": [Vector2(215, 980), Vector2(330, 1035), Vector2(450, 1010), Vector2(560, 1060), Vector2(640, 1110), Vector2(700, 1130)],
	"cristal": SAIDA + NORTE + [Vector2(470, 450), Vector2(500, 340), Vector2(480, 270)],
	"urso": SAIDA + SERRA + [Vector2(330, 390), Vector2(230, 320)],
	"cume": SAIDA + SERRA + [Vector2(330, 390), Vector2(230, 320), Vector2(170, 230), Vector2(250, 170)],
	"cinzas": [Vector2(215, 980), Vector2(270, 860), Vector2(180, 820), Vector2(110, 790)],
	"celas": SAIDA + NORTE + [Vector2(590, 470), Vector2(690, 400), Vector2(760, 330), Vector2(770, 240)],
	"mina": SAIDA + SERRA + [Vector2(330, 390), Vector2(400, 330), Vector2(440, 310)],
}
## Onde escrever o nome do lugar.
const LUGAR := {"celeiro": Vector2(420, 1180), "ninho": Vector2(740, 700), "estrada": Vector2(480, 490), "ponte": Vector2(740, 500), "farol": Vector2(690, 1200), "cristal": Vector2(480, 130),
	"urso": Vector2(230, 300), "cume": Vector2(250, 110), "cinzas": Vector2(190, 670), "celas": Vector2(740, 90), "mina": Vector2(430, 375)}
## Arte da estrada na saída e perto da chegada.
const CHAO_DE := 0
const CHAO_ATE := {"celeiro": 4, "ninho": 3, "estrada": 4, "ponte": 5, "farol": 7, "cristal": 8, "urso": 9, "cume": 9, "cinzas": 11, "celas": 5, "mina": 13}

var m := "ninho"
var pts: Array[Vector2] = []
var comp := 0.0
var u := 0.0                  # quanto andou (0 a 1)
var risco := 1.0              # quanto do caminho já está desenhado
var vivo := false             # segue o relógio da viagem
var anda := true
var t := 0.0
var saida := ""
var root: Control
var mapa: Node2D
var trilha: Node2D
var marca: Node2D
var fx: Node2D
var faixa: Node2D
var heroes: Array = []
var rodou := 0.0
var fx2: Node2D
var titulo: Label
var tempo: Label
var bt_lutar: Button
var bt_dev: Button
var ALT_FAIXA := 380.0
var y0 := 0.0
var y1 := 0.0


static func _nova(pai: Node, mis: String) -> CanvasLayer:
	var c = load("res://scripts/guilda_mapa.gd").new()
	c.m = mis
	pai.add_child(c)
	return c


static func ida(pai: Node, mis: String) -> String:
	var c = _nova(pai, mis)
	await c._sai()
	var r: String = await c._acompanha()
	c.queue_free()
	return r


static func ver(pai: Node, mis: String) -> String:
	var c = _nova(pai, mis)
	c.u = Guilda.andou(mis)
	c._abre()
	var r: String = await c._acompanha()
	c.queue_free()
	return r


static func chega(pai: Node, mis: String) -> void:
	var c = _nova(pai, mis)
	await c._chega()
	c.queue_free()


func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	var H := Lay.h()
	y0 = Lay.top() + 104.0
	ALT_FAIXA = clampf(H * 0.21, 330.0, 420.0)
	y1 = H - Lay.bottom() - ALT_FAIXA - 104.0
	var p: Array = ROTA[m]
	for i in p.size() - 1:      # curva suave pelos pontos do desenho
		var a: Vector2 = p[maxi(0, i - 1)] if i > 0 else p[0] * 2.0 - p[1]
		var d: Vector2 = p[i + 2] if i + 2 < p.size() else p[i + 1] * 2.0 - p[i]
		for j in 16:
			pts.append(p[i].cubic_interpolate(p[i + 1], a, d, j / 16.0))
	pts.append(p[-1])
	for i in pts.size() - 1:
		comp += pts[i].distance_to(pts[i + 1])
	var fundo := ColorRect.new()
	fundo.color = Color("2a1c12")
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mapa = Node2D.new()
	add_child(mapa)
	var s := Sprite2D.new()
	s.texture = load("res://art/mapa_guilda.webp")
	s.centered = false
	s.scale = Vector2.ONE * TAM.x / s.texture.get_width()
	mapa.add_child(s)
	trilha = Node2D.new()
	mapa.add_child(trilha)
	trilha.draw.connect(_draw_trilha)
	marca = Node2D.new()
	mapa.add_child(marca)
	marca.draw.connect(_draw_marca)
	for x in [["Guilda", Vector2(180, 1040), 26], ["Alcor", Vector2(690, 440), 26], [str(Guilda.MISSOES[m]["lugar"]), LUGAR[m] + Vector2(0, -8), 30]]:
		var l := UiKit.label(str(x[0]), int(x[2]), Color("fff4d8"), 10, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.size = Vector2(400, 40)
		l.position = Vector2(clampf(x[1].x, 170, 730), x[1].y) - Vector2(200, 20)
		mapa.add_child(l)
	fx = Fx.new()
	mapa.add_child(fx)
	# estrada de perto
	var janela := Control.new()      # corta o que passa da faixa
	janela.clip_contents = true
	janela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	janela.position = Vector2(0, y1 + 8)
	janela.size = Vector2(900, ALT_FAIXA)
	add_child(janela)
	faixa = Node2D.new()
	janela.add_child(faixa)
	faixa.draw.connect(_draw_faixa)
	var eq: Array = Guilda.viagem(m).get("equipe", ["kaia", "toras", "mirela"])
	for i in eq.size():
		var a = Actor.new()
		a.look = Guilda.look(eq[i])
		a.scale = Vector2(-1.18, 1.18)
		a.position = Vector2([210.0, 345.0, 480.0][i], ALT_FAIXA - [52.0, 34.0, 48.0][i])
		a.anda = 0.42
		faixa.add_child(a)
		heroes.append(a)
	fx2 = Fx.new()
	faixa.add_child(fx2)
	var frente := Node2D.new()
	faixa.add_child(frente)
	frente.draw.connect(func(): _camada(frente, "frente", 1.35, 1.0))
	frente.set_meta("frente", true)
	# molduras: cobrem o que passa do mapa e da faixa
	root = Control.new()
	root.theme = UiKit.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mold := Control.new()
	mold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mold)
	mold.draw.connect(func():
		mold.draw_rect(Rect2(0, 0, 900, y0), Color("2a1c12"))
		mold.draw_rect(Rect2(0, y1, 900, 8), Color("2a1c12"))
		mold.draw_rect(Rect2(0, y1 + 8 + ALT_FAIXA, 900, 400), Color("2a1c12"))
		for y: float in [y0 - 5, y1, y1 + 4 + ALT_FAIXA]:
			mold.draw_rect(Rect2(0, y, 900, 5), Color("c9a54a")))
	titulo = UiKit.label("", 32, UiKit.GOLD, 8, HORIZONTAL_ALIGNMENT_LEFT, true)
	titulo.position = Vector2(22, Lay.top() + 10)
	root.add_child(titulo)
	tempo = UiKit.label("", 24, UiKit.CREAM, 6, HORIZONTAL_ALIGNMENT_LEFT, true)
	tempo.position = Vector2(22, Lay.top() + 54)
	root.add_child(tempo)
	var by := H - Lay.bottom() - 86.0
	var v := UiKit.button("Voltar", Vector2(240, 74), false, 25)
	v.name = "MapaVoltar"
	v.position = Vector2(16, by)
	v.pressed.connect(func(): saida = "volta")
	root.add_child(v)
	bt_lutar = UiKit.button("Lutar!", Vector2(330, 80), true, 32)
	bt_lutar.name = "MapaLutar"
	bt_lutar.position = Vector2(554, by - 4)
	bt_lutar.visible = false
	bt_lutar.pressed.connect(func(): saida = "lutar")
	root.add_child(bt_lutar)
	bt_dev = UiKit.button("DEV: chegar já", Vector2(280, 66), false, 21)
	bt_dev.name = "MapaJa"
	bt_dev.position = Vector2(604, by + 4)
	bt_dev.visible = false
	bt_dev.pressed.connect(func(): Guilda.apressa(m))
	root.add_child(bt_dev)
	titulo.text = str(Guilda.MISSOES[m]["nome"])
	_enquadra(true)


func _ponto(k: float) -> Vector2:
	var alvo := clampf(k, 0.0, 1.0) * comp
	for i in pts.size() - 1:
		var d := pts[i].distance_to(pts[i + 1])
		if alvo <= d:
			return pts[i].lerp(pts[i + 1], alvo / maxf(0.001, d))
		alvo -= d
	return pts[-1]


## O mapa é mais alto que a janela em telas curtas: acompanha a equipe.
func _enquadra(ja := false) -> void:
	var alt := y1 - y0
	var p := _ponto(u)
	var y := y0 + (alt - TAM.y) * 0.5 if alt >= TAM.y else clampf(y0 + alt * 0.5 - p.y, y1 - TAM.y, y0)
	mapa.position.y = y if ja else lerpf(mapa.position.y, y, 0.08)


func _process(d: float) -> void:
	t += d
	if vivo:
		u = lerpf(u, Guilda.andou(m), minf(1.0, d * 3.0))
		var f := Guilda.falta(m)
		var chegou := f <= 0
		tempo.text = tr("Eles chegaram!") if chegou else tr("Chegam em %s") % Guilda.tempo(f)
		if chegou and not bt_lutar.visible:
			bt_lutar.visible = true
			UiKit.pop_in(bt_lutar)
			UiKit.pulse(bt_lutar)
			Sfx.play("fanfare", 1.2, -5.0)
			fx.sparkles(_ponto(1.0), Color("ffe08a"), 24, 120, 1.2)
			for a in heroes:
				a.celebrate(true)
				get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(a): a.celebrate(false))
		bt_dev.visible = not chegou and (OS.has_feature("dev") or GameData.args.has("dev"))
		anda = not chegou
	for a in heroes:
		a.anda = move_toward(a.anda, 0.42 if anda else 0.0, d * 2.0)
	if anda:
		rodou += d * 165.0
		if randf() < d * 5.0:
			var a: Node2D = heroes.pick_random()
			fx2.dust(a.position + Vector2(-24, 0), 1, 16, 15, 0.7)
	_enquadra()
	for n in [trilha, marca, faixa]:
		n.queue_redraw()
	for c in faixa.get_children():
		if c.has_meta("frente"):
			c.queue_redraw()


func _draw_trilha() -> void:
	var n := int(comp / 22.0)
	for i in n + 1:
		var k := float(i) / n
		if k > risco:
			break
		var p := _ponto(k)
		var foi := k <= u
		trilha.draw_circle(p, 9.0, Color(0.20, 0.09, 0.04, 0.9))
		trilha.draw_circle(p, 6.0, Color("ffd84a") if foi else Color("fff6e0"))
	# a bandeira do destino
	if risco > 0.98:
		var c := pts[-1]
		var r := 30.0 + 8.0 * sin(t * 4.0)
		trilha.draw_arc(c, r, 0, TAU, 40, Color(0.2, 0.05, 0.02, 0.8), 11.0, true)
		trilha.draw_arc(c, r, 0, TAU, 40, Color("ff5a3a"), 6.0, true)


func _draw_marca() -> void:
	var p := _ponto(u) + Vector2(0, -absf(sin(t * 7.0)) * 6.0 if anda else 0.0)
	var eq: Array = Guilda.viagem(m).get("equipe", ["kaia", "toras", "mirela"])
	marca.draw_circle(_ponto(u), 13, Color(0, 0, 0, 0.35))
	marca.draw_colored_polygon(PackedVector2Array([p + Vector2(-20, -40), p + Vector2(20, -40), p]), Color("3a1c12"))
	for i in [0, 2, 1]:
		var c := p + Vector2([-46.0, 0.0, 46.0][i], [-62.0, -76.0, -62.0][i])
		var cor: Color = Guilda.HEROIS[eq[i]]["cor"]
		marca.draw_circle(c, 37, Color("3a1c12"))
		marca.draw_circle(c, 33, cor.lightened(0.25))
		var a := PackedVector2Array()
		var uv := PackedVector2Array()
		for q in 32:
			var v := Vector2.from_angle(TAU * q / 32.0)
			a.append(c + v * 32.0)
			uv.append(Vector2(0.5, 0.5) + v * 0.48)
		marca.draw_colored_polygon(a, Color.WHITE, uv, Art.tex("gr_" + Guilda.look(str(eq[i]))))


## Uma camada do cenário repetida na horizontal, espelhada a cada volta para não ter emenda.
func _camada(ci: CanvasItem, nome: String, vel: float, alfa: float) -> void:
	var esc := ALT_FAIXA / 520.0
	var larg := 1000.0 * esc
	var topo := ALT_FAIXA - 1010.0 * esc
	var perto := smoothstep(0.35, 0.65, u)
	for q in [[CHAO_DE, 1.0], [int(CHAO_ATE[m]), perto]]:
		if q[1] <= 0.01:
			continue
		var tx := Art.tex("f%d_%s" % [q[0], nome])
		if tx == null:
			continue
		var des := rodou * vel
		var i := int(floor(des / larg))
		while i * larg - des < 900.0:
			var x := i * larg - des
			var r := Rect2(x, topo, larg + 1.0, 1080.0 * esc)
			if posmod(i, 2) == 1:
				r = Rect2(x, topo, -larg - 1.0, 1080.0 * esc)
			ci.draw_texture_rect(tx, r, false, Color(1, 1, 1, q[1] * alfa))
			i += 1


func _draw_faixa() -> void:
	faixa.draw_rect(Rect2(0, 0, 900, ALT_FAIXA), Color("6fb4e8"))
	_camada(faixa, "ceu", 0.06, 1.0)
	_camada(faixa, "meio", 0.30, 1.0)
	_camada(faixa, "chao", 1.0, 1.0)


func _abre() -> void:
	root.modulate.a = 0.0
	create_tween().tween_property(root, "modulate:a", 1.0, 0.2)


## A saída: o caminho se desenha até o destino e a equipe dá os primeiros passos.
func _sai() -> void:
	_abre()
	tempo.text = tr("Destino: %s") % tr(Guilda.MISSOES[m]["lugar"])
	risco = 0.0
	u = 0.0
	anda = false
	Sfx.play("whoosh", 0.8, -4.0)
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(v: float):
		if int(v * 14.0) != int(risco * 14.0):
			Sfx.play("tick", 0.9 + 0.6 * v, -6.0)
		risco = v, 0.0, 1.0, 1.25)
	await _ate(tw)
	risco = 1.0
	if saida == "":
		Sfx.play("drum")
		fx.ring(pts[-1], Color("ff7a4a"), 150, 12, 0.6)
	for a in heroes:
		a.celebrate(true)
	await _t(0.55)
	for a in heroes:
		a.celebrate(false)
	anda = true
	var t2 := create_tween()
	t2.tween_method(func(v: float): u = v, 0.0, 0.10, 1.5)
	await _ate(t2)


func _acompanha() -> String:
	vivo = true
	while saida == "" and is_inside_tree():
		await get_tree().process_frame
	return saida


## O último trecho, rápido, antes da luta. Um toque pula.
func _chega() -> void:
	_abre()
	for b in root.find_children("*", "Button", true, false):
		b.visible = false
	var toque := Control.new()
	toque.mouse_filter = Control.MOUSE_FILTER_STOP
	toque.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: saida = "x")
	root.add_child(toque)
	toque.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tempo.text = tr("Chegando: %s") % tr(Guilda.MISSOES[m]["lugar"])
	u = 0.72
	_enquadra(true)
	var tw := create_tween()
	tw.tween_method(func(v: float): u = v, 0.72, 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for q in 5:
		get_tree().create_timer(0.28 * q).timeout.connect(func(): Sfx.play("thud", 1.6, -14.0))
	await _ate(tw)
	anda = false
	Sfx.play("roar", 0.9, -5.0)
	fx.ring(pts[-1], Color("ff5a3a"), 190, 16, 0.5)
	await _t(0.45)


func _t(s: float) -> void:
	var t0 := t
	while saida == "" and t - t0 < s and is_inside_tree():
		await get_tree().process_frame


func _ate(tw: Tween) -> void:
	while tw.is_valid() and tw.is_running() and saida == "" and is_inside_tree():
		await get_tree().process_frame
	if tw.is_valid():
		tw.kill()
