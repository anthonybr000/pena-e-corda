extends RefCounted
## Tema e componentes de interface — "vila de arqueiros na serra":
## madeira, pergaminho, couro, latão/ouro e verde-floresta, tudo gerado por código.
##
## Cores com significado fixo (nunca trocar):
##   dourado  = ação principal / grátis      (button(..., true) ou style "gold")
##   verde    = comprar / melhorar           (style "buy")
##   vermelho = falta de recurso / alerta    (style "danger")
##   madeira  = secundário / navegação       (padrão)

const Lay = preload("res://scripts/lay.gd")
const Loc = preload("res://scripts/loc.gd")
const CREAM := Color("f5ecd7")
const GOLD := Color("f2c94c")
const GOLD_DARK := Color("b8862a")
const PANEL := Color(0.07, 0.11, 0.085, 0.94)
const GREEN := Color("2f4a37")

# paleta da vila
const INK := Color("3b2614")        # texto sobre pergaminho
const INK_SOFT := Color("6e5234")   # texto secundário sobre pergaminho
const PARCH := Color("f1e2bf")
const WOOD := Color("8a5a32")
const LEATHER := Color("2b2117")
const BRASS := Color("d9b25a")
const FOREST := Color("2f5a3a")

# cores com significado — sobre fundo escuro (C_) e sobre pergaminho (P_)
const C_ACTION := Color("f2c94c")
const C_BUY := Color("8fe07a")
const C_LACK := Color("ff7a6a")
const C_INFO := Color("a9cdff")
const C_MUTED := Color(1, 1, 1, 0.62)
const P_ACTION := Color("94600a")
const P_BUY := Color("2c7326")
const P_LACK := Color("b3321f")
const P_INFO := Color("27558f")

# hierarquia tipográfica
const FS_HERO := 56
const FS_TITLE := 36
const FS_HEAD := 26
const FS_BODY := 21
const FS_SMALL := 17

const BTN_FACES := {
	"wood": Color("8f5d33"), "gold": Color("eeae36"), "buy": Color("4c9a38"), "danger": Color("c4432e"),
}
const BTN_VARIANT := {"wood": "Button", "gold": "Primary", "buy": "Buy", "danger": "Danger"}
const BTN_OUTLINE := {
	"wood": Color("3a2110"), "gold": Color("6b3c05"), "buy": Color("1d4413"), "danger": Color("5a140a"),
}
const PREFS_PATH := "user://pena_corda_ui.cfg"
const TEXT_SCALES := [1.0, 1.12, 1.25]

static var _theme: Theme
static var _bold: Font
static var _body: Font
static var _tex := {}
static var text_scale := 1.0
static var _prefs_loaded := false
static var _tip_used := false


# ---------------- preferências da interface (arquivo próprio) ----------------

static func _load_prefs() -> void:
	if _prefs_loaded:
		return
	_prefs_loaded = true
	if GameData.args.has("textscale"):
		# testes/capturas: --textscale=1.25 simula "Tamanho do texto: Maior"
		text_scale = clampf(float(GameData.args.textscale), 0.8, 1.5)
		return
	if GameData.autotest:
		return
	var cf := ConfigFile.new()
	if cf.load(_prefs_path()) == OK:
		text_scale = clampf(float(cf.get_value("ui", "text_scale", 1.0)), 0.8, 1.5)


static func set_text_scale(v: float) -> void:
	_load_prefs()
	text_scale = v
	var cf := ConfigFile.new()
	cf.set_value("ui", "text_scale", v)
	cf.save(_prefs_path())
	_theme = null


## Teste de fluxo (--qa) e robôs usam um arquivo próprio para não mexer na preferência do jogador.
static func _prefs_path() -> String:
	return "user://qa_ui.cfg" if (GameData.autotest or GameData.args.has("qa")) else PREFS_PATH


static func text_scale_index() -> int:
	_load_prefs()
	var best := 0
	for i in TEXT_SCALES.size():
		if absf(float(TEXT_SCALES[i]) - text_scale) < absf(float(TEXT_SCALES[best]) - text_scale):
			best = i
	return best


static func fs(size: float) -> int:
	_load_prefs()
	# tela de celular: letras pequenas sobem mais que as grandes
	return int(round((13.0 + size * 0.8) * text_scale))


static func bold_font() -> Font:
	if _bold == null:
		_bold = _font("titulo")
	return _bold


## Fonte dos textos corridos.
static func body_font() -> Font:
	if _body == null:
		_body = _font("texto")
	return _body


