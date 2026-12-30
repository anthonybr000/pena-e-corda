extends RefCounted
## Fábrica de pequenos widgets desenhados (barras, ícones, chips, retratos, botão de habilidade).

const Piece = preload("res://scripts/piece.gd")
const Actor = preload("res://scripts/actor.gd")
const UiKit = preload("res://scripts/ui_kit.gd")
const Art = preload("res://scripts/art.gd")

# ícones especiais (além das peças 0-6 e dos materiais)
const IC_ICE := 99
const IC_ACORN := 98
const IC_SWORD := 97
const IC_STAR := 96
const IC_MOVES := 95
const IC_HEART := 94
const IC_SKULL := 93
const IC_LOCK := 92
const IC_SCROLL := 91


static func _text(ci: CanvasItem, font: Font, pos: Vector2, txt: String, fsz: int, col: Color, outline := 5, outline_col := Color(0.08, 0.05, 0.02, 0.85)) -> void:
	if outline > 0:
		ci.draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, outline, outline_col)
	ci.draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)


static func _text_c(ci: CanvasItem, font: Font, center: Vector2, txt: String, fsz: int, col: Color, outline := 5) -> void:
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	_text(ci, font, Vector2(center.x - w * 0.5, center.y + fsz * 0.34), txt, fsz, col, outline)


static func star_points(c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 10:
		var rr := s if k % 2 == 0 else s * 0.47
		var a := -PI / 2.0 + TAU * k / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


## Estrela com contorno escuro e brilho (usada no mapa, chips e resultado).
static func draw_star(ci: CanvasItem, c: Vector2, s: float, on: bool) -> void:
	Art.draw(ci, "star1" if on else "star0", c, s * 2.5)


class Bar extends Control:
	var max_v := 100.0
	var value := 100.0
	var shown := 100.0
	var ghost := 100.0
	var fill := Color("e5484d")
	var shield := 0.0
	var show_text := true
	var flash := 0.0
	var font: Font
	var low_warn := 0.0   # pulsa em vermelho abaixo desta fração (0 = desligado)
	var t := 0.0
	## dano já contratado: [[quantidade, cor, em quantas parcelas], ...] — os pedaços da barra que vão sumir
	var previsto: Array = []

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(v: float, instant := false) -> void:
		if v < value:
			flash = 1.0
		value = clampf(v, 0.0, max_v)
		if instant:
			shown = value
			ghost = value

	func _process(delta: float) -> void:
		t += delta
		shown = lerpf(shown, value, 1.0 - exp(-10.0 * delta))
		if ghost > shown:
			ghost = move_toward(ghost, shown, max_v * 0.5 * delta)
		else:
			ghost = shown
		flash = maxf(0.0, flash - delta * 3.0)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var rad := int(size.y * 0.5)
		var low := low_warn > 0.0 and value / maxf(max_v, 1.0) <= low_warn and value > 0.0
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.09, 0.06, 0.035, 0.92)
		bg.border_color = Color("e2c072") if not low else Color(1.0, 0.45 + 0.3 * sin(t * 8.0), 0.35)
		bg.set_border_width_all(3)
		bg.set_corner_radius_all(rad)
		bg.anti_aliasing = true
		bg.shadow_color = Color(0, 0, 0, 0.45)
		bg.shadow_size = 3
		bg.shadow_offset = Vector2(0, 3)
		draw_style_box(bg, r)
		var inner := r.grow(-5)
		var fr := StyleBoxFlat.new()
		fr.set_corner_radius_all(int(inner.size.y * 0.5))
		fr.anti_aliasing = true
		if ghost > shown + 0.1:
			fr.bg_color = Color(1, 0.95, 0.8, 0.85)
			draw_style_box(fr, Rect2(inner.position, Vector2(inner.size.x * ghost / max_v, inner.size.y)))
		if shown > 0.2:
			var fw := maxf(inner.size.y, inner.size.x * shown / max_v)
			fr.bg_color = fill.darkened(0.25).lerp(Color.WHITE, flash * 0.6)
			draw_style_box(fr, Rect2(inner.position, Vector2(fw, inner.size.y)))
			fr.bg_color = fill.lerp(Color.WHITE, flash * 0.6)
			draw_style_box(fr, Rect2(inner.position, Vector2(fw, inner.size.y * 0.78)))
			draw_rect(Rect2(inner.position + Vector2(inner.size.y * 0.4, 2), Vector2(maxf(0.0, fw - inner.size.y * 0.8), inner.size.y * 0.22)), Color(1, 1, 1, 0.3))
		# o que ainda vai ser perdido pisca na ponta da barra, um risco por parcela
		var fim := shown
		for pr in previsto:
			var q := minf(float(pr[0]), fim)
			if q < 0.5:
				continue
			var x1 := inner.position.x + inner.size.x * fim / max_v
			var x0 := inner.position.x + inner.size.x * (fim - q) / max_v
			var cor: Color = pr[1]
			var pul := 0.5 + 0.5 * sin(t * 5.0)
			var rc := Rect2(x0, inner.position.y + 1, maxf(3.0, x1 - x0), inner.size.y - 2)
			var fp := StyleBoxFlat.new()
			fp.bg_color = Color(cor, 0.62 + 0.33 * pul)
			fp.set_corner_radius_all(int(minf(rc.size.x, rc.size.y) * 0.4))
			draw_style_box(fp, rc)
			for k in range(1, int(pr[2])):
				var x := lerpf(x0, x1, float(k) / int(pr[2]))
				draw_line(Vector2(x, rc.position.y), Vector2(x, rc.end.y), Color(0, 0, 0, 0.55), 2.0)
			fim -= q
		if shield > 0.5:
			var sw := minf(1.0, shield / max_v) * inner.size.x
			fr.bg_color = Color(0.4, 0.68, 1.0, 0.6)
			fr.border_color = Color("cfe4ff")
			fr.set_border_width_all(2)
			draw_style_box(fr, Rect2(inner.position + Vector2(inner.size.x - sw, 0), Vector2(sw, inner.size.y)))
		if show_text:
			var txt := "%d / %d" % [int(ceil(value)), int(max_v)]
			var fsz := int(size.y * 0.6)
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var pos := Vector2((size.x - w) * 0.5, size.y * 0.5 + fsz * 0.36)
			draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 6, Color(0.08, 0.05, 0.02, 0.9))
			draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)


