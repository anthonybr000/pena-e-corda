extends Node2D
## Sistema de efeitos: partículas, anéis, raios, feixes, projéteis e números flutuantes.
## Tudo desenhado em lote (3 camadas) para rodar leve mesmo com muitos efeitos.

const UiKit = preload("res://scripts/ui_kit.gd")
const DOT := 0
const SHARD := 1
const SPARK := 2
const RING := 3
const BEAM := 4
const BOLT := 5
const STAR := 6
const TEXT := 7
const FEATHER := 8   # pena/folha que cai balançando (jogo família: nada de sangue)
const PUFF := 9      # poeira macia (mistura normal)
const CONV := 10     # partícula que converge para um ponto (carga)
const AIM := 11      # linha de mira tracejada

var parts: Array = []
var orbs: Array = []
var norm_layer: Node2D
var add_layer: Node2D
var text_layer: Node2D
var glow: Texture2D
var font: Font


func _ready() -> void:
	norm_layer = Node2D.new()
	add_child(norm_layer)
	add_layer = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_layer.material = m
	add_child(add_layer)
	text_layer = Node2D.new()
	add_child(text_layer)
	norm_layer.draw.connect(_draw_norm)
	add_layer.draw.connect(_draw_add)
	text_layer.draw.connect(_draw_text)
	font = ThemeDB.fallback_font
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.55))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	glow = tex


func q() -> float:
	return GameData.fx_mult()


func _n(n: float) -> int:
	return maxi(1, int(round(n * q())))


func _add(p: Dictionary) -> void:
	if parts.size() > 2600:
		return
	parts.append(p)


# ---------------- API ----------------

func burst(pos: Vector2, color: Color, n := 14.0, speed := 280.0, size := 11.0, life := 0.6) -> void:
	for i in _n(n):
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a)) * speed * randf_range(0.35, 1.0)
		_add({"ty": DOT, "pos": pos, "vel": v, "t": 0.0, "life": life * randf_range(0.6, 1.1), "sz": size * randf_range(0.6, 1.3), "color": color, "drag": 3.2, "grav": 220.0})
	for i in _n(n * 0.6):
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a)) * speed * randf_range(0.6, 1.4)
		_add({"ty": SHARD, "pos": pos, "vel": v, "t": 0.0, "life": life * randf_range(0.7, 1.3), "sz": size * randf_range(0.5, 0.9), "color": color.lightened(randf_range(0.0, 0.3)), "drag": 2.0, "grav": 900.0, "rot": randf() * TAU, "rv": randf_range(-12.0, 12.0)})
	for i in _n(n * 0.5):
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a)) * speed * randf_range(1.0, 1.9)
		_add({"ty": SPARK, "pos": pos, "vel": v, "t": 0.0, "life": life * 0.55, "sz": 3.0, "color": Color(1, 1, 0.9).lerp(color, 0.3), "drag": 4.0, "grav": 0.0})


## Estilhaços na cor, espalhados num cone (dir = Vector2.ZERO → em volta).
func shards(pos: Vector2, color: Color, n := 8.0, speed := 320.0, size := 9.0, life := 0.55, dir := Vector2.ZERO, spread := PI) -> void:
	var base := dir.angle() if dir.length() > 0.01 else 0.0
	for i in _n(n):
		var a := base + randf_range(-spread, spread) if dir.length() > 0.01 else randf() * TAU
		var v := Vector2.from_angle(a) * speed * randf_range(0.5, 1.25)
		_add({"ty": SHARD, "pos": pos, "vel": v, "t": 0.0, "life": life * randf_range(0.7, 1.2), "sz": size * randf_range(0.6, 1.2), "color": color.lightened(randf_range(0.0, 0.35)), "drag": 2.2, "grav": 980.0, "rot": randf() * TAU, "rv": randf_range(-14.0, 14.0)})


func sparks(pos: Vector2, color: Color, n := 8.0, speed := 520.0, life := 0.3, dir := Vector2.ZERO, spread := PI) -> void:
	var base := dir.angle() if dir.length() > 0.01 else 0.0
	for i in _n(n):
		var a := base + randf_range(-spread, spread) if dir.length() > 0.01 else randf() * TAU
		var v := Vector2.from_angle(a) * speed * randf_range(0.5, 1.3)
		_add({"ty": SPARK, "pos": pos, "vel": v, "t": 0.0, "life": life * randf_range(0.6, 1.2), "sz": 3.0, "color": color, "drag": 4.5, "grav": 300.0})


