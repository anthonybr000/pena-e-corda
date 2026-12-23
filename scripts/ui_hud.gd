extends RefCounted
## Peças do HUD de batalha e das telas de resultado/pausa (usadas por battle.gd).

const UiKit = preload("res://scripts/ui_kit.gd")
const Widgets = preload("res://scripts/widgets.gd")


## Medalhão de intenção do inimigo: espada + contagem de turnos até o ataque.
class Intent extends Control:
	var countdown := 3
	var every := 3
	var atk := 0
	var passive := false
	var dead := false
	var t := 0.0
	var font: Font
	var last := -1
	var bump := 0.0

	func _ready() -> void:
		font = UiKit.bold_font()
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "Intenção do inimigo: o número mostra em quantos turnos ele ataca.\nJunte Escudos (azuis) para bloquear o golpe."

	func set_state(c: int, e: int, a: int, is_dead: bool) -> void:
		if c != last and last != -1:
			bump = 1.0
		last = c
		countdown = c
		every = e
		atk = a
		passive = e <= 0
		dead = is_dead

	func _process(delta: float) -> void:
		t += delta
		bump = maxf(0.0, bump - delta * 3.0)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 4.0
		var urgent := not passive and not dead and countdown <= 1
		var s := r * (1.0 + 0.18 * bump + (0.06 * sin(t * 9.0) if urgent else 0.0))
		if urgent:
			var p := 0.5 + 0.5 * sin(t * 9.0)
			draw_circle(c, s * 1.35, Color(1, 0.2, 0.1, 0.18 + 0.2 * p))
		draw_circle(c + Vector2(0, 4), s, Color(0, 0, 0, 0.4))
		var face := Color("6a6258") if passive or dead else (Color("d0392a") if urgent else Color("8c2a1c"))
		draw_circle(c, s, Color("2a0f08"))
		draw_circle(c, s - 3, face.darkened(0.2))
		draw_circle(c + Vector2(0, -2), s - 6, face)
		if not passive and not dead and every > 0:
			# anel de progresso até o ataque
			var frac := 1.0 - float(countdown - 1) / float(maxi(every, 1))
			draw_arc(c, s - 3, -PI / 2.0, -PI / 2.0 + TAU * clampf(frac, 0.0, 1.0), 40, Color("ffd27a"), 4.0, true)
		# espada ao fundo
		var sw := s * 0.62
		draw_line(c + Vector2(-sw, sw), c + Vector2(sw, -sw), Color(1, 1, 1, 0.22), s * 0.2, true)
		var txt := "—" if dead else ("Zz" if passive else str(maxi(countdown, 0)))
		var fsz := int(s * (1.05 if txt.length() == 1 else 0.8))
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var pos := Vector2(c.x - w * 0.5, c.y + fsz * 0.35)
		draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 8, Color("2a0f08"))
		draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)


## Raios de sol girando atrás do painel de vitória.
class Rays extends Control:
	var t := 0.0
	var col := Color(1, 0.85, 0.4, 0.16)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		for i in 16:
			var a := t * 0.25 + TAU * i / 16.0
			var a2 := a + TAU / 40.0
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 1300.0, c + Vector2.from_angle(a2) * 1300.0]), col)
		draw_circle(c, 220, Color(1, 0.9, 0.55, 0.08))


## Linha de critério de estrela (✔/✘ desenhados) para a tela de resultado.
class Check extends Control:
	var ok := true

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(30, 30)

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c + Vector2(0, 2), 13, Color(0, 0, 0, 0.25))
		draw_circle(c, 13, Color("2c7326") if ok else Color("9a3a2a"))
		if ok:
			draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1.5, 5), c + Vector2(7, -5)]), Color.WHITE, 3.5, true)
		else:
			draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), Color.WHITE, 3.5, true)
			draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), Color.WHITE, 3.5, true)


static func check_row(text: String, ok: bool, fsz := 20) -> HBoxContainer:
	var h := UiKit.hbox(10, false)
	var ck := Check.new()
	ck.ok = ok
	ck.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ck)
	h.add_child(UiKit.ink(text, fsz, UiKit.INK if ok else UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, ok))
	return h


## Placa de couro do HUD com cantos de latão.
static func plate(pos: Vector2, w: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.leather_box(10.0))
	p.position = pos
	p.custom_minimum_size = Vector2(w, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Botão com confirmação em dois toques (o primeiro "arma", o segundo executa).
static func arm_confirm(b: Button, confirm_text: String, cb: Callable) -> void:
	b.set_meta("orig_text", b.text)
	b.pressed.connect(_armed_press.bind(b, confirm_text, cb))


static func _armed_press(b: Button, confirm_text: String, cb: Callable) -> void:
	if bool(b.get_meta("armed", false)):
		cb.call()
		return
	b.set_meta("armed", true)
	b.text = confirm_text
	b.theme_type_variation = "Danger"
	var tw := b.create_tween()
	tw.tween_interval(3.0)
	tw.tween_callback(_disarm.bind(b))


static func _disarm(b: Button) -> void:
	if not is_instance_valid(b):
		return
	b.set_meta("armed", false)
	b.text = str(b.get_meta("orig_text", b.text))
	b.theme_type_variation = "Button"


## Linha "tecla — ação" para listas de atalhos.
static func shortcut_row(key: String, what: String) -> HBoxContainer:
	var h := UiKit.hbox(10, false)
	var k := UiKit.keycap(key)
	k.custom_minimum_size = Vector2(70, 0)
	h.add_child(k)
	h.add_child(UiKit.ink(what, 18, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT))
	return h
