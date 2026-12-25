extends Node2D
## Desafio de toque (quick time event). Um anel dourado fecha sobre o alvo; tocar em qualquer lugar da
## tela quando ele encosta vale o bônus. Errar nunca castiga: só não ganha o bônus.
## Defesa: acertou = bloqueia 20% do golpe. Cada ataque de cada bicho tem o seu ritmo (PATTERNS).
## Disparo Certeiro: o toque solta a flecha; no ponto certo ela causa mais dano.

const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")

signal lead            # hora de começar a animação do golpe
signal done            # resolvido (acerto, erro ou tempo esgotado)

const BLOCK := 0.2         # parte do golpe bloqueada ao acertar
const BLOCK_TUDO := 0.3    # acertou todas as batidas de um desafio de 3 ou 4
const R0 := 74.0           # raio do alvo
const WINDOW := 0.16       # tolerância (s) para "bom"
const PERFECT := 0.07

## beats = batidas (s); hint = instrução; need = acertos necessários; feint = o anel finge e volta;
## mash = toques rápidos em vez de anel.
const PATTERNS := {
	"coelho": {"beats": [1.0], "hint": "Salto! Toque no anel"},
	"raposa": {"beats": [1.45], "hint": "Finta! Espere o anel voltar", "feint": true},
	"corvo": {"beats": [0.9, 1.35], "hint": "Bicada dupla! 2 toques"},
	"javali": {"beats": [1.15], "hint": "Chifrada! Toque no anel"},
	"investida": {"mash": 6, "time": 1.7, "hint": "INVESTIDA! Toque rápido!"},
	"lobo_jovem": {"beats": [0.8, 1.25, 1.7], "need": 2, "hint": "Uivo! Siga o ritmo: 3 toques"},
	"lobo_alfa": {"beats": [0.85, 1.4], "hint": "Garras! 2 toques"},
	"alfa_furia": {"beats": [0.75, 1.1, 1.45], "need": 2, "hint": "FÚRIA! 3 toques"},
	"batedor": {"beats": [1.1], "hint": "Facada! Toque no anel"},
	"mastim": {"beats": [0.8, 1.15], "hint": "Mordidas! 2 toques"},
	"armadilheiro": {"beats": [1.3], "hint": "A rede vem alta! Espere o anel"},
	"urso": {"beats": [1.4], "hint": "Patada! Toque no anel"},
	"nico": {"beats": [0.75], "hint": "Pedrada! Rápido!"},
	"arqueiro": {"beats": [1.55], "hint": "Mira longa... espere a flecha", "feint": true},
	"brutamontes": {"beats": [1.5], "hint": "Golpe pesado! Espere o anel"},
	"cardo": {"beats": [0.85, 1.3], "hint": "Cimitarra! 2 toques"},
	"cardo_furia": {"beats": [0.7, 1.05, 1.4], "need": 2, "hint": "FÚRIA! 3 toques"},
	"guarda": {"beats": [1.2], "hint": "Estocada! Toque no anel"},
	"iris": {"beats": [1.35], "hint": "Finta! Espere o anel voltar", "feint": true},
	"goblin": {"beats": [0.7, 1.3], "hint": "Salto e porrada! 2 toques"},
	"goblin_rei": {"beats": [1.5], "hint": "Clava! Espere o anel"},
	"goblin_rei_furia": {"mash": 7, "time": 1.7, "hint": "FÚRIA! Toque rápido!"},
	"sapo": {"beats": [1.0], "hint": "Linguada! Toque no anel"},
	"gaivota": {"beats": [0.8, 1.15, 1.5], "need": 2, "hint": "Bicadas! 3 toques"},
	"caranguejo": {"beats": [0.95, 1.35], "hint": "Pinças! 2 toques"},
	"pirata": {"beats": [0.9, 1.5], "hint": "Golpe duplo! 2 toques"},
	"sombra": {"beats": [1.2], "hint": "Toque no anel"},
	# Ato 2
	"lebre": {"beats": [0.85], "hint": "Coice! Rápido!"},
	"gaviao": {"beats": [1.4], "hint": "Mergulho! Espere ele descer", "feint": true},
	"auroque": {"beats": [1.3], "hint": "Chifrada! Toque no anel"},
	"auroque_branco": {"beats": [1.2], "hint": "Chifrada! Toque no anel"},
	"auroque_branco_furia": {"beats": [0.8, 1.2, 1.6], "need": 2, "hint": "ESTOURO! 3 toques"},
	"morcego": {"beats": [0.7, 1.0, 1.3], "need": 2, "hint": "Revoada! 3 toques"},
	"texugo": {"beats": [0.9, 1.3], "hint": "Garras! 2 toques"},
	"aranha": {"beats": [1.3], "hint": "Teia! Espere o anel", "feint": true},
	"aranha_albina": {"beats": [1.25], "hint": "Teia! Espere o anel", "feint": true},
	"urso_caverna": {"beats": [1.45], "hint": "Patada pesada! Espere"},
	"urso_caverna_furia": {"mash": 7, "time": 1.7, "hint": "FÚRIA! Toque rápido!"},
	"grilo": {"beats": [0.65], "hint": "Salto! Rápido!"},
	"centopeia": {"beats": [0.75, 1.05, 1.35, 1.65], "need": 2, "hint": "Mil pés! 4 toques"},
	"salamandra": {"beats": [1.1], "hint": "Mordida! Toque no anel"},
	"escorpiao": {"beats": [0.9, 1.5], "hint": "Pinça e ferrão! 2 toques"},
	"teodor": {"beats": [1.0, 1.6], "hint": "Espada antiga! 2 toques"},
	"teodor_furia": {"beats": [0.7, 1.05, 1.4], "need": 2, "hint": "FRIO! 3 toques"},
	"lobo_geada": {"beats": [0.8, 1.25, 1.7], "need": 2, "hint": "Uivo gelado! 3 toques"},
	"corvo_geada": {"beats": [0.85, 1.3], "hint": "Bicada dupla! 2 toques"},
	"espectro": {"beats": [1.5], "hint": "Ele some... espere voltar", "feint": true},
	"bram": {"beats": [1.55], "hint": "Mira longa... espere a flecha", "feint": true},
	"bram_furia": {"beats": [0.9, 1.4], "hint": "Duas flechas! 2 toques"},
	"moreia": {"beats": [0.75], "hint": "Bote! Rápido!"},
	"polvo": {"beats": [0.9, 1.25, 1.6], "need": 2, "hint": "Tentáculos! 3 toques"},
	"polvo_gigante": {"beats": [0.85, 1.2, 1.55], "need": 2, "hint": "Tentáculos! 3 toques"},
	"polvo_gigante_furia": {"mash": 7, "time": 1.8, "hint": "REDEMOINHO! Toque rápido!"},
	"lince": {"beats": [1.35], "hint": "Finta! Espere o anel voltar", "feint": true},
	"cervo": {"beats": [1.2], "hint": "Galhada! Toque no anel"},
	"cabra": {"beats": [1.1], "hint": "Cabeçada! Toque no anel"},
	"marmota": {"beats": [0.8, 1.2], "hint": "Mordidinhas! 2 toques"},
	"aguia": {"beats": [1.45], "hint": "Mergulho! Espere ela descer", "feint": true},
	"aguia_real": {"beats": [1.4], "hint": "Mergulho! Espere ela descer", "feint": true},
	"aguia_real_furia": {"beats": [0.8, 1.2, 1.6], "need": 2, "hint": "TEMPESTADE! 3 toques"},
	"abutre": {"beats": [0.9, 1.35], "hint": "Bicada dupla! 2 toques"},
	"leopardo": {"beats": [1.3], "hint": "Bote! Espere o anel", "feint": true},
	"dente_frio": {"beats": [1.0, 1.5], "hint": "Presas! 2 toques"},
	"dente_frio_furia": {"beats": [0.7, 1.0, 1.3, 1.6], "need": 3, "hint": "NEVASCA! 4 toques"},
	"eco_sombra": {"beats": [1.3], "hint": "Toque no anel"},
	"sombra_final": {"beats": [1.0, 1.5], "hint": "Garras de gelo! 2 toques"},
	"mira": {"beats": [0.95], "hint": "Toque para soltar a flecha!"},
}

