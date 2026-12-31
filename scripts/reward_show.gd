extends CanvasLayer
## Abertura do baú em tela cheia. O baú é um modelo 3D pré-renderizado (art/chest_00..15.png:
## 0 fechado, 1–4 fresta com luz, 5–15 a tampa se abrindo com sobra e assentando).
## Ritmo: cai → assenta → espera (chacoalha sozinho) → toque → três trancos cada vez mais fortes →
## um instante parado → estouro com chafariz de moedas → um item por toque → bandeja final.
## chest = false: mesma entrega de itens, sem o baú (colheita rápida e missões).

const UiKit = preload("res://scripts/ui_kit.gd")
const Fx = preload("res://scripts/fx.gd")
const Art = preload("res://scripts/art.gd")
const Vibra = preload("res://scripts/vibra.gd")
const Lay = preload("res://scripts/lay.gd")

signal closed

const RARITY := {"raw": Color("ffcf7a"), "craft": Color("6fc3ff"), "booster": Color("d08bff"), "coins": Color("ffd23a")}
const FRAMES := 16
const FPS := 30.0
## Reflexo que atravessa o item quando ele pousa.
const BRILHO := "shader_type canvas_item;
uniform float k = -1.0;
void fragment() {
	vec4 t = COLOR;
	if (k >= 0.0) {
		float e = k * k * (3.0 - 2.0 * k);
		float x = (UV.x - 0.5) * 0.91 + (UV.y - 0.5) * 0.41;
		float d = (x - mix(-0.95, 0.95, e)) / 0.16;
		float d2 = (d + 1.55) * 5.0;
		float faixa = exp(-d * d * 2.2) + exp(-min(d2 * d2, 60.0)) * 0.55;
		t.rgb += vec3(1.0, 0.97, 0.85) * faixa * 0.8 * (0.35 + 0.65 * dot(t.rgb, vec3(0.3, 0.6, 0.1)));
	}
	COLOR = t;
}"
const RAYS := "shader_type canvas_item;
render_mode blend_add;
uniform vec2 center = vec2(0.5);
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.35, 1.0);
uniform float power = 0.0;
uniform float aspect = 2.0;
uniform float clock = 0.0;
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float wave(float x, float n) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(h(mod(i, n)), h(mod(i + 1.0, n)), f);
}
void fragment() {
	vec2 p = (UV - center) * vec2(1.0, aspect);
	float r = length(p);
	float a = atan(p.y, abs(p.x) < 0.00001 ? 0.00001 : p.x) / 6.28318 + 0.5;
	// dois ruídos girando em sentidos opostos: feixes de larguras diferentes que nascem e somem
	float n = wave(a * 22.0 + clock * 0.55, 22.0) * wave(a * 37.0 - clock * 0.4, 37.0);
	float ray = smoothstep(0.10, 0.62, n);
	float fall = exp(-r * 2.1);
	float core = exp(-r * 7.5) * 0.9;
	COLOR = vec4(tint.rgb, clamp((ray * fall + core) * power, 0.0, 1.0));
}"

var items: Array = []          # [[chave, quantidade], ...]
var chest := true
var title := ""
var sub := ""
var auto := false
var state := "enter"           # enter → wait → opening → item → summary → bye
var idx := -1
var t := 0.0
var root: Control
var rays: ColorRect
var ray_mat: ShaderMaterial
var stage: Node2D
var body: Node2D
var spr: Sprite2D
var coins: Node2D
var fx: Node2D
var hint: Label
var shown: Control             # item em destaque
var tray: Array = []           # itens já mostrados, em miniatura
var parts: Array = []          # moedas do chafariz
var power := 0.0
var power_to := 0.0
var tint := Color("ffcc66")
var tint_to := Color("ffcc66")
var frame := 0.0
var shake := 0.0
var _tap_ok := 0.0
# mola do corpo do baú (esticar/amassar) e da inclinação
var sq := 0.0
var sq_v := 0.0
var tilt := 0.0
var tilt_v := 0.0
## raridade final do baú (0 madeira, 1 ferro, 2 ouro, 3 lendário) e a que está aparecendo agora:
## ele começa de madeira e sobe um nível a cada tranco, até a final
var tier := 0
var tier_shown := 0
var tier_lbl: Label
var luz: Node2D                # brilho do baú, atrás dele: halo, coluna de luz e, no lendário, asas
var coluna := 0.0              # 0..1 depois do estouro
var asas := 0.0
const TIER_ART := ["chest_", "chest_f_", "chest_o_", "chest_l_"]
const TIER_NAMES := ["Baú de Madeira", "Baú de Ferro", "Baú de Ouro", "Baú Lendário"]
const TIER_COLORS := [Color("ffcc66"), Color("cfe3ff"), Color("ffd23a"), Color("d38bff")]
const TIER_TINT := [Color(1, 1, 1), Color(0.80, 0.88, 1.08), Color(1.12, 0.98, 0.55), Color(1.0, 0.72, 1.15)]