## Fonte latina com as reservas para chinês, japonês e coreano (a do idioma atual vem primeiro,
## porque o mesmo ideograma tem desenho diferente em cada língua) e os símbolos.
static func _font(base: String) -> Font:
	var f := FontVariation.new()
	f.base_font = load("res://fonts/%s.ttf" % base)
	var order := ["ja", "zh", "ko", "ko2"]
	var cur := Loc.current()
	order.erase(cur)
	order.push_front(cur)
	if cur == "ko":
		order.erase("ko2")
		order.insert(1, "ko2")
	var fb: Array[Font] = []
	for n in order + ["sim2", "sim1"]:
		var p := "res://fonts/%s.ttf" % n
		if ResourceLoader.exists(p):
			fb.append(load(p))
	f.fallbacks = fb
	return f


## Troca de idioma: refaz fontes e tema.
static func reload_fonts() -> void:
	_bold = null
	_body = null
	_theme = null
	ThemeDB.fallback_font = body_font()


# ---------------- texturas geradas ----------------

static func _sd_rrect(p: Vector2, c: Vector2, half: Vector2, r: float) -> float:
	var q := (p - c).abs() - half + Vector2(r, r)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


## Botão "gordo": face com gradiente e brilho + base escura deslocada (bloco 3D).
## state: 0 normal, 1 hover, 2 pressionado, 3 desabilitado.
static func _img_button(face: Color, state: int, wood := false) -> Image:
	var w := 64
	var h := 64
	var base := 6.0
	var off := 4.0 if state == 2 else 0.0
	var f := face
	if state == 1:
		f = face.lightened(0.12)
	elif state == 2:
		f = face.darkened(0.05)
	elif state == 3:
		f = Color("7d776b")
		wood = false
	var ink := f.darkened(0.72)
	var base_col := f.darkened(0.48)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var ft := 1.0 + off
	var fb := h - 1.0 - base + off
	var fc := Vector2(w * 0.5, (ft + fb) * 0.5)
	var fh := Vector2(w * 0.5 - 1.0, (fb - ft) * 0.5)
	var bc := Vector2(w * 0.5, (1.0 + base + h - 1.0) * 0.5)
	var bh := Vector2(w * 0.5 - 1.0, (h - 2.0 - base) * 0.5)
	var rad := 13.0
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var df := _sd_rrect(p, fc, fh, rad)
			var db := _sd_rrect(p, bc, bh, rad)
			var d := minf(df, db)
			var a := clampf(0.5 - d, 0.0, 1.0)
			if a <= 0.0:
				continue
			var col: Color
			if d > -2.0:
				col = ink
			elif df < -2.0:
				var t := clampf((p.y - ft) / (fb - ft), 0.0, 1.0)
				col = f.lightened(0.2).lerp(f.darkened(0.13), t)
				if wood:
					var g := sin(p.y * 0.95 + sin(p.x * 0.09) * 2.4)
					col = col.darkened(0.09 * maxf(g, 0.0) * maxf(g, 0.0))
				if t < 0.42:
					col = col.lerp(Color.WHITE, 0.13 * (1.0 - t / 0.42))
				if df > -4.5:
					col = col.lightened(0.32) if p.y < fc.y else col.darkened(0.12)
			elif df < 0.0:
				col = ink
			else:
				col = base_col
			col.a = a
			img.set_pixel(x, y, col)
	return img


static func _img_parchment() -> Image:
	var w := 128
	var h := 128
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.06
	var c := Vector2(w * 0.5, h * 0.5)
	var half := Vector2(w * 0.5 - 1.0, h * 0.5 - 1.0)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := _sd_rrect(p, c, half, 18.0)
			var a := clampf(0.5 - d, 0.0, 1.0)
			if a <= 0.0:
				continue
			var col: Color
			if d > -3.0:
				col = Color("4a2f17")
			else:
				var edge := clampf((-d - 3.0) / 16.0, 0.0, 1.0)
				col = Color("c39a5c").lerp(PARCH, smoothstep(0.0, 1.0, edge))
				var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
				col = col.darkened(0.07 * n)
				if -d > 10.0 and -d < 11.6:
					col = col.lerp(Color("8a6a3a"), 0.5)
			col.a = a
			img.set_pixel(x, y, col)
	return img