var id := "coelho"
var pat: Dictionary = {}
var beats: Array = []
var marks: Array = []       # por batida: 0 = pendente, 1 = bom, 2 = perfeito, -1 = errou
var need := 1
var mash := 0
var taps := 0
var win := WINDOW
var total := 1.0
var lead_at := 0.0
var t := 0.0
var lead_sent := false
var resolved := false
var ok := false
var best := 0
var acertos := 0
var completo := false       # acertou todas as batidas de um desafio com 2 ou mais
var color := Color("8fc0ff")
var robot := -1.0           # teste: chance de acerto do robô (-1 = gente jogando)
var pop := 0.0
var fade := 1.0
var msg := ""
var msg_col := Color.WHITE
var font: Font
var icon_tex: Texture2D


## strike_lead = quanto antes do golpe a animação começa. easy = anel mais lento e mais folga.
func setup(pattern: String, strike_lead: float, easy: bool, slow := 1.0) -> void:
	id = pattern
	pat = PATTERNS.get(pattern, PATTERNS["coelho"])
	var k := (1.3 if easy else 1.0) * slow
	win = WINDOW * (1.6 if easy else 1.0) * lerpf(1.0, slow, 0.5)
	mash = int(pat.get("mash", 0))
	if mash > 0:
		if easy:
			mash = 4
		total = float(pat["time"]) * k
	else:
		for b in pat["beats"]:
			beats.append(float(b) * k)
			marks.append(0)
		total = float(beats[-1]) + win
	need = int(pat.get("need", beats.size()))
	lead_at = maxf(0.0, total - strike_lead)