## Penas/folhas que caem balançando.
func feathers(pos: Vector2, color: Color, n := 5.0, speed := 220.0, size := 12.0, life := 1.2) -> void:
	for i in _n(n):
		var a := -PI * 0.5 + randf_range(-1.3, 1.3)
		var v := Vector2.from_angle(a) * speed * randf_range(0.4, 1.0)
		_add({"ty": FEATHER, "pos": pos, "vel": v, "t": 0.0, "life": life * randf_range(0.7, 1.2), "sz": size * randf_range(0.7, 1.2), "color": color, "drag": 3.0, "grav": 160.0, "rot": randf() * TAU, "rv": randf_range(-4.0, 4.0), "ph": randf() * TAU})


## Poeira macia (nuvenzinhas) — chão, impactos, expulsões.
func dust(pos: Vector2, n := 6.0, spread := 60.0, size := 26.0, life := 0.7, color := Color(0.92, 0.86, 0.74, 0.55), up := 60.0) -> void:
	for i in _n(n):
		var v := Vector2(randf_range(-1, 1) * spread * 2.2, -randf_range(0.2, 1.0) * up)
		_add({"ty": PUFF, "pos": pos + Vector2(randf_range(-spread, spread) * 0.4, 0), "vel": v, "t": 0.0, "life": life * randf_range(0.7, 1.2), "sz": size * randf_range(0.6, 1.3), "color": color, "drag": 3.0, "grav": -20.0})


func sparkles(pos: Vector2, color: Color, n := 8.0, radius := 30.0, life := 0.7) -> void:
	for i in _n(n):
		var off := Vector2.from_angle(randf() * TAU) * randf() * radius
		_add({"ty": STAR, "pos": pos + off, "vel": Vector2(randf_range(-30, 30), randf_range(-90, -20)), "t": -randf() * 0.15, "life": life * randf_range(0.6, 1.2), "sz": randf_range(6.0, 13.0), "color": color, "drag": 1.5, "grav": 0.0})


## Partículas que convergem até `pos` (carga, prelúdio de combo).
func converge(pos: Vector2, color: Color, n := 16.0, radius := 180.0, life := 0.45, size := 7.0) -> void:
	for i in _n(n):
		var off := Vector2.from_angle(randf() * TAU) * radius * randf_range(0.55, 1.0)
		_add({"ty": CONV, "pos": pos + off, "from": pos + off, "to": pos, "vel": Vector2.ZERO, "t": -randf() * life * 0.4, "life": life * randf_range(0.75, 1.0), "sz": size * randf_range(0.7, 1.3), "color": color, "drag": 0.0, "grav": 0.0})


func ring(pos: Vector2, color: Color, r1 := 90.0, width := 10.0, life := 0.4, r0 := 8.0) -> void:
	_add({"ty": RING, "pos": pos, "t": 0.0, "life": life, "r0": r0, "r1": r1, "w": width, "color": color, "vel": Vector2.ZERO, "drag": 0.0, "grav": 0.0})


func glow_flash(pos: Vector2, color: Color, size := 80.0, life := 0.25) -> void:
	_add({"ty": DOT, "pos": pos, "vel": Vector2.ZERO, "t": 0.0, "life": life, "sz": size, "color": color, "drag": 0.0, "grav": 0.0, "grow": true})


func beam(a: Vector2, b: Vector2, color: Color, width := 34.0, life := 0.35) -> void:
	_add({"ty": BEAM, "pos": a, "b": b, "t": 0.0, "life": life, "w": width, "color": color, "vel": Vector2.ZERO, "drag": 0.0, "grav": 0.0})
	var steps := _n(14)
	for i in steps:
		var p := a.lerp(b, float(i) / maxf(1.0, steps - 1))
		var perp := (b - a).normalized().orthogonal()
		_add({"ty": DOT, "pos": p, "vel": perp * randf_range(-160, 160), "t": 0.0, "life": randf_range(0.25, 0.5), "sz": randf_range(6, 12), "color": color.lightened(0.3), "drag": 4.0, "grav": 0.0})


## Rastro de luz simples (sem partículas extras).
func streak(a: Vector2, b: Vector2, color: Color, width := 10.0, life := 0.2) -> void:
	_add({"ty": BEAM, "pos": a, "b": b, "t": 0.0, "life": life, "w": width, "color": color, "vel": Vector2.ZERO, "drag": 0.0, "grav": 0.0})