static func _img_leather() -> Image:
	var w := 96
	var h := 96
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.18
	var c := Vector2(w * 0.5, h * 0.5)
	var half := Vector2(w * 0.5 - 1.0, h * 0.5 - 1.0)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := _sd_rrect(p, c, half, 14.0)
			var a := clampf(0.5 - d, 0.0, 1.0)
			if a <= 0.0:
				continue
			var col: Color
			if d > -2.0:
				col = Color("c9a54a")
			elif d > -4.0:
				col = Color("140e08")
			else:
				var t := p.y / h
				col = Color("33271b").lerp(Color("231a11"), t)
				col = col.lightened(0.05 * noise.get_noise_2d(x, y))
				var dd := -d
				if dd > 7.0 and dd < 8.6 and int(p.x + p.y) % 8 < 4:
					col = col.lerp(Color("c9a54a"), 0.5)
			col.a = a * 0.97
			img.set_pixel(x, y, col)
	return img


static func _img_toggle(on: bool) -> Image:
	var w := 62
	var h := 34
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var track := Color("4c9a38") if on else Color("8b7a62")
	var kc := Vector2(45.0 if on else 17.0, 16.0)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := _sd_rrect(p, Vector2(31, 17), Vector2(30, 14), 14.0)
			var dk := p.distance_to(kc) - 12.0
			var col := Color(0, 0, 0, 0)
			var a := clampf(0.5 - d, 0.0, 1.0)
			if a > 0.0:
				col = track.darkened(0.6) if d > -2.0 else track.darkened(0.25 * clampf(1.0 - (p.y - 3.0) / 8.0, 0.0, 1.0))
				col.a = a
			var ak := clampf(0.5 - dk, 0.0, 1.0)
			if ak > 0.0:
				var kcol := Color("3b2614") if dk > -2.0 else Color("fbf3df").lerp(Color("d9c9a3"), clampf((p.y - kc.y + 10.0) / 20.0, 0.0, 1.0))
				col = col.lerp(kcol, ak) if col.a > 0.0 else Color(kcol, ak)
			if col.a > 0.0:
				img.set_pixel(x, y, col)
	return img


static func _img_knob() -> Image:
	var s := 30
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var c := Vector2(15, 15)
	for y in s:
		for x in s:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c) - 13.0
			var a := clampf(0.5 - d, 0.0, 1.0)
			if a <= 0.0:
				continue
			var col := Color("3b2614") if d > -2.0 else BRASS.lightened(0.25).lerp(GOLD_DARK, clampf((p.y - 3.0) / 24.0, 0.0, 1.0))
			if p.distance_to(c + Vector2(-4, -5)) < 4.0:
				col = col.lerp(Color.WHITE, 0.5)
			col.a = a
			img.set_pixel(x, y, col)
	return img


static func _texture(key: String) -> Texture2D:
	if _tex.has(key):
		return _tex[key]
	var img: Image
	if key.begins_with("btn_"):
		var parts := key.split("_")
		var style := parts[1]
		img = _img_button(BTN_FACES[style], int(parts[2]), style == "wood")
	elif key == "parchment":
		img = _img_parchment()
	elif key == "leather":
		img = _img_leather()
	elif key == "toggle_on":
		img = _img_toggle(true)
	elif key == "toggle_off":
		img = _img_toggle(false)
	elif key == "knob":
		img = _img_knob()
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