class Icon extends Control:
	var kind := 0
	var mat := ""
	var radius := 14.0
	var t := 0.0
	var pulse := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func bump() -> void:
		pulse = 1.0

	func _process(delta: float) -> void:
		if pulse > 0.0:
			pulse = maxf(0.0, pulse - delta * 4.0)
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := radius * (1.0 + 0.35 * pulse)
		if mat != "" and Art.has("it_" + mat):
			# item ilustrado (art/it_*.svg), um pouco maior que o raio pedido
			var s := r * 2.5
			draw_texture_rect(Art.tex("it_" + mat), Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
			return
		if kind == 4 and mat == "":
			Art.draw(self, "coin00", c, r * 2.6)
			return
		var tx := ""
		match kind:
			IC_ICE: tx = "ui_gelo"
			IC_ACORN: tx = "p9"
			IC_SWORD: tx = "ui_espada"
			IC_STAR: tx = "star1"
			IC_MOVES: tx = "ui_passos"
			IC_HEART, 5: tx = "ui_saude"
			IC_LOCK: tx = "ui_cadeado"
			IC_SCROLL: tx = "ui_missao"
			6: tx = "eq_pontas"
			_: tx = "p%d" % clampi(kind, 0, 4)
		Art.draw(self, tx, c, r * 2.5)


## Botão de habilidade com progresso radial. Quando pronto: dourado, pulsando, "PRONTO!".
class SkillButton extends Control:
	const CHEIO := 0.995    # a mesma conta da batalha: "100%" na tela é sempre pronto
	signal fired
	var meter := 0.0
	var shown := 0.0
	var t := 0.0
	var hover := false
	var enabled := true
	var font: Font
	var ready_t := 0.0
	var press := 0.0
	var caption := "Disparo Certeiro"
	var power := "mira"
	var modo := ""          # "lobo": botão do companheiro (marrom, pata)
	var na_fila := false    # tocado durante a cascata: dispara assim que o tabuleiro parar

	func set_power(id: String) -> void:
		power = id
		caption = GameData.POWERS[id]["name"]
		tooltip_text = ""
		queue_redraw()

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Disparo Certeiro: junte Penas (roxas) para carregar.\nQuando estiver PRONTO, toque nele."
		mouse_entered.connect(func(): hover = true)
		mouse_exited.connect(func(): hover = false)

	func ready_to_fire() -> bool:
		return meter >= CHEIO

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			try_fire()
			accept_event()

	func try_fire() -> void:
		press = 1.0
		if ready_to_fire() and enabled:
			fired.emit()
		else:
			Sfx.play("nope", 1.3, -8.0)

	func _process(delta: float) -> void:
		t += delta
		press = maxf(0.0, press - delta * 5.0)
		shown = lerpf(shown, meter, 1.0 - exp(-8.0 * delta))
		if ready_to_fire() and enabled:
			ready_t += delta
		else:
			ready_t = 0.0
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		var rdy := ready_to_fire() and enabled
		var lobo := modo == "lobo"
		var cav := modo == "cavaleiro"
		var sc := 1.0 - press * 0.08 + (0.05 * sin(t * 6.0) if rdy else 0.0)
		r *= sc
		if rdy:
			var p := 0.5 + 0.5 * sin(t * 6.0)
			draw_circle(c, r * (1.42 + 0.1 * p), Color(1.0, 0.8, 0.3, 0.12 + 0.12 * p))
			draw_circle(c, r * (1.22 + 0.06 * p), Color(1.0, 0.85, 0.35, 0.22 + 0.15 * p))
			for i in 8:
				var a := t * 1.4 + TAU * i / 8.0
				var d := Vector2.from_angle(a)
				draw_line(c + d * r * 1.18, c + d * r * (1.38 + 0.08 * p), Color(1, 0.9, 0.5, 0.75), 4.0, true)
		if na_fila:
			for i in 3:
				var a := t * 7.0 + TAU * i / 3.0
				draw_arc(c, r + 20, a, a + 0.9, 12, Color(1, 0.95, 0.7, 0.95), 7.0, true)
		# moldura de latão
		draw_circle(c + Vector2(0, 5), r + 12, Color(0, 0, 0, 0.4))
		draw_circle(c, r + 12, Color("3a240f"))
		draw_circle(c, r + 9, Color("c9a54a") if rdy else Color("8a6a3a"))
		draw_circle(c, r + 3, Color(0.08, 0.05, 0.1, 0.95))
		# progresso radial
		var prog := clampf(shown, 0.0, 1.0)
		if prog > 0.003:
			draw_arc(c, r - 2, -PI / 2.0, -PI / 2.0 + TAU * prog, 72, Color("f2c94c") if rdy else (Color("d9955a") if lobo else Color("c4d2ea") if cav else Color("b98af7")), 11.0, true)
		# reserva: a sobra das Penas fica guardada para a próxima carga (anel interno)
		var res := clampf(shown - 1.0, 0.0, 1.0)
		if res > 0.003:
			draw_arc(c, r + 6, -PI / 2.0, -PI / 2.0 + TAU * res, 72, Color("ffd98a") if cav else Color("c9a6ff"), 9.0 if cav else 5.0, true)
		# marcas de 25%
		for i in 4:
			var d := Vector2.from_angle(-PI / 2.0 + TAU * i / 4.0)
			draw_line(c + d * (r - 8), c + d * (r + 4), Color(0, 0, 0, 0.5), 2.0, true)
		var inner := (Color("b0703a") if rdy else Color("4a3020")) if lobo else (Color("6d7f9e") if rdy else Color("333c4e")) if cav else (Color("7c52c9") if rdy else Color("34264f"))
		draw_circle(c, r - 9, inner.darkened(0.25))
		draw_circle(c + Vector2(0, -2), r - 12, inner)
		draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.25, Color(1, 1, 1, 0.12))
		if lobo:
			Art.draw(self, "ui_pata", c, r * 1.35, Color.WHITE if rdy else Color(0.8, 0.72, 0.62, 0.9))
		elif cav:
			# um círculo: a arma; dois: a oração
			Art.draw(self, "ui_oracao" if meter >= 2.0 * CHEIO else str(GameData.CAV_ARMAS[GameData.cav_arma]["icon"]), c, r * 1.7, Color.WHITE if rdy else Color(0.74, 0.76, 0.82, 0.9))
			for i in 2:
				var q := c + Vector2.from_angle(-PI / 2.0 + (i - 0.5) * 0.52) * (r + 14)
				draw_circle(q, 9.0, Color("2a1c0c"))
				draw_circle(q, 6.5, (Color("eaf1ff") if i == 0 else Color("ffd45a")) if meter >= (i + 1) * CHEIO else Color(0.25, 0.24, 0.3))
		else:
			Art.draw(self, "ui_solar" if power == "solar" else "ui_corda" if power == "corda" else "eq_" + (str(GameData.gear_on["arco"]) if str(GameData.gear_on["arco"]) != "" else "arco"), c, r * 1.75, Color.WHITE if rdy else Color(0.72, 0.68, 0.82, 0.9))
		# selo de estado
		var txt := (tr("MORDER!") if lobo else (tr("ORAÇÃO!") if meter >= 2.0 * CHEIO else tr("GOLPE!")) if cav else tr("PRONTO!")) if rdy else "%d%%" % mini(99, int(floor(prog * 100)))
		if rdy and res > 0.003 and not cav:
			txt += " +%d%%" % int(round(res * 100))
		var fsz := 27 if rdy else 26
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var pill := Rect2(c.x - w * 0.5 - 14, c.y + r + 2, w + 28, fsz + 14)
		var sbx := StyleBoxFlat.new()
		sbx.bg_color = Color("eeae36") if rdy else Color(0.12, 0.08, 0.15, 0.95)
		sbx.border_color = Color("6b3c05") if rdy else Color("8a6a3a")
		sbx.set_border_width_all(3)
		sbx.set_corner_radius_all(14)
		sbx.anti_aliasing = true
		draw_style_box(sbx, pill)
		var pos := Vector2(c.x - w * 0.5, pill.position.y + pill.size.y * 0.5 + fsz * 0.34)
		draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 6, Color("4a2a04") if rdy else Color(0, 0, 0, 0.8))
		draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE if rdy else Color("dccbf5"))
		if hover:
			draw_arc(c, r + 15, 0, TAU, 48, Color(1, 1, 1, 0.55), 3.0, true)