func aim_line(a: Vector2, b: Vector2, color: Color, life := 0.5) -> void:
	_add({"ty": AIM, "pos": a, "b": b, "t": 0.0, "life": life, "color": color, "vel": Vector2.ZERO, "drag": 0.0, "grav": 0.0})


func bolt(a: Vector2, b: Vector2, color: Color, life := 0.3, jag := 22.0) -> void:
	var pts := PackedVector2Array()
	var seg := 9
	var perp := (b - a).normalized().orthogonal()
	for i in seg + 1:
		var f := float(i) / seg
		var j := 0.0 if (i == 0 or i == seg) else randf_range(-1.0, 1.0) * jag * sin(f * PI)
		pts.append(a.lerp(b, f) + perp * j)
	_add({"ty": BOLT, "pos": a, "pts": pts, "t": 0.0, "life": life, "color": color, "vel": Vector2.ZERO, "drag": 0.0, "grav": 0.0})


## Texto flutuante. Devolve o dicionário da partícula para quem quiser atualizar
## (números agregados que "ticam"). glowc: brilho atrás do texto; rot: inclinação.
func text(pos: Vector2, txt: String, color: Color, size := 40, life := 0.95, vel := Vector2(0, -70), pop := 1.0, rot := 0.0, glowc := Color(0, 0, 0, 0)) -> Dictionary:
	# retrato: letras mais legíveis, sem sair pelas laterais da tela
	size = int(size * 1.12 + 5.0)
	var tw := UiKit.bold_font().get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if tw > 850.0:
		size = int(size * 850.0 / tw)
		tw = 850.0
	pos.x = clampf(pos.x, 22.0 + tw * 0.5, 878.0 - tw * 0.5)
	var p := {"ty": TEXT, "pos": pos, "vel": vel, "t": 0.0, "life": life, "txt": txt, "sz": size, "color": color, "drag": 2.2, "grav": 0.0, "pop": pop, "rot": rot, "glowc": glowc, "pt": 0.0}
	if parts.size() > 2600:
		parts[0]["gone"] = true
		parts.pop_front()
	parts.append(p)
	return p


## Reanima um texto já existente (contador que cresce).
func retext(p: Dictionary, txt: String, pop := 0.5, extend := 0.5) -> void:
	p["txt"] = txt
	p["pt"] = 0.0
	p["pop"] = pop
	p["life"] = maxf(float(p["life"]), float(p["t"]) + extend)


func text_alive(p: Dictionary) -> bool:
	return not p.is_empty() and not p.has("gone") and float(p["t"]) < float(p["life"]) * 0.7


## Projétil que viaja em arco até o alvo e chama cb ao chegar.
## style: 0 = orbe brilhante, 1 = flecha, 2 = flecha gigante (Disparo Certeiro), 3 = flecha caindo (chuva)
func orb(from: Vector2, to: Vector2, color: Color, delay: float, dur: float, cb: Callable, style := 0, size := 12.0, arc := -1.0) -> void:
	var mid := (from + to) * 0.5
	var perp := (to - from).normalized().orthogonal()
	if arc < 0.0:
		arc = randf_range(-1.0, 1.0) * minf(220.0, from.distance_to(to) * 0.35)
	var ctrl := mid + perp * arc + Vector2(0, -minf(160.0, from.distance_to(to) * 0.25))
	if style == 3:
		ctrl = mid
	orbs.append({"from": from, "ctrl": ctrl, "to": to, "t": -delay, "dur": dur, "color": color, "cb": cb, "style": style, "sz": size, "pos": from, "prev": from, "emit": 0.0, "trail": PackedVector2Array()})


func clear_all() -> void:
	for p in parts:
		p["gone"] = true
	parts.clear()
	orbs.clear()


# ---------------- simulação ----------------