func _ready() -> void:
	z_index = 60
	font = UiKit.bold_font()
	icon_tex = Art.tex("it_b_perf" if id == "mira" else "p1")
	Sfx.play("intent", 1.2, -4.0)


func _input(e: InputEvent) -> void:
	var tap := false
	if e is InputEventScreenTouch:
		tap = e.pressed
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		tap = e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	elif e is InputEventKey:
		tap = e.pressed and not e.echo and e.keycode == KEY_SPACE
	if tap and not resolved:
		get_viewport().set_input_as_handled()
		touch()


func touch() -> void:
	if resolved:
		return
	pop = 1.0
	if mash > 0:
		taps += 1
		Sfx.play("click", 1.0 + taps * 0.08)
		if taps >= mash:
			_resolve(true, 1)
		return
	# a batida pendente mais próxima
	var i := marks.find(0)
	if i < 0:
		return
	var d := absf(t - float(beats[i]))
	if d <= win:
		marks[i] = 2 if d <= PERFECT * (win / WINDOW) else 1
		_say("Perfeito!" if marks[i] == 2 else "Bom!", Color("ffe08a") if marks[i] == 2 else Color("9be3a0"))
		Sfx.play("chime" if marks[i] == 2 else "tick", 1.0 + 0.15 * i)
	else:
		marks[i] = -1
		_say("Cedo!", Color("ff9a8a"))
		Sfx.play("nope", 1.2, -6.0)
	_check()


## O desafio só termina depois da última batida: todos os toques contam.
func _check() -> void:
	if marks.find(0) < 0:
		fecha()


## Conta os acertos e encerra (também quando o golpe chega antes do fim).
func fecha() -> void:
	if resolved:
		return
	acertos = 0
	var top := 0
	for m in marks:
		if m > 0:
			acertos += 1
			top = maxi(top, m)
	completo = marks.size() > 1 and acertos == marks.size()
	if completo:
		_say("Completo!", Color("ffe08a"))
	elif marks.size() > 2 and acertos > 0:
		_say(tr("%d de %d") % [acertos, marks.size()], Color("9be3a0") if acertos >= need else Color("ff9a8a"))
	_resolve(mash == 0 and acertos >= need, top)


func _resolve(good: bool, quality: int) -> void:
	if resolved:
		return
	resolved = true
	ok = good
	best = quality if good else 0
	done.emit()


func _say(s: String, c: Color) -> void:
	msg = s
	msg_col = c


func _process(delta: float) -> void:
	t += delta
	pop = maxf(0.0, pop - delta * 5.0)
	if robot >= 0.0 and not resolved:
		if mash > 0:
			if t > 0.2 * (taps + 1) and robot > 0.5:
				touch()
		else:
			var j := marks.find(0)
			if j >= 0 and t >= float(beats[j]) and robot > 0.5:
				touch()
	# batida que passou sem toque
	if not resolved and mash == 0:
		var i := marks.find(0)
		if i >= 0 and t > float(beats[i]) + win:
			marks[i] = -1
			_say("Tarde!", Color("ff9a8a"))
			_check()
	if not lead_sent and t >= lead_at:
		lead_sent = true
		lead.emit()
	if t >= total and not resolved:
		fecha()
	if resolved and t > total + 0.15:
		fade -= delta * 5.0
		modulate.a = maxf(0.0, fade)
		if fade <= 0.0:
			queue_free()
			return
	queue_redraw()