static func _sbt(key: String, tm: float, tb: float, cl: float, ct: float, cr: float, cb: float, tile := false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _texture(key)
	s.texture_margin_left = tm
	s.texture_margin_right = tm
	s.texture_margin_top = tm
	s.texture_margin_bottom = tb
	s.content_margin_left = cl
	s.content_margin_right = cr
	s.content_margin_top = ct
	s.content_margin_bottom = cb
	if tile:
		s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return s


static func button_box(style: String, state: int) -> StyleBoxTexture:
	var off := 4.0 if state == 2 else 0.0
	return _sbt("btn_%s_%d" % [style, state], 16, 18, 18, 6 + off, 18, 12 - off)


static func parchment_box(top := 22.0) -> StyleBoxTexture:
	return _sbt("parchment", 30, 30, 32, top, 32, 26)


static func leather_box(margin := 18.0) -> StyleBoxTexture:
	return _sbt("leather", 20, 20, margin + 6, margin, margin + 6, margin)


# ---------------- tema ----------------

static func get_theme() -> Theme:
	if _theme == null:
		_theme = build_theme()
	return _theme


static func sb(bg: Color, border: Color, bw := 2, radius := 12, margin := 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin + 6
	s.content_margin_right = margin + 6
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	s.anti_aliasing = true
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s


static func _chip_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := sb(bg, border, 2, 20, 3.0)
	s.content_margin_left = 6
	s.content_margin_right = 14
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 2)
	return s


static func _button_type(t: Theme, type_name: String, style: String) -> void:
	if type_name != "Button":
		t.add_type(type_name)
		t.set_type_variation(type_name, "Button")
	t.set_stylebox("normal", type_name, button_box(style, 0))
	t.set_stylebox("hover", type_name, button_box(style, 1))
	t.set_stylebox("pressed", type_name, button_box(style, 2))
	t.set_stylebox("hover_pressed", type_name, button_box(style, 2))
	t.set_stylebox("disabled", type_name, button_box(style, 3))
	t.set_stylebox("focus", type_name, StyleBoxEmpty.new())
	var out: Color = BTN_OUTLINE[style]
	t.set_color("font_color", type_name, Color("fff8e6"))
	t.set_color("font_hover_color", type_name, Color.WHITE)
	t.set_color("font_pressed_color", type_name, Color("fff0c0"))
	t.set_color("font_hover_pressed_color", type_name, Color("fff0c0"))
	t.set_color("font_focus_color", type_name, Color("fff8e6"))
	t.set_color("font_disabled_color", type_name, Color("d8d2c2"))
	t.set_color("font_outline_color", type_name, out)
	t.set_constant("outline_size", type_name, 7)
	t.set_font("font", type_name, bold_font())


static func build_theme() -> Theme:
	_load_prefs()
	var t := Theme.new()
	t.default_font_size = fs(22)
	t.default_font = body_font()
	_button_type(t, "Button", "wood")
	_button_type(t, "Primary", "gold")
	_button_type(t, "Buy", "buy")
	_button_type(t, "Danger", "danger")

	# painéis: couro escuro (padrão, texto claro) e pergaminho (texto escuro)
	t.set_stylebox("panel", "Panel", leather_box(4.0))
	t.set_stylebox("panel", "PanelContainer", leather_box(18.0))
	t.add_type("Parchment")
	t.set_type_variation("Parchment", "PanelContainer")
	t.set_stylebox("panel", "Parchment", parchment_box())
	t.add_type("Chip")
	t.set_type_variation("Chip", "PanelContainer")
	t.set_stylebox("panel", "Chip", _chip_box(Color(0.11, 0.075, 0.045, 0.9), Color("b8913f")))
	t.add_type("ChipDone")
	t.set_type_variation("ChipDone", "PanelContainer")
	t.set_stylebox("panel", "ChipDone", _chip_box(Color(0.07, 0.2, 0.08, 0.92), C_BUY))
	t.add_type("ChipAlert")
	t.set_type_variation("ChipAlert", "PanelContainer")
	t.set_stylebox("panel", "ChipAlert", _chip_box(Color(0.32, 0.06, 0.04, 0.94), Color("ff8a6a")))
	var badge := sb(Color(0.11, 0.075, 0.045, 0.94), Color("c9a54a"), 3, 16, 6.0)
	t.add_type("Badge")
	t.set_type_variation("Badge", "PanelContainer")
	t.set_stylebox("panel", "Badge", badge)
	var badge_alert := sb(Color(0.38, 0.07, 0.04, 0.96), Color("ff9a7a"), 3, 16, 6.0)
	t.add_type("BadgeAlert")
	t.set_type_variation("BadgeAlert", "PanelContainer")
	t.set_stylebox("panel", "BadgeAlert", badge_alert)
	var keycap := sb(Color("f5ecd7"), Color("6e5234"), 2, 6, 1.0)
	keycap.content_margin_left = 6
	keycap.content_margin_right = 6
	keycap.shadow_size = 0
	keycap.shadow_offset = Vector2(0, 2)
	keycap.border_width_bottom = 4
	t.add_type("Keycap")
	t.set_type_variation("Keycap", "PanelContainer")
	t.set_stylebox("panel", "Keycap", keycap)
	t.set_color("font_color", "Label", CREAM)

	# dica flutuante (tooltip) em pergaminho
	var tip := sb(PARCH, Color("6e5234"), 2, 8, 6.0)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", fs(18))

	# listas suspensas
	for st in ["normal", "hover", "pressed", "disabled"]:
		var idx := ["normal", "hover", "pressed", "disabled"].find(st)
		var box := button_box("wood", idx)
		box = box.duplicate()
		box.content_margin_left = 14
		box.content_margin_right = 14
		t.set_stylebox(st, "OptionButton", box)
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_color("font_color", "OptionButton", Color("fff8e6"))
	t.set_color("font_hover_color", "OptionButton", Color.WHITE)
	t.set_color("font_pressed_color", "OptionButton", Color("fff0c0"))
	t.set_color("font_outline_color", "OptionButton", BTN_OUTLINE["wood"])
	t.set_constant("outline_size", "OptionButton", 6)
	t.set_font("font", "OptionButton", bold_font())
	t.set_font_size("font_size", "OptionButton", fs(19))
	var pm := sb(PARCH, Color("4a2f17"), 3, 10, 6.0)
	t.set_stylebox("panel", "PopupMenu", pm)
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	var pmh := sb(FOREST, Color(0, 0, 0, 0), 0, 6, 4.0)
	pmh.shadow_size = 0
	t.set_stylebox("hover", "PopupMenu", pmh)
	t.set_font_size("font_size", "PopupMenu", fs(20))
	t.set_constant("v_separation", "PopupMenu", 10)

	# controles deslizantes
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color("4a3520")
	slider.border_color = Color("2a1a0c")
	slider.set_border_width_all(2)
	slider.set_corner_radius_all(7)
	slider.content_margin_top = 6
	slider.content_margin_bottom = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("e2a83a")
	fill.border_color = Color("2a1a0c")
	fill.set_border_width_all(2)
	fill.set_corner_radius_all(7)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", slider)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _texture("knob"))
	t.set_icon("grabber_highlight", "HSlider", _texture("knob"))

	# interruptores
	for type_name in ["CheckBox", "CheckButton"]:
		t.set_color("font_color", type_name, CREAM)
		t.set_color("font_hover_color", type_name, Color.WHITE)
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			t.set_stylebox(st, type_name, StyleBoxEmpty.new())
	t.set_icon("checked", "CheckButton", _texture("toggle_on"))
	t.set_icon("unchecked", "CheckButton", _texture("toggle_off"))
	t.set_icon("checked_disabled", "CheckButton", _texture("toggle_on"))
	t.set_icon("unchecked_disabled", "CheckButton", _texture("toggle_off"))
	return t


# ---------------- componentes ----------------

static func label(text: String, size := 22, color := CREAM, outline := 0, align := HORIZONTAL_ALIGNMENT_LEFT, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font_size = fs(size)
	ls.font_color = color
	if bold or size >= 26:
		ls.font = bold_font()
	if outline > 0:
		ls.outline_size = outline
		ls.outline_color = Color(0.09, 0.05, 0.02, 0.85)
		if size >= 40:
			ls.shadow_size = outline
			ls.shadow_color = Color(0.05, 0.03, 0.01, 0.55)
			ls.shadow_offset = Vector2(0, 4)
	l.label_settings = ls
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Texto sobre pergaminho (tinta escura, sem contorno).
static func ink(text: String, size := 21, color := INK, align := HORIZONTAL_ALIGNMENT_CENTER, bold := false) -> Label:
	return label(text, size, color, 0, align, bold)


## Botão de madeira (padrão), dourado (primary), verde ("buy") ou vermelho ("danger").
static func button(text: String, min_size := Vector2(200, 56), primary := false, font_size := 22, style := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_size.x, maxf(min_size.y * 1.35, 84.0))  # alvo de toque
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var st := style if style != "" else ("gold" if primary else "wood")
	if st != "wood":
		b.theme_type_variation = BTN_VARIANT.get(st, "Button")
	b.add_theme_font_size_override("font_size", fs(font_size))
	b.set_meta("style", st)
	b.mouse_entered.connect(func(): _hover(b, true))
	b.mouse_exited.connect(func(): _hover(b, false))
	b.button_down.connect(func(): _squash(b, true))
	b.button_up.connect(func(): _squash(b, false))
	b.pressed.connect(func(): _click_sfx(st))
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	return b


static func _click_sfx(style: String) -> void:
	match style:
		"gold": Sfx.play("click", 1.0, 0.0)
		"buy": Sfx.play("click", 1.15, 0.0)
		"danger": Sfx.play("click", 0.8, -1.0)
		_: Sfx.play("click", 0.95, -2.0)


static func _hover(b: Button, on: bool) -> void:
	if not is_instance_valid(b) or b.disabled:
		return
	b.set_meta("hovered", on)
	if on:
		Sfx.play("click", 1.9, -22.0, 0.05)
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(1.04, 1.04) if on else Vector2.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _squash(b: Button, down: bool) -> void:
	if not is_instance_valid(b) or b.disabled:
		return
	var tw := b.create_tween()
	if down:
		tw.tween_property(b, "scale", Vector2(0.95, 0.93), 0.05)
	else:
		var target := Vector2(1.04, 1.04) if bool(b.get_meta("hovered", false)) else Vector2.ONE
		tw.tween_property(b, "scale", target, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Aciona um botão como se tivesse sido clicado (atalhos de teclado).
static func activate(b: Button) -> void:
	if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():
		return
	b.pivot_offset = b.size / 2.0
	b.scale = Vector2(0.94, 0.92)
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	b.pressed.emit()


## Pequena tecla desenhada ("Enter", "Esc") presa ao canto de um botão.
static func keycap(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "Keycap"
	p.visible = false  # celular: sem etiquetas de teclado (os atalhos continuam valendo)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(text, 13, INK, 0, HORIZONTAL_ALIGNMENT_CENTER, true)
	p.add_child(l)
	return p


static func add_keycap(b: Control, text: String) -> PanelContainer:
	var k := keycap(text)
	b.add_child(k)
	k.position = Vector2(b.custom_minimum_size.x - 30, -12)
	return k


static func panel(min_size := Vector2.ZERO, style := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	if style != "":
		p.theme_type_variation = style
	return p


## Janela de pergaminho com tábua de cabeçalho. O conteúdo vai em body(win).
class WinPanel extends PanelContainer:
	var title := ""
	var title_size := 30
	var plank: StyleBox
	var tail := Color("5a3618")
	var font: Font

	func _draw() -> void:
		if title == "" or plank == null:
			return
		var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		if w > size.x - 90.0:
			title_size = int(title_size * (size.x - 90.0) / w)
			w = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		var pw := maxf(w + 120.0, 280.0)
		var r := Rect2((size.x - pw) * 0.5, -32.0, pw, title_size + 38.0)
		for sgn in [-1.0, 1.0]:
			var x0: float = r.position.x - 26.0 if sgn < 0 else r.end.x + 26.0
			var x1: float = r.position.x + 10.0 if sgn < 0 else r.end.x - 10.0
			var y0 := r.position.y + 14.0
			var y1 := r.end.y - 2.0
			draw_colored_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1), Vector2(x0 - sgn * 14.0, (y0 + y1) * 0.5)]), tail)
		draw_style_box(plank, r)
		var pos := Vector2(r.position.x + (pw - w) * 0.5, r.position.y + r.size.y * 0.5 + title_size * 0.32 - 3.0)
		draw_string_outline(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, 8, tail.darkened(0.55))
		draw_string(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color("fff8e6"))


## style do cabeçalho: "wood" (padrão), "gold" (vitória/ação), "buy", "danger".
static func window(title: String, min_w := 560.0, header := "wood", title_size := 30) -> PanelContainer:
	var p := WinPanel.new()
	p.title = GameData.tr(title)
	p.title_size = fs(title_size)
	p.font = bold_font()
	p.plank = button_box(header, 0)
	p.tail = (BTN_FACES[header] as Color).darkened(0.45)
	p.custom_minimum_size = Vector2(min_w, 0)
	p.add_theme_stylebox_override("panel", parchment_box(54.0 if title != "" else 24.0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	p.set_meta("body", v)
	return p


static func body(win: Control) -> VBoxContainer:
	return win.get_meta("body")


## Linha divisória em tinta, para pergaminho.
static func divider(width := 400.0, col := Color(0.42, 0.3, 0.17, 0.45)) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(width, 2)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func hbox(sep := 10, center := true) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	if center:
		h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


## Como hbox, mas quebra em várias linhas quando não cabe na largura.
static func flow(sep := 10, width := 740.0) -> HFlowContainer:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", sep)
	h.add_theme_constant_override("v_separation", sep)
	h.alignment = FlowContainer.ALIGNMENT_CENTER
	h.custom_minimum_size = Vector2(width, 0)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


## Rótulo que quebra linha dentro de `width`.
static func wrap(l: Label, width: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


static func center_in(parent: Control, child: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(child)
	child.resized.connect(_fit_center.bind(c, child))
	return c


## Janela maior que a tela (ex.: "Tamanho do texto: Maior") encolhe por inteiro em
## volta do centro, em vez de ficar com o título e os botões cortados.
static func _fit_center(c: Control, child: Control) -> void:
	if not is_instance_valid(c) or not is_instance_valid(child):
		return
	var k := minf(1.0, minf((Lay.h() - Lay.top() - 150.0) / maxf(child.size.y, 1.0), 876.0 / maxf(child.size.x, 1.0)))
	c.pivot_offset = Vector2(Lay.CX, Lay.h() * 0.5)
	c.scale = Vector2(k, k)


## Encolhe `c` (a partir do canto superior esquerdo) para caber em `room`.
static func fit_into(c: Control, room: Vector2) -> void:
	if not is_instance_valid(c):
		return
	var k := minf(1.0, minf(room.y / maxf(c.size.y, 1.0), room.x / maxf(c.size.x, 1.0)))
	c.pivot_offset = Vector2.ZERO
	c.scale = Vector2(k, k)


## Fundo escurecido. Com on_click, tocar fora fecha o popup.
static func dim(parent: Node, alpha := 0.6, on_click := Callable()) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.02, 0.03, 0.02, alpha)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if on_click.is_valid():
		r.gui_input.connect(func(e): _dim_click(e, on_click))
	return r


static func _dim_click(e: InputEvent, cb: Callable) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		cb.call()


static func pop_in(c: CanvasItem, delay := 0.0) -> void:
	if c is Control:
		var ctrl: Control = c
		ctrl.pivot_offset = ctrl.size / 2.0
	c.scale = Vector2(0.6, 0.6)
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "modulate:a", 1.0, 0.18)


static func pulse(c: Control, amount := 1.06, period := 0.9) -> void:
	c.pivot_offset = c.size / 2.0
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2(amount, amount), period * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, period * 0.5).set_trans(Tween.TRANS_SINE)


static func fmt_int(v: float) -> String:
	var s := str(int(round(v)))
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0 and s[i - 1] != "-":
			out = "." + out
	return out


# ---------------- atalhos de teclado ----------------

## Nó que liga teclas a botões/ações enquanto existir (funciona com o jogo pausado).
## mapping: {KEY_ESCAPE: Button ou Callable, ...}. O nó mais acima na árvore atende primeiro.
class Keys extends Node:
	var mapping := {}
	var born := 0
	var always := true

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS if always else Node.PROCESS_MODE_PAUSABLE
		born = Time.get_ticks_msec()

	func _unhandled_key_input(event: InputEvent) -> void:
		var k := event as InputEventKey
		if k == null or not k.pressed or k.echo:
			return
		if Time.get_ticks_msec() - born < 150:
			return
		var code := k.keycode
		if code == KEY_KP_ENTER:
			code = KEY_ENTER
		if not mapping.has(code):
			return
		get_viewport().set_input_as_handled()
		var target = mapping[code]
		if target is Button:
			var b: Button = target
			if is_instance_valid(b) and not b.disabled and b.is_visible_in_tree():
				b.pivot_offset = b.size / 2.0
				b.scale = Vector2(0.94, 0.92)
				var tw := b.create_tween()
				tw.tween_property(b, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				b.pressed.emit()
		elif target is Callable:
			(target as Callable).call()


static func keys(parent: Node, mapping: Dictionary, always := true) -> Node:
	var k := Keys.new()
	k.mapping = mapping
	k.always = always
	parent.add_child(k)
	return k


# ---------------- dicas de primeira vez (onboarding) ----------------

class TipBubble extends Control:
	var target := Vector2.ZERO
	var below := false
	var box := Rect2()
	var t := 0.0
	var life := 7.5
	var lbl: Label
	var closing := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.25)

	func layout(text_size: Vector2) -> void:
		var w := text_size.x + 44.0
		var h := text_size.y + 30.0
		var x := clampf(target.x - w * 0.5, 12.0, 888.0 - w)
		var y := target.y + 22.0 if below else target.y - 22.0 - h
		y = clampf(y, 8.0, Lay.h() - 8.0 - h)
		box = Rect2(x, y, w, h)
		lbl.position = box.position + Vector2(22, 15)

	func _input(event: InputEvent) -> void:
		if t > 0.6 and (event is InputEventMouseButton and event.pressed or event is InputEventKey and event.pressed):
			close()

	func close() -> void:
		if closing:
			return
		closing = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
		tw.tween_callback(queue_free)

	func _process(delta: float) -> void:
		t += delta
		if t > life:
			close()
		lbl.position.y = box.position.y + 15.0 + sin(t * 4.0) * 3.0
		queue_redraw()

	func _draw() -> void:
		var bob := sin(t * 4.0) * 3.0
		draw_set_transform(Vector2(0, bob))
		var sh := StyleBoxFlat.new()
		sh.bg_color = Color("f5e7c6")
		sh.border_color = Color("6e5234")
		sh.set_border_width_all(3)
		sh.set_corner_radius_all(12)
		sh.shadow_color = Color(0, 0, 0, 0.35)
		sh.shadow_size = 8
		sh.shadow_offset = Vector2(0, 4)
		sh.anti_aliasing = true
		var tip_y := box.position.y if below else box.end.y
		var dir := -1.0 if below else 1.0
		var tx := clampf(target.x, box.position.x + 24.0, box.end.x - 24.0)
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 14, tip_y - dir * 2.0), Vector2(tx + 14, tip_y - dir * 2.0), Vector2(target.x, target.y - dir * 8.0)]), Color("6e5234"))
		draw_style_box(sh, box)
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 10, tip_y - dir * 4.0), Vector2(tx + 10, tip_y - dir * 4.0), Vector2(target.x, target.y - dir * 13.0)]), Color("f5e7c6"))
		draw_circle(box.position + Vector2(14, 14), 5, GOLD_DARK)
		draw_set_transform(Vector2.ZERO)