static func open(parent: Node, content: Dictionary, with_chest: bool, head: String, subtitle := "") -> CanvasLayer:
	var r = load("res://scripts/reward_show.gd").new()
	r.chest = with_chest
	r.title = head
	r.sub = subtitle
	r.tier = int(content.get("_tier", 0))
	# moedas primeiro, o mais especial por último
	var rank := {"coins": 0, "raw": 1, "craft": 2, "booster": 3}
	for k in content:
		if k == "_tier":
			continue
		r.items.append([k, int(content[k])])
	r.items.sort_custom(func(a, b): return rank[_cat(a[0])] < rank[_cat(b[0])])
	parent.add_child(r)
	return r


static func _cat(k: String) -> String:
	return "coins" if k == "coins" else ("booster" if k == "selo" else str(GameData.MATERIALS[k]["cat"]))


static func item_name(k: String) -> String:
	return "Moedas" if k == "coins" else "Selos da guilda" if k == "selo" else str(GameData.MATERIALS[k]["name"])


static func _art(k: String) -> String:
	return "coin00" if k == "coins" else "it_" + k


func _floor() -> float:
	return Lay.h() * 0.795


func _focus() -> Vector2:
	return Vector2(450, Lay.top() + (Lay.h() - Lay.top()) * 0.30)


func _ready() -> void:
	layer = 36
	root = Control.new()
	root.theme = UiKit.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.gui_input.connect(_input_tap)
	var dim := ColorRect.new()
	dim.color = Color("120c22", 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.93, 0.22)
	rays = ColorRect.new()
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ray_mat = ShaderMaterial.new()
	ray_mat.shader = Shader.new()
	ray_mat.shader.code = RAYS
	ray_mat.set_shader_parameter("aspect", Lay.h() / 900.0)
	rays.material = ray_mat
	root.add_child(rays)
	luz = Node2D.new()
	luz.material = Fx.material_lote()
	root.add_child(luz)
	luz.draw.connect(_draw_luz)
	stage = Node2D.new()
	root.add_child(stage)
	stage.draw.connect(_draw_ground)
	coins = Node2D.new()
	coins.z_index = 3
	root.add_child(coins)
	coins.draw.connect(_draw_coins)
	fx = Fx.new()
	fx.z_index = 6
	root.add_child(fx)
	var tl := UiKit.label(title, 38, Color.WHITE, 9, HORIZONTAL_ALIGNMENT_CENTER, true)
	tl.position = Vector2(0, Lay.top() + 50)
	tl.size = Vector2(900, 70)
	root.add_child(tl)
	if sub != "":
		var sl := UiKit.label(sub, 21, Color("d9cfee"), 5, HORIZONTAL_ALIGNMENT_CENTER)
		sl.position = Vector2(0, Lay.top() + 118)
		sl.size = Vector2(900, 50)
		root.add_child(sl)
	hint = UiKit.label("Toque para abrir!", 34, Color.WHITE, 9, HORIZONTAL_ALIGNMENT_CENTER, true)
	hint.position = Vector2(0, _floor() + 96)
	hint.size = Vector2(900, 60)
	hint.modulate.a = 0.0
	root.add_child(hint)
	if chest:
		body = Node2D.new()
		stage.add_child(body)
		spr = Sprite2D.new()
		spr.centered = true
		body.add_child(spr)
		_set_frame(0.0)
		_enter()
	else:
		state = "opening"
		power_to = 0.9
		await get_tree().create_timer(0.2).timeout
		_next_item()