class Stars extends Control:
	var count := 0
	var lit := 0
	var star_size := 26.0
	var anim := []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in count:
			var c := Vector2(size.x * 0.5 + (i - (count - 1) * 0.5) * star_size * 2.3, size.y * 0.5)
			var s := star_size
			if count == 3 and i == 1:
				c.y -= star_size * 0.3
				s *= 1.15
			if i < anim.size():
				s *= anim[i]
			if s < 0.5:
				continue
			var on := i < lit
			if on and i < anim.size() and float(anim[i]) > 1.05:
				draw_circle(c, s * 1.3, Color(1, 0.9, 0.5, 0.25))
			Art.draw(self, "star1" if on else "star0", c, s * 2.5)


## Chip de recurso padronizado: ícone + número (+ rótulo opcional). Use set_value para atualizar.
class Chip extends PanelContainer:
	var icon_node: Control
	var lbl: Label
	var name_lbl: Label

	func set_value(v, animate := true) -> void:
		var txt := str(v) if typeof(v) == TYPE_STRING else UiKit.fmt_int(float(v))
		if lbl.text == txt:
			return
		lbl.text = txt
		if animate and is_inside_tree():
			pivot_offset = size * 0.5
			scale = Vector2(1.12, 1.12)
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
		if icon_node and icon_node.has_method("bump") and animate:
			icon_node.bump()

	func set_state(state: String) -> void:
		theme_type_variation = {"done": "ChipDone", "alert": "ChipAlert"}.get(state, "Chip")