## Mostra uma dica curta na primeira vez de algo (no máximo uma por sessão).
## Guarda em GameData.seen_story[key]. Retorna true se mostrou.
static func tip(parent: Node, key: String, text: String, target: Vector2, below := false) -> bool:
	if _tip_used or GameData.seen_story.has(key):
		return false
	if GameData.autotest and not GameData.args.has("tips"):
		return false
	_tip_used = true
	GameData.seen_story[key] = true
	GameData.save_game()
	var b := TipBubble.new()
	b.theme = get_theme()
	b.target = target
	b.below = below
	var l := label(text, 20, INK, 0, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var font := ThemeDB.fallback_font
	var one_line := font.get_string_size(GameData.tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs(20)).x
	var w := minf(one_line + 4.0, 620.0)
	l.custom_minimum_size = Vector2(w, 0)
	l.size = Vector2(w, 0)
	b.lbl = l
	b.add_child(l)
	parent.add_child(b)
	b.layout(Vector2(w, l.get_minimum_size().y))
	Sfx.play("sparkle", 1.4, -6.0)
	return true


## Bolinha vermelha de aviso (com número ou sinal) presa ao canto de um botão.
class BadgeDot extends Control:
	var txt := ""
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(44, 44)
		size = Vector2(44, 44)
		visible = txt != ""

	func set_count(n: int) -> void:
		set_text(str(n) if n > 0 else "")

	func set_text(s: String) -> void:
		txt = s
		visible = s != ""
		queue_redraw()

	func _process(delta: float) -> void:
		if visible:
			t += delta
			# um pulinho a cada 2 s, para chamar sem cansar
			var c := fmod(t, 2.0)
			var k := 1.0 + (0.22 * sin(c / 0.3 * PI) if c < 0.3 else 0.0)
			scale = Vector2(k, k)
			pivot_offset = size * 0.5

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c + Vector2(0, 3), 21, Color(0, 0, 0, 0.35))
		draw_circle(c, 21, Color.WHITE)
		draw_circle(c, 18, Color("2f9e3c") if txt == "+" else Color("e5383b"))
		var f: Font = load("res://scripts/ui_kit.gd").bold_font()
		var fs := 26
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, c + Vector2(-w * 0.5, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## Palavra curta num cartãozinho colorido ("NOVO", "Pronta!").
static func etiqueta(txt: String, cor: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var b := StyleBoxFlat.new()
	b.bg_color = cor
	b.border_color = Color("fff2d0")
	b.set_border_width_all(3)
	b.set_corner_radius_all(16)
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 1
	b.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(label(txt, 19, Color.WHITE, 4, HORIZONTAL_ALIGNMENT_CENTER, true))
	return p


static func badge_dot() -> BadgeDot:
	return BadgeDot.new()


## Botão redondo só com desenho (engrenagem, "i", fechar...). glyph = texto curto ou "" com imagem.
static func round_button(glyph: String, d := 84.0, art := "", style := "wood") -> Button:
	var b := button(glyph, Vector2(d, d / 1.35), false, 26, style)
	b.custom_minimum_size = Vector2(d, d)
	if art != "":
		var r = load("res://scripts/art.gd").rect(art, Vector2(d * 0.66, d * 0.66))
		b.add_child(r)
		r.position = Vector2(d, d) * 0.17
	return b


## Aviso curto que aparece perto do toque e some sozinho.
static func toast(parent: Node, text: String, at: Vector2) -> void:
	for c in parent.get_children():
		if c.has_meta("toast"):
			c.queue_free()
	var p := PanelContainer.new()
	p.set_meta("toast", true)
	p.theme_type_variation = "Chip"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(text, 19, CREAM, 3, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(460, 0)
	p.add_child(l)
	parent.add_child(p)
	p.reset_size()
	p.position = Vector2(clampf(at.x - p.size.x * 0.5, 14.0, 886.0 - p.size.x), at.y - p.size.y)
	pop_in(p)
	var tw := p.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.25)
	tw.tween_callback(p.queue_free)


## Botão verde de anúncio premiado: ícone de vídeo + o prêmio.
static func video_button(text: String, min_size: Vector2) -> Button:
	var b := button("", min_size, false, 26, "buy")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := hbox(12)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(h)
	h.add_child(load("res://scripts/art.gd").rect("ui_video", Vector2(62, 62)))
	h.add_child(label(text, 26, Color.WHITE, 7, HORIZONTAL_ALIGNMENT_LEFT, true))
	return b