func _set_frame(f: float) -> void:
	frame = f
	var i := clampi(int(f), 0, FRAMES - 1)
	var nome: String = str(TIER_ART[tier_shown]) + "%02d" % i
	if Art.has(nome):
		spr.texture = Art.tex(nome)
		spr.modulate = Color.WHITE
	else:
		spr.texture = Art.tex("chest_%02d" % i)
		spr.modulate = TIER_TINT[tier_shown]
	var s := lerpf(430.0, 560.0, clampf((Lay.h() - 1600.0) / 320.0, 0.0, 1.0)) / spr.texture.get_width()
	spr.scale = Vector2(s, s)
	# os pés do baú ficam na origem do corpo, para amassar contra o chão
	spr.position = Vector2(12, -spr.texture.get_height() * s * 0.5 + 34.0)


# ---------------- entrada ----------------

func _enter() -> void:
	body.position = Vector2(450, -500.0)
	tilt = -0.32
	sq = 0.22          # esticado pela queda
	Sfx.play("whoosh", 0.7)
	var tw := create_tween()
	tw.tween_interval(0.12)
	tw.tween_property(body, "position:y", _floor(), 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "tilt", 0.05, 0.40)
	await tw.finished
	# impacto: amassa, quica baixo e assenta
	sq = -0.42
	sq_v = 0.0
	tilt_v = -2.4
	shake = 1.0
	Sfx.play("land", 0.8)
	Sfx.play("bighit", 0.8, -4.0)
	var p := Vector2(450, _floor() + 8)
	fx.dust(p + Vector2(-190, 0), 9, 210, 46, 0.9, Color(0.78, 0.7, 0.86, 0.5), 90)
	fx.dust(p + Vector2(190, 0), 9, 210, 46, 0.9, Color(0.78, 0.7, 0.86, 0.5), 90)
	_spill(p + Vector2(0, -250), 5, 0.55)
	var hop := create_tween()
	hop.tween_property(body, "position:y", _floor() - 46.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(body, "position:y", _floor(), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await hop.finished
	sq = -0.14
	Sfx.play("thud", 1.2, -6.0)
	power_to = 0.42
	await get_tree().create_timer(0.18).timeout
	state = "wait"
	hint.create_tween().tween_property(hint, "modulate:a", 1.0, 0.2)
	UiKit.pulse(hint, 1.06, 0.9)
	_idle()
	if auto:
		_tap()


## Enquanto ninguém toca, algo lá dentro força a tampa de vez em quando.
func _idle() -> void:
	while state == "wait":
		await get_tree().create_timer(1.15).timeout
		if state != "wait":
			return
		sq_v = -3.2
		await get_tree().create_timer(0.09).timeout
		for k in 3:
			if state != "wait":
				return
			_set_frame(1.0 + k % 2)
			tilt_v = 1.5 * (1 if k % 2 == 0 else -1)
			Sfx.play("click", 0.7 + k * 0.1, -14.0)
			await get_tree().create_timer(0.055).timeout
		if state == "wait":
			_set_frame(0.0)
			sq = -0.07


# ---------------- toques ----------------

func _input_tap(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_tap()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and state != "summary":
		get_viewport().set_input_as_handled()
		_tap()


func _tap() -> void:
	match state:
		"wait":
			_open_lid()
		"item":
			if t >= _tap_ok:
				_next_item()


func _open_lid() -> void:
	state = "opening"
	hint.visible = false
	# três trancos: cada um abre mais a fresta, sobe o tom e encurta a pausa
	for i in 3:
		sq_v = -5.0 - 2.0 * i
		await get_tree().create_timer(0.05).timeout
		_set_frame(1.0 + i)
		tilt_v = (2.6 + 1.3 * i) * (1 if i % 2 == 0 else -1)
		shake = maxf(shake, 0.35 + 0.2 * i)
		power_to = 0.6 + 0.25 * i
		Sfx.play("drum", 0.9 + i * 0.22, -3.0 + i)
		Sfx.play("coin", 0.7 + i * 0.2, -8.0)
		fx.sparks(Vector2(450, _floor() - 260), Color("ffe08a"), 6 + 5 * i, 520 + 140 * i, 0.35, Vector2(0, -1), 1.3)
		await get_tree().create_timer(0.24 - i * 0.05).timeout
		if tier_shown < tier:
			await _sobe_raridade()
	# encolhe e segura: o silêncio antes do estouro
	_set_frame(4.0)
	Sfx.play("charge", 1.5, -4.0)
	var tw := create_tween()
	tw.tween_property(self, "sq", -0.34, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sq_v = 0.0
	fx.converge(Vector2(450, _floor() - 260), Color("fff0b8"), 26, 360, 0.22, 10.0)
	await get_tree().create_timer(0.27).timeout
	_burst()


## O baú brilha, treme e troca de material: madeira → ferro → ouro → lendário.
func _sobe_raridade() -> void:
	tier_shown += 1
	var col: Color = TIER_COLORS[tier_shown]
	var c := Vector2(450, _floor() - 230)
	tint_to = col
	shake = maxf(shake, 1.0 + 0.3 * tier_shown)
	sq = 0.3
	_set_frame(frame)
	var fl := ColorRect.new()
	fl.color = Color(col, 0.5 if GameData.settings.flashes else 0.15)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(fl)
	var tf := create_tween()
	tf.tween_property(fl, "color:a", 0.0, 0.25)
	tf.tween_callback(fl.queue_free)
	fx.glow_flash(c, col, 380, 0.35)
	fx.ring(c, col.lightened(0.3), 420, 22, 0.45)
	fx.sparkles(c, col.lightened(0.4), 24, 220, 0.9)
	fx.sparks(c, col, 22, 1100, 0.45, Vector2(0, -1), 1.4)
	Vibra.ev("chest")
	Sfx.play("upgrade", 0.9 + 0.15 * tier_shown)
	Sfx.play("star", 1.0 + 0.2 * tier_shown, -2.0)
	if tier_lbl == null:
		tier_lbl = UiKit.label("", 52, col, 10, HORIZONTAL_ALIGNMENT_CENTER, true)
		tier_lbl.position = Vector2(0, _floor() - 620)
		tier_lbl.size = Vector2(900, 80)
		root.add_child(tier_lbl)
	tier_lbl.text = tr(TIER_NAMES[tier_shown]) + "!"
	tier_lbl.add_theme_color_override("font_color", col)
	tier_lbl.pivot_offset = tier_lbl.size * 0.5
	tier_lbl.scale = Vector2(1.6, 1.6)
	var tw := tier_lbl.create_tween()
	tw.tween_property(tier_lbl, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.55).timeout


func _burst() -> void:
	var c := Vector2(450, _floor() - 270)
	tint_to = TIER_COLORS[tier]
	shake = 1.7
	sq = 0.36
	sq_v = 0.0
	power = 2.2
	power_to = 1.0
	Vibra.ev("chest")
	Sfx.play("bighit", 1.1)
	Sfx.play("fanfare")
	Sfx.play("coin", 1.2)
	var fl := ColorRect.new()
	fl.color = Color(1, 0.93, 0.74, 0.34 if GameData.settings.flashes else 0.1)
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(fl)
	var tf := create_tween()
	tf.tween_property(fl, "color:a", 0.0, 0.14)
	tf.tween_callback(fl.queue_free)
	fx.glow_flash(c, Color("ffe9b0"), 420, 0.26)
	fx.ring(c, Color("fff3c4"), 460, 26, 0.42)
	fx.onda(c, 420.0, 0.45)
	fx.sparks(c, Color(1, 0.93, 0.66), 30, 1500, 0.5, Vector2(0, -1), 1.3)
	fx.shards(c, Color("ffe08a"), 18, 1000, 13, 0.9, Vector2(0, -1), 1.1)
	_spill(c + Vector2(0, 40), 34 + 8 * tier, 1.0)
	_spill(c + Vector2(0, 40), 4 + tier, 1.0, true)
	# quanto mais raro, mais luz: coluna em todos, anéis no ouro, asas e penas no lendário
	create_tween().tween_property(self, "coluna", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var col: Color = TIER_COLORS[tier]
	for i in tier:
		fx.ring(c, col.lightened(0.25), 300.0 + 130.0 * i, 20, 0.5 + 0.12 * i)
	if tier >= 2:
		fx.sparkles(c, col.lightened(0.4), 26, 330, 1.2)
	if tier >= 3:
		create_tween().tween_property(self, "asas", 1.0, 0.7)
		fx.feathers(c, Color("f0dcff"), 22, 620, 18, 2.2)
		Sfx.play("chime", 0.7, -2.0)
	# tampa: quadros da abertura em tempo real
	var tw := create_tween()
	tw.tween_method(_set_frame, 5.0, float(FRAMES) - 0.01, 11.0 / FPS)
	await get_tree().create_timer(0.52).timeout
	_next_item()


## Moedas com física: saltam, giram (12 quadros em 3D), quicam no chão e param. near = voam para a tela.
func _spill(from: Vector2, n: int, force: float, near := false) -> void:
	for i in n:
		var a := randf_range(-2.55, -0.6)
		var sp := randf_range(620.0, 1500.0) * force
		parts.append({
			"p": from + Vector2(randf_range(-110, 110), randf_range(-10, 30)),
			"v": Vector2(cos(a) * sp * 0.62, sin(a) * sp * 1.12),
			"f": randf() * 12.0, "w": randf_range(11.0, 26.0), "s": randf_range(46.0, 74.0),
			"g": 0.0, "near": near, "life": randf_range(1.5, 2.6), "fl": _floor() + randf_range(-6.0, 74.0), "b": 0,
		})


func _next_item() -> void:
	if shown:
		_to_tray()
	idx += 1
	if idx >= items.size():
		_summary()
		return
	state = "item"
	if tier_lbl and tier_lbl.modulate.a >= 1.0:
		tier_lbl.create_tween().tween_property(tier_lbl, "modulate:a", 0.0, 0.3)
	var muitos := items.size() > 5      # vários baús de uma vez: os itens passam sozinhos, o toque apressa
	_tap_ok = t + (0.26 if muitos else 0.42)
	var k: String = items[idx][0]
	var n: int = items[idx][1]
	var col: Color = RARITY[_cat(k)]
	tint_to = col
	power = 1.7 if _cat(k) in ["craft", "booster"] else 1.3
	power_to = 1.0
	if body:
		sq = -0.20
		sq_v = 5.0
	var me := _item_view(k, col)
	shown = me
	root.add_child(me)
	root.move_child(fx, -1)
	var pic: Control = me.get_meta("pic")
	var from := Vector2(450, _floor() - 300) if body else Vector2(450, Lay.h() + 120.0)
	var to := _focus()
	Sfx.play("whoosh", 1.1 + idx * 0.06, -3.0)
	# sobe em arco girando; chega grande demais e assenta com mola
	var side := -1.0 if idx % 2 == 0 else 1.0
	var tw := create_tween()
	tw.tween_method(func(q: float):
		if not is_instance_valid(me):
			return
		var e := 1.0 - pow(1.0 - q, 2.4)
		me.position = from.lerp(to, e) + Vector2(sin(q * PI) * 120.0 * side, 0)
		pic.scale = Vector2(cos((1.0 - q) * TAU * 1.0), 1.0) * lerpf(0.25, 1.12, e)
		pic.rotation = (1.0 - e) * -0.5 * side
	, 0.0, 1.0, 0.30 if muitos else 0.44)
	await tw.finished
	if not is_instance_valid(me) or me != shown:
		return
	pic.rotation = 0.0
	pic.scale = Vector2(1.34, 0.86)
	pic.create_tween().tween_property(pic, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	pic.create_tween().tween_method(func(v): (pic.material as ShaderMaterial).set_shader_parameter("k", v), 0.0, 1.0, 0.55).set_delay(0.14)
	Sfx.play("star", 1.0 + idx * 0.1)
	fx.ring(to, col, 235, 12, 0.34)
	fx.sparks(to, col.lightened(0.5), 16, 900, 0.36)
	fx.sparkles(to, col.lightened(0.4), 14, 230, 1.0)
	if _cat(k) in ["craft", "booster"]:
		Sfx.play("sparkle", 1.25)
		shake = 0.5
	# nome e quantidade entram depois do desenho
	var info: Control = me.get_meta("info")
	info.modulate.a = 1.0
	info.position.y += 40.0
	var sobe := info.create_tween()
	sobe.tween_property(info, "position:y", info.position.y - 40.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	me.set_meta("sobe", sobe)
	var lbl: Label = me.get_meta("count")
	var steps := mini(n, 14)
	for i in range(1, steps + 1):
		if not is_instance_valid(lbl):
			return
		if me != shown:      # já foi para a fila: o resumo escreve o número certo
			return
		lbl.text = "×%d" % int(round(float(n) * i / steps))
		lbl.pivot_offset = lbl.size * 0.5
		lbl.scale = Vector2(1.25, 1.25)
		lbl.create_tween().tween_property(lbl, "scale", Vector2.ONE, 0.12)
		if n > 1:
			Sfx.play("coin", 0.95 + i * 0.05, -12.0)
		await get_tree().create_timer(0.032).timeout
	if auto:
		_next_item()
	elif muitos and me == shown and state == "item":
		await get_tree().create_timer(0.55).timeout
		if me == shown and state == "item":
			_next_item()


func _item_view(k: String, col: Color) -> Control:
	var me := Control.new()
	me.mouse_filter = Control.MOUSE_FILTER_IGNORE
	me.z_index = 4
	var pic := Art.rect(_art(k), Vector2(360, 360))
	pic.position = Vector2(-180, -180)
	pic.pivot_offset = Vector2(180, 180)
	var bm := ShaderMaterial.new()
	bm.shader = Shader.new()
	bm.shader.code = BRILHO
	pic.material = bm
	me.add_child(pic)
	me.set_meta("pic", pic)
	var info := Control.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.modulate.a = 0.0
	me.add_child(info)
	var nm := UiKit.label(item_name(k), 32, Color.WHITE, 9, HORIZONTAL_ALIGNMENT_CENTER, true)
	nm.position = Vector2(-430, 188)
	nm.size = Vector2(860, 60)
	info.add_child(nm)
	var c := UiKit.label("×1", 58, col.lightened(0.25), 12, HORIZONTAL_ALIGNMENT_CENTER, true)
	c.position = Vector2(-430, 240)
	c.size = Vector2(860, 90)
	info.add_child(c)
	me.set_meta("info", info)
	me.set_meta("count", c)
	return me


## O item em destaque encolhe e vai para a fila lá em cima.
func _to_tray() -> void:
	var me := shown
	shown = null
	tray.append(me)
	var info: Control = me.get_meta("info")
	info.visible = false
	Sfx.play("pop1", 1.0, -8.0)
	var total := items.size()
	if total <= 6:
		_arrange(0.4, Vector2(0, Lay.top() + 200), 0.32, 132.0, 6)
	else:
		_arrange(0.3, Vector2(0, Lay.top() + 235), 0.25, 118.0, ceili(total / 2.0), 104.0)


## Arruma os itens em fileiras de até `por_linha`, centradas em `at`; a última fileira também fica no meio.
func _arrange(dur: float, at: Vector2, sc: float, gap: float, por_linha: int, alt := 0.0) -> void:
	var linhas := ceili(tray.size() / float(maxi(1, por_linha)))
	for i in tray.size():
		var me: Control = tray[i]
		var l := i / por_linha
		var nesta := mini(por_linha, tray.size() - l * por_linha)
		var to := Vector2(450.0 + (i - l * por_linha - (nesta - 1) * 0.5) * gap, at.y + (l - (linhas - 1) * 0.5) * alt)
		var tw := me.create_tween().set_parallel()
		tw.tween_property(me, "position", to, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(me, "scale", Vector2(sc, sc), dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _summary() -> void:
	state = "summary"
	tint_to = Color("ffcc66")
	Sfx.play("win", 1.1, -4.0)
	# a fila desce para o centro, cada um com a sua quantidade
	# até 4 numa fileira; mais que isso, duas ou três fileiras que cabem na largura e acima do baú
	var n := tray.size()
	var linhas := 1 if n <= 4 else (2 if n <= 10 else 3)
	var col := maxi(1, ceili(n / float(linhas)))
	var gap := minf(230.0, 840.0 / col)
	var sc := minf(0.56, gap / 390.0)
	if linhas == 3:
		sc = minf(sc, 0.34)
	_arrange(0.5, _focus() + Vector2(0, 24.0 * (linhas - 1)), sc, gap, col, 520.0 * sc)
	for i in tray.size():
		var me: Control = tray[i]
		var info: Control = me.get_meta("info")
		info.get_child(0).visible = false
		if me.has_meta("sobe") and (me.get_meta("sobe") as Tween).is_valid():
			(me.get_meta("sobe") as Tween).kill()
		var ct := me.get_meta("count") as Label
		ct.text = "×%d" % int(items[i][1])
		ct.pivot_offset = Vector2(ct.size.x * 0.5, 0)
		# item menor, número ainda legível (espera acabar a contagem do último item)
		ct.create_tween().tween_property(ct, "scale", Vector2.ONE * clampf(0.52 / sc, 1.0, 1.5), 0.15).set_delay(0.15)
		info.visible = true
		info.position.y = -40.0
		info.modulate.a = 0.0
		var tw := info.create_tween()
		tw.tween_interval(0.25 + i * 0.06)
		tw.tween_property(info, "modulate:a", 1.0, 0.15)
	var b := UiKit.button("Continuar", Vector2(460, 84), true, 32)
	b.position = Vector2(220, Lay.h() - Lay.bottom() - 200)
	b.z_index = 8
	b.pressed.connect(_close)
	root.add_child(b)
	UiKit.keys(root, {KEY_ENTER: b, KEY_SPACE: b, KEY_ESCAPE: b})
	UiKit.pop_in(b, 0.35)
	if auto:
		_close()


func _close() -> void:
	if state == "bye":
		return
	state = "bye"
	closed.emit()
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)


# ---------------- vida ----------------

func _process(delta: float) -> void:
	var dt := minf(delta, 0.033)
	t += delta
	shake = maxf(0.0, shake - delta * 3.2)
	var off := Vector2(sin(t * 71.0), cos(t * 63.0)) * 16.0 * shake * shake if GameData.settings.shake else Vector2.ZERO
	stage.position = off
	coins.position = off
	if body:
		# mola do volume: k alto e pouco amortecimento dão 2 ou 3 balanços visíveis
		sq_v += (-sq * 420.0 - sq_v * 13.0) * dt
		sq += sq_v * dt
		tilt_v += (-tilt * 300.0 - tilt_v * 11.0) * dt
		if state != "enter":
			tilt += tilt_v * dt
		body.scale = Vector2(1.0 - sq * 0.62, 1.0 + sq)
		body.rotation = tilt
	power = lerpf(power, power_to, 1.0 - exp(-4.0 * delta))
	tint = tint.lerp(tint_to, 1.0 - exp(-7.0 * delta))
	var c := _focus() if idx >= 0 or not chest else Vector2(450, _floor() - 240)
	var cur: Vector2 = rays.get_meta("c", c)
	cur = cur.lerp(c, 1.0 - exp(-6.0 * delta))
	rays.set_meta("c", cur)
	ray_mat.set_shader_parameter("center", cur / Vector2(900.0, Lay.h()))
	ray_mat.set_shader_parameter("power", power)
	ray_mat.set_shader_parameter("tint", tint)
	ray_mat.set_shader_parameter("clock", t)
	if shown and state == "item" and t > _tap_ok + 0.6:
		var pic: Control = shown.get_meta("pic")
		pic.position.y = -180.0 + sin(t * 2.2) * 9.0
	# moedas
	var i := parts.size() - 1
	while i >= 0:
		var q: Dictionary = parts[i]
		q["life"] = float(q["life"]) - dt
		q["v"] += Vector2(0, 2900.0 * dt)
		q["p"] += q["v"] * dt
		q["f"] = float(q["f"]) + float(q["w"]) * dt
		if q["near"]:
			q["s"] = float(q["s"]) + 460.0 * dt
		elif q["p"].y > float(q["fl"]) and q["v"].y > 0.0:
			q["p"].y = float(q["fl"])
			q["b"] = int(q["b"]) + 1
			q["v"] = Vector2(q["v"].x * 0.55, -q["v"].y * 0.36)
			q["w"] = float(q["w"]) * 0.6
			if int(q["b"]) < 3 and i % 4 == 0:
				Sfx.play("coin", randf_range(1.2, 1.7), -17.0, 0.04)
			if int(q["b"]) >= 4:
				q["v"] = Vector2.ZERO
				q["w"] = 0.0
		if float(q["life"]) <= 0.0 or q["p"].y > Lay.h() + 200.0:
			parts.remove_at(i)
		i -= 1
	stage.queue_redraw()
	coins.queue_redraw()
	luz.queue_redraw()


## Luz do baú: respira enquanto espera, vaza mais a cada tranco e vira uma coluna quando ele abre.
func _draw_luz() -> void:
	if body == null or state == "enter":
		return
	var f := _floor()
	var c := Vector2(456, f - 190.0)
	var p := clampf(power, 0.0, 1.4)
	var resp := 0.5 + 0.5 * sin(t * 2.6)
	Fx.figura(luz, "nucleo", c, 0.0, 470.0, 400.0, Color(tint, -minf(1.0, 0.45 + 0.35 * p + 0.12 * resp)))
	Fx.figura(luz, "nucleo", Vector2(456, f + 6), 0.0, 520.0, 74.0, Color(tint, -minf(1.0, 0.7 + 0.3 * p)))
	# aro de luz no chão, girando devagar
	var r := 350.0 + 14.0 * resp
	luz.draw_set_transform(Vector2(456, f + 8), 0.0, Vector2(1.0, 0.17))
	luz.draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(-r, -r, r * 2.0, r * 2.0), Fx.REG["anel"], Color(tint.lightened(0.3), -0.75 * minf(1.0, p + 0.3)))
	luz.draw_set_transform(Vector2.ZERO)
	# ciscos que sobem em volta
	for i in 14:
		var u := fmod(t * (0.22 + 0.02 * (i % 5)) + i * 0.173, 1.0)
		var x := 456.0 + sin(i * 2.4) * 330.0 + sin(t * 1.3 + i) * 16.0
		var tam := (16.0 + 9.0 * (i % 3)) * sin(u * PI)
		Fx.figura(luz, "estrela", Vector2(x, f - 20.0 - 460.0 * u), t * 0.6 + i, tam, tam, Color(tint.lightened(0.45), -sin(u * PI)))
	if coluna > 0.01:
		var h := f - 240.0
		for i in 5:
			var ang := (i - 2) * 0.17 + 0.05 * sin(t * 0.8 + i * 1.7)
			var larg := (120.0 - 18.0 * absf(i - 2)) * coluna
			luz.draw_set_transform(Vector2(456, h + 40.0), ang, Vector2.ONE)
			luz.draw_texture_rect_region(Art.tex("fx_atlas"), Rect2(-larg, -760.0 * coluna, larg * 2.0, 760.0 * coluna), Fx.REG["raio"], Color(tint.lightened(0.15), -(0.55 + 0.2 * sin(t * 2.0 + i))))
		luz.draw_set_transform(Vector2.ZERO)
	if asas > 0.01:
		var ab := 1.0 - exp(-5.0 * asas) * cos(9.0 * asas)
		Fx.asas(luz, Vector2(456, f - 210.0), 330.0 * ab, 0.04 * sin(t * 1.8) + 0.4 - 0.4 * ab, Color(0.93, 0.74, 1.0, -0.95), Color(0.62, 0.26, 1.0, -0.85))


func _draw_coins() -> void:
	for q in parts:
		var a := clampf(float(q["life"]) / 0.3, 0.0, 1.0)
		if q["near"]:
			a *= 0.95
		var s: float = q["s"]
		var tx := Art.tex("coin%02d" % (int(q["f"]) % 12))
		if not q["near"] and int(q["b"]) == 0:
			# borrão de velocidade: uma cópia mais fraca para trás
			coins.draw_texture_rect(tx, Rect2(q["p"] - q["v"] * 0.014 - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, a * 0.3))
		coins.draw_texture_rect(tx, Rect2(q["p"] - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, a))


func _draw_ground() -> void:
	if body == null:
		return
	# sombra que encolhe quando o baú está no ar
	var f := _floor()
	var up := clampf((f - body.position.y) / 900.0, 0.0, 1.0)
	for k in 5:
		stage.draw_set_transform(Vector2(456, f + 6), 0.0, Vector2(1.0 - up * 0.6, 0.15))
		stage.draw_circle(Vector2.ZERO, 296.0 - k * 22.0, Color(0.02, 0.0, 0.05, 0.16 * (1.0 - up)))
	stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