## kind: índice de ícone (peça 0-6 ou IC_*) ou -1 para usar mat.
static func chip(kind: int, value, mat := "", text := "", col := Color(0, 0, 0, 0), fsz := 22, tip := "") -> Chip:
	var c := Chip.new()
	c.theme_type_variation = "Chip"
	c.mouse_filter = Control.MOUSE_FILTER_PASS if tip != "" else Control.MOUSE_FILTER_IGNORE
	c.tooltip_text = tip
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(h)
	var ic := icon(maxi(kind, 0), fsz * 0.62, mat)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	c.icon_node = ic
	var vc: Color = col
	if col.a == 0.0:
		vc = UiKit.CREAM
		if mat != "" and GameData.MATERIALS.has(mat):
			vc = (GameData.MATERIALS[mat]["color"] as Color).lightened(0.35)
		elif kind == 4:
			vc = UiKit.GOLD
	var txt := str(value) if typeof(value) == TYPE_STRING else UiKit.fmt_int(float(value))
	c.lbl = UiKit.label(txt, fsz, vc, 5, HORIZONTAL_ALIGNMENT_LEFT, true)
	c.lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c.lbl)
	if text != "":
		c.name_lbl = UiKit.label(text, maxi(14, fsz - 5), Color(1, 1, 1, 0.78), 3)
		c.name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(c.name_lbl)
	return c


