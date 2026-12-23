extends RefCounted
## Peças de "juice" do combate que não cabem no fx.gd: brilho de borda da tela
## (dano recebido, cascatas) e o ícone de intenção do inimigo (telegrafia).


## Brilho colorido só nas bordas da tela (a tela toda não pisca).
class EdgeFlash extends ColorRect:
	var amount := 0.0
	var tint := Color(1, 0.1, 0.05)
	var hold := 0.0
	var _mat: ShaderMaterial

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		color = Color(1, 1, 1, 1)
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nuniform vec4 tint : source_color = vec4(1.0, 0.1, 0.05, 1.0);\nuniform float amount = 0.0;\nvoid fragment() {\n\tvec2 d = abs(UV - vec2(0.5)) * 2.0;\n\tfloat e = max(pow(max(d.x, 0.0001), 12.0), pow(max(d.y, 0.0001), 9.0));\n\tfloat r = length(d * vec2(1.0, 0.9));\n\tfloat v = clamp(max(e, smoothstep(1.0, 1.5, r)), 0.0, 1.0);\n\tCOLOR = vec4(tint.rgb, v * amount);\n}\n"
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		material = _mat
		visible = false

	func pulse(c: Color, a: float, hold_s := 0.0) -> void:
		if a <= amount and c == tint:
			return
		tint = c
		amount = clampf(maxf(amount, a), 0.0, 1.0)
		hold = maxf(hold, hold_s)

	func _process(delta: float) -> void:
		if hold > 0.0:
			hold -= delta
		else:
			amount = maxf(0.0, amount - delta * 2.4)
		visible = amount > 0.005
		if visible:
			_mat.set_shader_parameter("tint", tint)
			_mat.set_shader_parameter("amount", amount)


## Ícone de intenção acima do inimigo: garra + dano previsto. Fica discreto enquanto
## falta mais de um turno e cresce, fica vermelho e balança quando o ataque é o próximo.
class Intent extends Node2D:
	var dmg := 0
	var turns := 0
	var shown := false
	var urgent := false
	var t := 0.0
	var pop := 0.0
	var vis := 0.0
	var big := 1.0
	var font: Font

	func _ready() -> void:
		font = ThemeDB.fallback_font
		z_index = 5

	func set_state(d: int, n_turns: int, show_it: bool) -> void:
		var was_urgent := urgent
		dmg = d
		turns = n_turns
		shown = show_it
		urgent = show_it and n_turns <= 1
		if urgent and not was_urgent:
			pop = 1.0

	func _process(delta: float) -> void:
		t += delta
		pop = maxf(0.0, pop - delta * 3.0)
		vis = move_toward(vis, 1.0 if shown else 0.0, delta * 5.0)
		visible = vis > 0.01
		if visible:
			queue_redraw()

	func _draw() -> void:
		var u := 1.0 if urgent else 0.0
		var sc := (0.82 + 0.25 * u + clampf(dmg / 60.0, 0.0, 0.4) * u + 0.5 * pop) * vis * big
		var bob := sin(t * 6.0) * 5.0 * u
		var rot := sin(t * 9.0) * 0.08 * u
		draw_set_transform(Vector2(0, bob), rot, Vector2(sc, sc))
		var bg := Color(0.16, 0.05, 0.04, 0.9) if urgent else Color(0.1, 0.08, 0.06, 0.75)
		var rim := Color(1, 0.35, 0.25) if urgent else Color(0.85, 0.75, 0.6, 0.8)
		if urgent:
			var gp := 0.5 + 0.5 * sin(t * 10.0)
			draw_circle(Vector2.ZERO, 44 + 6 * gp, Color(1, 0.2, 0.1, 0.18 + 0.12 * gp))
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = rim
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(20)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(-50, -24, 100, 48))
		# garra: três arranhões curvos
		var cc := Color(1, 0.9, 0.85) if urgent else Color(0.95, 0.88, 0.75)
		for i in 3:
			var x := -36.0 + i * 9.0
			var pts := PackedVector2Array()
			for k in 7:
				var f := float(k) / 6.0
				pts.append(Vector2(x + f * 10.0 + sin(f * PI) * 3.0, -14.0 + f * 28.0))
			draw_polyline(pts, cc, 3.5 - absf(i - 1.0), true)
		var txt := str(dmg)
		var fs := 30
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2(10 - w * 0.5, 11)
		draw_string_outline(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.85))
		draw_string(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.55, 0.45) if urgent else Color(1, 0.92, 0.8))
		if urgent:
			draw_set_transform(Vector2(58, -26 + bob), sin(t * 12.0) * 0.35, Vector2(sc, sc))
			draw_string_outline(font, Vector2(-7, 12), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 7, Color(0, 0, 0, 0.9))
			draw_string(font, Vector2(-7, 12), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 0.85, 0.3))
		else:
			# bolinhas = turnos restantes
			for i in mini(turns, 5):
				draw_circle(Vector2(-16 + i * 12 - (mini(turns, 5) - 1) * 6 + 16, 34), 4.0, Color(1, 0.85, 0.6, 0.85))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
