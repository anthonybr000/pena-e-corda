extends CanvasLayer
## Cinemáticas curtas (2.5D): camadas de art/cine/ com paralaxe, câmera lenta, neve, luz e legenda.
## Toque completa a legenda e depois passa o plano; "Pular" encerra.
## Uso: await Cinema.toca(pai, "farol"). Ids: farol, caverna, parede, trono, fim100 (ver ids()).
##
## Cada plano: "c" = camadas do fundo para a frente [imagem, profundidade 0..1, ou -1 = presa no alto]; "cam" = [de, até], cada um
## [x, y, zoom] em pixels da imagem a partir do centro; "dur" = segundos; "txt" = legenda; "faz" = função
## _p_<nome>(plano) que põe bonecos e luzes; "som" = [[segundo, nome, tom, volume]...].
## As imagens são quadros de LADO pixels; as com transparência vêm recortadas e RECORTE diz de onde.

signal fim

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")
const Lay = preload("res://scripts/lay.gd")
const Actor = preload("res://scripts/actor.gd")
const Vibra = preload("res://scripts/vibra.gd")

const LADO := Vector2(832, 1728)
const LETRAS := 30.0            # por segundo
const NUCLEO := Rect2(896, 128, 128, 128)
const CAVALGA := 0.42           # segundos do fade entre planos

const RECORTE := {
	"farol1_meio": [0.0, 450.7, 1.3333],
	"farol1_frente": [0.0, 1372.0, 1.3333],
	"farol3_frente": [9.3, 1213.3, 1.3333],
	"trono1_meio": [0.0, 560.0, 1.3333],
	"trono1_frente": [0.0, 1420.0, 1.3333],
	"trono2_meio": [0.0, 296.0, 1.3333],
	"trono2_penas": [45.3, 1061.3, 1.3333],
	"trono3_corpo": [170.7, 708.0, 1.3333],
	"trono3_asa": [461.3, 797.3, 1.3333],
	"fim1_corpo": [0.0, 625.3, 1.3333],
	"fim2_meio": [393.3, 893.3, 1.3333],
	"fim3_montes": [0.0, 166.7, 1.3333],
	"fim3_meio": [0.0, 1169.3, 1.3333],
	"fim3_gente": [252.0, 968.0, 1.3333],
	"fim3_frente": [0.0, 0.0, 1.3333],
	"parede_frente": [188.0, 1398.7, 1.3333],
	"caverna1_meio": [0.0, 576.0, 1.3333],
	"caverna1_frente": [0.0, 1017.3, 1.3333],
	"caverna2_meio": [0.0, 0.0, 1.3333],
	"caverna2_frente": [0.0, 0.0, 1.3333],
}

const TITULOS := [["farol", "O farol apagado"], ["caverna", "A Caverna do Eco"], ["parede", "A parede de Teodor"], ["trono", "O Trono de Gelo"], ["fim100", "Amanhecer no cume"], ["festa", "A festa no castelo"], ["cinzas", "Pedravale em chamas"], ["tesouro", "A sala do tesouro"]]

const CENAS := {
	"farol": [
		{"c": [["farol1_fundo", 0.0], ["farol1_meio", 0.45], ["farol1_frente", 1.0]], "cam": [[-24, 150, 1.0], [10, -120, 1.13]], "dur": 6.4, "txt": "O farol. Três luas sem luz.", "faz": "farol1", "som": [[0.2, "whoosh", 0.42, -12.0], [1.0, "chime", 0.5, -14.0], [3.4, "whoosh", 0.36, -14.0]]},
		{"c": [["farol2_fundo", 0.2]], "cam": [[16, 260, 1.12], [-10, -150, 1.06]], "dur": 5.6, "txt": "Geada na escada. Aqui, na praia.", "faz": "farol2", "som": [[0.4, "ice", 0.7, -16.0], [2.6, "ice", 0.55, -18.0]]},
		{"c": [["farol3_fundo", 0.15], ["farol3_frente", 0.9]], "cam": [[0, -130, 1.0], [-26, 60, 1.16]], "dur": 7.0, "txt": "Celeste. Arch chegou tarde demais.", "faz": "farol3", "som": [[0.3, "whoosh", 0.4, -16.0], [1.4, "note2", 0.5, -8.0], [2.6, "note0", 0.5, -8.0]]},
		{"c": [["farol4_fundo", 0.2]], "cam": [[-34, -120, 1.10], [30, 60, 1.0]], "dur": 7.6, "txt": "Na parede, riscado às pressas.", "faz": "farol4", "som": [[4.9, "whoosh", 0.3, -8.0], [5.3, "drum", 0.5, -4.0]]},
	],
	"caverna": [
		{"c": [["caverna1_fundo", 0.0], ["caverna1_meio", 0.4], ["caverna1_frente", 1.0]], "cam": [[26, 130, 1.0], [-8, -60, 1.14]], "dur": 5.6, "txt": "Siga o vento até onde a terra abre a boca.", "faz": "caverna1", "som": [[0.2, "whoosh", 0.45, -10.0], [2.2, "whoosh", 0.38, -12.0], [4.0, "whoosh", 0.5, -14.0]]},
		{"c": [["caverna2_fundo", 0.1], ["caverna2_meio", 0.55], ["caverna2_frente", 1.0]], "cam": [[-10, -170, 1.12], [8, 110, 1.0]], "dur": 7.6, "txt": "A Caverna do Eco. Em algum lugar lá embaixo, Teodor guarda o sol.", "faz": "caverna2", "som": [[0.6, "note4", 0.5, -14.0], [1.9, "note2", 0.5, -16.0], [3.4, "chime", 0.45, -14.0], [5.2, "drum", 0.45, -9.0]]},
	],
	"parede": [
		{"c": [["parede_fundo", 0.1], ["parede_frente", 0.9]], "cam": [[0, 150, 1.0], [0, 60, 1.06]], "dur": 7.2, "txt": "Brasa. Gelo. Cristal.", "faz": "parede1", "som": [[0.2, "whoosh", 0.4, -14.0]]},
		{"c": [["parede_fundo", 0.1]], "cam": [[-26, 0, 1.10], [30, -20, 1.24]], "dur": 6.2, "txt": "Cada flecha deixa uma marca.", "faz": "parede2", "som": []},
		{"c": [["parede_fundo", 0.1]], "cam": [[0, 10, 1.12], [0, -20, 1.0]], "dur": 7.6, "txt": "O tiro mais forte cobra todas de uma vez.", "faz": "parede3", "som": []},
	],
	"trono": [
		{"c": [["trono1_fundo", 0.0], ["trono1_meio", 0.45], ["trono1_frente", 1.0]], "cam": [[20, 190, 1.0], [-6, -90, 1.14]], "dur": 6.4, "txt": "Doze anos depois, um Vigia volta ao cume.", "faz": "trono1", "som": [[0.1, "whoosh", 0.35, -8.0], [1.8, "whoosh", 0.3, -9.0], [2.4, "drum", 0.5, -10.0], [3.6, "whoosh", 0.4, -10.0], [4.4, "drum", 0.5, -8.0]]},
		{"c": [["trono2_fundo", 0.0], ["trono2_meio", 0.3], ["trono2_penas", 0.85]], "cam": [[0, 250, 1.24], [0, -70, 1.0]], "dur": 6.8, "txt": "Seis subiram. Um desceu.", "faz": "trono2", "som": [[0.3, "ice", 0.5, -12.0], [1.6, "chime", 0.4, -10.0], [3.6, "drum", 0.42, -7.0]]},
		{"c": [["trono3_fundo", 0.05]], "cam": [[0, -90, 1.62], [0, -30, 1.0]], "dur": 7.0, "txt": "A Sombra estava esperando.", "faz": "trono3", "som": [[0.4, "drum", 0.42, -8.0], [1.5, "drum", 0.42, -5.0], [2.3, "ice", 0.4, -4.0], [3.5, "whoosh", 0.28, -2.0], [3.7, "roar", 0.6, -4.0]]},
	],
	"fim100": [
		{"c": [["fim1_fundo", 0.0]], "cam": [[0, 60, 1.10], [0, -70, 1.0]], "dur": 7.0, "txt": "E a neve preta, enfim, ficou branca.", "faz": "fim1", "som": [[0.8, "chime", 0.45, -10.0], [2.2, "whoosh", 0.3, -8.0], [4.4, "chime", 0.6, -12.0]]},
		{"c": [["fim2_fundo", 0.1], ["fim2_meio", 0.7]], "cam": [[-20, -90, 1.0], [14, 50, 1.14]], "dur": 7.4, "txt": "Descansa, tio.", "faz": "fim2", "som": [[1.0, "note4", 0.5, -9.0], [2.2, "note2", 0.5, -9.0], [3.6, "note0", 0.5, -8.0]]},
		{"c": [["fim3_fundo", 0.0], ["fim3_montes", 0.12], ["fim3_meio", 0.45], ["fim3_gente", 0.5], ["fim3_frente", -1.0]], "cam": [[0, 180, 1.12], [0, -40, 1.0]], "dur": 8.6, "txt": "Pela primeira vez em doze anos, amanheceu quente no cume.", "faz": "fim3", "som": [[0.6, "note0", 1.0, -10.0], [1.3, "note2", 1.0, -10.0], [2.0, "note4", 1.0, -9.0], [3.0, "chime", 0.8, -8.0], [5.0, "chime", 1.0, -12.0]]},
	],
	"festa": [
		{"c": [["festa1_fundo", 0.0], ["festa1_meio", 0.4], ["festa1_frente", 1.0]], "cam": [[0, -170, 1.12], [0, 90, 1.0]], "dur": 6.8, "txt": "Alcor acendeu todas as janelas.", "faz": "festa1", "som": [[0.9, "whoosh", 1.3, -10.0], [1.5, "bomb", 1.7, -12.0], [2.7, "whoosh", 1.4, -10.0], [3.3, "bomb", 1.5, -12.0], [4.6, "bomb", 1.9, -13.0]]},
		{"c": [["festa2_fundo", 0.15]], "cam": [[-26, 150, 1.08], [22, 210, 1.22]], "dur": 7.6, "txt": "Uma noite inteira sem vigiar nada.", "faz": "festa2", "som": [[0.4, "fanfare", 1.0, -10.0], [2.4, "chime", 1.1, -10.0], [4.4, "chime", 1.3, -10.0]]},
		{"c": [["festa3_fundo", 0.0], ["festa3_meio", 0.5]], "cam": [[0, 60, 1.0], [30, -130, 1.12]], "dur": 7.6, "txt": "Longe dali, o degelo acordou mais alguém.", "faz": "festa3", "som": [[0.4, "whoosh", 0.35, -12.0], [2.6, "whoosh", 0.3, -4.0], [3.6, "whoosh", 0.28, -4.0], [4.8, "roar", 0.45, -5.0]]},
	],
	"cinzas": [
		{"c": [["cinzas_fundo", 0.0], ["cinzas_meio", 0.6]], "cam": [[-16, -120, 1.0], [12, 110, 1.14]], "dur": 6.8, "txt": "Pedravale.", "faz": "cinzas1", "som": [[0.2, "whoosh", 0.4, -8.0], [1.4, "fuse", 0.6, -10.0], [3.2, "fuse", 0.5, -10.0], [4.4, "drum", 0.45, -8.0]]},
		{"c": [["cinzas_fundo", 0.0], ["cinzas_meio", 0.6]], "cam": [[60, 190, 1.30], [-30, 170, 1.40]], "dur": 6.6, "txt": "O sino ainda balançava.", "faz": "cinzas2", "som": [[0.4, "chime", 0.4, -8.0], [2.2, "chime", 0.4, -11.0], [4.0, "chime", 0.4, -14.0]]},
	],
	"tesouro": [
		{"c": [["tesouro_fundo", 0.0], ["tesouro_meio", 0.7]], "cam": [[0, 40, 1.0], [0, 130, 1.26]], "dur": 6.8, "txt": "O ponto mais fundo da mina.", "faz": "tesouro1", "som": [[0.3, "thud", 0.7, -10.0], [1.5, "thud", 0.75, -11.0], [2.7, "thud", 0.7, -12.0], [4.2, "chime", 0.4, -12.0]]},
		{"c": [["tesouro_fundo", 0.05], ["tesouro_ouro", 0.7]], "cam": [[0, 330, 1.20], [0, 160, 1.0]], "dur": 8.0, "txt": "Os ladrões esconderam o ouro. O fungo gostou do esconderijo.", "faz": "tesouro2", "som": [[0.8, "coin", 0.8, -12.0], [2.4, "drum", 0.42, -7.0], [2.7, "drum", 0.38, -9.0], [4.0, "drum", 0.42, -5.0], [4.3, "drum", 0.38, -7.0], [5.4, "roar", 0.4, -6.0]]},
	],
}