## Mini-retrato de um inimigo desenhado pelo mesmo código da batalha (actor.gd), num medalhão.
class Portrait extends Control:
	const FRAMES := {
		"alvo": [0.0, -118.0, 250.0], "alvo2": [0.0, -112.0, 260.0],
		"coelho": [-12.0, -92.0, 205.0], "raposa": [-8.0, -82.0, 265.0],
		"corvo": [10.0, -122.0, 250.0], "javali": [-14.0, -64.0, 240.0],
		"javali_rei": [-14.0, -64.0, 240.0], "lobo": [-6.0, -86.0, 290.0],
		"lobo_alfa": [-6.0, -86.0, 290.0], "arch": [10.0, -112.0, 240.0],
		"mastim": [-6.0, -82.0, 280.0], "lobinho": [-6.0, -80.0, 260.0], "filhote": [-6.0, -58.0, 170.0], "urso": [-10.0, -86.0, 300.0],
		"sapo": [-4.0, -56.0, 210.0], "caranguejo": [0.0, -56.0, 250.0], "gaivota": [10.0, -112.0, 250.0],
		"batedor": [-8.0, -156.0, 150.0], "arqueiro": [-10.0, -156.0, 150.0], "armadilheiro": [-8.0, -158.0, 160.0], "brutamontes": [-12.0, -158.0, 200.0],
		"nico": [-6.0, -138.0, 140.0], "cardo": [-10.0, -178.0, 170.0], "guarda": [-10.0, -172.0, 170.0], "iris": [-10.0, -158.0, 155.0],
		"goblin": [-10.0, -116.0, 150.0], "goblin_rei": [-10.0, -178.0, 190.0], "pirata": [-10.0, -160.0, 155.0],
		"sombra": [-6.0, -176.0, 170.0], "sombra_alada": [0.0, -150.0, 330.0],
		# Ato 2: bicho inteiro com folga para o lado da cabeça; gente e espectros, busto
		"lebre": [-13.0, -98.0, 185.0], "marmota": [3.0, -59.0, 158.0], "texugo": [2.0, -56.0, 148.0], "lince": [-4.0, -79.0, 162.0],
		"leopardo": [15.0, -77.0, 213.0], "dente_frio": [6.0, -96.0, 243.0], "lobo_geada": [2.0, -84.0, 204.0], "gaviao": [1.0, -128.0, 176.0],
		"aguia": [2.0, -141.0, 193.0], "aguia_real": [2.0, -141.0, 193.0], "abutre": [2.0, -129.0, 189.0], "morcego": [21.0, -131.0, 152.0],
		"corvo_geada": [2.0, -126.0, 185.0], "auroque": [-36.0, -76.0, 190.0], "auroque_branco": [-36.0, -76.0, 190.0], "cervo": [-21.0, -118.0, 224.0],
		"cabra": [-19.0, -78.0, 151.0], "urso_caverna": [-29.0, -76.0, 202.0], "aranha": [-3.0, -43.0, 150.0], "aranha_albina": [-3.0, -43.0, 150.0],
		"escorpiao": [-23.0, -55.0, 190.0], "centopeia": [-10.0, -43.0, 192.0], "moreia": [-14.0, -77.0, 169.0], "polvo": [-8.0, -72.0, 153.0],
		"polvo_gigante": [-8.0, -72.0, 153.0], "grilo": [-2.0, -46.0, 129.0], "salamandra": [10.0, -43.0, 137.0], "espectro": [-6.0, -176.0, 170.0],
		"eco_sombra": [-6.0, -176.0, 170.0], "teodor": [-10.0, -172.0, 180.0], "bram": [-8.0, -168.0, 170.0], "urso_branco": [-29.0, -76.0, 202.0],
		"guarda_geada": [-10.0, -172.0, 170.0], "guardiao_gelo": [-10.0, -178.0, 200.0], "eco_cardo": [-10.0, -178.0, 170.0],
		"eco_grumo": [-10.0, -178.0, 190.0], "eco_teodor": [-10.0, -172.0, 180.0], "corvo_espectro": [2.0, -126.0, 185.0],
		"cavaleiro": [-8.0, -168.0, 190.0], "cavalo": [-40.0, -170.0, 190.0], "cavalo_natal": [-40.0, -180.0, 200.0], "coracao_fungico": [0.0, -190.0, 230.0], "goblin_pai": [-10.0, -178.0, 200.0],
		"goblin_xama": [-10.0, -116.0, 150.0], "goblin_guerreiro": [-10.0, -116.0, 150.0], "batedor_mina": [-8.0, -156.0, 150.0], "batedor_fungo": [-8.0, -156.0, 150.0],
		"arqueiro_mina": [-10.0, -156.0, 150.0], "arqueiro_fungo": [-10.0, -156.0, 150.0], "armadilheiro_mina": [-8.0, -158.0, 160.0],
		"brutamontes_mina": [-12.0, -158.0, 200.0], "brutamontes_fungo": [-12.0, -158.0, 200.0], "auroque_brasa": [-36.0, -76.0, 190.0],
		"urso_espectro": [-29.0, -76.0, 202.0], "vigia_espectro": [-10.0, -172.0, 180.0],
	}
	var look := "alvo"
	var boss := false
	var ring := Color("8a6a3a")
	var actor: Node2D
	var on_parchment := true

	static var _mask: Shader

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		# o desenho do inimigo vai para um SubViewport e é recortado em círculo por shader
		var inner := size - Vector2(8, 8)
		var vp := SubViewport.new()
		vp.size = Vector2i(int(inner.x), int(inner.y))
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		vp.msaa_2d = Viewport.MSAA_2X
		add_child(vp)
		actor = Actor.new()
		actor.look = look
		actor.big = 1.0
		actor.bob_amp = 0.4
		# enquadramento por desenho: [centro x, centro y, tamanho] no espaço do actor
		var frame: Array = FRAMES.get(look, [0.0, -90.0, 240.0])
		var s: float = inner.x * 0.9 / float(frame[2])
		vp.add_child(actor)
		actor.scale = Vector2(s, s)
		actor.position = inner * 0.5 - Vector2(float(frame[0]), float(frame[1])) * s
		var tr := TextureRect.new()
		tr.texture = vp.get_texture()
		tr.position = Vector2(4, 4)
		tr.size = inner
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _mask == null:
			_mask = Shader.new()
			_mask.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat d = length(UV - vec2(0.5)) * 2.0;\n\tc.a *= 1.0 - smoothstep(0.95, 1.0, d);\n\tCOLOR = c;\n}\n"
		var m := ShaderMaterial.new()
		m.shader = _mask
		tr.material = m
		add_child(tr)

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.3))
		draw_circle(c, r, ring.darkened(0.4))
		draw_circle(c, r - 3, Color("c7d9b0") if not boss else Color("e6b9a0"))
		draw_circle(c + Vector2(0, r * 0.5), r * 0.46, Color(0.45, 0.6, 0.35, 0.35))