func _process(delta: float) -> void:
	var i := parts.size() - 1
	while i >= 0:
		var p: Dictionary = parts[i]
		p.t += delta
		if p.t >= p.life:
			if p.ty == TEXT:
				p["gone"] = true
			parts[i] = parts[parts.size() - 1]
			parts.pop_back()
		elif p.t >= 0.0:
			var ty: int = p.ty
			if ty == CONV:
				var f: float = p.t / p.life
				var e := f * f * f
				p.pos = (p.from as Vector2).lerp(p.to, e)
			else:
				var v: Vector2 = p.vel
				v *= maxf(0.0, 1.0 - p.drag * delta)
				v.y += p.grav * delta
				if ty == FEATHER:
					v.x += sin(p.t * 7.0 + p.ph) * 260.0 * delta
					v.y = minf(v.y, 90.0)
				p.vel = v
				p.pos += v * delta
				if p.has("rot") and ty != TEXT:
					p.rot += p.rv * delta
				if ty == TEXT:
					p.pt += delta
		i -= 1
	var trail_len := 7 if q() < 0.5 else (10 if q() < 1.2 else 13)
	var j := orbs.size() - 1
	while j >= 0:
		var o: Dictionary = orbs[j]
		o.t += delta
		if o.t >= 0.0:
			var f := clampf(o.t / o.dur, 0.0, 1.0)
			var e := f * f * (1.6 - 0.6 * f)
			if o.style == 3:
				e = f * f
			var a: Vector2 = o.from
			var c: Vector2 = o.ctrl
			var b: Vector2 = o.to
			o.prev = o.pos
			o.pos = a * (1 - e) * (1 - e) + c * 2.0 * (1 - e) * e + b * e * e
			var tr: PackedVector2Array = o.trail
			tr.append(o.pos)
			if tr.size() > trail_len:
				tr.remove_at(0)
			o.trail = tr
			o.emit += delta
			var rate := (0.016 if o.style == 0 else 0.045) / q()
			if o.style == 2:
				rate = 0.012 / q()
			while o.emit > rate:
				o.emit -= rate
				var col: Color = o.color
				if o.style == 0:
					_add({"ty": DOT, "pos": o.pos + Vector2(randf_range(-3, 3), randf_range(-3, 3)), "vel": Vector2.ZERO, "t": 0.0, "life": 0.28, "sz": o.sz * 0.9, "color": col, "drag": 0.0, "grav": 0.0})
				elif o.style == 2:
					_add({"ty": DOT, "pos": o.pos + Vector2(randf_range(-6, 6), randf_range(-6, 6)), "vel": Vector2.ZERO, "t": 0.0, "life": 0.5, "sz": o.sz * 2.0, "color": col, "drag": 0.0, "grav": 0.0})
					_add({"ty": STAR, "pos": o.pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), "vel": Vector2(randf_range(-40, 40), randf_range(-60, 20)), "t": 0.0, "life": 0.45, "sz": randf_range(7.0, 12.0), "color": Color(1, 0.92, 0.6), "drag": 1.5, "grav": 0.0})
				else:
					_add({"ty": STAR, "pos": o.pos + Vector2(randf_range(-4, 4), randf_range(-4, 4)), "vel": Vector2.ZERO, "t": 0.0, "life": 0.25, "sz": randf_range(4.0, 7.0), "color": col.lightened(0.4), "drag": 0.0, "grav": 0.0})
			if f >= 1.0:
				orbs[j] = orbs[orbs.size() - 1]
				orbs.pop_back()
				var cb: Callable = o.cb
				if cb.is_valid():
					cb.call()
		j -= 1
	norm_layer.queue_redraw()
	add_layer.queue_redraw()
	text_layer.queue_redraw()


# ---------------- desenho ----------------

func _draw_norm() -> void:
	for p in parts:
		if p.t < 0.0:
			continue
		var ty: int = p.ty
		if ty == SHARD:
			var k: float = 1.0 - p.t / p.life
			var s: float = p.sz * (0.4 + 0.6 * k)
			if s < 1.0:
				continue
			var rot: float = p.rot
			var pts := PackedVector2Array([
				p.pos + Vector2(s, 0).rotated(rot), p.pos + Vector2(0, s * 0.55).rotated(rot),
				p.pos + Vector2(-s * 0.8, 0).rotated(rot), p.pos + Vector2(0, -s * 0.55).rotated(rot)])
			var c: Color = p.color
			c.a *= minf(1.0, k * 2.0)
			norm_layer.draw_colored_polygon(pts, c)
		elif ty == FEATHER:
			var k: float = 1.0 - p.t / p.life
			var s: float = p.sz
			var rot: float = p.rot + sin(p.t * 7.0 + p.ph) * 0.6
			var d := Vector2.from_angle(rot)
			var nn := d.orthogonal()
			var c: Color = p.color
			c.a *= minf(1.0, k * 2.5)
			var pts := PackedVector2Array([p.pos + d * s, p.pos + nn * s * 0.32, p.pos - d * s * 0.9, p.pos - nn * s * 0.32])
			norm_layer.draw_colored_polygon(pts, c)
			norm_layer.draw_line(p.pos - d * s * 1.1, p.pos + d * s * 0.9, Color(1, 1, 1, c.a * 0.55), 1.2, true)
		elif ty == PUFF:
			var k: float = 1.0 - p.t / p.life
			var f: float = p.t / p.life
			var s: float = p.sz * (0.5 + f * 0.9)
			var c: Color = p.color
			c.a *= k * minf(1.0, f * 6.0)
			norm_layer.draw_texture_rect(glow, Rect2(p.pos - Vector2(s, s), Vector2(s, s) * 2.0), false, c)
	for o in orbs:
		if o.t < 0.0 or o.style == 0:
			continue
		var dir: Vector2 = (o.pos - o.prev)
		var ang := dir.angle() if dir.length() > 0.01 else ((o.to - o.from) as Vector2).angle()
		var sc := 1.0 if o.style == 1 else (2.6 if o.style == 2 else 1.3)
		_draw_arrow(o.pos, ang, sc, o.color)