var id := ""
var planos: Array = []
var n := -1                    # plano atual
var t := 0.0                   # tempo no plano
var dur := 6.0
var H := 1600.0
var janela := Rect2()          # o que se vê entre as duas faixas
var _indo := false
var _saindo := false
var _sons: Array = []
var _musica := ""
var _txt := ""
var _letra := 0

var palco: Node2D
var preto: ColorRect
var faixa_a: ColorRect
var faixa_b: ColorRect
var legenda: Label
var pular: Button
var _camadas: Array = []       # [Node2D, profundidade]
var _cada: Array = []          # funções chamadas a cada quadro: f.call(t, delta)


static func tem(quem: String) -> bool:
	return CENAS.has(quem)


## [[id, título], ...] para o menu de rever.
static func ids() -> Array:
	return TITULOS


static func toca(pai: Node, quem: String) -> void:
	if not tem(quem):
		return
	var c = load("res://scripts/cinema.gd").new()
	c.id = quem
	pai.add_child(c)
	await c.fim
	c.queue_free()


func _ready() -> void:
	layer = 92
	process_mode = Node.PROCESS_MODE_ALWAYS
	planos = CENAS[id]
	H = Lay.h()
	var alto := 84.0 + Lay.top()
	var baixo := (250.0 if H > 1750.0 else 214.0) + Lay.bottom()
	janela = Rect2(0, alto, Lay.W, H - alto - baixo)
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	fundo.size = Vector2(Lay.W, H)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	fundo.gui_input.connect(_toque)
	add_child(fundo)
	palco = Node2D.new()
	add_child(palco)
	preto = _ret(Rect2(0, 0, Lay.W, H), Color.BLACK)
	faixa_a = _ret(Rect2(0, -alto, Lay.W, alto), Color.BLACK)
	faixa_b = _ret(Rect2(0, H, Lay.W, baixo), Color.BLACK)
	legenda = Label.new()
	legenda.position = Vector2(60, H - baixo + 18)
	legenda.size = Vector2(Lay.W - 120, baixo - 36 - Lay.bottom())
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legenda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ls := LabelSettings.new()
	ls.font = UiKit.body_font()
	ls.font_size = UiKit.fs(36)
	ls.font_color = Color("f6ecd6")
	ls.line_spacing = 6
	legenda.label_settings = ls
	add_child(legenda)
	pular = Button.new()
	pular.name = "Pular"
	pular.text = tr("Pular")
	pular.flat = true
	pular.focus_mode = Control.FOCUS_NONE
	pular.add_theme_font_override("font", UiKit.body_font())
	pular.add_theme_font_size_override("font_size", UiKit.fs(17))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		pular.add_theme_color_override(k, Color(1, 0.96, 0.86, 0.62))
	pular.custom_minimum_size = Vector2(150, 72)
	pular.position = Vector2(Lay.W - 166, alto - 78)
	pular.modulate.a = 0.0
	pular.pressed.connect(_encerra)
	add_child(pular)
	_musica = Sfx._wanted_music
	Sfx.play_music("calm")
	var tw := create_tween().set_parallel()
	tw.tween_property(faixa_a, "position:y", 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(faixa_b, "position:y", H - baixo, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(pular, "modulate:a", 1.0, 0.6).set_delay(1.2)
	_abre(0)


func _ret(r: Rect2, c: Color) -> ColorRect:
	var q := ColorRect.new()
	q.color = c
	q.position = r.position
	q.size = r.size
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(q)
	return q


# ======================= planos =======================

func _abre(i: int) -> void:
	n = i
	t = 0.0
	_cada.clear()
	_camadas.clear()
	for c in palco.get_children():
		c.queue_free()
	var p: Dictionary = planos[i]
	dur = float(p["dur"])
	_txt = tr(str(p["txt"]))
	_letra = 0
	legenda.text = _txt
	_equilibra()
	legenda.visible_characters = 0
	legenda.modulate.a = 1.0
	# a leitura nunca é cortada: no mínimo o tempo das letras e mais dois segundos
	dur = maxf(dur, 1.1 + _txt.length() / LETRAS + 2.2)
	_sons = (p["som"] as Array).duplicate()
	for c in p["c"]:
		_camada(str(c[0]), float(c[1]))
	if p.has("faz"):
		call("_p_" + str(p["faz"]))
	_filma()
	preto.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(preto, "color:a", 0.0, CAVALGA + (0.5 if i == 0 else 0.0))


## Linhas de tamanho parecido: nada de uma palavra sozinha embaixo.
func _equilibra() -> void:
	var f := legenda.label_settings.font
	var fs := legenda.label_settings.font_size
	var larg := Lay.W - 110.0
	var alt := f.get_multiline_string_size(_txt, HORIZONTAL_ALIGNMENT_CENTER, larg, fs).y
	if alt > fs * 1.9:
		while larg > 300.0 and f.get_multiline_string_size(_txt, HORIZONTAL_ALIGNMENT_CENTER, larg - 20.0, fs).y <= alt:
			larg -= 20.0
		larg += 12.0
	legenda.size.x = larg
	legenda.position.x = (Lay.W - larg) * 0.5


## Uma imagem inteira vira uma camada; os filhos dela usam pixels da imagem, com (0,0) no centro.
func _camada(img: String, fundura: float) -> Node2D:
	var q := Node2D.new()
	q.name = img
	palco.add_child(q)
	if img != "":
		q.add_child(_figura(img))
	_camadas.append([q, fundura, img])
	return q


func _figura(img: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = "img"
	s.texture = Art.tex("cine/" + img)
	s.centered = false
	s.position = -LADO * 0.5
	if RECORTE.has(img):
		var r: Array = RECORTE[img]
		s.position += Vector2(r[0], r[1])
		s.scale = Vector2(r[2], r[2])
	elif s.texture:
		s.scale = LADO / s.texture.get_size()
	return s


func _acha(img: String) -> Node2D:
	for c in _camadas:
		if c[2] == img:
			return c[0]
	return palco


## Câmera: anda devagar de um ponto a outro; o fundo anda menos e cresce menos que a frente.
func _filma() -> void:
	var p: Dictionary = planos[n]
	var k := clampf(t / dur, 0.0, 1.0)
	k = lerpf(k, k * k * (3.0 - 2.0 * k), 0.65)
	var a: Array = p["cam"][0]
	var b: Array = p["cam"][1]
	var foco := Vector2(lerpf(a[0], b[0], k), lerpf(a[1], b[1], k))
	var meio := Vector2(float(a[0]) + float(b[0]), float(a[1]) + float(b[1])) * 0.5
	var z := lerpf(a[2], b[2], k)
	var base := maxf(janela.size.x * 1.07 / LADO.x, janela.size.y * 1.05 / LADO.y)
	var c := janela.get_center()
	for q in _camadas:
		var d: float = q[1]
		if d < 0.0:
			# presa no alto da janela (gelo que pende da beirada), só cresce um pouco
			var se := base * lerpf(1.06, 1.0, k)
			(q[0] as Node2D).scale = Vector2(se, se)
			(q[0] as Node2D).position = Vector2(c.x + 10.0 * sin(t * 0.3), janela.position.y + LADO.y * 0.5 * se - 6.0)
			continue
		var s: float = base * (1.0 + (z - 1.0) * lerpf(0.55, 1.5, d) + 0.03 * d)
		var f := meio + (foco - meio) * lerpf(0.5, 1.45, d)
		# nunca mostra a borda da imagem
		var fx := maxf(0.0, LADO.x * 0.5 - janela.size.x * 0.5 / s)
		var fy := maxf(0.0, LADO.y * 0.5 - janela.size.y * 0.5 / s)
		f = Vector2(clampf(f.x, -fx, fx), clampf(f.y, -fy, fy))
		(q[0] as Node2D).scale = Vector2(s, s)
		(q[0] as Node2D).position = c - f * s


func _process(delta: float) -> void:
	if n < 0 or _saindo:
		return
	delta = minf(delta, 0.1)
	t += delta
	while not _sons.is_empty() and t >= float(_sons[0][0]):
		var s: Array = _sons.pop_front()
		Sfx.play(str(s[1]), float(s[2]), float(s[3]))
	var ate := int(maxf(0.0, t - 0.7) * LETRAS)
	if legenda.visible_characters >= 0 and legenda.visible_characters < _txt.length():
		legenda.visible_characters = mini(_txt.length(), maxi(ate, legenda.visible_characters))
		if legenda.visible_characters > _letra + 2:
			_letra = legenda.visible_characters
			Sfx.play("tick", 1.5, -26.0)
	for f in _cada:
		f.call(t, delta)
	_filma()
	if t >= dur and not _indo:
		_passa()


func _toque(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_avanca()


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	if e.is_action("ui_cancel"):
		_encerra()
	elif e.is_action("ui_accept"):
		_avanca()
	get_viewport().set_input_as_handled()


func _avanca() -> void:
	if _indo or _saindo or t < 0.35:
		return
	if legenda.visible_characters < _txt.length():
		legenda.visible_characters = _txt.length()
		return
	_passa()


func _passa() -> void:
	if _indo or _saindo:
		return
	if n + 1 >= planos.size():
		_encerra()
		return
	_indo = true
	var tw := create_tween()
	tw.tween_property(preto, "color:a", 1.0, CAVALGA)
	tw.parallel().tween_property(legenda, "modulate:a", 0.0, CAVALGA * 0.7)
	await tw.finished
	_indo = false
	if not _saindo:
		_abre(n + 1)


func _encerra() -> void:
	if _saindo:
		return
	_saindo = true
	pular.disabled = true
	var tw := create_tween().set_parallel()
	tw.tween_property(preto, "color:a", 1.0, 0.45)
	tw.tween_property(legenda, "modulate:a", 0.0, 0.3)
	tw.tween_property(pular, "modulate:a", 0.0, 0.2)
	await tw.finished
	for c in palco.get_children():
		c.queue_free()
	if _musica != "" and _musica != "calm":
		Sfx.play_music(_musica)
	fim.emit()


# ======================= apoio: luz, partículas, bonecos =======================

static var _soma: CanvasItemMaterial


static func soma() -> CanvasItemMaterial:
	if _soma == null:
		_soma = CanvasItemMaterial.new()
		_soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _soma


## Clarão redondo e macio preso numa camada (p e raio em pixels da imagem). Devolve o nó para animar.
func _luz(em: Node2D, p: Vector2, raio: float, cor: Color, achata := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Art.tex("fx_atlas")
	s.region_enabled = true
	s.region_rect = NUCLEO
	s.position = p
	s.scale = Vector2(raio, raio * achata) / 64.0
	s.modulate = cor
	s.material = soma()
	em.add_child(s)
	return s


## Mancha escura e macia (sombra no chão).
func _mancha(em: Node2D, p: Vector2, r: Vector2, alfa := 0.45) -> Sprite2D:
	var s := _luz(em, p, r.x, Color(0.03, 0.03, 0.10, alfa), r.y / r.x)
	s.material = null
	return s


## Feixe de luz: um leque com alfa que some na ponta. a = origem, b e c = os dois cantos de longe.
func _feixe(em: Node2D, a0: Vector2, a1: Vector2, b1: Vector2, b0: Vector2, cor: Color) -> Polygon2D:
	var g := Polygon2D.new()
	var pts := PackedVector2Array()
	var cores := PackedColorArray()
	var idx := []
	const COLS := [[0.0, 0.0], [0.28, 0.75], [0.5, 1.0], [0.72, 0.75], [1.0, 0.0]]
	const LINS := [[0.0, 1.0], [0.45, 0.6], [1.0, 0.0]]
	for l in LINS:
		for c in COLS:
			pts.append(a0.lerp(a1, c[0]).lerp(b0.lerp(b1, c[0]), l[0]))
			cores.append(Color(cor, cor.a * c[1] * l[1]))
	for y in LINS.size() - 1:
		for x in COLS.size() - 1:
			var i := y * COLS.size() + x
			idx.append(PackedInt32Array([i, i + 1, i + COLS.size() + 1, i + COLS.size()]))
	g.polygon = pts
	g.vertex_colors = cores
	g.polygons = idx
	g.material = soma()
	em.add_child(g)
	return g


## Partículas sem memória: a posição sai só do tempo. Um nó desenha todas num lote.
class Chuvisco extends Node2D:
	var tex: Texture2D
	var modo := "neve"
	var qtd := 60
	var area := Rect2()
	var cor := Color.WHITE
	var cor2 := Color.WHITE
	var vel := Vector2(30, 90)
	var tam := Vector2(3, 9)
	var balanco := 26.0
	var forca := 1.0
	var vira := 0.0           # 0..1: cor -> cor2 (neve preta que clareia)
	var tt := 0.0
	var reg := Rect2(896, 128, 128, 128)

	func _process(d: float) -> void:
		tt += d
		queue_redraw()

	func _h(i: int, k: float) -> float:
		return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.0)

	func _draw() -> void:
		if forca <= 0.01:
			return
		var w := area.size.x
		var h := area.size.y
		for i in qtd:
			var prof := 0.35 + 0.65 * _h(i, 1.0)
			var s := lerpf(tam.x, tam.y, prof * prof)
			var x := _h(i, 2.0) * w + vel.x * prof * tt + sin(tt * (0.6 + _h(i, 3.0)) + i) * balanco * prof
			var y := _h(i, 4.0) * h + vel.y * prof * tt
			var p := area.position + Vector2(fposmod(x, w), fposmod(y, h))
			var c := cor.lerp(cor2, clampf(vira * 1.6 - _h(i, 5.0) * 0.6, 0.0, 1.0))
			c.a *= forca * (0.45 + 0.55 * prof)
			match modo:
				"poeira":
					c.a *= 0.5 + 0.5 * sin(tt * (0.7 + 1.3 * _h(i, 6.0)) + i * 2.0)
				"brasa":
					c.a *= 1.0 - (p.y - area.position.y) / h if vel.y > 0.0 else clampf((p.y - area.position.y) / h * 1.6, 0.0, 1.0)
			if modo == "vento":
				# riscos compridos que passam deitados
				var L := s * 26.0
				draw_set_transform(p, vel.angle(), Vector2.ONE)
				draw_texture_rect_region(tex, Rect2(-L, -s, L * 2.0, s * 2.0), reg, c)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_texture_rect_region(tex, Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), reg, c)


## Neve, poeira, brasa ou vento na janela inteira (fora das camadas).
func _chuvisco(modo: String, qtd: int, cor: Color, vel: Vector2, tam: Vector2, junto := false, balanco := 26.0) -> Chuvisco:
	var q := Chuvisco.new()
	q.tex = Art.tex("fx_atlas")
	q.modo = modo
	q.qtd = maxi(8, int(qtd * clampf(GameData.fx_mult(), 0.5, 1.2)))
	q.area = janela.grow(40)
	q.cor = cor
	q.cor2 = cor
	q.vel = vel
	q.tam = tam
	q.balanco = balanco
	if junto:
		q.material = soma()
	palco.add_child(q)
	return q


## Quem anda de costas: tirinha de três passos (cine/costas_<quem>), pé em p, altura h (pixels da imagem).
func _costas(em: Node2D, quem: String, p: Vector2, h: float, tom := Color.WHITE) -> Node2D:
	var raiz := Node2D.new()
	raiz.position = p
	em.add_child(raiz)
	_mancha(raiz, Vector2(0, -3), Vector2(h * 0.46, h * 0.13), 0.8)
	var s := Sprite2D.new()
	s.name = "boneco"
	s.texture = Art.tex("cine/costas_" + quem)
	s.hframes = 3
	s.frame = 1
	s.centered = false
	var q := s.texture.get_size() if s.texture else Vector2(300, 100)
	# a ponta do arco desce mais que os pés: o pé é que fica no chão
	s.offset = Vector2(-q.x / 6.0, -q.y * {"arch": 0.945, "bram": 0.95}.get(quem, 0.99))
	s.scale = Vector2(h, h) / q.y
	s.modulate = tom
	raiz.add_child(s)
	return raiz


## Passos: balança, troca o quadro e segue de a até b encolhendo de e0 a e1.
func _anda(raiz: Node2D, a: Vector2, b: Vector2, e0: float, e1: float, ritmo: float, fase := 0.0, t0 := 0.0, t1 := -1.0) -> void:
	var s: Sprite2D = raiz.get_node("boneco")
	var fim_ := t1 if t1 > 0.0 else dur
	_cada.append(func(tt: float, _d: float):
		var k := clampf((tt - t0) / maxf(0.1, fim_ - t0), 0.0, 1.0)
		raiz.position = a.lerp(b, k)
		var e := lerpf(e0, e1, k)
		raiz.scale = Vector2(e, e)
		var andando := tt > t0 and tt < fim_
		var f := fposmod(tt * ritmo + fase, 1.0)
		s.frame = ([0, 1, 2, 1][int(f * 4.0)]) if andando else 1
		s.position.y = -absf(sin(f * TAU)) * 5.0 if andando else 0.0
		s.rotation = sin(f * TAU) * 0.022 if andando else 0.0
		s.skew = 0.03 * sin(tt * 2.3 + fase * 5.0))


## Boneco do jogo em cena (de lado). altura em pixels da imagem.
func _boneco(em: Node2D, look: String, p: Vector2, escala: float, olha: float, tom := Color.WHITE) -> Node2D:
	var a = Actor.new()
	a.look = look
	a.position = p
	a.scale = Vector2(escala, escala)
	a.face = olha
	a.modulate = tom
	em.add_child(a)
	return a


## Curva suave 0..1 entre dois instantes.
static func _s(x: float, a: float, b: float) -> float:
	var k := clampf((x - a) / maxf(0.001, b - a), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


# ======================= farol =======================

func _p_farol1(_x := 0) -> void:
	var ceu := _acha("farol1_fundo")
	var chao := _acha("farol1_meio")
	# o sol se põe: brilho largo que vai perdendo força
	var sol := _luz(ceu, Vector2(-246, 142), 300, Color(1.0, 0.66, 0.34, 0.55))
	var glo := _luz(ceu, Vector2(-246, 142), 620, Color(1.0, 0.42, 0.30, 0.30), 0.6)
	_cada.append(func(tt: float, _d: float):
		var k := 1.0 - 0.45 * _s(tt, 0.0, dur)
		sol.modulate.a = (0.52 + 0.05 * sin(tt * 1.7)) * k
		glo.modulate.a = 0.30 * k)
	# geada que sobe pela torre: um clarão frio que respira na base
	var frio := _luz(chao, Vector2(52, 96), 150, Color(0.45, 0.75, 1.0, 0.0), 0.75)
	_cada.append(func(tt: float, _d: float): frio.modulate.a = 0.34 * _s(tt, 0.6, 4.0) * (0.85 + 0.15 * sin(tt * 2.6)))
	var a := _costas(chao, "arch", Vector2(-70, 560), 250.0, Color(1.0, 0.86, 0.92))
	_anda(a, Vector2(-86, 640), Vector2(-14, 370), 1.0, 0.52, 1.25)
	var l := _costas(chao, "lobo", Vector2(40, 590), 176.0, Color(1.0, 0.88, 0.95))
	_anda(l, Vector2(66, 668), Vector2(58, 392), 1.0, 0.52, 1.7, 0.35)
	var q := _chuvisco("poeira", 46, Color(0.78, 0.88, 1.0, 0.8), Vector2(-26, 16), Vector2(4, 9), true)
	q.balanco = 40.0


func _p_farol2(_x := 0) -> void:
	var c := _acha("farol2_fundo")
	# luz do poente entrando pelas janelas
	var f1 := _feixe(c, Vector2(-330, -520), Vector2(-150, -500), Vector2(420, 260), Vector2(120, 420), Color(1.0, 0.70, 0.52, 0.42))
	var f2 := _feixe(c, Vector2(140, 330), Vector2(370, 340), Vector2(60, 930), Vector2(-330, 900), Color(1.0, 0.66, 0.50, 0.32))
	_cada.append(func(tt: float, _d: float):
		f1.modulate.a = 0.85 + 0.15 * sin(tt * 0.9)
		f2.modulate.a = 0.80 + 0.20 * sin(tt * 1.1 + 2.0))
	# Arch e o lobo sobem os degraus (o boneco do jogo, de lado)
	var grupo := Node2D.new()
	grupo.modulate = Color(0.78, 0.76, 0.98)
	c.add_child(grupo)
	# topo dos degraus na imagem, da direita para a esquerda
	var trilha := [Vector2(520, 60), Vector2(369, 28), Vector2(203, -14), Vector2(52, -55), Vector2(-94, -104), Vector2(-244, -162), Vector2(-405, -240), Vector2(-540, -310)]
	var onde := func(k: float) -> Vector2:
		var f := clampf(k, 0.0, 0.999) * (trilha.size() - 1)
		var i := int(f)
		# sobe em degraus: anda no plano e salta no fim
		var u := f - i
		var p: Vector2 = trilha[i].lerp(trilha[i + 1], u)
		p.y = lerpf(trilha[i].y, trilha[i + 1].y, _s(u, 0.35, 0.75))
		return p
	var lobo := _boneco(grupo, "lobinho", Vector2.ZERO, 0.74, 1.0)
	var arch := _boneco(grupo, "arch", Vector2.ZERO, 0.92, -1.0)
	arch.pull = 0.0
	_cada.append(func(tt: float, _d: float):
		arch.position = onde.call(0.02 + 0.60 * tt / dur)
		lobo.position = onde.call(0.22 + 0.62 * tt / dur)
		lobo.position.y += 6.0)
	var g := _chuvisco("neve", 34, Color(0.86, 0.94, 1.0, 0.8), Vector2(6, 62), Vector2(4, 10))
	g.balanco = 14.0


func _p_farol3(_x := 0) -> void:
	var c := _acha("farol3_fundo")
	var fr := _acha("farol3_frente")
	# luz fria da janela, com poeira
	var f := _feixe(c, Vector2(-420, -560), Vector2(-250, -600), Vector2(190, 330), Vector2(-250, 380), Color(0.62, 0.76, 1.0, 0.42))
	var cel := _luz(c, Vector2(-120, 250), 260, Color(0.55, 0.70, 1.0, 0.22), 0.55)
	_cada.append(func(tt: float, _d: float):
		f.modulate.a = 0.7 + 0.3 * _s(tt, 0.4, 3.0) + 0.05 * sin(tt * 1.3)
		cel.modulate.a = 0.20 + 0.10 * _s(tt, 1.0, 4.0))
	# a lente apagada devolve um último reflexo do poente
	var refl := _luz(c, Vector2(82, -260), 70, Color(1.0, 0.72, 0.5, 0.0))
	_cada.append(func(tt: float, _d: float):
		var k := _s(tt, 0.8, 1.8) * (1.0 - _s(tt, 2.4, 4.2))
		refl.modulate.a = 0.55 * k
		refl.position = Vector2(60 + 50 * _s(tt, 0.8, 4.2), -300 + 90 * _s(tt, 0.8, 4.2)))
	# Arch e o lobo param na porta: chegam de baixo e baixam a cabeça
	_cada.append(func(tt: float, _d: float):
		var im: Sprite2D = fr.get_node("img")
		im.rotation = 0.012 * sin(tt * 1.1)
		fr.modulate = Color(0.92, 0.92, 1.0).lerp(Color(0.74, 0.76, 0.95), _s(tt, 0.0, 2.5)))
	_chuvisco("poeira", 40, Color(0.85, 0.92, 1.0, 0.75), Vector2(-5, 9), Vector2(3, 8), true, 22.0)


func _p_farol4(_x := 0) -> void:
	var c := _acha("farol4_fundo")
	# o lampião treme
	var l1 := _luz(c, Vector2(-206, 650), 430, Color(1.0, 0.58, 0.24, 0.42))
	var l2 := _luz(c, Vector2(-206, 672), 96, Color(1.0, 0.82, 0.5, 0.75))
	var treme := {"v": 1.0}
	_cada.append(func(tt: float, _d: float):
		var susto := 1.0 - 0.72 * _s(tt, 4.7, 5.1) + 0.45 * _s(tt, 6.2, 7.0)      # a chama encolhe quando ela aparece
		treme.v = (0.88 + 0.08 * sin(tt * 9.0) + 0.05 * sin(tt * 23.0 + 1.0)) * susto
		l1.modulate.a = 0.42 * treme.v
		l2.modulate.a = 0.75 * treme.v
		c.get_node("img").modulate = Color.WHITE.lerp(Color(0.72, 0.72, 0.92), 1.0 - susto))
	# a frase, riscada na pedra letra por letra
	var r := Riscado.new()
	r.texto = tr("“Ele usa a voz de quem perdemos.”")
	r.fonte = UiKit.bold_font()
	# no alto da janela, qualquer que seja a altura da tela
	r.position = Vector2(-300, maxf(-560.0, 150.0 - janela.size.y * 0.5 / (janela.size.x * 1.07 / LADO.x)))
	r.largura = 600.0
	c.add_child(r)
	c.move_child(r, 1)
	var ouvido := {"n": 0}
	_cada.append(func(tt: float, _d: float):
		r.k = clampf((tt - 0.5) / 3.4, 0.0, 1.0)
		r.queue_redraw()
		var i := int(r.k * 13.0)
		if i > ouvido.n:
			ouvido.n = i
			Sfx.play("tick", randf_range(0.55, 0.75), -13.0))
	# a sombra que se solta da escada
	var vao := Node2D.new()
	vao.position = Vector2(236, 480)
	c.add_child(vao)
	var fumo: Array = []
	for i in 5:
		var m := _mancha(vao, Vector2(0, 0), Vector2(190, 230), 0.0)
		m.modulate = Color(0.03, 0.02, 0.07, 0.0)
		fumo.append(m)
	var corpo := Node2D.new()
	vao.add_child(corpo)
	# o mesmo vulto do cume, quase só contorno
	var vulto := _figura("fim1_corpo")
	vulto.position = vulto.position * 0.66 + Vector2(0, -76)
	vulto.scale *= 0.66
	vulto.modulate = Color(0.56, 0.52, 0.66)
	# as asas somem em fumaça nas pontas
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tCOLOR.a *= smoothstep(0.02, 0.26, UV.x) * smoothstep(0.02, 0.26, 1.0 - UV.x) * smoothstep(0.0, 0.22, 1.0 - UV.y);\n}\n"
	vulto.material = sm
	corpo.add_child(vulto)
	# contorno frio por trás, para o vulto se destacar do breu
	var aura := _luz(vao, Vector2.ZERO, 420, Color(0.34, 0.24, 0.85, 0.0), 1.25)
	vao.move_child(aura, 0)
	var olhos := OlhosBrancos.new()
	olhos.position = Vector2(0, -150)
	olhos.scale = Vector2(0.80, 0.80)
	corpo.add_child(olhos)
	_cada.append(func(tt: float, _d: float):
		var e := _s(tt, 4.0, 5.6)
		corpo.position = Vector2(lerpf(170, -30, e) + 6.0 * sin(tt * 1.6), lerpf(60, 0, e))
		corpo.scale = Vector2(1.0, 1.0) * lerpf(0.8, 1.12, e)
		corpo.modulate.a = _s(tt, 4.0, 4.9)
		aura.position = corpo.position + Vector2(10, -20)
		aura.modulate.a = 0.22 * _s(tt, 4.2, 5.4)
		olhos.abre = _s(tt, 5.2, 5.5) * (1.0 - _s(fmod(tt, 9.0), 6.35, 6.4) + _s(fmod(tt, 9.0), 6.45, 6.55))
		olhos.queue_redraw()
		for i in fumo.size():
			var a := TAU * i / fumo.size() + tt * 0.5
			fumo[i].position = corpo.position + Vector2(cos(a) * 90.0, sin(a) * 150.0)
			fumo[i].modulate.a = 0.45 * corpo.modulate.a)


## Texto raspado na parede: risco claro com sombra fina, e um ponto de brilho onde a ponta passa.
class Riscado extends Node2D:
	var texto := ""
	var fonte: Font
	var largura := 600.0
	var k := 0.0
	var tam := 66
	var _linhas: Array = []

	func _quebra() -> void:
		var linha := ""
		var palavras := texto.split(" ")
		if palavras.size() <= 2 and texto.length() > 9:
			# chinês e japonês não têm espaço
			palavras = PackedStringArray()
			for ch in texto:
				palavras.append(ch)
			for ch in palavras:
				if fonte.get_string_size(linha + ch, 0, -1, tam).x > largura and linha != "":
					_linhas.append(linha)
					linha = ""
				linha += ch
			_linhas.append(linha)
			return
		for p in palavras:
			var q := p if linha == "" else linha + " " + p
			if fonte.get_string_size(q, 0, -1, tam).x > largura and linha != "":
				_linhas.append(linha)
				q = p
			linha = q
		_linhas.append(linha)

	func _draw() -> void:
		if _linhas.is_empty():
			_quebra()
		var total := 0
		for l in _linhas:
			total += l.length()
		var ate := k * total
		var y := 0.0
		var i := 0
		for li in _linhas.size():
			var l: String = _linhas[li]
			var x := (largura - fonte.get_string_size(l, 0, -1, tam).x) * 0.5
			for ch in l:
				var a := clampf(ate - i, 0.0, 1.0)
				var w := fonte.get_string_size(ch, 0, -1, tam).x
				if a > 0.0:
					# cada letra um pouco torta, como quem risca com pressa
					var h := fposmod(sin(i * 12.9) * 4375.5, 1.0) - 0.5
					var p := Vector2(x, y + h * 9.0)
					draw_set_transform(p, h * 0.13, Vector2(1.0, 1.0 + h * 0.10))
					# pedra recém-raspada: risco claro, com a sombra fina da borda do corte
					draw_string(fonte, Vector2(-2.0, -2.5), ch, 0, -1, tam, Color(0.06, 0.03, 0.10, 0.80 * a))
					draw_string(fonte, Vector2(1.5, 2.5), ch, 0, -1, tam, Color(0.10, 0.06, 0.14, 0.45 * a))
					draw_string(fonte, Vector2.ZERO, ch, 0, -1, tam, Color(Color("e8dcc4"), a))
					if a < 1.0:
						draw_circle(Vector2(w * a, -tam * 0.35 * a), 5.0, Color(1.0, 0.9, 0.7, 0.9))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				x += w
				i += 1
			y += tam * 1.28


## Os dois olhos da Sombra: rasgos brancos com halo. abre 0..1.
class OlhosBrancos extends Node2D:
	var abre := 0.0
	var halo := 1.0
	const FORMA := [Vector2(-46, -20), Vector2(-18, -4), Vector2(-10, 8), Vector2(-26, 14), Vector2(-44, 2)]

	func _draw() -> void:
		if abre <= 0.01:
			return
		var at := Art.tex("fx_atlas")
		for q in [-1.0, 1.0]:
			var c := Vector2(28.0 * q, 0)
			var r := 62.0 * halo
			draw_texture_rect_region(at, Rect2(c - Vector2(r, r * 0.7), Vector2(r * 2.0, r * 1.4)), Rect2(896, 128, 128, 128), Color(0.62, 0.55, 1.0, 0.75 * abre))
			var pts := PackedVector2Array()
			for v in FORMA:
				pts.append(Vector2(v.x * -q, (v.y - 1.0) * abre + 1.0))
			draw_colored_polygon(pts, Color(1, 1, 1, minf(1.0, abre * 1.5)))


# ======================= caverna =======================

func _p_caverna1(_x := 0) -> void:
	var ceu := _acha("caverna1_fundo")
	var c := _acha("caverna1_meio")
	var fr := _acha("caverna1_frente")
	# o capim da frente nasce abaixo da janela, na sombra
	fr.get_node("img").position.y += 300.0
	fr.modulate = Color(0.60, 0.56, 0.62)
	# o hálito da caverna: um brilho de cristal que vai e vem lá dentro
	var h := _luz(c, Vector2(-4, 130), 190, Color(0.25, 0.85, 0.95, 0.2), 0.7)
	_cada.append(func(tt: float, _d: float):
		h.modulate.a = 0.16 + 0.12 * sin(tt * 1.5)
		ceu.get_node("img").position.x = -LADO.x * 0.5 + 10.0 * sin(tt * 0.2)
		# o capim da frente deita no vento
		var im: Sprite2D = fr.get_node("img")
		im.skew = 0.030 * sin(tt * 1.9) + 0.014 * sin(tt * 4.3 + 1.0))
	var a := _costas(c, "arch", Vector2.ZERO, 250.0)
	_anda(a, Vector2(136, 760), Vector2(24, 420), 0.86, 0.36, 1.25)
	var l := _costas(c, "lobo", Vector2.ZERO, 176.0)
	_anda(l, Vector2(250, 742), Vector2(66, 416), 0.86, 0.36, 1.7, 0.3)
	var v := _chuvisco("vento", 9, Color(1.0, 0.98, 0.88, 0.30), Vector2(620, 60), Vector2(2.0, 4.0))
	v.balanco = 0.0
	var p := _chuvisco("poeira", 34, Color(1.0, 0.92, 0.62, 0.9), Vector2(240, 14), Vector2(2, 5))
	p.balanco = 60.0


func _p_caverna2(_x := 0) -> void:
	var fundo := _acha("caverna2_fundo")
	var c := _acha("caverna2_meio")
	# o sol guardado lá embaixo: pulsa como um coração
	var sol := _luz(fundo, Vector2(-10, 150), 230, Color(1.0, 0.64, 0.20, 0.5))
	var sol2 := _luz(fundo, Vector2(-10, 150), 90, Color(1.0, 0.86, 0.5, 0.6))
	var dia := _feixe(c, Vector2(-420, -900), Vector2(-190, -900), Vector2(330, 480), Vector2(-120, 560), Color(1.0, 0.93, 0.74, 0.36))
	var luzes := []
	for q in [[Vector2(-316, 380), 130.0, Color(0.2, 0.85, 1.0)], [Vector2(290, 330), 140.0, Color(0.95, 0.4, 1.0)], [Vector2(-300, 520), 90.0, Color(0.2, 1.0, 0.8)], [Vector2(290, 500), 100.0, Color(0.2, 1.0, 0.8)], [Vector2(-210, 230), 90.0, Color(0.95, 0.4, 1.0)]]:
		luzes.append(_luz(c, q[0], q[1], Color(q[2], 0.0)))
	_cada.append(func(tt: float, _d: float):
		var b := pow(maxf(0.0, sin(tt * 1.7)), 3.0) + 0.6 * pow(maxf(0.0, sin(tt * 1.7 - 0.7)), 3.0)
		var k := _s(tt, 1.6, 4.4)
		sol.modulate.a = (0.25 + 0.30 * b) * k
		sol.scale = Vector2.ONE * (230.0 + 34.0 * b) / 64.0
		sol2.modulate.a = (0.35 + 0.35 * b) * k
		dia.modulate.a = 0.85 + 0.15 * sin(tt * 0.8)
		for i in luzes.size():
			# os cristais acendem um depois do outro, do perto para o longe
			luzes[i].modulate.a = 0.36 * _s(tt, 0.5 + 0.45 * i, 1.5 + 0.45 * i) * (0.75 + 0.25 * sin(tt * 1.6 + i * 1.9)))
	var a := _costas(c, "arch", Vector2.ZERO, 250.0, Color(0.62, 0.60, 0.80))
	_anda(a, Vector2(-60, 800), Vector2(-26, 560), 0.92, 0.66, 1.1, 0.0, 0.0, 5.2)
	var l := _costas(c, "lobo", Vector2.ZERO, 176.0, Color(0.66, 0.68, 0.90))
	_anda(l, Vector2(74, 806), Vector2(60, 552), 0.92, 0.66, 1.6, 0.3, 0.0, 4.8)
	_chuvisco("poeira", 44, Color(0.9, 0.86, 1.0, 0.7), Vector2(6, -10), Vector2(2, 6), true, 26.0)


# ======================= parede =======================

const BRASA := Color(1.0, 0.45, 0.14)
const GELO := Color(0.45, 0.82, 1.0)
const FAISCA := Color(1.0, 0.86, 0.28)


## Desenhos riscados na pedra: cada traço nasce, fica cinza como risco velho e acende na cor do elemento.
class Petroglifo extends Node2D:
	var tracos: Array = []          # [[pontos], grossura]
	var k := 0.0                    # quanto já foi riscado
	var luz := 0.0                  # 0 pedra, 1 aceso
	var cor := Color.WHITE
	var pisca := 0.0

	func _draw() -> void:
		var total := 0.0
		for tr_ in tracos:
			total += _comp(tr_[0])
		var ate := k * total
		for tr_ in tracos:
			var pts: Array = tr_[0]
			var L := _comp(pts)
			var q := _corta(pts, ate)
			ate -= L
			if q.size() < 2:
				break
			var g: float = tr_[1]
			var des := PackedVector2Array()
			for p in q:
				des.append(p + Vector2(2, 3))
			draw_polyline(des, Color(0.95, 0.88, 0.98, 0.22), g, true)
			draw_polyline(q, Color(0.12, 0.08, 0.17, 0.85), g, true)
			if luz > 0.01:
				var a := luz * (0.86 + 0.14 * pisca)
				draw_polyline(q, Color(cor, 0.20 * a), g * 5.0, true)
				draw_polyline(q, Color(cor, 0.38 * a), g * 2.6, true)
				draw_polyline(q, Color(cor.lightened(0.45), a), g * 0.95, true)
				for p in [q[0], q[q.size() - 1]]:
					draw_circle(p, g * 0.48, Color(cor.lightened(0.45), a))

	static func _comp(p: Array) -> float:
		var s := 0.0
		for i in p.size() - 1:
			s += (p[i] as Vector2).distance_to(p[i + 1])
		return s

	static func _corta(p: Array, ate: float) -> PackedVector2Array:
		var r := PackedVector2Array()
		if ate <= 0.0:
			return r
		r.append(p[0])
		for i in p.size() - 1:
			var d: float = (p[i] as Vector2).distance_to(p[i + 1])
			if d >= ate:
				r.append((p[i] as Vector2).lerp(p[i + 1], ate / maxf(d, 0.001)))
				return r
			ate -= d
			r.append(p[i + 1])
		return r


static func _arco_pts(c: Vector2, r: Vector2, a0: float, a1: float, nn := 26) -> Array:
	var l := []
	for i in nn + 1:
		var a := lerpf(a0, a1, float(i) / nn)
		l.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return l


## Mão trêmula: todo risco velho é um pouco torto.
static func _torto(l: Array, f := 2.2) -> Array:
	var r := []
	for i in l.size():
		r.append(l[i] + Vector2(sin(i * 12.7 + l[i].y * 0.13), sin(i * 7.9 + l[i].x * 0.17)) * f)
	return r


static func _linha(a: Vector2, b: Vector2, nn := 8) -> Array:
	var l := []
	for i in nn + 1:
		l.append(a.lerp(b, float(i) / nn))
	return l


## Flecha deitada, da esquerda para a direita, centrada em c.
static func _d_flecha(c: Vector2, L: float) -> Array:
	var p := c + Vector2(L * 0.5, 0)
	var r := c - Vector2(L * 0.5, 0)
	return [[_torto(_linha(r, p)), 7.0], [_torto([p + Vector2(-26, -18), p, p + Vector2(-26, 18)], 1.0), 7.0],
		[_torto([r + Vector2(-14, -16), r, r + Vector2(-14, 16)], 1.0), 5.0], [_torto([r + Vector2(4, -16), r + Vector2(18, 0), r + Vector2(4, 16)], 1.0), 5.0]]


static func _d_brasa(c: Vector2, s: float) -> Array:
	return [[_torto([c + Vector2(-34, 30) * s, c + Vector2(-44, -2) * s, c + Vector2(-26, -26) * s, c + Vector2(-20, -4) * s, c + Vector2(-4, -58) * s, c + Vector2(14, -18) * s, c + Vector2(26, -34) * s, c + Vector2(42, 2) * s, c + Vector2(32, 30) * s, c + Vector2(0, 42) * s, c + Vector2(-34, 30) * s], 1.6), 7.0],
		[_torto([c + Vector2(-10, 28) * s, c + Vector2(-14, 8) * s, c + Vector2(2, -14) * s, c + Vector2(14, 10) * s, c + Vector2(8, 28) * s], 1.2), 5.0]]


static func _d_gelo(c: Vector2, s: float) -> Array:
	var l := []
	for i in 3:
		var d := Vector2.from_angle(PI / 2.0 + i * PI / 3.0) * 50.0 * s
		l.append([_torto(_linha(c - d, c + d, 6), 1.2), 7.0])
	for i in 6:
		var u := Vector2.from_angle(PI / 2.0 + i * PI / 3.0)
		var m := c + u * 32.0 * s
		l.append([[m + u.rotated(0.8) * 17.0 * s, m, m + u.rotated(-0.8) * 17.0 * s], 5.0])
	return l


static func _d_cristal(c: Vector2, s: float) -> Array:
	return [[_torto([c + Vector2(0, -56) * s, c + Vector2(28, -22) * s, c + Vector2(22, 40) * s, c + Vector2(-22, 40) * s, c + Vector2(-28, -22) * s, c + Vector2(0, -56) * s], 1.4), 7.0],
		[_torto([c + Vector2(-28, -22) * s, c + Vector2(0, -8) * s, c + Vector2(28, -22) * s], 1.0), 5.0], [_torto([c + Vector2(0, -8) * s, c + Vector2(0, 40) * s], 1.0), 5.0],
		[[c + Vector2(44, -44) * s, c + Vector2(34, -22) * s, c + Vector2(48, -20) * s, c + Vector2(38, 4) * s], 5.0]]


static func _d_alvo(c: Vector2, s: float) -> Array:
	return [[_torto(_arco_pts(c, Vector2(92, 92) * s, 0, TAU, 40)), 8.0], [_torto(_arco_pts(c, Vector2(56, 56) * s, 0, TAU, 30)), 7.0], [_torto(_arco_pts(c, Vector2(20, 20) * s, 0, TAU, 18), 1.2), 7.0],
		[_torto(_linha(c + Vector2(-40, 88) * s, c + Vector2(-66, 160) * s, 4)), 7.0], [_torto(_linha(c + Vector2(40, 88) * s, c + Vector2(66, 160) * s, 4)), 7.0]]


func _risca(em: Node2D, tracos: Array, cor: Color) -> Petroglifo:
	var g := Petroglifo.new()
	g.tracos = tracos
	g.cor = cor
	em.add_child(g)
	return g


## A luz da brasa, do gelo ou da faísca salta do desenho para a parede.
func _parede_base() -> Node2D:
	var c := _acha("parede_fundo")
	_chuvisco("poeira", 30, Color(0.95, 0.88, 1.0, 0.6), Vector2(5, -8), Vector2(2, 5), true, 22.0)
	return c


## 1) três desenhos acendem, um a um.
func _p_parede1(_x := 0) -> void:
	var c := _parede_base()
	var linhas := [[-370.0, BRASA, _d_brasa(Vector2(-10, -370), 1.35), "charge", 0.9], [-110.0, GELO, _d_gelo(Vector2(-10, -110), 1.35), "ice", 1.0], [150.0, FAISCA, _d_cristal(Vector2(-10, 150), 1.35), "zap", 1.0]]
	for i in 3:
		var y: float = linhas[i][0]
		var cor: Color = linhas[i][1]
		var t0 := 0.9 + 1.55 * i
		var fl := _risca(c, _d_flecha(Vector2(-236, y), 180), cor)
		var de := _risca(c, linhas[i][2], cor)
		var fl2 := _risca(c, _d_flecha(Vector2(224, y), 200), cor)
		fl.k = 1.0
		de.k = 1.0
		fl2.k = 1.0
		var lz := _luz(c, Vector2(-10, y), 400, Color(cor, 0.0), 0.66)
		var ouviu := {"ok": false}
		_cada.append(func(tt: float, _d: float):
			if tt > t0 + 0.35 and not ouviu.ok:
				ouviu.ok = true
				Sfx.play(linhas[i][3], linhas[i][4], -9.0)
				Sfx.play("note%d" % (i * 2), 1.0, -7.0)
			# a flecha apaga à esquerda, o elemento acende, a flecha sai acesa
			fl.luz = 0.5 * _s(tt, t0, t0 + 0.25) * (1.0 - 0.6 * _s(tt, t0 + 0.5, t0 + 1.2))
			de.luz = _s(tt, t0 + 0.25, t0 + 0.6)
			fl2.luz = _s(tt, t0 + 0.6, t0 + 0.95)
			for g in [de, fl2]:
				g.pisca = sin(tt * (9.0 if i == 0 else (2.0 if i == 1 else 17.0)) + i)
			fl2.position.x = -40.0 * (1.0 - _s(tt, t0 + 0.6, t0 + 1.0))
			lz.modulate.a = de.luz * (0.24 + 0.36 * (1.0 - _s(tt, t0 + 0.6, t0 + 1.6))) * (0.93 + 0.07 * de.pisca)
			for g in [fl, de, fl2]:
				if tt < 0.2 or tt > t0:
					g.queue_redraw())


## 2) cada flecha chega e deixa a sua marca no alvo.
func _p_parede2(_x := 0) -> void:
	var c := _parede_base()
	var alvo := _risca(c, _d_alvo(Vector2(140, -40), 1.75), Color(0.95, 0.85, 1.0))
	alvo.k = 1.0
	alvo.luz = 0.16
	var cores := [BRASA, GELO, FAISCA]
	var ds := [_d_brasa(Vector2(62, -118), 0.74), _d_gelo(Vector2(222, -108), 0.74), _d_cristal(Vector2(140, 44), 0.74)]
	for i in 3:
		var cor: Color = cores[i]
		var t0 := 0.7 + 1.25 * i
		var y := -118.0 + 80.0 * i
		var fl := _risca(c, _d_flecha(Vector2.ZERO, 190), cor)
		fl.k = 1.0
		fl.luz = 1.0
		var de := _risca(c, ds[i], cor)
		var lz := _luz(c, Vector2(140, -40), 420, Color(cor, 0.0))
		var foi := {"ok": false}
		_cada.append(func(tt: float, _d: float):
			var k := clampf((tt - t0) / 0.42, 0.0, 1.0)
			fl.position = Vector2(lerpf(-640, 10, k * k), y)
			fl.modulate.a = 1.0 - _s(tt, t0 + 0.42, t0 + 0.62)
			fl.visible = tt > t0 and fl.modulate.a > 0.01
			if k >= 1.0 and not foi.ok:
				foi.ok = true
				Sfx.play("arrow", 0.9, -5.0)
				Sfx.play("thud", 1.2, -6.0)
				Sfx.play("note%d" % (i * 2 + 1), 1.0, -7.0)
			de.k = _s(tt, t0 + 0.42, t0 + 0.8)
			de.luz = de.k
			de.pisca = sin(tt * 6.0 + i * 2.0)
			alvo.position.x = 9.0 * exp(-maxf(0.0, tt - t0 - 0.42) * 7.0) * sin((tt - t0) * 40.0) if k >= 1.0 and tt < t0 + 1.2 else (alvo.position.x if tt < t0 + 0.42 else 0.0)
			lz.modulate.a = 0.55 * (_s(tt, t0 + 0.40, t0 + 0.5) - 0.8 * _s(tt, t0 + 0.55, t0 + 1.4))
			if tt > t0:
				de.queue_redraw())
	_cada.append(func(tt: float, _d: float):
		if tt < 0.3:
			alvo.queue_redraw())


## 3) o arco grande puxa as três marcas; o alvo estoura.
func _p_parede3(_x := 0) -> void:
	var c := _parede_base()
	var A := Vector2(-190, -30)
	var B := Vector2(222, -30)
	var alvo := _risca(c, _d_alvo(B, 1.05), Color(0.95, 0.85, 1.0))
	alvo.k = 1.0
	alvo.luz = 0.2
	var ouro := Color(1.0, 0.80, 0.42)
	# braços do arco e corda (a corda é redesenhada enquanto puxa)
	var arco := _risca(c, [[_torto(_arco_pts(A + Vector2(-60, 0), Vector2(120, 270), -PI / 2.0, PI / 2.0, 36), 1.4), 12.0], [_torto([A + Vector2(-60, -270), A + Vector2(-86, -292)], 0.5), 9.0], [_torto([A + Vector2(-60, 270), A + Vector2(-86, 292)], 0.5), 9.0]], ouro)
	arco.k = 1.0
	var corda := _risca(c, [], ouro)
	corda.k = 1.0
	corda.luz = 1.0
	var fl := _risca(c, _d_flecha(Vector2.ZERO, 260), ouro)
	fl.k = 1.0
	var cores := [BRASA, GELO, FAISCA]
	var ds := [_d_brasa(Vector2.ZERO, 0.5), _d_gelo(Vector2.ZERO, 0.5), _d_cristal(Vector2.ZERO, 0.5)]
	var ini := [B + Vector2(-46, -48), B + Vector2(48, -40), B + Vector2(0, 46)]
	var marcas := []
	for i in 3:
		var g := _risca(c, ds[i], cores[i])
		g.k = 1.0
		g.luz = 1.0
		marcas.append(g)
	var clar := _luz(c, B, 520, Color(1.0, 0.86, 0.6, 0.0))
	var cor3 := []
	for i in 3:
		cor3.append(_luz(c, B, 460, Color(cores[i], 0.0)))
	# onde havia um alvo fica um estouro riscado na pedra, com as três cores
	var estouro := []
	for i in 3:
		var raios := []
		for q in 5:
			var d := Vector2.from_angle(TAU * (q * 3 + i) / 15.0 - 0.3)
			raios.append([_torto(_linha(B + d * 44.0, B + d * (150.0 if q % 2 == 0 else 112.0), 5), 1.6), 9.0])
		var g := _risca(c, raios, cores[i])
		g.luz = 1.0
		estouro.append(g)
	var esti := Estilhacos.new()
	esti.position = B
	esti.cores = cores
	c.add_child(esti)
	const PUXA := 1.0
	const SOLTA := 3.35
	const BATE := 3.62
	var foi := {"a": false, "b": false, "c": false}
	_cada.append(func(tt: float, d: float):
		if tt > PUXA and not foi.a:
			foi.a = true
			Sfx.play("charge", 0.7, -5.0)
		if tt > SOLTA and not foi.b:
			foi.b = true
			Sfx.play("arrow", 0.6, 0.0)
			Sfx.play("whoosh", 0.8, -4.0)
		if tt > BATE and not foi.c:
			foi.c = true
			Sfx.play("bomb", 0.8, -3.0)
			Sfx.play("ice", 0.9, -5.0)
			Sfx.play("zap", 0.8, -6.0)
			Vibra.ev("bomb")
		arco.luz = _s(tt, 0.3, 1.2)
		if tt < 1.3:
			arco.queue_redraw()
			alvo.queue_redraw()
		# a corda recua e volta tremendo
		var puxa := _s(tt, PUXA, SOLTA - 0.25)
		var px := 118.0 * puxa
		if tt > SOLTA:
			px = 26.0 * exp(-(tt - SOLTA) * 6.0) * cos((tt - SOLTA) * 46.0)
		var meio := A + Vector2(-60.0 - px, 0)
		corda.tracos = [[[A + Vector2(-60, -270), meio, A + Vector2(-60, 270)], 5.0]]
		corda.luz = arco.luz
		corda.queue_redraw()
		# as marcas saem do alvo, giram e viram a ponta da flecha
		var ponta := meio + Vector2(262, 0)
		for i in 3:
			var kk := _s(tt, PUXA + 0.15 * i, PUXA + 1.6 + 0.15 * i)
			var ang := TAU * i / 3.0 + tt * 3.4
			var em_volta := ponta + Vector2(cos(ang) * 46.0, sin(ang) * 40.0) * (1.0 - 0.35 * puxa)
			var g: Petroglifo = marcas[i]
			g.position = (ini[i] as Vector2).lerp(em_volta, kk) + Vector2(0, -130.0 * sin(kk * PI))
			g.scale = Vector2.ONE * lerpf(1.0, 0.62, kk)
			g.visible = tt < SOLTA
			g.pisca = sin(tt * 8.0 + i)
		fl.visible = tt > PUXA * 0.7 and tt < BATE
		fl.luz = _s(tt, 0.7, 1.4)
		if tt < SOLTA:
			fl.position = meio + Vector2(130, 0)
		else:
			fl.position = Vector2(lerpf(meio.x + 130.0, B.x - 100.0, clampf((tt - SOLTA) / (BATE - SOLTA), 0.0, 1.0)), B.y)
		fl.queue_redraw()
		alvo.visible = tt < BATE
		var ex := maxf(0.0, tt - BATE)
		clar.modulate.a = (1.0 if GameData.settings.get("flashes", true) else 0.35) * exp(-ex * 2.6) if tt > BATE else 0.10 * puxa
		for i in 3:
			cor3[i].modulate.a = 0.7 * exp(-ex * (1.0 + 0.4 * i)) if tt > BATE else 0.0
			cor3[i].scale = Vector2.ONE * (260.0 + 560.0 * (1.0 - exp(-ex * 2.5)) - 60.0 * i) / 64.0
			cor3[i].position = B + Vector2.from_angle(TAU * i / 3.0 - 0.6) * 70.0 * (1.0 - exp(-ex * 3.0))
		if tt > BATE:
			esti.anda(d)
			for i in 3:
				estouro[i].k = _s(tt, BATE + 0.02, BATE + 0.30)
				estouro[i].luz = 0.72 + 0.28 * exp(-ex * 1.4)
				estouro[i].pisca = sin(tt * 3.0 + i * 2.0)
				estouro[i].queue_redraw()
		palco.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 13.0 * exp(-ex * 5.0) if tt > BATE and GameData.settings.get("shake", true) else Vector2.ZERO)


## O alvo se parte: arcos do desenho voam, cada um na cor de uma marca.
class Estilhacos extends Node2D:
	var cores := []
	var l := []
	var tt := 0.0

	func anda(d: float) -> void:
		if l.is_empty():
			var r := RandomNumberGenerator.new()
			r.seed = 5
			for i in 34:
				var a := r.randf() * TAU
				l.append({"p": Vector2.from_angle(a) * r.randf_range(10, 96), "v": Vector2.from_angle(a + r.randf_range(-0.3, 0.3)) * r.randf_range(120, 760), "g": r.randf() * TAU, "w": r.randf_range(-7, 7), "s": r.randf_range(10, 34), "c": cores[i % 3], "x": r.randi() % 3})
		tt += d
		for q in l:
			q.p += q.v * d
			q.v = q.v * exp(-2.2 * d) + Vector2(0, 260.0 * d)
			q.g += q.w * d
		queue_redraw()

	func _draw() -> void:
		var a := clampf(1.0 - (tt - 1.6) / 1.8, 0.0, 1.0)
		if a <= 0.0:
			return
		for q in l:
			var pts := PackedVector2Array()
			match int(q.x):
				0:
					for i in 7:
						var b := lerpf(-0.6, 0.6, i / 6.0)
						pts.append(q.p + (Vector2(cos(b), sin(b)) * q.s * 2.0 - Vector2(q.s * 2.0, 0)).rotated(q.g))
				1: pts = PackedVector2Array([q.p + Vector2(-q.s, 0).rotated(q.g), q.p + Vector2(q.s, 0).rotated(q.g)])
				_: pts = PackedVector2Array([q.p + Vector2(-q.s * 0.7, q.s * 0.5).rotated(q.g), q.p + Vector2(0, -q.s * 0.6).rotated(q.g), q.p + Vector2(q.s * 0.7, q.s * 0.5).rotated(q.g)])
			draw_polyline(pts, Color(q.c, 0.30 * a), 15.0, true)
			draw_polyline(pts, Color((q.c as Color).lightened(0.5), a), 5.0, true)


# ======================= trono =======================

func _p_trono1(_x := 0) -> void:
	var ceu := _acha("trono1_fundo")
	var c := _acha("trono1_meio")
	_aurora(ceu, -620.0, 330.0, 0.55)
	var lua := _luz(ceu, Vector2(120, -440), 420, Color(0.60, 0.74, 1.0, 0.15))
	_cada.append(func(tt: float, _d: float): lua.modulate.a = 0.13 + 0.03 * sin(tt * 1.2))
	var b := _costas(c, "bram", Vector2.ZERO, 300.0, Color(0.80, 0.84, 1.10))
	_anda(b, Vector2(132, 700), Vector2(50, 150), 0.92, 0.38, 1.05, 0.5)
	var a := _costas(c, "arch", Vector2.ZERO, 262.0, Color(0.80, 0.90, 1.12))
	_anda(a, Vector2(-40, 664), Vector2(-26, 122), 0.92, 0.38, 1.15)
	var l := _costas(c, "lobo", Vector2.ZERO, 184.0, Color(0.84, 0.90, 1.10))
	_anda(l, Vector2(-196, 652), Vector2(-86, 116), 0.92, 0.38, 1.55, 0.25)
	# nevasca: dois planos de neve e riscos de vento
	_chuvisco("neve", 70, Color(0.90, 0.95, 1.0, 0.9), Vector2(-330, 250), Vector2(5, 14), false, 34.0)
	_chuvisco("neve", 14, Color(0.92, 0.96, 1.0, 0.55), Vector2(-640, 420), Vector2(18, 40), false, 50.0)
	_chuvisco("vento", 8, Color(0.88, 0.94, 1.0, 0.34), Vector2(-760, 250), Vector2(3.5, 8.0), false, 0.0)


## Cortinas de aurora: faixas verticais que ondulam (um polígono só por cortina).
func _aurora(em: Node2D, y: float, alt: float, forca: float) -> void:
	for q in 2:
		var g := Polygon2D.new()
		g.material = soma()
		em.add_child(g)
		em.move_child(g, 1)
		var N := 34
		var idx := []
		for i in N:
			idx.append(PackedInt32Array([i, i + 1, N + 1 + i + 1, N + 1 + i]))
		var cor_a := Color(0.25, 1.0, 0.72) if q == 0 else Color(0.62, 0.40, 1.0)
		var cores := PackedColorArray()
		for l in 2:
			for i in N + 1:
				var raia := 0.45 + 0.55 * absf(sin(i * 1.7 + q * 2.0) * cos(i * 0.61 + q))
				var borda := sin(PI * i / N)
				cores.append(Color(cor_a, 0.0 if l == 0 else forca * raia * borda * (0.75 - 0.2 * q)))
		_cada.append(func(tt: float, _d: float):
			var cima := PackedVector2Array()
			var baixo := PackedVector2Array()
			for i in N + 1:
				var x := lerpf(-520, 520, float(i) / N)
				var on := sin(x * 0.007 + tt * 0.45 + q * 1.9) * 58.0 + sin(x * 0.019 - tt * 0.6) * 18.0
				baixo.append(Vector2(x + 14.0 * sin(tt * 0.5 + i * 0.4), y + on + q * 120.0 + alt * 0.42))
				cima.append(Vector2(x + 26.0 * sin(tt * 0.3 + i * 0.3), y + on * 0.6 + q * 120.0 - alt * (0.62 + 0.2 * sin(i * 0.9 + tt * 0.7))))
			cima.append_array(baixo)
			g.polygon = cima
			if g.polygons.is_empty():
				g.vertex_colors = cores
				g.polygons = idx)


func _p_trono2(_x := 0) -> void:
	var ceu := _acha("trono2_fundo")
	var c := _acha("trono2_meio")
	var pe := _acha("trono2_penas")
	_aurora(ceu, -560.0, 420.0, 0.62)
	var coroa := _luz(c, Vector2(0, -300), 330, Color(0.35, 0.85, 1.0, 0.0), 0.8)
	_cada.append(func(tt: float, _d: float): coroa.modulate.a = 0.26 + 0.08 * sin(tt * 1.3))
	# cada pena acende quando o nome de um Vigia seria dito; a última fica acesa: a de quem voltou
	var xs: Array = PENAS_X
	for i in 6:
		var g := _luz(pe, xs[i], 86, Color(0.75, 0.88, 1.0, 0.0), 1.5)
		var t0 := 1.0 + 0.42 * i
		var ultima := i == 5
		_cada.append(func(tt: float, _d: float):
			var k := _s(tt, t0, t0 + 0.3)
			var some := _s(tt, 3.6, 4.6)
			g.modulate = Color(0.75, 0.88, 1.0, 0.42 * k * (1.0 - some)) if not ultima else Color(0.75, 0.88, 1.0).lerp(Color(1.0, 0.82, 0.45), some) * Color(1, 1, 1, 0.5 * k))
	_chuvisco("neve", 54, Color(0.90, 0.95, 1.0, 0.9), Vector2(-60, 90), Vector2(4, 12))
	_chuvisco("neve", 10, Color(0.92, 0.96, 1.0, 0.40), Vector2(-110, 150), Vector2(16, 32), false, 40.0)


const PENAS_X := [Vector2(-300, 385), Vector2(-212, 405), Vector2(-78, 435), Vector2(98, 435), Vector2(204, 405), Vector2(303, 385)]


## No trono: escuro, dois olhos, e as asas se abrem.
func _p_trono3(_x := 0) -> void:
	var c := _acha("trono3_fundo")
	_aurora(c, -640.0, 360.0, 0.40)
	var OMBRO := Vector2(34, -92)
	var asas := []
	for q in [1.0, -1.0]:
		var raiz := Node2D.new()
		raiz.position = Vector2(OMBRO.x * q, OMBRO.y)
		c.add_child(raiz)
		var s := _figura("trono3_asa")
		s.position -= OMBRO
		raiz.add_child(s)
		raiz.scale.x = q
		asas.append([raiz, q])
	var corpo := _figura("trono3_corpo")
	c.add_child(corpo)
	var halo := _luz(c, Vector2(0, -90), 330, Color(0.45, 0.28, 1.0, 0.0))
	c.move_child(halo, 3)
	var olhos := OlhosBrancos.new()
	olhos.position = Vector2(0, -46)
	olhos.scale = Vector2(0.98, 0.98)
	c.add_child(olhos)
	var neve := _chuvisco("neve", 50, Color(0.86, 0.92, 1.0, 0.85), Vector2(-50, 90), Vector2(4, 12))
	var negra := _chuvisco("neve", 44, Color(0.05, 0.03, 0.10, 0.9), Vector2(30, 120), Vector2(6, 18), false, 40.0)
	negra.forca = 0.0
	_cada.append(func(tt: float, _d: float):
		olhos.abre = _s(tt, 2.2, 2.42) * (1.0 - _s(tt, 2.95, 3.0) + _s(tt, 3.06, 3.14))
		olhos.halo = 1.0 + 0.7 * _s(tt, 3.4, 4.2) + 0.1 * sin(tt * 3.0)
		olhos.queue_redraw()
		# antecipa (fecha um pouco) e abre com peso, passando do ponto e voltando
		var k := _s(tt, 3.35, 4.25)
		var ante := _s(tt, 2.95, 3.35) * (1.0 - k)
		var passa := 0.10 * exp(-maxf(0.0, tt - 4.25) * 2.4) * sin(maxf(0.0, tt - 4.25) * 6.0)
		for a in asas:
			var q: float = a[1]
			var abre: float = lerpf(0.98, -0.30, k) + 0.16 * ante - passa + 0.03 * sin(tt * 1.7) * k
			(a[0] as Node2D).rotation = abre * q
			(a[0] as Node2D).scale = Vector2(q * lerpf(0.52, 1.0, k), lerpf(0.86, 1.0, k))
		corpo.modulate = Color(0.55, 0.55, 0.75).lerp(Color.WHITE, _s(tt, 2.2, 3.6))
		for a in asas:
			(a[0] as Node2D).modulate = corpo.modulate * Color(1.55, 1.45, 1.75)
		halo.modulate.a = 0.5 * _s(tt, 2.2, 4.2)
		negra.forca = _s(tt, 3.5, 4.6)
		neve.forca = 1.0 - 0.8 * _s(tt, 3.5, 4.6)
		neve.vel.x = lerpf(-50.0, -10.0, k)
		palco.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0 * _s(tt, 3.4, 3.7) * (1.0 - _s(tt, 4.0, 4.8)) if GameData.settings.get("shake", true) else Vector2.ZERO)


# ======================= fim100 =======================

const DISSOLVE := "shader_type canvas_item;
// a Sombra se desfaz de cima para baixo em flocos: ruído + altura decidem o que já foi
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float corte = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = texture(ruido, UV * vec2(2.2, 3.0)).r * 0.55 + texture(ruido, UV * vec2(7.0, 9.0) + vec2(0.3, 0.1)).r * 0.45;
	float d = n * 0.62 + UV.y * 0.55 - corte * 1.30 + 0.10;
	float vivo = smoothstep(0.0, 0.05, d);
	float borda = 1.0 - smoothstep(0.0, 0.14, d);
	c.rgb = mix(c.rgb, vec3(0.86, 0.90, 1.0), borda * step(0.001, corte));
	COLOR = vec4(c.rgb, c.a * vivo);
}"


func _p_fim1(_x := 0) -> void:
	var c := _acha("fim1_fundo")
	_aurora(c, -640.0, 380.0, 0.30)
	# o céu clareia atrás dela
	var alva := _luz(c, Vector2(0, 40), 760, Color(1.0, 0.62, 0.52, 0.0), 0.5)
	# neve nova cobre a marca escura que ela deixa no chão
	var neves := []
	for q in [[Vector2(0, 436), Vector2(330, 110)], [Vector2(-130, 440), Vector2(250, 100)], [Vector2(130, 436), Vector2(250, 100)], [Vector2(-60, 434), Vector2(250, 100)], [Vector2(70, 430), Vector2(250, 100)], [Vector2(0, 436), Vector2(400, 120)], [Vector2(190, 428), Vector2(200, 80)], [Vector2(-190, 440), Vector2(200, 80)]]:
		var nv := _mancha(c, q[0], q[1], 0.0)
		nv.modulate = Color(0.30, 0.36, 0.72, 0.0)
		neves.append(nv)
	var corpo := _figura("fim1_corpo")
	var mat_ := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = DISSOLVE
	mat_.shader = sh
	mat_.set_shader_parameter("ruido", Art.tex("fx_ruido"))
	corpo.material = mat_
	c.add_child(corpo)
	var olhos := OlhosBrancos.new()
	olhos.position = Vector2(0, -112)
	olhos.scale = Vector2(0.72, 0.72)
	c.add_child(olhos)
	var pai := _luz(c, Vector2(0, -60), 250, Color(1.0, 0.80, 0.48, 0.0), 1.25)
	var flocos := Desfaz.new()
	flocos.position = Vector2(0, -20)
	c.add_child(flocos)
	var neve := _chuvisco("neve", 86, Color(0.05, 0.04, 0.10, 0.95), Vector2(-26, 96), Vector2(5, 16), false, 40.0)
	neve.cor2 = Color(0.96, 0.98, 1.0, 0.95)
	_cada.append(func(tt: float, d: float):
		var k := _s(tt, 1.7, 5.4)
		mat_.set_shader_parameter("corte", k)
		for nv in neves:
			nv.modulate.a = 0.96 * _s(tt, 4.0, 6.2)
		olhos.abre = 1.0 - _s(tt, 1.2, 1.9)
		olhos.queue_redraw()
		pai.modulate.a = 0.55 * _s(tt, 1.5, 3.0) * (1.0 - _s(tt, 4.4, 6.0))
		alva.modulate.a = 0.62 * _s(tt, 2.6, dur)
		neve.vira = _s(tt, 2.0, 5.2)
		neve.vel.y = lerpf(130.0, 46.0, _s(tt, 1.6, 4.0))
		flocos.k = k
		flocos.anda(d))


## O que sobra da Sombra: flocos que nascem na altura em que ela some e sobem devagar.
class Desfaz extends Node2D:
	var k := 0.0
	var l := []
	var solta := 0.0

	func anda(d: float) -> void:
		if k > 0.02 and k < 0.98:
			solta += d * 74.0
			while solta > 1.0 and l.size() < 150:
				solta -= 1.0
				var y := lerpf(-250.0, 330.0, k) + randf_range(-90, 60)
				var larg := lerpf(60.0, 190.0, clampf((y + 250.0) / 560.0, 0.0, 1.0))
				l.append([Vector2(randf_range(-larg, larg), y), Vector2(randf_range(-20, 40), randf_range(-60, -10)), 0.0, randf_range(2.0, 3.8), randf_range(3, 9)])
		for i in range(l.size() - 1, -1, -1):
			var q: Array = l[i]
			q[2] += d
			if q[2] > q[3]:
				l.remove_at(i)
				continue
			q[1] += Vector2(34.0 * d, -16.0 * d)
			q[0] += q[1] * d + Vector2(sin(q[2] * 3.0 + i), 0) * 20.0 * d
		queue_redraw()

	func _draw() -> void:
		var at := Art.tex("fx_atlas")
		for q in l:
			var f: float = q[2] / q[3]
			var c := Color(0.20, 0.15, 0.36).lerp(Color(1, 1, 1), smoothstep(0.0, 0.45, f))
			c.a = sin(PI * minf(1.0, f * 1.02)) * 0.95
			var s: float = q[4]
			draw_texture_rect_region(at, Rect2(q[0] - Vector2(s, s), Vector2(s, s) * 2.0), Rect2(896, 128, 128, 128), c)


func _p_fim2(_x := 0) -> void:
	var c := _acha("fim2_fundo")
	var g := _acha("fim2_meio")
	var sol := _luz(c, Vector2(-92, -580), 330, Color(1.0, 0.78, 0.46, 0.4))
	var feixe := _feixe(c, Vector2(-150, -560), Vector2(-30, -560), Vector2(360, 480), Vector2(-420, 520), Color(1.0, 0.82, 0.56, 0.0))
	# o calor chega primeiro na pena
	var pena := _luz(c, Vector2(40, 88), 130, Color(1.0, 0.84, 0.5, 0.0), 0.6)
	_cada.append(func(tt: float, _d: float):
		sol.modulate.a = 0.30 + 0.25 * _s(tt, 0.0, dur)
		feixe.modulate.a = 1.0
		feixe.color = Color(1, 1, 1, _s(tt, 0.8, 5.0))
		pena.modulate.a = (0.42 + 0.06 * sin(tt * 2.1)) * _s(tt, 2.0, 4.4)
		# os dois respiram: Arch com os ombros, o lobo com o corpo
		var im: Sprite2D = g.get_node("img")
		im.scale.y = _esc_y("fim2_meio") * (1.0 + 0.006 * sin(tt * 1.9))
		im.position.y = _pos_y("fim2_meio") - 0.006 * sin(tt * 1.9) * im.texture.get_size().y * _esc_y("fim2_meio"))
	var n := _chuvisco("neve", 46, Color(1.0, 0.97, 0.95, 0.9), Vector2(-10, 40), Vector2(4, 12))
	n.balanco = 34.0


# ======================= Ato 3: a festa, as cinzas e a sala do tesouro =======================

## Fogo de artifício: sobe um risco e abre uma flor de pontos (tudo sai do tempo).
class Fogos extends Node2D:
	var tex: Texture2D
	var tiros: Array = []      # [instante, x, y, cor]
	var tt := 0.0

	func _process(d: float) -> void:
		tt += d
		queue_redraw()

	func _draw() -> void:
		var reg := Rect2(896, 128, 128, 128)
		for q in tiros:
			var u: float = tt - float(q[0])
			if u < 0.0 or u > 2.6:
				continue
			var c: Color = q[3]
			var alvo := Vector2(q[1], q[2] + 60.0)
			if u < 0.6:
				var p := alvo + Vector2(0, 520.0 * pow(1.0 - u / 0.6, 2.0))
				draw_texture_rect_region(tex, Rect2(p - Vector2(5, 26), Vector2(10, 52)), reg, Color(1, 0.9, 0.7, 0.8))
				continue
			var k := (u - 0.6) / 2.0
			var a := (1.0 - k) * (1.0 - k)
			draw_texture_rect_region(tex, Rect2(alvo - Vector2(150, 150) * (0.4 + k), Vector2(300, 300) * (0.4 + k)), reg, Color(c, 0.55 * a))
			for anel in 2:
				for i in 18:
					var d := Vector2.from_angle(TAU * i / 18.0 + anel * 0.17)
					var r := (150.0 + 70.0 * anel) * (1.0 - pow(1.0 - minf(1.0, k * 1.5), 3.0))
					var p := alvo + d * r + Vector2(0, 90.0 * k * k)
					var s := 27.0 * (1.0 - 0.6 * k)
					draw_texture_rect_region(tex, Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), reg, Color(c.lightened(0.35 * (1 - anel)), minf(1.0, a * 1.5)))


func _fogos(em: Node2D, tiros: Array) -> void:
	var f := Fogos.new()
	f.tex = Art.tex("fx_atlas")
	f.tiros = tiros
	f.material = soma()
	em.add_child(f)


## Dragão: tirinha de três quadros de voo (asas em cima, no meio, embaixo).
func _dragao(em: Node2D, larg: float, tom: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Art.tex("cine/dragao")
	s.hframes = 3
	s.scale = Vector2.ONE * larg / (s.texture.get_width() / 3.0)
	s.modulate = tom
	em.add_child(s)
	_cada.append(func(tt: float, _d: float):
		s.frame = [0, 1, 2, 1][int(fposmod(tt * 1.15, 1.0) * 4.0)])
	return s


func _p_festa1(_x := 0) -> void:
	var ceu := _acha("festa1_fundo")
	var c := _acha("festa1_meio")
	_fogos(ceu, [[0.6, -210.0, -520.0, Color("ffb04a")], [1.7, 170.0, -610.0, Color("7ad0ff")], [2.5, -40.0, -430.0, Color("ff7ab0")], [3.5, 250.0, -470.0, Color("a0ff9a")], [4.3, -250.0, -640.0, Color("ffe27a")], [5.0, 40.0, -560.0, Color("c89aff")]])
	var j := _luz(c, Vector2(0, 40), 420, Color(1.0, 0.72, 0.36, 0.18), 0.7)
	_cada.append(func(tt: float, _d: float): j.modulate.a = 0.17 + 0.04 * sin(tt * 2.1))


func _p_festa2(_x := 0) -> void:
	var c := _acha("festa2_fundo")
	var rei := Sprite2D.new()
	rei.texture = Art.tex("cine/g_rei_festa")
	rei.centered = false
	var q := rei.texture.get_size()
	rei.offset = Vector2(-q.x * 0.45, -q.y * 0.99)
	rei.scale = Vector2.ONE * 330.0 / q.y
	rei.position = Vector2(196, 420)
	_mancha(c, Vector2(196, 418), Vector2(110, 26))
	c.add_child(rei)
	var oren := _boneco(c, "oren", Vector2(-262, 396), 1.05, 1.0)
	var arch := _boneco(c, "arch", Vector2(-84, 470), 1.18, 1.0)
	var lobo := _boneco(c, "lobo", Vector2(-214, 548), 1.0, -1.0)
	arch.mood = 1.0
	lobo.mood = 1.0
	_cada.append(func(tt: float, _d: float):
		rei.rotation = 0.03 * sin(tt * 2.2)
		rei.position.y = 420.0 - absf(sin(tt * 2.2)) * 8.0
		if tt > 2.2 and arch.a_cel < 0.01:
			arch.a_cel = 0.02
			arch.celebrate(true)
			lobo.celebrate(true)
			oren.celebrate(true))
	var ouro := _luz(c, Vector2(-84, 350), 210, Color(1.0, 0.84, 0.46, 0.0))
	_cada.append(func(tt: float, _d: float): ouro.modulate.a = 0.30 * _s(tt, 1.6, 2.6) * (0.9 + 0.1 * sin(tt * 3.0)))
	# confete de três cores
	for k in [Color("ffd45a"), Color("ff7a9a"), Color("7ad8ff")]:
		var cf := _chuvisco("neve", 22, k, Vector2(18, 105), Vector2(4, 8))
		cf.tt = randf() * 40.0


func _p_festa3(_x := 0) -> void:
	var ceu := _acha("festa3_fundo")
	var lua := _luz(ceu, Vector2(142, -430), 330, Color(0.66, 0.78, 1.0, 0.16))
	_cada.append(func(tt: float, _d: float): lua.modulate.a = 0.15 + 0.03 * sin(tt * 1.1))
	# a sombra atravessa a lua e desce na direção das luzinhas do vale
	var d := _dragao(ceu, 330.0, Color(0.03, 0.03, 0.09))
	_cada.append(func(tt: float, _dd: float):
		var k := _s(tt, 1.4, 7.0)
		var p := Vector2(560, -640).lerp(Vector2(-330, -30), k) + Vector2(0, -150.0 * sin(PI * k))
		d.position = p
		d.rotation = -0.10 - 0.16 * k + 0.03 * sin(tt * 2.0)
		d.scale = Vector2.ONE * 330.0 * lerpf(1.15, 0.8, k) / (d.texture.get_width() / 3.0))
	_chuvisco("neve", 26, Color(0.85, 0.92, 1.0, 0.6), Vector2(-40, 70), Vector2(3, 8))


func _brasas(n: int) -> void:
	var b := _chuvisco("brasa", n, Color(1.0, 0.56, 0.20, 0.95), Vector2(46, -150), Vector2(3, 9), true, 34.0)
	b.tt = 20.0
	_chuvisco("neve", 26, Color(0.30, 0.24, 0.24, 0.7), Vector2(30, 60), Vector2(3, 8))


func _p_cinzas1(_x := 0) -> void:
	var ceu := _acha("cinzas_fundo")
	var c := _acha("cinzas_meio")
	var f := _luz(ceu, Vector2(20, 190), 560, Color(1.0, 0.42, 0.14, 0.34), 0.6)
	var g := _luz(c, Vector2(20, 90), 230, Color(1.0, 0.55, 0.2, 0.36), 0.7)
	_cada.append(func(tt: float, _d: float):
		var v := 0.86 + 0.09 * sin(tt * 8.0) + 0.06 * sin(tt * 19.0)
		f.modulate.a = 0.32 * v
		g.modulate.a = 0.38 * v)
	# lá longe, quem fez isto ainda se afasta
	var d := _dragao(ceu, 150.0, Color(0.22, 0.09, 0.07, 0.9))
	_cada.append(func(tt: float, _dd: float):
		d.position = Vector2(150, -250).lerp(Vector2(330, -520), _s(tt, 0.0, dur + 1.0))
		d.scale.x = -absf(d.scale.y))
	var a := _costas(c, "arch", Vector2.ZERO, 260.0, Color(1.0, 0.82, 0.70))
	_anda(a, Vector2(-40, 690), Vector2(20, 330), 1.0, 0.56, 1.9)
	var l := _costas(c, "lobo", Vector2.ZERO, 182.0, Color(1.0, 0.82, 0.72))
	_anda(l, Vector2(118, 706), Vector2(100, 346), 1.0, 0.56, 2.3, 0.3)
	_brasas(54)


func _p_cinzas2(_x := 0) -> void:
	var c := _acha("cinzas_meio")
	var g := _luz(c, Vector2(20, 90), 260, Color(1.0, 0.55, 0.2, 0.36), 0.7)
	_cada.append(func(tt: float, _d: float): g.modulate.a = 0.36 * (0.86 + 0.09 * sin(tt * 8.0) + 0.06 * sin(tt * 19.0)))
	var oren := _boneco(c, "oren", Vector2(136, 356), 0.80, -1.0, Color(1.0, 0.84, 0.74))
	oren.cara = ""
	var arch := _boneco(c, "arch", Vector2(-360, 380), 0.80, 1.0, Color(1.0, 0.86, 0.76))
	arch.mood = -1.0
	var lobo := _boneco(c, "lobo", Vector2(-470, 402), 0.72, -1.0, Color(1.0, 0.84, 0.76))
	lobo.scale.x = -0.72
	lobo.face = 1.0
	lobo.mood = -1.0
	_cada.append(func(tt: float, _d: float):
		# corre até o avô e para a um passo
		var k := _s(tt, 0.3, 2.6)
		arch.position.x = lerpf(-360.0, 26.0, k)
		lobo.position.x = lerpf(-520.0, -100.0, _s(tt, 0.6, 3.1)))
	_brasas(40)


func _p_tesouro1(_x := 0) -> void:
	var ceu := _acha("tesouro_fundo")
	var r := _luz(ceu, Vector2(0, 40), 420, Color(0.72, 0.36, 1.0, 0.30))
	_cada.append(func(tt: float, _d: float): r.modulate.a = 0.26 + 0.08 * sin(tt * 1.6))
	var c := _acha("tesouro_meio")
	var lan := _luz(c, Vector2(0, 520), 300, Color(1.0, 0.78, 0.42, 0.34), 0.7)
	_cada.append(func(tt: float, _d: float):
		lan.position = Vector2(20.0 * sin(tt * 1.3), lerpf(620.0, 420.0, tt / dur))
		lan.modulate.a = 0.34 + 0.04 * sin(tt * 7.0))
	var a := _costas(c, "arch", Vector2.ZERO, 250.0, Color(0.92, 0.84, 1.0))
	_anda(a, Vector2(86, 700), Vector2(34, 380), 1.0, 0.58, 1.2)
	var l := _costas(c, "lobo", Vector2.ZERO, 172.0, Color(0.92, 0.84, 1.0))
	_anda(l, Vector2(-86, 712), Vector2(-40, 392), 1.0, 0.58, 1.6, 0.3)
	# o Cavaleiro em primeiro plano, quase uma sombra, olhando para o fundo
	var cav := _boneco(c, "cavaleiro", Vector2(-318, 960), 2.7, 1.0, Color(0.34, 0.28, 0.46))
	cav.scale.x = -2.7
	var p := _chuvisco("poeira", 60, Color(0.80, 0.52, 1.0, 0.9), Vector2(10, -26), Vector2(3, 9), true, 40.0)
	p.tt = 9.0


func _p_tesouro2(_x := 0) -> void:
	var ceu := _acha("tesouro_fundo")
	var o := _acha("tesouro_ouro")
	var r := _luz(ceu, Vector2(0, 40), 460, Color(0.72, 0.36, 1.0, 0.26))
	# o monte fica no chão da sala; daí para baixo é só sombra, e é dela que ele sai
	var im: Sprite2D = o.get_node("img")
	if not im.centered:
		im.position -= im.texture.get_size() * im.scale * Vector2(0.225, 0.29)
	im.scale *= 1.45
	im.position.y += 290.0
	# o ouro some no escuro do chão em vez de acabar num corte
	var tam := im.texture.get_size() * im.scale
	var pe := im.position.y + tam.y * (0.7245 - (0.5 if im.centered else 0.0))
	var breu := Polygon2D.new()
	var esc := Color(0.045, 0.02, 0.065)
	var nada := Color(esc, 0.0)
	breu.polygon = PackedVector2Array([Vector2(-900, pe - 170), Vector2(900, pe - 170), Vector2(900, pe - 14), Vector2(900, 1500), Vector2(-900, 1500), Vector2(-900, pe - 14)])
	breu.vertex_colors = PackedColorArray([nada, nada, esc, esc, esc, esc])
	breu.polygons = [PackedInt32Array([0, 1, 2, 5]), PackedInt32Array([5, 2, 3, 4])]
	breu.color = Color.WHITE
	o.add_child(breu)
	# ele se ergue atrás do ouro, devagar, no compasso do coração
	var cor := _boneco(ceu, "coracao_fungico", Vector2(0, 620), 2.3, 1.0, Color(0.10, 0.05, 0.14))
	var peito := _luz(ceu, Vector2(0, 60), 90, Color(1.0, 0.42, 0.86, 0.0))
	_cada.append(func(tt: float, _d: float):
		var k := _s(tt, 1.8, 5.4)
		cor.position = Vector2(0, lerpf(1350.0, 500.0, k))
		cor.modulate = Color(0.10, 0.05, 0.14).lerp(Color(0.84, 0.76, 0.92), _s(tt, 3.4, 6.2))
		var f := fmod(tt, 1.25)
		var bate := exp(-f * 8.0) + 0.7 * exp(-absf(f - 0.26) * 12.0)
		peito.position = cor.position + Vector2(-18, -212)
		peito.modulate.a = k * (0.20 + 0.5 * bate)
		r.modulate.a = 0.22 + 0.14 * bate * k)
	var br := _luz(o, Vector2(0, 430), 240, Color(1.0, 0.84, 0.40, 0.26), 0.5)
	_cada.append(func(tt: float, _d: float): br.modulate.a = 0.22 + 0.07 * sin(tt * 2.6))
	_chuvisco("poeira", 60, Color(0.80, 0.52, 1.0, 0.9), Vector2(8, -30), Vector2(3, 9), true, 40.0)


func _esc_y(img: String) -> float:
	return float(RECORTE[img][2]) if RECORTE.has(img) else 1.0


func _pos_y(img: String) -> float:
	return -LADO.y * 0.5 + (float(RECORTE[img][1]) if RECORTE.has(img) else 0.0)


func _p_fim3(_x := 0) -> void:
	var c := _acha("fim3_fundo")
	var mt := _acha("fim3_montes")
	var g := _acha("fim3_gente")
	var fr := _acha("fim3_frente")
	# o sol sobe entre os picos
	var sol := Sol.new()
	c.add_child(sol)
	var halo := _luz(c, Vector2.ZERO, 560, Color(1.0, 0.66, 0.34, 0.5))
	var banho := _luz(mt, Vector2(0, 120), 620, Color(1.0, 0.70, 0.40, 0.0), 0.8)
	_cada.append(func(tt: float, _d: float):
		var k := _s(tt, 0.2, dur - 1.2)
		var p := Vector2(6, lerpf(330, -170, k))
		sol.position = p
		sol.raios = k
		sol.queue_redraw()
		halo.position = p
		halo.modulate.a = 0.30 + 0.35 * k
		banho.modulate.a = 0.42 * k
		var frio := Color(0.62, 0.62, 0.88)
		c.get_node("img").modulate = Color(0.60, 0.58, 0.82).lerp(Color.WHITE, k)
		mt.get_node("img").modulate = frio.lerp(Color(1.04, 1.0, 0.98), k)
		_acha("fim3_meio").modulate = frio.lerp(Color.WHITE, k)
		g.modulate = frio.lerp(Color.WHITE, k)
		fr.modulate = frio.lerp(Color(1.05, 1.0, 0.95), k)
		# a capa no vento
		var im: Sprite2D = g.get_node("img")
		im.skew = 0.012 * sin(tt * 1.6))
	# o gelo pinga
	var pin := Pingos.new()
	fr.add_child(pin)
	_cada.append(func(tt: float, d: float): pin.anda(d, _s(tt, 2.4, 5.0)))
	_chuvisco("poeira", 34, Color(1.0, 0.86, 0.62, 0.8), Vector2(12, -16), Vector2(2, 6), true, 30.0)


class Sol extends Node2D:
	var raios := 0.0

	func _draw() -> void:
		for i in 14:
			var a := TAU * i / 14.0 + raios * 0.35
			var d := Vector2.from_angle(a)
			var m := d.orthogonal()
			var L := (520.0 if i % 2 == 0 else 380.0) * (0.4 + 0.6 * raios)
			draw_polygon(PackedVector2Array([d * 90 + m * 14, d * L + m * 60, d * L - m * 60, d * 90 - m * 14]), PackedColorArray([Color(1, 0.93, 0.66, 0.26 * raios), Color(1, 0.8, 0.5, 0), Color(1, 0.8, 0.5, 0), Color(1, 0.93, 0.66, 0.26 * raios)]))
		draw_circle(Vector2.ZERO, 108.0, Color(1.0, 0.92, 0.66), true, -1.0, true)
		draw_circle(Vector2.ZERO, 96.0, Color(1.0, 0.98, 0.88), true, -1.0, true)


## Gotas que engordam na ponta dos pingentes e caem.
class Pingos extends Node2D:
	const DE := [Vector2(-253, -724), Vector2(-196, -732), Vector2(-140, -700), Vector2(60, -717), Vector2(183, -657), Vector2(240, -697), Vector2(316, -673), Vector2(379, -659)]
	var g := []

	func anda(d: float, forca: float) -> void:
		if g.is_empty():
			for i in DE.size():
				g.append([float(i) * 0.37, 0.0])
		for i in g.size():
			if forca <= 0.0:
				continue
			g[i][0] += d * (0.45 + 0.1 * (i % 3)) * forca
			if g[i][0] > 1.0:
				if g[i][1] == 0.0 and i % 2 == 0:
					Sfx.play("pop3", 2.4 + 0.2 * (i % 4), -24.0)
				g[i][1] += d
				if g[i][1] > 1.4:
					g[i] = [0.0, 0.0]
		queue_redraw()

	func _draw() -> void:
		for i in g.size():
			var p: Vector2 = DE[i]
			var cres := clampf(g[i][0], 0.0, 1.0)
			var y: float = 0.5 * 1500.0 * g[i][1] * g[i][1]
			var s := 3.0 + 5.5 * cres
			var est := 1.0 + minf(1.2, y * 0.004)
			var c := p + Vector2(0, y)
			draw_set_transform(c, 0.0, Vector2(1.0 / sqrt(est), est))
			draw_circle(Vector2.ZERO, s, Color(0.86, 0.95, 1.0, 0.85))
			draw_circle(Vector2(-s * 0.3, -s * 0.3), s * 0.35, Color(1, 1, 1, 0.95))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