static func portrait(look: String, d := 76.0, boss := false) -> Portrait:
	var p := Portrait.new()
	p.look = look
	p.boss = boss
	p.ring = Color("b8402f") if boss else Color("8a6a3a")
	p.custom_minimum_size = Vector2(d, d)
	p.size = Vector2(d, d)
	return p


static func bar(sz: Vector2, col: Color) -> Bar:
	var b := Bar.new()
	b.custom_minimum_size = sz
	b.size = sz
	b.fill = col
	return b


static func icon(kind: int, r := 14.0, mat := "") -> Icon:
	var i := Icon.new()
	i.kind = kind
	i.mat = mat
	r *= 1.3
	i.radius = r
	i.custom_minimum_size = Vector2(r * 2.4, r * 2.4)
	return i


## Quadradinho de item: ícone grande e quantidade embaixo. need >= 0 mostra "tem/precisa" em verde ou
## vermelho; tocar abre a ficha do item (para que serve e onde conseguir).
static func tile(key: String, txt: String, state := 0, d := 92.0, on_tap := Callable(), paper := false) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.custom_minimum_size = Vector2(d, 0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot := PanelContainer.new()
	var border: Color = [Color("8a6a3a"), Color("6fbf5a"), Color("d0584a")][clampi(state, 0, 2)]
	slot.add_theme_stylebox_override("panel", UiKit.sb(Color("3b2d20") if state != 2 else Color("3f241e"), border, 3, 14, 4.0))
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(slot)
	var ic: Control
	if key == "coins":
		ic = icon(4, d * 0.22)
	elif key == "stars":
		ic = icon(IC_STAR, d * 0.2)
	else:
		ic = icon(0, d * 0.27, key)
	ic.custom_minimum_size = Vector2(d - 22, d - 26)
	slot.add_child(ic)
	var col: Color = [UiKit.CREAM, Color("b9f0a0"), Color("ff9a8a")][clampi(state, 0, 2)]
	if paper:
		v.add_child(UiKit.ink(txt, 18, [UiKit.INK, UiKit.P_BUY, UiKit.P_LACK][clampi(state, 0, 2)], HORIZONTAL_ALIGNMENT_CENTER, true))
	else:
		v.add_child(UiKit.label(txt, 17, col, 4, HORIZONTAL_ALIGNMENT_CENTER, true))
	if on_tap.is_valid():
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.gui_input.connect(_tap_input.bind(slot, on_tap))
	return v


## Toque simples que não atrapalha a rolagem da lista.
static func _tap_input(e: InputEvent, c: Control, cb: Callable) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			c.set_meta("tap", e.global_position)
		elif c.has_meta("tap"):
			var p: Vector2 = c.get_meta("tap")
			c.remove_meta("tap")
			if p.distance_to(e.global_position) < 18.0:
				Sfx.play("click", 1.2, -6.0)
				cb.call()


## Fileira de estados (fogo, gelo, veneno...): ícone redondo com o número do que falta ou do dano por jogada.
class Estados extends Control:
	var itens: Array = []        # [{"id", "art", "txt", "cor"}]
	var t := 0.0
	var pop := {}
	var font: Font
	var lado := 38.0
	var direita := false         # encosta na direita (placa do inimigo)

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func define(lista: Array) -> void:
		for n in lista:
			var velho := itens.filter(func(o): return o["id"] == n["id"])
			if velho.is_empty() or velho[0]["txt"] != n["txt"]:
				pop[n["id"]] = 1.0
		itens = lista
		queue_redraw()

	func largura() -> float:
		var w := 0.0
		for i in itens:
			w += lado + 6.0 + font.get_string_size(tr(str(i["txt"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 16.0
		return w

	func _process(delta: float) -> void:
		if itens.is_empty():
			return
		t += delta
		for k in pop.keys():
			pop[k] = float(pop[k]) - delta * 3.0
			if pop[k] <= 0.0:
				pop.erase(k)
		queue_redraw()

	func _draw() -> void:
		if itens.is_empty():
			return
		var w := largura()
		var esc := minf(1.0, size.x / maxf(1.0, w))
		var x := size.x - w * esc if direita else 0.0
		draw_set_transform(Vector2(x, size.y * 0.5), 0.0, Vector2(esc, esc))
		var px := 0.0
		for i in itens:
			var cor: Color = i["cor"]
			var txt := tr(str(i["txt"]))
			var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var k := 1.0 + 0.35 * float(pop.get(i["id"], 0.0))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(cor.darkened(0.78), 0.95)
			sb.border_color = cor
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(17)
			draw_style_box(sb, Rect2(px, -17, lado + 6.0 + tw + 10.0, 34))
			Art.draw(self, str(i["art"]), Vector2(px + lado * 0.5, 0), lado * k)
			draw_string_outline(font, Vector2(px + lado + 3.0, 7), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.8))
			draw_string(font, Vector2(px + lado + 3.0, 7), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, cor.lightened(0.45))
			px += lado + 6.0 + tw + 16.0
		draw_set_transform(Vector2.ZERO)


## Barra do Despertar: um fio dourado sob a placa de Arch. Enche com a saúde perdida; cheia, cresce e vira
## botão; ativa, mostra as jogadas que restam em três brasas.
class DespBar extends Control:
	signal tocou
	var valor := 0.0             # 0..1
	var visto := 0.0
	var jogadas := 0             # > 0 = Despertar ativo
	var total := 3
	var t := 0.0
	var abre := 0.0              # 0 = fio, 1 = botão
	var brilho := 0.0
	var aperta := 0.0
	var na_fila := false
	var font: Font

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_STOP

	func pronto() -> bool:
		return valor >= 0.999 and jogadas <= 0

	func sobe(v: float) -> void:
		if v > valor + 0.001:
			brilho = 1.0
		valor = clampf(v, 0.0, 1.0)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			aperta = 1.0
			if pronto():
				tocou.emit()

	func _process(delta: float) -> void:
		t += delta
		visto = lerpf(visto, valor, 1.0 - exp(-6.0 * delta))
		abre = move_toward(abre, 1.0 if pronto() or jogadas > 0 else 0.0, delta * 3.5)
		brilho = maxf(0.0, brilho - delta * 1.6)
		aperta = maxf(0.0, aperta - delta * 5.0)
		queue_redraw()

	func _draw() -> void:
		var e := abre * abre * (3.0 - 2.0 * abre)
		var h := lerpf(12.0, 46.0, e) * (1.0 - 0.06 * aperta)
		var cy := size.y * 0.5
		var x0 := lerpf(34.0, 0.0, e)
		var r := Rect2(x0, cy - h * 0.5, size.x - x0, h)
		var pul := 0.5 + 0.5 * sin(t * 5.0)
		var ouro := Color("ffc23a")
		if e > 0.02:
			var ha := StyleBoxFlat.new()
			ha.bg_color = Color(0, 0, 0, 0)
			ha.shadow_color = Color(1.0, 0.62, 0.15, (0.30 + 0.35 * pul) * e)
			ha.shadow_size = int(10 + 8 * pul)
			ha.set_corner_radius_all(int(h * 0.5))
			draw_style_box(ha, r)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.10, 0.06, 0.03, 0.92)
		bg.border_color = Color("8a6a3a").lerp(Color("ffe7a0"), maxf(e, brilho))
		bg.set_border_width_all(2)
		bg.set_corner_radius_all(int(h * 0.5))
		bg.anti_aliasing = true
		draw_style_box(bg, r)
		var inner := r.grow(-3.0)
		var f := visto if jogadas <= 0 else float(jogadas) / total
		if f > 0.01:
			var w := maxf(inner.size.y, inner.size.x * f)
			var a := Color("c8641a")
			var pts := PackedVector2Array()
			var cs := PackedColorArray()
			# degradê da brasa ao ouro, com a ponta acesa
			var fr := StyleBoxFlat.new()
			fr.set_corner_radius_all(int(inner.size.y * 0.5))
			fr.bg_color = a.lerp(ouro, 0.45 + 0.4 * e)
			draw_style_box(fr, Rect2(inner.position, Vector2(w, inner.size.y)))
			pts.append_array([inner.position + Vector2(inner.size.y * 0.5, 0), inner.position + Vector2(w - inner.size.y * 0.5, 0), inner.position + Vector2(w - inner.size.y * 0.5, inner.size.y), inner.position + Vector2(inner.size.y * 0.5, inner.size.y)])
			cs.append_array([Color(a, 0.0), Color(1, 0.9, 0.5, 0.9), Color(ouro, 0.9), Color(a, 0.0)])
			if w > inner.size.y + 2.0:
				draw_polygon(pts, cs)
			draw_rect(Rect2(inner.position + Vector2(inner.size.y * 0.5, inner.size.y * 0.16), Vector2(maxf(0.0, w - inner.size.y), maxf(1.5, inner.size.y * 0.14))), Color(1, 1, 1, 0.4))
			var ponta := inner.position + Vector2(w - inner.size.y * 0.5, inner.size.y * 0.5)
			draw_circle(ponta, inner.size.y * (0.7 + 0.5 * brilho), Color(1, 0.95, 0.7, 0.5 + 0.5 * brilho))
			# um reflexo corre pela barra cheia
			if e > 0.5:
				var k := fmod(t * 0.55, 1.4)
				if k < 1.0:
					var x := inner.position.x + inner.size.y + k * maxf(0.0, w - inner.size.y * 2.0)
					draw_line(Vector2(x, inner.position.y + 2), Vector2(x - inner.size.y * 0.5, inner.end.y - 2), Color(1, 1, 1, 0.55), 9.0, true)
		# marcas de 25%
		if e < 0.4:
			for i in range(1, 4):
				var x := inner.position.x + inner.size.x * i / 4.0
				draw_line(Vector2(x, inner.position.y), Vector2(x, inner.end.y), Color(0, 0, 0, 0.45), 2.0)
			Art.draw(self, "ui_despertar", Vector2(14, cy), 34.0 + 8.0 * brilho, Color.WHITE if valor > 0.02 else Color(0.62, 0.6, 0.66))
		else:
			var txt := tr("DESPERTAR") if jogadas <= 0 else tr("DESPERTO · %d") % jogadas
			var fs := 25
			var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var cx := size.x * 0.5 + 18.0
			Art.draw(self, "ui_despertar", Vector2(cx - tw * 0.5 - 26.0, cy - 2), 50.0 + 5.0 * pul, Color(1, 1, 1, e))
			draw_string_outline(font, Vector2(cx - tw * 0.5, cy + 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0.28, 0.12, 0.0, e))
			draw_string(font, Vector2(cx - tw * 0.5, cy + 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.98, 0.88, e))