func _draw_arrow(pos: Vector2, ang: float, sc: float, col: Color) -> void:
	var d := Vector2.from_angle(ang)
	var n := d.orthogonal()
	var tail := pos - d * 46.0 * sc
	norm_layer.draw_line(tail, pos, Color("7a5230"), 4.0 * sc, true)
	norm_layer.draw_colored_polygon(PackedVector2Array([pos + d * 14.0 * sc, pos - d * 4.0 * sc + n * 7.0 * sc, pos - d * 4.0 * sc - n * 7.0 * sc]), Color("d9dde3"))
	for k in 2:
		var b := tail + d * (4.0 + k * 7.0) * sc
		norm_layer.draw_line(b, b - d * 9.0 * sc + n * 7.0 * sc, col, 3.0 * sc, true)
		norm_layer.draw_line(b, b - d * 9.0 * sc - n * 7.0 * sc, col, 3.0 * sc, true)


func _draw_add() -> void:
	for p in parts:
		if p.t < 0.0:
			continue
		var k: float = 1.0 - p.t / p.life
		var c: Color = p.color
		match int(p.ty):
			DOT:
				var s: float = p.sz * (k if not p.has("grow") else (0.6 + (1.0 - k) * 0.8))
				c.a *= k
				add_layer.draw_texture_rect(glow, Rect2(p.pos - Vector2(s, s), Vector2(s, s) * 2.0), false, c)
			SPARK:
				c.a *= k
				add_layer.draw_line(p.pos, p.pos - p.vel * 0.035, c, 3.0, true)
			RING:
				var f: float = 1.0 - pow(k, 2.2)
				var r: float = lerpf(p.r0, p.r1, f)
				c.a *= k
				add_layer.draw_arc(p.pos, r, 0, TAU, 56, c, maxf(1.0, p.w * k), true)
			BEAM:
				var w: float = p.w * (0.3 + 0.7 * k)
				c.a *= k
				add_layer.draw_line(p.pos, p.b, c, w, true)
				add_layer.draw_line(p.pos, p.b, Color(1, 1, 1, k), w * 0.3, true)
			BOLT:
				c.a *= k
				add_layer.draw_polyline(p.pts, c, 6.0 * k + 1.0, true)
				add_layer.draw_polyline(p.pts, Color(1, 1, 1, k), 2.0, true)
			STAR:
				var tw := sin((p.t / p.life) * PI)
				var s: float = p.sz * tw
				c.a *= tw
				if s < 1.5:
					continue
				var pts := PackedVector2Array()
				for i in 8:
					var rr := s if i % 2 == 0 else s * 0.28
					var a: float = TAU * i / 8.0 + p.t * 2.0
					pts.append(p.pos + Vector2(cos(a), sin(a)) * rr)
				add_layer.draw_colored_polygon(pts, c)
				add_layer.draw_texture_rect(glow, Rect2(p.pos - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(c, c.a * 0.6))
			CONV:
				var f: float = p.t / p.life
				var s: float = p.sz * (0.5 + f * 0.8)
				c.a *= minf(1.0, f * 4.0)
				var back: Vector2 = (p.from as Vector2).lerp(p.to, maxf(0.0, pow(f, 3.0) - 0.08))
				add_layer.draw_line(back, p.pos, Color(c, c.a * 0.6), s * 0.6, true)
				add_layer.draw_texture_rect(glow, Rect2(p.pos - Vector2(s, s), Vector2(s, s) * 2.0), false, c)
			AIM:
				var f: float = p.t / p.life
				var a: Vector2 = p.pos
				var b: Vector2 = p.b
				var dl := a.distance_to(b)
				var dir := (b - a) / maxf(1.0, dl)
				var alpha := minf(1.0, f * 5.0) * k
				var dash := 26.0
				var off := fmod(p.t * 260.0, dash * 2.0)
				var x := -dash * 2.0 + off
				while x < dl:
					var s0 := maxf(0.0, x)
					var s1 := minf(dl, x + dash)
					if s1 > s0:
						add_layer.draw_line(a + dir * s0, a + dir * s1, Color(c, alpha * 0.9), 4.0, true)
					x += dash * 2.0
				add_layer.draw_arc(b, 34.0 - 10.0 * f, 0, TAU, 32, Color(c, alpha), 3.0, true)
				add_layer.draw_line(b + Vector2(-46, 0), b + Vector2(-22, 0), Color(c, alpha), 3.0, true)
				add_layer.draw_line(b + Vector2(22, 0), b + Vector2(46, 0), Color(c, alpha), 3.0, true)
				add_layer.draw_line(b + Vector2(0, -46), b + Vector2(0, -22), Color(c, alpha), 3.0, true)
				add_layer.draw_line(b + Vector2(0, 22), b + Vector2(0, 46), Color(c, alpha), 3.0, true)
			TEXT:
				var gc: Color = p.glowc
				if gc.a > 0.01:
					var f: float = p.t / p.life
					var a := 1.0 if f < 0.65 else 1.0 - (f - 0.65) / 0.35
					var s: float = float(p.sz) * (1.3 + 0.4 * maxf(0.0, 1.0 - p.pt / 0.2))
					add_layer.draw_texture_rect(glow, Rect2(p.pos - Vector2(s * 1.6, s * 0.9), Vector2(s * 3.2, s * 1.8)), false, Color(gc, gc.a * a))
	for o in orbs:
		if o.t < 0.0:
			continue
		# rastro em fita afinando
		var tr: PackedVector2Array = o.trail
		var nt := tr.size()
		if nt >= 2:
			var base_w: float = o.sz * (0.9 if o.style == 0 else (0.75 if o.style != 2 else 1.6))
			var col: Color = o.color
			for i in range(1, nt):
				var f := float(i) / (nt - 1)
				add_layer.draw_line(tr[i - 1], tr[i], Color(col, 0.55 * f), maxf(1.0, base_w * f), true)
			if o.style != 0:
				for i in range(maxi(1, nt - 4), nt):
					add_layer.draw_line(tr[i - 1], tr[i], Color(1, 1, 1, 0.5), maxf(1.0, base_w * 0.3), true)
		var s: float = o.sz * (1.6 if o.style == 0 else (1.0 if o.style != 2 else 3.0))
		add_layer.draw_texture_rect(glow, Rect2(o.pos - Vector2(s, s) * 1.6, Vector2(s, s) * 3.2), false, o.color)
		if o.style == 0:
			add_layer.draw_texture_rect(glow, Rect2(o.pos - Vector2(s, s) * 0.6, Vector2(s, s) * 1.2), false, Color(1, 1, 1, 0.9))


func _draw_text() -> void:
	for p in parts:
		if p.ty != TEXT or p.t < 0.0:
			continue
		var f: float = p.t / p.life
		var pt: float = p.pt
		var s: float = 1.0 + float(p.pop) * 0.9 * maxf(0.0, 1.0 - pt / 0.14)
		if pt < 0.06:
			s = lerpf(0.3 if p.t < 0.06 else 1.0, 1.0 + float(p.pop) * 0.9, pt / 0.06)
		var a := 1.0 if f < 0.65 else 1.0 - (f - 0.65) / 0.35
		var size: int = p.sz
		var w := font.get_string_size(p.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		text_layer.draw_set_transform(p.pos, float(p.rot), Vector2(s, s))
		var origin := Vector2(-w * 0.5, size * 0.35)
		text_layer.draw_string_outline(font, origin, p.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 6), Color(0.05, 0.03, 0.02, 0.85 * a))
		var c: Color = p.color
		c.a *= a
		text_layer.draw_string(font, origin, p.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
	text_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