## Raio do anel que fecha para a batida em tb.
func _ring_r(tb: float) -> float:
	var left := tb - t
	if bool(pat.get("feint", false)):
		# finta: fecha quase tudo, volta e só então fecha de verdade
		var f := clampf(t / tb, 0.0, 1.0)
		if f < 0.42:
			return lerpf(R0 + 210.0, R0 + 26.0, f / 0.42)
		if f < 0.62:
			return lerpf(R0 + 26.0, R0 + 150.0, sin((f - 0.42) / 0.2 * PI * 0.5))
		return lerpf(R0 + 150.0, R0, (f - 0.62) / 0.38) - maxf(0.0, -left) * 200.0
	return R0 + left * 260.0


func _draw() -> void:
	var gold := Color("ffd34f")
	var now_ok := false
	# alvo
	draw_circle(Vector2.ZERO, R0 + 10.0, Color(0, 0, 0, 0.42))
	draw_circle(Vector2.ZERO, R0 * (1.0 + 0.12 * pop), Color(color.r, color.g, color.b, 0.34))
	if mash > 0:
		var f := clampf(float(taps) / mash, 0.0, 1.0)
		draw_arc(Vector2.ZERO, R0 + 6.0, 0, TAU, 48, Color(1, 1, 1, 0.3), 16.0, true)
		if f > 0.0:
			draw_arc(Vector2.ZERO, R0 + 6.0, -PI / 2.0, -PI / 2.0 + TAU * f, 48, Color("9be3a0") if f >= 1.0 else gold, 16.0, true)
		var tf := clampf(1.0 - t / total, 0.0, 1.0)
		draw_rect(Rect2(-90, R0 + 30, 180, 12), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-88, R0 + 32, 176 * tf, 8), Color("ff8a5a"))
		if not resolved:
			# mão "batendo"
			var b := 1.0 + 0.14 * absf(sin(t * 12.0))
			draw_arc(Vector2.ZERO, (R0 + 34.0) * b, 0, TAU, 40, Color(1, 0.85, 0.4, 0.5), 5.0, true)
	else:
		for i in beats.size():
			if marks[i] != 0:
				continue
			var r := _ring_r(float(beats[i]))
			if r < R0 - 34.0 or r > R0 + 330.0:
				continue
			var inside := absf(t - float(beats[i])) <= win
			now_ok = now_ok or inside
			var first := marks.find(0) == i
			var a := clampf(1.15 - (r - R0) / 330.0, 0.15, 1.0) * (1.0 if first else 0.55)
			draw_arc(Vector2.ZERO, r, 0, TAU, 56, Color(0, 0, 0, 0.45 * a), 16.0, true)
			var rc := Color("8dff9a") if inside else gold
			draw_arc(Vector2.ZERO, r, 0, TAU, 56, Color(rc.r, rc.g, rc.b, a), 10.0, true)
	draw_arc(Vector2.ZERO, R0, 0, TAU, 48, Color("8dff9a") if now_ok or ok else (Color("ff8a7a") if resolved else Color.WHITE), 7.0, true)
	if icon_tex:
		var s := 124.0 * (1.0 + 0.2 * pop)
		draw_texture_rect(icon_tex, Rect2(-s * 0.5, -s * 0.5, s, s), false)
	# bolinhas das batidas
	if beats.size() > 1:
		for i in beats.size():
			var p := Vector2((i - (beats.size() - 1) * 0.5) * 34.0, R0 + 36.0)
			draw_circle(p, 13.0, Color(0, 0, 0, 0.6))
			draw_circle(p, 10.0, [Color("ff8a7a"), Color(1, 1, 1, 0.55), Color("9be3a0"), Color("ffe08a")][int(marks[i]) + 1])
	_center(str(pat["hint"]) if msg == "" else msg, -R0 - 44.0, 30 if msg == "" else 40, Color.WHITE if msg == "" else msg_col)


func _center(s: String, y: float, fs: int, col: Color) -> void:
	s = tr(s)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# mantém o texto dentro da tela mesmo com o alvo perto da borda
	var x := clampf(-w * 0.5, 14.0 - position.x, 886.0 - position.x - w)
	draw_string_outline(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
